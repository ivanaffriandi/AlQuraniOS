import WidgetKit
import SwiftUI
import CoreGraphics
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

    static func hijriYearLabel(_ l: AppLanguage, _ year: Int) -> String {
        m(l, en: "\(year) AH", id: "\(year) H", nl: "\(year) H", fr: "\(year) H", de: "\(year) H", zh: "伊历 \(year)", ja: "ヒジュラ暦 \(year)")
    }

    static func juzLabel(_ l: AppLanguage, _ juz: Int) -> String {
        m(l, en: "Juz \(juz)", id: "Juz \(juz)", nl: "Juz \(juz)", fr: "Juz \(juz)", de: "Juz \(juz)", zh: "第 \(juz) 卷", ja: "ジュズ \(juz)")
    }

    static func pageLabel(_ l: AppLanguage, _ page: Int) -> String {
        m(l, en: "p. \(page)", id: "hal. \(page)", nl: "p. \(page)", fr: "p. \(page)", de: "S. \(page)", zh: "第 \(page) 页", ja: "\(page)頁")
    }

    static func imsakWord(_ l: AppLanguage) -> String {
        m(l, en: "Imsak", id: "Imsak", nl: "Imsak", fr: "Imsak", de: "Imsak", zh: "封斋", ja: "イムサック")
    }

    static func maghribWord(_ l: AppLanguage) -> String {
        m(l, en: "Maghrib", id: "Maghrib", nl: "Maghrib", fr: "Maghrib", de: "Maghrib", zh: "昏礼", ja: "マグリブ")
    }
}

// MARK: - Shared Widget Storage Helper (App Group & Standard Defaults)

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

// MARK: - Interactive Widget App Intents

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
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranMinimalVerseWidget")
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
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranMinimalPrayerWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranWorshipTrackerWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranLunarStreakWidget")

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
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranLunarStreakWidget")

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
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranLunarStreakWidget")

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
    let surahName: String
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
            surahName: "Al-Baqarah",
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
            surahName: "Al-Baqarah",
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
            surahName: "Al-Baqarah",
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
            surahName: "Ali 'Imran",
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
            surahName: "Ar-Ra'd",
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
            surahName: "Ibrahim",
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
            surahName: "Al-Kahf",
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
            surahName: "Ta-Ha",
            reference: "Ta-Ha · 20:25–26",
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
            surahName: "At-Talaq",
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
            surahName: "Ash-Sharh",
            reference: "Ash-Sharh · 94:5–6",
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
        if let rawStd = UserDefaults.standard.string(forKey: "quran.language"), let parsedStd = AppLanguage(rawValue: rawStd) {
            return parsedStd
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
        let dayNum = comps.day ?? 1
        let yearNum = comps.year ?? 1448

        let fm = DateFormatter()
        fm.calendar = cal
        fm.locale = Locale(identifier: lang.localeIdentifier)
        fm.dateFormat = "MMMM"
        let mName = fm.string(from: shifted)

        let fmShort = DateFormatter()
        fmShort.calendar = cal
        fmShort.locale = Locale(identifier: lang.localeIdentifier)
        fmShort.dateFormat = "MMM"
        let mShort = fmShort.string(from: shifted)

        let full: String = {
            switch lang {
            case .english:
                return "\(dayNum) \(mShort) \(yearNum) AH"
            case .chinese:
                return "伊历 \(yearNum)年 \(mShort)\(dayNum)日"
            case .japanese:
                return "ヒジュラ暦 \(yearNum)年 \(mShort)\(dayNum)日"
            default:
                return "\(dayNum) \(mShort) \(yearNum) H"
            }
        }()

        return (full, mName, dayNum, yearNum)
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

// MARK: - Apple First-Party Surface & Living Celestial Atmosphere System (0% Battery Drain!)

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
                return (Color(red: 0.058, green: 0.092, blue: 0.080), Color(red: 0.036, green: 0.058, blue: 0.050))
            case "linen":
                return (Color(red: 0.104, green: 0.082, blue: 0.072), Color(red: 0.068, green: 0.054, blue: 0.046))
            case "ink":
                return (Color(red: 0.070, green: 0.072, blue: 0.076), Color(red: 0.042, green: 0.043, blue: 0.047))
            case "fuchsia":
                return (Color(red: 0.210, green: 0.018, blue: 0.145), Color(red: 0.125, green: 0.008, blue: 0.088))
            case "cerise":
                return (Color(red: 0.215, green: 0.018, blue: 0.095), Color(red: 0.130, green: 0.008, blue: 0.058))
            case "crimson":
                return (Color(red: 0.210, green: 0.022, blue: 0.055), Color(red: 0.125, green: 0.012, blue: 0.032))
            case "tangerine":
                return (Color(red: 0.215, green: 0.062, blue: 0.012), Color(red: 0.130, green: 0.036, blue: 0.006))
            case "citrine":
                return (Color(red: 0.190, green: 0.125, blue: 0.012), Color(red: 0.115, green: 0.075, blue: 0.006))
            case "emerald":
                return (Color(red: 0.016, green: 0.185, blue: 0.098), Color(red: 0.008, green: 0.110, blue: 0.058))
            case "turquoise":
                return (Color(red: 0.016, green: 0.168, blue: 0.215), Color(red: 0.008, green: 0.100, blue: 0.130))
            case "cobalt":
                return (Color(red: 0.022, green: 0.068, blue: 0.235), Color(red: 0.012, green: 0.038, blue: 0.145))
            case "violet":
                return (Color(red: 0.115, green: 0.022, blue: 0.235), Color(red: 0.068, green: 0.012, blue: 0.145))
            case "sage":
                return (Color(red: 0.060, green: 0.090, blue: 0.082), Color(red: 0.040, green: 0.060, blue: 0.055))
            case "mist":
                return (Color(red: 0.062, green: 0.088, blue: 0.122), Color(red: 0.040, green: 0.058, blue: 0.084))
            case "dusk":
                return (Color(red: 0.088, green: 0.074, blue: 0.128), Color(red: 0.056, green: 0.048, blue: 0.086))
            case "dune", "ramadan":
                return (Color(red: 0.102, green: 0.082, blue: 0.060), Color(red: 0.062, green: 0.050, blue: 0.038))
            case "eid":
                return (Color(red: 0.060, green: 0.094, blue: 0.084), Color(red: 0.040, green: 0.062, blue: 0.054))
            default:
                return (Color(red: 0.076, green: 0.088, blue: 0.116), Color(red: 0.048, green: 0.054, blue: 0.072))
            }
        } else {
            switch themeRaw {
            case "madinah", "jumuah":
                return (Color(red: 0.968, green: 0.978, blue: 0.962), Color(red: 0.930, green: 0.946, blue: 0.920))
            case "linen":
                return (Color(red: 0.986, green: 0.972, blue: 0.954), Color(red: 0.952, green: 0.928, blue: 0.902))
            case "ink":
                return (Color(red: 0.980, green: 0.980, blue: 0.982), Color(red: 0.944, green: 0.944, blue: 0.948))
            case "fuchsia":
                return (Color(red: 1.000, green: 0.855, blue: 0.950), Color(red: 0.992, green: 0.765, blue: 0.916))
            case "cerise":
                return (Color(red: 1.000, green: 0.865, blue: 0.915), Color(red: 0.992, green: 0.780, blue: 0.860))
            case "crimson":
                return (Color(red: 1.000, green: 0.870, blue: 0.895), Color(red: 0.990, green: 0.790, blue: 0.830))
            case "tangerine":
                return (Color(red: 1.000, green: 0.895, blue: 0.840), Color(red: 0.992, green: 0.825, blue: 0.740))
            case "citrine":
                return (Color(red: 1.000, green: 0.945, blue: 0.760), Color(red: 0.992, green: 0.895, blue: 0.620))
            case "emerald":
                return (Color(red: 0.835, green: 0.982, blue: 0.905), Color(red: 0.735, green: 0.958, blue: 0.845))
            case "turquoise":
                return (Color(red: 0.830, green: 0.965, blue: 0.992), Color(red: 0.730, green: 0.932, blue: 0.978))
            case "cobalt":
                return (Color(red: 0.865, green: 0.905, blue: 1.000), Color(red: 0.775, green: 0.842, blue: 0.995))
            case "violet":
                return (Color(red: 0.915, green: 0.865, blue: 1.000), Color(red: 0.855, green: 0.775, blue: 0.995))
            case "sage":
                return (Color(red: 0.958, green: 0.976, blue: 0.964), Color(red: 0.918, green: 0.944, blue: 0.926))
            case "mist":
                return (Color(red: 0.958, green: 0.974, blue: 0.990), Color(red: 0.916, green: 0.942, blue: 0.970))
            case "dusk":
                return (Color(red: 0.972, green: 0.966, blue: 0.990), Color(red: 0.936, green: 0.926, blue: 0.968))
            case "dune", "ramadan":
                return (Color(red: 0.990, green: 0.976, blue: 0.948), Color(red: 0.956, green: 0.932, blue: 0.890))
            case "eid":
                return (Color(red: 0.978, green: 0.984, blue: 0.970), Color(red: 0.940, green: 0.950, blue: 0.928))
            default:
                return (Color(red: 0.990, green: 0.985, blue: 0.973), Color(red: 0.952, green: 0.944, blue: 0.926))
            }
        }
    }

    /// Pure flat matte paper/ink surface for Minimalist widget variations (zero gradients, zero light flares).
    var minimalistMatteCanvas: Color {
        isDark
            ? Color(red: 0.055, green: 0.058, blue: 0.066)
            : Color(red: 0.982, green: 0.978, blue: 0.968)
    }

    /// Living optical atmosphere background that shifts light angle, celestial warmth, and horizon refraction smoothly across timeline entries throughout the day.
    @ViewBuilder
    func livingAtmosphereCanvas(at date: Date) -> some View {
        let cal = Calendar.current
        let comps = cal.dateComponents([.hour, .minute], from: date)
        let hourFloat = Double(comps.hour ?? 12) + Double(comps.minute ?? 0) / 60.0
        // Smooth diurnal arc: sun rises east (x=0.14) -> zenith (x=0.50) -> sets west (x=0.86); night lunar drift mirrors gently
        let dayPhase = max(0.0, min(1.0, (hourFloat - 5.0) / 13.5))
        let isDaylight = (hourFloat >= 5.0 && hourFloat <= 18.5)
        let driftX: CGFloat = isDaylight
            ? CGFloat(0.14 + 0.72 * dayPhase)
            : CGFloat(0.24 + 0.52 * ((sin(hourFloat * 0.48) + 1.0) * 0.5))
        let driftY: CGFloat = isDaylight
            ? CGFloat(0.46 - 0.32 * sin(dayPhase * .pi))
            : CGFloat(0.22 + 0.12 * cos(hourFloat * 0.42))

        // Diurnal celestial light tint (Fajr rose-indigo -> Shuruq warm amber -> Zenith clear sky -> Maghrib apricot-violet -> Isha lunar silver-blue)
        let celestialGlow: Color = {
            if hourFloat >= 4.2 && hourFloat < 6.4 {
                return isDark
                    ? Color(red: 0.56, green: 0.42, blue: 0.68)
                    : Color(red: 0.94, green: 0.72, blue: 0.62)
            } else if hourFloat >= 6.4 && hourFloat < 10.5 {
                return gold
            } else if hourFloat >= 10.5 && hourFloat < 15.8 {
                return accent
            } else if hourFloat >= 15.8 && hourFloat < 18.8 {
                return isDark
                    ? Color(red: 0.86, green: 0.52, blue: 0.38)
                    : Color(red: 0.94, green: 0.66, blue: 0.44)
            } else {
                return isDark
                    ? Color(red: 0.38, green: 0.54, blue: 0.82)
                    : accent
            }
        }()

        let pair = canvasPair

        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                LinearGradient(
                    colors: [pair.top, pair.bottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // Soft drifting solar/lunar optical bloom
                RadialGradient(
                    colors: [
                        celestialGlow.opacity(isDark ? 0.24 : 0.16),
                        celestialGlow.opacity(isDark ? 0.08 : 0.05),
                        .clear
                    ],
                    center: UnitPoint(x: driftX, y: driftY),
                    startRadius: 4,
                    endRadius: max(w, h) * 0.88
                )

                // Counter-balanced horizon veil
                EllipticalGradient(
                    colors: [
                        accent.opacity(isDark ? 0.14 : 0.08),
                        .clear
                    ],
                    center: UnitPoint(x: 1.0 - driftX * 0.65, y: 0.96),
                    startRadiusFraction: 0.02,
                    endRadiusFraction: 0.82
                )

                // Whisper-thin top optical sheen like Apple Weather glass
                LinearGradient(
                    colors: [
                        Color.white.opacity(isDark ? 0.05 : 0.46),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: UnitPoint(x: 0.5, y: 0.42)
                )
            }
        }
    }

    /// Subtle translucent tint for iOS Lock Screen Live Activity banners so native Lock Screen Liquid Glass blur shines through cleanly.
    var lockScreenGlassTint: Color {
        isDark
            ? canvasPair.bottom.opacity(0.76)
            : canvasPair.top.opacity(0.82)
    }

    var lockScreenPrimaryInk: Color {
        isDark
            ? Color.white
            : Color(red: 0.06, green: 0.075, blue: 0.10)
    }

    var lockScreenSecondaryInk: Color {
        isDark
            ? Color.white.opacity(0.66)
            : Color(red: 0.24, green: 0.27, blue: 0.32)
    }

    var lockScreenAccent: Color {
        switch (themeRaw, isDark) {
        case ("madinah", false), ("jumuah", false), ("eid", false):
            return Color(red: 0.05, green: 0.44, blue: 0.32)
        case ("madinah", true), ("jumuah", true), ("eid", true):
            return Color(red: 0.44, green: 0.90, blue: 0.68)
        case ("linen", false):
            return Color(red: 0.60, green: 0.26, blue: 0.16)
        case ("linen", true):
            return Color(red: 0.96, green: 0.70, blue: 0.54)
        case ("ink", false):
            return Color(red: 0.12, green: 0.32, blue: 0.56)
        case ("ink", true):
            return Color(red: 0.72, green: 0.86, blue: 1.0)
        case ("fuchsia", false):
            return Color(red: 0.88, green: 0.00, blue: 0.58)
        case ("fuchsia", true):
            return Color(red: 1.00, green: 0.28, blue: 0.76)
        case ("cerise", false):
            return Color(red: 0.88, green: 0.00, blue: 0.32)
        case ("cerise", true):
            return Color(red: 1.00, green: 0.32, blue: 0.56)
        case ("crimson", false):
            return Color(red: 0.82, green: 0.00, blue: 0.16)
        case ("crimson", true):
            return Color(red: 1.00, green: 0.32, blue: 0.44)
        case ("tangerine", false):
            return Color(red: 0.88, green: 0.26, blue: 0.00)
        case ("tangerine", true):
            return Color(red: 1.00, green: 0.48, blue: 0.22)
        case ("citrine", false):
            return Color(red: 0.76, green: 0.46, blue: 0.00)
        case ("citrine", true):
            return Color(red: 1.00, green: 0.78, blue: 0.20)
        case ("emerald", false):
            return Color(red: 0.00, green: 0.56, blue: 0.28)
        case ("emerald", true):
            return Color(red: 0.18, green: 0.92, blue: 0.56)
        case ("turquoise", false):
            return Color(red: 0.00, green: 0.52, blue: 0.66)
        case ("turquoise", true):
            return Color(red: 0.22, green: 0.88, blue: 0.99)
        case ("cobalt", false):
            return Color(red: 0.00, green: 0.22, blue: 0.90)
        case ("cobalt", true):
            return Color(red: 0.42, green: 0.60, blue: 1.00)
        case ("violet", false):
            return Color(red: 0.44, green: 0.00, blue: 0.90)
        case ("violet", true):
            return Color(red: 0.76, green: 0.48, blue: 1.00)
        case ("sage", false):
            return Color(red: 0.09, green: 0.44, blue: 0.34)
        case ("sage", true):
            return Color(red: 0.50, green: 0.88, blue: 0.70)
        case ("mist", false):
            return Color(red: 0.08, green: 0.38, blue: 0.62)
        case ("mist", true):
            return Color(red: 0.54, green: 0.82, blue: 0.99)
        case ("dusk", false):
            return Color(red: 0.36, green: 0.22, blue: 0.58)
        case ("dusk", true):
            return Color(red: 0.78, green: 0.68, blue: 0.99)
        case ("dune", false), ("ramadan", false):
            return Color(red: 0.56, green: 0.34, blue: 0.06)
        case ("dune", true), ("ramadan", true):
            return Color(red: 0.98, green: 0.80, blue: 0.42)
        case (_, true):
            return Color(red: 0.56, green: 0.79, blue: 0.99)
        default:
            return Color(red: 0.10, green: 0.33, blue: 0.58)
        }
    }

    var elevatedFill: Color {
        isDark ? Color.white.opacity(0.075) : Color.black.opacity(0.036)
    }

    var subtlePillFill: Color {
        isDark ? Color.white.opacity(0.068) : Color.black.opacity(0.042)
    }

    var onAccentInk: Color {
        isDark ? Color(red: 0.06, green: 0.08, blue: 0.10) : Color.white
    }

    var primaryInk: Color {
        isDark
            ? Color(red: 0.965, green: 0.960, blue: 0.948)
            : Color(red: 0.085, green: 0.098, blue: 0.120)
    }

    var secondaryInk: Color {
        isDark
            ? Color(red: 0.68, green: 0.70, blue: 0.74)
            : Color(red: 0.36, green: 0.39, blue: 0.43)
    }

    var accent: Color {
        switch (themeRaw, isDark) {
        case ("madinah", false), ("jumuah", false), ("eid", false):
            return Color(red: 0.08, green: 0.46, blue: 0.36)
        case ("madinah", true), ("jumuah", true), ("eid", true):
            return Color(red: 0.36, green: 0.84, blue: 0.64)
        case ("linen", false):
            return Color(red: 0.64, green: 0.31, blue: 0.21)
        case ("linen", true):
            return Color(red: 0.92, green: 0.64, blue: 0.50)
        case ("ink", false):
            return Color(red: 0.15, green: 0.17, blue: 0.21)
        case ("ink", true):
            return Color(red: 0.88, green: 0.88, blue: 0.90)
        case ("fuchsia", false):
            return Color(red: 0.957, green: 0.000, blue: 0.631)
        case ("fuchsia", true):
            return Color(red: 1.00, green: 0.26, blue: 0.74)
        case ("cerise", false):
            return Color(red: 0.92, green: 0.00, blue: 0.33)
        case ("cerise", true):
            return Color(red: 1.00, green: 0.28, blue: 0.54)
        case ("crimson", false):
            return Color(red: 0.84, green: 0.00, blue: 0.16)
        case ("crimson", true):
            return Color(red: 1.00, green: 0.30, blue: 0.42)
        case ("tangerine", false):
            return Color(red: 0.90, green: 0.27, blue: 0.00)
        case ("tangerine", true):
            return Color(red: 1.00, green: 0.46, blue: 0.22)
        case ("citrine", false):
            return Color(red: 0.78, green: 0.48, blue: 0.00)
        case ("citrine", true):
            return Color(red: 1.00, green: 0.78, blue: 0.20)
        case ("emerald", false):
            return Color(red: 0.00, green: 0.58, blue: 0.29)
        case ("emerald", true):
            return Color(red: 0.16, green: 0.92, blue: 0.54)
        case ("turquoise", false):
            return Color(red: 0.00, green: 0.54, blue: 0.68)
        case ("turquoise", true):
            return Color(red: 0.20, green: 0.88, blue: 0.98)
        case ("cobalt", false):
            return Color(red: 0.00, green: 0.22, blue: 0.92)
        case ("cobalt", true):
            return Color(red: 0.40, green: 0.58, blue: 1.00)
        case ("violet", false):
            return Color(red: 0.44, green: 0.00, blue: 0.90)
        case ("violet", true):
            return Color(red: 0.74, green: 0.46, blue: 1.00)
        case ("sage", false):
            return Color(red: 0.14, green: 0.48, blue: 0.38)
        case ("sage", true):
            return Color(red: 0.46, green: 0.82, blue: 0.66)
        case ("mist", false):
            return Color(red: 0.12, green: 0.44, blue: 0.68)
        case ("mist", true):
            return Color(red: 0.48, green: 0.77, blue: 0.98)
        case ("dusk", false):
            return Color(red: 0.39, green: 0.27, blue: 0.64)
        case ("dusk", true):
            return Color(red: 0.74, green: 0.62, blue: 0.98)
        case ("dune", false), ("ramadan", false):
            return Color(red: 0.64, green: 0.41, blue: 0.11)
        case ("dune", true), ("ramadan", true):
            return Color(red: 0.95, green: 0.76, blue: 0.38)
        case (_, true):
            return Color(red: 0.50, green: 0.72, blue: 0.96)
        default:
            return Color(red: 0.13, green: 0.35, blue: 0.60)
        }
    }

    /// Luminous accent calibrated for pure-black OLED Dynamic Island.
    var islandAccent: Color {
        switch themeRaw {
        case "madinah", "jumuah", "eid":
            return Color(red: 0.44, green: 0.92, blue: 0.70)
        case "linen":
            return Color(red: 0.97, green: 0.72, blue: 0.56)
        case "ink":
            return Color(red: 0.76, green: 0.88, blue: 1.0)
        case "fuchsia":
            return Color(red: 1.00, green: 0.26, blue: 0.76)
        case "cerise":
            return Color(red: 1.00, green: 0.30, blue: 0.56)
        case "crimson":
            return Color(red: 1.00, green: 0.32, blue: 0.44)
        case "tangerine":
            return Color(red: 1.00, green: 0.48, blue: 0.22)
        case "citrine":
            return Color(red: 1.00, green: 0.80, blue: 0.22)
        case "emerald":
            return Color(red: 0.20, green: 0.94, blue: 0.58)
        case "turquoise":
            return Color(red: 0.24, green: 0.90, blue: 1.00)
        case "cobalt":
            return Color(red: 0.44, green: 0.62, blue: 1.00)
        case "violet":
            return Color(red: 0.78, green: 0.50, blue: 1.00)
        case "sage":
            return Color(red: 0.50, green: 0.90, blue: 0.72)
        case "mist":
            return Color(red: 0.56, green: 0.84, blue: 1.0)
        case "dusk":
            return Color(red: 0.80, green: 0.70, blue: 1.0)
        case "dune", "ramadan":
            return Color(red: 0.98, green: 0.82, blue: 0.44)
        default:
            return Color(red: 0.58, green: 0.81, blue: 1.0)
        }
    }

    var gold: Color {
        isDark
            ? Color(red: 0.94, green: 0.78, blue: 0.46)
            : Color(red: 0.56, green: 0.38, blue: 0.08)
    }

    var emerald: Color {
        isDark
            ? Color(red: 0.38, green: 0.84, blue: 0.62)
            : Color(red: 0.08, green: 0.48, blue: 0.35)
    }

    var hairline: Color {
        isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.075)
    }
}

