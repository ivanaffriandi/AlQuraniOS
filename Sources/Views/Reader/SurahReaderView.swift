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

private final class ReaderTouchPointBox {
    var point: CGPoint = CGPoint(x: 196, y: 360)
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

// MARK: - Isolated Active-Ayah Word-Sync & Live Equalizer Observers (Zero Re-Renders on Non-Reciting Verses or Play/Pause Toggles!)

private struct ReaderLiveEqualizerBadge: View {
    @ObservedObject var audio: QuranAudioPlayer
    let tint: Color
    var scale: CGFloat = 0.75

    var body: some View {
        AnimatedRecitationEqualizer(isPlaying: audio.isPlaying, tint: tint)
            .scaleEffect(scale)
    }
}

private final class ReaderMountedViewportTracker {
    var mountedAyahs: Set<Int> = []
    var mountedPages: Set<Int> = []

    func readingFocusAyah(fallback: Int) -> Int {
        guard !mountedAyahs.isEmpty else { return max(1, fallback) }
        let sorted = mountedAyahs.sorted()
        // In a LazyVStack viewport showing ~4-6 verses, index 1 (or 0 when at top) is the primary reading verse in upper-middle view,
        // avoiding the bottom-most prefetched row that `.onAppear` alone would pick!
        if sorted.count >= 3 {
            return sorted[1]
        }
        return sorted[0]
    }
}

struct ReaderActiveWordSyncScope<Content: View>: View {
    let wordSync: QuranWordSyncState
    let isEnabled: Bool
    @ViewBuilder let content: (Int?) -> Content

    @State private var trackedWordPos: Int? = nil

    var body: some View {
        // Unconditional single structural view identity (`0` `_ConditionalContent` branch switches when audio toggles or advances!)
        content(isEnabled ? (trackedWordPos ?? wordSync.activeWordPosition) : nil)
            .background {
                if isEnabled {
                    WordSyncRevisionProbe(wordSync: wordSync, trackedWordPos: $trackedWordPos)
                }
            }
    }

    private struct WordSyncRevisionProbe: View {
        @ObservedObject var wordSync: QuranWordSyncState
        @Binding var trackedWordPos: Int?

        var body: some View {
            Color.clear
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
                .onAppear {
                    if trackedWordPos != wordSync.activeWordPosition {
                        trackedWordPos = wordSync.activeWordPosition
                    }
                }
                .onChange(of: wordSync.activeWordPosition) { _, next in
                    if trackedWordPos != next {
                        trackedWordPos = next
                    }
                }
        }
    }
}

// MARK: - iMessage Invisible Ink Per-Word Swipe-to-Reveal Hifz Helpers & Minimalist Ring

private func advanceHifzWordsInAyah(
    ayah: Ayah,
    steps: Int,
    mode: HifzBlurMode,
    style: HifzRevealStyle,
    language _: AppLanguage,
    revealedWordsByAyah: inout [Int: Int],
    revealedAyahs: inout Set<Int>
) {
    guard mode.blursArabic else { return }
    let arSlots = QuranHifzWordTokenizer.veiledRanges(
        globalAyahNumber: ayah.globalNumber,
        rawText: ayah.arabic,
        style: style,
        revealedSteps: 0
    ).totalVeiledSlots
    let maxSlots = max(1, arSlots)
    let nextCount = (revealedWordsByAyah[ayah.number] ?? 0) + max(1, steps)
    if nextCount >= maxSlots {
        revealedWordsByAyah[ayah.number] = maxSlots
        _ = revealedAyahs.insert(ayah.number)
    } else {
        revealedWordsByAyah[ayah.number] = nextCount
    }
}

private struct HifzMinimalStatusRing: View {
    let isRevealed: Bool
    let hasPartialProgress: Bool
    let tokens: QuranThemeTokens

    var body: some View {
        ZStack {
            Circle()
                .fill(isRevealed ? tokens.insetSurface : tokens.accent.opacity(0.10))

            if isRevealed {
                QuranRoundedIcon(glyph: .checkMark, size: 9.5, strokeWidth: 2.1)
                    .foregroundStyle(tokens.secondaryInk)
            } else {
                Circle()
                    .strokeBorder(tokens.accent.opacity(0.82), lineWidth: 1.45)
                    .frame(width: 12.5, height: 12.5)

                if hasPartialProgress {
                    Circle()
                        .fill(tokens.accent)
                        .frame(width: 5, height: 5)
                }
            }
        }
        .frame(width: 24, height: 24)
        .animation(.spring(response: 0.32, dampingFraction: 0.78), value: isRevealed)
        .animation(.spring(response: 0.32, dampingFraction: 0.78), value: hasPartialProgress)
    }
}

private struct HifzSwipeableTransliterationRow: View {
    let ayah: Ayah
    let fontSize: CGFloat
    let style: HifzRevealStyle
    let isVeiled: Bool
    let revealedSteps: Int
    let tokens: QuranThemeTokens
    let onAdvanceSteps: (Int) -> Void

    @State private var rubAccumulator: CGFloat = 0
    @State private var lastDragX: CGFloat? = nil

    var body: some View {
        if !isVeiled {
            Text(ayah.transliteration)
                .font(.system(size: fontSize))
                .italic()
                .foregroundStyle(tokens.accent.opacity(0.92))
                .lineSpacing(3.5)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            let words = ayah.transliteration.split(whereSeparator: \.isWhitespace).map(String.init)
            let total = words.count
            let wordStates: [(text: String, isOpen: Bool, isFrontier: Bool)] = {
                var result: [(String, Bool, Bool)] = []
                result.reserveCapacity(total)
                var veiledSlotIdx = 0
                var markedFrontier = false
                for (i, w) in words.enumerated() {
                    let initiallyOpen = QuranHifzWordTokenizer.isWordInitiallyOpen(
                        globalAyahNumber: ayah.globalNumber,
                        wordIndex: i,
                        totalWords: total,
                        style: style
                    )
                    let isOpen: Bool
                    if initiallyOpen {
                        isOpen = true
                    } else {
                        isOpen = veiledSlotIdx < revealedSteps
                        veiledSlotIdx += 1
                    }
                    let frontier = (!isOpen && !markedFrontier)
                    if frontier { markedFrontier = true }
                    result.append((w, isOpen, frontier))
                }
                return result
            }()

            // Zero-CPU static minimalist Hifz transliteration veil with crisp spring pop reveal!
            let composed: AttributedString = {
                var out = AttributedString()
                for (i, item) in wordStates.enumerated() {
                    if item.isOpen {
                        var piece = AttributedString(item.text)
                        piece.foregroundColor = tokens.accent.opacity(0.94)
                        out.append(piece)
                    } else {
                        let maskWidth = max(3, min(8, item.text.count))
                        let bar = String(repeating: " ", count: maskWidth)
                        var veiledPiece = AttributedString("\u{00A0}\(bar)\u{00A0}")
                        veiledPiece.foregroundColor = .clear
                        veiledPiece.backgroundColor = item.isFrontier
                            ? tokens.accent.opacity(0.18)
                            : tokens.secondaryInk.opacity(0.10)
                        out.append(veiledPiece)
                    }
                    if i < total - 1 {
                        out.append(AttributedString(" "))
                    }
                }
                return out
            }()

            Text(composed)
                .font(.system(size: fontSize))
                .italic()
                .lineSpacing(3.5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentTransition(.opacity)
                .animation(.spring(response: 0.26, dampingFraction: 0.74), value: revealedSteps)
                .contentShape(Rectangle())
                .onTapGesture {
                    QuranHaptics.selection()
                    onAdvanceSteps(1)
                }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 14, coordinateSpace: .local)
                        .onChanged { val in
                            guard abs(val.translation.width) > abs(val.translation.height) * 1.08 else { return }
                            let curX = val.location.x
                            if let prev = lastDragX {
                                rubAccumulator += abs(curX - prev)
                                if rubAccumulator >= 22 {
                                    let steps = max(1, Int(rubAccumulator / 22))
                                    rubAccumulator = rubAccumulator.truncatingRemainder(dividingBy: 22)
                                    QuranHaptics.selection()
                                    onAdvanceSteps(steps)
                                }
                            } else {
                                lastDragX = curX
                                QuranHaptics.selection()
                                onAdvanceSteps(1)
                            }
                            lastDragX = curX
                        }
                        .onEnded { _ in
                            lastDragX = nil
                            rubAccumulator = 0
                        }
                )
        }
    }
}

private extension View {
    /// Rock-solid, invariant top scroll clearance across all iPhone/iPad/Duo safe areas:
    /// Combined with `QuranDeterministicScrollInsetLocker` mounted directly INSIDE each `ScrollView`
    /// (`contentInsetAdjustmentBehavior = .never`), ignores outer safe-area deltas without overwriting
    /// `UIHostingScrollView`'s internal `LazyVStack` `contentInset` reconciliation!
    @MainActor
    func quranReaderScrollTopClearance() -> some View {
        self
            .ignoresSafeArea(.all, edges: [.top, .bottom])
    }
}

private struct ReaderActiveAyahSyncObserver: View {
    @ObservedObject var activeVerse: QuranActiveVerseState
    let onAyahChanged: (Int?) -> Void

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .allowsHitTesting(false)
            .onChange(of: activeVerse.ayahNumber) { _, nextAyah in
                onAyahChanged(nextAyah)
            }
            .onChange(of: activeVerse.surahNumber) { _, _ in
                onAyahChanged(activeVerse.ayahNumber)
            }
    }
}

@MainActor
private final class ReaderSurahAnnotationMemoCache {
    private var cachedSurahNumber: Int = -1
    private var cachedLanguage: AppLanguage = .english
    private var cachedBookmarks: [QuranBookmark] = []
    private var cachedHighlights: [QuranTextHighlight] = []

    private(set) var bookmarksByAyah: [Int: QuranBookmark] = [:]
    private(set) var arabicByAyah: [Int: [QuranTextHighlight]] = [:]
    private(set) var translationByAyah: [Int: [QuranTextHighlight]] = [:]
    private(set) var allByAyah: [Int: [QuranTextHighlight]] = [:]

    func resolve(
        surah: Surah,
        language: AppLanguage,
        bookmarks: [QuranBookmark],
        highlights: [QuranTextHighlight]
    ) {
        if cachedSurahNumber == surah.number
            && cachedLanguage == language
            && cachedBookmarks == bookmarks
            && cachedHighlights == highlights {
            return
        }
        cachedSurahNumber = surah.number
        cachedLanguage = language
        cachedBookmarks = bookmarks
        cachedHighlights = highlights

        var bmMap: [Int: QuranBookmark] = [:]
        for bm in bookmarks where bm.surahNumber == surah.number {
            bmMap[bm.ayahNumber] = bm
        }
        bookmarksByAyah = bmMap

        let transLayer = HighlightTextLayer.translation(for: language)
        var arMap: [Int: [QuranTextHighlight]] = [:]
        var trMap: [Int: [QuranTextHighlight]] = [:]
        var allMap: [Int: [QuranTextHighlight]] = [:]
        let maxA = max(1, surah.ayahCount)
        for h in highlights where h.surahNumber == surah.number {
            let lo = max(1, min(maxA, h.ayahNumber))
            let hi = max(lo, min(maxA, h.endAyahNumber))
            for aNum in lo...hi {
                allMap[aNum, default: []].append(h)
                if h.layer == .arabic {
                    arMap[aNum, default: []].append(h)
                } else if h.layer == transLayer {
                    trMap[aNum, default: []].append(h)
                }
            }
        }
        arabicByAyah = arMap
        translationByAyah = trMap
        allByAyah = allMap
    }
}

