import WidgetKit
import SwiftUI

// Minimal shared enum for standalone WidgetKit module compilation alongside QuranPrayerTimes.swift
enum AppLanguage: String, Sendable {
    case english = "en"
    case indonesian = "id"
}

// MARK: - Shared Widget Data Reader & Curated Verbatim Verses

private struct WidgetCuratedVerse {
    let referenceEN: String
    let referenceID: String
    let arabic: String
    let english: String
    let indonesian: String
}

private enum AlQuranWidgetData {
    static let verses: [WidgetCuratedVerse] = [
        WidgetCuratedVerse(
            referenceEN: "Al-Baqarah · 2:152",
            referenceID: "Al-Baqarah · 2:152",
            arabic: "فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ",
            english: "So remember Me; I will remember you. And be grateful to Me and do not deny Me.",
            indonesian: "Maka ingatlah kepada-Ku, Aku pun akan ingat kepadamu. Bersyukurlah kepada-Ku, dan janganlah kamu ingkar kepada-Ku."
        ),
        WidgetCuratedVerse(
            referenceEN: "Al-Baqarah · 2:186",
            referenceID: "Al-Baqarah · 2:186",
            arabic: "وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ ۖ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ",
            english: "And when My servants ask you concerning Me, indeed I am near. I respond to the invocation of the supplicant when he calls upon Me.",
            indonesian: "Dan apabila hamba-hamba-Ku bertanya kepadamu tentang Aku, maka sesungguhnya Aku dekat. Aku kabulkan permohonan orang yang berdoa apabila dia berdoa kepada-Ku."
        ),
        WidgetCuratedVerse(
            referenceEN: "Al-Baqarah · 2:286",
            referenceID: "Al-Baqarah · 2:286",
            arabic: "لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا",
            english: "Allah does not charge a soul except within its capacity.",
            indonesian: "Allah tidak membebani seseorang melainkan sesuai dengan kesanggupannya."
        ),
        WidgetCuratedVerse(
            referenceEN: "Ali 'Imran · 3:8",
            referenceID: "Ali 'Imran · 3:8",
            arabic: "رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا وَهَبْ لَنَا مِنْ لَدُنْكَ رَحْمَةً",
            english: "Our Lord, let not our hearts deviate after You have guided us and grant us from Yourself mercy.",
            indonesian: "Ya Tuhan kami, janganlah Engkau condongkan hati kami kepada kesesatan setelah Engkau berikan petunjuk kepada kami, dan karuniakanlah kepada kami rahmat dari sisi-Mu."
        ),
        WidgetCuratedVerse(
            referenceEN: "Ar-Ra'd · 13:28",
            referenceID: "Ar-Ra'd · 13:28",
            arabic: "أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ",
            english: "Unquestionably, by the remembrance of Allah hearts are assured.",
            indonesian: "Ingatlah, hanya dengan mengingat Allah hati menjadi tenteram."
        ),
        WidgetCuratedVerse(
            referenceEN: "Ibrahim · 14:7",
            referenceID: "Ibrahim · 14:7",
            arabic: "لَئِنْ شَكَرْتُمْ لَأَزِيدَنَّكُمْ",
            english: "If you are grateful, I will surely increase you in favor.",
            indonesian: "Sesungguhnya jika kamu bersyukur, niscaya Aku akan menambah nikmat kepadamu."
        ),
        WidgetCuratedVerse(
            referenceEN: "Al-Kahf · 18:10",
            referenceID: "Al-Kahf · 18:10",
            arabic: "رَبَّنَا آتِنَا مِنْ لَدُنْكَ رَحْمَةً وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًا",
            english: "Our Lord, grant us from Yourself mercy and prepare for us from our affair right guidance.",
            indonesian: "Ya Tuhan kami, berikanlah rahmat kepada kami dari sisi-Mu dan sempurnakanlah petunjuk yang lurus bagi kami dalam urusan kami."
        ),
        WidgetCuratedVerse(
            referenceEN: "Ta-Ha · 20:25-26",
            referenceID: "Thaha · 20:25-26",
            arabic: "رَبِّ اشْرَحْ لِي صَدْرِي ۝ وَيَسِّرْ لِي أَمْرِي",
            english: "My Lord, expand for me my breast and ease for me my task.",
            indonesian: "Ya Tuhanku, lapangkanlah dadaku, dan mudahkanlah untukku urusanku."
        ),
        WidgetCuratedVerse(
            referenceEN: "At-Talaq · 65:3",
            referenceID: "Ath-Thalaq · 65:3",
            arabic: "وَمَنْ يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ",
            english: "And whoever relies upon Allah, then He is sufficient for him.",
            indonesian: "Dan barangsiapa bertawakal kepada Allah, niscaya Allah akan mencukupkan keperluannya."
        ),
        WidgetCuratedVerse(
            referenceEN: "Ash-Sharh · 94:5-6",
            referenceID: "Asy-Syarh · 94:5-6",
            arabic: "فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا",
            english: "For indeed, with hardship will be ease. Indeed, with hardship will be ease.",
            indonesian: "Maka sesungguhnya beserta kesulitan ada kemudahan. Sesungguhnya beserta kesulitan itu ada kemudahan."
        )
    ]

