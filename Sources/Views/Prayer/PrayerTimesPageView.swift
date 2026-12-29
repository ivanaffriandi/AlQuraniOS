import SwiftUI
import UIKit
import Combine

// MARK: - Dedicated Full-Screen Native Prayer Page & Dedicated Fasting Page (Strictly Separated!)

struct PrayerTimesPageView: View {
    enum DisplayScope: String, Hashable, Sendable {
        case prayerOnly
        case fastingOnly
    }

    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var qiblaService: QuranQiblaService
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
    @State private var selectedFastingDay: Date? = nil
    @State private var prayerWeekOffset: Int = 0
    @State private var selectedPrayerHistoryDay: Date? = nil
    @State private var showExtendedPrayerHistory: Bool = false
    @State private var previewedUpcomingDateKey: String? = nil
    @State private var qadhaPaceMode: Int = 1
    @State private var showQadhaNiatLatin: Bool = true
    @State private var showDuaTransliteration: Bool = true
    @State private var copiedDuaID: String? = nil
    @State private var gpsMorphMessage: String? = nil
    @State private var gpsMorphDismissTask: Task<Void, Never>? = nil
    @State private var currentTimeZone: TimeZone = .current
    @State private var scheduleNow: Date = Date()

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let now = scheduleNow
        let snap = QuranPrayerCalculator.snapshot(
            now: now,
            presetID: store.prayerCityPresetID,
            deviceTimeZone: currentTimeZone
        )
        let entered = snap.activeJustEnteredPrayer
        let worship = store.worshipEntry(for: now)
        let inRamadan = store.isHijriRamadan(date: now)

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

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

            // Floating Top Native iOS 26 / 27 Liquid Glass Header
            topHeaderBar(tokens: t, lang: lang)
                .quranSubpageFloatingHeaderAnchor()
                .quranAdaptiveCanvasColumn()
                .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
        .onReceive(Timer.publish(every: 30.0, on: .main, in: .common).autoconnect()) { tickDate in
            guard scenePhase == .active,
                  !QuranChromeOrchestrator.shared.isUserInteractingWithScrollOrDrawer else { return }
            scheduleNow = tickDate
        }
        .onChange(of: scenePhase) { _, nextPhase in
            if nextPhase == .active {
                scheduleNow = Date()
            }
        }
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
            #if targetEnvironment(simulator)
            if let scene = ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"],
               scene.contains("qadha") {
                activeSection = .fasting
                fastingSubTab = .secondary
            }
            #endif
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
        worship: DailyWorshipEntry,
        inRamadan: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        // 1. Live Solar Countdown Hero Card (Theme-Harmonized Atmosphere & Guaranteed Light/Dark High-Contrast Typography!)
        let activeHeroEntry = entered ?? snap.nextPrayer
        let activeHeroKind = activeHeroEntry.kind
        let heroCornerRadius: CGFloat = 22
        let heroShape = RoundedRectangle(cornerRadius: heroCornerRadius, style: .continuous)
        let isDark = isDarkResolved

        VStack(alignment: .leading, spacing: 16) {
            // Top Minimalist Header + Frosted Live Countdown Capsule (Harmonized SF Pro Typography with Fasting!)
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 6) {
                        if entered != nil {
                            Circle()
                                .fill(t.accent)
                                .frame(width: 6, height: 6)
                        }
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
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                    }

                    Text("\(snap.preset.cityName) · \(store.hijriDateString(date: now))")
                        .font(.system(size: 11.5, weight: .regular).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                // Frosted High-Contrast Countdown Pill (1Hz tick strictly isolated to leaf view!)
                HStack(spacing: 4.5) {
                    PrayerHeroLiveCountdownDigits(
                        targetTime: snap.nextPrayer.time,
                        accent: t.accent,
                        isActive: scenePhase == .active
                    )
                    Text(L.prayerLeft(lang))
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10.5)
                .frame(height: 28)
                .background(
                    t.elevatedSurface.opacity(isDark ? 0.68 : 0.80),
                    in: Capsule(style: .continuous)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(t.hairline.opacity(isDark ? 0.85 : 0.90), lineWidth: 0.7)
                )
            }

