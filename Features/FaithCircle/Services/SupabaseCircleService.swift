import Foundation
import Security

// MARK: - Complete Production Supabase Circle Service
// Uses GoTrue Anonymous Auth, PostgREST CRUD + Atomic RPCs, and Phoenix Realtime v2 WebSocket
// (Postgres Changes + Ephemeral Mushaf Presence) with zero external build-breaking entitlements!

final class SupabaseCircleService: CircleServiceProtocol {
    var isLiveBackend: Bool { true }

    private struct StoredSession: Codable {
        var accessToken: String
        var refreshToken: String
        var userID: UUID
        var expiresAt: Double
    }

    private let baseURL: URL
    private let anonKey: String
    private let urlSession: URLSession
    private let stateLock = NSLock()

    private func withStateLock<T>(_ block: () throws -> T) rethrows -> T {
        stateLock.lock()
        defer { stateLock.unlock() }
        return try block()
    }

    private var authSession: StoredSession?
    private var cachedSnapshot: FaithCircleDashboardSnapshot
    private var lastNudgeAtByRecipient: [UUID: TimeInterval] = [:]
    private var livePresenceByUserID: [UUID: FaithCircleLivePresenceMember] = [:]

    // Phoenix Realtime v2 WebSocket State (Postgres Changes + Live Mushaf Presence)
    private var webSocketTask: URLSessionWebSocketTask?
    private var heartbeatTask: Task<Void, Never>?
    private var receiveTask: Task<Void, Never>?
    private var activeRealtimeCircleID: UUID?
    private var phoenixRefCounter: Int = 1
    private var onRemoteChangeCallback: (@Sendable () -> Void)?

    private static let sessionKeychainService = "com.ivanaffriandi.alquran.faithcircle.supabase.auth.v1"
    private static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private static let isoFallbackFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    init(baseURLString: String, anonKey: String) {
        let clean = baseURLString.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        self.baseURL = URL(string: clean) ?? URL(string: "https://example.supabase.co")!
        self.anonKey = anonKey
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 18
        self.urlSession = URLSession(configuration: cfg)
        self.authSession = Self.loadKeychainSession()
        let fallbackProfile = FaithCircleProfile(
            id: self.authSession?.userID ?? UUID(),
            displayName: "Sahabat",
            avatarHue: 162
        )
        self.cachedSnapshot = FaithCircleDashboardSnapshot(
            profile: fallbackProfile,
            circle: nil,
            members: [],
            khatamPlan: nil,
            latestSharedAyah: nil,
            recentSharedAyahs: [],
            prayerRequests: [],
            recentNudges: [],
            liveReaders: [],
            updatedAt: Date()
        )
    }

    // MARK: - 1. Frictionless Supabase Anonymous Auth + Token Refresh