// MARK: - Photorealistic Selenographic 3D Moon, Astronomical Sun/Moon Sky & Physical Paper/Mineral Textures

private enum WidgetPhysicalTextures {
    @inline(__always)
    static func hash2D(_ ix: Int, _ iy: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Double(n & 0x7fffffff) / Double(0x7fffffff)
    }

    static func valueNoise(_ x: Double, _ y: Double) -> Double {
        let ix = Int(floor(x))
        let iy = Int(floor(y))
        let fx = x - floor(x)
        let fy = y - floor(y)
        let ux = fx * fx * (3.0 - 2.0 * fx)
        let uy = fy * fy * (3.0 - 2.0 * fy)
        let a = hash2D(ix, iy)
        let b = hash2D(ix + 1, iy)
        let c = hash2D(ix, iy + 1)
        let d = hash2D(ix + 1, iy + 1)
        return (a * (1 - ux) + b * ux) * (1 - uy) + (c * (1 - ux) + d * ux) * uy
    }

    static func fbm(_ x: Double, _ y: Double, octaves: Int = 5) -> Double {
        var sum = 0.0
        var amp = 0.5
        var freq = 1.0
        var norm = 0.0
        for _ in 0..<octaves {
            sum += amp * valueNoise(x * freq, y * freq)
            norm += amp
            amp *= 0.5
            freq *= 2.07
        }
        return sum / max(0.0001, norm)
    }

    /// Pre-baked 208×208 Earth-facing Lunar Disc Albedo & Micro-Crater Relief Texture (identical selenographic Maria & ray craters as Me Lunar Streak!).
    static let moonAlbedoImage: CGImage? = {
        let dim = 208
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)

        struct Mare {
            let latDeg: Double, lonDeg: Double, radLat: Double, radLon: Double, depth: Double
        }
        let maria: [Mare] = [
            Mare(latDeg: 33, lonDeg: -17, radLat: 21, radLon: 24, depth: 0.30),
            Mare(latDeg: 27, lonDeg:  18, radLat: 18, radLon: 20, depth: 0.32),
            Mare(latDeg:  9, lonDeg:  30, radLat: 18, radLon: 22, depth: 0.31),
            Mare(latDeg: 17, lonDeg:  58, radLat: 12, radLon: 14, depth: 0.33),
            Mare(latDeg: -4, lonDeg:  50, radLat: 17, radLon: 16, depth: 0.26),
            Mare(latDeg: -15, lonDeg: 34, radLat: 12, radLon: 13, depth: 0.25),
            Mare(latDeg: 18, lonDeg: -44, radLat: 28, radLon: 24, depth: 0.28),
            Mare(latDeg: -4, lonDeg: -42, radLat: 22, radLon: 20, depth: 0.26),
            Mare(latDeg: -20, lonDeg: -15, radLat: 18, radLon: 19, depth: 0.26),
            Mare(latDeg: -24, lonDeg: -39, radLat: 12, radLon: 13, depth: 0.28),
            Mare(latDeg: 56, lonDeg:  -2, radLat:  9, radLon: 38, depth: 0.21),
            Mare(latDeg:  7, lonDeg:  12, radLat:  9, radLon: 10, depth: 0.23)
        ]

        struct RayCrater {
            let latDeg: Double, lonDeg: Double, coreDeg: Double, rayReachDeg: Double, rayStrength: Double, rayFreq: Double
        }
        let rayCraters: [RayCrater] = [
            RayCrater(latDeg: -43.3, lonDeg: -11.2, coreDeg: 3.4, rayReachDeg: 58.0, rayStrength: 0.24, rayFreq: 17.0),
            RayCrater(latDeg:   9.6, lonDeg: -20.1, coreDeg: 3.8, rayReachDeg: 34.0, rayStrength: 0.21, rayFreq: 13.0),
            RayCrater(latDeg:   8.1, lonDeg: -38.0, coreDeg: 2.4, rayReachDeg: 21.0, rayStrength: 0.17, rayFreq: 11.0),
            RayCrater(latDeg:  23.7, lonDeg: -47.4, coreDeg: 2.2, rayReachDeg: 16.0, rayStrength: 0.25, rayFreq: 9.0),
            RayCrater(latDeg:  51.6, lonDeg:  -9.3, coreDeg: 3.1, rayReachDeg:  8.0, rayStrength: 0.08, rayFreq: 7.0)
        ]

        let invR = 2.0 / Double(dim)
        for py in 0..<dim {
            let ny = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Double(px) + 0.5) * invR - 1.0
                let r2 = nx * nx + ny * ny
                let idx = (py * dim + px) * 4
                if r2 > 1.0 {
                    pixels[idx + 3] = 0
                    continue
                }

                let nz = sqrt(max(0.0, 1.0 - r2))
                let latRad = asin(max(-1.0, min(1.0, -ny)))
                let cosLat = max(0.001, cos(latRad))
                let lonRad = atan2(nx, nz)
                let latDeg = latRad * 180.0 / .pi
                let lonDeg = lonRad * 180.0 / .pi

                let sx = nx * 3.2, sy = ny * 3.2, sz = nz * 3.2
                let warpX = fbm(sx + 4.1, sy + sz * 0.7, octaves: 4) - 0.5
                let warpY = fbm(sx * 0.7 - sz, sy + 9.3, octaves: 4) - 0.5
                let wLat = latDeg + warpX * 15.0
                let wLon = lonDeg + warpY * 18.0 / max(0.35, cosLat)

                let fineRegolith = fbm(lonDeg * 0.15 + 11.0, latDeg * 0.15 + 5.0, octaves: 5)
                let microH0 = fbm(lonDeg * 0.44 + 23.0, latDeg * 0.44 + 17.0, octaves: 4)
                let microH1 = fbm((lonDeg + 0.85) * 0.44 + 23.0, latDeg * 0.44 + 17.0, octaves: 4)
                var albedo = 0.84 + 0.13 * fineRegolith + 0.17 * (microH1 - microH0)

                var mareMask = 0.0
                for m in maria {
                    let dist = hypot((wLat - m.latDeg) / m.radLat, (wLon - m.lonDeg) / m.radLon)
                    if dist < 1.38 {
                        let falloff = max(0.0, min(1.0, (1.32 - dist) / 0.88))
                        let smooth = falloff * falloff * (3.0 - 2.0 * falloff)
                        mareMask += smooth * m.depth * (1.0 - mareMask * 0.68)
                    }
                }
                mareMask = min(0.42, mareMask)
                let mareDetail = fbm(lonDeg * 0.22 + 31.0, latDeg * 0.22 + 47.0, octaves: 4)
                albedo -= mareMask * (0.78 + 0.34 * (0.5 - mareDetail))

                for (cIdx, c) in rayCraters.enumerated() {
                    let dLat = latDeg - c.latDeg
                    let dLon = (lonDeg - c.lonDeg) * cos(c.latDeg * .pi / 180.0)
                    let dist = hypot(dLat, dLon)
                    if dist < c.coreDeg {
                        let rimRing = exp(-pow((dist - c.coreDeg * 0.66) / (c.coreDeg * 0.22), 2.0))
                        if cIdx == 4 {
                            albedo += 0.16 * rimRing - (dist < c.coreDeg * 0.55 ? 0.22 : 0.0)
                        } else {
                            let coreT = 1.0 - (dist / c.coreDeg)
                            albedo += (0.22 * rimRing + 0.13 * coreT * coreT)
                        }
                    }
                    if dist < c.rayReachDeg && dist > c.coreDeg * 0.5 {
                        let ang = atan2(dLat, dLon)
                        let rayNoise = fbm(cos(ang) * c.rayFreq + c.latDeg, sin(ang) * c.rayFreq + c.lonDeg, octaves: 3)
                        let streak = max(0.0, rayNoise - 0.47) * 2.1
                        albedo += c.rayStrength * streak * pow(max(0.0, 1.0 - dist / c.rayReachDeg), 1.55)
                    }
                }

