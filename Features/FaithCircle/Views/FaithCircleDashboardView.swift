import SwiftUI
import UIKit

// MARK: - 1. Root Center Navbar Tab: `Circle` (`FaithCircleTabRootView`) — Editorial Color-Block Edition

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

    @Namespace private var memberFilterNS
    @Namespace private var prayerComposerNS

    private enum MemberBoardFilter: String, CaseIterable, Identifiable {
        case today
        case subuh
        var id: String { rawValue }
    }

    @State private var circlePath: [FaithCircleSubroute] = []
    @State private var showHeaderCodeCopied: Bool = false
    @State private var showHabitTogglesRow: Bool = false
    @State private var memberFilter: MemberBoardFilter = .today
    @State private var selectedNudgeMember: FaithCircleMemberRing? = nil

    // Interactive Dome Khatam Scrubber State
    @State private var scrubbedUnitNumber: Int? = nil
    @State private var isDraggingDomeArc: Bool = false

    // Shared Ayah & Manual Doa State
    @State private var verseIndex: Int = 0
    @State private var ayahStickerTiltToggle: Bool = false
    @State private var isComposingPrayer: Bool = false
    @State private var manualPrayerDraft: String = ""
    @FocusState private var isPrayerFieldFocused: Bool

    @State private var showLeaveConfirmation: Bool = false

    private var isDarkResolved: Bool {
        switch appearance {
        case .light: return false
        case .dark: return true
        case .system: return systemScheme == .dark
        }
    }

    var body: some View {
        let lang = store.language
        let snap = manager.snapshot
        let isDark = isDarkResolved

        NavigationStack(path: $circlePath) {
            ZStack(alignment: .top) {
                CirclePalette.pageCanvas(isDark: isDark)
                    .ignoresSafeArea()

                ScrollViewReader { scrollProxy in
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 20) {
                            Color.clear
                                .frame(height: 2)
                                .id("circle-editorial-top")

                            if let room = snap.circle {
                                // Top Playful Editorial Header & Live Black Pill
                                editorialTopHeader(room: room, snap: snap, isDark: isDark, lang: lang)

                                // Section 1: 3 Vertical Arch Stat Capsules + 54pt Giant Percentage
                                verticalStatsAndGiantTargetSection(room: room, snap: snap, isDark: isDark, lang: lang)

                                // Section 2: Rich Botanical DeepTeal Split-Pill Member Board (Zero Riya Ranking!)
                                deepTealSplitPillMemberSection(room: room, snap: snap, lang: lang)

                                // Section 3: Layered MustardGold + DeepTeal Dome Arch 30-Juz Khatam Progress
                                layeredDomeKhatamSection(snap: snap, lang: lang)

                                // Section 4: Top-Notched Cream Frame + CoralRose Shared Ayah & Manual Doa Sticker Cards
                                notchedStickerAyahAndDoaSection(snap: snap, lang: lang)
                            } else {
                                editorialOnboardingTopBar(isDark: isDark, lang: lang)

                                FaithCircleOnboardingCardView(
                                    manager: manager,
                                    defaultDisplayName: store.userDisplayName,
                                    tokens: theme.tokens,
                                    lang: lang
                                )
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 10)
                        .safeAreaPadding(.bottom, 120)
                        .quranAdaptiveCanvasColumn()
                        .animation(CirclePalette.bouncySpring, value: snap.circle?.id)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .refreshable {
                        await manager.refreshSilently()
                    }
                    .onReceive(NotificationCenter.default.publisher(for: .quranActiveTabReselected)) { note in
                        guard (note.userInfo?["index"] as? Int) == 2 else { return }
                        QuranHaptics.selection()
                        if !circlePath.isEmpty {
                            withAnimation(CirclePalette.bouncySpring) {
                                circlePath.removeAll()
                                store.isInsideCircleSubpage = false
                            }
                        } else {
                            withAnimation(CirclePalette.bouncySpring) {
                                scrollProxy.scrollTo("circle-editorial-top", anchor: .top)
                            }
                        }
                    }
                    .quranStatusBarScrollBlur(syncsRootTabBar: true)
                }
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
        .sheet(item: $selectedNudgeMember) { targetMember in
            FaithCircleColorBlockNudgeHalfSheet(
                member: targetMember,
                manager: manager,
                lang: lang
            )
            .presentationDetents([.height(296)])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(34)
            .presentationBackground(CirclePalette.creamCanvas)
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

    // MARK: - Top Playful Editorial Greeting & Live Black Pill

    private func editorialOnboardingTopBar(isDark: Bool, lang: AppLanguage) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text("Circle")
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .tracking(-0.6)
                        .foregroundStyle(CirclePalette.pagePrimaryInk(isDark: isDark))

                    CircleTiltedStickerTag(
                        text: L.m(lang, en: "Private", id: "Privat", nl: "Privé", fr: "Privé", de: "Privat", zh: "私密", ja: "非公開"),
                        fill: CirclePalette.mustardGold,
                        textColor: CirclePalette.inkBlack,
                        angle: -5
                    )
                }

                Text(
                    L.m(
                        lang,
                        en: "Up to 6 close friends · local-first & serene",
                        id: "Maksimal 6 sahabat dekat · ringan & terjaga",
                        nl: "Tot 6 goede vrienden · rustig & privé",
                        fr: "Jusqu’à 6 proches · paisible & privé",
                        de: "Bis zu 6 enge Freunde · ruhig & privat",
                        zh: "最多 6 位挚友 · 纯净私密共修",
                        ja: "最大6人の親友と静かに励まし合うサークル"
                    )
                )
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(CirclePalette.pageMutedInk(isDark: isDark))
            }
            Spacer()
        }
    }

    private func editorialTopHeader(
        room: FaithCircleRoom,
        snap: FaithCircleDashboardSnapshot,
        isDark: Bool,
        lang: AppLanguage
    ) -> some View {
        let awakeCount = snap.members.filter(\.awakeForFajr).count
        let myAwake = snap.members.first(where: \.isCurrentUser)?.awakeForFajr ?? false
        let liveReader = snap.members.first(where: \.isReadingQuranNow)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                // Left: Friendly Editorial Title + Warm Subuh Subtitle
                VStack(alignment: .leading, spacing: 4) {
                    Button {
                        UIPasteboard.general.string = "#IMN-\(room.inviteCode)"
                        QuranHaptics.success()
                        withAnimation(CirclePalette.bouncySpring) {
                            showHeaderCodeCopied = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                            withAnimation(CirclePalette.bouncySpring) {
                                showHeaderCodeCopied = false
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text(room.name)
                                .font(.system(size: 26, weight: .heavy, design: .rounded))
                                .tracking(-0.5)
                                .foregroundStyle(CirclePalette.pagePrimaryInk(isDark: isDark))
                                .lineLimit(1)

                            // Playful flat warm hand/sun greeting badge (zero generic emoji clutter)
                            ZStack {
                                Circle()
                                    .fill(CirclePalette.mustardGold)
                                    .frame(width: 26, height: 26)
                                Image(systemName: showHeaderCodeCopied ? "checkmark" : "hand.wave.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(CirclePalette.inkBlack)
                            }
                        }
                    }
                    .buttonStyle(CircleBouncyButtonStyle())

                    Text(
                        showHeaderCodeCopied
                            ? L.m(lang, en: "Copied invite #IMN-\(room.inviteCode)", id: "Kode #IMN-\(room.inviteCode) tersalin", nl: "Code gekopieerd", fr: "Code copié", de: "Code kopiert", zh: "邀请码已复制", ja: "招待コードをコピーしました")
                            : (awakeCount > 0
                                ? L.m(
                                    lang,
                                    en: "\(awakeCount) \(awakeCount == 1 ? "friend" : "friends") awake for Fajr",
                                    id: "\(awakeCount) sahabat bangun Subuh",
                                    nl: "\(awakeCount) wakker voor Fajr",
                                    fr: "\(awakeCount) éveillé(s) pour Fajr",
                                    de: "\(awakeCount) wach zu Fajr",
                                    zh: "\(awakeCount) 位伙伴晨礼已醒",
                                    ja: "\(awakeCount)人がファジュル起床"
                                )
                                : L.m(
                                    lang,
                                    en: "\(snap.members.count)/\(room.maxMembers) friends · #IMN-\(room.inviteCode)",
                                    id: "\(snap.members.count)/\(room.maxMembers) sahabat · #IMN-\(room.inviteCode)",
                                    nl: "\(snap.members.count)/\(room.maxMembers) leden · #IMN-\(room.inviteCode)",
                                    fr: "\(snap.members.count)/\(room.maxMembers) membres · #IMN-\(room.inviteCode)",
                                    de: "\(snap.members.count)/\(room.maxMembers) Mitglieder · #IMN-\(room.inviteCode)",
                                    zh: "\(snap.members.count)/\(room.maxMembers) 位成员 · #IMN-\(room.inviteCode)",
                                    ja: "\(snap.members.count)/\(room.maxMembers)人 · #IMN-\(room.inviteCode)"
                                ))
                    )
                    .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(showHeaderCodeCopied ? CirclePalette.deepTeal : CirclePalette.pageMutedInk(isDark: isDark))
                }

                Spacer(minLength: 8)

                // Right: Playful Dual-Circle Control Capsule (Exact Top-Right Reference Aesthetic!)
                HStack(spacing: 6) {
                    Button {
                        QuranHaptics.selection()
                        pushSubroute(.invite)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(CirclePalette.mintSoft)
                                .frame(width: 38, height: 38)
                            Image(systemName: "qrcode")
                                .font(.system(size: 14.5, weight: .bold))
                                .foregroundStyle(CirclePalette.inkBlack)
                        }
                    }
                    .buttonStyle(CircleBouncyButtonStyle())
                    .accessibilityLabel(L.m(lang, en: "Invite QR", id: "Kartu QR Undangan", nl: "QR-uitnodiging", fr: "Carte QR", de: "QR-Einladung", zh: "二维码邀请卡", ja: "QR招待カード"))

                    Menu {
                        Button {
                            QuranHaptics.selection()
                            pushSubroute(.privacy)
                        } label: {
                            Label(
                                L.m(lang, en: "Circle & Privacy", id: "Pengaturan & Privasi", nl: "Circle & Privacy", fr: "Cercle & Confidentialité", de: "Kreis & Datenschutz", zh: "共修与隐私", ja: "サークルとプライバシー"),
                                systemImage: "slider.horizontal.3"
                            )
                        }

                        Button {
                            QuranHaptics.selection()
                            pushSubroute(.portions)
                        } label: {
                            Label(
                                L.m(lang, en: "All 30 Juz Portions", id: "Daftar 30 Juz", nl: "Alle 30 Juz", fr: "Portions 30 Juz", de: "Alle 30 Juz", zh: "30卷分配表", ja: "全30ジュズ分担"),
                                systemImage: "square.grid.2x2"
                            )
                        }

                        Button {
                            UIPasteboard.general.string = "#IMN-\(room.inviteCode)"
                            QuranHaptics.success()
                        } label: {
                            Label(
                                L.m(lang, en: "Copy #IMN-\(room.inviteCode)", id: "Salin #IMN-\(room.inviteCode)", nl: "Kopieer code", fr: "Copier le code", de: "Code kopieren", zh: "复制邀请码", ja: "招待コードをコピー"),
                                systemImage: "doc.on.doc"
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
                        ZStack {
                            Circle()
                                .fill(CirclePalette.mustardGold)
                                .frame(width: 38, height: 38)
                            Image(systemName: "circle.grid.2x2.fill")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(CirclePalette.inkBlack)
                        }
                    }
                    .accessibilityLabel(L.m(lang, en: "Circle Menu", id: "Menu Circle", nl: "Menu", fr: "Menu", de: "Menü", zh: "菜单", ja: "メニュー"))
                }
                .padding(5)
                .background(
                    isDark ? CirclePalette.nocturnalSurface : CirclePalette.warmSand,
                    in: Capsule(style: .continuous)
                )
            }

            // Sleek Black Live Reading Pill Badge + Fajr Solidarity Pill
            HStack(spacing: 8) {
                if let reader = liveReader {
                    let surahLabel: String = {
                        if let sNum = reader.activeSurahNumber,
                           let sObj = repository.surah(sNum) {
                            return sObj.displayTitle(for: lang, translationOnly: store.isTranslationOnlyActive)
                        }
                        return "Al-Qur'an"
                    }()

                    Button {
                        QuranHaptics.selection()
                        if let sNum = reader.activeSurahNumber {
                            store.openSurah(sNum, ayah: 1, page: repository.surah(sNum)?.startPage)
                        }
                    } label: {
                        HStack(spacing: 7) {
                            Circle()
                                .fill(CirclePalette.coralRose)
                                .frame(width: 8, height: 8)

                            Text("\(reader.firstName) · \(surahLabel)")
                                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                .foregroundStyle(CirclePalette.creamCanvas)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .background(CirclePalette.inkBlack, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(CircleBouncyButtonStyle())
                }

                Button {
                    guard !myAwake else {
                        QuranHaptics.light()
                        return
                    }
                    QuranHaptics.selection()
                    Task {
                        await manager.checkInAwakeForFajr()
                        QuranHaptics.success()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: myAwake ? "sun.horizon.fill" : "sunrise")
                            .font(.system(size: 12, weight: .bold))
                        Text(
                            myAwake
                                ? L.m(lang, en: "Fajr Checked In", id: "Hadir Subuh", nl: "Fajr aanwezig", fr: "Présent à Fajr", de: "Fajr aktiv", zh: "晨礼已打卡", ja: "ファジュル済")
                                : L.m(lang, en: "Awake for Fajr", id: "Absen Subuh", nl: "Wakker voor Fajr", fr: "Éveillé pour Fajr", de: "Wach zu Fajr", zh: "晨礼打卡", ja: "ファジュル起床")
                        )
                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(myAwake ? CirclePalette.inkBlack : CirclePalette.creamCanvas)
                    .padding(.horizontal, 14)
                    .frame(height: 34)
                    .background(
                        myAwake ? CirclePalette.mustardGold : CirclePalette.inkBlack,
                        in: Capsule(style: .continuous)
                    )
                }
                .buttonStyle(CircleBouncyButtonStyle())

                Spacer(minLength: 0)
            }
        }
    }

    // MARK: - Section 1: 3 Vertical Arch Stat Capsules + Giant 54pt Hero Percentage (Middle Screen Reference)

    private func verticalStatsAndGiantTargetSection(
        room: FaithCircleRoom,
        snap: FaithCircleDashboardSnapshot,
        isDark: Bool,
        lang: AppLanguage
    ) -> some View {
        let activeMembersCount = snap.members.filter { $0.completionRatio > 0.01 || $0.awakeForFajr || $0.isReadingQuranNow }.count
        let completedJuzCount = snap.khatamPlan?.completedUnitsCount ?? 0
        let bestStreak = max(store.streakDays, snap.members.map(\.streakDays).max() ?? 0)
        let myRatio = snap.members.first(where: \.isCurrentUser)?.completionRatio ?? 0
        let myPercent = Int((min(1.0, max(0.0, myRatio)) * 100.0).rounded())

        return VStack(alignment: .leading, spacing: 18) {
            // 3 Vertical Rounded-Arch Stat Capsules with Protruding Circular Icon Crests
            HStack(spacing: 11) {
                verticalStatArchCapsule(
                    icon: "person.2.fill",
                    crestFill: CirclePalette.mintSoft,
                    bodyFill: CirclePalette.mintSoft.opacity(isDark ? 0.94 : 0.72),
                    isDashed: false,
                    valueText: "\(max(1, activeMembersCount))/\(max(1, snap.members.count))",
                    labelText: L.m(lang, en: "Active", id: "Aktif", nl: "Actief", fr: "Actifs", de: "Aktiv", zh: "今日活跃", ja: "アクティブ")
                ) {
                    QuranHaptics.selection()
                    withAnimation(CirclePalette.bouncySpring) {
                        memberFilter = .today
                    }
                }

                verticalStatArchCapsule(
                    icon: "book.closed.fill",
                    crestFill: CirclePalette.blushSoft,
                    bodyFill: CirclePalette.blushSoft.opacity(isDark ? 0.94 : 0.72),
                    isDashed: false,
                    valueText: "\(completedJuzCount)",
                    labelText: L.m(lang, en: "Juz Done", id: "Juz Selesai", nl: "Juz klaar", fr: "Juz finis", de: "Juz fertig", zh: "已完成卷", ja: "完了ジュズ")
                ) {
                    QuranHaptics.selection()
                    pushSubroute(.portions)
                }

                verticalStatArchCapsule(
                    icon: "flame.fill",
                    crestFill: CirclePalette.mustardGold,
                    bodyFill: CirclePalette.warmSand,
                    isDashed: true,
                    valueText: "\(bestStreak)",
                    labelText: L.m(lang, en: "Day Streak", id: "Hari Streak", nl: "Dagen reeks", fr: "Jours série", de: "Tage Serie", zh: "连续天数", ja: "連続日数")
                ) {
                    QuranHaptics.selection()
                    withAnimation(CirclePalette.bouncySpring) {
                        showHabitTogglesRow.toggle()
                    }
                }
            }
            .padding(.top, 16)

            // Giant 54pt Oversized Expressive Percentage + Editorial Action Button
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(myPercent)%")
                        .font(.system(size: 54, weight: .heavy, design: .rounded).monospacedDigit())
                        .tracking(-2.0)
                        .foregroundStyle(CirclePalette.pagePrimaryInk(isDark: isDark))
                        .contentTransition(.numericText())

                    Text(
                        L.m(
                            lang,
                            en: "Your daily Circle progress",
                            id: "Target harianmu hari ini",
                            nl: "Jouw dagelijkse voortgang",
                            fr: "Votre progression du jour",
                            de: "Dein Tagesfortschritt",
                            zh: "你今日的共修完成度",
                            ja: "今日のあなたの達成度"
                        )
                    )
                    .font(.system(size: 13.5, weight: .bold, design: .rounded))
                    .foregroundStyle(CirclePalette.pageMutedInk(isDark: isDark))
                }

                Spacer(minLength: 8)

                // Compact Editorial Action Button (Expands Color-Blocked Habit Chips Inline!)
                Button {
                    QuranHaptics.selection()
                    withAnimation(CirclePalette.bouncySpring) {
                        showHabitTogglesRow.toggle()
                    }
                } label: {
                    VStack(spacing: 5) {
                        ZStack {
                            Circle()
                                .fill(showHabitTogglesRow ? CirclePalette.coralRose : CirclePalette.warmSand)
                                .frame(width: 46, height: 46)

                            Image(systemName: showHabitTogglesRow ? "checkmark" : "slider.horizontal.3")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(CirclePalette.inkBlack)
                        }

                        Text(L.m(lang, en: "Habits", id: "Atur Habit", nl: "Habits", fr: "Habitudes", de: "Habits", zh: "功修项", ja: "習慣設定"))
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                            .foregroundStyle(CirclePalette.pagePrimaryInk(isDark: isDark))
                    }
                }
                .buttonStyle(CircleBouncyButtonStyle())
            }

            // Crisp Two-Tone Progress Bar (CoralRose Active Fill over WarmSand Track — Exact Middle Screen Bar!)
            GeometryReader { geo in
                let clamped = CGFloat(min(1.0, max(0.04, myRatio)))
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(isDark ? CirclePalette.nocturnalSurface : CirclePalette.warmSand)
                        .frame(height: 8)

                    Capsule(style: .continuous)
                        .fill(CirclePalette.coralRose)
                        .frame(width: max(18, geo.size.width * clamped), height: 8)
                }
            }
            .frame(height: 8)
            .animation(CirclePalette.bouncySpring, value: myPercent)

            // Interactive Color-Blocked Habit Filter Pills (Directly Drives the Giant 54pt Percentage!)
            if showHabitTogglesRow {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        habitColorBlockToggleChip(
                            title: L.m(lang, en: "Prayers", id: "Sholat", nl: "Gebed", fr: "Prières", de: "Gebete", zh: "五番礼拜", ja: "礼拝"),
                            icon: "sun.max.fill",
                            activeColor: CirclePalette.deepTeal,
                            activeTextColor: CirclePalette.creamCanvas,
                            isOn: $manager.privacySettings.includeObligatoryPrayers,
                            isDark: isDark
                        )

                        habitColorBlockToggleChip(
                            title: L.m(lang, en: "Qur'an", id: "Tilawah", nl: "Koran", fr: "Coran", de: "Koran", zh: "古兰诵读", ja: "クルアーン"),
                            icon: "book.fill",
                            activeColor: CirclePalette.coralRose,
                            activeTextColor: CirclePalette.inkBlack,
                            isOn: $manager.privacySettings.includeDailyQuran,
                            isDark: isDark
                        )

                        habitColorBlockToggleChip(
                            title: L.m(lang, en: "Adhkar", id: "Dzikir", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "早晚赞念", ja: "ズィクル"),
                            icon: "sparkles",
                            activeColor: CirclePalette.mustardGold,
                            activeTextColor: CirclePalette.inkBlack,
                            isOn: $manager.privacySettings.includeAdhkar,
                            isDark: isDark
                        )

                        habitColorBlockToggleChip(
                            title: L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食"),
                            icon: "moon.fill",
                            activeColor: CirclePalette.mintSoft,
                            activeTextColor: CirclePalette.inkBlack,
                            isOn: $manager.privacySettings.includeSunnahFasting,
                            isDark: isDark
                        )
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
            }
        }
    }

    private func verticalStatArchCapsule(
        icon: String,
        crestFill: Color,
        bodyFill: Color,
        isDashed: Bool,
        valueText: String,
        labelText: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack(alignment: .top) {
                VStack(spacing: 4) {
                    Spacer(minLength: 18)

                    Text(valueText)
                        .font(.system(size: 24, weight: .heavy, design: .rounded).monospacedDigit())
                        .tracking(-0.6)
                        .foregroundStyle(CirclePalette.inkBlack)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .contentTransition(.numericText())

                    Text(labelText)
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(CirclePalette.inkMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Spacer(minLength: 12)
                }
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity)
                .frame(height: 102)
                .background(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(bodyFill)
                )
                .overlay {
                    if isDashed {
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(
                                CirclePalette.inkBlack.opacity(0.24),
                                style: StrokeStyle(lineWidth: 1.3, dash: [4.5, 4.5])
                            )
                    }
                }

                // Perched Top-Center Circular Icon Crest Badge
                ZStack {
                    Circle()
                        .fill(crestFill)
                        .frame(width: 34, height: 34)
                        .overlay(
                            Circle()
                                .strokeBorder(CirclePalette.inkBlack.opacity(0.10), lineWidth: 1)
                        )

                    Image(systemName: icon)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(CirclePalette.inkBlack)
                }
                .offset(y: -16)
            }
        }
        .buttonStyle(CircleBouncyButtonStyle())
    }

    private func habitColorBlockToggleChip(
        title: String,
        icon: String,
        activeColor: Color,
        activeTextColor: Color,
        isOn: Binding<Bool>,
        isDark: Bool
    ) -> some View {
        let active = isOn.wrappedValue
        return Button {
            if active && manager.privacySettings.enabledCategoriesCount <= 1 {
                QuranHaptics.light()
                return
            }
            QuranHaptics.selection()
            withAnimation(CirclePalette.bouncySpring) {
                isOn.wrappedValue.toggle()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: active ? "checkmark.circle.fill" : icon)
                    .font(.system(size: 12, weight: .bold))
                Text(title)
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
            }
            .foregroundStyle(active ? activeTextColor : CirclePalette.pageMutedInk(isDark: isDark))
            .padding(.horizontal, 13)
            .frame(height: 34)
            .background(
                active ? activeColor : (isDark ? CirclePalette.nocturnalSurface : CirclePalette.warmSand),
                in: Capsule(style: .continuous)
            )
        }
        .buttonStyle(CircleBouncyButtonStyle())
    }

    // MARK: - Section 2: Rich Botanical `deepTeal` Split-Pill Member Board (Right Screen Reference — ZERO Riya Ranking!)

    private func deepTealSplitPillMemberSection(
        room: FaithCircleRoom,
        snap: FaithCircleDashboardSnapshot,
        lang: AppLanguage
    ) -> some View {
        let awakeCount = snap.members.filter(\.awakeForFajr).count
        let displayedMembers: [FaithCircleMemberRing] = {
            if memberFilter == .subuh {
                let awake = snap.members.filter(\.awakeForFajr)
                return awake.isEmpty ? snap.members : awake
            }
            return snap.members
        }()

        return VStack(alignment: .leading, spacing: 16) {
            // Header Row inside DeepTeal Container
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L.m(lang, en: "Circle Friends", id: "Sahabat Circle", nl: "Circle-vrienden", fr: "Membres du Cercle", de: "Kreis-Freunde", zh: "共修伙伴", ja: "サークル仲間"))
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .tracking(-0.4)
                        .foregroundStyle(CirclePalette.creamCanvas)

                    Text(
                        L.m(
                            lang,
                            en: "Tap a friend to send a gentle dua nudge",
                            id: "Ketuk sahabat untuk kirim sapaan semangat",
                            nl: "Tik op een vriend voor een zachte groet",
                            fr: "Touchez un ami pour un rappel bienveillant",
                            de: "Tippe auf Freunde für einen sanften Gruß",
                            zh: "轻点伙伴发送温柔问候与祈祷",
                            ja: "仲間をタップして優しい励ましを送る"
                        )
                    )
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(CirclePalette.mintSoft.opacity(0.84))
                }

                Spacer(minLength: 8)

                if snap.members.count < room.maxMembers {
                    Button {
                        QuranHaptics.selection()
                        pushSubroute(.invite)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .heavy))
                            Text("\(snap.members.count)/\(room.maxMembers)")
                                .font(.system(size: 12, weight: .heavy, design: .rounded).monospacedDigit())
                        }
                        .foregroundStyle(CirclePalette.inkBlack)
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .background(CirclePalette.creamCanvas, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(CircleBouncyButtonStyle())
                }
            }

            // Editorial 2-Pill Switcher (White Active Pill vs Soft Teal Inactive Pill — Exact Right Screen Toggle!)
            HStack(spacing: 10) {
                ForEach(MemberBoardFilter.allCases) { tab in
                    let active = (memberFilter == tab)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(CirclePalette.bouncySpring) {
                            memberFilter = tab
                        }
                    } label: {
                        Text(
                            tab == .today
                                ? L.m(lang, en: "Today", id: "Hari Ini", nl: "Vandaag", fr: "Aujourd’hui", de: "Heute", zh: "今日进度", ja: "今日")
                                : L.m(lang, en: "Fajr · \(awakeCount)", id: "Subuh · \(awakeCount)", nl: "Fajr · \(awakeCount)", fr: "Fajr · \(awakeCount)", de: "Fajr · \(awakeCount)", zh: "晨礼 · \(awakeCount)", ja: "早朝 · \(awakeCount)")
                        )
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(active ? CirclePalette.inkBlack : CirclePalette.creamCanvas)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background {
                            if active {
                                Capsule(style: .continuous)
                                    .fill(CirclePalette.creamCanvas)
                                    .matchedGeometryEffect(id: "deepTealBoardTabPill", in: memberFilterNS)
                            } else {
                                Capsule(style: .continuous)
                                    .fill(CirclePalette.deepTealSoft.opacity(0.68))
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            // Split-Pill Member Rows (NO #1/#2/#3 Ranking — Pure Supportive Companionship!)
            VStack(spacing: 11) {
                ForEach(Array(displayedMembers.enumerated()), id: \.element.id) { idx, member in
                    splitPillMemberCard(member: member, colorIndex: idx, lang: lang)
                }
            }

            // Recent Gentle Nudge Toast Strip (if someone greeted you!)
            if let latestNudge = snap.recentNudges.first {
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(CirclePalette.mustardGold)
                            .frame(width: 24, height: 24)
                        Image(systemName: latestNudge.preset.systemIcon)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(CirclePalette.inkBlack)
                    }

                    Text("\(latestNudge.senderName): \"\(latestNudge.preset.title(for: lang))\"")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(CirclePalette.creamCanvas)
                        .lineLimit(1)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .frame(height: 36)
                .background(CirclePalette.deepTealShade, in: Capsule(style: .continuous))
            }
        }
        .padding(20)
        .background(
            CircleOrganicTealBackdrop()
                .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
        )
    }

    private func splitPillMemberCard(
        member: FaithCircleMemberRing,
        colorIndex: Int,
        lang: AppLanguage
    ) -> some View {
        let pct = Int((min(1.0, max(0.0, member.completionRatio)) * 100.0).rounded())
        let leftFill = CirclePalette.splitPillBlockColor(index: colorIndex)
        let leftBadgeFill = CirclePalette.splitPillBadgeColor(index: colorIndex)
        let avatarFill = CirclePalette.avatarBlockColor(index: colorIndex + 1)

        let statusIcon: String = {
            if member.isReadingQuranNow { return "book.fill" }
            if member.awakeForFajr { return "sun.horizon.fill" }
            return member.completionRatio >= 0.75 ? "sparkles" : "leaf.fill"
        }()

        let statusCaption: String = {
            if member.isReadingQuranNow {
                if let s = member.activeSurahNumber {
                    return L.m(lang, en: "Reading QS \(s)", id: "Mengaji QS \(s)", nl: "Leest QS \(s)", fr: "Lit QS \(s)", de: "Liest QS \(s)", zh: "在读第\(s)章", ja: "第\(s)章読書中")
                }
                return L.m(lang, en: "Reading now", id: "Sedang mengaji", nl: "Leest nu", fr: "Lit maintenant", de: "Liest gerade", zh: "正在诵读", ja: "読書中")
            }
            if member.awakeForFajr {
                return L.m(lang, en: "Up for Fajr", id: "Bangun Subuh", nl: "Wakker Fajr", fr: "Éveillé Fajr", de: "Fajr wach", zh: "晨礼已醒", ja: "早朝起床")
            }
            return L.m(lang, en: "\(member.streakDays)d streak", id: "\(member.streakDays)h istiqamah", nl: "\(member.streakDays)d reeks", fr: "\(member.streakDays)j série", de: "\(member.streakDays)T Serie", zh: "连续\(member.streakDays)天", ja: "\(member.streakDays)日連続")
        }()

        return Button {
            QuranHaptics.selection()
            if member.isCurrentUser {
                pushSubroute(.privacy)
            } else {
                selectedNudgeMember = member
            }
        } label: {
            ZStack {
                // Full-width 45° Diagonal-Striped Teal Track
                CircleDiagonalStripeTrack()
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                HStack(spacing: 0) {
                    // Left Solid Color-Block Capsule (`coralRose` / `creamCanvas` / `mustardGold`)
                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(leftBadgeFill)
                                .frame(width: 34, height: 34)

                            Image(systemName: statusIcon)
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(CirclePalette.inkBlack)
                        }

                        VStack(alignment: .leading, spacing: 1.5) {
                            HStack(spacing: 5) {
                                Text(member.firstName)
                                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                                    .foregroundStyle(CirclePalette.inkBlack)
                                    .lineLimit(1)

                                if member.isCurrentUser {
                                    Text(L.m(lang, en: "YOU", id: "KAMU", nl: "JIJ", fr: "VOUS", de: "DU", zh: "我", ja: "自分"))
                                        .font(.system(size: 9, weight: .heavy, design: .rounded))
                                        .foregroundStyle(CirclePalette.creamCanvas)
                                        .padding(.horizontal, 5.5)
                                        .frame(height: 16)
                                        .background(CirclePalette.inkBlack, in: Capsule(style: .continuous))
                                }
                            }

                            Text(statusCaption)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(CirclePalette.inkBlack.opacity(0.68))
                                .lineLimit(1)
                        }

                        Spacer(minLength: 4)
                    }
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity)
                    .frame(height: 62)
                    .background(
                        RoundedRectangle(cornerRadius: 21, style: .continuous)
                            .fill(leftFill)
                    )

                    // Right Dual-Circle Cluster over Diagonal-Striped Teal Track
                    HStack(spacing: -6) {
                        // Crisp White-Cream Percentage Circle
                        ZStack {
                            Circle()
                                .fill(CirclePalette.creamCanvas)
                                .frame(width: 42, height: 42)

                            Text("\(pct)%")
                                .font(.system(size: 12.5, weight: .heavy, design: .rounded).monospacedDigit())
                                .foregroundStyle(CirclePalette.inkBlack)
                                .contentTransition(.numericText())
                        }
                        .zIndex(2)

                        // Crisp Avatar Monogram Circle
                        ZStack(alignment: .topTrailing) {
                            ZStack {
                                Circle()
                                    .fill(avatarFill)
                                    .frame(width: 42, height: 42)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(CirclePalette.creamCanvas, lineWidth: 2.2)
                                    )

                                Text(member.initials)
                                    .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                                    .foregroundStyle(CirclePalette.inkBlack)
                            }

                            if member.isReadingQuranNow {
                                Circle()
                                    .fill(CirclePalette.coralRose)
                                    .frame(width: 11, height: 11)
                                    .overlay(Circle().strokeBorder(CirclePalette.creamCanvas, lineWidth: 1.8))
                            }
                        }
                        .zIndex(1)
                    }
                    .padding(.horizontal, 12)
                }
            }
            .frame(height: 62)
        }
        .buttonStyle(CircleBouncyButtonStyle())
    }

    // MARK: - Section 3: Layered `mustardGold` + `deepTeal` Dome Arch Khatam Progress (Left Screen Bottom Reference!)

    private func layeredDomeKhatamSection(
        snap: FaithCircleDashboardSnapshot,
        lang: AppLanguage
    ) -> some View {
        let myID = snap.profile.id

        return VStack(spacing: 0) {
            if let plan = snap.khatamPlan, !plan.units.isEmpty {
                let myClaimedUnit = plan.units.first(where: { $0.claimedByID == myID && !$0.isCompleted })
                    ?? plan.units.first(where: { $0.claimedByID == myID })
                let activeUnit: FaithCircleKhatamUnit = {
                    if let sNum = scrubbedUnitNumber,
                       let found = plan.units.first(where: { $0.unitNumber == sNum }) {
                        return found
                    }
                    return myClaimedUnit ?? plan.units.first(where: { !$0.isCompleted }) ?? plan.units[0]
                }()
                let isActiveMine = (activeUnit.claimedByID == myID)
                let isActiveUnclaimed = (activeUnit.claimedByID == nil)

                // Top Cream Header Block
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center) {
                        Text(
                            plan.missionType == .khatam30Juz
                                ? L.m(lang, en: "30-Juz Mission", id: "Misi 30 Juz", nl: "30-Juz Missie", fr: "Mission 30 Juz", de: "30-Juz-Mission", zh: "30卷共读计划", ja: "30ジュズ計画")
                                : L.m(lang, en: "Friday Al-Kahf", id: "Jum'at Al-Kahfi", nl: "Vrijdag Al-Kahf", fr: "Al-Kahf Vendredi", de: "Freitag Al-Kahf", zh: "主麻山洞章", ja: "金曜アル・カフフ")
                        )
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(CirclePalette.inkMuted)

                        Spacer()

                        Menu {
                            ForEach(FaithCircleMissionType.allCases) { type in
                                Button {
                                    QuranHaptics.selection()
                                    Task {
                                        await manager.startSharedMission(type: type)
                                        scrubbedUnitNumber = nil
                                        QuranHaptics.success()
                                    }
                                } label: {
                                    Label(type.title(for: lang), systemImage: type == .khatam30Juz ? "book.circle" : "sparkles")
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text("\(Int((plan.overallProgress * 100).rounded()))%")
                                    .font(.system(size: 12, weight: .heavy, design: .rounded).monospacedDigit())
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 9.5, weight: .bold))
                            }
                            .foregroundStyle(CirclePalette.inkBlack)
                            .padding(.horizontal, 10)
                            .frame(height: 26)
                            .background(CirclePalette.warmSand, in: Capsule(style: .continuous))
                        }
                    }

                    Text(L.m(lang, en: "Shared Khatam", id: "Patungan Khatam", nl: "Samen Khatam", fr: "Khatam Partagé", de: "Gemeinsamer Khatam", zh: "共读通读进度", ja: "共同ハタム進捗"))
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .tracking(-0.5)
                        .foregroundStyle(CirclePalette.inkBlack)

                    // Dual Metadata Badges (Exact Left Screen "Current activity: Active" & "Lessons: #44" Composition!)
                    HStack(spacing: 14) {
                        HStack(spacing: 9) {
                            ZStack {
                                Circle()
                                    .fill(CirclePalette.mintSoft)
                                    .frame(width: 36, height: 36)
                                Image(systemName: "bookmark.fill")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(CirclePalette.inkBlack)
                            }

                            VStack(alignment: .leading, spacing: 1) {
                                Text(
                                    isActiveMine
                                        ? L.m(lang, en: "Your portion", id: "Bagianmu", nl: "Jouw deel", fr: "Votre part", de: "Dein Teil", zh: "你的认领", ja: "あなたの担当")
                                        : (activeUnit.claimedByName ?? L.m(lang, en: "Open slot", id: "Belum diambil", nl: "Vrij", fr: "Libre", de: "Frei", zh: "待认领", ja: "未割当"))
                                )
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(CirclePalette.inkMuted)
                                .lineLimit(1)

                                Text(
                                    plan.missionType == .khatam30Juz
                                        ? "Juz \(activeUnit.unitNumber)"
                                        : L.m(lang, en: "Part \(activeUnit.unitNumber)", id: "Bagian \(activeUnit.unitNumber)", nl: "Deel \(activeUnit.unitNumber)", fr: "Partie \(activeUnit.unitNumber)", de: "Teil \(activeUnit.unitNumber)", zh: "第\(activeUnit.unitNumber)部分", ja: "パート\(activeUnit.unitNumber)")
                                )
                                .font(.system(size: 14.5, weight: .heavy, design: .rounded))
                                .foregroundStyle(CirclePalette.deepTeal)
                            }
                        }

                        Spacer(minLength: 4)

                        HStack(spacing: 9) {
                            ZStack {
                                Circle()
                                    .fill(CirclePalette.blushSoft)
                                    .frame(width: 36, height: 36)
                                Image(systemName: "book.pages.fill")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(CirclePalette.inkBlack)
                            }

                            VStack(alignment: .leading, spacing: 1) {
                                Text(L.m(lang, en: "Pages read", id: "Halaman", nl: "Pagina's", fr: "Pages", de: "Seiten", zh: "页数进度", ja: "ページ進捗"))
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundStyle(CirclePalette.inkMuted)

                                Text("\(activeUnit.pagesReadCount)/\(activeUnit.totalPages) \(L.pageShort(lang))")
                                    .font(.system(size: 14.5, weight: .heavy, design: .rounded).monospacedDigit())
                                    .foregroundStyle(CirclePalette.coralRose)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 16)

                // Layered MustardGold Outer Dome + Pointed DeepTeal Inner Dome + Interactive 30-Juz Radial Dotted Arc!
                ZStack(alignment: .bottom) {
                    // Layer 1: MustardGold Convex Outer Dome + Radial Ticks + Floating Medallions
                    ZStack(alignment: .top) {
                        CircleConvexDomeShape(archRise: 46)
                            .fill(CirclePalette.mustardGold)

                        // Subtle radial tick marks along the MustardGold band
                        Canvas { ctx, size in
                            let cx = size.width * 0.5
                            let cy = size.height + 70
                            let r = size.height + 34
                            for step in -7...7 {
                                let deg = Double(step) * 5.2 - 90.0
                                let rad = deg * .pi / 180.0
                                let p1 = CGPoint(x: cx + CGFloat(cos(rad)) * (r - 12), y: cy + CGFloat(sin(rad)) * (r - 12))
                                let p2 = CGPoint(x: cx + CGFloat(cos(rad)) * r, y: cy + CGFloat(sin(rad)) * r)
                                var tick = Path()
                                tick.move(to: p1)
                                tick.addLine(to: p2)
                                ctx.stroke(tick, with: .color(CirclePalette.mustardShade), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            }
                        }
                        .allowsHitTesting(false)

                        // Floating Medallions on the Mustard Arch Rim
                        HStack {
                            // Left Medallion: Auto-Split ("Bagi Rata")
                            Button {
                                QuranHaptics.selection()
                                Task {
                                    await manager.autoAssignKhatamUnits()
                                    QuranHaptics.success()
                                }
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(CirclePalette.mustardShade)
                                        .frame(width: 42, height: 42)
                                    Image(systemName: "wand.and.stars")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(CirclePalette.inkBlack)
                                }
                            }
                            .buttonStyle(CircleBouncyButtonStyle())
                            .offset(y: 22)

                            Spacer()

                            // Center Crisp Cream Medallion: Claim / Unclaim Active Juz
                            Button {
                                if isActiveMine || isActiveUnclaimed {
                                    QuranHaptics.selection()
                                    Task {
                                        await manager.toggleClaimKhatamUnit(activeUnit.unitNumber)
                                        QuranHaptics.success()
                                    }
                                } else {
                                    QuranHaptics.light()
                                }
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(CirclePalette.creamCanvas)
                                        .frame(width: 48, height: 48)
                                    Image(systemName: isActiveMine ? "checkmark.seal.fill" : (isActiveUnclaimed ? "hand.tap.fill" : "person.fill"))
                                        .font(.system(size: 17, weight: .bold))
                                        .foregroundStyle(isActiveMine ? CirclePalette.deepTeal : CirclePalette.inkBlack)
                                }
                            }
                            .buttonStyle(CircleBouncyButtonStyle())
                            .offset(y: -4)

                            Spacer()

                            // Right Medallion: Open Full 30-Juz Matrix Page
                            Button {
                                QuranHaptics.selection()
                                pushSubroute(.portions)
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(CirclePalette.mustardShade)
                                        .frame(width: 42, height: 42)
                                    Image(systemName: "square.grid.2x2.fill")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(CirclePalette.inkBlack)
                                }
                            }
                            .buttonStyle(CircleBouncyButtonStyle())
                            .offset(y: 22)
                        }
                        .padding(.horizontal, 34)
                        .padding(.top, 10)
                    }
                    .frame(height: 252)

                    // Layer 2: Pointed DeepTeal Inner Dome + Interactive 30-Juz Dotted Arc + InkBlack CTA
                    ZStack(alignment: .top) {
                        CirclePointedInnerDomeShape(archRise: 50, pointerHeight: 9, pointerHalfWidth: 10)
                            .fill(CirclePalette.deepTeal)

                        VStack(spacing: 10) {
                            // Semi-Circular 30-Juz Dotted Arc Scrubber (Exact `00:42/02:32` Radial Arc Aesthetic!)
                            domeRadialJuzArcScrubber(plan: plan, activeUnit: activeUnit, myID: myID)
                                .frame(height: 76)
                                .padding(.top, 16)

                            Text("\(plan.completedPages) / \(plan.totalPages) \(L.pagesFull(lang))")
                                .font(.system(size: 15, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(CirclePalette.creamCanvas)
                                .contentTransition(.numericText())
                                .offset(y: -8)

                            // Bottom Action Controls inside DeepTeal Dome
                            HStack(spacing: 12) {
                                if isActiveUnclaimed {
                                    Button {
                                        QuranHaptics.selection()
                                        Task {
                                            await manager.toggleClaimKhatamUnit(activeUnit.unitNumber)
                                            QuranHaptics.success()
                                        }
                                    } label: {
                                        Text(L.m(lang, en: "Claim Juz \(activeUnit.unitNumber)", id: "Ambil Juz \(activeUnit.unitNumber)", nl: "Kies Juz \(activeUnit.unitNumber)", fr: "Prendre Juz \(activeUnit.unitNumber)", de: "Juz \(activeUnit.unitNumber) wählen", zh: "认领第\(activeUnit.unitNumber)卷", ja: "ジュズ\(activeUnit.unitNumber)を担当"))
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .foregroundStyle(CirclePalette.creamCanvas)
                                            .padding(.horizontal, 14)
                                            .frame(height: 44)
                                            .background(CirclePalette.deepTealSoft, in: Capsule(style: .continuous))
                                    }
                                    .buttonStyle(CircleBouncyButtonStyle())
                                }

                                Button {
                                    QuranHaptics.selection()
                                    let targetPage = min(activeUnit.endPage, activeUnit.startPage + activeUnit.pagesReadCount)
                                    openMushafPage(targetPage)
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "play.fill")
                                            .font(.system(size: 12, weight: .black))
                                        Text(
                                            L.m(
                                                lang,
                                                en: "Continue Reading",
                                                id: "Lanjut Baca",
                                                nl: "Verder lezen",
                                                fr: "Continuer la lecture",
                                                de: "Weiterlesen",
                                                zh: "继续诵读",
                                                ja: "続きを読む"
                                            )
                                        )
                                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                                    }
                                    .foregroundStyle(CirclePalette.creamCanvas)
                                    .padding(.horizontal, 22)
                                    .frame(height: 46)
                                    .background(CirclePalette.inkBlack, in: Capsule(style: .continuous))
                                }
                                .buttonStyle(CircleBouncyButtonStyle())
                            }
                            .padding(.bottom, 18)
                        }
                    }
                    .frame(height: 186)
                }
            } else {
                // Empty Khatam Starter in Same Playful Editorial Style
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        CircleTiltedStickerTag(
                            text: "#PatunganKhatam",
                            fill: CirclePalette.mustardGold,
                            angle: -4
                        )
                        Spacer()
                    }

                    Text(L.m(lang, en: "Start a Shared Khatam", id: "Mulai Patungan Khatam", nl: "Start Gezamenlijke Khatam", fr: "Démarrer un Khatam", de: "Gemeinsamen Khatam starten", zh: "开启共读计划", ja: "共同ハタムを始める"))
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(CirclePalette.inkBlack)

                    HStack(spacing: 10) {
                        Button {
                            QuranHaptics.selection()
                            Task {
                                await manager.startSharedMission(type: .khatam30Juz)
                                QuranHaptics.success()
                            }
                        } label: {
                            Text(L.m(lang, en: "30-Juz Khatam", id: "Khatam 30 Juz", nl: "30-Juz Khatam", fr: "30 Juz", de: "30 Juz", zh: "30卷通读", ja: "30ジュズ"))
                                .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                                .foregroundStyle(CirclePalette.creamCanvas)
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(CirclePalette.inkBlack, in: Capsule(style: .continuous))
                        }
                        .buttonStyle(CircleBouncyButtonStyle())

                        Button {
                            QuranHaptics.selection()
                            Task {
                                await manager.startSharedMission(type: .weeklyKahf)
                                QuranHaptics.success()
                            }
                        } label: {
                            Text(L.m(lang, en: "Friday Al-Kahf", id: "Jum'at Al-Kahfi", nl: "Al-Kahf", fr: "Al-Kahf", de: "Al-Kahf", zh: "山洞章", ja: "アル・カフフ"))
                                .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                                .foregroundStyle(CirclePalette.creamCanvas)
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(CirclePalette.deepTeal, in: Capsule(style: .continuous))
                        }
                        .buttonStyle(CircleBouncyButtonStyle())
                    }
                }
                .padding(22)
            }
        }
        .background(CirclePalette.creamCanvas)
        .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
    }

    private func domeRadialJuzArcScrubber(
        plan: FaithCircleKhatamPlan,
        activeUnit: FaithCircleKhatamUnit,
        myID: UUID
    ) -> some View {
        let totalCount = max(1, plan.units.count)
        let activeIdx = max(0, min(totalCount - 1, activeUnit.unitNumber - 1))

        return GeometryReader { geo in
            let w = geo.size.width
            let cx = w * 0.5
            let arcRadius = max(140, w * 0.60)
            let cy = arcRadius + 14
            let minDeg = -56.0
            let maxDeg = 56.0

            ZStack {
                Canvas { ctx, _ in
                    let step = totalCount > 1 ? (maxDeg - minDeg) / Double(totalCount - 1) : 0
                    let activeDeg = minDeg + Double(activeIdx) * step

                    // Left Solid White-Cream Arc up to Active Juz Knob
                    if activeIdx > 0 {
                        var arc = Path()
                        arc.addArc(
                            center: CGPoint(x: cx, y: cy),
                            radius: arcRadius,
                            startAngle: .degrees(minDeg - 90),
                            endAngle: .degrees(activeDeg - 90),
                            clockwise: false
                        )
                        ctx.stroke(
                            arc,
                            with: .color(CirclePalette.creamCanvas),
                            style: StrokeStyle(lineWidth: 5.5, lineCap: .round)
                        )
                    }

                    // 30 Juz Radial Dotted Capsule Ticks along the Curve
                    for i in 0..<totalCount {
                        let unit = plan.units[i]
                        let deg = minDeg + Double(i) * step
                        let rad = (deg - 90.0) * .pi / 180.0
                        let innerR = arcRadius - 4.5
                        let outerR = arcRadius + 4.5
                        let p1 = CGPoint(x: cx + CGFloat(cos(rad)) * innerR, y: cy + CGFloat(sin(rad)) * innerR)
                        let p2 = CGPoint(x: cx + CGFloat(cos(rad)) * outerR, y: cy + CGFloat(sin(rad)) * outerR)

                        var tick = Path()
                        tick.move(to: p1)
                        tick.addLine(to: p2)

                        let tickColor: Color = {
                            if unit.claimedByID == myID {
                                return CirclePalette.mustardGold
                            } else if unit.isCompleted || i <= activeIdx {
                                return CirclePalette.creamCanvas
                            } else {
                                return CirclePalette.mintSoft.opacity(0.45)
                            }
                        }()

                        ctx.stroke(
                            tick,
                            with: .color(tickColor),
                            style: StrokeStyle(lineWidth: unit.claimedByID == myID ? 4.2 : 3.4, lineCap: .round)
                        )
                    }

                    // Signature InkBlack Ring Knob with Cream Center Dot (Exact Left Screen `00:42/02:32` Knob!)
                    let knobRad = (activeDeg - 90.0) * .pi / 180.0
                    let kx = cx + CGFloat(cos(knobRad)) * arcRadius
                    let ky = cy + CGFloat(sin(knobRad)) * arcRadius
                    let outerRect = CGRect(x: kx - 11, y: ky - 11, width: 22, height: 22)
                    let innerRect = CGRect(x: kx - 3.5, y: ky - 3.5, width: 7, height: 7)
                    ctx.fill(Path(ellipseIn: outerRect), with: .color(CirclePalette.inkBlack))
                    ctx.fill(Path(ellipseIn: innerRect), with: .color(CirclePalette.creamCanvas))
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let pad: CGFloat = 28
                        let clampedX = min(max(pad, value.location.x), max(pad + 1, w - pad))
                        let ratio = (clampedX - pad) / max(1, w - pad * 2)
                        let idx = max(0, min(totalCount - 1, Int((ratio * CGFloat(totalCount - 1)).rounded())))
                        let nextUnit = plan.units[idx].unitNumber
                        if scrubbedUnitNumber != nextUnit {
                            QuranHaptics.selection()
                            withAnimation(CirclePalette.snappySpring) {
                                scrubbedUnitNumber = nextUnit
                                isDraggingDomeArc = true
                            }
                        }
                    }
                    .onEnded { _ in
                        isDraggingDomeArc = false
                    }
            )
        }
    }

    // MARK: - Section 4: Top-Notched Cream Sheet + CoralRose Shared Ayah & Manual Titip Doa Cards with Tilted Stickers

    private func notchedStickerAyahAndDoaSection(
        snap: FaithCircleDashboardSnapshot,
        lang: AppLanguage
    ) -> some View {
        let verses = snap.recentSharedAyahs.isEmpty
            ? (snap.latestSharedAyah.map { [$0] } ?? [])
            : snap.recentSharedAyahs

        return ZStack(alignment: .top) {
            // Outer Notched Cream Frame (Exact Bottom-Right Reference Sheet with Top Concave Divot!)
            VStack(spacing: 14) {
                // 4A. Shared Ayah of the Moment — Vibrant CoralRose Block + Tilted Stickers + Decorative Corner Loop
                sharedAyahCoralStickerCard(verses: verses, lang: lang)

                // 4B. Manual Free-Text Titip Doa + 0.8s Heartbeat Haptic "Tahan untuk Aamiin" InkBlack Pill
                manualDoaStickerCard(snap: snap, lang: lang)
            }
            .padding(.horizontal, 14)
            .padding(.top, 22)
            .padding(.bottom, 16)
            .background(
                CircleTopNotchedRoundedShape(cornerRadius: 36, notchWidth: 50, notchDepth: 11)
                    .fill(CirclePalette.creamCanvas)
            )

            // Cute Floating Capsule Droplet Nestled Inside the Top Notch
            Capsule(style: .continuous)
                .fill(CirclePalette.coralRose)
                .frame(width: 14, height: 5)
                .offset(y: 2)
        }
    }

    private func sharedAyahCoralStickerCard(
        verses: [FaithCircleSharedAyah],
        lang: AppLanguage
    ) -> some View {
        let safeIdx = verses.isEmpty ? 0 : min(max(0, verseIndex), verses.count - 1)
        let activeAyah: FaithCircleSharedAyah? = verses.isEmpty ? nil : verses[safeIdx]

        return ZStack(alignment: .topTrailing) {
            // Solid CoralRose Block + Hand-Drawn Decorative Corner Loop
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(CirclePalette.coralRose)
                .overlay(
                    CircleDecorativeCornerLoop()
                        .stroke(
                            CirclePalette.creamCanvas.opacity(0.28),
                            style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                )

            if let shared = activeAyah {
                let sObj = repository.surah(shared.surahNumber)
                let aObj = repository.ayah(surah: shared.surahNumber, ayah: shared.ayahNumber)
                let surahTitle = sObj?.displayTitle(for: lang, translationOnly: store.isTranslationOnlyActive) ?? "QS \(shared.surahNumber)"
                let cleanSurahTag = surahTitle.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "")
                let tagText = shared.reflectionTag.map { "#\($0.title(for: lang).replacingOccurrences(of: " ", with: ""))" } ?? "#PenyejukHati"

                VStack(alignment: .leading, spacing: 14) {
                    // Top Row: Overlapping Icon/Verse Badge + Tilted Sticker Tags + Open Mushaf Link
                    HStack(alignment: .center, spacing: 8) {
                        HStack(spacing: -8) {
                            ZStack {
                                Circle()
                                    .fill(CirclePalette.creamCanvas)
                                    .frame(width: 40, height: 40)
                                Image(systemName: "quote.opening")
                                    .font(.system(size: 14, weight: .black))
                                    .foregroundStyle(CirclePalette.inkBlack)
                            }

                            Text("\(shared.surahNumber):\(shared.ayahNumber)")
                                .font(.system(size: 11.5, weight: .heavy, design: .rounded).monospacedDigit())
                                .foregroundStyle(CirclePalette.creamCanvas)
                                .padding(.horizontal, 9)
                                .frame(height: 28)
                                .background(CirclePalette.inkBlack, in: Capsule(style: .continuous))
                        }

                        // Playful Tilted Sticker Tags (Exact Bottom-Right `#Accounting` / `#Math` Aesthetic!)
                        VStack(alignment: .leading, spacing: 3) {
                            CircleTiltedStickerTag(
                                text: tagText,
                                fill: CirclePalette.blushSoft,
                                textColor: CirclePalette.inkBlack,
                                angle: ayahStickerTiltToggle ? 5 : -6,
                                fontSize: 11
                            )

                            CircleTiltedStickerTag(
                                text: "#\(cleanSurahTag)",
                                fill: CirclePalette.mustardGold,
                                textColor: CirclePalette.inkBlack,
                                angle: ayahStickerTiltToggle ? -4 : 4.5,
                                fontSize: 10.5
                            )
                        }

                        Spacer(minLength: 4)

                        Button {
                            QuranHaptics.selection()
                            withAnimation(CirclePalette.bouncySpring) {
                                ayahStickerTiltToggle.toggle()
                            }
                            store.openSurah(shared.surahNumber, ayah: shared.ayahNumber, page: aObj?.page)
                        } label: {
                            VStack(alignment: .trailing, spacing: 2) {
                                Image(systemName: "arrow.up.right.square")
                                    .font(.system(size: 15, weight: .bold))
                                Text(L.m(lang, en: "Open", id: "Buka", nl: "Open", fr: "Lire", de: "Öffnen", zh: "阅读", ja: "開く"))
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(CirclePalette.creamCanvas)
                        }
                        .buttonStyle(CircleBouncyButtonStyle())
                    }

                    // Crisp Spacious Arabic Verse & Translation
                    if let arabic = aObj?.arabic, !store.isTranslationOnlyActive {
                        QuranArabicText(
                            text: arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: 22),
                            color: CirclePalette.creamCanvas,
                            lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 6),
                            lineLimit: 3
                        )
                        .padding(.top, 2)
                    }

                    if let tr = aObj?.translation(for: lang) {
                        Text("“\(tr)”")
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(CirclePalette.creamCanvas.opacity(0.94))
                            .lineSpacing(2.5)
                            .lineLimit(3)
                    }

                    HStack {
                        Text(
                            L.m(
                                lang,
                                en: "Shared by \(shared.senderName)",
                                id: "Dibagikan oleh \(shared.senderName)",
                                nl: "Gedeeld door \(shared.senderName)",
                                fr: "Partagé par \(shared.senderName)",
                                de: "Geteilt von \(shared.senderName)",
                                zh: "由 \(shared.senderName) 分享",
                                ja: "\(shared.senderName)さんが共有"
                            )
                        )
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(CirclePalette.inkBlack)
                        .padding(.horizontal, 11)
                        .frame(height: 26)
                        .background(CirclePalette.creamCanvas.opacity(0.90), in: Capsule(style: .continuous))

                        Spacer()

                        if verses.count > 1 {
                            HStack(spacing: 5) {
                                ForEach(0..<min(verses.count, 5), id: \.self) { idx in
                                    Button {
                                        QuranHaptics.selection()
                                        withAnimation(CirclePalette.bouncySpring) {
                                            verseIndex = idx
                                            ayahStickerTiltToggle.toggle()
                                        }
                                    } label: {
                                        Capsule(style: .continuous)
                                            .fill(idx == safeIdx ? CirclePalette.inkBlack : CirclePalette.creamCanvas.opacity(0.45))
                                            .frame(width: idx == safeIdx ? 16 : 6, height: 6)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(18)
                .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .onTapGesture {
                    QuranHaptics.selection()
                    withAnimation(CirclePalette.bouncySpring) {
                        ayahStickerTiltToggle.toggle()
                    }
                    store.openSurah(shared.surahNumber, ayah: shared.ayahNumber, page: aObj?.page)
                }
            } else {
                // Playful Invitation to Share First Verse from Mushaf
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        CircleTiltedStickerTag(
                            text: "#AyatPilihan",
                            fill: CirclePalette.blushSoft,
                            angle: -5
                        )
                        CircleTiltedStickerTag(
                            text: "#Widget",
                            fill: CirclePalette.mustardGold,
                            angle: 4
                        )
                        Spacer()
                    }

                    Text(
                        L.m(
                            lang,
                            en: "Share an Ayah from the Mushaf",
                            id: "Bagikan Ayat dari Mushaf",
                            nl: "Deel een Ayah uit de Mushaf",
                            fr: "Partagez un verset du Mushaf",
                            de: "Teile eine Ayah aus dem Mushaf",
                            zh: "从古兰经页面分享一节经文",
                            ja: "ムスハフから聖句をシェア"
                        )
                    )
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(CirclePalette.creamCanvas)

                    Text(
                        L.m(
                            lang,
                            en: "Long-press any verse while reading to pin it to your Circle and Home Screen Widget.",
                            id: "Tekan tahan ayat mana saja di Mushaf untuk menampilkannya di Circle & Widget temanmu.",
                            nl: "Houd een vers ingedrukt om het te delen met je Circle en Widget.",
                            fr: "Maintenez un verset appuyé pour l’épingler au Cercle et au Widget.",
                            de: "Halte einen Vers gedrückt, um ihn im Kreis und Widget anzupinnen.",
                            zh: "阅读时长按任意经文即可同步至共修圈与桌面小组件。",
                            ja: "読書中に節を長押しするとサークルとウィジェットに共有できます。"
                        )
                    )
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(CirclePalette.creamCanvas.opacity(0.90))
                }
                .padding(18)
            }
        }
    }

    // MARK: - 4B: Manual Free-Text "Titip Doa" + Tactile `inkBlack` 0.8s Heartbeat Haptic "Aamiin" Pill

    private func manualDoaStickerCard(
        snap: FaithCircleDashboardSnapshot,
        lang: AppLanguage
    ) -> some View {
        let myID = snap.profile.id
        let myExisting = snap.prayerRequests.first(where: { $0.userID == myID })

        return VStack(alignment: .leading, spacing: 14) {
            // Top Header with Tilted Stickers + Morphing `+ Write` Button
            HStack(alignment: .center, spacing: 8) {
                CircleTiltedStickerTag(
                    text: L.m(lang, en: "#Prayers", id: "#TitipDoa", nl: "#Dua", fr: "#Invocations", de: "#Dua", zh: "#祈祷心愿", ja: "#ドゥアー"),
                    fill: CirclePalette.coralRose,
                    textColor: CirclePalette.creamCanvas,
                    angle: -5
                )

                CircleTiltedStickerTag(
                    text: "#Aamiin",
                    fill: CirclePalette.mustardGold,
                    textColor: CirclePalette.inkBlack,
                    angle: 4
                )

                Spacer(minLength: 4)

                if !isComposingPrayer {
                    Button {
                        QuranHaptics.selection()
                        manualPrayerDraft = myExisting?.customText ?? ""
                        withAnimation(CirclePalette.bouncySpring) {
                            isComposingPrayer = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            isPrayerFieldFocused = true
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: myExisting == nil ? "plus" : "pencil")
                                .font(.system(size: 11, weight: .black))
                            Text(
                                myExisting == nil
                                    ? L.m(lang, en: "Write Dua", id: "Tulis Doa", nl: "Schrijf", fr: "Écrire", de: "Schreiben", zh: "写下祈祷", ja: "祈りを書く")
                                    : L.m(lang, en: "Edit Dua", id: "Ubah Doa", nl: "Wijzig", fr: "Modifier", de: "Ändern", zh: "修改祈祷", ja: "編集")
                            )
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                        }
                        .foregroundStyle(CirclePalette.creamCanvas)
                        .padding(.horizontal, 13)
                        .frame(height: 32)
                        .background(CirclePalette.inkBlack, in: Capsule(style: .continuous))
                        .matchedGeometryEffect(id: "editorialManualDoaMorph", in: prayerComposerNS)
                    }
                    .buttonStyle(CircleBouncyButtonStyle())
                }
            }

            // Inline Morphing Manual Free-Text Prayer Composer (Zero Forced Templates!)
            if isComposingPrayer {
                VStack(alignment: .leading, spacing: 10) {
                    TextField(
                        L.m(
                            lang,
                            en: "Write your personal prayer for the Circle...",
                            id: "Tulis doa yang ingin diaminkan sahabat Circle...",
                            nl: "Schrijf jouw persoonlijke smeekbede...",
                            fr: "Écrivez votre invocation personnelle...",
                            de: "Schreibe dein persönliches Bittgebet...",
                            zh: "写下你希望伙伴们共同说阿敏的祈祷...",
                            ja: "みんなにアーミーンしてほしい祈りを書く..."
                        ),
                        text: $manualPrayerDraft,
                        axis: .vertical
                    )
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(CirclePalette.inkBlack)
                    .lineLimit(2...4)
                    .focused($isPrayerFieldFocused)
                    .onChange(of: manualPrayerDraft) { _, next in
                        if next.count > 160 {
                            manualPrayerDraft = String(next.prefix(160))
                        }
                    }

                    HStack {
                        Text("\(manualPrayerDraft.count)/160")
                            .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(CirclePalette.inkMuted)

                        Spacer()

                        Button {
                            QuranHaptics.light()
                            isPrayerFieldFocused = false
                            withAnimation(CirclePalette.bouncySpring) {
                                isComposingPrayer = false
                            }
                        } label: {
                            Text(L.m(lang, en: "Cancel", id: "Batal", nl: "Sluit", fr: "Annuler", de: "Abbrechen", zh: "取消", ja: "閉じる"))
                                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                .foregroundStyle(CirclePalette.inkMuted)
                                .padding(.horizontal, 12)
                                .frame(height: 32)
                        }
                        .buttonStyle(.plain)

                        let cleanDraft = manualPrayerDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        Button {
                            guard !cleanDraft.isEmpty else { return }
                            QuranHaptics.selection()
                            isPrayerFieldFocused = false
                            Task {
                                await manager.setMyPrayerRequest(customText: cleanDraft)
                                QuranHaptics.success()
                                withAnimation(CirclePalette.bouncySpring) {
                                    isComposingPrayer = false
                                }
                            }
                        } label: {
                            Text(L.m(lang, en: "Share Dua", id: "Kirim Doa", nl: "Deel", fr: "Publier", de: "Teilen", zh: "发布", ja: "共有"))
                                .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                                .foregroundStyle(CirclePalette.creamCanvas)
                                .padding(.horizontal, 16)
                                .frame(height: 34)
                                .background(
                                    cleanDraft.isEmpty ? CirclePalette.inkBlack.opacity(0.35) : CirclePalette.inkBlack,
                                    in: Capsule(style: .continuous)
                                )
                        }
                        .buttonStyle(CircleBouncyButtonStyle())
                        .disabled(cleanDraft.isEmpty)
                    }
                }
                .padding(14)
                .background(CirclePalette.creamCanvas, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .matchedGeometryEffect(id: "editorialManualDoaMorph", in: prayerComposerNS)
            }

            if snap.prayerRequests.isEmpty && !isComposingPrayer {
                Text(
                    L.m(
                        lang,
                        en: "Tap Write Dua to share a personal prayer so friends can hold to say Aamiin.",
                        id: "Ketuk Tulis Doa untuk menulis doa pribadi agar diaminkan bersama oleh sahabat Circle.",
                        nl: "Tik op Schrijf om een persoonlijke dua te delen.",
                        fr: "Touchez Écrire pour confier une invocation à vos proches.",
                        de: "Tippe auf Schreiben, um ein persönliches Bittgebet zu teilen.",
                        zh: "轻点“写下祈祷”，让伙伴们长按为你送上阿敏。",
                        ja: "「祈りを書く」から個人の祈りを共有できます。"
                    )
                )
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(CirclePalette.inkMuted)
            } else {
                VStack(spacing: 10) {
                    ForEach(Array(snap.prayerRequests.enumerated()), id: \.element.id) { idx, req in
                        FaithCircleEditorialPrayerCardRow(
                            request: req,
                            colorIndex: idx,
                            isMine: req.userID == myID,
                            lang: lang
                        ) {
                            await manager.sayAamiin(to: req.id)
                        }
                    }
                }
            }
        }
        .padding(18)
        .background(CirclePalette.warmSand, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    // MARK: - Navigation Helpers

    private func pushSubroute(_ sub: FaithCircleSubroute) {
        if !circlePath.contains(sub) {
            circlePath.append(sub)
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

// MARK: - 2. Editorial Prayer Row with `0.8s` Long-Press Heartbeat Haptic `inkBlack` Pill

private struct FaithCircleEditorialPrayerCardRow: View {
    let request: FaithCirclePrayerRequest
    let colorIndex: Int
    let isMine: Bool
    let lang: AppLanguage
    let onCompleteAamiin: () async -> Void

    @State private var isPressing: Bool = false
    @State private var holdProgress: CGFloat = 0.0
    @State private var heartPulse: CGFloat = 1.0
    @State private var holdTimerTask: Task<Void, Never>? = nil

    private let holdDuration: Double = 0.80

    var body: some View {
        let avatarFill = CirclePalette.avatarBlockColor(index: colorIndex)
        let initials = String(request.userName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2)).uppercased()

        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 9) {
                ZStack {
                    Circle()
                        .fill(avatarFill)
                        .frame(width: 32, height: 32)
                    Text(initials)
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(CirclePalette.inkBlack)
                }

                Text(request.userName)
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(CirclePalette.inkBlack)

                Spacer()

                if isMine && request.aamiinCount > 0 {
                    Text(
                        L.m(
                            lang,
                            en: "\(request.aamiinCount) said Aamiin",
                            id: "\(request.aamiinCount) sahabat mengaminkan",
                            nl: "\(request.aamiinCount) zeiden Aamiin",
                            fr: "\(request.aamiinCount) ont dit Aamiin",
                            de: "\(request.aamiinCount) sagten Aamiin",
                            zh: "\(request.aamiinCount) 位伙伴说了阿敏",
                            ja: "\(request.aamiinCount)人がアーミーン"
                        )
                    )
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(CirclePalette.deepTeal)
                    .padding(.horizontal, 9)
                    .frame(height: 22)
                    .background(CirclePalette.mintSoft, in: Capsule(style: .continuous))
                }
            }

            Text(request.displayBody(for: lang))
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(CirclePalette.inkBlack)
                .lineSpacing(2.5)
                .fixedSize(horizontal: false, vertical: true)

            // Tactile InkBlack Long-Press "Tahan untuk Aamiin" Pill
            HStack {
                if request.hasCurrentUserSaidAamiin {
                    HStack(spacing: 6) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(CirclePalette.coralRose)
                            .scaleEffect(heartPulse)

                        Text("Aamiin · \(request.aamiinCount)")
                            .font(.system(size: 12.5, weight: .heavy, design: .rounded).monospacedDigit())
                            .foregroundStyle(CirclePalette.inkBlack)
                            .contentTransition(.numericText())
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 36)
                    .background(CirclePalette.mustardGold, in: Capsule(style: .continuous))
                } else {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule(style: .continuous)
                                .fill(CirclePalette.inkBlack)

                            // Smooth Warm MustardGold Progress Sweep on 0.8s Hold!
                            Capsule(style: .continuous)
                                .fill(CirclePalette.mustardGold)
                                .frame(width: geo.size.width * holdProgress)

                            HStack(spacing: 6) {
                                Image(systemName: isPressing ? "heart.fill" : "hand.tap.fill")
                                    .font(.system(size: 11.5, weight: .bold))
                                    .foregroundStyle(holdProgress > 0.45 ? CirclePalette.inkBlack : CirclePalette.coralRose)
                                    .scaleEffect(heartPulse)

                                Text(
                                    L.m(
                                        lang,
                                        en: "Hold for Aamiin · \(request.aamiinCount)",
                                        id: "Tahan untuk Aamiin · \(request.aamiinCount)",
                                        nl: "Houd vast voor Aamiin · \(request.aamiinCount)",
                                        fr: "Maintenir Aamiin · \(request.aamiinCount)",
                                        de: "Halten für Aamiin · \(request.aamiinCount)",
                                        zh: "长按说阿敏 · \(request.aamiinCount)",
                                        ja: "長押しでアーミーン · \(request.aamiinCount)"
                                    )
                                )
                                .font(.system(size: 12.5, weight: .heavy, design: .rounded).monospacedDigit())
                                .foregroundStyle(holdProgress > 0.55 ? CirclePalette.inkBlack : CirclePalette.creamCanvas)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(width: 206, height: 38)
                    .scaleEffect(isPressing ? 0.96 : 1.0)
                    .contentShape(Capsule(style: .continuous))
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in
                                if !isPressing {
                                    beginHold()
                                }
                            }
                            .onEnded { _ in
                                cancelHoldIfIncomplete()
                            }
                    )
                }

                Spacer(minLength: 0)
            }
        }
        .padding(15)
        .background(CirclePalette.creamCanvas, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    @MainActor
    private func beginHold() {
        guard !request.hasCurrentUserSaidAamiin else { return }
        isPressing = true
        FaithCircleHeartbeatHaptics.shared.startHoldHeartbeat()

        withAnimation(.linear(duration: holdDuration)) {
            holdProgress = 1.0
        }
        withAnimation(.easeInOut(duration: 0.24).repeatCount(3, autoreverses: true)) {
            heartPulse = 1.28
        }

        holdTimerTask?.cancel()
        holdTimerTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(holdDuration * 1_000_000_000))
            guard !Task.isCancelled, isPressing else { return }
            isPressing = false
            FaithCircleHeartbeatHaptics.shared.playAamiinCompletionBloom()
            withAnimation(CirclePalette.bouncySpring) {
                heartPulse = 1.0
            }
            await onCompleteAamiin()
        }
    }

    @MainActor
    private func cancelHoldIfIncomplete() {
        guard isPressing else { return }
        isPressing = false
        holdTimerTask?.cancel()
        holdTimerTask = nil
        FaithCircleHeartbeatHaptics.shared.stopHoldHeartbeat()
        withAnimation(CirclePalette.bouncySpring) {
            holdProgress = 0.0
            heartPulse = 1.0
        }
    }
}

// MARK: - 3. Gentle Color-Blocked Nudge Half-Sheet (`presentationDetents([.height(296)])`)

private struct FaithCircleColorBlockNudgeHalfSheet: View {
    let member: FaithCircleMemberRing
    @ObservedObject var manager: FaithCircleManager
    let lang: AppLanguage
    @Environment(\.dismiss) private var dismiss

    @State private var sentPreset: FaithCircleNudgePreset? = nil

    private func pillFill(for index: Int) -> Color {
        switch index % 4 {
        case 0: return CirclePalette.mintSoft
        case 1: return CirclePalette.blushSoft
        case 2: return CirclePalette.mustardGold
        default: return CirclePalette.warmSand
        }
    }

    var body: some View {
        let remaining = manager.remainingNudgeCooldown(for: member.id)

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(CirclePalette.coralRose)
                        .frame(width: 40, height: 40)
                    Text(member.initials)
                        .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                        .foregroundStyle(CirclePalette.creamCanvas)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(member.displayName)
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundStyle(CirclePalette.inkBlack)

                    Text(
                        remaining > 0
                            ? L.m(lang, en: "Cooldown · \(remaining)s", id: "Terkirim · tunggu \(remaining)d", nl: "Wacht \(remaining)s", fr: "Patientez \(remaining)s", de: "Warte \(remaining)s", zh: "已发送 · \(remaining)秒", ja: "送信済 · \(remaining)秒")
                            : L.m(lang, en: "Send a gentle reminder", id: "Kirim sapaan semangat", nl: "Stuur een zachte groet", fr: "Envoyer un rappel doux", de: "Sanfte Erinnerung senden", zh: "发送一句温暖鼓励", ja: "優しい励ましを送る")
                    )
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(CirclePalette.inkMuted)
                }

                Spacer()

                CircleTiltedStickerTag(
                    text: "\(Int((member.completionRatio * 100).rounded()))%",
                    fill: CirclePalette.mustardGold,
                    angle: 5
                )
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(Array(FaithCircleNudgePreset.allCases.enumerated()), id: \.element.id) { idx, preset in
                    let isSent = (sentPreset == preset)
                    Button {
                        guard remaining == 0 else {
                            QuranHaptics.light()
                            return
                        }
                        QuranHaptics.selection()
                        Task {
                            let ok = await manager.sendNudge(to: member.id, preset: preset)
                            if ok {
                                QuranHaptics.success()
                                withAnimation(CirclePalette.bouncySpring) {
                                    sentPreset = preset
                                }
                                try? await Task.sleep(nanoseconds: 650_000_000)
                                dismiss()
                            }
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: isSent ? "checkmark.circle.fill" : preset.systemIcon)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(isSent ? CirclePalette.creamCanvas : CirclePalette.inkBlack)
                                Spacer()
                            }

                            Text(preset.title(for: lang))
                                .font(.system(size: 13, weight: .heavy, design: .rounded))
                                .foregroundStyle(isSent ? CirclePalette.creamCanvas : CirclePalette.inkBlack)
                                .multilineTextAlignment(.leading)
                                .lineLimit(2)
                        }
                        .padding(13)
                        .frame(maxWidth: .infinity, minHeight: 78, alignment: .topLeading)
                        .background(
                            isSent ? CirclePalette.deepTeal : pillFill(for: idx),
                            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                        )
                        .opacity(remaining > 0 && !isSent ? 0.55 : 1.0)
                    }
                    .buttonStyle(CircleBouncyButtonStyle())
                    .disabled(remaining > 0)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(CirclePalette.creamCanvas)
    }
}

