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
    @State private var showBismillahInterlude: Bool = false
    @State private var fadeOutBismillah: Bool = false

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

                        Image("ThuluthCalligraphyMark")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 176)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: isDark
                                        ? [t.primaryInk, t.softGold.opacity(0.92), t.primaryInk]
                                        : [t.primaryInk, t.primaryInk.opacity(0.88)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: t.softGold.opacity(isDark ? 0.18 : 0.08), radius: 16, x: 0, y: 4)
                            .padding(.vertical, 6)
                            .accessibilityLabel("Al-Qur'an al-Karim")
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
            .allowsHitTesting(!isLaunching)

            // Post-Slide Pure English Bismillah Interlude (Zero Arabic, Zero Transliteration!)
            if showBismillahInterlude {
                Text("In the name of Allah, the Entirely Merciful, the Especially Merciful.")
                    .font(.system(size: 16, weight: .regular))
                    .tracking(0.1)
                    .lineSpacing(4.5)
                    .foregroundStyle(t.primaryInk.opacity(isDark ? 0.94 : 0.88))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 292)
                    .padding(.horizontal, 28)
                    .opacity(fadeOutBismillah ? 0 : 1)
                    .scaleEffect(fadeOutBismillah ? 1.02 : 1.0)
                    .blur(radius: fadeOutBismillah ? 4 : 0)
                    .transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.96)).combined(with: AnyTransition(.blurReplace)),
                            removal: .opacity
                        )
                    )
                    .allowsHitTesting(false)
            }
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
                                        } else if option == .jumuah {
                                            Image(systemName: "sun.max.fill")
                                                .font(.system(size: 10.5, weight: .semibold))
                                                .foregroundStyle(preview.accent)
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
            QuranLiquidSlideControl(
                title: lang == .english ? "Slide to Read" : "Geser untuk Mulai",
                labelColor: t.secondaryInk.opacity(0.88),
                shimmerColor: t.primaryInk.opacity(isDark ? 0.88 : 0.76),
                knobFill: isDark ? Color.white.opacity(0.95) : Color.white,
                knobIconColor: isDark ? Color(white: 0.10) : t.primaryInk,
                progressFill: t.primaryInk.opacity(isDark ? 0.11 : 0.06)
            ) {
                guard !isLaunching else { return }
                withAnimation(.easeInOut(duration: 0.32)) {
                    isLaunching = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                    withAnimation(.spring(duration: 0.65, bounce: 0.0)) {
                        showBismillahInterlude = true
                    }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.56) {
                    withAnimation(.easeInOut(duration: 0.30)) {
                        fadeOutBismillah = true
                    }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.84) {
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

// MARK: - Classical Diwan Thuluth Master Calligraphy Vector (No Lines, No Dots)

private struct QuranMasterCalligraphyView: View {
    static let aspectRatio: CGFloat = 1.8988
    let color: Color

    private static let rawGlyphData: String =
        "M0.1311,0.3057 Q0.1311,0.3082,0.1291,0.3156 Q0.1271,0.3229,0.1264,0.3229 Q0.1211,0.3212,0.1145,0.3162 Q0.1011,0.3551,0.0612,0.3969 Q0.0577,0.4003,0.0443,0.4103 Q0.0308,0.4203,0.0302,0.4191 Q0.0293,0.4170,0.0441,0.4019 Q0.0941,0.3513,0.1112,0.3137 Q0.0963,0.3007,0.0963,0.2831 Q0.0963,0.2727,0.1026,0.2578 Q0.1090,0.2430,0.1148,0.2430 Q0.1220,0.2430,0.1220,0.2735 Q0.1220,0.2852,0.1198,0.2974 Q0.1311,0.3045,0.1311,0.3057 Z M0.1163,0.2949 Q0.1196,0.2660,0.1112,0.2660 Q0.1035,0.2660,0.1035,0.2781 Q0.1035,0.2861,0.1163,0.2949 Z|M0.2104,0.6119 Q0.2134,0.6119,0.2134,0.6236 Q0.2134,0.6537,0.2051,0.6537 Q0.2064,0.6742,0.2053,0.6934 Q0.2042,0.7093,0.2031,0.7102 Q0.1985,0.7135,0.1885,0.7031 Q0.1797,0.6939,0.1760,0.6851 Q0.1656,0.6604,0.1689,0.6336 Q0.1626,0.6294,0.1559,0.6294 Q0.1211,0.6294,0.0718,0.7453 Q0.0493,0.7984,0.0352,0.7984 Q0.0194,0.7984,0.0097,0.7771 Q0.0000,0.7558,0.0000,0.7240 Q0.0000,0.6834,0.0130,0.6374 Q0.0225,0.6035,0.0267,0.6085 Q0.0269,0.6090,0.0269,0.6098 Q0.0269,0.6115,0.0183,0.6424 Q0.0062,0.6863,0.0062,0.7177 Q0.0062,0.7654,0.0275,0.7654 Q0.0443,0.7654,0.0694,0.7068 Q0.1209,0.5872,0.1599,0.5872 Q0.1663,0.5872,0.1722,0.5897 Q0.1729,0.5788,0.1749,0.5788 Q0.1758,0.5788,0.1778,0.5855 Q0.1802,0.5935,0.1822,0.5964 Q0.1932,0.6119,0.2104,0.6119 Z|M0.2438,0.5734 Q0.2438,0.6064,0.2366,0.6261 Q0.2260,0.6537,0.2051,0.6537 Q0.2020,0.6537,0.2020,0.6420 Q0.2020,0.6119,0.2104,0.6119 Q0.2181,0.6119,0.2284,0.6018 Q0.2379,0.5926,0.2379,0.5880 Q0.2379,0.5784,0.2317,0.5615 Q0.2256,0.5445,0.2256,0.5458 Q0.2256,0.5420,0.2273,0.5251 Q0.2291,0.5082,0.2300,0.5082 Q0.2324,0.5082,0.2374,0.5261 Q0.2438,0.5487,0.2438,0.5734 Z M0.2601,0.7733 L0.2491,0.8110 L0.2267,0.7859 L0.2174,0.8172 L0.1945,0.7917 L0.2055,0.7541 L0.2280,0.7792 L0.2372,0.7478 Z|M0.2987,0.8984 Q0.2991,0.9009,0.2971,0.9092 Q0.2952,0.9176,0.2943,0.9184 Q0.2663,0.9377,0.2383,0.9573 Q0.2026,0.9829,0.1870,1.0000 Q0.1861,0.9967,0.1871,0.9877 Q0.1881,0.9787,0.1896,0.9774 Q0.2392,0.9348,0.2987,0.8984 Z|M0.3269,0.6119 Q0.3300,0.6119,0.3300,0.6236 Q0.3300,0.6537,0.3216,0.6537 Q0.3227,0.6667,0.3207,0.6918 Q0.3187,0.7169,0.3150,0.7281 Q0.3035,0.7637,0.2729,0.7984 Q0.2414,0.8344,0.2198,0.8344 Q0.1782,0.8344,0.1782,0.7499 Q0.1782,0.6959,0.1892,0.6575 Q0.1923,0.6470,0.1945,0.6495 Q0.1947,0.6495,0.1912,0.6738 Q0.1870,0.7022,0.1870,0.7231 Q0.1870,0.7913,0.2242,0.7913 Q0.2480,0.7913,0.2795,0.7512 Q0.3145,0.7068,0.3145,0.6943 Q0.3145,0.6767,0.3065,0.6464 Q0.2985,0.6161,0.2985,0.6182 Q0.2985,0.6148,0.3004,0.5960 Q0.3024,0.5772,0.3031,0.5772 Q0.3040,0.5772,0.3068,0.5872 Q0.3101,0.5985,0.3117,0.6010 Q0.3174,0.6115,0.3269,0.6119 Z|M0.4198,0.0029 Q0.4205,0.0054,0.4185,0.0138 Q0.4165,0.0222,0.4156,0.0230 Q0.3877,0.0422,0.3597,0.0619 Q0.3240,0.0878,0.3084,0.1050 Q0.3075,0.1012,0.3084,0.0924 Q0.3095,0.0832,0.3108,0.0820 Q0.3606,0.0393,0.4198,0.0029 Z|M0.4681,0.1493 Q0.4681,0.1644,0.4619,0.1911 Q0.4476,0.2535,0.4361,0.2890 Q0.4326,0.2999,0.4317,0.2990 Q0.4315,0.2982,0.4315,0.2969 Q0.4315,0.2865,0.4379,0.2581 Q0.4425,0.2384,0.4493,0.2154 Q0.4551,0.1957,0.4551,0.1815 Q0.4551,0.1690,0.4474,0.1690 Q0.4236,0.1690,0.3414,0.2409 Q0.2626,0.3095,0.2626,0.3187 Q0.2626,0.3296,0.2822,0.3555 Q0.3148,0.3982,0.3308,0.4241 Q0.3518,0.4580,0.3879,0.5370 Q0.4022,0.5684,0.4068,0.5759 Q0.4209,0.5993,0.4352,0.5993 Q0.4383,0.5993,0.4383,0.6110 Q0.4383,0.6412,0.4300,0.6412 Q0.4134,0.6412,0.3985,0.6140 Q0.3919,0.6023,0.3767,0.5629 Q0.3621,0.5253,0.3544,0.5140 Q0.3615,0.5425,0.3615,0.5805 Q0.3615,0.5947,0.3599,0.6052 Q0.3535,0.6529,0.3216,0.6529 Q0.3185,0.6529,0.3185,0.6412 Q0.3185,0.6110,0.3269,0.6110 Q0.3399,0.6110,0.3489,0.6006 Q0.3546,0.5939,0.3546,0.5897 Q0.3546,0.5675,0.3414,0.5307 Q0.3244,0.4839,0.3002,0.4375 Q0.2786,0.3986,0.2573,0.3597 Q0.2555,0.3563,0.2555,0.3446 Q0.2555,0.3271,0.2584,0.3066 Q0.2617,0.2844,0.2656,0.2790 Q0.2833,0.2551,0.3088,0.2330 Q0.3423,0.2037,0.3756,0.1744 Q0.4350,0.1255,0.4553,0.1255 Q0.4681,0.1255,0.4681,0.1493 Z|M0.4407,0.0535 Q0.4407,0.0937,0.4216,0.0937 Q0.4123,0.0937,0.4123,0.0719 Q0.4123,0.0468,0.4207,0.0230 Q0.4231,0.0092,0.4244,0.0092 Q0.4258,0.0092,0.4249,0.0125 Q0.4236,0.0184,0.4236,0.0230 Q0.4407,0.0422,0.4407,0.0535 Z M0.4352,0.0623 Q0.4352,0.0602,0.4287,0.0512 Q0.4222,0.0422,0.4216,0.0422 Q0.4209,0.0422,0.4193,0.0510 Q0.4176,0.0598,0.4176,0.0636 Q0.4176,0.0724,0.4229,0.0724 Q0.4251,0.0724,0.4302,0.0688 Q0.4352,0.0652,0.4352,0.0623 Z|M0.4742,0.5286 Q0.4744,0.5734,0.4634,0.6056 Q0.4513,0.6412,0.4300,0.6412 Q0.4269,0.6412,0.4269,0.6294 Q0.4269,0.5993,0.4352,0.5993 Q0.4454,0.5993,0.4537,0.5893 Q0.4632,0.5776,0.4626,0.5609 Q0.4606,0.5077,0.4491,0.3823 Q0.4449,0.3384,0.4377,0.2426 Q0.4337,0.2359,0.4344,0.2325 Q0.4355,0.2263,0.4385,0.2108 Q0.4427,0.1903,0.4436,0.1903 Q0.4456,0.1903,0.4568,0.2388 Q0.4683,0.2886,0.4683,0.2940 Q0.4683,0.2949,0.4681,0.2953 Q0.4665,0.2974,0.4615,0.2869 Q0.4599,0.2836,0.4537,0.2719 Q0.4608,0.3480,0.4678,0.4241 Q0.4740,0.4918,0.4742,0.5286 Z|M0.5438,0.5680 Q0.5438,0.5868,0.5416,0.6064 Q0.5379,0.6428,0.5352,0.6428 Q0.5337,0.6428,0.5333,0.6278 Q0.5322,0.5956,0.5322,0.5918 Q0.5280,0.5132,0.5110,0.3279 Q0.5062,0.2765,0.4982,0.1740 Q0.4943,0.1673,0.4949,0.1639 Q0.4967,0.1547,0.5004,0.1368 Q0.5035,0.1217,0.5042,0.1217 Q0.5055,0.1217,0.5174,0.1702 Q0.5306,0.2242,0.5289,0.2267 Q0.5271,0.2288,0.5220,0.2183 Q0.5205,0.2150,0.5143,0.2033 Q0.5220,0.2806,0.5368,0.4496 Q0.5438,0.5379,0.5438,0.5680 Z|M0.6330,0.1803 Q0.6330,0.1828,0.6311,0.1901 Q0.6291,0.1974,0.6284,0.1974 Q0.6231,0.1957,0.6165,0.1907 Q0.6031,0.2296,0.5632,0.2714 Q0.5597,0.2748,0.5463,0.2848 Q0.5328,0.2949,0.5322,0.2936 Q0.5313,0.2915,0.5460,0.2765 Q0.5960,0.2258,0.6132,0.1882 Q0.5982,0.1752,0.5982,0.1577 Q0.5982,0.1472,0.6046,0.1324 Q0.6110,0.1175,0.6167,0.1175 Q0.6240,0.1175,0.6240,0.1481 Q0.6240,0.1598,0.6218,0.1719 Q0.6330,0.1790,0.6330,0.1803 Z M0.6183,0.1694 Q0.6216,0.1405,0.6132,0.1405 Q0.6055,0.1405,0.6055,0.1527 Q0.6055,0.1606,0.6183,0.1694 Z|M0.6936,0.5554 Q0.6936,0.5822,0.6874,0.6064 Q0.6800,0.6353,0.6363,0.6809 Q0.5874,0.7323,0.5515,0.7323 Q0.5123,0.7323,0.4974,0.6708 Q0.4905,0.6428,0.4905,0.6127 Q0.4905,0.5634,0.5011,0.5178 Q0.5051,0.5006,0.5064,0.5015 Q0.5086,0.5031,0.5055,0.5207 Q0.5007,0.5479,0.5004,0.5801 Q0.5000,0.6876,0.5581,0.6876 Q0.5896,0.6876,0.6394,0.6370 Q0.6844,0.5914,0.6844,0.5801 Q0.6844,0.5701,0.6751,0.5253 Q0.6650,0.4772,0.6639,0.4647 Q0.6617,0.4621,0.6617,0.4588 Q0.6617,0.4542,0.6634,0.4358 Q0.6656,0.4149,0.6670,0.4149 Q0.6674,0.4149,0.6744,0.4299 Q0.6899,0.4617,0.6872,0.4668 Q0.6861,0.4693,0.6778,0.4621 Q0.6936,0.5286,0.6936,0.5554 Z M0.6529,0.2982 L0.6419,0.3358 L0.6189,0.3103 L0.6300,0.2727 Z|M0.7469,0.5680 Q0.7469,0.5868,0.7447,0.6064 Q0.7410,0.6428,0.7383,0.6428 Q0.7368,0.6428,0.7363,0.6278 Q0.7352,0.5956,0.7352,0.5918 Q0.7311,0.5132,0.7141,0.3279 Q0.7093,0.2765,0.7013,0.1740 Q0.6974,0.1673,0.6980,0.1639 Q0.6998,0.1547,0.7035,0.1368 Q0.7066,0.1217,0.7073,0.1217 Q0.7086,0.1217,0.7205,0.1702 Q0.7337,0.2242,0.7319,0.2267 Q0.7302,0.2288,0.7251,0.2183 Q0.7236,0.2150,0.7174,0.2033 Q0.7251,0.2806,0.7399,0.4496 Q0.7469,0.5379,0.7469,0.5680 Z M0.7760,0.0059 Q0.7760,0.0247,0.7628,0.0686 Q0.7619,0.0715,0.7612,0.0698 Q0.7606,0.0678,0.7610,0.0640 Q0.7621,0.0544,0.7663,0.0422 Q0.7698,0.0314,0.7709,0.0201 Q0.7271,0.0606,0.6958,0.0606 Q0.6804,0.0606,0.6612,0.0514 Q0.6623,0.0648,0.6615,0.0753 Q0.6601,0.0874,0.6584,0.0870 Q0.6568,0.0870,0.6573,0.0836 Q0.6584,0.0774,0.6584,0.0736 Q0.6584,0.0464,0.6467,0.0192 Q0.6474,0.0125,0.6489,0.0059 Q0.6491,0.0059,0.6535,0.0171 Q0.6623,0.0393,0.6960,0.0402 Q0.7258,0.0406,0.7652,0.0059 Q0.7718,0.0000,0.7725,0.0000 Q0.7760,0.0000,0.7760,0.0059 Z|M0.7789,0.2334 Q0.7789,0.2735,0.7597,0.2735 Q0.7504,0.2735,0.7504,0.2518 Q0.7504,0.2267,0.7588,0.2028 Q0.7612,0.1890,0.7626,0.1890 Q0.7639,0.1890,0.7630,0.1924 Q0.7617,0.1982,0.7617,0.2028 Q0.7789,0.2221,0.7789,0.2334 Z M0.7733,0.2422 Q0.7733,0.2401,0.7669,0.2311 Q0.7604,0.2221,0.7597,0.2221 Q0.7590,0.2221,0.7574,0.2309 Q0.7557,0.2396,0.7557,0.2434 Q0.7557,0.2522,0.7610,0.2522 Q0.7632,0.2522,0.7683,0.2486 Q0.7733,0.2451,0.7733,0.2422 Z|M0.9000,0.1803 Q0.9000,0.1828,0.8980,0.1901 Q0.8960,0.1974,0.8954,0.1974 Q0.8901,0.1957,0.8835,0.1907 Q0.8700,0.2296,0.8302,0.2714 Q0.8267,0.2748,0.8132,0.2848 Q0.7998,0.2949,0.7991,0.2936 Q0.7982,0.2915,0.8130,0.2765 Q0.8630,0.2258,0.8802,0.1882 Q0.8652,0.1752,0.8652,0.1577 Q0.8652,0.1472,0.8716,0.1324 Q0.8780,0.1175,0.8837,0.1175 Q0.8910,0.1175,0.8910,0.1481 Q0.8910,0.1598,0.8888,0.1719 Q0.9000,0.1790,0.9000,0.1803 Z M0.8852,0.1694 Q0.8885,0.1405,0.8802,0.1405 Q0.8725,0.1405,0.8725,0.1527 Q0.8725,0.1606,0.8852,0.1694 Z|M0.8987,0.6119 Q0.9018,0.6119,0.9018,0.6236 Q0.9018,0.6537,0.8934,0.6537 Q0.8826,0.6537,0.8749,0.6349 Q0.8709,0.6244,0.8645,0.5960 Q0.8207,0.6324,0.8086,0.6478 Q0.7872,0.6742,0.7667,0.7307 Q0.7535,0.7670,0.7467,0.7779 Q0.7381,0.7913,0.7253,0.7913 Q0.7112,0.7913,0.7020,0.7721 Q0.6919,0.7503,0.6919,0.7131 Q0.6919,0.6671,0.7066,0.6173 Q0.7132,0.5951,0.7156,0.5977 Q0.7174,0.5997,0.7104,0.6257 Q0.6985,0.6692,0.6985,0.7093 Q0.6985,0.7574,0.7222,0.7574 Q0.7379,0.7574,0.7551,0.7148 Q0.7833,0.6441,0.7993,0.6211 Q0.8108,0.6048,0.8581,0.5613 Q0.8518,0.5232,0.8518,0.5069 Q0.8518,0.4818,0.8587,0.4557 Q0.8656,0.4295,0.8740,0.4295 Q0.8811,0.4295,0.8883,0.4500 Q0.8960,0.4718,0.8960,0.4964 Q0.8960,0.5228,0.8934,0.5395 Q0.8896,0.5655,0.8762,0.5826 Q0.8833,0.6119,0.8987,0.6119 Z M0.8879,0.5220 Q0.8879,0.5128,0.8816,0.4935 Q0.8753,0.4743,0.8711,0.4743 Q0.8678,0.4743,0.8639,0.4841 Q0.8599,0.4939,0.8599,0.4990 Q0.8599,0.5040,0.8634,0.5234 Q0.8670,0.5429,0.8692,0.5500 Q0.8879,0.5312,0.8879,0.5220 Z M0.8857,0.3438 L0.8747,0.3814 L0.8522,0.3563 L0.8430,0.3877 L0.8200,0.3622 L0.8311,0.3246 L0.8535,0.3496 L0.8628,0.3183 Z|M0.9042,0.0661 Q0.9042,0.1062,0.8850,0.1062 Q0.8758,0.1062,0.8758,0.0845 Q0.8758,0.0594,0.8841,0.0355 Q0.8866,0.0217,0.8879,0.0217 Q0.8892,0.0217,0.8883,0.0251 Q0.8870,0.0309,0.8870,0.0355 Q0.9042,0.0548,0.9042,0.0661 Z M0.8987,0.0749 Q0.8987,0.0728,0.8922,0.0638 Q0.8857,0.0548,0.8850,0.0548 Q0.8844,0.0548,0.8827,0.0636 Q0.8811,0.0724,0.8811,0.0761 Q0.8811,0.0849,0.8863,0.0849 Q0.8885,0.0849,0.8936,0.0813 Q0.8987,0.0778,0.8987,0.0749 Z|M0.9377,0.5412 Q0.9379,0.5859,0.9269,0.6182 Q0.9148,0.6537,0.8934,0.6537 Q0.8903,0.6537,0.8903,0.6420 Q0.8903,0.6119,0.8987,0.6119 Q0.9088,0.6119,0.9172,0.6018 Q0.9267,0.5901,0.9260,0.5734 Q0.9240,0.5203,0.9064,0.3279 Q0.9015,0.2765,0.8936,0.1740 Q0.8896,0.1673,0.8903,0.1639 Q0.8938,0.1460,0.8958,0.1368 Q0.8991,0.1217,0.8998,0.1217 Q0.9018,0.1217,0.9130,0.1702 Q0.9244,0.2200,0.9244,0.2254 Q0.9244,0.2263,0.9242,0.2267 Q0.9227,0.2288,0.9174,0.2183 Q0.9159,0.2150,0.9099,0.2033 Q0.9189,0.3011,0.9280,0.3990 Q0.9374,0.5044,0.9377,0.5412 Z|M1.0000,0.5680 Q1.0000,0.5868,0.9978,0.6064 Q0.9941,0.6428,0.9914,0.6428 Q0.9899,0.6428,0.9894,0.6278 Q0.9883,0.5956,0.9883,0.5918 Q0.9841,0.5132,0.9672,0.3279 Q0.9623,0.2765,0.9544,0.1740 Q0.9504,0.1673,0.9511,0.1639 Q0.9529,0.1547,0.9566,0.1368 Q0.9597,0.1217,0.9604,0.1217 Q0.9617,0.1217,0.9736,0.1702 Q0.9868,0.2242,0.9850,0.2267 Q0.9833,0.2288,0.9782,0.2183 Q0.9767,0.2150,0.9705,0.2033 Q0.9782,0.2806,0.9930,0.4496 Q1.0000,0.5379,1.0000,0.5680 Z"

    private static let cachedGlyphPaths: [CGPath] = {
        rawGlyphData.split(separator: "|").map { glyphStr in
            let path = CGMutablePath()
            for tok in glyphStr.split(separator: " ") {
                guard let cmd = tok.first else { continue }
                let nums = tok.dropFirst().split(separator: ",").compactMap { Double($0) }
                switch cmd {
                case "M" where nums.count >= 2:
                    path.move(to: CGPoint(x: nums[0], y: nums[1]))
                case "L" where nums.count >= 2:
                    path.addLine(to: CGPoint(x: nums[0], y: nums[1]))
                case "Q" where nums.count >= 4:
                    path.addQuadCurve(
                        to: CGPoint(x: nums[2], y: nums[3]),
                        control: CGPoint(x: nums[0], y: nums[1])
                    )
                case "C" where nums.count >= 6:
                    path.addCurve(
                        to: CGPoint(x: nums[4], y: nums[5]),
                        control1: CGPoint(x: nums[0], y: nums[1]),
                        control2: CGPoint(x: nums[2], y: nums[3])
                    )
                case "Z":
                    path.closeSubpath()
                default:
                    break
                }
            }
            return path
        }
    }()

    var body: some View {
        Canvas { ctx, size in
            let scaleX = size.width
            let scaleY = size.height
            var transform = CGAffineTransform(scaleX: scaleX, y: scaleY)
            for glyph in Self.cachedGlyphPaths {
                if let scaled = glyph.copy(using: &transform) {
                    ctx.fill(Path(scaled), with: .color(color), style: FillStyle(eoFill: false))
                }
            }
        }
    }
}
