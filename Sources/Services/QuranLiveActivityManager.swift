import Foundation
import ActivityKit

// MARK: - Native Dynamic Island & Lock Screen Live Activity Coordinator

@MainActor
final class QuranLiveActivityManager: ObservableObject {
    static let shared = QuranLiveActivityManager()

    @Published private(set) var isSystemLiveActivitiesAllowed: Bool = false
    @Published private(set) var hasActivePrayerActivity: Bool = false
    @Published private(set) var hasActiveRecitationActivity: Bool = false

    private var prayerActivity: Activity<QuranPrayerActivityAttributes>?
    private var recitationActivity: Activity<QuranRecitationActivityAttributes>?

    private init() {
        refreshSystemAuthorization()
        prayerActivity = Activity<QuranPrayerActivityAttributes>.activities.first
        recitationActivity = Activity<QuranRecitationActivityAttributes>.activities.first
        hasActivePrayerActivity = (prayerActivity != nil)
        hasActiveRecitationActivity = (recitationActivity != nil)
    }

    func refreshSystemAuthorization() {
        isSystemLiveActivitiesAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
    }

    // MARK: - Prayer Schedule Countdown Live Activity

    func syncPrayerLiveActivity(
        enabled: Bool,
        presetID: String,
        language: AppLanguage,
        hijriDateText: String,
        completedObligatoryCount: Int
    ) {
        refreshSystemAuthorization()
        guard enabled && isSystemLiveActivitiesAllowed else {
            endAllPrayerActivities()
            return
        }

        let now = Date()
        let snap = QuranPrayerCalculator.snapshot(
            now: now,
            presetID: presetID,
            deviceTimeZone: .current
        )
        let next = snap.nextPrayer
        let prevTime: Date = {
            let passed = snap.todayEntries.filter { $0.time <= now }.map(\.time)
            return passed.max() ?? now.addingTimeInterval(-3600)
        }()
        let prayerArabic: String = {
            switch next.kind {
            case .fajr: return "الفجر"
            case .sunrise: return "الشروق"
            case .dhuhr: return "الظهر"
            case .asr: return "العصر"
            case .maghrib: return "المغرب"
            case .isha: return "العشاء"
            }
        }()
        let obligatorySummary = snap.todayEntries
            .filter(\.kind.isObligatory)
            .map { "\($0.kind.shortLabel(for: language)) \(snap.formattedTime($0.time))" }
            .joined(separator: " · ")

        let state = QuranPrayerActivityAttributes.ContentState(
            prayerName: next.kind.title(for: language),
            prayerArabic: prayerArabic,
            prayerSystemIcon: next.kind.systemIcon,
            targetTime: next.time,
            windowStart: min(prevTime, now),
            formattedTargetTime: snap.formattedTime(next.time),
            hijriDateText: hijriDateText,
            completedObligatoryCount: completedObligatoryCount,
            scheduleLine: obligatorySummary,
            qiblaLabel: "\(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)"
        )
        let content = ActivityContent(state: state, staleDate: next.time.addingTimeInterval(120))

        if let existing = prayerActivity ?? Activity<QuranPrayerActivityAttributes>.activities.first {
            prayerActivity = existing
            hasActivePrayerActivity = true
            Task {
                await existing.update(content)
            }
        } else {
            let attrs = QuranPrayerActivityAttributes(
                cityName: snap.preset.cityName,
                isEnglish: language == .english
            )
            do {
                let created = try Activity.request(
                    attributes: attrs,
                    content: content,
                    pushType: nil
                )
                prayerActivity = created
                hasActivePrayerActivity = true
            } catch {
                hasActivePrayerActivity = false
            }
        }
    }

    func endAllPrayerActivities() {
        let running = Activity<QuranPrayerActivityAttributes>.activities
        prayerActivity = nil
        hasActivePrayerActivity = false
        guard !running.isEmpty else { return }
        Task {
            for activity in running {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    // MARK: - Murattal Audio Recitation Live Activity

    func updateRecitationLiveActivity(
        surahNumber: Int,
        surahName: String,
        surahArabic: String,
        ayahNumber: Int,
        totalAyahs: Int,
        pageNumber: Int,
        juzNumber: Int,
        reciterShortName: String,
        isPlaying: Bool,
        ayahArabicSnippet: String = "",
        ayahTranslationSnippet: String = ""
    ) {
        refreshSystemAuthorization()
        guard isSystemLiveActivitiesAllowed else { return }

        let state = QuranRecitationActivityAttributes.ContentState(
            surahNumber: surahNumber,
            surahName: surahName,
            surahArabic: surahArabic,
            ayahNumber: ayahNumber,
            totalAyahs: max(1, totalAyahs),
            pageNumber: max(1, pageNumber),
            juzNumber: max(1, juzNumber),
            reciterShortName: reciterShortName,
            isPlaying: isPlaying,
            ayahArabicSnippet: String(ayahArabicSnippet.prefix(110)),
            ayahTranslationSnippet: String(ayahTranslationSnippet.prefix(120))
        )
        let content = ActivityContent(
            state: state,
            staleDate: Date().addingTimeInterval(isPlaying ? 3600 : 900)
        )

        if let existing = recitationActivity ?? Activity<QuranRecitationActivityAttributes>.activities.first {
            recitationActivity = existing
            hasActiveRecitationActivity = true
            Task {
                await existing.update(content)
            }
        } else {
            let attrs = QuranRecitationActivityAttributes(sessionID: UUID().uuidString)
            do {
                let created = try Activity.request(
                    attributes: attrs,
                    content: content,
                    pushType: nil
                )
                recitationActivity = created
                hasActiveRecitationActivity = true
            } catch {
                hasActiveRecitationActivity = false
            }
        }
    }

    func endRecitationLiveActivity() {
        let running = Activity<QuranRecitationActivityAttributes>.activities
        recitationActivity = nil
        hasActiveRecitationActivity = false
        guard !running.isEmpty else { return }
        Task {
            for activity in running {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}

