import Foundation
import Security
#if canImport(WidgetKit)
import WidgetKit
#endif

// MARK: - Lightweight Shared Home Screen Widget Snapshot & Offline Action Queue

struct FaithCircleWidgetMemberSummary: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var firstName: String
    var initials: String
    var completionRatio: Double
    var streakDays: Int
    var isCurrentUser: Bool
    var isReadingNow: Bool
}

struct FaithCircleWidgetAyahSummary: Codable, Equatable, Sendable {
    var surahNumber: Int
    var ayahNumber: Int
    var surahName: String
    var arabicSnippet: String
    var translationSnippet: String
    var senderName: String
    var reflectionTagRaw: String?
    var createdAt: Date
}

struct FaithCircleWidgetPrayerSummary: Codable, Equatable, Sendable {
    var id: UUID
    var userName: String
    var customText: String? = nil
    var categoryRaw: String
    var categoryTitle: String
    var aamiinCount: Int
    var hasSaidAamiin: Bool
}

struct FaithCircleWidgetSnapshot: Codable, Equatable, Sendable {
    var updatedAt: Double = Date().timeIntervalSince1970
    var languageRaw: String = "en"
    var themeRaw: String = "ivory"
    var appearanceRaw: String = "system"

    var hasActiveCircle: Bool = false
    var circleID: UUID? = nil
    var circleName: String = "Faith Circle"
    var inviteCode: String = ""
    var maxMembers: Int = CircleConfig.maxCircleMembers

    var members: [FaithCircleWidgetMemberSummary] = []
    var liveReadersCount: Int = 0
    var awakeFajrCount: Int = 0

    var khatamTitle: String? = nil
    var khatamProgress: Double = 0.0
    var khatamSubtitle: String? = nil

    var sharedAyah: FaithCircleWidgetAyahSummary? = nil
    var featuredPrayer: FaithCircleWidgetPrayerSummary? = nil

    // Interactive Home Screen Widget -> App Action Queue
    var pendingAamiinPrayerIDs: [UUID] = []
    var pendingQuickNudgeTimestamps: [Double] = []
    var lastWidgetNudgeFeedbackAt: Double = 0
}

enum CircleWidgetCache {
    private static let storageKey = "faithcircle.widget.snapshot.v1"
    private static let keychainService = "com.ivanaffriandi.alquran.faithcircle.widget.v1"
    private static let keychainAccount = "snapshot"
    private static let lock = NSLock()

    /// Resolves `UserDefaults(suiteName: CircleConfig.appGroupID)` (including Sideloadly normalized bundle suites) with automatic crash-proof fallback to `UserDefaults.standard`.
    private static var candidateDefaults: [UserDefaults] {
        var list: [UserDefaults] = []
        if let primary = UserDefaults(suiteName: CircleConfig.appGroupID) {
            list.append(primary)
        }
        if let bid = Bundle.main.bundleIdentifier, !bid.isEmpty {
            let host = bid
                .replacingOccurrences(of: ".widgets.", with: ".")
                .replacingOccurrences(of: ".faithcirclewidget.", with: ".")
                .replacingOccurrences(of: ".widgets", with: "")
                .replacingOccurrences(of: ".faithcirclewidget", with: "")
            let dynSuite = "group.\(host)"
            if dynSuite != CircleConfig.appGroupID, let dyn = UserDefaults(suiteName: dynSuite) {
                list.append(dyn)
            }
        }
        list.append(.standard)
        return list
    }

    private static var groupFileURL: URL? {
        let fm = FileManager.default
        var suites = [CircleConfig.appGroupID]
        if let bid = Bundle.main.bundleIdentifier, !bid.isEmpty {
            let host = bid
                .replacingOccurrences(of: ".widgets.", with: ".")
                .replacingOccurrences(of: ".widgets", with: "")
            let dyn = "group.\(host)"
            if !suites.contains(dyn) { suites.append(dyn) }
        }
        for s in suites {
            if let dir = fm.containerURL(forSecurityApplicationGroupIdentifier: s)?
                .appendingPathComponent("Library/Application Support", isDirectory: true) {
                try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
                return dir.appendingPathComponent("faith-circle-widget-v1.json", isDirectory: false)
            }
        }
        return nil
    }

    private static func writeKeychain(_ data: Data) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        let attrs: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        let status = SecItemUpdate(query as CFDictionary, attrs as CFDictionary)
        if status == errSecItemNotFound {
            var add = query
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            _ = SecItemAdd(add as CFDictionary, nil)
        }
    }

    private static func readKeychain() -> FaithCircleWidgetSnapshot? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else {
            return nil
        }
        return try? JSONDecoder().decode(FaithCircleWidgetSnapshot.self, from: data)
    }

    static func load() -> FaithCircleWidgetSnapshot {
        lock.lock()
        defer { lock.unlock() }

        let decoder = JSONDecoder()
        var candidates: [FaithCircleWidgetSnapshot] = []

        if let url = groupFileURL,
           let data = try? Data(contentsOf: url),
           let snap = try? decoder.decode(FaithCircleWidgetSnapshot.self, from: data) {
            candidates.append(snap)
        }

        if let kc = readKeychain() {
            candidates.append(kc)
        }

        for ud in candidateDefaults {
            if let data = ud.data(forKey: storageKey),
               let snap = try? decoder.decode(FaithCircleWidgetSnapshot.self, from: data) {
                candidates.append(snap)
            }
        }

        return candidates.max(by: { $0.updatedAt < $1.updatedAt }) ?? FaithCircleWidgetSnapshot()
    }

    static func save(_ snapshot: FaithCircleWidgetSnapshot, reloadWidgets: Bool = true) {
        var next = snapshot
        next.updatedAt = Date().timeIntervalSince1970
        guard let encoded = try? JSONEncoder().encode(next) else { return }

        lock.lock()
        if let url = groupFileURL {
            try? encoded.write(to: url, options: .atomic)
        }
        writeKeychain(encoded)
        for ud in candidateDefaults {
            ud.set(encoded, forKey: storageKey)
        }
        lock.unlock()

        #if canImport(WidgetKit)
        if reloadWidgets {
            WidgetCenter.shared.reloadTimelines(ofKind: "FaithCircleWidget")
        }
        #endif
    }

    @discardableResult
    static func mutate(reloadWidgets: Bool = true, _ transform: (inout FaithCircleWidgetSnapshot) -> Void) -> FaithCircleWidgetSnapshot {
        var snap = load()
        transform(&snap)
        save(snap, reloadWidgets: reloadWidgets)
        return snap
    }
}
