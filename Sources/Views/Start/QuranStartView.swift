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

        ZStack {
            QuranLiquidCanvas(readingFocus: true)
                .animation(.easeInOut(duration: 0.45), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.36), value: isDark)

            // Living Organic Liquid Light Field (60fps soft-focus Lissajous light pools)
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
                            Gradient(colors: [t.accent.opacity(isDark ? 0.11 : 0.085), Color.clear]),
                            center: p1,
                            startRadius: 6,
                            endRadius: r1
                        )
                    )

                    ctx.fill(
                        Path(ellipseIn: CGRect(x: p2.x - r2, y: p2.y - r2, width: r2 * 2, height: r2 * 2)),
                        with: .radialGradient(
                            Gradient(colors: [t.softGold.opacity(isDark ? 0.085 : 0.068), Color.clear]),
                            center: p2,
                            startRadius: 6,
                            endRadius: r2
                        )
                    )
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

                // Pure Animated Centerpiece Calligraphy (Zero Bismillah, Zero Dot/Rule, Zero Subtitle!)
                TimelineView(.animation) { timeline in
                    let phase = timeline.date.timeIntervalSinceReferenceDate
                    let floatY = CGFloat(sin(phase * 1.15)) * 2.8
                    let breathScale = 1.0 + CGFloat(sin(phase * 0.95)) * 0.008

                    Text("القرآن الكريم")
                        .font(ArabicFontChoice.amiriQuran.swiftUIFont(size: 64))
                        .foregroundStyle(t.primaryInk)
                        .multilineTextAlignment(.center)
                        .environment(\.layoutDirection, .rightToLeft)
                        .offset(y: showCalligraphy ? floatY : 16)
                        .scaleEffect(showCalligraphy ? (isLaunching ? 1.04 : breathScale) : 0.91)
                        .blur(radius: showCalligraphy ? (isLaunching ? 4 : 0) : 14)
                        .opacity(showCalligraphy ? (isLaunching ? 0 : 1) : 0)
                }
                .frame(maxWidth: .infinity)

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
                                        Circle()
                                            .fill(preview.accent)
                                            .frame(width: 7.5, height: 7.5)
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

// MARK: - Full Native iOS 26 / 27 Liquid Glass Slider & Liquid Droplet Arrow Orb

private struct LiquidSlideToStartControl: View {
    let title: String
    let isDark: Bool
    let tokens: QuranThemeTokens
    let onUnlocked: () -> Void

    private let trackHeight: CGFloat = 60
    private let inset: CGFloat = 5
    private var thumbSize: CGFloat { trackHeight - inset * 2 }

    @State private var dragX: CGFloat = 0
    @State private var isDragging: Bool = false
    @State private var didComplete: Bool = false
    @State private var hapticBand: Int = 0

    var body: some View {
        GeometryReader { geo in
            let maxTravel = max(1, geo.size.width - thumbSize - inset * 2)
            let clampedX = didComplete ? maxTravel : min(maxTravel, max(0, dragX))
            let progress = min(1.0, max(0.0, clampedX / maxTravel))

            ZStack(alignment: .leading) {
                // 1. Native Liquid Glass Outer Track Capsule with Specular Rim
                Capsule(style: .continuous)
                    .fill(Color.clear)
                    .quranGlassCapsule()
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(isDark ? 0.24 : 0.65),
                                        tokens.hairline.opacity(0.5),
                                        Color.white.opacity(isDark ? 0.12 : 0.35)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.9
                            )
                    )

                // 2. Viscous Translucent Refraction Trail Following the Droplet
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                tokens.accent.opacity(0.06),
                                tokens.accent.opacity(0.18 + 0.18 * progress)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: thumbSize + inset * 2 + clampedX, height: trackHeight)

                // 3. Living Shimmering Prompt Label
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let shimmerPos = CGFloat((t * 0.42).truncatingRemainder(dividingBy: 1.6)) - 0.3

