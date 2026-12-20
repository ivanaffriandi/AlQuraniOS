import SwiftUI
import Foundation

// MARK: - App State, Profile, Dual-Mode Themes, Highlights, Notes & Bookmarks

@MainActor
final class QuranStore: ObservableObject {
    @Published var selectedTab: QuranTab = .read
    @Published var navigationPath: [ReaderRoute] = []

    // Start Page & Prayer Times Preference
    @Published var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.onboarding) }
    }
    @Published var prayerCityPresetID: String {
        didSet { UserDefaults.standard.set(prayerCityPresetID, forKey: Keys.prayerCity) }
    }
    @Published var recentSearchQueries: [String] {
        didSet { persistCodable(recentSearchQueries, key: Keys.recentSearches) }
    }

    // Language (Default: English)
    @Published var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: Keys.language) }
    }

    // Theme + Separate Appearance Mode (System / Light / Dark)
    @Published var selectedTheme: QuranAppTheme {
        didSet { UserDefaults.standard.set(selectedTheme.rawValue, forKey: QuranAppTheme.storageKey) }
    }
    @Published var appearanceMode: AppearanceMode {
        didSet {
            UserDefaults.standard.set(appearanceMode.rawValue, forKey: AppearanceMode.storageKey)
            AppearanceMode.applyWindowInterfaceStyle(appearanceMode)
        }
    }

    // Typography & Reading Preferences
    @Published var arabicFontChoice: ArabicFontChoice {
        didSet { UserDefaults.standard.set(arabicFontChoice.rawValue, forKey: Keys.arabicFont) }
    }
    @Published var arabicFontSize: Double {
        didSet { UserDefaults.standard.set(arabicFontSize, forKey: Keys.arabicSize) }
    }
    @Published var translationFontSize: Double {
        didSet { UserDefaults.standard.set(translationFontSize, forKey: Keys.translationSize) }
    }
    @Published var arabicLineSpacing: Double {
        didSet { UserDefaults.standard.set(arabicLineSpacing, forKey: Keys.arabicLineSpacing) }
    }
    @Published var showTransliteration: Bool {
        didSet { UserDefaults.standard.set(showTransliteration, forKey: Keys.showTransliteration) }
    }
    @Published var showTranslation: Bool {
        didSet { UserDefaults.standard.set(showTranslation, forKey: Keys.showTranslation) }
    }
    @Published var showTajwid: Bool {
        didSet { UserDefaults.standard.set(showTajwid, forKey: Keys.showTajwid) }
    }
    @Published var readerDisplayMode: ReaderDisplayMode {
        didSet { UserDefaults.standard.set(readerDisplayMode.rawValue, forKey: Keys.displayMode) }
    }
    @Published var selectedReciter: QuranReciter {
        didSet { UserDefaults.standard.set(selectedReciter.rawValue, forKey: Keys.reciter) }
    }
    @Published var selectedTafsirEdition: TafsirEdition {
        didSet { UserDefaults.standard.set(selectedTafsirEdition.rawValue, forKey: Keys.tafsirEdition) }
    }
    @Published var tafsirFontSize: Double {
        didSet { UserDefaults.standard.set(tafsirFontSize, forKey: Keys.tafsirSize) }
    }
    @Published var autoAdvanceSurah: Bool {
        didSet { UserDefaults.standard.set(autoAdvanceSurah, forKey: Keys.autoAdvance) }
    }
    @Published var dailyPageGoal: Int {
        didSet { UserDefaults.standard.set(dailyPageGoal, forKey: Keys.dailyGoal) }
    }

    // Saved Progress, Bookmarks, Highlights & Notes
    @Published var lastRead: QuranReadingPosition? {
        didSet { persistCodable(lastRead, key: Keys.lastRead) }
    }
    @Published var recentPositions: [QuranReadingPosition] {
        didSet { persistCodable(recentPositions, key: Keys.recentPositions) }
    }
    @Published var bookmarks: [QuranBookmark] {
        didSet { persistCodable(bookmarks, key: Keys.bookmarks) }
    }
    @Published var readPagesAllTime: Set<Int> {
        didSet { persistCodable(Array(readPagesAllTime).sorted(), key: Keys.readPagesAll) }
    }
    @Published var readPagesToday: Set<Int> {
        didSet {
            persistCodable(Array(readPagesToday).sorted(), key: Keys.readPagesToday)
            UserDefaults.standard.set(Self.todayKey(), forKey: Keys.readPagesTodayDate)
        }
    }
    @Published var streakDays: Int {
        didSet { UserDefaults.standard.set(streakDays, forKey: Keys.streakDays) }
    }

    // Muslim Daily, Khatam Planner & Ramadan State
    @Published var khatamTargetDays: Int {
        didSet { UserDefaults.standard.set(khatamTargetDays, forKey: Keys.khatamTargetDays) }
    }
    @Published var showRamadanOnHome: Bool {
        didSet { UserDefaults.standard.set(showRamadanOnHome, forKey: Keys.showRamadanOnHome) }
    }
    @Published var showDailyVerseOnHome: Bool {
        didSet { UserDefaults.standard.set(showDailyVerseOnHome, forKey: Keys.showDailyVerseOnHome) }
    }
    @Published var ramadanFastedDays: Set<Int> {
        didSet { persistCodable(Array(ramadanFastedDays).sorted(), key: Keys.ramadanFastedDays) }
    }
    @Published var ramadanTarawihDays: Set<Int> {
        didSet { persistCodable(Array(ramadanTarawihDays).sorted(), key: Keys.ramadanTarawihDays) }
    }
    @Published var ramadanCompletedJuz: Set<Int> {
        didSet { persistCodable(Array(ramadanCompletedJuz).sorted(), key: Keys.ramadanCompletedJuz) }
    }
    @Published var adhkarCountsToday: [String: Int] {
        didSet {
            persistCodable(adhkarCountsToday, key: Keys.adhkarCountsToday)
            UserDefaults.standard.set(Self.todayKey(), forKey: Keys.adhkarCountsDate)
        }
    }
    @Published var tasbihCount: Int {
        didSet { UserDefaults.standard.set(tasbihCount, forKey: Keys.tasbihCount) }
    }
    @Published var tasbihCycle: Int {
        didSet { UserDefaults.standard.set(tasbihCycle, forKey: Keys.tasbihCycle) }
    }

    // Transient UI Overlays
    @Published var toastMessage: String? = nil
    @Published var showAudioPlayerSheet: Bool = false
    @Published var showThemeSheet: Bool = false
    @Published var showQuickJumpSheet: Bool = false
    @Published var showPrayerSheet: Bool = false
    @Published var showTajwidGuideSheet: Bool = false
    @Published var showSourcesSheet: Bool = false
    @Published var showQiblaSheet: Bool = false
    @Published var showAdhkarSheet: Bool = false
    @Published var initialAdhkarCategory: AdhkarCategory? = nil
    @Published var showKhatamSheet: Bool = false
    @Published var showRamadanSheet: Bool = false
    @Published var savedFeedbackText: String? = nil
    @Published var pendingQuoteDraft: QuotedVerse? = nil
    @Published var pendingTafsirExcerpt: String? = nil
    @Published var showNewNoteEditor: Bool = false

    // Prayer Notification Preferences (noonios-style soft chimes, zero adhan!)
    @Published var prayerNotificationsEnabled: Bool {
        didSet { UserDefaults.standard.set(prayerNotificationsEnabled, forKey: Keys.prayerNotifEnabled) }
    }
    @Published var prayerAlertSound: PrayerAlertSound {
        didSet { UserDefaults.standard.set(prayerAlertSound.rawValue, forKey: Keys.prayerAlertSound) }
    }

    // Personal Notes & Journaling (with embedded quoted verses)
    @Published var journalNotes: [QuranJournalNote] {
        didSet { persistCodable(journalNotes, key: Keys.journalNotes) }
    }

    private var toastTask: Task<Void, Never>? = nil
    private var savedFeedbackTask: Task<Void, Never>? = nil
    private static let hijriFormatterCacheLock = NSLock()
    private static var hijriFormatters: [AppLanguage: DateFormatter] = [:]

    private enum Keys {
        static let onboarding = "alquran.hasCompletedOnboarding"
        static let prayerCity = "alquran.prayerCityPresetID"
        static let recentSearches = "alquran.recentSearches"
        static let language = "alquran.language"
        static let arabicFont = "alquran.arabicFont"
        static let arabicSize = "alquran.arabicSize"
        static let translationSize = "alquran.translationSize"
        static let arabicLineSpacing = "alquran.arabicLineSpacing"
        static let showTransliteration = "alquran.showTransliteration"
        static let showTranslation = "alquran.showTranslation"
        static let showTajwid = "alquran.showTajwid"
        static let displayMode = "alquran.displayMode"
        static let reciter = "alquran.reciter"
        static let tafsirEdition = "alquran.tafsirEdition"
        static let tafsirSize = "alquran.tafsirSize"
        static let autoAdvance = "alquran.autoAdvance"
        static let dailyGoal = "alquran.dailyGoal"
        static let lastRead = "alquran.lastRead"
        static let recentPositions = "alquran.recentPositions"
        static let bookmarks = "alquran.bookmarks"
        static let readPagesAll = "alquran.readPagesAll"
        static let readPagesToday = "alquran.readPagesToday"
        static let readPagesTodayDate = "alquran.readPagesTodayDate"
        static let streakDays = "alquran.streakDays"
        static let lastStreakDate = "alquran.lastStreakDate"
        static let journalNotes = "alquran.journalNotes"
        static let prayerNotifEnabled = "alquran.prayerNotifEnabled"
        static let prayerAlertSound = "alquran.prayerAlertSound"
        static let khatamTargetDays = "alquran.khatamTargetDays"
        static let showRamadanOnHome = "alquran.showRamadanOnHome"
        static let showDailyVerseOnHome = "alquran.showDailyVerseOnHome"
        static let ramadanFastedDays = "alquran.ramadanFastedDays"
        static let ramadanTarawihDays = "alquran.ramadanTarawihDays"
        static let ramadanCompletedJuz = "alquran.ramadanCompletedJuz"
        static let adhkarCountsToday = "alquran.adhkarCountsToday"
        static let adhkarCountsDate = "alquran.adhkarCountsDate"
        static let tasbihCount = "alquran.tasbihCount"
        static let tasbihCycle = "alquran.tasbihCycle"
    }

    init() {
        let ud = UserDefaults.standard
        self.hasCompletedOnboarding = ud.bool(forKey: Keys.onboarding)
        self.prayerCityPresetID = ud.string(forKey: Keys.prayerCity) ?? PrayerCityPreset.autoID
        self.prayerNotificationsEnabled = ud.object(forKey: Keys.prayerNotifEnabled) as? Bool ?? false
        self.prayerAlertSound = PrayerAlertSound(rawValue: ud.string(forKey: Keys.prayerAlertSound) ?? "") ?? .glassDew
        self.recentSearchQueries = Self.loadCodable([String].self, key: Keys.recentSearches) ?? []
        self.journalNotes = Self.loadCodable([QuranJournalNote].self, key: Keys.journalNotes) ?? []

        self.language = AppLanguage(rawValue: ud.string(forKey: Keys.language) ?? "") ?? .english
        self.selectedTheme = QuranAppTheme.persisted
        self.appearanceMode = AppearanceMode.persisted
        self.arabicFontChoice = ArabicFontChoice(rawValue: ud.string(forKey: Keys.arabicFont) ?? "") ?? .amiriQuran
        let savedArabSize = ud.double(forKey: Keys.arabicSize)
        self.arabicFontSize = savedArabSize >= 20 ? savedArabSize : 31
        let savedTransSize = ud.double(forKey: Keys.translationSize)
        self.translationFontSize = savedTransSize >= 11 ? savedTransSize : 14.5
        let savedLine = ud.double(forKey: Keys.arabicLineSpacing)
        self.arabicLineSpacing = savedLine >= 4 ? savedLine : 10
        self.showTransliteration = ud.object(forKey: Keys.showTransliteration) as? Bool ?? false
        self.showTranslation = ud.object(forKey: Keys.showTranslation) as? Bool ?? true
        self.showTajwid = ud.object(forKey: Keys.showTajwid) as? Bool ?? true
        self.readerDisplayMode = ReaderDisplayMode(rawValue: ud.string(forKey: Keys.displayMode) ?? "") ?? .ayahList
        self.selectedReciter = QuranReciter(rawValue: ud.string(forKey: Keys.reciter) ?? "") ?? .alafasy
        self.selectedTafsirEdition = TafsirEdition(rawValue: ud.string(forKey: Keys.tafsirEdition) ?? "") ?? .autoLanguage
        let savedTafsirSize = ud.double(forKey: Keys.tafsirSize)
        self.tafsirFontSize = savedTafsirSize >= 12 ? savedTafsirSize : 15.0
        self.autoAdvanceSurah = ud.object(forKey: Keys.autoAdvance) as? Bool ?? true
        let goal = ud.integer(forKey: Keys.dailyGoal)
        self.dailyPageGoal = goal > 0 ? goal : 4

        self.lastRead = Self.loadCodable(QuranReadingPosition.self, key: Keys.lastRead)
        self.recentPositions = Self.loadCodable([QuranReadingPosition].self, key: Keys.recentPositions) ?? []
        self.bookmarks = Self.loadCodable([QuranBookmark].self, key: Keys.bookmarks) ?? []
        let allPages = Self.loadCodable([Int].self, key: Keys.readPagesAll) ?? []
        self.readPagesAllTime = Set(allPages)

        let today = Self.todayKey()
        if ud.string(forKey: Keys.readPagesTodayDate) == today {
            let todayPages = Self.loadCodable([Int].self, key: Keys.readPagesToday) ?? []
            self.readPagesToday = Set(todayPages)
        } else {
            self.readPagesToday = []
            ud.set(today, forKey: Keys.readPagesTodayDate)
        }
        self.streakDays = ud.integer(forKey: Keys.streakDays)

        let savedKhatamDays = ud.object(forKey: Keys.khatamTargetDays) as? Int
        self.khatamTargetDays = savedKhatamDays ?? 30
        self.showRamadanOnHome = ud.object(forKey: Keys.showRamadanOnHome) as? Bool ?? false
        self.showDailyVerseOnHome = ud.object(forKey: Keys.showDailyVerseOnHome) as? Bool ?? true
        self.ramadanFastedDays = Set(Self.loadCodable([Int].self, key: Keys.ramadanFastedDays) ?? [])
        self.ramadanTarawihDays = Set(Self.loadCodable([Int].self, key: Keys.ramadanTarawihDays) ?? [])
        self.ramadanCompletedJuz = Set(Self.loadCodable([Int].self, key: Keys.ramadanCompletedJuz) ?? [])

        if ud.string(forKey: Keys.adhkarCountsDate) == today {
            self.adhkarCountsToday = Self.loadCodable([String: Int].self, key: Keys.adhkarCountsToday) ?? [:]
        } else {
            self.adhkarCountsToday = [:]
            ud.set(today, forKey: Keys.adhkarCountsDate)
        }
        self.tasbihCount = ud.integer(forKey: Keys.tasbihCount)
        let savedCycle = ud.integer(forKey: Keys.tasbihCycle)
        self.tasbihCycle = [33, 99, 100].contains(savedCycle) ? savedCycle : 33
    }

    // MARK: - Hijri Date & Recent Searches

    func recordRecentSearch(_ raw: String) {
        let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 2 else { return }
        var next = recentSearchQueries.filter { $0.caseInsensitiveCompare(clean) != .orderedSame }
        next.insert(clean, at: 0)
        if next.count > 6 { next = Array(next.prefix(6)) }
        recentSearchQueries = next
    }

    func removeRecentSearch(_ value: String) {
        recentSearchQueries.removeAll { $0 == value }
    }

    func clearRecentSearches() {
        recentSearchQueries = []
    }

    func hijriDateString(date: Date = Date()) -> String {
        Self.hijriFormatterCacheLock.lock()
        let formatter: DateFormatter
        if let cached = Self.hijriFormatters[language] {
            formatter = cached
        } else {
            let f = DateFormatter()
            f.calendar = Calendar(identifier: .islamicUmmAlQura)
            f.locale = Locale(identifier: language == .english ? "en_US" : "id_ID")
            f.dateFormat = "d MMMM yyyy 'AH'"
            Self.hijriFormatters[language] = f
            formatter = f
        }
        Self.hijriFormatterCacheLock.unlock()
        return formatter.string(from: date)
    }

    func isHijriRamadan(date: Date = Date()) -> Bool {
        let cal = Calendar(identifier: .islamicUmmAlQura)
        return cal.component(.month, from: date) == 9
    }

    func hijriDayNumber(date: Date = Date()) -> Int {
        let cal = Calendar(identifier: .islamicUmmAlQura)
        return max(1, min(30, cal.component(.day, from: date)))
    }

    var isRamadanActiveOnHome: Bool {
        isHijriRamadan() || showRamadanOnHome
    }

    func relativeTimeShort(from date: Date, now: Date = Date()) -> String {
        let diff = max(0, Int(now.timeIntervalSince(date)))
        let isEN = (language == .english)
        if diff < 90 {
            return isEN ? "Just now" : "Baru saja"
        } else if diff < 3600 {
            return "\(diff / 60)m"
        } else if diff < 86400 {
            return "\(diff / 3600)h"
        } else if diff < 172800 {
            return isEN ? "Yesterday" : "Kemarin"
        } else {
            let f = DateFormatter()
            f.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
            f.dateFormat = "d MMM"
            return f.string(from: date)
        }
    }

    func openAdhkar(category: AdhkarCategory? = nil) {
        initialAdhkarCategory = category
        showAdhkarSheet = true
    }

    func incrementAdhkar(id: String, target: Int) {
        let current = adhkarCountsToday[id] ?? 0
        if current >= target {
            adhkarCountsToday[id] = 0
            QuranHaptics.light()
        } else {
            let next = current + 1
            adhkarCountsToday[id] = next
            if next == target {
                QuranHaptics.success()
            } else {
                QuranHaptics.selection()
            }
        }
    }

    // MARK: - Navigation Helpers

    func openSurah(_ surahNumber: Int, ayah: Int? = nil, page: Int? = nil, mode: ReaderDisplayMode? = nil) {
        selectedTab = .read
        let route = ReaderRoute(
            surahNumber: surahNumber,
            targetAyahNumber: ayah,
            initialPage: page,
            preferredMode: mode
        )
        if navigationPath.isEmpty {
            navigationPath.append(route)
        } else {
            navigationPath = [route]
        }
    }

    func openLastRead() {
        if let lr = lastRead {
            openSurah(lr.surahNumber, ayah: lr.ayahNumber, page: lr.page)
        } else {
            openSurah(1, ayah: 1, page: 1)
        }
    }

    // MARK: - Progress & Streak

    func markRead(surahNumber: Int, ayahNumber: Int, page: Int, juz: Int, silent: Bool = true) {
        if silent,
           let lr = lastRead,
           lr.surahNumber == surahNumber,
           lr.ayahNumber == ayahNumber,
           lr.page == page,
           readPagesToday.contains(page),
           readPagesAllTime.contains(page) {
            return
        }

        let pos = QuranReadingPosition(surahNumber: surahNumber, ayahNumber: ayahNumber, page: page, juz: juz, updatedAt: Date())
        lastRead = pos

        if recentPositions.first?.surahNumber == surahNumber {
            recentPositions[0] = pos
        } else {
            var updatedRecent = recentPositions.filter { $0.surahNumber != surahNumber }
            updatedRecent.insert(pos, at: 0)
            if updatedRecent.count > 8 { updatedRecent = Array(updatedRecent.prefix(8)) }
            recentPositions = updatedRecent
        }

        let today = Self.todayKey()
        if UserDefaults.standard.string(forKey: Keys.readPagesTodayDate) != today {
            readPagesToday = [page]
        } else if !readPagesToday.contains(page) {
            readPagesToday.insert(page)
        }
        if !readPagesAllTime.contains(page) {
            readPagesAllTime.insert(page)
        }
        updateStreak(today: today)

        if !silent {
            QuranHaptics.success()
            showToast(L.toastSavedLast(language))
        }
    }

    var khatamProgressFraction: Double { min(1.0, Double(readPagesAllTime.count) / 604.0) }

    var khatamPercentText: String {
        let pct = khatamProgressFraction * 100.0
        if pct == 0 { return "0%" }
        if pct < 1 { return String(format: "%.1f%%", pct) }
        return "\(Int(pct.rounded()))%"
    }

    func resetKhatamProgress() {
        readPagesAllTime = []
        readPagesToday = []
        streakDays = 0
        UserDefaults.standard.removeObject(forKey: Keys.lastStreakDate)
        QuranHaptics.light()
        showToast(L.toastProgressReset(language))
    }

    private func updateStreak(today: String) {
        let ud = UserDefaults.standard
        let lastDate = ud.string(forKey: Keys.lastStreakDate)
        if lastDate == today { return }
        if let lastDate, lastDate == Self.yesterdayKey() {
            streakDays += 1
        } else {
            streakDays = 1
        }
        ud.set(today, forKey: Keys.lastStreakDate)
    }

    // MARK: - Bookmarks, Highlights, Tags & Notes

    func entry(surah: Int, ayah: Int) -> QuranBookmark? {
        let id = "\(surah):\(ayah)"
        return bookmarks.first { $0.id == id }
    }

    func bookmark(surah: Int, ayah: Int) -> QuranBookmark? { entry(surah: surah, ayah: ayah) }

    func isBookmarked(surah: Int, ayah: Int) -> Bool {
        entry(surah: surah, ayah: ayah)?.isBookmarked == true
    }

    func highlightColor(surah: Int, ayah: Int) -> VerseHighlightColor {
        entry(surah: surah, ayah: ayah)?.highlight ?? .none
    }

    func highlightWashColors(in surahNumber: Int, isDark: Bool) -> [Int: Color] {
        var map: [Int: Color] = [:]
        for item in bookmarks where item.surahNumber == surahNumber && item.hasHighlight {
            map[item.ayahNumber] = item.highlight.washColor(isDark: isDark)
        }
        return map
    }

    func toggleBookmark(surah: Int, ayah: Int) {
        let id = "\(surah):\(ayah)"
        if let idx = bookmarks.firstIndex(where: { $0.id == id }) {
            let currentlyMarked = bookmarks[idx].isBookmarked
            bookmarks[idx].isBookmarked = !currentlyMarked
            bookmarks[idx].updatedAt = Date()
            if !bookmarks[idx].hasAnyContent {
                bookmarks.remove(at: idx)
            }
            if currentlyMarked {
                QuranHaptics.light()
                showToast(L.toastUnmarked(language))
            } else {
                QuranHaptics.success()
                showToast(L.toastMarked(language))
            }
        } else {
            bookmarks.insert(QuranBookmark(surahNumber: surah, ayahNumber: ayah, isBookmarked: true), at: 0)
            QuranHaptics.success()
            showToast(L.toastMarked(language))
        }
    }

    func setHighlight(surah: Int, ayah: Int, color: VerseHighlightColor) {
        let id = "\(surah):\(ayah)"
        if let idx = bookmarks.firstIndex(where: { $0.id == id }) {
            bookmarks[idx].highlight = color
            bookmarks[idx].updatedAt = Date()
            if !bookmarks[idx].hasAnyContent {
                bookmarks.remove(at: idx)
            }
        } else if color != .none {
            bookmarks.insert(
                QuranBookmark(surahNumber: surah, ayahNumber: ayah, highlight: color, isBookmarked: false),
                at: 0
            )
        }
        QuranHaptics.selection()
        showToast(L.toastHighlighted(language, color))
    }

    func saveBookmarkNote(surah: Int, ayah: Int, note: String, highlight: VerseHighlightColor? = nil, tags: [String]? = nil) {
        let id = "\(surah):\(ayah)"
        let clean = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if let idx = bookmarks.firstIndex(where: { $0.id == id }) {
            bookmarks[idx].note = clean
            if let highlight { bookmarks[idx].highlight = highlight }
            if let tags { bookmarks[idx].tags = tags }
            bookmarks[idx].updatedAt = Date()
            if !bookmarks[idx].hasAnyContent {
                bookmarks.remove(at: idx)
            }
        } else if !clean.isEmpty || (highlight != nil && highlight != VerseHighlightColor.none) || !(tags?.isEmpty ?? true) {
            bookmarks.insert(
                QuranBookmark(
                    surahNumber: surah,
                    ayahNumber: ayah,
                    note: clean,
                    highlight: highlight ?? .none,
                    tags: tags ?? [],
                    isBookmarked: !clean.isEmpty
                ),
                at: 0
            )
        }
        QuranHaptics.success()
        showSavedFeedback(L.toastNoteSaved(language))
    }

    func removeBookmark(id: String) {
        bookmarks.removeAll { $0.id == id }
        QuranHaptics.light()
    }

    // MARK: - Journal Notes & Verse Quoting

    func saveJournalNote(_ note: QuranJournalNote, silent: Bool = false) {
        var updated = note
        updated.syncDerivedFields()
        updated.title = note.title.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.updatedAt = Date()
        guard updated.isMeaningful else { return }

        if let idx = journalNotes.firstIndex(where: { $0.id == updated.id }) {
            let previousPhotos = Set(journalNotes[idx].photoFileNames)
            let nextPhotos = Set(updated.photoFileNames)
            for removed in previousPhotos.subtracting(nextPhotos) {
                JournalPhotoStorage.delete(named: removed)
            }
            journalNotes[idx] = updated
        } else {
            journalNotes.insert(updated, at: 0)
        }
        if !silent {
            QuranHaptics.success()
            showSavedFeedback(L.noteSavedAnim(language))
        }
    }

    func deleteJournalNote(id: UUID) {
        if let existing = journalNotes.first(where: { $0.id == id }) {
            for fileName in existing.photoFileNames {
                JournalPhotoStorage.delete(named: fileName)
            }
        }
        journalNotes.removeAll { $0.id == id }
        QuranHaptics.light()
    }

    func togglePinJournalNote(id: UUID) {
        guard let idx = journalNotes.firstIndex(where: { $0.id == id }) else { return }
        journalNotes[idx].isPinned.toggle()
        journalNotes[idx].updatedAt = Date()
        QuranHaptics.selection()
    }

    func startNoteWithQuote(surah: Surah, ayah: Ayah, tafsirExcerpt: String? = nil) {
        pendingQuoteDraft = QuotedVerse(surah: surah, ayah: ayah)
        pendingTafsirExcerpt = tafsirExcerpt
        selectedTab = .bookmarks
        navigationPath.removeAll()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            self.showNewNoteEditor = true
        }
    }

    func syncPrayerNotifications() {
        let enabled = prayerNotificationsEnabled
        let preset = prayerCityPresetID
        let sound = prayerAlertSound
        let lang = language
        Task {
            await QuranPrayerNotifier.shared.syncSchedule(
                enabled: enabled,
                presetID: preset,
                sound: sound,
                language: lang
            )
        }
    }

    func showSavedFeedback(_ message: String) {
        savedFeedbackTask?.cancel()
        withAnimation(QuranLiquidSpring.dropletPop) { savedFeedbackText = message }
        savedFeedbackTask = Task {
            try? await Task.sleep(nanoseconds: 1_650_000_000)
            if !Task.isCancelled {
                withAnimation(QuranLiquidSpring.viscous) { savedFeedbackText = nil }
            }
        }
    }

    // MARK: - Toast

    func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(QuranLiquidSpring.dropletPop) { toastMessage = message }
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_100_000_000)
            if !Task.isCancelled {
                withAnimation(QuranLiquidSpring.dropletPop) { toastMessage = nil }
            }
        }
    }

    private func persistCodable<T: Encodable>(_ value: T?, key: String) {
        guard let value else {
            UserDefaults.standard.removeObject(forKey: key)
            return
        }
        if let encoded = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(encoded, forKey: key)
        }
    }

    private static func loadCodable<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private static func todayKey() -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f.string(from: Date())
    }

    private static func yesterdayKey() -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        let y = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        return f.string(from: y)
    }
}
