import SwiftUI

// MARK: - Clean Native iOS 26 / 27 Calendar & Personal Agenda (Navbar Tab 2 — Zero Worship/Notes Duplication!)

struct QuranAgendaView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Namespace private var agendaPillNamespace
    @Namespace private var agendaIslandMorphNS
    @Namespace private var agendaSearchMorphNS
    @Namespace private var upcomingFilterNS

    private enum UpcomingLandmarkFilter: String, CaseIterable, Identifiable {
        case all
        case major
        case fasting

        var id: String { rawValue }

        func title(for lang: AppLanguage) -> String {
            switch self {
            case .all:
                return L.m(lang, en: "All", id: "Semua", nl: "Alles", fr: "Tout", de: "Alle", zh: "全部", ja: "すべて")
            case .major:
                return L.m(lang, en: "Major", id: "Hari Besar", nl: "Belangrijk", fr: "Majeurs", de: "Festtage", zh: "重要节日", ja: "主要日")
            case .fasting:
                return L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒日", ja: "断食日")
            }
        }
    }

    @State private var isMonthExpanded: Bool = false
    @State private var isAgendaSlimPill: Bool = false
    @State private var lastScrollBand: Int = 0
    @State private var displayedMonthOffset: Int = 0
    @State private var calendarSlideForward: Bool = true
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var newTaskTitle: String = ""
    @State private var isAddingReminder: Bool = false
    @State private var showAgendaSearch: Bool = false
    @State private var agendaSearchQuery: String = ""
    @State private var upcomingFilter: UpcomingLandmarkFilter = .all
    @State private var calendarDragY: CGFloat = 0
    @State private var isDraggingCalendarHandle: Bool = false
    @State private var passedDragMidpoint: Bool = false
    @State private var measuredCompactHeight: CGFloat = 60
    @State private var measuredExpandedHeight: CGFloat = 290
    @FocusState private var isTaskInputFocused: Bool
    @FocusState private var isAgendaSearchFocused: Bool

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var baseMonthDate: Date {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: Date())
        let firstOfCurrent = cal.date(from: comps) ?? Date()
        return cal.date(byAdding: .month, value: displayedMonthOffset, to: firstOfCurrent) ?? Date()
    }

    private var headerReferenceDate: Date {
        isMonthExpanded ? baseMonthDate : selectedDate
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        NavigationStack(path: $store.agendaNavigationPath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                ScrollViewReader { agendaScrollProxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            Color.clear
                                .frame(height: 68)
                                .id("agenda-root-top")

                            if showAgendaSearch {
                                agendaSearchWorkspace(tokens: t, lang: lang)
                                    .padding(.horizontal, 18)
                                    .quranSmartBottomClearance(hasNavbar: true)
                                    .quranAdaptiveCanvasColumn()
                                    .transition(.opacity.combined(with: .offset(y: 6)))
                            } else {
                                VStack(alignment: .leading, spacing: 18) {
                                    if store.shouldShowRamadanStartReminder(),
                                       let ramadanInfo = store.upcomingRamadanStartInfo() {
                                        Button {
                                            QuranHaptics.selection()
                                            store.showHilalSettingsSheet = true
                                        } label: {
                                            HStack(spacing: 10) {
                                                QuranHilalHorizonIcon(size: 18, color: t.softGold)
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(
                                                        ramadanInfo.daysUntil <= 0
                                                            ? L.m(
                                                                lang,
                                                                en: "Set 1st of Ramadan Date",
                                                                id: "Atur Tanggal 1 Ramadhan",
                                                                nl: "Stel 1 Ramadan in",
                                                                fr: "Régler le 1er Ramadan",
                                                                de: "1. Ramadan festlegen",
                                                                zh: "设置斋月首日",
                                                                ja: "ラマダン初日を設定"
                                                            )
                                                            : L.m(
                                                                lang,
                                                                en: "H-\(ramadanInfo.daysUntil) to Ramadan · Set Fasting Start",
                                                                id: "H-\(ramadanInfo.daysUntil) Menuju Ramadhan · Atur Mulai Puasa",
                                                                nl: "Nog \(ramadanInfo.daysUntil)d tot Ramadan · Stel start in",
                                                                fr: "J-\(ramadanInfo.daysUntil) avant Ramadan · Régler le début",
                                                                de: "Noch \(ramadanInfo.daysUntil)T bis Ramadan · Start festlegen",
                                                                zh: "距斋月 \(ramadanInfo.daysUntil) 天 · 设置开斋日期",
                                                                ja: "ラマダンまであと\(ramadanInfo.daysUntil)日 · 開始日を設定"
                                                            )
                                                    )
                                                    .font(.system(size: 13, weight: .bold))
                                                    .foregroundStyle(t.primaryInk)
                                                    Text(
                                                        L.m(
                                                            lang,
                                                            en: "Choose which date your Ramadan fasting begins",
                                                            id: "Pilih tanggal kapan kamu mulai puasa 1 Ramadhan",
                                                            nl: "Kies op welke datum jouw Ramadan-vasten begint",
                                                            fr: "Choisissez la date de début de votre jeûne du Ramadan",
                                                            de: "Wähle das Datum, an dem dein Ramadan-Fasten beginnt",
                                                            zh: "选择您开始斋月斋戒的日期",
                                                            ja: "ラマダンの断食を開始する日を選択してください"
                                                        )
                                                    )
                                                        .font(.system(size: 11.5))
                                                        .foregroundStyle(t.secondaryInk)
                                                }
                                                Spacer()
                                                Text(L.m(lang, en: "Set", id: "Atur", nl: "Stel in", fr: "Régler", de: "Festlegen", zh: "设置", ja: "設定"))
                                                    .font(.system(size: 12, weight: .semibold))
                                                    .foregroundStyle(t.primaryButtonLabel)
                                                    .padding(.horizontal, 12)
                                                    .frame(height: 28)
                                                    .background(t.accent, in: Capsule())
                                            }
                                            .padding(13)
                                            .quranEditorialSurface(cornerRadius: 17)
                                        }
                                        .buttonStyle(.plain)
                                    }

                                    // 1. Weekly-Default Expandable Dual Hijri-Gregorian Calendar
                                    expandableCalendarCard(tokens: t, lang: lang)

                                    // 2. Focused Selected-Day Event & Personal Reminders (With Quick-Add Chips & Fast Check-In)
                                    selectedDayAgendaSection(tokens: t, lang: lang)

                                    // 3. Upcoming Islamic Landmarks (With Filter & 1-Tap Pin to Agenda)
                                    upcomingEventsSection(tokens: t, lang: lang)
                                }
                                .padding(.horizontal, 18)
                                .quranSmartBottomClearance(hasNavbar: true)
                                .quranAdaptiveCanvasColumn()
                            }
                        }
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onReceive(NotificationCenter.default.publisher(for: .quranActiveTabReselected)) { note in
                        guard (note.userInfo?["index"] as? Int) == 1,
                              store.agendaNavigationPath.isEmpty else { return }
                        QuranHaptics.selection()
                        lastScrollBand = 0
                        withAnimation(QuranLiquidSpring.viscous) {
                            isAgendaSlimPill = false
                            agendaScrollProxy.scrollTo("agenda-root-top", anchor: .top)
                        }
                    }
                    .onScrollGeometryChange(for: Int.self) { geo in
                    let y = max(0, geo.contentOffset.y + geo.contentInsets.top)
                    let maxOffset = max(1, geo.contentSize.height - geo.containerSize.height)
                    let clamped = min(y, maxOffset)
                    return Int((clamped / 16.0).rounded(.down))
                } action: { _, nextBand in
                    let delta = nextBand - lastScrollBand
                    guard delta != 0 else { return }
                    lastScrollBand = nextBand

                    if nextBand <= 2 {
                        if isAgendaSlimPill {
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                isAgendaSlimPill = false
                            }
                        }
                    } else if delta >= 1 && nextBand >= 3 && !isAgendaSlimPill {
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isAgendaSlimPill = true
                        }
                    } else if delta <= -2 && isAgendaSlimPill {
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isAgendaSlimPill = false
                        }
                    }
                }
                .quranStatusBarScrollBlur(syncsRootTabBar: true)
                }

                headerBar(tokens: t, lang: lang)
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .quranAdaptiveCanvasColumn()
                    .zIndex(20)
            }
            .quranRootTabBarVisibility()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HomeRoute.self) { route in
                QuranSharedHomeRouteDestination(route: route)
            }
            .onChange(of: store.agendaNavigationPath) { _, newPath in
                if store.selectedTab == .search {
                    QuranTabBarAnimator.syncStoreSubscreenState(!newPath.isEmpty, animated: true)
                }
            }
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab != .search {
                isTaskInputFocused = false
                isAgendaSearchFocused = false
                if newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    isAddingReminder = false
                }
            }
        }
        .onChange(of: isTaskInputFocused) { _, focused in
            if !focused && newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                withAnimation(QuranLiquidSpring.morph) {
                    isAddingReminder = false
                }
            }
        }
    }

    private var visibleHijriSpanText: String {
        let cal = Calendar.current
        if isMonthExpanded {
            let comps = cal.dateComponents([.year, .month], from: baseMonthDate)
            let firstDay = cal.date(from: comps) ?? baseMonthDate
            let count = cal.range(of: .day, in: .month, for: firstDay)?.count ?? 30
            let lastDay = cal.date(byAdding: .day, value: max(0, count - 1), to: firstDay) ?? firstDay
            return store.hijriSpanString(from: firstDay, to: lastDay)
        } else {
            let weekDays = buildWeekDates(containing: selectedDate)
            let firstDay = weekDays.first ?? selectedDate
            let lastDay = weekDays.last ?? selectedDate
            return store.hijriSpanString(from: firstDay, to: lastDay)
        }
    }

    private var visibleSpanTouchesRamadan: Bool {
        let cal = Calendar.current
        if isMonthExpanded {
            let comps = cal.dateComponents([.year, .month], from: baseMonthDate)
            let firstDay = cal.date(from: comps) ?? baseMonthDate
            let count = cal.range(of: .day, in: .month, for: firstDay)?.count ?? 30
            let lastDay = cal.date(byAdding: .day, value: max(0, count - 1), to: firstDay) ?? firstDay
            return store.isHijriRamadan(date: firstDay) || store.isHijriRamadan(date: lastDay)
        }
        return store.isHijriRamadan(date: selectedDate)
    }

    // MARK: - Morphing Native iOS 26 / 27 Liquid Glass Header (Transforms & Minimizes on Scroll Like Prayer Pill!)

    @ViewBuilder
    private func agendaTopGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    private func compactGregorianSlimText(lang: AppLanguage) -> String {
        if isMonthExpanded {
            return Self.formatter(format: "MMM yyyy", lang: lang).string(from: baseMonthDate)
        }
        return Self.formatter(format: "d MMM yyyy", lang: lang).string(from: selectedDate)
    }

    private func compactHijriSlimText(lang: AppLanguage) -> String {
        let ref = isMonthExpanded ? baseMonthDate : selectedDate
        let hComps = store.hijriComponents(for: ref)
        let hDay = hComps.day ?? 1
        let hMonthShort = QuranStore.canonicalHijriMonthName(hComps.month ?? 1, short: true, language: lang)
        if isMonthExpanded {
            return "\(hMonthShort) \(hComps.year ?? 1448)"
        }
        return "\(hDay) \(hMonthShort)"
    }

    private func headerBar(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let todayStart = Calendar.current.startOfDay(for: Date())
        let showTodayReset = (selectedDate != todayStart || (isMonthExpanded && displayedMonthOffset != 0))
        let parts = monthAndYearParts(for: headerReferenceDate, lang: lang)
        let hijriTint = visibleSpanTouchesRamadan ? t.softGold : t.accent
        let orbSize: CGFloat = isAgendaSlimPill ? 36 : 40
        let hijriMinimalBadge = compactHijriSlimText(lang: lang)

        return agendaTopGlassContainer {
            HStack(alignment: .center, spacing: 8) {
                if showAgendaSearch {
                    HStack(spacing: 9) {
                        QuranRoundedIcon(glyph: .searchLens, size: 14.5, strokeWidth: 1.8)
                            .foregroundStyle(t.primaryInk)
                            .matchedGeometryEffect(id: "agendaLensGlyph", in: agendaSearchMorphNS)

                        TextField(
                            L.m(
                                lang,
                                en: "Search reminders & Islamic days",
                                id: "Cari agenda & hari besar Islam",
                                nl: "Zoek agenda & islamitische dagen",
                                fr: "Rechercher rappels et jours islamiques",
                                de: "Termine & islamische Tage suchen",
                                zh: "搜索日程与伊斯兰节日",
                                ja: "予定とイスラム暦を検索"
                            ),
                            text: $agendaSearchQuery
                        )
                        .font(.system(size: 14))
                        .foregroundStyle(t.primaryInk)
                        .focused($isAgendaSearchFocused)
                        .submitLabel(.search)

                        if !agendaSearchQuery.isEmpty {
                            Button {
                                QuranHaptics.light()
                                agendaSearchQuery = ""
                            } label: {
                                QuranRoundedIcon(glyph: .closeCross, size: 10, strokeWidth: 2.0)
                                    .foregroundStyle(t.secondaryInk)
                                    .frame(width: 22, height: 22)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .modifier(AgendaSearchCapsuleGlassModifier(glassNamespace: agendaSearchMorphNS))

                    Button {
                        QuranHaptics.light()
                        isAgendaSearchFocused = false
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            agendaSearchQuery = ""
                            showAgendaSearch = false
                        }
                    } label: {
                        QuranRoundedIcon(glyph: .closeCross, size: 12.5, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .transition(QuranTransition.microPop)
                    .accessibilityLabel(L.cancelLabelShort(lang))
                } else {
                    Button {
                        QuranHaptics.selection()
                        isTaskInputFocused = false
                        toggleCalendarExpansion()
                    } label: {
                        HStack(spacing: isAgendaSlimPill ? 5 : 6) {
                            if isAgendaSlimPill {
                                Text(compactGregorianSlimText(lang: lang))
                                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                    .tracking(-0.15)
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                                    .matchedGeometryEffect(id: "agendaPrimaryDate", in: agendaIslandMorphNS)
                            } else {
                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text(parts.month)
                                        .font(.system(size: 14.5, weight: .semibold))
                                        .tracking(-0.22)
                                        .foregroundStyle(t.primaryInk)
                                    Text(parts.year)
                                        .font(.system(size: 14, weight: .regular).monospacedDigit())
                                        .tracking(-0.15)
                                        .foregroundStyle(t.secondaryInk)
                                }
                                .lineLimit(1)
                                .matchedGeometryEffect(id: "agendaPrimaryDate", in: agendaIslandMorphNS)
                            }

                            Circle()
                                .fill(t.secondaryInk.opacity(0.32))
                                .frame(width: 3, height: 3)

                            Text(hijriMinimalBadge)
                                .font(.system(size: isAgendaSlimPill ? 11.5 : 12, weight: .semibold).monospacedDigit())
                                .foregroundStyle(hijriTint)
                                .lineLimit(1)
                                .matchedGeometryEffect(id: "agendaHijriDate", in: agendaIslandMorphNS)

                            Image(systemName: "chevron.down")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(t.secondaryInk.opacity(0.75))
                                .rotationEffect(.degrees(isMonthExpanded ? 180 : 0))
                                .padding(.leading, 1)
                        }
                        .padding(.horizontal, isAgendaSlimPill ? 13 : 15)
                        .frame(height: isAgendaSlimPill ? 36 : 40)
                        .contentShape(Capsule(style: .continuous))
                        .modifier(AgendaDateCapsuleGlassModifier(glassNamespace: agendaPillNamespace))
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 4)

                    if showTodayReset {
                        Button {
                            QuranHaptics.selection()
                            isTaskInputFocused = false
                            calendarSlideForward = (selectedDate > todayStart || displayedMonthOffset < 0)
                            withAnimation(QuranLiquidSpring.morph) {
                                displayedMonthOffset = 0
                                selectedDate = todayStart
                            }
                        } label: {
                            Text(L.today(lang))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .padding(.horizontal, 11)
                                .frame(height: orbSize)
                                .contentShape(Capsule(style: .continuous))
                                .quranGlassCapsule(interactive: true)
                        }
                        .buttonStyle(.plain)
                        .fixedSize()
                        .transition(QuranTransition.microPop)
                    }

                    // 1. Search Orb (Uniform t.primaryInk matching Hilal Moon & + Orbs!)
                    Button {
                        QuranHaptics.selection()
                        isTaskInputFocused = false
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            showAgendaSearch = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                            isAgendaSearchFocused = true
                        }
                    } label: {
                        QuranRoundedIcon(glyph: .searchLens, size: isAgendaSlimPill ? 14 : 15, strokeWidth: 1.8)
                            .foregroundStyle(t.primaryInk)
                            .matchedGeometryEffect(id: "agendaLensGlyph", in: agendaSearchMorphNS)
                            .frame(width: orbSize, height: orbSize)
                            .contentShape(Circle())
                            .modifier(AgendaSearchOrbGlassModifier(glassNamespace: agendaSearchMorphNS))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.searchTitle(lang))

                    // 2. Hilal / Ramadan Moon Orb (Uniform t.primaryInk!)
                    Button {
                        QuranHaptics.selection()
                        isTaskInputFocused = false
                        store.showHilalSettingsSheet = true
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            QuranHilalHorizonIcon(
                                size: isAgendaSlimPill ? 15.5 : 16.5,
                                color: t.primaryInk
                            )
                            .frame(width: orbSize, height: orbSize)

                            if store.hijriDayOffset != 0 {
                                Circle()
                                    .fill(t.accent)
                                    .frame(width: 5, height: 5)
                                    .offset(x: -7, y: 8)
                            }
                        }
                        .frame(width: orbSize, height: orbSize)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(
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

                    // 3. New Reminder (+) Orb (Uniform t.primaryInk!)
                    Button {
                        QuranHaptics.soft()
                        withAnimation(QuranLiquidSpring.morph) {
                            isAddingReminder = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                            isTaskInputFocused = true
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: isAgendaSlimPill ? 14 : 15, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .frame(width: orbSize, height: orbSize)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(
                        L.m(
                            lang,
                            en: "New Reminder",
                            id: "Tambah Agenda",
                            nl: "Nieuwe herinnering",
                            fr: "Nouveau rappel",
                            de: "Neue Erinnerung",
                            zh: "新建日程",
                            ja: "予定を追加"
                        )
                    )
                }
            }
        }
        .animation(QuranLiquidSpring.morph, value: showTodayReset)
        .animation(QuranLiquidSpring.islandMorph, value: showAgendaSearch)
        .animation(QuranLiquidSpring.islandMorph, value: isMonthExpanded)
        .animation(QuranLiquidSpring.islandMorph, value: isAgendaSlimPill)
    }

    // MARK: - 1. Default Weekly Strip -> Expandable Full Monthly Calendar

    private func expandableCalendarCard(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let weekdays: [String] = {
            switch lang {
            case .english:    return ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
            case .indonesian: return ["MIN", "SEN", "SEL", "RAB", "KAM", "JUM", "SAB"]
            case .dutch:      return ["ZON", "MAA", "DIN", "WOE", "DON", "VRI", "ZAT"]
            case .french:     return ["DIM", "LUN", "MAR", "MER", "JEU", "VEN", "SAM"]
            case .german:     return ["SO", "MO", "DI", "MI", "DO", "FR", "SA"]
            case .chinese:    return ["日", "一", "二", "三", "四", "五", "六"]
            case .japanese:   return ["日", "月", "火", "水", "木", "金", "土"]
            }
        }()

        let rowCount = max(4, buildMonthCells(for: baseMonthDate).count / 7)
        let fallbackExpandedH: CGFloat = CGFloat(rowCount * 48 + max(0, rowCount - 1) * 4 + 44)
        let targetExpandedH = max(measuredCompactHeight + 90, isDraggingCalendarHandle ? max(measuredExpandedHeight, fallbackExpandedH) : measuredExpandedHeight)
        let span = max(80, targetExpandedH - measuredCompactHeight)
        let baseH = isMonthExpanded ? targetExpandedH : measuredCompactHeight
        let rawH = baseH + calendarDragY
        let liveHeight: CGFloat = {
            if rawH < measuredCompactHeight {
                return measuredCompactHeight - pow(measuredCompactHeight - rawH, 0.65)
            }
            if rawH > targetExpandedH {
                return targetExpandedH + pow(rawH - targetExpandedH, 0.65)
            }
            return rawH
        }()
        let dragProgress = min(1.0, max(0.0, (liveHeight - measuredCompactHeight) / span))
        let displayProgress = isDraggingCalendarHandle ? dragProgress : (isMonthExpanded ? 1.0 : 0.0)

        return VStack(spacing: 10) {
            // Weekday Header Strip (Crisp optical spacing, Jumu'ah highlighted)
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { idx in
                    Text(weekdays[idx])
                        .font(.system(size: 10, weight: idx == 5 ? .bold : .semibold))
                        .tracking(0.45)
                        .foregroundStyle(
                            idx == 5
                                ? t.accent
                                : ((idx == 0 || idx == 6) ? t.secondaryInk.opacity(0.58) : t.secondaryInk.opacity(0.85))
                        )
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 2)

            if isDraggingCalendarHandle {
                ZStack(alignment: .top) {
                    compactWeekStrip(todayStart: todayStart, lang: lang, tokens: t)
                        .opacity(max(0.0, 1.0 - dragProgress * 1.45))
                        .offset(y: -dragProgress * 8)

                    expandedMonthGrid(todayStart: todayStart, lang: lang, tokens: t)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
                            if h > 100 && abs(h - measuredExpandedHeight) > 1 {
                                measuredExpandedHeight = h
                            }
                        }
                        .opacity(min(1.0, max(0.0, (dragProgress - 0.12) / 0.88)))
                }
                .frame(height: max(measuredCompactHeight - 10, liveHeight), alignment: .top)
                .clipped()
            } else if isMonthExpanded {
                expandedMonthGrid(todayStart: todayStart, lang: lang, tokens: t)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
                        if h > 100 && abs(h - measuredExpandedHeight) > 1 {
                            measuredExpandedHeight = h
                        }
                    }
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .opacity),
                            removal: AnyTransition(.blurReplace).combined(with: .opacity)
                        )
                    )
            } else {
                compactWeekStrip(todayStart: todayStart, lang: lang, tokens: t)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
                        if h > 40 && abs(h - measuredCompactHeight) > 1 {
                            measuredCompactHeight = h
                        }
                    }
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .opacity),
                            removal: AnyTransition(.blurReplace).combined(with: .opacity)
                        )
                    )
            }

            // Clean Native Two-Tier Footer & Draggable Grabber Handle (Zero Text Collision!)
            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(visibleSpanTouchesRamadan ? t.softGold : t.accent)
                            .frame(width: 5.5, height: 5.5)
                        Text(selectedDualDateFooterLabel(lang: lang))
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk.opacity(0.90))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }

                    Spacer(minLength: 6)

                    if displayProgress > 0.55 {
                        HStack(spacing: 5) {
                            Button {
                                QuranHaptics.selection()
                                stepMonth(by: -1)
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(t.primaryInk)
                                    .frame(width: 26, height: 26)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                QuranHaptics.selection()
                                stepMonth(by: 1)
                            } label: {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(t.primaryInk)
                                    .frame(width: 26, height: 26)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .transition(.opacity.combined(with: .scale(scale: 0.85)))
                    } else {
                        HStack(spacing: 3.5) {
                            Text(L.m(lang, en: "Month", id: "Bulan", nl: "Maand", fr: "Mois", de: "Monat", zh: "月视图", ja: "月表示"))
                                .font(.system(size: 11, weight: .semibold))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 9.5, weight: .bold))
                        }
                        .foregroundStyle(t.accent)
                        .fixedSize()
                    }
                }

                Capsule(style: .continuous)
                    .fill(isDraggingCalendarHandle ? t.accent : t.strongHairline.opacity(0.82))
                    .frame(
                        width: isDraggingCalendarHandle ? 46 : 36,
                        height: isDraggingCalendarHandle ? 5 : 4
                    )
                    .animation(QuranLiquidSpring.morph, value: isDraggingCalendarHandle)
            }
            .padding(.horizontal, 4)
            .padding(.top, 2)
            .padding(.bottom, 3)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture {
                QuranHaptics.selection()
                isTaskInputFocused = false
                toggleCalendarExpansion()
            }
            .highPriorityGesture(
                DragGesture(minimumDistance: 3, coordinateSpace: .global)
                    .onChanged { val in
                        if !isDraggingCalendarHandle {
                            isTaskInputFocused = false
                            isDraggingCalendarHandle = true
                            passedDragMidpoint = isMonthExpanded
                        }
                        calendarDragY = val.translation.height
                        let currentH = baseH + val.translation.height
                        let p = min(1.0, max(0.0, (currentH - measuredCompactHeight) / span))
                        let pastHalf = p >= 0.5
                        if pastHalf != passedDragMidpoint {
                            passedDragMidpoint = pastHalf
                            QuranHaptics.selection()
                        }
                    }
                    .onEnded { val in
                        let dy = val.translation.height
                        let predicted = val.predictedEndTranslation.height
                        let velocityY = predicted - dy
                        let projectedH = baseH + dy + velocityY * 0.25
                        let currentP = min(1.0, max(0.0, (baseH + dy - measuredCompactHeight) / span))
                        let shouldExpand: Bool
                        if isMonthExpanded {
                            shouldExpand = !(currentP < 0.72 || velocityY < -140)
                        } else {
                            shouldExpand = (currentP > 0.28 || velocityY > 140)
                        }
                        let initialVel = min(12.0, max(-12.0, velocityY / max(120.0, abs(projectedH - baseH))))
                        let spring = Animation.interpolatingSpring(stiffness: 360, damping: 30, initialVelocity: initialVel)

                        if shouldExpand && !isMonthExpanded {
                            syncMonthOffset(to: selectedDate)
                        }
                        if shouldExpand != isMonthExpanded {
                            QuranHaptics.selection()
                        }
                        withAnimation(spring) {
                            isMonthExpanded = shouldExpand
                            calendarDragY = 0
                            isDraggingCalendarHandle = false
                        }
                    }
            )
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                isMonthExpanded
                    ? L.m(lang, en: "Collapse to week", id: "Tutup ke minggu", nl: "Inklappen naar week", fr: "Réduire à la semaine", de: "Zur Woche einklappen", zh: "收起为周视图", ja: "週表示に折りたたむ")
                    : L.m(lang, en: "Expand to month", id: "Buka ke bulan", nl: "Uitklappen naar maand", fr: "Développer au mois", de: "Zum Monat ausklappen", zh: "展开为月视图", ja: "月表示に展開")
            )
            .accessibilityHint(
                L.m(lang, en: "Tap or drag vertically", id: "Ketuk atau tarik ke atas atau bawah", nl: "Tik of sleep verticaal", fr: "Touchez ou faites glisser verticalement", de: "Tippen oder vertikal ziehen", zh: "轻点或上下拖动", ja: "タップまたは上下にドラッグ")
            )
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 6)
        .quranEditorialSurface(cornerRadius: 22)
    }

    private func compactWeekStrip(todayStart: Date, lang: AppLanguage, tokens t: QuranThemeTokens) -> some View {
        let weekDays = buildWeekDates(containing: selectedDate)
        let weekAnchorKey = QuranStore.dateKey(for: weekDays.first ?? selectedDate)

        return HStack(spacing: 5) {
            ForEach(Array(weekDays.enumerated()), id: \.element) { idx, d in
                weekDayPill(date: d, isFirstInStrip: idx == 0, todayStart: todayStart, lang: lang, tokens: t)
            }
        }
        .id("week-strip-\(weekAnchorKey)")
        .transition(
            .asymmetric(
                insertion: .move(edge: calendarSlideForward ? .trailing : .leading).combined(with: .opacity),
                removal: .move(edge: calendarSlideForward ? .leading : .trailing).combined(with: .opacity)
            )
        )
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 20)
                .onEnded { val in
                    if abs(val.translation.width) > abs(val.translation.height),
                       abs(val.translation.width) > 30 {
                        QuranHaptics.selection()
                        stepWeek(by: val.translation.width < 0 ? 1 : -1)
                    } else if val.translation.height > 32 && !isMonthExpanded {
                        QuranHaptics.selection()
                        toggleCalendarExpansion(forceExpanded: true)
                    }
                }
        )
    }

    private func weekDayPill(
        date d: Date,
        isFirstInStrip: Bool,
        todayStart: Date,
        lang: AppLanguage,
        tokens t: QuranThemeTokens
    ) -> some View {
        let meta = AgendaCalendarMemoCache.dayMeta(for: d, store: store, lang: lang)
        let isSelected = (meta.dayStart == selectedDate)
        let isToday = (meta.dayStart == todayStart)
        let hijriLabel = (isFirstInStrip || meta.hDay == 1) ? meta.hijriWithMonthLabel : "\(meta.hDay)"
        let dots = activityDotColors(meta: meta, tokens: t)

        let pillFill: Color = {
            if isSelected { return isToday ? t.accent : t.primaryInk }
            if isToday { return t.accent.opacity(isDarkResolved ? 0.16 : 0.10) }
            return t.insetSurface.opacity(isDarkResolved ? 0.50 : 0.45)
        }()

        let numberColor: Color = {
            if isSelected { return isToday ? t.primaryButtonLabel : t.canvas }
            if isToday { return t.accent }
            return t.primaryInk
        }()

        let hijriColor: Color = {
            if isSelected { return (isToday ? t.primaryButtonLabel : t.canvas).opacity(0.86) }
            if meta.isRamadan { return t.softGold }
            if meta.hDay == 1 { return t.accent }
            return t.secondaryInk.opacity(0.75)
        }()

        return Button {
            QuranHaptics.selection()
            isTaskInputFocused = false
            withAnimation(QuranLiquidSpring.morph) {
                selectedDate = meta.dayStart
                syncMonthOffset(to: meta.dayStart)
            }
        } label: {
            VStack(spacing: 3.5) {
                Text("\(meta.gDay)")
                    .font(.system(size: 16, weight: (isSelected || isToday) ? .bold : .semibold).monospacedDigit())
                    .foregroundStyle(numberColor)

                Text(hijriLabel)
                    .font(.system(size: (meta.hDay == 1 || isFirstInStrip) ? 8.5 : 9.5, weight: (meta.hDay == 1 || meta.isRamadan) ? .bold : .medium).monospacedDigit())
                    .foregroundStyle(hijriColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                HStack(spacing: 2.5) {
                    if dots.isEmpty {
                        Circle().fill(Color.clear).frame(width: 4, height: 4)
                    } else {
                        ForEach(Array(dots.prefix(3).enumerated()), id: \.offset) { _, c in
                            Circle()
                                .fill(isSelected ? (isToday ? t.primaryButtonLabel : t.canvas).opacity(0.92) : c)
                                .frame(width: 4, height: 4)
                        }
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 62)
            .background(pillFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        isToday && !isSelected
                            ? t.accent.opacity(0.45)
                            : (meta.isRamadan && !isSelected ? t.softGold.opacity(0.28) : Color.clear),
                        lineWidth: 1.0
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func expandedMonthGrid(todayStart: Date, lang: AppLanguage, tokens t: QuranThemeTokens) -> some View {
        let cells = buildMonthCells(for: baseMonthDate)
        let cols = Array(repeating: GridItem(.flexible(), spacing: 3), count: 7)

        return VStack(spacing: 6) {
            Divider().overlay(t.hairline.opacity(0.75))

            LazyVGrid(columns: cols, spacing: 4) {
                ForEach(Array(cells.enumerated()), id: \.offset) { _, cellDate in
                    if let d = cellDate {
                        monthDayCell(date: d, todayStart: todayStart, lang: lang, tokens: t)
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                    }
                }
            }
            .id("cal-month-grid-\(displayedMonthOffset)")
            .transition(
                .asymmetric(
                    insertion: .move(edge: calendarSlideForward ? .trailing : .leading).combined(with: .opacity),
                    removal: .move(edge: calendarSlideForward ? .leading : .trailing).combined(with: .opacity)
                )
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 22)
                    .onEnded { val in
                        if abs(val.translation.width) > abs(val.translation.height),
                           abs(val.translation.width) > 34 {
                            QuranHaptics.selection()
                            stepMonth(by: val.translation.width < 0 ? 1 : -1)
                        } else if val.translation.height < -32 && isMonthExpanded {
                            QuranHaptics.selection()
                            toggleCalendarExpansion(forceExpanded: false)
                        }
                    }
            )

            Divider().overlay(t.hairline.opacity(0.75))
        }
    }

    private func monthDayCell(
        date d: Date,
        todayStart: Date,
        lang: AppLanguage,
        tokens t: QuranThemeTokens
    ) -> some View {
        let meta = AgendaCalendarMemoCache.dayMeta(for: d, store: store, lang: lang)
        let isSelected = (meta.dayStart == selectedDate)
        let isToday = (meta.dayStart == todayStart)
        let dots = activityDotColors(meta: meta, tokens: t)

        let badgeFill: Color = {
            if isSelected { return isToday ? t.accent : t.primaryInk }
            if isToday { return t.accent.opacity(isDarkResolved ? 0.14 : 0.09) }
            if meta.hDay == 1 && meta.isRamadan { return t.softGold.opacity(0.14) }
            return .clear
        }()

        let numberColor: Color = {
            if isSelected { return isToday ? t.primaryButtonLabel : t.canvas }
            if isToday { return t.accent }
            return t.primaryInk
        }()

        let hijriText = (meta.hDay == 1 || meta.gDay == 1) ? meta.hijriWithMonthLabel : "\(meta.hDay)"

        return Button {
            QuranHaptics.selection()
            isTaskInputFocused = false
            withAnimation(.spring(duration: 0.24, bounce: 0.0)) {
                selectedDate = meta.dayStart
            }
        } label: {
            VStack(spacing: 2) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(badgeFill)
                        .frame(width: 33, height: 31)
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(
                                    isToday && !isSelected ? t.accent.opacity(0.45) : Color.clear,
                                    lineWidth: 1.0
                                )
                        )

                    Text("\(meta.gDay)")
                        .font(.system(size: 14.5, weight: (isSelected || isToday) ? .bold : .medium).monospacedDigit())
                        .foregroundStyle(numberColor)
                }

                HStack(spacing: 2.5) {
                    Text(hijriText)
                        .font(.system(size: (meta.hDay == 1 || meta.gDay == 1) ? 8.0 : 9.0, weight: (meta.hDay == 1 || meta.isRamadan) ? .bold : .regular).monospacedDigit())
                        .foregroundStyle(meta.isRamadan ? t.softGold : (meta.hDay == 1 ? t.accent : t.secondaryInk.opacity(0.72)))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    if let firstDot = dots.first {
                        Circle()
                            .fill(firstDot)
                            .frame(width: 3.6, height: 3.6)
                    }
                }
                .frame(height: 11)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func activityDotColors(meta: AgendaCachedDayMeta, tokens t: QuranThemeTokens) -> [Color] {
        var colors: [Color] = []
        if !(store.agendaTasksByDate[meta.dateKey] ?? []).isEmpty {
            colors.append(t.accent)
        }
        if meta.isMajorEvent {
            colors.append(t.softGold)
        } else if store.fastedDateKeys.contains(meta.dateKey) {
            colors.append(Color(red: 0.16, green: 0.72, blue: 0.48))
        } else if meta.isSunnahFast {
            colors.append(t.secondaryInk.opacity(0.55))
        }
        return colors
    }

    private func toggleCalendarExpansion(forceExpanded: Bool? = nil) {
        let target = forceExpanded ?? !isMonthExpanded
        syncMonthOffset(to: selectedDate)
        withAnimation(QuranLiquidSpring.islandMorph) {
            isMonthExpanded = target
        }
    }

    private func syncMonthOffset(to date: Date) {
        let cal = Calendar.current
        let nowComps = cal.dateComponents([.year, .month], from: Date())
        let targetComps = cal.dateComponents([.year, .month], from: date)
        displayedMonthOffset = ((targetComps.year ?? 2026) - (nowComps.year ?? 2026)) * 12
            + ((targetComps.month ?? 1) - (nowComps.month ?? 1))
    }

    private func stepWeek(by deltaWeeks: Int) {
        let cal = Calendar.current
        guard let nextDate = cal.date(byAdding: .day, value: deltaWeeks * 7, to: selectedDate) else { return }
        calendarSlideForward = (deltaWeeks > 0)
        withAnimation(QuranLiquidSpring.morph) {
            selectedDate = cal.startOfDay(for: nextDate)
            syncMonthOffset(to: nextDate)
        }
    }

    private func stepMonth(by delta: Int) {
        let cal = Calendar.current
        calendarSlideForward = (delta > 0)
        withAnimation(.spring(duration: 0.34, bounce: 0.0)) {
            displayedMonthOffset += delta
            if let shiftedSelected = cal.date(byAdding: .month, value: delta, to: selectedDate) {
                selectedDate = cal.startOfDay(for: shiftedSelected)
            }
        }
    }

    // MARK: - 2. Calm, Focused Selected-Day Agenda (With Progress, Fast Check-In & Contextual 1-Tap Chips!)

    private func contextualReminderSuggestions(for date: Date, ctx: QuranStore.IslamicDayContext?, lang: AppLanguage) -> [String] {
        let cal = Calendar.current
        let isFriday = cal.component(.weekday, from: date) == 6
        var chips: [String] = []
        if isFriday {
            chips.append(L.m(lang, en: "Read Surah Al-Kahf", id: "Baca Surah Al-Kahfi", nl: "Lees Soera Al-Kahf", fr: "Lire Sourate Al-Kahf", de: "Sure Al-Kahf lesen", zh: "诵读山洞章", ja: "アル・カフフ章を読む"))
        }
        if let ctx, (ctx.isSunnahFast || store.isHijriRamadan(date: date)), !ctx.isFastingForbidden {
            chips.append(L.m(lang, en: "Sahur & Fasting", id: "Sahur & Puasa", nl: "Suhoor & Vasten", fr: "Suhoor & Jeûne", de: "Suhur & Fasten", zh: "封斋与斋戒", ja: "スフールと断食"))
        }
        chips.append(L.m(lang, en: "Daily Tilawah", id: "Tilawah Harian", nl: "Dagelijkse tilawah", fr: "Tilawah quotidienne", de: "Tägliche Tilawah", zh: "每日诵读", ja: "毎日の読誦"))
        chips.append(L.m(lang, en: "Muraja'ah", id: "Muraja'ah Hafalan", nl: "Muraja'ah", fr: "Muraja'ah", de: "Muraja'ah", zh: "复习背诵", ja: "暗記の復習"))
        chips.append(L.m(lang, en: "Morning & Evening Adhkar", id: "Dzikir Pagi & Petang", nl: "Ochtend & avond adhkar", fr: "Adhkar matin & soir", de: "Morgen- & Abend-Adhkar", zh: "晨昏赞念", ja: "朝夕のズィクル"))
        chips.append(L.m(lang, en: "Charity / Sadaqah", id: "Sedekah", nl: "Sadaqah", fr: "Sadaqah", de: "Sadaqah", zh: "施舍", ja: "サダカ"))
        return chips
    }

    private func selectedDayAgendaSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let ctx = store.islamicDayContext(for: selectedDate)
        let rawTasks = store.agendaTasks(for: selectedDate)
        let tasks = rawTasks.sorted { a, b in
            if a.isCompleted != b.isCompleted { return !a.isCompleted }
            if a.isPriority != b.isPriority { return a.isPriority }
            return false
        }
        let completedCount = tasks.filter(\.isCompleted).count
        let showComposer = isAddingReminder || isTaskInputFocused || !newTaskTitle.isEmpty
        let existingLower = Set(tasks.map { $0.title.lowercased() })
        let availableChips = contextualReminderSuggestions(for: selectedDate, ctx: ctx, lang: lang)
            .filter { !existingLower.contains($0.lowercased()) }

        return VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center, spacing: 8) {
                Text(selectedDayHeading(for: selectedDate, lang: lang))
                    .font(.system(size: 15.5, weight: .bold))
                    .tracking(-0.2)
                    .foregroundStyle(t.primaryInk)

                if !tasks.isEmpty {
                    let allDone = completedCount == tasks.count
                    Text("\(completedCount)/\(tasks.count)")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(allDone ? t.accent : t.secondaryInk)
                        .padding(.horizontal, 7.5)
                        .frame(height: 20)
                        .background((allDone ? t.accent : t.secondaryInk).opacity(0.12), in: Capsule())
                }

                Spacer(minLength: 4)

                Text(store.hijriDateString(date: selectedDate))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
            }
            .padding(.horizontal, 2)

            // Single-row Islamic Day Context Banner with Direct Fast Check-In Toggle!
            if let ctx {
                let isFastingContext = !ctx.isMajorEvent || store.isHijriRamadan(date: selectedDate)
                let canLogFastHere = (ctx.isSunnahFast || store.isHijriRamadan(date: selectedDate)) && !ctx.isFastingForbidden
                let isFasted = store.isDateFasted(selectedDate)

                HStack(spacing: 10) {
                    Button {
                        QuranHaptics.light()
                        if isFastingContext {
                            store.openFastingPage()
                        } else {
                            store.openPrayerTimesPage()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(ctx.isMajorEvent ? t.softGold : t.accent)
                                .frame(width: 3, height: 24)

                            VStack(alignment: .leading, spacing: 1.5) {
                                Text(ctx.label)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(ctx.isFastingForbidden ? Color.orange : t.primaryInk)
                                    .lineLimit(1)

                                HStack(spacing: 3.5) {
                                    Text(
                                        isFastingContext
                                            ? L.m(lang, en: "Fasting & Qadha", id: "Puasa & Qadha", nl: "Vasten & Qadha", fr: "Jeûne & Qadha", de: "Fasten & Qadha", zh: "斋戒与补斋", ja: "断食とカダー")
                                            : L.m(lang, en: "Prayer Times", id: "Waktu Sholat", nl: "Gebedstijden", fr: "Heures de prière", de: "Gebetszeiten", zh: "礼拜时间", ja: "礼拝時間")
                                    )
                                    .font(.system(size: 11, weight: .medium))
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 8.5, weight: .bold))
                                }
                                .foregroundStyle(t.secondaryInk)
                            }
                            Spacer(minLength: 4)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if canLogFastHere {
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.toggleFastLogged(for: selectedDate)
                            }
                        } label: {
                            HStack(spacing: 4.5) {
                                Image(systemName: isFasted ? "checkmark.circle.fill" : "moon.stars")
                                    .font(.system(size: 11.5, weight: .semibold))
                                Text(
                                    isFasted
                                        ? L.m(lang, en: "Fasted", id: "Berpuasa", nl: "Gevast", fr: "Jeûné", de: "Gefastet", zh: "已斋戒", ja: "断食済")
                                        : L.m(lang, en: "Log Fast", id: "Catat Puasa", nl: "Log vasten", fr: "Noter jeûne", de: "Fasten loggen", zh: "记录斋戒", ja: "断食を記録")
                                )
                                .font(.system(size: 11.5, weight: .semibold))
                            }
                            .foregroundStyle(isFasted ? t.primaryButtonLabel : t.accent)
                            .padding(.horizontal, 10.5)
                            .frame(height: 29)
                            .background(isFasted ? t.accent : t.accent.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .quranEditorialSurface(cornerRadius: 16)
            }

            // Personal Reminders Card (Swipe Right / Tap Flag = Priority · Swipe Left = Delete!)
            if !tasks.isEmpty || showComposer {
                VStack(spacing: 8) {
                    ForEach(tasks) { item in
                        QuranSwipeActionRow(
                            cornerRadius: 15,
                            leadingAction: QuranSwipeActionSpec(
                                title: item.isPriority
                                    ? L.m(lang, en: "Normal", id: "Biasa", nl: "Normaal", fr: "Normal", de: "Normal", zh: "普通", ja: "通常")
                                    : L.m(lang, en: "Priority", id: "Prioritas", nl: "Prioriteit", fr: "Priorité", de: "Priorität", zh: "重要", ja: "優先"),
                                systemIcon: item.isPriority ? "flag.slash.fill" : "flag.fill",
                                tint: t.softGold
                            ) {
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.togglePriorityAgendaTask(id: item.id, for: selectedDate)
                                }
                            },
                            trailingAction: QuranSwipeActionSpec(
                                title: L.deleteLabel(lang),
                                systemIcon: "trash.fill",
                                tint: Color.red.opacity(0.90)
                            ) {
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.deleteAgendaTask(id: item.id, for: selectedDate)
                                }
                            }
                        ) {
                            HStack(spacing: 12) {
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleAgendaTask(id: item.id, for: selectedDate)
                                    }
                                } label: {
                                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 20, weight: .regular))
                                        .foregroundStyle(
                                            item.isCompleted
                                                ? t.accent
                                                : (item.isPriority ? t.softGold : t.secondaryInk.opacity(0.45))
                                        )
                                        .contentTransition(.symbolEffect(.replace))
                                }
                                .buttonStyle(.plain)

                                Text(item.title)
                                    .font(.system(size: 14.5, weight: item.isPriority && !item.isCompleted ? .semibold : .regular))
                                    .strikethrough(item.isCompleted, color: t.secondaryInk.opacity(0.6))
                                    .foregroundStyle(item.isCompleted ? t.secondaryInk : t.primaryInk)
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.togglePriorityAgendaTask(id: item.id, for: selectedDate)
                                    }
                                } label: {
                                    Image(systemName: item.isPriority ? "flag.fill" : "flag")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(item.isPriority ? t.softGold : t.secondaryInk.opacity(0.32))
                                        .frame(width: 28, height: 28)
                                        .contentShape(Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 14)
                            .frame(minHeight: 48)
                            .background {
                                if item.isPriority && !item.isCompleted {
                                    t.softGold.opacity(isDarkResolved ? 0.12 : 0.08)
                                }
                            }
                            .quranEditorialSurface(cornerRadius: 15)
                        }
                    }

                    if showComposer {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 12) {
                                Image(systemName: "circle")
                                    .font(.system(size: 20, weight: .regular))
                                    .foregroundStyle(t.accent.opacity(0.75))

                                TextField(
                                    L.m(
                                        lang,
                                        en: "Write reminder",
                                        id: "Tulis agenda",
                                        nl: "Herinnering schrijven",
                                        fr: "Écrire un rappel",
                                        de: "Erinnerung schreiben",
                                        zh: "输入日程提醒",
                                        ja: "予定を入力"
                                    ),
                                    text: $newTaskTitle
                                )
                                .font(.system(size: 14.5))
                                .foregroundStyle(t.primaryInk)
                                .focused($isTaskInputFocused)
                                .submitLabel(.done)
                                .onSubmit {
                                    submitNewReminder()
                                }

                                if !newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Button(action: submitNewReminder) {
                                        Text(L.m(lang, en: "Add", id: "Tambah", nl: "Voeg toe", fr: "Ajouter", de: "Hinzufügen", zh: "添加", ja: "追加"))
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(t.accent)
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    Button {
                                        isTaskInputFocused = false
                                        withAnimation(QuranLiquidSpring.morph) {
                                            isAddingReminder = false
                                        }
                                    } label: {
                                        Text(L.cancelLabelShort(lang))
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 48)
                            .quranEditorialSurface(cornerRadius: 15)

                            if !availableChips.isEmpty {
                                quickAddChipStrip(chips: availableChips, tokens: t)
                            }
                        }
                        .transition(QuranTransition.glassReveal)
                    } else {
                        Button {
                            QuranHaptics.soft()
                            withAnimation(QuranLiquidSpring.morph) {
                                isAddingReminder = true
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                                isTaskInputFocused = true
                            }
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                Text(L.m(lang, en: "Add reminder", id: "Tambah agenda", nl: "Herinnering toevoegen", fr: "Ajouter un rappel", de: "Erinnerung hinzufügen", zh: "添加日程", ja: "予定を追加"))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 40)
                            .quranEditorialSurface(cornerRadius: 14)
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                // Airy Empty-Day Card with 1-Tap Quick-Add Chips
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        Image(systemName: "calendar")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk.opacity(0.65))

                        Text(
                            L.m(
                                lang,
                                en: "No agenda for this day",
                                id: "Belum ada agenda di hari ini",
                                nl: "Geen agenda voor deze dag",
                                fr: "Aucun agenda pour ce jour",
                                de: "Keine Einträge für diesen Tag",
                                zh: "当日暂无日程",
                                ja: "この日の予定はありません"
                            )
                        )
                            .font(.system(size: 13.5))
                            .foregroundStyle(t.secondaryInk)

                        Spacer()

                        Button {
                            QuranHaptics.soft()
                            withAnimation(QuranLiquidSpring.morph) {
                                isAddingReminder = true
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                                isTaskInputFocused = true
                            }
                        } label: {
                            Text(L.m(lang, en: "Add", id: "Tambah", nl: "Voeg toe", fr: "Ajouter", de: "Hinzufügen", zh: "添加", ja: "追加"))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 11)
                                .frame(height: 28)
                                .background(t.accent.opacity(0.11), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    if !availableChips.isEmpty {
                        quickAddChipStrip(chips: availableChips, tokens: t)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .quranEditorialSurface(cornerRadius: 16)
            }
        }
    }

    private func quickAddChipStrip(chips: [String], tokens t: QuranThemeTokens) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(chips, id: \.self) { chip in
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.addAgendaTask(title: chip, for: selectedDate)
                        }
                    } label: {
                        HStack(spacing: 4.5) {
                            Image(systemName: "plus")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(t.accent)
                            Text(chip)
                                .font(.system(size: 11.8, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 10.5)
                        .frame(height: 28)
                        .background(t.insetSurface.opacity(isDarkResolved ? 0.85 : 0.72), in: Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder(t.hairline, lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func submitNewReminder() {
        let clean = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else {
            isTaskInputFocused = false
            withAnimation(QuranLiquidSpring.morph) {
                isAddingReminder = false
            }
            return
        }
        withAnimation(QuranLiquidSpring.morph) {
            store.addAgendaTask(title: clean, for: selectedDate)
            newTaskTitle = ""
            isAddingReminder = false
        }
        isTaskInputFocused = false
    }

    // MARK: - 3. Upcoming Islamic Landmarks (Filterable + 1-Tap Pin to Agenda!)

    private func upcomingEventsSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let allUpcoming = upcomingIslamicDays(limit: 10)
        let filtered: [UpcomingEventRow] = {
            switch upcomingFilter {
            case .all:
                return Array(allUpcoming.prefix(5))
            case .major:
                return Array(allUpcoming.filter(\.isMajor).prefix(5))
            case .fasting:
                return Array(allUpcoming.filter { !$0.isMajor }.prefix(5))
            }
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                Text(L.m(lang, en: "Upcoming", id: "Terdekat", nl: "Aankomend", fr: "À venir", de: "Bevorstehend", zh: "近期节日", ja: "今後の予定"))
                    .font(.system(size: 15, weight: .bold))
                    .tracking(-0.2)
                    .foregroundStyle(t.primaryInk)

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    ForEach(UpcomingLandmarkFilter.allCases) { f in
                        let active = (upcomingFilter == f)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                upcomingFilter = f
                            }
                        } label: {
                            Text(f.title(for: lang))
                                .font(.system(size: 11, weight: active ? .semibold : .medium))
                                .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                .padding(.horizontal, 9)
                                .frame(height: 25)
                                .background {
                                    if active {
                                        Capsule()
                                            .fill(t.elevatedSurface)
                                            .overlay(Capsule().strokeBorder(t.hairline, lineWidth: 0.75))
                                            .matchedGeometryEffect(id: "upcomingFilterActivePill", in: upcomingFilterNS)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2.5)
                .background(t.insetSurface.opacity(isDarkResolved ? 0.75 : 0.65), in: Capsule())
            }
            .padding(.horizontal, 2)

            if filtered.isEmpty {
                HStack {
                    Text(L.m(lang, en: "No upcoming days in this filter", id: "Belum ada hari terdekat di kategori ini", nl: "Geen aankomende dagen", fr: "Aucun jour à venir", de: "Keine bevorstehenden Tage", zh: "该分类下暂无近期日期", ja: "該当する予定日はありません"))
                        .font(.system(size: 13))
                        .foregroundStyle(t.secondaryInk)
                    Spacer()
                }
                .padding(14)
                .quranEditorialSurface(cornerRadius: 18)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(filtered.enumerated()), id: \.offset) { idx, item in
                        let dateTasks = store.agendaTasks(for: item.date)
                        let alreadyPinned = dateTasks.contains { $0.title.localizedCaseInsensitiveContains(item.title) }

                        HStack(spacing: 11) {
                            Button {
                                QuranHaptics.selection()
                                let cal = Calendar.current
                                let targetStart = cal.startOfDay(for: item.date)
                                calendarSlideForward = (targetStart >= selectedDate)
                                withAnimation(QuranLiquidSpring.morph) {
                                    selectedDate = targetStart
                                    syncMonthOffset(to: targetStart)
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(spacing: 0) {
                                        Text(item.monthAbbrev.uppercased())
                                            .font(.system(size: 9.5, weight: .bold))
                                            .foregroundStyle(item.isMajor ? t.softGold : t.accent)
                                        Text("\(item.dayNum)")
                                            .font(.system(size: 15.5, weight: .bold).monospacedDigit())
                                            .foregroundStyle(t.primaryInk)
                                    }
                                    .frame(width: 34)

                                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                        .fill(item.isMajor ? t.softGold : t.accent.opacity(0.65))
                                        .frame(width: 2.5, height: 28)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.title)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                            .lineLimit(1)
                                        Text(store.hijriDateString(date: item.date))
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(t.secondaryInk)
                                    }

                                    Spacer(minLength: 4)

                                    Text(item.relativeBadge)
                                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                                        .foregroundStyle(item.isMajor ? t.softGold : t.secondaryInk)
                                        .padding(.horizontal, 8.5)
                                        .frame(height: 23)
                                        .background(item.isMajor ? t.softGold.opacity(0.13) : t.insetSurface, in: Capsule())
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                guard !alreadyPinned else {
                                    QuranHaptics.selection()
                                    let targetStart = Calendar.current.startOfDay(for: item.date)
                                    withAnimation(QuranLiquidSpring.morph) {
                                        selectedDate = targetStart
                                        syncMonthOffset(to: targetStart)
                                    }
                                    return
                                }
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.addAgendaTask(title: item.title, for: item.date)
                                }
                                store.showToast(
                                    L.m(
                                        lang,
                                        en: "Added to \(item.dayNum) \(item.monthAbbrev)",
                                        id: "Ditambahkan ke \(item.dayNum) \(item.monthAbbrev)",
                                        nl: "Toegevoegd op \(item.dayNum) \(item.monthAbbrev)",
                                        fr: "Ajouté au \(item.dayNum) \(item.monthAbbrev)",
                                        de: "Am \(item.dayNum). \(item.monthAbbrev) hinzugefügt",
                                        zh: "已添加至 \(item.monthAbbrev) \(item.dayNum) 日",
                                        ja: "\(item.monthAbbrev) \(item.dayNum)日に追加しました"
                                    )
                                )
                            } label: {
                                Image(systemName: alreadyPinned ? "checkmark" : "plus")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(alreadyPinned ? t.accent : t.primaryInk)
                                    .frame(width: 28, height: 28)
                                    .background(alreadyPinned ? t.accent.opacity(0.14) : t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(item.title)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)

                        if idx < filtered.count - 1 {
                            Divider()
                                .overlay(t.hairline)
                                .padding(.leading, 62)
                        }
                    }
                }
                .quranEditorialSurface(cornerRadius: 18)
            }
        }
    }

    // MARK: - 4. Inline Agenda & Hijri Landmark Search Workspace

    private static let isoDateParser: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private func jumpToDateFromSearch(_ date: Date) {
        let cal = Calendar.current
        let targetStart = cal.startOfDay(for: date)
        isAgendaSearchFocused = false
        calendarSlideForward = (targetStart >= selectedDate)
        withAnimation(QuranLiquidSpring.islandMorph) {
            selectedDate = targetStart
            syncMonthOffset(to: targetStart)
            agendaSearchQuery = ""
            showAgendaSearch = false
        }
    }

    private struct AgendaSearchTaskHit: Identifiable {
        let dateKey: String
        let date: Date
        let item: AgendaTaskItem
        var id: UUID { item.id }
    }

    private func collectAllAgendaSearchHits() -> [AgendaSearchTaskHit] {
        var collected: [AgendaSearchTaskHit] = []
        for (key, list) in store.agendaTasksByDate where !list.isEmpty {
            guard let parsedDate = Self.isoDateParser.date(from: key) else { continue }
            for task in list {
                collected.append(AgendaSearchTaskHit(dateKey: key, date: parsedDate, item: task))
            }
        }
        collected.sort { a, b in
            if a.date != b.date { return a.date > b.date }
            if a.item.isPriority != b.item.isPriority { return a.item.isPriority }
            return a.item.title < b.item.title
        }
        return collected
    }

    private func agendaSearchWorkspace(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let q = agendaSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let allTasks = collectAllAgendaSearchHits()

        let matchingTasks: [AgendaSearchTaskHit] = q.isEmpty
            ? Array(allTasks.prefix(8))
            : allTasks.filter { entry in
                entry.item.title.localizedCaseInsensitiveContains(q)
                    || Self.formatter(format: "d MMMM yyyy", lang: lang).string(from: entry.date).localizedCaseInsensitiveContains(q)
                    || store.hijriDateString(date: entry.date).localizedCaseInsensitiveContains(q)
            }

        let islamicPool = AgendaCalendarMemoCache.upcomingIslamicDays(
            limit: q.isEmpty ? 6 : 24,
            horizonDays: q.isEmpty ? 60 : 355,
            store: store,
            formatterProvider: Self.formatter
        )
        let matchingLandmarks = q.isEmpty
            ? islamicPool
            : islamicPool.filter { row in
                row.title.localizedCaseInsensitiveContains(q)
                    || store.hijriDateString(date: row.date).localizedCaseInsensitiveContains(q)
                    || "\(row.dayNum) \(row.monthAbbrev)".localizedCaseInsensitiveContains(q)
            }

        return VStack(alignment: .leading, spacing: 16) {
            if !matchingTasks.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(
                        q.isEmpty
                            ? L.m(lang, en: "Saved Reminders", id: "Agenda Tersimpan", nl: "Opgeslagen herinneringen", fr: "Rappels enregistrés", de: "Gespeicherte Termine", zh: "已保存日程", ja: "保存済みの予定")
                            : L.m(lang, en: "Matching Reminders", id: "Agenda yang Cocok", nl: "Gevonden herinneringen", fr: "Rappels correspondants", de: "Passende Termine", zh: "匹配的日程", ja: "一致する予定")
                    )
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)
                    .padding(.horizontal, 2)

                    VStack(spacing: 8) {
                        ForEach(matchingTasks) { entry in
                            HStack(spacing: 12) {
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleAgendaTask(id: entry.item.id, for: entry.date)
                                    }
                                } label: {
                                    Image(systemName: entry.item.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 19, weight: .regular))
                                        .foregroundStyle(entry.item.isCompleted ? t.accent : t.secondaryInk.opacity(0.5))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    QuranHaptics.selection()
                                    jumpToDateFromSearch(entry.date)
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(entry.item.title)
                                            .font(.system(size: 14, weight: .semibold))
                                            .strikethrough(entry.item.isCompleted, color: t.secondaryInk.opacity(0.6))
                                            .foregroundStyle(entry.item.isCompleted ? t.secondaryInk : t.primaryInk)
                                            .lineLimit(1)
                                        Text("\(Self.formatter(format: "EEE, d MMM yyyy", lang: lang).string(from: entry.date)) · \(store.hijriDateString(date: entry.date))")
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(t.secondaryInk)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.55))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .quranEditorialSurface(cornerRadius: 15)
                        }
                    }
                }
            }

            if !matchingLandmarks.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(
                        L.m(
                            lang,
                            en: "Islamic Calendar & Fasting Days",
                            id: "Hari Besar & Jadwal Puasa",
                            nl: "Islamitische kalender & vastendagen",
                            fr: "Jours islamiques & jeûnes",
                            de: "Islamische Fest- & Fastentage",
                            zh: "伊斯兰历节日与斋戒日",
                            ja: "イスラム暦の行事と断食日"
                        )
                    )
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)
                    .padding(.horizontal, 2)

                    VStack(spacing: 0) {
                        ForEach(Array(matchingLandmarks.prefix(10).enumerated()), id: \.offset) { idx, row in
                            Button {
                                QuranHaptics.selection()
                                jumpToDateFromSearch(row.date)
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(spacing: 0) {
                                        Text(row.monthAbbrev.uppercased())
                                            .font(.system(size: 9.5, weight: .bold))
                                            .foregroundStyle(row.isMajor ? t.softGold : t.accent)
                                        Text("\(row.dayNum)")
                                            .font(.system(size: 15, weight: .bold).monospacedDigit())
                                            .foregroundStyle(t.primaryInk)
                                    }
                                    .frame(width: 34)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(row.title)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                            .lineLimit(1)
                                        Text(store.hijriDateString(date: row.date))
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(t.secondaryInk)
                                    }

                                    Spacer()

                                    Text(row.relativeBadge)
                                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                                        .foregroundStyle(row.isMajor ? t.softGold : t.secondaryInk)
                                        .padding(.horizontal, 8.5)
                                        .frame(height: 23)
                                        .background(row.isMajor ? t.softGold.opacity(0.13) : t.insetSurface, in: Capsule())
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if idx < min(10, matchingLandmarks.count) - 1 {
                                Divider()
                                    .overlay(t.hairline)
                                    .padding(.leading, 60)
                            }
                        }
                    }
                    .quranEditorialSurface(cornerRadius: 18)
                }
            }

            if matchingTasks.isEmpty && matchingLandmarks.isEmpty {
                VStack(spacing: 8) {
                    QuranRoundedIcon(glyph: .searchLens, size: 22, strokeWidth: 1.6)
                        .foregroundStyle(t.secondaryInk.opacity(0.55))
                    Text(
                        L.m(
                            lang,
                            en: "No matching agenda or Islamic day",
                            id: "Tidak ada agenda atau hari besar yang cocok",
                            nl: "Geen overeenkomende agenda gevonden",
                            fr: "Aucun rappel ou jour trouvé",
                            de: "Kein passender Eintrag gefunden",
                            zh: "未找到匹配的日程或节日",
                            ja: "一致する予定が見つかりません"
                        )
                    )
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 34)
                .quranEditorialSurface(cornerRadius: 18)
            }
        }
    }

    // MARK: - Formatting & Calendar Helpers

    fileprivate struct UpcomingEventRow {
        let date: Date
        let monthAbbrev: String
        let dayNum: Int
        let title: String
        let isMajor: Bool
        let relativeBadge: String
    }

    private func upcomingIslamicDays(limit: Int) -> [UpcomingEventRow] {
        AgendaCalendarMemoCache.upcomingIslamicDays(limit: limit, store: store, formatterProvider: Self.formatter)
    }

    private func buildWeekDates(containing date: Date) -> [Date] {
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: date)
        let weekday = cal.component(.weekday, from: dayStart)
        let sundayOffset = -(weekday - 1)
        let sunday = cal.date(byAdding: .day, value: sundayOffset, to: dayStart) ?? dayStart
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: sunday) }
    }

    private static let cachedFormattersLock = NSLock()
    private static var cachedFormatters: [String: DateFormatter] = [:]

    private static func formatter(format: String, lang: AppLanguage) -> DateFormatter {
        let key = "\(lang.rawValue)|\(format)"
        cachedFormattersLock.lock()
        defer { cachedFormattersLock.unlock() }
        if let existing = cachedFormatters[key] { return existing }
        let f = DateFormatter()
        f.locale = Locale(identifier: lang.localeIdentifier)
        f.dateFormat = format
        cachedFormatters[key] = f
        return f
    }

    private func selectedDualDateFooterLabel(lang: AppLanguage) -> String {
        let gStr = Self.formatter(format: "d MMM", lang: lang).string(from: selectedDate)
        let hComps = store.hijriComponents(for: selectedDate)
        let hDay = hComps.day ?? 1
        let hMonth = QuranStore.canonicalHijriMonthName(hComps.month ?? 1, short: false, language: lang)
        return "\(gStr) · \(hDay) \(hMonth)"
    }

    private func monthAndYearParts(for date: Date, lang: AppLanguage) -> (month: String, year: String) {
        let mf = Self.formatter(format: "MMMM", lang: lang)
        let yf = Self.formatter(format: "yyyy", lang: lang)
        return (mf.string(from: date), yf.string(from: date))
    }

    private func adjacentMonthShortName(offset: Int, lang: AppLanguage) -> String {
        let target = Calendar.current.date(byAdding: .month, value: offset, to: baseMonthDate) ?? baseMonthDate
        return Self.formatter(format: "MMM", lang: lang).string(from: target)
    }

    private func selectedDayHeading(for date: Date, lang: AppLanguage) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) {
            let str = Self.formatter(format: "d MMM", lang: lang).string(from: date)
            return "\(L.today(lang)) · \(str)"
        }
        return Self.formatter(format: "EEEE, d MMM", lang: lang).string(from: date)
    }

    private func buildMonthCells(for monthDate: Date) -> [Date?] {
        let cal = Calendar.current
        guard let range = cal.range(of: .day, in: .month, for: monthDate) else { return [] }
        let comps = cal.dateComponents([.year, .month], from: monthDate)
        guard let firstDay = cal.date(from: comps) else { return [] }
        let firstWeekday = cal.component(.weekday, from: firstDay)
        let leadingBlanks = max(0, firstWeekday - 1)

        var result: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for day in range {
            if let d = cal.date(byAdding: .day, value: day - 1, to: firstDay) {
                result.append(d)
            }
        }
        while result.count % 7 != 0 {
            result.append(nil)
        }
        return result
    }
}

