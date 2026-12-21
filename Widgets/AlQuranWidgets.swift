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

    static func m(
        _ l: AppLanguage,
        en: String,
        id: String,
        nl: String,
        fr: String,
        de: String,
        zh: String,
        ja: String
    ) -> String {
        switch l {
        case .english: return en
        case .indonesian: return id
        case .dutch: return nl
        case .french: return fr
        case .german: return de
        case .chinese: return zh
        case .japanese: return ja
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
    static var description = IntentDescription("Cycle through all 10 Dhikr and Salawat phrases.")

    func perform() async throws -> some IntentResult {
        let ud = WidgetStoreBridge.readDefaults
        let next = (max(0, ud.integer(forKey: "widget.tasbihPhraseIdx")) + 1) % 10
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
    let reference: String
    let arabic: String
    let en: String
    let id: String
    let nl: String
    let fr: String
    let de: String
    let zh: String
    let ja: String

    func translation(for lang: AppLanguage) -> String {
        AppLanguage.m(lang, en: en, id: id, nl: nl, fr: fr, de: de, zh: zh, ja: ja)
    }
}

private enum AlQuranWidgetData {
    static let verses: [WidgetCuratedVerse] = [
        WidgetCuratedVerse(
            surahNumber: 2, ayahNumber: 152,
            reference: "Al-Baqarah · 2:152",
            arabic: "فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ",
            en: "So remember Me; I will remember you. And be grateful to Me and do not deny Me.",
            id: "Maka ingatlah kepada-Ku, Aku pun akan ingat kepadamu. Bersyukurlah kepada-Ku, dan janganlah kamu ingkar kepada-Ku.",
            nl: "Gedenk Mij daarom, dan zal Ik jullie gedenken. Wees Mij dankbaar en wees niet ondankbaar.",
            fr: "Souvenez-vous de Moi donc, Je me souviendrai de vous. Remerciez-Moi et ne soyez pas ingrats envers Moi.",
            de: "So gedenkt Meiner, dann gedenke Ich euer; seid Mir dankbar und seid nicht undankbar gegen Mich.",
            zh: "故你们当记忆我，我就记忆你们；你们当感谢我，不要孤负我。",
            ja: "ゆえにわれを念ぜよ。そうすればわれもあなたがたを心に留めよう。われに感謝し、不信心であってはならない。"
        ),
        WidgetCuratedVerse(
            surahNumber: 2, ayahNumber: 186,
            reference: "Al-Baqarah · 2:186",
            arabic: "وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ ۖ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ",
            en: "And when My servants ask you concerning Me, indeed I am near. I respond to the invocation of the supplicant when he calls upon Me.",
            id: "Dan apabila hamba-hamba-Ku bertanya kepadamu tentang Aku, maka sesungguhnya Aku dekat. Aku kabulkan permohonan orang yang berdoa apabila dia berdoa kepada-Ku.",
            nl: "En wanneer Mijn dienaren jou over Mij vragen: voorwaar, Ik ben nabij. Ik verhoor de smeekbede van de smekende wanneer hij Mij aanroept.",
            fr: "Et quand Mes serviteurs t’interrogent sur Moi, alors Je suis tout proche : Je réponds à l’appel de celui qui Me prie quand il Me prie.",
            de: "Und wenn dich Meine Diener nach Mir fragen, so bin Ich nahe; Ich erhöre den Ruf des Bittenden, wenn er Mich anruft.",
            zh: "如果我的仆人询问我的情状，你就告诉他们：我确是临近的，确是答应祈祷者的祈祷的。",
            ja: "わがしもべたちが、われについてあなたに問うならば、本当にわれは近くにいる。祈る者がわれに祈る時、その祈りに応える。"
        ),
        WidgetCuratedVerse(
            surahNumber: 2, ayahNumber: 286,
            reference: "Al-Baqarah · 2:286",
            arabic: "لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا",
            en: "Allah does not charge a soul except within its capacity.",
            id: "Allah tidak membebani seseorang melainkan sesuai dengan kesanggupannya.",
            nl: "Allah belast geen ziel boven haar vermogen.",
            fr: "Allah n’impose à aucune âme une charge supérieure à sa capacité.",
            de: "Allah erlegt keiner Seele mehr auf, als sie zu leisten vermag.",
            zh: "真主只依各人的能力而加以责成。",
            ja: "アッラーは誰にも、その能力以上のものを負わせられない。"
        ),
        WidgetCuratedVerse(
            surahNumber: 3, ayahNumber: 8,
            reference: "Ali 'Imran · 3:8",
            arabic: "رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا وَهَبْ لَنَا مِنْ لَدُنْكَ رَحْمَةً",
            en: "Our Lord, let not our hearts deviate after You have guided us and grant us from Yourself mercy.",
            id: "Ya Tuhan kami, janganlah Engkau condongkan hati kami kepada kesesatan setelah Engkau berikan petunjuk kepada kami, dan karuniakanlah kepada kami rahmat dari sisi-Mu.",
            nl: "Onze Heer, laat onze harten niet afwijken nadat U ons hebt geleid en schenk ons van Uw zijde barmhartigheid.",
            fr: "Seigneur ! Ne laisse pas dévier nos cœurs après que Tu nous aies guidés ; et accorde-nous Ta miséricorde.",
            de: "Unser Herr, lasse unsere Herzen nicht abschweifen, nachdem Du uns rechtgeleitet hast, und schenke uns von Dir aus Barmherzigkeit.",
            zh: "我们的主啊！求你在引导我们之后，不要使我们的心背离正道，求你把从你那里发出的慈恩赏赐我们。",
            ja: "主よ、私たちを導かれた後、私たちの心を逸らさないでください。そして御もとから私たちに慈悲をお授けください。"
        ),
        WidgetCuratedVerse(
            surahNumber: 13, ayahNumber: 28,
            reference: "Ar-Ra'd · 13:28",
            arabic: "أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ",
            en: "Unquestionably, by the remembrance of Allah hearts are assured.",
            id: "Ingatlah, hanya dengan mengingat Allah hati menjadi tenteram.",
            nl: "Weet dat door het gedenken van Allah de harten tot rust komen.",
            fr: "N’est-ce point par l’évocation d’Allah que se tranquillisent les cœurs ?",
            de: "Wahrlich, im Gedenken Allahs finden die Herzen Ruhe.",
            zh: "真的，一切心境因记忆真主而安静。",
            ja: "本当にアッラーを念じることで、心は安らぐのである。"
        ),
        WidgetCuratedVerse(
            surahNumber: 14, ayahNumber: 7,
            reference: "Ibrahim · 14:7",
            arabic: "لَئِنْ شَكَرْتُمْ لَأَزِيدَنَّكُمْ",
            en: "If you are grateful, I will surely increase you in favor.",
            id: "Sesungguhnya jika kamu bersyukur, niscaya Aku akan menambah nikmat kepadamu.",
            nl: "Als jullie dankbaar zijn, zal Ik jullie zeker vermeerderen.",
            fr: "Si vous êtes reconnaissants, très certainement J’augmenterai Mes bienfaits pour vous.",
            de: "Wenn ihr dankbar seid, werde Ich euch ganz gewiss noch mehr geben.",
            zh: "如果你们感谢，我誓必对你们恩上加恩。",
            ja: "もしあなたがたが感謝するなら、われは必ずあなたがたに恵みを増し加えよう。"
        ),
        WidgetCuratedVerse(
            surahNumber: 18, ayahNumber: 10,
            reference: "Al-Kahf · 18:10",
            arabic: "رَبَّنَا آتِنَا مِنْ لَدُنْكَ رَحْمَةً وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًا",
            en: "Our Lord, grant us from Yourself mercy and prepare for us from our affair right guidance.",
            id: "Ya Tuhan kami, berikanlah rahmat kepada kami dari sisi-Mu dan sempurnakanlah petunjuk yang lurus bagi kami dalam urusan kami.",
            nl: "Onze Heer, schenk ons van Uw zijde barmhartigheid en bereid voor ons rechte leiding in onze zaak.",
            fr: "À Toi notre Seigneur ! Accorde-nous une miséricorde venue de Toi et assure-nous la droiture dans tout ce qui nous concerne.",
            de: "Unser Herr, gib uns von Dir aus Barmherzigkeit und bereite uns in unserer Angelegenheit rechten Ausweg.",
            zh: "我们的主啊！求你从你那里赏赐我们慈恩，求你使我们的事业完全端正。",
            ja: "私たちの主よ、御もとから慈悲を授け、私たちの事柄に正しい導きをお与えください。"
        ),
        WidgetCuratedVerse(
            surahNumber: 20, ayahNumber: 25,
            reference: "Ta-Ha · 20:25-26",
            arabic: "رَبِّ اشْرَحْ لِي صَدْرِي ۝ وَيَسِّرْ لِي أَمْرِي",
            en: "My Lord, expand for me my breast and ease for me my task.",
            id: "Ya Tuhanku, lapangkanlah dadaku, dan mudahkanlah untukku urusanku.",
            nl: "Mijn Heer, verruim voor mij mijn borst en maak mijn taak gemakkelijk voor mij.",
            fr: "Seigneur, ouvre-moi ma poitrine et facilite ma mission.",
            de: "Mein Herr, weite mir meine Brust und erleichtere mir meine Aufgabe.",
            zh: "我的主啊！求你为我开阔我的胸襟，求你为我使我的事业顺利。",
            ja: "主よ、私の胸を広く開いてください。そして私の務めを容易にしてください。"
        ),
        WidgetCuratedVerse(
            surahNumber: 65, ayahNumber: 3,
            reference: "At-Talaq · 65:3",
            arabic: "وَمَنْ يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ",
            en: "And whoever relies upon Allah, then He is sufficient for him.",
            id: "Dan barangsiapa bertawakal kepada Allah, niscaya Allah akan mencukupkan keperluannya.",
            nl: "En wie op Allah vertrouwt, Hij is hem genoeg.",
            fr: "Et quiconque place sa confiance en Allah, Il lui suffit.",
            de: "Und wer auf Allah vertraut, für den ist Er sein Genüge.",
            zh: "凡信托真主者，真主必使他满足。",
            ja: "アッラーに信頼する者には、かれだけで十分である。"
        ),
        WidgetCuratedVerse(
            surahNumber: 94, ayahNumber: 5,
            reference: "Ash-Sharh · 94:5-6",
            arabic: "فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا",
            en: "For indeed, with hardship will be ease. Indeed, with hardship will be ease.",
            id: "Maka sesungguhnya beserta kesulitan ada kemudahan. Sesungguhnya beserta kesulitan itu ada kemudahan.",
            nl: "Voorwaar, met de moeilijkheid komt gemak. Voorwaar, met de moeilijkheid komt gemak.",
            fr: "À côté de la difficulté est, certes, une facilité ! À côté de la difficulté est, certes, une facilité !",
            de: "Gewiss, mit der Erschwernis ist Erleichterung, gewiss, mit der Erschwernis ist Erleichterung.",
            zh: "与艰难相伴的，确是容易；与艰难相伴的，确是容易。",
            ja: "本当に困難とともに安楽はある。本当に困難とともに安楽はある。"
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

    @ViewBuilder
    var backgroundCanvas: some View {
        let pair = canvasPair
        ZStack {
            LinearGradient(
                colors: [pair.top, pair.bottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [accent.opacity(isDark ? 0.17 : 0.10), .clear],
                center: .topTrailing,
                startRadius: 6,
                endRadius: 155
            )

            RadialGradient(
                colors: [gold.opacity(isDark ? 0.11 : 0.07), .clear],
                center: .bottomLeading,
                startRadius: 8,
                endRadius: 140
            )

            LinearGradient(
                colors: [
                    Color.white.opacity(isDark ? 0.055 : 0.52),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .center
            )
        }
    }

    /// Near-opaque self-contained sanctuary tint so Lock Screen banners remain crystal-clear over ANY bright, dark, or busy photo wallpaper.
    var lockScreenTint: Color {
        isDark
            ? canvasPair.bottom.opacity(0.97)
            : canvasPair.top.opacity(0.97)
    }

    @ViewBuilder
    var lockScreenSurface: some View {
        let pair = canvasPair
        ZStack {
            LinearGradient(
                colors: [
                    pair.top.opacity(0.97),
                    pair.bottom.opacity(0.98)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            LinearGradient(
                colors: [
                    isDark ? Color.white.opacity(0.06) : Color.white.opacity(0.65),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .center
            )
        }
    }

    var lockScreenPrimaryInk: Color {
        isDark
            ? Color.white
            : Color(red: 0.05, green: 0.065, blue: 0.095)
    }

    var lockScreenSecondaryInk: Color {
        isDark
            ? Color(red: 0.85, green: 0.87, blue: 0.90)
            : Color(red: 0.20, green: 0.23, blue: 0.28)
    }

    var lockScreenAccent: Color {
        switch (themeRaw, isDark) {
        case ("madinah", false), ("jumuah", false), ("eid", false):
            return Color(red: 0.04, green: 0.42, blue: 0.31)
        case ("madinah", true), ("jumuah", true), ("eid", true):
            return Color(red: 0.42, green: 0.92, blue: 0.70)
        case ("linen", false):
            return Color(red: 0.58, green: 0.24, blue: 0.14)
        case ("linen", true):
            return Color(red: 0.98, green: 0.72, blue: 0.56)
        case ("ink", false):
            return Color(red: 0.09, green: 0.30, blue: 0.56)
        case ("ink", true):
            return Color(red: 0.68, green: 0.86, blue: 1.0)
        case ("sage", false):
            return Color(red: 0.08, green: 0.42, blue: 0.32)
        case ("sage", true):
            return Color(red: 0.48, green: 0.90, blue: 0.72)
        case ("mist", false):
            return Color(red: 0.07, green: 0.36, blue: 0.60)
        case ("mist", true):
            return Color(red: 0.54, green: 0.84, blue: 1.0)
        case ("dusk", false):
            return Color(red: 0.34, green: 0.20, blue: 0.58)
        case ("dusk", true):
            return Color(red: 0.80, green: 0.70, blue: 1.0)
        case ("dune", false), ("ramadan", false):
            return Color(red: 0.54, green: 0.32, blue: 0.04)
        case ("dune", true), ("ramadan", true):
            return Color(red: 0.99, green: 0.82, blue: 0.42)
        case (_, true):
            return Color(red: 0.56, green: 0.80, blue: 1.0)
        default:
            return Color(red: 0.09, green: 0.31, blue: 0.56)
        }
    }

    var lockScreenGold: Color {
        isDark
            ? Color(red: 0.99, green: 0.84, blue: 0.46)
            : Color(red: 0.52, green: 0.32, blue: 0.03)
    }

    var lockScreenEmerald: Color {
        isDark
            ? Color(red: 0.40, green: 0.92, blue: 0.68)
            : Color(red: 0.04, green: 0.44, blue: 0.30)
    }

    var lockScreenPillFill: Color {
        isDark ? Color.white.opacity(0.13) : Color.black.opacity(0.065)
    }

    var lockScreenPillBorder: Color {
        isDark ? Color.white.opacity(0.22) : Color.black.opacity(0.14)
    }

    var elevatedFill: Color {
        isDark ? Color.white.opacity(0.088) : Color.white.opacity(0.66)
    }

    var subtlePillFill: Color {
        isDark ? Color.white.opacity(0.075) : Color.black.opacity(0.045)
    }

    var onAccentInk: Color {
        isDark ? Color(red: 0.06, green: 0.08, blue: 0.10) : Color.white
    }

    var primaryInk: Color {
        isDark
            ? Color(red: 0.97, green: 0.96, blue: 0.94)
            : Color(red: 0.08, green: 0.095, blue: 0.120)
    }

    var secondaryInk: Color {
        isDark
            ? Color(red: 0.76, green: 0.78, blue: 0.82)
            : Color(red: 0.30, green: 0.33, blue: 0.37)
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

    /// Vivid high-luminance accent calibrated specifically for the pure-black `#000000` OLED Dynamic Island hardware pill.
    var islandAccent: Color {
        switch themeRaw {
        case "madinah", "jumuah", "eid":
            return Color(red: 0.44, green: 0.94, blue: 0.72)
        case "linen":
            return Color(red: 0.99, green: 0.74, blue: 0.58)
        case "ink":
            return Color(red: 0.70, green: 0.87, blue: 1.0)
        case "sage":
            return Color(red: 0.50, green: 0.92, blue: 0.74)
        case "mist":
            return Color(red: 0.56, green: 0.86, blue: 1.0)
        case "dusk":
            return Color(red: 0.82, green: 0.72, blue: 1.0)
        case "dune", "ramadan":
            return Color(red: 1.0, green: 0.84, blue: 0.44)
        default:
            return Color(red: 0.58, green: 0.82, blue: 1.0)
        }
    }

    var gold: Color {
        isDark
            ? Color(red: 0.96, green: 0.80, blue: 0.46)
            : Color(red: 0.58, green: 0.38, blue: 0.06)
    }

    var islandGold: Color {
        Color(red: 0.99, green: 0.85, blue: 0.48)
    }

    var islandEmerald: Color {
        Color(red: 0.42, green: 0.94, blue: 0.70)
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
        let isDark = (colorScheme == .dark)
        let p = WidgetSurfacePalette(isDark: isDark)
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
                        .font(.system(size: 11, weight: .bold))
                    Text("\(snap.nextPrayer.kind.title(for: lang)) · \(snap.formattedTime(snap.nextPrayer.time))")
                        .font(.system(size: 13, weight: .bold).monospacedDigit())
                }
                .foregroundStyle(.primary)
                .widgetAccentable()

                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 12.5, weight: .bold).monospacedDigit())
                    .contentTransition(.numericText(countsDown: true))
                    .foregroundStyle(.primary.opacity(0.92))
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
                        Text(AppLanguage.m(entry.language, en: "Time remaining", id: "Sisa waktu menuju adzan", nl: "Resterende tijd", fr: "Temps restant", de: "Verbleibende Zeit", zh: "距离礼拜剩余时间", ja: "礼拝までの残り時間"))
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
            .containerBackground(for: .widget) { p.backgroundCanvas }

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
            .containerBackground(for: .widget) { p.backgroundCanvas }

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
            .containerBackground(for: .widget) { p.backgroundCanvas }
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

    private static let wheelPhrases: [(arabic: String, latin: String)] = [
        ("سُبْحَانَ اللَّهِ", "SubhanAllah"),
        ("الْحَمْدُ لِلَّهِ", "Alhamdulillah"),
        ("اللَّهُ أَكْبَرُ", "Allahu Akbar"),
        ("أَسْتَغْفِرُ اللَّهَ", "Astaghfirullah"),
        ("لَا إِلَٰهَ إِلَّا اللَّهُ", "La ilaha illa Allah"),
        ("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", "SubhanAllahi wa bihamdih"),
        ("سُبْحَانَ اللَّهِ الْعَظِيمِ", "SubhanAllahil 'Azhim"),
        ("لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ", "La hawla wa la quwwata"),
        ("اللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ", "Allahumma salli 'ala Muhammad"),
        ("حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ", "HasbunAllahu wa ni'mal Wakil")
    ]

    private var phrase: (arabic: String, latin: String) {
        let list = Self.wheelPhrases
        let idx = abs(entry.phraseOverrideIndex) % list.count
        return list[idx]
    }

    var body: some View {
        let isDark = (colorScheme == .dark)
        let p = WidgetSurfacePalette(isDark: isDark)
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
                                .background(p.subtlePillFill, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer(minLength: 0)

                    Text(phrase.arabic)
                        .font(.custom("AmiriQuran-Regular", size: 21))
                        .foregroundStyle(p.primaryInk)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.vertical, 2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    let totalLabel = AppLanguage.m(entry.language, en: "Total", id: "Total", nl: "Totaal", fr: "Total", de: "Gesamt", zh: "累计", ja: "合計")
                    Text("\(inCycle) / \(entry.cycle) · \(totalLabel) \(entry.count)")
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
            .containerBackground(for: .widget) { p.backgroundCanvas }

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
                            .background(p.subtlePillFill, in: Circle())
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
                            .foregroundStyle(p.primaryInk.opacity(0.92))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
            .containerBackground(for: .widget) { p.backgroundCanvas }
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
        let lang = entry.language
        let isLarge = (family == .systemLarge)
        let link = URL(string: "alquran://ayah/\(entry.verse.surahNumber)/\(entry.verse.ayahNumber)")

        VStack(alignment: .leading, spacing: isLarge ? 12 : 0) {
            HStack(spacing: 7) {
                Image(systemName: "quote.opening")
                    .font(.system(size: isLarge ? 11 : 9.5, weight: .bold))
                    .foregroundStyle(p.accent)
                    .frame(width: isLarge ? 24 : 21, height: isLarge ? 24 : 21)
                    .background(p.accent.opacity(colorScheme == .dark ? 0.18 : 0.11), in: Circle())

                Text(AppLanguage.m(lang, en: "Daily Verse", id: "Ayat Hari Ini", nl: "Vers van de dag", fr: "Verset du jour", de: "Vers des Tages", zh: "每日经文", ja: "今日の聖句"))
                    .font(.system(size: isLarge ? 12.5 : 10.5, weight: .semibold))
                    .foregroundStyle(p.secondaryInk)
                Spacer()
                Text("QS. \(entry.verse.reference)")
                    .font(.system(size: isLarge ? 11.5 : 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(p.accent)
                    .widgetAccentable()
                    .lineLimit(1)
                Button(intent: CycleWidgetDailyVerseIntent()) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(p.accent)
                        .frame(width: 23, height: 23)
                        .background(p.subtlePillFill, in: Circle())
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 4)

            VStack(alignment: .leading, spacing: isLarge ? 10 : 5) {
                Text(entry.verse.arabic)
                    .font(.custom("AmiriQuran-Regular", size: isLarge ? 25 : 18))
                    .foregroundStyle(p.primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(isLarge ? 7 : 2.5)
                    .lineLimit(isLarge ? 5 : 2)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(entry.verse.translation(for: lang))
                    .font(.system(size: isLarge ? 14 : 11.5))
                    .foregroundStyle(p.secondaryInk)
                    .lineSpacing(isLarge ? 4 : 1.8)
                    .lineLimit(isLarge ? 5 : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 2)

            if isLarge {
                HStack {
                    Text(AppLanguage.m(lang, en: "Tap verse to open in Al-Qur'an", id: "Ketuk ayat untuk membuka mushaf", nl: "Tik op vers om in Al-Qur'an te openen", fr: "Touchez le verset pour l’ouvrir", de: "Vers antippen, um im Mushaf zu öffnen", zh: "轻点经文在古兰经中打开", ja: "タップしてムスハフで開く"))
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
        .containerBackground(for: .widget) { p.backgroundCanvas }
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
        let lang = entry.language
        let verseLabel = AppLanguage.m(lang, en: "Verse", id: "Ayat", nl: "Vers", fr: "Verset", de: "Vers", zh: "第", ja: "節")
        let pageLabel = AppLanguage.m(lang, en: "p.", id: "hal", nl: "p.", fr: "p.", de: "S.", zh: "页", ja: "頁")
        let pct = Int((min(1.0, Double(entry.allTimePages) / 604.0) * 100.0).rounded())
        let dailyFrac = min(1.0, Double(entry.todayPages) / Double(max(1, entry.dailyGoal)))

        switch family {
        case .accessoryCircular:
            Gauge(value: dailyFrac) {
                Text(AppLanguage.m(lang, en: "PG", id: "HAL", nl: "PG", fr: "PG", de: "S.", zh: "页", ja: "頁")).font(.system(size: 8))
            } currentValueLabel: {
                Text("\(entry.todayPages)").font(.system(size: 16, weight: .bold).monospacedDigit())
            }
            .gaugeStyle(.accessoryCircular)
            .widgetAccentable()
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(.clear, for: .widget)

        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2.5) {
                Text(entry.surahName)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(.primary)
                Text("\(verseLabel) \(entry.ayahNumber) · \(pageLabel) \(entry.pageNumber)")
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.primary.opacity(0.90))
                ProgressView(value: dailyFrac)
                    .progressViewStyle(.linear)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(.clear, for: .widget)

        case .systemMedium:
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(AppLanguage.m(lang, en: "Last Read", id: "Terakhir Dibaca", nl: "Laatst gelezen", fr: "Dernière lecture", de: "Zuletzt gelesen", zh: "上次阅读", ja: "前回の続き"))
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(p.secondaryInk)
                    Text(entry.surahName)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(p.primaryInk)
                        .lineLimit(1)
                    Text("\(verseLabel) \(entry.ayahNumber) · \(pageLabel) \(entry.pageNumber)")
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
                        Text(AppLanguage.m(lang, en: "+1 Page", id: "+1 Hal", nl: "+1 Pag.", fr: "+1 Page", de: "+1 Seite", zh: "+1 页", ja: "+1 頁"))
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(p.onAccentInk)
                            .padding(.horizontal, 12)
                            .frame(height: 26)
                            .background(p.accent, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(for: .widget) { p.backgroundCanvas }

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
                            .padding(.horizontal, 7.5)
                            .frame(height: 21)
                            .background(p.subtlePillFill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 2)

                Text(entry.surahName)
                    .font(.system(size: 16, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(p.primaryInk)
                    .lineLimit(1)

                Text("\(verseLabel) \(entry.ayahNumber) · \(pageLabel) \(entry.pageNumber)")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(p.secondaryInk)

                let pgTodayLabel = AppLanguage.m(lang, en: "pg today", id: "hal hari ini", nl: "p. vandaag", fr: "p. auj.", de: "S. heute", zh: "今日页", ja: "今日の頁")
                Text("\(entry.todayPages)/\(entry.dailyGoal) \(pgTodayLabel) · \(pct)%")
                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                    .foregroundStyle(p.gold)
                    .contentTransition(.numericText())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(for: .widget) { p.backgroundCanvas }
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

    private let obligatoryPrayers: [PrayerKind] = [.fajr, .dhuhr, .asr, .maghrib, .isha]

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let lang = entry.language
        let doneCount = obligatoryPrayers.filter { entry.completed.contains($0.rawValue) }.count

        VStack(alignment: .leading, spacing: 11) {
            HStack {
                VStack(alignment: .leading, spacing: 1.5) {
                    Text(AppLanguage.m(lang, en: "Daily Worship", id: "Ibadah Harian", nl: "Dagelijkse aanbidding", fr: "Adoration quotidienne", de: "Täglicher Gottesdienst", zh: "每日功修", ja: "日々の礼拝記録"))
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(p.primaryInk)
                    Text("\(doneCount)/5 " + AppLanguage.m(lang, en: "prayers completed", id: "sholat tercatat", nl: "gebeden voltooid", fr: "prières accomplies", de: "Gebete verrichtet", zh: "番礼拜已记录", ja: "回の礼拝を記録"))
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                }
                Spacer()
                Button(intent: ToggleWidgetFastingIntent()) {
                    HStack(spacing: 5) {
                        Image(systemName: entry.fastedToday ? "checkmark.circle.fill" : "moon.stars")
                            .font(.system(size: 11.5, weight: .bold))
                        Text(
                            entry.isRamadan
                                ? AppLanguage.m(lang, en: "Ramadan", id: "Ramadhan", nl: "Ramadan", fr: "Ramadan", de: "Ramadan", zh: "斋月", ja: "ラマダン")
                                : AppLanguage.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食")
                        )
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
                ForEach(obligatoryPrayers) { pKind in
                    let isDone = entry.completed.contains(pKind.rawValue)
                    Button(intent: ToggleWidgetPrayerIntent(prayerID: pKind.rawValue)) {
                        VStack(spacing: 5) {
                            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(isDone ? p.emerald : p.secondaryInk.opacity(0.55))
                            Text(pKind.title(for: lang))
                                .font(.system(size: 10, weight: isDone ? .bold : .medium))
                                .foregroundStyle(isDone ? p.primaryInk : p.secondaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(
                            isDone ? p.emerald.opacity(colorScheme == .dark ? 0.22 : 0.13) : p.elevatedFill,
                            in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .strokeBorder(isDone ? p.emerald.opacity(0.30) : p.hairline, lineWidth: 0.7)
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
            .foregroundStyle(p.secondaryInk.opacity(0.84))
        }
        .widgetURL(URL(string: "alquran://prayer"))
        .containerBackground(for: .widget) { p.backgroundCanvas }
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
        let hint: String? = {
            if weekday == 6 { return AppLanguage.m(lang, en: "Jumu'ah · Al-Kahf", id: "Jum'at · Al-Kahfi", nl: "Jumu'ah · Al-Kahf", fr: "Joumou'a · Al-Kahf", de: "Jumu'ah · Al-Kahf", zh: "主麻日 · 山洞章", ja: "金曜 · 洞窟章") }
            if (13...15).contains(info.day) { return AppLanguage.m(lang, en: "Ayyamul Bidh Fast", id: "Puasa Ayyamul Bidh", nl: "Ayyamul Bidh-vasten", fr: "Jeûne des Jours Blancs", de: "Ayyamul-Bidh-Fasten", zh: "白昼三日斋", ja: "アイヤームル・ビード") }
            if weekday == 2 || weekday == 5 { return AppLanguage.m(lang, en: "Sunnah Fast Day", id: "Hari Puasa Sunnah", nl: "Sunnah-vastendag", fr: "Jour de jeûne sounnah", de: "Sunnah-Fastentag", zh: "圣行斋戒日", ja: "スンナ断食日") }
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
            .containerBackground(for: .widget) { p.backgroundCanvas }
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
    let title: (AppLanguage) -> String
    let arabic: String
    let meaning: (AppLanguage) -> String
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
            title: { AppLanguage.m($0, en: "Morning & Evening", id: "Dzikir Pagi & Petang", nl: "Ochtend & Avond", fr: "Matin & Soir", de: "Morgen & Abend", zh: "早晚赞念", ja: "朝夕のズィクル") },
            arabic: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
            meaning: { AppLanguage.m($0, en: "Glory is to Allah and praise is to Him.", id: "Mahasuci Allah dan segala puji bagi-Nya.", nl: "Glorie zij aan Allah en alle lof behoort Hem toe.", fr: "Gloire et pureté à Allah, et à Lui la louange.", de: "Preis sei Allah und alles Lob gebührt Ihm.", zh: "赞主超绝万物，一切赞颂全归真主。", ja: "アッラーに栄光と称賛あれ。") },
            target: 3
        ),
        AdhkarWidgetCardItem(
            title: { AppLanguage.m($0, en: "Remembrance", id: "Dzikir Harian", nl: "Dagelijks gedenken", fr: "Rappel quotidien", de: "Tägliches Gedenken", zh: "日常赞念", ja: "日々のズィクル") },
            arabic: "سُبْحَانَ اللَّهِ الْعَظِيمِ",
            meaning: { AppLanguage.m($0, en: "Glory is to Allah, the Most Great.", id: "Mahasuci Allah Yang Maha Agung.", nl: "Glorie zij aan Allah, de Almachtige.", fr: "Gloire à Allah, l’Immense.", de: "Preis sei Allah, dem Allgewaltigen.", zh: "赞颂伟大的真主超绝万物。", ja: "至大なるアッラーに栄光あれ。") },
            target: 3
        ),
        AdhkarWidgetCardItem(
            title: { AppLanguage.m($0, en: "Seeking Forgiveness", id: "Istighfar", nl: "Vergeving vragen", fr: "Demande de pardon", de: "Bitte um Vergebung", zh: "求恕词", ja: "イスティグファール") },
            arabic: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ",
            meaning: { AppLanguage.m($0, en: "I seek Allah's forgiveness and turn to Him.", id: "Aku memohon ampun kepada Allah dan bertaubat kepada-Nya.", nl: "Ik vraag Allah om vergeving en keer mij berouwvol tot Hem.", fr: "Je demande pardon à Allah et je me repens à Lui.", de: "Ich bitte Allah um Vergebung und wende mich Ihm reuig zu.", zh: "我向真主求饶并向他悔罪。", ja: "アッラーに赦しを求め、かれに悔い改めます。") },
            target: 3
        ),
        AdhkarWidgetCardItem(
            title: { AppLanguage.m($0, en: "Reliance", id: "Tawakkal", nl: "Vertrouwen op Allah", fr: "Confiance en Allah", de: "Gottvertrauen", zh: "托靠真主", ja: "タワックル") },
            arabic: "حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ",
            meaning: { AppLanguage.m($0, en: "Sufficient for me is Allah; there is no deity except Him.", id: "Cukuplah Allah bagiku; tiada Tuhan selain Dia.", nl: "Allah volstaat voor mij; er is geen god dan Hij.", fr: "Allah me suffit ; il n’y a de divinité que Lui.", de: "Allah genügt mir; es gibt keinen Gott außer Ihm.", zh: "真主是使我满足的，除他外绝无应受崇拜的。", ja: "アッラーだけで私には十分である。かれの他に神はない。") },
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
        let lang = entry.language
        let list = AdhkarWidgetProvider.items
        let item = list[entry.itemIndex % list.count]

        if family == .systemMedium {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.title(lang))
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
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(item.meaning(lang))
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.secondaryInk)
                    .lineLimit(1)

                Button(intent: CountWidgetAdhkarIntent()) {
                    HStack {
                        Image(systemName: "hand.tap")
                            .font(.system(size: 11, weight: .semibold))
                        Text(AppLanguage.m(lang, en: "Tap to Count Dhikr", id: "Ketuk Hitung Dzikir", nl: "Tik om Dhikr te tellen", fr: "Toucher pour compter", de: "Tippen zum Zählen", zh: "轻点记录赞念", ja: "タップしてカウント"))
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
            .containerBackground(for: .widget) { p.backgroundCanvas }
        } else {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(AppLanguage.m(lang, en: "Adhkar", id: "Dzikir", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "赞念", ja: "ズィクル"))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(p.emerald)
                    Spacer()
                    Text("\(entry.itemIndex + 1)/\(list.count)")
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                }

                Spacer(minLength: 0)

                Text(item.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 17))
                    .foregroundStyle(p.primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Spacer(minLength: 0)

                Button(intent: CountWidgetAdhkarIntent()) {
                    HStack {
                        Text(AppLanguage.m(lang, en: "Count", id: "Hitung", nl: "Tel", fr: "Compter", de: "Zählen", zh: "计数", ja: "数える"))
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
            .containerBackground(for: .widget) { p.backgroundCanvas }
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

// MARK: - 8. Theme-Aware, Wallpaper-Proof High-Contrast Dynamic Island + Lock Screen Live Activities

private struct LockScreenPrayerLiveActivityBanner: View {
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let state: QuranPrayerActivityAttributes.ContentState
    let cityName: String

    var body: some View {
        // Adapt to Lock Screen Light/Dark mode AND force luminous dark-palette inks on Always-On Display (where iOS forces a black background)!
        let isDark = isLuminanceReduced || (systemScheme == .dark)
        let p = WidgetSurfacePalette(isDark: isDark, themeRaw: state.themeRaw)
        let primaryInk = p.lockScreenPrimaryInk
        let secondaryInk = p.lockScreenSecondaryInk
        let accent = p.lockScreenAccent
        let gold = p.lockScreenGold
        let emerald = p.lockScreenEmerald
        let window = min(state.windowStart, state.targetTime)...max(state.windowStart.addingTimeInterval(1), state.targetTime)

        VStack(alignment: .leading, spacing: 11) {
            // Row 1: Next Prayer Identity + Live Countdown
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: state.prayerSystemIcon)
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(width: 34, height: 34)
                    .background(accent.opacity(isDark ? 0.22 : 0.14), in: Circle())
                    .overlay(Circle().strokeBorder(accent.opacity(0.36), lineWidth: 0.9))

                VStack(alignment: .leading, spacing: 1.5) {
                    HStack(spacing: 6) {
                        Text(state.prayerName)
                            .font(.system(size: 16.5, weight: .bold))
                            .tracking(-0.2)
                            .foregroundStyle(primaryInk)
                        Text(state.prayerArabic)
                            .font(.custom("AmiriQuran-Regular", size: 15.5))
                            .foregroundStyle(gold)
                    }
                    Text("\(cityName) · \(state.hijriDateText)")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(state.formattedTargetTime)
                        .font(.system(size: 18.5, weight: .bold).monospacedDigit())
                        .tracking(-0.4)
                        .foregroundStyle(primaryInk)
                    Text(timerInterval: window, countsDown: true)
                        .font(.system(size: 12, weight: .bold).monospacedDigit())
                        .foregroundStyle(accent)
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
                                            ? emerald
                                            : (slot.isNext ? accent : secondaryInk.opacity(0.85))
                                    )
                                Text(slot.shortLabel)
                                    .font(.system(size: 10, weight: (slot.isNext || slot.isCompleted) ? .bold : .semibold))
                                    .foregroundStyle(slot.isNext ? accent : primaryInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 27)
                            .background(
                                slot.isCompleted
                                    ? emerald.opacity(isDark ? 0.22 : 0.15)
                                    : (slot.isNext ? accent.opacity(isDark ? 0.24 : 0.15) : p.lockScreenPillFill),
                                in: Capsule(style: .continuous)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(
                                        slot.isCompleted
                                            ? emerald.opacity(0.46)
                                            : (slot.isNext ? accent.opacity(0.48) : p.lockScreenPillBorder),
                                        lineWidth: 0.85
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .invalidatableContent()
                    }
                } else {
                    Text(state.scheduleLine)
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(secondaryInk)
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
                    .foregroundStyle(gold)
                    .padding(.horizontal, 8.5)
                    .frame(height: 27)
                    .background(gold.opacity(isDark ? 0.22 : 0.15), in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(gold.opacity(0.44), lineWidth: 0.85)
                    )
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 12.5)
        .background {
            if !isLuminanceReduced {
                p.lockScreenSurface
            }
        }
        .activityBackgroundTint(isLuminanceReduced ? Color.black : p.lockScreenTint)
        .activitySystemActionForegroundColor(accent)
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
            let emerald = p.islandEmerald

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 7) {
                        Image(systemName: state.prayerSystemIcon)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(accent)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(state.prayerName)
                                .font(.system(size: 14.5, weight: .bold))
                                .foregroundStyle(.white)
                            Text(context.attributes.cityName)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.86))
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
                            .font(.system(size: 11.5, weight: .bold).monospacedDigit())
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
                                                .foregroundStyle(slot.isCompleted ? emerald : (slot.isNext ? accent : .white.opacity(0.78)))
                                            Text(slot.shortLabel)
                                                .font(.system(size: 9.5, weight: (slot.isNext || slot.isCompleted) ? .bold : .semibold))
                                                .foregroundStyle(.white.opacity(slot.isNext || slot.isCompleted ? 1.0 : 0.90))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.72)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 24)
                                        .background(
                                            slot.isCompleted
                                                ? emerald.opacity(0.26)
                                                : (slot.isNext ? accent.opacity(0.28) : Color.white.opacity(0.14)),
                                            in: Capsule(style: .continuous)
                                        )
                                        .overlay(
                                            Capsule(style: .continuous)
                                                .strokeBorder(
                                                    slot.isCompleted
                                                        ? emerald.opacity(0.50)
                                                        : (slot.isNext ? accent.opacity(0.52) : Color.white.opacity(0.20)),
                                                    lineWidth: 0.75
                                                )
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        let diLang = AppLanguage(rawValue: context.attributes.languageRaw) ?? .english
                        HStack(spacing: 6) {
                            Button(intent: LogWidgetPageReadIntent()) {
                                HStack(spacing: 3.5) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 10, weight: .bold))
                                    Text("\(state.readPagesTodayCount)/\(max(1, state.dailyPageGoal)) \(AppLanguage.m(diLang, en: "pages", id: "hal", nl: "pag", fr: "p.", de: "S.", zh: "页", ja: "頁"))")
                                        .font(.system(size: 10, weight: .bold).monospacedDigit())
                                }
                                .foregroundStyle(gold)
                                .padding(.horizontal, 9)
                                .frame(height: 22)
                                .background(gold.opacity(0.22), in: Capsule())
                                .overlay(Capsule().strokeBorder(gold.opacity(0.42), lineWidth: 0.75))
                            }
                            .buttonStyle(.plain)

                            Button(intent: ToggleWidgetFastingIntent()) {
                                HStack(spacing: 3.5) {
                                    Image(systemName: state.fastedToday ? "checkmark.circle.fill" : "moon.stars")
                                        .font(.system(size: 9.5, weight: .bold))
                                    Text(AppLanguage.m(diLang, en: "Fast", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食"))
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .foregroundStyle(state.fastedToday ? emerald : accent)
                                .padding(.horizontal, 9)
                                .frame(height: 22)
                                .background((state.fastedToday ? emerald : accent).opacity(0.22), in: Capsule())
                                .overlay(Capsule().strokeBorder((state.fastedToday ? emerald : accent).opacity(0.42), lineWidth: 0.75))
                            }
                            .buttonStyle(.plain)

                            Spacer(minLength: 0)

                            Text("\(state.completedObligatoryCount)/5")
                                .font(.system(size: 11, weight: .bold).monospacedDigit())
                                .foregroundStyle(emerald)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.top, 3)
                }
            } compactLeading: {
                HStack(spacing: 5) {
                    Image(systemName: state.prayerSystemIcon)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(accent)
                        .frame(width: 20, height: 20)
                        .background(accent.opacity(0.24), in: Circle())
                    Text(state.prayerName)
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
            } compactTrailing: {
                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                    .foregroundStyle(accent)
                    .frame(maxWidth: 56)
                    .multilineTextAlignment(.trailing)
            } minimal: {
                ZStack {
                    Circle()
                        .fill(accent.opacity(0.18))
                    Circle()
                        .strokeBorder(accent.opacity(0.55), lineWidth: 1.4)
                    Image(systemName: state.prayerSystemIcon)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(accent)
                }
                .frame(width: 22, height: 22)
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .keylineTint(accent)
        }
    }
}

private struct LockScreenRecitationLiveActivityBanner: View {
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let state: QuranRecitationActivityAttributes.ContentState

    var body: some View {
        let s = state
        // Adapt to Lock Screen Light/Dark mode AND force luminous dark-palette inks on Always-On Display!
        let isDark = isLuminanceReduced || (systemScheme == .dark)
        let p = WidgetSurfacePalette(isDark: isDark, themeRaw: s.themeRaw)
        let primaryInk = p.lockScreenPrimaryInk
        let secondaryInk = p.lockScreenSecondaryInk
        let accent = p.lockScreenAccent
        let gold = p.lockScreenGold
        let frac = Double(min(s.ayahNumber, max(1, s.totalAyahs))) / Double(max(1, s.totalAyahs))

        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 11) {
                ZStack {
                    Circle()
                        .fill(accent.opacity(isDark ? 0.22 : 0.14))
                        .frame(width: 36, height: 36)
                        .overlay(Circle().strokeBorder(accent.opacity(0.36), lineWidth: 0.9))
                    Image(systemName: s.isPlaying ? "waveform" : "pause.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(accent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("\(s.surahName) · \(s.ayahNumber)")
                            .font(.system(size: 15.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(primaryInk)
                        if !s.surahArabic.isEmpty {
                            Text(s.surahArabic)
                                .font(.custom("AmiriQuran-Regular", size: 15.5))
                                .foregroundStyle(gold)
                        }
                    }
                    Text("\(s.reciterShortName) · Juz \(s.juzNumber) · Hal. \(s.pageNumber)")
                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(secondaryInk)
                        .lineLimit(1)
                }

                Spacer()

                Text("\(s.ayahNumber)/\(s.totalAyahs)")
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(accent)
                    .padding(.horizontal, 8.5)
                    .frame(height: 24)
                    .background(accent.opacity(isDark ? 0.20 : 0.13), in: Capsule())
                    .overlay(Capsule().strokeBorder(accent.opacity(0.38), lineWidth: 0.8))
            }

            if !s.ayahArabicSnippet.isEmpty {
                Text(s.ayahArabicSnippet)
                    .font(.custom("AmiriQuran-Regular", size: 18))
                    .foregroundStyle(primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            if !s.ayahTranslationSnippet.isEmpty {
                Text(s.ayahTranslationSnippet)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(secondaryInk)
                    .lineLimit(1)
            }

            ProgressView(value: frac)
                .tint(accent)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12.5)
        .background {
            if !isLuminanceReduced {
                p.lockScreenSurface
            }
        }
        .activityBackgroundTint(isLuminanceReduced ? Color.black : p.lockScreenTint)
        .activitySystemActionForegroundColor(accent)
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
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.86))
                                .lineLimit(1)
                        }
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 1) {
                        if !s.surahArabic.isEmpty {
                            Text(s.surahArabic)
                                .font(.custom("AmiriQuran-Regular", size: 15.5))
                                .foregroundStyle(gold)
                        }
                        Text("\(s.ayahNumber) / \(s.totalAyahs)")
                            .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.94))
                    }
                    .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        if !s.ayahArabicSnippet.isEmpty {
                            Text(s.ayahArabicSnippet)
                                .font(.custom("AmiriQuran-Regular", size: 16.5))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.trailing)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        ProgressView(value: frac)
                            .tint(accent)
                        HStack {
                            Text("QS \(s.surahNumber):\(s.ayahNumber)")
                            Spacer()
                            Text("Juz \(s.juzNumber) · Hal. \(s.pageNumber)")
                        }
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.86))
                    }
                    .padding(.horizontal, 6)
                    .padding(.top, 2)
                }
            } compactLeading: {
                Image(systemName: s.isPlaying ? "waveform" : "pause.fill")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(width: 20, height: 20)
                    .background(accent.opacity(0.24), in: Circle())
            } compactTrailing: {
                Text("\(s.surahNumber):\(s.ayahNumber)")
                    .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6.5)
                    .frame(height: 20)
                    .background(accent.opacity(0.26), in: Capsule())
                    .overlay(Capsule().strokeBorder(accent.opacity(0.50), lineWidth: 0.75))
            } minimal: {
                ZStack {
                    Circle()
                        .fill(accent.opacity(0.18))
                    Circle()
                        .strokeBorder(accent.opacity(0.55), lineWidth: 1.4)
                    Image(systemName: "waveform")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(accent)
                }
                .frame(width: 22, height: 22)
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
