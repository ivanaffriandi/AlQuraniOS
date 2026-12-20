import SwiftUI
import UIKit

// MARK: - 1A. Native iOS 26 / 27 Tab Bar Bottom Accessory Audio Pillbar (Side-by-Side When Minimized)

#if compiler(>=6.2)
@available(iOS 26.1, *)
struct AdaptiveTabAudioAccessory: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        let t = theme.tokens
        if let sNum = audio.currentSurahNumber, let aNum = audio.currentAyahNumber {
            let surahName = repository.surah(sNum)?.name ?? "Surah \(sNum)"

            if placement == .inline {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.selection()
                        store.showAudioPlayerSheet = true
                    } label: {
                        HStack(spacing: 7) {
                            if audio.isBuffering {
                                ProgressView()
                                    .controlSize(.mini)
                                    .tint(t.accent)
                                    .frame(width: 14, height: 14)
                            } else {
                                AnimatedRecitationEqualizer(isPlaying: audio.isPlaying, tint: t.accent)
                                    .scaleEffect(0.82)
                            }

                            Text("\(surahName) · \(aNum)")
                                .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 2)

                    Button {
                        QuranHaptics.light()
                        audio.togglePlayPause()
                    } label: {
                        QuranRoundedIcon(glyph: audio.isPlaying ? .pauseBars : .playTriangle, size: 13.5)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 28, height: 28)
                            .background(t.subtleFill, in: Circle())
                    }
                    .quranLiquidPress(intensity: 1.05)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            } else {
                expandedAccessoryContent(surahName: surahName, ayahNumber: aNum, tokens: t)
            }
        }
    }

    private func expandedAccessoryContent(surahName: String, ayahNumber: Int, tokens t: QuranThemeTokens) -> some View {
        HStack(spacing: 11) {
            Button {
                QuranHaptics.selection()
                store.showAudioPlayerSheet = true
            } label: {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(t.accent.opacity(0.15))
                            .frame(width: 34, height: 34)
                        if audio.isBuffering {
                            ProgressView()
                                .controlSize(.mini)
                                .tint(t.accent)
                        } else {
                            AnimatedRecitationEqualizer(isPlaying: audio.isPlaying, tint: t.accent)
                        }
                    }

                    VStack(alignment: .leading, spacing: 1.5) {
                        Text("\(surahName) · \(L.verse(store.language)) \(ayahNumber)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                        Text(audio.reciter.shortName)
                            .font(.system(size: 11))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 3) {
                Button {
                    QuranHaptics.light()
                    audio.togglePlayPause()
                } label: {
                    QuranRoundedIcon(glyph: audio.isPlaying ? .pauseBars : .playTriangle, size: 14.5)
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 32, height: 32)
                        .background(t.subtleFill, in: Circle())
                }
                .quranLiquidPress(intensity: 1.05)

                Button {
                    QuranHaptics.light()
                    audio.nextAyah()
                } label: {
                    QuranRoundedIcon(glyph: .skipNext, size: 13.5, weight: .medium)
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 30, height: 30)
                }
                .quranLiquidPress(intensity: 1.05)

                Button {
                    QuranHaptics.light()
                    audio.stop()
                } label: {
                    QuranRoundedIcon(glyph: .closeCross, size: 11.5, weight: .semibold)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 28, height: 28)
                }
                .quranLiquidPress(intensity: 1.05)
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 8)
        .padding(.vertical, 6)
    }
}
#endif

// MARK: - 1B. Standalone Floating Liquid Glass Mini-Player (Inside Reader & Legacy OS)

struct MiniAudioPlayerBar: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme

    var body: some View {
        let t = theme.tokens
        if let sNum = audio.currentSurahNumber, let aNum = audio.currentAyahNumber {
            let surahName = repository.surah(sNum)?.name ?? "Surah \(sNum)"

            HStack(spacing: 12) {
                Button {
                    QuranHaptics.selection()
                    store.showAudioPlayerSheet = true
                } label: {
                    HStack(spacing: 11) {
                        ZStack {
                            Circle()
                                .fill(t.accent.opacity(0.15))
                                .frame(width: 36, height: 36)
                            if audio.isBuffering {
                                ProgressView()
                                    .controlSize(.mini)
                                    .tint(t.accent)
                            } else {
                                AnimatedRecitationEqualizer(isPlaying: audio.isPlaying, tint: t.accent)
                            }
                        }

                        VStack(alignment: .leading, spacing: 1.5) {
                            Text("\(surahName) · \(L.verse(store.language)) \(aNum)")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                            Text(audio.reciter.shortName)
                                .font(.system(size: 11))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 4)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                HStack(spacing: 4) {
                    Button {
                        QuranHaptics.light()
                        audio.togglePlayPause()
                    } label: {
                        QuranRoundedIcon(glyph: audio.isPlaying ? .pauseBars : .playTriangle, size: 15)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 34, height: 34)
                            .background(t.subtleFill, in: Circle())
                    }
                    .quranLiquidPress(intensity: 1.05)

                    Button {
                        QuranHaptics.light()
                        audio.nextAyah()
                    } label: {
                        QuranRoundedIcon(glyph: .skipNext, size: 14, weight: .medium)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 32, height: 32)
                    }
                    .quranLiquidPress(intensity: 1.05)

                    Button {
                        QuranHaptics.light()
                        audio.stop()
                    } label: {
                        QuranRoundedIcon(glyph: .closeCross, size: 12, weight: .semibold)
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 30, height: 30)
                    }
                    .quranLiquidPress(intensity: 1.05)
                }
            }
            .padding(.leading, 10)
            .padding(.trailing, 8)
            .padding(.vertical, 8)
            .quranGlassCapsule()
            .shadow(color: Color.black.opacity(0.11), radius: 16, x: 0, y: 6)
        }
    }
}

// MARK: - 2. Theme Atelier Drawer (8 Distinct Themes × Light & Dark Modes!)

struct ThemeAtelierSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var modeNamespace

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.sheetThemes(lang),
                subtitle: L.sheetEditions(lang, QuranAppTheme.allCases.count),
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 18) {
                liveArabicPreviewCard

                // Universal Auto / Light / Dark Mode Switcher (Applies to ALL 8 themes!)
                VStack(alignment: .leading, spacing: 8) {
                    Text(L.appearanceModeLabel(lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 2)

                    QuranSegmentedPillTrack {
                        ForEach(AppearanceMode.allCases) { mode in
                            let selected = store.appearanceMode == mode
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.appearanceMode = mode
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: mode == .light ? "sun.max" : (mode == .dark ? "moon" : "circle.lefthalf.filled"))
                                        .font(.system(size: 12, weight: .medium))
                                    Text(mode.title(for: lang))
                                        .font(.system(size: 13, weight: selected ? .semibold : .medium))
                                }
                                .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .modifier(ActiveGlassPillModifier(isActive: selected, id: "themeModeSeg", namespace: modeNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                themeSection(L.secEssential(lang), themes: QuranAppTheme.essentialThemes, isDark: isDark)
                themeSection(L.secAtmospheric(lang), themes: QuranAppTheme.atmosphericThemes, isDark: isDark)
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 16)
        }
    }

    private var liveArabicPreviewCard: some View {
        let t = theme.tokens
        let lang = store.language
        return VStack(spacing: 8) {
            Text(QuranRepository.bismillahArabic)
                .font(store.arabicFontChoice.swiftUIFont(size: 28))
                .foregroundStyle(t.primaryInk)
                .multilineTextAlignment(.center)
                .environment(\.layoutDirection, .rightToLeft)
            Text(lang == .english
                 ? "In the name of Allah, the Entirely Merciful, the Especially Merciful."
                 : "Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.")
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 18)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func themeSection(_ heading: String, themes: [QuranAppTheme], isDark: Bool) -> some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 9) {
            Text(heading)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

            QuranUniformGrid(items: themes, columns: 2, columnSpacing: 10, rowSpacing: 10) { edition in
                ThemeSwatchCard(
                    edition: edition,
                    language: store.language,
                    isDark: isDark,
                    isSelected: store.selectedTheme == edition
                ) {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.selectedTheme = edition
                    }
                }
            }
        }
    }
}

private struct ThemeSwatchCard: View {
    @Environment(\.quranTheme) private var activeTheme
    let edition: QuranAppTheme
    let language: AppLanguage
    let isDark: Bool
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let et = edition.previewTokens(isDark: isDark)
        let at = activeTheme.tokens

        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                ZStack {
                    et.canvas

                    // Mini paper card preview inside swatch
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(et.accent)
                            .frame(width: 2.5, height: 24)
                        Spacer()
                        Text("اقرأ")
                            .font(.custom("AmiriQuran-Regular", size: 20))
                            .foregroundStyle(et.primaryInk)
                        Circle()
                            .fill(et.softGold)
                            .frame(width: 5, height: 5)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 36)
                    .background(et.elevatedSurface, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(et.hairline, lineWidth: 0.65)
                    )
                    .padding(.horizontal, 10)
                }
                .frame(height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(et.hairline, lineWidth: 0.7)
                )

                HStack(spacing: 4) {
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(edition.title(for: language))
                            .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(at.primaryInk)
                            .lineLimit(1)
                        Text(edition.subtitle(for: language, isDark: isDark))
                            .font(.system(size: 10.5))
                            .foregroundStyle(at.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer()
                    if isSelected {
                        QuranRoundedIcon(glyph: .checkMark, size: 12.5, weight: .bold)
                            .foregroundStyle(at.accent)
                    }
                }
            }
            .padding(9)
            .background(at.elevatedSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? at.accent : at.hairline, lineWidth: isSelected ? 1.6 : 0.8)
            )
        }
        .quranElasticCardPress()
    }
}

// MARK: - 3. Reading Display & Typography Drawer ("AA")

