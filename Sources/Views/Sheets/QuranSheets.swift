import SwiftUI
import UIKit

// MARK: - 1A. Native iOS 26 / 27 Tab Bar Bottom Accessory Audio Pillbar (Sits Side-by-Side When Minimized!)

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
                // Compact sleek inline pill rendered automatically SIDE-BY-SIDE next to the minimized TabBar!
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
                    .quranLiquidPress(intensity: 1.15)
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
                .quranLiquidPress(intensity: 1.15)

                Button {
                    QuranHaptics.light()
                    audio.nextAyah()
                } label: {
                    QuranRoundedIcon(glyph: .skipNext, size: 13.5, strokeWidth: 1.9)
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 30, height: 30)
                }
                .quranLiquidPress(intensity: 1.15)

                Button {
                    QuranHaptics.light()
                    audio.stop()
                } label: {
                    QuranRoundedIcon(glyph: .closeCross, size: 11.5, strokeWidth: 1.9)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 28, height: 28)
                }
                .quranLiquidPress(intensity: 1.15)
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 8)
        .padding(.vertical, 6)
    }
}
#endif

// MARK: - 1B. Standalone Floating Liquid Glass Mini-Player (Used Inside Reader & Fallback)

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
                    .quranLiquidPress(intensity: 1.15)

                    Button {
                        QuranHaptics.light()
                        audio.nextAyah()
                    } label: {
                        QuranRoundedIcon(glyph: .skipNext, size: 14, strokeWidth: 1.9)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 32, height: 32)
                    }
                    .quranLiquidPress(intensity: 1.15)

                    Button {
                        QuranHaptics.light()
                        audio.stop()
                    } label: {
                        QuranRoundedIcon(glyph: .closeCross, size: 12, strokeWidth: 1.9)
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 30, height: 30)
                    }
                    .quranLiquidPress(intensity: 1.15)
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

// MARK: - 2. Theme Atelier Floating Liquid Glass Drawer (12 Distinct Themes)

