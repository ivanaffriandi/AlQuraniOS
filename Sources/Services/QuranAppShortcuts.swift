import Foundation
import AppIntents

// MARK: - Siri & Apple Shortcuts Integration (AppIntents + AppShortcutsProvider)

enum QuranPendingShortcutCommand: Equatable, Sendable {
    case continueLastRead
    case openSurah(number: Int, ayah: Int?)
    case playRecitation(surahNumber: Int?, ayahNumber: Int?)
    case toggleHifzMode
    case openJournalNewNote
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

// MARK: - App Intents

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
    static var description = IntentDescription("Opens a specific Surah in Al-Qur'an.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Surah")
    var surah: QuranSurahShortcutEntity

    @Parameter(title: "Verse (Optional)")
    var ayahNumber: Int?

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.openSurah(number: surah.surahNumber, ayah: ayahNumber))
        return .result()
    }
}

struct PlayRecitationAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Play Qur'an Recitation"
    static var description = IntentDescription("Starts Murattal recitation in Al-Qur'an.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Surah (Optional — defaults to Last Read)")
    var surah: QuranSurahShortcutEntity?

    @MainActor
    func perform() async throws -> some IntentResult {
        QuranShortcutBridge.shared.dispatch(.playRecitation(surahNumber: surah?.surahNumber, ayahNumber: nil))
        return .result()
    }
}

struct CheckNextPrayerAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Check Next Prayer Time"
    static var description = IntentDescription("Tells you the next prayer time and remaining countdown.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let ud = UserDefaults.standard
        let presetID = ud.string(forKey: "alquran.prayerCityPresetID") ?? PrayerCityPreset.autoID
        let lang = AppLanguage(rawValue: ud.string(forKey: "alquran.language") ?? "") ?? .english
        let snap = QuranPrayerCalculator.snapshot(now: Date(), presetID: presetID, deviceTimeZone: .current)
        let nextName = snap.nextPrayer.kind.title(for: lang)
        let nextClock = snap.formattedTime(snap.nextPrayer.time)
        let left = snap.formattedCountdown

        let msg: IntentDialog = (lang == .english)
            ? IntentDialog("\(nextName) in \(snap.preset.cityName) is at \(nextClock) (\(left) remaining).")
            : IntentDialog("Waktu \(nextName) di \(snap.preset.cityName) pukul \(nextClock) (\(left) lagi).")
        return .result(dialog: msg)
    }
}

struct ToggleHifzBlurAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Hifz Memorization Blur"
    static var description = IntentDescription("Activates or toggles Hifz / Muraja'ah verse blur mode for memorization review.")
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

// MARK: - App Shortcuts Provider (Surfaced Automatically in Siri, Spotlight & Shortcuts App!)

struct QuranAppShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ContinueLastReadAppIntent(),
            phrases: [
                "Continue reading in \(.applicationName)",
                "Open last read in \(.applicationName)",
                "Lanjut ngaji di \(.applicationName)"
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
            shortTitle: "Next Prayer Time",
            systemImageName: "sun.max"
        )
        AppShortcut(
            intent: ToggleHifzBlurAppIntent(),
            phrases: [
                "Start Hifz mode in \(.applicationName)",
                "Murajaah mode in \(.applicationName)"
            ],
            shortTitle: "Hifz Blur Mode",
            systemImageName: "eye.slash"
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
    }
}