struct SurahReaderView: View {
    /// Fixed physical top clearance (`topSafeInset` + 6pt top bar anchor + 40pt `readerTopBar` + 14pt clean symmetric gap).
    @MainActor
    static var readerTopClearanceHeight: CGFloat {
        QuranDeviceMetrics.topSafeInset + 60
    }

    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranAudioRef) private var audioRef
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    let route: ReaderRoute

    @State private var currentSurahNumber: Int
    @State private var activeTargetAyahNumber: Int?
    @State private var sessionInitialLastReadAyah: Int? = nil
    @State private var visiblePageNumber: Int
    @State private var visibleJuzNumber: Int
    @State private var visibleAyahNumber: Int
    @State private var displayMode: ReaderDisplayMode
    @State private var isReaderCondensedDock: Bool = false
    @State private var isReaderAutoFollowDetached: Bool = false
    @State private var showReadingSettings: Bool = false
    @State private var pendingJumpAyahNumber: Int? = nil
    @Namespace private var readerDockNamespace
    @Namespace private var readerStudioNamespace
    @Namespace private var highlightMorphNamespace
    @State private var actionTarget: AyahActionTarget? = nil
    @State private var tafsirTarget: TafsirSheetTarget? = nil
    @State private var activeTajwidInfo: TajwidTapInfo? = nil
    @State private var highlightStudioGlobalRect: CGRect = .zero
    @State private var surahSlideForward: Bool = true
    @State private var didInitializeRoute: Bool = false
    @State private var lastInlineTapDate: Date = .distantPast
    @State private var touchPointBox = ReaderTouchPointBox()
    @State private var readerOpenedAt: Date = Date()
    @State private var lastReadCommitTask: Task<Void, Never>? = nil
    @State private var readerModeBannerText: String? = nil
    @State private var readerModeBannerTask: Task<Void, Never>? = nil
    @State private var hifzRevealedWordsByAyah: [Int: Int] = [:]
    @State private var revealedHifzAyahs: Set<Int> = []
    @State private var revealedHifzTransliterations: Set<Int> = []
    @State private var revealedHifzPages: Set<Int> = []
    @State private var showReaderStudioPopover: Bool = false
    @State private var isInSurahTafsirMode: Bool = false
    @State private var tafsirStudyAyahNumber: Int = 1
    @State private var readerViewportWidth: CGFloat = 393
    @StateObject private var textSelection = ReaderTextSelectionController()
    @StateObject private var hifzVoice = QuranHifzVoiceService()
    @FocusState private var isHighlightNoteFocused: Bool

    init(route: ReaderRoute) {
        self.route = route
        _currentSurahNumber = State(initialValue: route.surahNumber)
        _activeTargetAyahNumber = State(initialValue: route.targetAyahNumber)
        _visiblePageNumber = State(initialValue: route.initialPage ?? 1)
        _visibleJuzNumber = State(initialValue: 1)
        _visibleAyahNumber = State(initialValue: route.targetAyahNumber ?? 1)
        _displayMode = State(initialValue: route.preferredMode ?? .ayahList)
    }

    private var surah: Surah? { repository.surah(currentSurahNumber) }

    var body: some View {
        applyReaderDrawerModifiers(
            to: applyReaderLifecycleModifiers(to: readerCanvasStack)
        )
    }

    private var readerCanvasStack: some View {
        let t = theme.tokens
        let lang = store.language
        let isPadSplitTafsir = isInSurahTafsirMode && QuranDeviceMetrics.isSplitStudyCapable(for: readerViewportWidth)
        let splitStudyPaneW: CGFloat = isPadSplitTafsir ? min(472, round(readerViewportWidth * 0.43)) : 0

        return ZStack {
            QuranLiquidCanvas(readingFocus: true)

            if let surah, let audio = audioRef {
                let isPureTranslation = (displayMode == .translationOnly || !store.showArabic)
                // Persistent structural identity: `HStack -> ZStack -> Group` keeps the Surah ScrollView alive at the exact pixel offset across Split-Sanctuary open/close & iPad rotation!
                HStack(spacing: 0) {
                    if isPadSplitTafsir {
                        SurahTafsirStudyView(
                            surah: surah,
                            activeAyahNumber: $tafsirStudyAyahNumber,
                            isCondensedDock: $isReaderCondensedDock,
                            onOpenSurah: { nextS in switchToSurah(nextS) },
                            onStudyCrossRefVerse: { targetS, targetA in
                                if targetS == currentSurahNumber {
                                    withAnimation(QuranLiquidSpring.islandMorph) {
                                        tafsirStudyAyahNumber = targetA
                                    }
                                    handleInReaderJump(
                                        InReaderJumpRequest(
                                            surahNumber: targetS,
                                            ayahNumber: targetA,
                                            preferredMode: nil
                                        )
                                    )
                                } else {
                                    switchToSurah(targetS, targetAyah: targetA, keepTafsirStudy: true)
                                }
                            },
                            onJumpToMushafVerse: { targetS, targetA, _ in
                                handleInReaderJump(
                                    InReaderJumpRequest(
                                        surahNumber: targetS,
                                        ayahNumber: targetA,
                                        preferredMode: nil
                                    )
                                )
                            }
                        )
                        .frame(width: splitStudyPaneW)
                        .transition(.move(edge: .leading).combined(with: .opacity))

                        Rectangle()
                            .fill(t.hairline)
                            .frame(width: 0.75)
                            .ignoresSafeArea()
                    }

                    ZStack {
                        Group {
                            if isPureTranslation {
                                MushafTranslationFlowReaderView(
                                    surah: surah,
                                    activeVerse: audio.activeVerse,
                                    audioPlayer: audio,
                                    targetAyahNumber: activeTargetAyahNumber,
                                    onConsumeTargetAyah: { activeTargetAyahNumber = nil },
                                    pendingJumpAyahNumber: $pendingJumpAyahNumber,
                                    visiblePageNumber: $visiblePageNumber,
                                    visibleJuzNumber: $visibleJuzNumber,
                                    visibleAyahNumber: $visibleAyahNumber,
                                    isCondensedDock: $isReaderCondensedDock,
                                    isAutoFollowDetached: $isReaderAutoFollowDetached,
                                    hifzRevealedWordsByAyah: $hifzRevealedWordsByAyah,
                                    revealedHifzAyahs: $revealedHifzAyahs,
                                    revealedHifzPages: $revealedHifzPages,
                                    textSelection: textSelection,
                                    onTapCanvas: handleCanvasTap,
                                    onOpenSurahInfo: {
                                        lastInlineTapDate = Date()
                                        QuranHaptics.selection()
                                        store.openSurahContext(surahNumber: surah.number, isTranslationOnly: true)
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
                                    activeVerse: audio.activeVerse,
                                    audioPlayer: audio,
                                    targetAyahNumber: activeTargetAyahNumber,
                                    onConsumeTargetAyah: { activeTargetAyahNumber = nil },
                                    pendingJumpAyahNumber: $pendingJumpAyahNumber,
                                    visiblePageNumber: $visiblePageNumber,
                                    visibleJuzNumber: $visibleJuzNumber,
                                    isCondensedDock: $isReaderCondensedDock,
                                    isAutoFollowDetached: $isReaderAutoFollowDetached,
                                    hifzRevealedWordsByAyah: $hifzRevealedWordsByAyah,
                                    revealedHifzAyahs: $revealedHifzAyahs,
                                    revealedHifzPages: $revealedHifzPages,
                                    textSelection: textSelection,
                                    onTapCanvas: handleCanvasTap,
                                    onOpenSurahInfo: {
                                        lastInlineTapDate = Date()
                                        QuranHaptics.selection()
                                        store.openSurahContext(surahNumber: surah.number, isTranslationOnly: false)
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
                                    activeVerse: audio.activeVerse,
                                    audioPlayer: audio,
                                    forceTranslationOnly: false,
                                    targetAyahNumber: activeTargetAyahNumber,
                                    sessionLastReadAyah: sessionInitialLastReadAyah,
                                    onConsumeTargetAyah: { activeTargetAyahNumber = nil },
                                    pendingJumpAyahNumber: $pendingJumpAyahNumber,
                                    visiblePageNumber: $visiblePageNumber,
                                    visibleJuzNumber: $visibleJuzNumber,
                                    visibleAyahNumber: $visibleAyahNumber,
                                    isCondensedDock: $isReaderCondensedDock,
                                    isAutoFollowDetached: $isReaderAutoFollowDetached,
                                    hifzRevealedWordsByAyah: $hifzRevealedWordsByAyah,
                                    revealedHifzAyahs: $revealedHifzAyahs,
                                    revealedHifzTransliterations: $revealedHifzTransliterations,
                                    revealedHifzPages: $revealedHifzPages,
                                    textSelection: textSelection,
                                    onTapCanvas: handleCanvasTap,
                                    onOpenSurahInfo: {
                                        lastInlineTapDate = Date()
                                        QuranHaptics.selection()
                                        store.openSurahContext(surahNumber: surah.number, isTranslationOnly: isPureTranslation)
                                    },
                                    onSelectAyah: { a in
                                        lastInlineTapDate = Date()
                                        QuranHaptics.light()
                                        actionTarget = AyahActionTarget(surah: surah, ayah: a)
                                    },
                                    onSelectTafsir: { a in
                                        lastInlineTapDate = Date()
                                        QuranHaptics.selection()
                                        tafsirStudyAyahNumber = a.number
                                        withAnimation(QuranLiquidSpring.islandMorph) {
                                            isInSurahTafsirMode = true
                                        }
                                    },
                                    onSelectTajwid: { a, rule, snippet in
                                        handleTajwidTap(surah: surah, ayah: a, rule: rule, snippet: snippet)
                                    },
                                    onOpenSurah: switchToSurah
                                )
                            }
                        }
                        .opacity((isInSurahTafsirMode && !isPadSplitTafsir) ? 0 : 1)
                        .allowsHitTesting(!(isInSurahTafsirMode && !isPadSplitTafsir))
                        .accessibilityHidden(isInSurahTafsirMode && !isPadSplitTafsir)

                        if isInSurahTafsirMode && !isPadSplitTafsir {
                            SurahTafsirStudyView(
                                surah: surah,
                                activeAyahNumber: $tafsirStudyAyahNumber,
                                isCondensedDock: $isReaderCondensedDock,
                                onOpenSurah: { nextS in switchToSurah(nextS) },
                                onStudyCrossRefVerse: { targetS, targetA in
                                    if targetS == currentSurahNumber {
                                        withAnimation(QuranLiquidSpring.islandMorph) {
                                            tafsirStudyAyahNumber = targetA
                                        }
                                    } else {
                                        switchToSurah(targetS, targetAyah: targetA, keepTafsirStudy: true)
                                    }
                                },
                                onJumpToMushafVerse: { targetS, targetA, page in
                                    withAnimation(QuranLiquidSpring.islandMorph) {
                                        isInSurahTafsirMode = false
                                    }
                                    handleInReaderJump(
                                        InReaderJumpRequest(
                                            surahNumber: targetS,
                                            ayahNumber: targetA,
                                            preferredMode: nil
                                        )
                                    )
                                }
                            )
                            .transition(AnyTransition(.blurReplace))
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .animation(QuranLiquidSpring.islandMorph, value: isPadSplitTafsir)
                .id(surah.number)
                .transition(QuranTransition.surahSlide(forwardToNextOnLeft: surahSlideForward))
            }

            // Passive touch coordinate observer (mutates reference box only — ZERO SwiftUI body invalidations on scroll touch-down!)
            ReaderTouchCoordinateObserver { pt in
                touchPointBox.point = pt
                textSelection.recordTapAnchor(pt)
            }
            .ignoresSafeArea()

            // Non-blocking window-level tap-outside dismissal observer whenever Highlight Studio is open (zero scroll/selection blocking!)
            if let openDraft = textSelection.activeDraft {
                ReaderHighlightOutsideTapObserver(excludedGlobalRect: highlightStudioGlobalRect) {
                    let previousID = openDraft.id
                    DispatchQueue.main.async {
                        guard textSelection.activeDraft?.id == previousID else { return }
                        dismissActiveHighlightStudio()
                    }
                }
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
            }

            // Full-screen tap-outside dismissal catcher whenever the 2x2 Studio options card is open!
            if showReaderStudioPopover {
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .onTapGesture {
                        QuranHaptics.light()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            showReaderStudioPopover = false
                        }
                    }
                    .zIndex(14)
            }

            // Floating Top Reader Bar + Organized Reader Options Popover (Deterministic hardware safe-area anchoring!)
            VStack(alignment: .trailing, spacing: 8) {
                readerTopBar
                    .padding(.horizontal, 16)
                    .padding(.top, QuranDeviceMetrics.topSafeInset + 6)

                if showReaderStudioPopover {
                    readerStudioDropdown(tokens: t, lang: lang)
                        .padding(.trailing, 16)
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace)
                                    .combined(with: .scale(scale: 0.86, anchor: .topTrailing))
                                    .combined(with: .offset(y: -6)),
                                removal: AnyTransition(.blurReplace)
                                    .combined(with: .scale(scale: 0.88, anchor: .topTrailing))
                            )
                        )
                }

                Spacer()
            }
            .quranAdaptiveCanvasColumn(maxWidth: isPadSplitTafsir ? 1320 : QuranDeviceMetrics.readableColumnMaxWidth)
            .ignoresSafeArea(.container, edges: .top)
            .zIndex(15)

            // Bottom Floating Bar: Left-Aligned Page·Juz Pillbar <-> Orb + Inline Audio Pillbar + Right Circular Play/Pause Orb
            VStack(spacing: 8) {
                Spacer()

                if let draft = textSelection.activeDraft {
                    FloatingLiquidHighlightStudio(
                        draft: draft,
                        language: lang,
                        morphNamespace: highlightMorphNamespace,
                        isFocused: $isHighlightNoteFocused,
                        onChangeColor: { nextColor in
                            withAnimation(.interpolatingSpring(mass: 0.36, stiffness: 310, damping: 15.0)) {
                                textSelection.activeDraft?.color = nextColor
                            }
                            if var current = textSelection.activeDraft, current.isExisting {
                                current.color = nextColor
                                store.upsertTextHighlight(current.toHighlightModel())
                            }
                        },
                        onEnterComposer: {
                            QuranHaptics.selection()
                            withAnimation(.interpolatingSpring(mass: 0.42, stiffness: 275, damping: 15.8)) {
                                textSelection.enterComposerMode()
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                                isHighlightNoteFocused = true
                            }
                        },
                        onCommitSave: { finalNote in
                            guard let active = textSelection.activeDraft else { return }
                            isHighlightNoteFocused = false
                            quranDismissKeyboard()
                            store.upsertTextHighlight(active.toHighlightModel(overrideNote: finalNote))
                            withAnimation(.interpolatingSpring(mass: 0.42, stiffness: 280, damping: 16.5)) {
                                textSelection.clearSelection()
                            }
                        },
                        onDelete: draft.isExisting ? {
                            QuranHaptics.light()
                            isHighlightNoteFocused = false
                            quranDismissKeyboard()
                            store.removeTextHighlight(id: draft.id)
                            withAnimation(.interpolatingSpring(mass: 0.40, stiffness: 285, damping: 16.8)) {
                                textSelection.clearSelection()
                            }
                        } : nil
                    )
                    .onGeometryChange(for: CGRect.self) { geo in
                        geo.frame(in: .global)
                    } action: { nextRect in
                        if nextRect != highlightStudioGlobalRect {
                            highlightStudioGlobalRect = nextRect
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(maxWidth: QuranDeviceMetrics.readerDockMaxWidth)
                    .frame(maxWidth: .infinity)
                    .transition(
                        .asymmetric(
                            insertion: .scale(scale: 0.80, anchor: .bottom)
                                .combined(with: .offset(y: 16))
                                .combined(with: .opacity),
                            removal: .scale(scale: 0.84, anchor: .bottom)
                                .combined(with: .offset(y: 10))
                                .combined(with: .opacity)
                        )
                    )
                }

                if !isHighlightNoteFocused && textSelection.activeDraft == nil, let audio = audioRef {
                    let resolvedPage: Int = {
                        guard !didInitializeRoute, let s = surah else { return visiblePageNumber }
                        if let tA = activeTargetAyahNumber, let aObj = repository.ayah(surah: s.number, ayah: tA) {
                            return aObj.page
                        }
                        return route.initialPage ?? s.startPage
                    }()
                    let resolvedJuz: Int = {
                        guard !didInitializeRoute, let s = surah else { return visibleJuzNumber }
                        if let tA = activeTargetAyahNumber, let aObj = repository.ayah(surah: s.number, ayah: tA) {
                            return aObj.juz
                        }
                        return s.startJuz
                    }()
                    ReaderBottomDockBar(
                        activeVerse: audio.activeVerse,
                        hifzVoice: hifzVoice,
                        audio: audio,
                        surah: surah,
                        displayMode: displayMode,
                        isInSurahTafsirMode: isInSurahTafsirMode,
                        tafsirStudyAyahNumber: tafsirStudyAyahNumber,
                        visiblePageNumber: resolvedPage,
                        visibleJuzNumber: resolvedJuz,
                        revealedHifzPages: revealedHifzPages,
                        revealedHifzAyahs: revealedHifzAyahs,
                        readerDockNamespace: readerDockNamespace,
                        onOpenQuickJump: {
                            QuranHaptics.selection()
                            syncLiveReaderSpot()
                            store.showQuickJumpSheet = true
                        },
                        onStartRecitation: {
                            QuranHaptics.soft()
                            startRecitationForCurrentSpot()
                        },
                        onToggleVoiceHifz: {
                            toggleHifzVoiceSession()
                        },
                        onStepVoiceHifzVerse: {
                            guard let s = surah else { return }
                            let nextA = min(s.ayahCount, hifzVoice.targetAyahNumber + 1)
                            guard nextA > hifzVoice.targetAyahNumber else { return }
                            QuranHaptics.selection()
                            hifzVoice.retarget(
                                surah: s,
                                ayahNumber: nextA,
                                style: store.hifzRevealStyle,
                                currentRevealedSteps: hifzRevealedWordsByAyah[nextA] ?? 0,
                                isFullyRevealed: revealedHifzAyahs.contains(nextA)
                            )
                            scrollReaderToVoiceTargetVerse(nextA, in: s)
                        }
                    )
                    .padding(.horizontal, 16)
                    .frame(maxWidth: QuranDeviceMetrics.readerDockMaxWidth)
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.bottom, isHighlightNoteFocused ? 10 : bottomBarOffsetFromEdge)
            .ignoresSafeArea(.container, edges: isHighlightNoteFocused ? [] : .bottom)
            .animation(QuranLiquidSpring.chromeSync, value: isReaderCondensedDock)
            .animation(QuranLiquidSpring.morph, value: textSelection.activeDraft != nil)
            .animation(QuranLiquidSpring.morph, value: isHighlightNoteFocused)
            .zIndex(16)

            // Contextual Native iOS 26 Liquid Glass Tajwid Bubble Droplet anchored directly over the tapped colored glyph!
            if let info = activeTajwidInfo {
                TajwidCalloutBubble(
                    info: info,
                    onOpenGuide: {
                        QuranHaptics.selection()
                        let targetRule = info.rule
                        withAnimation(.spring(response: 0.30, dampingFraction: 0.90)) {
                            activeTajwidInfo = nil
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                            store.openTajwidGuidePage(focusedRule: targetRule)
                        }
                    },
                    shouldDismissOnOutsideTap: {
                        Date().timeIntervalSince(lastInlineTapDate) > 0.09
                    },
                    onDismiss: {
                        withAnimation(.spring(response: 0.30, dampingFraction: 0.90)) {
                            activeTajwidInfo = nil
                        }
                    }
                )
                .zIndex(30)
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { nextW in
            if nextW > 200 && abs(nextW - readerViewportWidth) > 1.0 {
                readerViewportWidth = nextW
            }
        }
    }

    private func applyReaderLifecycleModifiers<Content: View>(to base: Content) -> some View {
        let stage1 = base
            .onAppear {
                store.isInsideSurahReader = true
                bindHifzVoiceCallbacks()
                guard !didInitializeRoute else { return }
                didInitializeRoute = true
                readerOpenedAt = Date()
                if route.preferredMode == nil {
                    displayMode = store.readerDisplayMode
                }
                audioRef?.updatePreferences(
                    reciter: store.selectedReciter,
                    autoAdvance: store.autoAdvanceSurah,
                    language: store.language,
                    useTranslatedNames: (displayMode == .translationOnly || !store.showArabic)
                )
                if let s = repository.surah(route.surahNumber) {
                    sessionInitialLastReadAyah = (store.lastRead?.surahNumber == s.number) ? store.lastRead?.ayahNumber : nil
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
                syncLiveReaderSpot()
                #if targetEnvironment(simulator)
                if let scene = ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"] ?? UserDefaults.standard.string(forKey: "alquran.simActiveScene"),
                   !scene.isEmpty {
                    applyReaderSimulatorScene(scene)
                }
                #endif
            }
            #if targetEnvironment(simulator)
            .onReceive(NotificationCenter.default.publisher(for: .quranSimulatorSceneChanged)) { note in
                if let scene = note.object as? String {
                    applyReaderSimulatorScene(scene)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .quranSimulatorDismissModals)) { _ in
                activeTajwidInfo = nil
                showReadingSettings = false
                isInSurahTafsirMode = false
            }
            #endif
            .onDisappear {
                store.isInsideSurahReader = false
                hifzVoice.stopListening()
                lastReadCommitTask?.cancel()
                store.activeReaderLiveSpot = nil
                if Date().timeIntervalSince(readerOpenedAt) >= 1.2 {
                    commitCurrentReadingSpotImmediately()
                }
            }
            .onChange(of: scenePhase) { _, nextPhase in
                if nextPhase != .active {
                    if hifzVoice.isListening {
                        hifzVoice.stopListening()
                    }
                    if Date().timeIntervalSince(readerOpenedAt) >= 1.2 {
                        commitCurrentReadingSpotImmediately()
                    }
                }
            }
            .onChange(of: store.toastMessage) { _, toast in
                if toast != nil, store.lastRead?.surahNumber == currentSurahNumber {
                    sessionInitialLastReadAyah = store.lastRead?.ayahNumber
                }
            }
            .onChange(of: route) { _, nextRoute in
                handleRouteChange(nextRoute)
            }
            .onChange(of: store.pendingInReaderJump) { _, jump in
                guard let jump else { return }
                store.pendingInReaderJump = nil
                handleInReaderJump(jump)
            }

        return stage1
            .background {
                if let audio = audioRef {
                    ReaderActiveAyahSyncObserver(activeVerse: audio.activeVerse) { activeAyah in
                        handleAudioAyahChanged(activeAyah)
                    }
                }
            }
            .onChange(of: visibleAyahNumber) { _, _ in
                syncLiveReaderSpot()
            }
            .onChange(of: visiblePageNumber) { _, nextPage in
                handleVisiblePageChanged(nextPage)
            }
            .onChange(of: store.readerDisplayMode) { _, newMode in
                withAnimation(QuranLiquidSpring.viscous) {
                    displayMode = newMode
                }
            }
            .onChange(of: store.hifzBlurMode) { _, nextHifz in
                if !nextHifz.isActive && (hifzVoice.isListening || hifzVoice.isAuthorizing || hifzVoice.statusErrorMessage != nil) {
                    hifzVoice.stopListening()
                }
            }
            .onChange(of: isInSurahTafsirMode) { _, inTafsir in
                if inTafsir && hifzVoice.isListening {
                    hifzVoice.stopListening()
                }
            }
            .onChange(of: isReaderCondensedDock) { _, condensed in
                if condensed && showReaderStudioPopover {
                    withAnimation(QuranLiquidSpring.islandMorph) {
                        showReaderStudioPopover = false
                    }
                }
                if activeTajwidInfo != nil {
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.90)) {
                        activeTajwidInfo = nil
                    }
                }
            }
    }

    #if targetEnvironment(simulator)
    private func applyReaderSimulatorScene(_ scene: String) {
        activeTajwidInfo = nil
        showReadingSettings = false
        if scene.contains("split_tafsir") || scene.hasSuffix("_reader_tafsir_tadabbur") {
            tafsirStudyAyahNumber = 1
            isInSurahTafsirMode = true
        } else {
            isInSurahTafsirMode = false
            if scene.contains("display_font_drawer") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    showReadingSettings = true
                }
            } else if scene.contains("droplet") || scene == "ipad_10_reader_ayah_tajwid_light" || scene.hasSuffix("_reader_ayah_tajwid") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
                    let isArRahman = (currentSurahNumber == 55)
                    let anchorX = max(205, QuranDeviceMetrics.windowBounds.width * 0.76)
                    activeTajwidInfo = TajwidTapInfo(
                        rule: isArRahman ? .tafkhim : .idghamBighunnah,
                        snippet: isArRahman ? "ٱلرَّحْمَـٰنُ" : "مَن يَقُولُ",
                        surahNumber: currentSurahNumber,
                        ayahNumber: 1,
                        anchorGlobal: CGPoint(x: anchorX, y: 292),
                        anchorRectGlobal: CGRect(x: anchorX - 43, y: 272, width: 86, height: 36)
                    )
                }
            }
        }
    }
    #endif

    private func handleRouteChange(_ nextRoute: ReaderRoute) {
        isHighlightNoteFocused = false
        textSelection.clearSelection()
        activeTajwidInfo = nil
        isReaderAutoFollowDetached = false
        if let preferred = nextRoute.preferredMode {
            displayMode = preferred
        }
        if nextRoute.surahNumber != currentSurahNumber {
            hifzVoice.stopListening()
            surahSlideForward = (nextRoute.surahNumber > currentSurahNumber)
            activeTargetAyahNumber = nextRoute.targetAyahNumber
            currentSurahNumber = nextRoute.surahNumber
            sessionInitialLastReadAyah = (store.lastRead?.surahNumber == nextRoute.surahNumber) ? store.lastRead?.ayahNumber : nil
            hifzRevealedWordsByAyah.removeAll()
            revealedHifzAyahs.removeAll()
            revealedHifzTransliterations.removeAll()
            revealedHifzPages.removeAll()
        } else {
            activeTargetAyahNumber = nextRoute.targetAyahNumber
        }
        if let s = repository.surah(nextRoute.surahNumber) {
            let targetA = nextRoute.targetAyahNumber ?? 1
            if let aObj = repository.ayah(surah: s.number, ayah: targetA) {
                visiblePageNumber = aObj.page
                visibleJuzNumber = aObj.juz
                visibleAyahNumber = aObj.number
            } else {
                visiblePageNumber = nextRoute.initialPage ?? s.startPage
                visibleJuzNumber = s.startJuz
                visibleAyahNumber = 1
            }
            pendingJumpAyahNumber = nil
            if targetA > 1 {
                DispatchQueue.main.async {
                    pendingJumpAyahNumber = visibleAyahNumber
                }
            }
        }
        syncLiveReaderSpot()
    }

    private func handleVisiblePageChanged(_ nextPage: Int) {
        syncLiveReaderSpot()
        if let s = surah {
            let ayahsCopy = s.ayahs
            let showTajwid = store.showTajwid
            let sNum = s.number
            Task {
                await MushafRenderPrefetcher.shared.schedulePrefetch(
                    surahNumber: sNum,
                    allAyahs: ayahsCopy,
                    centerPage: nextPage,
                    showTajwid: showTajwid
                )
            }
        }
        guard displayMode == .mushafPage,
              Date().timeIntervalSince(readerOpenedAt) >= 0.65,
              let s = surah,
              let pageFirst = s.ayahs.first(where: { $0.page == nextPage }) else { return }
        if visibleAyahNumber != pageFirst.number {
            visibleAyahNumber = pageFirst.number
        }
    }

    private func handleAudioAyahChanged(_ activeAyah: Int?) {
        guard !isReaderAutoFollowDetached,
              let audio = audioRef,
              audio.currentSurahNumber == currentSurahNumber,
              let activeAyah,
              let aObj = repository.ayah(surah: currentSurahNumber, ayah: activeAyah) else { return }
        if visibleAyahNumber != activeAyah { visibleAyahNumber = activeAyah }
        if visiblePageNumber != aObj.page { visiblePageNumber = aObj.page }
        if visibleJuzNumber != aObj.juz { visibleJuzNumber = aObj.juz }
        syncLiveReaderSpot()
    }

    private func applyReaderDrawerModifiers<Content: View>(to base: Content) -> some View {
        base
            .quranDrawer(isPresented: $showReadingSettings) {
                ReadingSettingsSheet()
                    .environmentObject(store)
            }
            .quranDrawer(item: $actionTarget) { item in
                if let audio = audioRef {
                    AyahActionSheet(
                        target: item,
                        onOpenFullTafsir: {
                            if item.surah.number == currentSurahNumber {
                                tafsirStudyAyahNumber = item.ayah.number
                                withAnimation(QuranLiquidSpring.islandMorph) {
                                    isInSurahTafsirMode = true
                                }
                            } else {
                                tafsirTarget = TafsirSheetTarget(surah: item.surah, initialAyahNumber: item.ayah.number)
                            }
                        }
                    )
                    .environmentObject(store)
                    .environmentObject(audio)
                    .environmentObject(tafsir)
                }
            }
            .quranDrawer(item: $tafsirTarget) { item in
                TafsirReaderSheet(
                    surah: item.surah,
                    initialAyahNumber: item.initialAyahNumber,
                    onOpenInSurahMode: item.surah.number == currentSurahNumber ? { targetAyah in
                        tafsirStudyAyahNumber = max(1, min(item.surah.ayahCount, targetAyah))
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isInSurahTafsirMode = true
                        }
                    } : nil
                )
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(tafsir)
            }
    }

    // Balanced native iOS 26 / 27 floating bottom bar clearance (~22pt on 34pt safe-area iPhones = 9pt clean breathing room above the Home Indicator).
    private var bottomBarOffsetFromEdge: CGFloat {
        let raw = QuranDeviceMetrics.rawBottomInset
        return raw > 0 ? max(21, raw - 12) : 12
    }

    @MainActor
    fileprivate static var snugReaderContentBottomPadding: CGFloat {
        let raw = QuranDeviceMetrics.rawBottomInset
        let dockOffset = raw > 0 ? max(21, raw - 12) : 12
        return max(62, dockOffset + 46 + 14)
    }

    private func handleInReaderJump(_ jump: InReaderJumpRequest) {
        isHighlightNoteFocused = false
        textSelection.clearSelection()
        activeTajwidInfo = nil
        isReaderAutoFollowDetached = false
        if let preferred = jump.preferredMode {
            displayMode = preferred
            store.readerDisplayMode = preferred
        }
        guard let targetSurah = repository.surah(jump.surahNumber) else { return }
        let clampedAyah = min(targetSurah.ayahCount, max(1, jump.ayahNumber))
        let ayahObj = repository.ayah(surah: targetSurah.number, ayah: clampedAyah)

        activeTargetAyahNumber = clampedAyah
        visibleAyahNumber = clampedAyah
        visiblePageNumber = ayahObj?.page ?? targetSurah.startPage
        visibleJuzNumber = ayahObj?.juz ?? targetSurah.startJuz

        if jump.surahNumber != currentSurahNumber {
            surahSlideForward = (jump.surahNumber > currentSurahNumber)
            readerOpenedAt = Date()
            withAnimation(QuranLiquidSpring.surahPush) {
                currentSurahNumber = jump.surahNumber
            }
            if let ayahObj {
                store.markRead(surahNumber: targetSurah.number, ayahNumber: ayahObj.number, page: ayahObj.page, juz: ayahObj.juz)
            }
        } else {
            pendingJumpAyahNumber = nil
            DispatchQueue.main.async {
                pendingJumpAyahNumber = clampedAyah
            }
            if let ayahObj {
                store.markRead(surahNumber: targetSurah.number, ayahNumber: ayahObj.number, page: ayahObj.page, juz: ayahObj.juz)
            }
        }
        syncLiveReaderSpot()
    }

    private func switchToSurah(_ nextNum: Int) {
        switchToSurah(nextNum, targetAyah: 1, keepTafsirStudy: false)
    }

    private func switchToSurah(_ nextNum: Int, targetAyah: Int, keepTafsirStudy: Bool) {
        hifzVoice.stopListening()
        if Date().timeIntervalSince(readerOpenedAt) >= 1.2 {
            commitCurrentReadingSpotImmediately()
        }
        surahSlideForward = (nextNum > currentSurahNumber)
        activeTajwidInfo = nil
        isHighlightNoteFocused = false
        isReaderAutoFollowDetached = false
        textSelection.clearSelection()
        hifzRevealedWordsByAyah.removeAll()
        revealedHifzAyahs.removeAll()
        revealedHifzTransliterations.removeAll()
        revealedHifzPages.removeAll()
        readerOpenedAt = Date()
        let resolvedSurah = repository.surah(nextNum)
        let clampedTarget = min(max(1, targetAyah), max(1, resolvedSurah?.ayahCount ?? 1))
        activeTargetAyahNumber = clampedTarget > 1 ? clampedTarget : nil
        sessionInitialLastReadAyah = (store.lastRead?.surahNumber == nextNum) ? store.lastRead?.ayahNumber : nil
        withAnimation(QuranLiquidSpring.surahPush) {
            currentSurahNumber = nextNum
            visibleAyahNumber = clampedTarget
            if keepTafsirStudy {
                tafsirStudyAyahNumber = clampedTarget
            }
            if let s = resolvedSurah {
                let aObj = repository.ayah(surah: s.number, ayah: clampedTarget)
                visiblePageNumber = aObj?.page ?? s.startPage
                visibleJuzNumber = aObj?.juz ?? s.startJuz
            }
        }
        syncLiveReaderSpot()
    }

    private func bindHifzVoiceCallbacks() {
        hifzVoice.onProgressUpdate = { ayahNum, newSteps, completed in
            withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
                hifzRevealedWordsByAyah[ayahNum] = newSteps
                if completed {
                    _ = revealedHifzAyahs.insert(ayahNum)
                    if let s = repository.surah(currentSurahNumber),
                       ayahNum >= 1 && ayahNum <= s.ayahs.count {
                        let page = s.ayahs[ayahNum - 1].page
                        let pageCompleted = s.ayahs
                            .filter { $0.page == page }
                            .allSatisfy { revealedHifzAyahs.contains($0.number) }
                        if pageCompleted {
                            _ = revealedHifzPages.insert(page)
                        }
                    }
                }
            }
        }

        hifzVoice.onAdvanceToNextVerse = { nextAyah in
            guard let s = repository.surah(currentSurahNumber) else { return }
            scrollReaderToVoiceTargetVerse(nextAyah, in: s)
        }
    }

    private func scrollReaderToVoiceTargetVerse(_ targetAyah: Int, in s: Surah) {
        let clamped = min(max(1, targetAyah), max(1, s.ayahCount))
        visibleAyahNumber = clamped
        if let aObj = repository.ayah(surah: s.number, ayah: clamped) {
            if visiblePageNumber != aObj.page {
                withAnimation(QuranLiquidSpring.morph) {
                    visiblePageNumber = aObj.page
                }
            }
            visibleJuzNumber = aObj.juz
        }
        if displayMode != .mushafPage {
            pendingJumpAyahNumber = nil
            DispatchQueue.main.async {
                pendingJumpAyahNumber = clamped
            }
        }
        syncLiveReaderSpot()
    }

    private func toggleHifzVoiceSession() {
        guard let s = surah, store.hifzBlurMode.isActive else { return }
        bindHifzVoiceCallbacks()
        if showReaderStudioPopover {
            withAnimation(QuranLiquidSpring.islandMorph) {
                showReaderStudioPopover = false
            }
        }
        if audioRef?.hasActiveTrack == true {
            audioRef?.stop()
        }
        hifzVoice.toggleListening(
            surah: s,
            startingAyahNumber: max(1, visibleAyahNumber),
            style: store.hifzRevealStyle,
            existingRevealedWords: hifzRevealedWordsByAyah,
            existingRevealedAyahs: revealedHifzAyahs,
            language: store.language
        )
    }

    private func syncLiveReaderSpot() {
        store.activeReaderLiveSpot = QuranReadingPosition(
            surahNumber: currentSurahNumber,
            ayahNumber: max(1, visibleAyahNumber),
            page: max(1, visiblePageNumber),
            juz: max(1, visibleJuzNumber),
            updatedAt: Date()
        )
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
        let spanRect = textSelection.consumeTajwidSpanRect()
        let resolvedAnchor: CGPoint = {
            if let spanRect, spanRect.width > 0.5, spanRect.height > 0.5 {
                return CGPoint(x: spanRect.midX, y: spanRect.midY)
            }
            return touchPointBox.point
        }()

        // Tapping the exact same active Tajwid spot toggles the droplet closed cleanly with Genie suction
        if let existing = activeTajwidInfo,
           existing.rule == rule,
           existing.surahNumber == surah.number,
           existing.ayahNumber == ayah.number,
           hypot(existing.anchorGlobal.x - resolvedAnchor.x, existing.anchorGlobal.y - resolvedAnchor.y) < 22 {
            QuranHaptics.light()
            withAnimation(.spring(response: 0.30, dampingFraction: 0.90)) {
                activeTajwidInfo = nil
            }
            return
        }

        QuranHaptics.selection()
        withAnimation(.interpolatingSpring(mass: 0.38, stiffness: 235, damping: 18.2)) {
            activeTajwidInfo = TajwidTapInfo(
                rule: rule,
                snippet: snippet,
                surahNumber: surah.number,
                ayahNumber: ayah.number,
                anchorGlobal: resolvedAnchor,
                anchorRectGlobal: spanRect
            )
        }
    }

    @ViewBuilder
    private func readerDockGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    private func startRecitationForCurrentSpot() {
        guard !store.hifzBlurMode.isActive else { return }
        if showReaderStudioPopover {
            withAnimation(QuranLiquidSpring.morph) { showReaderStudioPopover = false }
        }
        isReaderAutoFollowDetached = false
        let startAyah: Int = {
            if isInSurahTafsirMode {
                return max(1, tafsirStudyAyahNumber)
            }
            if displayMode == .mushafPage {
                return surah?.ayahs.first(where: { $0.page == visiblePageNumber })?.number ?? 1
            }
            return max(1, visibleAyahNumber)
        }()
        if startAyah == 1, surah?.showHeaderBismillah == true {
            audioRef?.playFromBismillah(surah: currentSurahNumber)
        } else {
            audioRef?.play(surah: currentSurahNumber, ayah: startAyah)
        }
    }

    private var activeDisplayModeGlyph: QuranGlyph {
        if isInSurahTafsirMode {
            return .tafsirBook
        }
        if displayMode == .translationOnly || !store.showArabic {
            return .translateBubble
        }
        return displayMode == .mushafPage ? .pagesMode : .listMode
    }

    private func applyDisplayModeSelection(_ nextMode: ReaderDisplayMode, closePopover: Bool, announceToast: Bool) {
        let lang = store.language
        withAnimation(QuranLiquidSpring.viscous) {
            isInSurahTafsirMode = false
            displayMode = nextMode
            store.readerDisplayMode = nextMode
            if (nextMode == .mushafPage || nextMode == .ayahList) && !store.showArabic {
                store.showArabic = true
            }
            if closePopover {
                showReaderStudioPopover = false
            }
        }
        audioRef?.updatePreferences(
            reciter: store.selectedReciter,
            autoAdvance: store.autoAdvanceSurah,
            language: lang,
            useTranslatedNames: (nextMode == .translationOnly || !store.showArabic)
        )
        if announceToast {
            triggerReaderModePillBanner(nextMode.title(for: lang))
        }
    }

    private func triggerReaderModePillBanner(_ text: String) {
        readerModeBannerTask?.cancel()
        withAnimation(QuranLiquidSpring.islandMorph) {
            readerModeBannerText = text
        }
        readerModeBannerTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_850_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(QuranLiquidSpring.islandMorph) {
                readerModeBannerText = nil
            }
        }
    }

    private var readerTopBar: some View {
        let t = theme.tokens
        let lang = store.language
        let isPureTranslation = (displayMode == .translationOnly || !store.showArabic)
        let headerTitle = isPureTranslation
            ? (surah?.meaning(for: lang) ?? "Quran")
            : (surah?.name ?? "Quran")
        let headerSubtitle: String = {
            if isInSurahTafsirMode {
                return "\(L.tafsirTitle(lang)) · \(L.verse(lang)) \(tafsirStudyAyahNumber)/\(surah?.ayahCount ?? 1)"
            }
            if displayMode == .mushafPage || isPureTranslation {
                let resolvedJuz: Int = {
                    guard !didInitializeRoute, let s = surah else { return visibleJuzNumber }
                    if let tA = activeTargetAyahNumber, let aObj = repository.ayah(surah: s.number, ayah: tA) {
                        return aObj.juz
                    }
                    return s.startJuz
                }()
                let resolvedPage: Int = {
                    guard !didInitializeRoute, let s = surah else { return visiblePageNumber }
                    if let tA = activeTargetAyahNumber, let aObj = repository.ayah(surah: s.number, ayah: tA) {
                        return aObj.page
                    }
                    return route.initialPage ?? s.startPage
                }()
                return "Juz \(resolvedJuz) · \(L.pageShort(lang)) \(resolvedPage)"
            }
            return "Juz \(surah?.startJuz ?? 1) · \(surah?.ayahCount ?? 0) \(L.verses(lang))"
        }()
        let isModeBannerActive = (readerModeBannerText != nil)

        return QuranGlassCluster(spacing: 8) {
            HStack(spacing: 8) {
                QuranHeaderOrb(glyph: .backArrow, accessibilityTitle: "Back") {
                    if isInSurahTafsirMode {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isInSurahTafsirMode = false
                        }
                    } else {
                        QuranHaptics.light()
                        dismiss()
                    }
                }

            if !isModeBannerActive {
                Button {
                    QuranHaptics.selection()
                    store.showQuickJumpSheet = true
                } label: {
                    VStack(spacing: 1) {
                        Text(headerTitle)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                        Text(headerSubtitle)
                            .font(.system(size: 10.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .contentTransition(.numericText())
                    }
                    .padding(.horizontal, 13)
                    .frame(height: 40)
                    .contentShape(Capsule(style: .continuous))
                    .quranGlassCapsule(interactive: true)
                }
                .buttonStyle(.plain)
                .transition(
                    .asymmetric(
                        insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .leading)),
                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.84, anchor: .leading))
                    )
                )
            }

            Spacer(minLength: 4)

            // Cohesive Top-Right Capsule: Mode Switcher morphs inline into a Native Pillbar Notification when tapped!
            QuranHeaderPillGroup {
                Button {
                    QuranHaptics.selection()
                    if showReaderStudioPopover {
                        withAnimation(QuranLiquidSpring.morph) { showReaderStudioPopover = false }
                    }
                    if isInSurahTafsirMode {
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isInSurahTafsirMode = false
                        }
                        triggerReaderModePillBanner(displayMode.title(for: lang))
                    } else {
                        let nextMode = isPureTranslation ? .ayahList : displayMode.nextMode
                        applyDisplayModeSelection(nextMode, closePopover: false, announceToast: true)
                    }
                } label: {
                    HStack(spacing: 6) {
                        QuranRoundedIcon(glyph: activeDisplayModeGlyph, size: 15.5, strokeWidth: 1.72)
                            .foregroundStyle(isModeBannerActive ? t.accent : t.primaryInk)
                            .id(activeDisplayModeGlyph)
                            .transition(.blurReplace)

                        if let banner = readerModeBannerText {
                            Text(banner)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .transition(.opacity.combined(with: .scale(scale: 0.88, anchor: .trailing)))
                        }
                    }
                    .padding(.horizontal, isModeBannerActive ? 11 : 0)
                    .frame(minWidth: 36, minHeight: 40, maxHeight: 40)
                    .contentShape(Rectangle())
                }
                .quranLiquidPress(intensity: 1.15)
                .accessibilityLabel(displayMode.title(for: lang))

                ZStack(alignment: .topTrailing) {
                    QuranHeaderGroupButton(
                        glyph: .readerStudioCluster,
                        isActive: showReaderStudioPopover,
                        width: 36,
                        iconSize: 15.5,
                        accessibilityTitle: L.sheetDisplay(lang)
                    ) {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            showReaderStudioPopover.toggle()
                        }
                    }

                    if store.hifzBlurMode.isActive && !showReaderStudioPopover {
                        Circle()
                            .fill(t.accent)
                            .frame(width: 5, height: 5)
                            .offset(x: -7, y: 9)
                            .allowsHitTesting(false)
                    }
                }
            }
            }
        }
    }

    private enum StudioHifzWheelStop: String, Hashable, CaseIterable {
        case off
        case sequential
        case randomCloze
    }

    private func readerStudioSectionCaption(_ title: String, showActiveDot: Bool = false, tokens t: QuranThemeTokens) -> some View {
        HStack(spacing: 5) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
            if showActiveDot {
                Circle()
                    .fill(t.accent)
                    .frame(width: 4.5, height: 4.5)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
    }

    private func readerStudioModeSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let isPureTranslation = (displayMode == .translationOnly || !store.showArabic)
        let resolvedActive: ReaderDisplayMode = isPureTranslation ? .translationOnly : displayMode

        return VStack(alignment: .leading, spacing: 4) {
            readerStudioSectionCaption(
                L.m(lang, en: "Reading View", id: "Mode Baca", nl: "Leesmodus", fr: "Mode de lecture", de: "Leseansicht", zh: "阅读视图", ja: "表示モード"),
                tokens: t
            )

            QuranHorizontalWheelPicker(
                options: ReaderDisplayMode.allCases.map {
                    QuranHorizontalWheelOption(value: $0, label: $0.title(for: lang))
                },
                selection: Binding(
                    get: { resolvedActive },
                    set: { next in
                        applyDisplayModeSelection(next, closePopover: false, announceToast: false)
                    }
                ),
                density: .label,
                height: 32
            )
        }
    }

    private func readerStudioHifzSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let currentStop: StudioHifzWheelStop = {
            guard store.hifzBlurMode.isActive else { return .off }
            return store.hifzRevealStyle == .randomCloze ? .randomCloze : .sequential
        }()
        let hasRevealedAny = !hifzRevealedWordsByAyah.isEmpty
            || !revealedHifzAyahs.isEmpty
            || !revealedHifzTransliterations.isEmpty
            || !revealedHifzPages.isEmpty

        func stopTitle(_ stop: StudioHifzWheelStop) -> String {
            switch stop {
            case .off:
                return L.m(lang, en: "Off", id: "Mati", nl: "Uit", fr: "Off", de: "Aus", zh: "关闭", ja: "オフ")
            case .sequential:
                return L.m(lang, en: "Swipe", id: "Usap", nl: "Veeg", fr: "Glisser", de: "Wischen", zh: "滑动", ja: "スワイプ")
            case .randomCloze:
                return L.m(lang, en: "Random", id: "Acak", nl: "Willekeurig", fr: "Aléatoire", de: "Zufällig", zh: "随机", ja: "ランダム")
            }
        }

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                Text(
                    L.m(lang, en: "Memorize · Hifz", id: "Hafalan · Hifz", nl: "Memoriseren · Hifz", fr: "Mémorisation · Hifz", de: "Auswendiglernen · Hifz", zh: "背诵复习 · Hifz", ja: "暗記・復習 · Hifz")
                )
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(t.secondaryInk)

                if store.hifzBlurMode.isActive {
                    Circle()
                        .fill(t.accent)
                        .frame(width: 4.5, height: 4.5)
                }

                Spacer(minLength: 4)

                if store.hifzBlurMode.isActive && hasRevealedAny {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(AppMotion.glassMorph) {
                            hifzRevealedWordsByAyah.removeAll()
                            revealedHifzAyahs.removeAll()
                            revealedHifzTransliterations.removeAll()
                            revealedHifzPages.removeAll()
                        }
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 22, height: 22)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .transition(QuranTransition.microPop)
                }
            }
            .padding(.horizontal, 4)

            QuranHorizontalWheelPicker(
                options: StudioHifzWheelStop.allCases.map {
                    QuranHorizontalWheelOption(value: $0, label: stopTitle($0))
                },
                selection: Binding(
                    get: { currentStop },
                    set: { nextStop in
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            switch nextStop {
                            case .off:
                                store.hifzBlurMode = .off
                                hifzRevealedWordsByAyah.removeAll()
                                revealedHifzAyahs.removeAll()
                                revealedHifzTransliterations.removeAll()
                                revealedHifzPages.removeAll()
                            case .sequential:
                                let changedStyle = (store.hifzRevealStyle != .sequential)
                                store.hifzRevealStyle = .sequential
                                store.hifzBlurMode = .arabicOnly
                                if displayMode == .translationOnly || !store.showArabic {
                                    store.showArabic = true
                                    store.readerDisplayMode = .ayahList
                                    displayMode = .ayahList
                                }
                                if changedStyle {
                                    hifzRevealedWordsByAyah.removeAll()
                                    revealedHifzAyahs.removeAll()
                                }
                            case .randomCloze:
                                let changedStyle = (store.hifzRevealStyle != .randomCloze)
                                store.hifzRevealStyle = .randomCloze
                                store.hifzBlurMode = .arabicOnly
                                if displayMode == .translationOnly || !store.showArabic {
                                    store.showArabic = true
                                    store.readerDisplayMode = .ayahList
                                    displayMode = .ayahList
                                }
                                if changedStyle {
                                    hifzRevealedWordsByAyah.removeAll()
                                    revealedHifzAyahs.removeAll()
                                }
                            }
                        }
                        if nextStop != .off, hifzVoice.isListening, let s = surah {
                            hifzVoice.retarget(
                                surah: s,
                                ayahNumber: max(1, visibleAyahNumber),
                                style: store.hifzRevealStyle,
                                currentRevealedSteps: 0,
                                isFullyRevealed: false
                            )
                        }
                    }
                ),
                density: .label,
                height: 32
            )
        }
    }

    private func readerStudioLyricsSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let hifzLocked = store.hifzBlurMode.isActive
        return VStack(alignment: .leading, spacing: 4) {
            readerStudioSectionCaption(
                L.m(lang, en: "Audio Text", id: "Teks Audio", nl: "Audiotekst", fr: "Texte audio", de: "Audiotext", zh: "音频同步词句", ja: "オーディオテキスト"),
                tokens: t
            )

            QuranHorizontalWheelPicker(
                options: AudioLyricBarMode.allCases.map {
                    QuranHorizontalWheelOption(value: $0, label: $0.shortTitle(for: lang))
                },
                selection: Binding(
                    get: { hifzLocked ? .off : store.audioLyricBarMode },
                    set: { next in
                        guard !hifzLocked else { return }
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            store.audioLyricBarMode = next
                        }
                    }
                ),
                density: .label,
                height: 32
            )
        }
        .disabled(hifzLocked)
        .opacity(hifzLocked ? 0.42 : 1.0)
    }

    private func readerStudioToolsRow(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        return HStack(spacing: 6) {
            Button {
                guard let surah else { return }
                QuranHaptics.selection()
                if !isInSurahTafsirMode {
                    if displayMode == .mushafPage {
                        tafsirStudyAyahNumber = surah.ayahs.first(where: { $0.page == visiblePageNumber })?.number ?? 1
                    } else {
                        tafsirStudyAyahNumber = max(1, min(surah.ayahCount, visibleAyahNumber))
                    }
                }
                withAnimation(QuranLiquidSpring.islandMorph) {
                    showReaderStudioPopover = false
                    isInSurahTafsirMode.toggle()
                }
            } label: {
                HStack(spacing: 5) {
                    QuranRoundedIcon(glyph: .tafsirBook, size: 13.5, strokeWidth: 1.72)
                        .foregroundStyle(isInSurahTafsirMode ? t.primaryButtonLabel : t.primaryInk)
                    Text(L.tafsirTitle(lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(isInSurahTafsirMode ? t.primaryButtonLabel : t.primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                }
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity)
                .frame(height: 33)
                .background(
                    isInSurahTafsirMode ? t.accent : t.insetSurface,
                    in: Capsule(style: .continuous)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(isInSurahTafsirMode ? Color.clear : t.hairline, lineWidth: 0.75)
                )
            }
            .buttonStyle(.plain)

            Button {
                QuranHaptics.selection()
                showReaderStudioPopover = false
                showReadingSettings = true
            } label: {
                HStack(spacing: 5) {
                    QuranRoundedIcon(glyph: .typeAa, size: 13.5, strokeWidth: 1.72)
                        .foregroundStyle(t.primaryInk)
                    Text(L.sheetDisplay(lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity)
                .frame(height: 33)
                .background(t.insetSurface, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(t.hairline, lineWidth: 0.75)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func readerStudioDropdown(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 8.5) {
            readerStudioModeSection(tokens: t, lang: lang)
            readerStudioHifzSection(tokens: t, lang: lang)
            readerStudioLyricsSection(tokens: t, lang: lang)
            Divider().overlay(t.hairline.opacity(0.60))
            readerStudioToolsRow(tokens: t, lang: lang)
        }
        .padding(11)
        .frame(width: 288)
        .quranGlassCard(cornerRadius: 22)
    }

    private func stepRevealNextHifzUnit(isPageBased: Bool) {
        guard let surah else { return }
        if isPageBased {
            let pages = SurahPageGroupCache.groups(for: surah).map(\.page)
            if let nextPage = pages.first(where: { !revealedHifzPages.contains($0) }) {
                withAnimation(.spring(response: 0.44, dampingFraction: 0.78)) {
                    _ = revealedHifzPages.insert(nextPage)
                }
                if let firstAyahOnPage = surah.ayahs.first(where: { $0.page == nextPage }) {
                    pendingJumpAyahNumber = firstAyahOnPage.number
                }
            }
        } else {
            let startFrom = max(1, visibleAyahNumber)
            let ordered = Array(startFrom...max(startFrom, surah.ayahCount)) + Array(1..<startFrom)
            if let nextAyah = ordered.first(where: { !revealedHifzAyahs.contains($0) }) {
                withAnimation(.spring(response: 0.44, dampingFraction: 0.78)) {
                    _ = revealedHifzAyahs.insert(nextAyah)
                }
                pendingJumpAyahNumber = nextAyah
            }
        }
    }

    private func dismissActiveHighlightStudio() {
        guard textSelection.activeDraft != nil else { return }
        QuranHaptics.light()
        isHighlightNoteFocused = false
        quranDismissKeyboard()
        withAnimation(.interpolatingSpring(mass: 0.40, stiffness: 285, damping: 16.8)) {
            textSelection.clearSelection()
        }
    }

    private func handleCanvasTap() {
        guard Date().timeIntervalSince(lastInlineTapDate) > 0.25 else { return }
        if showReaderStudioPopover {
            withAnimation(QuranLiquidSpring.islandMorph) { showReaderStudioPopover = false }
            return
        }
        if activeTajwidInfo != nil {
            withAnimation(QuranLiquidSpring.dropletPop) { activeTajwidInfo = nil }
            return
        }
        if textSelection.activeDraft != nil {
            dismissActiveHighlightStudio()
        }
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

/// Computes a precise viewport-aligned vertical `UnitPoint` for `targetAyah` inside a multi-verse Mushaf / Continuous-Flow page so verses near the middle or bottom of a long page (such as QS. Al-Baqarah 2:185 on Page 28) always land inside the active reading zone.
fileprivate func readerPageTargetAnchor(targetAyah: Int, in pageAyahs: [Ayah]) -> UnitPoint {
    guard pageAyahs.count > 1,
          let targetIdx = pageAyahs.firstIndex(where: { $0.number == targetAyah }),
          targetIdx > 0 else {
        return UnitPoint(x: 0.5, y: 0.12)
    }
    var precedingWeight = 0
    var totalWeight = 0
    for (idx, item) in pageAyahs.enumerated() {
        let weight = max(24, item.arabic.count)
        if idx < targetIdx {
            precedingWeight += weight
        }
        totalWeight += weight
    }
    guard totalWeight > 0 else { return UnitPoint(x: 0.5, y: 0.14) }
    let fraction = CGFloat(precedingWeight) / CGFloat(totalWeight)
    let clampedY = min(0.80, max(0.14, 0.12 + fraction * 0.72))
    return UnitPoint(x: 0.5, y: clampedY)
}

// MARK: - Mode 1: Vertical Verse List Reader (Balanced Row-by-Row or Continuous Arabic with Tajwid!)

private struct AyahListReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let surah: Surah
    @ObservedObject var activeVerse: QuranActiveVerseState
    let audioPlayer: QuranAudioPlayer
    let forceTranslationOnly: Bool
    let targetAyahNumber: Int?
    var sessionLastReadAyah: Int? = nil
    var onConsumeTargetAyah: (() -> Void)? = nil
    @Binding var pendingJumpAyahNumber: Int?
    @Binding var visiblePageNumber: Int
    @Binding var visibleJuzNumber: Int
    @Binding var visibleAyahNumber: Int
    @Binding var isCondensedDock: Bool
    @Binding var isAutoFollowDetached: Bool
    @Binding var hifzRevealedWordsByAyah: [Int: Int]
    @Binding var revealedHifzAyahs: Set<Int>
    @Binding var revealedHifzTransliterations: Set<Int>
    @Binding var revealedHifzPages: Set<Int>
    @ObservedObject var textSelection: ReaderTextSelectionController
    let onTapCanvas: () -> Void
    let onOpenSurahInfo: () -> Void
    let onSelectAyah: (Ayah) -> Void
    let onSelectTafsir: (Ayah) -> Void
    let onSelectTajwid: (Ayah, TajwidRule, String) -> Void
    let onOpenSurah: (Int) -> Void

    @State private var didAutoScroll: Bool = false
    @State private var exactScrollSettleTask: Task<Void, Never>? = nil
    @State private var isUserScrolling: Bool = false
    @State private var lastUserScrollEndDate: Date = .distantPast
    @State private var lastAutoFollowedPage: Int = 0
    @State private var lastAutoFollowedAyah: Int = 1
    @State private var viewportTracker = ReaderMountedViewportTracker()
    @State private var annotationCache = ReaderSurahAnnotationMemoCache()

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
        let activeAyahInSurah = (activeVerse.surahNumber == surah.number && !activeVerse.isBismillahPrelude) ? activeVerse.ayahNumber : nil
        let arabicHighlights = store.highlightsInSurah(surah.number, layer: .arabic)
        let effectiveSpacing = store.arabicFontChoice.lineSpacingAdjustment(for: store.arabicLineSpacing)
        let groups = pageGroups

        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                // Single flat root LazyVStack (zero nested LazyVStack-inside-eager-VStack height estimation drift on Al-Ma'idah!)
                LazyVStack(spacing: 0) {
                    VStack(spacing: 0) {
                        Color.clear
                            .frame(height: SurahReaderView.readerTopClearanceHeight)
                            .background(QuranDeterministicScrollInsetLocker())

                        SurahHeroHeaderBanner(
                            surah: surah,
                            activeVerse: activeVerse,
                            audioPlayer: audioPlayer,
                            showArabicScript: !isTranslationOnly,
                            onOpenSurahInfo: onOpenSurahInfo,
                            onTapCanvas: onTapCanvas
                        )
                        .padding(.top, 0)
                        .padding(.bottom, isContinuousFlow ? 8 : 10)
                    }
                    .id("surah-hero-top")

                    if isContinuousFlow {
                        let hifzBlursAr = store.hifzBlurMode.blursArabic
                        ForEach(Array(groups.enumerated()), id: \.element.id) { idx, group in
                            let pageHasActiveAudio = (activeAyahInSurah != nil && group.ayahs.contains(where: { $0.number == activeAyahInSurah }))
                            let isPageBlurred = hifzBlursAr && !revealedHifzPages.contains(group.page)
                            let pageHifz = PassageHifzVeilConfig(
                                isEnabled: isPageBlurred,
                                style: store.hifzRevealStyle,
                                revealedWordsByAyah: hifzRevealedWordsByAyah,
                                fullyRevealedAyahs: revealedHifzAyahs
                            )
                            let built = QuranAttributedPassageBuilder.buildArabicPassage(
                                surahNumber: surah.number,
                                ayahs: group.ayahs,
                                font: store.arabicFontChoice.uiFont(size: store.arabicFontSize),
                                markerFont: store.arabicFontChoice.uiFont(size: max(19, store.arabicFontSize - 3)),
                                baseColor: UIColor(t.primaryInk),
                                markerColor: UIColor(t.softGold),
                                bookmarkColor: UIColor(t.accent),
                                activeAyahNumber: (pageHasActiveAudio && store.audioWordSyncEnabled) ? activeAyahInSurah : nil,
                                activeWordPosition: nil,
                                liveWordSyncEnabled: pageHasActiveAudio && store.audioWordSyncEnabled,
                                lineSpacing: effectiveSpacing,
                                isDark: isDark,
                                showTajwid: store.showTajwid,
                                bookmarkedAyahNumbers: bookmarkedNumbersInSurah,
                                highlights: arabicHighlights,
                                activeDraft: textSelection.activeDraft?.layer == .arabic ? textSelection.activeDraft : nil,
                                hifzVeil: pageHifz
                            )
                            VStack(spacing: 12) {
                                if idx > 0 {
                                    pageDivider(page: group.page, juz: group.juz, tokens: t, lang: lang)
                                        .contentShape(Rectangle())
                                        .onTapGesture(perform: onTapCanvas)
                                }

                                QuranSelectableTextView(
                                    surahNumber: surah.number,
                                    layer: .arabic,
                                    attributedText: built.attributed,
                                    segments: built.segments,
                                    activeAudioWordRange: built.activeWordRange,
                                    liveAudioWordSpans: built.liveWordSpans,
                                    audioScrubber: (built.liveWordSpans != nil || built.activeWordRange != nil) ? audioPlayer.scrubber : nil,
                                    fingerprint: built.fingerprint,
                                    layoutFingerprint: built.layoutFingerprint,
                                    selectionTint: t.accent,
                                    isDark: isDark,
                                    hifzVeilActive: isPageBlurred,
                                    onAdvanceHifzWord: { aNum, steps in
                                        guard let aObj = group.ayahs.first(where: { $0.number == aNum }) else { return }
                                        advanceHifzWordsInAyah(
                                            ayah: aObj,
                                            steps: steps,
                                            mode: store.hifzBlurMode,
                                            style: store.hifzRevealStyle,
                                            language: lang,
                                            revealedWordsByAyah: &hifzRevealedWordsByAyah,
                                            revealedAyahs: &revealedHifzAyahs
                                        )
                                    },
                                    selectionController: textSelection,
                                    onTapHighlight: { hid in
                                        if let h = store.textHighlights.first(where: { $0.id == hid }) {
                                            withAnimation(QuranLiquidSpring.morph) {
                                                textSelection.openExistingHighlight(h)
                                            }
                                        }
                                    },
                                    onTapTajwid: { aNum, rule, snippet in
                                        if let aObj = group.ayahs.first(where: { $0.number == aNum }) {
                                            onSelectTajwid(aObj, rule, snippet)
                                        }
                                    },
                                    onTapAyah: { aNum in
                                        if let aObj = group.ayahs.first(where: { $0.number == aNum }) {
                                            onSelectAyah(aObj)
                                        }
                                    },
                                    onTapEmptyCanvas: onTapCanvas
                                )
                                .onAppear {
                                    guard isUserScrolling && isCondensedDock else { return }
                                    if visiblePageNumber != group.page { visiblePageNumber = group.page }
                                    if visibleJuzNumber != group.juz { visibleJuzNumber = group.juz }
                                    if let first = group.ayahs.first, visibleAyahNumber != first.number {
                                        visibleAyahNumber = first.number
                                    }
                                }
                            }
                            .padding(.horizontal, 22)
                            .padding(.top, idx == 0 ? 10 : 18)
                            .id("page-\(group.page)")
                        }
                    } else {
                        let arabicUIFont = store.arabicFontChoice.uiFont(size: store.arabicFontSize)
                        let wbwArabicFont = store.arabicFontChoice.swiftUIFont(size: max(18, store.arabicFontSize - 2))
                        let markerUIFont = store.arabicFontChoice.uiFont(size: max(18, store.arabicFontSize - 3))
                        let transSize = store.translationFontSize
                        let showTrans = store.showTranslation
                        let showTranslit = store.showTransliteration
                        let showTajwid = store.showTajwid
                        let showWBW = store.showWordByWord && !isTranslationOnly
                        let hifzMode = store.hifzBlurMode
                        let lastReadAyah = sessionLastReadAyah
                        let _ = annotationCache.resolve(
                            surah: surah,
                            language: lang,
                            bookmarks: store.bookmarks,
                            highlights: store.textHighlights
                        )
                        let bookmarksByAyah = annotationCache.bookmarksByAyah

                        ForEach(surah.ayahs) { ayah in
                            let isAudioActive = (activeAyahInSurah == ayah.number)
                            let entry = bookmarksByAyah[ayah.number]
                            let isLastRead = (lastReadAyah == ayah.number)
                            let revealedWordSteps = hifzRevealedWordsByAyah[ayah.number] ?? 0
                            let isRevealed = revealedHifzAyahs.contains(ayah.number)
                            let isTranslitRevealed = revealedHifzTransliterations.contains(ayah.number)
                            let rowArabicHighlights = annotationCache.arabicByAyah[ayah.number] ?? []
                            let rowTransHighlights = annotationCache.translationByAyah[ayah.number] ?? []
                            let rowAllHighlights = annotationCache.allByAyah[ayah.number] ?? []

                            VStack(spacing: 0) {
                                ReaderActiveWordSyncScope(
                                    wordSync: audioPlayer.wordSync,
                                    isEnabled: isAudioActive && store.audioWordSyncEnabled && showWBW
                                ) { liveWordPos in
                                    AyahRowView(
                                        surahNumber: surah.number,
                                        ayah: ayah,
                                        language: lang,
                                        arabicUIFont: arabicUIFont,
                                        wbwArabicFont: wbwArabicFont,
                                        markerUIFont: markerUIFont,
                                        translationFontSize: transSize,
                                        showArabic: !isTranslationOnly,
                                        showWordByWord: showWBW,
                                        showTranslation: isTranslationOnly ? true : showTrans,
                                        showTransliteration: showTranslit,
                                        showTajwid: showTajwid,
                                        hifzBlurMode: hifzMode,
                                        hifzRevealStyle: store.hifzRevealStyle,
                                        hifzRevealedWordSteps: revealedWordSteps,
                                        isHifzRevealed: isRevealed,
                                        isTransliterationRevealed: isTranslitRevealed,
                                        onAdvanceHifzWords: { steps in
                                            advanceHifzWordsInAyah(
                                                ayah: ayah,
                                                steps: steps,
                                                mode: hifzMode,
                                                style: store.hifzRevealStyle,
                                                language: lang,
                                                revealedWordsByAyah: &hifzRevealedWordsByAyah,
                                                revealedAyahs: &revealedHifzAyahs
                                            )
                                        },
                                        onToggleHifzReveal: {
                                            QuranHaptics.selection()
                                            withAnimation(QuranLiquidSpring.morph) {
                                                if isRevealed {
                                                    hifzRevealedWordsByAyah.removeValue(forKey: ayah.number)
                                                    revealedHifzAyahs.remove(ayah.number)
                                                    revealedHifzTransliterations.remove(ayah.number)
                                                } else {
                                                    revealedHifzAyahs.insert(ayah.number)
                                                }
                                            }
                                        },
                                        onToggleTransliterationReveal: {
                                            QuranHaptics.selection()
                                            withAnimation(QuranLiquidSpring.morph) {
                                                if isTranslitRevealed {
                                                    revealedHifzTransliterations.remove(ayah.number)
                                                } else {
                                                    revealedHifzTransliterations.insert(ayah.number)
                                                }
                                            }
                                        },
                                        isAudioActive: isAudioActive,
                                        hasActiveAudioInSurah: activeAyahInSurah != nil,
                                        audioPlayer: audioPlayer,
                                        wordSyncEnabled: store.audioWordSyncEnabled,
                                        activeWordPosition: liveWordPos,
                                        audioScrubber: (isAudioActive && store.audioWordSyncEnabled) ? audioPlayer.scrubber : nil,
                                        isDark: isDark,
                                        entry: entry,
                                        isLastRead: isLastRead,
                                        effectiveArabicLineSpacing: effectiveSpacing,
                                        arabicHighlights: rowArabicHighlights,
                                        translationHighlights: rowTransHighlights,
                                        allAyahHighlights: rowAllHighlights,
                                        textSelection: textSelection,
                                        onTapWord: { pos in audioPlayer.seekToWord(position: pos) },
                                        onTapHighlight: { hid in
                                            if let h = store.textHighlights.first(where: { $0.id == hid }) {
                                                withAnimation(QuranLiquidSpring.morph) {
                                                    textSelection.openExistingHighlight(h)
                                                }
                                            }
                                        },
                                        onSelectAyah: { onSelectAyah(ayah) },
                                        onSelectTajwid: { rule, snippet in onSelectTajwid(ayah, rule, snippet) }
                                    )
                                }

                                if ayah.number < surah.ayahCount {
                                    Divider()
                                        .overlay(t.hairline.opacity(0.75))
                                        .padding(.horizontal, 20)
                                }
                            }
                            .id(ayah.number)
                            .onAppear {
                                viewportTracker.mountedAyahs.insert(ayah.number)
                                guard isUserScrolling && isCondensedDock else { return }
                                let focusAyah = viewportTracker.readingFocusAyah(fallback: ayah.number)
                                if visibleAyahNumber != focusAyah { visibleAyahNumber = focusAyah }
                                if let fObj = repository.ayah(surah: surah.number, ayah: focusAyah) {
                                    if visiblePageNumber != fObj.page { visiblePageNumber = fObj.page }
                                    if visibleJuzNumber != fObj.juz { visibleJuzNumber = fObj.juz }
                                } else {
                                    if visiblePageNumber != ayah.page { visiblePageNumber = ayah.page }
                                    if visibleJuzNumber != ayah.juz { visibleJuzNumber = ayah.juz }
                                }
                            }
                            .onDisappear {
                                viewportTracker.mountedAyahs.remove(ayah.number)
                                guard isUserScrolling && isCondensedDock else { return }
                                let focusAyah = viewportTracker.readingFocusAyah(fallback: visibleAyahNumber)
                                if visibleAyahNumber != focusAyah,
                                   let fObj = repository.ayah(surah: surah.number, ayah: focusAyah) {
                                    visibleAyahNumber = focusAyah
                                    if visiblePageNumber != fObj.page { visiblePageNumber = fObj.page }
                                    if visibleJuzNumber != fObj.juz { visibleJuzNumber = fObj.juz }
                                }
                            }
                        }
                    }

                    SurahFooterNavigation(surahNumber: surah.number, onOpenSurah: onOpenSurah)
                        .padding(.horizontal, 18)
                        .padding(.top, 22)
                        .padding(.bottom, SurahReaderView.snugReaderContentBottomPadding)
                }
                .quranAdaptiveCanvasColumn(maxWidth: QuranDeviceMetrics.readerColumnMaxWidth)
            }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting {
                    isUserScrolling = true
                    if activeVerse.surahNumber == surah.number && activeVerse.hasActiveTrack {
                        isAutoFollowDetached = true
                    }
                } else if phase == .decelerating {
                    isUserScrolling = true
                } else if phase == .idle {
                    if isUserScrolling {
                        lastUserScrollEndDate = Date()
                    }
                    isUserScrolling = false
                }
            }
            .quranReaderScrollTopClearance()
            .quranStatusBarScrollBlur()
            .modifier(ReaderDockScrollCondenseModifier(isCondensed: $isCondensedDock))
            .onChange(of: isCondensedDock) { _, condensed in
                if !condensed && (activeVerse.surahNumber != surah.number || !audioPlayer.isPlaying || isAutoFollowDetached) {
                    if visibleAyahNumber != 1 { visibleAyahNumber = 1 }
                    if visiblePageNumber != surah.startPage { visiblePageNumber = surah.startPage }
                    if visibleJuzNumber != surah.startJuz { visibleJuzNumber = surah.startJuz }
                }
            }
            .task(id: "\(surah.number)-\(lang.rawValue)-\(store.showWordByWord)") {
                if store.showWordByWord && !isTranslationOnly {
                    await QuranWordByWordService.shared.ensureChapterLoaded(surah: surah.number, language: lang)
                }
            }
            .onAppear {
                let pendingTarget = targetAyahNumber
                onConsumeTargetAyah?()
                lastAutoFollowedPage = visiblePageNumber
                lastAutoFollowedAyah = max(1, pendingTarget ?? 1)
                if let target = pendingTarget, target > 1, !didAutoScroll {
                    didAutoScroll = true
                    scheduleExactAyahJump(to: target, proxy: proxy, animated: false)
                }
            }
            .onDisappear {
                exactScrollSettleTask?.cancel()
                exactScrollSettleTask = nil
            }
            .onChange(of: activeVerse.autoAdvanceTick) { _, _ in
                guard activeVerse.surahNumber == surah.number,
                      !activeVerse.isBismillahPrelude,
                      let activeAyah = activeVerse.ayahNumber,
                      !isUserScrolling,
                      !isAutoFollowDetached,
                      Date().timeIntervalSince(lastUserScrollEndDate) > 2.0 else { return }
                if isContinuousFlow {
                    guard let aObj = repository.ayah(surah: surah.number, ayah: activeAyah),
                          aObj.page != visiblePageNumber,
                          aObj.page != lastAutoFollowedPage else { return }
                    lastAutoFollowedPage = aObj.page
                    withAnimation(QuranLiquidSpring.viscous) {
                        proxy.scrollTo("page-\(aObj.page)", anchor: UnitPoint(x: 0.5, y: 0.14))
                    }
                } else {
                    guard activeAyah != lastAutoFollowedAyah else { return }
                    lastAutoFollowedAyah = activeAyah
                    if activeAyah <= 2 && !isCondensedDock { return }
                    withAnimation(QuranLiquidSpring.viscous) {
                        proxy.scrollTo(activeAyah, anchor: UnitPoint(x: 0.5, y: 0.18))
                    }
                }
            }
            .onChange(of: surah.number) { _, _ in
                exactScrollSettleTask?.cancel()
                viewportTracker.mountedAyahs.removeAll()
                let pendingTarget = targetAyahNumber
                onConsumeTargetAyah?()
                if let target = pendingTarget, target > 1 {
                    scheduleExactAyahJump(to: target, proxy: proxy, animated: false)
                } else {
                    lastAutoFollowedPage = surah.startPage
                    lastAutoFollowedAyah = 1
                    withAnimation(QuranLiquidSpring.viscous) {
                        proxy.scrollTo("surah-hero-top", anchor: .top)
                    }
                }
            }
            .onChange(of: pendingJumpAyahNumber) { _, targetAyah in
                guard let targetAyah else { return }
                pendingJumpAyahNumber = nil
                isAutoFollowDetached = false
                scheduleExactAyahJump(to: targetAyah, proxy: proxy, animated: true)
            }
        }
    }

    private func scheduleExactAyahJump(to rawTarget: Int, proxy: ScrollViewProxy, animated: Bool) {
        exactScrollSettleTask?.cancel()
        let clamped = min(surah.ayahCount, max(1, rawTarget))
        lastAutoFollowedAyah = clamped
        visibleAyahNumber = clamped

        let ayahObj = repository.ayah(surah: surah.number, ayah: clamped)
        if let ayahObj {
            visiblePageNumber = ayahObj.page
            visibleJuzNumber = ayahObj.juz
            lastAutoFollowedPage = ayahObj.page
        }
        if clamped > 2 && !isCondensedDock {
            isCondensedDock = true
        }

        let groups = pageGroups
        let continuous = isContinuousFlow
        let startPage = surah.startPage

        func executeScroll(useSpring: Bool) {
            guard !isUserScrolling else { return }
            let action = {
                if clamped <= 1 {
                    proxy.scrollTo("surah-hero-top", anchor: .top)
                } else if continuous, let ayahObj {
                    if ayahObj.page == startPage && clamped <= 3 {
                        proxy.scrollTo("surah-hero-top", anchor: .top)
                    } else {
                        let pageAyahs = groups.first(where: { $0.page == ayahObj.page })?.ayahs ?? []
                        let anchor = readerPageTargetAnchor(targetAyah: clamped, in: pageAyahs)
                        proxy.scrollTo("page-\(ayahObj.page)", anchor: anchor)
                    }
                } else {
                    proxy.scrollTo(clamped, anchor: UnitPoint(x: 0.5, y: 0.14))
                }
            }
            if useSpring {
                withAnimation(QuranLiquidSpring.viscous, action)
            } else {
                var tx = Transaction()
                tx.disablesAnimations = true
                withTransaction(tx, action)
            }
        }

        exactScrollSettleTask = Task { @MainActor in
            await Task.yield()
            guard !Task.isCancelled else { return }
            executeScroll(useSpring: animated)

            // Second & third layout-settled passes overcome LazyVStack cell height estimation drift on deep ayahs (e.g., Al-Baqarah 2:185)!
            guard clamped > 4 else { return }
            try? await Task.sleep(nanoseconds: 55_000_000)
            guard !Task.isCancelled, !isUserScrolling else { return }
            executeScroll(useSpring: false)

            try? await Task.sleep(nanoseconds: 85_000_000)
            guard !Task.isCancelled, !isUserScrolling else { return }
            if continuous || !viewportTracker.mountedAyahs.contains(clamped) || clamped > 30 {
                executeScroll(useSpring: false)
            }
        }
    }

    private func pageDivider(page: Int, juz: Int, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 12) {
            Rectangle().fill(t.hairline).frame(height: 0.75)
            Text("\(L.page(lang)) \(page) · \(L.juzNumber(lang, juz))")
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
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let surah: Surah
    @ObservedObject var activeVerse: QuranActiveVerseState
    let audioPlayer: QuranAudioPlayer
    let targetAyahNumber: Int?
    var onConsumeTargetAyah: (() -> Void)? = nil
    @Binding var pendingJumpAyahNumber: Int?
    @Binding var visiblePageNumber: Int
    @Binding var visibleJuzNumber: Int
    @Binding var isCondensedDock: Bool
    @Binding var isAutoFollowDetached: Bool
    @Binding var hifzRevealedWordsByAyah: [Int: Int]
    @Binding var revealedHifzAyahs: Set<Int>
    @Binding var revealedHifzPages: Set<Int>
    @ObservedObject var textSelection: ReaderTextSelectionController
    let onTapCanvas: () -> Void
    let onOpenSurahInfo: () -> Void
    let onSelectAyah: (Ayah) -> Void
    let onSelectTajwid: (Ayah, TajwidRule, String) -> Void
    let onOpenSurah: (Int) -> Void

    @State private var didAutoScroll: Bool = false
    @State private var exactMushafScrollTask: Task<Void, Never>? = nil
    @State private var isUserScrolling: Bool = false
    @State private var lastUserScrollEndDate: Date = .distantPast
    @State private var lastAutoFollowedPage: Int = 0

    private var pageGroups: [SurahPageGroup] { SurahPageGroupCache.groups(for: surah) }

    private var bookmarkedNumbersInSurah: Set<Int> {
        Set(store.bookmarks.filter { $0.surahNumber == surah.number && $0.isBookmarked }.map(\.ayahNumber))
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let activeAyahInSurah = (activeVerse.surahNumber == surah.number && !activeVerse.isBismillahPrelude) ? activeVerse.ayahNumber : nil
        let arabicHighlights = store.highlightsInSurah(surah.number, layer: .arabic)
        let effectiveSpacing = store.arabicFontChoice.lineSpacingAdjustment(for: store.arabicLineSpacing)
        let groups = pageGroups

        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    VStack(spacing: 0) {
                        Color.clear
                            .frame(height: SurahReaderView.readerTopClearanceHeight)
                            .background(QuranDeterministicScrollInsetLocker())

                        SurahHeroHeaderBanner(
                            surah: surah,
                            activeVerse: activeVerse,
                            audioPlayer: audioPlayer,
                            showArabicScript: true,
                            onOpenSurahInfo: onOpenSurahInfo,
                            onTapCanvas: onTapCanvas
                        )
                        .padding(.top, 0)
                        .padding(.bottom, 10)
                    }
                    .id("surah-hero-top")

                    ForEach(Array(groups.enumerated()), id: \.element.id) { idx, group in
                        let pageHasActiveAudio = (activeAyahInSurah != nil && group.ayahs.contains(where: { $0.number == activeAyahInSurah }))
                        let isPageBlurred = store.hifzBlurMode.blursArabic && !revealedHifzPages.contains(group.page)
                        let pageHifz = PassageHifzVeilConfig(
                            isEnabled: isPageBlurred,
                            style: store.hifzRevealStyle,
                            revealedWordsByAyah: hifzRevealedWordsByAyah,
                            fullyRevealedAyahs: revealedHifzAyahs
                        )
                        let built = QuranAttributedPassageBuilder.buildArabicPassage(
                            surahNumber: surah.number,
                            ayahs: group.ayahs,
                            font: store.arabicFontChoice.uiFont(size: store.arabicFontSize),
                            markerFont: store.arabicFontChoice.uiFont(size: max(19, store.arabicFontSize - 3)),
                            baseColor: UIColor(t.primaryInk),
                            markerColor: UIColor(t.softGold),
                            bookmarkColor: UIColor(t.accent),
                            activeAyahNumber: (pageHasActiveAudio && store.audioWordSyncEnabled) ? activeAyahInSurah : nil,
                            activeWordPosition: nil,
                            liveWordSyncEnabled: pageHasActiveAudio && store.audioWordSyncEnabled,
                            lineSpacing: effectiveSpacing,
                            isDark: isDark,
                            showTajwid: store.showTajwid,
                            bookmarkedAyahNumbers: bookmarkedNumbersInSurah,
                            highlights: arabicHighlights,
                            activeDraft: textSelection.activeDraft?.layer == .arabic ? textSelection.activeDraft : nil,
                            hifzVeil: pageHifz
                        )

                        VStack(spacing: 14) {
                            if idx > 0 {
                                HStack(spacing: 12) {
                                    Rectangle().fill(t.hairline).frame(height: 0.75)
                                    Text("\(L.page(lang)) \(group.page) · \(L.juzNumber(lang, group.juz))")
                                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk.opacity(0.78))
                                        .fixedSize()
                                    Rectangle().fill(t.hairline).frame(height: 0.75)
                                }
                                .padding(.top, 4)
                                .contentShape(Rectangle())
                                .onTapGesture(perform: onTapCanvas)
                            }

                            QuranSelectableTextView(
                                surahNumber: surah.number,
                                layer: .arabic,
                                attributedText: built.attributed,
                                segments: built.segments,
                                activeAudioWordRange: built.activeWordRange,
                                liveAudioWordSpans: built.liveWordSpans,
                                audioScrubber: (built.liveWordSpans != nil || built.activeWordRange != nil) ? audioPlayer.scrubber : nil,
                                fingerprint: built.fingerprint,
                                layoutFingerprint: built.layoutFingerprint,
                                selectionTint: t.accent,
                                isDark: isDark,
                                hifzVeilActive: isPageBlurred,
                                onAdvanceHifzWord: { aNum, steps in
                                    guard let aObj = group.ayahs.first(where: { $0.number == aNum }) else { return }
                                    advanceHifzWordsInAyah(
                                        ayah: aObj,
                                        steps: steps,
                                        mode: store.hifzBlurMode,
                                        style: store.hifzRevealStyle,
                                        language: lang,
                                        revealedWordsByAyah: &hifzRevealedWordsByAyah,
                                        revealedAyahs: &revealedHifzAyahs
                                    )
                                },
                                selectionController: textSelection,
                                onTapHighlight: { hid in
                                    if let h = store.textHighlights.first(where: { $0.id == hid }) {
                                        withAnimation(QuranLiquidSpring.morph) {
                                            textSelection.openExistingHighlight(h)
                                        }
                                    }
                                },
                                onTapTajwid: { aNum, rule, snippet in
                                    if let aObj = group.ayahs.first(where: { $0.number == aNum }) {
                                        onSelectTajwid(aObj, rule, snippet)
                                    }
                                },
                                onTapAyah: { aNum in
                                    if let aObj = group.ayahs.first(where: { $0.number == aNum }) {
                                        onSelectAyah(aObj)
                                    }
                                },
                                onTapEmptyCanvas: onTapCanvas
                            )
                            .onAppear {
                                guard isUserScrolling && isCondensedDock else { return }
                                if visiblePageNumber != group.page { visiblePageNumber = group.page }
                                if visibleJuzNumber != group.juz { visibleJuzNumber = group.juz }
                            }
                        }
                        .padding(.horizontal, 22)
                        .padding(.top, idx == 0 ? 10 : 20)
                        .padding(.bottom, idx == groups.count - 1 ? 16 : 0)
                        .id("mushaf-page-\(group.page)")
                    }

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
                        .padding(.bottom, SurahReaderView.snugReaderContentBottomPadding)
                }
                .quranAdaptiveCanvasColumn(maxWidth: QuranDeviceMetrics.readerColumnMaxWidth)
            }
            .background {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onTapCanvas)
            }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting {
                    isUserScrolling = true
                    if activeVerse.surahNumber == surah.number && activeVerse.hasActiveTrack {
                        isAutoFollowDetached = true
                    }
                } else if phase == .decelerating {
                    isUserScrolling = true
                } else if phase == .idle {
                    if isUserScrolling {
                        lastUserScrollEndDate = Date()
                    }
                    isUserScrolling = false
                }
            }
            .quranReaderScrollTopClearance()
            .quranStatusBarScrollBlur()
            .modifier(ReaderDockScrollCondenseModifier(isCondensed: $isCondensedDock))
            .onChange(of: isCondensedDock) { _, condensed in
                if !condensed && (activeVerse.surahNumber != surah.number || !audioPlayer.isPlaying || isAutoFollowDetached) {
                    if visiblePageNumber != surah.startPage { visiblePageNumber = surah.startPage }
                    if visibleJuzNumber != surah.startJuz { visibleJuzNumber = surah.startJuz }
                }
            }
            .onAppear {
                let pendingTarget = targetAyahNumber
                onConsumeTargetAyah?()
                visiblePageNumber = surah.startPage
                visibleJuzNumber = surah.startJuz
                lastAutoFollowedPage = surah.startPage
                if let target = pendingTarget, target > 1, !didAutoScroll {
                    didAutoScroll = true
                    scheduleExactMushafJump(to: target, proxy: proxy, animated: false)
                }
            }
            .onDisappear {
                exactMushafScrollTask?.cancel()
                exactMushafScrollTask = nil
            }
            .onChange(of: activeVerse.autoAdvanceTick) { _, _ in
                guard activeVerse.surahNumber == surah.number,
                      !activeVerse.isBismillahPrelude,
                      let activeAyah = activeVerse.ayahNumber,
                      !isUserScrolling,
                      !isAutoFollowDetached,
                      Date().timeIntervalSince(lastUserScrollEndDate) > 2.0,
                      let aObj = repository.ayah(surah: surah.number, ayah: activeAyah),
                      aObj.page != visiblePageNumber,
                      aObj.page != lastAutoFollowedPage else { return }
                lastAutoFollowedPage = aObj.page
                withAnimation(QuranLiquidSpring.viscous) {
                    proxy.scrollTo("mushaf-page-\(aObj.page)", anchor: UnitPoint(x: 0.5, y: 0.14))
                }
            }
            .onChange(of: surah.number) { _, _ in
                exactMushafScrollTask?.cancel()
                let pendingTarget = targetAyahNumber
                onConsumeTargetAyah?()
                if let target = pendingTarget, target > 1 {
                    scheduleExactMushafJump(to: target, proxy: proxy, animated: false)
                } else if let first = pageGroups.first {
                    visiblePageNumber = first.page
                    visibleJuzNumber = first.juz
                    lastAutoFollowedPage = first.page
                    withAnimation(QuranLiquidSpring.viscous) {
                        proxy.scrollTo("surah-hero-top", anchor: .top)
                    }
                }
            }
            .onChange(of: pendingJumpAyahNumber) { _, targetAyah in
                guard let targetAyah else { return }
                pendingJumpAyahNumber = nil
                isAutoFollowDetached = false
                scheduleExactMushafJump(to: targetAyah, proxy: proxy, animated: true)
            }
        }
    }

    private func scheduleExactMushafJump(to rawTarget: Int, proxy: ScrollViewProxy, animated: Bool) {
        exactMushafScrollTask?.cancel()
        let clamped = min(surah.ayahCount, max(1, rawTarget))
        guard let aObj = repository.ayah(surah: surah.number, ayah: clamped) else { return }
        visiblePageNumber = aObj.page
        visibleJuzNumber = aObj.juz
        lastAutoFollowedPage = aObj.page
        if (aObj.page > surah.startPage || clamped > 3) && !isCondensedDock {
            isCondensedDock = true
        }
        let groups = pageGroups
        let startPage = surah.startPage
        let pageAyahs = groups.first(where: { $0.page == aObj.page })?.ayahs ?? []
        let anchor = readerPageTargetAnchor(targetAyah: clamped, in: pageAyahs)

        func executeScroll(useSpring: Bool) {
            guard !isUserScrolling else { return }
            let action = {
                if aObj.page == startPage && clamped <= 3 {
                    proxy.scrollTo("surah-hero-top", anchor: .top)
                } else {
                    proxy.scrollTo("mushaf-page-\(aObj.page)", anchor: anchor)
                }
            }
            if useSpring {
                withAnimation(QuranLiquidSpring.viscous, action)
            } else {
                var tx = Transaction()
                tx.disablesAnimations = true
                withTransaction(tx, action)
            }
        }

        exactMushafScrollTask = Task { @MainActor in
            await Task.yield()
            guard !Task.isCancelled else { return }
            executeScroll(useSpring: animated)

            guard aObj.page > startPage || clamped > 3 else { return }
            try? await Task.sleep(nanoseconds: 65_000_000)
            guard !Task.isCancelled, !isUserScrolling else { return }
            executeScroll(useSpring: false)
        }
    }
}

