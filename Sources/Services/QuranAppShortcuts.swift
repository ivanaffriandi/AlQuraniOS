import Foundation
import AppIntents

// MARK: - Superpowered Siri & Apple Shortcuts Integration (AppIntents + AppShortcutsProvider)

enum QuranPendingShortcutCommand: Equatable, Sendable {
    case continueLastRead
    case openSurah(number: Int, ayah: Int?)
    case openJuz(number: Int)
    case smartSearch(query: String)
    case playRecitation(surahNumber: Int?, ayahNumber: Int?)
    case toggleHifzMode
    case openJournalNewNote
    case openFeature(String)
}

extension Notification.Name {
    static let quranShortcutCommandTriggered = Notification.Name("QuranShortcutCommandTriggered")
}

@MainActor
final class QuranShortcutBridge {
    static let shared = QuranShortcutBridge()
    var pendingCommand: QuranPendingShortcutCommand?

    func dispatch(_ command: QuranPendingShortcutCommand) {
        pendingCommand = command
        NotificationCenter.default.post(name: .quranShortcutCommandTriggered, object: nil)
    }
}

// MARK: - 114 Surah AppEntity for Siri Voice & Shortcuts Picker

struct QuranSurahShortcutEntity: AppEntity, Identifiable, Sendable {
    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Surah")
    }

    static var defaultQuery = QuranSurahEntityQuery()

    let id: String
    let surahNumber: Int
    let name: String
    let arabicName: String

    init(number: Int, name: String, arabicName: String) {
        self.id = "\(number)"
        self.surahNumber = number
        self.name = name
        self.arabicName = arabicName
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(surahNumber). \(name)",
            subtitle: "\(arabicName)"
        )
    }

    static let allSurahs: [QuranSurahShortcutEntity] = [
        .init(number: 1, name: "Al-Fatihah", arabicName: "الفاتحة"),
        .init(number: 2, name: "Al-Baqarah", arabicName: "البقرة"),
        .init(number: 3, name: "Ali 'Imran", arabicName: "آل عمران"),
        .init(number: 4, name: "An-Nisa'", arabicName: "النساء"),
        .init(number: 5, name: "Al-Ma'idah", arabicName: "المائدة"),
        .init(number: 6, name: "Al-An'am", arabicName: "الأنعام"),
        .init(number: 7, name: "Al-A'raf", arabicName: "الأعراف"),
        .init(number: 8, name: "Al-Anfal", arabicName: "الأنفال"),
        .init(number: 9, name: "At-Tawbah", arabicName: "التوبة"),
        .init(number: 10, name: "Yunus", arabicName: "يونس"),
        .init(number: 11, name: "Hud", arabicName: "هود"),
        .init(number: 12, name: "Yusuf", arabicName: "يوسف"),
        .init(number: 13, name: "Ar-Ra'd", arabicName: "الرعد"),
        .init(number: 14, name: "Ibrahim", arabicName: "إبراهيم"),
        .init(number: 15, name: "Al-Hijr", arabicName: "الحجر"),
        .init(number: 16, name: "An-Nahl", arabicName: "النحل"),
        .init(number: 17, name: "Al-Isra'", arabicName: "الإسراء"),
        .init(number: 18, name: "Al-Kahf", arabicName: "الكهف"),
        .init(number: 19, name: "Maryam", arabicName: "مريم"),
        .init(number: 20, name: "Ta-Ha", arabicName: "طه"),
        .init(number: 21, name: "Al-Anbiya'", arabicName: "الأنبياء"),
        .init(number: 22, name: "Al-Hajj", arabicName: "الحج"),
        .init(number: 23, name: "Al-Mu'minun", arabicName: "المؤمنون"),
        .init(number: 24, name: "An-Nur", arabicName: "النور"),
        .init(number: 25, name: "Al-Furqan", arabicName: "الفرقان"),
        .init(number: 26, name: "Ash-Shu'ara'", arabicName: "الشعراء"),
        .init(number: 27, name: "An-Naml", arabicName: "النمل"),
        .init(number: 28, name: "Al-Qasas", arabicName: "القصص"),
        .init(number: 29, name: "Al-'Ankabut", arabicName: "العنكبوت"),
        .init(number: 30, name: "Ar-Rum", arabicName: "الروم"),
        .init(number: 31, name: "Luqman", arabicName: "لقمان"),
        .init(number: 32, name: "As-Sajdah", arabicName: "السجدة"),
        .init(number: 33, name: "Al-Ahzab", arabicName: "الأحزاب"),
        .init(number: 34, name: "Saba'", arabicName: "سبأ"),
        .init(number: 35, name: "Fatir", arabicName: "فاطر"),
        .init(number: 36, name: "Ya-Sin", arabicName: "يس"),
        .init(number: 37, name: "As-Saffat", arabicName: "الصافات"),
        .init(number: 38, name: "Sad", arabicName: "ص"),
        .init(number: 39, name: "Az-Zumar", arabicName: "الزمر"),
        .init(number: 40, name: "Ghafir", arabicName: "غافر"),
        .init(number: 41, name: "Fussilat", arabicName: "فصلت"),
        .init(number: 42, name: "Ash-Shura", arabicName: "الشورى"),
        .init(number: 43, name: "Az-Zukhruf", arabicName: "الزخرف"),
        .init(number: 44, name: "Ad-Dukhan", arabicName: "الدخان"),
        .init(number: 45, name: "Al-Jathiyah", arabicName: "الجاثية"),
        .init(number: 46, name: "Al-Ahqaf", arabicName: "الأحقاف"),
        .init(number: 47, name: "Muhammad", arabicName: "محمد"),
        .init(number: 48, name: "Al-Fath", arabicName: "الفتح"),
        .init(number: 49, name: "Al-Hujurat", arabicName: "الحجرات"),
        .init(number: 50, name: "Qaf", arabicName: "ق"),
        .init(number: 51, name: "Adh-Dhariyat", arabicName: "الذاريات"),
        .init(number: 52, name: "At-Tur", arabicName: "الطور"),
        .init(number: 53, name: "An-Najm", arabicName: "النجم"),
        .init(number: 54, name: "Al-Qamar", arabicName: "القمر"),
        .init(number: 55, name: "Ar-Rahman", arabicName: "الرحمن"),
        .init(number: 56, name: "Al-Waqi'ah", arabicName: "الواقعة"),
        .init(number: 57, name: "Al-Hadid", arabicName: "الحديد"),
        .init(number: 58, name: "Al-Mujadilah", arabicName: "المجادلة"),
        .init(number: 59, name: "Al-Hashr", arabicName: "الحشر"),
        .init(number: 60, name: "Al-Mumtahanah", arabicName: "الممتحنة"),
        .init(number: 61, name: "As-Saff", arabicName: "الصف"),
        .init(number: 62, name: "Al-Jumu'ah", arabicName: "الجمعة"),
        .init(number: 63, name: "Al-Munafiqun", arabicName: "المنافقون"),
        .init(number: 64, name: "At-Taghabun", arabicName: "التغابن"),
        .init(number: 65, name: "At-Talaq", arabicName: "الطلاق"),
        .init(number: 66, name: "At-Tahrim", arabicName: "التحريم"),
        .init(number: 67, name: "Al-Mulk", arabicName: "الملك"),
        .init(number: 68, name: "Al-Qalam", arabicName: "القلم"),
        .init(number: 69, name: "Al-Haqqah", arabicName: "الحاقة"),
        .init(number: 70, name: "Al-Ma'arij", arabicName: "المعارج"),
        .init(number: 71, name: "Nuh", arabicName: "نوح"),
        .init(number: 72, name: "Al-Jinn", arabicName: "الجن"),
        .init(number: 73, name: "Al-Muzzammil", arabicName: "المزمل"),
        .init(number: 74, name: "Al-Muddaththir", arabicName: "المدثر"),
        .init(number: 75, name: "Al-Qiyamah", arabicName: "القيامة"),
        .init(number: 76, name: "Al-Insan", arabicName: "الإنسان"),
        .init(number: 77, name: "Al-Mursalat", arabicName: "المرسلات"),
        .init(number: 78, name: "An-Naba'", arabicName: "النبأ"),
        .init(number: 79, name: "An-Nazi'at", arabicName: "النازعات"),
        .init(number: 80, name: "'Abasa", arabicName: "عبس"),
        .init(number: 81, name: "At-Takwir", arabicName: "التكوير"),
        .init(number: 82, name: "Al-Infitar", arabicName: "الانفطار"),
        .init(number: 83, name: "Al-Mutaffifin", arabicName: "المطففين"),
        .init(number: 84, name: "Al-Inshiqaq", arabicName: "الانشقاق"),
        .init(number: 85, name: "Al-Buruj", arabicName: "البروج"),
        .init(number: 86, name: "At-Tariq", arabicName: "الطارق"),
        .init(number: 87, name: "Al-A'la", arabicName: "الأعلى"),
        .init(number: 88, name: "Al-Ghashiyah", arabicName: "الغاشية"),
        .init(number: 89, name: "Al-Fajr", arabicName: "الفجر"),
        .init(number: 90, name: "Al-Balad", arabicName: "البلد"),
        .init(number: 91, name: "Ash-Shams", arabicName: "الشمس"),
        .init(number: 92, name: "Al-Layl", arabicName: "الليل"),
        .init(number: 93, name: "Ad-Duha", arabicName: "الضحى"),
        .init(number: 94, name: "Ash-Sharh", arabicName: "الشرح"),
        .init(number: 95, name: "At-Tin", arabicName: "التين"),
        .init(number: 96, name: "Al-'Alaq", arabicName: "العلق"),
        .init(number: 97, name: "Al-Qadr", arabicName: "القدر"),
        .init(number: 98, name: "Al-Bayyinah", arabicName: "البينة"),
        .init(number: 99, name: "Az-Zalzalah", arabicName: "الزلزلة"),
        .init(number: 100, name: "Al-'Adiyat", arabicName: "العاديات"),
        .init(number: 101, name: "Al-Qari'ah", arabicName: "القارعة"),
        .init(number: 102, name: "At-Takathur", arabicName: "التكاثر"),
        .init(number: 103, name: "Al-'Asr", arabicName: "العصر"),
        .init(number: 104, name: "Al-Humazah", arabicName: "الهمزة"),
        .init(number: 105, name: "Al-Fil", arabicName: "الفيل"),
        .init(number: 106, name: "Quraysh", arabicName: "قريش"),
        .init(number: 107, name: "Al-Ma'un", arabicName: "الماعون"),
        .init(number: 108, name: "Al-Kawthar", arabicName: "الكوثر"),
        .init(number: 109, name: "Al-Kafirun", arabicName: "الكافرون"),
        .init(number: 110, name: "An-Nasr", arabicName: "النصر"),
        .init(number: 111, name: "Al-Masad", arabicName: "المسد"),
        .init(number: 112, name: "Al-Ikhlas", arabicName: "الإخلاص"),
        .init(number: 113, name: "Al-Falaq", arabicName: "الفلق"),
        .init(number: 114, name: "An-Nas", arabicName: "الناس")
    ]
}

