import SwiftUI
import UIKit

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
    @State private var showMushafTranslation: Bool = false
    @State private var isMushafTranslationExpanded: Bool = false
    @State private var actionTarget: AyahActionTarget? = nil
    @State private var didInitializeRoute: Bool = false
    @State private var lastAyahTapDate: Date = .distantPast

    init(route: ReaderRoute) {
        self.route = route
        _currentSurahNumber = State(initialValue: route.surahNumber)
        _activeMushafPage = State(initialValue: route.initialPage ?? 1)
        _displayMode = State(initialValue: route.preferredMode ?? .ayahList)
    }

    private var surah: Surah? { repository.surah(currentSurahNumber) }

    private var currentPageData: MushafPageData? {
        repository.pageData(activeMushafPage)
    }

    private var mushafBottomInset: CGFloat {
        if showMushafTranslation {
            let panelH: CGFloat = isMushafTranslationExpanded ? 410 : 270
            return panelH + (audio.hasActiveTrack ? 68 : 16)
        }
        if audio.hasActiveTrack && showChrome {
            return 140
        }
        if showChrome {
            return 84
        }
        return 42
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        ZStack {
            QuranLiquidCanvas()

            if displayMode == .mushafPage {
                MushafPagedReaderView(
                    activePage: $activeMushafPage,
                    bottomContentPadding: mushafBottomInset,
                    onTapCanvas: handleCanvasTap,
                    onSelectAyah: { s, a in
                        lastAyahTapDate = Date()
                        QuranHaptics.light()
                        actionTarget = AyahActionTarget(surah: s, ayah: a)
                    }
                )
            } else if let surah {
                AyahListReaderView(
                    surah: surah,
                    targetAyahNumber: route.surahNumber == surah.number ? route.targetAyahNumber : nil,
                    onTapCanvas: handleCanvasTap,
                    onSelectAyah: { a in
                        lastAyahTapDate = Date()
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

            // Bottom Overlay Area: Mini Audio + Mushaf Bottom Translation Bar/Drawer
            VStack(spacing: 8) {
                Spacer()

                if audio.hasActiveTrack && (showChrome || showMushafTranslation) && !(showMushafTranslation && isMushafTranslationExpanded) {
                    MiniAudioPlayerBar()
                        .padding(.horizontal, 16)
                        .transition(QuranTransition.glassFloatBottom)
                }

                if displayMode == .mushafPage && showMushafTranslation, let pData = currentPageData {
                    MushafTranslationBottomDrawer(
                        pageData: pData,
                        isExpanded: $isMushafTranslationExpanded,
                        onSelectAyah: { s, a in
                            QuranHaptics.light()
                            actionTarget = AyahActionTarget(surah: s, ayah: a)
                        },
                        onClose: {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.drawerExit) {
                                showMushafTranslation = false
                                isMushafTranslationExpanded = false
                            }
                        }
                    )
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                    .transition(QuranTransition.glassFloatBottom)
                } else if displayMode == .mushafPage && showChrome {
                    mushafBottomBar(lang: lang, tokens: t)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                        .transition(QuranTransition.glassFloatBottom)
                } else if !showChrome {
                    Text(zenStatusLabel)
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.68))
                        .padding(.bottom, 10)
                        .allowsHitTesting(false)
                } else if displayMode == .ayahList && !audio.hasActiveTrack {
                    Color.clear.frame(height: 8).allowsHitTesting(false)
                }
            }
            .animation(QuranLiquidSpring.viscous, value: showMushafTranslation)
            .animation(QuranLiquidSpring.viscous, value: isMushafTranslationExpanded)
            .animation(QuranLiquidSpring.viscous, value: showChrome)
            .zIndex(16)
        }
        .onAppear {
            guard !didInitializeRoute else { return }
            didInitializeRoute = true
            if route.preferredMode == nil {
                displayMode = store.readerDisplayMode
            }
            if let explicitPage = route.initialPage {
                activeMushafPage = max(1, min(604, explicitPage))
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
            syncPageBeforeModeChange(to: newMode)
            withAnimation(QuranLiquidSpring.viscous) {
                displayMode = newMode
                if newMode != .mushafPage {
                    showMushafTranslation = false
                    isMushafTranslationExpanded = false
                }
            }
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
        }
    }

    private func syncPageBeforeModeChange(to nextMode: ReaderDisplayMode) {
        if nextMode == .mushafPage {
            if let last = store.lastRead, last.surahNumber == currentSurahNumber {
                activeMushafPage = max(1, min(604, last.page))
            } else if let s = repository.surah(currentSurahNumber) {
                activeMushafPage = s.startPage
            }
        }
    }

    private func mushafBottomBar(lang: AppLanguage, tokens t: QuranThemeTokens) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Text("\(L.page(lang)) \(activeMushafPage)")
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Text("/ 604")
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
            }
            .padding(.horizontal, 14)
            .frame(height: 38)
            .quranGlassCapsule()

            Spacer()

            Button {
                QuranHaptics.selection()
                withAnimation(QuranLiquidSpring.drawerPresent) {
                    showMushafTranslation = true
                    isMushafTranslationExpanded = false
                }
            } label: {
                HStack(spacing: 6) {
                    QuranRoundedIcon(glyph: .translateBubble, size: 13.5, weight: .medium)
                    Text(L.translationLabel(lang))
                        .font(.system(size: 12.5, weight: .semibold))
                }
                .foregroundStyle(t.primaryInk)
                .padding(.horizontal, 15)
                .frame(height: 38)
                .quranGlassCapsule()
            }
            .quranLiquidPress(intensity: 0.9)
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
                if displayMode == .mushafPage {
                    QuranHeaderGroupButton(
                        glyph: showMushafTranslation ? .translateBubbleFilled : .translateBubble,
                        isActive: showMushafTranslation,
                        accessibilityTitle: L.translationLabel(lang)
                    ) {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.drawerPresent) {
                            showMushafTranslation.toggle()
                            if !showMushafTranslation {
                                isMushafTranslationExpanded = false
                            }
                        }
                    }
                }

                QuranHeaderGroupButton(
                    glyph: displayMode == .ayahList ? .pagesMode : .listMode,
                    accessibilityTitle: L.readingMode(lang)
                ) {
                    QuranHaptics.selection()
                    let next: ReaderDisplayMode = (displayMode == .ayahList) ? .mushafPage : .ayahList
                    syncPageBeforeModeChange(to: next)
                    withAnimation(QuranLiquidSpring.viscous) {
                        displayMode = next
                        store.readerDisplayMode = next
                        if next != .mushafPage {
                            showMushafTranslation = false
                            isMushafTranslationExpanded = false
                        }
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
                        let startAyah = (displayMode == .mushafPage)
                            ? (currentPageData?.segments.first(where: { $0.surahNumber == currentSurahNumber })?.ayahs.first?.number ?? 1)
                            : (route.targetAyahNumber ?? 1)
                        audio.play(surah: currentSurahNumber, ayah: startAyah)
                    }
                }
            }
        }
    }

    private func handleCanvasTap() {
        // Never toggle chrome right after an inline verse tap fired via OpenURLAction.
        guard Date().timeIntervalSince(lastAyahTapDate) > 0.25 else { return }
        withAnimation(QuranLiquidSpring.viscous) { showChrome.toggle() }
    }
}

