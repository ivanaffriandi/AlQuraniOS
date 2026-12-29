import Foundation
import AppIntents
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

// MARK: - Shared iOS 18 / 26 / 27 Control Center, Lock Screen & Action Button Intents
// Compiled into BOTH `AlQuran` and `AlQuranWidgets` so foreground controls launch directly into the host app
// while zero-launch interactive controls (Tasbih +1, Log Current Prayer) execute instantaneously in-place!

extension Notification.Name {
    static let quranControlRouteTriggered = Notification.Name("QuranControlRouteTriggered")
}

enum QuranControlRouteKind: String, Sendable {
    case continueLastRead = "lastread"
    case playRecitation = "play_recitation"
    case openQibla = "qibla"
    case toggleHifz = "hifz"
    case openAdhkar = "adhkar"
    case openPrayerSchedule = "prayer"
}

enum QuranPendingControlRouteBridge {
    private static let routeKey = "control.pendingRoute"
    private static let timestampKey = "control.pendingTimestamp"

    static func enqueue(_ route: QuranControlRouteKind) {
        let now = Date().timeIntervalSince1970
        for ud in QuranWidgetSharedBridge.allDefaults {
            ud.set(route.rawValue, forKey: routeKey)
            ud.set(now, forKey: timestampKey)
        }
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .quranControlRouteTriggered, object: nil)
        }
    }

    static func consumeFreshRoute(maxAgeSeconds: TimeInterval = 25.0) -> QuranControlRouteKind? {
        var foundRaw: String? = nil
        var foundTS: TimeInterval = 0

        for ud in QuranWidgetSharedBridge.allDefaults {
            if let raw = ud.string(forKey: routeKey), !raw.isEmpty {
                let ts = ud.double(forKey: timestampKey)
                if ts > foundTS {
                    foundTS = ts
                    foundRaw = raw
                }
            }
        }

        // Clear immediately so a route never fires twice
        for ud in QuranWidgetSharedBridge.allDefaults {
            ud.removeObject(forKey: routeKey)
            ud.removeObject(forKey: timestampKey)
        }

        guard let raw = foundRaw,
              Date().timeIntervalSince1970 - foundTS <= maxAgeSeconds,
              let route = QuranControlRouteKind(rawValue: raw) else {
            return nil
        }
        return route
    }
}

// MARK: - Spherical Great-Circle Qibla Bearing & Localization Helpers for System Controls

enum QuranControlHelpers {
    private static let kaabaLatDeg = 21.422487
    private static let kaabaLonDeg = 39.826206

    static func pick(_ langRaw: String, en: String, id: String, ms: String? = nil) -> String {
        switch langRaw {
        case "id": return id
        case "ms": return ms ?? id
        default: return en
        }
    }

    static func dhikrShortLatin(for phraseIndex: Int) -> String {
        let table = [
            "Subhanallah",
            "Alhamdulillah",
            "Allahu Akbar",
            "La ilaha illallah",
            "Astaghfirullah",
            "Subhanallahi wa bihamdih",
            "La hawla wa la quwwata",
            "Allahumma salli 'ala Muhammad",
            "Hasbunallahu wa ni'mal wakil",
            "Subhanallahil 'Azim"
        ]
        let idx = max(0, min(table.count - 1, phraseIndex))
        return table[idx]
    }

    static func qiblaBearingDegrees(latitude: Double, longitude: Double) -> Int {
        let lat1 = latitude * .pi / 180.0
        let lon1 = longitude * .pi / 180.0
        let lat2 = kaabaLatDeg * .pi / 180.0
        let lon2 = kaabaLonDeg * .pi / 180.0
        let dLon = lon2 - lon1
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let rad = atan2(y, x)
        let deg = (rad * 180.0 / .pi).truncatingRemainder(dividingBy: 360.0)
        return Int(((deg < 0 ? deg + 360.0 : deg)).rounded()) % 360
    }

    static func cardinalDirection(for degrees: Int) -> String {
        let dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let idx = Int((Double(degrees) + 22.5) / 45.0) & 7
        return dirs[idx]
    }

    static func reloadWidgetsAndControls() {
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranTasbihWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranOceanTasbihWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranPrayerWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranMinimalPrayerWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranWorshipTrackerWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "AlQuranLunarStreakWidget")
        #if compiler(>=6.0)
        if #available(iOS 18.0, *) {
            ControlCenter.shared.reloadAllControls()
        }
        #endif
    }

    static func currentEnteredObligatoryPrayer(in prayerSnap: PrayerSnapshot, at date: Date) -> PrayerKind? {
        prayerSnap.todayEntries
            .filter { $0.kind.isObligatory && date >= $0.time }
            .last?.kind
    }
}

