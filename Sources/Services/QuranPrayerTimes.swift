import Foundation
import SwiftUI
import Security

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
        case (.fajr, .indonesian), (.fajr, .malay): return "Subuh"
        case (.fajr, .english): return "Fajr"

        case (.sunrise, .indonesian): return "Terbit"
        case (.sunrise, .malay): return "Syuruk"
        case (.sunrise, .english): return "Sunrise"

        case (.dhuhr, .indonesian): return "Dzuhur"
        case (.dhuhr, .malay): return "Zohor"
        case (.dhuhr, .english): return "Dhuhr"

        case (.asr, .indonesian): return "Ashar"
        case (.asr, .malay): return "Asar"
        case (.asr, .english): return "Asr"

        case (.maghrib, .indonesian), (.maghrib, .malay): return "Maghrib"
        case (.maghrib, .english): return "Maghrib"

        case (.isha, .indonesian): return "Isya"
        case (.isha, .malay): return "Isyak"
        case (.isha, .english): return "Isha"
        }
    }

    func shortLabel(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.fajr, .indonesian), (.fajr, .malay): return "Sbh"
        case (.fajr, .english): return "Fajr"

        case (.sunrise, .indonesian): return "Trb"
        case (.sunrise, .malay): return "Syr"
        case (.sunrise, .english): return "Sun"

        case (.dhuhr, .indonesian): return "Dzh"
        case (.dhuhr, .malay): return "Zhr"
        case (.dhuhr, .english): return "Dhuhr"

        case (.asr, .indonesian): return "Ash"
        case (.asr, .malay), (.asr, .english): return "Asr"

        case (.maghrib, .indonesian), (.maghrib, .malay): return "Mgh"
        case (.maghrib, .english): return "Magh"

        case (.isha, .indonesian), (.isha, .malay): return "Isy"
        case (.isha, .english): return "Isha"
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
        if let snap = QuranWidgetSharedBridge.readSnapshot(), snap.gpsHasFix {
            return true
        }
        return QuranWidgetSharedBridge.primaryDefaults.bool(forKey: gpsHasFixKey)
            || UserDefaults.standard.bool(forKey: gpsHasFixKey)
    }

    static func saveGPSLocation(latitude: Double, longitude: Double, cityName: String?) {
        let trimmedCity: String? = {
            guard let cityName else { return nil }
            let c = cityName.trimmingCharacters(in: .whitespacesAndNewlines)
            return c.isEmpty ? nil : c
        }()
        for ud in QuranWidgetSharedBridge.allDefaults {
            ud.set(latitude, forKey: gpsLatKey)
            ud.set(longitude, forKey: gpsLonKey)
            if let trimmedCity {
                ud.set(trimmedCity, forKey: gpsCityKey)
            }
            ud.set(true, forKey: gpsHasFixKey)
        }
        QuranWidgetSharedBridge.mutateSnapshot { snap in
            snap.gpsHasFix = true
            snap.gpsLatitude = latitude
            snap.gpsLongitude = longitude
            if let trimmedCity {
                snap.gpsCityName = trimmedCity
            }
        }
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
        if presetID == gpsID {
            if let snap = QuranWidgetSharedBridge.readSnapshot(), snap.gpsHasFix {
                let city = snap.gpsCityName.isEmpty ? "GPS" : snap.gpsCityName
                return PrayerCityPreset(
                    id: gpsID,
                    cityName: city,
                    timeZoneID: deviceTimeZone.identifier,
                    latitude: snap.gpsLatitude,
                    longitude: snap.gpsLongitude,
                    method: regionalMethod(for: deviceTimeZone)
                )
            }
            let ud = QuranWidgetSharedBridge.primaryDefaults
            if ud.bool(forKey: gpsHasFixKey) || UserDefaults.standard.bool(forKey: gpsHasFixKey) {
                let source = ud.bool(forKey: gpsHasFixKey) ? ud : UserDefaults.standard
                let lat = source.double(forKey: gpsLatKey)
                let lon = source.double(forKey: gpsLonKey)
                let savedCity = source.string(forKey: gpsCityKey) ?? "GPS"
                return PrayerCityPreset(
                    id: gpsID,
                    cityName: savedCity,
                    timeZoneID: deviceTimeZone.identifier,
                    latitude: lat,
                    longitude: lon,
                    method: regionalMethod(for: deviceTimeZone)
                )
            }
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

    var dhuhrTime: Date {
        todayEntries.first(where: { $0.kind == .dhuhr })?.time ?? sunriseTime.addingTimeInterval(6 * 3600)
    }

    var asrTime: Date {
        todayEntries.first(where: { $0.kind == .asr })?.time ?? maghribTime.addingTimeInterval(-2.75 * 3600)
    }

    var ishaTime: Date {
        todayEntries.first(where: { $0.kind == .isha })?.time ?? maghribTime.addingTimeInterval(75 * 60)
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
            return "Imsak"
        }
        if now >= lastThirdNightTime && now < imsakTime {
            switch language {
            case .indonesian, .malay: return "Sepertiga Malam"
            case .english: return "Tahajjud"
            }
        }
        if let dhuhr = todayEntries.first(where: { $0.kind == .dhuhr })?.time {
            if weekday == 6 && now >= dhuhaTime && now < dhuhr {
                switch language {
                case .indonesian: return "Jumat"
                case .malay: return "Jumaat"
                case .english: return "Jumu'ah"
                }
            }
            if now >= dhuhaTime && now < dhuhr.addingTimeInterval(-900) {
                return "Dhuha"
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

// MARK: - Instant Cross-Process App <-> WidgetKit Atomic Sync Bridge (Official & Sideloaded App Groups!)

// MARK: - Apple Watch Full Customization Config (Edited from iPhone App & Synced Bidirectionally!)

enum QuranWatchBackdropStyle: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case matchAppTheme = "matchApp"
    case pureWhite = "pureWhite"
    case pureOLED = "pureOLED"
    case softPink = "softPink"
    case rosePink = "rosePink"
    case crimsonDawn = "crimsonDawn"
    case amberSahara = "amberSahara"
    case emeraldRawdah = "emeraldRawdah"
    case sapphireFajr = "sapphireFajr"
    case violetLayl = "violetLayl"

    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = (try? container.decode(String.self)) ?? ""
        switch raw {
        case "warmObsidian":
            self = .amberSahara
        case "ivoryParchment":
            self = .pureWhite
        case "blushMist":
            self = .softPink
        case "roseSakina", "berryFuchsia":
            self = .rosePink
        case "tealOcean", "oliveSage":
            self = .emeraldRawdah
        case "cobaltSky":
            self = .sapphireFajr
        case "lunarMidnight":
            self = .pureOLED
        default:
            self = QuranWatchBackdropStyle(rawValue: raw) ?? .matchAppTheme
        }
    }
}

enum QuranWatchContentMode: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case arabicAndTranslation = "both"
    case arabicOnly = "arabic"
    case translationOnly = "translation"

    var id: String { rawValue }

    var nextMode: QuranWatchContentMode {
        switch self {
        case .arabicAndTranslation: return .arabicOnly
        case .arabicOnly: return .translationOnly
        case .translationOnly: return .arabicAndTranslation
        }
    }

    var modeSymbolName: String {
        switch self {
        case .arabicAndTranslation: return "rectangle.split.1x2"
        case .arabicOnly: return "text.alignright"
        case .translationOnly: return "text.alignleft"
        }
    }
}

enum QuranWatchArabicFont: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case amiri = "amiri"
    case scheherazade = "scheherazade"
    case damascus = "damascus"

    var id: String { rawValue }

    var displayTitle: String {
        switch self {
        case .amiri: return "Amiri"
        case .scheherazade: return "Scheherazade"
        case .damascus: return "Damascus"
        }
    }
}

