import WidgetKit
import SwiftUI
import AppIntents
import ActivityKit

// Minimal shared enum for standalone WidgetKit module compilation alongside QuranPrayerTimes.swift
enum AppLanguage: String, Sendable {
    case english = "en"
    case indonesian = "id"
    case dutch = "nl"
    case french = "fr"
    case german = "de"
    case chinese = "zh"
    case japanese = "ja"

    var localeIdentifier: String {
        switch self {
        case .english: return "en_US"
        case .indonesian: return "id_ID"
        case .dutch: return "nl_NL"
        case .french: return "fr_FR"
        case .german: return "de_DE"
        case .chinese: return "zh_CN"
        case .japanese: return "ja_JP"
        }
    }

    static var systemPreferred: AppLanguage {
        guard let primary = Locale.preferredLanguages.first?.lowercased(), !primary.isEmpty else {
            return .english
        }
        let prefix = primary.split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init) ?? primary
        switch prefix {
        case "en": return .english
        case "id", "in": return .indonesian
        case "nl": return .dutch
        case "fr": return .french
        case "de": return .german
        case "zh": return .chinese
        case "ja": return .japanese
        default: return .english
        }
    }
}

// MARK: - Shared Widget Storage Helper (Writes to App Group & Standard Defaults for Sideload Safety)

private enum WidgetStoreBridge {
    static let suiteName = "group.com.ivanaffriandi.alquran"

    static var readDefaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    static var allDefaults: [UserDefaults] {
        if let group = UserDefaults(suiteName: suiteName) {
            return [group, .standard]
        }
        return [.standard]
    }

    static func todayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    static func setValue(_ value: Any?, forKey key: String) {
        for ud in allDefaults {
            ud.set(value, forKey: key)
        }
    }
}

// MARK: - Interactive Widget App Intents (iOS 17 / 18 / 26 Live Home Screen Actions)

struct IncrementWidgetTasbihIntent: AppIntent {
    static var title: LocalizedStringResource = "Count Tasbih"
    static var description = IntentDescription("Increment your Tasbih counter directly from the Home Screen.")

    func perform() async throws -> some IntentResult {
        let ud = WidgetStoreBridge.readDefaults
        let current = max(0, ud.integer(forKey: "widget.tasbihCount"))
        let cycle = max(33, ud.integer(forKey: "widget.tasbihCycle") == 0 ? 33 : ud.integer(forKey: "widget.tasbihCycle"))
        let next = (current + 1) % (cycle * 3)
        WidgetStoreBridge.setValue(next, forKey: "widget.tasbihCount")
        WidgetStoreBridge.setValue(true, forKey: "widget.tasbihDirty")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranTasbihWidget")
        return .result()
    }
}

struct ResetWidgetTasbihIntent: AppIntent {
    static var title: LocalizedStringResource = "Reset Tasbih"
    static var description = IntentDescription("Reset your Home Screen Tasbih counter to zero.")

    func perform() async throws -> some IntentResult {
        WidgetStoreBridge.setValue(0, forKey: "widget.tasbihCount")
        WidgetStoreBridge.setValue(true, forKey: "widget.tasbihDirty")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranTasbihWidget")
        return .result()
    }
}

struct CycleWidgetTasbihPhraseIntent: AppIntent {
    static var title: LocalizedStringResource = "Switch Dhikr Phrase"
    static var description = IntentDescription("Cycle between SubhanAllah, Alhamdulillah, Allahu Akbar, and Astaghfirullah.")

    func perform() async throws -> some IntentResult {
        let ud = WidgetStoreBridge.readDefaults
        let next = (max(0, ud.integer(forKey: "widget.tasbihPhraseIdx")) + 1) % 4
        WidgetStoreBridge.setValue(next, forKey: "widget.tasbihPhraseIdx")
        WidgetStoreBridge.setValue(true, forKey: "widget.tasbihPhraseDirty")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranTasbihWidget")
        return .result()
    }
}

struct CountWidgetAdhkarIntent: AppIntent {
    static var title: LocalizedStringResource = "Count Adhkar"
    static var description = IntentDescription("Tap to count Morning & Evening Adhkar directly on your Home Screen.")

    func perform() async throws -> some IntentResult {
        let ud = WidgetStoreBridge.readDefaults
        let today = WidgetStoreBridge.todayKey()
        var idx = (ud.string(forKey: "widget.adhkarDate") == today) ? max(0, ud.integer(forKey: "widget.adhkarIdx")) : 0
        var count = (ud.string(forKey: "widget.adhkarDate") == today) ? max(0, ud.integer(forKey: "widget.adhkarCount")) : 0
        let target = 3
        count += 1
        if count >= target {
            count = 0
            idx = (idx + 1) % 4
        }
        WidgetStoreBridge.setValue(today, forKey: "widget.adhkarDate")
        WidgetStoreBridge.setValue(idx, forKey: "widget.adhkarIdx")
        WidgetStoreBridge.setValue(count, forKey: "widget.adhkarCount")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranAdhkarWidget")
        return .result()
    }
}

struct CycleWidgetDailyVerseIntent: AppIntent {
    static var title: LocalizedStringResource = "Next Verse"
    static var description = IntentDescription("Show another curated Qur'anic verse in the widget.")

    func perform() async throws -> some IntentResult {
        let ud = WidgetStoreBridge.readDefaults
        let current = ud.integer(forKey: "widget.verseOffset")
        WidgetStoreBridge.setValue((current + 1) % AlQuranWidgetData.verses.count, forKey: "widget.verseOffset")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranDailyVerseWidget")
        return .result()
    }
}

struct ToggleWidgetPrayerIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Prayer"
    static var description = IntentDescription("Check off a daily obligatory prayer directly on your Home Screen.")

    @Parameter(title: "Prayer ID", default: "fajr")
    var prayerID: String

    init() {}

    init(prayerID: String) {
        self.prayerID = prayerID
    }

    func perform() async throws -> some IntentResult {
        let ud = WidgetStoreBridge.readDefaults
        let today = WidgetStoreBridge.todayKey()
        var set: Set<String>
        if ud.string(forKey: "widget.completedPrayersDate") == today,
           let saved = ud.array(forKey: "widget.completedPrayers") as? [String] {
            set = Set(saved)
        } else {
            set = []
        }

        if set.contains(prayerID) {
            set.remove(prayerID)
        } else {
            set.insert(prayerID)
        }
        WidgetStoreBridge.setValue(Array(set), forKey: "widget.completedPrayers")
        WidgetStoreBridge.setValue(today, forKey: "widget.completedPrayersDate")
        WidgetStoreBridge.setValue(true, forKey: "widget.prayersDirty")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranPrayerWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranWorshipTrackerWidget")

        // Instant in-place Lock Screen & Dynamic Island Live Activity state refresh!
        for activity in Activity<QuranPrayerActivityAttributes>.activities {
            var nextState = activity.content.state
            nextState.obligatorySlots = nextState.obligatorySlots.map { slot in
                var updated = slot
                updated.isCompleted = set.contains(slot.id)
                return updated
            }
            nextState.completedObligatoryCount = nextState.obligatorySlots.filter(\.isCompleted).count
            await activity.update(ActivityContent(state: nextState, staleDate: activity.content.staleDate))
        }
        return .result()
    }
}

struct ToggleWidgetFastingIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Fasting"
    static var description = IntentDescription("Log or unlog today's fasting directly on your Home Screen.")

    func perform() async throws -> some IntentResult {
        let ud = WidgetStoreBridge.readDefaults
        let today = WidgetStoreBridge.todayKey()
        let current = (ud.string(forKey: "widget.completedPrayersDate") == today) ? ud.bool(forKey: "widget.fastedToday") : false
        let nextFasted = !current
        WidgetStoreBridge.setValue(nextFasted, forKey: "widget.fastedToday")
        WidgetStoreBridge.setValue(today, forKey: "widget.completedPrayersDate")
        WidgetStoreBridge.setValue(true, forKey: "widget.fastingDirty")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranWorshipTrackerWidget")

        for activity in Activity<QuranPrayerActivityAttributes>.activities {
            var nextState = activity.content.state
            nextState.fastedToday = nextFasted
            await activity.update(ActivityContent(state: nextState, staleDate: activity.content.staleDate))
        }
        return .result()
    }
}

struct LogWidgetPageReadIntent: AppIntent {
    static var title: LocalizedStringResource = "Log Page Read"
    static var description = IntentDescription("Log one additional Mushaf page toward your daily Khatam goal.")

    func perform() async throws -> some IntentResult {
        let ud = WidgetStoreBridge.readDefaults
        let todayCount = max(0, ud.integer(forKey: "widget.readPagesTodayCount"))
        let allCount = min(604, max(0, ud.integer(forKey: "widget.readPagesAllCount")) + 1)
        let pending = max(0, ud.integer(forKey: "widget.pendingExtraPages")) + 1
        let lastPage = min(604, max(1, ud.integer(forKey: "widget.lastPage") == 0 ? 1 : ud.integer(forKey: "widget.lastPage")) + 1)
        let nextToday = todayCount + 1

        WidgetStoreBridge.setValue(nextToday, forKey: "widget.readPagesTodayCount")
        WidgetStoreBridge.setValue(allCount, forKey: "widget.readPagesAllCount")
        WidgetStoreBridge.setValue(lastPage, forKey: "widget.lastPage")
        WidgetStoreBridge.setValue(pending, forKey: "widget.pendingExtraPages")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranReadingWidget")

        for activity in Activity<QuranPrayerActivityAttributes>.activities {
            var nextState = activity.content.state
            nextState.readPagesTodayCount = nextToday
            await activity.update(ActivityContent(state: nextState, staleDate: activity.content.staleDate))
        }
        return .result()
    }
}

