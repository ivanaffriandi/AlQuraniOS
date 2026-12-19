import SwiftUI
import UIKit

// MARK: - 1. Floating Liquid Glass Mini Audio Player Bar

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
                                .fill(t.accent.opacity(0.14))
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
                            Text("\(surahName) · Ayat \(aNum)")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                            Text(audio.reciter.shortName)
                                .font(.system(size: 11, weight: .regular))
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
                    .quranLiquidPress(intensity: 1.1)

                    Button {
                        QuranHaptics.light()
                        audio.nextAyah()
                    } label: {
                        QuranRoundedIcon(glyph: .skipNext, size: 14, strokeWidth: 1.9)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 32, height: 32)
                    }
                    .quranLiquidPress(intensity: 1.1)

                    Button {
                        QuranHaptics.light()
                        audio.stop()
                    } label: {
                        QuranRoundedIcon(glyph: .closeCross, size: 12, strokeWidth: 1.9)
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 30, height: 30)
                    }
                    .quranLiquidPress(intensity: 1.1)
                }
            }
            .padding(.leading, 10)
            .padding(.trailing, 8)
            .padding(.vertical, 8)
            .quranGlassCapsule()
            .shadow(color: Color.black.opacity(0.09), radius: 14, x: 0, y: 6)
        }
    }
}

// MARK: - 2. Theme Atelier Floating Drawer (18 Editorial Reading Themes)

struct ThemeAtelierSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    var body: some View {
        let t = theme.tokens
        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: "tema bacaan",
                subtitle: "\(QuranAppTheme.allCases.count) edisi",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 18) {
                liveArabicPreviewCard

                themeSection("edisi terang & kertas", themes: QuranAppTheme.readingLightThemes)
                themeSection("edisi gelap & oled", themes: QuranAppTheme.readingDarkThemes)
                themeSection("atmosfer lembut", themes: QuranAppTheme.atmosphericThemes)

                Text("Tema langsung menyesuaikan seluruh halaman, ayat, serta floating drawer.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 14)
        }
    }

    private var liveArabicPreviewCard: some View {
        let t = theme.tokens
        return VStack(spacing: 8) {
            Text(QuranRepository.bismillahArabic)
                .font(store.arabicFontChoice.swiftUIFont(size: 27))
                .foregroundStyle(t.primaryInk)
                .multilineTextAlignment(.center)
                .environment(\.layoutDirection, .rightToLeft)
            Text("Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.")
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 18)
        .padding(.horizontal, 16)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func themeSection(_ heading: String, themes: [QuranAppTheme]) -> some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 9) {
            Text(heading)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

            QuranUniformGrid(items: themes, columns: 2, columnSpacing: 10, rowSpacing: 10) { edition in
                ThemeSwatchCard(
                    edition: edition,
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
                        .font(.system(size: 18, weight: .medium, design: .serif))
                        .foregroundStyle(edition == .system ? Color.gray : et.primaryInk)
                }
                .frame(height: 46)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(et.hairline, lineWidth: 0.7)
                )

                HStack(spacing: 4) {
                    Text(edition.title)
                        .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(at.primaryInk)
                        .lineLimit(1)
                    Spacer()
                    if isSelected {
                        QuranRoundedIcon(glyph: .checkMark, size: 12, strokeWidth: 2.2)
                            .foregroundStyle(at.accent)
                    }
                }
            }
            .padding(9)
            .background(at.elevatedSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? at.accent : at.hairline, lineWidth: isSelected ? 1.5 : 0.8)
            )
        }
        .quranElasticCardPress()
    }
}

// MARK: - 3. Reading Display & Typography Drawer ("AA" Sheet)

