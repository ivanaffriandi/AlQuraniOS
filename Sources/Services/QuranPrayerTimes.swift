import Foundation
import SwiftUI

// MARK: - 100% Offline Astronomical Prayer Times (Synced to Device Time Zone)

enum PrayerKind: String, CaseIterable, Identifiable, Sendable {
    case fajr
    case sunrise
    case dhuhr
    case asr
    case maghrib
    case isha

    var id: String { rawValue }

    var isObligatory: Bool {
        self != .sunrise
    }

    var systemIcon: String {
        switch self {
        case .fajr: return "sunrise"
        case .sunrise: return "sun.horizon"
        case .dhuhr: return "sun.max"
        case .asr: return "sun.min"
        case .maghrib: return "sunset"
        case .isha: return "moon.stars"
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.fajr, .indonesian): return "Subuh"
        case (.fajr, .dutch): return "Fajr"
        case (.fajr, .french): return "Fajr"
        case (.fajr, .german): return "Fajr"
        case (.fajr, .chinese): return "晨礼"
        case (.fajr, .japanese): return "ファジュル"
        case (.fajr, .english): return "Fajr"

        case (.sunrise, .indonesian): return "Terbit"
        case (.sunrise, .dutch): return "Zonsopgang"
        case (.sunrise, .french): return "Lever"
        case (.sunrise, .german): return "Sonnenaufgang"
        case (.sunrise, .chinese): return "日出"
        case (.sunrise, .japanese): return "日の出"
        case (.sunrise, .english): return "Sunrise"

        case (.dhuhr, .indonesian): return "Dzuhur"
        case (.dhuhr, .dutch): return "Dhuhr"
        case (.dhuhr, .french): return "Dhuhr"
        case (.dhuhr, .german): return "Dhuhr"
        case (.dhuhr, .chinese): return "晌礼"
        case (.dhuhr, .japanese): return "ズフル"
        case (.dhuhr, .english): return "Dhuhr"

        case (.asr, .indonesian): return "Ashar"
        case (.asr, .dutch): return "Asr"
        case (.asr, .french): return "Asr"
        case (.asr, .german): return "Asr"
        case (.asr, .chinese): return "晡礼"
        case (.asr, .japanese): return "アスル"
        case (.asr, .english): return "Asr"

        case (.maghrib, .indonesian): return "Maghrib"
        case (.maghrib, .dutch): return "Maghrib"
        case (.maghrib, .french): return "Maghrib"
        case (.maghrib, .german): return "Maghrib"
        case (.maghrib, .chinese): return "昏礼"
        case (.maghrib, .japanese): return "マグリブ"
        case (.maghrib, .english): return "Maghrib"

        case (.isha, .indonesian): return "Isya"
        case (.isha, .dutch): return "Isha"
        case (.isha, .french): return "Isha"
        case (.isha, .german): return "Isha"
        case (.isha, .chinese): return "宵礼"
        case (.isha, .japanese): return "イシャー"
        case (.isha, .english): return "Isha"
        }
    }

    func shortLabel(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.fajr, .indonesian): return "Sbh"
        case (.fajr, .dutch), (.fajr, .french), (.fajr, .german), (.fajr, .english): return "Fajr"
        case (.fajr, .chinese): return "晨礼"
        case (.fajr, .japanese): return "暁礼"

        case (.sunrise, .indonesian): return "Trb"
        case (.sunrise, .dutch): return "Zon"
        case (.sunrise, .french): return "Lev"
        case (.sunrise, .german): return "Aufg"
        case (.sunrise, .chinese): return "日出"
        case (.sunrise, .japanese): return "日出"
        case (.sunrise, .english): return "Sun"

        case (.dhuhr, .indonesian): return "Dzh"
        case (.dhuhr, .dutch), (.dhuhr, .french), (.dhuhr, .german), (.dhuhr, .english): return "Dhuhr"
        case (.dhuhr, .chinese): return "晌礼"
        case (.dhuhr, .japanese): return "昼礼"

        case (.asr, .indonesian): return "Ash"
        case (.asr, .dutch), (.asr, .french), (.asr, .german), (.asr, .english): return "Asr"
        case (.asr, .chinese): return "晡礼"
        case (.asr, .japanese): return "午礼"

        case (.maghrib, .indonesian): return "Mgh"
        case (.maghrib, .dutch), (.maghrib, .french), (.maghrib, .german), (.maghrib, .english): return "Magh"
        case (.maghrib, .chinese): return "昏礼"
        case (.maghrib, .japanese): return "夕礼"

        case (.isha, .indonesian): return "Isy"
        case (.isha, .dutch), (.isha, .french), (.isha, .german), (.isha, .english): return "Isha"
        case (.isha, .chinese): return "宵礼"
        case (.isha, .japanese): return "夜礼"
        }
    }
}

