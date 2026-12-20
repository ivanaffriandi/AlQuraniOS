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

    let id: Int
    let name: String
    let arabicName: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(id). \(name)",
            subtitle: "\(arabicName)"
        )
    }

    static let allSurahs: [QuranSurahShortcutEntity] = [
        .init(id: 1, name: "Al-Fatihah", arabicName: "الفاتحة"),
        .init(id: 2, name: "Al-Baqarah", arabicName: "البقرة"),
        .init(id: 3, name: "Ali 'Imran", arabicName: "آل عمران"),
        .init(id: 4, name: "An-Nisa'", arabicName: "النساء"),
        .init(id: 5, name: "Al-Ma'idah", arabicName: "المائدة"),
        .init(id: 6, name: "Al-An'am", arabicName: "الأنعام"),
        .init(id: 7, name: "Al-A'raf", arabicName: "الأعراف"),
        .init(id: 8, name: "Al-Anfal", arabicName: "الأنفال"),
        .init(id: 9, name: "At-Tawbah", arabicName: "التوبة"),
        .init(id: 10, name: "Yunus", arabicName: "يونس"),
        .init(id: 11, name: "Hud", arabicName: "هود"),
        .init(id: 12, name: "Yusuf", arabicName: "يوسف"),
        .init(id: 13, name: "Ar-Ra'd", arabicName: "الرعد"),
        .init(id: 14, name: "Ibrahim", arabicName: "إبراهيم"),
        .init(id: 15, name: "Al-Hijr", arabicName: "الحجر"),
        .init(id: 16, name: "An-Nahl", arabicName: "النحل"),
        .init(id: 17, name: "Al-Isra'", arabicName: "الإسراء"),
        .init(id: 18, name: "Al-Kahf", arabicName: "الكهف"),
        .init(id: 19, name: "Maryam", arabicName: "مريم"),
        .init(id: 20, name: "Ta-Ha", arabicName: "طه"),
        .init(id: 21, name: "Al-Anbiya'", arabicName: "الأنبياء"),
        .init(id: 22, name: "Al-Hajj", arabicName: "الحج"),
        .init(id: 23, name: "Al-Mu'minun", arabicName: "المؤمنون"),
        .init(id: 24, name: "An-Nur", arabicName: "النور"),
        .init(id: 25, name: "Al-Furqan", arabicName: "الفرقان"),
        .init(id: 26, name: "Ash-Shu'ara'", arabicName: "الشعراء"),
        .init(id: 27, name: "An-Naml", arabicName: "النمل"),
        .init(id: 28, name: "Al-Qasas", arabicName: "القصص"),
        .init(id: 29, name: "Al-'Ankabut", arabicName: "العنكبوت"),
        .init(id: 30, name: "Ar-Rum", arabicName: "الروم"),
        .init(id: 31, name: "Luqman", arabicName: "لقمان"),
        .init(id: 32, name: "As-Sajdah", arabicName: "السجدة"),
        .init(id: 33, name: "Al-Ahzab", arabicName: "الأحزاب"),
        .init(id: 34, name: "Saba'", arabicName: "سبأ"),
        .init(id: 35, name: "Fatir", arabicName: "فاطر"),
        .init(id: 36, name: "Ya-Sin", arabicName: "يس"),
        .init(id: 37, name: "As-Saffat", arabicName: "الصافات"),
        .init(id: 38, name: "Sad", arabicName: "ص"),
        .init(id: 39, name: "Az-Zumar", arabicName: "الزمر"),
        .init(id: 40, name: "Ghafir", arabicName: "غافر"),
        .init(id: 41, name: "Fussilat", arabicName: "فصلت"),
        .init(id: 42, name: "Ash-Shura", arabicName: "الشورى"),
        .init(id: 43, name: "Az-Zukhruf", arabicName: "الزخرف"),
        .init(id: 44, name: "Ad-Dukhan", arabicName: "الدخان"),
        .init(id: 45, name: "Al-Jathiyah", arabicName: "الجاثية"),
        .init(id: 46, name: "Al-Ahqaf", arabicName: "الأحقاف"),
        .init(id: 47, name: "Muhammad", arabicName: "محمد"),
        .init(id: 48, name: "Al-Fath", arabicName: "الفتح"),
        .init(id: 49, name: "Al-Hujurat", arabicName: "الحجرات"),
        .init(id: 50, name: "Qaf", arabicName: "ق"),
        .init(id: 51, name: "Adh-Dhariyat", arabicName: "الذاريات"),
        .init(id: 52, name: "At-Tur", arabicName: "الطور"),
        .init(id: 53, name: "An-Najm", arabicName: "النجم"),
        .init(id: 54, name: "Al-Qamar", arabicName: "القمر"),
        .init(id: 55, name: "Ar-Rahman", arabicName: "الرحمن"),
        .init(id: 56, name: "Al-Waqi'ah", arabicName: "الواقعة"),
        .init(id: 57, name: "Al-Hadid", arabicName: "الحديد"),
        .init(id: 58, name: "Al-Mujadilah", arabicName: "المجادلة"),
        .init(id: 59, name: "Al-Hashr", arabicName: "الحشر"),
        .init(id: 60, name: "Al-Mumtahanah", arabicName: "الممتحنة"),
        .init(id: 61, name: "As-Saff", arabicName: "الصف"),
        .init(id: 62, name: "Al-Jumu'ah", arabicName: "الجمعة"),
        .init(id: 63, name: "Al-Munafiqun", arabicName: "المنافقون"),
        .init(id: 64, name: "At-Taghabun", arabicName: "التغابن"),
        .init(id: 65, name: "At-Talaq", arabicName: "الطلاق"),
        .init(id: 66, name: "At-Tahrim", arabicName: "التحريم"),
        .init(id: 67, name: "Al-Mulk", arabicName: "الملك"),
        .init(id: 68, name: "Al-Qalam", arabicName: "القلم"),
        .init(id: 69, name: "Al-Haqqah", arabicName: "الحاقة"),
        .init(id: 70, name: "Al-Ma'arij", arabicName: "المعارج"),
        .init(id: 71, name: "Nuh", arabicName: "نوح"),
        .init(id: 72, name: "Al-Jinn", arabicName: "الجن"),
        .init(id: 73, name: "Al-Muzzammil", arabicName: "المزمل"),
        .init(id: 74, name: "Al-Muddaththir", arabicName: "المدثر"),
        .init(id: 75, name: "Al-Qiyamah", arabicName: "القيامة"),
        .init(id: 76, name: "Al-Insan", arabicName: "الإنسان"),
        .init(id: 77, name: "Al-Mursalat", arabicName: "المرسلات"),
        .init(id: 78, name: "An-Naba'", arabicName: "النبأ"),
        .init(id: 79, name: "An-Nazi'at", arabicName: "النازعات"),
        .init(id: 80, name: "'Abasa", arabicName: "عبس"),
        .init(id: 81, name: "At-Takwir", arabicName: "التكوير"),
        .init(id: 82, name: "Al-Infitar", arabicName: "الانفطار"),
        .init(id: 83, name: "Al-Mutaffifin", arabicName: "المطففين"),
        .init(id: 84, name: "Al-Inshiqaq", arabicName: "الانشقاق"),
        .init(id: 85, name: "Al-Buruj", arabicName: "البروج"),
        .init(id: 86, name: "At-Tariq", arabicName: "الطارق"),
        .init(id: 87, name: "Al-A'la", arabicName: "الأعلى"),
        .init(id: 88, name: "Al-Ghashiyah", arabicName: "الغاشية"),
        .init(id: 89, name: "Al-Fajr", arabicName: "الفجر"),
        .init(id: 90, name: "Al-Balad", arabicName: "البلد"),
        .init(id: 91, name: "Ash-Shams", arabicName: "الشمس"),
        .init(id: 92, name: "Al-Layl", arabicName: "الليل"),
        .init(id: 93, name: "Ad-Duha", arabicName: "الضحى"),
        .init(id: 94, name: "Ash-Sharh", arabicName: "الشرح"),
        .init(id: 95, name: "At-Tin", arabicName: "التين"),
        .init(id: 96, name: "Al-'Alaq", arabicName: "العلق"),
        .init(id: 97, name: "Al-Qadr", arabicName: "القدر"),
        .init(id: 98, name: "Al-Bayyinah", arabicName: "البينة"),
        .init(id: 99, name: "Az-Zalzalah", arabicName: "الزلزلة"),
        .init(id: 100, name: "Al-'Adiyat", arabicName: "العاديات"),
        .init(id: 101, name: "Al-Qari'ah", arabicName: "القارعة"),
        .init(id: 102, name: "At-Takathur", arabicName: "التكاثر"),
        .init(id: 103, name: "Al-'Asr", arabicName: "العصر"),
        .init(id: 104, name: "Al-Humazah", arabicName: "الهمزة"),
        .init(id: 105, name: "Al-Fil", arabicName: "الفيل"),
        .init(id: 106, name: "Quraysh", arabicName: "قريش"),
        .init(id: 107, name: "Al-Ma'un", arabicName: "الماعون"),
        .init(id: 108, name: "Al-Kawthar", arabicName: "الكوثر"),
        .init(id: 109, name: "Al-Kafirun", arabicName: "الكافرون"),
        .init(id: 110, name: "An-Nasr", arabicName: "النصر"),
        .init(id: 111, name: "Al-Masad", arabicName: "المسد"),
        .init(id: 112, name: "Al-Ikhlas", arabicName: "الإخلاص"),
        .init(id: 113, name: "Al-Falaq", arabicName: "الفلق"),
        .init(id: 114, name: "An-Nas", arabicName: "الناس")
    ]
}

