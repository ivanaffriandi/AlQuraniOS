import WidgetKit
import SwiftUI
import CoreGraphics
import AppIntents
import ActivityKit

// Minimal shared enum for standalone WidgetKit module compilation alongside QuranPrayerTimes.swift
enum AppLanguage: String, Sendable {
    case indonesian = "id"
    case malay = "ms"
    case english = "en"

    var localeIdentifier: String {
        switch self {
        case .indonesian: return "id_ID"
        case .malay: return "ms_MY"
        case .english: return "en_US"
        }
    }

    static var systemPreferred: AppLanguage {
        guard let primary = Locale.preferredLanguages.first?.lowercased(), !primary.isEmpty else {
            return .english
        }
        let parts = primary.split(whereSeparator: { $0 == "-" || $0 == "_" }).map(String.init)
        let prefix = parts.first ?? primary
        switch prefix {
        case "id", "in": return .indonesian
        case "ms": return .malay
        case "en": return .english
        default:
            if parts.contains("my") || parts.contains("bn") { return .malay }
            if parts.contains("id") { return .indonesian }
            return .english
        }
    }

    private static let malayTermPairs: [(String, String)] = [
        ("Waktu Sholat", "Waktu Solat"),
        ("Sholat", "Solat"),
        ("sholat", "solat"),
        ("Dzuhur", "Zohor"),
        ("Ashar", "Asar"),
        ("Isya", "Isyak"),
        ("Dzikir", "Zikir"),
        ("dzikir", "zikir"),
        ("Ramadhan", "Ramadan"),
        ("Layar Utama", "Skrin Utama"),
        ("Terakhir Dibaca", "Bacaan Terakhir"),
        ("hal.", "hlm.")
    ]

    private static func adaptToMalay(_ id: String) -> String {
        var out = id
        for (src, dst) in malayTermPairs where out.contains(src) {
            out = out.replacingOccurrences(of: src, with: dst)
        }
        return out
    }

