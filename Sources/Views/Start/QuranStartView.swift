import SwiftUI

// MARK: - Editorial Minimalist Start Page (Serene Calm Atmosphere + Live Verse Card + Clean Flat CTA)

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
            // Soft, serene atmospheric canvas (never noisy behind typography)
            QuranLiquidCanvas(readingFocus: true)
                .animation(.easeInOut(duration: 0.42), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.36), value: store.appearanceMode)

            // Gentle stationary light bloom in the upper sky
            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                Ellipse()
                    .fill(
                        RadialGradient(
                            colors: [
                                t.accent.opacity(isDark ? 0.22 : 0.14),
                                t.softGold.opacity(isDark ? 0.10 : 0.10),
                                .clear
                            ],
                            center: .center,
                            startRadius: 8,
                            endRadius: w * 0.62
                        )
                    )
                    .frame(width: w * 1.15, height: w * 0.90)
                    .position(x: w * 0.5, y: h * 0.24)
                    .blur(radius: 34)
            }
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                // Top Chrome: Light/Dark Orb + EN/ID Segmented Pill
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
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)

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

                Spacer(minLength: 26)

                // Sculpted Hero Brand Emblem + Editorial Heading
                VStack(spacing: 20) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(t.elevatedSurface.opacity(isDark ? 0.72 : 0.90))
                            .frame(width: 84, height: 84)
                            .overlay(
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .strokeBorder(
                                        LinearGradient(
                                            colors: [
                                                isDark ? Color.white.opacity(0.24) : Color.white.opacity(0.95),
                                                t.hairline
                                            ],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        ),
                                        lineWidth: 0.9
                                    )
                            )
                            .shadow(color: t.accent.opacity(isDark ? 0.25 : 0.12), radius: 22, x: 0, y: 10)

                        QuranBrandMarkIcon(size: 52, pageColor: t.accent, starColor: t.softGold)
                    }
                    .scaleEffect(appeared ? 1.0 : 0.88)

                    VStack(spacing: 8) {
                        Text(QuranRepository.bismillahArabic)
                            .font(store.arabicFontChoice.swiftUIFont(size: 24))
                            .foregroundStyle(t.accent.opacity(0.90))
                            .environment(\.layoutDirection, .rightToLeft)

                        Text("Al-Qur'an")
                            .font(.system(size: 36, weight: .semibold))
                            .tracking(-0.9)
                            .foregroundStyle(t.primaryInk)

                        Text(L.startSubtitle(lang))
                            .font(.system(size: 15, weight: .regular))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                    }
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 12)

                Spacer(minLength: 28)

                // Elevated Live Theme Preview Verse Card
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(t.accent)
                                .frame(width: 6, height: 6)
                            Text("Al-Fatihah · 1:6")
                                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.accent)
                        }

                        Spacer()

                        Text(store.selectedTheme.title(for: lang))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3.5)
                            .background(t.insetSurface, in: Capsule())
                    }

                    QuranArabicText(
                        text: "ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ \u{FD3F}٦\u{FD3E}",
                        font: store.arabicFontChoice.swiftUIFont(size: 29),
                        color: t.primaryInk,
                        lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8)
                    )

                    Text("“\(L.startPreviewVerse(lang))”")
                        .font(.system(size: 13.5))
                        .foregroundStyle(t.secondaryInk)
                        .lineSpacing(3.5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
                .frame(maxWidth: 344)
                .quranEditorialSurface(cornerRadius: 24)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 14)
                .animation(.easeInOut(duration: 0.30), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.25), value: store.appearanceMode)

                Spacer(minLength: 28)

                // Theme Quick Picker + Clean Flat Primary Button + Minimal Copyright
                VStack(spacing: 20) {
                    VStack(spacing: 10) {
                        Text(L.chooseAtmosphere(lang))
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)

                        HStack(spacing: 12) {
                            ForEach(QuranAppTheme.startPageQuickThemes) { option in
                                let selected = store.selectedTheme == option
                                let preview = option.previewTokens(isDark: isDark)
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.viscous) { store.selectedTheme = option }
                                } label: {
                                    VStack(spacing: 5.5) {
                                        ZStack {
                                            Circle()
                                                .fill(preview.canvas)
                                                .frame(width: 38, height: 38)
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
                                                        .frame(width: 8, height: 8)
                                                )

                                            Circle()
                                                .strokeBorder(selected ? t.accent : t.strongHairline, lineWidth: selected ? 2.2 : 0.8)
                                                .frame(width: selected ? 46 : 38, height: selected ? 46 : 38)
                                        }
                                        .frame(width: 48, height: 48)

                                        Text(option.title(for: lang))
                                            .font(.system(size: 10.5, weight: selected ? .semibold : .regular))
                                            .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                            .lineLimit(1)
                                    }
                                    .frame(width: 66)
                                }
                                .quranLiquidPress(intensity: 1.05)
                                .accessibilityLabel(option.title(for: lang))
                            }
                        }
                    }

                    // Clean flat Start Reading button (zero glossy/liquid over-styling)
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
                    .frame(maxWidth: 344)

                    Text(L.copyrightLine)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.66))
                }
                .padding(.bottom, 16)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 16)
            }
            .padding(.horizontal, 22)
        }
        .onAppear {
            withAnimation(.spring(response: 0.62, dampingFraction: 0.80).delay(0.04)) {
                appeared = true
            }
        }
    }
}