struct ThemeAtelierSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    var body: some View {
        let lang = store.language
        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.sheetThemes(lang),
                subtitle: L.sheetEditions(lang, QuranAppTheme.allCases.count),
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 18) {
                liveArabicPreviewCard

                themeSection(L.secAdaptive(lang), themes: QuranAppTheme.essentialThemes)
                themeSection(L.secAtmospheric(lang), themes: QuranAppTheme.atmosphericThemes)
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

    private func themeSection(_ heading: String, themes: [QuranAppTheme]) -> some View {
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
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let et = edition.tokens
        let at = activeTheme.tokens

        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                ZStack {
                    if edition == .system {
                        HStack(spacing: 0) {
                            Color(red: 0.961, green: 0.953, blue: 0.933)
                            Color(red: 0.045, green: 0.050, blue: 0.048)
                        }
                    } else {
                        et.canvas
                        if let scenic = edition.scenicKind,
                           let img = QuranScenicBackdropCache.previewThumb(for: scenic) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                        }
                    }

                    Text("اقرأ")
                        .font(.system(size: 19, weight: .medium, design: .serif))
                        .foregroundStyle(edition == .system ? Color.gray : et.primaryInk)
                }
                .frame(height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(et.hairline, lineWidth: 0.7)
                )

                HStack(spacing: 4) {
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(edition.title(for: language))
                            .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(at.primaryInk)
                            .lineLimit(1)
                        Text(edition.subtitle(for: language))
                            .font(.system(size: 10))
                            .foregroundStyle(at.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer()
                    if isSelected {
                        QuranRoundedIcon(glyph: .checkMark, size: 12.5, strokeWidth: 2.2)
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
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.readerDisplayMode = mode
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    QuranRoundedIcon(
                                        glyph: mode == .ayahList ? .listMode : .pagesMode,
                                        size: 12.5,
                                        strokeWidth: 1.8
                                    )
                                    Text(mode.title(for: lang))
                                        .font(.system(size: 12.5, weight: store.readerDisplayMode == mode ? .semibold : .medium))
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
                    sliderRow(title: L.arabicSpacing(lang), valueText: "\(Int(store.arabicLineSpacing))", value: $store.arabicLineSpacing, range: 8...28, step: 1)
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
                                withAnimation(QuranLiquidSpring.viscous) {
                                    store.arabicFontChoice = choice
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(choice.title(for: lang))
                                            .font(.system(size: 13.5, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                        Text(choice.subtitle(for: lang))
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                    Spacer()
                                    Text("الله")
                                        .font(choice.swiftUIFont(size: 21))
                                        .foregroundStyle(t.primaryInk)
                                    if store.arabicFontChoice == choice {
                                        QuranRoundedIcon(glyph: .checkMark, size: 13, strokeWidth: 2.2)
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
                        store.showThemeSheet = true
                    }
                } label: {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(t.accent)
                            .frame(width: 24, height: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.selectedTheme.title(for: lang))
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                            Text(L.themeRowSub(lang, QuranAppTheme.allCases.count))
                                .font(.system(size: 11.5))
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

    private func sliderRow(
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double
    ) -> some View {
        let t = theme.tokens
        return VStack(spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                Spacer()
                Text(valueText)
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.accent)
                    .quranNumericRoll()
            }
            Slider(value: value, in: range, step: step)
                .tint(t.accent)
        }
    }
}

// MARK: - 4. Ayah Action Drawer

struct AyahActionSheet: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    let target: AyahActionTarget

    @State private var noteDraft: String = ""
    @State private var showNoteEditor: Bool = false
    @State private var shareImage: UIImage? = nil

    private var isBookmarked: Bool {
        store.isBookmarked(surah: target.surah.number, ayah: target.ayah.number)
    }

    private var shareText: String {
        "\(target.ayah.arabic)\n\n“\(target.ayah.translation(for: store.language))”\n— QS. \(target.surah.name) : \(target.ayah.number)"
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: target.surah.name,
                subtitle: "\(L.verse(lang)) \(target.ayah.number) · Juz \(target.ayah.juz)",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    QuranArabicText(
                        text: target.ayah.arabic + " " + target.ayah.ornateMarker,
                        font: store.arabicFontChoice.swiftUIFont(size: 25),
                        color: t.primaryInk,
                        lineSpacing: 12
                    )

                    Text(target.ayah.translation(for: lang))
                        .font(.system(size: 13))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(14)
                .quranEditorialSurface(cornerRadius: 16)

                HStack(spacing: 10) {
                    QuranPrimaryPill(title: L.playVerse(lang), glyph: .playTriangle) {
                        QuranHaptics.light()
                        audio.play(surah: target.surah.number, ayah: target.ayah.number)
                        dismiss()
                    }
                    QuranSecondaryPill(
                        title: isBookmarked ? L.bookmarked(lang) : L.bookmark(lang),
                        glyph: isBookmarked ? .bookmarkFilled : .bookmarkRibbon,
                        isActive: isBookmarked
                    ) {
                        store.toggleBookmark(surah: target.surah.number, ayah: target.ayah.number)
                    }
                }

                VStack(spacing: 0) {
                    actionRow(
                        glyph: .mushafBook,
                        title: L.markLastRead(lang),
                        subtitle: "\(L.page(lang)) \(target.ayah.page) · Juz \(target.ayah.juz)"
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

                    Divider().overlay(t.hairline).padding(.leading, 50)

                    actionRow(
                        glyph: .notePen,
                        title: noteDraft.isEmpty ? L.addNote(lang) : L.editNote(lang),
                        subtitle: noteDraft.isEmpty ? (lang == .english ? "Keep a private reflection" : "Simpan refleksi pribadi") : noteDraft
                    ) {
                        withAnimation(QuranLiquidSpring.sheetMorph) {
                            showNoteEditor.toggle()
                        }
                    }

                    if showNoteEditor {
                        VStack(alignment: .trailing, spacing: 8) {
                            TextEditor(text: $noteDraft)
                                .font(.system(size: 13.5))
                                .foregroundStyle(t.primaryInk)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 74, maxHeight: 130)
                                .padding(10)
                                .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                            QuranPrimaryPill(title: L.saveNote(lang), glyph: .checkMark) {
                                store.saveBookmarkNote(surah: target.surah.number, ayah: target.ayah.number, note: noteDraft)
                                withAnimation(QuranLiquidSpring.sheetMorph) { showNoteEditor = false }
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, 12)
                    }

                    Divider().overlay(t.hairline).padding(.leading, 50)

                    actionRow(glyph: .copyStack, title: L.copyBoth(lang), subtitle: L.copyBothSub(lang)) {
                        UIPasteboard.general.string = shareText
                        QuranHaptics.success()
                        store.showToast(L.toastCopied(lang))
                        dismiss()
                    }

                    Divider().overlay(t.hairline).padding(.leading, 50)

                    actionRow(glyph: .copyStack, title: L.copyArabic(lang), subtitle: L.copyArabicSub(lang)) {
                        UIPasteboard.general.string = target.ayah.arabic
                        QuranHaptics.light()
                        store.showToast(L.toastArabicCopied(lang))
                        dismiss()
                    }

                    Divider().overlay(t.hairline).padding(.leading, 50)

                    if let shareImage {
                        ShareLink(
                            item: Image(uiImage: shareImage),
                            preview: SharePreview("QS. \(target.surah.name) : \(target.ayah.number)", image: Image(uiImage: shareImage))
                        ) {
                            actionRowLabel(glyph: .shareUp, title: L.shareCard(lang), subtitle: L.shareCardSub(lang))
                        }
                        .buttonStyle(.plain)
                    } else {
                        ShareLink(item: shareText) {
                            actionRowLabel(glyph: .shareUp, title: L.shareCard(lang), subtitle: L.copyBothSub(lang))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .quranEditorialSurface(cornerRadius: 18)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 14)
        }
        .onAppear {
            if let existing = store.bookmark(surah: target.surah.number, ayah: target.ayah.number) {
                noteDraft = existing.note
            }
            shareImage = QuranShareCardRenderer.renderImage(
                surah: target.surah,
                ayah: target.ayah,
                theme: store.selectedTheme,
                fontChoice: store.arabicFontChoice,
                language: store.language
            )
        }
    }

    private func actionRow(glyph: QuranGlyph, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            actionRowLabel(glyph: glyph, title: title, subtitle: subtitle)
        }
        .buttonStyle(.plain)
    }

    private func actionRowLabel(glyph: QuranGlyph, title: String, subtitle: String) -> some View {
        let t = theme.tokens
        return HStack(spacing: 12) {
            QuranRoundedIcon(glyph: glyph, size: 15.5, strokeWidth: 1.75)
                .foregroundStyle(t.accent)
                .frame(width: 30, height: 30)
                .background(t.subtleFill, in: Circle())

            VStack(alignment: .leading, spacing: 1.5) {
                Text(title)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
            }
            Spacer()
            QuranRoundedIcon(glyph: .chevronRight, size: 12)
                .foregroundStyle(t.secondaryInk.opacity(0.7))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

// MARK: - 5. Quick Jump Drawer

struct QuickJumpSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var jumpNamespace

    @State private var mode: BrowseMode = .surah
    @State private var selectedSurah: Int = 1
    @State private var selectedAyah: Int = 1
    @State private var selectedJuz: Int = 1
    @State private var selectedPage: Int = 1

    private var currentSurahObj: Surah? { repository.surah(selectedSurah) }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(title: L.sheetJump(lang), onClose: { dismiss() })
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                QuranSegmentedPillTrack {
                    ForEach(BrowseMode.allCases) { item in
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) { mode = item }
                        } label: {
                            Text(item.title(for: lang))
                                .font(.system(size: 12.5, weight: mode == item ? .semibold : .medium))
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
                    HStack(spacing: 10) {
                        Picker("Surah", selection: $selectedSurah) {
                            ForEach(repository.surahs) { s in
                                Text("\(s.number). \(s.name)").tag(s.number)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(maxWidth: .infinity, maxHeight: 165)

                        let maxAyah = max(1, currentSurahObj?.ayahCount ?? 7)
                        Picker(L.verse(lang), selection: $selectedAyah) {
                            ForEach(1...maxAyah, id: \.self) { a in
                                Text("\(L.verse(lang)) \(a)").tag(a)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(width: 118, height: 165)
                    }
                    .onChange(of: selectedSurah) { _, _ in selectedAyah = 1 }
                    .quranEditorialSurface(cornerRadius: 18)

                case .juz:
                    Picker("Juz", selection: $selectedJuz) {
                        ForEach(repository.juzSummaries) { j in
                            Text("Juz \(j.juz) · \(j.startSurahName)").tag(j.juz)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(maxWidth: .infinity, maxHeight: 165)
                    .quranEditorialSurface(cornerRadius: 18)

                case .page:
                    Picker(L.page(lang), selection: $selectedPage) {
                        ForEach(1...604, id: \.self) { p in
                            let sName = repository.pageData(p)?.primarySurahName ?? ""
                            Text("\(L.page(lang)) \(p) · \(sName)").tag(p)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(maxWidth: .infinity, maxHeight: 165)
                    .quranEditorialSurface(cornerRadius: 18)
                }

                HStack {
                    Spacer()
                    QuranPrimaryPill(title: L.openNow(lang), glyph: .compassJump) {
                        QuranHaptics.selection()
                        performJump()
                    }
                    Spacer()
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 14)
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
                            QuranRoundedIcon(glyph: .skipPrev, size: 22, strokeWidth: 1.9)
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 50, height: 50)
                                .quranGlassOrb()
                        }
                        .quranLiquidPress(intensity: 1.18)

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
                                    .frame(width: 68, height: 68)
                                    .shadow(color: t.primaryButtonFill.opacity(0.32), radius: 14, x: 0, y: 6)
                                if audio.isBuffering {
                                    ProgressView().tint(t.primaryButtonLabel)
                                } else {
                                    QuranRoundedIcon(glyph: audio.isPlaying ? .pauseBars : .playTriangle, size: 24)
                                        .foregroundStyle(t.primaryButtonLabel)
                                        .offset(x: audio.isPlaying ? 0 : 1.5)
                                }
                            }
                        }
                        .quranLiquidPress(intensity: 1.16)

                        Button {
                            QuranHaptics.light()
                            audio.nextAyah()
                        } label: {
                            QuranRoundedIcon(glyph: .skipNext, size: 22, strokeWidth: 1.9)
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 50, height: 50)
                                .quranGlassOrb()
                        }
                        .quranLiquidPress(intensity: 1.18)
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
                            .padding(.horizontal, 13.5)
                            .frame(height: 33)
                            .background(t.insetSurface.opacity(0.75), in: Capsule(style: .continuous))
                            .overlay(Capsule().strokeBorder(t.hairline, lineWidth: 0.85))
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
                                .frame(height: 33)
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
                                    .background(active ? t.primaryButtonFill : t.insetSurface.opacity(0.8), in: Capsule())
                            }
                            .quranLiquidPress(intensity: 1.15)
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
                                            .font(.system(size: 13.5, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                        Text(qari.styleNote(for: lang))
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                    Spacer()
                                    if store.selectedReciter == qari {
                                        QuranRoundedIcon(glyph: .checkMark, size: 13, strokeWidth: 2.2)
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