    static func m(
        _ l: AppLanguage,
        en: String,
        id: String,
        ms: String? = nil,
        nl: String = "",
        fr: String = "",
        de: String = "",
        zh: String = "",
        ja: String = ""
    ) -> String {
        switch l {
        case .english: return en
        case .indonesian: return id
        case .malay: return ms ?? adaptToMalay(id)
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

// MARK: - Shared Widget Storage Helper (Atomic App Group Snapshot + UserDefaults Mirror)

private enum WidgetStoreBridge {
    static var readDefaults: UserDefaults {
        QuranWidgetSharedBridge.primaryDefaults
    }

    static func snapshot() -> QuranWidgetSyncSnapshot {
        QuranWidgetSharedBridge.readSnapshot() ?? QuranWidgetSyncSnapshot()
    }

    static func todayKey() -> String {
        QuranWidgetSharedBridge.todayKey()
    }

    static func markHabitActiveToday(_ snap: inout QuranWidgetSyncSnapshot) {
        if !snap.isTodayStreakActive {
            snap.isTodayStreakActive = true
            snap.streakDays = max(1, snap.streakDays + 1)
        }
        snap.todayHabitsDone = max(1, snap.todayHabitsDone)
    }

    /// Strict prayer-time discipline: a prayer on today's schedule can ONLY be logged once its scheduled adhan time has arrived.
    static func hasPrayerEntered(_ kind: PrayerKind, in prayerSnap: PrayerSnapshot, at date: Date) -> Bool {
        guard kind.isObligatory,
              let scheduled = prayerSnap.todayEntries.first(where: { $0.kind == kind }) else {
            return false
        }
        return date >= scheduled.time
    }

    /// Latest obligatory prayer whose time has genuinely entered today (`nil` between midnight and Fajr).
    static func currentEnteredObligatoryPrayer(in prayerSnap: PrayerSnapshot, at date: Date) -> PrayerKind? {
        prayerSnap.todayEntries
            .filter { $0.kind.isObligatory && date >= $0.time }
            .last?.kind
    }

    /// Forbidden fasting days in Islamic jurisprudence: 1 Shawwal (Eid al-Fitr) & 10–13 Dhu al-Hijjah (Eid al-Adha + Ayyam al-Tashreeq).
    static func isForbiddenFastingDay(at date: Date, dayOffset: Int) -> Bool {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = .current
        let adjusted = cal.date(byAdding: .day, value: dayOffset, to: date) ?? date
        let comps = cal.dateComponents([.month, .day], from: adjusted)
        let month = comps.month ?? 0
        let day = comps.day ?? 0
        return (month == 10 && day == 1) || (month == 12 && (10...13).contains(day))
    }

    /// Strict fasting-time discipline: today's fast cannot be logged on forbidden days or before today's Imsak/dawn window begins.
    static func canLogFastingNow(in prayerSnap: PrayerSnapshot, dayOffset: Int, at date: Date) -> Bool {
        guard !isForbiddenFastingDay(at: date, dayOffset: dayOffset) else { return false }
        return date >= prayerSnap.imsakTime
    }
}

// MARK: - Interactive Widget App Intents (Instant Atomic Two-Way Sync!)

struct IncrementWidgetTasbihIntent: AppIntent {
    static var title: LocalizedStringResource = "Count Tasbih"
    static var description = IntentDescription("Increment your Tasbih counter directly from the Home Screen.")

    func perform() async throws -> some IntentResult {
        QuranWidgetSharedBridge.mutateSnapshot { snap in
            let cycle = [33, 99].contains(snap.tasbihCycle) ? snap.tasbihCycle : 33
            snap.tasbihCycle = cycle
            snap.tasbihCount = (max(0, snap.tasbihCount) + 1) % (cycle * 3)
            snap.tasbihDirty = true
            WidgetStoreBridge.markHabitActiveToday(&snap)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranTasbihWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranLunarStreakWidget")
        return .result()
    }
}

struct ResetWidgetTasbihIntent: AppIntent {
    static var title: LocalizedStringResource = "Reset Tasbih"
    static var description = IntentDescription("Reset your Home Screen Tasbih counter to zero.")

    func perform() async throws -> some IntentResult {
        QuranWidgetSharedBridge.mutateSnapshot { snap in
            snap.tasbihCount = 0
            snap.tasbihDirty = true
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranTasbihWidget")
        return .result()
    }
}

struct CycleWidgetTasbihPhraseIntent: AppIntent {
    static var title: LocalizedStringResource = "Switch Dhikr Phrase"
    static var description = IntentDescription("Cycle through all 10 Dhikr and Salawat phrases.")

    func perform() async throws -> some IntentResult {
        QuranWidgetSharedBridge.mutateSnapshot { snap in
            snap.tasbihPhraseIdx = (max(0, snap.tasbihPhraseIdx) + 1) % 10
            snap.tasbihPhraseDirty = true
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranTasbihWidget")
        return .result()
    }
}

struct CountWidgetAdhkarIntent: AppIntent {
    static var title: LocalizedStringResource = "Count Adhkar"
    static var description = IntentDescription("Tap to count Morning & Evening Adhkar directly on your Home Screen.")

    func perform() async throws -> some IntentResult {
        let today = WidgetStoreBridge.todayKey()
        QuranWidgetSharedBridge.mutateSnapshot { snap in
            var idx = (snap.adhkarDate == today) ? max(0, snap.adhkarIdx) : 0
            var count = (snap.adhkarDate == today) ? max(0, snap.adhkarCount) : 0
            let target = 3
            count += 1
            if count >= target {
                count = 0
                idx = (idx + 1) % 4
            }
            snap.adhkarDate = today
            snap.adhkarIdx = idx
            snap.adhkarCount = count
            snap.adhkarDirty = true
            WidgetStoreBridge.markHabitActiveToday(&snap)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranAdhkarWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranLunarStreakWidget")
        return .result()
    }
}

struct CycleWidgetDailyVerseIntent: AppIntent {
    static var title: LocalizedStringResource = "Next Verse"
    static var description = IntentDescription("Show another curated Qur'anic verse in the widget.")

    func perform() async throws -> some IntentResult {
        QuranWidgetSharedBridge.mutateSnapshot { snap in
            snap.verseOffset = (snap.verseOffset + 1) % AlQuranWidgetData.verses.count
        }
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
        guard let targetKind = PrayerKind(rawValue: prayerID), targetKind.isObligatory else {
            return .result()
        }
        let now = Date()
        let today = WidgetStoreBridge.todayKey()
        var updatedSet: Set<String> = []
        var didMutate = false
        QuranWidgetSharedBridge.mutateSnapshot { snap in
            let calcSnap = QuranPrayerCalculator.snapshot(now: now, presetID: snap.prayerCityPresetID)
            var set: Set<String> = (snap.completedPrayersDate == today) ? Set(snap.completedPrayers) : []
            if set.contains(prayerID) {
                set.remove(prayerID)
                didMutate = true
            } else {
                // Hard time gate: reject checking off any prayer whose scheduled time today has not yet arrived!
                guard WidgetStoreBridge.hasPrayerEntered(targetKind, in: calcSnap, at: now) else {
                    return
                }
                set.insert(prayerID)
                WidgetStoreBridge.markHabitActiveToday(&snap)
                didMutate = true
            }
            updatedSet = set
            snap.completedPrayers = Array(set).sorted()
            snap.completedPrayersDate = today
            snap.prayersDirty = true
        }
        guard didMutate else { return .result() }
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranPrayerWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranMinimalPrayerWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranWorshipTrackerWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranLunarStreakWidget")

        for activity in Activity<QuranPrayerActivityAttributes>.activities {
            var nextState = activity.content.state
            nextState.obligatorySlots = nextState.obligatorySlots.map { slot in
                var updated = slot
                updated.isCompleted = updatedSet.contains(slot.id)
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
        let now = Date()
        let today = WidgetStoreBridge.todayKey()
        var nextFasted = false
        var didMutate = false
        QuranWidgetSharedBridge.mutateSnapshot { snap in
            let current = (snap.completedPrayersDate == today) ? snap.fastedToday : false
            if !current {
                let calcSnap = QuranPrayerCalculator.snapshot(now: now, presetID: snap.prayerCityPresetID)
                guard WidgetStoreBridge.canLogFastingNow(in: calcSnap, dayOffset: snap.hijriDayOffset, at: now) else {
                    return
                }
            }
            nextFasted = !current
            snap.fastedToday = nextFasted
            if snap.completedPrayersDate != today {
                snap.completedPrayers = []
                snap.completedPrayersDate = today
            }
            snap.fastingDirty = true
            if nextFasted {
                WidgetStoreBridge.markHabitActiveToday(&snap)
            }
            didMutate = true
        }
        guard didMutate else { return .result() }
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
        var nextToday = 1
        QuranWidgetSharedBridge.mutateSnapshot { snap in
            nextToday = max(0, snap.readPagesTodayCount) + 1
            snap.readPagesTodayCount = nextToday
            snap.readPagesAllCount = min(604, max(0, snap.readPagesAllCount) + 1)
            snap.lastPage = min(604, max(1, snap.lastPage) + 1)
            snap.pendingExtraPages = max(0, snap.pendingExtraPages) + 1
            WidgetStoreBridge.markHabitActiveToday(&snap)
        }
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
        if let snap = QuranWidgetSharedBridge.readSnapshot(),
           let parsed = AppLanguage(rawValue: snap.languageRaw) {
            return parsed
        }
        let ud = WidgetStoreBridge.readDefaults
        if let raw = ud.string(forKey: "widget.language"), let parsed = AppLanguage(rawValue: raw) {
            return parsed
        }
        if let rawStd = UserDefaults.standard.string(forKey: "alquran.language"), let parsedStd = AppLanguage(rawValue: rawStd) {
            return parsedStd
        }
        return AppLanguage.systemPreferred
    }

    static func hijriInfo(for date: Date, lang: AppLanguage) -> (text: String, monthName: String, day: Int, month: Int, year: Int) {
        let snap = WidgetStoreBridge.snapshot()
        let canonical = QuranWidgetSharedBridge.canonicalHijriInfo(
            for: date,
            methodRaw: snap.hijriMethodRaw,
            dayOffset: snap.hijriDayOffset,
            lang: lang
        )
        return (canonical.shortText, canonical.monthName, canonical.day, canonical.month, canonical.year)
    }

    static func dailyVerse(for date: Date) -> WidgetCuratedVerse {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        let userOffset = WidgetStoreBridge.snapshot().verseOffset
        let idx = abs(day - 1 + userOffset) % verses.count
        return verses[idx]
    }

    static func completedPrayersToday(for date: Date = Date()) -> Set<String> {
        let snap = WidgetStoreBridge.snapshot()
        let dayKey = QuranWidgetSharedBridge.todayKey(for: date)
        guard snap.completedPrayersDate == dayKey else { return [] }
        return Set(snap.completedPrayers)
    }

    static func fastedToday(for date: Date = Date()) -> Bool {
        let snap = WidgetStoreBridge.snapshot()
        let dayKey = QuranWidgetSharedBridge.todayKey(for: date)
        guard snap.completedPrayersDate == dayKey else { return false }
        return snap.fastedToday
    }
}

// MARK: - Apple First-Party Surface & Living Celestial Atmosphere System (0% Battery Drain!)

private struct WidgetSurfacePalette {
    let isDark: Bool
    var themeRaw: String = WidgetStoreBridge.snapshot().themeRaw

    static func resolveIsDark(systemScheme: ColorScheme, appearanceRaw: String? = nil) -> Bool {
        let raw = appearanceRaw ?? WidgetStoreBridge.snapshot().appearanceRaw
        switch raw {
        case "dark": return true
        case "light": return false
        default: return systemScheme == .dark
        }
    }

    private var isMonochromeIvory: Bool {
        themeRaw == "ivory" || themeRaw == "minimal"
    }

    var canvasPair: (top: Color, bottom: Color) {
        if isDark {
            switch themeRaw {
            case "ivory", "minimal":
                // Pure Apple Pro OLED Monochrome Pitch-Black & Carbon
                return (Color(white: 0.062), Color.black)
            case "madinah", "jumuah":
                return (Color(red: 0.044, green: 0.128, blue: 0.098), Color(red: 0.022, green: 0.068, blue: 0.052))
            case "linen":
                return (Color(red: 0.138, green: 0.090, blue: 0.068), Color(red: 0.078, green: 0.052, blue: 0.040))
            case "ink":
                return (Color(red: 0.068, green: 0.070, blue: 0.074), Color(red: 0.042, green: 0.043, blue: 0.047))
            case "orange", "vermilion", "persimmon":
                return (Color(red: 0.250, green: 0.078, blue: 0.038), Color(red: 0.125, green: 0.036, blue: 0.018))
            case "fuchsia", "cerise":
                return (Color(red: 0.195, green: 0.038, blue: 0.142), Color(red: 0.102, green: 0.020, blue: 0.076))
            case "crimson":
                return (Color(red: 0.200, green: 0.038, blue: 0.080), Color(red: 0.105, green: 0.020, blue: 0.044))
            case "violet":
                return (Color(red: 0.126, green: 0.052, blue: 0.252), Color(red: 0.068, green: 0.028, blue: 0.142))
            case "sage", "emerald":
                return (Color(red: 0.050, green: 0.130, blue: 0.100), Color(red: 0.028, green: 0.072, blue: 0.056))
            case "mist", "turquoise":
                return (Color(red: 0.050, green: 0.124, blue: 0.205), Color(red: 0.028, green: 0.070, blue: 0.122))
            case "dusk":
                return (Color(red: 0.122, green: 0.086, blue: 0.212), Color(red: 0.068, green: 0.048, blue: 0.125))
            case "dune", "ramadan", "tangerine", "citrine":
                return (Color(red: 0.155, green: 0.104, blue: 0.052), Color(red: 0.085, green: 0.056, blue: 0.029))
            case "eid":
                return (Color(red: 0.172, green: 0.046, blue: 0.090), Color(red: 0.092, green: 0.024, blue: 0.050))
            default:
                // Default Signature Theme: Balanced Royal Cobalt
                return (Color(red: 0.042, green: 0.106, blue: 0.278), Color(red: 0.020, green: 0.054, blue: 0.158))
            }
        } else {
            switch themeRaw {
            case "ivory", "minimal":
                // Pure Apple Gallery White & Platinum Alabaster
                return (Color.white, Color(white: 0.948))
            case "madinah", "jumuah":
                return (Color(red: 0.922, green: 0.968, blue: 0.932), Color(red: 0.858, green: 0.932, blue: 0.878))
            case "linen":
                return (Color(red: 0.968, green: 0.932, blue: 0.892), Color(red: 0.922, green: 0.865, blue: 0.808))
            case "ink":
                return (Color(red: 0.968, green: 0.966, blue: 0.958), Color(red: 0.932, green: 0.930, blue: 0.920))
            case "orange", "vermilion", "persimmon":
                return (Color(red: 0.968, green: 0.655, blue: 0.535), Color(red: 0.912, green: 0.445, blue: 0.305))
            case "fuchsia", "cerise":
                return (Color(red: 0.988, green: 0.895, blue: 0.952), Color(red: 0.964, green: 0.795, blue: 0.902))
            case "crimson":
                return (Color(red: 0.990, green: 0.902, blue: 0.922), Color(red: 0.968, green: 0.808, blue: 0.848))
            case "violet":
                return (Color(red: 0.935, green: 0.908, blue: 0.996), Color(red: 0.875, green: 0.828, blue: 0.986))
            case "sage", "emerald":
                return (Color(red: 0.912, green: 0.962, blue: 0.928), Color(red: 0.845, green: 0.928, blue: 0.875))
            case "mist", "turquoise":
                return (Color(red: 0.905, green: 0.952, blue: 0.992), Color(red: 0.835, green: 0.908, blue: 0.978))
            case "dusk":
                return (Color(red: 0.938, green: 0.922, blue: 0.988), Color(red: 0.882, green: 0.856, blue: 0.966))
            case "dune", "ramadan", "tangerine", "citrine":
                return (Color(red: 0.978, green: 0.942, blue: 0.872), Color(red: 0.940, green: 0.875, blue: 0.768))
            case "eid":
                return (Color(red: 0.980, green: 0.925, blue: 0.915), Color(red: 0.948, green: 0.862, blue: 0.845))
            default:
                // Default Signature Theme: Balanced Royal Cobalt
                return (Color(red: 0.892, green: 0.932, blue: 0.998), Color(red: 0.808, green: 0.872, blue: 0.990))
            }
        }
    }

    /// Pure flat matte paper/ink surface for Minimalist widget variations (zero gradients, zero light flares).
    var minimalistMatteCanvas: Color {
        if isMonochromeIvory {
            return isDark ? Color(white: 0.035) : Color(white: 0.980)
        }
        return isDark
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

        // Diurnal celestial light tint (Pure monochrome specular studio key-light for Ivory; diurnal sky shift for colored themes)
        let celestialGlow: Color = {
            if isMonochromeIvory {
                return isDark ? Color(white: 0.82) : Color(white: 0.48)
            }
            if themeRaw == "orange" || themeRaw == "vermilion" || themeRaw == "persimmon" {
                return isDark
                    ? Color(red: 0.94, green: 0.34, blue: 0.18)
                    : Color(red: 0.863, green: 0.278, blue: 0.149)
            }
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
                        celestialGlow.opacity(isMonochromeIvory ? (isDark ? 0.085 : 0.065) : (isDark ? 0.22 : 0.17)),
                        celestialGlow.opacity(isMonochromeIvory ? (isDark ? 0.025 : 0.020) : (isDark ? 0.075 : 0.055)),
                        .clear
                    ],
                    center: UnitPoint(x: driftX, y: driftY),
                    startRadius: 4,
                    endRadius: max(w, h) * 0.88
                )

                // Counter-balanced horizon veil
                EllipticalGradient(
                    colors: [
                        accent.opacity(isMonochromeIvory ? (isDark ? 0.06 : 0.04) : (isDark ? 0.18 : 0.12)),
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
                        .clear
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
            : Color(red: 0.05, green: 0.055, blue: 0.065)
    }

    var lockScreenSecondaryInk: Color {
        isDark
            ? Color.white.opacity(0.66)
            : Color(red: 0.24, green: 0.25, blue: 0.28)
    }

    var lockScreenAccent: Color {
        switch (themeRaw, isDark) {
        case ("madinah", false), ("jumuah", false):
            return Color(red: 0.04, green: 0.42, blue: 0.30)
        case ("madinah", true), ("jumuah", true):
            return Color(red: 0.38, green: 0.90, blue: 0.68)
        case ("eid", false):
            return Color(red: 0.54, green: 0.12, blue: 0.25)
        case ("eid", true):
            return Color(red: 0.96, green: 0.76, blue: 0.48)
        case ("linen", false):
            return Color(red: 0.58, green: 0.25, blue: 0.12)
        case ("linen", true):
            return Color(red: 0.96, green: 0.66, blue: 0.46)
        case ("ink", false):
            return Color(red: 0.10, green: 0.10, blue: 0.12)
        case ("ink", true):
            return Color(red: 0.92, green: 0.92, blue: 0.94)
        case ("orange", false), ("vermilion", false), ("persimmon", false):
            return Color(red: 0.80, green: 0.22, blue: 0.10)
        case ("orange", true), ("vermilion", true), ("persimmon", true):
            return Color(red: 1.00, green: 0.42, blue: 0.25)
        case ("fuchsia", false), ("cerise", false):
            return Color(red: 0.84, green: 0.00, blue: 0.55)
        case ("fuchsia", true), ("cerise", true):
            return Color(red: 1.00, green: 0.34, blue: 0.76)
        case ("crimson", false):
            return Color(red: 0.72, green: 0.02, blue: 0.18)
        case ("crimson", true):
            return Color(red: 1.00, green: 0.38, blue: 0.50)
        case ("cobalt", false):
            return Color(red: 0.05, green: 0.22, blue: 0.86)
        case ("cobalt", true):
            return Color(red: 0.44, green: 0.62, blue: 1.00)
        case ("violet", false):
            return Color(red: 0.38, green: 0.07, blue: 0.84)
        case ("violet", true):
            return Color(red: 0.74, green: 0.52, blue: 1.00)
        case ("sage", false), ("emerald", false):
            return Color(red: 0.09, green: 0.42, blue: 0.28)
        case ("sage", true), ("emerald", true):
            return Color(red: 0.46, green: 0.88, blue: 0.66)
        case ("mist", false), ("turquoise", false):
            return Color(red: 0.07, green: 0.36, blue: 0.76)
        case ("mist", true), ("turquoise", true):
            return Color(red: 0.48, green: 0.76, blue: 1.00)
        case ("dusk", false):
            return Color(red: 0.34, green: 0.22, blue: 0.66)
        case ("dusk", true):
            return Color(red: 0.74, green: 0.64, blue: 1.00)
        case ("dune", false), ("ramadan", false), ("tangerine", false), ("citrine", false):
            return Color(red: 0.62, green: 0.35, blue: 0.06)
        case ("dune", true), ("ramadan", true), ("tangerine", true), ("citrine", true):
            return Color(red: 0.98, green: 0.78, blue: 0.38)
        case ("ivory", false), ("minimal", false):
            return Color.black
        case ("ivory", true), ("minimal", true):
            return Color.white
        case (_, true):
            return Color(red: 0.42, green: 0.60, blue: 1.00)
        default:
            return Color(red: 0.04, green: 0.21, blue: 0.86)
        }
    }

    var elevatedFill: Color {
        isDark ? Color.white.opacity(0.075) : Color.black.opacity(0.038)
    }

    var subtlePillFill: Color {
        isDark ? Color.white.opacity(0.072) : Color.black.opacity(0.045)
    }

    var onAccentInk: Color {
        isDark ? Color(red: 0.05, green: 0.05, blue: 0.06) : Color.white
    }

    var primaryInk: Color {
        if isMonochromeIvory {
            return isDark ? Color.white : Color.black
        }
        return isDark
            ? Color(red: 0.965, green: 0.960, blue: 0.948)
            : Color(red: 0.065, green: 0.075, blue: 0.095)
    }

    var secondaryInk: Color {
        if isMonochromeIvory {
            return isDark ? Color(white: 0.66) : Color(white: 0.32)
        }
        return isDark
            ? Color(red: 0.68, green: 0.70, blue: 0.74)
            : Color(red: 0.30, green: 0.33, blue: 0.38)
    }

    var accent: Color {
        switch (themeRaw, isDark) {
        case ("ivory", false), ("minimal", false):
            return Color.black
        case ("ivory", true), ("minimal", true):
            return Color.white
        case ("madinah", false), ("jumuah", false):
            return Color(red: 0.04, green: 0.40, blue: 0.28)
        case ("madinah", true), ("jumuah", true):
            return Color(red: 0.32, green: 0.88, blue: 0.66)
        case ("eid", false):
            return Color(red: 0.50, green: 0.10, blue: 0.23)
        case ("eid", true):
            return Color(red: 0.96, green: 0.76, blue: 0.48)
        case ("linen", false):
            return Color(red: 0.54, green: 0.23, blue: 0.09)
        case ("linen", true):
            return Color(red: 0.96, green: 0.64, blue: 0.42)
        case ("ink", false):
            return Color(red: 0.10, green: 0.10, blue: 0.12)
        case ("ink", true):
            return Color(red: 0.92, green: 0.92, blue: 0.94)
        case ("orange", false), ("vermilion", false), ("persimmon", false):
            return Color(red: 0.72, green: 0.16, blue: 0.06)
        case ("orange", true), ("vermilion", true), ("persimmon", true):
            return Color(red: 1.00, green: 0.40, blue: 0.22)
        case ("fuchsia", false), ("cerise", false):
            return Color(red: 0.80, green: 0.00, blue: 0.52)
        case ("fuchsia", true), ("cerise", true):
            return Color(red: 1.00, green: 0.32, blue: 0.75)
        case ("crimson", false):
            return Color(red: 0.68, green: 0.02, blue: 0.16)
        case ("crimson", true):
            return Color(red: 1.00, green: 0.36, blue: 0.48)
        case ("cobalt", false):
            return Color(red: 0.03, green: 0.19, blue: 0.82)
        case ("cobalt", true):
            return Color(red: 0.42, green: 0.60, blue: 1.00)
        case ("violet", false):
            return Color(red: 0.33, green: 0.05, blue: 0.80)
        case ("violet", true):
            return Color(red: 0.72, green: 0.50, blue: 1.00)
        case ("sage", false), ("emerald", false):
            return Color(red: 0.08, green: 0.38, blue: 0.24)
        case ("sage", true), ("emerald", true):
            return Color(red: 0.42, green: 0.86, blue: 0.62)
        case ("mist", false), ("turquoise", false):
            return Color(red: 0.05, green: 0.33, blue: 0.72)
        case ("mist", true), ("turquoise", true):
            return Color(red: 0.42, green: 0.70, blue: 1.00)
        case ("dusk", false):
            return Color(red: 0.29, green: 0.19, blue: 0.64)
        case ("dusk", true):
            return Color(red: 0.70, green: 0.60, blue: 1.00)
        case ("dune", false), ("ramadan", false), ("tangerine", false), ("citrine", false):
            return Color(red: 0.58, green: 0.31, blue: 0.04)
        case ("dune", true), ("ramadan", true), ("tangerine", true), ("citrine", true):
            return Color(red: 0.96, green: 0.74, blue: 0.34)
        case (_, true):
            return Color(red: 0.42, green: 0.60, blue: 1.00)
        default:
            return Color(red: 0.03, green: 0.19, blue: 0.82)
        }
    }

    /// Luminous accent calibrated for pure-black OLED Dynamic Island.
    var islandAccent: Color {
        switch themeRaw {
        case "ivory", "minimal":
            return Color.white
        case "madinah", "jumuah":
            return Color(red: 0.36, green: 0.92, blue: 0.68)
        case "eid":
            return Color(red: 0.97, green: 0.78, blue: 0.50)
        case "linen":
            return Color(red: 0.96, green: 0.66, blue: 0.48)
        case "ink":
            return Color(white: 0.92)
        case "orange", "vermilion", "persimmon":
            return Color(red: 1.00, green: 0.42, blue: 0.24)
        case "fuchsia", "cerise":
            return Color(red: 1.00, green: 0.32, blue: 0.75)
        case "crimson":
            return Color(red: 1.00, green: 0.36, blue: 0.48)
        case "violet":
            return Color(red: 0.72, green: 0.50, blue: 1.00)
        case "sage", "emerald":
            return Color(red: 0.46, green: 0.88, blue: 0.66)
        case "mist", "turquoise":
            return Color(red: 0.50, green: 0.80, blue: 1.00)
        case "dusk":
            return Color(red: 0.76, green: 0.66, blue: 1.00)
        case "dune", "ramadan", "tangerine", "citrine":
            return Color(red: 0.98, green: 0.78, blue: 0.38)
        default:
            return Color(red: 0.42, green: 0.60, blue: 1.00)
        }
    }

    var gold: Color {
        if isMonochromeIvory {
            return isDark ? Color(white: 0.86) : Color(white: 0.16)
        }
        return isDark
            ? Color(red: 0.95, green: 0.78, blue: 0.44)
            : Color(red: 0.56, green: 0.36, blue: 0.06)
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

// MARK: - High-Definition Photorealistic 3D Selenographic Moon & Solar Photosphere Engine (Zero AI Look, Full Transparent Home Screen Support!)

private enum WidgetPhysicalTextures {
    private static let cacheLock = NSLock()
    private static var cachedMoonPhaseImages: [Int: CGImage] = [:]
    private static var cachedSolarImages: [Int: CGImage] = [:]

    @inline(__always)
    static func hash2D(_ ix: Int, _ iy: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Double(n & 0x7fffffff) / Double(0x7fffffff)
    }

    @inline(__always)
    static func hash3D(_ ix: Int, _ iy: Int, _ iz: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263 &+ iz &* 1442695041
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

    /// 3D Spherical Cellular Voronoi Distance (`d1, d2 - d1`) for authentic convective solar granulation & micro-crater fields.
    static func cellular3D(_ x: Double, _ y: Double, _ z: Double) -> (f1: Double, edge: Double) {
        let ix = Int(floor(x))
        let iy = Int(floor(y))
        let iz = Int(floor(z))
        var d1 = 9.0
        var d2 = 9.0
        for dz in -1...1 {
            for dy in -1...1 {
                for dx in -1...1 {
                    let cx = ix + dx
                    let cy = iy + dy
                    let cz = iz + dz
                    let px = Double(cx) + 0.14 + 0.72 * hash3D(cx, cy, cz)
                    let py = Double(cy) + 0.14 + 0.72 * hash3D(cx &+ 71, cy &+ 37, cz &+ 19)
                    let pz = Double(cz) + 0.14 + 0.72 * hash3D(cx &+ 131, cy &+ 97, cz &+ 53)
                    let rx = px - x
                    let ry = py - y
                    let rz = pz - z
                    let dist2 = rx * rx + ry * ry + rz * rz
                    if dist2 < d1 {
                        d2 = d1
                        d1 = dist2
                    } else if dist2 < d2 {
                        d2 = dist2
                    }
                }
            }
        }
        let s1 = sqrt(d1)
        let s2 = sqrt(d2)
        return (s1, max(0.0, s2 - s1))
    }

    private struct LunarBaseMaps {
        let dim: Int
        let albedo: [Float]
        let basalt: [Float]
        let normX: [Float]
        let normY: [Float]
        let normZ: [Float]
    }

    /// Pre-baked 288×288 High-Contrast Selenographic Albedo & 3D Perturbed Surface Normal Maps (computed once, <2ms phase shading!).
    private static let lunarMaps: LunarBaseMaps = {
        let dim = 288
        let count = dim * dim
        var albedoMap = [Float](repeating: 0, count: count)
        var basaltMap = [Float](repeating: 0, count: count)
        var heightMap = [Float](repeating: 0, count: count)
        var nxMap = [Float](repeating: 0, count: count)
        var nyMap = [Float](repeating: 0, count: count)
        var nzMap = [Float](repeating: 0, count: count)

        struct Mare {
            let latDeg: Double, lonDeg: Double, radLat: Double, radLon: Double, depth: Double
        }
        let maria: [Mare] = [
            Mare(latDeg: 33.0, lonDeg: -17.0, radLat: 21.0, radLon: 24.5, depth: 0.44), // Mare Imbrium
            Mare(latDeg: 27.5, lonDeg:  18.5, radLat: 18.0, radLon: 20.0, depth: 0.46), // Mare Serenitatis
            Mare(latDeg:  8.8, lonDeg:  30.5, radLat: 18.5, radLon: 22.5, depth: 0.45), // Mare Tranquillitatis
            Mare(latDeg: 17.0, lonDeg:  58.5, radLat: 12.5, radLon: 14.5, depth: 0.48), // Mare Crisium
            Mare(latDeg: -4.5, lonDeg:  50.5, radLat: 17.0, radLon: 16.5, depth: 0.39), // Mare Foecunditatis
            Mare(latDeg: -15.2, lonDeg: 34.5, radLat: 12.0, radLon: 13.0, depth: 0.38), // Mare Nectaris
            Mare(latDeg: 18.5, lonDeg: -45.0, radLat: 28.5, radLon: 24.5, depth: 0.42), // Oceanus Procellarum N
            Mare(latDeg: -5.0, lonDeg: -42.0, radLat: 23.0, radLon: 20.5, depth: 0.40), // Oceanus Procellarum S
            Mare(latDeg: -20.5, lonDeg: -15.5, radLat: 18.5, radLon: 19.5, depth: 0.39), // Mare Nubium
            Mare(latDeg: -24.2, lonDeg: -39.0, radLat: 12.5, radLon: 13.5, depth: 0.43), // Mare Humorum
            Mare(latDeg: 56.5, lonDeg:  -2.0, radLat:  9.5, radLon: 39.0, depth: 0.32), // Mare Frigoris
            Mare(latDeg: 13.5, lonDeg:   3.8, radLat:  9.5, radLon: 10.5, depth: 0.35), // Mare Vaporum
            Mare(latDeg: 44.5, lonDeg: -31.5, radLat:  8.5, radLon: 10.5, depth: 0.36), // Sinus Iridum
            Mare(latDeg: -10.5, lonDeg: -22.5, radLat: 11.0, radLon: 12.0, depth: 0.37) // Mare Cognitum
        ]

        struct ImpactCrater {
            let latDeg: Double
            let lonDeg: Double
            let radiusDeg: Double
            let depth: Double
            let rimBoost: Double
            let rayReachDeg: Double
            let rayStrength: Double
            let rayFreq: Double
            let darkFloor: Bool
        }
        let craters: [ImpactCrater] = [
            ImpactCrater(latDeg: -43.3, lonDeg: -11.2, radiusDeg: 3.8, depth: 0.85, rimBoost: 0.24, rayReachDeg: 64.0, rayStrength: 0.27, rayFreq: 18.0, darkFloor: false), // Tycho
            ImpactCrater(latDeg:   9.6, lonDeg: -20.1, radiusDeg: 4.3, depth: 0.88, rimBoost: 0.23, rayReachDeg: 38.0, rayStrength: 0.23, rayFreq: 14.0, darkFloor: false), // Copernicus
            ImpactCrater(latDeg:   8.1, lonDeg: -38.0, radiusDeg: 2.7, depth: 0.72, rimBoost: 0.21, rayReachDeg: 24.0, rayStrength: 0.19, rayFreq: 11.0, darkFloor: false), // Kepler
            ImpactCrater(latDeg:  23.7, lonDeg: -47.4, radiusDeg: 2.5, depth: 0.76, rimBoost: 0.28, rayReachDeg: 19.0, rayStrength: 0.28, rayFreq:  9.0, darkFloor: false), // Aristarchus
            ImpactCrater(latDeg:  51.6, lonDeg:  -9.3, radiusDeg: 4.2, depth: 0.80, rimBoost: 0.16, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  7.0, darkFloor: true),  // Plato
            ImpactCrater(latDeg: -58.4, lonDeg: -14.4, radiusDeg: 7.4, depth: 0.92, rimBoost: 0.14, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false), // Clavius
            ImpactCrater(latDeg:  -5.2, lonDeg: -68.6, radiusDeg: 5.8, depth: 0.84, rimBoost: 0.12, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: true),  // Grimaldi
            ImpactCrater(latDeg:  -8.9, lonDeg:  60.9, radiusDeg: 4.8, depth: 0.82, rimBoost: 0.19, rayReachDeg: 14.0, rayStrength: 0.12, rayFreq:  8.0, darkFloor: false), // Langrenus
            ImpactCrater(latDeg: -25.3, lonDeg:  60.4, radiusDeg: 5.2, depth: 0.80, rimBoost: 0.15, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false), // Petavius
            ImpactCrater(latDeg: -11.4, lonDeg:  26.4, radiusDeg: 4.0, depth: 0.84, rimBoost: 0.17, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false), // Theophilus
            ImpactCrater(latDeg: -18.0, lonDeg:  23.6, radiusDeg: 3.9, depth: 0.76, rimBoost: 0.13, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false), // Catharina
            ImpactCrater(latDeg:  29.7, lonDeg:  -4.0, radiusDeg: 3.5, depth: 0.78, rimBoost: 0.15, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: true),  // Archimedes
            ImpactCrater(latDeg:  14.5, lonDeg: -11.3, radiusDeg: 2.8, depth: 0.74, rimBoost: 0.16, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false), // Eratosthenes
            ImpactCrater(latDeg:  -9.2, lonDeg:  -1.8, radiusDeg: 5.2, depth: 0.78, rimBoost: 0.13, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false), // Ptolemaeus
            ImpactCrater(latDeg: -13.4, lonDeg:  -2.8, radiusDeg: 4.2, depth: 0.74, rimBoost: 0.13, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false), // Alphonsus
            ImpactCrater(latDeg: -18.2, lonDeg:  -1.9, radiusDeg: 3.8, depth: 0.78, rimBoost: 0.14, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false), // Arzachel
            ImpactCrater(latDeg: -17.5, lonDeg: -39.9, radiusDeg: 4.1, depth: 0.75, rimBoost: 0.15, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false), // Gassendi
            ImpactCrater(latDeg: -44.4, lonDeg: -55.1, radiusDeg: 6.4, depth: 0.82, rimBoost: 0.12, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: true),  // Schickard
            ImpactCrater(latDeg: -20.7, lonDeg: -22.2, radiusDeg: 2.9, depth: 0.76, rimBoost: 0.16, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false), // Bullialdus
            ImpactCrater(latDeg: -32.5, lonDeg:  54.1, radiusDeg: 2.4, depth: 0.70, rimBoost: 0.22, rayReachDeg: 18.0, rayStrength: 0.16, rayFreq: 10.0, darkFloor: false), // Stevinus
            ImpactCrater(latDeg:  31.9, lonDeg:  29.9, radiusDeg: 3.8, depth: 0.72, rimBoost: 0.14, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false), // Posidonius
            ImpactCrater(latDeg: -30.1, lonDeg:  -6.8, radiusDeg: 3.6, depth: 0.75, rimBoost: 0.13, rayReachDeg:  0.0, rayStrength: 0.00, rayFreq:  1.0, darkFloor: false)  // Walter
        ]

        let invR = 2.0 / Double(dim)
        for py in 0..<dim {
            let ny = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Double(px) + 0.5) * invR - 1.0
                let r2 = nx * nx + ny * ny
                let i = py * dim + px
                if r2 > 1.02 { continue }

                let clampedR2 = min(1.0, r2)
                let nz = sqrt(max(0.0004, 1.0 - clampedR2))
                let latRad = asin(max(-1.0, min(1.0, -ny)))
                let cosLat = max(0.001, cos(latRad))
                let lonRad = atan2(nx, nz)
                let latDeg = latRad * 180.0 / .pi
                let lonDeg = lonRad * 180.0 / .pi

                let sx = nx * 3.4, sy = ny * 3.4, sz = nz * 3.4
                let warpX = fbm(sx + 4.1, sy + sz * 0.7, octaves: 4) - 0.5
                let warpY = fbm(sx * 0.7 - sz, sy + 9.3, octaves: 4) - 0.5
                let wLat = latDeg + warpX * 14.5
                let wLon = lonDeg + warpY * 17.5 / max(0.35, cosLat)

                let highlandRegolith = fbm(lonDeg * 0.14 + 11.0, latDeg * 0.14 + 5.0, octaves: 5)
                let fineGrain = fbm(lonDeg * 0.52 + 23.0, latDeg * 0.52 + 17.0, octaves: 4)
                var albedo = 0.80 + 0.17 * highlandRegolith + 0.07 * (fineGrain - 0.5)
                var elev = 0.22 * highlandRegolith + 0.10 * fineGrain

                var mareMask = 0.0
                for m in maria {
                    let dist = hypot((wLat - m.latDeg) / m.radLat, (wLon - m.lonDeg) / m.radLon)
                    if dist < 1.36 {
                        let falloff = max(0.0, min(1.0, (1.30 - dist) / 0.84))
                        let smooth = falloff * falloff * (3.0 - 2.0 * falloff)
                        mareMask += smooth * m.depth * (1.0 - mareMask * 0.62)
                    }
                }
                mareMask = min(0.58, mareMask)
                let mareFlow = fbm(lonDeg * 0.24 + 31.0, latDeg * 0.24 + 47.0, octaves: 4)
                // High-contrast photographic dark lunar basalt seas vs bright highlands!
                albedo -= mareMask * (0.94 + 0.26 * (0.5 - mareFlow))
                elev -= mareMask * 0.42

                // Multi-tier 3D spherical cellular cratering across rugged highlands (attenuated on smooth young mare lava plains)
                let highlandWeight = max(0.18, 1.0 - mareMask * 1.45)
                let macroCell = cellular3D(nx * 8.5 + 1.3, ny * 8.5 - 0.7, nz * 8.5 + 2.1)
                if macroCell.f1 < 0.34 {
                    let u = macroCell.f1 / 0.34
                    let bowl = -(1.0 - u * u) * 0.34
                    let rim = exp(-pow((u - 0.92) / 0.13, 2.0)) * 0.19
                    elev += (bowl + rim) * highlandWeight
                    albedo += rim * 0.22 * highlandWeight
                }
                let microCell = cellular3D(nx * 21.0 - 3.1, ny * 21.0 + 2.4, nz * 21.0 - 1.7)
                if microCell.f1 < 0.32 {
                    let u = microCell.f1 / 0.32
                    let bowl = -(1.0 - u * u) * 0.19
                    let rim = exp(-pow((u - 0.90) / 0.15, 2.0)) * 0.11
                    elev += (bowl + rim) * highlandWeight
                    albedo += rim * 0.14 * highlandWeight
                }

                // Named selenographic craters + ejecta ray systems
                for c in craters {
                    let dLat = latDeg - c.latDeg
                    let dLon = (lonDeg - c.lonDeg) * cos(c.latDeg * .pi / 180.0)
                    let dist = hypot(dLat, dLon)
                    if dist < c.radiusDeg * 1.35 {
                        let u = dist / c.radiusDeg
                        if u < 1.0 {
                            let bowl = -(1.0 - u * u) * 0.56 * c.depth
                            let centralPeak = (c.radiusDeg >= 3.6 && u < 0.24) ? (1.0 - u / 0.24) * 0.18 : 0.0
                            elev += bowl + centralPeak
                            if c.darkFloor {
                                albedo -= (1.0 - u * u) * 0.24
                            } else {
                                albedo += centralPeak * 0.35
                            }
                        }
                        let rimRing = exp(-pow((u - 0.96) / 0.14, 2.0))
                        elev += rimRing * 0.32 * c.depth
                        albedo += rimRing * c.rimBoost
                    }
                    if c.rayReachDeg > 0 && dist < c.rayReachDeg && dist > c.radiusDeg * 0.55 {
                        let ang = atan2(dLat, dLon)
                        let rayA = fbm(cos(ang) * c.rayFreq + c.latDeg, sin(ang) * c.rayFreq + c.lonDeg, octaves: 3)
                        let rayB = fbm(cos(ang * 2.0) * (c.rayFreq * 0.8) - c.lonDeg, sin(ang * 2.0) * (c.rayFreq * 0.8) + c.latDeg, octaves: 2)
                        let streak = max(0.0, (rayA * 0.68 + rayB * 0.32) - 0.45) * 2.35
                        let radialFade = pow(max(0.0, 1.0 - dist / c.rayReachDeg), 1.48)
                        albedo += c.rayStrength * streak * radialFade
                    }
                }

                albedoMap[i] = Float(max(0.16, min(1.0, albedo)))
                basaltMap[i] = Float(min(1.0, mareMask * 1.85))
                heightMap[i] = Float(elev)
                nxMap[i] = Float(nx)
                nyMap[i] = Float(ny)
                nzMap[i] = Float(nz)
            }
        }

        // Finite-difference 3D normal perturbation so craters cast authentic grazing shadows & sunlit rims along the lunar terminator!
        var outNX = nxMap
        var outNY = nyMap
        var outNZ = nzMap
        let bumpScale: Float = 2.45
        for py in 1..<(dim - 1) {
            for px in 1..<(dim - 1) {
                let i = py * dim + px
                let nz = nzMap[i]
                if nz <= 0.001 { continue }
                let dhdx = (heightMap[i + 1] - heightMap[i - 1]) * 0.5
                let dhdy = (heightMap[i + dim] - heightMap[i - dim]) * 0.5
                let atten = min(1.0, nz * 1.45) * bumpScale
                var pnx = nxMap[i] - dhdx * atten
                var pny = nyMap[i] - dhdy * atten
                var pnz = nz
                let invLen = 1.0 / max(0.0001, sqrt(pnx * pnx + pny * pny + pnz * pnz))
                pnx *= invLen
                pny *= invLen
                pnz *= invLen
                outNX[i] = pnx
                outNY[i] = pny
                outNZ[i] = pnz
            }
        }

        return LunarBaseMaps(dim: dim, albedo: albedoMap, basalt: basaltMap, normX: outNX, normY: outNY, normZ: outNZ)
    }()

    /// Renders a razor-sharp 288×288 3D Lommel-Seeliger Selenographic Moon at the exact illumination phase (`0.05 ... 1.0`), cached in memory!
    static func renderMoonPhaseImage(illumination: Double, isWaxing: Bool, accentedGlass: Bool) -> CGImage? {
        let clampedF = min(1.0, max(0.05, illumination))
        let qStep = Int((clampedF * 48.0).rounded())
        let cacheKey = qStep * 10 + (isWaxing ? 1 : 0) + (accentedGlass ? 1000 : 0)

        cacheLock.lock()
        if let hit = cachedMoonPhaseImages[cacheKey] {
            cacheLock.unlock()
            return hit
        }
        cacheLock.unlock()

        let maps = lunarMaps
        let dim = maps.dim
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)

        // Convert illuminated fraction f = (1 + cos(phaseAngle))/2 into 3D solar direction vector L
        let cosPhase = Float(max(-0.92, min(1.0, 2.0 * clampedF - 1.0)))
        let sinPhase = sqrt(max(0.0, 1.0 - cosPhase * cosPhase))
        let lx: Float = (isWaxing ? 1.0 : -1.0) * sinPhase
        let ly: Float = -0.085 * sinPhase
        let lz: Float = cosPhase
        let lInv = 1.0 / max(0.0001, sqrt(lx * lx + ly * ly + lz * lz))
        let sunX = lx * lInv, sunY = ly * lInv, sunZ = lz * lInv

        let invR: Float = 2.0 / Float(dim)
        for py in 0..<dim {
            let ny = (Float(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Float(px) + 0.5) * invR - 1.0
                let r2 = nx * nx + ny * ny
                if r2 > 1.0 { continue }

                let i = py * dim + px
                let idx = i * 4
                let r = sqrt(r2)
                let nz = sqrt(max(0.0004, 1.0 - r2))

                let alb = maps.albedo[i]
                let basalt = maps.basalt[i]
                let pnx = maps.normX[i]
                let pny = maps.normY[i]
                let pnz = maps.normZ[i]

                let macroDot = nx * sunX + ny * sunY + nz * sunZ
                let microDot = pnx * sunX + pny * sunY + pnz * sunZ

                // Smooth solar-disc terminator penumbra + crisp 3D crater rim catching grazing sunlight near terminator!
                let macroTerm = max(0.0, min(1.0, (macroDot + 0.055) / 0.125))
                let smoothTerm = macroTerm * macroTerm * (3.0 - 2.0 * macroTerm)
                let mu0 = max(0.0, microDot)

                // Authentic Lommel-Seeliger + Hapke lunar regolith reflectance (uniform photographic limb + deep 3D crater relief!)
                let lommel = (mu0 / max(0.001, mu0 + 0.46 * pnz + 0.035)) * 1.54
                let craterRelief = max(0.18, min(1.32, 0.78 + (microDot - macroDot) * 2.15))
                let litReflectance = alb * lommel * craterRelief * smoothTerm

                // Subtle Earthshine on the unlit lunar night hemisphere
                let earthshine = alb * (0.068 + 0.038 * nz) * (1.0 - smoothTerm)

                let edgeAA = max(0.0, min(1.0, (1.0 - Double(r)) * Double(dim) * 0.52))

                if accentedGlass {
                    // iOS Transparent / Clear / Tinted Liquid Glass Home Screen: sculpt crater relief & lunar phase directly into BOTH luminance & alpha!
                    let glassLum = Double(min(1.0, max(0.04, litReflectance * 1.08 + earthshine * 0.55)))
                    let glassAlpha = edgeAA * min(1.0, max(0.10, Double(smoothTerm) * (0.34 + 0.68 * glassLum) + 0.10))
                    let aByte = UInt8(max(0, min(255, Int((glassAlpha * 255.0).rounded()))))
                    let af = Double(aByte) / 255.0
                    let cVal = min(1.0, 0.22 + 0.78 * glassLum)
                    let byteVal = UInt8(max(0, min(255, Int((cVal * af * 255.0).rounded()))))
                    pixels[idx + 0] = byteVal
                    pixels[idx + 1] = byteVal
                    pixels[idx + 2] = byteVal
                    pixels[idx + 3] = aByte
                } else {
                    let litR = Double(litReflectance) * (1.015 - 0.055 * Double(basalt))
                    let litG = Double(litReflectance) * (0.992 - 0.032 * Double(basalt))
                    let litB = Double(litReflectance) * (0.946 + 0.034 * Double(basalt))

                    let esR = Double(earthshine) * 0.76
                    let esG = Double(earthshine) * 0.88
                    let esB = Double(earthshine) * 1.14

                    let cr = min(1.0, max(0.0, litR + esR))
                    let cg = min(1.0, max(0.0, litG + esG))
                    let cb = min(1.0, max(0.0, litB + esB))

                    let aByte = UInt8(max(0, min(255, Int((edgeAA * 255.0).rounded()))))
                    let af = Double(aByte) / 255.0
                    pixels[idx + 0] = UInt8(max(0, min(255, Int((cr * af * 255.0).rounded()))))
                    pixels[idx + 1] = UInt8(max(0, min(255, Int((cg * af * 255.0).rounded()))))
                    pixels[idx + 2] = UInt8(max(0, min(255, Int((cb * af * 255.0).rounded()))))
                    pixels[idx + 3] = aByte
                }
            }
        }

        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cg = CGImage(
                  width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else {
            return nil
        }

        cacheLock.lock()
        if cachedMoonPhaseImages.count > 24 { cachedMoonPhaseImages.removeAll() }
        cachedMoonPhaseImages[cacheKey] = cg
        cacheLock.unlock()
        return cg
    }

    /// Renders a true-to-life 288×288 Photographic Atmospheric Sky Sun (Blinding White-Hot Photosphere Core + Smooth Physical Eddington Limb Falloff + Continuous Mie Circumsolar Aureole — Zero Artificial Voronoi Speckles or Dark Spots!).
    static func renderSolarPhotosphereImage(horizonWarmth: Double, accentedGlass: Bool) -> CGImage? {
        let wClamped = min(1.0, max(0.0, horizonWarmth))
        let wBucket = Int((wClamped * 8.0).rounded())
        let cacheKey = wBucket * 10 + (accentedGlass ? 1 : 0)

        cacheLock.lock()
        if let hit = cachedSolarImages[cacheKey] {
            cacheLock.unlock()
            return hit
        }
        cacheLock.unlock()

        let dim = 288
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)
        let invR = 2.0 / Double(dim)

        // Normalized solar photosphere radius within the 288×288 optical PSF field (outer 0.44...1.0 carries continuous Mie circumsolar diffraction glow so there is zero hard sticker edge!)
        let discR = 0.44

        for py in 0..<dim {
            let ny = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Double(px) + 0.5) * invR - 1.0
                let r = hypot(nx, ny)
                if r >= 1.0 { continue }

                let idx = (py * dim + px) * 4
                // Ultra-delicate <1.2% optical dithering silk solely to eliminate 8-bit gradient banding
                let microDither = (hash2D(px &* 7 &+ 13, py &* 11 &+ 29) - 0.5) * 0.010

                var sr: Double = 0
                var sg: Double = 0
                var sb: Double = 0
                var alpha: Double = 0

                if r <= discR {
                    let u = r / discR
                    let mu = sqrt(max(0.0, 1.0 - u * u))

                    // Authentic daylight camera HDR solar photosphere: incandescent white-hot center -> warm champagne-gold Eddington limb
                    let coreBloom = pow(mu, 0.55)
                    let limbWarmth = pow(1.0 - mu, 1.35)

                    sr = 1.0
                    sg = min(1.0, 0.996 * coreBloom + (0.94 - 0.17 * wClamped) * (1.0 - coreBloom) + 0.03 * mu)
                    sb = min(1.0, 0.985 * pow(mu, 0.82) + (0.78 - 0.36 * wClamped) * (1.0 - pow(mu, 0.82)) - 0.04 * limbWarmth * wClamped)

                    // Seamless optical limb bloom across the outer 7% of the solar disc (no razor-sharp vector circle!)
                    let limbSoft = u > 0.92 ? (1.0 - 0.08 * ((u - 0.92) / 0.08)) : 1.0
                    alpha = min(1.0, max(0.0, limbSoft))
                } else {
                    // Continuous circumsolar Mie forward-scattering aureole + optical lens diffraction skirt (r in discR...1.0)
                    let d = (r - discR) / (1.0 - discR)
                    let innerCorona = exp(-d * 5.6) * 0.86
                    let wideMie = exp(-d * 2.35) * 0.30
                    let outerFade = pow(max(0.0, 1.0 - d), 1.85)
                    let glow = min(0.92, (innerCorona + wideMie) * outerFade)

                    // Subtle natural atmospheric thermal air-shimmer variation (<2%)
                    let ang = atan2(ny, nx)
                    let airSilk = 0.985 + 0.015 * sin(ang * 4.0 + 0.7) * cos(ang * 3.0 - 0.4)

                    sr = 1.0
                    sg = min(1.0, (0.94 - 0.18 * wClamped) * (1.0 - d * 0.16))
                    sb = min(1.0, max(0.18, (0.76 - 0.34 * wClamped) * (1.0 - d * 0.38)))
                    alpha = min(1.0, max(0.0, glow * airSilk + microDither * outerFade))
                }

                sr = min(1.0, max(0.0, sr + microDither))
                sg = min(1.0, max(0.0, sg + microDither))
                sb = min(1.0, max(0.0, sb + microDither))

                if accentedGlass {
                    let lum = min(1.0, max(0.05, 0.299 * sr + 0.587 * sg + 0.114 * sb))
                    let glassAlpha = min(1.0, max(0.0, alpha * (0.28 + 0.72 * lum)))
                    let aByte = UInt8(max(0, min(255, Int((glassAlpha * 255.0).rounded()))))
                    let af = Double(aByte) / 255.0
                    let cVal = min(1.0, 0.30 + 0.70 * lum)
                    let bVal = UInt8(max(0, min(255, Int((cVal * af * 255.0).rounded()))))
                    pixels[idx + 0] = bVal
                    pixels[idx + 1] = bVal
                    pixels[idx + 2] = bVal
                    pixels[idx + 3] = aByte
                } else {
                    let aByte = UInt8(max(0, min(255, Int((alpha * 255.0).rounded()))))
                    let af = Double(aByte) / 255.0
                    pixels[idx + 0] = UInt8(max(0, min(255, Int((sr * af * 255.0).rounded()))))
                    pixels[idx + 1] = UInt8(max(0, min(255, Int((sg * af * 255.0).rounded()))))
                    pixels[idx + 2] = UInt8(max(0, min(255, Int((sb * af * 255.0).rounded()))))
                    pixels[idx + 3] = aByte
                }
            }
        }

        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cg = CGImage(
                  width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else {
            return nil
        }

        cacheLock.lock()
        cachedSolarImages[cacheKey] = cg
        cacheLock.unlock()
        return cg
    }

    // MARK: - Per-Pixel 3D Normal-Mapped Nature & Galactic Milky Way Synthesis for Home Screen Widgets

    enum WidgetNatureBiomeKind: Int {
        case alpineMirrorLake = 0
        case desertBarchanDunes = 1
        case turquoisePelagicSea = 2
        case galacticObservatoryMassif = 3
    }

    private struct NatureMicroAtlas {
        let rockCrag: [Float]
        let sandStrata: [Float]
        let cloudCanopy: [Float]
        let waterWave: [Float]
    }

    private static var cachedNatureHorizons: [Int: CGImage] = [:]
    private static var cachedMilkyWayImages: [Int: CGImage] = [:]

    @inline(__always)
    private static func periodicHash(_ x: Int, _ y: Int, _ period: Int, _ salt: Int) -> Float {
        let wx = ((x % period) + period) % period
        let wy = ((y % period) + period) % period
        var n = wx &* 374761393 &+ wy &* 668265263 &+ salt &* 1442695041
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Float(n & 0x7fffffff) / Float(0x7fffffff)
    }

    private static func periodicNoise(_ u: Float, _ v: Float, freq: Int, salt: Int) -> Float {
        let x: Float = u * Float(freq)
        let y: Float = v * Float(freq)
        let ix = Int(floor(x))
        let iy = Int(floor(y))
        let fx: Float = x - floor(x)
        let fy: Float = y - floor(y)
        let sx: Float = fx * fx * (3.0 - 2.0 * fx)
        let sy: Float = fy * fy * (3.0 - 2.0 * fy)
        let a: Float = periodicHash(ix, iy, freq, salt)
        let b: Float = periodicHash(ix + 1, iy, freq, salt)
        let c: Float = periodicHash(ix, iy + 1, freq, salt)
        let d: Float = periodicHash(ix + 1, iy + 1, freq, salt)
        return (a * (1.0 - sx) + b * sx) * (1.0 - sy) + (c * (1.0 - sx) + d * sx) * sy
    }

    private static let natureAtlas: NatureMicroAtlas = buildNatureAtlas()

    private static func buildNatureAtlas() -> NatureMicroAtlas {
        let sz = 256
        let count = sz * sz
        var rock = [Float](repeating: 0, count: count)
        var sand = [Float](repeating: 0, count: count)
        var canopy = [Float](repeating: 0, count: count)
        var wave = [Float](repeating: 0, count: count)
        let twoPi: Float = 2.0 * Float.pi

        for y in 0..<sz {
            let v: Float = Float(y) / Float(sz)
            for x in 0..<sz {
                let u: Float = Float(x) / Float(sz)
                let idx = y * sz + x

                var rSum: Float = 0
                var rAmp: Float = 0.52
                var rNorm: Float = 0
                var rFreq = 6
                for oct in 0..<5 {
                    let n: Float = periodicNoise(u, v, freq: rFreq, salt: 19 + oct * 29) * 2.0 - 1.0
                    let ridge: Float = 1.0 - abs(n)
                    rSum += (ridge * ridge) * rAmp
                    rNorm += rAmp
                    rAmp *= 0.52
                    rFreq *= 2
                }
                rock[idx] = rSum / max(0.001, rNorm)

                let warpS: Float = periodicNoise(u, v, freq: 5, salt: 107) * 0.14
                let rippleArg: Float = (v * 34.0 + u * 6.0 + warpS * 8.0) * twoPi
                let ripple: Float = sin(rippleArg) * 0.5 + 0.5
                let grain: Float = periodicNoise(u, v, freq: 48, salt: 139)
                let strata: Float = periodicNoise(u * 0.25, v, freq: 24, salt: 181)
                sand[idx] = ripple * 0.42 + strata * 0.36 + grain * 0.22

                let wx: Float = periodicNoise(u, v, freq: 4, salt: 211) - 0.5
                let wy: Float = periodicNoise(u, v, freq: 4, salt: 257) - 0.5
                let wu: Float = u + wx * 0.18
                let wv: Float = v + wy * 0.18
                let c0: Float = periodicNoise(wu, wv, freq: 7, salt: 307)
                let c1: Float = periodicNoise(wu, wv, freq: 14, salt: 353)
                let c2: Float = periodicNoise(wu, wv, freq: 28, salt: 401)
                let c3: Float = periodicNoise(wu, wv, freq: 56, salt: 449)
                canopy[idx] = (c0 * 0.42 + c1 * 0.28) + (c2 * 0.18 + c3 * 0.12)

                let w1: Float = periodicNoise(u, v, freq: 10, salt: 503)
                let w2: Float = periodicNoise(u + 0.37, v * 1.5, freq: 22, salt: 547)
                let w3: Float = periodicNoise(u * 1.3, v + 0.19, freq: 44, salt: 599)
                wave[idx] = w1 * 0.48 + w2 * 0.32 + w3 * 0.20
            }
        }
        return NatureMicroAtlas(rockCrag: rock, sandStrata: sand, cloudCanopy: canopy, waterWave: wave)
    }

    @inline(__always)
    private static func sampleAtlas(_ arr: [Float], u: Float, v: Float) -> Float {
        let mask = 255
        let fx: Float = u * 256.0
        let fy: Float = v * 256.0
        let x0 = Int(floor(fx)) & mask
        let y0 = Int(floor(fy)) & mask
        let x1 = (x0 + 1) & mask
        let y1 = (y0 + 1) & mask
        let tx: Float = fx - floor(fx)
        let ty: Float = fy - floor(fy)
        let a: Float = arr[y0 * 256 + x0]
        let b: Float = arr[y0 * 256 + x1]
        let c: Float = arr[y1 * 256 + x0]
        let d: Float = arr[y1 * 256 + x1]
        return (a * (1.0 - tx) + b * tx) * (1.0 - ty) + (c * (1.0 - tx) + d * tx) * ty
    }

    static func renderMilkyWayNebulaImage(tilt: Double = -0.22, seed: Int = 3) -> CGImage? {
        let key = Int((tilt * 20).rounded()) * 100 + (seed & 63)
        cacheLock.lock()
        if let hit = cachedMilkyWayImages[key] {
            cacheLock.unlock()
            return hit
        }
        cacheLock.unlock()

        let w = 240
        let h = 104
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let at = natureAtlas
        let tiltF = Float(tilt)
        let seedOff = Float(seed % 11) * 0.09

        for py in 0..<h {
            let v = Float(py) / Float(h)
            let bottomFade = max(0.0, min(1.0, (0.95 - v) / 0.28))
            for px in 0..<w {
                let u = Float(px) / Float(w)
                let bandCenterY: Float = 0.35 + tiltF * (u - 0.5)
                let dist: Float = (v - bandCenterY) / 0.22
                let bandEnv: Float = exp(-dist * dist * 1.45) * bottomFade
                if bandEnv < 0.015 { continue }

                let dustCloud: Float = sampleAtlas(at.cloudCanopy, u: u * 1.4 + seedOff, v: v * 1.6 - seedOff)
                let darkRift: Float = sampleAtlas(at.rockCrag, u: u * 2.1 + seedOff * 1.7, v: v * 2.2)
                let coreGlow: Float = exp(-pow((u - 0.62) / 0.26, 2.0))
                let riftCarve: Float = max(0.18, 1.0 - max(0.0, darkRift - 0.48) * 1.65 * exp(-dist * dist * 4.2))
                let starGrain: Float = (Float(hash2D(px &* 13 &+ seed &* 7, py &* 29 &+ 11)) - 0.5) * 0.15

                let density: Float = min(1.0, max(0.0, bandEnv * (0.42 + 0.78 * dustCloud + starGrain) * riftCarve))
                let alpha: Float = density * 0.36
                if alpha < 0.004 { continue }

                let cr: Float = min(1.0, 0.74 + 0.24 * coreGlow)
                let cg: Float = min(1.0, 0.83 + 0.12 * coreGlow)
                let cb: Float = 1.00

                let aByte = UInt8(max(0, min(255, Int((alpha * 255.0).rounded()))))
                let af = Float(aByte) / 255.0
                let idx = (py * w + px) * 4
                pixels[idx + 0] = UInt8(max(0, min(255, Int((cr * af * 255.0).rounded()))))
                pixels[idx + 1] = UInt8(max(0, min(255, Int((cg * af * 255.0).rounded()))))
                pixels[idx + 2] = UInt8(max(0, min(255, Int((cb * af * 255.0).rounded()))))
                pixels[idx + 3] = aByte
            }
        }

        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cg = CGImage(
                  width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else { return nil }

        cacheLock.lock()
        if cachedMilkyWayImages.count > 12 { cachedMilkyWayImages.removeAll() }
        cachedMilkyWayImages[key] = cg
        cacheLock.unlock()
        return cg
    }

    private struct WRGB {
        var r: Float
        var g: Float
        var b: Float

        @inline(__always)
        func mixed(_ o: WRGB, _ t: Float) -> WRGB {
            let k = min(1.0, max(0.0, t))
            return WRGB(r: r + (o.r - r) * k, g: g + (o.g - g) * k, b: b + (o.b - b) * k)
        }

        @inline(__always)
        func scaled(_ s: Float) -> WRGB {
            WRGB(r: r * s, g: g * s, b: b * s)
        }
    }

    /// Synthesizes a 336×168 per-pixel 3D normal-shaded foreground landscape / Fresnel lake / pelagic sea `CGImage`.
    static func renderNatureHorizonImage(
        biome: WidgetNatureBiomeKind,
        isDaylight: Bool,
        warmth: Double
    ) -> CGImage? {
        let wBucket = Int((min(1.0, max(0.0, warmth)) * 5.0).rounded())
        let cacheKey = biome.rawValue * 100 + (isDaylight ? 10 : 0) + wBucket

        cacheLock.lock()
        if let hit = cachedNatureHorizons[cacheKey] {
            cacheLock.unlock()
            return hit
        }
        cacheLock.unlock()

        let w = 336
        let h = 168
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let at = natureAtlas
        let wf = Float(min(1.0, max(0.0, warmth)))
        let sunX: Float = 0.76
        let hasWater = (biome == .alpineMirrorLake || biome == .turquoisePelagicSea)

        let farC: WRGB
        let nearC: WRGB
        let glowC: WRGB
        let waterC: WRGB
        let skyMidC: WRGB

        if isDaylight {
            switch biome {
            case .desertBarchanDunes:
                farC = WRGB(r: 0.62, g: 0.46, b: 0.34)
                nearC = WRGB(r: 0.40, g: 0.27, b: 0.19)
                glowC = WRGB(r: 0.99, g: 0.80 - 0.12 * wf, b: 0.50 - 0.12 * wf)
                waterC = WRGB(r: 0.92, g: 0.78, b: 0.58)
                skyMidC = WRGB(r: 0.34 + 0.22 * wf, g: 0.52, b: 0.74 - 0.18 * wf)
            case .turquoisePelagicSea:
                farC = WRGB(r: 0.20, g: 0.46, b: 0.58)
                nearC = WRGB(r: 0.09, g: 0.26, b: 0.38)
                glowC = WRGB(r: 0.94, g: 0.88 - 0.10 * wf, b: 0.76 - 0.14 * wf)
                waterC = WRGB(r: 0.13, g: 0.44, b: 0.56)
                skyMidC = WRGB(r: 0.20, g: 0.50, b: 0.76)
            default:
                farC = WRGB(r: 0.22, g: 0.36, b: 0.54)
                nearC = WRGB(r: 0.10, g: 0.19, b: 0.34)
                glowC = WRGB(r: 0.95, g: 0.83 - 0.14 * wf, b: 0.66 - 0.18 * wf)
                waterC = WRGB(r: 0.17, g: 0.38, b: 0.54)
                skyMidC = WRGB(r: 0.22 + 0.16 * wf, g: 0.48, b: 0.78 - 0.16 * wf)
            }
        } else {
            switch biome {
            case .desertBarchanDunes:
                farC = WRGB(r: 0.15, g: 0.14, b: 0.23)
                nearC = WRGB(r: 0.078, g: 0.076, b: 0.142)
                glowC = WRGB(r: 0.62, g: 0.54, b: 0.46)
                waterC = WRGB(r: 0.18, g: 0.20, b: 0.30)
                skyMidC = WRGB(r: 0.072, g: 0.098, b: 0.192)
            case .turquoisePelagicSea:
                farC = WRGB(r: 0.085, g: 0.185, b: 0.285)
                nearC = WRGB(r: 0.042, g: 0.102, b: 0.178)
                glowC = WRGB(r: 0.48, g: 0.72, b: 0.84)
                waterC = WRGB(r: 0.072, g: 0.215, b: 0.325)
                skyMidC = WRGB(r: 0.058, g: 0.118, b: 0.215)
            default:
                farC = WRGB(r: 0.105, g: 0.156, b: 0.278)
                nearC = WRGB(r: 0.048, g: 0.078, b: 0.158)
                glowC = WRGB(r: 0.56, g: 0.68, b: 0.88)
                waterC = WRGB(r: 0.088, g: 0.175, b: 0.295)
                skyMidC = WRGB(r: 0.062, g: 0.096, b: 0.195)
            }
        }

        let tierCount: Int = (biome == .turquoisePelagicSea) ? 1 : (hasWater ? 2 : 3)
        let waterLineY: Float = Float(h) * (biome == .turquoisePelagicSea ? 0.62 : 0.66)
        var ridgeY = [[Float]](repeating: [Float](repeating: Float(h + 10), count: w), count: tierCount)
        var ridgeSlope = [[Float]](repeating: [Float](repeating: 0, count: w), count: tierCount)

        for t in 0..<tierCount {
            let tf: Double = tierCount > 1 ? Double(t) / Double(tierCount - 1) : 0.0
            let baseFrac: Double = hasWater
                ? (0.64 + Double(t) * 0.03)
                : (0.63 + tf * 0.25)
            let ampFrac: Double = (biome == .desertBarchanDunes) ? 0.115 : (biome == .turquoisePelagicSea ? 0.095 : 0.145)
            let seed = Double(biome.rawValue * 7 + t * 5) + 2.3

            for px in 0..<w {
                let u = Double(px) / Double(w - 1)
                let n = fbm(u * (biome == .desertBarchanDunes ? 3.2 : 4.6) + seed, seed * 0.7, octaves: biome == .desertBarchanDunes ? 3 : 5)
                // Keep upper-right celestial corridor open so Sun/Moon is never blocked by mountain peaks!
                let skyClear = 1.0 - 0.42 * exp(-pow((u - 0.76) / 0.18, 2.0))
                let capeMask: Double = (biome == .turquoisePelagicSea)
                    ? max(0.0, 1.0 - pow(u / 0.52, 1.5))
                    : 1.0
                var pyVal = Float(Double(h) * (baseFrac - n * ampFrac * skyClear * capeMask))
                if biome == .turquoisePelagicSea && capeMask < 0.08 {
                    pyVal = waterLineY + 8.0
                }
                ridgeY[t][px] = pyVal
            }
            for px in 0..<w {
                let xm = max(0, px - 2)
                let xp = min(w - 1, px + 2)
                ridgeSlope[t][px] = (ridgeY[t][xp] - ridgeY[t][xm]) * 0.25
            }
        }

        for py in 0..<h {
            let fy = Float(py)
            let v = fy / Float(h)
            for px in 0..<w {
                let u = Float(px) / Float(w)
                var hitTier = -1
                for t in stride(from: tierCount - 1, through: 0, by: -1) {
                    if hasWater && fy >= waterLineY { continue }
                    if fy >= ridgeY[t][px] {
                        hitTier = t
                        break
                    }
                }

                if hitTier >= 0 {
                    let rTop = ridgeY[hitTier][px]
                    let dist = fy - rTop
                    let edgeAA = min(1.0, max(0.0, (dist + 0.75) / 1.35))
                    let tf: Float = tierCount > 1 ? Float(hitTier) / Float(tierCount - 1) : 1.0
                    let depthScale: Float = 1.2 + tf * 1.7
                    let matU: Float = u * depthScale + Float(hitTier) * 0.29
                    let matV: Float = (dist / Float(h)) * (depthScale * 1.35)
                    let du: Float = 0.005

                    let m0: Float
                    let mX: Float
                    let mY: Float
                    if biome == .desertBarchanDunes {
                        m0 = sampleAtlas(at.sandStrata, u: matU, v: matV * 1.4)
                        mX = sampleAtlas(at.sandStrata, u: matU + du, v: matV * 1.4)
                        mY = sampleAtlas(at.sandStrata, u: matU, v: matV * 1.4 + du)
                    } else {
                        m0 = sampleAtlas(at.rockCrag, u: matU * 1.25, v: matV * 1.15)
                        mX = sampleAtlas(at.rockCrag, u: matU * 1.25 + du, v: matV * 1.15)
                        mY = sampleAtlas(at.rockCrag, u: matU * 1.25, v: matV * 1.15 + du)
                    }

                    let macroSlope: Float = ridgeSlope[hitTier][px] * 0.38
                    let gullyFreq: Float = biome == .desertBarchanDunes ? 6.5 : 11.0
                    let gullySlope: Float = cos((u * gullyFreq + (m0 - 0.5) * 0.35 + Float(hitTier) * 1.7) * Float.pi * 2.0) * 0.32
                    let dMicroX: Float = (mX - m0) * 6.2
                    let dMicroY: Float = (mY - m0) * 6.2

                    var nx: Float = -(macroSlope + gullySlope * min(1.0, dist / 20.0) + dMicroX)
                    var ny: Float = 0.58 - dMicroY * 0.45
                    var nz: Float = 0.82
                    let invN: Float = 1.0 / max(0.001, sqrt(nx * nx + ny * ny + nz * nz))
                    nx *= invN; ny *= invN; nz *= invN

                    let lxRaw: Float = (sunX - u) * 1.65 + 0.32
                    let lyRaw: Float = 0.46
                    let lzRaw: Float = 0.58
                    let invL: Float = 1.0 / max(0.001, sqrt(lxRaw * lxRaw + lyRaw * lyRaw + lzRaw * lzRaw))
                    let ndotl: Float = max(0.0, nx * lxRaw * invL + ny * lyRaw * invL + nz * lzRaw * invL)

                    let baseTone = farC.mixed(nearC, 0.25 + tf * 0.75)
                    let shadowTone = baseTone.scaled(isDaylight ? 0.64 : 0.54).mixed(skyMidC, 0.16)
                    let litTone = baseTone.mixed(glowC, isDaylight ? (0.50 - tf * 0.12) : (0.40 - tf * 0.10))

                    var shade: Float = min(1.0, max(0.0, ndotl))
                    if biome == .desertBarchanDunes {
                        let slip: Float = max(0.0, min(1.0, (ndotl - 0.34) / 0.12))
                        shade = slip * slip * (3.0 - 2.0 * slip) * (0.82 + 0.18 * m0)
                    }

                    var col = shadowTone.mixed(litTone, shade)
                    if biome != .desertBarchanDunes && dist < 13.0 && m0 > 0.54 && shade > 0.42 {
                        let frost: Float = (1.0 - dist / 13.0) * (m0 - 0.54) * 1.55 * shade
                        col = col.mixed(glowC.mixed(WRGB(r: 0.98, g: 0.99, b: 1.0), 0.55), min(0.55, frost))
                    }
                    if dist < 3.0 {
                        let rim: Float = (1.0 - dist / 3.0) * (1.0 - abs(u - sunX) * 0.85)
                        col = col.mixed(glowC, max(0.0, rim * 0.48))
                    }
                    let aerial: Float = (1.0 - tf) * 0.34
                    col = col.mixed(waterC.mixed(glowC, 0.25), aerial)

                    let aByte = UInt8(max(0, min(255, Int((edgeAA * 255.0).rounded()))))
                    let af = Float(aByte) / 255.0
                    let idx = (py * w + px) * 4
                    pixels[idx + 0] = UInt8(max(0, min(255, Int((min(1, max(0, col.r)) * af * 255.0).rounded()))))
                    pixels[idx + 1] = UInt8(max(0, min(255, Int((min(1, max(0, col.g)) * af * 255.0).rounded()))))
                    pixels[idx + 2] = UInt8(max(0, min(255, Int((min(1, max(0, col.b)) * af * 255.0).rounded()))))
                    pixels[idx + 3] = aByte

                } else if hasWater && fy >= waterLineY - 0.8 {
                    let depth: Float = max(0.0, (fy - waterLineY) / max(1.0, Float(h) - waterLineY))
                    let edgeAA: Float = min(1.0, max(0.0, (fy - waterLineY + 0.8) / 1.4))
                    let perspZ: Float = 1.0 / (0.15 + depth * 1.15)
                    let wU: Float = (u - 0.5) * perspZ * 0.65 + 0.5
                    let wV: Float = perspZ * 0.42
                    let wC: Float = sampleAtlas(at.waterWave, u: wU, v: wV)
                    let wR: Float = sampleAtlas(at.waterWave, u: wU + 0.008, v: wV)
                    let dWx: Float = (wR - wC) * 8.5

                    // Schlick Fresnel reflection + capillary solar/lunar specular glint column!
                    let fresnel: Float = 0.22 + 0.68 * pow(1.0 - min(1.0, depth * 0.9), 2.4)
                    var col = nearC.mixed(waterC, 0.52 + 0.34 * (1.0 - depth))
                    col = col.mixed(skyMidC.mixed(glowC, 0.35), fresnel * 0.58)

                    // Reflected mountain silhouette in mirror lake
                    let mirrorY: Float = waterLineY - (fy - waterLineY) * 0.85 + dWx * 3.5
                    if tierCount > 0 && mirrorY >= ridgeY[0][px] {
                        col = col.mixed(nearC.scaled(0.76), 0.44 * (1.0 - depth * 0.65))
                    }

                    let sunColDist: Float = abs((u + dWx * 0.028) - sunX)
                    let glintWidth: Float = 0.035 + depth * 0.11
                    if sunColDist < glintWidth {
                        let spark: Float = pow(1.0 - sunColDist / glintWidth, 2.2) * max(0.0, (wC - 0.44) * 2.4)
                        col = col.mixed(glowC.mixed(WRGB(r: 1, g: 1, b: 1), 0.55), min(0.82, spark))
                    }

                    let _ = v
                    let aByte = UInt8(max(0, min(255, Int((edgeAA * 255.0).rounded()))))
                    let af = Float(aByte) / 255.0
                    let idx = (py * w + px) * 4
                    pixels[idx + 0] = UInt8(max(0, min(255, Int((min(1, max(0, col.r)) * af * 255.0).rounded()))))
                    pixels[idx + 1] = UInt8(max(0, min(255, Int((min(1, max(0, col.g)) * af * 255.0).rounded()))))
                    pixels[idx + 2] = UInt8(max(0, min(255, Int((min(1, max(0, col.b)) * af * 255.0).rounded()))))
                    pixels[idx + 3] = aByte
                }
            }
        }

        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cg = CGImage(
                  width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else { return nil }

        cacheLock.lock()
        if cachedNatureHorizons.count > 24 { cachedNatureHorizons.removeAll() }
        cachedNatureHorizons[cacheKey] = cg
        cacheLock.unlock()
        return cg
    }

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

@ViewBuilder
private func widgetCelestialRasterImage(_ cgImage: CGImage) -> some View {
    #if compiler(>=6.0)
    if #available(iOS 18.0, *) {
        Image(decorative: cgImage, scale: 2.0)
            .resizable()
            .interpolation(.high)
            .antialiased(true)
            .widgetAccentedRenderingMode(.desaturated)
    } else {
        Image(decorative: cgImage, scale: 2.0)
            .resizable()
            .interpolation(.high)
            .antialiased(true)
    }
    #else
    Image(decorative: cgImage, scale: 2.0)
        .resizable()
        .interpolation(.high)
        .antialiased(true)
    #endif
}

/// Giant Photorealistic 3D Selenographic Moon Sphere (Full LRO Maria, 3D Terminator Craters, & Transparent Home Screen Support!).
private struct WidgetSelenographicMoonOrb: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let illumination: Double
    let diameter: CGFloat
    var isWaxing: Bool = true
    var glowIntensity: Double = 1.0

    var body: some View {
        let f = min(1.0, max(0.05, illumination))
        let isAccented = (renderingMode != .fullColor)
        let coronaScale: CGFloat = 1.78

        ZStack {
            RadialGradient(
                stops: [
                    .init(color: Color(red: 1.0, green: 0.98, blue: 0.93).opacity((isAccented ? 0.20 : 0.34) * glowIntensity * (0.42 + 0.58 * f)), location: 0.00),
                    .init(color: Color(red: 0.86, green: 0.92, blue: 1.0).opacity((isAccented ? 0.11 : 0.20) * glowIntensity * (0.38 + 0.62 * f)), location: 0.34),
                    .init(color: Color(red: 0.68, green: 0.80, blue: 0.98).opacity((isAccented ? 0.04 : 0.09) * glowIntensity), location: 0.64),
                    .init(color: .clear, location: 1.00)
                ],
                center: .center,
                startRadius: diameter * 0.38,
                endRadius: diameter * coronaScale * 0.5
            )
            .frame(width: diameter * coronaScale, height: diameter * coronaScale)

            if let cgImg = WidgetPhysicalTextures.renderMoonPhaseImage(
                illumination: f,
                isWaxing: isWaxing,
                accentedGlass: isAccented
            ) {
                widgetCelestialRasterImage(cgImg)
                    .frame(width: diameter, height: diameter)
                    .overlay(
                        Circle()
                            .strokeBorder(
                                Color.white.opacity(isAccented ? 0.32 : 0.20),
                                lineWidth: 0.75
                            )
                    )
                    .shadow(color: Color.black.opacity(isAccented ? 0.18 : 0.32), radius: 10, x: 0, y: 3)
            }
        }
        .frame(width: diameter, height: diameter)
        .allowsHitTesting(false)
    }
}

/// Photorealistic Atmospheric Sky Sun (Blinding White-Gold Photosphere + Multi-Layer Rayleigh/Mie Atmospheric Corona — Zero Hard Sticker Outline!).
private struct WidgetSolarPhotosphereOrb: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let diameter: CGFloat
    let horizonWarmth: Double

    var body: some View {
        let w = min(1.0, max(0.0, horizonWarmth))
        let isAccented = (renderingMode != .fullColor)
        let coreAura = Color(red: 1.0, green: 0.95 - 0.12 * w, blue: 0.80 - 0.24 * w)
        let midScatter = Color(red: 1.0, green: 0.84 - 0.18 * w, blue: 0.54 - 0.22 * w)
        let outerScatter = Color(red: 0.98, green: 0.68 - 0.18 * w, blue: 0.38 - 0.14 * w)
        // `diameter` represents the visible solar photosphere disc; the PSF CGImage spans `diameter / 0.44` to include its seamless circumsolar corona!
        let psfFieldSize = diameter / 0.44
        let wideSkyBloomSize = diameter * 3.25

        ZStack {
            // Wide Rayleigh/Mie atmospheric sky dispersion halo
            RadialGradient(
                stops: [
                    .init(color: coreAura.opacity(isAccented ? 0.20 : 0.44), location: 0.00),
                    .init(color: midScatter.opacity(isAccented ? 0.12 : 0.24), location: 0.30),
                    .init(color: outerScatter.opacity(isAccented ? 0.05 : 0.10), location: 0.62),
                    .init(color: .clear, location: 1.00)
                ],
                center: .center,
                startRadius: diameter * 0.28,
                endRadius: wideSkyBloomSize * 0.5
            )
            .frame(width: wideSkyBloomSize, height: wideSkyBloomSize)

            if let cgImg = WidgetPhysicalTextures.renderSolarPhotosphereImage(
                horizonWarmth: w,
                accentedGlass: isAccented
            ) {
                widgetCelestialRasterImage(cgImg)
                    .frame(width: psfFieldSize, height: psfFieldSize)
            }
        }
        .frame(width: diameter, height: diameter)
        .allowsHitTesting(false)
    }
}

private struct WidgetSkyAtmosphere {
    let isDaylight: Bool
    let transitProgress: Double
    let horizonWarmth: Double
    let zenith: Color
    let midSky: Color
    let horizon: Color

    static func compute(date: Date, snapshot: PrayerSnapshot?) -> WidgetSkyAtmosphere {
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
                let warmth = max(0.0, min(1.0, 1.0 - edgeDist / 0.24))
                if u < 0.18 {
                    return WidgetSkyAtmosphere(
                        isDaylight: true, transitProgress: u, horizonWarmth: warmth,
                        zenith: Color(red: 0.08, green: 0.22, blue: 0.46),
                        midSky: Color(red: 0.18, green: 0.36, blue: 0.60),
                        horizon: Color(red: 0.56, green: 0.40, blue: 0.34)
                    )
                } else if u > 0.80 {
                    return WidgetSkyAtmosphere(
                        isDaylight: true, transitProgress: u, horizonWarmth: warmth,
                        zenith: Color(red: 0.09, green: 0.16, blue: 0.38),
                        midSky: Color(red: 0.24, green: 0.24, blue: 0.46),
                        horizon: Color(red: 0.62, green: 0.36, blue: 0.28)
                    )
                } else {
                    return WidgetSkyAtmosphere(
                        isDaylight: true, transitProgress: u, horizonWarmth: warmth * 0.32,
                        zenith: Color(red: 0.07, green: 0.22, blue: 0.48),
                        midSky: Color(red: 0.13, green: 0.34, blue: 0.62),
                        horizon: Color(red: 0.22, green: 0.45, blue: 0.70)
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
                    return WidgetSkyAtmosphere(
                        isDaylight: false, transitProgress: nightU, horizonWarmth: 0.55,
                        zenith: Color(red: 0.045, green: 0.072, blue: 0.168),
                        midSky: Color(red: 0.10, green: 0.15, blue: 0.30),
                        horizon: Color(red: 0.28, green: 0.20, blue: 0.34)
                    )
                } else if isMaghribAfterglow {
                    return WidgetSkyAtmosphere(
                        isDaylight: false, transitProgress: nightU, horizonWarmth: 0.60,
                        zenith: Color(red: 0.045, green: 0.065, blue: 0.158),
                        midSky: Color(red: 0.11, green: 0.12, blue: 0.26),
                        horizon: Color(red: 0.32, green: 0.18, blue: 0.26)
                    )
                } else {
                    return WidgetSkyAtmosphere(
                        isDaylight: false, transitProgress: nightU, horizonWarmth: 0.0,
                        zenith: Color(red: 0.032, green: 0.048, blue: 0.112),
                        midSky: Color(red: 0.058, green: 0.088, blue: 0.182),
                        horizon: Color(red: 0.098, green: 0.146, blue: 0.264)
                    )
                }
            }
        }

        let isDay = (fallbackHour >= 5.75 && fallbackHour <= 18.1)
        let u = isDay ? max(0, min(1, (fallbackHour - 5.75) / 12.35)) : 0.52
        return WidgetSkyAtmosphere(
            isDaylight: isDay,
            transitProgress: u,
            horizonWarmth: isDay ? 0.2 : 0.0,
            zenith: isDay ? Color(red: 0.07, green: 0.22, blue: 0.48) : Color(red: 0.032, green: 0.048, blue: 0.112),
            midSky: isDay ? Color(red: 0.13, green: 0.34, blue: 0.62) : Color(red: 0.058, green: 0.088, blue: 0.182),
            horizon: isDay ? Color(red: 0.22, green: 0.45, blue: 0.70) : Color(red: 0.098, green: 0.146, blue: 0.264)
        )
    }
}

/// Per-Pixel Astronomical Sky, Galactic Milky Way & 3D Normal-Mapped Nature Horizon Container Background (Zero Dashed Orbit Lines! Stripped cleanly when iOS Home Screen is Transparent while the Giant Sun/Moon stays visible in the foreground stage!).
private struct WidgetAstronomicalSkyBackdrop: View {
    let date: Date
    let snapshot: PrayerSnapshot?
    var biome: WidgetPhysicalTextures.WidgetNatureBiomeKind = .alpineMirrorLake
    var terrainOpacity: Double = 0.88

    var body: some View {
        let sky = WidgetSkyAtmosphere.compute(date: date, snapshot: snapshot)
        let activeThemeRaw = WidgetStoreBridge.snapshot().themeRaw
        let isIvoryMonochrome = (activeThemeRaw == "ivory" || activeThemeRaw == "minimal")

        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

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

                if !sky.isDaylight,
                   let mwCG = WidgetPhysicalTextures.renderMilkyWayNebulaImage(
                       tilt: biome == .desertBarchanDunes ? 0.18 : -0.22,
                       seed: biome.rawValue + 3
                   ) {
                    Image(decorative: mwCG, scale: 2.0)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: w, height: h * 0.74)
                        .position(x: w * 0.5, y: h * 0.34)
                        .opacity(0.84)
                        .blendMode(.screen)
                }

                if !sky.isDaylight {
                    Canvas { ctx, size in
                        for i in 0..<28 {
                            let sx = WidgetPhysicalTextures.hash2D(i &* 13 &+ 7, 31) * Double(size.width)
                            let sy = WidgetPhysicalTextures.hash2D(i &* 17 &+ 19, 67) * Double(size.height * 0.66)
                            let mag = WidgetPhysicalTextures.hash2D(i &* 23 &+ 3, 101)
                            let temp = WidgetPhysicalTextures.hash2D(i &* 37 &+ 11, 149)
                            let starCol: Color = temp < 0.28
                                ? Color(red: 1.0, green: 0.94, blue: 0.82)
                                : (temp > 0.72 ? Color(red: 0.82, green: 0.91, blue: 1.0) : .white)
                            let r = 0.44 + pow(mag, 1.5) * 0.86
                            let alpha = 0.20 + pow(mag, 1.2) * 0.56
                            if mag > 0.80 {
                                let hr = r * 3.0
                                ctx.fill(
                                    Path(ellipseIn: CGRect(x: sx - hr, y: sy - hr, width: hr * 2, height: hr * 2)),
                                    with: .radialGradient(
                                        Gradient(colors: [starCol.opacity(alpha * 0.34), .clear]),
                                        center: CGPoint(x: sx, y: sy),
                                        startRadius: 0,
                                        endRadius: hr
                                    )
                                )
                            }
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)),
                                with: .color(starCol.opacity(alpha))
                            )
                        }
                    }
                }

                if let terrainCG = WidgetPhysicalTextures.renderNatureHorizonImage(
                    biome: biome,
                    isDaylight: sky.isDaylight,
                    warmth: sky.horizonWarmth
                ) {
                    Image(decorative: terrainCG, scale: 2.0)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: w, height: h)
                        .opacity(terrainOpacity)
                }

                LinearGradient(
                    colors: [
                        Color.black.opacity(0.0),
                        Color.black.opacity(sky.isDaylight ? 0.24 : 0.30)
                    ],
                    startPoint: UnitPoint(x: 0.5, y: 0.34),
                    endPoint: .bottom
                )
            }
            .saturation(isIvoryMonochrome ? 0.0 : 1.0)
            .contrast(isIvoryMonochrome ? 1.08 : 1.0)
        }
    }
}

/// Foreground Celestial Sun / Moon Hero Layer — Placed OUTSIDE `.containerBackground` so it NEVER disappears when iOS Home Screen is set to Transparent / Clear!
/// Coordinates (`anchorXFraction`, `anchorYFraction`) are normalized against the true padded widget content frame (`0.0 ... 1.0`), ensuring the Sun & Moon always sit inside an open sky pocket without awkward top-border clipping!
private struct WidgetGiantCelestialStage: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let date: Date
    let snapshot: PrayerSnapshot?
    let hijriDay: Int
    let solarDiscDiameter: CGFloat
    let lunarDiscDiameter: CGFloat
    let anchorXFraction: CGFloat
    let anchorYFraction: CGFloat
    var transitDriftSpan: CGFloat = 10.0