private struct AgendaDateCapsuleGlassModifier: ViewModifier {
    let glassNamespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID("agenda-date-capsule", in: glassNamespace)
        } else {
            content.quranGlassCapsule(interactive: true)
        }
        #else
        content.quranGlassCapsule(interactive: true)
        #endif
    }
}

private struct AgendaSearchOrbGlassModifier: ViewModifier {
    let glassNamespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID("agenda-search-morph", in: glassNamespace)
                .glassEffectTransition(.matchedGeometry)
        } else {
            content.quranGlassOrb(interactive: true)
        }
        #else
        content.quranGlassOrb(interactive: true)
        #endif
    }
}

private struct AgendaSearchCapsuleGlassModifier: ViewModifier {
    let glassNamespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID("agenda-search-morph", in: glassNamespace)
                .glassEffectTransition(.matchedGeometry)
        } else {
            content.quranGlassCapsule(interactive: true)
        }
        #else
        content.quranGlassCapsule(interactive: true)
        #endif
    }
}

// MARK: - O(1) 120Hz Memoized Hijri & Islamic Event Cache for Smooth Handle Dragging & Swiping

private struct AgendaCachedDayMeta {
    let dayStart: Date
    let dateKey: String
    let gDay: Int
    let hDay: Int
    let hMonth: Int
    let hijriWithMonthLabel: String
    let isRamadan: Bool
    let isMajorEvent: Bool
    let isSunnahFast: Bool
}

