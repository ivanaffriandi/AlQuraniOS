import Foundation
import Combine

// MARK: - Native Apple iCloud Sync (Option 1: NSUbiquitousKeyValueStore + Ubiquity Container Fallback)
// Safely degrades to local persistence on unsigned sideloaded builds without entitlements so it NEVER crashes.

struct QuranCloudEnvelope: Codable, Sendable {
    var schemaVersion: Int = 1
    var modifiedAt: Date
    var lastRead: QuranReadingPosition?
    var recentPositions: [QuranReadingPosition]
    var bookmarks: [QuranBookmark]
    var textHighlights: [QuranTextHighlight]
    var readPagesAllTime: [Int]
    var streakDays: Int
    var fastedDateKeys: [String]
    var qadhaTargetDays: Int
    var qadhaCompletedDays: Int
    var ramadanFastedDays: [Int]
    var ramadanTarawihDays: [Int]
    var ramadanCompletedJuz: [Int]
    var dailyMoodByDate: [String: DailyJournalMood]
    var dailyWorshipByDate: [String: DailyWorshipEntry]
    var agendaTasksByDate: [String: [AgendaTaskItem]]
    var homeWidgetSlots: [HomeWidgetSlot]
    var deletedRecordIDs: [String: Date]

    // Preferences
    var languageRaw: String
    var selectedThemeRaw: String
    var appearanceModeRaw: String
    var arabicFontRaw: String
    var arabicFontSize: Double
    var translationFontSize: Double
    var arabicLineSpacing: Double
    var readerDisplayModeRaw: String
    var selectedReciterRaw: String
    var dailyPageGoal: Int
    var prayerCityPresetID: String
    var hijriMethodRaw: String
    var hijriDayOffset: Int
    var hifzBlurModeRaw: String
}

@MainActor
final class QuranCloudSyncService: ObservableObject {
    static let shared = QuranCloudSyncService()

    @Published private(set) var isICloudAccountSignedIn: Bool = false
    @Published private(set) var isSyncing: Bool = false
    @Published private(set) var lastSyncedAt: Date? = nil
    @Published private(set) var lastSyncNote: String? = nil

    private let envelopeKVSKey = "alquran.icloud.envelope.v1"
    private let notesKVSKey = "alquran.icloud.journalNotes.v1"
    private let lastSyncedUDKey = "alquran.icloud.lastSyncedAt"
    private let tombstonesUDKey = "alquran.icloud.deletedRecordIDs.v1"

    private weak var attachedStore: QuranStore?
    private var pushDebounceTask: Task<Void, Never>?
    private var isApplyingRemoteMerge: Bool = false
    private var externalObserver: NSObjectProtocol?
    private var identityObserver: NSObjectProtocol?
    private var deletedRecordIDs: [String: Date] = [:]

    private init() {
        if let ts = UserDefaults.standard.object(forKey: lastSyncedUDKey) as? Double, ts > 0 {
            lastSyncedAt = Date(timeIntervalSince1970: ts)
        }
        if let data = UserDefaults.standard.data(forKey: tombstonesUDKey),
           let decoded = try? JSONDecoder().decode([String: Date].self, from: data) {
            deletedRecordIDs = decoded
        }
        refreshICloudAvailability()
    }

    func refreshICloudAvailability() {
        isICloudAccountSignedIn = (FileManager.default.ubiquityIdentityToken != nil)
    }

    func attach(to store: QuranStore) {
        self.attachedStore = store
        refreshICloudAvailability()

        if externalObserver == nil {
            externalObserver = NotificationCenter.default.addObserver(
                forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
                object: NSUbiquitousKeyValueStore.default,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    self?.pullAndMergeFromCloud()
                }
            }
        }

