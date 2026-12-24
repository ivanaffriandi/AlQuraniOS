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

// MARK: - 1. Atmospheric Prayer Schedule & Live Countdown Widget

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
    @Environment(\.colorScheme) private var colorScheme
    let entry: PrayerWidgetEntry

    var body: some View {
        let isDark = (colorScheme == .dark)
        let p = WidgetSurfacePalette(isDark: isDark)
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
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(snap.preset.cityName)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(p.primaryInk)
                        Text(entry.hijriDate)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(p.secondaryInk)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(snap.nextPrayer.kind.title(for: lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(p.accent)
                        Text(snap.formattedTime(snap.nextPrayer.time))
                            .font(.system(size: 28, weight: .semibold).monospacedDigit())
                            .tracking(-0.8)
                            .foregroundStyle(p.primaryInk)
                    }
                }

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
                        .foregroundStyle(p.secondaryInk)

                        Spacer()

                        Text(timerInterval: window, countsDown: true)
                            .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                            .contentTransition(.numericText(countsDown: true))
                            .foregroundStyle(p.accent)
                    }

                    ProgressView(timerInterval: window, countsDown: false) {
                        EmptyView()
                    } currentValueLabel: {
                        EmptyView()
                    }
                    .tint(p.accent)
                }
                .padding(.vertical, 4)

                VStack(spacing: 3) {
                    ForEach(snap.todayEntries.filter(\.kind.isObligatory)) { item in
                        let pid = item.kind.rawValue
                        let checked = entry.completedPrayers.contains(pid)
                        let isNext = (item.kind == snap.nextPrayer.kind)

                        Button(intent: ToggleWidgetPrayerIntent(prayerID: pid)) {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(checked ? p.emerald : (isNext ? p.accent : p.secondaryInk.opacity(0.28)))
                                    .frame(width: 6.5, height: 6.5)

                                Text(item.kind.title(for: lang))
                                    .font(.system(size: 13.5, weight: isNext ? .semibold : .regular))
                                    .foregroundStyle(checked ? p.secondaryInk : p.primaryInk)

                                Spacer()

                                Text(snap.formattedTime(item.time))
                                    .font(.system(size: 13.5, weight: isNext ? .semibold : .regular).monospacedDigit())
                                    .foregroundStyle(isNext ? p.accent : p.secondaryInk)
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 31)
                            .background(
                                isNext ? p.elevatedFill : Color.clear,
                                in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                        .invalidatableContent()
                    }
                }
                Spacer(minLength: 0)
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }

        case .systemMedium:
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(snap.preset.cityName)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(p.secondaryInk)
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    Text(snap.nextPrayer.kind.title(for: lang))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(p.primaryInk)

                    Text(snap.formattedTime(snap.nextPrayer.time))
                        .font(.system(size: 28, weight: .semibold).monospacedDigit())
                        .tracking(-0.8)
                        .foregroundStyle(p.primaryInk)

                    Text(timerInterval: window, countsDown: true)
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .contentTransition(.numericText(countsDown: true))
                        .foregroundStyle(p.accent)
                        .lineLimit(1)

                    ProgressView(timerInterval: window, countsDown: false) {
                        EmptyView()
                    } currentValueLabel: {
                        EmptyView()
                    }
                    .tint(p.accent)
                    .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Rectangle()
                    .fill(p.hairline)
                    .frame(width: 0.75)
                    .padding(.vertical, 4)

                VStack(spacing: 4) {
                    ForEach(snap.todayEntries.filter(\.kind.isObligatory)) { item in
                        let pid = item.kind.rawValue
                        let checked = entry.completedPrayers.contains(pid)
                        let isNext = (item.kind == snap.nextPrayer.kind)

                        Button(intent: ToggleWidgetPrayerIntent(prayerID: pid)) {
                            HStack(spacing: 6.5) {
                                Circle()
                                    .fill(checked ? p.emerald : (isNext ? p.accent : p.secondaryInk.opacity(0.28)))
                                    .frame(width: 5.5, height: 5.5)

                                Text(item.kind.title(for: lang))
                                    .font(.system(size: 11.5, weight: isNext ? .semibold : .regular))
                                    .foregroundStyle(isNext ? p.primaryInk : (checked ? p.secondaryInk : p.primaryInk.opacity(0.88)))
                                    .lineLimit(1)

                                Spacer(minLength: 4)

                                Text(snap.formattedTime(item.time))
                                    .font(.system(size: 11.5, weight: isNext ? .semibold : .regular).monospacedDigit())
                                    .foregroundStyle(isNext ? p.accent : p.secondaryInk)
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
            .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }

        default:
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .center) {
                    Text(snap.preset.cityName)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(p.secondaryInk)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Button(intent: ToggleWidgetPrayerIntent(prayerID: nextID)) {
                        Image(systemName: isMarkedDone ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(isMarkedDone ? p.emerald : p.secondaryInk.opacity(0.45))
                    }
                    .buttonStyle(.plain)
                    .invalidatableContent()
                }

                Spacer(minLength: 4)

                Text(snap.nextPrayer.kind.title(for: lang))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(p.accent)
                    .lineLimit(1)

                Text(snap.formattedTime(snap.nextPrayer.time))
                    .font(.system(size: 29, weight: .semibold).monospacedDigit())
                    .tracking(-0.9)
                    .foregroundStyle(p.primaryInk)

                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .contentTransition(.numericText(countsDown: true))
                    .foregroundStyle(p.secondaryInk)
                    .lineLimit(1)

                ProgressView(timerInterval: window, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .tint(p.accent)
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }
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
            .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }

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
            .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }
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
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let lang = entry.language
        let isLarge = (family == .systemLarge)
        let link = URL(string: "alquran://ayah/\(entry.verse.surahNumber)/\(entry.verse.ayahNumber)")

        VStack(alignment: .leading, spacing: isLarge ? 12 : 4) {
            HStack(alignment: .center) {
                Text(entry.verse.reference)
                    .font(.system(size: isLarge ? 12 : 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(p.secondaryInk)
                    .lineLimit(1)

                Spacer()

                Button(intent: CycleWidgetDailyVerseIntent()) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(p.secondaryInk.opacity(0.75))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 2)

            VStack(alignment: .leading, spacing: isLarge ? 12 : 6) {
                Text(entry.verse.arabic)
                    .font(.custom("AmiriQuran-Regular", size: isLarge ? 25 : 18.5))
                    .foregroundStyle(p.primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(isLarge ? 7 : 3)
                    .lineLimit(isLarge ? 5 : 2)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(entry.verse.translation(for: lang))
                    .font(.system(size: isLarge ? 14 : 11.5, weight: .regular))
                    .foregroundStyle(p.secondaryInk)
                    .lineSpacing(isLarge ? 4 : 2)
                    .lineLimit(isLarge ? 5 : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 0)
        }
        .widgetURL(link)
        .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }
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
            AppLanguage.m(lang, en: "Curated Qur'anic verse on a living atmospheric canvas.", id: "Ayat pilihan Al-Qur'an di atas latar atmosfer hidup.", nl: "Gekozen Koranvers op een levende achtergrond.", fr: "Verset du Coran sur un fond atmosphérique vivant.", de: "Ausgewählter Koranvers auf lebendigem Hintergrund.", zh: "动态天色背景上的精选古兰经文。", ja: "移ろう空の背景に佇むクルアーンの聖句。")
        )
        .supportedFamilies([.systemMedium, .systemLarge])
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
            .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }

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
            .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }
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

// MARK: - 5. Daily Worship & Fasting Tracker Widget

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
        let snap = QuranPrayerCalculator.snapshot(now: date, presetID: presetID)
        return WorshipTrackerEntry(
            date: date,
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
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 1.5) {
                    Text(AppLanguage.m(lang, en: "Daily Worship", id: "Ibadah Harian", nl: "Dagelijkse aanbidding", fr: "Adoration quotidienne", de: "Tägliche Gebete", zh: "每日功修", ja: "日々の礼拝"))
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(p.primaryInk)
                    Text("\(doneCount)/5 " + AppLanguage.m(lang, en: "prayers", id: "sholat", nl: "gebeden", fr: "prières", de: "Gebete", zh: "番礼拜", ja: "礼拝"))
                        .font(.system(size: 11, weight: .regular).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                }

                Spacer()

                Button(intent: ToggleWidgetFastingIntent()) {
                    HStack(spacing: 4.5) {
                        Image(systemName: entry.fastedToday ? "checkmark.circle.fill" : "moon")
                            .font(.system(size: 11, weight: .semibold))
                        Text(
                            entry.isRamadan
                                ? AppLanguage.m(lang, en: "Ramadan", id: "Ramadhan", nl: "Ramadan", fr: "Ramadan", de: "Ramadan", zh: "斋月", ja: "ラマダン")
                                : AppLanguage.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食")
                        )
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(entry.fastedToday ? p.onAccentInk : p.primaryInk)
                    .padding(.horizontal, 10.5)
                    .frame(height: 26)
                    .background(entry.fastedToday ? p.accent : p.subtlePillFill, in: Capsule())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                ForEach(obligatoryPrayers) { pKind in
                    let isDone = entry.completed.contains(pKind.rawValue)
                    Button(intent: ToggleWidgetPrayerIntent(prayerID: pKind.rawValue)) {
                        VStack(spacing: 5) {
                            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(isDone ? p.emerald : p.secondaryInk.opacity(0.42))
                            Text(pKind.shortLabel(for: lang))
                                .font(.system(size: 10, weight: isDone ? .semibold : .regular))
                                .foregroundStyle(isDone ? p.primaryInk : p.secondaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            isDone ? p.emerald.opacity(colorScheme == .dark ? 0.16 : 0.10) : p.elevatedFill,
                            in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack {
                Text("\(AppLanguage.imsakWord(lang)) \(entry.imsakTime)")
                Spacer()
                Text("\(AppLanguage.maghribWord(lang)) \(entry.maghribTime)")
            }
            .font(.system(size: 10.5, weight: .regular).monospacedDigit())
            .foregroundStyle(p.secondaryInk)
        }
        .widgetURL(URL(string: "alquran://prayer"))
        .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }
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
            AppLanguage.m(lang, en: "Check off your five daily prayers and fasting in one tap.", id: "Catat sholat lima waktu dan puasa harian dalam satu ketukan.", nl: "Vink je vijf dagelijkse gebeden en vasten met één tik af.", fr: "Cochez vos cinq prières et votre jeûne en un geste.", de: "Fünf tägliche Gebete und Fasten mit einem Tippen abhaken.", zh: "一键记录每日五番礼拜与斋戒状态。", ja: "1日5回の礼拝と断食をワンタップで記録。")
        )
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - 6. Hijri Lunar Phase & Calendar Widget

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

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center) {
                    ZStack {
                        Circle()
                            .fill(p.primaryInk.opacity(colorScheme == .dark ? 0.12 : 0.07))
                        Circle()
                            .fill(p.gold.opacity(0.45 + 0.55 * illumination))
                            .mask {
                                Ellipse()
                                    .frame(width: max(5, 22 * illumination), height: 22)
                                    .offset(x: phaseFrac < 0.5 ? 3.5 * (1 - illumination) : -3.5 * (1 - illumination))
                            }
                    }
                    .frame(width: 22, height: 22)

                    Spacer()

                    Text(AppLanguage.hijriYearLabel(entry.language, entry.year))
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                }

                Spacer(minLength: 4)

                Text("\(entry.day)")
                    .font(.system(size: 34, weight: .light).monospacedDigit())
                    .tracking(-1.1)
                    .foregroundStyle(p.primaryInk)

                Text(entry.monthName)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(p.primaryInk.opacity(0.92))
                    .lineLimit(1)

                if let hint = entry.sunnahHint {
                    Text(hint)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(p.accent)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://agenda"))
            .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }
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
            AppLanguage.m(lang, en: "Hijri Calendar", id: "Kalender Hijriah", nl: "Hijri-kalender", fr: "Calendrier hégirien", de: "Hijri-Kalender", zh: "伊斯兰历", ja: "ヒジュラ暦")
        )
        .description(
            AppLanguage.m(lang, en: "Today's Hijri date, lunar phase, and Sunnah days.", id: "Tanggal Hijriah hari ini, fase bulan, dan pengingat Sunnah.", nl: "De Hijri-datum van vandaag, maanfase en Sunnah-dagen.", fr: "Date hégirienne du jour, phase lunaire et jours sounnah.", de: "Heutiges Hijri-Datum, Mondphase und Sunnah-Tage.", zh: "今日伊斯兰历日期、月相与圣行日提示。", ja: "今日のヒジュラ暦、月齢、スンナの日の案内。")
        )
        .supportedFamilies([.systemSmall, .accessoryInline])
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
            .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }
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
            .containerBackground(for: .widget) { p.livingAtmosphereCanvas(at: entry.date) }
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

// MARK: - Widget Bundle Entry Point (7 Atmospheric Widgets + 2 Minimalist Variations + 2 Live Activities!)

@main
struct AlQuranWidgetBundle: WidgetBundle {
    var body: some Widget {
        AlQuranPrayerWidget()
        AlQuranMinimalPrayerWidget()
        AlQuranDailyVerseWidget()
        AlQuranMinimalVerseWidget()
        AlQuranReadingWidget()
        AlQuranWorshipTrackerWidget()
        AlQuranHijriCalendarWidget()
        AlQuranTasbihWidget()
        AlQuranAdhkarWidget()
        QuranPrayerLiveActivityWidget()
        QuranRecitationLiveActivityWidget()
    }
}