            // Calm Minimalist Focal Time & Active Prayer Label (Unified 36pt .light SF Pro Display with Fasting!)
            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Image(systemName: activeHeroKind.systemIcon)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.accent)
                        Text(activeHeroKind.title(for: lang))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                    }

                    Text(snap.formattedTime(activeHeroEntry.time))
                        .font(.system(size: 36, weight: .light).monospacedDigit())
                        .tracking(-1.2)
                        .foregroundStyle(t.primaryInk)
                }

                Spacer(minLength: 10)

                HStack(spacing: 4.5) {
                    Image(systemName: "location.fill")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(t.accent.opacity(0.88))
                    Text(snap.timeZoneBadge)
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                }
            }
        }
        .padding(18)
        .background {
            ZStack {
                heroShape
                    .fill(t.elevatedSurface)

                PrayerHeroAmbientBackdrop(
                    prayerKind: activeHeroKind,
                    isEntered: entered != nil,
                    isDark: isDark,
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
                            .init(color: isDark ? Color.white.opacity(0.18) : Color.white.opacity(0.82), location: 0.0),
                            .init(color: t.hairline, location: 0.55),
                            .init(color: t.accent.opacity(isDark ? 0.22 : 0.15), location: 1.0)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        )
        .shadow(
            color: Color.black.opacity(isDark ? 0.22 : 0.045),
            radius: isDark ? 12 : 9,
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
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text("\(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)")
                            .font(.system(size: 11.5, weight: .regular).monospacedDigit())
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
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                        Text(recommendedAdhkar.title(for: lang))
                            .font(.system(size: 11.5, weight: .regular))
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
                            .font(.system(size: 14.5, weight: isNext ? .semibold : .regular))
                            .foregroundStyle(hasPassed && !isNext && !isLogged ? t.secondaryInk : t.primaryInk)

                        Spacer()

                        if isNext {
                            Text(L.prayerUpNext(lang))
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 8.5)
                                .padding(.vertical, 3)
                                .background(t.accent.opacity(0.12), in: Capsule())
                        }

                        Text(snap.formattedTime(entry.time))
                            .font(.system(size: 14.5, weight: isNext ? .semibold : .medium).monospacedDigit())
                            .foregroundStyle(isNext ? t.accent : (hasPassed ? t.secondaryInk.opacity(0.75) : t.primaryInk))

                        if entry.kind.isObligatory {
                            let canLogPrayerNow = hasPassed || isLogged
                            Button {
                                guard canLogPrayerNow else { return }
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.toggleWorshipPrayer(entry.kind.rawValue, for: now)
                                }
                            } label: {
                                Image(systemName: isLogged ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20, weight: .medium))
                                    .foregroundStyle(
                                        isLogged
                                            ? t.accent
                                            : (canLogPrayerNow ? t.strongHairline : t.strongHairline.opacity(0.34))
                                    )
                                    .contentTransition(.symbolEffect(.replace))
                                    .frame(width: 28, height: 28)
                                    .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(!canLogPrayerNow)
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

            let dhuhaWindowEntered = now >= min(snap.dhuhaTime, snap.sunriseTime.addingTimeInterval(15 * 60))
            let dhuhaLogged = worship.completedPrayers.contains("dhuha")
            let canLogDhuhaNow = dhuhaWindowEntered || dhuhaLogged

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
                    isEnabled: true,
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
                    isLogged: dhuhaLogged,
                    isEnabled: canLogDhuhaNow,
                    tokens: t
                ) {
                    guard canLogDhuhaNow else { return }
                    withAnimation(QuranLiquidSpring.morph) {
                        store.toggleWorshipPrayer("dhuha", for: now)
                    }
                }
            }

            if inRamadan {
                let tarawihDone = worship.completedPrayers.contains("tarawih")
                let ishaStart = snap.todayEntries.first(where: { $0.kind == .isha })?.time ?? snap.maghribTime
                let canLogTarawihNow = (now >= ishaStart) || tarawihDone
                Button {
                    guard canLogTarawihNow else { return }
                    withAnimation(QuranLiquidSpring.morph) {
                        store.toggleWorshipPrayer("tarawih", for: now)
                    }
                } label: {
                    HStack {
                        Image(systemName: tarawihDone ? "checkmark.circle.fill" : "moon.stars")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(tarawihDone ? t.softGold : t.secondaryInk.opacity(canLogTarawihNow ? 1.0 : 0.45))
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
                            .foregroundStyle(canLogTarawihNow ? t.primaryInk : t.secondaryInk)
                        Spacer()
                        Text(
                            tarawihDone
                                ? L.m(lang, en: "Logged", id: "Tercatat", nl: "Gelogd", fr: "Noté", de: "Erfasst", zh: "已记录", ja: "記録済み")
                                : (canLogTarawihNow
                                    ? L.m(lang, en: "Mark Done", id: "Tandai", nl: "Markeer", fr: "Marquer", de: "Markieren", zh: "标记完成", ja: "記録する")
                                    : L.m(lang, en: "After Isha", id: "Setelah Isya", nl: "Na Isha", fr: "Après Isha", de: "Nach Isha", zh: "宵礼后", ja: "イシャー後"))
                        )
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(tarawihDone ? t.softGold : (canLogTarawihNow ? t.accent : t.secondaryInk.opacity(0.55)))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .quranEditorialSurface(cornerRadius: 16)
                }
                .buttonStyle(.plain)
                .disabled(!canLogTarawihNow)
            }

            // 5. Date-Based Prayer Log & History (Matching Fasting's Summary Strip, Interactive Week Calendar & History Log!)
            prayerHistoryAndDateLogSection(now: now, tokens: t, lang: lang)
        }
    }

    // MARK: - Section 1B: Date-Based Prayer History & Interactive Calendar Week Log

    private static let obligatoryPrayerKinds: [PrayerKind] = [.fajr, .dhuhr, .asr, .maghrib, .isha]
    private static let obligatoryPrayerIDSet: Set<String> = Set(obligatoryPrayerKinds.map(\.rawValue))

    private func obligatoryPrayerCount(on dateKey: String) -> Int {
        guard let entry = store.dailyWorshipByDate[dateKey] else { return 0 }
        return entry.completedPrayers.intersection(Self.obligatoryPrayerIDSet).count
    }

    private func recentLoggedPrayerDates(limit: Int) -> [(key: String, date: Date, gregorianText: String, hijriText: String, completed: Set<String>, count: Int)] {
        let parser = QuranCachedDateFormatter.isoDayParser
        let display = QuranCachedDateFormatter.formatter(format: "EEEE, d MMM yyyy", localeID: store.language.localeIdentifier)

        return store.dailyWorshipByDate
            .compactMap { key, entry -> (key: String, date: Date, gregorianText: String, hijriText: String, completed: Set<String>, count: Int)? in
                let obSet = entry.completedPrayers.intersection(Self.obligatoryPrayerIDSet)
                guard !obSet.isEmpty, let d = parser.date(from: key) else { return nil }
                return (key, d, display.string(from: d), store.hijriDateString(date: d), obSet, obSet.count)
            }
            .sorted { $0.key > $1.key }
            .prefix(limit)
            .map { $0 }
    }

    @ViewBuilder
    private func prayerHistoryAndDateLogSection(now: Date, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: now)
        let todayKey = QuranStore.dateKey(for: todayStart)
        let todayDoneCount = obligatoryPrayerCount(on: todayKey)
        let monthPrefix = QuranCachedDateFormatter.isoMonthFormatter.string(from: now)

        let fullDaysThisMonth: Int = store.dailyWorshipByDate.reduce(into: 0) { acc, pair in
            guard pair.key.hasPrefix(monthPrefix) else { return }
            if pair.value.completedPrayers.intersection(Self.obligatoryPrayerIDSet).count == 5 {
                acc += 1
            }
        }
        let totalLoggedPrayers: Int = store.dailyWorshipByDate.reduce(into: 0) { acc, pair in
            acc += pair.value.completedPrayers.intersection(Self.obligatoryPrayerIDSet).count
        }

        let weekAnchor = cal.date(byAdding: .day, value: prayerWeekOffset * 7, to: todayStart) ?? todayStart
        let weekDays = currentWeekDates(around: weekAnchor)
        let weekSpanLabel: String = {
            guard let first = weekDays.first, let last = weekDays.last else { return "" }
            let f = QuranCachedDateFormatter.formatter(format: "d MMM", localeID: lang.localeIdentifier)
            return "\(f.string(from: first)) – \(f.string(from: last))"
        }()
        let activeDayStart = cal.startOfDay(for: selectedPrayerHistoryDay ?? todayStart)
        let historyRows = recentLoggedPrayerDates(limit: showExtendedPrayerHistory ? 30 : 7)

        VStack(alignment: .leading, spacing: 14) {
            Text(
                L.m(
                    lang,
                    en: "Prayer Log & History",
                    id: "Log & Riwayat Sholat",
                    ms: "Log & Sejarah Solat"
                )
            )
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(t.secondaryInk)
            .padding(.leading, 4)
            .padding(.top, 2)

            // 1. Unified Summary Strip (Matches Fasting Summary Strip 100%)
            HStack(spacing: 0) {
                Button {
                    guard prayerWeekOffset != 0 || selectedPrayerHistoryDay != nil else { return }
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        prayerWeekOffset = 0
                        selectedPrayerHistoryDay = nil
                    }
                } label: {
                    VStack(spacing: 3) {
                        Text("\(fullDaysThisMonth)")
                            .font(.system(size: 20, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .contentTransition(.numericText())
                        Text(L.m(lang, en: "5/5 This Month", id: "5/5 Bulan Ini", ms: "5/5 Bulan Ini"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().frame(height: 30).overlay(t.hairline)

                VStack(spacing: 3) {
                    Text("\(totalLoggedPrayers)")
                        .font(.system(size: 20, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                        .contentTransition(.numericText())
                    Text(L.m(lang, en: "Total Logged", id: "Total Tercatat", ms: "Jumlah Direkod"))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)

                Divider().frame(height: 30).overlay(t.hairline)

                VStack(spacing: 3) {
                    Text("\(todayDoneCount)/5")
                        .font(.system(size: 20, weight: .semibold).monospacedDigit())
                        .foregroundStyle(todayDoneCount == 5 ? t.accent : t.softGold)
                        .contentTransition(.numericText())
                    Text(L.today(lang))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
            }
            .quranEditorialSurface(cornerRadius: 18)

            // 2. Native Apple Calendar-Style Interactive Week Strip + Selected Date 5-Prayer Check-In
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(
                            prayerWeekOffset == 0
                                ? L.m(lang, en: "This Week", id: "Minggu Ini", ms: "Minggu Ini")
                                : weekSpanLabel
                        )
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(t.primaryInk)

                        if prayerWeekOffset == 0 {
                            Text(weekSpanLabel)
                                .font(.system(size: 12, weight: .regular).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 12) {
                        if prayerWeekOffset != 0 || selectedPrayerHistoryDay != nil {
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    prayerWeekOffset = 0
                                    selectedPrayerHistoryDay = nil
                                }
                            } label: {
                                Text(L.today(lang))
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(t.accent)
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                prayerWeekOffset -= 1
                            }
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .frame(width: 26, height: 26)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            guard prayerWeekOffset < 0 else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                prayerWeekOffset += 1
                            }
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(prayerWeekOffset < 0 ? t.accent : t.secondaryInk.opacity(0.30))
                                .frame(width: 26, height: 26)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(prayerWeekOffset >= 0)
                    }
                }

                HStack(spacing: 4) {
                    ForEach(weekDays, id: \.self) { day in
                        let dayStart = cal.startOfDay(for: day)
                        let dayKey = QuranStore.dateKey(for: dayStart)
                        let isToday = (dayStart == todayStart)
                        let isFuture = (dayStart > todayStart)
                        let doneCount = isFuture ? 0 : obligatoryPrayerCount(on: dayKey)
                        let isFull = (doneCount == 5)
                        let isSelected = (activeDayStart == dayStart)

                        Button {
                            guard !isFuture else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                selectedPrayerHistoryDay = dayStart
                            }
                        } label: {
                            VStack(spacing: 6) {
                                Text(shortWeekdaySymbol(for: dayStart, lang: lang))
                                    .font(.system(size: 11, weight: isToday ? .semibold : .medium))
                                    .foregroundStyle(isToday ? t.accent : t.secondaryInk)

                                ZStack {
                                    Circle()
                                        .fill(
                                            isFull
                                                ? t.accent
                                                : (isSelected
                                                    ? t.primaryInk.opacity(0.10)
                                                    : (isToday ? t.accent.opacity(0.12) : Color.clear))
                                        )
                                        .frame(width: 35, height: 35)

                                    if doneCount > 0 && !isFull {
                                        Circle()
                                            .trim(from: 0, to: CGFloat(doneCount) / 5.0)
                                            .stroke(t.accent, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                                            .rotationEffect(.degrees(-90))
                                            .frame(width: 35, height: 35)
                                    } else if isSelected && !isFull {
                                        Circle()
                                            .strokeBorder(t.primaryInk.opacity(0.32), lineWidth: 1.1)
                                            .frame(width: 35, height: 35)
                                    }

                                    Text("\(cal.component(.day, from: dayStart))")
                                        .font(.system(size: 14, weight: (isFull || isToday || isSelected) ? .semibold : .regular).monospacedDigit())
                                        .foregroundStyle(
                                            isFull
                                                ? t.primaryButtonLabel
                                                : (isFuture ? t.secondaryInk.opacity(0.34) : (isToday ? t.accent : t.primaryInk))
                                        )
                                }

                                Circle()
                                    .fill(doneCount > 0 ? (isFull ? t.accent : t.softGold) : Color.clear)
                                    .frame(width: 4, height: 4)
                            }
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(isFuture)
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 24)
                        .onEnded { val in
                            guard abs(val.translation.width) > abs(val.translation.height) else { return }
                            if val.translation.width < -28, prayerWeekOffset < 0 {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    prayerWeekOffset += 1
                                }
                            } else if val.translation.width > 28 {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    prayerWeekOffset -= 1
                                }
                            }
                        }
                )

                // Selected Past/Today Date 5-Prayer Check-In Strip
                if activeDayStart <= todayStart {
                    let selEntry = store.worshipEntry(for: activeDayStart)
                    let selDone = selEntry.completedPrayers.intersection(Self.obligatoryPrayerIDSet).count
                    let dayFormatter = QuranCachedDateFormatter.formatter(
                        format: "EEEE, d MMM",
                        localeID: lang.localeIdentifier
                    )

                    Divider().overlay(t.hairline)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(cal.isDateInToday(activeDayStart) ? L.today(lang) : dayFormatter.string(from: activeDayStart))
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)

                            Text("\(selDone)/5")
                                .font(.system(size: 11, weight: .bold).monospacedDigit())
                                .foregroundStyle(selDone == 5 ? t.accent : t.secondaryInk)
                                .padding(.horizontal, 7)
                                .frame(height: 19)
                                .background((selDone == 5 ? t.accent : t.secondaryInk).opacity(0.12), in: Capsule())

                            Spacer(minLength: 6)

                            Text(store.hijriDateString(date: activeDayStart))
                                .font(.system(size: 11.5).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                        }

                        HStack(spacing: 6) {
                            ForEach(Self.obligatoryPrayerKinds, id: \.rawValue) { kind in
                                let pid = kind.rawValue
                                let isDone = selEntry.completedPrayers.contains(pid)
                                let canLog = isDone || store.canLogWorshipPrayer(pid, for: activeDayStart, now: now)

                                Button {
                                    guard canLog else { return }
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleWorshipPrayer(pid, for: activeDayStart)
                                    }
                                } label: {
                                    VStack(spacing: 3.5) {
                                        Image(systemName: isDone ? "checkmark.circle.fill" : kind.systemIcon)
                                            .font(.system(size: 12, weight: .semibold))
                                        Text(kind.title(for: lang))
                                            .font(.system(size: 10.5, weight: isDone ? .semibold : .medium))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.75)
                                    }
                                    .foregroundStyle(
                                        isDone
                                            ? t.primaryButtonLabel
                                            : (canLog ? t.primaryInk : t.secondaryInk.opacity(0.38))
                                    )
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8.5)
                                    .background(
                                        isDone ? t.accent : t.insetSurface.opacity(canLog ? 1.0 : 0.55),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    )
                                }
                                .buttonStyle(.plain)
                                .disabled(!canLog)
                            }
                        }
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            // 3. Logged Prayer History List (Matching Fasting's `Riwayat` Card!)
            if !historyRows.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(L.m(lang, en: "History", id: "Riwayat", ms: "Sejarah"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(t.secondaryInk)

                        Spacer()

                        if store.dailyWorshipByDate.count > 7 {
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    showExtendedPrayerHistory.toggle()
                                }
                            } label: {
                                Text(
                                    showExtendedPrayerHistory
                                        ? L.m(lang, en: "Show Less", id: "Ringkas", ms: "Ringkas")
                                        : L.m(lang, en: "See All", id: "Lihat Semua", ms: "Lihat Semua")
                                )
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.accent)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        ForEach(Array(historyRows.enumerated()), id: \.element.key) { idx, row in
                            Button {
                                QuranHaptics.selection()
                                let dayDiff = cal.dateComponents([.day], from: todayStart, to: cal.startOfDay(for: row.date)).day ?? 0
                                withAnimation(QuranLiquidSpring.morph) {
                                    prayerWeekOffset = Int(floor(Double(dayDiff) / 7.0))
                                    selectedPrayerHistoryDay = cal.startOfDay(for: row.date)
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    VStack(alignment: .leading, spacing: 1.5) {
                                        Text(row.gregorianText)
                                            .font(.system(size: 13.5, weight: .medium))
                                            .foregroundStyle(t.primaryInk)
                                        Text(row.hijriText)
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(t.secondaryInk)
                                    }

                                    Spacer(minLength: 6)

                                    HStack(spacing: 3.5) {
                                        ForEach(Self.obligatoryPrayerKinds, id: \.rawValue) { kind in
                                            Circle()
                                                .fill(row.completed.contains(kind.rawValue) ? t.accent : t.strongHairline.opacity(0.45))
                                                .frame(width: 6, height: 6)
                                        }
                                    }

                                    Text("\(row.count)/5")
                                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(row.count == 5 ? t.accent : t.secondaryInk)
                                        .frame(minWidth: 26, alignment: .trailing)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 11)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if idx < historyRows.count - 1 {
                                Divider().overlay(t.hairline).padding(.leading, 16)
                            }
                        }
                    }
                    .quranEditorialSurface(cornerRadius: 18)
                }
            }
        }
    }

    // MARK: - Section 2: Clean, Minimalist Native iOS Fasting & Qadha Companion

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
        let isBeforeFajr = now < snap.fajrTime
        let isDaytimeFast = (now >= snap.fajrTime && now < snap.maghribTime)
        let fastDurationSecs = max(0, Int(snap.maghribTime.timeIntervalSince(snap.fajrTime)))
        let fastDurH = fastDurationSecs / 3600
        let fastDurM = (fastDurationSecs % 3600) / 60
        let durationBadge = L.m(
            lang,
            en: "\(fastDurH)h \(fastDurM)m",
            id: "\(fastDurH)j \(fastDurM)m",
            nl: "\(fastDurH)u \(fastDurM)m",
            fr: "\(fastDurH)h \(fastDurM)m",
            de: "\(fastDurH)Std \(fastDurM)Min",
            zh: "\(fastDurH)小时\(fastDurM)分",
            ja: "\(fastDurH)時間\(fastDurM)分"
        )

        // 1. Clean Minimalist Tactile Fasting Schedule Card (Crisp Real Cotton-Mineral / Basalt Grain, Zero AI Clutter!)
        let focalLabel: String = isBeforeFajr
            ? L.m(lang, en: "Imsak", id: "Imsak", nl: "Imsak", fr: "Imsak", de: "Imsak", zh: "封斋前", ja: "イムサーク")
            : L.m(lang, en: "Iftar · Maghrib", id: "Buka · Maghrib", nl: "Iftar · Maghrib", fr: "Iftar · Maghrib", de: "Iftar · Maghrib", zh: "开斋 · 昏礼", ja: "イフタール · マグリブ")
        let focalTimeText: String = isBeforeFajr
            ? snap.formattedTime(snap.imsakTime)
            : snap.formattedTime(snap.maghribTime)

        let liveStatusText: String = {
            if let _ = snap.fastingDayProgress(at: now) {
                let secsToIftar = max(0, Int(snap.maghribTime.timeIntervalSince(now)))
                let hrs = secsToIftar / 3600
                let mins = (secsToIftar % 3600) / 60
                return hrs > 0
                    ? L.m(lang, en: "Iftar in \(hrs)h \(mins)m", id: "Buka \(hrs)j \(mins)m lagi", nl: "Iftar over \(hrs)u \(mins)m", fr: "Iftar dans \(hrs)h \(mins)m", de: "Iftar in \(hrs)Std \(mins)Min", zh: "距开斋 \(hrs)小时\(mins)分", ja: "イフタールまで\(hrs)時間\(mins)分")
                    : L.m(lang, en: "Iftar in \(mins)m", id: "Buka \(mins)m lagi", nl: "Iftar over \(mins)m", fr: "Iftar dans \(mins)m", de: "Iftar in \(mins)Min", zh: "距开斋 \(mins)分钟", ja: "イフタールまで\(mins)分")
            } else if isBeforeFajr {
                let targetSahurEnd = now < snap.imsakTime ? snap.imsakTime : snap.fajrTime
                let isCountingToImsak = now < snap.imsakTime
                let secsLeft = max(0, Int(targetSahurEnd.timeIntervalSince(now)))
                let hrs = secsLeft / 3600
                let mins = (secsLeft % 3600) / 60
                return isCountingToImsak
                    ? (hrs > 0
                        ? L.m(lang, en: "Imsak in \(hrs)h \(mins)m", id: "Imsak \(hrs)j \(mins)m lagi", nl: "Imsak over \(hrs)u \(mins)m", fr: "Imsak dans \(hrs)h \(mins)m", de: "Imsak in \(hrs)Std \(mins)Min", zh: "距封斋前 \(hrs)小时\(mins)分", ja: "イムサークまで\(hrs)時間\(mins)分")
                        : L.m(lang, en: "Imsak in \(mins)m", id: "Imsak \(mins)m lagi", nl: "Imsak over \(mins)m", fr: "Imsak dans \(mins)m", de: "Imsak in \(mins)Min", zh: "距封斋前 \(mins)分钟", ja: "イムサークまで\(mins)分"))
                    : L.m(lang, en: "Fajr in \(mins)m", id: "Subuh \(mins)m lagi", nl: "Fajr over \(mins)m", fr: "Fajr dans \(mins)m", de: "Fajr in \(mins)Min", zh: "距晨礼 \(mins)分钟", ja: "ファジュルまで\(mins)分")
            } else {
                return L.m(lang, en: "Duration \(durationBadge)", id: "Durasi \(durationBadge)", nl: "Duur \(durationBadge)", fr: "Durée \(durationBadge)", de: "Dauer \(durationBadge)", zh: "时长 \(durationBadge)", ja: "時間 \(durationBadge)")
            }
        }()

        let progressValue: Double = {
            if let dp = snap.fastingDayProgress(at: now) { return dp }
            return isBeforeFajr ? 0.0 : 1.0
        }()

        VStack(alignment: .leading, spacing: 16) {
            // Top Minimalist Header + Clean Capsule Log Button
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2.5) {
                    Text(
                        todayCtx?.label
                            ?? L.m(lang, en: "Fasting Schedule", id: "Waktu Puasa", nl: "Vastenschema", fr: "Horaires de jeûne", de: "Fastenzeit", zh: "今日斋戒", ja: "断食時刻")
                    )
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(forbiddenToday ? Color.orange : t.primaryInk)
                    .lineLimit(1)

                    Text("\(snap.preset.cityName) · \(store.hijriDateString(date: now))")
                        .font(.system(size: 11.5, weight: .regular).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                if forbiddenToday {
                    Text(L.m(lang, en: "No Fasting", id: "Haram Puasa", nl: "Niet vasten", fr: "Interdit", de: "Kein Fasten", zh: "禁斋日", ja: "断食禁止"))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.horizontal, 10)
                        .frame(height: 28)
                        .background(t.insetSurface.opacity(0.8), in: Capsule(style: .continuous))
                } else {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.toggleFastLogged(for: now)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .bold))
                                .opacity(fastedToday ? 1.0 : 0.45)

                            Text(
                                fastedToday
                                    ? L.m(lang, en: "Fasting", id: "Puasa", nl: "Vastend", fr: "En jeûne", de: "Fastend", zh: "斋戒中", ja: "断食中")
                                    : L.m(lang, en: "Log Fast", id: "Tandai", nl: "Noteer", fr: "Noter", de: "Eintragen", zh: "记录", ja: "記録")
                            )
                            .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(fastedToday ? t.primaryButtonLabel : t.primaryInk)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(
                            fastedToday ? t.primaryButtonFill : t.insetSurface.opacity(0.85),
                            in: Capsule(style: .continuous)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(fastedToday ? Color.clear : t.hairline, lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(
                        fastedToday
                            ? L.m(lang, en: "Fasting Today", id: "Berpuasa Hari Ini", nl: "Vandaag vastend", fr: "En jeûne aujourd'hui", de: "Heute fastend", zh: "今日斋戒中", ja: "本日断食中")
                            : L.m(lang, en: "Mark Fast Today", id: "Tandai Puasa Hari Ini", nl: "Vast vandaag", fr: "Marquer le jeûne", de: "Heute fasten", zh: "标记今日斋戒", ja: "今日の断食を記録")
                    )
                }
            }

            // Calm Minimalist Focal Time & Countdown
            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(focalLabel)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)

                    Text(focalTimeText)
                        .font(.system(size: 36, weight: .light).monospacedDigit())
                        .tracking(-1.2)
                        .foregroundStyle(t.primaryInk)
                }

                Spacer(minLength: 10)

                Text(liveStatusText)
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(isDaytimeFast || isBeforeFajr ? t.accent : t.secondaryInk)
            }

            // Whisper-Clean Horizon Progress Line + Uncluttered 3-Time Strip
            VStack(spacing: 11) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(t.hairline)
                        if progressValue > 0.01 {
                            Capsule(style: .continuous)
                                .fill(t.accent)
                                .frame(width: max(6, geo.size.width * min(1.0, progressValue)))
                        }
                    }
                }
                .frame(height: 3)

                HStack {
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(L.m(lang, en: "Imsak", id: "Imsak", nl: "Imsak", fr: "Imsak", de: "Imsak", zh: "封斋前", ja: "イムサーク"))
                            .font(.system(size: 10.5, weight: .regular))
                            .foregroundStyle(t.secondaryInk)
                        Text(snap.formattedTime(snap.imsakTime))
                            .font(.system(size: 13.5, weight: isBeforeFajr ? .semibold : .medium).monospacedDigit())
                            .foregroundStyle(isBeforeFajr ? t.accent : t.primaryInk)
                    }

                    Spacer()

                    VStack(alignment: .center, spacing: 1.5) {
                        Text(PrayerKind.fajr.title(for: lang))
                            .font(.system(size: 10.5, weight: .regular))
                            .foregroundStyle(t.secondaryInk)
                        Text(snap.formattedTime(snap.fajrTime))
                            .font(.system(size: 13.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 1.5) {
                        Text(PrayerKind.maghrib.title(for: lang))
                            .font(.system(size: 10.5, weight: .regular))
                            .foregroundStyle(t.secondaryInk)
                        Text(snap.formattedTime(snap.maghribTime))
                            .font(.system(size: 13.5, weight: !isBeforeFajr ? .semibold : .medium).monospacedDigit())
                            .foregroundStyle(!isBeforeFajr ? t.accent : t.primaryInk)
                    }
                }
            }
        }
        .padding(18)
        .background(
            QuranFastingTactileSurface(
                now: now,
                snapshot: snap,
                tokens: t,
                isDark: isDarkResolved,
                cornerRadius: 22
            )
        )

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
                qadhaTrackerSection(now: now, tokens: t, lang: lang)
            case .duas:
                ramadanDuasSection(tokens: t, inRamadan: true, lang: lang)
            }
        } else {
            switch fastingSubTab {
            case .main:
                yearRoundSunnahSection(now: now, tokens: t, lang: lang)
            case .secondary:
                qadhaTrackerSection(now: now, tokens: t, lang: lang)
            case .duas:
                ramadanDuasSection(tokens: t, inRamadan: false, lang: lang)
            }
        }
    }

    private func yearRoundSunnahSection(now: Date, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: now)
        let upcoming = upcomingSunnahDates(from: now, limit: 8)
        let monthPrefix = QuranCachedDateFormatter.isoMonthFormatter.string(from: now)
        let monthCount = store.fastedDateKeys.filter { $0.hasPrefix(monthPrefix) }.count
        let qadhaRemaining = max(0, store.qadhaTargetDays - store.qadhaCompletedDays)
        let weekAnchor = cal.date(byAdding: .day, value: fastingWeekOffset * 7, to: todayStart) ?? todayStart
        let weekDays = currentWeekDates(around: weekAnchor)
        let weekSpanLabel: String = {
            guard let first = weekDays.first, let last = weekDays.last else { return "" }
            let f = QuranCachedDateFormatter.formatter(format: "d MMM", localeID: lang.localeIdentifier)
            return "\(f.string(from: first)) – \(f.string(from: last))"
        }()

        return VStack(alignment: .leading, spacing: 14) {
            if !store.hasConfiguredRamadanStartOnce,
               let ramadanInfo = store.upcomingRamadanStartInfo(from: now),
               ramadanInfo.daysUntil >= 0,
               store.confirmedRamadanStartYear != ramadanInfo.hijriYear {
                let isH2Window = (0...3).contains(ramadanInfo.daysUntil)
                let dateText = QuranCachedDateFormatter.string(
                    from: ramadanInfo.firstDayDate,
                    format: "EEE, d MMM yyyy",
                    localeID: lang.localeIdentifier
                )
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
                            store.openHijriCalendarPage()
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

            // Unified Minimalist Native iOS Summary Strip (Replaces 3 separate boxy tiles)
            HStack(spacing: 0) {
                Button {
                    guard fastingWeekOffset != 0 || selectedFastingDay != nil else { return }
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        fastingWeekOffset = 0
                        selectedFastingDay = nil
                    }
                } label: {
                    VStack(spacing: 3) {
                        Text("\(monthCount)")
                            .font(.system(size: 20, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .contentTransition(.numericText())
                        Text(L.m(lang, en: "This Month", id: "Bulan Ini", nl: "Deze maand", fr: "Ce mois-ci", de: "Diesen Monat", zh: "本月", ja: "今月"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().frame(height: 30).overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        fastingSubTab = .secondary
                    }
                } label: {
                    VStack(spacing: 3) {
                        Text("\(store.fastedDateKeys.count)")
                            .font(.system(size: 20, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                            .contentTransition(.numericText())
                        HStack(spacing: 2.5) {
                            Text(L.m(lang, en: "Total Logged", id: "Total Tercatat", nl: "Totaal gelogd", fr: "Total noté", de: "Gesamt erfasst", zh: "累计记录", ja: "累計記録"))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                            if !store.fastedDateKeys.isEmpty {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.55))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().frame(height: 30).overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        fastingSubTab = .secondary
                    }
                } label: {
                    VStack(spacing: 3) {
                        Text(store.qadhaTargetDays > 0 && qadhaRemaining == 0 ? "Lunas" : "\(qadhaRemaining)")
                            .font(.system(size: store.qadhaTargetDays > 0 && qadhaRemaining == 0 ? 16 : 20, weight: .semibold).monospacedDigit())
                            .foregroundStyle(qadhaRemaining > 0 ? t.softGold : t.accent)
                            .contentTransition(.numericText())
                        HStack(spacing: 2.5) {
                            Text(L.m(lang, en: "Qadha Left", id: "Sisa Qadha", nl: "Qadha over", fr: "Qadha restant", de: "Offene Qadha", zh: "剩余补斋", ja: "残りカダー"))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(t.secondaryInk.opacity(0.55))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .quranEditorialSurface(cornerRadius: 18)

            // Native Apple Calendar-Style Interactive Week Strip (Swipe or tap chevrons to browse weeks, tap any date to log/inspect)
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(
                            fastingWeekOffset == 0
                                ? L.m(lang, en: "This Week", id: "Minggu Ini", nl: "Deze week", fr: "Cette semaine", de: "Diese Woche", zh: "本周", ja: "今週")
                                : weekSpanLabel
                        )
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(t.primaryInk)

                        if fastingWeekOffset == 0 {
                            Text(weekSpanLabel)
                                .font(.system(size: 12, weight: .regular).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 12) {
                        if fastingWeekOffset != 0 || selectedFastingDay != nil {
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    fastingWeekOffset = 0
                                    selectedFastingDay = nil
                                }
                            } label: {
                                Text(L.today(lang))
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(t.accent)
                            }
                            .buttonStyle(.plain)
                            .transition(.opacity)
                        }

                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                fastingWeekOffset -= 1
                            }
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .frame(width: 26, height: 26)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            guard fastingWeekOffset < 8 else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                fastingWeekOffset += 1
                            }
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(fastingWeekOffset < 8 ? t.accent : t.secondaryInk.opacity(0.30))
                                .frame(width: 26, height: 26)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(fastingWeekOffset >= 8)
                    }
                }

                HStack(spacing: 4) {
                    ForEach(weekDays, id: \.self) { day in
                        let dayStart = cal.startOfDay(for: day)
                        let isToday = (dayStart == todayStart)
                        let isFuture = (dayStart > todayStart)
                        let logged = !isFuture && store.isDateFasted(dayStart)
                        let ctx = store.islamicDayContext(for: dayStart)
                        let isSunnah = (ctx?.isSunnahFast == true && ctx?.isFastingForbidden != true)
                        let isForbidden = (ctx?.isFastingForbidden == true)
                        let isSelected = (selectedFastingDay == dayStart)

                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                if !isFuture && !isForbidden {
                                    store.toggleFastLogged(for: dayStart)
                                    selectedFastingDay = dayStart
                                } else {
                                    selectedFastingDay = (selectedFastingDay == dayStart) ? nil : dayStart
                                }
                            }
                        } label: {
                            VStack(spacing: 6) {
                                Text(shortWeekdaySymbol(for: dayStart, lang: lang))
                                    .font(.system(size: 11, weight: isToday ? .semibold : .medium))
                                    .foregroundStyle(isToday ? t.accent : t.secondaryInk)

                                ZStack {
                                    Circle()
                                        .fill(
                                            logged
                                                ? t.accent
                                                : (isSelected
                                                    ? t.primaryInk.opacity(0.10)
                                                    : (isToday ? t.accent.opacity(0.12) : Color.clear))
                                        )
                                        .frame(width: 35, height: 35)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(
                                                    isSelected && !logged
                                                        ? t.primaryInk.opacity(0.32)
                                                        : Color.clear,
                                                    lineWidth: 1.1
                                                )
                                        )

                                    Text("\(cal.component(.day, from: dayStart))")
                                        .font(.system(size: 14, weight: (logged || isToday) ? .semibold : .regular).monospacedDigit())
                                        .foregroundStyle(
                                            logged
                                                ? t.primaryButtonLabel
                                                : (isForbidden
                                                    ? t.secondaryInk.opacity(0.35)
                                                    : (isToday ? t.accent : (isFuture ? t.secondaryInk.opacity(0.38) : t.primaryInk)))
                                        )
                                }

                                Circle()
                                    .fill(logged ? t.accent : (isSunnah ? t.softGold : Color.clear))
                                    .frame(width: 4, height: 4)
                            }
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 24)
                        .onEnded { val in
                            guard abs(val.translation.width) > abs(val.translation.height) else { return }
                            if val.translation.width < -28, fastingWeekOffset < 8 {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    fastingWeekOffset += 1
                                }
                            } else if val.translation.width > 28 {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    fastingWeekOffset -= 1
                                }
                            }
                        }
                )

                if let selDay = selectedFastingDay {
                    let selStart = cal.startOfDay(for: selDay)
                    let selCtx = store.islamicDayContext(for: selStart)
                    let selNoon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: selStart) ?? selStart
                    let selSnap = QuranPrayerCalculator.snapshot(
                        now: selNoon,
                        presetID: store.prayerCityPresetID,
                        deviceTimeZone: currentTimeZone
                    )
                    let dayFormatter = QuranCachedDateFormatter.formatter(
                        format: "EEEE, d MMM",
                        localeID: lang.localeIdentifier
                    )

                    Divider().overlay(t.hairline)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(selCtx?.label ?? dayFormatter.string(from: selStart))
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)

                            Spacer(minLength: 8)

                            Text("\(dayFormatter.string(from: selStart)) · \(store.hijriDateString(date: selStart))")
                                .font(.system(size: 11.5).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                        }

                        HStack(spacing: 0) {
                            HStack(spacing: 4) {
                                Text(L.m(lang, en: "Imsak", id: "Imsak", nl: "Imsak", fr: "Imsak", de: "Imsak", zh: "封斋前", ja: "イムサーク"))
                                    .foregroundStyle(t.secondaryInk)
                                Text(selSnap.formattedTime(selSnap.imsakTime))
                                    .fontWeight(.semibold)
                                    .foregroundStyle(t.primaryInk)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            HStack(spacing: 4) {
                                Text(PrayerKind.fajr.title(for: lang))
                                    .foregroundStyle(t.secondaryInk)
                                Text(selSnap.formattedTime(selSnap.fajrTime))
                                    .fontWeight(.semibold)
                                    .foregroundStyle(t.primaryInk)
                            }
                            .frame(maxWidth: .infinity, alignment: .center)

                            HStack(spacing: 4) {
                                Text(L.m(lang, en: "Iftar", id: "Buka", nl: "Iftar", fr: "Iftar", de: "Iftar", zh: "开斋", ja: "イフタール"))
                                    .foregroundStyle(t.secondaryInk)
                                Text(selSnap.formattedTime(selSnap.maghribTime))
                                    .fontWeight(.semibold)
                                    .foregroundStyle(t.accent)
                            }
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .font(.system(size: 12).monospacedDigit())
                    }
                    .transition(.opacity)
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            // Apple Stocks-Style Single-Row Running Horizontal Upcoming Sunnah Fasts Ticker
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

                    QuranStocksHorizontalTicker(items: upcoming, speedPointsPerSecond: 25.0, height: 42, spacing: 8) { item in
                        let isSelected = (previewedUpcomingDateKey == item.key)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                previewedUpcomingDateKey = isSelected ? nil : item.key
                            }
                        } label: {
                            HStack(spacing: 7) {
                                Circle()
                                    .fill(item.daysAway == 1 ? t.accent : t.softGold)
                                    .frame(width: 5.5, height: 5.5)

                                Text(item.reason)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)

                                Text("\(item.dayNumber) \(item.monthAbbrev)")
                                    .font(.system(size: 11.5, weight: .regular).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)

                                Text(item.relativeLabel)
                                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(item.daysAway == 1 ? t.accent : t.secondaryInk)
                                    .padding(.horizontal, 7)
                                    .frame(height: 20)
                                    .background(
                                        (item.daysAway == 1 ? t.accent.opacity(0.14) : t.insetSurface),
                                        in: Capsule()
                                    )

                                Rectangle()
                                    .fill(t.hairline)
                                    .frame(width: 0.75, height: 14)
                                    .padding(.leading, 4)
                            }
                            .padding(.leading, 8)
                            .padding(.trailing, 4)
                            .frame(height: 36)
                            .background(
                                isSelected ? t.accent.opacity(0.10) : Color.clear,
                                in: Capsule()
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    if let selKey = previewedUpcomingDateKey,
                       let selItem = upcoming.first(where: { $0.key == selKey }) {
                        let targetNoon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: selItem.date) ?? selItem.date
                        let daySnap = QuranPrayerCalculator.snapshot(
                            now: targetNoon,
                            presetID: store.prayerCityPresetID,
                            deviceTimeZone: currentTimeZone
                        )

                        HStack(spacing: 10) {
                            Text("\(selItem.reason) · \(selItem.dayNumber) \(selItem.monthAbbrev)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)

                            Spacer(minLength: 4)

                            Text("Imsak \(daySnap.formattedTime(daySnap.imsakTime)) · \(L.m(lang, en: "Iftar", id: "Buka", nl: "Iftar", fr: "Iftar", de: "Iftar", zh: "开斋", ja: "イフタール")) \(daySnap.formattedTime(daySnap.maghribTime))")
                                .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.accent)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .quranEditorialSurface(cornerRadius: 17)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }
        }
    }

    private struct QadhaScheduleProjection {
        let recommendedDates: [(date: Date, label: String)]
        let estimatedCompletionDate: Date?
    }

    private func computeQadhaProjection(
        from now: Date,
        remaining: Int,
        paceMode: Int,
        lang: AppLanguage
    ) -> QadhaScheduleProjection {
        let cal = Calendar.current
        let startDay = cal.startOfDay(for: now)
        let weekdayFmt = QuranCachedDateFormatter.formatter(format: "EEEE", localeID: lang.localeIdentifier)

        var recommended: [(date: Date, label: String)] = []
        var matchedCount = 0
        var completionDate: Date? = nil
        var lastPickedWeekKey: Int? = nil
        let maxSearchDays = max(90, remaining * 11 + 45)

        for offset in 1...min(730, maxSearchDays) {
            guard let candidate = cal.date(byAdding: .day, value: offset, to: startDay) else { continue }
            if store.isHijriRamadan(date: candidate) { continue }
            let ctx = store.islamicDayContext(for: candidate)
            if ctx?.isFastingForbidden == true { continue }

            let weekday = cal.component(.weekday, from: candidate) // 2 = Monday, 5 = Thursday
            let isMonThu = (weekday == 2 || weekday == 5)
            let isSunnah = (ctx?.isSunnahFast == true)
            let weekOfYear = cal.component(.yearForWeekOfYear, from: candidate) * 100 + cal.component(.weekOfYear, from: candidate)

            let matchesPace: Bool = {
                switch paceMode {
                case 0: // 1x per week (prefer Monday, fallback Thursday if Monday was forbidden)
                    if lastPickedWeekKey == weekOfYear { return false }
                    return weekday == 2 || weekday == 5
                case 1: // Monday & Thursday (2x per week)
                    return isMonThu
                default: // Monday, Thursday & Sunnah / Ayyamul Bidh (~3x per week)
                    return isMonThu || isSunnah || weekday == 7
                }
            }()

            guard matchesPace else { continue }
            lastPickedWeekKey = weekOfYear
            matchedCount += 1

            if recommended.count < 3 {
                let reason = ctx?.label ?? weekdayFmt.string(from: candidate)
                recommended.append((candidate, reason))
            }
            if remaining > 0 && matchedCount == remaining {
                completionDate = candidate
            }
            if recommended.count >= 3 && (remaining == 0 || completionDate != nil) {
                break
            }
        }

        return QadhaScheduleProjection(
            recommendedDates: recommended,
            estimatedCompletionDate: completionDate
        )
    }

    private func qadhaTrackerSection(now: Date, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let cal = Calendar.current
        let target = store.qadhaTargetDays
        let done = min(max(0, store.qadhaCompletedDays), max(target, store.qadhaCompletedDays))
        let remaining = max(0, target - done)
        let frac = target > 0 ? min(1.0, Double(done) / Double(target)) : 0.0
        let loggedHistory = recentLoggedFastDates(limit: 12)
        let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)
        let todayCtx = store.islamicDayContext(for: now)
        let forbiddenToday = (todayCtx?.isFastingForbidden == true)
        let fastedToday = store.isDateFasted(now)
        let ramadanInfo = store.upcomingRamadanStartInfo(from: now)
        let projection = computeQadhaProjection(from: now, remaining: remaining, paceMode: qadhaPaceMode, lang: lang)

        let dateFmt = QuranCachedDateFormatter.formatter(format: "d MMM yyyy", localeID: lang.localeIdentifier)
        let shortDayFmt = QuranCachedDateFormatter.formatter(format: "EEE, d MMM", localeID: lang.localeIdentifier)

        return VStack(alignment: .leading, spacing: 14) {
            // 1. Clean Minimalist Native iOS Qadha Progress & Stepper Card
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text(
                            L.m(
                                lang,
                                en: "Ramadan Qadha",
                                id: "Qadha Ramadhan",
                                nl: "Ramadan Qadha",
                                fr: "Qadha du Ramadan",
                                de: "Ramadan-Qadha",
                                zh: "斋月补斋",
                                ja: "ラマダンのカダー"
                            )
                        )
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(t.primaryInk)

                        Text(
                            target == 0
                                ? L.m(lang, en: "No pending days", id: "Belum ada target hari", nl: "Geen open dagen", fr: "Aucun jour en attente", de: "Keine offenen Tage", zh: "暂无待补天数", ja: "未完了の日数なし")
                                : (remaining == 0
                                    ? L.m(lang, en: "Completed", id: "Telah lunas", nl: "Voltooid", fr: "Complété", de: "Abgeschlossen", zh: "已全部完成", ja: "完了")
                                    : L.m(lang, en: "\(remaining) days remaining", id: "\(remaining) hari tersisa", nl: "Nog \(remaining) dagen", fr: "\(remaining) jours restants", de: "Noch \(remaining) Tage", zh: "剩余 \(remaining) 天", ja: "残り\(remaining)日"))
                        )
                        .font(.system(size: 12.5))
                        .foregroundStyle(remaining == 0 && target > 0 ? emerald : t.secondaryInk)
                    }

                    Spacer()

                    if target > 0 {
                        Text("\(done)/\(target)")
                            .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(remaining == 0 ? emerald : t.primaryInk)
                            .contentTransition(.numericText())
                    }
                }

                if target > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(remaining == 0 ? emerald : t.accent)
                                .frame(width: max(done > 0 ? 8 : 0, geo.size.width * frac))
                                .animation(QuranLiquidSpring.morph, value: frac)
                        }
                    }
                    .frame(height: 4.5)
                }

                Divider().overlay(t.hairline)

                qadhaWheelRow(
                    title: L.m(
                        lang,
                        en: "Target Days",
                        id: "Target Hari",
                        nl: "Doeldagen",
                        fr: "Objectif",
                        de: "Zieltage",
                        zh: "目标天数",
                        ja: "目標日数"
                    ),
                    valueLabel: "\(store.qadhaTargetDays) \(L.daysUnit(lang))",
                    options: (0...60).map { QuranHorizontalWheelOption(value: $0, label: "\($0)") },
                    selection: Binding(
                        get: { store.qadhaTargetDays },
                        set: { nextVal in
                            withAnimation(QuranLiquidSpring.morph) {
                                store.qadhaTargetDays = nextVal
                                if store.qadhaCompletedDays > nextVal {
                                    store.qadhaCompletedDays = nextVal
                                }
                            }
                        }
                    ),
                    tokens: t
                )

                if target > 0 {
                    Divider().overlay(t.hairline)

                    qadhaWheelRow(
                        title: L.m(
                            lang,
                            en: "Completed",
                            id: "Selesai",
                            nl: "Voltooid",
                            fr: "Complétés",
                            de: "Erledigt",
                            zh: "已完成",
                            ja: "完了日数"
                        ),
                        valueLabel: "\(done) \(L.daysUnit(lang))",
                        options: (0...max(0, store.qadhaTargetDays)).map { QuranHorizontalWheelOption(value: $0, label: "\($0)") },
                        selection: Binding(
                            get: { min(store.qadhaCompletedDays, store.qadhaTargetDays) },
                            set: { nextDone in
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.qadhaCompletedDays = min(store.qadhaTargetDays, max(0, nextDone))
                                }
                            }
                        ),
                        tokens: t
                    )

                    if remaining > 0 && !forbiddenToday && !store.isHijriRamadan(date: now) {
                        Divider().overlay(t.hairline)

                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                if fastedToday {
                                    store.toggleFastLogged(for: now)
                                    store.qadhaCompletedDays = max(0, store.qadhaCompletedDays - 1)
                                } else {
                                    store.toggleFastLogged(for: now)
                                    store.qadhaCompletedDays = min(store.qadhaTargetDays, store.qadhaCompletedDays + 1)
                                }
                            }
                        } label: {
                            HStack {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Fasting Qadha Today",
                                        id: "Puasa Qadha Hari Ini",
                                        nl: "Vandaag Qadha vasten",
                                        fr: "Qadha aujourd'hui",
                                        de: "Heute Qadha fasten",
                                        zh: "今日补斋",
                                        ja: "今日のカダー断食"
                                    )
                                )
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)

                                Spacer()

                                ZStack {
                                    Circle()
                                        .fill(fastedToday ? t.accent : t.insetSurface)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(fastedToday ? Color.clear : t.strongHairline, lineWidth: 1.1)
                                        )
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 11.5, weight: .bold))
                                        .foregroundStyle(fastedToday ? t.primaryButtonLabel : t.secondaryInk.opacity(0.42))
                                }
                                .frame(width: 28, height: 28)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            // 2. Clean Minimalist Native Schedule & Estimate Card
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 3) {
                    let paceLabels: [(Int, String)] = [
                        (0, L.m(lang, en: "1× / wk", id: "1× / mgg", nl: "1× / wk", fr: "1× / sem", de: "1× / Wo", zh: "每周1次", ja: "週1回")),
                        (1, L.m(lang, en: "Mon & Thu", id: "Senin–Kamis", nl: "Ma & Do", fr: "Lun & Jeu", de: "Mo & Do", zh: "周一与周四", ja: "月・木")),
                        (2, L.m(lang, en: "3× / wk", id: "3× / mgg", nl: "3× / wk", fr: "3× / sem", de: "3× / Wo", zh: "每周3次", ja: "週3回"))
                    ]
                    ForEach(paceLabels, id: \.0) { mode, title in
                        let active = (qadhaPaceMode == mode)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                qadhaPaceMode = mode
                            }
                        } label: {
                            Text(title)
                                .font(.system(size: 12, weight: active ? .semibold : .medium))
                                .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 30)
                                .background(
                                    active ? t.elevatedSurface : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                if let rInfo = ramadanInfo, rInfo.daysUntil > 0 {
                    HStack {
                        Text(L.m(lang, en: "Next Ramadan", id: "Menuju Ramadhan", nl: "Volgende Ramadan", fr: "Prochain Ramadan", de: "Nächster Ramadan", zh: "距离斋月", ja: "次のラマダン"))
                            .font(.system(size: 13.5))
                            .foregroundStyle(t.secondaryInk)
                        Spacer()
                        Text(L.m(lang, en: "\(rInfo.daysUntil) days", id: "\(rInfo.daysUntil) hari", nl: "\(rInfo.daysUntil) dagen", fr: "\(rInfo.daysUntil) jours", de: "\(rInfo.daysUntil) Tage", zh: "\(rInfo.daysUntil) 天", ja: "\(rInfo.daysUntil)日"))
                            .font(.system(size: 13.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                    }
                }

                if remaining > 0, let estDate = projection.estimatedCompletionDate {
                    let finishesAfterRamadan: Bool = {
                        guard let rInfo = ramadanInfo, rInfo.daysUntil > 0 else { return false }
                        return estDate >= cal.startOfDay(for: rInfo.firstDayDate)
                    }()

                    Divider().overlay(t.hairline)

                    HStack {
                        Text(L.m(lang, en: "Estimated Completion", id: "Estimasi Selesai", nl: "Geschatte voltooiing", fr: "Fin estimée", de: "Abschluss", zh: "预计完成", ja: "完了予定日"))
                            .font(.system(size: 13.5))
                            .foregroundStyle(t.secondaryInk)
                        Spacer()
                        Text(dateFmt.string(from: estDate))
                            .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(finishesAfterRamadan ? Color.orange : t.accent)
                    }
                }

                if !projection.recommendedDates.isEmpty {
                    Divider().overlay(t.hairline)

                    ForEach(Array(projection.recommendedDates.prefix(2).enumerated()), id: \.offset) { idx, rec in
                        let recNoon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: rec.date) ?? rec.date
                        let recSnap = QuranPrayerCalculator.snapshot(
                            now: recNoon,
                            presetID: store.prayerCityPresetID,
                            deviceTimeZone: currentTimeZone
                        )

                        HStack {
                            Text("\(shortDayFmt.string(from: rec.date)) · \(rec.label)")
                                .font(.system(size: 13.5))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text("\(recSnap.formattedTime(recSnap.imsakTime)) – \(recSnap.formattedTime(recSnap.maghribTime))")
                                .font(.system(size: 12.5).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }
                        .padding(.vertical, 2)

                        if idx == 0 && projection.recommendedDates.count > 1 {
                            Divider().overlay(t.hairline)
                        }
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            // 3. Clean Flat Niat Puasa Qadha Card (No Nested Inner Box)
            let niatID = "qadha-niat-ramadan"
            let niatArabic = "نَوَيْتُ صَوْمَ غَدٍ عَنْ قَضَاءِ فَرْضِ شَهْرِ رَمَضَانَ لِلّٰهِ تَعَالَى"
            let niatLatin = "Nawaitu shauma ghadin ‘an qadhā’i fardhi syahri Ramadhāna lillāhi ta‘ālā."
            let niatTranslation = L.m(
                lang,
                en: "I intend to fast tomorrow to make up the obligatory fast of Ramadan for the sake of Allah Almighty.",
                id: "Aku berniat untuk mengqadha puasa fardhu bulan Ramadhan esok hari karena Allah Ta'ala.",
                nl: "Ik neem mij voor om morgen te vasten ter inhalen van het verplichte vasten van Ramadan omwille van Allah.",
                fr: "J'ai l'intention de jeûner demain pour rattraper le jeûne obligatoire du mois de Ramadan pour Allah.",
                de: "Ich beabsichtige, morgen zum Nachholen des Pflichtfastens im Monat Ramadan um Allahs willen zu fasten.",
                zh: "我举意明日为真主补齐斋月的主命斋。",
                ja: "私はアッラーのために、明日ラマダン月の義務の断食を補完することを意図します。"
            )
            let isNiatCopied = (copiedDuaID == niatID)

            VStack(alignment: .leading, spacing: 11) {
                HStack(alignment: .center, spacing: 8) {
                    Text(
                        L.m(
                            lang,
                            en: "Qadha Intention",
                            id: "Niat Puasa Qadha",
                            nl: "Qadha-intentie",
                            fr: "Intention Qadha",
                            de: "Qadha-Absicht",
                            zh: "补斋举意",
                            ja: "カダーの意図"
                        )
                    )
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                    Spacer(minLength: 4)

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            showQadhaNiatLatin.toggle()
                        }
                    } label: {
                        Text(L.m(lang, en: "Latin", id: "Latin", nl: "Latijn", fr: "Phonétique", de: "Latein", zh: "音译", ja: "読み"))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(showQadhaNiatLatin ? t.accent : t.secondaryInk)
                            .padding(.horizontal, 9)
                            .frame(height: 26)
                            .background(showQadhaNiatLatin ? t.accent.opacity(0.12) : t.insetSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        QuranHaptics.light()
                        UIPasteboard.general.string = "\(niatArabic)\n\(niatLatin)\n\(niatTranslation)"
                        withAnimation(QuranLiquidSpring.morph) {
                            copiedDuaID = niatID
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                            if copiedDuaID == niatID {
                                withAnimation(QuranLiquidSpring.morph) {
                                    copiedDuaID = nil
                                }
                            }
                        }
                    } label: {
                        Image(systemName: isNiatCopied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(isNiatCopied ? emerald : t.secondaryInk)
                            .frame(width: 28, height: 28)
                            .background(isNiatCopied ? emerald.opacity(0.14) : t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                QuranArabicText(
                    text: niatArabic,
                    font: store.arabicFontChoice.swiftUIFont(size: max(23, store.arabicFontSize - 4)),
                    color: t.primaryInk,
                    lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 10)
                )
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 2)
                .frame(maxWidth: .infinity)

                if showQadhaNiatLatin {
                    Text(niatLatin)
                        .font(.system(size: 12.5, weight: .medium))
                        .italic()
                        .foregroundStyle(t.accent.opacity(0.90))
                        .lineSpacing(2.5)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(niatTranslation)
                    .font(.system(size: 13))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(3.4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            // 4. Logged Fasting History
            if !loggedHistory.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(
                            L.m(
                                lang,
                                en: "History",
                                id: "Riwayat",
                                nl: "Historie",
                                fr: "Historique",
                                de: "Verlauf",
                                zh: "记录",
                                ja: "履歴"
                            )
                        )
                        .font(.system(size: 12, weight: .medium))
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
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                    }
                    .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        ForEach(Array(loggedHistory.enumerated()), id: \.element.key) { idx, entry in
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 1.5) {
                                    Text(entry.gregorianText)
                                        .font(.system(size: 13.5, weight: .medium))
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
                                        .frame(width: 26, height: 26)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)

                            if idx < loggedHistory.count - 1 {
                                Divider().overlay(t.hairline).padding(.leading, 16)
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

            let maxLivedRamadanDay = store.maxLoggableRamadanDay(at: Date())
            LazyVGrid(columns: cols, spacing: 7) {
                ForEach(1...30, id: \.self) { day in
                    let isFutureDay = day > maxLivedRamadanDay
                    let fasted = !isFutureDay && store.ramadanFastedDays.contains(day)
                    let tarawih = !isFutureDay && store.ramadanTarawihDays.contains(day)
                    Button {
                        guard !isFutureDay else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            if fasted { store.ramadanFastedDays.remove(day) } else { store.ramadanFastedDays.insert(day) }
                        }
                    } label: {
                        ZStack(alignment: .bottom) {
                            Text("\(day)")
                                .font(.system(size: 13, weight: fasted ? .bold : .medium).monospacedDigit())
                                .foregroundStyle(
                                    fasted
                                        ? t.primaryButtonLabel
                                        : (isFutureDay ? t.secondaryInk.opacity(0.34) : t.primaryInk)
                                )
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(
                                    fasted
                                        ? t.accent
                                        : t.insetSurface.opacity(isFutureDay ? 0.50 : 1.0),
                                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                                )

                            if tarawih {
                                Circle()
                                    .fill(fasted ? t.primaryButtonLabel : t.softGold)
                                    .frame(width: 4.5, height: 4.5)
                                    .padding(.bottom, 4)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(isFutureDay)
                    .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .contextMenu {
                        if !isFutureDay {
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

    private func qadhaWheelRow(
        title: String,
        valueLabel: String,
        options: [QuranHorizontalWheelOption<Int>],
        selection: Binding<Int>,
        tokens t: QuranThemeTokens
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                Spacer()
                Text(valueLabel)
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.accent)
                    .contentTransition(.numericText())
            }

            QuranHorizontalWheelPicker(
                options: options,
                selection: selection,
                density: .numeric,
                height: 36
            )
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
        QuranCachedDateFormatter.string(from: date, format: "EEEEE", localeID: lang.localeIdentifier).uppercased()
    }

    private struct UpcomingSunnahFastItem: Identifiable {
        var id: String { key }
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
        let weekdayFmt = QuranCachedDateFormatter.formatter(format: "EEEE", localeID: lang.localeIdentifier)
        let monthFmt = QuranCachedDateFormatter.formatter(format: "MMM", localeID: lang.localeIdentifier)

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
        let parser = QuranCachedDateFormatter.isoDayParser
        let display = QuranCachedDateFormatter.formatter(format: "EEEE, d MMM yyyy", localeID: store.language.localeIdentifier)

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
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
            Text(time)
                .font(.system(size: 14.5, weight: .medium).monospacedDigit())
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
        isEnabled: Bool = true,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(title)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(isLogged ? t.accent : t.secondaryInk)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Image(systemName: isLogged ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(
                            isLogged
                                ? t.accent
                                : (isEnabled ? t.strongHairline : t.strongHairline.opacity(0.34))
                        )
                }
                Text(time)
                    .font(.system(size: 14.5, weight: isLogged ? .semibold : .medium).monospacedDigit())
                    .foregroundStyle(isEnabled || isLogged ? t.primaryInk : t.secondaryInk)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .quranEditorialSurface(cornerRadius: 16)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

// MARK: - Isolated 1Hz Countdown Leaf View (Zero Parent Card / ScrollView Re-Renders!)

private struct PrayerHeroLiveCountdownDigits: View {
    let targetTime: Date
    let accent: Color
    let isActive: Bool

    var body: some View {
        if isActive {
            TimelineView(.periodic(from: .now, by: 1.0)) { tick in
                digitsText(now: tick.date)
            }
        } else {
            digitsText(now: Date())
        }
    }

    private func digitsText(now: Date) -> some View {
        let liveRemaining = max(0, Int(targetTime.timeIntervalSince(now)))
        let hh = liveRemaining / 3600
        let mm = (liveRemaining % 3600) / 60
        let ss = liveRemaining % 60
        return Text(String(format: "−%02d:%02d:%02d", hh, mm, ss))
            .font(.system(size: 12, weight: .semibold).monospacedDigit())
            .contentTransition(.numericText(countsDown: true))
            .foregroundStyle(accent)
            .lineLimit(1)
    }
}

// MARK: - Soft Living Theme- & Light/Dark-Adaptive Interior Backdrop for Next Prayer Hero Card

private struct PrayerHeroAmbientBackdrop: View {
    let prayerKind: PrayerKind
    let isEntered: Bool
    let isDark: Bool
    let tokens: QuranThemeTokens

    @Environment(\.scenePhase) private var scenePhase
    @State private var isThermalResting: Bool = false
    @State private var restTask: Task<Void, Never>? = nil

    private func wakeAmbientWindow() {
        restTask?.cancel()
        if isThermalResting {
            isThermalResting = false
        }
        restTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            guard !Task.isCancelled else { return }
            isThermalResting = true
        }
    }

    /// Blends subtle time-of-day atmospheric nuance deeply with the active theme's surface, accent, and softGold
    /// so every theme (including low-chroma Ink / Ivory) & Light/Dark mode stays 100% cohesive with zero clashing colors!
    private static func mixedThemeColor(
        _ rawTone: Color,
        anchor: Color,
        anchorWeight: CGFloat,
        isDark: Bool
    ) -> Color {
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        let uiRaw = UIColor(rawTone).resolvedColor(with: traits)
        let uiAnc = UIColor(anchor).resolvedColor(with: traits)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 1
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 1
        uiRaw.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        uiAnc.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let k = min(1.0, max(0.0, anchorWeight))
        return Color(
            red: Double(r1 * (1.0 - k) + r2 * k),
            green: Double(g1 * (1.0 - k) + g2 * k),
            blue: Double(b1 * (1.0 - k) + b2 * k)
        )
    }

    private var atmosphericColors: (skyTint: Color, horizonTint: Color, waveTint: Color, orbYFrac: CGFloat, isNight: Bool) {
        if isEntered {
            return (
                skyTint: Self.mixedThemeColor(tokens.accent, anchor: tokens.elevatedSurface, anchorWeight: isDark ? 0.36 : 0.42, isDark: isDark),
                horizonTint: Self.mixedThemeColor(tokens.softGold, anchor: tokens.accent, anchorWeight: 0.40, isDark: isDark),
                waveTint: tokens.accent,
                orbYFrac: 0.46,
                isNight: prayerKind == .isha
            )
        }

        let rawSky: Color
        let rawHorizon: Color
        let orbY: CGFloat
        let night: Bool

        switch prayerKind {
        case .fajr:
            rawSky = isDark ? Color(red: 0.18, green: 0.24, blue: 0.38) : Color(red: 0.82, green: 0.87, blue: 0.94)
            rawHorizon = isDark ? Color(red: 0.72, green: 0.56, blue: 0.42) : Color(red: 0.96, green: 0.86, blue: 0.74)
            orbY = 0.58
            night = false
        case .sunrise:
            rawSky = tokens.ambientGlow
            rawHorizon = tokens.softGold
            orbY = 0.52
            night = false
        case .dhuhr:
            rawSky = tokens.accent
            rawHorizon = tokens.softGold
            orbY = 0.40
            night = false
        case .asr:
            rawSky = tokens.softGold
            rawHorizon = isDark ? Color(red: 0.76, green: 0.58, blue: 0.34) : Color(red: 0.95, green: 0.84, blue: 0.62)
            orbY = 0.48
            night = false
        case .maghrib:
            rawSky = isDark ? Color(red: 0.28, green: 0.22, blue: 0.34) : Color(red: 0.92, green: 0.85, blue: 0.84)
            rawHorizon = isDark ? Color(red: 0.78, green: 0.52, blue: 0.38) : Color(red: 0.96, green: 0.82, blue: 0.68)
            orbY = 0.60
            night = false
        case .isha:
            rawSky = isDark ? Color(red: 0.14, green: 0.20, blue: 0.34) : tokens.accent
            rawHorizon = tokens.softGold
            orbY = 0.42
            night = true
        }

        return (
            skyTint: Self.mixedThemeColor(rawSky, anchor: tokens.accent, anchorWeight: isDark ? 0.78 : 0.74, isDark: isDark),
            horizonTint: Self.mixedThemeColor(rawHorizon, anchor: tokens.softGold, anchorWeight: isDark ? 0.76 : 0.72, isDark: isDark),
            waveTint: tokens.accent,
            orbYFrac: orbY,
            isNight: night
        )
    }

    var body: some View {
        let isPaused = scenePhase != .active || isThermalResting
        let palette = atmosphericColors

        ZStack {
            TimelineView(.animation(minimumInterval: 1.0 / 15.0, paused: isPaused)) { timeline in
                let phase = timeline.date.timeIntervalSinceReferenceDate

                Canvas { ctx, size in
                    let w = size.width
                    let h = size.height
                    guard w > 16, h > 16 else { return }

                    // 1. Calm Theme-Harmonized Atmospheric Sky Wash
                    ctx.fill(
                        Path(CGRect(x: 0, y: 0, width: w, height: h)),
                        with: .linearGradient(
                            Gradient(stops: [
                                .init(color: palette.skyTint.opacity(isDark ? 0.18 : 0.12), location: 0.0),
                                .init(color: tokens.ambientGlow.opacity(isDark ? 0.14 : 0.18), location: 0.50),
                                .init(color: palette.horizonTint.opacity(isDark ? 0.19 : 0.16), location: 1.0)
                            ]),
                            startPoint: CGPoint(x: w * 0.20, y: 0),
                            endPoint: CGPoint(x: w * 0.82, y: h)
                        )
                    )

                    // 2. Subtle Lower-Horizon Optical Aura (Positioned gently so upper & middle text stay high-contrast!)
                    let orbX = w * CGFloat(0.62 + 0.025 * sin(phase * 0.34))
                    let orbY = h * (palette.orbYFrac + CGFloat(0.018 * cos(phase * 0.40)))
                    let breath = CGFloat(1.0 + 0.04 * sin(phase * 0.60))
                    let auraR = max(w, h) * 0.44 * breath

                    ctx.fill(
                        Path(ellipseIn: CGRect(x: orbX - auraR, y: orbY - auraR * 0.72, width: auraR * 2, height: auraR * 1.44)),
                        with: .radialGradient(
                            Gradient(stops: [
                                .init(color: palette.horizonTint.opacity(isDark ? 0.22 : 0.22), location: 0.0),
                                .init(color: tokens.accent.opacity(isDark ? 0.10 : 0.08), location: 0.48),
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
                            count: 10,
                            maxYFrac: 0.50,
                            baseAlpha: isDark ? 0.42 : 0.18,
                            timePhase: phase * 1.2
                        )
                    }

                    // 3. Two Silky Theme-Tinted Horizon Strata Along Lower Edge (Zero Oval Cloud Blobs!)
                    for layerIdx in 0..<2 {
                        let lf = CGFloat(layerIdx)
                        let baseFrac: CGFloat = 0.68 + lf * 0.14
                        let wavePts = QuranHorizonOptics.sampleRidgePoints(
                            w: w,
                            h: h,
                            baseYFrac: baseFrac,
                            amplitudeFrac: 0.036 - lf * 0.008,
                            seed: 4.2 + Double(layerIdx) * 2.7,
                            roughness: 0.24,
                            steps: 44,
                            uScrollOffset: phase * (0.014 + Double(layerIdx) * 0.008),
                            waveRippleAmp: 0.012,
                            wavePhase: phase * (0.72 + Double(layerIdx) * 0.22)
                        )
                        let wavePoly = QuranHorizonOptics.closedTerrainPolygon(from: wavePts, w: w, h: h)
                        let topY = wavePts.map(\.y).min() ?? (h * baseFrac)
                        let layerColor: Color = (layerIdx == 0) ? palette.horizonTint : palette.waveTint
                        let fillAlpha: Double = isDark
                            ? (0.10 + Double(layerIdx) * 0.035)
                            : (0.08 + Double(layerIdx) * 0.025)

                        ctx.fill(
                            wavePoly,
                            with: .linearGradient(
                                Gradient(colors: [
                                    layerColor.opacity(fillAlpha),
                                    layerColor.opacity(fillAlpha * 0.22)
                                ]),
                                startPoint: CGPoint(x: w * 0.60, y: topY),
                                endPoint: CGPoint(x: w * 0.5, y: h)
                            )
                        )

                        ctx.stroke(
                            QuranHorizonOptics.smoothOpenContour(from: wavePts),
                            with: .linearGradient(
                                Gradient(stops: [
                                    .init(color: .clear, location: 0.0),
                                    .init(color: (isDark ? palette.horizonTint : Color.white).opacity(isDark ? 0.18 : 0.36), location: 0.62),
                                    .init(color: .clear, location: 1.0)
                                ]),
                                startPoint: CGPoint(x: 0, y: topY),
                                endPoint: CGPoint(x: w, y: topY)
                            ),
                            style: StrokeStyle(lineWidth: 0.65, lineCap: .round)
                        )
                    }
                }
            }

            // Balanced Top-to-Bottom Readability Cushion Protecting Both Left & Right Typography Columns!
            LinearGradient(
                stops: [
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.36 : 0.44), location: 0.0),
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.22 : 0.28), location: 0.58),
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.14 : 0.18), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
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