struct QuranWatchCustomizationConfig: Codable, Equatable, Hashable, Sendable {
    static let defaultAdhanPrayers: [String] = ["fajr", "dhuhr", "asr", "maghrib", "isha"]

    var backdropStyle: QuranWatchBackdropStyle = .matchAppTheme
    var contentMode: QuranWatchContentMode = .arabicAndTranslation
    var arabicFont: QuranWatchArabicFont = .amiri
    var arabicFontSize: Double = 21.0
    var translationFontSize: Double = 12.5
    var showTransliteration: Bool = false
    var showBismillahHeader: Bool = true

    var adhanNotificationsEnabled: Bool = true
    var adhanEnabledPrayers: [String] = Self.defaultAdhanPrayers
    var crownHapticsEnabled: Bool = true

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.backdropStyle = (try? c.decodeIfPresent(QuranWatchBackdropStyle.self, forKey: .backdropStyle)) ?? .matchAppTheme
        self.contentMode = (try? c.decodeIfPresent(QuranWatchContentMode.self, forKey: .contentMode)) ?? .arabicAndTranslation
        self.arabicFont = (try? c.decodeIfPresent(QuranWatchArabicFont.self, forKey: .arabicFont)) ?? .amiri
        self.arabicFontSize = min(30.0, max(17.0, (try? c.decodeIfPresent(Double.self, forKey: .arabicFontSize)) ?? 21.0))
        self.translationFontSize = min(16.5, max(10.5, (try? c.decodeIfPresent(Double.self, forKey: .translationFontSize)) ?? 12.5))
        self.showTransliteration = (try? c.decodeIfPresent(Bool.self, forKey: .showTransliteration)) ?? false
        self.showBismillahHeader = (try? c.decodeIfPresent(Bool.self, forKey: .showBismillahHeader)) ?? true
        self.adhanNotificationsEnabled = (try? c.decodeIfPresent(Bool.self, forKey: .adhanNotificationsEnabled)) ?? true
        self.adhanEnabledPrayers = (try? c.decodeIfPresent([String].self, forKey: .adhanEnabledPrayers)) ?? Self.defaultAdhanPrayers
        self.crownHapticsEnabled = (try? c.decodeIfPresent(Bool.self, forKey: .crownHapticsEnabled)) ?? true
    }

    func isPrayerAdhanEnabled(_ rawPrayer: String) -> Bool {
        adhanNotificationsEnabled && adhanEnabledPrayers.contains(rawPrayer)
    }
}

struct QuranWidgetSyncSnapshot: Codable, Sendable {
    var updatedAt: Double = Date().timeIntervalSince1970
    var languageRaw: String = "en"
    var themeRaw: String = "cobalt"
    var appearanceRaw: String = "system"
    var prayerCityPresetID: String = PrayerCityPreset.autoID
    var gpsHasFix: Bool = false
    var gpsLatitude: Double = 0
    var gpsLongitude: Double = 0
    var gpsCityName: String = "GPS"

    var hijriMethodRaw: String = "kemenagMabims"
    var hijriDayOffset: Int = 0
    var isRamadan: Bool = false
    var hijriDay: Int = 1

    var dailyPageGoal: Int = 4
    var readPagesTodayCount: Int = 0
    var readPagesAllCount: Int = 0
    var streakDays: Int = 0
    var isTodayStreakActive: Bool = false
    var todayHabitsDone: Int = 0