    static func sharedDefaults() -> UserDefaults {
        UserDefaults(suiteName: "group.com.ivanaffriandi.alquran") ?? .standard
    }

    static func currentLanguage() -> AppLanguage {
        let ud = sharedDefaults()
        if let raw = ud.string(forKey: "widget.language"), let parsed = AppLanguage(rawValue: raw) {
            return parsed
        }
        let sys = Locale.preferredLanguages.first ?? "en"
        return sys.hasPrefix("id") ? .indonesian : .english
    }

    static func hijriString(for date: Date, lang: AppLanguage) -> String {
        let ud = sharedDefaults()
        let offset = ud.integer(forKey: "widget.hijriDayOffset")
        let methodRaw = ud.string(forKey: "widget.hijriMethod") ?? "kemenagMabims"
        let calID: Calendar.Identifier = {
            switch methodRaw {
            case "hisabMuhammadiyah": return .islamicCivil
            case "rukyatLocal": return .islamic
            default: return .islamicUmmAlQura
            }
        }()
        let shifted = Calendar.current.date(byAdding: .day, value: offset, to: date) ?? date
        let f = DateFormatter()
        f.calendar = Calendar(identifier: calID)
        f.locale = Locale(identifier: lang == .english ? "en_US" : "id_ID")
        f.dateFormat = "d MMM yyyy 'AH'"
        return f.string(from: shifted)
    }

    static func dailyVerse(for date: Date) -> WidgetCuratedVerse {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        return verses[max(0, (day - 1) % verses.count)]
    }
}

// MARK: - Editorial Adaptive Widget Surface Tokens

private struct WidgetSurfacePalette {
    let isDark: Bool

    var background: Color {
        isDark
            ? Color(red: 0.08, green: 0.09, blue: 0.11)
            : Color(red: 0.975, green: 0.968, blue: 0.948)
    }

    var primaryInk: Color {
        isDark
            ? Color(red: 0.95, green: 0.94, blue: 0.91)
            : Color(red: 0.11, green: 0.12, blue: 0.14)
    }

    var secondaryInk: Color {
        isDark
            ? Color(red: 0.63, green: 0.64, blue: 0.67)
            : Color(red: 0.44, green: 0.44, blue: 0.46)
    }

    var accent: Color {
        isDark
            ? Color(red: 0.46, green: 0.67, blue: 0.88)
            : Color(red: 0.16, green: 0.36, blue: 0.56)
    }

    var gold: Color {
        isDark
            ? Color(red: 0.88, green: 0.74, blue: 0.44)
            : Color(red: 0.68, green: 0.53, blue: 0.24)
    }

    var hairline: Color {
        isDark ? Color.white.opacity(0.09) : Color.black.opacity(0.08)
    }
}

// MARK: - 1. Prayer Schedule & Live Countdown Widget (Home Screen + Lock Screen)

private struct PrayerWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: PrayerSnapshot
    let hijriDate: String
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
        // Refresh every 15 minutes + exact prayer transition times
        for step in 0..<12 {
            if let d = Calendar.current.date(byAdding: .minute, value: step * 15, to: now) {
                entries.append(makeEntry(for: d))
            }
        }
        let nextReload = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        completion(Timeline(entries: entries, policy: .after(nextReload)))
    }

    private func makeEntry(for date: Date) -> PrayerWidgetEntry {
        let ud = AlQuranWidgetData.sharedDefaults()
        let presetID = ud.string(forKey: "widget.prayerCityPresetID") ?? PrayerCityPreset.autoID
        let lang = AlQuranWidgetData.currentLanguage()
        let snap = QuranPrayerCalculator.snapshot(now: date, presetID: presetID)
        let hijri = AlQuranWidgetData.hijriString(for: date, lang: lang)
        return PrayerWidgetEntry(date: date, snapshot: snap, hijriDate: hijri, language: lang)
    }
}

