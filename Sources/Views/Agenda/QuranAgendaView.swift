import SwiftUI

// MARK: - Native iOS 26 / 27 Weekly-Expandable Calendar & Integrated Buku Agenda Ramadhan (Navbar Tab 2)

struct QuranAgendaView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    // Weekly by default, smoothly expandable to full Month!
    @State private var isMonthExpanded: Bool = false
    @State private var displayedMonthOffset: Int = 0
    @State private var calendarSlideForward: Bool = true
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var newTaskTitle: String = ""
    @State private var isAddingReminder: Bool = false
    @FocusState private var isTaskInputFocused: Bool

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
        let isEN = (lang == .english)

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    // 1. Default Weekly Strip -> Expandable Full Monthly Dual Hijri-Gregorian Calendar
                    expandableCalendarCard(tokens: t, lang: lang, isEN: isEN)

                    // 2. Integrated Daily Worship, Buku Kegiatan Ramadhan, Tadarus, Kultum Notes & Checklist
                    selectedDayIntegratedAgenda(tokens: t, lang: lang, isEN: isEN)

                    // 3. Apple Calendar-Style Upcoming Islamic & Sunnah Dates (Includes Next 1 Ramadan!)
                    upcomingEventsSection(tokens: t, isEN: isEN)
                }
                .padding(.horizontal, 18)
                .padding(.top, 64)
                .padding(.bottom, 26)
                .frame(maxWidth: .infinity, alignment: .leading)
                .containerRelativeFrame(.horizontal)
            }
            .scrollDismissesKeyboard(.interactively)
            .quranStatusBarScrollBlur(extraHeight: 58)

            headerBar(tokens: t, lang: lang, isEN: isEN)
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .zIndex(12)
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab != .search {
                isTaskInputFocused = false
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

    // MARK: - Top Sticky Native Liquid Glass Header

    private func headerBar(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let todayStart = Calendar.current.startOfDay(for: Date())
        let showTodayReset = (selectedDate != todayStart || (isMonthExpanded && displayedMonthOffset != 0))
        let parts = monthAndYearParts(for: headerReferenceDate, isEN: isEN)
        let headerKey = "\(parts.month)-\(parts.year)-\(lang.rawValue)"
        let hijriSpan = visibleHijriSpanText

        return HStack(alignment: .center, spacing: 8) {
            Button {
                QuranHaptics.selection()
                isTaskInputFocused = false
                toggleCalendarExpansion()
            } label: {
                VStack(alignment: .leading, spacing: 1.5) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(parts.month)
                            .font(.system(size: 23, weight: .bold))
                            .tracking(-0.5)
                            .foregroundStyle(t.primaryInk)

                        Text(parts.year)
                            .font(.system(size: 20, weight: .regular))
                            .tracking(-0.3)
                            .foregroundStyle(t.secondaryInk)

                        Image(systemName: "chevron.down")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(t.accent)
                            .rotationEffect(.degrees(isMonthExpanded ? 180 : 0))
                            .offset(y: -1)
                    }
                    .id("hdr-\(headerKey)")
                    .transition(.blurReplace)

                    Text(hijriSpan)
                        .id("hijri-span-\(hijriSpan)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(visibleSpanTouchesRamadan ? t.softGold : t.accent)
                        .lineLimit(1)
                        .transition(.blurReplace)
                }
                .contentShape(Rectangle())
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
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                        .quranGlassCapsule(interactive: true)
                }
                .buttonStyle(.plain)
                .transition(QuranTransition.microPop)
            }

            // Hilal & Hijri Calculation Standard Orb (Bespoke Astronomical Crescent-Over-Horizon Icon!)
            Button {
                QuranHaptics.selection()
                isTaskInputFocused = false
                store.showHilalSettingsSheet = true
            } label: {
                QuranHilalHorizonIcon(
                    size: 17,
                    color: store.hijriDayOffset == 0 ? t.primaryInk : t.accent
                )
                .frame(width: 40, height: 40)
                .contentShape(Circle())
                .quranGlassOrb(interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isEN ? "Hijri & Hilal" : "Hijriah & Hilal")

            // Quick Add Reminder Orb (Sole Entry Point to Add Personal Reminders!)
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
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(t.accent)
                    .frame(width: 40, height: 40)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isEN ? "New Reminder" : "Tambah Agenda")
        }
        .animation(QuranLiquidSpring.morph, value: showTodayReset)
        .animation(QuranLiquidSpring.islandMorph, value: isMonthExpanded)
    }

    // MARK: - 1. Default Weekly Strip -> Smoothly Expandable Full Monthly Calendar

    private func expandableCalendarCard(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let weekdays = isEN
            ? ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
            : ["MIN", "SEN", "SEL", "RAB", "KAM", "JUM", "SAB"]

        return VStack(spacing: 10) {
            // Weekday Header Row (Friday subtly accented)
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { idx in
                    Text(weekdays[idx])
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(0.4)
                        .foregroundStyle(
                            idx == 5
                                ? t.accent
                                : ((idx == 0 || idx == 6) ? t.secondaryInk.opacity(0.62) : t.secondaryInk)
                        )
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 4)

            if isMonthExpanded {
                expandedMonthGrid(todayStart: todayStart, tokens: t, isEN: isEN)
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .opacity),
                            removal: AnyTransition(.blurReplace).combined(with: .opacity)
                        )
                    )
            } else {
                compactWeekStrip(todayStart: todayStart, tokens: t)
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .opacity),
                            removal: AnyTransition(.blurReplace).combined(with: .opacity)
                        )
                    )
            }

            // Interactive Bottom Grabber & Expand/Collapse Pill (Supports Both Tap & Vertical Pull!)
            Button {
                QuranHaptics.selection()
                isTaskInputFocused = false
                toggleCalendarExpansion()
            } label: {
                ZStack {
                    Capsule(style: .continuous)
                        .fill(t.strongHairline.opacity(0.75))
                        .frame(width: 34, height: 4)

                    HStack {
                        Text(selectedDualDateFooterLabel(isEN: isEN))
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk.opacity(0.86))
                            .lineLimit(1)

                        Spacer()

                        HStack(spacing: 3.5) {
                            Text(
                                isMonthExpanded
                                    ? (isEN ? "Week" : "Minggu")
                                    : (isEN ? "Month" : "Bulan")
                            )
                            .font(.system(size: 11, weight: .semibold))
                            Image(systemName: isMonthExpanded ? "chevron.up" : "chevron.down")
                                .font(.system(size: 9.5, weight: .bold))
                        }
                        .foregroundStyle(t.accent)
                    }
                }
                .padding(.horizontal, 4)
                .padding(.top, 2)
                .frame(height: 22)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .gesture(
                DragGesture(minimumDistance: 16)
                    .onEnded { val in
                        guard abs(val.translation.height) > abs(val.translation.width) else { return }
                        if val.translation.height > 20 && !isMonthExpanded {
                            QuranHaptics.selection()
                            toggleCalendarExpansion(forceExpanded: true)
                        } else if val.translation.height < -20 && isMonthExpanded {
                            QuranHaptics.selection()
                            toggleCalendarExpansion(forceExpanded: false)
                        }
                    }
            )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .quranEditorialSurface(cornerRadius: 22)
    }

    private func compactWeekStrip(todayStart: Date, tokens t: QuranThemeTokens) -> some View {
        let weekDays = buildWeekDates(containing: selectedDate)
        let weekAnchorKey = QuranStore.dateKey(for: weekDays.first ?? selectedDate)

        return HStack(spacing: 4) {
            ForEach(Array(weekDays.enumerated()), id: \.element) { idx, d in
                weekDayPill(date: d, isFirstInStrip: idx == 0, todayStart: todayStart, tokens: t)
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

    private func weekDayPill(date d: Date, isFirstInStrip: Bool, todayStart: Date, tokens t: QuranThemeTokens) -> some View {
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: d)
        let isSelected = (dayStart == selectedDate)
        let isToday = (dayStart == todayStart)
        let gDay = cal.component(.day, from: d)
        let hComps = store.hijriComponents(for: d)
        let hDay = hComps.day ?? 1
        let isRamadanDay = (hComps.month == 9)
        let hijriLabel = store.hijriCellLabel(for: d, showMonthWhenFirstOfGrid: isFirstInStrip)
        let dots = activityDotColors(for: dayStart, tokens: t)

        let pillFill: Color = {
            if isSelected {
                return isToday ? t.accent : t.primaryInk
            }
            if isToday {
                return t.accent.opacity(0.11)
            }
            return t.insetSurface.opacity(isDarkResolved ? 0.52 : 0.48)
        }()

        let numberColor: Color = {
            if isSelected {
                return isToday ? t.primaryButtonLabel : t.canvas
            }
            if isToday {
                return t.accent
            }
            return t.primaryInk
        }()

        let hijriColor: Color = {
            if isSelected {
                return (isToday ? t.primaryButtonLabel : t.canvas).opacity(0.84)
            }
            if isRamadanDay { return t.softGold }
            if hDay == 1 { return t.accent }
            return t.secondaryInk.opacity(0.72)
        }()

        return Button {
            QuranHaptics.selection()
            isTaskInputFocused = false
            withAnimation(QuranLiquidSpring.morph) {
                selectedDate = dayStart
                syncMonthOffset(to: dayStart)
            }
        } label: {
            VStack(spacing: 3) {
                Text("\(gDay)")
                    .font(.system(size: 15.5, weight: (isSelected || isToday) ? .bold : .semibold).monospacedDigit())
                    .foregroundStyle(numberColor)

                Text(hijriLabel)
                    .font(.system(size: hDay == 1 || isFirstInStrip ? 8.5 : 9.5, weight: (hDay == 1 || isRamadanDay) ? .bold : .medium).monospacedDigit())
                    .foregroundStyle(hijriColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                HStack(spacing: 2.5) {
                    if dots.isEmpty {
                        Circle()
                            .fill(Color.clear)
                            .frame(width: 4, height: 4)
                    } else {
                        ForEach(Array(dots.prefix(3).enumerated()), id: \.offset) { _, c in
                            Circle()
                                .fill(isSelected ? (isToday ? t.primaryButtonLabel : t.canvas).opacity(0.9) : c)
                                .frame(width: 4, height: 4)
                        }
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(pillFill, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(
                        isToday && !isSelected
                            ? t.accent.opacity(0.45)
                            : (isRamadanDay && !isSelected ? t.softGold.opacity(0.28) : Color.clear),
                        lineWidth: 1.0
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func expandedMonthGrid(todayStart: Date, tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let cells = buildMonthCells(for: baseMonthDate)
        let cols = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)

        return VStack(spacing: 8) {
            Divider().overlay(t.hairline)

            LazyVGrid(columns: cols, spacing: 5) {
                ForEach(Array(cells.enumerated()), id: \.offset) { _, cellDate in
                    if let d = cellDate {
                        monthDayCell(date: d, todayStart: todayStart, tokens: t)
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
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

            // Compact Adjacent Month Stepper Row
            HStack {
                Button {
                    QuranHaptics.selection()
                    stepMonth(by: -1)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 10, weight: .semibold))
                        Text(adjacentMonthShortName(offset: -1, isEN: isEN))
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .foregroundStyle(t.secondaryInk)
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    stepMonth(by: 1)
                } label: {
                    HStack(spacing: 4) {
                        Text(adjacentMonthShortName(offset: 1, isEN: isEN))
                            .font(.system(size: 11.5, weight: .medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(t.secondaryInk)
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            Divider().overlay(t.hairline)
        }
    }

    private func monthDayCell(date d: Date, todayStart: Date, tokens t: QuranThemeTokens) -> some View {
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: d)
        let isSelected = (dayStart == selectedDate)
        let isToday = (dayStart == todayStart)
        let gDay = cal.component(.day, from: d)
        let hComps = store.hijriComponents(for: d)
        let hDay = hComps.day ?? 1
        let isRamadanDay = (hComps.month == 9)
        let dots = activityDotColors(for: dayStart, tokens: t)

        let circleFill: Color = {
            if isSelected {
                return isToday ? t.accent : t.primaryInk
            }
            return .clear
        }()

        let numberColor: Color = {
            if isSelected {
                return isToday ? t.primaryButtonLabel : t.canvas
            }
            if isToday {
                return t.accent
            }
            return t.primaryInk
        }()

        return Button {
            QuranHaptics.selection()
            isTaskInputFocused = false
            withAnimation(.spring(duration: 0.24, bounce: 0.0)) {
                selectedDate = dayStart
            }
        } label: {
            VStack(spacing: 1.5) {
                ZStack {
                    Circle()
                        .fill(circleFill)
                        .frame(width: 32, height: 32)

                    Text("\(gDay)")
                        .font(.system(size: 14.5, weight: (isSelected || isToday) ? .semibold : .regular).monospacedDigit())
                        .foregroundStyle(numberColor)
                }

                HStack(spacing: 2) {
                    Text(store.hijriCellLabel(for: d, showMonthWhenFirstOfGrid: gDay == 1))
                        .font(.system(size: (hDay == 1 || gDay == 1) ? 8.0 : 9.0, weight: (hDay == 1 || isRamadanDay) ? .bold : .regular).monospacedDigit())
                        .foregroundStyle(isRamadanDay ? t.softGold : (hDay == 1 ? t.accent : t.secondaryInk.opacity(0.72)))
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
            .frame(height: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func activityDotColors(for dayStart: Date, tokens t: QuranThemeTokens) -> [Color] {
        var colors: [Color] = []
        let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)
        let key = QuranStore.dateKey(for: dayStart)
        let worship = store.worshipEntry(for: dayStart)
        let hasTasks = !(store.agendaTasksByDate[key] ?? []).isEmpty

        if store.isDateFasted(dayStart) {
            colors.append(emerald)
        }
        if worship.obligatoryCompletedCount > 0 || hasTasks {
            colors.append(t.accent)
        }
        if !worship.readPages.isEmpty
            || store.journalNotes.contains(where: { Calendar.current.isDate($0.createdAt, inSameDayAs: dayStart) })
            || store.islamicDayContext(for: dayStart)?.isMajorEvent == true {
            colors.append(t.softGold)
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
        let diff = ((targetComps.year ?? 2026) - (nowComps.year ?? 2026)) * 12
            + ((targetComps.month ?? 1) - (nowComps.month ?? 1))
        displayedMonthOffset = diff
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

    // MARK: - 2. Seamlessly Integrated Daily Worship & Childhood "Buku Kegiatan Ramadhan"

    private func selectedDayIntegratedAgenda(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let midDay = selectedDate.addingTimeInterval(12 * 3600)
        let snap = QuranPrayerCalculator.snapshot(now: midDay, presetID: store.prayerCityPresetID)
        let ctx = store.islamicDayContext(for: selectedDate)
        let inRamadan = store.isHijriRamadan(date: selectedDate)
        let hDay = store.hijriDayNumber(date: selectedDate)
        let isFasted = store.isDateFasted(selectedDate)
        let forbidden = (ctx?.isFastingForbidden == true)
        let worship = store.worshipEntry(for: selectedDate)
        let tasks = store.agendaTasks(for: selectedDate)
        let notesOnDate = store.journalNotes.filter { Calendar.current.isDate($0.createdAt, inSameDayAs: selectedDate) }

        let totalDeeds = inRamadan ? 8 : 7
        let completedDeeds: Int = {
            var count = worship.obligatoryCompletedCount
            if isFasted { count += 1 }
            if !worship.readPages.isEmpty { count += 1 }
            if inRamadan && worship.completedPrayers.contains("tarawih") { count += 1 }
            return min(totalDeeds, count)
        }()

        return VStack(alignment: .leading, spacing: 12) {
            if inRamadan {
                ramadanWorkbookHeaderCard(
                    hDay: hDay,
                    completedDeeds: completedDeeds,
                    totalDeeds: totalDeeds,
                    tokens: t,
                    isEN: isEN
                )
            } else {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedDayHeading(for: selectedDate, isEN: isEN))
                            .font(.system(size: 16, weight: .bold))
                            .tracking(-0.2)
                            .foregroundStyle(t.primaryInk)

                        Text(store.hijriDateString(date: selectedDate))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                    }

                    Spacer()

                    HStack(spacing: 5) {
                        Image(systemName: completedDeeds == totalDeeds ? "checkmark.seal.fill" : "circle.dotted")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(completedDeeds > 0 ? t.accent : t.secondaryInk)
                        Text("\(completedDeeds)/\(totalDeeds)")
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .background(t.insetSurface, in: Capsule())
                }
                .padding(.horizontal, 2)
            }

            // A. 5 Daily Obligatory Prayers + Sunnah / Tarawih / Charity Stamp Card
            dailyPrayersStampCard(
                snap: snap,
                worship: worship,
                inRamadan: inRamadan,
                tokens: t,
                lang: lang,
                isEN: isEN
            )

            // B. Integrated 2-Column Bento: Puasa (Synced w/ Fasting) + Tadarus Al-Qur'an (Auto-Synced w/ Read!)
            HStack(spacing: 10) {
                fastingIntegratedTile(
                    snap: snap,
                    ctx: ctx,
                    inRamadan: inRamadan,
                    hDay: hDay,
                    isFasted: isFasted,
                    forbidden: forbidden,
                    tokens: t,
                    isEN: isEN
                )

                tadarusIntegratedTile(
                    worship: worship,
                    tokens: t,
                    lang: lang,
                    isEN: isEN
                )
            }

            // C. Integrated Catatan Kultum / Ceramah & Tadabbur Card (100% Synced w/ Notes Journal!)
            kultumAndReflectionNotesCard(
                notesOnDate: notesOnDate,
                inRamadan: inRamadan,
                hDay: hDay,
                tokens: t,
                isEN: isEN
            )

            // D. Native Apple Reminders-Style Personal Agenda Checklist
            personalChecklistCard(tasks: tasks, tokens: t, lang: lang, isEN: isEN)
        }
    }

    private func ramadanWorkbookHeaderCard(
        hDay: Int,
        completedDeeds: Int,
        totalDeeds: Int,
        tokens t: QuranThemeTokens,
        isEN: Bool
    ) -> some View {
        let frac = Double(completedDeeds) / Double(max(1, totalDeeds))
        let isOddLastTen = (hDay >= 21 && hDay % 2 == 1)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                ZStack {
                    Circle()
                        .fill(t.softGold.opacity(isDarkResolved ? 0.22 : 0.16))
                        .frame(width: 36, height: 36)
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(t.softGold)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(
                            isEN
                                ? "Ramadan Journal · Day \(hDay)"
                                : "Buku Agenda Ramadhan · Hari ke-\(hDay)"
                        )
                        .font(.system(size: 15, weight: .bold))
                        .tracking(-0.2)
                        .foregroundStyle(t.primaryInk)

                        if isOddLastTen {
                            Text(isEN ? "Odd Night" : "Malam Ganjil")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(t.softGold)
                                .padding(.horizontal, 7)
                                .frame(height: 18)
                                .background(t.softGold.opacity(0.15), in: Capsule())
                        }
                    }

                    Text("\(selectedDayHeading(for: selectedDate, isEN: isEN)) · \(store.hijriDateString(date: selectedDate))")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                }

                Spacer(minLength: 4)

                Text("\(completedDeeds)/\(totalDeeds)")
                    .font(.system(size: 13, weight: .bold).monospacedDigit())
                    .foregroundStyle(t.softGold)
                    .padding(.horizontal, 10)
                    .frame(height: 27)
                    .background(t.softGold.opacity(0.14), in: Capsule())
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(t.insetSurface)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [t.accent, t.softGold],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(completedDeeds > 0 ? 10 : 0, geo.size.width * frac))
                        .animation(QuranLiquidSpring.morph, value: frac)
                }
            }
            .frame(height: 4.5)
        }
        .padding(14)
        .quranEditorialSurface(cornerRadius: 18)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(t.softGold.opacity(0.32), lineWidth: 0.9)
        )
    }

    private func dailyPrayersStampCard(
        snap: PrayerSnapshot,
        worship: DailyWorshipEntry,
        inRamadan: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isEN: Bool
    ) -> some View {
        let fardhuSpecs: [(id: String, kind: PrayerKind, time: Date)] = snap.todayEntries
            .filter(\.kind.isObligatory)
            .map { ($0.kind.rawValue, $0.kind, $0.time) }

        var sunnahSpecs: [(id: String, label: String, isGold: Bool)] = []
        if inRamadan {
            sunnahSpecs.append(("tarawih", "Tarawih", true))
        }
        sunnahSpecs.append(("tahajjud", "Tahajjud", false))
        sunnahSpecs.append(("dhuha", "Dhuha", false))

        return VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center) {
                HStack(spacing: 6) {
                    Text(isEN ? "Daily Prayers" : "Sholat & Amalan")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)

                    Text("\(worship.obligatoryCompletedCount)/5")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(worship.obligatoryCompletedCount == 5 ? t.primaryButtonLabel : t.accent)
                        .padding(.horizontal, 7)
                        .frame(height: 19)
                        .background(
                            worship.obligatoryCompletedCount == 5 ? t.accent : t.accent.opacity(0.12),
                            in: Capsule()
                        )
                }

                Spacer()

                Button {
                    QuranHaptics.light()
                    store.openPrayerTimesPage()
                } label: {
                    HStack(spacing: 3) {
                        Text(isEN ? "Schedule" : "Jadwal")
                            .font(.system(size: 11.5, weight: .semibold))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9.5, weight: .bold))
                    }
                    .foregroundStyle(t.accent)
                }
                .buttonStyle(.plain)
            }

            // 5-Column Fardhu Prayer Stamp Grid
            HStack(spacing: 6) {
                ForEach(fardhuSpecs, id: \.id) { spec in
                    let done = worship.completedPrayers.contains(spec.id)
                    Button {
                        withAnimation(QuranLiquidSpring.morph) {
                            store.toggleWorshipPrayer(spec.id, for: selectedDate)
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(done ? t.primaryButtonLabel : t.accent)

                            Text(spec.kind.title(for: lang))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(done ? t.primaryButtonLabel : t.primaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)

                            Text(snap.formattedTime(spec.time))
                                .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(done ? t.primaryButtonLabel.opacity(0.84) : t.secondaryInk)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8.5)
                        .background(
                            done ? t.accent : t.insetSurface.opacity(isDarkResolved ? 0.72 : 0.65),
                            in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider().overlay(t.hairline)

            // Sunnah & Sedekah Pills Row
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(sunnahSpecs, id: \.id) { item in
                        let done = worship.completedPrayers.contains(item.id)
                        let activeTint = item.isGold ? t.softGold : t.accent
                        Button {
                            withAnimation(QuranLiquidSpring.morph) {
                                store.toggleWorshipPrayer(item.id, for: selectedDate)
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: done ? "checkmark.circle.fill" : (item.isGold ? "moon.stars" : "circle"))
                                    .font(.system(size: 11.5, weight: .semibold))
                                Text(item.label)
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundStyle(done ? (item.isGold ? Color.black.opacity(0.86) : t.primaryButtonLabel) : (item.isGold ? t.softGold : t.primaryInk))
                            .padding(.horizontal, 11)
                            .frame(height: 30)
                            .background(
                                done
                                    ? activeTint
                                    : (item.isGold ? t.softGold.opacity(0.13) : t.insetSurface),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    // Charity / Sedekah Stamp Pill
                    Button {
                        withAnimation(QuranLiquidSpring.morph) {
                            store.toggleDailyCharity(for: selectedDate)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: worship.charityDone ? "checkmark.circle.fill" : "heart")
                                .font(.system(size: 11.5, weight: .semibold))
                            Text(isEN ? "Charity" : "Sedekah")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(worship.charityDone ? t.primaryButtonLabel : t.primaryInk)
                        .padding(.horizontal, 11)
                        .frame(height: 30)
                        .background(worship.charityDone ? t.accent : t.insetSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func fastingIntegratedTile(
        snap: PrayerSnapshot,
        ctx: QuranStore.IslamicDayContext?,
        inRamadan: Bool,
        hDay: Int,
        isFasted: Bool,
        forbidden: Bool,
        tokens t: QuranThemeTokens,
        isEN: Bool
    ) -> some View {
        let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)
        let subtitle: String = {
            if forbidden {
                return isEN ? "No fasting day" : "Hari tidak puasa"
            }
            if inRamadan {
                return isEN ? "Ramadan Day \(hDay)" : "Ramadhan ke-\(hDay)"
            }
            if let ctx, ctx.isSunnahFast {
                return ctx.label
            }
            return isEN ? "Sunnah / Qadha" : "Sunnah / Qadha"
        }()

        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(isFasted ? emerald : (inRamadan ? t.softGold : t.accent))

                Text(isEN ? "Fasting" : "Puasa")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                Spacer()

                Button {
                    QuranHaptics.light()
                    store.showFastingSheet = true
                } label: {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(t.secondaryInk)
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(subtitle)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(forbidden ? Color.orange : t.primaryInk)
                    .lineLimit(1)

                Text("Imsak \(snap.formattedTime(snap.imsakTime)) · Maghrib \(snap.formattedTime(snap.maghribTime))")
                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 0)

            if forbidden {
                Text(isEN ? "Eid / Tashreeq" : "Hari Raya / Tasyrik")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.orange)
                    .frame(maxWidth: .infinity)
                    .frame(height: 32)
                    .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                Button {
                    withAnimation(QuranLiquidSpring.morph) {
                        store.toggleFastLogged(for: selectedDate)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: isFasted ? "checkmark.circle.fill" : "plus.circle")
                            .font(.system(size: 12, weight: .semibold))
                        Text(
                            isFasted
                                ? (isEN ? "Fasting Logged" : "Tercatat Puasa")
                                : (isEN ? "Log Fast" : "Catat Puasa")
                        )
                        .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(isFasted ? Color.white : t.accent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 32)
                    .background(
                        isFasted ? emerald : t.accent.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, minHeight: 124, alignment: .topLeading)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func tadarusIntegratedTile(
        worship: DailyWorshipEntry,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isEN: Bool
    ) -> some View {
        let pagesDone = worship.readPages.count
        let goal = max(1, store.dailyPageGoal)
        let frac = min(1.0, Double(pagesDone) / Double(goal))
        let targetSurahNum = worship.lastSurahNumber ?? store.lastRead?.surahNumber ?? 1
        let targetAyahNum = worship.lastAyahNumber ?? store.lastRead?.ayahNumber ?? 1
        let surahTitle: String = {
            if let s = repository.surah(targetSurahNum) {
                return store.isTranslationOnlyActive ? s.meaning(for: lang) : s.name
            }
            return "Al-Fatihah"
        }()

        return Button {
            QuranHaptics.light()
            store.openLastRead()
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Image(systemName: "book.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(pagesDone >= goal ? t.softGold : t.accent)

                    Text(isEN ? "Tadarus" : "Tadarus")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(t.primaryInk)

                    Spacer()

                    Text("\(pagesDone)/\(goal) \(L.pagesUnit(lang))")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(pagesDone >= goal ? t.softGold : t.accent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("\(surahTitle) : \(targetAyahNum)")
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(pagesDone >= goal ? t.softGold : t.accent)
                                .frame(width: max(pagesDone > 0 ? 7 : 0, geo.size.width * frac))
                        }
                    }
                    .frame(height: 4)
                }

                Spacer(minLength: 0)

                HStack(spacing: 4) {
                    Text(isEN ? "Continue Reading" : "Lanjut Tadarus")
                        .font(.system(size: 12, weight: .semibold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9.5, weight: .bold))
                }
                .foregroundStyle(t.accent)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .background(t.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .padding(13)
            .frame(maxWidth: .infinity, minHeight: 124, alignment: .topLeading)
            .quranEditorialSurface(cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }

    private func kultumAndReflectionNotesCard(
        notesOnDate: [QuranJournalNote],
        inRamadan: Bool,
        hDay: Int,
        tokens t: QuranThemeTokens,
        isEN: Bool
    ) -> some View {
        let heading = inRamadan
            ? (isEN ? "Sermon & Tadabbur Notes" : "Catatan Kultum & Tadabbur")
            : (isEN ? "Reflection Notes" : "Catatan & Tadabbur")

        let writeCTA = inRamadan
            ? (isEN ? "Write Day \(hDay) Sermon or Reflection" : "Tulis Catatan Kultum / Tadabbur")
            : (isEN ? "Write Daily Reflection" : "Tulis Catatan Tadabbur")

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "text.book.closed.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.softGold)
                    Text(heading)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                }

                Spacer()

                if !notesOnDate.isEmpty {
                    Text("\(notesOnDate.count)")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(t.softGold)
                        .padding(.horizontal, 7)
                        .frame(height: 19)
                        .background(t.softGold.opacity(0.14), in: Capsule())
                }
            }

            if !notesOnDate.isEmpty {
                VStack(spacing: 7) {
                    ForEach(notesOnDate) { note in
                        Button {
                            QuranHaptics.light()
                            store.openOrCreateAgendaNote(for: selectedDate, existingNote: note)
                        } label: {
                            HStack(spacing: 10) {
                                RoundedRectangle(cornerRadius: 2, style: .continuous)
                                    .fill(t.softGold)
                                    .frame(width: 3, height: 32)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(note.title.isEmpty ? (isEN ? "Journal Note" : "Catatan Jurnal") : note.title)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)
                                        .lineLimit(1)

                                    if !note.body.isEmpty {
                                        Text(note.body.replacingOccurrences(of: "\n", with: " "))
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(t.secondaryInk)
                                            .lineLimit(1)
                                    } else {
                                        Text(note.createdAt.formatted(date: .omitted, time: .shortened))
                                            .font(.system(size: 11).monospacedDigit())
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                }

                                Spacer(minLength: 4)

                                if let firstQuote = note.quotedVerses.first {
                                    Text("QS. \(firstQuote.referenceBadge)")
                                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.accent)
                                        .padding(.horizontal, 7.5)
                                        .frame(height: 21)
                                        .background(t.accent.opacity(0.11), in: Capsule())
                                }

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.6))
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 9)
                            .background(t.insetSurface.opacity(0.6), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Button {
                QuranHaptics.selection()
                store.openOrCreateAgendaNote(for: selectedDate)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 12.5, weight: .semibold))
                    Text(writeCTA)
                        .font(.system(size: 12.5, weight: .semibold))
                    Spacer()
                    Text(L.tabSaved(store.language))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(t.secondaryInk)
                }
                .foregroundStyle(t.primaryInk)
                .padding(.horizontal, 12)
                .frame(height: 36)
                .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .quranEditorialSurface(cornerRadius: 18)
    }

    @ViewBuilder
    private func personalChecklistCard(
        tasks: [AgendaTaskItem],
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isEN: Bool
    ) -> some View {
        let showComposer = isAddingReminder || isTaskInputFocused || !newTaskTitle.isEmpty
        if !tasks.isEmpty || showComposer {
            VStack(spacing: 0) {
                ForEach(Array(tasks.enumerated()), id: \.element.id) { idx, item in
                    HStack(spacing: 12) {
                        Button {
                            withAnimation(QuranLiquidSpring.morph) {
                                store.toggleAgendaTask(id: item.id, for: selectedDate)
                            }
                        } label: {
                            Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 20, weight: .regular))
                                .foregroundStyle(item.isCompleted ? t.accent : t.secondaryInk.opacity(0.45))
                                .contentTransition(.symbolEffect(.replace))
                        }
                        .buttonStyle(.plain)

                        Text(item.title)
                            .font(.system(size: 14.5))
                            .strikethrough(item.isCompleted, color: t.secondaryInk.opacity(0.6))
                            .foregroundStyle(item.isCompleted ? t.secondaryInk : t.primaryInk)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Button {
                            withAnimation(QuranLiquidSpring.morph) {
                                store.deleteAgendaTask(id: item.id, for: selectedDate)
                            }
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(t.secondaryInk.opacity(0.35))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 46)

                    if idx < tasks.count - 1 || showComposer {
                        Divider()
                            .overlay(t.hairline)
                            .padding(.leading, 46)
                    }
                }

                // Temporary Inline Composer (Appears ONLY When Top-Right `+` Orb Is Pressed — Zero Permanent Bottom Button!)
                if showComposer {
                    HStack(spacing: 12) {
                        Image(systemName: "circle.dotted")
                            .font(.system(size: 20, weight: .regular))
                            .foregroundStyle(t.accent)

                        TextField(
                            isEN ? "Write reminder" : "Tulis agenda",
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
                                Text(isEN ? "Add" : "Tambah")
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
                    .frame(height: 46)
                    .transition(QuranTransition.glassReveal)
                }
            }
            .quranEditorialSurface(cornerRadius: 18)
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

    // MARK: - 3. Native Apple Calendar-Style Upcoming Dates (Includes Next 1 Ramadan Landmark!)

    private func upcomingEventsSection(tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let upcoming = upcomingIslamicDays(limit: 5)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(isEN ? "Upcoming" : "Terdekat")
                    .font(.system(size: 15, weight: .bold))
                    .tracking(-0.2)
                    .foregroundStyle(t.primaryInk)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    store.showHilalSettingsSheet = true
                } label: {
                    Text(store.hijriMethod.shortTitle(for: store.language))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 2)

            VStack(spacing: 0) {
                ForEach(Array(upcoming.enumerated()), id: \.offset) { idx, item in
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

                            Spacer(minLength: 6)

                            Text(item.relativeBadge)
                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                .foregroundStyle(item.isMajor ? t.softGold : t.secondaryInk)
                                .padding(.horizontal, 8.5)
                                .frame(height: 23)
                                .background(item.isMajor ? t.softGold.opacity(0.13) : t.insetSurface, in: Capsule())
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if idx < upcoming.count - 1 {
                        Divider()
                            .overlay(t.hairline)
                            .padding(.leading, 62)
                    }
                }
            }
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: - Formatting & Calendar Helpers

    private struct UpcomingEventRow {
        let date: Date
        let monthAbbrev: String
        let dayNum: Int
        let title: String
        let isMajor: Bool
        let relativeBadge: String
    }

    private func upcomingIslamicDays(limit: Int) -> [UpcomingEventRow] {
        let cal = Calendar.current
        let isEN = (store.language == .english)
        let start = cal.startOfDay(for: Date())
        let mFmt = DateFormatter()
        mFmt.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
        mFmt.dateFormat = "MMM"

        var results: [UpcomingEventRow] = []
        var includesRamadan = false

        for offset in 0...35 {
            guard let d = cal.date(byAdding: .day, value: offset, to: start) else { continue }
            if let ctx = store.islamicDayContext(for: d), (ctx.isMajorEvent || ctx.isSunnahFast) {
                if store.isHijriRamadan(date: d) {
                    includesRamadan = true
                }
                let rel: String = {
                    if offset == 0 { return isEN ? "Today" : "Hari Ini" }
                    if offset == 1 { return isEN ? "Tomorrow" : "Besok" }
                    return isEN ? "In \(offset)d" : "\(offset) hr lagi"
                }()
                results.append(
                    UpcomingEventRow(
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

        // Always surface the next 1 Ramadan landmark at the bottom of Upcoming when outside Ramadan!
        if !includesRamadan && !store.isHijriRamadan(date: start) {
            for offset in 1...360 {
                guard let d = cal.date(byAdding: .day, value: offset, to: start) else { continue }
                let h = store.hijriComponents(for: d)
                if h.month == 9 && h.day == 1 {
                    let row = UpcomingEventRow(
                        date: d,
                        monthAbbrev: mFmt.string(from: d),
                        dayNum: cal.component(.day, from: d),
                        title: isEN ? "1st of Ramadan · Buku Agenda" : "1 Ramadhan · Buku Agenda",
                        isMajor: true,
                        relativeBadge: isEN ? "In \(offset)d" : "\(offset) hr lagi"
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

        return results
    }

    private func buildWeekDates(containing date: Date) -> [Date] {
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: date)
        let weekday = cal.component(.weekday, from: dayStart) // 1 = Sun ... 7 = Sat
        let sundayOffset = -(weekday - 1)
        let sunday = cal.date(byAdding: .day, value: sundayOffset, to: dayStart) ?? dayStart
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: sunday) }
    }

    private static let cachedFormattersLock = NSLock()
    private static var cachedFormatters: [String: DateFormatter] = [:]

    private static func formatter(format: String, isEN: Bool) -> DateFormatter {
        let key = "\(isEN ? "en" : "id")|\(format)"
        cachedFormattersLock.lock()
        defer { cachedFormattersLock.unlock() }
        if let existing = cachedFormatters[key] {
            return existing
        }
        let f = DateFormatter()
        f.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
        f.dateFormat = format
        cachedFormatters[key] = f
        return f
    }

    private func selectedDualDateFooterLabel(isEN: Bool) -> String {
        let gStr = Self.formatter(format: "d MMM", isEN: isEN).string(from: selectedDate)
        let hComps = store.hijriComponents(for: selectedDate)
        let hDay = hComps.day ?? 1
        let hMonth = QuranStore.canonicalHijriMonthName(hComps.month ?? 1, short: false, language: store.language)
        return "\(gStr) · \(hDay) \(hMonth)"
    }

    private func selectedWeekRangeLabel(isEN: Bool) -> String {
        let days = buildWeekDates(containing: selectedDate)
        guard let first = days.first, let last = days.last else { return "" }
        let cal = Calendar.current
        if cal.component(.month, from: first) == cal.component(.month, from: last) {
            let mStr = Self.formatter(format: "MMM", isEN: isEN).string(from: first)
            return "\(cal.component(.day, from: first))–\(cal.component(.day, from: last)) \(mStr)"
        } else {
            let f = Self.formatter(format: "d MMM", isEN: isEN)
            return "\(f.string(from: first)) – \(f.string(from: last))"
        }
    }

    private func monthAndYearParts(for date: Date, isEN: Bool) -> (month: String, year: String) {
        let mf = Self.formatter(format: "MMMM", isEN: isEN)
        let yf = Self.formatter(format: "yyyy", isEN: isEN)
        return (mf.string(from: date), yf.string(from: date))
    }

    private func adjacentMonthShortName(offset: Int, isEN: Bool) -> String {
        let target = Calendar.current.date(byAdding: .month, value: offset, to: baseMonthDate) ?? baseMonthDate
        return Self.formatter(format: "MMM", isEN: isEN).string(from: target)
    }

    private func selectedDayHeading(for date: Date, isEN: Bool) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) {
            let str = Self.formatter(format: "d MMM", isEN: isEN).string(from: date)
            return (isEN ? "Today · " : "Hari Ini · ") + str
        }
        return Self.formatter(format: "EEEE, d MMM", isEN: isEN).string(from: date)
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