// MARK: - Mode 3: Continuous Mushaf-Style Full Translation Flow Reader (Pure Book Prose + Translated Surah Titles!)

private struct MushafTranslationFlowReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let surah: Surah
    @ObservedObject var activeVerse: QuranActiveVerseState
    let audioPlayer: QuranAudioPlayer
    let targetAyahNumber: Int?
    var onConsumeTargetAyah: (() -> Void)? = nil
    @Binding var pendingJumpAyahNumber: Int?
    @Binding var visiblePageNumber: Int
    @Binding var visibleJuzNumber: Int
    @Binding var visibleAyahNumber: Int
    @Binding var isCondensedDock: Bool
    @Binding var isAutoFollowDetached: Bool
    @Binding var hifzRevealedWordsByAyah: [Int: Int]
    @Binding var revealedHifzAyahs: Set<Int>
    @Binding var revealedHifzPages: Set<Int>
    @ObservedObject var textSelection: ReaderTextSelectionController
    let onTapCanvas: () -> Void
    let onOpenSurahInfo: () -> Void
    let onSelectAyah: (Ayah) -> Void
    let onOpenSurah: (Int) -> Void

    @State private var didAutoScroll: Bool = false
    @State private var exactTranslationScrollTask: Task<Void, Never>? = nil
    @State private var isUserScrolling: Bool = false
    @State private var lastUserScrollEndDate: Date = .distantPast
    @State private var lastAutoFollowedPage: Int = 0

    private var pageGroups: [SurahPageGroup] { SurahPageGroupCache.groups(for: surah) }

    private var bookmarkedNumbersInSurah: Set<Int> {
        Set(store.bookmarks.filter { $0.surahNumber == surah.number && $0.isBookmarked }.map(\.ayahNumber))
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let activeAyahInSurah = (activeVerse.surahNumber == surah.number && !activeVerse.isBismillahPrelude) ? activeVerse.ayahNumber : nil
        let transLayer = HighlightTextLayer.translation(for: lang)
        let transHighlights = store.highlightsInSurah(surah.number, layer: transLayer)
        let groups = pageGroups
        let wbwService = QuranWordByWordService.shared
        let _ = wbwService.revision

        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    VStack(spacing: 0) {
                        Color.clear
                            .frame(height: SurahReaderView.readerTopClearanceHeight)
                            .background(QuranDeterministicScrollInsetLocker())

                        SurahHeroHeaderBanner(
                            surah: surah,
                            activeVerse: activeVerse,
                            audioPlayer: audioPlayer,
                            showArabicScript: false,
                            onOpenSurahInfo: onOpenSurahInfo,
                            onTapCanvas: onTapCanvas
                        )
                        .padding(.top, 0)
                        .padding(.bottom, 12)
                    }
                    .id("surah-hero-top")

                    ForEach(Array(groups.enumerated()), id: \.element.id) { idx, group in
                        let pageHasActiveAudio = (activeAyahInSurah != nil && group.ayahs.contains(where: { $0.number == activeAyahInSurah }))
                        let isPageBlurred = store.hifzBlurMode.blursTranslation && !revealedHifzPages.contains(group.page)
                        let wbwMap: [Int: [QuranWordItem]] = {
                            guard pageHasActiveAudio && store.audioWordSyncEnabled,
                                  let activeAyahInSurah,
                                  let aObj = group.ayahs.first(where: { $0.number == activeAyahInSurah }) else { return [:] }
                            return [activeAyahInSurah: wbwService.words(surah: surah.number, ayah: aObj, language: lang)]
                        }()
                        let pageHifz = PassageHifzVeilConfig(
                            isEnabled: isPageBlurred,
                            style: store.hifzRevealStyle,
                            revealedWordsByAyah: hifzRevealedWordsByAyah,
                            fullyRevealedAyahs: revealedHifzAyahs
                        )
                        let built = QuranAttributedPassageBuilder.buildTranslationPassage(
                            surahNumber: surah.number,
                            ayahs: group.ayahs,
                            language: lang,
                            includeInlineMarkers: true,
                            fontSize: max(16.0, store.translationFontSize + 1.5),
                            baseColor: UIColor(t.primaryInk.opacity(0.94)),
                            markerColor: UIColor(t.softGold),
                            bookmarkColor: UIColor(t.accent),
                            activeAyahNumber: (pageHasActiveAudio && store.audioWordSyncEnabled) ? activeAyahInSurah : nil,
                            activeWordPosition: nil,
                            liveWordSyncEnabled: pageHasActiveAudio && store.audioWordSyncEnabled,
                            wbwWordsByAyah: wbwMap,
                            lineSpacing: 7.5,
                            isDark: isDark,
                            bookmarkedAyahNumbers: bookmarkedNumbersInSurah,
                            highlights: transHighlights,
                            activeDraft: textSelection.activeDraft?.layer == transLayer ? textSelection.activeDraft : nil,
                            hifzVeil: pageHifz
                        )

                        VStack(alignment: .leading, spacing: 14) {
                            if idx > 0 {
                                HStack(spacing: 12) {
                                    Rectangle().fill(t.hairline).frame(height: 0.75)
                                    Text("\(L.page(lang)) \(group.page) · \(L.juzNumber(lang, group.juz))")
                                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk.opacity(0.78))
                                        .fixedSize()
                                    Rectangle().fill(t.hairline).frame(height: 0.75)
                                }
                                .padding(.top, 2)
                                .contentShape(Rectangle())
                                .onTapGesture(perform: onTapCanvas)
                            }

                            QuranSelectableTextView(
                                surahNumber: surah.number,
                                layer: transLayer,
                                attributedText: built.attributed,
                                segments: built.segments,
                                activeAudioWordRange: built.activeWordRange,
                                liveAudioWordSpans: built.liveWordSpans,
                                audioScrubber: (built.liveWordSpans != nil || built.activeWordRange != nil) ? audioPlayer.scrubber : nil,
                                fingerprint: built.fingerprint,
                                layoutFingerprint: built.layoutFingerprint,
                                selectionTint: t.accent,
                                isDark: isDark,
                                hifzVeilActive: isPageBlurred,
                                onAdvanceHifzWord: { aNum, steps in
                                    guard let aObj = group.ayahs.first(where: { $0.number == aNum }) else { return }
                                    advanceHifzWordsInAyah(
                                        ayah: aObj,
                                        steps: steps,
                                        mode: store.hifzBlurMode,
                                        style: store.hifzRevealStyle,
                                        language: lang,
                                        revealedWordsByAyah: &hifzRevealedWordsByAyah,
                                        revealedAyahs: &revealedHifzAyahs
                                    )
                                },
                                selectionController: textSelection,
                                onTapHighlight: { hid in
                                    if let h = store.textHighlights.first(where: { $0.id == hid }) {
                                        withAnimation(QuranLiquidSpring.morph) {
                                            textSelection.openExistingHighlight(h)
                                        }
                                    }
                                },
                                onTapTajwid: nil,
                                onTapAyah: { aNum in
                                    if let aObj = group.ayahs.first(where: { $0.number == aNum }) {
                                        onSelectAyah(aObj)
                                    }
                                },
                                onTapEmptyCanvas: onTapCanvas
                            )
                            .onAppear {
                                guard isUserScrolling && isCondensedDock else { return }
                                if visiblePageNumber != group.page { visiblePageNumber = group.page }
                                if visibleJuzNumber != group.juz { visibleJuzNumber = group.juz }
                                if let first = group.ayahs.first, visibleAyahNumber != first.number {
                                    visibleAyahNumber = first.number
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, idx == 0 ? 8 : 22)
                        .padding(.bottom, idx == groups.count - 1 ? 18 : 0)
                        .id("trans-page-\(group.page)")
                    }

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
                    .padding(.bottom, SurahReaderView.snugReaderContentBottomPadding)
                }
                .quranAdaptiveCanvasColumn(maxWidth: QuranDeviceMetrics.readerColumnMaxWidth)
            }
            .background {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onTapCanvas)
            }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting {
                    isUserScrolling = true
                    if activeVerse.surahNumber == surah.number && activeVerse.hasActiveTrack {
                        isAutoFollowDetached = true
                    }
                } else if phase == .decelerating {
                    isUserScrolling = true
                } else if phase == .idle {
                    if isUserScrolling {
                        lastUserScrollEndDate = Date()
                    }
                    isUserScrolling = false
                }
            }
            .quranReaderScrollTopClearance()
            .quranStatusBarScrollBlur()
            .modifier(ReaderDockScrollCondenseModifier(isCondensed: $isCondensedDock))
            .onChange(of: isCondensedDock) { _, condensed in
                if !condensed && (activeVerse.surahNumber != surah.number || !audioPlayer.isPlaying || isAutoFollowDetached) {
                    if visibleAyahNumber != 1 { visibleAyahNumber = 1 }
                    if visiblePageNumber != surah.startPage { visiblePageNumber = surah.startPage }
                    if visibleJuzNumber != surah.startJuz { visibleJuzNumber = surah.startJuz }
                }
            }
            .onAppear {
                let pendingTarget = targetAyahNumber
                onConsumeTargetAyah?()
                visiblePageNumber = surah.startPage
                visibleJuzNumber = surah.startJuz
                lastAutoFollowedPage = surah.startPage
                if let target = pendingTarget, target > 1, !didAutoScroll {
                    didAutoScroll = true
                    scheduleExactTranslationJump(to: target, proxy: proxy, animated: false)
                }
            }
            .onDisappear {
                exactTranslationScrollTask?.cancel()
                exactTranslationScrollTask = nil
            }
            .onChange(of: activeVerse.autoAdvanceTick) { _, _ in
                guard activeVerse.surahNumber == surah.number,
                      !activeVerse.isBismillahPrelude,
                      let activeAyah = activeVerse.ayahNumber,
                      !isUserScrolling,
                      !isAutoFollowDetached,
                      Date().timeIntervalSince(lastUserScrollEndDate) > 2.0,
                      let aObj = repository.ayah(surah: surah.number, ayah: activeAyah),
                      aObj.page != visiblePageNumber,
                      aObj.page != lastAutoFollowedPage else { return }
                lastAutoFollowedPage = aObj.page
                withAnimation(QuranLiquidSpring.viscous) {
                    proxy.scrollTo("trans-page-\(aObj.page)", anchor: UnitPoint(x: 0.5, y: 0.14))
                }
            }
            .onChange(of: surah.number) { _, _ in
                exactTranslationScrollTask?.cancel()
                let pendingTarget = targetAyahNumber
                onConsumeTargetAyah?()
                if let target = pendingTarget, target > 1 {
                    scheduleExactTranslationJump(to: target, proxy: proxy, animated: false)
                } else if let first = pageGroups.first {
                    visiblePageNumber = first.page
                    visibleJuzNumber = first.juz
                    lastAutoFollowedPage = first.page
                    withAnimation(QuranLiquidSpring.viscous) {
                        proxy.scrollTo("surah-hero-top", anchor: .top)
                    }
                }
            }
            .onChange(of: pendingJumpAyahNumber) { _, targetAyah in
                guard let targetAyah else { return }
                pendingJumpAyahNumber = nil
                isAutoFollowDetached = false
                scheduleExactTranslationJump(to: targetAyah, proxy: proxy, animated: true)
            }
        }
    }

    private func scheduleExactTranslationJump(to rawTarget: Int, proxy: ScrollViewProxy, animated: Bool) {
        exactTranslationScrollTask?.cancel()
        let clamped = min(surah.ayahCount, max(1, rawTarget))
        guard let aObj = repository.ayah(surah: surah.number, ayah: clamped) else { return }
        visiblePageNumber = aObj.page
        visibleJuzNumber = aObj.juz
        visibleAyahNumber = aObj.number
        lastAutoFollowedPage = aObj.page
        if (aObj.page > surah.startPage || clamped > 3) && !isCondensedDock {
            isCondensedDock = true
        }
        let groups = pageGroups
        let startPage = surah.startPage
        let pageAyahs = groups.first(where: { $0.page == aObj.page })?.ayahs ?? []
        let anchor = readerPageTargetAnchor(targetAyah: clamped, in: pageAyahs)

        func executeScroll(useSpring: Bool) {
            guard !isUserScrolling else { return }
            let action = {
                if aObj.page == startPage && clamped <= 3 {
                    proxy.scrollTo("surah-hero-top", anchor: .top)
                } else {
                    proxy.scrollTo("trans-page-\(aObj.page)", anchor: anchor)
                }
            }
            if useSpring {
                withAnimation(QuranLiquidSpring.viscous, action)
            } else {
                var tx = Transaction()
                tx.disablesAnimations = true
                withTransaction(tx, action)
            }
        }

        exactTranslationScrollTask = Task { @MainActor in
            await Task.yield()
            guard !Task.isCancelled else { return }
            executeScroll(useSpring: animated)

            guard aObj.page > startPage || clamped > 3 else { return }
            try? await Task.sleep(nanoseconds: 65_000_000)
            guard !Task.isCancelled, !isUserScrolling else { return }
            executeScroll(useSpring: false)
        }
    }
}

