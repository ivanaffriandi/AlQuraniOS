import SwiftUI

struct SurahReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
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

    private var surah: Surah? { repository.surah(currentSurahNumber) }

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
                        .foregroundStyle(t.secondaryInk.opacity(0.68))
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
            withAnimation(QuranLiquidSpring.viscous) { displayMode = newMode }
        }
        .onChange(of: activeMushafPage) { _, pageNum in
            guard displayMode == .mushafPage,
                  let pData = repository.pageData(pageNum),
                  let seg = pData.segments.first,
                  let firstAyah = seg.ayahs.first else { return }
            currentSurahNumber = seg.surahNumber
            store.markRead(surahNumber: seg.surahNumber, ayahNumber: firstAyah.number, page: pageNum, juz: pData.juz)
        }
        .quranDrawer(isPresented: $showReadingSettings) {
            ReadingSettingsSheet()
                .environmentObject(store)
        }
        .quranDrawer(item: $actionTarget) { item in
            AyahActionSheet(target: item)
                .environmentObject(store)
                .environmentObject(audio)
                .environmentObject(tafsir)
        }
    }

    private var zenStatusLabel: String {
        let lang = store.language
        if displayMode == .mushafPage {
            let pData = repository.pageData(activeMushafPage)
            return "\(pData?.primarySurahName ?? "") · Juz \(pData?.juz ?? 1) · \(L.page(lang)) \(activeMushafPage)"
        }
        return "\(surah?.name ?? "") · \(L.page(lang)) \(surah?.startPage ?? 1)"
    }

    private var readerTopBar: some View {
        let t = theme.tokens
        let lang = store.language
        let headerTitle: String = {
            if displayMode == .mushafPage {
                return repository.pageData(activeMushafPage)?.primarySurahName ?? (surah?.name ?? "Al-Qur'an")
            }
            return surah?.name ?? "Al-Qur'an"
        }()
        let headerSubtitle: String = {
            if displayMode == .mushafPage {
                let juz = repository.pageData(activeMushafPage)?.juz ?? 1
                return "Juz \(juz) · \(L.pageShort(lang)) \(activeMushafPage)"
            }
            return "Juz \(surah?.startJuz ?? 1) · \(surah?.ayahCount ?? 0) \(L.verses(lang))"
        }()
        let isPlayingHere = (audio.currentSurahNumber == currentSurahNumber && audio.isPlaying)

        return HStack(spacing: 8) {
            QuranHeaderOrb(glyph: .backArrow, accessibilityTitle: "Back") {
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
                        .font(.system(size: 10.5).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }
                .padding(.horizontal, 14)
                .frame(height: 40)
                .quranGlassCapsule()
            }
            .quranLiquidPress(intensity: 0.9)

            Spacer(minLength: 2)

            QuranHeaderPillGroup {
                QuranHeaderGroupButton(
                    glyph: displayMode == .ayahList ? .pagesMode : .listMode,
                    accessibilityTitle: L.readingMode(lang)
                ) {
                    QuranHaptics.selection()
                    let next: ReaderDisplayMode = (displayMode == .ayahList) ? .mushafPage : .ayahList
                    withAnimation(QuranLiquidSpring.viscous) {
                        displayMode = next
                        store.readerDisplayMode = next
                    }
                    store.showToast(next == .mushafPage ? L.modeMushafToast(lang) : L.modeVerseToast(lang))
                }

                QuranHeaderGroupButton(glyph: .typeAa, accessibilityTitle: L.sheetDisplay(lang)) {
                    QuranHaptics.selection()
                    showReadingSettings = true
                }

                QuranHeaderGroupButton(
                    glyph: isPlayingHere ? .pauseBars : .playTriangle,
                    isActive: isPlayingHere,
                    iconSize: 14.5,
                    accessibilityTitle: L.playRecitation(lang)
                ) {
                    QuranHaptics.soft()
                    if isPlayingHere {
                        audio.pause()
                    } else {
                        audio.play(surah: currentSurahNumber, ayah: route.targetAyahNumber ?? 1)
                    }
                }
            }
        }
    }

    private func toggleChrome() {
        withAnimation(QuranLiquidSpring.viscous) { showChrome.toggle() }
    }
}

