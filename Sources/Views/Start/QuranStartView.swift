import SwiftUI

// MARK: - Editorial Minimalist Start Page (Precision Staggered Micro-Choreography, Zero App Logo, Flat CTA)

struct QuranStartView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    @Namespace private var langNamespace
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
            // Archival paper canvas with smooth cross-dissolve on theme or appearance change
            QuranLiquidCanvas(readingFocus: true)
                .animation(.easeInOut(duration: 0.42), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.34), value: isDark)

            // Whisper-subtle ambient paper light drift (imperceptible editorial depth, zero flashy glow)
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
                // Stage 1: Minimal Top Utility Bar (Appearance Orb · Quiet Hijri Date · EN/ID Pill)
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

                    // Precision Animated Editorial Rule (diamond settles to 45° while hairlines draw outward)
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

                // Stage 6: Sliding Paper-Swatch Strip + Clean Flat Solid CTA + Understated Credit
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
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 38, height: 38)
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

            QuranSegmentedPillTrack {
                ForEach(AppLanguage.allCases) { option in
                    let selected = store.language == option
                    Button {
                        guard store.language != option else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.language = option
                        }
                    } label: {
                        Text(option.shortLabel)
                            .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                            .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                            .frame(width: 40, height: 28)
                            .modifier(ActiveGlassPillModifier(isActive: selected, id: "startLangPill", namespace: langNamespace))
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: 92)
        }
    }

    private func bottomControlsSection(tokens t: QuranThemeTokens, isDark: Bool, lang: AppLanguage) -> some View {
        VStack(spacing: 22) {
            // Tactile Paper & Tone Selector with Fluid Matched-Geometry Ring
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

            // Clean Flat Start Reading Button (Solid capsule, crisp arrow micro-motion, zero glossy bloat)
            StartReadingFlatButton(
                title: L.startButton(lang),
                fill: t.primaryButtonFill,
                labelColor: t.primaryButtonLabel
            ) {
                guard !isLaunching else { return }
                QuranHaptics.soft()
                withAnimation(.spring(duration: 0.22, bounce: 0.0)) {
                    isLaunching = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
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

private struct StartReadingFlatButton: View {
    let title: String
    let fill: Color
    let labelColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .id(title)
                .font(.system(size: 15.5, weight: .semibold))
                .tracking(-0.15)
                .transition(.blurReplace)
        }
        .buttonStyle(StartFlatButtonStyle(fill: fill, labelColor: labelColor))
    }
}

private struct StartFlatButtonStyle: ButtonStyle {
    let fill: Color
    let labelColor: Color

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        HStack(spacing: 8) {
            configuration.label
            Image(systemName: "arrow.right")
                .font(.system(size: 12.5, weight: .semibold))
                .offset(x: pressed ? 3.5 : 0)
        }
        .foregroundStyle(labelColor)
        .frame(maxWidth: 312)
        .frame(height: 52)
        .background(fill, in: Capsule(style: .continuous))
        .contentShape(Capsule(style: .continuous))
        .scaleEffect(pressed ? 0.978 : 1.0)
        .opacity(pressed ? 0.92 : 1.0)
        .animation(QuranLiquidSpring.jellyPress, value: pressed)
    }
}
