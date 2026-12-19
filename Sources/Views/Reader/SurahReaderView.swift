import SwiftUI

struct SurahReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    let route: ReaderRoute

    @State private var currentSurahNumber: Int
    @State private var activeMushafPage: Int
    @State private var displayMode: ReaderDisplayMode
    @State private var showChrome: Bool = true
    @State private var showReadingSettings: Bool = false
    @State private var actionTarget: AyahActionTarget? = nil

    init(route: ReaderRoute) {
        self.route = route
        _currentSurahNumber = State(initialValue: route.surahNumber)
        _activeMushafPage = State(initialValue: route.initialPage ?? 1)
        _displayMode = State(initialValue: route.preferredMode ?? .ayahList)
    }

    private var surah: Surah? {
        repository.surah(currentSurahNumber)
    }

    var body: some View {
        let t = theme.tokens
        ZStack {
            QuranLiquidCanvas()

            if displayMode == .mushafPage {
                MushafPagedReaderView(
                    activePage: $activeMushafPage,
                    onTapCanvas: toggleChrome,
                    onSelectAyah: { s, a in
                        QuranHaptics.light()
                        actionTarget = AyahActionTarget(surah: s, ayah: a)
                    }
                )
            } else if let surah {
                AyahListReaderView(
                    surah: surah,
                    targetAyahNumber: route.surahNumber == surah.number ? route.targetAyahNumber : nil,
                    onTapCanvas: toggleChrome,
                    onSelectAyah: { a in
                        QuranHaptics.light()
                        actionTarget = AyahActionTarget(surah: surah, ayah: a)
                    },
                    onOpenSurah: { nextNum in
                        withAnimation(QuranLiquidSpring.viscous) {
                            currentSurahNumber = nextNum
                            if let s = repository.surah(nextNum) {
                                activeMushafPage = s.startPage
                            }
                        }
                    }
                )
            }

            // Floating Top Liquid Glass Chrome (hides cleanly in Zen Mode)
            if showChrome {
                VStack {
                    readerTopBar
                        .padding(.horizontal, 16)
                        .padding(.top, 6)
                    Spacer()
                }
                .transition(QuranTransition.glassFloatTop)
                .zIndex(15)
            }

            // Bottom Mini-Player or Page Scrubber Indicator
            if showChrome && audio.hasActiveTrack {
                VStack {
                    Spacer()
                    MiniAudioPlayerBar()
                        .padding(.horizontal, 16)
                        .padding(.bottom, 14)
                }
                .transition(QuranTransition.glassFloatBottom)
                .zIndex(15)
            } else if !showChrome {
                VStack {
                    Spacer()
                    Text(zenStatusLabel)
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.65))
                        .padding(.bottom, 8)
                        .allowsHitTesting(false)
                }
            }
        }
        .onAppear {
            if route.preferredMode == nil {
                displayMode = store.readerDisplayMode
            }
            if let explicitPage = route.initialPage {
                activeMushafPage = explicitPage
            } else if let s = repository.surah(route.surahNumber) {
                if let targetA = route.targetAyahNumber,
                   let aObj = repository.ayah(surah: s.number, ayah: targetA) {
                    activeMushafPage = aObj.page
                } else {
                    activeMushafPage = s.startPage
                }
            }
        }
        .onChange(of: store.readerDisplayMode) { _, newMode in
            withAnimation(QuranLiquidSpring.viscous) {
                displayMode = newMode
            }
        }
        .onChange(of: activeMushafPage) { _, pageNum in
            guard displayMode == .mushafPage,
                  let pData = repository.pageData(pageNum),
                  let seg = pData.segments.first,
                  let firstAyah = seg.ayahs.first else { return }
            currentSurahNumber = seg.surahNumber
            store.markRead(
                surahNumber: seg.surahNumber,
                ayahNumber: firstAyah.number,
                page: pageNum,
                juz: pData.juz
            )
        }
        .quranDrawer(isPresented: $showReadingSettings) {
            ReadingSettingsSheet()
                .environmentObject(store)
        }
        .quranDrawer(item: $actionTarget) { item in
            AyahActionSheet(target: item)
                .environmentObject(store)
                .environmentObject(audio)
        }
    }

    private var zenStatusLabel: String {
        if displayMode == .mushafPage {
            let pData = repository.pageData(activeMushafPage)
            return "\(pData?.primarySurahName ?? "") · juz \(pData?.juz ?? 1) · hal \(activeMushafPage)"
        }
        return "\(surah?.name ?? "") · hal \(surah?.startPage ?? 1)"
    }

    private var readerTopBar: some View {
        let t = theme.tokens
        let headerTitle: String = {
            if displayMode == .mushafPage {
                return repository.pageData(activeMushafPage)?.primarySurahName ?? (surah?.name ?? "Al-Qur'an")
            }
            return surah?.name ?? "Al-Qur'an"
        }()
        let headerSubtitle: String = {
            if displayMode == .mushafPage {
                let juz = repository.pageData(activeMushafPage)?.juz ?? 1
                return "juz \(juz) · hal \(activeMushafPage)"
            }
            return "juz \(surah?.startJuz ?? 1) · \(surah?.ayahCount ?? 0) ayat"
        }()
        let isPlayingHere = (audio.currentSurahNumber == currentSurahNumber && audio.isPlaying)

        return HStack(spacing: 8) {
            QuranHeaderOrb(glyph: .backArrow, accessibilityTitle: "kembali") {
                QuranHaptics.light()
                dismiss()
            }

            Button {
                QuranHaptics.selection()
                store.showQuickJumpSheet = true
            } label: {
                VStack(spacing: 1) {
                    Text(headerTitle)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                    Text(headerSubtitle)
                        .font(.system(size: 10.5, weight: .regular).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }
                .padding(.horizontal, 14)
                .frame(height: 38)
                .quranGlassCapsule()
            }
            .quranLiquidPress()

            Spacer(minLength: 2)

            QuranHeaderOrb(
                glyph: displayMode == .ayahList ? .pagesMode : .listMode,
                accessibilityTitle: "ganti mode baca"
            ) {
                QuranHaptics.selection()
                let next: ReaderDisplayMode = (displayMode == .ayahList) ? .mushafPage : .ayahList
                withAnimation(QuranLiquidSpring.viscous) {
                    displayMode = next
                    store.readerDisplayMode = next
                }
                store.showToast(next == .mushafPage ? "mode mushaf" : "mode ayat")
            }

            QuranHeaderOrb(glyph: .typeAa, accessibilityTitle: "pengaturan bacaan") {
                QuranHaptics.selection()
                showReadingSettings = true
            }

            QuranHeaderOrb(
                glyph: isPlayingHere ? .pauseBars : .playTriangle,
                isActive: isPlayingHere,
                accessibilityTitle: isPlayingHere ? "jeda murattal" : "putar murattal"
            ) {
                QuranHaptics.soft()
                if isPlayingHere {
                    audio.pause()
                } else {
                    let startAyah = route.targetAyahNumber ?? 1
                    audio.play(surah: currentSurahNumber, ayah: startAyah)
                }
            }
        }
    }

    private func toggleChrome() {
        withAnimation(QuranLiquidSpring.viscous) {
            showChrome.toggle()
        }
    }
}