@MainActor
private enum AgendaCalendarMemoCache {
    private static var activeSignature: String = ""
    private static var dayMap: [String: AgendaCachedDayMeta] = [:]
    private static var cachedUpcomingKey: String = ""
    private static var cachedUpcomingRows: [QuranAgendaView.UpcomingEventRow] = []

    private static func ensureSignature(store: QuranStore, lang: AppLanguage) {
        let sig = "\(store.hijriMethod.rawValue)|\(store.hijriDayOffset)|\(lang.rawValue)"
        if sig != activeSignature {
            activeSignature = sig
            dayMap.removeAll(keepingCapacity: true)
            cachedUpcomingKey = ""
            cachedUpcomingRows = []
        }
    }

    static func dayMeta(for date: Date, store: QuranStore, lang: AppLanguage) -> AgendaCachedDayMeta {
        ensureSignature(store: store, lang: lang)
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: date)
        let key = QuranStore.dateKey(for: dayStart)
        if let hit = dayMap[key] {
            return hit
        }

        let gDay = cal.component(.day, from: dayStart)
        let hComps = store.hijriComponents(for: dayStart)
        let hDay = hComps.day ?? 1
        let hMonth = hComps.month ?? 1
        let hShort = QuranStore.canonicalHijriMonthName(hMonth, short: true, language: lang)
        let ctx = store.islamicDayContext(for: dayStart)

