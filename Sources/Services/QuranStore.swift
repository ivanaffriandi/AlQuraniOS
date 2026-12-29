import SwiftUI
import Foundation
import WidgetKit
import Security
import CryptoKit
import UserNotifications

// MARK: - Local Notification Scheduler for Today Agenda Bell Reminders

@MainActor
enum QuranAgendaNotificationScheduler {
    private static func requestID(for itemID: UUID, weekdaySuffix: Int? = nil) -> String {
        if let wd = weekdaySuffix {
            return "alquran.agenda.reminder.\(itemID.uuidString).wd.\(wd)"
        }
        return "alquran.agenda.reminder.\(itemID.uuidString)"
    }

    private static func allRequestIDs(for itemID: UUID) -> [String] {
        [requestID(for: itemID)] + (1...7).map { requestID(for: itemID, weekdaySuffix: $0) }
    }

    static func cancel(itemID: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: allRequestIDs(for: itemID))
    }

    static func sync(item: AgendaTaskItem, date: Date, language: AppLanguage) {
        #if targetEnvironment(simulator)
        if let scene = ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"], !scene.isEmpty {
            return
        }
        #endif
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: allRequestIDs(for: item.id))

        guard item.reminderEnabled else { return }
        if item.repeatRule == .once && item.isCompleted { return }

        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: date)
        let hour = min(23, max(0, item.scheduledHour ?? 8))
        let minute = min(59, max(0, item.scheduledMinute ?? 0))
        guard let baseTarget = cal.date(bySettingHour: hour, minute: minute, second: 0, of: dayStart) else {
            return
        }
        let fireDate = baseTarget.addingTimeInterval(-Double(max(0, item.reminderLeadMinutes)) * 60.0)

        let notifTitle = item.title
        let cleanNotes = item.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let notifBody: String = {
            if !cleanNotes.isEmpty {
                return cleanNotes
            } else if item.reminderLeadMinutes > 0, let badge = item.formattedTimeBadge {
                return L.m(
                    language,
                    en: "Upcoming at \(badge)",
                    id: "Jadwal pukul \(badge)",
                    nl: "Om \(badge)",
                    fr: "À \(badge)",
                    de: "Um \(badge)",
                    zh: "将于 \(badge) 开始",
                    ja: "\(badge) の予定"
                )
            }
            return L.tabAgenda(language)
        }()

        if item.repeatRule.isRecurring {
            let fireHour = cal.component(.hour, from: fireDate)
            let fireMinute = cal.component(.minute, from: fireDate)
            let weekdays: [Int?] = {
                switch item.repeatRule {
                case .once: return []
                case .daily: return [nil] // nil = repeats daily at hour/minute
                case .friday: return [6]
                case .monThu: return [2, 5]
                case .weekdays: return [2, 3, 4, 5, 6]
                }
            }()

            center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                guard granted else { return }
                for wdOpt in weekdays {
                    let content = UNMutableNotificationContent()
                    content.title = notifTitle
                    content.body = notifBody
                    content.sound = .default
                    content.userInfo = ["kind": "today_agenda", "route": "today_agenda"]

                    var comps = DateComponents()
                    comps.hour = fireHour
                    comps.minute = fireMinute
                    if let wd = wdOpt {
                        comps.weekday = wd
                    }
                    let id = requestID(for: item.id, weekdaySuffix: wdOpt)
                    let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
                    center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                }
            }
            return
        }

        let effectiveFireDate: Date = {
            let now = Date()
            if fireDate > now.addingTimeInterval(5) {
                return fireDate
            } else if baseTarget > now.addingTimeInterval(5) {
                return baseTarget
            }
            return fireDate
        }()
        guard effectiveFireDate > Date().addingTimeInterval(4) else { return }
        let comps = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: effectiveFireDate)
        let identifier = requestID(for: item.id)

        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = notifTitle
            content.body = notifBody
            content.sound = .default
            content.userInfo = ["kind": "today_agenda", "route": "today_agenda"]

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let req = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            center.add(req)
        }
    }
}

// MARK: - Keychain-Backed 6-Digit Journal PIN Protection

@MainActor
final class QuranJournalVaultSecurity: ObservableObject {
    static let shared = QuranJournalVaultSecurity()
    static let pinLength: Int = 6

    private struct VaultKeychainRecord: Codable {
        var saltHex: String
        var digestHex: String
        var failedCount: Int
        var cooldownUntilTimestamp: Double
    }

    private let keychainService = "com.ivanaffriandi.alquran.journalVault.v1"
    private let keychainAccount = "journalPinRecord.v6"

    @Published private(set) var hasConfiguredPin: Bool = false
    @Published private(set) var cooldownUntilDate: Date? = nil
    @Published var isSessionUnlocked: Bool = false

    private var cachedRecord: VaultKeychainRecord? = nil

    private init() {
        let rec = loadRecord()
        self.cachedRecord = rec
        self.hasConfiguredPin = (rec != nil)
        if let rec, rec.cooldownUntilTimestamp > Date().timeIntervalSince1970 {
            self.cooldownUntilDate = Date(timeIntervalSince1970: rec.cooldownUntilTimestamp)
        }
    }

    static func sanitizeDigits(_ raw: String, maxLength: Int = QuranJournalVaultSecurity.pinLength) -> String {
        let digits = raw.filter { $0.isASCII && $0.isNumber }
        return String(digits.prefix(maxLength))
    }

    func remainingCooldownSeconds(at now: Date = Date()) -> Int {
        guard let until = cooldownUntilDate else { return 0 }
        let diff = Int(ceil(until.timeIntervalSince(now)))
        if diff <= 0 {
            cooldownUntilDate = nil
            return 0
        }
        return diff
    }

    func lockSession() {
        if isSessionUnlocked {
            isSessionUnlocked = false
        }
    }

    @discardableResult
    func configureInitialPin(_ rawPin: String) -> Bool {
        let pin = Self.sanitizeDigits(rawPin)
        guard pin.count == Self.pinLength else { return false }
        let salt = Self.generateRandomSaltHex()
        let digest = Self.computeDigestHex(saltHex: salt, pin: pin)
        let record = VaultKeychainRecord(
            saltHex: salt,
            digestHex: digest,
            failedCount: 0,
            cooldownUntilTimestamp: 0
        )
        guard saveRecord(record) else { return false }
        cachedRecord = record
        hasConfiguredPin = true
        cooldownUntilDate = nil
        isSessionUnlocked = true
        return true
    }

    func verifyPin(_ rawPin: String) -> Bool {
        guard remainingCooldownSeconds() == 0 else { return false }
        let pin = Self.sanitizeDigits(rawPin)
        guard pin.count == Self.pinLength, var rec = cachedRecord ?? loadRecord() else { return false }

        let candidate = Self.computeDigestHex(saltHex: rec.saltHex, pin: pin)
        if Self.constantTimeEquals(candidate, rec.digestHex) {
            if rec.failedCount != 0 || rec.cooldownUntilTimestamp != 0 {
                rec.failedCount = 0
                rec.cooldownUntilTimestamp = 0
                _ = saveRecord(rec)
                cachedRecord = rec
            }
            cooldownUntilDate = nil
            isSessionUnlocked = true
            return true
        } else {
            rec.failedCount += 1
            if rec.failedCount >= 5 {
                let until = Date().addingTimeInterval(30)
                rec.cooldownUntilTimestamp = until.timeIntervalSince1970
                rec.failedCount = 0
                cooldownUntilDate = until
            }
            _ = saveRecord(rec)
            cachedRecord = rec
            return false
        }
    }

    func changePin(currentPin: String, newPin: String) -> Bool {
        let cleanNew = Self.sanitizeDigits(newPin)
        guard cleanNew.count == Self.pinLength, verifyPin(currentPin) else { return false }
        return configureInitialPin(cleanNew)
    }

    func disablePin(currentPin: String, store: QuranStore) -> Bool {
        guard verifyPin(currentPin) else { return false }
        deleteRecord()
        cachedRecord = nil
        hasConfiguredPin = false
        cooldownUntilDate = nil
        isSessionUnlocked = false
        store.unlockAllLockedJournalNotes()
        return true
    }