struct ReadingSettingsSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var modeNamespace

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.sheetDisplay(lang),
                subtitle: "AA",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                previewCard

                VStack(alignment: .leading, spacing: 8) {
                    sectionLabel(L.readingMode(lang))
                    QuranSegmentedPillTrack {
                        ForEach(ReaderDisplayMode.allCases) { mode in
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) { store.readerDisplayMode = mode }
                            } label: {
                                HStack(spacing: 6) {
                                    QuranRoundedIcon(glyph: mode == .ayahList ? .listMode : .pagesMode, size: 12.5, weight: .medium)
                                    Text(mode.title(for: lang))
                                        .font(.system(size: 13, weight: store.readerDisplayMode == mode ? .semibold : .medium))
                                }
                                .foregroundStyle(store.readerDisplayMode == mode ? t.primaryInk : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .modifier(ActiveGlassPillModifier(isActive: store.readerDisplayMode == mode, id: "readerModePill", namespace: modeNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    sliderRow(title: L.arabicSize(lang), valueText: "\(Int(store.arabicFontSize))", value: $store.arabicFontSize, range: 22...46, step: 1)
                    Divider().overlay(t.hairline)
                    sliderRow(title: L.arabicSpacing(lang), valueText: "\(Int(store.arabicLineSpacing))", value: $store.arabicLineSpacing, range: 4...22, step: 1)
                    Divider().overlay(t.hairline)
                    sliderRow(title: L.translationSize(lang), valueText: String(format: "%.1f", store.translationFontSize), value: $store.translationFontSize, range: 12...20, step: 0.5)
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 18)

                VStack(alignment: .leading, spacing: 8) {
                    sectionLabel(L.arabicFont(lang))
                    VStack(spacing: 0) {
                        ForEach(Array(ArabicFontChoice.allCases.enumerated()), id: \.element.id) { idx, choice in
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.viscous) { store.arabicFontChoice = choice }
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(choice.title(for: lang))
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(t.primaryInk)
                                        Text(choice.subtitle(for: lang))
                                            .font(.system(size: 12))
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                    Spacer()
                                    Text("الله")
                                        .font(choice.swiftUIFont(size: 21))
                                        .foregroundStyle(t.primaryInk)
                                    if store.arabicFontChoice == choice {
                                        QuranRoundedIcon(glyph: .checkMark, size: 13, weight: .bold)
                                            .foregroundStyle(t.accent)
                                    }
                                }
                                .padding(.horizontal, 15)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if idx < ArabicFontChoice.allCases.count - 1 {
                                Divider().overlay(t.hairline).padding(.leading, 15)
                            }
                        }
                    }
                    .quranEditorialSurface(cornerRadius: 18)
                }

                VStack(spacing: 12) {
                    QuranToggleRow(
                        title: L.showTajwid(lang),
                        subtitle: L.showTajwidSub(lang),
                        isOn: $store.showTajwid
                    )
                    Divider().overlay(t.hairline)
                    QuranToggleRow(
                        title: L.showTranslation(lang),
                        subtitle: L.showTranslationSub(lang),
                        isOn: $store.showTranslation
                    )
                    Divider().overlay(t.hairline)
                    QuranToggleRow(
                        title: L.showTranslit(lang),
                        subtitle: L.showTranslitSub(lang),
                        isOn: $store.showTransliteration
                    )
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 18)

                Button {
                    QuranHaptics.selection()
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                        store.showTajwidGuideSheet = true
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "paintpalette")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.accent)
                            .frame(width: 28, height: 28)
                            .background(t.accent.opacity(0.13), in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L.tajwidGuideTitle(lang))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(L.tajwidGuideSub(lang))
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 13)
                            .foregroundStyle(t.secondaryInk)
                    }
                    .padding(15)
                    .quranEditorialSurface(cornerRadius: 18)
                }
                .quranElasticCardPress()

                Button {
                    QuranHaptics.selection()
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                        store.showThemeSheet = true
                    }
                } label: {
                    HStack(spacing: 12) {
                        Circle().fill(t.accent).frame(width: 24, height: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.selectedTheme.title(for: lang))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(L.themeRowSub(lang, QuranAppTheme.allCases.count))
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 13)
                            .foregroundStyle(t.secondaryInk)
                    }
                    .padding(15)
                    .quranEditorialSurface(cornerRadius: 18)
                }
                .quranElasticCardPress()
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 14)
        }
    }

    private var previewCard: some View {
        let t = theme.tokens
        let lang = store.language
        return VStack(alignment: .leading, spacing: 10) {
            QuranArabicText(
                text: "ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ \u{FD3F}٢\u{FD3E}",
                font: store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize),
                color: t.primaryInk,
                lineSpacing: store.arabicLineSpacing
            )

            if store.showTransliteration {
                Text("Al-hamdu lillaahi rabbil 'aalamiin")
                    .font(.system(size: max(12, store.translationFontSize - 1)))
                    .italic()
                    .foregroundStyle(t.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if store.showTranslation {
                Text(lang == .english
                     ? "[All] praise is [due] to Allah, Lord of the worlds."
                     : "Segala puji bagi Allah, Tuhan seluruh alam.")
                    .font(.system(size: store.translationFontSize))
                    .foregroundStyle(t.secondaryInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(theme.tokens.secondaryInk)
            .padding(.leading, 2)
    }

    private func sliderRow(title: String, valueText: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double) -> some View {
        let t = theme.tokens
        return VStack(spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                Spacer()
                Text(valueText)
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.accent)
                    .quranNumericRoll()
            }
            Slider(value: value, in: range, step: step).tint(t.accent)
        }
    }
}

// MARK: - 4. Ayah Drawer (2 Tabs: Actions · Note Studio)

struct AyahActionSheet: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var sheetTabNamespace

    let target: AyahActionTarget
    var onOpenFullTafsir: (() -> Void)? = nil

    @State private var activeTab: AyahActionTarget.InitialTab = .actions
    @State private var activeEdition: TafsirEdition = .ibnKathir
    @State private var loadedTafsir: TafsirPayload? = nil
    @State private var noteDraft: String = ""
    @State private var selectedHighlight: VerseHighlightColor = .none
    @State private var storyImage: UIImage? = nil
    @State private var didSeedState: Bool = false
    @FocusState private var isNoteFocused: Bool

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var isBookmarked: Bool {
        store.isBookmarked(surah: target.surah.number, ayah: target.ayah.number)
    }

    private var isPlayingThisVerse: Bool {
        audio.isPlaying && audio.currentSurahNumber == target.surah.number && audio.currentAyahNumber == target.ayah.number
    }

    private var shareText: String {
        "\(target.ayah.arabic)\n\n“\(target.ayah.translation(for: store.language))”\n— QS. \(target.surah.name) : \(target.ayah.number)"
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        QuranAutosizingSheet(prefersFullWhenRich: activeTab == .tafsir) {
            QuranSheetHeader(
                title: target.surah.name,
                subtitle: "\(L.verse(lang)) \(target.ayah.number) · Juz \(target.ayah.juz)",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                // Clean Native 3-Tab Switcher
                QuranSegmentedPillTrack {
                    sheetTabButton(.actions, title: L.tabActions(lang), icon: "circle.grid.2x2")
                    sheetTabButton(.tafsir, title: L.tabTafsir(lang), icon: "book.pages")
                    sheetTabButton(.note, title: L.tabNote(lang), icon: "pencil.line")
                }

                // Compact Verse Reference Preview
                versePreviewCard(tokens: t, lang: lang)

                // Synchronized Tab Body
                Group {
                    switch activeTab {
                    case .actions:
                        actionsTabContent(tokens: t, lang: lang)
                    case .tafsir:
                        tafsirTabContent(tokens: t, lang: lang)
                    case .note:
                        noteStudioTabContent(tokens: t, lang: lang)
                    }
                }
                .transition(.opacity)
            }
            .padding(.horizontal, 20)
            .padding(.top, 2)
            .padding(.bottom, 14)
        }
        .onAppear {
            guard !didSeedState else { return }
            didSeedState = true
            activeTab = target.initialTab
            activeEdition = store.selectedTafsirEdition.resolved(for: store.language)
            loadedTafsir = tafsir.cached(
                edition: activeEdition,
                language: store.language,
                surah: target.surah.number,
                ayah: target.ayah.number
            )
            if let existing = store.entry(surah: target.surah.number, ayah: target.ayah.number) {
                noteDraft = existing.note
                selectedHighlight = existing.highlight
            }
            storyImage = QuranShareCardRenderer.renderStoryImage(
                surah: target.surah,
                ayah: target.ayah,
                theme: store.selectedTheme,
                isDark: isDarkResolved,
                fontChoice: store.arabicFontChoice,
                language: store.language
            )
            if target.initialTab == .tafsir {
                requestTafsirLoad()
            }
        }
        .onChange(of: activeTab) { _, nextTab in
            if nextTab == .tafsir && loadedTafsir == nil {
                requestTafsirLoad()
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(L.doneLabel(lang)) {
                    isNoteFocused = false
                    quranDismissKeyboard()
                }
                .fontWeight(.semibold)
            }
        }
    }

    private func sheetTabButton(_ tab: AyahActionTarget.InitialTab, title: String, icon: String) -> some View {
        let t = theme.tokens
        let selected = activeTab == tab
        return Button {
            QuranHaptics.selection()
            isNoteFocused = false
            quranDismissKeyboard()
            withAnimation(QuranLiquidSpring.sheetMorph) {
                activeTab = tab
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11.5, weight: .medium))
                Text(title)
                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
            }
            .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .modifier(ActiveGlassPillModifier(isActive: selected, id: "ayahDrawerTab", namespace: sheetTabNamespace))
        }
        .buttonStyle(.plain)
    }

    private func versePreviewCard(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let wash: Color = selectedHighlight == .none
            ? Color.clear
            : selectedHighlight.washColor(isDark: isDarkResolved)

        return VStack(alignment: .leading, spacing: 6) {
            QuranArabicText(
                text: target.ayah.arabic + " " + target.ayah.ornateMarker,
                font: store.arabicFontChoice.swiftUIFont(size: 21),
                color: t.primaryInk,
                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 6),
                lineLimit: activeTab == .tafsir ? nil : 2
            )

            Text(target.ayah.translation(for: lang))
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(activeTab == .tafsir ? 4 : 2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(wash)
        .quranEditorialSurface(cornerRadius: 15)
        .overlay(alignment: .leading) {
            if selectedHighlight != .none {
                RoundedRectangle(cornerRadius: 2)
                    .fill(selectedHighlight.swatchColor)
                    .frame(width: 3)
                    .padding(.vertical, 10)
                    .padding(.leading, 1)
            }
        }
        .animation(QuranLiquidSpring.morph, value: selectedHighlight)
    }

    // MARK: Compact Native Actions Tab

    private func actionsTabContent(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // 1. Compact 4-Tile Native Quick Action Grid
            HStack(spacing: 8) {
                compactActionTile(
                    icon: isPlayingThisVerse ? "pause.fill" : "play.fill",
                    title: isPlayingThisVerse ? (lang == .english ? "Pause" : "Jeda") : (lang == .english ? "Play" : "Putar"),
                    isActive: isPlayingThisVerse,
                    tokens: t
                ) {
                    QuranHaptics.light()
                    if isPlayingThisVerse {
                        audio.pause()
                    } else {
                        audio.play(surah: target.surah.number, ayah: target.ayah.number)
                        dismiss()
                    }
                }

                compactActionTile(
                    icon: isBookmarked ? "bookmark.fill" : "bookmark",
                    title: isBookmarked ? L.bookmarked(lang) : L.bookmark(lang),
                    isActive: isBookmarked,
                    tokens: t
                ) {
                    store.toggleBookmark(surah: target.surah.number, ayah: target.ayah.number)
                }

                compactActionTile(
                    icon: "book.pages",
                    title: L.tafsirTitle(lang),
                    isActive: false,
                    tokens: t
                ) {
                    QuranHaptics.selection()
                    if let onOpenFullTafsir {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                            onOpenFullTafsir()
                        }
                    } else {
                        withAnimation(QuranLiquidSpring.sheetMorph) { activeTab = .tafsir }
                    }
                }

                compactActionTile(
                    icon: "quote.opening",
                    title: L.quoteVerseLabel(lang),
                    isActive: false,
                    tokens: t
                ) {
                    let s = target.surah
                    let a = target.ayah
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                        store.startNoteWithQuote(surah: s, ayah: a)
                    }
                }
            }

            // 2. Single-Row Compact Highlight Swatch Bar
            compactHighlightBar(applyImmediately: true, tokens: t, lang: lang)

            // 3. Compact Single-Line Secondary List (44pt rows, crisp native icons)
            VStack(spacing: 0) {
                compactListRow(
                    systemIcon: "bookmark.square",
                    title: L.markLastRead(lang),
                    trailingBadge: "\(L.pageShort(lang)) \(target.ayah.page) · Juz \(target.ayah.juz)",
                    tokens: t
                ) {
                    store.markRead(
                        surahNumber: target.surah.number,
                        ayahNumber: target.ayah.number,
                        page: target.ayah.page,
                        juz: target.ayah.juz,
                        silent: false
                    )
                    dismiss()
                }

                Divider().overlay(t.hairline).padding(.leading, 42)

                compactListRow(
                    systemIcon: "doc.on.doc",
                    title: L.copyBoth(lang),
                    trailingBadge: nil,
                    tokens: t
                ) {
                    UIPasteboard.general.string = shareText
                    QuranHaptics.success()
                    store.showToast(L.toastCopied(lang))
                    dismiss()
                }

                Divider().overlay(t.hairline).padding(.leading, 42)

                compactListRow(
                    systemIcon: "character.textbox",
                    title: L.copyArabic(lang),
                    trailingBadge: nil,
                    tokens: t
                ) {
                    UIPasteboard.general.string = target.ayah.arabic
                    QuranHaptics.light()
                    store.showToast(L.toastArabicCopied(lang))
                    dismiss()
                }

                Divider().overlay(t.hairline).padding(.leading, 42)

                compactListRow(
                    systemIcon: "arrow.up.forward.app",
                    title: L.shareStoryIG(lang),
                    trailingBadge: "9:16",
                    tokens: t
                ) {
                    let img = storyImage ?? QuranShareCardRenderer.renderStoryImage(
                        surah: target.surah,
                        ayah: target.ayah,
                        theme: store.selectedTheme,
                        isDark: isDarkResolved,
                        fontChoice: store.arabicFontChoice,
                        language: lang
                    )
                    guard let img else { return }
                    let openedDirect = QuranShareCardRenderer.openInstagramStory(image: img)
                    if openedDirect {
                        QuranHaptics.success()
                        dismiss()
                    } else {
                        UIPasteboard.general.image = img
                        store.showToast(L.storyReadyToast(lang))
                        QuranShareCardRenderer.presentSystemShare(items: [img])
                    }
                }
            }
            .quranEditorialSurface(cornerRadius: 16)
        }
    }

    private func compactActionTile(
        icon: String,
        title: String,
        isActive: Bool,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(isActive ? t.primaryButtonLabel : t.accent)
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isActive ? t.primaryButtonLabel : t.primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                isActive ? t.accent : t.elevatedSurface,
                in: RoundedRectangle(cornerRadius: 15, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(isActive ? Color.clear : t.hairline, lineWidth: 0.75)
            )
            .contentShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .quranLiquidPress(intensity: 0.95)
    }

    private func compactListRow(
        systemIcon: String,
        title: String,
        trailingBadge: String?,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 11) {
                Image(systemName: systemIcon)
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(t.accent)
                    .frame(width: 22)

                Text(title)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let trailingBadge {
                    Text(trailingBadge)
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(t.secondaryInk.opacity(0.55))
            }
            .padding(.horizontal, 13)
            .frame(height: 43)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func requestTafsirLoad(force: Bool = false) {
        let ed = activeEdition
        let lang = store.language
        let s = target.surah.number
        let a = target.ayah.number
        if !force, let hit = tafsir.cached(edition: ed, language: lang, surah: s, ayah: a) {
            loadedTafsir = hit
            return
        }
        Task {
            if let fetched = await tafsir.load(edition: ed, language: lang, surah: s, ayah: a, forceRefresh: force) {
                loadedTafsir = fetched
            }
        }
    }

    private func tafsirTabContent(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let loading = tafsir.isLoading(edition: activeEdition, surah: target.surah.number, ayah: target.ayah.number)

        return VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(TafsirEdition.selectableEditions) { ed in
                            let selected = (activeEdition == ed)
                            Button {
                                QuranHaptics.selection()
                                activeEdition = ed
                                loadedTafsir = tafsir.cached(edition: ed, language: lang, surah: target.surah.number, ayah: target.ayah.number)
                                if loadedTafsir == nil { requestTafsirLoad() }
                            } label: {
                                Text(ed.shortTitle(for: lang))
                                    .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? t.primaryButtonLabel : t.secondaryInk)
                                    .padding(.horizontal, 11)
                                    .frame(height: 29)
                                    .background(selected ? t.accent : t.insetSurface, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if let onOpenFullTafsir {
                    Button {
                        QuranHaptics.selection()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                            onOpenFullTafsir()
                        }
                    } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(t.accent)
                            .frame(width: 29, height: 29)
                            .background(t.accent.opacity(0.12), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.openFullTafsir(lang))
                }
            }

            if let payload = loadedTafsir, payload.edition == activeEdition {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(payload.paragraphs.enumerated()), id: \.offset) { _, para in
                        Text(para)
                            .font(.system(size: store.tafsirFontSize))
                            .foregroundStyle(t.primaryInk.opacity(0.92))
                            .lineSpacing(5.8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Divider().overlay(t.hairline)

                    Text(L.tafsirSourceNote(lang, activeEdition.fullTitle(for: lang)))
                        .font(.system(size: 11))
                        .foregroundStyle(t.secondaryInk.opacity(0.82))
                        .lineSpacing(2.5)
                }
                .padding(15)
                .quranEditorialSurface(cornerRadius: 16)

                HStack(spacing: 10) {
                    QuranPrimaryPill(title: L.tafsirQuoteToJournal(lang), glyph: .notePen) {
                        let s = target.surah
                        let a = target.ayah
                        let excerpt = String(payload.paragraphs.first?.prefix(280) ?? "")
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                            store.startNoteWithQuote(
                                surah: s,
                                ayah: a,
                                tafsirExcerpt: excerpt.isEmpty ? nil : "[\(activeEdition.shortTitle(for: lang))] \(excerpt)"
                            )
                        }
                    }

                    QuranSecondaryPill(title: L.tafsirCopy(lang), glyph: .copyStack) {
                        UIPasteboard.general.string = "\(target.surah.name) \(target.surah.number):\(target.ayah.number) — \(activeEdition.fullTitle(for: lang))\n\n\(payload.rawText)"
                        QuranHaptics.success()
                        store.showToast(L.tafsirCopiedToast(lang))
                    }
                }
            } else if loading {
                HStack(spacing: 10) {
                    ProgressView().tint(t.accent)
                    Text(L.tafsirLoading(lang))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .quranEditorialSurface(cornerRadius: 16)
            } else {
                VStack(spacing: 9) {
                    Image(systemName: "icloud.and.arrow.down")
                        .font(.system(size: 21))
                        .foregroundStyle(t.secondaryInk.opacity(0.65))
                    Text(L.tafsirOfflineTitle(lang))
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                    Text(L.tafsirOfflineHint(lang))
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                    QuranMicroPill(title: L.tafsirRetry(lang), isProminent: true) {
                        QuranHaptics.light()
                        requestTafsirLoad(force: true)
                    }
                    .padding(.top, 2)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .quranEditorialSurface(cornerRadius: 16)
            }
        }
    }

    // MARK: Note-Taking Studio Tab (Clean & Tag-Free!)

    private func noteStudioTabContent(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            compactHighlightBar(applyImmediately: false, tokens: t, lang: lang)

            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topLeading) {
                    if noteDraft.isEmpty {
                        Text(L.notePlaceholder(lang))
                            .font(.system(size: 14))
                            .foregroundStyle(t.secondaryInk.opacity(0.62))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .allowsHitTesting(false)
                    }

                    TextEditor(text: $noteDraft)
                        .font(.system(size: 14))
                        .foregroundStyle(t.primaryInk)
                        .scrollContentBackground(.hidden)
                        .focused($isNoteFocused)
                        .frame(minHeight: 116, maxHeight: 190)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                }
                .background(t.elevatedSurface, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(selectedHighlight != .none ? selectedHighlight.swatchColor.opacity(0.55) : t.hairline, lineWidth: 0.9)
                )

                HStack {
                    Text("\(noteDraft.count)")
                        .font(.system(size: 11).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.75))
                    Spacer()
                    QuranPrimaryPill(title: L.saveNote(lang), glyph: .checkMark) {
                        isNoteFocused = false
                        quranDismissKeyboard()
                        store.saveBookmarkNote(
                            surah: target.surah.number,
                            ayah: target.ayah.number,
                            note: noteDraft,
                            highlight: selectedHighlight
                        )
                        dismiss()
                    }
                }
            }
        }
    }

    private func compactHighlightBar(applyImmediately: Bool, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "highlighter")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(t.secondaryInk)
            Text(L.highlightLabel(lang))
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)

            Spacer(minLength: 4)

            HStack(spacing: 8) {
                ForEach(VerseHighlightColor.allCases) { color in
                    let isSelected = selectedHighlight == color
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.dropletPop) {
                            selectedHighlight = color
                        }
                        if applyImmediately {
                            store.setHighlight(surah: target.surah.number, ayah: target.ayah.number, color: color)
                        }
                    } label: {
                        ZStack {
                            if color == .none {
                                Circle()
                                    .fill(t.insetSurface)
                                    .frame(width: 22, height: 22)
                                    .overlay(
                                        Image(systemName: "nosign")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(t.secondaryInk)
                                    )
                            } else {
                                Circle()
                                    .fill(color.swatchColor)
                                    .frame(width: 22, height: 22)
                                    .overlay {
                                        if isSelected {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 9.5, weight: .bold))
                                                .foregroundStyle(.white)
                                        }
                                    }
                            }

                            if isSelected {
                                Circle()
                                    .strokeBorder(color == .none ? t.accent : color.swatchColor, lineWidth: 1.7)
                                    .frame(width: 28, height: 28)
                            }
                        }
                        .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(color.title(for: lang))
                }
            }
        }
        .padding(.horizontal, 13)
        .frame(height: 44)
        .quranEditorialSurface(cornerRadius: 15)
    }
}