struct PrayerCalculationMethod: Equatable, Sendable {
    let name: String
    let fajrAngle: Double
    let ishaAngle: Double
    let ishaFixedMinutesAfterMaghrib: Int?

    static let kemenagRI = PrayerCalculationMethod(name: "Kemenag RI", fajrAngle: 20.0, ishaAngle: 18.0, ishaFixedMinutesAfterMaghrib: nil)
    static let muis = PrayerCalculationMethod(name: "MUIS", fajrAngle: 20.0, ishaAngle: 18.0, ishaFixedMinutesAfterMaghrib: nil)
    static let ummAlQura = PrayerCalculationMethod(name: "Umm al-Qura", fajrAngle: 18.5, ishaAngle: 0, ishaFixedMinutesAfterMaghrib: 90)
    static let mwl = PrayerCalculationMethod(name: "MWL", fajrAngle: 18.0, ishaAngle: 17.0, ishaFixedMinutesAfterMaghrib: nil)
    static let isna = PrayerCalculationMethod(name: "ISNA", fajrAngle: 15.0, ishaAngle: 15.0, ishaFixedMinutesAfterMaghrib: nil)
    static let egypt = PrayerCalculationMethod(name: "Egyptian", fajrAngle: 19.5, ishaAngle: 17.5, ishaFixedMinutesAfterMaghrib: nil)
    static let karachi = PrayerCalculationMethod(name: "Karachi", fajrAngle: 18.0, ishaAngle: 18.0, ishaFixedMinutesAfterMaghrib: nil)
}

struct PrayerCityPreset: Identifiable, Equatable, Sendable {
    let id: String
    let cityName: String
    let timeZoneID: String
    let latitude: Double
    let longitude: Double
    let method: PrayerCalculationMethod

    static let autoID = "auto"
    static let gpsID = "gps"

    private static let gpsLatKey = "alquran.gpsLatitude"
    private static let gpsLonKey = "alquran.gpsLongitude"
    private static let gpsCityKey = "alquran.gpsCityName"
    private static let gpsHasFixKey = "alquran.gpsHasFix"

    static var hasSavedGPSLocation: Bool {
        UserDefaults.standard.bool(forKey: gpsHasFixKey)
    }

