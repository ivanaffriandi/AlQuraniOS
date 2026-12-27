import Foundation
import UIKit
import UniformTypeIdentifiers
import Combine

// MARK: - Native Apple iCloud Sync, Full Backup & Fresh-Install Recovery Engine
// Production-ready native Apple iCloud synchronization (NSUbiquitousKeyValueStore + Ubiquity Container)
// paired with universal compressed `.qbackup` archives (including Journal Notes, Photos & Voice Notes).

struct QuranCloudEnvelope: Codable, Sendable {
    var schemaVersion: Int = 2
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
    var confirmedRamadanStartYear: Int? = nil
    var hasConfiguredRamadanStartOnce: Bool? = nil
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
    var hifzRevealStyleRaw: String? = nil
    var audioLyricBarModeRaw: String? = nil
}

struct QuranFullBackupArchive: Codable, Sendable {
    var formatVersion: Int = 2
    var createdAt: Date
    var deviceName: String
    var envelope: QuranCloudEnvelope
    var journalNotes: [QuranJournalNote]
    var journalPhotosBase64: [String: String]
    var journalVoiceNotesBase64: [String: String]? = nil
}

struct QuranBackupSummary: Equatable, Sendable {
    let modifiedAt: Date
    let lastSurahNumber: Int?
    let lastAyahNumber: Int?
    let notesCount: Int
    let highlightsCount: Int
    let bookmarksCount: Int
    let readPagesCount: Int
    let fastedDaysCount: Int

    var hasMeaningfulContent: Bool {
        lastSurahNumber != nil
            || notesCount > 0
            || highlightsCount > 0
            || bookmarksCount > 0
            || readPagesCount > 0
            || fastedDaysCount > 0
    }
}

@MainActor
final class QuranCloudSyncService: NSObject, ObservableObject, UIDocumentPickerDelegate {
    static let shared = QuranCloudSyncService()

    @Published private(set) var isICloudAccountSignedIn: Bool = false
    @Published private(set) var isSyncing: Bool = false
    @Published private(set) var lastSyncedAt: Date? = nil
    @Published private(set) var lastBackupAt: Date? = nil
    @Published private(set) var lastSyncNote: String? = nil
    @Published private(set) var discoveredCloudBackup: QuranBackupSummary? = nil
    @Published var hasDismissedOnboardingRestorePrompt: Bool = false

    private let envelopeKVSKey = "alquran.icloud.envelope.v1"
    private let notesKVSKey = "alquran.icloud.journalNotes.v1"
    private let lastSyncedUDKey = "alquran.icloud.lastSyncedAt"
    private let lastBackupUDKey = "alquran.icloud.lastBackupAt"
    private let tombstonesUDKey = "alquran.icloud.deletedRecordIDs.v1"
    private let ubiquityFullBackupFileName = "AlQuran_FullBackup_Latest.qbackup"

    private weak var attachedStore: QuranStore?
    private var pushDebounceTask: Task<Void, Never>?
    private var isApplyingRemoteMerge: Bool = false
    private var externalObserver: NSObjectProtocol?
    private var identityObserver: NSObjectProtocol?
    private var deletedRecordIDs: [String: Date] = [:]
    private var pendingImportCompletion: ((Bool) -> Void)?
    private var isExportingDocument: Bool = false

    /// Cached embedded provisioning profile string (`nil` on App Store distribution builds where Apple strips `embedded.mobileprovision`).
    private static let embeddedProvisionASCII: String? = {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let raw = try? Data(contentsOf: url) else {
            return nil
        }
        return String(data: raw, encoding: .isoLatin1)
    }()

