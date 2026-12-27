import Foundation
import SwiftUI
import Combine

// MARK: - MainActor Faith Circle Orchestrator (100% Async Background Sync — Zero Main-Thread Blocking!)

@MainActor
final class FaithCircleManager: ObservableObject {
    static let shared = FaithCircleManager()

    @Published private(set) var snapshot: FaithCircleDashboardSnapshot
    @Published private(set) var isSyncing: Bool = false
    @Published var lastErrorMessage: String? = nil

    // Navigation & Deep-Link Drawers
    @Published var showFaithCircleSheet: Bool = false
    @Published var pendingJoinInviteCode: String? = nil
    @Published var showJoinSheetFromDeepLink: Bool = false
    @Published var pendingShareAyahTarget: (surahNumber: Int, ayahNumber: Int)? = nil
    @Published private(set) var isSampleModeActive: Bool

    @Published var privacySettings: FaithCirclePrivacySettings {
        didSet {
            Self.persistPrivacySettings(privacySettings)
            scheduleBackgroundProgressSync()
        }
    }

    private let primaryService: CircleServiceProtocol
    private let sampleService: MockCircleService = MockCircleService()
    private var service: CircleServiceProtocol {
        isSampleModeActive ? sampleService : primaryService
    }

    private let pushNotifier: FaithCirclePushNotifying = NoOpFaithCirclePushNotifier()
    private weak var attachedStore: QuranStore?
    private weak var attachedRepository: QuranRepository?

    private var storeCancellables = Set<AnyCancellable>()
    private var debouncedSyncTask: Task<Void, Never>? = nil
    private var cooldownMap: [UUID: Date] = [:]

    private static let privacyDefaultsKey = "faithcircle.privacy.settings.v1"
    private static let sampleModeDefaultsKey = "faithcircle.sample_mode.active.v1"

    var isLiveSupabaseMode: Bool {
        primaryService.isLiveBackend && !isSampleModeActive
    }

    var hasLiveBackendConfigured: Bool {
        primaryService.isLiveBackend
    }

    private init(service: CircleServiceProtocol = CircleServiceFactory.makeDefault()) {
        self.primaryService = service
        self.isSampleModeActive = service.isLiveBackend
            ? UserDefaults.standard.bool(forKey: Self.sampleModeDefaultsKey)
            : false
        self.privacySettings = Self.loadPrivacySettings()
        self.snapshot = FaithCircleDashboardSnapshot(
            profile: FaithCircleProfile(id: UUID(), displayName: "Sahabat", avatarHue: 162),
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

    private static func loadPrivacySettings() -> FaithCirclePrivacySettings {
        guard let data = UserDefaults.standard.data(forKey: privacyDefaultsKey),
              let decoded = try? JSONDecoder().decode(FaithCirclePrivacySettings.self, from: data) else {
            return FaithCirclePrivacySettings()
        }
        return decoded
    }

    private static func persistPrivacySettings(_ settings: FaithCirclePrivacySettings) {
        if let encoded = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(encoded, forKey: privacyDefaultsKey)
        }
    }

    // MARK: - 1. Non-Blocking Attachment to Local-First QuranStore & QuranRepository

    func attach(store: QuranStore, repository: QuranRepository) {
        guard attachedStore !== store else { return }
        self.attachedStore = store
        self.attachedRepository = repository
        storeCancellables.removeAll()

        // Hook 1: Lightweight debounced daily ring sync whenever local habits change
        Publishers.Merge4(
            store.$dailyWorshipByDate.map { _ in () }.eraseToAnyPublisher(),
            store.$readPagesToday.map { _ in () }.eraseToAnyPublisher(),
            store.$adhkarCountsToday.map { _ in () }.eraseToAnyPublisher(),
            store.$fastedDateKeys.map { _ in () }.eraseToAnyPublisher()
        )
        .dropFirst()
        .sink { [weak self] _ in
            self?.scheduleBackgroundProgressSync()
        }
        .store(in: &storeCancellables)

        // Hook 2: Automatic Shared Khatam / Friday Al-Kahf page progress whenever pages are read in Mushaf
        store.$readPagesToday
            .dropFirst()
            .sink { [weak self] pages in
                guard !pages.isEmpty else { return }
                self?.recordMushafPagesInBackground(pages)
            }
            .store(in: &storeCancellables)

        // Hook 3: Ephemeral Realtime Mushaf Presence ("X friends are reading Quran right now")
        store.$isInsideSurahReader
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] isReading in
                self?.broadcastMushafPresence(isReading: isReading)
            }
            .store(in: &storeCancellables)