// MARK: - Shared Widget Data Reader & Curated Verbatim Verses

private struct WidgetCuratedVerse {
    let surahNumber: Int
    let ayahNumber: Int
    let referenceEN: String
    let referenceID: String
    let arabic: String
    let english: String
    let indonesian: String
}

private enum AlQuranWidgetData {
    static let verses: [WidgetCuratedVerse] = [
        WidgetCuratedVerse(
            surahNumber: 2, ayahNumber: 152,
            referenceEN: "Al-Baqarah · 2:152",
            referenceID: "Al-Baqarah · 2:152",
            arabic: "فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ",
            english: "So remember Me; I will remember you. And be grateful to Me and do not deny Me.",
            indonesian: "Maka ingatlah kepada-Ku, Aku pun akan ingat kepadamu. Bersyukurlah kepada-Ku, dan janganlah kamu ingkar kepada-Ku."
        ),
        WidgetCuratedVerse(
            surahNumber: 2, ayahNumber: 186,
            referenceEN: "Al-Baqarah · 2:186",
            referenceID: "Al-Baqarah · 2:186",
            arabic: "وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ ۖ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ",
            english: "And when My servants ask you concerning Me, indeed I am near. I respond to the invocation of the supplicant when he calls upon Me.",
            indonesian: "Dan apabila hamba-hamba-Ku bertanya kepadamu tentang Aku, maka sesungguhnya Aku dekat. Aku kabulkan permohonan orang yang berdoa apabila dia berdoa kepada-Ku."
        ),
        WidgetCuratedVerse(
            surahNumber: 2, ayahNumber: 286,
            referenceEN: "Al-Baqarah · 2:286",
            referenceID: "Al-Baqarah · 2:286",
            arabic: "لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا",
            english: "Allah does not charge a soul except within its capacity.",
            indonesian: "Allah tidak membebani seseorang melainkan sesuai dengan kesanggupannya."
        ),
        WidgetCuratedVerse(
            surahNumber: 3, ayahNumber: 8,
            referenceEN: "Ali 'Imran · 3:8",
            referenceID: "Ali 'Imran · 3:8",
            arabic: "رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا وَهَبْ لَنَا مِنْ لَدُنْكَ رَحْمَةً",
            english: "Our Lord, let not our hearts deviate after You have guided us and grant us from Yourself mercy.",
            indonesian: "Ya Tuhan kami, janganlah Engkau condongkan hati kami kepada kesesatan setelah Engkau berikan petunjuk kepada kami, dan karuniakanlah kepada kami rahmat dari sisi-Mu."
        ),
        WidgetCuratedVerse(
            surahNumber: 13, ayahNumber: 28,
            referenceEN: "Ar-Ra'd · 13:28",
            referenceID: "Ar-Ra'd · 13:28",
            arabic: "أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ",
            english: "Unquestionably, by the remembrance of Allah hearts are assured.",
            indonesian: "Ingatlah, hanya dengan mengingat Allah hati menjadi tenteram."
        ),
        WidgetCuratedVerse(
            surahNumber: 14, ayahNumber: 7,
            referenceEN: "Ibrahim · 14:7",
            referenceID: "Ibrahim · 14:7",
            arabic: "لَئِنْ شَكَرْتُمْ لَأَزِيدَنَّكُمْ",
            english: "If you are grateful, I will surely increase you in favor.",
            indonesian: "Sesungguhnya jika kamu bersyukur, niscaya Aku akan menambah nikmat kepadamu."
        ),
        WidgetCuratedVerse(
            surahNumber: 18, ayahNumber: 10,
            referenceEN: "Al-Kahf · 18:10",
            referenceID: "Al-Kahfi · 18:10",
            arabic: "رَبَّنَا آتِنَا مِنْ لَدُنْكَ رَحْمَةً وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًا",
            english: "Our Lord, grant us from Yourself mercy and prepare for us from our affair right guidance.",
            indonesian: "Ya Tuhan kami, berikanlah rahmat kepada kami dari sisi-Mu dan sempurnakanlah petunjuk yang lurus bagi kami dalam urusan kami."
        ),
        WidgetCuratedVerse(
            surahNumber: 20, ayahNumber: 25,
            referenceEN: "Ta-Ha · 20:25-26",
            referenceID: "Thaha · 20:25-26",
            arabic: "رَبِّ اشْرَحْ لِي صَدْرِي ۝ وَيَسِّرْ لِي أَمْرِي",
            english: "My Lord, expand for me my breast and ease for me my task.",
            indonesian: "Ya Tuhanku, lapangkanlah dadaku, dan mudahkanlah untukku urusanku."
        ),
        WidgetCuratedVerse(
            surahNumber: 65, ayahNumber: 3,
            referenceEN: "At-Talaq · 65:3",
            referenceID: "Ath-Thalaq · 65:3",
            arabic: "وَمَنْ يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ",
            english: "And whoever relies upon Allah, then He is sufficient for him.",
            indonesian: "Dan barangsiapa bertawakal kepada Allah, niscaya Allah akan mencukupkan keperluannya."
        ),
        WidgetCuratedVerse(
            surahNumber: 94, ayahNumber: 5,
            referenceEN: "Ash-Sharh · 94:5-6",
            referenceID: "Asy-Syarh · 94:5-6",
            arabic: "فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا",
            english: "For indeed, with hardship will be ease. Indeed, with hardship will be ease.",
            indonesian: "Maka sesungguhnya beserta kesulitan ada kemudahan. Sesungguhnya beserta kesulitan itu ada kemudahan."
        )
    ]

    static func currentLanguage() -> AppLanguage {
        let ud = WidgetStoreBridge.readDefaults
        if let raw = ud.string(forKey: "widget.language"), let parsed = AppLanguage(rawValue: raw) {
            return parsed
        }
        return AppLanguage.systemPreferred
    }

    static func hijriInfo(for date: Date, lang: AppLanguage) -> (text: String, monthName: String, day: Int, year: Int) {
        let ud = WidgetStoreBridge.readDefaults
        let offset = ud.integer(forKey: "widget.hijriDayOffset")
        let methodRaw = ud.string(forKey: "widget.hijriMethod") ?? "kemenagMabims"
        let calID: Calendar.Identifier = {
            switch methodRaw {
            case "hisabMuhammadiyah": return .islamicCivil
            case "rukyatLocal": return .islamic
            default: return .islamicUmmAlQura
            }
        }()
        let cal = Calendar(identifier: calID)
        let probe = cal.dateComponents([.month], from: date).month ?? 1
        let applyOffset = (probe == 8 || probe == 9 || probe == 10) ? offset : 0
        let shifted = Calendar.current.date(byAdding: .day, value: applyOffset, to: date) ?? date
        let comps = cal.dateComponents([.day, .month, .year], from: shifted)

        let f = DateFormatter()
        f.calendar = cal
        f.locale = Locale(identifier: lang.localeIdentifier)
        f.dateFormat = "d MMM yyyy 'AH'"
        let full = f.string(from: shifted)

        let fm = DateFormatter()
        fm.calendar = cal
        fm.locale = Locale(identifier: lang.localeIdentifier)
        fm.dateFormat = "MMMM"
        let mName = fm.string(from: shifted)

        return (full, mName, comps.day ?? 1, comps.year ?? 1448)
    }

    static func dailyVerse(for date: Date) -> WidgetCuratedVerse {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        let userOffset = WidgetStoreBridge.readDefaults.integer(forKey: "widget.verseOffset")
        let idx = abs(day - 1 + userOffset) % verses.count
        return verses[idx]
    }

    static func completedPrayersToday() -> Set<String> {
        let ud = WidgetStoreBridge.readDefaults
        let today = WidgetStoreBridge.todayKey()
        guard ud.string(forKey: "widget.completedPrayersDate") == today,
              let list = ud.array(forKey: "widget.completedPrayers") as? [String] else {
            return []
        }
        return Set(list)
    }

    static func fastedToday() -> Bool {
        let ud = WidgetStoreBridge.readDefaults
        let today = WidgetStoreBridge.todayKey()
        guard ud.string(forKey: "widget.completedPrayersDate") == today else { return false }
        return ud.bool(forKey: "widget.fastedToday")
    }
}

// MARK: - Editorial App-Theme & Light/Dark Adaptive Widget & Live Activity Surface Tokens

private struct WidgetSurfacePalette {
    let isDark: Bool
    var themeRaw: String = WidgetStoreBridge.readDefaults.string(forKey: "widget.themeRaw") ?? "ivory"

    static func resolveIsDark(systemScheme: ColorScheme, appearanceRaw: String?) -> Bool {
        let raw = appearanceRaw ?? WidgetStoreBridge.readDefaults.string(forKey: "widget.appearanceRaw") ?? "system"
        switch raw {
        case "dark": return true
        case "light": return false
        default: return systemScheme == .dark
        }
    }

