import SwiftUI

// MARK: - Pure Animated Minimalist Start Page (Calligraphy Only + Living Light Field + Full Liquid Glass Slider & Arrow)

struct QuranStartView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    @Namespace private var themeRingNamespace

    @State private var showTopBar: Bool = false
    @State private var showCalligraphy: Bool = false
    @State private var showBottomControls: Bool = false
    @State private var isLaunching: Bool = false

    let onContinue: () -> Void

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let lang = store.language
        let isRamadanMood = (store.selectedTheme == .ramadan || store.isHijriRamadan())

        ZStack {
            QuranLiquidCanvas(readingFocus: false)
                .animation(.easeInOut(duration: 0.45), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.36), value: isDark)

            // Living Organic Liquid Light Field (+ Festive Swaying Fanous & Crescent Starlight when in Ramadan Mood!)
            TimelineView(.animation) { timeline in
                let time = timeline.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let w = size.width
                    let h = size.height
                    let minDim = min(w, h)

                    let p1 = CGPoint(
                        x: w * (0.50 + 0.16 * CGFloat(sin(time * 0.55))),
                        y: h * (0.40 + 0.08 * CGFloat(cos(time * 0.42)))
                    )
                    let p2 = CGPoint(
                        x: w * (0.48 + 0.18 * CGFloat(cos(time * 0.47 + 1.3))),
                        y: h * (0.46 + 0.09 * CGFloat(sin(time * 0.61 + 0.8)))
                    )
                    let r1 = minDim * 0.62
                    let r2 = minDim * 0.52

                    ctx.fill(
                        Path(ellipseIn: CGRect(x: p1.x - r1, y: p1.y - r1, width: r1 * 2, height: r1 * 2)),
                        with: .radialGradient(
                            Gradient(colors: [t.accent.opacity(isDark ? 0.14 : 0.10), Color.clear]),
                            center: p1,
                            startRadius: 6,
                            endRadius: r1
                        )
                    )

                    ctx.fill(
                        Path(ellipseIn: CGRect(x: p2.x - r2, y: p2.y - r2, width: r2 * 2, height: r2 * 2)),
                        with: .radialGradient(
                            Gradient(colors: [t.softGold.opacity(isDark ? 0.12 : 0.09), Color.clear]),
                            center: p2,
                            startRadius: 6,
                            endRadius: r2
                        )
                    )

                    if isRamadanMood {
                        let gold = t.softGold
                        // Center swaying ceremonial Fanous lantern + rising golden starlight motes
                        for i in 0..<22 {
                            let seed = Double(i) * 1.63
                            let speed = 8.0 + Double(i % 4) * 3.5
                            let rawY = (h * 0.78) - ((time * speed + seed * 39.0).truncatingRemainder(dividingBy: Double(h * 0.72)))
                            let x = w * (0.10 + 0.80 * abs(sin(seed * 2.11))) + CGFloat(sin(time * 0.85 + seed) * 8)
                            let twinkle = (isDark ? 0.55 : 0.34) * (0.3 + 0.7 * (0.5 + 0.5 * sin(time * 2.2 + seed * 3.0)))
                            let r: CGFloat = (i % 5 == 0) ? 2.1 : 1.3
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: x - r, y: CGFloat(rawY) - r, width: r * 2, height: r * 2)),
                                with: .color(gold.opacity(twinkle))
                            )
                        }

                        // Central Top Ceremonial Hanging Fanous Lantern
                        let ax = w * 0.50
                        let cordLen: CGFloat = 68
                        let sway = sin(time * 1.25 + 0.7) * 0.055
                        let lx = ax + sin(CGFloat(sway)) * cordLen
                        let ly = cos(CGFloat(sway)) * cordLen

                        var cord = Path()
                        cord.move(to: CGPoint(x: ax, y: 0))
                        cord.addLine(to: CGPoint(x: lx, y: ly))
                        ctx.stroke(cord, with: .color(gold.opacity(isDark ? 0.42 : 0.32)), lineWidth: 1.0)

                        let lw: CGFloat = 22
                        let lh: CGFloat = 34
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: lx - lw * 1.5, y: ly - lh * 0.25, width: lw * 3.0, height: lw * 3.0)),
                            with: .radialGradient(
                                Gradient(colors: [gold.opacity(isDark ? 0.30 : 0.22), Color.clear]),
                                center: CGPoint(x: lx, y: ly + lh * 0.48),
                                startRadius: 1,
                                endRadius: lw * 1.5
                            )
                        )

                        var lantern = Path()
                        lantern.move(to: CGPoint(x: lx, y: ly))
                        lantern.addLine(to: CGPoint(x: lx + lw * 0.46, y: ly + lh * 0.25))
                        lantern.addLine(to: CGPoint(x: lx + lw * 0.34, y: ly + lh * 0.82))
                        lantern.addLine(to: CGPoint(x: lx, y: ly + lh))
                        lantern.addLine(to: CGPoint(x: lx - lw * 0.34, y: ly + lh * 0.82))
                        lantern.addLine(to: CGPoint(x: lx - lw * 0.46, y: ly + lh * 0.25))
                        lantern.closeSubpath()
                        ctx.fill(lantern, with: .color(gold.opacity(isDark ? 0.20 : 0.14)))
                        ctx.stroke(lantern, with: .color(gold.opacity(isDark ? 0.78 : 0.62)), lineWidth: 1.15)
                    }
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                // Symmetrical Minimal Top Bar: [ Sun/Moon Small Circle ] ··· [ EN/ID Small Circle ]
                topUtilityBar(tokens: t, isDark: isDark, lang: lang)
                    .padding(.top, 10)
                    .opacity(showTopBar && !isLaunching ? 1 : 0)
                    .offset(y: showTopBar ? 0 : -8)

                Spacer(minLength: 40)

                // Pure Animated Centerpiece Calligraphy (+ Ramadan Kareem Seal when in Ramadan Theme/Month!)
                TimelineView(.animation) { timeline in
                    let phase = timeline.date.timeIntervalSinceReferenceDate
                    let floatY = CGFloat(sin(phase * 1.15)) * 2.8
                    let breathScale = 1.0 + CGFloat(sin(phase * 0.95)) * 0.008

                    VStack(spacing: 10) {
                        if isRamadanMood {
                            HStack(spacing: 6) {
                                Image(systemName: "moon.stars.fill")
                                    .font(.system(size: 11.5, weight: .semibold))
                                Text("رمضان كريم")
                                    .font(ArabicFontChoice.amiriQuran.swiftUIFont(size: 18))
                            }
                            .foregroundStyle(t.softGold)
                            .padding(.horizontal, 14)
                            .frame(height: 30)
                            .background(t.softGold.opacity(isDark ? 0.14 : 0.12), in: Capsule())
                            .transition(.blurReplace)
                        }

                        Text("القرآن الكريم")
                            .font(ArabicFontChoice.amiriQuran.swiftUIFont(size: 64))
                            .foregroundStyle(t.primaryInk)
                            .multilineTextAlignment(.center)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                    .offset(y: showCalligraphy ? floatY : 16)
                    .scaleEffect(showCalligraphy ? (isLaunching ? 1.04 : breathScale) : 0.91)
                    .blur(radius: showCalligraphy ? (isLaunching ? 4 : 0) : 14)
                    .opacity(showCalligraphy ? (isLaunching ? 0 : 1) : 0)
                }
                .frame(maxWidth: .infinity)
                .animation(QuranLiquidSpring.morph, value: isRamadanMood)

                Spacer(minLength: 44)

                // Bottom Controls: Sliding Paper-Swatch Strip + Full Liquid Glass Slider & Liquid Glass Arrow
                bottomControlsSection(tokens: t, isDark: isDark, lang: lang)
                    .padding(.bottom, 16)
                    .opacity(showBottomControls && !isLaunching ? 1 : 0)
                    .offset(y: showBottomControls ? 0 : 16)
            }
            .padding(.horizontal, 26)
        }
        .onAppear(perform: runEntranceChoreography)
    }

    private func topUtilityBar(tokens t: QuranThemeTokens, isDark: Bool, lang: AppLanguage) -> some View {
        HStack(alignment: .center) {
            Button {
                QuranHaptics.selection()
                withAnimation(QuranLiquidSpring.morph) {
                    store.appearanceMode = isDark ? .light : .dark
                }
            } label: {
                Image(systemName: isDark ? "sun.max" : "moon")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Appearance")

            Spacer()

            // Small Circular Language Orb
            Button {
                QuranHaptics.selection()
                withAnimation(QuranLiquidSpring.morph) {
                    store.language = (lang == .english) ? .indonesian : .english
                }
            } label: {
                Text(lang.shortLabel)
                    .id("lang-orb-\(lang.rawValue)")
                    .font(.system(size: 11.5, weight: .semibold))
                    .tracking(0.4)
                    .foregroundStyle(t.primaryInk)
                    .transition(.blurReplace)
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L.secLanguage(lang))
        }
    }

    private func bottomControlsSection(tokens t: QuranThemeTokens, isDark: Bool, lang: AppLanguage) -> some View {
        VStack(spacing: 22) {
            VStack(spacing: 11) {
                HStack(spacing: 5) {
                    Text(L.chooseAtmosphere(lang))
                        .foregroundStyle(t.secondaryInk.opacity(0.78))
                    Text("·")
                        .foregroundStyle(t.secondaryInk.opacity(0.42))
                    Text(store.selectedTheme.title(for: lang))
                        .id("theme-label-\(store.selectedTheme.rawValue)-\(lang.rawValue)")
                        .fontWeight(.semibold)
                        .foregroundStyle(t.primaryInk)
                        .transition(.blurReplace)
                }
                .font(.system(size: 11.5, weight: .medium))
                .animation(QuranLiquidSpring.morph, value: store.selectedTheme)

                HStack(spacing: 12) {
                    ForEach(QuranAppTheme.startPageQuickThemes) { option in
                        let selected = store.selectedTheme == option
                        let preview = option.previewTokens(isDark: isDark)

                        Button {
                            guard store.selectedTheme != option else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                store.selectedTheme = option
                            }
                        } label: {
                            ZStack {
                                if selected {
                                    Circle()
                                        .strokeBorder(t.accent, lineWidth: 1.65)
                                        .frame(width: 33, height: 33)
                                        .matchedGeometryEffect(id: "activeStartThemeRing", in: themeRingNamespace)
                                }

                                Circle()
                                    .fill(preview.canvas)
                                    .frame(width: 24, height: 24)
                                    .overlay {
                                        if option == .ramadan {
                                            Image(systemName: "moon.stars.fill")
                                                .font(.system(size: 10.5, weight: .semibold))
                                                .foregroundStyle(preview.softGold)
                                        } else {
                                            Circle()
                                                .fill(preview.accent)
                                                .frame(width: 7.5, height: 7.5)
                                        }
                                    }
                                    .overlay {
                                        Circle()
                                            .strokeBorder(t.strongHairline.opacity(0.72), lineWidth: 0.75)
                                    }
                                    .scaleEffect(selected ? 1.04 : 0.96)
                            }
                            .frame(width: 35, height: 35)
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(option.title(for: lang))
                    }
                }
            }

            // Full Liquid Glass Track + Liquid Glass Droplet Arrow Thumb
            LiquidSlideToStartControl(
                title: lang == .english ? "Slide to Read" : "Geser untuk Mulai",
                isDark: isDark,
                tokens: t
            ) {
                guard !isLaunching else { return }
                withAnimation(.spring(duration: 0.28, bounce: 0.0)) {
                    isLaunching = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                    onContinue()
                }
            }

            Text(L.copyrightLine)
                .font(.system(size: 10.5, weight: .medium))
                .tracking(0.15)
                .foregroundStyle(t.secondaryInk.opacity(0.56))
        }
    }

    private func runEntranceChoreography() {
        withAnimation(QuranLiquidSpring.startReveal.delay(0.04)) {
            showTopBar = true
        }
        withAnimation(.spring(duration: 0.85, bounce: 0.04).delay(0.12)) {
            showCalligraphy = true
        }
        withAnimation(QuranLiquidSpring.startReveal.delay(0.32)) {
            showBottomControls = true
        }
    }
}

