import SwiftUI

// MARK: - 1. Clean Native Hijri & Hilal Offset Drawer (Zero Subtitle, Spacious Grouped iOS Layout!)

struct HilalSettingsSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var offsetNamespace

    private let offsets: [Int] = [-2, -1, 0, 1, 2]

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: isEN ? "Hijri & Hilal" : "Hijriah & Hilal",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                // Live Resulting Hijri Date Preview Banner
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(isEN ? "Active Hijri Date" : "Tanggal Hijriah Aktif")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)

                        Text(store.hijriDateString())
                            .id("hilal-preview-\(store.hijriMethod.rawValue)-\(store.hijriDayOffset)")
                            .font(.system(size: 20, weight: .bold))
                            .tracking(-0.3)
                            .foregroundStyle(t.primaryInk)
                            .transition(.blurReplace)
                    }

                    Spacer()

                    Text(store.hijriDayOffset == 0 ? "±0 \(L.daysUnit(lang))" : (store.hijriDayOffset > 0 ? "+\(store.hijriDayOffset) \(L.daysUnit(lang))" : "\(store.hijriDayOffset) \(L.daysUnit(lang))"))
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(store.hijriDayOffset == 0 ? t.secondaryInk : t.accent)
                        .padding(.horizontal, 11)
                        .frame(height: 28)
                        .background(store.hijriDayOffset == 0 ? t.insetSurface : t.accent.opacity(0.13), in: Capsule())
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 18)

                // Calculation Standard Radio List
                VStack(alignment: .leading, spacing: 8) {
                    Text(isEN ? "Calculation Standard" : "Metode Rujukan")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 4)

                    VStack(spacing: 0) {
                        ForEach(Array(HijriCalendarMethod.allCases.enumerated()), id: \.element.id) { idx, method in
                            let selected = (store.hijriMethod == method)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.hijriMethod = method
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 2.5) {
                                        Text(method.shortTitle(for: lang))
                                            .font(.system(size: 14.5, weight: selected ? .semibold : .medium))
                                            .foregroundStyle(t.primaryInk)
                                        Text(methodNote(for: method, isEN: isEN))
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(t.secondaryInk)
                                    }

                                    Spacer()

                                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundStyle(selected ? t.accent : t.secondaryInk.opacity(0.38))
                                }
                                .padding(.horizontal, 15)
                                .padding(.vertical, 13)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if idx < HijriCalendarMethod.allCases.count - 1 {
                                Divider().overlay(t.hairline).padding(.leading, 15)
                            }
                        }
                    }
                    .quranEditorialSurface(cornerRadius: 18)
                }

                // Segmented Hilal Day Offset (-2 | -1 | 0 | +1 | +2)
                VStack(alignment: .leading, spacing: 8) {
                    Text(isEN ? "Hilal Day Adjustment" : "Penyesuaian Hari Hilal")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 4)

                    QuranSegmentedPillTrack {
                        ForEach(offsets, id: \.self) { val in
                            let selected = (store.hijriDayOffset == val)
                            let label = val == 0 ? "0" : (val > 0 ? "+\(val)" : "\(val)")
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.hijriDayOffset = val
                                }
                            } label: {
                                Text("\(label)\(L.daysUnit(lang))")
                                    .font(.system(size: 13, weight: selected ? .semibold : .medium).monospacedDigit())
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 34)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "hilalOffsetSeg", namespace: offsetNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text(
                        isEN
                            ? "Shift ±1–2 days if local Sidang Isbat or crescent sighting differs from the astronomical table."
                            : "Geser ±1–2 hari bila ketetapan Sidang Isbat, maklumat organisasi, atau rukyatul hilal setempat berbeda."
                    )
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(2.8)
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
        }
    }

    private func methodNote(for method: HijriCalendarMethod, isEN: Bool) -> String {
        switch method {
        case .kemenagMabims:
            return isEN ? "Umm al-Qura / MABIMS reference" : "Rujukan standar MABIMS / Kemenag RI"
        case .hisabMuhammadiyah:
            return isEN ? "Astronomical Hisab / Global KHGT" : "Hisab hakiki / Kalender Hijriah Global"
        case .rukyatLocal:
            return isEN ? "Observational lunar calendar" : "Kalender pengamatan rukyatul hilal"
        }
    }
}

// MARK: - 2. Festive Animated Ramadan Arrival Celebration Overlay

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

            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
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

// MARK: - 3. iOS Widget Slot & Vertical Stack-Card Customizer Drawer (Square 2-Up or Full-Width + Multi-Card Stacking!)

