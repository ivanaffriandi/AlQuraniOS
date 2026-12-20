import SwiftUI

// MARK: - 1. Dual Hijri–Gregorian Calendar + Hilal / Hisab Offset Sheet

struct IslamicCalendarSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    @State private var displayedMonthOffset: Int = 0
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())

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
        let monthTitle = gregorianMonthTitle(for: baseMonthDate, isEN: isEN)
        let hijriSubtitle = store.hijriMonthYearString(for: baseMonthDate)

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(monthTitle)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                    Text(hijriSubtitle)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.accent)
                }

                Spacer()

                if displayedMonthOffset != 0 {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            displayedMonthOffset = 0
                            selectedDate = Calendar.current.startOfDay(for: Date())
                        }
                    } label: {
                        Text(L.today(lang))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                            .padding(.horizontal, 10)
                            .frame(height: 28)
                            .background(t.accent.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 4) {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) { displayedMonthOffset -= 1 }
                    } label: {
                        QuranRoundedIcon(glyph: .chevronLeft, size: 11.5, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 28, height: 28)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) { displayedMonthOffset += 1 }
                    } label: {
                        QuranRoundedIcon(glyph: .chevronRight, size: 11.5, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 28, height: 28)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    QuranHaptics.light()
                    dismiss()
                } label: {
                    QuranRoundedIcon(glyph: .closeCross, size: 12, strokeWidth: 2.1)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 30, height: 30)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 8)
        } content: {
            VStack(alignment: .leading, spacing: 13) {
                // Month Calendar Grid (Gregorian + Hijri Day on Every Cell)
                monthGridCard(tokens: t, isEN: isEN)

                // Selected Day Inspector (Hijri Date, Sunnah Fast / Landmark, Prayer Schedule, Fast & Note Log)
                selectedDayCard(tokens: t, lang: lang, isEN: isEN)

                // Hilal / Hisab Standard & ± Day Offset Card (Kemenag · Muhammadiyah · Rukyat Lokal)
                hilalAdjustmentCard(tokens: t, lang: lang, isEN: isEN)
            }
            .padding(.horizontal, 20)
            .padding(.top, 2)
            .padding(.bottom, 18)
        }
    }

    private func monthGridCard(tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let cal = Calendar.current
        let weekdays = isEN ? ["S", "M", "T", "W", "T", "F", "S"] : ["M", "S", "S", "R", "K", "J", "S"]
        let days = buildMonthCells(for: baseMonthDate)
        let cols = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
        let todayStart = cal.startOfDay(for: Date())

        return VStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { idx in
                    Text(weekdays[idx])
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(idx == 5 ? t.accent : t.secondaryInk)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: cols, spacing: 5) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, cellDate in
                    if let d = cellDate {
                        let dayStart = cal.startOfDay(for: d)
                        let isSelected = (dayStart == selectedDate)
                        let isToday = (dayStart == todayStart)
                        let gDay = cal.component(.day, from: d)
                        let hComps = store.hijriComponents(for: d)
                        let hDay = hComps.day ?? 1
                        let isFasted = store.isDateFasted(d)
                        let ctx = store.islamicDayContext(for: d)

                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                selectedDate = dayStart
                            }
                        } label: {
                            VStack(spacing: 1) {
                                Text("\(gDay)")
                                    .font(.system(size: 13, weight: isSelected || isToday ? .bold : .medium).monospacedDigit())
                                    .foregroundStyle(isSelected ? t.primaryButtonLabel : (isToday ? t.accent : t.primaryInk))

                                Text("\(hDay)")
                                    .font(.system(size: 9, weight: .medium).monospacedDigit())
                                    .foregroundStyle(isSelected ? t.primaryButtonLabel.opacity(0.82) : t.secondaryInk.opacity(0.75))

                                Circle()
                                    .fill(
                                        isFasted
                                            ? (isSelected ? t.primaryButtonLabel : t.accent)
                                            : (ctx?.isMajorEvent == true
                                                ? t.softGold
                                                : (ctx?.isSunnahFast == true ? t.accent.opacity(0.45) : Color.clear))
                                    )
                                    .frame(width: 4, height: 4)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(
                                isSelected
                                    ? t.accent
                                    : (isToday ? t.accent.opacity(0.11) : (isFasted ? t.accent.opacity(0.08) : Color.clear)),
                                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                    }
                }
            }
        }
        .padding(12)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func selectedDayCard(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let midDay = selectedDate.addingTimeInterval(12 * 3600)
        let snap = QuranPrayerCalculator.snapshot(now: midDay, presetID: store.prayerCityPresetID)
        let ctx = store.islamicDayContext(for: selectedDate)
        let isFasted = store.isDateFasted(selectedDate)
        let forbidden = (ctx?.isFastingForbidden == true)
        let notesOnDate = store.journalNotes.filter { Calendar.current.isDate($0.createdAt, inSameDayAs: selectedDate) }

        let gregFormatter: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
            f.dateFormat = "EEEE, d MMM yyyy"
            return f
        }()

        return VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2.5) {
                    Text(gregFormatter.string(from: selectedDate))
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                    Text(store.hijriDateString(date: selectedDate))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.accent)
                }

                Spacer()

                if !forbidden {
                    Button {
                        withAnimation(QuranLiquidSpring.morph) {
                            store.toggleFastLogged(for: selectedDate)
                        }
                    } label: {
                        HStack(spacing: 4.5) {
                            Image(systemName: isFasted ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 12, weight: .semibold))
                            Text(isFasted ? (isEN ? "Fasted" : "Puasa") : (isEN ? "Log Fast" : "Catat Puasa"))
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(isFasted ? t.primaryButtonLabel : t.accent)
                        .padding(.horizontal, 11)
                        .frame(height: 29)
                        .background(isFasted ? t.accent : t.accent.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            if let ctx {
                HStack(spacing: 6) {
                    Circle()
                        .fill(ctx.isFastingForbidden ? Color.orange : (ctx.isMajorEvent ? t.softGold : t.accent))
                        .frame(width: 6, height: 6)
                    Text(ctx.label)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(ctx.isFastingForbidden ? Color.orange : t.primaryInk)
                }
            }

            Divider().overlay(t.hairline)

            // Astronomical Prayer & Imsak/Maghrib Times for the Selected Date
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
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                        store.selectedTab = .bookmarks
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "pencil.line")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                        Text(
                            isEN
                                ? "\(notesOnDate.count) journal \(notesOnDate.count == 1 ? "note" : "notes") on this date"
                                : "\(notesOnDate.count) catatan jurnal pada tanggal ini"
                        )
                        .font(.system(size: 11.5, weight: .medium))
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
        .padding(14)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func hilalAdjustmentCard(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let offset = store.hijriDayOffset
        let offsetLabel = offset == 0 ? "±0" : (offset > 0 ? "+\(offset)" : "\(offset)")

        return VStack(alignment: .leading, spacing: 10) {
            QuranSettingsMenuRow(
                title: isEN ? "Hijri & Hilal Reference" : "Rujukan Hijriah & Hilal",
                subtitle: isEN ? "Kemenag Sidang Isbat, Muhammadiyah Hisab, or Local Rukyat" : "Sidang Isbat Kemenag, Hisab Muhammadiyah, atau Rukyat Lokal",
                valueText: store.hijriMethod.shortTitle(for: lang)
            ) {
                ForEach(HijriCalendarMethod.allCases) { method in
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.hijriMethod = method
                        }
                    } label: {
                        HStack {
                            Text(method.title(for: lang))
                            if store.hijriMethod == method { Image(systemName: "checkmark") }
                        }
                    }
                }
            }

            Divider().overlay(t.hairline)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isEN ? "Hilal Sighting Offset" : "Penyesuaian Hari Hilal")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                    Text(isEN ? "Adjust ±1–2 days when local sighting differs" : "Geser ±1–2 hari mengikuti pengumuman hilal setempat")
                        .font(.system(size: 11))
                        .foregroundStyle(t.secondaryInk)
                }

                Spacer()

                HStack(spacing: 6) {
                    Button {
                        guard store.hijriDayOffset > -2 else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) { store.hijriDayOffset -= 1 }
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(store.hijriDayOffset > -2 ? t.primaryInk : t.secondaryInk.opacity(0.35))
                            .frame(width: 27, height: 27)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)

                    Text("\(offsetLabel) \(L.daysUnit(lang))")
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(offset == 0 ? t.secondaryInk : t.accent)
                        .frame(minWidth: 38)

                    Button {
                        guard store.hijriDayOffset < 2 else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) { store.hijriDayOffset += 1 }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(store.hijriDayOffset < 2 ? t.primaryInk : t.secondaryInk.opacity(0.35))
                            .frame(width: 27, height: 27)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func miniTimeCol(_ label: String, _ time: String, highlight: Bool = false, tokens t: QuranThemeTokens) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
            Text(time)
                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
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
        let firstWeekday = cal.component(.weekday, from: firstDay) // 1 = Sun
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