// MARK: - Mode 1: Vertical Reader (Balanced Row-by-Row or Continuous Flowing Arabic)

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
        let effectiveSpacing = store.arabicFontChoice.lineSpacingAdjustment(for: store.arabicLineSpacing)

        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    surahHeaderBanner
                        .padding(.top, 64)
                        .padding(.bottom, isContinuousFlow ? 8 : 10)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: onTapCanvas)

                    if isContinuousFlow {
                        LazyVStack(spacing: 20) {
                            ForEach(Array(pageGroups.enumerated()), id: \.element.id) { idx, group in
                                VStack(spacing: 14) {
                                    if idx > 0 {
                                        HStack(spacing: 12) {
                                            Rectangle().fill(t.hairline).frame(height: 0.75)
                                            Text("\(L.page(lang)) \(group.page) · Juz \(group.juz)")
                                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                                .foregroundStyle(t.secondaryInk.opacity(0.75))
                                                .fixedSize()
                                            Rectangle().fill(t.hairline).frame(height: 0.75)
                                        }
                                        .padding(.top, 2)
                                        .contentShape(Rectangle())
                                        .onTapGesture(perform: onTapCanvas)
                                    }

                                    QuranContinuousArabicFlow(
                                        surahNumber: surah.number,
                                        ayahs: group.ayahs,
                                        font: store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize),
                                        markerFont: store.arabicFontChoice.swiftUIFont(size: max(19, store.arabicFontSize - 3)),
                                        textColor: t.primaryInk,
                                        markerColor: t.softGold,
                                        bookmarkColor: t.accent,
                                        activeHighlightColor: t.accent.opacity(0.18),
                                        lineSpacing: effectiveSpacing,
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
                        .padding(.top, 12)
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(surah.ayahs.enumerated()), id: \.element.id) { idx, ayah in
                                let isAudioActive = (activeAyahInSurah == ayah.number)
                                let entry = store.entry(surah: surah.number, ayah: ayah.number)
                                let isLastRead = (store.lastRead?.surahNumber == surah.number && store.lastRead?.ayahNumber == ayah.number)

                                AyahRowView(
                                    ayah: ayah,
                                    language: store.language,
                                    isAudioActive: isAudioActive,
                                    isDark: isDark,
                                    entry: entry,
                                    isLastRead: isLastRead,
                                    effectiveArabicLineSpacing: effectiveSpacing
                                )
                                .id(ayah.number)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    onSelectAyah(ayah)
                                }
                                .contextMenu {
                                    Button {
                                        store.toggleBookmark(surah: surah.number, ayah: ayah.number)
                                    } label: {
                                        Label(
                                            entry?.isBookmarked == true ? L.bookmarked(lang) : L.bookmark(lang),
                                            systemImage: entry?.isBookmarked == true ? "bookmark.fill" : "bookmark"
                                        )
                                    }
                                    Button {
                                        audio.play(surah: surah.number, ayah: ayah.number)
                                    } label: {
                                        Label(L.playVerse(lang), systemImage: "play.fill")
                                    }
                                    Button {
                                        UIPasteboard.general.string = "\(ayah.arabic)\n\n“\(ayah.translation(for: lang))”\n— QS. \(surah.name) : \(ayah.number)"
                                        QuranHaptics.success()
                                        store.showToast(L.toastCopied(lang))
                                    } label: {
                                        Label(L.copyBoth(lang), systemImage: "doc.on.doc")
                                    }
                                }
                                .onAppear {
                                    if ayah.number == 1 || ayah.number % 5 == 0 {
                                        store.markRead(surahNumber: surah.number, ayahNumber: ayah.number, page: ayah.page, juz: ayah.juz)
                                    }
                                }

                                if idx < surah.ayahs.count - 1 {
                                    Divider()
                                        .overlay(t.hairline.opacity(0.75))
                                        .padding(.horizontal, 20)
                                }
                            }
                        }
                    }

                    surahFooterNavigation
                        .padding(.horizontal, 18)
                        .padding(.top, 26)
                        .padding(.bottom, audio.hasActiveTrack ? 116 : 52)
                }
                .frame(maxWidth: .infinity)
                .containerRelativeFrame(.horizontal)
            }
            .quranStatusBarScrollBlur()
            .onAppear {
                if let target = targetAyahNumber, target > 1, !didAutoScroll {
                    didAutoScroll = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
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
        return VStack(spacing: 8) {
            VStack(spacing: 5) {
                Text("سورة \(surah.arabicName)")
                    .font(store.arabicFontChoice.swiftUIFont(size: 33))
                    .foregroundStyle(t.primaryInk)
                    .environment(\.layoutDirection, .rightToLeft)

                Text(surah.name)
                    .font(.system(size: 16.5, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                Text(surah.shortMetaLine(for: lang))
                    .font(.system(size: 12))
                    .foregroundStyle(t.secondaryInk)
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
            .quranEditorialSurface(cornerRadius: 22)
            .padding(.horizontal, 18)

            if surah.showHeaderBismillah {
                Text(QuranRepository.bismillahArabic)
                    .font(store.arabicFontChoice.swiftUIFont(size: min(35, store.arabicFontSize + 1)))
                    .foregroundStyle(t.primaryInk)
                    .padding(.top, 10)
                    .padding(.bottom, 4)
                    .environment(\.layoutDirection, .rightToLeft)
            }

            Rectangle()
                .fill(t.hairline)
                .frame(width: 52, height: 0.9)
                .padding(.top, 2)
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
    let effectiveArabicLineSpacing: CGFloat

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

        VStack(alignment: .leading, spacing: 10) {
            // Top Meta Row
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

            // Physically RIGHT-aligned Arabic (font-compensated line spacing)
            QuranArabicText(
                text: ayah.arabic + "\u{00A0}" + ayah.ornateMarker,
                font: store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize),
                color: t.primaryInk,
                lineSpacing: effectiveArabicLineSpacing,
                textSelectable: false
            )

            // Translation & Transliteration tightly grouped beneath Arabic
            if store.showTransliteration || store.showTranslation {
                VStack(alignment: .leading, spacing: 5) {
                    if store.showTransliteration {
                        Text(ayah.transliteration)
                            .font(.system(size: max(12, store.translationFontSize - 1)))
                            .italic()
                            .foregroundStyle(t.accent.opacity(0.92))
                            .lineSpacing(3.5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if store.showTranslation {
                        Text(ayah.translation(for: language))
                            .font(.system(size: store.translationFontSize))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(4.2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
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
        .padding(.vertical, 15)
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

// MARK: - Mode 2: RTL Horizontal Mushaf Page Reader (Pages 1–604, Pure Arabic + Button-Triggered Bottom Translation!)

private struct MushafPagedReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @Binding var activePage: Int
    let bottomContentPadding: CGFloat
    let onTapCanvas: () -> Void
    let onSelectAyah: (Surah, Ayah) -> Void

    var body: some View {
        TabView(selection: $activePage) {
            ForEach(1...604, id: \.self) { pageNum in
                if let pData = repository.pageData(pageNum) {
                    MushafSinglePageView(
                        pageData: pData,
                        bottomContentPadding: bottomContentPadding,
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
    let bottomContentPadding: CGFloat
    let onTapCanvas: () -> Void
    let onSelectAyah: (Surah, Ayah) -> Void

    var body: some View {
        let t = theme.tokens
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let effectiveSpacing = store.arabicFontChoice.lineSpacingAdjustment(for: store.arabicLineSpacing)
        let pageArabSize = max(21, store.arabicFontSize - 3)

        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                // Running Mushaf Top Header (tap toggles chrome)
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
                .contentShape(Rectangle())
                .onTapGesture(perform: onTapCanvas)

                Rectangle().fill(t.hairline).frame(height: 0.75)

                // Pure Mushaf Arabic Frame (no translation clutter!)
                VStack(spacing: 16) {
                    ForEach(pageData.segments) { segment in
                        let segBookmarks = Set(store.bookmarks.filter { $0.surahNumber == segment.surahNumber && $0.isBookmarked }.map(\.ayahNumber))
                        let segHighlights = store.highlightWashColors(in: segment.surahNumber, isDark: isDark)
                        let activeInSeg = (audio.currentSurahNumber == segment.surahNumber) ? audio.currentAyahNumber : nil

                        VStack(spacing: 10) {
                            if segment.startsSurah {
                                VStack(spacing: 4) {
                                    Text("سورة \(segment.surahArabic)")
                                        .font(store.arabicFontChoice.swiftUIFont(size: 24))
                                        .foregroundStyle(t.primaryInk)
                                        .environment(\.layoutDirection, .rightToLeft)
                                    Text(segment.surahName)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(t.secondaryInk)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(t.insetSurface.opacity(0.62), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(t.hairline, lineWidth: 0.8))
                                .contentShape(Rectangle())
                                .onTapGesture(perform: onTapCanvas)
                            }

                            if segment.showBismillah {
                                Text(QuranRepository.bismillahArabic)
                                    .font(store.arabicFontChoice.swiftUIFont(size: max(21, store.arabicFontSize - 2)))
                                    .foregroundStyle(t.primaryInk)
                                    .multilineTextAlignment(.center)
                                    .environment(\.layoutDirection, .rightToLeft)
                                    .padding(.vertical, 2)
                                    .contentShape(Rectangle())
                                    .onTapGesture(perform: onTapCanvas)
                            }

                            QuranContinuousArabicFlow(
                                surahNumber: segment.surahNumber,
                                ayahs: segment.ayahs,
                                font: store.arabicFontChoice.swiftUIFont(size: pageArabSize),
                                markerFont: store.arabicFontChoice.swiftUIFont(size: max(18, pageArabSize - 3)),
                                textColor: t.primaryInk,
                                markerColor: t.softGold,
                                bookmarkColor: t.accent,
                                activeHighlightColor: t.accent.opacity(0.18),
                                lineSpacing: effectiveSpacing,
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
                    .padding(.top, 2)
                    .padding(.bottom, bottomContentPadding)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onTapCanvas)
            }
            .padding(.horizontal, 20)
            .environment(\.layoutDirection, .leftToRight)
        }
        .background {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture(perform: onTapCanvas)
        }
    }
}

// MARK: - Button-Triggered Bottom Translation Drawer for Mushaf Mode

private struct MushafTranslationBottomDrawer: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let pageData: MushafPageData
    @Binding var isExpanded: Bool
    let onSelectAyah: (Surah, Ayah) -> Void
    let onClose: () -> Void

    @State private var dragOffsetY: CGFloat = 0

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let targetHeight: CGFloat = isExpanded ? 390 : 246

        VStack(spacing: 0) {
            // Handle + Header
            VStack(spacing: 6) {
                Capsule()
                    .fill(t.secondaryInk.opacity(0.28))
                    .frame(width: 34, height: 4)
                    .padding(.top, 8)

                HStack(spacing: 8) {
                    HStack(spacing: 6) {
                        QuranRoundedIcon(glyph: .translateBubbleFilled, size: 13.5, weight: .medium)
                            .foregroundStyle(t.accent)
                        Text(L.translationLabel(lang))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text("· \(L.pageShort(lang)) \(pageData.page)")
                            .font(.system(size: 12, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }

                    Spacer()

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.sheetMorph) {
                            isExpanded.toggle()
                        }
                    } label: {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.up")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 28, height: 28)
                            .background(t.insetSurface, in: Circle())
                    }
                    .quranLiquidPress(intensity: 1.05)

                    Button(action: onClose) {
                        QuranRoundedIcon(glyph: .closeCross, size: 11.5, weight: .semibold)
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 28, height: 28)
                            .background(t.insetSurface, in: Circle())
                    }
                    .quranLiquidPress(intensity: 1.05)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 8)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 6)
                    .onChanged { value in
                        let dy = value.translation.height
                        if dy > 0 {
                            dragOffsetY = dy
                        } else {
                            dragOffsetY = dy * 0.25
                        }
                    }
                    .onEnded { value in
                        let dy = value.translation.height
                        let vy = value.predictedEndTranslation.height
                        withAnimation(QuranLiquidSpring.sheetMorph) {
                            dragOffsetY = 0
                            if dy > 78 || vy > 150 {
                                if isExpanded {
                                    isExpanded = false
                                } else {
                                    onClose()
                                }
                            } else if dy < -50 || vy < -120 {
                                isExpanded = true
                            }
                        }
                    }
            )

            Divider().overlay(t.hairline)

            // Scrollable Page Translations (auto-updates smoothly when user swipes pages!)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 10) {
                    if pageData.segments.isEmpty {
                        Text(L.mushafTranslationEmpty(lang))
                            .font(.system(size: 13))
                            .foregroundStyle(t.secondaryInk)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 24)
                    } else {
                        ForEach(pageData.segments) { segment in
                            if pageData.segments.count > 1 || segment.startsSurah {
                                Text(segment.surahName)
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .padding(.top, 4)
                            }

                            ForEach(segment.ayahs) { ayah in
                                Button {
                                    if let sObj = repository.surah(segment.surahNumber) {
                                        onSelectAyah(sObj, ayah)
                                    }
                                } label: {
                                    HStack(alignment: .top, spacing: 10) {
                                        Text("\(ayah.number)")
                                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(t.accent)
                                            .frame(minWidth: 24, height: 22)
                                            .padding(.horizontal, 4)
                                            .background(t.accent.opacity(0.11), in: Capsule())

                                        VStack(alignment: .leading, spacing: 3) {
                                            if store.showTransliteration {
                                                Text(ayah.transliteration)
                                                    .font(.system(size: max(11.5, store.translationFontSize - 1.5)))
                                                    .italic()
                                                    .foregroundStyle(t.accent.opacity(0.88))
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                            }
                                            Text(ayah.translation(for: lang))
                                                .font(.system(size: max(12.5, store.translationFontSize - 0.5)))
                                                .foregroundStyle(t.primaryInk.opacity(0.92))
                                                .lineSpacing(3.5)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .id(pageData.page)
                .transition(.opacity)
            }
            .animation(.easeInOut(duration: 0.22), value: pageData.page)
        }
        .frame(height: targetHeight)
        .background {
            let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
            ZStack {
                shape.fill(.ultraThinMaterial)
                shape.fill(t.elevatedSurface.opacity(isDark ? 0.72 : 0.84))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(t.strongHairline, lineWidth: 0.85)
        )
        .shadow(color: Color.black.opacity(isDark ? 0.34 : 0.12), radius: 22, x: 0, y: 10)
        .offset(y: max(-18, dragOffsetY))
    }
}