                let highlandFactor = max(0.0, 1.0 - mareMask * 2.0)
                let pock = abs(microH0 - 0.5) * 2.0
                if pock < 0.17 {
                    albedo -= (0.17 - pock) * 0.36 * highlandFactor
                } else if pock > 0.72 {
                    albedo += (pock - 0.72) * 0.25 * highlandFactor
                }

                let finalLum = max(0.25, min(1.0, albedo * (0.87 + 0.13 * pow(nz, 0.36))))
                let basaltness = min(1.0, mareMask * 1.9)
                let r = finalLum * (1.00 - 0.042 * basaltness)
                let g = finalLum * (0.985 - 0.022 * basaltness)
                let b = finalLum * (0.942 + 0.028 * basaltness)
                let edgeAA = max(0.0, min(1.0, (1.0 - sqrt(r2)) * Double(dim) * 0.55))
                let aByte = UInt8(max(0, min(255, Int((edgeAA * 255.0).rounded()))))
                let af = Double(aByte) / 255.0

                pixels[idx + 0] = UInt8(max(0, min(255, Int((r * af * 255.0).rounded()))))
                pixels[idx + 1] = UInt8(max(0, min(255, Int((g * af * 255.0).rounded()))))
                pixels[idx + 2] = UInt8(max(0, min(255, Int((b * af * 255.0).rounded()))))
                pixels[idx + 3] = aByte
            }
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }()

    /// Authentic archival cotton-rag Mushaf paper micro-fiber relief (`176×176`, Light Mode).
    static let archivalPaperLightImage: CGImage? = {
        let dim = 176
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)
        for py in 0..<dim {
            let y = Double(py)
            for px in 0..<dim {
                let x = Double(px)
                let idx = (py * dim + px) * 4
                let weaveH = fbm(x * 0.34, y * 0.09 + 7.1, octaves: 4)
                let weaveV = fbm(x * 0.09 + 19.4, y * 0.34, octaves: 4)
                let microTooth = hash2D(px &* 3 &+ 11, py &* 3 &+ 29)
                let fiber = (weaveH * 0.44 + weaveV * 0.36 + microTooth * 0.20) - 0.5
                let lum = min(1.0, max(0.90, 0.968 + fiber * 0.044))
                pixels[idx + 0] = UInt8((min(1.0, lum * 1.006) * 255.0).rounded())
                pixels[idx + 1] = UInt8((lum * 0.992 * 255.0).rounded())
                pixels[idx + 2] = UInt8((lum * 0.966 * 255.0).rounded())
                pixels[idx + 3] = 255
            }
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }()

    /// Authentic matte basalt / obsidian mineral grain (`176×176`, Dark Mode).
    static let obsidianMineralDarkImage: CGImage? = {
        let dim = 176
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)
        for py in 0..<dim {
            let y = Double(py)
            for px in 0..<dim {
                let x = Double(px)
                let idx = (py * dim + px) * 4
                let strata = fbm(x * 0.16 + 3.7, y * 0.16 + 12.3, octaves: 4)
                let micro = hash2D(px &+ 41, py &+ 83)
                let relief = (strata * 0.65 + micro * 0.35) - 0.5
                let base = min(0.14, max(0.045, 0.074 + relief * 0.026))
                pixels[idx + 0] = UInt8((base * 0.95 * 255.0).rounded())
                pixels[idx + 1] = UInt8((base * 1.00 * 255.0).rounded())
                pixels[idx + 2] = UInt8((base * 1.14 * 255.0).rounded())
                pixels[idx + 3] = 255
            }
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }()

    /// Fine matte ceramic limestone surface (`176×176`, Light Mode Tasbih/Adhkar).
    static let ceramicStoneLightImage: CGImage? = {
        let dim = 176
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)
        for py in 0..<dim {
            let y = Double(py)
            for px in 0..<dim {
                let x = Double(px)
                let idx = (py * dim + px) * 4
                let mineral = fbm(x * 0.20 + 15.1, y * 0.20 + 6.8, octaves: 4)
                let speckle = hash2D(px &+ 97, py &+ 53)
                let delta = (mineral * 0.62 + speckle * 0.38) - 0.5
                let lum = min(0.99, max(0.89, 0.948 + delta * 0.036))
                pixels[idx + 0] = UInt8((lum * 0.990 * 255.0).rounded())
                pixels[idx + 1] = UInt8((lum * 0.996 * 255.0).rounded())
                pixels[idx + 2] = UInt8((min(1.0, lum * 1.008) * 255.0).rounded())
                pixels[idx + 3] = 255
            }
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }()
}

/// Photorealistic 3D Selenographic Moon with Unclipped 6-Stop Gaussian Corona (Zero Boxy Edge!).
private struct WidgetSelenographicMoonOrb: View {
    let illumination: Double
    let diameter: CGFloat
    var isWaxing: Bool = true
    var glowIntensity: Double = 1.0

    private static func terminatorShadowPath(cx: CGFloat, cy: CGFloat, r: CGFloat, k: CGFloat, isWaxing: Bool) -> Path {
        var p = Path()
        if isWaxing {
            p.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
            let steps = 32
            for s in 0...steps {
                let theta = (-.pi * 0.5) + (CGFloat(s) / CGFloat(steps)) * .pi
                p.addLine(to: CGPoint(x: cx + k * r * cos(theta), y: cy + r * sin(theta)))
            }
        } else {
            p.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
            let steps = 32
            for s in 0...steps {
                let theta = (.pi * 0.5) - (CGFloat(s) / CGFloat(steps)) * .pi
                p.addLine(to: CGPoint(x: cx - k * r * cos(theta), y: cy + r * sin(theta)))
            }
        }
        p.closeSubpath()
        return p
    }

    var body: some View {
        let f = min(1.0, max(0.05, illumination))
        let coronaScale: CGFloat = 2.25

        ZStack {
            RadialGradient(
                stops: [
                    .init(color: Color(red: 1.0, green: 0.98, blue: 0.92).opacity(0.34 * glowIntensity * (0.45 + 0.55 * f)), location: 0.00),
                    .init(color: Color(red: 0.88, green: 0.92, blue: 1.0).opacity(0.22 * glowIntensity * (0.40 + 0.60 * f)), location: 0.28),
                    .init(color: Color(red: 0.72, green: 0.82, blue: 0.98).opacity(0.11 * glowIntensity * (0.35 + 0.65 * f)), location: 0.52),
                    .init(color: Color(red: 0.60, green: 0.74, blue: 0.96).opacity(0.04 * glowIntensity), location: 0.75),
                    .init(color: Color(red: 0.54, green: 0.68, blue: 0.94).opacity(0.01 * glowIntensity), location: 0.90),
                    .init(color: .clear, location: 1.00)
                ],
                center: .center,
                startRadius: diameter * 0.30,
                endRadius: diameter * coronaScale * 0.5
            )
            .frame(width: diameter * coronaScale, height: diameter * coronaScale)
            .allowsHitTesting(false)

            Canvas { ctx, size in
                let cx = size.width * 0.5
                let cy = size.height * 0.5
                let moonR = min(cx, cy) - 0.8
                let moonRect = CGRect(x: cx - moonR, y: cy - moonR, width: moonR * 2, height: moonR * 2)
                let moonCircle = Path(ellipseIn: moonRect)

                ctx.drawLayer { sphereCtx in
                    sphereCtx.clip(to: moonCircle)
                    if let cgImg = WidgetPhysicalTextures.moonAlbedoImage {
                        let resolved = sphereCtx.resolve(Image(decorative: cgImg, scale: 2.0))
                        sphereCtx.draw(resolved, in: moonRect)
                    } else {
                        sphereCtx.fill(moonCircle, with: .color(Color(white: 0.92)))
                    }

                    let sunDirX: CGFloat = isWaxing ? 0.42 : -0.42
                    sphereCtx.blendMode = .softLight
                    sphereCtx.fill(
                        moonCircle,
                        with: .radialGradient(
                            Gradient(colors: [
                                Color(red: 1.0, green: 0.985, blue: 0.92).opacity(0.58),
                                Color(red: 0.96, green: 0.89, blue: 0.74).opacity(0.20),
                                .clear
                            ]),
                            center: CGPoint(x: cx + moonR * sunDirX, y: cy - moonR * 0.14),
                            startRadius: 1,
                            endRadius: moonR * 1.65
                        )
                    )
                    sphereCtx.blendMode = .normal

                    let kBase = CGFloat(1.0 - 2.0 * f)
                    if f < 0.992 {
                        let slices = 11
                        let penumbraHalfWidth: CGFloat = 0.18
                        let maxNightAlpha: Double = 0.85
                        let sliceAlpha = 1.0 - pow(1.0 - maxNightAlpha, 1.0 / Double(slices))

                        for i in 0..<slices {
                            let frac = (CGFloat(i) / CGFloat(slices - 1)) * 2.0 - 1.0
                            let ki = max(-1.02, min(1.02, kBase + frac * penumbraHalfWidth))
                            let shadowPath = Self.terminatorShadowPath(
                                cx: cx, cy: cy, r: moonR * 1.02, k: ki, isWaxing: isWaxing
                            )
                            sphereCtx.fill(
                                shadowPath,
                                with: .linearGradient(
                                    Gradient(colors: [
                                        Color(red: 0.06, green: 0.09, blue: 0.18).opacity(sliceAlpha),
                                        Color(red: 0.025, green: 0.045, blue: 0.11).opacity(sliceAlpha * 1.04)
                                    ]),
                                    startPoint: CGPoint(x: cx - moonR, y: cy - moonR),
                                    endPoint: CGPoint(x: cx + moonR * 0.4, y: cy + moonR)
                                )
                            )
                        }
                    }

                    sphereCtx.stroke(
                        moonCircle,
                        with: .color(Color.white.opacity(0.26)),
                        lineWidth: 0.65
                    )
                }
            }
            .frame(width: diameter, height: diameter)
        }
        .frame(width: diameter, height: diameter)
    }
}

/// Optical Physical Solar Disc + Mie-Scattering Atmospheric Aureole (Zero Fake Rays!).
private struct WidgetOpticalSunOrb: View {
    let diameter: CGFloat
    let horizonWarmth: Double

    var body: some View {
        let w = min(1.0, max(0.0, horizonWarmth))
        let coreColor = Color(red: 1.0, green: 0.99 - 0.06 * w, blue: 0.95 - 0.22 * w)
        let innerGlow = Color(red: 1.0, green: 0.90 - 0.18 * w, blue: 0.68 - 0.34 * w)
        let outerScatter = Color(red: 0.98, green: 0.72 - 0.20 * w, blue: 0.44 - 0.14 * w)

        ZStack {
            RadialGradient(
                stops: [
                    .init(color: innerGlow.opacity(0.54), location: 0.00),
                    .init(color: innerGlow.opacity(0.26), location: 0.26),
                    .init(color: outerScatter.opacity(0.12), location: 0.54),
                    .init(color: outerScatter.opacity(0.03), location: 0.80),
                    .init(color: .clear, location: 1.00)
                ],
                center: .center,
                startRadius: diameter * 0.25,
                endRadius: diameter * 2.3
            )
            .frame(width: diameter * 4.6, height: diameter * 4.6)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white, coreColor, innerGlow],
                        center: .center,
                        startRadius: 0,
                        endRadius: diameter * 0.52
                    )
                )
                .frame(width: diameter, height: diameter)
                .shadow(color: innerGlow.opacity(0.65), radius: diameter * 0.42)
        }
        .frame(width: diameter, height: diameter)
        .allowsHitTesting(false)
    }
}

/// Real Astronomical Sky Backdrop Positioning the True Sun or 3D Selenographic Moon Along Today's Horizon Arc.
private struct WidgetAstronomicalSkyBackdrop: View {
    let date: Date
    let snapshot: PrayerSnapshot?
    let hijriDay: Int
    var showsCelestialBody: Bool = true
    var bodyAnchorRegion: CGRect = CGRect(x: 0.52, y: 0.12, width: 0.38, height: 0.26)
    var celestialSize: CGFloat = 38

    private struct SkyState {
        let isDaylight: Bool
        let transitProgress: Double
        let horizonWarmth: Double
        let zenith: Color
        let midSky: Color
        let horizon: Color
    }

    private func computeSkyState() -> SkyState {
        let cal = Calendar.current
        let comps = cal.dateComponents([.hour, .minute], from: date)
        let fallbackHour = Double(comps.hour ?? 12) + Double(comps.minute ?? 0) / 60.0

        var fajrDate: Date?
        var sunriseDate: Date?
        var maghribDate: Date?
        var ishaDate: Date?
        if let entries = snapshot?.todayEntries {
            for e in entries {
                switch e.kind {
                case .fajr: fajrDate = e.time
                case .sunrise: sunriseDate = e.time
                case .maghrib: maghribDate = e.time
                case .isha: ishaDate = e.time
                default: break
                }
            }
        }

        if let sr = sunriseDate, let mg = maghribDate, mg > sr {
            if date >= sr && date <= mg {
                let u = min(1.0, max(0.0, date.timeIntervalSince(sr) / mg.timeIntervalSince(sr)))
                let edgeDist = min(u, 1.0 - u)
                let warmth = max(0.0, min(1.0, 1.0 - edgeDist / 0.22))
                if u < 0.18 {
                    return SkyState(
                        isDaylight: true, transitProgress: u, horizonWarmth: warmth,
                        zenith: Color(red: 0.10, green: 0.26, blue: 0.52),
                        midSky: Color(red: 0.21, green: 0.40, blue: 0.65),
                        horizon: Color(red: 0.62, green: 0.46, blue: 0.40)
                    )
                } else if u > 0.80 {
                    return SkyState(
                        isDaylight: true, transitProgress: u, horizonWarmth: warmth,
                        zenith: Color(red: 0.11, green: 0.18, blue: 0.42),
                        midSky: Color(red: 0.28, green: 0.27, blue: 0.50),
                        horizon: Color(red: 0.68, green: 0.40, blue: 0.32)
                    )
                } else {
                    return SkyState(
                        isDaylight: true, transitProgress: u, horizonWarmth: warmth * 0.35,
                        zenith: Color(red: 0.08, green: 0.25, blue: 0.52),
                        midSky: Color(red: 0.15, green: 0.38, blue: 0.66),
                        horizon: Color(red: 0.26, green: 0.50, blue: 0.76)
                    )
                }
            } else {
                let nightU: Double = {
                    if date > mg {
                        let nextSr = sr.addingTimeInterval(86400)
                        return min(1.0, max(0.0, date.timeIntervalSince(mg) / max(3600, nextSr.timeIntervalSince(mg))))
                    } else {
                        let prevMg = mg.addingTimeInterval(-86400)
                        return min(1.0, max(0.0, date.timeIntervalSince(prevMg) / max(3600, sr.timeIntervalSince(prevMg))))
                    }
                }()
                let isFajrWindow = (fajrDate != nil && date >= fajrDate! && date < sr)
                let isMaghribAfterglow = (ishaDate != nil && date > mg && date < ishaDate!)
                if isFajrWindow {
                    return SkyState(
                        isDaylight: false, transitProgress: nightU, horizonWarmth: 0.55,
                        zenith: Color(red: 0.05, green: 0.08, blue: 0.18),
                        midSky: Color(red: 0.11, green: 0.16, blue: 0.32),
                        horizon: Color(red: 0.30, green: 0.22, blue: 0.36)
                    )
                } else if isMaghribAfterglow {
                    return SkyState(
                        isDaylight: false, transitProgress: nightU, horizonWarmth: 0.60,
                        zenith: Color(red: 0.05, green: 0.07, blue: 0.17),
                        midSky: Color(red: 0.12, green: 0.13, blue: 0.28),
                        horizon: Color(red: 0.34, green: 0.20, blue: 0.28)
                    )
                } else {
                    return SkyState(
                        isDaylight: false, transitProgress: nightU, horizonWarmth: 0.0,
                        zenith: Color(red: 0.035, green: 0.052, blue: 0.118),
                        midSky: Color(red: 0.062, green: 0.094, blue: 0.192),
                        horizon: Color(red: 0.105, green: 0.156, blue: 0.282)
                    )
                }
            }
        }

        let isDay = (fallbackHour >= 5.75 && fallbackHour <= 18.1)
        let u = isDay ? max(0, min(1, (fallbackHour - 5.75) / 12.35)) : 0.52
        return SkyState(
            isDaylight: isDay,
            transitProgress: u,
            horizonWarmth: isDay ? 0.2 : 0.0,
            zenith: isDay ? Color(red: 0.08, green: 0.25, blue: 0.52) : Color(red: 0.035, green: 0.052, blue: 0.118),
            midSky: isDay ? Color(red: 0.15, green: 0.38, blue: 0.66) : Color(red: 0.062, green: 0.094, blue: 0.192),
            horizon: isDay ? Color(red: 0.26, green: 0.50, blue: 0.76) : Color(red: 0.105, green: 0.156, blue: 0.282)
        )
    }