struct QuranSurahEntityQuery: EntityStringQuery, EnumerableEntityQuery {
    func allEntities() async throws -> [QuranSurahShortcutEntity] {
        QuranSurahShortcutEntity.allSurahs
    }

    func entities(for identifiers: [String]) async throws -> [QuranSurahShortcutEntity] {
        let idSet = Set(identifiers)
        return QuranSurahShortcutEntity.allSurahs.filter { idSet.contains($0.id) }
    }

    func entities(matching string: String) async throws -> [QuranSurahShortcutEntity] {
        let q = string.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return QuranSurahShortcutEntity.allSurahs }
        return QuranSurahShortcutEntity.allSurahs.filter {
            $0.name.lowercased().contains(q)
                || $0.name.lowercased().replacingOccurrences(of: "-", with: " ").replacingOccurrences(of: "'", with: "").contains(q)
                || $0.arabicName.contains(q)
                || $0.id == q
        }
    }

    func suggestedEntities() async throws -> [QuranSurahShortcutEntity] {
        ["1", "2", "18", "36", "55", "56", "67", "112", "113", "114"].compactMap { id in
            QuranSurahShortcutEntity.allSurahs.first(where: { $0.id == id })
        }
    }
}

// MARK: - Superpowered App Intents

struct OpenSmartSearchAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Smart Search in Al-Qur'an"
    static var description = IntentDescription("Opens the in-app Smart Search & Verse Jump bar in Al-Qur'an.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.smartSearch(query: ""))
        return .result()
    }
}

