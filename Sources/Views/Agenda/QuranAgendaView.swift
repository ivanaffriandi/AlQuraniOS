import SwiftUI

// MARK: - Dedicated Agenda & Dual Hijri–Gregorian Calendar Tab (Navbar Tab 2)

struct QuranAgendaView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme

    @State private var displayedMonthOffset: Int = 0
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var newTaskTitle: String = ""
    @FocusState private var isTaskInputFocused: Bool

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
                VStack(alignment: .leading, spacing: 15) {
                    // 1. Dual Hijri–Gregorian Month Calendar Card
                    calendarMonthCard(tokens: t, lang: lang, isEN: isEN)

                    // 2. Selected Date Agenda, Fasting Log & Astronomical Schedule
                    selectedDayAgendaCard(tokens: t, lang: lang, isEN: isEN)

                    // 3. Upcoming Sunnah Fasting & Islamic Dates
                    upcomingAgendaCard(tokens: t, isEN: isEN)
                }
                .padding(.horizontal, 18)
                .padding(.top, 60)
                .padding(.bottom, 22)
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

    private func headerBar(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let todayStart = Calendar.current.startOfDay(for: Date())
        let showTodayReset = (displayedMonthOffset != 0 || selectedDate != todayStart)

        return HStack(spacing: 10) {
            Text(L.tabAgenda(lang))
                .font(.system(size: 24, weight: .semibold))
                .tracking(-0.45)
                .foregroundStyle(t.primaryInk)

            Spacer()

            if showTodayReset {
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        displayedMonthOffset = 0
                        selectedDate = todayStart
                    }
                } label: {
                    Text(L.today(lang))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 13)
                        .frame(height: 36)
                        .quranGlassCapsule(interactive: true)
                }
                .buttonStyle(.plain)
                .transition(QuranTransition.microPop)
            }

            // Hilal & Hijri Method Adjustment Orb
            Button {
                QuranHaptics.selection()
                isTaskInputFocused = false
                store.showHilalSettingsSheet = true
            } label: {
                Image(systemName: "moon.stars")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(store.hijriDayOffset == 0 ? t.primaryInk : t.accent)
                    .frame(width: 42, height: 42)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isEN ? "Hijri & Hilal" : "Hijriah & Hilal")
        }
        .animation(QuranLiquidSpring.morph, value: showTodayReset)
    }

    private func calendarMonthCard(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let cal = Calendar.current
        let weekdays = isEN ? ["S", "M", "T", "W", "T", "F", "S"] : ["M", "S", "S", "R", "K", "J", "S"]
        let cells = buildMonthCells(for: baseMonthDate)
        let cols = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
        let todayStart = cal.startOfDay(for: Date())

        return VStack(spacing: 12) {
            // Month Switcher Row
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(gregorianMonthTitle(for: baseMonthDate, isEN: isEN))
                        .font(.system(size: 17, weight: .bold))
                        .tracking(-0.3)
                        .foregroundStyle(t.primaryInk)
                    Text(store.hijriMonthYearString(for: baseMonthDate))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(t.accent)
                }

                Spacer()

                HStack(spacing: 6) {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) { displayedMonthOffset -= 1 }
                    } label: {
                        QuranRoundedIcon(glyph: .chevronLeft, size: 12, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 32, height: 32)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) { displayedMonthOffset += 1 }
                    } label: {
                        QuranRoundedIcon(glyph: .chevronRight, size: 12, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 32, height: 32)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
            }

            // Weekday Header
            HStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { idx in
                    Text(weekdays[idx])
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(idx == 5 ? t.accent : t.secondaryInk)
                        .frame(maxWidth: .infinity)
                }
            }

            // Dual Hijri–Gregorian Day Grid
            LazyVGrid(columns: cols, spacing: 5) {
                ForEach(Array(cells.enumerated()), id: \.offset) { _, cellDate in
                    if let d = cellDate {
                        let dayStart = cal.startOfDay(for: d)
                        let isSelected = (dayStart == selectedDate)
                        let isToday = (dayStart == todayStart)
                        let gDay = cal.component(.day, from: d)
                        let hDay = store.hijriComponents(for: d).day ?? 1
                        let isFasted = store.isDateFasted(d)
                        let hasTasks = !(store.agendaTasksByDate[QuranStore.dateKey(for: d)] ?? []).isEmpty
                        let ctx = store.islamicDayContext(for: d)

                        Button {
                            QuranHaptics.selection()
                            isTaskInputFocused = false
                            withAnimation(QuranLiquidSpring.morph) {
                                selectedDate = dayStart
                            }
                        } label: {
                            VStack(spacing: 1.5) {
                                Text("\(gDay)")
                                    .font(.system(size: 13.5, weight: isSelected || isToday ? .bold : .medium).monospacedDigit())
                                    .foregroundStyle(isSelected ? t.primaryButtonLabel : (isToday ? t.accent : t.primaryInk))

                                Text("\(hDay)")
                                    .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                                    .foregroundStyle(isSelected ? t.primaryButtonLabel.opacity(0.84) : t.secondaryInk.opacity(0.75))

                                HStack(spacing: 2.5) {
                                    if isFasted || ctx?.isMajorEvent == true || ctx?.isSunnahFast == true {
                                        Circle()
                                            .fill(
                                                isFasted
                                                    ? (isSelected ? t.primaryButtonLabel : t.accent)
                                                    : (ctx?.isMajorEvent == true ? t.softGold : t.accent.opacity(0.45))
                                            )
                                            .frame(width: 4, height: 4)
                                    }
                                    if hasTasks {
                                        Circle()
                                            .fill(isSelected ? t.primaryButtonLabel : t.softGold)
                                            .frame(width: 4, height: 4)
                                    }
                                }
                                .frame(height: 4.5)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(
                                isSelected
                                    ? t.accent
                                    : (isToday ? t.accent.opacity(0.12) : (isFasted ? t.accent.opacity(0.08) : Color.clear)),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                    }
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 22)
    }

    private func selectedDayAgendaCard(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let midDay = selectedDate.addingTimeInterval(12 * 3600)
        let snap = QuranPrayerCalculator.snapshot(now: midDay, presetID: store.prayerCityPresetID)
        let ctx = store.islamicDayContext(for: selectedDate)
        let isFasted = store.isDateFasted(selectedDate)
        let forbidden = (ctx?.isFastingForbidden == true)
        let tasks = store.agendaTasks(for: selectedDate)
        let notesOnDate = store.journalNotes.filter { Calendar.current.isDate($0.createdAt, inSameDayAs: selectedDate) }

        let gregFormatter: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
            f.dateFormat = "EEEE, d MMMM yyyy"
            return f
        }()

        return VStack(alignment: .leading, spacing: 13) {
            // Selected Day Header + Log Fast Toggle
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(gregFormatter.string(from: selectedDate))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(t.primaryInk)
                    Text(store.hijriDateString(date: selectedDate))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                }

                Spacer()

                if !forbidden {
                    Button {
                        withAnimation(QuranLiquidSpring.morph) {
                            store.toggleFastLogged(for: selectedDate)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: isFasted ? "checkmark.circle.fill" : "moon.stars")
                                .font(.system(size: 12, weight: .semibold))
                            Text(isFasted ? (isEN ? "Fasted" : "Puasa") : (isEN ? "Log Fast" : "Catat Puasa"))
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(isFasted ? t.primaryButtonLabel : t.accent)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .background(isFasted ? t.accent : t.accent.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            if let ctx {
                HStack(spacing: 7) {
                    Circle()
                        .fill(ctx.isFastingForbidden ? Color.orange : (ctx.isMajorEvent ? t.softGold : t.accent))
                        .frame(width: 6.5, height: 6.5)
                    Text(ctx.label)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(ctx.isFastingForbidden ? Color.orange : t.primaryInk)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            }

            Divider().overlay(t.hairline)

            // Personal Agenda Items for Selected Date
            VStack(alignment: .leading, spacing: 9) {
                Text(isEN ? "Daily Agenda" : "Agenda Hari Ini")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)

                ForEach(tasks) { item in
                    HStack(spacing: 10) {
                        Button {
                            withAnimation(QuranLiquidSpring.morph) {
                                store.toggleAgendaTask(id: item.id, for: selectedDate)
                            }
                        } label: {
                            Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(item.isCompleted ? t.accent : t.secondaryInk.opacity(0.6))
                        }
                        .buttonStyle(.plain)

                        Text(item.title)
                            .font(.system(size: 13.5))
                            .strikethrough(item.isCompleted, color: t.secondaryInk.opacity(0.6))
                            .foregroundStyle(item.isCompleted ? t.secondaryInk : t.primaryInk)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Button {
                            withAnimation(QuranLiquidSpring.morph) {
                                store.deleteAgendaTask(id: item.id, for: selectedDate)
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(t.secondaryInk.opacity(0.6))
                                .frame(width: 24, height: 24)
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 8) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.accent)

                    TextField(isEN ? "Add agenda" : "Tambah agenda", text: $newTaskTitle)
                        .font(.system(size: 13.5))
                        .foregroundStyle(t.primaryInk)
                        .focused($isTaskInputFocused)
                        .submitLabel(.done)
                        .onSubmit {
                            let clean = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !clean.isEmpty {
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.addAgendaTask(title: clean, for: selectedDate)
                                    newTaskTitle = ""
                                }
                            }
                        }

                    if !newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button {
                            withAnimation(QuranLiquidSpring.morph) {
                                store.addAgendaTask(title: newTaskTitle, for: selectedDate)
                                newTaskTitle = ""
                            }
                        } label: {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 19))
                                .foregroundStyle(t.accent)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .frame(height: 38)
                .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            Divider().overlay(t.hairline)

            // Astronomical Prayer & Imsak/Maghrib Times for Selected Date
            HStack(spacing: 0) {
                miniTimeCol("Imsak", snap.formattedTime(snap.imsakTime), tokens: t)
                miniTimeCol(PrayerKind.fajr.title(for: lang), snap.formattedTime(snap.fajrTime), tokens: t)
                miniTimeCol(PrayerKind.dhuhr.title(for: lang), snap.todayEntries.first { $0.kind == .dhuhr }.map { snap.formattedTime($0.time) } ?? "--:--", tokens: t)
                miniTimeCol(PrayerKind.asr.title(for: lang), snap.todayEntries.first { $0.kind == .asr }.map { snap.formattedTime($0.time) } ?? "--:--", tokens: t)
                miniTimeCol(PrayerKind.maghrib.title(for: lang), snap.formattedTime(snap.maghribTime), highlight: true, tokens: t)
                miniTimeCol(PrayerKind.isha.title(for: lang), snap.todayEntries.first { $0.kind == .isha }.map { snap.formattedTime($0.time) } ?? "--:--", tokens: t)
            }

            if !notesOnDate.isEmpty {
                Divider().overlay(t.hairline)
                Button {
                    QuranHaptics.selection()
                    store.selectedTab = .bookmarks
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "pencil.line")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.accent)
                        Text(
                            isEN
                                ? "\(notesOnDate.count) journal \(notesOnDate.count == 1 ? "note" : "notes") on this date"
                                : "\(notesOnDate.count) catatan jurnal pada tanggal ini"
                        )
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 22)
    }

    private func upcomingAgendaCard(tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let upcoming = upcomingIslamicDays(limit: 5)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(isEN ? "Upcoming Sunnah & Islamic Days" : "Jadwal Sunnah & Hari Islam Terdekat")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)
                Spacer()
                Button {
                    QuranHaptics.selection()
                    store.showHilalSettingsSheet = true
                } label: {
                    Text(store.hijriMethod.shortTitle(for: store.language))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(t.accent)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            VStack(spacing: 0) {
                ForEach(Array(upcoming.enumerated()), id: \.offset) { idx, item in
                    Button {
                        QuranHaptics.selection()
                        let cal = Calendar.current
                        let curComps = cal.dateComponents([.year, .month], from: Date())
                        let targetComps = cal.dateComponents([.year, .month], from: item.date)
                        let monthDiff = ((targetComps.year ?? 2026) - (curComps.year ?? 2026)) * 12
                            + ((targetComps.month ?? 1) - (curComps.month ?? 1))
                        withAnimation(QuranLiquidSpring.morph) {
                            displayedMonthOffset = monthDiff
                            selectedDate = cal.startOfDay(for: item.date)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(item.isMajor ? t.softGold : t.accent)
                                .frame(width: 7, height: 7)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                Text("\(item.gregorian) · \(store.hijriDateString(date: item.date))")
                                    .font(.system(size: 11.5).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk.opacity(0.6))
                        }
                        .padding(.horizontal, 15)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if idx < upcoming.count - 1 {
                        Divider().overlay(t.hairline).padding(.leading, 34)
                    }
                }
            }
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func upcomingIslamicDays(limit: Int) -> [(date: Date, gregorian: String, title: String, isMajor: Bool)] {
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        let f = DateFormatter()
        f.locale = Locale(identifier: store.language == .english ? "en_US" : "id_ID")
        f.dateFormat = "EEE, d MMM"

        var results: [(Date, String, String, Bool)] = []
        for offset in 0...35 {
            guard let d = cal.date(byAdding: .day, value: offset, to: start) else { continue }
            if let ctx = store.islamicDayContext(for: d), (ctx.isMajorEvent || ctx.isSunnahFast) {
                results.append((d, f.string(from: d), ctx.label, ctx.isMajorEvent))
                if results.count >= limit { break }
            }
        }
        return results
    }

    private func miniTimeCol(_ label: String, _ time: String, highlight: Bool = false, tokens t: QuranThemeTokens) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
            Text(time)
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                .foregroundStyle(highlight ? t.accent : t.primaryInk)
        }
        .frame(maxWidth: .infinity)
    }

    private func gregorianMonthTitle(for date: Date, isEN: Bool) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
        f.dateFormat = "MMMM yyyy"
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
