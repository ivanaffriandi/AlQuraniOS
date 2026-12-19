import SwiftUI

// MARK: - Clean, Simple, Minimalist Start Page (Inspired by noonios StudioSignInView)

struct QuranStartView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.colorScheme) private var systemScheme
    @Namespace private var langNamespace

    @State private var appeared: Bool = false
    @State private var glowDrift: Bool = false

    let onContinue: () -> Void

    var body: some View {
        let t = theme.tokens
        let isDark = (theme.preferredColorScheme ?? systemScheme) == .dark
        let lang = store.language

        ZStack {
            // Serene atmospheric photographic backdrop (switches live with quick atmosphere dots)
            QuranLiquidCanvas()
                .animation(.easeInOut(duration: 0.45), value: store.selectedTheme)

            // Gentle breathing halo behind mark for quiet living depth
            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                t.softGold.opacity(isDark ? 0.22 : 0.26),
                                t.accent.opacity(isDark ? 0.12 : 0.08),
                                .clear
                            ],
                            center: .center,
                            startRadius: 10,
                            endRadius: w * 0.65
                        )
                    )
                    .frame(width: w * 1.25, height: w * 1.25)
                    .offset(x: glowDrift ? w * 0.08 : -w * 0.08, y: h * 0.05)
                    .blur(radius: 40)
            }
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                // Top Language Pill (English default)
                HStack {
                    Spacer()
                    QuranSegmentedPillTrack {
                        ForEach(AppLanguage.allCases) { option in
                            let selected = store.language == option
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.language = option
                                }
                            } label: {
                                Text(option.shortLabel)
                                    .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(width: 44, height: 28)
                                    .modifier(
                                        ActiveGlassPillModifier(
                                            isActive: selected,
                                            id: "startLangPill",
                                            namespace: langNamespace
                                        )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(width: 100)
                }
                .padding(.horizontal, 22)
                .padding(.top, 14)
                .opacity(appeared ? 1 : 0)

                Spacer()

                // Center Focal Mark & Minimal Editorial Copy
                VStack(spacing: 22) {
                    QuranBrandMarkIcon(size: 74, pageColor: t.accent, starColor: t.softGold)
                        .shadow(color: t.accent.opacity(isDark ? 0.25 : 0.14), radius: 22, x: 0, y: 10)
                        .scaleEffect(appeared ? 1.0 : 0.90)

                    VStack(spacing: 8) {
                        Text("ٱقْرَأْ")
                            .font(store.arabicFontChoice.swiftUIFont(size: 40))
                            .foregroundStyle(t.accent.opacity(0.92))
                            .environment(\.layoutDirection, .rightToLeft)

                        Text("Al-Qur'an")
                            .font(.system(size: 32, weight: .semibold))
                            .tracking(-0.7)
                            .foregroundStyle(t.primaryInk)

                        Text(L.startSubtitle(lang))
                            .font(.system(size: 14.5, weight: .regular))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                    }
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 14)

                Spacer()

                // Subtle Bottom Controls: Atmosphere Swatches + Start CTA + Quiet Copyright
                VStack(spacing: 22) {
                    VStack(spacing: 10) {
                        Text(L.chooseAtmosphere(lang))
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)

                        HStack(spacing: 12) {
                            ForEach(QuranAppTheme.startPageQuickThemes) { option in
                                let selected = store.selectedTheme == option
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.viscous) {
                                        store.selectedTheme = option
                                    }
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(option == .system ? Color.gray.opacity(0.25) : option.tokens.canvas)
                                            .frame(width: 34, height: 34)
                                            .overlay {
                                                if option == .system {
                                                    HStack(spacing: 0) {
                                                        Color(red: 0.96, green: 0.95, blue: 0.93)
                                                        Color(red: 0.05, green: 0.06, blue: 0.05)
                                                    }
                                                    .clipShape(Circle())
                                                } else if let scenic = option.scenicKind,
                                                          let img = QuranScenicBackdropCache.previewThumb(for: scenic) {
                                                    Image(uiImage: img)
                                                        .resizable()
                                                        .scaledToFill()
                                                        .clipShape(Circle())
                                                }
                                            }

                                        if selected {
                                            Circle()
                                                .strokeBorder(t.accent, lineWidth: 2.2)
                                                .frame(width: 42, height: 42)
                                        } else {
                                            Circle()
                                                .strokeBorder(t.strongHairline, lineWidth: 0.8)
                                                .frame(width: 34, height: 34)
                                        }
                                    }
                                    .frame(width: 44, height: 44)
                                }
                                .quranLiquidPress(intensity: 1.18)
                                .accessibilityLabel(option.title(for: lang))
                            }
                        }
                    }

                    Button {
                        QuranHaptics.soft()
                        onContinue()
                    } label: {
                        HStack(spacing: 8) {
                            Text(L.startButton(lang))
                                .font(.system(size: 15, weight: .semibold))
                            QuranRoundedIcon(glyph: .chevronRight, size: 13, strokeWidth: 2.1)
                        }
                        .foregroundStyle(t.primaryButtonLabel)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background {
                            ZStack {
                                Capsule(style: .continuous).fill(t.primaryButtonFill)
                                Capsule(style: .continuous).fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.24), .clear],
                                        startPoint: .top,
                                        endPoint: .center
                                    )
                                )
                            }
                        }
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.42), .clear],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    lineWidth: 1.0
                                )
                        )
                        .shadow(color: t.primaryButtonFill.opacity(0.32), radius: 16, x: 0, y: 8)
                    }
                    .quranLiquidPress(intensity: 1.16)
                    .frame(maxWidth: 320)

                    Text(L.copyrightLine)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.68))
                }
                .padding(.horizontal, 26)
                .padding(.bottom, 22)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 18)
            }
        }
        .onAppear {
            withAnimation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.68).delay(0.05)) {
                appeared = true
            }
            withAnimation(.easeInOut(duration: 7.5).repeatForever(autoreverses: true)) {
                glowDrift = true
            }
        }
    }
}