private struct PrayerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: PrayerWidgetEntry

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let snap = entry.snapshot
        let lang = entry.language

        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: snap.nextPrayer.kind.systemIcon)
                        .font(.system(size: 11, weight: .semibold))
                    Text("\(snap.nextPrayer.kind.title(for: lang)) · \(snap.formattedTime(snap.nextPrayer.time))")
                        .font(.system(size: 13, weight: .bold).monospacedDigit())
                }
                .widgetAccentable()

                Text(snap.nextPrayer.time, style: .relative)
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)

                Text(entry.hijriDate)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(.clear, for: .widget)

        case .systemMedium:
            HStack(spacing: 14) {
                // Left Column: Next Prayer & Live Relative Timer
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

                    Spacer(minLength: 2)

                    Text(snap.nextPrayer.kind.title(for: lang))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(p.primaryInk)

                    Text(snap.formattedTime(snap.nextPrayer.time))
                        .font(.system(size: 28, weight: .bold).monospacedDigit())
                        .tracking(-0.7)
                        .foregroundStyle(p.accent)
                        .widgetAccentable()

                    Text(snap.nextPrayer.time, style: .relative)
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                        .lineLimit(1)

                    Text(entry.hijriDate)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(p.gold)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Rectangle()
                    .fill(p.hairline)
                    .frame(width: 0.8)
                    .padding(.vertical, 4)

                // Right Column: 5 Obligatory Prayer Schedule
                VStack(spacing: 5) {
                    ForEach(snap.todayEntries.filter(\.kind.isObligatory)) { item in
                        let isNext = (item.kind == snap.nextPrayer.kind)
                        HStack {
                            Text(item.kind.title(for: lang))
                                .font(.system(size: 11.5, weight: isNext ? .bold : .regular))
                                .foregroundStyle(isNext ? p.accent : p.secondaryInk)
                            Spacer()
                            Text(snap.formattedTime(item.time))
                                .font(.system(size: 11.5, weight: isNext ? .bold : .medium).monospacedDigit())
                                .foregroundStyle(isNext ? p.primaryInk : p.secondaryInk)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(2)
            .containerBackground(p.background, for: .widget)

        default:
            // .systemSmall
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: snap.nextPrayer.kind.systemIcon)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(p.accent)
                        .widgetAccentable()
                    Spacer()
                    Text(snap.timeZoneBadge)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.secondaryInk)
                }

                Spacer(minLength: 2)

                Text(snap.nextPrayer.kind.title(for: lang))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(p.primaryInk)

                Text(snap.formattedTime(snap.nextPrayer.time))
                    .font(.system(size: 27, weight: .bold).monospacedDigit())
                    .tracking(-0.7)
                    .foregroundStyle(p.accent)
                    .widgetAccentable()

                Text(snap.nextPrayer.time, style: .relative)
                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(p.secondaryInk)
                    .lineLimit(1)

                Text(snap.preset.cityName)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(p.secondaryInk.opacity(0.8))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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
        .description("Next prayer countdown and daily schedule.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

// MARK: - 2. Daily Qur'an Verse Widget (Verbatim Rasm Uthmani Calligraphy)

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
    @Environment(\.colorScheme) private var colorScheme
    let entry: DailyVerseEntry

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let isEN = (entry.language == .english)

        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(isEN ? "Daily Verse" : "Ayat Hari Ini")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(p.secondaryInk)
                Spacer()
                Text("QS. \(isEN ? entry.verse.referenceEN : entry.verse.referenceID)")
                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(p.accent)
                    .widgetAccentable()
            }

            Spacer(minLength: 0)

            Text(entry.verse.arabic)
                .font(.custom("AmiriQuran-Regular", size: 19))
                .foregroundStyle(p.primaryInk)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .rightToLeft)

            Text(isEN ? entry.verse.english : entry.verse.indonesian)
                .font(.system(size: 11.5))
                .foregroundStyle(p.secondaryInk)
                .lineSpacing(2)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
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
        .description("A daily reflective verse from the Al-Qur'an.")
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - 3. Last Read & Khatam Pace Widget