    var body: some View {
        let sky = computeSkyState()
        let clampedDay = max(1, min(30, hijriDay))
        let phaseAngle = (Double(clampedDay) / 29.53) * .pi
        let moonIllum = max(0.07, min(1.0, sin(phaseAngle)))
        let isWaxing = clampedDay <= 15

        GeometryReader { geo in
            let w = max(60, geo.size.width)
            let h = max(60, geo.size.height)
            let reg = CGRect(
                x: w * bodyAnchorRegion.minX,
                y: h * bodyAnchorRegion.minY,
                width: w * bodyAnchorRegion.width,
                height: h * bodyAnchorRegion.height
            )
            let u = CGFloat(sky.transitProgress)
            let bodyX = reg.minX + reg.width * u
            let bodyY = reg.maxY - reg.height * sin(u * .pi)

            ZStack {
                LinearGradient(
                    stops: [
                        .init(color: sky.zenith, location: 0.0),
                        .init(color: sky.midSky, location: 0.56),
                        .init(color: sky.horizon, location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                Canvas { ctx, size in
                    if !sky.isDaylight {
                        for i in 0..<18 {
                            let sx = WidgetPhysicalTextures.hash2D(i &* 13 &+ 7, 31) * Double(size.width)
                            let sy = WidgetPhysicalTextures.hash2D(i &* 17 &+ 19, 67) * Double(size.height * 0.68)
                            let mag = WidgetPhysicalTextures.hash2D(i &* 23 &+ 3, 101)
                            let r = 0.45 + mag * 0.65
                            let alpha = 0.16 + mag * 0.42
                            let starRect = CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)
                            ctx.fill(Path(ellipseIn: starRect), with: .color(Color.white.opacity(alpha)))
                        }
                    }

                    if showsCelestialBody {
                        var arc = Path()
                        let steps = 28
                        for s in 0...steps {
                            let t = CGFloat(s) / CGFloat(steps)
                            let px = reg.minX + reg.width * t
                            let py = reg.maxY - reg.height * sin(t * .pi)
                            if s == 0 { arc.move(to: CGPoint(x: px, y: py)) }
                            else { arc.addLine(to: CGPoint(x: px, y: py)) }
                        }
                        ctx.stroke(
                            arc,
                            with: .color(Color.white.opacity(sky.isDaylight ? 0.15 : 0.13)),
                            style: StrokeStyle(lineWidth: 0.8, lineCap: .round, dash: [2.5, 3.0])
                        )
                    }
                }

                if showsCelestialBody {
                    if sky.isDaylight {
                        WidgetOpticalSunOrb(diameter: celestialSize * 0.52, horizonWarmth: sky.horizonWarmth)
                            .position(x: bodyX, y: bodyY)
                    } else {
                        WidgetSelenographicMoonOrb(
                            illumination: moonIllum,
                            diameter: celestialSize,
                            isWaxing: isWaxing,
                            glowIntensity: 1.15
                        )
                        .position(x: bodyX, y: bodyY)
                    }
                }

                LinearGradient(
                    colors: [
                        Color.black.opacity(0.0),
                        Color.black.opacity(sky.isDaylight ? 0.20 : 0.24)
                    ],
                    startPoint: UnitPoint(x: 0.5, y: 0.40),
                    endPoint: .bottom
                )
            }
        }
    }
}

/// Deep Nocturnal Selenographic Backdrop for Lunar Streak & Hijri Moon Widgets.
private struct WidgetNocturnalLunarBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.038, green: 0.056, blue: 0.122),
                    Color(red: 0.068, green: 0.102, blue: 0.204),
                    Color(red: 0.095, green: 0.144, blue: 0.268)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Canvas { ctx, size in
                for i in 0..<22 {
                    let sx = WidgetPhysicalTextures.hash2D(i &* 19 &+ 5, 43) * Double(size.width)
                    let sy = WidgetPhysicalTextures.hash2D(i &* 29 &+ 11, 79) * Double(size.height * 0.78)
                    let mag = WidgetPhysicalTextures.hash2D(i &* 31 &+ 17, 113)
                    let r = 0.42 + mag * 0.62
                    let alpha = 0.14 + mag * 0.38
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)),
                        with: .color(Color.white.opacity(alpha))
                    )
                }
            }
        }
    }
}

/// Authentic Tactile Archival Cotton-Rag Mushaf Paper (Light) & Obsidian Basalt Grain (Dark) Backdrop.
private struct WidgetTactilePaperBackdrop: View {
    let isDark: Bool
    var isMineralCeramic: Bool = false

    var body: some View {
        let cgTex: CGImage? = isDark
            ? WidgetPhysicalTextures.obsidianMineralDarkImage
            : (isMineralCeramic ? WidgetPhysicalTextures.ceramicStoneLightImage : WidgetPhysicalTextures.archivalPaperLightImage)

        ZStack {
            if let cgTex {
                Image(decorative: cgTex, scale: 2.0)
                    .resizable(resizingMode: .tile)
            } else {
                isDark
                    ? Color(red: 0.068, green: 0.074, blue: 0.086)
                    : Color(red: 0.972, green: 0.964, blue: 0.946)
            }

            LinearGradient(
                colors: isDark
                    ? [Color.white.opacity(0.045), Color.clear, Color.black.opacity(0.22)]
                    : [Color.white.opacity(0.38), Color.clear, Color.black.opacity(0.042)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

private enum WidgetLunarPhaseMath {
    static func streakIllumination(for streakDays: Int) -> Double {
        guard streakDays > 0 else { return 0.08 }
        if streakDays >= 30 {
            let cycleDay = ((streakDays - 1) % 30) + 1
            let cycleFrac = Double(cycleDay) / 30.0
            return min(1.0, 0.28 + 0.72 * pow(cycleFrac, 0.78))
        }
        switch streakDays {
        case 1: return 0.17
        case 2: return 0.24
        case 3: return 0.31
        case 4...6: return 0.36 + Double(streakDays - 4) * 0.055
        case 7: return 0.52
        case 8...13: return 0.57 + Double(streakDays - 8) * 0.042
        case 14: return 0.85
        default:
            let rem = min(1.0, Double(streakDays - 14) / 16.0)
            return 0.86 + rem * 0.14
        }
    }

    static func streakPhaseTitle(streakDays: Int, lang: AppLanguage) -> String {
        let illum = streakIllumination(for: streakDays)
        if streakDays == 0 {
            return AppLanguage.m(lang, en: "New Moon", id: "Bulan Baru", nl: "Nieuwe maan", fr: "Nouvelle lune", de: "Neumond", zh: "新月", ja: "新月")
        } else if illum < 0.44 {
            return AppLanguage.m(lang, en: "Waxing Crescent", id: "Sabit Muda", nl: "Wassende sikkel", fr: "Premier croissant", de: "Zunehmende Sichel", zh: "蛾眉月", ja: "三日月")
        } else if illum < 0.62 {
            return AppLanguage.m(lang, en: "First Quarter", id: "Paruh Pertama", nl: "Eerste kwartier", fr: "Premier quartier", de: "Erstes Viertel", zh: "上弦月", ja: "上弦の月")
        } else if illum < 0.96 {
            return AppLanguage.m(lang, en: "Waxing Gibbous", id: "Cembung Purnama", nl: "Wassende maan", fr: "Gibbeuse croissante", de: "Zunehmender Mond", zh: "盈凸月", ja: "十三夜月")
        } else {
            return AppLanguage.m(lang, en: "Full Moon", id: "Purnama", nl: "Volle maan", fr: "Pleine lune", de: "Vollmond", zh: "满月", ja: "満月")
        }
    }
}

// MARK: - 1. Atmospheric Prayer Schedule & Live Countdown Widget

private struct PrayerWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: PrayerSnapshot
    let hijriDate: String
    let hijriDay: Int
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
        // 8-minute timeline steps allow the atmospheric sky horizon light to drift smoothly without battery impact
        for step in 0..<16 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 8, to: now) {
                entries.append(makeEntry(for: d))
            }
        }
        let nextReload = Calendar.current.date(byAdding: .minute, value: 40, to: now) ?? now.addingTimeInterval(2400)
        completion(Timeline(entries: entries, policy: .after(nextReload)))
    }

    private func makeEntry(for date: Date) -> PrayerWidgetEntry {
        let ud = WidgetStoreBridge.readDefaults
        let presetID = ud.string(forKey: "widget.prayerCityPresetID") ?? PrayerCityPreset.autoID
        let lang = AlQuranWidgetData.currentLanguage()
        let snap = QuranPrayerCalculator.snapshot(now: date, presetID: presetID)
        let hijri = AlQuranWidgetData.hijriInfo(for: date, lang: lang)
        return PrayerWidgetEntry(
            date: date,
            snapshot: snap,
            hijriDate: hijri.text,
            hijriDay: hijri.day,
            completedPrayers: AlQuranWidgetData.completedPrayersToday(),
            language: lang
        )
    }
}

private func prayerWindow(for snap: PrayerSnapshot) -> ClosedRange<Date> {
    let end = snap.nextPrayer.time
    let fallbackStart = end.addingTimeInterval(-3600 * 3)
    let start = snap.todayEntries
        .filter { $0.time < end }
        .last?.time ?? fallbackStart
    let safeStart = start < end ? start : end.addingTimeInterval(-600)
    return safeStart...end
}

private struct PrayerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerWidgetEntry

    var body: some View {
        let snap = entry.snapshot
        let lang = entry.language
        let window = prayerWindow(for: snap)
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
                    .font(.system(size: 11, weight: .semibold))
            } currentValueLabel: {
                Text(snap.formattedTime(snap.nextPrayer.time))
                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                    .minimumScaleFactor(0.7)
            }
            .gaugeStyle(.accessoryCircular)
            .widgetAccentable()
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(.clear, for: .widget)

        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2.5) {
                HStack(spacing: 4.5) {
                    Image(systemName: snap.nextPrayer.kind.systemIcon)
                        .font(.system(size: 11, weight: .semibold))
                    Text("\(snap.nextPrayer.kind.title(for: lang)) · \(snap.formattedTime(snap.nextPrayer.time))")
                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                        .lineLimit(1)
                }
                .foregroundStyle(.primary)
                .widgetAccentable()

                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                    .contentTransition(.numericText(countsDown: true))
                    .foregroundStyle(.secondary)

                ProgressView(timerInterval: window, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .progressViewStyle(.linear)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(.clear, for: .widget)

        case .systemLarge:
            let skyPrimary = Color.white
            let skySecondary = Color.white.opacity(0.74)
            let skyEmerald = Color(red: 0.44, green: 0.94, blue: 0.72)
            let skyGold = Color(red: 0.98, green: 0.88, blue: 0.64)

            VStack(alignment: .leading, spacing: 11) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(snap.preset.cityName)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(skyPrimary)
                        Text(entry.hijriDate)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(skySecondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(snap.nextPrayer.kind.title(for: lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(skyGold)
                        Text(snap.formattedTime(snap.nextPrayer.time))
                            .font(.system(size: 28, weight: .semibold).monospacedDigit())
                            .tracking(-0.8)
                            .foregroundStyle(skyPrimary)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(
                            AppLanguage.m(
                                lang,
                                en: "Next prayer in",
                                id: "Menuju waktu sholat",
                                nl: "Volgend gebed over",
                                fr: "Prochaine prière dans",
                                de: "Nächstes Gebet in",
                                zh: "距下一礼拜",
                                ja: "次の礼拝まで"
                            )
                        )
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(skySecondary)

                        Spacer()

                        Text(timerInterval: window, countsDown: true)
                            .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                            .contentTransition(.numericText(countsDown: true))
                            .foregroundStyle(skyGold)
                    }

                    ProgressView(timerInterval: window, countsDown: false) {
                        EmptyView()
                    } currentValueLabel: {
                        EmptyView()
                    }
                    .tint(skyGold)
                }

                VStack(spacing: 3.5) {
                    ForEach(snap.todayEntries.filter(\.kind.isObligatory)) { item in
                        let pid = item.kind.rawValue
                        let checked = entry.completedPrayers.contains(pid)
                        let isNext = (item.kind == snap.nextPrayer.kind)

                        Button(intent: ToggleWidgetPrayerIntent(prayerID: pid)) {
                            HStack(spacing: 10) {
                                Image(systemName: checked ? "checkmark.circle.fill" : (isNext ? "circle.inset.filled" : "circle"))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(checked ? skyEmerald : (isNext ? skyGold : skySecondary.opacity(0.55)))

                                Text(item.kind.title(for: lang))
                                    .font(.system(size: 13.5, weight: isNext ? .semibold : .regular))
                                    .foregroundStyle(checked ? skySecondary : skyPrimary)

                                Spacer()

                                Text(snap.formattedTime(item.time))
                                    .font(.system(size: 13.5, weight: isNext ? .semibold : .regular).monospacedDigit())
                                    .foregroundStyle(isNext ? skyGold : skySecondary)
                            }
                            .padding(.horizontal, 11)
                            .frame(height: 31)
                            .background(
                                isNext ? Color.white.opacity(0.15) : Color.white.opacity(0.055),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                        .invalidatableContent()
                    }
                }
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(for: .widget) {
                WidgetAstronomicalSkyBackdrop(
                    date: entry.date,
                    snapshot: snap,
                    hijriDay: entry.hijriDay,
                    bodyAnchorRegion: CGRect(x: 0.18, y: 0.15, width: 0.64, height: 0.18),
                    celestialSize: 48
                )
            }

        case .systemMedium:
            let skyPrimary = Color.white
            let skySecondary = Color.white.opacity(0.74)
            let skyEmerald = Color(red: 0.44, green: 0.94, blue: 0.72)
            let skyGold = Color(red: 0.98, green: 0.88, blue: 0.64)

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2.5) {
                    Text(snap.preset.cityName)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Text(snap.nextPrayer.kind.title(for: lang))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(skyGold)

                    Text(snap.formattedTime(snap.nextPrayer.time))
                        .font(.system(size: 28, weight: .semibold).monospacedDigit())
                        .tracking(-0.8)
                        .foregroundStyle(skyPrimary)

                    Text(timerInterval: window, countsDown: true)
                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        .contentTransition(.numericText(countsDown: true))
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)

                    ProgressView(timerInterval: window, countsDown: false) {
                        EmptyView()
                    } currentValueLabel: {
                        EmptyView()
                    }
                    .tint(skyGold)
                    .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Rectangle()
                    .fill(Color.white.opacity(0.14))
                    .frame(width: 0.75)
                    .padding(.vertical, 3)

                VStack(spacing: 4) {
                    ForEach(snap.todayEntries.filter(\.kind.isObligatory)) { item in
                        let pid = item.kind.rawValue
                        let checked = entry.completedPrayers.contains(pid)
                        let isNext = (item.kind == snap.nextPrayer.kind)

                        Button(intent: ToggleWidgetPrayerIntent(prayerID: pid)) {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(checked ? skyEmerald : (isNext ? skyGold : Color.white.opacity(0.30)))
                                    .frame(width: 5.5, height: 5.5)

                                Text(item.kind.title(for: lang))
                                    .font(.system(size: 11.5, weight: isNext ? .semibold : .regular))
                                    .foregroundStyle(isNext ? skyPrimary : (checked ? skySecondary : skyPrimary.opacity(0.90)))
                                    .lineLimit(1)

                                Spacer(minLength: 4)

                                Text(snap.formattedTime(item.time))
                                    .font(.system(size: 11.5, weight: isNext ? .semibold : .regular).monospacedDigit())
                                    .foregroundStyle(isNext ? skyGold : skySecondary)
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
            .containerBackground(for: .widget) {
                WidgetAstronomicalSkyBackdrop(
                    date: entry.date,
                    snapshot: snap,
                    hijriDay: entry.hijriDay,
                    bodyAnchorRegion: CGRect(x: 0.24, y: 0.14, width: 0.22, height: 0.22),
                    celestialSize: 36
                )
            }

        default:
            let skyPrimary = Color.white
            let skySecondary = Color.white.opacity(0.75)
            let skyEmerald = Color(red: 0.44, green: 0.94, blue: 0.72)
            let skyGold = Color(red: 0.98, green: 0.88, blue: 0.64)

            VStack(alignment: .leading, spacing: 2.5) {
                HStack(alignment: .center) {
                    Text(snap.preset.cityName)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Button(intent: ToggleWidgetPrayerIntent(prayerID: nextID)) {
                        Image(systemName: isMarkedDone ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(isMarkedDone ? skyEmerald : Color.white.opacity(0.45))
                    }
                    .buttonStyle(.plain)
                    .invalidatableContent()
                }

                Spacer(minLength: 8)

                Text(snap.nextPrayer.kind.title(for: lang))
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(skyGold)
                    .lineLimit(1)

                Text(snap.formattedTime(snap.nextPrayer.time))
                    .font(.system(size: 29, weight: .semibold).monospacedDigit())
                    .tracking(-0.9)
                    .foregroundStyle(skyPrimary)

                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .contentTransition(.numericText(countsDown: true))
                    .foregroundStyle(skySecondary)
                    .lineLimit(1)

                ProgressView(timerInterval: window, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .tint(skyGold)
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(for: .widget) {
                WidgetAstronomicalSkyBackdrop(
                    date: entry.date,
                    snapshot: snap,
                    hijriDay: entry.hijriDay,
                    bodyAnchorRegion: CGRect(x: 0.44, y: 0.22, width: 0.42, height: 0.22),
                    celestialSize: 38
                )
            }
        }
    }
}

struct AlQuranPrayerWidget: Widget {
    let kind: String = "AlQuranPrayerWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: PrayerTimelineProvider()) { entry in
            PrayerWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Prayer Times", id: "Waktu Sholat", nl: "Gebedstijden", fr: "Heures de prière", de: "Gebetszeiten", zh: "礼拜时间", ja: "礼拝時刻")
        )
        .description(
            AppLanguage.m(lang, en: "Living sky atmosphere with live prayer countdown.", id: "Latar langit hidup dengan hitung mundur waktu sholat.", nl: "Levende hemelsfeer met live aftellen tot het gebed.", fr: "Atmosphère céleste vivante et compte à rebours.", de: "Lebendige Himmelsatmosphäre mit Gebets-Countdown.", zh: "动态天色背景与实时礼拜倒计时。", ja: "移ろう空の背景とリアルタイム礼拝カウントダウン。")
        )
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - 1B. Pure Minimalist Variation: Minimal Prayer Widget (Matte Paper/Ink, Zero Chrome!)

private struct MinimalPrayerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: PrayerWidgetEntry

    var body: some View {
        let isDark = (colorScheme == .dark)
        let p = WidgetSurfacePalette(isDark: isDark)
        let snap = entry.snapshot
        let lang = entry.language
        let window = prayerWindow(for: snap)

        if family == .systemMedium {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(snap.nextPrayer.kind.title(for: lang))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(p.secondaryInk)

                    Text(snap.formattedTime(snap.nextPrayer.time))
                        .font(.system(size: 32, weight: .light).monospacedDigit())
                        .tracking(-1.1)
                        .foregroundStyle(p.primaryInk)

                    Spacer(minLength: 4)

                    Text(timerInterval: window, countsDown: true)
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .contentTransition(.numericText(countsDown: true))
                        .foregroundStyle(p.secondaryInk.opacity(0.85))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 4.5) {
                    ForEach(snap.todayEntries.filter(\.kind.isObligatory)) { item in
                        let pid = item.kind.rawValue
                        let checked = entry.completedPrayers.contains(pid)
                        let isNext = (item.kind == snap.nextPrayer.kind)

                        Button(intent: ToggleWidgetPrayerIntent(prayerID: pid)) {
                            HStack(spacing: 6) {
                                Text(item.kind.title(for: lang))
                                    .font(.system(size: 11.5, weight: isNext ? .semibold : .regular))
                                    .foregroundStyle(isNext ? p.primaryInk : p.secondaryInk)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                if checked {
                                    Circle()
                                        .fill(p.primaryInk.opacity(0.55))
                                        .frame(width: 4, height: 4)
                                }
                                Text(snap.formattedTime(item.time))
                                    .font(.system(size: 11.5, weight: isNext ? .semibold : .regular).monospacedDigit())
                                    .foregroundStyle(isNext ? p.primaryInk : p.secondaryInk)
                            }
                            .frame(height: 19)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(2)
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(p.minimalistMatteCanvas, for: .widget)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text(snap.nextPrayer.kind.title(for: lang))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(p.secondaryInk)
                    .lineLimit(1)

                Spacer(minLength: 6)

                Text(snap.formattedTime(snap.nextPrayer.time))
                    .font(.system(size: 34, weight: .light).monospacedDigit())
                    .tracking(-1.2)
                    .foregroundStyle(p.primaryInk)

                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 11.5, weight: .regular).monospacedDigit())
                    .contentTransition(.numericText(countsDown: true))
                    .foregroundStyle(p.secondaryInk)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(p.minimalistMatteCanvas, for: .widget)
        }
    }
}

struct AlQuranMinimalPrayerWidget: Widget {
    let kind: String = "AlQuranMinimalPrayerWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: PrayerTimelineProvider()) { entry in
            MinimalPrayerWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Prayer · Minimal", id: "Sholat · Minimalis", nl: "Gebed · Minimaal", fr: "Prière · Minimal", de: "Gebet · Minimal", zh: "礼拜 · 极简", ja: "礼拝 · ミニマル")
        )
        .description(
            AppLanguage.m(lang, en: "Pure typographic prayer time and countdown on a quiet matte canvas.", id: "Tipografi waktu sholat bersih dan tenang tanpa ornamen.", nl: "Pure typografische gebedstijd op een rustige achtergrond.", fr: "Typographie épurée de la prière sur fond mat silencieux.", de: "Reine Typografie der Gebetszeit auf ruhigem mattem Grund.", zh: "纯粹排版美学，静谧哑光底色上的礼拜时刻。", ja: "装飾を省いた静かなマット背景の礼拝時刻ウィジェット。")
        )
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 2. Interactive Tasbih Counter Widget

private struct TasbihWidgetEntry: TimelineEntry {
    let date: Date
    let count: Int
    let cycle: Int
    let phraseOverrideIndex: Int
    let language: AppLanguage
}

private struct TasbihProvider: TimelineProvider {
    func placeholder(in context: Context) -> TasbihWidgetEntry { makeEntry(for: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (TasbihWidgetEntry) -> Void) { completion(makeEntry(for: Date())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<TasbihWidgetEntry>) -> Void) {
        let now = Date()
        var entries: [TasbihWidgetEntry] = []
        for step in 0..<8 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 15, to: now) {
                entries.append(makeEntry(for: d))
            }
        }
        let next = Calendar.current.date(byAdding: .hour, value: 2, to: now) ?? now.addingTimeInterval(7200)
        completion(Timeline(entries: entries, policy: .after(next)))
    }

    private func makeEntry(for date: Date) -> TasbihWidgetEntry {
        let ud = WidgetStoreBridge.readDefaults
        let count = max(0, ud.integer(forKey: "widget.tasbihCount"))
        let cycle = ud.integer(forKey: "widget.tasbihCycle")
        let phraseIdx = max(0, ud.integer(forKey: "widget.tasbihPhraseIdx"))
        return TasbihWidgetEntry(
            date: date,
            count: count,
            cycle: [33, 99].contains(cycle) ? cycle : 33,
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
        return list[abs(entry.phraseOverrideIndex) % list.count]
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
                        .font(.system(size: 16, weight: .semibold).monospacedDigit())
                        .contentTransition(.numericText())
                }
                .gaugeStyle(.accessoryCircular)
                .widgetAccentable()
            }
            .buttonStyle(.plain)
            .invalidatableContent()
            .containerBackground(.clear, for: .widget)

        case .systemMedium:
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Button(intent: CycleWidgetTasbihPhraseIntent()) {
                            HStack(spacing: 3.5) {
                                Text(phrase.latin)
                                    .font(.system(size: 11.5, weight: .semibold))
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 8.5, weight: .semibold))
                            }
                            .foregroundStyle(p.secondaryInk)
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button(intent: ResetWidgetTasbihIntent()) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(p.secondaryInk.opacity(0.75))
                                .frame(width: 24, height: 24)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer(minLength: 0)

                    Text(phrase.arabic)
                        .font(.custom("AmiriQuran-Regular", size: 22))
                        .foregroundStyle(p.primaryInk)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    let totalLabel = AppLanguage.m(entry.language, en: "Total", id: "Total", nl: "Totaal", fr: "Total", de: "Gesamt", zh: "累计", ja: "合計")
                    Text("\(inCycle) / \(entry.cycle) · \(totalLabel) \(entry.count)")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                        .contentTransition(.numericText())
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button(intent: IncrementWidgetTasbihIntent()) {
                    ZStack {
                        Circle()
                            .stroke(p.hairline, lineWidth: 3.5)
                        Circle()
                            .trim(from: 0, to: max(0.03, frac))
                            .stroke(p.accent, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(inCycle)")
                            .font(.system(size: 26, weight: .semibold).monospacedDigit())
                            .foregroundStyle(p.primaryInk)
                            .contentTransition(.numericText())
                    }
                    .frame(width: 82, height: 82)
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
            .widgetURL(URL(string: "alquran://adhkar"))
            .containerBackground(for: .widget) { WidgetTactilePaperBackdrop(isDark: isDark, isMineralCeramic: true) }

        default:
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Button(intent: CycleWidgetTasbihPhraseIntent()) {
                        Text(phrase.latin)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(p.secondaryInk)
                            .lineLimit(1)
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 2)

                    Button(intent: ResetWidgetTasbihIntent()) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(p.secondaryInk.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 0)

                Button(intent: IncrementWidgetTasbihIntent()) {
                    VStack(spacing: 5) {
                        ZStack {
                            Circle()
                                .stroke(p.hairline, lineWidth: 3)
                            Circle()
                                .trim(from: 0, to: max(0.04, frac))
                                .stroke(p.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            Text("\(inCycle)")
                                .font(.system(size: 23, weight: .semibold).monospacedDigit())
                                .foregroundStyle(p.primaryInk)
                                .contentTransition(.numericText())
                        }
                        .frame(width: 60, height: 60)

                        Text(phrase.arabic)
                            .font(.custom("AmiriQuran-Regular", size: 15))
                            .foregroundStyle(p.primaryInk.opacity(0.9))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
            .containerBackground(for: .widget) { WidgetTactilePaperBackdrop(isDark: isDark, isMineralCeramic: true) }
        }
    }
}

struct AlQuranTasbihWidget: Widget {
    let kind: String = "AlQuranTasbihWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: TasbihProvider()) { entry in
            TasbihWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Tasbih", id: "Tasbih", nl: "Tasbih", fr: "Tasbih", de: "Tasbih", zh: "念珠", ja: "タスビーフ")
        )
        .description(
            AppLanguage.m(lang, en: "Count daily dhikr directly from your Home Screen.", id: "Hitung dzikir harian langsung dari Layar Utama.", nl: "Tel dagelijkse dhikr direct op je beginscherm.", fr: "Comptez votre dhikr directement sur l’écran d’accueil.", de: "Täglichen Dhikr direkt auf dem Home-Bildschirm zählen.", zh: "直接在主屏幕轻点计数每日赞念。", ja: "ホーム画面から直接ズィクルを数えられます。")
        )
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular])
    }
}

// MARK: - 3. Atmospheric Daily Qur'an Verse Widget & Minimalist Verse Variation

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
        let verse = AlQuranWidgetData.dailyVerse(for: now)
        let lang = AlQuranWidgetData.currentLanguage()
        var entries: [DailyVerseEntry] = []
        for step in 0..<12 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 15, to: now) {
                entries.append(DailyVerseEntry(date: d, verse: verse, language: lang))
            }
        }
        let nextReload = Calendar.current.date(byAdding: .hour, value: 2, to: now) ?? now.addingTimeInterval(7200)
        completion(Timeline(entries: entries, policy: .after(nextReload)))
    }
}

