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

// MARK: - Isolated Active-Ayah Word-Sync Observer (Zero Re-Renders on Non-Reciting Verses!)

struct ReaderActiveWordSyncScope<Content: View>: View {
    let wordSync: QuranWordSyncState
    let isEnabled: Bool
    @ViewBuilder let content: (Int?) -> Content

    var body: some View {
        if isEnabled {
            ObservedActiveWordSyncBody(wordSync: wordSync, content: content)
        } else {
            content(nil)
        }
    }

    private struct ObservedActiveWordSyncBody: View {
        @ObservedObject var wordSync: QuranWordSyncState
        @ViewBuilder let content: (Int?) -> Content

        var body: some View {
            content(wordSync.activeWordPosition)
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

struct SurahReaderView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    let route: ReaderRoute

    @State private var currentSurahNumber: Int
    @State private var activeTargetAyahNumber: Int?
    @State private var visiblePageNumber: Int
    @State private var visibleJuzNumber: Int
    @State private var visibleAyahNumber: Int
    @State private var displayMode: ReaderDisplayMode
    @State private var isReaderCondensedDock: Bool = false
    @State private var showReadingSettings: Bool = false
    @State private var showMushafTranslation: Bool = false
    @State private var pendingJumpAyahNumber: Int? = nil
    @Namespace private var readerDockNamespace
    @Namespace private var readerStudioNamespace
    @Namespace private var highlightMorphNamespace
    @State private var actionTarget: AyahActionTarget? = nil
    @State private var tafsirTarget: TafsirSheetTarget? = nil
    @State private var activeTajwidInfo: TajwidTapInfo? = nil
    @State private var surahSlideForward: Bool = true
    @State private var didInitializeRoute: Bool = false
    @State private var lastInlineTapDate: Date = .distantPast
    @State private var touchPointBox = ReaderTouchPointBox()
    @State private var readerOpenedAt: Date = Date()
    @State private var lastReadCommitTask: Task<Void, Never>? = nil
    @State private var hifzRevealedWordsByAyah: [Int: Int] = [:]
    @State private var revealedHifzAyahs: Set<Int> = []
    @State private var revealedHifzTransliterations: Set<Int> = []
    @State private var revealedHifzPages: Set<Int> = []
    @State private var showReaderStudioPopover: Bool = false
    @State private var isInSurahTafsirMode: Bool = false
    @StateObject private var textSelection = ReaderTextSelectionController()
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

        return ZStack {
            QuranLiquidCanvas(readingFocus: true)

            if let surah {
                let isPureTranslation = (displayMode == .translationOnly || !store.showArabic)
                Group {
                    if isInSurahTafsirMode {
                        SurahTafsirStudyView(
                            surah: surah,
                            activeAyahNumber: $visibleAyahNumber,
                            visiblePageNumber: $visiblePageNumber,
                            visibleJuzNumber: $visibleJuzNumber,
                            isCondensedDock: $isReaderCondensedDock,
                            onExitTafsirMode: {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.islandMorph) {
                                    isInSurahTafsirMode = false
                                }
                            },
                            onOpenSurah: switchToSurah
                        )
                    } else if isPureTranslation {
                        MushafTranslationFlowReaderView(
                            surah: surah,
                            targetAyahNumber: activeTargetAyahNumber,
                            pendingJumpAyahNumber: $pendingJumpAyahNumber,
                            visiblePageNumber: $visiblePageNumber,
                            visibleJuzNumber: $visibleJuzNumber,
                            visibleAyahNumber: $visibleAyahNumber,
                            isCondensedDock: $isReaderCondensedDock,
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
                            targetAyahNumber: activeTargetAyahNumber,
                            pendingJumpAyahNumber: $pendingJumpAyahNumber,
                            visiblePageNumber: $visiblePageNumber,
                            visibleJuzNumber: $visibleJuzNumber,
                            isCondensedDock: $isReaderCondensedDock,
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
                            forceTranslationOnly: false,
                            targetAyahNumber: activeTargetAyahNumber,
                            pendingJumpAyahNumber: $pendingJumpAyahNumber,
                            visiblePageNumber: $visiblePageNumber,
                            visibleJuzNumber: $visibleJuzNumber,
                            visibleAyahNumber: $visibleAyahNumber,
                            isCondensedDock: $isReaderCondensedDock,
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

            // Passive touch coordinate observer (mutates reference box only — ZERO SwiftUI body invalidations on scroll touch-down!)
            ReaderTouchCoordinateObserver { pt in
                touchPointBox.point = pt
                textSelection.recordTapAnchor(pt)
            }
            .ignoresSafeArea()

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

            // Floating Top Reader Bar + Organized Reader Options Popover (Permanently visible, zero fullscreen hiding!)
            VStack(alignment: .trailing, spacing: 8) {
                readerTopBar
                    .padding(.horizontal, 16)
                    .padding(.top, 6)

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
            .zIndex(15)

            // Bottom Floating Bar (Page·Juz pillbar in ALL modes; Translation button in Mushaf only!)
            if !showMushafTranslation {
                VStack(spacing: 8) {
                    Spacer()

                    if let draft = textSelection.activeDraft, let surah {
                        if draft.isEditingComposer {
                            FloatingLiquidHighlightNoteBar(
                                draft: draft,
                                surah: surah,
                                language: lang,
                                morphNamespace: highlightMorphNamespace,
                                isFocused: $isHighlightNoteFocused,
                                onChangeColor: { color in
                                    QuranHaptics.selection()
                                    withAnimation(.spring(response: 0.36, dampingFraction: 0.72)) {
                                        textSelection.activeDraft?.color = color
                                    }
                                },
                                onCommitSave: { finalNote in
                                    guard let active = textSelection.activeDraft else { return }
                                    isHighlightNoteFocused = false
                                    quranDismissKeyboard()
                                    store.upsertTextHighlight(active.toHighlightModel(overrideNote: finalNote))
                                    withAnimation(.spring(response: 0.38, dampingFraction: 0.74)) {
                                        textSelection.clearSelection()
                                    }
                                },
                                onDelete: draft.isExisting ? {
                                    isHighlightNoteFocused = false
                                    quranDismissKeyboard()
                                    store.removeTextHighlight(id: draft.id)
                                    withAnimation(.spring(response: 0.36, dampingFraction: 0.76)) {
                                        textSelection.clearSelection()
                                    }
                                } : nil,
                                onDismiss: {
                                    isHighlightNoteFocused = false
                                    quranDismissKeyboard()
                                    withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                                        textSelection.clearSelection()
                                    }
                                }
                            )
                            .padding(.horizontal, 16)
                            .transition(
                                .asymmetric(
                                    insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.90, anchor: .bottom)),
                                    removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.92, anchor: .bottom))
                                )
                            )
                        } else {
                            DockedLiquidHighlightCommentCard(
                                draft: draft,
                                surah: surah,
                                isTranslationOnly: (displayMode == .translationOnly || !store.showArabic),
                                language: lang,
                                morphNamespace: highlightMorphNamespace,
                                onChangeColor: { newColor in
                                    QuranHaptics.selection()
                                    withAnimation(.spring(response: 0.36, dampingFraction: 0.72)) {
                                        textSelection.activeDraft?.color = newColor
                                    }
                                    if var current = textSelection.activeDraft {
                                        current.color = newColor
                                        store.upsertTextHighlight(current.toHighlightModel())
                                    }
                                },
                                onTapEditOrAddNote: {
                                    QuranHaptics.selection()
                                    withAnimation(.interpolatingSpring(mass: 0.48, stiffness: 310, damping: 19.5)) {
                                        textSelection.enterComposerMode()
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                                        isHighlightNoteFocused = true
                                    }
                                },
                                onDelete: {
                                    QuranHaptics.light()
                                    store.removeTextHighlight(id: draft.id)
                                    withAnimation(.spring(response: 0.36, dampingFraction: 0.76)) {
                                        textSelection.clearSelection()
                                    }
                                },
                                onDismiss: {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                                        textSelection.clearSelection()
                                    }
                                }
                            )
                            .padding(.horizontal, 16)
                            .transition(
                                .asymmetric(
                                    insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.90, anchor: .bottom)),
                                    removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.92, anchor: .bottom))
                                )
                            )
                        }
                    }

                    if !isHighlightNoteFocused && textSelection.activeDraft == nil {
                        if audio.hasActiveTrack,
                           store.audioWordSyncEnabled,
                           store.audioLyricBarMode != .off,
                           let sNum = audio.currentSurahNumber,
                           let aNum = audio.currentAyahNumber {
                            let isBismillah = audio.isPlayingBismillahPrelude
                            let lyricSurahNum = isBismillah ? 1 : sNum
                            if let aObj = repository.ayah(surah: lyricSurahNum, ayah: isBismillah ? 1 : aNum) {
                                let isRecitingAyahVeiled: Bool = {
                                    guard !isBismillah, store.hifzBlurMode.isActive else { return false }
                                    if displayMode == .mushafPage || !store.showTranslation {
                                        return !revealedHifzPages.contains(aObj.page)
                                    }
                                    return !revealedHifzAyahs.contains(aNum)
                                }()

                                if !isRecitingAyahVeiled {
                                    ReaderActiveWordSyncScope(wordSync: audio.wordSync, isEnabled: true) { liveWordPos in
                                        QuranLiveWordGlossBar(
                                            surahNumber: lyricSurahNum,
                                            ayah: aObj,
                                            activeWordPosition: liveWordPos,
                                            scrubber: audio.scrubber,
                                            mode: store.audioLyricBarMode,
                                            language: lang
                                        )
                                    }
                                    .padding(.horizontal, 16)
                                    .transition(
                                        .asymmetric(
                                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.90, anchor: .bottom)),
                                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.92, anchor: .bottom))
                                        )
                                    )
                                }
                            }
                        }

                        readerBottomBar(
                            lang: lang,
                            tokens: t,
                            showTranslationButton: !isInSurahTafsirMode && displayMode == .mushafPage && store.showArabic
                        )
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.bottom, isHighlightNoteFocused ? 10 : bottomBarOffsetFromEdge)
                .ignoresSafeArea(.container, edges: isHighlightNoteFocused ? [] : .bottom)
                .animation(QuranLiquidSpring.chromeSync, value: audio.hasActiveTrack)
                .animation(QuranLiquidSpring.chromeSync, value: isReaderCondensedDock)
                .animation(QuranLiquidSpring.morph, value: textSelection.activeDraft != nil)
                .animation(QuranLiquidSpring.morph, value: isHighlightNoteFocused)
                .zIndex(16)
            }

            // Contextual Tajwid Callout Bubble anchored right beside the tapped colored word!
            if let info = activeTajwidInfo {
                TajwidCalloutBubble(
                    info: info,
                    onOpenGuide: {
                        QuranHaptics.selection()
                        store.focusedTajwidRule = info.rule
                        withAnimation(QuranLiquidSpring.islandMorph) {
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
    }

    private func applyReaderLifecycleModifiers<Content: View>(to base: Content) -> some View {
        let stage1 = base
            .onAppear {
                store.isInsideSurahReader = true
                guard !didInitializeRoute else { return }
                didInitializeRoute = true
                readerOpenedAt = Date()
                if route.preferredMode == nil {
                    displayMode = store.readerDisplayMode
                }
                audio.updatePreferences(
                    reciter: store.selectedReciter,
                    autoAdvance: store.autoAdvanceSurah,
                    language: store.language,
                    useTranslatedNames: (displayMode == .translationOnly || !store.showArabic)
                )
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
                syncLiveReaderSpot()
            }
            .onDisappear {
                store.isInsideSurahReader = false
                lastReadCommitTask?.cancel()
                store.activeReaderLiveSpot = nil
                if Date().timeIntervalSince(readerOpenedAt) >= 2.0 {
                    commitCurrentReadingSpotImmediately()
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
            .onChange(of: visibleAyahNumber) { _, nextAyah in
                syncLiveReaderSpot()
                guard Date().timeIntervalSince(readerOpenedAt) >= 0.95 else { return }
                scheduleDebouncedReadCommit(ayahNumber: nextAyah)
            }
            .onChange(of: visiblePageNumber) { _, nextPage in
                handleVisiblePageChanged(nextPage)
            }
            .onChange(of: audio.currentAyahNumber) { _, activeAyah in
                handleAudioAyahChanged(activeAyah)
            }
            .onChange(of: store.readerDisplayMode) { _, newMode in
                withAnimation(QuranLiquidSpring.viscous) {
                    displayMode = newMode
                    if newMode != .mushafPage {
                        showMushafTranslation = false
                    }
                }
            }
            .onChange(of: isReaderCondensedDock) { _, condensed in
                if condensed && showReaderStudioPopover {
                    withAnimation(QuranLiquidSpring.islandMorph) {
                        showReaderStudioPopover = false
                    }
                }
            }
    }

    private func handleRouteChange(_ nextRoute: ReaderRoute) {
        isHighlightNoteFocused = false
        textSelection.clearSelection()
        activeTajwidInfo = nil
        if let preferred = nextRoute.preferredMode {
            displayMode = preferred
        }
        if nextRoute.surahNumber != currentSurahNumber {
            surahSlideForward = (nextRoute.surahNumber > currentSurahNumber)
            activeTargetAyahNumber = nextRoute.targetAyahNumber ?? 1
            currentSurahNumber = nextRoute.surahNumber
            hifzRevealedWordsByAyah.removeAll()
            revealedHifzAyahs.removeAll()
            revealedHifzTransliterations.removeAll()
            revealedHifzPages.removeAll()
        } else {
            activeTargetAyahNumber = nextRoute.targetAyahNumber ?? 1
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
            DispatchQueue.main.async {
                pendingJumpAyahNumber = visibleAyahNumber
            }
        }
        syncLiveReaderSpot()
    }

    private func handleVisiblePageChanged(_ nextPage: Int) {
        syncLiveReaderSpot()
        guard displayMode == .mushafPage,
              Date().timeIntervalSince(readerOpenedAt) >= 0.95,
              let s = surah,
              let pageFirst = s.ayahs.first(where: { $0.page == nextPage }) else { return }
        visibleAyahNumber = pageFirst.number
        scheduleDebouncedReadCommit(ayahNumber: pageFirst.number)
    }

    private func handleAudioAyahChanged(_ activeAyah: Int?) {
        guard audio.currentSurahNumber == currentSurahNumber,
              let activeAyah,
              let aObj = repository.ayah(surah: currentSurahNumber, ayah: activeAyah) else { return }
        visibleAyahNumber = activeAyah
        visiblePageNumber = aObj.page
        visibleJuzNumber = aObj.juz
        syncLiveReaderSpot()
        scheduleDebouncedReadCommit(ayahNumber: activeAyah)
    }

    private func applyReaderDrawerModifiers<Content: View>(to base: Content) -> some View {
        base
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
                    .environmentObject(audio)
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
                TafsirReaderSheet(
                    surah: item.surah,
                    initialAyahNumber: item.initialAyahNumber,
                    onOpenInSurahMode: item.surah.number == currentSurahNumber ? { targetAyah in
                        let clamped = max(1, min(item.surah.ayahCount, targetAyah))
                        visibleAyahNumber = clamped
                        if let aObj = repository.ayah(surah: item.surah.number, ayah: clamped) {
                            visiblePageNumber = aObj.page
                            visibleJuzNumber = aObj.juz
                        }
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isInSurahTafsirMode = true
                        }
                    } : nil
                )
                .environmentObject(store)
                .environmentObject(tafsir)
            }
    }

    // Matches the exact vertical resting position of the native iOS 26 / 27 floating TabView bar (~21pt on 34pt safe-area iPhones).
    private var bottomBarOffsetFromEdge: CGFloat {
        let raw = QuranDeviceMetrics.rawBottomInset
        return raw > 0 ? max(16, raw - 14) : 12
    }

    private func handleInReaderJump(_ jump: InReaderJumpRequest) {
        isHighlightNoteFocused = false
        textSelection.clearSelection()
        activeTajwidInfo = nil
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
        surahSlideForward = (nextNum > currentSurahNumber)
        activeTajwidInfo = nil
        isHighlightNoteFocused = false
        textSelection.clearSelection()
        hifzRevealedWordsByAyah.removeAll()
        revealedHifzAyahs.removeAll()
        revealedHifzTransliterations.removeAll()
        revealedHifzPages.removeAll()
        readerOpenedAt = Date()
        activeTargetAyahNumber = 1
        withAnimation(QuranLiquidSpring.surahPush) {
            currentSurahNumber = nextNum
            visibleAyahNumber = 1
            if let s = repository.surah(nextNum) {
                visiblePageNumber = s.startPage
                visibleJuzNumber = s.startJuz
            }
        }
        syncLiveReaderSpot()
        scheduleSettledInitialReadCommit()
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
        QuranHaptics.selection()
        let anchor = touchPointBox.point
        withAnimation(QuranLiquidSpring.islandMorph) {
            activeTajwidInfo = TajwidTapInfo(
                rule: rule,
                snippet: snippet,
                surahNumber: surah.number,
                ayahNumber: ayah.number,
                anchorGlobal: anchor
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

    private func readerBottomBar(lang: AppLanguage, tokens t: QuranThemeTokens, showTranslationButton: Bool) -> some View {
        let hasAudio = audio.hasActiveTrack
        let activeNotice = store.savedFeedbackText ?? store.toastMessage
        let isSavedCheck = (store.savedFeedbackText != nil)
        // When audio is active (or scrolling down in Mushaf), Page·Juz & Mushaf Translation morph into circular Liquid Glass orbs,
        // and the Audio pillbar sits side-by-side (or right in the center in Mushaf, Apple-Music-style)!
        let minimizeSideControls = hasAudio || (showTranslationButton && isReaderCondensedDock)

        return readerDockGlassContainer {
            if let activeNotice {
                // Morph the bottom pillbar temporarily into the notification capsule (Zero overlapping buttons!)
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
                .frame(height: 44)
                .modifier(ReaderDockGlassCapsuleModifier(glassID: "reader-page-glass", namespace: readerDockNamespace))
                .allowsHitTesting(false)
                .transition(
                    .asymmetric(
                        insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88)),
                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.90))
                    )
                )
            } else {
            HStack(spacing: 8) {
                if !showTranslationButton && !hasAudio {
                    Spacer(minLength: 0)
                }

                // 1. Page · Juz Pill <-> Circular Orb Morph
                Button {
                    QuranHaptics.selection()
                    syncLiveReaderSpot()
                    store.showQuickJumpSheet = true
                } label: {
                    if minimizeSideControls {
                        VStack(spacing: 0.5) {
                            Text("\(visiblePageNumber)")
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
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                        .modifier(ReaderDockGlassOrbModifier(glassID: "reader-page-glass", namespace: readerDockNamespace))
                    } else {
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
                        .padding(.horizontal, 16)
                        .frame(height: 44)
                        .contentShape(Capsule(style: .continuous))
                        .modifier(ReaderDockGlassCapsuleModifier(glassID: "reader-page-glass", namespace: readerDockNamespace))
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(L.page(lang)) \(visiblePageNumber), Juz \(visibleJuzNumber)")

                // 2. Inline Audio Pillbar (Side-by-Side in Verse/Translation; Centered Between Orbs in Mushaf!)
                if hasAudio {
                    ReaderInlineAudioPillbar(
                        isCenteredMushaf: showTranslationButton,
                        isCondensed: isReaderCondensedDock,
                        useTranslatedNames: (displayMode == .translationOnly || !store.showArabic)
                    )
                    .modifier(ReaderDockGlassCapsuleModifier(glassID: "reader-audio-glass", namespace: readerDockNamespace))
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.78)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80))
                        )
                    )
                } else {
                    Spacer(minLength: 0)
                }

                // 3. Mushaf Translation Pill <-> Circular Orb Morph
                if showTranslationButton {
                    Button {
                        QuranHaptics.selection()
                        showMushafTranslation = true
                    } label: {
                        if minimizeSideControls {
                            QuranTranslationModeIcon(size: 16.5, strokeWidth: 1.72)
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 44, height: 44)
                                .contentShape(Circle())
                                .modifier(ReaderDockGlassOrbModifier(glassID: "reader-trans-glass", namespace: readerDockNamespace))
                        } else {
                            HStack(spacing: 6) {
                                QuranTranslationModeIcon(size: 14.5, strokeWidth: 1.70)
                                Text(L.translationLabel(lang))
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundStyle(t.primaryInk)
                            .padding(.horizontal, 16)
                            .frame(height: 44)
                            .contentShape(Capsule(style: .continuous))
                            .modifier(ReaderDockGlassCapsuleModifier(glassID: "reader-trans-glass", namespace: readerDockNamespace))
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.translationLabel(lang))
                }
            }
            .animation(QuranLiquidSpring.chromeSync, value: hasAudio)
            .animation(QuranLiquidSpring.chromeSync, value: minimizeSideControls)
            .animation(QuranLiquidSpring.morph, value: visiblePageNumber)
            }
        }
        .animation(QuranLiquidSpring.islandMorph, value: activeNotice)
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
            if nextMode != .mushafPage {
                showMushafTranslation = false
            }
            if closePopover {
                showReaderStudioPopover = false
            }
        }
        audio.updatePreferences(
            reciter: store.selectedReciter,
            autoAdvance: store.autoAdvanceSurah,
            language: lang,
            useTranslatedNames: (nextMode == .translationOnly || !store.showArabic)
        )
        if announceToast {
            store.showToast(nextMode.title(for: lang))
        }
    }

    private var readerTopBar: some View {
        let t = theme.tokens
        let lang = store.language
        let isPureTranslation = (displayMode == .translationOnly || !store.showArabic)
        let headerTitle = isPureTranslation
            ? (surah?.meaning(for: lang) ?? "Al-Qur'an")
            : (surah?.name ?? "Al-Qur'an")
        let headerSubtitle: String = {
            if isInSurahTafsirMode {
                return "\(L.tafsirTitle(lang)) · \(L.verse(lang)) \(visibleAyahNumber)/\(surah?.ayahCount ?? 1)"
            }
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

            Spacer(minLength: 4)

            // Cohesive 3-Button Monoline Top-Right Capsule: [ Play/Pause · Reading Mode Switcher · Reader Options Menu ]
            QuranHeaderPillGroup {
                QuranHeaderGroupButton(
                    glyph: isPlayingHere ? .pauseBars : .playTriangle,
                    isActive: isPlayingHere,
                    width: 36,
                    iconSize: 15,
                    accessibilityTitle: L.playRecitation(lang)
                ) {
                    QuranHaptics.soft()
                    if showReaderStudioPopover {
                        withAnimation(QuranLiquidSpring.morph) { showReaderStudioPopover = false }
                    }
                    if isPlayingHere {
                        audio.pause()
                    } else if audio.currentSurahNumber == currentSurahNumber && audio.hasActiveTrack {
                        audio.resume()
                    } else {
                        let startAyah = displayMode == .mushafPage
                            ? (surah?.ayahs.first(where: { $0.page == visiblePageNumber })?.number ?? 1)
                            : max(1, visibleAyahNumber)
                        if startAyah == 1, surah?.showHeaderBismillah == true {
                            audio.playFromBismillah(surah: currentSurahNumber)
                        } else {
                            audio.play(surah: currentSurahNumber, ayah: startAyah)
                        }
                    }
                }

                Button {
                    QuranHaptics.selection()
                    if showReaderStudioPopover {
                        withAnimation(QuranLiquidSpring.morph) { showReaderStudioPopover = false }
                    }
                    if isInSurahTafsirMode {
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isInSurahTafsirMode = false
                        }
                        store.showToast(displayMode.title(for: lang))
                    } else {
                        let nextMode = isPureTranslation ? .ayahList : displayMode.nextMode
                        applyDisplayModeSelection(nextMode, closePopover: false, announceToast: true)
                    }
                } label: {
                    QuranRoundedIcon(glyph: activeDisplayModeGlyph, size: 15.5, strokeWidth: 1.72)
                        .foregroundStyle(t.primaryInk)
                        .id(activeDisplayModeGlyph)
                        .transition(.blurReplace)
                        .frame(width: 36, height: 40)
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

        return VStack(alignment: .leading, spacing: 5) {
            readerStudioSectionCaption(
                L.m(lang, en: "Reading View", id: "Mode Baca", nl: "Leesmodus", fr: "Mode de lecture", de: "Leseansicht", zh: "阅读视图", ja: "表示モード"),
                tokens: t
            )

            HStack(spacing: 3) {
                ForEach(ReaderDisplayMode.allCases) { item in
                    let active = (!isInSurahTafsirMode && resolvedActive == item)
                    let itemGlyph: QuranGlyph = {
                        switch item {
                        case .ayahList: return .listMode
                        case .mushafPage: return .pagesMode
                        case .translationOnly: return .translateBubble
                        }
                    }()
                    Button {
                        QuranHaptics.selection()
                        applyDisplayModeSelection(item, closePopover: true, announceToast: false)
                    } label: {
                        HStack(spacing: 5) {
                            QuranRoundedIcon(glyph: itemGlyph, size: 13.5, strokeWidth: 1.72)
                            Text(item.title(for: lang))
                                .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                        .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 31)
                        .background {
                            if active {
                                Capsule(style: .continuous)
                                    .fill(t.accent)
                                    .matchedGeometryEffect(id: "studioReadingModePill", in: readerStudioNamespace)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(t.insetSurface.opacity(0.82), in: Capsule(style: .continuous))
        }
    }

    private func readerStudioHifzSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        return VStack(alignment: .leading, spacing: 5) {
            readerStudioSectionCaption(
                L.m(lang, en: "Memorize · Hifz", id: "Hafalan · Hifz", nl: "Memoriseren · Hifz", fr: "Mémorisation · Hifz", de: "Auswendiglernen · Hifz", zh: "背诵复习 · Hifz", ja: "暗記・復習 · Hifz"),
                showActiveDot: store.hifzBlurMode.isActive,
                tokens: t
            )

            HStack(spacing: 3) {
                ForEach(HifzBlurMode.allCases) { hMode in
                    let picked = (store.hifzBlurMode == hMode)
                    let title: String = {
                        switch hMode {
                        case .off:
                            return L.m(lang, en: "Off", id: "Mati", nl: "Uit", fr: "Off", de: "Aus", zh: "关闭", ja: "オフ")
                        case .arabicOnly:
                            return L.m(lang, en: "Arabic Hifz", id: "Hifz Arab", nl: "Arabisch Hifz", fr: "Hifz Arabe", de: "Arabisch Hifz", zh: "阿文背诵", ja: "アラビア語暗記")
                        }
                    }()
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            store.hifzBlurMode = hMode
                            if hMode == .arabicOnly && (displayMode == .translationOnly || !store.showArabic) {
                                store.showArabic = true
                                store.readerDisplayMode = .ayahList
                                displayMode = .ayahList
                            }
                            if hMode == .off {
                                hifzRevealedWordsByAyah.removeAll()
                                revealedHifzAyahs.removeAll()
                                revealedHifzTransliterations.removeAll()
                                revealedHifzPages.removeAll()
                            }
                        }
                    } label: {
                        Text(title)
                            .font(.system(size: 11.5, weight: picked ? .semibold : .medium))
                            .lineLimit(1)
                            .foregroundStyle(picked ? (hMode == .off ? t.primaryInk : t.primaryButtonLabel) : t.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 29)
                            .background {
                                if picked {
                                    Capsule(style: .continuous)
                                        .fill(hMode == .off ? t.elevatedSurface : t.accent)
                                        .overlay(
                                            Capsule(style: .continuous)
                                                .strokeBorder(hMode == .off ? t.hairline : Color.clear, lineWidth: 0.7)
                                        )
                                        .matchedGeometryEffect(id: "studioHifzModePill", in: readerStudioNamespace)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(t.insetSurface.opacity(0.82), in: Capsule(style: .continuous))

            if store.hifzBlurMode.isActive {
                let hasRevealedAny = !hifzRevealedWordsByAyah.isEmpty || !revealedHifzAyahs.isEmpty || !revealedHifzTransliterations.isEmpty || !revealedHifzPages.isEmpty
                HStack(spacing: 5) {
                    ForEach(HifzRevealStyle.allCases) { rStyle in
                        let selected = (store.hifzRevealStyle == rStyle)
                        let label: String = {
                            switch rStyle {
                            case .sequential:
                                return L.m(lang, en: "Swipe Words", id: "Usap Perkata", nl: "Veeg woorden", fr: "Glisser par mot", de: "Wortweise wischen", zh: "逐词滑动揭开", ja: "単語スワイプ")
                            case .randomCloze:
                                return L.m(lang, en: "Random Words", id: "Kata Acak", nl: "Willekeurige woorden", fr: "Mots aléatoires", de: "Zufällige Wörter", zh: "随机隐词抽背", ja: "ランダム穴埋め")
                            }
                        }()
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                store.hifzRevealStyle = rStyle
                                hifzRevealedWordsByAyah.removeAll()
                                revealedHifzAyahs.removeAll()
                            }
                        } label: {
                            Text(label)
                                .font(.system(size: 11, weight: selected ? .semibold : .medium))
                                .foregroundStyle(selected ? t.accent : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 27)
                                .background(
                                    selected ? t.accent.opacity(0.14) : t.insetSurface.opacity(0.55),
                                    in: Capsule(style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    if hasRevealedAny {
                        Button {
                            QuranHaptics.selection()
                            withAnimation(.spring(response: 0.38, dampingFraction: 0.80)) {
                                hifzRevealedWordsByAyah.removeAll()
                                revealedHifzAyahs.removeAll()
                                revealedHifzTransliterations.removeAll()
                                revealedHifzPages.removeAll()
                            }
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(t.accent)
                                .frame(width: 27, height: 27)
                                .background(t.accent.opacity(0.14), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .transition(QuranTransition.microPop)
                    }
                }
                .transition(.blurReplace)
            }
        }
    }

    private func readerStudioLyricsSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        return VStack(alignment: .leading, spacing: 5) {
            readerStudioSectionCaption(
                L.m(lang, en: "Audio Text", id: "Teks Audio", nl: "Audiotekst", fr: "Texte audio", de: "Audiotext", zh: "音频同步词句", ja: "オーディオテキスト"),
                tokens: t
            )

            HStack(spacing: 3) {
                ForEach(AudioLyricBarMode.allCases) { lMode in
                    let picked = (store.audioLyricBarMode == lMode)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            store.audioLyricBarMode = lMode
                        }
                    } label: {
                        Text(lMode.shortTitle(for: lang))
                            .font(.system(size: 11.5, weight: picked ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .foregroundStyle(picked ? (lMode == .off ? t.primaryInk : t.accent) : t.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 29)
                            .background {
                                if picked {
                                    Capsule(style: .continuous)
                                        .fill(lMode == .off ? t.elevatedSurface : t.accent.opacity(0.15))
                                        .overlay(
                                            Capsule(style: .continuous)
                                                .strokeBorder(lMode == .off ? t.hairline : t.accent.opacity(0.28), lineWidth: 0.7)
                                        )
                                        .matchedGeometryEffect(id: "studioLyricModePill", in: readerStudioNamespace)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(t.insetSurface.opacity(0.82), in: Capsule(style: .continuous))
        }
    }

    private func readerStudioToolsRow(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        return HStack(spacing: 7) {
            Button {
                guard let surah else { return }
                QuranHaptics.selection()
                if displayMode == .mushafPage && !isInSurahTafsirMode {
                    visibleAyahNumber = surah.ayahs.first(where: { $0.page == visiblePageNumber })?.number ?? 1
                } else {
                    visibleAyahNumber = max(1, min(surah.ayahCount, visibleAyahNumber))
                }
                withAnimation(QuranLiquidSpring.islandMorph) {
                    showReaderStudioPopover = false
                    isInSurahTafsirMode.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    QuranRoundedIcon(glyph: .tafsirBook, size: 14, strokeWidth: 1.72)
                        .foregroundStyle(isInSurahTafsirMode ? t.primaryButtonLabel : t.accent)
                    Text(L.tafsirTitle(lang))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(isInSurahTafsirMode ? t.primaryButtonLabel : t.primaryInk)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(
                    isInSurahTafsirMode ? t.accent : t.insetSurface.opacity(0.84),
                    in: Capsule(style: .continuous)
                )
            }
            .buttonStyle(.plain)

            Button {
                QuranHaptics.selection()
                showReaderStudioPopover = false
                showReadingSettings = true
            } label: {
                HStack(spacing: 6) {
                    QuranRoundedIcon(glyph: .typeAa, size: 14, strokeWidth: 1.72)
                        .foregroundStyle(t.accent)
                    Text(L.m(lang, en: "Display & Font", id: "Huruf & Tema", nl: "Weergave & font", fr: "Affichage & police", de: "Anzeige & Schrift", zh: "显示与字体", ja: "表示・フォント"))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(t.insetSurface.opacity(0.84), in: Capsule(style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func readerStudioDropdown(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            readerStudioModeSection(tokens: t, lang: lang)
            readerStudioHifzSection(tokens: t, lang: lang)
            readerStudioLyricsSection(tokens: t, lang: lang)
            Divider().overlay(t.hairline.opacity(0.65))
            readerStudioToolsRow(tokens: t, lang: lang)
        }
        .padding(12)
        .frame(width: 316)
        .quranGlassCard(cornerRadius: 22)
        .shadow(color: Color.black.opacity(0.14), radius: 18, x: 0, y: 8)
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
        if let draft = textSelection.activeDraft, !draft.isEditingComposer {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                textSelection.clearSelection()
            }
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
    @Binding var visiblePageNumber: Int
    @Binding var visibleJuzNumber: Int
    @Binding var visibleAyahNumber: Int
    @Binding var isCondensedDock: Bool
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
    @State private var isUserScrolling: Bool = false
    @State private var lastUserScrollEndDate: Date = .distantPast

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
        let activeAyahInSurah = (audio.currentSurahNumber == surah.number && !audio.isPlayingBismillahPrelude) ? audio.currentAyahNumber : nil
        let arabicHighlights = store.highlightsInSurah(surah.number, layer: .arabic)
        let transLayer = HighlightTextLayer.translation(for: lang)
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
                    .id("surah-hero-top")
                    .padding(.top, 70)
                    .padding(.bottom, isContinuousFlow ? 6 : 8)

                    if isContinuousFlow {
                        let hifzBlursAr = store.hifzBlurMode.blursArabic
                        LazyVStack(spacing: 18) {
                            ForEach(Array(groups.enumerated()), id: \.element.id) { idx, group in
                                let pageHasActiveAudio = (activeAyahInSurah != nil && group.ayahs.contains(where: { $0.number == activeAyahInSurah }))
                                let isPageBlurred = hifzBlursAr && !revealedHifzPages.contains(group.page)
                                VStack(spacing: 12) {
                                    if idx > 0 {
                                        pageDivider(page: group.page, juz: group.juz, tokens: t, lang: lang)
                                            .contentShape(Rectangle())
                                            .onTapGesture(perform: onTapCanvas)
                                    }

                                    ReaderActiveWordSyncScope(
                                        wordSync: audio.wordSync,
                                        isEnabled: pageHasActiveAudio && store.audioWordSyncEnabled
                                    ) { liveWordPos in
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
                                            activeWordPosition: liveWordPos,
                                            lineSpacing: effectiveSpacing,
                                            isDark: isDark,
                                            showTajwid: store.showTajwid,
                                            bookmarkedAyahNumbers: bookmarkedNumbersInSurah,
                                            highlights: arabicHighlights,
                                            activeDraft: textSelection.activeDraft?.layer == .arabic ? textSelection.activeDraft : nil,
                                            hifzVeil: pageHifz
                                        )

                                        QuranSelectableTextView(
                                            surahNumber: surah.number,
                                            layer: .arabic,
                                            attributedText: built.attributed,
                                            segments: built.segments,
                                            activeAudioWordRange: built.activeWordRange,
                                            audioScrubber: built.activeWordRange != nil ? audio.scrubber : nil,
                                            fingerprint: built.fingerprint,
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
                                    }
                                    .onAppear {
                                        if visiblePageNumber != group.page { visiblePageNumber = group.page }
                                        if visibleJuzNumber != group.juz { visibleJuzNumber = group.juz }
                                        if let first = group.ayahs.first, visibleAyahNumber != first.number {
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
                        let arabicUIFont = store.arabicFontChoice.uiFont(size: store.arabicFontSize)
                        let wbwArabicFont = store.arabicFontChoice.swiftUIFont(size: max(22, store.arabicFontSize - 4))
                        let markerUIFont = store.arabicFontChoice.uiFont(size: max(19, store.arabicFontSize - 3))
                        let transSize = store.translationFontSize
                        let showTrans = store.showTranslation
                        let showTranslit = store.showTransliteration
                        let showTajwid = store.showTajwid
                        let showWBW = store.showWordByWord && !isTranslationOnly
                        let hifzMode = store.hifzBlurMode
                        let lastReadAyah = (store.lastRead?.surahNumber == surah.number) ? store.lastRead?.ayahNumber : nil
                        let bookmarksByAyah: [Int: QuranBookmark] = Dictionary(
                            uniqueKeysWithValues: store.bookmarks
                                .filter { $0.surahNumber == surah.number }
                                .map { ($0.ayahNumber, $0) }
                        )
                        let surahHighlightsAll = store.textHighlights.filter { $0.surahNumber == surah.number }
                        let bucketedHighlights: (ar: [Int: [QuranTextHighlight]], tr: [Int: [QuranTextHighlight]], all: [Int: [QuranTextHighlight]]) = {
                            var arMap: [Int: [QuranTextHighlight]] = [:]
                            var trMap: [Int: [QuranTextHighlight]] = [:]
                            var allMap: [Int: [QuranTextHighlight]] = [:]
                            let maxA = max(1, surah.ayahCount)
                            for h in surahHighlightsAll {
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
                            return (arMap, trMap, allMap)
                        }()

                        LazyVStack(spacing: 0) {
                            ForEach(Array(surah.ayahs.enumerated()), id: \.element.id) { idx, ayah in
                                let isAudioActive = (activeAyahInSurah == ayah.number)
                                let entry = bookmarksByAyah[ayah.number]
                                let isLastRead = (lastReadAyah == ayah.number)
                                let revealedWordSteps = hifzRevealedWordsByAyah[ayah.number] ?? 0
                                let isRevealed = revealedHifzAyahs.contains(ayah.number)
                                let isTranslitRevealed = revealedHifzTransliterations.contains(ayah.number)
                                let rowArabicHighlights = bucketedHighlights.ar[ayah.number] ?? []
                                let rowTransHighlights = bucketedHighlights.tr[ayah.number] ?? []
                                let rowAllHighlights = bucketedHighlights.all[ayah.number] ?? []

                                ReaderActiveWordSyncScope(
                                    wordSync: audio.wordSync,
                                    isEnabled: isAudioActive && store.audioWordSyncEnabled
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
                                        activeWordPosition: liveWordPos,
                                        audioScrubber: (isAudioActive && store.audioWordSyncEnabled) ? audio.scrubber : nil,
                                        isDark: isDark,
                                        entry: entry,
                                        isLastRead: isLastRead,
                                        effectiveArabicLineSpacing: effectiveSpacing,
                                        arabicHighlights: rowArabicHighlights,
                                        translationHighlights: rowTransHighlights,
                                        allAyahHighlights: rowAllHighlights,
                                        textSelection: textSelection,
                                        onTapWord: { pos in audio.seekToWord(position: pos) },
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
                                .id(ayah.number)
                                .onAppear {
                                    if visibleAyahNumber != ayah.number { visibleAyahNumber = ayah.number }
                                    if visiblePageNumber != ayah.page { visiblePageNumber = ayah.page }
                                    if visibleJuzNumber != ayah.juz { visibleJuzNumber = ayah.juz }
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
                        .padding(.bottom, audio.hasActiveTrack ? 116 : 68)
                }
                .quranAdaptiveCanvasColumn(maxWidth: QuranDeviceMetrics.readerColumnMaxWidth)
            }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting || phase == .decelerating {
                    isUserScrolling = true
                } else if phase == .idle {
                    if isUserScrolling {
                        lastUserScrollEndDate = Date()
                    }
                    isUserScrolling = false
                }
            }
            .quranStatusBarScrollBlur()
            .modifier(ReaderDockScrollCondenseModifier(isCondensed: $isCondensedDock))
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
                guard audio.currentSurahNumber == surah.number,
                      let activeAyah,
                      !isUserScrolling,
                      Date().timeIntervalSince(lastUserScrollEndDate) > 1.8 else { return }
                withAnimation(QuranLiquidSpring.viscous) {
                    if isContinuousFlow, let aObj = repository.ayah(surah: surah.number, ayah: activeAyah) {
                        proxy.scrollTo("page-\(aObj.page)", anchor: .center)
                    } else {
                        proxy.scrollTo(activeAyah, anchor: .center)
                    }
                }
            }
            .onChange(of: audio.isPlaying) { _, playing in
                guard playing, audio.currentSurahNumber == surah.number, let activeAyah = audio.currentAyahNumber else { return }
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
                    proxy.scrollTo("surah-hero-top", anchor: .top)
                }
            }
            .onChange(of: pendingJumpAyahNumber) { _, targetAyah in
                guard let targetAyah else { return }
                pendingJumpAyahNumber = nil
                withAnimation(QuranLiquidSpring.viscous) {
                    if isContinuousFlow, let aObj = repository.ayah(surah: surah.number, ayah: targetAyah) {
                        proxy.scrollTo("page-\(aObj.page)", anchor: .center)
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
    @Binding var isCondensedDock: Bool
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
    @State private var isUserScrolling: Bool = false
    @State private var lastUserScrollEndDate: Date = .distantPast

    private var pageGroups: [SurahPageGroup] { SurahPageGroupCache.groups(for: surah) }

    private var bookmarkedNumbersInSurah: Set<Int> {
        Set(store.bookmarks.filter { $0.surahNumber == surah.number && $0.isBookmarked }.map(\.ayahNumber))
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let activeAyahInSurah = (audio.currentSurahNumber == surah.number && !audio.isPlayingBismillahPrelude) ? audio.currentAyahNumber : nil
        let arabicHighlights = store.highlightsInSurah(surah.number, layer: .arabic)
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
                    .id("surah-hero-top")
                    .padding(.top, 70)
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

                                let pageHasActiveAudio = (activeAyahInSurah != nil && group.ayahs.contains(where: { $0.number == activeAyahInSurah }))
                                let isPageBlurred = store.hifzBlurMode.blursArabic && !revealedHifzPages.contains(group.page)

                                ReaderActiveWordSyncScope(
                                    wordSync: audio.wordSync,
                                    isEnabled: pageHasActiveAudio && store.audioWordSyncEnabled
                                ) { liveWordPos in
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
                                        activeWordPosition: liveWordPos,
                                        lineSpacing: effectiveSpacing,
                                        isDark: isDark,
                                        showTajwid: store.showTajwid,
                                        bookmarkedAyahNumbers: bookmarkedNumbersInSurah,
                                        highlights: arabicHighlights,
                                        activeDraft: textSelection.activeDraft?.layer == .arabic ? textSelection.activeDraft : nil,
                                        hifzVeil: pageHifz
                                    )

                                    QuranSelectableTextView(
                                        surahNumber: surah.number,
                                        layer: .arabic,
                                        attributedText: built.attributed,
                                        segments: built.segments,
                                        activeAudioWordRange: built.activeWordRange,
                                        audioScrubber: built.activeWordRange != nil ? audio.scrubber : nil,
                                        fingerprint: built.fingerprint,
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
                                }
                                .onAppear {
                                    if visiblePageNumber != group.page { visiblePageNumber = group.page }
                                    if visibleJuzNumber != group.juz { visibleJuzNumber = group.juz }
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
                        .padding(.bottom, audio.hasActiveTrack ? 116 : 68)
                }
                .quranAdaptiveCanvasColumn(maxWidth: QuranDeviceMetrics.readerColumnMaxWidth)
            }
            .background {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onTapCanvas)
            }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting || phase == .decelerating {
                    isUserScrolling = true
                } else if phase == .idle {
                    if isUserScrolling {
                        lastUserScrollEndDate = Date()
                    }
                    isUserScrolling = false
                }
            }
            .quranStatusBarScrollBlur()
            .modifier(ReaderDockScrollCondenseModifier(isCondensed: $isCondensedDock))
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
                      !isUserScrolling,
                      Date().timeIntervalSince(lastUserScrollEndDate) > 1.8,
                      let aObj = repository.ayah(surah: surah.number, ayah: activeAyah) else { return }
                withAnimation(QuranLiquidSpring.viscous) {
                    proxy.scrollTo("mushaf-page-\(aObj.page)", anchor: .center)
                }
            }
            .onChange(of: audio.isPlaying) { _, playing in
                guard playing,
                      audio.currentSurahNumber == surah.number,
                      let activeAyah = audio.currentAyahNumber,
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
                        proxy.scrollTo("surah-hero-top", anchor: .top)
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
                    proxy.scrollTo("mushaf-page-\(aObj.page)", anchor: .center)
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
    @Binding var isCondensedDock: Bool
    @Binding var hifzRevealedWordsByAyah: [Int: Int]
    @Binding var revealedHifzAyahs: Set<Int>
    @Binding var revealedHifzPages: Set<Int>
    @ObservedObject var textSelection: ReaderTextSelectionController
    let onTapCanvas: () -> Void
    let onOpenSurahInfo: () -> Void
    let onSelectAyah: (Ayah) -> Void
    let onOpenSurah: (Int) -> Void

    @State private var didAutoScroll: Bool = false
    @State private var isUserScrolling: Bool = false
    @State private var lastUserScrollEndDate: Date = .distantPast

    private var pageGroups: [SurahPageGroup] { SurahPageGroupCache.groups(for: surah) }

    private var bookmarkedNumbersInSurah: Set<Int> {
        Set(store.bookmarks.filter { $0.surahNumber == surah.number && $0.isBookmarked }.map(\.ayahNumber))
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let activeAyahInSurah = (audio.currentSurahNumber == surah.number && !audio.isPlayingBismillahPrelude) ? audio.currentAyahNumber : nil
        let transLayer = HighlightTextLayer.translation(for: lang)
        let transHighlights = store.highlightsInSurah(surah.number, layer: transLayer)
        let groups = pageGroups
        let wbwService = QuranWordByWordService.shared
        let _ = wbwService.revision

        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    SurahHeroHeaderBanner(
                        surah: surah,
                        showArabicScript: false,
                        onOpenSurahInfo: onOpenSurahInfo,
                        onTapCanvas: onTapCanvas
                    )
                    .id("surah-hero-top")
                    .padding(.top, 70)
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

                                let pageHasActiveAudio = (activeAyahInSurah != nil && group.ayahs.contains(where: { $0.number == activeAyahInSurah }))
                                let isPageBlurred = store.hifzBlurMode.blursTranslation && !revealedHifzPages.contains(group.page)

                                ReaderActiveWordSyncScope(
                                    wordSync: audio.wordSync,
                                    isEnabled: pageHasActiveAudio && store.audioWordSyncEnabled
                                ) { liveWordPos in
                                    let wbwMap: [Int: [QuranWordItem]] = {
                                        guard pageHasActiveAudio,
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
                                        activeWordPosition: liveWordPos,
                                        wbwWordsByAyah: wbwMap,
                                        lineSpacing: 7.5,
                                        isDark: isDark,
                                        bookmarkedAyahNumbers: bookmarkedNumbersInSurah,
                                        highlights: transHighlights,
                                        activeDraft: textSelection.activeDraft?.layer == transLayer ? textSelection.activeDraft : nil,
                                        hifzVeil: pageHifz
                                    )

                                    QuranSelectableTextView(
                                        surahNumber: surah.number,
                                        layer: transLayer,
                                        attributedText: built.attributed,
                                        segments: built.segments,
                                        activeAudioWordRange: built.activeWordRange,
                                        audioScrubber: built.activeWordRange != nil ? audio.scrubber : nil,
                                        fingerprint: built.fingerprint,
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
                                }
                                .onAppear {
                                    if visiblePageNumber != group.page { visiblePageNumber = group.page }
                                    if visibleJuzNumber != group.juz { visibleJuzNumber = group.juz }
                                    if let first = group.ayahs.first, visibleAyahNumber != first.number {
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
                    .padding(.bottom, audio.hasActiveTrack ? 116 : 68)
                }
                .quranAdaptiveCanvasColumn(maxWidth: QuranDeviceMetrics.readerColumnMaxWidth)
            }
            .background {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onTapCanvas)
            }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting || phase == .decelerating {
                    isUserScrolling = true
                } else if phase == .idle {
                    if isUserScrolling {
                        lastUserScrollEndDate = Date()
                    }
                    isUserScrolling = false
                }
            }
            .quranStatusBarScrollBlur()
            .modifier(ReaderDockScrollCondenseModifier(isCondensed: $isCondensedDock))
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
                      !isUserScrolling,
                      Date().timeIntervalSince(lastUserScrollEndDate) > 1.8,
                      let aObj = repository.ayah(surah: surah.number, ayah: activeAyah) else { return }
                withAnimation(QuranLiquidSpring.viscous) {
                    proxy.scrollTo("trans-page-\(aObj.page)", anchor: .center)
                }
            }
            .onChange(of: audio.isPlaying) { _, playing in
                guard playing,
                      audio.currentSurahNumber == surah.number,
                      let activeAyah = audio.currentAyahNumber,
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
                        proxy.scrollTo("surah-hero-top", anchor: .top)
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
                    proxy.scrollTo("trans-page-\(aObj.page)", anchor: .center)
                }
            }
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
    @EnvironmentObject private var audio: QuranAudioPlayer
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
        let isRecitingBismillahHere = (audio.currentSurahNumber == surah.number && audio.isPlayingBismillahPrelude)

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
                .quranEditorialSurface(cornerRadius: 18)
            }
            .quranElasticCardPress()
            .padding(.horizontal, 18)

            if surah.showHeaderBismillah {
                Button {
                    QuranHaptics.selection()
                    if isRecitingBismillahHere {
                        audio.togglePlayPause()
                    } else {
                        audio.playFromBismillah(surah: surah.number)
                    }
                } label: {
                    if showArabicScript {
                        if isRecitingBismillahHere && store.audioWordSyncEnabled {
                            ReaderActiveWordSyncScope(wordSync: audio.wordSync, isEnabled: true) { liveWordPos in
                                SurahBismillahProgressiveArabicLine(
                                    font: store.arabicFontChoice.swiftUIFont(size: min(31, store.arabicFontSize)),
                                    activeWordPosition: liveWordPos,
                                    scrubber: audio.scrubber,
                                    activeColor: t.accent,
                                    idleColor: t.primaryInk.opacity(0.34)
                                )
                            }
                            .padding(.top, 6)
                            .padding(.bottom, 2)
                        } else {
                            Text(QuranRepository.bismillahArabic)
                                .font(store.arabicFontChoice.swiftUIFont(size: min(31, store.arabicFontSize)))
                                .foregroundStyle(isRecitingBismillahHere ? t.accent : t.primaryInk.opacity(0.95))
                                .padding(.top, 6)
                                .padding(.bottom, 2)
                                .environment(\.layoutDirection, .rightToLeft)
                        }
                    } else {
                        HStack(spacing: 6) {
                            if isRecitingBismillahHere {
                                AnimatedRecitationEqualizer(isPlaying: audio.isPlaying, tint: t.accent)
                                    .scaleEffect(0.75)
                            }
                            Text(L.startBismillahTranslated(lang))
                                .font(.system(size: max(13.5, store.translationFontSize - 0.5), weight: .regular))
                                .italic()
                                .foregroundStyle(isRecitingBismillahHere ? t.accent : t.secondaryInk)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.horizontal, 28)
                        .padding(.top, 4)
                        .padding(.bottom, 2)
                    }
                }
                .quranLiquidPress(intensity: 1.06)
                .accessibilityLabel(L.bismillahShortLabel(lang))
            }
        }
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
    @ObservedObject private var wbwService = QuranWordByWordService.shared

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
                    AnimatedRecitationEqualizer(isPlaying: true, tint: t.accent)
                        .scaleEffect(0.75)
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
                .accessibilityLabel("More verse actions")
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
                        activeAyahNumber: (isAudioActive && activeWordPosition != nil) ? ayah.number : nil,
                        activeWordPosition: isAudioActive ? activeWordPosition : nil,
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
                        audioScrubber: builtAr.activeWordRange != nil ? audioScrubber : nil,
                        fingerprint: builtAr.fingerprint,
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
                }
            }

            if showTransliteration && !ayah.transliteration.isEmpty {
                let shouldBlurTranslit = hifzBlurMode.isActive && !isHifzRevealed && !isTransliterationRevealed
                HifzSwipeableTransliterationRow(
                    ayah: ayah,
                    fontSize: max(12, translationFontSize - 1),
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
                VStack(alignment: .leading, spacing: showArabic ? 5 : 6) {
                    let _ = wbwService.revision
                    let wbwMap: [Int: [QuranWordItem]] = (isAudioActive && activeWordPosition != nil)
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
                        activeAyahNumber: (isAudioActive && activeWordPosition != nil) ? ayah.number : nil,
                        activeWordPosition: isAudioActive ? activeWordPosition : nil,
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
                        audioScrubber: builtTr.activeWordRange != nil ? audioScrubber : nil,
                        fingerprint: builtTr.fingerprint,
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
        .overlay(alignment: .leading) {
            if isAudioActive {
                Capsule(style: .continuous)
                    .fill(t.accent)
                    .frame(width: 2.8)
                    .padding(.vertical, 12)
                    .padding(.leading, 7)
                    .transition(.opacity.combined(with: .scale(scale: 0.85)))
            }
        }
        .animation(QuranLiquidSpring.viscous, value: isAudioActive)
    }
}

// MARK: - Bottom-Docked Native Liquid Glass Highlight Comment Card & Viscous Multi-Line Composer Card (Zero Truncation, Exact Same Dock Position!)

private struct DockedLiquidHighlightCommentCard: View {
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let draft: ActiveHighlightDraft
    let surah: Surah
    let isTranslationOnly: Bool
    let language: AppLanguage
    let morphNamespace: Namespace.ID
    let onChangeColor: (VerseHighlightColor) -> Void
    let onTapEditOrAddNote: () -> Void
    let onDelete: () -> Void
    let onDismiss: () -> Void

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let trimmedNote = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasNote = !trimmedNote.isEmpty
        let swatch = (draft.color == .none ? VerseHighlightColor.amber : draft.color).swatchColor
        let paletteColors: [VerseHighlightColor] = [.amber, .sage, .sky, .rose, .lavender]
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        let quoteSnippet = draft.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        let surahTitle = surah.displayTitle(for: language, translationOnly: isTranslationOnly)
        let isVeryLongNote = trimmedNote.count > 230 || trimmedNote.components(separatedBy: "\n").count > 6

        VStack(alignment: .leading, spacing: 9) {
            // 1. Unclipped Top Header Strip: Full Surah + Verse Reference + Color Swatches + Trash + Close
            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(swatch)
                        .frame(width: 6.5, height: 6.5)
                    Text("\(surahTitle) · \(draft.spanLabel)")
                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .padding(.horizontal, 9.5)
                .frame(height: 25)
                .background(swatch.opacity(isDark ? 0.18 : 0.12), in: Capsule())

                Spacer(minLength: 4)

                HStack(spacing: 4.5) {
                    ForEach(paletteColors) { col in
                        let picked = (draft.color == col)
                        Button {
                            onChangeColor(col)
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(col.swatchColor)
                                    .frame(width: 17, height: 17)
                                if picked {
                                    Circle()
                                        .strokeBorder(t.primaryInk.opacity(0.88), lineWidth: 1.5)
                                        .frame(width: 22, height: 22)
                                }
                            }
                            .frame(width: 22, height: 22)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .fixedSize()

                Button(action: onDelete) {
                    QuranRoundedIcon(glyph: .trashBin, size: 11.5)
                        .foregroundStyle(Color(red: 0.88, green: 0.30, blue: 0.28))
                        .frame(width: 26, height: 26)
                        .background(t.insetSurface.opacity(0.85), in: Circle())
                }
                .buttonStyle(.plain)

                Button(action: onDismiss) {
                    QuranRoundedIcon(glyph: .closeCross, size: 10, strokeWidth: 2.0)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 26, height: 26)
                        .background(t.insetSurface.opacity(0.85), in: Circle())
                }
                .buttonStyle(.plain)
            }

            // 2. Quoted Highlight Snippet Strip
            if !quoteSnippet.isEmpty {
                HStack(spacing: 7) {
                    Capsule(style: .continuous)
                        .fill(swatch)
                        .frame(width: 2.8, height: 15)
                    Text(quoteSnippet)
                        .font(draft.layer.isArabic ? .custom("AmiriQuran-Regular", size: 14.5) : .system(size: 12, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.layoutDirection, draft.layer.isArabic ? .rightToLeft : .leftToRight)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(swatch.opacity(isDark ? 0.12 : 0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            if hasNote {
                // 3. Saved Note Content (Intrinsic Height — Zero Giant Empty Vertical Gap!) + Bottom-Right Edit Button
                if isVeryLongNote {
                    ScrollView(showsIndicators: false) {
                        Text(trimmedNote)
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(t.primaryInk.opacity(0.95))
                            .lineSpacing(3.6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxHeight: 140)
                } else {
                    Text(trimmedNote)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(t.primaryInk.opacity(0.95))
                        .lineSpacing(3.6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: onTapEditOrAddNote)
                }

                HStack {
                    Text(draft.layer.badgeTitle(for: language))
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(swatch)
                        .lineLimit(1)

                    Spacer(minLength: 8)

                    Button(action: onTapEditOrAddNote) {
                        HStack(spacing: 5) {
                            Image(systemName: "pencil")
                                .font(.system(size: 11, weight: .semibold))
                            Text(L.editLabel(language))
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 13)
                        .frame(height: 30)
                        .contentShape(Capsule(style: .continuous))
                        .quranGlassCapsule(prominentTint: swatch.opacity(isDark ? 0.24 : 0.15), interactive: true)
                    }
                    .quranLiquidPress(intensity: 1.2)
                }
            } else {
                Button(action: onTapEditOrAddNote) {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.bubble")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(swatch)
                        Text(L.m(language, en: "Add Note", id: "Tambah Catatan", nl: "Notitie toevoegen", fr: "Ajouter une note", de: "Notiz hinzufügen", zh: "添加批注", ja: "メモを追加"))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Spacer(minLength: 0)
                        QuranRoundedIcon(glyph: .chevronRight, size: 10, strokeWidth: 2.0)
                            .foregroundStyle(t.secondaryInk)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 34)
                    .contentShape(Capsule(style: .continuous))
                    .quranGlassCapsule(prominentTint: swatch.opacity(isDark ? 0.20 : 0.12), interactive: true)
                }
                .quranLiquidPress(intensity: 1.2)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .fixedSize(horizontal: false, vertical: true)
        .background {
            shape.fill(t.elevatedSurface.opacity(isDark ? 0.42 : 0.52))
        }
        .clipShape(shape)
        .quranGlassCard(cornerRadius: 24)
        .overlay(
            shape.strokeBorder(
                LinearGradient(
                    colors: [
                        swatch.opacity(isDark ? 0.48 : 0.36),
                        Color.white.opacity(isDark ? 0.18 : 0.65),
                        t.hairline
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 1.0
            )
        )
        .shadow(color: Color.black.opacity(isDark ? 0.28 : 0.12), radius: 18, x: 0, y: 6)
        .matchedGeometryEffect(id: "highlightLiquidMorphShell", in: morphNamespace)
    }
}

private struct FloatingLiquidHighlightNoteBar: View {
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let draft: ActiveHighlightDraft
    let surah: Surah
    let language: AppLanguage
    let morphNamespace: Namespace.ID
    var isFocused: FocusState<Bool>.Binding
    let onChangeColor: (VerseHighlightColor) -> Void
    let onCommitSave: (String) -> Void
    let onDelete: (() -> Void)?
    let onDismiss: () -> Void

    // Isolated local typing state -> 120fps typing with ZERO background Surah UITextView invalidations!
    @State private var localNoteText: String = ""

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var isExpandedMultiLineCard: Bool {
        let trimmed = localNoteText
        return !trimmed.isEmpty && (trimmed.contains("\n") || trimmed.count > 26)
    }

    var body: some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let paletteColors: [VerseHighlightColor] = [.amber, .sage, .sky, .rose, .lavender]
        let swatch = (draft.color == .none ? VerseHighlightColor.amber : draft.color).swatchColor
        let expandedCard = isExpandedMultiLineCard
        let shellShape = RoundedRectangle(cornerRadius: 24, style: .continuous)

        VStack(spacing: 8) {
            // Top Row: Unclipped Span + Layer + 5 Compact Color Swatches + Delete (if existing) + Close
            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(swatch)
                        .frame(width: 6, height: 6)
                    Text("\(draft.spanLabel) · \(draft.layer.badgeTitle(for: language))")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .padding(.horizontal, 9)
                .frame(height: 25)
                .background(t.insetSurface, in: Capsule())

                Spacer(minLength: 4)

                HStack(spacing: 4.5) {
                    ForEach(paletteColors) { color in
                        let selected = (draft.color == color)
                        Button {
                            onChangeColor(color)
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(color.swatchColor)
                                    .frame(width: 18, height: 18)
                                if selected {
                                    Circle()
                                        .strokeBorder(t.primaryInk.opacity(0.85), lineWidth: 1.6)
                                        .frame(width: 23, height: 23)
                                }
                            }
                            .frame(width: 23, height: 23)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(color.title(for: language))
                    }
                }
                .fixedSize()

                if let onDelete {
                    Divider().frame(height: 16).overlay(t.hairline)

                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(Color(red: 0.86, green: 0.27, blue: 0.25))
                            .frame(width: 26, height: 26)
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 24, height: 24)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .quranGlassCapsule(interactive: false)

            // Bottom Morphing Shell: Straight Pillbar when empty/short <-> Multi-Line Liquid Glass Card showing ALL typed text,
            // with Native Liquid Glass Save button INSIDE at the bottom-right!
            VStack(alignment: .leading, spacing: expandedCard ? 10 : 0) {
                HStack(alignment: expandedCard ? .top : .center, spacing: 9) {
                    Image(systemName: "pencil.line")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(swatch)
                        .padding(.top, expandedCard ? 3 : 0)

                    TextField(
                        L.m(language, en: "Write note on highlight", id: "Tulis catatan sorotan", nl: "Schrijf notitie bij markering", fr: "Écrire une note sur le surlignage", de: "Notiz zur Markierung schreiben", zh: "为高亮添加笔记", ja: "ハイライトにメモを書く"),
                        text: $localNoteText,
                        axis: .vertical
                    )
                    .font(.system(size: 14.5))
                    .lineLimit(1...7)
                    .foregroundStyle(t.primaryInk)
                    .focused(isFocused)

                    if !expandedCard {
                        if !localNoteText.isEmpty {
                            Button {
                                QuranHaptics.light()
                                withAnimation(.spring(response: 0.34, dampingFraction: 0.72)) {
                                    localNoteText = ""
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundStyle(t.secondaryInk.opacity(0.55))
                            }
                            .buttonStyle(.plain)
                        }

                        // Native Liquid Glass Save Button INSIDE the Pillbar on the Right!
                        insideLiquidSaveButton(isExpanded: false, swatch: swatch, isDark: isDark, tokens: t)
                    }
                }

                if expandedCard {
                    HStack(spacing: 8) {
                        Button {
                            QuranHaptics.light()
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.72)) {
                                localNoteText = ""
                            }
                        } label: {
                            Text(L.clearLabel(language))
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.horizontal, 10)
                                .frame(height: 28)
                                .background(t.insetSurface.opacity(0.75), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Spacer(minLength: 0)

                        // Native Liquid Glass Save Button Tucked INSIDE Bottom-Right of the Expanded Card!
                        insideLiquidSaveButton(isExpanded: true, swatch: swatch, isDark: isDark, tokens: t)
                    }
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.90, anchor: .bottomTrailing)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.92, anchor: .bottomTrailing))
                        )
                    )
                }
            }
            .padding(.leading, 14)
            .padding(.trailing, expandedCard ? 11 : 7)
            .padding(.vertical, expandedCard ? 11 : 6)
            .background {
                shellShape.fill(t.elevatedSurface.opacity(isDark ? 0.34 : 0.44))
            }
            .clipShape(shellShape)
            .quranGlassCard(cornerRadius: 24)
            .overlay(
                shellShape.strokeBorder(
                    LinearGradient(
                        colors: [
                            swatch.opacity(isDark ? 0.44 : 0.32),
                            Color.white.opacity(isDark ? 0.16 : 0.55),
                            t.hairline
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.95
                )
            )
            .matchedGeometryEffect(id: "highlightLiquidMorphShell", in: morphNamespace)
            .animation(.interpolatingSpring(mass: 0.46, stiffness: 330, damping: 19.5), value: expandedCard)
        }
        .onAppear {
            localNoteText = draft.note
        }
        .onChange(of: draft.id) { _, _ in
            localNoteText = draft.note
        }
    }

    private func insideLiquidSaveButton(
        isExpanded: Bool,
        swatch: Color,
        isDark: Bool,
        tokens t: QuranThemeTokens
    ) -> some View {
        let saveText = L.m(language, en: "Save", id: "Simpan", nl: "Opslaan", fr: "Enregistrer", de: "Speichern", zh: "保存", ja: "保存")
        return Button {
            QuranHaptics.success()
            onCommitSave(localNoteText)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "checkmark")
                    .font(.system(size: 12.5, weight: .bold))
                if isExpanded || !localNoteText.isEmpty {
                    Text(saveText)
                        .font(.system(size: 12.5, weight: .semibold))
                }
            }
            .foregroundStyle(t.primaryInk)
            .padding(.horizontal, (isExpanded || !localNoteText.isEmpty) ? 13 : 0)
            .frame(minWidth: 34, minHeight: 34)
            .contentShape(Capsule(style: .continuous))
            .quranGlassCapsule(
                prominentTint: swatch.opacity(isDark ? 0.32 : 0.22),
                interactive: true
            )
        }
        .quranLiquidPress(intensity: 1.25)
        .accessibilityLabel(saveText)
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
            Text(text)
                .font(font)
                .foregroundStyle(idleColor)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .overlay {
                    Text(text)
                        .font(font)
                        .foregroundStyle(activeColor)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .mask {
                            GeometryReader { g in
                                HStack(spacing: 0) {
                                    Spacer(minLength: 0)
                                    Rectangle()
                                        .frame(width: max(0, g.size.width * CGFloat(clamped)))
                                }
                                .environment(\.layoutDirection, .leftToRight)
                            }
                        }
                }
        }
    }
}

struct QuranLiveWordGlossBar: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @ObservedObject private var wbwService = QuranWordByWordService.shared

    let surahNumber: Int
    let ayah: Ayah
    let activeWordPosition: Int?
    @ObservedObject var scrubber: QuranAudioScrubberState
    var mode: AudioLyricBarMode = .wordByWord
    let language: AppLanguage
    var barHeight: CGFloat = 44
    var isCompactInline: Bool = false
    var appliesGlassChrome: Bool = true

    var body: some View {
        let t = theme.tokens
        let _ = wbwService.revision
        let words = wbwService.words(surah: surahNumber, ayah: ayah, language: language)
        let resolvedPos = activeWordPosition ?? scrubber.activeWordPosition ?? 1
        let idx = max(0, min(max(0, words.count - 1), resolvedPos - 1))
        let current = words.isEmpty ? nil : words[idx]
        let liveFill: Double = {
            if let scrubPos = scrubber.activeWordPosition, scrubPos == resolvedPos {
                return min(1.0, max(0.08, scrubber.activeWordFill))
            }
            return activeWordPosition != nil ? 0.55 : 0.0
        }()

        if !words.isEmpty {
            if mode == .arabicAyahLine {
                arabicAyahLineCapsule(words: words, resolvedPos: resolvedPos, liveFill: liveFill, tokens: t)
            } else if let current {
                wordByWordCapsule(current: current, idx: idx, totalCount: words.count, liveFill: liveFill, tokens: t)
            }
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

    private func arabicAyahLineCapsule(
        words: [QuranWordItem],
        resolvedPos: Int,
        liveFill: Double,
        tokens t: QuranThemeTokens
    ) -> some View {
        let wordFont = store.arabicFontChoice.swiftUIFont(size: isCompactInline ? 19.5 : 21.5)
        let globalNum = ayah.globalNumber

        return maybeWrapGlass(
            ScrollViewReader { lineProxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: isCompactInline ? 6.5 : 8) {
                        ForEach(words, id: \.position) { item in
                            arabicLineWordView(
                                item: item,
                                resolvedPos: resolvedPos,
                                liveFill: liveFill,
                                wordFont: wordFont,
                                globalNum: globalNum,
                                tokens: t
                            )
                        }
                    }
                    .padding(.horizontal, 4)
                    .frame(minHeight: max(30, barHeight - 10))
                }
                .environment(\.layoutDirection, .rightToLeft)
                .onAppear {
                    let anchor: UnitPoint = resolvedPos <= 2 ? .leading : .center
                    lineProxy.scrollTo("lyric-line-\(globalNum)-\(resolvedPos)", anchor: anchor)
                }
                .onChange(of: resolvedPos) { _, nextPos in
                    let anchor: UnitPoint = nextPos <= 2 ? .leading : .center
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.85)) {
                        lineProxy.scrollTo("lyric-line-\(globalNum)-\(nextPos)", anchor: anchor)
                    }
                }
                .onChange(of: globalNum) { _, nextGlobal in
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
                        lineProxy.scrollTo("lyric-line-\(nextGlobal)-1", anchor: .leading)
                    }
                }
            }
            .padding(.horizontal, isCompactInline ? 12 : 15)
            .frame(maxWidth: .infinity)
            .frame(height: barHeight)
        )
        .id("lyric-mode-ayah-\(globalNum)")
        .transition(.blurReplace)
    }

    private func arabicLineWordView(
        item: QuranWordItem,
        resolvedPos: Int,
        liveFill: Double,
        wordFont: Font,
        globalNum: Int,
        tokens t: QuranThemeTokens
    ) -> some View {
        let wordFill: Double = item.position < resolvedPos ? 1.0 : (item.position == resolvedPos ? liveFill : 0.0)
        let isCurrent: Bool = (item.position == resolvedPos)

        return QuranProgressiveArabicWord(
            text: item.arabic,
            font: wordFont,
            fillFraction: wordFill,
            activeColor: t.accent,
            idleColor: t.primaryInk.opacity(0.32)
        )
        .scaleEffect(isCurrent ? 1.035 : 1.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.80), value: isCurrent)
        .id("lyric-line-\(globalNum)-\(item.position)")
    }

    private func wordByWordCapsule(
        current: QuranWordItem,
        idx: Int,
        totalCount: Int,
        liveFill: Double,
        tokens t: QuranThemeTokens
    ) -> some View {
        let wordLabel = L.m(
            language,
            en: "Word",
            id: "Kata",
            nl: "Woord",
            fr: "Mot",
            de: "Wort",
            zh: "词",
            ja: "語"
        )

        return maybeWrapGlass(
            HStack(spacing: isCompactInline ? 8 : 11) {
                QuranProgressiveArabicWord(
                    text: current.arabic,
                    font: store.arabicFontChoice.swiftUIFont(size: isCompactInline ? 19.5 : 22),
                    fillFraction: liveFill,
                    activeColor: t.accent,
                    idleColor: t.primaryInk.opacity(0.28)
                )
                .environment(\.layoutDirection, .rightToLeft)
                .id("wbw-ar-\(ayah.globalNumber)-\(current.position)")
                .transition(.blurReplace)

                if !current.translation.isEmpty {
                    Text(current.translation)
                        .font(.system(size: isCompactInline ? 12.2 : 13, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id("wbw-tr-\(ayah.globalNumber)-\(current.position)")
                        .transition(.blurReplace)
                } else if !current.transliteration.isEmpty {
                    Text(current.transliteration)
                        .font(.system(size: isCompactInline ? 12 : 12.5, weight: .medium))
                        .italic()
                        .foregroundStyle(t.primaryInk.opacity(0.9))
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text("\(wordLabel) \(current.position)")
                        .font(.system(size: isCompactInline ? 12 : 12.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if !isCompactInline {
                    Text("\(idx + 1)/\(totalCount)")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .fixedSize()
                }
            }
            .padding(.horizontal, isCompactInline ? 12 : 15)
            .frame(maxWidth: .infinity)
            .frame(height: barHeight)
        )
        .animation(QuranLiquidSpring.morph, value: current.position)
    }
}

// MARK: - Apple Music-Style Native Liquid Glass Reader Bottom Dock Components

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
    @State private var lastBand: Int = 0

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Int.self) { geo in
                let y = max(0, geo.contentOffset.y + geo.contentInsets.top)
                let maxOffset = max(1, geo.contentSize.height - geo.containerSize.height)
                let clamped = min(y, maxOffset)
                return Int((clamped / 10.0).rounded(.down))
            } action: { _, nextBand in
                let delta = nextBand - lastBand
                guard delta != 0 else { return }
                lastBand = nextBand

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
    @Binding var visiblePageNumber: Int
    @Binding var visibleJuzNumber: Int
    @Binding var isCondensedDock: Bool
    let onExitTafsirMode: () -> Void
    let onOpenSurah: (Int) -> Void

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

        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    Color.clear
                        .frame(height: 66)
                        .id("tafsir-study-top")

                    // 1. Editorial Tafsir Study Control Card (Full-Width Unclipped Edition Track + Quick Verse Strip + iOS Wheel Jumper)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            HStack(spacing: 6) {
                                QuranRoundedIcon(glyph: .tafsirBook, size: 14, strokeWidth: 1.78)
                                    .foregroundStyle(t.accent)
                                Text("\(L.tafsirTitle(lang)) · \(surahTitle)")
                                    .font(.system(size: 13.5, weight: .bold))
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }

                            Spacer(minLength: 6)

                            Button(action: onExitTafsirMode) {
                                HStack(spacing: 4.5) {
                                    QuranRoundedIcon(glyph: .listMode, size: 11.5, strokeWidth: 1.85)
                                    Text(
                                        L.m(
                                            lang,
                                            en: "Verses",
                                            id: "Ayat",
                                            nl: "Verzen",
                                            fr: "Versets",
                                            de: "Verse",
                                            zh: "经文",
                                            ja: "聖句"
                                        )
                                    )
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .lineLimit(1)
                                }
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 11)
                                .frame(height: 29)
                                .background(t.accent.opacity(0.13), in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }

                        // Multi-Edition Liquid Glass Track (Full Unclipped Row Width!)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(TafsirEdition.selectableEditions) { ed in
                                    let selected = (activeEdition == ed)
                                    Button {
                                        QuranHaptics.selection()
                                        withAnimation(QuranLiquidSpring.islandMorph) {
                                            activeEdition = ed
                                        }
                                        store.selectedTafsirEdition = ed
                                        loadActiveTafsir(force: false)
                                    } label: {
                                        HStack(spacing: 4) {
                                            Text(ed.shortTitle(for: lang))
                                                .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                                .fixedSize(horizontal: true, vertical: false)
                                            Text(ed.languageBadge)
                                                .font(.system(size: 9.5, weight: .bold))
                                                .opacity(selected ? 0.84 : 0.55)
                                                .fixedSize(horizontal: true, vertical: false)
                                        }
                                        .foregroundStyle(selected ? t.primaryButtonLabel : t.secondaryInk)
                                        .padding(.horizontal, 12)
                                        .frame(height: 32)
                                        .background {
                                            if selected {
                                                Capsule(style: .continuous)
                                                    .fill(t.accent)
                                                    .matchedGeometryEffect(id: "inSurahTafsirEditionPill", in: tafsirStudyNamespace)
                                            } else {
                                                Capsule(style: .continuous)
                                                    .fill(t.insetSurface)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 2)
                        }

                        // Verse Wheel Trigger + Prev/Next Orbs + Font Size Controls
                        HStack(spacing: 7) {
                            Button {
                                guard surah.ayahCount > 1 else { return }
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.islandMorph) {
                                    showInlineWheelPicker.toggle()
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Text("\(L.verse(lang)) \(clampedAyahNumber) / \(surah.ayahCount)")
                                        .font(.system(size: 12, weight: .bold).monospacedDigit())
                                        .lineLimit(1)
                                        .contentTransition(.numericText())
                                    if surah.ayahCount > 1 {
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 9, weight: .bold))
                                            .rotationEffect(.degrees(showInlineWheelPicker ? 180 : 0))
                                    }
                                }
                                .foregroundStyle(t.primaryInk)
                                .padding(.horizontal, 12)
                                .frame(height: 32)
                                .background(showInlineWheelPicker ? t.accent.opacity(0.16) : t.insetSurface, in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)

                            Button {
                                stepVerse(by: -1, proxy: proxy)
                            } label: {
                                QuranRoundedIcon(glyph: .chevronLeft, size: 11.5, strokeWidth: 2.0)
                                    .foregroundStyle(clampedAyahNumber > 1 ? t.primaryInk : t.secondaryInk.opacity(0.32))
                                    .frame(width: 32, height: 32)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(clampedAyahNumber <= 1)

                            Button {
                                stepVerse(by: 1, proxy: proxy)
                            } label: {
                                QuranRoundedIcon(glyph: .chevronRight, size: 11.5, strokeWidth: 2.0)
                                    .foregroundStyle(clampedAyahNumber < surah.ayahCount ? t.primaryInk : t.secondaryInk.opacity(0.32))
                                    .frame(width: 32, height: 32)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(clampedAyahNumber >= surah.ayahCount)

                            Spacer(minLength: 4)

                            HStack(spacing: 4) {
                                Button {
                                    QuranHaptics.light()
                                    store.tafsirFontSize = max(13.0, store.tafsirFontSize - 1.0)
                                } label: {
                                    Text("A−")
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)
                                        .frame(width: 32, height: 32)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    QuranHaptics.light()
                                    store.tafsirFontSize = min(22.0, store.tafsirFontSize + 1.0)
                                } label: {
                                    Text("A+")
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)
                                        .frame(width: 32, height: 32)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        // Instant Horizontal Quick-Verse Scroller Strip (1-tap jump to adjacent verses without opening wheel!)
                        if surah.ayahCount > 1 && !showInlineWheelPicker {
                            ScrollViewReader { chipProxy in
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 5) {
                                        ForEach(1...surah.ayahCount, id: \.self) { vNum in
                                            let active = (vNum == clampedAyahNumber)
                                            Button {
                                                QuranHaptics.selection()
                                                withAnimation(QuranLiquidSpring.morph) {
                                                    activeAyahNumber = vNum
                                                }
                                            } label: {
                                                Text("\(vNum)")
                                                    .font(.system(size: 11.5, weight: active ? .bold : .medium).monospacedDigit())
                                                    .foregroundStyle(active ? t.primaryButtonLabel : t.secondaryInk)
                                                    .frame(minWidth: 30)
                                                    .padding(.horizontal, 6)
                                                    .frame(height: 26)
                                                    .background(
                                                        active ? t.accent : t.insetSurface.opacity(0.75),
                                                        in: Capsule(style: .continuous)
                                                    )
                                            }
                                            .buttonStyle(.plain)
                                            .id("tafsir-chip-\(vNum)")
                                        }
                                    }
                                    .padding(.vertical, 2)
                                }
                                .onAppear {
                                    chipProxy.scrollTo("tafsir-chip-\(clampedAyahNumber)", anchor: .center)
                                }
                                .onChange(of: clampedAyahNumber) { _, nextNum in
                                    withAnimation(QuranLiquidSpring.morph) {
                                        chipProxy.scrollTo("tafsir-chip-\(nextNum)", anchor: .center)
                                    }
                                }
                            }
                        }

                        if showInlineWheelPicker && surah.ayahCount > 1 {
                            Picker(L.verse(lang), selection: $activeAyahNumber) {
                                ForEach(1...surah.ayahCount, id: \.self) { vNum in
                                    Text("\(surahTitle) · \(L.verse(lang)) \(vNum)")
                                        .font(.system(size: 14, weight: .semibold).monospacedDigit())
                                        .lineLimit(1)
                                        .tag(vNum)
                                }
                            }
                            .pickerStyle(.wheel)
                            .frame(maxWidth: .infinity)
                            .frame(height: 132)
                            .clipped()
                            .background(t.insetSurface.opacity(0.65), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .transition(QuranTransition.glassExpandTop)
                        }
                    }
                    .padding(16)
                    .quranEditorialSurface(cornerRadius: 22)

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

                    // 4. Bottom Seamless Verse-to-Verse & Surah Continuation Bar
                    HStack(spacing: 10) {
                        if clampedAyahNumber > 1 {
                            Button {
                                stepVerse(by: -1, proxy: proxy)
                            } label: {
                                HStack(spacing: 6) {
                                    QuranRoundedIcon(glyph: .chevronLeft, size: 11.5, strokeWidth: 2.0)
                                    Text("\(L.verse(lang)) \(clampedAyahNumber - 1)")
                                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                }
                                .foregroundStyle(t.primaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .quranEditorialSurface(cornerRadius: 999)
                            }
                            .buttonStyle(.plain)
                        } else if surah.number > 1 {
                            Button {
                                QuranHaptics.selection()
                                onOpenSurah(surah.number - 1)
                            } label: {
                                HStack(spacing: 6) {
                                    QuranRoundedIcon(glyph: .chevronLeft, size: 11.5, strokeWidth: 2.0)
                                    Text("QS. \(surah.number - 1)")
                                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                }
                                .foregroundStyle(t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .quranEditorialSurface(cornerRadius: 999)
                            }
                            .buttonStyle(.plain)
                        }

                        if clampedAyahNumber < surah.ayahCount {
                            Button {
                                stepVerse(by: 1, proxy: proxy)
                            } label: {
                                HStack(spacing: 6) {
                                    Text("\(L.verse(lang)) \(clampedAyahNumber + 1)")
                                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                    QuranRoundedIcon(glyph: .chevronRight, size: 11.5, strokeWidth: 2.0)
                                }
                                .foregroundStyle(t.accent)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(t.accent.opacity(0.14), in: Capsule(style: .continuous))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(t.accent.opacity(0.28), lineWidth: 0.8)
                                )
                            }
                            .buttonStyle(.plain)
                        } else if surah.number < 114 {
                            Button {
                                QuranHaptics.selection()
                                onOpenSurah(surah.number + 1)
                            } label: {
                                HStack(spacing: 6) {
                                    Text("QS. \(surah.number + 1)")
                                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                    QuranRoundedIcon(glyph: .chevronRight, size: 11.5, strokeWidth: 2.0)
                                }
                                .foregroundStyle(t.accent)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(t.accent.opacity(0.14), in: Capsule(style: .continuous))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(t.accent.opacity(0.28), lineWidth: 0.8)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Color.clear.frame(height: audio.hasActiveTrack ? 168 : 112)
                }
                .padding(.horizontal, 16)
                .quranAdaptiveCanvasColumn()
            }
            .quranStatusBarScrollBlur()
            .modifier(ReaderDockScrollCondenseModifier(isCondensed: $isCondensedDock))
            .onAppear {
                if !didSeedEdition {
                    didSeedEdition = true
                    activeEdition = store.selectedTafsirEdition.resolved(for: store.language)
                }
                syncPageAndJuz()
                loadActiveTafsir(force: false)
            }
            .onChange(of: activeAyahNumber) { _, _ in
                syncPageAndJuz()
                loadActiveTafsir(force: false)
            }
            .onChange(of: surah.number) { _, _ in
                syncPageAndJuz()
                loadActiveTafsir(force: false)
            }
        }
    }

    private func stepVerse(by delta: Int, proxy: ScrollViewProxy) {
        let target = min(max(1, clampedAyahNumber + delta), surah.ayahCount)
        guard target != clampedAyahNumber else { return }
        QuranHaptics.selection()
        withAnimation(QuranLiquidSpring.morph) {
            activeAyahNumber = target
            proxy.scrollTo("tafsir-study-top", anchor: .top)
        }
    }

    private func syncPageAndJuz() {
        if let ayah = currentAyah {
            visiblePageNumber = ayah.page
            visibleJuzNumber = ayah.juz
        }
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