    static func saveGPSLocation(latitude: Double, longitude: Double, cityName: String?) {
        let ud = UserDefaults.standard
        ud.set(latitude, forKey: gpsLatKey)
        ud.set(longitude, forKey: gpsLonKey)
        if let cityName, !cityName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            ud.set(cityName, forKey: gpsCityKey)
        }
        ud.set(true, forKey: gpsHasFixKey)
    }

    static func regionalMethod(for timeZone: TimeZone) -> PrayerCalculationMethod {
        let id = timeZone.identifier
        if id.hasPrefix("Asia/Jakarta") || id.hasPrefix("Asia/Pontianak") || id.hasPrefix("Asia/Makassar") || id.hasPrefix("Asia/Ujung_Pandang") || id.hasPrefix("Asia/Jayapura") {
            return .kemenagRI
        }
        if id == "Asia/Singapore" || id == "Asia/Kuala_Lumpur" || id == "Asia/Brunei" {
            return .muis
        }
        if id == "Asia/Riyadh" || id == "Asia/Dubai" || id == "Asia/Qatar" || id == "Asia/Kuwait" {
            return .ummAlQura
        }
        if id.hasPrefix("America/") && !id.contains("Sao_Paulo") {
            return .isna
        }
        return .mwl
    }

    static let allPresets: [PrayerCityPreset] = [
        // Indonesia (WIB / WITA / WIT)
        PrayerCityPreset(id: "jakarta", cityName: "Jakarta", timeZoneID: "Asia/Jakarta", latitude: -6.2088, longitude: 106.8456, method: .kemenagRI),
        PrayerCityPreset(id: "bandung", cityName: "Bandung", timeZoneID: "Asia/Jakarta", latitude: -6.9175, longitude: 107.6191, method: .kemenagRI),
        PrayerCityPreset(id: "surabaya", cityName: "Surabaya", timeZoneID: "Asia/Jakarta", latitude: -7.2575, longitude: 112.7521, method: .kemenagRI),
        PrayerCityPreset(id: "yogyakarta", cityName: "Yogyakarta", timeZoneID: "Asia/Jakarta", latitude: -7.7956, longitude: 110.3695, method: .kemenagRI),
        PrayerCityPreset(id: "medan", cityName: "Medan", timeZoneID: "Asia/Jakarta", latitude: 3.5952, longitude: 98.6722, method: .kemenagRI),
        PrayerCityPreset(id: "pontianak", cityName: "Pontianak", timeZoneID: "Asia/Pontianak", latitude: -0.0263, longitude: 109.3425, method: .kemenagRI),
        PrayerCityPreset(id: "makassar", cityName: "Makassar", timeZoneID: "Asia/Makassar", latitude: -5.1477, longitude: 119.4327, method: .kemenagRI),
        PrayerCityPreset(id: "denpasar", cityName: "Denpasar", timeZoneID: "Asia/Makassar", latitude: -8.6705, longitude: 115.2126, method: .kemenagRI),
        PrayerCityPreset(id: "jayapura", cityName: "Jayapura", timeZoneID: "Asia/Jayapura", latitude: -2.5916, longitude: 140.6690, method: .kemenagRI),
        // Southeast Asia
        PrayerCityPreset(id: "singapore", cityName: "Singapore", timeZoneID: "Asia/Singapore", latitude: 1.3521, longitude: 103.8198, method: .muis),
        PrayerCityPreset(id: "kuala_lumpur", cityName: "Kuala Lumpur", timeZoneID: "Asia/Kuala_Lumpur", latitude: 3.1390, longitude: 101.6869, method: .muis),
        PrayerCityPreset(id: "brunei", cityName: "Bandar Seri Begawan", timeZoneID: "Asia/Brunei", latitude: 4.9031, longitude: 114.9398, method: .muis),
        PrayerCityPreset(id: "bangkok", cityName: "Bangkok", timeZoneID: "Asia/Bangkok", latitude: 13.7563, longitude: 100.5018, method: .mwl),
        PrayerCityPreset(id: "manila", cityName: "Manila", timeZoneID: "Asia/Manila", latitude: 14.5995, longitude: 120.9842, method: .mwl),
        // Middle East & South Asia
        PrayerCityPreset(id: "makkah", cityName: "Makkah", timeZoneID: "Asia/Riyadh", latitude: 21.4225, longitude: 39.8262, method: .ummAlQura),
        PrayerCityPreset(id: "madinah", cityName: "Madinah", timeZoneID: "Asia/Riyadh", latitude: 24.4672, longitude: 39.6112, method: .ummAlQura),
        PrayerCityPreset(id: "dubai", cityName: "Dubai", timeZoneID: "Asia/Dubai", latitude: 25.2048, longitude: 55.2708, method: .ummAlQura),
        PrayerCityPreset(id: "doha", cityName: "Doha", timeZoneID: "Asia/Qatar", latitude: 25.2854, longitude: 51.5310, method: .ummAlQura),
        PrayerCityPreset(id: "kuwait", cityName: "Kuwait City", timeZoneID: "Asia/Kuwait", latitude: 29.3759, longitude: 47.9774, method: .ummAlQura),
        PrayerCityPreset(id: "cairo", cityName: "Cairo", timeZoneID: "Africa/Cairo", latitude: 30.0444, longitude: 31.2357, method: .egypt),
        PrayerCityPreset(id: "istanbul", cityName: "Istanbul", timeZoneID: "Europe/Istanbul", latitude: 41.0082, longitude: 28.9784, method: .mwl),
        PrayerCityPreset(id: "amman", cityName: "Amman", timeZoneID: "Asia/Amman", latitude: 31.9454, longitude: 35.9284, method: .mwl),
        PrayerCityPreset(id: "karachi", cityName: "Karachi", timeZoneID: "Asia/Karachi", latitude: 24.8607, longitude: 67.0011, method: .karachi),
        PrayerCityPreset(id: "dhaka", cityName: "Dhaka", timeZoneID: "Asia/Dhaka", latitude: 23.8103, longitude: 90.4125, method: .karachi),
        PrayerCityPreset(id: "mumbai", cityName: "Mumbai", timeZoneID: "Asia/Kolkata", latitude: 19.0760, longitude: 72.8777, method: .karachi),
        // East Asia & Oceania
        PrayerCityPreset(id: "tokyo", cityName: "Tokyo", timeZoneID: "Asia/Tokyo", latitude: 35.6762, longitude: 139.6503, method: .mwl),
        PrayerCityPreset(id: "seoul", cityName: "Seoul", timeZoneID: "Asia/Seoul", latitude: 37.5665, longitude: 126.9780, method: .mwl),
        PrayerCityPreset(id: "shanghai", cityName: "Shanghai", timeZoneID: "Asia/Shanghai", latitude: 31.2304, longitude: 121.4737, method: .mwl),
        PrayerCityPreset(id: "hong_kong", cityName: "Hong Kong", timeZoneID: "Asia/Hong_Kong", latitude: 22.3193, longitude: 114.1694, method: .mwl),
        PrayerCityPreset(id: "perth", cityName: "Perth", timeZoneID: "Australia/Perth", latitude: -31.9505, longitude: 115.8605, method: .mwl),
        PrayerCityPreset(id: "sydney", cityName: "Sydney", timeZoneID: "Australia/Sydney", latitude: -33.8688, longitude: 151.2093, method: .mwl),
        PrayerCityPreset(id: "melbourne", cityName: "Melbourne", timeZoneID: "Australia/Melbourne", latitude: -37.8136, longitude: 144.9631, method: .mwl),
        PrayerCityPreset(id: "auckland", cityName: "Auckland", timeZoneID: "Pacific/Auckland", latitude: -36.8485, longitude: 174.7633, method: .mwl),
        // Europe & UK
        PrayerCityPreset(id: "london", cityName: "London", timeZoneID: "Europe/London", latitude: 51.5072, longitude: -0.1276, method: .mwl),
        PrayerCityPreset(id: "paris", cityName: "Paris", timeZoneID: "Europe/Paris", latitude: 48.8566, longitude: 2.3522, method: .mwl),
        PrayerCityPreset(id: "berlin", cityName: "Berlin", timeZoneID: "Europe/Berlin", latitude: 52.5200, longitude: 13.4050, method: .mwl),
        PrayerCityPreset(id: "amsterdam", cityName: "Amsterdam", timeZoneID: "Europe/Amsterdam", latitude: 52.3676, longitude: 4.9041, method: .mwl),
        PrayerCityPreset(id: "madrid", cityName: "Madrid", timeZoneID: "Europe/Madrid", latitude: 40.4168, longitude: -3.7038, method: .mwl),
        PrayerCityPreset(id: "rome", cityName: "Rome", timeZoneID: "Europe/Rome", latitude: 41.9028, longitude: 12.4964, method: .mwl),
        PrayerCityPreset(id: "stockholm", cityName: "Stockholm", timeZoneID: "Europe/Stockholm", latitude: 59.3293, longitude: 18.0686, method: .mwl),
        // Americas & Africa
        PrayerCityPreset(id: "new_york", cityName: "New York", timeZoneID: "America/New_York", latitude: 40.7128, longitude: -74.0060, method: .isna),
        PrayerCityPreset(id: "toronto", cityName: "Toronto", timeZoneID: "America/Toronto", latitude: 43.6532, longitude: -79.3832, method: .isna),
        PrayerCityPreset(id: "chicago", cityName: "Chicago", timeZoneID: "America/Chicago", latitude: 41.8781, longitude: -87.6298, method: .isna),
        PrayerCityPreset(id: "denver", cityName: "Denver", timeZoneID: "America/Denver", latitude: 39.7392, longitude: -104.9903, method: .isna),
        PrayerCityPreset(id: "los_angeles", cityName: "Los Angeles", timeZoneID: "America/Los_Angeles", latitude: 34.0522, longitude: -118.2437, method: .isna),
        PrayerCityPreset(id: "sao_paulo", cityName: "Sao Paulo", timeZoneID: "America/Sao_Paulo", latitude: -23.5505, longitude: -46.6333, method: .mwl),
        PrayerCityPreset(id: "casablanca", cityName: "Casablanca", timeZoneID: "Africa/Casablanca", latitude: 33.5731, longitude: -7.5898, method: .mwl),
        PrayerCityPreset(id: "johannesburg", cityName: "Johannesburg", timeZoneID: "Africa/Johannesburg", latitude: -26.2041, longitude: 28.0473, method: .mwl)
    ]

    static func resolve(presetID: String, deviceTimeZone: TimeZone = .current) -> PrayerCityPreset {
        if presetID == gpsID, UserDefaults.standard.bool(forKey: gpsHasFixKey) {
            let ud = UserDefaults.standard
            let lat = ud.double(forKey: gpsLatKey)
            let lon = ud.double(forKey: gpsLonKey)
            let savedCity = ud.string(forKey: gpsCityKey) ?? "GPS"
            return PrayerCityPreset(
                id: gpsID,
                cityName: savedCity,
                timeZoneID: deviceTimeZone.identifier,
                latitude: lat,
                longitude: lon,
                method: regionalMethod(for: deviceTimeZone)
            )
        }

        if presetID != autoID, presetID != gpsID, let explicit = allPresets.first(where: { $0.id == presetID }) {
            return explicit
        }

        let id = deviceTimeZone.identifier
        // Exact timezone match (first matching preset is the primary capital/hub for that timezone).
        if let exact = allPresets.first(where: { $0.timeZoneID == id }) {
            return exact
        }
        // Handle legacy Indonesian aliases.
        if id == "Asia/Ujung_Pandang" {
            return allPresets.first { $0.id == "makassar" }!
        }

        // Match by UTC offset fallback so any obscure timezone still gets sensible local solar times.
        let seconds = deviceTimeZone.secondsFromGMT()
        let hours = Double(seconds) / 3600.0
        if seconds == 7 * 3600 { return allPresets.first { $0.id == "jakarta" }! }
        if seconds == 8 * 3600 { return allPresets.first { $0.id == "makassar" }! }
        if seconds == 9 * 3600 { return allPresets.first { $0.id == "jayapura" }! }

        let cityLabel: String = {
            if let last = id.split(separator: "/").last {
                return last.replacingOccurrences(of: "_", with: " ")
            }
            return deviceTimeZone.abbreviation() ?? "UTC"
        }()

        let sign = hours >= 0 ? "+" : ""
        let tzLabel = hours.truncatingRemainder(dividingBy: 1) == 0
            ? "\(cityLabel) (UTC\(sign)\(Int(hours)))"
            : cityLabel

        return PrayerCityPreset(
            id: autoID,
            cityName: tzLabel,
            timeZoneID: id,
            latitude: 0.0,
            longitude: max(-180.0, min(180.0, hours * 15.0)),
            method: .mwl
        )
    }

    var resolvedTimeZone: TimeZone {
        TimeZone(identifier: timeZoneID) ?? .current
    }
}

