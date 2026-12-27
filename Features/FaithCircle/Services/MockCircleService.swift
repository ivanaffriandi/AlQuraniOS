import Foundation

// MARK: - Rich Persistent Local-First Mock Circle Service (Active Whenever SUPABASE_URL Is Empty)

final class MockCircleService: CircleServiceProtocol {
    var isLiveBackend: Bool { false }

    private struct PersistedMockDatabase: Codable {
        var snapshot: FaithCircleDashboardSnapshot
        var lastNudgeSentAtByMember: [String: Double]
        var readPagesByUnit: [Int: [Int]]
    }

    private let lock = NSLock()
    private var db: PersistedMockDatabase
    private var realtimeCallback: (@Sendable () -> Void)?

    private func withSyncLock<T>(_ block: () throws -> T) rethrows -> T {
        lock.lock()
        defer { lock.unlock() }
        return try block()
    }

    private static var persistenceURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("faith-circle-mock-v1.json", isDirectory: false)
    }

    init() {
        if let data = try? Data(contentsOf: Self.persistenceURL),
           let loaded = try? JSONDecoder().decode(PersistedMockDatabase.self, from: data) {
            self.db = loaded
        } else {
            let seeded = Self.buildInitialSeed(preferredName: "Sahabat")
            self.db = PersistedMockDatabase(
                snapshot: seeded,
                lastNudgeSentAtByMember: [:],
                readPagesByUnit: [:]
            )
            Self.persist(self.db)
        }
    }

    private static func persist(_ state: PersistedMockDatabase) {
        guard let encoded = try? JSONEncoder().encode(state) else { return }
        try? encoded.write(to: persistenceURL, options: .atomic)
    }

    private func saveLocked() {
        db.snapshot.updatedAt = Date()
        Self.persist(db)
    }

    private static func buildInitialSeed(preferredName: String) -> FaithCircleDashboardSnapshot {
        let cleanName = preferredName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Sahabat" : preferredName.trimmingCharacters(in: .whitespacesAndNewlines)
        let myID = UUID(uuidString: "11111111-2222-3333-4444-555555555501") ?? UUID()
        let aisyahID = UUID(uuidString: "11111111-2222-3333-4444-555555555502") ?? UUID()
        let farhanID = UUID(uuidString: "11111111-2222-3333-4444-555555555503") ?? UUID()
        let zahraID = UUID(uuidString: "11111111-2222-3333-4444-555555555504") ?? UUID()
        let circleID = UUID(uuidString: "99999999-8888-7777-6666-555555555500") ?? UUID()
        let now = Date()

        let meProfile = FaithCircleProfile(id: myID, displayName: cleanName, avatarHue: 162)
        let room = FaithCircleRoom(
            id: circleID,
            name: "Halaqah Subuh",
            inviteCode: "SKN482",
            creatorID: myID,
            isLocked: false,
            maxMembers: CircleConfig.maxCircleMembers,
            isAdmin: true,
            createdAt: now.addingTimeInterval(-86400 * 14)
        )

        let members: [FaithCircleMemberRing] = [
            FaithCircleMemberRing(
                id: myID,
                displayName: cleanName,
                role: "admin",
                avatarHue: 162,
                completionRatio: 0.65,
                streakDays: 12,
                awakeForFajr: true,
                isReadingQuranNow: false,
                activeSurahNumber: nil,
                updatedAt: now,
                isCurrentUser: true
            ),
            FaithCircleMemberRing(
                id: aisyahID,
                displayName: "Aisyah N.",
                role: "member",
                avatarHue: 204,
                completionRatio: 0.88,
                streakDays: 19,
                awakeForFajr: true,
                isReadingQuranNow: true,
                activeSurahNumber: 18,
                updatedAt: now.addingTimeInterval(-420),
                isCurrentUser: false
            ),
            FaithCircleMemberRing(
                id: farhanID,
                displayName: "Farhan R.",
                role: "member",
                avatarHue: 38,
                completionRatio: 0.52,
                streakDays: 9,
                awakeForFajr: false,
                isReadingQuranNow: false,
                activeSurahNumber: nil,
                updatedAt: now.addingTimeInterval(-1800),
                isCurrentUser: false
            ),
            FaithCircleMemberRing(
                id: zahraID,
                displayName: "Zahra M.",
                role: "member",
                avatarHue: 274,
                completionRatio: 1.0,
                streakDays: 24,
                awakeForFajr: true,
                isReadingQuranNow: true,
                activeSurahNumber: 67,
                updatedAt: now.addingTimeInterval(-180),
                isCurrentUser: false
            )
        ]

        var units = FaithCircleMushafPartition.buildDefaultUnits(for: .khatam30Juz, circleID: circleID)
        for idx in units.indices {
            switch units[idx].unitNumber {
            case 1, 2:
                units[idx].claimedByID = aisyahID
                units[idx].claimedByName = "Aisyah"
                units[idx].pagesReadCount = units[idx].totalPages
                units[idx].isCompleted = true
            case 3, 4:
                units[idx].claimedByID = zahraID
                units[idx].claimedByName = "Zahra"
                units[idx].pagesReadCount = units[idx].totalPages
                units[idx].isCompleted = true
            case 5:
                units[idx].claimedByID = farhanID
                units[idx].claimedByName = "Farhan"
                units[idx].pagesReadCount = 14
                units[idx].isCompleted = false
            case 6:
                units[idx].claimedByID = myID
                units[idx].claimedByName = cleanName.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? cleanName
                units[idx].pagesReadCount = 11
                units[idx].isCompleted = false
            case 7:
                units[idx].claimedByID = aisyahID
                units[idx].claimedByName = "Aisyah"
                units[idx].pagesReadCount = 16
                units[idx].isCompleted = false
            default:
                break
            }
        }

        let khatam = FaithCircleKhatamPlan(
            id: UUID(),
            circleID: circleID,
            missionType: .khatam30Juz,
            title: "Patungan Khatam Bulan Ini",
            isActive: true,
            startedAt: now.addingTimeInterval(-86400 * 6),
            units: units
        )

        let ayah1 = FaithCircleSharedAyah(
            id: UUID(),
            circleID: circleID,
            senderID: zahraID,
            senderName: "Zahra M.",
            surahNumber: 94,
            ayahNumber: 5,
            reflectionTag: .hope,
            createdAt: now.addingTimeInterval(-2100)
        )
        let ayah2 = FaithCircleSharedAyah(
            id: UUID(),
            circleID: circleID,
            senderID: aisyahID,
            senderName: "Aisyah N.",
            surahNumber: 13,
            ayahNumber: 28,
            reflectionTag: .calming,
            createdAt: now.addingTimeInterval(-14400)
        )

        let prayers: [FaithCirclePrayerRequest] = [
            FaithCirclePrayerRequest(
                id: UUID(),
                circleID: circleID,
                userID: aisyahID,
                userName: "Aisyah N.",
                customText: "Pray for my parents' health and peace at home this week.",
                category: .parentsFamily,
                aamiinCount: 3,
                hasCurrentUserSaidAamiin: false,
                createdAt: now.addingTimeInterval(-5400),
                updatedAt: now.addingTimeInterval(-900)
            ),
            FaithCirclePrayerRequest(
                id: UUID(),
                circleID: circleID,
                userID: farhanID,
                userName: "Farhan R.",
                customText: "Need clarity and ease for an important project deadline tomorrow.",
                category: .easeWorkStudy,
                aamiinCount: 2,
                hasCurrentUserSaidAamiin: false,
                createdAt: now.addingTimeInterval(-10800),
                updatedAt: now.addingTimeInterval(-1900)
            ),
            FaithCirclePrayerRequest(
                id: UUID(),
                circleID: circleID,
                userID: zahraID,
                userName: "Zahra M.",
                category: .peaceSteadfastHeart,
                aamiinCount: 3,
                hasCurrentUserSaidAamiin: true,
                createdAt: now.addingTimeInterval(-18000),
                updatedAt: now.addingTimeInterval(-3600)
            )
        ]

        let liveReaders: [FaithCircleLivePresenceMember] = [
            FaithCircleLivePresenceMember(id: aisyahID, displayName: "Aisyah N.", surahNumber: 18, since: now.addingTimeInterval(-420)),
            FaithCircleLivePresenceMember(id: zahraID, displayName: "Zahra M.", surahNumber: 67, since: now.addingTimeInterval(-180))
        ]

        let nudges: [FaithCircleNudgeEvent] = [
            FaithCircleNudgeEvent(
                id: UUID(),
                circleID: circleID,
                senderID: aisyahID,
                senderName: "Aisyah N.",
                recipientID: myID,
                preset: .readOnePage,
                createdAt: now.addingTimeInterval(-3200)
            )
        ]

        return FaithCircleDashboardSnapshot(
            profile: meProfile,
            circle: room,
            members: members,
            khatamPlan: khatam,
            latestSharedAyah: ayah1,
            recentSharedAyahs: [ayah1, ayah2],
            prayerRequests: prayers,
            recentNudges: nudges,
            liveReaders: liveReaders,
            updatedAt: now
        )
    }

    func bootstrapSession(preferredDisplayName: String) async throws -> FaithCircleDashboardSnapshot {
        withSyncLock {
            let clean = preferredDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty && (db.snapshot.profile.displayName == "Sahabat" || db.snapshot.profile.displayName.isEmpty) {
                applyDisplayNameLocked(clean)
                saveLocked()
            }
            return db.snapshot
        }
    }

    private func applyDisplayNameLocked(_ newName: String) {
        let trimmed = String(newName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(28))
        guard !trimmed.isEmpty else { return }
        db.snapshot.profile.displayName = trimmed
        let myID = db.snapshot.profile.id
        let shortFirst = trimmed.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? trimmed
        for i in db.snapshot.members.indices where db.snapshot.members[i].id == myID {
            db.snapshot.members[i].displayName = trimmed
        }
        if var plan = db.snapshot.khatamPlan {
            for i in plan.units.indices where plan.units[i].claimedByID == myID {
                plan.units[i].claimedByName = shortFirst
            }
            db.snapshot.khatamPlan = plan
        }
        for i in db.snapshot.prayerRequests.indices where db.snapshot.prayerRequests[i].userID == myID {
            db.snapshot.prayerRequests[i].userName = trimmed
        }
    }

    func updateDisplayName(_ newName: String) async throws -> FaithCircleProfile {
        withSyncLock {
            applyDisplayNameLocked(newName)
            saveLocked()
            return db.snapshot.profile
        }
    }

    func createCircle(name: String, displayName: String) async throws -> FaithCircleDashboardSnapshot {
        withSyncLock {
            applyDisplayNameLocked(displayName)
            let cleanCircleName = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(36))
            let resolvedName = cleanCircleName.count >= 2 ? cleanCircleName : "Halaqah Kita"
            let myProfile = db.snapshot.profile
            let cid = UUID()
            let now = Date()

            let room = FaithCircleRoom(
                id: cid,
                name: resolvedName,
                inviteCode: CircleConfig.generateInviteCode(),
                creatorID: myProfile.id,
                isLocked: false,
                maxMembers: CircleConfig.maxCircleMembers,
                isAdmin: true,
                createdAt: now
            )
            let meRing = FaithCircleMemberRing(
                id: myProfile.id,
                displayName: myProfile.displayName,
                role: "admin",
                avatarHue: myProfile.avatarHue,
                completionRatio: 0.25,
                streakDays: 1,
                awakeForFajr: false,
                isReadingQuranNow: false,
                activeSurahNumber: nil,
                updatedAt: now,
                isCurrentUser: true
            )
            let plan = FaithCircleKhatamPlan(
                id: UUID(),
                circleID: cid,
                missionType: .khatam30Juz,
                title: "Patungan Khatam 30 Juz",
                isActive: true,
                startedAt: now,
                units: FaithCircleMushafPartition.buildDefaultUnits(for: .khatam30Juz, circleID: cid)
            )

            db.snapshot = FaithCircleDashboardSnapshot(
                profile: myProfile,
                circle: room,
                members: [meRing],
                khatamPlan: plan,
                latestSharedAyah: nil,
                recentSharedAyahs: [],
                prayerRequests: [],
                recentNudges: [],
                liveReaders: [],
                updatedAt: now
            )
            db.readPagesByUnit = [:]
            saveLocked()
            return db.snapshot
        }
    }

    func joinCircle(inviteCode: String, displayName: String) async throws -> FaithCircleDashboardSnapshot {
        guard let normalized = CircleConfig.normalizeSixCharCode(inviteCode) else {
            throw FaithCircleError.invalidInviteCode
        }
        return withSyncLock {
            applyDisplayNameLocked(displayName)

            if let current = db.snapshot.circle, current.inviteCode == normalized {
                return db.snapshot
            }

            var seeded = Self.buildInitialSeed(preferredName: db.snapshot.profile.displayName)
            seeded.profile = db.snapshot.profile
            let hostID = seeded.members.first(where: { !$0.isCurrentUser })?.id ?? UUID()
            seeded.circle = FaithCircleRoom(
                id: UUID(),
                name: normalized == "SKN482" ? "Halaqah Subuh" : "Halaqah · \(normalized)",
                inviteCode: normalized,
                creatorID: hostID,
                isLocked: false,
                maxMembers: CircleConfig.maxCircleMembers,
                isAdmin: false,
                createdAt: Date().addingTimeInterval(-86400 * 5)
            )
            for i in seeded.members.indices {
                if seeded.members[i].isCurrentUser {
                    seeded.members[i].id = db.snapshot.profile.id
                    seeded.members[i].displayName = db.snapshot.profile.displayName
                    seeded.members[i].role = "member"
                } else if seeded.members[i].id == hostID {
                    seeded.members[i].role = "admin"
                }
            }
            db.snapshot = seeded
            db.readPagesByUnit = [:]
            saveLocked()
            return db.snapshot
        }
    }

    func loadDemoPreviewCircle(displayName: String) async throws -> FaithCircleDashboardSnapshot {
        withSyncLock {
            let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? db.snapshot.profile.displayName
                : displayName
            db.snapshot = Self.buildInitialSeed(preferredName: name)
            db.readPagesByUnit = [:]
            saveLocked()
            return db.snapshot
        }
    }

    func leaveActiveCircle() async throws -> FaithCircleDashboardSnapshot {
        withSyncLock {
            let me = db.snapshot.profile
            db.snapshot = FaithCircleDashboardSnapshot(
                profile: me,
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
            db.readPagesByUnit = [:]
            saveLocked()
            return db.snapshot
        }
    }

    func setCircleLocked(_ isLocked: Bool) async throws -> FaithCircleRoom {
        try withSyncLock {
            guard var room = db.snapshot.circle else {
                throw FaithCircleError.circleNotFound
            }
            guard room.isAdmin else {
                throw FaithCircleError.adminOnly
            }
            room.isLocked = isLocked
            db.snapshot.circle = room
            saveLocked()
            return room
        }
    }

    func regenerateInviteCode() async throws -> String {
        try withSyncLock {
            guard var room = db.snapshot.circle else {
                throw FaithCircleError.circleNotFound
            }
            guard room.isAdmin else {
                throw FaithCircleError.adminOnly
            }
            let next = CircleConfig.generateInviteCode()
            room.inviteCode = next
            db.snapshot.circle = room
            saveLocked()
            return next
        }
    }

    func refreshDashboard() async throws -> FaithCircleDashboardSnapshot {
        withSyncLock { db.snapshot }
    }

    func syncDailyProgress(
        completionRatio: Double,
        activeCategoriesCount: Int,
        streakDays: Int,
        awakeForFajr: Bool
    ) async throws -> FaithCircleDashboardSnapshot {
        withSyncLock {
            let clamped = min(1.0, max(0.0, completionRatio))
            let myID = db.snapshot.profile.id
            for idx in db.snapshot.members.indices where db.snapshot.members[idx].id == myID || db.snapshot.members[idx].isCurrentUser {
                db.snapshot.members[idx].completionRatio = clamped
                db.snapshot.members[idx].streakDays = max(0, streakDays)
                if awakeForFajr {
                    db.snapshot.members[idx].awakeForFajr = true
                }
                db.snapshot.members[idx].updatedAt = Date()
            }
            saveLocked()
            return db.snapshot
        }
    }

    func markAwakeForFajr() async throws -> FaithCircleDashboardSnapshot {
        withSyncLock {
            let myID = db.snapshot.profile.id
            for idx in db.snapshot.members.indices where db.snapshot.members[idx].id == myID || db.snapshot.members[idx].isCurrentUser {
                db.snapshot.members[idx].awakeForFajr = true
                db.snapshot.members[idx].updatedAt = Date()
            }
            saveLocked()
            return db.snapshot
        }
    }

    func startSharedMission(type: FaithCircleMissionType, title: String) async throws -> FaithCircleKhatamPlan {
        try withSyncLock {
            guard let room = db.snapshot.circle else {
                throw FaithCircleError.circleNotFound
            }
            let resolvedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? (type == .khatam30Juz ? "Patungan Khatam 30 Juz" : "Misi Jum'at Surah Al-Kahfi")
                : String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(48))
            let plan = FaithCircleKhatamPlan(
                id: UUID(),
                circleID: room.id,
                missionType: type,
                title: resolvedTitle,
                isActive: true,
                startedAt: Date(),
                units: FaithCircleMushafPartition.buildDefaultUnits(for: type, circleID: room.id)
            )
            db.snapshot.khatamPlan = plan
            db.readPagesByUnit = [:]
            saveLocked()
            return plan
        }
    }

    func claimKhatamUnit(unitNumber: Int) async throws -> FaithCircleKhatamPlan {
        try withSyncLock {
            guard var plan = db.snapshot.khatamPlan else {
                throw FaithCircleError.circleNotFound
            }
            let myID = db.snapshot.profile.id
            let myShort = db.snapshot.profile.displayName.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? db.snapshot.profile.displayName
            if let idx = plan.units.firstIndex(where: { $0.unitNumber == unitNumber }) {
                if plan.units[idx].claimedByID == myID && !plan.units[idx].isCompleted {
                    plan.units[idx].claimedByID = nil
                    plan.units[idx].claimedByName = nil
                    plan.units[idx].pagesReadCount = 0
                    db.readPagesByUnit[unitNumber] = nil
                } else if plan.units[idx].claimedByID == nil || plan.units[idx].claimedByID == myID {
                    plan.units[idx].claimedByID = myID
                    plan.units[idx].claimedByName = myShort
                }
            }
            db.snapshot.khatamPlan = plan
            saveLocked()
            return plan
        }
    }

    func autoAssignUnclaimedUnits() async throws -> FaithCircleKhatamPlan {
        try withSyncLock {
            guard var plan = db.snapshot.khatamPlan else {
                throw FaithCircleError.circleNotFound
            }
            let members = db.snapshot.members
            guard !members.isEmpty else { return plan }
            var cursor = 0
            for idx in plan.units.indices where plan.units[idx].claimedByID == nil && !plan.units[idx].isCompleted {
                let assignee = members[cursor % members.count]
                plan.units[idx].claimedByID = assignee.id
                plan.units[idx].claimedByName = assignee.firstName
                cursor += 1
            }
            db.snapshot.khatamPlan = plan
            saveLocked()
            return plan
        }
    }

    func recordMushafPagesRead(_ pages: Set<Int>) async throws -> FaithCircleKhatamPlan? {
        guard !pages.isEmpty else { return nil }
        return withSyncLock {
            guard var plan = db.snapshot.khatamPlan else { return nil }
            let myID = db.snapshot.profile.id
            let myShort = db.snapshot.profile.displayName.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? db.snapshot.profile.displayName
            var didChange = false

            for idx in plan.units.indices {
                let unit = plan.units[idx]
                let matching = pages.filter { $0 >= unit.startPage && $0 <= unit.endPage }
                guard !matching.isEmpty else { continue }

                if unit.claimedByID == myID || unit.claimedByID == nil {
                    if plan.units[idx].claimedByID == nil {
                        plan.units[idx].claimedByID = myID
                        plan.units[idx].claimedByName = myShort
                    }
                    var recorded = Set(db.readPagesByUnit[unit.unitNumber] ?? [])
                    let before = recorded.count
                    recorded.formUnion(matching)
                    if recorded.count != before || plan.units[idx].pagesReadCount < recorded.count {
                        db.readPagesByUnit[unit.unitNumber] = Array(recorded).sorted()
                        let nextCount = min(unit.totalPages, max(plan.units[idx].pagesReadCount, recorded.count))
                        plan.units[idx].pagesReadCount = nextCount
                        if nextCount >= unit.totalPages {
                            plan.units[idx].isCompleted = true
                        }
                        didChange = true
                    }
                }
            }

            if didChange {
                db.snapshot.khatamPlan = plan
                saveLocked()
            }
            return didChange ? plan : nil
        }
    }

    func shareAyahOfTheMoment(
        surahNumber: Int,
        ayahNumber: Int,
        reflectionTag: FaithCircleReflectionTag?
    ) async throws -> FaithCircleSharedAyah {
        try withSyncLock {
            guard let room = db.snapshot.circle else {
                throw FaithCircleError.circleNotFound
            }
            let item = FaithCircleSharedAyah(
                id: UUID(),
                circleID: room.id,
                senderID: db.snapshot.profile.id,
                senderName: db.snapshot.profile.displayName,
                surahNumber: max(1, min(114, surahNumber)),
                ayahNumber: max(1, ayahNumber),
                reflectionTag: reflectionTag,
                createdAt: Date()
            )
            db.snapshot.latestSharedAyah = item
            db.snapshot.recentSharedAyahs.insert(item, at: 0)
            if db.snapshot.recentSharedAyahs.count > 12 {
                db.snapshot.recentSharedAyahs = Array(db.snapshot.recentSharedAyahs.prefix(12))
            }
            saveLocked()
            return item
        }
    }

    func upsertMyPrayerRequest(
        customText: String,
        category: FaithCirclePrayerCategory
    ) async throws -> FaithCirclePrayerRequest {
        try withSyncLock {
            guard let room = db.snapshot.circle else {
                throw FaithCircleError.circleNotFound
            }
            let me = db.snapshot.profile
            let now = Date()
            let cleanCustom = String(customText.trimmingCharacters(in: .whitespacesAndNewlines).prefix(180))
            if let idx = db.snapshot.prayerRequests.firstIndex(where: { $0.userID == me.id }) {
                db.snapshot.prayerRequests[idx].customText = cleanCustom.isEmpty ? nil : cleanCustom
                db.snapshot.prayerRequests[idx].category = category
                db.snapshot.prayerRequests[idx].userName = me.displayName
                db.snapshot.prayerRequests[idx].updatedAt = now
                let updated = db.snapshot.prayerRequests[idx]
                saveLocked()
                return updated
            } else {
                let created = FaithCirclePrayerRequest(
                    id: UUID(),
                    circleID: room.id,
                    userID: me.id,
                    userName: me.displayName,
                    customText: cleanCustom.isEmpty ? nil : cleanCustom,
                    category: category,
                    aamiinCount: 0,
                    hasCurrentUserSaidAamiin: false,
                    createdAt: now,
                    updatedAt: now
                )
                db.snapshot.prayerRequests.insert(created, at: 0)
                saveLocked()
                return created
            }
        }
    }

    func clearMyPrayerRequest() async throws {
        withSyncLock {
            let myID = db.snapshot.profile.id
            db.snapshot.prayerRequests.removeAll { $0.userID == myID }
            saveLocked()
        }
    }

    func sayAamiin(prayerRequestID: UUID) async throws -> FaithCirclePrayerRequest {
        try withSyncLock {
            guard let idx = db.snapshot.prayerRequests.firstIndex(where: { $0.id == prayerRequestID }) else {
                throw FaithCircleError.circleNotFound
            }
            if !db.snapshot.prayerRequests[idx].hasCurrentUserSaidAamiin {
                db.snapshot.prayerRequests[idx].hasCurrentUserSaidAamiin = true
                db.snapshot.prayerRequests[idx].aamiinCount += 1
                db.snapshot.prayerRequests[idx].updatedAt = Date()
                saveLocked()
            }
            return db.snapshot.prayerRequests[idx]
        }
    }

    func sendGentleNudge(to recipientID: UUID, preset: FaithCircleNudgePreset) async throws -> FaithCircleNudgeEvent {
        try withSyncLock {
            guard let room = db.snapshot.circle else {
                throw FaithCircleError.circleNotFound
            }
            let now = Date().timeIntervalSince1970
            let key = recipientID.uuidString
            if let lastAt = db.lastNudgeSentAtByMember[key] {
                let elapsed = now - lastAt
                if elapsed < CircleConfig.nudgeCooldownSeconds {
                    throw FaithCircleError.nudgeOnCooldown(remainingSeconds: Int(CircleConfig.nudgeCooldownSeconds - elapsed))
                }
            }
            db.lastNudgeSentAtByMember[key] = now
            let event = FaithCircleNudgeEvent(
                id: UUID(),
                circleID: room.id,
                senderID: db.snapshot.profile.id,
                senderName: db.snapshot.profile.displayName,
                recipientID: recipientID,
                preset: preset,
                createdAt: Date()
            )
            db.snapshot.recentNudges.insert(event, at: 0)
            if db.snapshot.recentNudges.count > 15 {
                db.snapshot.recentNudges = Array(db.snapshot.recentNudges.prefix(15))
            }
            saveLocked()
            return event
        }
    }

    func setMushafReadingPresence(isOpen: Bool, surahNumber: Int?) async {
        let cb: (@Sendable () -> Void)? = withSyncLock {
            let myID = db.snapshot.profile.id
            let myName = db.snapshot.profile.displayName
            for idx in db.snapshot.members.indices where db.snapshot.members[idx].id == myID || db.snapshot.members[idx].isCurrentUser {
                db.snapshot.members[idx].isReadingQuranNow = isOpen
                db.snapshot.members[idx].activeSurahNumber = isOpen ? surahNumber : nil
            }
            db.snapshot.liveReaders.removeAll { $0.id == myID }
            if isOpen {
                db.snapshot.liveReaders.insert(
                    FaithCircleLivePresenceMember(id: myID, displayName: myName, surahNumber: surahNumber, since: Date()),
                    at: 0
                )
            }
            saveLocked()
            return realtimeCallback
        }
        cb?()
    }

    func subscribeRealtime(onRemoteChange: @escaping @Sendable () -> Void) async {
        withSyncLock {
            realtimeCallback = onRemoteChange
        }
    }

    func unsubscribeRealtime() async {
        withSyncLock {
            realtimeCallback = nil
        }
    }
}
