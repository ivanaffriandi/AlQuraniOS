import SwiftUI
import UIKit
import PhotosUI
import MessageUI

enum SettingsSubpage: String, Hashable, Identifiable {
    case allSettings
    case moodTracker
    case journalLock
    case appearance
    case themeAtelier
    case reading
    case tajwidGuide
    case audio
    case notifications
    case prayerAndHijri
    case prayerTone
    case reminderTone
    case hijriCalendar
    case widgetsAndGoals
    case appleWatch
    case iCloudSync
    case reportIssue
    case about
    case developerPreview

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .allSettings:
            return L.settingsTitle(lang)
        case .moodTracker:
            return L.m(lang, en: "Moods", id: "Suasana Hati", nl: "Stemmingen", fr: "Humeurs", de: "Stimmungen", zh: "心情记录", ja: "気分の記録")
        case .journalLock:
            return L.m(lang, en: "Journal Lock", id: "Kunci Jurnal", nl: "Dagboekslot", fr: "Verrou du journal", de: "Journal-Sperre", zh: "札记密码锁", ja: "ジャーナルロック")
        case .appearance:
            return L.m(lang, en: "Appearance", id: "Tampilan", nl: "Weergave", fr: "Apparence", de: "Darstellung", zh: "外观", ja: "外観")
        case .themeAtelier:
            return L.sheetThemes(lang)
        case .reading:
            return L.sheetDisplay(lang)
        case .tajwidGuide:
            return L.tajwidGuideTitle(lang)
        case .audio:
            return L.m(lang, en: "Audio", id: "Audio", nl: "Audio", fr: "Audio", de: "Audio", zh: "音频", ja: "音声")
        case .notifications:
            return L.m(lang, en: "Notifications", id: "Notifikasi", nl: "Meldingen", fr: "Notifications", de: "Mitteilungen", zh: "通知与提醒", ja: "通知")
        case .prayerAndHijri:
            return L.m(lang, en: "Prayer & Hijri", id: "Sholat & Hijriah", nl: "Gebed & Hijri", fr: "Prière & Hégire", de: "Gebet & Hijri", zh: "礼拜与伊历", ja: "礼拝とヒジュラ暦")
        case .prayerTone:
            return L.m(lang, en: "Prayer Tone", id: "Nada Sholat", nl: "Gebedstoon", fr: "Son prière", de: "Gebetston", zh: "礼拜音", ja: "礼拝通知音")
        case .reminderTone:
            return L.m(lang, en: "Reminder Tone", id: "Nada Pengingat", nl: "Herinneringstoon", fr: "Son rappels", de: "Erinnerungston", zh: "提醒音", ja: "リマインダー音")
        case .hijriCalendar:
            return L.m(lang, en: "Hijri Calendar", id: "Kalender Hijriah", nl: "Hijri-kalender", fr: "Calendrier hégirien", de: "Hijri-Kalender", zh: "伊斯兰历", ja: "ヒジュラ暦")
        case .widgetsAndGoals:
            return L.m(lang, en: "Widgets", id: "Widget", nl: "Widgets", fr: "Widgets", de: "Widgets", zh: "小组件", ja: "ウィジェット")
        case .appleWatch:
            return "Apple Watch"
        case .iCloudSync:
            return "iCloud"
        case .reportIssue:
            return L.m(lang, en: "Feedback", id: "Masukan", nl: "Feedback", fr: "Retours", de: "Feedback", zh: "反馈", ja: "ご意見")
        case .about:
            return L.m(lang, en: "About", id: "Tentang", nl: "Over", fr: "À propos", de: "Über", zh: "关于", ja: "情報")
        case .developerPreview:
            return L.m(lang, en: "Developer", id: "Pengembangan", nl: "Ontwikkeling", fr: "Développement", de: "Entwicklung", zh: "开发测试", ja: "開発・試用")
        }
    }
}

private struct SavedIssueReportEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let locationContext: String
    let message: String
    let photoCount: Int
    let createdAt: Date

    init(
        id: UUID = UUID(),
        locationContext: String,
        message: String,
        photoCount: Int = 0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.locationContext = locationContext
        self.message = message
        self.photoCount = photoCount
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.locationContext = try container.decode(String.self, forKey: .locationContext)
        self.message = try container.decode(String.self, forKey: .message)
        self.photoCount = (try? container.decode(Int.self, forKey: .photoCount)) ?? 0
        self.createdAt = try container.decode(Date.self, forKey: .createdAt)
    }
}

private struct IssueMailPayload: Identifiable {
    let id = UUID()
    let recipient: String
    let subject: String
    let body: String
    let attachments: [Data]
}

private struct IssueMailComposeView: UIViewControllerRepresentable {
    let payload: IssueMailPayload
    let onComplete: (MFMailComposeResult) -> Void
    @Environment(\.dismiss) private var dismiss

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let parent: IssueMailComposeView
        init(_ parent: IssueMailComposeView) { self.parent = parent }

        func mailComposeController(
            _ controller: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: Error?
        ) {
            parent.dismiss()
            parent.onComplete(result)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let vc = MFMailComposeViewController()
        vc.mailComposeDelegate = context.coordinator
        vc.setToRecipients([payload.recipient])
        vc.setSubject(payload.subject)
        vc.setMessageBody(payload.body, isHTML: false)
        for (idx, jpegData) in payload.attachments.enumerated() {
            vc.addAttachmentData(jpegData, mimeType: "image/jpeg", fileName: "issue-photo-\(idx + 1).jpg")
        }
        return vc
    }

    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}
}

// MARK: - Root Settings Screen (Isolated View Graph — Zero Cross-HostingController Namespace, Zero Blank Collapse!)

struct SettingsView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranAudioRef) private var audioRef
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    @Namespace private var profileNameLiquidNS

    @State private var settingsPath: [SettingsSubpage] = []
    @State private var isEditingProfileName: Bool = false
    @State private var profileNameDraft: String = ""
    @State private var profileNameJellyScale: CGFloat = 1.0
    @State private var streakLunarReveal: CGFloat = 0.0
    @State private var streakDisplayedCount: Int = 0
    @State private var streakEntranceTask: Task<Void, Never>? = nil
    @State private var meLiveScrollY: CGFloat = 0
    @State private var meScrollVelocityY: CGFloat = 0
    @State private var streakCardRestingRect: CGRect = .zero
    @State private var greetingPillRestingRect: CGRect = .zero
    @State private var greetingPillNaturalWidth: CGFloat = 172
    @State private var streakPillMeasuredWidth: CGFloat = 184
    @State private var scrollToMeTopTick: Int = 0
    @FocusState private var isProfileNameFocused: Bool

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private static func smoothStep(_ edge0: CGFloat, _ edge1: CGFloat, _ x: CGFloat) -> CGFloat {
        let t = min(1.0, max(0.0, (x - edge0) / max(0.0001, edge1 - edge0)))
        return t * t * (3.0 - 2.0 * t)
    }

    private static func smootherStep(_ edge0: CGFloat, _ edge1: CGFloat, _ x: CGFloat) -> CGFloat {
        let t = min(1.0, max(0.0, (x - edge0) / max(0.0001, edge1 - edge0)))
        return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
    }

    private static func liquidGlide(_ edge0: CGFloat, _ edge1: CGFloat, _ x: CGFloat, launchWeight: CGFloat = 0.58) -> CGFloat {
        let t = min(1.0, max(0.0, (x - edge0) / max(0.0001, edge1 - edge0)))
        let decel = 1.0 - (1.0 - t) * (1.0 - t)
        let quintic = t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
        return launchWeight * decel + (1.0 - launchWeight) * quintic
    }

    private static func cubicBezier(_ p0: CGFloat, _ p1: CGFloat, _ p2: CGFloat, _ p3: CGFloat, _ u: CGFloat) -> CGFloat {
        let inv = 1.0 - u
        let inv2 = inv * inv
        let u2 = u * u
        return inv2 * inv * p0 + 3.0 * inv2 * u * p1 + 3.0 * inv * u2 * p2 + u2 * u * p3
    }

    private var streakLiveRect: CGRect {
        guard streakCardRestingRect.width > 60 else { return .zero }
        return streakCardRestingRect.offsetBy(dx: 0, dy: -meLiveScrollY)
    }

    private var streakMorphProgress: CGFloat {
        guard !isEditingProfileName,
              settingsPath.isEmpty,
              meLiveScrollY > 2.0 else { return 0.0 }
        let rect = streakLiveRect
        guard rect.width > 80, rect.height > 80 else { return 0.0 }
        // Guaranteed 0.0 at rest (meLiveScrollY <= 2.0) — begins condensing ONLY as the user actually scrolls!
        let restTop = max(50.0, streakCardRestingRect.minY)
        let triggerY = restTop - 2.0
        let span = max(124.0, rect.height * 0.88)
        return min(1.0, max(0.0, (triggerY - rect.minY) / span))
    }

    private var streakPillLandingSquish: CGSize {
        let p = streakMorphProgress
        guard p > 0.78 && p < 0.999 else { return CGSize(width: 1.0, height: 1.0) }
        let u = (p - 0.78) / 0.219
        let wave = sin(u * .pi)
        let sx = 1.0 + wave * 0.032
        let sy = 1.0 + wave * 0.032
        return CGSize(width: sx, height: sy)
    }

    private func replayManazilStreakAnimation() {
        streakEntranceTask?.cancel()
        store.recalculateUnifiedHabitStreak()
        store.syncWidgetSharedDefaults()
        let targetDays = store.streakDays
        var resetTx = Transaction()
        resetTx.disablesAnimations = true
        withTransaction(resetTx) {
            streakLunarReveal = 0.0
            streakDisplayedCount = 0
        }
        streakEntranceTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 55_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.interpolatingSpring(mass: 0.52, stiffness: 145, damping: 14.5)) {
                streakLunarReveal = 1.0
                streakDisplayedCount = targetDays
            }
        }
    }

    private var kenyalProfileNameSpring: Animation {
        .interpolatingSpring(mass: 0.42, stiffness: 285, damping: 13.8)
    }

    private func openAllSettings() {
        if isEditingProfileName {
            commitProfileNameEdit()
        }
        store.isInsideSettingsSubpage = true
        settingsPath = [.allSettings]
    }

    private func beginProfileNameEdit() {
        QuranHaptics.selection()
        profileNameDraft = store.userDisplayName
        withAnimation(.interpolatingSpring(mass: 0.34, stiffness: 360, damping: 12.5)) {
            profileNameJellyScale = 1.038
        }
        withAnimation(kenyalProfileNameSpring) {
            isEditingProfileName = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            isProfileNameFocused = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            withAnimation(kenyalProfileNameSpring) {
                profileNameJellyScale = 1.0
            }
        }
    }

    private func commitProfileNameEdit() {
        let cleaned = profileNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        isProfileNameFocused = false
        quranDismissKeyboard()
        store.userDisplayName = cleaned
        if !cleaned.isEmpty {
            store.hasCompletedStartNamePrompt = true
        }
        QuranHaptics.success()
        withAnimation(.interpolatingSpring(mass: 0.34, stiffness: 360, damping: 12.5)) {
            profileNameJellyScale = 0.97
        }
        withAnimation(kenyalProfileNameSpring) {
            isEditingProfileName = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(kenyalProfileNameSpring) {
                profileNameJellyScale = 1.0
            }
        }
    }

    private func greetingSalutation(for lang: AppLanguage) -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour >= 4 && hour < 11 {
            return L.m(lang, en: "Good Morning", id: "Selamat Pagi", nl: "Goedemorgen", fr: "Bonjour", de: "Guten Morgen", zh: "早上好", ja: "おはようございます")
        } else if hour >= 11 && hour < 15 {
            return L.m(lang, en: "Good Afternoon", id: "Selamat Siang", nl: "Goedemiddag", fr: "Bon après-midi", de: "Guten Tag", zh: "下午好", ja: "こんにちは")
        } else if hour >= 15 && hour < 19 {
            return L.m(lang, en: "Good Evening", id: "Selamat Sore", nl: "Goedenavond", fr: "Bonsoir", de: "Guten Abend", zh: "傍晚好", ja: "こんばんは")
        } else {
            return L.m(lang, en: "Peaceful Night", id: "Selamat Malam", nl: "Goedenacht", fr: "Bonne soirée", de: "Gute Nacht", zh: "晚上好", ja: "こんばんは")
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let trimmedName = store.userDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let firstName: String = {
            guard !trimmedName.isEmpty else { return "" }
            return trimmedName.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? trimmedName
        }()
        let lastReadSurahObj = store.lastRead.flatMap { repository.surah($0.surahNumber) }
        let lastReadPrimary: String = {
            guard let s = lastReadSurahObj else {
                return L.m(lang, en: "Al-Fatihah", id: "Al-Fatihah", nl: "Al-Fatihah", fr: "Al-Fatihah", de: "Al-Fatihah", zh: "开端章", ja: "アル・ファーティハ")
            }
            return store.isTranslationOnlyActive ? s.meaning(for: lang) : s.name
        }()
        let lastReadSub: String = {
            if let pos = store.lastRead {
                return "\(L.verse(lang)) \(pos.ayahNumber)"
            }
            return L.m(lang, en: "Start reading", id: "Mulai baca", nl: "Begin lezen", fr: "Commencer", de: "Lesen starten", zh: "开始诵读", ja: "読み始める")
        }()
        let streakMorphP = streakMorphProgress
        let nightThemeTokens = theme.previewTokens(isDark: true)
        let nocturnalCardTokens = QuranThemeTokens(
            canvas: Color(red: 0.04, green: 0.06, blue: 0.11),
            ambientGlow: nightThemeTokens.ambientGlow,
            secondaryGlow: nightThemeTokens.secondaryGlow,
            elevatedSurface: Color(red: 0.06, green: 0.08, blue: 0.14),
            insetSurface: Color.white.opacity(0.10),
            subtleFill: Color.white.opacity(0.08),
            closeButtonFill: Color.white.opacity(0.14),
            hairline: Color.white.opacity(0.13),
            strongHairline: Color.white.opacity(0.22),
            primaryInk: Color(red: 0.97, green: 0.97, blue: 0.98),
            secondaryInk: Color(red: 0.72, green: 0.76, blue: 0.84),
            primaryButtonFill: nightThemeTokens.primaryButtonFill,
            primaryButtonLabel: nightThemeTokens.primaryButtonLabel,
            accent: nightThemeTokens.accent,
            softGold: nightThemeTokens.softGold
        )

        NavigationStack(path: $settingsPath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                ScrollViewReader { meScrollProxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            Color.clear
                                .frame(height: 62)
                                .id("settings-root-top")

                            VStack(alignment: .leading, spacing: 16) {
                                // 1. Clean Minimalist Native iOS Unified Overview Card (Nocturnal 3D Selenographic Moon + Natural Twinkling Starfield!)

                                VStack(alignment: .leading, spacing: 15) {
                                    MeManazilLunarStreakWidget(
                                        streakDays: store.streakDays,
                                        displayedDays: streakDisplayedCount,
                                        revealProgress: streakLunarReveal,
                                        isTodayActive: store.isTodayHabitStreakActive,
                                        tokens: nocturnalCardTokens,
                                        isDark: true,
                                        lang: lang
                                    ) {
                                        QuranHaptics.selection()
                                        replayManazilStreakAnimation()
                                    }

                                    Divider()
                                        .overlay(nocturnalCardTokens.hairline)

                                    // Clean 3-Column Interactive Quick Overview Strip (Zero Duplicate Function!)
                                    HStack(spacing: 0) {
                                        let todayPillars = store.todayCompletedHabitPillarsCount
                                        Button {
                                            QuranHaptics.selection()
                                            store.selectedTab = .search
                                        } label: {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(L.m(lang, en: "Today's Habits", id: "Ibadah Hari Ini", nl: "Vandaag", fr: "Aujourd’hui", de: "Heute", zh: "今日功修", ja: "今日の習慣"))
                                                    .font(.system(size: 11, weight: .regular))
                                                    .foregroundStyle(nocturnalCardTokens.secondaryInk)
                                                    .lineLimit(1)
                                                Text(
                                                    L.m(
                                                        lang,
                                                        en: "\(todayPillars)/5 done",
                                                        id: "\(todayPillars)/5 selesai",
                                                        nl: "\(todayPillars)/5 klaar",
                                                        fr: "\(todayPillars)/5 faits",
                                                        de: "\(todayPillars)/5 erledigt",
                                                        zh: "已完成 \(todayPillars)/5",
                                                        ja: "\(todayPillars)/5 完了"
                                                    )
                                                )
                                                .font(.system(size: 14, weight: .semibold).monospacedDigit())
                                                .foregroundStyle(todayPillars > 0 ? nocturnalCardTokens.primaryInk : nocturnalCardTokens.secondaryInk)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.82)
                                            }
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)

                                        Rectangle()
                                            .fill(nocturnalCardTokens.hairline)
                                            .frame(width: 0.75, height: 28)
                                            .padding(.horizontal, 10)

                                        Button {
                                            QuranHaptics.selection()
                                            store.openLastRead()
                                        } label: {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(lastReadSub)
                                                    .font(.system(size: 11, weight: .regular).monospacedDigit())
                                                    .foregroundStyle(nocturnalCardTokens.secondaryInk)
                                                    .lineLimit(1)
                                                Text(lastReadPrimary)
                                                    .font(.system(size: 14, weight: .semibold))
                                                    .foregroundStyle(nocturnalCardTokens.primaryInk)
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.80)
                                            }
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)

                                        Rectangle()
                                            .fill(nocturnalCardTokens.hairline)
                                            .frame(width: 0.75, height: 28)
                                            .padding(.horizontal, 10)

                                        Button {
                                            QuranHaptics.selection()
                                            store.showKhatamSheet = true
                                        } label: {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(L.m(lang, en: "Daily Goal", id: "Target Harian", nl: "Dagdoel", fr: "Objectif", de: "Tagesziel", zh: "每日目标", ja: "今日の目標"))
                                                    .font(.system(size: 11, weight: .regular))
                                                    .foregroundStyle(nocturnalCardTokens.secondaryInk)
                                                    .lineLimit(1)
                                                Text("\(store.readPagesToday.count)/\(store.dailyPageGoal) \(L.pagesFull(lang).lowercased())")
                                                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                                                    .foregroundStyle(nocturnalCardTokens.accent)
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.82)
                                            }
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(16)
                                .background {
                                    let cardShape = RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    ZStack {
                                        // Deep Nocturnal Astronomical Sky Harmonized Subtly with Active Theme Undertone
                                        LinearGradient(
                                            colors: [
                                                Color(red: 0.032, green: 0.046, blue: 0.098),
                                                Color(red: 0.055, green: 0.078, blue: 0.156),
                                                Color(red: 0.072, green: 0.104, blue: 0.196)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )

                                        // Subtle theme-harmonized nocturnal horizon tint
                                        RadialGradient(
                                            colors: [
                                                nightThemeTokens.accent.opacity(0.16),
                                                .clear
                                            ],
                                            center: UnitPoint(x: 0.92, y: 0.12),
                                            startRadius: 8,
                                            endRadius: 220
                                        )

                                        // Fine honed nocturnal mineral grain
                                        QuranTactileGrainOverlay(isDark: true, intensity: 0.60)
                                            .blendMode(.overlay)

                                        // Living Astronomical Pinpoint Twinkling Stars (auto-paused when off-tab, in subpage, or docked!)
                                        QuranTwinklingStarfieldView(
                                            starCount: 38,
                                            animated: true,
                                            isPaused: store.selectedTab != .settings || !settingsPath.isEmpty || streakMorphP > 0.002,
                                            brightnessScale: 1.12
                                        )

                                        // Unclipped card-level lunar aura radiating seamlessly behind the 54pt 3D Moon sphere
                                        GeometryReader { cardGeo in
                                            RadialGradient(
                                                stops: [
                                                    .init(color: Color(red: 1.0, green: 0.97, blue: 0.88).opacity(0.24), location: 0.0),
                                                    .init(color: nightThemeTokens.accent.opacity(0.10), location: 0.44),
                                                    .init(color: .clear, location: 1.0)
                                                ],
                                                center: UnitPoint(
                                                    x: min(0.5, 43.0 / max(1, cardGeo.size.width)),
                                                    y: min(0.6, 43.0 / max(1, cardGeo.size.height))
                                                ),
                                                startRadius: 12,
                                                endRadius: 156
                                            )
                                        }
                                    }
                                    .clipShape(cardShape)
                                    .overlay(
                                        cardShape.strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
                                    )
                                    .shadow(color: Color.black.opacity(isDarkResolved ? 0.34 : 0.14), radius: 14, x: 0, y: 6)
                                }
                                .opacity(streakMorphP > 0.002 ? 0.0 : 1.0)
                                .allowsHitTesting(streakMorphP <= 0.002)
                                .onGeometryChange(for: CGRect.self) { geo in
                                    geo.frame(in: .named("meScrollContentSpace"))
                                } action: { nextRect in
                                    if nextRect.width > 60 && nextRect != streakCardRestingRect {
                                        streakCardRestingRect = nextRect
                                    }
                                }

                                // 2. Inline Interactive Native iOS Habit & Mood Summary (Mood Tracker Directly Under Streak Card!)
                                HabitJourneySummaryPageView(
                                    isInlineEmbedded: true,
                                    onOpenMoodTracker: {
                                        store.isInsideSettingsSubpage = true
                                        if settingsPath.last != .moodTracker {
                                            settingsPath.append(.moodTracker)
                                        }
                                    }
                                )
                                .id("me-post-streak-anchor")
                            }
                            .padding(.horizontal, 18)
                            .quranSmartBottomClearance(hasNavbar: true)
                            .quranAdaptiveCanvasColumn()
                        }
                        .coordinateSpace(name: "meScrollContentSpace")
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: scrollToMeTopTick) { _, _ in
                        withAnimation(QuranLiquidSpring.viscous) {
                            meScrollProxy.scrollTo("settings-root-top", anchor: .top)
                        }
                    }
                    .onScrollPhaseChange { oldPhase, newPhase in
                        guard (oldPhase == .interacting || oldPhase == .decelerating),
                              newPhase == .idle,
                              !isEditingProfileName,
                              settingsPath.isEmpty else { return }
                        let p = streakMorphProgress
                        if p > 0.06 && p < 0.94 {
                            withAnimation(.spring(duration: 0.34, bounce: 0.04)) {
                                if p >= 0.44 {
                                    meScrollProxy.scrollTo("me-post-streak-anchor", anchor: UnitPoint(x: 0.5, y: 0.085))
                                } else {
                                    meScrollProxy.scrollTo("settings-root-top", anchor: .top)
                                }
                            }
                        }
                    }
                    .onScrollGeometryChange(for: CGFloat.self) { geo in
                        let rawY = geo.contentOffset.y + geo.contentInsets.top
                        let maxOffset = max(1, geo.contentSize.height - geo.containerSize.height)
                        let clamped = min(max(-72.0, rawY), maxOffset)
                        // Ultra-fine 0.05pt Retina sub-pixel tracking inside the 268pt Streak Card morph horizon for locked 120Hz fluidity; locked beyond 268pt for 0% root body diffing!
                        if clamped <= 268.0 {
                            return (clamped * 20.0).rounded() * 0.05
                        }
                        return 268.0
                    } action: { oldY, nextY in
                        let dy = nextY - oldY
                        if nextY <= 268.0 || oldY <= 268.0 {
                            meLiveScrollY = nextY
                            meScrollVelocityY = min(1.0, max(-1.0, (meScrollVelocityY * 0.55) + (dy / 22.0) * 0.45))
                        }
                    }
                    .onReceive(NotificationCenter.default.publisher(for: .quranActiveTabReselected)) { note in
                        guard (note.userInfo?["index"] as? Int) == 3 else { return }
                        QuranHaptics.selection()
                        if !settingsPath.isEmpty {
                            withAnimation(QuranLiquidSpring.viscous) {
                                settingsPath.removeAll()
                                store.isInsideSettingsSubpage = false
                            }
                        } else {
                            withAnimation(QuranLiquidSpring.viscous) {
                                meScrollProxy.scrollTo("settings-root-top", anchor: .top)
                            }
                        }
                    }
                    .quranStatusBarScrollBlur(syncsRootTabBar: true)
                }

                // Floating Top-Corner Native iOS 26 / 27 Liquid Glass Greeting+FirstName Morphing Pillbar + Settings Orb
                settingsRootGlassContainer {
                    HStack(spacing: 10) {
                        if isEditingProfileName {
                            HStack(spacing: 6) {
                                TextField(
                                    L.m(
                                        lang,
                                        en: "Your name",
                                        id: "Nama panggilanmu",
                                        nl: "Jouw naam",
                                        fr: "Votre prénom",
                                        de: "Dein Name",
                                        zh: "你的称呼",
                                        ja: "お名前"
                                    ),
                                    text: $profileNameDraft
                                )
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .tint(t.accent)
                                .focused($isProfileNameFocused)
                                .submitLabel(.done)
                                .autocorrectionDisabled()
                                .onSubmit {
                                    commitProfileNameEdit()
                                }

                                if !profileNameDraft.isEmpty {
                                    Button {
                                        QuranHaptics.light()
                                        profileNameDraft = ""
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 14.5))
                                            .foregroundStyle(t.secondaryInk.opacity(0.58))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .frame(height: 40)
                            .quranGlassCapsule(interactive: true)
                            .matchedGeometryEffect(id: "meProfileNameLiquidBody", in: profileNameLiquidNS)
                            .scaleEffect(x: profileNameJellyScale, y: 2.0 - profileNameJellyScale)

                            Button {
                                commitProfileNameEdit()
                            } label: {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 14.5, weight: .bold))
                                    .foregroundStyle(t.accent)
                                    .frame(width: 40, height: 40)
                                    .contentShape(Circle())
                                    .quranGlassOrb(interactive: true)
                                    .matchedGeometryEffect(id: "meProfileNameLiquidAction", in: profileNameLiquidNS)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L.continueButton(lang))
                        } else {
                            // STRICT SINGLE-CAPSULE OWNERSHIP:
                            // - streakMorphP < 0.28: Greeting capsule retracts cleanly upward & unmounts completely at 0.28 before the condensing Streak capsule enters the header band!
                            // - 0.28 <= streakMorphP < 0.996: ZERO header capsule mounted (floatingMeStreakMorphVessel ALONE owns the screen — impossible to double-border!)
                            // - streakMorphP >= 0.996: Exact 1-frame pixel-locked handoff to docked Streak capsule!
                            let pillSquish = streakPillLandingSquish

                            ZStack(alignment: .leading) {
                                Color.clear
                                    .frame(
                                        width: streakMorphP >= 0.28 ? streakPillMeasuredWidth : greetingPillNaturalWidth,
                                        height: 40
                                    )
                                    .allowsHitTesting(false)

                                if streakMorphP < 0.28 {
                                    let greetEase = Self.smootherStep(0.0, 0.27, streakMorphP)
                                    Button {
                                        beginProfileNameEdit()
                                    } label: {
                                        greetingInlinePillContent(firstName: firstName, tokens: t, lang: lang)
                                            .contentShape(Capsule(style: .continuous))
                                            .quranGlassCapsule(interactive: true)
                                            .matchedGeometryEffect(id: "meProfileNameLiquidBody", in: profileNameLiquidNS)
                                    }
                                    .buttonStyle(.plain)
                                    .scaleEffect(
                                        x: profileNameJellyScale * (1.0 - 0.08 * greetEase),
                                        y: (2.0 - profileNameJellyScale) * (1.0 - 0.08 * greetEase),
                                        anchor: .leading
                                    )
                                    .offset(y: -8.0 * greetEase)
                                    .opacity(Double(1.0 - greetEase))
                                    .allowsHitTesting(streakMorphP < 0.14)
                                } else if streakMorphP >= 0.996 {
                                    Button {
                                        QuranHaptics.selection()
                                        scrollToMeTopTick &+= 1
                                    } label: {
                                        dockedLunarStreakInlineContent(
                                            nocturnalTokens: nocturnalCardTokens,
                                            tokens: t,
                                            lang: lang
                                        )
                                        .frame(width: streakPillMeasuredWidth, height: 40, alignment: .leading)
                                        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                        .quranMorphingLiquidGlass(cornerRadius: 20, interactive: true)
                                    }
                                    .buttonStyle(.plain)
                                    .scaleEffect(
                                        x: pillSquish.width,
                                        y: pillSquish.height,
                                        anchor: .leading
                                    )
                                }
                            }
                            .background {
                                // Zero-glass hidden natural width measurers so the morph vessel lands on the exact 0.0pt-error pixel width!
                                ZStack(alignment: .leading) {
                                    greetingInlinePillContent(firstName: firstName, tokens: t, lang: lang)
                                        .fixedSize(horizontal: true, vertical: false)
                                        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { w in
                                            if w > 50 && abs(w - greetingPillNaturalWidth) > 0.5 {
                                                greetingPillNaturalWidth = w
                                            }
                                        }

                                    dockedLunarStreakInlineContent(
                                        nocturnalTokens: nocturnalCardTokens,
                                        tokens: t,
                                        lang: lang
                                    )
                                    .fixedSize(horizontal: true, vertical: false)
                                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { w in
                                        if w > 60 && abs(w - streakPillMeasuredWidth) > 0.5 {
                                            streakPillMeasuredWidth = w
                                        }
                                    }
                                }
                                .hidden()
                                .allowsHitTesting(false)
                            }
                            .onGeometryChange(for: CGRect.self) { geo in
                                geo.frame(in: .named("meRootSpace"))
                            } action: { nextRect in
                                if nextRect.width > 20 && streakMorphP < 0.02 && nextRect != greetingPillRestingRect {
                                    greetingPillRestingRect = nextRect
                                }
                            }

                            Spacer(minLength: 8)

                            Button {
                                QuranHaptics.selection()
                                openAllSettings()
                            } label: {
                                Image(systemName: "gearshape")
                                    .font(.system(size: 16.5, weight: .medium))
                                    .foregroundStyle(t.primaryInk)
                                    .frame(width: 40, height: 40)
                                    .contentShape(Circle())
                                    .quranGlassOrb(interactive: true)
                                    .matchedGeometryEffect(id: "meProfileNameLiquidAction", in: profileNameLiquidNS)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L.settingsTitle(lang))
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .quranAdaptiveCanvasColumn()
                .zIndex(20)

                // Continuous 120Hz Reversible Viscoelastic ("Kenyal") Morphing Vessel: SOLE owner across 0.002 ..< 0.996!
                if !isEditingProfileName && settingsPath.isEmpty && streakMorphP > 0.002 && streakMorphP < 0.996 {
                    floatingMeStreakMorphVessel(
                        progress: streakMorphP,
                        nocturnalTokens: nocturnalCardTokens,
                        nightAccent: nightThemeTokens.accent,
                        lastReadSub: lastReadSub,
                        lastReadPrimary: lastReadPrimary,
                        tokens: t,
                        lang: lang
                    )
                    .zIndex(21)
                }
            }
            .coordinateSpace(name: "meRootSpace")
            .quranRootTabBarVisibility()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: SettingsSubpage.self) { subpage in
                Group {
                    switch subpage {
                    case .moodTracker:
                        JournalMoodTrackerSubpageView(
                            onBack: {
                                if !settingsPath.isEmpty {
                                    settingsPath.removeLast()
                                }
                                store.isInsideSettingsSubpage = !settingsPath.isEmpty
                            },
                            onOpenNote: { targetNote in
                                store.pendingOpenNoteID = targetNote.id
                                store.selectedTab = .bookmarks
                            }
                        )
                    case .journalLock:
                        JournalLockSettingsPageView()
                    case .themeAtelier:
                        ThemeAtelierPageView()
                    case .tajwidGuide:
                        TajwidGuidePageView()
                    case .hijriCalendar:
                        HijriCalendarSettingsPageView()
                    case .prayerTone:
                        QuranRingtonePickerPageView(kind: .prayerTime)
                    case .reminderTone:
                        QuranRingtonePickerPageView(kind: .otherReminders)
                    default:
                        SettingsSubpageHostView(
                            subpage: subpage,
                            onPushSubpage: { next in
                                if settingsPath.last != next {
                                    settingsPath.append(next)
                                }
                            },
                            onResetRootPath: {
                                settingsPath.removeAll()
                                store.isInsideSettingsSubpage = false
                            }
                        )
                    }
                }
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(QuranQiblaService.shared)
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .quranEnableNativeSwipeBack()
            }
        }
        .onChange(of: store.pendingSettingsSubpageRaw) { _, raw in
            guard let raw else { return }
            store.pendingSettingsSubpageRaw = nil
            if let target = SettingsSubpage(rawValue: raw), settingsPath.last != target {
                store.isInsideSettingsSubpage = true
                settingsPath.append(target)
            }
        }
        .onAppear {
            if let raw = store.pendingSettingsSubpageRaw {
                store.pendingSettingsSubpageRaw = nil
                if let target = SettingsSubpage(rawValue: raw), settingsPath.last != target {
                    settingsPath = [target]
                }
            }
            store.isInsideSettingsSubpage = !settingsPath.isEmpty
            if store.selectedTab == .settings {
                QuranTabBarAnimator.syncStoreSubscreenState(!settingsPath.isEmpty, animated: false)
                replayManazilStreakAnimation()
            } else {
                streakDisplayedCount = store.streakDays
                streakLunarReveal = 1.0
            }
            Task { await audioRef?.refreshOfflineInventoryIfNeeded() }
        }
        .onChange(of: store.streakDays) { _, nextDays in
            withAnimation(.interpolatingSpring(mass: 0.48, stiffness: 165, damping: 14.0)) {
                streakDisplayedCount = nextDays
                streakLunarReveal = 1.0
            }
        }
        .onChange(of: settingsPath) { _, newPath in
            store.isInsideSettingsSubpage = !newPath.isEmpty
            if store.selectedTab == .settings {
                QuranTabBarAnimator.syncStoreSubscreenState(!newPath.isEmpty, animated: true)
                if newPath.isEmpty {
                    replayManazilStreakAnimation()
                }
            }
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab == .settings {
                store.isInsideSettingsSubpage = !settingsPath.isEmpty
                QuranTabBarAnimator.syncStoreSubscreenState(!settingsPath.isEmpty, animated: true)
                if settingsPath.isEmpty {
                    replayManazilStreakAnimation()
                }
            }
        }
    }

    @ViewBuilder
    private func greetingInlinePillContent(
        firstName: String,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            if firstName.isEmpty {
                Text("\(greetingSalutation(for: lang)) · ")
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                Text(
                    L.m(
                        lang,
                        en: "Set Name",
                        id: "Isi Nama",
                        nl: "Naam",
                        fr: "Prénom",
                        de: "Name",
                        zh: "设置称呼",
                        ja: "名前を設定"
                    )
                )
                .font(.system(size: 14.8, weight: .bold))
                .foregroundStyle(t.accent)
            } else {
                Text("\(greetingSalutation(for: lang)), ")
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                Text(firstName)
                    .font(.system(size: 15.2, weight: .bold))
                    .foregroundStyle(t.accent)
            }
        }
        .tracking(-0.2)
        .lineLimit(1)
        .minimumScaleFactor(0.78)
        .padding(.horizontal, 16)
        .frame(height: 40)
    }

    @ViewBuilder
    private func dockedLunarStreakInlineContent(
        nocturnalTokens: QuranThemeTokens,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let days = store.streakDays
        let illum = max(0.08, MeManazilLunarStreakWidget.lunarIllumination(for: days))
        let arc = MeManazilLunarStreakWidget.orbitalArc(for: days)
        let unit = MeManazilLunarStreakWidget.dayUnit(for: lang, days: days)
        let phaseTitle = MeManazilLunarStreakWidget.phaseTitle(for: lang, streakDays: days)

        HStack(spacing: 8.5) {
            // Pure Floating 3D Rotating Selenographic Moon in Left Corner (Zero dark gray border ring!)
            ManazilSphericalMoonOrbView(
                illumination: illum,
                orbitalArc: arc,
                isTodayActive: store.isTodayHabitStreakActive,
                haloPulse: true,
                tokens: nocturnalTokens,
                isDark: true,
                isPaused: store.selectedTab != .settings || !settingsPath.isEmpty
            )
            .frame(width: 25.5, height: 25.5)
            .shadow(
                color: isDarkResolved
                    ? Color(red: 1.0, green: 0.96, blue: 0.86).opacity(0.28)
                    : Color.black.opacity(0.22),
                radius: 4,
                x: 0,
                y: 1.5
            )

            HStack(alignment: .firstTextBaseline, spacing: 4.5) {
                Text("\(days)")
                    .font(.system(size: 15, weight: .bold, design: .rounded).monospacedDigit())
                    .tracking(-0.3)
                    .foregroundStyle(t.primaryInk)

                Text(unit)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)

                Text("·")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk.opacity(0.55))

                Text(phaseTitle)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(t.accent)
                    .lineLimit(1)
            }
        }
        .padding(.leading, 8)
        .padding(.trailing, 14)
        .frame(height: 40)
    }

    @ViewBuilder
    private func floatingMeStreakMorphVessel(
        progress rawP: CGFloat,
        nocturnalTokens: QuranThemeTokens,
        nightAccent: Color,
        lastReadSub: String,
        lastReadPrimary: String,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let isDark = isDarkResolved
        let restRect = streakCardRestingRect
        let startW = max(220, restRect.width)
        let startH = max(126, restRect.height)
        let triggerY = max(50.0, restRect.minY) - 2.0
        let targetW = max(136, streakPillMeasuredWidth)
        let targetH: CGFloat = 40.0

        let targetMinX: CGFloat = greetingPillRestingRect.width > 20 ? greetingPillRestingRect.minX : 18.0
        let targetMidX: CGFloat = targetMinX + targetW * 0.5
        let targetMidY: CGFloat = greetingPillRestingRect.height > 10 ? greetingPillRestingRect.midY : 26.0

        let u = Self.liquidGlide(0.0, 1.0, rawP, launchWeight: 0.56)

        // Instant-response smooth condensation into exact (targetW, 40.0) at rawP == 1.0 (0.0pt geometric error, zero blob distortion!)
        let hEase = Self.liquidGlide(0.0, 0.70, rawP, launchWeight: 0.56)
        let wEase = Self.liquidGlide(0.0, 0.86, rawP, launchWeight: 0.48)
        let baseW = startW + (targetW - startW) * wEase
        let baseH = startH + (targetH - startH) * hEase

        let velBreath = sin(rawP * .pi) * min(0.022, abs(meScrollVelocityY) * 0.026)
        let stretchY = 1.0 + velBreath
        let squishX = 1.0 / max(0.96, sqrt(stretchY))

        let liveW = baseW * squishX
        let liveH = baseH * stretchY

        let maxR = min(liveW, liveH) * 0.5
        let startRoundFrac = min(1.0, 22.0 / max(22.0, min(startW, startH) * 0.5))
        let roundEase = Self.liquidGlide(0.0, 0.68, rawP, launchWeight: 0.45)
        let liveCornerRadius = maxR * (startRoundFrac + (1.0 - startRoundFrac) * roundEase)
        let liveShape = RoundedRectangle(cornerRadius: liveCornerRadius, style: .continuous)

        // Anchored trigger-line trajectory with 1:1 finger-tracking launch: stays cleanly below the header bar while Greeting Pill retracts (0.0 ..< 0.28), then glides smoothly into the top-left Pillbar socket!
        let p0X = restRect.midX
        let p0Y = triggerY + startH * 0.5
        let dx = targetMidX - p0X
        let p1X = p0X + dx * 0.66
        let p1Y = p0Y - 30.0
        let p2X = targetMidX
        let p2Y = targetMidY + 20.0

        let liveMidX = Self.cubicBezier(p0X, p1X, p2X, targetMidX, u)
        let liveMidY = Self.cubicBezier(p0Y, p1Y, p2Y, targetMidY, u)

        // Clean optical cross-dissolve from starry nocturnal card directly into crystal-clear native iOS 26 / 27 Liquid Glass!
        let nocturnalBackdropAlpha = Double(1.0 - Self.smootherStep(0.08, 0.54, rawP))
        let cardAuxDetailsAlpha = Double(1.0 - Self.smootherStep(0.02, 0.30, rawP))
        let pillInkBlend = Double(Self.smootherStep(0.24, 0.64, rawP))
        let cardShadowOpacity = (isDark ? 0.32 : 0.12) * Double(1.0 - u)

        // Continuous Closed-Form Moon Trajectory inside the vessel: (43, 45) @ 54pt -> (20.75, 20) @ 25.5pt!
        let moonEase = Self.smootherStep(0.0, 0.84, rawP)
        let liveMoonSize: CGFloat = 54.0 + (25.5 - 54.0) * moonEase
        let liveMoonCenterX: CGFloat = 43.0 + (20.75 - 43.0) * moonEase
        let liveMoonCenterY: CGFloat = 45.0 + (20.0 - 45.0) * moonEase

        let textLeadingX: CGFloat = 84.0 + (42.0 - 84.0) * moonEase
        let textCenterY: CGFloat = 45.0 + (20.0 - 45.0) * moonEase
        let countScale: CGFloat = 1.0 + (0.52 - 1.0) * moonEase

        let days = store.streakDays
        let illum = max(0.08, MeManazilLunarStreakWidget.lunarIllumination(for: days))
        let arc = MeManazilLunarStreakWidget.orbitalArc(for: days)
        let unit = MeManazilLunarStreakWidget.dayUnit(for: lang, days: days)
        let phaseTitle = MeManazilLunarStreakWidget.phaseTitle(for: lang, streakDays: days)
        let cycleDay = days > 0 ? (((days - 1) % 30) + 1) : 0
        let todayPillars = store.todayCompletedHabitPillarsCount

        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .allowsHitTesting(false)
            .overlay(alignment: .topLeading) {
                Button {
                    QuranHaptics.selection()
                    scrollToMeTopTick &+= 1
                } label: {
                    ZStack(alignment: .topLeading) {
                        if nocturnalBackdropAlpha > 0.005 {
                            ZStack {
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.032, green: 0.046, blue: 0.098),
                                        Color(red: 0.055, green: 0.078, blue: 0.156),
                                        Color(red: 0.072, green: 0.104, blue: 0.196)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )

                                RadialGradient(
                                    colors: [nightAccent.opacity(0.18), .clear],
                                    center: UnitPoint(x: 0.88, y: 0.16),
                                    startRadius: 6,
                                    endRadius: 190
                                )

                                QuranTwinklingStarfieldView(
                                    starCount: 24,
                                    animated: false,
                                    isPaused: true,
                                    brightnessScale: 1.05
                                )
                            }
                            .frame(width: liveW, height: liveH)
                            .clipShape(liveShape)
                            .opacity(nocturnalBackdropAlpha)
                        }

                        if cardAuxDetailsAlpha > 0.005 {
                            VStack(alignment: .leading, spacing: 15) {
                                HStack {
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 7) {
                                        Text("\(cycleDay)/30")
                                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(nocturnalTokens.primaryInk)
                                        Capsule(style: .continuous)
                                            .fill(nocturnalTokens.accent)
                                            .frame(width: max(8, 74 * arc), height: 4.5)
                                    }
                                }
                                .frame(height: 54)

                                Divider()
                                    .overlay(nocturnalTokens.hairline)

                                HStack(spacing: 0) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(L.m(lang, en: "Today's Habits", id: "Ibadah Hari Ini", ms: "Amalan Hari Ini"))
                                            .font(.system(size: 11, weight: .regular))
                                            .foregroundStyle(nocturnalTokens.secondaryInk)
                                            .lineLimit(1)
                                        Text(L.m(lang, en: "\(todayPillars)/5 done", id: "\(todayPillars)/5 selesai", ms: "\(todayPillars)/5 selesai"))
                                            .font(.system(size: 14, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(todayPillars > 0 ? nocturnalTokens.primaryInk : nocturnalTokens.secondaryInk)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                    Rectangle()
                                        .fill(nocturnalTokens.hairline)
                                        .frame(width: 0.75, height: 28)
                                        .padding(.horizontal, 10)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(lastReadSub)
                                            .font(.system(size: 11, weight: .regular).monospacedDigit())
                                            .foregroundStyle(nocturnalTokens.secondaryInk)
                                            .lineLimit(1)
                                        Text(lastReadPrimary)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(nocturnalTokens.primaryInk)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                    Rectangle()
                                        .fill(nocturnalTokens.hairline)
                                        .frame(width: 0.75, height: 28)
                                        .padding(.horizontal, 10)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(L.m(lang, en: "Daily Goal", id: "Target Harian", ms: "Sasaran Harian"))
                                            .font(.system(size: 11, weight: .regular))
                                            .foregroundStyle(nocturnalTokens.secondaryInk)
                                            .lineLimit(1)
                                        Text("\(store.readPagesToday.count)/\(store.dailyPageGoal) \(L.pagesFull(lang).lowercased())")
                                            .font(.system(size: 14, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(nocturnalTokens.accent)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .padding(16)
                            .frame(width: startW, height: startH, alignment: .topLeading)
                            .scaleEffect(
                                x: max(0.20, liveW / startW),
                                y: max(0.20, liveH / startH),
                                anchor: .topLeading
                            )
                            .frame(width: liveW, height: liveH, alignment: .topLeading)
                            .clipShape(liveShape)
                            .opacity(cardAuxDetailsAlpha)
                        }

                        // Unbroken Living 3D Rotating Selenographic Moon Gliding Seamlessly Into the Liquid Glass Pillbar!
                        ZStack {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [
                                            Color(red: 1.0, green: 0.97, blue: 0.88).opacity(0.24 * (1.0 - pillInkBlend)),
                                            .clear
                                        ],
                                        center: .center,
                                        startRadius: 4,
                                        endRadius: liveMoonSize * 0.85
                                    )
                                )
                                .frame(width: liveMoonSize * 1.6, height: liveMoonSize * 1.6)

                            ManazilSphericalMoonOrbView(
                                illumination: illum,
                                orbitalArc: arc,
                                isTodayActive: store.isTodayHabitStreakActive,
                                haloPulse: true,
                                tokens: nocturnalTokens,
                                isDark: true,
                                isPaused: false
                            )
                            .frame(width: liveMoonSize, height: liveMoonSize)
                            .shadow(
                                color: isDark
                                    ? Color(red: 1.0, green: 0.96, blue: 0.86).opacity(0.26)
                                    : Color.black.opacity(0.20 * pillInkBlend),
                                radius: 4.5,
                                x: 0,
                                y: 1.5
                            )
                        }
                        .position(x: liveMoonCenterX, y: liveMoonCenterY)

                        // Smoothly Condensing Streak Count & Lunar Phase Readout Beside the Rotating Moon
                        let textSpanW = max(80, liveW - textLeadingX - 10)
                        ZStack(alignment: .leading) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(alignment: .firstTextBaseline, spacing: 5) {
                                    Text("\(days)")
                                        .font(.system(size: 29, weight: .bold, design: .rounded).monospacedDigit())
                                        .tracking(-0.6)
                                        .foregroundStyle(nocturnalTokens.primaryInk)
                                    Text(unit)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundStyle(nocturnalTokens.secondaryInk)
                                }
                                Text(phaseTitle)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(nocturnalTokens.accent)
                                    .lineLimit(1)
                            }
                            .scaleEffect(countScale, anchor: .leading)
                            .opacity(1.0 - pillInkBlend)

                            HStack(alignment: .firstTextBaseline, spacing: 4.5) {
                                Text("\(days)")
                                    .font(.system(size: 15, weight: .bold, design: .rounded).monospacedDigit())
                                    .tracking(-0.3)
                                    .foregroundStyle(t.primaryInk)
                                Text(unit)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                Text("·")
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(t.secondaryInk.opacity(0.55))
                                Text(phaseTitle)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .lineLimit(1)
                            }
                            .opacity(pillInkBlend)
                        }
                        .frame(width: textSpanW, height: liveH, alignment: .leading)
                        .position(
                            x: textLeadingX + textSpanW * 0.5,
                            y: textCenterY
                        )
                    }
                    .frame(width: liveW, height: liveH, alignment: .topLeading)
                    .quranMorphingLiquidGlass(cornerRadius: liveCornerRadius, interactive: true)
                    .shadow(
                        color: Color.black.opacity(cardShadowOpacity),
                        radius: 14.0 * (1.0 - u),
                        x: 0,
                        y: 6.0 * (1.0 - u)
                    )
                    .contentShape(liveShape)
                }
                .buttonStyle(.plain)
                .allowsHitTesting(rawP > 0.72)
                .offset(
                    x: liveMidX - liveW * 0.5,
                    y: liveMidY - liveH * 0.5
                )
            }
    }

    @ViewBuilder
    private func settingsRootGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    private var rowDivider: some View {
        Divider()
            .overlay(theme.tokens.hairline)
            .padding(.leading, 59)
    }

    private func settingsNavRow(
        icon: String,
        title: String,
        value: String,
        action: @escaping () -> Void
    ) -> some View {
        let t = theme.tokens
        return Button {
            QuranHaptics.selection()
            action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14.5, weight: .medium))
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(t.primaryInk.opacity(0.86))
                    .frame(width: 32, height: 32)
                    .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(t.hairline, lineWidth: 0.75)
                    )

                Text(title)
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                Spacer(minLength: 8)

                Text(value)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
                    .truncationMode(.tail)

                QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                    .foregroundStyle(t.secondaryInk.opacity(0.65))
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Dedicated Full-Bleed Subpage Host (Own Namespace, True Edge-to-Edge Bottom Bezel Scrolling — Zero Cut-Off!)

