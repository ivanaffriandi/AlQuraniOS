import SwiftUI

// MARK: - Native iOS 26 / 27 Calendar & Reminders-Style Agenda Workspace (Navbar Tab 2)

struct QuranAgendaView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    @State private var displayedMonthOffset: Int = 0
    @State private var monthSlideForward: Bool = true
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var newTaskTitle: String = ""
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

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    // 1. Open Native iOS Month Calendar Grid (Clean Circular Selection, Swipe Left/Right Months!)
                    nativeMonthCalendarSection(tokens: t, isEN: isEN)

                    // 2. Selected Day Schedule, Fasting Event & Native Reminders Checklist
                    selectedDayScheduleSection(tokens: t, lang: lang, isEN: isEN)

                    // 3. Apple Calendar-Style Upcoming Islamic & Sunnah Dates
                    upcomingEventsSection(tokens: t, isEN: isEN)
                }
                .padding(.horizontal, 18)
                .padding(.top, 64)
                .padding(.bottom, 26)
                .frame(maxWidth: .infinity, alignment: .leading)
                .containerRelativeFrame(.horizontal)
            }
            .scrollDismissesKeyboard(.interactively)
            .quranStatusBarScrollBlur()

            headerBar(tokens: t, lang: lang, isEN: isEN)
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .zIndex(12)
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab != .search {
                isTaskInputFocused = false
            }
        }
    }

    // MARK: - Top Native Liquid Glass Header

    private func headerBar(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let todayStart = Calendar.current.startOfDay(for: Date())
        let showTodayReset = (displayedMonthOffset != 0 || selectedDate != todayStart)
        let parts = monthAndYearParts(for: baseMonthDate, isEN: isEN)

        return HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(parts.month)
                        .font(.system(size: 24, weight: .bold))
                        .tracking(-0.5)
                        .foregroundStyle(t.primaryInk)
                    Text(parts.year)
                        .font(.system(size: 22, weight: .regular))
                        .tracking(-0.3)
                        .foregroundStyle(t.secondaryInk)
                }
                .id("hdr-month-\(displayedMonthOffset)-\(lang.rawValue)")
                .transition(.blurReplace)

                Text(store.hijriMonthYearString(for: baseMonthDate))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(t.accent)
            }

            Spacer(minLength: 4)

            if showTodayReset {
                Button {
                    QuranHaptics.selection()
                    isTaskInputFocused = false
                    monthSlideForward = (displayedMonthOffset < 0)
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

            // Hilal & Hijri Calculation Standard Orb
            Button {
                QuranHaptics.selection()
                isTaskInputFocused = false
                store.showHilalSettingsSheet = true
            } label: {
                Image(systemName: "moon.stars")
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(store.hijriDayOffset == 0 ? t.primaryInk : t.accent)
                    .frame(width: 40, height: 40)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isEN ? "Hijri & Hilal" : "Hijriah & Hilal")

            // Quick Add Reminder Orb (Focuses Native Inline Reminder Row!)
            Button {
                QuranHaptics.soft()
                isTaskInputFocused = true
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
        .animation(QuranLiquidSpring.morph, value: displayedMonthOffset)
    }

    // MARK: - Open Native iOS Month Calendar Grid (No Heavy Outer Box!)

    private func nativeMonthCalendarSection(tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let cal = Calendar.current
        let weekdays = isEN ? ["S", "M", "T", "W", "T", "F", "S"] : ["M", "S", "S", "R", "K", "J", "S"]
        let cells = buildMonthCells(for: baseMonthDate)
        let cols = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
        let todayStart = cal.startOfDay(for: Date())

        return VStack(spacing: 10) {
            // Weekday Initials + Subtle Month Chevron Controls
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { idx in
                    Text(weekdays[idx])
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(idx == 0 || idx == 6 ? t.secondaryInk.opacity(0.65) : t.secondaryInk)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 6)

            Divider().overlay(t.hairline)

            // Circular iOS Calendar Day Grid
            LazyVGrid(columns: cols, spacing: 6) {
                ForEach(Array(cells.enumerated()), id: \.offset) { _, cellDate in
                    if let d = cellDate {
                        dayCell(date: d, todayStart: todayStart, tokens: t)
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                    }
                }
            }
            .id("cal-grid-\(displayedMonthOffset)")
            .transition(
                .asymmetric(
                    insertion: .move(edge: monthSlideForward ? .trailing : .leading).combined(with: .opacity),
                    removal: .move(edge: monthSlideForward ? .leading : .trailing).combined(with: .opacity)
                )
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 24)
                    .onEnded { val in
                        guard abs(val.translation.width) > abs(val.translation.height),
                              abs(val.translation.width) > 36 else { return }
                        QuranHaptics.selection()
                        if val.translation.width < 0 {
                            stepMonth(by: 1)
                        } else {
                            stepMonth(by: -1)
                        }
                    }
            )

            // Subtle Month Navigation Footer Strip + Bottom Hairline
            HStack {
                Button {
                    QuranHaptics.selection()
                    stepMonth(by: -1)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text(adjacentMonthShortName(offset: -1, isEN: isEN))
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(t.secondaryInk)
                    .padding(.vertical, 4)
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
                            .font(.system(size: 12, weight: .medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10.5, weight: .semibold))
                    }
                    .foregroundStyle(t.secondaryInk)
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            Divider().overlay(t.hairline)
        }
    }

    private func dayCell(date d: Date, todayStart: Date, tokens t: QuranThemeTokens) -> some View {
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: d)
        let isSelected = (dayStart == selectedDate)
        let isToday = (dayStart == todayStart)
        let gDay = cal.component(.day, from: d)
        let hDay = store.hijriComponents(for: d).day ?? 1
        let isFasted = store.isDateFasted(d)
        let hasTasks = !(store.agendaTasksByDate[QuranStore.dateKey(for: d)] ?? []).isEmpty
        let ctx = store.islamicDayContext(for: d)

        // Authentic Apple Calendar Selection Colors:
        // - Today + Selected: Accent filled circle, white/button label text
        // - Other Day + Selected: PrimaryInk filled circle, canvas-colored text
        // - Today + Unselected: Accent text, no fill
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

        let dotColor: Color? = {
            if hasTasks { return t.accent }
            if isFasted { return Color(red: 0.16, green: 0.72, blue: 0.48) }
            if ctx?.isMajorEvent == true { return t.softGold }
            if ctx?.isSunnahFast == true { return t.secondaryInk.opacity(0.45) }
            return nil
        }()

        return Button {
            QuranHaptics.selection()
            isTaskInputFocused = false
            withAnimation(.spring(duration: 0.24, bounce: 0.0)) {
                selectedDate = dayStart
            }
        } label: {
            VStack(spacing: 2) {
                ZStack {
                    Circle()
                        .fill(circleFill)
                        .frame(width: 34, height: 34)

                    Text("\(gDay)")
                        .font(.system(size: 15, weight: (isSelected || isToday) ? .semibold : .regular).monospacedDigit())
                        .foregroundStyle(numberColor)
                }

                HStack(spacing: 3) {
                    Text("\(hDay)")
                        .font(.system(size: 9.5, weight: hDay == 1 ? .bold : .regular).monospacedDigit())
                        .foregroundStyle(hDay == 1 ? t.accent : t.secondaryInk.opacity(0.68))

                    if let dotColor {
                        Circle()
                            .fill(dotColor)
                            .frame(width: 4, height: 4)
                    }
                }
                .frame(height: 11)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func stepMonth(by delta: Int) {
        monthSlideForward = (delta > 0)
        withAnimation(.spring(duration: 0.34, bounce: 0.0)) {
            displayedMonthOffset += delta
        }
    }

    // MARK: - Selected Day Schedule & Apple Reminders-Style Checklist

    private func selectedDayScheduleSection(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let midDay = selectedDate.addingTimeInterval(12 * 3600)
        let snap = QuranPrayerCalculator.snapshot(now: midDay, presetID: store.prayerCityPresetID)
        let ctx = store.islamicDayContext(for: selectedDate)
        let isFasted = store.isDateFasted(selectedDate)
        let forbidden = (ctx?.isFastingForbidden == true)
        let tasks = store.agendaTasks(for: selectedDate)
        let notesOnDate = store.journalNotes.filter { Calendar.current.isDate($0.createdAt, inSameDayAs: selectedDate) }

        return VStack(alignment: .leading, spacing: 12) {
            // Clean Day Title Row
            HStack(alignment: .firstTextBaseline) {
                Text(selectedDayHeading(for: selectedDate, isEN: isEN))
                    .font(.system(size: 16, weight: .bold))
                    .tracking(-0.2)
                    .foregroundStyle(t.primaryInk)

                Spacer()

                Text(store.hijriDateString(date: selectedDate))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
            }
            .padding(.horizontal, 2)

            // 1. Apple Calendar-Style All-Day Worship / Fasting Event Row (With Iconic Leading Vertical Color Bar!)
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(forbidden ? Color.orange : (ctx?.isMajorEvent == true ? t.softGold : t.accent))
                    .frame(width: 3.5, height: 36)

                VStack(alignment: .leading, spacing: 2.5) {
                    Text(ctx?.label ?? (isEN ? "Fasting & Worship Schedule" : "Jadwal Puasa & Ibadah"))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(forbidden ? Color.orange : t.primaryInk)
                        .lineLimit(1)

                    Text("Imsak \(snap.formattedTime(snap.imsakTime)) · \(PrayerKind.fajr.title(for: lang)) \(snap.formattedTime(snap.fajrTime)) · Maghrib \(snap.formattedTime(snap.maghribTime))")
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                if !forbidden {
                    Button {
                        withAnimation(QuranLiquidSpring.morph) {
                            store.toggleFastLogged(for: selectedDate)
                        }
                    } label: {
                        HStack(spacing: 4.5) {
                            Image(systemName: isFasted ? "checkmark" : "moon.stars")
                                .font(.system(size: 10.5, weight: .bold))
                            Text(isFasted ? (isEN ? "Fasting" : "Puasa") : (isEN ? "Fast" : "Puasa"))
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(isFasted ? t.primaryButtonLabel : t.accent)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(isFasted ? t.accent : t.accent.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .quranEditorialSurface(cornerRadius: 16)

            // 2. Journal Notes Linked to This Date (If Any)
            ForEach(notesOnDate) { note in
                Button {
                    QuranHaptics.light()
                    store.selectedTab = .bookmarks
                } label: {
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(t.softGold)
                            .frame(width: 3.5, height: 32)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(note.title.isEmpty ? (isEN ? "Journal Note" : "Catatan Jurnal") : note.title)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                            Text(note.createdAt.formatted(date: .omitted, time: .shortened))
                                .font(.system(size: 11.5).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }

                        Spacer()

                        Image(systemName: "note.text")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(t.softGold)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .quranEditorialSurface(cornerRadius: 16)
                }
                .buttonStyle(.plain)
            }

            // 3. Native Apple Reminders-Style Inset Grouped Checklist
            VStack(spacing: 0) {
                ForEach(tasks) { item in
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
                    .frame(minHeight: 48)

                    Divider()
                        .overlay(t.hairline)
                        .padding(.leading, 46)
                }

                // Seamless Inline Apple Reminders "+ New Reminder" Row
                HStack(spacing: 12) {
                    Image(systemName: isTaskInputFocused ? "circle.dotted" : "plus.circle.fill")
                        .font(.system(size: 20, weight: .regular))
                        .foregroundStyle(t.accent)

                    TextField(
                        isEN ? "New Reminder" : "Agenda Baru",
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
                    } else if isTaskInputFocused {
                        Button {
                            isTaskInputFocused = false
                        } label: {
                            Text(L.doneLabel(lang))
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 48)
                .contentShape(Rectangle())
                .onTapGesture {
                    isTaskInputFocused = true
                }
            }
            .quranEditorialSurface(cornerRadius: 16)
        }
    }

    private func submitNewReminder() {
        let clean = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else {
            isTaskInputFocused = false
            return
        }
        withAnimation(QuranLiquidSpring.morph) {
            store.addAgendaTask(title: clean, for: selectedDate)
            newTaskTitle = ""
        }
    }

    // MARK: - Native Apple Calendar-Style Upcoming Dates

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
                        let curComps = cal.dateComponents([.year, .month], from: Date())
                        let targetComps = cal.dateComponents([.year, .month], from: item.date)
                        let monthDiff = ((targetComps.year ?? 2026) - (curComps.year ?? 2026)) * 12
                            + ((targetComps.month ?? 1) - (curComps.month ?? 1))
                        monthSlideForward = (monthDiff >= displayedMonthOffset)
                        withAnimation(QuranLiquidSpring.morph) {
                            displayedMonthOffset = monthDiff
                            selectedDate = cal.startOfDay(for: item.date)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            // Native Calendar Mini Date Block (MONTH / DAY)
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
                                .foregroundStyle(t.secondaryInk)
                                .padding(.horizontal, 8.5)
                                .frame(height: 23)
                                .background(t.insetSurface, in: Capsule())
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
            .quranEditorialSurface(cornerRadius: 16)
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
        for offset in 0...35 {
            guard let d = cal.date(byAdding: .day, value: offset, to: start) else { continue }
            if let ctx = store.islamicDayContext(for: d), (ctx.isMajorEvent || ctx.isSunnahFast) {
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
        return results
    }

    private func monthAndYearParts(for date: Date, isEN: Bool) -> (month: String, year: String) {
        let loc = Locale(identifier: isEN ? "en_US" : "id_ID")
        let mf = DateFormatter()
        mf.locale = loc
        mf.dateFormat = "MMMM"
        let yf = DateFormatter()
        yf.locale = loc
        yf.dateFormat = "yyyy"
        return (mf.string(from: date), yf.string(from: date))
    }

    private func adjacentMonthShortName(offset: Int, isEN: Bool) -> String {
        let target = Calendar.current.date(byAdding: .month, value: offset, to: baseMonthDate) ?? baseMonthDate
        let f = DateFormatter()
        f.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
        f.dateFormat = "MMM"
        return f.string(from: target)
    }

    private func selectedDayHeading(for date: Date, isEN: Bool) -> String {
        let cal = Calendar.current
        let f = DateFormatter()
        f.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
        if cal.isDateInToday(date) {
            f.dateFormat = "d MMM"
            return (isEN ? "Today · " : "Hari Ini · ") + f.string(from: date)
        }
        f.dateFormat = "EEEE, d MMM"
        return f.string(from: date)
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