struct PrayerEntry: Identifiable, Equatable, Sendable {
    let kind: PrayerKind
    let time: Date
    var id: String { "\(kind.rawValue)-\(Int(time.timeIntervalSince1970))" }
}

struct PrayerSnapshot: Equatable, Sendable {
    let preset: PrayerCityPreset
    let todayEntries: [PrayerEntry]
    let nextPrayer: PrayerEntry
    let previousPrayer: PrayerEntry
    let remaining: TimeInterval
    let progress: Double
    let timeZoneBadge: String
    let imsakTime: Date
    let dhuhaTime: Date
    let lastThirdNightTime: Date
    let maghribTime: Date
    let fajrTime: Date
    let qiblaBearingDegrees: Double
    let distanceToMakkahKm: Int

    var sunriseTime: Date {
        todayEntries.first(where: { $0.kind == .sunrise })?.time ?? dhuhaTime.addingTimeInterval(-15 * 60)
    }

    /// True during the first 10 minutes right after an obligatory prayer time enters.
    var activeJustEnteredPrayer: PrayerEntry? {
        let elapsedSincePrev = Date().timeIntervalSince(previousPrayer.time)
        if previousPrayer.kind.isObligatory && elapsedSincePrev >= 0 && elapsedSincePrev <= 600 {
            return previousPrayer
        }
        return nil
    }