struct QuranSurahEntityQuery: EntityStringQuery {
    func entities(for identifiers: [Int]) async throws -> [QuranSurahShortcutEntity] {
        let idSet = Set(identifiers)
        return QuranSurahShortcutEntity.allSurahs.filter { idSet.contains($0.id) }
    }

    func entities(matching string: String) async throws -> [QuranSurahShortcutEntity] {
        let q = string.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return QuranSurahShortcutEntity.allSurahs }
        return QuranSurahShortcutEntity.allSurahs.filter {
            $0.name.lowercased().contains(q)
                || $0.arabicName.contains(q)
                || "\($0.id)" == q
        }
    }

    func suggestedEntities() async throws -> [QuranSurahShortcutEntity] {
        [1, 2, 18, 36, 55, 56, 67, 112, 113, 114].compactMap { id in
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
        QuranShortcutBridge.shared.dispatch(.openSurah(number: surah.id, ayah: ayahNumber))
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
        QuranShortcutBridge.shared.dispatch(.playRecitation(surahNumber: surah?.id, ayahNumber: nil))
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
        return [
            AppShortcut(
                intent: ContinueLastReadAppIntent(),
                phrases: [
                    "Continue reading in \(.applicationName)",
                    "Open last read in \(.applicationName)",
                    "Lanjut ngaji di \(.applicationName)"
                ],
                shortTitle: "Continue Reading",
                systemImageName: "book.pages"
            ),
            AppShortcut(
                intent: OpenSurahAppIntent(),
                phrases: [
                    "Open \(\.$surah) in \(.applicationName)",
                    "Read \(\.$surah) in \(.applicationName)"
                ],
                shortTitle: "Open Surah",
                systemImageName: "text.book.closed"
            ),
            AppShortcut(
                intent: PlayRecitationAppIntent(),
                phrases: [
                    "Play recitation in \(.applicationName)",
                    "Play Murattal in \(.applicationName)"
                ],
                shortTitle: "Play Recitation",
                systemImageName: "waveform"
            ),
            AppShortcut(
                intent: CheckNextPrayerAppIntent(),
                phrases: [
                    "Next prayer time in \(.applicationName)",
                    "Check prayer schedule in \(.applicationName)"
                ],
                shortTitle: "Next Prayer Time",
                systemImageName: "sun.max"
            ),
            AppShortcut(
                intent: ToggleHifzBlurAppIntent(),
                phrases: [
                    "Start Hifz mode in \(.applicationName)",
                    "Murajaah mode in \(.applicationName)"
                ],
                shortTitle: "Hifz Blur Mode",
                systemImageName: "eye.slash"
            )
        ]
    }
}