// MARK: - 2. Festive Animated Ramadan Arrival Celebration Overlay (Auto-Triggers When 1 Ramadan Arrives!)

struct RamadanWelcomeCelebrationView: View {
    @EnvironmentObject private var store: QuranStore
    let onDismiss: () -> Void

    @State private var revealTitle: Bool = false
    @State private var revealDetails: Bool = false

    var body: some View {
        let lang = store.language
        let isEN = (lang == .english)
        let gold = Color(red: 0.93, green: 0.78, blue: 0.44)
        let softCream = Color(red: 0.97, green: 0.95, blue: 0.90)

        ZStack {
            // Deep Celestial Midnight-Indigo & Warm Lantern Gold Backdrop
            LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.06, blue: 0.12),
                    Color(red: 0.07, green: 0.10, blue: 0.18),
                    Color(red: 0.12, green: 0.11, blue: 0.17)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Live 60fps Swaying Lanterns (Fanous), Crescent Moon & Drifting Golden Starlight Motes
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    // Warm radial moonlit glow near upper center
                    let glowRect = CGRect(x: size.width * 0.1, y: size.height * 0.04, width: size.width * 0.8, height: size.width * 0.8)
                    ctx.fill(
                        Path(ellipseIn: glowRect),
                        with: .radialGradient(
                            Gradient(colors: [gold.opacity(0.18), Color.clear]),
                            center: CGPoint(x: size.width * 0.5, y: size.height * 0.24),
                            startRadius: 6,
                            endRadius: size.width * 0.44
                        )
                    )

                    // 28 Gently Rising Golden Starlight Motes
                    for i in 0..<28 {
                        let seed = Double(i) * 1.731
                        let speed = 10.0 + Double(i % 5) * 4.5
                        let rawY = (size.height + 40) - ((t * speed + seed * 47.0).truncatingRemainder(dividingBy: Double(size.height + 60)))
                        let x = size.width * (0.08 + 0.84 * abs(sin(seed * 2.17))) + CGFloat(sin(t * 0.9 + seed) * 10.0)
                        let twinkle = 0.25 + 0.65 * (0.5 + 0.5 * sin(t * 2.1 + seed * 3.1))
                        let r: CGFloat = (i % 4 == 0) ? 2.2 : 1.4
                        let dotRect = CGRect(x: x - r, y: CGFloat(rawY) - r, width: r * 2, height: r * 2)
                        ctx.fill(Path(ellipseIn: dotRect), with: .color(gold.opacity(twinkle)))
                    }

                    // Three Gently Swaying Architectural Fanous Lanterns From Top Edge
                    let lanternSpecs: [(xFrac: CGFloat, cordLen: CGFloat, scale: CGFloat, phase: Double)] = [
                        (0.18, 92, 0.84, 0.0),
                        (0.50, 64, 1.04, 1.4),
                        (0.82, 108, 0.80, 2.7)
                    ]

                    for spec in lanternSpecs {
                        let anchorX = size.width * spec.xFrac
                        let swayAngle = sin(t * 1.35 + spec.phase) * 0.065
                        let lanternX = anchorX + sin(CGFloat(swayAngle)) * spec.cordLen
                        let lanternY = cos(CGFloat(swayAngle)) * spec.cordLen

                        var cord = Path()
                        cord.move(to: CGPoint(x: anchorX, y: 0))
                        cord.addLine(to: CGPoint(x: lanternX, y: lanternY))
                        ctx.stroke(cord, with: .color(gold.opacity(0.45)), lineWidth: 1.0)

                        let w: CGFloat = 22 * spec.scale
                        let h: CGFloat = 34 * spec.scale
                        // Warm halo around lantern flame
                        let haloRect = CGRect(x: lanternX - w * 1.4, y: lanternY - h * 0.3, width: w * 2.8, height: w * 2.8)
                        ctx.fill(
                            Path(ellipseIn: haloRect),
                            with: .radialGradient(
                                Gradient(colors: [gold.opacity(0.28), Color.clear]),
                                center: CGPoint(x: lanternX, y: lanternY + h * 0.45),
                                startRadius: 1,
                                endRadius: w * 1.4
                            )
                        )

                        // Geometric Hexagonal Fanous Silhouette
                        var body = Path()
                        body.move(to: CGPoint(x: lanternX, y: lanternY))
                        body.addLine(to: CGPoint(x: lanternX + w * 0.46, y: lanternY + h * 0.25))
                        body.addLine(to: CGPoint(x: lanternX + w * 0.34, y: lanternY + h * 0.82))
                        body.addLine(to: CGPoint(x: lanternX, y: lanternY + h))
                        body.addLine(to: CGPoint(x: lanternX - w * 0.34, y: lanternY + h * 0.82))
                        body.addLine(to: CGPoint(x: lanternX - w * 0.46, y: lanternY + h * 0.25))
                        body.closeSubpath()
                        ctx.fill(body, with: .color(gold.opacity(0.20)))
                        ctx.stroke(body, with: .color(gold.opacity(0.85)), lineWidth: 1.2)

                        // Inner warm flame core
                        let flameR: CGFloat = 3.2 * spec.scale
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: lanternX - flameR, y: lanternY + h * 0.46 - flameR, width: flameR * 2, height: flameR * 2.4)),
                            with: .color(softCream.opacity(0.92))
                        )
                    }
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 20) {
                Spacer(minLength: 88)

                // Golden Crescent Emblem
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 32, weight: .regular))
                    .foregroundStyle(gold)
                    .opacity(revealTitle ? 1 : 0)
                    .scaleEffect(revealTitle ? 1.0 : 0.78)

                VStack(spacing: 12) {
                    Text("رمضان مبارك")
                        .font(ArabicFontChoice.amiriQuran.swiftUIFont(size: 54))
                        .foregroundStyle(softCream)
                        .environment(\.layoutDirection, .rightToLeft)
                        .opacity(revealTitle ? 1 : 0)
                        .scaleEffect(revealTitle ? 1.0 : 0.94)
                        .blur(radius: revealTitle ? 0 : 6)

                    HStack(spacing: 10) {
                        Rectangle().fill(gold.opacity(0.45)).frame(width: revealTitle ? 34 : 0, height: 0.8)
                        Rectangle().fill(gold).frame(width: 4.5, height: 4.5).rotationEffect(.degrees(45))
                        Rectangle().fill(gold.opacity(0.45)).frame(width: revealTitle ? 34 : 0, height: 0.8)
                    }

                    Text(isEN ? "Welcome to the Blessed Month" : "Selamat Menunaikan Ibadah Ramadhan")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(softCream)

                    Text(
                        isEN
                            ? "\(store.hijriDateString()) · Fasting, 30-Juz Khatam, and Imsak/Iftar schedules are now active."
                            : "\(store.hijriDateString()) · Jadwal Imsak & Buka, catatan puasa 30 hari, serta target Khatam 30 Juz kini aktif otomatis."
                    )
                    .font(.system(size: 13))
                    .foregroundStyle(softCream.opacity(0.76))
                    .multilineTextAlignment(.center)
                    .lineSpacing(3.5)
                    .frame(maxWidth: 300)
                }
                .opacity(revealDetails ? 1 : 0)
                .offset(y: revealDetails ? 0 : 10)

                Spacer()

                // Quick Hilal Offset Adjustment Pill (In case local Sidang Isbat / Muhammadiyah differs by ±1 day)
                VStack(spacing: 14) {
                    HStack(spacing: 8) {
                        Text(isEN ? "Hilal Date:" : "Tanggal Hilal:")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(softCream.opacity(0.75))

                        Button {
                            guard store.hijriDayOffset > -2 else { return }
                            QuranHaptics.selection()
                            store.hijriDayOffset -= 1
                        } label: {
                            Text("−1")
                                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(softCream)
                                .padding(.horizontal, 9)
                                .frame(height: 26)
                                .background(Color.white.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Text(store.hijriDateString())
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(gold)

                        Button {
                            guard store.hijriDayOffset < 2 else { return }
                            QuranHaptics.selection()
                            store.hijriDayOffset += 1
                        } label: {
                            Text("+1")
                                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(softCream)
                                .padding(.horizontal, 9)
                                .frame(height: 26)
                                .background(Color.white.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        QuranHaptics.success()
                        onDismiss()
                    } label: {
                        Text(isEN ? "Begin Ramadan" : "Masuk Ramadhan")
                            .font(.system(size: 15.5, weight: .semibold))
                            .foregroundStyle(Color(red: 0.06, green: 0.08, blue: 0.14))
                            .frame(maxWidth: 288)
                            .frame(height: 52)
                            .background(gold, in: Capsule(style: .continuous))
                    }
                    .quranLiquidPress(intensity: 0.92)
                }
                .padding(.bottom, 28)
                .opacity(revealDetails ? 1 : 0)
            }
            .padding(.horizontal, 26)
        }
        .onAppear {
            withAnimation(.spring(duration: 0.72, bounce: 0.0).delay(0.08)) {
                revealTitle = true
            }
            withAnimation(.spring(duration: 0.65, bounce: 0.0).delay(0.24)) {
                revealDetails = true
            }
        }
    }
}