struct SearchQuranAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Search Keyword in Al-Qur'an"
    static var description = IntentDescription("Search any keyword, topic (patience, peace, sustenance), Surah, Juz, feature, or verse reference like 2:255.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Keyword, Topic, Surah, Juz, or Reference")
    var query: String?

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.smartSearch(query: query ?? ""))
        return .result()
    }
}

struct ContinueLastReadAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Continue Last Read"
    static var description = IntentDescription("Opens Al-Qur'an directly at your last read verse.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.continueLastRead)
        return .result()
    }
}

struct OpenSurahAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Surah"
    static var description = IntentDescription("Opens a specific Surah and optional verse in Al-Qur'an.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Surah")
    var surah: QuranSurahShortcutEntity

    @Parameter(title: "Verse")
    var ayahNumber: Int?

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.openSurah(number: surah.surahNumber, ayah: ayahNumber))
        return .result()
    }
}

struct JumpToJuzAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Juz (1–30)"
    static var description = IntentDescription("Opens any Juz from 1 to 30 directly in Al-Qur'an.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Juz Number (1–30)")
    var juzNumber: Int?

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.openJuz(number: max(1, min(30, juzNumber ?? 30))))
        return .result()
    }
}

struct PlayRecitationAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Play Qur'an Recitation"
    static var description = IntentDescription("Starts Murattal recitation in Al-Qur'an.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Surah")
    var surah: QuranSurahShortcutEntity?

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.playRecitation(surahNumber: surah?.surahNumber, ayahNumber: nil))
        return .result()
    }
}