    private var canvasPair: (top: Color, bottom: Color) {
        if isDark {
            switch themeRaw {
            case "madinah", "jumuah":
                return (Color(red: 0.062, green: 0.098, blue: 0.084), Color(red: 0.040, green: 0.064, blue: 0.056))
            case "linen":
                return (Color(red: 0.112, green: 0.088, blue: 0.076), Color(red: 0.074, green: 0.058, blue: 0.050))
            case "ink":
                return (Color(red: 0.078, green: 0.078, blue: 0.082), Color(red: 0.045, green: 0.045, blue: 0.048))
            case "sage":
                return (Color(red: 0.065, green: 0.098, blue: 0.088), Color(red: 0.044, green: 0.066, blue: 0.060))
            case "mist":
                return (Color(red: 0.068, green: 0.096, blue: 0.132), Color(red: 0.045, green: 0.064, blue: 0.092))
            case "dusk":
                return (Color(red: 0.096, green: 0.080, blue: 0.138), Color(red: 0.062, green: 0.052, blue: 0.094))
            case "dune", "ramadan":
                return (Color(red: 0.110, green: 0.088, blue: 0.064), Color(red: 0.068, green: 0.054, blue: 0.042))
            case "eid":
                return (Color(red: 0.066, green: 0.102, blue: 0.090), Color(red: 0.044, green: 0.068, blue: 0.060))
            default:
                return (Color(red: 0.085, green: 0.098, blue: 0.130), Color(red: 0.055, green: 0.062, blue: 0.082))
            }
        } else {
            switch themeRaw {
            case "madinah", "jumuah":
                return (Color(red: 0.972, green: 0.980, blue: 0.964), Color(red: 0.928, green: 0.946, blue: 0.916))
            case "linen":
                return (Color(red: 0.988, green: 0.972, blue: 0.952), Color(red: 0.950, green: 0.924, blue: 0.896))
            case "ink":
                return (Color(red: 0.982, green: 0.982, blue: 0.984), Color(red: 0.940, green: 0.940, blue: 0.945))
            case "sage":
                return (Color(red: 0.956, green: 0.976, blue: 0.962), Color(red: 0.912, green: 0.942, blue: 0.922))
            case "mist":
                return (Color(red: 0.956, green: 0.974, blue: 0.992), Color(red: 0.912, green: 0.940, blue: 0.972))
            case "dusk":
                return (Color(red: 0.972, green: 0.964, blue: 0.992), Color(red: 0.934, green: 0.922, blue: 0.968))
            case "dune", "ramadan":
                return (Color(red: 0.992, green: 0.976, blue: 0.944), Color(red: 0.956, green: 0.930, blue: 0.884))
            case "eid":
                return (Color(red: 0.980, green: 0.984, blue: 0.968), Color(red: 0.938, green: 0.948, blue: 0.924))
            default:
                return (Color(red: 0.992, green: 0.986, blue: 0.972), Color(red: 0.950, green: 0.942, blue: 0.920))
            }
        }
    }

    var background: LinearGradient {
        let pair = canvasPair
        return LinearGradient(colors: [pair.top, pair.bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var lockScreenTint: Color {
        canvasPair.top.opacity(isDark ? 0.90 : 0.92)
    }

    var elevatedFill: Color {
        isDark ? Color.white.opacity(0.085) : Color.black.opacity(0.048)
    }

    var primaryInk: Color {
        isDark
            ? Color(red: 0.96, green: 0.95, blue: 0.925)
            : Color(red: 0.10, green: 0.115, blue: 0.140)
    }

    var secondaryInk: Color {
        isDark
            ? Color(red: 0.67, green: 0.69, blue: 0.72)
            : Color(red: 0.40, green: 0.42, blue: 0.45)
    }

    var accent: Color {
        switch (themeRaw, isDark) {
        case ("madinah", false), ("jumuah", false), ("eid", false):
            return Color(red: 0.08, green: 0.46, blue: 0.36)
        case ("madinah", true), ("jumuah", true), ("eid", true):
            return Color(red: 0.34, green: 0.84, blue: 0.64)
        case ("linen", false):
            return Color(red: 0.66, green: 0.32, blue: 0.22)
        case ("linen", true):
            return Color(red: 0.92, green: 0.62, blue: 0.48)
        case ("ink", false):
            return Color(red: 0.16, green: 0.18, blue: 0.22)
        case ("ink", true):
            return Color(red: 0.88, green: 0.88, blue: 0.90)
        case ("sage", false):
            return Color(red: 0.14, green: 0.48, blue: 0.38)
        case ("sage", true):
            return Color(red: 0.44, green: 0.82, blue: 0.66)
        case ("mist", false):
            return Color(red: 0.12, green: 0.44, blue: 0.68)
        case ("mist", true):
            return Color(red: 0.46, green: 0.76, blue: 0.98)
        case ("dusk", false):
            return Color(red: 0.40, green: 0.28, blue: 0.66)
        case ("dusk", true):
            return Color(red: 0.72, green: 0.60, blue: 0.98)
        case ("dune", false), ("ramadan", false):
            return Color(red: 0.68, green: 0.44, blue: 0.12)
        case ("dune", true), ("ramadan", true):
            return Color(red: 0.96, green: 0.76, blue: 0.36)
        case (_, true):
            return Color(red: 0.48, green: 0.70, blue: 0.95)
        default:
            return Color(red: 0.13, green: 0.35, blue: 0.60)
        }
    }

    /// Vivid luminous accent tailored specifically for the pure-black OLED Dynamic Island hardware pill.
    var islandAccent: Color {
        WidgetSurfacePalette(isDark: true, themeRaw: themeRaw).accent
    }

    var gold: Color {
        isDark
            ? Color(red: 0.94, green: 0.78, blue: 0.44)
            : Color(red: 0.70, green: 0.50, blue: 0.14)
    }

    var islandGold: Color {
        Color(red: 0.94, green: 0.78, blue: 0.46)
    }

    var emerald: Color {
        isDark
            ? Color(red: 0.36, green: 0.84, blue: 0.62)
            : Color(red: 0.08, green: 0.50, blue: 0.36)
    }

    var hairline: Color {
        isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.085)
    }
}

// MARK: - 1. Prayer Schedule & Live Animated Countdown Widget (All Families)

private struct PrayerWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: PrayerSnapshot
    let hijriDate: String
    let completedPrayers: Set<String>
    let language: AppLanguage
}

private struct PrayerTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerWidgetEntry {
        makeEntry(for: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerWidgetEntry) -> Void) {
        completion(makeEntry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerWidgetEntry>) -> Void) {
        let now = Date()
        var entries: [PrayerWidgetEntry] = []
        for step in 0..<12 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 15, to: now) {
                entries.append(makeEntry(for: d))
            }
        }
        let nextReload = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        completion(Timeline(entries: entries, policy: .after(nextReload)))
    }

    private func makeEntry(for date: Date) -> PrayerWidgetEntry {
        let ud = WidgetStoreBridge.readDefaults
        let presetID = ud.string(forKey: "widget.prayerCityPresetID") ?? PrayerCityPreset.autoID
        let lang = AlQuranWidgetData.currentLanguage()
        let snap = QuranPrayerCalculator.snapshot(now: date, presetID: presetID)
        let hijri = AlQuranWidgetData.hijriInfo(for: date, lang: lang).text
        return PrayerWidgetEntry(
            date: date,
            snapshot: snap,
            hijriDate: hijri,
            completedPrayers: AlQuranWidgetData.completedPrayersToday(),
            language: lang
        )
    }
}