// MARK: - 3. Customizable Home Smart Widget Stack Sheet

struct HomeStackCustomizerSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let inRamadan = store.isHijriRamadan()

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: isEN ? "Customize Widget Stack" : "Atur Tumpukan Widget",
                subtitle: isEN ? "Swipe through active cards on Read" : "Geser kartu aktif di halaman Baca",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                VStack(spacing: 0) {
                    ForEach(Array(store.homeWidgetOrder.enumerated()), id: \.element.id) { idx, kind in
                        let enabled = !store.disabledHomeWidgets.contains(kind)

                        HStack(spacing: 12) {
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    if enabled {
                                        store.disabledHomeWidgets.insert(kind)
                                    } else {
                                        store.disabledHomeWidgets.remove(kind)
                                    }
                                }
                            } label: {
                                Image(systemName: enabled ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 18, weight: .medium))
                                    .foregroundStyle(enabled ? t.accent : t.secondaryInk.opacity(0.45))
                            }
                            .buttonStyle(.plain)

                            Image(systemName: kind.systemIcon)
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(enabled ? t.accent : t.secondaryInk)
                                .frame(width: 24)

                            Text(kind.title(for: lang, isRamadan: inRamadan))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(enabled ? t.primaryInk : t.secondaryInk)

                            Spacer()

                            HStack(spacing: 4) {
                                Button {
                                    guard idx > 0 else { return }
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.homeWidgetOrder.swapAt(idx, idx - 1)
                                    }
                                } label: {
                                    Image(systemName: "chevron.up")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(idx > 0 ? t.primaryInk : t.secondaryInk.opacity(0.3))
                                        .frame(width: 28, height: 28)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                                .disabled(idx == 0)

                                Button {
                                    guard idx < store.homeWidgetOrder.count - 1 else { return }
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.homeWidgetOrder.swapAt(idx, idx + 1)
                                    }
                                } label: {
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(idx < store.homeWidgetOrder.count - 1 ? t.primaryInk : t.secondaryInk.opacity(0.3))
                                        .frame(width: 28, height: 28)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                                .disabled(idx == store.homeWidgetOrder.count - 1)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)

                        if idx < store.homeWidgetOrder.count - 1 {
                            Divider().overlay(t.hairline).padding(.leading, 48)
                        }
                    }
                }
                .quranEditorialSurface(cornerRadius: 18)

                // Link to iPhone Home Screen Widgets Guide
                Button {
                    QuranHaptics.selection()
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
                        store.showWidgetGuideSheet = true
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "apps.iphone")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(t.accent)
                        VStack(alignment: .leading, spacing: 1.5) {
                            Text(isEN ? "iPhone Home Screen Widgets" : "Widget Layar Utama iPhone")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                            Text(isEN ? "Add Prayer Times, Daily Verse & Khatam to iOS" : "Pasang Waktu Sholat, Ayat Harian & Khatam di Home Screen")
                                .font(.system(size: 11.5))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                    }
                    .padding(14)
                    .quranEditorialSurface(cornerRadius: 16)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 18)
        }
    }
}