        if identityObserver == nil {
            identityObserver = NotificationCenter.default.addObserver(
                forName: .NSUbiquityIdentityDidChange,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    self?.refreshICloudAvailability()
                    self?.pullAndMergeFromCloud()
                }
            }
        }

        guard store.iCloudSyncEnabled else { return }
        pullAndMergeFromCloud()
    }

    func recordDeletion(id: String) {
        let now = Date()
        deletedRecordIDs[id] = now
        // Prune tombstones older than 90 days so dictionary stays tiny
        let cutoff = now.addingTimeInterval(-90 * 86400)
        deletedRecordIDs = deletedRecordIDs.filter { $0.value >= cutoff }
        if let encoded = try? JSONEncoder().encode(deletedRecordIDs) {
            UserDefaults.standard.set(encoded, forKey: tombstonesUDKey)
        }
    }

    func scheduleDebouncedPush() {
        guard !isApplyingRemoteMerge,
              let store = attachedStore,
              store.iCloudSyncEnabled else { return }

        pushDebounceTask?.cancel()
        pushDebounceTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            guard !Task.isCancelled else { return }
            self?.pushNow()
        }
    }

    func manualSyncNow() {
        guard let store = attachedStore else { return }
        if !store.iCloudSyncEnabled {
            store.iCloudSyncEnabled = true
        }
        refreshICloudAvailability()
        isSyncing = true
        let ok = NSUbiquitousKeyValueStore.default.synchronize()
        pullAndMergeFromCloud()
        pushNow()
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            self.isSyncing = false
            if !self.isICloudAccountSignedIn {
                self.lastSyncNote = store.language == .english
                    ? "Sign in to iCloud in iOS Settings (requires signed iCloud entitlement)."
                    : "Masuk ke akun iCloud di Pengaturan iOS (butuh sertifikat iCloud aktif)."
            } else if ok {
                self.lastSyncNote = nil
            }
        }
    }

    func pushNow() {
        guard !isApplyingRemoteMerge,
              let store = attachedStore,
              store.iCloudSyncEnabled else { return }

        refreshICloudAvailability()
        let kvs = NSUbiquitousKeyValueStore.default
        let envelope = buildEnvelope(from: store)
        let notes = store.journalNotes

        if let envData = try? JSONEncoder().encode(envelope), envData.count < 700_000 {
            kvs.set(envData, forKey: envelopeKVSKey)
        }

        // Store journal notes in Ubiquity Documents container when available, plus KVS when compact (< 240 KB)
        if let notesData = try? JSONEncoder().encode(notes) {
            if notesData.count < 240_000 {
                kvs.set(notesData, forKey: notesKVSKey)
            }
            Task.detached(priority: .utility) {
                if let containerURL = FileManager.default.url(forUbiquityContainerIdentifier: nil) {
                    let docs = containerURL.appendingPathComponent("Documents", isDirectory: true)
                    try? FileManager.default.createDirectory(at: docs, withIntermediateDirectories: true)
                    let notesFile = docs.appendingPathComponent("QuranJournalNotes_v1.json")
                    try? notesData.write(to: notesFile, options: .atomic)
                }
            }
        }

        _ = kvs.synchronize()
        if isICloudAccountSignedIn {
            let now = Date()
            lastSyncedAt = now
            UserDefaults.standard.set(now.timeIntervalSince1970, forKey: lastSyncedUDKey)
        }
    }

    func pullAndMergeFromCloud() {
        guard let store = attachedStore, store.iCloudSyncEnabled else { return }
        refreshICloudAvailability()

        let kvs = NSUbiquitousKeyValueStore.default
        _ = kvs.synchronize()

        guard let envData = kvs.data(forKey: envelopeKVSKey),
              let remote = try? JSONDecoder().decode(QuranCloudEnvelope.self, from: envData) else {
            // First device on this iCloud account — seed cloud with local data
            if isICloudAccountSignedIn {
                pushNow()
            }
            return
        }

        var remoteNotes: [QuranJournalNote] = []
        if let notesData = kvs.data(forKey: notesKVSKey),
           let decoded = try? JSONDecoder().decode([QuranJournalNote].self, from: notesData) {
            remoteNotes = decoded
        }

        isApplyingRemoteMerge = true
        defer { isApplyingRemoteMerge = false }

        // Merge tombstones first
        for (id, ts) in remote.deletedRecordIDs {
            if let existing = deletedRecordIDs[id] {
                if ts > existing { deletedRecordIDs[id] = ts }
            } else {
                deletedRecordIDs[id] = ts
            }
        }
        if let encodedTombstones = try? JSONEncoder().encode(deletedRecordIDs) {
            UserDefaults.standard.set(encodedTombstones, forKey: tombstonesUDKey)
        }

        // 1. Last Read (latest timestamp wins)
        if let remoteLR = remote.lastRead {
            if let localLR = store.lastRead {
                if remoteLR.updatedAt > localLR.updatedAt {
                    store.lastRead = remoteLR
                }
            } else {
                store.lastRead = remoteLR
            }
        }

        // 2. Reading pages & streak
        let mergedPages = store.readPagesAllTime.union(remote.readPagesAllTime)
        if mergedPages != store.readPagesAllTime {
            store.readPagesAllTime = mergedPages
        }
        if remote.streakDays > store.streakDays {
            store.streakDays = remote.streakDays
        }

        // 3. Bookmarks (per-id newer updatedAt wins, respecting tombstones)
        var bmMap = Dictionary(uniqueKeysWithValues: store.bookmarks.map { ($0.id, $0) })
        for rbm in remote.bookmarks {
            if let local = bmMap[rbm.id] {
                if rbm.updatedAt > local.updatedAt {
                    bmMap[rbm.id] = rbm
                }
            } else {
                bmMap[rbm.id] = rbm
            }
        }
        let filteredBMs = bmMap.values
            .filter { item in
                guard let delAt = deletedRecordIDs["bm:\(item.id)"] else { return true }
                return item.updatedAt > delAt
            }
            .sorted { $0.updatedAt > $1.updatedAt }
        if filteredBMs != store.bookmarks {
            store.bookmarks = filteredBMs
        }

        // 4. Text Highlights
        var hlMap = Dictionary(uniqueKeysWithValues: store.textHighlights.map { ($0.id, $0) })
        for rhl in remote.textHighlights {
            if let local = hlMap[rhl.id] {
                if rhl.updatedAt > local.updatedAt {
                    hlMap[rhl.id] = rhl
                }
            } else {
                hlMap[rhl.id] = rhl
            }
        }
        let filteredHLs = hlMap.values
            .filter { item in
                guard let delAt = deletedRecordIDs["hl:\(item.id.uuidString)"] else { return true }
                return item.updatedAt > delAt
            }
            .sorted { $0.updatedAt > $1.updatedAt }
        if filteredHLs != store.textHighlights {
            store.textHighlights = filteredHLs
        }

        // 5. Journal Notes
        if !remoteNotes.isEmpty {
            var noteMap = Dictionary(uniqueKeysWithValues: store.journalNotes.map { ($0.id, $0) })
            for rNote in remoteNotes {
                if let local = noteMap[rNote.id] {
                    if rNote.updatedAt > local.updatedAt {
                        noteMap[rNote.id] = rNote
                    }
                } else {
                    noteMap[rNote.id] = rNote
                }
            }
            let mergedNotes = noteMap.values
                .filter { item in
                    guard let delAt = deletedRecordIDs["note:\(item.id.uuidString)"] else { return true }
                    return item.updatedAt > delAt
                }
                .sorted {
                    if $0.isPinned != $1.isPinned { return $0.isPinned && !$1.isPinned }
                    return $0.updatedAt > $1.updatedAt
                }
            if mergedNotes != store.journalNotes {
                store.journalNotes = mergedNotes
            }
        }

        // 6. Fasting, Worship, Mood Trail & Agenda Tasks
        let mergedFasts = store.fastedDateKeys.union(remote.fastedDateKeys)
        if mergedFasts != store.fastedDateKeys { store.fastedDateKeys = mergedFasts }
        if remote.qadhaTargetDays > store.qadhaTargetDays { store.qadhaTargetDays = remote.qadhaTargetDays }
        if remote.qadhaCompletedDays > store.qadhaCompletedDays { store.qadhaCompletedDays = remote.qadhaCompletedDays }

        let mergedRamFast = store.ramadanFastedDays.union(remote.ramadanFastedDays)
        if mergedRamFast != store.ramadanFastedDays { store.ramadanFastedDays = mergedRamFast }
        let mergedRamTarawih = store.ramadanTarawihDays.union(remote.ramadanTarawihDays)
        if mergedRamTarawih != store.ramadanTarawihDays { store.ramadanTarawihDays = mergedRamTarawih }
        let mergedRamJuz = store.ramadanCompletedJuz.union(remote.ramadanCompletedJuz)
        if mergedRamJuz != store.ramadanCompletedJuz { store.ramadanCompletedJuz = mergedRamJuz }

        var moods = store.dailyMoodByDate
        for (k, v) in remote.dailyMoodByDate where moods[k] == nil {
            moods[k] = v
        }
        if moods != store.dailyMoodByDate { store.dailyMoodByDate = moods }

        var worship = store.dailyWorshipByDate
        for (k, rEntry) in remote.dailyWorshipByDate {
            if var lEntry = worship[k] {
                lEntry.completedPrayers.formUnion(rEntry.completedPrayers)
                lEntry.readPages.formUnion(rEntry.readPages)
                lEntry.charityDone = lEntry.charityDone || rEntry.charityDone
                if lEntry.lastSurahNumber == nil {
                    lEntry.lastSurahNumber = rEntry.lastSurahNumber
                    lEntry.lastAyahNumber = rEntry.lastAyahNumber
                }
                worship[k] = lEntry
            } else {
                worship[k] = rEntry
            }
        }
        if worship != store.dailyWorshipByDate { store.dailyWorshipByDate = worship }

        var tasks = store.agendaTasksByDate
        for (dateKey, rList) in remote.agendaTasksByDate {
            var existing = tasks[dateKey] ?? []
            let existingIDs = Set(existing.map(\.id))
            for item in rList where !existingIDs.contains(item.id) {
                existing.append(item)
            }
            tasks[dateKey] = existing
        }
        if tasks != store.agendaTasksByDate { store.agendaTasksByDate = tasks }

        if isICloudAccountSignedIn {
            let now = Date()
            lastSyncedAt = now
            UserDefaults.standard.set(now.timeIntervalSince1970, forKey: lastSyncedUDKey)
        }
    }

    private func buildEnvelope(from store: QuranStore) -> QuranCloudEnvelope {
        QuranCloudEnvelope(
            modifiedAt: Date(),
            lastRead: store.lastRead,
            recentPositions: Array(store.recentPositions.prefix(12)),
            bookmarks: store.bookmarks,
            textHighlights: store.textHighlights,
            readPagesAllTime: Array(store.readPagesAllTime).sorted(),
            streakDays: store.streakDays,
            fastedDateKeys: Array(store.fastedDateKeys).sorted(),
            qadhaTargetDays: store.qadhaTargetDays,
            qadhaCompletedDays: store.qadhaCompletedDays,
            ramadanFastedDays: Array(store.ramadanFastedDays).sorted(),
            ramadanTarawihDays: Array(store.ramadanTarawihDays).sorted(),
            ramadanCompletedJuz: Array(store.ramadanCompletedJuz).sorted(),
            dailyMoodByDate: store.dailyMoodByDate,
            dailyWorshipByDate: store.dailyWorshipByDate,
            agendaTasksByDate: store.agendaTasksByDate,
            homeWidgetSlots: store.homeWidgetSlots,
            deletedRecordIDs: deletedRecordIDs,
            languageRaw: store.language.rawValue,
            selectedThemeRaw: store.selectedTheme.rawValue,
            appearanceModeRaw: store.appearanceMode.rawValue,
            arabicFontRaw: store.arabicFontChoice.rawValue,
            arabicFontSize: store.arabicFontSize,
            translationFontSize: store.translationFontSize,
            arabicLineSpacing: store.arabicLineSpacing,
            readerDisplayModeRaw: store.readerDisplayMode.rawValue,
            selectedReciterRaw: store.selectedReciter.rawValue,
            dailyPageGoal: store.dailyPageGoal,
            prayerCityPresetID: store.prayerCityPresetID,
            hijriMethodRaw: store.hijriMethod.rawValue,
            hijriDayOffset: store.hijriDayOffset,
            hifzBlurModeRaw: store.hifzBlurMode.rawValue
        )
    }

    func statusSubtitle(isEN: Bool, syncEnabled: Bool) -> String {
        guard syncEnabled else {
            return isEN ? "Paused · Stored locally on this iPhone" : "Dijeda · Tersimpan lokal di iPhone ini"
        }
        if let note = lastSyncNote, !note.isEmpty {
            return note
        }
        if !isICloudAccountSignedIn {
            return isEN
                ? "Local vault active · iCloud sync connects automatically when signed in"
                : "Tersimpan lokal · Otomatis tersinkron saat akun iCloud aktif"
        }
        if let lastSyncedAt {
            let rel = RelativeDateTimeFormatter()
            rel.unitsStyle = .short
            rel.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
            let ago = rel.localizedString(for: lastSyncedAt, relativeTo: Date())
            return isEN ? "Synced with iCloud · \(ago)" : "Tersinkron ke iCloud · \(ago)"
        }
        return isEN ? "Connected to native iCloud" : "Terhubung ke native iCloud"
    }
}