    var lastSurahNumber: Int = 1
    var lastAyahNumber: Int = 1
    var lastPage: Int = 1
    var lastJuz: Int = 1
    var lastSurahName: String = "Al-Fatihah"
    var lastSurahArabic: String = "الفاتحة"

    var qadhaTarget: Int = 0
    var qadhaCompleted: Int = 0
    var qadhaRemaining: Int = 0

    var tasbihCount: Int = 0
    var tasbihCycle: Int = 33
    var tasbihPhraseIdx: Int = 0

    var completedPrayersDate: String = ""
    var completedPrayers: [String] = []
    var fastedToday: Bool = false

    var adhkarDate: String = ""
    var adhkarIdx: Int = 0
    var adhkarCount: Int = 0
    var verseOffset: Int = 0

    // Interactive Widget -> App Mutation Flags
    var tasbihDirty: Bool = false
    var tasbihPhraseDirty: Bool = false
    var prayersDirty: Bool = false
    var fastingDirty: Bool = false
    var adhkarDirty: Bool = false
    var pendingExtraPages: Int = 0

    // Full Apple Watch Customization Preferences (Optional for 100% backward-compatible Codable synthesis)
    var watchConfig: QuranWatchCustomizationConfig? = nil
}

enum QuranWidgetSharedBridge {
    static let canonicalSuiteName = "group.com.ivanaffriandi.alquran"
    private static let snapshotFileName = "alquran-widget-sync-v3.json"
    private static let legacySnapshotFileName = "alquran-widget-sync-v2.json"
    private static let snapshotDefaultsBlobKey = "widget.snapshotJSON.v3"
    private static let keychainService = "com.ivanaffriandi.alquran.widgetsync.v3"
    private static let keychainAccount = "snapshot"
    private static let keychainTeamProbeService = "com.ivanaffriandi.alquran.teamprobe.v1"
    private static let fileLock = NSLock()

    /// Strips `.widgets` regardless of whether a signer (Sideloadly / AltStore / SideStore / Feather) appended a team hash AFTER `.widgets` (`com.ivanaffriandi.alquran.widgets.<HASH>` -> `com.ivanaffriandi.alquran.<HASH>`).
    private static func normalizeHostBundleID(_ bid: String) -> String {
        if bid.contains(".widgets.") {
            return bid.replacingOccurrences(of: ".widgets.", with: ".")
        }
        if bid.hasSuffix(".widgets") {
            return String(bid.dropLast(".widgets".count))
        }
        return bid
    }

    private struct ProvisioningMetadata {
        var appGroups: [String] = []
        var keychainGroups: [String] = []
        var teamPrefixes: [String] = []
        var appIdentifiers: [String] = []
    }