struct CheckNextPrayerAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Check Prayer Schedule"
    static var description = IntentDescription("Speaks the next prayer time, countdown, and today's 5-prayer schedule.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let ud = UserDefaults.standard
        let presetID = ud.string(forKey: "alquran.prayerCityPresetID") ?? PrayerCityPreset.autoID
        let lang = AppLanguage(rawValue: ud.string(forKey: "alquran.language") ?? "") ?? .english
        let snap = QuranPrayerCalculator.snapshot(now: Date(), presetID: presetID, deviceTimeZone: .current)
        let nextName = snap.nextPrayer.kind.title(for: lang)
        let nextClock = snap.formattedTime(snap.nextPrayer.time)
        let left = snap.formattedCountdown
        let fullSchedule = snap.todayEntries
            .filter(\.kind.isObligatory)
            .map { "\($0.kind.title(for: lang)) \(snap.formattedTime($0.time))" }
            .joined(separator: " · ")

        let dialogText = L.m(
            lang,
            en: "\(nextName) in \(snap.preset.cityName) is at \(nextClock) (\(left) left). Today: \(fullSchedule).",
            id: "Waktu \(nextName) di \(snap.preset.cityName) pukul \(nextClock) (\(left) lagi). Hari ini: \(fullSchedule).",
            nl: "\(nextName) in \(snap.preset.cityName) is om \(nextClock) (nog \(left)). Vandaag: \(fullSchedule).",
            fr: "\(nextName) à \(snap.preset.cityName) est à \(nextClock) (dans \(left)). Aujourd’hui : \(fullSchedule).",
            de: "\(nextName) in \(snap.preset.cityName) ist um \(nextClock) (noch \(left)). Heute: \(fullSchedule).",
            zh: "\(snap.preset.cityName)的\(nextName)时间为 \(nextClock)（剩余 \(left)）。今日：\(fullSchedule)。",
            ja: "\(snap.preset.cityName)の\(nextName)は \(nextClock)（残り \(left)）。本日：\(fullSchedule)。"
        )
        return .result(dialog: IntentDialog(stringLiteral: dialogText))
    }
}