// MARK: - 5. Quick Jump Drawer (Fast Search + Interactive Surah / Juz Grid / Page Slider)

struct QuickJumpSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var jumpNamespace

    @State private var mode: BrowseMode = .surah
    @State private var query: String = ""
    @State private var selectedSurah: Int = 1
    @State private var selectedAyah: Int = 1
    @State private var selectedJuz: Int = 1
    @State private var selectedPage: Int = 1
    @FocusState private var isQueryFocused: Bool

    private var currentSurahObj: Surah? { repository.surah(selectedSurah) }

    private var parsedRef: (surah: Surah, ayah: Int)? {
        let cleaned = query.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: ":")
            .replacingOccurrences(of: ".", with: ":")
        let parts = cleaned.split(separator: ":")
        guard parts.count == 2,
              let sNum = Int(parts[0]),
              let aNum = Int(parts[1]),
              let s = repository.surah(sNum),
              aNum >= 1, aNum <= s.ayahCount else { return nil }
        return (s, aNum)
    }

    private var filteredSurahs: [Surah] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return repository.surahs }
        return repository.surahs.filter {
            String($0.number) == q
                || $0.name.lowercased().contains(q)
                || $0.meaningEN.lowercased().contains(q)
                || $0.meaningID.lowercased().contains(q)
                || $0.arabicName.contains(q)
        }
    }

    private var ayahPresetOptions: [Int] {
        let maxA = max(1, currentSurahObj?.ayahCount ?? 1)
        if maxA <= 1 { return [1] }
        let raw = [1, max(1, maxA / 4), max(1, maxA / 2), max(1, (maxA * 3) / 4), maxA]
        var seen = Set<Int>()
        return raw.filter { seen.insert($0).inserted }.sorted()
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(title: L.sheetJump(lang), onClose: { dismiss() })
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                // Direct search / reference bar (e.g., "2:255" or "Kahf" or "36")
                HStack(spacing: 8) {
                    QuranRoundedIcon(glyph: .searchLens, size: 14, strokeWidth: 1.8)
                        .foregroundStyle(isQueryFocused ? t.accent : t.secondaryInk)

                    TextField(L.quickJumpHint(lang), text: $query)
                        .font(.system(size: 14))
                        .foregroundStyle(t.primaryInk)
                        .focused($isQueryFocused)
                        .submitLabel(.go)
                        .onSubmit {
                            if let ref = parsedRef {
                                jumpTo(surah: ref.surah.number, ayah: ref.ayah)
                            }
                        }

                    if !query.isEmpty {
                        Button {
                            QuranHaptics.light()
                            query = ""
                        } label: {
                            QuranRoundedIcon(glyph: .closeCross, size: 10.5, strokeWidth: 2.0)
                                .foregroundStyle(t.secondaryInk)
                                .frame(width: 24, height: 24)
                                .background(t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 13)
                .frame(height: 40)
                .quranEditorialSurface(cornerRadius: 999)

                // Instant 1-tap jump banner when user types "2:255"
                if let ref = parsedRef {
                    Button {
                        QuranHaptics.success()
                        jumpTo(surah: ref.surah.number, ayah: ref.ayah)
                    } label: {
                        HStack(spacing: 10) {
                            QuranRubElHizbBadge(number: ref.surah.number, size: 32, highlighted: true)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(ref.surah.name) · \(ref.surah.number):\(ref.ayah)")
                                    .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.primaryInk)
                                Text(L.openNow(lang))
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(t.accent)
                            }
                            Spacer()
                            QuranRoundedIcon(glyph: .chevronRight, size: 12.5, strokeWidth: 2.0)
                                .foregroundStyle(t.accent)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(t.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(t.accent.opacity(0.32), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                    .transition(QuranTransition.glassExpandTop)
                }

                QuranSegmentedPillTrack {
                    ForEach(BrowseMode.allCases) { item in
                        Button {
                            QuranHaptics.selection()
                            isQueryFocused = false
                            withAnimation(QuranLiquidSpring.morph) { mode = item }
                        } label: {
                            Text(item.title(for: lang))
                                .font(.system(size: 13, weight: mode == item ? .semibold : .medium))
                                .foregroundStyle(mode == item ? t.primaryInk : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 32)
                                .modifier(ActiveGlassPillModifier(isActive: mode == item, id: "jumpSeg", namespace: jumpNamespace))
                        }
                        .buttonStyle(.plain)
                    }
                }

                switch mode {
                case .surah:
                    surahJumpPanel(tokens: t, lang: lang)
                case .juz:
                    juzJumpPanel(tokens: t, lang: lang)
                case .page:
                    pageJumpPanel(tokens: t, lang: lang)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 16)
            .animation(QuranLiquidSpring.morph, value: parsedRef != nil)
        }
        .onAppear {
            if let lr = store.lastRead {
                selectedSurah = lr.surahNumber
                selectedAyah = lr.ayahNumber
                selectedJuz = lr.juz
                selectedPage = lr.page
            }
        }
    }

    private func surahJumpPanel(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let sObj = currentSurahObj
        let maxAyah = max(1, sObj?.ayahCount ?? 7)

        return VStack(spacing: 12) {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 4) {
                    ForEach(filteredSurahs) { s in
                        let isSelected = (s.number == selectedSurah)
                        Button {
                            QuranHaptics.selection()
                            isQueryFocused = false
                            withAnimation(QuranLiquidSpring.morph) {
                                selectedSurah = s.number
                                selectedAyah = 1
                            }
                        } label: {
                            HStack(spacing: 11) {
                                QuranRubElHizbBadge(number: s.number, size: 30, highlighted: isSelected)
                                VStack(alignment: .leading, spacing: 1.5) {
                                    Text(s.name)
                                        .font(.system(size: 13.5, weight: isSelected ? .semibold : .medium))
                                        .foregroundStyle(t.primaryInk)
                                        .lineLimit(1)
                                    Text("\(s.meaning(for: lang)) · \(s.ayahCount) \(L.verses(lang))")
                                        .font(.system(size: 11).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 6)
                                Text(s.arabicName)
                                    .font(store.arabicFontChoice.swiftUIFont(size: 18))
                                    .foregroundStyle(isSelected ? t.accent : t.primaryInk.opacity(0.85))
                                    .environment(\.layoutDirection, .rightToLeft)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .background(
                                isSelected ? t.accent.opacity(0.12) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(6)
            }
            .frame(height: 232)
            .quranEditorialSurface(cornerRadius: 18)

            // Selected Surah Verse Picker Bar + Open CTA
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(sObj?.name ?? "Al-Fatihah")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text("\(L.verse(lang)) \(selectedAyah) / \(maxAyah)")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.accent)
                    }
                    Spacer()

                    HStack(spacing: 6) {
                        nudgeButton("−", enabled: selectedAyah > 1, tokens: t) {
                            selectedAyah = max(1, selectedAyah - 1)
                        }
                        nudgeButton("+", enabled: selectedAyah < maxAyah, tokens: t) {
                            selectedAyah = min(maxAyah, selectedAyah + 1)
                        }
                    }

                    QuranPrimaryPill(title: L.openSurahLabel(lang), glyph: .chevronRight) {
                        QuranHaptics.selection()
                        jumpTo(surah: selectedSurah, ayah: selectedAyah)
                    }
                }

                if maxAyah > 1 {
                    Slider(
                        value: Binding(
                            get: { Double(selectedAyah) },
                            set: { selectedAyah = Int($0.rounded()) }
                        ),
                        in: 1...Double(maxAyah),
                        step: 1
                    )
                    .tint(t.accent)

                    HStack(spacing: 6) {
                        ForEach(ayahPresetOptions, id: \.self) { v in
                            let active = (selectedAyah == v)
                            Button {
                                QuranHaptics.light()
                                selectedAyah = v
                            } label: {
                                Text("\(v)")
                                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(active ? t.primaryButtonLabel : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 26)
                                    .background(active ? t.accent : t.insetSurface, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(13)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func juzJumpPanel(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let info = repository.juzSummaries.first(where: { $0.juz == selectedJuz })
        let cols = Array(repeating: GridItem(.flexible(), spacing: 8), count: 6)

        return VStack(spacing: 14) {
            LazyVGrid(columns: cols, spacing: 8) {
                ForEach(1...30, id: \.self) { num in
                    let active = (selectedJuz == num)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            selectedJuz = num
                        }
                    } label: {
                        Text("\(num)")
                            .font(.system(size: 13.5, weight: active ? .bold : .medium).monospacedDigit())
                            .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(
                                active ? t.accent : t.insetSurface,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .quranEditorialSurface(cornerRadius: 18)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Juz \(selectedJuz)")
                        .font(.system(size: 15, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                    if let info {
                        Text("\(info.startSurahName) · \(L.verse(lang)) \(info.startAyahNumber) · \(L.pageShort(lang)) \(info.startPage)")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                }
                Spacer()
                QuranPrimaryPill(title: L.openNow(lang), glyph: .compassJump) {
                    QuranHaptics.selection()
                    performJump()
                }
            }
            .padding(14)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func pageJumpPanel(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let pData = repository.pageData(selectedPage)

        return VStack(spacing: 14) {
            VStack(spacing: 14) {
                VStack(spacing: 4) {
                    Text("\(L.page(lang)) \(selectedPage)")
                        .font(.system(size: 32, weight: .semibold).monospacedDigit())
                        .tracking(-0.5)
                        .foregroundStyle(t.primaryInk)
                        .quranNumericRoll()

                    if let pData {
                        Text("\(pData.primarySurahName) · Juz \(pData.juz) · Hizb \(pData.hizb)")
                            .font(.system(size: 12.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                }
                .padding(.top, 6)

                Slider(
                    value: Binding(
                        get: { Double(selectedPage) },
                        set: { selectedPage = Int($0.rounded()) }
                    ),
                    in: 1...604,
                    step: 1
                )
                .tint(t.accent)

                HStack(spacing: 8) {
                    nudgeButton("−10", enabled: selectedPage > 10, tokens: t) {
                        selectedPage = max(1, selectedPage - 10)
                    }
                    nudgeButton("−1", enabled: selectedPage > 1, tokens: t) {
                        selectedPage = max(1, selectedPage - 1)
                    }
                    Spacer()
                    nudgeButton("+1", enabled: selectedPage < 604, tokens: t) {
                        selectedPage = min(604, selectedPage + 1)
                    }
                    nudgeButton("+10", enabled: selectedPage <= 594, tokens: t) {
                        selectedPage = min(604, selectedPage + 10)
                    }
                }
            }
            .padding(18)
            .quranEditorialSurface(cornerRadius: 18)

            QuranPrimaryPill(title: L.openNow(lang), glyph: .compassJump) {
                QuranHaptics.selection()
                performJump()
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func nudgeButton(_ label: String, enabled: Bool, tokens t: QuranThemeTokens, action: @escaping () -> Void) -> some View {
        Button {
            QuranHaptics.light()
            action()
        } label: {
            Text(label)
                .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                .foregroundStyle(enabled ? t.primaryInk : t.secondaryInk.opacity(0.4))
                .padding(.horizontal, 11)
                .frame(minWidth: 34)
                .frame(height: 32)
                .background(t.insetSurface, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func jumpTo(surah: Int, ayah: Int) {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            let page = repository.ayah(surah: surah, ayah: ayah)?.page
            store.openSurah(surah, ayah: ayah, page: page)
        }
    }

    private func performJump() {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            switch mode {
            case .surah:
                let page = repository.ayah(surah: selectedSurah, ayah: selectedAyah)?.page
                store.openSurah(selectedSurah, ayah: selectedAyah, page: page)
            case .juz:
                if let info = repository.juzSummaries.first(where: { $0.juz == selectedJuz }) {
                    store.openSurah(info.startSurahNumber, ayah: info.startAyahNumber, page: info.startPage)
                }
            case .page:
                if let pData = repository.pageData(selectedPage), let firstSeg = pData.segments.first {
                    store.openSurah(firstSeg.surahNumber, ayah: firstSeg.ayahs.first?.number, page: selectedPage, mode: .mushafPage)
                }
            }
        }
    }
}

// MARK: - 6. Full Expanded Murattal Audio Player Drawer

struct AudioPlayerSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    private let rates: [Float] = [0.75, 1.0, 1.25, 1.5]

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let surah = audio.currentSurahNumber.flatMap { repository.surah($0) }
        let ayahNum = audio.currentAyahNumber ?? 1

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.sheetRecitation(lang),
                subtitle: audio.reciter.shortName,
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 18) {
                VStack(spacing: 10) {
                    Text(surah?.arabicName ?? "القرآن")
                        .font(store.arabicFontChoice.swiftUIFont(size: 38))
                        .foregroundStyle(t.primaryInk)
                        .environment(\.layoutDirection, .rightToLeft)

                    Text(surah != nil
                         ? "\(surah!.name) · \(L.verse(lang)) \(ayahNum) / \(surah!.ayahCount)"
                         : (lang == .english ? "Select a Surah to Play" : "Pilih Surah untuk Diputar"))
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)

                    Text(audio.reciter.name)
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)

                    if let _ = audio.errorText {
                        Text(L.audioError(lang))
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color.orange)
                            .multilineTextAlignment(.center)
                    }

                    if let s = surah, s.ayahCount > 0 {
                        GeometryReader { geo in
                            let frac = CGFloat(ayahNum) / CGFloat(s.ayahCount)
                            ZStack(alignment: .leading) {
                                Capsule().fill(t.insetSurface)
                                Capsule().fill(t.accent).frame(width: max(8, geo.size.width * frac))
                            }
                        }
                        .frame(height: 5)
                        .padding(.horizontal, 12)
                        .padding(.top, 6)
                    }

                    HStack(spacing: 28) {
                        Button {
                            QuranHaptics.light()
                            audio.previousAyah()
                        } label: {
                            QuranRoundedIcon(glyph: .skipPrev, size: 19, weight: .regular)
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 48, height: 48)
                                .background(t.insetSurface, in: Circle())
                        }
                        .quranLiquidPress(intensity: 1.05)

                        Button {
                            QuranHaptics.soft()
                            if audio.hasActiveTrack {
                                audio.togglePlayPause()
                            } else {
                                let lr = store.lastRead
                                audio.play(surah: lr?.surahNumber ?? 1, ayah: lr?.ayahNumber ?? 1)
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(t.primaryButtonFill)
                                    .frame(width: 64, height: 64)
                                if audio.isBuffering {
                                    ProgressView().tint(t.primaryButtonLabel)
                                } else {
                                    QuranRoundedIcon(glyph: audio.isPlaying ? .pauseBars : .playTriangle, size: 22, weight: .regular)
                                        .foregroundStyle(t.primaryButtonLabel)
                                        .offset(x: audio.isPlaying ? 0 : 1.5)
                                }
                            }
                        }
                        .quranLiquidPress(intensity: 1.05)

                        Button {
                            QuranHaptics.light()
                            audio.nextAyah()
                        } label: {
                            QuranRoundedIcon(glyph: .skipNext, size: 19, weight: .regular)
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 48, height: 48)
                                .background(t.insetSurface, in: Circle())
                        }
                        .quranLiquidPress(intensity: 1.05)
                    }
                    .padding(.top, 10)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .padding(.horizontal, 16)
                .quranEditorialSurface(cornerRadius: 22)

                HStack(spacing: 8) {
                    QuranMicroPill(
                        title: audio.repeatMode.title(for: lang),
                        glyph: .repeatLoop,
                        isProminent: audio.repeatMode != .off
                    ) {
                        QuranHaptics.selection()
                        audio.cycleRepeatMode()
                    }

                    Menu {
                        ForEach(rates, id: \.self) { rate in
                            Button {
                                QuranHaptics.selection()
                                audio.setPlaybackRate(rate)
                            } label: {
                                Text(String(format: "%.2gx", rate))
                            }
                        }
                    } label: {
                        Text(String(format: "%.2gx", audio.playbackRate))
                            .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                            .padding(.horizontal, 13)
                            .frame(height: 32)
                            .background(t.insetSurface, in: Capsule(style: .continuous))
                            .overlay(Capsule().strokeBorder(t.hairline, lineWidth: 0.8))
                    }

                    Spacer()

                    if let s = surah {
                        let cached = audio.isSurahCached(s)
                        let progress = audio.downloadedSurahProgress[s.number]
                        if let progress, progress < 1.0 {
                            Text("\(Int(progress * 100))%")
                                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 12)
                                .frame(height: 32)
                                .background(t.insetSurface, in: Capsule())
                        } else {
                            QuranMicroPill(
                                title: cached ? L.downloadedLabel(lang) : L.downloadSurah(lang),
                                glyph: cached ? .checkMark : .downloadArrow,
                                isProminent: cached
                            ) {
                                guard !cached else { return }
                                QuranHaptics.light()
                                Task { await audio.downloadSurah(s) }
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(L.sleepTimer(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                        Spacer()
                        if audio.sleepRemainingSeconds > 0 {
                            let mins = audio.sleepRemainingSeconds / 60
                            let secs = audio.sleepRemainingSeconds % 60
                            Text(String(format: "%02d:%02d", mins, secs))
                                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.accent)
                        }
                    }
                    HStack(spacing: 8) {
                        ForEach(SleepTimerOption.allCases) { opt in
                            let active = audio.sleepTimerOption == opt
                            Button {
                                QuranHaptics.selection()
                                audio.setSleepTimer(opt)
                            } label: {
                                Text(opt.title(for: lang))
                                    .font(.system(size: 12.5, weight: active ? .semibold : .medium))
                                    .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 36)
                                    .background(active ? t.primaryButtonFill : t.insetSurface, in: Capsule())
                            }
                            .quranLiquidPress(intensity: 1.05)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(L.chooseReciter(lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                    VStack(spacing: 0) {
                        ForEach(Array(QuranReciter.allCases.enumerated()), id: \.element.id) { idx, qari in
                            Button {
                                QuranHaptics.selection()
                                store.selectedReciter = qari
                                audio.updatePreferences(reciter: qari, autoAdvance: store.autoAdvanceSurah)
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(qari.name)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(t.primaryInk)
                                        Text(qari.styleNote(for: lang))
                                            .font(.system(size: 12))
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                    Spacer()
                                    if store.selectedReciter == qari {
                                        QuranRoundedIcon(glyph: .checkMark, size: 13, weight: .bold)
                                            .foregroundStyle(t.accent)
                                    }
                                }
                                .padding(.horizontal, 15)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        if idx < QuranReciter.allCases.count - 1 {
                                Divider().overlay(t.hairline).padding(.leading, 15)
                            }
                        }
                    }
                    .quranEditorialSurface(cornerRadius: 18)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
    }
}

// MARK: - 7. Prayer Times Drawer (Offline, Live Countdown, Device Time Zone Synced)

struct PrayerTimesSheet: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var qiblaService: QuranQiblaService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    @State private var currentTimeZone: TimeZone = .current

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.prayerTimesTitle(lang),
                subtitle: store.hijriDateString(),
                onClose: { dismiss() }
            )
        } content: {
            TimelineView(.periodic(from: .now, by: 1.0)) { context in
                let snap = QuranPrayerCalculator.snapshot(
                    now: context.date,
                    presetID: store.prayerCityPresetID,
                    deviceTimeZone: currentTimeZone
                )

                VStack(alignment: .leading, spacing: 16) {
                    // Live Countdown Hero Card
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(t.accent)
                                        .frame(width: 7, height: 7)
                                    Text(L.nextPrayerLabel(lang))
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundStyle(t.secondaryInk)
                                }

                                Text(snap.nextPrayer.kind.title(for: lang))
                                    .font(.system(size: 26, weight: .semibold))
                                    .tracking(-0.5)
                                    .foregroundStyle(t.primaryInk)

                                Text("\(snap.preset.cityName) · \(snap.timeZoneBadge)")
                                    .font(.system(size: 12))
                                    .foregroundStyle(t.secondaryInk)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 3) {
                                Text(snap.formattedTime(snap.nextPrayer.time))
                                    .font(.system(size: 24, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)

                                HStack(spacing: 4) {
                                    Text(snap.formattedCountdown)
                                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                        .contentTransition(.numericText(countsDown: true))
                                        .foregroundStyle(t.primaryInk)
                                    Text(L.prayerLeft(lang))
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(t.secondaryInk)
                                }
                            }
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(t.insetSurface)
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [t.accent, t.softGold],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(8, geo.size.width * snap.progress))
                                    .animation(.easeInOut(duration: 0.45), value: snap.progress)
                            }
                        }
                        .frame(height: 5)
                    }
                    .padding(18)
                    .quranEditorialSurface(cornerRadius: 20)

                    // Quick Qibla Compass & Ramadan Companion Row
                    HStack(spacing: 10) {
                        Button {
                            QuranHaptics.selection()
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                                store.showQiblaSheet = true
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "location.north.line")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                Text("\(L.qiblaTitle(lang)) · \(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)")
                                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                            .quranEditorialSurface(cornerRadius: 14)
                        }
                        .quranLiquidPress(intensity: 1.05)

                        Button {
                            QuranHaptics.selection()
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                                store.showFastingSheet = true
                            }
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "moon.stars")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.softGold)
                                Text(store.isHijriRamadan() ? L.ramadanTitle(lang) : (lang == .english ? "Fasting" : "Puasa"))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                            .quranEditorialSurface(cornerRadius: 14)
                        }
                        .quranLiquidPress(intensity: 1.05)
                    }

                    // Location & Soft Chime Reminder Card
                    VStack(spacing: 12) {
                        HStack(spacing: 10) {
                            QuranSettingsMenuRow(
                                title: L.prayerCityLabel(lang),
                                subtitle: L.prayerMethodNote(lang, snap.preset.method.name),
                                valueText: store.prayerCityPresetID == PrayerCityPreset.autoID
                                    ? "Auto (\(snap.preset.cityName))"
                                    : (store.prayerCityPresetID == PrayerCityPreset.gpsID ? "GPS · \(snap.preset.cityName)" : snap.preset.cityName)
                            ) {
                                Button {
                                    QuranHaptics.selection()
                                    qiblaService.requestGPSForPrayerTimes { city in
                                        store.prayerCityPresetID = PrayerCityPreset.gpsID
                                        store.showToast(lang == .english ? "Location set to \(city)" : "Lokasi disetel ke \(city)")
                                    }
                                } label: {
                                    Label(lang == .english ? "Use Current GPS" : "Gunakan GPS Saat Ini", systemImage: "location")
                                }
                                Button {
                                    QuranHaptics.selection()
                                    store.prayerCityPresetID = PrayerCityPreset.autoID
                                } label: {
                                    HStack {
                                        Text(L.prayerZoneAuto(lang))
                                        if store.prayerCityPresetID == PrayerCityPreset.autoID {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                                Divider()
                                ForEach(PrayerCityPreset.allPresets) { preset in
                                    Button {
                                        QuranHaptics.selection()
                                        store.prayerCityPresetID = preset.id
                                    } label: {
                                        HStack {
                                            Text(preset.cityName)
                                            if store.prayerCityPresetID == preset.id {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Divider().overlay(t.hairline)

                        QuranToggleRow(
                            title: L.prayerAlertToggle(lang),
                            subtitle: L.prayerAlertSub(lang),
                            isOn: $store.prayerNotificationsEnabled
                        )

                        if store.prayerNotificationsEnabled {
                            Divider().overlay(t.hairline)

                            QuranSettingsMenuRow(
                                title: L.alertToneLabel(lang),
                                valueText: store.prayerAlertSound.title(for: lang)
                            ) {
                                ForEach(PrayerAlertSound.allCases) { tone in
                                    Button {
                                        QuranHaptics.selection()
                                        store.prayerAlertSound = tone
                                        QuranPrayerNotifier.shared.previewSound(tone)
                                    } label: {
                                        HStack {
                                            Text(tone.title(for: lang))
                                            if store.prayerAlertSound == tone {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(15)
                    .quranEditorialSurface(cornerRadius: 18)

                    // Full Daily Schedule
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L.prayerTodayLabel(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)

                        VStack(spacing: 0) {
                            ForEach(Array(snap.todayEntries.enumerated()), id: \.element.id) { idx, entry in
                                let isNext = (entry.kind == snap.nextPrayer.kind && abs(entry.time.timeIntervalSince(snap.nextPrayer.time)) < 120)
                                let hasPassed = entry.time <= context.date

                                HStack(spacing: 12) {
                                    Image(systemName: entry.kind.systemIcon)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(isNext ? t.accent : (hasPassed ? t.secondaryInk.opacity(0.6) : t.primaryInk))
                                        .frame(width: 28, height: 28)
                                        .background(isNext ? t.accent.opacity(0.14) : t.insetSurface, in: Circle())

                                    VStack(alignment: .leading, spacing: 1.5) {
                                        Text(entry.kind.title(for: lang))
                                            .font(.system(size: 14, weight: isNext ? .semibold : .medium))
                                            .foregroundStyle(hasPassed && !isNext ? t.secondaryInk : t.primaryInk)
                                    }

                                    Spacer()

                                    if isNext {
                                        Text(L.prayerUpNext(lang))
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundStyle(t.accent)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(t.accent.opacity(0.12), in: Capsule())
                                    }

                                    Text(snap.formattedTime(entry.time))
                                        .font(.system(size: 14, weight: isNext ? .semibold : .regular).monospacedDigit())
                                        .foregroundStyle(isNext ? t.accent : (hasPassed ? t.secondaryInk.opacity(0.75) : t.primaryInk))
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(isNext ? t.accent.opacity(0.06) : Color.clear)

                                if idx < snap.todayEntries.count - 1 {
                                    Divider().overlay(t.hairline).padding(.leading, 54)
                                }
                            }
                        }
                        .quranEditorialSurface(cornerRadius: 18)
                    }

                    // Daily Sunnah & Fasting Astronomical Windows
                    VStack(alignment: .leading, spacing: 8) {
                        Text(lang == .english ? "Sunnah & Daily Windows" : "Waktu Sunnah Harian")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)

                        HStack(spacing: 8) {
                            sunnahTimeTile(
                                title: lang == .english ? "Tahajjud" : "Sepertiga Malam",
                                timeText: snap.formattedTime(snap.lastThirdNightTime),
                                tokens: t
                            )
                            sunnahTimeTile(
                                title: "Imsak",
                                timeText: snap.formattedTime(snap.imsakTime),
                                tokens: t
                            )
                            sunnahTimeTile(
                                title: "Dhuha",
                                timeText: snap.formattedTime(snap.dhuhaTime),
                                tokens: t
                            )
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 16)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            currentTimeZone = .current
        }
    }

    private func sunnahTimeTile(title: String, timeText: String, tokens t: QuranThemeTokens) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
            Text(timeText)
                .font(.system(size: 14.5, weight: .semibold).monospacedDigit())
                .foregroundStyle(t.primaryInk)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .quranEditorialSurface(cornerRadius: 14)
    }
}

// MARK: - 8. Mushaf Translation Drawer (Authentic Concentric Liquid Glass Sheet)

struct MushafTranslationSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    let surah: Surah
    let focusAyahNumber: Int?
    let onSelectAyah: (Ayah) -> Void

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.translationLabel(lang),
                subtitle: "\(surah.name) · \(surah.ayahCount) \(L.verses(lang))",
                onClose: { dismiss() }
            )
        } content: {
            ScrollViewReader { proxy in
                LazyVStack(alignment: .leading, spacing: 10) {
                    if surah.ayahs.isEmpty {
                        Text(L.mushafTranslationEmpty(lang))
                            .font(.system(size: 13))
                            .foregroundStyle(t.secondaryInk)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 28)
                    } else {
                        ForEach(surah.ayahs) { ayah in
                            translationRow(ayah, tokens: t, lang: lang)
                                .id(ayah.number)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 16)
                .onAppear {
                    if let focus = focusAyahNumber, focus > 1 {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            withAnimation(QuranLiquidSpring.viscous) {
                                proxy.scrollTo(focus, anchor: .top)
                            }
                        }
                    }
                }
            }
        }
    }

    private func translationRow(_ ayah: Ayah, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let numText = String(ayah.number)
        let transSize = max(13.5, store.translationFontSize)
        let translitSize = max(12, store.translationFontSize - 1.5)
        let isFocused = (focusAyahNumber == ayah.number)

        return Button {
            onSelectAyah(ayah)
        } label: {
            HStack(alignment: .top, spacing: 11) {
                Text(numText)
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(isFocused ? t.primaryButtonLabel : t.accent)
                    .padding(.horizontal, 6)
                    .frame(minWidth: 26)
                    .frame(height: 22)
                    .background(isFocused ? t.accent : t.accent.opacity(0.12), in: Capsule())

                VStack(alignment: .leading, spacing: 3.5) {
                    if store.showTransliteration {
                        Text(ayah.transliteration)
                            .font(.system(size: translitSize))
                            .italic()
                            .foregroundStyle(t.accent.opacity(0.90))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Text(ayah.translation(for: lang))
                        .font(.system(size: transSize))
                        .foregroundStyle(t.primaryInk.opacity(0.92))
                        .lineSpacing(4.5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 11)
            .background(isFocused ? t.accent.opacity(0.08) : Color.clear)
            .quranEditorialSurface(cornerRadius: 16)
        }
        .quranElasticCardPress()
    }
}

// MARK: - 9. Complete Tajwid Guide Drawer

struct TajwidGuideSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.tajwidGuideTitle(lang),
                subtitle: L.tajwidGuideSub(lang),
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                QuranToggleRow(
                    title: L.showTajwid(lang),
                    subtitle: L.showTajwidSub(lang),
                    isOn: $store.showTajwid
                )
                .padding(16)
                .quranEditorialSurface(cornerRadius: 18)

                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(t.accent)
                        .padding(.top, 1)
                    Text(L.tajwidAidNote(lang))
                        .font(.system(size: 11.5))
                        .foregroundStyle(t.secondaryInk)
                        .lineSpacing(2.5)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .quranEditorialSurface(cornerRadius: 14)

                VStack(spacing: 10) {
                    ForEach(TajwidRule.allCases) { rule in
                        tajwidRuleRow(rule, tokens: t, lang: lang, isDark: isDark)
                    }

                    // Reference entry for uncolored Izhar rules
                    HStack(alignment: .top, spacing: 12) {
                        Circle()
                            .strokeBorder(t.secondaryInk.opacity(0.55), lineWidth: 1.5)
                            .frame(width: 14, height: 14)
                            .padding(.top, 4)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(TajwidRule.izharTitle(for: lang))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                Spacer()
                                Text(L.clearInkLabel(lang))
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2.5)
                                    .background(t.insetSurface, in: Capsule())
                            }

                            Text(TajwidRule.izharDesc(for: lang))
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                                .lineSpacing(3)
                        }
                    }
                    .padding(14)
                    .quranEditorialSurface(cornerRadius: 16)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
    }

    private func tajwidRuleRow(_ rule: TajwidRule, tokens t: QuranThemeTokens, lang: AppLanguage, isDark: Bool) -> some View {
        let color = rule.color(isDark: isDark)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 9) {
                Circle()
                    .fill(color)
                    .frame(width: 12, height: 12)

                VStack(alignment: .leading, spacing: 1) {
                    Text(rule.title(for: lang))
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                    Text(rule.arabicName)
                        .font(store.arabicFontChoice.swiftUIFont(size: 16))
                        .foregroundStyle(color)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                Spacer()

                Text(rule.harakat(for: lang))
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(color)
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 3)
                    .background(color.opacity(0.13), in: Capsule())
            }

            HStack(alignment: .center, spacing: 10) {
                Text(rule.explanation(for: lang))
                    .font(.system(size: 12))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(rule.sampleArabic)
                    .font(store.arabicFontChoice.swiftUIFont(size: 22))
                    .foregroundStyle(color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(color.opacity(0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .environment(\.layoutDirection, .rightToLeft)
            }
        }
        .padding(14)
        .quranEditorialSurface(cornerRadius: 16)
    }
}

// MARK: - 10. Floating Liquid Glass Tajwid Callout Bubble (Anchored Right Next to Tapped Word!)

struct TajwidCalloutBubble: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let info: TajwidTapInfo
    let onOpenGuide: () -> Void
    let onOpenVerse: () -> Void
    let onDismiss: () -> Void

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let ruleColor = info.rule.color(isDark: isDark)
        let bubbleW: CGFloat = 290

        GeometryReader { geo in
            let screenW = geo.size.width
            let screenH = geo.size.height
            let minTop = QuranDeviceMetrics.topSafeInset + 54
            let showBelow = info.anchorGlobal.y < (minTop + 175)
            let clampedX = min(max(bubbleW * 0.5 + 14, info.anchorGlobal.x), screenW - bubbleW * 0.5 - 14)
            let pointerOffsetX = min(max(-bubbleW * 0.34, info.anchorGlobal.x - clampedX), bubbleW * 0.34)
            let targetY: CGFloat = showBelow
                ? min(screenH - 130, info.anchorGlobal.y + 104)
                : max(minTop + 88, info.anchorGlobal.y - 108)

            ZStack {
                // Full-screen tap catcher so tapping anywhere outside closes the tooltip immediately
                Button(action: onDismiss) {
                    Color.black
                        .opacity(isDark ? 0.16 : 0.06)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                VStack(spacing: 0) {
                    if showBelow {
                        pointerTriangle(isDark: isDark, tokens: t)
                            .rotationEffect(.degrees(0))
                            .offset(x: pointerOffsetX)
                            .zIndex(1)
                    }

                    bubbleCard(ruleColor: ruleColor, tokens: t, lang: lang, isDark: isDark)
                        .frame(width: bubbleW)

                    if !showBelow {
                        pointerTriangle(isDark: isDark, tokens: t)
                            .rotationEffect(.degrees(180))
                            .offset(x: pointerOffsetX)
                            .zIndex(1)
                    }
                }
                .position(x: clampedX, y: targetY)
                .transition(
                    .asymmetric(
                        insertion: .scale(scale: 0.86, anchor: showBelow ? .top : .bottom).combined(with: .opacity),
                        removal: .scale(scale: 0.90, anchor: showBelow ? .top : .bottom).combined(with: .opacity)
                    )
                )
            }
        }
        .ignoresSafeArea()
    }

    private func bubbleCard(ruleColor: Color, tokens t: QuranThemeTokens, lang: AppLanguage, isDark: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                Circle()
                    .fill(ruleColor)
                    .frame(width: 9, height: 9)
                Text(info.rule.title(for: lang))
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)
                Spacer()
                Text(info.rule.harakat(for: lang))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(ruleColor)
                    .padding(.horizontal, 7.5)
                    .padding(.vertical, 2.5)
                    .background(ruleColor.opacity(0.14), in: Capsule())
            }

            HStack(alignment: .center, spacing: 10) {
                Text(info.snippet.isEmpty ? info.rule.sampleArabic : info.snippet)
                    .font(store.arabicFontChoice.swiftUIFont(size: 24))
                    .foregroundStyle(ruleColor)
                    .environment(\.layoutDirection, .rightToLeft)
                Spacer()
                Text(info.rule.arabicName)
                    .font(store.arabicFontChoice.swiftUIFont(size: 15.5))
                    .foregroundStyle(t.secondaryInk)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(ruleColor.opacity(0.09), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            Text(info.rule.explanation(for: lang))
                .font(.system(size: 12))
                .foregroundStyle(t.primaryInk.opacity(0.88))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button(action: onOpenGuide) {
                    Text(L.allRulesLabel(lang))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(t.accent.opacity(0.12), in: Capsule())
                }
                .quranLiquidPress()

                Button(action: onOpenVerse) {
                    Text("\(L.verseActionsLabel(lang)) \(info.ayahNumber)")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(t.insetSurface, in: Capsule())
                }
                .quranLiquidPress()

                Spacer()

                Button(action: onDismiss) {
                    QuranRoundedIcon(glyph: .closeCross, size: 10.5, weight: .semibold)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 26, height: 26)
                        .background(t.insetSurface, in: Circle())
                }
                .quranLiquidPress()
            }
            .padding(.top, 1)
        }
        .padding(14)
        .background {
            ZStack {
                shape.fill(.ultraThinMaterial)
                shape.fill(t.elevatedSurface.opacity(isDark ? 0.78 : 0.88))
                Color.clear.contentShape(shape).onTapGesture {}
            }
        }
        .clipShape(shape)
        .quranGlassCard(cornerRadius: 20)
        .overlay(
            shape.strokeBorder(ruleColor.opacity(0.32), lineWidth: 0.9)
        )
        .shadow(color: Color.black.opacity(isDark ? 0.42 : 0.16), radius: 20, x: 0, y: 8)
    }

    private func pointerTriangle(isDark: Bool, tokens t: QuranThemeTokens) -> some View {
        TrianglePointerShape()
            .fill(t.elevatedSurface.opacity(isDark ? 0.90 : 0.95))
            .frame(width: 16, height: 8)
            .shadow(color: Color.black.opacity(0.08), radius: 3, x: 0, y: -1)
    }
}

private struct TrianglePointerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - 10. Dedicated Editorial Tafsir Reader Drawer (Verse-by-Verse Stepping + Multi-Edition + Journal Link!)

struct TafsirReaderSheet: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    let surah: Surah
    let initialAyahNumber: Int

    @State private var currentAyahNumber: Int
    @State private var activeEdition: TafsirEdition = .ibnKathir
    @State private var showArabicVerse: Bool = true
    @State private var payload: TafsirPayload? = nil
    @State private var didSeed: Bool = false

    init(surah: Surah, initialAyahNumber: Int) {
        self.surah = surah
        self.initialAyahNumber = initialAyahNumber
        _currentAyahNumber = State(initialValue: min(max(1, initialAyahNumber), max(1, surah.ayahCount)))
    }

    private var currentAyah: Ayah? {
        guard currentAyahNumber >= 1 && currentAyahNumber <= surah.ayahs.count else { return surah.ayahs.first }
        return surah.ayahs[currentAyahNumber - 1]
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isLoading = tafsir.isLoading(edition: activeEdition, surah: surah.number, ayah: currentAyahNumber)

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: "\(L.tafsirTitle(lang)) · \(surah.name)",
                subtitle: "\(surah.number):\(currentAyahNumber)",
                onClose: { dismiss() }
            ) {
                HStack(spacing: 5) {
                    Button {
                        guard currentAyahNumber > 1 else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            currentAyahNumber -= 1
                        }
                    } label: {
                        QuranRoundedIcon(glyph: .chevronLeft, size: 12, strokeWidth: 2.0)
                            .foregroundStyle(currentAyahNumber > 1 ? t.primaryInk : t.secondaryInk.opacity(0.35))
                            .frame(width: 28, height: 28)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .disabled(currentAyahNumber <= 1)

                    Button {
                        guard currentAyahNumber < surah.ayahCount else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            currentAyahNumber += 1
                        }
                    } label: {
                        QuranRoundedIcon(glyph: .chevronRight, size: 12, strokeWidth: 2.0)
                            .foregroundStyle(currentAyahNumber < surah.ayahCount ? t.primaryInk : t.secondaryInk.opacity(0.35))
                            .frame(width: 28, height: 28)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .disabled(currentAyahNumber >= surah.ayahCount)
                }
            }
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                // Top Control Strip: Multi-Edition Switcher + Font Size Controls
                HStack(spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(TafsirEdition.selectableEditions) { ed in
                                let selected = (activeEdition == ed)
                                Button {
                                    QuranHaptics.selection()
                                    activeEdition = ed
                                    store.selectedTafsirEdition = ed
                                    loadCurrent(force: false)
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(ed.shortTitle(for: lang))
                                            .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                        Text(ed.languageBadge)
                                            .font(.system(size: 9.5, weight: .bold))
                                            .opacity(selected ? 0.80 : 0.55)
                                    }
                                    .foregroundStyle(selected ? t.primaryButtonLabel : t.secondaryInk)
                                    .padding(.horizontal, 11)
                                    .frame(height: 30)
                                    .background(selected ? t.accent : t.insetSurface, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    HStack(spacing: 4) {
                        Button {
                            QuranHaptics.light()
                            store.tafsirFontSize = max(13.0, store.tafsirFontSize - 1.0)
                        } label: {
                            Text("A−")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 28, height: 28)
                                .background(t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            QuranHaptics.light()
                            store.tafsirFontSize = min(21.0, store.tafsirFontSize + 1.0)
                        } label: {
                            Text("A+")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 28, height: 28)
                                .background(t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Compact Collapsible Verse Reference Card
                if let ayah = currentAyah {
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.morph) {
                                showArabicVerse.toggle()
                            }
                        } label: {
                            HStack {
                                Text("QS. \(surah.name) · \(surah.number):\(ayah.number) · Juz \(ayah.juz)")
                                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                                Spacer()
                                Image(systemName: showArabicVerse ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                            }
                        }
                        .buttonStyle(.plain)

                        if showArabicVerse {
                            QuranArabicText(
                                text: ayah.arabic + " " + ayah.ornateMarker,
                                font: store.arabicFontChoice.swiftUIFont(size: 23),
                                color: t.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8)
                            )

                            Text(ayah.translation(for: lang))
                                .font(.system(size: 13))
                                .foregroundStyle(t.secondaryInk)
                                .lineSpacing(3.8)
                        }
                    }
                    .padding(14)
                    .quranEditorialSurface(cornerRadius: 18)
                }

                // Commentary Paragraphs Body
                if let data = payload, data.edition == activeEdition, data.ayahNumber == currentAyahNumber {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text(activeEdition.fullTitle(for: lang))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Spacer()
                            Text("\(surah.number):\(currentAyahNumber)")
                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }

                        Divider().overlay(t.hairline)

                        ForEach(Array(data.paragraphs.enumerated()), id: \.offset) { _, para in
                            Text(para)
                                .font(.system(size: store.tafsirFontSize))
                                .foregroundStyle(t.primaryInk.opacity(0.94))
                                .lineSpacing(6.2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .textSelection(.enabled)
                        }

                        Divider().overlay(t.hairline)

                        Button {
                            QuranHaptics.selection()
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                                store.showSourcesSheet = true
                            }
                        } label: {
                            HStack(alignment: .top, spacing: 7) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 11.5, weight: .regular))
                                    .foregroundStyle(t.secondaryInk.opacity(0.75))
                                    .padding(.top, 1.5)
                                Text(L.tafsirSourceNote(lang, activeEdition.fullTitle(for: lang)))
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineSpacing(2.6)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 4)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.55))
                                    .padding(.top, 3)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(18)
                    .quranEditorialSurface(cornerRadius: 20)

                    // Action Footer: Quote + Tafsir into Journal or Copy
                    HStack(spacing: 10) {
                        if let ayah = currentAyah {
                            QuranPrimaryPill(title: L.tafsirQuoteToJournal(lang), glyph: .notePen) {
                                let excerpt = String(data.paragraphs.first?.prefix(280) ?? "")
                                let formatted = excerpt.isEmpty
                                    ? nil
                                    : "[\(activeEdition.shortTitle(for: lang))] \(excerpt)"
                                dismiss()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                                    store.startNoteWithQuote(surah: surah, ayah: ayah, tafsirExcerpt: formatted)
                                }
                            }
                        }

                        QuranSecondaryPill(title: L.tafsirCopy(lang), glyph: .copyStack) {
                            UIPasteboard.general.string = "\(surah.name) \(surah.number):\(currentAyahNumber) — \(activeEdition.fullTitle(for: lang))\n\n\(data.rawText)"
                            QuranHaptics.success()
                            store.showToast(L.tafsirCopiedToast(lang))
                        }
                    }
                } else if isLoading {
                    VStack(spacing: 12) {
                        ProgressView().tint(t.accent)
                        Text(L.tafsirLoading(lang))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 48)
                    .quranEditorialSurface(cornerRadius: 20)
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "icloud.and.arrow.down")
                            .font(.system(size: 24))
                            .foregroundStyle(t.secondaryInk.opacity(0.65))
                        Text(L.tafsirOfflineTitle(lang))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text(L.tafsirOfflineHint(lang))
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                        QuranPrimaryPill(title: L.tafsirRetry(lang)) {
                            QuranHaptics.light()
                            loadCurrent(force: true)
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36)
                    .quranEditorialSurface(cornerRadius: 20)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 18)
        }
        .onAppear {
            guard !didSeed else { return }
            didSeed = true
            activeEdition = store.selectedTafsirEdition.resolved(for: store.language)
            loadCurrent(force: false)
        }
        .onChange(of: currentAyahNumber) { _, _ in
            loadCurrent(force: false)
        }
    }

    private func loadCurrent(force: Bool) {
        let ed = activeEdition
        let lang = store.language
        let aNum = currentAyahNumber
        if !force, let hit = tafsir.cached(edition: ed, language: lang, surah: surah.number, ayah: aNum) {
            payload = hit
            return
        }
        payload = nil
        Task {
            if let fetched = await tafsir.load(edition: ed, language: lang, surah: surah.number, ayah: aNum, forceRefresh: force),
               aNum == currentAyahNumber, ed == activeEdition {
                payload = fetched
            }
        }
    }
}

// MARK: - 11. Clean Editorial Text Sources & Scholarly Note Drawer (Zero Clipart / Zero AI-Template Styling)

struct QuranSourcesDisclaimerSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.sourcesDisclaimerRow(lang),
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                // Clean Editorial Specification Table (No flashy icons, pure typographic hierarchy)
                VStack(spacing: 0) {
                    colophonRow(
                        label: isEN ? "Mushaf Script" : "Teks Mushaf",
                        edition: "Rasm Uthmani · 114 Surahs · 6,236 Ayahs",
                        archive: "Tanzil Project · AlQuran Cloud",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: isEN ? "Indonesian" : "Terjemahan ID",
                        edition: "Terjemahan & Tafsir Tahlili",
                        archive: "Kementerian Agama RI (EQuran.id)",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: isEN ? "English" : "Terjemahan EN",
                        edition: "Saheeh International",
                        archive: "AlQuran Cloud Archive",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: isEN ? "Classical Tafsir" : "Kitab Tafsir",
                        edition: "Ibn Kathir · Al-Jalalayn · Ma'ariful Qur'an",
                        archive: "Quran.com v4 · Open Tafsir Library",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: isEN ? "Adhkar & Audio" : "Dzikir & Audio",
                        edition: "Hisnul Muslim · Murattal Recitations",
                        archive: "EveryAyah.com · Kemenag / MWL",
                        tokens: t
                    )
                }
                .quranEditorialSurface(cornerRadius: 18)

                // Quiet, dignified editorial note
                VStack(alignment: .leading, spacing: 7) {
                    Text(isEN ? "Reader Note" : "Catatan Pembaca")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                    Text(
                        isEN
                        ? "All Qur'an script, translations, tafsir, and adhkar are displayed verbatim from their original scholarly sources without alteration. As an independent reading tool rather than an official tashih or fatwa body, we encourage consulting a certified printed Mushaf and qualified teachers (ulama / ustadz) for recitation (talaqqi) and religious rulings (fiqh)."
                        : "Seluruh teks Arab Al-Qur'an, terjemahan, tafsir, dan dzikir ditampilkan sesuai naskah sumbernya tanpa pengubahan. Aplikasi ini dibuat sebagai pendamping baca harian independen, bukan lembaga fatwa atau instansi tashih resmi. Untuk bimbingan bacaan (talaqqi) dan hukum fikih, silakan merujuk pada mushaf cetak bertashih resmi serta guru atau ustadz/ulama."
                    )
                    .font(.system(size: 12.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(3.8)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .quranEditorialSurface(cornerRadius: 16)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 18)
        }
    }

    private func colophonRow(
        label: String,
        edition: String,
        archive: String,
        tokens t: QuranThemeTokens
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                Spacer(minLength: 8)
                Text(archive)
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.72))
                    .lineLimit(1)
            }

            Text(edition)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(t.primaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12.5)
    }
}