    /// Parses `embedded.mobileprovision` from both the current bundle and (when running inside `PlugIns/AlQuranWidgets.appex`) the parent `AlQuran.app` bundle.
    private static let provisioningMetadata: ProvisioningMetadata = {
        var meta = ProvisioningMetadata()
        var candidateBundles: [URL] = [Bundle.main.bundleURL]
        let mainURL = Bundle.main.bundleURL
        if mainURL.pathExtension == "appex" {
            let parentAppURL = mainURL.deletingLastPathComponent().deletingLastPathComponent()
            if parentAppURL.pathExtension == "app" {
                candidateBundles.append(parentAppURL)
            }
        }

        let startMarker = Data("<plist".utf8)
        let endMarker = Data("</plist>".utf8)

        for bundleURL in candidateBundles {
            let provURL = bundleURL.appendingPathComponent("embedded.mobileprovision", isDirectory: false)
            guard let raw = try? Data(contentsOf: provURL),
                  let sRange = raw.range(of: startMarker),
                  let eRange = raw.range(of: endMarker, in: sRange.lowerBound..<raw.endIndex) else {
                continue
            }
            let plistData = raw.subdata(in: sRange.lowerBound..<eRange.upperBound)
            guard let dict = (try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil)) as? [String: Any] else {
                continue
            }
            if let prefixes = dict["ApplicationIdentifierPrefix"] as? [String] {
                for p in prefixes where !p.isEmpty && !meta.teamPrefixes.contains(p) {
                    meta.teamPrefixes.append(p)
                }
            }
            if let teams = dict["TeamIdentifier"] as? [String] {
                for t in teams where !t.isEmpty && !meta.teamPrefixes.contains(t) {
                    meta.teamPrefixes.append(t)
                }
            }
            if let ent = dict["Entitlements"] as? [String: Any] {
                if let groups = ent["com.apple.security.application-groups"] as? [String] {
                    for g in groups where !g.isEmpty && !meta.appGroups.contains(g) {
                        meta.appGroups.append(g)
                    }
                }
                if let kcGroups = ent["keychain-access-groups"] as? [String] {
                    for kg in kcGroups where !kg.isEmpty && !meta.keychainGroups.contains(kg) {
                        meta.keychainGroups.append(kg)
                    }
                }
                if let appID = ent["application-identifier"] as? String, !appID.isEmpty {
                    let cleanAppID = normalizeHostBundleID(appID)
                    if !meta.appIdentifiers.contains(cleanAppID) {
                        meta.appIdentifiers.append(cleanAppID)
                    }
                    if let dot = appID.firstIndex(of: ".") {
                        let prefix = String(appID[..<dot])
                        if !prefix.isEmpty && !meta.teamPrefixes.contains(prefix) {
                            meta.teamPrefixes.append(prefix)
                        }
                    }
                }
            }
        }
        return meta
    }()

    /// Dynamically discovers the kernel-assigned Team Identifier prefix via Keychain attribute reflection if `embedded.mobileprovision` is absent (e.g. Simulator / dev builds).
    private static let discoveredTeamPrefixes: [String] = {
        var prefixes = provisioningMetadata.teamPrefixes
        if prefixes.isEmpty {
            let probeQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: keychainTeamProbeService,
                kSecAttrAccount as String: "probe",
                kSecReturnAttributes as String: true,
                kSecMatchLimit as String: kSecMatchLimitOne
            ]
            var item: CFTypeRef?
            var status = SecItemCopyMatching(probeQuery as CFDictionary, &item)
            if status == errSecItemNotFound {
                let addQuery: [String: Any] = [
                    kSecClass as String: kSecClassGenericPassword,
                    kSecAttrService as String: keychainTeamProbeService,
                    kSecAttrAccount as String: "probe",
                    kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
                    kSecValueData as String: Data([1]),
                    kSecReturnAttributes as String: true
                ]
                status = SecItemAdd(addQuery as CFDictionary, &item)
            }
            if status == errSecSuccess,
               let attrs = item as? [String: Any],
               let ag = attrs[kSecAttrAccessGroup as String] as? String,
               let dot = ag.firstIndex(of: ".") {
                let prefix = String(ag[..<dot])
                if !prefix.isEmpty && !prefixes.contains(prefix) {
                    prefixes.append(prefix)
                }
            }
        }
        return prefixes
    }()

    /// Ordered candidate shared Keychain Access Groups valid across BOTH `AlQuran.app` and `AlQuranWidgets.appex` (works even when Sideloadly strips all App Groups!).
    private static let candidateKeychainAccessGroups: [String?] = {
        var groups: [String] = []
        let hostBID: String = {
            if let bid = Bundle.main.bundleIdentifier, !bid.isEmpty {
                return normalizeHostBundleID(bid)
            }
            return "com.ivanaffriandi.alquran"
        }()

        for explicit in provisioningMetadata.keychainGroups where !explicit.hasSuffix(".*") && !explicit.contains("$(") {
            let normalized = normalizeHostBundleID(explicit)
            if !groups.contains(normalized) { groups.append(normalized) }
            if !groups.contains(explicit) { groups.append(explicit) }
        }

        for prefix in discoveredTeamPrefixes {
            let candidates = [
                "\(prefix).com.ivanaffriandi.alquran.shared",
                "\(prefix).com.ivanaffriandi.alquran",
                "\(prefix).\(hostBID)"
            ]
            for c in candidates where !groups.contains(c) {
                groups.append(c)
            }
        }

        for appID in provisioningMetadata.appIdentifiers where !groups.contains(appID) {
            groups.append(appID)
        }

        var result: [String?] = groups.map { Optional($0) }
        result.append(nil) // Process-default keychain fallback
        return result
    }()

    /// Discovers provisioned App Groups, Sideloadly middle/suffix `.widgets.<HASH>` normalized App Groups, and the canonical App Group ID.
    static let candidateSuiteNames: [String] = {
        var list: [String] = []
        for g in provisioningMetadata.appGroups where !list.contains(g) {
            list.append(g)
        }
        if let bid = Bundle.main.bundleIdentifier, !bid.isEmpty {
            let hostID = normalizeHostBundleID(bid)
            let dynamicSuite = "group.\(hostID)"
            if !list.contains(dynamicSuite) {
                list.append(dynamicSuite)
            }
            for prefix in discoveredTeamPrefixes {
                let teamSuite = "group.\(prefix).\(hostID)"
                if !list.contains(teamSuite) {
                    list.append(teamSuite)
                }
            }
        }
        if !list.contains(canonicalSuiteName) {
            list.append(canonicalSuiteName)
        }
        return list
    }()

    static let activeGroupContainerURLs: [URL] = {
        let fm = FileManager.default
        var urls: [URL] = []
        for suite in candidateSuiteNames {
            if let url = fm.containerURL(forSecurityApplicationGroupIdentifier: suite),
               !urls.contains(url) {
                urls.append(url)
            }
        }
        return urls
    }()

    static var activeGroupContainerURL: URL? {
        activeGroupContainerURLs.first
    }

    static let activeSuiteName: String = {
        let fm = FileManager.default
        for suite in candidateSuiteNames {
            if fm.containerURL(forSecurityApplicationGroupIdentifier: suite) != nil {
                return suite
            }
        }
        return candidateSuiteNames.first ?? canonicalSuiteName
    }()

    static var primaryDefaults: UserDefaults {
        for suite in candidateSuiteNames {
            if let ud = UserDefaults(suiteName: suite) {
                return ud
            }
        }
        return .standard
    }

    static var allDefaults: [UserDefaults] {
        var result: [UserDefaults] = []
        for suite in candidateSuiteNames {
            if let ud = UserDefaults(suiteName: suite) {
                result.append(ud)
            }
        }
        result.append(.standard)
        return result
    }

    private static var snapshotFileURLs: [URL] {
        var urls: [URL] = []
        for container in activeGroupContainerURLs {
            let dir = container.appendingPathComponent("Library/Application Support", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            urls.append(dir.appendingPathComponent(snapshotFileName, isDirectory: false))
        }
        return urls
    }

    private static func readKeychainSnapshots() -> [QuranWidgetSyncSnapshot] {
        var found: [QuranWidgetSyncSnapshot] = []
        let decoder = JSONDecoder()
        for accessGroup in candidateKeychainAccessGroups {
            var query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: keychainService,
                kSecAttrAccount as String: keychainAccount,
                kSecReturnData as String: true,
                kSecMatchLimit as String: kSecMatchLimitOne
            ]
            if let ag = accessGroup {
                query[kSecAttrAccessGroup as String] = ag
            }
            var item: CFTypeRef?
            let status = SecItemCopyMatching(query as CFDictionary, &item)
            if status == errSecSuccess,
               let data = item as? Data,
               let snap = try? decoder.decode(QuranWidgetSyncSnapshot.self, from: data) {
                found.append(snap)
            }
        }
        return found
    }

    private static func writeKeychainSnapshot(_ encoded: Data) {
        for accessGroup in candidateKeychainAccessGroups {
            var query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: keychainService,
                kSecAttrAccount as String: keychainAccount
            ]
            if let ag = accessGroup {
                query[kSecAttrAccessGroup as String] = ag
            }
            let attrsToUpdate: [String: Any] = [
                kSecValueData as String: encoded,
                kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
            ]
            let updateStatus = SecItemUpdate(query as CFDictionary, attrsToUpdate as CFDictionary)
            if updateStatus == errSecItemNotFound {
                var addQuery = query
                addQuery[kSecValueData as String] = encoded
                addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
                _ = SecItemAdd(addQuery as CFDictionary, nil)
            }
        }
    }

    static func todayKey(for date: Date = Date()) -> String {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    private static func decodeLegacyDefaults(_ ud: UserDefaults) -> QuranWidgetSyncSnapshot? {
        guard ud.object(forKey: "widget.language") != nil
            || ud.object(forKey: "widget.themeRaw") != nil
            || ud.object(forKey: "widget.streakDays") != nil else {
            return nil
        }
        var snap = QuranWidgetSyncSnapshot()
        snap.updatedAt = ud.double(forKey: "widget.updatedAt")
        snap.languageRaw = ud.string(forKey: "widget.language") ?? "en"
        snap.themeRaw = ud.string(forKey: "widget.themeRaw") ?? "cobalt"
        snap.appearanceRaw = ud.string(forKey: "widget.appearanceRaw") ?? "system"
        snap.prayerCityPresetID = ud.string(forKey: "widget.prayerCityPresetID") ?? PrayerCityPreset.autoID
        snap.gpsHasFix = ud.bool(forKey: "alquran.gpsHasFix")
        snap.gpsLatitude = ud.double(forKey: "alquran.gpsLatitude")
        snap.gpsLongitude = ud.double(forKey: "alquran.gpsLongitude")
        snap.gpsCityName = ud.string(forKey: "alquran.gpsCityName") ?? "GPS"
        snap.hijriMethodRaw = ud.string(forKey: "widget.hijriMethod") ?? "kemenagMabims"
        snap.hijriDayOffset = ud.integer(forKey: "widget.hijriDayOffset")
        snap.isRamadan = ud.bool(forKey: "widget.isRamadan")
        snap.hijriDay = max(1, ud.integer(forKey: "widget.hijriDay"))
        let goal = ud.integer(forKey: "widget.dailyPageGoal")
        snap.dailyPageGoal = goal > 0 ? goal : 4
        snap.readPagesTodayCount = max(0, ud.integer(forKey: "widget.readPagesTodayCount"))
        snap.readPagesAllCount = max(0, ud.integer(forKey: "widget.readPagesAllCount"))
        snap.streakDays = max(0, ud.integer(forKey: "widget.streakDays"))
        snap.isTodayStreakActive = ud.bool(forKey: "widget.isTodayStreakActive")
        snap.todayHabitsDone = max(0, ud.integer(forKey: "widget.todayHabitsDone"))
        let sNum = max(1, min(114, ud.integer(forKey: "widget.lastSurahNumber") == 0 ? 1 : ud.integer(forKey: "widget.lastSurahNumber")))
        let canonical = canonicalSurahNames(for: sNum)
        snap.lastSurahNumber = sNum
        snap.lastAyahNumber = max(1, ud.integer(forKey: "widget.lastAyahNumber"))
        snap.lastPage = max(1, ud.integer(forKey: "widget.lastPage"))
        snap.lastJuz = max(1, ud.integer(forKey: "widget.lastJuz"))
        snap.lastSurahName = ud.string(forKey: "widget.lastSurahName") ?? canonical.latin
        snap.lastSurahArabic = ud.string(forKey: "widget.lastSurahArabic") ?? canonical.arabic
        snap.qadhaTarget = max(0, ud.integer(forKey: "widget.qadhaTarget"))
        snap.qadhaCompleted = max(0, ud.integer(forKey: "widget.qadhaCompleted"))
        snap.qadhaRemaining = max(0, ud.integer(forKey: "widget.qadhaRemaining"))
        snap.tasbihCount = max(0, ud.integer(forKey: "widget.tasbihCount"))
        let cyc = ud.integer(forKey: "widget.tasbihCycle")
        snap.tasbihCycle = [33, 99].contains(cyc) ? cyc : 33
        snap.tasbihPhraseIdx = max(0, ud.integer(forKey: "widget.tasbihPhraseIdx"))
        snap.completedPrayersDate = ud.string(forKey: "widget.completedPrayersDate") ?? ""
        snap.completedPrayers = (ud.array(forKey: "widget.completedPrayers") as? [String]) ?? []
        snap.fastedToday = ud.bool(forKey: "widget.fastedToday")
        snap.adhkarDate = ud.string(forKey: "widget.adhkarDate") ?? ""
        snap.adhkarIdx = max(0, ud.integer(forKey: "widget.adhkarIdx"))
        snap.adhkarCount = max(0, ud.integer(forKey: "widget.adhkarCount"))
        snap.verseOffset = ud.integer(forKey: "widget.verseOffset")
        snap.tasbihDirty = ud.bool(forKey: "widget.tasbihDirty")
        snap.tasbihPhraseDirty = ud.bool(forKey: "widget.tasbihPhraseDirty")
        snap.prayersDirty = ud.bool(forKey: "widget.prayersDirty")
        snap.fastingDirty = ud.bool(forKey: "widget.fastingDirty")
        snap.adhkarDirty = ud.bool(forKey: "widget.adhkarDirty")
        snap.pendingExtraPages = max(0, ud.integer(forKey: "widget.pendingExtraPages"))
        return snap
    }

    static func readSnapshot() -> QuranWidgetSyncSnapshot? {
        fileLock.lock()
        defer { fileLock.unlock() }

        let decoder = JSONDecoder()
        var candidates: [QuranWidgetSyncSnapshot] = []

        // Channel 1: Provisioned / Sideload-Normalized App Group Container Files (v3 + legacy v2)
        for container in activeGroupContainerURLs {
            let dir = container.appendingPathComponent("Library/Application Support", isDirectory: true)
            for fname in [snapshotFileName, legacySnapshotFileName] {
                let url = dir.appendingPathComponent(fname, isDirectory: false)
                if let data = try? Data(contentsOf: url),
                   let decoded = try? decoder.decode(QuranWidgetSyncSnapshot.self, from: data) {
                    candidates.append(decoded)
                }
            }
        }

        // Channel 2: Shared Team Keychain (Works across App & Widget Extension EVEN when Sideloadly strips App Groups!)
        candidates.append(contentsOf: readKeychainSnapshots())

        // Channel 3: Shared & Standard UserDefaults (JSON blob + individual mirrored keys)
        for ud in allDefaults {
            if let blob = ud.data(forKey: snapshotDefaultsBlobKey),
               let decoded = try? decoder.decode(QuranWidgetSyncSnapshot.self, from: blob) {
                candidates.append(decoded)
            } else if let legacy = decodeLegacyDefaults(ud) {
                candidates.append(legacy)
            }
        }

        guard !candidates.isEmpty else { return nil }

        // Select the freshest snapshot across all IPC channels; preserve highest valid streak across near-simultaneous snapshots
        let best = candidates.max { a, b in
            if abs(a.updatedAt - b.updatedAt) > 1.5 {
                return a.updatedAt < b.updatedAt
            }
            return a.streakDays < b.streakDays
        }
        guard var winner = best else { return nil }
        let maxRecentStreak = candidates
            .filter { winner.updatedAt - $0.updatedAt < 86400 }
            .map(\.streakDays)
            .max() ?? winner.streakDays
        if winner.streakDays == 0 && maxRecentStreak > 0 {
            winner.streakDays = maxRecentStreak
        }
        return winner
    }

    static func writeSnapshot(_ snapshot: QuranWidgetSyncSnapshot) {
        var snap = snapshot
        snap.updatedAt = Date().timeIntervalSince1970
        guard let encoded = try? JSONEncoder().encode(snap) else { return }

        fileLock.lock()
        // Channel 1: Write atomically to all reachable App Group container files
        for url in snapshotFileURLs {
            try? encoded.write(to: url, options: .atomic)
        }
        // Channel 2: Write atomically to Shared Team Keychain (survives App Group stripping in Sideloadly!)
        writeKeychainSnapshot(encoded)
        fileLock.unlock()

        // Channel 3: Mirror JSON blob + individual keys into all UserDefaults suites
        for ud in allDefaults {
            ud.set(encoded, forKey: snapshotDefaultsBlobKey)
            ud.set(snap.updatedAt, forKey: "widget.updatedAt")
            ud.set(snap.languageRaw, forKey: "widget.language")
            ud.set(snap.themeRaw, forKey: "widget.themeRaw")
            ud.set(snap.appearanceRaw, forKey: "widget.appearanceRaw")
            ud.set(snap.prayerCityPresetID, forKey: "widget.prayerCityPresetID")
            if snap.gpsHasFix {
                ud.set(true, forKey: "alquran.gpsHasFix")
                ud.set(snap.gpsLatitude, forKey: "alquran.gpsLatitude")
                ud.set(snap.gpsLongitude, forKey: "alquran.gpsLongitude")
                ud.set(snap.gpsCityName, forKey: "alquran.gpsCityName")
            }
            ud.set(snap.hijriMethodRaw, forKey: "widget.hijriMethod")
            ud.set(snap.hijriDayOffset, forKey: "widget.hijriDayOffset")
            ud.set(snap.isRamadan, forKey: "widget.isRamadan")
            ud.set(snap.hijriDay, forKey: "widget.hijriDay")
            ud.set(snap.dailyPageGoal, forKey: "widget.dailyPageGoal")
            ud.set(snap.readPagesTodayCount, forKey: "widget.readPagesTodayCount")
            ud.set(snap.readPagesAllCount, forKey: "widget.readPagesAllCount")
            ud.set(snap.streakDays, forKey: "widget.streakDays")
            ud.set(snap.isTodayStreakActive, forKey: "widget.isTodayStreakActive")
            ud.set(snap.todayHabitsDone, forKey: "widget.todayHabitsDone")
            ud.set(snap.lastSurahNumber, forKey: "widget.lastSurahNumber")
            ud.set(snap.lastAyahNumber, forKey: "widget.lastAyahNumber")
            ud.set(snap.lastPage, forKey: "widget.lastPage")
            ud.set(snap.lastJuz, forKey: "widget.lastJuz")
            ud.set(snap.lastSurahName, forKey: "widget.lastSurahName")
            ud.set(snap.lastSurahArabic, forKey: "widget.lastSurahArabic")
            ud.set(snap.qadhaTarget, forKey: "widget.qadhaTarget")
            ud.set(snap.qadhaCompleted, forKey: "widget.qadhaCompleted")
            ud.set(snap.qadhaRemaining, forKey: "widget.qadhaRemaining")
            ud.set(snap.tasbihCount, forKey: "widget.tasbihCount")
            ud.set(snap.tasbihCycle, forKey: "widget.tasbihCycle")
            ud.set(snap.tasbihPhraseIdx, forKey: "widget.tasbihPhraseIdx")
            ud.set(snap.completedPrayersDate, forKey: "widget.completedPrayersDate")
            ud.set(snap.completedPrayers, forKey: "widget.completedPrayers")
            ud.set(snap.fastedToday, forKey: "widget.fastedToday")
            ud.set(snap.adhkarDate, forKey: "widget.adhkarDate")
            ud.set(snap.adhkarIdx, forKey: "widget.adhkarIdx")
            ud.set(snap.adhkarCount, forKey: "widget.adhkarCount")
            ud.set(snap.verseOffset, forKey: "widget.verseOffset")
            ud.set(snap.tasbihDirty, forKey: "widget.tasbihDirty")
            ud.set(snap.tasbihPhraseDirty, forKey: "widget.tasbihPhraseDirty")
            ud.set(snap.prayersDirty, forKey: "widget.prayersDirty")
            ud.set(snap.fastingDirty, forKey: "widget.fastingDirty")
            ud.set(snap.adhkarDirty, forKey: "widget.adhkarDirty")
            ud.set(snap.pendingExtraPages, forKey: "widget.pendingExtraPages")
        }
    }

    @discardableResult
    static func mutateSnapshot(_ transform: (inout QuranWidgetSyncSnapshot) -> Void) -> QuranWidgetSyncSnapshot {
        var current = readSnapshot() ?? QuranWidgetSyncSnapshot()
        transform(&current)
        writeSnapshot(current)
        return current
    }

    /// Canonical 114-Surah Transliterated & Arabic Names so `lastRead.surahNumber` ALWAYS resolves 100% accurately without stale cache!
    private static let surahTable: [(latin: String, arabic: String)] = [
        ("Al-Fatihah", "الفاتحة"), ("Al-Baqarah", "البقرة"), ("Ali 'Imran", "آل عمران"), ("An-Nisa'", "النساء"), ("Al-Ma'idah", "المائدة"),
        ("Al-An'am", "الأنعام"), ("Al-A'raf", "الأعراف"), ("Al-Anfal", "الأنفال"), ("At-Tawbah", "التوبة"), ("Yunus", "يونس"),
        ("Hud", "هود"), ("Yusuf", "يوسف"), ("Ar-Ra'd", "الرعد"), ("Ibrahim", "إبراهيم"), ("Al-Hijr", "الحجر"),
        ("An-Nahl", "النحل"), ("Al-Isra'", "الإسراء"), ("Al-Kahf", "الكهف"), ("Maryam", "مريم"), ("Ta-Ha", "طه"),
        ("Al-Anbiya'", "الأنبياء"), ("Al-Hajj", "الحج"), ("Al-Mu'minun", "المؤمنون"), ("An-Nur", "النور"), ("Al-Furqan", "الفرقان"),
        ("Ash-Shu'ara'", "الشعراء"), ("An-Naml", "النمل"), ("Al-Qasas", "القصص"), ("Al-'Ankabut", "العنكبوت"), ("Ar-Rum", "الروم"),
        ("Luqman", "لقمان"), ("As-Sajdah", "السجدة"), ("Al-Ahzab", "الأحزاب"), ("Saba'", "سبأ"), ("Fatir", "فاطر"),
        ("Ya-Sin", "يس"), ("As-Saffat", "الصافات"), ("Sad", "ص"), ("Az-Zumar", "الزمر"), ("Ghafir", "غافر"),
        ("Fussilat", "فصلت"), ("Ash-Shura", "الشورى"), ("Az-Zukhruf", "الزخرف"), ("Ad-Dukhan", "الدخان"), ("Al-Jathiyah", "الجاثية"),
        ("Al-Ahqaf", "الأحقاف"), ("Muhammad", "محمد"), ("Al-Fath", "الفتح"), ("Al-Hujurat", "الحجرات"), ("Qaf", "ق"),
        ("Adh-Dhariyat", "الذاريات"), ("At-Tur", "الطور"), ("An-Najm", "النجم"), ("Al-Qamar", "القمر"), ("Ar-Rahman", "الرحمن"),
        ("Al-Waqi'ah", "الواقعة"), ("Al-Hadid", "حديد"), ("Al-Mujadila", "المجادلة"), ("Al-Hashr", "الحشر"), ("Al-Mumtahanah", "الممتحنة"),
        ("As-Saff", "الصف"), ("Al-Jumu'ah", "الجمعة"), ("Al-Munafiqun", "المنافقون"), ("At-Taghabun", "التغابن"), ("At-Talaq", "الطلاق"),
        ("At-Tahrim", "التحريم"), ("Al-Mulk", "الملك"), ("Al-Qalam", "القلم"), ("Al-Haqqah", "الحاقة"), ("Al-Ma'arij", "المعارج"),
        ("Nuh", "نوح"), ("Al-Jinn", "الجن"), ("Al-Muzzammil", "المزمل"), ("Al-Muddaththir", "المدثر"), ("Al-Qiyamah", "القيامة"),
        ("Al-Insan", "الإنسان"), ("Al-Mursalat", "المرسلات"), ("An-Naba'", "النبأ"), ("An-Nazi'at", "النازعات"), ("'Abasa", "عبس"),
        ("At-Takwir", "التكوير"), ("Al-Infitar", "الانفطار"), ("Al-Mutaffifin", "المطففين"), ("Al-Inshiqaq", "الانشقاق"), ("Al-Buruj", "البروج"),
        ("At-Tariq", "الطارق"), ("Al-A'la", "الأعلى"), ("Al-Ghashiyah", "الغاشية"), ("Al-Fajr", "الفجر"), ("Al-Balad", "البلد"),
        ("Ash-Shams", "الشمس"), ("Al-Layl", "الليل"), ("Ad-Duha", "الضحى"), ("Ash-Sharh", "الشرح"), ("At-Tin", "التين"),
        ("Al-'Alaq", "العلق"), ("Al-Qadr", "القدر"), ("Al-Bayyinah", "البينة"), ("Az-Zalzalah", "الزلزلة"), ("Al-'Adiyat", "العاديات"),
        ("Al-Qari'ah", "القارعة"), ("At-Takathur", "التكاثر"), ("Al-'Asr", "العصر"), ("Al-Humazah", "الهمزة"), ("Al-Fil", "الفيل"),
        ("Quraysh", "قريش"), ("Al-Ma'un", "الماعون"), ("Al-Kawthar", "الكوثر"), ("Al-Kafirun", "الكافرون"), ("An-Nasr", "النصر"),
        ("Al-Masad", "المسد"), ("Al-Ikhlas", "الإخلاص"), ("Al-Falaq", "الفلق"), ("An-Nas", "الناس")
    ]

    static func canonicalSurahNames(for surahNumber: Int) -> (latin: String, arabic: String) {
        let idx = max(1, min(114, surahNumber)) - 1
        return surahTable[idx]
    }

    /// Exact Noon-Anchored Hijri Date & Canonical 7-Language Month Names (100% identical to `QuranStore`!).
    static func canonicalHijriInfo(
        for date: Date,
        methodRaw: String,
        dayOffset: Int,
        lang: AppLanguage
    ) -> (fullText: String, shortText: String, monthName: String, day: Int, month: Int, year: Int) {
        let calID: Calendar.Identifier = {
            switch methodRaw {
            case "hisabMuhammadiyah": return .islamicCivil
            case "rukyatLocal": return .islamic
            default: return .islamicUmmAlQura
            }
        }()
        var hCal = Calendar(identifier: calID)
        hCal.timeZone = .autoupdatingCurrent

        let gCal = Calendar.current
        let noon = gCal.date(byAdding: .hour, value: 12, to: gCal.startOfDay(for: date)) ?? date
        let rawMonth = hCal.component(.month, from: noon)
        let effectiveOffset = (rawMonth == 8 || rawMonth == 9 || rawMonth == 10) ? dayOffset : 0
        let shifted = gCal.date(byAdding: .day, value: effectiveOffset, to: noon) ?? noon
        let comps = hCal.dateComponents([.year, .month, .day], from: shifted)

        let dayNum = max(1, min(30, comps.day ?? 1))
        let monthNum = max(1, min(12, comps.month ?? 1))
        let yearNum = comps.year ?? 1448

        let mFull = hijriMonthName(monthNum, short: false, language: lang)
        let mShort = hijriMonthName(monthNum, short: true, language: lang)

        let fullText: String = {
            switch lang {
            case .english: return "\(dayNum) \(mFull) \(yearNum) AH"
            case .indonesian, .malay: return "\(dayNum) \(mFull) \(yearNum) H"
            }
        }()

        let shortText: String = {
            switch lang {
            case .english: return "\(dayNum) \(mShort) \(yearNum) AH"
            case .indonesian, .malay: return "\(dayNum) \(mShort) \(yearNum) H"
            }
        }()

        return (fullText, shortText, mFull, dayNum, monthNum, yearNum)
    }

    static func hijriMonthName(_ month: Int, short: Bool, language: AppLanguage) -> String {
        let idx = max(1, min(12, month)) - 1
        switch language {
        case .indonesian:
            let full = ["Muharram", "Safar", "Rabiul Awal", "Rabiul Akhir", "Jumadil Awal", "Jumadil Akhir", "Rajab", "Sya'ban", "Ramadhan", "Syawal", "Dzulqa'dah", "Dzulhijjah"]
            let abbr = ["Muh", "Saf", "R.Awl", "R.Akh", "J.Awl", "J.Akh", "Raj", "Sya", "Ram", "Syw", "Dz.Qa", "Dz.Hj"]
            return short ? abbr[idx] : full[idx]
        case .malay:
            let full = ["Muharam", "Safar", "Rabiulawal", "Rabiulakhir", "Jamadilawal", "Jamadilakhir", "Rejab", "Syaaban", "Ramadan", "Syawal", "Zulkaedah", "Zulhijjah"]
            let abbr = ["Muh", "Saf", "R.Awl", "R.Akh", "J.Awl", "J.Akh", "Rej", "Sya", "Ram", "Syw", "Z.Kdh", "Z.Hjh"]
            return short ? abbr[idx] : full[idx]
        case .english:
            let full = ["Muharram", "Safar", "Rabi' al-Awwal", "Rabi' al-Thani", "Jumada al-Ula", "Jumada al-Akhirah", "Rajab", "Sha'ban", "Ramadan", "Shawwal", "Dhu al-Qi'dah", "Dhu al-Hijjah"]
            let abbr = ["Muh", "Saf", "Rab I", "Rab II", "Jum I", "Jum II", "Raj", "Sha", "Ram", "Shaw", "Dhu-Q", "Dhu-H"]
            return short ? abbr[idx] : full[idx]
        }
    }
}
