import Foundation
import AppIntents
import WidgetKit

// MARK: - Interactive Home Screen AppIntents for FaithCircleWidget (iOS 17+)

struct SayAamiinIntent: AppIntent {
    static var title: LocalizedStringResource = "Say Aamiin to Circle Prayer"
    static var description = IntentDescription("Send a warm Aamiin to your Faith Circle friend's active prayer request directly from the Home Screen.")
    static var openAppWhenRun: Bool = false

    init() {}

    func perform() async throws -> some IntentResult {
        CircleWidgetCache.mutate(reloadWidgets: false) { snap in
            guard var prayer = snap.featuredPrayer else { return }
            if !prayer.hasSaidAamiin {
                prayer.hasSaidAamiin = true
                prayer.aamiinCount += 1
                snap.featuredPrayer = prayer
                if !snap.pendingAamiinPrayerIDs.contains(prayer.id) {
                    snap.pendingAamiinPrayerIDs.append(prayer.id)
                }
            }
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct SendQuickNudgeIntent: AppIntent {
    static var title: LocalizedStringResource = "Send Gentle Faith Circle Nudge"
    static var description = IntentDescription("Send a gentle Barakallahu fiik encouragement to your Faith Circle directly from the Home Screen.")
    static var openAppWhenRun: Bool = false

    init() {}

    func perform() async throws -> some IntentResult {
        let now = Date().timeIntervalSince1970
        CircleWidgetCache.mutate(reloadWidgets: false) { snap in
            // Respect a lightweight 60s Home Screen tap debounce so accidental double-taps don't queue duplicates
            if now - snap.lastWidgetNudgeFeedbackAt > 60 {
                snap.pendingQuickNudgeTimestamps.append(now)
            }
            snap.lastWidgetNudgeFeedbackAt = now
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
