import SwiftUI
import UIKit

// MARK: - Dedicated Full-Screen Native Prayer Page & Dedicated Fasting Page (Strictly Separated!)

struct PrayerTimesPageView: View {
    enum DisplayScope: String, Hashable, Sendable {
        case prayerOnly
        case fastingOnly
    }

    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var qiblaService: QuranQiblaService
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var scope: DisplayScope = .prayerOnly

    @Namespace private var pageModeNamespace
    @Namespace private var fastingSubTabNamespace
    @Namespace private var headerGpsMorphNS

    private enum PageSection: String, CaseIterable, Identifiable {
        case prayer
        case fasting
        var id: String { rawValue }
    }

    private enum FastingSubTab: String, CaseIterable, Identifiable {
        case main
        case secondary
        case duas
        var id: String { rawValue }
    }

    @State private var activeSection: PageSection = .prayer
    @State private var didSeedInitialSection: Bool = false
    @State private var fastingSubTab: FastingSubTab = .main
    @State private var fastingWeekOffset: Int = 0
    @State private var previewedUpcomingDateKey: String? = nil
    @State private var showDuaTransliteration: Bool = true
    @State private var copiedDuaID: String? = nil
    @State private var gpsMorphMessage: String? = nil
    @State private var gpsMorphDismissTask: Task<Void, Never>? = nil
    @State private var currentTimeZone: TimeZone = .current

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            TimelineView(.periodic(from: .now, by: 30.0)) { context in
                let now = context.date
                let snap = QuranPrayerCalculator.snapshot(
                    now: now,
                    presetID: store.prayerCityPresetID,
                    deviceTimeZone: currentTimeZone
                )
                let entered = snap.activeJustEnteredPrayer
                let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)
                let worship = store.worshipEntry(for: now)
                let inRamadan = store.isHijriRamadan(date: now)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        // Top Liquid Glass Switcher: [ Prayer Times | Fasting ] (Strictly Separated Content Inside Each!)
                        QuranSegmentedPillTrack {
                            ForEach(PageSection.allCases) { sec in
                                let selected = (activeSection == sec)
                                let title: String = {
                                    switch sec {
                                    case .prayer:
                                        return L.prayerTimesTitle(lang)
                                    case .fasting:
                                        return L.fastingPageTitle(lang)
                                    }
                                }()
                                let icon: String = (sec == .prayer) ? "sun.max" : "moon.stars"

                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.islandMorph) {
                                        activeSection = sec
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: icon)
                                            .font(.system(size: 12, weight: .semibold))
                                        Text(title)
                                            .font(.system(size: 13, weight: selected ? .semibold : .medium))
                                            .lineLimit(1)
                                    }
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 36)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "prayerFastingPageSeg", namespace: pageModeNamespace))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if activeSection == .prayer {
                            prayerSectionContent(
                                now: now,
                                snap: snap,
                                entered: entered,
                                emerald: emerald,
                                worship: worship,
                                inRamadan: inRamadan,
                                tokens: t,
                                lang: lang
                            )
                        } else {
                            fastingSectionContent(
                                now: now,
                                snap: snap,
                                inRamadan: inRamadan,
                                tokens: t,
                                lang: lang
                            )
                        }
                    }
                    .padding(.horizontal, 18)
                    .quranSmartBottomClearance(hasNavbar: false)
                    .quranAdaptiveCanvasColumn()
                }
                .ignoresSafeArea(edges: .bottom)
                .quranSubpageScrollTopClearance()
                .quranStatusBarScrollBlur()
            }

            // Floating Top Native iOS 26 / 27 Liquid Glass Header
            topHeaderBar(tokens: t, lang: lang)
                .quranSubpageFloatingHeaderAnchor()
                .quranAdaptiveCanvasColumn()
                .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
        .onAppear {
            if !didSeedInitialSection {
                didSeedInitialSection = true
                if scope == .fastingOnly || store.initialPrayerPageFocusFasting {
                    activeSection = .fasting
                    store.initialPrayerPageFocusFasting = false
                } else {
                    activeSection = .prayer
                }
            } else if store.initialPrayerPageFocusFasting {
                withAnimation(QuranLiquidSpring.islandMorph) {
                    activeSection = .fasting
                }
                store.initialPrayerPageFocusFasting = false
            }
        }
        .onChange(of: store.initialPrayerPageFocusFasting) { _, focusFast in
            if focusFast {
                withAnimation(QuranLiquidSpring.islandMorph) {
                    activeSection = .fasting
                }
                store.initialPrayerPageFocusFasting = false
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            currentTimeZone = .current
        }
    }

    // MARK: - Section 1: Prayer Schedule & Daily Check-In

    @ViewBuilder
    private func prayerSectionContent(
        now: Date,
        snap: PrayerSnapshot,
        entered: PrayerEntry?,
        emerald: Color,
        worship: DailyWorshipEntry,
        inRamadan: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        // 1. Live Solar Countdown Hero Card (With Soft Theme- & Light/Dark-Adaptive Animated Interior Backdrop)
        let activeHeroKind = (entered ?? snap.nextPrayer).kind
        let heroCornerRadius: CGFloat = 22
        let heroShape = RoundedRectangle(cornerRadius: heroCornerRadius, style: .continuous)

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(
                        entered != nil
                            ? L.m(
                                lang,
                                en: "Prayer Time Entered",
                                id: "Waktu Sholat Masuk",
                                nl: "Gebedstijd ingegaan",
                                fr: "Heure de prière entrée",
                                de: "Gebetszeit eingetreten",
                                zh: "礼拜时间已到",
                                ja: "礼拝時刻に入りました"
                            )
                            : L.nextPrayerLabel(lang)
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(entered != nil ? emerald : t.secondaryInk)

                    Text(activeHeroKind.title(for: lang))
                        .font(.system(size: 30, weight: .bold))
                        .tracking(-0.7)
                        .foregroundStyle(t.primaryInk)

                    Text("\(snap.preset.cityName) · \(snap.timeZoneBadge) · \(store.hijriDateString(date: now))")
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(snap.formattedTime((entered ?? snap.nextPrayer).time))
                        .font(.system(size: 28, weight: .bold).monospacedDigit())
                        .tracking(-0.6)
                        .foregroundStyle(entered != nil ? emerald : t.accent)

                    HStack(spacing: 4) {
                        if chrome.activeDrawerCount == 0 && !chrome.isAnyScrollActive && scenePhase == .active {
                            TimelineView(.periodic(from: .now, by: 1.0)) { tick in
                                let liveRemaining = max(0, Int(snap.nextPrayer.time.timeIntervalSince(tick.date)))
                                let hh = liveRemaining / 3600
                                let mm = (liveRemaining % 3600) / 60
                                let ss = liveRemaining % 60
                                Text(String(format: "−%02d:%02d:%02d", hh, mm, ss))
                                    .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                    .contentTransition(.numericText(countsDown: true))
                                    .foregroundStyle(t.primaryInk)
                            }
                        } else {
                            let liveRemaining = max(0, Int(snap.nextPrayer.time.timeIntervalSinceNow))
                            let hh = liveRemaining / 3600
                            let mm = (liveRemaining % 3600) / 60
                            let ss = liveRemaining % 60
                            Text(String(format: "−%02d:%02d:%02d", hh, mm, ss))
                                .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                        }
                        Text(L.prayerLeft(lang))
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                    }
                }
            }
        }
        .padding(20)
        .background {
            ZStack {
                heroShape
                    .fill(t.elevatedSurface)

                PrayerHeroAmbientBackdrop(
                    prayerKind: activeHeroKind,
                    isEntered: entered != nil,
                    isDark: isDarkResolved,
                    tokens: t
                )
                .id("prayer-hero-atmo-\(activeHeroKind.rawValue)-\(entered != nil)")
            }
            .clipShape(heroShape)
        }
        .clipShape(heroShape)
        .overlay(
            heroShape
                .strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: isDarkResolved ? Color.white.opacity(0.22) : Color.white.opacity(0.84), location: 0.0),
                            .init(color: t.hairline, location: 0.55),
                            .init(color: t.accent.opacity(isDarkResolved ? 0.24 : 0.16), location: 1.0)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.85
                )
        )
        .shadow(
            color: Color.black.opacity(isDarkResolved ? 0.24 : 0.05),
            radius: isDarkResolved ? 14 : 10,
            x: 0,
            y: 4
        )

        // 2. Quick Prayer Companion Cards: Qibla Compass & Daily Adhkar / Du'a (Zero Fasting Mixing!)
        HStack(spacing: 10) {
            Button {
                QuranHaptics.selection()
                store.showQiblaSheet = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "location.north.line")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .frame(width: 34, height: 34)
                        .background(t.accent.opacity(0.12), in: Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.qiblaTitle(lang))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text("\(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer(minLength: 0)
                }
                .padding(13)
                .frame(maxWidth: .infinity)
                .quranEditorialSurface(cornerRadius: 18)
            }
            .quranElasticCardPress()

            let recommendedAdhkar = AdhkarCategory.recommendedForCurrentHour(date: now, presetID: store.prayerCityPresetID)
            Button {
                QuranHaptics.selection()
                store.openAdhkar()
            } label: {
                HStack(spacing: 10) {
                    QuranAdhkarBeadsIcon(size: 15.5, strokeWidth: 1.75)
                        .foregroundStyle(t.softGold)
                        .frame(width: 34, height: 34)
                        .background(t.softGold.opacity(0.14), in: Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text(
                            L.m(
                                lang,
                                en: "Adhkar",
                                id: "Dzikir",
                                nl: "Adhkar",
                                fr: "Adhkar",
                                de: "Adhkar",
                                zh: "赞词",
                                ja: "ズィクル"
                            )
                        )
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                        Text(recommendedAdhkar.title(for: lang))
                            .font(.system(size: 11.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(13)
                .frame(maxWidth: .infinity)
                .quranEditorialSurface(cornerRadius: 18)
            }
            .quranElasticCardPress()
        }

        // 3. Today's Full 6-Time Schedule (with Inline Daily Prayer Check-In Log!)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L.prayerTodayLabel(lang))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)
                    .padding(.leading, 4)

                Spacer()

                Text("\(worship.obligatoryCompletedCount)/5")
                    .font(.system(size: 11, weight: .bold).monospacedDigit())
                    .foregroundStyle(worship.obligatoryCompletedCount == 5 ? t.primaryButtonLabel : t.accent)
                    .padding(.horizontal, 8)
                    .frame(height: 20)
                    .background(
                        worship.obligatoryCompletedCount == 5 ? t.accent : t.accent.opacity(0.12),
                        in: Capsule()
                    )
            }

            VStack(spacing: 0) {
                ForEach(Array(snap.todayEntries.enumerated()), id: \.element.id) { idx, entry in
                    let isNext = (entry.kind == snap.nextPrayer.kind && abs(entry.time.timeIntervalSince(snap.nextPrayer.time)) < 120)
                    let hasPassed = entry.time <= now
                    let isLogged = worship.completedPrayers.contains(entry.kind.rawValue)

                    HStack(spacing: 12) {
                        Image(systemName: entry.kind.systemIcon)
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(isNext ? t.accent : (hasPassed ? t.secondaryInk.opacity(0.58) : t.primaryInk))
                            .frame(width: 32, height: 32)
                            .background(isNext ? t.accent.opacity(0.14) : t.insetSurface, in: Circle())

                        Text(entry.kind.title(for: lang))
                            .font(.system(size: 15, weight: isNext ? .semibold : .medium))
                            .foregroundStyle(hasPassed && !isNext && !isLogged ? t.secondaryInk : t.primaryInk)

                        Spacer()

                        if isNext {
                            Text(L.prayerUpNext(lang))
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 8.5)
                                .padding(.vertical, 3)
                                .background(t.accent.opacity(0.12), in: Capsule())
                        }

                        Text(snap.formattedTime(entry.time))
                            .font(.system(size: 15, weight: isNext ? .bold : .medium).monospacedDigit())
                            .foregroundStyle(isNext ? t.accent : (hasPassed ? t.secondaryInk.opacity(0.75) : t.primaryInk))

                        if entry.kind.isObligatory {
                            Button {
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.toggleWorshipPrayer(entry.kind.rawValue, for: now)
                                }
                            } label: {
                                Image(systemName: isLogged ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20, weight: .medium))
                                    .foregroundStyle(isLogged ? t.accent : t.strongHairline)
                                    .contentTransition(.symbolEffect(.replace))
                                    .frame(width: 28, height: 28)
                                    .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(entry.kind.title(for: lang))
                        } else {
                            Color.clear.frame(width: 28, height: 28)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12.5)
                    .background(isNext ? t.accent.opacity(0.06) : Color.clear)

                    if idx < snap.todayEntries.count - 1 {
                        Divider().overlay(t.hairline).padding(.leading, 60)
                    }
                }
            }
            .quranEditorialSurface(cornerRadius: 20)
        }

        // 4. Astronomical Sunnah Prayer Windows (Pure Shalat — Zero Fasting/Imsak Items!)
        VStack(alignment: .leading, spacing: 8) {
            Text(
                L.m(
                    lang,
                    en: "Sunnah Prayer Windows",
                    id: "Waktu Sholat Sunnah",
                    nl: "Sunnah-gebedstijden",
                    fr: "Créneaux de prières Sunnah",
                    de: "Sunnah-Gebetszeiten",
                    zh: "圣行拜时段",
                    ja: "スンナ礼拝の時間帯"
                )
            )
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 4)

            HStack(spacing: 9) {
                tappableSunnahTile(
                    title: L.m(
                        lang,
                        en: "Tahajjud",
                        id: "Tahajjud",
                        nl: "Tahajjud",
                        fr: "Tahajjud",
                        de: "Tahajjud",
                        zh: "夜间拜",
                        ja: "タハッジュド"
                    ),
                    time: snap.formattedTime(snap.lastThirdNightTime),
                    isLogged: worship.completedPrayers.contains("tahajjud"),
                    tokens: t
                ) {
                    withAnimation(QuranLiquidSpring.morph) {
                        store.toggleWorshipPrayer("tahajjud", for: now)
                    }
                }
                sunnahTile(
                    title: L.m(
                        lang,
                        en: "Ishraq",
                        id: "Isyraq",
                        nl: "Ishraq",
                        fr: "Ishraq",
                        de: "Ishraq",
                        zh: "日出拜",
                        ja: "イシュラーク"
                    ),
                    time: snap.formattedTime(snap.sunriseTime.addingTimeInterval(15 * 60)),
                    tokens: t
                )
                tappableSunnahTile(
                    title: L.m(
                        lang,
                        en: "Dhuha",
                        id: "Dhuha",
                        nl: "Dhuha",
                        fr: "Dhuha",
                        de: "Dhuha",
                        zh: "杜哈拜",
                        ja: "ドゥハー"
                    ),
                    time: snap.formattedTime(snap.dhuhaTime),
                    isLogged: worship.completedPrayers.contains("dhuha"),
                    tokens: t
                ) {
                    withAnimation(QuranLiquidSpring.morph) {
                        store.toggleWorshipPrayer("dhuha", for: now)
                    }
                }
            }

            if inRamadan {
                let tarawihDone = worship.completedPrayers.contains("tarawih")
                Button {
                    withAnimation(QuranLiquidSpring.morph) {
                        store.toggleWorshipPrayer("tarawih", for: now)
                    }
                } label: {
                    HStack {
                        Image(systemName: tarawihDone ? "checkmark.circle.fill" : "moon.stars")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(tarawihDone ? t.softGold : t.secondaryInk)
                        Text(
                            L.m(
                                lang,
                                en: "Tarawih Prayer",
                                id: "Sholat Tarawih",
                                nl: "Tarawih-gebed",
                                fr: "Prière de Tarawih",
                                de: "Tarawih-Gebet",
                                zh: "泰拉威拜",
                                ja: "タラーウィーフ礼拝"
                            )
                        )
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text(
                            tarawihDone
                                ? L.m(lang, en: "Logged", id: "Tercatat", nl: "Gelogd", fr: "Noté", de: "Erfasst", zh: "已记录", ja: "記録済み")
                                : L.m(lang, en: "Mark Done", id: "Tandai", nl: "Markeer", fr: "Marquer", de: "Markieren", zh: "标记完成", ja: "記録する")
                        )
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(tarawihDone ? t.softGold : t.accent)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .quranEditorialSurface(cornerRadius: 16)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Section 2: Clean, Interactive Fasting Companion (Single Today Check-In, Navigable Week, Live Solar Preview & 1-Tap Qadha)

    @ViewBuilder
    private func fastingSectionContent(
        now: Date,
        snap: PrayerSnapshot,
        inRamadan: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let todayCtx = store.islamicDayContext(for: now)
        let fastedToday = store.isDateFasted(now)
        let forbiddenToday = (todayCtx?.isFastingForbidden == true)
        let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)
        let isBeforeFajr = now < snap.fajrTime
        let isDaytimeFast = (now >= snap.fajrTime && now < snap.maghribTime)

        // 1. Unified Interactive Solar Hero Card (Imsak · Fajr · Iftar + Authoritative Single Today Check-In!)
        VStack(spacing: 14) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2.5) {
                    Text(
                        todayCtx?.label
                            ?? L.m(lang, en: "Today's Schedule", id: "Jadwal Puasa Hari Ini", nl: "Schema van vandaag", fr: "Horaire d'aujourd'hui", de: "Heutiger Zeitplan", zh: "今日斋戒时刻", ja: "本日の断食時刻")
                    )
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(forbiddenToday ? Color.orange : t.primaryInk)
                    .lineLimit(1)

                    Text("\(snap.preset.cityName) · \(store.hijriDateString(date: now))")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                if forbiddenToday {
                    Text(
                        L.m(lang, en: "No Fasting", id: "Dilarang Puasa", nl: "Niet vasten", fr: "Jeûne interdit", de: "Kein Fasten", zh: "禁止斋戒", ja: "断食禁止日")
                    )
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.orange)
                    .padding(.horizontal, 11)
                    .frame(height: 30)
                    .background(Color.orange.opacity(0.14), in: Capsule())
                } else {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.toggleFastLogged(for: now)
                        }
                    } label: {
                        HStack(spacing: 5.5) {
                            Image(systemName: fastedToday ? "checkmark.circle.fill" : "plus.circle.fill")
                                .font(.system(size: 13.5, weight: .semibold))
                                .contentTransition(.symbolEffect(.replace))
                            Text(
                                fastedToday
                                    ? L.m(lang, en: "Fasting", id: "Berpuasa", nl: "Vastend", fr: "En jeûne", de: "Fastend", zh: "斋戒中", ja: "断食中")
                                    : L.m(lang, en: "Fast Today", id: "Puasa Hari Ini", nl: "Vast vandaag", fr: "Jeûner", de: "Heute fasten", zh: "今日斋戒", ja: "今日断食")
                            )
                            .font(.system(size: 12.5, weight: .semibold))
                            .lineLimit(1)
                        }
                        .foregroundStyle(fastedToday ? Color.white : t.accent)
                        .padding(.horizontal, 13)
                        .frame(height: 33)
                        .background(fastedToday ? emerald : t.accent.opacity(0.13), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider().overlay(t.hairline)

            HStack(spacing: 0) {
                fastingTimeColumn(
                    label: L.m(lang, en: "Imsak", id: "Imsak", nl: "Imsak", fr: "Imsak", de: "Imsak", zh: "封斋前", ja: "イムサーク"),
                    time: snap.formattedTime(snap.imsakTime),
                    highlight: isBeforeFajr,
                    tokens: t
                )
                Divider().frame(height: 30).overlay(t.hairline)
                fastingTimeColumn(
                    label: PrayerKind.fajr.title(for: lang),
                    time: snap.formattedTime(snap.fajrTime),
                    highlight: false,
                    tokens: t
                )
                Divider().frame(height: 30).overlay(t.hairline)
                fastingTimeColumn(
                    label: L.m(
                        lang,
                        en: "Iftar · Maghrib",
                        id: "Buka · Maghrib",
                        nl: "Iftar · Maghrib",
                        fr: "Iftar · Maghrib",
                        de: "Iftar · Maghrib",
                        zh: "开斋 · 昏礼",
                        ja: "イフタール · マグリブ"
                    ),
                    time: snap.formattedTime(snap.maghribTime),
                    highlight: isDaytimeFast || !isBeforeFajr,
                    tokens: t
                )
            }

            if let dayProg = snap.fastingDayProgress(at: now) {
                let secsToIftar = max(0, Int(snap.maghribTime.timeIntervalSince(now)))
                let hrs = secsToIftar / 3600
                let mins = (secsToIftar % 3600) / 60
                let pct = Int((dayProg * 100).rounded())

                VStack(spacing: 5.5) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(LinearGradient(colors: [t.accent, t.softGold], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(8, geo.size.width * dayProg))
                        }
                    }
                    .frame(height: 5.5)

                    HStack {
                        Text(
                            L.m(
                                lang,
                                en: "Daytime Fast · \(pct)%",
                                id: "Waktu Puasa · \(pct)%",
                                nl: "Vastentijd · \(pct)%",
                                fr: "Temps de jeûne · \(pct)%",
                                de: "Fastenzeit · \(pct)%",
                                zh: "斋戒进度 · \(pct)%",
                                ja: "断食進行 · \(pct)%"
                            )
                        )
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)

                        Spacer()

                        Text(
                            hrs > 0
                                ? L.m(
                                    lang,
                                    en: "Iftar in \(hrs)h \(mins)m",
                                    id: "Buka \(hrs)j \(mins)m lagi",
                                    nl: "Iftar over \(hrs)u \(mins)m",
                                    fr: "Iftar dans \(hrs)h \(mins)m",
                                    de: "Iftar in \(hrs)Std \(mins)Min",
                                    zh: "距开斋 \(hrs)小时\(mins)分",
                                    ja: "イフタールまで\(hrs)時間\(mins)分"
                                )
                                : L.m(
                                    lang,
                                    en: "Iftar in \(mins)m",
                                    id: "Buka \(mins)m lagi",
                                    nl: "Iftar over \(mins)m",
                                    fr: "Iftar dans \(mins)m",
                                    de: "Iftar in \(mins)Min",
                                    zh: "距开斋 \(mins)分钟",
                                    ja: "イフタールまで\(mins)分"
                                )
                        )
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                    }
                }
            } else if isBeforeFajr {
                let targetSahurEnd = now < snap.imsakTime ? snap.imsakTime : snap.fajrTime
                let isCountingToImsak = now < snap.imsakTime
                let secsLeft = max(0, Int(targetSahurEnd.timeIntervalSince(now)))
                let hrs = secsLeft / 3600
                let mins = (secsLeft % 3600) / 60

                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(t.softGold)
                        Text(
                            L.m(
                                lang,
                                en: "Sahur Window",
                                id: "Waktu Sahur",
                                nl: "Sahur-tijd",
                                fr: "Temps du Sahur",
                                de: "Sahur-Zeit",
                                zh: "封斋饭时段",
                                ja: "スフール時間"
                            )
                        )
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                    }

                    Spacer()

                    Text(
                        isCountingToImsak
                            ? (hrs > 0
                                ? L.m(lang, en: "Imsak in \(hrs)h \(mins)m", id: "Imsak \(hrs)j \(mins)m lagi", nl: "Imsak over \(hrs)u \(mins)m", fr: "Imsak dans \(hrs)h \(mins)m", de: "Imsak in \(hrs)Std \(mins)Min", zh: "距封斋前 \(hrs)小时\(mins)分", ja: "イムサークまで\(hrs)時間\(mins)分")
                                : L.m(lang, en: "Imsak in \(mins)m", id: "Imsak \(mins)m lagi", nl: "Imsak over \(mins)m", fr: "Imsak dans \(mins)m", de: "Imsak in \(mins)Min", zh: "距封斋前 \(mins)分钟", ja: "イムサークまで\(mins)分"))
                            : L.m(lang, en: "Fajr in \(mins)m", id: "Subuh \(mins)m lagi", nl: "Fajr over \(mins)m", fr: "Fajr dans \(mins)m", de: "Fajr in \(mins)Min", zh: "距晨礼 \(mins)分钟", ja: "ファジュルまで\(mins)分")
                    )
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.softGold)
                }
                .padding(.top, 2)
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)

        // 2. Context-Adaptive Sub-Tabs
        QuranSegmentedPillTrack {
            ForEach(FastingSubTab.allCases) { item in
                let selected = (fastingSubTab == item)
                let qadhaBadgeCount = max(0, store.qadhaTargetDays - store.qadhaCompletedDays)
                let label: String = {
                    if inRamadan {
                        switch item {
                        case .main:
                            return L.m(lang, en: "Days", id: "Hari", nl: "Dagen", fr: "Jours", de: "Tage", zh: "日程", ja: "日数")
                        case .secondary:
                            return L.m(lang, en: "Juz & Qadha", id: "Juz & Qadha", nl: "Juz & Qadha", fr: "Juz & Qadha", de: "Juz & Qadha", zh: "卷次与补斋", ja: "ジュズ・カダー")
                        case .duas:
                            return L.m(lang, en: "Du'as", id: "Doa", nl: "Du'a's", fr: "Douas", de: "Du'as", zh: "祈祷", ja: "祈り")
                        }
                    } else {
                        switch item {
                        case .main:
                            return L.m(lang, en: "Sunnah", id: "Sunnah", nl: "Sunnah", fr: "Sunnah", de: "Sunnah", zh: "圣行", ja: "スンナ")
                        case .secondary:
                            let base = L.m(lang, en: "Qadha", id: "Qadha", nl: "Qadha", fr: "Qadha", de: "Qadha", zh: "补斋", ja: "カダー")
                            return qadhaBadgeCount > 0 ? "\(base) · \(qadhaBadgeCount)" : base
                        case .duas:
                            return L.m(lang, en: "Du'a", id: "Doa", nl: "Du'a", fr: "Doua", de: "Du'a", zh: "祈祷", ja: "祈り")
                        }
                    }
                }()
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) { fastingSubTab = item }
                } label: {
                    Text(label)
                        .font(.system(size: 12.5, weight: selected ? .semibold : .medium).monospacedDigit())
                        .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .modifier(ActiveGlassPillModifier(isActive: selected, id: "fastingPageSubTab", namespace: fastingSubTabNamespace))
                }
                .buttonStyle(.plain)
            }
        }

        if inRamadan {
            switch fastingSubTab {
            case .main:
                ramadanThirtyDayGrid(tokens: t, lang: lang)
                yearRoundSunnahSection(now: now, tokens: t, lang: lang)
            case .secondary:
                ramadanJuzGrid(tokens: t, lang: lang)
                qadhaTrackerSection(tokens: t, lang: lang)
            case .duas:
                ramadanDuasSection(tokens: t, inRamadan: true, lang: lang)
            }
        } else {
            switch fastingSubTab {
            case .main:
                yearRoundSunnahSection(now: now, tokens: t, lang: lang)
            case .secondary:
                qadhaTrackerSection(tokens: t, lang: lang)
            case .duas:
                ramadanDuasSection(tokens: t, inRamadan: false, lang: lang)
            }
        }
    }

    private func yearRoundSunnahSection(now: Date, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: now)
        let upcoming = upcomingSunnahDates(from: now, limit: 5)
        let monthPrefix: String = {
            let f = DateFormatter()
            f.dateFormat = "yyyy-MM"
            return f.string(from: now)
        }()
        let monthCount = store.fastedDateKeys.filter { $0.hasPrefix(monthPrefix) }.count
        let qadhaRemaining = max(0, store.qadhaTargetDays - store.qadhaCompletedDays)
        let weekAnchor = cal.date(byAdding: .day, value: fastingWeekOffset * 7, to: todayStart) ?? todayStart
        let weekDays = currentWeekDates(around: weekAnchor)
        let weekSpanLabel: String = {
            guard let first = weekDays.first, let last = weekDays.last else { return "" }
            let f = DateFormatter()
            f.locale = Locale(identifier: lang.localeIdentifier)
            f.dateFormat = "d MMM"
            return "\(f.string(from: first)) – \(f.string(from: last))"
        }()

        return VStack(alignment: .leading, spacing: 14) {
            if !store.hasConfiguredRamadanStartOnce,
               let ramadanInfo = store.upcomingRamadanStartInfo(from: now),
               ramadanInfo.daysUntil >= 0,
               store.confirmedRamadanStartYear != ramadanInfo.hijriYear {
                let isH2Window = (0...3).contains(ramadanInfo.daysUntil)
                let dateText: String = {
                    let f = DateFormatter()
                    f.locale = Locale(identifier: lang.localeIdentifier)
                    f.dateFormat = "EEE, d MMM yyyy"
                    return f.string(from: ramadanInfo.firstDayDate)
                }()
                let badgeText: String = {
                    if ramadanInfo.daysUntil == 0 {
                        return L.m(
                            lang,
                            en: "Ramadan Eve",
                            id: "Malam 1 Ramadhan",
                            nl: "Vooravond Ramadan",
                            fr: "Veille du Ramadan",
                            de: "Vorabend des Ramadan",
                            zh: "斋月前夜",
                            ja: "ラマダン前夜"
                        )
                    }
                    return L.m(
                        lang,
                        en: "H-\(ramadanInfo.daysUntil) to Ramadan",
                        id: "H-\(ramadanInfo.daysUntil) Menuju Ramadhan",
                        nl: "Nog \(ramadanInfo.daysUntil)d tot Ramadan",
                        fr: "J-\(ramadanInfo.daysUntil) avant Ramadan",
                        de: "Noch \(ramadanInfo.daysUntil)T bis Ramadan",
                        zh: "距斋月还有 \(ramadanInfo.daysUntil) 天",
                        ja: "ラマダンまであと\(ramadanInfo.daysUntil)日"
                    )
                }()

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        QuranHilalHorizonIcon(size: 20, color: isH2Window ? t.softGold : t.accent)
                            .frame(width: 36, height: 36)
                            .background((isH2Window ? t.softGold : t.accent).opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(
                                isH2Window
                                    ? badgeText
                                    : L.m(
                                        lang,
                                        en: "1st of Ramadan Schedule",
                                        id: "Jadwal Awal 1 Ramadhan",
                                        nl: "Startdatum 1 Ramadan",
                                        fr: "Date du 1er Ramadan",
                                        de: "Startdatum 1. Ramadan",
                                        zh: "斋月首日安排",
                                        ja: "ラマダン初日の設定"
                                    )
                            )
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(t.primaryInk)

                            Text(
                                isH2Window
                                    ? L.m(
                                        lang,
                                        en: "Choose which date your fasting begins · \(dateText)",
                                        id: "Tentukan ikut mulai puasa kapan · \(dateText)",
                                        nl: "Kies op welke datum je begint met vasten · \(dateText)",
                                        fr: "Choisissez la date de début de votre jeûne · \(dateText)",
                                        de: "Wähle das Startdatum deines Fastens · \(dateText)",
                                        zh: "选择您开始斋戒的日期 · \(dateText)",
                                        ja: "断食を開始する日を選択 · \(dateText)"
                                    )
                                    : "\(dateText) · \(store.hijriMethod.shortTitle(for: lang))"
                            )
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(2)
                        }

                        Spacer(minLength: 4)

                        Button {
                            QuranHaptics.selection()
                            store.showHilalSettingsSheet = true
                        } label: {
                            Text(L.m(lang, en: "Set Date", id: "Atur", nl: "Instellen", fr: "Régler", de: "Festlegen", zh: "设置", ja: "設定"))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(isH2Window ? t.primaryButtonLabel : t.accent)
                                .padding(.horizontal, 13)
                                .frame(height: 31)
                                .background(
                                    isH2Window ? t.accent : t.accent.opacity(0.13),
                                    in: Capsule()
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
                .background(
                    isH2Window ? t.softGold.opacity(0.10) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .quranEditorialSurface(cornerRadius: 18)
            }

            // Interactive Summary Row (Tapping Qadha or Total jumps straight to Qadha / History; Month resets week!)
            HStack(spacing: 9) {
                Button {
                    guard fastingWeekOffset != 0 else { return }
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        fastingWeekOffset = 0
                    }
                } label: {
                    fastingStatTile(
                        value: "\(monthCount)",
                        label: L.m(lang, en: "This Month", id: "Bulan Ini", nl: "Deze maand", fr: "Ce mois-ci", de: "Diesen Monat", zh: "本月", ja: "今月"),
                        tint: t.accent,
                        showChevron: false,
                        tokens: t
                    )
                }
                .buttonStyle(.plain)

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        fastingSubTab = .secondary
                    }
                } label: {
                    fastingStatTile(
                        value: "\(store.fastedDateKeys.count)",
                        label: L.m(lang, en: "Total Fasts", id: "Total Puasa", nl: "Totaal gevast", fr: "Total jeûné", de: "Gesamt gefastet", zh: "累计斋戒", ja: "累計断食"),
                        tint: t.primaryInk,
                        showChevron: !store.fastedDateKeys.isEmpty,
                        tokens: t
                    )
                }
                .buttonStyle(.plain)

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        fastingSubTab = .secondary
                    }
                } label: {
                    fastingStatTile(
                        value: store.qadhaTargetDays > 0 && qadhaRemaining == 0 ? "✓" : "\(qadhaRemaining)",
                        label: L.m(lang, en: "Qadha Left", id: "Sisa Qadha", nl: "Qadha over", fr: "Qadha restant", de: "Offene Qadha", zh: "剩余补斋", ja: "残りカダー"),
                        tint: qadhaRemaining > 0 ? t.softGold : t.accent,
                        showChevron: true,
                        tokens: t
                    )
                }
                .buttonStyle(.plain)
            }

            // Interactive Navigable 7-Day Week Log (Zero duplicate "Log Today" button; tap past/today to log, browse weeks with < / >!)
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(
                                fastingWeekOffset == 0
                                    ? L.m(lang, en: "This Week", id: "Minggu Ini", nl: "Deze week", fr: "Cette semaine", de: "Diese Woche", zh: "本周记录", ja: "今週の記録")
                                    : weekSpanLabel
                            )
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)

                            if fastingWeekOffset == 0 {
                                Text("· \(weekSpanLabel)")
                                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                            }
                        }

                        HStack(spacing: 5) {
                            Circle()
                                .fill(t.softGold)
                                .frame(width: 5, height: 5)
                            Text(
                                L.m(
                                    lang,
                                    en: "Sunnah",
                                    id: "Sunnah",
                                    nl: "Sunnah",
                                    fr: "Sunnah",
                                    de: "Sunnah",
                                    zh: "圣行斋",
                                    ja: "スンナ"
                                )
                            )
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 5) {
                        if fastingWeekOffset != 0 {
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    fastingWeekOffset = 0
                                }
                            } label: {
                                Text(L.today(lang))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .padding(.horizontal, 9)
                                    .frame(height: 27)
                                    .background(t.accent.opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .transition(.opacity.combined(with: .scale(scale: 0.85)))
                        }

                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                fastingWeekOffset -= 1
                            }
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 27, height: 27)
                                .background(t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            guard fastingWeekOffset < 1 else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                fastingWeekOffset += 1
                            }
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(fastingWeekOffset < 1 ? t.primaryInk : t.secondaryInk.opacity(0.35))
                                .frame(width: 27, height: 27)
                                .background(t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .disabled(fastingWeekOffset >= 1)
                    }
                }

                HStack(spacing: 6) {
                    ForEach(weekDays, id: \.self) { day in
                        let dayStart = cal.startOfDay(for: day)
                        let isToday = (dayStart == todayStart)
                        let isFuture = (dayStart > todayStart)
                        let logged = !isFuture && store.isDateFasted(dayStart)
                        let ctx = store.islamicDayContext(for: dayStart)
                        let isSunnah = (ctx?.isSunnahFast == true && ctx?.isFastingForbidden != true)
                        let isForbidden = (ctx?.isFastingForbidden == true)

                        Button {
                            guard !isForbidden && !isFuture else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.toggleFastLogged(for: dayStart)
                            }
                        } label: {
                            VStack(spacing: 5.5) {
                                Text(shortWeekdaySymbol(for: dayStart, lang: lang))
                                    .font(.system(size: 10.5, weight: isToday ? .bold : .semibold))
                                    .foregroundStyle(isToday ? t.accent : t.secondaryInk)

                                ZStack {
                                    Circle()
                                        .fill(
                                            logged
                                                ? t.accent
                                                : (isToday ? t.accent.opacity(0.13) : t.insetSurface.opacity(isFuture ? 0.55 : 1.0))
                                        )
                                        .frame(width: 35, height: 35)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(
                                                    isToday && !logged
                                                        ? t.accent
                                                        : (isFuture && isSunnah ? t.softGold.opacity(0.55) : Color.clear),
                                                    lineWidth: 1.2
                                                )
                                        )

                                    if logged {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(t.primaryButtonLabel)
                                    } else {
                                        Text("\(cal.component(.day, from: dayStart))")
                                            .font(.system(size: 12.5, weight: isToday ? .bold : .medium).monospacedDigit())
                                            .foregroundStyle(
                                                isForbidden
                                                    ? t.secondaryInk.opacity(0.35)
                                                    : (isFuture ? t.secondaryInk.opacity(0.72) : t.primaryInk)
                                            )
                                    }
                                }

                                Circle()
                                    .fill(isSunnah ? t.softGold : Color.clear)
                                    .frame(width: 4.5, height: 4.5)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                        .disabled(isForbidden || isFuture)
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            // Upcoming Sunnah Fasts Schedule
            if !upcoming.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(
                        L.m(
                            lang,
                            en: "Upcoming Sunnah Fasts",
                            id: "Jadwal Sunnah Terdekat",
                            nl: "Aankomende Sunnah-dagen",
                            fr: "Prochains jeûnes Sunnah",
                            de: "Kommende Sunnah-Tage",
                            zh: "近期圣行斋",
                            ja: "今後のスンナ断食日"
                        )
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)
                    .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        ForEach(Array(upcoming.enumerated()), id: \.element.key) { idx, item in
                            let isExpanded = (previewedUpcomingDateKey == item.key)

                            VStack(spacing: 0) {
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        previewedUpcomingDateKey = isExpanded ? nil : item.key
                                    }
                                } label: {
                                    HStack(spacing: 11) {
                                        VStack(spacing: 1) {
                                            Text(item.monthAbbrev.uppercased())
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(t.softGold)
                                            Text("\(item.dayNumber)")
                                                .font(.system(size: 14.5, weight: .bold).monospacedDigit())
                                                .foregroundStyle(t.primaryInk)
                                        }
                                        .frame(width: 40, height: 40)
                                        .background(t.softGold.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.reason)
                                                .font(.system(size: 13.5, weight: .semibold))
                                                .foregroundStyle(t.primaryInk)
                                                .lineLimit(1)
                                            Text("\(item.weekdayLabel) · \(store.hijriDateString(date: item.date))")
                                                .font(.system(size: 11.5).monospacedDigit())
                                                .foregroundStyle(t.secondaryInk)
                                                .lineLimit(1)
                                        }

                                        Spacer(minLength: 6)

                                        Text(item.relativeLabel)
                                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(item.daysAway == 1 ? t.accent : t.secondaryInk)
                                            .padding(.horizontal, 8.5)
                                            .frame(height: 23)
                                            .background(
                                                item.daysAway == 1 ? t.accent.opacity(0.12) : t.insetSurface,
                                                in: Capsule()
                                            )

                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(t.secondaryInk.opacity(0.65))
                                            .rotationEffect(.degrees(isExpanded ? 180 : 0))
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 11.5)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if isExpanded {
                                    let targetNoon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: item.date) ?? item.date
                                    let daySnap = QuranPrayerCalculator.snapshot(
                                        now: targetNoon,
                                        presetID: store.prayerCityPresetID,
                                        deviceTimeZone: currentTimeZone
                                    )

                                    HStack(spacing: 0) {
                                        upcomingTimePill(
                                            label: L.m(lang, en: "Imsak", id: "Imsak", nl: "Imsak", fr: "Imsak", de: "Imsak", zh: "封斋前", ja: "イムサーク"),
                                            time: daySnap.formattedTime(daySnap.imsakTime),
                                            accent: false,
                                            tokens: t
                                        )
                                        upcomingTimePill(
                                            label: PrayerKind.fajr.title(for: lang),
                                            time: daySnap.formattedTime(daySnap.fajrTime),
                                            accent: false,
                                            tokens: t
                                        )
                                        upcomingTimePill(
                                            label: L.m(lang, en: "Iftar", id: "Buka", nl: "Iftar", fr: "Iftar", de: "Iftar", zh: "开斋", ja: "イフタール"),
                                            time: daySnap.formattedTime(daySnap.maghribTime),
                                            accent: true,
                                            tokens: t
                                        )
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.bottom, 12)
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                                }
                            }

                            if idx < upcoming.count - 1 {
                                Divider().overlay(t.hairline).padding(.horizontal, 14)
                            }
                        }
                    }
                    .quranEditorialSurface(cornerRadius: 18)
                }
            }
        }
    }

    private func qadhaTrackerSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let target = store.qadhaTargetDays
        let done = min(max(0, store.qadhaCompletedDays), max(target, store.qadhaCompletedDays))
        let remaining = max(0, target - done)
        let frac = target > 0 ? min(1.0, Double(done) / Double(target)) : 0.0
        let loggedHistory = recentLoggedFastDates(limit: 12)
        let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text(
                            L.m(
                                lang,
                                en: "Qadha Tracker",
                                id: "Tracker Qadha Puasa",
                                nl: "Qadha-tracker",
                                fr: "Suivi Qadha",
                                de: "Qadha-Tracker",
                                zh: "补斋进度",
                                ja: "カダー管理"
                            )
                        )
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(t.primaryInk)

                        Text(
                            target == 0
                                ? L.m(
                                    lang,
                                    en: "Missed Ramadan fasts",
                                    id: "Hutang puasa Ramadhan",
                                    nl: "Gemiste Ramadan-dagen",
                                    fr: "Jours de Ramadan manqués",
                                    de: "Nachzuholende Ramadan-Tage",
                                    zh: "斋月补斋天数",
                                    ja: "ラマダン未完了日"
                                )
                                : (remaining == 0
                                    ? L.m(
                                        lang,
                                        en: "Alhamdulillah, all Qadha fasts completed!",
                                        id: "Alhamdulillah, seluruh qadha telah lunas!",
                                        nl: "Alhamdulillah, alle Qadha-dagen voltooid!",
                                        fr: "Alhamdulillah, tous les Qadha sont complétés !",
                                        de: "Alhamdulillah, alle Qadha-Tage abgeschlossen!",
                                        zh: "感赞真主，全部补斋已完成！",
                                        ja: "アルハムドゥリッラー、すべてのカダーが完了しました！"
                                    )
                                    : L.m(
                                        lang,
                                        en: "\(remaining) days left to complete",
                                        id: "Sisa \(remaining) hari lagi menuju lunas",
                                        nl: "Nog \(remaining) dagen te gaan",
                                        fr: "Encore \(remaining) jours à accomplir",
                                        de: "Noch \(remaining) Tage offen",
                                        zh: "还剩 \(remaining) 天完成",
                                        ja: "完了まであと\(remaining)日"
                                    ))
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(remaining == 0 && target > 0 ? emerald : t.secondaryInk)
                    }

                    Spacer(minLength: 8)

                    if target > 0 {
                        Text("\(done)/\(target)")
                            .font(.system(size: 20, weight: .bold).monospacedDigit())
                            .foregroundStyle(remaining == 0 ? emerald : t.accent)
                            .contentTransition(.numericText())
                    }
                }

                if target == 0 {
                    // Clean 1-Tap Quick Target Presets (Zero Clutter!)
                    HStack(spacing: 7) {
                        ForEach([1, 3, 5, 7, 10], id: \.self) { preset in
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.qadhaTargetDays = preset
                                    store.qadhaCompletedDays = 0
                                }
                            } label: {
                                Text("+\(preset)")
                                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.primaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 36)
                                    .background(t.insetSurface, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(
                                    remaining == 0
                                        ? LinearGradient(colors: [emerald, emerald], startPoint: .leading, endPoint: .trailing)
                                        : LinearGradient(colors: [t.accent, t.softGold], startPoint: .leading, endPoint: .trailing)
                                )
                                .frame(width: max(done > 0 ? 8 : 0, geo.size.width * frac))
                                .animation(QuranLiquidSpring.morph, value: frac)
                        }
                    }
                    .frame(height: 6)

                    // Primary Interactive 1-Tap Completion Action + Undo (No competing dual steppers!)
                    HStack(spacing: 8) {
                        if done > 0 {
                            Button {
                                QuranHaptics.light()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.qadhaCompletedDays = max(0, store.qadhaCompletedDays - 1)
                                }
                            } label: {
                                Image(systemName: "arrow.uturn.backward")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                    .frame(width: 40, height: 40)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Undo")
                        }

                        if remaining > 0 {
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.qadhaCompletedDays = min(store.qadhaTargetDays, store.qadhaCompletedDays + 1)
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text(
                                        L.m(
                                            lang,
                                            en: "Complete +1 Qadha Day",
                                            id: "Selesai +1 Hari Qadha",
                                            nl: "+1 Qadha-dag voltooid",
                                            fr: "Valider +1 jour Qadha",
                                            de: "+1 Qadha-Tag erledigt",
                                            zh: "完成 +1 天补斋",
                                            ja: "カダー +1日完了"
                                        )
                                    )
                                    .font(.system(size: 13.5, weight: .semibold))
                                }
                                .foregroundStyle(t.primaryButtonLabel)
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .background(t.accent, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        } else {
                            Button {
                                QuranHaptics.light()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.qadhaTargetDays = 0
                                    store.qadhaCompletedDays = 0
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "sparkles")
                                        .font(.system(size: 13, weight: .semibold))
                                    Text(
                                        L.m(
                                            lang,
                                            en: "Clear Completed Target",
                                            id: "Reset Target Lunas",
                                            nl: "Voltooid doel wissen",
                                            fr: "Réinitialiser l'objectif",
                                            de: "Erledigtes Ziel zurücksetzen",
                                            zh: "重置已完成目标",
                                            ja: "完了した目標をリセット"
                                        )
                                    )
                                    .font(.system(size: 13, weight: .semibold))
                                }
                                .foregroundStyle(emerald)
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .background(emerald.opacity(0.14), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Divider().overlay(t.hairline)

                    liquidCounterRow(
                        title: L.m(
                            lang,
                            en: "Target Days",
                            id: "Target Hari Qadha",
                            nl: "Doeldagen",
                            fr: "Objectif de jours",
                            de: "Zieltage",
                            zh: "补斋目标天数",
                            ja: "目標日数"
                        ),
                        value: store.qadhaTargetDays,
                        tokens: t,
                        onDec: {
                            guard store.qadhaTargetDays > 0 else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.qadhaTargetDays -= 1
                                if store.qadhaCompletedDays > store.qadhaTargetDays {
                                    store.qadhaCompletedDays = store.qadhaTargetDays
                                }
                            }
                        },
                        onInc: {
                            guard store.qadhaTargetDays < 60 else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.qadhaTargetDays += 1
                            }
                        }
                    )
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            if !loggedHistory.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(
                            L.m(
                                lang,
                                en: "Logged Fasting History",
                                id: "Riwayat Hari Puasa",
                                nl: "Gelogde vastenhistorie",
                                fr: "Historique des jeûnes",
                                de: "Erfasster Fastenverlauf",
                                zh: "斋戒历史记录",
                                ja: "断食の記録履歴"
                            )
                        )
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                        Spacer()

                        Text(
                            L.m(
                                lang,
                                en: "\(store.fastedDateKeys.count) days",
                                id: "\(store.fastedDateKeys.count) hari",
                                nl: "\(store.fastedDateKeys.count) dagen",
                                fr: "\(store.fastedDateKeys.count) jours",
                                de: "\(store.fastedDateKeys.count) Tage",
                                zh: "\(store.fastedDateKeys.count) 天",
                                ja: "\(store.fastedDateKeys.count)日"
                            )
                        )
                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                    }
                    .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        ForEach(Array(loggedHistory.enumerated()), id: \.element.key) { idx, entry in
                            HStack(spacing: 10) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(t.accent)

                                VStack(alignment: .leading, spacing: 1.5) {
                                    Text(entry.gregorianText)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)
                                    Text(entry.hijriText)
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(t.secondaryInk)
                                }

                                Spacer()

                                Button {
                                    QuranHaptics.light()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleFastLogged(for: entry.date)
                                    }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(t.secondaryInk)
                                        .frame(width: 28, height: 28)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 15)
                            .padding(.vertical, 11)

                            if idx < loggedHistory.count - 1 {
                                Divider().overlay(t.hairline).padding(.horizontal, 15)
                            }
                        }
                    }
                    .quranEditorialSurface(cornerRadius: 18)
                }
            }
        }
    }

    private func ramadanThirtyDayGrid(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 7), count: 6)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(
                    L.m(
                        lang,
                        en: "Fasted (\(store.ramadanFastedDays.count)/30)",
                        id: "Puasa (\(store.ramadanFastedDays.count)/30)",
                        nl: "Gevast (\(store.ramadanFastedDays.count)/30)",
                        fr: "Jeûné (\(store.ramadanFastedDays.count)/30)",
                        de: "Gefastet (\(store.ramadanFastedDays.count)/30)",
                        zh: "已斋戒 (\(store.ramadanFastedDays.count)/30)",
                        ja: "断食 (\(store.ramadanFastedDays.count)/30)"
                    )
                )
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Spacer()
                HStack(spacing: 5) {
                    Circle()
                        .fill(t.softGold)
                        .frame(width: 5, height: 5)
                    Text(
                        L.m(
                            lang,
                            en: "Tarawih (\(store.ramadanTarawihDays.count))",
                            id: "Tarawih (\(store.ramadanTarawihDays.count))",
                            nl: "Tarawih (\(store.ramadanTarawihDays.count))",
                            fr: "Tarawih (\(store.ramadanTarawihDays.count))",
                            de: "Tarawih (\(store.ramadanTarawihDays.count))",
                            zh: "泰拉威 (\(store.ramadanTarawihDays.count))",
                            ja: "タラーウィーフ (\(store.ramadanTarawihDays.count))"
                        )
                    )
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
                }
            }

            LazyVGrid(columns: cols, spacing: 7) {
                ForEach(1...30, id: \.self) { day in
                    let fasted = store.ramadanFastedDays.contains(day)
                    let tarawih = store.ramadanTarawihDays.contains(day)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            if fasted { store.ramadanFastedDays.remove(day) } else { store.ramadanFastedDays.insert(day) }
                        }
                    } label: {
                        ZStack(alignment: .bottom) {
                            Text("\(day)")
                                .font(.system(size: 13, weight: fasted ? .bold : .medium).monospacedDigit())
                                .foregroundStyle(fasted ? t.primaryButtonLabel : t.primaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(fasted ? t.accent : t.insetSurface, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                            if tarawih {
                                Circle()
                                    .fill(fasted ? t.primaryButtonLabel : t.softGold)
                                    .frame(width: 4.5, height: 4.5)
                                    .padding(.bottom, 4)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .contextMenu {
                        Button {
                            if fasted { store.ramadanFastedDays.remove(day) } else { store.ramadanFastedDays.insert(day) }
                        } label: {
                            Label(
                                L.m(lang, en: "Fasted", id: "Puasa", nl: "Gevast", fr: "Jeûné", de: "Gefastet", zh: "已斋戒", ja: "断食済み"),
                                systemImage: "checkmark.circle"
                            )
                        }
                        Button {
                            if tarawih { store.ramadanTarawihDays.remove(day) } else { store.ramadanTarawihDays.insert(day) }
                        } label: {
                            Label(
                                L.m(lang, en: "Tarawih", id: "Tarawih", nl: "Tarawih", fr: "Tarawih", de: "Tarawih", zh: "泰拉威", ja: "タラーウィーフ"),
                                systemImage: "moon.stars"
                            )
                        }
                    }
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)
    }

    private func ramadanJuzGrid(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 7), count: 6)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(
                    L.m(
                        lang,
                        en: "Completed \(store.ramadanCompletedJuz.count) / 30 Juz",
                        id: "Selesai \(store.ramadanCompletedJuz.count) / 30 Juz",
                        nl: "Voltooid \(store.ramadanCompletedJuz.count) / 30 Juz",
                        fr: "Complété \(store.ramadanCompletedJuz.count) / 30 Juz",
                        de: "Abgeschlossen \(store.ramadanCompletedJuz.count) / 30 Juz",
                        zh: "已完成 \(store.ramadanCompletedJuz.count) / 30 卷",
                        ja: "完了 \(store.ramadanCompletedJuz.count) / 30 ジュズ"
                    )
                )
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Spacer()
            }

            LazyVGrid(columns: cols, spacing: 7) {
                ForEach(1...30, id: \.self) { juz in
                    let done = store.ramadanCompletedJuz.contains(juz)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            if done { store.ramadanCompletedJuz.remove(juz) } else { store.ramadanCompletedJuz.insert(juz) }
                        }
                    } label: {
                        Text("\(juz)")
                            .font(.system(size: 13, weight: done ? .bold : .medium).monospacedDigit())
                            .foregroundStyle(done ? t.primaryButtonLabel : t.primaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(done ? t.accent : t.insetSurface, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .contextMenu {
                        Button {
                            if let info = repository.juzSummaries.first(where: { $0.juz == juz }) {
                                store.openSurah(info.startSurahNumber, ayah: info.startAyahNumber, page: info.startPage)
                            }
                        } label: {
                            Label(
                                L.m(lang, en: "Open Juz \(juz)", id: "Buka Juz \(juz)", nl: "Open Juz \(juz)", fr: "Ouvrir Juz \(juz)", de: "Juz \(juz) öffnen", zh: "打开第 \(juz) 卷", ja: "ジュズ \(juz) を開く"),
                                systemImage: "book"
                            )
                        }
                        Button {
                            if done { store.ramadanCompletedJuz.remove(juz) } else { store.ramadanCompletedJuz.insert(juz) }
                        } label: {
                            Label(
                                done
                                    ? L.m(lang, en: "Unread", id: "Belum", nl: "Ongelezen", fr: "Non lu", de: "Ungelesen", zh: "未读", ja: "未読")
                                    : L.m(lang, en: "Completed", id: "Selesai", nl: "Voltooid", fr: "Complété", de: "Abgeschlossen", zh: "已完成", ja: "完了"),
                                systemImage: "checkmark"
                            )
                        }
                    }
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)
    }

    private struct InteractiveFastingDuaEntry: Identifiable {
        let id: String
        let title: String
        let arabic: String
        let transliteration: String
        let translation: String
        let source: String
    }

    private func fastingDuaEntries(inRamadan: Bool, lang: AppLanguage) -> [InteractiveFastingDuaEntry] {
        var list: [InteractiveFastingDuaEntry] = [
            InteractiveFastingDuaEntry(
                id: "fasting-iftar",
                title: L.m(
                    lang,
                    en: "Upon Breaking the Fast (Iftar)",
                    id: "Doa Berbuka Puasa",
                    nl: "Bij het verbreken van het vasten (Iftar)",
                    fr: "À la rupture du jeûne (Iftar)",
                    de: "Beim Fastenbrechen (Iftar)",
                    zh: "开斋祈祷词（Iftar）",
                    ja: "断食明け（イフタール）の祈り"
                ),
                arabic: "ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ",
                transliteration: "Dzahabaẓ-ẓama’u wabtallatil-‘urūqu wa tsabatal-ajru in syā’allāh.",
                translation: L.m(
                    lang,
                    en: "The thirst has gone, the veins are moistened, and the reward is confirmed, if Allah wills.",
                    id: "Telah hilang rasa haus, telah basah urat-urat, dan telah tetap pahala, insya Allah.",
                    nl: "De dorst is verdwenen, de aderen zijn bevochtigd en de beloning is vastgesteld, als Allah het wil.",
                    fr: "La soif s’est dissipée, les veines se sont humidifiées et la récompense est confirmée, si Allah le veut.",
                    de: "Der Durst ist vergangen, die Adern sind befeuchtet und der Lohn steht fest, so Allah will.",
                    zh: "干渴已消，脉络已润，回赐已定——托靠真主。",
                    ja: "渇きは去り、血管は潤い、報奨は確定した、イン・シャー・アッラー。"
                ),
                source: L.m(
                    lang,
                    en: "Sunan Abi Dawud no. 2357 (Hasan)",
                    id: "HR. Abu Dawud no. 2357 (Hasan)",
                    nl: "Sunan Abi Dawud nr. 2357 (Hasan)",
                    fr: "Sounan Abi Daoud n° 2357 (Hasan)",
                    de: "Sunan Abi Dawud Nr. 2357 (Hasan)",
                    zh: "艾卜·达吾德圣训集 第 2357 则",
                    ja: "スナン・アビー・ダーウード 第2357番"
                )
            ),
            InteractiveFastingDuaEntry(
                id: "fasting-host-iftar",
                title: L.m(
                    lang,
                    en: "Du'a for One Who Serves You Iftar",
                    id: "Doa untuk Orang yang Memberi Buka Puasa",
                    nl: "Du'a voor degene die Iftar aanbiedt",
                    fr: "Invocation pour celui qui offre l'Iftar",
                    de: "Bittgebet für den Gastgeber beim Iftar",
                    zh: "为款待开斋者的祈祷词",
                    ja: "イフタールを振る舞ってくれた人への祈り"
                ),
                arabic: "أَفْطَرَ عِنْدَكُمُ الصَّائِمُونَ، وَأَكَلَ طَعَامَكُمُ الْأَبْرَارُ، وَصَلَّتْ عَلَيْكُمُ الْمَلَائِكَةُ",
                transliteration: "Afṭara ‘indakumuṣ-ṣā’imūn, wa akala ṭa‘āmakumul-abrār, wa ṣallat ‘alaikumul-malā’ikah.",
                translation: L.m(
                    lang,
                    en: "May the fasting ones break their fast with you, may the righteous eat your food, and may the angels pray for blessings upon you.",
                    id: "Semoga orang-orang yang berpuasa berbuka di tempatmu, orang-orang saleh memakan hidanganmu, dan para malaikat mendoakan rahmat atasmu.",
                    nl: "Mogen de vastenden hun vasten bij jullie verbreken, mogen de oprechten jullie voedsel eten en mogen de engelen voor jullie bidden.",
                    fr: "Que les jeûneurs rompent leur jeûne chez vous, que les pieux mangent votre nourriture et que les anges prient pour vous.",
                    de: "Mögen die Fastenden bei euch ihr Fasten brechen, die Rechtschaffenen eure Speise essen und die Engel für euch beten.",
                    zh: "愿斋戒者在你们这里开斋，愿善人享用你们的食物，愿众天使为你们祈福。",
                    ja: "断食する人々があなたのもとで断食を解き、敬虔な人々があなたの食事をいただき、天使たちがあなたに祝福を祈りますように。"
                ),
                source: L.m(
                    lang,
                    en: "Sunan Abi Dawud no. 3854 (Sahih)",
                    id: "HR. Abu Dawud no. 3854 (Shahih)",
                    nl: "Sunan Abi Dawud nr. 3854 (Sahih)",
                    fr: "Sounan Abi Daoud n° 3854 (Sahih)",
                    de: "Sunan Abi Dawud Nr. 3854 (Sahih)",
                    zh: "艾卜·达吾德圣训集 第 3854 则",
                    ja: "スナン・アビー・ダーウード 第3854番"
                )
            )
        ]

        if inRamadan {
            list.append(
                InteractiveFastingDuaEntry(
                    id: "ramadan-qadr",
                    title: L.m(
                        lang,
                        en: "Du'a for Laylatul Qadr",
                        id: "Doa Malam Lailatul Qadar",
                        nl: "Du'a voor Laylatul Qadr",
                        fr: "Invocation de la Nuit du Destin",
                        de: "Bittgebet für Laylatul Qadr",
                        zh: "盖德尔夜祈祷词",
                        ja: "ライラトル・カドルの祈り"
                    ),
                    arabic: "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي",
                    transliteration: "Allāhumma innaka ‘afuwwun tuḥibbul-‘afwa fa‘fu ‘annī.",
                    translation: L.m(
                        lang,
                        en: "O Allah, indeed You are Pardoning and love pardon, so pardon me.",
                        id: "Ya Allah, sesungguhnya Engkau Maha Pemaaf dan menyukai pemaafan, maka maafkanlah aku.",
                        nl: "O Allah, voorwaar, U bent Vergevingsgezind en U houdt van vergeving, vergeef mij daarom.",
                        fr: "Ô Allah, Tu es certes Pardonneur et Tu aimes le pardon, alors pardonne-moi.",
                        de: "O Allah, Du bist wahrlich Allverzeihend und liebst die Verzeihung, so verzeihe mir.",
                        zh: "主啊，你确是至宥的主，你喜爱宽宥，求你宽宥我吧。",
                        ja: "アッラーよ、まことにあなたは寛容なる御方であり、赦すことを愛されます。どうか私をお赦しください。"
                    ),
                    source: L.m(
                        lang,
                        en: "Jami' At-Tirmidhi no. 3513 (Sahih)",
                        id: "HR. Tirmidzi no. 3513 (Shahih)",
                        nl: "Jami' At-Tirmidhi nr. 3513 (Sahih)",
                        fr: "Jami' At-Tirmidhi n° 3513 (Sahih)",
                        de: "Dschami' At-Tirmidhi Nr. 3513 (Sahih)",
                        zh: "提尔密济圣训集 第 3513 则",
                        ja: "ジャーミウ・アッ＝ティルミズィー 第3513番"
                    )
                )
            )
        }
        return list
    }

    private func ramadanDuasSection(tokens t: QuranThemeTokens, inRamadan: Bool, lang: AppLanguage) -> some View {
        let items = fastingDuaEntries(inRamadan: inRamadan, lang: lang)
        let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(
                    L.m(
                        lang,
                        en: "Authentic Sunnah Du'as",
                        id: "Doa Sunnah Shahih",
                        nl: "Authentieke Sunnah Du'a's",
                        fr: "Invocations Sunnah authentiques",
                        de: "Authentische Sunnah-Bittgebete",
                        zh: "圣训斋戒祈祷词",
                        ja: "真正なスンナの祈り"
                    )
                )
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(t.secondaryInk)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        showDuaTransliteration.toggle()
                    }
                } label: {
                    HStack(spacing: 4.5) {
                        Image(systemName: showDuaTransliteration ? "textformat.abc" : "textformat")
                            .font(.system(size: 11, weight: .semibold))
                        Text(L.m(lang, en: "Latin", id: "Latin", nl: "Latijn", fr: "Phonétique", de: "Latein", zh: "音译", ja: "読み"))
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                    .foregroundStyle(showDuaTransliteration ? t.accent : t.secondaryInk)
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .background(showDuaTransliteration ? t.accent.opacity(0.12) : t.insetSurface, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            ForEach(items) { item in
                let isCopied = (copiedDuaID == item.id)

                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(item.title)
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)

                        Spacer(minLength: 4)

                        Button {
                            QuranHaptics.light()
                            UIPasteboard.general.string = "\(item.title)\n\(item.arabic)\n\(item.transliteration)\n\(item.translation)\n(\(item.source))"
                            withAnimation(QuranLiquidSpring.morph) {
                                copiedDuaID = item.id
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                                if copiedDuaID == item.id {
                                    withAnimation(QuranLiquidSpring.morph) {
                                        copiedDuaID = nil
                                    }
                                }
                            }
                        } label: {
                            Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(isCopied ? emerald : t.secondaryInk)
                                .frame(width: 29, height: 29)
                                .background(isCopied ? emerald.opacity(0.14) : t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Copy")
                    }

                    QuranArabicText(
                        text: item.arabic,
                        font: store.arabicFontChoice.swiftUIFont(size: max(24, store.arabicFontSize - 3)),
                        color: t.primaryInk,
                        lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 10)
                    )
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(15)
                    .frame(maxWidth: .infinity)
                    .background(t.insetSurface.opacity(0.55), in: RoundedRectangle(cornerRadius: 15, style: .continuous))

                    if showDuaTransliteration {
                        Text(item.transliteration)
                            .font(.system(size: 12.8, weight: .medium))
                            .italic()
                            .foregroundStyle(t.accent.opacity(0.92))
                            .lineSpacing(2.6)
                            .fixedSize(horizontal: false, vertical: true)
                            .transition(.opacity)
                    }

                    Text(item.translation)
                        .font(.system(size: 13.5))
                        .foregroundStyle(t.secondaryInk)
                        .lineSpacing(3.6)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(item.source)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.75))
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 20)
            }
        }
    }

    // MARK: - Helpers & Header

    private func upcomingTimePill(label: String, time: String, accent: Bool, tokens t: QuranThemeTokens) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(t.secondaryInk)
            Text(time)
                .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                .foregroundStyle(accent ? t.accent : t.primaryInk)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(accent ? t.accent.opacity(0.10) : t.insetSurface.opacity(0.8), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .padding(.horizontal, 3)
    }

    private func fastingStatTile(
        value: String,
        label: String,
        tint: Color,
        showChevron: Bool = false,
        tokens t: QuranThemeTokens
    ) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 19, weight: .bold).monospacedDigit())
                .foregroundStyle(tint)
                .contentTransition(.numericText())
            HStack(spacing: 2.5) {
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
                if showChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(t.secondaryInk.opacity(0.55))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .quranEditorialSurface(cornerRadius: 16)
    }

    private func fastingTimeColumn(label: String, time: String, highlight: Bool, tokens t: QuranThemeTokens) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
            Text(time)
                .font(.system(size: 17, weight: .semibold).monospacedDigit())
                .foregroundStyle(highlight ? t.accent : t.primaryInk)
        }
        .frame(maxWidth: .infinity)
    }

    private func liquidCounterRow(
        title: String,
        value: Int,
        tokens t: QuranThemeTokens,
        onDec: @escaping () -> Void,
        onInc: @escaping () -> Void
    ) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(t.primaryInk)
            Spacer()
            HStack(spacing: 8) {
                Button(action: onDec) {
                    Image(systemName: "minus")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 34, height: 34)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)

                Text("\(value)")
                    .font(.system(size: 15, weight: .bold).monospacedDigit())
                    .foregroundStyle(t.accent)
                    .frame(minWidth: 30)
                    .contentTransition(.numericText())

                Button(action: onInc) {
                    Image(systemName: "plus")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 34, height: 34)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func currentWeekDates(around anchor: Date) -> [Date] {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2
        let startOfAnchor = cal.startOfDay(for: anchor)
        let weekday = cal.component(.weekday, from: startOfAnchor)
        let diffToMon = (weekday + 5) % 7
        let monday = cal.date(byAdding: .day, value: -diffToMon, to: startOfAnchor) ?? startOfAnchor
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: monday) }
    }

    private func shortWeekdaySymbol(for date: Date, lang: AppLanguage) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: lang.localeIdentifier)
        f.dateFormat = "EEEEE"
        return f.string(from: date).uppercased()
    }

    private struct UpcomingSunnahFastItem {
        let key: String
        let date: Date
        let dayNumber: Int
        let monthAbbrev: String
        let weekdayLabel: String
        let reason: String
        let daysAway: Int
        let relativeLabel: String
    }

    private func upcomingSunnahDates(from start: Date, limit: Int) -> [UpcomingSunnahFastItem] {
        let cal = Calendar.current
        let startDay = cal.startOfDay(for: start)
        let lang = store.language
        let weekdayFmt = DateFormatter()
        weekdayFmt.locale = Locale(identifier: lang.localeIdentifier)
        weekdayFmt.dateFormat = "EEEE"
        let monthFmt = DateFormatter()
        monthFmt.locale = Locale(identifier: lang.localeIdentifier)
        monthFmt.dateFormat = "MMM"

        var found: [UpcomingSunnahFastItem] = []
        for offset in 1...30 {
            guard let d = cal.date(byAdding: .day, value: offset, to: startDay) else { continue }
            if let ctx = store.islamicDayContext(for: d), ctx.isSunnahFast && !ctx.isFastingForbidden {
                let rel: String = {
                    if offset == 1 {
                        return L.m(lang, en: "Tomorrow", id: "Besok", nl: "Morgen", fr: "Demain", de: "Morgen", zh: "明天", ja: "明日")
                    }
                    return L.m(lang, en: "In \(offset)d", id: "\(offset) hr lagi", nl: "Over \(offset)d", fr: "Dans \(offset)j", de: "In \(offset)T", zh: "\(offset)天后", ja: "\(offset)日後")
                }()
                found.append(
                    UpcomingSunnahFastItem(
                        key: QuranStore.dateKey(for: d),
                        date: d,
                        dayNumber: cal.component(.day, from: d),
                        monthAbbrev: monthFmt.string(from: d),
                        weekdayLabel: weekdayFmt.string(from: d),
                        reason: ctx.label,
                        daysAway: offset,
                        relativeLabel: rel
                    )
                )
                if found.count >= limit { break }
            }
        }
        return found
    }

    private func recentLoggedFastDates(limit: Int) -> [(key: String, date: Date, gregorianText: String, hijriText: String)] {
        let parser = DateFormatter()
        parser.dateFormat = "yyyy-MM-dd"
        let display = DateFormatter()
        display.locale = Locale(identifier: store.language.localeIdentifier)
        display.dateFormat = "EEEE, d MMM yyyy"

        return store.fastedDateKeys
            .sorted(by: >)
            .prefix(limit)
            .compactMap { key in
                guard let d = parser.date(from: key) else { return nil }
                return (key, d, display.string(from: d), store.hijriDateString(date: d))
            }
    }

    @ViewBuilder
    private func prayerGlassHeaderContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    @ViewBuilder
    private func applyGpsMorphGlass<V: View>(_ view: V, isExpandedPill: Bool) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if isExpandedPill {
                view
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .glassEffectID("prayer-gps-morph", in: headerGpsMorphNS)
            } else {
                view
                    .glassEffect(.regular.interactive(), in: .circle)
                    .glassEffectID("prayer-gps-morph", in: headerGpsMorphNS)
            }
        } else {
            if isExpandedPill {
                view.quranGlassCapsule(interactive: true)
            } else {
                view.quranGlassOrb(interactive: true)
            }
        }
        #else
        if isExpandedPill {
            view.quranGlassCapsule(interactive: true)
        } else {
            view.quranGlassOrb(interactive: true)
        }
        #endif
    }

    private func triggerGpsMorphNotification(_ message: String) {
        gpsMorphDismissTask?.cancel()
        withAnimation(QuranLiquidSpring.islandMorph) {
            gpsMorphMessage = message
        }
        gpsMorphDismissTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_400_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(QuranLiquidSpring.islandMorph) {
                gpsMorphMessage = nil
            }
        }
    }

    private func topHeaderBar(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let titleText: String = (activeSection == .fasting)
            ? L.fastingPageTitle(lang)
            : L.prayerTimesTitle(lang)
        let isGpsBannerActive = (gpsMorphMessage != nil)

        return prayerGlassHeaderContainer {
            HStack(spacing: 8) {
                QuranHeaderOrb(glyph: .backArrow, size: 40, iconSize: 15, accessibilityTitle: L.back(lang)) {
                    QuranHaptics.light()
                    dismiss()
                }

                if !isGpsBannerActive {
                    Text(titleText)
                        .id("prayer-header-title-\(activeSection.rawValue)")
                        .font(.system(size: 15.5, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.86, anchor: .leading)),
                                removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.82, anchor: .leading))
                            )
                        )
                        .animation(QuranLiquidSpring.islandMorph, value: activeSection)
                }

                Spacer(minLength: 4)

                // Single Continuous Stretching Liquid Glass Capsule (40×40 GPS Orb <-> GPS Notification Pillbar!)
                Button {
                    if isGpsBannerActive {
                        QuranHaptics.light()
                        gpsMorphDismissTask?.cancel()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            gpsMorphMessage = nil
                        }
                    } else {
                        QuranHaptics.selection()
                        qiblaService.requestGPSForPrayerTimes { city in
                            store.prayerCityPresetID = PrayerCityPreset.gpsID
                            QuranHaptics.success()
                            triggerGpsMorphNotification(
                                L.m(
                                    lang,
                                    en: "Location set to \(city)",
                                    id: "Lokasi: \(city)",
                                    nl: "Locatie: \(city)",
                                    fr: "Position : \(city)",
                                    de: "Standort: \(city)",
                                    zh: "位置：\(city)",
                                    ja: "現在地：\(city)"
                                )
                            )
                        }
                    }
                } label: {
                    HStack(spacing: isGpsBannerActive ? 7 : 0) {
                        Group {
                            if qiblaService.isLocatingGPS && !isGpsBannerActive {
                                ProgressView().controlSize(.mini).tint(t.accent)
                            } else {
                                Image(systemName: (isGpsBannerActive || store.prayerCityPresetID == PrayerCityPreset.gpsID) ? "location.fill" : "location")
                                    .font(.system(size: isGpsBannerActive ? 12.8 : 14.5, weight: .semibold))
                                    .foregroundStyle(isGpsBannerActive ? t.accent : t.primaryInk)
                                    .contentTransition(.symbolEffect(.replace))
                            }
                        }

                        if let msg = gpsMorphMessage {
                            Text(msg)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .transition(
                                    .asymmetric(
                                        insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.85, anchor: .trailing)),
                                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.85, anchor: .trailing))
                                    )
                                )
                        }
                    }
                    .padding(.horizontal, isGpsBannerActive ? 14 : 0)
                    .frame(minWidth: 40, minHeight: 40, maxHeight: 40)
                    .clipShape(Capsule(style: .continuous))
                    .contentShape(Capsule(style: .continuous))
                    .quranGlassCapsule(interactive: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("GPS")
            }
        }
        .animation(QuranLiquidSpring.islandMorph, value: isGpsBannerActive)
    }

    private func sunnahTile(title: String, time: String, tokens t: QuranThemeTokens) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
            Text(time)
                .font(.system(size: 15.5, weight: .bold).monospacedDigit())
                .foregroundStyle(t.primaryInk)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .quranEditorialSurface(cornerRadius: 16)
    }

    private func tappableSunnahTile(
        title: String,
        time: String,
        isLogged: Bool,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(isLogged ? t.accent : t.secondaryInk)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Image(systemName: isLogged ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(isLogged ? t.accent : t.strongHairline)
                }
                Text(time)
                    .font(.system(size: 15.5, weight: .bold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .quranEditorialSurface(cornerRadius: 16)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Soft Living Theme- & Light/Dark-Adaptive Interior Backdrop for Next Prayer Hero Card

private struct PrayerHeroAmbientBackdrop: View {
    let prayerKind: PrayerKind
    let isEntered: Bool
    let isDark: Bool
    let tokens: QuranThemeTokens

    @ObservedObject private var chrome = QuranChromeOrchestrator.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var isThermalResting: Bool = false
    @State private var restTask: Task<Void, Never>? = nil

    private func wakeAmbientWindow() {
        restTask?.cancel()
        if isThermalResting {
            isThermalResting = false
        }
        restTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 5_500_000_000)
            guard !Task.isCancelled else { return }
            isThermalResting = true
        }
    }

    private var atmosphericColors: (skyTint: Color, horizonTint: Color, waveTint: Color, orbYFrac: CGFloat, isNight: Bool) {
        if isEntered {
            let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)
            return (
                skyTint: emerald,
                horizonTint: tokens.softGold,
                waveTint: tokens.accent,
                orbYFrac: 0.36,
                isNight: prayerKind == .isha
            )
        }

        switch prayerKind {
        case .fajr:
            return (
                skyTint: isDark ? Color(red: 0.24, green: 0.30, blue: 0.52) : Color(red: 0.78, green: 0.84, blue: 0.95),
                horizonTint: isDark ? Color(red: 0.86, green: 0.62, blue: 0.46) : Color(red: 0.98, green: 0.82, blue: 0.68),
                waveTint: tokens.accent,
                orbYFrac: 0.54,
                isNight: false
            )
        case .sunrise:
            return (
                skyTint: tokens.ambientGlow,
                horizonTint: tokens.softGold,
                waveTint: tokens.accent,
                orbYFrac: 0.46,
                isNight: false
            )
        case .dhuhr:
            return (
                skyTint: tokens.accent,
                horizonTint: tokens.softGold,
                waveTint: tokens.ambientGlow,
                orbYFrac: 0.26,
                isNight: false
            )
        case .asr:
            return (
                skyTint: tokens.softGold,
                horizonTint: isDark ? Color(red: 0.86, green: 0.60, blue: 0.30) : Color(red: 0.97, green: 0.80, blue: 0.50),
                waveTint: tokens.accent,
                orbYFrac: 0.38,
                isNight: false
            )
        case .maghrib:
            return (
                skyTint: isDark ? Color(red: 0.42, green: 0.26, blue: 0.44) : Color(red: 0.93, green: 0.80, blue: 0.82),
                horizonTint: isDark ? Color(red: 0.88, green: 0.52, blue: 0.36) : Color(red: 0.98, green: 0.76, blue: 0.58),
                waveTint: tokens.softGold,
                orbYFrac: 0.56,
                isNight: false
            )
        case .isha:
            return (
                skyTint: isDark ? Color(red: 0.16, green: 0.24, blue: 0.44) : tokens.accent,
                horizonTint: tokens.softGold,
                waveTint: tokens.secondaryGlow,
                orbYFrac: 0.30,
                isNight: true
            )
        }
    }

    var body: some View {
        let isPaused = chrome.isAnyScrollActive
            || chrome.activeDrawerCount > 0
            || scenePhase != .active
            || isThermalResting
        let palette = atmosphericColors

        ZStack {
            TimelineView(.animation(minimumInterval: 1.0 / 15.0, paused: isPaused)) { timeline in
                let phase = timeline.date.timeIntervalSinceReferenceDate

                Canvas { ctx, size in
                    let w = size.width
                    let h = size.height
                    guard w > 16, h > 16 else { return }

                    // 1. Soft Theme- & Mode-Adaptive Atmospheric Base Wash
                    ctx.fill(
                        Path(CGRect(x: 0, y: 0, width: w, height: h)),
                        with: .linearGradient(
                            Gradient(stops: [
                                .init(color: palette.skyTint.opacity(isDark ? 0.24 : 0.17), location: 0.0),
                                .init(color: tokens.ambientGlow.opacity(isDark ? 0.18 : 0.24), location: 0.48),
                                .init(color: palette.horizonTint.opacity(isDark ? 0.22 : 0.20), location: 1.0)
                            ]),
                            startPoint: CGPoint(x: w * 0.15, y: 0),
                            endPoint: CGPoint(x: w * 0.88, y: h)
                        )
                    )

                    // 2. Breathing Celestial Aura & Time-of-Day Sky Element (Sun Aureole or Nocturnal Hilal + Pinpoint Stars)
                    let orbX = w * CGFloat(0.76 + 0.035 * sin(phase * 0.36))
                    let orbY = h * (palette.orbYFrac + CGFloat(0.025 * cos(phase * 0.42)))
                    let breath = CGFloat(1.0 + 0.06 * sin(phase * 0.65))
                    let auraR = max(w, h) * 0.46 * breath

                    ctx.fill(
                        Path(ellipseIn: CGRect(x: orbX - auraR, y: orbY - auraR * 0.78, width: auraR * 2, height: auraR * 1.56)),
                        with: .radialGradient(
                            Gradient(stops: [
                                .init(color: palette.horizonTint.opacity(isDark ? 0.30 : 0.32), location: 0.0),
                                .init(color: tokens.accent.opacity(isDark ? 0.14 : 0.12), location: 0.46),
                                .init(color: .clear, location: 1.0)
                            ]),
                            center: CGPoint(x: orbX, y: orbY),
                            startRadius: 2,
                            endRadius: auraR
                        )
                    )

                    if palette.isNight {
                        QuranHorizonOptics.drawPinpointStars(
                            ctx: &ctx,
                            w: w,
                            h: h,
                            seed: 7.3,
                            color: isDark ? Color.white : tokens.accent,
                            count: 14,
                            maxYFrac: 0.56,
                            baseAlpha: isDark ? 0.58 : 0.28,
                            timePhase: phase * 1.3
                        )
                        QuranHorizonOptics.drawAstronomicalHilal(
                            ctx: &ctx,
                            center: CGPoint(x: orbX, y: orbY),
                            radius: min(w, h) * 0.13,
                            tiltRadians: -0.48,
                            litColor: isDark ? tokens.softGold.opacity(0.62) : tokens.accent.opacity(0.36),
                            earthshineOpacity: isDark ? 0.04 : 0.02,
                            haloOpacity: isDark ? 0.18 : 0.12
                        )
                    } else {
                        if prayerKind == .fajr || prayerKind == .maghrib {
                            QuranHorizonOptics.drawPinpointStars(
                                ctx: &ctx,
                                w: w,
                                h: h,
                                seed: 3.9,
                                color: isDark ? Color.white : tokens.accent,
                                count: 8,
                                maxYFrac: 0.38,
                                baseAlpha: isDark ? 0.34 : 0.14,
                                timePhase: phase * 1.1
                            )
                        }
                        let sunCoreR = min(w, h) * 0.17 * breath
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: orbX - sunCoreR, y: orbY - sunCoreR, width: sunCoreR * 2, height: sunCoreR * 2)),
                            with: .radialGradient(
                                Gradient(colors: [
                                    (isDark ? palette.horizonTint : Color.white).opacity(isDark ? 0.34 : 0.58),
                                    palette.horizonTint.opacity(isDark ? 0.16 : 0.22),
                                    .clear
                                ]),
                                center: CGPoint(x: orbX, y: orbY),
                                startRadius: 0.5,
                                endRadius: sunCoreR
                            )
                        )
                    }

                    // 3. Soft Drifting Air Mist Cloud Veil
                    for idx in 0..<2 {
                        let cw = w * CGFloat(0.54 + Double(idx) * 0.14)
                        let span = Double(w + cw * 1.3)
                        let rawX = fmod(phase * (6.2 + Double(idx) * 3.1) + Double(idx) * (span * 0.5), span)
                        let cx = CGFloat(rawX) - cw * 0.65
                        let cy = h * (0.28 + CGFloat(idx) * 0.20)
                        let ch = h * 0.26
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: cx - cw * 0.5, y: cy - ch * 0.5, width: cw, height: ch)),
                            with: .radialGradient(
                                Gradient(colors: [
                                    (isDark ? tokens.softGold : Color.white).opacity(isDark ? 0.08 : 0.24),
                                    .clear
                                ]),
                                center: CGPoint(x: cx, y: cy),
                                startRadius: 2,
                                endRadius: cw * 0.5
                            )
                        )
                    }

                    // 4. Three Gentle Undulating Silk Horizon Waves (Theme-Tinted & Ultra-Calm)
                    for layerIdx in 0..<3 {
                        let lf = CGFloat(layerIdx)
                        let baseFrac: CGFloat = 0.62 + lf * 0.13
                        let wavePts = QuranHorizonOptics.sampleRidgePoints(
                            w: w,
                            h: h,
                            baseYFrac: baseFrac,
                            amplitudeFrac: 0.045 - lf * 0.008,
                            seed: 4.2 + Double(layerIdx) * 2.7,
                            roughness: 0.26,
                            steps: 48,
                            uScrollOffset: phase * (0.016 + Double(layerIdx) * 0.009),
                            waveRippleAmp: 0.018,
                            wavePhase: phase * (0.78 + Double(layerIdx) * 0.24)
                        )
                        let wavePoly = QuranHorizonOptics.closedTerrainPolygon(from: wavePts, w: w, h: h)
                        let topY = wavePts.map(\.y).min() ?? (h * baseFrac)
                        let layerColor: Color = (layerIdx == 0) ? palette.horizonTint : (layerIdx == 1 ? palette.waveTint : tokens.accent)
                        let fillAlpha: Double = isDark
                            ? (0.11 + Double(layerIdx) * 0.035)
                            : (0.09 + Double(layerIdx) * 0.030)

                        ctx.fill(
                            wavePoly,
                            with: .linearGradient(
                                Gradient(colors: [
                                    layerColor.opacity(fillAlpha),
                                    layerColor.opacity(fillAlpha * 0.25)
                                ]),
                                startPoint: CGPoint(x: w * 0.65, y: topY),
                                endPoint: CGPoint(x: w * 0.5, y: h)
                            )
                        )

                        ctx.stroke(
                            QuranHorizonOptics.smoothOpenContour(from: wavePts),
                            with: .linearGradient(
                                Gradient(stops: [
                                    .init(color: .clear, location: 0.0),
                                    .init(color: (isDark ? palette.horizonTint : Color.white).opacity(isDark ? 0.22 : 0.44), location: 0.72),
                                    .init(color: .clear, location: 1.0)
                                ]),
                                startPoint: CGPoint(x: 0, y: topY),
                                endPoint: CGPoint(x: w, y: topY)
                            ),
                            style: StrokeStyle(lineWidth: 0.75, lineCap: .round)
                        )
                    }
                }
            }

            // Subtle Left-to-Right Readability Cushion so Primary & Countdown Inks Stay Razor-Crisp
            LinearGradient(
                stops: [
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.30 : 0.36), location: 0.0),
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.14 : 0.18), location: 0.55),
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.06 : 0.08), location: 1.0)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            wakeAmbientWindow()
        }
        .onChange(of: prayerKind) { _, _ in
            wakeAmbientWindow()
        }
        .onChange(of: isDark) { _, _ in
            wakeAmbientWindow()
        }
        .onDisappear {
            restTask?.cancel()
            restTask = nil
        }
    }
}