private struct ReadingProgressEntry: TimelineEntry {
    let date: Date
    let surahName: String
    let ayahNumber: Int
    let pageNumber: Int
    let todayPages: Int
    let dailyGoal: Int
    let allTimePages: Int
    let language: AppLanguage
}

private struct ReadingProgressProvider: TimelineProvider {
    func placeholder(in context: Context) -> ReadingProgressEntry {
        loadEntry()
    }

    func getSnapshot(in context: Context, completion: @escaping (ReadingProgressEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ReadingProgressEntry>) -> Void) {
        let entry = loadEntry()
        let next = Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadEntry() -> ReadingProgressEntry {
        let ud = AlQuranWidgetData.sharedDefaults()
        let lang = AlQuranWidgetData.currentLanguage()
        let sName = ud.string(forKey: "widget.lastSurahName") ?? "Al-Fatihah"
        let ayah = max(1, ud.integer(forKey: "widget.lastAyahNumber"))
        let page = max(1, ud.integer(forKey: "widget.lastPage"))
        let goal = max(1, ud.integer(forKey: "widget.dailyPageGoal") == 0 ? 4 : ud.integer(forKey: "widget.dailyPageGoal"))
        let today = max(0, ud.integer(forKey: "widget.readPagesTodayCount"))
        let allPages = max(0, ud.integer(forKey: "widget.readPagesAllCount"))
        return ReadingProgressEntry(
            date: Date(),
            surahName: sName,
            ayahNumber: ayah,
            pageNumber: page,
            todayPages: today,
            dailyGoal: goal,
            allTimePages: allPages,
            language: lang
        )
    }
}

private struct ReadingProgressWidgetView: View {
    @Environment(\.colorScheme) private var colorScheme
    let entry: ReadingProgressEntry

    var body: some View {
        let p = WidgetSurfacePalette(isDark: colorScheme == .dark)
        let isEN = (entry.language == .english)
        let pct = Int((min(1.0, Double(entry.allTimePages) / 604.0) * 100.0).rounded())
        let dailyFrac = min(1.0, Double(entry.todayPages) / Double(max(1, entry.dailyGoal)))

        VStack(alignment: .leading, spacing: 5) {
            HStack {
                ZStack {
                    Circle()
                        .stroke(p.hairline, lineWidth: 2.2)
                    Circle()
                        .trim(from: 0, to: max(0.08, dailyFrac))
                        .stroke(p.accent, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: 18, height: 18)
                .widgetAccentable()

                Spacer()

                Text("\(pct)%")
                    .font(.system(size: 11, weight: .bold).monospacedDigit())
                    .foregroundStyle(p.accent)
            }

            Spacer(minLength: 2)

            Text(isEN ? "Last Read" : "Terakhir Dibaca")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(p.secondaryInk)

            Text(entry.surahName)
                .font(.system(size: 16, weight: .bold))
                .tracking(-0.3)
                .foregroundStyle(p.primaryInk)
                .lineLimit(1)

            Text("\(isEN ? "Verse" : "Ayat") \(entry.ayahNumber) · \(isEN ? "p." : "hal") \(entry.pageNumber)")
                .font(.system(size: 11).monospacedDigit())
                .foregroundStyle(p.secondaryInk)
                .lineLimit(1)

            Text("\(entry.todayPages)/\(entry.dailyGoal) \(isEN ? "pg today" : "hal hari ini")")
                .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                .foregroundStyle(p.gold)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(p.background, for: .widget)
    }
}

struct AlQuranReadingWidget: Widget {
    let kind: String = "AlQuranReadingWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ReadingProgressProvider()) { entry in
            ReadingProgressWidgetView(entry: entry)
        }
        .configurationDisplayName("Reading & Khatam")
        .description("Your last read verse and daily Khatam progress.")
        .supportedFamilies([.systemSmall])
    }
}

// MARK: - Widget Bundle Entry Point

@main
struct AlQuranWidgetBundle: WidgetBundle {
    var body: some Widget {
        AlQuranPrayerWidget()
        AlQuranDailyVerseWidget()
        AlQuranReadingWidget()
    }
}

