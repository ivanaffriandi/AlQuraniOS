import SwiftUI

// MARK: - Ultra-Clean Minimalist Start Page (Arabic Calligraphy Title, Quiet Translated Bismillah, Neat Layout)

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
            // Serene, soft-focused canvas — always calm and distraction-free across every theme
            QuranLiquidCanvas(readingFocus: true)
                .animation(.easeInOut(duration: 0.38), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.32), value: store.appearanceMode)

            VStack(spacing: 0) {
                // Minimal Top Controls: Appearance Toggle + EN / ID Pill
                HStack(alignment: .center) {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.appearanceMode = isDark ? .light : .dark
                        }
                    } label: {
                        Image(systemName: isDark ? "sun.max" : "moon")
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 38, height: 38)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Appearance")

                    Spacer()

                    QuranSegmentedPillTrack {
                        ForEach(AppLanguage.allCases) { option in
                            let selected = store.language == option
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) { store.language = option }
                            } label: {
                                Text(option.shortLabel)
                                    .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(width: 42, height: 28)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "startLangPill", namespace: langNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(width: 96)
                }
                .padding(.top, 10)
                .opacity(appeared ? 1 : 0)

                Spacer(minLength: 36)

                // Centered Minimalist Arabic Hero (Zero App Logo/Icon, Quiet Translated Bismillah)
                VStack(spacing: 18) {
                    Text(L.startBismillahTranslated(lang))
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(t.secondaryInk.opacity(0.82))
                        .multilineTextAlignment(.center)
                        .lineSpacing(3.2)
                        .frame(maxWidth: 280)

                    Text("القرآن الكريم")
                        .font(ArabicFontChoice.amiriQuran.swiftUIFont(size: 54))
                        .foregroundStyle(t.primaryInk)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 4)
                        .environment(\.layoutDirection, .rightToLeft)

                    // Delicate centered diamond rule
                    HStack(spacing: 10) {
                        Rectangle()
                            .fill(t.strongHairline.opacity(0.75))
                            .frame(width: 24, height: 0.75)
                        Rectangle()
                            .fill(t.softGold.opacity(0.9))
                            .frame(width: 4, height: 4)
                            .rotationEffect(.degrees(45))
                        Rectangle()
                            .fill(t.strongHairline.opacity(0.75))
                            .frame(width: 24, height: 0.75)
                    }

                    Text(L.startSubtitle(lang))
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3.8)
                        .frame(maxWidth: 272)
                }
                .frame(maxWidth: .infinity)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 12)

                Spacer(minLength: 40)

                // Tidy Centered Bottom Controls: Compact Theme Dots + Clean Flat CTA + Credit
                VStack(spacing: 22) {
                    VStack(spacing: 10) {
                        HStack(spacing: 5) {
                            Text(L.chooseAtmosphere(lang))
                                .foregroundStyle(t.secondaryInk.opacity(0.82))
                            Text("·")
                                .foregroundStyle(t.secondaryInk.opacity(0.45))
                            Text(store.selectedTheme.title(for: lang))
                                .fontWeight(.semibold)
                                .foregroundStyle(t.primaryInk)
                        }
                        .font(.system(size: 11.5, weight: .medium))

                        HStack(spacing: 14) {
                            ForEach(QuranAppTheme.startPageQuickThemes) { option in
                                let selected = store.selectedTheme == option
                                let preview = option.previewTokens(isDark: isDark)

                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.viscous) {
                                        store.selectedTheme = option
                                    }
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(preview.canvas)
                                            .frame(width: 26, height: 26)
                                            .overlay {
                                                if let scenic = option.scenicKind,
                                                   let img = QuranScenicBackdropCache.previewThumb(for: scenic, isDark: isDark) {
                                                    Image(uiImage: img)
                                                        .resizable()
                                                        .scaledToFill()
                                                        .frame(width: 26, height: 26)
                                                        .clipShape(Circle())
                                                }
                                            }
                                            .overlay(
                                                Circle()
                                                    .fill(preview.accent)
                                                    .frame(width: 7, height: 7)
                                            )
                                            .overlay(
                                                Circle()
                                                    .strokeBorder(t.strongHairline.opacity(0.65), lineWidth: 0.75)
                                            )

                                        if selected {
                                            Circle()
                                                .strokeBorder(t.accent, lineWidth: 1.8)
                                                .frame(width: 34, height: 34)
                                                .transition(.scale(scale: 0.85).combined(with: .opacity))
                                        }
                                    }
                                    .frame(width: 36, height: 36)
                                    .contentShape(Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(option.title(for: lang))
                            }
                        }
                    }

                    // Clean flat Start Reading button (solid capsule, zero glossy over-styling)
                    Button {
                        QuranHaptics.soft()
                        onContinue()
                    } label: {
                        HStack(spacing: 8) {
                            Text(L.startButton(lang))
                                .font(.system(size: 15.5, weight: .semibold))
                            Image(systemName: "arrow.right")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(t.primaryButtonLabel)
                        .frame(maxWidth: 320)
                        .frame(height: 52)
                        .background(t.primaryButtonFill, in: Capsule(style: .continuous))
                        .contentShape(Capsule(style: .continuous))
                    }
                    .quranLiquidPress(intensity: 0.92)

                    Text(L.copyrightLine)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.62))
                }
                .padding(.bottom, 16)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 14)
            }
            .padding(.horizontal, 26)
        }
        .onAppear {
            withAnimation(.spring(response: 0.56, dampingFraction: 0.82).delay(0.03)) {
                appeared = true
            }
        }
    }
}