private struct DailyVerseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: DailyVerseEntry

    var body: some View {
        let isDark = (colorScheme == .dark)
        let p = WidgetSurfacePalette(isDark: isDark)
        let lang = entry.language
        let isLarge = (family == .systemLarge)
        let isSmall = (family == .systemSmall)
        let link = URL(string: "alquran://ayah/\(entry.verse.surahNumber)/\(entry.verse.ayahNumber)")

        VStack(alignment: .leading, spacing: isLarge ? 12 : 4) {
            HStack(alignment: .center) {
                Text(isSmall ? "\(entry.verse.surahNumber):\(entry.verse.ayahNumber)" : entry.verse.reference)
                    .font(.system(size: isLarge ? 12 : 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(p.accent)
                    .lineLimit(1)

                Spacer()

                Button(intent: CycleWidgetDailyVerseIntent()) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(p.secondaryInk.opacity(0.78))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 2)

            VStack(alignment: .leading, spacing: isLarge ? 12 : 5) {
                Text(entry.verse.arabic)
                    .font(.custom("AmiriQuran-Regular", size: isLarge ? 25 : (isSmall ? 16 : 18.5)))
                    .foregroundStyle(p.primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(isLarge ? 7 : 2.5)
                    .lineLimit(isLarge ? 5 : 2)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(entry.verse.translation(for: lang))
                    .font(.system(size: isLarge ? 14 : (isSmall ? 11 : 11.5), weight: .regular))
                    .foregroundStyle(p.secondaryInk)
                    .lineSpacing(isLarge ? 4 : 1.8)
                    .lineLimit(isLarge ? 5 : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 0)
        }
        .widgetURL(link)
        .containerBackground(for: .widget) { WidgetTactilePaperBackdrop(isDark: isDark) }
    }
}

struct AlQuranDailyVerseWidget: Widget {
    let kind: String = "AlQuranDailyVerseWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: DailyVerseProvider()) { entry in
            DailyVerseWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Daily Verse", id: "Ayat Hari Ini", nl: "Vers van de dag", fr: "Verset du jour", de: "Vers des Tages", zh: "每日经文", ja: "今日の聖句")
        )
        .description(
            AppLanguage.m(lang, en: "Curated Qur'anic verse on warm archival paper texture.", id: "Ayat pilihan Al-Qur'an di atas tekstur kertas mushaf asli.", nl: "Gekozen Koranvers op warme papiertextuur.", fr: "Verset du Coran sur une texture de papier d’archive.", de: "Ausgewählter Koranvers auf warmer Papiertextur.", zh: "温润典藏纸质纹理上的精选古兰经文。", ja: "温かみのある紙質テクスチャ上のクルアーン聖句。")
        )
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - 3B. Pure Minimalist Variation: Minimal Verse Widget (Small, Medium, Large)

private struct MinimalVerseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: DailyVerseEntry

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let lang = entry.language
        let link = URL(string: "alquran://ayah/\(entry.verse.surahNumber)/\(entry.verse.ayahNumber)")

        switch family {
        case .systemSmall:
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.verse.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 16))
                    .foregroundStyle(p.primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Spacer(minLength: 2)

                Text(entry.verse.translation(for: lang))
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(p.secondaryInk)
                    .lineSpacing(1.5)
                    .lineLimit(3)

                Text("\(entry.verse.surahNumber):\(entry.verse.ayahNumber)")
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(p.secondaryInk.opacity(0.65))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(link)
            .containerBackground(p.minimalistMatteCanvas, for: .widget)

        case .systemLarge:
            VStack(alignment: .leading, spacing: 14) {
                Spacer(minLength: 4)

                Text(entry.verse.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 26))
                    .foregroundStyle(p.primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(8)
                    .lineLimit(5)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(entry.verse.translation(for: lang))
                    .font(.system(size: 14.5, weight: .regular))
                    .foregroundStyle(p.secondaryInk)
                    .lineSpacing(4.5)
                    .lineLimit(5)

                Spacer(minLength: 4)

                Text(entry.verse.reference)
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(p.secondaryInk.opacity(0.7))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(link)
            .containerBackground(p.minimalistMatteCanvas, for: .widget)

        default:
            VStack(alignment: .leading, spacing: 6) {
                Spacer(minLength: 0)

                Text(entry.verse.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 19))
                    .foregroundStyle(p.primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(3)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(entry.verse.translation(for: lang))
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(p.secondaryInk)
                    .lineSpacing(2)
                    .lineLimit(2)

                Spacer(minLength: 0)

                Text(entry.verse.reference)
                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(p.secondaryInk.opacity(0.68))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(link)
            .containerBackground(p.minimalistMatteCanvas, for: .widget)
        }
    }
}

struct AlQuranMinimalVerseWidget: Widget {
    let kind: String = "AlQuranMinimalVerseWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: DailyVerseProvider()) { entry in
            MinimalVerseWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Verse · Minimal", id: "Ayat · Minimalis", nl: "Vers · Minimaal", fr: "Verset · Minimal", de: "Vers · Minimal", zh: "经文 · 极简", ja: "聖句 · ミニマル")
        )
        .description(
            AppLanguage.m(lang, en: "Quiet book-page typography with zero chrome.", id: "Tampilan halaman buku yang bersih dan hening tanpa ornamen.", nl: "Rustige boekpagina-typografie zonder poespas.", fr: "Typographie de livre silencieuse sans ornement.", de: "Ruhige Buchseiten-Typografie ohne Zierrat.", zh: "宛如书页的静谧极简经文排版。", ja: "書物のページのように静かでミニマルな聖句表示。")
        )
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - 4. Last Read & Khatam Pace Widget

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
    func placeholder(in context: Context) -> ReadingProgressEntry { loadEntry(for: Date()) }

    func getSnapshot(in context: Context, completion: @escaping (ReadingProgressEntry) -> Void) {
        completion(loadEntry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ReadingProgressEntry>) -> Void) {
        let now = Date()
        var entries: [ReadingProgressEntry] = []
        for step in 0..<8 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 15, to: now) {
                entries.append(loadEntry(for: d))
            }
        }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(3600))))
    }

    private func loadEntry(for date: Date) -> ReadingProgressEntry {
        let ud = WidgetStoreBridge.readDefaults
        return ReadingProgressEntry(
            date: date,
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
        let verseWord = AppLanguage.m(lang, en: "Verse", id: "Ayat", nl: "Vers", fr: "Verset", de: "Vers", zh: "第", ja: "第")
        let verseText = (lang == .chinese || lang == .japanese)
            ? "\(verseWord) \(entry.ayahNumber) \(lang == .chinese ? "节" : "節")"
            : "\(verseWord) \(entry.ayahNumber)"
        let pageText = AppLanguage.pageLabel(lang, entry.pageNumber)
        let pct = Int((min(1.0, Double(entry.allTimePages) / 604.0) * 100.0).rounded())
        let dailyFrac = min(1.0, Double(entry.todayPages) / Double(max(1, entry.dailyGoal)))

        switch family {
        case .accessoryCircular:
            Gauge(value: dailyFrac) {
                Text(AppLanguage.m(lang, en: "PG", id: "HAL", nl: "PG", fr: "PG", de: "S.", zh: "页", ja: "頁")).font(.system(size: 8))
            } currentValueLabel: {
                Text("\(entry.todayPages)").font(.system(size: 16, weight: .semibold).monospacedDigit())
            }
            .gaugeStyle(.accessoryCircular)
            .widgetAccentable()
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(.clear, for: .widget)

        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2.5) {
                Text(entry.surahName)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("\(verseText) · \(pageText)")
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)
                ProgressView(value: dailyFrac)
                    .progressViewStyle(.linear)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(.clear, for: .widget)

        case .systemMedium:
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(AppLanguage.m(lang, en: "Continue Reading", id: "Lanjut Baca", nl: "Verder lezen", fr: " Continuer", de: "Weiterlesen", zh: "继续诵读", ja: "続きを読む").trimmingCharacters(in: .whitespaces))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(p.secondaryInk)

                    Text(entry.surahName)
                        .font(.system(size: 20, weight: .semibold))
                        .tracking(-0.3)
                        .foregroundStyle(p.primaryInk)
                        .lineLimit(1)

                    Text("\(verseText) · \(pageText)")
                        .font(.system(size: 12, weight: .regular).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)

                    Spacer(minLength: 2)

                    Text(entry.surahArabic)
                        .font(.custom("AmiriQuran-Regular", size: 22))
                        .foregroundStyle(p.primaryInk.opacity(0.85))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 8) {
                    ZStack {
                        Circle().stroke(p.hairline, lineWidth: 3.5)
                        Circle()
                            .trim(from: 0, to: max(0.05, dailyFrac))
                            .stroke(p.accent, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 0) {
                            Text("\(entry.todayPages)/\(entry.dailyGoal)")
                                .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(p.primaryInk)
                                .contentTransition(.numericText())
                            Text("\(pct)%")
                                .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(p.secondaryInk)
                        }
                    }
                    .frame(width: 64, height: 64)

                    Button(intent: LogWidgetPageReadIntent()) {
                        Text(AppLanguage.m(lang, en: "+1 Page", id: "+1 Hal", nl: "+1 Pag.", fr: "+1 Page", de: "+1 Seite", zh: "+1 页", ja: "+1 頁"))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(p.accent)
                            .padding(.horizontal, 11)
                            .frame(height: 25)
                            .background(p.subtlePillFill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(for: .widget) { WidgetTactilePaperBackdrop(isDark: colorScheme == .dark) }

        default:
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(AppLanguage.m(lang, en: "Last Read", id: "Terakhir Baca", nl: "Verder lezen", fr: "Lecture", de: "Weiterlesen", zh: "上次阅读", ja: "前回の続き"))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(p.secondaryInk)
                        .lineLimit(1)

                    Spacer()

                    Button(intent: LogWidgetPageReadIntent()) {
                        Text("+1")
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(p.accent)
                            .padding(.horizontal, 7)
                            .frame(height: 20)
                            .background(p.subtlePillFill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 4)

                Text(entry.surahName)
                    .font(.system(size: 17, weight: .semibold))
                    .tracking(-0.3)
                    .foregroundStyle(p.primaryInk)
                    .lineLimit(1)

                Text("\(verseText) · \(pageText)")
                    .font(.system(size: 11, weight: .regular).monospacedDigit())
                    .foregroundStyle(p.secondaryInk)

                ProgressView(value: max(0.04, dailyFrac))
                    .tint(p.accent)
                    .padding(.top, 3)

                Text("\(entry.todayPages)/\(entry.dailyGoal) · \(pct)%")
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(p.secondaryInk)
                    .contentTransition(.numericText())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://lastread"))
            .containerBackground(for: .widget) { WidgetTactilePaperBackdrop(isDark: colorScheme == .dark) }
        }
    }
}

struct AlQuranReadingWidget: Widget {
    let kind: String = "AlQuranReadingWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: ReadingProgressProvider()) { entry in
            ReadingProgressWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Last Read & Khatam", id: "Terakhir Baca & Khatam", nl: "Verder lezen & Khatam", fr: "Lecture & Khatam", de: "Weiterlesen & Khatam", zh: "继续阅读与通读", ja: "前回の続き・ハタム")
        )
        .description(
            AppLanguage.m(lang, en: "Resume your last verse and track daily Khatam pages.", id: "Lanjutkan ayat terakhir dan pantau target halaman Khatam.", nl: "Hervat je laatste vers en volg je dagelijkse Khatam.", fr: "Reprenez votre lecture et suivez vos pages Khatam.", de: "Letzten Vers fortsetzen und tägliche Khatam-Seiten zählen.", zh: "快速回到上次经文并记录每日通读页数。", ja: "前回の節から再開し、日々のハタム進捗を記録します。")
        )
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

// MARK: - 5. Daily Worship & Fasting Horizon Widget (Small Fasting Sky + Medium 5 Prayers & Fasting!)

private struct WorshipTrackerEntry: TimelineEntry {
    let date: Date
    let snapshot: PrayerSnapshot
    let hijriDay: Int
    let completed: Set<String>
    let fastedToday: Bool
    let isRamadan: Bool
    let qadhaRemaining: Int
    let maghribTime: String
    let imsakTime: String
    let language: AppLanguage
}

private struct WorshipTrackerProvider: TimelineProvider {
    func placeholder(in context: Context) -> WorshipTrackerEntry { loadEntry(for: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (WorshipTrackerEntry) -> Void) { completion(loadEntry(for: Date())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<WorshipTrackerEntry>) -> Void) {
        let now = Date()
        var entries: [WorshipTrackerEntry] = []
        for step in 0..<8 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 15, to: now) {
                entries.append(loadEntry(for: d))
            }
        }
        let next = Calendar.current.date(byAdding: .hour, value: 2, to: now) ?? now.addingTimeInterval(7200)
        completion(Timeline(entries: entries, policy: .after(next)))
    }

    private func loadEntry(for date: Date) -> WorshipTrackerEntry {
        let ud = WidgetStoreBridge.readDefaults
        let presetID = ud.string(forKey: "widget.prayerCityPresetID") ?? PrayerCityPreset.autoID
        let lang = AlQuranWidgetData.currentLanguage()
        let snap = QuranPrayerCalculator.snapshot(now: date, presetID: presetID)
        let hijri = AlQuranWidgetData.hijriInfo(for: date, lang: lang)
        return WorshipTrackerEntry(
            date: date,
            snapshot: snap,
            hijriDay: hijri.day,
            completed: AlQuranWidgetData.completedPrayersToday(),
            fastedToday: AlQuranWidgetData.fastedToday(),
            isRamadan: ud.bool(forKey: "widget.isRamadan"),
            qadhaRemaining: max(0, ud.integer(forKey: "widget.qadhaRemaining")),
            maghribTime: snap.formattedTime(snap.maghribTime),
            imsakTime: snap.formattedTime(snap.imsakTime),
            language: lang
        )
    }
}

private struct WorshipTrackerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WorshipTrackerEntry

    private let obligatoryPrayers: [PrayerKind] = [.fajr, .dhuhr, .asr, .maghrib, .isha]

    private var fastingWindowProgress: Double {
        let start = entry.snapshot.imsakTime
        let end = entry.snapshot.maghribTime
        guard end > start else { return 0.0 }
        if entry.date <= start { return 0.0 }
        if entry.date >= end { return 1.0 }
        return min(1.0, max(0.0, entry.date.timeIntervalSince(start) / end.timeIntervalSince(start)))
    }

    var body: some View {
        let lang = entry.language
        let skyPrimary = Color.white
        let skySecondary = Color.white.opacity(0.75)
        let skyEmerald = Color(red: 0.44, green: 0.94, blue: 0.72)
        let skyGold = Color(red: 0.98, green: 0.88, blue: 0.64)
        let doneCount = obligatoryPrayers.filter { entry.completed.contains($0.rawValue) }.count

        if family == .systemSmall {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center) {
                    Text(
                        entry.isRamadan
                            ? AppLanguage.m(lang, en: "Ramadan", id: "Ramadhan", nl: "Ramadan", fr: "Ramadan", de: "Ramadan", zh: "斋月", ja: "ラマダン")
                            : AppLanguage.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食")
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(skyGold)
                    .lineLimit(1)

                    Spacer(minLength: 4)

                    Button(intent: ToggleWidgetFastingIntent()) {
                        Image(systemName: entry.fastedToday ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(entry.fastedToday ? skyEmerald : Color.white.opacity(0.46))
                    }
                    .buttonStyle(.plain)
                    .invalidatableContent()
                }

                Spacer(minLength: 8)

                Text(entry.maghribTime)
                    .font(.system(size: 27, weight: .semibold).monospacedDigit())
                    .tracking(-0.8)
                    .foregroundStyle(skyPrimary)

                Text("\(AppLanguage.imsakWord(lang)) \(entry.imsakTime) · \(AppLanguage.maghribWord(lang))")
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(skySecondary)
                    .lineLimit(1)

                ProgressView(value: max(0.05, fastingWindowProgress))
                    .tint(entry.fastedToday ? skyEmerald : skyGold)
                    .padding(.top, 2)

                if entry.qadhaRemaining > 0 && !entry.isRamadan {
                    Text(AppLanguage.m(lang, en: "Qadha: \(entry.qadhaRemaining) left", id: "Qadha: sisa \(entry.qadhaRemaining)", nl: "Qadha: \(entry.qadhaRemaining) over", fr: "Qadha : \(entry.qadhaRemaining)", de: "Qadha: \(entry.qadhaRemaining) offen", zh: "补斋剩余 \(entry.qadhaRemaining) 天", ja: "カダー残り\(entry.qadhaRemaining)日"))
                        .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(for: .widget) {
                WidgetAstronomicalSkyBackdrop(
                    date: entry.date,
                    snapshot: entry.snapshot,
                    hijriDay: entry.hijriDay,
                    bodyAnchorRegion: CGRect(x: 0.42, y: 0.22, width: 0.44, height: 0.22),
                    celestialSize: 38
                )
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(AppLanguage.m(lang, en: "Daily Worship", id: "Ibadah Harian", nl: "Dagelijkse aanbidding", fr: "Adoration quotidienne", de: "Tägliche Gebete", zh: "每日功修", ja: "日々の礼拝"))
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(skyPrimary)
                        Text("\(doneCount)/5 " + AppLanguage.m(lang, en: "prayers", id: "sholat", nl: "gebeden", fr: "prières", de: "Gebete", zh: "番礼拜", ja: "礼拝"))
                            .font(.system(size: 11, weight: .regular).monospacedDigit())
                            .foregroundStyle(skySecondary)
                    }

                    Spacer()

                    Button(intent: ToggleWidgetFastingIntent()) {
                        HStack(spacing: 4.5) {
                            Image(systemName: entry.fastedToday ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 11, weight: .semibold))
                            Text(
                                entry.isRamadan
                                    ? AppLanguage.m(lang, en: "Ramadan", id: "Ramadhan", nl: "Ramadan", fr: "Ramadan", de: "Ramadan", zh: "斋月", ja: "ラマダン")
                                    : AppLanguage.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食")
                            )
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(entry.fastedToday ? Color(red: 0.04, green: 0.14, blue: 0.10) : skyPrimary)
                        .padding(.horizontal, 10.5)
                        .frame(height: 26)
                        .background(entry.fastedToday ? skyEmerald : Color.white.opacity(0.15), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .invalidatableContent()
                }

                HStack(spacing: 6) {
                    ForEach(obligatoryPrayers) { pKind in
                        let isDone = entry.completed.contains(pKind.rawValue)
                        Button(intent: ToggleWidgetPrayerIntent(prayerID: pKind.rawValue)) {
                            VStack(spacing: 5) {
                                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 14.5, weight: .medium))
                                    .foregroundStyle(isDone ? skyEmerald : Color.white.opacity(0.45))
                                Text(pKind.shortLabel(for: lang))
                                    .font(.system(size: 10, weight: isDone ? .semibold : .regular))
                                    .foregroundStyle(isDone ? skyPrimary : skySecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 49)
                            .background(
                                isDone ? skyEmerald.opacity(0.22) : Color.white.opacity(0.11),
                                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                        .invalidatableContent()
                    }
                }

                HStack {
                    Text("\(AppLanguage.imsakWord(lang)) \(entry.imsakTime)")
                    Spacer()
                    if entry.qadhaRemaining > 0 && !entry.isRamadan {
                        Text("Qadha \(entry.qadhaRemaining)")
                            .foregroundStyle(skyGold)
                        Spacer()
                    }
                    Text("\(AppLanguage.maghribWord(lang)) \(entry.maghribTime)")
                }
                .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                .foregroundStyle(skySecondary)
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(for: .widget) {
                WidgetAstronomicalSkyBackdrop(
                    date: entry.date,
                    snapshot: entry.snapshot,
                    hijriDay: entry.hijriDay,
                    bodyAnchorRegion: CGRect(x: 0.36, y: 0.12, width: 0.28, height: 0.16),
                    celestialSize: 34
                )
            }
        }
    }
}

struct AlQuranWorshipTrackerWidget: Widget {
    let kind: String = "AlQuranWorshipTrackerWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: WorshipTrackerProvider()) { entry in
            WorshipTrackerWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Prayers & Fasting", id: "Sholat & Puasa", nl: "Gebed & Vasten", fr: "Prières & Jeûne", de: "Gebet & Fasten", zh: "礼拜与斋戒", ja: "礼拝と断食")
        )
        .description(
            AppLanguage.m(lang, en: "Check off daily prayers and track fasting with real celestial horizon.", id: "Catat sholat lima waktu dan puasa dengan posisi langit matahari & bulan.", nl: "Vink dagelijkse gebeden en vasten af met echt hemelverloop.", fr: "Cochez vos prières et suivez le jeûne sous un horizon céleste réel.", de: "Tägliche Gebete und Fasten mit echtem Sonnen- und Mondverlauf.", zh: "真实日月天际线下的每日五番礼拜与斋戒打卡。", ja: "太陽と月の軌跡とともに礼拝と断食をワンタップ記録。")
        )
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 6. Photorealistic Selenographic Hijri Calendar & Moon Phase Widget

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
        var entries: [HijriCalendarEntry] = []
        for step in 0..<8 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 20, to: now) {
                entries.append(makeEntry(for: d))
            }
        }
        let next = Calendar.current.date(byAdding: .hour, value: 3, to: now) ?? now.addingTimeInterval(10800)
        completion(Timeline(entries: entries, policy: .after(next)))
    }

    private func makeEntry(for date: Date) -> HijriCalendarEntry {
        let lang = AlQuranWidgetData.currentLanguage()
        let info = AlQuranWidgetData.hijriInfo(for: date, lang: lang)
        let weekday = Calendar.current.component(.weekday, from: date)
        let hint: String? = {
            if weekday == 6 { return AppLanguage.m(lang, en: "Jumu'ah · Al-Kahf", id: "Jum'at · Al-Kahfi", nl: "Jumu'ah · Al-Kahf", fr: "Joumou'a · Al-Kahf", de: "Jumu'ah · Al-Kahf", zh: "主麻日 · 山洞章", ja: "金曜 · 洞窟章") }
            if (13...15).contains(info.day) { return AppLanguage.m(lang, en: "Ayyamul Bidh", id: "Puasa Ayyamul Bidh", nl: "Ayyamul Bidh", fr: "Jours Blancs", de: "Ayyamul Bidh", zh: "白昼三日斋", ja: "アイヤームル・ビード") }
            if weekday == 2 || weekday == 5 { return AppLanguage.m(lang, en: "Sunnah Fast", id: "Puasa Sunnah", nl: "Sunnah-vasten", fr: "Jeûne sounnah", de: "Sunnah-Fasten", zh: "圣行斋日", ja: "スンナ断食日") }
            return nil
        }()
        return HijriCalendarEntry(date: date, monthName: info.monthName, day: info.day, year: info.year, fullText: info.text, sunnahHint: hint, language: lang)
    }
}