struct ReadingSettingsSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var modeNamespace

    var body: some View {
        let t = theme.tokens
        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: "tampilan bacaan",
                subtitle: "AA",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                previewCard

                VStack(alignment: .leading, spacing: 8) {
                    sectionLabel("mode baca")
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
                                    Text(mode == .ayahList ? "per ayat" : "mushaf halaman")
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
                    sliderRow(
                        title: "ukuran huruf arab",
                        valueText: "\(Int(store.arabicFontSize))",
                        value: $store.arabicFontSize,
                        range: 22...46,
                        step: 1
                    )
                    Divider().overlay(t.hairline)
                    sliderRow(
                        title: "jarak baris arab",
                        valueText: "\(Int(store.arabicLineSpacing))",
                        value: $store.arabicLineSpacing,
                        range: 8...28,
                        step: 1
                    )
                    Divider().overlay(t.hairline)
                    sliderRow(
                        title: "ukuran terjemahan",
                        valueText: String(format: "%.1f", store.translationFontSize),
                        value: $store.translationFontSize,
                        range: 12...20,
                        step: 0.5
                    )
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 18)

                VStack(alignment: .leading, spacing: 8) {
                    sectionLabel("jenis huruf arab")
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
                                        Text(choice.title)
                                            .font(.system(size: 13.5, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                        Text(choice.subtitle)
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                    Spacer()
                                    Text("الله")
                                        .font(choice.swiftUIFont(size: 20))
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
                        title: "tampilkan terjemahan",
                        subtitle: "terjemahan bahasa indonesia kemenag ri",
                        isOn: $store.showTranslation
                    )
                    Divider().overlay(t.hairline)
                    QuranToggleRow(
                        title: "tampilkan transliterasi latin",
                        subtitle: "bantu baca bagi yang masih belajar tajwid",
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
                            Text("tema: \(store.selectedTheme.title)")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                            Text("ketuk untuk pilih 18 tema nyaman di mata")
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
            .padding(.bottom, 12)
        }
    }

    private var previewCard: some View {
        let t = theme.tokens
        return VStack(alignment: .trailing, spacing: 10) {
            Text("ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ \u{FD3F}٢\u{FD3E}")
                .font(store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize))
                .lineSpacing(store.arabicLineSpacing)
                .foregroundStyle(t.primaryInk)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .rightToLeft)

            if store.showTransliteration {
                Text("Al-hamdu lillaahi rabbil 'aalamiin")
                    .font(.system(size: max(12, store.translationFontSize - 1), weight: .regular))
                    .italic()
                    .foregroundStyle(t.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if store.showTranslation {
                Text("Segala puji bagi Allah, Tuhan seluruh alam.")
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
            .font(.system(size: 11.5, weight: .semibold))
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

// MARK: - 4. Ayah Action Drawer (Play, Last Read, Bookmark, Note, Copy, Share Card)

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
        "\(target.ayah.arabic)\n\n“\(target.ayah.translation)”\n— QS. \(target.surah.name) : \(target.ayah.number)"
    }

    var body: some View {
        let t = theme.tokens
        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: target.surah.name,
                subtitle: "ayat \(target.ayah.number) · juz \(target.ayah.juz)",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .trailing, spacing: 8) {
                    Text(target.ayah.arabic + " " + target.ayah.ornateMarker)
                        .font(store.arabicFontChoice.swiftUIFont(size: 25))
                        .foregroundStyle(t.primaryInk)
                        .lineSpacing(12)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .environment(\.layoutDirection, .rightToLeft)

                    Text(target.ayah.translation)
                        .font(.system(size: 13))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(14)
                .quranEditorialSurface(cornerRadius: 16)

                HStack(spacing: 8) {
                    QuranPrimaryPill(title: "putar ayat", glyph: .playTriangle) {
                        QuranHaptics.light()
                        audio.play(surah: target.surah.number, ayah: target.ayah.number)
                        dismiss()
                    }
                    QuranSecondaryPill(
                        title: isBookmarked ? "ditandai" : "tandai",
                        glyph: isBookmarked ? .bookmarkFilled : .bookmarkRibbon,
                        isActive: isBookmarked
                    ) {
                        store.toggleBookmark(surah: target.surah.number, ayah: target.ayah.number)
                    }
                }

                VStack(spacing: 0) {
                    actionRow(
                        glyph: .mushafBook,
                        title: "simpan terakhir dibaca",
                        subtitle: "halaman \(target.ayah.page) · juz \(target.ayah.juz)"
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

                    Divider().overlay(t.hairline).padding(.leading, 48)

                    actionRow(
                        glyph: .notePen,
                        title: noteDraft.isEmpty ? "tulis catatan tadabbur" : "ubah catatan tadabbur",
                        subtitle: noteDraft.isEmpty ? "simpan refleksi pribadi di ayat ini" : noteDraft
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

                            QuranPrimaryPill(title: "simpan catatan", glyph: .checkMark) {
                                store.saveBookmarkNote(
                                    surah: target.surah.number,
                                    ayah: target.ayah.number,
                                    note: noteDraft
                                )
                                withAnimation(QuranLiquidSpring.sheetMorph) {
                                    showNoteEditor = false
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, 12)
                    }

                    Divider().overlay(t.hairline).padding(.leading, 48)

                    actionRow(
                        glyph: .copyStack,
                        title: "salin arab & terjemahan",
                        subtitle: "format rapi siap tempel"
                    ) {
                        UIPasteboard.general.string = shareText
                        QuranHaptics.success()
                        store.showToast("ayat disalin")
                        dismiss()
                    }

                    Divider().overlay(t.hairline).padding(.leading, 48)

                    actionRow(
                        glyph: .copyStack,
                        title: "salin teks arab saja",
                        subtitle: "rasm uthmani"
                    ) {
                        UIPasteboard.general.string = target.ayah.arabic
                        QuranHaptics.light()
                        store.showToast("teks arab disalin")
                        dismiss()
                    }

                    Divider().overlay(t.hairline).padding(.leading, 48)

                    if let shareImage {
                        ShareLink(
                            item: Image(uiImage: shareImage),
                            preview: SharePreview("QS. \(target.surah.name) : \(target.ayah.number)", image: Image(uiImage: shareImage))
                        ) {
                            actionRowLabel(
                                glyph: .shareUp,
                                title: "bagikan kartu ayat",
                                subtitle: "gambar rapi sesuai tema aktif"
                            )
                        }
                        .buttonStyle(.plain)
                    } else {
                        ShareLink(item: shareText) {
                            actionRowLabel(
                                glyph: .shareUp,
                                title: "bagikan teks ayat",
                                subtitle: "kirim ke whatsapp atau catatan"
                            )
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
                fontChoice: store.arabicFontChoice
            )
        }
    }

    private func actionRow(
        glyph: QuranGlyph,
        title: String,
        subtitle: String,
        action: @escaping () -> Void
    ) -> some View {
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
                .frame(width: 28, height: 28)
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

// MARK: - 5. Quick Jump Drawer (Surah / Ayat / Juz / Halaman 1-604)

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

    private var currentSurahObj: Surah? {
        repository.surah(selectedSurah)
    }

    var body: some View {
        let t = theme.tokens
        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(title: "lompat cepat", onClose: { dismiss() })
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                QuranSegmentedPillTrack {
                    ForEach(BrowseMode.allCases) { item in
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                mode = item
                            }
                        } label: {
                            Text(item.rawValue)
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
                        Picker("Ayat", selection: $selectedAyah) {
                            ForEach(1...maxAyah, id: \.self) { a in
                                Text("Ayat \(a)").tag(a)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(width: 112, height: 165)
                    }
                    .onChange(of: selectedSurah) { _, _ in
                        selectedAyah = 1
                    }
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
                    Picker("Halaman", selection: $selectedPage) {
                        ForEach(1...604, id: \.self) { p in
                            let sName = repository.pageData(p)?.primarySurahName ?? ""
                            Text("Halaman \(p) · \(sName)").tag(p)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(maxWidth: .infinity, maxHeight: 165)
                    .quranEditorialSurface(cornerRadius: 18)
                }

                HStack {
                    Spacer()
                    QuranPrimaryPill(title: "buka sekarang", glyph: .compassJump) {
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
                    store.openSurah(
                        firstSeg.surahNumber,
                        ayah: firstSeg.ayahs.first?.number,
                        page: selectedPage,
                        mode: .mushafPage
                    )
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
        let surah = audio.currentSurahNumber.flatMap { repository.surah($0) }
        let ayahNum = audio.currentAyahNumber ?? 1

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: "murattal",
                subtitle: audio.reciter.shortName,
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 18) {
                // Hero Surah Calligraphy Card
                VStack(spacing: 10) {
                    Text(surah?.arabicName ?? "القرآن")
                        .font(store.arabicFontChoice.swiftUIFont(size: 38))
                        .foregroundStyle(t.primaryInk)
                        .environment(\.layoutDirection, .rightToLeft)

                    Text(surah != nil ? "\(surah!.name) · Ayat \(ayahNum) dari \(surah!.ayahCount)" : "Pilih surah untuk diputar")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(t.primaryInk)

                    Text(audio.reciter.name)
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)

                    if let err = audio.errorText {
                        Text(err)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color.orange)
                            .multilineTextAlignment(.center)
                            .padding(.top, 2)
                    }

                    // Progress indicator across Surah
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

                    // Main Transport
                    HStack(spacing: 28) {
                        Button {
                            QuranHaptics.light()
                            audio.previousAyah()
                        } label: {
                            QuranRoundedIcon(glyph: .skipPrev, size: 22, strokeWidth: 1.9)
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 48, height: 48)
                                .background(t.insetSurface, in: Circle())
                        }
                        .quranLiquidPress(intensity: 1.12)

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
                                    .frame(width: 66, height: 66)
                                if audio.isBuffering {
                                    ProgressView()
                                        .tint(t.primaryButtonLabel)
                                } else {
                                    QuranRoundedIcon(glyph: audio.isPlaying ? .pauseBars : .playTriangle, size: 24)
                                        .foregroundStyle(t.primaryButtonLabel)
                                        .offset(x: audio.isPlaying ? 0 : 1.5)
                                }
                            }
                        }
                        .quranLiquidPress(intensity: 1.1)

                        Button {
                            QuranHaptics.light()
                            audio.nextAyah()
                        } label: {
                            QuranRoundedIcon(glyph: .skipNext, size: 22, strokeWidth: 1.9)
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 48, height: 48)
                                .background(t.insetSurface, in: Circle())
                        }
                        .quranLiquidPress(intensity: 1.12)
                    }
                    .padding(.top, 10)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .padding(.horizontal, 16)
                .quranEditorialSurface(cornerRadius: 22)

                // Quick Controls Strip (Repeat, Speed, Download)
                HStack(spacing: 8) {
                    QuranMicroPill(
                        title: audio.repeatMode.title,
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
                        HStack(spacing: 5) {
                            Text(String(format: "%.2gx", audio.playbackRate))
                                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        }
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 12.5)
                        .frame(height: 31)
                        .background(t.insetSurface, in: Capsule(style: .continuous))
                        .overlay(Capsule().strokeBorder(t.hairline, lineWidth: 0.8))
                    }

                    Spacer()

                    if let s = surah {
                        let cached = audio.isSurahCached(s)
                        let progress = audio.downloadedSurahProgress[s.number]
                        if let progress, progress < 1.0 {
                            Text("unduh \(Int(progress * 100))%")
                                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 12)
                                .frame(height: 31)
                                .background(t.insetSurface, in: Capsule())
                        } else {
                            QuranMicroPill(
                                title: cached ? "offline siap" : "unduh surah",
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

                // Sleep Timer
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("pengatur waktu tidur")
                            .font(.system(size: 11.5, weight: .semibold))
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
                                Text(opt.title)
                                    .font(.system(size: 12, weight: active ? .semibold : .medium))
                                    .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 34)
                                    .background(active ? t.primaryButtonFill : t.insetSurface, in: Capsule())
                            }
                            .quranLiquidPress()
                        }
                    }
                }

                // Reciter Picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("pilih qari")
                        .font(.system(size: 11.5, weight: .semibold))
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
                                        Text(qari.styleNote)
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
            .padding(.bottom, 14)
        }
    }
}
