import SwiftUI

// MARK: - Elevated Minimalist Start Page (Live Atmosphere Preview + Clean Flat CTA)

struct QuranStartView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Namespace private var langNamespace

    @State private var appeared: Bool = false

    let onContinue: () -> Void

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let lang = store.language

        ZStack {
            QuranLiquidCanvas()
                .animation(.easeInOut(duration: 0.42), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.36), value: store.appearanceMode)

            // Soft stationary atmospheric halo behind brand mark (calm, serene, zero pulsing)
            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                t.softGold.opacity(isDark ? 0.18 : 0.22),
                                t.accent.opacity(isDark ? 0.12 : 0.07),
                                .clear
                            ],
                            center: .center,
                            startRadius: 12,
                            endRadius: w * 0.62
                        )
                    )
                    .frame(width: w * 1.18, height: w * 1.18)
                    .position(x: w * 0.5, y: h * 0.30)
                    .blur(radius: 36)
            }
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                // Top Row: Appearance orb + EN / ID segmented pill
                HStack {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.appearanceMode = isDark ? .light : .dark
                        }
                    } label: {
                        Image(systemName: isDark ? "sun.max" : "moon")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 38, height: 38)
                            .quranGlassOrb(interactive: true)
                    }
                    .quranLiquidPress()

                    Spacer()

                    QuranSegmentedPillTrack {
                        ForEach(AppLanguage.allCases) { option in
                            let selected = store.language == option
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) { store.language = option }
                            } label: {
                                Text(option.shortLabel)
                                    .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(width: 44, height: 28)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "startLangPill", namespace: langNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(width: 100)
                }
                .padding(.top, 10)
                .opacity(appeared ? 1 : 0)

                Spacer(minLength: 20)

                // Hero Emblem with delicate concentric geometry
                VStack(spacing: 18) {
                    ZStack {
                        Circle()
                            .strokeBorder(t.hairline.opacity(0.65), lineWidth: 0.75)
                            .frame(width: 132, height: 132)
                        Circle()
                            .strokeBorder(t.strongHairline.opacity(0.55), lineWidth: 0.8)
                            .frame(width: 98, height: 98)
                        Circle()
                            .fill(t.elevatedSurface.opacity(isDark ? 0.55 : 0.72))
                            .frame(width: 78, height: 78)
                            .overlay(
                                Circle()
                                    .strokeBorder(t.strongHairline, lineWidth: 0.8)
                            )
                        QuranBrandMarkIcon(size: 46, pageColor: t.accent, starColor: t.softGold)
                    }
                    .scaleEffect(appeared ? 1.0 : 0.88)

                    VStack(spacing: 7) {
                        Text(QuranRepository.bismillahArabic)
                            .font(store.arabicFontChoice.swiftUIFont(size: 23))
                            .foregroundStyle(t.accent.opacity(0.92))
                            .environment(\.layoutDirection, .rightToLeft)

                        Text("Al-Qur'an")
                            .font(.system(size: 32, weight: .semibold))
                            .tracking(-0.75)
                            .foregroundStyle(t.primaryInk)

                        Text(L.startSubtitle(lang))
                            .font(.system(size: 14.5))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                    }
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 12)

                Spacer(minLength: 24)

                // Live Miniature Theme Preview Card
                livePreviewCard(tokens: t, lang: lang)
                    .frame(maxWidth: 340)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 14)

                Spacer(minLength: 24)

                // Atmosphere swatches + clean flat Start Reading CTA + copyright
                VStack(spacing: 18) {
                    VStack(spacing: 10) {
                        Text(L.chooseAtmosphere(lang))
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)

                        HStack(spacing: 10) {
                            ForEach(QuranAppTheme.startPageQuickThemes) { option in
                                let selected = store.selectedTheme == option
                                let preview = option.previewTokens(isDark: isDark)
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.viscous) { store.selectedTheme = option }
                                } label: {
                                    VStack(spacing: 5) {
                                        ZStack {
                                            Circle()
                                                .fill(preview.canvas)
                                                .frame(width: 36, height: 36)
                                                .overlay {
                                                    if let scenic = option.scenicKind,
                                                       let img = QuranScenicBackdropCache.previewThumb(for: scenic, isDark: isDark) {
                                                        Image(uiImage: img)
                                                            .resizable()
                                                            .scaledToFill()
                                                            .clipShape(Circle())
                                                    }
                                                }
                                                .overlay(
                                                    Circle()
                                                        .fill(preview.accent)
                                                        .frame(width: 7, height: 7)
                                                )

                                            Circle()
                                                .strokeBorder(selected ? t.accent : t.strongHairline, lineWidth: selected ? 2.2 : 0.8)
                                                .frame(width: selected ? 44 : 36, height: selected ? 44 : 36)
                                        }
                                        .frame(width: 46, height: 46)

                                        Text(option.title(for: lang))
                                            .font(.system(size: 10.5, weight: selected ? .semibold : .regular))
                                            .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                            .lineLimit(1)
                                    }
                                    .frame(width: 64)
                                }
                                .quranLiquidPress(intensity: 1.05)
                                .accessibilityLabel(option.title(for: lang))
                            }
                        }
                    }

                    // Intentionally clean flat button (zero glossy/liquid over-styling)
                    Button {
                        QuranHaptics.soft()
                        onContinue()
                    } label: {
                        HStack(spacing: 8) {
                            Text(L.startButton(lang))
                                .font(.system(size: 15.5, weight: .semibold))
                            Image(systemName: "arrow.right")
                                .font(.system(size: 13.5, weight: .semibold))
                        }
                        .foregroundStyle(t.primaryButtonLabel)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(t.primaryButtonFill, in: Capsule(style: .continuous))
                        .contentShape(Capsule(style: .continuous))
                    }
                    .quranLiquidPress(intensity: 0.92)
                    .frame(maxWidth: 340)

                    Text(L.copyrightLine)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.68))
                }
                .padding(.bottom, max(12, QuranDeviceMetrics.dockBottomMargin - 4))
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 16)
            }
            .padding(.horizontal, 22)
        }
        .onAppear {
            withAnimation(.spring(response: 0.65, dampingFraction: 0.80).delay(0.04)) {
                appeared = true
            }
        }
    }

    private func livePreviewCard(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Al-Fatihah · 1:6")
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.accent)
                Spacer()
                Text(store.selectedTheme.title(for: lang))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 3)
                    .background(t.insetSurface, in: Capsule())
            }

            QuranArabicText(
                text: "ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ \u{FD3F}٦\u{FD3E}",
                font: store.arabicFontChoice.swiftUIFont(size: 27),
                color: t.primaryInk,
                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8)
            )

            Text(L.startPreviewVerse(lang))
                .font(.system(size: 13))
                .foregroundStyle(t.secondaryInk)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .quranEditorialSurface(cornerRadius: 22)
        .animation(.easeInOut(duration: 0.32), value: store.selectedTheme)
        .animation(.easeInOut(duration: 0.25), value: store.appearanceMode)
    }
}