struct AskDailyVerseAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Today's Qur'an Verse"
    static var description = IntentDescription("Reads a curated daily Qur'anic verse and translation aloud in Siri.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let ud = UserDefaults.standard
        let lang = AppLanguage(rawValue: ud.string(forKey: "alquran.language") ?? "") ?? .english
        let curated: [(ref: String, text: (AppLanguage) -> String)] = [
            ("QS. Ar-Ra'd 13:28", { l in L.m(l, en: "Unquestionably, by the remembrance of Allah hearts are assured.", id: "Ingatlah, hanya dengan mengingat Allah hati menjadi tenteram.", nl: "Weet dat door het gedenken van Allah de harten tot rust komen.", fr: "N’est-ce point par l’évocation d’Allah que se tranquillisent les cœurs ?", de: "Wahrlich, im Gedenken Allahs finden die Herzen Ruhe.", zh: "真的，一切心境因记忆真主而安静。", ja: "本当にアッラーを念じることで、心は安らぐのである。") }),
            ("QS. Ash-Sharh 94:5–6", { l in L.m(l, en: "For indeed, with hardship will be ease. Indeed, with hardship will be ease.", id: "Maka sesungguhnya beserta kesulitan ada kemudahan.", nl: "Voorwaar, met de moeilijkheid komt gemak.", fr: "À côté de la difficulté est, certes, une facilité.", de: "Gewiss, mit der Erschwernis ist Erleichterung.", zh: "与艰难相伴的，确是容易。", ja: "本当に困難とともに安楽はある。") }),
            ("QS. Al-Baqarah 2:186", { l in L.m(l, en: "Indeed I am near. I respond to the invocation of the supplicant when he calls upon Me.", id: "Sesungguhnya Aku dekat. Aku mengabulkan permohonan orang yang berdoa apabila ia memohon kepada-Ku.", nl: "Voorwaar, Ik ben nabij. Ik verhoor de smeekbede van de smekende wanneer hij Mij aanroept.", fr: "Je suis tout proche. Je réponds à l’appel de celui qui Me prie quand il Me prie.", de: "Ich bin nahe. Ich erhöre den Ruf des Bittenden, wenn er Mich anruft.", zh: "我确是临近的，确是答应祈祷者的祈祷的。", ja: "本当にわれは近くにいる。祈る者がわれに祈る時、その祈りに応える。") }),
            ("QS. Al-Baqarah 2:286", { l in L.m(l, en: "Allah does not charge a soul except within its capacity.", id: "Allah tidak membebani seseorang melainkan sesuai dengan kesanggupannya.", nl: "Allah belast geen ziel boven haar vermogen.", fr: "Allah n’impose à aucune âme une charge supérieure à sa capacité.", de: "Allah erlegt keiner Seele mehr auf, als sie zu leisten vermag.", zh: "真主只依各人的能力而加以责成。", ja: "アッラーは誰にも、その能力以上のものを負わせられない。") }),
            ("QS. Ibrahim 14:7", { l in L.m(l, en: "If you are grateful, I will surely increase you in favor.", id: "Sesungguhnya jika kamu bersyukur, niscaya Aku akan menambah nikmat kepadamu.", nl: "Als jullie dankbaar zijn, zal Ik jullie zeker vermeerderen.", fr: "Si vous êtes reconnaissants, très certainement J’augmenterai Mes bienfaits pour vous.", de: "Wenn ihr dankbar seid, werde Ich euch ganz gewiss noch mehr geben.", zh: "如果你们感谢，我誓必对你们恩上加恩。", ja: "もしあなたがたが感謝するなら、われは必ずあなたがたに恵みを増し加えよう。") }),
            ("QS. At-Talaq 65:3", { l in L.m(l, en: "And whoever relies upon Allah, then He is sufficient for him.", id: "Dan barangsiapa bertawakal kepada Allah, niscaya Allah akan mencukupkan keperluannya.", nl: "En wie op Allah vertrouwt, Hij is hem genoeg.", fr: "Et quiconque place sa confiance en Allah, Il lui suffit.", de: "Und wer auf Allah vertraut, für den ist Er sein Genüge.", zh: "凡信托真主者，真主必使他满足。", ja: "アッラーに信頼する者には、かれだけで十分である。") })
        ]
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        let pick = curated[abs(day - 1) % curated.count]
        return .result(dialog: IntentDialog(stringLiteral: "\(pick.text(lang)) (\(pick.ref))"))
    }
}

