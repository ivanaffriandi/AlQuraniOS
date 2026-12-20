import SwiftUI
import UIKit

// MARK: - Passive UIKit Touch Location Tracker (Captures Exact Tap Coordinates Without Blocking Links!)

private final class TouchLocationPassthroughView: UIView, UIGestureRecognizerDelegate {
    var onTouchGlobal: ((CGPoint) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if event?.type == .touches, let window {
            let globalPt = convert(point, to: window)
            onTouchGlobal?(globalPt)
        }
        // Return nil so SwiftUI Text/OpenURLAction/ScrollView receives 100% of touches untouched!
        return nil
    }
}

private struct ReaderTouchCoordinateObserver: UIViewRepresentable {
    let onTouch: (CGPoint) -> Void

    func makeUIView(context: Context) -> TouchLocationPassthroughView {
        let v = TouchLocationPassthroughView()
        v.onTouchGlobal = onTouch
        return v
    }

    func updateUIView(_ uiView: TouchLocationPassthroughView, context: Context) {
        uiView.onTouchGlobal = onTouch
    }
}

struct SurahReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    let route: ReaderRoute

    @State private var currentSurahNumber: Int
    @State private var visiblePageNumber: Int
    @State private var visibleJuzNumber: Int
    @State private var visibleAyahNumber: Int
    @State private var displayMode: ReaderDisplayMode
    @State private var showChrome: Bool = true
    @State private var showReadingSettings: Bool = false
    @State private var showMushafTranslation: Bool = false
    @State private var showSurahInfoSheet: Bool = false
    @State private var pendingJumpAyahNumber: Int? = nil
    @State private var actionTarget: AyahActionTarget? = nil
    @State private var tafsirTarget: TafsirSheetTarget? = nil
    @State private var activeTajwidInfo: TajwidTapInfo? = nil
    @State private var surahSlideForward: Bool = true
    @State private var didInitializeRoute: Bool = false
    @State private var lastInlineTapDate: Date = .distantPast
    @State private var lastTouchGlobalPoint: CGPoint = CGPoint(x: 196, y: 360)
    @State private var readerOpenedAt: Date = Date()
    @State private var lastReadCommitTask: Task<Void, Never>? = nil

    init(route: ReaderRoute) {
        self.route = route
        _currentSurahNumber = State(initialValue: route.surahNumber)
        _visiblePageNumber = State(initialValue: route.initialPage ?? 1)
        _visibleJuzNumber = State(initialValue: 1)
        _visibleAyahNumber = State(initialValue: route.targetAyahNumber ?? 1)
        _displayMode = State(initialValue: route.preferredMode ?? .ayahList)
    }

    private var surah: Surah? { repository.surah(currentSurahNumber) }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        ZStack {
            QuranLiquidCanvas(readingFocus: true)

            if let surah {
                let isPureTranslation = (displayMode == .translationOnly || !store.showArabic)
                Group {
                    if isPureTranslation {
                        MushafTranslationFlowReaderView(
                            surah: surah,
                            targetAyahNumber: route.surahNumber == surah.number ? route.targetAyahNumber : nil,
                            pendingJumpAyahNumber: $pendingJumpAyahNumber,
                            visiblePageNumber: $visiblePageNumber,
                            visibleJuzNumber: $visibleJuzNumber,
                            visibleAyahNumber: $visibleAyahNumber,
                            onTapCanvas: handleCanvasTap,
                            onOpenSurahInfo: {
                                lastInlineTapDate = Date()
                                QuranHaptics.selection()
                                showSurahInfoSheet = true
                            },
                            onSelectAyah: { a in
                                lastInlineTapDate = Date()
                                QuranHaptics.light()
                                actionTarget = AyahActionTarget(surah: surah, ayah: a)
                            },
                            onOpenSurah: switchToSurah
                        )
                    } else if displayMode == .mushafPage {
                        MushafSurahScrollReaderView(
                            surah: surah,
                            targetAyahNumber: route.surahNumber == surah.number ? route.targetAyahNumber : nil,
                            pendingJumpAyahNumber: $pendingJumpAyahNumber,
                            visiblePageNumber: $visiblePageNumber,
                            visibleJuzNumber: $visibleJuzNumber,
                            onTapCanvas: handleCanvasTap,
                            onOpenSurahInfo: {
                                lastInlineTapDate = Date()
                                QuranHaptics.selection()
                                showSurahInfoSheet = true
                            },
                            onSelectAyah: { a in
                                lastInlineTapDate = Date()
                                QuranHaptics.light()
                                actionTarget = AyahActionTarget(surah: surah, ayah: a)
                            },
                            onSelectTajwid: { a, rule, snippet in
                                handleTajwidTap(surah: surah, ayah: a, rule: rule, snippet: snippet)
                            },
                            onOpenSurah: switchToSurah
                        )
                    } else {
                        AyahListReaderView(
                            surah: surah,
                            forceTranslationOnly: false,
                            targetAyahNumber: route.surahNumber == surah.number ? route.targetAyahNumber : nil,
                            pendingJumpAyahNumber: $pendingJumpAyahNumber,
                            visibleAyahNumber: $visibleAyahNumber,
                            onTapCanvas: handleCanvasTap,
                            onOpenSurahInfo: {
                                lastInlineTapDate = Date()
                                QuranHaptics.selection()
                                showSurahInfoSheet = true
                            },
                            onSelectAyah: { a in
                                lastInlineTapDate = Date()
                                QuranHaptics.light()
                                actionTarget = AyahActionTarget(surah: surah, ayah: a)
                            },
                            onSelectTafsir: { a in
                                lastInlineTapDate = Date()
                                QuranHaptics.selection()
                                tafsirTarget = TafsirSheetTarget(surah: surah, initialAyahNumber: a.number)
                            },
                            onSelectTajwid: { a, rule, snippet in
                                handleTajwidTap(surah: surah, ayah: a, rule: rule, snippet: snippet)
                            },
                            onOpenSurah: switchToSurah
                        )
                    }
                }
                .id(surah.number)
                .transition(QuranTransition.surahSlide(forwardToNextOnLeft: surahSlideForward))
            }

            // Passive touch coordinate observer (returns nil from hitTest so scrolling & links stay 100% native)
            ReaderTouchCoordinateObserver { pt in
                lastTouchGlobalPoint = pt
            }
            .ignoresSafeArea()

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

            // Bottom Floating Bar (aligned to exact Home TabView baseline, right above the iPhone Home Indicator)
            if !showMushafTranslation {
                VStack(spacing: 8) {
                    Spacer()

                    if showChrome {
                        if audio.hasActiveTrack {
                            MiniAudioPlayerBar()
                                .padding(.horizontal, 18)
                                .transition(QuranTransition.glassFloatBottom)
                        }

                        if displayMode == .mushafPage && store.showArabic {
                            mushafBottomBar(lang: lang, tokens: t)
                                .padding(.horizontal, 18)
                                .transition(QuranTransition.glassFloatBottom)
                        }
                    } else {
                        Text(zenStatusLabel)
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk.opacity(0.68))
                            .allowsHitTesting(false)
                    }
                }
                .padding(.bottom, bottomBarOffsetFromEdge)
                .ignoresSafeArea(.container, edges: .bottom)
                .animation(QuranLiquidSpring.viscous, value: showChrome)
                .animation(QuranLiquidSpring.viscous, value: audio.hasActiveTrack)
                .zIndex(16)
            }

            // Contextual Tajwid Callout Bubble anchored right beside the tapped colored word!
            if let info = activeTajwidInfo {
                TajwidCalloutBubble(
                    info: info,
                    onOpenGuide: {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.dropletPop) {
                            activeTajwidInfo = nil
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                            store.showTajwidGuideSheet = true
                        }
                    },
                    onOpenVerse: {
                        QuranHaptics.light()
                        let sNum = info.surahNumber
                        let aNum = info.ayahNumber
                        withAnimation(QuranLiquidSpring.dropletPop) {
                            activeTajwidInfo = nil
                        }
                        if let sObj = repository.surah(sNum),
                           let aObj = repository.ayah(surah: sNum, ayah: aNum) {
                            actionTarget = AyahActionTarget(surah: sObj, ayah: aObj)
                        }
                    },
                    onDismiss: {
                        withAnimation(QuranLiquidSpring.dropletPop) {
                            activeTajwidInfo = nil
                        }
                    }
                )
                .zIndex(30)
            }
        }
        .onAppear {
            guard !didInitializeRoute else { return }
            didInitializeRoute = true
            readerOpenedAt = Date()
            if route.preferredMode == nil {
                displayMode = store.readerDisplayMode
            }
            if let s = repository.surah(route.surahNumber) {
                if let targetA = route.targetAyahNumber,
                   let aObj = repository.ayah(surah: s.number, ayah: targetA) {
                    visiblePageNumber = aObj.page
                    visibleJuzNumber = aObj.juz
                    visibleAyahNumber = aObj.number
                } else {
                    visiblePageNumber = route.initialPage ?? s.startPage
                    visibleJuzNumber = s.startJuz
                    visibleAyahNumber = 1
                }
            }
            scheduleSettledInitialReadCommit()
        }
        .onDisappear {
            lastReadCommitTask?.cancel()
            // If the reader stayed open meaningfully (>= 2.0s), persist the exact verse currently in view
            if Date().timeIntervalSince(readerOpenedAt) >= 2.0 {
                commitCurrentReadingSpotImmediately()
            }
        }
        .onChange(of: visibleAyahNumber) { _, nextAyah in
            guard Date().timeIntervalSince(readerOpenedAt) >= 0.95 else { return }
            scheduleDebouncedReadCommit(ayahNumber: nextAyah)
        }
        .onChange(of: visiblePageNumber) { _, nextPage in
            guard displayMode == .mushafPage,
                  Date().timeIntervalSince(readerOpenedAt) >= 0.95,
                  let s = surah,
                  let pageFirst = s.ayahs.first(where: { $0.page == nextPage }) else { return }
            visibleAyahNumber = pageFirst.number
            scheduleDebouncedReadCommit(ayahNumber: pageFirst.number)
        }
        .onChange(of: audio.currentAyahNumber) { _, activeAyah in
            guard audio.currentSurahNumber == currentSurahNumber,
                  let activeAyah,
                  let aObj = repository.ayah(surah: currentSurahNumber, ayah: activeAyah) else { return }
            visibleAyahNumber = activeAyah
            visiblePageNumber = aObj.page
            visibleJuzNumber = aObj.juz
            store.markRead(surahNumber: currentSurahNumber, ayahNumber: activeAyah, page: aObj.page, juz: aObj.juz)
        }
        .onChange(of: store.readerDisplayMode) { _, newMode in
            withAnimation(QuranLiquidSpring.viscous) {
                displayMode = newMode
                if newMode != .mushafPage {
                    showMushafTranslation = false
                }
            }
        }
        .quranDrawer(isPresented: $showReadingSettings) {
            ReadingSettingsSheet()
                .environmentObject(store)
        }
        .quranDrawer(isPresented: $showMushafTranslation) {
            if let surah {
                let pageStartAyah = surah.ayahs.first(where: { $0.page == visiblePageNumber })?.number
                    ?? (route.surahNumber == surah.number ? route.targetAyahNumber : nil)
                MushafTranslationSheet(
                    surah: surah,
                    focusAyahNumber: pageStartAyah,
                    onSelectAyah: { a in
                        QuranHaptics.light()
                        showMushafTranslation = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                            actionTarget = AyahActionTarget(surah: surah, ayah: a)
                        }
                    }
                )
                .environmentObject(store)
            }
        }
        .quranDrawer(item: $actionTarget) { item in
            AyahActionSheet(
                target: item,
                onOpenFullTafsir: {
                    tafsirTarget = TafsirSheetTarget(surah: item.surah, initialAyahNumber: item.ayah.number)
                }
            )
            .environmentObject(store)
            .environmentObject(audio)
            .environmentObject(tafsir)
        }
        .quranDrawer(item: $tafsirTarget) { item in
            TafsirReaderSheet(surah: item.surah, initialAyahNumber: item.initialAyahNumber)
                .environmentObject(store)
                .environmentObject(tafsir)
        }
        .quranDrawer(isPresented: $showSurahInfoSheet) {
            if let surah {
                SurahAsbabunNuzulSheet(
                    surah: surah,
                    onJumpToVerse: { ayahNum in
                        pendingJumpAyahNumber = ayahNum
                    }
                )
                .environmentObject(store)
            }
        }
    }

    // Matches the exact vertical resting position of the native iOS 26 / 27 floating TabView bar (~21pt on 34pt safe-area iPhones).
    private var bottomBarOffsetFromEdge: CGFloat {
        let raw = QuranDeviceMetrics.rawBottomInset
        if raw > 0 {
            return showChrome ? max(16, raw - 14) : max(12, raw - 18)
        }
        return showChrome ? 12 : 8
    }

    private func switchToSurah(_ nextNum: Int) {
        surahSlideForward = (nextNum > currentSurahNumber)
        activeTajwidInfo = nil
        readerOpenedAt = Date()
        withAnimation(QuranLiquidSpring.surahPush) {
            currentSurahNumber = nextNum
            visibleAyahNumber = 1
            if let s = repository.surah(nextNum) {
                visiblePageNumber = s.startPage
                visibleJuzNumber = s.startJuz
            }
        }
        scheduleSettledInitialReadCommit()
    }

    private func scheduleSettledInitialReadCommit() {
        lastReadCommitTask?.cancel()
        lastReadCommitTask = Task {
            try? await Task.sleep(nanoseconds: 1_900_000_000)
            guard !Task.isCancelled else { return }
            commitCurrentReadingSpotImmediately()
        }
    }

    private func scheduleDebouncedReadCommit(ayahNumber: Int) {
        let sNum = currentSurahNumber
        lastReadCommitTask?.cancel()
        lastReadCommitTask = Task {
            try? await Task.sleep(nanoseconds: 450_000_000)
            guard !Task.isCancelled, sNum == currentSurahNumber else { return }
            if let aObj = repository.ayah(surah: sNum, ayah: ayahNumber) {
                store.markRead(surahNumber: sNum, ayahNumber: aObj.number, page: aObj.page, juz: aObj.juz)
            }
        }
    }

    private func commitCurrentReadingSpotImmediately() {
        let sNum = currentSurahNumber
        let aNum = max(1, visibleAyahNumber)
        if let aObj = repository.ayah(surah: sNum, ayah: aNum) {
            store.markRead(surahNumber: sNum, ayahNumber: aObj.number, page: aObj.page, juz: aObj.juz)
        }
    }

    private func handleTajwidTap(surah: Surah, ayah: Ayah, rule: TajwidRule, snippet: String) {
        lastInlineTapDate = Date()
        QuranHaptics.selection()
        let anchor = lastTouchGlobalPoint
        withAnimation(QuranLiquidSpring.dropletPop) {
            activeTajwidInfo = TajwidTapInfo(
                rule: rule,
                snippet: snippet,
                surahNumber: surah.number,
                ayahNumber: ayah.number,
                anchorGlobal: anchor
            )
        }
    }

    private func mushafBottomBar(lang: AppLanguage, tokens t: QuranThemeTokens) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Text("\(L.page(lang)) \(visiblePageNumber)")
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                    .contentTransition(.numericText())
                Text("· Juz \(visibleJuzNumber)")
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
                    .contentTransition(.numericText())
            }
            .animation(QuranLiquidSpring.morph, value: visiblePageNumber)
            .padding(.horizontal, 15)
            .frame(height: 44)
            .quranGlassCapsule()

            Spacer()

            Button {
                QuranHaptics.selection()
                showMushafTranslation = true
            } label: {
                HStack(spacing: 6) {
                    QuranRoundedIcon(glyph: .translateBubble, size: 14, weight: .medium)
                    Text(L.translationLabel(lang))
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(t.primaryInk)
                .padding(.horizontal, 17)
                .frame(height: 44)
                .contentShape(Capsule(style: .continuous))
                .quranGlassCapsule(interactive: true)
            }
            .buttonStyle(.plain)
        }
    }

    private var zenStatusLabel: String {
        let lang = store.language
        let isPureTranslation = (displayMode == .translationOnly || !store.showArabic)
        let title = isPureTranslation ? (surah?.meaning(for: lang) ?? "") : (surah?.name ?? "")
        return "\(title) · Juz \(visibleJuzNumber) · \(L.page(lang)) \(visiblePageNumber)"
    }

    private var readerTopBar: some View {
        let t = theme.tokens
        let lang = store.language
        let isPureTranslation = (displayMode == .translationOnly || !store.showArabic)
        let headerTitle = isPureTranslation
            ? (surah?.meaning(for: lang) ?? "Al-Qur'an")
            : (surah?.name ?? "Al-Qur'an")
        let headerSubtitle: String = {
            if displayMode == .mushafPage || isPureTranslation {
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
                        .contentTransition(.numericText())
                }
                .padding(.horizontal, 13)
                .frame(height: 40)
                .contentShape(Capsule(style: .continuous))
                .quranGlassCapsule(interactive: true)
            }
            .buttonStyle(.plain)

            Spacer(minLength: 2)

            QuranHeaderPillGroup {
                QuranHeaderGroupButton(
                    glyph: {
                        switch displayMode.nextMode {
                        case .mushafPage: return .pagesMode
                        case .translationOnly: return .translateBubble
                        case .ayahList: return .listMode
                        }
                    }(),
                    width: 34,
                    accessibilityTitle: L.readingMode(lang)
                ) {
                    QuranHaptics.selection()
                    let next = displayMode.nextMode
                    withAnimation(QuranLiquidSpring.viscous) {
                        displayMode = next
                        store.readerDisplayMode = next
                        if next == .mushafPage || next == .ayahList {
                            if !store.showArabic { store.showArabic = true }
                        }
                        if next != .mushafPage {
                            showMushafTranslation = false
                        }
                    }
                    let toast: String = {
                        switch next {
                        case .mushafPage: return L.modeMushafToast(lang)
                        case .translationOnly: return L.modeTranslationToast(lang)
                        case .ayahList: return L.modeVerseToast(lang)
                        }
                    }()
                    store.showToast(toast)
                }

                Button {
                    guard let surah else { return }
                    QuranHaptics.selection()
                    let startAyah: Int = {
                        if displayMode == .mushafPage {
                            return surah.ayahs.first(where: { $0.page == visiblePageNumber })?.number ?? 1
                        }
                        return max(1, min(surah.ayahCount, visibleAyahNumber))
                    }()
                    tafsirTarget = TafsirSheetTarget(surah: surah, initialAyahNumber: startAyah)
                } label: {
                    Image(systemName: "text.book.closed")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 34, height: 40)
                        .contentShape(Rectangle())
                }
                .quranLiquidPress(intensity: 1.1)
                .accessibilityLabel(L.tafsirTitle(lang))

                QuranHeaderGroupButton(
                    glyph: .typeAa,
                    width: 34,
                    accessibilityTitle: L.sheetDisplay(lang)
                ) {
                    QuranHaptics.selection()
                    showReadingSettings = true
                }

                QuranHeaderGroupButton(
                    glyph: isPlayingHere ? .pauseBars : .playTriangle,
                    isActive: isPlayingHere,
                    width: 34,
                    iconSize: 14.5,
                    accessibilityTitle: L.playRecitation(lang)
                ) {
                    QuranHaptics.soft()
                    if isPlayingHere {
                        audio.pause()
                    } else {
                        let startAyah = displayMode == .mushafPage
                            ? (surah?.ayahs.first(where: { $0.page == visiblePageNumber })?.number ?? 1)
                            : max(1, visibleAyahNumber)
                        audio.play(surah: currentSurahNumber, ayah: startAyah)
                    }
                }
            }
        }
    }

    private func handleCanvasTap() {
        guard Date().timeIntervalSince(lastInlineTapDate) > 0.25 else { return }
        if activeTajwidInfo != nil {
            withAnimation(QuranLiquidSpring.dropletPop) { activeTajwidInfo = nil }
            return
        }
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

@MainActor
private enum SurahPageGroupCache {
    private static var storage: [Int: [SurahPageGroup]] = [:]

    static func groups(for surah: Surah) -> [SurahPageGroup] {
        if let cached = storage[surah.number] {
            return cached
        }
        let built = buildPageGroups(for: surah)
        storage[surah.number] = built
        return built
    }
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

// MARK: - Mode 1: Vertical Verse List Reader (Balanced Row-by-Row or Continuous Arabic with Tajwid!)

private struct AyahListReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let surah: Surah
    let forceTranslationOnly: Bool
    let targetAyahNumber: Int?
    @Binding var pendingJumpAyahNumber: Int?
    @Binding var visibleAyahNumber: Int
    let onTapCanvas: () -> Void
    let onOpenSurahInfo: () -> Void
    let onSelectAyah: (Ayah) -> Void
    let onSelectTafsir: (Ayah) -> Void
    let onSelectTajwid: (Ayah, TajwidRule, String) -> Void
    let onOpenSurah: (Int) -> Void

    @State private var didAutoScroll: Bool = false

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var isTranslationOnly: Bool {
        forceTranslationOnly || !store.showArabic
    }

    private var isContinuousFlow: Bool {
        !isTranslationOnly && !store.showTranslation && !store.showTransliteration
    }

    private var pageGroups: [SurahPageGroup] { SurahPageGroupCache.groups(for: surah) }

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
        let groups = pageGroups

        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    SurahHeroHeaderBanner(
                        surah: surah,
                        showArabicScript: !isTranslationOnly,
                        onOpenSurahInfo: onOpenSurahInfo,
                        onTapCanvas: onTapCanvas
                    )
                    .padding(.top, 58)
                    .padding(.bottom, isContinuousFlow ? 6 : 8)

                    if isContinuousFlow {
                        LazyVStack(spacing: 18) {
                            ForEach(Array(groups.enumerated()), id: \.element.id) { idx, group in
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
                                        isDark: isDark,
                                        showTajwid: store.showTajwid,
                                        onSelectAyah: onSelectAyah,
                                        onSelectTajwid: onSelectTajwid
                                    )
                                    .onAppear {
                                        if let first = group.ayahs.first {
                                            visibleAyahNumber = first.number
                                        }
                                    }
                                }
                                .id("page-\(group.page)")
                            }
                        }
                        .padding(.horizontal, 22)
                        .padding(.top, 10)
                    } else {
                        let arabicFont = store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize)
                        let wbwArabicFont = store.arabicFontChoice.swiftUIFont(size: max(22, store.arabicFontSize - 4))
                        let markerFont = store.arabicFontChoice.swiftUIFont(size: max(19, store.arabicFontSize - 3))
                        let transSize = store.translationFontSize
                        let showTrans = store.showTranslation
                        let showTranslit = store.showTransliteration
                        let showTajwid = store.showTajwid
                        let showWBW = store.showWordByWord && !isTranslationOnly
                        let lastReadAyah = (store.lastRead?.surahNumber == surah.number) ? store.lastRead?.ayahNumber : nil
                        let bookmarksByAyah: [Int: QuranBookmark] = Dictionary(
                            uniqueKeysWithValues: store.bookmarks
                                .filter { $0.surahNumber == surah.number }
                                .map { ($0.ayahNumber, $0) }
                        )

                        LazyVStack(spacing: 0) {
                            ForEach(Array(surah.ayahs.enumerated()), id: \.element.id) { idx, ayah in
                                let isAudioActive = (activeAyahInSurah == ayah.number)
                                let entry = bookmarksByAyah[ayah.number]
                                let isLastRead = (lastReadAyah == ayah.number)

                                AyahRowView(
                                    surahNumber: surah.number,
                                    ayah: ayah,
                                    language: lang,
                                    arabicFont: arabicFont,
                                    wbwArabicFont: wbwArabicFont,
                                    markerFont: markerFont,
                                    translationFontSize: transSize,
                                    showArabic: !isTranslationOnly,
                                    showWordByWord: showWBW,
                                    showTranslation: isTranslationOnly ? true : showTrans,
                                    showTransliteration: showTranslit,
                                    showTajwid: showTajwid,
                                    isAudioActive: isAudioActive,
                                    isDark: isDark,
                                    entry: entry,
                                    isLastRead: isLastRead,
                                    effectiveArabicLineSpacing: effectiveSpacing,
                                    onSelectAyah: { onSelectAyah(ayah) },
                                    onSelectTajwid: { rule, snippet in onSelectTajwid(ayah, rule, snippet) }
                                )
                                .id(ayah.number)
                                .contentShape(Rectangle())
                                .onTapGesture { onSelectAyah(ayah) }
                                .contextMenu {
                                    Button {
                                        onSelectTafsir(ayah)
                                    } label: {
                                        Label(L.tafsirTitle(lang), systemImage: "text.book.closed")
                                    }
                                    Button {
                                        store.toggleBookmark(surah: surah.number, ayah: ayah.number)
                                    } label: {
                                        Label(
                                            entry?.isBookmarked == true ? L.bookmarked(lang) : L.bookmark(lang),
                                            systemImage: entry?.isBookmarked == true ? "bookmark.fill" : "bookmark"
                                        )
                                    }
                                    Button {
                                        store.markRead(surahNumber: surah.number, ayahNumber: ayah.number, page: ayah.page, juz: ayah.juz, silent: false)
                                    } label: {
                                        Label(L.markLastRead(lang), systemImage: "bookmark.square")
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
                                    visibleAyahNumber = ayah.number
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
                        .padding(.bottom, audio.hasActiveTrack ? 76 : 18)
                }
                .frame(maxWidth: .infinity)
                .containerRelativeFrame(.horizontal)
            }
            .quranStatusBarScrollBlur()
            .task(id: "\(surah.number)-\(lang.rawValue)-\(store.showWordByWord)") {
                if store.showWordByWord && !isTranslationOnly {
                    await QuranWordByWordService.shared.ensureChapterLoaded(surah: surah.number, language: lang)
                }
            }
            .onAppear {
                if let target = targetAyahNumber, target > 1, !didAutoScroll {
                    didAutoScroll = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                        if isContinuousFlow, let aObj = repository.ayah(surah: surah.number, ayah: target) {
                            proxy.scrollTo("page-\(aObj.page)", anchor: .top)
                        } else {
                            proxy.scrollTo(target, anchor: .center)
                        }
                    }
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
            .onChange(of: pendingJumpAyahNumber) { _, targetAyah in
                guard let targetAyah else { return }
                pendingJumpAyahNumber = nil
                withAnimation(QuranLiquidSpring.viscous) {
                    if isContinuousFlow, let aObj = repository.ayah(surah: surah.number, ayah: targetAyah) {
                        proxy.scrollTo("page-\(aObj.page)", anchor: .top)
                    } else {
                        proxy.scrollTo(targetAyah, anchor: .center)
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

// MARK: - Mode 2: Per-Surah Vertical Mushaf Reader (Guaranteed Exact Surah, Tajwid Color-Coded!)

private struct MushafSurahScrollReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let surah: Surah
    let targetAyahNumber: Int?
    @Binding var pendingJumpAyahNumber: Int?
    @Binding var visiblePageNumber: Int
    @Binding var visibleJuzNumber: Int
    let onTapCanvas: () -> Void
    let onOpenSurahInfo: () -> Void
    let onSelectAyah: (Ayah) -> Void
    let onSelectTajwid: (Ayah, TajwidRule, String) -> Void
    let onOpenSurah: (Int) -> Void

    @State private var didAutoScroll: Bool = false

    private var pageGroups: [SurahPageGroup] { SurahPageGroupCache.groups(for: surah) }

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
        let groups = pageGroups

        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    SurahHeroHeaderBanner(
                        surah: surah,
                        showArabicScript: true,
                        onOpenSurahInfo: onOpenSurahInfo,
                        onTapCanvas: onTapCanvas
                    )
                    .padding(.top, 58)
                    .padding(.bottom, 10)

                    LazyVStack(spacing: 20) {
                        ForEach(Array(groups.enumerated()), id: \.element.id) { idx, group in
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
                                    isDark: isDark,
                                    showTajwid: store.showTajwid,
                                    onSelectAyah: onSelectAyah,
                                    onSelectTajwid: onSelectTajwid
                                )
                                .onAppear {
                                    visiblePageNumber = group.page
                                    visibleJuzNumber = group.juz
                                }
                            }
                            .id("mushaf-page-\(group.page)")
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 10)
                    .padding(.bottom, 16)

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
                        .padding(.bottom, audio.hasActiveTrack ? 112 : 62)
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
            .task(id: "\(surah.number)-\(lang.rawValue)-\(store.showWordByWord)") {
                if store.showWordByWord && !isTranslationOnly {
                    await QuranWordByWordService.shared.ensureChapterLoaded(surah: surah.number, language: lang)
                }
            }
            .onAppear {
                visiblePageNumber = surah.startPage
                visibleJuzNumber = surah.startJuz
                if let target = targetAyahNumber, target > 1, !didAutoScroll,
                   let aObj = repository.ayah(surah: surah.number, ayah: target) {
                    didAutoScroll = true
                    visiblePageNumber = aObj.page
                    visibleJuzNumber = aObj.juz
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                        proxy.scrollTo("mushaf-page-\(aObj.page)", anchor: .top)
                    }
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
            .onChange(of: pendingJumpAyahNumber) { _, targetAyah in
                guard let targetAyah,
                      let aObj = repository.ayah(surah: surah.number, ayah: targetAyah) else {
                    pendingJumpAyahNumber = nil
                    return
                }
                pendingJumpAyahNumber = nil
                visiblePageNumber = aObj.page
                visibleJuzNumber = aObj.juz
                withAnimation(QuranLiquidSpring.viscous) {
                    proxy.scrollTo("mushaf-page-\(aObj.page)", anchor: .top)
                }
            }
        }
    }
}

// MARK: - Mode 3: Continuous Mushaf-Style Full Translation Flow Reader (Pure Book Prose + Translated Surah Titles!)

private struct MushafTranslationFlowReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let surah: Surah
    let targetAyahNumber: Int?
    @Binding var pendingJumpAyahNumber: Int?
    @Binding var visiblePageNumber: Int
    @Binding var visibleJuzNumber: Int
    @Binding var visibleAyahNumber: Int
    let onTapCanvas: () -> Void
    let onOpenSurahInfo: () -> Void
    let onSelectAyah: (Ayah) -> Void
    let onOpenSurah: (Int) -> Void

    @State private var didAutoScroll: Bool = false

    private var pageGroups: [SurahPageGroup] { SurahPageGroupCache.groups(for: surah) }

    private var bookmarkedNumbersInSurah: Set<Int> {
        Set(store.bookmarks.filter { $0.surahNumber == surah.number && $0.isBookmarked }.map(\.ayahNumber))
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let activeAyahInSurah = (audio.currentSurahNumber == surah.number) ? audio.currentAyahNumber : nil
        let highlightMap = store.highlightWashColors(in: surah.number, isDark: isDark)
        let groups = pageGroups

        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    SurahHeroHeaderBanner(
                        surah: surah,
                        showArabicScript: false,
                        onOpenSurahInfo: onOpenSurahInfo,
                        onTapCanvas: onTapCanvas
                    )
                    .padding(.top, 58)
                    .padding(.bottom, 12)

                    LazyVStack(spacing: 22) {
                        ForEach(Array(groups.enumerated()), id: \.element.id) { idx, group in
                            VStack(alignment: .leading, spacing: 14) {
                                if idx > 0 {
                                    HStack(spacing: 12) {
                                        Rectangle().fill(t.hairline).frame(height: 0.75)
                                        Text("\(L.page(lang)) \(group.page) · Juz \(group.juz)")
                                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                                            .foregroundStyle(t.secondaryInk.opacity(0.78))
                                            .fixedSize()
                                        Rectangle().fill(t.hairline).frame(height: 0.75)
                                    }
                                    .padding(.top, 2)
                                    .contentShape(Rectangle())
                                    .onTapGesture(perform: onTapCanvas)
                                }

                                QuranContinuousTranslationFlow(
                                    surahNumber: surah.number,
                                    ayahs: group.ayahs,
                                    language: lang,
                                    fontSize: max(16.0, store.translationFontSize + 1.5),
                                    textColor: t.primaryInk.opacity(0.94),
                                    markerColor: t.softGold,
                                    bookmarkColor: t.accent,
                                    activeHighlightColor: t.accent.opacity(0.18),
                                    activeAyahNumber: activeAyahInSurah,
                                    bookmarkedAyahNumbers: bookmarkedNumbersInSurah,
                                    verseHighlightColors: highlightMap,
                                    onSelectAyah: onSelectAyah
                                )
                                .onAppear {
                                    visiblePageNumber = group.page
                                    visibleJuzNumber = group.juz
                                    if let first = group.ayahs.first {
                                        visibleAyahNumber = first.number
                                    }
                                }
                            }
                            .id("trans-page-\(group.page)")
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                    .padding(.bottom, 18)

                    HStack(spacing: 12) {
                        Rectangle().fill(t.hairline).frame(height: 0.75)
                        Text("\(surah.meaning(for: lang)) · \(surah.ayahCount) \(L.verses(lang))")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk.opacity(0.75))
                            .fixedSize()
                        Rectangle().fill(t.hairline).frame(height: 0.75)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 4)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onTapCanvas)

                    SurahFooterNavigation(
                        surahNumber: surah.number,
                        useTranslatedNames: true,
                        onOpenSurah: onOpenSurah
                    )
                    .padding(.horizontal, 18)
                    .padding(.top, 18)
                    .padding(.bottom, audio.hasActiveTrack ? 86 : 28)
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
                    visibleAyahNumber = aObj.number
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                        proxy.scrollTo("trans-page-\(aObj.page)", anchor: .top)
                    }
                }
            }
            .onChange(of: audio.currentAyahNumber) { _, activeAyah in
                guard audio.currentSurahNumber == surah.number,
                      let activeAyah,
                      let aObj = repository.ayah(surah: surah.number, ayah: activeAyah) else { return }
                withAnimation(QuranLiquidSpring.viscous) {
                    proxy.scrollTo("trans-page-\(aObj.page)", anchor: .center)
                }
            }
            .onChange(of: surah.number) { _, _ in
                if let first = pageGroups.first {
                    visiblePageNumber = first.page
                    visibleJuzNumber = first.juz
                    withAnimation(QuranLiquidSpring.viscous) {
                        proxy.scrollTo("trans-page-\(first.page)", anchor: .top)
                    }
                }
            }
            .onChange(of: pendingJumpAyahNumber) { _, targetAyah in
                guard let targetAyah,
                      let aObj = repository.ayah(surah: surah.number, ayah: targetAyah) else {
                    pendingJumpAyahNumber = nil
                    return
                }
                pendingJumpAyahNumber = nil
                visiblePageNumber = aObj.page
                visibleJuzNumber = aObj.juz
                visibleAyahNumber = aObj.number
                withAnimation(QuranLiquidSpring.viscous) {
                    proxy.scrollTo("trans-page-\(aObj.page)", anchor: .top)
                }
            }
        }
    }
}