private struct QuranContinuousTranslationFlow: View {
    @ObservedObject private var wbwService = QuranWordByWordService.shared
    let surahNumber: Int
    let ayahs: [Ayah]
    let language: AppLanguage
    let fontSize: Double
    let textColor: Color
    let markerColor: Color
    let bookmarkColor: Color
    let activeHighlightColor: Color
    let activeAyahNumber: Int?
    var activeWordPosition: Int? = nil
    var isDark: Bool = false
    let bookmarkedAyahNumbers: Set<Int>
    let verseHighlightColors: [Int: Color]
    let onSelectAyah: (Ayah) -> Void

    private var ayahsByNumber: [Int: Ayah] {
        Dictionary(uniqueKeysWithValues: ayahs.map { ($0.number, $0) })
    }

    private var composedFlow: AttributedString {
        let _ = wbwService.revision
        var out = AttributedString()
        let bodyFont = Font.system(size: fontSize, weight: .regular)
        let markerFont = Font.system(size: max(12.5, fontSize - 3.0), weight: .semibold).monospacedDigit()

        for (idx, ayah) in ayahs.enumerated() {
            let isAudioActive = (activeAyahNumber == ayah.number)
            let isMarked = bookmarkedAyahNumbers.contains(ayah.number)
            let customWash = verseHighlightColors[ayah.number]
            let bg: Color? = isAudioActive ? activeHighlightColor : customWash
            let linkURL = URL(string: "alquran://ayah/\(surahNumber)/\(ayah.number)")

            var prose: AttributedString
            if isAudioActive, let activeWordPosition {
                let words = wbwService.words(surah: surahNumber, ayah: ayah, language: language)
                prose = QuranWordSyncEngine.alignedTranslationAttributedString(
                    fullTranslation: ayah.translation(for: language),
                    words: words,
                    activeWordPosition: activeWordPosition,
                    primaryInk: textColor,
                    secondaryInk: textColor.opacity(0.68),
                    accent: bookmarkColor,
                    isDark: isDark,
                    fontSize: fontSize,
                    isArabicHidden: true
                )
            } else {
                prose = AttributedString(ayah.translation(for: language))
                prose.font = bodyFont
                prose.foregroundColor = textColor
                if let bg { prose.backgroundColor = bg }
            }
            prose.underlineStyle = nil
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
    let activeVerse: QuranActiveVerseState
    let audioPlayer: QuranAudioPlayer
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
                    // Top Row: Number Badge + Primary Title + Unclipped Arabic Surah Calligraphy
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
                                .minimumScaleFactor(0.80)
                                .layoutPriority(2)

                            Text(secondaryTitle)
                                .font(.system(size: 12.5))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                        }

                        Spacer(minLength: 8)

                        if showArabicScript {
                            Text(surah.arabicName)
                                .font(store.arabicFontChoice.swiftUIFont(size: 24))
                                .foregroundStyle(t.primaryInk)
                                .padding(.vertical, 2)
                                .fixedSize(horizontal: true, vertical: true)
                                .environment(\.layoutDirection, .rightToLeft)
                        }
                    }

                    Divider().overlay(t.hairline.opacity(0.75))

                    // Bottom Metadata Strip: Revelation & Verses on Left · Full Unclipped Asbabun Nuzul Link on Right
                    HStack(spacing: 8) {
                        Text("\(surah.revelationLabel(for: lang)) · \(surah.ayahCount) \(L.verses(lang)) · \(L.juzNumber(lang, surah.startJuz))")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)

                        Spacer(minLength: 8)

                        HStack(spacing: 3.5) {
                            Text(
                                showArabicScript
                                    ? "Asbabun Nuzul"
                                    : L.m(
                                        lang,
                                        en: "Revelation Context",
                                        id: "Sebab Turunnya Ayat",
                                        nl: "Openbaringscontext",
                                        fr: "Contexte de révélation",
                                        de: "Offenbarungskontext",
                                        zh: "降示背景",
                                        ja: "啓示の背景"
                                    )
                            )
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
                .quranEditorialSurface(cornerRadius: 18, clipsContent: false)
            }
            .quranElasticCardPress()
            .padding(.horizontal, 18)

            if surah.showHeaderBismillah {
                SurahBismillahHeaderButton(
                    surahNumber: surah.number,
                    activeVerse: activeVerse,
                    audioPlayer: audioPlayer,
                    showArabicScript: showArabicScript
                )
            }
        }
    }
}

private struct SurahBismillahHeaderButton: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    let surahNumber: Int
    @ObservedObject var activeVerse: QuranActiveVerseState
    let audioPlayer: QuranAudioPlayer
    let showArabicScript: Bool

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isRecitingBismillahHere = (activeVerse.surahNumber == surahNumber && activeVerse.isBismillahPrelude)

        Button {
            if store.hifzBlurMode.isActive {
                QuranHaptics.light()
                store.showToast(
                    L.m(
                        lang,
                        en: "Turn off Hifz mode first",
                        id: "Matikan mode Hifz dulu",
                        nl: "Zet Hifz-modus eerst uit",
                        fr: "Désactivez le mode Hifz",
                        de: "Hifz-Modus zuerst beenden",
                        zh: "请先关闭背诵模式",
                        ja: "先に暗記モードをオフに"
                    )
                )
                return
            }
            QuranHaptics.selection()
            if isRecitingBismillahHere {
                audioPlayer.togglePlayPause()
            } else {
                audioPlayer.playFromBismillah(surah: surahNumber)
            }
        } label: {
            if showArabicScript {
                let showProgressiveBismillah = isRecitingBismillahHere && store.audioWordSyncEnabled
                // Keep the base shaped Bismillah permanently in layout so toggling Bismillah playback produces 0.000pt height shift!
                Text(QuranRepository.bismillahArabic)
                    .font(store.arabicFontChoice.swiftUIFont(size: min(31, store.arabicFontSize)))
                    .foregroundStyle(isRecitingBismillahHere ? t.accent : t.primaryInk.opacity(0.95))
                    .opacity(showProgressiveBismillah ? 0.0 : 1.0)
                    .environment(\.layoutDirection, .rightToLeft)
                    .overlay {
                        if showProgressiveBismillah {
                            ReaderActiveWordSyncScope(wordSync: audioPlayer.wordSync, isEnabled: true) { liveWordPos in
                                SurahBismillahProgressiveArabicLine(
                                    font: store.arabicFontChoice.swiftUIFont(size: min(31, store.arabicFontSize)),
                                    activeWordPosition: liveWordPos,
                                    scrubber: audioPlayer.scrubber,
                                    activeColor: t.accent,
                                    idleColor: t.primaryInk.opacity(0.34)
                                )
                            }
                        }
                    }
                    .padding(.top, 6)
                    .padding(.bottom, 2)
            } else {
                // Invariant text width & line wrapping regardless of Bismillah playback state (0.000pt height shift!)
                Text(L.startBismillahTranslated(lang))
                    .font(.system(size: max(11.5, store.translationFontSize - 0.5), weight: .regular))
                    .italic()
                    .foregroundStyle(isRecitingBismillahHere ? t.accent : t.secondaryInk)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                    .padding(.top, 4)
                    .padding(.bottom, 2)
            }
        }
        .quranLiquidPress(intensity: 1.06)
        .accessibilityLabel(L.bismillahShortLabel(lang))
    }
}