struct OpenQiblaCompassAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Qibla Compass"
    static var description = IntentDescription("Opens the live Qibla direction compass toward Makkah.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.openFeature("qibla"))
        return .result()
    }
}

struct OpenFastingQadhaAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Fasting & Qadha"
    static var description = IntentDescription("Opens Imsak, Iftar, Sunnah Fasting, and Qadha tracker.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.openFeature("fasting"))
        return .result()
    }
}

struct OpenAdhkarTasbihAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Adhkar & Tasbih"
    static var description = IntentDescription("Opens Morning & Evening Adhkar, Du'a, and 33-bead Tasbih.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.openFeature("adhkar"))
        return .result()
    }
}

struct ToggleHifzBlurAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Hifz Memorization Veil"
    static var description = IntentDescription("Activates or toggles Hifz / Muraja'ah memorization veil mode.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.toggleHifzMode)
        return .result()
    }
}

struct NewJournalReflectionAppIntent: AppIntent {
    static var title: LocalizedStringResource = "New Qur'an Journal Note"
    static var description = IntentDescription("Opens a fresh personal reflection note in Al-Qur'an Journal.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.openJournalNewNote)
        return .result()
    }
}

struct ActionButtonTasbihPulseAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Count Tasbih (+1 Bead)"
    static var description = IntentDescription("Ideal for iPhone Action Button: counts +1 Tasbih bead with zero screen clutter and shows your progress in Dynamic Island.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        var displayCount = 1
        var displayCycle = 33
        var phrase = "Subhanallah"
        QuranWidgetSharedBridge.mutateSnapshot { snap in
            let cycle = [33, 99].contains(snap.tasbihCycle) ? snap.tasbihCycle : 33
            snap.tasbihCycle = cycle
            snap.tasbihCount = (max(0, snap.tasbihCount) + 1) % (cycle * 3)
            snap.tasbihDirty = true
            if !snap.isTodayStreakActive {
                snap.isTodayStreakActive = true
                snap.streakDays = max(1, snap.streakDays + 1)
            }
            snap.todayHabitsDone = max(1, snap.todayHabitsDone)
            let within = snap.tasbihCount % cycle
            displayCount = within == 0 ? cycle : within
            displayCycle = cycle
            phrase = QuranControlHelpers.dhikrShortLatin(for: snap.tasbihPhraseIdx)
        }
        QuranControlHelpers.reloadWidgetsAndControls()
        return .result(dialog: IntentDialog(stringLiteral: "\(phrase) · \(displayCount)/\(displayCycle)"))
    }
}

struct ActionButtonLogPrayerAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Log Active Prayer Now"
    static var description = IntentDescription("Ideal for iPhone Action Button: logs the currently entered obligatory prayer without opening the app.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let now = Date()
        let today = QuranWidgetSharedBridge.todayKey()
        var message = ""

        QuranWidgetSharedBridge.mutateSnapshot { snap in
            let lang = AppLanguage(rawValue: snap.languageRaw) ?? .english
            let calcSnap = QuranPrayerCalculator.snapshot(now: now, presetID: snap.prayerCityPresetID)
            guard let activeKind = QuranControlHelpers.currentEnteredObligatoryPrayer(in: calcSnap, at: now) else {
                let nextName = calcSnap.nextPrayer.kind.title(for: lang)
                let nextClock = calcSnap.formattedTime(calcSnap.nextPrayer.time)
                message = L.m(
                    lang,
                    en: "Next prayer is \(nextName) at \(nextClock).",
                    id: "Waktu sholat berikutnya \(nextName) pukul \(nextClock).",
                    ms: "Waktu solat seterusnya \(nextName) jam \(nextClock)."
                )
                return
            }
            var set: Set<String> = (snap.completedPrayersDate == today) ? Set(snap.completedPrayers) : []
            set.insert(activeKind.rawValue)
            snap.completedPrayers = Array(set).sorted()
            snap.completedPrayersDate = today
            snap.prayersDirty = true
            if !snap.isTodayStreakActive {
                snap.isTodayStreakActive = true
                snap.streakDays = max(1, snap.streakDays + 1)
            }
            snap.todayHabitsDone = max(1, snap.todayHabitsDone)
            let pTitle = activeKind.title(for: lang)
            message = L.m(
                lang,
                en: "Alhamdulillah · \(pTitle) logged (\(set.count)/5 today).",
                id: "Alhamdulillah · Sholat \(pTitle) tercatat (\(set.count)/5 hari ini).",
                ms: "Alhamdulillah · Solat \(pTitle) direkodkan (\(set.count)/5 hari ini)."
            )
        }
        QuranControlHelpers.reloadWidgetsAndControls()
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

// MARK: - App Shortcuts Provider (Surfaced Automatically in Siri, Spotlight & Apple Shortcuts!)

struct QuranAppShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenSmartSearchAppIntent(),
            phrases: [
                "Search in \(.applicationName)",
                "Find verse in \(.applicationName)"
            ],
            shortTitle: "Search Qur'an",
            systemImageName: "magnifyingglass"
        )
        AppShortcut(
            intent: ContinueLastReadAppIntent(),
            phrases: [
                "Continue reading in \(.applicationName)",
                "Open last read in \(.applicationName)"
            ],
            shortTitle: "Continue Reading",
            systemImageName: "book.pages"
        )
        AppShortcut(
            intent: PlayRecitationAppIntent(),
            phrases: [
                "Play recitation in \(.applicationName)",
                "Play Murattal in \(.applicationName)"
            ],
            shortTitle: "Play Recitation",
            systemImageName: "waveform"
        )
        AppShortcut(
            intent: CheckNextPrayerAppIntent(),
            phrases: [
                "Next prayer time in \(.applicationName)",
                "Check prayer schedule in \(.applicationName)"
            ],
            shortTitle: "Prayer Schedule",
            systemImageName: "sun.max"
        )
        AppShortcut(
            intent: AskDailyVerseAppIntent(),
            phrases: [
                "Daily verse in \(.applicationName)",
                "Today's verse in \(.applicationName)"
            ],
            shortTitle: "Daily Verse",
            systemImageName: "sparkles"
        )
        AppShortcut(
            intent: OpenQiblaCompassAppIntent(),
            phrases: [
                "Find Qibla in \(.applicationName)",
                "Qibla compass in \(.applicationName)"
            ],
            shortTitle: "Qibla Compass",
            systemImageName: "location.north.line"
        )
        AppShortcut(
            intent: ToggleHifzBlurAppIntent(),
            phrases: [
                "Start Hifz mode in \(.applicationName)",
                "Murajaah mode in \(.applicationName)"
            ],
            shortTitle: "Hifz Mode",
            systemImageName: "rectangle.portrait.on.rectangle.portrait"
        )
        AppShortcut(
            intent: NewJournalReflectionAppIntent(),
            phrases: [
                "New journal note in \(.applicationName)",
                "Write reflection in \(.applicationName)"
            ],
            shortTitle: "New Journal Note",
            systemImageName: "square.and.pencil"
        )
        AppShortcut(
            intent: ActionButtonTasbihPulseAppIntent(),
            phrases: [
                "Count Tasbih in \(.applicationName)",
                "Next Tasbih bead in \(.applicationName)"
            ],
            shortTitle: "Tasbih +1",
            systemImageName: "circle.dotted.circle"
        )
        AppShortcut(
            intent: ActionButtonLogPrayerAppIntent(),
            phrases: [
                "Log prayer in \(.applicationName)",
                "Mark prayer done in \(.applicationName)"
            ],
            shortTitle: "Log Active Prayer",
            systemImageName: "checkmark.circle"
        )
    }
}