private struct HijriCalendarWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: HijriCalendarEntry

    var body: some View {
        switch family {
        case .accessoryInline:
            Label(entry.fullText, systemImage: "moon.stars")
                .widgetURL(URL(string: "alquran://agenda"))
                .containerBackground(.clear, for: .widget)

        default:
            let clampedDay = max(1, min(30, entry.day))
            let illumination = max(0.07, min(1.0, sin((Double(clampedDay) / 29.53) * Double.pi)))
            let isWaxing = clampedDay <= 15

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .top) {
                    WidgetSelenographicMoonOrb(
                        illumination: illumination,
                        diameter: 56,
                        isWaxing: isWaxing,
                        glowIntensity: 1.18
                    )
                    .padding(.top, -2)
                    .padding(.leading, -2)

                    Spacer()

                    Text(AppLanguage.hijriYearLabel(entry.language, entry.year))
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(Color.white.opacity(0.68))
                        .padding(.top, 2)
                }

                Spacer(minLength: 4)

                Text("\(entry.day)")
                    .font(.system(size: 33, weight: .semibold).monospacedDigit())
                    .tracking(-1.0)
                    .foregroundStyle(Color.white)

                Text(entry.monthName)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.92))
                    .lineLimit(1)

                if let hint = entry.sunnahHint {
                    Text(hint)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color(red: 0.98, green: 0.88, blue: 0.64))
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://agenda"))
            .containerBackground(for: .widget) { WidgetNocturnalLunarBackdrop() }
        }
    }
}

struct AlQuranHijriCalendarWidget: Widget {
    let kind: String = "AlQuranHijriCalendarWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: HijriCalendarProvider()) { entry in
            HijriCalendarWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Hijri & Moon Phase", id: "Hijriah & Fase Bulan", nl: "Hijri & Maanfase", fr: "Hégire & Lune", de: "Hijri & Mondphase", zh: "伊历与真实月相", ja: "ヒジュラ暦と月相")
        )
        .description(
            AppLanguage.m(lang, en: "Today's Hijri date with a realistic selenographic lunar phase.", id: "Tanggal Hijriah hari ini lengkap dengan visual bulan asli.", nl: "De Hijri-datum van vandaag met realistische maanfase.", fr: "Date hégirienne du jour avec phase lunaire réaliste.", de: "Heutiges Hijri-Datum mit realistischer Mondoberfläche.", zh: "今日伊斯兰历日期与真实月面月相。", ja: "リアルな月面と月齢で表示する今日のヒジュラ暦。")
        )
        .supportedFamilies([.systemSmall, .accessoryInline])
    }
}

// MARK: - 6B. Photorealistic Selenographic Lunar Streak & Consistency Widget ("Me" Moon Card on Home Screen!)

private struct LunarStreakWidgetEntry: TimelineEntry {
    let date: Date
    let streakDays: Int
    let todayPages: Int
    let dailyGoal: Int
    let prayersDone: Int
    let fastedToday: Bool
    let language: AppLanguage
}

private struct LunarStreakTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> LunarStreakWidgetEntry { loadEntry(for: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (LunarStreakWidgetEntry) -> Void) { completion(loadEntry(for: Date())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<LunarStreakWidgetEntry>) -> Void) {
        let now = Date()
        var entries: [LunarStreakWidgetEntry] = []
        for step in 0..<6 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 20, to: now) {
                entries.append(loadEntry(for: d))
            }
        }
        let next = Calendar.current.date(byAdding: .hour, value: 2, to: now) ?? now.addingTimeInterval(7200)
        completion(Timeline(entries: entries, policy: .after(next)))
    }

    private func loadEntry(for date: Date) -> LunarStreakWidgetEntry {
        let ud = WidgetStoreBridge.readDefaults
        let obligatory: Set<String> = ["fajr", "dhuhr", "asr", "maghrib", "isha"]
        let prayers = AlQuranWidgetData.completedPrayersToday().intersection(obligatory).count
        let goal = ud.integer(forKey: "widget.dailyPageGoal")
        return LunarStreakWidgetEntry(
            date: date,
            streakDays: max(0, ud.integer(forKey: "widget.streakDays")),
            todayPages: max(0, ud.integer(forKey: "widget.readPagesTodayCount")),
            dailyGoal: max(1, goal == 0 ? 4 : goal),
            prayersDone: prayers,
            fastedToday: AlQuranWidgetData.fastedToday(),
            language: AlQuranWidgetData.currentLanguage()
        )
    }
}

private struct LunarStreakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LunarStreakWidgetEntry

    var body: some View {
        let lang = entry.language
        let illum = WidgetLunarPhaseMath.streakIllumination(for: entry.streakDays)
        let phaseTitle = WidgetLunarPhaseMath.streakPhaseTitle(streakDays: entry.streakDays, lang: lang)
        let cycleProgress: Double = {
            guard entry.streakDays > 0 else { return 0.06 }
            let cycleDay = ((entry.streakDays - 1) % 30) + 1
            return max(0.08, min(1.0, Double(cycleDay) / 30.0))
        }()
        let daysWord: String = {
            switch lang {
            case .indonesian: return "hari"
            case .english: return entry.streakDays == 1 ? "day" : "days"
            case .dutch: return entry.streakDays == 1 ? "dag" : "dagen"
            case .french: return entry.streakDays == 1 ? "jour" : "jours"
            case .german: return entry.streakDays == 1 ? "Tag" : "Tage"
            case .chinese: return "天"
            case .japanese: return "日"
            }
        }()

        if family == .systemMedium {
            HStack(spacing: 16) {
                WidgetSelenographicMoonOrb(
                    illumination: illum,
                    diameter: 96,
                    isWaxing: true,
                    glowIntensity: 1.25
                )
                .padding(.leading, 2)

                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(AppLanguage.m(lang, en: "Streak", id: "Streak", nl: "Reeks", fr: "Série", de: "Serie", zh: "连续", ja: "連続"))
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.68))

                        Spacer()

                        Text(phaseTitle)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color(red: 0.98, green: 0.90, blue: 0.70))
                            .lineLimit(1)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("\(entry.streakDays)")
                            .font(.system(size: 30, weight: .bold).monospacedDigit())
                            .tracking(-0.8)
                            .foregroundStyle(Color.white)
                        Text(daysWord)
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.75))

                        Spacer()

                        Button(intent: LogWidgetPageReadIntent()) {
                            Text(AppLanguage.m(lang, en: "+1 Page", id: "+1 Hal", nl: "+1 Pag.", fr: "+1 Page", de: "+1 Seite", zh: "+1 页", ja: "+1 頁"))
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(Color.white)
                                .padding(.horizontal, 10)
                                .frame(height: 24)
                                .background(Color.white.opacity(0.15), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .invalidatableContent()
                    }

                    GeometryReader { barGeo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.14))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.76, green: 0.86, blue: 1.0),
                                            Color(red: 1.0, green: 0.95, blue: 0.80)
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(10, barGeo.size.width * cycleProgress))
                        }
                    }
                    .frame(height: 5)

                    HStack {
                        Text("\(entry.prayersDone)/5 " + AppLanguage.m(lang, en: "prayers", id: "sholat", nl: "gebeden", fr: "prières", de: "Gebete", zh: "礼拜", ja: "礼拝"))
                        Spacer()
                        Text("\(entry.todayPages)/\(entry.dailyGoal) " + AppLanguage.m(lang, en: "pages", id: "hal", nl: "p.", fr: "p.", de: "S.", zh: "页", ja: "頁"))
                    }
                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(Color.white.opacity(0.68))
                }
            }
            .widgetURL(URL(string: "alquran://agenda"))
            .containerBackground(for: .widget) { WidgetNocturnalLunarBackdrop() }
        } else {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top) {
                    WidgetSelenographicMoonOrb(
                        illumination: illum,
                        diameter: 66,
                        isWaxing: true,
                        glowIntensity: 1.25
                    )
                    .padding(.top, -2)
                    .padding(.leading, -2)

                    Spacer(minLength: 4)

                    Text(AppLanguage.m(lang, en: "Streak", id: "Streak", nl: "Reeks", fr: "Série", de: "Serie", zh: "连续", ja: "連続"))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.64))
                        .padding(.top, 2)
                }

                Spacer(minLength: 4)

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(entry.streakDays)")
                        .font(.system(size: 29, weight: .bold).monospacedDigit())
                        .tracking(-0.8)
                        .foregroundStyle(Color.white)
                    Text(daysWord)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.76))
                }

                Text(phaseTitle)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.98, green: 0.90, blue: 0.70))
                    .lineLimit(1)

                GeometryReader { barGeo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.15))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.76, green: 0.86, blue: 1.0),
                                        Color(red: 1.0, green: 0.95, blue: 0.80)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(8, barGeo.size.width * cycleProgress))
                    }
                }
                .frame(height: 4.5)
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://agenda"))
            .containerBackground(for: .widget) { WidgetNocturnalLunarBackdrop() }
        }
    }
}