    /// True within 15 minutes before the next prayer enters.
    var isApproachingSoon: Bool {
        remaining > 0 && remaining <= 900
    }

    /// Daytime fasting progress (0.0 at Fajr -> 1.0 at Maghrib), nil after Maghrib or before Fajr.
    func fastingDayProgress(at now: Date = Date()) -> Double? {
        guard now >= fajrTime && now <= maghribTime else { return nil }
        let span = max(60, maghribTime.timeIntervalSince(fajrTime))
        return min(1.0, max(0.0, now.timeIntervalSince(fajrTime) / span))
    }

    /// Contextual Sunnah window label when currently inside Last Third (Tahajjud), Imsak, Dhuha, or Friday Jumu'ah.
    func activeSunnahWindow(at now: Date = Date(), language: AppLanguage) -> String? {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = preset.resolvedTimeZone
        let weekday = cal.component(.weekday, from: now) // 6 == Friday

        if now >= imsakTime && now < fajrTime {
            switch language {
            case .chinese: return "封斋"
            case .japanese: return "イムサック"
            default: return "Imsak"
            }
        }
        if now >= lastThirdNightTime && now < imsakTime {
            switch language {
            case .indonesian: return "Sepertiga Malam"
            case .dutch: return "Tahajjud"
            case .french: return "Tahajjud"
            case .german: return "Tahajjud"
            case .chinese: return "夜间拜（后三分之一夜）"
            case .japanese: return "タハッジュド"
            case .english: return "Tahajjud"
            }
        }
        if let dhuhr = todayEntries.first(where: { $0.kind == .dhuhr })?.time {
            if weekday == 6 && now >= dhuhaTime && now < dhuhr {
                switch language {
                case .indonesian: return "Jumat"
                case .dutch: return "Jumu'ah"
                case .french: return "Joumou'a"
                case .german: return "Jumu'ah"
                case .chinese: return "主麻聚礼"
                case .japanese: return "金曜礼拝"
                case .english: return "Jumu'ah"
                }
            }
            if now >= dhuhaTime && now < dhuhr.addingTimeInterval(-900) {
                switch language {
                case .chinese: return "杜哈拜"
                case .japanese: return "ドゥハー"
                default: return "Dhuha"
                }
            }
        }
        return nil
    }