// MARK: - Mode 1: Clean Vertical Ayah List Reader

private struct AyahListReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme

    let surah: Surah
    let targetAyahNumber: Int?
    let onTapCanvas: () -> Void
    let onSelectAyah: (Ayah) -> Void
    let onOpenSurah: (Int) -> Void

    @State private var didAutoScroll: Bool = false

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    surahHeaderBanner
                        .padding(.top, 60)
                        .padding(.bottom, 12)
                        .onTapGesture(perform: onTapCanvas)

                    LazyVStack(spacing: 0) {
                        ForEach(surah.ayahs) { ayah in
                            let isAudioActive = (audio.currentSurahNumber == surah.number && audio.currentAyahNumber == ayah.number)
                            let isBookmarked = store.isBookmarked(surah: surah.number, ayah: ayah.number)
                            let hasNote = !(store.bookmark(surah: surah.number, ayah: ayah.number)?.note.isEmpty ?? true)
                            let isLastRead = (store.lastRead?.surahNumber == surah.number && store.lastRead?.ayahNumber == ayah.number)

                            AyahRowView(
                                ayah: ayah,
                                isAudioActive: isAudioActive,
                                isBookmarked: isBookmarked,
                                hasNote: hasNote,
                                isLastRead: isLastRead
                            )
                            .id(ayah.number)
                            .contentShape(Rectangle())
                            .onTapGesture(count: 2) {
                                store.toggleBookmark(surah: surah.number, ayah: ayah.number)
                            }
                            .onTapGesture(count: 1) {
                                onSelectAyah(ayah)
                            }
                            .onAppear {
                                if ayah.number == 1 || ayah.number % 5 == 0 {
                                    store.markRead(
                                        surahNumber: surah.number,
                                        ayahNumber: ayah.number,
                                        page: ayah.page,
                                        juz: ayah.juz
                                    )
                                }
                            }

                            Divider()
                                .overlay(theme.tokens.hairline)
                                .padding(.horizontal, 20)
                        }
                    }

                    surahFooterNavigation
                        .padding(.horizontal, 18)
                        .padding(.top, 24)
                        .padding(.bottom, audio.hasActiveTrack ? 110 : 48)
                }
                .frame(maxWidth: .infinity)
                .containerRelativeFrame(.horizontal)
            }
            .quranStatusBarScrollBlur()
            .onAppear {
                if let target = targetAyahNumber, target > 1, !didAutoScroll {
                    didAutoScroll = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                        withAnimation(QuranLiquidSpring.viscous) {
                            proxy.scrollTo(target, anchor: .center)
                        }
                    }
                } else {
                    if let first = surah.ayahs.first {
                        store.markRead(
                            surahNumber: surah.number,
                            ayahNumber: first.number,
                            page: first.page,
                            juz: first.juz
                        )
                    }
                }
            }
            .onChange(of: audio.currentAyahNumber) { _, activeAyah in
                guard audio.currentSurahNumber == surah.number, let activeAyah else { return }
                withAnimation(QuranLiquidSpring.viscous) {
                    proxy.scrollTo(activeAyah, anchor: .center)
                }
            }
            .onChange(of: surah.number) { _, _ in
                withAnimation(QuranLiquidSpring.viscous) {
                    proxy.scrollTo(surah.ayahs.first?.number ?? 1, anchor: .top)
                }
            }
        }
    }

    private var surahHeaderBanner: some View {
        let t = theme.tokens
        return VStack(spacing: 10) {
            VStack(spacing: 6) {
                Text("سورة \(surah.arabicName)")
                    .font(store.arabicFontChoice.swiftUIFont(size: 34))
                    .foregroundStyle(t.primaryInk)
                    .environment(\.layoutDirection, .rightToLeft)

                Text(surah.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                Text("\(surah.meaning) · \(surah.revelation) · \(surah.ayahCount) ayat")
                    .font(.system(size: 12))
                    .foregroundStyle(t.secondaryInk)
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
            .quranEditorialSurface(cornerRadius: 22)
            .padding(.horizontal, 18)

            if surah.showHeaderBismillah {
                Text(QuranRepository.bismillahArabic)
                    .font(store.arabicFontChoice.swiftUIFont(size: min(36, store.arabicFontSize + 2)))
                    .foregroundStyle(t.primaryInk)
                    .padding(.top, 14)
                    .padding(.bottom, 6)
                    .environment(\.layoutDirection, .rightToLeft)
            }

            Rectangle()
                .fill(t.hairline)
                .frame(width: 56, height: 1)
                .padding(.top, 4)
        }
    }

    private var surahFooterNavigation: some View {
        HStack(spacing: 10) {
            if let prev = repository.previousSurah(before: surah.number) {
                QuranSecondaryPill(title: prev.name, glyph: .chevronLeft) {
                    QuranHaptics.light()
                    onOpenSurah(prev.number)
                }
            }
            Spacer()
            if let next = repository.nextSurah(after: surah.number) {
                QuranPrimaryPill(title: "\(next.name)", glyph: .chevronRight) {
                    QuranHaptics.light()
                    onOpenSurah(next.number)
                }
            }
        }
    }
}

private struct AyahRowView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme

    let ayah: Ayah
    let isAudioActive: Bool
    let isBookmarked: Bool
    let hasNote: Bool
    let isLastRead: Bool

    var body: some View {
        let t = theme.tokens

        VStack(alignment: .leading, spacing: 14) {
            // Subtle metadata bar (number + minimal indicators)
            HStack(spacing: 8) {
                Text("\(ayah.number)")
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(isAudioActive ? t.primaryButtonLabel : t.secondaryInk)
                    .padding(.horizontal, 9)
                    .frame(height: 22)
                    .background(
                        isAudioActive ? t.accent : t.insetSurface,
                        in: Capsule(style: .continuous)
                    )

                if ayah.isSajda {
                    Text(ayah.isObligatorySajda ? "sajdah wajib" : "sajdah")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(t.softGold)
                        .padding(.horizontal, 7.5)
                        .frame(height: 20)
                        .background(t.softGold.opacity(0.14), in: Capsule())
                }

                if isLastRead {
                    Text("terakhir")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 7.5)
                        .frame(height: 20)
                        .background(t.accent.opacity(0.12), in: Capsule())
                }

                Spacer()

                if hasNote {
                    QuranRoundedIcon(glyph: .notePen, size: 12.5, strokeWidth: 1.7)
                        .foregroundStyle(t.softGold)
                }

                if isBookmarked {
                    QuranRoundedIcon(glyph: .bookmarkFilled, size: 12.5)
                        .foregroundStyle(t.accent)
                }

                if isAudioActive {
                    AnimatedRecitationEqualizer(isPlaying: true, tint: t.accent)
                        .scaleEffect(0.75)
                }
            }

            // Authentic Uthmani Arabic text (RTL)
            Text(ayah.arabic + " " + ayah.ornateMarker)
                .font(store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize))
                .foregroundStyle(t.primaryInk)
                .lineSpacing(store.arabicLineSpacing)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .rightToLeft)
                .textSelection(.enabled)

            // Optional Latin Transliteration
            if store.showTransliteration {
                Text(ayah.transliteration)
                    .font(.system(size: max(12, store.translationFontSize - 1)))
                    .italic()
                    .foregroundStyle(t.accent.opacity(0.92))
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Optional Kemenag RI Indonesian Translation
            if store.showTranslation {
                Text(ayah.translation)
                    .font(.system(size: store.translationFontSize))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(5)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .background(isAudioActive ? t.accent.opacity(0.08) : Color.clear)
        .animation(QuranLiquidSpring.viscous, value: isAudioActive)
    }
}