// MARK: - 4. Full 30-Juz Editorial Color-Block Matrix Subpage (`FaithCirclePortionsPageView`)

struct FaithCirclePortionsPageView: View {
    @ObservedObject var manager: FaithCircleManager
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    private var isDarkResolved: Bool {
        switch appearance {
        case .light: return false
        case .dark: return true
        case .system: return systemScheme == .dark
        }
    }

    var body: some View {
        let lang = store.language
        let snap = manager.snapshot
        let plan = snap.khatamPlan
        let myID = snap.profile.id
        let isDark = isDarkResolved

        ZStack(alignment: .top) {
            CirclePalette.pageCanvas(isDark: isDark)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    if let plan {
                        // Color-Blocked Summary Banner
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(plan.missionType.title(for: lang))
                                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                                    .foregroundStyle(CirclePalette.creamCanvas)

                                Text("\(plan.completedUnitsCount)/\(plan.units.count) · \(plan.completedPages)/\(plan.totalPages) \(L.pagesFull(lang))")
                                    .font(.system(size: 12.5, weight: .semibold, design: .rounded).monospacedDigit())
                                    .foregroundStyle(CirclePalette.mintSoft)
                            }

                            Spacer()

                            Button {
                                QuranHaptics.selection()
                                Task {
                                    await manager.autoAssignKhatamUnits()
                                    QuranHaptics.success()
                                }
                            } label: {
                                Text(L.m(lang, en: "Auto-Split", id: "Bagi Rata", nl: "Verdeel", fr: "Répartir", de: "Aufteilen", zh: "自动均分", ja: "自動割当"))
                                    .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                                    .foregroundStyle(CirclePalette.inkBlack)
                                    .padding(.horizontal, 14)
                                    .frame(height: 36)
                                    .background(CirclePalette.mustardGold, in: Capsule(style: .continuous))
                            }
                            .buttonStyle(CircleBouncyButtonStyle())
                        }
                        .padding(18)
                        .background(CirclePalette.deepTeal, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 11), GridItem(.flexible(), spacing: 11)], spacing: 11) {
                            ForEach(plan.units) { unit in
                                colorBlockJuzCell(unit: unit, plan: plan, myID: myID, lang: lang)
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 48)
                .quranAdaptiveCanvasColumn()
            }
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            FaithCircleEditorialSubpageBar(
                title: L.m(lang, en: "30-Juz Portions", id: "Pembagian Juz", nl: "Juz-verdeling", fr: "Portions Juz", de: "Juz-Aufteilung", zh: "共读分配", ja: "ジュズ分担"),
                isDark: isDark,
                lang: lang,
                onBack: { dismiss() }
            )
        }
    }

    private func colorBlockJuzCell(
        unit: FaithCircleKhatamUnit,
        plan: FaithCircleKhatamPlan,
        myID: UUID,
        lang: AppLanguage
    ) -> some View {
        let isMine = (unit.claimedByID == myID)
        let isClaimedByOther = (unit.claimedByID != nil && !isMine)

        let cardFill: Color = {
            if unit.isCompleted { return CirclePalette.mintSoft }
            if isMine { return CirclePalette.mustardGold }
            if isClaimedByOther { return CirclePalette.blushSoft }
            return CirclePalette.warmSand
        }()

        let title = plan.missionType == .khatam30Juz
            ? "Juz \(unit.unitNumber)"
            : L.m(lang, en: "Part \(unit.unitNumber)", id: "Bagian \(unit.unitNumber)", nl: "Deel \(unit.unitNumber)", fr: "Partie \(unit.unitNumber)", de: "Teil \(unit.unitNumber)", zh: "第\(unit.unitNumber)部分", ja: "パート\(unit.unitNumber)")

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(CirclePalette.inkBlack)

                Spacer()

                if unit.isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(CirclePalette.deepTeal)
                } else if isMine {
                    Button {
                        QuranHaptics.selection()
                        openMushafPage(min(unit.endPage, unit.startPage + unit.pagesReadCount))
                    } label: {
                        Text(L.m(lang, en: "Read", id: "Baca", nl: "Lees", fr: "Lire", de: "Lesen", zh: "读", ja: "読む"))
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundStyle(CirclePalette.creamCanvas)
                            .padding(.horizontal, 10)
                            .frame(height: 24)
                            .background(CirclePalette.inkBlack, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("\(L.pageShort(lang)) \(unit.startPage)–\(unit.endPage) · \(unit.pagesReadCount)/\(unit.totalPages)")
                .font(.system(size: 11.5, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(CirclePalette.inkMuted)

            Text(
                isMine
                    ? L.m(lang, en: "Your portion", id: "Bagianmu", nl: "Jouw deel", fr: "Votre part", de: "Dein Teil", zh: "你的部分", ja: "担当中")
                    : (unit.claimedByName ?? L.m(lang, en: "Tap to claim", id: "Ketuk untuk ambil", nl: "Tik", fr: "Prendre", de: "Wählen", zh: "轻点认领", ja: "タップで担当"))
            )
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(isMine ? CirclePalette.inkBlack : (isClaimedByOther ? CirclePalette.coralShade : CirclePalette.deepTeal))
            .lineLimit(1)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardFill, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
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

// MARK: - 5. Handle-Free `.quranDrawer` Sheets Styled in Editorial Color-Block (`Join` & `Share Ayah`)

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
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(CirclePalette.inkBlack)
                .padding(.horizontal, 14)
                .frame(height: 46)
                .background(CirclePalette.warmSand, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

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
                    .tint(CirclePalette.deepTeal)
                }

                if let err = manager.lastErrorMessage {
                    Text(err)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(CirclePalette.coralRose)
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
                            ProgressView().tint(CirclePalette.creamCanvas)
                        }
                        Text(L.m(lang, en: "Join Circle", id: "Masuk Circle", nl: "Neem deel", fr: "Rejoindre", de: "Beitreten", zh: "确认加入", ja: "参加する"))
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                    }
                    .foregroundStyle(CirclePalette.creamCanvas)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(
                        code.count == 6 ? CirclePalette.inkBlack : CirclePalette.inkBlack.opacity(0.35),
                        in: Capsule(style: .continuous)
                    )
                }
                .buttonStyle(CircleBouncyButtonStyle())
                .disabled(code.count < 6 || manager.isSyncing)
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 14)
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
    @Environment(\.quranDismiss) private var dismiss

    let surahNumber: Int
    let ayahNumber: Int

    @State private var selectedTag: FaithCircleReflectionTag? = .calming
    @State private var isSharing: Bool = false

    var body: some View {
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
                // CoralRose Preview Card Matching the Circle Wall!
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        if let tag = selectedTag {
                            CircleTiltedStickerTag(
                                text: "#\(tag.title(for: lang).replacingOccurrences(of: " ", with: ""))",
                                fill: CirclePalette.blushSoft,
                                angle: -5
                            )
                        }
                        Spacer()
                        Text("\(surahNumber):\(ayahNumber)")
                            .font(.system(size: 11.5, weight: .heavy, design: .rounded).monospacedDigit())
                            .foregroundStyle(CirclePalette.creamCanvas)
                            .padding(.horizontal, 9)
                            .frame(height: 24)
                            .background(CirclePalette.inkBlack, in: Capsule(style: .continuous))
                    }

                    if let arabic = ayahObj?.arabic, !store.isTranslationOnlyActive {
                        QuranArabicText(
                            text: arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: 20),
                            color: CirclePalette.creamCanvas,
                            lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 5),
                            lineLimit: 2
                        )
                    }

                    if let tr = ayahObj?.translation(for: lang) {
                        Text(tr)
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(CirclePalette.creamCanvas.opacity(0.92))
                            .lineSpacing(2)
                            .lineLimit(2)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(CirclePalette.coralRose, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(FaithCircleReflectionTag.allCases) { tag in
                            let active = (selectedTag == tag)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(CirclePalette.bouncySpring) {
                                    selectedTag = active ? nil : tag
                                }
                            } label: {
                                Text("#\(tag.title(for: lang))")
                                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(CirclePalette.inkBlack)
                                    .padding(.horizontal, 13)
                                    .frame(height: 34)
                                    .background(
                                        active ? CirclePalette.mustardGold : CirclePalette.warmSand,
                                        in: Capsule(style: .continuous)
                                    )
                            }
                            .buttonStyle(CircleBouncyButtonStyle())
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
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(CirclePalette.creamCanvas)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(CirclePalette.inkBlack, in: Capsule(style: .continuous))
                }
                .buttonStyle(CircleBouncyButtonStyle())
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 14)
        }
    }
}