private struct SurahBismillahProgressiveArabicLine: View {
    let font: Font
    let activeWordPosition: Int?
    @ObservedObject var scrubber: QuranAudioScrubberState
    let activeColor: Color
    let idleColor: Color

    private static let words: [String] = QuranWordByWordService.splitUthmaniWords(QuranRepository.bismillahArabic)

    var body: some View {
        let resolvedPos = activeWordPosition ?? scrubber.activeWordPosition ?? 1
        let liveFill: Double = {
            if let scrubPos = scrubber.activeWordPosition, scrubPos == resolvedPos {
                return min(1.0, max(0.08, scrubber.activeWordFill))
            }
            return activeWordPosition != nil ? 0.55 : 0.0
        }()

        HStack(spacing: 7) {
            ForEach(Array(Self.words.enumerated()), id: \.offset) { idx, word in
                let pos = idx + 1
                let fill: Double = pos < resolvedPos ? 1.0 : (pos == resolvedPos ? liveFill : 0.0)
                QuranProgressiveArabicWord(
                    text: word,
                    font: font,
                    fillFraction: fill,
                    activeColor: activeColor,
                    idleColor: idleColor
                )
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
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
                    .minimumScaleFactor(0.80)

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

private struct ReaderActiveWBWScope<Content: View>: View {
    let isEnabled: Bool
    @ViewBuilder let content: (QuranWordByWordService) -> Content

    @State private var trackedRevision: Int = QuranWordByWordService.shared.revision

    var body: some View {
        // Unconditional single structural view identity: toggling `isEnabled` NEVER destroys/recreates the child `SelectablePassageTextView`!
        let _ = trackedRevision
        content(QuranWordByWordService.shared)
            .background {
                if isEnabled {
                    WBWRevisionProbe(trackedRevision: $trackedRevision)
                }
            }
    }

    private struct WBWRevisionProbe: View {
        @ObservedObject private var wbw = QuranWordByWordService.shared
        @Binding var trackedRevision: Int

        var body: some View {
            Color.clear
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
                .onAppear {
                    if trackedRevision != wbw.revision {
                        trackedRevision = wbw.revision
                    }
                }
                .onChange(of: wbw.revision) { _, next in
                    if trackedRevision != next {
                        trackedRevision = next
                    }
                }
        }
    }
}

private struct AyahRowView: View {
    @Environment(\.quranTheme) private var theme

    let surahNumber: Int
    let ayah: Ayah
    let language: AppLanguage
    let arabicUIFont: UIFont
    let wbwArabicFont: Font
    let markerUIFont: UIFont
    let translationFontSize: Double
    let showArabic: Bool
    let showWordByWord: Bool
    let showTranslation: Bool
    let showTransliteration: Bool
    let showTajwid: Bool
    var hifzBlurMode: HifzBlurMode = .off
    var hifzRevealStyle: HifzRevealStyle = .sequential
    var hifzRevealedWordSteps: Int = 0
    var isHifzRevealed: Bool = false
    var isTransliterationRevealed: Bool = false
    var onAdvanceHifzWords: ((Int) -> Void)? = nil
    var onToggleHifzReveal: (() -> Void)? = nil
    var onToggleTransliterationReveal: (() -> Void)? = nil
    let isAudioActive: Bool
    var hasActiveAudioInSurah: Bool = false
    let audioPlayer: QuranAudioPlayer
    var wordSyncEnabled: Bool = true
    var activeWordPosition: Int? = nil
    var audioScrubber: QuranAudioScrubberState? = nil
    let isDark: Bool
    let entry: QuranBookmark?
    let isLastRead: Bool
    let effectiveArabicLineSpacing: CGFloat
    let arabicHighlights: [QuranTextHighlight]
    let translationHighlights: [QuranTextHighlight]
    let allAyahHighlights: [QuranTextHighlight]
    @ObservedObject var textSelection: ReaderTextSelectionController
    var onTapWord: ((Int) -> Void)? = nil
    let onTapHighlight: (UUID) -> Void
    let onSelectAyah: () -> Void
    let onSelectTajwid: (TajwidRule, String) -> Void

    @State private var translitRevealedWordSteps: Int = 0

    var body: some View {
        let t = theme.tokens
        let isBookmarked = entry?.isBookmarked == true
        let notesList = allAyahHighlights.filter(\.hasNote)
        let transLayer = HighlightTextLayer.translation(for: language)

        VStack(alignment: .leading, spacing: 12) {
            // Tappable Metadata Header Row (opens compact 2-tab AyahActionSheet)
            HStack(spacing: 8) {
                Text("\(surahNumber):\(ayah.number)")
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(isAudioActive ? t.primaryButtonLabel : t.secondaryInk)
                    .padding(.horizontal, 9.5)
                    .frame(height: 23)
                    .background(
                        isAudioActive ? t.accent : t.insetSurface,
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

                if hifzBlurMode.isActive, let onToggleHifzReveal {
                    Button(action: onToggleHifzReveal) {
                        HifzMinimalStatusRing(
                            isRevealed: isHifzRevealed,
                            hasPartialProgress: hifzRevealedWordSteps > 0,
                            tokens: t
                        )
                    }
                    .buttonStyle(.plain)
                }

                if !notesList.isEmpty {
                    Image(systemName: "pencil.line")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(notesList.first?.color.swatchColor ?? t.softGold)
                }
                if isBookmarked {
                    QuranRoundedIcon(glyph: .bookmarkFilled, size: 12.5)
                        .foregroundStyle(t.accent)
                }
                if isAudioActive {
                    ReaderLiveEqualizerBadge(audio: audioPlayer, tint: t.accent, scale: 0.75)
                        .frame(width: 18, height: 20)
                }

                // Strictly ONLY the 3-Dots Button opens AyahActionSheet!
                Button {
                    QuranHaptics.selection()
                    onSelectAyah()
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(t.secondaryInk.opacity(0.78))
                        .frame(width: 34, height: 26)
                        .background(t.insetSurface.opacity(0.82), in: Capsule(style: .continuous))
                        .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L.m(language, en: "Verse actions", id: "Tindakan ayat", nl: "Versacties", fr: "Actions du verset", de: "Versaktionen", zh: "经文操作", ja: "聖句の操作"))
            }

            if showArabic {
                let shouldBlurArabic = hifzBlurMode.blursArabic && !isHifzRevealed
                if showWordByWord && !hifzBlurMode.blursArabic {
                    QuranWordByWordAyahView(
                        surahNumber: surahNumber,
                        ayah: ayah,
                        language: language,
                        arabicFont: wbwArabicFont,
                        isDark: isDark,
                        showTajwid: showTajwid,
                        showTransliteration: showTransliteration && (!hifzBlurMode.isActive || isHifzRevealed || isTransliterationRevealed),
                        activeWordPosition: isAudioActive ? activeWordPosition : nil,
                        audioScrubber: isAudioActive ? audioScrubber : nil,
                        onTapWord: isAudioActive ? onTapWord : nil,
                        onSelectAyah: onSelectAyah,
                        onSelectTajwid: onSelectTajwid
                    )
                } else {
                    let rowHifz = PassageHifzVeilConfig(
                        isEnabled: shouldBlurArabic,
                        style: hifzRevealStyle,
                        revealedWordsByAyah: [ayah.number: hifzRevealedWordSteps],
                        fullyRevealedAyahs: isHifzRevealed ? [ayah.number] : []
                    )
                    let builtAr = QuranAttributedPassageBuilder.buildArabicPassage(
                        surahNumber: surahNumber,
                        ayahs: [ayah],
                        font: arabicUIFont,
                        markerFont: markerUIFont,
                        baseColor: UIColor(t.primaryInk),
                        markerColor: UIColor(t.softGold),
                        bookmarkColor: UIColor(t.accent),
                        activeAyahNumber: isAudioActive ? ayah.number : nil,
                        activeWordPosition: nil,
                        liveWordSyncEnabled: isAudioActive && wordSyncEnabled,
                        lineSpacing: effectiveArabicLineSpacing,
                        isDark: isDark,
                        showTajwid: showTajwid,
                        bookmarkedAyahNumbers: isBookmarked ? [ayah.number] : [],
                        highlights: arabicHighlights,
                        activeDraft: textSelection.activeDraft?.layer == .arabic ? textSelection.activeDraft : nil,
                        hifzVeil: rowHifz
                    )

                    QuranSelectableTextView(
                        surahNumber: surahNumber,
                        layer: .arabic,
                        attributedText: builtAr.attributed,
                        segments: builtAr.segments,
                        activeAudioWordRange: builtAr.activeWordRange,
                        liveAudioWordSpans: builtAr.liveWordSpans,
                        audioScrubber: (builtAr.liveWordSpans != nil || builtAr.activeWordRange != nil) ? audioScrubber : nil,
                        fingerprint: builtAr.fingerprint,
                        layoutFingerprint: builtAr.layoutFingerprint,
                        selectionTint: t.accent,
                        isDark: isDark,
                        hifzVeilActive: shouldBlurArabic,
                        onAdvanceHifzWord: { _, steps in
                            onAdvanceHifzWords?(steps)
                        },
                        selectionController: textSelection,
                        onTapHighlight: onTapHighlight,
                        onTapTajwid: { _, rule, snippet in onSelectTajwid(rule, snippet) },
                        onTapAyah: { _ in onSelectAyah() }
                    )
                    .opacity(hasActiveAudioInSurah && !isAudioActive ? 0.56 : 1.0)
                }
            }

            if showTransliteration && !ayah.transliteration.isEmpty {
                let shouldBlurTranslit = hifzBlurMode.isActive && !isHifzRevealed && !isTransliterationRevealed
                HifzSwipeableTransliterationRow(
                    ayah: ayah,
                    fontSize: max(11.0, translationFontSize - 1.0),
                    style: hifzRevealStyle,
                    isVeiled: shouldBlurTranslit,
                    revealedSteps: translitRevealedWordSteps,
                    tokens: t,
                    onAdvanceSteps: { steps in
                        let totalSlots = QuranHifzWordTokenizer.veiledRanges(
                            globalAyahNumber: ayah.globalNumber,
                            rawText: ayah.transliteration,
                            style: hifzRevealStyle,
                            revealedSteps: 0
                        ).totalVeiledSlots
                        let next = translitRevealedWordSteps + max(1, steps)
                        if next >= max(1, totalSlots) {
                            translitRevealedWordSteps = 0
                            (onToggleTransliterationReveal ?? onToggleHifzReveal)?()
                        } else {
                            translitRevealedWordSteps = next
                        }
                    }
                )
                .onChange(of: shouldBlurTranslit) { _, blurred in
                    if !blurred { translitRevealedWordSteps = 0 }
                }
            }

            if showTranslation {
                let shouldBlurTranslation = hifzBlurMode.blursTranslation && !isHifzRevealed
                ReaderActiveWBWScope(isEnabled: isAudioActive && wordSyncEnabled) { wbwService in
                    VStack(alignment: .leading, spacing: showArabic ? 5 : 6) {
                        let wbwMap: [Int: [QuranWordItem]] = (isAudioActive && wordSyncEnabled)
                            ? [ayah.number: wbwService.words(surah: surahNumber, ayah: ayah, language: language)]
                            : [:]
                        let transSize = showArabic ? translationFontSize : max(15.5, translationFontSize + 1.0)
                        let rowHifzTr = PassageHifzVeilConfig(
                            isEnabled: shouldBlurTranslation,
                            style: hifzRevealStyle,
                            revealedWordsByAyah: [ayah.number: hifzRevealedWordSteps],
                            fullyRevealedAyahs: isHifzRevealed ? [ayah.number] : []
                        )
                        let builtTr = QuranAttributedPassageBuilder.buildTranslationPassage(
                            surahNumber: surahNumber,
                            ayahs: [ayah],
                            language: language,
                            includeInlineMarkers: false,
                            fontSize: CGFloat(transSize),
                            baseColor: UIColor(showArabic ? t.secondaryInk : t.primaryInk.opacity(0.93)),
                            markerColor: UIColor(t.softGold),
                            bookmarkColor: UIColor(t.accent),
                            activeAyahNumber: isAudioActive ? ayah.number : nil,
                            activeWordPosition: nil,
                            liveWordSyncEnabled: isAudioActive && wordSyncEnabled,
                            wbwWordsByAyah: wbwMap,
                            lineSpacing: showArabic ? 4.2 : 5.6,
                            isDark: isDark,
                            bookmarkedAyahNumbers: isBookmarked ? [ayah.number] : [],
                            highlights: translationHighlights,
                            activeDraft: textSelection.activeDraft?.layer == transLayer ? textSelection.activeDraft : nil,
                            hifzVeil: rowHifzTr
                        )

                        QuranSelectableTextView(
                            surahNumber: surahNumber,
                            layer: transLayer,
                            attributedText: builtTr.attributed,
                            segments: builtTr.segments,
                            activeAudioWordRange: builtTr.activeWordRange,
                            liveAudioWordSpans: builtTr.liveWordSpans,
                            audioScrubber: (builtTr.liveWordSpans != nil || builtTr.activeWordRange != nil) ? audioScrubber : nil,
                            fingerprint: builtTr.fingerprint,
                            layoutFingerprint: builtTr.layoutFingerprint,
                            selectionTint: t.accent,
                            isDark: isDark,
                            hifzVeilActive: shouldBlurTranslation,
                            onAdvanceHifzWord: { _, steps in
                                onAdvanceHifzWords?(steps)
                            },
                            selectionController: textSelection,
                            onTapHighlight: onTapHighlight,
                            onTapTajwid: nil,
                            onTapAyah: { _ in onSelectAyah() }
                        )
                        .opacity(hasActiveAudioInSurah && !isAudioActive ? 0.56 : 1.0)
                    }
                }
            }

            if !notesList.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(notesList) { h in
                        Button {
                            withAnimation(.interpolatingSpring(mass: 0.48, stiffness: 310, damping: 19.5)) {
                                textSelection.openExistingHighlight(h)
                            }
                        } label: {
                            HStack(alignment: .top, spacing: 7) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(h.color.swatchColor)
                                    .frame(width: 2.5)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(h.note)
                                        .font(.system(size: 12))
                                        .foregroundStyle(t.primaryInk.opacity(0.88))
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                    Text(h.layer.badgeTitle(for: language))
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(h.color.swatchColor)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .background(h.color.swatchColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 15)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(t.accent.opacity(isAudioActive ? (isDark ? 0.085 : 0.048) : 0.0))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .animation(.easeOut(duration: 0.18), value: isAudioActive)
        }
        .overlay(alignment: .leading) {
            Capsule(style: .continuous)
                .fill(t.accent)
                .frame(width: 3.0)
                .padding(.vertical, 12)
                .padding(.leading, 8)
                .opacity(isAudioActive ? 1.0 : 0.0)
                .animation(.easeOut(duration: 0.18), value: isAudioActive)
        }
    }
}

// MARK: - Unified Viscous iOS 26 / 27 Liquid Glass Highlight & Note Morphing Studio (Shared GlassEffectContainer + Elastic Droplet Physics!)

private struct HighlightGlassVesselModifier: ViewModifier {
    let cornerRadius: CGFloat
    var prominentTint: Color? = nil
    var interactive: Bool = true
    var morphID: String? = nil
    var namespace: Namespace.ID? = nil

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            let base: Glass = {
                var g: Glass = .regular
                if let prominentTint { g = g.tint(prominentTint) }
                if interactive { g = g.interactive() }
                return g
            }()
            if let morphID, let namespace {
                content
                    .glassEffect(base, in: shape)
                    .glassEffectID(morphID, in: namespace)
            } else {
                content
                    .glassEffect(base, in: shape)
            }
        } else {
            content.quranGlassCard(cornerRadius: cornerRadius)
        }
        #else
        content.quranGlassCard(cornerRadius: cornerRadius)
        #endif
    }
}

private struct HighlightGlassOrbMorphModifier: ViewModifier {
    var prominentTint: Color? = nil
    var morphID: String
    var namespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if let prominentTint {
                content
                    .glassEffect(.regular.tint(prominentTint).interactive(), in: .circle)
                    .glassEffectID(morphID, in: namespace)
            } else {
                content
                    .glassEffect(.regular.interactive(), in: .circle)
                    .glassEffectID(morphID, in: namespace)
            }
        } else {
            content.quranGlassOrb(interactive: true)
        }
        #else
        content.quranGlassOrb(interactive: true)
        #endif
    }
}

private struct ReaderHighlightOutsideTapObserver: UIViewRepresentable {
    var excludedGlobalRect: CGRect
    var onTapOutside: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(excludedGlobalRect: excludedGlobalRect, onTapOutside: onTapOutside)
    }

    func makeUIView(context: Context) -> OutsideTapAnchorUIView {
        let v = OutsideTapAnchorUIView()
        v.coordinator = context.coordinator
        return v
    }

    func updateUIView(_ uiView: OutsideTapAnchorUIView, context: Context) {
        context.coordinator.excludedGlobalRect = excludedGlobalRect
        context.coordinator.onTapOutside = onTapOutside
        uiView.attachIfNeeded()
    }

    static func dismantleUIView(_ uiView: OutsideTapAnchorUIView, coordinator: Coordinator) {
        coordinator.detach()
    }

    final class OutsideTapAnchorUIView: UIView {
        weak var coordinator: Coordinator?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            attachIfNeeded()
        }

        func attachIfNeeded() {
            if let window {
                coordinator?.attach(to: window)
            } else {
                coordinator?.detach()
            }
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var excludedGlobalRect: CGRect
        var onTapOutside: () -> Void
        private weak var attachedWindow: UIWindow?
        private var tapRecognizer: UITapGestureRecognizer?

        init(excludedGlobalRect: CGRect, onTapOutside: @escaping () -> Void) {
            self.excludedGlobalRect = excludedGlobalRect
            self.onTapOutside = onTapOutside
        }

        func attach(to window: UIWindow) {
            if attachedWindow === window, tapRecognizer != nil { return }
            detach()
            let tap = UITapGestureRecognizer(target: self, action: #selector(handleWindowTap(_:)))
            tap.cancelsTouchesInView = false
            tap.delaysTouchesBegan = false
            tap.delaysTouchesEnded = false
            tap.delegate = self
            window.addGestureRecognizer(tap)
            attachedWindow = window
            tapRecognizer = tap
        }

        func detach() {
            if let tap = tapRecognizer, let win = attachedWindow {
                win.removeGestureRecognizer(tap)
            }
            tapRecognizer = nil
            attachedWindow = nil
        }

        @objc private func handleWindowTap(_ gr: UITapGestureRecognizer) {
            guard gr.state == .ended, let win = attachedWindow else { return }
            let globalPt = gr.location(in: win)
            if excludedGlobalRect.width > 1,
               excludedGlobalRect.insetBy(dx: -10, dy: -10).contains(globalPt) {
                return
            }
            onTapOutside()
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            true
        }
    }
}

/// 120Hz ProMotion infinite-wrapping cylindrical drum driver for the Highlight Color WheelPicker.
@MainActor
private final class HighlightInfiniteColorWheelDriver: ObservableObject {
    @Published var scrollPos: CGFloat = 0
    @Published var isDragging: Bool = false
    @Published private(set) var isCoasting: Bool = false

    private var dragStartPos: CGFloat = 0
    private var velocitySlots: CGFloat = 0
    private var targetSlot: CGFloat = 0
    private var lastNotch: Int = 0
    private var lastTimestamp: CFTimeInterval = 0
    private var displayLink: CADisplayLink?
    private var onNotchChanged: ((Int) -> Void)?

    private final class DisplayLinkTarget: NSObject {
        weak var owner: HighlightInfiniteColorWheelDriver?
        init(owner: HighlightInfiniteColorWheelDriver) { self.owner = owner }
        @MainActor @objc func tick(_ link: CADisplayLink) {
            owner?.stepCoasting(timestamp: link.timestamp)
        }
    }

    deinit {
        displayLink?.invalidate()
    }

    static func wrappedIndex(_ slot: Int, count: Int) -> Int {
        guard count > 0 else { return 0 }
        let m = slot % count
        return m >= 0 ? m : (m + count)
    }

    func seed(colorIndex: Int) {
        stopCoasting()
        scrollPos = CGFloat(colorIndex)
        lastNotch = colorIndex
    }

    func syncExternalColorIndex(_ colorIndex: Int, count: Int) {
        guard !isDragging && !isCoasting, count > 0 else { return }
        let currentSlot = Int(scrollPos.rounded())
        let currentMod = Self.wrappedIndex(currentSlot, count: count)
        guard currentMod != colorIndex else { return }
        var delta = colorIndex - currentMod
        if delta > count / 2 { delta -= count }
        if delta < -(count / 2) { delta += count }
        let nextSlot = currentSlot + delta
        animateToSlot(nextSlot, initialVelocity: 0, emitHaptics: false, onNotch: nil)
    }

    func beginDrag() {
        stopCoasting()
        isDragging = true
        dragStartPos = scrollPos
        lastNotch = Int(scrollPos.rounded())
        QuranHaptics.prepareSlider()
    }

    func updateDrag(dx: CGFloat, pointsPerNotch: CGFloat, onNotch: @escaping (Int) -> Void) {
        let rawPos = dragStartPos - (dx / max(10, pointsPerNotch))
        scrollPos = rawPos
        let nearest = Int(rawPos.rounded())
        if nearest != lastNotch {
            lastNotch = nearest
            QuranHaptics.wheelDetent(velocityFactor: 0.30)
            onNotch(nearest)
        }
    }

    func endDrag(vx: CGFloat, pointsPerNotch: CGFloat, onNotch: @escaping (Int) -> Void) {
        isDragging = false
        let rawVel = -vx / max(10, pointsPerNotch)
        let clampedVel = min(28.0, max(-28.0, rawVel))
        let projected = scrollPos + clampedVel * 0.20
        let snapped = Int(projected.rounded())
        animateToSlot(snapped, initialVelocity: clampedVel * 0.72, emitHaptics: true, onNotch: onNotch)
    }

    func rollToSlot(_ slot: Int, onNotch: @escaping (Int) -> Void) {
        isDragging = false
        animateToSlot(slot, initialVelocity: 0, emitHaptics: true, onNotch: onNotch)
    }

    private func animateToSlot(_ slot: Int, initialVelocity: CGFloat, emitHaptics: Bool, onNotch: ((Int) -> Void)?) {
        stopCoasting()
        targetSlot = CGFloat(slot)
        velocitySlots = initialVelocity
        onNotchChanged = onNotch

        if abs(scrollPos - targetSlot) < 0.004 && abs(velocitySlots) < 0.05 {
            scrollPos = targetSlot
            if lastNotch != slot {
                lastNotch = slot
                if emitHaptics {
                    QuranHaptics.wheelDetent(velocityFactor: 0.20)
                }
                onNotch?(slot)
            }
            return
        }

        isCoasting = true
        lastTimestamp = CACurrentMediaTime()
        let proxy = DisplayLinkTarget(owner: self)
        let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkTarget.tick(_:)))
        if #available(iOS 15.0, *) {
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
        }
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func stopCoasting() {
        displayLink?.invalidate()
        displayLink = nil
        if isCoasting {
            isCoasting = false
        }
    }

    private func stepCoasting(timestamp: CFTimeInterval) {
        let rawDt = timestamp - lastTimestamp
        lastTimestamp = timestamp
        let dt = CGFloat(min(1.0 / 30.0, max(1.0 / 240.0, rawDt)))

        let displacement = scrollPos - targetSlot
        let stiffness: CGFloat = 215.0
        let damping: CGFloat = 29.3
        let accel = -stiffness * displacement - damping * velocitySlots
        velocitySlots += accel * dt
        scrollPos += velocitySlots * dt

        let currentNotch = Int(scrollPos.rounded())
        if currentNotch != lastNotch {
            lastNotch = currentNotch
            let velNorm = min(1.0, abs(velocitySlots) / 18.0)
            QuranHaptics.wheelDetent(velocityFactor: velNorm)
            onNotchChanged?(currentNotch)
        }

        if abs(scrollPos - targetSlot) < 0.003 && abs(velocitySlots) < 0.04 {
            let finalSlot = Int(targetSlot.rounded())
            scrollPos = targetSlot
            velocitySlots = 0
            if finalSlot != lastNotch {
                lastNotch = finalSlot
                QuranHaptics.wheelDetent(velocityFactor: 0.12)
                onNotchChanged?(finalSlot)
            }
            onNotchChanged = nil
            stopCoasting()
        }
    }
}

private struct HighlightColorHorizontalWheelPill: View {
    let colors: [VerseHighlightColor]
    let selectedColor: VerseHighlightColor
    let language: AppLanguage
    let tokens: QuranThemeTokens
    let isDark: Bool
    let morphNamespace: Namespace.ID
    let onSelectColor: (VerseHighlightColor) -> Void

    @StateObject private var driver = HighlightInfiniteColorWheelDriver()
    @State private var didSeed = false

    private let wheelH: CGFloat = 42
    private let slotAngle: CGFloat = 0.37
    private let pointsPerNotch: CGFloat = 34

    var body: some View {
        let scrollPos = driver.scrollPos
        let centerSlot = Int(scrollPos.rounded())
        let count = max(1, colors.count)

        GeometryReader { geo in
            let wheelW = max(160, geo.size.width)
            let drumRadius = wheelW * 0.45

            ZStack {
                // Fixed Center iOS Picker Wheel Circular Selection Lens / Crystal Bezel
                Circle()
                    .fill(isDark ? Color.white.opacity(0.14) : Color.white.opacity(0.78))
                    .frame(width: 29, height: 29)
                    .overlay(
                        Circle()
                            .strokeBorder(
                                driver.isDragging
                                    ? tokens.accent.opacity(isDark ? 0.65 : 0.50)
                                    : (isDark ? Color.white.opacity(0.40) : Color.black.opacity(0.12)),
                                lineWidth: 1.0
                            )
                    )
                    .shadow(color: Color.black.opacity(isDark ? 0.24 : 0.09), radius: 3.5, x: 0, y: 1.2)
                    .scaleEffect(driver.isDragging ? 1.07 : 1.0)
                    .animation(.interpolatingSpring(mass: 0.35, stiffness: 330, damping: 16.0), value: driver.isDragging)
                    .allowsHitTesting(false)

                // 3D Cylindrical Horizontal Wrapping Drum Viewport (Dial Ticks + Rotating Jewel Color Swatches)
                ZStack {
                    ForEach((centerSlot - 4)...(centerSlot + 3), id: \.self) { tickSlot in
                        let tickTheta = (CGFloat(tickSlot) + 0.5 - scrollPos) * slotAngle
                        let xOff = sin(tickTheta) * drumRadius
                        if abs(tickTheta) < 1.40 && abs(xOff) > 18.0 {
                            let depth = max(0, cos(tickTheta))
                            Capsule(style: .continuous)
                                .fill(tokens.primaryInk.opacity(Double(pow(depth, 1.45)) * (isDark ? 0.30 : 0.20)))
                                .frame(width: 1.1, height: 6.5 + 3.5 * depth)
                                .rotation3DEffect(
                                    .radians(Double(-tickTheta * 0.80)),
                                    axis: (x: 0, y: 1, z: 0),
                                    perspective: 0.35
                                )
                                .offset(x: xOff)
                        }
                    }

                    ForEach((centerSlot - 4)...(centerSlot + 4), id: \.self) { slot in
                        let deltaSlots = CGFloat(slot) - scrollPos
                        let theta = deltaSlots * slotAngle
                        if abs(theta) < 1.44 {
                            let col = colors[HighlightInfiniteColorWheelDriver.wrappedIndex(slot, count: count)]
                            let depth = max(0, cos(theta))
                            let xOff = sin(theta) * drumRadius
                            let centerProximity = max(0, 1.0 - min(1.0, abs(deltaSlots)))
                            let diameter: CGFloat = 17.0 + 3.0 * centerProximity
                            let drumScale: CGFloat = 0.56 + 0.44 * depth
                            let drumOpacity = Double(pow(depth, 1.15))

                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [
                                            col.swatchColor.opacity(0.86),
                                            col.swatchColor
                                        ],
                                        center: UnitPoint(x: 0.34, y: 0.30),
                                        startRadius: 1,
                                        endRadius: 11
                                    )
                                )
                                .overlay(alignment: .topLeading) {
                                    Circle()
                                        .fill(Color.white.opacity(0.34 + 0.18 * Double(centerProximity)))
                                        .frame(width: 5.2, height: 4.2)
                                        .blur(radius: 0.35)
                                        .offset(x: 3.4, y: 2.9)
                                }
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            isDark ? Color.white.opacity(0.34) : Color.black.opacity(0.10),
                                            lineWidth: 0.75
                                        )
                                )
                                .frame(width: diameter, height: diameter)
                                .scaleEffect(drumScale)
                                .rotation3DEffect(
                                    .radians(Double(-theta * 0.82)),
                                    axis: (x: 0, y: 1, z: 0),
                                    perspective: 0.35
                                )
                                .opacity(drumOpacity)
                                .offset(x: xOff)
                                .zIndex(Double(depth * 10.0))
                        }
                    }
                }
                .frame(width: max(120, wheelW - 14), height: wheelH)
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: .black, location: 0.10),
                            .init(color: .black, location: 0.90),
                            .init(color: .clear, location: 1.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .allowsHitTesting(false)
            }
            .frame(width: wheelW, height: wheelH)
            .contentShape(Capsule(style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let travel = hypot(value.translation.width, value.translation.height)
                        guard travel >= 3.0 || driver.isDragging else { return }
                        if !driver.isDragging {
                            driver.beginDrag()
                        }
                        driver.updateDrag(dx: value.translation.width, pointsPerNotch: pointsPerNotch) { notch in
                            let idx = HighlightInfiniteColorWheelDriver.wrappedIndex(notch, count: count)
                            onSelectColor(colors[idx])
                        }
                    }
                    .onEnded { value in
                        let travel = hypot(value.translation.width, value.translation.height)
                        if travel < 4.0 && !driver.isDragging {
                            let tapOffset = value.startLocation.x - (wheelW * 0.5)
                            if abs(tapOffset) > 15 {
                                let clampedSin = min(0.98, max(-0.98, tapOffset / max(40, drumRadius)))
                                let tappedTheta = asin(clampedSin)
                                let targetSlot = Int((driver.scrollPos + tappedTheta / slotAngle).rounded())
                                driver.rollToSlot(targetSlot) { notch in
                                    let idx = HighlightInfiniteColorWheelDriver.wrappedIndex(notch, count: count)
                                    onSelectColor(colors[idx])
                                }
                            } else {
                                QuranHaptics.selection()
                            }
                            return
                        }
                        let vx = (value.predictedEndTranslation.width - value.translation.width) / 0.16
                        driver.endDrag(vx: vx, pointsPerNotch: pointsPerNotch) { notch in
                            let idx = HighlightInfiniteColorWheelDriver.wrappedIndex(notch, count: count)
                            onSelectColor(colors[idx])
                        }
                    }
            )
        }
        .frame(maxWidth: .infinity)
        .frame(height: wheelH)
        .modifier(
            HighlightGlassVesselModifier(
                cornerRadius: wheelH * 0.5,
                interactive: true,
                morphID: "hl-color-wheel-capsule",
                namespace: morphNamespace
            )
        )
        .onAppear {
            let initialIdx = colors.firstIndex(of: selectedColor) ?? 0
            if !didSeed {
                didSeed = true
                driver.seed(colorIndex: initialIdx)
            } else {
                driver.syncExternalColorIndex(initialIdx, count: count)
            }
        }
        .onChange(of: selectedColor) { _, nextCol in
            if let idx = colors.firstIndex(of: nextCol) {
                driver.syncExternalColorIndex(idx, count: count)
            }
        }
        .accessibilityLabel(selectedColor.title(for: language))
    }
}

