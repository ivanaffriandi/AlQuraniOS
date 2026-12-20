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
    @StateObject private var dragHighlight = ReaderDragHighlightController()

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
                            dragHighlight: dragHighlight,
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
                            dragHighlight: dragHighlight,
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
                            visiblePageNumber: $visiblePageNumber,
                            visibleJuzNumber: $visibleJuzNumber,
                            visibleAyahNumber: $visibleAyahNumber,
                            dragHighlight: dragHighlight,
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

            // Bottom Floating Bar (Page·Juz pillbar in ALL modes; Translation button in Mushaf only!)
            if !showMushafTranslation {
                VStack(spacing: 8) {
                    Spacer()

                    if let range = dragHighlight.selectedRange, let surah {
                        FloatingHighlightPaletteBar(
                            surahNumber: surah.number,
                            range: range,
                            language: lang,
                            onPickColor: { color in
                                store.setHighlightRange(surah: surah.number, range: range, color: color)
                                withAnimation(QuranLiquidSpring.morph) {
                                    dragHighlight.clearSelection()
                                }
                            },
                            onQuoteRange: {
                                let lo = range.lowerBound
                                let hi = range.upperBound
                                withAnimation(QuranLiquidSpring.morph) {
                                    dragHighlight.clearSelection()
                                }
                                store.startNoteWithQuoteRange(surah: surah, startAyah: lo, endAyah: hi)
                            },
                            onDismiss: {
                                withAnimation(QuranLiquidSpring.morph) {
                                    dragHighlight.clearSelection()
                                }
                            }
                        )
                        .padding(.horizontal, 16)
                        .transition(QuranTransition.glassFloatBottom)
                    }

                    if showChrome {
                        if audio.hasActiveTrack {
                            if store.audioWordSyncEnabled,
                               let sNum = audio.currentSurahNumber,
                               let aNum = audio.currentAyahNumber,
                               let aObj = repository.ayah(surah: sNum, ayah: aNum),
                               (displayMode == .mushafPage || !store.showTranslation || !store.showArabic) {
                                QuranLiveWordGlossBar(
                                    surahNumber: sNum,
                                    ayah: aObj,
                                    activeWordPosition: audio.activeWordPosition,
                                    language: lang
                                )
                                .padding(.horizontal, 18)
                                .transition(QuranTransition.glassFloatBottom)
                            }

                            MiniAudioPlayerBar()
                                .padding(.horizontal, 18)
                                .transition(QuranTransition.glassFloatBottom)
                        }

                        readerBottomBar(
                            lang: lang,
                            tokens: t,
                            showTranslationButton: displayMode == .mushafPage && store.showArabic
                        )
                        .padding(.horizontal, 18)
                        .transition(QuranTransition.glassFloatBottom)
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
                .animation(QuranLiquidSpring.morph, value: dragHighlight.selectedRange)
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
            syncLiveReaderSpot()
        }
        .onDisappear {
            lastReadCommitTask?.cancel()
            store.activeReaderLiveSpot = nil
            // If the reader stayed open meaningfully (>= 2.0s), persist the exact verse currently in view
            if Date().timeIntervalSince(readerOpenedAt) >= 2.0 {
                commitCurrentReadingSpotImmediately()
            }
        }
        .onChange(of: route) { _, nextRoute in
            dragHighlight.clearSelection()
            activeTajwidInfo = nil
            if let preferred = nextRoute.preferredMode {
                displayMode = preferred
            }
            if nextRoute.surahNumber != currentSurahNumber {
                surahSlideForward = (nextRoute.surahNumber > currentSurahNumber)
                currentSurahNumber = nextRoute.surahNumber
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
                pendingJumpAyahNumber = visibleAyahNumber
            }
            syncLiveReaderSpot()
        }
        .onChange(of: visibleAyahNumber) { _, nextAyah in
            syncLiveReaderSpot()
            guard Date().timeIntervalSince(readerOpenedAt) >= 0.95 else { return }
            scheduleDebouncedReadCommit(ayahNumber: nextAyah)
        }
        .onChange(of: visiblePageNumber) { _, nextPage in
            syncLiveReaderSpot()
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
        dragHighlight.clearSelection()
        readerOpenedAt = Date()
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

    private func readerBottomBar(lang: AppLanguage, tokens t: QuranThemeTokens, showTranslationButton: Bool) -> some View {
        HStack(spacing: 10) {
            if !showTranslationButton {
                Spacer(minLength: 0)
            }

            Button {
                QuranHaptics.selection()
                syncLiveReaderSpot()
                store.showQuickJumpSheet = true
            } label: {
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
                .padding(.horizontal, 16)
                .frame(height: 44)
                .contentShape(Capsule(style: .continuous))
                .quranGlassCapsule(interactive: true)
            }
            .buttonStyle(.plain)

            Spacer(minLength: 0)

            if showTranslationButton {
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
    @Binding var visiblePageNumber: Int
    @Binding var visibleJuzNumber: Int
    @Binding var visibleAyahNumber: Int
    @ObservedObject var dragHighlight: ReaderDragHighlightController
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
                                        activeHighlightColor: t.accent.opacity(0.14),
                                        lineSpacing: effectiveSpacing,
                                        activeAyahNumber: activeAyahInSurah,
                                        bookmarkedAyahNumbers: bookmarkedNumbersInSurah,
                                        verseHighlightColors: highlightMap,
                                        isDark: isDark,
                                        showTajwid: store.showTajwid,
                                        activeWordPosition: store.audioWordSyncEnabled ? audio.activeWordPosition : nil,
                                        activeWordHighlight: t.accent.opacity(isDark ? 0.30 : 0.22),
                                        onSelectAyah: onSelectAyah,
                                        onSelectTajwid: onSelectTajwid
                                    )
                                    .onAppear {
                                        visiblePageNumber = group.page
                                        visibleJuzNumber = group.juz
                                        if let first = group.ayahs.first {
                                            visibleAyahNumber = first.number
                                        }
                                    }
                                    .onGeometryChange(for: CGRect.self) { proxy in
                                        proxy.frame(in: .global)
                                    } action: { rect in
                                        dragHighlight.registerPageGroup(page: group.page, rect: rect, ayahNumbers: group.ayahs.map(\.number))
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
                                let isDragSelected = dragHighlight.selectedRange?.contains(ayah.number) == true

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
                                    activeWordPosition: (isAudioActive && store.audioWordSyncEnabled) ? audio.activeWordPosition : nil,
                                    isDragSelected: isDragSelected,
                                    isDark: isDark,
                                    entry: entry,
                                    isLastRead: isLastRead,
                                    effectiveArabicLineSpacing: effectiveSpacing,
                                    onTapWord: { pos in audio.seekToWord(position: pos) },
                                    onSelectAyah: { onSelectAyah(ayah) },
                                    onSelectTajwid: { rule, snippet in onSelectTajwid(ayah, rule, snippet) }
                                )
                                .id(ayah.number)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if dragHighlight.selectedRange != nil {
                                        withAnimation(QuranLiquidSpring.morph) {
                                            dragHighlight.clearSelection()
                                        }
                                    } else {
                                        onSelectAyah(ayah)
                                    }
                                }
                                .onGeometryChange(for: CGRect.self) { proxy in
                                    proxy.frame(in: .global)
                                } action: { rect in
                                    dragHighlight.registerAyah(ayah.number, rect: rect)
                                }
                                .onAppear {
                                    visibleAyahNumber = ayah.number
                                    visiblePageNumber = ayah.page
                                    visibleJuzNumber = ayah.juz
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
                .frame(maxWidth: .infinity)
                .containerRelativeFrame(.horizontal)
                .background(ReaderScrollHoldDragInstaller(controller: dragHighlight))
            }
            .quranStatusBarScrollBlur(extraHeight: 22)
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
    @ObservedObject var dragHighlight: ReaderDragHighlightController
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

                                let dragWash = Color(red: 0.92, green: 0.72, blue: 0.24).opacity(isDark ? 0.28 : 0.22)
                                let mergedHighlightMap: [Int: Color] = {
                                    guard let sel = dragHighlight.selectedRange else { return highlightMap }
                                    var next = highlightMap
                                    for a in group.ayahs where sel.contains(a.number) {
                                        next[a.number] = dragWash
                                    }
                                    return next
                                }()

                                QuranContinuousArabicFlow(
                                    surahNumber: surah.number,
                                    ayahs: group.ayahs,
                                    font: store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize),
                                    markerFont: store.arabicFontChoice.swiftUIFont(size: max(19, store.arabicFontSize - 3)),
                                    textColor: t.primaryInk,
                                    markerColor: t.softGold,
                                    bookmarkColor: t.accent,
                                    activeHighlightColor: t.accent.opacity(0.14),
                                    lineSpacing: effectiveSpacing,
                                    activeAyahNumber: activeAyahInSurah,
                                    bookmarkedAyahNumbers: bookmarkedNumbersInSurah,
                                    verseHighlightColors: mergedHighlightMap,
                                    isDark: isDark,
                                    showTajwid: store.showTajwid,
                                    activeWordPosition: store.audioWordSyncEnabled ? audio.activeWordPosition : nil,
                                    activeWordHighlight: t.accent.opacity(isDark ? 0.30 : 0.22),
                                    onSelectAyah: onSelectAyah,
                                    onSelectTajwid: onSelectTajwid
                                )
                                .onGeometryChange(for: CGRect.self) { proxy in
                                    proxy.frame(in: .global)
                                } action: { rect in
                                    dragHighlight.registerPageGroup(page: group.page, rect: rect, ayahNumbers: group.ayahs.map(\.number))
                                }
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
                        .padding(.bottom, audio.hasActiveTrack ? 116 : 68)
                }
                .frame(maxWidth: .infinity)
                .containerRelativeFrame(.horizontal)
                .background(ReaderScrollHoldDragInstaller(controller: dragHighlight))
            }
            .background {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onTapCanvas)
            }
            .quranStatusBarScrollBlur(extraHeight: 22)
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
    @ObservedObject var dragHighlight: ReaderDragHighlightController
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

                                let dragWash = Color(red: 0.92, green: 0.72, blue: 0.24).opacity(isDark ? 0.28 : 0.22)
                                let mergedHighlightMap: [Int: Color] = {
                                    guard let sel = dragHighlight.selectedRange else { return highlightMap }
                                    var next = highlightMap
                                    for a in group.ayahs where sel.contains(a.number) {
                                        next[a.number] = dragWash
                                    }
                                    return next
                                }()

                                QuranContinuousTranslationFlow(
                                    surahNumber: surah.number,
                                    ayahs: group.ayahs,
                                    language: lang,
                                    fontSize: max(16.0, store.translationFontSize + 1.5),
                                    textColor: t.primaryInk.opacity(0.94),
                                    markerColor: t.softGold,
                                    bookmarkColor: t.accent,
                                    activeHighlightColor: t.accent.opacity(0.14),
                                    activeAyahNumber: activeAyahInSurah,
                                    activeWordPosition: store.audioWordSyncEnabled ? audio.activeWordPosition : nil,
                                    isDark: isDark,
                                    bookmarkedAyahNumbers: bookmarkedNumbersInSurah,
                                    verseHighlightColors: mergedHighlightMap,
                                    onSelectAyah: onSelectAyah
                                )
                                .onGeometryChange(for: CGRect.self) { proxy in
                                    proxy.frame(in: .global)
                                } action: { rect in
                                    dragHighlight.registerPageGroup(page: group.page, rect: rect, ayahNumbers: group.ayahs.map(\.number))
                                }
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
                    .padding(.bottom, audio.hasActiveTrack ? 116 : 68)
                }
                .frame(maxWidth: .infinity)
                .containerRelativeFrame(.horizontal)
                .background(ReaderScrollHoldDragInstaller(controller: dragHighlight))
            }
            .background {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onTapCanvas)
            }
            .quranStatusBarScrollBlur(extraHeight: 22)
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
    @ObservedObject private var wbwService = QuranWordByWordService.shared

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
    var activeWordPosition: Int? = nil
    var isDragSelected: Bool = false
    let isDark: Bool
    let entry: QuranBookmark?
    let isLastRead: Bool
    let effectiveArabicLineSpacing: CGFloat
    var onTapWord: ((Int) -> Void)? = nil
    let onSelectAyah: () -> Void
    let onSelectTajwid: (TajwidRule, String) -> Void

    var body: some View {
        let t = theme.tokens
        let highlight = entry?.highlight ?? .none
        let isBookmarked = entry?.isBookmarked == true
        let hasNote = entry?.hasNote == true
        let rowBG: Color = {
            if isDragSelected { return Color(red: 0.92, green: 0.72, blue: 0.24).opacity(isDark ? 0.28 : 0.22) }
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
                        activeWordPosition: isAudioActive ? activeWordPosition : nil,
                        onTapWord: isAudioActive ? onTapWord : nil,
                        onSelectAyah: onSelectAyah,
                        onSelectTajwid: onSelectTajwid
                    )
                } else {
                    // Physically RIGHT-aligned Arabic with interactive Tajwid colors + Live Word Sync karaoke!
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
                        activeWordPosition: isAudioActive ? activeWordPosition : nil,
                        activeWordHighlight: t.accent.opacity(isDark ? 0.30 : 0.21),
                        onSelectAyah: onSelectAyah,
                        onSelectTajwid: onSelectTajwid
                    )
                }
            }

            if isAudioActive && !showWordByWord, let activeWordPosition {
                QuranLiveWordGlossBar(
                    surahNumber: surahNumber,
                    ayah: ayah,
                    activeWordPosition: activeWordPosition,
                    language: language
                )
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
                        if isAudioActive, let activeWordPosition {
                            let _ = wbwService.revision
                            let words = wbwService.words(surah: surahNumber, ayah: ayah, language: language)
                            let karaokeTrans = QuranWordSyncEngine.alignedTranslationAttributedString(
                                fullTranslation: ayah.translation(for: language),
                                words: words,
                                activeWordPosition: activeWordPosition,
                                primaryInk: t.primaryInk,
                                secondaryInk: t.secondaryInk,
                                accent: t.accent,
                                isDark: isDark,
                                fontSize: showArabic ? translationFontSize : max(15.5, translationFontSize + 1.0),
                                isArabicHidden: !showArabic
                            )
                            Text(karaokeTrans)
                                .lineSpacing(showArabic ? 4.2 : 5.6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            Text(ayah.translation(for: language))
                                .font(.system(size: showArabic ? translationFontSize : max(15.5, translationFontSize + 1.0)))
                                .foregroundStyle(showArabic ? t.secondaryInk : t.primaryInk.opacity(0.93))
                                .lineSpacing(showArabic ? 4.2 : 5.6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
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
        .animation(QuranLiquidSpring.morph, value: isDragSelected)
    }
}

// MARK: - Direct Hold-and-Drag Verse Block Highlight Controller, Gesture & Palette Bar

@MainActor
final class ReaderDragHighlightController: ObservableObject {
    @Published var selectedRange: ClosedRange<Int>? = nil
    @Published var isDraggingSelection: Bool = false

    private var ayahFrames: [Int: CGRect] = [:]
    private var pageGroupFrames: [Int: (rect: CGRect, ayahNumbers: [Int])] = [:]
    private var anchorAyah: Int? = nil

    func registerAyah(_ ayahNumber: Int, rect: CGRect) {
        ayahFrames[ayahNumber] = rect
    }

    func registerPageGroup(page: Int, rect: CGRect, ayahNumbers: [Int]) {
        guard !ayahNumbers.isEmpty else { return }
        pageGroupFrames[page] = (rect, ayahNumbers)
    }

    func clearSelection() {
        anchorAyah = nil
        isDraggingSelection = false
        selectedRange = nil
    }

    func beginDrag(at globalPoint: CGPoint) {
        guard let hit = ayahAt(globalPoint: globalPoint) else { return }
        anchorAyah = hit
        isDraggingSelection = true
        selectedRange = hit...hit
        QuranHaptics.selection()
    }

    func updateDrag(at globalPoint: CGPoint) {
        guard isDraggingSelection,
              let anchor = anchorAyah,
              let hit = ayahAt(globalPoint: globalPoint) else { return }
        let lo = min(anchor, hit)
        let hi = max(anchor, hit)
        let nextRange = lo...hi
        if selectedRange != nextRange {
            selectedRange = nextRange
            QuranHaptics.selection()
        }
    }

    func endDrag() {
        isDraggingSelection = false
    }

    func ayahAt(globalPoint: CGPoint) -> Int? {
        // 1. Exact row hit test (for Ayah List mode)
        if !ayahFrames.isEmpty {
            if let exact = ayahFrames.first(where: { $0.value.minY <= globalPoint.y && globalPoint.y <= $0.value.maxY }) {
                return exact.key
            }
            if let nearest = ayahFrames.min(by: {
                let d0 = min(abs($0.value.minY - globalPoint.y), abs($0.value.maxY - globalPoint.y))
                let d1 = min(abs($1.value.minY - globalPoint.y), abs($1.value.maxY - globalPoint.y))
                return d0 < d1
            }) {
                let dist = min(abs(nearest.value.minY - globalPoint.y), abs(nearest.value.maxY - globalPoint.y))
                if dist <= 28 {
                    return nearest.key
                }
            }
        }

        // 2. Proportional line mapping inside Mushaf / Full-Translation page group blocks
        if !pageGroupFrames.isEmpty {
            if let match = pageGroupFrames.values.first(where: { $0.rect.minY <= globalPoint.y && globalPoint.y <= $0.rect.maxY }) {
                let frac = min(0.999, max(0.0, (globalPoint.y - match.rect.minY) / max(1.0, match.rect.height)))
                let idx = min(match.ayahNumbers.count - 1, max(0, Int(frac * Double(match.ayahNumbers.count))))
                return match.ayahNumbers[idx]
            }
        }
        return nil
    }
}

private struct ReaderScrollHoldDragInstaller: UIViewRepresentable {
    @ObservedObject var controller: ReaderDragHighlightController

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeUIView(context: Context) -> InstallerView {
        let v = InstallerView()
        v.coordinator = context.coordinator
        v.backgroundColor = .clear
        v.isUserInteractionEnabled = false
        return v
    }

    func updateUIView(_ uiView: InstallerView, context: Context) {
        context.coordinator.controller = controller
        uiView.coordinator = context.coordinator
        uiView.attachIfNeeded()
    }

    final class InstallerView: UIView {
        weak var coordinator: Coordinator?

        override func didMoveToSuperview() {
            super.didMoveToSuperview()
            attachIfNeeded()
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            attachIfNeeded()
        }

        func attachIfNeeded() {
            var cur = superview
            while let view = cur {
                if let sv = view as? UIScrollView {
                    coordinator?.attach(to: sv)
                    return
                }
                cur = view.superview
            }
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        weak var controller: ReaderDragHighlightController?
        private weak var attachedScrollView: UIScrollView?
        private var holdRecognizer: UILongPressGestureRecognizer?

        init(controller: ReaderDragHighlightController) {
            self.controller = controller
        }

        func attach(to scrollView: UIScrollView) {
            guard attachedScrollView !== scrollView else { return }
            if let old = holdRecognizer, let oldSV = attachedScrollView {
                oldSV.removeGestureRecognizer(old)
            }
            let gr = UILongPressGestureRecognizer(target: self, action: #selector(handleHoldDrag(_:)))
            gr.minimumPressDuration = 0.32
            gr.allowableMovement = 14
            gr.delaysTouchesBegan = false
            gr.cancelsTouchesInView = false
            gr.delegate = self
            scrollView.addGestureRecognizer(gr)
            attachedScrollView = scrollView
            holdRecognizer = gr
        }

        @objc private func handleHoldDrag(_ gr: UILongPressGestureRecognizer) {
            guard let window = gr.view?.window else { return }
            let globalPt = gr.location(in: window)
            Task { @MainActor [weak self] in
                guard let controller = self?.controller else { return }
                switch gr.state {
                case .began:
                    controller.beginDrag(at: globalPt)
                    self?.attachedScrollView?.panGestureRecognizer.isEnabled = false
                case .changed:
                    controller.updateDrag(at: globalPt)
                case .ended, .cancelled, .failed:
                    self?.attachedScrollView?.panGestureRecognizer.isEnabled = true
                    controller.endDrag()
                default:
                    break
                }
            }
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            if otherGestureRecognizer is UIPanGestureRecognizer {
                return false
            }
            return true
        }
    }
}

private struct FloatingHighlightPaletteBar: View {
    @Environment(\.quranTheme) private var theme
    let surahNumber: Int
    let range: ClosedRange<Int>
    let language: AppLanguage
    let onPickColor: (VerseHighlightColor) -> Void
    let onQuoteRange: () -> Void
    let onDismiss: () -> Void

    private var spanLabel: String {
        if range.lowerBound == range.upperBound {
            return "\(surahNumber):\(range.lowerBound)"
        }
        return "\(surahNumber):\(range.lowerBound)–\(range.upperBound)"
    }

    var body: some View {
        let t = theme.tokens
        let paletteColors: [VerseHighlightColor] = [.amber, .sage, .sky, .rose, .lavender]

        HStack(spacing: 8) {
            Text(spanLabel)
                .font(.system(size: 12, weight: .bold).monospacedDigit())
                .foregroundStyle(t.primaryInk)
                .padding(.horizontal, 9)
                .frame(height: 26)
                .background(t.insetSurface, in: Capsule())

            HStack(spacing: 7) {
                ForEach(paletteColors) { color in
                    Button {
                        onPickColor(color)
                    } label: {
                        Circle()
                            .fill(color.swatchColor)
                            .frame(width: 24, height: 24)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.45), lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(color.title(for: language))
                }

                Button {
                    onPickColor(.none)
                } label: {
                    Image(systemName: "nosign")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 24, height: 24)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(.plain)
            }

            Divider().frame(height: 18).overlay(t.hairline)

            Button(action: onQuoteRange) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(t.accent)
                    .frame(width: 30, height: 30)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(t.secondaryInk)
                    .frame(width: 26, height: 26)
                    .background(t.insetSurface, in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .quranGlassCapsule(interactive: false)
    }
}

// MARK: - Live Synchronized Word-by-Word Arabic & Meaning Glass Bar

struct QuranLiveWordGlossBar: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @ObservedObject private var wbwService = QuranWordByWordService.shared

    let surahNumber: Int
    let ayah: Ayah
    let activeWordPosition: Int?
    let language: AppLanguage

    var body: some View {
        let t = theme.tokens
        let _ = wbwService.revision
        let words = wbwService.words(surah: surahNumber, ayah: ayah, language: language)
        let idx = max(0, min(words.count - 1, (activeWordPosition ?? 1) - 1))
        let current = words.isEmpty ? nil : words[idx]
        let progress = words.isEmpty ? 0.0 : Double(idx + 1) / Double(words.count)

        if let current {
            HStack(spacing: 11) {
                Text(current.arabic)
                    .font(store.arabicFontChoice.swiftUIFont(size: 20))
                    .foregroundStyle(t.accent)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .environment(\.layoutDirection, .rightToLeft)
                    .id("wbw-ar-\(ayah.globalNumber)-\(current.position)")
                    .transition(.blurReplace)

                VStack(alignment: .leading, spacing: 2) {
                    if !current.translation.isEmpty {
                        Text(current.translation)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                            .id("wbw-tr-\(ayah.globalNumber)-\(current.position)")
                            .transition(.opacity)
                    } else if !current.transliteration.isEmpty {
                        Text(current.transliteration)
                            .font(.system(size: 12, weight: .medium))
                            .italic()
                            .foregroundStyle(t.primaryInk.opacity(0.9))
                            .lineLimit(1)
                    } else {
                        Text("\(language == .english ? "Word" : "Kata") \(current.position)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.primaryInk.opacity(0.10))
                            Capsule()
                                .fill(t.accent)
                                .frame(width: max(6, geo.size.width * progress))
                                .animation(.spring(duration: 0.22, bounce: 0.0), value: progress)
                        }
                    }
                    .frame(height: 2.5)
                }

                Text("\(idx + 1)/\(words.count)")
                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
                    .fixedSize()
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .quranGlassCapsule(interactive: false)
            .animation(.easeInOut(duration: 0.16), value: current.position)
        }
    }
}