    var body: some View {
        let sky = WidgetSkyAtmosphere.compute(date: date, snapshot: snapshot)
        let clampedDay = max(1, min(30, hijriDay))
        let phaseAngle = (Double(clampedDay) / 29.53) * .pi
        let moonIllum = max(0.08, min(1.0, sin(phaseAngle)))
        let isWaxing = clampedDay <= 15
        let isGlass = (renderingMode != .fullColor)

        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let u = CGFloat(sky.transitProgress)
            let driftX = (u - 0.5) * transitDriftSpan
            // Subtle natural diurnal elevation arc (slightly higher at solar/lunar culmination, gently lower near dawn/dusk)
            let arcLiftY = -CGFloat(sin(Double(u) * .pi)) * 5.0
            let posX = w * anchorXFraction + driftX
            let posY = h * anchorYFraction + arcLiftY

            ZStack {
                if sky.isDaylight {
                    WidgetSolarPhotosphereOrb(
                        diameter: solarDiscDiameter,
                        horizonWarmth: sky.horizonWarmth
                    )
                    .position(x: posX, y: posY)
                } else {
                    WidgetSelenographicMoonOrb(
                        illumination: moonIllum,
                        diameter: lunarDiscDiameter,
                        isWaxing: isWaxing,
                        glowIntensity: 1.15
                    )
                    .position(x: posX, y: posY)
                }

                if !isGlass {
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: Color.black.opacity(0.14), location: 0.48),
                            .init(color: Color.black.opacity(0.40), location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .padding(-24)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Deep Nocturnal Galactic Milky Way, Pinpoint Starfield & Per-Pixel Observatory Ridge Backdrop for Lunar Streak, Hijri Moon & Starlit Widgets.
private struct WidgetNocturnalLunarBackdrop: View {
    var biome: WidgetPhysicalTextures.WidgetNatureBiomeKind = .galacticObservatoryMassif

    var body: some View {
        let p = WidgetSurfacePalette(isDark: true)
        let pair = p.canvasPair
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.024, green: 0.036, blue: 0.098),
                        pair.top,
                        Color(red: 0.075, green: 0.114, blue: 0.218)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                if let mwCG = WidgetPhysicalTextures.renderMilkyWayNebulaImage(
                    tilt: biome == .desertBarchanDunes ? 0.18 : -0.24,
                    seed: biome.rawValue + 7
                ) {
                    Image(decorative: mwCG, scale: 2.0)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: w, height: h * 0.78)
                        .position(x: w * 0.5, y: h * 0.36)
                        .opacity(0.90)
                        .blendMode(.screen)
                }

                Canvas { ctx, size in
                    for i in 0..<36 {
                        let sx = WidgetPhysicalTextures.hash2D(i &* 19 &+ 5, 43) * Double(size.width)
                        let sy = WidgetPhysicalTextures.hash2D(i &* 29 &+ 11, 79) * Double(size.height * 0.74)
                        let mag = WidgetPhysicalTextures.hash2D(i &* 31 &+ 17, 113)
                        let temp = WidgetPhysicalTextures.hash2D(i &* 37 &+ 23, 151)
                        let starColor: Color = temp < 0.30
                            ? Color(red: 1.0, green: 0.95, blue: 0.84)
                            : (temp > 0.72 ? Color(red: 0.84, green: 0.91, blue: 1.0) : .white)
                        let r = 0.45 + pow(mag, 1.6) * 1.05
                        let alpha = 0.24 + pow(mag, 1.3) * 0.68

                        if mag > 0.78 {
                            let haloR = r * 3.4
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: sx - haloR, y: sy - haloR, width: haloR * 2, height: haloR * 2)),
                                with: .radialGradient(
                                    Gradient(colors: [starColor.opacity(alpha * 0.38), .clear]),
                                    center: CGPoint(x: sx, y: sy),
                                    startRadius: 0,
                                    endRadius: haloR
                                )
                            )
                        }

                        ctx.fill(
                            Path(ellipseIn: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)),
                            with: .color(starColor.opacity(alpha))
                        )
                    }
                }

                if let ridgeCG = WidgetPhysicalTextures.renderNatureHorizonImage(
                    biome: biome,
                    isDaylight: false,
                    warmth: 0.15
                ) {
                    Image(decorative: ridgeCG, scale: 2.0)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: w, height: h)
                        .opacity(0.86)
                }

                LinearGradient(
                    colors: [.clear, Color.black.opacity(0.28)],
                    startPoint: UnitPoint(x: 0.5, y: 0.44),
                    endPoint: .bottom
                )
            }
        }
    }
}