private struct QuranContinuousTranslationFlow: View {
    let surahNumber: Int
    let ayahs: [Ayah]
    let language: AppLanguage
    let fontSize: Double
    let textColor: Color
    let markerColor: Color
    let bookmarkColor: Color
    let activeHighlightColor: Color
    let activeAyahNumber: Int?
    let bookmarkedAyahNumbers: Set<Int>
    let verseHighlightColors: [Int: Color]
    let onSelectAyah: (Ayah) -> Void

    private var ayahsByNumber: [Int: Ayah] {
        Dictionary(uniqueKeysWithValues: ayahs.map { ($0.number, $0) })
    }

    private var composedFlow: AttributedString {
        var out = AttributedString()
        let bodyFont = Font.system(size: fontSize, weight: .regular)
        let markerFont = Font.system(size: max(12.5, fontSize - 3.0), weight: .semibold).monospacedDigit()

        for (idx, ayah) in ayahs.enumerated() {
            let isAudioActive = (activeAyahNumber == ayah.number)
            let isMarked = bookmarkedAyahNumbers.contains(ayah.number)
            let customWash = verseHighlightColors[ayah.number]
            let bg: Color? = isAudioActive ? activeHighlightColor : customWash
            let linkURL = URL(string: "alquran://ayah/\(surahNumber)/\(ayah.number)")

            var prose = AttributedString(ayah.translation(for: language))
            prose.font = bodyFont
            prose.foregroundColor = textColor
            prose.underlineStyle = nil
            if let bg { prose.backgroundColor = bg }
            if let linkURL { prose.link = linkURL }
            out.append(prose)

            var marker = AttributedString("  ﴿\(ayah.number)﴾")
            marker.font = markerFont
            marker.foregroundColor = isMarked ? bookmarkColor : markerColor
            marker.underlineStyle = nil
            if let bg { marker.backgroundColor = bg }
            if let linkURL { marker.link = linkURL }
            out.append(marker)

            if idx < ayahs.count - 1 {
                var sep = AttributedString("   ")
                sep.font = bodyFont
                out.append(sep)
            }
        }
        return out
    }

