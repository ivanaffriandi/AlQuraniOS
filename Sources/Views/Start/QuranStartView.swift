import SwiftUI

// MARK: - Ultra-Clean Typographic Start Page (No Logo/Icon, Quiet Translated Bismillah, Flat CTA)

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
            // Soft luminous atmosphere (lightweight, calm, zero lag)
            QuranLiquidCanvas(readingFocus: false)
                .animation(.easeInOut(duration: 0.42), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.36), value: store.appearanceMode)

            VStack(alignment: .leading, spacing: 0) {
                // Top Row: Appearance toggle + EN / ID segmented pill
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

                Spacer(minLength: 28)

                // Editorial Typographic Hero (ZERO app logo/icon, quiet small translated Bismillah)
                VStack(alignment: .leading, spacing: 18) {
                    Text(L.startBismillahTranslated(lang))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.92))
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)

                    Rectangle()
                        .fill(t.accent.opacity(0.55))
                        .frame(width: 32, height: 1.5)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Al-Qur'an")
                            .font(.system(size: 46, weight: .semibold))
                            .tracking(-1.4)
                            .foregroundStyle(t.primaryInk)

                        Text(L.startSubtitle(lang))
                            .font(.system(size: 16.5, weight: .regular))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 14)

                Spacer(minLength: 32)

                // Whisper-clean horizontal verse preview ribbon
                VStack(alignment: .leading, spacing: 10) {
                    QuranArabicText(
                        text: "ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ \u{FD3F}٦\u{FD3E}",
                        font: store.arabicFontChoice.swiftUIFont(size: 28),
                        color: t.primaryInk,
                        lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8)
                    )

                    HStack(alignment: .firstTextBaseline) {
                        Text("“\(L.startPreviewVerse(lang))”")
                            .font(.system(size: 13.5, weight: .regular))
                            .foregroundStyle(t.primaryInk.opacity(0.76))
                        Spacer(minLength: 8)
                        Text("1:6")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
                .background {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(t.elevatedSurface.opacity(theme.scenicKind != nil ? (isDark ? 0.72 : 0.80) : 0.94))
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(t.strongHairline.opacity(0.75), lineWidth: 0.8)
                )
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 16)
                .animation(.easeInOut(duration: 0.28), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.24), value: store.appearanceMode)

                Spacer(minLength: 28)

                // Bottom Action Area: Tactile Theme Swatches + Clean Flat Start Button + Credit
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(L.chooseAtmosphere(lang))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                            Spacer()
                            Text(store.selectedTheme.title(for: lang))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                        }
                        .padding(.horizontal, 2)

                        HStack(spacing: 10) {
                            ForEach(QuranAppTheme.startPageQuickThemes) { option in
                                let selected = store.selectedTheme == option
                                let preview = option.previewTokens(isDark: isDark)
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.viscous) { store.selectedTheme = option }
                                } label: {
                                    VStack(spacing: 6) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(preview.canvas)
                                                .frame(height: 44)
                                                .overlay {
                                                    if let scenic = option.scenicKind,
                                                       let img = QuranScenicBackdropCache.previewThumb(for: scenic, isDark: isDark) {
                                                        Image(uiImage: img)
                                                            .resizable()
                                                            .scaledToFill()
                                                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                                    }
                                                }
                                                .overlay(
                                                    Circle()
                                                        .fill(preview.accent)
                                                        .frame(width: 9, height: 9)
                                                )

                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .strokeBorder(selected ? t.accent : t.strongHairline.opacity(0.65), lineWidth: selected ? 2.0 : 0.75)
                                                .frame(height: 44)
                                        }

                                        Text(option.title(for: lang))
                                            .font(.system(size: 11, weight: selected ? .semibold : .regular))
                                            .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(option.title(for: lang))
                            }
                        }
                    }

                    // Clean flat Start Reading button (no over-liquid / glossy glow)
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

                    Text(L.copyrightLine)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.70))
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .padding(.bottom, 16)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 18)
            }
            .padding(.horizontal, 24)
        }
        .onAppear {
            withAnimation(.spring(response: 0.60, dampingFraction: 0.80).delay(0.04)) {
                appeared = true
            }
        }
    }
}