        // Hook 4: Keep profile display name in gentle harmony if user updates name in `Me`
        store.$userDisplayName
            .dropFirst()
            .sink { [weak self] nextName in
                let clean = nextName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !clean.isEmpty else { return }
                Task { [weak self] in
                    await self?.updateDisplayName(clean, silent: true)
                }
            }
            .store(in: &storeCancellables)

        Task { [weak self] in
            guard let self else { return }
            await self.pushNotifier.registerDeviceIfPermitted()
            let preferredName = store.userDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
            if let initial = try? await self.service.bootstrapSession(preferredDisplayName: preferredName) {
                self.applySnapshot(initial)
            }
            await self.ingestPendingWidgetActions()
            self.scheduleBackgroundProgressSync(delayNanoseconds: 350_000_000)
            await self.service.subscribeRealtime { [weak self] in
                Task { @MainActor [weak self] in
                    await self?.refreshSilently()
                }
            }
        }
    }

    // MARK: - 2. Custom URL Deep Link (`faithcircle://join?code=XXXXXX`)

    @discardableResult
    func handleIncomingURL(_ url: URL) -> Bool {
        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == CircleConfig.urlScheme {
            if let code = CircleConfig.extractInviteCode(from: url.absoluteString) {
                if isSampleModeActive {
                    Task { await exitSamplePreviewMode() }
                }
                pendingJoinInviteCode = code
                showJoinSheetFromDeepLink = true
                attachedStore?.openFaithCirclePage()
                return true
            }
            let host = url.host?.lowercased() ?? ""
            if host == "ayah" {
                let parts = url.pathComponents.filter { $0 != "/" }
                if parts.count >= 2, let s = Int(parts[0]), let a = Int(parts[1]) {
                    let page = attachedRepository?.ayah(surah: s, ayah: a)?.page
                    attachedStore?.openSurah(s, ayah: a, page: page)
                    return true
                }
            }
            attachedStore?.openFaithCirclePage()
            return true
        }
        return false
    }

    // MARK: - 3. Privacy-Filtered Daily Ring Calculation (Local Worship Stays Private!)

    func computePrivacyFilteredCompletionRatio(from store: QuranStore) -> Double {
        let now = Date()
        let worship = store.worshipEntry(for: now)
        var totalWeight: Double = 0
        var earnedWeight: Double = 0

        if privacySettings.includeObligatoryPrayers {
            totalWeight += 1.0
            let obligatoryIDs: Set<String> = ["fajr", "dhuhr", "asr", "maghrib", "isha"]
            let done = worship.completedPrayers.intersection(obligatoryIDs).count
            earnedWeight += min(1.0, Double(done) / 5.0)
        }

        if privacySettings.includeDailyQuran {
            totalWeight += 1.0
            let goal = max(1, store.dailyPageGoal)
            let readCount = max(store.readPagesToday.count, worship.readPages.count)
            earnedWeight += min(1.0, Double(readCount) / Double(goal))
        }

        if privacySettings.includeAdhkar {
            totalWeight += 1.0
            let adhkarActive = store.adhkarCountsToday.values.contains(where: { $0 > 0 })
                || !store.quranicDuaCompletedToday.isEmpty
                || worship.charityDone
            earnedWeight += adhkarActive ? 1.0 : 0.0
        }

        if privacySettings.includeSunnahFasting {
            totalWeight += 1.0
            earnedWeight += store.isDateFasted(now) ? 1.0 : 0.0
        }

        guard totalWeight > 0 else { return 0.0 }
        return min(1.0, max(0.0, earnedWeight / totalWeight))
    }

    func scheduleBackgroundProgressSync(delayNanoseconds: UInt64 = 1_100_000_000) {
        debouncedSyncTask?.cancel()
        debouncedSyncTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: delayNanoseconds)
            guard !Task.isCancelled, let self, let store = self.attachedStore else { return }
            let ratio = self.computePrivacyFilteredCompletionRatio(from: store)
            let streak = max(store.streakDays, store.isTodayHabitStreakActive ? 1 : 0)
            let currentAwake = self.snapshot.members.first(where: \.isCurrentUser)?.awakeForFajr ?? false
            if let updated = try? await self.service.syncDailyProgress(
                completionRatio: ratio,
                activeCategoriesCount: self.privacySettings.enabledCategoriesCount,
                streakDays: streak,
                awakeForFajr: currentAwake
            ) {
                self.applySnapshot(updated)
            }
        }
    }

    private func recordMushafPagesInBackground(_ pages: Set<Int>) {
        Task { [weak self] in
            guard let self else { return }
            if let updatedPlan = try? await self.service.recordMushafPagesRead(pages) {
                var next = self.snapshot
                next.khatamPlan = updatedPlan
                self.applySnapshot(next)
            }
        }
    }

    private func broadcastMushafPresence(isReading: Bool) {
        let shouldShare = privacySettings.shareLiveMushafPresence && isReading
        let surahNum = (attachedStore?.activeReaderLiveSpot ?? attachedStore?.lastRead)?.surahNumber
        Task { [weak self] in
            await self?.service.setMushafReadingPresence(isOpen: shouldShare, surahNumber: shouldShare ? surahNum : nil)
            await self?.refreshSilently()
        }
    }

    // MARK: - 4. User Actions (All Async, Error-Safe & Haptic-Ready)

    func refreshSilently() async {
        await ingestPendingWidgetActions()
        if let refreshed = try? await service.refreshDashboard() {
            applySnapshot(refreshed)
        }
    }

    func updateDisplayName(_ newName: String, silent: Bool = false) async {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        do {
            let prof = try await service.updateDisplayName(trimmed)
            var next = snapshot
            next.profile = prof
            applySnapshot(next)
            if !silent {
                attachedStore?.userDisplayName = trimmed
            }
            await refreshSilently()
        } catch {
            if !silent { lastErrorMessage = error.localizedDescription }
        }
    }

    func createCircle(name: String, displayName: String) async -> Bool {
        isSyncing = true
        lastErrorMessage = nil
        defer { isSyncing = false }
        do {
            let next = try await service.createCircle(name: name, displayName: displayName)
            applySnapshot(next)
            if !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                attachedStore?.userDisplayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            scheduleBackgroundProgressSync(delayNanoseconds: 150_000_000)
            return true
        } catch {
            lastErrorMessage = error.localizedDescription
            return false
        }
    }

    func joinCircle(code: String, displayName: String) async -> Bool {
        isSyncing = true
        lastErrorMessage = nil
        defer { isSyncing = false }
        do {
            let next = try await service.joinCircle(inviteCode: code, displayName: displayName)
            applySnapshot(next)
            if !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                attachedStore?.userDisplayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            pendingJoinInviteCode = nil
            showJoinSheetFromDeepLink = false
            scheduleBackgroundProgressSync(delayNanoseconds: 150_000_000)
            return true
        } catch {
            lastErrorMessage = error.localizedDescription
            return false
        }
    }

    func restoreDemoCircle() async {
        await enterSamplePreviewMode()
    }

    func enterSamplePreviewMode() async {
        lastErrorMessage = nil
        if primaryService.isLiveBackend {
            await primaryService.unsubscribeRealtime()
            isSampleModeActive = true
            UserDefaults.standard.set(true, forKey: Self.sampleModeDefaultsKey)
        }
        let rawName = (attachedStore?.userDisplayName ?? snapshot.profile.displayName)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let name = rawName.isEmpty ? "Sahabat" : rawName
        if let next = try? await sampleService.loadDemoPreviewCircle(displayName: name) {
            applySnapshot(next)
            scheduleBackgroundProgressSync(delayNanoseconds: 120_000_000)
        }
    }

    func exitSamplePreviewMode() async {
        lastErrorMessage = nil
        isSampleModeActive = false
        UserDefaults.standard.set(false, forKey: Self.sampleModeDefaultsKey)
        isSyncing = true
        defer { isSyncing = false }
        let preferredName = (attachedStore?.userDisplayName ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let liveSnap = try? await primaryService.bootstrapSession(preferredDisplayName: preferredName) {
            applySnapshot(liveSnap)
            scheduleBackgroundProgressSync(delayNanoseconds: 150_000_000)
            await primaryService.subscribeRealtime { [weak self] in
                Task { @MainActor [weak self] in
                    await self?.refreshSilently()
                }
            }
        } else {
            applySnapshot(
                FaithCircleDashboardSnapshot(
                    profile: FaithCircleProfile(id: snapshot.profile.id, displayName: preferredName.isEmpty ? "Sahabat" : preferredName, avatarHue: 162),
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
            )
        }
    }

    func leaveCircle() async {
        debouncedSyncTask?.cancel()
        debouncedSyncTask = nil
        lastErrorMessage = nil
        isSyncing = true
        defer { isSyncing = false }

        if isSampleModeActive {
            _ = try? await sampleService.leaveActiveCircle()
            await exitSamplePreviewMode()
            return
        }

        let currentProfile = snapshot.profile
        let immediateEmpty = FaithCircleDashboardSnapshot(
            profile: currentProfile,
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
        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            applySnapshot(immediateEmpty)
        }

        if let confirmed = try? await service.leaveActiveCircle() {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                applySnapshot(confirmed)
            }
        }
    }

    func toggleCircleLock(_ locked: Bool) async {
        do {
            let room = try await service.setCircleLocked(locked)
            var next = snapshot
            next.circle = room
            applySnapshot(next)
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func regenerateInviteCode() async {
        do {
            let code = try await service.regenerateInviteCode()
            var next = snapshot
            next.circle?.inviteCode = code
            applySnapshot(next)
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func checkInAwakeForFajr() async {
        if let next = try? await service.markAwakeForFajr() {
            applySnapshot(next)
        }
    }

    var isWithinFajrSolidarityWindow: Bool {
        let hour = Calendar.current.component(.hour, from: Date())
        return hour >= 3 && hour < 7
    }

    func startSharedMission(type: FaithCircleMissionType, title: String = "") async {
        do {
            let plan = try await service.startSharedMission(type: type, title: title)
            var next = snapshot
            next.khatamPlan = plan
            applySnapshot(next)
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func toggleClaimKhatamUnit(_ unitNumber: Int) async {
        do {
            let plan = try await service.claimKhatamUnit(unitNumber: unitNumber)
            var next = snapshot
            next.khatamPlan = plan
            applySnapshot(next)
            if let pages = attachedStore?.readPagesToday, !pages.isEmpty {
                recordMushafPagesInBackground(pages)
            }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func autoAssignKhatamUnits() async {
        do {
            let plan = try await service.autoAssignUnclaimedUnits()
            var next = snapshot
            next.khatamPlan = plan
            applySnapshot(next)
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func shareAyah(surahNumber: Int, ayahNumber: Int, tag: FaithCircleReflectionTag?) async -> Bool {
        do {
            if snapshot.circle == nil {
                let fallbackName = (attachedStore?.userDisplayName ?? snapshot.profile.displayName)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                let created = try await service.createCircle(
                    name: "Personal",
                    displayName: fallbackName.isEmpty ? "Sahabat" : fallbackName
                )
                applySnapshot(created)
            }
            let shared = try await service.shareAyahOfTheMoment(
                surahNumber: surahNumber,
                ayahNumber: ayahNumber,
                reflectionTag: tag
            )
            var next = snapshot
            next.latestSharedAyah = shared
            next.recentSharedAyahs.removeAll { $0.id == shared.id }
            next.recentSharedAyahs.insert(shared, at: 0)
            applySnapshot(next)
            return true
        } catch {
            lastErrorMessage = error.localizedDescription
            return false
        }
    }

    func setMyPrayerRequest(
        customText: String,
        category: FaithCirclePrayerCategory = .peaceSteadfastHeart
    ) async {
        do {
            let req = try await service.upsertMyPrayerRequest(customText: customText, category: category)
            var next = snapshot
            if let idx = next.prayerRequests.firstIndex(where: { $0.userID == req.userID }) {
                next.prayerRequests[idx] = req
            } else {
                next.prayerRequests.insert(req, at: 0)
            }
            applySnapshot(next)
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func removeMyPrayerRequest() async {
        try? await service.clearMyPrayerRequest()
        await refreshSilently()
    }

    func sayAamiin(to prayerID: UUID) async {
        do {
            let updated = try await service.sayAamiin(prayerRequestID: prayerID)
            var next = snapshot
            if let idx = next.prayerRequests.firstIndex(where: { $0.id == prayerID }) {
                next.prayerRequests[idx] = updated
            }
            applySnapshot(next)
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func remainingNudgeCooldown(for memberID: UUID) -> Int {
        guard let last = cooldownMap[memberID] else { return 0 }
        let rem = CircleConfig.nudgeCooldownSeconds - Date().timeIntervalSince(last)
        return rem > 0 ? Int(ceil(rem)) : 0
    }

    func sendNudge(to memberID: UUID, preset: FaithCircleNudgePreset) async -> Bool {
        do {
            let ev = try await service.sendGentleNudge(to: memberID, preset: preset)
            cooldownMap[memberID] = Date()
            var next = snapshot
            next.recentNudges.insert(ev, at: 0)
            applySnapshot(next)
            return true
        } catch {
            lastErrorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - 5. Widget Cache Synchronization & Pending Widget Intent Ingestion

    func ingestPendingWidgetActions() async {
        let cached = CircleWidgetCache.load()
        guard !cached.pendingAamiinPrayerIDs.isEmpty || !cached.pendingQuickNudgeTimestamps.isEmpty else {
            return
        }

        let aamiinIDs = cached.pendingAamiinPrayerIDs
        let hadNudge = !cached.pendingQuickNudgeTimestamps.isEmpty

        CircleWidgetCache.mutate(reloadWidgets: false) { snap in
            snap.pendingAamiinPrayerIDs.removeAll()
            snap.pendingQuickNudgeTimestamps.removeAll()
        }

        for pid in aamiinIDs {
            _ = try? await service.sayAamiin(prayerRequestID: pid)
        }

        if hadNudge, let peer = snapshot.members.first(where: { !$0.isCurrentUser }) {
            _ = try? await service.sendGentleNudge(to: peer.id, preset: .barakallahuFiik)
        }
    }

    private func applySnapshot(_ next: FaithCircleDashboardSnapshot) {
        self.snapshot = next
        syncWidgetCache(from: next)
    }

    func syncWidgetCache(from snap: FaithCircleDashboardSnapshot? = nil) {
        let active = snap ?? snapshot
        let lang = attachedStore?.language ?? .english
        let themeRaw = attachedStore?.effectiveTheme.rawValue ?? "ivory"
        let appearanceRaw = attachedStore?.appearanceMode.rawValue ?? "system"

        var wSnap = CircleWidgetCache.load()
        wSnap.languageRaw = lang.rawValue
        wSnap.themeRaw = themeRaw
        wSnap.appearanceRaw = appearanceRaw
        wSnap.hasActiveCircle = (active.circle != nil)
        wSnap.circleID = active.circle?.id
        wSnap.circleName = active.circle?.name ?? "Faith Circle"
        wSnap.inviteCode = active.circle?.inviteCode ?? ""
        wSnap.maxMembers = active.circle?.maxMembers ?? CircleConfig.maxCircleMembers

        wSnap.members = active.members.prefix(7).map { m in
            FaithCircleWidgetMemberSummary(
                id: m.id,
                firstName: m.firstName,
                initials: m.initials,
                completionRatio: m.completionRatio,
                streakDays: m.streakDays,
                isCurrentUser: m.isCurrentUser,
                isReadingNow: m.isReadingQuranNow
            )
        }
        wSnap.liveReadersCount = active.members.filter(\.isReadingQuranNow).count
        wSnap.awakeFajrCount = active.members.filter(\.awakeForFajr).count

        if let plan = active.khatamPlan {
            wSnap.khatamTitle = plan.title
            wSnap.khatamProgress = plan.overallProgress
            wSnap.khatamSubtitle = "\(plan.completedUnitsCount)/\(plan.units.count)"
        } else {
            wSnap.khatamTitle = nil
            wSnap.khatamProgress = 0
            wSnap.khatamSubtitle = nil
        }

        if let shared = active.latestSharedAyah {
            let surahObj = attachedRepository?.surah(shared.surahNumber)
            let ayahObj = attachedRepository?.ayah(surah: shared.surahNumber, ayah: shared.ayahNumber)
            let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: shared.surahNumber)
            wSnap.sharedAyah = FaithCircleWidgetAyahSummary(
                surahNumber: shared.surahNumber,
                ayahNumber: shared.ayahNumber,
                surahName: surahObj?.name ?? canonical.latin,
                arabicSnippet: ayahObj?.arabic ?? canonical.arabic,
                translationSnippet: ayahObj?.translation(for: lang) ?? "\(canonical.latin) · \(shared.surahNumber):\(shared.ayahNumber)",
                senderName: shared.senderName,
                reflectionTagRaw: shared.reflectionTag?.rawValue,
                createdAt: shared.createdAt
            )
        } else {
            wSnap.sharedAyah = nil
        }

        let candidatePrayer = active.prayerRequests.first(where: { !$0.hasCurrentUserSaidAamiin })
            ?? active.prayerRequests.first
        if let pr = candidatePrayer {
            wSnap.featuredPrayer = FaithCircleWidgetPrayerSummary(
                id: pr.id,
                userName: pr.userName,
                customText: pr.customText,
                categoryRaw: pr.category.rawValue,
                categoryTitle: pr.displayBody(for: lang),
                aamiinCount: pr.aamiinCount,
                hasSaidAamiin: pr.hasCurrentUserSaidAamiin
            )
        } else {
            wSnap.featuredPrayer = nil
        }

        CircleWidgetCache.save(wSnap, reloadWidgets: true)
    }
}