private struct FloatingLiquidHighlightStudio: View {
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let draft: ActiveHighlightDraft
    let language: AppLanguage
    let morphNamespace: Namespace.ID
    var isFocused: FocusState<Bool>.Binding
    let onChangeColor: (VerseHighlightColor) -> Void
    let onEnterComposer: () -> Void
    let onCommitSave: (String) -> Void
    let onDelete: (() -> Void)?

    // Isolated local typing state -> 120fps typing with ZERO background Surah UITextView invalidations!
    @State private var localNoteText: String = ""

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var isExpandedMultiLineCard: Bool {
        let trimmed = localNoteText
        return !trimmed.isEmpty && (trimmed.contains("\n") || trimmed.count > 28)
    }

    var body: some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let paletteColors: [VerseHighlightColor] = [.amber, .sage, .sky, .rose, .lavender]
        let activeColor = (draft.color == .none ? VerseHighlightColor.amber : draft.color)
        let swatch = activeColor.swatchColor
        let isComposing = draft.isEditingComposer
        let expandedCard = isComposing && isExpandedMultiLineCard
        let trimmedSavedNote = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasSavedNote = !trimmedSavedNote.isEmpty
        let quoteSnippet = draft.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)

        QuranGlassCluster(spacing: 8) {
            VStack(spacing: 8) {
                // Row 1: Pure Horizontal Cylindrical Color WheelPicker Pillbar (Zero Verse/Arabic Text Badge, Zero Close Button!)
                HStack(spacing: 7) {
                    HighlightColorHorizontalWheelPill(
                        colors: paletteColors,
                        selectedColor: activeColor,
                        language: language,
                        tokens: t,
                        isDark: isDark,
                        morphNamespace: morphNamespace,
                        onSelectColor: onChangeColor
                    )

                    if let onDelete {
                        Button(action: onDelete) {
                            QuranRoundedIcon(glyph: .trashBin, size: 13.5, strokeWidth: 1.8)
                                .foregroundStyle(isDark ? Color(red: 1.0, green: 0.45, blue: 0.43) : Color(red: 0.84, green: 0.26, blue: 0.28))
                                .frame(width: 42, height: 42)
                                .contentShape(Circle())
                                .modifier(
                                    HighlightGlassOrbMorphModifier(
                                        morphID: "hl-delete-orb",
                                        namespace: morphNamespace
                                    )
                                )
                        }
                        .quranLiquidPress(intensity: 1.35)
                        .accessibilityLabel(L.deleteLabel(language))
                    }
                }

                // Row 2: Single Continuous Viscous Morphing Note Vessel + Theme-Harmonized Liquid Glass Commit/Edit Orb!
                HStack(alignment: .bottom, spacing: 7) {
                    if isComposing {
                        HStack(alignment: expandedCard ? .top : .center, spacing: 9) {
                            Image(systemName: "pencil.line")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .padding(.top, expandedCard ? 3 : 0)

                            TextField(
                                L.m(language, en: "Write note on highlight", id: "Tulis catatan sorotan", nl: "Schrijf notitie bij markering", fr: "Écrire une note sur le surlignage", de: "Notiz zur Markierung schreiben", zh: "为高亮添加笔记", ja: "ハイライトにメモを書く"),
                                text: $localNoteText,
                                axis: .vertical
                            )
                            .font(.system(size: 14.5))
                            .lineLimit(1...6)
                            .foregroundStyle(t.primaryInk)
                            .tint(t.accent)
                            .focused(isFocused)

                            if !localNoteText.isEmpty {
                                Button {
                                    QuranHaptics.light()
                                    withAnimation(.interpolatingSpring(mass: 0.38, stiffness: 300, damping: 16.5)) {
                                        localNoteText = ""
                                    }
                                } label: {
                                    QuranRoundedIcon(glyph: .closeCross, size: 9.5, strokeWidth: 2.1)
                                        .foregroundStyle(t.secondaryInk)
                                        .frame(width: 22, height: 22)
                                        .background(t.primaryInk.opacity(isDark ? 0.12 : 0.07), in: Circle())
                                }
                                .buttonStyle(.plain)
                                .padding(.top, expandedCard ? 1 : 0)
                            }
                        }
                        .padding(.horizontal, 15)
                        .padding(.vertical, expandedCard ? 12 : 0)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .modifier(
                            HighlightGlassVesselModifier(
                                cornerRadius: 22,
                                interactive: true,
                                morphID: "hl-note-vessel",
                                namespace: morphNamespace
                            )
                        )

                        Button {
                            QuranHaptics.success()
                            onCommitSave(localNoteText)
                        } label: {
                            QuranRoundedIcon(glyph: .checkMark, size: 13.5, strokeWidth: 2.25)
                                .foregroundStyle(t.accent)
                                .frame(width: 44, height: 44)
                                .contentShape(Circle())
                                .modifier(
                                    HighlightGlassOrbMorphModifier(
                                        prominentTint: t.accent.opacity(isDark ? 0.26 : 0.14),
                                        morphID: "hl-commit-orb",
                                        namespace: morphNamespace
                                    )
                                )
                        }
                        .quranLiquidPress(intensity: 1.45)
                        .accessibilityLabel(L.m(language, en: "Save", id: "Simpan", nl: "Opslaan", fr: "Enregistrer", de: "Speichern", zh: "保存", ja: "保存"))
                    } else {
                        Button(action: onEnterComposer) {
                            VStack(alignment: .leading, spacing: hasSavedNote ? 6 : 0) {
                                if !quoteSnippet.isEmpty && hasSavedNote {
                                    HStack(spacing: 6) {
                                        Capsule(style: .continuous)
                                            .fill(swatch)
                                            .frame(width: 2.6, height: 13)
                                        Text(quoteSnippet)
                                            .font(draft.layer.isArabic ? .custom("AmiriQuran-Regular", size: 14) : .system(size: 11.5, weight: .medium))
                                            .foregroundStyle(t.secondaryInk)
                                            .lineLimit(1)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .environment(\.layoutDirection, draft.layer.isArabic ? .rightToLeft : .leftToRight)
                                    }
                                }

                                if hasSavedNote {
                                    Text(trimmedSavedNote)
                                        .font(.system(size: 13.5, weight: .regular))
                                        .foregroundStyle(t.primaryInk.opacity(0.95))
                                        .lineSpacing(3.0)
                                        .lineLimit(4)
                                        .multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                } else {
                                    HStack(spacing: 8) {
                                        Image(systemName: "pencil.line")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(t.accent)
                                        Text(L.m(language, en: "Write note on highlight", id: "Tulis catatan sorotan", nl: "Schrijf notitie bij markering", fr: "Écrire une note sur le surlignage", de: "Notiz zur Markierung schreiben", zh: "为高亮添加笔记", ja: "ハイライトにメモを書く"))
                                            .font(.system(size: 14, weight: .regular))
                                            .foregroundStyle(t.secondaryInk)
                                            .lineLimit(1)
                                        Spacer(minLength: 0)
                                    }
                                }
                            }
                            .padding(.horizontal, 15)
                            .padding(.vertical, hasSavedNote ? 11 : 0)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .modifier(
                                HighlightGlassVesselModifier(
                                    cornerRadius: 22,
                                    interactive: true,
                                    morphID: "hl-note-vessel",
                                    namespace: morphNamespace
                                )
                            )
                        }
                        .quranLiquidPress(intensity: 1.15)

                        Button(action: onEnterComposer) {
                            Image(systemName: hasSavedNote ? "pencil" : "plus")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .frame(width: 44, height: 44)
                                .contentShape(Circle())
                                .modifier(
                                    HighlightGlassOrbMorphModifier(
                                        prominentTint: t.accent.opacity(isDark ? 0.24 : 0.12),
                                        morphID: "hl-commit-orb",
                                        namespace: morphNamespace
                                    )
                                )
                        }
                        .quranLiquidPress(intensity: 1.4)
                        .accessibilityLabel(L.editLabel(language))
                    }
                }
            }
            .animation(.interpolatingSpring(mass: 0.42, stiffness: 275, damping: 16.0), value: isComposing)
            .animation(.interpolatingSpring(mass: 0.42, stiffness: 280, damping: 16.2), value: expandedCard)
            .animation(.interpolatingSpring(mass: 0.36, stiffness: 310, damping: 14.5), value: activeColor)
        }
        .onAppear {
            localNoteText = draft.note
        }
        .onChange(of: draft.id) { _, _ in
            localNoteText = draft.note
        }
    }
}

// MARK: - Progressive Tempo-Filled Multi-Mode Live Audio Lyric Pillbar (Per Kata + Arti · Satu Baris Ayat Arab RTL · Mati)

private struct QuranProgressiveArabicWord: View {
    let text: String
    let font: Font
    let fillFraction: Double
    let activeColor: Color
    let idleColor: Color

    var body: some View {
        let clamped = min(1.0, max(0.0, fillFraction))
        if clamped >= 0.995 {
            Text(text)
                .font(font)
                .foregroundStyle(activeColor)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        } else if clamped <= 0.005 {
            Text(text)
                .font(font)
                .foregroundStyle(idleColor)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        } else {
            // Single-pass GPU LinearGradient shader (physical right x:1 -> physical left x:0):
            // Zero GeometryReader, zero .mask offscreen render target, zero duplicate Text layout inside GlassEffectContainer!
            let softEdge = min(1.0, clamped + 0.035)
            Text(text)
                .font(font)
                .foregroundStyle(
                    LinearGradient(
                        stops: [
                            .init(color: activeColor, location: 0.0),
                            .init(color: activeColor, location: clamped),
                            .init(color: idleColor, location: softEdge),
                            .init(color: idleColor, location: 1.0)
                        ],
                        startPoint: UnitPoint(x: 1.0, y: 0.5),
                        endPoint: UnitPoint(x: 0.0, y: 0.5)
                    )
                )
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
    }
}

/// Isolates 20Hz `scrubber.activeWordFill` updates strictly to the SINGLE active word view (zero re-renders on the other N-1 words!).
private struct QuranLiveActiveProgressiveWord: View {
    let text: String
    let wordPosition: Int
    let font: Font
    @ObservedObject var scrubber: QuranAudioScrubberState
    let activeColor: Color
    let idleColor: Color

    var body: some View {
        let liveFill: Double = (scrubber.activeWordPosition == wordPosition)
            ? min(1.0, max(0.08, scrubber.activeWordFill))
            : 0.55
        QuranProgressiveArabicWord(
            text: text,
            font: font,
            fillFraction: liveFill,
            activeColor: activeColor,
            idleColor: idleColor
        )
    }
}

// MARK: - Continuous Surah-Wide RTL Arabic Audio Stream Layout & Continuity Cache (120Hz Zero-Seam Multi-Ayah Tape)

@MainActor
private final class QuranContinuousArabicStreamCache {
    static let shared = QuranContinuousArabicStreamCache()

    struct MeasuredAyahSegment: Sendable {
        let segmentIndex: Int // 0 = Bismillah prelude (on surahs != 1, 9), 1...N = Ayah number
        let surahNumber: Int
        let words: [String]
        let wordStarts: [CGFloat] // Distance from Word 1's right edge moving leftward
        let wordWidths: [CGFloat]
        let wordsTotalWidth: CGFloat
        let leadingBadgeLabel: String? // Leading `[s:1]` pill when segmentIndex == 1 and no Bismillah prelude
        let leadingBadgeWidth: CGFloat
        let trailingBadgeLabel: String? // Boundary badge separating this segment from the next ayah (e.g. "1:2")
        let trailingBadgeWidth: CGFloat
        let trailingSealLabel: String? // End-of-surah seal after the final ayah
        let trailingSealWidth: CGFloat
        let segmentAdvance: CGFloat // Exact distance from this segment's Word 1 right edge to the next segment's Word 1 right edge
    }

    private var cache: [String: MeasuredAyahSegment] = [:]
    private let wordSpacing: CGFloat = 8.5
    private let badgeSideGap: CGFloat = 10.5

    func clearIfOverCapacity() {
        if cache.count > 900 {
            cache.removeAll(keepingCapacity: true)
        }
    }

    nonisolated static func badgePillWidth(for label: String) -> CGFloat {
        let font = UIFont.monospacedDigitSystemFont(ofSize: 10.2, weight: .bold)
        let textW = ceil((label as NSString).size(withAttributes: [.font: font]).width)
        return max(30.0, textW + 14.0)
    }

    func measuredSegment(
        surahNumber: Int,
        totalAyahs: Int,
        segmentIndex: Int,
        wordStrings: [String],
        fontChoice: ArabicFontChoice,
        fontSize: CGFloat,
        wbwRevision: Int
    ) -> MeasuredAyahSegment {
        let key = "\(surahNumber)-\(totalAyahs)-\(segmentIndex)-\(fontChoice.rawValue)-\(Int(fontSize * 10))-\(wordStrings.count)-\(wbwRevision)"
        if let hit = cache[key] {
            return hit
        }
        clearIfOverCapacity()

        let uiFont = fontChoice.uiFont(size: fontSize)
        let attrs: [NSAttributedString.Key: Any] = [.font: uiFont]

        var starts: [CGFloat] = []
        var widths: [CGFloat] = []
        starts.reserveCapacity(wordStrings.count)
        widths.reserveCapacity(wordStrings.count)

        var cursor: CGFloat = 0
        for (idx, w) in wordStrings.enumerated() {
            if idx > 0 {
                cursor += wordSpacing
            }
            let measured = max(6.0, ceil((w as NSString).size(withAttributes: attrs).width))
            starts.append(cursor)
            widths.append(measured)
            cursor += measured
        }
        let wordsTotal = cursor

        let hasBismillahSeg = (surahNumber != 1 && surahNumber != 9)
        let leadLabel: String? = (segmentIndex == 1 && !hasBismillahSeg) ? "\(surahNumber):1" : nil
        let leadW: CGFloat = leadLabel.map { Self.badgePillWidth(for: $0) } ?? 0

        let nextAyahNum = segmentIndex + 1
        let hasNextAyah = (nextAyahNum >= 1 && nextAyahNum <= totalAyahs)
        let badgeLabel: String? = hasNextAyah ? "\(surahNumber):\(nextAyahNum)" : nil
        let badgeW: CGFloat = badgeLabel.map { Self.badgePillWidth(for: $0) } ?? 0

        let sealLabel: String? = (!hasNextAyah && segmentIndex == totalAyahs) ? "\(surahNumber):\(totalAyahs)" : nil
        let sealW: CGFloat = sealLabel.map { Self.badgePillWidth(for: $0) } ?? 0

        let advance: CGFloat = hasNextAyah
            ? (wordsTotal + badgeSideGap * 2.0 + badgeW)
            : (wordsTotal + (sealW > 0 ? badgeSideGap + sealW : 0))

        let built = MeasuredAyahSegment(
            segmentIndex: segmentIndex,
            surahNumber: surahNumber,
            words: wordStrings,
            wordStarts: starts,
            wordWidths: widths,
            wordsTotalWidth: wordsTotal,
            leadingBadgeLabel: leadLabel,
            leadingBadgeWidth: leadW,
            trailingBadgeLabel: badgeLabel,
            trailingBadgeWidth: badgeW,
            trailingSealLabel: sealLabel,
            trailingSealWidth: sealW,
            segmentAdvance: advance
        )
        cache[key] = built
        return built
    }
}

@MainActor
private final class ContinuousArabicTapeTracker {
    var trackedSurah: Int = -1
    var trackedSegment: Int = -999
    var lastRawLocalX: CGFloat = 0
    var lastEffectiveLocalX: CGFloat = 0
    var lastSegmentAdvance: CGFloat = 0
    var carryOffset: CGFloat = 0
    var smoothedLocalX: CGFloat = 0
    var hasSeeded: Bool = false
    var lastUptime: TimeInterval = 0

    func step(
        surahNumber: Int,
        segmentIndex: Int,
        rawLocalX: CGFloat,
        segmentAdvance: CGFloat,
        uptime: TimeInterval
    ) -> CGFloat {
        let dt: CGFloat = (lastUptime > 0) ? CGFloat(min(0.06, max(0.0, uptime - lastUptime))) : (1.0 / 60.0)
        lastUptime = uptime

        if !hasSeeded || surahNumber != trackedSurah {
            hasSeeded = true
            trackedSurah = surahNumber
            trackedSegment = segmentIndex
            carryOffset = 0
            smoothedLocalX = rawLocalX
        } else if segmentIndex != trackedSegment {
            if segmentIndex == trackedSegment + 1 {
                // Seamless sequential advance (e.g. Bismillah -> Ayah 1, or Ayah k -> Ayah k+1):
                // Preserve exact 0.000pt screen continuity across the segment boundary and glide any MP3 cut residual smoothly to 0!
                let prevRemaining = lastSegmentAdvance - lastEffectiveLocalX
                carryOffset = min(150.0, max(-150.0, rawLocalX + prevRemaining))
                smoothedLocalX = rawLocalX
            } else {
                // Explicit user skip/jump to a non-adjacent verse
                carryOffset = 0
                smoothedLocalX = rawLocalX
            }
            trackedSegment = segmentIndex
        } else {
            // Smooth monotonic intra-ayah glide (filters out discrete word-boundary steps while staying tight to audio tempo!)
            let alpha = 1.0 - exp(-dt * 16.0)
            if rawLocalX >= smoothedLocalX - 3.0 {
                let target = max(smoothedLocalX, rawLocalX)
                smoothedLocalX += (target - smoothedLocalX) * alpha
            } else {
                // User scrubbed backward within the same ayah
                smoothedLocalX = rawLocalX
            }
        }

        if abs(carryOffset) > 0.15 {
            carryOffset *= exp(-dt * 6.8)
        } else {
            carryOffset = 0
        }

        let effective = smoothedLocalX - carryOffset
        lastRawLocalX = rawLocalX
        lastEffectiveLocalX = effective
        lastSegmentAdvance = segmentAdvance
        return effective
    }
}

// MARK: - Hardware-Accelerated UIKit CADisplayLink Glyph & Stream Renderers (120Hz Live During Scroll — Zero SwiftUI TimelineView Re-Evaluations!)

@MainActor
private final class QuranStreamGlyphBitmapCache {
    static let shared = QuranStreamGlyphBitmapCache()

    let hBleed: CGFloat = 6.0
    let vPad: CGFloat = 10.0

    private var wordImages: [String: UIImage] = [:]
    private var pillImages: [String: UIImage] = [:]

    private static func rgbaKey(_ color: UIColor) -> UInt32 {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        let ri = UInt32(min(255, max(0, Int((r * 255.0).rounded()))))
        let gi = UInt32(min(255, max(0, Int((g * 255.0).rounded()))))
        let bi = UInt32(min(255, max(0, Int((b * 255.0).rounded()))))
        let ai = UInt32(min(255, max(0, Int((a * 255.0).rounded()))))
        return (ri << 24) | (gi << 16) | (bi << 8) | ai
    }

    func wordImage(
        text: String,
        measuredWidth: CGFloat,
        fontChoice: ArabicFontChoice,
        fontSize: CGFloat,
        color: UIColor,
        scale: CGFloat
    ) -> UIImage {
        let key = "\(fontChoice.rawValue)|\(Int(fontSize * 10))|\(Self.rgbaKey(color))|\(Int(scale * 10))|\(text)"
        if let hit = wordImages[key] {
            return hit
        }
        if wordImages.count > 1600 {
            wordImages.removeAll(keepingCapacity: true)
        }
        let uiFont = fontChoice.uiFont(size: fontSize)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: uiFont,
            .foregroundColor: color
        ]
        let rawSize = (text as NSString).size(withAttributes: attrs)
        let textH = max(fontSize * 1.35, ceil(rawSize.height))
        let canvasSize = CGSize(width: ceil(measuredWidth + hBleed * 2.0), height: ceil(textH + vPad * 2.0))
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = max(2.0, scale)
        fmt.opaque = false
        let img = UIGraphicsImageRenderer(size: canvasSize, format: fmt).image { _ in
            (text as NSString).draw(at: CGPoint(x: hBleed, y: vPad), withAttributes: attrs)
        }
        wordImages[key] = img
        return img
    }

    func pillImage(
        label: String,
        pillWidth: CGFloat,
        pillHeight: CGFloat,
        fillColor: UIColor,
        strokeColor: UIColor,
        textColor: UIColor,
        scale: CGFloat
    ) -> UIImage {
        let key = "pill|\(label)|\(Int(pillWidth * 10))|\(Self.rgbaKey(fillColor))|\(Self.rgbaKey(textColor))|\(Int(scale * 10))"
        if let hit = pillImages[key] {
            return hit
        }
        if pillImages.count > 500 {
            pillImages.removeAll(keepingCapacity: true)
        }
        let canvasSize = CGSize(width: ceil(pillWidth + 2.0), height: ceil(pillHeight + 2.0))
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = max(2.0, scale)
        fmt.opaque = false
        let img = UIGraphicsImageRenderer(size: canvasSize, format: fmt).image { _ in
            let rect = CGRect(x: 1.0, y: 1.0, width: pillWidth, height: pillHeight)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: pillHeight * 0.5)
            fillColor.setFill()
            path.fill()
            strokeColor.setStroke()
            path.lineWidth = 0.75
            path.stroke()

            let font = UIFont.monospacedDigitSystemFont(ofSize: 10.2, weight: .bold)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: textColor
            ]
            let textSize = (label as NSString).size(withAttributes: attrs)
            let drawPt = CGPoint(
                x: rect.midX - textSize.width * 0.5,
                y: rect.midY - textSize.height * 0.5
            )
            (label as NSString).draw(at: drawPt, withAttributes: attrs)
        }
        pillImages[key] = img
        return img
    }
}

private struct QuranHardwareProgressiveWordView: UIViewRepresentable {
    let text: String
    let wordPosition: Int
    let uiFont: UIFont
    let baselineShift: CGFloat
    let scrubber: QuranAudioScrubberState
    let activeColor: UIColor
    let idleColor: UIColor
    let isPaused: Bool

    func makeUIView(context: Context) -> HardwareProgressiveArabicWordUIView {
        let v = HardwareProgressiveArabicWordUIView()
        v.applyConfiguration(
            text: text,
            wordPosition: wordPosition,
            uiFont: uiFont,
            baselineShift: baselineShift,
            scrubber: scrubber,
            activeColor: activeColor,
            idleColor: idleColor,
            isPaused: isPaused
        )
        return v
    }

    func updateUIView(_ uiView: HardwareProgressiveArabicWordUIView, context: Context) {
        uiView.applyConfiguration(
            text: text,
            wordPosition: wordPosition,
            uiFont: uiFont,
            baselineShift: baselineShift,
            scrubber: scrubber,
            activeColor: activeColor,
            idleColor: idleColor,
            isPaused: isPaused
        )
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: HardwareProgressiveArabicWordUIView, context: Context) -> CGSize? {
        uiView.measuredIntrinsicSize()
    }

    final class HardwareProgressiveArabicWordUIView: UIView {
        private final class DisplayLinkProxy: NSObject {
            weak var owner: HardwareProgressiveArabicWordUIView?
            init(_ owner: HardwareProgressiveArabicWordUIView) {
                self.owner = owner
                super.init()
            }
            @objc func tick(_ link: CADisplayLink) {
                owner?.handleDisplayLinkTick()
            }
        }

        private let idleLabel = UILabel()
        private let activeLabel = UILabel()
        private let idleMask = CAGradientLayer()
        private let activeMask = CAGradientLayer()
        private var displayLink: CADisplayLink?

        private var currentText: String = ""
        private var currentWordPosition: Int = 1
        private var currentFont: UIFont = .systemFont(ofSize: 19)
        private var baselineShift: CGFloat = 0
        private weak var scrubber: QuranAudioScrubberState?
        private var isPaused: Bool = false
        private var lastRenderedFill: CGFloat = -1
        private var cachedTextSize: CGSize = CGSize(width: 24, height: 28)
        private let hPad: CGFloat = 3.0
        private let vPad: CGFloat = 2.0

        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = .clear
            isOpaque = false
            isUserInteractionEnabled = false
            clipsToBounds = false

            for lbl in [idleLabel, activeLabel] {
                lbl.backgroundColor = .clear
                lbl.isOpaque = false
                lbl.numberOfLines = 1
                lbl.textAlignment = .center
                lbl.clipsToBounds = false
                addSubview(lbl)
            }

            idleMask.startPoint = CGPoint(x: 1.0, y: 0.5)
            idleMask.endPoint = CGPoint(x: 0.0, y: 0.5)
            idleMask.colors = [
                UIColor.clear.cgColor,
                UIColor.clear.cgColor,
                UIColor.white.cgColor,
                UIColor.white.cgColor
            ]
            idleLabel.layer.mask = idleMask

            activeMask.startPoint = CGPoint(x: 1.0, y: 0.5)
            activeMask.endPoint = CGPoint(x: 0.0, y: 0.5)
            activeMask.colors = [
                UIColor.white.cgColor,
                UIColor.white.cgColor,
                UIColor.clear.cgColor,
                UIColor.clear.cgColor
            ]
            activeLabel.layer.mask = activeMask

            setContentHuggingPriority(.required, for: .horizontal)
            setContentCompressionResistancePriority(.required, for: .horizontal)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        deinit {
            displayLink?.invalidate()
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            updateDisplayLinkState()
        }

        func measuredIntrinsicSize() -> CGSize {
            CGSize(
                width: ceil(cachedTextSize.width + hPad * 2.0),
                height: min(36.0, ceil(cachedTextSize.height + vPad * 2.0))
            )
        }

        override var intrinsicContentSize: CGSize {
            measuredIntrinsicSize()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            let shifted = bounds.offsetBy(dx: 0, dy: baselineShift)
            idleLabel.frame = shifted
            activeLabel.frame = shifted
            let maskRect = idleLabel.bounds.insetBy(dx: 0, dy: -14)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            idleMask.frame = maskRect
            activeMask.frame = maskRect
            CATransaction.commit()
        }

        func applyConfiguration(
            text: String,
            wordPosition: Int,
            uiFont: UIFont,
            baselineShift: CGFloat,
            scrubber: QuranAudioScrubberState,
            activeColor: UIColor,
            idleColor: UIColor,
            isPaused: Bool
        ) {
            self.scrubber = scrubber
            self.currentWordPosition = wordPosition
            self.baselineShift = baselineShift
            self.isPaused = isPaused

            var needsMeasure = false
            if currentText != text {
                currentText = text
                idleLabel.text = text
                activeLabel.text = text
                needsMeasure = true
            }
            if currentFont.fontName != uiFont.fontName || abs(currentFont.pointSize - uiFont.pointSize) > 0.05 {
                currentFont = uiFont
                idleLabel.font = uiFont
                activeLabel.font = uiFont
                needsMeasure = true
            }
            idleLabel.textColor = idleColor
            activeLabel.textColor = activeColor

            if needsMeasure {
                let raw = (text as NSString).size(withAttributes: [.font: uiFont])
                cachedTextSize = CGSize(width: max(8.0, ceil(raw.width)), height: max(20.0, ceil(raw.height)))
                invalidateIntrinsicContentSize()
                setNeedsLayout()
            }

            lastRenderedFill = -1
            syncMaskFillImmediate()
            updateDisplayLinkState()
        }

        private func updateDisplayLinkState() {
            let shouldRun = (window != nil) && !isPaused
            if shouldRun {
                if displayLink == nil {
                    let proxy = DisplayLinkProxy(self)
                    let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkProxy.tick(_:)))
                    link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
                    // RunLoop.Mode.common keeps the progressive word ink gliding smoothly at 60-120fps DURING UIScrollView scrolling!
                    link.add(to: .main, forMode: .common)
                    displayLink = link
                }
            } else {
                displayLink?.invalidate()
                displayLink = nil
            }
        }

        private func handleDisplayLinkTick() {
            guard window != nil else {
                updateDisplayLinkState()
                return
            }
            syncMaskFillImmediate()
        }

        private func syncMaskFillImmediate() {
            let fill: CGFloat
            if let scrubber, scrubber.activeWordPosition == currentWordPosition {
                fill = CGFloat(min(1.0, max(0.16, scrubber.interpolatedActiveWordFill())))
            } else {
                fill = 1.0
            }
            guard abs(fill - lastRenderedFill) >= 0.004 else { return }
            lastRenderedFill = fill

            let clamped = min(1.0, max(0.0, fill))
            let locs: [NSNumber]
            if clamped >= 0.995 {
                locs = [0.0, 1.0, 1.0, 1.0]
            } else if clamped <= 0.005 {
                locs = [0.0, 0.0, 0.0, 1.0]
            } else {
                let soft = min(1.0, clamped + 0.04)
                locs = [
                    0.0,
                    NSNumber(value: Double(clamped)),
                    NSNumber(value: Double(soft)),
                    1.0
                ]
            }

            CATransaction.begin()
            CATransaction.setDisableActions(true)
            activeMask.locations = locs
            idleMask.locations = locs
            CATransaction.commit()
        }
    }
}

private struct QuranHardwareArabicStreamView: UIViewRepresentable {
    let repository: QuranRepository
    let wbwService: QuranWordByWordService
    let scrubber: QuranAudioScrubberState
    let tapeTracker: ContinuousArabicTapeTracker
    let fallbackSurahNumber: Int
    let fallbackAyah: Ayah
    let chapterNum: Int
    let activeAyahNum: Int
    let isBismillahPrelude: Bool
    let resolvedWordPos: Int?
    let wbwRevision: Int
    let language: AppLanguage
    let fontChoice: ArabicFontChoice
    let fontSize: CGFloat
    let verticalCenterShift: CGFloat
    let vividAccentUI: UIColor
    let idleInkUI: UIColor
    let primaryInkUI: UIColor
    let secondaryInkUI: UIColor
    let isDark: Bool
    let isPaused: Bool

