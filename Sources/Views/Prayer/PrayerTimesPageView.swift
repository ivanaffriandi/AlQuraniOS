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
                        // Top Liquid Glass Switcher: [ Prayer Times | Fasting & Qadha ] (Strictly Separated Content Inside Each!)
                        QuranSegmentedPillTrack {
                            ForEach(PageSection.allCases) { sec in
                                let selected = (activeSection == sec)
                                let title: String = {
                                    switch sec {
                                    case .prayer:
                                        return L.m(
                                            lang,
                                            en: "Prayer Times",
                                            id: "Waktu Sholat",
                                            nl: "Gebedstijden",
                                            fr: "Heures de prière",
                                            de: "Gebetszeiten",
                                            zh: "礼拜时间",
                                            ja: "礼拝時間"
                                        )
                                    case .fasting:
                                        return inRamadan
                                            ? L.m(
                                                lang,
                                                en: "Ramadan & Fasting",
                                                id: "Ramadhan & Puasa",
                                                nl: "Ramadan & Vasten",
                                                fr: "Ramadan & Jeûne",
                                                de: "Ramadan & Fasten",
                                                zh: "斋月与斋戒",
                                                ja: "ラマダンと断食"
                                            )
                                            : L.m(
                                                lang,
                                                en: "Fasting & Qadha",
                                                id: "Puasa & Qadha",
                                                nl: "Vasten & Qadha",
                                                fr: "Jeûne & Qadha",
                                                de: "Fasten & Qadha",
                                                zh: "斋戒与补斋",
                                                ja: "断食とカダー"
                                            )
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
                    .padding(.top, 60)
                    .padding(.bottom, max(68, QuranDeviceMetrics.rawBottomInset + 40))
                    .quranAdaptiveCanvasColumn()
                }
                .ignoresSafeArea(edges: .bottom)
                .quranStatusBarScrollBlur()
            }

            // Floating Top Native iOS 26 / 27 Liquid Glass Header
            topHeaderBar(tokens: t, lang: lang)
                .padding(.horizontal, 18)
                .padding(.top, 6)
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
        // 1. Live Solar Countdown Hero Card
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
                        Text(
                            L.m(
                                lang,
                                en: "After-Prayer",
                                id: "Wirid Sholat",
                                nl: "Na het gebed",
                                fr: "Après la prière",
                                de: "Nach dem Gebet",
                                zh: "拜后赞词",
                                ja: "礼拝後のズィクル"
                            )
                        )
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                        Text(
                            L.m(
                                lang,
                                en: "Adhkar & Du'a",
                                id: "Dzikir & Doa",
                                nl: "Adhkar & Du'a",
                                fr: "Adhkar & Du'a",
                                de: "Adhkar & Du'a",
                                zh: "赞词与祈祷",
                                ja: "ズィクルとドゥアー"
                            )
                        )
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

    // MARK: - Section 2: Full-Page Fasting, Sunnah Week Log, Qadha & Ramadan Companion (Zero Drawer!)

    @ViewBuilder
    private func fastingSectionContent(
        now: Date,
        snap: PrayerSnapshot,
        inRamadan: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        // 1. Live Sahur (Imsak / Fajr) & Iftar (Maghrib) Hero Card
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                fastingTimeColumn(
                    label: L.m(lang, en: "Imsak", id: "Imsak", nl: "Imsak", fr: "Imsak", de: "Imsak", zh: "封斋前", ja: "イムサーク"),
                    time: snap.formattedTime(snap.imsakTime),
                    highlight: false,
                    tokens: t
                )
                Divider().frame(height: 30).overlay(t.hairline)
                fastingTimeColumn(label: PrayerKind.fajr.title(for: lang), time: snap.formattedTime(snap.fajrTime), highlight: false, tokens: t)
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
                    highlight: true,
                    tokens: t
                )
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
                        Text(
                            L.m(
                                lang,
                                en: "Daytime Fast",
                                id: "Waktu Puasa",
                                nl: "Vastentijd",
                                fr: "Temps de jeûne",
                                de: "Fastenzeit",
                                zh: "斋戒时段",
                                ja: "断食時間"
                            )
                        )
                            .font(.system(size: 11.5, weight: .medium))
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
                        case .main:
                            return L.m(lang, en: "30-Day Log", id: "30 Hari", nl: "30 Dagen", fr: "30 Jours", de: "30 Tage", zh: "30天记录", ja: "30日記録")
                        case .secondary:
                            return L.m(lang, en: "30 Juz", id: "30 Juz", nl: "30 Juz", fr: "30 Juz", de: "30 Juz", zh: "30卷", ja: "30ジュズ")
                        case .duas:
                            return L.m(lang, en: "Du'as", id: "Doa", nl: "Du'a's", fr: "Douas", de: "Bittgebete", zh: "祈祷词", ja: "ドゥアー")
                        }
                    } else {
                        switch item {
                        case .main:
                            return L.m(lang, en: "Sunnah & Week", id: "Sunnah & Minggu", nl: "Sunnah & Week", fr: "Sunnah & Semaine", de: "Sunnah & Woche", zh: "圣行与本周", ja: "スンナと今週")
                        case .secondary:
                            return L.m(lang, en: "Qadha & History", id: "Qadha & Riwayat", nl: "Qadha & Historie", fr: "Qadha & Historique", de: "Qadha & Verlauf", zh: "补斋与记录", ja: "カダーと履歴")
                        case .duas:
                            return L.m(lang, en: "Iftar Du'a", id: "Doa Buka", nl: "Iftar Du'a", fr: "Doua d'Iftar", de: "Iftar-Du'a", zh: "开斋祈祷", ja: "イフタールの祈り")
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

            HStack(spacing: 9) {
                fastingStatTile(
                    value: "\(monthCount)",
                    label: L.m(lang, en: "This Month", id: "Bulan Ini", nl: "Deze maand", fr: "Ce mois-ci", de: "Diesen Monat", zh: "本月", ja: "今月"),
                    tint: t.accent,
                    tokens: t
                )
                fastingStatTile(
                    value: "\(store.fastedDateKeys.count)",
                    label: L.m(lang, en: "Total Logged", id: "Total Puasa", nl: "Totaal gelogd", fr: "Total noté", de: "Gesamt erfasst", zh: "累计斋戒", ja: "累計断食"),
                    tint: t.primaryInk,
                    tokens: t
                )
                fastingStatTile(
                    value: "\(qadhaRemaining)",
                    label: L.m(lang, en: "Qadha Left", id: "Sisa Qadha", nl: "Resterend Qadha", fr: "Qadha restant", de: "Offene Qadha", zh: "剩余补斋", ja: "残りカダー"),
                    tint: qadhaRemaining > 0 ? t.softGold : t.accent,
                    tokens: t
                )
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text(
                            todayCtx?.label
                                ?? L.m(lang, en: "Today's Fast", id: "Puasa Hari Ini", nl: "Vasten vandaag", fr: "Jeûne d'aujourd'hui", de: "Heutiges Fasten", zh: "今日斋戒", ja: "今日の断食")
                        )
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(forbiddenToday ? Color.orange : t.primaryInk)
                        Text(
                            forbiddenToday
                                ? L.m(
                                    lang,
                                    en: "Fasting prohibited on Eid / Tashriq",
                                    id: "Diharamkan puasa di hari raya / tasyrik",
                                    nl: "Vasten verboden op Eid / Tashriq",
                                    fr: "Jeûne interdit les jours de l'Aïd / Tachriq",
                                    de: "Fasten an Eid / Taschriq untersagt",
                                    zh: "节日与晒肉日禁止斋戒",
                                    ja: "イード・タシュリークの日の断食は禁じられています"
                                )
                                : (fastedToday
                                    ? L.m(
                                        lang,
                                        en: "Logged as fasting today",
                                        id: "Tercatat berpuasa hari ini",
                                        nl: "Vandaag als vastend gelogd",
                                        fr: "Jeûne enregistré aujourd'hui",
                                        de: "Heute als fastend erfasst",
                                        zh: "今日已记录斋戒",
                                        ja: "今日の断食を記録済み"
                                    )
                                    : L.m(
                                        lang,
                                        en: "Tap any day this week to log your fast",
                                        id: "Ketuk hari di minggu ini untuk mencatat puasa",
                                        nl: "Tik op een dag deze week om je vasten te loggen",
                                        fr: "Touchez un jour de la semaine pour noter votre jeûne",
                                        de: "Tippe auf einen Tag dieser Woche, um dein Fasten zu erfassen",
                                        zh: "轻点本周任意日期以记录斋戒",
                                        ja: "今週の日付をタップして断食を記録"
                                    ))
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
                                Text(
                                    fastedToday
                                        ? L.m(lang, en: "Fasting", id: "Puasa", nl: "Vastend", fr: "En jeûne", de: "Fastend", zh: "斋戒中", ja: "断食中")
                                        : L.m(lang, en: "Log Today", id: "Catat", nl: "Log vandaag", fr: "Noter", de: "Erfassen", zh: "记录今日", ja: "今日を記録")
                                )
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
                                Text(shortWeekdaySymbol(for: day, lang: lang))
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
                Text(
                    L.m(
                        lang,
                        en: "Upcoming Sunnah Fasts",
                        id: "Jadwal Puasa Sunnah Terdekat",
                        nl: "Aankomende Sunnah-vastendagen",
                        fr: "Prochains jeûnes Sunnah",
                        de: "Kommende Sunnah-Fastentage",
                        zh: "近期圣行斋",
                        ja: "今後のスンナ断食日"
                    )
                )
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

    private func qadhaTrackerSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let target = store.qadhaTargetDays
        let done = min(max(0, store.qadhaCompletedDays), max(target, store.qadhaCompletedDays))
        let remaining = max(0, target - done)
        let frac = target > 0 ? min(1.0, Double(done) / Double(target)) : 0.0
        let loggedHistory = recentLoggedFastDates(limit: 12)

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text(
                            L.m(
                                lang,
                                en: "Qadha Fasting Tracker",
                                id: "Catatan Hutang Puasa (Qadha)",
                                nl: "Qadha-vastentracker",
                                fr: "Suivi des jeûnes Qadha",
                                de: "Qadha-Fastentracker",
                                zh: "补斋（Qadha）追踪",
                                ja: "カダー（補填断食）管理"
                            )
                        )
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text(
                            target == 0
                                ? L.m(
                                    lang,
                                    en: "Set target days if you have Qadha fasts",
                                    id: "Atur jumlah hari bila memiliki qadha puasa",
                                    nl: "Stel het aantal in te halen vastendagen in",
                                    fr: "Définissez le nombre de jours de Qadha à rattraper",
                                    de: "Lege die Anzahl nachzuholender Fastentage fest",
                                    zh: "如有需补斋天数，请设置目标",
                                    ja: "補填するカダー断食の日数を設定してください"
                                )
                                : (remaining == 0
                                    ? L.m(
                                        lang,
                                        en: "All Qadha fasts completed",
                                        id: "Alhamdulillah seluruh qadha selesai",
                                        nl: "Alle Qadha-vastendagen voltooid",
                                        fr: "Tous les jeûnes Qadha sont complétés",
                                        de: "Alle Qadha-Fastentage abgeschlossen",
                                        zh: "全部补斋已完成",
                                        ja: "すべてのカダー断食が完了しました"
                                    )
                                    : L.m(
                                        lang,
                                        en: "\(remaining) days remaining",
                                        id: "Sisa \(remaining) hari lagi",
                                        nl: "Nog \(remaining) dagen over",
                                        fr: "\(remaining) jours restants",
                                        de: "Noch \(remaining) Tage übrig",
                                        zh: "剩余 \(remaining) 天",
                                        ja: "残り\(remaining)日"
                                    ))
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
                    title: L.m(
                        lang,
                        en: "Total Qadha Target",
                        id: "Target Qadha",
                        nl: "Totaal Qadha-doel",
                        fr: "Objectif total Qadha",
                        de: "Gesamtes Qadha-Ziel",
                        zh: "补斋总目标",
                        ja: "カダー目標日数"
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

                liquidCounterRow(
                    title: L.m(
                        lang,
                        en: "Completed Qadha",
                        id: "Qadha Selesai",
                        nl: "Voltooide Qadha",
                        fr: "Qadha complétés",
                        de: "Abgeschlossene Qadha",
                        zh: "已补斋天数",
                        ja: "完了したカダー"
                    ),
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
                Text(
                    L.m(
                        lang,
                        en: "Hold: Tarawih (\(store.ramadanTarawihDays.count))",
                        id: "Tahan: Tarawih (\(store.ramadanTarawihDays.count))",
                        nl: "Ingedrukt: Tarawih (\(store.ramadanTarawihDays.count))",
                        fr: "Maintenir : Tarawih (\(store.ramadanTarawihDays.count))",
                        de: "Halten: Tarawih (\(store.ramadanTarawihDays.count))",
                        zh: "长按：泰拉威 (\(store.ramadanTarawihDays.count))",
                        ja: "長押し: タラーウィーフ (\(store.ramadanTarawihDays.count))"
                    )
                )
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
                Text(
                    L.m(
                        lang,
                        en: "Tap mark · Hold open",
                        id: "Ketuk tandai · Tahan buka",
                        nl: "Tik markeer · Houd vast open",
                        fr: "Toucher marquer · Maintenir ouvrir",
                        de: "Tippen markieren · Halten öffnen",
                        zh: "轻点标记 · 长按打开",
                        ja: "タップで記録 · 長押しで開く"
                    )
                )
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

    private func ramadanDuasSection(tokens t: QuranThemeTokens, inRamadan: Bool, lang: AppLanguage) -> some View {
        let items = inRamadan
            ? QuranDailyMuslimLibrary.ramadanDuas
            : QuranDailyMuslimLibrary.ramadanDuas.filter { $0.id == "ramadan-iftar" }

        return VStack(spacing: 12) {
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 10) {
                    Text(item.title(for: lang))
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

                    Text(item.translation(for: lang))
                        .font(.system(size: 13.5))
                        .foregroundStyle(t.secondaryInk)
                        .lineSpacing(3.6)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(item.source(for: lang))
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

    private func shortWeekdaySymbol(for date: Date, lang: AppLanguage) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: lang.localeIdentifier)
        f.dateFormat = "EEEEE"
        return f.string(from: date).uppercased()
    }

    private func upcomingSunnahDates(from start: Date, limit: Int) -> [(date: Date, gregorianLabel: String, reason: String)] {
        let cal = Calendar.current
        let f = DateFormatter()
        f.locale = Locale(identifier: store.language.localeIdentifier)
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

    private func topHeaderBar(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let titleText: String = {
            if activeSection == .fasting {
                if store.isHijriRamadan() {
                    return L.m(
                        lang,
                        en: "Ramadan & Fasting",
                        id: "Ramadhan & Puasa",
                        nl: "Ramadan & Vasten",
                        fr: "Ramadan & Jeûne",
                        de: "Ramadan & Fasten",
                        zh: "斋月与斋戒",
                        ja: "ラマダンと断食"
                    )
                }
                return L.m(
                    lang,
                    en: "Fasting & Qadha",
                    id: "Puasa & Qadha",
                    nl: "Vasten & Qadha",
                    fr: "Jeûne & Qadha",
                    de: "Fasten & Qadha",
                    zh: "斋戒与补斋",
                    ja: "断食とカダー"
                )
            }
            return L.m(
                lang,
                en: "Prayer Times",
                id: "Waktu Sholat",
                nl: "Gebedstijden",
                fr: "Heures de prière",
                de: "Gebetszeiten",
                zh: "礼拜时间",
                ja: "礼拝時間"
            )
        }()

        return prayerGlassHeaderContainer {
            HStack(spacing: 8) {
                QuranHeaderOrb(glyph: .backArrow, size: 40, iconSize: 15, accessibilityTitle: L.back(lang)) {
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
                        store.showToast(
                            L.m(
                                lang,
                                en: "Location set to \(city)",
                                id: "Lokasi disetel ke \(city)",
                                nl: "Locatie ingesteld op \(city)",
                                fr: "Position définie sur \(city)",
                                de: "Standort auf \(city) gesetzt",
                                zh: "位置已设为 \(city)",
                                ja: "現在地を\(city)に設定しました"
                            )
                        )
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