    var qiblaCardinalLabel: String {
        let dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let idx = Int(((qiblaBearingDegrees + 22.5).truncatingRemainder(dividingBy: 360.0)) / 45.0) % 8
        return dirs[max(0, idx)]
    }

    var formattedCountdown: String {
        let total = max(0, Int(remaining.rounded(.down)))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }

    var compactCountdown: String {
        let total = max(0, Int(remaining.rounded(.down)))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%dh%02d", h, m)
        } else if m > 0 {
            return "\(m)m"
        } else {
            return "\(s)s"
        }
    }

    private static let cachedTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    func formattedTime(_ date: Date) -> String {
        Self.cachedTimeFormatter.timeZone = preset.resolvedTimeZone
        return Self.cachedTimeFormatter.string(from: date)
    }
}

enum QuranPrayerCalculator {
    static func snapshot(now: Date = Date(), presetID: String = PrayerCityPreset.autoID, deviceTimeZone: TimeZone = .current) -> PrayerSnapshot {
        let preset = PrayerCityPreset.resolve(presetID: presetID, deviceTimeZone: deviceTimeZone)
        let tz = preset.resolvedTimeZone

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz

        let todayEntries = daySchedule(for: now, preset: preset, calendar: cal)
        let yesterdayDate = cal.date(byAdding: .day, value: -1, to: now) ?? now.addingTimeInterval(-86400)
        let tomorrowDate = cal.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(86400)

        let obligatoryToday = todayEntries.filter(\.kind.isObligatory)
        let yesterdaySchedule = daySchedule(for: yesterdayDate, preset: preset, calendar: cal)
        let tomorrowSchedule = daySchedule(for: tomorrowDate, preset: preset, calendar: cal)
        let yesterdayIsha = yesterdaySchedule.first { $0.kind == .isha }
        let yesterdayMaghrib = yesterdaySchedule.first { $0.kind == .maghrib }?.time ?? now.addingTimeInterval(-43200)
        let tomorrowFajr = tomorrowSchedule.first { $0.kind == .fajr }

        let todayFajr = todayEntries.first(where: { $0.kind == .fajr })?.time ?? now
        let todaySunrise = todayEntries.first(where: { $0.kind == .sunrise })?.time ?? now
        let todayMaghrib = todayEntries.first(where: { $0.kind == .maghrib })?.time ?? now
        let nextDayFajr = tomorrowFajr?.time ?? todayFajr.addingTimeInterval(86400)

        let imsak = todayFajr.addingTimeInterval(-600) // 10 min before Fajr
        let dhuha = todaySunrise.addingTimeInterval(900) // 15 min after Sunrise

        // Last third of the night: use current pre-dawn night if before today's Fajr, otherwise tonight's Maghrib -> tomorrow's Fajr
        let lastThird: Date = {
            if now < todayFajr {
                let nightSpan = max(3600, todayFajr.timeIntervalSince(yesterdayMaghrib))
                return yesterdayMaghrib.addingTimeInterval(nightSpan * (2.0 / 3.0))
            } else {
                let nightSpan = max(3600, nextDayFajr.timeIntervalSince(todayMaghrib))
                return todayMaghrib.addingTimeInterval(nightSpan * (2.0 / 3.0))
            }
        }()

        let nextEntry: PrayerEntry
        let prevEntry: PrayerEntry

        if let upcoming = obligatoryToday.first(where: { $0.time > now }) {
            nextEntry = upcoming
            if let lastPassed = obligatoryToday.last(where: { $0.time <= now }) {
                prevEntry = lastPassed
            } else {
                prevEntry = yesterdayIsha ?? PrayerEntry(kind: .isha, time: upcoming.time.addingTimeInterval(-28800))
            }
        } else {
            nextEntry = tomorrowFajr ?? PrayerEntry(kind: .fajr, time: now.addingTimeInterval(21600))
            prevEntry = obligatoryToday.last ?? PrayerEntry(kind: .isha, time: now)
        }

        let remaining = max(0, nextEntry.time.timeIntervalSince(now))
        let totalSpan = max(60, nextEntry.time.timeIntervalSince(prevEntry.time))
        let elapsed = max(0, now.timeIntervalSince(prevEntry.time))
        let progress = min(1.0, max(0.0, elapsed / totalSpan))

        let badge = shortTimeZoneBadge(for: tz, at: now)
        let qibla = qiblaBearing(latitude: preset.latitude, longitude: preset.longitude)
        let distKm = distanceToKaabaKm(latitude: preset.latitude, longitude: preset.longitude)

        return PrayerSnapshot(
            preset: preset,
            todayEntries: todayEntries,
            nextPrayer: nextEntry,
            previousPrayer: prevEntry,
            remaining: remaining,
            progress: progress,
            timeZoneBadge: badge,
            imsakTime: imsak,
            dhuhaTime: dhuha,
            lastThirdNightTime: lastThird,
            maghribTime: todayMaghrib,
            fajrTime: todayFajr,
            qiblaBearingDegrees: qibla,
            distanceToMakkahKm: distKm
        )
    }