struct HomeStackCustomizerSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let inRamadan = store.isHijriRamadan()

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: isEN ? "Edit Widgets" : "Atur Widget",
                onClose: { dismiss() }
            ) {
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        store.homeWidgetSlots = HomeWidgetSlot.defaultSlots
                    }
                } label: {
                    Text(L.resetLabel(lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.horizontal, 10)
                        .frame(height: 28)
                        .background(t.insetSurface, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(store.homeWidgetSlots.enumerated()), id: \.element.id) { idx, slot in
                    VStack(alignment: .leading, spacing: 11) {
                        // Slot Header: Slot Index + Square/Wide Toggle + Reorder + Remove
                        HStack(spacing: 8) {
                            Text(isEN ? "Widget \(idx + 1)" : "Widget \(idx + 1)")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(t.primaryInk)

                            // Size Toggle Pill: Square (2 per row) vs Wide (Full row)
                            HStack(spacing: 2) {
                                ForEach(HomeWidgetSize.allCases) { sz in
                                    let active = (slot.size == sz)
                                    Button {
                                        QuranHaptics.selection()
                                        withAnimation(QuranLiquidSpring.morph) {
                                            store.homeWidgetSlots[idx].size = sz
                                        }
                                    } label: {
                                        HStack(spacing: 3.5) {
                                            Image(systemName: sz == .small ? "square.split.2x1" : "rectangle")
                                                .font(.system(size: 10, weight: .semibold))
                                            Text(sz.shortTitle(for: lang))
                                                .font(.system(size: 11, weight: active ? .semibold : .medium))
                                        }
                                        .foregroundStyle(active ? t.primaryButtonLabel : t.secondaryInk)
                                        .padding(.horizontal, 9)
                                        .frame(height: 25)
                                        .background(active ? t.accent : Color.clear, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(2)
                            .background(t.insetSurface, in: Capsule())

                            Spacer()

                            if idx > 0 {
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.homeWidgetSlots.swapAt(idx, idx - 1)
                                    }
                                } label: {
                                    Image(systemName: "chevron.up")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundStyle(t.primaryInk)
                                        .frame(width: 26, height: 26)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }

                            if idx < store.homeWidgetSlots.count - 1 {
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.homeWidgetSlots.swapAt(idx, idx + 1)
                                    }
                                } label: {
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundStyle(t.primaryInk)
                                        .frame(width: 26, height: 26)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }

                            Button {
                                QuranHaptics.light()
                                withAnimation(QuranLiquidSpring.morph) {
                                    _ = store.homeWidgetSlots.remove(at: idx)
                                }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Color.red.opacity(0.85))
                                    .frame(width: 26, height: 26)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }

                        // Stacked Cards Selector inside this Widget Slot (Pick 1 for single widget, 2+ for vertical Smart Stack!)
                        Text(
                            slot.cards.count > 1
                                ? (isEN ? "Smart Stack (\(slot.cards.count) cards · swipe up/down)" : "Tumpukan Pintar (\(slot.cards.count) kartu · geser atas/bawah)")
                                : (isEN ? "Single Widget (select more to stack)" : "Widget Tunggal (pilih lebih untuk ditumpuk)")
                        )
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(HomeSmartWidgetKind.allCases) { kind in
                                    let included = slot.cards.contains(kind)
                                    Button {
                                        QuranHaptics.selection()
                                        withAnimation(QuranLiquidSpring.morph) {
                                            if included {
                                                if store.homeWidgetSlots[idx].cards.count > 1 {
                                                    store.homeWidgetSlots[idx].cards.removeAll { $0 == kind }
                                                    store.homeWidgetSlots[idx].activeIndex = 0
                                                }
                                            } else {
                                                store.homeWidgetSlots[idx].cards.append(kind)
                                            }
                                        }
                                    } label: {
                                        HStack(spacing: 4.5) {
                                            Image(systemName: kind.systemIcon)
                                                .font(.system(size: 10.5, weight: .semibold))
                                            Text(kind.title(for: lang, isRamadan: inRamadan))
                                                .font(.system(size: 11.5, weight: included ? .semibold : .medium))
                                        }
                                        .foregroundStyle(included ? t.primaryButtonLabel : t.primaryInk)
                                        .padding(.horizontal, 10.5)
                                        .frame(height: 29)
                                        .background(included ? t.accent : t.insetSurface, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(14)
                    .quranEditorialSurface(cornerRadius: 18)
                }

                // Add New Square or Wide Widget Slot Buttons
                HStack(spacing: 10) {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.homeWidgetSlots.append(HomeWidgetSlot(size: .small, cards: [.qibla, .adhkar]))
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.square")
                                .font(.system(size: 13, weight: .semibold))
                            Text(isEN ? "Add Square" : "Tambah Kotak")
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        .foregroundStyle(t.accent)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .quranEditorialSurface(cornerRadius: 14)
                    }
                    .buttonStyle(.plain)

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.homeWidgetSlots.append(HomeWidgetSlot(size: .medium, cards: [.dailyVerse]))
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.rectangle")
                                .font(.system(size: 13, weight: .semibold))
                            Text(isEN ? "Add Wide" : "Tambah Lebar")
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        .foregroundStyle(t.accent)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .quranEditorialSurface(cornerRadius: 14)
                    }
                    .buttonStyle(.plain)
                }

                // Link to iPhone Home Screen Widgets Guide
                Button {
                    QuranHaptics.selection()
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                        store.showWidgetGuideSheet = true
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "apps.iphone")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(t.accent)
                        Text(isEN ? "iPhone Home Screen Widgets" : "Widget Layar Utama iPhone")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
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
            .padding(.bottom, 6)
        }
    }
}

// MARK: - 4. Upgraded iPhone Home Screen Widgets Showcase Drawer (Zero Subtitle, Spacious Gallery!)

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
                title: isEN ? "iPhone Widgets" : "Widget iPhone",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 15) {
                // Horizontal Widget Gallery Carousel
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        // 1. Small Prayer Countdown Widget
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Image(systemName: snap.nextPrayer.kind.systemIcon)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                Spacer()
                                Text(snap.timeZoneBadge)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                            }
                            Spacer(minLength: 4)
                            Text(snap.nextPrayer.kind.title(for: lang))
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                            Text(snap.formattedTime(snap.nextPrayer.time))
                                .font(.system(size: 24, weight: .bold).monospacedDigit())
                                .tracking(-0.6)
                                .foregroundStyle(t.accent)
                            Text(snap.preset.cityName)
                                .font(.system(size: 10.5))
                                .foregroundStyle(t.secondaryInk)
                        }
                        .padding(15)
                        .frame(width: 144, height: 144, alignment: .leading)
                        .quranEditorialSurface(cornerRadius: 24)

                        // 2. Small Last Read & Khatam Widget
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                ZStack {
                                    Circle().stroke(t.insetSurface, lineWidth: 2.2)
                                    Circle()
                                        .trim(from: 0, to: max(0.1, min(1.0, Double(store.readPagesToday.count) / Double(max(1, store.dailyPageGoal)))))
                                        .stroke(t.accent, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                                        .rotationEffect(.degrees(-90))
                                }
                                .frame(width: 17, height: 17)
                                Spacer()
                                Text(store.khatamPercentText)
                                    .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                            }
                            Spacer(minLength: 4)
                            Text(L.lastRead(lang))
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                            Text(repository.surah(store.lastRead?.surahNumber ?? 1)?.name ?? "Al-Fatihah")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                            Text("\(L.verse(lang)) \(store.lastRead?.ayahNumber ?? 1) · \(L.pageShort(lang)) \(store.lastRead?.page ?? 1)")
                                .font(.system(size: 11).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }
                        .padding(15)
                        .frame(width: 144, height: 144, alignment: .leading)
                        .quranEditorialSurface(cornerRadius: 24)

                        // 3. Medium Daily Verse Widget
                        if let surah, let ayah {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(L.dailyVerseTitle(lang))
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundStyle(t.secondaryInk)
                                    Spacer()
                                    Text("QS. \(surah.name) · \(surah.number):\(ayah.number)")
                                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.accent)
                                }
                                Spacer(minLength: 0)
                                QuranArabicText(
                                    text: ayah.arabic,
                                    font: store.arabicFontChoice.swiftUIFont(size: 18.5),
                                    color: t.primaryInk,
                                    lineSpacing: 4,
                                    lineLimit: 2
                                )
                                Text(ayah.translation(for: lang))
                                    .font(.system(size: 11))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(2)
                            }
                            .padding(15)
                            .frame(width: 268, height: 144, alignment: .leading)
                            .quranEditorialSurface(cornerRadius: 24)
                        }
                    }
                    .padding(.vertical, 2)
                }

                // Clean Native 3-Step Add Instructions
                VStack(spacing: 0) {
                    widgetStepRow(
                        icon: "hand.tap",
                        title: isEN ? "Hold Home Screen" : "Tahan Layar Utama",
                        detail: isEN ? "Touch and hold an empty area until apps jiggle." : "Tekan dan tahan area kosong di Home Screen iPhone.",
                        tokens: t
                    )
                    Divider().overlay(t.hairline).padding(.leading, 46)
                    widgetStepRow(
                        icon: "plus.circle",
                        title: isEN ? "Tap Edit → Add Widget" : "Ketuk Edit → Tambah Widget",
                        detail: isEN ? "Search Al-Qur'an in the iOS widget gallery." : "Cari Al-Qur'an di galeri widget iOS.",
                        tokens: t
                    )
                    Divider().overlay(t.hairline).padding(.leading, 46)
                    widgetStepRow(
                        icon: "rectangle.3.group",
                        title: isEN ? "Pick Size & Place" : "Pilih Ukuran & Pasang",
                        detail: isEN ? "Available for Small, Medium, and Lock Screen." : "Tersedia ukuran Kotak, Lebar, serta Lock Screen.",
                        tokens: t
                    )
                }
                .quranEditorialSurface(cornerRadius: 18)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
        }
        .onAppear {
            let sObj = repository.surah(store.lastRead?.surahNumber ?? 1)
            store.syncWidgetSharedDefaults(surahName: sObj?.name, surahArabic: sObj?.arabicName)
        }
    }

    private func widgetStepRow(icon: String, title: String, detail: String, tokens t: QuranThemeTokens) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(t.accent)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                Text(detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12.5)
    }
}
