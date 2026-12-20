import SwiftUI

// MARK: - Editorial Minimalist Start Page (Circle Language Orb + Native Liquid Glass Slide-to-Read)

struct QuranStartView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    @Namespace private var themeRingNamespace

    @State private var showTopBar: Bool = false
    @State private var showBismillah: Bool = false
    @State private var showCalligraphy: Bool = false
    @State private var drawRuleLines: Bool = false
    @State private var showSubtitle: Bool = false
    @State private var showBottomControls: Bool = false
    @State private var ambientPhase: Bool = false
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
                .animation(.easeInOut(duration: 0.42), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.34), value: isDark)

            // Whisper-subtle ambient paper light drift
            GeometryReader { geo in
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                t.accent.opacity(isDark ? 0.055 : 0.042),
                                t.softGold.opacity(isDark ? 0.025 : 0.022),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 8,
                            endRadius: min(geo.size.width, geo.size.height) * 0.58
                        )
                    )
                    .frame(width: geo.size.width * 0.92, height: geo.size.width * 0.92)
                    .position(
                        x: geo.size.width * (ambientPhase ? 0.53 : 0.47),
                        y: geo.size.height * (ambientPhase ? 0.41 : 0.44)
                    )
                    .blur(radius: 28)
            }
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                // Stage 1: Symmetrical Top Bar — [ Sun/Moon Circle ] · Hijri Date · [ EN/ID Circle ]
                topUtilityBar(tokens: t, isDark: isDark, lang: lang)
                    .padding(.top, 10)
                    .opacity(showTopBar ? 1 : 0)
                    .offset(y: showTopBar ? 0 : -6)

                Spacer(minLength: 32)

                // Stages 2–5: Centered Minimalist Arabic Hero (Zero App Icon, Translated Bismillah Only)
                VStack(spacing: 0) {
                    Text(L.startBismillahTranslated(lang))
                        .id("bismillah-\(lang.rawValue)")
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(t.secondaryInk.opacity(0.80))
                        .multilineTextAlignment(.center)
                        .lineSpacing(3.6)
                        .frame(maxWidth: 276)
                        .transition(.blurReplace)
                        .opacity(showBismillah ? 1 : 0)
                        .blur(radius: showBismillah ? 0 : 5)
                        .offset(y: showBismillah ? 0 : 7)

                    Text("القرآن الكريم")
                        .font(ArabicFontChoice.amiriQuran.swiftUIFont(size: 58))
                        .foregroundStyle(t.primaryInk)
                        .multilineTextAlignment(.center)
                        .padding(.top, 18)
                        .padding(.bottom, 16)
                        .environment(\.layoutDirection, .rightToLeft)
                        .opacity(showCalligraphy ? 1 : 0)
                        .scaleEffect(showCalligraphy ? 1.0 : 0.968)
                        .blur(radius: showCalligraphy ? 0 : 7)
                        .offset(y: showCalligraphy ? 0 : 10)

                    // Precision Animated Editorial Rule
                    HStack(spacing: 11) {
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.clear, t.strongHairline.opacity(0.85)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: drawRuleLines ? 36 : 0, height: 0.75)

                        Rectangle()
                            .fill(t.softGold.opacity(0.92))
                            .frame(width: 4.2, height: 4.2)
                            .rotationEffect(.degrees(drawRuleLines ? 45 : 0))
                            .scaleEffect(drawRuleLines ? 1.0 : 0.2)

                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [t.strongHairline.opacity(0.85), Color.clear],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: drawRuleLines ? 36 : 0, height: 0.75)
                    }
                    .opacity(drawRuleLines ? 1 : 0)
                    .padding(.bottom, 18)

                    Text(L.startSubtitle(lang))
                        .id("subtitle-\(lang.rawValue)")
                        .font(.system(size: 14.5, weight: .medium))
                        .tracking(0.55)
                        .foregroundStyle(t.secondaryInk)
                        .multilineTextAlignment(.center)
                        .transition(.blurReplace)
                        .opacity(showSubtitle ? 1 : 0)
                        .blur(radius: showSubtitle ? 0 : 4)
                        .offset(y: showSubtitle ? 0 : 6)
                }
                .frame(maxWidth: .infinity)
                .scaleEffect(isLaunching ? 1.018 : 1.0)
                .opacity(isLaunching ? 0 : 1)

                Spacer(minLength: 36)

                // Stage 6: Sliding Paper-Swatch Strip + Native Liquid Glass Slide-to-Read Track
                bottomControlsSection(tokens: t, isDark: isDark, lang: lang)
                    .padding(.bottom, 16)
                    .opacity(showBottomControls && !isLaunching ? 1 : 0)
                    .offset(y: showBottomControls ? 0 : 14)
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

            Text(store.hijriDateString())
                .id("hijri-\(lang.rawValue)")
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .tracking(0.25)
                .foregroundStyle(t.secondaryInk.opacity(0.68))
                .lineLimit(1)
                .transition(.blurReplace)

            Spacer()

            // Small Circular Language Toggle Orb (Symmetrical with Top-Left Appearance Orb!)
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
                                    .scaleEffect(selected ? 1.03 : 0.96)
                            }
                            .frame(width: 35, height: 35)
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(option.title(for: lang))
                    }
                }
            }

            // Native iOS 26 / 27 Liquid Glass Slide-to-Read Track
            LiquidSlideToStartControl(
                title: lang == .english ? "Slide to Read" : "Geser untuk Mulai",
                tokens: t
            ) {
                guard !isLaunching else { return }
                withAnimation(.spring(duration: 0.24, bounce: 0.0)) {
                    isLaunching = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                    onContinue()
                }
            }

            Text(L.copyrightLine)
                .font(.system(size: 10.5, weight: .medium))
                .tracking(0.15)
                .foregroundStyle(t.secondaryInk.opacity(0.58))
        }
    }

    private func runEntranceChoreography() {
        withAnimation(QuranLiquidSpring.startReveal.delay(0.03)) {
            showTopBar = true
        }
        withAnimation(QuranLiquidSpring.startReveal.delay(0.11)) {
            showBismillah = true
        }
        withAnimation(.spring(duration: 0.72, bounce: 0.0).delay(0.19)) {
            showCalligraphy = true
        }
        withAnimation(.spring(duration: 0.64, bounce: 0.0).delay(0.32)) {
            drawRuleLines = true
        }
        withAnimation(QuranLiquidSpring.startReveal.delay(0.40)) {
            showSubtitle = true
        }
        withAnimation(QuranLiquidSpring.startReveal.delay(0.48)) {
            showBottomControls = true
        }
        withAnimation(.easeInOut(duration: 7.5).repeatForever(autoreverses: true)) {
            ambientPhase = true
        }
    }
}