    /// Returns all upcoming obligatory prayer entries for the next `days` days (for local notification scheduling).
    static func upcomingPrayers(
        from now: Date = Date(),
        days: Int = 7,
        presetID: String = PrayerCityPreset.autoID,
        deviceTimeZone: TimeZone = .current
    ) -> [(entry: PrayerEntry, preset: PrayerCityPreset)] {
        let preset = PrayerCityPreset.resolve(presetID: presetID, deviceTimeZone: deviceTimeZone)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = preset.resolvedTimeZone

        var results: [(PrayerEntry, PrayerCityPreset)] = []
        for offset in 0..<max(1, days) {
            guard let targetDay = cal.date(byAdding: .day, value: offset, to: now) else { continue }
            let entries = daySchedule(for: targetDay, preset: preset, calendar: cal)
            for entry in entries where entry.kind.isObligatory && entry.time > now.addingTimeInterval(5) {
                results.append((entry, preset))
            }
        }
        return results
    }

    private static func shortTimeZoneBadge(for tz: TimeZone, at date: Date) -> String {
        switch tz.identifier {
        case "Asia/Jakarta", "Asia/Pontianak": return "WIB"
        case "Asia/Makassar", "Asia/Ujung_Pandang": return "WITA"
        case "Asia/Jayapura": return "WIT"
        default:
            if let abbr = tz.abbreviation(for: date), !abbr.isEmpty {
                return abbr
            }
            let h = tz.secondsFromGMT(for: date) / 3600
            return h >= 0 ? "GMT+\(h)" : "GMT\(h)"
        }
    }

    // Standard Jean Meeus solar position equations for offline prayer times.
    private static func daySchedule(for date: Date, preset: PrayerCityPreset, calendar: Calendar) -> [PrayerEntry] {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let year = comps.year ?? 2026
        let month = comps.month ?? 1
        let day = comps.day ?? 1
        let tz = preset.resolvedTimeZone
        let startOfDay = calendar.date(from: comps) ?? date
        let tzHours = Double(tz.secondsFromGMT(for: startOfDay)) / 3600.0

        let jd = julianDay(year: year, month: month, day: day) - preset.longitude / (15.0 * 24.0)
        let lat = preset.latitude
        let lng = preset.longitude

        let (declMid, eqTimeMid) = sunPosition(jd: jd + 0.5)
        let noonHours = fixHour(12.0 + tzHours - lng / 15.0 - eqTimeMid)

        let fajrAngle = preset.method.fajrAngle
        let sunriseAngle = 0.833
        let dhuhrHours = noonHours + (2.0 / 60.0) // +2 min safety ihtiyat

        let fajrHours = computeHour(baseNoon: noonHours, angle: fajrAngle, isAfterNoon: false, lat: lat, decl: declMid)
        let sunriseHours = computeHour(baseNoon: noonHours, angle: sunriseAngle, isAfterNoon: false, lat: lat, decl: declMid)
        let maghribHours = computeHour(baseNoon: noonHours, angle: sunriseAngle, isAfterNoon: true, lat: lat, decl: declMid) + (2.0 / 60.0)

        // Shafi'i Asr shadow factor = 1
        let asrAngle = -radiansToDegrees(atan(1.0 / (1.0 + tan(degreesToRadians(abs(lat - declMid))))))
        let asrHours = computeHour(baseNoon: noonHours, angle: asrAngle, isAfterNoon: true, lat: lat, decl: declMid) + (1.0 / 60.0)

        let ishaHours: Double
        if let fixedMins = preset.method.ishaFixedMinutesAfterMaghrib {
            ishaHours = maghribHours + Double(fixedMins) / 60.0
        } else {
            ishaHours = computeHour(baseNoon: noonHours, angle: preset.method.ishaAngle, isAfterNoon: true, lat: lat, decl: declMid) + (1.0 / 60.0)
        }

        // Round slightly for Kemenag/standard minute precision.
        let safeFajr = fajrHours - (1.0 / 60.0)

        func makeDate(_ hours: Double) -> Date {
            startOfDay.addingTimeInterval(hours * 3600.0)
        }

        return [
            PrayerEntry(kind: .fajr, time: makeDate(safeFajr)),
            PrayerEntry(kind: .sunrise, time: makeDate(sunriseHours)),
            PrayerEntry(kind: .dhuhr, time: makeDate(dhuhrHours)),
            PrayerEntry(kind: .asr, time: makeDate(asrHours)),
            PrayerEntry(kind: .maghrib, time: makeDate(maghribHours)),
            PrayerEntry(kind: .isha, time: makeDate(ishaHours))
        ]
    }