    var body: some View {
        Text(composedFlow)
            .lineSpacing(7.5)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.openURL, OpenURLAction { url in
                if url.scheme == "alquran",
                   url.host == "ayah",
                   let lastComp = url.pathComponents.last,
                   let aNum = Int(lastComp),
                   let matched = ayahsByNumber[aNum] {
                    onSelectAyah(matched)
                    return .handled
                }
                return .discarded
            })
    }
}

// MARK: - Shared Surah Header Banner & Footer Navigation

private struct SurahHeroHeaderBanner: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    let surah: Surah
    var showArabicScript: Bool = true
    let onOpenSurahInfo: () -> Void
    let onTapCanvas: () -> Void

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let primaryTitle = showArabicScript ? surah.name : surah.meaning(for: lang)
        let secondaryTitle = showArabicScript ? surah.meaning(for: lang) : surah.name

        VStack(spacing: 10) {
            Button(action: onOpenSurahInfo) {
                VStack(alignment: .leading, spacing: 10) {
                    // Top Row: Number Badge + Primary Title (Translated Name in Full Translation Mode!) + Crisp Arabic Name
                    HStack(alignment: .center, spacing: 11) {
                        Text("\(surah.number)")
                            .font(.system(size: 12, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .frame(width: 32, height: 32)
                            .background(t.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(primaryTitle)
                                .font(.system(size: 17, weight: .semibold))
                                .tracking(-0.25)
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)

                            Text(secondaryTitle)
                                .font(.system(size: 12.5))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 8)

                        if showArabicScript {
                            Text(surah.arabicName)
                                .font(store.arabicFontChoice.swiftUIFont(size: 25))
                                .foregroundStyle(t.primaryInk)
                                .fixedSize(horizontal: true, vertical: false)
                                .environment(\.layoutDirection, .rightToLeft)
                        }
                    }

                    Divider().overlay(t.hairline.opacity(0.75))

                    // Bottom Metadata Strip: Revelation & Verses on Left · Full Unclipped Asbabun Nuzul Link on Right
                    HStack(spacing: 8) {
                        Text("\(surah.revelationLabel(for: lang)) · \(surah.ayahCount) \(L.verses(lang)) · Juz \(surah.startJuz)")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)

                        Spacer(minLength: 8)

                        HStack(spacing: 3.5) {
                            Text("Asbabun Nuzul")
                                .font(.system(size: 11.5, weight: .semibold))
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9.5, weight: .bold))
                        }
                        .foregroundStyle(t.accent)
                        .fixedSize()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .quranEditorialSurface(cornerRadius: 18)
            }
            .quranElasticCardPress()
            .padding(.horizontal, 18)

            if surah.showHeaderBismillah {
                if showArabicScript {
                    Text(QuranRepository.bismillahArabic)
                        .font(store.arabicFontChoice.swiftUIFont(size: min(31, store.arabicFontSize)))
                        .foregroundStyle(t.primaryInk.opacity(0.95))
                        .padding(.top, 6)
                        .padding(.bottom, 2)
                        .environment(\.layoutDirection, .rightToLeft)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: onTapCanvas)
                } else {
                    Text(L.startBismillahTranslated(lang))
                        .font(.system(size: max(13.5, store.translationFontSize - 0.5), weight: .regular))
                        .italic()
                        .foregroundStyle(t.secondaryInk)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                        .padding(.top, 4)
                        .padding(.bottom, 2)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: onTapCanvas)
                }
            }
        }
    }
}

