import SwiftUI
import UIKit

// MARK: - 1. Full-Bleed Native iOS Faith Circle Page (`SettingsSubpage.faithCircle`)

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

    @State private var selectedNudgeMember: FaithCircleMemberRing? = nil
    @State private var showSetPrayerDrawer: Bool = false

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private let circleSpring = Animation.spring(response: 0.35, dampingFraction: 0.82)

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let snap = manager.snapshot

        applyPageDrawers(
            to: ZStack(alignment: .top) {
                QuranLiquidCanvas()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        if manager.isSampleModeActive {
                            samplePreviewBanner(tokens: t, lang: lang)
                        }

                        if let room = snap.circle {
                            liveStatusPillIfNeeded(snap: snap, tokens: t, lang: lang)

                            dailyRingsCard(room: room, snap: snap, tokens: t, lang: lang)

                            sharedReadingCard(snap: snap, tokens: t, lang: lang)

                            sharedVerseCard(snap: snap, tokens: t, lang: lang)

                            prayersCard(snap: snap, tokens: t, lang: lang)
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
                    title: headerTitle(snap: snap, lang: lang),
                    tokens: t,
                    lang: lang,
                    onBack: { dismiss() }
                ) {
                    if snap.circle != nil {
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

                            Button {
                                QuranHaptics.selection()
                                onOpenPrivacyPage()
                            } label: {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .frame(width: 40, height: 40)
                                    .contentShape(Circle())
                                    .quranGlassOrb(interactive: true)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L.m(lang, en: "Circle & Privacy", id: "Halaqah & Privasi", nl: "Instellingen", fr: "Réglages", de: "Einstellungen", zh: "设置", ja: "設定"))
                        }
                    }
                }
            }
            .ignoresSafeArea(edges: .bottom),
            lang: lang
        )
    }

    private func applyPageDrawers<Content: View>(to content: Content, lang: AppLanguage) -> some View {
        content
            .quranDrawer(item: $selectedNudgeMember) { peer in
                FaithCircleMemberNudgeDrawer(
                    manager: manager,
                    member: peer,
                    lang: lang
                )
            }
            .quranDrawer(isPresented: $showSetPrayerDrawer) {
                FaithCircleSetPrayerDrawer(
                    manager: manager,
                    lang: lang
                )
            }
    }

    private func headerTitle(snap: FaithCircleDashboardSnapshot, lang: AppLanguage) -> String {
        if let room = snap.circle {
            return room.name
        }
        return L.m(lang, en: "Circle", id: "Halaqah", nl: "Kring", fr: "Cercle", de: "Kreis", zh: "共修圈", ja: "サークル")
    }

    // MARK: - Subtle Sample Mode Strip (1-Tap Switch Back to Live Online Account)

    private func samplePreviewBanner(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(t.accent)
                .frame(width: 6, height: 6)

            Text(
                L.m(
                    lang,
                    en: "Sample preview with simulated members",
                    id: "Mode contoh dengan simulasi anggota",
                    nl: "Voorbeeldweergave",
                    fr: "Aperçu avec membres exemples",
                    de: "Vorschau mit Beispielmitgliedern",
                    zh: "示例同伴预览模式",
                    ja: "サンプルメンバー表示中"
                )
            )
            .font(.system(size: 12, weight: .regular))
            .foregroundStyle(t.secondaryInk)
            .lineLimit(1)

            Spacer(minLength: 6)

            Button {
                QuranHaptics.selection()
                Task {
                    await manager.exitSamplePreviewMode()
                }
            } label: {
                Text(L.m(lang, en: "Use My Account", id: "Pakai Akun Asli", nl: "Mijn account", fr: "Mon compte", de: "Mein Konto", zh: "切回真实账号", ja: "自分のアカウントへ"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.accent)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .frame(height: 38)
        .quranEditorialSurface(cornerRadius: 19)
    }

    // MARK: - Section 1: Minimalist Single-Line Live Presence & Fajr Strip

    @ViewBuilder
    private func liveStatusPillIfNeeded(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let activeReaders = snap.members.filter(\.isReadingQuranNow)
        let myMember = snap.members.first(where: \.isCurrentUser)
        let amAwake = myMember?.awakeForFajr ?? false
        let awakePeers = snap.members.filter(\.awakeForFajr)
        let showFajr = manager.isWithinFajrSolidarityWindow || !awakePeers.isEmpty

        if !activeReaders.isEmpty || showFajr {
            HStack(spacing: 10) {
                if !activeReaders.isEmpty {
                    HStack(spacing: 7) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 7, height: 7)

                        Text(livePresenceCopy(readers: activeReaders, lang: lang))
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                    }
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: "sunrise")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                        Text(
                            awakePeers.isEmpty
                                ? L.m(lang, en: "Fajr check-in", id: "Sapa Subuh", nl: "Fajr", fr: "Fajr", de: "Fajr", zh: "晨礼打卡", ja: "ファジュル")
                                : L.m(lang, en: "\(awakePeers.count) awake for Fajr", id: "\(awakePeers.count) hadir Subuh", nl: "\(awakePeers.count) wakker", fr: "\(awakePeers.count) au Fajr", de: "\(awakePeers.count) wach", zh: "\(awakePeers.count) 人已醒", ja: "\(awakePeers.count)人起床")
                        )
                        .font(.system(size: 12.5, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                    }
                }

                Spacer(minLength: 6)

                if showFajr {
                    Button {
                        guard !amAwake else { return }
                        QuranHaptics.success()
                        Task { await manager.checkInAwakeForFajr() }
                    } label: {
                        Text(
                            amAwake
                                ? L.m(lang, en: "Fajr ✓", id: "Subuh ✓", nl: "Fajr ✓", fr: "Fajr ✓", de: "Fajr ✓", zh: "已打卡", ja: "起床済")
                                : L.m(lang, en: "Awake", id: "Hadir Subuh", nl: "Wakker", fr: "Éveillé", de: "Wach", zh: "醒来", ja: "起床")
                        )
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(amAwake ? t.secondaryInk : t.accent)
                        .padding(.horizontal, 10)
                        .frame(height: 26)
                        .background(t.insetSurface, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(amAwake)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 40)
            .quranEditorialSurface(cornerRadius: 20)
            .animation(circleSpring, value: activeReaders.count)
        }
    }

    private func livePresenceCopy(readers: [FaithCircleMemberRing], lang: AppLanguage) -> String {
        if readers.count == 1, let only = readers.first {
            let surahSuffix: String = {
                if let sNum = only.activeSurahNumber, let sObj = repository.surah(sNum) {
                    return " · \(sObj.name)"
                }
                return ""
            }()
            if only.isCurrentUser {
                return L.m(lang, en: "Reading now\(surahSuffix)", id: "Sedang membaca\(surahSuffix)", nl: "Nu aan het lezen\(surahSuffix)", fr: "Lecture en cours\(surahSuffix)", de: "Liest gerade\(surahSuffix)", zh: "正在诵读\(surahSuffix)", ja: "読書中\(surahSuffix)")
            }
            return L.m(
                lang,
                en: "\(only.firstName) is reading\(surahSuffix)",
                id: "\(only.firstName) sedang mengaji\(surahSuffix)",
                nl: "\(only.firstName) leest\(surahSuffix)",
                fr: "\(only.firstName) lit\(surahSuffix)",
                de: "\(only.firstName) liest\(surahSuffix)",
                zh: "\(only.firstName) 正在诵读\(surahSuffix)",
                ja: "\(only.firstName)さんが読書中\(surahSuffix)"
            )
        }
        return L.m(
            lang,
            en: "\(readers.count) reading now",
            id: "\(readers.count) sahabat sedang mengaji",
            nl: "\(readers.count) lezen nu",
            fr: "\(readers.count) lisent",
            de: "\(readers.count) lesen gerade",
            zh: "\(readers.count) 人正在诵读",
            ja: "\(readers.count)人が読書中"
        )
    }

    // MARK: - Section 2: Clean Daily Rings (Harmonious Solo 1-Member Layout + 2..7 Multi-Member Layout)

    private func dailyRingsCard(
        room: FaithCircleRoom,
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(L.m(lang, en: "Today", id: "Hari Ini", nl: "Vandaag", fr: "Aujourd’hui", de: "Heute", zh: "今日进度", ja: "今日"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                Text("\(snap.members.count)/\(room.maxMembers)")
                    .font(.system(size: 12, weight: .regular).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    onOpenInvitePage()
                } label: {
                    Text(L.m(lang, en: "Invite", id: "Undang", nl: "Uitnodigen", fr: "Inviter", de: "Einladen", zh: "邀请", ja: "招待"))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(t.accent)
                }
                .buttonStyle(.plain)
            }

            if snap.members.count == 1, let solo = snap.members.first {
                // Serene Solo Layout when no friends have joined yet
                HStack(spacing: 14) {
                    Button {
                        QuranHaptics.selection()
                        onOpenPrivacyPage()
                    } label: {
                        HStack(spacing: 13) {
                            FaithCircleCleanRing(
                                ratio: solo.completionRatio,
                                initials: solo.initials,
                                isReadingNow: solo.isReadingQuranNow,
                                size: 52,
                                lineWidth: 4.0,
                                tokens: t
                            )

                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(Int((min(1.0, max(0.0, solo.completionRatio)) * 100).rounded()))% · \(solo.streakDays)d")
                                    .font(.system(size: 15, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.primaryInk)

                                Text(
                                    L.m(
                                        lang,
                                        en: "Solo space · Invite friends anytime",
                                        id: "Ruang pribadi · Undang sahabat kapan saja",
                                        nl: "Solo · Nodig later vrienden uit",
                                        fr: "Espace solo · Invitez vos proches à tout moment",
                                        de: "Solo · Lade jederzeit Freunde ein",
                                        zh: "个人空间 · 可随时邀请好友加入",
                                        ja: "ソロ空間 · いつでも仲間を招待可能"
                                    )
                                )
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 4)
                }
            } else {
                let colsCount = snap.members.count <= 4 ? max(2, snap.members.count) : 3
                let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: colsCount)

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(snap.members) { member in
                        Button {
                            QuranHaptics.selection()
                            if member.isCurrentUser {
                                onOpenPrivacyPage()
                            } else {
                                selectedNudgeMember = member
                            }
                        } label: {
                            VStack(spacing: 6) {
                                FaithCircleCleanRing(
                                    ratio: member.completionRatio,
                                    initials: member.initials,
                                    isReadingNow: member.isReadingQuranNow,
                                    size: 50,
                                    lineWidth: 3.8,
                                    tokens: t
                                )

                                VStack(spacing: 1) {
                                    Text(
                                        member.isCurrentUser
                                            ? L.m(lang, en: "You", id: "Kamu", nl: "Jij", fr: "Vous", de: "Du", zh: "我", ja: "自分")
                                            : member.firstName
                                    )
                                    .font(.system(size: 12.5, weight: member.isCurrentUser ? .semibold : .medium))
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)

                                    Text("\(Int((min(1.0, max(0.0, member.completionRatio)) * 100).rounded()))%")
                                        .font(.system(size: 11, weight: .regular).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if let latestNudge = snap.recentNudges.first {
                Divider().overlay(t.hairline)

                HStack(spacing: 7) {
                    Image(systemName: latestNudge.preset.systemIcon)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                    Text("\(latestNudge.senderName) · \(latestNudge.preset.title(for: lang))")
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                    Spacer()
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)
    }

    // MARK: - Section 3: Minimalist Shared Reading Card (30-Juz Khatam / Surah Al-Kahf)

    private func sharedReadingCard(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let myID = snap.profile.id

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(
                    snap.khatamPlan?.title.isEmpty == false
                        ? (snap.khatamPlan?.title ?? "")
                        : L.m(lang, en: "Shared Reading", id: "Bacaan Bersama", nl: "Samen lezen", fr: "Lecture partagée", de: "Gemeinsames Lesen", zh: "共读计划", ja: "共同読書")
                )
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(t.primaryInk)
                .lineLimit(1)

                Spacer()

                if let plan = snap.khatamPlan {
                    Text("\(Int((plan.overallProgress * 100.0).rounded()))%")
                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                }
            }

            if let plan = snap.khatamPlan {
                let myUnits = plan.units.filter { $0.claimedByID == myID }

                GeometryReader { geo in
                    let w = max(0, geo.size.width)
                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(t.insetSurface)
                        Capsule(style: .continuous)
                            .fill(t.accent)
                            .frame(width: max(plan.overallProgress > 0 ? 8 : 0, w * plan.overallProgress))
                            .animation(circleSpring, value: plan.overallProgress)
                    }
                }
                .frame(height: 6)

                Divider().overlay(t.hairline)

                HStack(spacing: 10) {
                    if let nextUnit = myUnits.first(where: { !$0.isCompleted }) ?? myUnits.first {
                        let targetPage = min(nextUnit.endPage, nextUnit.startPage + nextUnit.pagesReadCount)
                        let unitLabel = plan.missionType == .khatam30Juz
                            ? "Juz \(nextUnit.unitNumber)"
                            : L.m(lang, en: "Part \(nextUnit.unitNumber)", id: "Bagian \(nextUnit.unitNumber)", nl: "Deel \(nextUnit.unitNumber)", fr: "Partie \(nextUnit.unitNumber)", de: "Teil \(nextUnit.unitNumber)", zh: "第\(nextUnit.unitNumber)部分", ja: "パート\(nextUnit.unitNumber)")

                        Button {
                            QuranHaptics.selection()
                            openMushafPage(targetPage)
                        } label: {
                            HStack(spacing: 6) {
                                Text("\(unitLabel) · \(L.pageShort(lang)) \(nextUnit.startPage)–\(nextUnit.endPage)")
                                    .font(.system(size: 13, weight: .medium).monospacedDigit())
                                    .foregroundStyle(t.primaryInk)

                                Text("(\(nextUnit.pagesReadCount)/\(nextUnit.totalPages))")
                                    .font(.system(size: 12, weight: .regular).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button {
                            QuranHaptics.selection()
                            onOpenPortionsPage()
                        } label: {
                            Text(L.m(lang, en: "Choose a portion", id: "Pilih Juz / bagian", nl: "Kies een deel", fr: "Choisir une part", de: "Abschnitt wählen", zh: "选择认领段落", ja: "担当を選ぶ"))
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    Button {
                        QuranHaptics.selection()
                        onOpenPortionsPage()
                    } label: {
                        HStack(spacing: 4) {
                            Text(L.m(lang, en: "Portions", id: "Bagian", nl: "Delen", fr: "Portions", de: "Teile", zh: "分段", ja: "分担"))
                                .font(.system(size: 13, weight: .medium))
                            QuranRoundedIcon(glyph: .chevronRight, size: 10.5)
                        }
                        .foregroundStyle(t.accent)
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
                                .font(.system(size: 13, weight: .medium))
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
        .quranEditorialSurface(cornerRadius: 20)
    }

    // MARK: - Section 4: Minimalist Shared Verse Card (Resolved Locally from QuranRepository)

    private func sharedVerseCard(
        snap: FaithCircleDashboardSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(L.m(lang, en: "Shared Verse", id: "Ayat Pilihan", nl: "Gedeeld vers", fr: "Verset partagé", de: "Geteilter Vers", zh: "共鸣经文", ja: "共有された節"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                Spacer()

                if let shared = snap.latestSharedAyah, let tag = shared.reflectionTag {
                    Text(tag.title(for: lang))
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                }
            }

            if let shared = snap.latestSharedAyah {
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
                .buttonStyle(.plain)
            } else {
                Text(
                    L.m(
                        lang,
                        en: "Tap ••• on any verse while reading to pin it here and on the Home Screen Widget.",
                        id: "Ketuk ••• pada ayat mana pun saat membaca untuk menampilkannya di sini dan di Widget.",
                        nl: "Tik op ••• bij een vers om het hier en op je Widget te tonen.",
                        fr: "Touchez ••• sur un verset pour l’épingler ici et sur le Widget.",
                        de: "Tippe beim Lesen auf •••, um einen Vers hier und im Widget anzupinnen.",
                        zh: "阅读时点击任意经文的 ••• 即可固定在此处与桌面小组件。",
                        ja: "読書中に節の ••• をタップすると、こことウィジェットに表示されます。"
                    )
                )
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .lineSpacing(2)
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)
    }

    // MARK: - Section 5: Clean Grouped Prayers & 0.8s Heartbeat Haptic "Hold for Aamiin"

    private func prayersCard(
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
                            ? L.m(lang, en: "Set Intention", id: "Pilih Doa", nl: "Kies", fr: "Choisir", de: "Wählen", zh: "选择心愿", ja: "選ぶ")
                            : L.m(lang, en: "Edit", id: "Ubah", nl: "Wijzig", fr: "Modifier", de: "Ändern", zh: "修改", ja: "変更")
                    )
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(t.accent)
                }
                .buttonStyle(.plain)
            }

            if snap.prayerRequests.isEmpty {
                Text(
                    L.m(
                        lang,
                        en: "Choose a prayer intention — hold 0.8s to send a quiet heartbeat Aamiin.",
                        id: "Pilih satu niat doa — tahan 0,8 detik untuk mengaminkan dengan getaran lembut.",
                        nl: "Kies een gebedsintentie — houd 0,8s vast voor Aamiin.",
                        fr: "Choisissez une intention — maintenez 0,8 s pour dire Aamiin.",
                        de: "Wähle ein Bittgebet — 0,8 s halten für Aamiin.",
                        zh: "选择一项祈祷心愿，长按 0.8 秒送出心跳触感阿敏。",
                        ja: "祈りのテーマを選び、0.8秒長押しでアーミーンを送れます。"
                    )
                )
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .lineSpacing(2)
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
        .quranEditorialSurface(cornerRadius: 20)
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

// MARK: - 2. Crisp Monochrome-Accent Progress Ring (Clean Native Apple Gauge Style)

private struct FaithCircleCleanRing: View {
    let ratio: Double
    let initials: String
    let isReadingNow: Bool
    let size: CGFloat
    let lineWidth: CGFloat
    let tokens: QuranThemeTokens

    private var clamped: Double {
        min(1.0, max(0.0, ratio))
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(tokens.insetSurface, lineWidth: lineWidth)
                .frame(width: size, height: size)

            Circle()
                .trim(from: 0, to: max(0.03, clamped))
                .stroke(
                    tokens.accent,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: size, height: size)
                .animation(.spring(response: 0.35, dampingFraction: 0.82), value: clamped)

            Text(initials)
                .font(.system(size: max(11, size * 0.25), weight: .semibold))
                .foregroundStyle(tokens.primaryInk)

            if isReadingNow {
                Circle()
                    .fill(Color.green)
                    .frame(width: 9.5, height: 9.5)
                    .overlay(Circle().stroke(tokens.elevatedSurface, lineWidth: 1.8))
                    .offset(x: size * 0.35, y: -size * 0.35)
            }
        }
    }
}

// MARK: - 3. 0.8s Long-Press Heartbeat Haptic "Hold for Aamiin" Capsule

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
                    .fill(hasSaidAamiin ? tokens.accent.opacity(0.11) : tokens.insetSurface)

                if !hasSaidAamiin && holdProgress > 0 {
                    Capsule(style: .continuous)
                        .fill(tokens.accent.opacity(0.24))
                        .frame(width: max(0, fullWidth * holdProgress))
                }

                HStack(spacing: 6) {
                    if hasSaidAamiin {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(tokens.accent)
                    }

                    Text(buttonLabel)
                        .font(.system(size: 12.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(hasSaidAamiin ? tokens.accent : tokens.primaryInk)
                }
                .frame(maxWidth: .infinity)
            }
            .scaleEffect(isPressing ? 0.985 : 1.0)
            .animation(.spring(response: 0.28, dampingFraction: 0.80), value: isPressing)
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
        .frame(height: 34)
    }

    private var buttonLabel: String {
        let countSuffix = aamiinCount > 0 ? " · \(aamiinCount)" : ""
        if hasSaidAamiin {
            return "Aamiin\(countSuffix)"
        }
        if isPressing {
            return L.m(
                lang,
                en: "Aamiin...",
                id: "Aamiin...",
                nl: "Aamiin...",
                fr: "Aamiin...",
                de: "Aamiin...",
                zh: "阿敏…",
                ja: "アーミーン..."
            )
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

// MARK: - 4. Full-Page Native Reading Portions Screen (`SettingsSubpage.faithCirclePortions`)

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
                    // Native Segmented Switcher (30 Juz | Al-Kahf)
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

// MARK: - 5. Handle-Free Native `.quranDrawer` Sheets (Gentle Nudge, Prayer Picker, Share Ayah, Deep-Link Join)

struct FaithCircleMemberNudgeDrawer: View {
    @ObservedObject var manager: FaithCircleManager
    let member: FaithCircleMemberRing
    let lang: AppLanguage

    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @State private var sentPreset: FaithCircleNudgePreset? = nil

    var body: some View {
        let t = theme.tokens
        let cooldownSec = manager.remainingNudgeCooldown(for: member.id)
        let cooldownMins = max(1, Int(ceil(Double(cooldownSec) / 60.0)))

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: member.firstName,
                onClose: { dismiss() }
            ) {
                if cooldownSec > 0 {
                    Text("\(cooldownMins)m")
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .padding(.horizontal, 9)
                        .frame(height: 24)
                        .background(t.insetSurface, in: Capsule())
                }
            }
        } content: {
            VStack(spacing: 0) {
                ForEach(Array(FaithCircleNudgePreset.allCases.enumerated()), id: \.element.id) { index, preset in
                    if index > 0 {
                        Divider().overlay(t.hairline).padding(.leading, 44)
                    }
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
                                sentPreset = preset
                                try? await Task.sleep(nanoseconds: 420_000_000)
                                dismiss()
                            }
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: isSent ? "checkmark" : preset.systemIcon)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(isSent ? t.accent : t.primaryInk.opacity(0.82))
                                .frame(width: 20)

                            Text(preset.title(for: lang))
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(isSent ? t.accent : t.primaryInk)

                            Spacer()
                        }
                        .padding(.horizontal, 15)
                        .frame(height: 48)
                        .contentShape(Rectangle())
                        .opacity(cooldownSec > 0 && !isSent ? 0.45 : 1.0)
                    }
                    .buttonStyle(.plain)
                    .disabled(cooldownSec > 0)
                }
            }
            .quranEditorialSurface(cornerRadius: 18)
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 12)
        }
    }
}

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
                .buttonStyle(.plain)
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
                // Verse Preview Card (Matches AyahActionSheet)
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

                // Clean Minimalist Reflection Chips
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
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 12)
        }
    }
}

// MARK: - 6. Minimalist `Me` Tab Entry Row (Matches SettingsView Surface & Row DNA)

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
        .buttonStyle(.plain)
    }

    private func subtitleText(snap: FaithCircleDashboardSnapshot) -> String {
        guard let room = snap.circle else {
            return L.m(
                lang,
                en: "Start solo or with up to \(CircleConfig.maxCircleMembers) close friends",
                id: "Mulai sendiri atau bersama maks. \(CircleConfig.maxCircleMembers) sahabat",
                nl: "Start alleen of met tot \(CircleConfig.maxCircleMembers) vrienden",
                fr: "Seul ou jusqu’à \(CircleConfig.maxCircleMembers) proches",
                de: "Allein oder mit bis zu \(CircleConfig.maxCircleMembers) Freunden",
                zh: "可独自开始，或与至多 \(CircleConfig.maxCircleMembers) 位挚友共修",
                ja: "1人でも、最大\(CircleConfig.maxCircleMembers)人の仲間とも"
            )
        }
        if let plan = snap.khatamPlan {
            let pct = Int((plan.overallProgress * 100).rounded())
            return "\(snap.members.count)/\(room.maxMembers) · \(plan.title) \(pct)%"
        }
        return "\(snap.members.count)/\(room.maxMembers) · #IMN-\(room.inviteCode)"
    }
}
