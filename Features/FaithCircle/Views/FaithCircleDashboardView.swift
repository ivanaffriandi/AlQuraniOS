import SwiftUI
import UIKit

// MARK: - 1. Main Private Faith Circle (Halaqah) Dashboard View

struct FaithCircleDashboardView: View {
    @ObservedObject var manager: FaithCircleManager
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    var isModalSheet: Bool = true

    @State private var showInviteSheet: Bool = false
    @State private var showSettingsSheet: Bool = false
    @State private var showKhatamSheet: Bool = false
    @State private var showSetPrayerSheet: Bool = false
    @State private var selectedNudgeMember: FaithCircleMemberRing? = nil

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private let circleSpring = Animation.spring(response: 0.35, dampingFraction: 0.82)

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let snap = manager.snapshot

        NavigationStack {
            applyDashboardSheets(
                to: dashboardCanvas(snap: snap, tokens: t, lang: lang)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        dashboardToolbar(snap: snap, tokens: t, lang: lang)
                    },
                lang: lang
            )
        }
    }

    private func dashboardCanvas(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        ZStack {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    if let room = snap.circle {
                        livePresenceAndFajrSection(snap: snap, tokens: t, lang: lang)
                        dailyAccountabilityRingsCard(room: room, snap: snap, tokens: t, lang: lang)
                        sharedKhatamMissionCard(snap: snap, tokens: t, lang: lang)
                        sharedAyahOfTheMomentCard(snap: snap, tokens: t, lang: lang)
                        titipDoaWallSection(snap: snap, tokens: t, lang: lang)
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
                .padding(.top, 10)
                .padding(.bottom, 34)
                .quranAdaptiveCanvasColumn()
            }
            .refreshable {
                await manager.refreshSilently()
            }
        }
    }

    @ToolbarContentBuilder
    private func dashboardToolbar(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            dashboardLeadingTitle(snap: snap, tokens: t, lang: lang)
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            if snap.circle != nil {
                Button {
                    QuranHaptics.selection()
                    showInviteSheet = true
                } label: {
                    Image(systemName: "qrcode")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                }
                .accessibilityLabel(L.m(lang, en: "Invite Friends", id: "Undang Sahabat", nl: "Uitnodigen", fr: "Inviter", de: "Einladen", zh: "邀请好友", ja: "招待"))

                Button {
                    QuranHaptics.selection()
                    showSettingsSheet = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                }
                .accessibilityLabel(L.m(lang, en: "Circle & Privacy", id: "Halaqah & Privasi", nl: "Instellingen", fr: "Réglages", de: "Einstellungen", zh: "设置与隐私", ja: "設定とプライバシー"))
            }

            if isModalSheet {
                Button {
                    QuranHaptics.light()
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(t.secondaryInk)
                }
            }
        }
    }

    @ViewBuilder
    private func dashboardLeadingTitle(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        if let room = snap.circle {
            HStack(spacing: 6) {
                Text(room.name)
                    .font(.system(size: 16.5, weight: .bold, design: .rounded))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                if room.isLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                }

                Text("\(snap.members.count)/\(room.maxMembers)")
                    .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(t.accent)
                    .padding(.horizontal, 7.5)
                    .frame(height: 21)
                    .background(t.accent.opacity(isDarkResolved ? 0.18 : 0.11), in: Capsule())
            }
        } else {
            Text(
                L.m(
                    lang,
                    en: "Faith Circle",
                    id: "Halaqah",
                    nl: "Geloofskring",
                    fr: "Cercle de Foi",
                    de: "Glaubenskreis",
                    zh: "私密共修圈",
                    ja: "信仰サークル"
                )
            )
            .font(.system(size: 16.5, weight: .bold, design: .rounded))
            .foregroundStyle(t.primaryInk)
        }
    }

    private func applyDashboardSheets<Content: View>(to content: Content, lang: AppLanguage) -> some View {
        let batch1 = content
            .sheet(isPresented: $showInviteSheet) {
                FaithCircleInviteSheet(manager: manager, lang: lang)
                    .environment(\.quranTheme, theme)
                    .environment(\.quranAppearance, appearance)
            }
            .sheet(isPresented: $showSettingsSheet) {
                FaithCircleSettingsSheet(manager: manager, lang: lang)
                    .environment(\.quranTheme, theme)
                    .environment(\.quranAppearance, appearance)
            }
            .sheet(isPresented: $showKhatamSheet) {
                FaithCircleKhatamClaimSheet(manager: manager, lang: lang) { targetPage in
                    showKhatamSheet = false
                    openMushafPage(targetPage)
                }
                .environmentObject(repository)
                .environment(\.quranTheme, theme)
                .environment(\.quranAppearance, appearance)
            }

        return batch1
            .sheet(isPresented: $showSetPrayerSheet) {
                FaithCircleSetPrayerSheet(manager: manager, lang: lang)
                    .environment(\.quranTheme, theme)
                    .environment(\.quranAppearance, appearance)
            }
            .sheet(item: $selectedNudgeMember) { peer in
                FaithCircleMemberNudgeSheet(
                    manager: manager,
                    member: peer,
                    lang: lang
                )
                .environment(\.quranTheme, theme)
                .environment(\.quranAppearance, appearance)
                .presentationDetents([.height(280)])
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $manager.showJoinSheetFromDeepLink) {
                FaithCircleJoinConfirmationSheet(
                    manager: manager,
                    defaultDisplayName: store.userDisplayName,
                    lang: lang
                )
                .environment(\.quranTheme, theme)
                .environment(\.quranAppearance, appearance)
                .presentationDetents([.height(390), .medium])
            }
    }

    // MARK: - Section 1: Halaqah Live Presence Pill & Fajr Awake Solidarity Pulse

    @ViewBuilder
    private func livePresenceAndFajrSection(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let activeReaders = snap.members.filter(\.isReadingQuranNow)
        let myMember = snap.members.first(where: \.isCurrentUser)
        let amAwakeForFajr = myMember?.awakeForFajr ?? false
        let awakeFajrPeers = snap.members.filter(\.awakeForFajr)
        let showFajrStrip = manager.isWithinFajrSolidarityWindow || !awakeFajrPeers.isEmpty

        if !activeReaders.isEmpty || showFajrStrip {
            VStack(alignment: .leading, spacing: 8) {
                if !activeReaders.isEmpty {
                    HStack(spacing: 9) {
                        ZStack {
                            Circle()
                                .fill(Color.green.opacity(0.24))
                                .frame(width: 16, height: 16)
                            Circle()
                                .fill(Color.green)
                                .frame(width: 7.5, height: 7.5)
                        }

                        Text(livePresenceCopy(readers: activeReaders, lang: lang))
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)

                        Spacer(minLength: 4)

                        if let firstSurah = activeReaders.compactMap(\.activeSurahNumber).first,
                           let sObj = repository.surah(firstSurah) {
                            Text(sObj.name)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 8)
                                .frame(height: 22)
                                .background(t.accent.opacity(0.12), in: Capsule())
                        }
                    }
                    .padding(.horizontal, 13)
                    .frame(height: 38)
                    .background(
                        Capsule(style: .continuous)
                            .fill(t.elevatedSurface)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(Color.green.opacity(isDarkResolved ? 0.34 : 0.24), lineWidth: 0.9)
                            )
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if showFajrStrip {
                    HStack(spacing: 10) {
                        Image(systemName: "sunrise.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(t.softGold)

                        Text(
                            awakeFajrPeers.isEmpty
                                ? L.m(lang, en: "Quiet Fajr solidarity", id: "Solidaritas Subuh & Tahajud", nl: "Fajr-verbondenheid", fr: "Solidarité du Fajr", de: "Fajr-Verbundenheit", zh: "晨礼静谧相伴", ja: "ファジュルの静かな連帯")
                                : L.m(
                                    lang,
                                    en: "\(awakeFajrPeers.count) awake for Fajr today",
                                    id: "\(awakeFajrPeers.count) sahabat bangun Subuh hari ini",
                                    nl: "\(awakeFajrPeers.count) wakker voor Fajr",
                                    fr: "\(awakeFajrPeers.count) éveillés pour Fajr",
                                    de: "\(awakeFajrPeers.count) wach zum Fajr",
                                    zh: "今日已有 \(awakeFajrPeers.count) 人晨礼打卡",
                                    ja: "今日\(awakeFajrPeers.count)人がファジュルに起床"
                                )
                        )
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)

                        Spacer(minLength: 6)

                        Button {
                            guard !amAwakeForFajr else { return }
                            QuranHaptics.success()
                            Task {
                                await manager.checkInAwakeForFajr()
                            }
                        } label: {
                            HStack(spacing: 4.5) {
                                Image(systemName: amAwakeForFajr ? "checkmark.circle.fill" : "sparkles")
                                    .font(.system(size: 11, weight: .semibold))
                                Text(
                                    amAwakeForFajr
                                        ? L.m(lang, en: "Awake", id: "Hadir", nl: "Wakker", fr: "Éveillé", de: "Wach", zh: "已打卡", ja: "起床済")
                                        : L.m(lang, en: "Awake for Fajr", id: "Hadir Subuh", nl: "Wakker voor Fajr", fr: "Éveillé au Fajr", de: "Wach zum Fajr", zh: "晨礼醒来", ja: "ファジュル起床")
                                )
                                .font(.system(size: 11.5, weight: .semibold))
                            }
                            .foregroundStyle(amAwakeForFajr ? t.softGold : t.primaryButtonLabel)
                            .padding(.horizontal, 11)
                            .frame(height: 27)
                            .background(
                                amAwakeForFajr ? t.softGold.opacity(0.15) : t.accent,
                                in: Capsule(style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(amAwakeForFajr)
                    }
                    .padding(.horizontal, 13)
                    .frame(height: 38)
                    .quranEditorialSurface(cornerRadius: 19)
                }
            }
            .animation(circleSpring, value: activeReaders.count)
            .animation(circleSpring, value: awakeFajrPeers.count)
        }
    }

    private func livePresenceCopy(readers: [FaithCircleMemberRing], lang: AppLanguage) -> String {
        if readers.count == 1, let only = readers.first {
            if only.isCurrentUser {
                return L.m(lang, en: "You are sharing live Qur'an presence", id: "Status mengaji aktif dibagikan", nl: "Je leest nu de Koran", fr: "Vous lisez le Coran en direct", de: "Du liest gerade den Koran", zh: "你正在诵读古兰经", ja: "クルアーンを読書中")
            }
            return L.m(
                lang,
                en: "\(only.firstName) is reading Qur'an right now",
                id: "\(only.firstName) sedang membaca Al-Qur'an sekarang",
                nl: "\(only.firstName) leest nu de Koran",
                fr: "\(only.firstName) lit le Coran en ce moment",
                de: "\(only.firstName) liest gerade den Koran",
                zh: "\(only.firstName) 正在诵读古兰经",
                ja: "\(only.firstName)さんが今クルアーンを読んでいます"
            )
        }
        return L.m(
            lang,
            en: "\(readers.count) friends are reading Qur'an right now",
            id: "\(readers.count) sahabat sedang membaca Al-Qur'an sekarang",
            nl: "\(readers.count) vrienden lezen nu de Koran",
            fr: "\(readers.count) amis lisent le Coran en ce moment",
            de: "\(readers.count) Freunde lesen gerade den Koran",
            zh: "\(readers.count) 位好友正在诵读古兰经",
            ja: "\(readers.count)人の仲間が今クルアーンを読んでいます"
        )
    }

    // MARK: - Section 2: Privacy-First Daily Accountability Rings & Gentle Nudges

    private func dailyAccountabilityRingsCard(
        room: FaithCircleRoom,
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let columnsCount = snap.members.count <= 2 ? max(1, snap.members.count) : 3
        let gridColumns = Array(repeating: GridItem(.flexible(), spacing: 12), count: columnsCount)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        L.m(
                            lang,
                            en: "Daily Rhythm Rings",
                            id: "Ring Istiqamah Harian",
                            nl: "Dagelijkse Ringen",
                            fr: "Anneaux Quotidiens",
                            de: "Tägliche Ringe",
                            zh: "每日功修进度环",
                            ja: "毎日の礼拝・習慣リング"
                        )
                    )
                    .font(.system(size: 15.5, weight: .bold, design: .rounded))
                    .foregroundStyle(t.primaryInk)

                    Text(
                        L.m(
                            lang,
                            en: "Tap a friend to send a gentle dua · Tap yours for privacy",
                            id: "Ketuk sahabat untuk pengingat lembut · Ketuk milikmu untuk privasi",
                            nl: "Tik op een vriend voor een herinnering · Tik op jezelf voor privacy",
                            fr: "Touchez un ami pour un rappel doux · Vous pour la confidentialité",
                            de: "Freund tippen für Erinnerung · Dich selbst für Datenschutz",
                            zh: "轻点好友发送温和提醒 · 轻点自己设置隐私项",
                            ja: "仲間をタップして優しいリマインダー · 自分をタップで公開設定"
                        )
                    )
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
                }

                Spacer(minLength: 8)

                Button {
                    QuranHaptics.selection()
                    showInviteSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 11, weight: .semibold))
                        Text(L.m(lang, en: "Invite", id: "Undang", nl: "Nodig uit", fr: "Inviter", de: "Einladen", zh: "邀请", ja: "招待"))
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                    .foregroundStyle(t.accent)
                    .padding(.horizontal, 10)
                    .frame(height: 27)
                    .background(t.accent.opacity(0.11), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            LazyVGrid(columns: gridColumns, spacing: 14) {
                ForEach(snap.members) { member in
                    Button {
                        QuranHaptics.selection()
                        if member.isCurrentUser {
                            showSettingsSheet = true
                        } else {
                            selectedNudgeMember = member
                        }
                    } label: {
                        FaithCircleMemberRingCell(
                            member: member,
                            tokens: t,
                            isDark: isDarkResolved,
                            lang: lang
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if let latestNudge = snap.recentNudges.first {
                HStack(spacing: 7) {
                    Image(systemName: latestNudge.preset.systemIcon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(t.accent)
                    Text("\(latestNudge.senderName): “\(latestNudge.preset.title(for: lang))”")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                    Spacer()
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background(t.insetSurface.opacity(0.75), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 22)
    }

    // MARK: - Section 3: Shared Khatam / Weekly Friday Al-Kahf Card ("Patungan Khatam")

    private func sharedKhatamMissionCard(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let myID = snap.profile.id

        return VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .center) {
                HStack(spacing: 7) {
                    Image(systemName: "book.pages.fill")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                    Text(
                        snap.khatamPlan?.title.isEmpty == false
                            ? (snap.khatamPlan?.title ?? "")
                            : L.m(lang, en: "Shared Khatam Mission", id: "Patungan Khatam", nl: "Gezamenlijke Khatam", fr: "Khatam Partagé", de: "Gemeinsamer Khatam", zh: "共读通读计划", ja: "共同ハタム")
                    )
                    .font(.system(size: 15.5, weight: .bold, design: .rounded))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)
                }

                Spacer(minLength: 8)

                Button {
                    QuranHaptics.selection()
                    showKhatamSheet = true
                } label: {
                    Text(
                        snap.khatamPlan == nil
                            ? L.m(lang, en: "Start", id: "Mulai", nl: "Start", fr: "Démarrer", de: "Starten", zh: "开启", ja: "開始")
                            : L.m(lang, en: "Portions", id: "Bagi Juz", nl: "Delen", fr: "Portions", de: "Teile", zh: "认领段落", ja: "分担")
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.accent)
                    .padding(.horizontal, 10.5)
                    .frame(height: 27)
                    .background(t.accent.opacity(0.11), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            if let plan = snap.khatamPlan {
                let pct = Int((plan.overallProgress * 100.0).rounded())
                let myUnits = plan.units.filter { $0.claimedByID == myID }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(
                            L.m(
                                lang,
                                en: "\(plan.completedUnitsCount) of \(plan.units.count) portions completed · \(plan.completedPages)/\(plan.totalPages) pages",
                                id: "\(plan.completedUnitsCount) dari \(plan.units.count) bagian selesai · \(plan.completedPages)/\(plan.totalPages) hlm",
                                nl: "\(plan.completedUnitsCount)/\(plan.units.count) delen klaar",
                                fr: "\(plan.completedUnitsCount)/\(plan.units.count) portions terminées",
                                de: "\(plan.completedUnitsCount)/\(plan.units.count) Abschnitte fertig",
                                zh: "已完成 \(plan.completedUnitsCount)/\(plan.units.count) 部分 · \(plan.completedPages)/\(plan.totalPages) 页",
                                ja: "\(plan.completedUnitsCount)/\(plan.units.count) パート完了 · \(plan.completedPages)/\(plan.totalPages)頁"
                            )
                        )
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)

                        Spacer()

                        Text("\(pct)%")
                            .font(.system(size: 12.5, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(t.accent)
                    }

                    GeometryReader { geo in
                        let w = max(0, geo.size.width)
                        ZStack(alignment: .leading) {
                            Capsule(style: .continuous)
                                .fill(t.insetSurface)
                            Capsule(style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [t.accent.opacity(0.82), t.accent],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(plan.overallProgress > 0 ? 10 : 0, w * plan.overallProgress))
                                .animation(circleSpring, value: plan.overallProgress)
                        }
                    }
                    .frame(height: 8)
                }

                if let nextUnit = myUnits.first(where: { !$0.isCompleted }) ?? myUnits.first {
                    let targetPage = min(nextUnit.endPage, nextUnit.startPage + nextUnit.pagesReadCount)
                    let unitLabel = plan.missionType == .khatam30Juz
                        ? "Juz \(nextUnit.unitNumber)"
                        : L.m(lang, en: "Al-Kahf Part \(nextUnit.unitNumber)", id: "Al-Kahfi Bagian \(nextUnit.unitNumber)", nl: "Al-Kahf Deel \(nextUnit.unitNumber)", fr: "Al-Kahf Partie \(nextUnit.unitNumber)", de: "Al-Kahf Teil \(nextUnit.unitNumber)", zh: "山洞章 第\(nextUnit.unitNumber)部分", ja: "アル・カフフ 第\(nextUnit.unitNumber)部")

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(
                                L.m(
                                    lang,
                                    en: "Your portion: \(unitLabel)",
                                    id: "Bagianmu: \(unitLabel)",
                                    nl: "Jouw deel: \(unitLabel)",
                                    fr: "Votre part : \(unitLabel)",
                                    de: "Dein Teil: \(unitLabel)",
                                    zh: "你的认领：\(unitLabel)",
                                    ja: "あなたの担当: \(unitLabel)"
                                )
                            )
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)

                            Text("\(L.pageShort(lang)) \(nextUnit.startPage)–\(nextUnit.endPage) · \(nextUnit.pagesReadCount)/\(nextUnit.totalPages) \(L.pagesFull(lang).lowercased())")
                                .font(.system(size: 11, weight: .regular).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }

                        Spacer()

                        Button {
                            QuranHaptics.selection()
                            openMushafPage(targetPage)
                        } label: {
                            HStack(spacing: 4) {
                                Text(
                                    nextUnit.isCompleted
                                        ? L.m(lang, en: "Completed", id: "Selesai", nl: "Klaar", fr: "Terminé", de: "Fertig", zh: "已完成", ja: "完了")
                                        : L.m(lang, en: "Read", id: "Baca", nl: "Lees", fr: "Lire", de: "Lesen", zh: "去诵读", ja: "読む")
                                )
                                .font(.system(size: 12, weight: .semibold))
                                Image(systemName: nextUnit.isCompleted ? "checkmark" : "arrow.right")
                                    .font(.system(size: 10.5, weight: .bold))
                            }
                            .foregroundStyle(nextUnit.isCompleted ? t.accent : t.primaryButtonLabel)
                            .padding(.horizontal, 12)
                            .frame(height: 30)
                            .background(
                                nextUnit.isCompleted ? t.accent.opacity(0.14) : t.accent,
                                in: Capsule(style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(11)
                    .background(t.insetSurface.opacity(0.75), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                } else {
                    Button {
                        QuranHaptics.selection()
                        showKhatamSheet = true
                    } label: {
                        HStack {
                            Text(
                                L.m(
                                    lang,
                                    en: "Claim a Juz or auto-assign portions with your circle",
                                    id: "Ambil Juz atau bagi otomatis bersama anggota halaqah",
                                    nl: "Kies een Juz of verdeel automatisch",
                                    fr: "Choisissez un Juz ou répartissez automatiquement",
                                    de: "Juz wählen oder automatisch aufteilen",
                                    zh: "认领一卷或与圈友自动分配进度",
                                    ja: "ジュズを選択するか自動で分担しましょう"
                                )
                            )
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(t.accent)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(t.accent)
                        }
                        .padding(11)
                        .background(t.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            } else {
                HStack(spacing: 8) {
                    ForEach(FaithCircleMissionType.allCases) { mType in
                        Button {
                            QuranHaptics.selection()
                            Task {
                                await manager.startSharedMission(type: mType, title: mType.title(for: lang))
                                QuranHaptics.success()
                            }
                        } label: {
                            Text(mType.title(for: lang))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 22)
    }

    // MARK: - Section 4: Featured Shared "Ayah of the Moment" (Resolved from Local QuranRepository)

    private func sharedAyahOfTheMomentCard(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                HStack(spacing: 7) {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(t.softGold)
                    Text(
                        L.m(
                            lang,
                            en: "Ayah of the Moment",
                            id: "Tadabbur Ayat Sahabat",
                            nl: "Vers van het Moment",
                            fr: "Verset du Moment",
                            de: "Vers des Moments",
                            zh: "圈内共鸣经文",
                            ja: "心に響いた聖句"
                        )
                    )
                    .font(.system(size: 15.5, weight: .bold, design: .rounded))
                    .foregroundStyle(t.primaryInk)
                }

                Spacer()

                if let shared = snap.latestSharedAyah, let tag = shared.reflectionTag {
                    HStack(spacing: 4) {
                        Image(systemName: tag.systemIcon)
                            .font(.system(size: 10, weight: .semibold))
                        Text(tag.title(for: lang))
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(t.softGold)
                    .padding(.horizontal, 9)
                    .frame(height: 23)
                    .background(t.softGold.opacity(0.14), in: Capsule())
                }
            }

            if let shared = snap.latestSharedAyah {
                let surahObj = repository.surah(shared.surahNumber)
                let ayahObj = repository.ayah(surah: shared.surahNumber, ayah: shared.ayahNumber)
                let surahTitle = surahObj?.displayTitle(for: lang, translationOnly: store.isTranslationOnlyActive)
                    ?? "Surah \(shared.surahNumber)"

                Button {
                    QuranHaptics.selection()
                    let page = ayahObj?.page
                    if isModalSheet {
                        dismiss()
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + (isModalSheet ? 0.22 : 0.02)) {
                        store.openSurah(shared.surahNumber, ayah: shared.ayahNumber, page: page)
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        if let arabic = ayahObj?.arabic, !arabic.isEmpty, !store.isTranslationOnlyActive {
                            QuranArabicText(
                                text: arabic + " " + (ayahObj?.ornateMarker ?? ""),
                                font: store.arabicFontChoice.swiftUIFont(size: 21),
                                color: t.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 6),
                                lineLimit: 3
                            )
                        }

                        if let translation = ayahObj?.translation(for: lang), !translation.isEmpty {
                            Text("“\(translation)”")
                                .font(.system(size: 13.5, weight: .regular, design: .serif))
                                .foregroundStyle(t.secondaryInk)
                                .lineSpacing(3)
                                .lineLimit(4)
                                .multilineTextAlignment(.leading)
                        }

                        HStack {
                            Text("\(surahTitle) · \(shared.surahNumber):\(shared.ayahNumber)")
                                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.accent)

                            Spacer()

                            Text(
                                L.m(
                                    lang,
                                    en: "Shared by \(shared.senderName)",
                                    id: "Dari \(shared.senderName)",
                                    nl: "Door \(shared.senderName)",
                                    fr: "Par \(shared.senderName)",
                                    de: "Von \(shared.senderName)",
                                    zh: "来自 \(shared.senderName)",
                                    ja: "\(shared.senderName)さんより"
                                )
                            )
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.secondaryInk)

                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(t.accent)
                        }
                        .padding(.top, 2)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(t.insetSurface.opacity(0.72), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                Text(
                    L.m(
                        lang,
                        en: "Long-press or tap ••• on any verse inside the Mushaf to share an Ayah reflection with your circle and Home Screen Widget.",
                        id: "Tekan lama atau ketuk ••• pada ayat mana pun di Mushaf untuk membagikan tadabbur ayat ke halaqah dan Widget Layar Utama.",
                        nl: "Tik op ••• bij een vers in de Mushaf om het met je kring te delen.",
                        fr: "Touchez ••• sur un verset du Mushaf pour le partager avec votre cercle.",
                        de: "Tippe im Mushaf bei einem Vers auf •••, um ihn mit deinem Kreis zu teilen.",
                        zh: "在古兰经阅读页点击任意经文的 ••• 即可分享至共修圈与桌面小组件。",
                        ja: "ムスハフ内の任意の節で ••• をタップすると、サークルやウィジェットに共有できます。"
                    )
                )
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .lineSpacing(2.5)
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 22)
    }

    // MARK: - Section 5: "Titip Doa" Wall & 0.8s Long-Press Heartbeat Haptic "Hold to say Aamiin"

    private func titipDoaWallSection(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let myRequest = snap.prayerRequests.first(where: { $0.userID == snap.profile.id })

        return VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .center) {
                HStack(spacing: 7) {
                    Image(systemName: "hands.sparkles.fill")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                    Text(
                        L.m(
                            lang,
                            en: "Titip Doa & Heartbeat Aamiin",
                            id: "Titip Doa & Aamiin",
                            nl: "Gebedsverzoeken & Aamiin",
                            fr: "Intentions de Dua & Aamiin",
                            de: "Bittgebete & Aamiin",
                            zh: "祈祷心愿与长按阿敏",
                            ja: "ドゥアーの託しとアーミーン"
                        )
                    )
                    .font(.system(size: 15.5, weight: .bold, design: .rounded))
                    .foregroundStyle(t.primaryInk)
                }

                Spacer()

                Button {
                    QuranHaptics.selection()
                    showSetPrayerSheet = true
                } label: {
                    Text(
                        myRequest == nil
                            ? L.m(lang, en: "Set My Dua", id: "Titip Doa", nl: "Mijn Dua", fr: "Ma Dua", de: "Mein Dua", zh: "许下祈祷", ja: "ドゥアーを選ぶ")
                            : L.m(lang, en: "Edit Dua", id: "Ubah Doa", nl: "Wijzig", fr: "Modifier", de: "Ändern", zh: "修改祈祷", ja: "変更")
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.accent)
                    .padding(.horizontal, 10.5)
                    .frame(height: 27)
                    .background(t.accent.opacity(0.11), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            if snap.prayerRequests.isEmpty {
                Text(
                    L.m(
                        lang,
                        en: "Choose a heartfelt prayer intention so your circle friends can press-and-hold Aamiin for you.",
                        id: "Pilih satu permohonan doa agar sahabat halaqah dapat menekan-tahan Aamiin untukmu.",
                        nl: "Kies een gebedsintentie zodat je kring Aamiin voor je kan zeggen.",
                        fr: "Choisissez une intention afin que vos proches puissent dire Aamiin.",
                        de: "Wähle ein Bittgebet, damit dein Kreis Aamiin für dich sprechen kann.",
                        zh: "选择一项祈祷心愿，让圈内好友为你长按送出阿敏祝福。",
                        ja: "祈りのテーマを選ぶと、サークルの仲間が長押しでアーミーンを送れます。"
                    )
                )
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .lineSpacing(2.5)
            } else {
                VStack(spacing: 10) {
                    ForEach(snap.prayerRequests) { req in
                        let isMine = (req.userID == snap.profile.id)
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 9) {
                                Image(systemName: req.category.systemIcon)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .frame(width: 30, height: 30)
                                    .background(t.accent.opacity(0.12), in: Circle())

                                VStack(alignment: .leading, spacing: 1.5) {
                                    Text(req.category.title(for: lang))
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)

                                    Text(
                                        isMine
                                            ? L.m(lang, en: "Your active prayer request", id: "Permohonan doamu saat ini", nl: "Jouw gebedsverzoek", fr: "Votre intention active", de: "Dein aktives Bittgebet", zh: "你当前的祈祷心愿", ja: "あなたの現在の祈り")
                                            : req.userName
                                    )
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(t.secondaryInk)
                                }

                                Spacer()

                                if req.aamiinCount > 0 {
                                    HStack(spacing: 3.5) {
                                        Image(systemName: "heart.fill")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(t.softGold)
                                        Text("\(req.aamiinCount)")
                                            .font(.system(size: 11.5, weight: .bold, design: .rounded).monospacedDigit())
                                            .foregroundStyle(t.primaryInk)
                                    }
                                    .padding(.horizontal, 8.5)
                                    .frame(height: 23)
                                    .background(t.softGold.opacity(0.14), in: Capsule())
                                }
                            }

                            Text(req.category.duaLine(for: lang))
                                .font(.system(size: 12.5, design: .serif))
                                .foregroundStyle(t.secondaryInk)
                                .lineSpacing(2)

                            if isMine {
                                Text(
                                    req.aamiinCount == 0
                                        ? L.m(lang, en: "Waiting for circle friends to say Aamiin", id: "Menunggu sahabat mengaminkan doamu", nl: "Wachtend op Aamiin", fr: "En attente d’Aamiin", de: "Wartet auf Aamiin", zh: "等待好友送出阿敏", ja: "仲間のアーミーンを待っています")
                                        : L.m(
                                            lang,
                                            en: "\(req.aamiinCount) friends said Aamiin for your dua",
                                            id: "\(req.aamiinCount) sahabat telah mengaminkan doamu",
                                            nl: "\(req.aamiinCount) vrienden zeiden Aamiin",
                                            fr: "\(req.aamiinCount) amis ont dit Aamiin",
                                            de: "\(req.aamiinCount) Freunde sagten Aamiin",
                                            zh: "已有 \(req.aamiinCount) 位好友为你的祈祷送上阿敏",
                                            ja: "\(req.aamiinCount)人の仲間があなたのドゥアーにアーミーンを送りました"
                                        )
                                )
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                            } else {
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
                        .padding(13)
                        .background(t.insetSurface.opacity(0.75), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
        if isModalSheet {
            dismiss()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + (isModalSheet ? 0.22 : 0.02)) {
            store.openSurah(surahNum, ayah: ayahNum, page: clamped)
        }
    }
}

// MARK: - 2. Animated Member Accountability Ring Cell (Supports 1..7 Members Gracefully)

private struct FaithCircleMemberRingCell: View {
    let member: FaithCircleMemberRing
    let tokens: QuranThemeTokens
    let isDark: Bool
    let lang: AppLanguage

    private var clampedProgress: Double {
        min(1.0, max(0.0, member.completionRatio))
    }

    private var avatarTint: Color {
        Color(hue: Double(member.avatarHue % 360) / 360.0, saturation: isDark ? 0.52 : 0.58, brightness: isDark ? 0.88 : 0.72)
    }

    var body: some View {
        VStack(spacing: 7) {
            ZStack {
                // Background Track Ring
                Circle()
                    .stroke(tokens.insetSurface, lineWidth: 5.5)
                    .frame(width: 60, height: 60)

                // Soft Animated Progress Ring
                Circle()
                    .trim(from: 0, to: max(0.03, clampedProgress))
                    .stroke(
                        AngularGradient(
                            colors: [tokens.accent.opacity(0.75), tokens.accent, tokens.softGold, tokens.accent],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 5.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 60, height: 60)
                    .animation(.spring(response: 0.35, dampingFraction: 0.82), value: clampedProgress)

                // Inner Calm Initials Badge
                Circle()
                    .fill(avatarTint.opacity(isDark ? 0.20 : 0.13))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Text(member.initials)
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .foregroundStyle(tokens.primaryInk)
                    )

                // Live Reading Mushaf Indicator Dot
                if member.isReadingQuranNow {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 11, height: 11)
                        .overlay(Circle().stroke(tokens.elevatedSurface, lineWidth: 2))
                        .offset(x: 21, y: -21)
                } else if member.awakeForFajr {
                    Image(systemName: "sunrise.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(tokens.softGold)
                        .padding(3)
                        .background(tokens.elevatedSurface, in: Circle())
                        .offset(x: 21, y: -21)
                }
            }

            VStack(spacing: 1.5) {
                HStack(spacing: 3) {
                    Text(member.firstName)
                        .font(.system(size: 12.5, weight: member.isCurrentUser ? .bold : .semibold))
                        .foregroundStyle(tokens.primaryInk)
                        .lineLimit(1)

                    if member.isCurrentUser {
                        Text(L.m(lang, en: "You", id: "Kamu", nl: "Jij", fr: "Vous", de: "Du", zh: "我", ja: "自分"))
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(tokens.accent)
                    }
                }

                Text("\(Int((clampedProgress * 100).rounded()))% · \(member.streakDays)d")
                    .font(.system(size: 10.5, weight: .medium, design: .rounded).monospacedDigit())
                    .foregroundStyle(tokens.secondaryInk)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - 3. 0.8s Long-Press Heartbeat Haptic "Hold to say Aamiin" Button

struct FaithCircleHoldAamiinButton: View {
    let hasSaidAamiin: Bool
    let aamiinCount: Int
    let tokens: QuranThemeTokens
    let lang: AppLanguage
    let onCompleteAamiin: () async -> Void

    @State private var isPressing: Bool = false
    @State private var holdProgress: CGFloat = 0.0
    @State private var holdTask: Task<Void, Never>? = nil

    private let holdDurationSeconds: Double = 0.80

    var body: some View {
        GeometryReader { geo in
            let fullWidth = geo.size.width
            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(hasSaidAamiin ? tokens.accent.opacity(0.14) : tokens.elevatedSurface)

                if !hasSaidAamiin && holdProgress > 0 {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [tokens.softGold.opacity(0.32), tokens.accent.opacity(0.38)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(0, fullWidth * holdProgress))
                }

                HStack(spacing: 7) {
                    Image(systemName: hasSaidAamiin ? "checkmark.seal.fill" : (isPressing ? "heart.circle.fill" : "hand.tap.fill"))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(hasSaidAamiin ? tokens.accent : (isPressing ? tokens.softGold : tokens.accent))
                        .scaleEffect(isPressing ? 1.15 : 1.0)

                    Text(buttonLabel)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(hasSaidAamiin ? tokens.accent : tokens.primaryInk)
                }
                .frame(maxWidth: .infinity)
            }
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(
                        hasSaidAamiin ? tokens.accent.opacity(0.35) : (isPressing ? tokens.softGold : tokens.hairline),
                        lineWidth: isPressing ? 1.3 : 0.9
                    )
            )
            .scaleEffect(isPressing ? 0.985 : 1.0)
            .animation(.spring(response: 0.28, dampingFraction: 0.78), value: isPressing)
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
        .frame(height: 38)
    }

    private var buttonLabel: String {
        if hasSaidAamiin {
            return L.m(
                lang,
                en: "Aamiin Sent",
                id: " telah Diaminkan",
                nl: "Aamiin verzonden",
                fr: "Aamiin envoyé",
                de: "Aamiin gesendet",
                zh: "已送出阿敏",
                ja: "アーミーン送信済"
            ).trimmingCharacters(in: .whitespaces)
        }
        if isPressing {
            return L.m(
                lang,
                en: "Holding... Aamiin",
                id: "Menahan... Aamiin",
                nl: "Vasthouden... Aamiin",
                fr: "Maintenir... Aamiin",
                de: "Halten... Aamiin",
                zh: "长按祈愿中… 阿敏",
                ja: "長押し中... アーミーン"
            )
        }
        return L.m(
            lang,
            en: "Hold 0.8s to say Aamiin",
            id: "Tahan 0,8 dtk untuk Aamiin",
            nl: "Houd vast om Aamiin te zeggen",
            fr: "Maintenir pour dire Aamiin",
            de: "Halten für Aamiin",
            zh: "长按 0.8 秒送出阿敏",
            ja: "0.8秒長押しでアーミーン"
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

        holdTask?.cancel()
        holdTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(holdDurationSeconds * 1_000_000_000))
            guard !Task.isCancelled, isPressing else { return }
            isPressing = false
            FaithCircleHeartbeatHaptics.shared.playAamiinCompletionBloom()
            await onCompleteAamiin()
        }
    }

    @MainActor
    private func cancelHoldIfIncomplete() {
        holdTask?.cancel()
        holdTask = nil
        isPressing = false
        FaithCircleHeartbeatHaptics.shared.stopHoldHeartbeat()
        withAnimation(.spring(response: 0.30, dampingFraction: 0.82)) {
            holdProgress = 0.0
        }
    }
}

// MARK: - 4. Member Gentle Nudge Half-Sheet (.presentationDetents([.height(280)]))

struct FaithCircleMemberNudgeSheet: View {
    @ObservedObject var manager: FaithCircleManager
    let member: FaithCircleMemberRing
    let lang: AppLanguage

    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var sentPreset: FaithCircleNudgePreset? = nil

    var body: some View {
        let t = theme.tokens
        let cooldownSec = manager.remainingNudgeCooldown(for: member.id)
        let cooldownMins = max(1, Int(ceil(Double(cooldownSec) / 60.0)))

        ZStack {
            QuranLiquidCanvas()

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(
                            L.m(
                                lang,
                                en: "Gentle Reminder for \(member.firstName)",
                                id: "Sapaan Lembut untuk \(member.firstName)",
                                nl: "Herinnering voor \(member.firstName)",
                                fr: "Rappel doux pour \(member.firstName)",
                                de: "Sanfte Erinnerung für \(member.firstName)",
                                zh: "向 \(member.firstName) 发送温和问候",
                                ja: "\(member.firstName)さんへ優しいリマインダー"
                            )
                        )
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(t.primaryInk)

                        Text(
                            cooldownSec > 0
                                ? L.m(
                                    lang,
                                    en: "Next gentle nudge available in \(cooldownMins)m",
                                    id: "Pengingat berikutnya dapat dikirim dalam \(cooldownMins) mnt",
                                    nl: "Volgende over \(cooldownMins)m",
                                    fr: "Prochain rappel dans \(cooldownMins) min",
                                    de: "Nächste Erinnerung in \(cooldownMins) Min.",
                                    zh: "\(cooldownMins) 分钟后可再次发送",
                                    ja: "あと\(cooldownMins)分で再送可能"
                                )
                                : L.m(
                                    lang,
                                    en: "Curated encouragement · Zero chat pressure",
                                    id: "Sapaan kebaikan terpilih · Tanpa tekanan chat",
                                    nl: "Zachte aanmoediging zonder chatdruk",
                                    fr: "Encouragement bienveillant sans pression",
                                    de: "Achtsame Ermutigung ohne Chat-Druck",
                                    zh: "精选善意提醒 · 无聊天压力",
                                    ja: "厳選された励まし · 返信の負担なし"
                                )
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(cooldownSec > 0 ? t.softGold : t.secondaryInk)
                    }

                    Spacer()

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 20))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(t.secondaryInk)
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(FaithCircleNudgePreset.allCases) { preset in
                        let isSent = (sentPreset == preset)
                        Button {
                            guard cooldownSec == 0 else {
                                QuranHaptics.light()
                                return
                            }
                            QuranHaptics.selection()
                            Task {
                                let ok = await manager.sendNudge(to: member.id, preset: preset)
                                if ok {
                                    QuranHaptics.success()
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                                        sentPreset = preset
                                    }
                                    try? await Task.sleep(nanoseconds: 550_000_000)
                                    dismiss()
                                }
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: isSent ? "checkmark.circle.fill" : preset.systemIcon)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(isSent ? t.primaryButtonLabel : t.accent)

                                Text(preset.title(for: lang))
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(isSent ? t.primaryButtonLabel : t.primaryInk)
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(2)

                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 12)
                            .frame(height: 58)
                            .background(
                                isSent ? t.accent : t.elevatedSurface,
                                in: RoundedRectangle(cornerRadius: 15, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 15, style: .continuous)
                                    .strokeBorder(t.hairline, lineWidth: 0.8)
                            )
                            .opacity(cooldownSec > 0 && !isSent ? 0.52 : 1.0)
                        }
                        .buttonStyle(.plain)
                        .disabled(cooldownSec > 0)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
            .padding(.bottom, 12)
        }
    }
}

// MARK: - 5. Shared Khatam / Friday Al-Kahf Portion Claim Sheet

struct FaithCircleKhatamClaimSheet: View {
    @ObservedObject var manager: FaithCircleManager
    let lang: AppLanguage
    let onOpenPage: (Int) -> Void

    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let t = theme.tokens
        let plan = manager.snapshot.khatamPlan
        let myID = manager.snapshot.profile.id

        NavigationStack {
            ZStack {
                QuranLiquidCanvas()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        // Mission Switcher
                        HStack(spacing: 8) {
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
                                        .font(.system(size: 12.5, weight: active ? .bold : .medium))
                                        .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 36)
                                        .background(active ? t.accent : t.insetSurface, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if let plan {
                            HStack {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Tap a portion to claim or unclaim · Reading Mushaf updates automatically",
                                        id: "Ketuk bagian untuk ambil/lepas · Membaca Mushaf otomatis memperbarui progres",
                                        nl: "Tik om te claimen · Mushaf lezen werkt automatisch bij",
                                        fr: "Touchez pour réserver · La lecture met à jour automatiquement",
                                        de: "Tippen zum Wählen · Mushaf-Lesen aktualisiert automatisch",
                                        zh: "轻点认领或取消 · 阅读古兰经页码自动同步进度",
                                        ja: "タップして担当を選択 · ムスハフを読むと自動更新されます"
                                    )
                                )
                                .font(.system(size: 11.5))
                                .foregroundStyle(t.secondaryInk)

                                Spacer(minLength: 8)

                                Button {
                                    QuranHaptics.selection()
                                    Task {
                                        await manager.autoAssignKhatamUnits()
                                        QuranHaptics.success()
                                    }
                                } label: {
                                    Text(L.m(lang, en: "Auto-Assign", id: "Bagi Rata", nl: "Verdeel", fr: "Auto-répartir", de: "Aufteilen", zh: "自动均分", ja: "自動割当"))
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundStyle(t.accent)
                                        .padding(.horizontal, 10)
                                        .frame(height: 27)
                                        .background(t.accent.opacity(0.12), in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }

                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                                ForEach(plan.units) { unit in
                                    khatamUnitCell(unit: unit, plan: plan, myID: myID, tokens: t)
                                }
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle(L.m(lang, en: "Shared Khatam", id: "Patungan Khatam", nl: "Gezamenlijke Khatam", fr: "Khatam Partagé", de: "Gemeinsamer Khatam", zh: "共读分段认领", ja: "共同ハタム分担"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L.m(lang, en: "Done", id: "Selesai", nl: "Klaar", fr: "Fermer", de: "Fertig", zh: "完成", ja: "完了")) {
                        dismiss()
                    }
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(t.accent)
                }
            }
        }
    }

    private func khatamUnitCell(
        unit: FaithCircleKhatamUnit,
        plan: FaithCircleKhatamPlan,
        myID: UUID,
        tokens t: QuranThemeTokens
    ) -> some View {
        let isMine = (unit.claimedByID == myID)
        let isClaimedByOther = (unit.claimedByID != nil && !isMine)
        let title = plan.missionType == .khatam30Juz
            ? "Juz \(unit.unitNumber)"
            : L.m(lang, en: "Part \(unit.unitNumber)", id: "Bagian \(unit.unitNumber)", nl: "Deel \(unit.unitNumber)", fr: "Partie \(unit.unitNumber)", de: "Teil \(unit.unitNumber)", zh: "第 \(unit.unitNumber) 部分", ja: "パート \(unit.unitNumber)")
        let bgFill: Color = isMine ? t.accent.opacity(0.11) : t.elevatedSurface
        let strokeColor: Color = isMine ? t.accent.opacity(0.45) : t.hairline
        let claimerColor: Color = isMine ? t.accent : (isClaimedByOther ? t.primaryInk : t.secondaryInk)
        let claimerText: String = unit.claimedByName
            ?? L.m(lang, en: "Unclaimed — Tap to claim", id: "Belum diambil — Ketuk", nl: "Vrij — Tik", fr: "Libre — Toucher", de: "Frei — Tippen", zh: "待认领", ja: "未割当")

        return VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(title)
                    .font(.system(size: 13.5, weight: .bold, design: .rounded))
                    .foregroundStyle(t.primaryInk)

                Spacer()

                if unit.isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.green)
                } else if isMine {
                    Button {
                        QuranHaptics.selection()
                        onOpenPage(min(unit.endPage, unit.startPage + unit.pagesReadCount))
                    } label: {
                        Image(systemName: "book.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(t.accent)
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("p. \(unit.startPage)–\(unit.endPage) · \(unit.pagesReadCount)/\(unit.totalPages)")
                .font(.system(size: 11, weight: .regular).monospacedDigit())
                .foregroundStyle(t.secondaryInk)

            Text(claimerText)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(claimerColor)
                .lineLimit(1)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(bgFill, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(strokeColor, lineWidth: isMine ? 1.2 : 0.8)
        )
        .contentShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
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
}

// MARK: - 6. Curated "Titip Doa" Category Picker Sheet (Zero Free-Text UGC)

struct FaithCircleSetPrayerSheet: View {
    @ObservedObject var manager: FaithCircleManager
    let lang: AppLanguage

    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let t = theme.tokens
        let myCurrent = manager.snapshot.prayerRequests.first(where: { $0.userID == manager.snapshot.profile.id })

        NavigationStack {
            ZStack {
                QuranLiquidCanvas()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(FaithCirclePrayerCategory.allCases) { category in
                            let selected = (myCurrent?.category == category)
                            Button {
                                QuranHaptics.selection()
                                Task {
                                    await manager.setMyPrayerRequest(category)
                                    QuranHaptics.success()
                                    dismiss()
                                }
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: category.systemIcon)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(selected ? t.primaryButtonLabel : t.accent)
                                        .frame(width: 34, height: 34)
                                        .background(selected ? t.accent : t.accent.opacity(0.12), in: Circle())

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(category.title(for: lang))
                                            .font(.system(size: 14.5, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                        Text(category.duaLine(for: lang))
                                            .font(.system(size: 12, design: .serif))
                                            .foregroundStyle(t.secondaryInk)
                                            .multilineTextAlignment(.leading)
                                    }

                                    Spacer()

                                    if selected {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 16))
                                            .foregroundStyle(t.accent)
                                    }
                                }
                                .padding(14)
                                .quranEditorialSurface(cornerRadius: 16)
                            }
                            .buttonStyle(.plain)
                        }

                        if myCurrent != nil {
                            Button(role: .destructive) {
                                QuranHaptics.light()
                                Task {
                                    await manager.removeMyPrayerRequest()
                                    dismiss()
                                }
                            } label: {
                                Text(L.m(lang, en: "Clear My Active Prayer Request", id: "Hapus Permohonan Doa Saat Ini", nl: "Verwijder mijn dua", fr: "Retirer ma demande", de: "Mein Bittgebet entfernen", zh: "撤回当前祈祷心愿", ja: "現在の祈りをクリア"))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(Color.red)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 44)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle(L.m(lang, en: "Choose Prayer Intention", id: "Pilih Permohonan Doa", nl: "Kies Gebedsintentie", fr: "Choisir une Intention", de: "Bittgebet wählen", zh: "选择祈祷心愿", ja: "祈りのテーマを選択"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L.m(lang, en: "Cancel", id: "Batal", nl: "Annuleer", fr: "Annuler", de: "Abbrechen", zh: "取消", ja: "キャンセル")) {
                        dismiss()
                    }
                    .foregroundStyle(t.accent)
                }
            }
        }
    }
}

// MARK: - 7. Deep-Link `faithcircle://join?code=XXXXXX` Confirmation Sheet

struct FaithCircleJoinConfirmationSheet: View {
    @ObservedObject var manager: FaithCircleManager
    let defaultDisplayName: String
    let lang: AppLanguage

    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var code: String = ""
    @State private var displayName: String = ""

    var body: some View {
        let t = theme.tokens

        NavigationStack {
            ZStack {
                QuranLiquidCanvas()

                VStack(alignment: .leading, spacing: 16) {
                    Text(
                        L.m(
                            lang,
                            en: "You've been invited to join an intimate Faith Circle (up to \(CircleConfig.maxCircleMembers) members).",
                            id: "Kamu diundang bergabung ke Halaqah privat (maksimal \(CircleConfig.maxCircleMembers) sahabat).",
                            nl: "Je bent uitgenodigd voor een Privé Geloofskring.",
                            fr: "Vous êtes invité à rejoindre un Cercle de Foi privé.",
                            de: "Du wurdest in einen privaten Glaubenskreis eingeladen.",
                            zh: "你受邀加入私密共修圈（最多 \(CircleConfig.maxCircleMembers) 位成员）。",
                            ja: "プライベート信仰サークル（最大\(CircleConfig.maxCircleMembers)名）に招待されました。"
                        )
                    )
                    .font(.system(size: 13))
                    .foregroundStyle(t.secondaryInk)

                    TextField(
                        L.m(lang, en: "Your Display Name", id: "Nama Panggilanmu", nl: "Jouw naam", fr: "Votre prénom", de: "Dein Name", zh: "你的称呼", ja: "表示名"),
                        text: $displayName
                    )
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                    .padding(.horizontal, 14)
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
                            .font(.system(size: 12, weight: .medium))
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
                            Text(L.m(lang, en: "Confirm & Join Circle", id: "Konfirmasi & Masuk Halaqah", nl: "Bevestig & Neem deel", fr: "Confirmer & Rejoindre", de: "Bestätigen & Beitreten", zh: "确认加入共修圈", ja: "確認してサークルに参加"))
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundStyle(t.primaryButtonLabel)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(code.count == 6 ? t.accent : t.accent.opacity(0.4), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(code.count < 6 || manager.isSyncing)

                    Spacer(minLength: 0)
                }
                .padding(18)
            }
            .navigationTitle(L.m(lang, en: "Join Faith Circle", id: "Gabung Halaqah", nl: "Neem deel", fr: "Rejoindre le cercle", de: "Kreis beitreten", zh: "加入共修圈", ja: "サークルに参加"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L.m(lang, en: "Cancel", id: "Batal", nl: "Annuleer", fr: "Annuler", de: "Abbrechen", zh: "取消", ja: "キャンセル")) {
                        dismiss()
                    }
                    .foregroundStyle(t.accent)
                }
            }
            .onAppear {
                code = manager.pendingJoinInviteCode ?? ""
                displayName = defaultDisplayName.isEmpty ? manager.snapshot.profile.displayName : defaultDisplayName
            }
        }
    }
}

// MARK: - 8. Mushaf "Share to Faith Circle" Reflection Tag Picker Sheet

struct FaithCircleShareAyahSheet: View {
    @ObservedObject var manager: FaithCircleManager
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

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

        NavigationStack {
            ZStack {
                QuranLiquidCanvas()

                VStack(alignment: .leading, spacing: 16) {
                    // Verse Preview (Local-First — Only surahNumber + ayahNumber sync over network!)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(surahTitle) · \(surahNumber):\(ayahNumber)")
                            .font(.system(size: 12, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.accent)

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
                            Text("“\(tr)”")
                                .font(.system(size: 12.5, design: .serif))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(3)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .quranEditorialSurface(cornerRadius: 16)

                    // Optional Curated Reflection Tag
                    VStack(alignment: .leading, spacing: 8) {
                        Text(
                            L.m(
                                lang,
                                en: "REFLECTION TAG (OPTIONAL)",
                                id: "SUASANA TADABBUR (OPSIONAL)",
                                nl: "REFLECTIE (OPTIONEEL)",
                                fr: "RÉFLEXION (OPTIONNEL)",
                                de: "REFLEXION (OPTIONAL)",
                                zh: "感悟标签（可选）",
                                ja: "リフレクションタグ（任意）"
                            )
                        )
                        .font(.system(size: 10.5, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(t.secondaryInk)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(FaithCircleReflectionTag.allCases) { tag in
                                    let active = (selectedTag == tag)
                                    Button {
                                        QuranHaptics.selection()
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                                            selectedTag = active ? nil : tag
                                        }
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: tag.systemIcon)
                                                .font(.system(size: 11.5, weight: .semibold))
                                            Text(tag.title(for: lang))
                                                .font(.system(size: 12.5, weight: .semibold))
                                        }
                                        .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                                        .padding(.horizontal, 12)
                                        .frame(height: 34)
                                        .background(active ? t.accent : t.elevatedSurface, in: Capsule())
                                        .overlay(
                                            Capsule()
                                                .strokeBorder(active ? Color.clear : t.hairline, lineWidth: 0.8)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    Button {
                        guard !isSharing else { return }
                        isSharing = true
                        QuranHaptics.selection()
                        Task {
                            if manager.snapshot.circle == nil {
                                await manager.restoreDemoCircle()
                            }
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
                                        en: "Shared to Faith Circle & Widget",
                                        id: "Dibagikan ke Halaqah & Widget",
                                        nl: "Gedeeld met Geloofskring",
                                        fr: "Partagé avec le Cercle",
                                        de: "Mit Glaubenskreis geteilt",
                                        zh: "已分享至共修圈与桌面小组件",
                                        ja: "サークルとウィジェットに共有しました"
                                    )
                                )
                                dismiss()
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 13.5, weight: .semibold))
                            Text(
                                L.m(
                                    lang,
                                    en: "Share to Faith Circle & Widget",
                                    id: "Bagikan ke Halaqah & Widget",
                                    nl: "Deel met Kring & Widget",
                                    fr: "Partager au Cercle & Widget",
                                    de: "An Kreis & Widget teilen",
                                    zh: "分享至共修圈与小组件",
                                    ja: "サークルとウィジェットに共有"
                                )
                            )
                            .font(.system(size: 14.5, weight: .semibold))
                        }
                        .foregroundStyle(t.primaryButtonLabel)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(t.accent, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 0)
                }
                .padding(18)
            }
            .navigationTitle(L.m(lang, en: "Share to Faith Circle", id: "Bagikan ke Halaqah", nl: "Deel met Kring", fr: "Partager au Cercle", de: "Im Kreis teilen", zh: "分享至共修圈", ja: "サークルに共有"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L.m(lang, en: "Cancel", id: "Batal", nl: "Annuleer", fr: "Annuler", de: "Abbrechen", zh: "取消", ja: "キャンセル")) {
                        dismiss()
                    }
                    .foregroundStyle(t.accent)
                }
            }
        }
    }
}

// MARK: - 9. Compact Native iOS `Me` Tab Entry Card (1-Tap Halaqah Overview)

struct FaithCircleMeOverviewCard: View {
    @ObservedObject var manager: FaithCircleManager
    let tokens: QuranThemeTokens
    let isDark: Bool
    let lang: AppLanguage

    var body: some View {
        let snap = manager.snapshot
        let liveCount = snap.members.filter(\.isReadingQuranNow).count

        Button {
            QuranHaptics.selection()
            manager.showFaithCircleSheet = true
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(tokens.accent.opacity(isDark ? 0.18 : 0.11))
                            .frame(width: 34, height: 34)
                        Image(systemName: "person.2.circle.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(tokens.accent)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(
                                snap.circle?.name
                                    ?? L.m(lang, en: "Private Faith Circle", id: "Halaqah Privat", nl: "Privé Geloofskring", fr: "Cercle de Foi", de: "Glaubenskreis", zh: "私密共修圈", ja: "信仰サークル")
                            )
                            .font(.system(size: 14.8, weight: .bold, design: .rounded))
                            .foregroundStyle(tokens.primaryInk)
                            .lineLimit(1)

                            if liveCount > 0 {
                                HStack(spacing: 3.5) {
                                    Circle()
                                        .fill(Color.green)
                                        .frame(width: 6, height: 6)
                                    Text("\(liveCount)")
                                        .font(.system(size: 10.5, weight: .bold, design: .rounded).monospacedDigit())
                                        .foregroundStyle(Color.green)
                                }
                                .padding(.horizontal, 6.5)
                                .frame(height: 19)
                                .background(Color.green.opacity(0.14), in: Capsule())
                            }
                        }

                        Text(subtitleText(snap: snap))
                            .font(.system(size: 11.5))
                            .foregroundStyle(tokens.secondaryInk)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    if !snap.members.isEmpty {
                        HStack(spacing: -6) {
                            ForEach(snap.members.prefix(5)) { m in
                                ZStack {
                                    Circle()
                                        .fill(tokens.elevatedSurface)
                                        .frame(width: 26, height: 26)
                                    Circle()
                                        .trim(from: 0, to: max(0.06, min(1.0, m.completionRatio)))
                                        .stroke(tokens.accent, style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
                                        .rotationEffect(.degrees(-90))
                                        .frame(width: 23, height: 23)
                                    Text(String(m.firstName.prefix(1)).uppercased())
                                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(tokens.primaryInk)
                                }
                            }
                        }
                    }

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(tokens.secondaryInk.opacity(0.7))
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 13)
            .quranEditorialSurface(cornerRadius: 20)
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func subtitleText(snap: FaithCircleDashboardSnapshot) -> String {
        guard let room = snap.circle else {
            return L.m(
                lang,
                en: "Create or join an intimate circle (max \(CircleConfig.maxCircleMembers))",
                id: "Buat atau gabung halaqah sahabat (maks. \(CircleConfig.maxCircleMembers))",
                nl: "Maak of neem deel aan een kring",
                fr: "Créer ou rejoindre un cercle intime",
                de: "Kreis erstellen oder beitreten",
                zh: "创建或加入至亲好友共修圈",
                ja: "親しい仲間とサークルを作成・参加"
            )
        }
        if let plan = snap.khatamPlan {
            let pct = Int((plan.overallProgress * 100).rounded())
            return "\(snap.members.count)/\(room.maxMembers) · \(plan.title) \(pct)%"
        }
        return "\(snap.members.count)/\(room.maxMembers) · #IMN-\(room.inviteCode)"
    }
}