// MARK: - Mode 1: Vertical Reader (Row-by-Row with Translation, Continuous Mushaf Flow without!)

private struct SurahPageGroup: Identifiable {
    let page: Int
    let juz: Int
    let ayahs: [Ayah]
    var id: Int { page }
}

private struct AyahListReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let surah: Surah
    let targetAyahNumber: Int?
    let onTapCanvas: () -> Void
    let onSelectAyah: (Ayah) -> Void
    let onOpenSurah: (Int) -> Void

    @State private var didAutoScroll: Bool = false

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var isContinuousFlow: Bool {
        !store.showTranslation && !store.showTransliteration
    }

    private var pageGroups: [SurahPageGroup] {
        var groups: [SurahPageGroup] = []
        var currentPage: Int? = nil
        var currentJuz: Int = 1
        var buffer: [Ayah] = []

        func flush() {
            guard let cp = currentPage, !buffer.isEmpty else { return }
            groups.append(SurahPageGroup(page: cp, juz: currentJuz, ayahs: buffer))
            buffer.removeAll()
        }

        for ayah in surah.ayahs {
            if currentPage != ayah.page {
                flush()
                currentPage = ayah.page
                currentJuz = ayah.juz
            }
            buffer.append(ayah)
        }
        flush()
        return groups
    }

    private var bookmarkedNumbersInSurah: Set<Int> {
        Set(store.bookmarks.filter { $0.surahNumber == surah.number && $0.isBookmarked }.map(\.ayahNumber))
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let activeAyahInSurah = (audio.currentSurahNumber == surah.number) ? audio.currentAyahNumber : nil
        let highlightMap = store.highlightWashColors(in: surah.number, isDark: isDark)

        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    surahHeaderBanner
                        .padding(.top, 64)
                        .padding(.bottom, 12)
                        .onTapGesture(perform: onTapCanvas)

                    if isContinuousFlow {
                        // Pure Arabic reading: continuous flowing paragraphs with tappable inline ornate verse markers
                        LazyVStack(spacing: 22) {
                            ForEach(Array(pageGroups.enumerated()), id: \.element.id) { idx, group in
                                VStack(spacing: 16) {
                                    if idx > 0 {
                                        HStack(spacing: 12) {
                                            Rectangle().fill(t.hairline).frame(height: 0.75)
                                            Text("\(L.page(lang)) \(group.page) · Juz \(group.juz)")
                                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                                .foregroundStyle(t.secondaryInk.opacity(0.75))
                                                .fixedSize()
                                            Rectangle().fill(t.hairline).frame(height: 0.75)
                                        }
                                        .padding(.top, 4)
                                    }

                                    QuranContinuousArabicFlow(
                                        surahNumber: surah.number,
                                        ayahs: group.ayahs,
                                        font: store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize),
                                        markerFont: store.arabicFontChoice.swiftUIFont(size: max(20, store.arabicFontSize - 4)),
                                        textColor: t.primaryInk,
                                        markerColor: t.softGold,
                                        bookmarkColor: t.accent,
                                        activeHighlightColor: t.accent.opacity(0.18),
                                        lineSpacing: store.arabicLineSpacing,
                                        activeAyahNumber: activeAyahInSurah,
                                        bookmarkedAyahNumbers: bookmarkedNumbersInSurah,
                                        verseHighlightColors: highlightMap,
                                        onSelectAyah: onSelectAyah
                                    )
                                    .onAppear {
                                        if let first = group.ayahs.first {
                                            store.markRead(surahNumber: surah.number, ayahNumber: first.number, page: group.page, juz: group.juz)
                                        }
                                    }
                                }
                                .id("page-\(group.page)")
                            }
                        }
                        .padding(.horizontal, 22)
                        .padding(.top, 14)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: onTapCanvas)
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(surah.ayahs) { ayah in
                                let isAudioActive = (activeAyahInSurah == ayah.number)
                                let entry = store.entry(surah: surah.number, ayah: ayah.number)
                                let isLastRead = (store.lastRead?.surahNumber == surah.number && store.lastRead?.ayahNumber == ayah.number)

                                AyahRowView(
                                    ayah: ayah,
                                    language: store.language,
                                    isAudioActive: isAudioActive,
                                    isDark: isDark,
                                    entry: entry,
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
                                        store.markRead(surahNumber: surah.number, ayahNumber: ayah.number, page: ayah.page, juz: ayah.juz)
                                    }
                                }

                                Divider()
                                    .overlay(t.hairline)
                                    .padding(.horizontal, 20)
                            }
                        }
                    }

                    surahFooterNavigation
                        .padding(.horizontal, 18)
                        .padding(.top, 28)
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
                            if isContinuousFlow, let aObj = repository.ayah(surah: surah.number, ayah: target) {
                                proxy.scrollTo("page-\(aObj.page)", anchor: .top)
                            } else {
                                proxy.scrollTo(target, anchor: .center)
                            }
                        }
                    }
                } else if let first = surah.ayahs.first {
                    store.markRead(surahNumber: surah.number, ayahNumber: first.number, page: first.page, juz: first.juz)
                }
            }
            .onChange(of: audio.currentAyahNumber) { _, activeAyah in
                guard audio.currentSurahNumber == surah.number, let activeAyah else { return }
                withAnimation(QuranLiquidSpring.viscous) {
                    if isContinuousFlow, let aObj = repository.ayah(surah: surah.number, ayah: activeAyah) {
                        proxy.scrollTo("page-\(aObj.page)", anchor: .center)
                    } else {
                        proxy.scrollTo(activeAyah, anchor: .center)
                    }
                }
            }
            .onChange(of: surah.number) { _, _ in
                withAnimation(QuranLiquidSpring.viscous) {
                    if isContinuousFlow, let firstPage = pageGroups.first?.page {
                        proxy.scrollTo("page-\(firstPage)", anchor: .top)
                    } else {
                        proxy.scrollTo(surah.ayahs.first?.number ?? 1, anchor: .top)
                    }
                }
            }
        }
    }

    private var surahHeaderBanner: some View {
        let t = theme.tokens
        let lang = store.language
        return VStack(spacing: 10) {
            VStack(spacing: 6) {
                Text("سورة \(surah.arabicName)")
                    .font(store.arabicFontChoice.swiftUIFont(size: 34))
                    .foregroundStyle(t.primaryInk)
                    .environment(\.layoutDirection, .rightToLeft)

                Text(surah.name)
                    .font(.system(size: 16.5, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                Text(surah.shortMetaLine(for: lang))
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
                QuranPrimaryPill(title: next.name, glyph: .chevronRight) {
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
    let language: AppLanguage
    let isAudioActive: Bool
    let isDark: Bool
    let entry: QuranBookmark?
    let isLastRead: Bool

    var body: some View {
        let t = theme.tokens
        let highlight = entry?.highlight ?? .none
        let isBookmarked = entry?.isBookmarked == true
        let hasNote = entry?.hasNote == true
        let rowBG: Color = {
            if isAudioActive { return t.accent.opacity(0.10) }
            if highlight != .none { return highlight.washColor(isDark: isDark) }
            return Color.clear
        }()

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text("\(ayah.number)")
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(isAudioActive ? t.primaryButtonLabel : (highlight != .none ? highlight.swatchColor : t.secondaryInk))
                    .padding(.horizontal, 9)
                    .frame(height: 22)
                    .background(
                        isAudioActive ? t.accent : (highlight != .none ? highlight.swatchColor.opacity(0.16) : t.insetSurface),
                        in: Capsule(style: .continuous)
                    )

                if ayah.isSajda {
                    Text(ayah.isObligatorySajda ? L.sajdahObligatory(language) : L.sajdah(language))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(t.softGold)
                        .padding(.horizontal, 8)
                        .frame(height: 20)
                        .background(t.softGold.opacity(0.14), in: Capsule())
                }

                if isLastRead {
                    Text(L.lastMarker(language))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 8)
                        .frame(height: 20)
                        .background(t.accent.opacity(0.12), in: Capsule())
                }

                Spacer()

                if hasNote {
                    QuranRoundedIcon(glyph: .notePen, size: 12.5, weight: .medium)
                        .foregroundStyle(highlight != .none ? highlight.swatchColor : t.softGold)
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

            // Physically RIGHT-aligned Arabic via QuranArabicText (RTL .leading == right edge)
            QuranArabicText(
                text: ayah.arabic + " " + ayah.ornateMarker,
                font: store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize),
                color: t.primaryInk,
                lineSpacing: store.arabicLineSpacing,
                textSelectable: true
            )

            if store.showTransliteration {
                Text(ayah.transliteration)
                    .font(.system(size: max(12, store.translationFontSize - 1)))
                    .italic()
                    .foregroundStyle(t.accent.opacity(0.92))
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if store.showTranslation {
                Text(ayah.translation(for: language))
                    .font(.system(size: store.translationFontSize))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(5)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let noteText = entry?.note, hasNote {
                HStack(alignment: .top, spacing: 7) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(highlight != .none ? highlight.swatchColor : t.softGold)
                        .frame(width: 2.5)
                    Text(noteText)
                        .font(.system(size: 12))
                        .foregroundStyle(t.primaryInk.opacity(0.84))
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 10)
                .background((highlight != .none ? highlight.swatchColor : t.softGold).opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .background(rowBG)
        .overlay(alignment: .leading) {
            if highlight != .none {
                Rectangle()
                    .fill(highlight.swatchColor)
                    .frame(width: 3)
            }
        }
        .animation(QuranLiquidSpring.viscous, value: isAudioActive)
        .animation(QuranLiquidSpring.morph, value: highlight)
    }
}

// MARK: - Mode 2: RTL Horizontal Mushaf Page Reader (Pages 1–604, Right-Aligned Arabic)

private struct MushafPagedReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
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
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let pageData: MushafPageData
    let onTapCanvas: () -> Void
    let onSelectAyah: (Surah, Ayah) -> Void

    var body: some View {
        let t = theme.tokens
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                HStack {
                    Text(pageData.primarySurahName)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                    Spacer()
                    Text("Juz \(pageData.juz) · Hizb \(pageData.hizb)")
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                }
                .padding(.top, 60)
                .padding(.horizontal, 4)

                Rectangle().fill(t.hairline).frame(height: 0.75)

                VStack(spacing: 18) {
                    ForEach(pageData.segments) { segment in
                        let segBookmarks = Set(store.bookmarks.filter { $0.surahNumber == segment.surahNumber && $0.isBookmarked }.map(\.ayahNumber))
                        let segHighlights = store.highlightWashColors(in: segment.surahNumber, isDark: isDark)
                        let activeInSeg = (audio.currentSurahNumber == segment.surahNumber) ? audio.currentAyahNumber : nil
                        let pageArabSize = max(22, store.arabicFontSize - 3)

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
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(t.hairline, lineWidth: 0.8))
                            }

                            if segment.showBismillah {
                                Text(QuranRepository.bismillahArabic)
                                    .font(store.arabicFontChoice.swiftUIFont(size: max(22, store.arabicFontSize - 2)))
                                    .foregroundStyle(t.primaryInk)
                                    .multilineTextAlignment(.center)
                                    .environment(\.layoutDirection, .rightToLeft)
                            }

                            QuranContinuousArabicFlow(
                                surahNumber: segment.surahNumber,
                                ayahs: segment.ayahs,
                                font: store.arabicFontChoice.swiftUIFont(size: pageArabSize),
                                markerFont: store.arabicFontChoice.swiftUIFont(size: max(19, pageArabSize - 3)),
                                textColor: t.primaryInk,
                                markerColor: t.softGold,
                                bookmarkColor: t.accent,
                                activeHighlightColor: t.accent.opacity(0.18),
                                lineSpacing: store.arabicLineSpacing,
                                activeAyahNumber: activeInSeg,
                                bookmarkedAyahNumbers: segBookmarks,
                                verseHighlightColors: segHighlights,
                                onSelectAyah: { tapped in
                                    if let sObj = repository.surah(segment.surahNumber) {
                                        onSelectAyah(sObj, tapped)
                                    }
                                }
                            )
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
}