// MARK: - Clean Native iOS Slide-to-Read Control (Understated, Tactile, Zero Artificial Gimmicks)

private struct LiquidSlideToStartControl: View {
    let title: String
    let isDark: Bool
    let tokens: QuranThemeTokens
    let onUnlocked: () -> Void

    private let trackHeight: CGFloat = 56
    private let inset: CGFloat = 4
    private var thumbSize: CGFloat { trackHeight - inset * 2 }

    @State private var dragX: CGFloat = 0
    @State private var isDragging: Bool = false
    @State private var didComplete: Bool = false
    @State private var passedMidpoint: Bool = false

    var body: some View {
        GeometryReader { geo in
            let maxTravel = max(1, geo.size.width - thumbSize - inset * 2)
            let clampedX = didComplete ? maxTravel : min(maxTravel, max(0, dragX))
            let progress = min(1.0, max(0.0, clampedX / maxTravel))

            ZStack(alignment: .leading) {
                // 1. Clean Native iOS Translucent Track Capsule
                Capsule(style: .continuous)
                    .fill(Color.clear)
                    .quranGlassCapsule()

                // 2. Subtle Track Fill Follow
                if clampedX > 2 {
                    Capsule(style: .continuous)
                        .fill(tokens.primaryInk.opacity(isDark ? 0.10 : 0.06))
                        .frame(width: thumbSize + inset * 2 + clampedX, height: trackHeight)
                }

                // 3. Classic Native iOS Shimmer Prompt Label
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let shimmerPos = CGFloat((t * 0.36).truncatingRemainder(dividingBy: 1.7)) - 0.35

                    Text(title)
                        .id(title)
                        .font(.system(size: 14.5, weight: .medium))
                        .tracking(-0.1)
                        .foregroundStyle(tokens.secondaryInk.opacity(0.85))
                        .overlay {
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: max(0, min(1, shimmerPos - 0.20))),
                                    .init(color: tokens.primaryInk.opacity(isDark ? 0.85 : 0.72), location: max(0, min(1, shimmerPos))),
                                    .init(color: .clear, location: max(0, min(1, shimmerPos + 0.20)))
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            .mask {
                                Text(title)
                                    .font(.system(size: 14.5, weight: .medium))
                                    .tracking(-0.1)
                            }
                        }
                        .padding(.leading, thumbSize * 0.45)
                        .frame(maxWidth: .infinity)
                        .opacity(max(0, 1.0 - progress * 1.75))
                }
                .allowsHitTesting(false)

                // 4. Crisp Minimalist Native Circular Knob (Clean Surface + Subtle Elevation, Zero Overdone Effects)
                ZStack {
                    Circle()
                        .fill(isDark ? Color.white.opacity(0.94) : Color.white)
                        .shadow(
                            color: Color.black.opacity(isDark ? 0.28 : 0.10),
                            radius: 6,
                            x: 0,
                            y: 2
                        )
                        .overlay(
                            Circle()
                                .strokeBorder(
                                    Color.black.opacity(isDark ? 0.0 : 0.04),
                                    lineWidth: 0.5
                                )
                        )

                    Image(systemName: didComplete ? "checkmark" : "arrow.right")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(isDark ? Color(white: 0.10) : tokens.primaryInk)
                        .contentTransition(.symbolEffect(.replace))
                }
                .frame(width: thumbSize, height: thumbSize)
                .scaleEffect(isDragging ? 0.97 : 1.0)
                .animation(.spring(duration: 0.20, bounce: 0.0), value: isDragging)
                .contentShape(Circle())
                .offset(x: inset + clampedX)
                .gesture(
                    DragGesture(minimumDistance: 2)
                        .onChanged { value in
                            guard !didComplete else { return }
                            if !isDragging {
                                isDragging = true
                                QuranHaptics.light()
                            }
                            let nextX = min(maxTravel, max(0, value.translation.width))
                            dragX = nextX

                            let nextPct = nextX / maxTravel
                            if nextPct >= 0.50 && !passedMidpoint {
                                passedMidpoint = true
                                QuranHaptics.selection()
                            } else if nextPct < 0.45 && passedMidpoint {
                                passedMidpoint = false
                            }

                            if nextPct >= 0.89 {
                                completeSlide(maxTravel: maxTravel)
                            }
                        }
                        .onEnded { value in
                            guard !didComplete else { return }
                            isDragging = false
                            let projected = value.predictedEndTranslation.width
                            let currentPct = dragX / maxTravel
                            if currentPct >= 0.76 || (currentPct >= 0.52 && projected >= maxTravel * 0.92) {
                                completeSlide(maxTravel: maxTravel)
                            } else {
                                passedMidpoint = false
                                withAnimation(.spring(duration: 0.42, bounce: 0.08)) {
                                    dragX = 0
                                }
                            }
                        }
                )
            }
        }
        .frame(maxWidth: 296)
        .frame(height: trackHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            completeSlide(maxTravel: 240)
        }
    }

    private func completeSlide(maxTravel: CGFloat) {
        guard !didComplete else { return }
        didComplete = true
        isDragging = false
        QuranHaptics.success()
        withAnimation(.spring(duration: 0.26, bounce: 0.0)) {
            dragX = maxTravel
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            onUnlocked()
        }
    }
}