        let built = AgendaCachedDayMeta(
            dayStart: dayStart,
            dateKey: key,
            gDay: gDay,
            hDay: hDay,
            hMonth: hMonth,
            hijriWithMonthLabel: "\(hDay) \(hShort)",
            isRamadan: hMonth == 9,
            isMajorEvent: ctx?.isMajorEvent == true,
            isSunnahFast: ctx?.isSunnahFast == true
        )
        if dayMap.count > 500 {
            dayMap.removeAll(keepingCapacity: true)
        }
        dayMap[key] = built
        return built
    }

    static func upcomingIslamicDays(
        limit: Int,
        horizonDays: Int = 45,
        store: QuranStore,
        formatterProvider: (String, AppLanguage) -> DateFormatter
    ) -> [QuranAgendaView.UpcomingEventRow] {
        let lang = store.language
        ensureSignature(store: store, lang: lang)
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        let upKey = "\(QuranStore.dateKey(for: start))|\(limit)|\(horizonDays)|\(activeSignature)"
        if upKey == cachedUpcomingKey && !cachedUpcomingRows.isEmpty {
            return cachedUpcomingRows
        }

        let mFmt = formatterProvider("MMM", lang)
        var results: [QuranAgendaView.UpcomingEventRow] = []
        var includesRamadan = false

        for offset in 0...max(35, horizonDays) {
            guard let d = cal.date(byAdding: .day, value: offset, to: start) else { continue }
            if let ctx = store.islamicDayContext(for: d), (ctx.isMajorEvent || ctx.isSunnahFast) {
                if store.isHijriRamadan(date: d) {
                    includesRamadan = true
                }
                let rel: String = {
                    if offset == 0 { return L.today(lang) }
                    if offset == 1 {
                        return L.m(lang, en: "Tomorrow", id: "Besok", nl: "Morgen", fr: "Demain", de: "Morgen", zh: "明天", ja: "明日")
                    }
                    return L.m(
                        lang,
                        en: "In \(offset)d",
                        id: "\(offset) hr lagi",
                        nl: "Over \(offset)d",
                        fr: "Dans \(offset)j",
                        de: "In \(offset)T",
                        zh: "\(offset)天后",
                        ja: "\(offset)日後"
                    )
                }()
                results.append(
                    QuranAgendaView.UpcomingEventRow(
                        date: d,
                        monthAbbrev: mFmt.string(from: d),
                        dayNum: cal.component(.day, from: d),
                        title: ctx.label,
                        isMajor: ctx.isMajorEvent,
                        relativeBadge: rel
                    )
                )
                if results.count >= limit { break }
            }
        }

        if !includesRamadan && !store.isHijriRamadan(date: start) {
            for offset in 1...360 {
                guard let d = cal.date(byAdding: .day, value: offset, to: start) else { continue }
                let h = store.hijriComponents(for: d)
                if h.month == 9 && h.day == 1 {
                    let row = QuranAgendaView.UpcomingEventRow(
                        date: d,
                        monthAbbrev: mFmt.string(from: d),
                        dayNum: cal.component(.day, from: d),
                        title: L.m(
                            lang,
                            en: "1st of Ramadan",
                            id: "1 Ramadhan",
                            nl: "1 Ramadan",
                            fr: "1er Ramadan",
                            de: "1. Ramadan",
                            zh: "斋月第一天",
                            ja: "ラマダン1日"
                        ),
                        isMajor: true,
                        relativeBadge: L.m(
                            lang,
                            en: "In \(offset)d",
                            id: "\(offset) hr lagi",
                            nl: "Over \(offset)d",
                            fr: "Dans \(offset)j",
                            de: "In \(offset)T",
                            zh: "\(offset)天后",
                            ja: "\(offset)日後"
                        )
                    )
                    if results.count >= limit {
                        results[results.count - 1] = row
                    } else {
                        results.append(row)
                    }
                    break
                }
            }
        }

        cachedUpcomingKey = upKey
        cachedUpcomingRows = results
        return results
    }
}