// MARK: - Mode 2: Serene RTL Horizontal Mushaf Page Reader (Pages 1–604)

private struct MushafPagedReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme

    @Binding var activePage: Int
    let onTapCanvas: () -> Void
    let onSelectAyah: (Surah, Ayah) -> Void

    var body: some View {
        TabView(selection: $activePage) {
            ForEach(1...604, id: \.self) { pageNum in
                if let pData = repository.pageData(pageNum) {
                    MushafSinglePageView(
                        pageData: pData,
                        onTapCanvas: onTapCanvas,
                        onSelectAyah: onSelectAyah
                    )
                    .tag(pageNum)
                }
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .environment(\.layoutDirection, .rightToLeft)
        .ignoresSafeArea(edges: .bottom)
    }
}

private struct MushafSinglePageView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme

    let pageData: MushafPageData
    let onTapCanvas: () -> Void
    let onSelectAyah: (Surah, Ayah) -> Void

    var body: some View {
        let t = theme.tokens
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                // Delicate Printed-Mushaf Running Header
                HStack {
                    Text(pageData.primarySurahName)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                    Spacer()
                    Text("juz \(pageData.juz) · hizb \(pageData.hizb)")
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                }
                .padding(.top, 56)
                .padding(.horizontal, 4)

                Rectangle().fill(t.hairline).frame(height: 0.75)

                VStack(spacing: 18) {
                    ForEach(pageData.segments) { segment in
                        VStack(spacing: 12) {
                            if segment.startsSurah {
                                VStack(spacing: 6) {
                                    Text("سورة \(segment.surahArabic)")
                                        .font(store.arabicFontChoice.swiftUIFont(size: 25))
                                        .foregroundStyle(t.primaryInk)
                                        .environment(\.layoutDirection, .rightToLeft)
                                    Text(segment.surahName)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(t.secondaryInk)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(t.insetSurface.opacity(0.65), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(t.hairline, lineWidth: 0.8)
                                )
                            }

                            if segment.showBismillah {
                                Text(QuranRepository.bismillahArabic)
                                    .font(store.arabicFontChoice.swiftUIFont(size: max(22, store.arabicFontSize - 2)))
                                    .foregroundStyle(t.primaryInk)
                                    .multilineTextAlignment(.center)
                                    .environment(\.layoutDirection, .rightToLeft)
                            }

                            Text(joinedArabicParagraph(for: segment.ayahs))
                                .font(store.arabicFontChoice.swiftUIFont(size: max(22, store.arabicFontSize - 3)))
                                .foregroundStyle(t.primaryInk)
                                .lineSpacing(store.arabicLineSpacing)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .environment(\.layoutDirection, .rightToLeft)
                                .padding(.horizontal, 2)
                                .onTapGesture {
                                    onTapCanvas()
                                }
                                .contextMenu {
                                    if let surahObj = repository.surah(segment.surahNumber),
                                       let first = segment.ayahs.first {
                                        Button {
                                            onSelectAyah(surahObj, first)
                                        } label: {
                                            Label("aksi ayat \(first.number) (\(surahObj.name))", systemImage: "bookmark")
                                        }
                                    }
                                }
                        }
                    }
                }
                .padding(.vertical, 6)

                Rectangle().fill(t.hairline).frame(height: 0.75)

                Text("\(pageData.page)")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
                    .padding(.bottom, 32)
            }
            .padding(.horizontal, 20)
            .environment(\.layoutDirection, .leftToRight)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onTapCanvas)
    }

    private func joinedArabicParagraph(for ayahs: [Ayah]) -> String {
        ayahs.map { "\($0.arabic) \($0.ornateMarker)" }.joined(separator: " ")
    }
}
