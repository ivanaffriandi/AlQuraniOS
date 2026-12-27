import Foundation

// MARK: - Dual-Mode Faith Circle Service Contract (Offline Mock + Live Supabase)

protocol CircleServiceProtocol: AnyObject {
    var isLiveBackend: Bool { get }

    func bootstrapSession(preferredDisplayName: String) async throws -> FaithCircleDashboardSnapshot
    func updateDisplayName(_ newName: String) async throws -> FaithCircleProfile

    func createCircle(name: String, displayName: String) async throws -> FaithCircleDashboardSnapshot
    func joinCircle(inviteCode: String, displayName: String) async throws -> FaithCircleDashboardSnapshot
    func leaveActiveCircle() async throws -> FaithCircleDashboardSnapshot
    func setCircleLocked(_ isLocked: Bool) async throws -> FaithCircleRoom
    func regenerateInviteCode() async throws -> String
    func loadDemoPreviewCircle(displayName: String) async throws -> FaithCircleDashboardSnapshot

    func refreshDashboard() async throws -> FaithCircleDashboardSnapshot

    func syncDailyProgress(
        completionRatio: Double,
        activeCategoriesCount: Int,
        streakDays: Int,
        awakeForFajr: Bool
    ) async throws -> FaithCircleDashboardSnapshot

    func markAwakeForFajr() async throws -> FaithCircleDashboardSnapshot

    func startSharedMission(type: FaithCircleMissionType, title: String) async throws -> FaithCircleKhatamPlan
    func claimKhatamUnit(unitNumber: Int) async throws -> FaithCircleKhatamPlan
    func autoAssignUnclaimedUnits() async throws -> FaithCircleKhatamPlan
    func recordMushafPagesRead(_ pages: Set<Int>) async throws -> FaithCircleKhatamPlan?

    func shareAyahOfTheMoment(
        surahNumber: Int,
        ayahNumber: Int,
        reflectionTag: FaithCircleReflectionTag?
    ) async throws -> FaithCircleSharedAyah

    func upsertMyPrayerRequest(
        customText: String,
        category: FaithCirclePrayerCategory
    ) async throws -> FaithCirclePrayerRequest
    func clearMyPrayerRequest() async throws
    func sayAamiin(prayerRequestID: UUID) async throws -> FaithCirclePrayerRequest

    func sendGentleNudge(to recipientID: UUID, preset: FaithCircleNudgePreset) async throws -> FaithCircleNudgeEvent

    func setMushafReadingPresence(isOpen: Bool, surahNumber: Int?) async
    func subscribeRealtime(onRemoteChange: @escaping @Sendable () -> Void) async
    func unsubscribeRealtime() async
}

enum CircleServiceFactory {
    static func makeDefault() -> CircleServiceProtocol {
        if CircleConfig.isSupabaseConfigured {
            return SupabaseCircleService(
                baseURLString: CircleConfig.supabaseURL,
                anonKey: CircleConfig.supabaseAnonKey
            )
        } else {
            return MockCircleService()
        }
    }
}