private struct SettingsSubpageHostView: View {
    // MARK: - APP STORE SAFE DEVELOPER PREVIEW GATE (Hidden by default in Release builds; unlockable via 7 taps on Version in About)
    #if DEBUG
    fileprivate static let defaultDeveloperPreviewVisible: Bool = true
    #else
    fileprivate static let defaultDeveloperPreviewVisible: Bool = false
    #endif
    @AppStorage("alquran.devPreviewUnlocked") fileprivate var devPreviewUnlocked: Bool = false
    @State fileprivate var versionTapCounter: Int = 0

    fileprivate var isDeveloperPreviewVisible: Bool {
        Self.defaultDeveloperPreviewVisible || devPreviewUnlocked
    }

    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var qiblaService: QuranQiblaService
    @ObservedObject private var cloudSync = QuranCloudSyncService.shared
    @ObservedObject private var notifier = QuranPrayerNotifier.shared
    @ObservedObject private var vaultSecurity = QuranJournalVaultSecurity.shared
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    @Namespace private var localModeNamespace
    @Namespace private var localSpeedNamespace
    @Namespace private var localReadingModeNS
    @Namespace private var localRepeatModeNS
    @Namespace private var localAudioTextNS
    @Namespace private var localWatchPreviewNS
    @Namespace private var localWatchModeNS
    @Namespace private var localWatchFontNS
    @Namespace private var localWatchCycleNS

    let subpage: SettingsSubpage
    let onPushSubpage: (SettingsSubpage) -> Void
    let onResetRootPath: () -> Void

