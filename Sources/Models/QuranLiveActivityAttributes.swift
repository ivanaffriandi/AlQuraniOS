import Foundation
import ActivityKit

// MARK: - 1. Next Prayer Countdown Live Activity (Dynamic Island & Lock Screen)

struct QuranPrayerActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        var prayerName: String
        var prayerArabic: String
        var prayerSystemIcon: String
        var targetTime: Date
        var windowStart: Date
        var formattedTargetTime: String
        var hijriDateText: String
        var completedObligatoryCount: Int
        var scheduleLine: String
        var qiblaLabel: String
    }

    var cityName: String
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
    }

    var sessionID: String
}