    private static func julianDay(year: Int, month: Int, day: Int) -> Double {
        var y = Double(year)
        var m = Double(month)
        let d = Double(day)
        if m <= 2 {
            y -= 1
            m += 12
        }
        let a = floor(y / 100.0)
        let b = 2.0 - a + floor(a / 4.0)
        return floor(365.25 * (y + 4716.0)) + floor(30.6001 * (m + 1.0)) + d + b - 1524.5
    }

    private static func sunPosition(jd: Double) -> (declination: Double, equationOfTimeHours: Double) {
        let d = jd - 2451545.0
        let g = fixAngle(357.529 + 0.98560028 * d)
        let q = fixAngle(280.459 + 0.98564736 * d)
        let l = fixAngle(q + 1.915 * sin(degreesToRadians(g)) + 0.020 * sin(degreesToRadians(2.0 * g)))

        let e = 23.439 - 0.00000036 * d
        let ra = radiansToDegrees(atan2(cos(degreesToRadians(e)) * sin(degreesToRadians(l)), cos(degreesToRadians(l)))) / 15.0
        var eqTime = q / 15.0 - fixHour(ra)
        if eqTime > 12.0 { eqTime -= 24.0 }
        if eqTime < -12.0 { eqTime += 24.0 }
        let decl = radiansToDegrees(asin(sin(degreesToRadians(e)) * sin(degreesToRadians(l))))
        return (decl, eqTime)
    }

    private static func computeHour(baseNoon: Double, angle: Double, isAfterNoon: Bool, lat: Double, decl: Double) -> Double {
        let num = -sin(degreesToRadians(angle)) - sin(degreesToRadians(lat)) * sin(degreesToRadians(decl))
        let den = cos(degreesToRadians(lat)) * cos(degreesToRadians(decl))
        // Clamp cosine for high-latitude summer safety so acos never returns NaN.
        let cosT = max(-0.9999, min(0.9999, num / max(0.0001, den)))
        let t = radiansToDegrees(acos(cosT)) / 15.0
        return baseNoon + (isAfterNoon ? t : -t)
    }

    private static func degreesToRadians(_ d: Double) -> Double { d * .pi / 180.0 }
    private static func radiansToDegrees(_ r: Double) -> Double { r * 180.0 / .pi }

    // Exact Great-Circle Spherical Bearing & Haversine Distance to Al-Ka'bah Al-Musharrafah (21.4225° N, 39.8262° E)
    static let kaabaLatitude: Double = 21.422487
    static let kaabaLongitude: Double = 39.826206

    static func qiblaBearing(latitude: Double, longitude: Double) -> Double {
        let lat1 = degreesToRadians(latitude)
        let lon1 = degreesToRadians(longitude)
        let lat2 = degreesToRadians(kaabaLatitude)
        let lon2 = degreesToRadians(kaabaLongitude)
        let dLon = lon2 - lon1

        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let brng = radiansToDegrees(atan2(y, x))
        return fixAngle(brng)
    }

    static func distanceToKaabaKm(latitude: Double, longitude: Double) -> Int {
        let r = 6371.0
        let dLat = degreesToRadians(kaabaLatitude - latitude)
        let dLon = degreesToRadians(kaabaLongitude - longitude)
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(degreesToRadians(latitude)) * cos(degreesToRadians(kaabaLatitude))
            * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(max(0, 1 - a)))
        return max(1, Int((r * c).rounded()))
    }

    private static func fixAngle(_ a: Double) -> Double {
        var r = a.truncatingRemainder(dividingBy: 360.0)
        if r < 0 { r += 360.0 }
        return r
    }

    private static func fixHour(_ h: Double) -> Double {
        var r = h.truncatingRemainder(dividingBy: 24.0)
        if r < 0 { r += 24.0 }
        return r
    }
}
