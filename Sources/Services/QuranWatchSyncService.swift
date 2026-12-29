import Foundation
import Combine
import WidgetKit
#if canImport(WatchConnectivity)
import WatchConnectivity
#endif

// MARK: - Bidirectional iPhone <-> Apple Watch Sync Bridge (WatchConnectivity · Zero Entitlement Overhead!)

extension Notification.Name {
    static let quranWatchPayloadDidArrive = Notification.Name("QuranWatchPayloadDidArrive")
}

struct QuranWatchIncomingPayload: Codable, Sendable {
    var updatedAt: TimeInterval
    var lastSurahNumber: Int?
    var lastAyahNumber: Int?
    var lastPage: Int?
    var lastJuz: Int?
    var newlyReadPage: Int?
    var tasbihCount: Int?
    var tasbihCycle: Int?
    var tasbihPhraseIdx: Int?
    var completedPrayersDate: String?
    var completedPrayers: [String]?
    var languageRaw: String?
    var watchContentModeRaw: String?
    var watchAdhanEnabled: Bool?
    var watchAdhanPrayers: [String]?
}

final class QuranWatchSyncService: NSObject, ObservableObject {
    static let shared = QuranWatchSyncService()

    @Published private(set) var isSupported: Bool = false
    @Published private(set) var isPaired: Bool = false
    @Published private(set) var isWatchAppInstalled: Bool = false
    @Published private(set) var isReachable: Bool = false
    @Published private(set) var lastSyncDate: Date? = nil

    private let syncQueue = DispatchQueue(label: "com.ivanaffriandi.alquran.watchsync", qos: .utility)
    private var lastPushedDigest: Int = 0
    private var isActivated: Bool = false

    private override init() {
        super.init()
    }

    func activateIfNeeded() {
        #if canImport(WatchConnectivity)
        guard WCSession.isSupported(), !isActivated else { return }
        isActivated = true
        let session = WCSession.default
        session.delegate = self
        session.activate()
        DispatchQueue.main.async {
            self.isSupported = true
        }
        #endif
    }

    func pushSnapshot(_ snapshot: QuranWidgetSyncSnapshot, force: Bool = false) {
        #if canImport(WatchConnectivity)
        guard WCSession.isSupported() else { return }
        activateIfNeeded()

        syncQueue.async { [weak self] in
            guard let self else { return }
            let session = WCSession.default
            guard session.activationState == .activated else { return }
            guard let data = try? JSONEncoder().encode(snapshot) else { return }

            // Avoid redundant WCSession traffic when identical state was already pushed
            var hasher = Hasher()
            hasher.combine(snapshot.lastSurahNumber)
            hasher.combine(snapshot.lastAyahNumber)
            hasher.combine(snapshot.streakDays)
            hasher.combine(snapshot.tasbihCount)
            hasher.combine(snapshot.tasbihCycle)
            hasher.combine(snapshot.tasbihPhraseIdx)
            hasher.combine(snapshot.completedPrayers)
            hasher.combine(snapshot.languageRaw)
            hasher.combine(snapshot.prayerCityPresetID)
            hasher.combine(snapshot.hijriMethodRaw)
            hasher.combine(snapshot.hijriDayOffset)
            hasher.combine(snapshot.readPagesTodayCount)
            hasher.combine(snapshot.themeRaw)
            hasher.combine(snapshot.watchConfig)
            let digest = hasher.finalize()
            if !force && digest == self.lastPushedDigest {
                return
            }
            self.lastPushedDigest = digest

            let context: [String: Any] = [
                "snapshotJSON": data,
                "sentAt": Date().timeIntervalSince1970
            ]
            try? session.updateApplicationContext(context)
            if session.isReachable {
                session.sendMessage(context, replyHandler: nil, errorHandler: nil)
            }
            DispatchQueue.main.async {
                self.lastSyncDate = Date()
            }
        }
        #endif
    }

