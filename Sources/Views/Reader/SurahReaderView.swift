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
    @State private var visiblePageNumber: Int
    @State private var visibleJuzNumber: Int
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
        _visiblePageNumber = State(initialValue: route.initialPage ?? 1)
        _visibleJuzNumber = State(initialValue: 1)
        _displayMode = State(initialValue: route.preferredMode ?? .ayahList)
    }

    private var surah: Surah? { repository.surah(currentSurahNumber) }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        ZStack {
            QuranLiquidCanvas()

            if let surah {
                if displayMode == .mushafPage {
                    MushafSurahScrollReaderView(
                        surah: surah,
                        targetAyahNumber: route.surahNumber == surah.number ? route.targetAyahNumber : nil,
                        visiblePageNumber: $visiblePageNumber,
                        visibleJuzNumber: $visibleJuzNumber,
                        onTapCanvas: handleCanvasTap,
                        onSelectAyah: { a in
                            lastAyahTapDate = Date()
                            QuranHaptics.light()
                            actionTarget = AyahActionTarget(surah: surah, ayah: a)
                        },
                        onOpenSurah: switchToSurah
                    )
                } else {
                    AyahListReaderView(
                        surah: surah,
                        targetAyahNumber: route.surahNumber == surah.number ? route.targetAyahNumber : nil,
                        onTapCanvas: handleCanvasTap,
                        onSelectAyah: { a in
                            lastAyahTapDate = Date()
                            QuranHaptics.light()
                            actionTarget = AyahActionTarget(surah: surah, ayah: a)
                        },
                        onOpenSurah: switchToSurah
                    )
                }
            }

            // Floating Top Reader Bar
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

            // Bottom Floating Bar (Audio + Mushaf Translation Trigger, hugging iPhone bottom curve)
            if !showMushafTranslation {
                VStack(spacing: 8) {
                    Spacer()

                    if audio.hasActiveTrack && showChrome {
                        MiniAudioPlayerBar()
                            .padding(.horizontal, QuranDeviceMetrics.dockHorizontalMargin)
                            .transition(QuranTransition.glassFloatBottom)
                    }

                    if displayMode == .mushafPage && showChrome {
                        mushafBottomBar(lang: lang, tokens: t)
                            .padding(.horizontal, QuranDeviceMetrics.dockHorizontalMargin)
                            .transition(QuranTransition.glassFloatBottom)
                    } else if !showChrome {
                        Text(zenStatusLabel)
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk.opacity(0.68))
                            .allowsHitTesting(false)
                    }
                }
                .padding(.bottom, showChrome ? QuranDeviceMetrics.dockBottomMargin : max(10, QuranDeviceMetrics.dockBottomMargin - 8))
                .ignoresSafeArea(.container, edges: .bottom)
                .animation(QuranLiquidSpring.viscous, value: showChrome)
                .animation(QuranLiquidSpring.viscous, value: audio.hasActiveTrack)
                .zIndex(16)
            }

            // Dedicated Full-Screen Scrim + Tall Expandable Bottom Translation Drawer for Mushaf Mode
            if displayMode == .mushafPage && showMushafTranslation, let surah {
                MushafTranslationOverlay(
                    surah: surah,
                    focusAyahNumber: route.surahNumber == surah.number ? route.targetAyahNumber : nil,
                    isExpanded: $isMushafTranslationExpanded,
                    onSelectAyah: { a in
                        QuranHaptics.light()
                        actionTarget = AyahActionTarget(surah: surah, ayah: a)
                    },
                    onClose: {
                        QuranHaptics.light()
                        withAnimation(QuranLiquidSpring.drawerExit) {
                            showMushafTranslation = false
                            isMushafTranslationExpanded = false
                        }
                    }
                )
                .transition(.opacity)
                .zIndex(24)
            }
        }
        .onAppear {
            guard !didInitializeRoute else { return }
            didInitializeRoute = true
            if route.preferredMode == nil {
                displayMode = store.readerDisplayMode
            }
            if let s = repository.surah(route.surahNumber) {
                if let targetA = route.targetAyahNumber,
                   let aObj = repository.ayah(surah: s.number, ayah: targetA) {
                    visiblePageNumber = aObj.page
                    visibleJuzNumber = aObj.juz
                } else {
                    visiblePageNumber = route.initialPage ?? s.startPage
                    visibleJuzNumber = s.startJuz
                }
            }
        }
        .onChange(of: store.readerDisplayMode) { _, newMode in
            withAnimation(QuranLiquidSpring.viscous) {
                displayMode = newMode
                if newMode != .mushafPage {
                    showMushafTranslation = false
                    isMushafTranslationExpanded = false
                }
            }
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

    private func switchToSurah(_ nextNum: Int) {
        withAnimation(QuranLiquidSpring.viscous) {
            currentSurahNumber = nextNum
            if let s = repository.surah(nextNum) {
                visiblePageNumber = s.startPage
                visibleJuzNumber = s.startJuz
            }
        }
    }

    private func mushafBottomBar(lang: AppLanguage, tokens t: QuranThemeTokens) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Text("\(L.page(lang)) \(visiblePageNumber)")
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Text("· Juz \(visibleJuzNumber)")
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
            }
            .padding(.horizontal, 14)
            .frame(height: 40)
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
                .padding(.horizontal, 16)
                .frame(height: 40)
                .quranGlassCapsule(interactive: true)
            }
            .quranLiquidPress(intensity: 0.9)
        }
    }

    private var zenStatusLabel: String {
        let lang = store.language
        return "\(surah?.name ?? "") · Juz \(visibleJuzNumber) · \(L.page(lang)) \(visiblePageNumber)"
    }

    private var readerTopBar: some View {
        let t = theme.tokens
        let lang = store.language
        let headerTitle = surah?.name ?? "Al-Qur'an"
        let headerSubtitle: String = {
            if displayMode == .mushafPage {
                return "Juz \(visibleJuzNumber) · \(L.pageShort(lang)) \(visiblePageNumber)"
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
                .quranGlassCapsule(interactive: true)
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
                        audio.play(surah: currentSurahNumber, ayah: route.targetAyahNumber ?? 1)
                    }
                }
            }
        }
    }

    private func handleCanvasTap() {
        guard Date().timeIntervalSince(lastAyahTapDate) > 0.25 else { return }
        withAnimation(QuranLiquidSpring.viscous) { showChrome.toggle() }
    }
}