    private static func loadKeychainSession() -> StoredSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: sessionKeychainService,
            kSecAttrAccount as String: "anon_session",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var ref: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &ref) == errSecSuccess,
              let data = ref as? Data else { return nil }
        return try? JSONDecoder().decode(StoredSession.self, from: data)
    }

    private static func saveKeychainSession(_ session: StoredSession) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: sessionKeychainService,
            kSecAttrAccount as String: "anon_session"
        ]
        let attrs: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        if SecItemUpdate(query as CFDictionary, attrs as CFDictionary) == errSecItemNotFound {
            var add = query
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            _ = SecItemAdd(add as CFDictionary, nil)
        }
    }

    private func ensureAuthenticated() async throws -> StoredSession {
        let current = withStateLock { authSession }

        let now = Date().timeIntervalSince1970
        if let current, current.expiresAt > now + 90 {
            return current
        }

        if let current, !current.refreshToken.isEmpty {
            if let refreshed = try? await refreshSession(refreshToken: current.refreshToken) {
                return refreshed
            }
        }

        return try await signInAnonymously()
    }

    private func signInAnonymously() async throws -> StoredSession {
        let url = baseURL.appendingPathComponent("auth/v1/signup")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.httpBody = Data("{\"data\":{}}".utf8)

        let (data, resp) = try await urlSession.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let bodyStr = String(data: data, encoding: .utf8) ?? ""
            if bodyStr.contains("anonymous_provider_disabled") {
                throw FaithCircleError.networkFailure("Aktifkan 'Allow anonymous sign-ins' di Supabase Dashboard → Authentication → Sign In / Providers (User Signups), lalu coba lagi.")
            }
            throw FaithCircleError.networkFailure("Gagal membuat sesi anonim Supabase. Pastikan Anonymous Sign-Ins aktif di Supabase Auth.")
        }
        return try parseAndStoreAuthResponse(data)
    }

    private func refreshSession(refreshToken: String) async throws -> StoredSession {
        var comps = URLComponents(url: baseURL.appendingPathComponent("auth/v1/token"), resolvingAgainstBaseURL: false)!
        comps.queryItems = [URLQueryItem(name: "grant_type", value: "refresh_token")]
        var req = URLRequest(url: comps.url!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["refresh_token": refreshToken])

        let (data, resp) = try await urlSession.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw FaithCircleError.networkFailure("Token refresh failed.")
        }
        return try parseAndStoreAuthResponse(data)
    }

    private func parseAndStoreAuthResponse(_ data: Data) throws -> StoredSession {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let access = json["access_token"] as? String,
              let refresh = json["refresh_token"] as? String,
              let userObj = json["user"] as? [String: Any],
              let idStr = userObj["id"] as? String,
              let uid = UUID(uuidString: idStr) else {
            throw FaithCircleError.networkFailure("Respons autentikasi Supabase tidak valid.")
        }
        let expiresIn = (json["expires_in"] as? Double) ?? 3600
        let session = StoredSession(
            accessToken: access,
            refreshToken: refresh,
            userID: uid,
            expiresAt: Date().timeIntervalSince1970 + expiresIn
        )
        withStateLock { self.authSession = session }
        Self.saveKeychainSession(session)
        return session
    }

    // MARK: - 2. Low-Overhead PostgREST & RPC Transport

    private func requestREST(
        path: String,
        method: String = "GET",
        query: [URLQueryItem] = [],
        body: Any? = nil,
        prefer: String? = nil
    ) async throws -> Data {
        let session = try await ensureAuthenticated()
        var comps = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty {
            comps.queryItems = query
        }
        var req = URLRequest(url: comps.url!)
        req.httpMethod = method
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let prefer {
            req.setValue(prefer, forHTTPHeaderField: "Prefer")
        }
        if let body {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, resp) = try await urlSession.data(for: req)
        guard let http = resp as? HTTPURLResponse else {
            throw FaithCircleError.networkFailure("Koneksi jaringan terputus.")
        }
        if !(200..<300).contains(http.statusCode) {
            let errText = String(data: data, encoding: .utf8) ?? ""
            if errText.contains("CIRCLE_NOT_FOUND") { throw FaithCircleError.circleNotFound }
            if errText.contains("CIRCLE_LOCKED") { throw FaithCircleError.circleLocked }
            if errText.contains("CIRCLE_FULL") { throw FaithCircleError.circleFull(max: CircleConfig.maxCircleMembers) }
            if errText.contains("INVALID_INVITE_CODE") { throw FaithCircleError.invalidInviteCode }
            if errText.contains("ADMIN_ONLY") { throw FaithCircleError.adminOnly }
            if errText.contains("gen_random_bytes") {
                throw FaithCircleError.networkFailure("Database function needs the 10-second SQL update in Supabase SQL Editor (fixes gen_random_bytes).")
            }
            throw FaithCircleError.networkFailure("Supabase (\(http.statusCode)): \(errText)")
        }
        return data
    }

    private static func parseDate(_ raw: Any?) -> Date {
        guard let str = raw as? String else { return Date() }
        return isoFormatter.date(from: str) ?? isoFallbackFormatter.date(from: str) ?? Date()
    }

    private static func todaySQLKey() -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    // MARK: - 3. CircleServiceProtocol Operations

    func bootstrapSession(preferredDisplayName: String) async throws -> FaithCircleDashboardSnapshot {
        let session = try await ensureAuthenticated()
        let cleanName = preferredDisplayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Sahabat"
            : String(preferredDisplayName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(28))

        let rowsData = try await requestREST(
            path: "rest/v1/profiles",
            query: [
                URLQueryItem(name: "id", value: "eq.\(session.userID.uuidString)"),
                URLQueryItem(name: "select", value: "id,display_name,avatar_hue")
            ]
        )
        let rows = (try? JSONSerialization.jsonObject(with: rowsData) as? [[String: Any]]) ?? []
        if rows.isEmpty {
            let hue = Int(abs(session.userID.hashValue) % 360)
            _ = try await requestREST(
                path: "rest/v1/profiles",
                method: "POST",
                body: [
                    "id": session.userID.uuidString,
                    "display_name": cleanName,
                    "avatar_hue": hue
                ],
                prefer: "resolution=merge-duplicates,return=minimal"
            )
        }
        return try await refreshDashboard()
    }

    func updateDisplayName(_ newName: String) async throws -> FaithCircleProfile {
        let session = try await ensureAuthenticated()
        let trimmed = String(newName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(28))
        let resolved = trimmed.isEmpty ? "Sahabat" : trimmed
        _ = try await requestREST(
            path: "rest/v1/profiles",
            method: "POST",
            body: [
                "id": session.userID.uuidString,
                "display_name": resolved,
                "updated_at": Self.isoFormatter.string(from: Date())
            ],
            prefer: "resolution=merge-duplicates,return=minimal"
        )
        let snap = try await refreshDashboard()
        return snap.profile
    }

    func createCircle(name: String, displayName: String) async throws -> FaithCircleDashboardSnapshot {
        _ = try await requestREST(
            path: "rest/v1/rpc/create_circle_with_code",
            method: "POST",
            body: [
                "p_name": String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(36)),
                "p_display_name": String(displayName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(28)),
                "p_max_members": CircleConfig.maxCircleMembers
            ]
        )
        var snap = try await refreshDashboard()
        if snap.circle != nil && snap.khatamPlan == nil {
            _ = try? await startSharedMission(type: .khatam30Juz, title: "Patungan Khatam 30 Juz")
            snap = try await refreshDashboard()
        }
        await connectRealtimeIfNeeded(circleID: snap.circle?.id)
        return snap
    }

    func joinCircle(inviteCode: String, displayName: String) async throws -> FaithCircleDashboardSnapshot {
        guard let code = CircleConfig.normalizeSixCharCode(inviteCode) else {
            throw FaithCircleError.invalidInviteCode
        }
        _ = try await requestREST(
            path: "rest/v1/rpc/join_circle_by_code",
            method: "POST",
            body: [
                "p_code": code,
                "p_display_name": String(displayName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(28))
            ]
        )
        let snap = try await refreshDashboard()
        await connectRealtimeIfNeeded(circleID: snap.circle?.id)
        return snap
    }

    func loadDemoPreviewCircle(displayName: String) async throws -> FaithCircleDashboardSnapshot {
        try await refreshDashboard()
    }

    func leaveActiveCircle() async throws -> FaithCircleDashboardSnapshot {
        let session = try await ensureAuthenticated()
        _ = try? await requestREST(path: "rest/v1/rpc/leave_active_circle", method: "POST", body: [:])
        _ = try? await requestREST(
            path: "rest/v1/circle_members",
            method: "DELETE",
            query: [URLQueryItem(name: "user_id", value: "eq.\(session.userID.uuidString)")],
            prefer: "return=minimal"
        )
        await unsubscribeRealtime()
        if let refreshed = try? await refreshDashboard() {
            return refreshed
        }
        let prof = withStateLock { cachedSnapshot.profile }
        let empty = FaithCircleDashboardSnapshot(
            profile: prof,
            circle: nil,
            members: [],
            khatamPlan: nil,
            latestSharedAyah: nil,
            recentSharedAyahs: [],
            prayerRequests: [],
            recentNudges: [],
            liveReaders: [],
            updatedAt: Date()
        )
        withStateLock { cachedSnapshot = empty }
        return empty
    }

    func setCircleLocked(_ isLocked: Bool) async throws -> FaithCircleRoom {
        guard let cid = currentCircleID else { throw FaithCircleError.circleNotFound }
        _ = try await requestREST(
            path: "rest/v1/circles",
            method: "PATCH",
            query: [URLQueryItem(name: "id", value: "eq.\(cid.uuidString)")],
            body: ["is_locked": isLocked, "updated_at": Self.isoFormatter.string(from: Date())],
            prefer: "return=minimal"
        )
        let snap = try await refreshDashboard()
        guard let room = snap.circle else { throw FaithCircleError.circleNotFound }
        return room
    }

    func regenerateInviteCode() async throws -> String {
        guard let cid = currentCircleID else { throw FaithCircleError.circleNotFound }
        let data = try await requestREST(
            path: "rest/v1/rpc/regenerate_circle_code",
            method: "POST",
            body: ["p_circle_id": cid.uuidString]
        )
        let raw = String(data: data, encoding: .utf8)?.trimmingCharacters(in: CharacterSet(charactersIn: "\" \n")) ?? ""
        _ = try? await refreshDashboard()
        return raw
    }

    private var currentCircleID: UUID? {
        withStateLock { cachedSnapshot.circle?.id }
    }

    func refreshDashboard() async throws -> FaithCircleDashboardSnapshot {
        let session = try await ensureAuthenticated()
        let myID = session.userID

        // 1. Profile
        let profData = try await requestREST(
            path: "rest/v1/profiles",
            query: [
                URLQueryItem(name: "id", value: "eq.\(myID.uuidString)"),
                URLQueryItem(name: "select", value: "id,display_name,avatar_hue")
            ]
        )
        let profArr = (try? JSONSerialization.jsonObject(with: profData) as? [[String: Any]]) ?? []
        let myProfRow = profArr.first
        let myProfile = FaithCircleProfile(
            id: myID,
            displayName: (myProfRow?["display_name"] as? String) ?? "Sahabat",
            avatarHue: (myProfRow?["avatar_hue"] as? Int) ?? 162
        )

        // 2. Active Membership
        let memSelfData = try await requestREST(
            path: "rest/v1/circle_members",
            query: [
                URLQueryItem(name: "user_id", value: "eq.\(myID.uuidString)"),
                URLQueryItem(name: "select", value: "circle_id,role")
            ]
        )
        let memSelfRows = (try? JSONSerialization.jsonObject(with: memSelfData) as? [[String: Any]]) ?? []
        guard let activeMem = memSelfRows.first,
              let cidStr = activeMem["circle_id"] as? String,
              let cid = UUID(uuidString: cidStr) else {
            let emptySnap = FaithCircleDashboardSnapshot(
                profile: myProfile,
                circle: nil,
                members: [],
                khatamPlan: nil,
                latestSharedAyah: nil,
                recentSharedAyahs: [],
                prayerRequests: [],
                recentNudges: [],
                liveReaders: [],
                updatedAt: Date()
            )
            withStateLock { cachedSnapshot = emptySnap }
            return emptySnap
        }

        let myRole = (activeMem["role"] as? String) ?? "member"

        // 3. Circle Room + Members + Today's Progress + Khatam + Shared Ayahs + Prayer Requests + Nudges in parallel
        let todayKey = Self.todaySQLKey()
        async let circleFetch = requestREST(
            path: "rest/v1/circles",
            query: [URLQueryItem(name: "id", value: "eq.\(cid.uuidString)"), URLQueryItem(name: "select", value: "*")]
        )
        async let membersFetch = requestREST(
            path: "rest/v1/circle_members",
            query: [
                URLQueryItem(name: "circle_id", value: "eq.\(cid.uuidString)"),
                URLQueryItem(name: "select", value: "user_id,role,joined_at,profiles(id,display_name,avatar_hue)"),
                URLQueryItem(name: "order", value: "joined_at.asc")
            ]
        )
        async let progressFetch = requestREST(
            path: "rest/v1/daily_shared_progress",
            query: [
                URLQueryItem(name: "circle_id", value: "eq.\(cid.uuidString)"),
                URLQueryItem(name: "day_key", value: "eq.\(todayKey)"),
                URLQueryItem(name: "select", value: "*")
            ]
        )
        async let plansFetch = requestREST(
            path: "rest/v1/shared_khatam_plans",
            query: [
                URLQueryItem(name: "circle_id", value: "eq.\(cid.uuidString)"),
                URLQueryItem(name: "is_active", value: "eq.true"),
                URLQueryItem(name: "order", value: "started_at.desc"),
                URLQueryItem(name: "limit", value: "1")
            ]
        )
        async let ayahsFetch = requestREST(
            path: "rest/v1/shared_ayahs",
            query: [
                URLQueryItem(name: "circle_id", value: "eq.\(cid.uuidString)"),
                URLQueryItem(name: "order", value: "created_at.desc"),
                URLQueryItem(name: "limit", value: "10")
            ]
        )
        async let prayersFetch = requestREST(
            path: "rest/v1/prayer_requests",
            query: [
                URLQueryItem(name: "circle_id", value: "eq.\(cid.uuidString)"),
                URLQueryItem(name: "is_active", value: "eq.true"),
                URLQueryItem(name: "order", value: "updated_at.desc")
            ]
        )
        async let myAamiinsFetch = requestREST(
            path: "rest/v1/prayer_aamiins",
            query: [
                URLQueryItem(name: "circle_id", value: "eq.\(cid.uuidString)"),
                URLQueryItem(name: "sender_id", value: "eq.\(myID.uuidString)"),
                URLQueryItem(name: "select", value: "prayer_request_id")
            ]
        )
        async let nudgesFetch = requestREST(
            path: "rest/v1/nudges",
            query: [
                URLQueryItem(name: "circle_id", value: "eq.\(cid.uuidString)"),
                URLQueryItem(name: "order", value: "created_at.desc"),
                URLQueryItem(name: "limit", value: "12")
            ]
        )

        let (cData, mData, pData, plData, aData, prData, amData, nData) = try await (
            circleFetch, membersFetch, progressFetch, plansFetch, ayahsFetch, prayersFetch, myAamiinsFetch, nudgesFetch
        )

        guard let cRow = ((try? JSONSerialization.jsonObject(with: cData) as? [[String: Any]]) ?? []).first else {
            throw FaithCircleError.circleNotFound
        }

        let room = FaithCircleRoom(
            id: cid,
            name: (cRow["name"] as? String) ?? "Faith Circle",
            inviteCode: ((cRow["invite_code"] as? String) ?? "HALAQA").trimmingCharacters(in: .whitespaces),
            creatorID: UUID(uuidString: (cRow["creator_id"] as? String) ?? "") ?? myID,
            isLocked: (cRow["is_locked"] as? Bool) ?? false,
            maxMembers: (cRow["max_members"] as? Int) ?? CircleConfig.maxCircleMembers,
            isAdmin: myRole == "admin",
            createdAt: Self.parseDate(cRow["created_at"])
        )

        let progRows = (try? JSONSerialization.jsonObject(with: pData) as? [[String: Any]]) ?? []
        var progByUser: [UUID: [String: Any]] = [:]
        for pr in progRows {
            if let uStr = pr["user_id"] as? String, let u = UUID(uuidString: uStr) {
                progByUser[u] = pr
            }
        }

        let liveMap = withStateLock { livePresenceByUserID }

        let memRows = (try? JSONSerialization.jsonObject(with: mData) as? [[String: Any]]) ?? []
        let rings: [FaithCircleMemberRing] = memRows.compactMap { row in
            guard let uStr = row["user_id"] as? String, let uid = UUID(uuidString: uStr) else { return nil }
            let profObj = row["profiles"] as? [String: Any]
            let dName = (profObj?["display_name"] as? String) ?? "Sahabat"
            let hue = (profObj?["avatar_hue"] as? Int) ?? 162
            let prog = progByUser[uid]
            let ratio: Double = {
                if let num = prog?["completion_ratio"] as? Double { return num }
                if let str = prog?["completion_ratio"] as? String, let num = Double(str) { return num }
                return 0.0
            }()
            let streak = (prog?["streak_days"] as? Int) ?? 0
            let awake = (prog?["awake_for_fajr"] as? Bool) ?? false
            let presence = liveMap[uid]
            return FaithCircleMemberRing(
                id: uid,
                displayName: dName,
                role: (row["role"] as? String) ?? "member",
                avatarHue: hue,
                completionRatio: min(1.0, max(0.0, ratio)),
                streakDays: streak,
                awakeForFajr: awake,
                isReadingQuranNow: presence != nil,
                activeSurahNumber: presence?.surahNumber,
                updatedAt: Self.parseDate(prog?["updated_at"]),
                isCurrentUser: uid == myID
            )
        }

        var activePlan: FaithCircleKhatamPlan? = nil
        if let plRow = ((try? JSONSerialization.jsonObject(with: plData) as? [[String: Any]]) ?? []).first,
           let plIDStr = plRow["id"] as? String,
           let plID = UUID(uuidString: plIDStr) {
            let unitData = try await requestREST(
                path: "rest/v1/shared_khatam_assignments",
                query: [
                    URLQueryItem(name: "plan_id", value: "eq.\(plID.uuidString)"),
                    URLQueryItem(name: "order", value: "unit_number.asc")
                ]
            )
            let unitRows = (try? JSONSerialization.jsonObject(with: unitData) as? [[String: Any]]) ?? []
            let mType = FaithCircleMissionType(rawValue: (plRow["mission_type"] as? String) ?? "") ?? .khatam30Juz
            let parsedUnits: [FaithCircleKhatamUnit] = unitRows.compactMap { ur in
                guard let uidStr = ur["id"] as? String, let rowID = UUID(uuidString: uidStr),
                      let uNum = ur["unit_number"] as? Int,
                      let sPage = ur["start_page"] as? Int,
                      let ePage = ur["end_page"] as? Int else { return nil }
                let claimedID = (ur["claimed_by"] as? String).flatMap(UUID.init(uuidString:))
                let claimedName = (ur["claimed_by_name"] as? String)
                    ?? rings.first(where: { $0.id == claimedID })?.firstName
                return FaithCircleKhatamUnit(
                    id: rowID,
                    unitNumber: uNum,
                    startPage: sPage,
                    endPage: ePage,
                    claimedByID: claimedID,
                    claimedByName: claimedName,
                    pagesReadCount: (ur["pages_read_count"] as? Int) ?? 0,
                    isCompleted: (ur["is_completed"] as? Bool) ?? false
                )
            }
            activePlan = FaithCircleKhatamPlan(
                id: plID,
                circleID: cid,
                missionType: mType,
                title: (plRow["title"] as? String) ?? mType.title(for: .indonesian),
                isActive: true,
                startedAt: Self.parseDate(plRow["started_at"]),
                units: parsedUnits.isEmpty ? FaithCircleMushafPartition.buildDefaultUnits(for: mType, circleID: cid) : parsedUnits
            )
        }

        let ayahRows = (try? JSONSerialization.jsonObject(with: aData) as? [[String: Any]]) ?? []
        let sharedAyahs: [FaithCircleSharedAyah] = ayahRows.compactMap { ar in
            guard let idStr = ar["id"] as? String, let aid = UUID(uuidString: idStr),
                  let sNum = ar["surah_number"] as? Int,
                  let aNum = ar["ayah_number"] as? Int else { return nil }
            let tag = (ar["reflection_tag"] as? String).flatMap(FaithCircleReflectionTag.init(rawValue:))
            return FaithCircleSharedAyah(
                id: aid,
                circleID: cid,
                senderID: UUID(uuidString: (ar["sender_id"] as? String) ?? "") ?? myID,
                senderName: (ar["sender_name"] as? String) ?? "Sahabat",
                surahNumber: sNum,
                ayahNumber: aNum,
                reflectionTag: tag,
                createdAt: Self.parseDate(ar["created_at"])
            )
        }

        let aamiinRows = (try? JSONSerialization.jsonObject(with: amData) as? [[String: Any]]) ?? []
        let saidSet: Set<UUID> = Set(aamiinRows.compactMap { ($0["prayer_request_id"] as? String).flatMap(UUID.init(uuidString:)) })

        let prayerRows = (try? JSONSerialization.jsonObject(with: prData) as? [[String: Any]]) ?? []
        let prayers: [FaithCirclePrayerRequest] = prayerRows.compactMap { pr in
            guard let idStr = pr["id"] as? String, let pid = UUID(uuidString: idStr),
                  let catStr = pr["category_key"] as? String,
                  let cat = FaithCirclePrayerCategory(rawValue: catStr) else { return nil }
            let rawCustom = (pr["custom_text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            return FaithCirclePrayerRequest(
                id: pid,
                circleID: cid,
                userID: UUID(uuidString: (pr["user_id"] as? String) ?? "") ?? myID,
                userName: (pr["user_name"] as? String) ?? "Sahabat",
                customText: (rawCustom?.isEmpty == false) ? rawCustom : nil,
                category: cat,
                aamiinCount: (pr["aamiin_count"] as? Int) ?? 0,
                hasCurrentUserSaidAamiin: saidSet.contains(pid),
                createdAt: Self.parseDate(pr["created_at"]),
                updatedAt: Self.parseDate(pr["updated_at"])
            )
        }

        let nudgeRows = (try? JSONSerialization.jsonObject(with: nData) as? [[String: Any]]) ?? []
        let nudges: [FaithCircleNudgeEvent] = nudgeRows.compactMap { nr in
            guard let idStr = nr["id"] as? String, let nid = UUID(uuidString: idStr),
                  let pStr = nr["preset_key"] as? String,
                  let preset = FaithCircleNudgePreset(rawValue: pStr) else { return nil }
            return FaithCircleNudgeEvent(
                id: nid,
                circleID: cid,
                senderID: UUID(uuidString: (nr["sender_id"] as? String) ?? "") ?? myID,
                senderName: (nr["sender_name"] as? String) ?? "Sahabat",
                recipientID: UUID(uuidString: (nr["recipient_id"] as? String) ?? "") ?? myID,
                preset: preset,
                createdAt: Self.parseDate(nr["created_at"])
            )
        }

        let snap = FaithCircleDashboardSnapshot(
            profile: myProfile,
            circle: room,
            members: rings,
            khatamPlan: activePlan,
            latestSharedAyah: sharedAyahs.first,
            recentSharedAyahs: sharedAyahs,
            prayerRequests: prayers,
            recentNudges: nudges,
            liveReaders: Array(liveMap.values).sorted(by: { $0.since > $1.since }),
            updatedAt: Date()
        )
        withStateLock { cachedSnapshot = snap }
        await connectRealtimeIfNeeded(circleID: cid)
        return snap
    }

    func syncDailyProgress(
        completionRatio: Double,
        activeCategoriesCount: Int,
        streakDays: Int,
        awakeForFajr: Bool
    ) async throws -> FaithCircleDashboardSnapshot {
        let session = try await ensureAuthenticated()
        guard let cid = currentCircleID else { return cachedSnapshot }
        let ratioRounded = (min(1.0, max(0.0, completionRatio)) * 1000).rounded() / 1000.0
        var payload: [String: Any] = [
            "circle_id": cid.uuidString,
            "user_id": session.userID.uuidString,
            "day_key": Self.todaySQLKey(),
            "completion_ratio": ratioRounded,
            "active_categories_count": max(1, min(5, activeCategoriesCount)),
            "streak_days": max(0, streakDays),
            "updated_at": Self.isoFormatter.string(from: Date())
        ]
        if awakeForFajr {
            payload["awake_for_fajr"] = true
        }
        _ = try await requestREST(
            path: "rest/v1/daily_shared_progress",
            method: "POST",
            query: [URLQueryItem(name: "on_conflict", value: "circle_id,user_id,day_key")],
            body: payload,
            prefer: "resolution=merge-duplicates,return=minimal"
        )
        return try await refreshDashboard()
    }

    func markAwakeForFajr() async throws -> FaithCircleDashboardSnapshot {
        let meRing = withStateLock { cachedSnapshot.members.first(where: \.isCurrentUser) }
        return try await syncDailyProgress(
            completionRatio: meRing?.completionRatio ?? 0.25,
            activeCategoriesCount: 2,
            streakDays: meRing?.streakDays ?? 1,
            awakeForFajr: true
        )
    }

    func startSharedMission(type: FaithCircleMissionType, title: String) async throws -> FaithCircleKhatamPlan {
        let session = try await ensureAuthenticated()
        guard let cid = currentCircleID else { throw FaithCircleError.circleNotFound }

        _ = try? await requestREST(
            path: "rest/v1/shared_khatam_plans",
            method: "PATCH",
            query: [
                URLQueryItem(name: "circle_id", value: "eq.\(cid.uuidString)"),
                URLQueryItem(name: "is_active", value: "eq.true")
            ],
            body: ["is_active": false],
            prefer: "return=minimal"
        )

        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? type.title(for: .indonesian)
            : String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(48))

        let planData = try await requestREST(
            path: "rest/v1/shared_khatam_plans",
            method: "POST",
            body: [
                "circle_id": cid.uuidString,
                "mission_type": type.rawValue,
                "title": cleanTitle,
                "is_active": true,
                "created_by": session.userID.uuidString
            ],
            prefer: "return=representation"
        )
        guard let plRow = ((try? JSONSerialization.jsonObject(with: planData) as? [[String: Any]]) ?? []).first,
              let plIDStr = plRow["id"] as? String,
              let plID = UUID(uuidString: plIDStr) else {
            throw FaithCircleError.networkFailure("Gagal membuat rencana khatam bersama.")
        }

        let defaultUnits = FaithCircleMushafPartition.buildDefaultUnits(for: type, circleID: cid)
        let batchRows: [[String: Any]] = defaultUnits.map { u in
            [
                "plan_id": plID.uuidString,
                "circle_id": cid.uuidString,
                "unit_number": u.unitNumber,
                "start_page": u.startPage,
                "end_page": u.endPage,
                "pages_read_count": 0,
                "is_completed": false
            ]
        }
        _ = try await requestREST(
            path: "rest/v1/shared_khatam_assignments",
            method: "POST",
            body: batchRows,
            prefer: "return=minimal"
        )

        let snap = try await refreshDashboard()
        guard let created = snap.khatamPlan else { throw FaithCircleError.circleNotFound }
        return created
    }

    func claimKhatamUnit(unitNumber: Int) async throws -> FaithCircleKhatamPlan {
        let session = try await ensureAuthenticated()
        let (plan, myName) = withStateLock {
            let short = cachedSnapshot.profile.displayName.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? cachedSnapshot.profile.displayName
            return (cachedSnapshot.khatamPlan, short)
        }
        guard let plan, let unit = plan.units.first(where: { $0.unitNumber == unitNumber }) else {
            throw FaithCircleError.circleNotFound
        }

        let isUnclaiming = (unit.claimedByID == session.userID && !unit.isCompleted)
        let body: [String: Any] = isUnclaiming
            ? ["claimed_by": NSNull(), "claimed_by_name": NSNull(), "updated_at": Self.isoFormatter.string(from: Date())]
            : ["claimed_by": session.userID.uuidString, "claimed_by_name": myName, "updated_at": Self.isoFormatter.string(from: Date())]

        _ = try await requestREST(
            path: "rest/v1/shared_khatam_assignments",
            method: "PATCH",
            query: [URLQueryItem(name: "id", value: "eq.\(unit.id.uuidString)")],
            body: body,
            prefer: "return=minimal"
        )
        let snap = try await refreshDashboard()
        guard let refreshed = snap.khatamPlan else { throw FaithCircleError.circleNotFound }
        return refreshed
    }

    func autoAssignUnclaimedUnits() async throws -> FaithCircleKhatamPlan {
        let (plan, members) = withStateLock { (cachedSnapshot.khatamPlan, cachedSnapshot.members) }
        guard let plan, !members.isEmpty else { throw FaithCircleError.circleNotFound }

        var idx = 0
        for unit in plan.units where unit.claimedByID == nil && !unit.isCompleted {
            let member = members[idx % members.count]
            idx += 1
            _ = try? await requestREST(
                path: "rest/v1/shared_khatam_assignments",
                method: "PATCH",
                query: [URLQueryItem(name: "id", value: "eq.\(unit.id.uuidString)")],
                body: [
                    "claimed_by": member.id.uuidString,
                    "claimed_by_name": member.firstName
                ],
                prefer: "return=minimal"
            )
        }
        let snap = try await refreshDashboard()
        guard let refreshed = snap.khatamPlan else { throw FaithCircleError.circleNotFound }
        return refreshed
    }

    func recordMushafPagesRead(_ pages: Set<Int>) async throws -> FaithCircleKhatamPlan? {
        guard !pages.isEmpty else { return nil }
        let session = try await ensureAuthenticated()
        let (plan, myShort) = withStateLock {
            let short = cachedSnapshot.profile.displayName.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? cachedSnapshot.profile.displayName
            return (cachedSnapshot.khatamPlan, short)
        }
        guard let plan else { return nil }

        var mutated = false
        for unit in plan.units where (unit.claimedByID == session.userID || unit.claimedByID == nil) && !unit.isCompleted {
            let countInUnit = pages.filter { $0 >= unit.startPage && $0 <= unit.endPage }.count
            guard countInUnit > unit.pagesReadCount else { continue }
            let nextCount = min(unit.totalPages, countInUnit)
            _ = try? await requestREST(
                path: "rest/v1/shared_khatam_assignments",
                method: "PATCH",
                query: [URLQueryItem(name: "id", value: "eq.\(unit.id.uuidString)")],
                body: [
                    "claimed_by": session.userID.uuidString,
                    "claimed_by_name": myShort,
                    "pages_read_count": nextCount,
                    "is_completed": nextCount >= unit.totalPages,
                    "updated_at": Self.isoFormatter.string(from: Date())
                ],
                prefer: "return=minimal"
            )
            mutated = true
        }
        if mutated {
            return try await refreshDashboard().khatamPlan
        }
        return nil
    }

    func shareAyahOfTheMoment(
        surahNumber: Int,
        ayahNumber: Int,
        reflectionTag: FaithCircleReflectionTag?
    ) async throws -> FaithCircleSharedAyah {
        let session = try await ensureAuthenticated()
        let (cid, senderName) = withStateLock { (cachedSnapshot.circle?.id, cachedSnapshot.profile.displayName) }
        guard let cid else { throw FaithCircleError.circleNotFound }

        var body: [String: Any] = [
            "circle_id": cid.uuidString,
            "sender_id": session.userID.uuidString,
            "sender_name": senderName,
            "surah_number": max(1, min(114, surahNumber)),
            "ayah_number": max(1, ayahNumber)
        ]
        if let reflectionTag {
            body["reflection_tag"] = reflectionTag.rawValue
        }
        _ = try await requestREST(
            path: "rest/v1/shared_ayahs",
            method: "POST",
            body: body,
            prefer: "return=minimal"
        )
        let snap = try await refreshDashboard()
        if let latest = snap.latestSharedAyah {
            return latest
        }
        throw FaithCircleError.networkFailure("Gagal membagikan ayat.")
    }

    func upsertMyPrayerRequest(
        customText: String,
        category: FaithCirclePrayerCategory
    ) async throws -> FaithCirclePrayerRequest {
        let session = try await ensureAuthenticated()
        let (cid, myName) = withStateLock { (cachedSnapshot.circle?.id, cachedSnapshot.profile.displayName) }
        guard let cid else { throw FaithCircleError.circleNotFound }
        let cleanText = String(customText.trimmingCharacters(in: .whitespacesAndNewlines).prefix(180))

        var payload: [String: Any] = [
            "circle_id": cid.uuidString,
            "user_id": session.userID.uuidString,
            "user_name": myName,
            "category_key": category.rawValue,
            "is_active": true,
            "updated_at": Self.isoFormatter.string(from: Date())
        ]
        if !cleanText.isEmpty {
            payload["custom_text"] = cleanText
        }

        do {
            _ = try await requestREST(
                path: "rest/v1/prayer_requests",
                method: "POST",
                query: [URLQueryItem(name: "on_conflict", value: "circle_id,user_id")],
                body: payload,
                prefer: "resolution=merge-duplicates,return=minimal"
            )
        } catch {
            // Graceful fallback if `custom_text` column hasn't been added yet
            payload.removeValue(forKey: "custom_text")
            _ = try await requestREST(
                path: "rest/v1/prayer_requests",
                method: "POST",
                query: [URLQueryItem(name: "on_conflict", value: "circle_id,user_id")],
                body: payload,
                prefer: "resolution=merge-duplicates,return=minimal"
            )
        }
        let snap = try await refreshDashboard()
        if var mine = snap.prayerRequests.first(where: { $0.userID == session.userID }) {
            if mine.customText == nil && !cleanText.isEmpty {
                mine.customText = cleanText
            }
            return mine
        }
        throw FaithCircleError.networkFailure("Gagal menyimpan Titip Doa.")
    }

    func clearMyPrayerRequest() async throws {
        let session = try await ensureAuthenticated()
        guard let cid = currentCircleID else { return }
        _ = try await requestREST(
            path: "rest/v1/prayer_requests",
            method: "DELETE",
            query: [
                URLQueryItem(name: "circle_id", value: "eq.\(cid.uuidString)"),
                URLQueryItem(name: "user_id", value: "eq.\(session.userID.uuidString)")
            ]
        )
        _ = try? await refreshDashboard()
    }

    func sayAamiin(prayerRequestID: UUID) async throws -> FaithCirclePrayerRequest {
        _ = try await requestREST(
            path: "rest/v1/rpc/say_aamiin_to_prayer",
            method: "POST",
            body: ["p_prayer_request_id": prayerRequestID.uuidString]
        )
        let snap = try await refreshDashboard()
        if let target = snap.prayerRequests.first(where: { $0.id == prayerRequestID }) {
            return target
        }
        throw FaithCircleError.circleNotFound
    }

    func sendGentleNudge(to recipientID: UUID, preset: FaithCircleNudgePreset) async throws -> FaithCircleNudgeEvent {
        let session = try await ensureAuthenticated()
        let now = Date().timeIntervalSince1970
        let (cid, senderName, lastSent) = withStateLock {
            (cachedSnapshot.circle?.id, cachedSnapshot.profile.displayName, lastNudgeAtByRecipient[recipientID])
        }

        guard let cid else { throw FaithCircleError.circleNotFound }
        if let lastSent, (now - lastSent) < CircleConfig.nudgeCooldownSeconds {
            throw FaithCircleError.nudgeOnCooldown(remainingSeconds: Int(CircleConfig.nudgeCooldownSeconds - (now - lastSent)))
        }

        _ = try await requestREST(
            path: "rest/v1/nudges",
            method: "POST",
            body: [
                "circle_id": cid.uuidString,
                "sender_id": session.userID.uuidString,
                "sender_name": senderName,
                "recipient_id": recipientID.uuidString,
                "preset_key": preset.rawValue
            ],
            prefer: "return=minimal"
        )
        withStateLock { lastNudgeAtByRecipient[recipientID] = now }
        let snap = try await refreshDashboard()
        return snap.recentNudges.first ?? FaithCircleNudgeEvent(
            id: UUID(), circleID: cid, senderID: session.userID,
            senderName: senderName, recipientID: recipientID, preset: preset, createdAt: Date()
        )
    }

    // MARK: - 4. Supabase Phoenix Realtime v2 WebSocket (Postgres Changes + Live Mushaf Presence!)

    private func connectRealtimeIfNeeded(circleID: UUID?) async {
        guard let circleID else {
            await unsubscribeRealtime()
            return
        }
        let alreadyConnected = withStateLock { activeRealtimeCircleID == circleID && webSocketTask != nil }
        if alreadyConnected { return }

        await unsubscribeRealtime()
        guard let session = try? await ensureAuthenticated() else { return }

        var wsComps = URLComponents(url: baseURL.appendingPathComponent("realtime/v1/websocket"), resolvingAgainstBaseURL: false)
        wsComps?.scheme = (baseURL.scheme == "http") ? "ws" : "wss"
        wsComps?.queryItems = [
            URLQueryItem(name: "apikey", value: anonKey),
            URLQueryItem(name: "vsn", value: "1.0.0")
        ]
        guard let wsURL = wsComps?.url else { return }

        let task = urlSession.webSocketTask(with: wsURL)
        withStateLock {
            self.webSocketTask = task
            self.activeRealtimeCircleID = circleID
        }
        task.resume()

        let topic = "realtime:faith_circle:\(circleID.uuidString)"
        let joinPayload: [String: Any] = [
            "topic": topic,
            "event": "phx_join",
            "payload": [
                "config": [
                    "broadcast": ["self": false],
                    "presence": ["key": session.userID.uuidString],
                    "postgres_changes": [
                        ["event": "*", "schema": "public", "table": "daily_shared_progress", "filter": "circle_id=eq.\(circleID.uuidString)"],
                        ["event": "*", "schema": "public", "table": "shared_ayahs", "filter": "circle_id=eq.\(circleID.uuidString)"],
                        ["event": "*", "schema": "public", "table": "prayer_requests", "filter": "circle_id=eq.\(circleID.uuidString)"],
                        ["event": "*", "schema": "public", "table": "shared_khatam_assignments", "filter": "circle_id=eq.\(circleID.uuidString)"],
                        ["event": "*", "schema": "public", "table": "nudges", "filter": "circle_id=eq.\(circleID.uuidString)"],
                        ["event": "*", "schema": "public", "table": "circle_members", "filter": "circle_id=eq.\(circleID.uuidString)"]
                    ]
                ],
                "access_token": session.accessToken
            ],
            "ref": nextPhoenixRef()
        ]
        await sendPhoenixJSON(joinPayload)

        heartbeatTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 25_000_000_000)
                guard !Task.isCancelled, let self else { break }
                await self.sendPhoenixJSON([
                    "topic": "phoenix",
                    "event": "heartbeat",
                    "payload": [:],
                    "ref": self.nextPhoenixRef()
                ])
            }
        }

        receiveTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let ws = self.currentWebSocket else { break }
                do {
                    let msg = try await ws.receive()
                    if case .string(let text) = msg {
                        self.handlePhoenixFrame(text)
                    }
                } catch {
                    break
                }
            }
        }
    }

    private var currentWebSocket: URLSessionWebSocketTask? {
        stateLock.lock()
        defer { stateLock.unlock() }
        return webSocketTask
    }

    private func nextPhoenixRef() -> String {
        stateLock.lock()
        defer { stateLock.unlock() }
        phoenixRefCounter += 1
        return "\(phoenixRefCounter)"
    }

    private func sendPhoenixJSON(_ dict: [String: Any]) async {
        guard let ws = currentWebSocket,
              let data = try? JSONSerialization.data(withJSONObject: dict),
              let text = String(data: data, encoding: .utf8) else { return }
        try? await ws.send(.string(text))
    }

    private func handlePhoenixFrame(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let event = json["event"] as? String else { return }

        if event == "postgres_changes" {
            stateLock.lock()
            let cb = onRemoteChangeCallback
            stateLock.unlock()
            cb?()
        } else if event == "presence_state", let payload = json["payload"] as? [String: Any] {
            var nextMap: [UUID: FaithCircleLivePresenceMember] = [:]
            for (key, val) in payload {
                guard let uid = UUID(uuidString: key),
                      let dict = val as? [String: Any],
                      let metas = dict["metas"] as? [[String: Any]],
                      let firstMeta = metas.first,
                      (firstMeta["reading_quran"] as? Bool) == true else { continue }
                let dName = (firstMeta["display_name"] as? String) ?? "Sahabat"
                let sNum = firstMeta["surah_number"] as? Int
                nextMap[uid] = FaithCircleLivePresenceMember(id: uid, displayName: dName, surahNumber: sNum, since: Date())
            }
            stateLock.lock()
            livePresenceByUserID = nextMap
            let cb = onRemoteChangeCallback
            stateLock.unlock()
            cb?()
        } else if event == "presence_diff", let payload = json["payload"] as? [String: Any] {
            stateLock.lock()
            var nextMap = livePresenceByUserID
            if let leaves = payload["leaves"] as? [String: Any] {
                for key in leaves.keys {
                    if let uid = UUID(uuidString: key) {
                        nextMap.removeValue(forKey: uid)
                    }
                }
            }
            if let joins = payload["joins"] as? [String: Any] {
                for (key, val) in joins {
                    guard let uid = UUID(uuidString: key),
                          let dict = val as? [String: Any],
                          let metas = dict["metas"] as? [[String: Any]],
                          let firstMeta = metas.first else { continue }
                    if (firstMeta["reading_quran"] as? Bool) == true {
                        let dName = (firstMeta["display_name"] as? String) ?? "Sahabat"
                        let sNum = firstMeta["surah_number"] as? Int
                        nextMap[uid] = FaithCircleLivePresenceMember(id: uid, displayName: dName, surahNumber: sNum, since: Date())
                    } else {
                        nextMap.removeValue(forKey: uid)
                    }
                }
            }
            livePresenceByUserID = nextMap
            let cb = onRemoteChangeCallback
            stateLock.unlock()
            cb?()
        }
    }

    func setMushafReadingPresence(isOpen: Bool, surahNumber: Int?) async {
        let (cid, myName) = withStateLock {
            (activeRealtimeCircleID ?? cachedSnapshot.circle?.id, cachedSnapshot.profile.displayName)
        }
        guard let cid else { return }

        await connectRealtimeIfNeeded(circleID: cid)
        let topic = "realtime:faith_circle:\(cid.uuidString)"
        if isOpen {
            var meta: [String: Any] = [
                "reading_quran": true,
                "display_name": myName,
                "online_at": Self.isoFormatter.string(from: Date())
            ]
            if let surahNumber {
                meta["surah_number"] = surahNumber
            }
            await sendPhoenixJSON([
                "topic": topic,
                "event": "presence",
                "payload": [
                    "type": "presence",
                    "event": "track",
                    "payload": meta
                ],
                "ref": nextPhoenixRef()
            ])
        } else {
            await sendPhoenixJSON([
                "topic": topic,
                "event": "presence",
                "payload": [
                    "type": "presence",
                    "event": "untrack"
                ],
                "ref": nextPhoenixRef()
            ])
        }
    }

    func subscribeRealtime(onRemoteChange: @escaping @Sendable () -> Void) async {
        let cid = withStateLock { () -> UUID? in
            onRemoteChangeCallback = onRemoteChange
            return cachedSnapshot.circle?.id
        }
        await connectRealtimeIfNeeded(circleID: cid)
    }

    func unsubscribeRealtime() async {
        let (hb, rx, ws) = withStateLock { () -> (Task<Void, Never>?, Task<Void, Never>?, URLSessionWebSocketTask?) in
            let a = heartbeatTask
            let b = receiveTask
            let c = webSocketTask
            heartbeatTask = nil
            receiveTask = nil
            webSocketTask = nil
            activeRealtimeCircleID = nil
            return (a, b, c)
        }

        hb?.cancel()
        rx?.cancel()
        ws?.cancel(with: .goingAway, reason: nil)
    }
}