    /// Dynamically resolves whether `NSUbiquitousKeyValueStore` is entitled and ready (automatically active on App Store & Apple-Developer-signed builds whenever the user is signed into iCloud).
    private static var hasNativeKVSEntitlement: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        if let ascii = embeddedProvisionASCII {
            return ascii.contains("com.apple.developer.ubiquity-kvstore-identifier")
        }
        return FileManager.default.ubiquityIdentityToken != nil
        #endif
    }

    /// Dynamically resolves whether the `iCloud.com.ivanaffriandi.alquran` Ubiquity Container is entitled and ready.
    private static var hasNativeUbiquityContainerEntitlement: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        if let ascii = embeddedProvisionASCII {
            return ascii.contains("com.apple.developer.icloud-container-identifiers")
                || ascii.contains("com.apple.developer.ubiquity-container-identifiers")
        }
        return FileManager.default.ubiquityIdentityToken != nil
        #endif
    }

    /// True when the device has an active Apple ID / iCloud session signed in (`FileManager.default.ubiquityIdentityToken != nil`).
    var isDeviceSignedIntoAppleICloud: Bool {
        FileManager.default.ubiquityIdentityToken != nil
    }

    private override init() {
        super.init()
        if let ts = UserDefaults.standard.object(forKey: lastSyncedUDKey) as? Double, ts > 0 {
            lastSyncedAt = Date(timeIntervalSince1970: ts)
        }
        if let bts = UserDefaults.standard.object(forKey: lastBackupUDKey) as? Double, bts > 0 {
            lastBackupAt = Date(timeIntervalSince1970: bts)
        }
        if let data = UserDefaults.standard.data(forKey: tombstonesUDKey),
           let decoded = try? JSONDecoder().decode([String: Date].self, from: data) {
            deletedRecordIDs = decoded
        }
        refreshICloudAvailability()
    }

    func refreshICloudAvailability() {
        isICloudAccountSignedIn = Self.hasNativeKVSEntitlement && (FileManager.default.ubiquityIdentityToken != nil)
    }

    func attach(to store: QuranStore) {
        self.attachedStore = store
        refreshICloudAvailability()

        if Self.hasNativeKVSEntitlement && externalObserver == nil {
            externalObserver = NotificationCenter.default.addObserver(
                forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
                object: NSUbiquitousKeyValueStore.default,
                queue: .main
            ) { _ in
                Task { @MainActor in
                    let svc = QuranCloudSyncService.shared
                    if svc.attachedStore?.hasCompletedOnboarding == true {
                        svc.pullAndMergeFromCloud()
                    } else {
                        svc.probeCloudBackupForRecovery()
                    }
                }
            }
        }

        if Self.hasNativeKVSEntitlement && identityObserver == nil {
            identityObserver = NotificationCenter.default.addObserver(
                forName: .NSUbiquityIdentityDidChange,
                object: nil,
                queue: .main
            ) { _ in
                Task { @MainActor in
                    let svc = QuranCloudSyncService.shared
                    svc.refreshICloudAvailability()
                    if svc.attachedStore?.hasCompletedOnboarding == true {
                        svc.pullAndMergeFromCloud()
                    } else {
                        svc.probeCloudBackupForRecovery()
                    }
                }
            }
        }

        // On fresh install (onboarding not completed yet), probe iCloud WITHOUT overwriting cloud with empty state!
        if !store.hasCompletedOnboarding {
            probeCloudBackupForRecovery()
            return
        }

        guard store.iCloudSyncEnabled else { return }
        pullAndMergeFromCloud()
    }

    /// Probes native iCloud (KVS + background Ubiquity Container) safely without ever blocking the main thread on Sideloadly or unentitled installs.
    func probeCloudBackupForRecovery() {
        refreshICloudAvailability()
        guard Self.hasNativeKVSEntitlement, isICloudAccountSignedIn else {
            discoveredCloudBackup = nil
            return
        }
        let kvs = NSUbiquitousKeyValueStore.default
        _ = kvs.synchronize()

        // 1. Fast non-blocking check of NSUbiquitousKeyValueStore envelope + notes
        if let envData = kvs.data(forKey: envelopeKVSKey),
           let remote = try? JSONDecoder().decode(QuranCloudEnvelope.self, from: envData) {
            var remoteNotes: [QuranJournalNote] = []
            if let notesData = kvs.data(forKey: notesKVSKey),
               let decoded = try? JSONDecoder().decode([QuranJournalNote].self, from: notesData) {
                remoteNotes = decoded
            }
            let summary = Self.summarize(envelope: remote, notes: remoteNotes)
            if summary.hasMeaningfulContent {
                discoveredCloudBackup = summary
            }
        } else {
            discoveredCloudBackup = nil
        }

        // 2. Check full backup archive in iCloud Ubiquity Container strictly on a background thread (per Apple FileManager requirement)
        guard Self.hasNativeUbiquityContainerEntitlement else { return }
        let fileName = ubiquityFullBackupFileName
        Task.detached(priority: .utility) {
            guard FileManager.default.ubiquityIdentityToken != nil,
                  let containerURL = FileManager.default.url(forUbiquityContainerIdentifier: nil) else {
                return
            }
            let fileURL = containerURL
                .appendingPathComponent("Documents", isDirectory: true)
                .appendingPathComponent(fileName)
            guard let raw = try? Data(contentsOf: fileURL),
                  let archive = Self.decodeBackupData(raw) else {
                return
            }
            let summary = Self.summarize(envelope: archive.envelope, notes: archive.journalNotes)
            guard summary.hasMeaningfulContent else { return }
            await MainActor.run {
                QuranCloudSyncService.shared.discoveredCloudBackup = summary
            }
        }
    }

    nonisolated private static func summarize(envelope: QuranCloudEnvelope, notes: [QuranJournalNote]) -> QuranBackupSummary {
        QuranBackupSummary(
            modifiedAt: envelope.modifiedAt,
            lastSurahNumber: envelope.lastRead?.surahNumber,
            lastAyahNumber: envelope.lastRead?.ayahNumber,
            notesCount: notes.count,
            highlightsCount: envelope.textHighlights.count,
            bookmarksCount: envelope.bookmarks.filter(\.isBookmarked).count,
            readPagesCount: envelope.readPagesAllTime.count,
            fastedDaysCount: envelope.fastedDateKeys.count + envelope.ramadanFastedDays.count
        )
    }

    /// Restores the detected native iCloud backup (Ubiquity Container or KVS) into the live store!
    @discardableResult
    func restoreFromNativeICloudBackup() -> Bool {
        guard let store = attachedStore else { return false }
        refreshICloudAvailability()
        guard Self.hasNativeKVSEntitlement, isICloudAccountSignedIn else { return false }
        let kvs = NSUbiquitousKeyValueStore.default
        _ = kvs.synchronize()

        // Fall back or primary restore from KVS envelope + notes first if unentitled, or Ubiquity if signed in
        if Self.hasNativeUbiquityContainerEntitlement,
           let containerURL = FileManager.default.url(forUbiquityContainerIdentifier: nil) {
            let docs = containerURL.appendingPathComponent("Documents", isDirectory: true)
            let fileURL = docs.appendingPathComponent(ubiquityFullBackupFileName)
            if let raw = try? Data(contentsOf: fileURL),
               let archive = Self.decodeBackupData(raw) {
                applyFullRestore(archive: archive, to: store)
                return true
            }
        }

        // Fall back to KVS envelope + notes
        if let envData = kvs.data(forKey: envelopeKVSKey),
           let remote = try? JSONDecoder().decode(QuranCloudEnvelope.self, from: envData) {
            var remoteNotes: [QuranJournalNote] = []
            if let notesData = kvs.data(forKey: notesKVSKey),
               let decoded = try? JSONDecoder().decode([QuranJournalNote].self, from: notesData) {
                remoteNotes = decoded
            } else if isICloudAccountSignedIn,
                      let containerURL = FileManager.default.url(forUbiquityContainerIdentifier: nil) {
                let notesFile = containerURL.appendingPathComponent("Documents/QuranJournalNotes_v1.json")
                if let nd = try? Data(contentsOf: notesFile),
                   let decoded = try? JSONDecoder().decode([QuranJournalNote].self, from: nd) {
                    remoteNotes = decoded
                }
            }
            let archive = QuranFullBackupArchive(
                createdAt: remote.modifiedAt,
                deviceName: UIDevice.current.name,
                envelope: remote,
                journalNotes: remoteNotes,
                journalPhotosBase64: [:]
            )
            applyFullRestore(archive: archive, to: store)
            return true
        }

        return false
    }

    /// Creates a full compressed `.qbackup` snapshot, pushes to native iCloud, AND presents the iOS "Save to iCloud Drive" sheet so the user always has a recoverable iCloud Drive backup file!
    func exportFullBackupToICloudDrive() {
        guard let store = attachedStore else { return }
        isSyncing = true
        pushNow()

        let envelope = buildEnvelope(from: store)
        let notes = store.journalNotes
        let deviceName = UIDevice.current.name
        let photosDir = JournalPhotoStorage.directoryURL
        let voicesDir = JournalVoiceNoteStorage.directoryURL

        Task { @MainActor in
            let tempURL = await Task.detached(priority: .userInitiated) { () -> URL? in
                let archive = Self.assembleFullBackupArchive(
                    envelope: envelope,
                    notes: notes,
                    deviceName: deviceName,
                    photosDirURL: photosDir,
                    voicesDirURL: voicesDir
                )
                guard let encodedData = Self.encodeBackupArchive(archive) else { return nil }
                let formatter = DateFormatter()
                formatter.locale = Locale(identifier: "en_US_POSIX")
                formatter.dateFormat = "yyyy-MM-dd"
                let dateStamp = formatter.string(from: Date())
                let fileName = "AlQuran-Backup-\(dateStamp).qbackup"
                let dstURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
                do {
                    try encodedData.write(to: dstURL, options: .atomic)
                    return dstURL
                } catch {
                    return nil
                }
            }.value

            guard let tempURL else {
                self.isSyncing = false
                return
            }

            let now = Date()
            self.lastBackupAt = now
            UserDefaults.standard.set(now.timeIntervalSince1970, forKey: self.lastBackupUDKey)
            self.isSyncing = false

            self.isExportingDocument = true
            let picker = UIDocumentPickerViewController(forExporting: [tempURL], asCopy: true)
            picker.delegate = self
            picker.shouldShowFileExtensions = true
            Self.presentOnTopController(picker)
        }
    }

    /// Opens the native iOS Document Picker (defaulting to iCloud Drive) to select and restore any `.qbackup` or `.json` backup snapshot.
    func presentRestoreFromICloudDrivePicker(completion: ((Bool) -> Void)? = nil) {
        pendingImportCompletion = completion
        isExportingDocument = false
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.data, .item, .json], asCopy: true)
        picker.allowsMultipleSelection = false
        picker.delegate = self
        Self.presentOnTopController(picker)
    }

    nonisolated func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        Task { @MainActor in
            if self.isExportingDocument {
                self.isExportingDocument = false
                if let store = self.attachedStore {
                    QuranHaptics.success()
                    store.showSavedFeedback(
                        L.m(
                            store.language,
                            en: "Saved to iCloud",
                            id: "Tersimpan ke iCloud",
                            nl: "Opgeslagen in iCloud",
                            fr: "Enregistré sur iCloud",
                            de: "In iCloud gespeichert",
                            zh: "已备份至 iCloud",
                            ja: "iCloudにバックアップしました"
                        )
                    )
                }
                return
            }

            guard let url = urls.first, let store = self.attachedStore else {
                self.pendingImportCompletion?(false)
                self.pendingImportCompletion = nil
                return
            }

            let archive = await Task.detached(priority: .userInitiated) { () -> QuranFullBackupArchive? in
                let scoped = url.startAccessingSecurityScopedResource()
                defer {
                    if scoped { url.stopAccessingSecurityScopedResource() }
                }
                guard let raw = try? Data(contentsOf: url) else { return nil }
                return Self.decodeBackupData(raw)
            }.value

            guard let archive else {
                store.showToast(
                    L.m(
                        store.language,
                        en: "Invalid backup file",
                        id: "File cadangan tidak valid",
                        nl: "Ongeldig back-upbestand",
                        fr: "Fichier de sauvegarde invalide",
                        de: "Ungültige Sicherungsdatei",
                        zh: "备份文件无效",
                        ja: "無効なバックアップファイルです"
                    )
                )
                self.pendingImportCompletion?(false)
                self.pendingImportCompletion = nil
                return
            }

            self.applyFullRestore(archive: archive, to: store)
            let cb = self.pendingImportCompletion
            self.pendingImportCompletion = nil
            cb?(true)
        }
    }

    nonisolated func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        Task { @MainActor in
            self.isExportingDocument = false
            let cb = self.pendingImportCompletion
            self.pendingImportCompletion = nil
            cb?(false)
        }
    }

    private static func presentOnTopController(_ vc: UIViewController) {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
              let root = scene.windows.first(where: \.isKeyWindow)?.rootViewController ?? scene.windows.first?.rootViewController else {
            return
        }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        if let pop = vc.popoverPresentationController {
            pop.sourceView = top.view
            pop.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
        }
        top.present(vc, animated: true)
    }

    nonisolated private static func encodeBackupArchive(_ archive: QuranFullBackupArchive) -> Data? {
        guard let rawJSON = try? JSONEncoder().encode(archive) else { return nil }
        if let compressed = try? (rawJSON as NSData).compressed(using: .zlib) as Data {
            var magic = Data("AQBK2".utf8)
            magic.append(compressed)
            return magic
        }
        return rawJSON
    }

    nonisolated private static func decodeBackupData(_ data: Data) -> QuranFullBackupArchive? {
        let magic = Data("AQBK2".utf8)
        let jsonData: Data
        if data.starts(with: magic) {
            let payload = data.dropFirst(magic.count)
            guard let decompressed = try? (Data(payload) as NSData).decompressed(using: .zlib) as Data else {
                return nil
            }
            jsonData = decompressed
        } else if let decompressed = try? (data as NSData).decompressed(using: .zlib) as Data {
            jsonData = decompressed
        } else {
            jsonData = data
        }

        if let full = try? JSONDecoder().decode(QuranFullBackupArchive.self, from: jsonData) {
            return full
        }
        // Backward compatibility if user imports a raw QuranCloudEnvelope JSON
        if let env = try? JSONDecoder().decode(QuranCloudEnvelope.self, from: jsonData) {
            return QuranFullBackupArchive(
                createdAt: env.modifiedAt,
                deviceName: "iCloud",
                envelope: env,
                journalNotes: [],
                journalPhotosBase64: [:]
            )
        }
        return nil
    }

    nonisolated private static func assembleFullBackupArchive(
        envelope: QuranCloudEnvelope,
        notes: [QuranJournalNote],
        deviceName: String,
        photosDirURL: URL,
        voicesDirURL: URL
    ) -> QuranFullBackupArchive {
        var photosBase64: [String: String] = [:]
        var voicesBase64: [String: String] = [:]

        for note in notes {
            for block in note.blocks {
                switch block {
                case .photo(_, let fileName, _):
                    if !fileName.isEmpty && photosBase64[fileName] == nil {
                        let fileURL = photosDirURL.appendingPathComponent(fileName)
                        if let data = try? Data(contentsOf: fileURL), data.count < 4_500_000 {
                            photosBase64[fileName] = data.base64EncodedString()
                        }
                    }
                case .voiceNote(_, let fileName, _, _):
                    if !fileName.isEmpty && voicesBase64[fileName] == nil {
                        let fileURL = voicesDirURL.appendingPathComponent(fileName)
                        if let data = try? Data(contentsOf: fileURL), data.count < 4_500_000 {
                            voicesBase64[fileName] = data.base64EncodedString()
                        }
                    }
                default:
                    break
                }
            }
        }

        return QuranFullBackupArchive(
            createdAt: Date(),
            deviceName: deviceName,
            envelope: envelope,
            journalNotes: notes,
            journalPhotosBase64: photosBase64,
            journalVoiceNotesBase64: voicesBase64.isEmpty ? nil : voicesBase64
        )
    }

    private func applyFullRestore(archive: QuranFullBackupArchive, to store: QuranStore) {
        isApplyingRemoteMerge = true
        defer { isApplyingRemoteMerge = false }

        // 1. Restore embedded Journal photos & voice notes to disk first
        for (fileName, b64) in archive.journalPhotosBase64 {
            guard !fileName.isEmpty, let imgData = Data(base64Encoded: b64) else { continue }
            let dst = JournalPhotoStorage.directoryURL.appendingPathComponent(fileName)
            if !FileManager.default.fileExists(atPath: dst.path) {
                try? imgData.write(to: dst, options: .atomic)
            }
        }
        if let voiceMap = archive.journalVoiceNotesBase64 {
            for (fileName, b64) in voiceMap {
                guard !fileName.isEmpty, let audioData = Data(base64Encoded: b64) else { continue }
                let dst = JournalVoiceNoteStorage.fileURL(named: fileName)
                if !FileManager.default.fileExists(atPath: dst.path) {
                    try? audioData.write(to: dst, options: .atomic)
                }
            }
        }

        let r = archive.envelope

        // 2. Restore user reading data, bookmarks, highlights, notes, worship, fasting & widgets
        if let lr = r.lastRead {
            store.lastRead = lr
        }
        if !r.recentPositions.isEmpty {
            store.recentPositions = r.recentPositions
        }
        if !r.readPagesAllTime.isEmpty {
            store.readPagesAllTime.formUnion(r.readPagesAllTime)
        }
        if r.streakDays > store.streakDays {
            store.streakDays = r.streakDays
        }

        // Merge Bookmarks
        var bmMap = Dictionary(uniqueKeysWithValues: store.bookmarks.map { ($0.id, $0) })
        for item in r.bookmarks {
            if let existing = bmMap[item.id] {
                if item.updatedAt >= existing.updatedAt { bmMap[item.id] = item }
            } else {
                bmMap[item.id] = item
            }
        }
        store.bookmarks = bmMap.values.sorted { $0.updatedAt > $1.updatedAt }

        // Merge Highlights
        var hlMap = Dictionary(uniqueKeysWithValues: store.textHighlights.map { ($0.id, $0) })
        for item in r.textHighlights {
            if let existing = hlMap[item.id] {
                if item.updatedAt >= existing.updatedAt { hlMap[item.id] = item }
            } else {
                hlMap[item.id] = item
            }
        }
        store.textHighlights = hlMap.values.sorted { $0.updatedAt > $1.updatedAt }

        // Merge Journal Notes
        if !archive.journalNotes.isEmpty {
            var noteMap = Dictionary(uniqueKeysWithValues: store.journalNotes.map { ($0.id, $0) })
            for item in archive.journalNotes {
                if let existing = noteMap[item.id] {
                    if item.updatedAt >= existing.updatedAt { noteMap[item.id] = item }
                } else {
                    noteMap[item.id] = item
                }
            }
            store.journalNotes = noteMap.values.sorted {
                if $0.isPinned != $1.isPinned { return $0.isPinned && !$1.isPinned }
                return $0.updatedAt > $1.updatedAt
            }
        }

        store.fastedDateKeys.formUnion(r.fastedDateKeys)
        if r.qadhaTargetDays > 0 { store.qadhaTargetDays = max(store.qadhaTargetDays, r.qadhaTargetDays) }
        if r.qadhaCompletedDays > 0 { store.qadhaCompletedDays = max(store.qadhaCompletedDays, r.qadhaCompletedDays) }
        store.ramadanFastedDays.formUnion(r.ramadanFastedDays)
        store.ramadanTarawihDays.formUnion(r.ramadanTarawihDays)
        store.ramadanCompletedJuz.formUnion(r.ramadanCompletedJuz)
        if let cy = r.confirmedRamadanStartYear, cy > 0 { store.confirmedRamadanStartYear = cy }
        if r.hasConfiguredRamadanStartOnce == true { store.hasConfiguredRamadanStartOnce = true }

        var moods = store.dailyMoodByDate
        for (k, v) in r.dailyMoodByDate { moods[k] = v }
        store.dailyMoodByDate = moods

        var worship = store.dailyWorshipByDate
        for (k, rEntry) in r.dailyWorshipByDate {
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
        store.dailyWorshipByDate = worship

        var tasks = store.agendaTasksByDate
        for (dateKey, rList) in r.agendaTasksByDate {
            var existing = tasks[dateKey] ?? []
            let ids = Set(existing.map(\.id))
            for item in rList where !ids.contains(item.id) { existing.append(item) }
            tasks[dateKey] = existing
        }
        store.agendaTasksByDate = tasks

        if !r.homeWidgetSlots.isEmpty {
            store.homeWidgetSlots = r.homeWidgetSlots
        }

        // 3. Restore Preferences
        if let lang = AppLanguage(rawValue: r.languageRaw) { store.language = lang }
        if let theme = QuranAppTheme(rawValue: r.selectedThemeRaw) { store.selectedTheme = theme }
        if let appMode = AppearanceMode(rawValue: r.appearanceModeRaw) { store.appearanceMode = appMode }
        if let font = ArabicFontChoice(rawValue: r.arabicFontRaw) { store.arabicFontChoice = font }
        if r.arabicFontSize >= 18 { store.arabicFontSize = r.arabicFontSize }
        if r.translationFontSize >= 10.5 { store.translationFontSize = r.translationFontSize }
        if r.arabicLineSpacing >= 4 { store.arabicLineSpacing = r.arabicLineSpacing }
        if let rMode = ReaderDisplayMode(rawValue: r.readerDisplayModeRaw) { store.readerDisplayMode = rMode }
        if let rec = QuranReciter(rawValue: r.selectedReciterRaw) { store.selectedReciter = rec }
        if r.dailyPageGoal > 0 { store.dailyPageGoal = r.dailyPageGoal }
        if !r.prayerCityPresetID.isEmpty { store.prayerCityPresetID = r.prayerCityPresetID }
        if let hMethod = HijriCalendarMethod(rawValue: r.hijriMethodRaw) { store.hijriMethod = hMethod }
        store.hijriDayOffset = max(-2, min(2, r.hijriDayOffset))
        if let hBlur = HifzBlurMode(rawValue: r.hifzBlurModeRaw) { store.hifzBlurMode = hBlur }
        if let rawStyle = r.hifzRevealStyleRaw, let hStyle = HifzRevealStyle(rawValue: rawStyle) {
            store.hifzRevealStyle = hStyle
        }
        if let rawLyric = r.audioLyricBarModeRaw, let lMode = AudioLyricBarMode(rawValue: rawLyric) {
            store.audioLyricBarMode = lMode
        }

        store.recalculateUnifiedHabitStreak()
        store.syncWidgetSharedDefaults()

        let now = Date()
        lastSyncedAt = now
        lastBackupAt = now
        UserDefaults.standard.set(now.timeIntervalSince1970, forKey: lastSyncedUDKey)
        UserDefaults.standard.set(now.timeIntervalSince1970, forKey: lastBackupUDKey)
        discoveredCloudBackup = nil
        hasDismissedOnboardingRestorePrompt = true

        QuranHaptics.success()
        store.showSavedFeedback(
            L.m(
                store.language,
                en: "Backup restored",
                id: "Cadangan berhasil dipulihkan",
                nl: "Back-up hersteld",
                fr: "Sauvegarde restaurée",
                de: "Sicherung wiederhergestellt",
                zh: "已恢复 iCloud 备份",
                ja: "バックアップを復元しました"
            )
        )
    }

    func recordDeletion(id: String) {
        let now = Date()
        deletedRecordIDs[id] = now
        let cutoff = now.addingTimeInterval(-90 * 86400)
        deletedRecordIDs = deletedRecordIDs.filter { $0.value >= cutoff }
        if let encoded = try? JSONEncoder().encode(deletedRecordIDs) {
            UserDefaults.standard.set(encoded, forKey: tombstonesUDKey)
        }
    }

    func clearDeletion(id: String) {
        guard deletedRecordIDs.removeValue(forKey: id) != nil else { return }
        if let encoded = try? JSONEncoder().encode(deletedRecordIDs) {
            UserDefaults.standard.set(encoded, forKey: tombstonesUDKey)
        }
    }

    func scheduleDebouncedPush() {
        guard !isApplyingRemoteMerge,
              let store = attachedStore,
              store.hasCompletedOnboarding else { return }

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
        let canSyncNatively = Self.hasNativeKVSEntitlement && isICloudAccountSignedIn
        let ok = canSyncNatively ? NSUbiquitousKeyValueStore.default.synchronize() : false
        if canSyncNatively {
            pullAndMergeFromCloud()
            pushNow()
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 420_000_000)
            self.isSyncing = false
            if canSyncNatively {
                let now = Date()
                self.lastSyncedAt = now
                UserDefaults.standard.set(now.timeIntervalSince1970, forKey: self.lastSyncedUDKey)
                self.lastSyncNote = nil
                QuranHaptics.success()
                store.showSavedFeedback(
                    L.m(
                        store.language,
                        en: "iCloud synced",
                        id: "iCloud tersinkron",
                        nl: "iCloud gesynchroniseerd",
                        fr: "iCloud synchronisé",
                        de: "iCloud synchronisiert",
                        zh: "iCloud 已同步",
                        ja: "iCloud同期完了"
                    )
                )
            } else if !self.isDeviceSignedIntoAppleICloud {
                self.lastSyncNote = L.m(
                    store.language,
                    en: "Sign in to iCloud in iPhone Settings to sync automatically.",
                    id: "Masuk ke akun iCloud di Pengaturan iPhone untuk sinkron otomatis.",
                    nl: "Log in bij iCloud in iPhone-instellingen voor automatische synchronisatie.",
                    fr: "Connectez-vous à iCloud dans Réglages pour synchroniser automatiquement.",
                    de: "Melde dich in den iPhone-Einstellungen bei iCloud an, um automatisch zu synchronisieren.",
                    zh: "请在 iPhone 设置中登录 iCloud 以启用自动同步。",
                    ja: "自動同期するにはiPhoneの「設定」からiCloudにサインインしてください。"
                )
            } else if ok {
                self.lastSyncNote = nil
            } else {
                // Device is signed into Apple ID, or running before App Store container activation: offer clean one-tap iCloud Drive snapshot
                self.lastSyncNote = nil
                self.exportFullBackupToICloudDrive()
            }
        }
    }

    private static func localAutoVaultFileURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("LocalVaultBackups", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("AlQuran_AutoVault_Latest.qbackup")
    }

    func pushNow() {
        guard !isApplyingRemoteMerge,
              let store = attachedStore,
              store.hasCompletedOnboarding else { return }

        refreshICloudAvailability()
        let canPushICloud = store.iCloudSyncEnabled && Self.hasNativeKVSEntitlement && isICloudAccountSignedIn

        // Lightweight O(1) value-type snapshot on MainActor; all JSON encoding, photo/audio disk reads,
        // Base64 conversion, zlib compression, local rolling `.qbackup` vault write, and Ubiquity writes execute off the main thread!
        let envelope = buildEnvelope(from: store)
        let notes = store.journalNotes
        let deviceName = UIDevice.current.name
        let photosDir = JournalPhotoStorage.directoryURL
        let voicesDir = JournalVoiceNoteStorage.directoryURL
        let envKey = envelopeKVSKey
        let nKey = notesKVSKey
        let backupFileName = ubiquityFullBackupFileName
        let hasUbiquity = canPushICloud && Self.hasNativeUbiquityContainerEntitlement
        let localVaultURL = Self.localAutoVaultFileURL()

        Task.detached(priority: .utility) {
            let fullArchive = Self.assembleFullBackupArchive(
                envelope: envelope,
                notes: notes,
                deviceName: deviceName,
                photosDirURL: photosDir,
                voicesDirURL: voicesDir
            )
            let encodedFullArchive = Self.encodeBackupArchive(fullArchive)
            if let encodedFullArchive {
                try? encodedFullArchive.write(to: localVaultURL, options: .atomic)
            }

            guard canPushICloud else { return }
            let envData = try? JSONEncoder().encode(envelope)
            let notesData = try? JSONEncoder().encode(notes)

            if hasUbiquity,
               FileManager.default.ubiquityIdentityToken != nil,
               let containerURL = FileManager.default.url(forUbiquityContainerIdentifier: nil) {
                let docs = containerURL.appendingPathComponent("Documents", isDirectory: true)
                try? FileManager.default.createDirectory(at: docs, withIntermediateDirectories: true)
                if let notesData {
                    let notesFile = docs.appendingPathComponent("QuranJournalNotes_v1.json")
                    try? notesData.write(to: notesFile, options: .atomic)
                }
                if let encodedFullArchive {
                    let backupFile = docs.appendingPathComponent(backupFileName)
                    try? encodedFullArchive.write(to: backupFile, options: .atomic)
                }
            }

            await MainActor.run {
                let svc = QuranCloudSyncService.shared
                guard !svc.isApplyingRemoteMerge else { return }
                let kvs = NSUbiquitousKeyValueStore.default
                if let envData, envData.count < 700_000 {
                    kvs.set(envData, forKey: envKey)
                }
                if let notesData, notesData.count < 240_000 {
                    kvs.set(notesData, forKey: nKey)
                }
                _ = kvs.synchronize()
                if svc.isICloudAccountSignedIn {
                    let now = Date()
                    svc.lastSyncedAt = now
                    svc.lastBackupAt = now
                    UserDefaults.standard.set(now.timeIntervalSince1970, forKey: svc.lastSyncedUDKey)
                    UserDefaults.standard.set(now.timeIntervalSince1970, forKey: svc.lastBackupUDKey)
                }
            }
        }
    }

    func pullAndMergeFromCloud() {
        guard let store = attachedStore, store.iCloudSyncEnabled else { return }
        refreshICloudAvailability()
        guard Self.hasNativeKVSEntitlement, isICloudAccountSignedIn else { return }

        let kvs = NSUbiquitousKeyValueStore.default
        _ = kvs.synchronize()

        guard let envData = kvs.data(forKey: envelopeKVSKey),
              let remote = try? JSONDecoder().decode(QuranCloudEnvelope.self, from: envData) else {
            if isICloudAccountSignedIn && store.hasCompletedOnboarding {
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

        if let remoteLR = remote.lastRead {
            if let localLR = store.lastRead {
                if remoteLR.updatedAt > localLR.updatedAt {
                    store.lastRead = remoteLR
                }
            } else {
                store.lastRead = remoteLR
            }
        }

        let mergedPages = store.readPagesAllTime.union(remote.readPagesAllTime)
        if mergedPages != store.readPagesAllTime {
            store.readPagesAllTime = mergedPages
        }
        if remote.streakDays > store.streakDays {
            store.streakDays = remote.streakDays
        }

        var bmMap = Dictionary(uniqueKeysWithValues: store.bookmarks.map { ($0.id, $0) })
        for rbm in remote.bookmarks {
            if let local = bmMap[rbm.id] {
                if rbm.updatedAt > local.updatedAt { bmMap[rbm.id] = rbm }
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
        if filteredBMs != store.bookmarks { store.bookmarks = filteredBMs }

        var hlMap = Dictionary(uniqueKeysWithValues: store.textHighlights.map { ($0.id, $0) })
        for rhl in remote.textHighlights {
            if let local = hlMap[rhl.id] {
                if rhl.updatedAt > local.updatedAt { hlMap[rhl.id] = rhl }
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
        if filteredHLs != store.textHighlights { store.textHighlights = filteredHLs }

        if !remoteNotes.isEmpty {
            var noteMap = Dictionary(uniqueKeysWithValues: store.journalNotes.map { ($0.id, $0) })
            for rNote in remoteNotes {
                if let local = noteMap[rNote.id] {
                    if rNote.updatedAt > local.updatedAt { noteMap[rNote.id] = rNote }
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
            if mergedNotes != store.journalNotes { store.journalNotes = mergedNotes }
        }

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
        if let cy = remote.confirmedRamadanStartYear, cy > 0, store.confirmedRamadanStartYear == 0 {
            store.confirmedRamadanStartYear = cy
        }
        if remote.hasConfiguredRamadanStartOnce == true && !store.hasConfiguredRamadanStartOnce {
            store.hasConfiguredRamadanStartOnce = true
        }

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

        store.recalculateUnifiedHabitStreak()
        store.syncWidgetSharedDefaults()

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
            confirmedRamadanStartYear: store.confirmedRamadanStartYear,
            hasConfiguredRamadanStartOnce: store.hasConfiguredRamadanStartOnce,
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
            hifzBlurModeRaw: store.hifzBlurMode.rawValue,
            hifzRevealStyleRaw: store.hifzRevealStyle.rawValue,
            audioLyricBarModeRaw: store.audioLyricBarMode.rawValue
        )
    }

    func statusSubtitle(language: AppLanguage, syncEnabled: Bool) -> String {
        guard syncEnabled else {
            return L.m(
                language,
                en: "Off · Stored on this iPhone",
                id: "Nonaktif · Tersimpan di iPhone ini",
                nl: "Uit · Opgeslagen op deze iPhone",
                fr: "Désactivé · Enregistré sur cet iPhone",
                de: "Aus · Auf diesem iPhone gespeichert",
                zh: "已关闭 · 保存在此 iPhone",
                ja: "オフ · このiPhoneに保存"
            )
        }
        if let note = lastSyncNote, !note.isEmpty {
            return note
        }
        if let ts = lastSyncedAt ?? lastBackupAt {
            let rel = RelativeDateTimeFormatter()
            rel.unitsStyle = .short
            rel.locale = Locale(identifier: language.localeIdentifier)
            let ago = rel.localizedString(for: ts, relativeTo: Date())
            return L.m(
                language,
                en: "Updated \(ago)",
                id: "Diperbarui \(ago)",
                nl: "Bijgewerkt \(ago)",
                fr: "Mis à jour \(ago)",
                de: "Aktualisiert \(ago)",
                zh: "更新于 \(ago)",
                ja: "\(ago)に更新"
            )
        }
        if isICloudAccountSignedIn || isDeviceSignedIntoAppleICloud {
            return L.m(
                language,
                en: "Active",
                id: "Aktif",
                nl: "Actief",
                fr: "Actif",
                de: "Aktiv",
                zh: "已启用",
                ja: "有効"
            )
        }
        return L.m(
            language,
            en: "Not signed in",
            id: "Belum masuk akun iCloud",
            nl: "Niet ingelogd",
            fr: "Non connecté",
            de: "Nicht angemeldet",
            zh: "未登录 iCloud",
            ja: "未サインイン"
        )
    }
}