    func makeUIView(context: Context) -> HardwareArabicStreamUIView {
        let v = HardwareArabicStreamUIView()
        updateUIView(v, context: context)
        return v
    }

    func updateUIView(_ uiView: HardwareArabicStreamUIView, context: Context) {
        uiView.applyConfiguration(
            repository: repository,
            wbwService: wbwService,
            scrubber: scrubber,
            tapeTracker: tapeTracker,
            fallbackSurahNumber: fallbackSurahNumber,
            fallbackAyah: fallbackAyah,
            chapterNum: chapterNum,
            activeAyahNum: activeAyahNum,
            isBismillahPrelude: isBismillahPrelude,
            resolvedWordPos: resolvedWordPos,
            wbwRevision: wbwRevision,
            language: language,
            fontChoice: fontChoice,
            fontSize: fontSize,
            verticalCenterShift: verticalCenterShift,
            vividAccentUI: vividAccentUI,
            idleInkUI: idleInkUI,
            primaryInkUI: primaryInkUI,
            secondaryInkUI: secondaryInkUI,
            isDark: isDark,
            isPaused: isPaused
        )
    }

    final class HardwareArabicStreamUIView: UIView {
        private final class DisplayLinkProxy: NSObject {
            weak var owner: HardwareArabicStreamUIView?
            init(_ owner: HardwareArabicStreamUIView) {
                self.owner = owner
                super.init()
            }
            @objc func tick(_ link: CADisplayLink) {
                owner?.handleDisplayLinkTick()
            }
        }

        private let edgeFadeMask = CAGradientLayer()
        private var displayLink: CADisplayLink?

        private weak var repository: QuranRepository?
        private weak var wbwService: QuranWordByWordService?
        private weak var scrubber: QuranAudioScrubberState?
        private var tapeTracker: ContinuousArabicTapeTracker?

        private var fallbackSurahNumber: Int = 1
        private var fallbackAyah: Ayah?
        private var chapterNum: Int = 1
        private var activeAyahNum: Int = 1
        private var isBismillahPrelude: Bool = false
        private var resolvedWordPos: Int? = nil
        private var wbwRevision: Int = 0
        private var language: AppLanguage = .indonesian
        private var fontChoice: ArabicFontChoice = .amiriQuran
        private var fontSize: CGFloat = 18.8
        private var verticalCenterShift: CGFloat = 0
        private var vividAccentUI: UIColor = .systemGreen
        private var idleInkUI: UIColor = .secondaryLabel
        private var primaryInkUI: UIColor = .label
        private var secondaryInkUI: UIColor = .secondaryLabel
        private var isDark: Bool = false
        private var isPaused: Bool = false

        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = .clear
            isOpaque = false
            isUserInteractionEnabled = false
            contentMode = .redraw

            edgeFadeMask.startPoint = CGPoint(x: 0.0, y: 0.5)
            edgeFadeMask.endPoint = CGPoint(x: 1.0, y: 0.5)
            edgeFadeMask.colors = [
                UIColor.black.withAlphaComponent(0.05).cgColor,
                UIColor.black.cgColor,
                UIColor.black.cgColor,
                UIColor.black.withAlphaComponent(0.05).cgColor
            ]
            edgeFadeMask.locations = [0.0, 0.045, 0.955, 1.0]
            layer.mask = edgeFadeMask
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        deinit {
            displayLink?.invalidate()
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            updateDisplayLinkState()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            edgeFadeMask.frame = bounds
            CATransaction.commit()
            setNeedsDisplay()
        }

        func applyConfiguration(
            repository: QuranRepository,
            wbwService: QuranWordByWordService,
            scrubber: QuranAudioScrubberState,
            tapeTracker: ContinuousArabicTapeTracker,
            fallbackSurahNumber: Int,
            fallbackAyah: Ayah,
            chapterNum: Int,
            activeAyahNum: Int,
            isBismillahPrelude: Bool,
            resolvedWordPos: Int?,
            wbwRevision: Int,
            language: AppLanguage,
            fontChoice: ArabicFontChoice,
            fontSize: CGFloat,
            verticalCenterShift: CGFloat,
            vividAccentUI: UIColor,
            idleInkUI: UIColor,
            primaryInkUI: UIColor,
            secondaryInkUI: UIColor,
            isDark: Bool,
            isPaused: Bool
        ) {
            self.repository = repository
            self.wbwService = wbwService
            self.scrubber = scrubber
            self.tapeTracker = tapeTracker
            self.fallbackSurahNumber = fallbackSurahNumber
            self.fallbackAyah = fallbackAyah
            self.chapterNum = chapterNum
            self.activeAyahNum = activeAyahNum
            self.isBismillahPrelude = isBismillahPrelude
            self.resolvedWordPos = resolvedWordPos
            self.wbwRevision = wbwRevision
            self.language = language
            self.fontChoice = fontChoice
            self.fontSize = fontSize
            self.verticalCenterShift = verticalCenterShift
            self.vividAccentUI = vividAccentUI
            self.idleInkUI = idleInkUI
            self.primaryInkUI = primaryInkUI
            self.secondaryInkUI = secondaryInkUI
            self.isDark = isDark
            self.isPaused = isPaused

            updateDisplayLinkState()
            setNeedsDisplay()
        }

        private func updateDisplayLinkState() {
            let shouldRun = (window != nil) && !isPaused
            if shouldRun {
                if displayLink == nil {
                    let proxy = DisplayLinkProxy(self)
                    let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkProxy.tick(_:)))
                    link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
                    // RunLoop.Mode.common keeps the Arabic recitation stream moving 100% smoothly while scrolling!
                    link.add(to: .main, forMode: .common)
                    displayLink = link
                }
            } else {
                displayLink?.invalidate()
                displayLink = nil
            }
        }

        private func handleDisplayLinkTick() {
            guard window != nil else {
                updateDisplayLinkState()
                return
            }
            setNeedsDisplay()
        }

        private func segmentWords(segmentIndex: Int, surahObj: Surah?) -> [String] {
            guard let repository, let wbwService else {
                return ["بِسْمِ", "ٱللَّهِ", "ٱلرَّحْمَٰنِ", "ٱلرَّحِيمِ"]
            }
            if segmentIndex == 0 {
                if let fatihah1 = repository.ayah(surah: 1, ayah: 1) {
                    let items = wbwService.words(surah: 1, ayah: fatihah1, language: language)
                    if !items.isEmpty { return items.map(\.arabic) }
                    return fatihah1.arabic.split(whereSeparator: { $0.isWhitespace }).map(String.init)
                }
                return ["بِسْمِ", "ٱللَّهِ", "ٱلرَّحْمَٰنِ", "ٱلرَّحِيمِ"]
            }
            if let s = surahObj, segmentIndex >= 1, segmentIndex <= s.ayahs.count {
                let a = s.ayahs[segmentIndex - 1]
                let items = wbwService.words(surah: chapterNum, ayah: a, language: language)
                if !items.isEmpty { return items.map(\.arabic) }
                return a.arabic.split(whereSeparator: { $0.isWhitespace }).map(String.init)
            }
            if let fb = fallbackAyah {
                let items = wbwService.words(surah: fallbackSurahNumber, ayah: fb, language: language)
                if !items.isEmpty { return items.map(\.arabic) }
                return fb.arabic.split(whereSeparator: { $0.isWhitespace }).map(String.init)
            }
            return []
        }

        private func computeRawLocalReadingX(
            segment: QuranContinuousArabicStreamCache.MeasuredAyahSegment,
            liveWordPos: Int?,
            uptime: TimeInterval
        ) -> CGFloat {
            guard let scrubber else { return 0 }
            let wordCount = segment.words.count
            guard wordCount > 0 else { return 0 }
            let wordsW = segment.wordsTotalWidth
            let fullSpan = max(wordsW, segment.segmentAdvance)
            let hasNextBadge = (segment.trailingBadgeWidth > 0)

            let timeFrac = CGFloat(scrubber.arabicReadingPointFraction(totalWordCount: wordCount, at: uptime))
            let timeDrivenX = timeFrac * (hasNextBadge ? (wordsW + (fullSpan - wordsW) * 0.72) : wordsW)

            if let pos = liveWordPos ?? scrubber.activeWordPosition {
                let idx = min(max(0, pos - 1), wordCount - 1)
                let subFill = CGFloat(min(1.0, max(0.0, scrubber.interpolatedActiveWordFill(at: uptime))))
                var wordX = segment.wordStarts[idx] + segment.wordWidths[idx] * subFill

                if idx == wordCount - 1 && hasNextBadge {
                    let tailFrac: CGFloat = {
                        if scrubber.durationMs > 220 {
                            let liveMs = scrubber.interpolatedLiveTimeMs(at: uptime)
                            let tailStart = scrubber.durationMs * 0.86
                            if liveMs > tailStart {
                                return CGFloat(min(1.0, max(0.0, (liveMs - tailStart) / max(40.0, scrubber.durationMs - tailStart))))
                            }
                        }
                        return max(0.0, (subFill - 0.82) / 0.18)
                    }()
                    wordX += (fullSpan - wordsW) * 0.82 * tailFrac
                }

                if scrubber.durationMs > 160 {
                    return min(fullSpan, max(0.0, wordX * 0.82 + timeDrivenX * 0.18))
                }
                return min(fullSpan, max(0.0, wordX))
            }

            return min(fullSpan, max(0.0, timeDrivenX))
        }

        override func draw(_ rect: CGRect) {
            let viewportW = bounds.width
            let viewportH = bounds.height
            guard viewportW > 8, viewportH > 8,
                  let repository,
                  let scrubber,
                  let tapeTracker,
                  let cg = UIGraphicsGetCurrentContext() else { return }

            let surahObj = repository.surah(chapterNum)
            let totalAyahs = max(1, surahObj?.ayahs.count ?? max(1, activeAyahNum))
            let hasBismillahSeg = (chapterNum != 1 && chapterNum != 9)
            let minSeg = hasBismillahSeg ? 0 : 1
            let currentSegIdx = isBismillahPrelude && hasBismillahSeg ? 0 : min(max(1, activeAyahNum), totalAyahs)
            let playheadX = viewportW * 0.58
            let uptime = ProcessInfo.processInfo.systemUptime
            let frameActiveWordPos = resolvedWordPos ?? scrubber.activeWordPosition
            let frameSubFill = CGFloat(min(1.0, max(0.08, scrubber.interpolatedActiveWordFill(at: uptime))))

            let measureCache = QuranContinuousArabicStreamCache.shared
            let bitmapCache = QuranStreamGlyphBitmapCache.shared
            let displayScale = window?.screen.scale ?? UIScreen.main.scale

            let currentWords = segmentWords(segmentIndex: currentSegIdx, surahObj: surahObj)
            let activeSeg = measureCache.measuredSegment(
                surahNumber: chapterNum,
                totalAyahs: totalAyahs,
                segmentIndex: currentSegIdx,
                wordStrings: currentWords,
                fontChoice: fontChoice,
                fontSize: fontSize,
                wbwRevision: wbwRevision
            )
            let rawLocalX = computeRawLocalReadingX(
                segment: activeSeg,
                liveWordPos: frameActiveWordPos,
                uptime: uptime
            )
            let effectiveLocalX = tapeTracker.step(
                surahNumber: chapterNum,
                segmentIndex: currentSegIdx,
                rawLocalX: rawLocalX,
                segmentAdvance: activeSeg.segmentAdvance,
                uptime: uptime
            )
            let curSegRightX = playheadX + effectiveLocalX
            var visiblePlacements: [(seg: QuranContinuousArabicStreamCache.MeasuredAyahSegment, rightX: CGFloat)] = [
                (activeSeg, curSegRightX)
            ]

            var rightCursorX = curSegRightX
            var prevIdx = currentSegIdx - 1
            while prevIdx >= minSeg && rightCursorX < viewportW + 64 {
                let pWords = segmentWords(segmentIndex: prevIdx, surahObj: surahObj)
                let pSeg = measureCache.measuredSegment(
                    surahNumber: chapterNum,
                    totalAyahs: totalAyahs,
                    segmentIndex: prevIdx,
                    wordStrings: pWords,
                    fontChoice: fontChoice,
                    fontSize: fontSize,
                    wbwRevision: wbwRevision
                )
                let pSegRightX = rightCursorX + pSeg.segmentAdvance
                visiblePlacements.append((pSeg, pSegRightX))
                rightCursorX = pSegRightX
                prevIdx -= 1
            }

            var leftCursorX = curSegRightX - activeSeg.segmentAdvance
            var nextIdx = currentSegIdx + 1
            while nextIdx <= totalAyahs && leftCursorX > -64 {
                let nWords = segmentWords(segmentIndex: nextIdx, surahObj: surahObj)
                let nSeg = measureCache.measuredSegment(
                    surahNumber: chapterNum,
                    totalAyahs: totalAyahs,
                    segmentIndex: nextIdx,
                    wordStrings: nWords,
                    fontChoice: fontChoice,
                    fontSize: fontSize,
                    wbwRevision: wbwRevision
                )
                visiblePlacements.append((nSeg, leftCursorX))
                leftCursorX -= nSeg.segmentAdvance
                nextIdx += 1
            }

            let centerY = viewportH * 0.5 + verticalCenterShift
            let badgeCenterY = viewportH * 0.5
            let hBleed = bitmapCache.hBleed

            let passedPillFill = vividAccentUI.withAlphaComponent(isDark ? 0.24 : 0.16)
            let upcomingPillFill = primaryInkUI.withAlphaComponent(isDark ? 0.10 : 0.065)
            let passedPillStroke = vividAccentUI.withAlphaComponent(isDark ? 0.48 : 0.34)
            let upcomingPillStroke = primaryInkUI.withAlphaComponent(isDark ? 0.20 : 0.14)

            func drawBoundaryPill(label: String, pillRightX: CGFloat, pillW: CGFloat, isPassed: Bool) {
                let pillLeftX = pillRightX - pillW
                guard pillRightX >= -24 && pillLeftX <= viewportW + 24 else { return }
                let pillH: CGFloat = 19.5
                let img = bitmapCache.pillImage(
                    label: label,
                    pillWidth: pillW,
                    pillHeight: pillH,
                    fillColor: isPassed ? passedPillFill : upcomingPillFill,
                    strokeColor: isPassed ? passedPillStroke : upcomingPillStroke,
                    textColor: isPassed ? vividAccentUI : secondaryInkUI,
                    scale: displayScale
                )
                img.draw(at: CGPoint(x: pillLeftX - 1.0, y: badgeCenterY - pillH * 0.5 - 1.0))
            }

            for item in visiblePlacements {
                let seg = item.seg
                let segRightX = item.rightX

                if let leadLabel = seg.leadingBadgeLabel, seg.leadingBadgeWidth > 0 {
                    drawBoundaryPill(
                        label: leadLabel,
                        pillRightX: segRightX + 10.5 + seg.leadingBadgeWidth,
                        pillW: seg.leadingBadgeWidth,
                        isPassed: true
                    )
                }

                let livePos = (seg.segmentIndex == currentSegIdx) ? frameActiveWordPos : nil
                let liveSubFill = (seg.segmentIndex == currentSegIdx) ? frameSubFill : 0.0

                for i in 0..<seg.words.count {
                    let wRight = segRightX - seg.wordStarts[i]
                    let wWidth = seg.wordWidths[i]
                    let wLeft = wRight - wWidth
                    if wRight < -18 { break }
                    if wLeft > viewportW + 18 { continue }

                    let wordStr = seg.words[i]
                    let wordPos1Based = i + 1

                    func drawFullWord(color: UIColor) {
                        let img = bitmapCache.wordImage(
                            text: wordStr,
                            measuredWidth: wWidth,
                            fontChoice: fontChoice,
                            fontSize: fontSize,
                            color: color,
                            scale: displayScale
                        )
                        let imgSize = img.size
                        img.draw(
                            in: CGRect(
                                x: wLeft - hBleed,
                                y: centerY - imgSize.height * 0.5,
                                width: imgSize.width,
                                height: imgSize.height
                            )
                        )
                    }

                    func drawSplitWord(activeSpanFromRight: CGFloat) {
                        let idleImg = bitmapCache.wordImage(
                            text: wordStr,
                            measuredWidth: wWidth,
                            fontChoice: fontChoice,
                            fontSize: fontSize,
                            color: idleInkUI,
                            scale: displayScale
                        )
                        let activeImg = bitmapCache.wordImage(
                            text: wordStr,
                            measuredWidth: wWidth,
                            fontChoice: fontChoice,
                            fontSize: fontSize,
                            color: vividAccentUI,
                            scale: displayScale
                        )
                        let imgSize = idleImg.size
                        let targetRect = CGRect(
                            x: wLeft - hBleed,
                            y: centerY - imgSize.height * 0.5,
                            width: imgSize.width,
                            height: imgSize.height
                        )
                        idleImg.draw(in: targetRect)

                        cg.saveGState()
                        let clipLeft = wRight - activeSpanFromRight
                        cg.clip(to: CGRect(x: clipLeft, y: -12, width: (wRight + hBleed + 2.0) - clipLeft, height: viewportH + 24))
                        activeImg.draw(in: targetRect)
                        cg.restoreGState()
                    }

                    if seg.segmentIndex < currentSegIdx {
                        drawFullWord(color: vividAccentUI)
                    } else if seg.segmentIndex > currentSegIdx {
                        drawFullWord(color: idleInkUI)
                    } else if let activeP = livePos {
                        if wordPos1Based < activeP {
                            drawFullWord(color: vividAccentUI)
                        } else if wordPos1Based > activeP {
                            drawFullWord(color: idleInkUI)
                        } else {
                            let span = max(1.0, (wWidth + hBleed) * liveSubFill)
                            drawSplitWord(activeSpanFromRight: span)
                        }
                    } else {
                        if wLeft >= playheadX {
                            drawFullWord(color: vividAccentUI)
                        } else if wRight <= playheadX {
                            drawFullWord(color: idleInkUI)
                        } else {
                            drawSplitWord(activeSpanFromRight: max(1.0, wRight - playheadX))
                        }
                    }
                }

                if let badge = seg.trailingBadgeLabel, seg.trailingBadgeWidth > 0 {
                    let pillRightX = segRightX - seg.wordsTotalWidth - 10.5
                    let pillMidX = pillRightX - seg.trailingBadgeWidth * 0.5
                    let isPassed = (seg.segmentIndex < currentSegIdx) || (pillMidX >= playheadX)
                    drawBoundaryPill(
                        label: badge,
                        pillRightX: pillRightX,
                        pillW: seg.trailingBadgeWidth,
                        isPassed: isPassed
                    )
                } else if let seal = seg.trailingSealLabel, seg.trailingSealWidth > 0 {
                    let pillRightX = segRightX - seg.wordsTotalWidth - 10.5
                    let isPassed = (pillRightX - seg.trailingSealWidth * 0.5) >= playheadX
                    drawBoundaryPill(
                        label: seal,
                        pillRightX: pillRightX,
                        pillW: seg.trailingSealWidth,
                        isPassed: isPassed
                    )
                }
            }
        }
    }
}

struct QuranLiveWordGlossBar: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared
    @ObservedObject private var wbwService = QuranWordByWordService.shared

    let surahNumber: Int
    let ayah: Ayah
    let activeWordPosition: Int?
    let scrubber: QuranAudioScrubberState
    var mode: AudioLyricBarMode = .wordByWord
    let language: AppLanguage
    var barHeight: CGFloat = 44
    var isCompactInline: Bool = false
    var appliesGlassChrome: Bool = true
    var chapterSurahNumber: Int? = nil
    var currentChapterAyahNumber: Int? = nil
    var isPlayingBismillahPrelude: Bool = false
    var isHostedInRootTabAccessory: Bool = false

    @State private var isScrubberAdvancing: Bool = true
    @State private var tapeTracker = ContinuousArabicTapeTracker()

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var effectiveChapterSurahNumber: Int {
        chapterSurahNumber ?? surahNumber
    }

    private static func highClarityAudioAccent(
        accent: Color,
        softGold: Color,
        theme: QuranAppTheme,
        isDark: Bool
    ) -> Color {
        let base = (theme == .ink) ? softGold : accent
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        let ui = UIColor(base).resolvedColor(with: traits)
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
        if ui.getHue(&h, saturation: &s, brightness: &b, alpha: &a) {
            if s < 0.14 {
                return isDark
                    ? Color(red: 0.97, green: 0.80, blue: 0.38)
                    : Color(red: 0.68, green: 0.42, blue: 0.06)
            }
            let boostedS = min(1.0, max(s * 1.28, s + 0.16))
            let boostedB = isDark
                ? max(0.92, min(1.0, b * 1.16))
                : min(0.68, max(0.40, b * 0.88))
            return Color(hue: Double(h), saturation: Double(boostedS), brightness: Double(boostedB))
        }
        return base
    }

    var body: some View {
        let t = theme.tokens
        let rev = wbwService.revision
        let words = wbwService.words(surah: surahNumber, ayah: ayah, language: language)
        let resolvedPos = max(1, activeWordPosition ?? 1)
        let vividAccent = Self.highClarityAudioAccent(
            accent: t.accent,
            softGold: t.softGold,
            theme: theme,
            isDark: isDarkResolved
        )
        let targetChapterNum = effectiveChapterSurahNumber

        Group {
            if mode == .arabicAyahLine {
                continuousSurahArabicStreamCapsule(
                    chapterNum: targetChapterNum,
                    activeAyahNum: currentChapterAyahNumber ?? ayah.number,
                    isBismillahPrelude: isPlayingBismillahPrelude,
                    resolvedWordPos: activeWordPosition,
                    wbwRevision: rev,
                    vividAccent: vividAccent,
                    tokens: t
                )
            } else if mode == .wordByWord {
                if !words.isEmpty {
                    perWordAndMeaningCapsule(words: words, resolvedPos: resolvedPos, vividAccent: vividAccent, tokens: t)
                }
            }
        }
        .onAppear {
            isScrubberAdvancing = scrubber.isActivelyAdvancing
        }
        .onReceive(scrubber.$isActivelyAdvancing.removeDuplicates()) { advancing in
            isScrubberAdvancing = advancing
        }
        .task(id: "\(targetChapterNum)-\(language.rawValue)") {
            await wbwService.ensureChapterLoaded(surah: targetChapterNum, language: language)
        }
    }

    @ViewBuilder
    private func maybeWrapGlass<Content: View>(_ content: Content) -> some View {
        if appliesGlassChrome {
            content.quranGlassCapsule(interactive: false)
        } else {
            content
        }
    }

    /// Continuous, unbroken multi-ayah RTL Arabic running stream spanning from the start of the Surah all the way to the last word of the last Ayah,
    /// driven directly by UIKit `CADisplayLink` in `RunLoop.Mode.common` so it keeps gliding smoothly during 120Hz scrolling with ZERO SwiftUI re-renders!
    private func continuousSurahArabicStreamCapsule(
        chapterNum: Int,
        activeAyahNum: Int,
        isBismillahPrelude: Bool,
        resolvedWordPos: Int?,
        wbwRevision: Int,
        vividAccent: Color,
        tokens t: QuranThemeTokens
    ) -> some View {
        let fontChoice = store.arabicFontChoice
        let fontSize: CGFloat = isCompactInline ? 18.4 : 19.5
        let verticalCenterShift: CGFloat = (fontChoice == .amiriQuran) ? -1.2 : 0.0
        let isDark = isDarkResolved
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        let vividUI = UIColor(vividAccent).resolvedColor(with: traits)
        let primaryUI = UIColor(t.primaryInk).resolvedColor(with: traits)
        let secondaryUI = UIColor(t.secondaryInk).resolvedColor(with: traits)
        let idleUI = primaryUI.withAlphaComponent(isDark ? 0.66 : 0.58)
        let shouldPause = !isScrubberAdvancing
            || chrome.activeDrawerCount > 0
            || (isHostedInRootTabAccessory && (chrome.isTabBarHidden || store.isInsideSurahReader))
            || scenePhase != .active

        return maybeWrapGlass(
            QuranHardwareArabicStreamView(
                repository: repository,
                wbwService: wbwService,
                scrubber: scrubber,
                tapeTracker: tapeTracker,
                fallbackSurahNumber: surahNumber,
                fallbackAyah: ayah,
                chapterNum: chapterNum,
                activeAyahNum: activeAyahNum,
                isBismillahPrelude: isBismillahPrelude,
                resolvedWordPos: resolvedWordPos,
                wbwRevision: wbwRevision,
                language: language,
                fontChoice: fontChoice,
                fontSize: fontSize,
                verticalCenterShift: verticalCenterShift,
                vividAccentUI: vividUI,
                idleInkUI: idleUI,
                primaryInkUI: primaryUI,
                secondaryInkUI: secondaryUI,
                isDark: isDark,
                isPaused: shouldPause
            )
            .padding(.horizontal, 7.0)
            .frame(maxWidth: .infinity)
            .frame(height: barHeight)
            .clipShape(Capsule(style: .continuous))
        )
        .id("lyric-ar-surah-stream-\(chapterNum)")
    }

    private func perWordAndMeaningCapsule(
        words: [QuranWordItem],
        resolvedPos: Int,
        vividAccent: Color,
        tokens t: QuranThemeTokens
    ) -> some View {
        let clampedIdx = min(max(0, resolvedPos - 1), words.count - 1)
        let activeItem = words[clampedIdx]
        let meaning = QuranWordByWordService.resolvedWordMeaning(
            item: activeItem,
            wordIndex: clampedIdx,
            totalWords: words.count,
            ayah: ayah,
            language: language
        )
        let wordKey = "\(ayah.globalNumber)-\(activeItem.position)"
        let uiFont = store.arabicFontChoice.uiFont(size: isCompactInline ? 18.8 : 20.2)
        let baselineShift: CGFloat = (store.arabicFontChoice == .amiriQuran) ? 1.0 : 0.0
        let isDark = isDarkResolved
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        let vividUI = UIColor(vividAccent).resolvedColor(with: traits)
        let idleUI = UIColor(t.primaryInk).resolvedColor(with: traits).withAlphaComponent(isDark ? 0.60 : 0.52)
        let shouldPauseFill = !isScrubberAdvancing
            || chrome.activeDrawerCount > 0
            || (isHostedInRootTabAccessory && (chrome.isTabBarHidden || store.isInsideSurahReader))
            || scenePhase != .active

        return maybeWrapGlass(
            ZStack {
                HStack(spacing: 7.5) {
                    if !meaning.isEmpty {
                        Text(meaning)
                            .font(.system(size: isCompactInline ? 12.8 : 13.6, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .truncationMode(.tail)

                        Circle()
                            .fill(vividAccent.opacity(0.75))
                            .frame(width: 3.8, height: 3.8)
                    }

                    QuranHardwareProgressiveWordView(
                        text: activeItem.arabic,
                        wordPosition: activeItem.position,
                        uiFont: uiFont,
                        baselineShift: baselineShift,
                        scrubber: scrubber,
                        activeColor: vividUI,
                        idleColor: idleUI,
                        isPaused: shouldPauseFill
                    )
                    .fixedSize(horizontal: true, vertical: true)
                }
                .id("wbw-pair-\(wordKey)")
                .transition(
                    .asymmetric(
                        insertion: AnyTransition(.blurReplace).combined(with: .offset(y: 4)),
                        removal: AnyTransition(.blurReplace).combined(with: .offset(y: -4))
                    )
                )
            }
            .padding(.horizontal, 11)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .frame(height: barHeight)
            .clipShape(Capsule(style: .continuous))
            .animation(.spring(response: 0.28, dampingFraction: 0.88), value: wordKey)
        )
    }
}

// MARK: - Apple Music-Style Native Liquid Glass Reader Bottom Dock Components

private struct HifzVoiceLiveWaveformBars: View {
    @ObservedObject var meter: HifzVoiceLevelMeter
    let isActive: Bool
    let tint: Color

    var body: some View {
        HStack(alignment: .center, spacing: 2.2) {
            ForEach(0..<5, id: \.self) { idx in
                let raw = idx < meter.bands.count ? meter.bands[idx] : 0.22
                let h: CGFloat = isActive ? (5.0 + raw * 13.0) : 5.0
                Capsule(style: .continuous)
                    .fill(tint)
                    .frame(width: 2.4, height: h)
            }
        }
        .frame(width: 22, height: 22)
        .animation(.linear(duration: 0.06), value: meter.level)
    }
}

private struct ReaderBottomDockBar: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @ObservedObject var activeVerse: QuranActiveVerseState
    @ObservedObject var hifzVoice: QuranHifzVoiceService

    let audio: QuranAudioPlayer
    let surah: Surah?
    let displayMode: ReaderDisplayMode
    let isInSurahTafsirMode: Bool
    let tafsirStudyAyahNumber: Int
    let visiblePageNumber: Int
    let visibleJuzNumber: Int
    let revealedHifzPages: Set<Int>
    let revealedHifzAyahs: Set<Int>
    let readerDockNamespace: Namespace.ID
    let onOpenQuickJump: () -> Void
    let onStartRecitation: () -> Void
    let onToggleVoiceHifz: () -> Void
    let onStepVoiceHifzVerse: () -> Void

    @State private var showHifzAudioNotice: Bool = false
    @State private var hifzNoticeTask: Task<Void, Never>? = nil

    private func triggerHifzAudioNotice() {
        QuranHaptics.light()
        hifzNoticeTask?.cancel()
        withAnimation(QuranLiquidSpring.islandMorph) {
            showHifzAudioNotice = true
        }
        hifzNoticeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(QuranLiquidSpring.islandMorph) {
                showHifzAudioNotice = false
            }
        }
    }

    @ViewBuilder
    private func dockGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let hasAudio = activeVerse.hasActiveTrack
        let isHifzLocked = store.hifzBlurMode.isActive
        let isHifzVoiceEligible = isHifzLocked && !isInSurahTafsirMode
        let isVoicePillExpanded = isHifzVoiceEligible && (hifzVoice.isListening || hifzVoice.isAuthorizing || hifzVoice.statusErrorMessage != nil)
        let isShowingHifzPill = isHifzLocked && showHifzAudioNotice && !isVoicePillExpanded
        let shouldCompactLeftPill = hasAudio || isShowingHifzPill || isVoicePillExpanded
        let activeNotice = store.savedFeedbackText ?? store.toastMessage
        let isSavedCheck = (store.savedFeedbackText != nil)
        let isRecitingAyahVeiled: Bool = {
            guard !isInSurahTafsirMode,
                  !activeVerse.isBismillahPrelude,
                  store.hifzBlurMode.isActive,
                  let aNum = activeVerse.ayahNumber,
                  let sNum = activeVerse.surahNumber,
                  let aObj = repository.ayah(surah: sNum, ayah: aNum) else {
                return false
            }
            if displayMode == .mushafPage || !store.showTranslation {
                return !revealedHifzPages.contains(aObj.page)
            }
            return !revealedHifzAyahs.contains(aNum)
        }()

        let rowHeight: CGFloat = 46
        let totalAyahs = max(1, surah?.ayahCount ?? 1)
        let clampedTafsirVerse = min(totalAyahs, max(1, tafsirStudyAyahNumber))

        return dockGlassContainer {
            HStack(alignment: .center, spacing: 8) {
                if !hasAudio, let activeNotice {
                    HStack(spacing: 8) {
                        if isSavedCheck {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                        }
                        Text(activeNotice)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 18)
                    .frame(height: rowHeight)
                    .modifier(ReaderDockGlassCapsuleModifier(glassID: "reader-page-glass", namespace: readerDockNamespace))
                    .allowsHitTesting(false)
                } else {
                    Button(action: onOpenQuickJump) {
                        ZStack {
                            if shouldCompactLeftPill {
                                VStack(spacing: 0.5) {
                                    Text(isInSurahTafsirMode ? "\(clampedTafsirVerse)" : "\(visiblePageNumber)")
                                        .font(.system(size: 12, weight: .bold).monospacedDigit())
                                        .foregroundStyle(t.primaryInk)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                        .contentTransition(.numericText())
                                    Text("J\(visibleJuzNumber)")
                                        .font(.system(size: 8.5, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk)
                                        .lineLimit(1)
                                        .contentTransition(.numericText())
                                }
                                .frame(width: rowHeight, height: rowHeight)
                                .transition(
                                    .asymmetric(
                                        insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80)),
                                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80))
                                    )
                                )
                            } else if isInSurahTafsirMode {
                                HStack(spacing: 6) {
                                    Text("\(L.verse(lang)) \(clampedTafsirVerse)")
                                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.primaryInk)
                                        .contentTransition(.numericText())
                                    Text("· \(L.juzNumber(lang, visibleJuzNumber))")
                                        .font(.system(size: 12).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk)
                                        .contentTransition(.numericText())
                                }
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 16)
                                .frame(height: rowHeight)
                                .transition(
                                    .asymmetric(
                                        insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .leading)),
                                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .leading))
                                    )
                                )
                            } else {
                                HStack(spacing: 6) {
                                    Text("\(L.page(lang)) \(visiblePageNumber)")
                                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.primaryInk)
                                        .contentTransition(.numericText())
                                    Text("· \(L.juzNumber(lang, visibleJuzNumber))")
                                        .font(.system(size: 12).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk)
                                        .contentTransition(.numericText())
                                }
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 16)
                                .frame(height: rowHeight)
                                .transition(
                                    .asymmetric(
                                        insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .leading)),
                                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .leading))
                                    )
                                )
                            }
                        }
                        .clipShape(Capsule(style: .continuous))
                        .contentShape(Capsule(style: .continuous))
                        .modifier(ReaderDockGlassCapsuleModifier(glassID: "reader-page-glass", namespace: readerDockNamespace))
                        .animation(QuranLiquidSpring.islandMorph, value: shouldCompactLeftPill)
                        .animation(QuranLiquidSpring.islandMorph, value: isInSurahTafsirMode)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(L.page(lang)) \(visiblePageNumber), \(L.juzNumber(lang, visibleJuzNumber))")
                }

                if hasAudio && !store.hifzBlurMode.isActive {
                    SmartAudioLiquidRow(
                        namespace: readerDockNamespace,
                        pillGlassID: "reader-smart-audio-pill",
                        orbGlassID: "reader-smart-audio-orb",
                        barHeight: rowHeight,
                        isCompactInline: true,
                        activeNotice: activeNotice,
                        isSavedCheck: isSavedCheck,
                        suppressLiveLyrics: isRecitingAyahVeiled,
                        wrapsInOwnGlassContainer: false
                    )
                } else if isShowingHifzPill {
                    Spacer(minLength: 6)

                    Button {
                        QuranHaptics.light()
                        hifzNoticeTask?.cancel()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            showHifzAudioNotice = false
                        }
                    } label: {
                        HStack(spacing: 6.5) {
                            Image(systemName: "rectangle.portrait.on.rectangle.portrait.fill")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Text(
                                L.m(
                                    lang,
                                    en: "Turn off Hifz mode first",
                                    id: "Matikan mode Hifz dulu",
                                    nl: "Zet Hifz-modus eerst uit",
                                    fr: "Désactivez le mode Hifz",
                                    de: "Hifz-Modus zuerst beenden",
                                    zh: "请先关闭背诵模式",
                                    ja: "先に暗記モードをオフに"
                                )
                            )
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                        }
                        .padding(.horizontal, 15)
                        .frame(height: rowHeight)
                        .contentShape(Capsule(style: .continuous))
                        .modifier(ReaderDockGlassCapsuleModifier(glassID: "reader-smart-audio-orb", namespace: readerDockNamespace))
                    }
                    .buttonStyle(.plain)
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.86, anchor: .trailing)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.86, anchor: .trailing))
                        )
                    )
                } else if isVoicePillExpanded {
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(t.accent.opacity(0.14))
                                .frame(width: 30, height: 30)
                            if hifzVoice.isAuthorizing {
                                ProgressView()
                                    .controlSize(.mini)
                                    .tint(t.accent)
                            } else if hifzVoice.statusErrorMessage != nil {
                                Image(systemName: "mic.slash")
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                            } else {
                                HifzVoiceLiveWaveformBars(
                                    meter: hifzVoice.meter,
                                    isActive: hifzVoice.isListening,
                                    tint: t.accent
                                )
                            }
                        }

                        if let errText = hifzVoice.statusErrorMessage {
                            Text(errText)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.80)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            Button(action: onStepVoiceHifzVerse) {
                                VStack(alignment: .leading, spacing: 0.5) {
                                    Text("\(L.verse(lang)) \(hifzVoice.targetAyahNumber) · \(hifzVoice.revealedVeiledCount)/\(max(1, hifzVoice.totalVeiledCount))")
                                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.primaryInk)
                                        .lineLimit(1)
                                        .contentTransition(.numericText())

                                    if let matched = hifzVoice.lastMatchedArabicWord, !matched.isEmpty {
                                        Text(matched)
                                            .font(store.arabicFontChoice.swiftUIFont(size: 12.5))
                                            .foregroundStyle(t.accent)
                                            .lineLimit(1)
                                    } else {
                                        Text(
                                            L.m(
                                                lang,
                                                en: "Recite to reveal…",
                                                id: "Lafalkan ayat…",
                                                nl: "Reciteer vers…",
                                                fr: "Récitez le verset…",
                                                de: "Vers rezitieren…",
                                                zh: "朗诵自动揭词…",
                                                ja: "暗唱して表示…"
                                            )
                                        )
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundStyle(t.secondaryInk)
                                        .lineLimit(1)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            QuranHaptics.light()
                            hifzVoice.stopListening()
                        } label: {
                            Image(systemName: hifzVoice.statusErrorMessage != nil ? "xmark" : "stop.fill")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(t.primaryButtonLabel)
                                .frame(width: 30, height: 30)
                                .background(t.accent, in: Circle())
                        }
                        .quranLiquidPress(intensity: 1.08)
                    }
                    .padding(.leading, 9)
                    .padding(.trailing, 8)
                    .frame(maxWidth: .infinity)
                    .frame(height: rowHeight)
                    .contentShape(Capsule(style: .continuous))
                    .modifier(ReaderDockGlassCapsuleModifier(glassID: "reader-hifz-voice-pill", namespace: readerDockNamespace))
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.86, anchor: .trailing)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.86, anchor: .trailing))
                        )
                    )
                } else {
                    Spacer(minLength: 8)

                    if isHifzVoiceEligible {
                        Button {
                            QuranHaptics.selection()
                            onToggleVoiceHifz()
                        } label: {
                            QuranRoundedIcon(glyph: .microphone, size: 16.5, strokeWidth: 1.72)
                                .foregroundStyle(t.primaryInk)
                                .frame(width: rowHeight, height: rowHeight)
                                .contentShape(Circle())
                                .modifier(ReaderDockGlassCapsuleModifier(glassID: "reader-hifz-voice-pill", namespace: readerDockNamespace))
                        }
                        .buttonStyle(.plain)
                        .quranLiquidPress(intensity: 1.12)
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80, anchor: .trailing)),
                                removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80, anchor: .trailing))
                            )
                        )
                        .accessibilityLabel(
                            L.m(
                                lang,
                                en: "Voice Hifz Reveal",
                                id: "Tes Hafalan Suara",
                                nl: "Hifz stemtest",
                                fr: "Test vocal Hifz",
                                de: "Hifz-Sprachtest",
                                zh: "语音背诵测试",
                                ja: "音声暗記テスト"
                            )
                        )
                    }

                    QuranHoldSlideToStopPlayOrb(
                        namespace: readerDockNamespace,
                        orbGlassID: "reader-smart-audio-orb",
                        orbSize: rowHeight,
                        iconSize: 15,
                        isPlaying: false,
                        isBuffering: false,
                        canSlideToStop: false,
                        language: lang,
                        usesMatchedGlassID: true,
                        onTap: {
                            if isHifzLocked {
                                triggerHifzAudioNotice()
                            } else {
                                onStartRecitation()
                            }
                        },
                        onStop: {
                            audio.stop()
                        }
                    )
                    .opacity(isHifzLocked ? 0.56 : 1.0)
                }
            }
            .frame(height: rowHeight)
        }
        .animation(QuranLiquidSpring.islandMorph, value: hasAudio)
        .animation(QuranLiquidSpring.islandMorph, value: isShowingHifzPill)
        .animation(QuranLiquidSpring.islandMorph, value: isVoicePillExpanded)
        .animation(QuranLiquidSpring.islandMorph, value: isHifzVoiceEligible)
        .animation(QuranLiquidSpring.islandMorph, value: activeNotice)
        .onChange(of: store.hifzBlurMode.isActive) { _, isActive in
            if !isActive && showHifzAudioNotice {
                hifzNoticeTask?.cancel()
                withAnimation(QuranLiquidSpring.islandMorph) {
                    showHifzAudioNotice = false
                }
            }
        }
        .onDisappear {
            hifzNoticeTask?.cancel()
        }
    }
}