// MARK: - Foreground Launch Control Intents (Control Center · Lock Screen · Action Button)

struct ControlContinueReadingIntent: AppIntent {
    static var title: LocalizedStringResource = "Continue Last Read"
    static var description = IntentDescription("Opens Al-Qur'an directly at your last read Surah and verse.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        QuranPendingControlRouteBridge.enqueue(.continueLastRead)
        return .result()
    }
}

struct ControlPlayMurattalIntent: AppIntent {
    static var title: LocalizedStringResource = "Play Qur'an Recitation"
    static var description = IntentDescription("Opens Al-Qur'an and plays Murattal recitation from your last read spot.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        QuranPendingControlRouteBridge.enqueue(.playRecitation)
        return .result()
    }
}

struct ControlOpenQiblaCompassIntent: AppIntent {
    static var title: LocalizedStringResource = "Qibla Compass"
    static var description = IntentDescription("Opens the precision Horological Qibla Compass toward Makkah.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        QuranPendingControlRouteBridge.enqueue(.openQibla)
        return .result()
    }
}

struct ControlOpenHifzModeIntent: AppIntent {
    static var title: LocalizedStringResource = "Hifz Memorization Mode"
    static var description = IntentDescription("Opens your active Surah with Hifz memorization veil ready.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        QuranPendingControlRouteBridge.enqueue(.toggleHifz)
        return .result()
    }
}

// MARK: - Zero-Launch Live Interactive Control Intents (Run Directly Inside Control Center & Action Button!)

struct ControlIncrementTasbihIntent: AppIntent {
    static var title: LocalizedStringResource = "Tasbih +1"
    static var description = IntentDescription("Increments your Tasbih counter instantly without leaving your current screen.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        QuranWidgetSharedBridge.mutateSnapshot { snap in
            let cycle = [33, 99].contains(snap.tasbihCycle) ? snap.tasbihCycle : 33
            snap.tasbihCycle = cycle
            snap.tasbihCount = (max(0, snap.tasbihCount) + 1) % (cycle * 3)
            snap.tasbihDirty = true
            if !snap.isTodayStreakActive {
                snap.isTodayStreakActive = true
                snap.streakDays = max(1, snap.streakDays + 1)
            }
            snap.todayHabitsDone = max(1, snap.todayHabitsDone)
        }
        QuranControlHelpers.reloadWidgetsAndControls()
        return .result()
    }
}

#if compiler(>=6.0)
@available(iOS 18.0, *)
struct ControlToggleCurrentPrayerIntent: SetValueIntent {
    static var title: LocalizedStringResource = "Log Current Prayer"
    static var description = IntentDescription("Checks off the currently active obligatory prayer directly from Control Center.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Completed")
    var value: Bool

    init() {}

    init(value: Bool) {
        self.value = value
    }

    func perform() async throws -> some IntentResult {
        let now = Date()
        let today = QuranWidgetSharedBridge.todayKey()
        var updatedSet: Set<String> = []
        var didMutate = false

        QuranWidgetSharedBridge.mutateSnapshot { snap in
            let calcSnap = QuranPrayerCalculator.snapshot(now: now, presetID: snap.prayerCityPresetID)
            // Strict prayer-time discipline: only allow toggling a prayer whose scheduled adhan time has already entered today!
            guard let activeKind = QuranControlHelpers.currentEnteredObligatoryPrayer(in: calcSnap, at: now) else {
                return
            }
            var set: Set<String> = (snap.completedPrayersDate == today) ? Set(snap.completedPrayers) : []
            if value {
                set.insert(activeKind.rawValue)
                if !snap.isTodayStreakActive {
                    snap.isTodayStreakActive = true
                    snap.streakDays = max(1, snap.streakDays + 1)
                }
                snap.todayHabitsDone = max(1, snap.todayHabitsDone)
            } else {
                set.remove(activeKind.rawValue)
            }
            updatedSet = set
            snap.completedPrayers = Array(set).sorted()
            snap.completedPrayersDate = today
            snap.prayersDirty = true
            didMutate = true
        }

        guard didMutate else {
            ControlCenter.shared.reloadAllControls()
            return .result()
        }

        QuranControlHelpers.reloadWidgetsAndControls()

        #if canImport(ActivityKit)
        for activity in Activity<QuranPrayerActivityAttributes>.activities {
            var nextState = activity.content.state
            nextState.obligatorySlots = nextState.obligatorySlots.map { slot in
                var updated = slot
                updated.isCompleted = updatedSet.contains(slot.id)
                return updated
            }
            nextState.completedObligatoryCount = nextState.obligatorySlots.filter(\.isCompleted).count
            await activity.update(ActivityContent(state: nextState, staleDate: activity.content.staleDate))
        }
        #endif

        return .result()
    }
}
#endif