private struct PrayerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: PrayerWidgetEntry

    private func intervalForCurrentWindow(_ snap: PrayerSnapshot) -> ClosedRange<Date> {
        let end = snap.nextPrayer.time
        let fallbackStart = end.addingTimeInterval(-3600 * 3)
        let start = snap.todayEntries
            .filter { $0.time < end }
            .last?.time ?? fallbackStart
        let safeStart = start < end ? start : end.addingTimeInterval(-600)
        return safeStart...end
    }

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let snap = entry.snapshot
        let lang = entry.language
        let window = intervalForCurrentWindow(snap)
        let nextID = snap.nextPrayer.kind.rawValue
        let isMarkedDone = entry.completedPrayers.contains(nextID)

        switch family {
        case .accessoryInline:
            Label("\(snap.nextPrayer.kind.title(for: lang)) \(snap.formattedTime(snap.nextPrayer.time))", systemImage: snap.nextPrayer.kind.systemIcon)
                .widgetURL(URL(string: "alquran://prayer"))
                .containerBackground(.clear, for: .widget)

        case .accessoryCircular:
            Gauge(value: min(1.0, max(0.0, snap.progress))) {
                Image(systemName: snap.nextPrayer.kind.systemIcon)
                    .font(.system(size: 11, weight: .bold))
            } currentValueLabel: {
                Text(snap.formattedTime(snap.nextPrayer.time))
                    .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                    .minimumScaleFactor(0.7)
            }
            .gaugeStyle(.accessoryCircular)
            .widgetAccentable()
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(.clear, for: .widget)

        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Image(systemName: snap.nextPrayer.kind.systemIcon)
                        .font(.system(size: 11, weight: .semibold))
                    Text("\(snap.nextPrayer.kind.title(for: lang)) · \(snap.formattedTime(snap.nextPrayer.time))")
                        .font(.system(size: 13, weight: .bold).monospacedDigit())
                }
                .widgetAccentable()

                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .contentTransition(.numericText(countsDown: true))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(.clear, for: .widget)

        case .systemLarge:
            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Image(systemName: snap.nextPrayer.kind.systemIcon)
                                .foregroundStyle(p.accent)
                            Text("\(snap.preset.cityName) · \(snap.timeZoneBadge)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(p.secondaryInk)
                        }
                        Text(entry.hijriDate)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(p.gold)
                    }
                    Spacer()
                    Text(snap.formattedTime(snap.nextPrayer.time))
                        .font(.system(size: 27, weight: .bold).monospacedDigit())
                        .tracking(-0.7)
                        .foregroundStyle(p.accent)
                        .widgetAccentable()
                }

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(snap.nextPrayer.kind.title(for: lang))
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(p.primaryInk)
                        Text(entry.language == .english ? "Time remaining" : "Sisa waktu menuju adzan")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(p.secondaryInk)
                    }
                    Spacer()
                    Text(timerInterval: window, countsDown: true)
                        .font(.system(size: 15, weight: .bold).monospacedDigit())
                        .contentTransition(.numericText(countsDown: true))
                        .foregroundStyle(p.accent)
                        .padding(.horizontal, 11)
                        .frame(height: 30)
                        .background(p.accent.opacity(colorScheme == .dark ? 0.18 : 0.10), in: Capsule())
                }
                .padding(12)
                .background(p.elevatedFill, in: RoundedRectangle(cornerRadius: 15, style: .continuous))

                VStack(spacing: 4) {
                    ForEach(snap.todayEntries.filter(\.kind.isObligatory)) { item in
                        let pid = item.kind.rawValue
                        let checked = entry.completedPrayers.contains(pid)
                        let isNext = (item.kind == snap.nextPrayer.kind)

                        Button(intent: ToggleWidgetPrayerIntent(prayerID: pid)) {
                            HStack(spacing: 10) {
                                Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 15.5, weight: .semibold))
                                    .foregroundStyle(checked ? p.emerald : (isNext ? p.accent : p.secondaryInk.opacity(0.6)))
                                Text(item.kind.title(for: lang))
                                    .font(.system(size: 13.5, weight: isNext ? .bold : .medium))
                                    .foregroundStyle(checked ? p.secondaryInk : (isNext ? p.accent : p.primaryInk))
                                Spacer()
                                Text(snap.formattedTime(item.time))
                                    .font(.system(size: 13.5, weight: isNext ? .bold : .semibold).monospacedDigit())
                                    .foregroundStyle(isNext ? p.primaryInk : p.secondaryInk)
                            }
                            .padding(.horizontal, 11)
                            .frame(height: 32)
                            .background(isNext ? p.accent.opacity(colorScheme == .dark ? 0.18 : 0.10) : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .invalidatableContent()
                    }
                }
                Spacer(minLength: 0)
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(p.background, for: .widget)

        case .systemMedium:
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Image(systemName: snap.nextPrayer.kind.systemIcon)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(p.accent)
                            .widgetAccentable()
                        Text("\(snap.preset.cityName) · \(snap.timeZoneBadge)")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(p.secondaryInk)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 1)

                    Text(snap.nextPrayer.kind.title(for: lang))
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(p.primaryInk)

                    Text(snap.formattedTime(snap.nextPrayer.time))
                        .font(.system(size: 27, weight: .bold).monospacedDigit())
                        .tracking(-0.7)
                        .foregroundStyle(p.accent)
                        .widgetAccentable()

                    HStack(spacing: 4) {
                        Image(systemName: "timer")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(timerInterval: window, countsDown: true)
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .contentTransition(.numericText(countsDown: true))
                            .lineLimit(1)
                    }
                    .foregroundStyle(p.accent)
                    .padding(.horizontal, 8.5)
                    .frame(height: 21)
                    .background(p.accent.opacity(colorScheme == .dark ? 0.18 : 0.10), in: Capsule())
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Rectangle()
                    .fill(p.hairline)
                    .frame(width: 0.8)
                    .padding(.vertical, 4)

                VStack(spacing: 4) {
                    ForEach(snap.todayEntries.filter(\.kind.isObligatory)) { item in
                        let pid = item.kind.rawValue
                        let checked = entry.completedPrayers.contains(pid)
                        let isNext = (item.kind == snap.nextPrayer.kind)

                        Button(intent: ToggleWidgetPrayerIntent(prayerID: pid)) {
                            HStack(spacing: 6) {
                                Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(checked ? p.emerald : (isNext ? p.accent : p.secondaryInk.opacity(0.45)))
                                Text(item.kind.title(for: lang))
                                    .font(.system(size: 11.5, weight: isNext ? .bold : .medium))
                                    .foregroundStyle(isNext ? p.accent : (checked ? p.secondaryInk : p.primaryInk))
                                Spacer()
                                Text(snap.formattedTime(item.time))
                                    .font(.system(size: 11.5, weight: isNext ? .bold : .medium).monospacedDigit())
                                    .foregroundStyle(isNext ? p.primaryInk : p.secondaryInk)
                            }
                            .frame(height: 20)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(2)
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(p.background, for: .widget)

        default:
            // .systemSmall with Live Ticking Countdown Pill & Interactive Check-In (Zero Bottom Loading Bar!)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: snap.nextPrayer.kind.systemIcon)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(p.accent)
                            .widgetAccentable()
                        Text(snap.preset.cityName)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(p.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Button(intent: ToggleWidgetPrayerIntent(prayerID: nextID)) {
                        Image(systemName: isMarkedDone ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(isMarkedDone ? p.emerald : p.secondaryInk.opacity(0.55))
                    }
                    .buttonStyle(.plain)
                    .invalidatableContent()
                }

                Spacer(minLength: 2)

                Text(snap.nextPrayer.kind.title(for: lang))
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(p.primaryInk)
                    .lineLimit(1)

                Text(snap.formattedTime(snap.nextPrayer.time))
                    .font(.system(size: 26, weight: .bold).monospacedDigit())
                    .tracking(-0.7)
                    .foregroundStyle(p.accent)
                    .widgetAccentable()

                HStack(spacing: 4) {
                    Image(systemName: "timer")
                        .font(.system(size: 9.5, weight: .semibold))
                    Text(timerInterval: window, countsDown: true)
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .contentTransition(.numericText(countsDown: true))
                        .lineLimit(1)
                }
                .foregroundStyle(p.accent)
                .padding(.horizontal, 8.5)
                .frame(height: 21)
                .background(p.accent.opacity(colorScheme == .dark ? 0.18 : 0.10), in: Capsule())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(p.background, for: .widget)
        }
    }
}

struct AlQuranPrayerWidget: Widget {
    let kind: String = "AlQuranPrayerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PrayerTimelineProvider()) { entry in
            PrayerWidgetView(entry: entry)
        }
        .configurationDisplayName("Prayer Times")
        .description("Live ticking prayer countdown with one-tap check-in.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - 2. Interactive Live Tasbih Counter Widget (Home Screen + Lock Screen)

private struct TasbihWidgetEntry: TimelineEntry {
    let date: Date
    let count: Int
    let cycle: Int
    let phraseOverrideIndex: Int
    let language: AppLanguage
}

private struct TasbihProvider: TimelineProvider {
    func placeholder(in context: Context) -> TasbihWidgetEntry {
        makeEntry()
    }

    func getSnapshot(in context: Context, completion: @escaping (TasbihWidgetEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TasbihWidgetEntry>) -> Void) {
        let entry = makeEntry()
        completion(Timeline(entries: [entry], policy: .never))
    }

    private func makeEntry() -> TasbihWidgetEntry {
        let ud = WidgetStoreBridge.readDefaults
        let count = max(0, ud.integer(forKey: "widget.tasbihCount"))
        let cycle = ud.integer(forKey: "widget.tasbihCycle")
        let phraseIdx = max(0, ud.integer(forKey: "widget.tasbihPhraseIdx"))
        return TasbihWidgetEntry(
            date: Date(),
            count: count,
            cycle: [33, 99, 100].contains(cycle) ? cycle : 33,
            phraseOverrideIndex: phraseIdx,
            language: AlQuranWidgetData.currentLanguage()
        )
    }
}

private struct TasbihWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: TasbihWidgetEntry

    private var phrase: (arabic: String, latin: String) {
        let step = ((entry.count / max(1, entry.cycle)) + entry.phraseOverrideIndex) % 4
        switch step {
        case 0: return ("سُبْحَانَ اللَّهِ", "SubhanAllah")
        case 1: return ("الْحَمْدُ لِلَّهِ", "Alhamdulillah")
        case 2: return ("اللَّهُ أَكْبَرُ", "Allahu Akbar")
        default: return ("أَسْتَغْفِرُ اللَّهَ", "Astaghfirullah")
        }
    }

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let inCycle = entry.count % max(1, entry.cycle)
        let frac = (entry.count > 0 && inCycle == 0) ? 1.0 : Double(inCycle) / Double(max(1, entry.cycle))

        switch family {
        case .accessoryCircular:
            Button(intent: IncrementWidgetTasbihIntent()) {
                Gauge(value: frac) {
                    Text("\(entry.cycle)")
                        .font(.system(size: 8))
                } currentValueLabel: {
                    Text("\(inCycle)")
                        .font(.system(size: 16, weight: .bold).monospacedDigit())
                        .contentTransition(.numericText())
                }
                .gaugeStyle(.accessoryCircular)
                .widgetAccentable()
            }
            .buttonStyle(.plain)
            .invalidatableContent()
            .containerBackground(.clear, for: .widget)

        case .systemMedium:
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Button(intent: CycleWidgetTasbihPhraseIntent()) {
                            HStack(spacing: 4) {
                                Text(phrase.latin)
                                    .font(.system(size: 11, weight: .bold))
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.system(size: 9, weight: .bold))
                            }
                            .foregroundStyle(p.emerald)
                            .padding(.horizontal, 9)
                            .frame(height: 23)
                            .background(p.emerald.opacity(colorScheme == .dark ? 0.18 : 0.10), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button(intent: ResetWidgetTasbihIntent()) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(p.secondaryInk)
                                .frame(width: 24, height: 24)
                                .background(p.elevatedFill, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer(minLength: 0)

                    Text(phrase.arabic)
                        .font(.custom("AmiriQuran-Regular", size: 22))
                        .foregroundStyle(p.primaryInk)
                        .padding(.vertical, 2)
                        .environment(\.layoutDirection, .rightToLeft)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text("\(inCycle) / \(entry.cycle) · \(entry.language == .english ? "Total" : "Total") \(entry.count)")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(p.gold)
                        .contentTransition(.numericText())
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button(intent: IncrementWidgetTasbihIntent()) {
                    ZStack {
                        Circle()
                            .fill(p.elevatedFill)
                        Circle()
                            .stroke(p.hairline, lineWidth: 5)
                        Circle()
                            .trim(from: 0, to: max(0.03, frac))
                            .stroke(p.emerald, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(.spring(duration: 0.32), value: frac)
                        VStack(spacing: 1) {
                            Text("\(inCycle)")
                                .font(.system(size: 26, weight: .bold).monospacedDigit())
                                .foregroundStyle(p.primaryInk)
                                .contentTransition(.numericText())
                            Text("+1")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(p.emerald)
                        }
                    }
                    .frame(width: 88, height: 88)
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
            .widgetURL(URL(string: "alquran://adhkar"))
            .containerBackground(p.background, for: .widget)

        default:
            VStack(spacing: 5) {
                HStack(spacing: 4) {
                    Button(intent: CycleWidgetTasbihPhraseIntent()) {
                        HStack(spacing: 3) {
                            Text(phrase.latin)
                                .font(.system(size: 10.5, weight: .bold))
                                .lineLimit(1)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 8, weight: .bold))
                        }
                        .foregroundStyle(p.emerald)
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 2)

                    Button(intent: ResetWidgetTasbihIntent()) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(p.secondaryInk)
                            .frame(width: 20, height: 20)
                            .background(p.elevatedFill, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                Button(intent: IncrementWidgetTasbihIntent()) {
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(p.elevatedFill)
                            Circle()
                                .stroke(p.hairline, lineWidth: 4)
                            Circle()
                                .trim(from: 0, to: max(0.04, frac))
                                .stroke(p.emerald, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                                .animation(.spring(duration: 0.32), value: frac)
                            Text("\(inCycle)")
                                .font(.system(size: 22, weight: .bold).monospacedDigit())
                                .foregroundStyle(p.primaryInk)
                                .contentTransition(.numericText())
                        }
                        .frame(width: 62, height: 62)

                        Text(phrase.arabic)
                            .font(.custom("AmiriQuran-Regular", size: 14.5))
                            .foregroundStyle(p.primaryInk.opacity(0.90))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
            .containerBackground(p.background, for: .widget)
        }
    }
}

struct AlQuranTasbihWidget: Widget {
    let kind: String = "AlQuranTasbihWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TasbihProvider()) { entry in
            TasbihWidgetView(entry: entry)
        }
        .configurationDisplayName("Interactive Tasbih")
        .description("Tap directly on your Home Screen to count SubhanAllah, Alhamdulillah, and Allahu Akbar.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular])
    }
}

// MARK: - 3. Interactive Daily Qur'an Verse Widget (Next Verse Refresh Button!)

private struct DailyVerseEntry: TimelineEntry {
    let date: Date
    let verse: WidgetCuratedVerse
    let language: AppLanguage
}

private struct DailyVerseProvider: TimelineProvider {
    func placeholder(in context: Context) -> DailyVerseEntry {
        DailyVerseEntry(date: Date(), verse: AlQuranWidgetData.dailyVerse(for: Date()), language: AlQuranWidgetData.currentLanguage())
    }

    func getSnapshot(in context: Context, completion: @escaping (DailyVerseEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyVerseEntry>) -> Void) {
        let now = Date()
        let entry = DailyVerseEntry(date: now, verse: AlQuranWidgetData.dailyVerse(for: now), language: AlQuranWidgetData.currentLanguage())
        let tomorrow = Calendar.current.startOfDay(for: now.addingTimeInterval(86400)).addingTimeInterval(60)
        completion(Timeline(entries: [entry], policy: .after(tomorrow)))
    }
}

private struct DailyVerseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: DailyVerseEntry

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let isEN = (entry.language == .english)
        let isLarge = (family == .systemLarge)
        let link = URL(string: "alquran://ayah/\(entry.verse.surahNumber)/\(entry.verse.ayahNumber)")

        VStack(alignment: .leading, spacing: isLarge ? 14 : 6) {
            HStack(spacing: 8) {
                Text(isEN ? "Daily Verse" : "Ayat Hari Ini")
                    .font(.system(size: isLarge ? 12.5 : 10.5, weight: .semibold))
                    .foregroundStyle(p.secondaryInk)
                Spacer()
                Text("QS. \(isEN ? entry.verse.referenceEN : entry.verse.referenceID)")
                    .font(.system(size: isLarge ? 12 : 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(p.accent)
                    .widgetAccentable()
                Button(intent: CycleWidgetDailyVerseIntent()) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(p.accent)
                        .frame(width: 24, height: 24)
                        .background(p.elevatedFill, in: Circle())
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)

            Text(entry.verse.arabic)
                .font(.custom("AmiriQuran-Regular", size: isLarge ? 26 : 19))
                .foregroundStyle(p.primaryInk)
                .multilineTextAlignment(.leading)
                .lineSpacing(isLarge ? 8 : 3)
                .lineLimit(isLarge ? 5 : 2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .rightToLeft)

            Text(isEN ? entry.verse.english : entry.verse.indonesian)
                .font(.system(size: isLarge ? 14 : 11.5))
                .foregroundStyle(p.secondaryInk)
                .lineSpacing(isLarge ? 4 : 2)
                .lineLimit(isLarge ? 5 : 2)
                .frame(maxWidth: .infinity, alignment: .leading)

            if isLarge {
                Spacer(minLength: 0)
                HStack {
                    Text(isEN ? "Tap verse to open in Al-Qur'an" : "Ketuk ayat untuk membuka mushaf")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(p.secondaryInk.opacity(0.78))
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(p.accent)
                }
            }
        }
        .widgetURL(link)
        .containerBackground(p.background, for: .widget)
    }
}

struct AlQuranDailyVerseWidget: Widget {
    let kind: String = "AlQuranDailyVerseWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DailyVerseProvider()) { entry in
            DailyVerseWidgetView(entry: entry)
        }
        .configurationDisplayName("Daily Verse")
        .description("Reflective verse with one-tap cycling right on your Home Screen.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

// MARK: - 4. Last Read & Khatam Pace Widget (Interactive +1 Page Button!)

private struct ReadingProgressEntry: TimelineEntry {
    let date: Date
    let surahName: String
    let surahArabic: String
    let ayahNumber: Int
    let pageNumber: Int
    let todayPages: Int
    let dailyGoal: Int
    let allTimePages: Int
    let streakDays: Int
    let language: AppLanguage
}

private struct ReadingProgressProvider: TimelineProvider {
    func placeholder(in context: Context) -> ReadingProgressEntry { loadEntry() }

    func getSnapshot(in context: Context, completion: @escaping (ReadingProgressEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ReadingProgressEntry>) -> Void) {
        completion(Timeline(entries: [loadEntry()], policy: .after(Date().addingTimeInterval(1800))))
    }

    private func loadEntry() -> ReadingProgressEntry {
        let ud = WidgetStoreBridge.readDefaults
        return ReadingProgressEntry(
            date: Date(),
            surahName: ud.string(forKey: "widget.lastSurahName") ?? "Al-Fatihah",
            surahArabic: ud.string(forKey: "widget.lastSurahArabic") ?? "الفاتحة",
            ayahNumber: max(1, ud.integer(forKey: "widget.lastAyahNumber")),
            pageNumber: max(1, ud.integer(forKey: "widget.lastPage")),
            todayPages: max(0, ud.integer(forKey: "widget.readPagesTodayCount")),
            dailyGoal: max(1, ud.integer(forKey: "widget.dailyPageGoal") == 0 ? 4 : ud.integer(forKey: "widget.dailyPageGoal")),
            allTimePages: max(0, ud.integer(forKey: "widget.readPagesAllCount")),
            streakDays: max(0, ud.integer(forKey: "widget.streakDays")),
            language: AlQuranWidgetData.currentLanguage()
        )
    }
}

private struct ReadingProgressWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: ReadingProgressEntry

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let isEN = (entry.language == .english)
        let pct = Int((min(1.0, Double(entry.allTimePages) / 604.0) * 100.0).rounded())
        let dailyFrac = min(1.0, Double(entry.todayPages) / Double(max(1, entry.dailyGoal)))

        switch family {
        case .accessoryCircular:
            Gauge(value: dailyFrac) {
                Text(isEN ? "PG" : "HAL").font(.system(size: 8))
            } currentValueLabel: {
                Text("\(entry.todayPages)").font(.system(size: 16, weight: .bold).monospacedDigit())
            }
            .gaugeStyle(.accessoryCircular)
            .widgetAccentable()
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(.clear, for: .widget)

        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.surahName)
                    .font(.system(size: 13.5, weight: .bold))
                Text("\(isEN ? "Verse" : "Ayat") \(entry.ayahNumber) · \(isEN ? "p." : "hal") \(entry.pageNumber)")
                    .font(.system(size: 11.5).monospacedDigit())
                    .foregroundStyle(.secondary)
                ProgressView(value: dailyFrac)
                    .progressViewStyle(.linear)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(.clear, for: .widget)

        case .systemMedium:
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(isEN ? "Last Read" : "Terakhir Dibaca")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(p.secondaryInk)
                    Text(entry.surahName)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(p.primaryInk)
                        .lineLimit(1)
                    Text("\(isEN ? "Verse" : "Ayat") \(entry.ayahNumber) · \(isEN ? "p." : "hal") \(entry.pageNumber)")
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                    Spacer(minLength: 2)
                    Text("\(entry.surahArabic)")
                        .font(.custom("AmiriQuran-Regular", size: 22))
                        .foregroundStyle(p.accent)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 8) {
                    ZStack {
                        Circle().stroke(p.hairline, lineWidth: 4.5)
                        Circle()
                            .trim(from: 0, to: max(0.06, dailyFrac))
                            .stroke(p.accent, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 0) {
                            Text("\(entry.todayPages)/\(entry.dailyGoal)")
                                .font(.system(size: 13.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(p.primaryInk)
                                .contentTransition(.numericText())
                            Text("\(pct)%")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(p.gold)
                        }
                    }
                    .frame(width: 66, height: 66)

                    Button(intent: LogWidgetPageReadIntent()) {
                        Text(isEN ? "+1 Page" : "+1 Hal")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(colorScheme == .dark ? Color.black : Color.white)
                            .padding(.horizontal, 12)
                            .frame(height: 26)
                            .background(p.accent, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(p.background, for: .widget)

        default:
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    ZStack {
                        Circle().stroke(p.hairline, lineWidth: 2.5)
                        Circle()
                            .trim(from: 0, to: max(0.08, dailyFrac))
                            .stroke(p.accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 19, height: 19)
                    .widgetAccentable()

                    Spacer()

                    Button(intent: LogWidgetPageReadIntent()) {
                        Text("+1")
                            .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(p.accent)
                            .padding(.horizontal, 7)
                            .frame(height: 20)
                            .background(p.elevatedFill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 2)

                Text(entry.surahName)
                    .font(.system(size: 16, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(p.primaryInk)
                    .lineLimit(1)

                Text("\(isEN ? "Verse" : "Ayat") \(entry.ayahNumber) · \(isEN ? "p." : "hal") \(entry.pageNumber)")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(p.secondaryInk)

                Text("\(entry.todayPages)/\(entry.dailyGoal) \(isEN ? "pg today" : "hal hari ini") · \(pct)%")
                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                    .foregroundStyle(p.gold)
                    .contentTransition(.numericText())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(p.background, for: .widget)
        }
    }
}

struct AlQuranReadingWidget: Widget {
    let kind: String = "AlQuranReadingWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ReadingProgressProvider()) { entry in
            ReadingProgressWidgetView(entry: entry)
        }
        .configurationDisplayName("Reading & Khatam")
        .description("Track your last read verse and log daily Khatam pages in one tap.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

// MARK: - 5. Interactive Daily Worship & Fasting Tracker Widget (Medium)

private struct WorshipTrackerEntry: TimelineEntry {
    let date: Date
    let completed: Set<String>
    let fastedToday: Bool
    let isRamadan: Bool
    let maghribTime: String
    let imsakTime: String
    let language: AppLanguage
}

private struct WorshipTrackerProvider: TimelineProvider {
    func placeholder(in context: Context) -> WorshipTrackerEntry { loadEntry() }
    func getSnapshot(in context: Context, completion: @escaping (WorshipTrackerEntry) -> Void) { completion(loadEntry()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<WorshipTrackerEntry>) -> Void) {
        let next = Calendar.current.startOfDay(for: Date().addingTimeInterval(86400)).addingTimeInterval(60)
        completion(Timeline(entries: [loadEntry()], policy: .after(next)))
    }

    private func loadEntry() -> WorshipTrackerEntry {
        let ud = WidgetStoreBridge.readDefaults
        let presetID = ud.string(forKey: "widget.prayerCityPresetID") ?? PrayerCityPreset.autoID
        let snap = QuranPrayerCalculator.snapshot(now: Date(), presetID: presetID)
        return WorshipTrackerEntry(
            date: Date(),
            completed: AlQuranWidgetData.completedPrayersToday(),
            fastedToday: AlQuranWidgetData.fastedToday(),
            isRamadan: ud.bool(forKey: "widget.isRamadan"),
            maghribTime: snap.formattedTime(snap.maghribTime),
            imsakTime: snap.formattedTime(snap.imsakTime),
            language: AlQuranWidgetData.currentLanguage()
        )
    }
}

private struct WorshipTrackerWidgetView: View {
    @Environment(\.colorScheme) private var colorScheme
    let entry: WorshipTrackerEntry

    private let prayerList: [(id: String, en: String, idLabel: String)] = [
        ("fajr", "Fajr", "Subuh"),
        ("dhuhr", "Dhuhr", "Dzuhur"),
        ("asr", "Asr", "Ashar"),
        ("maghrib", "Maghrib", "Maghrib"),
        ("isha", "Isha", "Isya")
    ]

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let isEN = (entry.language == .english)
        let doneCount = prayerList.filter { entry.completed.contains($0.id) }.count

        VStack(alignment: .leading, spacing: 11) {
            HStack {
                VStack(alignment: .leading, spacing: 1.5) {
                    Text(isEN ? "Daily Worship" : "Ibadah Harian")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(p.primaryInk)
                    Text("\(doneCount)/5 \(isEN ? "prayers completed" : "sholat tercatat")")
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                }
                Spacer()
                Button(intent: ToggleWidgetFastingIntent()) {
                    HStack(spacing: 5) {
                        Image(systemName: entry.fastedToday ? "checkmark.circle.fill" : "moon.stars")
                            .font(.system(size: 11.5, weight: .bold))
                        Text(entry.isRamadan ? (isEN ? "Ramadan" : "Ramadhan") : (isEN ? "Fasting" : "Puasa"))
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundStyle(entry.fastedToday ? (colorScheme == .dark ? Color.black : Color.white) : p.gold)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(entry.fastedToday ? p.gold : p.gold.opacity(0.14), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 7) {
                ForEach(prayerList, id: \.id) { item in
                    let isDone = entry.completed.contains(item.id)
                    Button(intent: ToggleWidgetPrayerIntent(prayerID: item.id)) {
                        VStack(spacing: 5) {
                            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(isDone ? p.emerald : p.secondaryInk.opacity(0.55))
                            Text(isEN ? item.en : item.idLabel)
                                .font(.system(size: 10, weight: isDone ? .bold : .medium))
                                .foregroundStyle(isDone ? p.primaryInk : p.secondaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(
                            isDone ? p.emerald.opacity(colorScheme == .dark ? 0.22 : 0.12) : p.elevatedFill,
                            in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack {
                Text("Imsak \(entry.imsakTime)")
                Spacer()
                Text("Maghrib \(entry.maghribTime)")
            }
            .font(.system(size: 10.5, weight: .medium).monospacedDigit())
            .foregroundStyle(p.secondaryInk.opacity(0.82))
        }
        .widgetURL(URL(string: "alquran://prayer"))
        .containerBackground(p.background, for: .widget)
    }
}

struct AlQuranWorshipTrackerWidget: Widget {
    let kind: String = "AlQuranWorshipTrackerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WorshipTrackerProvider()) { entry in
            WorshipTrackerWidgetView(entry: entry)
        }
        .configurationDisplayName("Prayer & Fasting Log")
        .description("Interactive daily prayer check-in and fasting toggle.")
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - 6. Hijri Lunar Phase & Sunnah Calendar Widget (Small + Lock Screen Inline)

private struct HijriCalendarEntry: TimelineEntry {
    let date: Date
    let monthName: String
    let day: Int
    let year: Int
    let fullText: String
    let sunnahHint: String?
    let language: AppLanguage
}

private struct HijriCalendarProvider: TimelineProvider {
    func placeholder(in context: Context) -> HijriCalendarEntry { makeEntry(for: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (HijriCalendarEntry) -> Void) { completion(makeEntry(for: Date())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<HijriCalendarEntry>) -> Void) {
        let now = Date()
        let nextDay = Calendar.current.startOfDay(for: now.addingTimeInterval(86400)).addingTimeInterval(60)
        completion(Timeline(entries: [makeEntry(for: now)], policy: .after(nextDay)))
    }

    private func makeEntry(for date: Date) -> HijriCalendarEntry {
        let lang = AlQuranWidgetData.currentLanguage()
        let info = AlQuranWidgetData.hijriInfo(for: date, lang: lang)
        let weekday = Calendar.current.component(.weekday, from: date)
        let isEN = (lang == .english)
        let hint: String? = {
            if weekday == 6 { return isEN ? "Jumu'ah · Al-Kahf" : "Jum'at · Al-Kahfi" }
            if (13...15).contains(info.day) { return isEN ? "Ayyamul Bidh Fast" : "Puasa Ayyamul Bidh" }
            if weekday == 2 || weekday == 5 { return isEN ? "Sunnah Fast Day" : "Hari Puasa Sunnah" }
            return nil
        }()
        return HijriCalendarEntry(date: date, monthName: info.monthName, day: info.day, year: info.year, fullText: info.text, sunnahHint: hint, language: lang)
    }
}

private struct HijriCalendarWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: HijriCalendarEntry

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)

        switch family {
        case .accessoryInline:
            Label(entry.fullText, systemImage: "moon.stars")
                .widgetURL(URL(string: "alquran://agenda"))
                .containerBackground(.clear, for: .widget)

        default:
            let phaseFrac = Double(max(1, min(30, entry.day))) / 30.0
            let illumination = sin(phaseFrac * Double.pi)

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    // Vector Astronomical Lunar Phase Disk
                    ZStack {
                        Circle()
                            .fill(p.primaryInk.opacity(colorScheme == .dark ? 0.14 : 0.08))
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [p.gold, p.gold.opacity(0.68)],
                                    center: .center,
                                    startRadius: 2,
                                    endRadius: 15
                                )
                            )
                            .opacity(0.35 + 0.65 * illumination)
                            .mask {
                                Ellipse()
                                    .frame(width: max(6, 26 * illumination), height: 26)
                                    .offset(x: phaseFrac < 0.5 ? 4 * (1 - illumination) : -4 * (1 - illumination))
                            }
                    }
                    .frame(width: 26, height: 26)

                    Spacer()

                    Text("\(entry.year) AH")
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                }

                Spacer(minLength: 2)

                Text("\(entry.day)")
                    .font(.system(size: 32, weight: .bold).monospacedDigit())
                    .tracking(-1.0)
                    .foregroundStyle(p.primaryInk)

                Text(entry.monthName)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(p.gold)
                    .lineLimit(1)

                if let hint = entry.sunnahHint {
                    Text(hint)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.accent)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://agenda"))
            .containerBackground(p.background, for: .widget)
        }
    }
}

struct AlQuranHijriCalendarWidget: Widget {
    let kind: String = "AlQuranHijriCalendarWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HijriCalendarProvider()) { entry in
            HijriCalendarWidgetView(entry: entry)
        }
        .configurationDisplayName("Hijri & Moon Phase")
        .description("Today's Hijri date, lunar phase, and Sunnah day reminders.")
        .supportedFamilies([.systemSmall, .accessoryInline])
    }
}

// MARK: - 7. Interactive Morning & Evening Adhkar Counter Widget (Small + Medium)

private struct AdhkarWidgetCardItem {
    let titleEN: String
    let titleID: String
    let arabic: String
    let meaningEN: String
    let meaningID: String
    let target: Int
}

private struct AdhkarWidgetEntry: TimelineEntry {
    let date: Date
    let itemIndex: Int
    let count: Int
    let language: AppLanguage
}

private struct AdhkarWidgetProvider: TimelineProvider {
    static let items: [AdhkarWidgetCardItem] = [
        AdhkarWidgetCardItem(
            titleEN: "Morning & Evening",
            titleID: "Dzikir Pagi & Petang",
            arabic: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
            meaningEN: "Glory is to Allah and praise is to Him.",
            meaningID: "Mahasuci Allah dan segala puji bagi-Nya.",
            target: 3
        ),
        AdhkarWidgetCardItem(
            titleEN: "Remembrance",
            titleID: "Dzikir Harian",
            arabic: "سُبْحَانَ اللَّهِ الْعَظِيمِ",
            meaningEN: "Glory is to Allah, the Most Great.",
            meaningID: "Mahasuci Allah Yang Maha Agung.",
            target: 3
        ),
        AdhkarWidgetCardItem(
            titleEN: "Seeking Forgiveness",
            titleID: "Istighfar",
            arabic: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ",
            meaningEN: "I seek Allah's forgiveness and turn to Him.",
            meaningID: "Aku memohon ampun kepada Allah dan bertaubat kepada-Nya.",
            target: 3
        ),
        AdhkarWidgetCardItem(
            titleEN: "Reliance",
            titleID: "Tawakkal",
            arabic: "حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ",
            meaningEN: "Sufficient for me is Allah; there is no deity except Him.",
            meaningID: "Cukuplah Allah bagiku; tiada Tuhan selain Dia.",
            target: 3
        )
    ]

    func placeholder(in context: Context) -> AdhkarWidgetEntry { loadEntry() }
    func getSnapshot(in context: Context, completion: @escaping (AdhkarWidgetEntry) -> Void) { completion(loadEntry()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<AdhkarWidgetEntry>) -> Void) {
        let nextDay = Calendar.current.startOfDay(for: Date().addingTimeInterval(86400)).addingTimeInterval(60)
        completion(Timeline(entries: [loadEntry()], policy: .after(nextDay)))
    }

    private func loadEntry() -> AdhkarWidgetEntry {
        let ud = WidgetStoreBridge.readDefaults
        let today = WidgetStoreBridge.todayKey()
        let isToday = (ud.string(forKey: "widget.adhkarDate") == today)
        let idx = isToday ? (max(0, ud.integer(forKey: "widget.adhkarIdx")) % Self.items.count) : 0
        let count = isToday ? max(0, ud.integer(forKey: "widget.adhkarCount")) : 0
        return AdhkarWidgetEntry(
            date: Date(),
            itemIndex: idx,
            count: count,
            language: AlQuranWidgetData.currentLanguage()
        )
    }
}

private struct AdhkarWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: AdhkarWidgetEntry

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let isEN = (entry.language == .english)
        let list = AdhkarWidgetProvider.items
        let item = list[entry.itemIndex % list.count]

        if family == .systemMedium {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(isEN ? item.titleEN : item.titleID)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(p.emerald)
                    Spacer()
                    Text("\(entry.itemIndex + 1)/\(list.count)")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                }

                Spacer(minLength: 0)

                Text(item.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 21))
                    .foregroundStyle(p.primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .rightToLeft)

                Text(isEN ? item.meaningEN : item.meaningID)
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.secondaryInk)
                    .lineLimit(1)

                Button(intent: CountWidgetAdhkarIntent()) {
                    HStack {
                        Image(systemName: "hand.tap")
                            .font(.system(size: 11, weight: .semibold))
                        Text(isEN ? "Tap to Count Dhikr" : "Ketuk Hitung Dzikir")
                            .font(.system(size: 11.5, weight: .bold))
                        Spacer()
                        Text("\(entry.count) / \(item.target)×")
                            .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                            .contentTransition(.numericText())
                    }
                    .foregroundStyle(p.emerald)
                    .padding(.horizontal, 11)
                    .frame(height: 28)
                    .background(p.emerald.opacity(colorScheme == .dark ? 0.18 : 0.11), in: Capsule())
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
            .widgetURL(URL(string: "alquran://adhkar"))
            .containerBackground(p.background, for: .widget)
        } else {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(isEN ? "Adhkar" : "Dzikir")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(p.emerald)
                    Spacer()
                    Text("\(entry.itemIndex + 1)/\(list.count)")
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                }

                Spacer(minLength: 0)

                Text(item.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 17.5))
                    .foregroundStyle(p.primaryInk)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .rightToLeft)

                Spacer(minLength: 0)

                Button(intent: CountWidgetAdhkarIntent()) {
                    HStack {
                        Text(isEN ? "Count" : "Hitung")
                            .font(.system(size: 11, weight: .bold))
                        Spacer()
                        Text("\(entry.count)/\(item.target)×")
                            .font(.system(size: 11, weight: .bold).monospacedDigit())
                            .contentTransition(.numericText())
                    }
                    .foregroundStyle(p.emerald)
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .background(p.emerald.opacity(colorScheme == .dark ? 0.18 : 0.11), in: Capsule())
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
            .widgetURL(URL(string: "alquran://adhkar"))
            .containerBackground(p.background, for: .widget)
        }
    }
}

struct AlQuranAdhkarWidget: Widget {
    let kind: String = "AlQuranAdhkarWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AdhkarWidgetProvider()) { entry in
            AdhkarWidgetView(entry: entry)
        }
        .configurationDisplayName("Interactive Adhkar")
        .description("Count daily Morning & Evening Adhkar directly on your Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 8. Theme-Aware, Light/Dark Adaptive & Interactive Dynamic Island + Lock Screen Live Activities

private struct LockScreenPrayerLiveActivityBanner: View {
    @Environment(\.colorScheme) private var systemScheme
    let state: QuranPrayerActivityAttributes.ContentState
    let cityName: String

    var body: some View {
        let isDark = WidgetSurfacePalette.resolveIsDark(systemScheme: systemScheme, appearanceRaw: state.appearanceRaw)
        let p = WidgetSurfacePalette(isDark: isDark, themeRaw: state.themeRaw)
        let window = min(state.windowStart, state.targetTime)...max(state.windowStart.addingTimeInterval(1), state.targetTime)

        VStack(alignment: .leading, spacing: 11) {
            // Row 1: Next Prayer Identity + Live Countdown
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: state.prayerSystemIcon)
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(p.accent)
                    .frame(width: 34, height: 34)
                    .background(p.accent.opacity(isDark ? 0.18 : 0.12), in: Circle())
                    .overlay(Circle().strokeBorder(p.accent.opacity(0.24), lineWidth: 0.75))

                VStack(alignment: .leading, spacing: 1.5) {
                    HStack(spacing: 6) {
                        Text(state.prayerName)
                            .font(.system(size: 16.5, weight: .bold))
                            .tracking(-0.2)
                            .foregroundStyle(p.primaryInk)
                        Text(state.prayerArabic)
                            .font(.custom("AmiriQuran-Regular", size: 15))
                            .foregroundStyle(p.gold)
                    }
                    Text("\(cityName) · \(state.hijriDateText)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(p.secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(state.formattedTargetTime)
                        .font(.system(size: 18.5, weight: .bold).monospacedDigit())
                        .tracking(-0.4)
                        .foregroundStyle(p.primaryInk)
                    Text(timerInterval: window, countsDown: true)
                        .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                        .foregroundStyle(p.accent)
                        .multilineTextAlignment(.trailing)
                }
            }

            // Row 2: Interactive Minimalist 5-Prayer Check-In Strip + Quick `+1p` Tilawah Log Pill!
            HStack(spacing: 5) {
                if !state.obligatorySlots.isEmpty {
                    ForEach(state.obligatorySlots) { slot in
                        Button(intent: ToggleWidgetPrayerIntent(prayerID: slot.id)) {
                            HStack(spacing: 3.5) {
                                Image(systemName: slot.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(
                                        slot.isCompleted
                                            ? p.emerald
                                            : (slot.isNext ? p.accent : p.secondaryInk.opacity(0.60))
                                    )
                                Text(slot.shortLabel)
                                    .font(.system(size: 10, weight: (slot.isNext || slot.isCompleted) ? .bold : .medium))
                                    .foregroundStyle(slot.isNext ? p.accent : p.primaryInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 27)
                            .background(
                                slot.isCompleted
                                    ? p.emerald.opacity(isDark ? 0.17 : 0.11)
                                    : (slot.isNext ? p.accent.opacity(isDark ? 0.18 : 0.11) : p.elevatedFill),
                                in: Capsule(style: .continuous)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(
                                        slot.isCompleted
                                            ? p.emerald.opacity(0.32)
                                            : (slot.isNext ? p.accent.opacity(0.35) : p.hairline),
                                        lineWidth: 0.75
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .invalidatableContent()
                    }
                } else {
                    Text(state.scheduleLine)
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                }

                // Quick `+1 Page` Tilawah Habit Log Pill right on Lock Screen!
                Button(intent: LogWidgetPageReadIntent()) {
                    HStack(spacing: 3) {
                        Image(systemName: "plus")
                            .font(.system(size: 8.5, weight: .bold))
                        Text("\(state.readPagesTodayCount)/\(max(1, state.dailyPageGoal))")
                            .font(.system(size: 10, weight: .bold).monospacedDigit())
                    }
                    .foregroundStyle(p.gold)
                    .padding(.horizontal, 8)
                    .frame(height: 27)
                    .background(p.gold.opacity(isDark ? 0.17 : 0.12), in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(p.gold.opacity(0.32), lineWidth: 0.75)
                    )
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 12.5)
        .activityBackgroundTint(p.lockScreenTint)
        .activitySystemActionForegroundColor(p.accent)
        .widgetURL(URL(string: "alquran://prayer"))
    }
}

struct QuranPrayerLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: QuranPrayerActivityAttributes.self) { context in
            LockScreenPrayerLiveActivityBanner(state: context.state, cityName: context.attributes.cityName)
        } dynamicIsland: { context in
            let state = context.state
            let window = min(state.windowStart, state.targetTime)...max(state.windowStart.addingTimeInterval(1), state.targetTime)
            let p = WidgetSurfacePalette(isDark: true, themeRaw: state.themeRaw)
            let accent = p.islandAccent
            let gold = p.islandGold
            let emerald = p.emerald

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 7) {
                        Image(systemName: state.prayerSystemIcon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(accent)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(state.prayerName)
                                .font(.system(size: 14.5, weight: .bold))
                                .foregroundStyle(.white)
                            Text(context.attributes.cityName)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.65))
                        }
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(state.formattedTargetTime)
                            .font(.system(size: 15.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(gold)
                        Text(timerInterval: window, countsDown: true)
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(accent)
                            .multilineTextAlignment(.trailing)
                    }
                    .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        // Interactive 5-Prayer Check-In Capsules inside Expanded Dynamic Island!
                        if !state.obligatorySlots.isEmpty {
                            HStack(spacing: 4) {
                                ForEach(state.obligatorySlots) { slot in
                                    Button(intent: ToggleWidgetPrayerIntent(prayerID: slot.id)) {
                                        HStack(spacing: 3) {
                                            Image(systemName: slot.isCompleted ? "checkmark.circle.fill" : "circle")
                                                .font(.system(size: 9.5, weight: .bold))
                                                .foregroundStyle(slot.isCompleted ? emerald : (slot.isNext ? accent : .white.opacity(0.48)))
                                            Text(slot.shortLabel)
                                                .font(.system(size: 9.5, weight: slot.isNext ? .bold : .semibold))
                                                .foregroundStyle(.white.opacity(slot.isNext || slot.isCompleted ? 0.96 : 0.72))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.72)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 24)
                                        .background(
                                            slot.isCompleted
                                                ? emerald.opacity(0.20)
                                                : (slot.isNext ? accent.opacity(0.22) : Color.white.opacity(0.08)),
                                            in: Capsule(style: .continuous)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        HStack(spacing: 6) {
                            Button(intent: LogWidgetPageReadIntent()) {
                                HStack(spacing: 3.5) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 10, weight: .bold))
                                    Text("\(state.readPagesTodayCount)/\(max(1, state.dailyPageGoal)) \(context.attributes.isEnglish ? "pages" : "hal")")
                                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                                }
                                .foregroundStyle(gold)
                                .padding(.horizontal, 9)
                                .frame(height: 22)
                                .background(gold.opacity(0.16), in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button(intent: ToggleWidgetFastingIntent()) {
                                HStack(spacing: 3.5) {
                                    Image(systemName: state.fastedToday ? "checkmark.circle.fill" : "moon.stars")
                                        .font(.system(size: 9.5, weight: .bold))
                                    Text(context.attributes.isEnglish ? "Fast" : "Puasa")
                                        .font(.system(size: 10, weight: .semibold))
                                }
                                .foregroundStyle(state.fastedToday ? emerald : accent)
                                .padding(.horizontal, 9)
                                .frame(height: 22)
                                .background((state.fastedToday ? emerald : accent).opacity(0.16), in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Spacer(minLength: 0)

                            Text("\(state.completedObligatoryCount)/5")
                                .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(emerald)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.top, 3)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Image(systemName: state.prayerSystemIcon)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(accent)
                    Text(state.prayerName)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
            } compactTrailing: {
                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                    .foregroundStyle(accent)
                    .frame(maxWidth: 54)
                    .multilineTextAlignment(.trailing)
            } minimal: {
                Image(systemName: state.prayerSystemIcon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(accent)
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .keylineTint(accent)
        }
    }
}

private struct LockScreenRecitationLiveActivityBanner: View {
    @Environment(\.colorScheme) private var systemScheme
    let state: QuranRecitationActivityAttributes.ContentState

    var body: some View {
        let s = state
        let isDark = WidgetSurfacePalette.resolveIsDark(systemScheme: systemScheme, appearanceRaw: s.appearanceRaw)
        let p = WidgetSurfacePalette(isDark: isDark, themeRaw: s.themeRaw)
        let frac = Double(min(s.ayahNumber, max(1, s.totalAyahs))) / Double(max(1, s.totalAyahs))

        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 11) {
                ZStack {
                    Circle()
                        .fill(p.accent.opacity(isDark ? 0.18 : 0.12))
                        .frame(width: 36, height: 36)
                    Image(systemName: s.isPlaying ? "waveform" : "pause.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(p.accent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("\(s.surahName) · \(s.ayahNumber)")
                            .font(.system(size: 15.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(p.primaryInk)
                        if !s.surahArabic.isEmpty {
                            Text(s.surahArabic)
                                .font(.custom("AmiriQuran-Regular", size: 15))
                                .foregroundStyle(p.gold)
                        }
                    }
                    Text("\(s.reciterShortName) · Juz \(s.juzNumber) · Hal. \(s.pageNumber)")
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                        .lineLimit(1)
                }

                Spacer()

                Text("\(s.ayahNumber)/\(s.totalAyahs)")
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(p.accent)
            }

            if !s.ayahArabicSnippet.isEmpty {
                Text(s.ayahArabicSnippet)
                    .font(.custom("AmiriQuran-Regular", size: 17.5))
                    .foregroundStyle(p.primaryInk.opacity(0.95))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            if !s.ayahTranslationSnippet.isEmpty {
                Text(s.ayahTranslationSnippet)
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(p.secondaryInk)
                    .lineLimit(1)
            }

            ProgressView(value: frac)
                .tint(p.accent)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12.5)
        .activityBackgroundTint(p.lockScreenTint)
        .activitySystemActionForegroundColor(p.accent)
        .widgetURL(URL(string: "alquran://ayah/\(s.surahNumber)/\(s.ayahNumber)"))
    }
}

struct QuranRecitationLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: QuranRecitationActivityAttributes.self) { context in
            LockScreenRecitationLiveActivityBanner(state: context.state)
        } dynamicIsland: { context in
            let s = context.state
            let p = WidgetSurfacePalette(isDark: true, themeRaw: s.themeRaw)
            let accent = p.islandAccent
            let gold = p.islandGold
            let frac = Double(min(s.ayahNumber, max(1, s.totalAyahs))) / Double(max(1, s.totalAyahs))

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 7) {
                        Image(systemName: s.isPlaying ? "waveform" : "pause.fill")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(accent)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(s.surahName)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(s.reciterShortName)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.65))
                                .lineLimit(1)
                        }
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 1) {
                        if !s.surahArabic.isEmpty {
                            Text(s.surahArabic)
                                .font(.custom("AmiriQuran-Regular", size: 15))
                                .foregroundStyle(gold)
                        }
                        Text("\(s.ayahNumber) / \(s.totalAyahs)")
                            .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        if !s.ayahArabicSnippet.isEmpty {
                            Text(s.ayahArabicSnippet)
                                .font(.custom("AmiriQuran-Regular", size: 16))
                                .foregroundStyle(.white.opacity(0.94))
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .environment(\.layoutDirection, .rightToLeft)
                        }
                        ProgressView(value: frac)
                            .tint(accent)
                        HStack {
                            Text("QS \(s.surahNumber):\(s.ayahNumber)")
                            Spacer()
                            Text("Juz \(s.juzNumber) · Hal. \(s.pageNumber)")
                        }
                        .font(.system(size: 10, weight: .medium).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.62))
                    }
                    .padding(.horizontal, 6)
                    .padding(.top, 2)
                }
            } compactLeading: {
                Image(systemName: s.isPlaying ? "waveform" : "pause.fill")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(accent)
            } compactTrailing: {
                Text("\(s.surahNumber):\(s.ayahNumber)")
                    .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                    .foregroundStyle(accent)
            } minimal: {
                Image(systemName: "waveform")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(accent)
            }
            .widgetURL(URL(string: "alquran://ayah/\(s.surahNumber)/\(s.ayahNumber)"))
            .keylineTint(accent)
        }
    }
}

// MARK: - Widget Bundle Entry Point (7 Interactive Widgets + 2 Dynamic Island Live Activities!)

@main
struct AlQuranWidgetBundle: WidgetBundle {
    var body: some Widget {
        AlQuranPrayerWidget()
        AlQuranTasbihWidget()
        AlQuranAdhkarWidget()
        AlQuranDailyVerseWidget()
        AlQuranReadingWidget()
        AlQuranWorshipTrackerWidget()
        AlQuranHijriCalendarWidget()
        QuranPrayerLiveActivityWidget()
        QuranRecitationLiveActivityWidget()
    }
}
