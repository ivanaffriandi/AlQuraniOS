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

// MARK: - 2. Festive Animated Islamic Special Days, Jumu'ah & Ramadan Welcome Overlay (Native Liquid Glass Slide!)

struct RamadanWelcomeCelebrationView: View {
    let onDismiss: () -> Void

    var body: some View {
        SpecialOccasionWelcomeView(occasion: .ramadan, onDismiss: onDismiss)
    }
}

struct SpecialOccasionWelcomeView: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var repository: QuranRepository
    let occasion: IslamicSpecialOccasion
    let onDismiss: () -> Void

    @State private var revealTitle: Bool = false
    @State private var revealDetails: Bool = false

    var body: some View {
        let lang = store.language
        let isEN = (lang == .english)
        let gold = occasion.primaryAccentGold
        let softCream = Color(red: 0.97, green: 0.95, blue: 0.91)
        let emeraldTint = Color(red: 0.32, green: 0.80, blue: 0.60)
        let hijriStr = store.hijriDateString()

        ZStack {
            LinearGradient(
                colors: occasion.backdropColors,
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    // Ambient Upper Canopy Bloom
                    let glowRect = CGRect(x: size.width * 0.08, y: size.height * 0.03, width: size.width * 0.84, height: size.width * 0.84)
                    ctx.fill(
                        Path(ellipseIn: glowRect),
                        with: .radialGradient(
                            Gradient(colors: [gold.opacity(0.20), Color.clear]),
                            center: CGPoint(x: size.width * 0.5, y: size.height * 0.23),
                            startRadius: 6,
                            endRadius: size.width * 0.46
                        )
                    )

                    if occasion == .jumuah {
                        // Soft Diagonal Sanctuary Sunbeams & Ascending Emerald-Gold Motes
                        for b in 0..<3 {
                            let beamX = size.width * (0.24 + CGFloat(b) * 0.26) + CGFloat(sin(t * 0.35 + Double(b)) * 12)
                            var ray = Path()
                            ray.move(to: CGPoint(x: beamX - 24, y: 0))
                            ray.addLine(to: CGPoint(x: beamX + 24, y: 0))
                            ray.addLine(to: CGPoint(x: beamX + 78, y: size.height * 0.62))
                            ray.addLine(to: CGPoint(x: beamX - 42, y: size.height * 0.62))
                            ray.closeSubpath()
                            ctx.fill(
                                ray,
                                with: .linearGradient(
                                    Gradient(colors: [gold.opacity(0.085), emeraldTint.opacity(0.03), Color.clear]),
                                    startPoint: CGPoint(x: beamX, y: 0),
                                    endPoint: CGPoint(x: beamX + 20, y: size.height * 0.62)
                                )
                            )
                        }
                    }

                    // Rising Celestial / Sanctuary Motes
                    for i in 0..<24 {
                        let seed = Double(i) * 1.731
                        let speed = 9.0 + Double(i % 5) * 4.0
                        let rawY = (size.height + 40) - ((t * speed + seed * 47.0).truncatingRemainder(dividingBy: Double(size.height + 60)))
                        let x = size.width * (0.08 + 0.84 * abs(sin(seed * 2.17))) + CGFloat(sin(t * 0.85 + seed) * 9.0)
                        let twinkle = 0.22 + 0.62 * (0.5 + 0.5 * sin(t * 1.9 + seed * 3.1))
                        let r: CGFloat = (i % 4 == 0) ? 2.1 : 1.35
                        let moteColor = (occasion == .jumuah && i % 3 == 0) ? emeraldTint : gold
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: x - r, y: CGFloat(rawY) - r, width: r * 2, height: r * 2)),
                            with: .color(moteColor.opacity(twinkle))
                        )
                    }

                    // Swaying Ceremonial Fanous Lanterns on Ramadan & Eid Occasions
                    if occasion.showsLanterns {
                        let lanternSpecs: [(xFrac: CGFloat, cordLen: CGFloat, scale: CGFloat, phase: Double)] = [
                            (0.18, 92, 0.84, 0.0),
                            (0.50, 64, 1.04, 1.4),
                            (0.82, 108, 0.80, 2.7)
                        ]

                        for spec in lanternSpecs {
                            let anchorX = size.width * spec.xFrac
                            let swayAngle = sin(t * 1.32 + spec.phase) * 0.062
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
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 18) {
                // Top Theme Indicator Pill
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(gold)
                            .frame(width: 6.5, height: 6.5)
                        Text(
                            isEN
                                ? "Theme · \(occasion.recommendedTheme.title(for: lang))"
                                : "Tema · \(occasion.recommendedTheme.title(for: lang))"
                        )
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(softCream.opacity(0.88))
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(Color.white.opacity(0.10), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.15), lineWidth: 0.7))

                    Spacer()

                    Button {
                        QuranHaptics.light()
                        onDismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(softCream.opacity(0.82))
                            .frame(width: 32, height: 32)
                            .background(Color.white.opacity(0.11), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 10)
                .opacity(revealTitle ? 1 : 0)

                Spacer(minLength: 36)

                Image(systemName: occasion.systemIcon)
                    .font(.system(size: 32, weight: .regular))
                    .foregroundStyle(gold)
                    .opacity(revealTitle ? 1 : 0)
                    .scaleEffect(revealTitle ? 1.0 : 0.78)

                VStack(spacing: 12) {
                    Text(occasion.arabicCalligraphy)
                        .font(ArabicFontChoice.amiriQuran.swiftUIFont(size: 48))
                        .foregroundStyle(softCream)
                        .multilineTextAlignment(.center)
                        .environment(\.layoutDirection, .rightToLeft)
                        .opacity(revealTitle ? 1 : 0)
                        .scaleEffect(revealTitle ? 1.0 : 0.94)
                        .blur(radius: revealTitle ? 0 : 6)

                    HStack(spacing: 10) {
                        Rectangle().fill(gold.opacity(0.45)).frame(width: revealTitle ? 34 : 0, height: 0.8)
                        Rectangle().fill(gold).frame(width: 4.5, height: 4.5).rotationEffect(.degrees(45))
                        Rectangle().fill(gold.opacity(0.45)).frame(width: revealTitle ? 34 : 0, height: 0.8)
                    }

                    Text(occasion.headline(for: lang))
                        .font(.system(size: 16.5, weight: .semibold))
                        .foregroundStyle(softCream)
                        .multilineTextAlignment(.center)

                    Text(occasion.message(for: lang, hijriDate: hijriStr))
                        .font(.system(size: 13))
                        .foregroundStyle(softCream.opacity(0.78))
                        .multilineTextAlignment(.center)
                        .lineSpacing(3.5)
                        .frame(maxWidth: 308)
                }
                .opacity(revealDetails ? 1 : 0)
                .offset(y: revealDetails ? 0 : 10)

                if let suggested = occasion.suggestedReading {
                    Button {
                        QuranHaptics.selection()
                        let p = repository.ayah(surah: suggested.surah, ayah: suggested.ayah)?.page
                        onDismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                            store.openSurah(suggested.surah, ayah: suggested.ayah, page: p)
                        }
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "book.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(gold)
                            Text(isEN ? suggested.labelEN : suggested.labelID)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(softCream)
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(gold)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 36)
                        .background(Color.white.opacity(0.11), in: Capsule())
                        .overlay(Capsule().strokeBorder(gold.opacity(0.38), lineWidth: 0.85))
                    }
                    .buttonStyle(.plain)
                    .opacity(revealDetails ? 1 : 0)
                }

                Spacer()

                VStack(spacing: 16) {
                    if occasion.showsHilalAdjuster {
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

                            Text(hijriStr)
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
                    }

                    // Native Liquid Glass Slide-to-Begin Control!
                    QuranLiquidSlideControl(
                        title: occasion.slideTitle(for: lang),
                        trackTint: gold.opacity(0.24),
                        labelColor: softCream.opacity(0.86),
                        shimmerColor: Color.white,
                        knobFill: gold,
                        knobIconColor: Color(red: 0.06, green: 0.08, blue: 0.12),
                        progressFill: gold.opacity(0.22)
                    ) {
                        onDismiss()
                    }
                }
                .padding(.bottom, 26)
                .opacity(revealDetails ? 1 : 0)
            }
            .padding(.horizontal, 24)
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

