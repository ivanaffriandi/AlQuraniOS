import SwiftUI
import UIKit

// MARK: - 1. Root Center Navbar Tab: `Circle` (`FaithCircleTabRootView`)

enum FaithCircleSubroute: String, Hashable, Identifiable {
    case invite
    case portions
    case privacy
    var id: String { rawValue }
}

struct FaithCircleTabRootView: View {
    @ObservedObject private var manager = FaithCircleManager.shared
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    @Namespace private var headerMorphNS
    @Namespace private var dockMorphNS
    @Namespace private var missionSwitchNS
    @Namespace private var prayerComposerNS

    @State private var circlePath: [FaithCircleSubroute] = []
    @State private var showTitleCodeReveal: Bool = false
    @State private var copiedHeaderCode: Bool = false

    // Orbital Circle Arena Interactive Physics State
    @State private var focusedMemberID: UUID? = nil
    @State private var orbitRotationDegrees: Double = 0
    @State private var dragStartRotation: Double = 0
    @State private var isDraggingOrbit: Bool = false
    @State private var coreRippleTrigger: UUID = UUID()
    @State private var coreRippleScale: CGFloat = 0.85
    @State private var coreRippleOpacity: Double = 0.0
    @State private var coreSquish: CGFloat = 1.0
    @State private var isSparkDockExpanded: Bool = false
    @State private var flyingSparkProgress: CGFloat = 0.0
    @State private var flyingSparkTargetID: UUID? = nil
    @State private var nodeBounceTargetID: UUID? = nil
    @State private var sentSparkConfirmationID: UUID? = nil

    // Wave-Scrubbable Mushaf Ribbon State
    @State private var waveNormalizedX: CGFloat? = nil
    @State private var inspectedUnitNumber: Int? = nil
    @State private var cascadeHighlightUnit: Int? = nil

    // Verse & Manual Prayer Composer State
    @State private var verseCarouselIndex: Int = 0
    @State private var isComposingPrayer: Bool = false
    @State private var manualPrayerDraft: String = ""
    @FocusState private var isPrayerFieldFocused: Bool

    @State private var showLeaveConfirmation: Bool = false

    private let viscousSpring = Animation.interpolatingSpring(mass: 0.44, stiffness: 320, damping: 18)

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let snap = manager.snapshot
        let hasLiveReaders = snap.members.contains(where: \.isReadingQuranNow)

        NavigationStack(path: $circlePath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                ScrollViewReader { scrollProxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            Color.clear
                                .frame(height: 62)
                                .id("circle-tab-root-top")

                            VStack(alignment: .leading, spacing: 16) {
                                if let room = snap.circle {
                                    orbitalCircleArenaCard(room: room, snap: snap, tokens: t, lang: lang)
                                        .transition(AnyTransition(.blurReplace).combined(with: .scale(scale: 0.96)))

                                    waveScrubbableRibbonCard(snap: snap, tokens: t, lang: lang)
                                        .transition(AnyTransition(.blurReplace).combined(with: .scale(scale: 0.97)))

                                    sharedVerseCard(snap: snap, tokens: t, lang: lang)

                                    manualPrayersCard(snap: snap, tokens: t, lang: lang)
                                } else {
                                    FaithCircleOnboardingCardView(
                                        manager: manager,
                                        defaultDisplayName: store.userDisplayName,
                                        tokens: t,
                                        lang: lang
                                    )
                                    .transition(AnyTransition(.blurReplace).combined(with: .scale(scale: 0.96)))
                                }
                            }
                            .animation(viscousSpring, value: snap.circle?.id)
                            .padding(.horizontal, 18)
                            .quranSmartBottomClearance(hasNavbar: true)
                            .quranAdaptiveCanvasColumn()
                        }
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .refreshable {
                        await manager.refreshSilently()
                    }
                    .onReceive(NotificationCenter.default.publisher(for: .quranActiveTabReselected)) { note in
                        guard (note.userInfo?["index"] as? Int) == 2 else { return }
                        QuranHaptics.selection()
                        if !circlePath.isEmpty {
                            withAnimation(QuranLiquidSpring.viscous) {
                                circlePath.removeAll()
                                store.isInsideCircleSubpage = false
                            }
                        } else {
                            withAnimation(QuranLiquidSpring.viscous) {
                                scrollProxy.scrollTo("circle-tab-root-top", anchor: .top)
                            }
                        }
                    }
                    .quranStatusBarScrollBlur(syncsRootTabBar: true)
                }