private struct ReaderInlineAudioPillbar: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme

    let isCenteredMushaf: Bool
    let isCondensed: Bool
    var useTranslatedNames: Bool = false

    var body: some View {
        let t = theme.tokens
        if let sNum = audio.currentSurahNumber, let aNum = audio.currentAyahNumber {
            let surahObj = repository.surah(sNum)
            let resolvedTranslated = useTranslatedNames || store.isTranslationOnlyActive
            let surahName = surahObj?.displayTitle(for: store.language, translationOnly: resolvedTranslated) ?? "Surah \(sNum)"
            let dlProg = audio.surahActiveDownloadProgress(sNum)
            let isOffline = audio.isSurahDownloaded(sNum)
            let compactMode = isCondensed

            HStack(spacing: compactMode ? 7 : 9) {
                Button {
                    QuranHaptics.selection()
                    let p = repository.ayah(surah: sNum, ayah: aNum)?.page
                    store.jumpToActiveAudioVerse(surah: sNum, ayah: aNum, page: p)
                } label: {
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(t.accent.opacity(0.15))
                                .frame(width: compactMode ? 28 : 30, height: compactMode ? 28 : 30)
                            if audio.isBuffering {
                                ProgressView()
                                    .controlSize(.mini)
                                    .tint(t.accent)
                            } else {
                                AnimatedRecitationEqualizer(isPlaying: audio.isPlaying, tint: t.accent)
                                    .scaleEffect(compactMode ? 0.78 : 0.85)
                            }
                        }

                        VStack(alignment: .leading, spacing: 0.5) {
                            Text(
                                audio.isPlayingBismillahPrelude
                                    ? "\(surahName) · \(L.bismillahShortLabel(store.language))"
                                    : (isCenteredMushaf || compactMode
                                        ? "\(surahName) · \(aNum)"
                                        : "\(surahName) · \(L.verse(store.language)) \(aNum)")
                            )
                            .font(.system(size: compactMode ? 12 : 12.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                            if !compactMode {
                                HStack(spacing: 4) {
                                    Text(audio.reciter.shortName)
                                        .font(.system(size: 10))
                                        .foregroundStyle(t.secondaryInk)
                                        .lineLimit(1)
                                    if let dlProg {
                                        Text("· \(Int(dlProg * 100))%")
                                            .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(t.accent)
                                    } else if isOffline {
                                        Image(systemName: "arrow.down.circle.fill")
                                            .font(.system(size: 9))
                                            .foregroundStyle(t.accent.opacity(0.85))
                                    }
                                }
                                .transition(.opacity)
                            }
                        }
                        Spacer(minLength: 2)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                HStack(spacing: 2) {
                    Button {
                        QuranHaptics.light()
                        audio.togglePlayPause()
                    } label: {
                        QuranRoundedIcon(glyph: audio.isPlaying ? .pauseBars : .playTriangle, size: 13.5)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 30, height: 30)
                            .background(t.subtleFill, in: Circle())
                    }
                    .quranLiquidPress(intensity: 1.05)

                    if !compactMode {
                        if !isCenteredMushaf {
                            Button {
                                QuranHaptics.light()
                                audio.nextAyah()
                            } label: {
                                QuranRoundedIcon(glyph: .skipNext, size: 12.5, weight: .medium)
                                    .foregroundStyle(t.primaryInk)
                                    .frame(width: 26, height: 30)
                            }
                            .quranLiquidPress(intensity: 1.05)
                            .transition(.opacity.combined(with: .scale(scale: 0.8)))
                        }

                        Button {
                            QuranHaptics.light()
                            audio.stop()
                        } label: {
                            QuranRoundedIcon(glyph: .closeCross, size: 11, weight: .semibold)
                                .foregroundStyle(t.secondaryInk)
                                .frame(width: 26, height: 30)
                        }
                        .quranLiquidPress(intensity: 1.05)
                        .transition(.opacity.combined(with: .scale(scale: 0.8)))
                    }
                }
            }
            .padding(.leading, 8)
            .padding(.trailing, 7)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .contentShape(.contextMenuPreview, Capsule(style: .continuous))
            .contextMenu {
                AudioPillbarContextMenuItems(
                    surahNumber: sNum,
                    ayahNumber: aNum,
                    surah: surahObj,
                    useTranslatedNames: resolvedTranslated
                )
            }
        }
    }
}

private struct ReaderDockGlassOrbModifier: ViewModifier {
    let glassID: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID(glassID, in: namespace)
                .glassEffectTransition(.matchedGeometry)
        } else {
            content
                .quranGlassOrb(interactive: true)
                .matchedGeometryEffect(id: glassID, in: namespace)
        }
        #else
        content
            .quranGlassOrb(interactive: true)
            .matchedGeometryEffect(id: glassID, in: namespace)
        #endif
    }
}

private struct ReaderDockGlassCapsuleModifier: ViewModifier {
    let glassID: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID(glassID, in: namespace)
                .glassEffectTransition(.matchedGeometry)
        } else {
            content
                .quranGlassCapsule(interactive: true)
                .matchedGeometryEffect(id: glassID, in: namespace)
        }
        #else
        content
            .quranGlassCapsule(interactive: true)
            .matchedGeometryEffect(id: glassID, in: namespace)
        #endif
    }
}

private struct ReaderDockScrollCondenseModifier: ViewModifier {
    @Binding var isCondensed: Bool

    func body(content: Content) -> some View {
        content
            .onScrollPhaseChange { _, phase in
                QuranChromeOrchestrator.shared.setSubpageScrollActive(phase != .idle)
            }
            .onScrollGeometryChange(for: Int.self) { geo in
                let y = max(0, geo.contentOffset.y + geo.contentInsets.top)
                let maxOffset = max(1, geo.contentSize.height - geo.containerSize.height)
                let clamped = min(y, maxOffset)
                return Int((clamped / 24.0).rounded(.down))
            } action: { oldBand, nextBand in
                let delta = nextBand - oldBand
                guard delta != 0 else { return }

                if nextBand <= 1 {
                    if isCondensed {
                        withAnimation(QuranLiquidSpring.chromeSync) {
                            isCondensed = false
                        }
                    }
                } else if delta >= 1 && nextBand >= 2 && !isCondensed {
                    withAnimation(QuranLiquidSpring.chromeSync) {
                        isCondensed = true
                    }
                } else if delta <= -1 && isCondensed {
                    withAnimation(QuranLiquidSpring.chromeSync) {
                        isCondensed = false
                    }
                }
            }
    }
}

// MARK: - Integrated In-Surah Editorial Tafsir Study Mode (Seamless Page Canvas Inside SurahReaderView!)

private struct SurahTafsirStudyView: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Namespace private var tafsirStudyNamespace

    let surah: Surah
    @Binding var activeAyahNumber: Int
    @Binding var isCondensedDock: Bool
    let onOpenSurah: (Int) -> Void
    let onStudyCrossRefVerse: (_ targetSurahNumber: Int, _ targetAyahNumber: Int) -> Void
    let onJumpToMushafVerse: (_ targetSurahNumber: Int, _ targetAyahNumber: Int, _ page: Int) -> Void

    @State private var activeEdition: TafsirEdition = .ibnKathir
    @State private var payload: TafsirPayload? = nil
    @State private var showArabicVerse: Bool = true
    @State private var showInlineWheelPicker: Bool = false
    @State private var didSeedEdition: Bool = false

    private var clampedAyahNumber: Int {
        min(max(1, activeAyahNumber), max(1, surah.ayahCount))
    }

    private var currentAyah: Ayah? {
        guard clampedAyahNumber >= 1 && clampedAyahNumber <= surah.ayahs.count else {
            return surah.ayahs.first
        }
        return surah.ayahs[clampedAyahNumber - 1]
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let surahTitle = store.isTranslationOnlyActive ? surah.meaning(for: lang) : surah.name
        let isLoading = tafsir.isLoading(edition: activeEdition, surah: surah.number, ayah: clampedAyahNumber)
        let isRecitingCurrent = (audio.currentSurahNumber == surah.number && audio.currentAyahNumber == clampedAyahNumber && audio.isPlaying)
        let isMarked = store.isBookmarked(surah: surah.number, ayah: clampedAyahNumber)
        let editions = TafsirEdition.selectableEditions

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 13) {
                Color.clear
                    .frame(height: max(0, SurahReaderView.readerTopClearanceHeight - 13))
                    .background(QuranDeterministicScrollInsetLocker())

                // 1A. Full-Bleed Edge-to-Edge Unclipped Horizontal Tafsir Edition Scroller (Zero box guillotine clipping!)
                ScrollViewReader { edProxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(editions) { ed in
                                tafsirEditionButton(ed, tokens: t, lang: lang) {
                                    withAnimation(QuranLiquidSpring.morph) {
                                        edProxy.scrollTo("in-surah-ed-\(ed.id)", anchor: .center)
                                    }
                                }
                                .id("in-surah-ed-\(ed.id)")
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 4)
                    }
                    .padding(.horizontal, -16)
                    .id("tafsir-study-top")
                    .onAppear {
                        DispatchQueue.main.async {
                            edProxy.scrollTo("in-surah-ed-\(activeEdition.id)", anchor: .center)
                        }
                    }
                }

                // 1B. Single Clean iOS Drum Wheel Verse Jump Scroller
                if surah.ayahCount > 1 {
                    VStack(spacing: 10) {
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                showInlineWheelPicker.toggle()
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Text("\(L.verse(lang)) \(clampedAyahNumber) / \(surah.ayahCount)")
                                    .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                                    .contentTransition(.numericText())

                                Spacer()

                                QuranRoundedIcon(glyph: .chevronDown, size: 10.5, strokeWidth: 2.0)
                                    .foregroundStyle(t.accent)
                                    .rotationEffect(.degrees(showInlineWheelPicker ? 180 : 0))
                            }
                            .padding(.horizontal, 15)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(
                                showInlineWheelPicker ? t.accent.opacity(0.14) : t.elevatedSurface,
                                in: Capsule(style: .continuous)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(showInlineWheelPicker ? t.accent.opacity(0.32) : t.hairline, lineWidth: 0.8)
                            )
                        }
                        .buttonStyle(.plain)

                        if showInlineWheelPicker {
                            Picker(L.verse(lang), selection: $activeAyahNumber) {
                                ForEach(1...surah.ayahCount, id: \.self) { vNum in
                                    Text("\(L.verse(lang)) \(vNum)")
                                        .font(.system(size: 15, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.primaryInk)
                                        .lineLimit(1)
                                        .tag(vNum)
                                }
                            }
                            .pickerStyle(.wheel)
                            .frame(maxWidth: .infinity)
                            .frame(height: 142)
                            .clipped()
                            .quranEditorialSurface(cornerRadius: 20)
                            .transition(QuranTransition.glassExpandTop)
                        }
                    }
                }

                // 2. Active Verse Quote Card (Arabic Script + Translation + Listen & Bookmark Orbs)
                if let ayah = currentAyah {
                    VStack(alignment: .leading, spacing: 11) {
                        HStack(spacing: 8) {
                            Button {
                                QuranHaptics.light()
                                withAnimation(QuranLiquidSpring.morph) {
                                    showArabicVerse.toggle()
                                }
                            } label: {
                                HStack(spacing: 7) {
                                    Capsule()
                                        .fill(t.accent)
                                        .frame(width: 3, height: 15)
                                    Text("QS. \(surahTitle) · \(surah.number):\(ayah.number) · Juz \(ayah.juz)")
                                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.accent)
                                    Image(systemName: showArabicVerse ? "chevron.up" : "chevron.down")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(t.secondaryInk)
                                }
                            }
                            .buttonStyle(.plain)

                            Spacer()

                            HStack(spacing: 6) {
                                Button {
                                    guard !store.hifzBlurMode.isActive else { return }
                                    QuranHaptics.soft()
                                    if isRecitingCurrent {
                                        audio.pause()
                                    } else {
                                        audio.play(surah: surah.number, ayah: ayah.number)
                                    }
                                } label: {
                                    QuranSoftPlayPauseIcon(size: 12.5, isPause: isRecitingCurrent)
                                        .foregroundStyle(isRecitingCurrent ? t.primaryButtonLabel : t.accent)
                                        .frame(width: 30, height: 30)
                                        .background(isRecitingCurrent ? t.accent : t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                                .disabled(store.hifzBlurMode.isActive)
                                .opacity(store.hifzBlurMode.isActive ? 0.36 : 1.0)

                                Button {
                                    store.toggleBookmark(surah: surah.number, ayah: ayah.number)
                                } label: {
                                    QuranRoundedIcon(
                                        glyph: isMarked ? .bookmarkFilled : .bookmarkRibbon,
                                        size: 13.5,
                                        strokeWidth: 1.75
                                    )
                                    .foregroundStyle(isMarked ? t.accent : t.secondaryInk)
                                    .frame(width: 30, height: 30)
                                    .background(isMarked ? t.accent.opacity(0.14) : t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if showArabicVerse {
                            if !store.isTranslationOnlyActive {
                                QuranArabicText(
                                    text: ayah.arabic + " " + ayah.ornateMarker,
                                    font: store.arabicFontChoice.swiftUIFont(size: max(22, store.arabicFontSize - 2)),
                                    color: t.primaryInk,
                                    lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 9)
                                )
                            }

                            Text(ayah.translation(for: lang))
                                .font(.system(size: max(13.5, store.translationFontSize - 1)))
                                .foregroundStyle(t.secondaryInk)
                                .lineSpacing(4.2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(16)
                    .quranEditorialSurface(cornerRadius: 22)
                }

                // 3. Full Editorial Commentary Canvas
                if let data = payload, data.edition == activeEdition, data.ayahNumber == clampedAyahNumber {
                    VStack(alignment: .leading, spacing: 15) {
                        HStack {
                            Text(activeEdition.fullTitle(for: lang))
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(t.accent)
                            Spacer()
                            Text("\(surah.number):\(clampedAyahNumber)")
                                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }

                        Divider().overlay(t.hairline)

                        ForEach(Array(data.paragraphs.enumerated()), id: \.offset) { idx, para in
                            HStack(alignment: .top, spacing: 11) {
                                if idx == 0 {
                                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                                        .fill(t.accent.opacity(0.48))
                                        .frame(width: 2.8)
                                        .padding(.vertical, 3)
                                }
                                Text(para)
                                    .font(.system(size: store.tafsirFontSize))
                                    .foregroundStyle(t.primaryInk.opacity(0.95))
                                    .lineSpacing(6.6)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .textSelection(.enabled)
                            }
                        }

                        Divider().overlay(t.hairline)

                        // Full-Width Unclipped Save Insight to Journal & Copy Bar
                        HStack(spacing: 8) {
                            if let ayah = currentAyah {
                                Button {
                                    let excerpt = "\(activeEdition.fullTitle(for: lang)) (\(surah.name) \(surah.number):\(clampedAyahNumber)):\n\(data.rawText)"
                                    QuranHaptics.selection()
                                    store.startNoteWithQuote(surah: surah, ayah: ayah, tafsirExcerpt: excerpt)
                                } label: {
                                    HStack(spacing: 6) {
                                        QuranRoundedIcon(glyph: .notePen, size: 13, strokeWidth: 1.75)
                                        Text(
                                            L.m(
                                                lang,
                                                en: "Save to Journal",
                                                id: "Catat ke Jurnal",
                                                nl: "Naar dagboek",
                                                fr: "Noter au journal",
                                                de: "Ins Journal",
                                                zh: "记入笔记",
                                                ja: "ジャーナルへ"
                                            )
                                        )
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.82)
                                    }
                                    .foregroundStyle(t.primaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 38)
                                    .background(t.insetSurface, in: Capsule(style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }

                            Button {
                                UIPasteboard.general.string = "\(surah.name) \(surah.number):\(clampedAyahNumber) — \(activeEdition.fullTitle(for: lang))\n\n\(data.rawText)"
                                QuranHaptics.success()
                                store.showToast(L.tafsirCopiedToast(lang))
                            } label: {
                                HStack(spacing: 6) {
                                    QuranRoundedIcon(glyph: .copyStack, size: 13, strokeWidth: 1.75)
                                    Text(L.tafsirCopy(lang))
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.82)
                                }
                                .foregroundStyle(t.primaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(t.insetSurface, in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)

                            Button {
                                QuranHaptics.selection()
                                store.showSourcesSheet = true
                            } label: {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(t.secondaryInk)
                                    .frame(width: 38, height: 38)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(18)
                    .quranEditorialSurface(cornerRadius: 22)
                } else if isLoading {
                    VStack(spacing: 12) {
                        ProgressView().tint(t.accent)
                        Text(L.tafsirLoading(lang))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 52)
                    .quranEditorialSurface(cornerRadius: 22)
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
                            loadActiveTafsir(force: true)
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 38)
                    .quranEditorialSurface(cornerRadius: 22)
                }

                // 4. Offline-First Deep Tadabbur, Thematic Related Verses & Mutasyabihat Wording Diff Studio
                if let ayah = currentAyah {
                    QuranTadabburInsightsSection(
                        surah: surah,
                        ayah: ayah,
                        onStudyVerseInPlace: { targetS, targetA in
                            onStudyCrossRefVerse(targetS, targetA)
                        },
                        onOpenVerseInMushaf: { targetS, targetA, targetPage in
                            onJumpToMushafVerse(targetS, targetA, targetPage)
                        }
                    )
                }

                Color.clear.frame(height: max(36, SurahReaderView.snugReaderContentBottomPadding - 12))
            }
            .padding(.horizontal, 16)
            .quranAdaptiveCanvasColumn()
        }
        .background(QuranLiquidCanvas(readingFocus: true))
        .quranReaderScrollTopClearance()
        .quranStatusBarScrollBlur()
        .modifier(ReaderDockScrollCondenseModifier(isCondensed: $isCondensedDock))
        .onAppear {
            if !didSeedEdition {
                didSeedEdition = true
                activeEdition = store.selectedTafsirEdition.resolved(for: store.language)
            }
            loadActiveTafsir(force: false)
        }
        .onChange(of: activeAyahNumber) { _, _ in
            loadActiveTafsir(force: false)
        }
        .onChange(of: surah.number) { _, _ in
            loadActiveTafsir(force: false)
        }
    }

    private func tafsirEditionButton(
        _ ed: TafsirEdition,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        onScrolledToCenter: @escaping () -> Void
    ) -> some View {
        let selected = (activeEdition == ed)
        return Button {
            QuranHaptics.selection()
            withAnimation(QuranLiquidSpring.islandMorph) {
                activeEdition = ed
            }
            store.selectedTafsirEdition = ed
            onScrolledToCenter()
            loadActiveTafsir(force: false)
        } label: {
            HStack(spacing: 5.5) {
                Text(ed.shortTitle(for: lang))
                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                    .fixedSize(horizontal: true, vertical: false)
                Text(ed.languageBadge)
                    .font(.system(size: 9.5, weight: .bold))
                    .opacity(selected ? 0.88 : 0.56)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk)
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background {
                if selected {
                    Capsule(style: .continuous)
                        .fill(t.accent)
                        .matchedGeometryEffect(id: "inSurahTafsirEditionPill", in: tafsirStudyNamespace)
                } else {
                    Capsule(style: .continuous)
                        .fill(t.elevatedSurface)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(t.hairline, lineWidth: 0.75)
                        )
                }
            }
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func loadActiveTafsir(force: Bool) {
        let ed = activeEdition
        let lang = store.language
        let aNum = clampedAyahNumber
        let sNum = surah.number
        if !force, let hit = tafsir.cached(edition: ed, language: lang, surah: sNum, ayah: aNum) {
            payload = hit
            return
        }
        payload = nil
        Task {
            if let fetched = await tafsir.load(edition: ed, language: lang, surah: sNum, ayah: aNum, forceRefresh: force),
               sNum == surah.number,
               aNum == clampedAyahNumber,
               ed == activeEdition {
                payload = fetched
            }
        }
    }
}