private struct SurahFooterNavigation: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    let surahNumber: Int
    var useTranslatedNames: Bool = false
    let onOpenSurah: (Int) -> Void

    var body: some View {
        let next = repository.nextSurah(after: surahNumber)
        let prev = repository.previousSurah(before: surahNumber)

        HStack(spacing: 12) {
            // RTL Quran flow: NEXT surah on the LEFT (clean single-line pill)
            if let next {
                simpleNavButton(surah: next, isLeadingNext: true)
            } else {
                Spacer(minLength: 0)
            }

            Spacer(minLength: 8)

            // RTL Quran flow: PREVIOUS surah on the RIGHT (clean single-line pill)
            if let prev {
                simpleNavButton(surah: prev, isLeadingNext: false)
            } else {
                Spacer(minLength: 0)
            }
        }
    }

    private func simpleNavButton(surah: Surah, isLeadingNext: Bool) -> some View {
        let t = theme.tokens
        let labelText = useTranslatedNames ? surah.meaning(for: store.language) : surah.name
        return Button {
            QuranHaptics.light()
            onOpenSurah(surah.number)
        } label: {
            HStack(spacing: 7) {
                if isLeadingNext {
                    QuranRoundedIcon(glyph: .chevronLeft, size: 12, strokeWidth: 2.0)
                        .foregroundStyle(t.accent)
                }

                Text(labelText)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                if !isLeadingNext {
                    QuranRoundedIcon(glyph: .chevronRight, size: 12, strokeWidth: 2.0)
                        .foregroundStyle(t.secondaryInk)
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 42)
            .contentShape(Capsule(style: .continuous))
            .quranGlassCapsule(interactive: true)
        }
        .buttonStyle(.plain)
    }
}