struct AlQuranLunarStreakWidget: Widget {
    let kind: String = "AlQuranLunarStreakWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: LunarStreakTimelineProvider()) { entry in
            LunarStreakWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Lunar Streak", id: "Streak Bulan", nl: "Maanreeks", fr: "Série lunaire", de: "Mondserie", zh: "月相连续打卡", ja: "月相ストリーク")
        )
        .description(
            AppLanguage.m(lang, en: "Watch a realistic glowing moon wax fuller as your daily streak grows.", id: "Fase bulan bercahaya asli yang tumbuh penuh seiring konsistensi harianmu.", nl: "Zie een realistische maan groeien met je dagelijkse reeks.", fr: "Une lune réaliste qui croît au fil de votre régularité quotidienne.", de: "Ein realistischer Mond, der mit Ihrer täglichen Serie wächst.", zh: "真实发光月相随你的每日坚持渐盈圆满。", ja: "日々の継続に合わせて満ちていくリアルな月面ウィジェット。")
        )
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 7. Interactive Morning & Evening Adhkar Widget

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
            title: { AppLanguage.m($0, en: "Forgiveness", id: "Istighfar", nl: "Vergeving", fr: "Pardon", de: "Vergebung", zh: "求恕词", ja: "イスティグファール") },
            arabic: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ",
            meaning: { AppLanguage.m($0, en: "I seek Allah's forgiveness and turn to Him.", id: "Aku memohon ampun kepada Allah dan bertaubat kepada-Nya.", nl: "Ik vraag Allah om vergeving en keer mij tot Hem.", fr: "Je demande pardon à Allah et je me repens à Lui.", de: "Ich bitte Allah um Vergebung und wende mich Ihm zu.", zh: "我向真主求饶并向他悔罪。", ja: "アッラーに赦しを求め、かれに悔い改めます。") },
            target: 3
        ),
        AdhkarWidgetCardItem(
            title: { AppLanguage.m($0, en: "Reliance", id: "Tawakkal", nl: "Vertrouwen", fr: "Confiance", de: "Gottvertrauen", zh: "托靠真主", ja: "タワックル") },
            arabic: "حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ",
            meaning: { AppLanguage.m($0, en: "Sufficient for me is Allah; there is no deity except Him.", id: "Cukuplah Allah bagiku; tiada Tuhan selain Dia.", nl: "Allah volstaat voor mij; er is geen god dan Hij.", fr: "Allah me suffit ; il n’y a de divinité que Lui.", de: "Allah genügt mir; es gibt keinen Gott außer Ihm.", zh: "真主是使我满足的，除他外绝无应受崇拜的。", ja: "アッラーだけで私には十分である。かれの他に神はない。") },
            target: 3
        )
    ]

    func placeholder(in context: Context) -> AdhkarWidgetEntry { loadEntry(for: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (AdhkarWidgetEntry) -> Void) { completion(loadEntry(for: Date())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<AdhkarWidgetEntry>) -> Void) {
        let now = Date()
        var entries: [AdhkarWidgetEntry] = []
        for step in 0..<8 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 15, to: now) {
                entries.append(loadEntry(for: d))
            }
        }
        let next = Calendar.current.date(byAdding: .hour, value: 2, to: now) ?? now.addingTimeInterval(7200)
        completion(Timeline(entries: entries, policy: .after(next)))
    }

    private func loadEntry(for date: Date) -> AdhkarWidgetEntry {
        let ud = WidgetStoreBridge.readDefaults
        let today = WidgetStoreBridge.todayKey()
        let isToday = (ud.string(forKey: "widget.adhkarDate") == today)
        let idx = isToday ? (max(0, ud.integer(forKey: "widget.adhkarIdx")) % Self.items.count) : 0
        let count = isToday ? max(0, ud.integer(forKey: "widget.adhkarCount")) : 0
        return AdhkarWidgetEntry(
            date: date,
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
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(p.secondaryInk)
                    Spacer()
                    Text("\(entry.itemIndex + 1)/\(list.count)")
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                }

                Spacer(minLength: 0)

                Text(item.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 21.5))
                    .foregroundStyle(p.primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(item.meaning(lang))
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(p.secondaryInk)
                    .lineLimit(1)

                Button(intent: CountWidgetAdhkarIntent()) {
                    HStack {
                        Text(AppLanguage.m(lang, en: "Count", id: "Hitung", nl: "Tel", fr: "Compter", de: "Zählen", zh: "计数", ja: "数える"))
                            .font(.system(size: 11.5, weight: .semibold))
                        Spacer()
                        Text("\(entry.count) / \(item.target)")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .contentTransition(.numericText())
                    }
                    .foregroundStyle(p.accent)
                    .padding(.horizontal, 12)
                    .frame(height: 27)
                    .background(p.subtlePillFill, in: Capsule())
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
            .widgetURL(URL(string: "alquran://adhkar"))
            .containerBackground(for: .widget) { WidgetTactilePaperBackdrop(isDark: colorScheme == .dark, isMineralCeramic: true) }
        } else {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(AppLanguage.m(lang, en: "Adhkar", id: "Dzikir", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "赞念", ja: "ズィクル"))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(p.secondaryInk)
                    Spacer()
                    Text("\(entry.itemIndex + 1)/\(list.count)")
                        .font(.system(size: 10, weight: .medium).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                }

                Spacer(minLength: 0)

                Text(item.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 17.5))
                    .foregroundStyle(p.primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Spacer(minLength: 0)

                Button(intent: CountWidgetAdhkarIntent()) {
                    HStack {
                        Text(AppLanguage.m(lang, en: "Count", id: "Hitung", nl: "Tel", fr: "Compter", de: "Zählen", zh: "计数", ja: "数える"))
                            .font(.system(size: 11, weight: .semibold))
                        Spacer()
                        Text("\(entry.count)/\(item.target)")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .contentTransition(.numericText())
                    }
                    .foregroundStyle(p.accent)
                    .padding(.horizontal, 10)
                    .frame(height: 25)
                    .background(p.subtlePillFill, in: Capsule())
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
            .widgetURL(URL(string: "alquran://adhkar"))
            .containerBackground(for: .widget) { WidgetTactilePaperBackdrop(isDark: colorScheme == .dark, isMineralCeramic: true) }
        }
    }
}

struct AlQuranAdhkarWidget: Widget {
    let kind: String = "AlQuranAdhkarWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: AdhkarWidgetProvider()) { entry in
            AdhkarWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Adhkar", id: "Dzikir Harian", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "每日赞念", ja: "日々のズィクル")
        )
        .description(
            AppLanguage.m(lang, en: "Morning and evening remembrance right on your Home Screen.", id: "Dzikir pagi dan petang langsung dari Layar Utama.", nl: "Ochtend- en avond-adhkar direct op je beginscherm.", fr: "Adhkar du matin et du soir sur votre écran d’accueil.", de: "Morgen- und Abend-Adhkar direkt auf dem Home-Bildschirm.", zh: "在主屏幕随时诵念早晚赞词。", ja: "朝夕のズィクルをホーム画面で手軽に。")
        )
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 8. Authentic Apple First-Party Lock Screen & Dynamic Island Live Activities (Zero Border Soup!)

private struct LockScreenPrayerLiveActivityBanner: View {
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let state: QuranPrayerActivityAttributes.ContentState
    let cityName: String

    var body: some View {
        let isDark = isLuminanceReduced || (systemScheme == .dark)
        let p = WidgetSurfacePalette(isDark: isDark, themeRaw: state.themeRaw)
        let primaryInk = p.lockScreenPrimaryInk
        let secondaryInk = p.lockScreenSecondaryInk
        let accent = p.lockScreenAccent
        let emerald = p.emerald
        let window = min(state.windowStart, state.targetTime)...max(state.windowStart.addingTimeInterval(1), state.targetTime)

        VStack(alignment: .leading, spacing: 11) {
            // Clean 2-column Apple Clock / Weather editorial balance
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 5.5) {
                        Image(systemName: state.prayerSystemIcon)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(accent)
                        Text(state.prayerName)
                            .font(.system(size: 19, weight: .semibold))
                            .tracking(-0.35)
                            .foregroundStyle(primaryInk)
                    }

                    Text("\(cityName) · \(state.hijriDateText)")
                        .font(.system(size: 11.5, weight: .regular))
                        .foregroundStyle(secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(timerInterval: window, countsDown: true)
                        .font(.system(size: 20, weight: .semibold).monospacedDigit())
                        .tracking(-0.4)
                        .contentTransition(.numericText(countsDown: true))
                        .foregroundStyle(primaryInk)
                        .multilineTextAlignment(.trailing)

                    Text(state.formattedTargetTime)
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(accent)
                }
            }

            // Smooth system-driven live progress bar across the current prayer window
            ProgressView(timerInterval: window, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .tint(accent)

            // Quiet, borderless 5-prayer interactive check-in strip
            if !state.obligatorySlots.isEmpty {
                HStack(spacing: 6) {
                    ForEach(state.obligatorySlots) { slot in
                        Button(intent: ToggleWidgetPrayerIntent(prayerID: slot.id)) {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(
                                        slot.isCompleted
                                            ? emerald
                                            : (slot.isNext ? accent : secondaryInk.opacity(0.32))
                                    )
                                    .frame(width: 5.5, height: 5.5)

                                Text(slot.shortLabel)
                                    .font(.system(size: 10.5, weight: slot.isNext ? .semibold : .regular))
                                    .foregroundStyle(slot.isNext ? primaryInk : secondaryInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 24)
                            .background(
                                slot.isNext
                                    ? (isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.055))
                                    : Color.clear,
                                in: Capsule(style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                        .invalidatableContent()
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .activityBackgroundTint(isLuminanceReduced ? Color.black : p.lockScreenGlassTint)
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
            let emerald = p.emerald

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Image(systemName: state.prayerSystemIcon)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(accent)
                            Text(state.prayerName)
                                .font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        Text(context.attributes.cityName)
                            .font(.system(size: 11, weight: .regular))
                            .foregroundStyle(.white.opacity(0.62))
                            .lineLimit(1)
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(timerInterval: window, countsDown: true)
                            .font(.system(size: 15.5, weight: .semibold).monospacedDigit())
                            .contentTransition(.numericText(countsDown: true))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.trailing)
                        Text(state.formattedTargetTime)
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(accent)
                    }
                    .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 8) {
                        ProgressView(timerInterval: window, countsDown: false) {
                            EmptyView()
                        } currentValueLabel: {
                            EmptyView()
                        }
                        .tint(accent)

                        if !state.obligatorySlots.isEmpty {
                            HStack(spacing: 5) {
                                ForEach(state.obligatorySlots) { slot in
                                    Button(intent: ToggleWidgetPrayerIntent(prayerID: slot.id)) {
                                        HStack(spacing: 3.5) {
                                            Circle()
                                                .fill(slot.isCompleted ? emerald : (slot.isNext ? accent : .white.opacity(0.28)))
                                                .frame(width: 5, height: 5)
                                            Text(slot.shortLabel)
                                                .font(.system(size: 10, weight: slot.isNext ? .semibold : .regular))
                                                .foregroundStyle(.white.opacity(slot.isNext ? 1.0 : 0.68))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.75)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 22)
                                        .background(
                                            slot.isNext ? Color.white.opacity(0.12) : Color.clear,
                                            in: Capsule(style: .continuous)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.top, 4)
                }
            } compactLeading: {
                HStack(spacing: 5) {
                    Image(systemName: state.prayerSystemIcon)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(accent)
                    Text(state.prayerName)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
            } compactTrailing: {
                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .contentTransition(.numericText(countsDown: true))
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
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let state: QuranRecitationActivityAttributes.ContentState

    var body: some View {
        let s = state
        let lang = AlQuranWidgetData.currentLanguage()
        let isDark = isLuminanceReduced || (systemScheme == .dark)
        let p = WidgetSurfacePalette(isDark: isDark, themeRaw: s.themeRaw)
        let primaryInk = p.lockScreenPrimaryInk
        let secondaryInk = p.lockScreenSecondaryInk
        let accent = p.lockScreenAccent
        let frac = Double(min(s.ayahNumber, max(1, s.totalAyahs))) / Double(max(1, s.totalAyahs))

        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: s.isPlaying ? "waveform" : "pause.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(accent)
                    .frame(width: 22)

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(s.surahName) · \(s.ayahNumber)")
                        .font(.system(size: 15.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(primaryInk)
                        .lineLimit(1)

                    Text("\(s.reciterShortName) · \(AppLanguage.juzLabel(lang, s.juzNumber)) · \(AppLanguage.pageLabel(lang, s.pageNumber))")
                        .font(.system(size: 11.5, weight: .regular).monospacedDigit())
                        .foregroundStyle(secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                if !s.surahArabic.isEmpty {
                    Text(s.surahArabic)
                        .font(.custom("AmiriQuran-Regular", size: 19))
                        .foregroundStyle(primaryInk.opacity(0.85))
                }
            }

            if !s.ayahArabicSnippet.isEmpty {
                Text(s.ayahArabicSnippet)
                    .font(.custom("AmiriQuran-Regular", size: 18))
                    .foregroundStyle(primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }

            HStack(spacing: 10) {
                ProgressView(value: frac)
                    .tint(accent)

                Text("\(s.ayahNumber)/\(s.totalAyahs)")
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(secondaryInk)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .activityBackgroundTint(isLuminanceReduced ? Color.black : p.lockScreenGlassTint)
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
            let lang = AlQuranWidgetData.currentLanguage()
            let p = WidgetSurfacePalette(isDark: true, themeRaw: s.themeRaw)
            let accent = p.islandAccent
            let frac = Double(min(s.ayahNumber, max(1, s.totalAyahs))) / Double(max(1, s.totalAyahs))

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Image(systemName: s.isPlaying ? "waveform" : "pause.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(accent)
                            Text(s.surahName)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        Text(s.reciterShortName)
                            .font(.system(size: 11, weight: .regular))
                            .foregroundStyle(.white.opacity(0.62))
                            .lineLimit(1)
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        if !s.surahArabic.isEmpty {
                            Text(s.surahArabic)
                                .font(.custom("AmiriQuran-Regular", size: 16.5))
                                .foregroundStyle(.white.opacity(0.92))
                        }
                        Text("\(s.ayahNumber)/\(s.totalAyahs)")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(accent)
                    }
                    .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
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
                            Text("\(s.surahNumber):\(s.ayahNumber)")
                            Spacer()
                            Text("\(AppLanguage.juzLabel(lang, s.juzNumber)) · \(AppLanguage.pageLabel(lang, s.pageNumber))")
                        }
                        .font(.system(size: 10.5, weight: .regular).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.62))
                    }
                    .padding(.horizontal, 6)
                    .padding(.top, 3)
                }
            } compactLeading: {
                Image(systemName: s.isPlaying ? "waveform" : "pause.fill")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(accent)
            } compactTrailing: {
                Text("\(s.surahNumber):\(s.ayahNumber)")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.92))
            } minimal: {
                Image(systemName: "waveform")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(accent)
            }
            .widgetURL(URL(string: "alquran://ayah/\(s.surahNumber)/\(s.ayahNumber)"))
            .keylineTint(accent)
        }
    }
}

// MARK: - Widget Bundle Entry Point (8 Atmospheric Widgets + 2 Minimalist Variations + 2 Live Activities!)

private struct AlQuranCompanionWidgetBundle: WidgetBundle {
    var body: some Widget {
        AlQuranTasbihWidget()
        AlQuranAdhkarWidget()
        AlQuranMinimalPrayerWidget()
        AlQuranMinimalVerseWidget()
        QuranPrayerLiveActivityWidget()
        QuranRecitationLiveActivityWidget()
    }
}

@main
struct AlQuranWidgetBundle: WidgetBundle {
    var body: some Widget {
        AlQuranPrayerWidget()
        AlQuranLunarStreakWidget()
        AlQuranWorshipTrackerWidget()
        AlQuranHijriCalendarWidget()
        AlQuranDailyVerseWidget()
        AlQuranReadingWidget()
        AlQuranCompanionWidgetBundle().body
    }
}