                // Floating Top-Corner Native iOS 26 / 27 Liquid Glass Morphing Header
                rootTopLiquidGlassBar(snap: snap, hasLiveReaders: hasLiveReaders, tokens: t, lang: lang)
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .quranAdaptiveCanvasColumn()
                    .zIndex(20)
            }
            .quranRootTabBarVisibility()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: FaithCircleSubroute.self) { sub in
                Group {
                    switch sub {
                    case .invite:
                        FaithCircleInvitePageView(manager: manager)
                    case .portions:
                        FaithCirclePortionsPageView(manager: manager)
                    case .privacy:
                        FaithCirclePrivacyPageView(manager: manager)
                    }
                }
                .environmentObject(repository)
                .environmentObject(store)
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .quranEnableNativeSwipeBack()
            }
        }
        .onChange(of: circlePath) { _, newPath in
            store.isInsideCircleSubpage = !newPath.isEmpty
            if store.selectedTab == .circle {
                QuranTabBarAnimator.syncStoreSubscreenState(!newPath.isEmpty, animated: true)
            }
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab == .circle {
                store.isInsideCircleSubpage = !circlePath.isEmpty
                QuranTabBarAnimator.syncStoreSubscreenState(!circlePath.isEmpty, animated: true)
            } else if isPrayerFieldFocused {
                isPrayerFieldFocused = false
            }
        }
        .confirmationDialog(
            L.m(lang, en: "Leave this Circle?", id: "Keluar dari Circle ini?", nl: "Circle verlaten?", fr: "Quitter ce Cercle ?", de: "Kreis verlassen?", zh: "确认退出当前共修圈？", ja: "このサークルを退出しますか？"),
            isPresented: $showLeaveConfirmation,
            titleVisibility: .visible
        ) {
            Button(L.m(lang, en: "Leave Circle", id: "Keluar dari Circle", nl: "Verlaat", fr: "Quitter", de: "Verlassen", zh: "退出", ja: "退出"), role: .destructive) {
                Task {
                    await manager.leaveCircle()
                    QuranHaptics.success()
                }
            }
            Button(L.m(lang, en: "Cancel", id: "Batal", nl: "Annuleer", fr: "Annuler", de: "Abbrechen", zh: "取消", ja: "キャンセル"), role: .cancel) {}
        }
    }

    // MARK: - Top Floating iOS 26 / 27 Liquid Glass Chrome (Morphing Circle Pill + Action Orbs)

    @ViewBuilder
    private func rootTopLiquidGlassBar(
        snap: FaithCircleDashboardSnapshot,
        hasLiveReaders: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        rootGlassContainer {
            HStack(spacing: 8) {
                if let room = snap.circle {
                    Button {
                        QuranHaptics.selection()
                        if showTitleCodeReveal {
                            UIPasteboard.general.string = "#IMN-\(room.inviteCode)"
                            QuranHaptics.success()
                            withAnimation(viscousSpring) {
                                copiedHeaderCode = true
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                                withAnimation(viscousSpring) {
                                    copiedHeaderCode = false
                                    showTitleCodeReveal = false
                                }
                            }
                        } else {
                            withAnimation(viscousSpring) {
                                showTitleCodeReveal = true
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                                withAnimation(viscousSpring) {
                                    if !copiedHeaderCode {
                                        showTitleCodeReveal = false
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 7) {
                            if hasLiveReaders {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 7, height: 7)
                            }
                            Text(
                                copiedHeaderCode
                                    ? L.m(lang, en: "Copied #IMN-\(room.inviteCode)", id: "Tersalin #IMN-\(room.inviteCode)", nl: "Gekopieerd", fr: "Copié", de: "Kopiert", zh: "已复制", ja: "コピー済")
                                    : (showTitleCodeReveal ? "\(room.name) · #IMN-\(room.inviteCode)" : room.name)
                            )
                            .font(.system(size: 15.5, weight: .bold))
                            .tracking(-0.2)
                            .foregroundStyle(copiedHeaderCode ? t.accent : t.primaryInk)
                            .lineLimit(1)
                            .contentTransition(.numericText())
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .contentShape(Capsule(style: .continuous))
                        .quranGlassCapsule(interactive: true)
                        .matchedGeometryEffect(id: "circleRootHeaderPill", in: headerMorphNS)
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 8)

                    Button {
                        QuranHaptics.selection()
                        pushSubroute(.invite)
                    } label: {
                        Image(systemName: "qrcode")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.m(lang, en: "Invite", id: "Undang", nl: "Uitnodigen", fr: "Inviter", de: "Einladen", zh: "邀请", ja: "招待"))

                    Menu {
                        Button {
                            QuranHaptics.selection()
                            pushSubroute(.invite)
                        } label: {
                            Label(
                                L.m(lang, en: "Invite Pass (#IMN-\(room.inviteCode))", id: "Kartu Undangan (#IMN-\(room.inviteCode))", nl: "Uitnodiging", fr: "Carte d’invitation", de: "Einladungskarte", zh: "邀请卡", ja: "招待パス"),
                                systemImage: "qrcode"
                            )
                        }

                        Button {
                            QuranHaptics.selection()
                            pushSubroute(.portions)
                        } label: {
                            Label(
                                L.m(lang, en: "All Reading Portions", id: "Semua Bagian Bacaan", nl: "Alle delen", fr: "Toutes les portions", de: "Alle Abschnitte", zh: "全部阅读分段", ja: "すべての読書分担"),
                                systemImage: "book"
                            )
                        }

                        Button {
                            QuranHaptics.selection()
                            pushSubroute(.privacy)
                        } label: {
                            Label(
                                L.m(lang, en: "Circle & Privacy", id: "Pengaturan & Privasi", nl: "Circle & Privacy", fr: "Confidentialité", de: "Kreis & Datenschutz", zh: "设置与隐私", ja: "設定とプライバシー"),
                                systemImage: "slider.horizontal.3"
                            )
                        }

                        Divider()

                        Button(role: .destructive) {
                            QuranHaptics.light()
                            showLeaveConfirmation = true
                        } label: {
                            Label(
                                L.m(lang, en: "Leave Circle", id: "Keluar dari Circle", nl: "Verlaat Circle", fr: "Quitter le Cercle", de: "Kreis verlassen", zh: "退出共修圈", ja: "サークルを退出"),
                                systemImage: "rectangle.portrait.and.arrow.right"
                            )
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .accessibilityLabel(L.m(lang, en: "More", id: "Lainnya", nl: "Meer", fr: "Plus", de: "Mehr", zh: "更多", ja: "その他"))
                } else {
                    Text("Circle")
                        .font(.system(size: 16, weight: .bold))
                        .tracking(-0.2)
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)
                        .matchedGeometryEffect(id: "circleRootHeaderPill", in: headerMorphNS)

                    Spacer(minLength: 8)
                }
            }
        }
    }

    @ViewBuilder
    private func rootGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    private func pushSubroute(_ sub: FaithCircleSubroute) {
        isPrayerFieldFocused = false
        store.isInsideCircleSubpage = true
        if circlePath.last != sub {
            circlePath.append(sub)
        }
    }

    // MARK: - HERO 1: Interactive Orbital Circle Arena (Thumb-Spin Dial + Flying Spark + Interconnected Power Pills!)

    private func resolvedFocusedMember(in members: [FaithCircleMemberRing]) -> FaithCircleMemberRing? {
        if let fid = focusedMemberID, let found = members.first(where: { $0.id == fid }) {
            return found
        }
        return members.first(where: \.isCurrentUser) ?? members.first
    }

    private func resolvedLiveRatio(for member: FaithCircleMemberRing) -> Double {
        if member.isCurrentUser {
            return manager.computePrivacyFilteredCompletionRatio(from: store)
        }
        return min(1.0, max(0.0, member.completionRatio))
    }

    private func triggerArenaRipple() {
        coreRippleScale = 0.82
        coreRippleOpacity = 0.48
        withAnimation(.easeOut(duration: 0.65)) {
            coreRippleScale = 1.85
            coreRippleOpacity = 0.0
        }
    }

    private func orbitalCircleArenaCard(
        room: FaithCircleRoom,
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let members = snap.members
        let focused = resolvedFocusedMember(in: members)
        let ratio = focused.map { resolvedLiveRatio(for: $0) } ?? 0.0
        let pct = Int((ratio * 100.0).rounded())
        let canInviteMore = members.count < room.maxMembers
        let totalSlots = max(1, members.count + (canInviteMore ? 1 : 0))
        let orbitRadius: CGFloat = 88.0

        return VStack(spacing: 14) {
            // Quiet Top Bar inside Arena
            HStack {
                if let reader = members.first(where: \.isReadingQuranNow) {
                    let sName = reader.activeSurahNumber.flatMap { repository.surah($0)?.name }
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 6.5, height: 6.5)
                        Text(
                            reader.isCurrentUser
                                ? (sName ?? L.m(lang, en: "Reading now", id: "Sedang mengaji", nl: "Leest nu", fr: "En lecture", de: "Liest gerade", zh: "诵读中", ja: "読書中"))
                                : "\(reader.firstName)\(sName.map { " · \($0)" } ?? "")"
                        )
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                    }
                } else {
                    Text(L.m(lang, en: "Tap or spin the orbit", id: "Ketuk atau putar orbit", nl: "Tik of draai", fr: "Touchez ou tournez", de: "Tippen oder drehen", zh: "轻点或拨动星轨", ja: "タップまたは回転"))
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                }

                Spacer()

                if manager.isWithinFajrSolidarityWindow || members.contains(where: \.awakeForFajr) {
                    let myAwake = members.first(where: \.isCurrentUser)?.awakeForFajr ?? false
                    let awakeCount = members.filter(\.awakeForFajr).count
                    Button {
                        guard !myAwake else { return }
                        QuranHaptics.success()
                        triggerArenaRipple()
                        Task { await manager.checkInAwakeForFajr() }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "sunrise")
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(myAwake ? "Fajr · \(max(1, awakeCount))" : "Fajr")
                                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        }
                        .foregroundStyle(myAwake ? t.secondaryInk : t.accent)
                        .padding(.horizontal, 10)
                        .frame(height: 25)
                        .background(t.insetSurface, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(QuranLiquidButtonStyle())
                } else {
                    Text("\(members.count)/\(room.maxMembers)")
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                }
            }

            // Living Interactive Orbital Stage (234pt)
            ZStack {
                // 1. Subtle Orbital Guide Track
                Circle()
                    .stroke(t.hairline, style: StrokeStyle(lineWidth: 1.0, dash: [3, 5]))
                    .frame(width: orbitRadius * 2, height: orbitRadius * 2)

                // 2. Active Tether Beam + Flying Spark Particle Canvas
                Canvas { ctx, size in
                    let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                    if let focused,
                       let fIdx = members.firstIndex(where: { $0.id == focused.id }) {
                        let fAngle = slotAngleRadians(slotIndex: fIdx, totalSlots: totalSlots)
                        let fPt = CGPoint(
                            x: center.x + cos(fAngle) * orbitRadius,
                            y: center.y + sin(fAngle) * orbitRadius
                        )
                        var beam = Path()
                        beam.move(to: center)
                        beam.addLine(to: fPt)
                        ctx.stroke(
                            beam,
                            with: .color(t.accent.opacity(0.22)),
                            style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [2, 4])
                        )

                        // Flying Luminous Spark from Self Node -> Target Friend Node
                        if let sparkTarget = flyingSparkTargetID,
                           let targetIdx = members.firstIndex(where: { $0.id == sparkTarget }),
                           let selfIdx = members.firstIndex(where: \.isCurrentUser) {
                            let a0 = slotAngleRadians(slotIndex: selfIdx, totalSlots: totalSlots)
                            let a1 = slotAngleRadians(slotIndex: targetIdx, totalSlots: totalSlots)
                            var delta = a1 - a0
                            while delta > .pi { delta -= 2 * .pi }
                            while delta < -.pi { delta += 2 * .pi }
                            let curAngle = a0 + delta * flyingSparkProgress
                            let sparkPt = CGPoint(
                                x: center.x + cos(curAngle) * orbitRadius,
                                y: center.y + sin(curAngle) * orbitRadius
                            )
                            let haloRect = CGRect(x: sparkPt.x - 10, y: sparkPt.y - 10, width: 20, height: 20)
                            ctx.fill(Path(ellipseIn: haloRect), with: .color(t.accent.opacity(0.32)))
                            let coreRect = CGRect(x: sparkPt.x - 4.5, y: sparkPt.y - 4.5, width: 9, height: 9)
                            ctx.fill(Path(ellipseIn: coreRect), with: .color(t.accent))
                        }
                    }
                }
                .allowsHitTesting(false)

                // 3. Expanding Concentric Ripple Wave
                Circle()
                    .stroke(t.accent.opacity(coreRippleOpacity), lineWidth: 2.2)
                    .frame(width: 98, height: 98)
                    .scaleEffect(coreRippleScale)
                    .allowsHitTesting(false)

                // 4. Central Energy Core Gauge
                ZStack {
                    Circle()
                        .fill(t.elevatedSurface)
                        .frame(width: 94, height: 94)

                    Circle()
                        .stroke(t.insetSurface, lineWidth: 6.5)
                        .frame(width: 98, height: 98)

                    Circle()
                        .trim(from: 0, to: max(0.03, ratio))
                        .stroke(
                            focused?.isReadingQuranNow == true ? Color.green : t.accent,
                            style: StrokeStyle(lineWidth: 6.5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: 98, height: 98)
                        .animation(.interpolatingSpring(mass: 0.50, stiffness: 185, damping: 16), value: ratio)

                    VStack(spacing: 1.5) {
                        Text("\(pct)%")
                            .font(.system(size: 22, weight: .bold).monospacedDigit())
                            .tracking(-0.6)
                            .foregroundStyle(t.primaryInk)
                            .contentTransition(.numericText(value: Double(pct)))
                            .animation(viscousSpring, value: pct)

                        if let focused {
                            Text(
                                focused.isCurrentUser
                                    ? L.m(lang, en: "You · \(focused.streakDays)d", id: "Kamu · \(focused.streakDays)h", nl: "Jij · \(focused.streakDays)d", fr: "Vous · \(focused.streakDays)j", de: "Du · \(focused.streakDays)T", zh: "我 · \(focused.streakDays)天", ja: "自分 · \(focused.streakDays)日")
                                    : "\(focused.firstName) · \(focused.streakDays)d"
                            )
                            .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                        }
                    }
                }
                .scaleEffect(coreSquish)
                .contentShape(Circle())
                .onTapGesture {
                    QuranHaptics.light()
                    triggerArenaRipple()
                    withAnimation(.interpolatingSpring(mass: 0.32, stiffness: 430, damping: 12)) {
                        coreSquish = 0.92
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
                        withAnimation(.interpolatingSpring(mass: 0.38, stiffness: 300, damping: 14)) {
                            coreSquish = 1.0
                        }
                    }
                }

                // 5. Orbiting Satellite Member Nodes (+ Invite Satellite)
                ForEach(Array(members.enumerated()), id: \.element.id) { idx, member in
                    let angle = slotAngleRadians(slotIndex: idx, totalSlots: totalSlots)
                    let isSelected = (member.id == focused?.id)
                    let isBouncing = (nodeBounceTargetID == member.id)
                    let mRatio = resolvedLiveRatio(for: member)

                    Button {
                        focusMemberOnOrbit(member: member, slotIndex: idx, totalSlots: totalSlots)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(isSelected ? t.elevatedSurface : t.insetSurface)
                                .frame(width: 42, height: 42)

                            Circle()
                                .stroke(t.hairline, lineWidth: 2.6)
                                .frame(width: 42, height: 42)

                            Circle()
                                .trim(from: 0, to: max(0.05, mRatio))
                                .stroke(
                                    member.isReadingQuranNow ? Color.green : t.accent,
                                    style: StrokeStyle(lineWidth: 2.8, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))
                                .frame(width: 42, height: 42)

                            Text(member.initials)
                                .font(.system(size: 11.5, weight: isSelected ? .bold : .semibold))
                                .foregroundStyle(t.primaryInk)

                            if member.isReadingQuranNow {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 8.5, height: 8.5)
                                    .overlay(Circle().stroke(t.elevatedSurface, lineWidth: 1.5))
                                    .offset(x: 15, y: -15)
                            }
                        }
                        .scaleEffect(isBouncing ? 1.30 : (isSelected ? 1.15 : 0.96))
                        .shadow(color: isSelected ? t.accent.opacity(0.24) : .clear, radius: 8, x: 0, y: 3)
                        .animation(.interpolatingSpring(mass: 0.36, stiffness: 360, damping: 14), value: isSelected)
                        .animation(.interpolatingSpring(mass: 0.30, stiffness: 420, damping: 10), value: isBouncing)
                    }
                    .buttonStyle(.plain)
                    .offset(
                        x: cos(angle) * orbitRadius,
                        y: sin(angle) * orbitRadius
                    )
                }

                if canInviteMore {
                    let invAngle = slotAngleRadians(slotIndex: members.count, totalSlots: totalSlots)
                    Button {
                        QuranHaptics.selection()
                        pushSubroute(.invite)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(t.insetSurface)
                                .frame(width: 38, height: 38)
                            Circle()
                                .strokeBorder(t.accent.opacity(0.35), style: StrokeStyle(lineWidth: 1.2, dash: [3, 3]))
                                .frame(width: 38, height: 38)
                            Image(systemName: "plus")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(t.accent)
                        }
                    }
                    .buttonStyle(QuranLiquidButtonStyle())
                    .offset(
                        x: cos(invAngle) * orbitRadius,
                        y: sin(invAngle) * orbitRadius
                    )
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 232)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 10)
                    .onChanged { val in
                        guard members.count > 1 else { return }
                        if !isDraggingOrbit {
                            isDraggingOrbit = true
                            dragStartRotation = orbitRotationDegrees
                        }
                        let nextDeg = dragStartRotation + Double(val.translation.width) * 0.85
                        orbitRotationDegrees = nextDeg

                        // Live snap selection to whichever member node rotates closest to top (-90°)
                        if let nearest = memberClosestToTop(members: members, totalSlots: totalSlots),
                           nearest.id != focused?.id {
                            QuranHaptics.selection()
                            focusedMemberID = nearest.id
                            isSparkDockExpanded = false
                        }
                    }
                    .onEnded { _ in
                        isDraggingOrbit = false
                    }
            )

            // Interconnected Bottom Dock inside Arena (Reacts directly with Orbit Nodes & Core!)
            if let focused {
                if focused.isCurrentUser {
                    interconnectedSelfPowerPills(tokens: t, lang: lang)
                } else {
                    interconnectedFriendSparkDock(peer: focused, tokens: t, lang: lang)
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 24)
    }

    private func slotAngleRadians(slotIndex: Int, totalSlots: Int) -> CGFloat {
        let baseDeg = -90.0 + (360.0 / Double(max(1, totalSlots))) * Double(slotIndex) + orbitRotationDegrees
        return CGFloat(baseDeg * .pi / 180.0)
    }

    private func memberClosestToTop(members: [FaithCircleMemberRing], totalSlots: Int) -> FaithCircleMemberRing? {
        var best: FaithCircleMemberRing? = nil
        var bestSin: CGFloat = 2.0
        for (idx, m) in members.enumerated() {
            let s = sin(slotAngleRadians(slotIndex: idx, totalSlots: totalSlots)) // -1.0 is exact top 12 o'clock
            if s < bestSin {
                bestSin = s
                best = m
            }
        }
        return best
    }

    private func focusMemberOnOrbit(member: FaithCircleMemberRing, slotIndex: Int, totalSlots: Int) {
        QuranHaptics.selection()
        triggerArenaRipple()
        let targetRot = -((360.0 / Double(max(1, totalSlots))) * Double(slotIndex))
        withAnimation(.interpolatingSpring(mass: 0.46, stiffness: 260, damping: 18)) {
            focusedMemberID = member.id
            orbitRotationDegrees = targetRot
            isSparkDockExpanded = false
        }
    }

    private func interconnectedSelfPowerPills(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 6) {
            powerPill(
                title: L.m(lang, en: "Prayers", id: "Sholat", nl: "Gebed", fr: "Prières", de: "Gebet", zh: "礼拜", ja: "礼拝"),
                isOn: manager.privacySettings.includeObligatoryPrayers,
                tokens: t
            ) {
                togglePowerCategory(\.includeObligatoryPrayers)
            }
            powerPill(
                title: L.m(lang, en: "Qur'an", id: "Tilawah", nl: "Koran", fr: "Coran", de: "Koran", zh: "诵读", ja: "読書"),
                isOn: manager.privacySettings.includeDailyQuran,
                tokens: t
            ) {
                togglePowerCategory(\.includeDailyQuran)
            }
            powerPill(
                title: L.m(lang, en: "Adhkar", id: "Dzikir", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "赞念", ja: "ズィクル"),
                isOn: manager.privacySettings.includeAdhkar,
                tokens: t
            ) {
                togglePowerCategory(\.includeAdhkar)
            }
            powerPill(
                title: L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食"),
                isOn: manager.privacySettings.includeSunnahFasting,
                tokens: t
            ) {
                togglePowerCategory(\.includeSunnahFasting)
            }
        }
    }

    private func togglePowerCategory(_ keyPath: WritableKeyPath<FaithCirclePrivacySettings, Bool>) {
        let current = manager.privacySettings[keyPath: keyPath]
        if current && manager.privacySettings.enabledCategoriesCount <= 1 {
            QuranHaptics.light()
            return
        }
        QuranHaptics.selection()
        triggerArenaRipple()
        withAnimation(.interpolatingSpring(mass: 0.34, stiffness: 420, damping: 13)) {
            coreSquish = current ? 0.95 : 1.05
            manager.privacySettings[keyPath: keyPath] = !current
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
            withAnimation(viscousSpring) {
                coreSquish = 1.0
            }
        }
    }

    private func powerPill(
        title: String,
        isOn: Bool,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11.5, weight: isOn ? .semibold : .regular))
                .foregroundStyle(isOn ? t.accent : t.secondaryInk)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .background(
                    isOn ? t.accent.opacity(0.13) : t.insetSurface.opacity(0.8),
                    in: Capsule(style: .continuous)
                )
        }
        .buttonStyle(QuranLiquidButtonStyle())
    }

    private func interconnectedFriendSparkDock(
        peer: FaithCircleMemberRing,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let cooldownSec = manager.remainingNudgeCooldown(for: peer.id)
        let justConfirmed = (sentSparkConfirmationID == peer.id)

        return Group {
            if isSparkDockExpanded {
                HStack(spacing: 6) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(FaithCircleNudgePreset.allCases) { preset in
                                Button {
                                    launchFlyingSparkAndSend(to: peer, preset: preset)
                                } label: {
                                    HStack(spacing: 4.5) {
                                        Image(systemName: preset.systemIcon)
                                            .font(.system(size: 11, weight: .medium))
                                        Text(preset.title(for: lang))
                                            .font(.system(size: 12, weight: .medium))
                                            .lineLimit(1)
                                    }
                                    .foregroundStyle(t.primaryInk)
                                    .padding(.horizontal, 11)
                                    .frame(height: 34)
                                    .background(t.elevatedSurface, in: Capsule(style: .continuous))
                                }
                                .buttonStyle(QuranLiquidButtonStyle())
                            }
                        }
                    }

                    Button {
                        QuranHaptics.light()
                        withAnimation(viscousSpring) {
                            isSparkDockExpanded = false
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 30, height: 30)
                            .background(t.elevatedSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(4)
                .background(t.insetSurface, in: Capsule(style: .continuous))
                .matchedGeometryEffect(id: "kenyalSparkDock", in: dockMorphNS)
            } else {
                Button {
                    guard cooldownSec == 0 else {
                        QuranHaptics.light()
                        return
                    }
                    QuranHaptics.selection()
                    withAnimation(.interpolatingSpring(mass: 0.40, stiffness: 340, damping: 16)) {
                        isSparkDockExpanded = true
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: justConfirmed ? "checkmark" : "sparkles")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text(
                            justConfirmed
                                ? L.m(lang, en: "Spark sent to \(peer.firstName)", id: "Sapaan terkirim ke \(peer.firstName)", nl: "Verzonden", fr: "Envoyé", de: "Gesendet", zh: "已发送", ja: "送信済")
                                : (cooldownSec > 0
                                    ? "\(peer.firstName) · \(max(1, cooldownSec / 60))m"
                                    : L.m(lang, en: "Send spark to \(peer.firstName)", id: "Sapa \(peer.firstName)", nl: "Stuur groet naar \(peer.firstName)", fr: "Saluer \(peer.firstName)", de: "\(peer.firstName) grüßen", zh: "向 \(peer.firstName) 问候", ja: "\(peer.firstName)さんへ合図"))
                        )
                        .font(.system(size: 12.5, weight: .semibold))
                        .lineLimit(1)
                    }
                    .foregroundStyle(justConfirmed ? t.accent : (cooldownSec > 0 ? t.secondaryInk : t.primaryInk))
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(t.insetSurface, in: Capsule(style: .continuous))
                    .matchedGeometryEffect(id: "kenyalSparkDock", in: dockMorphNS)
                }
                .buttonStyle(QuranLiquidButtonStyle())
            }
        }
    }

    private func launchFlyingSparkAndSend(to peer: FaithCircleMemberRing, preset: FaithCircleNudgePreset) {
        QuranHaptics.selection()
        withAnimation(viscousSpring) {
            isSparkDockExpanded = false
        }
        flyingSparkProgress = 0.0
        flyingSparkTargetID = peer.id
        withAnimation(.easeInOut(duration: 0.42)) {
            flyingSparkProgress = 1.0
        }

        Task {
            try? await Task.sleep(nanoseconds: 410_000_000)
            flyingSparkTargetID = nil
            nodeBounceTargetID = peer.id
            triggerArenaRipple()
            QuranHaptics.success()

            let ok = await manager.sendNudge(to: peer.id, preset: preset)
            try? await Task.sleep(nanoseconds: 180_000_000)
            nodeBounceTargetID = nil

            if ok {
                withAnimation(viscousSpring) {
                    sentSparkConfirmationID = peer.id
                }
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                withAnimation(viscousSpring) {
                    if sentSparkConfirmationID == peer.id {
                        sentSparkConfirmationID = nil
                    }
                }
            }
        }
    }

    // MARK: - HERO 2: Interactive Mac-Dock Wave Scrubbable 30-Juz / Al-Kahf Ribbon

    private func waveScrubbableRibbonCard(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let plan = snap.khatamPlan
        let myID = snap.profile.id

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 3) {
                    ForEach(FaithCircleMissionType.allCases) { mType in
                        let active = (plan?.missionType == mType)
                        let shortLabel: String = (mType == .khatam30Juz) ? "30 Juz" : "Al-Kahf"

                        Button {
                            guard !active else { return }
                            QuranHaptics.selection()
                            inspectedUnitNumber = nil
                            waveNormalizedX = nil
                            Task {
                                await manager.startSharedMission(type: mType, title: mType.title(for: lang))
                            }
                        } label: {
                            Text(shortLabel)
                                .font(.system(size: 12, weight: active ? .semibold : .medium))
                                .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                .padding(.horizontal, 11)
                                .frame(height: 28)
                                .background {
                                    if active {
                                        Capsule(style: .continuous)
                                            .fill(t.elevatedSurface)
                                            .matchedGeometryEffect(id: "waveMissionSwitchPill", in: missionSwitchNS)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2.5)
                .background(t.insetSurface, in: Capsule(style: .continuous))

                if plan != nil {
                    Button {
                        runCascadeAutoSplit(plan: plan)
                    } label: {
                        Text(L.m(lang, en: "Auto-Split", id: "Bagi Rata", nl: "Verdeel", fr: "Répartir", de: "Aufteilen", zh: "均分", ja: "自動割当"))
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.horizontal, 9)
                            .frame(height: 26)
                            .background(t.insetSurface, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(QuranLiquidButtonStyle())
                }

                Spacer()

                if let plan {
                    let pct = Int((plan.overallProgress * 100.0).rounded())
                    Text("\(pct)%")
                        .font(.system(size: 14, weight: .bold).monospacedDigit())
                        .foregroundStyle(t.accent)
                        .contentTransition(.numericText(value: Double(pct)))
                        .animation(viscousSpring, value: pct)
                }
            }

            if let plan {
                let inspected = resolvedInspectedUnit(in: plan, myID: myID)
                let count = max(1, plan.units.count)

                // Continuous Wave Magnification Bars
                GeometryReader { geo in
                    let totalW = max(1, geo.size.width)
                    let barSpacing: CGFloat = count > 10 ? 3.0 : 6.0

                    HStack(alignment: .bottom, spacing: barSpacing) {
                        ForEach(Array(plan.units.enumerated()), id: \.element.id) { idx, unit in
                            let isSelected = (unit.unitNumber == inspected?.unitNumber)
                            let isCascading = (cascadeHighlightUnit == unit.unitNumber)
                            let isMine = (unit.claimedByID == myID)
                            let barHeight = waveBarHeight(
                                index: idx,
                                count: count,
                                isSelected: isSelected,
                                isCascading: isCascading
                            )
                            let barColor: Color = {
                                if isCascading || unit.isCompleted { return t.accent }
                                if isMine { return t.accent.opacity(0.58) }
                                if unit.claimedByID != nil { return t.primaryInk.opacity(0.28) }
                                return t.insetSurface
                            }()

                            Capsule(style: .continuous)
                                .fill(barColor)
                                .frame(maxWidth: .infinity)
                                .frame(height: barHeight)
                                .overlay {
                                    if isSelected {
                                        Capsule(style: .continuous)
                                            .strokeBorder(t.accent, lineWidth: 1.3)
                                    }
                                }
                                .animation(.interactiveSpring(response: 0.20, dampingFraction: 0.72), value: barHeight)
                                .onTapGesture {
                                    QuranHaptics.selection()
                                    withAnimation(viscousSpring) {
                                        inspectedUnitNumber = unit.unitNumber
                                        waveNormalizedX = nil
                                    }
                                }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 3)
                            .onChanged { val in
                                let norm = min(1.0, max(0.0, val.location.x / totalW))
                                waveNormalizedX = norm
                                let idx = min(count - 1, max(0, Int(norm * CGFloat(count))))
                                let nextNum = plan.units[idx].unitNumber
                                if inspectedUnitNumber != nextNum {
                                    QuranHaptics.selection()
                                    inspectedUnitNumber = nextNum
                                }
                            }
                            .onEnded { _ in
                                withAnimation(.interpolatingSpring(mass: 0.4, stiffness: 280, damping: 16)) {
                                    waveNormalizedX = nil
                                }
                            }
                    )
                }
                .frame(height: 44)

                // Morphing Action Inspector Footer
                if let unit = inspected {
                    let isMine = (unit.claimedByID == myID)
                    let claimedOther = (unit.claimedByID != nil && !isMine)
                    let unitTitle = plan.missionType == .khatam30Juz
                        ? "Juz \(unit.unitNumber)"
                        : L.m(lang, en: "Part \(unit.unitNumber)", id: "Bagian \(unit.unitNumber)", nl: "Deel \(unit.unitNumber)", fr: "Partie \(unit.unitNumber)", de: "Teil \(unit.unitNumber)", zh: "第\(unit.unitNumber)部分", ja: "パート\(unit.unitNumber)")
                    let ownerSuffix = isMine
                        ? L.m(lang, en: "Yours", id: "Bagianmu", nl: "Jouw deel", fr: "Votre part", de: "Dein Teil", zh: "已认领", ja: "担当中")
                        : (unit.claimedByName ?? L.m(lang, en: "Open", id: "Kosong", nl: "Vrij", fr: "Libre", de: "Frei", zh: "空闲", ja: "空き"))

                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(unitTitle) · \(ownerSuffix)")
                                .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                                .contentTransition(.numericText())

                            Text("\(L.pageShort(lang)) \(unit.startPage)–\(unit.endPage) · \(unit.pagesReadCount)/\(unit.totalPages) \(L.pagesFull(lang).lowercased())")
                                .font(.system(size: 11.5, weight: .regular).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                                .contentTransition(.numericText())
                        }

                        Spacer(minLength: 6)

                        if isMine {
                            Button {
                                QuranHaptics.selection()
                                Task { await manager.toggleClaimKhatamUnit(unit.unitNumber) }
                            } label: {
                                Text(L.m(lang, en: "Drop", id: "Lepas", nl: "Los", fr: "Retirer", de: "Lösen", zh: "取消", ja: "解除"))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(t.secondaryInk)
                                    .padding(.horizontal, 10)
                                    .frame(height: 30)
                                    .background(t.insetSurface, in: Capsule(style: .continuous))
                            }
                            .buttonStyle(QuranLiquidButtonStyle())

                            Button {
                                QuranHaptics.selection()
                                openMushafPage(min(unit.endPage, unit.startPage + unit.pagesReadCount))
                            } label: {
                                Text(L.m(lang, en: "Read", id: "Baca", nl: "Lees", fr: "Lire", de: "Lesen", zh: "去读", ja: "読む"))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.primaryButtonLabel)
                                    .padding(.horizontal, 13)
                                    .frame(height: 30)
                                    .background(t.accent, in: Capsule(style: .continuous))
                            }
                            .buttonStyle(QuranLiquidButtonStyle())
                        } else if !claimedOther {
                            Button {
                                QuranHaptics.selection()
                                Task {
                                    await manager.toggleClaimKhatamUnit(unit.unitNumber)
                                    QuranHaptics.success()
                                }
                            } label: {
                                Text(L.m(lang, en: "Claim", id: "Ambil", nl: "Claim", fr: "Prendre", de: "Wählen", zh: "认领", ja: "担当する"))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .padding(.horizontal, 13)
                                    .frame(height: 30)
                                    .background(t.accent.opacity(0.13), in: Capsule(style: .continuous))
                            }
                            .buttonStyle(QuranLiquidButtonStyle())
                        }
                    }
                }
            } else {
                Button {
                    QuranHaptics.selection()
                    Task {
                        let mType = FaithCircleMissionType.khatam30Juz
                        await manager.startSharedMission(type: mType, title: mType.title(for: lang))
                        QuranHaptics.success()
                    }
                } label: {
                    Text(L.m(lang, en: "Start 30-Juz Quest", id: "Mulai Khatam 30 Juz", nl: "Start 30-Juz", fr: "Démarrer 30 Juz", de: "30-Juz starten", zh: "开启 30 卷共读", ja: "30ジュズを開始"))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(t.accent.opacity(0.11), in: Capsule(style: .continuous))
                }
                .buttonStyle(QuranLiquidButtonStyle())
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 24)
    }

    private func waveBarHeight(index: Int, count: Int, isSelected: Bool, isCascading: Bool) -> CGFloat {
        if isCascading { return 41 }
        if let norm = waveNormalizedX, count > 1 {
            let centerPos = norm * CGFloat(count - 1)
            let dist = abs(CGFloat(index) - centerPos)
            if dist < 2.6 {
                let factor = cos((dist / 2.6) * (.pi * 0.5))
                return 21.0 + 21.0 * factor
            }
            return 21.0
        }
        return isSelected ? 36.0 : 22.0
    }

    private func runCascadeAutoSplit(plan: FaithCircleKhatamPlan?) {
        guard let plan else { return }
        QuranHaptics.selection()
        Task {
            await manager.autoAssignKhatamUnits()
            for u in plan.units.prefix(12) {
                cascadeHighlightUnit = u.unitNumber
                try? await Task.sleep(nanoseconds: 22_000_000)
            }
            cascadeHighlightUnit = nil
            QuranHaptics.success()
        }
    }

    private func resolvedInspectedUnit(in plan: FaithCircleKhatamPlan, myID: UUID) -> FaithCircleKhatamUnit? {
        if let num = inspectedUnitNumber, let hit = plan.units.first(where: { $0.unitNumber == num }) {
            return hit
        }
        if let mine = plan.units.first(where: { $0.claimedByID == myID && !$0.isCompleted })
            ?? plan.units.first(where: { $0.claimedByID == myID }) {
            return mine
        }
        return plan.units.first(where: { !$0.isCompleted }) ?? plan.units.first
    }

    // MARK: - HERO 3: Shared Verse Card

    private func sharedVerseCard(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let ayahs = snap.recentSharedAyahs.isEmpty
            ? (snap.latestSharedAyah.map { [$0] } ?? [])
            : snap.recentSharedAyahs
        let safeIdx = ayahs.isEmpty ? 0 : min(ayahs.count - 1, max(0, verseCarouselIndex))
        let activeAyah = ayahs.isEmpty ? nil : ayahs[safeIdx]

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Text(L.m(lang, en: "Shared Verse", id: "Ayat Pilihan", nl: "Gedeeld vers", fr: "Verset partagé", de: "Geteilter Vers", zh: "共鸣经文", ja: "共有された節"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                Spacer()

                if ayahs.count > 1 {
                    HStack(spacing: 5) {
                        ForEach(0..<min(5, ayahs.count), id: \.self) { idx in
                            Button {
                                QuranHaptics.selection()
                                withAnimation(viscousSpring) {
                                    verseCarouselIndex = idx
                                }
                            } label: {
                                Capsule(style: .continuous)
                                    .fill(idx == safeIdx ? t.accent : t.insetSurface)
                                    .frame(width: idx == safeIdx ? 14 : 6, height: 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else if let tag = activeAyah?.reflectionTag {
                    Text(tag.title(for: lang))
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                }
            }

            if let shared = activeAyah {
                let surahObj = repository.surah(shared.surahNumber)
                let ayahObj = repository.ayah(surah: shared.surahNumber, ayah: shared.ayahNumber)
                let surahTitle = surahObj?.displayTitle(for: lang, translationOnly: store.isTranslationOnlyActive)
                    ?? "Surah \(shared.surahNumber)"

                Button {
                    QuranHaptics.selection()
                    store.openSurah(shared.surahNumber, ayah: shared.ayahNumber, page: ayahObj?.page)
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top, spacing: 10) {
                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                .fill(t.accent.opacity(0.75))
                                .frame(width: 2.5)
                                .padding(.vertical, 2)

                            VStack(alignment: .leading, spacing: 8) {
                                if let arabic = ayahObj?.arabic, !arabic.isEmpty, !store.isTranslationOnlyActive {
                                    QuranArabicText(
                                        text: arabic + " " + (ayahObj?.ornateMarker ?? ""),
                                        font: store.arabicFontChoice.swiftUIFont(size: 20),
                                        color: t.primaryInk,
                                        lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 5),
                                        lineLimit: 3
                                    )
                                }

                                if let translation = ayahObj?.translation(for: lang), !translation.isEmpty {
                                    Text(translation)
                                        .font(.system(size: 13, weight: .regular))
                                        .foregroundStyle(t.secondaryInk)
                                        .lineSpacing(2.5)
                                        .lineLimit(3)
                                        .multilineTextAlignment(.leading)
                                }
                            }
                        }

                        Divider().overlay(t.hairline)

                        HStack {
                            Text("\(surahTitle) · \(shared.surahNumber):\(shared.ayahNumber)")
                                .font(.system(size: 12.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.primaryInk)

                            Spacer()

                            Text(shared.senderName)
                                .font(.system(size: 12, weight: .regular))
                                .foregroundStyle(t.secondaryInk)

                            QuranRoundedIcon(glyph: .chevronRight, size: 10.5)
                                .foregroundStyle(t.secondaryInk.opacity(0.65))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(QuranElasticCardButtonStyle())
                .id(shared.id)
                .transition(AnyTransition(.blurReplace))
            } else {
                Text(
                    L.m(
                        lang,
                        en: "Tap ••• on any verse while reading to pin it here and on your Widget.",
                        id: "Ketuk ••• pada ayat saat membaca untuk menyematkannya di sini & di Widget.",
                        nl: "Tik op ••• bij een vers om het hier en op je Widget te tonen.",
                        fr: "Touchez ••• sur un verset pour l’épingler ici et sur le Widget.",
                        de: "Tippe beim Lesen auf •••, um einen Vers hier und im Widget anzupinnen.",
                        zh: "阅读时点击经文的 ••• 即可固定在此处与小组件。",
                        ja: "読書中に節の ••• をタップするとこことウィジェットに表示されます。"
                    )
                )
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .lineSpacing(2)
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 24)
    }

    // MARK: - HERO 4: Inline Morphing Manual Prayer Composer & Heartbeat-Bloom "Hold for Aamiin"

    private func manualPrayersCard(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let myRequest = snap.prayerRequests.first(where: { $0.userID == snap.profile.id })

        return VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .center) {
                Text(L.m(lang, en: "Prayers", id: "Doa", nl: "Gebeden", fr: "Invocations", de: "Bittgebete", zh: "祈祷", ja: "ドゥアー"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                Spacer()

                if !isComposingPrayer {
                    Button {
                        QuranHaptics.selection()
                        manualPrayerDraft = myRequest?.displayBody(for: lang) ?? ""
                        withAnimation(.interpolatingSpring(mass: 0.42, stiffness: 330, damping: 17)) {
                            isComposingPrayer = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                            isPrayerFieldFocused = true
                        }
                    } label: {
                        Text(
                            myRequest == nil
                                ? L.m(lang, en: "+ Write", id: "+ Tulis Doa", nl: "+ Schrijf", fr: "+ Écrire", de: "+ Schreiben", zh: "+ 写下心愿", ja: "+ 書く")
                                : L.m(lang, en: "Edit", id: "Ubah", nl: "Wijzig", fr: "Modifier", de: "Ändern", zh: "修改", ja: "編集")
                        )
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 11)
                        .frame(height: 28)
                        .background(t.accent.opacity(0.12), in: Capsule(style: .continuous))
                        .matchedGeometryEffect(id: "manualPrayerMorphContainer", in: prayerComposerNS)
                    }
                    .buttonStyle(QuranLiquidButtonStyle())
                }
            }

            if isComposingPrayer {
                VStack(alignment: .leading, spacing: 10) {
                    TextField(
                        L.m(
                            lang,
                            en: "Write a prayer for your circle to say Aamiin to...",
                            id: "Tulis doa yang ingin diaminkan bersama...",
                            nl: "Schrijf een gebed voor je Circle...",
                            fr: "Écrivez une invocation pour votre Cercle...",
                            de: "Schreibe ein Bittgebet für deinen Kreis...",
                            zh: "写下希望圈友共同阿敏的祈祷…",
                            ja: "みんなにアーミーンしてほしい祈りを書く..."
                        ),
                        text: Binding(
                            get: { manualPrayerDraft },
                            set: { next in
                                manualPrayerDraft = String(next.prefix(160))
                            }
                        ),
                        axis: .vertical
                    )
                    .font(.system(size: 13.5, weight: .regular))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(2...5)
                    .focused($isPrayerFieldFocused)

                    HStack(spacing: 8) {
                        Text("\(manualPrayerDraft.count)/160")
                            .font(.system(size: 11, weight: .regular).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)

                        if myRequest != nil {
                            Button {
                                QuranHaptics.light()
                                isPrayerFieldFocused = false
                                withAnimation(viscousSpring) {
                                    isComposingPrayer = false
                                }
                                Task { await manager.removeMyPrayerRequest() }
                            } label: {
                                Text(L.m(lang, en: "Remove", id: "Hapus", nl: "Wis", fr: "Supprimer", de: "Löschen", zh: "删除", ja: "削除"))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Color.red)
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer()

                        Button {
                            QuranHaptics.light()
                            isPrayerFieldFocused = false
                            withAnimation(viscousSpring) {
                                isComposingPrayer = false
                            }
                        } label: {
                            Text(L.m(lang, en: "Cancel", id: "Batal", nl: "Annuleer", fr: "Annuler", de: "Abbrechen", zh: "取消", ja: "キャンセル"))
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.horizontal, 11)
                                .frame(height: 30)
                                .background(t.elevatedSurface, in: Capsule(style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            let clean = manualPrayerDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !clean.isEmpty else { return }
                            QuranHaptics.selection()
                            isPrayerFieldFocused = false
                            withAnimation(viscousSpring) {
                                isComposingPrayer = false
                            }
                            Task {
                                await manager.setMyPrayerRequest(customText: clean)
                                QuranHaptics.success()
                            }
                        } label: {
                            Text(L.m(lang, en: "Share", id: "Kirim", nl: "Deel", fr: "Publier", de: "Teilen", zh: "发布", ja: "投稿"))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.primaryButtonLabel)
                                .padding(.horizontal, 14)
                                .frame(height: 30)
                                .background(
                                    manualPrayerDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                        ? t.accent.opacity(0.4)
                                        : t.accent,
                                    in: Capsule(style: .continuous)
                                )
                        }
                        .buttonStyle(QuranLiquidButtonStyle())
                        .disabled(manualPrayerDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .padding(13)
                .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .matchedGeometryEffect(id: "manualPrayerMorphContainer", in: prayerComposerNS)
            }

            if snap.prayerRequests.isEmpty && !isComposingPrayer {
                Button {
                    QuranHaptics.selection()
                    manualPrayerDraft = ""
                    withAnimation(viscousSpring) {
                        isComposingPrayer = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                        isPrayerFieldFocused = true
                    }
                } label: {
                    Text(
                        L.m(
                            lang,
                            en: "Write your own prayer — friends hold 0.8s to send a heartbeat Aamiin.",
                            id: "Tulis doamu sendiri — teman menahan 0,8 dtk untuk kirim getaran Aamiin.",
                            nl: "Schrijf je eigen gebed — vrienden houden 0,8s vast voor Aamiin.",
                            fr: "Écrivez votre propre invocation — maintenez 0,8 s pour Aamiin.",
                            de: "Schreibe dein eigenes Gebet — 0,8 s halten für Aamiin.",
                            zh: "写下你的祈祷，好友长按 0.8 秒送出心跳阿敏。",
                            ja: "自由に祈りを書いて、0.8秒長押しでアーミーンを送り合えます。"
                        )
                    )
                    .font(.system(size: 12.5))
                    .foregroundStyle(t.secondaryInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            } else if !snap.prayerRequests.isEmpty {
                VStack(spacing: 12) {
                    ForEach(Array(snap.prayerRequests.enumerated()), id: \.element.id) { index, req in
                        if index > 0 {
                            Divider().overlay(t.hairline)
                        }

                        let isMine = (req.userID == snap.profile.id)
                        VStack(alignment: .leading, spacing: 9) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(
                                    isMine
                                        ? L.m(lang, en: "You", id: "Kamu", nl: "Jij", fr: "Vous", de: "Du", zh: "我", ja: "自分")
                                        : req.userName
                                )
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(isMine ? t.accent : t.primaryInk)

                                Spacer(minLength: 8)
                            }

                            Text(req.displayBody(for: lang))
                                .font(.system(size: 13.5, weight: .regular))
                                .foregroundStyle(t.primaryInk)
                                .lineSpacing(2.5)
                                .fixedSize(horizontal: false, vertical: true)

                            FaithCircleHoldAamiinButton(
                                hasSaidAamiin: req.hasCurrentUserSaidAamiin,
                                aamiinCount: req.aamiinCount,
                                tokens: t,
                                lang: lang
                            ) {
                                await manager.sayAamiin(to: req.id)
                            }
                        }
                    }
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 24)
    }

    private func openMushafPage(_ page: Int) {
        let clamped = max(1, min(604, page))
        let pageData = repository.pageData(clamped)
        let firstSegment = pageData?.segments.first
        let surahNum = firstSegment?.surahNumber ?? 1
        let ayahNum = firstSegment?.ayahs.first?.number ?? 1
        store.openSurah(surahNum, ayah: ayahNum, page: clamped)
    }
}

// MARK: - 2. Heartbeat-Synchronized + Bloom Ring 0.8s "Hold for Aamiin" Capsule

struct FaithCircleHoldAamiinButton: View {
    let hasSaidAamiin: Bool
    let aamiinCount: Int
    let tokens: QuranThemeTokens
    let lang: AppLanguage
    let onCompleteAamiin: () async -> Void

    @State private var isPressing: Bool = false
    @State private var holdProgress: CGFloat = 0.0
    @State private var pulseScale: CGFloat = 1.0
    @State private var bloomScale: CGFloat = 0.9
    @State private var bloomOpacity: Double = 0.0
    @State private var holdTask: Task<Void, Never>? = nil
    @State private var beatTask: Task<Void, Never>? = nil

    private let holdDurationSeconds: Double = 0.80

    var body: some View {
        GeometryReader { geo in
            let fullWidth = geo.size.width
            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(hasSaidAamiin ? tokens.accent.opacity(0.12) : tokens.insetSurface)

                if !hasSaidAamiin && holdProgress > 0 {
                    Capsule(style: .continuous)
                        .fill(tokens.accent.opacity(0.26))
                        .frame(width: max(0, fullWidth * holdProgress))
                }

                HStack(spacing: 6) {
                    if hasSaidAamiin {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(tokens.accent)
                            .transition(.scale.combined(with: .opacity))
                    }

                    Text(buttonLabel)
                        .font(.system(size: 12.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(hasSaidAamiin ? tokens.accent : tokens.primaryInk)
                        .contentTransition(.numericText())
                }
                .frame(maxWidth: .infinity)
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(tokens.accent.opacity(bloomOpacity), lineWidth: 2.0)
                    .scaleEffect(bloomScale)
                    .allowsHitTesting(false)
            }
            .scaleEffect(pulseScale)
            .contentShape(Capsule(style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !hasSaidAamiin, !isPressing else { return }
                        beginHold()
                    }
                    .onEnded { _ in
                        guard isPressing else { return }
                        cancelHoldIfIncomplete()
                    }
            )
        }
        .frame(height: 36)
    }

    private var buttonLabel: String {
        let countSuffix = aamiinCount > 0 ? " · \(aamiinCount)" : ""
        if hasSaidAamiin {
            return "Aamiin\(countSuffix)"
        }
        if isPressing {
            return "Aamiin..."
        }
        return L.m(
            lang,
            en: "Hold for Aamiin\(countSuffix)",
            id: "Tahan untuk Aamiin\(countSuffix)",
            nl: "Houd vast voor Aamiin\(countSuffix)",
            fr: "Maintenir pour Aamiin\(countSuffix)",
            de: "Halten für Aamiin\(countSuffix)",
            zh: "长按送出阿敏\(countSuffix)",
            ja: "長押しでアーミーン\(countSuffix)"
        )
    }

    @MainActor
    private func beginHold() {
        isPressing = true
        holdProgress = 0.0
        FaithCircleHeartbeatHaptics.shared.startHoldHeartbeat()
        withAnimation(.linear(duration: holdDurationSeconds)) {
            holdProgress = 1.0
        }

        beatTask?.cancel()
        beatTask = Task { @MainActor in
            withAnimation(.interpolatingSpring(mass: 0.32, stiffness: 420, damping: 12)) {
                pulseScale = 0.975
            }
            try? await Task.sleep(nanoseconds: 140_000_000)
            guard !Task.isCancelled, isPressing else { return }
            withAnimation(.interpolatingSpring(mass: 0.30, stiffness: 460, damping: 10)) {
                pulseScale = 1.024
            }
            try? await Task.sleep(nanoseconds: 160_000_000)
            guard !Task.isCancelled, isPressing else { return }
            withAnimation(.easeOut(duration: 0.14)) {
                pulseScale = 0.99
            }
            try? await Task.sleep(nanoseconds: 220_000_000)
            guard !Task.isCancelled, isPressing else { return }
            withAnimation(.interpolatingSpring(mass: 0.30, stiffness: 480, damping: 10)) {
                pulseScale = 1.032
            }
        }

        holdTask?.cancel()
        holdTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(holdDurationSeconds * 1_000_000_000))
            guard !Task.isCancelled, isPressing else { return }
            isPressing = false
            beatTask?.cancel()
            FaithCircleHeartbeatHaptics.shared.playAamiinCompletionBloom()

            bloomScale = 0.98
            bloomOpacity = 0.55
            withAnimation(.easeOut(duration: 0.48)) {
                bloomScale = 1.14
                bloomOpacity = 0.0
            }
            withAnimation(.interpolatingSpring(mass: 0.38, stiffness: 320, damping: 15)) {
                pulseScale = 1.0
            }
            await onCompleteAamiin()
        }
    }

    @MainActor
    private func cancelHoldIfIncomplete() {
        holdTask?.cancel()
        holdTask = nil
        beatTask?.cancel()
        beatTask = nil
        isPressing = false
        FaithCircleHeartbeatHaptics.shared.stopHoldHeartbeat()
        withAnimation(.spring(response: 0.30, dampingFraction: 0.82)) {
            holdProgress = 0.0
            pulseScale = 1.0
        }
    }
}

// MARK: - 3. Full-Page Native Reading Portions Grid (`FaithCircleSubroute.portions`)

struct FaithCirclePortionsPageView: View {
    @ObservedObject var manager: FaithCircleManager
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Namespace private var missionSegmentNS

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let plan = manager.snapshot.khatamPlan
        let myID = manager.snapshot.profile.id

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 4) {
                        ForEach(FaithCircleMissionType.allCases) { mType in
                            let active = (plan?.missionType == mType)
                            Button {
                                guard !active else { return }
                                QuranHaptics.selection()
                                Task {
                                    await manager.startSharedMission(type: mType, title: mType.title(for: lang))
                                }
                            } label: {
                                Text(mType.title(for: lang))
                                    .font(.system(size: 13, weight: active ? .semibold : .medium))
                                    .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 34)
                                    .background {
                                        if active {
                                            Capsule(style: .continuous)
                                                .fill(t.elevatedSurface)
                                                .matchedGeometryEffect(id: "faithCircleMissionSegment", in: missionSegmentNS)
                                        }
                                    }
                                    .contentShape(Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3.5)
                    .background(t.insetSurface, in: Capsule(style: .continuous))

                    if let plan {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            ForEach(plan.units) { unit in
                                khatamUnitCell(unit: unit, plan: plan, myID: myID, tokens: t, lang: lang)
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

            FaithCircleSubpageHeader(
                title: L.m(lang, en: "Portions", id: "Bagian Bacaan", nl: "Delen", fr: "Portions", de: "Abschnitte", zh: "分段认领", ja: "読書分担"),
                tokens: t,
                lang: lang,
                onBack: { dismiss() }
            ) {
                if plan != nil {
                    Button {
                        QuranHaptics.selection()
                        Task {
                            await manager.autoAssignKhatamUnits()
                            QuranHaptics.success()
                        }
                    } label: {
                        Text(L.m(lang, en: "Auto-Split", id: "Bagi Rata", nl: "Verdeel", fr: "Répartir", de: "Aufteilen", zh: "自动均分", ja: "自動割当"))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(t.accent)
                            .padding(.horizontal, 14)
                            .frame(height: 40)
                            .quranGlassCapsule(interactive: true)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private func khatamUnitCell(
        unit: FaithCircleKhatamUnit,
        plan: FaithCircleKhatamPlan,
        myID: UUID,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let isMine = (unit.claimedByID == myID)
        let isClaimedByOther = (unit.claimedByID != nil && !isMine)
        let title = plan.missionType == .khatam30Juz
            ? "Juz \(unit.unitNumber)"
            : L.m(lang, en: "Part \(unit.unitNumber)", id: "Bagian \(unit.unitNumber)", nl: "Deel \(unit.unitNumber)", fr: "Partie \(unit.unitNumber)", de: "Teil \(unit.unitNumber)", zh: "第 \(unit.unitNumber) 部分", ja: "パート \(unit.unitNumber)")
        let claimerText: String = isMine
            ? L.m(lang, en: "Yours", id: "Bagianmu", nl: "Jouw deel", fr: "Votre part", de: "Dein Teil", zh: "已认领", ja: "担当中")
            : (unit.claimedByName ?? L.m(lang, en: "Tap to claim", id: "Ketuk untuk ambil", nl: "Tik", fr: "Choisir", de: "Wählen", zh: "轻点认领", ja: "タップで選択"))
        let claimerColor: Color = isMine ? t.accent : (isClaimedByOther ? t.primaryInk : t.secondaryInk)

        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                Spacer()

                if unit.isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(t.accent)
                } else if isMine {
                    Button {
                        QuranHaptics.selection()
                        openMushafPage(min(unit.endPage, unit.startPage + unit.pagesReadCount))
                    } label: {
                        Text(L.m(lang, en: "Read", id: "Baca", nl: "Lees", fr: "Lire", de: "Lesen", zh: "阅读", ja: "読む"))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("\(L.pageShort(lang)) \(unit.startPage)–\(unit.endPage) · \(unit.pagesReadCount)/\(unit.totalPages)")
                .font(.system(size: 11.5, weight: .regular).monospacedDigit())
                .foregroundStyle(t.secondaryInk)

            Text(claimerText)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(claimerColor)
                .lineLimit(1)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .quranEditorialSurface(cornerRadius: 16)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isMine ? t.accent.opacity(0.42) : Color.clear, lineWidth: 1.1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onTapGesture {
            guard !isClaimedByOther else {
                QuranHaptics.light()
                return
            }
            QuranHaptics.selection()
            Task {
                await manager.toggleClaimKhatamUnit(unit.unitNumber)
            }
        }
    }

    private func openMushafPage(_ page: Int) {
        let clamped = max(1, min(604, page))
        let pageData = repository.pageData(clamped)
        let firstSegment = pageData?.segments.first
        let surahNum = firstSegment?.surahNumber ?? 1
        let ayahNum = firstSegment?.ayahs.first?.number ?? 1
        store.openSurah(surahNum, ayah: ayahNum, page: clamped)
    }
}

// MARK: - 4. Handle-Free Native `.quranDrawer` Sheets (Share Ayah from Mushaf & Deep-Link Join)

struct FaithCircleJoinConfirmationSheet: View {
    @ObservedObject var manager: FaithCircleManager
    let defaultDisplayName: String
    let lang: AppLanguage

    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    @State private var code: String = ""
    @State private var displayName: String = ""

    var body: some View {
        let t = theme.tokens

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: L.m(lang, en: "Join Circle", id: "Gabung Circle", nl: "Neem deel", fr: "Rejoindre", de: "Beitreten", zh: "加入共修", ja: "サークルに参加"),
                onClose: { dismiss() }
            ) {
                EmptyView()
            }
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                TextField(
                    L.m(lang, en: "Your name", id: "Nama panggilanmu", nl: "Jouw naam", fr: "Votre prénom", de: "Dein Name", zh: "你的称呼", ja: "名前"),
                    text: $displayName
                )
                .font(.system(size: 14.5, weight: .medium))
                .foregroundStyle(t.primaryInk)
                .padding(.horizontal, 13)
                .frame(height: 44)
                .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))

                HStack(spacing: 10) {
                    FaithCircleSixBoxCodeInput(code: $code, tokens: t)

                    PasteButton(payloadType: String.self) { strings in
                        if let joined = strings.first, let extracted = CircleConfig.extractInviteCode(from: joined) {
                            Task { @MainActor in
                                code = extracted
                                QuranHaptics.success()
                            }
                        }
                    }
                    .labelStyle(.iconOnly)
                    .tint(t.accent)
                }

                if let err = manager.lastErrorMessage {
                    Text(err)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.red)
                }

                Button {
                    QuranHaptics.selection()
                    let cleanName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                    Task {
                        let ok = await manager.joinCircle(
                            code: code,
                            displayName: cleanName.isEmpty ? "Sahabat" : cleanName
                        )
                        if ok {
                            QuranHaptics.success()
                            dismiss()
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        if manager.isSyncing {
                            ProgressView().tint(t.primaryButtonLabel)
                        }
                        Text(L.m(lang, en: "Join Circle", id: "Masuk Circle", nl: "Neem deel", fr: "Rejoindre", de: "Beitreten", zh: "确认加入", ja: "参加する"))
                            .font(.system(size: 14.5, weight: .semibold))
                    }
                    .foregroundStyle(t.primaryButtonLabel)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(code.count == 6 ? t.accent : t.accent.opacity(0.4), in: Capsule(style: .continuous))
                }
                .buttonStyle(QuranLiquidButtonStyle())
                .disabled(code.count < 6 || manager.isSyncing)
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 12)
            .onAppear {
                code = manager.pendingJoinInviteCode ?? ""
                displayName = defaultDisplayName.isEmpty ? manager.snapshot.profile.displayName : defaultDisplayName
            }
        }
    }
}

struct FaithCircleShareAyahSheet: View {
    @ObservedObject var manager: FaithCircleManager
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    let surahNumber: Int
    let ayahNumber: Int

    @State private var selectedTag: FaithCircleReflectionTag? = .calming
    @State private var isSharing: Bool = false

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let surahObj = repository.surah(surahNumber)
        let ayahObj = repository.ayah(surah: surahNumber, ayah: ayahNumber)
        let surahTitle = surahObj?.displayTitle(for: lang, translationOnly: store.isTranslationOnlyActive) ?? "Surah \(surahNumber)"

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: "\(surahTitle) · \(surahNumber):\(ayahNumber)",
                onClose: { dismiss() }
            ) {
                EmptyView()
            }
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 10) {
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(t.accent.opacity(0.75))
                        .frame(width: 2.5)
                        .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 6) {
                        if let arabic = ayahObj?.arabic, !store.isTranslationOnlyActive {
                            QuranArabicText(
                                text: arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: 20),
                                color: t.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 5),
                                lineLimit: 2
                            )
                        }

                        if let tr = ayahObj?.translation(for: lang) {
                            Text(tr)
                                .font(.system(size: 12.5))
                                .foregroundStyle(t.secondaryInk)
                                .lineSpacing(2)
                                .lineLimit(2)
                        }
                    }
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .quranEditorialSurface(cornerRadius: 16)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(FaithCircleReflectionTag.allCases) { tag in
                            let active = (selectedTag == tag)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                                    selectedTag = active ? nil : tag
                                }
                            } label: {
                                Text(tag.title(for: lang))
                                    .font(.system(size: 12.5, weight: active ? .semibold : .regular))
                                    .foregroundStyle(active ? t.accent : t.secondaryInk)
                                    .padding(.horizontal, 12)
                                    .frame(height: 32)
                                    .background(
                                        active ? t.accent.opacity(0.13) : t.insetSurface,
                                        in: Capsule(style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Button {
                    guard !isSharing else { return }
                    isSharing = true
                    QuranHaptics.selection()
                    Task {
                        let ok = await manager.shareAyah(
                            surahNumber: surahNumber,
                            ayahNumber: ayahNumber,
                            tag: selectedTag
                        )
                        isSharing = false
                        if ok {
                            QuranHaptics.success()
                            store.showToast(
                                L.m(
                                    lang,
                                    en: "Pinned to Circle & Widget",
                                    id: "Ditampilkan di Circle & Widget",
                                    nl: "Gedeeld met Circle & Widget",
                                    fr: "Épinglé au Cercle & Widget",
                                    de: "Im Kreis & Widget angepinnt",
                                    zh: "已同步至共修圈与小组件",
                                    ja: "サークルとウィジェットに共有しました"
                                )
                            )
                            dismiss()
                        }
                    }
                } label: {
                    Text(
                        L.m(
                            lang,
                            en: "Share to Circle",
                            id: "Bagikan ke Circle",
                            nl: "Deel met Circle",
                            fr: "Partager au Cercle",
                            de: "Im Kreis teilen",
                            zh: "分享至共修圈",
                            ja: "サークルに共有"
                        )
                    )
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(t.primaryButtonLabel)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(t.accent, in: Capsule(style: .continuous))
                }
                .buttonStyle(QuranLiquidButtonStyle())
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 12)
        }
    }
}