// MARK: - 3. Authentic Apple iOS "Add Widgets" Gallery Drawer (Live 1:1 Widget Showcase + Small/Wide Morph!)

struct HomeStackCustomizerSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var sizeNamespace

    @State private var selectedKind: HomeSmartWidgetKind = .adhkar
    @State private var selectedSize: HomeWidgetSize = .small

    private var existingSlot: HomeWidgetSlot? {
        store.homeWidgetSlots.first(where: { $0.kind == selectedKind })
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let inRamadan = store.isHijriRamadan()

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: isEN ? "Add Widgets" : "Tambah Widget",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 18) {
                // 1. Horizontal Widget Kind Pill Strip
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(HomeSmartWidgetKind.allCases) { kind in
                            let active = (selectedKind == kind)
                            let isPlaced = store.homeWidgetSlots.contains(where: { $0.kind == kind })
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    selectedKind = kind
                                    if let placed = store.homeWidgetSlots.first(where: { $0.kind == kind }) {
                                        selectedSize = placed.size
                                    } else {
                                        selectedSize = (kind == .dailyVerse) ? .medium : .small
                                    }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: kind.systemIcon)
                                        .font(.system(size: 11.5, weight: .semibold))
                                    Text(kind.title(for: lang, isRamadan: inRamadan))
                                        .font(.system(size: 13, weight: active ? .semibold : .medium))
                                    if isPlaced {
                                        Circle()
                                            .fill(active ? t.primaryButtonLabel : t.accent)
                                            .frame(width: 5, height: 5)
                                    }
                                }
                                .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                                .padding(.horizontal, 14)
                                .frame(height: 35)
                                .background(active ? t.accent : t.insetSurface, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 2)
                }

                // 2. Native iOS Frosted Gallery Stage with Live 1:1 Widget Preview
                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(t.insetSurface.opacity(isDark ? 0.55 : 0.72))
                            .overlay(
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .strokeBorder(t.hairline, lineWidth: 0.75)
                            )

                        liveWidgetPreview(kind: selectedKind, isSquare: selectedSize == .small, tokens: t, lang: lang, isEN: isEN)
                            .padding(selectedSize == .small ? 14 : 15)
                            .frame(width: selectedSize == .small ? 162 : nil, height: selectedSize == .small ? 162 : 132)
                            .frame(maxWidth: selectedSize == .small ? nil : .infinity, alignment: .leading)
                            .quranEditorialSurface(cornerRadius: 22)
                            .shadow(color: Color.black.opacity(isDark ? 0.36 : 0.09), radius: 16, x: 0, y: 8)
                            .padding(.horizontal, selectedSize == .small ? 0 : 18)
                            .id("gallery-\(selectedKind.rawValue)-\(selectedSize.rawValue)")
                            .transition(.blurReplace)
                    }
                    .frame(height: 204)
                    .animation(QuranLiquidSpring.morph, value: selectedKind)
                    .animation(QuranLiquidSpring.morph, value: selectedSize)

                    // Widget Name & Editorial Caption
                    VStack(spacing: 4) {
                        Text(selectedKind.title(for: lang, isRamadan: inRamadan))
                            .font(.system(size: 17, weight: .bold))
                            .tracking(-0.3)
                            .foregroundStyle(t.primaryInk)

                        Text(galleryDescription(for: selectedKind, isEN: isEN, inRamadan: inRamadan))
                            .font(.system(size: 13))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                    }

                    // Size Switcher: Small (Square) vs Wide
                    QuranSegmentedPillTrack {
                        ForEach(HomeWidgetSize.allCases) { sz in
                            let active = (selectedSize == sz)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    selectedSize = sz
                                }
                            } label: {
                                HStack(spacing: 5.5) {
                                    Image(systemName: sz == .small ? "square.grid.2x2" : "rectangle.grid.1x2")
                                        .font(.system(size: 11.5, weight: .medium))
                                    Text(sz.shortTitle(for: lang))
                                        .font(.system(size: 13, weight: active ? .semibold : .medium))
                                }
                                .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .modifier(ActiveGlassPillModifier(isActive: active, id: "widgetGallerySize", namespace: sizeNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: 230)
                }

                // 3. Primary Add / Update / Remove Action
                VStack(spacing: 10) {
                    if let placed = existingSlot {
                        if placed.size != selectedSize {
                            QuranPrimaryPill(
                                title: isEN ? "Update to \(selectedSize.shortTitle(for: lang))" : "Ubah ke Ukuran \(selectedSize.shortTitle(for: lang))",
                                glyph: .checkMark
                            ) {
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.addHomeWidget(kind: selectedKind, size: selectedSize)
                                }
                                dismiss()
                            }
                            .frame(maxWidth: .infinity)
                        } else {
                            Button {
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.removeHomeWidget(id: placed.id)
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text(isEN ? "Remove from Read" : "Hapus dari Halaman Baca")
                                        .font(.system(size: 14, weight: .semibold))
                                }
                                .foregroundStyle(Color.red.opacity(0.88))
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(Color.red.opacity(0.10), in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    } else {
                        QuranPrimaryPill(
                            title: isEN ? "Add Widget" : "Tambah Widget",
                            glyph: .plusSign
                        ) {
                            withAnimation(QuranLiquidSpring.morph) {
                                store.addHomeWidget(kind: selectedKind, size: selectedSize)
                            }
                            dismiss()
                        }
                        .frame(maxWidth: .infinity)
                    }

                    Text(
                        isEN
                            ? "Tip: Touch and hold any widget on Read to rearrange or remove it."
                            : "Tip: Tekan dan tahan widget di halaman Baca untuk mengubah ukuran atau menghapusnya."
                    )
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 12)
        }
        .onAppear {
            if let firstUnplaced = HomeSmartWidgetKind.allCases.first(where: { k in !store.homeWidgetSlots.contains(where: { $0.kind == k }) }) {
                selectedKind = firstUnplaced
                selectedSize = (firstUnplaced == .dailyVerse) ? .medium : .small
            } else if let first = store.homeWidgetSlots.first {
                selectedKind = first.kind
                selectedSize = first.size
            }
        }
    }

    private func galleryDescription(for kind: HomeSmartWidgetKind, isEN: Bool, inRamadan: Bool) -> String {
        switch kind {
        case .dailyVerse:
            return isEN
                ? "A curated daily Qur'anic verse with Arabic script and translation."
                : "Ayat pilihan harian lengkap dengan teks Arab dan terjemahan."
        case .adhkar:
            return isEN
                ? "Time-aware Morning, Evening, and Post-Prayer Adhkar with Tasbih."
                : "Dzikir Pagi, Petang, dan Ba'da Sholat sesuai waktu beserta Tasbih."
        case .fasting:
            return inRamadan
                ? (isEN ? "Live Imsak & Maghrib progress for Ramadan fasting." : "Progres waktu Imsak & Maghrib harian selama Ramadhan.")
                : (isEN ? "Sunnah fasting reminders with daily Imsak and Maghrib times." : "Pengingat puasa Sunnah lengkap dengan jam Imsak dan Maghrib.")
        case .qibla:
            return isEN
                ? "Instant Qibla compass bearing and direction from your city."
                : "Arah kompas Kiblat akurat langsung dari kota kamu."
        case .khatam:
            return isEN
                ? "Track today's reading goal toward completing 604 Mushaf pages."
                : "Pantau target halaman harian menuju khatam 604 halaman Mushaf."
        }
    }

    @ViewBuilder
    private func liveWidgetPreview(
        kind: HomeSmartWidgetKind,
        isSquare: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isEN: Bool
    ) -> some View {
        let snap = QuranPrayerCalculator.snapshot(presetID: store.prayerCityPresetID)
        switch kind {
        case .dailyVerse:
            let ref = QuranDailyMuslimLibrary.verseOfTheDay()
            let s = repository.surah(ref.surah)
            let a = repository.ayah(surah: ref.surah, ayah: ref.ayah)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(t.accent)
                    if !isSquare {
                        Text(L.dailyVerseTitle(lang))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    Text("\(s?.number ?? 1):\(a?.number ?? 1)")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                }
                Spacer(minLength: 0)
                if let a {
                    QuranArabicText(
                        text: a.arabic,
                        font: store.arabicFontChoice.swiftUIFont(size: isSquare ? 17 : 19),
                        color: t.primaryInk,
                        lineSpacing: 3,
                        lineLimit: 2
                    )
                    Text(a.translation(for: lang))
                        .font(.system(size: isSquare ? 11 : 12))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(2)
                }
            }

        case .adhkar:
            let rec = AdhkarCategory.recommendedForCurrentHour()
            let items = QuranDailyMuslimLibrary.entries(for: rec)
            let done = items.filter { (store.adhkarCountsToday[$0.id] ?? 0) >= $0.targetCount }.count
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: rec == .morning ? "sun.horizon.fill" : (rec == .evening ? "sunset.fill" : "circle.dotted"))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                    Spacer()
                    Text("\(done)/\(items.count)")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(t.accent)
                }
                Spacer(minLength: 0)
                Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                    .font(store.arabicFontChoice.swiftUIFont(size: 15.5))
                    .foregroundStyle(t.primaryInk.opacity(0.84))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .rightToLeft)
                Text(rec.title(for: lang))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(t.primaryInk)
                Text("\(L.adhkarTitle(lang)) · Tasbih \(store.tasbihCount)")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
            }

        case .fasting:
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.softGold)
                    Spacer()
                    Text("Imsak \(snap.formattedTime(snap.imsakTime))")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                }
                Spacer(minLength: 0)
                Text(store.isHijriRamadan() ? L.ramadanTitle(lang) : (isEN ? "Sunnah Fast" : "Puasa Sunnah"))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(t.primaryInk)
                Text("Maghrib \(snap.formattedTime(snap.maghribTime))")
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.accent)
            }

        case .qibla:
            VStack(alignment: .leading, spacing: 6) {
                Text(L.qiblaTitle(lang))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)
                Text("\(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)")
                    .font(.system(size: 18, weight: .bold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Spacer(minLength: 0)
                HStack {
                    Text(snap.preset.cityName)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                    Spacer()
                    Image(systemName: "location.north.circle.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(t.accent)
                        .rotationEffect(.degrees(snap.qiblaBearingDegrees))
                }
            }

        case .khatam:
            let todayDone = store.readPagesToday.count
            let goal = max(1, store.dailyPageGoal)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "chart.pie")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                    Spacer()
                    Text(store.khatamPercentText)
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(t.accent)
                }
                Spacer(minLength: 0)
                Text("\(todayDone) / \(goal) \(L.pagesUnit(lang))")
                    .font(.system(size: 18, weight: .bold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Text("\(store.readPagesAllTime.count) / 604 \(L.pagesUnit(lang))")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
            }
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