/// Theme-Synced Tactile Archival Cotton-Rag Mushaf Paper (Light) & Obsidian Basalt Grain (Dark) Backdrop.
private struct WidgetTactilePaperBackdrop: View {
    let isDark: Bool
    var isMineralCeramic: Bool = false

    var body: some View {
        let p = WidgetSurfacePalette(isDark: isDark)
        let pair = p.canvasPair
        let cgTex: CGImage? = isDark
            ? WidgetPhysicalTextures.obsidianMineralDarkImage
            : (isMineralCeramic ? WidgetPhysicalTextures.ceramicStoneLightImage : WidgetPhysicalTextures.archivalPaperLightImage)

        ZStack {
            LinearGradient(
                colors: [pair.top, pair.bottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if let cgTex {
                Image(decorative: cgTex, scale: 2.0)
                    .resizable(resizingMode: .tile)
                    .opacity(isDark ? 0.34 : 0.42)
                    .blendMode(isDark ? .overlay : .multiply)
            }

            RadialGradient(
                colors: [
                    p.accent.opacity(isDark ? 0.14 : 0.08),
                    .clear
                ],
                center: .topTrailing,
                startRadius: 6,
                endRadius: 180
            )

            LinearGradient(
                colors: isDark
                    ? [Color.white.opacity(0.05), Color.clear, Color.black.opacity(0.20)]
                    : [Color.white.opacity(0.42), Color.clear, Color.black.opacity(0.035)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

private enum WidgetLunarPhaseMath {
    static func streakIllumination(for streakDays: Int) -> Double {
        guard streakDays > 0 else { return 0.10 }
        if streakDays >= 30 {
            let cycleDay = ((streakDays - 1) % 30) + 1
            let cycleFrac = Double(cycleDay) / 30.0
            return min(1.0, 0.28 + 0.72 * pow(cycleFrac, 0.78))
        }
        switch streakDays {
        case 1: return 0.19
        case 2: return 0.26
        case 3: return 0.33
        case 4...6: return 0.38 + Double(streakDays - 4) * 0.055
        case 7: return 0.54
        case 8...13: return 0.59 + Double(streakDays - 8) * 0.042
        case 14: return 0.86
        default:
            let rem = min(1.0, Double(streakDays - 14) / 16.0)
            return 0.87 + rem * 0.13
        }
    }

    static func streakPhaseTitle(streakDays: Int, lang: AppLanguage) -> String {
        let illum = streakIllumination(for: streakDays)
        if streakDays == 0 {
            return AppLanguage.m(lang, en: "New Moon", id: "Bulan Baru", nl: "Nieuwe maan", fr: "Nouvelle lune", de: "Neumond", zh: "新月", ja: "新月")
        } else if illum < 0.44 {
            return AppLanguage.m(lang, en: "Waxing Crescent", id: "Hilal Sabit", nl: "Wassende sikkel", fr: "Premier croissant", de: "Zunehmende Sichel", zh: "蛾眉月", ja: "三日月")
        } else if illum < 0.62 {
            return AppLanguage.m(lang, en: "First Quarter", id: "Paruh Pertama", nl: "Eerste kwartier", fr: "Premier quartier", de: "Erstes Viertel", zh: "上弦月", ja: "上弦の月")
        } else if illum < 0.96 {
            return AppLanguage.m(lang, en: "Waxing Gibbous", id: "Cembung Purnama", nl: "Wassende maan", fr: "Gibbeuse croissante", de: "Zunehmender Mond", zh: "盈凸月", ja: "十三夜月")
        } else {
            return AppLanguage.m(lang, en: "Full Moon", id: "Purnama", nl: "Volle maan", fr: "Pleine lune", de: "Vollmond", zh: "满月", ja: "満月")
        }
    }
}

// MARK: - 1. Atmospheric Prayer Schedule & Live Countdown Widget (Giant Photorealistic Sun & Moon!)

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
        let base = makeEntry(for: now)
        var timestamps: [Date] = [now]

        for step in 1...12 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 10, to: now) {
                timestamps.append(d)
            }
        }
        // Include exact prayer & sun transition instants so adhan countdown switches at the exact second!
        for e in base.snapshot.todayEntries where e.time > now && e.time <= now.addingTimeInterval(4 * 3600) {
            timestamps.append(e.time.addingTimeInterval(1))
        }
        if base.snapshot.nextPrayer.time > now && base.snapshot.nextPrayer.time <= now.addingTimeInterval(4 * 3600) {
            timestamps.append(base.snapshot.nextPrayer.time.addingTimeInterval(1))
        }
        let startOfTomorrow = Calendar.current.startOfDay(for: now).addingTimeInterval(86401)
        if startOfTomorrow > now && startOfTomorrow <= now.addingTimeInterval(4 * 3600) {
            timestamps.append(startOfTomorrow)
        }

        let sortedUnique = Array(Set(timestamps.map { Int($0.timeIntervalSince1970) })).sorted().map { Date(timeIntervalSince1970: TimeInterval($0)) }
        let entries = sortedUnique.map { makeEntry(for: $0) }
        let nextReload = min(
            now.addingTimeInterval(2400),
            max(now.addingTimeInterval(60), base.snapshot.nextPrayer.time.addingTimeInterval(2))
        )
        completion(Timeline(entries: entries, policy: .after(nextReload)))
    }

    private func makeEntry(for date: Date) -> PrayerWidgetEntry {
        let shared = WidgetStoreBridge.snapshot()
        let presetID = shared.prayerCityPresetID
        let lang = AlQuranWidgetData.currentLanguage()
        let snap = QuranPrayerCalculator.snapshot(now: date, presetID: presetID)
        let hijri = AlQuranWidgetData.hijriInfo(for: date, lang: lang)
        return PrayerWidgetEntry(
            date: date,
            snapshot: snap,
            hijriDate: hijri.text,
            hijriDay: hijri.day,
            completedPrayers: AlQuranWidgetData.completedPrayersToday(for: date),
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
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: PrayerWidgetEntry

    var body: some View {
        let snap = entry.snapshot
        let lang = entry.language
        let window = prayerWindow(for: snap)
        let activePrayerKind = WidgetStoreBridge.currentEnteredObligatoryPrayer(in: snap, at: entry.date)
        let activePrayerID = activePrayerKind?.rawValue
        let isMarkedDone = activePrayerID.map { entry.completedPrayers.contains($0) } ?? false
        let isGlass = (renderingMode != .fullColor)

        let skyPrimary: Color = isGlass ? .primary : .white
        let skySecondary: Color = isGlass ? .secondary : Color.white.opacity(0.80)
        let skyGold: Color = isGlass ? .primary : Color(red: 1.00, green: 0.90, blue: 0.66)
        let textShadowColor: Color = isGlass ? .clear : Color.black.opacity(0.42)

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
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text(snap.preset.cityName)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(skyPrimary)
                        Text(entry.hijriDate)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(skySecondary)
                    }
                    .shadow(color: textShadowColor, radius: 4, x: 0, y: 1.5)

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(snap.nextPrayer.kind.title(for: lang))
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(skyGold)
                            .widgetAccentable()
                        Text(snap.formattedTime(snap.nextPrayer.time))
                            .font(.system(size: 29, weight: .bold).monospacedDigit())
                            .tracking(-0.8)
                            .foregroundStyle(skyPrimary)
                    }
                    .shadow(color: textShadowColor, radius: 5, x: 0, y: 1.5)
                }

                Spacer(minLength: 10)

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
                            .widgetAccentable()
                    }
                    .shadow(color: textShadowColor, radius: 3, x: 0, y: 1)

                    ProgressView(timerInterval: window, countsDown: false) {
                        EmptyView()
                    } currentValueLabel: {
                        EmptyView()
                    }
                    .tint(skyGold)
                }

                let obligatoryList = snap.todayEntries.filter(\.kind.isObligatory)
                let pearlInk = Color(red: 0.08, green: 0.11, blue: 0.18)

                VStack(spacing: 0) {
                    ForEach(Array(obligatoryList.enumerated()), id: \.element.id) { idx, item in
                        let pid = item.kind.rawValue
                        let checked = entry.completedPrayers.contains(pid)
                        let isNext = (item.kind == snap.nextPrayer.kind)
                        let hasEntered = WidgetStoreBridge.hasPrayerEntered(item.kind, in: snap, at: entry.date)
                        let canToggle = checked || hasEntered

                        let largeRowContent = HStack(spacing: 10) {
                            ZStack {
                                if checked {
                                    Circle()
                                        .fill(isGlass ? Color.primary : Color.white.opacity(0.94))
                                        .frame(width: 17, height: 17)
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 8.5, weight: .black))
                                        .foregroundStyle(isGlass ? Color.black : pearlInk)
                                } else if isNext {
                                    Circle()
                                        .fill(skyGold)
                                        .frame(width: 6.5, height: 6.5)
                                        .frame(width: 17, height: 17)
                                } else if hasEntered {
                                    Circle()
                                        .strokeBorder(skySecondary.opacity(0.50), lineWidth: 1.2)
                                        .frame(width: 14, height: 14)
                                        .frame(width: 17, height: 17)
                                } else {
                                    Circle()
                                        .fill(skySecondary.opacity(0.24))
                                        .frame(width: 4.5, height: 4.5)
                                        .frame(width: 17, height: 17)
                                }
                            }
                            .widgetAccentable()

                            Text(item.kind.title(for: lang))
                                .font(.system(size: 13.5, weight: isNext ? .semibold : .medium))
                                .foregroundStyle(checked ? skyPrimary.opacity(0.76) : (canToggle || isNext ? skyPrimary : skySecondary.opacity(0.72)))

                            Spacer()

                            Text(snap.formattedTime(item.time))
                                .font(.system(size: 13.5, weight: isNext ? .semibold : .regular).monospacedDigit())
                                .foregroundStyle(isNext ? skyGold : (canToggle ? skySecondary : skySecondary.opacity(0.62)))
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 33)
                        .background(
                            isNext
                                ? (isGlass ? Color.primary.opacity(0.14) : Color.white.opacity(0.12))
                                : Color.clear
                        )

                        if canToggle {
                            Button(intent: ToggleWidgetPrayerIntent(prayerID: pid)) {
                                largeRowContent
                            }
                            .buttonStyle(.plain)
                            .invalidatableContent()
                        } else {
                            largeRowContent
                        }

                        if idx < obligatoryList.count - 1 {
                            Rectangle()
                                .fill(isGlass ? Color.primary.opacity(0.10) : Color.white.opacity(0.09))
                                .frame(height: 0.5)
                                .padding(.leading, 39)
                                .padding(.trailing, 12)
                        }
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(isGlass ? Color.primary.opacity(0.07) : Color.white.opacity(0.10))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(Color.white.opacity(isGlass ? 0.12 : 0.16), lineWidth: 0.6)
                )
            }
            .background {
                WidgetGiantCelestialStage(
                    date: entry.date,
                    snapshot: snap,
                    hijriDay: entry.hijriDay,
                    solarDiscDiameter: 62,
                    lunarDiscDiameter: 86,
                    anchorXFraction: 0.72,
                    anchorYFraction: 0.19,
                    transitDriftSpan: 18.0
                )
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(for: .widget) {
                WidgetAstronomicalSkyBackdrop(date: entry.date, snapshot: snap)
            }

        case .systemMedium:
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2.5) {
                    Text(snap.preset.cityName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)

                    Spacer(minLength: 14)

                    Text(snap.nextPrayer.kind.title(for: lang))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(skyGold)
                        .widgetAccentable()

                    Text(snap.formattedTime(snap.nextPrayer.time))
                        .font(.system(size: 29, weight: .bold).monospacedDigit())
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
                .shadow(color: textShadowColor, radius: 4, x: 0, y: 1.5)
                .frame(maxWidth: .infinity, alignment: .leading)

                Rectangle()
                    .fill(isGlass ? Color.primary.opacity(0.16) : Color.white.opacity(0.18))
                    .frame(width: 0.75)
                    .padding(.vertical, 3)

                let pearlInk = Color(red: 0.08, green: 0.11, blue: 0.18)
                VStack(spacing: 3) {
                    ForEach(snap.todayEntries.filter(\.kind.isObligatory)) { item in
                        let pid = item.kind.rawValue
                        let checked = entry.completedPrayers.contains(pid)
                        let isNext = (item.kind == snap.nextPrayer.kind)
                        let hasEntered = WidgetStoreBridge.hasPrayerEntered(item.kind, in: snap, at: entry.date)
                        let canToggle = checked || hasEntered

                        let mediumRowContent = HStack(spacing: 6.5) {
                            ZStack {
                                if checked {
                                    Circle()
                                        .fill(isGlass ? Color.primary : Color.white.opacity(0.92))
                                        .frame(width: 13, height: 13)
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 7, weight: .black))
                                        .foregroundStyle(isGlass ? Color.black : pearlInk)
                                } else if hasEntered && !isNext {
                                    Circle()
                                        .strokeBorder(isGlass ? Color.secondary.opacity(0.55) : Color.white.opacity(0.55), lineWidth: 1.05)
                                        .frame(width: 10.5, height: 10.5)
                                        .frame(width: 13, height: 13)
                                } else {
                                    Circle()
                                        .fill(isNext ? skyGold : (isGlass ? Color.secondary.opacity(0.30) : Color.white.opacity(0.24)))
                                        .frame(width: isNext ? 5.5 : 4.0, height: isNext ? 5.5 : 4.0)
                                        .frame(width: 13, height: 13)
                                }
                            }
                            .widgetAccentable()

                            Text(item.kind.title(for: lang))
                                .font(.system(size: 11.5, weight: isNext ? .semibold : .medium))
                                .foregroundStyle(isNext ? skyPrimary : (checked ? skySecondary : (canToggle ? skyPrimary.opacity(0.92) : skySecondary.opacity(0.68))))
                                .lineLimit(1)

                            Spacer(minLength: 4)

                            Text(snap.formattedTime(item.time))
                                .font(.system(size: 11.5, weight: isNext ? .semibold : .medium).monospacedDigit())
                                .foregroundStyle(isNext ? skyGold : (canToggle ? skySecondary : skySecondary.opacity(0.60)))
                        }
                        .padding(.horizontal, 6)
                        .frame(height: 21)
                        .background(
                            isNext
                                ? (isGlass ? Color.primary.opacity(0.13) : Color.white.opacity(0.12))
                                : Color.clear,
                            in: Capsule(style: .continuous)
                        )
                        .shadow(color: isNext ? .clear : textShadowColor, radius: 3, x: 0, y: 1)

                        if canToggle {
                            Button(intent: ToggleWidgetPrayerIntent(prayerID: pid)) {
                                mediumRowContent
                            }
                            .buttonStyle(.plain)
                            .invalidatableContent()
                        } else {
                            mediumRowContent
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(2)
            .background {
                WidgetGiantCelestialStage(
                    date: entry.date,
                    snapshot: snap,
                    hijriDay: entry.hijriDay,
                    solarDiscDiameter: 46,
                    lunarDiscDiameter: 60,
                    anchorXFraction: 0.36,
                    anchorYFraction: 0.22,
                    transitDriftSpan: 10.0
                )
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(for: .widget) {
                WidgetAstronomicalSkyBackdrop(date: entry.date, snapshot: snap)
            }

        default:
            let pearlInk = Color(red: 0.08, green: 0.11, blue: 0.18)
            VStack(alignment: .leading, spacing: 2.5) {
                HStack(alignment: .center, spacing: 6) {
                    Text(snap.preset.cityName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)
                        .shadow(color: textShadowColor, radius: 3, x: 0, y: 1)

                    Spacer(minLength: 4)

                    if let activePrayerID {
                        Button(intent: ToggleWidgetPrayerIntent(prayerID: activePrayerID)) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(
                                    isMarkedDone
                                        ? (isGlass ? Color.black : pearlInk)
                                        : skyPrimary.opacity(0.88)
                                )
                                .frame(width: 24, height: 22)
                                .background(
                                    isMarkedDone
                                        ? (isGlass ? Color.primary : Color.white.opacity(0.92))
                                        : (isGlass ? Color.primary.opacity(0.14) : Color.white.opacity(0.17)),
                                    in: Capsule(style: .continuous)
                                )
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(
                                            Color.white.opacity(isMarkedDone ? 0.0 : 0.20),
                                            lineWidth: 0.55
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                        .invalidatableContent()
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .leading, spacing: 2) {
                    Text(snap.nextPrayer.kind.title(for: lang))
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(skyGold)
                        .lineLimit(1)
                        .widgetAccentable()

                    Text(snap.formattedTime(snap.nextPrayer.time))
                        .font(.system(size: 31, weight: .bold).monospacedDigit())
                        .tracking(-0.9)
                        .foregroundStyle(skyPrimary)

                    Text(timerInterval: window, countsDown: true)
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .contentTransition(.numericText(countsDown: true))
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)
                }
                .shadow(color: textShadowColor, radius: 4, x: 0, y: 1.5)

                ProgressView(timerInterval: window, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .tint(skyGold)
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                WidgetGiantCelestialStage(
                    date: entry.date,
                    snapshot: snap,
                    hijriDay: entry.hijriDay,
                    solarDiscDiameter: 54,
                    lunarDiscDiameter: 76,
                    anchorXFraction: 0.77,
                    anchorYFraction: 0.23,
                    transitDriftSpan: 8.0
                )
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(for: .widget) {
                WidgetAstronomicalSkyBackdrop(date: entry.date, snapshot: snap)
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
            AppLanguage.m(lang, en: "Photorealistic Sun & Moon sky with live prayer countdown.", id: "Matahari & Bulan asli berukuran penuh dengan hitung mundur waktu sholat.", nl: "Fotorealistische zon & maan met live aftellen tot het gebed.", fr: "Soleil et Lune photoréalistes et compte à rebours.", de: "Fotorealistische Sonne & Mond mit Gebets-Countdown.", zh: "真实日月天体与实时礼拜倒计时。", ja: "リアルな太陽と月の天体表示と礼拝カウントダウン。")
        )
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - 1B. Pure Minimalist Variation: Minimal Prayer Widget (Matte Paper/Ink, Zero Chrome!)

private struct MinimalPrayerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: PrayerWidgetEntry

    var body: some View {
        let isDark = WidgetSurfacePalette.resolveIsDark(systemScheme: colorScheme)
        let isGlass = (renderingMode != .fullColor)
        let p = WidgetSurfacePalette(isDark: isDark)
        let primaryInk: Color = isGlass ? .primary : p.primaryInk
        let secondaryInk: Color = isGlass ? .secondary : p.secondaryInk
        let snap = entry.snapshot
        let lang = entry.language
        let window = prayerWindow(for: snap)

        if family == .systemMedium {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(snap.nextPrayer.kind.title(for: lang))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(secondaryInk)

                    Text(snap.formattedTime(snap.nextPrayer.time))
                        .font(.system(size: 32, weight: .light).monospacedDigit())
                        .tracking(-1.1)
                        .foregroundStyle(primaryInk)

                    Spacer(minLength: 4)

                    Text(timerInterval: window, countsDown: true)
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .contentTransition(.numericText(countsDown: true))
                        .foregroundStyle(secondaryInk.opacity(0.85))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 4.5) {
                    ForEach(snap.todayEntries.filter(\.kind.isObligatory)) { item in
                        let pid = item.kind.rawValue
                        let checked = entry.completedPrayers.contains(pid)
                        let isNext = (item.kind == snap.nextPrayer.kind)
                        let hasEntered = WidgetStoreBridge.hasPrayerEntered(item.kind, in: snap, at: entry.date)
                        let canToggle = checked || hasEntered

                        let minimalRowContent = HStack(spacing: 6) {
                            Text(item.kind.title(for: lang))
                                .font(.system(size: 11.5, weight: isNext ? .semibold : .regular))
                                .foregroundStyle(isNext ? primaryInk : (canToggle ? secondaryInk : secondaryInk.opacity(0.58)))
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            if checked {
                                Circle()
                                    .fill(primaryInk.opacity(0.60))
                                    .frame(width: 4.5, height: 4.5)
                                    .widgetAccentable()
                            }
                            Text(snap.formattedTime(item.time))
                                .font(.system(size: 11.5, weight: isNext ? .semibold : .regular).monospacedDigit())
                                .foregroundStyle(isNext ? primaryInk : (canToggle ? secondaryInk : secondaryInk.opacity(0.55)))
                        }
                        .frame(height: 19)

                        if canToggle {
                            Button(intent: ToggleWidgetPrayerIntent(prayerID: pid)) {
                                minimalRowContent
                            }
                            .buttonStyle(.plain)
                        } else {
                            minimalRowContent
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(2)
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(p.minimalistMatteCanvas, for: .widget)
        } else if family == .accessoryInline {
            let abbr = snap.nextPrayer.kind.title(for: lang)
            Label("\(abbr) \(snap.formattedTime(snap.nextPrayer.time))", systemImage: snap.nextPrayer.kind.systemIcon)
                .widgetURL(URL(string: "alquran://prayer"))
                .containerBackground(.clear, for: .widget)
        } else if family == .accessoryCircular {
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 1) {
                    Text(String(snap.nextPrayer.kind.title(for: lang).prefix(3)).uppercased())
                        .font(.system(size: 8.5, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                        .widgetAccentable()
                    Text(snap.formattedTime(snap.nextPrayer.time))
                        .font(.system(size: 11.5, weight: .bold, design: .rounded).monospacedDigit())
                        .minimumScaleFactor(0.75)
                }
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(.clear, for: .widget)
        } else if family == .accessoryRectangular {
            let upcoming = Array(snap.todayEntries.filter { $0.kind.isObligatory && $0.time >= entry.date }.prefix(3))
            let displayRows = upcoming.isEmpty ? Array(snap.todayEntries.filter(\.kind.isObligatory).prefix(3)) : upcoming
            VStack(alignment: .leading, spacing: 2.5) {
                ForEach(Array(displayRows.enumerated()), id: \.offset) { idx, item in
                    HStack(spacing: 4) {
                        Text(item.kind.title(for: lang))
                            .font(.system(size: 11.5, weight: idx == 0 ? .bold : .medium))
                            .foregroundStyle(idx == 0 ? .primary : .secondary)
                            .widgetAccentable(idx == 0)
                        Spacer(minLength: 4)
                        Text(snap.formattedTime(item.time))
                            .font(.system(size: 11.5, weight: idx == 0 ? .bold : .regular, design: .rounded).monospacedDigit())
                            .foregroundStyle(idx == 0 ? .primary : .secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(.clear, for: .widget)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text(snap.nextPrayer.kind.title(for: lang))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(secondaryInk)
                    .lineLimit(1)

                Spacer(minLength: 6)

                Text(snap.formattedTime(snap.nextPrayer.time))
                    .font(.system(size: 34, weight: .light).monospacedDigit())
                    .tracking(-1.2)
                    .foregroundStyle(primaryInk)

                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 11.5, weight: .regular).monospacedDigit())
                    .contentTransition(.numericText(countsDown: true))
                    .foregroundStyle(secondaryInk)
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
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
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
        let entry = makeEntry(for: now)
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func makeEntry(for date: Date) -> TasbihWidgetEntry {
        let snap = WidgetStoreBridge.snapshot()
        return TasbihWidgetEntry(
            date: date,
            count: max(0, snap.tasbihCount),
            cycle: [33, 99].contains(snap.tasbihCycle) ? snap.tasbihCycle : 33,
            phraseOverrideIndex: max(0, snap.tasbihPhraseIdx),
            language: AlQuranWidgetData.currentLanguage()
        )
    }
}

private struct TasbihWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: TasbihWidgetEntry

    fileprivate static let wheelPhrases: [(arabic: String, latin: String)] = [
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
        let isDark = WidgetSurfacePalette.resolveIsDark(systemScheme: colorScheme)
        let isGlass = (renderingMode != .fullColor)
        let p = WidgetSurfacePalette(isDark: isDark)
        let primaryInk: Color = isGlass ? .primary : p.primaryInk
        let secondaryInk: Color = isGlass ? .secondary : p.secondaryInk
        let accentInk: Color = isGlass ? .primary : p.accent
        let ringTrack: Color = isGlass ? Color.primary.opacity(0.18) : p.hairline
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
                            .foregroundStyle(secondaryInk)
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button(intent: ResetWidgetTasbihIntent()) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(secondaryInk.opacity(0.80))
                                .frame(width: 24, height: 24)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer(minLength: 0)

                    Text(phrase.arabic)
                        .font(.custom("AmiriQuran-Regular", size: 22))
                        .foregroundStyle(primaryInk)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    let totalLabel = AppLanguage.m(entry.language, en: "Total", id: "Total", nl: "Totaal", fr: "Total", de: "Gesamt", zh: "累计", ja: "合計")
                    Text("\(inCycle) / \(entry.cycle) · \(totalLabel) \(entry.count)")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(secondaryInk)
                        .contentTransition(.numericText())
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button(intent: IncrementWidgetTasbihIntent()) {
                    ZStack {
                        Circle()
                            .stroke(ringTrack, lineWidth: 3.5)
                        Circle()
                            .trim(from: 0, to: max(0.03, frac))
                            .stroke(accentInk, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .widgetAccentable()
                        Text("\(inCycle)")
                            .font(.system(size: 26, weight: .semibold).monospacedDigit())
                            .foregroundStyle(primaryInk)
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
                            .foregroundStyle(secondaryInk)
                            .lineLimit(1)
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 2)

                    Button(intent: ResetWidgetTasbihIntent()) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(secondaryInk.opacity(0.75))
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 0)

                Button(intent: IncrementWidgetTasbihIntent()) {
                    VStack(spacing: 5) {
                        ZStack {
                            Circle()
                                .stroke(ringTrack, lineWidth: 3)
                            Circle()
                                .trim(from: 0, to: max(0.04, frac))
                                .stroke(accentInk, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                                .widgetAccentable()
                            Text("\(inCycle)")
                                .font(.system(size: 23, weight: .semibold).monospacedDigit())
                                .foregroundStyle(primaryInk)
                                .contentTransition(.numericText())
                        }
                        .frame(width: 60, height: 60)

                        Text(phrase.arabic)
                            .font(.custom("AmiriQuran-Regular", size: 15))
                            .foregroundStyle(primaryInk.opacity(0.92))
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
        let lang = AlQuranWidgetData.currentLanguage()
        let startOfTomorrow = Calendar.current.startOfDay(for: now).addingTimeInterval(86401)
        let entries = [
            DailyVerseEntry(date: now, verse: AlQuranWidgetData.dailyVerse(for: now), language: lang),
            DailyVerseEntry(date: startOfTomorrow, verse: AlQuranWidgetData.dailyVerse(for: startOfTomorrow), language: lang)
        ]
        completion(Timeline(entries: entries, policy: .after(min(startOfTomorrow, now.addingTimeInterval(3600)))))
    }
}

private struct DailyVerseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: DailyVerseEntry

    var body: some View {
        let isDark = WidgetSurfacePalette.resolveIsDark(systemScheme: colorScheme)
        let isGlass = (renderingMode != .fullColor)
        let p = WidgetSurfacePalette(isDark: isDark)
        let primaryInk: Color = isGlass ? .primary : p.primaryInk
        let secondaryInk: Color = isGlass ? .secondary : p.secondaryInk
        let accentInk: Color = isGlass ? .primary : p.accent
        let lang = entry.language
        let isLarge = (family == .systemLarge)
        let isSmall = (family == .systemSmall)
        let link = URL(string: "alquran://ayah/\(entry.verse.surahNumber)/\(entry.verse.ayahNumber)")

        VStack(alignment: .leading, spacing: isLarge ? 12 : 4) {
            HStack(alignment: .center) {
                Text(isSmall ? "\(entry.verse.surahNumber):\(entry.verse.ayahNumber)" : entry.verse.reference)
                    .font(.system(size: isLarge ? 12 : 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(accentInk)
                    .lineLimit(1)
                    .widgetAccentable()

                Spacer()

                Button(intent: CycleWidgetDailyVerseIntent()) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(secondaryInk.opacity(0.82))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 2)

            VStack(alignment: .leading, spacing: isLarge ? 12 : 5) {
                Text(entry.verse.arabic)
                    .font(.custom("AmiriQuran-Regular", size: isLarge ? 25 : (isSmall ? 16 : 18.5)))
                    .foregroundStyle(primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(isLarge ? 7 : 2.5)
                    .lineLimit(isLarge ? 5 : 2)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(entry.verse.translation(for: lang))
                    .font(.system(size: isLarge ? 14 : (isSmall ? 11 : 11.5), weight: .regular))
                    .foregroundStyle(secondaryInk)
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
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: DailyVerseEntry

    var body: some View {
        let isDark = WidgetSurfacePalette.resolveIsDark(systemScheme: colorScheme)
        let isGlass = (renderingMode != .fullColor)
        let p = WidgetSurfacePalette(isDark: isDark)
        let primaryInk: Color = isGlass ? .primary : p.primaryInk
        let secondaryInk: Color = isGlass ? .secondary : p.secondaryInk
        let lang = entry.language
        let link = URL(string: "alquran://ayah/\(entry.verse.surahNumber)/\(entry.verse.ayahNumber)")

        switch family {
        case .systemSmall:
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.verse.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 16))
                    .foregroundStyle(primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Spacer(minLength: 2)

                Text(entry.verse.translation(for: lang))
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(secondaryInk)
                    .lineSpacing(1.5)
                    .lineLimit(3)

                Text("\(entry.verse.surahNumber):\(entry.verse.ayahNumber)")
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(secondaryInk.opacity(0.68))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(link)
            .containerBackground(p.minimalistMatteCanvas, for: .widget)

        case .systemLarge:
            VStack(alignment: .leading, spacing: 14) {
                Spacer(minLength: 4)

                Text(entry.verse.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 26))
                    .foregroundStyle(primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(8)
                    .lineLimit(5)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(entry.verse.translation(for: lang))
                    .font(.system(size: 14.5, weight: .regular))
                    .foregroundStyle(secondaryInk)
                    .lineSpacing(4.5)
                    .lineLimit(5)

                Spacer(minLength: 4)

                Text(entry.verse.reference)
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(secondaryInk.opacity(0.72))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(link)
            .containerBackground(p.minimalistMatteCanvas, for: .widget)

        default:
            VStack(alignment: .leading, spacing: 6) {
                Spacer(minLength: 0)

                Text(entry.verse.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 19))
                    .foregroundStyle(primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(3)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(entry.verse.translation(for: lang))
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(secondaryInk)
                    .lineSpacing(2)
                    .lineLimit(2)

                Spacer(minLength: 0)

                Text(entry.verse.reference)
                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(secondaryInk.opacity(0.70))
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
    let surahNumber: Int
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
        let entry = loadEntry(for: now)
        completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(1800))))
    }

    private func loadEntry(for date: Date) -> ReadingProgressEntry {
        let snap = WidgetStoreBridge.snapshot()
        let sNum = max(1, min(114, snap.lastSurahNumber))
        let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: sNum)
        return ReadingProgressEntry(
            date: date,
            surahNumber: sNum,
            surahName: snap.lastSurahName.isEmpty ? canonical.latin : snap.lastSurahName,
            surahArabic: snap.lastSurahArabic.isEmpty ? canonical.arabic : snap.lastSurahArabic,
            ayahNumber: max(1, snap.lastAyahNumber),
            pageNumber: max(1, snap.lastPage),
            todayPages: max(0, snap.readPagesTodayCount),
            dailyGoal: max(1, snap.dailyPageGoal),
            allTimePages: max(0, snap.readPagesAllCount),
            streakDays: max(0, snap.streakDays),
            language: AlQuranWidgetData.currentLanguage()
        )
    }
}

private struct ReadingProgressWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: ReadingProgressEntry

    var body: some View {
        let isDark = WidgetSurfacePalette.resolveIsDark(systemScheme: colorScheme)
        let isGlass = (renderingMode != .fullColor)
        let p = WidgetSurfacePalette(isDark: isDark)
        let primaryInk: Color = isGlass ? .primary : p.primaryInk
        let secondaryInk: Color = isGlass ? .secondary : p.secondaryInk
        let accentInk: Color = isGlass ? .primary : p.accent
        let ringTrack: Color = isGlass ? Color.primary.opacity(0.18) : p.hairline
        let pillFill: Color = isGlass ? Color.primary.opacity(0.14) : p.subtlePillFill
        let lang = entry.language
        let verseWord = AppLanguage.m(lang, en: "Verse", id: "Ayat", nl: "Vers", fr: "Verset", de: "Vers", zh: "第", ja: "第")
        let verseText = "\(verseWord) \(entry.ayahNumber)"
        let pageText = AppLanguage.pageLabel(lang, entry.pageNumber)
        let pct = Int((min(1.0, Double(entry.allTimePages) / 604.0) * 100.0).rounded())
        let dailyFrac = min(1.0, Double(entry.todayPages) / Double(max(1, entry.dailyGoal)))
        let exactLink = URL(string: "alquran://ayah/\(entry.surahNumber)/\(entry.ayahNumber)")

        switch family {
        case .accessoryCircular:
            Gauge(value: dailyFrac) {
                Text(AppLanguage.m(lang, en: "PG", id: "HAL", nl: "PG", fr: "PG", de: "S.", zh: "页", ja: "頁")).font(.system(size: 8))
            } currentValueLabel: {
                Text("\(entry.todayPages)").font(.system(size: 16, weight: .semibold).monospacedDigit())
            }
            .gaugeStyle(.accessoryCircular)
            .widgetAccentable()
            .widgetURL(exactLink)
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
            .widgetURL(exactLink)
            .containerBackground(.clear, for: .widget)

        case .systemMedium:
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(AppLanguage.m(lang, en: "Continue Reading", id: "Lanjut Baca", nl: "Verder lezen", fr: "Continuer", de: "Weiterlesen", zh: "继续诵读", ja: "続きを読む"))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(secondaryInk)

                    Text(entry.surahName)
                        .font(.system(size: 20, weight: .semibold))
                        .tracking(-0.3)
                        .foregroundStyle(primaryInk)
                        .lineLimit(1)

                    Text("\(verseText) · \(pageText)")
                        .font(.system(size: 12, weight: .regular).monospacedDigit())
                        .foregroundStyle(secondaryInk)

                    Spacer(minLength: 2)

                    Text(entry.surahArabic)
                        .font(.custom("AmiriQuran-Regular", size: 22))
                        .foregroundStyle(primaryInk.opacity(0.88))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 8) {
                    ZStack {
                        Circle().stroke(ringTrack, lineWidth: 3.5)
                        Circle()
                            .trim(from: 0, to: max(0.05, dailyFrac))
                            .stroke(accentInk, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .widgetAccentable()
                        VStack(spacing: 0) {
                            Text("\(entry.todayPages)/\(entry.dailyGoal)")
                                .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(primaryInk)
                                .contentTransition(.numericText())
                            Text("\(pct)%")
                                .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(secondaryInk)
                        }
                    }
                    .frame(width: 64, height: 64)

                    Button(intent: LogWidgetPageReadIntent()) {
                        Text(AppLanguage.m(lang, en: "+1 Page", id: "+1 Hal", nl: "+1 Pag.", fr: "+1 Page", de: "+1 Seite", zh: "+1 页", ja: "+1 頁"))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(accentInk)
                            .padding(.horizontal, 11)
                            .frame(height: 25)
                            .background(pillFill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .widgetURL(exactLink)
            .containerBackground(for: .widget) { WidgetTactilePaperBackdrop(isDark: isDark) }

        default:
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(AppLanguage.m(lang, en: "Last Read", id: "Terakhir Baca", nl: "Verder lezen", fr: "Lecture", de: "Weiterlesen", zh: "上次阅读", ja: "前回の続き"))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(secondaryInk)
                        .lineLimit(1)

                    Spacer()

                    Button(intent: LogWidgetPageReadIntent()) {
                        Text("+1")
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(accentInk)
                            .padding(.horizontal, 7)
                            .frame(height: 20)
                            .background(pillFill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 4)

                Text(entry.surahName)
                    .font(.system(size: 17, weight: .semibold))
                    .tracking(-0.3)
                    .foregroundStyle(primaryInk)
                    .lineLimit(1)

                Text("\(verseText) · \(pageText)")
                    .font(.system(size: 11, weight: .regular).monospacedDigit())
                    .foregroundStyle(secondaryInk)

                ProgressView(value: max(0.04, dailyFrac))
                    .tint(accentInk)
                    .padding(.top, 3)

                Text("\(entry.todayPages)/\(entry.dailyGoal) · \(pct)%")
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(secondaryInk)
                    .contentTransition(.numericText())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(exactLink)
            .containerBackground(for: .widget) { WidgetTactilePaperBackdrop(isDark: isDark) }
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

// MARK: - 5. Daily Worship & Fasting Horizon Widget (Giant Sun/Moon + 5 Prayers & Fasting!)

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
        let base = loadEntry(for: now)
        var timestamps: [Date] = [now]
        for step in 1...8 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 15, to: now) {
                timestamps.append(d)
            }
        }
        for t in [base.snapshot.imsakTime, base.snapshot.sunriseTime, base.snapshot.maghribTime, base.snapshot.nextPrayer.time] where t > now && t <= now.addingTimeInterval(3 * 3600) {
            timestamps.append(t.addingTimeInterval(1))
        }
        let sorted = Array(Set(timestamps.map { Int($0.timeIntervalSince1970) })).sorted().map { Date(timeIntervalSince1970: TimeInterval($0)) }
        let entries = sorted.map { loadEntry(for: $0) }
        let next = min(now.addingTimeInterval(3600), max(now.addingTimeInterval(60), base.snapshot.nextPrayer.time.addingTimeInterval(2)))
        completion(Timeline(entries: entries, policy: .after(next)))
    }

    private func loadEntry(for date: Date) -> WorshipTrackerEntry {
        let shared = WidgetStoreBridge.snapshot()
        let presetID = shared.prayerCityPresetID
        let lang = AlQuranWidgetData.currentLanguage()
        let snap = QuranPrayerCalculator.snapshot(now: date, presetID: presetID)
        let hijri = AlQuranWidgetData.hijriInfo(for: date, lang: lang)
        return WorshipTrackerEntry(
            date: date,
            snapshot: snap,
            hijriDay: hijri.day,
            completed: AlQuranWidgetData.completedPrayersToday(for: date),
            fastedToday: AlQuranWidgetData.fastedToday(for: date),
            isRamadan: hijri.month == 9 || shared.isRamadan,
            qadhaRemaining: max(0, shared.qadhaRemaining),
            maghribTime: snap.formattedTime(snap.maghribTime),
            imsakTime: snap.formattedTime(snap.imsakTime),
            language: lang
        )
    }
}

private struct WorshipTrackerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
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
        let isGlass = (renderingMode != .fullColor)
        let skyPrimary: Color = isGlass ? .primary : .white
        let skySecondary: Color = isGlass ? .secondary : Color.white.opacity(0.80)
        let skyGold: Color = isGlass ? .primary : Color(red: 1.00, green: 0.90, blue: 0.66)
        let textShadowColor: Color = isGlass ? .clear : Color.black.opacity(0.42)
        let doneCount = obligatoryPrayers.filter { entry.completed.contains($0.rawValue) }.count

        let pearlInk = Color(red: 0.08, green: 0.11, blue: 0.18)
        let sharedSnap = WidgetStoreBridge.snapshot()
        let canToggleFasting = entry.fastedToday || WidgetStoreBridge.canLogFastingNow(
            in: entry.snapshot,
            dayOffset: sharedSnap.hijriDayOffset,
            at: entry.date
        )

        if family == .systemSmall {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center, spacing: 6) {
                    Text(
                        entry.isRamadan
                            ? AppLanguage.m(lang, en: "Ramadan", id: "Ramadhan", nl: "Ramadan", fr: "Ramadan", de: "Ramadan", zh: "斋月", ja: "ラマダン")
                            : AppLanguage.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食")
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(skyGold)
                    .lineLimit(1)
                    .shadow(color: textShadowColor, radius: 3, x: 0, y: 1)
                    .widgetAccentable()

                    Spacer(minLength: 4)

                    if canToggleFasting {
                        Button(intent: ToggleWidgetFastingIntent()) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(
                                    entry.fastedToday
                                        ? (isGlass ? Color.black : pearlInk)
                                        : skyPrimary.opacity(0.86)
                                )
                                .frame(width: 24, height: 22)
                                .background(
                                    entry.fastedToday
                                        ? (isGlass ? Color.primary : Color.white.opacity(0.92))
                                        : (isGlass ? Color.primary.opacity(0.14) : Color.white.opacity(0.17)),
                                    in: Capsule(style: .continuous)
                                )
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(Color.white.opacity(entry.fastedToday ? 0.0 : 0.20), lineWidth: 0.55)
                                )
                        }
                        .buttonStyle(.plain)
                        .invalidatableContent()
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .leading, spacing: 2.5) {
                    Text(entry.maghribTime)
                        .font(.system(size: 29, weight: .bold).monospacedDigit())
                        .tracking(-0.8)
                        .foregroundStyle(skyPrimary)

                    Text("\(AppLanguage.imsakWord(lang)) \(entry.imsakTime) · \(AppLanguage.maghribWord(lang))")
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)
                }
                .shadow(color: textShadowColor, radius: 4, x: 0, y: 1.5)

                ProgressView(value: max(0.05, fastingWindowProgress))
                    .tint(entry.fastedToday ? Color.white : skyGold)
                    .padding(.top, 2)

                if entry.qadhaRemaining > 0 && !entry.isRamadan {
                    Text(AppLanguage.m(lang, en: "Qadha: \(entry.qadhaRemaining) left", id: "Qadha: sisa \(entry.qadhaRemaining)", nl: "Qadha: \(entry.qadhaRemaining) over", fr: "Qadha : \(entry.qadhaRemaining)", de: "Qadha: \(entry.qadhaRemaining) offen", zh: "补斋剩余 \(entry.qadhaRemaining) 天", ja: "カダー残り\(entry.qadhaRemaining)日"))
                        .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)
                        .shadow(color: textShadowColor, radius: 3, x: 0, y: 1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                WidgetGiantCelestialStage(
                    date: entry.date,
                    snapshot: entry.snapshot,
                    hijriDay: entry.hijriDay,
                    solarDiscDiameter: 54,
                    lunarDiscDiameter: 76,
                    anchorXFraction: 0.77,
                    anchorYFraction: 0.23,
                    transitDriftSpan: 8.0
                )
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(for: .widget) {
                WidgetAstronomicalSkyBackdrop(date: entry.date, snapshot: entry.snapshot)
            }
        } else {
            VStack(alignment: .leading, spacing: 0) {
                // Upper Sky Header: Left worship & Imsak/Maghrib info, Right compact Fasting pill, Center-Right 100% Open Sky for Moon/Sun!
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(AppLanguage.m(lang, en: "Daily Worship", id: "Ibadah Harian", nl: "Aanbidding", fr: "Adoration", de: "Gebete", zh: "每日功修", ja: "日々の礼拝"))
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(skyPrimary)

                            Text("\(doneCount)/5")
                                .font(.system(size: 11, weight: .bold).monospacedDigit())
                                .foregroundStyle(skyGold)
                                .widgetAccentable()
                        }

                        HStack(spacing: 5) {
                            Text("\(AppLanguage.imsakWord(lang)) \(entry.imsakTime) · \(AppLanguage.maghribWord(lang)) \(entry.maghribTime)")
                                .lineLimit(1)
                            if entry.qadhaRemaining > 0 && !entry.isRamadan {
                                Text("· Qadha \(entry.qadhaRemaining)")
                                    .foregroundStyle(skyGold)
                                    .lineLimit(1)
                            }
                        }
                        .font(.system(size: 10, weight: .medium).monospacedDigit())
                        .foregroundStyle(skySecondary)
                    }
                    .shadow(color: textShadowColor, radius: 4, x: 0, y: 1.5)

                    Spacer(minLength: 8)

                    if canToggleFasting {
                        Button(intent: ToggleWidgetFastingIntent()) {
                            HStack(spacing: 4) {
                                Image(systemName: entry.fastedToday ? "checkmark" : "moon.stars")
                                    .font(.system(size: 9, weight: entry.fastedToday ? .black : .semibold))
                                Text(
                                    entry.isRamadan
                                        ? AppLanguage.m(lang, en: "Ramadan", id: "Ramadhan", nl: "Ramadan", fr: "Ramadan", de: "Ramadan", zh: "斋月", ja: "ラマダン")
                                        : AppLanguage.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食")
                                )
                                .font(.system(size: 10.5, weight: .semibold))
                            }
                            .foregroundStyle(
                                entry.fastedToday
                                    ? (isGlass ? Color.black : pearlInk)
                                    : skyPrimary
                            )
                            .padding(.horizontal, 10)
                            .frame(height: 24)
                            .background(
                                entry.fastedToday
                                    ? (isGlass ? Color.primary : Color.white.opacity(0.90))
                                    : (isGlass ? Color.primary.opacity(0.14) : Color.white.opacity(0.15)),
                                in: Capsule(style: .continuous)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(Color.white.opacity(entry.fastedToday ? 0.0 : 0.22), lineWidth: 0.55)
                            )
                        }
                        .buttonStyle(.plain)
                        .invalidatableContent()
                    }
                }

                // Generous unobstructed sky stage so the photorealistic 3D Moon / Sun shines completely clear above the bottom rail!
                Spacer(minLength: 24)

                // Low-Profile Translucent Bottom Docked 5-Prayer Log Capsules (Never occludes the Moon & Strictly Enforces Prayer Time!)
                HStack(spacing: 4.5) {
                    ForEach(obligatoryPrayers) { pKind in
                        worshipPrayerCapsule(
                            pKind: pKind,
                            lang: lang,
                            isGlass: isGlass,
                            skyPrimary: skyPrimary,
                            skySecondary: skySecondary,
                            skyGold: skyGold,
                            pearlInk: pearlInk
                        )
                    }
                }
                .padding(3)
                .background(
                    Capsule(style: .continuous)
                        .fill(isGlass ? Color.primary.opacity(0.08) : Color.black.opacity(0.20))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(isGlass ? 0.14 : 0.18), lineWidth: 0.6)
                )
            }
            .background {
                WidgetGiantCelestialStage(
                    date: entry.date,
                    snapshot: entry.snapshot,
                    hijriDay: entry.hijriDay,
                    solarDiscDiameter: 48,
                    lunarDiscDiameter: 62,
                    anchorXFraction: 0.64,
                    anchorYFraction: 0.31,
                    transitDriftSpan: 8.0
                )
            }
            .widgetURL(URL(string: "alquran://prayer"))
            .containerBackground(for: .widget) {
                WidgetAstronomicalSkyBackdrop(date: entry.date, snapshot: entry.snapshot)
            }
        }
    }

    @ViewBuilder
    private func worshipPrayerCapsule(
        pKind: PrayerKind,
        lang: AppLanguage,
        isGlass: Bool,
        skyPrimary: Color,
        skySecondary: Color,
        skyGold: Color,
        pearlInk: Color
    ) -> some View {
        let isDone = entry.completed.contains(pKind.rawValue)
        let isNext = (pKind == entry.snapshot.nextPrayer.kind)
        let hasEntered = WidgetStoreBridge.hasPrayerEntered(pKind, in: entry.snapshot, at: entry.date)
        let canToggle = isDone || hasEntered
        let fillTint: Color = {
            if isDone { return isGlass ? Color.primary.opacity(0.20) : Color.white.opacity(0.22) }
            if isNext { return isGlass ? Color.primary.opacity(0.14) : Color.white.opacity(0.13) }
            return .clear
        }()
        let borderTint: Color = {
            if isDone { return Color.white.opacity(isGlass ? 0.34 : 0.42) }
            if isNext { return skyGold.opacity(0.45) }
            return .clear
        }()
        let titleTint: Color = {
            if isDone { return skyPrimary }
            if isNext { return skyGold }
            return canToggle ? skySecondary : skySecondary.opacity(0.54)
        }()

        let capsuleLabel = HStack(spacing: 4) {
            if isDone {
                ZStack {
                    Circle()
                        .fill(isGlass ? Color.primary : Color.white.opacity(0.94))
                        .frame(width: 13.5, height: 13.5)
                    Image(systemName: "checkmark")
                        .font(.system(size: 7.5, weight: .black))
                        .foregroundStyle(isGlass ? Color.black : pearlInk)
                }
                .widgetAccentable()
            } else if hasEntered && !isNext {
                Circle()
                    .strokeBorder(skyPrimary.opacity(0.58), lineWidth: 1.0)
                    .frame(width: 8.5, height: 8.5)
                    .widgetAccentable()
            } else {
                Circle()
                    .fill(isNext ? skyGold : skyPrimary.opacity(0.24))
                    .frame(width: isNext ? 5.0 : 3.4, height: isNext ? 5.0 : 3.4)
                    .widgetAccentable()
            }

            Text(pKind.shortLabel(for: lang))
                .font(.system(size: 10.5, weight: (isDone || isNext) ? .semibold : .medium))
                .foregroundStyle(titleTint)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .frame(height: 29)
        .background(Capsule(style: .continuous).fill(fillTint))
        .overlay(Capsule(style: .continuous).strokeBorder(borderTint, lineWidth: 0.65))

        if canToggle {
            Button(intent: ToggleWidgetPrayerIntent(prayerID: pKind.rawValue)) {
                capsuleLabel
            }
            .buttonStyle(.plain)
            .invalidatableContent()
        } else {
            capsuleLabel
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
            AppLanguage.m(lang, en: "Check off daily prayers and track fasting with real Sun & Moon.", id: "Catat sholat lima waktu dan puasa dengan visual Matahari & Bulan asli.", nl: "Vink dagelijkse gebeden en vasten af met echte zon & maan.", fr: "Cochez vos prières et suivez le jeûne avec Soleil et Lune réels.", de: "Tägliche Gebete und Fasten mit echter Sonne & Mond.", zh: "真实日月天体下的每日五番礼拜与斋戒打卡。", ja: "リアルな太陽と月とともに礼拝と断食をワンタップ記録。")
        )
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 6. Giant Photorealistic Selenographic Hijri Calendar & Moon Phase Widget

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
        let startOfTomorrow = Calendar.current.startOfDay(for: now).addingTimeInterval(86401)
        let entries = [
            makeEntry(for: now),
            makeEntry(for: startOfTomorrow)
        ]
        completion(Timeline(entries: entries, policy: .after(min(startOfTomorrow, now.addingTimeInterval(3600)))))
    }

    private func makeEntry(for date: Date) -> HijriCalendarEntry {
        let lang = AlQuranWidgetData.currentLanguage()
        let info = AlQuranWidgetData.hijriInfo(for: date, lang: lang)
        let weekday = Calendar.current.component(.weekday, from: date)
        let hint: String? = {
            if info.month == 9 {
                return AppLanguage.m(lang, en: "Ramadan Mubarak", id: "Bulan Ramadhan", nl: "Ramadan Mubarak", fr: "Ramadan Moubarak", de: "Ramadan Mubarak", zh: "尊贵斋月", ja: "ラマダン・ムバーラク")
            }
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
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: HijriCalendarEntry

    var body: some View {
        let isGlass = (renderingMode != .fullColor)
        let primaryInk: Color = isGlass ? .primary : .white
        let secondaryInk: Color = isGlass ? .secondary : Color.white.opacity(0.78)
        let goldInk: Color = isGlass ? .primary : Color(red: 0.98, green: 0.89, blue: 0.66)
        let textShadowColor: Color = isGlass ? .clear : Color.black.opacity(0.45)

        switch family {
        case .accessoryInline:
            Label(entry.fullText, systemImage: "moon.stars")
                .widgetURL(URL(string: "alquran://agenda"))
                .containerBackground(.clear, for: .widget)

        case .systemMedium:
            let clampedDay = max(1, min(30, entry.day))
            let illumination = max(0.08, min(1.0, sin((Double(clampedDay) / 29.53) * Double.pi)))
            let isWaxing = clampedDay <= 15
            let illumPct = Int((illumination * 100.0).rounded())

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(AppLanguage.hijriYearLabel(entry.language, entry.year))
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(secondaryInk)

                    Spacer(minLength: 4)

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(entry.day)")
                            .font(.system(size: 38, weight: .bold).monospacedDigit())
                            .tracking(-1.1)
                            .foregroundStyle(primaryInk)

                        Text(entry.monthName)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(primaryInk.opacity(0.95))
                            .lineLimit(1)
                    }

                    if let hint = entry.sunnahHint {
                        Text("\(hint) · \(illumPct)%")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(goldInk)
                            .lineLimit(1)
                            .widgetAccentable()
                    } else {
                        Text(AppLanguage.m(entry.language, en: "Lunar Illumination \(illumPct)%", id: "Cahaya Bulan \(illumPct)%", nl: "Maanlicht \(illumPct)%", fr: "Éclairement \(illumPct)%", de: "Mondlicht \(illumPct)%", zh: "月面照度 \(illumPct)%", ja: "月面輝面比 \(illumPct)%"))
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(goldInk)
                            .lineLimit(1)
                    }
                }
                .shadow(color: textShadowColor, radius: 4, x: 0, y: 1.5)
                .frame(maxWidth: .infinity, alignment: .leading)

                Spacer(minLength: 108)
            }
            .background {
                GeometryReader { geo in
                    WidgetSelenographicMoonOrb(
                        illumination: illumination,
                        diameter: 112,
                        isWaxing: isWaxing,
                        glowIntensity: 1.22
                    )
                    .position(x: geo.size.width * 0.80, y: geo.size.height * 0.50)
                }
                .allowsHitTesting(false)
            }
            .widgetURL(URL(string: "alquran://agenda"))
            .containerBackground(for: .widget) { WidgetNocturnalLunarBackdrop() }

        default:
            let clampedDay = max(1, min(30, entry.day))
            let illumination = max(0.08, min(1.0, sin((Double(clampedDay) / 29.53) * Double.pi)))
            let isWaxing = clampedDay <= 15

            VStack(alignment: .leading, spacing: 2.5) {
                Text(AppLanguage.hijriYearLabel(entry.language, entry.year))
                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(secondaryInk)
                    .shadow(color: textShadowColor, radius: 3, x: 0, y: 1)

                Spacer(minLength: 8)

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(entry.day)")
                        .font(.system(size: 35, weight: .bold).monospacedDigit())
                        .tracking(-1.0)
                        .foregroundStyle(primaryInk)

                    Text(entry.monthName)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(primaryInk.opacity(0.95))
                        .lineLimit(1)

                    if let hint = entry.sunnahHint {
                        Text(hint)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(goldInk)
                            .lineLimit(1)
                            .widgetAccentable()
                    }
                }
                .shadow(color: textShadowColor, radius: 4, x: 0, y: 1.5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                GeometryReader { geo in
                    WidgetSelenographicMoonOrb(
                        illumination: illumination,
                        diameter: 82,
                        isWaxing: isWaxing,
                        glowIntensity: 1.22
                    )
                    .position(x: geo.size.width * 0.77, y: geo.size.height * 0.27)
                }
                .allowsHitTesting(false)
            }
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
            AppLanguage.m(lang, en: "Today's Hijri date with a giant photorealistic lunar sphere.", id: "Tanggal Hijriah hari ini lengkap dengan bulan asli berukuran besar.", nl: "De Hijri-datum van vandaag met grote fotorealistische maan.", fr: "Date hégirienne du jour avec grande lune photoréaliste.", de: "Heutiges Hijri-Datum mit großer fotorealistischer Mondkugel.", zh: "今日伊斯兰历日期与巨幅真实月面月相。", ja: "迫力あるリアルな月面と月齢で表示する今日のヒジュラ暦。")
        )
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline])
    }
}

// MARK: - 6B. Giant Photorealistic Selenographic Lunar Streak Widget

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
        let entry = loadEntry(for: now)
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadEntry(for date: Date) -> LunarStreakWidgetEntry {
        let snap = WidgetStoreBridge.snapshot()
        let obligatory: Set<String> = ["fajr", "dhuhr", "asr", "maghrib", "isha"]
        let prayers = AlQuranWidgetData.completedPrayersToday(for: date).intersection(obligatory).count
        return LunarStreakWidgetEntry(
            date: date,
            streakDays: max(0, snap.streakDays),
            todayPages: max(0, snap.readPagesTodayCount),
            dailyGoal: max(1, snap.dailyPageGoal),
            prayersDone: prayers,
            fastedToday: AlQuranWidgetData.fastedToday(for: date),
            language: AlQuranWidgetData.currentLanguage()
        )
    }
}

private struct LunarStreakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: LunarStreakWidgetEntry

    var body: some View {
        let lang = entry.language
        let isGlass = (renderingMode != .fullColor)
        let primaryInk: Color = isGlass ? .primary : .white
        let secondaryInk: Color = isGlass ? .secondary : Color.white.opacity(0.76)
        let goldInk: Color = isGlass ? .primary : Color(red: 0.98, green: 0.90, blue: 0.70)
        let textShadowColor: Color = isGlass ? .clear : Color.black.opacity(0.45)

        let illum = WidgetLunarPhaseMath.streakIllumination(for: entry.streakDays)
        let phaseTitle = WidgetLunarPhaseMath.streakPhaseTitle(streakDays: entry.streakDays, lang: lang)
        let cycleProgress: Double = {
            guard entry.streakDays > 0 else { return 0.06 }
            let cycleDay = ((entry.streakDays - 1) % 30) + 1
            return max(0.08, min(1.0, Double(cycleDay) / 30.0))
        }()
        let daysWord: String = {
            switch lang {
            case .indonesian, .malay: return "hari"
            case .english: return entry.streakDays == 1 ? "day" : "days"
            }
        }()

        if family == .systemMedium {
            HStack(spacing: 12) {
                Spacer(minLength: 118)

                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(AppLanguage.m(lang, en: "Streak", id: "Streak", nl: "Reeks", fr: "Série", de: "Serie", zh: "连续", ja: "連続"))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(secondaryInk)

                        Spacer()

                        Text(phaseTitle)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(goldInk)
                            .lineLimit(1)
                            .widgetAccentable()
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("\(entry.streakDays)")
                            .font(.system(size: 32, weight: .bold).monospacedDigit())
                            .tracking(-0.9)
                            .foregroundStyle(primaryInk)
                        Text(daysWord)
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(secondaryInk)

                        Spacer()
                    }

                    GeometryReader { barGeo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(isGlass ? Color.primary.opacity(0.16) : Color.white.opacity(0.15))
                            Capsule()
                                .fill(
                                    isGlass
                                        ? AnyShapeStyle(Color.primary)
                                        : AnyShapeStyle(
                                            LinearGradient(
                                                colors: [
                                                    Color(red: 0.76, green: 0.86, blue: 1.0),
                                                    Color(red: 1.0, green: 0.95, blue: 0.80)
                                                ],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                )
                                .frame(width: max(10, barGeo.size.width * cycleProgress))
                                .widgetAccentable()
                        }
                    }
                    .frame(height: 5)

                    HStack {
                        Text("\(entry.prayersDone)/5 " + AppLanguage.m(lang, en: "prayers", id: "sholat", nl: "gebeden", fr: "prières", de: "Gebete", zh: "礼拜", ja: "礼拝"))
                        Spacer()
                        Text("\(entry.todayPages)/\(entry.dailyGoal) " + AppLanguage.m(lang, en: "pages", id: "hal", nl: "p.", fr: "p.", de: "S.", zh: "页", ja: "頁"))
                    }
                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(secondaryInk)
                }
                .shadow(color: textShadowColor, radius: 4, x: 0, y: 1.5)
            }
            .background {
                GeometryReader { geo in
                    WidgetSelenographicMoonOrb(
                        illumination: illum,
                        diameter: 104,
                        isWaxing: true,
                        glowIntensity: 1.25
                    )
                    .position(x: 48, y: geo.size.height * 0.50)
                }
                .allowsHitTesting(false)
            }
            .widgetURL(URL(string: "alquran://agenda"))
            .containerBackground(for: .widget) { WidgetNocturnalLunarBackdrop() }
        } else {
            VStack(alignment: .leading, spacing: 3) {
                Text(AppLanguage.m(lang, en: "Streak", id: "Streak", nl: "Reeks", fr: "Série", de: "Serie", zh: "连续", ja: "連続"))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(secondaryInk)
                    .shadow(color: textShadowColor, radius: 3, x: 0, y: 1)

                Spacer(minLength: 8)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(entry.streakDays)")
                            .font(.system(size: 32, weight: .bold).monospacedDigit())
                            .tracking(-0.9)
                            .foregroundStyle(primaryInk)
                        Text(daysWord)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(secondaryInk)
                    }

                    Text(phaseTitle)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(goldInk)
                        .lineLimit(1)
                        .widgetAccentable()
                }
                .shadow(color: textShadowColor, radius: 4, x: 0, y: 1.5)

                GeometryReader { barGeo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(isGlass ? Color.primary.opacity(0.16) : Color.white.opacity(0.16))
                        Capsule()
                            .fill(
                                isGlass
                                    ? AnyShapeStyle(Color.primary)
                                    : AnyShapeStyle(
                                        LinearGradient(
                                            colors: [
                                                Color(red: 0.76, green: 0.86, blue: 1.0),
                                                Color(red: 1.0, green: 0.95, blue: 0.80)
                                            ],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                            .frame(width: max(8, barGeo.size.width * cycleProgress))
                            .widgetAccentable()
                    }
                }
                .frame(height: 4.5)
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                GeometryReader { geo in
                    WidgetSelenographicMoonOrb(
                        illumination: illum,
                        diameter: 82,
                        isWaxing: true,
                        glowIntensity: 1.25
                    )
                    .position(x: geo.size.width * 0.77, y: geo.size.height * 0.27)
                }
                .allowsHitTesting(false)
            }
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
            AppLanguage.m(lang, en: "Watch a giant realistic moon wax fuller as your daily streak grows.", id: "Fase bulan asli berukuran besar yang tumbuh penuh seiring konsistensi harianmu.", nl: "Zie een grote realistische maan groeien met je dagelijkse reeks.", fr: "Une grande lune réaliste qui croît au fil de votre régularité quotidienne.", de: "Ein großer realistischer Mond, der mit Ihrer täglichen Serie wächst.", zh: "巨幅真实发光月相随你的每日坚持渐盈圆满。", ja: "日々の継続に合わせて満ちていく迫力ある月面ウィジェット。")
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
        let entry = loadEntry(for: now)
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadEntry(for date: Date) -> AdhkarWidgetEntry {
        let snap = WidgetStoreBridge.snapshot()
        let today = QuranWidgetSharedBridge.todayKey(for: date)
        let isToday = (snap.adhkarDate == today)
        let idx = isToday ? (max(0, snap.adhkarIdx) % Self.items.count) : 0
        let count = isToday ? max(0, snap.adhkarCount) : 0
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
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: AdhkarWidgetEntry

    var body: some View {
        let isDark = WidgetSurfacePalette.resolveIsDark(systemScheme: colorScheme)
        let isGlass = (renderingMode != .fullColor)
        let p = WidgetSurfacePalette(isDark: isDark)
        let primaryInk: Color = isGlass ? .primary : p.primaryInk
        let secondaryInk: Color = isGlass ? .secondary : p.secondaryInk
        let accentInk: Color = isGlass ? .primary : p.accent
        let pillFill: Color = isGlass ? Color.primary.opacity(0.14) : p.subtlePillFill
        let lang = entry.language
        let list = AdhkarWidgetProvider.items
        let item = list[entry.itemIndex % list.count]

        if family == .systemMedium {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.title(lang))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(secondaryInk)
                    Spacer()
                    Text("\(entry.itemIndex + 1)/\(list.count)")
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(secondaryInk)
                }

                Spacer(minLength: 0)

                Text(item.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 21.5))
                    .foregroundStyle(primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(item.meaning(lang))
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(secondaryInk)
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
                    .foregroundStyle(accentInk)
                    .padding(.horizontal, 12)
                    .frame(height: 27)
                    .background(pillFill, in: Capsule())
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
            .widgetURL(URL(string: "alquran://adhkar"))
            .containerBackground(for: .widget) { WidgetTactilePaperBackdrop(isDark: isDark, isMineralCeramic: true) }
        } else {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(AppLanguage.m(lang, en: "Adhkar", id: "Dzikir", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "赞念", ja: "ズィクル"))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(secondaryInk)
                    Spacer()
                    Text("\(entry.itemIndex + 1)/\(list.count)")
                        .font(.system(size: 10, weight: .medium).monospacedDigit())
                        .foregroundStyle(secondaryInk)
                }

                Spacer(minLength: 0)

                Text(item.arabic)
                    .font(.custom("AmiriQuran-Regular", size: 17.5))
                    .foregroundStyle(primaryInk)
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
                    .foregroundStyle(accentInk)
                    .padding(.horizontal, 10)
                    .frame(height: 25)
                    .background(pillFill, in: Capsule())
                }
                .buttonStyle(.plain)
                .invalidatableContent()
            }
            .widgetURL(URL(string: "alquran://adhkar"))
            .containerBackground(for: .widget) { WidgetTactilePaperBackdrop(isDark: isDark, isMineralCeramic: true) }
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

            // Quiet, borderless 5-prayer interactive check-in strip (strictly gated by current prayer time)
            if !state.obligatorySlots.isEmpty {
                let nowLive = Date()
                let liveSnap = QuranPrayerCalculator.snapshot(now: nowLive, presetID: WidgetStoreBridge.snapshot().prayerCityPresetID)
                HStack(spacing: 6) {
                    ForEach(state.obligatorySlots) { slot in
                        let hasEntered = PrayerKind(rawValue: slot.id).map { WidgetStoreBridge.hasPrayerEntered($0, in: liveSnap, at: nowLive) } ?? false
                        let canToggle = slot.isCompleted || hasEntered
                        let slotBody = HStack(spacing: 4) {
                            Circle()
                                .fill(
                                    slot.isCompleted
                                        ? emerald
                                        : (slot.isNext ? accent : secondaryInk.opacity(canToggle ? 0.44 : 0.22))
                                )
                                .frame(width: 5.5, height: 5.5)

                            Text(slot.shortLabel)
                                .font(.system(size: 10.5, weight: slot.isNext ? .semibold : .regular))
                                .foregroundStyle(slot.isNext ? primaryInk : (canToggle ? secondaryInk : secondaryInk.opacity(0.55)))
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

                        if canToggle {
                            Button(intent: ToggleWidgetPrayerIntent(prayerID: slot.id)) {
                                slotBody
                            }
                            .buttonStyle(.plain)
                            .invalidatableContent()
                        } else {
                            slotBody
                        }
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

#if compiler(>=6.0)
@available(iOSApplicationExtension 18.0, *)
private struct AdaptivePrayerLiveActivityContainer: View {
    @Environment(\.activityFamily) private var activityFamily
    let state: QuranPrayerActivityAttributes.ContentState
    let cityName: String

    var body: some View {
        if activityFamily == .small {
            let window = min(state.windowStart, state.targetTime)...max(state.windowStart.addingTimeInterval(1), state.targetTime)
            let p = WidgetSurfacePalette(isDark: true, themeRaw: state.themeRaw)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Image(systemName: state.prayerSystemIcon)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(p.islandAccent)
                    Text(state.prayerName)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(state.formattedTargetTime)
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(p.islandAccent)
                }

                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 17, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)

                ProgressView(timerInterval: window, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .tint(p.islandAccent)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .activityBackgroundTint(Color.black)
        } else {
            LockScreenPrayerLiveActivityBanner(state: state, cityName: cityName)
        }
    }
}
#endif

struct QuranPrayerLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        #if compiler(>=6.0)
        if #available(iOSApplicationExtension 18.0, *) {
            return makeWatchCompatibleConfiguration()
        } else {
            return makeStandardConfiguration()
        }
        #else
        return makeStandardConfiguration()
        #endif
    }

    #if compiler(>=6.0)
    @available(iOSApplicationExtension 18.0, *)
    private func makeWatchCompatibleConfiguration() -> some WidgetConfiguration {
        ActivityConfiguration(for: QuranPrayerActivityAttributes.self) { context in
            AdaptivePrayerLiveActivityContainer(state: context.state, cityName: context.attributes.cityName)
        } dynamicIsland: { context in
            makePrayerDynamicIsland(context: context)
        }
        .supplementalActivityFamilies([.small])
    }
    #endif

    private func makeStandardConfiguration() -> some WidgetConfiguration {
        ActivityConfiguration(for: QuranPrayerActivityAttributes.self) { context in
            LockScreenPrayerLiveActivityBanner(state: context.state, cityName: context.attributes.cityName)
        } dynamicIsland: { context in
            makePrayerDynamicIsland(context: context)
        }
    }

    private func makePrayerDynamicIsland(context: ActivityViewContext<QuranPrayerActivityAttributes>) -> DynamicIsland {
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
                            let nowIsland = Date()
                            let islandSnap = QuranPrayerCalculator.snapshot(now: nowIsland, presetID: WidgetStoreBridge.snapshot().prayerCityPresetID)
                            HStack(spacing: 5) {
                                ForEach(state.obligatorySlots) { slot in
                                    let hasEntered = PrayerKind(rawValue: slot.id).map { WidgetStoreBridge.hasPrayerEntered($0, in: islandSnap, at: nowIsland) } ?? false
                                    let canToggle = slot.isCompleted || hasEntered
                                    let islandSlotBody = HStack(spacing: 3.5) {
                                        Circle()
                                            .fill(slot.isCompleted ? emerald : (slot.isNext ? accent : .white.opacity(canToggle ? 0.36 : 0.18)))
                                            .frame(width: 5, height: 5)
                                        Text(slot.shortLabel)
                                            .font(.system(size: 10, weight: slot.isNext ? .semibold : .regular))
                                            .foregroundStyle(.white.opacity(slot.isNext ? 1.0 : (canToggle ? 0.72 : 0.42)))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.75)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 22)
                                    .background(
                                        slot.isNext ? Color.white.opacity(0.12) : Color.clear,
                                        in: Capsule(style: .continuous)
                                    )

                                    if canToggle {
                                        Button(intent: ToggleWidgetPrayerIntent(prayerID: slot.id)) {
                                            islandSlotBody
                                        }
                                        .buttonStyle(.plain)
                                    } else {
                                        islandSlotBody
                                    }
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

// MARK: - 9. Per-Pixel Nature & Celestial Atmospheric Home Screen Widget Suite (Alpine Mirror Lake, Desert Dunes, Turquoise Sea & Galactic Valley!)

private struct NatureVerseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: DailyVerseEntry

    var body: some View {
        let isGlass = (renderingMode != .fullColor)
        let skyPrimary: Color = isGlass ? .primary : .white
        let skySecondary: Color = isGlass ? .secondary : Color.white.opacity(0.86)
        let skyGold: Color = isGlass ? .primary : Color(red: 1.00, green: 0.90, blue: 0.68)
        let textShadow: Color = isGlass ? .clear : Color.black.opacity(0.46)
        let lang = entry.language
        let isLarge = (family == .systemLarge)
        let isSmall = (family == .systemSmall)
        let snap = QuranPrayerCalculator.snapshot(now: entry.date, presetID: WidgetStoreBridge.snapshot().prayerCityPresetID)
        let hijriDay = AlQuranWidgetData.hijriInfo(for: entry.date, lang: lang).day
        let link = URL(string: "alquran://ayah/\(entry.verse.surahNumber)/\(entry.verse.ayahNumber)")

        VStack(alignment: .leading, spacing: isLarge ? 10 : 4) {
            // Unobtrusive top-left badge + micro refresh icon keeps the entire upper-right Sun/Moon sky 100% open!
            HStack(alignment: .center, spacing: 6) {
                Text(isSmall ? "\(entry.verse.surahNumber):\(entry.verse.ayahNumber)" : entry.verse.reference)
                    .font(.system(size: isLarge ? 11.5 : 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(skyGold)
                    .lineLimit(1)
                    .shadow(color: textShadow, radius: 3, x: 0, y: 1)
                    .widgetAccentable()

                Button(intent: CycleWidgetDailyVerseIntent()) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(skySecondary)
                        .frame(width: 20, height: 20)
                        .background(
                            isGlass ? Color.primary.opacity(0.12) : Color.white.opacity(0.16),
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)

                Spacer(minLength: 4)
            }
            .padding(.trailing, isSmall ? 54 : 86)

            Spacer(minLength: 4)

            VStack(alignment: .leading, spacing: isLarge ? 10 : 4.5) {
                Text(entry.verse.arabic)
                    .font(.custom("AmiriQuran-Regular", size: isLarge ? 24 : (isSmall ? 15.5 : 18)))
                    .foregroundStyle(skyPrimary)
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(isLarge ? 6 : 2.2)
                    .lineLimit(isLarge ? 5 : 2)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(entry.verse.translation(for: lang))
                    .font(.system(size: isLarge ? 13.5 : (isSmall ? 10.8 : 11.5), weight: .medium))
                    .foregroundStyle(skySecondary)
                    .lineSpacing(isLarge ? 3.5 : 1.6)
                    .lineLimit(isLarge ? 4 : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .shadow(color: textShadow, radius: 4, x: 0, y: 1.5)
        }
        .background {
            WidgetGiantCelestialStage(
                date: entry.date,
                snapshot: snap,
                hijriDay: hijriDay,
                solarDiscDiameter: isLarge ? 58 : (isSmall ? 44 : 50),
                lunarDiscDiameter: isLarge ? 78 : (isSmall ? 60 : 68),
                anchorXFraction: isSmall ? 0.79 : 0.84,
                anchorYFraction: isLarge ? 0.16 : 0.22,
                transitDriftSpan: 8.0
            )
        }
        .widgetURL(link)
        .containerBackground(for: .widget) {
            WidgetAstronomicalSkyBackdrop(
                date: entry.date,
                snapshot: snap,
                biome: .alpineMirrorLake
            )
        }
    }
}

struct AlQuranNatureVerseWidget: Widget {
    let kind: String = "AlQuranNatureVerseWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: DailyVerseProvider()) { entry in
            NatureVerseWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Verse · Nature Horizon", id: "Ayat · Ufuk Alam", nl: "Vers · Natuurhorizon", fr: "Verset · Horizon naturel", de: "Vers · Naturhorizont", zh: "经文 · 山水天际", ja: "聖句 · 自然と空")
        )
        .description(
            AppLanguage.m(lang, en: "Daily Qur'an verse over an alpine mirror-lake with live sun, moon, and stars.", id: "Ayat Al-Qur'an di atas danau pegunungan detail dengan matahari, bulan, dan bintang.", nl: "Dagelijks Koranvers boven een bergmeer met zon, maan en sterren.", fr: "Verset du Coran sur un lac alpin avec soleil, lune et étoiles.", de: "Koranvers über einem Bergsee mit Sonne, Mond und Sternen.", zh: "高山镜湖与真实日月星空上的每日古兰经文。", ja: "鏡のような山岳湖と太陽・月・星空に浮かぶ聖句。")
        )
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private struct DesertReadingWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: ReadingProgressEntry

    var body: some View {
        let isGlass = (renderingMode != .fullColor)
        let skyPrimary: Color = isGlass ? .primary : .white
        let skySecondary: Color = isGlass ? .secondary : Color.white.opacity(0.84)
        let duneGold: Color = isGlass ? .primary : Color(red: 1.00, green: 0.89, blue: 0.64)
        let textShadow: Color = isGlass ? .clear : Color.black.opacity(0.45)
        let lang = entry.language
        let isSmall = (family == .systemSmall)
        let snap = QuranPrayerCalculator.snapshot(now: entry.date, presetID: WidgetStoreBridge.snapshot().prayerCityPresetID)
        let hijriDay = AlQuranWidgetData.hijriInfo(for: entry.date, lang: lang).day
        let verseWord = AppLanguage.m(lang, en: "Verse", id: "Ayat", nl: "Vers", fr: "Verset", de: "Vers", zh: "第", ja: "第")
        let verseText = "\(verseWord) \(entry.ayahNumber)"
        let pageText = AppLanguage.pageLabel(lang, entry.pageNumber)
        let pct = Int((min(1.0, Double(entry.allTimePages) / 604.0) * 100.0).rounded())
        let dailyFrac = min(1.0, Double(entry.todayPages) / Double(max(1, entry.dailyGoal)))
        let exactLink = URL(string: "alquran://ayah/\(entry.surahNumber)/\(entry.ayahNumber)")

        VStack(alignment: .leading, spacing: 4) {
            Text(AppLanguage.m(lang, en: "Last Read", id: "Terakhir Baca", nl: "Verder lezen", fr: "Lecture", de: "Weiterlesen", zh: "上次阅读", ja: "前回の続き"))
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(duneGold)
                .padding(.trailing, isSmall ? 54 : 96)
                .shadow(color: textShadow, radius: 3, x: 0, y: 1)

            if !isSmall {
                Text(entry.surahName)
                    .font(.system(size: 20, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(skyPrimary)
                    .lineLimit(1)
                    .padding(.trailing, 92)
                    .shadow(color: textShadow, radius: 4, x: 0, y: 1.5)
            }

            Spacer(minLength: 4)

            if isSmall {
                Text(entry.surahName)
                    .font(.system(size: 17, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(skyPrimary)
                    .lineLimit(1)
                    .shadow(color: textShadow, radius: 4, x: 0, y: 1.5)
            }

            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(verseText) · \(pageText)")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)

                    Text("\(entry.todayPages)/\(entry.dailyGoal) · \(pct)%")
                        .font(.system(size: 10, weight: .medium).monospacedDigit())
                        .foregroundStyle(skySecondary.opacity(0.92))
                }
                .shadow(color: textShadow, radius: 3, x: 0, y: 1)

                Spacer(minLength: 4)

                if !isSmall {
                    Text(entry.surahArabic)
                        .font(.custom("AmiriQuran-Regular", size: 19))
                        .foregroundStyle(skyPrimary.opacity(0.94))
                        .shadow(color: textShadow, radius: 3, x: 0, y: 1)
                }

                // Compact unobtrusive +1 pill tucked cleanly in bottom-right dune foreground away from Sun/Moon!
                Button(intent: LogWidgetPageReadIntent()) {
                    Text(isSmall ? "+1" : AppLanguage.m(lang, en: "+1 Page", id: "+1 Hal", nl: "+1 Pag.", fr: "+1 Page", de: "+1 Seite", zh: "+1 页", ja: "+1 頁"))
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(skyPrimary)
                        .padding(.horizontal, isSmall ? 8 : 10.5)
                        .frame(height: 22)
                        .background(
                            isGlass ? Color.primary.opacity(0.16) : Color.white.opacity(0.19),
                            in: Capsule(style: .continuous)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(Color.white.opacity(isGlass ? 0.14 : 0.24), lineWidth: 0.55)
                        )
                }
                .buttonStyle(.plain)
            }

            ProgressView(value: max(0.05, dailyFrac))
                .tint(duneGold)
                .padding(.top, 1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            WidgetGiantCelestialStage(
                date: entry.date,
                snapshot: snap,
                hijriDay: hijriDay,
                solarDiscDiameter: isSmall ? 46 : 52,
                lunarDiscDiameter: isSmall ? 64 : 72,
                anchorXFraction: isSmall ? 0.78 : 0.83,
                anchorYFraction: 0.23,
                transitDriftSpan: 8.0
            )
        }
        .widgetURL(exactLink)
        .containerBackground(for: .widget) {
            WidgetAstronomicalSkyBackdrop(
                date: entry.date,
                snapshot: snap,
                biome: .desertBarchanDunes
            )
        }
    }
}

struct AlQuranDesertReadingWidget: Widget {
    let kind: String = "AlQuranDesertReadingWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: ReadingProgressProvider()) { entry in
            DesertReadingWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Reading · Desert Sky", id: "Bacaan · Langit Gurun", nl: "Lezen · Woestijnhemel", fr: "Lecture · Ciel du désert", de: "Lesen · Wüstenhimmel", zh: "阅读 · 大漠天际", ja: "読書 · 砂漠の空")
        )
        .description(
            AppLanguage.m(lang, en: "Resume your last surah over wind-rippled desert dunes under sun, moon, and stars.", id: "Lanjutkan bacaan terakhir di atas bukit pasir gurun detail dengan matahari, bulan, dan bintang.", nl: "Verder lezen boven woestijnduinen met zon, maan en sterren.", fr: "Reprenez votre lecture sur des dunes du désert sous le soleil et la lune.", de: "Weiterlesen über feinen Wüstendünen unter Sonne, Mond und Sternen.", zh: "风纹大漠沙丘与真实日月星空下的诵读进度。", ja: "風紋の砂丘と太陽・月・星空で前回の続きから再開。")
        )
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct OceanTasbihWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: TasbihWidgetEntry

    private var phrase: (arabic: String, latin: String) {
        let list = TasbihWidgetView.wheelPhrases
        return list[abs(entry.phraseOverrideIndex) % list.count]
    }

    var body: some View {
        let isGlass = (renderingMode != .fullColor)
        let skyPrimary: Color = isGlass ? .primary : .white
        let skySecondary: Color = isGlass ? .secondary : Color.white.opacity(0.84)
        let seaGold: Color = isGlass ? .primary : Color(red: 0.98, green: 0.91, blue: 0.70)
        let textShadow: Color = isGlass ? .clear : Color.black.opacity(0.45)
        let isSmall = (family == .systemSmall)
        let inCycle = entry.count % max(1, entry.cycle)
        let frac = (entry.count > 0 && inCycle == 0) ? 1.0 : Double(inCycle) / Double(max(1, entry.cycle))
        let snap = QuranPrayerCalculator.snapshot(now: entry.date, presetID: WidgetStoreBridge.snapshot().prayerCityPresetID)
        let hijriDay = AlQuranWidgetData.hijriInfo(for: entry.date, lang: entry.language).day

        VStack(alignment: .leading, spacing: 4) {
            // Quiet top-left phrase toggle + micro reset circle keeps the right ocean sky completely unobstructed!
            HStack(spacing: 5) {
                Button(intent: CycleWidgetTasbihPhraseIntent()) {
                    HStack(spacing: 3) {
                        Text(phrase.latin)
                            .font(.system(size: 10.5, weight: .semibold))
                            .lineLimit(1)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 8, weight: .bold))
                    }
                    .foregroundStyle(seaGold)
                    .shadow(color: textShadow, radius: 3, x: 0, y: 1)
                }
                .buttonStyle(.plain)

                if entry.count > 0 {
                    Button(intent: ResetWidgetTasbihIntent()) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(skySecondary)
                            .frame(width: 19, height: 19)
                            .background(
                                isGlass ? Color.primary.opacity(0.12) : Color.white.opacity(0.15),
                                in: Circle()
                            )
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 2)
            }
            .padding(.trailing, isSmall ? 52 : 94)

            Spacer(minLength: 4)

            // Seamless borderless ocean-tap counter area (zero heavy opaque box covering the ocean waves!)
            Button(intent: IncrementWidgetTasbihIntent()) {
                VStack(alignment: .leading, spacing: 3) {
                    if !isSmall {
                        Text(phrase.arabic)
                            .font(.custom("AmiriQuran-Regular", size: 19.5))
                            .foregroundStyle(skyPrimary.opacity(0.96))
                            .lineLimit(1)
                    }

                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text("\(inCycle)")
                            .font(.system(size: isSmall ? 30 : 32, weight: .bold).monospacedDigit())
                            .tracking(-0.9)
                            .foregroundStyle(skyPrimary)
                            .contentTransition(.numericText())

                        Text("/ \(entry.cycle)")
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(seaGold)

                        Spacer(minLength: 4)

                        Text(
                            isSmall
                                ? "+1"
                                : AppLanguage.m(entry.language, en: "Tap +1 · Total \(entry.count)", id: "Ketuk +1 · Total \(entry.count)", nl: "Tik +1 · \(entry.count)", fr: "+1 · Total \(entry.count)", de: "+1 · Gesamt \(entry.count)", zh: "轻点 +1 · 共 \(entry.count)", ja: "+1 · 計 \(entry.count)")
                        )
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .foregroundStyle(skyPrimary.opacity(0.92))
                        .padding(.horizontal, 8.5)
                        .frame(height: 21)
                        .background(
                            isGlass ? Color.primary.opacity(0.14) : Color.white.opacity(0.17),
                            in: Capsule(style: .continuous)
                        )
                    }

                    ProgressView(value: max(0.04, frac))
                        .tint(seaGold)
                }
                .shadow(color: textShadow, radius: 4, x: 0, y: 1.5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .invalidatableContent()
        }
        .background {
            WidgetGiantCelestialStage(
                date: entry.date,
                snapshot: snap,
                hijriDay: hijriDay,
                solarDiscDiameter: isSmall ? 44 : 50,
                lunarDiscDiameter: isSmall ? 62 : 70,
                anchorXFraction: isSmall ? 0.78 : 0.83,
                anchorYFraction: 0.22,
                transitDriftSpan: 8.0
            )
        }
        .widgetURL(URL(string: "alquran://adhkar"))
        .containerBackground(for: .widget) {
            WidgetAstronomicalSkyBackdrop(
                date: entry.date,
                snapshot: snap,
                biome: .turquoisePelagicSea,
                terrainOpacity: 0.94
            )
        }
    }
}

struct AlQuranOceanTasbihWidget: Widget {
    let kind: String = "AlQuranOceanTasbihWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: TasbihProvider()) { entry in
            OceanTasbihWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Tasbih · Ocean Horizon", id: "Tasbih · Ufuk Samudra", nl: "Tasbih · Oceaanhorizon", fr: "Tasbih · Horizon marin", de: "Tasbih · Ozeanhorizont", zh: "念珠 · 沧海天际", ja: "タスビーフ · 海と空")
        )
        .description(
            AppLanguage.m(lang, en: "Count dhikr peacefully over shimmering ocean swells under live sun and moon.", id: "Hitung dzikir dengan tenang di atas kilau gelombang samudra bersama matahari dan bulan.", nl: "Tel dhikr boven glinsterende oceaangolven.", fr: "Comptez votre dhikr face à l’océan scintillant.", de: "Dhikr zählen über schimmernden Meereswellen.", zh: "在波光粼粼的海面与日月星空下静心计数赞词。", ja: "きらめく海原と太陽・月の下で静かにズィクルを数えます。")
        )
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct StarlitAdhkarWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: AdhkarWidgetEntry

    var body: some View {
        let isGlass = (renderingMode != .fullColor)
        let skyPrimary: Color = isGlass ? .primary : .white
        let skySecondary: Color = isGlass ? .secondary : Color.white.opacity(0.82)
        let starGold: Color = isGlass ? .primary : Color(red: 1.00, green: 0.91, blue: 0.70)
        let textShadow: Color = isGlass ? .clear : Color.black.opacity(0.48)
        let lang = entry.language
        let isSmall = (family == .systemSmall)
        let list = AdhkarWidgetProvider.items
        let item = list[entry.itemIndex % list.count]
        let hijriDay = AlQuranWidgetData.hijriInfo(for: entry.date, lang: lang).day
        let phaseAngle = (Double(max(1, min(30, hijriDay))) / 29.53) * .pi
        let moonIllum = max(0.14, min(1.0, sin(phaseAngle)))

        VStack(alignment: .leading, spacing: 5) {
            Text(isSmall ? AppLanguage.m(lang, en: "Adhkar", id: "Dzikir", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "赞念", ja: "ズィクル") : item.title(lang))
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(starGold)
                .lineLimit(1)
                .padding(.trailing, isSmall ? 56 : 92)
                .shadow(color: textShadow, radius: 3, x: 0, y: 1)

            Spacer(minLength: 2)

            Text(item.arabic)
                .font(.custom("AmiriQuran-Regular", size: isSmall ? 17 : 20.5))
                .foregroundStyle(skyPrimary)
                .multilineTextAlignment(.trailing)
                .lineLimit(isSmall ? 2 : 1)
                .minimumScaleFactor(0.76)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, isSmall ? 0 : 72)
                .shadow(color: textShadow, radius: 4, x: 0, y: 1.5)

            if !isSmall {
                Text(item.meaning(lang))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(skySecondary)
                    .lineLimit(1)
                    .shadow(color: textShadow, radius: 3, x: 0, y: 1)
            }

            // Quiet low-profile translucent glass counter capsule at bottom
            Button(intent: CountWidgetAdhkarIntent()) {
                HStack(spacing: 6) {
                    Text(AppLanguage.m(lang, en: "Recite", id: "Baca", nl: "Lees", fr: "Réciter", de: "Lesen", zh: "诵念", ja: "唱える"))
                        .font(.system(size: 10.5, weight: .semibold))
                    Spacer()
                    Text("\(entry.count)/\(item.target) · #\(entry.itemIndex + 1)")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .contentTransition(.numericText())
                }
                .foregroundStyle(skyPrimary)
                .padding(.horizontal, 10)
                .frame(height: 23)
                .background(
                    isGlass ? Color.primary.opacity(0.14) : Color.white.opacity(0.16),
                    in: Capsule(style: .continuous)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(isGlass ? 0.14 : 0.22), lineWidth: 0.55)
                )
            }
            .buttonStyle(.plain)
            .invalidatableContent()
        }
        .background {
            GeometryReader { geo in
                WidgetSelenographicMoonOrb(
                    illumination: moonIllum,
                    diameter: isSmall ? 64 : 74,
                    isWaxing: hijriDay <= 15,
                    glowIntensity: 1.2
                )
                .position(x: geo.size.width * (isSmall ? 0.79 : 0.85), y: geo.size.height * 0.24)
            }
            .allowsHitTesting(false)
        }
        .widgetURL(URL(string: "alquran://adhkar"))
        .containerBackground(for: .widget) {
            WidgetNocturnalLunarBackdrop(biome: .galacticObservatoryMassif)
        }
    }
}

struct AlQuranStarlitAdhkarWidget: Widget {
    let kind: String = "AlQuranStarlitAdhkarWidget"

    var body: some WidgetConfiguration {
        let lang = AlQuranWidgetData.currentLanguage()
        return StaticConfiguration(kind: kind, provider: AdhkarWidgetProvider()) { entry in
            StarlitAdhkarWidgetView(entry: entry)
        }
        .configurationDisplayName(
            AppLanguage.m(lang, en: "Adhkar · Starlit Valley", id: "Dzikir · Lembah Bintang", nl: "Adhkar · Sterrenvallei", fr: "Adhkar · Vallée étoilée", de: "Adhkar · Sternental", zh: "赞念 · 银河山谷", ja: "ズィクル · 星空の谷")
        )
        .description(
            AppLanguage.m(lang, en: "Daily remembrance beneath a Milky Way starfield, lunar glow, and mountain ridge.", id: "Dzikir harian di bawah taburan bintang Bima Sakti, cahaya bulan, dan punggung gunung.", nl: "Dagelijkse adhkar onder de Melkweg en maan.", fr: "Adhkar quotidien sous la Voie lactée et la lune.", de: "Tägliches Gedenken unter Milchstraße und Mond.", zh: "璀璨银河、真实月相与高山天际下的每日赞念。", ja: "天の川と月明かりの山稜に抱かれる日々のズィクル。")
        )
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Widget Bundle Entry Point (12 Per-Pixel Atmospheric & Nature Widgets + 2 Minimalist Variations + 2 Live Activities!)

private struct AlQuranNatureWidgetBundle: WidgetBundle {
    var body: some Widget {
        AlQuranNatureVerseWidget()
        AlQuranDesertReadingWidget()
        AlQuranOceanTasbihWidget()
        AlQuranStarlitAdhkarWidget()
    }
}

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
        AlQuranNatureWidgetBundle().body
        AlQuranCompanionWidgetBundle().body
        #if compiler(>=6.0)
        AlQuranControlCenterBundle().body
        #endif
    }
}

#if compiler(>=6.0)
@available(iOSApplicationExtension 18.0, *)
private struct AlQuranControlCenterBundle: WidgetBundle {
    var body: some Widget {
        AlQuranContinueReadingControl()
        AlQuranPlayMurattalControl()
        AlQuranQuickTasbihControl()
        AlQuranLogPrayerControl()
        AlQuranQiblaControl()
        AlQuranHifzControl()
    }
}
#endif
