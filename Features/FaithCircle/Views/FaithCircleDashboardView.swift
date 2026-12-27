import SwiftUI
import UIKit

// MARK: - 1. Interactive Native iOS Faith Circle Page (`SettingsSubpage.faithCircle`)

struct FaithCirclePageView: View {
    @ObservedObject var manager: FaithCircleManager
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    var onOpenInvitePage: () -> Void
    var onOpenPortionsPage: () -> Void
    var onOpenPrivacyPage: () -> Void

    @Namespace private var memberStripNS
    @Namespace private var nudgeMorphNS
    @Namespace private var missionSwitchNS

    @State private var focusedMemberID: UUID? = nil
    @State private var ringSquish: CGFloat = 1.0
    @State private var isNudgeBarExpanded: Bool = false
    @State private var sentNudgeConfirmationForID: UUID? = nil
    @State private var scrubbedUnitNumber: Int? = nil
    @State private var verseCarouselIndex: Int = 0
    @State private var showSetPrayerDrawer: Bool = false
    @State private var showLeaveConfirmation: Bool = false

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private let viscousSpring = Animation.interpolatingSpring(mass: 0.44, stiffness: 320, damping: 18)

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let snap = manager.snapshot
        let hasLiveReaders = snap.members.contains(where: \.isReadingQuranNow)

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    if let room = snap.circle {
                        interactiveRingStageCard(room: room, snap: snap, tokens: t, lang: lang)

                        interactiveMushafRibbonCard(snap: snap, tokens: t, lang: lang)

                        interactiveSharedVerseCard(snap: snap, tokens: t, lang: lang)

                        interactivePrayersCard(snap: snap, tokens: t, lang: lang)
                    } else {
                        FaithCircleOnboardingCardView(
                            manager: manager,
                            defaultDisplayName: store.userDisplayName,
                            tokens: t,
                            lang: lang
                        )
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
            .refreshable {
                await manager.refreshSilently()
            }

            FaithCircleSubpageHeader(
                title: snap.circle?.name ?? L.m(lang, en: "Circle", id: "Halaqah", nl: "Kring", fr: "Cercle", de: "Kreis", zh: "共修圈", ja: "サークル"),
                showLiveDot: hasLiveReaders,
                tokens: t,
                lang: lang,
                onBack: { dismiss() }
            ) {
                if let room = snap.circle {
                    HStack(spacing: 8) {
                        Button {
                            QuranHaptics.selection()
                            onOpenInvitePage()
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
                                onOpenInvitePage()
                            } label: {
                                Label(
                                    L.m(lang, en: "Invite Pass (#IMN-\(room.inviteCode))", id: "Kartu Undangan (#IMN-\(room.inviteCode))", nl: "Uitnodiging", fr: "Carte d’invitation", de: "Einladungskarte", zh: "邀请卡", ja: "招待パス"),
                                    systemImage: "qrcode"
                                )
                            }

                            Button {
                                QuranHaptics.selection()
                                onOpenPortionsPage()
                            } label: {
                                Label(
                                    L.m(lang, en: "All Reading Portions", id: "Semua Bagian Bacaan", nl: "Alle delen", fr: "Toutes les portions", de: "Alle Abschnitte", zh: "全部阅读分段", ja: "すべての読書分担"),
                                    systemImage: "book"
                                )
                            }

                            Button {
                                QuranHaptics.selection()
                                onOpenPrivacyPage()
                            } label: {
                                Label(
                                    L.m(lang, en: "Circle & Privacy", id: "Pengaturan & Privasi", nl: "Kring & Privacy", fr: "Confidentialité", de: "Kreis & Datenschutz", zh: "设置与隐私", ja: "設定とプライバシー"),
                                    systemImage: "slider.horizontal.3"
                                )
                            }

                            Divider()

                            Button(role: .destructive) {
                                QuranHaptics.light()
                                showLeaveConfirmation = true
                            } label: {
                                Label(
                                    L.m(lang, en: "Leave Circle", id: "Keluar dari Halaqah", nl: "Verlaat kring", fr: "Quitter le cercle", de: "Kreis verlassen", zh: "退出共修圈", ja: "サークルを退出"),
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
                    }
                }
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .quranDrawer(isPresented: $showSetPrayerDrawer) {
            FaithCircleSetPrayerDrawer(
                manager: manager,
                lang: lang
            )
        }
        .confirmationDialog(
            L.m(lang, en: "Leave this circle?", id: "Keluar dari halaqah ini?", nl: "Kring verlaten?", fr: "Quitter ce cercle ?", de: "Kreis verlassen?", zh: "确认退出当前共修圈？", ja: "このサークルを退出しますか？"),
            isPresented: $showLeaveConfirmation,
            titleVisibility: .visible
        ) {
            Button(L.m(lang, en: "Leave Circle", id: "Keluar dari Halaqah", nl: "Verlaat", fr: "Quitter", de: "Verlassen", zh: "退出", ja: "退出"), role: .destructive) {
                Task {
                    await manager.leaveCircle()
                    QuranHaptics.success()
                }
            }
            Button(L.m(lang, en: "Cancel", id: "Batal", nl: "Annuleer", fr: "Annuler", de: "Abbrechen", zh: "取消", ja: "キャンセル"), role: .cancel) {}
        }
    }

    // MARK: - Hero 1: Interactive Concentric Focus Ring + Finger-Scrubbable Member Strip + Kenyal Morphing Bar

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

    private func interactiveRingStageCard(
        room: FaithCircleRoom,
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let focused = resolvedFocusedMember(in: snap.members)
        let ratio = focused.map { resolvedLiveRatio(for: $0) } ?? 0.0
        let pct = Int((ratio * 100.0).rounded())
        let isFocusedSelf = focused?.isCurrentUser ?? true

        return VStack(spacing: 16) {
            // Top Quiet Status Row
            HStack(alignment: .center) {
                if let reader = snap.members.first(where: \.isReadingQuranNow) {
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
                    Text(L.m(lang, en: "Today", id: "Hari Ini", nl: "Vandaag", fr: "Aujourd’hui", de: "Heute", zh: "今日", ja: "今日"))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                }

                Spacer()

                if manager.isWithinFajrSolidarityWindow || snap.members.contains(where: \.awakeForFajr) {
                    let myAwake = snap.members.first(where: \.isCurrentUser)?.awakeForFajr ?? false
                    let awakeCount = snap.members.filter(\.awakeForFajr).count
                    Button {
                        guard !myAwake else { return }
                        QuranHaptics.success()
                        Task { await manager.checkInAwakeForFajr() }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "sunrise")
                                .font(.system(size: 11, weight: .medium))
                            Text(myAwake ? "Subuh · \(max(1, awakeCount))" : L.m(lang, en: "Fajr", id: "Hadir Subuh", nl: "Fajr", fr: "Fajr", de: "Fajr", zh: "晨礼", ja: "ファジュル"))
                                .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        }
                        .foregroundStyle(myAwake ? t.secondaryInk : t.accent)
                        .padding(.horizontal, 9.5)
                        .frame(height: 25)
                        .background(t.insetSurface, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                } else {
                    Text("\(snap.members.count)/\(room.maxMembers)")
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                }
            }

            // Center Tactile Interactive Focus Ring
            ZStack {
                Circle()
                    .stroke(t.insetSurface, lineWidth: 8.5)
                    .frame(width: 128, height: 128)

                Circle()
                    .trim(from: 0, to: max(0.025, ratio))
                    .stroke(
                        t.accent,
                        style: StrokeStyle(lineWidth: 8.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 128, height: 128)
                    .animation(.interpolatingSpring(mass: 0.52, stiffness: 175, damping: 16.5), value: ratio)

                VStack(spacing: 2) {
                    Text("\(pct)%")
                        .font(.system(size: 27, weight: .bold).monospacedDigit())
                        .tracking(-0.8)
                        .foregroundStyle(t.primaryInk)
                        .contentTransition(.numericText(value: Double(pct)))
                        .animation(viscousSpring, value: pct)

                    if let focused {
                        Text(
                            isFocusedSelf
                                ? L.m(lang, en: "You · \(focused.streakDays)d", id: "Kamu · \(focused.streakDays) hr", nl: "Jij · \(focused.streakDays)d", fr: "Vous · \(focused.streakDays)j", de: "Du · \(focused.streakDays)T", zh: "我 · \(focused.streakDays)天", ja: "自分 · \(focused.streakDays)日")
                                : "\(focused.firstName) · \(focused.streakDays)d"
                        )
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                    }
                }
            }
            .scaleEffect(ringSquish)
            .contentShape(Circle())
            .onTapGesture {
                QuranHaptics.light()
                withAnimation(.interpolatingSpring(mass: 0.34, stiffness: 420, damping: 13)) {
                    ringSquish = 0.94
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
                    withAnimation(.interpolatingSpring(mass: 0.38, stiffness: 300, damping: 14)) {
                        ringSquish = 1.0
                    }
                }
            }

            // Finger-Scrubbable Interactive Member Strip (+ Quick Invite Orb)
            scrubbableMemberStrip(members: snap.members, room: room, focusedID: focused?.id, tokens: t, lang: lang)

            // Context-Aware Interactive Morphing Footer (Live Privacy Pills for Self | Kenyal Nudge Morph for Friend)
            if let focused {
                if focused.isCurrentUser {
                    liveSelfCategoryChips(tokens: t, lang: lang)
                } else {
                    kenyalFriendNudgeBar(peer: focused, tokens: t, lang: lang)
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 22)
    }

    private func scrubbableMemberStrip(
        members: [FaithCircleMemberRing],
        room: FaithCircleRoom,
        focusedID: UUID?,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        HStack(spacing: 6) {
            GeometryReader { geo in
                let totalW = max(1, geo.size.width)
                HStack(spacing: 4) {
                    ForEach(members) { m in
                        let isSelected = (m.id == focusedID)
                        let mRatio = resolvedLiveRatio(for: m)
                        Button {
                            selectMember(m.id)
                        } label: {
                            HStack(spacing: 6) {
                                ZStack {
                                    Circle()
                                        .stroke(t.hairline, lineWidth: 1.8)
                                        .frame(width: 18, height: 18)
                                    Circle()
                                        .trim(from: 0, to: max(0.05, mRatio))
                                        .stroke(m.isReadingQuranNow ? Color.green : t.accent, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                                        .rotationEffect(.degrees(-90))
                                        .frame(width: 18, height: 18)
                                }

                                Text(
                                    m.isCurrentUser
                                        ? L.m(lang, en: "You", id: "Kamu", nl: "Jij", fr: "Vous", de: "Du", zh: "我", ja: "自分")
                                        : m.firstName
                                )
                                .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                                .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk)
                                .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 34)
                            .background {
                                if isSelected {
                                    Capsule(style: .continuous)
                                        .fill(t.elevatedSurface)
                                        .matchedGeometryEffect(id: "faithCircleActiveMemberPill", in: memberStripNS)
                                }
                            }
                            .contentShape(Capsule(style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(t.insetSurface, in: Capsule(style: .continuous))
                .gesture(
                    DragGesture(minimumDistance: 8)
                        .onChanged { val in
                            guard members.count > 1 else { return }
                            let clampedX = min(max(0, val.location.x), totalW - 0.1)
                            let idx = min(members.count - 1, max(0, Int((clampedX / totalW) * CGFloat(members.count))))
                            let targetID = members[idx].id
                            if targetID != focusedID {
                                selectMember(targetID)
                            }
                        }
                )
            }
            .frame(height: 40)

            if members.count < room.maxMembers {
                Button {
                    QuranHaptics.selection()
                    onOpenInvitePage()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .frame(width: 40, height: 40)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(QuranLiquidButtonStyle())
                .accessibilityLabel(L.m(lang, en: "Invite friend", id: "Undang sahabat", nl: "Nodig uit", fr: "Inviter", de: "Einladen", zh: "邀请好友", ja: "仲間を招待"))
            }
        }
    }

    private func selectMember(_ id: UUID) {
        QuranHaptics.selection()
        withAnimation(viscousSpring) {
            focusedMemberID = id
            isNudgeBarExpanded = false
        }
    }

    private func liveSelfCategoryChips(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 6) {
            selfFilterChip(
                title: L.m(lang, en: "Prayers", id: "Sholat", nl: "Gebed", fr: "Prières", de: "Gebet", zh: "礼拜", ja: "礼拝"),
                isOn: manager.privacySettings.includeObligatoryPrayers,
                tokens: t
            ) {
                toggleSelfCategory(\.includeObligatoryPrayers)
            }

            selfFilterChip(
                title: L.m(lang, en: "Qur'an", id: "Tilawah", nl: "Koran", fr: "Coran", de: "Koran", zh: "诵读", ja: "読書"),
                isOn: manager.privacySettings.includeDailyQuran,
                tokens: t
            ) {
                toggleSelfCategory(\.includeDailyQuran)
            }

            selfFilterChip(
                title: L.m(lang, en: "Adhkar", id: "Dzikir", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "赞念", ja: "ズィクル"),
                isOn: manager.privacySettings.includeAdhkar,
                tokens: t
            ) {
                toggleSelfCategory(\.includeAdhkar)
            }

            selfFilterChip(
                title: L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食"),
                isOn: manager.privacySettings.includeSunnahFasting,
                tokens: t
            ) {
                toggleSelfCategory(\.includeSunnahFasting)
            }
        }
    }

    private func toggleSelfCategory(_ keyPath: WritableKeyPath<FaithCirclePrivacySettings, Bool>) {
        let current = manager.privacySettings[keyPath: keyPath]
        if current && manager.privacySettings.enabledCategoriesCount <= 1 {
            QuranHaptics.light()
            return
        }
        QuranHaptics.selection()
        withAnimation(viscousSpring) {
            manager.privacySettings[keyPath: keyPath] = !current
        }
    }

    private func selfFilterChip(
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
                .frame(height: 30)
                .background(
                    isOn ? t.accent.opacity(0.12) : t.insetSurface.opacity(0.75),
                    in: Capsule(style: .continuous)
                )
        }
        .buttonStyle(QuranLiquidButtonStyle())
    }

    private func kenyalFriendNudgeBar(
        peer: FaithCircleMemberRing,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let cooldownSec = manager.remainingNudgeCooldown(for: peer.id)
        let justConfirmed = (sentNudgeConfirmationForID == peer.id)

        return Group {
            if isNudgeBarExpanded {
                HStack(spacing: 6) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(FaithCircleNudgePreset.allCases) { preset in
                                Button {
                                    QuranHaptics.selection()
                                    Task {
                                        let ok = await manager.sendNudge(to: peer.id, preset: preset)
                                        if ok {
                                            QuranHaptics.success()
                                            withAnimation(viscousSpring) {
                                                isNudgeBarExpanded = false
                                                sentNudgeConfirmationForID = peer.id
                                            }
                                            try? await Task.sleep(nanoseconds: 2_000_000_000)
                                            withAnimation(viscousSpring) {
                                                if sentNudgeConfirmationForID == peer.id {
                                                    sentNudgeConfirmationForID = nil
                                                }
                                            }
                                        }
                                    }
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
                            isNudgeBarExpanded = false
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
                .matchedGeometryEffect(id: "kenyalNudgeContainer", in: nudgeMorphNS)
            } else {
                Button {
                    guard cooldownSec == 0 else {
                        QuranHaptics.light()
                        return
                    }
                    QuranHaptics.selection()
                    withAnimation(.interpolatingSpring(mass: 0.42, stiffness: 330, damping: 16)) {
                        isNudgeBarExpanded = true
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: justConfirmed ? "checkmark" : "sparkles")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text(
                            justConfirmed
                                ? L.m(lang, en: "Sent to \(peer.firstName)", id: "Terkirim ke \(peer.firstName)", nl: "Verzonden", fr: "Envoyé", de: "Gesendet", zh: "已发送", ja: "送信しました")
                                : (cooldownSec > 0
                                    ? L.m(lang, en: "Greet \(peer.firstName) (\(max(1, cooldownSec / 60))m)", id: "Sapa \(peer.firstName) (\(max(1, cooldownSec / 60))m)", nl: "Groet (\(max(1, cooldownSec / 60))m)", fr: "Saluer (\(max(1, cooldownSec / 60))m)", de: "Grüßen (\(max(1, cooldownSec / 60))m)", zh: "问候 (\(max(1, cooldownSec / 60))分)", ja: "挨拶 (\(max(1, cooldownSec / 60))分)")
                                    : L.m(lang, en: "Send gentle greeting to \(peer.firstName)", id: "Kirim sapaan lembut ke \(peer.firstName)", nl: "Stuur groet naar \(peer.firstName)", fr: "Saluer \(peer.firstName)", de: "\(peer.firstName) sanft grüßen", zh: "向 \(peer.firstName) 发送问候", ja: "\(peer.firstName)さんに挨拶を送る"))
                        )
                        .font(.system(size: 12.5, weight: .medium))
                        .lineLimit(1)
                    }
                    .foregroundStyle(justConfirmed ? t.accent : (cooldownSec > 0 ? t.secondaryInk : t.primaryInk))
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(t.insetSurface, in: Capsule(style: .continuous))
                    .matchedGeometryEffect(id: "kenyalNudgeContainer", in: nudgeMorphNS)
                }
                .buttonStyle(QuranLiquidButtonStyle())
            }
        }
    }

    // MARK: - Hero 2: Interactive Finger-Scrubbable 30-Juz / Al-Kahf Mushaf Ribbon

    private func interactiveMushafRibbonCard(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let plan = snap.khatamPlan
        let myID = snap.profile.id

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                // Inline Compact Mission Switcher
                HStack(spacing: 3) {
                    ForEach(FaithCircleMissionType.allCases) { mType in
                        let active = (plan?.missionType == mType)
                        let shortLabel: String = (mType == .khatam30Juz)
                            ? "30 Juz"
                            : L.m(lang, en: "Al-Kahf", id: "Al-Kahfi", nl: "Al-Kahf", fr: "Al-Kahf", de: "Al-Kahf", zh: "山洞章", ja: "アル・カフフ")

                        Button {
                            guard !active else { return }
                            QuranHaptics.selection()
                            scrubbedUnitNumber = nil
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
                                            .matchedGeometryEffect(id: "inlineMissionPill", in: missionSwitchNS)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2.5)
                .background(t.insetSurface, in: Capsule(style: .continuous))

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

                // Finger-Scrubbable Segment Bars
                GeometryReader { geo in
                    let totalW = max(1, geo.size.width)
                    let count = max(1, plan.units.count)
                    let barSpacing: CGFloat = count > 10 ? 3.0 : 6.0

                    HStack(alignment: .bottom, spacing: barSpacing) {
                        ForEach(plan.units) { unit in
                            let isSelected = (unit.unitNumber == inspected?.unitNumber)
                            let isMine = (unit.claimedByID == myID)
                            let barColor: Color = {
                                if unit.isCompleted { return t.accent }
                                if isMine { return t.accent.opacity(0.56) }
                                if unit.claimedByID != nil { return t.primaryInk.opacity(0.28) }
                                return t.insetSurface
                            }()

                            Capsule(style: .continuous)
                                .fill(barColor)
                                .frame(maxWidth: .infinity)
                                .frame(height: isSelected ? 36 : 24)
                                .overlay {
                                    if isSelected {
                                        Capsule(style: .continuous)
                                            .strokeBorder(t.accent, lineWidth: 1.3)
                                    }
                                }
                                .animation(.interpolatingSpring(mass: 0.36, stiffness: 360, damping: 16), value: isSelected)
                                .onTapGesture {
                                    QuranHaptics.selection()
                                    withAnimation(viscousSpring) {
                                        scrubbedUnitNumber = unit.unitNumber
                                    }
                                }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 4)
                            .onChanged { val in
                                let clampedX = min(max(0, val.location.x), totalW - 0.1)
                                let idx = min(count - 1, max(0, Int((clampedX / totalW) * CGFloat(count))))
                                let nextNum = plan.units[idx].unitNumber
                                if scrubbedUnitNumber != nextNum {
                                    QuranHaptics.selection()
                                    withAnimation(.interactiveSpring(response: 0.20, dampingFraction: 0.78)) {
                                        scrubbedUnitNumber = nextNum
                                    }
                                }
                            }
                    )
                }
                .frame(height: 38)

                // Live Dynamic Inspector Row for Selected Juz / Portion
                if let unit = inspected {
                    let isMine = (unit.claimedByID == myID)
                    let claimedOther = (unit.claimedByID != nil && !isMine)
                    let unitTitle = plan.missionType == .khatam30Juz
                        ? "Juz \(unit.unitNumber)"
                        : L.m(lang, en: "Part \(unit.unitNumber)", id: "Bagian \(unit.unitNumber)", nl: "Deel \(unit.unitNumber)", fr: "Partie \(unit.unitNumber)", de: "Teil \(unit.unitNumber)", zh: "第\(unit.unitNumber)部分", ja: "パート\(unit.unitNumber)")
                    let ownerSuffix = isMine
                        ? L.m(lang, en: "Yours", id: "Bagianmu", nl: "Jouw deel", fr: "Votre part", de: "Dein Teil", zh: "你的认领", ja: "担当中")
                        : (unit.claimedByName ?? L.m(lang, en: "Open", id: "Kosong", nl: "Vrij", fr: "Libre", de: "Frei", zh: "待认领", ja: "空き"))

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
                    Text(L.m(lang, en: "Start 30-Juz Reading Ribbon", id: "Mulai Pita Khatam 30 Juz", nl: "Start 30-Juz Khatam", fr: "Démarrer Khatam 30 Juz", de: "30-Juz-Khatam starten", zh: "开启 30 卷共读进度条", ja: "30ジュズ共同読書を開始"))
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
        .quranEditorialSurface(cornerRadius: 22)
    }

    private func resolvedInspectedUnit(in plan: FaithCircleKhatamPlan, myID: UUID) -> FaithCircleKhatamUnit? {
        if let num = scrubbedUnitNumber, let hit = plan.units.first(where: { $0.unitNumber == num }) {
            return hit
        }
        if let mine = plan.units.first(where: { $0.claimedByID == myID && !$0.isCompleted })
            ?? plan.units.first(where: { $0.claimedByID == myID }) {
            return mine
        }
        return plan.units.first(where: { !$0.isCompleted }) ?? plan.units.first
    }

    // MARK: - Hero 3: Interactive Swipe/Cycle Shared Verse Card

    private func interactiveSharedVerseCard(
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
                        id: "Ketuk ••• pada ayat saat mengaji untuk menyematkannya di sini & di Widget.",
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
        .quranEditorialSurface(cornerRadius: 22)
    }

    // MARK: - Hero 4: Heartbeat-Breathing Viscous "Hold for Aamiin" Prayers Card

    private func interactivePrayersCard(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let myRequest = snap.prayerRequests.first(where: { $0.userID == snap.profile.id })

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(L.m(lang, en: "Prayers", id: "Titip Doa", nl: "Gebeden", fr: "Invocations", de: "Bittgebete", zh: "祈祷心愿", ja: "ドゥアー"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    showSetPrayerDrawer = true
                } label: {
                    Text(
                        myRequest == nil
                            ? L.m(lang, en: "+ Add", id: "+ Pilih", nl: "+ Kies", fr: "+ Choisir", de: "+ Wählen", zh: "+ 许愿", ja: "+ 選ぶ")
                            : L.m(lang, en: "Edit", id: "Ubah", nl: "Wijzig", fr: "Modifier", de: "Ändern", zh: "修改", ja: "変更")
                    )
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(t.accent)
                }
                .buttonStyle(.plain)
            }

            if snap.prayerRequests.isEmpty {
                Button {
                    QuranHaptics.selection()
                    showSetPrayerDrawer = true
                } label: {
                    Text(
                        L.m(
                            lang,
                            en: "Set a prayer intention — hold 0.8s to send a heartbeat Aamiin.",
                            id: "Pilih permohonan doa — tahan 0,8 dtk untuk kirim getaran Aamiin.",
                            nl: "Kies een gebedsintentie — houd 0,8s vast voor Aamiin.",
                            fr: "Choisissez une intention — maintenez 0,8 s pour dire Aamiin.",
                            de: "Wähle ein Bittgebet — 0,8 s halten für Aamiin.",
                            zh: "选择一项祈祷心愿，长按 0.8 秒送出心跳阿敏。",
                            ja: "祈りのテーマを選び、0.8秒長押しでアーミーンを送れます。"
                        )
                    )
                    .font(.system(size: 12.5))
                    .foregroundStyle(t.secondaryInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            } else {
                VStack(spacing: 12) {
                    ForEach(Array(snap.prayerRequests.enumerated()), id: \.element.id) { index, req in
                        if index > 0 {
                            Divider().overlay(t.hairline)
                        }

                        let isMine = (req.userID == snap.profile.id)
                        VStack(alignment: .leading, spacing: 9) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(req.category.title(for: lang))
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(t.primaryInk)

                                Spacer(minLength: 8)

                                Text(
                                    isMine
                                        ? L.m(lang, en: "You", id: "Kamu", nl: "Jij", fr: "Vous", de: "Du", zh: "我", ja: "自分")
                                        : req.userName
                                )
                                .font(.system(size: 12, weight: .regular))
                                .foregroundStyle(t.secondaryInk)
                            }

                            Text(req.category.duaLine(for: lang))
                                .font(.system(size: 12.5, weight: .regular))
                                .foregroundStyle(t.secondaryInk)
                                .lineSpacing(2)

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
        .quranEditorialSurface(cornerRadius: 22)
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

// MARK: - 2. Heartbeat-Synchronized Viscous 0.8s "Hold for Aamiin" Capsule

struct FaithCircleHoldAamiinButton: View {
    let hasSaidAamiin: Bool
    let aamiinCount: Int
    let tokens: QuranThemeTokens
    let lang: AppLanguage
    let onCompleteAamiin: () async -> Void

    @State private var isPressing: Bool = false
    @State private var holdProgress: CGFloat = 0.0
    @State private var pulseScale: CGFloat = 1.0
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

        // Physical visual lub-dub pulse synchronized with CoreHaptics at 0.14s and 0.54s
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

// MARK: - 3. Full-Page Native Reading Portions Grid (`SettingsSubpage.faithCirclePortions`)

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
                        Text(L.m(lang, en: "Auto-Assign", id: "Bagi Rata", nl: "Verdeel", fr: "Répartir", de: "Aufteilen", zh: "自动均分", ja: "自動割当"))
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
            ? L.m(lang, en: "Claimed by you", id: "Bagianmu", nl: "Jouw deel", fr: "Votre part", de: "Dein Teil", zh: "已认领", ja: "あなたの担当")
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

// MARK: - 4. Handle-Free Native `.quranDrawer` Sheets (Prayer Picker, Share Ayah, Deep-Link Join)

struct FaithCircleSetPrayerDrawer: View {
    @ObservedObject var manager: FaithCircleManager
    let lang: AppLanguage

    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    var body: some View {
        let t = theme.tokens
        let myCurrent = manager.snapshot.prayerRequests.first(where: { $0.userID == manager.snapshot.profile.id })

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: L.m(lang, en: "Prayer Intention", id: "Permohonan Doa", nl: "Gebedsintentie", fr: "Intention", de: "Bittgebet", zh: "祈祷心愿", ja: "祈りのテーマ"),
                onClose: { dismiss() }
            ) {
                if myCurrent != nil {
                    Button {
                        QuranHaptics.light()
                        Task {
                            await manager.removeMyPrayerRequest()
                            dismiss()
                        }
                    } label: {
                        Text(L.m(lang, en: "Clear", id: "Hapus", nl: "Wis", fr: "Effacer", de: "Löschen", zh: "清除", ja: "クリア"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.red)
                    }
                    .buttonStyle(.plain)
                }
            }
        } content: {
            VStack(spacing: 0) {
                ForEach(Array(FaithCirclePrayerCategory.allCases.enumerated()), id: \.element.id) { index, category in
                    if index > 0 {
                        Divider().overlay(t.hairline).padding(.leading, 44)
                    }
                    let selected = (myCurrent?.category == category)
                    Button {
                        QuranHaptics.selection()
                        Task {
                            await manager.setMyPrayerRequest(category)
                            QuranHaptics.success()
                            dismiss()
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: category.systemIcon)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(selected ? t.accent : t.primaryInk.opacity(0.82))
                                .frame(width: 20)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(category.title(for: lang))
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(t.primaryInk)
                                Text(category.duaLine(for: lang))
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                            }

                            Spacer()

                            if selected {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(t.accent)
                            }
                        }
                        .padding(.horizontal, 15)
                        .padding(.vertical, 11)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .quranEditorialSurface(cornerRadius: 18)
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 12)
        }
    }
}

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
                title: L.m(lang, en: "Join Circle", id: "Gabung Halaqah", nl: "Neem deel", fr: "Rejoindre", de: "Beitreten", zh: "加入共修圈", ja: "サークルに参加"),
                onClose: { dismiss() }
            ) {
                EmptyView()
            }
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                TextField(
                    L.m(lang, en: "Your name", id: "Nama panggilanmu", nl: "Jouw naam", fr: "Votre prénom", de: "Dein Name", zh: "你的称呼", ja: "表示名"),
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
                        Text(L.m(lang, en: "Join Circle", id: "Masuk Halaqah", nl: "Neem deel", fr: "Rejoindre", de: "Beitreten", zh: "确认加入", ja: "参加する"))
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
                                    id: "Ditampilkan di Halaqah & Widget",
                                    nl: "Gedeeld met Kring & Widget",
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
                            id: "Bagikan ke Halaqah",
                            nl: "Deel met Kring",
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

// MARK: - 5. Minimalist `Me` Tab Entry Row

struct FaithCircleMeOverviewCard: View {
    @ObservedObject var manager: FaithCircleManager
    let tokens: QuranThemeTokens
    let isDark: Bool
    let lang: AppLanguage
    let onOpenPage: () -> Void

    var body: some View {
        let snap = manager.snapshot
        let liveCount = snap.members.filter(\.isReadingQuranNow).count

        Button {
            QuranHaptics.selection()
            onOpenPage()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "person.2")
                    .font(.system(size: 14.5, weight: .medium))
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(tokens.primaryInk.opacity(0.86))
                    .frame(width: 32, height: 32)
                    .background(tokens.insetSurface, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(tokens.hairline, lineWidth: 0.75)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(
                            snap.circle?.name
                                ?? L.m(lang, en: "Circle", id: "Halaqah", nl: "Kring", fr: "Cercle", de: "Kreis", zh: "共修圈", ja: "サークル")
                        )
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(tokens.primaryInk)
                        .lineLimit(1)

                        if liveCount > 0 {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 6.5, height: 6.5)
                        }
                    }

                    Text(subtitleText(snap: snap))
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(tokens.secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                if !snap.members.isEmpty {
                    HStack(spacing: -5) {
                        ForEach(snap.members.prefix(4)) { m in
                            ZStack {
                                Circle()
                                    .fill(tokens.elevatedSurface)
                                    .frame(width: 24, height: 24)
                                Circle()
                                    .trim(from: 0, to: max(0.06, min(1.0, m.completionRatio)))
                                    .stroke(tokens.accent, style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                    .frame(width: 21, height: 21)
                                Text(String(m.firstName.prefix(1)).uppercased())
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(tokens.primaryInk)
                            }
                        }
                    }
                }

                QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                    .foregroundStyle(tokens.secondaryInk.opacity(0.65))
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 13)
            .quranEditorialSurface(cornerRadius: 20)
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(QuranElasticCardButtonStyle())
    }

    private func subtitleText(snap: FaithCircleDashboardSnapshot) -> String {
        guard let room = snap.circle else {
            return L.m(
                lang,
                en: "Up to \(CircleConfig.maxCircleMembers) close friends",
                id: "Maksimal \(CircleConfig.maxCircleMembers) sahabat",
                nl: "Tot \(CircleConfig.maxCircleMembers) vrienden",
                fr: "Jusqu’à \(CircleConfig.maxCircleMembers) proches",
                de: "Bis zu \(CircleConfig.maxCircleMembers) Freunde",
                zh: "至多 \(CircleConfig.maxCircleMembers) 位挚友",
                ja: "最大\(CircleConfig.maxCircleMembers)人の仲間"
            )
        }
        if let plan = snap.khatamPlan {
            let pct = Int((plan.overallProgress * 100).rounded())
            return "\(snap.members.count)/\(room.maxMembers) · \(pct)%"
        }
        return "\(snap.members.count)/\(room.maxMembers) · #IMN-\(room.inviteCode)"
    }
}