private struct AyahRowView: View {
    @Environment(\.quranTheme) private var theme

    let surahNumber: Int
    let ayah: Ayah
    let language: AppLanguage
    let arabicFont: Font
    let wbwArabicFont: Font
    let markerFont: Font
    let translationFontSize: Double
    let showArabic: Bool
    let showWordByWord: Bool
    let showTranslation: Bool
    let showTransliteration: Bool
    let showTajwid: Bool
    let isAudioActive: Bool
    let isDark: Bool
    let entry: QuranBookmark?
    let isLastRead: Bool
    let effectiveArabicLineSpacing: CGFloat
    let onSelectAyah: () -> Void
    let onSelectTajwid: (TajwidRule, String) -> Void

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

        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("\(surahNumber):\(ayah.number)")
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(isAudioActive ? t.primaryButtonLabel : (highlight != .none ? highlight.swatchColor : t.secondaryInk))
                    .padding(.horizontal, 9.5)
                    .frame(height: 23)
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
                    Image(systemName: "pencil.line")
                        .font(.system(size: 12, weight: .semibold))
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

                Image(systemName: "ellipsis")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.secondaryInk.opacity(0.42))
                    .padding(.leading, 2)
            }

            if showArabic {
                if showWordByWord {
                    QuranWordByWordAyahView(
                        surahNumber: surahNumber,
                        ayah: ayah,
                        language: language,
                        arabicFont: wbwArabicFont,
                        isDark: isDark,
                        showTajwid: showTajwid,
                        showTransliteration: showTransliteration,
                        onSelectAyah: onSelectAyah,
                        onSelectTajwid: onSelectTajwid
                    )
                } else {
                    // Physically RIGHT-aligned Arabic with interactive Tajwid colors + tap-to-explain!
                    QuranInteractiveAyahText(
                        surahNumber: surahNumber,
                        ayah: ayah,
                        font: arabicFont,
                        markerFont: markerFont,
                        baseColor: t.primaryInk,
                        markerColor: isBookmarked ? t.accent : t.softGold,
                        lineSpacing: effectiveArabicLineSpacing,
                        isDark: isDark,
                        showTajwid: showTajwid,
                        onSelectAyah: onSelectAyah,
                        onSelectTajwid: onSelectTajwid
                    )
                }
            }

            if showTransliteration || showTranslation {
                VStack(alignment: .leading, spacing: showArabic ? 5 : 6) {
                    if showTransliteration {
                        Text(ayah.transliteration)
                            .font(.system(size: max(12, translationFontSize - 1)))
                            .italic()
                            .foregroundStyle(t.accent.opacity(0.92))
                            .lineSpacing(3.5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if showTranslation {
                        Text(ayah.translation(for: language))
                            .font(.system(size: showArabic ? translationFontSize : max(15.5, translationFontSize + 1.0)))
                            .foregroundStyle(showArabic ? t.secondaryInk : t.primaryInk.opacity(0.93))
                            .lineSpacing(showArabic ? 4.2 : 5.6)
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
