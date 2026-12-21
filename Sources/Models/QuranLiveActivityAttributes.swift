import Foundation
import ActivityKit

// MARK: - 1. Next Prayer Countdown & Interactive Worship Log Live Activity (Dynamic Island & Lock Screen)

struct QuranPrayerActivityAttributes: ActivityAttributes {
    public struct ObligatorySlotItem: Codable, Hashable, Sendable, Identifiable {
        public var id: String          // "fajr", "dhuhr", "asr", "maghrib", "isha"
        public var shortLabel: String  // "Fajr" / "Subuh", etc.
        public var timeText: String    // "04:42"
        public var isCompleted: Bool
        public var isNext: Bool
    }

    public struct ContentState: Codable, Hashable, Sendable {
        var prayerName: String
        var prayerArabic: String
        var prayerSystemIcon: String
        var nextPrayerID: String
        var targetTime: Date
        var windowStart: Date
        var formattedTargetTime: String
        var hijriDateText: String
        var completedObligatoryCount: Int
        var obligatorySlots: [ObligatorySlotItem]
        var readPagesTodayCount: Int
        var dailyPageGoal: Int
        var fastedToday: Bool
        var scheduleLine: String
        var qiblaLabel: String
        var themeRaw: String
        var appearanceRaw: String
    }

    var cityName: String
    var languageRaw: String
    var isEnglish: Bool
}

// MARK: - 2. Murattal Audio Recitation Live Activity (Dynamic Island & Lock Screen)

struct QuranRecitationActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        var surahNumber: Int
        var surahName: String
        var surahArabic: String
        var ayahNumber: Int
        var totalAyahs: Int
        var pageNumber: Int
        var juzNumber: Int
        var reciterShortName: String
        var isPlaying: Bool
        var ayahArabicSnippet: String
        var ayahTranslationSnippet: String
        var themeRaw: String
        var appearanceRaw: String
    }

    var sessionID: String
}