// MARK: - Native iOS 26 / 27 Viscous Liquid Glass Slide-to-Read Control

private struct LiquidSlideToStartControl: View {
    let title: String
    let tokens: QuranThemeTokens
    let onUnlocked: () -> Void

    private let trackHeight: CGFloat = 58
    private let inset: CGFloat = 5
    private var thumbSize: CGFloat { trackHeight - inset * 2 }

    @State private var dragX: CGFloat = 0
    @State private var isDragging: Bool = false
    @State private var didComplete: Bool = false
    @State private var hapticBand: Int = 0
    @State private var chevronDrift: Bool = false

    var body: some View {
        GeometryReader { geo in
            let maxTravel = max(1, geo.size.width - thumbSize - inset * 2)
            let clampedX = didComplete ? maxTravel : min(maxTravel, max(0, dragX))
            let progress = min(1.0, max(0.0, clampedX / maxTravel))

            ZStack(alignment: .leading) {
                // Concentric Liquid Glass Capsule Track
                Capsule(style: .continuous)
                    .fill(Color.clear)
                    .quranGlassCapsule()

                // Progressive Liquid Trail Behind Thumb
                Capsule(style: .continuous)
                    .fill(tokens.accent.opacity(0.08 + 0.16 * progress))
                    .frame(width: thumbSize + inset * 2 + clampedX, height: trackHeight)

                // Centered Prompt Label (Fades smoothly as thumb crosses)
                HStack(spacing: 6) {
                    Text(title)
                        .id(title)
                        .font(.system(size: 14.5, weight: .medium))
                        .tracking(0.15)
                        .foregroundStyle(tokens.primaryInk.opacity(0.84))
                        .transition(.blurReplace)

                    Image(systemName: "chevron.right.2")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(tokens.secondaryInk.opacity(0.55))
                        .offset(x: chevronDrift ? 2.5 : -1.0)
                }
                .padding(.leading, thumbSize * 0.52)
                .frame(maxWidth: .infinity)
                .opacity(max(0, 1.0 - progress * 1.65))
                .allowsHitTesting(false)

                // Draggable Liquid Orb Thumb
                ZStack {
                    Circle()
                        .fill(didComplete ? tokens.accent : tokens.primaryButtonFill)
                        .shadow(color: Color.black.opacity(isDragging ? 0.18 : 0.10), radius: isDragging ? 10 : 6, x: 0, y: 3)

                    Image(systemName: didComplete ? "checkmark" : "arrow.right")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(tokens.primaryButtonLabel)
                        .contentTransition(.symbolEffect(.replace))
                }
                .frame(width: thumbSize, height: thumbSize)
                .scaleEffect(isDragging ? 1.05 : 1.0)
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
                            if currentPct >= 0.76 || (currentPct >= 0.55 && projected >= maxTravel * 0.92) {
                                completeSlide(maxTravel: maxTravel)
                            } else {
                                hapticBand = 0
                                withAnimation(.spring(duration: 0.44, bounce: 0.12)) {
                                    dragX = 0
                                }
                            }
                        }
                )
            }
        }
        .frame(maxWidth: 304)
        .frame(height: trackHeight)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.45).repeatForever(autoreverses: true)) {
                chevronDrift = true
            }
        }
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
        withAnimation(.spring(duration: 0.26, bounce: 0.05)) {
            dragX = maxTravel
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            onUnlocked()
        }
    }
}
