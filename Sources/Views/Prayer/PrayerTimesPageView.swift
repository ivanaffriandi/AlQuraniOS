import SwiftUI

// MARK: - Dedicated Full-Screen Native Prayer Page & Dedicated Fasting/Qadha Page (Strictly Separated!)

struct PrayerTimesPageView: View {
    enum DisplayScope: String, Hashable, Sendable {
        case prayerOnly
        case fastingOnly
    }

    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var qiblaService: QuranQiblaService
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    var scope: DisplayScope = .prayerOnly

    @Namespace private var pageModeNamespace
    @Namespace private var fastingSubTabNamespace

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
    @State private var currentTimeZone: TimeZone = .current

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            TimelineView(.periodic(from: .now, by: 1.0)) { context in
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
                        // Top Liquid Glass Switcher: [ Prayer Times | Fasting & Qadha ] (Strictly Separated Content Inside Each!)
                        QuranSegmentedPillTrack {
                            ForEach(PageSection.allCases) { sec in
                                let selected = (activeSection == sec)
                                let title: String = {
                                    switch sec {
                                    case .prayer:
                                        return isEN ? "Prayer Times" : "Waktu Sholat"
                                    case .fasting:
                                        return inRamadan
                                            ? (isEN ? "Ramadan & Fasting" : "Ramadhan & Puasa")
                                            : (isEN ? "Fasting & Qadha" : "Puasa & Qadha")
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
                                lang: lang,
                                isEN: isEN
                            )
                        } else {
                            fastingSectionContent(
                                now: now,
                                snap: snap,
                                inRamadan: inRamadan,
                                tokens: t,
                                lang: lang,
                                isEN: isEN
                            )
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 60)
                    .padding(.bottom, max(68, QuranDeviceMetrics.rawBottomInset + 40))
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .ignoresSafeArea(edges: .bottom)
                .quranStatusBarScrollBlur()
            }

            // Floating Top Native iOS 26 / 27 Liquid Glass Header
            topHeaderBar(tokens: t, lang: lang, isEN: isEN)
                .padding(.horizontal, 18)
                .padding(.top, 6)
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
        lang: AppLanguage,
        isEN: Bool
    ) -> some View {
        // 1. Live Solar Countdown Hero Card
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(
                        entered != nil
                            ? (isEN ? "Prayer Time Entered" : "Waktu Sholat Masuk")
                            : L.nextPrayerLabel(lang)
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(entered != nil ? emerald : t.secondaryInk)

                    Text((entered ?? snap.nextPrayer).kind.title(for: lang))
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
                        Text("−\(snap.formattedCountdown)")
                            .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                            .contentTransition(.numericText(countsDown: true))
                            .foregroundStyle(t.primaryInk)
                        Text(L.prayerLeft(lang))
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                    }
                }
            }
        }
        .padding(20)
        .quranEditorialSurface(cornerRadius: 22)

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

            Button {
                QuranHaptics.selection()
                store.openAdhkar(category: .afterPrayer)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "hands.and.sparkles")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(t.softGold)
                        .frame(width: 34, height: 34)
                        .background(t.softGold.opacity(0.14), in: Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text(isEN ? "After-Prayer" : "Wirid Sholat")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                        Text(isEN ? "Adhkar & Du'a" : "Dzikir & Doa")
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
            Text(isEN ? "Sunnah Prayer Windows" : "Waktu Sholat Sunnah")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 4)

            HStack(spacing: 9) {
                tappableSunnahTile(
                    title: "Tahajjud",
                    time: snap.formattedTime(snap.lastThirdNightTime),
                    isLogged: worship.completedPrayers.contains("tahajjud"),
                    tokens: t
                ) {
                    withAnimation(QuranLiquidSpring.morph) {
                        store.toggleWorshipPrayer("tahajjud", for: now)
                    }
                }
                sunnahTile(
                    title: isEN ? "Ishraq" : "Isyraq",
                    time: snap.formattedTime(snap.sunriseTime.addingTimeInterval(15 * 60)),
                    tokens: t
                )
                tappableSunnahTile(
                    title: "Dhuha",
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
                        Text(isEN ? "Tarawih Prayer" : "Sholat Tarawih")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text(tarawihDone ? (isEN ? "Logged" : "Tercatat") : (isEN ? "Mark Done" : "Tandai"))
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

        // 5. Dynamic Island & Lock Screen Live Activity Toggle
        VStack(alignment: .leading, spacing: 8) {
            QuranToggleRow(
                title: isEN ? "Dynamic Island & Lock Screen" : "Dynamic Island & Layar Kunci",
                subtitle: isEN
                    ? "Pin live ticking next-prayer countdown to Dynamic Island & Lock Screen"
                    : "Tampilkan hitung mundur waktu sholat berikutnya di Dynamic Island & Layar Kunci",
                isOn: $store.prayerLiveActivityEnabled
            )
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: - Section 2: Full-Page Fasting, Sunnah Week Log, Qadha & Ramadan Companion (Zero Drawer!)

    @ViewBuilder
    private func fastingSectionContent(
        now: Date,
        snap: PrayerSnapshot,
        inRamadan: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isEN: Bool
    ) -> some View {
        // 1. Live Sahur (Imsak / Fajr) & Iftar (Maghrib) Hero Card
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                fastingTimeColumn(label: "Imsak", time: snap.formattedTime(snap.imsakTime), highlight: false, tokens: t)
                Divider().frame(height: 30).overlay(t.hairline)
                fastingTimeColumn(label: PrayerKind.fajr.title(for: lang), time: snap.formattedTime(snap.fajrTime), highlight: false, tokens: t)
                Divider().frame(height: 30).overlay(t.hairline)
                fastingTimeColumn(label: isEN ? "Iftar · Maghrib" : "Buka · Maghrib", time: snap.formattedTime(snap.maghribTime), highlight: true, tokens: t)
            }

            if let dayProg = snap.fastingDayProgress(at: now) {
                let secsToIftar = max(0, Int(snap.maghribTime.timeIntervalSince(now)))
                let hrs = secsToIftar / 3600
                let mins = (secsToIftar % 3600) / 60

                VStack(spacing: 5) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(LinearGradient(colors: [t.accent, t.softGold], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(8, geo.size.width * dayProg))
                        }
                    }
                    .frame(height: 5)

                    HStack {
                        Text(isEN ? "Daytime Fast" : "Waktu Puasa")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                        Spacer()
                        Text(
                            hrs > 0
                                ? (isEN ? "Iftar in \(hrs)h \(mins)m" : "Buka \(hrs)j \(mins)m lagi")
                                : (isEN ? "Iftar in \(mins)m" : "Buka \(mins)m lagi")
                        )
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                    }
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)

        // 2. Context-Adaptive Sub-Tabs
        QuranSegmentedPillTrack {
            ForEach(FastingSubTab.allCases) { item in
                let selected = (fastingSubTab == item)
                let label: String = {
                    if inRamadan {
                        switch item {
                        case .main: return isEN ? "30-Day Log" : "30 Hari"
                        case .secondary: return "30 Juz"
                        case .duas: return isEN ? "Du'as" : "Doa"
                        }
                    } else {
                        switch item {
                        case .main: return isEN ? "Sunnah & Week" : "Sunnah & Minggu"
                        case .secondary: return isEN ? "Qadha & History" : "Qadha & Riwayat"
                        case .duas: return isEN ? "Iftar Du'a" : "Doa Buka"
                        }
                    }
                }()
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) { fastingSubTab = item }
                } label: {
                    Text(label)
                        .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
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
                ramadanThirtyDayGrid(tokens: t, isEN: isEN)
                yearRoundSunnahSection(now: now, tokens: t, isEN: isEN)
            case .secondary:
                ramadanJuzGrid(tokens: t, isEN: isEN)
                qadhaTrackerSection(tokens: t, isEN: isEN)
            case .duas:
                ramadanDuasSection(tokens: t, inRamadan: true, isEN: isEN)
            }
        } else {
            switch fastingSubTab {
            case .main:
                yearRoundSunnahSection(now: now, tokens: t, isEN: isEN)
            case .secondary:
                qadhaTrackerSection(tokens: t, isEN: isEN)
            case .duas:
                ramadanDuasSection(tokens: t, inRamadan: false, isEN: isEN)
            }
        }
    }

    private func yearRoundSunnahSection(now: Date, tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let todayCtx = store.islamicDayContext(for: now)
        let fastedToday = store.isDateFasted(now)
        let forbiddenToday = (todayCtx?.isFastingForbidden == true)
        let upcoming = upcomingSunnahDates(from: now, limit: 6)
        let monthPrefix: String = {
            let f = DateFormatter()
            f.dateFormat = "yyyy-MM"
            return f.string(from: now)
        }()
        let monthCount = store.fastedDateKeys.filter { $0.hasPrefix(monthPrefix) }.count
        let qadhaRemaining = max(0, store.qadhaTargetDays - store.qadhaCompletedDays)
        let weekDays = currentWeekDates(around: now)

        return VStack(alignment: .leading, spacing: 14) {
            if let ramadanInfo = store.upcomingRamadanStartInfo(from: now), ramadanInfo.daysUntil >= 0 {
                let isH2Window = (0...3).contains(ramadanInfo.daysUntil)
                let dateText: String = {
                    let f = DateFormatter()
                    f.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
                    f.dateFormat = "EEE, d MMM yyyy"
                    return f.string(from: ramadanInfo.firstDayDate)
                }()
                let badgeText: String = {
                    if ramadanInfo.daysUntil == 0 {
                        return isEN ? "Ramadan Eve" : "Malam 1 Ramadhan"
                    }
                    return isEN ? "H-\(ramadanInfo.daysUntil) to Ramadan" : "H-\(ramadanInfo.daysUntil) Menuju Ramadhan"
                }()

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        QuranHilalHorizonIcon(size: 20, color: isH2Window ? t.softGold : t.accent)
                            .frame(width: 36, height: 36)
                            .background((isH2Window ? t.softGold : t.accent).opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(isH2Window ? badgeText : (isEN ? "1st of Ramadan Schedule" : "Jadwal Awal 1 Ramadhan"))
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(t.primaryInk)
                            Text(
                                isH2Window
                                    ? (isEN ? "Choose which date your fasting begins · \(dateText)" : "Tentukan ikut mulai puasa kapan · \(dateText)")
                                    : "\(dateText) · \(store.hijriMethod.shortTitle(for: store.language))"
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
                            Text(isEN ? "Set Date" : "Atur")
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

            HStack(spacing: 9) {
                fastingStatTile(value: "\(monthCount)", label: isEN ? "This Month" : "Bulan Ini", tint: t.accent, tokens: t)
                fastingStatTile(value: "\(store.fastedDateKeys.count)", label: isEN ? "Total Logged" : "Total Puasa", tint: t.primaryInk, tokens: t)
                fastingStatTile(value: "\(qadhaRemaining)", label: isEN ? "Qadha Left" : "Sisa Qadha", tint: qadhaRemaining > 0 ? t.softGold : t.accent, tokens: t)
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text(todayCtx?.label ?? (isEN ? "Today's Fast" : "Puasa Hari Ini"))
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(forbiddenToday ? Color.orange : t.primaryInk)
                        Text(
                            forbiddenToday
                                ? (isEN ? "Fasting prohibited on Eid / Tashriq" : "Diharamkan puasa di hari raya / tasyrik")
                                : (fastedToday
                                    ? (isEN ? "Logged as fasting today" : "Tercatat berpuasa hari ini")
                                    : (isEN ? "Tap any day this week to log your fast" : "Ketuk hari di minggu ini untuk mencatat puasa"))
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                    }

                    Spacer(minLength: 6)

                    if !forbiddenToday {
                        Button {
                            withAnimation(QuranLiquidSpring.morph) {
                                store.toggleFastLogged(for: now)
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: fastedToday ? "checkmark.circle.fill" : "plus.circle.fill")
                                    .font(.system(size: 13, weight: .semibold))
                                Text(fastedToday ? (isEN ? "Fasting" : "Puasa") : (isEN ? "Log Today" : "Catat"))
                                    .font(.system(size: 12.5, weight: .semibold))
                            }
                            .foregroundStyle(fastedToday ? t.primaryButtonLabel : t.accent)
                            .padding(.horizontal, 13)
                            .frame(height: 34)
                            .background(fastedToday ? t.accent : t.accent.opacity(0.13), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().overlay(t.hairline)

                HStack(spacing: 6) {
                    ForEach(weekDays, id: \.self) { day in
                        let cal = Calendar.current
                        let isToday = cal.isDate(day, inSameDayAs: now)
                        let logged = store.isDateFasted(day)
                        let ctx = store.islamicDayContext(for: day)
                        let isSunnah = (ctx?.isSunnahFast == true && ctx?.isFastingForbidden != true)
                        let isForbidden = (ctx?.isFastingForbidden == true)

                        Button {
                            guard !isForbidden else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.toggleFastLogged(for: day)
                            }
                        } label: {
                            VStack(spacing: 5.5) {
                                Text(shortWeekdaySymbol(for: day, isEN: isEN))
                                    .font(.system(size: 10.5, weight: isToday ? .bold : .semibold))
                                    .foregroundStyle(isToday ? t.accent : t.secondaryInk)

                                ZStack {
                                    Circle()
                                        .fill(logged ? t.accent : (isToday ? t.accent.opacity(0.13) : t.insetSurface))
                                        .frame(width: 35, height: 35)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(isToday && !logged ? t.accent : Color.clear, lineWidth: 1.2)
                                        )

                                    if logged {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(t.primaryButtonLabel)
                                    } else {
                                        Text("\(cal.component(.day, from: day))")
                                            .font(.system(size: 12.5, weight: isToday ? .bold : .medium).monospacedDigit())
                                            .foregroundStyle(isForbidden ? t.secondaryInk.opacity(0.4) : t.primaryInk)
                                    }
                                }

                                Circle()
                                    .fill(isSunnah ? t.softGold : Color.clear)
                                    .frame(width: 4.5, height: 4.5)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                        .disabled(isForbidden)
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            VStack(alignment: .leading, spacing: 8) {
                Text(isEN ? "Upcoming Sunnah Fasts" : "Jadwal Puasa Sunnah Terdekat")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)
                    .padding(.leading, 4)

                VStack(spacing: 0) {
                    ForEach(Array(upcoming.enumerated()), id: \.offset) { idx, item in
                        let isLogged = store.isDateFasted(item.date)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.toggleFastLogged(for: item.date)
                            }
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.reason)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)
                                    Text("\(item.gregorianLabel) · \(store.hijriDateString(date: item.date))")
                                        .font(.system(size: 11.5).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk)
                                }

                                Spacer()

                                Image(systemName: isLogged ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 19, weight: .medium))
                                    .foregroundStyle(isLogged ? t.accent : t.secondaryInk.opacity(0.45))
                            }
                            .padding(.horizontal, 15)
                            .padding(.vertical, 12.5)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if idx < upcoming.count - 1 {
                            Divider().overlay(t.hairline).padding(.horizontal, 15)
                        }
                    }
                }
                .quranEditorialSurface(cornerRadius: 18)
            }
        }
    }

    private func qadhaTrackerSection(tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let target = store.qadhaTargetDays
        let done = min(max(0, store.qadhaCompletedDays), max(target, store.qadhaCompletedDays))
        let remaining = max(0, target - done)
        let frac = target > 0 ? min(1.0, Double(done) / Double(target)) : 0.0
        let loggedHistory = recentLoggedFastDates(limit: 12)

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text(isEN ? "Qadha Fasting Tracker" : "Catatan Hutang Puasa (Qadha)")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text(
                            target == 0
                                ? (isEN ? "Set target days if you have Qadha fasts" : "Atur jumlah hari bila memiliki qadha puasa")
                                : (remaining == 0
                                    ? (isEN ? "All Qadha fasts completed" : "Alhamdulillah seluruh qadha selesai")
                                    : (isEN ? "\(remaining) days remaining" : "Sisa \(remaining) hari lagi"))
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    Text("\(done)/\(target)")
                        .font(.system(size: 19, weight: .bold).monospacedDigit())
                        .foregroundStyle(t.accent)
                        .contentTransition(.numericText())
                }

                if target > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(t.accent)
                                .frame(width: max(done > 0 ? 8 : 0, geo.size.width * frac))
                                .animation(QuranLiquidSpring.morph, value: frac)
                        }
                    }
                    .frame(height: 5.5)
                }

                Divider().overlay(t.hairline)

                liquidCounterRow(
                    title: isEN ? "Total Qadha Target" : "Target Qadha",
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

                liquidCounterRow(
                    title: isEN ? "Completed Qadha" : "Qadha Selesai",
                    value: store.qadhaCompletedDays,
                    tokens: t,
                    onDec: {
                        guard store.qadhaCompletedDays > 0 else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.qadhaCompletedDays -= 1
                        }
                    },
                    onInc: {
                        guard store.qadhaCompletedDays < max(60, store.qadhaTargetDays) else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.qadhaCompletedDays += 1
                            if store.qadhaTargetDays < store.qadhaCompletedDays {
                                store.qadhaTargetDays = store.qadhaCompletedDays
                            }
                        }
                    }
                )
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            if !loggedHistory.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(isEN ? "Logged Fasting History" : "Riwayat Hari Puasa")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                        Spacer()
                        Text("\(store.fastedDateKeys.count) \(isEN ? "days" : "hari")")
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

    private func ramadanThirtyDayGrid(tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 7), count: 6)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(isEN ? "Fasted (\(store.ramadanFastedDays.count)/30)" : "Puasa (\(store.ramadanFastedDays.count)/30)")
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Spacer()
                Text(isEN ? "Hold: Tarawih (\(store.ramadanTarawihDays.count))" : "Tahan: Tarawih (\(store.ramadanTarawihDays.count))")
                    .font(.system(size: 11.5).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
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
                            Label(isEN ? "Fasted" : "Puasa", systemImage: "checkmark.circle")
                        }
                        Button {
                            if tarawih { store.ramadanTarawihDays.remove(day) } else { store.ramadanTarawihDays.insert(day) }
                        } label: {
                            Label("Tarawih", systemImage: "moon.stars")
                        }
                    }
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)
    }

    private func ramadanJuzGrid(tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 7), count: 6)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(isEN ? "Completed \(store.ramadanCompletedJuz.count) / 30 Juz" : "Selesai \(store.ramadanCompletedJuz.count) / 30 Juz")
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Spacer()
                Text(isEN ? "Tap mark · Hold open" : "Ketuk tandai · Tahan buka")
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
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
                            Label(isEN ? "Open Juz \(juz)" : "Buka Juz \(juz)", systemImage: "book")
                        }
                        Button {
                            if done { store.ramadanCompletedJuz.remove(juz) } else { store.ramadanCompletedJuz.insert(juz) }
                        } label: {
                            Label(done ? (isEN ? "Unread" : "Belum") : (isEN ? "Completed" : "Selesai"), systemImage: "checkmark")
                        }
                    }
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)
    }

    private func ramadanDuasSection(tokens t: QuranThemeTokens, inRamadan: Bool, isEN: Bool) -> some View {
        let items = inRamadan
            ? QuranDailyMuslimLibrary.ramadanDuas
            : QuranDailyMuslimLibrary.ramadanDuas.filter { $0.id == "ramadan-iftar" }

        return VStack(spacing: 12) {
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 10) {
                    Text(isEN ? item.titleEN : item.titleID)
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)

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

                    Text(isEN ? item.translationEN : item.translationID)
                        .font(.system(size: 13.5))
                        .foregroundStyle(t.secondaryInk)
                        .lineSpacing(3.6)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(isEN ? item.sourceEN : item.sourceID)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.75))
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 20)
            }
        }
    }

    // MARK: - Helpers & Header

    private func fastingStatTile(value: String, label: String, tint: Color, tokens t: QuranThemeTokens) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 19, weight: .bold).monospacedDigit())
                .foregroundStyle(tint)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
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

    private func shortWeekdaySymbol(for date: Date, isEN: Bool) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
        f.dateFormat = "EEEEE"
        return f.string(from: date).uppercased()
    }

    private func upcomingSunnahDates(from start: Date, limit: Int) -> [(date: Date, gregorianLabel: String, reason: String)] {
        let cal = Calendar.current
        let f = DateFormatter()
        f.locale = Locale(identifier: store.language == .english ? "en_US" : "id_ID")
        f.dateFormat = "EEE, d MMM"

        var found: [(Date, String, String)] = []
        for offset in 1...28 {
            guard let d = cal.date(byAdding: .day, value: offset, to: start) else { continue }
            if let ctx = store.islamicDayContext(for: d), ctx.isSunnahFast && !ctx.isFastingForbidden {
                found.append((d, f.string(from: d), ctx.label))
                if found.count >= limit { break }
            }
        }
        return found
    }

    private func recentLoggedFastDates(limit: Int) -> [(key: String, date: Date, gregorianText: String, hijriText: String)] {
        let parser = DateFormatter()
        parser.dateFormat = "yyyy-MM-dd"
        let display = DateFormatter()
        display.locale = Locale(identifier: store.language == .english ? "en_US" : "id_ID")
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

    private func topHeaderBar(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let titleText: String = {
            if activeSection == .fasting {
                if store.isHijriRamadan() {
                    return isEN ? "Ramadan & Fasting" : "Ramadhan & Puasa"
                }
                return isEN ? "Fasting & Qadha" : "Puasa & Qadha"
            }
            return isEN ? "Prayer Times" : "Waktu Sholat"
        }()

        return prayerGlassHeaderContainer {
            HStack(spacing: 8) {
                QuranHeaderOrb(glyph: .backArrow, size: 40, iconSize: 15, accessibilityTitle: "Back") {
                    QuranHaptics.light()
                    dismiss()
                }

                Text(titleText)
                    .id("prayer-header-title-\(activeSection.rawValue)")
                    .font(.system(size: 15.5, weight: .semibold))
                    .tracking(-0.15)
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)
                    .transition(.blurReplace)
                    .padding(.horizontal, 16)
                    .frame(height: 40)
                    .quranGlassCapsule(interactive: false)
                    .animation(QuranLiquidSpring.islandMorph, value: activeSection)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    qiblaService.requestGPSForPrayerTimes { city in
                        store.prayerCityPresetID = PrayerCityPreset.gpsID
                        store.showToast(isEN ? "Location set to \(city)" : "Lokasi disetel ke \(city)")
                    }
                } label: {
                    Group {
                        if qiblaService.isLocatingGPS {
                            ProgressView().controlSize(.mini).tint(t.accent)
                        } else {
                            Image(systemName: store.prayerCityPresetID == PrayerCityPreset.gpsID ? "location.fill" : "location")
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(store.prayerCityPresetID == PrayerCityPreset.gpsID ? t.accent : t.primaryInk)
                        }
                    }
                    .frame(width: 40, height: 40)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("GPS")
            }
        }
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