    private static func generateRandomSaltHex() -> String {
        var bytes = [UInt8](repeating: 0, count: 16)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    private static func computeDigestHex(saltHex: String, pin: String) -> String {
        let material = Data((saltHex + ":" + pin).utf8)
        let digest = SHA256.hash(data: material)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private static func constantTimeEquals(_ a: String, _ b: String) -> Bool {
        let ab = Array(a.utf8)
        let bb = Array(b.utf8)
        guard ab.count == bb.count else { return false }
        var diff: UInt8 = 0
        for i in 0..<ab.count {
            diff |= (ab[i] ^ bb[i])
        }
        return diff == 0
    }

    private func loadRecord() -> VaultKeychainRecord? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let decoded = try? JSONDecoder().decode(VaultKeychainRecord.self, from: data) else {
            return nil
        }
        return decoded
    }

    private func saveRecord(_ record: VaultKeychainRecord) -> Bool {
        guard let data = try? JSONEncoder().encode(record) else { return false }
        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        let attrs: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        let updateStatus = SecItemUpdate(baseQuery as CFDictionary, attrs as CFDictionary)
        if updateStatus == errSecSuccess {
            return true
        }
        var addQuery = baseQuery
        for (k, v) in attrs { addQuery[k] = v }
        let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
        return addStatus == errSecSuccess
    }

    private func deleteRecord() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - App State, Profile, Dual-Mode Themes, Highlights, Notes & Bookmarks

@MainActor
final class QuranStore: ObservableObject {
    @Published var selectedTab: QuranTab = .read
    @Published var navigationPath: [HomeRoute] = []
    @Published var agendaNavigationPath: [HomeRoute] = []
    @Published var pendingJournalSharedRoute: HomeRoute? = nil
    @Published var crossTabReturnTab: QuranTab? = nil
    @Published var isEditingJournalNote: Bool = false
    @Published var isInsideHighlightsSubpage: Bool = false
    @Published var isInsideMoodTrackerSubpage: Bool = false
    @Published var isInsideLockedVaultSubpage: Bool = false
    @Published var isInsideJournalTrashSubpage: Bool = false
    @Published var isInsideJournalSharedSubpage: Bool = false
    @Published var isInsideSettingsSubpage: Bool = false

    /// True whenever a full-screen subpage (Reader, Prayer Times, Fasting, Adhkar, Journal Editor, Highlights, Mood Tracker, Trash, Locked Vault, or Settings Subpage) is active across ANY tab!
    var isInsideFullSubscreen: Bool {
        (selectedTab == .read && !navigationPath.isEmpty)
            || (selectedTab == .search && !agendaNavigationPath.isEmpty)
            || (selectedTab == .bookmarks && (isEditingJournalNote || isInsideHighlightsSubpage || isInsideMoodTrackerSubpage || isInsideLockedVaultSubpage || isInsideJournalTrashSubpage || isInsideJournalSharedSubpage))
            || (selectedTab == .settings && isInsideSettingsSubpage)
    }

    // Start Page & Prayer Times Preference
    @Published var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.onboarding) }
    }
    @Published var prayerCityPresetID: String {
        didSet {
            UserDefaults.standard.set(prayerCityPresetID, forKey: Keys.prayerCity)
            scheduleWidgetSync()
        }
    }
    @Published var recentSearchQueries: [String] {
        didSet { persistCodable(recentSearchQueries, key: Keys.recentSearches) }
    }

    // Language (Default: English)
    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Keys.language)
            scheduleWidgetSync()
        }
    }

    // Theme + Separate Appearance Mode (System / Light / Dark) + Automatic Jumu'ah / Major Islamic Day Theme
    @Published var selectedTheme: QuranAppTheme {
        didSet {
            UserDefaults.standard.set(selectedTheme.rawValue, forKey: QuranAppTheme.storageKey)
            manualThemeOverrideDateKey = Self.todayKey()
            scheduleWidgetSync()
            if prayerLiveActivityEnabled { syncPrayerLiveActivity() }
        }
    }
    @Published var autoSpecialDayThemeEnabled: Bool {
        didSet {
            UserDefaults.standard.set(autoSpecialDayThemeEnabled, forKey: Keys.autoSpecialDayTheme)
            scheduleWidgetSync()
            if prayerLiveActivityEnabled { syncPrayerLiveActivity() }
        }
    }
    @Published var manualThemeOverrideDateKey: String {
        didSet { UserDefaults.standard.set(manualThemeOverrideDateKey, forKey: Keys.manualThemeOverrideDateKey) }
    }
    @Published var defaultJournalPaperStyle: JournalPaperStyle {
        didSet { UserDefaults.standard.set(defaultJournalPaperStyle.rawValue, forKey: Keys.defaultJournalPaperStyle) }
    }
    @Published var watchConfig: QuranWatchCustomizationConfig {
        didSet {
            persistCodable(watchConfig, key: Keys.watchConfig)
            scheduleWidgetSync()
        }
    }

    /// Resolves today's special occasion theme automatically on first open of Jumu'ah / Major Islamic Days unless manually overridden today.
    var effectiveTheme: QuranAppTheme {
        if autoSpecialDayThemeEnabled,
           manualThemeOverrideDateKey != Self.todayKey(),
           let occasion = currentSpecialOccasion() {
            return occasion.recommendedTheme
        }
        return selectedTheme
    }
    @Published var appearanceMode: AppearanceMode {
        didSet {
            UserDefaults.standard.set(appearanceMode.rawValue, forKey: AppearanceMode.storageKey)
            AppearanceMode.applyWindowInterfaceStyle(appearanceMode)
            scheduleWidgetSync()
            if prayerLiveActivityEnabled { syncPrayerLiveActivity() }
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
    @Published var showArabic: Bool {
        didSet {
            UserDefaults.standard.set(showArabic, forKey: Keys.showArabic)
            if !showArabic && !showTranslation {
                showTranslation = true
            }
        }
    }
    @Published var showTransliteration: Bool {
        didSet { UserDefaults.standard.set(showTransliteration, forKey: Keys.showTransliteration) }
    }
    @Published var showTranslation: Bool {
        didSet {
            UserDefaults.standard.set(showTranslation, forKey: Keys.showTranslation)
            if !showTranslation && !showArabic {
                showArabic = true
            }
        }
    }
    @Published var showTajwid: Bool {
        didSet { UserDefaults.standard.set(showTajwid, forKey: Keys.showTajwid) }
    }
    @Published var showWordByWord: Bool {
        didSet { UserDefaults.standard.set(showWordByWord, forKey: Keys.showWordByWord) }
    }

    var isTranslationOnlyActive: Bool {
        readerDisplayMode == .translationOnly || !showArabic
    }
    @Published var hifzBlurMode: HifzBlurMode {
        didSet {
            UserDefaults.standard.set(hifzBlurMode.rawValue, forKey: Keys.hifzBlurMode)
            if hifzBlurMode.isActive {
                if audioWordSyncEnabled {
                    audioWordSyncEnabled = false
                }
                if audioLyricBarMode != .off {
                    audioLyricBarMode = .off
                }
                NotificationCenter.default.post(name: .quranHifzModeDidActivate, object: nil)
            }
            QuranCloudSyncService.shared.scheduleDebouncedPush()
        }
    }
    @Published var hifzRevealStyle: HifzRevealStyle {
        didSet {
            UserDefaults.standard.set(hifzRevealStyle.rawValue, forKey: Keys.hifzRevealStyle)
        }
    }
    @Published var iCloudSyncEnabled: Bool {
        didSet {
            UserDefaults.standard.set(iCloudSyncEnabled, forKey: Keys.iCloudSyncEnabled)
            if iCloudSyncEnabled {
                QuranCloudSyncService.shared.pullAndMergeFromCloud()
                QuranCloudSyncService.shared.scheduleDebouncedPush()
            }
        }
    }
    @Published var prayerLiveActivityEnabled: Bool {
        didSet {
            UserDefaults.standard.set(prayerLiveActivityEnabled, forKey: Keys.prayerLiveActivityEnabled)
            syncPrayerLiveActivity()
        }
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
    @Published var audioWordSyncEnabled: Bool {
        didSet {
            if hifzBlurMode.isActive && audioWordSyncEnabled {
                audioWordSyncEnabled = false
                return
            }
            UserDefaults.standard.set(audioWordSyncEnabled, forKey: Keys.audioWordSync)
        }
    }
    @Published var audioLyricBarMode: AudioLyricBarMode {
        didSet {
            if hifzBlurMode.isActive && audioLyricBarMode != .off {
                audioLyricBarMode = .off
                return
            }
            UserDefaults.standard.set(audioLyricBarMode.rawValue, forKey: Keys.audioLyricBarMode)
        }
    }
    @Published var dailyPageGoal: Int {
        didSet {
            UserDefaults.standard.set(dailyPageGoal, forKey: Keys.dailyGoal)
            scheduleWidgetSync()
        }
    }

    // Saved Progress, Bookmarks, Highlights & Notes
    @Published var lastRead: QuranReadingPosition? {
        didSet {
            persistCodable(lastRead, key: Keys.lastRead)
            scheduleWidgetSync()
        }
    }
    @Published var recentPositions: [QuranReadingPosition] {
        didSet { persistCodable(recentPositions, key: Keys.recentPositions) }
    }
    @Published var bookmarks: [QuranBookmark] {
        didSet { persistCodable(bookmarks, key: Keys.bookmarks) }
    }
    @Published var textHighlights: [QuranTextHighlight] {
        didSet { persistCodable(textHighlights, key: Keys.textHighlights) }
    }
    @Published var readPagesAllTime: Set<Int> {
        didSet {
            persistCodable(Array(readPagesAllTime).sorted(), key: Keys.readPagesAll)
            scheduleWidgetSync()
        }
    }
    @Published var readPagesToday: Set<Int> {
        didSet {
            persistCodable(Array(readPagesToday).sorted(), key: Keys.readPagesToday)
            UserDefaults.standard.set(Self.todayKey(), forKey: Keys.readPagesTodayDate)
            scheduleWidgetSync()
        }
    }
    @Published var streakDays: Int {
        didSet {
            UserDefaults.standard.set(streakDays, forKey: Keys.streakDays)
            scheduleWidgetSync()
        }
    }
    @Published var activeHabitDateKeys: Set<String> {
        didSet {
            persistCodable(Array(activeHabitDateKeys).sorted(), key: Keys.activeHabitDateKeys)
            scheduleWidgetSync()
        }
    }

    // Muslim Daily, Hijri/Hilal, Fasting, Khatam, Smart Widget Stack & Ramadan State
    @Published var hijriMethod: HijriCalendarMethod {
        didSet {
            UserDefaults.standard.set(hijriMethod.rawValue, forKey: Keys.hijriMethod)
            syncWidgetSharedDefaults()
        }
    }
    @Published var hijriDayOffset: Int {
        didSet {
            UserDefaults.standard.set(hijriDayOffset, forKey: Keys.hijriDayOffset)
            syncWidgetSharedDefaults()
        }
    }
    @Published var fastedDateKeys: Set<String> {
        didSet {
            persistCodable(Array(fastedDateKeys).sorted(), key: Keys.fastedDateKeys)
            scheduleWidgetSync()
        }
    }
    @Published var qadhaTargetDays: Int {
        didSet {
            UserDefaults.standard.set(qadhaTargetDays, forKey: Keys.qadhaTargetDays)
            scheduleWidgetSync()
        }
    }
    @Published var qadhaCompletedDays: Int {
        didSet {
            UserDefaults.standard.set(qadhaCompletedDays, forKey: Keys.qadhaCompletedDays)
            if qadhaCompletedDays > oldValue {
                recordHabitActivity()
            }
            scheduleWidgetSync()
        }
    }
    @Published var homeWidgetOrder: [HomeSmartWidgetKind] {
        didSet { persistCodable(homeWidgetOrder, key: Keys.homeWidgetOrder) }
    }
    @Published var disabledHomeWidgets: Set<HomeSmartWidgetKind> {
        didSet { persistCodable(Array(disabledHomeWidgets), key: Keys.disabledHomeWidgets) }
    }
    @Published var homeWidgetSlots: [HomeWidgetSlot] {
        didSet { persistCodable(homeWidgetSlots, key: Keys.homeWidgetSlots) }
    }
    @Published var agendaTasksByDate: [String: [AgendaTaskItem]] {
        didSet { persistCodable(agendaTasksByDate, key: Keys.agendaTasksByDate) }
    }
    @Published var dailyWorshipByDate: [String: DailyWorshipEntry] {
        didSet {
            persistCodable(dailyWorshipByDate, key: Keys.dailyWorshipByDate)
            scheduleWidgetSync()
        }
    }
    @Published var lastWelcomedRamadanYear: Int {
        didSet { UserDefaults.standard.set(lastWelcomedRamadanYear, forKey: Keys.lastWelcomedRamadanYear) }
    }
    @Published var confirmedRamadanStartYear: Int {
        didSet { UserDefaults.standard.set(confirmedRamadanStartYear, forKey: Keys.confirmedRamadanStartYear) }
    }
    @Published var hasConfiguredRamadanStartOnce: Bool {
        didSet { UserDefaults.standard.set(hasConfiguredRamadanStartOnce, forKey: Keys.hasConfiguredRamadanStartOnce) }
    }
    @Published var lastWelcomedOccasionKey: String {
        didSet { UserDefaults.standard.set(lastWelcomedOccasionKey, forKey: Keys.lastWelcomedOccasionKey) }
    }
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
        didSet {
            persistCodable(Array(ramadanFastedDays).sorted(), key: Keys.ramadanFastedDays)
            scheduleWidgetSync()
        }
    }
    @Published var ramadanTarawihDays: Set<Int> {
        didSet {
            persistCodable(Array(ramadanTarawihDays).sorted(), key: Keys.ramadanTarawihDays)
            scheduleWidgetSync()
        }
    }
    @Published var ramadanCompletedJuz: Set<Int> {
        didSet { persistCodable(Array(ramadanCompletedJuz).sorted(), key: Keys.ramadanCompletedJuz) }
    }
    @Published var adhkarCountsToday: [String: Int] {
        didSet {
            persistCodable(adhkarCountsToday, key: Keys.adhkarCountsToday)
            UserDefaults.standard.set(Self.todayKey(), forKey: Keys.adhkarCountsDate)
            scheduleWidgetSync()
        }
    }
    @Published var tasbihCount: Int {
        didSet {
            UserDefaults.standard.set(tasbihCount, forKey: Keys.tasbihCount)
            if tasbihCount > oldValue {
                recordHabitActivity()
            }
            scheduleWidgetSync()
        }
    }
    @Published var tasbihCycle: Int {
        didSet {
            UserDefaults.standard.set(tasbihCycle, forKey: Keys.tasbihCycle)
            scheduleWidgetSync()
        }
    }
    @Published var tasbihPhraseIndex: Int {
        didSet {
            UserDefaults.standard.set(tasbihPhraseIndex, forKey: Keys.tasbihPhraseIndex)
            scheduleWidgetSync()
        }
    }
    @Published var tasbihAutoWiridEnabled: Bool {
        didSet {
            UserDefaults.standard.set(tasbihAutoWiridEnabled, forKey: Keys.tasbihAutoWiridEnabled)
        }
    }
    @Published var quranicDuaCompletedToday: Set<String> {
        didSet {
            persistCodable(Array(quranicDuaCompletedToday).sorted(), key: Keys.quranicDuaCompletedToday)
            UserDefaults.standard.set(Self.todayKey(), forKey: Keys.adhkarCountsDate)
            if quranicDuaCompletedToday.count > oldValue.count {
                recordHabitActivity()
            }
            scheduleWidgetSync()
        }
    }

    // Transient UI Overlays
    @Published var pendingInReaderJump: InReaderJumpRequest? = nil
    @Published var initialPrayerPageFocusFasting: Bool = false
    @Published var toastMessage: String? = nil
    @Published var pendingSettingsSubpageRaw: String? = nil
    @Published var simulateApproachingRamadanBanner: Bool = false
    @Published var showQuickJumpSheet: Bool = false
    @Published var focusedTajwidRule: TajwidRule? = nil
    @Published var isInsideSurahReader: Bool = false
    // Non-@Published so Play/Pause/Stop never triggers a redundant full-app QuranStore invalidation wave.
    var isAudioCurrentlyPlaying: Bool = false
    @Published var showSourcesSheet: Bool = false
    @Published var showQiblaSheet: Bool = false
    @Published var initialAdhkarCategory: AdhkarCategory? = nil
    @Published var showKhatamSheet: Bool = false
    @Published var showStackCustomizerSheet: Bool = false
    @Published var showWidgetGuideSheet: Bool = false
    @Published var showRamadanWelcomeOverlay: Bool = false
    @Published var activeSpecialOccasionOverlay: IslamicSpecialOccasion? = nil
    @Published var savedFeedbackText: String? = nil
    @Published var pendingQuoteDraft: QuotedVerse? = nil
    @Published var pendingTafsirExcerpt: String? = nil
    @Published var pendingOpenNoteID: UUID? = nil
    @Published var pendingSmartSearchQuery: String? = nil
    @Published var pendingPrefilledNoteTitle: String? = nil
    @Published var pendingPrefilledNoteDate: Date? = nil
    @Published var showNewNoteEditor: Bool = false

    // Prayer & Companion Notification Preferences (noonios-style soft chimes, zero adhan!)
    @Published var prayerNotificationsEnabled: Bool {
        didSet { UserDefaults.standard.set(prayerNotificationsEnabled, forKey: Keys.prayerNotifEnabled) }
    }
    @Published var notifyPrayerTimes: Bool {
        didSet { UserDefaults.standard.set(notifyPrayerTimes, forKey: Keys.notifyPrayerTimes) }
    }
    @Published var notifyDailyReadingAndAdhkar: Bool {
        didSet { UserDefaults.standard.set(notifyDailyReadingAndAdhkar, forKey: Keys.notifyDailyReadingAndAdhkar) }
    }
    @Published var notifyFastingAndJumuah: Bool {
        didSet { UserDefaults.standard.set(notifyFastingAndJumuah, forKey: Keys.notifyFastingAndJumuah) }
    }
    @Published var prayerAlertSound: PrayerAlertSound {
        didSet {
            UserDefaults.standard.set(prayerAlertSound.rawValue, forKey: Keys.prayerAlertSound)
            if prayerNotificationsEnabled { syncPrayerNotifications() }
        }
    }
    /// `""` means follow `prayerAlertSound`; otherwise stores a separate `PrayerAlertSound.rawValue` for companion/habit reminders.
    @Published var reminderAlertSoundRaw: String {
        didSet {
            UserDefaults.standard.set(reminderAlertSoundRaw, forKey: Keys.reminderAlertSoundRaw)
            if prayerNotificationsEnabled { syncPrayerNotifications() }
        }
    }

    var resolvedReminderAlertSound: PrayerAlertSound {
        if reminderAlertSoundRaw.isEmpty {
            return prayerAlertSound
        }
        return PrayerAlertSound(rawValue: reminderAlertSoundRaw) ?? prayerAlertSound
    }
    // Non-Published on purpose: updated while scrolling verses; publishing here would invalidate the whole app on scroll!
    var activeReaderLiveSpot: QuranReadingPosition? = nil

    // Personal Notes, Daily Mood Trail & Journaling (with embedded quoted verses)
    @Published var journalNotes: [QuranJournalNote] {
        didSet {
            persistCodable(journalNotes, key: Keys.journalNotes)
            scheduleWidgetSync()
        }
    }
    @Published var trashedJournalNotes: [QuranJournalNote] {
        didSet {
            persistCodable(trashedJournalNotes, key: Keys.trashedJournalNotes)
        }
    }
    @Published var dailyMoodByDate: [String: DailyJournalMood] {
        didSet {
            persistCodable(dailyMoodByDate, key: Keys.dailyMoodByDate)
            scheduleWidgetSync()
        }
    }
    @Published var dailyMoodValenceByDate: [String: Double] {
        didSet {
            persistCodable(dailyMoodValenceByDate, key: Keys.dailyMoodValenceByDate)
            scheduleWidgetSync()
        }
    }
    @Published var userDisplayName: String {
        didSet { UserDefaults.standard.set(userDisplayName, forKey: Keys.userDisplayName) }
    }
    @Published var hasCompletedStartNamePrompt: Bool {
        didSet { UserDefaults.standard.set(hasCompletedStartNamePrompt, forKey: Keys.hasCompletedStartNamePrompt) }
    }

    private var toastTask: Task<Void, Never>? = nil
    private var savedFeedbackTask: Task<Void, Never>? = nil
    private var widgetSyncTask: Task<Void, Never>? = nil
    private var liveActivitySyncTask: Task<Void, Never>? = nil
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
        static let showArabic = "alquran.showArabic"
        static let showTransliteration = "alquran.showTransliteration"
        static let showTranslation = "alquran.showTranslation"
        static let showTajwid = "alquran.showTajwid"
        static let showWordByWord = "alquran.showWordByWord"
        static let displayMode = "alquran.displayMode"
        static let reciter = "alquran.reciter"
        static let tafsirEdition = "alquran.tafsirEdition"
        static let tafsirSize = "alquran.tafsirSize"
        static let autoAdvance = "alquran.autoAdvance"
        static let audioWordSync = "alquran.audioWordSync"
        static let audioLyricBarMode = "alquran.audioLyricBarMode"
        static let dailyGoal = "alquran.dailyGoal"
        static let lastRead = "alquran.lastRead"
        static let recentPositions = "alquran.recentPositions"
        static let bookmarks = "alquran.bookmarks"
        static let textHighlights = "alquran.textHighlights"
        static let didMigrateTextHighlights = "alquran.didMigrateBookmarksToTextHighlights_v33"
        static let readPagesAll = "alquran.readPagesAll"
        static let readPagesToday = "alquran.readPagesToday"
        static let readPagesTodayDate = "alquran.readPagesTodayDate"
        static let streakDays = "alquran.streakDays"
        static let lastStreakDate = "alquran.lastStreakDate"
        static let activeHabitDateKeys = "alquran.activeHabitDateKeys"
        static let journalNotes = "alquran.journalNotes"
        static let trashedJournalNotes = "alquran.trashedJournalNotes"
        static let dailyMoodByDate = "alquran.dailyMoodByDate"
        static let dailyMoodValenceByDate = "alquran.dailyMoodValenceByDate"
        static let userDisplayName = "alquran.userDisplayName"
        static let hasCompletedStartNamePrompt = "alquran.hasCompletedStartNamePrompt"
        static let prayerNotifEnabled = "alquran.prayerNotifEnabled"
        static let notifyPrayerTimes = "alquran.notifyPrayerTimes"
        static let notifyDailyReadingAndAdhkar = "alquran.notifyDailyReadingAndAdhkar"
        static let notifyFastingAndJumuah = "alquran.notifyFastingAndJumuah"
        static let prayerAlertSound = "alquran.prayerAlertSound"
        static let reminderAlertSoundRaw = "alquran.reminderAlertSoundRaw"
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
        static let tasbihPhraseIndex = "alquran.tasbihPhraseIndex"
        static let tasbihAutoWiridEnabled = "alquran.tasbihAutoWiridEnabled"
        static let quranicDuaCompletedToday = "alquran.quranicDuaCompletedToday"
        static let hijriMethod = "alquran.hijriMethod"
        static let hijriDayOffset = "alquran.hijriDayOffset"
        static let fastedDateKeys = "alquran.fastedDateKeys"
        static let qadhaTargetDays = "alquran.qadhaTargetDays"
        static let qadhaCompletedDays = "alquran.qadhaCompletedDays"
        static let homeWidgetOrder = "alquran.homeWidgetOrder"
        static let disabledHomeWidgets = "alquran.disabledHomeWidgets"
        static let homeWidgetSlots = "alquran.homeWidgetSlots"
        static let agendaTasksByDate = "alquran.agendaTasksByDate"
        static let dailyWorshipByDate = "alquran.dailyWorshipByDate"
        static let lastWelcomedRamadanYear = "alquran.lastWelcomedRamadanYear"
        static let confirmedRamadanStartYear = "alquran.confirmedRamadanStartYear"
        static let hasConfiguredRamadanStartOnce = "alquran.hasConfiguredRamadanStartOnce"
        static let lastWelcomedOccasionKey = "alquran.lastWelcomedOccasionKey"
        static let autoSpecialDayTheme = "alquran.autoSpecialDayTheme"
        static let manualThemeOverrideDateKey = "alquran.manualThemeOverrideDateKey"
        static let defaultJournalPaperStyle = "alquran.defaultJournalPaperStyle"
        static let hifzBlurMode = "alquran.hifzBlurMode"
        static let hifzRevealStyle = "alquran.hifzRevealStyle"
        static let iCloudSyncEnabled = "alquran.iCloudSyncEnabled"
        static let prayerLiveActivityEnabled = "alquran.prayerLiveActivityEnabled"
        static let watchConfig = "alquran.watchConfig"
    }

    init() {
        let ud = UserDefaults.standard
        self.hasCompletedOnboarding = ud.bool(forKey: Keys.onboarding)
        self.prayerCityPresetID = ud.string(forKey: Keys.prayerCity) ?? PrayerCityPreset.autoID
        self.prayerNotificationsEnabled = ud.object(forKey: Keys.prayerNotifEnabled) as? Bool ?? false
        self.notifyPrayerTimes = ud.object(forKey: Keys.notifyPrayerTimes) as? Bool ?? true
        self.notifyDailyReadingAndAdhkar = ud.object(forKey: Keys.notifyDailyReadingAndAdhkar) as? Bool ?? true
        self.notifyFastingAndJumuah = ud.object(forKey: Keys.notifyFastingAndJumuah) as? Bool ?? true
        self.prayerAlertSound = PrayerAlertSound(rawValue: ud.string(forKey: Keys.prayerAlertSound) ?? "") ?? .madinahSanctuary
        self.reminderAlertSoundRaw = ud.object(forKey: Keys.reminderAlertSoundRaw) as? String ?? PrayerAlertSound.tasbihWood.rawValue
        self.recentSearchQueries = Self.loadCodable([String].self, key: Keys.recentSearches) ?? []
        self.journalNotes = Self.loadCodable([QuranJournalNote].self, key: Keys.journalNotes) ?? []
        self.trashedJournalNotes = Self.loadCodable([QuranJournalNote].self, key: Keys.trashedJournalNotes) ?? []
        self.dailyMoodByDate = Self.loadCodable([String: DailyJournalMood].self, key: Keys.dailyMoodByDate) ?? [:]
        self.dailyMoodValenceByDate = Self.loadCodable([String: Double].self, key: Keys.dailyMoodValenceByDate) ?? [:]
        self.userDisplayName = ud.string(forKey: Keys.userDisplayName) ?? ""
        self.hasCompletedStartNamePrompt = ud.bool(forKey: Keys.hasCompletedStartNamePrompt)

        if let savedLang = ud.string(forKey: Keys.language),
           let parsedLang = AppLanguage(rawValue: savedLang) {
            self.language = parsedLang
        } else {
            let detected = AppLanguage.systemPreferred
            self.language = detected
            ud.set(detected.rawValue, forKey: Keys.language)
        }
        self.selectedTheme = QuranAppTheme.persisted
        self.autoSpecialDayThemeEnabled = ud.object(forKey: Keys.autoSpecialDayTheme) as? Bool ?? true
        self.manualThemeOverrideDateKey = ud.string(forKey: Keys.manualThemeOverrideDateKey) ?? ""
        self.defaultJournalPaperStyle = JournalPaperStyle(rawValue: ud.string(forKey: Keys.defaultJournalPaperStyle) ?? "") ?? .plain
        self.watchConfig = Self.loadCodable(QuranWatchCustomizationConfig.self, key: Keys.watchConfig) ?? QuranWatchCustomizationConfig()
        self.appearanceMode = AppearanceMode.persisted
        self.arabicFontChoice = ArabicFontChoice(rawValue: ud.string(forKey: Keys.arabicFont) ?? "") ?? .amiriQuran
        let savedArabSize = ud.double(forKey: Keys.arabicSize)
        let savedTransSize = ud.double(forKey: Keys.translationSize)
        if !ud.bool(forKey: "alquran.didApplyFontDefaultV4955") {
            let resolvedArab: Double = (savedArabSize >= 18 && abs(savedArabSize - 31.0) > 0.01) ? savedArabSize : 22.0
            let resolvedTrans: Double = (savedTransSize >= 10.5 && abs(savedTransSize - 14.5) > 0.01) ? savedTransSize : 12.5
            self.arabicFontSize = resolvedArab
            self.translationFontSize = resolvedTrans
            ud.set(resolvedArab, forKey: Keys.arabicSize)
            ud.set(resolvedTrans, forKey: Keys.translationSize)
            ud.set(true, forKey: "alquran.didApplyFontDefaultV4955")
        } else {
            self.arabicFontSize = savedArabSize >= 18 ? savedArabSize : 22.0
            self.translationFontSize = savedTransSize >= 10.5 ? savedTransSize : 12.5
        }
        let savedLine = ud.double(forKey: Keys.arabicLineSpacing)
        self.arabicLineSpacing = savedLine >= 4 ? savedLine : 10
        self.showArabic = ud.object(forKey: Keys.showArabic) as? Bool ?? true
        self.showTransliteration = ud.object(forKey: Keys.showTransliteration) as? Bool ?? false
        self.showTranslation = ud.object(forKey: Keys.showTranslation) as? Bool ?? true
        self.showTajwid = ud.object(forKey: Keys.showTajwid) as? Bool ?? true
        self.showWordByWord = ud.object(forKey: Keys.showWordByWord) as? Bool ?? false
        let loadedHifzMode = HifzBlurMode(rawValue: ud.string(forKey: Keys.hifzBlurMode) ?? "") ?? .off
        self.hifzBlurMode = loadedHifzMode
        self.hifzRevealStyle = HifzRevealStyle(rawValue: ud.string(forKey: Keys.hifzRevealStyle) ?? "") ?? .sequential
        self.iCloudSyncEnabled = ud.object(forKey: Keys.iCloudSyncEnabled) as? Bool ?? true
        self.prayerLiveActivityEnabled = ud.object(forKey: Keys.prayerLiveActivityEnabled) as? Bool ?? false
        self.readerDisplayMode = ReaderDisplayMode(rawValue: ud.string(forKey: Keys.displayMode) ?? "") ?? .ayahList
        self.selectedReciter = QuranReciter(rawValue: ud.string(forKey: Keys.reciter) ?? "") ?? .alafasy
        self.selectedTafsirEdition = TafsirEdition(rawValue: ud.string(forKey: Keys.tafsirEdition) ?? "") ?? .autoLanguage
        let savedTafsirSize = ud.double(forKey: Keys.tafsirSize)
        self.tafsirFontSize = savedTafsirSize >= 12 ? savedTafsirSize : 15.0
        self.autoAdvanceSurah = ud.object(forKey: Keys.autoAdvance) as? Bool ?? true
        if loadedHifzMode.isActive {
            self.audioWordSyncEnabled = false
            self.audioLyricBarMode = .off
            ud.set(false, forKey: Keys.audioWordSync)
            ud.set(AudioLyricBarMode.off.rawValue, forKey: Keys.audioLyricBarMode)
        } else {
            self.audioWordSyncEnabled = ud.object(forKey: Keys.audioWordSync) as? Bool ?? true
            self.audioLyricBarMode = AudioLyricBarMode(rawValue: ud.string(forKey: Keys.audioLyricBarMode) ?? "") ?? .wordByWord
        }
        let goal = ud.integer(forKey: Keys.dailyGoal)
        self.dailyPageGoal = goal > 0 ? goal : 4

        self.lastRead = Self.loadCodable(QuranReadingPosition.self, key: Keys.lastRead)
        self.recentPositions = Self.loadCodable([QuranReadingPosition].self, key: Keys.recentPositions) ?? []
        var loadedBookmarks = Self.loadCodable([QuranBookmark].self, key: Keys.bookmarks) ?? []
        var loadedHighlights = Self.loadCodable([QuranTextHighlight].self, key: Keys.textHighlights) ?? []
        if !ud.bool(forKey: Keys.didMigrateTextHighlights) {
            var remainingBookmarks: [QuranBookmark] = []
            for var bm in loadedBookmarks {
                if bm.highlight != .none || bm.hasNote {
                    let alreadyExists = loadedHighlights.contains {
                        $0.surahNumber == bm.surahNumber &&
                        $0.ayahNumber == bm.ayahNumber &&
                        $0.endAyahNumber == bm.ayahNumber &&
                        $0.layer == .arabic
                    }
                    if !alreadyExists {
                        loadedHighlights.append(
                            QuranTextHighlight(
                                surahNumber: bm.surahNumber,
                                ayahNumber: bm.ayahNumber,
                                endAyahNumber: bm.ayahNumber,
                                layer: .arabic,
                                startUTF16Offset: 0,
                                endUTF16Offset: 999_999,
                                selectedText: "",
                                color: bm.highlight == .none ? .amber : bm.highlight,
                                note: bm.note,
                                isPinned: bm.isPinned,
                                createdAt: bm.createdAt,
                                updatedAt: bm.updatedAt
                            )
                        )
                    }
                    bm.highlight = .none
                    bm.note = ""
                }
                if bm.isBookmarked {
                    remainingBookmarks.append(bm)
                }
            }
            loadedBookmarks = remainingBookmarks
            ud.set(true, forKey: Keys.didMigrateTextHighlights)
            if let data = try? JSONEncoder().encode(loadedBookmarks) {
                ud.set(data, forKey: Keys.bookmarks)
            }
            if let data = try? JSONEncoder().encode(loadedHighlights) {
                ud.set(data, forKey: Keys.textHighlights)
            }
        }
        self.bookmarks = loadedBookmarks
        self.textHighlights = loadedHighlights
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
        self.activeHabitDateKeys = Set(Self.loadCodable([String].self, key: Keys.activeHabitDateKeys) ?? [])

        let savedKhatamDays = ud.object(forKey: Keys.khatamTargetDays) as? Int
        self.khatamTargetDays = savedKhatamDays ?? 30
        self.showRamadanOnHome = ud.object(forKey: Keys.showRamadanOnHome) as? Bool ?? false
        self.showDailyVerseOnHome = ud.object(forKey: Keys.showDailyVerseOnHome) as? Bool ?? true
        self.ramadanFastedDays = Set(Self.loadCodable([Int].self, key: Keys.ramadanFastedDays) ?? [])
        self.ramadanTarawihDays = Set(Self.loadCodable([Int].self, key: Keys.ramadanTarawihDays) ?? [])
        self.ramadanCompletedJuz = Set(Self.loadCodable([Int].self, key: Keys.ramadanCompletedJuz) ?? [])

        if ud.string(forKey: Keys.adhkarCountsDate) == today {
            self.adhkarCountsToday = Self.loadCodable([String: Int].self, key: Keys.adhkarCountsToday) ?? [:]
            self.quranicDuaCompletedToday = Set(Self.loadCodable([String].self, key: Keys.quranicDuaCompletedToday) ?? [])
        } else {
            self.adhkarCountsToday = [:]
            self.quranicDuaCompletedToday = []
            ud.set(today, forKey: Keys.adhkarCountsDate)
        }
        self.tasbihCount = ud.integer(forKey: Keys.tasbihCount)
        let savedCycle = ud.integer(forKey: Keys.tasbihCycle)
        self.tasbihCycle = [33, 99].contains(savedCycle) ? savedCycle : (savedCycle == 100 ? 99 : 33)
        self.tasbihPhraseIndex = max(0, min(9, ud.integer(forKey: Keys.tasbihPhraseIndex)))
        self.tasbihAutoWiridEnabled = ud.bool(forKey: Keys.tasbihAutoWiridEnabled)

        self.hijriMethod = HijriCalendarMethod(rawValue: ud.string(forKey: Keys.hijriMethod) ?? "") ?? .kemenagMabims
        self.hijriDayOffset = max(-2, min(2, ud.integer(forKey: Keys.hijriDayOffset)))
        self.fastedDateKeys = Set(Self.loadCodable([String].self, key: Keys.fastedDateKeys) ?? [])
        self.qadhaTargetDays = max(0, ud.integer(forKey: Keys.qadhaTargetDays))
        self.qadhaCompletedDays = max(0, ud.integer(forKey: Keys.qadhaCompletedDays))

        if let savedOrder = Self.loadCodable([HomeSmartWidgetKind].self, key: Keys.homeWidgetOrder), !savedOrder.isEmpty {
            var complete = savedOrder
            for kind in HomeSmartWidgetKind.allCases where !complete.contains(kind) {
                complete.append(kind)
            }
            self.homeWidgetOrder = complete
        } else {
            self.homeWidgetOrder = HomeSmartWidgetKind.allCases
        }
        self.disabledHomeWidgets = Set(Self.loadCodable([HomeSmartWidgetKind].self, key: Keys.disabledHomeWidgets) ?? [])
        let emptyDefaultMigrationKey = "alquran.didClearDefaultHomeWidgets_v49"
        if !ud.bool(forKey: emptyDefaultMigrationKey) {
            ud.set(true, forKey: emptyDefaultMigrationKey)
            let existing = Self.loadCodable([HomeWidgetSlot].self, key: Keys.homeWidgetSlots) ?? []
            let wasLegacyAutoDefault = (existing.map(\.kind) == [.adhkar, .fasting, .dailyVerse])
            if existing.isEmpty || wasLegacyAutoDefault {
                self.homeWidgetSlots = []
                if let emptyData = try? JSONEncoder().encode([HomeWidgetSlot]()) {
                    ud.set(emptyData, forKey: Keys.homeWidgetSlots)
                }
            } else {
                var seenKinds = Set<HomeSmartWidgetKind>()
                self.homeWidgetSlots = existing.filter { seenKinds.insert($0.kind).inserted }
            }
        } else {
            let rawSlots = Self.loadCodable([HomeWidgetSlot].self, key: Keys.homeWidgetSlots) ?? []
            var seenKinds = Set<HomeSmartWidgetKind>()
            self.homeWidgetSlots = rawSlots.filter { seenKinds.insert($0.kind).inserted }
        }
        self.agendaTasksByDate = Self.loadCodable([String: [AgendaTaskItem]].self, key: Keys.agendaTasksByDate) ?? [:]
        self.dailyWorshipByDate = Self.loadCodable([String: DailyWorshipEntry].self, key: Keys.dailyWorshipByDate) ?? [:]
        self.lastWelcomedRamadanYear = ud.integer(forKey: Keys.lastWelcomedRamadanYear)
        self.confirmedRamadanStartYear = ud.integer(forKey: Keys.confirmedRamadanStartYear)
        self.hasConfiguredRamadanStartOnce = ud.bool(forKey: Keys.hasConfiguredRamadanStartOnce)
        self.lastWelcomedOccasionKey = ud.string(forKey: Keys.lastWelcomedOccasionKey) ?? ""
        // Ingest any pending interactive Home Screen widget actions FIRST before pushing fresh app snapshot!
        ingestInteractiveWidgetUpdates(triggerReload: false)
        purgeExpiredTrashedJournalNotes()
        recalculateUnifiedHabitStreak()
        syncWidgetSharedDefaults()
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

    // MARK: - Daily Journal Mood & Continuous Valence Spectrum Helpers

    func dailyMood(for date: Date = Date()) -> DailyJournalMood? {
        let key = Self.dateKey(for: date)
        if let explicitValence = dailyMoodValenceByDate[key] {
            return DailyJournalMood.from(valence: explicitValence)
        }
        return dailyMoodByDate[key]
    }

    func dailyMoodValence(for date: Date = Date()) -> Double {
        existingDailyMoodValence(for: date) ?? 0.0
    }

    /// Returns the explicitly recorded mood valence (`-1.0 ... +1.0`) for `date`, or `nil` if no mood was recorded on that calendar day.
    func existingDailyMoodValence(for date: Date) -> Double? {
        let key = Self.dateKey(for: date)
        if let exact = dailyMoodValenceByDate[key] {
            return min(1.0, max(-1.0, exact))
        }
        if let legacy = dailyMoodByDate[key] {
            return legacy.defaultValence
        }
        return nil
    }

    func clearDailyMood(for date: Date = Date()) {
        let key = Self.dateKey(for: date)
        if dailyMoodValenceByDate[key] != nil {
            dailyMoodValenceByDate.removeValue(forKey: key)
        }
        if dailyMoodByDate[key] != nil {
            dailyMoodByDate.removeValue(forKey: key)
        }
    }

    /// Returns `true` only when `date` is Today or an already-lived past calendar day (`startOfDay(date) <= startOfDay(now)`).
    func isDateLivedOrToday(_ date: Date, now: Date = Date()) -> Bool {
        let cal = Calendar.current
        return cal.startOfDay(for: date) <= cal.startOfDay(for: now)
    }

    /// Maximum Hijri Ramadan day (`0...30`) that has already arrived as of `now`.
    func maxLoggableRamadanDay(at now: Date = Date()) -> Int {
        let comps = hijriComponents(for: now)
        let month = comps.month ?? 1
        let day = min(30, max(1, comps.day ?? 1))
        if month == 9 {
            return day
        } else if month < 9 {
            return 0
        } else {
            return 30
        }
    }

    func setDailyMoodValence(_ valence: Double, for date: Date = Date()) {
        guard isDateLivedOrToday(date) else { return }
        let clamped = min(1.0, max(-1.0, valence))
        let snapped = abs(clamped) < 0.035 ? 0.0 : clamped
        let key = Self.dateKey(for: date)
        dailyMoodValenceByDate[key] = snapped
        if let mapped = DailyJournalMood.from(valence: snapped) {
            if dailyMoodByDate[key] != mapped {
                dailyMoodByDate[key] = mapped
            }
        } else if dailyMoodByDate[key] != nil {
            dailyMoodByDate.removeValue(forKey: key)
        }
        recordHabitActivity(for: date)
    }

    func toggleDailyMood(_ mood: DailyJournalMood, for date: Date = Date()) {
        let key = Self.dateKey(for: date)
        if dailyMoodByDate[key] == mood {
            dailyMoodByDate.removeValue(forKey: key)
            dailyMoodValenceByDate.removeValue(forKey: key)
            QuranHaptics.light()
        } else {
            guard isDateLivedOrToday(date) else { return }
            dailyMoodByDate[key] = mood
            dailyMoodValenceByDate[key] = mood.defaultValence
            recordHabitActivity(for: date)
            QuranHaptics.selection()
        }
    }

    var sortedDailyMoodTrail: [(key: String, date: Date, mood: DailyJournalMood)] {
        let parser = Self.sharedISODateFormatter
        return dailyMoodByDate
            .sorted { $0.key > $1.key }
            .compactMap { key, mood in
                guard let d = parser.date(from: key) else { return nil }
                return (key, d, mood)
            }
    }

    /// Chronologically sorted (`oldest -> newest`) continuous mood entries across all recorded calendar days (including explicitly logged `0.0` Neutral days and legacy mood entries).
    var sortedRecordedMoodValences: [(key: String, date: Date, valence: Double)] {
        let parser = Self.sharedISODateFormatter
        let allKeys = Set(dailyMoodValenceByDate.keys).union(dailyMoodByDate.keys)
        return allKeys
            .sorted()
            .compactMap { key in
                guard let d = parser.date(from: key) else { return nil }
                let val: Double
                if let exact = dailyMoodValenceByDate[key] {
                    val = min(1.0, max(-1.0, exact))
                } else if let legacy = dailyMoodByDate[key] {
                    val = legacy.defaultValence
                } else {
                    return nil
                }
                return (key, d, val)
            }
    }

    private static let hijriCalendarCacheLock = NSLock()
    private static var cachedHijriCalendars: [HijriCalendarMethod: Calendar] = [:]

    func hijriCalendar() -> Calendar {
        Self.hijriCalendarCacheLock.lock()
        defer { Self.hijriCalendarCacheLock.unlock() }
        if let hit = Self.cachedHijriCalendars[hijriMethod] {
            return hit
        }
        var cal = Calendar(identifier: hijriMethod.calendarIdentifier)
        cal.timeZone = .autoupdatingCurrent
        Self.cachedHijriCalendars[hijriMethod] = cal
        return cal
    }

    /// Evaluates every calendar day at 12:00 local noon so midnight UTC boundaries never shift Hijri dates by ±1 day!
    private func noonAnchoredDate(_ date: Date = Date()) -> Date {
        let gCal = Calendar.current
        let start = gCal.startOfDay(for: date)
        return gCal.date(byAdding: .hour, value: 12, to: start) ?? date
    }

    func adjustedDateForHijri(_ date: Date = Date()) -> Date {
        let base = noonAnchoredDate(date)
        guard hijriDayOffset != 0 else { return base }
        // Apply Ramadan Hilal day adjustment ONLY around Ramadan & Eid al-Fitr (months 8, 9, 10)
        // so non-Ramadan months stay untouched by Ramadan sighting tweaks!
        let rawMonth = hijriCalendar().component(.month, from: base)
        guard rawMonth == 8 || rawMonth == 9 || rawMonth == 10 else {
            return base
        }
        return Calendar.current.date(byAdding: .day, value: hijriDayOffset, to: base) ?? base
    }

    func hijriComponents(for date: Date = Date()) -> DateComponents {
        let cal = hijriCalendar()
        return cal.dateComponents([.year, .month, .day], from: adjustedDateForHijri(date))
    }

    static func canonicalHijriMonthName(_ month: Int, short: Bool = false, language: AppLanguage) -> String {
        let idx = max(1, min(12, month)) - 1
        switch language {
        case .indonesian:
            let full = [
                "Muharram", "Safar", "Rabiul Awal", "Rabiul Akhir",
                "Jumadil Awal", "Jumadil Akhir", "Rajab", "Sya'ban",
                "Ramadhan", "Syawal", "Dzulqa'dah", "Dzulhijjah"
            ]
            let abbr = [
                "Muh", "Saf", "R.Awl", "R.Akh",
                "J.Awl", "J.Akh", "Raj", "Sya",
                "Ram", "Syw", "Dz.Qa", "Dz.Hj"
            ]
            return short ? abbr[idx] : full[idx]
        case .malay:
            let full = [
                "Muharam", "Safar", "Rabiulawal", "Rabiulakhir",
                "Jamadilawal", "Jamadilakhir", "Rejab", "Syaaban",
                "Ramadan", "Syawal", "Zulkaedah", "Zulhijjah"
            ]
            let abbr = [
                "Muh", "Saf", "R.Awl", "R.Akh",
                "J.Awl", "J.Akh", "Rej", "Sya",
                "Ram", "Syw", "Z.Kdh", "Z.Hjh"
            ]
            return short ? abbr[idx] : full[idx]
        case .english:
            let full = [
                "Muharram", "Safar", "Rabi' al-Awwal", "Rabi' al-Thani",
                "Jumada al-Ula", "Jumada al-Akhirah", "Rajab", "Sha'ban",
                "Ramadan", "Shawwal", "Dhu al-Qi'dah", "Dhu al-Hijjah"
            ]
            let abbr = [
                "Muh", "Saf", "Rab I", "Rab II",
                "Jum I", "Jum II", "Raj", "Sha",
                "Ram", "Shaw", "Dhu-Q", "Dhu-H"
            ]
            return short ? abbr[idx] : full[idx]
        }
    }

    private var hijriYearSuffix: String {
        switch language {
        case .english: return "AH"
        case .indonesian, .malay: return "H"
        }
    }

    func hijriDateString(date: Date = Date()) -> String {
        let comps = hijriComponents(for: date)
        let d = comps.day ?? 1
        let m = Self.canonicalHijriMonthName(comps.month ?? 1, short: false, language: language)
        let y = comps.year ?? 1448
        return "\(d) \(m) \(y) \(hijriYearSuffix)"
    }

    func hijriMonthYearString(for date: Date) -> String {
        let comps = hijriComponents(for: date)
        let m = Self.canonicalHijriMonthName(comps.month ?? 1, short: false, language: language)
        let y = comps.year ?? 1448
        return "\(m) \(y) \(hijriYearSuffix)"
    }

    /// Formats the exact Hijri month span across any visible Gregorian week or month (e.g. "Jumadil Akhir – Rajab 1448 H").
    func hijriSpanString(from startDate: Date, to endDate: Date) -> String {
        let a = hijriComponents(for: startDate)
        let b = hijriComponents(for: endDate)
        let m1 = a.month ?? 1
        let y1 = a.year ?? 1448
        let m2 = b.month ?? m1
        let y2 = b.year ?? y1
        let suffix = hijriYearSuffix

        if m1 == m2 && y1 == y2 {
            let n1 = Self.canonicalHijriMonthName(m1, short: false, language: language)
            return "\(n1) \(y1) \(suffix)"
        } else if y1 == y2 {
            let n1 = Self.canonicalHijriMonthName(m1, short: false, language: language)
            let n2 = Self.canonicalHijriMonthName(m2, short: false, language: language)
            return "\(n1) – \(n2) \(y1) \(suffix)"
        } else {
            let n1 = Self.canonicalHijriMonthName(m1, short: true, language: language)
            let n2 = Self.canonicalHijriMonthName(m2, short: true, language: language)
            return "\(n1) \(y1) – \(n2) \(y2) \(suffix)"
        }
    }

    /// Compact cell badge showing abbreviated Hijri month name whenever a new Hijri month begins (day 1) or on explicit anchor cells.
    func hijriCellLabel(for date: Date, showMonthWhenFirstOfGrid: Bool = false) -> String {
        let comps = hijriComponents(for: date)
        let d = comps.day ?? 1
        let m = comps.month ?? 1
        if d == 1 || showMonthWhenFirstOfGrid {
            return "\(d) \(Self.canonicalHijriMonthName(m, short: true, language: language))"
        }
        return "\(d)"
    }

    func isHijriRamadan(date: Date = Date()) -> Bool {
        hijriComponents(for: date).month == 9
    }

    func hijriDayNumber(date: Date = Date()) -> Int {
        max(1, min(30, hijriComponents(for: date).day ?? 1))
    }

    func hijriYearNumber(date: Date = Date()) -> Int {
        hijriComponents(for: date).year ?? 1448
    }

    struct UpcomingRamadanStartInfo: Equatable {
        let firstDayDate: Date
        let hijriYear: Int
        let daysUntil: Int
    }

    /// Computes the exact Gregorian date of the current or upcoming `1 Ramadhan` under the user's active Hijri method & offset.
    func upcomingRamadanStartInfo(from referenceDate: Date = Date()) -> UpcomingRamadanStartInfo? {
        let gCal = Calendar.current
        let todayStart = gCal.startOfDay(for: referenceDate)

        // If already inside Ramadan today, return Day 1 of this Ramadan (`daysUntil <= 0`)
        let todayComps = hijriComponents(for: todayStart)
        if todayComps.month == 9 {
            let hDay = max(1, todayComps.day ?? 1)
            let hYear = todayComps.year ?? 1448
            let firstDay = gCal.date(byAdding: .day, value: -(hDay - 1), to: todayStart) ?? todayStart
            return UpcomingRamadanStartInfo(firstDayDate: firstDay, hijriYear: hYear, daysUntil: -(hDay - 1))
        }

        for delta in 1...370 {
            guard let candidate = gCal.date(byAdding: .day, value: delta, to: todayStart) else { continue }
            let comps = hijriComponents(for: candidate)
            if comps.month == 9 && (comps.day ?? 1) == 1 {
                return UpcomingRamadanStartInfo(
                    firstDayDate: candidate,
                    hijriYear: comps.year ?? 1448,
                    daysUntil: delta
                )
            }
        }
        return nil
    }

    /// Candidate Gregorian dates for `1 Ramadhan` across Hilal offsets (`-2 ... +2`), sorted chronologically so users can pick the exact fasting start date!
    func ramadanFirstDayOptions(from referenceDate: Date = Date()) -> [(offset: Int, date: Date, hijriYear: Int)] {
        let gCal = Calendar.current
        let todayStart = gCal.startOfDay(for: referenceDate)
        let hCal = hijriCalendar()

        // Find unadjusted (`offset = 0`) 1 Ramadhan anchor date
        var baseFirstDay: Date? = nil
        var baseYear: Int = 1448
        for delta in -30...370 {
            guard let candidate = gCal.date(byAdding: .day, value: delta, to: todayStart) else { continue }
            let noon = noonAnchoredDate(candidate)
            let comps = hCal.dateComponents([.year, .month, .day], from: noon)
            if comps.month == 9 && (comps.day ?? 1) == 1 {
                // If this 1 Ramadhan already ended more than 29 days ago, skip to next Hijri year
                if delta < -29 { continue }
                baseFirstDay = candidate
                baseYear = comps.year ?? 1448
                break
            }
        }
        guard let anchor = baseFirstDay else { return [] }

        // Notice: `adjustedDateForHijri` adds `offset` days to `date`, so `+1` offset makes 1 Ramadhan fall 1 Gregorian day EARLIER (`anchor - offset`).
        var results: [(offset: Int, date: Date, hijriYear: Int)] = []
        for off in [-2, -1, 0, 1, 2] {
            if let gregDate = gCal.date(byAdding: .day, value: -off, to: anchor) {
                results.append((offset: off, date: gregDate, hijriYear: baseYear))
            }
        }
        return results.sorted { $0.date < $1.date }
    }

    /// True when Ramadan is approaching (H-14..H-0 and early days 1..3 Ramadan) until the user confirms which day they start fasting, or when Developer trial preview is enabled.
    func shouldShowRamadanStartReminder(now: Date = Date()) -> Bool {
        if simulateApproachingRamadanBanner { return true }
        guard let info = upcomingRamadanStartInfo(from: now) else { return false }
        return (-2...14).contains(info.daysUntil) && confirmedRamadanStartYear != info.hijriYear
    }

    func confirmRamadanStart(hijriYear: Int) {
        confirmedRamadanStartYear = hijriYear
        hasConfiguredRamadanStartOnce = true
        syncPrayerNotifications()
        syncWidgetSharedDefaults()
        QuranHaptics.success()
        showSavedFeedback(
            L.m(
                language,
                en: "Ramadan start saved",
                id: "Awal Ramadhan disimpan",
                nl: "Startdatum Ramadan opgeslagen",
                fr: "Début du Ramadan enregistré",
                de: "Ramadan-Beginn gespeichert",
                zh: "已保存斋月起始日",
                ja: "ラマダン開始日を保存しました"
            )
        )
    }

    var activeHomeWidgets: [HomeSmartWidgetKind] {
        var ordered = homeWidgetOrder.filter { !disabledHomeWidgets.contains($0) }
        // During Ramadan, promote the Fasting/Ramadan card to the front of the Smart Stack automatically!
        if isHijriRamadan(), let idx = ordered.firstIndex(of: .fasting), idx > 0 {
            ordered.remove(at: idx)
            ordered.insert(.fasting, at: 0)
        }
        return ordered
    }

    func currentSpecialOccasion(for date: Date = Date()) -> IslamicSpecialOccasion? {
        let comps = hijriComponents(for: date)
        let hMonth = comps.month ?? 1
        let hDay = comps.day ?? 1
        let weekday = Calendar.current.component(.weekday, from: date) // 6 = Friday

        // 1. Major Annual Hijri Landmarks take top priority
        if hMonth == 10 && hDay == 1 { return .eidAlFitr }
        if hMonth == 12 && hDay == 9 { return .dayOfArafah }
        if hMonth == 12 && hDay == 10 { return .eidAlAdha }
        if hMonth == 1 && hDay == 1 { return .islamicNewYear }
        if hMonth == 1 && hDay == 10 { return .dayOfAshura }
        if hMonth == 3 && hDay == 12 { return .mawlidNabi }
        if hMonth == 7 && hDay == 27 { return .israMiraj }

        if hMonth == 9 {
            if hDay == 17 { return .nuzululQuran }
            if hDay >= 21 && hDay % 2 == 1 { return .laylatulQadr }
            if hDay == 1 { return .ramadan }
            // On Fridays inside Ramadan, celebrate Jumu'ah in Ramadan or keep Ramadan arrival on first open of the season
            if weekday == 6 { return .jumuah }
            let hYear = comps.year ?? 1448
            if lastWelcomedRamadanYear != hYear { return .ramadan }
        }

        // 2. Every Friday (Sayyidul Ayyam — Jumu'ah Mubarak!)
        if weekday == 6 {
            return .jumuah
        }
        return nil
    }

    func checkRamadanArrivalOnOpen() {
        checkSpecialOccasionOnOpen()
    }

    func checkSpecialOccasionOnOpen() {
        guard hasCompletedOnboarding else { return }
        let now = Date()
        guard let occasion = currentSpecialOccasion(for: now) else { return }

        let comps = hijriComponents(for: now)
        let hYear = comps.year ?? 1448
        let occasionKey: String = {
            if occasion == .ramadan {
                return "ramadan-season-\(hYear)"
            }
            return "\(Self.dateKey(for: now))-\(occasion.rawValue)"
        }()

        guard lastWelcomedOccasionKey != occasionKey else { return }
        lastWelcomedOccasionKey = occasionKey
        if occasion == .ramadan {
            lastWelcomedRamadanYear = hYear
        }
        // Reset manual override on a brand-new special day morning if auto-theme is active
        if autoSpecialDayThemeEnabled {
            manualThemeOverrideDateKey = ""
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
            withAnimation(QuranLiquidSpring.viscous) {
                self.activeSpecialOccasionOverlay = occasion
            }
        }
    }

    func previewSpecialOccasion(_ occasion: IslamicSpecialOccasion) {
        withAnimation(QuranLiquidSpring.viscous) {
            activeSpecialOccasionOverlay = occasion
        }
    }

    // MARK: - Year-Round Fasting & Islamic Calendar Helpers

    static func dateKey(for date: Date) -> String {
        sharedISODateFormatter.string(from: date)
    }

    func isDateFasted(_ date: Date) -> Bool {
        let key = Self.dateKey(for: date)
        if fastedDateKeys.contains(key) { return true }
        if isHijriRamadan(date: date) {
            return ramadanFastedDays.contains(hijriDayNumber(date: date))
        }
        return false
    }

    /// Strict fasting-time discipline: blocks future dates, forbidden days (Eid & Tashreeq), and today before Imsak begins.
    func canLogFasting(for date: Date, now: Date = Date()) -> Bool {
        guard isDateLivedOrToday(date) else { return false }
        if islamicDayContext(for: date)?.isFastingForbidden == true {
            return false
        }
        if Calendar.current.isDateInToday(date) {
            let snap = QuranPrayerCalculator.snapshot(now: now, presetID: prayerCityPresetID)
            return now >= snap.imsakTime
        }
        return true
    }

    func toggleFastLogged(for date: Date) {
        let key = Self.dateKey(for: date)
        let inRamadan = isHijriRamadan(date: date)
        let hDay = hijriDayNumber(date: date)

        if fastedDateKeys.contains(key) || (inRamadan && ramadanFastedDays.contains(hDay)) {
            fastedDateKeys.remove(key)
            if inRamadan { ramadanFastedDays.remove(hDay) }
            recalculateUnifiedHabitStreak()
            QuranHaptics.light()
        } else {
            let now = Date()
            guard canLogFasting(for: date, now: now) else {
                QuranHaptics.light()
                return
            }
            fastedDateKeys.insert(key)
            if inRamadan { ramadanFastedDays.insert(hDay) }
            recordHabitActivity(for: date)
            QuranHaptics.success()
        }
    }

    struct IslamicDayContext: Sendable {
        let label: String
        let isMajorEvent: Bool
        let isSunnahFast: Bool
        let isFastingForbidden: Bool
    }

    func islamicDayContext(for date: Date) -> IslamicDayContext? {
        let comps = hijriComponents(for: date)
        let hMonth = comps.month ?? 1
        let hDay = comps.day ?? 1
        let weekday = Calendar.current.component(.weekday, from: date) // 2 = Mon, 5 = Thu

        // Days where fasting is prohibited in fiqh (Eid al-Fitr, Eid al-Adha, Days of Tashreeq)
        if hMonth == 10 && hDay == 1 {
            return IslamicDayContext(
                label: L.m(language, en: "Eid al-Fitr (No Fasting)", id: "Idul Fitri (Haram Berpuasa)", nl: "Eid al-Fitr (Niet vasten)", fr: "Aïd al-Fitr (Pas de jeûne)", de: "Eid al-Fitr (Kein Fasten)", zh: "开斋节（禁止斋戒）", ja: "イード・アル＝フィトル（断食禁止日）"),
                isMajorEvent: true,
                isSunnahFast: false,
                isFastingForbidden: true
            )
        }
        if hMonth == 12 && hDay == 10 {
            return IslamicDayContext(
                label: L.m(language, en: "Eid al-Adha (No Fasting)", id: "Idul Adha (Haram Berpuasa)", nl: "Eid al-Adha (Niet vasten)", fr: "Aïd al-Adha (Pas de jeûne)", de: "Eid al-Adha (Kein Fasten)", zh: "古尔邦节（禁止斋戒）", ja: "イード・アル＝アドハー（断食禁止日）"),
                isMajorEvent: true,
                isSunnahFast: false,
                isFastingForbidden: true
            )
        }
        if hMonth == 12 && (11...13).contains(hDay) {
            return IslamicDayContext(
                label: L.m(language, en: "Days of Tashreeq (No Fasting)", id: "Hari Tasyrik (Tidak Berpuasa)", nl: "Dagen van Tashreeq (Niet vasten)", fr: "Jours de Tachriq (Pas de jeûne)", de: "Taschriq-Tage (Kein Fasten)", zh: "晒肉日（禁止斋戒）", ja: "タシュリークの日々（断食禁止）"),
                isMajorEvent: true,
                isSunnahFast: false,
                isFastingForbidden: true
            )
        }

        // Obligatory Month of Ramadan
        if hMonth == 9 {
            let qadrNote = hDay >= 21 && hDay % 2 == 1
                ? L.m(language, en: " · Odd Night", id: " · Malam Ganjil", nl: " · Oneven nacht", fr: " · Nuit impaire", de: " · Ungerade Nacht", zh: " · 后十夜单数夜", ja: " · 奇数夜")
                : ""
            let dayTitle = L.m(language, en: "Ramadan Day \(hDay)", id: "Puasa Ramadhan Hari \(hDay)", nl: "Ramadan Dag \(hDay)", fr: "Ramadan Jour \(hDay)", de: "Ramadan Tag \(hDay)", zh: "斋月第 \(hDay) 天", ja: "ラマダン \(hDay) 日目")
            return IslamicDayContext(
                label: "\(dayTitle)\(qadrNote)",
                isMajorEvent: true,
                isSunnahFast: false,
                isFastingForbidden: false
            )
        }

        // Special Annual Sunnah Fasts & Islamic Landmarks
        if hMonth == 12 && hDay == 9 {
            return IslamicDayContext(
                label: L.m(language, en: "Fast of 'Arafah (9 Dhu al-Hijjah)", id: "Puasa Sunnah Arafah (9 Dzulhijjah)", nl: "Vasten van 'Arafah (9 Dhu al-Hijjah)", fr: "Jeûne d’Arafat (9 Dhou al-Hijja)", de: "Fasten am Tag von 'Arafah", zh: "阿拉法特日斋戒（朝觐月9日）", ja: "アラファ日の断食"),
                isMajorEvent: true,
                isSunnahFast: true,
                isFastingForbidden: false
            )
        }
        if hMonth == 1 && hDay == 1 {
            return IslamicDayContext(
                label: L.m(language, en: "Islamic New Year (1 Muharram)", id: "Tahun Baru Hijriah (1 Muharram)", nl: "Islamitisch Nieuwjaar (1 Muharram)", fr: "Nouvel An hégirien (1 Mouharram)", de: "Islamisches Neujahr (1. Muharram)", zh: "伊历新年（穆哈兰姆月1日）", ja: "ヒジュラ暦新年"),
                isMajorEvent: true,
                isSunnahFast: false,
                isFastingForbidden: false
            )
        }
        if hMonth == 1 && hDay == 9 {
            return IslamicDayContext(
                label: L.m(language, en: "Fast of Tasu'a (9 Muharram)", id: "Puasa Sunnah Tasu'a (9 Muharram)", nl: "Vasten van Tasu'a (9 Muharram)", fr: "Jeûne de Tasou'a (9 Mouharram)", de: "Tasu'a-Fasten (9. Muharram)", zh: "塔苏阿日斋戒（一月九日）", ja: "タースーアーの断食"),
                isMajorEvent: true,
                isSunnahFast: true,
                isFastingForbidden: false
            )
        }
        if hMonth == 1 && hDay == 10 {
            return IslamicDayContext(
                label: L.m(language, en: "Fast of 'Ashura (10 Muharram)", id: "Puasa Sunnah 'Asyura (10 Muharram)", nl: "Vasten van 'Ashura (10 Muharram)", fr: "Jeûne d’Achoura (10 Mouharram)", de: "'Aschura-Fasten (10. Muharram)", zh: "阿舒拉日斋戒（一月十日）", ja: "アーシューラーの断食"),
                isMajorEvent: true,
                isSunnahFast: true,
                isFastingForbidden: false
            )
        }
        if hMonth == 7 && hDay == 27 {
            return IslamicDayContext(
                label: L.m(language, en: "Isra' & Mi'raj (27 Rajab)", id: "Isra Mi'raj (27 Rajab)", nl: "Isra' & Mi'raj (27 Rajab)", fr: "Isra' & Mi'raj (27 Rajab)", de: "Isra' & Mi'raj (27. Radschab)", zh: "夜行登霄（莱哲卜月27日）", ja: "イスラー・ミウラージュ"),
                isMajorEvent: true,
                isSunnahFast: false,
                isFastingForbidden: false
            )
        }

        // Monthly Ayyamul Bidh (13, 14, 15 Hijriah)
        if (13...15).contains(hDay) {
            return IslamicDayContext(
                label: L.m(language, en: "Ayyamul Bidh (\(hDay)th Hijri)", id: "Puasa Ayyamul Bidh (Tgl \(hDay) Hijriah)", nl: "Ayyamul Bidh (\(hDay)e Hijri)", fr: "Jours Blancs (\(hDay) Hégire)", de: "Ayyamul Bidh (\(hDay). Hijri)", zh: "白昼三日斋（伊历\(hDay)日）", ja: "アイヤームル・ビード（ヒジュラ暦\(hDay)日）"),
                isMajorEvent: false,
                isSunnahFast: true,
                isFastingForbidden: false
            )
        }

        // Weekly Sunnah Monday / Thursday
        if weekday == 2 {
            return IslamicDayContext(
                label: L.m(language, en: "Monday Sunnah Fast", id: "Puasa Sunnah Senin", nl: "Maandag Sunnah-vasten", fr: "Jeûne sounnah du lundi", de: "Montags-Sunnah-Fasten", zh: "周一圣行斋", ja: "月曜のスンナ断食"),
                isMajorEvent: false,
                isSunnahFast: true,
                isFastingForbidden: false
            )
        }
        if weekday == 5 {
            return IslamicDayContext(
                label: L.m(language, en: "Thursday Sunnah Fast", id: "Puasa Sunnah Kamis", nl: "Donderdag Sunnah-vasten", fr: "Jeûne sounnah du jeudi", de: "Donnerstags-Sunnah-Fasten", zh: "周四圣行斋", ja: "木曜のスンナ断食"),
                isMajorEvent: false,
                isSunnahFast: true,
                isFastingForbidden: false
            )
        }

        if hMonth == 10 && hDay >= 2 {
            return IslamicDayContext(
                label: L.m(language, en: "Month of Shawwal (6-Day Sunnah Window)", id: "Bulan Syawal (Waktu Puasa 6 Hari Syawal)", nl: "Maand Shawwal (6 dagen Sunnah-vasten)", fr: "Mois de Chawwal (Jeûne des 6 jours)", de: "Monat Schawwal (6 Tage Sunnah-Fasten)", zh: "闪瓦鲁月（六日副功斋期）", ja: "シャウワール月（6日間のスンナ断食）"),
                isMajorEvent: false,
                isSunnahFast: true,
                isFastingForbidden: false
            )
        }

        return nil
    }

    func scheduleWidgetSync() {
        // Persist atomic App Group snapshot & shared UserDefaults immediately (0.1ms) so backgrounding never loses state!
        writeWidgetSharedStateImmediately()
        widgetSyncTask?.cancel()
        widgetSyncTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 75_000_000)
            guard !Task.isCancelled, self != nil else { return }
            WidgetCenter.shared.reloadAllTimelines()
            #if compiler(>=6.0)
            if #available(iOS 18.0, *) {
                ControlCenter.shared.reloadAllControls()
            }
            #endif
        }
    }

    private func writeWidgetSharedStateImmediately(surahName: String? = nil, surahArabic: String? = nil) {
        let today = Self.todayKey()
        let completedList = Array(worshipEntry(for: Date()).completedPrayers)
        let fastedToday = fastedDateKeys.contains(today) || (isHijriRamadan() && ramadanFastedDays.contains(hijriDayNumber()))
        let isRamadanNow = isHijriRamadan()
        let hDay = hijriDayNumber()
        let activeThemeRaw = effectiveTheme.rawValue
        let activeAppearanceRaw = appearanceMode.rawValue
        let effectiveSpot = activeReaderLiveSpot ?? lastRead

        let written = QuranWidgetSharedBridge.mutateSnapshot { snap in
            snap.languageRaw = language.rawValue
            snap.themeRaw = activeThemeRaw
            snap.appearanceRaw = activeAppearanceRaw
            snap.prayerCityPresetID = prayerCityPresetID
            if UserDefaults.standard.bool(forKey: "alquran.gpsHasFix") {
                snap.gpsHasFix = true
                snap.gpsLatitude = UserDefaults.standard.double(forKey: "alquran.gpsLatitude")
                snap.gpsLongitude = UserDefaults.standard.double(forKey: "alquran.gpsLongitude")
                if let city = UserDefaults.standard.string(forKey: "alquran.gpsCityName"), !city.isEmpty {
                    snap.gpsCityName = city
                }
            }
            snap.hijriMethodRaw = hijriMethod.rawValue
            snap.hijriDayOffset = hijriDayOffset
            snap.isRamadan = isRamadanNow
            snap.hijriDay = hDay
            snap.dailyPageGoal = max(1, dailyPageGoal)
            let todayActive = isTodayHabitStreakActive
            snap.readPagesTodayCount = readPagesToday.count
            snap.readPagesAllCount = readPagesAllTime.count
            snap.streakDays = max(streakDays, todayActive ? 1 : 0)
            snap.isTodayStreakActive = todayActive
            snap.todayHabitsDone = todayCompletedHabitPillarsCount
            snap.qadhaTarget = qadhaTargetDays
            snap.qadhaCompleted = qadhaCompletedDays
            snap.qadhaRemaining = max(0, qadhaTargetDays - qadhaCompletedDays)
            snap.tasbihCount = tasbihCount
            snap.tasbihCycle = tasbihCycle
            snap.tasbihPhraseIdx = min(9, max(0, tasbihPhraseIndex))
            snap.completedPrayersDate = today
            snap.completedPrayers = completedList
            snap.fastedToday = fastedToday
            snap.watchConfig = watchConfig

            if let lr = effectiveSpot {
                let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: lr.surahNumber)
                snap.lastSurahNumber = lr.surahNumber
                snap.lastAyahNumber = lr.ayahNumber
                snap.lastPage = lr.page
                snap.lastJuz = lr.juz
                snap.lastSurahName = surahName ?? canonical.latin
                snap.lastSurahArabic = surahArabic ?? canonical.arabic
            } else {
                let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: 1)
                snap.lastSurahNumber = 1
                snap.lastAyahNumber = 1
                snap.lastPage = 1
                snap.lastJuz = 1
                snap.lastSurahName = surahName ?? canonical.latin
                snap.lastSurahArabic = surahArabic ?? canonical.arabic
            }
        }
        QuranWatchSyncService.shared.pushSnapshot(written)
    }

    func syncWidgetSharedDefaults(surahName: String? = nil, surahArabic: String? = nil) {
        widgetSyncTask?.cancel()
        writeWidgetSharedStateImmediately(surahName: surahName, surahArabic: surahArabic)
        WidgetCenter.shared.reloadAllTimelines()
        #if compiler(>=6.0)
        if #available(iOS 18.0, *) {
            ControlCenter.shared.reloadAllControls()
        }
        #endif
    }

    func applyIncomingWatchPayload(_ payload: QuranWatchIncomingPayload) {
        if let sNum = payload.lastSurahNumber, let aNum = payload.lastAyahNumber {
            let page = max(1, min(604, payload.lastPage ?? lastRead?.page ?? 1))
            let juz = max(1, min(30, payload.lastJuz ?? lastRead?.juz ?? 1))
            lastRead = QuranReadingPosition(
                surahNumber: max(1, min(114, sNum)),
                ayahNumber: max(1, aNum),
                page: page,
                juz: juz,
                updatedAt: Date()
            )
            if let newlyRead = payload.newlyReadPage {
                readPagesToday.insert(max(1, min(604, newlyRead)))
                readPagesAllTime.insert(max(1, min(604, newlyRead)))
                updateStreak(today: Self.todayKey())
            }
        }
        if let modeRaw = payload.watchContentModeRaw,
           let parsedMode = QuranWatchContentMode(rawValue: modeRaw),
           watchConfig.contentMode != parsedMode {
            watchConfig.contentMode = parsedMode
        }
        if let adhanEn = payload.watchAdhanEnabled,
           watchConfig.adhanNotificationsEnabled != adhanEn {
            watchConfig.adhanNotificationsEnabled = adhanEn
        }
        if let adhanPrs = payload.watchAdhanPrayers,
           watchConfig.adhanEnabledPrayers != adhanPrs {
            watchConfig.adhanEnabledPrayers = adhanPrs
        }
        ingestInteractiveWidgetUpdates(triggerReload: true)
    }

    /// Merges any interactive Home Screen widget mutations (Tasbih taps, Adhkar taps, prayer check-ins, fasting toggles, +1 page logs) back into live app state.
    func ingestInteractiveWidgetUpdates(triggerReload: Bool = true) {
        guard let snap = QuranWidgetSharedBridge.readSnapshot() else { return }
        let today = Self.todayKey()
        var didMutate = false

        if snap.tasbihDirty {
            let nextCount = max(0, snap.tasbihCount)
            if tasbihCount != nextCount {
                tasbihCount = nextCount
            }
            recordHabitActivity()
            didMutate = true
        }
        if snap.tasbihPhraseDirty {
            let nextIdx = max(0, min(9, snap.tasbihPhraseIdx))
            if tasbihPhraseIndex != nextIdx {
                tasbihPhraseIndex = nextIdx
            }
            didMutate = true
        }
        if snap.adhkarDirty && snap.adhkarDate == today {
            let widgetKey = "widget_adhkar_\(snap.adhkarIdx)"
            let recorded = max(adhkarCountsToday[widgetKey] ?? 0, max(1, snap.adhkarCount))
            adhkarCountsToday[widgetKey] = recorded
            recordHabitActivity()
            didMutate = true
        }
        if snap.prayersDirty && snap.completedPrayersDate == today {
            var entry = worshipEntry(for: Date())
            entry.completedPrayers = Set(snap.completedPrayers)
            dailyWorshipByDate[today] = entry.hasAnyActivity ? entry : nil
            if !snap.completedPrayers.isEmpty {
                recordHabitActivity()
            } else {
                recalculateUnifiedHabitStreak()
            }
            didMutate = true
        }
        if snap.fastingDirty && snap.completedPrayersDate == today {
            if snap.fastedToday {
                fastedDateKeys.insert(today)
                if isHijriRamadan() {
                    ramadanFastedDays.insert(hijriDayNumber())
                }
                recordHabitActivity()
            } else {
                fastedDateKeys.remove(today)
                if isHijriRamadan() {
                    ramadanFastedDays.remove(hijriDayNumber())
                }
                recalculateUnifiedHabitStreak()
            }
            didMutate = true
        }
        if snap.pendingExtraPages > 0 {
            var cursor = (activeReaderLiveSpot ?? lastRead)?.page ?? 0
            for _ in 0..<min(snap.pendingExtraPages, 30) {
                cursor = min(604, max(1, cursor + 1))
                readPagesToday.insert(cursor)
                readPagesAllTime.insert(cursor)
            }
            if let lr = lastRead {
                lastRead = QuranReadingPosition(
                    surahNumber: lr.surahNumber,
                    ayahNumber: lr.ayahNumber,
                    page: max(lr.page, cursor),
                    juz: lr.juz,
                    updatedAt: Date()
                )
            }
            updateStreak(today: today)
            didMutate = true
        }

        if didMutate {
            QuranWidgetSharedBridge.mutateSnapshot { clean in
                clean.tasbihDirty = false
                clean.tasbihPhraseDirty = false
                clean.adhkarDirty = false
                clean.prayersDirty = false
                clean.fastingDirty = false
                clean.pendingExtraPages = 0
            }
            writeWidgetSharedStateImmediately()
            if triggerReload {
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
    }

    func relativeTimeShort(from date: Date, now: Date = Date()) -> String {
        let diff = max(0, Int(now.timeIntervalSince(date)))
        if diff < 90 {
            return L.m(language, en: "Just now", id: "Baru saja", nl: "Zojuist", fr: "À l’instant", de: "Gerade eben", zh: "刚刚", ja: "たった今")
        } else if diff < 3600 {
            return "\(diff / 60)m"
        } else if diff < 86400 {
            return "\(diff / 3600)h"
        } else if diff < 172800 {
            return L.m(language, en: "Yesterday", id: "Kemarin", nl: "Gisteren", fr: "Hier", de: "Gestern", zh: "昨天", ja: "昨日")
        } else {
            return Self.shortMonthDayString(from: date, language: language)
        }
    }

    // MARK: - Smart In-Tab & Cross-Tab Navigation Helpers (Always Pops Back to Exact Previous Screen!)

    func pushHomeRoute(_ route: HomeRoute) {
        switch selectedTab {
        case .read:
            if navigationPath.last != route {
                navigationPath.append(route)
            }
        case .search:
            if agendaNavigationPath.last != route {
                agendaNavigationPath.append(route)
            }
        case .bookmarks:
            pendingJournalSharedRoute = route
        case .settings:
            crossTabReturnTab = .settings
            selectedTab = .read
            if navigationPath.last != route {
                navigationPath.append(route)
            }
        }
    }

    func consumeCrossTabReturnIfNeeded(from poppedTab: QuranTab) {
        guard let origin = crossTabReturnTab, origin != poppedTab else { return }
        crossTabReturnTab = nil
        selectedTab = origin
    }

    func openAdhkar(category: AdhkarCategory? = nil) {
        initialAdhkarCategory = category
        pushHomeRoute(.adhkarDua)
    }

    func openHabitSummaryPage() {
        pendingSettingsSubpageRaw = nil
        isInsideSettingsSubpage = false
        selectedTab = .settings
    }

    func openThemePage() {
        if selectedTab == .settings {
            pendingSettingsSubpageRaw = "themeAtelier"
        } else {
            pushHomeRoute(.themeAtelier)
        }
    }

    func openHijriCalendarPage() {
        if selectedTab == .settings {
            pendingSettingsSubpageRaw = "hijriCalendar"
        } else {
            pushHomeRoute(.hijriCalendarSettings)
        }
    }

    func openTajwidGuidePage(focusedRule: TajwidRule? = nil) {
        if let focusedRule {
            focusedTajwidRule = focusedRule
        }
        if selectedTab == .settings {
            pendingSettingsSubpageRaw = "tajwidGuide"
        } else {
            pushHomeRoute(.tajwidGuide)
        }
    }

    func incrementAdhkar(id: String, target: Int) {
        let current = adhkarCountsToday[id] ?? 0
        if current >= target {
            adhkarCountsToday[id] = 0
            QuranHaptics.light()
        } else {
            let next = current + 1
            adhkarCountsToday[id] = next
            recordHabitActivity()
            if next == target {
                QuranHaptics.success()
            } else {
                QuranHaptics.selection()
            }
        }
    }

    // MARK: - Navigation Helpers

    /// Deterministically switches to the main Read reader and opens the exact Surah and exact Ayah from a Special-Day Welcome Screen.
    func openSurahFromWelcomeScreen(_ surahNumber: Int, ayah: Int, page: Int? = nil) {
        let exactAyah = max(1, ayah)
        crossTabReturnTab = nil
        pendingSettingsSubpageRaw = nil
        isInsideSettingsSubpage = false

        if selectedTab != .read {
            selectedTab = .read
        }

        let readerCurrentlyMountedOnRead: Bool = {
            guard let last = navigationPath.last else { return false }
            if case .reader = last { return isInsideSurahReader }
            return false
        }()

        if readerCurrentlyMountedOnRead {
            isInsideSurahReader = true
            pendingInReaderJump = InReaderJumpRequest(
                surahNumber: surahNumber,
                ayahNumber: exactAyah,
                preferredMode: nil
            )
            QuranTabBarAnimator.syncStoreSubscreenState(true, animated: false)
            return
        }

        isInsideSurahReader = true
        let targetRoute = HomeRoute.reader(
            ReaderRoute(
                surahNumber: surahNumber,
                targetAyahNumber: exactAyah,
                initialPage: page,
                preferredMode: nil
            )
        )
        var cleanedPath = navigationPath.filter {
            if case .reader = $0 { return false }
            return true
        }
        cleanedPath.append(targetRoute)
        navigationPath = cleanedPath
        QuranTabBarAnimator.syncStoreSubscreenState(true, animated: false)
    }

    func openSurah(_ surahNumber: Int, ayah: Int? = nil, page: Int? = nil, mode: ReaderDisplayMode? = nil) {
        if isInsideSurahReader {
            pendingInReaderJump = InReaderJumpRequest(
                surahNumber: surahNumber,
                ayahNumber: max(1, ayah ?? 1),
                preferredMode: mode
            )
            return
        }
        isInsideSurahReader = true
        let route = HomeRoute.reader(
            ReaderRoute(
                surahNumber: surahNumber,
                targetAyahNumber: ayah,
                initialPage: page,
                preferredMode: mode
            )
        )
        pushHomeRoute(route)
    }

    func openPrayerTimesPage(focusFasting: Bool = false) {
        if focusFasting {
            openFastingPage()
            return
        }
        initialPrayerPageFocusFasting = false
        pushHomeRoute(.prayerTimes)
    }

    func openFastingPage() {
        initialPrayerPageFocusFasting = false
        pushHomeRoute(.fastingAndQadha)
    }

    func syncPrayerLiveActivity() {
        liveActivitySyncTask?.cancel()
        liveActivitySyncTask = Task { @MainActor [weak self] in
            // Yield past the active button-tap / navigation-push animation frame so chronod XPC never stalls UI responsiveness!
            try? await Task.sleep(nanoseconds: 120_000_000)
            guard !Task.isCancelled, let self else { return }
            if self.isInsideSurahReader || self.isAudioCurrentlyPlaying {
                QuranLiveActivityManager.shared.endAllPrayerActivities()
                QuranLiveActivityManager.shared.endRecitationLiveActivity()
                return
            }
            guard self.prayerLiveActivityEnabled || QuranLiveActivityManager.shared.hasActivePrayerActivity else {
                return
            }
            let now = Date()
            let worship = self.worshipEntry(for: now)
            QuranLiveActivityManager.shared.syncPrayerLiveActivity(
                enabled: self.prayerLiveActivityEnabled,
                presetID: self.prayerCityPresetID,
                language: self.language,
                hijriDateText: self.hijriDateString(date: now),
                completedPrayers: worship.completedPrayers,
                readPagesTodayCount: self.readPagesToday.count,
                dailyPageGoal: self.dailyPageGoal,
                fastedToday: self.isDateFasted(now),
                themeRaw: self.effectiveTheme.rawValue,
                appearanceRaw: self.appearanceMode.rawValue
            )
        }
    }

    func jumpToActiveAudioVerse(surah: Int, ayah: Int, page: Int? = nil) {
        openSurah(surah, ayah: ayah, page: page)
    }

    func openSurahContext(surahNumber: Int, isTranslationOnly: Bool) {
        let route = HomeRoute.surahContext(
            SurahContextRoute(surahNumber: surahNumber, isTranslationOnly: isTranslationOnly)
        )
        pushHomeRoute(route)
    }

    // MARK: - Agenda Tasks & Widget Stack Slot Helpers

    private static func parseDateKey(_ key: String, calendar cal: Calendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
              let d = cal.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else {
            return nil
        }
        return cal.startOfDay(for: d)
    }

    private func locateStoredAgendaTask(id: UUID, preferredDateKey: String? = nil) -> (bucketKey: String, index: Int)? {
        if let pref = preferredDateKey,
           let list = agendaTasksByDate[pref],
           let idx = list.firstIndex(where: { $0.id == id }) {
            return (pref, idx)
        }
        for (bKey, list) in agendaTasksByDate {
            if let idx = list.firstIndex(where: { $0.id == id }) {
                return (bKey, idx)
            }
        }
        return nil
    }

    var allRecurringAgendaItems: [(anchorKey: String, anchorDate: Date, item: AgendaTaskItem)] {
        let cal = Calendar.current
        var out: [(String, Date, AgendaTaskItem)] = []
        for (bKey, list) in agendaTasksByDate {
            guard let anchorDate = Self.parseDateKey(bKey, calendar: cal) else { continue }
            for item in list where item.repeatRule.isRecurring {
                out.append((bKey, anchorDate, item))
            }
        }
        return out
    }

    func hasAgendaTasks(on date: Date, dateKey: String) -> Bool {
        let direct = (agendaTasksByDate[dateKey] ?? []).filter { !$0.skippedDateKeys.contains(dateKey) }
        if !direct.isEmpty { return true }
        let cal = Calendar.current
        for (anchorKey, anchorDate, item) in allRecurringAgendaItems {
            if anchorKey == dateKey { continue }
            if !item.skippedDateKeys.contains(dateKey) && item.repeatRule.matches(date: date, anchorDate: anchorDate, calendar: cal) {
                return true
            }
        }
        return false
    }

    func agendaTasks(for date: Date) -> [AgendaTaskItem] {
        let cal = Calendar.current
        let targetKey = Self.dateKey(for: date)
        var resolved: [AgendaTaskItem] = []
        var seenIDs = Set<UUID>()

        // 1. Direct items stored on targetKey
        for var item in (agendaTasksByDate[targetKey] ?? []) {
            guard !item.skippedDateKeys.contains(targetKey) else { continue }
            var done = item.isCompleted(on: targetKey, isAnchorDate: true)
            if !done, let habit = item.linkedHabit, isDateLivedOrToday(date) {
                if habit == .charity && (dailyWorshipByDate[targetKey]?.charityDone == true) {
                    done = true
                } else if habit == .fasting && (fastedDateKeys.contains(targetKey) || isDateFasted(date)) {
                    done = true
                }
            }
            item.isCompleted = done
            resolved.append(item)
            seenIDs.insert(item.id)
        }

        // 2. Active recurring habits stored on earlier anchor dates
        for (_, anchorDate, var item) in allRecurringAgendaItems {
            guard !seenIDs.contains(item.id),
                  !item.skippedDateKeys.contains(targetKey),
                  item.repeatRule.matches(date: date, anchorDate: anchorDate, calendar: cal) else { continue }
            var done = item.completedDateKeys.contains(targetKey)
            if !done, let habit = item.linkedHabit, isDateLivedOrToday(date) {
                if habit == .charity && (dailyWorshipByDate[targetKey]?.charityDone == true) {
                    done = true
                } else if habit == .fasting && (fastedDateKeys.contains(targetKey) || isDateFasted(date)) {
                    done = true
                }
            }
            item.isCompleted = done
            resolved.append(item)
            seenIDs.insert(item.id)
        }

        return resolved.sorted { a, b in
            if a.isCompleted != b.isCompleted { return !a.isCompleted && b.isCompleted }
            switch (a.scheduledHour, b.scheduledHour) {
            case let (ha?, hb?):
                let ma = a.scheduledMinute ?? 0
                let mb = b.scheduledMinute ?? 0
                if ha * 60 + ma != hb * 60 + mb {
                    return (ha * 60 + ma) < (hb * 60 + mb)
                }
            case (_?, nil):
                return true
            case (nil, _?):
                return false
            case (nil, nil):
                break
            }
            if a.reminderEnabled != b.reminderEnabled { return a.reminderEnabled && !b.reminderEnabled }
            return a.createdAt < b.createdAt
        }
    }

    func togglePriorityAgendaTask(id: UUID, for date: Date) {
        toggleReminderAgendaTask(id: id, for: date)
    }

    func toggleReminderAgendaTask(id: UUID, for date: Date) {
        let key = Self.dateKey(for: date)
        guard let loc = locateStoredAgendaTask(id: id, preferredDateKey: key),
              var list = agendaTasksByDate[loc.bucketKey] else { return }
        let idx = loc.index
        list[idx].reminderEnabled.toggle()
        list[idx].isPriority = list[idx].reminderEnabled

        if list[idx].reminderEnabled && !list[idx].hasScheduledTime {
            let cal = Calendar.current
            if cal.isDateInToday(date) {
                let nextHourDate = Date().addingTimeInterval(3600)
                let h = cal.component(.hour, from: nextHourDate)
                list[idx].scheduledHour = max(8, min(22, h))
                list[idx].scheduledMinute = 0
            } else {
                list[idx].scheduledHour = 8
                list[idx].scheduledMinute = 0
            }
        }

        let updated = list[idx]
        agendaTasksByDate[loc.bucketKey] = list
        let anchorDate = Self.parseDateKey(loc.bucketKey) ?? date
        QuranAgendaNotificationScheduler.sync(item: updated, date: anchorDate, language: language)
        QuranHaptics.selection()
    }

    func saveAgendaTask(_ item: AgendaTaskItem, for date: Date, originalDate: Date? = nil) {
        let trimmed = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var normalized = item
        normalized.title = trimmed
        normalized.notes = item.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        normalized.isPriority = normalized.reminderEnabled

        // Remove from any previous bucket if moved or edited from a projected date
        if let existingLoc = locateStoredAgendaTask(id: normalized.id, preferredDateKey: originalDate.map { Self.dateKey(for: $0) }) {
            let targetBucket = normalized.repeatRule.isRecurring && originalDate != nil
                ? min(existingLoc.bucketKey, Self.dateKey(for: date))
                : Self.dateKey(for: date)
            if existingLoc.bucketKey != targetBucket, var oldList = agendaTasksByDate[existingLoc.bucketKey] {
                oldList.removeAll { $0.id == normalized.id }
                agendaTasksByDate[existingLoc.bucketKey] = oldList.isEmpty ? nil : oldList
            }
            var list = agendaTasksByDate[targetBucket] ?? []
            if let idx = list.firstIndex(where: { $0.id == normalized.id }) {
                list[idx] = normalized
            } else {
                list.append(normalized)
            }
            agendaTasksByDate[targetBucket] = list
            let notifDate = Self.parseDateKey(targetBucket) ?? date
            QuranAgendaNotificationScheduler.sync(item: normalized, date: notifDate, language: language)
            QuranHaptics.success()
            return
        }

        let key = Self.dateKey(for: date)
        var list = agendaTasksByDate[key] ?? []
        if let idx = list.firstIndex(where: { $0.id == normalized.id }) {
            list[idx] = normalized
        } else {
            list.append(normalized)
        }
        agendaTasksByDate[key] = list
        QuranAgendaNotificationScheduler.sync(item: normalized, date: date, language: language)
        QuranHaptics.success()
    }

    func addAgendaTask(title: String, for date: Date) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let inferred = AgendaLinkedHabit.infer(from: trimmed)
        let item = AgendaTaskItem(
            title: trimmed,
            repeatRule: inferred.repeatRule ?? .once,
            linkedHabit: inferred.habit
        )
        saveAgendaTask(item, for: date)
    }

    func toggleAgendaTask(id: UUID, for date: Date) {
        let key = Self.dateKey(for: date)
        guard let loc = locateStoredAgendaTask(id: id, preferredDateKey: key),
              var list = agendaTasksByDate[loc.bucketKey] else { return }
        let idx = loc.index
        let isAnchor = (loc.bucketKey == key)
        let currentlyDone: Bool = {
            if list[idx].isCompleted(on: key, isAnchorDate: isAnchor) { return true }
            if let habit = list[idx].linkedHabit, isDateLivedOrToday(date) {
                if habit == .charity && (dailyWorshipByDate[key]?.charityDone == true) { return true }
                if habit == .fasting && (fastedDateKeys.contains(key) || isDateFasted(date)) { return true }
            }
            return false
        }()

        if !currentlyDone {
            guard isDateLivedOrToday(date) else { return }
        }
        let nextDone = !currentlyDone

        if list[idx].repeatRule.isRecurring {
            if nextDone {
                list[idx].completedDateKeys.insert(key)
            } else {
                list[idx].completedDateKeys.remove(key)
            }
        } else {
            list[idx].isCompleted = nextDone
            if nextDone {
                list[idx].completedDateKeys.insert(key)
            } else {
                list[idx].completedDateKeys.remove(key)
            }
        }

        let updated = list[idx]
        agendaTasksByDate[loc.bucketKey] = list

        // Sync directly with native app worship & habit trackers!
        if nextDone {
            recordHabitActivity(for: date)
        }
        if let habit = updated.linkedHabit {
            switch habit {
            case .charity:
                var entry = worshipEntry(for: date)
                entry.charityDone = nextDone
                dailyWorshipByDate[key] = entry.hasAnyActivity ? entry : nil
            case .fasting:
                let forbidden = islamicDayContext(for: date)?.isFastingForbidden == true
                if !forbidden {
                    if nextDone {
                        fastedDateKeys.insert(key)
                    } else {
                        fastedDateKeys.remove(key)
                    }
                }
            default:
                break
            }
        }
        recalculateUnifiedHabitStreak()
        let notifDate = Self.parseDateKey(loc.bucketKey) ?? date
        QuranAgendaNotificationScheduler.sync(item: updated, date: notifDate, language: language)
        QuranHaptics.selection()
    }

    func deleteAgendaTask(id: UUID, for date: Date, deleteEntireSeries: Bool = true) {
        let key = Self.dateKey(for: date)
        guard let loc = locateStoredAgendaTask(id: id, preferredDateKey: key),
              var list = agendaTasksByDate[loc.bucketKey] else { return }
        if !deleteEntireSeries && list[loc.index].repeatRule.isRecurring {
            list[loc.index].skippedDateKeys.insert(key)
            agendaTasksByDate[loc.bucketKey] = list
            QuranHaptics.light()
            return
        }
        QuranAgendaNotificationScheduler.cancel(itemID: id)
        list.remove(at: loc.index)
        agendaTasksByDate[loc.bucketKey] = list.isEmpty ? nil : list
        QuranHaptics.light()
    }

    // MARK: - Integrated Daily Worship & Buku Agenda Ramadhan Helpers

    func worshipEntry(for date: Date) -> DailyWorshipEntry {
        let key = Self.dateKey(for: date)
        var entry = dailyWorshipByDate[key] ?? DailyWorshipEntry()
        if isHijriRamadan(date: date) && ramadanTarawihDays.contains(hijriDayNumber(date: date)) {
            entry.completedPrayers.insert("tarawih")
        }
        if Calendar.current.isDateInToday(date) {
            if !readPagesToday.isEmpty {
                entry.readPages.formUnion(readPagesToday)
            }
            if entry.lastSurahNumber == nil, let lr = lastRead, Calendar.current.isDateInToday(lr.updatedAt) {
                entry.lastSurahNumber = lr.surahNumber
                entry.lastAyahNumber = lr.ayahNumber
            }
        }
        return entry
    }

    /// Strict prayer-time discipline: on today's schedule, a prayer cannot be checked off before its scheduled time arrives.
    func canLogWorshipPrayer(_ prayerID: String, for date: Date, now: Date = Date()) -> Bool {
        guard isDateLivedOrToday(date) else { return false }
        guard Calendar.current.isDateInToday(date) else { return true }
        let snap = QuranPrayerCalculator.snapshot(now: now, presetID: prayerCityPresetID)
        if let kind = PrayerKind(rawValue: prayerID) {
            guard let scheduled = snap.todayEntries.first(where: { $0.kind == kind }) else { return false }
            return now >= scheduled.time
        }
        switch prayerID {
        case "dhuha":
            return now >= snap.dhuhaTime
        case "tarawih":
            guard let ishaTime = snap.todayEntries.first(where: { $0.kind == .isha })?.time else { return false }
            return now >= ishaTime
        case "tahajjud":
            let ishaTime = snap.todayEntries.first(where: { $0.kind == .isha })?.time ?? snap.maghribTime
            return now < snap.fajrTime || now >= ishaTime
        default:
            return true
        }
    }

    func toggleWorshipPrayer(_ prayerID: String, for date: Date) {
        let key = Self.dateKey(for: date)
        var entry = worshipEntry(for: date)
        let inRamadan = isHijriRamadan(date: date)
        let hDay = hijriDayNumber(date: date)

        if entry.completedPrayers.contains(prayerID) {
            entry.completedPrayers.remove(prayerID)
            if prayerID == "tarawih" && inRamadan {
                ramadanTarawihDays.remove(hDay)
            }
            QuranHaptics.light()
        } else {
            let now = Date()
            guard canLogWorshipPrayer(prayerID, for: date, now: now) else {
                QuranHaptics.light()
                return
            }
            entry.completedPrayers.insert(prayerID)
            if prayerID == "tarawih" && inRamadan {
                ramadanTarawihDays.insert(hDay)
            }
            recordHabitActivity(for: date)
            QuranHaptics.selection()
        }
        dailyWorshipByDate[key] = entry.hasAnyActivity ? entry : nil
        recalculateUnifiedHabitStreak()
        if Calendar.current.isDateInToday(date) && prayerLiveActivityEnabled {
            syncPrayerLiveActivity()
        }
    }

    func toggleDailyCharity(for date: Date) {
        let key = Self.dateKey(for: date)
        var entry = worshipEntry(for: date)
        if !entry.charityDone {
            guard isDateLivedOrToday(date) else { return }
        }
        entry.charityDone.toggle()
        if entry.charityDone {
            recordHabitActivity(for: date)
            QuranHaptics.success()
        } else {
            QuranHaptics.light()
        }
        dailyWorshipByDate[key] = entry.hasAnyActivity ? entry : nil
        recalculateUnifiedHabitStreak()
        if Calendar.current.isDateInToday(date) && prayerLiveActivityEnabled {
            syncPrayerLiveActivity()
        }
    }

    func openOrCreateAgendaNote(for date: Date, existingNote: QuranJournalNote? = nil) {
        if selectedTab != .bookmarks {
            crossTabReturnTab = selectedTab
        }
        isEditingJournalNote = true
        selectedTab = .bookmarks

        if let existingNote {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                self.pendingOpenNoteID = existingNote.id
            }
            return
        }

        if isHijriRamadan(date: date) {
            let hDay = hijriDayNumber(date: date)
            pendingPrefilledNoteTitle = L.m(
                language,
                en: "Ramadan Day \(hDay) · Sermon & Reflection",
                id: "Ramadhan Hari ke-\(hDay) · Kultum & Tadabbur",
                nl: "Ramadan Dag \(hDay) · Overdenking",
                fr: "Ramadan Jour \(hDay) · Méditation",
                de: "Ramadan Tag \(hDay) · Reflexion",
                zh: "斋月第 \(hDay) 天 · 省思与笔记",
                ja: "ラマダン \(hDay) 日目 · 省察ノート"
            )
        } else {
            let dText = Self.shortMonthDayString(from: date, language: language)
            let reflWord = L.m(language, en: "Reflection", id: "Catatan & Tadabbur", nl: "Overdenking", fr: "Réflexion", de: "Reflexion", zh: "读经札记", ja: "省察ノート")
            pendingPrefilledNoteTitle = "\(reflWord) · \(dText)"
        }
        pendingPrefilledNoteDate = Calendar.current.isDateInToday(date)
            ? Date()
            : Calendar.current.startOfDay(for: date).addingTimeInterval(12 * 3600)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            self.showNewNoteEditor = true
        }
    }

    func addHomeWidget(kind: HomeSmartWidgetKind, size: HomeWidgetSize) {
        if let existingIdx = homeWidgetSlots.firstIndex(where: { $0.kind == kind }) {
            homeWidgetSlots[existingIdx].size = size
        } else {
            homeWidgetSlots.append(HomeWidgetSlot(size: size, kind: kind))
        }
        QuranHaptics.success()
    }

    func removeHomeWidget(id: UUID) {
        homeWidgetSlots.removeAll { $0.id == id }
        QuranHaptics.light()
    }

    func toggleHomeWidgetSize(id: UUID) {
        guard let idx = homeWidgetSlots.firstIndex(where: { $0.id == id }) else { return }
        homeWidgetSlots[idx].size = (homeWidgetSlots[idx].size == .small) ? .medium : .small
        QuranHaptics.selection()
    }

    func moveHomeWidget(id: UUID, direction: Int) {
        guard let idx = homeWidgetSlots.firstIndex(where: { $0.id == id }) else { return }
        let target = idx + direction
        guard target >= 0 && target < homeWidgetSlots.count else { return }
        homeWidgetSlots.swapAt(idx, target)
        QuranHaptics.selection()
    }

    func relocateHomeWidget(fromID: UUID, toID: UUID) {
        guard fromID != toID,
              let fromIdx = homeWidgetSlots.firstIndex(where: { $0.id == fromID }),
              let toIdx = homeWidgetSlots.firstIndex(where: { $0.id == toID }) else { return }
        let moved = homeWidgetSlots.remove(at: fromIdx)
        homeWidgetSlots.insert(moved, at: toIdx)
        QuranHaptics.wheelDetent(velocityFactor: 0.25)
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
        var todayWorship = dailyWorshipByDate[today] ?? DailyWorshipEntry()
        let hadPageAlready = todayWorship.readPages.contains(page)
        let sameSurahSpot = (todayWorship.lastSurahNumber == surahNumber && todayWorship.lastAyahNumber == ayahNumber)
        if !hadPageAlready || !sameSurahSpot || dailyWorshipByDate[today] == nil {
            todayWorship.readPages.insert(page)
            todayWorship.lastSurahNumber = surahNumber
            todayWorship.lastAyahNumber = ayahNumber
            dailyWorshipByDate[today] = todayWorship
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
        recalculateUnifiedHabitStreak()
        QuranHaptics.light()
        showToast(L.toastProgressReset(language))
    }

    /// Collects every calendar day key (`yyyy-MM-dd`) on which the user completed ≥1 Islamic habit or reflection across the app.
    var allActiveHabitDateKeys: Set<String> {
        var keys = activeHabitDateKeys
        for (k, entry) in dailyWorshipByDate where entry.hasAnyActivity {
            keys.insert(k)
        }
        keys.formUnion(fastedDateKeys)
        keys.formUnion(dailyMoodByDate.keys)
        keys.formUnion(dailyMoodValenceByDate.keys)
        for note in journalNotes {
            keys.insert(Self.dateKey(for: note.createdAt))
        }
        for (k, tasks) in agendaTasksByDate where tasks.contains(where: \.isCompleted) {
            keys.insert(k)
        }
        let today = Self.todayKey()
        if !readPagesToday.isEmpty
            || adhkarCountsToday.values.contains(where: { $0 > 0 })
            || !quranicDuaCompletedToday.isEmpty {
            keys.insert(today)
        }
        if let lastDate = UserDefaults.standard.string(forKey: Keys.lastStreakDate), !lastDate.isEmpty {
            keys.insert(lastDate)
        }
        return keys
    }

    /// Counts how many distinct daily habit pillars (out of 5: Tilawah, Sholat, Puasa, Dzikir/Doa, Jurnal/Mood) have been practiced today.
    var todayCompletedHabitPillarsCount: Int {
        let now = Date()
        let today = Self.todayKey()
        let worship = worshipEntry(for: now)
        var count = 0
        if !worship.readPages.isEmpty || !readPagesToday.isEmpty {
            count += 1
        }
        if !worship.completedPrayers.isEmpty {
            count += 1
        }
        if isDateFasted(now) {
            count += 1
        }
        if adhkarCountsToday.values.contains(where: { $0 > 0 }) || !quranicDuaCompletedToday.isEmpty || worship.charityDone {
            count += 1
        }
        let hasTodayJournal = journalNotes.contains { Calendar.current.isDateInToday($0.createdAt) || Calendar.current.isDateInToday($0.updatedAt) }
        if existingDailyMoodValence(for: now) != nil || hasTodayJournal {
            count += 1
        }
        if count == 0 && activeHabitDateKeys.contains(today) {
            return 1
        }
        return count
    }

    /// O(1) instant check (zero historical dictionary or array scan during 120fps SwiftUI body passes!).
    var isTodayHabitStreakActive: Bool {
        let now = Date()
        let today = Self.todayKey()
        if activeHabitDateKeys.contains(today) || !readPagesToday.isEmpty {
            return true
        }
        if let worship = dailyWorshipByDate[today], worship.hasAnyActivity {
            return true
        }
        if isDateFasted(now) || existingDailyMoodValence(for: now) != nil {
            return true
        }
        if adhkarCountsToday.values.contains(where: { $0 > 0 }) || !quranicDuaCompletedToday.isEmpty {
            return true
        }
        return UserDefaults.standard.string(forKey: Keys.lastStreakDate) == today
    }

    func recordHabitActivity(for date: Date = Date()) {
        let key = Self.dateKey(for: date)
        if !activeHabitDateKeys.contains(key) {
            activeHabitDateKeys.insert(key)
        }
        UserDefaults.standard.set(key, forKey: Keys.lastStreakDate)
        recalculateUnifiedHabitStreak()
    }

    func recalculateUnifiedHabitStreak() {
        let keys = allActiveHabitDateKeys
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let todayStr = Self.dateKey(for: todayStart)
        let yesterdayStart = cal.date(byAdding: .day, value: -1, to: todayStart) ?? todayStart
        let yesterdayStr = Self.dateKey(for: yesterdayStart)

        var anchorDate: Date? = nil
        if keys.contains(todayStr) {
            anchorDate = todayStart
        } else if keys.contains(yesterdayStr) {
            anchorDate = yesterdayStart
        }

        var computed = 0
        if let start = anchorDate {
            for offset in 0..<3650 {
                guard let d = cal.date(byAdding: .day, value: -offset, to: start) else { break }
                if keys.contains(Self.dateKey(for: d)) {
                    computed += 1
                } else {
                    break
                }
            }
        }

        let ud = UserDefaults.standard
        let lastDate = ud.string(forKey: Keys.lastStreakDate)
        if (lastDate == todayStr || lastDate == yesterdayStr), streakDays > computed {
            computed = streakDays
        }

        if streakDays != computed {
            streakDays = computed
        } else if QuranWidgetSharedBridge.readSnapshot()?.streakDays != computed {
            writeWidgetSharedStateImmediately()
            WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranLunarStreakWidget")
            WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranReadingWidget")
        }
    }

    private func updateStreak(today: String) {
        if !activeHabitDateKeys.contains(today) {
            activeHabitDateKeys.insert(today)
        }
        UserDefaults.standard.set(today, forKey: Keys.lastStreakDate)
        recalculateUnifiedHabitStreak()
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
                QuranCloudSyncService.shared.recordDeletion(id: "bm:\(id)")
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
                QuranCloudSyncService.shared.recordDeletion(id: "bm:\(id)")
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
                QuranCloudSyncService.shared.recordDeletion(id: "bm:\(id)")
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
        QuranCloudSyncService.shared.recordDeletion(id: "bm:\(id)")
        bookmarks.removeAll { $0.id == id }
        QuranHaptics.light()
    }

    func togglePinBookmark(id: String) {
        guard let idx = bookmarks.firstIndex(where: { $0.id == id }) else { return }
        bookmarks[idx].isPinned.toggle()
        bookmarks[idx].updatedAt = Date()
        QuranHaptics.selection()
    }

    // MARK: - Freeform Character/Phrase Text Highlights & Notes

    func highlights(surah: Int, ayah: Int, layer: HighlightTextLayer) -> [QuranTextHighlight] {
        textHighlights.filter {
            $0.surahNumber == surah &&
            $0.layer == layer &&
            $0.ayahNumber <= ayah &&
            ayah <= $0.endAyahNumber
        }
    }

    func highlightsInSurah(_ surah: Int, layer: HighlightTextLayer) -> [QuranTextHighlight] {
        textHighlights.filter { $0.surahNumber == surah && $0.layer == layer }
    }

    func allHighlightsForAyah(surah: Int, ayah: Int) -> [QuranTextHighlight] {
        textHighlights
            .filter { $0.surahNumber == surah && $0.ayahNumber <= ayah && ayah <= $0.endAyahNumber }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    @discardableResult
    func upsertTextHighlight(_ draft: QuranTextHighlight, showFeedback: Bool = true) -> QuranTextHighlight {
        let now = Date()
        var clean = draft
        clean.note = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        clean.updatedAt = now

        if let idx = textHighlights.firstIndex(where: { $0.id == clean.id }) {
            clean.createdAt = textHighlights[idx].createdAt
            clean.isPinned = textHighlights[idx].isPinned
            textHighlights[idx] = clean
        } else if let dupIdx = textHighlights.firstIndex(where: {
            $0.surahNumber == clean.surahNumber &&
            $0.ayahNumber == clean.ayahNumber &&
            $0.endAyahNumber == clean.endAyahNumber &&
            $0.layer == clean.layer &&
            $0.startUTF16Offset == clean.startUTF16Offset &&
            $0.endUTF16Offset == clean.endUTF16Offset
        }) {
            clean.id = textHighlights[dupIdx].id
            clean.createdAt = textHighlights[dupIdx].createdAt
            clean.isPinned = textHighlights[dupIdx].isPinned
            textHighlights[dupIdx] = clean
        } else {
            clean.createdAt = now
            textHighlights.insert(clean, at: 0)
        }

        QuranHaptics.success()
        if showFeedback {
            showSavedFeedback(
                L.m(language, en: "Saved to Highlights", id: "Tersimpan di Sorotan", nl: "Opgeslagen in markeringen", fr: "Enregistré dans les surlignages", de: "In Markierungen gespeichert", zh: "已保存至高亮", ja: "ハイライトに保存しました")
            )
        }
        return clean
    }

    func updateTextHighlight(id: UUID, color: VerseHighlightColor, note: String) {
        guard let idx = textHighlights.firstIndex(where: { $0.id == id }) else { return }
        textHighlights[idx].color = color
        textHighlights[idx].note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        textHighlights[idx].updatedAt = Date()
        QuranHaptics.success()
        showSavedFeedback(
            L.m(language, en: "Highlight updated", id: "Sorotan diperbarui", nl: "Markering bijgewerkt", fr: "Surlignage mis à jour", de: "Markierung aktualisiert", zh: "已更新高亮", ja: "ハイライトを更新しました")
        )
    }

    func removeTextHighlight(id: UUID) {
        QuranCloudSyncService.shared.recordDeletion(id: "hl:\(id.uuidString)")
        textHighlights.removeAll { $0.id == id }
        QuranHaptics.light()
        showToast(
            L.m(language, en: "Highlight removed", id: "Sorotan dihapus", nl: "Markering verwijderd", fr: "Surlignage supprimé", de: "Markierung entfernt", zh: "已移除高亮", ja: "ハイライトを削除しました")
        )
    }

    func togglePinTextHighlight(id: UUID) {
        guard let idx = textHighlights.firstIndex(where: { $0.id == id }) else { return }
        textHighlights[idx].isPinned.toggle()
        textHighlights[idx].updatedAt = Date()
        QuranHaptics.selection()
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
        recordHabitActivity(for: updated.createdAt)
        if Calendar.current.isDateInToday(updated.updatedAt) {
            recordHabitActivity(for: updated.updatedAt)
        }
        if !silent {
            QuranHaptics.success()
            showSavedFeedback(L.noteSavedAnim(language))
        }
    }

    static let journalTrashRetentionSeconds: TimeInterval = 30.0 * 86_400.0

    /// Moves a Journal note into the 30-day Recently Deleted Trash (preserving attached photos & voice notes until permanent purge).
    func deleteJournalNote(id: UUID) {
        QuranCloudSyncService.shared.recordDeletion(id: "note:\(id.uuidString)")
        if let existing = journalNotes.first(where: { $0.id == id }) {
            var trashed = existing
            trashed.isPinned = false
            trashed.deletedAt = Date()
            trashedJournalNotes.removeAll { $0.id == id }
            trashedJournalNotes.insert(trashed, at: 0)
        }
        journalNotes.removeAll { $0.id == id }
        QuranHaptics.light()
        showSavedFeedback(
            L.m(
                language,
                en: "Moved to Trash",
                id: "Dipindahkan ke Sampah",
                nl: "Verplaatst naar prullenmand",
                fr: "Déplacé dans la corbeille",
                de: "In den Papierkorb bewegt",
                zh: "已移至最近删除",
                ja: "ゴミ箱に移動しました"
            )
        )
    }

    func restoreTrashedJournalNote(id: UUID) {
        guard let idx = trashedJournalNotes.firstIndex(where: { $0.id == id }) else { return }
        var restored = trashedJournalNotes.remove(at: idx)
        restored.deletedAt = nil
        restored.updatedAt = Date()
        QuranCloudSyncService.shared.clearDeletion(id: "note:\(id.uuidString)")
        journalNotes.removeAll { $0.id == id }
        journalNotes.insert(restored, at: 0)
        journalNotes.sort {
            if $0.isPinned != $1.isPinned { return $0.isPinned && !$1.isPinned }
            return $0.createdAt > $1.createdAt
        }
        QuranHaptics.success()
        showSavedFeedback(
            L.m(
                language,
                en: "Note restored",
                id: "Catatan dipulihkan",
                nl: "Notitie hersteld",
                fr: "Note restaurée",
                de: "Notiz wiederhergestellt",
                zh: "札记已恢复",
                ja: "ノートを復元しました"
            )
        )
    }

    func permanentlyDeleteTrashedJournalNote(id: UUID) {
        QuranCloudSyncService.shared.recordDeletion(id: "note:\(id.uuidString)")
        if let target = trashedJournalNotes.first(where: { $0.id == id }) {
            for fileName in target.photoFileNames {
                JournalPhotoStorage.delete(named: fileName)
            }
            for voiceFile in target.voiceNoteFileNames {
                JournalVoiceNoteStorage.delete(named: voiceFile)
            }
        }
        trashedJournalNotes.removeAll { $0.id == id }
        QuranHaptics.light()
    }

    func emptyJournalTrash() {
        for note in trashedJournalNotes {
            QuranCloudSyncService.shared.recordDeletion(id: "note:\(note.id.uuidString)")
            for fileName in note.photoFileNames {
                JournalPhotoStorage.delete(named: fileName)
            }
            for voiceFile in note.voiceNoteFileNames {
                JournalVoiceNoteStorage.delete(named: voiceFile)
            }
        }
        trashedJournalNotes.removeAll()
        QuranHaptics.light()
    }

    func purgeExpiredTrashedJournalNotes(now: Date = Date()) {
        guard !trashedJournalNotes.isEmpty else { return }
        var kept: [QuranJournalNote] = []
        kept.reserveCapacity(trashedJournalNotes.count)
        var didPurgeAny = false

        for note in trashedJournalNotes {
            let deletedDate = note.deletedAt ?? note.updatedAt
            if now.timeIntervalSince(deletedDate) >= Self.journalTrashRetentionSeconds {
                didPurgeAny = true
                QuranCloudSyncService.shared.recordDeletion(id: "note:\(note.id.uuidString)")
                for fileName in note.photoFileNames {
                    JournalPhotoStorage.delete(named: fileName)
                }
                for voiceFile in note.voiceNoteFileNames {
                    JournalVoiceNoteStorage.delete(named: voiceFile)
                }
            } else {
                kept.append(note)
            }
        }

        if didPurgeAny {
            trashedJournalNotes = kept
        }
    }

    func togglePinJournalNote(id: UUID) {
        guard let idx = journalNotes.firstIndex(where: { $0.id == id }) else { return }
        journalNotes[idx].isPinned.toggle()
        journalNotes[idx].updatedAt = Date()
        QuranHaptics.selection()
    }

    func setLockJournalNote(id: UUID, locked: Bool) {
        guard let idx = journalNotes.firstIndex(where: { $0.id == id }) else { return }
        journalNotes[idx].isLocked = locked
        if locked {
            journalNotes[idx].isPinned = false
        }
        journalNotes[idx].updatedAt = Date()
        QuranHaptics.selection()
    }

    func unlockAllLockedJournalNotes() {
        var changed = false
        for i in journalNotes.indices where journalNotes[i].isLocked {
            journalNotes[i].isLocked = false
            changed = true
        }
        if changed {
            QuranHaptics.light()
        }
    }

    func startNoteWithQuote(surah: Surah, ayah: Ayah, tafsirExcerpt: String? = nil) {
        pendingQuoteDraft = QuotedVerse(surah: surah, ayah: ayah)
        pendingTafsirExcerpt = tafsirExcerpt
        if selectedTab != .bookmarks {
            crossTabReturnTab = selectedTab
        }
        isEditingJournalNote = true
        selectedTab = .bookmarks
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            self.showNewNoteEditor = true
        }
    }

    func setHighlightRange(surah: Int, range: ClosedRange<Int>, color: VerseHighlightColor) {
        let now = Date()
        for ayah in range {
            let id = "\(surah):\(ayah)"
            if let idx = bookmarks.firstIndex(where: { $0.id == id }) {
                bookmarks[idx].highlight = color
                bookmarks[idx].updatedAt = now
                if !bookmarks[idx].hasAnyContent {
                    bookmarks.remove(at: idx)
                }
            } else if color != .none {
                bookmarks.insert(
                    QuranBookmark(surahNumber: surah, ayahNumber: ayah, highlight: color, isBookmarked: false),
                    at: 0
                )
            }
        }
        QuranHaptics.selection()
        if range.lowerBound == range.upperBound {
            showToast(L.toastHighlighted(language, color))
        } else {
            let span = "\(surah):\(range.lowerBound)–\(range.upperBound)"
            if color == .none {
                showToast(
                    L.m(language, en: "Removed highlight on \(span)", id: "Sorotan \(span) dihapus", nl: "Markering \(span) verwijderd", fr: "Surlignage \(span) supprimé", de: "Markierung \(span) entfernt", zh: "已移除 \(span) 高亮", ja: "\(span) のハイライトを削除しました")
                )
            } else {
                showToast("\(L.toastHighlighted(language, color)) · \(span)")
            }
        }
    }

    func startNoteWithQuoteRange(surah: Surah, startAyah: Int, endAyah: Int) {
        pendingQuoteDraft = QuotedVerse(surah: surah, startAyah: startAyah, endAyah: endAyah)
        pendingTafsirExcerpt = nil
        if selectedTab != .bookmarks {
            crossTabReturnTab = selectedTab
        }
        isEditingJournalNote = true
        selectedTab = .bookmarks
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            self.showNewNoteEditor = true
        }
    }

    func syncPrayerNotifications() {
        let enabled = prayerNotificationsEnabled
        let includePrayers = notifyPrayerTimes
        let includeDaily = notifyDailyReadingAndAdhkar
        let includeFasting = notifyFastingAndJumuah
        let preset = prayerCityPresetID
        let sound = prayerAlertSound
        let remSound = resolvedReminderAlertSound
        let lang = language
        let method = hijriMethod
        let offset = hijriDayOffset
        Task {
            await QuranPrayerNotifier.shared.syncSchedule(
                enabled: enabled,
                presetID: preset,
                sound: sound,
                reminderSound: remSound,
                language: lang,
                includePrayers: includePrayers,
                includeDailyReadingAndAdhkar: includeDaily,
                includeFastingAndJumuah: includeFasting,
                hijriMethod: method,
                hijriDayOffset: offset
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

    private static let persistenceQueue = DispatchQueue(
        label: "com.ivanaffriandi.alquran.store.persistence",
        qos: .utility
    )
    private var persistenceDebounceTasks: [String: Task<Void, Never>] = [:]
    private var pendingPersistenceFlushes: [String: () -> Void] = [:]

    func flushPendingPersistence() {
        for task in persistenceDebounceTasks.values {
            task.cancel()
        }
        persistenceDebounceTasks.removeAll()
        let flushes = Array(pendingPersistenceFlushes.values)
        pendingPersistenceFlushes.removeAll()
        Self.persistenceQueue.sync {
            for flush in flushes {
                flush()
            }
        }
    }

    private func persistCodable<T: Encodable>(_ value: T?, key: String) {
        QuranCloudSyncService.shared.scheduleDebouncedPush()
        persistenceDebounceTasks[key]?.cancel()
        guard let value else {
            pendingPersistenceFlushes.removeValue(forKey: key)
            persistenceDebounceTasks.removeValue(forKey: key)
            Self.persistenceQueue.async {
                UserDefaults.standard.removeObject(forKey: key)
            }
            return
        }
        pendingPersistenceFlushes[key] = {
            if let encoded = try? JSONEncoder().encode(value) {
                UserDefaults.standard.set(encoded, forKey: key)
            }
        }
        persistenceDebounceTasks[key] = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard !Task.isCancelled, let self else { return }
            self.persistenceDebounceTasks.removeValue(forKey: key)
            if let flush = self.pendingPersistenceFlushes.removeValue(forKey: key) {
                Self.persistenceQueue.async {
                    flush()
                }
            }
        }
    }

    private static func loadCodable<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private static var shortMonthDayFormatters: [String: DateFormatter] = [:]

    private static func shortMonthDayString(from date: Date, language: AppLanguage) -> String {
        let locID = language.localeIdentifier
        if let cached = shortMonthDayFormatters[locID] {
            return cached.string(from: date)
        }
        let f = DateFormatter()
        f.locale = Locale(identifier: locID)
        f.dateFormat = "d MMM"
        shortMonthDayFormatters[locID] = f
        return f.string(from: date)
    }

    private static let sharedISODateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    private static var cachedTodayStamp: (timestamp: TimeInterval, key: String) = (0, "")

    private static func todayKey() -> String {
        let now = Date().timeIntervalSinceReferenceDate
        if abs(now - cachedTodayStamp.timestamp) < 15.0, !cachedTodayStamp.key.isEmpty {
            return cachedTodayStamp.key
        }
        let computed = sharedISODateFormatter.string(from: Date())
        cachedTodayStamp = (now, computed)
        return computed
    }

    private static func yesterdayKey() -> String {
        let y = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        return sharedISODateFormatter.string(from: y)
    }
}