// MARK: - Shared Surah Page Grouping Helper

private struct SurahPageGroup: Identifiable {
    let page: Int
    let juz: Int
    let ayahs: [Ayah]
    var id: Int { page }
}

private func buildPageGroups(for surah: Surah) -> [SurahPageGroup] {
    var groups: [SurahPageGroup] = []
    var currentPage: Int? = nil
    var currentJuz: Int = surah.startJuz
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

// MARK: - Mode 1: Vertical Verse List Reader (Balanced Row-by-Row or Continuous Arabic)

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

    private var pageGroups: [SurahPageGroup] { buildPageGroups(for: surah) }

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
                    SurahHeroHeaderBanner(surah: surah)
                        .padding(.top, 60)
                        .padding(.bottom, isContinuousFlow ? 8 : 10)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: onTapCanvas)

                    if isContinuousFlow {
                        LazyVStack(spacing: 18) {
                            ForEach(Array(pageGroups.enumerated()), id: \.element.id) { idx, group in
                                VStack(spacing: 12) {
                                    if idx > 0 {
                                        pageDivider(page: group.page, juz: group.juz, tokens: t, lang: lang)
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
                        .padding(.top, 10)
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
                                .onTapGesture { onSelectAyah(ayah) }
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

                    SurahFooterNavigation(surahNumber: surah.number, onOpenSurah: onOpenSurah)
                        .padding(.horizontal, 18)
                        .padding(.top, 22)
                        .padding(.bottom, QuranDeviceMetrics.readerBottomPadding(hasAudio: audio.hasActiveTrack, hasMushafBar: false))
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

    private func pageDivider(page: Int, juz: Int, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 12) {
            Rectangle().fill(t.hairline).frame(height: 0.75)
            Text("\(L.page(lang)) \(page) · Juz \(juz)")
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .foregroundStyle(t.secondaryInk.opacity(0.75))
                .fixedSize()
            Rectangle().fill(t.hairline).frame(height: 0.75)
        }
        .padding(.top, 2)
    }
}

// MARK: - Mode 2: Per-Surah Vertical Mushaf Reader (Guaranteed Exact Surah, Flowing Downward!)

private struct MushafSurahScrollReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let surah: Surah
    let targetAyahNumber: Int?
    @Binding var visiblePageNumber: Int
    @Binding var visibleJuzNumber: Int
    let onTapCanvas: () -> Void
    let onSelectAyah: (Ayah) -> Void
    let onOpenSurah: (Int) -> Void

    @State private var didAutoScroll: Bool = false

    private var pageGroups: [SurahPageGroup] { buildPageGroups(for: surah) }

    private var bookmarkedNumbersInSurah: Set<Int> {
        Set(store.bookmarks.filter { $0.surahNumber == surah.number && $0.isBookmarked }.map(\.ayahNumber))
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let activeAyahInSurah = (audio.currentSurahNumber == surah.number) ? audio.currentAyahNumber : nil
        let highlightMap = store.highlightWashColors(in: surah.number, isDark: isDark)
        let effectiveSpacing = store.arabicFontChoice.lineSpacingAdjustment(for: store.arabicLineSpacing)

        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    SurahHeroHeaderBanner(surah: surah)
                        .padding(.top, 60)
                        .padding(.bottom, 12)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: onTapCanvas)

                    // Single Continuous Vertical Mushaf Text Sheet for This Surah
                    LazyVStack(spacing: 20) {
                        ForEach(Array(pageGroups.enumerated()), id: \.element.id) { idx, group in
                            VStack(spacing: 14) {
                                if idx > 0 {
                                    HStack(spacing: 12) {
                                        Rectangle().fill(t.hairline).frame(height: 0.75)
                                        Text("\(L.page(lang)) \(group.page) · Juz \(group.juz)")
                                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                                            .foregroundStyle(t.secondaryInk.opacity(0.78))
                                            .fixedSize()
                                        Rectangle().fill(t.hairline).frame(height: 0.75)
                                    }
                                    .padding(.top, 4)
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
                                    visiblePageNumber = group.page
                                    visibleJuzNumber = group.juz
                                    if let first = group.ayahs.first {
                                        store.markRead(surahNumber: surah.number, ayahNumber: first.number, page: group.page, juz: group.juz)
                                    }
                                }
                            }
                            .id("mushaf-page-\(group.page)")
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 10)
                    .padding(.bottom, 16)

                    // End-of-surah page marker + Prev / Next Surah pills
                    HStack(spacing: 12) {
                        Rectangle().fill(t.hairline).frame(height: 0.75)
                        Text("\(surah.name) · \(surah.ayahCount) \(L.verses(lang))")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk.opacity(0.75))
                            .fixedSize()
                        Rectangle().fill(t.hairline).frame(height: 0.75)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 4)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onTapCanvas)

                    SurahFooterNavigation(surahNumber: surah.number, onOpenSurah: onOpenSurah)
                        .padding(.horizontal, 18)
                        .padding(.top, 18)
                        .padding(.bottom, QuranDeviceMetrics.readerBottomPadding(hasAudio: audio.hasActiveTrack, hasMushafBar: true))
                }
                .frame(maxWidth: .infinity)
                .containerRelativeFrame(.horizontal)
            }
            .background {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onTapCanvas)
            }
            .quranStatusBarScrollBlur()
            .onAppear {
                visiblePageNumber = surah.startPage
                visibleJuzNumber = surah.startJuz
                if let target = targetAyahNumber, target > 1, !didAutoScroll,
                   let aObj = repository.ayah(surah: surah.number, ayah: target) {
                    didAutoScroll = true
                    visiblePageNumber = aObj.page
                    visibleJuzNumber = aObj.juz
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                        withAnimation(QuranLiquidSpring.viscous) {
                            proxy.scrollTo("mushaf-page-\(aObj.page)", anchor: .top)
                        }
                    }
                } else if let first = surah.ayahs.first {
                    store.markRead(surahNumber: surah.number, ayahNumber: first.number, page: first.page, juz: first.juz)
                }
            }
            .onChange(of: audio.currentAyahNumber) { _, activeAyah in
                guard audio.currentSurahNumber == surah.number,
                      let activeAyah,
                      let aObj = repository.ayah(surah: surah.number, ayah: activeAyah) else { return }
                withAnimation(QuranLiquidSpring.viscous) {
                    proxy.scrollTo("mushaf-page-\(aObj.page)", anchor: .center)
                }
            }
            .onChange(of: surah.number) { _, _ in
                if let first = pageGroups.first {
                    visiblePageNumber = first.page
                    visibleJuzNumber = first.juz
                    withAnimation(QuranLiquidSpring.viscous) {
                        proxy.scrollTo("mushaf-page-\(first.page)", anchor: .top)
                    }
                }
            }
        }
    }
}