                    HStack(spacing: 6) {
                        Text(title)
                            .id(title)
                            .font(.system(size: 14.5, weight: .medium))
                            .tracking(0.2)
                            .transition(.blurReplace)

                        Image(systemName: "chevron.right.2")
                            .font(.system(size: 10.5, weight: .semibold))
                            .offset(x: CGFloat(sin(t * 2.4)) * 2.2)
                    }
                    .foregroundStyle(tokens.primaryInk.opacity(0.76))
                    .overlay {
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: max(0, min(1, shimmerPos - 0.18))),
                                .init(color: Color.white.opacity(isDark ? 0.55 : 0.85), location: max(0, min(1, shimmerPos))),
                                .init(color: .clear, location: max(0, min(1, shimmerPos + 0.18)))
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .mask {
                            HStack(spacing: 6) {
                                Text(title)
                                    .font(.system(size: 14.5, weight: .medium))
                                    .tracking(0.2)
                                Image(systemName: "chevron.right.2")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .offset(x: CGFloat(sin(t * 2.4)) * 2.2)
                            }
                        }
                    }
                    .padding(.leading, thumbSize * 0.54)
                    .frame(maxWidth: .infinity)
                    .opacity(max(0, 1.0 - progress * 1.65))
                }
                .allowsHitTesting(false)

                // 4. Translucent Liquid Glass Droplet Arrow Thumb (Native Lensing + Specular Highlight + Elastic Stretch)
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.white.opacity(isDark ? 0.16 : 0.52),
                                    tokens.accent.opacity(didComplete ? 0.34 : (0.12 + 0.18 * progress))
                                ],
                                center: .topLeading,
                                startRadius: 2,
                                endRadius: thumbSize * 0.85
                            )
                        )

                    Image(systemName: didComplete ? "checkmark" : "arrow.right")
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(didComplete ? tokens.accent : tokens.primaryInk)
                        .offset(x: (!didComplete && isDragging) ? 1.5 : 0)
                        .contentTransition(.symbolEffect(.replace))
                }
                .frame(width: thumbSize, height: thumbSize)
                .contentShape(Circle())
                .quranGlassOrb(interactive: true)
                .overlay(
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(isDark ? 0.45 : 0.88),
                                    tokens.accent.opacity(0.25),
                                    Color.white.opacity(isDark ? 0.12 : 0.30)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.05
                        )
                )
                .shadow(color: tokens.accent.opacity(isDragging ? 0.22 : 0.10), radius: isDragging ? 12 : 6, x: 0, y: 3)
                .scaleEffect(
                    x: isDragging ? 1.08 : 1.0,
                    y: isDragging ? 0.94 : 1.0
                )
                .animation(QuranLiquidSpring.jellyPress, value: isDragging)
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
                            let band = nextPct >= 0.72 ? 2 : (nextPct >= 0.36 ? 1 : 0)
                            if band > hapticBand {
                                hapticBand = band
                                QuranHaptics.selection()
                            } else if band < hapticBand {
                                hapticBand = band
                            }

                            if nextPct >= 0.88 {
                                completeSlide(maxTravel: maxTravel)
                            }
                        }
                        .onEnded { value in
                            guard !didComplete else { return }
                            isDragging = false
                            let projected = value.predictedEndTranslation.width
                            let currentPct = dragX / maxTravel
                            if currentPct >= 0.75 || (currentPct >= 0.52 && projected >= maxTravel * 0.90) {
                                completeSlide(maxTravel: maxTravel)
                            } else {
                                hapticBand = 0
                                withAnimation(.spring(duration: 0.46, bounce: 0.14)) {
                                    dragX = 0
                                }
                            }
                        }
                )
            }
        }
        .frame(maxWidth: 308)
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
        withAnimation(.spring(duration: 0.28, bounce: 0.06)) {
            dragX = maxTravel
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            onUnlocked()
        }
    }
}