// MARK: - 4. iPhone Home Screen Widgets Preview & Setup Guide Sheet

struct HomeScreenWidgetsGuideSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let snap = QuranPrayerCalculator.snapshot(presetID: store.prayerCityPresetID)
        let dailyRef = QuranDailyMuslimLibrary.verseOfTheDay()
        let surah = repository.surah(dailyRef.surah)
        let ayah = repository.ayah(surah: dailyRef.surah, ayah: dailyRef.ayah)

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: isEN ? "Home Screen Widgets" : "Widget Layar Utama",
                subtitle: isEN ? "Included natively for iPhone & Lock Screen" : "Tersedia untuk Layar Utama & Kunci iPhone",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                // Live Preview Row: Small Prayer Widget + Small Khatam Widget
                HStack(spacing: 12) {
                    // Small Prayer Widget Preview
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: snap.nextPrayer.kind.systemIcon)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Spacer()
                            Text(snap.timeZoneBadge)
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer(minLength: 4)
                        Text(snap.nextPrayer.kind.title(for: lang))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text(snap.formattedTime(snap.nextPrayer.time))
                            .font(.system(size: 22, weight: .bold).monospacedDigit())
                            .tracking(-0.5)
                            .foregroundStyle(t.accent)
                        Text(snap.preset.cityName)
                            .font(.system(size: 10.5))
                            .foregroundStyle(t.secondaryInk)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: 132)
                    .quranEditorialSurface(cornerRadius: 22)

                    // Small Last Read & Khatam Widget Preview
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(L.lastRead(lang))
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                            Spacer()
                            Text(store.khatamPercentText)
                                .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(t.accent)
                        }
                        Spacer(minLength: 4)
                        Text(repository.surah(store.lastRead?.surahNumber ?? 1)?.name ?? "Al-Fatihah")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                        Text("\(L.verse(lang)) \(store.lastRead?.ayahNumber ?? 1) · \(L.pageShort(lang)) \(store.lastRead?.page ?? 1)")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                        Text("\(store.readPagesToday.count)/\(store.dailyPageGoal) \(L.pagesUnit(lang)) \(L.today(lang).lowercased())")
                            .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.accent)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: 132)
                    .quranEditorialSurface(cornerRadius: 22)
                }

                // Medium Daily Verse Widget Preview
                if let surah, let ayah {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Text(L.dailyVerseTitle(lang))
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                            Spacer()
                            Text("QS. \(surah.name) · \(surah.number):\(ayah.number)")
                                .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.accent)
                        }
                        QuranArabicText(
                            text: ayah.arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: 19),
                            color: t.primaryInk,
                            lineSpacing: 5,
                            lineLimit: 2
                        )
                        Text(ayah.translation(for: lang))
                            .font(.system(size: 11.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(2)
                    }
                    .padding(14)
                    .quranEditorialSurface(cornerRadius: 22)
                }

                // Clean How-To Steps
                VStack(alignment: .leading, spacing: 8) {
                    Text(isEN ? "How to Add on iPhone" : "Cara Pasang di Layar Utama iPhone")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                    stepRow("1", isEN ? "Touch and hold an empty area on your iPhone Home Screen." : "Tekan dan tahan area kosong di Home Screen iPhone.", tokens: t)
                    stepRow("2", isEN ? "Tap Edit / + in the top-left corner and search Al-Qur'an." : "Ketuk tombol Edit / + di kiri atas lalu cari Al-Qur'an.", tokens: t)
                    stepRow("3", isEN ? "Choose Prayer Schedule, Daily Verse, or Reading Progress." : "Pilih widget Jadwal Sholat, Ayat Harian, atau Progres Bacaan.", tokens: t)
                }
                .padding(14)
                .quranEditorialSurface(cornerRadius: 18)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 18)
        }
        .onAppear {
            let sObj = repository.surah(store.lastRead?.surahNumber ?? 1)
            store.syncWidgetSharedDefaults(surahName: sObj?.name, surahArabic: sObj?.arabicName)
        }
    }

    private func stepRow(_ num: String, _ text: String, tokens t: QuranThemeTokens) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Text(num)
                .font(.system(size: 11, weight: .bold).monospacedDigit())
                .foregroundStyle(t.accent)
                .frame(width: 20, height: 20)
                .background(t.accent.opacity(0.12), in: Circle())
            Text(text)
                .font(.system(size: 12.5))
                .foregroundStyle(t.primaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
