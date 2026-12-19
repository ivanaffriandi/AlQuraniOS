import SwiftUI
import Foundation

// MARK: - App State, Preferences, Language (Default: English), Start Page & Bookmarks

@MainActor
final class QuranStore: ObservableObject {
    @Published var selectedTab: QuranTab = .read
    @Published var navigationPath: [ReaderRoute] = []

    // Start Page Onboarding
    @Published var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.onboarding) }
    }

    // Language (Default: English)
    @Published var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: Keys.language) }
    }

    // Reading & Appearance Preferences
    @Published var selectedTheme: QuranAppTheme {
        didSet {
            UserDefaults.standard.set(selectedTheme.rawValue, forKey: QuranAppTheme.storageKey)
            QuranAppTheme.applyWindowInterfaceStyle(selectedTheme)
        }
    }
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
    @Published var readerDisplayMode: ReaderDisplayMode {
        didSet { UserDefaults.standard.set(readerDisplayMode.rawValue, forKey: Keys.displayMode) }
    }
    @Published var selectedReciter: QuranReciter {
        didSet { UserDefaults.standard.set(selectedReciter.rawValue, forKey: Keys.reciter) }
    }
    @Published var autoAdvanceSurah: Bool {
        didSet { UserDefaults.standard.set(autoAdvanceSurah, forKey: Keys.autoAdvance) }
    }
    @Published var dailyPageGoal: Int {
        didSet { UserDefaults.standard.set(dailyPageGoal, forKey: Keys.dailyGoal) }
    }

    // Saved Progress & Bookmarks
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

    // Transient UI Overlays
    @Published var toastMessage: String? = nil
    @Published var showAudioPlayerSheet: Bool = false
    @Published var showThemeSheet: Bool = false
    @Published var showQuickJumpSheet: Bool = false

    private var toastTask: Task<Void, Never>? = nil

    private enum Keys {
        static let onboarding = "alquran.hasCompletedOnboarding"
        static let language = "alquran.language"
        static let arabicFont = "alquran.arabicFont"
        static let arabicSize = "alquran.arabicSize"
        static let translationSize = "alquran.translationSize"
        static let arabicLineSpacing = "alquran.arabicLineSpacing"
        static let showTransliteration = "alquran.showTransliteration"
        static let showTranslation = "alquran.showTranslation"
        static let displayMode = "alquran.displayMode"
        static let reciter = "alquran.reciter"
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
    }

    init() {
        let ud = UserDefaults.standard
        self.hasCompletedOnboarding = ud.bool(forKey: Keys.onboarding)
        self.language = AppLanguage(rawValue: ud.string(forKey: Keys.language) ?? "") ?? .english
        self.selectedTheme = QuranAppTheme.persisted
        self.arabicFontChoice = ArabicFontChoice(rawValue: ud.string(forKey: Keys.arabicFont) ?? "") ?? .amiriQuran
        let savedArabSize = ud.double(forKey: Keys.arabicSize)
        self.arabicFontSize = savedArabSize >= 20 ? savedArabSize : 31
        let savedTransSize = ud.double(forKey: Keys.translationSize)
        self.translationFontSize = savedTransSize >= 11 ? savedTransSize : 14.5
        let savedLine = ud.double(forKey: Keys.arabicLineSpacing)
        self.arabicLineSpacing = savedLine >= 6 ? savedLine : 16
        self.showTransliteration = ud.object(forKey: Keys.showTransliteration) as? Bool ?? false
        self.showTranslation = ud.object(forKey: Keys.showTranslation) as? Bool ?? true
        self.readerDisplayMode = ReaderDisplayMode(rawValue: ud.string(forKey: Keys.displayMode) ?? "") ?? .ayahList
        self.selectedReciter = QuranReciter(rawValue: ud.string(forKey: Keys.reciter) ?? "") ?? .alafasy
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
        let pos = QuranReadingPosition(
            surahNumber: surahNumber,
            ayahNumber: ayahNumber,
            page: page,
            juz: juz,
            updatedAt: Date()
        )
        lastRead = pos

        var updatedRecent = recentPositions.filter { $0.surahNumber != surahNumber }
        updatedRecent.insert(pos, at: 0)
        if updatedRecent.count > 8 {
            updatedRecent = Array(updatedRecent.prefix(8))
        }
        recentPositions = updatedRecent

        let today = Self.todayKey()
        if UserDefaults.standard.string(forKey: Keys.readPagesTodayDate) != today {
            readPagesToday = []
        }
        readPagesToday.insert(page)
        readPagesAllTime.insert(page)
        updateStreak(today: today)

        if !silent {
            QuranHaptics.success()
            showToast(L.toastSavedLast(language))
        }
    }

    var khatamProgressFraction: Double {
        min(1.0, Double(readPagesAllTime.count) / 604.0)
    }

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

    // MARK: - Bookmarks & Notes

    func isBookmarked(surah: Int, ayah: Int) -> Bool {
        let id = "\(surah):\(ayah)"
        return bookmarks.contains { $0.id == id }
    }

    func bookmark(surah: Int, ayah: Int) -> QuranBookmark? {
        let id = "\(surah):\(ayah)"
        return bookmarks.first { $0.id == id }
    }

    func toggleBookmark(surah: Int, ayah: Int) {
        let id = "\(surah):\(ayah)"
        if let idx = bookmarks.firstIndex(where: { $0.id == id }) {
            bookmarks.remove(at: idx)
            QuranHaptics.light()
            showToast(L.toastUnmarked(language))
        } else {
            bookmarks.insert(QuranBookmark(surahNumber: surah, ayahNumber: ayah), at: 0)
            QuranHaptics.success()
            showToast(L.toastMarked(language))
        }
    }

    func saveBookmarkNote(surah: Int, ayah: Int, note: String) {
        let id = "\(surah):\(ayah)"
        let clean = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if let idx = bookmarks.firstIndex(where: { $0.id == id }) {
            bookmarks[idx].note = clean
        } else {
            bookmarks.insert(QuranBookmark(surahNumber: surah, ayahNumber: ayah, note: clean), at: 0)
        }
        QuranHaptics.success()
        showToast(L.toastNoteSaved(language))
    }

    func removeBookmark(id: String) {
        bookmarks.removeAll { $0.id == id }
        QuranHaptics.light()
    }

    // MARK: - Toast

    func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(QuranLiquidSpring.dropletPop) {
            toastMessage = message
        }
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_100_000_000)
            if !Task.isCancelled {
                withAnimation(QuranLiquidSpring.dropletPop) {
                    toastMessage = nil
                }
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
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    private static func yesterdayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        let y = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        return f.string(from: y)
    }
}