// MARK: - Shared Surah Header Banner & Footer Navigation

private struct SurahHeroHeaderBanner: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    let surah: Surah

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        VStack(spacing: 8) {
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
}

private struct SurahFooterNavigation: View {
    @EnvironmentObject private var repository: QuranRepository
    let surahNumber: Int
    let onOpenSurah: (Int) -> Void

    var body: some View {
        HStack(spacing: 10) {
            if let prev = repository.previousSurah(before: surahNumber) {
                QuranSecondaryPill(title: prev.name, glyph: .chevronLeft) {
                    QuranHaptics.light()
                    onOpenSurah(prev.number)
                }
            }
            Spacer()
            if let next = repository.nextSurah(after: surahNumber) {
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

            QuranArabicText(
                text: ayah.arabic + "\u{00A0}" + ayah.ornateMarker,
                font: store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize),
                color: t.primaryInk,
                lineSpacing: effectiveArabicLineSpacing,
                textSelectable: false
            )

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

// MARK: - Tall Concentric Floating Translation Drawer for Mushaf Mode (Tap Outside Closes!)

private struct MushafTranslationOverlay: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let surah: Surah
    let focusAyahNumber: Int?
    @Binding var isExpanded: Bool
    let onSelectAyah: (Ayah) -> Void
    let onClose: () -> Void

    @State private var dragOffsetY: CGFloat = 0

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let outerGap = QuranDeviceMetrics.drawerOuterGap
        let cardRadius = QuranDeviceMetrics.drawerCornerRadius
        let cardShape = RoundedRectangle(cornerRadius: cardRadius, style: .continuous)

        GeometryReader { geo in
            let maxExpandedH = max(520, geo.size.height - QuranDeviceMetrics.topSafeInset - outerGap - 14)
            let collapsedH = min(maxExpandedH, max(300, floor(geo.size.height * 0.38)))
            let expandedH = min(maxExpandedH, max(600, floor(geo.size.height * 0.86)))
            let targetHeight = isExpanded ? expandedH : collapsedH

            ZStack(alignment: .bottom) {
                // Dimming scrim (visual only)
                Color.black
                    .opacity(isDark ? 0.44 : 0.22)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                // Reliable tap-outside catcher behind the drawer card
                Button(action: onClose) {
                    Color.clear
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .ignoresSafeArea()
                .accessibilityLabel("Dismiss translation")

                // Floating Concentric Glass Drawer
                VStack(spacing: 0) {
                    drawerHeader(tokens: t, lang: lang)

                    Divider().overlay(t.hairline)

                    ScrollViewReader { proxy in
                        ScrollView(showsIndicators: false) {
                            translationRows(tokens: t, lang: lang)
                                .padding(.horizontal, 16)
                                .padding(.top, 10)
                                .padding(.bottom, max(16, outerGap + 12))
                        }
                        .onAppear {
                            if let focus = focusAyahNumber, focus > 1 {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                                    proxy.scrollTo(focus, anchor: .top)
                                }
                            }
                        }
                    }
                }
                .frame(height: targetHeight)
                .frame(maxWidth: .infinity)
                .background {
                    ZStack {
                        cardShape.fill(.ultraThinMaterial)
                        cardShape.fill(t.elevatedSurface.opacity(isDark ? 0.74 : 0.86))
                        // Absorb taps on empty card area so only taps outside the card close the drawer.
                        Color.clear
                            .contentShape(cardShape)
                            .onTapGesture {}
                    }
                }
                .clipShape(cardShape)
                .contentShape(cardShape)
                .overlay(
                    cardShape.strokeBorder(
                        LinearGradient(
                            colors: [
                                isDark ? Color.white.opacity(0.32) : Color.white.opacity(0.90),
                                t.strongHairline
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.95
                    )
                )
                .shadow(color: Color.black.opacity(isDark ? 0.40 : 0.16), radius: 26, x: 0, y: 10)
                .padding(.horizontal, outerGap)
                .padding(.bottom, outerGap)
                .offset(y: max(-18, dragOffsetY))
                .transition(
                    .asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .move(edge: .bottom).combined(with: .opacity)
                    )
                )
            }
            .animation(QuranLiquidSpring.drawerPresent, value: isExpanded)
        }
        .ignoresSafeArea(.container)
    }

    private func drawerHeader(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(spacing: 6) {
            Capsule()
                .fill(t.secondaryInk.opacity(0.30))
                .frame(width: 36, height: 4)
                .padding(.top, 9)

            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    QuranRoundedIcon(glyph: .translateBubbleFilled, size: 13.5, weight: .medium)
                        .foregroundStyle(t.accent)
                    Text(L.translationLabel(lang))
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                    Text("· \(surah.name)")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.drawerPresent) {
                        isExpanded.toggle()
                    }
                } label: {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.up")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 30, height: 30)
                        .background(t.insetSurface, in: Circle())
                }
                .quranLiquidPress(intensity: 1.05)

                Button(action: onClose) {
                    QuranRoundedIcon(glyph: .closeCross, size: 11.5, weight: .semibold)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 30, height: 30)
                        .background(t.insetSurface, in: Circle())
                }
                .quranLiquidPress(intensity: 1.05)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 6)
                .onChanged { value in
                    let dy = value.translation.height
                    dragOffsetY = dy > 0 ? dy : dy * 0.25
                }
                .onEnded { value in
                    let dy = value.translation.height
                    let vy = value.predictedEndTranslation.height
                    withAnimation(QuranLiquidSpring.drawerPresent) {
                        dragOffsetY = 0
                        if dy > 90 || vy > 180 {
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
    }

    private func translationRows(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        LazyVStack(alignment: .leading, spacing: 10) {
            if surah.ayahs.isEmpty {
                Text(L.mushafTranslationEmpty(lang))
                    .font(.system(size: 13))
                    .foregroundStyle(t.secondaryInk)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 24)
            } else {
                ForEach(surah.ayahs) { ayah in
                    ayahRow(ayah, tokens: t, lang: lang)
                        .id(ayah.number)
                }
            }
        }
    }

    private func ayahRow(_ ayah: Ayah, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let verseNumberText = String(ayah.number)
        let transSize = max(13, store.translationFontSize)
        let translitSize = max(11.5, store.translationFontSize - 1.5)

        return Button {
            onSelectAyah(ayah)
        } label: {
            HStack(alignment: .top, spacing: 11) {
                Text(verseNumberText)
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.accent)
                    .padding(.horizontal, 6)
                    .frame(minWidth: 26)
                    .frame(height: 22)
                    .background(t.accent.opacity(0.12), in: Capsule())

                VStack(alignment: .leading, spacing: 3.5) {
                    if store.showTransliteration {
                        Text(ayah.transliteration)
                            .font(.system(size: translitSize))
                            .italic()
                            .foregroundStyle(t.accent.opacity(0.88))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Text(ayah.translation(for: lang))
                        .font(.system(size: transSize))
                        .foregroundStyle(t.primaryInk.opacity(0.92))
                        .lineSpacing(4.2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