    private func ingestPayloadData(_ data: Data) {
        guard let payload = try? JSONDecoder().decode(QuranWatchIncomingPayload.self, from: data) else {
            return
        }
        let today = QuranWidgetSharedBridge.todayKey()

        QuranWidgetSharedBridge.mutateSnapshot { snap in
            if let sNum = payload.lastSurahNumber, let aNum = payload.lastAyahNumber {
                let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: sNum)
                snap.lastSurahNumber = sNum
                snap.lastAyahNumber = aNum
                if let p = payload.lastPage { snap.lastPage = p }
                if let j = payload.lastJuz { snap.lastJuz = j }
                snap.lastSurahName = canonical.latin
                snap.lastSurahArabic = canonical.arabic
            }
            if payload.newlyReadPage != nil {
                snap.pendingExtraPages = min(30, snap.pendingExtraPages + 1)
                if !snap.isTodayStreakActive {
                    snap.isTodayStreakActive = true
                    snap.streakDays = max(1, snap.streakDays + 1)
                }
            }
            if let tc = payload.tasbihCount {
                snap.tasbihCount = max(0, tc)
                snap.tasbihDirty = true
                if !snap.isTodayStreakActive {
                    snap.isTodayStreakActive = true
                    snap.streakDays = max(1, snap.streakDays + 1)
                }
            }
            if let cyc = payload.tasbihCycle, [33, 99].contains(cyc) {
                snap.tasbihCycle = cyc
            }
            if let idx = payload.tasbihPhraseIdx {
                snap.tasbihPhraseIdx = max(0, min(9, idx))
                snap.tasbihPhraseDirty = true
            }
            if let pDate = payload.completedPrayersDate,
               pDate == today,
               let prayers = payload.completedPrayers {
                snap.completedPrayersDate = today
                snap.completedPrayers = prayers
                snap.prayersDirty = true
                if !prayers.isEmpty && !snap.isTodayStreakActive {
                    snap.isTodayStreakActive = true
                    snap.streakDays = max(1, snap.streakDays + 1)
                }
            }
            if let modeRaw = payload.watchContentModeRaw,
               let parsedMode = QuranWatchContentMode(rawValue: modeRaw) {
                var cfg = snap.watchConfig ?? QuranWatchCustomizationConfig()
                cfg.contentMode = parsedMode
                snap.watchConfig = cfg
            }
            if payload.watchAdhanEnabled != nil || payload.watchAdhanPrayers != nil {
                var cfg = snap.watchConfig ?? QuranWatchCustomizationConfig()
                if let en = payload.watchAdhanEnabled {
                    cfg.adhanNotificationsEnabled = en
                }
                if let prs = payload.watchAdhanPrayers {
                    cfg.adhanEnabledPrayers = prs
                }
                snap.watchConfig = cfg
            }
        }

        QuranControlHelpers.reloadWidgetsAndControls()

        DispatchQueue.main.async {
            self.lastSyncDate = Date()
            NotificationCenter.default.post(name: .quranWatchPayloadDidArrive, object: payload)
        }
    }
}

#if canImport(WatchConnectivity)
extension QuranWatchSyncService: WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async {
            self.refreshSessionFlags(session)
        }
        if activationState == .activated, let snap = QuranWidgetSharedBridge.readSnapshot() {
            pushSnapshot(snap, force: true)
        }
    }

    func sessionWatchStateDidChange(_ session: WCSession) {
        DispatchQueue.main.async {
            self.refreshSessionFlags(session)
        }
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        DispatchQueue.main.async {
            self.refreshSessionFlags(session)
        }
        if session.isReachable, let snap = QuranWidgetSharedBridge.readSnapshot() {
            pushSnapshot(snap, force: true)
        }
    }

    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        handleIncomingDictionary(applicationContext)
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        handleIncomingDictionary(message)
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        if message["requestSnapshot"] as? Bool == true,
           let snap = QuranWidgetSharedBridge.readSnapshot(),
           let encoded = try? JSONEncoder().encode(snap) {
            replyHandler(["snapshotJSON": encoded])
            return
        }
        handleIncomingDictionary(message)
        replyHandler(["ok": true])
    }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        handleIncomingDictionary(userInfo)
    }

    private func handleIncomingDictionary(_ dict: [String: Any]) {
        if let payloadData = dict["watchMutationJSON"] as? Data {
            ingestPayloadData(payloadData)
        }
    }

    private func refreshSessionFlags(_ session: WCSession) {
        #if os(iOS)
        isPaired = session.isPaired
        isWatchAppInstalled = session.isWatchAppInstalled
        #endif
        isReachable = session.isReachable
    }
}
#endif