    @State private var watchSimTab: Int = 0 // 0 = Qur'an, 1 = Tasbih, 2 = Adzan
    @State private var watchSimOpenedSurah: Int? = nil // nil = 114 Surah List & Search, Int = Scrollable Surah Reader
    @State private var watchSimBrowseJuz: Bool = false
    @State private var watchSimSearchActive: Bool = false
    @State private var watchSimSearchQuery: String = ""
    @State private var showResetConfirm: Bool = false
    @State private var showClearAllAudioConfirm: Bool = false
    @State private var gpsResolvedCityPill: String? = nil
    @State private var gpsResolvedTask: Task<Void, Never>? = nil
    @State private var reportContextText: String = ""
    @State private var reportMessageText: String = ""
    @State private var reportPhotoItems: [PhotosPickerItem] = []
    @State private var attachedReportImages: [UIImage] = []
    @State private var isLoadingReportPhotos: Bool = false
    @State private var includeDiagnostics: Bool = true
    @State private var savedReports: [SavedIssueReportEntry] = []
    @State private var activeMailPayload: IssueMailPayload? = nil
    @FocusState private var isReportFieldFocused: Bool

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    switch subpage {
                    case .allSettings:
                        allSettingsDirectoryContent(lang: lang)
                    case .appearance:
                        appearanceCard(lang: lang)
                        languageCard
                    case .reading:
                        typographyCard(lang: lang)
                    case .audio:
                        audioAndDownloadsCard(lang: lang)
                    case .notifications:
                        notificationsCard(lang: lang)
                    case .prayerAndHijri:
                        prayerCard(lang: lang)
                        hijriSettingsCard(lang: lang)
                    case .widgetsAndGoals:
                        khatamGoalCard(lang: lang)
                        appleWatchAndSystemControlsCard(lang: lang)
                    case .appleWatch:
                        appleWatchStudioContent(lang: lang)
                    case .iCloudSync:
                        iCloudSyncCard(lang: lang)
                    case .reportIssue:
                        reportIssueCard(lang: lang)
                    case .about:
                        aboutCard(lang: lang)
                    case .developerPreview:
                        developerPreviewCard(lang: lang)
                    case .moodTracker, .journalLock, .themeAtelier, .tajwidGuide, .prayerTone, .reminderTone, .hijriCalendar:
                        EmptyView()
                    }
                }
                .padding(.horizontal, 18)
                .quranSmartBottomClearance(hasNavbar: false)
                .quranAdaptiveCanvasColumn()
            }
            .scrollDismissesKeyboard(.interactively)
            .ignoresSafeArea(edges: .bottom)
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()
            .onDisappear {
                QuranPrayerNotifier.shared.stopPreview()
                audio.stopReciterSamplePreview()
            }

            // Floating Native iOS 26 / 27 Liquid Glass Back Orb + Title Capsule
            subpageGlassHeaderContainer {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.light()
                        dismiss()
                    } label: {
                        QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.back(lang))

                    Text(subpage.title(for: lang))
                        .font(.system(size: 15.5, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)

                    Spacer()
                }
            }
            .quranSubpageFloatingHeaderAnchor()
            .quranAdaptiveCanvasColumn()
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
        .onAppear {
            if subpage == .reportIssue {
                loadSavedIssueReports()
            }
            if subpage == .audio || subpage == .allSettings {
                Task { await audio.refreshOfflineInventory() }
            }
        }
        .confirmationDialog(
            L.resetConfirmTitle(lang),
            isPresented: $showResetConfirm,
            titleVisibility: .visible
        ) {
            Button(L.resetLabel(lang), role: .destructive) {
                store.resetKhatamProgress()
            }
            Button(L.cancelLabel(lang), role: .cancel) {}
        }
        .confirmationDialog(
            L.m(
                lang,
                en: "Remove all downloaded offline audio?",
                id: "Hapus semua audio offline yang telah diunduh?",
                nl: "Alle gedownloade offline audio verwijderen?",
                fr: "Supprimer tous les audios hors ligne téléchargés ?",
                de: "Alle heruntergeladenen Offline-Audios entfernen?",
                zh: "确定删除所有已下载的离线音频吗？",
                ja: "ダウンロード済みのオフライン音声をすべて削除しますか？"
            ),
            isPresented: $showClearAllAudioConfirm,
            titleVisibility: .visible
        ) {
            Button(L.deleteLabel(lang), role: .destructive) {
                Task {
                    await audio.clearAudioCache()
                    store.showToast(L.toastCacheCleared(lang))
                }
            }
            Button(L.cancelLabel(lang), role: .cancel) {}
        }
        .sheet(item: $activeMailPayload) { payload in
            IssueMailComposeView(payload: payload) { result in
                if result == .sent || result == .saved {
                    recordLocalReportEntry()
                    reportMessageText = ""
                    reportContextText = ""
                    attachedReportImages = []
                    store.showSavedFeedback(
                        L.m(lang, en: "Sent", id: "Terkirim", nl: "Verzonden", fr: "Envoyé", de: "Gesendet", zh: "已发送", ja: "送信済み")
                    )
                }
            }
        }
        .onChange(of: reportPhotoItems) { _, items in
            guard !items.isEmpty else { return }
            let remaining = max(0, 4 - attachedReportImages.count)
            guard remaining > 0 else {
                reportPhotoItems = []
                return
            }
            let batch = Array(items.prefix(remaining))
            reportPhotoItems = []
            isLoadingReportPhotos = true
            Task {
                var loaded: [UIImage] = []
                for item in batch {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let rawImage = UIImage(data: data) {
                        let resized = await Task.detached(priority: .userInitiated) {
                            Self.downscaleReportImage(rawImage, maxDimension: 1440)
                        }.value
                        loaded.append(resized)
                    }
                }
                await MainActor.run {
                    withAnimation(QuranLiquidSpring.morph) {
                        attachedReportImages.append(contentsOf: loaded)
                        isLoadingReportPhotos = false
                    }
                    if !loaded.isEmpty {
                        QuranHaptics.light()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func subpageGlassHeaderContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    // MARK: - 1. Appearance & Language

    private func appearanceCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let activeTheme = store.effectiveTheme
        let isAutoOccasionActive = (activeTheme != store.selectedTheme)

        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secAppearance(lang))

            VStack(spacing: 14) {
                Button {
                    QuranHaptics.selection()
                    onPushSubpage(.themeAtelier)
                } label: {
                    VStack(alignment: .leading, spacing: 12) {
                        themeLiveShowcaseCard(activeTheme, isDark: isDark, lang: lang)

                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(activeTheme.title(for: lang))
                                        .font(.system(size: 14.5, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)

                                    if isAutoOccasionActive {
                                        Text(L.today(lang))
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(t.accent)
                                            .padding(.horizontal, 6.5)
                                            .frame(height: 17)
                                            .background(t.accent.opacity(0.13), in: Capsule())
                                    }
                                }

                                Text(activeTheme.subtitle(for: lang, isDark: isDark))
                                    .font(.system(size: 12))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 8)

                            HStack(spacing: 5) {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Themes",
                                        id: "Tema",
                                        nl: "Thema's",
                                        fr: "Thèmes",
                                        de: "Designs",
                                        zh: "主题",
                                        ja: "テーマ"
                                    )
                                )
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.accent)

                                QuranRoundedIcon(glyph: .chevronRight, size: 10.5)
                                    .foregroundStyle(t.accent)
                            }
                            .padding(.horizontal, 11)
                            .frame(height: 29)
                            .background(t.accent.opacity(0.12), in: Capsule(style: .continuous))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)

                QuranSegmentedPillTrack {
                    ForEach(AppearanceMode.allCases) { mode in
                        let selected = store.appearanceMode == mode
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) { store.appearanceMode = mode }
                        } label: {
                            HStack(spacing: 5.5) {
                                Image(systemName: mode == .light ? "sun.max" : (mode == .dark ? "moon" : "circle.lefthalf.filled"))
                                    .font(.system(size: 11.5, weight: .medium))
                                Text(mode.title(for: lang))
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                            }
                            .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 33)
                            .modifier(ActiveGlassPillModifier(isActive: selected, id: "subpageAppearanceSeg", namespace: localModeNamespace))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.m(
                        lang,
                        en: "Holiday Theme",
                        id: "Tema Hari Besar",
                        nl: "Feestdagenthema",
                        fr: "Thème jours fériés",
                        de: "Feiertagsdesign",
                        zh: "节日主题",
                        ja: "祝祭日テーマ"
                    ),
                    subtitle: L.m(
                        lang,
                        en: "Automatic Friday & Islamic holiday atmosphere",
                        id: "Tema otomatis saat hari Jum'at & hari besar Islam",
                        nl: "Automatisch thema op vrijdag en feestdagen",
                        fr: "Thème automatique le vendredi et jours de fête",
                        de: "Automatisches Design am Freitag und Feiertagen",
                        zh: "周五及伊斯兰节日自动切换专属主题",
                        ja: "金曜日や祝祭日に専用テーマを自動適用"
                    ),
                    isOn: Binding(
                        get: { store.autoSpecialDayThemeEnabled },
                        set: { newVal in
                            withAnimation(QuranLiquidSpring.morph) {
                                store.autoSpecialDayThemeEnabled = newVal
                                if newVal {
                                    store.manualThemeOverrideDateKey = ""
                                }
                            }
                        }
                    )
                )
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func themeLiveShowcaseCard(_ appTheme: QuranAppTheme, isDark: Bool, lang: AppLanguage) -> some View {
        let th = appTheme.previewTokens(isDark: isDark)
        let previewVerse: AttributedString = {
            var prefix = AttributedString("بِسْمِ ٱللَّهِ ")
            prefix.foregroundColor = th.primaryInk
            var highlight = AttributedString("ٱلرَّحْمَٰنِ")
            highlight.foregroundColor = th.accent
            var suffix = AttributedString(" ٱلرَّحِيمِ")
            suffix.foregroundColor = th.primaryInk.opacity(0.55)
            return prefix + highlight + suffix
        }()

        return ZStack {
            QuranThemeHorizonPreview(edition: appTheme, isDark: isDark, compact: false)

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    Text("Al-Fātiḥah · 1:1")
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .foregroundStyle(th.accent)
                        .padding(.horizontal, 8)
                        .frame(height: 19)
                        .background(th.accent.opacity(isDark ? 0.22 : 0.14), in: Capsule())

                    Spacer(minLength: 6)

                    HStack(spacing: 4.5) {
                        Circle()
                            .fill(th.canvas)
                            .frame(width: 10, height: 10)
                            .overlay(Circle().strokeBorder(th.strongHairline, lineWidth: 0.7))
                        Circle()
                            .fill(th.accent)
                            .frame(width: 10, height: 10)
                        Circle()
                            .fill(th.softGold)
                            .frame(width: 10, height: 10)
                    }
                    .padding(.horizontal, 6.5)
                    .frame(height: 19)
                    .background(th.insetSurface.opacity(0.88), in: Capsule())
                }

                Text(previewVerse)
                    .font(store.arabicFontChoice.swiftUIFont(size: 19))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .environment(\.layoutDirection, .rightToLeft)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(
                    L.m(
                        lang,
                        en: "In the name of Allah, the Entirely Merciful, the Especially Merciful.",
                        id: "Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.",
                        nl: "In de naam van Allah, de Erbarmer, de Meest Barmhartige.",
                        fr: "Au nom d’Allah, le Tout Miséricordieux, le Très Miséricordieux.",
                        de: "Im Namen Allahs, des Allerbarmers, des Barmherzigen.",
                        zh: "奉至仁至慈的真主之名",
                        ja: "慈悲あまねく慈愛深きアッラーの御名において。"
                    )
                )
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(th.secondaryInk)
                .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                th.elevatedSurface.opacity(isDark ? 0.90 : 0.92),
                in: RoundedRectangle(cornerRadius: 12.5, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12.5, style: .continuous)
                    .strokeBorder(th.hairline, lineWidth: 0.75)
            )
            .shadow(color: Color.black.opacity(isDark ? 0.30 : 0.08), radius: 10, x: 0, y: 4)
            .padding(11)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 118)
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(th.strongHairline, lineWidth: 0.85)
        )
    }

    private var languageCard: some View {
        let lang = store.language
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secLanguage(lang))

            QuranSettingsOptionPickerRow(
                language: lang,
                icon: "globe",
                title: L.secLanguage(lang),
                subtitle: L.languageSubtitle(lang),
                valueText: store.language.displayName,
                selection: Binding(
                    get: { store.language },
                    set: { next in
                        withAnimation(QuranLiquidSpring.morph) {
                            store.language = next
                        }
                    }
                ),
                sections: [
                    QuranSettingsOptionSection(
                        id: "languages",
                        items: AppLanguage.allCases.map { option in
                            QuranSettingsOptionItem(
                                value: option,
                                title: option.displayName,
                                subtitle: option.officialEditionName,
                                trailingText: option.shortLabel
                            )
                        }
                    )
                ]
            )
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: - 2. Reading & Typography (Consistent 3-Way Toggle State + Complete Sliders!)

    private func typographyCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let translationOnly = store.isTranslationOnlyActive
        let sampleArabic = "ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ \u{FD3F}٢\u{FD3E}"
        let sampleTranslit = "Al-ḥamdu lillāhi rabbil-‘ālamīn"
        let sampleTrans = repository.ayah(surah: 1, ayah: 2)?.translation(for: lang)
            ?? L.m(
                lang,
                en: "All praise is due to Allah, Lord of the worlds.",
                id: "Segala puji bagi Allah, Tuhan seluruh alam.",
                nl: "Alle lof zij Allah, de Heer der Werelden.",
                fr: "Louange à Allah, Seigneur de l'univers.",
                de: "Alles Lob gehört Allah, dem Herrn der Welten.",
                zh: "一切赞颂，全归真主，全世界的主。",
                ja: "万有の主、アッラーにこそ凡ての称讃はあれ、"
            )
        let arabFont = store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize)
        let translitSize = max(12.0, store.translationFontSize - 1.0)

        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secTypography(lang))

            VStack(alignment: .leading, spacing: 14) {
                // Live Sample Card
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("QS. Al-Fatihah · 1:2")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                        Spacer()
                        Text(store.readerDisplayMode.title(for: lang))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.horizontal, 8)
                            .frame(height: 19)
                            .background(t.elevatedSurface, in: Capsule())
                    }

                    if !translationOnly {
                        Text(
                            QuranTajwidEngine.attributedSingleWord(
                                surahNumber: 1,
                                ayahNumber: 2,
                                wordText: sampleArabic,
                                font: arabFont,
                                baseColor: t.primaryInk,
                                isDark: isDark,
                                showTajwid: store.showTajwid
                            )
                        )
                        .lineSpacing(store.arabicFontChoice.lineSpacingAdjustment(for: store.arabicLineSpacing))
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .environment(\.layoutDirection, .rightToLeft)
                        .environment(\.openURL, OpenURLAction { _ in .handled })
                    }

                    if store.showTransliteration || store.showTranslation || translationOnly {
                        VStack(alignment: .leading, spacing: 5) {
                            if store.showTransliteration {
                                Text(sampleTranslit)
                                    .font(.system(size: translitSize))
                                    .italic()
                                    .foregroundStyle(t.accent)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            if store.showTranslation || translationOnly {
                                Text(sampleTrans)
                                    .font(.system(size: translationOnly ? max(15.5, store.translationFontSize + 1.0) : store.translationFontSize))
                                    .foregroundStyle(t.primaryInk.opacity(0.92))
                                    .lineSpacing(translationOnly ? 5.0 : 3.4)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                }
                .padding(14)
                .background(t.insetSurface.opacity(0.65), in: RoundedRectangle(cornerRadius: 15, style: .continuous))

                Divider().overlay(t.hairline)

                sliderRow(
                    title: L.arabicSize(lang),
                    valueText: "\(Int(store.arabicFontSize))",
                    value: $store.arabicFontSize,
                    range: 18...44,
                    step: 1,
                    tokens: t
                )

                sliderRow(
                    title: L.arabicSpacing(lang),
                    valueText: "\(Int(store.arabicLineSpacing))",
                    value: $store.arabicLineSpacing,
                    range: 4...22,
                    step: 1,
                    tokens: t
                )

                sliderRow(
                    title: L.translationSize(lang),
                    valueText: String(format: "%.1f", store.translationFontSize),
                    value: $store.translationFontSize,
                    range: 11...19.5,
                    step: 0.5,
                    tokens: t
                )

                sliderRow(
                    title: L.m(
                        lang,
                        en: "Tafsir Text Size",
                        id: "Ukuran Teks Tafsir",
                        nl: "Tekstgrootte Tafsir",
                        fr: "Taille du texte Tafsir",
                        de: "Textgröße Tafsir",
                        zh: "经注字号",
                        ja: "タフスィール文字サイズ"
                    ),
                    valueText: String(format: "%.1f", store.tafsirFontSize),
                    value: $store.tafsirFontSize,
                    range: 13...21,
                    step: 0.5,
                    tokens: t
                )

                Divider().overlay(t.hairline)

                QuranSettingsOptionPickerRow(
                    language: lang,
                    icon: "character.textbox",
                    title: L.arabicFont(lang),
                    valueText: store.arabicFontChoice.title(for: lang),
                    selection: $store.arabicFontChoice,
                    sections: [
                        QuranSettingsOptionSection(
                            id: "arabic-fonts",
                            items: ArabicFontChoice.allCases.map { choice in
                                QuranSettingsOptionItem(
                                    value: choice,
                                    title: choice.title(for: lang),
                                    subtitle: choice.subtitle(for: lang),
                                    trailingText: "بسم الله"
                                )
                            }
                        )
                    ]
                )

                Divider().overlay(t.hairline)

                VStack(alignment: .leading, spacing: 8) {
                    Text(L.readingMode(lang))
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)

                    QuranSegmentedPillTrack {
                        ForEach(ReaderDisplayMode.allCases) { m in
                            let selected = (store.readerDisplayMode == m)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.readerDisplayMode = m
                                    if m == .translationOnly {
                                        store.showTranslation = true
                                    } else {
                                        store.showArabic = true
                                    }
                                }
                            } label: {
                                Text(m.title(for: lang))
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                    .lineLimit(1)
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 34)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "settingsReadingModeSeg", namespace: localReadingModeNS))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.showArabic(lang),
                    subtitle: L.showArabicSub(lang),
                    isOn: Binding(
                        get: { !store.isTranslationOnlyActive },
                        set: { newVal in
                            withAnimation(QuranLiquidSpring.morph) {
                                store.showArabic = newVal
                                if !newVal {
                                    store.showTranslation = true
                                    store.readerDisplayMode = .translationOnly
                                } else if store.readerDisplayMode == .translationOnly {
                                    store.readerDisplayMode = .ayahList
                                }
                            }
                        }
                    )
                )

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.showTranslation(lang),
                    subtitle: L.showTranslationSub(lang),
                    isOn: Binding(
                        get: { store.showTranslation || store.isTranslationOnlyActive },
                        set: { newVal in
                            withAnimation(QuranLiquidSpring.morph) {
                                if !newVal {
                                    store.showArabic = true
                                    if store.readerDisplayMode == .translationOnly {
                                        store.readerDisplayMode = .ayahList
                                    }
                                    store.showTranslation = false
                                } else {
                                    store.showTranslation = true
                                }
                            }
                        }
                    )
                )

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.showTranslit(lang),
                    subtitle: L.showTranslitSub(lang),
                    isOn: $store.showTransliteration
                )

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.showWordByWord(lang),
                    subtitle: L.showWordByWordSub(lang),
                    isOn: $store.showWordByWord
                )
                .disabled(store.isTranslationOnlyActive)
                .opacity(store.isTranslationOnlyActive ? 0.45 : 1.0)

                Divider().overlay(t.hairline)

                QuranSettingsOptionPickerRow(
                    language: lang,
                    icon: "text.book.closed",
                    title: L.m(lang, en: "Tafsir", id: "Tafsir", nl: "Tafsir", fr: "Tafsir", de: "Tafsir", zh: "经注", ja: "タフスィール"),
                    valueText: store.selectedTafsirEdition.shortTitle(for: lang),
                    selection: $store.selectedTafsirEdition,
                    sections: [
                        QuranSettingsOptionSection(
                            id: "tafsir-editions",
                            items: TafsirEdition.allCases.map { ed in
                                QuranSettingsOptionItem(
                                    value: ed,
                                    title: ed.fullTitle(for: lang),
                                    subtitle: ed.shortTitle(for: lang),
                                    trailingText: ed == .autoLanguage ? nil : ed.languageBadge
                                )
                            }
                        )
                    ]
                )

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.showTajwid(lang),
                    subtitle: L.showTajwidSub(lang),
                    isOn: $store.showTajwid
                )

                Divider().overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    onPushSubpage(.tajwidGuide)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L.tajwidGuideTitle(lang))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(L.tajwidGuideSub(lang))
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 12.5)
                            .foregroundStyle(t.secondaryInk)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func sliderRow(
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        tokens t: QuranThemeTokens
    ) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                Spacer()
                Text(valueText)
                    .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.accent)
            }
            Slider(value: value, in: range, step: step)
                .tint(t.accent)
        }
    }

    // MARK: - 3. Audio Streaming & Explicit Per-Reciter Offline Downloads

    private func audioAndDownloadsCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let speeds: [Float] = [0.75, 1.0, 1.25, 1.5]

        return VStack(alignment: .leading, spacing: 18) {
            // Playback Preferences
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(L.secAudio(lang))

                VStack(spacing: 14) {
                    QuranSettingsOptionPickerRow(
                        language: lang,
                        icon: "person.wave.2.fill",
                        title: L.m(lang, en: "Reciter", id: "Qari", nl: "Reciteur", fr: "Récitateur", de: "Rezitator", zh: "诵经家", ja: "読誦者"),
                        subtitle: nil,
                        valueText: store.selectedReciter.shortName,
                        selection: $store.selectedReciter,
                        sections: [
                            QuranSettingsOptionSection(
                                id: "reciters",
                                items: QuranReciter.allCases.map { q in
                                    let done = audio.downloadedSurahCount(for: q)
                                    let previewIcon: String? = store.hifzBlurMode.isActive ? nil : "speaker.wave.2"
                                    return QuranSettingsOptionItem(
                                        value: q,
                                        title: q.name,
                                        subtitle: q.styleNote(for: lang),
                                        trailingSystemIcon: done >= 114 ? "checkmark.circle.fill" : previewIcon
                                    )
                                }
                            )
                        ],
                        requiresExplicitConfirm: true,
                        auditioningValue: store.hifzBlurMode.isActive ? nil : audio.previewingReciter,
                        onPreview: store.hifzBlurMode.isActive ? nil : { qari in
                            audio.toggleReciterSamplePreview(qari)
                        },
                        onCancelPreview: { _ in
                            audio.stopReciterSamplePreview()
                        },
                        onCommit: { _ in
                            audio.stopReciterSamplePreview()
                        }
                    )

                    Divider().overlay(t.hairline)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(
                            L.m(
                                lang,
                                en: "Audio Text",
                                id: "Teks Audio",
                                nl: "Audiotekst",
                                fr: "Texte audio",
                                de: "Audiotext",
                                zh: "音频文本",
                                ja: "音声テキスト"
                            )
                        )
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)

                        QuranSegmentedPillTrack {
                            ForEach(AudioLyricBarMode.allCases) { lMode in
                                let effectiveMode: AudioLyricBarMode = store.hifzBlurMode.isActive ? .off : store.audioLyricBarMode
                                let active = (effectiveMode == lMode)
                                Button {
                                    guard !store.hifzBlurMode.isActive else { return }
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.audioLyricBarMode = lMode
                                        if lMode != .off {
                                            store.audioWordSyncEnabled = true
                                        }
                                    }
                                } label: {
                                    Text(lMode.shortTitle(for: lang))
                                        .font(.system(size: 12.5, weight: active ? .semibold : .medium))
                                        .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 33)
                                        .modifier(ActiveGlassPillModifier(isActive: active, id: "settingsAudioTextSeg", namespace: localAudioTextNS))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .disabled(store.hifzBlurMode.isActive)
                    .opacity(store.hifzBlurMode.isActive ? 0.42 : 1.0)

                    Divider().overlay(t.hairline)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(
                            L.m(
                                lang,
                                en: "Speed",
                                id: "Kecepatan",
                                nl: "Snelheid",
                                fr: "Vitesse",
                                de: "Tempo",
                                zh: "语速",
                                ja: "速度"
                            )
                        )
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)

                        QuranSegmentedPillTrack {
                            ForEach(speeds, id: \.self) { rate in
                                let active = abs(audio.playbackRate - rate) < 0.01
                                let label = rate == 1.0 ? "1×" : String(format: "%.2g×", rate)
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        audio.setPlaybackRate(rate)
                                    }
                                } label: {
                                    Text(label)
                                        .font(.system(size: 12.5, weight: active ? .semibold : .medium).monospacedDigit())
                                        .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 33)
                                        .modifier(ActiveGlassPillModifier(isActive: active, id: "settingsAudioSpeedSeg", namespace: localSpeedNamespace))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Divider().overlay(t.hairline)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(
                            L.m(
                                lang,
                                en: "Repeat",
                                id: "Ulang",
                                nl: "Herhaal",
                                fr: "Répéter",
                                de: "Wiederholen",
                                zh: "循环",
                                ja: "リピート"
                            )
                        )
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)

                        QuranSegmentedPillTrack {
                            ForEach(AudioRepeatMode.allCases) { rm in
                                let active = (audio.repeatMode == rm)
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        audio.setRepeatMode(rm)
                                    }
                                } label: {
                                    Text(rm.title(for: lang))
                                        .font(.system(size: 12.5, weight: active ? .semibold : .medium))
                                        .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 33)
                                        .modifier(ActiveGlassPillModifier(isActive: active, id: "settingsRepeatModeSeg", namespace: localRepeatModeNS))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Divider().overlay(t.hairline)

                    QuranToggleRow(
                        title: L.autoAdvance(lang),
                        subtitle: L.autoAdvanceSub(lang),
                        isOn: $store.autoAdvanceSurah
                    )

                    Divider().overlay(t.hairline)

                    QuranToggleRow(
                        title: L.m(
                            lang,
                            en: "Word Sync",
                            id: "Sinkron Kata",
                            nl: "Woordsynchronisatie",
                            fr: "Synchro des mots",
                            de: "Wortsynchronisierung",
                            zh: "逐词高亮",
                            ja: "単語ハイライト"
                        ),
                        subtitle: L.m(
                            lang,
                            en: "Highlight words in sync with the Qari's voice",
                            id: "Sorot huruf mengikuti tempo suara Qari",
                            nl: "Verlicht woorden synchroon met de Qari",
                            fr: "Surligner les mots au rythme du Qari",
                            de: "Wörter im Takt des Qari hervorheben",
                            zh: "按照诵经家节奏同步高亮词汇",
                            ja: "読誦者の声に合わせてハイライト"
                        ),
                        isOn: $store.audioWordSyncEnabled
                    )
                    .disabled(store.hifzBlurMode.isActive)
                    .opacity(store.hifzBlurMode.isActive ? 0.42 : 1.0)
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 18)
            }

            // Explicit Per-Reciter Full Offline Download Manager (All 114 Surahs)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    sectionTitle(
                        L.m(
                            lang,
                            en: "Offline Audio",
                            id: "Audio Offline",
                            nl: "Offline audio",
                            fr: "Audio hors ligne",
                            de: "Offline-Audio",
                            zh: "离线音频",
                            ja: "オフライン音声"
                        )
                    )
                    Spacer()
                    if audio.cacheSizeBytes > 0 {
                        Text(audio.formattedCacheSize)
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .padding(.trailing, 4)
                    }
                }

                VStack(spacing: 0) {
                    ForEach(Array(QuranReciter.allCases.enumerated()), id: \.element.id) { idx, qari in
                        reciterOfflineDownloadRow(qari: qari, tokens: t, lang: lang)

                        if idx < QuranReciter.allCases.count - 1 {
                            Divider().overlay(t.hairline).padding(.horizontal, 16)
                        }
                    }
                }
                .quranEditorialSurface(cornerRadius: 20)

                Text(
                    L.m(
                        lang,
                        en: "Recitation streams online by default to save iPhone storage. Download all 114 Surahs for a reciter above, or touch and hold the audio pillbar while listening to download an individual Surah.",
                        id: "Audio murattal diputar secara online (streaming) secara bawaan agar hemat penyimpanan. Unduh penuh 114 Surah per Qari di atas, atau tahan (hold) pillbar audio saat memutar ayat untuk mengunduh Surah tertentu saja.",
                        nl: "Recitatie streamt standaard online om opslagruimte te besparen. Download alle 114 Soera's hierboven, of houd de audiobalk ingedrukt tijdens het luisteren om één Soera te downloaden.",
                        fr: "La récitation est diffusée en ligne par défaut pour économiser l'espace. Téléchargez les 114 Sourates ci-dessus ou maintenez la barre audio appuyée pour télécharger une seule Sourate.",
                        de: "Die Rezitation wird standardmäßig online gestreamt, um Speicherplatz zu sparen. Lade oben alle 114 Suren herunter oder halte die Audioleiste gedrückt, um eine einzelne Sure zu speichern.",
                        zh: "诵读音频默认在线流式播放以节省存储空间。您可在上方下载某位诵经家的全部114章，或在播放时长按音频条单独下载当前章节。",
                        ja: "容量節約のため、標準ではオンライン再生されます。上で全114章を一括保存するか、再生中にオーディオバーを長押しして個別の章を保存できます。"
                    )
                )
                .font(.system(size: 12))
                .foregroundStyle(t.secondaryInk)
                .lineSpacing(3.2)
                .padding(.horizontal, 4)
                .padding(.top, 2)

                if audio.cacheSizeBytes > 0 {
                    Button {
                        QuranHaptics.light()
                        showClearAllAudioConfirm = true
                    } label: {
                        HStack(spacing: 6) {
                            QuranRoundedIcon(glyph: .trashBin, size: 13)
                            Text(
                                L.m(
                                    lang,
                                    en: "Remove All Offline Downloads (\(audio.formattedCacheSize))",
                                    id: "Hapus Semua Unduhan Offline (\(audio.formattedCacheSize))",
                                    nl: "Verwijder alle offline downloads (\(audio.formattedCacheSize))",
                                    fr: "Supprimer les téléchargements (\(audio.formattedCacheSize))",
                                    de: "Alle Offline-Downloads löschen (\(audio.formattedCacheSize))",
                                    zh: "删除全部离线下载 (\(audio.formattedCacheSize))",
                                    ja: "オフライン保存をすべて削除 (\(audio.formattedCacheSize))"
                                )
                            )
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(Color(red: 0.86, green: 0.27, blue: 0.25))
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .quranEditorialSurface(cornerRadius: 14)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
            }
        }
    }

    private func reciterOfflineDownloadRow(
        qari: QuranReciter,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let dlState = audio.reciterDownloads[qari]
        let isDownloading = (dlState?.isDownloading == true)
        let doneSurahs = audio.downloadedSurahCount(for: qari)
        let recBytes = audio.bytesByReciter[qari] ?? 0
        let isCompleteAll = (doneSurahs >= 114)
        let statusLine: String = {
            if let dlState, dlState.isDownloading {
                let pct = Int((dlState.fraction * 100.0).rounded())
                return L.m(
                    lang,
                    en: "Downloading Surah \(dlState.currentSurahNumber)/114 · \(pct)%",
                    id: "Mengunduh Surah \(dlState.currentSurahNumber)/114 · \(pct)%",
                    nl: "Soera \(dlState.currentSurahNumber)/114 downloaden · \(pct)%",
                    fr: "Téléchargement Sourate \(dlState.currentSurahNumber)/114 · \(pct)%",
                    de: "Lade Sure \(dlState.currentSurahNumber)/114 · \(pct)%",
                    zh: "正在下载第 \(dlState.currentSurahNumber)/114 章 · \(pct)%",
                    ja: "第\(dlState.currentSurahNumber)/114章をダウンロード中 · \(pct)%"
                )
            }
            if isCompleteAll {
                return L.m(
                    lang,
                    en: "All 114 Surahs offline · \(audio.formattedSize(for: qari))",
                    id: "114 Surah tersimpan offline · \(audio.formattedSize(for: qari))",
                    nl: "Alle 114 Soera's offline · \(audio.formattedSize(for: qari))",
                    fr: "114 Sourates hors ligne · \(audio.formattedSize(for: qari))",
                    de: "Alle 114 Suren offline · \(audio.formattedSize(for: qari))",
                    zh: "全 114 章已离线保存 · \(audio.formattedSize(for: qari))",
                    ja: "全114章オフライン保存済み · \(audio.formattedSize(for: qari))"
                )
            }
            if doneSurahs > 0 || recBytes > 0 {
                return L.m(
                    lang,
                    en: "\(doneSurahs) / 114 Surahs offline · \(audio.formattedSize(for: qari))",
                    id: "\(doneSurahs) / 114 Surah offline · \(audio.formattedSize(for: qari))",
                    nl: "\(doneSurahs) / 114 Soera's offline · \(audio.formattedSize(for: qari))",
                    fr: "\(doneSurahs) / 114 Sourates hors ligne · \(audio.formattedSize(for: qari))",
                    de: "\(doneSurahs) / 114 Suren offline · \(audio.formattedSize(for: qari))",
                    zh: "已离线 \(doneSurahs) / 114 章 · \(audio.formattedSize(for: qari))",
                    ja: "\(doneSurahs) / 114章 オフライン · \(audio.formattedSize(for: qari))"
                )
            }
            let streamPrefix = L.m(
                lang,
                en: "Online streaming",
                id: "Streaming online",
                nl: "Online streaming",
                fr: "Streaming en ligne",
                de: "Online-Streaming",
                zh: "在线播放",
                ja: "オンライン再生"
            )
            return "\(streamPrefix) · \(qari.styleNote(for: lang))"
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 11) {
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        store.selectedReciter = qari
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 2.5) {
                        HStack(spacing: 6) {
                            Text(qari.name)
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)

                            if store.selectedReciter == qari {
                                Image(systemName: "speaker.wave.2.circle.fill")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .accessibilityLabel(
                                        L.m(
                                            lang,
                                            en: "Selected reciter",
                                            id: "Qari terpilih",
                                            nl: "Geselecteerde reciteur",
                                            fr: "Récitateur sélectionné",
                                            de: "Ausgewählter Rezitator",
                                            zh: "当前诵经家",
                                            ja: "選択中の読誦者"
                                        )
                                    )
                            }
                        }

                        Text(statusLine)
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(isDownloading || isCompleteAll ? t.accent : t.secondaryInk)
                            .lineLimit(1)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer(minLength: 8)

                if isDownloading {
                    Button {
                        QuranHaptics.light()
                        audio.cancelReciterDownload(qari)
                    } label: {
                        HStack(spacing: 4.5) {
                            Image(systemName: "stop.fill")
                                .font(.system(size: 9.5, weight: .bold))
                            Text(L.cancelLabelShort(lang))
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .quranGlassCapsule(interactive: true)
                    }
                    .buttonStyle(.plain)
                } else {
                    HStack(spacing: 7) {
                        if !isCompleteAll {
                            Button {
                                QuranHaptics.selection()
                                audio.downloadAllSurahs(for: qari)
                            } label: {
                                HStack(spacing: 4.5) {
                                    Image(systemName: "arrow.down.circle")
                                        .font(.system(size: 12.5, weight: .semibold))
                                    Text(
                                        doneSurahs > 0
                                            ? L.m(lang, en: "Resume", id: "Lanjut", nl: "Hervat", fr: "Reprendre", de: "Fortsetzen", zh: "继续", ja: "再開")
                                            : L.m(lang, en: "Download", id: "Unduh", nl: "Download", fr: "Télécharger", de: "Laden", zh: "下载", ja: "保存")
                                    )
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 12)
                                .frame(height: 32)
                                .quranGlassCapsule(prominentTint: t.accent.opacity(0.16), interactive: true)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(t.accent)
                        }

                        if doneSurahs > 0 || recBytes > 0 {
                            Button {
                                QuranHaptics.light()
                                Task {
                                    await audio.removeOfflineReciter(qari)
                                    store.showToast(
                                        L.m(
                                            lang,
                                            en: "Removed \(qari.shortName) offline audio",
                                            id: "Audio offline \(qari.shortName) dihapus",
                                            nl: "Offline audio van \(qari.shortName) verwijderd",
                                            fr: "Audio hors ligne de \(qari.shortName) supprimé",
                                            de: "Offline-Audio von \(qari.shortName) entfernt",
                                            zh: "已移除 \(qari.shortName) 的离线音频",
                                            ja: "\(qari.shortName)のオフライン音声を削除しました"
                                        )
                                    )
                                }
                            } label: {
                                QuranRoundedIcon(glyph: .trashBin, size: 12.5)
                                    .foregroundStyle(t.secondaryInk)
                                    .frame(width: 32, height: 32)
                                    .contentShape(Circle())
                                    .quranGlassOrb(interactive: true)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L.deleteLabel(lang))
                        }
                    }
                }
            }

            if let dlState, dlState.isDownloading {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(t.insetSurface)
                        Capsule()
                            .fill(t.accent)
                            .frame(width: max(8, geo.size.width * min(1.0, max(0.0, dlState.fraction))))
                            .animation(QuranLiquidSpring.morph, value: dlState.fraction)
                    }
                }
                .frame(height: 4.5)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13.5)
    }

    // MARK: - 4. Prayer, Alerts & Hijri

    private func prayerCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let resolved = PrayerCityPreset.resolve(presetID: store.prayerCityPresetID)
        let autoPrefix = L.m(lang, en: "Auto", id: "Otomatis", nl: "Auto", fr: "Auto", de: "Auto", zh: "自动", ja: "自動")
        let valueLabel = store.prayerCityPresetID == PrayerCityPreset.autoID
            ? "\(autoPrefix) (\(resolved.cityName))"
            : resolved.cityName
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secPrayer(lang))

            VStack(spacing: 14) {
                QuranSettingsOptionPickerRow(
                    language: lang,
                    icon: "mappin.and.ellipse",
                    title: L.prayerCityLabel(lang),
                    subtitle: L.prayerMethodNote(lang, resolved.method.name),
                    valueText: valueLabel,
                    selection: $store.prayerCityPresetID,
                    sections: [
                        QuranSettingsOptionSection(
                            id: "auto-zone",
                            header: L.m(lang, en: "Automatic", id: "Otomatis", nl: "Automatisch", fr: "Automatique", de: "Automatisch", zh: "自动", ja: "自動"),
                            items: [
                                QuranSettingsOptionItem(
                                    value: PrayerCityPreset.autoID,
                                    title: L.prayerZoneAuto(lang),
                                    subtitle: resolved.cityName
                                )
                            ]
                        ),
                        QuranSettingsOptionSection(
                            id: "preset-cities",
                            header: L.m(lang, en: "Cities", id: "Kota", nl: "Steden", fr: "Villes", de: "Städte", zh: "城市", ja: "都市"),
                            items: PrayerCityPreset.allPresets.map { preset in
                                QuranSettingsOptionItem(
                                    value: preset.id,
                                    title: preset.cityName,
                                    subtitle: preset.method.name
                                )
                            }
                        )
                    ]
                )

                Divider().overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    qiblaService.requestGPSForPrayerTimes { city in
                        store.prayerCityPresetID = PrayerCityPreset.gpsID
                        QuranHaptics.success()
                        gpsResolvedTask?.cancel()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            gpsResolvedCityPill = city
                        }
                        gpsResolvedTask = Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 2_600_000_000)
                            guard !Task.isCancelled else { return }
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                gpsResolvedCityPill = nil
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 11) {
                        Image(systemName: store.prayerCityPresetID == PrayerCityPreset.gpsID ? "location.fill" : "location")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                            .frame(width: 31, height: 31)
                            .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8.5, style: .continuous))

                        if let confirmedCity = gpsResolvedCityPill {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                Text(
                                    L.m(
                                        lang,
                                        en: "Location set to \(confirmedCity)",
                                        id: "Lokasi: \(confirmedCity)",
                                        nl: "Locatie: \(confirmedCity)",
                                        fr: "Position : \(confirmedCity)",
                                        de: "Standort: \(confirmedCity)",
                                        zh: "位置：\(confirmedCity)",
                                        ja: "現在地：\(confirmedCity)"
                                    )
                                )
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                            }
                            .padding(.horizontal, 12)
                            .frame(height: 32)
                            .quranGlassCapsule(prominentTint: t.accent.opacity(0.14), interactive: false)
                            .transition(AnyTransition(.blurReplace).combined(with: .scale(scale: 0.9, anchor: .leading)))
                        } else {
                            VStack(alignment: .leading, spacing: 1.5) {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Current GPS",
                                        id: "Lokasi GPS",
                                        nl: "Huidige GPS",
                                        fr: "Position GPS",
                                        de: "GPS-Standort",
                                        zh: "当前 GPS",
                                        ja: "現在地GPS"
                                    )
                                )
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                                Text(
                                    L.m(
                                        lang,
                                        en: "Use device coordinates",
                                        id: "Sesuai koordinat perangkat",
                                        nl: "Gebruik apparaatlocatie",
                                        fr: "Coordonnées de l'appareil",
                                        de: "Gerätekoordinaten nutzen",
                                        zh: "使用设备当前坐标",
                                        ja: "現在地の座標を使用"
                                    )
                                )
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                            }
                            .transition(.opacity)
                        }

                        Spacer()

                        if qiblaService.isLocatingGPS {
                            ProgressView().controlSize(.small).tint(t.accent)
                        } else if store.prayerCityPresetID == PrayerCityPreset.gpsID && gpsResolvedCityPill == nil {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 15))
                                .foregroundStyle(t.accent)
                        } else if gpsResolvedCityPill == nil {
                            QuranRoundedIcon(glyph: .chevronRight, size: 12)
                                .foregroundStyle(t.secondaryInk.opacity(0.7))
                        }
                    }
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func notificationsCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(
                L.m(
                    lang,
                    en: "Alerts & Reminders",
                    id: "Pengingat & Nada",
                    nl: "Meldingen & Tonen",
                    fr: "Alertes & Sons",
                    de: "Mitteilungen & Töne",
                    zh: "提醒与提示音",
                    ja: "通知とサウンド"
                )
            )

            VStack(spacing: 14) {
                QuranToggleRow(
                    title: L.prayerAlertToggle(lang),
                    subtitle: L.prayerAlertSub(lang),
                    isOn: $store.prayerNotificationsEnabled
                )

                if store.prayerNotificationsEnabled {
                    Divider().overlay(t.hairline)

                    QuranToggleRow(
                        title: L.m(
                            lang,
                            en: "Prayer Time Alerts",
                            id: "Waktu Sholat 5 Waktu",
                            nl: "Gebedstijd-meldingen",
                            fr: "Alertes des 5 prières",
                            de: "Gebetszeit-Benachrichtigungen",
                            zh: "五番礼拜提醒",
                            ja: "礼拝時刻の通知"
                        ),
                        isOn: $store.notifyPrayerTimes
                    )

                    QuranToggleRow(
                        title: L.m(
                            lang,
                            en: "Daily Qur'an & Adhkar",
                            id: "Tilawah & Dzikir Harian",
                            nl: "Dagelijkse Koran & Adhkar",
                            fr: "Coran & Adhkar quotidiens",
                            de: "Täglicher Koran & Adhkar",
                            zh: "每日诵读与赞词提醒",
                            ja: "毎日のクルアーンとズィクル"
                        ),
                        isOn: $store.notifyDailyReadingAndAdhkar
                    )

                    QuranToggleRow(
                        title: L.m(
                            lang,
                            en: "Sunnah Fasting & Jumu'ah",
                            id: "Puasa Sunnah & Hari Jum'at",
                            nl: "Sunnah-vasten & Jumu'ah",
                            fr: "Jeûne Sunnah & Jumu'ah",
                            de: "Sunnah-Fasten & Jumu'ah",
                            zh: "圣行斋与主麻日提醒",
                            ja: "スンナ断食と金曜日の通知"
                        ),
                        isOn: $store.notifyFastingAndJumuah
                    )

                    Divider().overlay(t.hairline)

                    Button {
                        QuranHaptics.selection()
                        notifier.stopPreview()
                        onPushSubpage(.prayerTone)
                    } label: {
                        HStack(spacing: 11) {
                            Image(systemName: "bell.and.waves.left.and.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .frame(width: 30, height: 30)
                                .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Prayer Tone",
                                        id: "Nada Sholat",
                                        nl: "Gebedstoon",
                                        fr: "Son prière",
                                        de: "Gebetston",
                                        zh: "礼拜音",
                                        ja: "礼拝通知音"
                                    )
                                )
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)

                                Text(store.prayerAlertSound.title(for: lang))
                                    .font(.system(size: 12))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 8)

                            HStack(spacing: 6) {
                                Text(store.prayerAlertSound.shortTitle(for: lang))
                                    .font(.system(size: 13.5, weight: .regular))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                                QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                    .foregroundStyle(t.secondaryInk.opacity(0.65))
                            }
                        }
                        .padding(.vertical, 4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Divider().overlay(t.hairline)

                    let sameAsPrayerTitle = L.m(
                        lang,
                        en: "Same as Prayer",
                        id: "Ikuti Sholat",
                        nl: "Zelfde als gebed",
                        fr: "Comme prière",
                        de: "Wie Gebetston",
                        zh: "跟随礼拜音",
                        ja: "礼拝音と同じ"
                    )
                    let reminderDisplayValue = store.reminderAlertSoundRaw.isEmpty
                        ? sameAsPrayerTitle
                        : store.resolvedReminderAlertSound.shortTitle(for: lang)

                    Button {
                        QuranHaptics.selection()
                        notifier.stopPreview()
                        onPushSubpage(.reminderTone)
                    } label: {
                        HStack(spacing: 11) {
                            Image(systemName: "bell.badge")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .frame(width: 31, height: 31)
                                .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8.5, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Reminder Tone",
                                        id: "Nada Pengingat",
                                        nl: "Herinneringstoon",
                                        fr: "Son rappels",
                                        de: "Erinnerungston",
                                        zh: "提醒音",
                                        ja: "リマインダー音"
                                    )
                                )
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)

                                Text(
                                    store.reminderAlertSoundRaw.isEmpty
                                        ? L.m(
                                            lang,
                                            en: "Follows your Prayer tone",
                                            id: "Mengikuti nada sholat",
                                            nl: "Volgt gebedstoon",
                                            fr: "Suit le son de prière",
                                            de: "Folgt dem Gebetston",
                                            zh: "跟随礼拜提示音",
                                            ja: "礼拝音に従います"
                                        )
                                        : store.resolvedReminderAlertSound.title(for: lang)
                                )
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                            }

                            Spacer(minLength: 8)

                            HStack(spacing: 6) {
                                Text(reminderDisplayValue)
                                    .font(.system(size: 13.5, weight: .regular))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                                QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                    .foregroundStyle(t.secondaryInk.opacity(0.65))
                            }
                        }
                        .padding(.vertical, 4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.m(
                        lang,
                        en: "Live Activity",
                        id: "Aktivitas Langsung",
                        nl: "Live-activiteit",
                        fr: "Activité en direct",
                        de: "Live-Aktivität",
                        zh: "实时活动",
                        ja: "ライブアクティビティ"
                    ),
                    subtitle: L.m(
                        lang,
                        en: "Prayer countdown on Dynamic Island & Lock Screen",
                        id: "Hitung mundur sholat di Dynamic Island & Layar Kunci",
                        nl: "Aftellen op Dynamic Island & Toegangsscherm",
                        fr: "Compte à rebours sur Dynamic Island & Écran verrouillé",
                        de: "Countdown auf Dynamic Island & Sperrbildschirm",
                        zh: "在灵动岛与锁屏显示下一礼拜倒计时",
                        ja: "Dynamic Islandとロック画面にカウントダウン表示"
                    ),
                    isOn: $store.prayerLiveActivityEnabled
                )
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
            .animation(QuranLiquidSpring.morph, value: store.prayerNotificationsEnabled)
        }
    }

    private func hijriSettingsCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(
                L.m(
                    lang,
                    en: "Hijri Calendar",
                    id: "Kalender Hijriah",
                    nl: "Hijri-kalender",
                    fr: "Calendrier Hégirien",
                    de: "Hijri-Kalender",
                    zh: "伊斯兰历",
                    ja: "ヒジュラ暦"
                )
            )

            VStack(spacing: 14) {
                Button {
                    QuranHaptics.selection()
                    onPushSubpage(.hijriCalendar)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(
                                L.m(
                                    lang,
                                    en: "Hijri & Hilal",
                                    id: "Hijriah & Hilal",
                                    nl: "Hijri & Hilal",
                                    fr: "Hégire & Hilal",
                                    de: "Hijri & Hilal",
                                    zh: "伊历与新月",
                                    ja: "ヒジュラ暦・新月"
                                )
                            )
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text("\(store.hijriMethod.shortTitle(for: lang)) · \(store.hijriDayOffset >= 0 ? "+\(store.hijriDayOffset)" : "\(store.hijriDayOffset)") \(L.daysUnit(lang))")
                                .font(.system(size: 12).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 12)
                            .foregroundStyle(t.secondaryInk.opacity(0.7))
                    }
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: - 5. Widgets & Reading Goals (Liquid Glass Steppers, Zero Misplaced Duplicates!)

    private static let dailyGoalWheelOptions: [QuranHorizontalWheelOption<Int>] = (1...40).map {
        QuranHorizontalWheelOption(value: $0, label: "\($0)")
    }

    private func khatamGoalCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secGoal(lang))

            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 9) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(L.dailyGoal(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)

                        Spacer()

                        Text(L.pagesPerDay(lang, store.dailyPageGoal))
                            .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .contentTransition(.numericText())
                    }

                    QuranHorizontalWheelPicker(
                        options: Self.dailyGoalWheelOptions,
                        selection: $store.dailyPageGoal,
                        density: .numeric,
                        height: 36
                    )
                }

                Divider().overlay(t.hairline)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.khatamProgress(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Text("\(store.readPagesAllTime.count) / 604 \(L.pagesFull(lang)) · \(store.streakDays) \(L.daysUnit(lang))")
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    QuranMicroPill(title: L.resetLabel(lang), isDisabled: store.readPagesAllTime.isEmpty) {
                        showResetConfirm = true
                    }
                }

                Divider().overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    store.showStackCustomizerSheet = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(
                                L.m(
                                    lang,
                                    en: "Read Widgets",
                                    id: "Widget Baca",
                                    nl: "Lees-widgets",
                                    fr: "Widgets Lecture",
                                    de: "Lese-Widgets",
                                    zh: "阅读页组件",
                                    ja: "読書ウィジェット"
                                )
                            )
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(
                                L.m(
                                    lang,
                                    en: "Choose & reorder cards on Read",
                                    id: "Pilih & urutkan kartu di halaman Baca",
                                    nl: "Kies & orden kaarten op Lezen",
                                    fr: "Choisir et trier les cartes sur Lecture",
                                    de: "Karten auf Lesen wählen & sortieren",
                                    zh: "自定义阅读页卡片与顺序",
                                    ja: "読書ページのカードを選択・並べ替え"
                                )
                            )
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 12)
                            .foregroundStyle(t.secondaryInk.opacity(0.7))
                    }
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    store.showWidgetGuideSheet = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(
                                L.m(
                                    lang,
                                    en: "iOS Widgets",
                                    id: "Widget iPhone",
                                    nl: "iOS-widgets",
                                    fr: "Widgets iOS",
                                    de: "iOS-Widgets",
                                    zh: "桌面小组件",
                                    ja: "iOSウィジェット"
                                )
                            )
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(
                                L.m(
                                    lang,
                                    en: "Prayer Times, Daily Verse & Khatam on Home Screen",
                                    id: "Jadwal Sholat, Ayat Harian & Khatam di Layar Utama",
                                    nl: "Gebedstijden, Dagelijks Vers & Khatam op Beginscherm",
                                    fr: "Prières, Verset du jour & Khatam sur l'écran d'accueil",
                                    de: "Gebetszeiten, Tagesvers & Khatam auf dem Home-Bildschirm",
                                    zh: "将礼拜时间、每日经文与通读进度添加至桌面",
                                    ja: "礼拝時間・今日の節・ハタムをホーム画面に追加"
                                )
                            )
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 12)
                            .foregroundStyle(t.secondaryInk.opacity(0.7))
                    }
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func appleWatchAndSystemControlsCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let watchSync = QuranWatchSyncService.shared
        let watchStatusText: String = {
            if watchSync.isReachable {
                return L.m(lang, en: "Connected · Live two-way sync active", id: "Terhubung · Sinkron dua arah aktif", ms: "Tersambung · Segerak dua hala aktif")
            } else if watchSync.isPaired {
                return L.m(lang, en: "Paired · Al-Qur'an, Tasbih & Adhan alerts", id: "Tersambung · Al-Qur'an, Tasbih & Notif Adzan", ms: "Dipadankan · Al-Qur'an, Tasbih & Notif Azan")
            } else {
                return L.m(lang, en: "Al-Qur'an · Tasbih · Adhan Alerts", id: "Al-Qur'an · Tasbih · Notif Adzan", ms: "Al-Qur'an · Tasbih · Notif Azan")
            }
        }()

        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(
                L.m(
                    lang,
                    en: "Control Center, Action Button & Watch",
                    id: "Control Center, Action Button & Watch",
                    ms: "Control Center, Action Button & Watch"
                )
            )

            VStack(alignment: .leading, spacing: 13) {
                Button {
                    QuranHaptics.selection()
                    onPushSubpage(.appleWatch)
                } label: {
                    HStack(spacing: 11) {
                        Image(systemName: "applewatch")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(t.accent)
                            .frame(width: 34, height: 34)
                            .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Apple Watch")
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(watchStatusText)
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(2)
                        }

                        Spacer(minLength: 6)

                        QuranRoundedIcon(glyph: .chevronRight, size: 12)
                            .foregroundStyle(t.secondaryInk.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)

                HStack(alignment: .top, spacing: 11) {
                    Image(systemName: "switch.2")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .frame(width: 34, height: 34)
                        .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(L.m(lang, en: "Control Center & Lock Screen", id: "Control Center & Layar Kunci", ms: "Control Center & Skrin Kunci"))
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Text(
                            L.m(
                                lang,
                                en: "Add Last Read, Play Murattal, live Tasbih +1, Log Active Prayer, Qibla Bearing, and Hifz Mode in iOS Control Center or Lock Screen corners.",
                                id: "Tambahkan Lanjut Baca, Putar Tilawah, Tasbih +1 langsung, Catat Sholat Aktif, Derajat Kiblat, dan Mode Hifz di Control Center atau sudut Layar Kunci.",
                                ms: "Tambah Sambung Baca, Main Tilawah, Tasbih +1 langsung, Rekod Solat Aktif, Arah Kiblat, dan Mod Hifz di Control Center atau bucu Skrin Kunci."
                            )
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Divider().overlay(t.hairline)

                HStack(alignment: .top, spacing: 11) {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .frame(width: 34, height: 34)
                        .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Action Button")
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Text(
                            L.m(
                                lang,
                                en: "In iPhone Settings › Action Button, choose Controls or Shortcut › Al-Qur'an for eyes-free Tasbih +1, Log Prayer, Continue Reading, or Qibla.",
                                id: "Di Pengaturan iPhone › Action Button, pilih Controls atau Pintasan › Al-Qur'an untuk Tasbih +1 tanpa buka layar, Catat Sholat, Lanjut Baca, atau Kiblat.",
                                ms: "Dalam Tetapan iPhone › Action Button, pilih Controls atau Pintasan › Al-Qur'an untuk Tasbih +1, Rekod Solat, Sambung Baca, atau Kiblat."
                            )
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: - 5A. Minimalist Native Apple Watch Settings & Live Interactive Watch Preview (Al-Qur'an · Tasbih · Adzan)

    private static let watchArabicSizeWheelOptions: [QuranHorizontalWheelOption<Int>] = (17...30).map {
        QuranHorizontalWheelOption(value: $0, label: "\($0)")
    }

    private static let watchTranslationHalfWheelOptions: [QuranHorizontalWheelOption<Int>] = (22...32).map { half in
        let text = (half % 2 == 0) ? "\(half / 2)" : "\(half / 2).5"
        return QuranHorizontalWheelOption(value: half, label: text)
    }

    private static let watchStudioDhikrCatalog: [(index: Int, latin: String, arabic: String)] = [
        (0, "Subhanallah", "سُبْحَانَ اللَّهِ"),
        (1, "Alhamdulillah", "الْحَمْدُ لِلَّهِ"),
        (2, "Allahu Akbar", "اللَّهُ أَكْبَرُ"),
        (3, "La ilaha illallah", "لَا إِلَٰهَ إِلَّا اللَّهُ"),
        (4, "Astaghfirullah", "أَسْتَغْفِرُ اللَّهَ"),
        (5, "Subhanallahi wa bihamdih", "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ"),
        (6, "La hawla wa la quwwata", "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ"),
        (7, "Allahumma salli 'ala Muhammad", "اللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ"),
        (8, "Hasbunallahu wa ni'mal wakil", "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ"),
        (9, "Subhanallahil 'Azim", "سُبْحَانَ اللَّهِ الْعَظِيمِ")
    ]

    private struct WatchPreviewThemeSpec {
        let isLight: Bool
        let top: Color
        let bottom: Color
        let glow: Color
        let accent: Color

        var primaryInk: Color { isLight ? Color(red: 0.11, green: 0.12, blue: 0.15) : .white }
        var secondaryInk: Color { isLight ? Color(red: 0.14, green: 0.16, blue: 0.20).opacity(0.62) : Color.white.opacity(0.68) }
        var hairline: Color { isLight ? Color.black.opacity(0.09) : Color.white.opacity(0.13) }
    }

    private func watchBackdropTitle(_ style: QuranWatchBackdropStyle, lang: AppLanguage) -> String {
        switch style {
        case .matchAppTheme:
            return L.m(lang, en: "App Theme", id: "Tema App", ms: "Tema Aplikasi")
        case .emeraldRawdah:
            return L.m(lang, en: "Emerald", id: "Zamrud", ms: "Zamrud")
        case .sapphireFajr:
            return L.m(lang, en: "Sapphire", id: "Safir", ms: "Nilam")
        case .tealOcean:
            return L.m(lang, en: "Turquoise", id: "Firuz", ms: "Firus")
        case .cobaltSky:
            return L.m(lang, en: "Sky Cobalt", id: "Biru Langit", ms: "Biru Langit")
        case .violetLayl:
            return L.m(lang, en: "Violet", id: "Lembayung", ms: "Lembayung")
        case .berryFuchsia:
            return "Fuchsia"
        case .roseSakina:
            return L.m(lang, en: "Rose", id: "Mawar", ms: "Mawar")
        case .crimsonDawn:
            return L.m(lang, en: "Crimson", id: "Delima", ms: "Delima")
        case .amberSahara:
            return L.m(lang, en: "Amber Gold", id: "Emas", ms: "Emas")
        case .oliveSage:
            return L.m(lang, en: "Olive Sage", id: "Zaitun", ms: "Zaitun")
        case .ivoryParchment:
            return L.m(lang, en: "Ivory Light", id: "Gading", ms: "Gading")
        case .blushMist:
            return L.m(lang, en: "Soft Blush", id: "Sakura", ms: "Sakura")
        case .lunarMidnight:
            return L.m(lang, en: "Lunar Night", id: "Malam", ms: "Malam")
        case .pureOLED:
            return "OLED"
        }
    }

    private func watchContentModeTitle(_ mode: QuranWatchContentMode, lang: AppLanguage) -> String {
        switch mode {
        case .arabicAndTranslation:
            return L.m(lang, en: "Arabic & Meaning", id: "Arab & Arti", ms: "Arab & Makna")
        case .arabicOnly:
            return L.m(lang, en: "Arabic", id: "Arab", ms: "Arab")
        case .translationOnly:
            return L.m(lang, en: "Meaning", id: "Arti", ms: "Makna")
        }
    }

    private func watchDirectorySummary(lang: AppLanguage) -> String {
        "\(watchBackdropTitle(store.watchConfig.backdropStyle, lang: lang)) · \(store.watchConfig.arabicFont.displayTitle)"
    }

    private func watchPreviewSwiftUIFont(choice: QuranWatchArabicFont, size: CGFloat) -> Font {
        switch choice {
        case .amiri: return ArabicFontChoice.amiriQuran.swiftUIFont(size: size)
        case .scheherazade: return ArabicFontChoice.scheherazade.swiftUIFont(size: size)
        case .damascus: return ArabicFontChoice.systemNaskh.swiftUIFont(size: size)
        }
    }

    private func watchPreviewThemeSpec(_ style: QuranWatchBackdropStyle) -> WatchPreviewThemeSpec {
        switch style {
        case .pureOLED:
            return .init(isLight: false, top: Color(red: 0.02, green: 0.02, blue: 0.03), bottom: .black, glow: Color.white.opacity(0.05), accent: .white)
        case .lunarMidnight:
            return .init(isLight: false, top: Color(red: 0.09, green: 0.14, blue: 0.27), bottom: Color(red: 0.02, green: 0.04, blue: 0.09), glow: Color(red: 0.44, green: 0.64, blue: 0.96).opacity(0.28), accent: Color(red: 0.64, green: 0.80, blue: 1.0))
        case .emeraldRawdah:
            return .init(isLight: false, top: Color(red: 0.08, green: 0.34, blue: 0.25), bottom: Color(red: 0.03, green: 0.13, blue: 0.10), glow: Color(red: 0.26, green: 0.78, blue: 0.56).opacity(0.30), accent: Color(red: 0.48, green: 0.92, blue: 0.72))
        case .sapphireFajr:
            return .init(isLight: false, top: Color(red: 0.10, green: 0.26, blue: 0.52), bottom: Color(red: 0.03, green: 0.09, blue: 0.22), glow: Color(red: 0.36, green: 0.64, blue: 0.98).opacity(0.32), accent: Color(red: 0.58, green: 0.80, blue: 1.0))
        case .tealOcean:
            return .init(isLight: false, top: Color(red: 0.07, green: 0.35, blue: 0.39), bottom: Color(red: 0.02, green: 0.13, blue: 0.16), glow: Color(red: 0.24, green: 0.82, blue: 0.84).opacity(0.28), accent: Color(red: 0.48, green: 0.92, blue: 0.92))
        case .cobaltSky:
            return .init(isLight: false, top: Color(red: 0.16, green: 0.34, blue: 0.68), bottom: Color(red: 0.05, green: 0.12, blue: 0.30), glow: Color(red: 0.46, green: 0.70, blue: 1.0).opacity(0.32), accent: Color(red: 0.66, green: 0.84, blue: 1.0))
        case .violetLayl:
            return .init(isLight: false, top: Color(red: 0.27, green: 0.17, blue: 0.49), bottom: Color(red: 0.09, green: 0.05, blue: 0.19), glow: Color(red: 0.64, green: 0.48, blue: 0.98).opacity(0.30), accent: Color(red: 0.78, green: 0.66, blue: 1.0))
        case .berryFuchsia:
            return .init(isLight: false, top: Color(red: 0.52, green: 0.11, blue: 0.37), bottom: Color(red: 0.18, green: 0.03, blue: 0.13), glow: Color(red: 0.96, green: 0.34, blue: 0.68).opacity(0.32), accent: Color(red: 1.0, green: 0.62, blue: 0.84))
        case .roseSakina:
            return .init(isLight: false, top: Color(red: 0.48, green: 0.21, blue: 0.30), bottom: Color(red: 0.17, green: 0.07, blue: 0.11), glow: Color(red: 0.94, green: 0.56, blue: 0.68).opacity(0.30), accent: Color(red: 0.98, green: 0.72, blue: 0.80))
        case .crimsonDawn:
            return .init(isLight: false, top: Color(red: 0.46, green: 0.14, blue: 0.18), bottom: Color(red: 0.16, green: 0.04, blue: 0.06), glow: Color(red: 0.94, green: 0.42, blue: 0.46).opacity(0.28), accent: Color(red: 0.98, green: 0.66, blue: 0.68))
        case .amberSahara:
            return .init(isLight: false, top: Color(red: 0.42, green: 0.27, blue: 0.11), bottom: Color(red: 0.15, green: 0.09, blue: 0.03), glow: Color(red: 0.96, green: 0.72, blue: 0.32).opacity(0.28), accent: Color(red: 0.98, green: 0.80, blue: 0.46))
        case .oliveSage:
            return .init(isLight: false, top: Color(red: 0.21, green: 0.32, blue: 0.22), bottom: Color(red: 0.07, green: 0.12, blue: 0.08), glow: Color(red: 0.56, green: 0.78, blue: 0.56).opacity(0.26), accent: Color(red: 0.72, green: 0.90, blue: 0.70))
        case .ivoryParchment:
            return .init(isLight: true, top: Color(red: 0.965, green: 0.948, blue: 0.906), bottom: Color(red: 0.918, green: 0.892, blue: 0.835), glow: Color.white.opacity(0.45), accent: Color(red: 0.16, green: 0.46, blue: 0.38))
        case .blushMist:
            return .init(isLight: true, top: Color(red: 0.972, green: 0.918, blue: 0.938), bottom: Color(red: 0.928, green: 0.852, blue: 0.888), glow: Color.white.opacity(0.48), accent: Color(red: 0.72, green: 0.22, blue: 0.44))
        case .matchAppTheme:
            switch store.effectiveTheme.rawValue {
            case "madinah", "jumuah": return watchPreviewThemeSpec(.emeraldRawdah)
            case "sage": return watchPreviewThemeSpec(.oliveSage)
            case "mist": return watchPreviewThemeSpec(.tealOcean)
            case "cobalt", "ramadan": return watchPreviewThemeSpec(.cobaltSky)
            case "violet": return watchPreviewThemeSpec(.violetLayl)
            case "fuchsia": return watchPreviewThemeSpec(.berryFuchsia)
            case "crimson", "eid": return watchPreviewThemeSpec(.crimsonDawn)
            case "dusk", "rose": return watchPreviewThemeSpec(.roseSakina)
            case "dune", "amber": return watchPreviewThemeSpec(.amberSahara)
            case "ivory", "linen": return watchPreviewThemeSpec(.ivoryParchment)
            case "ink": return watchPreviewThemeSpec(.pureOLED)
            default: return watchPreviewThemeSpec(.sapphireFajr)
            }
        }
    }

    private func toggleWatchPreviewPrayerAdhan(_ kind: PrayerKind) {
        let raw = kind.rawValue
        QuranHaptics.selection()
        withAnimation(QuranLiquidSpring.morph) {
            if !store.watchConfig.adhanNotificationsEnabled {
                store.watchConfig.adhanNotificationsEnabled = true
                store.watchConfig.adhanEnabledPrayers = [raw]
            } else if let idx = store.watchConfig.adhanEnabledPrayers.firstIndex(of: raw) {
                store.watchConfig.adhanEnabledPrayers.remove(at: idx)
                if store.watchConfig.adhanEnabledPrayers.isEmpty {
                    store.watchConfig.adhanNotificationsEnabled = false
                }
            } else {
                store.watchConfig.adhanEnabledPrayers.append(raw)
            }
        }
    }

    @ViewBuilder
    private func appleWatchStudioContent(lang: AppLanguage) -> some View {
        watchStudioHeroAndThemeCard(lang: lang)
        watchStudioQuranCard(lang: lang)
        watchStudioAdhanAndTasbihCard(lang: lang)
        watchStudioSyncFooterCard(lang: lang)
    }

    // Card 0: Interactive Live Apple Watch Simulator + Horizontal Color Theme Swatch Picker
    private func watchStudioHeroAndThemeCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let cfg = store.watchConfig

        return VStack(spacing: 16) {
            HStack {
                Spacer(minLength: 0)
                appleWatchInteractiveSimulator(lang: lang)
                Spacer(minLength: 0)
            }
            .padding(.top, 2)

            Divider().overlay(t.hairline)

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(L.m(lang, en: "Theme", id: "Tema", ms: "Tema"))
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                    Spacer()
                    Text(watchBackdropTitle(cfg.backdropStyle, lang: lang))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(QuranWatchBackdropStyle.allCases) { style in
                            let selected = (cfg.backdropStyle == style)
                            let spec = watchPreviewThemeSpec(style)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.watchConfig.backdropStyle = style
                                }
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: [spec.top, spec.bottom],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 30, height: 30)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(
                                                    spec.isLight ? Color.black.opacity(0.14) : Color.white.opacity(0.24),
                                                    lineWidth: 0.75
                                                )
                                        )

                                    if style == .matchAppTheme {
                                        Image(systemName: "iphone")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundStyle(spec.primaryInk.opacity(0.88))
                                    }

                                    if selected {
                                        Circle()
                                            .strokeBorder(t.accent, lineWidth: 2.0)
                                            .frame(width: 36, height: 36)
                                    }
                                }
                                .frame(width: 36, height: 36)
                                .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(watchBackdropTitle(style, lang: lang))
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)
    }

    // Card 1: Clean Minimalist Al-Qur'an Typography & Mode Settings
    private func watchStudioQuranCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let cfg = store.watchConfig

        return VStack(alignment: .leading, spacing: 7) {
            sectionTitle("Al-Qur'an")

            VStack(alignment: .leading, spacing: 13) {
                QuranSegmentedPillTrack {
                    ForEach(QuranWatchContentMode.allCases) { mode in
                        let selected = (cfg.contentMode == mode)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                watchSimTab = 0
                                if watchSimOpenedSurah == nil {
                                    watchSimOpenedSurah = store.lastRead?.surahNumber ?? 94
                                }
                                store.watchConfig.contentMode = mode
                            }
                        } label: {
                            Text(watchContentModeTitle(mode, lang: lang))
                                .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.84)
                                .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 33)
                                .modifier(ActiveGlassPillModifier(isActive: selected, id: "watchStudioModeSeg", namespace: localWatchModeNS))
                        }
                        .buttonStyle(.plain)
                    }
                }

                QuranSegmentedPillTrack {
                    ForEach(QuranWatchArabicFont.allCases) { fontChoice in
                        let selected = (cfg.arabicFont == fontChoice)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                watchSimTab = 0
                                if watchSimOpenedSurah == nil {
                                    watchSimOpenedSurah = store.lastRead?.surahNumber ?? 94
                                }
                                store.watchConfig.arabicFont = fontChoice
                            }
                        } label: {
                            Text(fontChoice.displayTitle)
                                .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                .lineLimit(1)
                                .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 33)
                                .modifier(ActiveGlassPillModifier(isActive: selected, id: "watchStudioFontSeg", namespace: localWatchFontNS))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().overlay(t.hairline)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(L.arabicSize(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text("\(Int(cfg.arabicFontSize.rounded())) pt")
                            .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .contentTransition(.numericText())
                    }

                    QuranHorizontalWheelPicker(
                        options: Self.watchArabicSizeWheelOptions,
                        selection: Binding(
                            get: { Int(store.watchConfig.arabicFontSize.rounded()) },
                            set: { next in
                                watchSimTab = 0
                                if watchSimOpenedSurah == nil {
                                    watchSimOpenedSurah = store.lastRead?.surahNumber ?? 94
                                }
                                store.watchConfig.arabicFontSize = Double(next)
                            }
                        ),
                        density: .numeric,
                        height: 35
                    )
                }

                Divider().overlay(t.hairline)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(L.translationSize(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text(
                            cfg.translationFontSize.truncatingRemainder(dividingBy: 1.0) == 0
                                ? "\(Int(cfg.translationFontSize)) pt"
                                : String(format: "%.1f pt", cfg.translationFontSize)
                        )
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                        .contentTransition(.numericText())
                    }

                    QuranHorizontalWheelPicker(
                        options: Self.watchTranslationHalfWheelOptions,
                        selection: Binding(
                            get: { max(22, min(32, Int((store.watchConfig.translationFontSize * 2.0).rounded()))) },
                            set: { half in
                                watchSimTab = 0
                                if watchSimOpenedSurah == nil {
                                    watchSimOpenedSurah = store.lastRead?.surahNumber ?? 94
                                }
                                store.watchConfig.translationFontSize = Double(half) * 0.5
                            }
                        ),
                        density: .numeric,
                        height: 35
                    )
                }

                Divider().overlay(t.hairline)

                minimalSingleLineWatchToggle(
                    title: L.m(lang, en: "Bismillah", id: "Basmalah", ms: "Basmalah"),
                    isOn: Binding(
                        get: { store.watchConfig.showBismillahHeader },
                        set: { next in
                            withAnimation(QuranLiquidSpring.morph) {
                                store.watchConfig.showBismillahHeader = next
                            }
                        }
                    )
                )

                Divider().overlay(t.hairline)

                minimalSingleLineWatchToggle(
                    title: L.showTranslit(lang),
                    isOn: Binding(
                        get: { store.watchConfig.showTransliteration },
                        set: { next in
                            withAnimation(QuranLiquidSpring.morph) {
                                store.watchConfig.showTransliteration = next
                            }
                        }
                    )
                )
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // Card 2: Clean Minimalist Adzan Notifications & Tasbih
    private func watchStudioAdhanAndTasbihCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let cfg = store.watchConfig
        let activeDhikrIdx = max(0, min(Self.watchStudioDhikrCatalog.count - 1, store.tasbihPhraseIndex))
        let obligatoryKinds: [PrayerKind] = [.fajr, .dhuhr, .asr, .maghrib, .isha]

        return VStack(alignment: .leading, spacing: 7) {
            sectionTitle(L.m(lang, en: "Adhan & Tasbih", id: "Notif Adzan & Tasbih", ms: "Notif Azan & Tasbih"))

            VStack(alignment: .leading, spacing: 13) {
                minimalSingleLineWatchToggle(
                    title: L.m(lang, en: "Adhan Notifications", id: "Notifikasi Adzan", ms: "Notifikasi Azan"),
                    isOn: Binding(
                        get: { store.watchConfig.adhanNotificationsEnabled },
                        set: { next in
                            withAnimation(QuranLiquidSpring.morph) {
                                watchSimTab = 2
                                store.watchConfig.adhanNotificationsEnabled = next
                                if next && store.watchConfig.adhanEnabledPrayers.isEmpty {
                                    store.watchConfig.adhanEnabledPrayers = QuranWatchCustomizationConfig.defaultAdhanPrayers
                                }
                            }
                        }
                    )
                )

                if cfg.adhanNotificationsEnabled {
                    HStack(spacing: 6) {
                        ForEach(obligatoryKinds) { kind in
                            let on = cfg.isPrayerAdhanEnabled(kind.rawValue)
                            Button {
                                watchSimTab = 2
                                toggleWatchPreviewPrayerAdhan(kind)
                            } label: {
                                Text(kind.title(for: lang))
                                    .font(.system(size: 11.5, weight: on ? .semibold : .medium))
                                    .foregroundStyle(on ? t.accent : t.secondaryInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 30)
                                    .background(
                                        on ? t.accent.opacity(0.13) : t.insetSurface.opacity(0.8),
                                        in: Capsule(style: .continuous)
                                    )
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(on ? t.accent.opacity(0.42) : t.hairline, lineWidth: 0.8)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().overlay(t.hairline)

                QuranSettingsOptionPickerRow(
                    language: lang,
                    icon: "circle.dotted",
                    title: "Tasbih",
                    valueText: Self.watchStudioDhikrCatalog[activeDhikrIdx].latin,
                    selection: Binding(
                        get: { activeDhikrIdx },
                        set: { nextIdx in
                            watchSimTab = 1
                            store.tasbihPhraseIndex = nextIdx
                        }
                    ),
                    sections: [
                        QuranSettingsOptionSection(
                            id: "watch-dhikr",
                            items: Self.watchStudioDhikrCatalog.map { item in
                                QuranSettingsOptionItem(
                                    value: item.index,
                                    title: item.latin,
                                    subtitle: nil,
                                    trailingText: item.arabic
                                )
                            }
                        )
                    ]
                )

                Divider().overlay(t.hairline)

                HStack {
                    Text(L.m(lang, en: "Cycle", id: "Putaran", ms: "Kitaran"))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(t.primaryInk)

                    Spacer(minLength: 12)

                    QuranSegmentedPillTrack {
                        ForEach([33, 99], id: \.self) { cyc in
                            let selected = (store.tasbihCycle == cyc)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    watchSimTab = 1
                                    store.tasbihCycle = cyc
                                }
                            } label: {
                                Text("\(cyc)")
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium).monospacedDigit())
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(width: 50, height: 30)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "watchStudioCycleSeg", namespace: localWatchCycleNS))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(width: 110)
                }

                Divider().overlay(t.hairline)

                minimalSingleLineWatchToggle(
                    title: L.m(lang, en: "Haptics", id: "Getar Haptik", ms: "Getaran Haptik"),
                    isOn: $store.watchConfig.crownHapticsEnabled
                )
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // Card 3: Compact Language & Instant Sync Footer
    private func watchStudioSyncFooterCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        return VStack(spacing: 12) {
            HStack(spacing: 10) {
                Button {
                    QuranHaptics.selection()
                    onPushSubpage(.appearance)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "globe")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                        Text(store.language.displayName)
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        QuranRoundedIcon(glyph: .chevronRight, size: 10.5)
                            .foregroundStyle(t.secondaryInk.opacity(0.65))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer(minLength: 8)

                if store.watchConfig != QuranWatchCustomizationConfig() {
                    QuranMicroPill(title: L.resetLabel(lang)) {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.watchConfig = QuranWatchCustomizationConfig()
                        }
                    }
                }

                QuranMicroPill(title: L.m(lang, en: "Sync", id: "Sinkron", ms: "Segerak")) {
                    QuranHaptics.selection()
                    QuranWatchSyncService.shared.activateIfNeeded()
                    store.syncWidgetSharedDefaults()
                    if let snap = QuranWidgetSharedBridge.readSnapshot() {
                        QuranWatchSyncService.shared.pushSnapshot(snap, force: true)
                    }
                    store.showToast(L.m(lang, en: "Synced to Apple Watch", id: "Tersinkron ke Apple Watch", ms: "Disegerakkan ke Apple Watch"))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .quranEditorialSurface(cornerRadius: 18)
    }

    @ViewBuilder
    private func minimalSingleLineWatchToggle(title: String, isOn: Binding<Bool>) -> some View {
        let t = theme.tokens
        HStack {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(t.primaryInk)
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(t.accent)
        }
    }

    // MARK: - Live Interactive Apple Watch Simulator (Tap Tabs, Browse 114 Surahs, Search, Read Scrollable Surah, Tasbih & Adzan!)

    @ViewBuilder
    private func appleWatchInteractiveSimulator(lang: AppLanguage) -> some View {
        let cfg = store.watchConfig
        let spec = watchPreviewThemeSpec(cfg.backdropStyle)

        ZStack(alignment: .trailing) {
            VStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .fill(LinearGradient(colors: [Color(white: 0.56), Color(white: 0.30)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 5, height: 32)

                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(Color(white: 0.38))
                    .frame(width: 3.5, height: 42)
            }
            .offset(x: 4, y: -12)

            ZStack {
                RoundedRectangle(cornerRadius: 46, style: .continuous)
                    .fill(LinearGradient(colors: [Color(white: 0.27), Color(white: 0.12)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(
                        RoundedRectangle(cornerRadius: 46, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.34), Color.white.opacity(0.08)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.1
                            )
                    )

                ZStack(alignment: .bottom) {
                    LinearGradient(colors: [spec.top, spec.bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
                    RadialGradient(colors: [spec.glow, .clear], center: UnitPoint(x: 0.80, y: 0.12), startRadius: 4, endRadius: 145)

                    Group {
                        if watchSimTab == 0 {
                            if let openedNum = watchSimOpenedSurah {
                                watchSimulatorSurahReader(surahNumber: openedNum, spec: spec, lang: lang)
                            } else {
                                watchSimulatorQuranBrowser(spec: spec, lang: lang)
                            }
                        } else if watchSimTab == 1 {
                            watchSimulatorTasbih(spec: spec)
                        } else {
                            watchSimulatorAdhan(spec: spec, lang: lang)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    if !(watchSimTab == 0 && watchSimOpenedSurah != nil) {
                        watchSimulatorBottomDock(spec: spec)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 40, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 40, style: .continuous)
                        .strokeBorder(spec.isLight ? Color.black.opacity(0.08) : Color.white.opacity(0.12), lineWidth: 0.75)
                )
                .padding(7)
            }
            .frame(width: 212, height: 254)
            .shadow(color: Color.black.opacity(isDarkResolved ? 0.34 : 0.15), radius: 14, x: 0, y: 7)
        }
    }

    @ViewBuilder
    private func watchSimulatorBottomDock(spec: WatchPreviewThemeSpec) -> some View {
        let items: [(idx: Int, icon: String, activeIcon: String)] = [
            (0, "book.closed", "book.closed.fill"),
            (1, "circle.dotted", "circle.dotted"),
            (2, "bell", "bell.fill")
        ]
        HStack(spacing: 3) {
            ForEach(items, id: \.idx) { item in
                let active = (watchSimTab == item.idx)
                Button {
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.25)) {
                        watchSimTab = item.idx
                    }
                } label: {
                    Image(systemName: active ? item.activeIcon : item.icon)
                        .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                        .foregroundStyle(active ? spec.primaryInk : spec.secondaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 25)
                        .background {
                            if active {
                                Capsule(style: .continuous)
                                    .fill(spec.isLight ? spec.accent.opacity(0.16) : Color.white.opacity(0.22))
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(.ultraThinMaterial, in: Capsule(style: .continuous))
        .background(
            spec.isLight ? Color.white.opacity(0.84) : spec.bottom.opacity(0.72),
            in: Capsule(style: .continuous)
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(spec.isLight ? Color.black.opacity(0.10) : Color.white.opacity(0.24), lineWidth: 0.7)
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 7)
    }

    @ViewBuilder
    private func watchSimulatorQuranBrowser(spec: WatchPreviewThemeSpec, lang: AppLanguage) -> some View {
        let lastNum = store.lastRead?.surahNumber ?? 94
        let lastTitle = repository.surah(lastNum)?.name ?? QuranWidgetSharedBridge.canonicalSurahNames(for: lastNum).latin
        let query = watchSimSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let filteredSurahs: [Surah] = {
            if query.isEmpty {
                return repository.surahs
            }
            return repository.surahs.filter {
                $0.name.localizedCaseInsensitiveContains(query)
                    || "\($0.number)".hasPrefix(query)
                    || $0.meaning(for: lang).localizedCaseInsensitiveContains(query)
            }
        }()

        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 5.5) {
                HStack(spacing: 5) {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(.spring(duration: 0.25)) {
                            watchSimOpenedSurah = lastNum
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "book.closed.fill")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(spec.isLight ? spec.accent : spec.primaryInk)
                            Text(lastTitle)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(spec.primaryInk)
                                .lineLimit(1)
                            Spacer(minLength: 2)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(spec.secondaryInk)
                        }
                        .padding(.horizontal, 9)
                        .frame(height: 28)
                        .background(spec.isLight ? Color.white.opacity(0.75) : Color.white.opacity(0.16), in: Capsule())
                        .overlay(Capsule().strokeBorder(spec.hairline, lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)

                    Button {
                        QuranHaptics.selection()
                        withAnimation(.spring(duration: 0.24)) {
                            watchSimSearchActive.toggle()
                            if !watchSimSearchActive {
                                watchSimSearchQuery = ""
                            }
                        }
                    } label: {
                        Image(systemName: watchSimSearchActive ? "xmark" : "magnifyingglass")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(spec.primaryInk)
                            .frame(width: 28, height: 28)
                            .background(spec.isLight ? Color.white.opacity(0.75) : Color.white.opacity(0.16), in: Circle())
                            .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)
                }

                if watchSimSearchActive {
                    TextField(
                        L.m(lang, en: "Search Surah", id: "Cari Surah", ms: "Cari Surah"),
                        text: $watchSimSearchQuery
                    )
                    .font(.system(size: 10.5))
                    .foregroundStyle(spec.primaryInk)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(.horizontal, 10)
                    .frame(height: 27)
                    .background(spec.isLight ? Color.white.opacity(0.80) : Color.white.opacity(0.14), in: Capsule())
                    .overlay(Capsule().strokeBorder(spec.hairline, lineWidth: 0.7))
                } else {
                    HStack(spacing: 4.5) {
                        Button {
                            QuranHaptics.selection()
                            watchSimBrowseJuz = false
                        } label: {
                            Text("114 Surah")
                                .font(.system(size: 9.8, weight: !watchSimBrowseJuz ? .semibold : .medium))
                                .foregroundStyle(!watchSimBrowseJuz ? spec.primaryInk : spec.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 24)
                                .background(
                                    !watchSimBrowseJuz
                                        ? (spec.isLight ? Color.white.opacity(0.82) : Color.white.opacity(0.20))
                                        : (spec.isLight ? Color.white.opacity(0.45) : Color.white.opacity(0.08)),
                                    in: Capsule()
                                )
                        }
                        .buttonStyle(.plain)

                        Button {
                            QuranHaptics.selection()
                            watchSimBrowseJuz = true
                        } label: {
                            Text(L.m(lang, en: "30 Juz", id: "30 Juz", ms: "30 Juzuk"))
                                .font(.system(size: 9.8, weight: watchSimBrowseJuz ? .semibold : .medium))
                                .foregroundStyle(watchSimBrowseJuz ? spec.primaryInk : spec.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 24)
                                .background(
                                    watchSimBrowseJuz
                                        ? (spec.isLight ? Color.white.opacity(0.82) : Color.white.opacity(0.20))
                                        : (spec.isLight ? Color.white.opacity(0.45) : Color.white.opacity(0.08)),
                                    in: Capsule()
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                if watchSimBrowseJuz && !watchSimSearchActive {
                    ForEach(repository.juzSummaries) { j in
                        Button {
                            QuranHaptics.selection()
                            withAnimation(.spring(duration: 0.25)) {
                                watchSimOpenedSurah = j.startSurahNumber
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Juz \(j.juz)")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundStyle(spec.primaryInk)
                                    Text(j.startSurahName)
                                        .font(.system(size: 8.8))
                                        .foregroundStyle(spec.secondaryInk)
                                }
                                Spacer(minLength: 3)
                                Text("\u{200F}\(j.startSurahArabic)")
                                    .font(watchPreviewSwiftUIFont(choice: store.watchConfig.arabicFont, size: 13))
                                    .foregroundStyle(spec.primaryInk.opacity(0.9))
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(spec.isLight ? Color.white.opacity(0.62) : Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    ForEach(filteredSurahs) { s in
                        Button {
                            QuranHaptics.selection()
                            withAnimation(.spring(duration: 0.25)) {
                                watchSimOpenedSurah = s.number
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("\(s.number). \(s.name)")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundStyle(spec.primaryInk)
                                        .lineLimit(1)
                                    Text("\(s.ayahs.count) \(L.m(lang, en: "verses", id: "ayat", ms: "ayat"))")
                                        .font(.system(size: 8.8).monospacedDigit())
                                        .foregroundStyle(spec.secondaryInk)
                                }
                                Spacer(minLength: 3)
                                Text("\u{200F}\(s.arabicName)")
                                    .font(watchPreviewSwiftUIFont(choice: store.watchConfig.arabicFont, size: 13))
                                    .foregroundStyle(spec.primaryInk.opacity(0.9))
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(spec.isLight ? Color.white.opacity(0.62) : Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 11)
            .padding(.top, 11)
            .padding(.bottom, 42)
        }
    }

    @ViewBuilder
    private func watchSimulatorSurahReader(surahNumber: Int, spec: WatchPreviewThemeSpec, lang: AppLanguage) -> some View {
        let cfg = store.watchConfig
        let surahObj = repository.surah(surahNumber)
        let titleText = surahObj?.name ?? QuranWidgetSharedBridge.canonicalSurahNames(for: surahNumber).latin
        let previewArabSize = max(13.5, min(22.0, CGFloat(cfg.arabicFontSize) * 0.78))
        let previewTransSize = max(9.5, min(13.5, CGFloat(cfg.translationFontSize) * 0.84))
        let verses = Array((surahObj?.ayahs ?? []).prefix(12))

        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Button {
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.25)) {
                        watchSimOpenedSurah = nil
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(spec.primaryInk)
                        .frame(width: 24, height: 24)
                        .background(spec.isLight ? Color.white.opacity(0.76) : Color.white.opacity(0.15), in: Circle())
                        .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)

                Spacer(minLength: 2)

                Button {
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.25)) {
                        watchSimOpenedSurah = nil
                    }
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: "list.bullet")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(spec.secondaryInk)
                        Text(titleText)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(spec.primaryInk)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 8)
                    .frame(height: 23)
                    .background(spec.isLight ? Color.white.opacity(0.65) : Color.white.opacity(0.11), in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer(minLength: 2)

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        store.watchConfig.contentMode = store.watchConfig.contentMode.nextMode
                    }
                } label: {
                    Image(systemName: cfg.contentMode.modeSymbolName)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(spec.primaryInk)
                        .frame(width: 24, height: 24)
                        .background(spec.isLight ? Color.white.opacity(0.80) : Color.white.opacity(0.18), in: Circle())
                        .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 11)
            .padding(.top, 9)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 7) {
                    if cfg.showBismillahHeader && surahNumber != 1 && surahNumber != 9 && cfg.contentMode != .translationOnly {
                        Text("\u{200F}بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ")
                            .font(watchPreviewSwiftUIFont(choice: cfg.arabicFont, size: max(12.0, previewArabSize - 2.5)))
                            .foregroundStyle(spec.primaryInk.opacity(0.82))
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .environment(\.layoutDirection, .leftToRight)
                    }

                    ForEach(verses) { ay in
                        VStack(spacing: 4) {
                            if cfg.contentMode != .translationOnly {
                                Text("\u{200F}\(ay.arabic) \(ay.ornateMarker)")
                                    .font(watchPreviewSwiftUIFont(choice: cfg.arabicFont, size: previewArabSize))
                                    .foregroundStyle(spec.primaryInk)
                                    .multilineTextAlignment(.trailing)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                            if cfg.showTransliteration && cfg.contentMode != .translationOnly && !ay.transliteration.isEmpty {
                                Text(ay.transliteration)
                                    .font(.system(size: max(8.5, previewTransSize - 1.0)).italic())
                                    .foregroundStyle(spec.secondaryInk)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            if cfg.contentMode != .arabicOnly {
                                let rawT = ay.translation(for: lang)
                                Text(cfg.contentMode == .translationOnly ? "\(ay.number). \(rawT)" : rawT)
                                    .font(.system(size: previewTransSize))
                                    .foregroundStyle(cfg.contentMode == .translationOnly ? spec.primaryInk : spec.secondaryInk)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        Divider().overlay(spec.hairline)
                    }
                }
                .padding(.horizontal, 11)
                .padding(.bottom, 12)
            }
        }
    }

    @ViewBuilder
    private func watchSimulatorTasbih(spec: WatchPreviewThemeSpec) -> some View {
        let dhikrIdx = max(0, min(Self.watchStudioDhikrCatalog.count - 1, store.tasbihPhraseIndex))
        let dhikr = Self.watchStudioDhikrCatalog[dhikrIdx]
        let cycle = max(1, store.tasbihCycle)
        let within = store.tasbihCount % cycle
        let displayWithin = (store.tasbihCount > 0 && within == 0) ? cycle : within
        let progress = min(1.0, max(0.0, CGFloat(displayWithin) / CGFloat(cycle)))

        ZStack {
            ZStack {
                Circle()
                    .stroke(spec.hairline, lineWidth: 2.2)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        spec.isLight ? spec.accent : spec.primaryInk,
                        style: StrokeStyle(lineWidth: 2.2, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 122, height: 122)
            .offset(y: -12)

            Button {
                QuranHaptics.light()
                store.tasbihCount = (store.tasbihCount + 1) % (cycle * 3)
            } label: {
                VStack(spacing: 1) {
                    Text("\u{200F}\(dhikr.arabic)")
                        .font(watchPreviewSwiftUIFont(choice: store.watchConfig.arabicFont, size: 14.5))
                        .foregroundStyle(spec.primaryInk.opacity(0.9))
                        .lineLimit(1)
                    Text("\(displayWithin)")
                        .font(.system(size: 25, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(spec.primaryInk)
                    Text("\(dhikr.latin) · \(cycle)")
                        .font(.system(size: 8.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(spec.secondaryInk)
                        .lineLimit(1)
                }
                .frame(width: 110, height: 110)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .offset(y: -12)

            VStack {
                HStack {
                    Button {
                        QuranHaptics.selection()
                        store.tasbihPhraseIndex = (dhikrIdx + 1) % Self.watchStudioDhikrCatalog.count
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(spec.primaryInk)
                            .frame(width: 24, height: 24)
                            .background(spec.isLight ? Color.white.opacity(0.75) : Color.white.opacity(0.15), in: Circle())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        QuranHaptics.selection()
                        store.tasbihCount = 0
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(spec.primaryInk)
                            .frame(width: 24, height: 24)
                            .background(spec.isLight ? Color.white.opacity(0.75) : Color.white.opacity(0.15), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.top, 10)
                Spacer()
            }
        }
    }

    @ViewBuilder
    private func watchSimulatorAdhan(spec: WatchPreviewThemeSpec, lang: AppLanguage) -> some View {
        let now = Date()
        let snap = QuranPrayerCalculator.snapshot(
            now: now,
            presetID: store.prayerCityPresetID,
            deviceTimeZone: .current
        )
        let cfg = store.watchConfig
        let obligatory = snap.todayEntries.filter(\.kind.isObligatory)

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(snap.nextPrayer.kind.title(for: lang)) · \(snap.formattedTime(snap.nextPrayer.time))")
                            .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(spec.secondaryInk)
                        Text("-\(snap.formattedCountdown)")
                            .font(.system(size: 18, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(spec.primaryInk)
                    }
                    Spacer()
                    Button {
                        QuranHaptics.selection()
                        store.watchConfig.adhanNotificationsEnabled.toggle()
                        if store.watchConfig.adhanNotificationsEnabled && store.watchConfig.adhanEnabledPrayers.isEmpty {
                            store.watchConfig.adhanEnabledPrayers = QuranWatchCustomizationConfig.defaultAdhanPrayers
                        }
                    } label: {
                        Image(systemName: cfg.adhanNotificationsEnabled ? "bell.fill" : "bell.slash")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(cfg.adhanNotificationsEnabled ? (spec.isLight ? spec.accent : spec.primaryInk) : spec.secondaryInk)
                            .frame(width: 24, height: 24)
                            .background(spec.isLight ? Color.white.opacity(0.75) : Color.white.opacity(0.16), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .background(spec.isLight ? Color.white.opacity(0.72) : Color.white.opacity(0.13), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                ForEach(obligatory) { item in
                    let on = cfg.isPrayerAdhanEnabled(item.kind.rawValue)
                    Button {
                        toggleWatchPreviewPrayerAdhan(item.kind)
                    } label: {
                        HStack(spacing: 5) {
                            Text(item.kind.title(for: lang))
                                .font(.system(size: 10.2, weight: .medium))
                                .foregroundStyle(spec.primaryInk)
                            Spacer()
                            Text(snap.formattedTime(item.time))
                                .font(.system(size: 9.8, design: .rounded).monospacedDigit())
                                .foregroundStyle(spec.secondaryInk)
                            Image(systemName: on ? "bell.fill" : "bell.slash")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(on ? (spec.isLight ? spec.accent : spec.primaryInk) : spec.secondaryInk.opacity(0.5))
                        }
                        .padding(.horizontal, 9)
                        .frame(height: 25)
                        .background(spec.isLight ? Color.white.opacity(0.58) : Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 11)
            .padding(.top, 11)
            .padding(.bottom, 42)
        }
    }

    // MARK: - 5B. Clean, Minimalist, Public-Release-Ready Apple iCloud Subpage

    private func iCloudSyncCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let isCloudActive = store.iCloudSyncEnabled && (cloudSync.isICloudAccountSignedIn || cloudSync.isDeviceSignedIntoAppleICloud)

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: isCloudActive ? "icloud.fill" : "icloud")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .frame(width: 40, height: 40)
                        .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                    VStack(alignment: .leading, spacing: 2.5) {
                        Text("iCloud")
                            .font(.system(size: 15.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)

                        Text(cloudSync.statusSubtitle(language: lang, syncEnabled: store.iCloudSyncEnabled))
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 4)
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.m(
                        lang,
                        en: "iCloud Sync",
                        id: "Sinkronisasi iCloud",
                        nl: "iCloud-synchronisatie",
                        fr: "Synchronisation iCloud",
                        de: "iCloud-Synchronisierung",
                        zh: "iCloud 同步",
                        ja: "iCloud同期"
                    ),
                    subtitle: L.m(
                        lang,
                        en: "Last Read, Khatam, Journal, Fasting & Today",
                        id: "Terakhir Baca, Khatam, Jurnal, Puasa & Hari Ini",
                        nl: "Verder lezen, Khatam, Dagboek, Vasten & Vandaag",
                        fr: "Lecture, Khatam, Journal, Jeûne & Aujourd’hui",
                        de: "Weiterlesen, Khatam, Journal, Fasten & Heute",
                        zh: "阅读位置、通读进度、札记、斋戒与今日日程",
                        ja: "読書位置・ハタム・ジャーナル・断食・予定"
                    ),
                    isOn: $store.iCloudSyncEnabled
                )

                Divider().overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    cloudSync.manualSyncNow()
                } label: {
                    HStack(spacing: 7) {
                        if cloudSync.isSyncing {
                            ProgressView().controlSize(.small).tint(t.accent)
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        Text(
                            L.m(
                                lang,
                                en: "Sync Now",
                                id: "Sinkronkan Sekarang",
                                nl: "Nu synchroniseren",
                                fr: "Synchroniser maintenant",
                                de: "Jetzt synchronisieren",
                                zh: "立即同步",
                                ja: "今すぐ同期"
                            )
                        )
                        .font(.system(size: 13.5, weight: .semibold))
                    }
                    .foregroundStyle(t.accent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .quranGlassCapsule(prominentTint: t.accent.opacity(0.13), interactive: true)
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            VStack(alignment: .leading, spacing: 10) {
                sectionTitle(
                    L.m(
                        lang,
                        en: "Backup",
                        id: "Cadangan",
                        nl: "Back-up",
                        fr: "Sauvegarde",
                        de: "Sicherung",
                        zh: "备份与恢复",
                        ja: "バックアップ"
                    )
                )

                HStack(spacing: 9) {
                    Button {
                        QuranHaptics.selection()
                        cloudSync.exportFullBackupToICloudDrive()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "icloud.and.arrow.up")
                                .font(.system(size: 12.5, weight: .semibold))
                            Text(
                                L.m(
                                    lang,
                                    en: "Back Up",
                                    id: "Cadangkan",
                                    nl: "Back-up",
                                    fr: "Sauvegarder",
                                    de: "Sichern",
                                    zh: "备份",
                                    ja: "保存"
                                )
                            )
                            .font(.system(size: 13, weight: .semibold))
                            .lineLimit(1)
                        }
                        .foregroundStyle(t.primaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .quranEditorialSurface(cornerRadius: 14)
                    }
                    .buttonStyle(.plain)

                    Button {
                        QuranHaptics.selection()
                        cloudSync.probeCloudBackupForRecovery()
                        if cloudSync.discoveredCloudBackup != nil {
                            _ = cloudSync.restoreFromNativeICloudBackup()
                        } else {
                            cloudSync.presentRestoreFromICloudDrivePicker()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "icloud.and.arrow.down")
                                .font(.system(size: 12.5, weight: .semibold))
                            Text(
                                L.m(
                                    lang,
                                    en: "Restore",
                                    id: "Pulihkan",
                                    nl: "Herstellen",
                                    fr: "Restaurer",
                                    de: "Wiederherstellen",
                                    zh: "恢复",
                                    ja: "復元"
                                )
                            )
                            .font(.system(size: 13, weight: .semibold))
                            .lineLimit(1)
                        }
                        .foregroundStyle(t.primaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .quranEditorialSurface(cornerRadius: 14)
                    }
                    .buttonStyle(.plain)
                }

                if cloudSync.discoveredCloudBackup != nil {
                    Button {
                        QuranHaptics.selection()
                        cloudSync.presentRestoreFromICloudDrivePicker()
                    } label: {
                        Text(
                            L.m(
                                lang,
                                en: "Choose backup file from iCloud Drive",
                                id: "Pilih file cadangan dari iCloud Drive",
                                nl: "Kies back-upbestand uit iCloud Drive",
                                fr: "Choisir un fichier depuis iCloud Drive",
                                de: "Sicherungsdatei aus iCloud Drive wählen",
                                zh: "从 iCloud 云盘选择备份文件",
                                ja: "iCloud Driveからバックアップを選択"
                            )
                        )
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(t.accent)
                        .padding(.leading, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 6. About & Verified Scholarly Sources

    private func aboutCard(lang: AppLanguage) -> some View {
        let t = theme.tokens

        return VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(L.sourcesDisclaimerRow(lang))

                VStack(spacing: 0) {
                    inlineSourceColophonRow(
                        label: L.m(
                            lang,
                            en: "Mushaf Script",
                            id: "Teks Mushaf",
                            nl: "Mushaf-schrift",
                            fr: "Texte du Mushaf",
                            de: "Mushaf-Schrift",
                            zh: "古兰经阿拉伯语定本",
                            ja: "ムスハフ本文"
                        ),
                        edition: "Rasm Uthmani · 114 Surahs · 6,236 Ayahs",
                        archive: "Tanzil Project · King Fahd Complex",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    inlineSourceColophonRow(
                        label: "Bahasa Indonesia",
                        edition: "Al-Qur'an dan Terjemahannya & Tafsir Tahlili",
                        archive: "LPMQ Kementerian Agama RI",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    inlineSourceColophonRow(
                        label: "Bahasa Melayu",
                        edition: "Tafsir Pimpinan Ar-Rahman",
                        archive: "Abdullah Muhammad Basmeih · JAKIM",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    inlineSourceColophonRow(
                        label: "English",
                        edition: "Saheeh International",
                        archive: "Abul-Qasim Publishing · AlQuran Cloud",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    inlineSourceColophonRow(
                        label: L.m(
                            lang,
                            en: "Classical Tafsir",
                            id: "Kitab Tafsir",
                            ms: "Kitab Tafsir"
                        ),
                        edition: "Ibn Kathir · Al-Jalalayn · Ma'ariful Qur'an · Kemenag",
                        archive: "Quran.com v4 · Open Tafsir Library",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    inlineSourceColophonRow(
                        label: L.m(
                            lang,
                            en: "Adhkar & Audio",
                            id: "Dzikir & Audio",
                            ms: "Zikir & Audio"
                        ),
                        edition: "Hisnul Muslim · Forced-Aligned Murattal",
                        archive: "Quran.com Audio · EveryAyah",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    inlineSourceColophonRow(
                        label: L.m(
                            lang,
                            en: "Arabic Typography",
                            id: "Tipografi Arab",
                            ms: "Tipografi Arab"
                        ),
                        edition: "Amiri Qur'an · Scheherazade New",
                        archive: "SIL Open Font License 1.1",
                        tokens: t
                    )
                }
                .quranEditorialSurface(cornerRadius: 18)

                VStack(alignment: .leading, spacing: 7) {
                    Text(
                        L.m(
                            lang,
                            en: "Reader Note",
                            id: "Catatan Pembaca",
                            nl: "Opmerking voor de lezer",
                            fr: "Note au lecteur",
                            de: "Hinweis für Leser",
                            zh: "读者说明",
                            ja: "ご利用にあたって"
                        )
                    )
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                    Text(
                        L.m(
                            lang,
                            en: "All Qur'an script, translations, tafsir, and adhkar are displayed verbatim from their original scholarly sources without alteration. As an independent reading tool rather than an official tashih or fatwa body, we encourage consulting a certified printed Mushaf and qualified teachers (ulama / ustadz) for recitation (talaqqi) and religious rulings (fiqh).",
                            id: "Seluruh teks Arab Al-Qur'an, terjemahan, tafsir, dan dzikir ditampilkan sesuai naskah sumbernya tanpa pengubahan. Aplikasi ini dibuat sebagai pendamping baca harian independen, bukan lembaga fatwa atau instansi tashih resmi. Untuk bimbingan bacaan (talaqqi) dan hukum fikih, silakan merujuk pada mushaf cetak bertashih resmi serta guru atau ustadz/ulama.",
                            nl: "Alle Koranteksten, vertalingen, tafsir en adhkar worden ongewijzigd weergegeven vanuit hun oorspronkelijke wetenschappelijke bronnen. Als onafhankelijk leeshulpmiddel raden wij aan een gecertificeerde gedrukte Mushaf en gekwalificeerde geleerden te raadplegen voor recitatie (talaqqi) en religieuze voorschriften (fiqh).",
                            fr: "L'ensemble du texte coranique, des traductions, du tafsir et des adhkar est reproduit fidèlement à partir de ses sources savantes d'origine. En tant qu'outil de lecture indépendant, nous encourageons à consulter un Mushaf imprimé certifié et des enseignants qualifiés pour la récitation (talaqqi) et la jurisprudence (fiqh).",
                            de: "Alle Korantexte, Übersetzungen, Tafsir und Adhkar werden unverändert aus ihren ursprünglichen wissenschaftlichen Quellen wiedergegeben. Als unabhängige Lesehilfe empfehlen wir für Rezitation (Talaqqi) und Rechtsfragen (Fiqh) einen zertifizierten gedruckten Mushaf sowie qualifizierte Gelehrte zu konsultieren.",
                            zh: "所有古兰经原文、译本、经注与赞词均原样引自权威学术文献，未作任何篡改。本应用为独立日常阅读工具而非官方审定或教法机构，涉及诵读正音（口授）与教法判例时，请参考权威印刷本并请教合格学者。",
                            ja: "すべてのクルアーン本文、翻訳、タフスィール、ズィクルは学術的出典の原文のまま掲載しています。本アプリは独立した読書補助ツールであり、読誦指導（タラッキー）や法学上の判断（フィクフ）については公認の印刷版ムスハフおよび専門の学者・指導者にご確認ください。"
                        )
                    )
                    .font(.system(size: 12.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(3.8)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .quranEditorialSurface(cornerRadius: 16)
                .padding(.top, 4)
            }

            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(
                    L.m(
                        lang,
                        en: "Privacy & Data",
                        id: "Privasi & Data",
                        ms: "Privasi & Data"
                    )
                )

                VStack(alignment: .leading, spacing: 7) {
                    Text(
                        L.m(
                            lang,
                            en: "On-Device & Private by Design",
                            id: "Tersimpan di Perangkat & Privat",
                            ms: "Tersimpan di Peranti & Peribadi"
                        )
                    )
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                    Text(
                        L.m(
                            lang,
                            en: "Al-Qur'an requires no account, contains no ads, and uses zero third-party analytics or tracking SDKs. Your reading history, habits, journal notes, photos, and voice recordings stay on your device (and your personal iCloud container if enabled). Location is processed locally for prayer times and Qibla direction, and microphone audio for Hifz Voice Reveal is never uploaded to developer servers.",
                            id: "Al-Qur'an tidak memerlukan akun, bebas iklan, dan tidak memakai pelacak atau analitik pihak ketiga. Riwayat bacaan, ibadah harian, jurnal, foto, dan rekaman suara tetap tersimpan di perangkatmu (serta iCloud pribadimu bila diaktifkan). Lokasi dihitung langsung di perangkat untuk jadwal sholat dan arah Kiblat, serta suara mikrofon untuk Hifz tidak pernah dikirim ke server pengembang.",
                            ms: "Al-Qur'an tidak memerlukan akaun, bebas iklan, dan tidak menggunakan penjejak atau analitik pihak ketiga. Sejarah bacaan, amalan harian, jurnal, foto, dan rakaman suara kekal di peranti anda (serta iCloud peribadi jika diaktifkan). Lokasi dikira terus di peranti untuk waktu solat dan arah Kiblat, serta audio mikrofon untuk Hifz tidak pernah dimuat naik ke pelayan pembangun."
                        )
                    )
                    .font(.system(size: 12.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(3.6)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .quranEditorialSurface(cornerRadius: 18)
            }

            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(L.secAbout(lang))

                VStack(alignment: .leading, spacing: 12) {
                    infoRow(label: L.versionLabel(lang), value: QuranAppVersion.prefixed)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            versionTapCounter += 1
                            if versionTapCounter >= 7 {
                                versionTapCounter = 0
                                devPreviewUnlocked.toggle()
                                QuranHaptics.success()
                            }
                        }
                    Divider().overlay(t.hairline)
                    infoRow(label: L.createdByLabel(lang), value: L.authorName)
                    Divider().overlay(t.hairline)

                    VStack(alignment: .leading, spacing: 7) {
                        Text(
                            L.m(
                                lang,
                                en: "Appreciation",
                                id: "Ucapan Terima Kasih",
                                nl: "Dankwoord",
                                fr: "Remerciements",
                                de: "Danksagung",
                                zh: "致谢",
                                ja: "謝辞"
                            )
                        )
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                        Text(
                            L.m(
                                lang,
                                en: "With deepest gratitude to my parents and my younger sisters for their constant love, patience, and prayers, and to my dear best friend Naveena Sadhasivan, who has always stood by me and supported me under every circumstance.",
                                id: "Terima kasih terdalam untuk kedua orang tuaku dan adik-adik perempuanku atas kasih sayang, kesabaran, serta doa yang tidak pernah putus. Terima kasih juga untuk sahabat terbaikku, Naveena Sadhasivan, yang selalu hadir dan mendukungku dalam kondisi apa pun.",
                                nl: "Met diepe dankbaarheid aan mijn ouders en mijn jongere zussen voor hun onvoorwaardelijke liefde, geduld en gebeden, en aan mijn dierbare beste vriendin Naveena Sadhasivan, die mij onder alle omstandigheden altijd heeft gesteund.",
                                fr: "Avec ma plus profonde gratitude envers mes parents et mes petites sœurs pour leur amour, leur patience et leurs prières constantes, ainsi qu’envers ma très chère meilleure amie Naveena Sadhasivan, qui m’a toujours soutenu en toutes circonstances.",
                                de: "In tiefster Dankbarkeit an meine Eltern und meine jüngeren Schwestern für ihre beständige Liebe, Geduld und Gebete sowie an meine geschätzte beste Freundin Naveena Sadhasivan, die mir unter allen Umständen stets beigestanden hat.",
                                zh: "谨向我的父母与妹妹们致以最深切的感谢，感谢他们始终如一的关爱、包容与祈祷；也衷心感谢我最珍视的挚友 Naveena Sadhasivan，无论在何种境遇下都一直陪伴并支持着我。",
                                ja: "変わらぬ愛情と忍耐、そして祈りで支えてくれる両親と妹たちに、またどのような状況にあっても常に寄り添い支えてくれるかけがえのない大親友 Naveena Sadhasivan に、心より深く感謝いたします。"
                            )
                        )
                        .font(.system(size: 12.8))
                        .foregroundStyle(t.primaryInk.opacity(0.88))
                        .lineSpacing(3.8)
                        .fixedSize(horizontal: false, vertical: true)

                        Text(
                            L.m(
                                lang,
                                en: "In loving memory of the late Alm. Syadzafi Muhammad, who helped me so much during his lifetime and was always there as a sincere, patient listener. My prayers are poured out for you every morning and every night; may Allah grant you spacious mercy and everlasting peace.",
                                id: "Dan terkhusus untuk Alm. Syadzafi Muhammad, yang semasa hidupnya begitu banyak membantuku dan senantiasa ada sebagai pendengar yang tulus; doa terbaik selalu kucurahkan untukmu di setiap pagi dan malam. Semoga Allah melapangkan tempatmu dan membalas setiap kebaikanmu dengan kemuliaan yang abadi.",
                                nl: "In liefdevolle herinnering aan wijlen Alm. Syadzafi Muhammad, die mij tijdens zijn leven zoveel heeft geholpen en er altijd was als een oprechte luisteraar. Elke ochtend en elke avond draag ik je op in mijn gebeden; moge Allah je ruime barmhartigheid en eeuwige vrede schenken.",
                                fr: "À la mémoire affectueuse de feu Alm. Syadzafi Muhammad, qui m’a tant aidé de son vivant et a toujours été présent comme une oreille sincère et bienveillante. Mes prières t’accompagnent chaque matin et chaque soir ; qu’Allah t’accorde Sa vaste miséricorde et une paix éternelle.",
                                de: "In liebevollem Gedenken an den verstorbenen Alm. Syadzafi Muhammad, der mir zu Lebzeiten so viel geholfen hat und stets als aufrichtiger Zuhörer für mich da war. Jeden Morgen und jeden Abend schließe ich dich in meine Gebete ein; möge Allah dir weite Barmherzigkeit und ewigen Frieden schenken.",
                                zh: "深切缅怀已故的 Alm. Syadzafi Muhammad，生前曾给予我诸多帮助，并始终真诚耐心地倾听。我每天清晨与夜晚都为你虔诚祈祷，愿真主赐予你宽广的慈悯与永恒的安宁。",
                                ja: "そして生前たくさんの助けをくれ、いつも誠実な聞き手としてそばにいてくれた故 Alm. Syadzafi Muhammad へ。毎朝毎晩、あなたのために祈りを捧げています。アッラーがあなたに広き慈悲と永遠の安らぎをお与えになりますように。"
                            )
                        )
                        .font(.system(size: 12.6))
                        .foregroundStyle(t.secondaryInk.opacity(0.95))
                        .lineSpacing(3.8)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 2)
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 18)

                Text(L.copyrightLine)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk.opacity(0.72))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 8)
            }
        }
    }

    private func inlineSourceColophonRow(
        label: String,
        edition: String,
        archive: String,
        tokens t: QuranThemeTokens
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                Spacer(minLength: 8)
                Text(archive)
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.72))
                    .lineLimit(1)
            }

            Text(edition)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(t.primaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12.5)
    }

    private func infoRow(label: String, value: String) -> some View {
        let t = theme.tokens
        return HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(t.primaryInk)
            Spacer()
            Text(value)
                .font(.system(size: 13.5, weight: .regular))
                .foregroundStyle(t.secondaryInk)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(theme.tokens.secondaryInk)
            .padding(.leading, 4)
    }

    // MARK: - PRE-RELEASE DEVELOPER & TRIAL MENU (Ubah `SettingsView.showDeveloperPreviewMenu = false` atau hapus blok ini saat Public Release!)

    private func developerPreviewCard(lang: AppLanguage) -> some View {
        let t = theme.tokens

        return VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(
                    L.m(
                        lang,
                        en: "Trial & Feature Verification",
                        id: "Uji Coba & Pengecekan Fitur",
                        nl: "Proef & Functiecontrole",
                        fr: "Essais & Vérification",
                        de: "Vorschau & Funktionsprüfung",
                        zh: "功能预览与测试",
                        ja: "機能テスト・プレビュー"
                    )
                )

                VStack(spacing: 14) {
                    Button {
                        QuranHaptics.selection()
                        onResetRootPath()
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.hasCompletedOnboarding = false
                        }
                    } label: {
                        HStack(spacing: 11) {
                            Image(systemName: "hand.wave")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .frame(width: 31, height: 31)
                                .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8.5, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(L.viewWelcome(lang))
                                    .font(.system(size: 14.5, weight: .medium))
                                    .foregroundStyle(t.primaryInk)
                                Text(
                                    L.m(
                                        lang,
                                        en: "Preview initial onboarding flow",
                                        id: "Lihat ulang layar sambutan awal pertama buka aplikasi",
                                        nl: "Bekijk het eerste welkomstscherm opnieuw",
                                        fr: "Prévisualiser l’écran d’accueil initial",
                                        de: "Ersten Willkommensbildschirm testen",
                                        zh: "重新预览首次启动欢迎引导页",
                                        ja: "初回起動時のウェルカム画面を確認"
                                    )
                                )
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                            }

                            Spacer()

                            QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                .foregroundStyle(t.secondaryInk.opacity(0.65))
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Divider().overlay(t.hairline)

                    QuranToggleRow(
                        title: L.m(
                            lang,
                            en: "Simulate Approaching-Ramadan Banner",
                            id: "Simulasi Banner Jelang Ramadhan di Hari Ini",
                            nl: "Simuleer Ramadan-banner op Vandaag",
                            fr: "Simuler la bannière pré-Ramadan sur Aujourd’hui",
                            de: "Ramadan-Banner unter Heute simulieren",
                            zh: "在今日页模拟临近斋月设置横幅",
                            ja: "今日タブにラマダン直前バナーを表示"
                        ),
                        subtitle: L.m(
                            lang,
                            en: "Shows the '1st of Ramadan' date selector card on Today immediately",
                            id: "Tampilkan kartu pilih tanggal awal 1 Ramadhan di tab Hari Ini sekarang",
                            nl: "Toont direct de kaart voor 1 Ramadan op het tabblad Vandaag",
                            fr: "Affiche immédiatement le sélecteur du 1er Ramadan dans Aujourd’hui",
                            de: "Zeigt sofort die Auswahlkarte für den 1. Ramadan im Tab Heute",
                            zh: "立即在“今日”标签页展示斋月首日选择入口",
                            ja: "今日タブにラマダン初日の選択カードを即座に表示します"
                        ),
                        isOn: $store.simulateApproachingRamadanBanner
                    )

                    Divider().overlay(t.hairline)

                    Button {
                        QuranHaptics.selection()
                        notifier.sendTestNotification(language: lang, sound: store.prayerAlertSound)
                        store.showSavedFeedback(
                            L.m(
                                lang,
                                en: "Test alert in 2s",
                                id: "Notifikasi uji 2 dtk",
                                nl: "Testmelding over 2s",
                                fr: "Alerte test dans 2s",
                                de: "Testalarm in 2s",
                                zh: "2秒后发送测试通知",
                                ja: "2秒後にテスト通知"
                            )
                        )
                    } label: {
                        HStack(spacing: 11) {
                            Image(systemName: "bell.badge")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .frame(width: 31, height: 31)
                                .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8.5, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Send Test Notification",
                                        id: "Kirim Uji Notifikasi",
                                        nl: "Stuur testmelding",
                                        fr: "Envoyer une notification test",
                                        de: "Testmitteilung senden",
                                        zh: "发送测试通知",
                                        ja: "テスト通知を送信"
                                    )
                                )
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)

                                Text(store.prayerAlertSound.title(for: lang))
                                    .font(.system(size: 12))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                            }

                            Spacer()

                            QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                .foregroundStyle(t.secondaryInk.opacity(0.65))
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 20)
            }

            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(
                    L.m(
                        lang,
                        en: "Special-Day Welcome Screens",
                        id: "Layar Sambutan Hari Besar",
                        nl: "Feestdagen-welkomstschermen",
                        fr: "Écrans d’accueil des jours spéciaux",
                        de: "Feiertags-Willkommensbildschirme",
                        zh: "伊斯兰节日欢迎画面预览",
                        ja: "祝祭日ウェルカム画面プレビュー"
                    )
                )

                VStack(spacing: 0) {
                    ForEach(Array(IslamicSpecialOccasion.allCases.enumerated()), id: \.element.id) { idx, item in
                        Button {
                            QuranHaptics.selection()
                            store.previewSpecialOccasion(item)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: item.systemIcon)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .frame(width: 32, height: 32)
                                    .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.menuTitle(for: lang))
                                        .font(.system(size: 14.5, weight: .medium))
                                        .foregroundStyle(t.primaryInk)
                                        .lineLimit(1)
                                    Text(item.headline(for: lang))
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(t.secondaryInk)
                                        .lineLimit(1)
                                }

                                Spacer(minLength: 8)

                                QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                    .foregroundStyle(t.secondaryInk.opacity(0.65))
                            }
                            .padding(.horizontal, 15)
                            .padding(.vertical, 12.5)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if idx < IslamicSpecialOccasion.allCases.count - 1 {
                            Divider().overlay(t.hairline).padding(.leading, 59)
                        }
                    }
                }
                .quranEditorialSurface(cornerRadius: 20)
            }
        }
    }

    // MARK: - 7. Report an Issue & Feedback Subpage

    private static let savedReportsStorageKey = "quran.settings.savedIssueReports.v1"

    private func loadSavedIssueReports() {
        guard let data = UserDefaults.standard.data(forKey: Self.savedReportsStorageKey),
              let decoded = try? JSONDecoder().decode([SavedIssueReportEntry].self, from: data) else {
            return
        }
        savedReports = decoded
    }

    private func persistSavedIssueReports(_ list: [SavedIssueReportEntry]) {
        savedReports = list
        if let encoded = try? JSONEncoder().encode(list) {
            UserDefaults.standard.set(encoded, forKey: Self.savedReportsStorageKey)
        }
    }

    private static func downscaleReportImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension, longest > 0 else { return image }
        let ratio = maxDimension / longest
        let targetSize = CGSize(width: (size.width * ratio).rounded(), height: (size.height * ratio).rounded())
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }

    private func formattedIssueReportBody() -> String {
        let trimmedMsg = reportMessageText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCtx = reportContextText.trimmingCharacters(in: .whitespacesAndNewlines)
        var lines: [String] = []
        if !trimmedCtx.isEmpty {
            lines.append("Screen / Verse: \(trimmedCtx)")
            lines.append("")
        }
        if !trimmedMsg.isEmpty {
            lines.append(trimmedMsg)
        }
        if !attachedReportImages.isEmpty {
            if !lines.isEmpty { lines.append("") }
            lines.append("Attached Photos: \(attachedReportImages.count)")
        }
        if includeDiagnostics {
            let device = UIDevice.current
            if !lines.isEmpty { lines.append("") }
            lines.append("--- Diagnostics ---")
            lines.append(QuranAppVersion.diagnosticsLine)
            lines.append("System: \(device.systemName) \(device.systemVersion) (\(device.model))")
            lines.append("Language: \(store.language.rawValue)")
            lines.append("Theme: \(store.effectiveTheme.rawValue) (\(store.appearanceMode.rawValue))")
            lines.append("Reading Mode: \(store.readerDisplayMode.rawValue) · Font: \(store.arabicFontChoice.rawValue)")
            if let lr = store.lastRead {
                lines.append("Last Read: QS \(lr.surahNumber):\(lr.ayahNumber) (p. \(lr.page))")
            }
        }
        return lines.joined(separator: "\n")
    }

    private func recordLocalReportEntry() {
        let trimmed = reportMessageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty || !attachedReportImages.isEmpty else { return }
        let entry = SavedIssueReportEntry(
            id: UUID(),
            locationContext: reportContextText.trimmingCharacters(in: .whitespacesAndNewlines),
            message: trimmed,
            photoCount: attachedReportImages.count,
            createdAt: Date()
        )
        let updated = [entry] + savedReports.prefix(9)
        persistSavedIssueReports(Array(updated))
    }

    private func reportIssueCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let trimmedMsg = reportMessageText.trimmingCharacters(in: .whitespacesAndNewlines)
        let canSubmit = !trimmedMsg.isEmpty || !attachedReportImages.isEmpty

        return VStack(alignment: .leading, spacing: 14) {
            // 1. Clean Minimalist Composer Card (Context + Description + Multi-Photo + Diagnostics)
            VStack(alignment: .leading, spacing: 12) {
                TextField(
                    L.m(
                        lang,
                        en: "Page or verse (optional)",
                        id: "Halaman atau ayat (opsional)",
                        nl: "Pagina of vers (optioneel)",
                        fr: "Page ou verset (facultatif)",
                        de: "Seite oder Vers (optional)",
                        zh: "页面或节号（选填）",
                        ja: "画面または章・節（任意）"
                    ),
                    text: $reportContextText
                )
                .font(.system(size: 14))
                .foregroundStyle(t.primaryInk)
                .focused($isReportFieldFocused)

                Divider().overlay(t.hairline)

                ZStack(alignment: .topLeading) {
                    if reportMessageText.isEmpty {
                        Text(
                            L.m(
                                lang,
                                en: "Describe the issue",
                                id: "Jelaskan kendala atau masukan",
                                nl: "Beschrijf het probleem",
                                fr: "Décrivez le problème",
                                de: "Problem beschreiben",
                                zh: "描述遇到的问题或建议",
                                ja: "不具合やご意見を入力"
                            )
                        )
                        .font(.system(size: 14))
                        .foregroundStyle(t.secondaryInk.opacity(0.55))
                        .padding(.top, 8)
                        .padding(.leading, 4)
                        .allowsHitTesting(false)
                    }

                    TextEditor(text: $reportMessageText)
                        .font(.system(size: 14))
                        .foregroundStyle(t.primaryInk)
                        .scrollContentBackground(.hidden)
                        .focused($isReportFieldFocused)
                        .frame(minHeight: 132)
                }

                Divider().overlay(t.hairline)

                // Photo Attachments (up to 4 images)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        PhotosPicker(
                            selection: $reportPhotoItems,
                            maxSelectionCount: max(1, 4 - attachedReportImages.count),
                            matching: .images
                        ) {
                            HStack(spacing: 8) {
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .frame(width: 28, height: 28)
                                    .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                                Text(
                                    L.m(
                                        lang,
                                        en: "Attach Photos",
                                        id: "Lampirkan Foto",
                                        nl: "Foto’s bijvoegen",
                                        fr: "Joindre des photos",
                                        de: "Fotos anhängen",
                                        zh: "添加截图或照片",
                                        ja: "写真を添付"
                                    )
                                )
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(attachedReportImages.count >= 4 ? t.secondaryInk : t.primaryInk)

                                Spacer(minLength: 4)

                                if isLoadingReportPhotos {
                                    ProgressView()
                                        .controlSize(.small)
                                } else {
                                    Text("\(attachedReportImages.count)/4")
                                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(attachedReportImages.count >= 4 || isLoadingReportPhotos)
                    }

                    if !attachedReportImages.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(Array(attachedReportImages.enumerated()), id: \.offset) { idx, img in
                                    ZStack(alignment: .topTrailing) {
                                        Image(uiImage: img)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 74, height: 74)
                                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .strokeBorder(t.hairline, lineWidth: 0.75)
                                            )

                                        Button {
                                            QuranHaptics.light()
                                            withAnimation(QuranLiquidSpring.morph) {
                                                if idx < attachedReportImages.count {
                                                    attachedReportImages.remove(at: idx)
                                                }
                                            }
                                        } label: {
                                            Image(systemName: "xmark")
                                                .font(.system(size: 9.5, weight: .bold))
                                                .foregroundStyle(.white)
                                                .frame(width: 20, height: 20)
                                                .background(Color.black.opacity(0.66), in: Circle())
                                        }
                                        .buttonStyle(.plain)
                                        .offset(x: 4, y: -4)
                                    }
                                    .padding(.top, 4)
                                    .padding(.trailing, 4)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                        .padding(.horizontal, -16)
                        .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
                    }
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.m(
                        lang,
                        en: "Include device info",
                        id: "Sertakan info perangkat",
                        nl: "Apparaatgegevens meesturen",
                        fr: "Inclure les infos de l'appareil",
                        de: "Geräteinformationen beifügen",
                        zh: "附带设备诊断信息",
                        ja: "デバイス情報を含める"
                    ),
                    subtitle: nil,
                    isOn: $includeDiagnostics
                )
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            // 2. Clean Liquid Glass Actions
            HStack(spacing: 10) {
                Button {
                    guard canSubmit else { return }
                    isReportFieldFocused = false
                    quranDismissKeyboard()
                    let reportBody = formattedIssueReportBody()
                    let subject = "\(QuranAppVersion.reportSubjectTag) Issue Report"
                    let jpegDataList = attachedReportImages.compactMap { $0.jpegData(compressionQuality: 0.82) }
                    UIPasteboard.general.string = reportBody

                    if MFMailComposeViewController.canSendMail() {
                        activeMailPayload = IssueMailPayload(
                            recipient: "ivanaffriandi@icloud.com",
                            subject: subject,
                            body: reportBody,
                            attachments: jpegDataList
                        )
                    } else if jpegDataList.isEmpty,
                              let subjEnc = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
                              let bodyEnc = reportBody.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
                              let mailURL = URL(string: "mailto:ivanaffriandi@icloud.com?subject=\(subjEnc)&body=\(bodyEnc)"),
                              UIApplication.shared.canOpenURL(mailURL) {
                        recordLocalReportEntry()
                        openURL(mailURL)
                        reportMessageText = ""
                        reportContextText = ""
                        store.showSavedFeedback(
                            L.m(lang, en: "Sent", id: "Siap dikirim", nl: "Verzonden", fr: "Prêt à envoyer", de: "Versandbereit", zh: "已准备发送", ja: "送信準備完了")
                        )
                    } else {
                        var shareItems: [Any] = ["\(subject)\n\n\(reportBody)"]
                        shareItems.append(contentsOf: attachedReportImages)
                        recordLocalReportEntry()
                        QuranShareCardRenderer.presentSystemShare(items: shareItems)
                        reportMessageText = ""
                        reportContextText = ""
                        attachedReportImages = []
                        QuranHaptics.success()
                    }
                } label: {
                    Text(L.m(lang, en: "Send", id: "Kirim", nl: "Verstuur", fr: "Envoyer", de: "Senden", zh: "发送", ja: "送信"))
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(canSubmit ? t.primaryButtonLabel : t.secondaryInk.opacity(0.45))
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(
                            canSubmit ? t.accent : t.insetSurface,
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
                .disabled(!canSubmit)

                Button {
                    guard canSubmit else { return }
                    isReportFieldFocused = false
                    quranDismissKeyboard()
                    let subject = "\(QuranAppVersion.reportSubjectTag) Issue Report"
                    let reportBody = formattedIssueReportBody()
                    var shareItems: [Any] = ["\(subject)\n\n\(reportBody)"]
                    shareItems.append(contentsOf: attachedReportImages)
                    recordLocalReportEntry()
                    UIPasteboard.general.string = "\(subject)\n\n\(reportBody)"
                    QuranShareCardRenderer.presentSystemShare(items: shareItems)
                    reportMessageText = ""
                    reportContextText = ""
                    attachedReportImages = []
                    QuranHaptics.success()
                } label: {
                    QuranRoundedIcon(glyph: .shareUp, size: 15, weight: .medium)
                        .foregroundStyle(canSubmit ? t.primaryInk : t.secondaryInk.opacity(0.4))
                        .frame(width: 46, height: 46)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)
                .disabled(!canSubmit)
                .accessibilityLabel(L.m(lang, en: "Share", id: "Bagikan", nl: "Deel", fr: "Partager", de: "Teilen", zh: "分享", ja: "共有"))
            }

            // 3. Clean Saved History (Only When Present)
            if !savedReports.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(savedReports.enumerated()), id: \.element.id) { idx, item in
                        HStack(alignment: .top, spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(
                                        item.locationContext.isEmpty
                                            ? L.m(lang, en: "Report", id: "Laporan", nl: "Melding", fr: "Rapport", de: "Bericht", zh: "反馈", ja: "報告")
                                            : item.locationContext
                                    )
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .lineLimit(1)

                                    if item.photoCount > 0 {
                                        HStack(spacing: 3) {
                                            Image(systemName: "photo")
                                                .font(.system(size: 10, weight: .semibold))
                                            Text("\(item.photoCount)")
                                                .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                        }
                                        .foregroundStyle(t.secondaryInk)
                                        .padding(.horizontal, 6)
                                        .frame(height: 17)
                                        .background(t.insetSurface, in: Capsule())
                                    }

                                    Spacer()

                                    Text(item.createdAt, style: .date)
                                        .font(.system(size: 10.5).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk.opacity(0.7))
                                }

                                if !item.message.isEmpty {
                                    Text(item.message)
                                        .font(.system(size: 13))
                                        .foregroundStyle(t.primaryInk)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }

                            Button {
                                QuranHaptics.light()
                                withAnimation(QuranLiquidSpring.morph) {
                                    let next = savedReports.filter { $0.id != item.id }
                                    persistSavedIssueReports(next)
                                }
                            } label: {
                                QuranRoundedIcon(glyph: .closeCross, size: 10.5, strokeWidth: 1.9)
                                    .foregroundStyle(t.secondaryInk.opacity(0.75))
                                    .frame(width: 26, height: 26)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)

                        if idx < savedReports.count - 1 {
                            Divider().overlay(t.hairline).padding(.horizontal, 14)
                        }
                    }
                }
                .quranEditorialSurface(cornerRadius: 16)
            }
        }
    }
}

// MARK: - Native iOS "Sounds & Haptics" Audition-First Ringtone Picker

private enum TonePickerKind: String, Identifiable {
    case prayerTime
    case otherReminders
    var id: String { rawValue }
}

private struct QuranRingtonePickerPageView: View {
    @EnvironmentObject private var store: QuranStore
    @ObservedObject private var notifier = QuranPrayerNotifier.shared
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    let kind: TonePickerKind

    @State private var stagedValue: String = ""
    @State private var didSeed: Bool = false
    @State private var categoryFilter: String = "all"

    private var savedValue: String {
        switch kind {
        case .prayerTime: return store.prayerAlertSound.rawValue
        case .otherReminders: return store.reminderAlertSoundRaw
        }
    }

    private var hasUnsavedSelection: Bool {
        stagedValue != savedValue
    }

    private var orderedCategories: [PrayerAlertSound.SoundCategory] {
        kind == .prayerTime
            ? PrayerAlertSound.SoundCategory.allCases
            : [.islamicMaqam, .minimalist, .adhan]
    }

    private var visibleCategories: [PrayerAlertSound.SoundCategory] {
        if categoryFilter == "all" { return orderedCategories }
        return orderedCategories.filter { $0.rawValue == categoryFilter }
    }

    @ViewBuilder
    private func headerGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let pageTitle: String = kind == .prayerTime
            ? SettingsSubpage.prayerTone.title(for: lang)
            : SettingsSubpage.reminderTone.title(for: lang)
        let useLabel = L.m(lang, en: "Use", id: "Pilih", nl: "Kies", fr: "Choisir", de: "Wählen", zh: "使用", ja: "設定")

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 16) {
                    // Horizontal Category Filter Pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 7) {
                            filterPill(
                                id: "all",
                                title: L.m(lang, en: "All", id: "Semua", nl: "Alles", fr: "Tout", de: "Alle", zh: "全部", ja: "すべて"),
                                tokens: t
                            )
                            filterPill(
                                id: PrayerAlertSound.SoundCategory.adhan.rawValue,
                                title: L.m(lang, en: "Adhan", id: "Adzan", nl: "Adhan", fr: "Adhan", de: "Adhan", zh: "宣礼", ja: "アザーン"),
                                tokens: t
                            )
                            filterPill(
                                id: PrayerAlertSound.SoundCategory.islamicMaqam.rawValue,
                                title: L.m(lang, en: "Maqam", id: "Maqam", nl: "Maqam", fr: "Maqâm", de: "Maqam", zh: "木卡姆", ja: "マカーム"),
                                tokens: t
                            )
                            filterPill(
                                id: PrayerAlertSound.SoundCategory.minimalist.rawValue,
                                title: L.m(lang, en: "Minimalist", id: "Minimalis", nl: "Minimalistisch", fr: "Minimaliste", de: "Minimalistisch", zh: "简约", ja: "ミニマル"),
                                tokens: t
                            )
                        }
                        .padding(.vertical, 2)
                    }
                    .scrollClipDisabled()

                    // Native iOS Inset Grouped Sound Sections (Alphabetically Sorted A -> Z)
                    LazyVStack(alignment: .leading, spacing: 18) {
                        if kind == .otherReminders && categoryFilter == "all" {
                            VStack(spacing: 0) {
                                sameAsPrayerRow(tokens: t, lang: lang)
                            }
                            .quranEditorialSurface(cornerRadius: 18)
                        }

                        ForEach(visibleCategories) { category in
                            let tones = PrayerAlertSound.tones(in: category).sorted {
                                $0.title(for: lang).localizedCaseInsensitiveCompare($1.title(for: lang)) == .orderedAscending
                            }
                            VStack(alignment: .leading, spacing: 7) {
                                Text(category.title(for: lang))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                    .padding(.leading, 6)

                                VStack(spacing: 0) {
                                    ForEach(Array(tones.enumerated()), id: \.element.id) { idx, tone in
                                        toneOptionRow(tone: tone, tokens: t, lang: lang)
                                        if idx < tones.count - 1 {
                                            Divider()
                                                .overlay(t.hairline)
                                                .padding(.leading, 44)
                                        }
                                    }
                                }
                                .quranEditorialSurface(cornerRadius: 18)
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .quranSmartBottomClearance(hasNavbar: false)
                .quranAdaptiveCanvasColumn()
            }
            .ignoresSafeArea(edges: .bottom)
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            // Floating Native Liquid Glass Back Orb + Title Capsule + Trailing Use Action
            headerGlassContainer {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.light()
                        notifier.stopPreview()
                        dismiss()
                    } label: {
                        QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.back(lang))

                    Text(pageTitle)
                        .font(.system(size: 15.5, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)

                    Spacer(minLength: 6)

                    Button {
                        commitSelection()
                    } label: {
                        Text(useLabel)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(hasUnsavedSelection ? t.primaryButtonLabel : t.accent)
                            .padding(.horizontal, 16)
                            .frame(height: 40)
                            .background {
                                if hasUnsavedSelection {
                                    Capsule(style: .continuous).fill(t.accent)
                                }
                            }
                            .quranGlassCapsule(
                                prominentTint: hasUnsavedSelection ? t.accent : t.accent.opacity(0.14),
                                interactive: true
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .quranSubpageFloatingHeaderAnchor()
            .quranAdaptiveCanvasColumn()
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
        .onAppear {
            guard !didSeed else { return }
            didSeed = true
            stagedValue = savedValue
        }
        .onDisappear {
            notifier.stopPreview()
        }
    }

    private func filterPill(id: String, title: String, tokens t: QuranThemeTokens) -> some View {
        let selected = (categoryFilter == id)
        return Button {
            QuranHaptics.selection()
            withAnimation(QuranLiquidSpring.morph) {
                categoryFilter = id
            }
        } label: {
            Text(title)
                .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk)
                .padding(.horizontal, 13)
                .frame(height: 32)
                .background(
                    selected ? t.accent : t.insetSurface,
                    in: Capsule(style: .continuous)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(selected ? Color.clear : t.hairline, lineWidth: 0.75)
                )
        }
        .buttonStyle(.plain)
    }

    private func sameAsPrayerRow(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let isStaged = stagedValue.isEmpty
        let isPreviouslySaved = savedValue.isEmpty
        let resolvedTone = store.prayerAlertSound
        let isAuditioning = isStaged && (notifier.previewingTone == resolvedTone)

        return Button {
            auditionRow(rowValue: "", previewTone: resolvedTone)
        } label: {
            HStack(spacing: 12) {
                leadingCheckSlot(isStaged: isStaged, isPreviouslySaved: isPreviouslySaved, tokens: t)

                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        L.m(
                            lang,
                            en: "Same as Prayer",
                            id: "Ikuti Nada Sholat",
                            nl: "Zelfde als gebed",
                            fr: "Comme prière",
                            de: "Wie Gebetston",
                            zh: "跟随礼拜音",
                            ja: "礼拝音と同じ"
                        )
                    )
                    .font(.system(size: 14.5, weight: isStaged ? .semibold : .medium))
                    .foregroundStyle(isStaged ? t.accent : t.primaryInk)
                    .lineLimit(1)

                    Text(resolvedTone.title(for: lang))
                        .font(.system(size: 11.5))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                trailingAudioBadge(isStaged: isStaged, isAuditioning: isAuditioning, tokens: t)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func toneOptionRow(tone: PrayerAlertSound, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let rowValue = tone.rawValue
        let isStaged = (stagedValue == rowValue)
        let isPreviouslySaved = (savedValue == rowValue)
        let isAuditioning = isStaged && (notifier.previewingTone == tone)

        return Button {
            auditionRow(rowValue: rowValue, previewTone: tone)
        } label: {
            HStack(spacing: 12) {
                leadingCheckSlot(isStaged: isStaged, isPreviouslySaved: isPreviouslySaved, tokens: t)

                VStack(alignment: .leading, spacing: 2) {
                    Text(tone.title(for: lang))
                        .font(.system(size: 14.5, weight: isStaged ? .semibold : .medium))
                        .foregroundStyle(isStaged ? t.accent : t.primaryInk)
                        .lineLimit(1)

                    Text(tone.subtitle(for: lang))
                        .font(.system(size: 11.5))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                trailingAudioBadge(isStaged: isStaged, isAuditioning: isAuditioning, tokens: t)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func leadingCheckSlot(isStaged: Bool, isPreviouslySaved: Bool, tokens t: QuranThemeTokens) -> some View {
        ZStack {
            if isStaged {
                Image(systemName: "checkmark")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(t.accent)
                    .transition(.scale(scale: 0.7).combined(with: .opacity))
            } else if isPreviouslySaved && hasUnsavedSelection {
                Circle()
                    .fill(t.secondaryInk.opacity(0.4))
                    .frame(width: 5, height: 5)
            }
        }
        .frame(width: 20, height: 20)
    }

    private func trailingAudioBadge(isStaged: Bool, isAuditioning: Bool, tokens t: QuranThemeTokens) -> some View {
        ZStack {
            if isAuditioning {
                AnimatedRecitationEqualizer(isPlaying: true, tint: t.accent)
                    .scaleEffect(0.82)
            } else {
                Image(systemName: "speaker.wave.2")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(isStaged ? t.accent : t.secondaryInk.opacity(0.55))
            }
        }
        .frame(width: 30, height: 30)
        .background(
            isAuditioning ? t.accent.opacity(0.14) : t.insetSurface,
            in: Circle()
        )
    }

    private func auditionRow(rowValue: String, previewTone: PrayerAlertSound) {
        QuranHaptics.selection()
        if stagedValue == rowValue && notifier.previewingTone == previewTone {
            notifier.stopPreview()
        } else {
            withAnimation(QuranLiquidSpring.morph) {
                stagedValue = rowValue
            }
            notifier.previewSound(previewTone)
        }
    }

    private func commitSelection() {
        switch kind {
        case .prayerTime:
            if let picked = PrayerAlertSound(rawValue: stagedValue) {
                store.prayerAlertSound = picked
            }
        case .otherReminders:
            store.reminderAlertSoundRaw = stagedValue
        }
        notifier.stopPreview()
        QuranHaptics.success()
        dismiss()
    }
}

// MARK: - All Settings Directory Extension on SettingsSubpageHostView

extension SettingsSubpageHostView {
    @ViewBuilder
    fileprivate func allSettingsDirectoryContent(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let resolvedCity = PrayerCityPreset.resolve(presetID: store.prayerCityPresetID)
        let offlineLabel = L.m(lang, en: "Offline", id: "Offline", nl: "Offline", fr: "Hors ligne", de: "Offline", zh: "离线", ja: "オフライン")
        let offlineReciterSummary: String = {
            let count = audio.downloadedSurahCount(for: store.selectedReciter)
            if count == 114 {
                return "\(store.selectedReciter.shortName) · \(offlineLabel)"
            } else if count > 0 {
                return "\(store.selectedReciter.shortName) · \(count)/114"
            }
            return store.selectedReciter.shortName
        }()

        let onText = L.m(lang, en: "On", id: "Aktif", nl: "Aan", fr: "Activé", de: "Ein", zh: "开启", ja: "オン")
        let offText = L.m(lang, en: "Off", id: "Mati", nl: "Uit", fr: "Désactivé", de: "Aus", zh: "关闭", ja: "オフ")
        let notifSummary: String = store.prayerNotificationsEnabled
            ? "\(onText) · \(store.prayerAlertSound.shortTitle(for: lang))"
            : offText

        // Category 1: Display, Font & Audio
        VStack(alignment: .leading, spacing: 7) {
            sectionTitle(
                L.m(
                    lang,
                    en: "Display & Reading",
                    id: "Tampilan & Bacaan",
                    nl: "Weergave & Lezen",
                    fr: "Affichage & Lecture",
                    de: "Anzeige & Lesen",
                    zh: "显示与诵读",
                    ja: "表示と読書"
                )
            )

            VStack(spacing: 0) {
                subpageDirectoryRow(
                    icon: "swatchpalette",
                    title: SettingsSubpage.appearance.title(for: lang),
                    value: store.effectiveTheme.title(for: lang)
                ) {
                    onPushSubpage(.appearance)
                }

                subpageRowDivider

                subpageDirectoryRow(
                    icon: "textformat.size",
                    title: SettingsSubpage.reading.title(for: lang),
                    value: "\(Int(store.arabicFontSize))pt · \(store.readerDisplayMode.title(for: lang))"
                ) {
                    onPushSubpage(.reading)
                }

                subpageRowDivider

                subpageDirectoryRow(
                    icon: "waveform",
                    title: SettingsSubpage.audio.title(for: lang),
                    value: offlineReciterSummary
                ) {
                    onPushSubpage(.audio)
                }
            }
            .quranEditorialSurface(cornerRadius: 20)
        }

        // Category 2: Notifications, Prayer Location/Hijri & Widgets
        VStack(alignment: .leading, spacing: 7) {
            sectionTitle(
                L.m(
                    lang,
                    en: "Worship & Notifications",
                    id: "Ibadah & Notifikasi",
                    nl: "Aanbidding & Meldingen",
                    fr: "Prière & Notifications",
                    de: "Gebet & Mitteilungen",
                    zh: "礼拜与通知",
                    ja: "礼拝と通知"
                )
            )

            VStack(spacing: 0) {
                subpageDirectoryRow(
                    icon: "bell.badge",
                    title: SettingsSubpage.notifications.title(for: lang),
                    value: notifSummary
                ) {
                    onPushSubpage(.notifications)
                }

                subpageRowDivider

                subpageDirectoryRow(
                    icon: "location",
                    title: SettingsSubpage.prayerAndHijri.title(for: lang),
                    value: "\(resolvedCity.cityName) · \(store.hijriMethod.shortTitle(for: lang))"
                ) {
                    onPushSubpage(.prayerAndHijri)
                }

                subpageRowDivider

                subpageDirectoryRow(
                    icon: "square.grid.2x2",
                    title: SettingsSubpage.widgetsAndGoals.title(for: lang),
                    value: L.m(
                        lang,
                        en: "\(store.dailyPageGoal) p/day",
                        id: "\(store.dailyPageGoal) hal/hr",
                        nl: "\(store.dailyPageGoal) p/dag",
                        fr: "\(store.dailyPageGoal) p/j",
                        de: "\(store.dailyPageGoal) S./Tag",
                        zh: "每日 \(store.dailyPageGoal) 页",
                        ja: "\(store.dailyPageGoal)頁/日"
                    )
                ) {
                    onPushSubpage(.widgetsAndGoals)
                }

                subpageRowDivider

                subpageDirectoryRow(
                    icon: "applewatch",
                    title: SettingsSubpage.appleWatch.title(for: lang),
                    value: watchDirectorySummary(lang: lang)
                ) {
                    onPushSubpage(.appleWatch)
                }
            }
            .quranEditorialSurface(cornerRadius: 20)
        }

        // Category 3: Cloud Sync & Local Backup
        VStack(alignment: .leading, spacing: 7) {
            sectionTitle(
                L.m(
                    lang,
                    en: "Data & Backup",
                    id: "Data & Cadangan",
                    nl: "Gegevens & Back-up",
                    fr: "Données & Sauvegarde",
                    de: "Daten & Backup",
                    zh: "数据与备份",
                    ja: "データとバックアップ"
                )
            )

            VStack(spacing: 0) {
                subpageDirectoryRow(
                    icon: "icloud",
                    title: SettingsSubpage.iCloudSync.title(for: lang),
                    value: store.iCloudSyncEnabled ? onText : offText
                ) {
                    onPushSubpage(.iCloudSync)
                }
            }
            .quranEditorialSurface(cornerRadius: 20)
        }

        // Category 4: Support & App Info
        VStack(alignment: .leading, spacing: 7) {
            sectionTitle(
                L.m(
                    lang,
                    en: "Support & Info",
                    id: "Bantuan & Info",
                    nl: "Hulp & Info",
                    fr: "Aide & Infos",
                    de: "Hilfe & Info",
                    zh: "支持与关于",
                    ja: "サポートと情報"
                )
            )

            VStack(spacing: 0) {
                subpageDirectoryRow(
                    icon: "exclamationmark.bubble",
                    title: SettingsSubpage.reportIssue.title(for: lang),
                    value: L.m(
                        lang,
                        en: "Bug & Feedback",
                        id: "Bug & Masukan",
                        nl: "Bug & Feedback",
                        fr: "Bug & Retours",
                        de: "Bug & Feedback",
                        zh: "问题与建议",
                        ja: "不具合・ご意見"
                    )
                ) {
                    onPushSubpage(.reportIssue)
                }

                subpageRowDivider

                subpageDirectoryRow(
                    icon: "info.circle",
                    title: SettingsSubpage.about.title(for: lang),
                    value: QuranAppVersion.prefixed
                ) {
                    onPushSubpage(.about)
                }
            }
            .quranEditorialSurface(cornerRadius: 20)
        }

        if isDeveloperPreviewVisible {
            VStack(spacing: 0) {
                subpageDirectoryRow(
                    icon: "hammer",
                    title: SettingsSubpage.developerPreview.title(for: lang),
                    value: L.m(lang, en: "Preview & Trial", id: "Uji Coba", nl: "Proef", fr: "Essais", de: "Vorschau", zh: "预览与测试", ja: "プレビュー")
                ) {
                    onPushSubpage(.developerPreview)
                }
            }
            .quranEditorialSurface(cornerRadius: 20)
        }

        Text(L.copyrightLine)
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(t.secondaryInk.opacity(0.72))
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 4)
    }

    fileprivate var subpageRowDivider: some View {
        Divider()
            .overlay(theme.tokens.hairline)
            .padding(.leading, 59)
    }

    fileprivate func subpageDirectoryRow(
        icon: String,
        title: String,
        value: String,
        action: @escaping () -> Void
    ) -> some View {
        let t = theme.tokens
        return Button {
            QuranHaptics.selection()
            action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14.5, weight: .medium))
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(t.primaryInk.opacity(0.86))
                    .frame(width: 32, height: 32)
                    .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(t.hairline, lineWidth: 0.75)
                    )

                Text(title)
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                Spacer(minLength: 8)

                Text(value)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
                    .truncationMode(.tail)

                QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                    .foregroundStyle(t.secondaryInk.opacity(0.65))
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Dedicated Full-Page Native iOS Journal Lock Subpage (Clean Outline Padlock, Zero Modal Sheet!)

struct JournalLockSettingsPageView: View {
    @EnvironmentObject private var store: QuranStore
    @ObservedObject private var vault = QuranJournalVaultSecurity.shared
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    private enum FlowStep: Equatable {
        case idle
        case createFirst
        case confirmFirst(String)
        case verifyCurrentForChange
        case enterNewPin(String)
        case confirmNewPin(current: String, next: String)
        case verifyCurrentForDisable
    }

    @State private var step: FlowStep = .idle
    @State private var digits: String = ""
    @State private var isFocused: Bool = false
    @State private var isRejecting: Bool = false
    @State private var isConfirmedSuccess: Bool = false
    @State private var shakeX: CGFloat = 0

    private let pinDigits = QuranJournalVaultSecurity.pinLength
    private var crimson: Color { Color(red: 0.90, green: 0.24, blue: 0.24) }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let lockedNotesCount = store.journalNotes.filter(\.isLocked).count
        let cooldown = vault.remainingCooldownSeconds()

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    // 1. Minimalist Native iOS Status Card with Crisp Outline Padlock
                    HStack(alignment: .top, spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(vault.hasConfiguredPin ? t.accent.opacity(0.13) : t.insetSurface)
                                .frame(width: 44, height: 44)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(vault.hasConfiguredPin ? t.accent.opacity(0.26) : t.hairline, lineWidth: 0.8)
                                )

                            QuranPadlockOutlineIcon(
                                size: 19,
                                isUnlocked: !vault.hasConfiguredPin,
                                strokeWidth: 1.80
                            )
                            .foregroundStyle(vault.hasConfiguredPin ? t.accent : t.secondaryInk)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Text(
                                    vault.hasConfiguredPin
                                        ? L.m(lang, en: "6-Digit PIN Active", id: "PIN 6 Angka Aktif", nl: "6-cijferige PIN actief", fr: "PIN à 6 chiffres actif", de: "6-stellige PIN aktiv", zh: "6 位密码锁已开启", ja: "6桁PINロック有効")
                                        : L.m(lang, en: "Journal Lock Off", id: "Kunci Jurnal Nonaktif", nl: "Dagboekslot uit", fr: "Verrou désactivé", de: "Journal-Sperre aus", zh: "札记密码锁未开启", ja: "ジャーナルロックオフ")
                                )
                                .font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)

                                Spacer()

                                if vault.hasConfiguredPin {
                                    Text(
                                        L.m(
                                            lang,
                                            en: "\(lockedNotesCount) locked",
                                            id: "\(lockedNotesCount) terkunci",
                                            nl: "\(lockedNotesCount) vergrendeld",
                                            fr: "\(lockedNotesCount) verrouillées",
                                            de: "\(lockedNotesCount) gesperrt",
                                            zh: "\(lockedNotesCount) 篇已锁",
                                            ja: "\(lockedNotesCount)件ロック中"
                                        )
                                    )
                                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                                    .foregroundStyle(t.accent)
                                    .padding(.horizontal, 9)
                                    .frame(height: 23)
                                    .background(t.accent.opacity(0.12), in: Capsule(style: .continuous))
                                }
                            }

                            Text(
                                L.m(
                                    lang,
                                    en: "Locked journal entries stay hidden from your main timeline and require your 6-digit PIN whenever accessed.",
                                    id: "Catatan jurnal yang dikunci disembunyikan dari linimasa utama dan hanya dapat dibuka menggunakan PIN 6 angka.",
                                    nl: "Vergrendelde notities blijven verborgen op je tijdlijn en vereisen je 6-cijferige PIN.",
                                    fr: "Les notes verrouillées restent masquées de la chronologie principale et exigent votre code PIN à 6 chiffres.",
                                    de: "Gesperrte Einträge bleiben in der Hauptansicht ausgeblendet und erfordern deine 6-stellige PIN.",
                                    zh: "加锁札记将从主时间线隐藏，每次查看均需验证 6 位数字密码。",
                                    ja: "ロックされたノートはメインのタイムラインから非表示になり、閲覧時に6桁のPINが必要です。"
                                )
                            )
                            .font(.system(size: 12.5, weight: .regular))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(2.5)
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(16)
                    .quranEditorialSurface(cornerRadius: 20)

                    // 2. Inline Native iOS Action Group or Active 6-Digit PIN Pad Card
                    if step == .idle {
                        if vault.hasConfiguredPin {
                            VStack(spacing: 0) {
                                Button {
                                    startStep(.verifyCurrentForChange)
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: "key")
                                            .font(.system(size: 14.5, weight: .medium))
                                            .foregroundStyle(t.accent)
                                            .frame(width: 32, height: 32)
                                            .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                                        Text(L.m(lang, en: "Change 6-Digit PIN", id: "Ubah PIN 6 Angka", nl: "Wijzig 6-cijferige PIN", fr: "Modifier le code PIN", de: "6-stellige PIN ändern", zh: "更改 6 位密码", ja: "6桁のPINを変更"))
                                            .font(.system(size: 14.5, weight: .medium))
                                            .foregroundStyle(t.primaryInk)

                                        Spacer()

                                        QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                            .foregroundStyle(t.secondaryInk.opacity(0.65))
                                    }
                                    .padding(.horizontal, 15)
                                    .padding(.vertical, 13.5)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Divider()
                                    .overlay(t.hairline)
                                    .padding(.leading, 59)

                                Button {
                                    startStep(.verifyCurrentForDisable)
                                } label: {
                                    HStack(spacing: 12) {
                                        QuranPadlockOutlineIcon(size: 15, isUnlocked: true, strokeWidth: 1.75)
                                            .foregroundStyle(crimson)
                                            .frame(width: 32, height: 32)
                                            .background(crimson.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                                        Text(L.m(lang, en: "Turn Off PIN Lock", id: "Matikan Kunci PIN", nl: "PIN-slot uitschakelen", fr: "Désactiver le code PIN", de: "PIN-Sperre deaktivieren", zh: "关闭密码锁", ja: "PINロックをオフ"))
                                            .font(.system(size: 14.5, weight: .medium))
                                            .foregroundStyle(crimson)

                                        Spacer()

                                        QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                            .foregroundStyle(t.secondaryInk.opacity(0.65))
                                    }
                                    .padding(.horizontal, 15)
                                    .padding(.vertical, 13.5)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                            .quranEditorialSurface(cornerRadius: 20)
                        } else {
                            VStack(spacing: 0) {
                                Button {
                                    startStep(.createFirst)
                                } label: {
                                    HStack(spacing: 12) {
                                        QuranPadlockOutlineIcon(size: 15, isUnlocked: false, strokeWidth: 1.75)
                                            .foregroundStyle(t.accent)
                                            .frame(width: 32, height: 32)
                                            .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                                        Text(L.m(lang, en: "Set Up 6-Digit PIN", id: "Aktifkan PIN 6 Angka", nl: "6-cijferige PIN instellen", fr: "Configurer un PIN à 6 chiffres", de: "6-stellige PIN einrichten", zh: "设置 6 位密码锁", ja: "6桁のPINを設定"))
                                            .font(.system(size: 14.5, weight: .semibold))
                                            .foregroundStyle(t.accent)

                                        Spacer()

                                        QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                            .foregroundStyle(t.accent.opacity(0.75))
                                    }
                                    .padding(.horizontal, 15)
                                    .padding(.vertical, 13.5)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                            .quranEditorialSurface(cornerRadius: 20)
                        }
                    } else {
                        ZStack {
                            VaultNumericPinHiddenField(text: $digits, isFocused: $isFocused, maxDigits: pinDigits)
                                .frame(width: 1, height: 1)
                                .opacity(0.01)

                            VStack(spacing: 16) {
                                ZStack {
                                    Circle()
                                        .fill((isRejecting ? crimson : t.accent).opacity(0.12))
                                        .frame(width: 50, height: 50)

                                    QuranPadlockOutlineIcon(
                                        size: 21,
                                        isUnlocked: isConfirmedSuccess || step == .verifyCurrentForDisable,
                                        strokeWidth: 1.85
                                    )
                                    .foregroundStyle(isRejecting ? crimson : t.accent)
                                }

                                VStack(spacing: 4) {
                                    Text(
                                        isRejecting
                                            ? L.m(lang, en: "PIN didn't match", id: "PIN tidak sesuai", nl: "PIN komt niet overeen", fr: "Code PIN incorrect", de: "PIN stimmt nicht", zh: "密码不匹配", ja: "PINが一致しません")
                                            : stepPrompt(for: lang)
                                    )
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(isRejecting ? crimson : t.primaryInk)

                                    Text(stepSubprompt(for: lang))
                                        .font(.system(size: 12, weight: .regular))
                                        .foregroundStyle(t.secondaryInk)
                                }

                                if cooldown > 0 {
                                    Text(
                                        L.m(
                                            lang,
                                            en: "Try again in \(cooldown)s",
                                            id: "Coba lagi dalam \(cooldown) detik",
                                            nl: "Probeer opnieuw over \(cooldown)s",
                                            fr: "Réessayez dans \(cooldown)s",
                                            de: "Erneut versuchen in \(cooldown)s",
                                            zh: "请在 \(cooldown) 秒后重试",
                                            ja: "\(cooldown)秒後に再試行してください"
                                        )
                                    )
                                    .font(.system(size: 12.5, weight: .medium).monospacedDigit())
                                    .foregroundStyle(crimson)
                                } else {
                                    HStack(spacing: 14) {
                                        ForEach(0..<pinDigits, id: \.self) { idx in
                                            let filled = idx < digits.count || isConfirmedSuccess
                                            let col: Color = isRejecting ? crimson : (filled ? t.primaryInk : t.strongHairline)

                                            Circle()
                                                .fill(filled || isRejecting ? col : Color.clear)
                                                .overlay(Circle().strokeBorder(col, lineWidth: (filled || isRejecting) ? 0 : 1.4))
                                                .frame(width: 13, height: 13)
                                                .animation(.easeOut(duration: 0.14), value: filled)
                                        }
                                    }
                                    .padding(.vertical, 6)
                                    .offset(x: shakeX)
                                }

                                Button {
                                    cancelActiveFlow()
                                } label: {
                                    Text(L.cancelLabel(lang))
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(t.secondaryInk)
                                        .padding(.horizontal, 16)
                                        .frame(height: 32)
                                        .background(t.insetSurface, in: Capsule(style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .padding(.top, 2)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                            .padding(.horizontal, 16)
                            .quranEditorialSurface(cornerRadius: 20)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                isFocused = true
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .quranSmartBottomClearance(hasNavbar: false)
                .quranAdaptiveCanvasColumn()
            }
            .scrollDismissesKeyboard(.interactively)
            .ignoresSafeArea(edges: .bottom)
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            // Floating Native Liquid Glass Back Orb + Title Capsule
            HStack(spacing: 8) {
                Button {
                    QuranHaptics.light()
                    isFocused = false
                    quranDismissKeyboard()
                    dismiss()
                } label: {
                    QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 40, height: 40)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L.back(lang))

                Text(SettingsSubpage.journalLock.title(for: lang))
                    .font(.system(size: 15.5, weight: .semibold))
                    .tracking(-0.15)
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)
                    .padding(.horizontal, 15)
                    .frame(height: 40)
                    .quranGlassCapsule(interactive: false)

                Spacer()
            }
            .quranSubpageFloatingHeaderAnchor()
            .quranAdaptiveCanvasColumn()
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
        .onChange(of: digits) { _, val in
            handlePageDigits(val, lang: lang)
        }
        .onDisappear {
            isFocused = false
            quranDismissKeyboard()
        }
    }

    private func startStep(_ target: FlowStep) {
        QuranHaptics.selection()
        digits = ""
        isRejecting = false
        isConfirmedSuccess = false
        withAnimation(QuranLiquidSpring.morph) {
            step = target
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            isFocused = true
        }
    }

    private func cancelActiveFlow() {
        QuranHaptics.light()
        isFocused = false
        quranDismissKeyboard()
        digits = ""
        isRejecting = false
        isConfirmedSuccess = false
        withAnimation(QuranLiquidSpring.morph) {
            step = .idle
        }
    }

    private func stepPrompt(for lang: AppLanguage) -> String {
        switch step {
        case .idle:
            return ""
        case .createFirst:
            return L.m(lang, en: "Create 6-digit PIN", id: "Buat PIN 6 angka", nl: "Maak 6-cijferige PIN", fr: "Créer un code PIN à 6 chiffres", de: "6-stellige PIN erstellen", zh: "设置 6 位数字密码", ja: "6桁のPINを作成")
        case .confirmFirst:
            return L.m(lang, en: "Confirm 6-digit PIN", id: "Ulangi PIN 6 angka", nl: "Bevestig je PIN", fr: "Confirmez votre PIN", de: "PIN bestätigen", zh: "再次输入确认密码", ja: "PINを再入力")
        case .verifyCurrentForChange, .verifyCurrentForDisable:
            return L.m(lang, en: "Enter current PIN", id: "Masukkan PIN saat ini", nl: "Voer huidige PIN in", fr: "Saisissez le PIN actuel", de: "Aktuelle PIN eingeben", zh: "输入当前密码", ja: "現在のPINを入力")
        case .enterNewPin:
            return L.m(lang, en: "Enter new 6-digit PIN", id: "Masukkan PIN baru 6 angka", nl: "Voer nieuwe 6-cijferige PIN in", fr: "Nouveau PIN à 6 chiffres", de: "Neue 6-stellige PIN eingeben", zh: "输入新 6 位密码", ja: "新しい6桁のPINを入力")
        case .confirmNewPin:
            return L.m(lang, en: "Confirm new PIN", id: "Ulangi PIN baru", nl: "Bevestig nieuwe PIN", fr: "Confirmez le nouveau PIN", de: "Neue PIN bestätigen", zh: "确认新密码", ja: "新しいPINを再入力")
        }
    }

    private func stepSubprompt(for lang: AppLanguage) -> String {
        switch step {
        case .verifyCurrentForDisable:
            return L.m(lang, en: "All locked notes will return to your main timeline", id: "Semua catatan terkunci akan kembali tampil di linimasa", nl: "Vergrendelde notities keren terug naar de tijdlijn", fr: "Les notes verrouillées reviendront dans la chronologie", de: "Gesperrte Einträge kehren in die Zeitleiste zurück", zh: "关闭后所有加锁札记将恢复显示", ja: "すべてのロック中ノートが通常のタイムラインに戻ります")
        default:
            return L.m(lang, en: "Tap digits area if keyboard is hidden", id: "Ketuk area titik PIN bila papan ketik tertutup", nl: "Tik hier om het toetsenbord te openen", fr: "Touchez pour ouvrir le clavier", de: "Tippen, um die Tastatur zu öffnen", zh: "点按圆点区域可唤起数字键盘", ja: "タップしてテンキーを表示")
        }
    }

    private func rejectOnPage(revertTo fallback: FlowStep? = nil) {
        QuranHaptics.error()
        isRejecting = true
        let shakeSteps: [(Double, CGFloat)] = [
            (0.00, -11),
            (0.05,  10),
            (0.10,  -7),
            (0.15,   5),
            (0.20,  -2),
            (0.25,   0)
        ]
        for s in shakeSteps {
            DispatchQueue.main.asyncAfter(deadline: .now() + s.0) {
                withAnimation(.easeInOut(duration: 0.05)) {
                    shakeX = s.1
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
            withAnimation(.easeOut(duration: 0.16)) {
                if let fallback { step = fallback }
                digits = ""
                isRejecting = false
            }
            isFocused = true
        }
    }

    private func finishFlowWithSuccess(toast: String) {
        QuranHaptics.success()
        isFocused = false
        quranDismissKeyboard()
        withAnimation(.easeOut(duration: 0.16)) {
            isConfirmedSuccess = true
        }
        store.showToast(toast)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
            withAnimation(QuranLiquidSpring.morph) {
                digits = ""
                isConfirmedSuccess = false
                step = .idle
            }
        }
    }

    private func handlePageDigits(_ val: String, lang: AppLanguage) {
        if !isRejecting && !val.isEmpty && val.count < pinDigits {
            QuranHaptics.light()
        }
        guard !isRejecting, !isConfirmedSuccess, val.count == pinDigits else { return }
        if vault.remainingCooldownSeconds() > 0 {
            rejectOnPage()
            return
        }

        switch step {
        case .idle:
            break

        case .createFirst:
            QuranHaptics.selection()
            let captured = val
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                withAnimation(QuranLiquidSpring.islandMorph) {
                    step = .confirmFirst(captured)
                    digits = ""
                }
            }

        case .confirmFirst(let first):
            if val == first, vault.configureInitialPin(val) {
                finishFlowWithSuccess(
                    toast: L.m(lang, en: "6-digit PIN saved", id: "PIN 6 angka aktif", nl: "PIN opgeslagen", fr: "PIN enregistré", de: "PIN gespeichert", zh: "6位密码锁已启用", ja: "6桁のPINを設定しました")
                )
            } else {
                rejectOnPage(revertTo: .createFirst)
            }

        case .verifyCurrentForChange:
            if vault.verifyPin(val) {
                QuranHaptics.selection()
                let cur = val
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    withAnimation(QuranLiquidSpring.morph) {
                        step = .enterNewPin(cur)
                        digits = ""
                    }
                }
            } else {
                rejectOnPage()
            }

        case .enterNewPin(let cur):
            QuranHaptics.selection()
            let next = val
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                withAnimation(QuranLiquidSpring.morph) {
                    step = .confirmNewPin(current: cur, next: next)
                    digits = ""
                }
            }

        case .confirmNewPin(let cur, let next):
            if val == next, vault.changePin(currentPin: cur, newPin: val) {
                finishFlowWithSuccess(
                    toast: L.m(lang, en: "PIN updated", id: "PIN berhasil diubah", nl: "PIN bijgewerkt", fr: "PIN mis à jour", de: "PIN aktualisiert", zh: "密码已更新", ja: "PINを変更しました")
                )
            } else {
                rejectOnPage(revertTo: .enterNewPin(cur))
            }

        case .verifyCurrentForDisable:
            if vault.disablePin(currentPin: val, store: store) {
                finishFlowWithSuccess(
                    toast: L.m(lang, en: "Journal Lock turned off", id: "Kunci PIN dimatikan", nl: "PIN-slot uitgeschakeld", fr: "Verrou désactivé", de: "PIN-Sperre deaktiviert", zh: "已关闭密码锁", ja: "PINロックをオフにしました")
                )
            } else {
                rejectOnPage()
            }
        }
    }
}

// MARK: - Physical Optical Perceptual Silk-Glass Card Surface for `Me` Profile Card (100% Theme & Light/Dark Adaptive, Zero AI)

private struct MeProfileOpticalSilkSurface: View {
    let edition: QuranAppTheme
    let tokens: QuranThemeTokens
    let isDark: Bool
    var cornerRadius: CGFloat = 20

    fileprivate static func mixRGB(_ base: UIColor, with tint: UIColor, amount: CGFloat) -> Color {
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 1
        var tr: CGFloat = 0, tg: CGFloat = 0, tb: CGFloat = 0, ta: CGFloat = 1
        base.getRed(&br, green: &bg, blue: &bb, alpha: &ba)
        tint.getRed(&tr, green: &tg, blue: &tb, alpha: &ta)
        let k = min(1.0, max(0.0, amount))
        return Color(
            red: Double(br + (tr - br) * k),
            green: Double(bg + (tg - bg) * k),
            blue: Double(bb + (tb - bb) * k)
        )
    }

    private var meshNodes: [Color] {
        let trait = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        let baseUI = UIColor(tokens.elevatedSurface).resolvedColor(with: trait)
        let canvasUI = UIColor(tokens.canvas).resolvedColor(with: trait)
        let accentUI = UIColor(tokens.accent).resolvedColor(with: trait)
        let goldUI = UIColor(tokens.softGold).resolvedColor(with: trait)
        let highlightUI = isDark ? UIColor(white: 1.0, alpha: 1.0) : UIColor.white

        if isDark {
            let pure = Self.mixRGB(baseUI, with: highlightUI, amount: 0.025)
            let topLead = Self.mixRGB(baseUI, with: highlightUI, amount: 0.045)
            let topMid = Self.mixRGB(baseUI, with: accentUI, amount: 0.10)
            let topTrail = Self.mixRGB(baseUI, with: accentUI, amount: 0.21)
            let midLead = pure
            let center = Self.mixRGB(baseUI, with: goldUI, amount: 0.075)
            let midTrail = Self.mixRGB(baseUI, with: goldUI, amount: 0.145)
            let botLead = Self.mixRGB(baseUI, with: canvasUI, amount: 0.16)
            let botMid = Self.mixRGB(baseUI, with: accentUI, amount: 0.065)
            let botTrail = Self.mixRGB(baseUI, with: canvasUI, amount: 0.10)
            return [
                topLead, topMid, topTrail,
                midLead, center, midTrail,
                botLead, botMid, botTrail
            ]
        } else {
            let pure = Self.mixRGB(baseUI, with: highlightUI, amount: 0.42)
            let topLead = Self.mixRGB(baseUI, with: highlightUI, amount: 0.65)
            let topMid = Self.mixRGB(baseUI, with: accentUI, amount: 0.075)
            let topTrail = Self.mixRGB(baseUI, with: accentUI, amount: 0.145)
            let midLead = pure
            let center = Self.mixRGB(baseUI, with: highlightUI, amount: 0.50)
            let midTrail = Self.mixRGB(baseUI, with: goldUI, amount: 0.125)
            let botLead = Self.mixRGB(baseUI, with: canvasUI, amount: 0.28)
            let botMid = Self.mixRGB(baseUI, with: accentUI, amount: 0.055)
            let botTrail = Self.mixRGB(baseUI, with: goldUI, amount: 0.075)
            return [
                topLead, topMid, topTrail,
                midLead, center, midTrail,
                botLead, botMid, botTrail
            ]
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        ZStack {
            MeshGradient(
                width: 3,
                height: 3,
                points: [
                    SIMD2<Float>(0.00, 0.00), SIMD2<Float>(0.52, 0.00), SIMD2<Float>(1.00, 0.00),
                    SIMD2<Float>(0.00, 0.50), SIMD2<Float>(0.56, 0.46), SIMD2<Float>(1.00, 0.48),
                    SIMD2<Float>(0.00, 1.00), SIMD2<Float>(0.50, 1.00), SIMD2<Float>(1.00, 1.00)
                ],
                colors: meshNodes,
                smoothsColors: true,
                colorSpace: .perceptual
            )
            .drawingGroup(opaque: true)

            // Subtle physical optical top-edge studio sheen (zero geometric clip-art!)
            LinearGradient(
                stops: [
                    .init(color: Color.white.opacity(isDark ? 0.065 : 0.48), location: 0.0),
                    .init(color: Color.white.opacity(0.0), location: 0.42)
                ],
                startPoint: .topLeading,
                endPoint: .bottom
            )
        }
        .clipShape(shape)
        .overlay(
            shape.strokeBorder(
                LinearGradient(
                    stops: [
                        .init(color: isDark ? Color.white.opacity(0.18) : Color.white.opacity(0.86), location: 0.0),
                        .init(color: tokens.hairline.opacity(isDark ? 0.90 : 0.85), location: 0.52),
                        .init(color: tokens.accent.opacity(isDark ? 0.22 : 0.16), location: 1.0)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.85
            )
        )
        .shadow(
            color: Color.black.opacity(isDark ? 0.28 : 0.055),
            radius: 14,
            x: 0,
            y: 6
        )
    }
}

// MARK: - Elongated Photorealistic Selenographic Lunar Phases Streak Pillbar ("Manazil al-Qamar")

enum MeLunarSelenography {
    @inline(__always)
    private static func hash2D(_ ix: Int, _ iy: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Double(n & 0x7fffffff) / Double(0x7fffffff)
    }

    private static func valueNoise(_ x: Double, _ y: Double) -> Double {
        let ix = Int(floor(x))
        let iy = Int(floor(y))
        let fx = x - floor(x)
        let fy = y - floor(y)
        let ux = fx * fx * (3.0 - 2.0 * fx)
        let uy = fy * fy * (3.0 - 2.0 * fy)
        let a = hash2D(ix, iy)
        let b = hash2D(ix + 1, iy)
        let c = hash2D(ix, iy + 1)
        let d = hash2D(ix + 1, iy + 1)
        return (a * (1 - ux) + b * ux) * (1 - uy) + (c * (1 - ux) + d * ux) * uy
    }

    private static func fbm(_ x: Double, _ y: Double, octaves: Int = 5) -> Double {
        var sum = 0.0
        var amp = 0.5
        var freq = 1.0
        var norm = 0.0
        for _ in 0..<octaves {
            sum += amp * valueNoise(x * freq, y * freq)
            norm += amp
            amp *= 0.5
            freq *= 2.07
        }
        return sum / max(0.0001, norm)
    }

    /// Pre-baked 208×208 Earth-facing Lunar Disc Albedo & Micro-Crater Relief Texture (computed once on first access, 0% 120fps runtime cost!).
    /// Projects authentic selenographic Maria (Imbrium, Serenitatis, Tranquillitatis, Crisium, Foecunditatis, Nectaris, Procellarum, Nubium, Humorum, Frigoris),
    /// rugged Southern Highlands, directional crater bump relief, and Tycho / Copernicus / Kepler / Aristarchus ray systems onto the 3D sphere.
    static let rotationStepCount = 36
    private static let cacheLock = NSLock()
    private static var rotatedAlbedoFrames: [Int: CGImage] = [:]

    @inline(__always)
    private static func wrapDeltaLonDeg(_ d: Double) -> Double {
        var r = fmod(d + 180.0, 360.0)
        if r < 0 { r += 360.0 }
        return r - 180.0
    }

    static var moonAlbedoImage: CGImage? {
        rotatingMoonAlbedoImage(step: 0)
    }

    /// Seamlessly 360°-rotating 3D spherical projection of the beloved pearl-ivory `MeLunarSelenography` Moon (cached lazily per step in <2.5ms!).
    static func rotatingMoonAlbedoImage(step rawStep: Int) -> CGImage? {
        let step = ((rawStep % rotationStepCount) + rotationStepCount) % rotationStepCount
        cacheLock.lock()
        if let hit = rotatedAlbedoFrames[step] {
            cacheLock.unlock()
            return hit
        }
        cacheLock.unlock()

        let dim = 156
        let rotAngle = (Double(step) / Double(rotationStepCount)) * (.pi * 2.0)
        let cosRot = cos(rotAngle)
        let sinRot = sin(rotAngle)
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)

        struct Mare {
            let latDeg: Double
            let lonDeg: Double
            let radLat: Double
            let radLon: Double
            let depth: Double
        }

        let maria: [Mare] = [
            Mare(latDeg: 33, lonDeg: -17, radLat: 21, radLon: 24, depth: 0.30),
            Mare(latDeg: 27, lonDeg:  18, radLat: 18, radLon: 20, depth: 0.32),
            Mare(latDeg:  9, lonDeg:  30, radLat: 18, radLon: 22, depth: 0.31),
            Mare(latDeg: 17, lonDeg:  58, radLat: 12, radLon: 14, depth: 0.33),
            Mare(latDeg: -4, lonDeg:  50, radLat: 17, radLon: 16, depth: 0.26),
            Mare(latDeg: -15, lonDeg: 34, radLat: 12, radLon: 13, depth: 0.25),
            Mare(latDeg: 18, lonDeg: -44, radLat: 28, radLon: 24, depth: 0.28),
            Mare(latDeg: -4, lonDeg: -42, radLat: 22, radLon: 20, depth: 0.26),
            Mare(latDeg: -20, lonDeg: -15, radLat: 18, radLon: 19, depth: 0.26),
            Mare(latDeg: -24, lonDeg: -39, radLat: 12, radLon: 13, depth: 0.28),
            Mare(latDeg: 56, lonDeg:  -2, radLat:  9, radLon: 38, depth: 0.21),
            Mare(latDeg:  7, lonDeg:  12, radLat:  9, radLon: 10, depth: 0.23),
            // Far-side & limb subtle highland/mare features so 360° rotation remains natural & detailed all the way around!
            Mare(latDeg: 28, lonDeg: 146, radLat: 15, radLon: 16, depth: 0.24), // Mare Moscoviense
            Mare(latDeg: -19, lonDeg: -95, radLat: 16, radLon: 16, depth: 0.25), // Mare Orientale
            Mare(latDeg: -33, lonDeg: 162, radLat: 19, radLon: 22, depth: 0.22)  // South Pole-Aitken gentle basin
        ]

        struct RayCrater {
            let latDeg: Double
            let lonDeg: Double
            let coreDeg: Double
            let rayReachDeg: Double
            let rayStrength: Double
            let rayFreq: Double
        }

        let rayCraters: [RayCrater] = [
            RayCrater(latDeg: -43.3, lonDeg: -11.2, coreDeg: 3.4, rayReachDeg: 58.0, rayStrength: 0.24, rayFreq: 17.0),
            RayCrater(latDeg:   9.6, lonDeg: -20.1, coreDeg: 3.8, rayReachDeg: 34.0, rayStrength: 0.21, rayFreq: 13.0),
            RayCrater(latDeg:   8.1, lonDeg: -38.0, coreDeg: 2.4, rayReachDeg: 21.0, rayStrength: 0.17, rayFreq: 11.0),
            RayCrater(latDeg:  23.7, lonDeg: -47.4, coreDeg: 2.2, rayReachDeg: 16.0, rayStrength: 0.25, rayFreq: 9.0),
            RayCrater(latDeg:  51.6, lonDeg:  -9.3, coreDeg: 3.1, rayReachDeg:  8.0, rayStrength: 0.08, rayFreq: 7.0),
            RayCrater(latDeg:  11.4, lonDeg: 142.0, coreDeg: 3.2, rayReachDeg: 32.0, rayStrength: 0.20, rayFreq: 13.0), // Giordano Bruno / far-side bright rays
            RayCrater(latDeg: -18.5, lonDeg: -135.0, coreDeg: 3.0, rayReachDeg: 28.0, rayStrength: 0.19, rayFreq: 11.0)
        ]

        let invR = 2.0 / Double(dim)
        for py in 0..<dim {
            let ny = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Double(px) + 0.5) * invR - 1.0
                let r2 = nx * nx + ny * ny
                let idx = (py * dim + px) * 4
                if r2 > 1.0 {
                    pixels[idx + 3] = 0
                    continue
                }

                let nz = sqrt(max(0.0, 1.0 - r2))
                // Rotate lunar surface point around polar Y-axis seamlessly in 3D Euclidean sphere space (zero seam at ±180°!)
                let rx = nx * cosRot + nz * sinRot
                let rz = -nx * sinRot + nz * cosRot

                let latRad = asin(max(-1.0, min(1.0, -ny)))
                let cosLat = max(0.001, cos(latRad))
                let lonRad = atan2(rx, rz)
                let latDeg = latRad * 180.0 / .pi
                let lonDeg = lonRad * 180.0 / .pi

                let sx = rx * 3.2
                let sy = ny * 3.2
                let sz = rz * 3.2
                let warpX = fbm(sx + 4.1, sy + sz * 0.7, octaves: 4) - 0.5
                let warpY = fbm(sx * 0.7 - sz, sy + 9.3, octaves: 4) - 0.5

                let wLat = latDeg + warpX * 15.0
                let wLon = lonDeg + warpY * 18.0 / max(0.35, cosLat)

                // Use 3D spherical coordinates for regolith & micro-relief so there is ZERO seam across the 180° meridian!
                let fineRegolith = fbm(rx * 5.4 + 11.0, ny * 5.4 + rz * 3.8 + 5.0, octaves: 5)
                let microH0 = fbm(rx * 13.5 + 23.0, ny * 13.5 - rz * 9.2 + 17.0, octaves: 4)
                let microH1 = fbm((rx + 0.015 * rz) * 13.5 + 23.0, ny * 13.5 - (rz - 0.015 * rx) * 9.2 + 17.0, octaves: 4)
                let bumpSlope = (microH1 - microH0)
                var albedo = 0.84 + 0.13 * fineRegolith + 0.17 * bumpSlope

                var mareMask = 0.0
                for m in maria {
                    let dLat = (wLat - m.latDeg) / m.radLat
                    let dLon = Self.wrapDeltaLonDeg(wLon - m.lonDeg) / m.radLon
                    let dist = sqrt(dLat * dLat + dLon * dLon)
                    if dist < 1.38 {
                        let falloff = max(0.0, min(1.0, (1.32 - dist) / 0.88))
                        let smooth = falloff * falloff * (3.0 - 2.0 * falloff)
                        mareMask += smooth * m.depth * (1.0 - mareMask * 0.68)
                    }
                }
                mareMask = min(0.40, mareMask)
                let mareDetail = fbm(rx * 7.8 + 31.0, ny * 7.8 + rz * 6.1 + 47.0, octaves: 4)
                albedo -= mareMask * (0.74 + 0.30 * (0.5 - mareDetail))

                for (cIdx, c) in rayCraters.enumerated() {
                    let dLat = latDeg - c.latDeg
                    let dLon = Self.wrapDeltaLonDeg(lonDeg - c.lonDeg) * cos(c.latDeg * .pi / 180.0)
                    let dist = hypot(dLat, dLon)
                    if dist < c.coreDeg {
                        let rimRing = exp(-pow((dist - c.coreDeg * 0.66) / (c.coreDeg * 0.22), 2.0))
                        if cIdx == 4 {
                            albedo += 0.16 * rimRing - (dist < c.coreDeg * 0.55 ? 0.20 : 0.0)
                        } else {
                            let coreT = 1.0 - (dist / c.coreDeg)
                            albedo += (0.22 * rimRing + 0.13 * coreT * coreT)
                        }
                    }
                    if dist < c.rayReachDeg && dist > c.coreDeg * 0.5 {
                        let ang = atan2(dLat, dLon)
                        let rayNoise = fbm(cos(ang) * c.rayFreq + c.latDeg, sin(ang) * c.rayFreq + c.lonDeg, octaves: 3)
                        let streak = max(0.0, rayNoise - 0.47) * 2.1
                        let radialFade = pow(max(0.0, 1.0 - dist / c.rayReachDeg), 1.55)
                        albedo += c.rayStrength * streak * radialFade
                    }
                }

                let highlandFactor = max(0.0, 1.0 - mareMask * 2.0)
                let pock = abs(microH0 - 0.5) * 2.0
                if pock < 0.17 {
                    albedo -= (0.17 - pock) * 0.34 * highlandFactor
                } else if pock > 0.72 {
                    albedo += (pock - 0.72) * 0.24 * highlandFactor
                }

                let limbTone = 0.88 + 0.12 * pow(nz, 0.35)
                let finalLum = max(0.28, min(1.0, albedo * limbTone))

                let basaltness = min(1.0, mareMask * 1.85)
                let r = finalLum * (1.00 - 0.038 * basaltness)
                let g = finalLum * (0.986 - 0.020 * basaltness)
                let b = finalLum * (0.946 + 0.026 * basaltness)

                let edgeAA = max(0.0, min(1.0, (1.0 - sqrt(r2)) * Double(dim) * 0.55))
                let aByte = UInt8(max(0, min(255, Int((edgeAA * 255.0).rounded()))))
                let af = Double(aByte) / 255.0
                pixels[idx + 0] = UInt8(max(0, min(255, Int((r * af * 255.0).rounded()))))
                pixels[idx + 1] = UInt8(max(0, min(255, Int((g * af * 255.0).rounded()))))
                pixels[idx + 2] = UInt8(max(0, min(255, Int((b * af * 255.0).rounded()))))
                pixels[idx + 3] = aByte
            }
        }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cg = CGImage(
                  width: dim,
                  height: dim,
                  bitsPerComponent: 8,
                  bitsPerPixel: 32,
                  bytesPerRow: dim * 4,
                  space: colorSpace,
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider,
                  decode: nil,
                  shouldInterpolate: true,
                  intent: .defaultIntent
              ) else { return nil }

        cacheLock.lock()
        rotatedAlbedoFrames[step] = cg
        cacheLock.unlock()
        return cg
    }
}

private struct MeManazilLunarStreakWidget: View {
    let streakDays: Int
    let displayedDays: Int
    let revealProgress: CGFloat
    let isTodayActive: Bool
    let tokens: QuranThemeTokens
    let isDark: Bool
    let lang: AppLanguage
    let onTap: () -> Void

    @State private var haloPulse: Bool = false

    static func lunarIllumination(for streakDays: Int) -> CGFloat {
        guard streakDays > 0 else { return 0.08 }
        if streakDays >= 30 {
            let cycleDay = ((streakDays - 1) % 30) + 1
            let cycleFrac = CGFloat(cycleDay) / 30.0
            return min(1.0, 0.28 + 0.72 * pow(cycleFrac, 0.78))
        }
        switch streakDays {
        case 1:  return 0.17
        case 2:  return 0.24
        case 3:  return 0.31
        case 4...6: return 0.36 + CGFloat(streakDays - 4) * 0.055
        case 7:  return 0.52
        case 8...13: return 0.57 + CGFloat(streakDays - 8) * 0.042
        case 14: return 0.85
        default:
            let rem = min(1.0, CGFloat(streakDays - 14) / 16.0)
            return 0.86 + rem * 0.14
        }
    }

    static func orbitalArc(for streakDays: Int) -> CGFloat {
        guard streakDays > 0 else { return 0.04 }
        if streakDays >= 30 && streakDays % 30 == 0 { return 1.0 }
        let cycleDay = ((streakDays - 1) % 30) + 1
        return max(0.08, min(1.0, CGFloat(cycleDay) / 30.0))
    }

    static func dayUnit(for lang: AppLanguage, days: Int) -> String {
        switch lang {
        case .indonesian, .malay: return "hari"
        case .english: return days == 1 ? "day" : "days"
        }
    }

    static func phaseTitle(for lang: AppLanguage, streakDays: Int) -> String {
        let illum = lunarIllumination(for: streakDays)
        if streakDays == 0 {
            return L.m(lang, en: "New Moon", id: "Bulan Baru", nl: "Nieuwe maan", fr: "Nouvelle lune", de: "Neumond", zh: "新月", ja: "新月")
        } else if illum < 0.44 {
            return L.m(lang, en: "Waxing Crescent", id: "Hilal Sabit", nl: "Wassende sikkel", fr: "Premier croissant", de: "Zunehmende Sichel", zh: "蛾眉月", ja: "三日月")
        } else if illum < 0.60 {
            return L.m(lang, en: "First Quarter", id: "Paruh Awal", nl: "Eerste kwartier", fr: "Premier quartier", de: "Erstes Viertel", zh: "上弦月", ja: "上弦の月")
        } else if illum < 0.96 {
            return L.m(lang, en: "Waxing Gibbous", id: "Cembung Awal", nl: "Wassende maan", fr: "Gibbeuse croissante", de: "Zunehmender Mond", zh: "盈凸月", ja: "十三夜月")
        } else {
            return L.m(lang, en: "Full Moon", id: "Purnama", nl: "Volle maan", fr: "Pleine lune", de: "Vollmond", zh: "满月", ja: "満月")
        }
    }

    /// Maps streak length onto an authentic waxing lunar illumination fraction (`0.0 ... 1.0`).
    private var targetLunarIllumination: CGFloat {
        Self.lunarIllumination(for: streakDays)
    }

    private var targetOrbitalArc: CGFloat {
        Self.orbitalArc(for: streakDays)
    }

    private var dayUnitLabel: String {
        Self.dayUnit(for: lang, days: displayedDays)
    }

    private var lunarPhaseTitle: String {
        Self.phaseTitle(for: lang, streakDays: streakDays)
    }

    var body: some View {
        let liveIllum = max(0.05, targetLunarIllumination * max(0.08, revealProgress))
        let liveArc = max(0.0, min(1.0, targetOrbitalArc * revealProgress))
        let cycleDay = streakDays > 0 ? (((streakDays - 1) % 30) + 1) : 0
        let pulseBoost: Double = haloPulse ? 1.08 : 0.92

        Button(action: onTap) {
            HStack(spacing: 14) {
                // Direct Open-Card 54pt 3D Selenographic Moon Sphere with Soft Unclipped Limb Radiance (Zero Inner Pillbar!)
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                stops: [
                                    .init(color: (isDark ? Color(red: 1.0, green: 0.98, blue: 0.90) : tokens.accent).opacity((isDark ? 0.38 : 0.16) * Double(0.45 + 0.55 * liveIllum) * pulseBoost), location: 0.0),
                                    .init(color: (isDark ? Color(red: 0.84, green: 0.91, blue: 1.0) : tokens.softGold).opacity((isDark ? 0.14 : 0.08) * pulseBoost), location: 0.52),
                                    .init(color: .clear, location: 1.0)
                                ],
                                center: .center,
                                startRadius: 16,
                                endRadius: 46
                            )
                        )
                        .frame(width: 92, height: 92)
                        .padding(-19)
                        .allowsHitTesting(false)

                    ManazilSphericalMoonOrbView(
                        illumination: liveIllum,
                        orbitalArc: liveArc,
                        isTodayActive: isTodayActive,
                        haloPulse: haloPulse,
                        tokens: tokens,
                        isDark: isDark
                    )
                    .frame(width: 54, height: 54)
                    .shadow(
                        color: isDark
                            ? Color(red: 1.0, green: 0.96, blue: 0.84).opacity(0.24 * Double(liveIllum))
                            : Color.black.opacity(0.16),
                        radius: isDark ? 10 : 7,
                        x: 0,
                        y: isDark ? 0 : 3
                    )
                }
                .frame(width: 54, height: 54)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("\(displayedDays)")
                            .font(.system(size: 29, weight: .bold, design: .rounded).monospacedDigit())
                            .tracking(-0.6)
                            .foregroundStyle(tokens.primaryInk)
                            .contentTransition(.numericText(value: Double(displayedDays)))

                        Text(dayUnitLabel)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(tokens.secondaryInk)
                            .lineLimit(1)
                    }

                    HStack(spacing: 5) {
                        Text(
                            L.m(
                                lang,
                                en: "Streak",
                                id: "Streak",
                                nl: "Streak",
                                fr: "Série",
                                de: "Serie",
                                zh: "连续",
                                ja: "連続"
                            )
                        )
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(tokens.secondaryInk)

                        Text("·")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(tokens.secondaryInk.opacity(0.55))

                        Text(lunarPhaseTitle)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(tokens.accent)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 7) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(isTodayActive ? tokens.accent : tokens.hairline)
                            .frame(width: 5.5, height: 5.5)

                        Text("\(cycleDay)/30")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(isTodayActive ? tokens.primaryInk : tokens.secondaryInk)
                    }

                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(tokens.hairline.opacity(isDark ? 1.0 : 0.85))
                            .frame(width: 74, height: 4.5)

                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        tokens.accent.opacity(0.70),
                                        tokens.accent
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(streakDays > 0 ? 7.0 : 4.5, 74 * liveArc), height: 4.5)
                    }
                }
            }
            .padding(.vertical, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                haloPulse = true
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Streak \(streakDays) \(dayUnitLabel), \(lunarPhaseTitle)")
    }
}

/// True 120fps `Animatable` Photorealistic 3D Rotating Selenographic Moon Disc (Shared identically between the Streak Card & Top-Left Streak Pillbar!).
private struct ManazilSphericalMoonOrbView: View, Animatable {
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var store: QuranStore
    @ObservedObject private var perfPolicy = PerformancePolicyManager.shared
    @ObservedObject private var scrollSignal = QuranScrollActivitySignal.shared

    var illumination: CGFloat
    var orbitalArc: CGFloat
    let isTodayActive: Bool
    let haloPulse: Bool
    let tokens: QuranThemeTokens
    let isDark: Bool
    var isPaused: Bool = false

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(illumination, orbitalArc) }
        set {
            illumination = newValue.first
            orbitalArc = newValue.second
        }
    }

    private static func terminatorShadowPath(cx: CGFloat, cy: CGFloat, r: CGFloat, k: CGFloat) -> Path {
        var p = Path()
        p.addArc(
            center: CGPoint(x: cx, y: cy),
            radius: r,
            startAngle: .degrees(90),
            endAngle: .degrees(270),
            clockwise: false
        )
        let steps = 32
        for s in 0...steps {
            let theta = (-.pi * 0.5) + (CGFloat(s) / CGFloat(steps)) * .pi
            p.addLine(to: CGPoint(x: cx + k * r * cos(theta), y: cy + r * sin(theta)))
        }
        p.closeSubpath()
        return p
    }

    var body: some View {
        let f = min(1.0, max(0.03, illumination))
        let shouldAnimate = !isPaused
            && store.selectedTab == .settings
            && !store.isInsideSettingsSubpage
            && !scrollSignal.isScrolling
            && scenePhase == .active
            && perfPolicy.allowsContinuousAmbientShaders

        TimelineView(.animation(minimumInterval: 1.0 / 12.0, paused: !shouldAnimate)) { timeline in
            let phase = shouldAnimate ? timeline.date.timeIntervalSinceReferenceDate : 0.0
            let steps = Double(MeLunarSelenography.rotationStepCount)
            let rawStep = fmod(max(0.0, phase / 34.0), 1.0) * steps
            let step0 = Int(floor(rawStep)) % MeLunarSelenography.rotationStepCount
            let step1 = (step0 + 1) % MeLunarSelenography.rotationStepCount
            let subFrac = rawStep - floor(rawStep)

            Canvas { ctx, size in
                let cx = size.width * 0.5
                let cy = size.height * 0.5
                let moonR = max(2.0, min(cx, cy) - 1.2)
                let moonRect = CGRect(x: cx - moonR, y: cy - moonR, width: moonR * 2, height: moonR * 2)
                let moonCircle = Path(ellipseIn: moonRect)

                ctx.drawLayer { sphereCtx in
                    sphereCtx.clip(to: moonCircle)

                    // 1. Rotating Pearl-Ivory Selenographic Sphere (Exact beloved Me Moon texture rotating smoothly 360°!)
                    if let cg0 = MeLunarSelenography.rotatingMoonAlbedoImage(step: step0) {
                        let resolved0 = sphereCtx.resolve(Image(decorative: cg0, scale: 2.0))
                        sphereCtx.draw(resolved0, in: moonRect)

                        if subFrac > 0.02,
                           let cg1 = MeLunarSelenography.rotatingMoonAlbedoImage(step: step1) {
                            var blendCtx = sphereCtx
                            blendCtx.opacity = subFrac
                            let resolved1 = blendCtx.resolve(Image(decorative: cg1, scale: 2.0))
                            blendCtx.draw(resolved1, in: moonRect)
                        }
                    } else {
                        sphereCtx.fill(moonCircle, with: .color(Color(white: 0.92)))
                    }

                    // 2. Warm Sunward Spherical Radiance
                    let kBase = 1.0 - 2.0 * f
                    sphereCtx.blendMode = .softLight
                    let sunCenter = CGPoint(x: cx + moonR * 0.42, y: cy - moonR * 0.14)
                    sphereCtx.fill(
                        moonCircle,
                        with: .radialGradient(
                            Gradient(colors: [
                                Color(red: 1.0, green: 0.985, blue: 0.92).opacity(0.60),
                                Color(red: 0.96, green: 0.89, blue: 0.74).opacity(0.22),
                                Color.clear
                            ]),
                            center: sunCenter,
                            startRadius: 1,
                            endRadius: moonR * 1.65
                        )
                    )
                    sphereCtx.blendMode = .normal

                    // 3. Feathered 12-Slice Penumbral 3D Orthographic Terminator + Delicate Earthshine
                    if f < 0.995 {
                        let slices = 12
                        let penumbraHalfWidth: CGFloat = 0.18
                        let maxNightAlpha: Double = 0.845
                        let sliceAlpha = 1.0 - pow(1.0 - maxNightAlpha, 1.0 / Double(slices))

                        for i in 0..<slices {
                            let frac = (CGFloat(i) / CGFloat(slices - 1)) * 2.0 - 1.0
                            let ki = max(-1.02, min(1.02, kBase + frac * penumbraHalfWidth))
                            let shadowPath = Self.terminatorShadowPath(cx: cx, cy: cy, r: moonR * 1.02, k: ki)
                            sphereCtx.fill(
                                shadowPath,
                                with: .linearGradient(
                                    Gradient(colors: [
                                        Color(red: 0.06, green: 0.09, blue: 0.18).opacity(sliceAlpha),
                                        Color(red: 0.03, green: 0.05, blue: 0.12).opacity(sliceAlpha * 1.04)
                                    ]),
                                    startPoint: CGPoint(x: cx - moonR, y: cy - moonR),
                                    endPoint: CGPoint(x: cx + moonR * 0.4, y: cy + moonR)
                                )
                            )
                        }
                    }

                    // 4. Sunward Crescent Limb Specular Radiance + Night-Limb Earthshine Silhouette
                    var sunLimb = Path()
                    sunLimb.addArc(
                        center: CGPoint(x: cx, y: cy),
                        radius: max(1.0, moonR - 0.35),
                        startAngle: .degrees(-84),
                        endAngle: .degrees(84),
                        clockwise: false
                    )
                    sphereCtx.stroke(
                        sunLimb,
                        with: .linearGradient(
                            Gradient(colors: [
                                Color.white.opacity(0.45),
                                Color(red: 1.0, green: 0.995, blue: 0.95).opacity(0.92),
                                Color.white.opacity(0.45)
                            ]),
                            startPoint: CGPoint(x: cx, y: cy - moonR),
                            endPoint: CGPoint(x: cx, y: cy + moonR)
                        ),
                        style: StrokeStyle(lineWidth: max(0.75, moonR * 0.042), lineCap: .round)
                    )

                    var nightLimb = Path()
                    nightLimb.addArc(
                        center: CGPoint(x: cx, y: cy),
                        radius: max(1.0, moonR - 0.30),
                        startAngle: .degrees(98),
                        endAngle: .degrees(262),
                        clockwise: false
                    )
                    sphereCtx.stroke(
                        nightLimb,
                        with: .color(Color(red: 0.64, green: 0.74, blue: 0.94).opacity(0.22)),
                        style: StrokeStyle(lineWidth: max(0.55, moonR * 0.030), lineCap: .round)
                    )
                }
            }
        }
    }
}
