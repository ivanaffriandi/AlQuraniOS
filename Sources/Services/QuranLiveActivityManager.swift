import Foundation
import ActivityKit

// MARK: - Native Dynamic Island & Lock Screen Live Activity Coordinator (Theme & Mode Synced + Interactive Logs)

@MainActor
final class QuranLiveActivityManager: ObservableObject {
    static let shared = QuranLiveActivityManager()

    @Published private(set) var isSystemLiveActivitiesAllowed: Bool = false
    @Published private(set) var hasActivePrayerActivity: Bool = false
    @Published private(set) var hasActiveRecitationActivity: Bool = false

    private var prayerActivity: Activity<QuranPrayerActivityAttributes>?
    private var recitationActivity: Activity<QuranRecitationActivityAttributes>?
    private var didSweepOrphanPrayerActivities: Bool = false
    private var didSweepOrphanRecitationActivities: Bool = false

    private init() {
        refreshSystemAuthorization()
    }

    func refreshSystemAuthorization() {
        isSystemLiveActivitiesAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
    }

    // MARK: - Prayer Schedule Countdown & Interactive Worship Log Live Activity

    func syncPrayerLiveActivity(
        enabled: Bool,
        presetID: String,
        language: AppLanguage,
        hijriDateText: String,
        completedPrayers: Set<String>,
        readPagesTodayCount: Int = 0,
        dailyPageGoal: Int = 4,
        fastedToday: Bool = false,
        themeRaw: String = "cobalt",
        appearanceRaw: String = "system"
    ) {
        refreshSystemAuthorization()
        guard enabled && isSystemLiveActivitiesAllowed else {
            if prayerActivity != nil || hasActivePrayerActivity {
                endAllPrayerActivities()
            }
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

        let obligatoryEntries = snap.todayEntries.filter(\.kind.isObligatory)
        let slots: [QuranPrayerActivityAttributes.ObligatorySlotItem] = obligatoryEntries.map { entry in
            let pid = entry.kind.rawValue
            return QuranPrayerActivityAttributes.ObligatorySlotItem(
                id: pid,
                shortLabel: entry.kind.shortLabel(for: language),
                timeText: snap.formattedTime(entry.time),
                isCompleted: completedPrayers.contains(pid),
                isNext: entry.kind == next.kind
            )
        }
        let obDoneCount = slots.filter(\.isCompleted).count

        let obligatorySummary = obligatoryEntries
            .map { "\($0.kind.shortLabel(for: language)) \(snap.formattedTime($0.time))" }
            .joined(separator: " · ")

        let state = QuranPrayerActivityAttributes.ContentState(
            prayerName: next.kind.title(for: language),
            prayerArabic: prayerArabic,
            prayerSystemIcon: next.kind.systemIcon,
            nextPrayerID: next.kind.rawValue,
            targetTime: next.time,
            windowStart: min(prevTime, now),
            formattedTargetTime: snap.formattedTime(next.time),
            hijriDateText: hijriDateText,
            completedObligatoryCount: obDoneCount,
            obligatorySlots: slots,
            readPagesTodayCount: readPagesTodayCount,
            dailyPageGoal: max(1, dailyPageGoal),
            fastedToday: fastedToday,
            scheduleLine: obligatorySummary,
            qiblaLabel: "\(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)",
            themeRaw: themeRaw,
            appearanceRaw: appearanceRaw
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
                languageRaw: language.rawValue,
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
        guard prayerActivity != nil || hasActivePrayerActivity || !didSweepOrphanPrayerActivities else { return }
        didSweepOrphanPrayerActivities = true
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
        ayahTranslationSnippet: String = "",
        themeRaw: String? = nil,
        appearanceRaw: String? = nil
    ) {
        refreshSystemAuthorization()
        guard isSystemLiveActivitiesAllowed else { return }

        let resolvedTheme = themeRaw
            ?? UserDefaults.standard.string(forKey: QuranAppTheme.storageKey)
            ?? "cobalt"
        let resolvedAppearance = appearanceRaw
            ?? UserDefaults.standard.string(forKey: AppearanceMode.storageKey)
            ?? "system"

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
            ayahTranslationSnippet: String(ayahTranslationSnippet.prefix(120)),
            themeRaw: resolvedTheme,
            appearanceRaw: resolvedAppearance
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
        guard recitationActivity != nil || hasActiveRecitationActivity || !didSweepOrphanRecitationActivities else { return }
        didSweepOrphanRecitationActivities = true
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
