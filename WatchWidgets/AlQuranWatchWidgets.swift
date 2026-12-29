import WidgetKit
import SwiftUI

// Minimal shared enum for standalone watchOS WidgetKit module compilation alongside QuranPrayerTimes.swift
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
        m(l, en: "\(year) AH", id: "\(year) H")
    }

    static func juzLabel(_ l: AppLanguage, _ juz: Int) -> String {
        m(l, en: "Juz \(juz)", id: "Juz \(juz)")
    }
}

// MARK: - Dedicated Apple Watch Face Prayer Time Complications & Smart Stack Widgets
// Compatible across watchOS 10 – watchOS 26 (.accessoryCircular, .accessoryRectangular, .accessoryCorner, .accessoryInline)

struct WatchPrayerComplicationEntry: TimelineEntry {
    let date: Date
    let snapshot: PrayerSnapshot
    let language: AppLanguage
    let hijriDay: Int
    let hijriShort: String
}

struct WatchPrayerComplicationProvider: TimelineProvider {
    private static func resolveLanguage(_ raw: String) -> AppLanguage {
        AppLanguage(rawValue: raw) ?? .systemPreferred
    }

    private func makeEntry(at date: Date) -> WatchPrayerComplicationEntry {
        let sync = QuranWidgetSharedBridge.readSnapshot() ?? QuranWidgetSyncSnapshot()
        if sync.gpsHasFix {
            PrayerCityPreset.saveGPSLocation(
                latitude: sync.gpsLatitude,
                longitude: sync.gpsLongitude,
                cityName: sync.gpsCityName
            )
        }
        let lang = Self.resolveLanguage(sync.languageRaw)
        let pSnap = QuranPrayerCalculator.snapshot(
            now: date,
            presetID: sync.prayerCityPresetID,
            deviceTimeZone: .current
        )
        let hijri = QuranWidgetSharedBridge.canonicalHijriInfo(
            for: date,
            methodRaw: sync.hijriMethodRaw,
            dayOffset: sync.hijriDayOffset,
            lang: lang
        )
        return WatchPrayerComplicationEntry(
            date: date,
            snapshot: pSnap,
            language: lang,
            hijriDay: hijri.day,
            hijriShort: "\(hijri.day) \(hijri.monthName)"
        )
    }

    func placeholder(in context: Context) -> WatchPrayerComplicationEntry {
        makeEntry(at: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (WatchPrayerComplicationEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchPrayerComplicationEntry>) -> Void) {
        let now = Date()
        var entries: [WatchPrayerComplicationEntry] = [makeEntry(at: now)]
        let baseSnap = entries[0].snapshot
        for p in baseSnap.todayEntries where p.time > now {
            entries.append(makeEntry(at: p.time.addingTimeInterval(1)))
        }
        let refresh = Calendar.current.date(byAdding: .minute, value: 20, to: now) ?? now.addingTimeInterval(1200)
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }
}

struct WatchNextPrayerComplicationView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WatchPrayerComplicationEntry

    var body: some View {
        let snap = entry.snapshot
        let lang = entry.language
        let nextTitle = snap.nextPrayer.kind.title(for: lang)
        let nextTime = snap.formattedTime(snap.nextPrayer.time)
        let window = min(entry.date, snap.nextPrayer.time)...max(entry.date.addingTimeInterval(1), snap.nextPrayer.time)

        switch family {
        case .accessoryInline:
            Label("\(nextTitle) \(nextTime)", systemImage: snap.nextPrayer.kind.systemIcon)
                .containerBackground(.clear, for: .widget)

        case .accessoryCorner:
            Text(nextTime)
                .font(.system(size: 14, weight: .bold, design: .rounded).monospacedDigit())
                .widgetCurvesContent()
                .widgetLabel {
                    Gauge(value: min(1.0, max(0.0, snap.progress))) {
                        Text(nextTitle)
                    }
                }
                .widgetAccentable()
                .containerBackground(.clear, for: .widget)

        case .accessoryCircular:
            Gauge(value: min(1.0, max(0.0, snap.progress))) {
                Image(systemName: snap.nextPrayer.kind.systemIcon)
                    .font(.system(size: 10.5, weight: .semibold))
            } currentValueLabel: {
                Text(nextTime)
                    .font(.system(size: 10.5, weight: .bold, design: .rounded).monospacedDigit())
                    .minimumScaleFactor(0.72)
            }
            .gaugeStyle(.accessoryCircular)
            .widgetAccentable()
            .containerBackground(.clear, for: .widget)

        default:
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4.5) {
                    Image(systemName: snap.nextPrayer.kind.systemIcon)
                        .font(.system(size: 11, weight: .semibold))
                        .widgetAccentable()
                    Text(nextTitle)
                        .font(.system(size: 12.5, weight: .bold))
                        .widgetAccentable()
                    Spacer(minLength: 4)
                    Text(nextTime)
                        .font(.system(size: 12.5, weight: .bold, design: .rounded).monospacedDigit())
                }

                Text(timerInterval: window, countsDown: true)
                    .font(.system(size: 12, weight: .medium, design: .rounded).monospacedDigit())
                    .foregroundStyle(.secondary)

                ProgressView(value: min(1.0, max(0.0, snap.progress)))
                    .progressViewStyle(.linear)
                    .widgetAccentable()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(.clear, for: .widget)
        }
    }
}

struct WatchPrayerScheduleComplicationView: View {
    let entry: WatchPrayerComplicationEntry

    var body: some View {
        let snap = entry.snapshot
        let lang = entry.language
        let upcoming = Array(snap.todayEntries.filter { $0.kind.isObligatory && $0.time >= entry.date }.prefix(3))
        let rows = upcoming.isEmpty ? Array(snap.todayEntries.filter(\.kind.isObligatory).prefix(3)) : upcoming

        VStack(alignment: .leading, spacing: 2.5) {
            ForEach(Array(rows.enumerated()), id: \.offset) { idx, item in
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
        .containerBackground(.clear, for: .widget)
    }
}

struct AlQuranWatchNextPrayerComplication: Widget {
    let kind = "AlQuranWatchNextPrayerComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WatchPrayerComplicationProvider()) { entry in
            WatchNextPrayerComplicationView(entry: entry)
        }
        .configurationDisplayName("Waktu Sholat")
        .description("Waktu sholat berikutnya dan hitung mundur di Watch Face & Smart Stack.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryCorner, .accessoryInline])
    }
}

struct AlQuranWatchScheduleComplication: Widget {
    let kind = "AlQuranWatchScheduleComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WatchPrayerComplicationProvider()) { entry in
            WatchPrayerScheduleComplicationView(entry: entry)
        }
        .configurationDisplayName("Jadwal 3 Waktu")
        .description("Tiga jadwal waktu sholat terdekat di Watch Face Rectangular & Smart Stack.")
        .supportedFamilies([.accessoryRectangular])
    }
}
