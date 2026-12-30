import SwiftUI
import Charts

struct QuranHomeView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranAudioRef) private var audioRef
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    @Namespace private var browseNamespace
    @Namespace private var filterNamespace
    @Namespace private var prayerPillNamespace
    @Namespace private var searchMorphNamespace
    @Namespace private var searchScopeNamespace
    @Namespace private var searchJumpModeNamespace

    private enum InlineSearchScope: String, CaseIterable, Identifiable {
        case all
        case surah
        case verses
        var id: String { rawValue }

        func title(for lang: AppLanguage) -> String {
            switch self {
            case .all: return L.scopeAll(lang)
            case .surah: return L.scopeSurah(lang)
            case .verses: return L.scopeVerses(lang)
            }
        }
    }

    @State private var browseMode: BrowseMode = .surah
    @State private var surahFilter: SurahFilter = .all
    @State private var pillVisualBrowseMode: BrowseMode = .surah
    @State private var pillVisualSurahFilter: SurahFilter = .all
    @State private var currentTimeZone: TimeZone = .current
    @State private var isPrayerSlimPill: Bool = false
    @State private var isHeroCardOffscreen: Bool = false
    @State private var isWidgetsSectionOffscreen: Bool = false
    @State private var morphScrollCeilingY: CGFloat = 290
    @State private var heroRestingRect: CGRect = .zero
    @State private var widgetRestingRects: [UUID: CGRect] = [:]
    @State private var liveScrollY: CGFloat = 0
    @State private var liveScrollVelocityY: CGFloat = 0
    @State private var pendingScrollToTopTick: Int = 0
    @State private var searchOrbRect: CGRect = .zero
    @State private var dailyTafsirTarget: TafsirSheetTarget? = nil
    @State private var isEditingWidgets: Bool = false
    @State private var draggingWidgetSlotID: UUID? = nil
    @State private var isDropSettling: Bool = false
    @State private var dropSettleTask: Task<Void, Never>? = nil
    @State private var dragLiveCenterInBento: CGPoint = .zero
    @State private var dragGrabOffsetFromCenter: CGSize = .zero
    @State private var lastWidgetSwapUptime: TimeInterval = 0
    @State private var jiggleInactivityTask: Task<Void, Never>? = nil
    @State private var widgetGridWidth: CGFloat = 354
    @State private var showEmptyCanvasAddWidgetPrompt: Bool = false
    @State private var emptyCanvasPromptTask: Task<Void, Never>? = nil

    // Inline Expanding Native Liquid Glass Smart Search & Verse Jump State (Unified Quick Jump + Search!)
    @State private var isSearchExpanded: Bool = false
    @State private var searchQuery: String = ""
    @State private var searchScope: InlineSearchScope = .all
    @State private var pillVisualSearchScope: InlineSearchScope = .all
    @State private var matchingSurahs: [Surah] = []
    @State private var ayahHits: [QuranSearchHit] = []
    @State private var isSearching: Bool = false
    @State private var searchTask: Task<Void, Never>? = nil
    @State private var searchJumpMode: BrowseMode = .surah
    @State private var searchSelectedSurah: Int = 1
    @State private var searchSelectedAyah: Int = 1
    @State private var searchSelectedJuz: Int = 1
    @State private var showInlineSurahDropdown: Bool = false
    @State private var inlineSurahFilterText: String = ""
    @State private var expandedVersePickerSurahNumber: Int? = nil
    @State private var inlineMatchedAyahNumber: Int = 1
    @FocusState private var isSearchFieldFocused: Bool

    private var trimmedSearchQuery: String {
        searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var displayedSurahs: [Surah] {
        switch surahFilter {
        case .all: return repository.surahs
        case .makkiyah: return repository.makkiyahSurahs
        case .madaniyah: return repository.madaniyahSurahs
        case .sajdah: return repository.sajdahSurahs
        }
    }

    private func currentWidgetBentoPlan() -> HomeBentoWidgetFlowLayout.BentoPlan {
        let slots = store.homeWidgetSlots
        return HomeBentoWidgetFlowLayout.computePlan(
            slots: slots,
            showsTrailingAddTile: isEditingWidgets && HomeBentoWidgetFlowLayout.hasUnpairedTrailingSmallSlot(slots, containerWidth: max(240, widgetGridWidth)),
            containerWidth: max(240, widgetGridWidth),
            spacing: 12
        )
    }

    private static func smoothStep(_ edge0: CGFloat, _ edge1: CGFloat, _ x: CGFloat) -> CGFloat {
        let t = min(1.0, max(0.0, (x - edge0) / max(0.0001, edge1 - edge0)))
        return t * t * (3.0 - 2.0 * t)
    }

    /// C2-continuous quintic smootherstep (zero velocity AND zero acceleration discontinuity at both endpoints for liquid motion).
    private static func smootherStep(_ edge0: CGFloat, _ edge1: CGFloat, _ x: CGFloat) -> CGFloat {
        let t = min(1.0, max(0.0, (x - edge0) / max(0.0001, edge1 - edge0)))
        return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
    }

    /// Instant 1:1 finger-tracking launch blended with C2 zero-velocity cushioned arrival — eliminates sticky start lag AND keeps condensing cards clear below the header bar until compact!
    private static func liquidGlide(_ edge0: CGFloat, _ edge1: CGFloat, _ x: CGFloat, launchWeight: CGFloat = 0.58) -> CGFloat {
        let t = min(1.0, max(0.0, (x - edge0) / max(0.0001, edge1 - edge0)))
        let decel = 1.0 - (1.0 - t) * (1.0 - t)
        let quintic = t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
        return launchWeight * decel + (1.0 - launchWeight) * quintic
    }

    private static func cubicBezier(_ p0: CGFloat, _ p1: CGFloat, _ p2: CGFloat, _ p3: CGFloat, _ u: CGFloat) -> CGFloat {
        let inv = 1.0 - u
        let inv2 = inv * inv
        let u2 = u * u
        return inv2 * inv * p0 + 3.0 * inv2 * u * p1 + 3.0 * inv * u2 * p2 + u2 * u * p3
    }

    private var heroLiveRect: CGRect {
        guard heroRestingRect.width > 40 else { return .zero }
        return heroRestingRect.offsetBy(dx: 0, dy: -liveScrollY)
    }

    private func widgetLiveRect(for slotID: UUID) -> CGRect? {
        guard let resting = widgetRestingRects[slotID], resting.width > 40 else { return nil }
        return resting.offsetBy(dx: 0, dy: -liveScrollY)
    }

    private var heroMorphProgress: CGFloat {
        guard !isSearchExpanded,
              !isEditingWidgets,
              liveScrollY > 2.0 else { return 0.0 }
        let rect = heroLiveRect
        guard rect.width > 60, rect.height > 60 else { return 0.0 }
        // Anchor trigger strictly below heroRestingRect.minY so at rest (liveScrollY == 0) progress is GUARANTEED 0.0!
        let restTop = max(56.0, heroRestingRect.minY)
        let triggerY = restTop - 2.0
        let span = max(124.0, rect.height * 0.90)
        return min(1.0, max(0.0, (triggerY - rect.minY) / span))
    }

    private func widgetMorphTriggerY(for resting: CGRect) -> CGFloat {
        min(56.0, resting.minY - 6.0)
    }

    private func widgetMorphProgress(for slotID: UUID) -> CGFloat {
        guard !isSearchExpanded,
              !isEditingWidgets,
              liveScrollY > 6.0,
              let resting = widgetRestingRects[slotID],
              let rect = widgetLiveRect(for: slotID),
              rect.width > 50,
              rect.height > 50 else { return 0.0 }
        let triggerY = widgetMorphTriggerY(for: resting)
        guard rect.minY < triggerY else { return 0.0 }
        let span: CGFloat = 114.0
        return min(1.0, max(0.0, (triggerY - rect.minY) / span))
    }

    private var absorbedWidgetCount: Int {
        guard !isSearchExpanded, !isEditingWidgets else { return 0 }
        return store.homeWidgetSlots.reduce(0) { count, slot in
            count + (widgetMorphProgress(for: slot.id) >= 0.80 ? 1 : 0)
        }
    }

    private var maxWidgetMorphProgress: CGFloat {
        guard !isSearchExpanded, !isEditingWidgets else { return 0.0 }
        var best: CGFloat = 0.0
        for slot in store.homeWidgetSlots {
            best = max(best, widgetMorphProgress(for: slot.id))
        }
        return best
    }

    /// Subtle native iOS 26 / 27 Dynamic Island-calibrated liquid micro-pulse as glass condenses into the docked header orb.
    private var orbLandingSquish: CGSize {
        guard !isSearchExpanded, !isEditingWidgets else { return CGSize(width: 1.0, height: 1.0) }
        var wave: CGFloat = 0.0
        let hp = heroMorphProgress
        if hp > 0.78 && hp < 0.999 {
            let u = (hp - 0.78) / 0.219
            wave += sin(u * .pi) * 0.85
        }
        for slot in store.homeWidgetSlots {
            let p = widgetMorphProgress(for: slot.id)
            if p > 0.76 && p < 0.999 {
                let u = (p - 0.76) / 0.239
                let w = sin(u * .pi)
                if abs(w) > abs(wave) { wave = w }
            }
        }
        let sx = 1.0 + wave * 0.045
        let sy = 1.0 + wave * 0.045
        return CGSize(width: sx, height: sy)
    }

    private func openLastReadFromHeroAction() {
        QuranHaptics.soft()
        let last = store.lastRead
        let s = repository.surah(last?.surahNumber ?? 1)
        let totalAyahs = max(1, s?.ayahCount ?? 7)
        let targetAyahNum = last?.ayahNumber ?? 1
        if last != nil, targetAyahNum >= totalAyahs,
           let nextS = repository.nextSurah(after: s?.number ?? 1) {
            store.openSurah(nextS.number, ayah: 1, page: nextS.startPage)
        } else {
            store.openLastRead()
        }
    }

    var body: some View {
        let inRamadan = store.isHijriRamadan()
        let morphP = heroMorphProgress

        NavigationStack(path: $store.navigationPath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                // Main Read Feed stays permanently mounted so iOS 26/27 UITabBarController never detaches its bottom contentScrollView!
                ScrollViewReader { homeScrollProxy in
                    ScrollView(showsIndicators: false) {
                            VStack(spacing: 0) {
                                // True y=0 top clearance spacer (46pt floating Prayer pillbar + 18pt symmetric gap!)
                                Color.clear
                                    .frame(height: 68)
                                    .id("read-root-top")

                                VStack(alignment: .leading, spacing: 14) {
                                    if store.shouldShowRamadanStartReminder(),
                                       let ramadanInfo = store.upcomingRamadanStartInfo() {
                                        ramadanApproachingReminderBanner(info: ramadanInfo)
                                    }

                                    if inRamadan {
                                        ramadanAtmosphericStrip
                                    }

                                    lastReadHeroCard
                                        .opacity(morphP > 0.002 ? 0.0 : 1.0)
                                        .allowsHitTesting(morphP <= 0.002)
                                        .onGeometryChange(for: CGRect.self) { geo in
                                            geo.frame(in: .named("readScrollContentSpace"))
                                        } action: { nextRect in
                                            if nextRect.width > 40 && nextRect != heroRestingRect {
                                                heroRestingRect = nextRect
                                                recomputeMorphScrollCeiling()
                                            }
                                        }

                                    if !store.homeWidgetSlots.isEmpty || isEditingWidgets || showEmptyCanvasAddWidgetPrompt {
                                        iosWidgetStackGridSection
                                            .id("home-post-hero-anchor")
                                            .background {
                                                Color.clear
                                                    .contentShape(Rectangle())
                                                    .onTapGesture {
                                                        handleEmptyReadCanvasTap()
                                                    }
                                                    .onLongPressGesture(minimumDuration: 0.38) {
                                                        if store.homeWidgetSlots.isEmpty {
                                                            revealEmptyCanvasAddWidgetPrompt()
                                                        } else {
                                                            enterWidgetJiggleMode()
                                                        }
                                                    }
                                            }
                                    }

                                    browseAndFilterRow
                                        .padding(.top, 2)
                                        .id(store.homeWidgetSlots.isEmpty && !isEditingWidgets && !showEmptyCanvasAddWidgetPrompt ? "home-post-hero-anchor" : "home-browse-row")

                                    if browseMode == .surah {
                                        surahListSection
                                    } else {
                                        juzListSection
                                    }
                                }
                                .padding(.horizontal, 18)
                                .quranSmartBottomClearance(hasNavbar: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .quranAdaptiveCanvasColumn()
                            .frame(maxWidth: .infinity)
                            .coordinateSpace(name: "readScrollContentSpace")
                            .onGeometryChange(for: CGFloat.self) { geo in
                                min(geo.size.width, QuranDeviceMetrics.readableColumnMaxWidth) - 36
                            } action: { nextW in
                                if nextW > 180 && abs(nextW - widgetGridWidth) > 0.5 {
                                    widgetGridWidth = nextW
                                }
                            }
                        }
                        .onReceive(NotificationCenter.default.publisher(for: .quranActiveTabReselected)) { note in
                            guard (note.userInfo?["index"] as? Int) == 0,
                                  store.navigationPath.isEmpty else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.viscous) {
                                isPrayerSlimPill = false
                                isHeroCardOffscreen = false
                                showEmptyCanvasAddWidgetPrompt = false
                                homeScrollProxy.scrollTo("read-root-top", anchor: .top)
                            }
                        }
                        .onChange(of: pendingScrollToTopTick) { _, _ in
                            withAnimation(QuranLiquidSpring.viscous) {
                                isPrayerSlimPill = false
                                isHeroCardOffscreen = false
                                isWidgetsSectionOffscreen = false
                                homeScrollProxy.scrollTo("read-root-top", anchor: .top)
                            }
                        }
                        .onChange(of: store.homeWidgetSlots.count) { _, nextCount in
                            if nextCount == 0 {
                                widgetRestingRects.removeAll()
                            }
                            recomputeMorphScrollCeiling()
                        }
                        .onScrollPhaseChange { oldPhase, newPhase in
                            guard (oldPhase == .interacting || oldPhase == .decelerating),
                                  newPhase == .idle,
                                  !isSearchExpanded,
                                  !isEditingWidgets else { return }
                            let p = heroMorphProgress
                            if p > 0.004 && p < 0.996 {
                                withAnimation(.spring(duration: 0.32, bounce: 0.04)) {
                                    if p >= 0.42 {
                                        homeScrollProxy.scrollTo("home-post-hero-anchor", anchor: UnitPoint(x: 0.5, y: 0.08))
                                    } else {
                                        homeScrollProxy.scrollTo("read-root-top", anchor: .top)
                                    }
                                }
                                return
                            }

                            // Also settle any Home Widget row that stopped mid-morph so no widget ever parks half-morphed in mid-air!
                            for slot in store.homeWidgetSlots {
                                let wp = widgetMorphProgress(for: slot.id)
                                if wp > 0.004 && wp < 0.996 {
                                    let slotRestMinY = widgetRestingRects[slot.id]?.minY ?? 0
                                    let nextRowSlot = store.homeWidgetSlots.first { candidate in
                                        guard let candRect = widgetRestingRects[candidate.id] else { return false }
                                        return candRect.minY > slotRestMinY + 32.0
                                    }
                                    withAnimation(.spring(duration: 0.32, bounce: 0.04)) {
                                        if wp >= 0.42 {
                                            if let nextRowSlot {
                                                homeScrollProxy.scrollTo(nextRowSlot.id, anchor: UnitPoint(x: 0.5, y: 0.08))
                                            } else {
                                                homeScrollProxy.scrollTo("home-browse-row", anchor: UnitPoint(x: 0.5, y: 0.08))
                                            }
                                        } else {
                                            homeScrollProxy.scrollTo(slot.id, anchor: UnitPoint(x: 0.5, y: 0.095))
                                        }
                                    }
                                    break
                                }
                            }
                        }
                        .onScrollGeometryChange(for: CGFloat.self) { [morphScrollCeilingY] geo in
                            let rawY = geo.contentOffset.y + geo.contentInsets.top
                            let maxOffset = max(1, geo.contentSize.height - geo.containerSize.height)
                            let clamped = min(max(-72.0, rawY), maxOffset)
                            // Ultra-fine 0.05pt Retina sub-pixel tracking inside the active card/widget morph horizon for locked 120Hz fluidity; locked beyond morphScrollCeilingY so scrolling 114 Surahs causes ZERO root body re-evaluations!
                            if clamped <= morphScrollCeilingY {
                                return (clamped * 20.0).rounded() * 0.05
                            }
                            return morphScrollCeilingY + ((clamped - morphScrollCeilingY) / 160.0).rounded(.down) * 160.0
                        } action: { oldY, nextY in
                            let dy = nextY - oldY
                            if nextY <= morphScrollCeilingY || oldY <= morphScrollCeilingY {
                                liveScrollY = min(nextY, morphScrollCeilingY + 8.0)
                                liveScrollVelocityY = min(1.0, max(-1.0, (liveScrollVelocityY * 0.55) + (dy / 22.0) * 0.45))
                            }

                            let oldBand = Int((max(0, oldY) / 24.0).rounded(.down))
                            let nextBand = Int((max(0, nextY) / 24.0).rounded(.down))
                            let offscreen = (nextBand >= 11)
                            if isHeroCardOffscreen != offscreen {
                                isHeroCardOffscreen = offscreen
                            }
                            let widgetsOff = (nextY > morphScrollCeilingY + 24.0)
                            if isWidgetsSectionOffscreen != widgetsOff {
                                isWidgetsSectionOffscreen = widgetsOff
                            }
                            let delta = nextBand - oldBand
                            guard delta != 0 else { return }

                            if nextBand <= 1 {
                                if isPrayerSlimPill {
                                    withAnimation(QuranLiquidSpring.chromeSync) {
                                        isPrayerSlimPill = false
                                    }
                                }
                            } else if delta >= 1 && nextBand >= 2 && !isPrayerSlimPill {
                                withAnimation(QuranLiquidSpring.chromeSync) {
                                    isPrayerSlimPill = true
                                }
                            } else if delta <= -1 && isPrayerSlimPill {
                                withAnimation(QuranLiquidSpring.chromeSync) {
                                    isPrayerSlimPill = false
                                }
                            }
                        }
                        .quranStatusBarScrollBlur(syncsRootTabBar: true)
                        #if targetEnvironment(simulator)
                        .onReceive(NotificationCenter.default.publisher(for: .quranSimulatorSceneChanged)) { note in
                            if let scene = note.object as? String, !scene.hasSuffix("__04_home_scrolled_morph") {
                                homeScrollProxy.scrollTo("read-root-top", anchor: .top)
                                liveScrollY = 0
                                liveScrollVelocityY = 0
                                isHeroCardOffscreen = false
                                isWidgetsSectionOffscreen = false
                                isPrayerSlimPill = false
                            }
                        }
                        #endif
                }
                .opacity(isSearchExpanded ? 0 : 1)
                .allowsHitTesting(!isSearchExpanded)
                .accessibilityHidden(isSearchExpanded)

                if isSearchExpanded {
                    // Dedicated Inline Search Workspace layered cleanly without destroying the root Read ScrollView!
                    inlineSearchWorkspace
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .offset(y: 8)),
                                removal: AnyTransition(.blurReplace)
                            )
                        )
                        .zIndex(10)
                }

                // Sticky Floating Liquid Glass Header (Morphs seamlessly into Top Liquid Glass Search Bar!)
                headerBar
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .quranAdaptiveCanvasColumn()
                    .zIndex(20)

                // Continuous 120Hz Reversible Native iOS 26 / 27 Liquid Glass Morphing Vessels
                // Hero vessel (.zIndex(21)) becomes the docked orb; subsequent Home Widgets (.zIndex(19)) condense into crystal-clear 36pt Liquid Glass orbs and slip cleanly into the docked header orb (.zIndex(20)) without ever covering header controls!
                if !isSearchExpanded && !isEditingWidgets {
                    if morphP > 0.002 && morphP < 0.996 {
                        floatingHeroMorphVessel(progress: morphP)
                            .zIndex(21)
                    }

                    ForEach(store.homeWidgetSlots) { slot in
                        let wp = widgetMorphProgress(for: slot.id)
                        if wp > 0.002 && wp < 0.996 {
                            floatingWidgetMorphVessel(slot: slot, progress: wp)
                                .zIndex(19)
                        }
                    }
                }
            }
            .coordinateSpace(name: "readRootSpace")
            .quranRootTabBarVisibility()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HomeRoute.self) { route in
                QuranSharedHomeRouteDestination(route: route)
            }
            .onChange(of: store.navigationPath) { oldPath, newPath in
                if store.selectedTab == .read {
                    QuranTabBarAnimator.syncStoreSubscreenState(!newPath.isEmpty, animated: true)
                }
                if !oldPath.isEmpty && newPath.isEmpty {
                    store.consumeCrossTabReturnIfNeeded(from: .read)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
                currentTimeZone = .current
            }
            .onReceive(NotificationCenter.default.publisher(for: .quranActiveTabReselected)) { note in
                guard (note.userInfo?["index"] as? Int) == 0,
                      store.navigationPath.isEmpty,
                      isSearchExpanded else { return }
                QuranHaptics.selection()
                isSearchFieldFocused = false
                withAnimation(QuranLiquidSpring.islandMorph) {
                    isSearchExpanded = false
                    searchQuery = ""
                }
            }
            .onChange(of: searchQuery) { _, next in
                runDebouncedInlineSearch(next)
            }
            .onChange(of: store.language) { _, _ in
                if !trimmedSearchQuery.isEmpty {
                    runDebouncedInlineSearch(searchQuery)
                }
            }
            .onChange(of: store.pendingSmartSearchQuery) { _, pendingQ in
                guard let pendingQ else { return }
                store.pendingSmartSearchQuery = nil
                let cleaned = pendingQ.trimmingCharacters(in: .whitespacesAndNewlines)
                withAnimation(QuranLiquidSpring.islandMorph) {
                    isSearchExpanded = true
                    searchQuery = cleaned
                }
                if !cleaned.isEmpty {
                    runDebouncedInlineSearch(cleaned)
                } else {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                        isSearchFieldFocused = true
                    }
                }
            }
            .quranDrawer(item: $dailyTafsirTarget) { item in
                TafsirReaderSheet(surah: item.surah, initialAyahNumber: item.initialAyahNumber)
                    .environmentObject(repository)
                    .environmentObject(store)
                    .environmentObject(tafsir)
            }
            .onAppear {
                if let lr = store.lastRead, let s = repository.surah(lr.surahNumber) {
                    store.syncWidgetSharedDefaults(surahName: s.name, surahArabic: s.arabicName)
                } else {
                    store.syncWidgetSharedDefaults()
                }
                #if targetEnvironment(simulator)
                if let scene = ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"] ?? UserDefaults.standard.string(forKey: "alquran.simActiveScene"),
                   !scene.isEmpty {
                    applyHomeSimulatorScene(scene)
                }
                #endif
            }
            #if targetEnvironment(simulator)
            .onReceive(NotificationCenter.default.publisher(for: .quranSimulatorSceneChanged)) { note in
                if let scene = note.object as? String {
                    applyHomeSimulatorScene(scene)
                }
            }
            #endif
            .onChange(of: store.selectedTab) { _, tab in
                if tab != .read && isEditingWidgets {
                    jiggleInactivityTask?.cancel()
                    withAnimation(QuranLiquidSpring.morph) {
                        isEditingWidgets = false
                    }
                }
            }
            .onChange(of: store.showStackCustomizerSheet) { _, isOpen in
                if isOpen {
                    jiggleInactivityTask?.cancel()
                } else if isEditingWidgets {
                    scheduleJiggleAutoExit()
                }
            }
            .onChange(of: store.lastRead) { _, nextLR in
                if let nextLR, let s = repository.surah(nextLR.surahNumber) {
                    store.syncWidgetSharedDefaults(surahName: s.name, surahArabic: s.arabicName)
                }
            }
        }
    }

    // MARK: - Morphing Native Liquid Glass Header (Prayer Pill + Expanding Search Orb + Compass Orb)

    private var headerBar: some View {
        let t = theme.tokens
        let lang = store.language
        let orbSize: CGFloat = isPrayerSlimPill ? 36 : 40
        let iconSz: CGFloat = isPrayerSlimPill ? 14 : 15

        return topGlassMorphContainer {
            HStack(alignment: .center, spacing: 8) {
                if isSearchExpanded {
                    // Expanded Full-Width Native Liquid Glass Search Bar
                    HStack(spacing: 9) {
                        QuranRoundedIcon(glyph: .searchLens, size: 15, strokeWidth: 1.85)
                            .foregroundStyle(t.accent)
                            .matchedGeometryEffect(id: "searchLensGlyph", in: searchMorphNamespace)

                        TextField(L.searchPlaceholder(lang), text: $searchQuery)
                            .font(.system(size: 14.5))
                            .foregroundStyle(t.primaryInk)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .submitLabel(.search)
                            .focused($isSearchFieldFocused)
                            .onSubmit {
                                let q = trimmedSearchQuery
                                guard !q.isEmpty else { return }
                                store.recordRecentSearch(q)
                                if let smart = repository.parseSmartJump(q, contextSurahNumber: store.lastRead?.surahNumber) {
                                    isSearchFieldFocused = false
                                    executeSmartJump(smart)
                                }
                            }

                        if isSearching {
                            ProgressView()
                                .controlSize(.mini)
                                .tint(t.accent)
                        } else if !searchQuery.isEmpty {
                            Button {
                                QuranHaptics.light()
                                withAnimation(QuranLiquidSpring.morph) {
                                    searchQuery = ""
                                    matchingSurahs = []
                                    ayahHits = []
                                    searchScope = .all
                                    expandedVersePickerSurahNumber = nil
                                }
                            } label: {
                                QuranRoundedIcon(glyph: .closeCross, size: 10.5, strokeWidth: 2.0)
                                    .foregroundStyle(t.secondaryInk)
                                    .frame(width: 24, height: 24)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .modifier(SearchGlassMorphCapsuleModifier(glassID: "home-search-glass", namespace: searchMorphNamespace))

                    Button {
                        closeInlineSearch()
                    } label: {
                        QuranRoundedIcon(glyph: .closeCross, size: 13, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80, anchor: .trailing)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80, anchor: .trailing))
                        )
                    )
                    .accessibilityLabel(L.cancelLabelShort(lang))
                } else {
                    // Normal Header: Dynamic-Island Prayer Pill + Single Unified Smart Search & Verse Jump Orb!
                    HomePrayerHeaderPill(
                        presetID: store.prayerCityPresetID,
                        timeZone: currentTimeZone,
                        language: lang,
                        isSlim: isPrayerSlimPill,
                        isRamadanActive: store.isHijriRamadan(),
                        isVisibleOnScreen: store.selectedTab == .read && store.navigationPath.isEmpty && !store.isInsideSurahReader && !isSearchExpanded,
                        glassNamespace: prayerPillNamespace
                    ) {
                        QuranHaptics.selection()
                        store.openPrayerTimesPage()
                    }
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.90, anchor: .leading)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .leading))
                        )
                    )

                    Spacer(minLength: 2)

                    // Trailing Cluster: [ Unified Home Cards & Widgets Morph Orb (Left of Search) ] + [ Smart Search Orb ]
                    // STRICT SINGLE-ORB OWNERSHIP: docked header orb mounts ONLY once morphP >= 0.996 (on the exact frame floatingHeroMorphVessel unmounts!)
                    let morphP = heroMorphProgress
                    let slotOpen = Self.smootherStep(0.06, 0.76, morphP)
                    let isHeroFullyDocked = (morphP >= 0.996)
                    let squish = orbLandingSquish
                    let absorbedWidgets = absorbedWidgetCount
                    let hasIncomingWidget = !store.homeWidgetSlots.isEmpty && (absorbedWidgets > 0 || maxWidgetMorphProgress >= 0.44)
                    let orbGlyph: QuranGlyph = hasIncomingWidget ? .widgetBento : .mushafBook

                    HStack(alignment: .center, spacing: 0) {
                        if slotOpen > 0.001 {
                            ZStack(alignment: .leading) {
                                Color.clear
                                    .frame(width: (orbSize + 8.0) * slotOpen, height: orbSize)
                                    .allowsHitTesting(false)

                                if isHeroFullyDocked {
                                    Button {
                                        QuranHaptics.selection()
                                        if hasIncomingWidget {
                                            pendingScrollToTopTick &+= 1
                                        } else {
                                            openLastReadFromHeroAction()
                                        }
                                    } label: {
                                        ZStack {
                                            if orbGlyph == .widgetBento {
                                                QuranRoundedIcon(glyph: .widgetBento, size: iconSz, strokeWidth: 1.8)
                                                    .transition(.scale(scale: 0.72).combined(with: .opacity))
                                            } else {
                                                QuranRoundedIcon(glyph: .mushafBook, size: iconSz, strokeWidth: 1.8)
                                                    .transition(.scale(scale: 0.72).combined(with: .opacity))
                                            }
                                        }
                                        .foregroundStyle(t.primaryInk)
                                        .frame(width: orbSize, height: orbSize)
                                        .contentShape(RoundedRectangle(cornerRadius: orbSize * 0.5, style: .continuous))
                                        .quranMorphingLiquidGlass(cornerRadius: orbSize * 0.5, interactive: true)
                                        .scaleEffect(
                                            x: squish.width,
                                            y: squish.height
                                        )
                                        .animation(QuranLiquidSpring.islandMorph, value: orbGlyph)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button {
                                            openLastReadFromHeroAction()
                                        } label: {
                                            Label(L.lastRead(lang), systemImage: "book")
                                        }

                                        if !store.homeWidgetSlots.isEmpty {
                                            Button {
                                                QuranHaptics.selection()
                                                pendingScrollToTopTick &+= 1
                                            } label: {
                                                Label(
                                                    L.m(lang, en: "Show Home Widgets", id: "Tampilkan Widget Beranda", ms: "Paparkan Widget Utama"),
                                                    systemImage: "arrow.up.to.line"
                                                )
                                            }

                                            Divider()

                                            let inRamadanNow = store.isHijriRamadan()
                                            ForEach(store.homeWidgetSlots) { slot in
                                                Button {
                                                    QuranHaptics.selection()
                                                    handleWidgetPrimaryTap(slot.kind)
                                                } label: {
                                                    Label(slot.kind.title(for: lang, isRamadan: inRamadanNow), systemImage: slot.kind.systemIcon)
                                                }
                                            }
                                        }
                                    }
                                    .accessibilityLabel(L.lastRead(lang))
                                }
                            }
                        }

                        // Unified Smart Search & Specific Verse Jump Orb (Expands fluidly into the full top Liquid Glass Search Bar!)
                        Button {
                            openInlineSearch()
                        } label: {
                            QuranRoundedIcon(glyph: .searchLens, size: iconSz, strokeWidth: 1.8)
                                .foregroundStyle(t.primaryInk)
                                .matchedGeometryEffect(id: "searchLensGlyph", in: searchMorphNamespace)
                                .frame(width: orbSize, height: orbSize)
                                .contentShape(Circle())
                                .modifier(SearchGlassMorphOrbModifier(glassID: "home-search-glass", namespace: searchMorphNamespace))
                        }
                        .buttonStyle(.plain)
                        .onGeometryChange(for: CGRect.self) { geo in
                            geo.frame(in: .named("readRootSpace"))
                        } action: { nextRect in
                            if nextRect.width > 10 && nextRect != searchOrbRect {
                                searchOrbRect = nextRect
                            }
                        }
                        .accessibilityLabel(L.smartSearchAndJumpTitle(lang))
                    }
                }
            }
            .animation(QuranLiquidSpring.islandMorph, value: isSearchExpanded)
        }
        .animation(QuranLiquidSpring.chromeSync, value: isPrayerSlimPill)
    }

    @ViewBuilder
    private func topGlassMorphContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    #if targetEnvironment(simulator)
    private func applyHomeSimulatorScene(_ scene: String) {
        if scene.contains("_juz_") || scene.hasSuffix("_home_juz") {
            if isSearchExpanded {
                isSearchExpanded = false
                searchQuery = ""
            }
            browseMode = .juz
            pillVisualBrowseMode = .juz
        } else if scene.contains("_smart_search_") || scene.hasSuffix("_smart_search") {
            browseMode = .surah
            pillVisualBrowseMode = .surah
            isSearchFieldFocused = false
            isSearchExpanded = true
            searchQuery = "2:255"
        } else {
            if isSearchExpanded {
                isSearchFieldFocused = false
                isSearchExpanded = false
                searchQuery = ""
            }
            browseMode = .surah
            pillVisualBrowseMode = .surah
        }
    }
    #endif

    private func openInlineSearch() {
        QuranHaptics.selection()
        if let lr = store.lastRead {
            searchSelectedSurah = lr.surahNumber
            searchSelectedAyah = lr.ayahNumber
            searchSelectedJuz = lr.juz
        }
        showInlineSurahDropdown = false
        inlineSurahFilterText = ""
        expandedVersePickerSurahNumber = nil
        withAnimation(QuranLiquidSpring.islandMorph) {
            isSearchExpanded = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
            isSearchFieldFocused = true
        }
    }

    private func closeInlineSearch() {
        QuranHaptics.selection()
        isSearchFieldFocused = false
        searchTask?.cancel()
        withAnimation(QuranLiquidSpring.islandMorph) {
            isSearchExpanded = false
            searchQuery = ""
            matchingSurahs = []
            ayahHits = []
            isSearching = false
            searchScope = .all
            showInlineSurahDropdown = false
            inlineSurahFilterText = ""
            expandedVersePickerSurahNumber = nil
        }
    }

    private func executeSmartJump(_ target: SmartQuranJumpTarget) {
        QuranHaptics.selection()
        isSearchFieldFocused = false
        switch target {
        case .ayah(let s, let a, _, _):
            store.openSurah(s.number, ayah: a.number, page: a.page)
        case .surah(let s):
            store.openSurah(s.number, ayah: 1, page: s.startPage)
        case .juz(let jInfo):
            store.openSurah(jInfo.startSurahNumber, ayah: jInfo.startAyahNumber, page: jInfo.startPage)
        }
    }

    // MARK: - Unified Inline Smart Search & Specific Verse Navigator Workspace (Zero Pages Tab!)

    private var inlineSearchWorkspace: some View {
        let t = theme.tokens
        let lang = store.language
        let smartTarget = repository.parseSmartJump(trimmedSearchQuery, contextSurahNumber: store.lastRead?.surahNumber)
        let visibleSurahs = (searchScope == .verses) ? [] : matchingSurahs
        let visibleHits = (searchScope == .surah) ? [] : ayahHits

        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                if trimmedSearchQuery.isEmpty {
                    // Clean Unified Specific Verse & Juz Navigator Card (Zero Topic Clutter & Zero Suggested Surah/Verse List Above!)
                    inlineUnifiedNavigatorCard(tokens: t, lang: lang)

                    if !store.recentSearchQueries.isEmpty {
                        VStack(alignment: .leading, spacing: 9) {
                            HStack {
                                Text(L.recentSearches(lang))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                Spacer()
                                Button {
                                    QuranHaptics.light()
                                    withAnimation(QuranLiquidSpring.morph) { store.clearRecentSearches() }
                                } label: {
                                    Text(L.clearLabel(lang))
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(t.accent)
                                }
                                .buttonStyle(.plain)
                            }

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(store.recentSearchQueries, id: \.self) { recent in
                                        HStack(spacing: 6) {
                                            Button {
                                                QuranHaptics.selection()
                                                searchQuery = recent
                                            } label: {
                                                HStack(spacing: 5) {
                                                    Image(systemName: "clock.arrow.circlepath")
                                                        .font(.system(size: 11, weight: .medium))
                                                        .foregroundStyle(t.secondaryInk)
                                                    Text(recent)
                                                        .font(.system(size: 12.5, weight: .medium))
                                                        .foregroundStyle(t.primaryInk)
                                                }
                                            }
                                            .buttonStyle(.plain)

                                            Button {
                                                QuranHaptics.light()
                                                withAnimation(QuranLiquidSpring.morph) { store.removeRecentSearch(recent) }
                                            } label: {
                                                Image(systemName: "xmark")
                                                    .font(.system(size: 9.5, weight: .bold))
                                                    .foregroundStyle(t.secondaryInk.opacity(0.75))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        .padding(.horizontal, 11)
                                        .frame(height: 32)
                                        .background(t.insetSurface, in: Capsule())
                                    }
                                }
                            }
                            .scrollClipDisabled()
                        }
                    }
                } else {
                    // 1. Instant Smart Pinpoint Card ("2:255", "Baqarah 255", "Kahfi 1-10", "Ayat Kursi", "Juz 30")
                    if let smartTarget {
                        smartPinpointJumpCard(target: smartTarget, tokens: t, lang: lang)
                            .transition(QuranTransition.glassExpandTop)
                    }

                    // 2. Scope Segmented Pill
                    QuranSegmentedPillTrack {
                        ForEach(InlineSearchScope.allCases) { item in
                            let selected = (pillVisualSearchScope == item)
                            let countLabel: String = {
                                switch item {
                                case .all: return "\(matchingSurahs.count + ayahHits.count)"
                                case .surah: return "\(matchingSurahs.count)"
                                case .verses: return "\(ayahHits.count)\(ayahHits.count == 80 ? "+" : "")"
                                }
                            }()
                            Button {
                                guard searchScope != item || pillVisualSearchScope != item else { return }
                                QuranHaptics.selection()
                                withAnimation(.spring(duration: 0.22, bounce: 0.06)) {
                                    pillVisualSearchScope = item
                                }
                                var tx = Transaction()
                                tx.disablesAnimations = true
                                withTransaction(tx) {
                                    searchScope = item
                                }
                            } label: {
                                HStack(spacing: 4.5) {
                                    Text(item.title(for: lang))
                                        .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                    Text(countLabel)
                                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                                        .opacity(selected ? 0.75 : 0.55)
                                        .contentTransition(.numericText())
                                }
                                .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 33)
                                .modifier(ActiveGlassPillModifier(isActive: selected, id: "inlineSearchScope", namespace: searchScopeNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .onAppear { pillVisualSearchScope = searchScope }
                    .onChange(of: searchScope) { _, next in
                        if pillVisualSearchScope != next { pillVisualSearchScope = next }
                    }

                    // 3. Matched Surahs (Each with Inline Specific-Verse Picker!)
                    if !visibleSurahs.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(L.scopeSurah(lang)) (\(visibleSurahs.count))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            ForEach(visibleSurahs.prefix(8)) { s in
                                matchedSurahCardWithInlineVerseJump(s, tokens: t, lang: lang)
                            }
                        }
                    }

                    // 4. Full-Text Verse Matches
                    if !visibleHits.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(L.scopeVerses(lang)) (\(visibleHits.count)\(visibleHits.count == 80 ? "+" : ""))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            LazyVStack(spacing: 9) {
                                ForEach(visibleHits) { hit in
                                    Button {
                                        QuranHaptics.light()
                                        isSearchFieldFocused = false
                                        store.recordRecentSearch(trimmedSearchQuery)
                                        store.openSurah(hit.surahNumber, ayah: hit.ayahNumber, page: hit.page)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 9) {
                                            HStack {
                                                Text("\(hit.surahName) · \(hit.surahNumber):\(hit.ayahNumber)")
                                                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                                    .foregroundStyle(t.accent)
                                                Spacer()
                                                Text(hit.matchLabel)
                                                    .font(.system(size: 10, weight: .medium))
                                                    .foregroundStyle(t.secondaryInk)
                                                    .padding(.horizontal, 8)
                                                    .frame(height: 19)
                                                    .background(t.insetSurface, in: Capsule())
                                            }

                                            QuranArabicText(
                                                text: hit.arabic,
                                                font: store.arabicFontChoice.swiftUIFont(size: 22),
                                                color: t.primaryInk,
                                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 10),
                                                lineLimit: 2
                                            )

                                            Text(highlightedSearchSnippet(hit.translation(for: lang), query: trimmedSearchQuery, tokens: t))
                                                .font(.system(size: 12.5))
                                                .foregroundStyle(t.secondaryInk)
                                                .lineSpacing(3)
                                                .lineLimit(3)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                        }
                                        .padding(15)
                                        .quranEditorialSurface(cornerRadius: 18)
                                    }
                                    .quranElasticCardPress()
                                }
                            }
                        }
                    }

                    if !isSearching && smartTarget == nil && visibleSurahs.isEmpty && visibleHits.isEmpty {
                        VStack(spacing: 8) {
                            QuranRoundedIcon(glyph: .searchLens, size: 24, strokeWidth: 1.5)
                                .foregroundStyle(t.secondaryInk.opacity(0.6))
                            Text(L.noResults(lang, trimmedSearchQuery))
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(
                                L.m(
                                    lang,
                                    en: "Try an Arabic or translated word, Surah + verse like “Baqarah 255”, or “Juz 30”.",
                                    id: "Coba kata kunci, nama Surah + ayat seperti “Baqarah 255”, atau “Juz 30”.",
                                    nl: "Probeer een Arabisch of vertaald woord, Soera + vers zoals “Baqarah 255”, of “Juz 30”.",
                                    fr: "Essayez un mot arabe ou traduit, Sourate + verset comme « Baqarah 255 », ou « Juz 30 ».",
                                    de: "Versuche ein arabisches oder übersetztes Wort, Sure + Vers wie „Baqarah 255“ oder „Juz 30“.",
                                    zh: "可输入阿拉伯语或译文关键词、章名+节号（如“Baqarah 255”）或“Juz 30”。",
                                    ja: "アラビア語・翻訳語句、「Baqarah 255」のような章と節、または「Juz 30」で検索できます。"
                                )
                            )
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 42)
                        .padding(.horizontal, 16)
                        .quranEditorialSurface(cornerRadius: 18)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 70)
            .quranSmartBottomClearance(hasNavbar: true)
            .quranAdaptiveCanvasColumn()
        }
        .scrollDismissesKeyboard(.interactively)
        .quranStatusBarScrollBlur(syncsRootTabBar: true)
    }

    @ViewBuilder
    private func smartPinpointJumpCard(
        target: SmartQuranJumpTarget,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        switch target {
        case .ayah(let s, let a, let endAyah, let customLabel):
            let coordBadge = (endAyah != nil && endAyah != a.number)
                ? "\(s.number):\(a.number)–\(endAyah!)"
                : "\(s.number):\(a.number)"
            let displayName = store.isTranslationOnlyActive ? s.meaning(for: lang) : s.name

            Button {
                store.recordRecentSearch(trimmedSearchQuery)
                executeSmartJump(target)
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        QuranRubElHizbBadge(number: s.number, size: 34, highlighted: true)

                        VStack(alignment: .leading, spacing: 1.5) {
                            HStack(spacing: 6) {
                                Text("\(displayName) · \(coordBadge)")
                                    .font(.system(size: 14.5, weight: .bold).monospacedDigit())
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                                if let customLabel {
                                    Text(customLabel)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(t.accent)
                                        .padding(.horizontal, 7)
                                        .frame(height: 18)
                                        .background(t.accent.opacity(0.14), in: Capsule())
                                }
                            }
                            Text("\(L.juzNumber(lang, a.juz)) · \(s.meaning(for: lang))")
                                .font(.system(size: 11.5))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 6)

                        HStack(spacing: 4) {
                            Text(L.openLabel(lang))
                                .font(.system(size: 12.5, weight: .semibold))
                            QuranRoundedIcon(glyph: .chevronRight, size: 10.5, strokeWidth: 2.1)
                        }
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .quranGlassCapsule(interactive: true)
                    }

                    if !store.isTranslationOnlyActive {
                        QuranArabicText(
                            text: a.arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: 21),
                            color: t.primaryInk,
                            lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8),
                            lineLimit: 2
                        )
                    }

                    Text(a.translation(for: lang))
                        .font(.system(size: 12.5))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(14)
                .background(
                    t.accent.opacity(isDarkResolved ? 0.14 : 0.08),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(t.accent.opacity(isDarkResolved ? 0.36 : 0.25), lineWidth: 1.0)
                )
            }
            .quranElasticCardPress()

        case .juz(let jInfo):
            Button {
                store.recordRecentSearch(trimmedSearchQuery)
                executeSmartJump(target)
            } label: {
                HStack(spacing: 12) {
                    QuranSurahMedallionBadge(number: jInfo.juz, size: 36, isHighlighted: true, isPlaying: false)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.juzNumber(lang, jInfo.juz))
                            .font(.system(size: 15, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                        Text("\(jInfo.startSurahName) · \(L.verse(lang)) \(jInfo.startAyahNumber)")
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    HStack(spacing: 4) {
                        Text(L.openLabel(lang))
                            .font(.system(size: 12.5, weight: .semibold))
                        QuranRoundedIcon(glyph: .chevronRight, size: 10.5, strokeWidth: 2.1)
                    }
                    .foregroundStyle(t.accent)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .quranGlassCapsule(interactive: true)
                }
                .padding(14)
                .background(
                    t.accent.opacity(isDarkResolved ? 0.14 : 0.08),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(t.accent.opacity(isDarkResolved ? 0.36 : 0.25), lineWidth: 1.0)
                )
            }
            .quranElasticCardPress()

        case .surah(let s):
            let displayTitle = store.isTranslationOnlyActive ? s.meaning(for: lang) : s.name
            Button {
                store.recordRecentSearch(trimmedSearchQuery)
                executeSmartJump(target)
            } label: {
                HStack(spacing: 11) {
                    QuranRubElHizbBadge(number: s.number, size: 35, highlighted: true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(displayTitle)
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                        Text("\(s.meaning(for: lang)) · \(s.ayahCount) \(L.verses(lang)) · \(L.juzNumber(lang, s.startJuz))")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                    }
                    Spacer()
                    HStack(spacing: 4) {
                        Text(L.openLabel(lang))
                            .font(.system(size: 12.5, weight: .semibold))
                        QuranRoundedIcon(glyph: .chevronRight, size: 10.5, strokeWidth: 2.1)
                    }
                    .foregroundStyle(t.accent)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .quranGlassCapsule(interactive: true)
                }
                .padding(14)
                .background(
                    t.accent.opacity(isDarkResolved ? 0.14 : 0.08),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(t.accent.opacity(isDarkResolved ? 0.36 : 0.25), lineWidth: 1.0)
                )
            }
            .quranElasticCardPress()
        }
    }

    private func matchedSurahCardWithInlineVerseJump(
        _ s: Surah,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let isExpanded = (expandedVersePickerSurahNumber == s.number)
        let clampedVerse = min(s.ayahCount, max(1, inlineMatchedAyahNumber))
        let displayTitle = store.isTranslationOnlyActive ? s.meaning(for: lang) : s.name

        return VStack(spacing: 10) {
            HStack(spacing: 11) {
                Button {
                    QuranHaptics.light()
                    isSearchFieldFocused = false
                    store.recordRecentSearch(trimmedSearchQuery)
                    store.openSurah(s.number, ayah: 1, page: s.startPage)
                } label: {
                    HStack(spacing: 11) {
                        QuranRubElHizbBadge(number: s.number, size: 34, highlighted: isExpanded)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(displayTitle)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.80)
                                .layoutPriority(2)
                            Text(s.shortMetaLine(for: lang))
                                .font(.system(size: 11.5))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.84)
                        }
                        Spacer(minLength: 4)
                        if !store.isTranslationOnlyActive {
                            Text(s.arabicName)
                                .font(store.arabicFontChoice.swiftUIFont(size: 19))
                                .foregroundStyle(t.accent)
                                .environment(\.layoutDirection, .rightToLeft)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if s.ayahCount > 1 {
                    Button {
                        QuranHaptics.selection()
                        isSearchFieldFocused = false
                        withAnimation(QuranLiquidSpring.morph) {
                            if isExpanded {
                                expandedVersePickerSurahNumber = nil
                            } else {
                                expandedVersePickerSurahNumber = s.number
                                inlineMatchedAyahNumber = 1
                            }
                        }
                    } label: {
                        HStack(spacing: 3.5) {
                            Text(L.verse(lang))
                                .font(.system(size: 11.5, weight: .semibold))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 9, weight: .bold))
                                .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        }
                        .foregroundStyle(isExpanded ? t.accent : t.secondaryInk)
                        .padding(.horizontal, 10)
                        .frame(height: 30)
                        .background(isExpanded ? t.accent.opacity(0.13) : t.insetSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .fixedSize()
                }
            }

            if isExpanded {
                Divider().overlay(t.hairline)

                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Text("\(L.verse(lang)) \(clampedVerse) / \(s.ayahCount)")
                            .font(.system(size: 13, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                            .contentTransition(.numericText())

                        Spacer(minLength: 4)

                        Button {
                            QuranHaptics.selection()
                            let p = repository.ayah(surah: s.number, ayah: clampedVerse)?.page
                            store.recordRecentSearch("\(s.name) \(clampedVerse)")
                            store.openSurah(s.number, ayah: clampedVerse, page: p)
                        } label: {
                            HStack(spacing: 4) {
                                Text("\(L.openLabel(lang)) \(s.number):\(clampedVerse)")
                                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                QuranRoundedIcon(glyph: .chevronRight, size: 10, strokeWidth: 2.1)
                            }
                            .foregroundStyle(t.accent)
                            .padding(.horizontal, 13)
                            .frame(height: 36)
                            .contentShape(Capsule())
                            .quranGlassCapsule(prominentTint: t.accent.opacity(0.18), interactive: true)
                        }
                        .buttonStyle(.plain)
                    }

                    if s.ayahCount > 1 {
                        QuranHorizontalWheelPicker(
                            options: (1...s.ayahCount).map { QuranHorizontalWheelOption(value: $0, label: "\($0)") },
                            selection: $inlineMatchedAyahNumber,
                            density: .numeric,
                            height: 36
                        )
                    }
                }
                .transition(QuranTransition.glassReveal)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .quranEditorialSurface(cornerRadius: 16)
    }

    private func inlineUnifiedNavigatorCard(tokens _: QuranThemeTokens, lang _: AppLanguage) -> some View {
        QuranIOSWheelJumpNavigator(
            initialSurah: searchSelectedSurah,
            initialAyah: searchSelectedAyah,
            initialJuz: searchSelectedJuz,
            showsOuterCard: true
        ) { sNum, aNum in
            isSearchFieldFocused = false
            searchSelectedSurah = sNum
            searchSelectedAyah = aNum
            let p = repository.ayah(surah: sNum, ayah: aNum)?.page
            store.openSurah(sNum, ayah: aNum, page: p)
        }
    }

    private func highlightedSearchSnippet(_ source: String, query: String, tokens t: QuranThemeTokens) -> AttributedString {
        var attr = AttributedString(source)
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard needle.count >= 2 else { return attr }

        let terms: [String] = {
            if source.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) != nil {
                return [needle]
            }
            return needle.split(whereSeparator: \.isWhitespace).map(String.init).filter { $0.count >= 2 }
        }()

        for term in terms {
            var searchStart = source.startIndex
            while searchStart < source.endIndex,
                  let range = source.range(of: term, options: [.caseInsensitive, .diacriticInsensitive], range: searchStart..<source.endIndex),
                  let attrRange = Range(range, in: attr) {
                attr[attrRange].foregroundColor = t.accent
                attr[attrRange].backgroundColor = t.accent.opacity(0.13)
                attr[attrRange].inlinePresentationIntent = .stronglyEmphasized
                searchStart = range.upperBound
            }
        }
        return attr
    }

    private func runDebouncedInlineSearch(_ raw: String) {
        searchTask?.cancel()
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            matchingSurahs = []
            ayahHits = []
            isSearching = false
            expandedVersePickerSurahNumber = nil
            return
        }
        isSearching = true
        let currentLang = store.language
        let ctxSurah = store.lastRead?.surahNumber
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 90_000_000)
            guard !Task.isCancelled else { return }
            let surahResults = repository.matchingSurahs(query: trimmed)
            let hitResults = await repository.searchAsync(
                query: trimmed,
                language: currentLang,
                limit: 80,
                contextSurahNumber: ctxSurah
            )
            guard !Task.isCancelled else { return }
            withAnimation(QuranLiquidSpring.viscous) {
                matchingSurahs = surahResults
                ayahHits = hitResults
                isSearching = false
            }
        }
    }

    // MARK: - Subtle Festive Animated Ramadan Banner (Only During Hijri Month 9!)

    private var ramadanAtmosphericStrip: some View {
        let t = theme.tokens
        let lang = store.language
        let gold = Color(red: 0.90, green: 0.74, blue: 0.38)

        return Button {
            QuranHaptics.selection()
            store.openPrayerTimesPage(focusFasting: true)
        } label: {
            ZStack {
                LinearGradient(
                    colors: [
                        gold.opacity(isDarkResolved ? 0.14 : 0.09),
                        t.accent.opacity(isDarkResolved ? 0.08 : 0.04)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )

                HStack(spacing: 10) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(gold)

                    Text("رمضان")
                        .font(ArabicFontChoice.amiriQuran.swiftUIFont(size: 19))
                        .foregroundStyle(t.primaryInk)

                    Text("·")
                        .foregroundStyle(t.secondaryInk.opacity(0.5))

                    Text(
                        L.m(
                            lang,
                            en: "Ramadan Day \(store.hijriDayNumber())",
                            id: "Ramadhan Hari ke-\(store.hijriDayNumber())",
                            nl: "Ramadan dag \(store.hijriDayNumber())",
                            fr: "Ramadan jour \(store.hijriDayNumber())",
                            de: "Ramadan Tag \(store.hijriDayNumber())",
                            zh: "斋月第 \(store.hijriDayNumber()) 天",
                            ja: "ラマダン\(store.hijriDayNumber())日目"
                        )
                    )
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)

                    Spacer()

                    Text(
                        L.m(
                            lang,
                            en: "30-Juz & Imsak",
                            id: "30 Juz & Imsak",
                            nl: "30 Juz & Imsak",
                            fr: "30 Juz & Imsak",
                            de: "30 Juz & Imsak",
                            zh: "30卷与封斋",
                            ja: "30ジュズ・イムサーク"
                        )
                    )
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(t.accent)
                }
                .padding(.horizontal, 14)
                .frame(height: 40)
            }
            .quranEditorialSurface(cornerRadius: 15)
        }
        .buttonStyle(.plain)
    }

    private func ramadanApproachingReminderBanner(info: QuranStore.UpcomingRamadanStartInfo) -> some View {
        let t = theme.tokens
        let lang = store.language
        let dateText = QuranCachedDateFormatter.string(
            from: info.firstDayDate,
            format: "EEE, d MMM",
            localeID: lang.localeIdentifier
        )
        let titleText: String = {
            if info.daysUntil <= 0 {
                return L.m(
                    lang,
                    en: "Ramadan Starts · Set Your Day 1",
                    id: "Menjelang 1 Ramadhan · Atur Mulai Puasa",
                    nl: "Ramadan begint · Stel dag 1 in",
                    fr: "Début du Ramadan · Réglez le 1er jour",
                    de: "Ramadan beginnt · Tag 1 festlegen",
                    zh: "斋月将至 · 设置首日",
                    ja: "ラマダン開始 · 初日を設定"
                )
            }
            return L.m(
                lang,
                en: "H-\(info.daysUntil) to Ramadan · Set Fasting Start",
                id: "H-\(info.daysUntil) Menuju Ramadhan · Ikut Puasa Kapan?",
                nl: "Nog \(info.daysUntil)d tot Ramadan · Stel start in",
                fr: "J-\(info.daysUntil) avant Ramadan · Régler le début",
                de: "Noch \(info.daysUntil)T bis Ramadan · Start festlegen",
                zh: "距斋月 \(info.daysUntil) 天 · 设置开斋日",
                ja: "ラマダンまであと\(info.daysUntil)日 · 開始日を設定"
            )
        }()

        return Button {
            QuranHaptics.selection()
            store.openHijriCalendarPage()
        } label: {
            HStack(spacing: 11) {
                QuranHilalHorizonIcon(size: 19, color: t.softGold)
                    .frame(width: 34, height: 34)
                    .background(t.softGold.opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(titleText)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                    Text(dateText)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Text(L.m(lang, en: "Set", id: "Atur", nl: "Stel in", fr: "Régler", de: "Festlegen", zh: "设置", ja: "設定"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.primaryButtonLabel)
                    .padding(.horizontal, 12)
                    .frame(height: 29)
                    .background(t.accent, in: Capsule())
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 11)
            .quranEditorialSurface(cornerRadius: 17)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Smart Context-Aware Last Read Hero Card

    private struct SmartSunnahSuggestion {
        let label: String
        let surahNumber: Int
        let ayahNumber: Int
        let icon: String
    }

    private func currentSmartSuggestion(lang: AppLanguage, activeSurahNum: Int) -> SmartSunnahSuggestion? {
        let now = Date()
        let cal = Calendar.current
        let weekday = cal.component(.weekday, from: now) // 5 = Thu, 6 = Fri
        let hour = cal.component(.hour, from: now)

        // 1. Friday Sunnah: Thursday evening (>= 18) or all day Friday -> Surah Al-Kahf (resumes if started!)
        if (weekday == 6 || (weekday == 5 && hour >= 18)) && activeSurahNum != 18 {
            let savedAyah = store.recentPositions.first(where: { $0.surahNumber == 18 })?.ayahNumber ?? 1
            let kahfName = store.isTranslationOnlyActive
                ? (repository.surah(18)?.meaning(for: lang) ?? "Al-Kahf")
                : "Al-Kahf"
            let prefix = L.m(lang, en: "Jumu'ah", id: "Sunnah Jumat", nl: "Jumu'ah", fr: "Jumu'ah", de: "Jumu'ah", zh: "主麻圣行", ja: "金曜のスンナ")
            return SmartSunnahSuggestion(label: "\(prefix) · \(kahfName)", surahNumber: 18, ayahNumber: savedAyah, icon: "sun.max.fill")
        }

        // 2. Night Sunnah (20:00 .. 03:59) -> Surah Al-Mulk before sleep
        if (hour >= 20 || hour < 4) && activeSurahNum != 67 {
            let savedAyah = store.recentPositions.first(where: { $0.surahNumber == 67 })?.ayahNumber ?? 1
            let mulkName = store.isTranslationOnlyActive
                ? (repository.surah(67)?.meaning(for: lang) ?? "Al-Mulk")
                : "Al-Mulk"
            let prefix = L.m(lang, en: "Before Sleep", id: "Sebelum Tidur", nl: "Voor het slapen", fr: "Avant de dormir", de: "Vor dem Schlafen", zh: "睡前诵读", ja: "就寝前")
            return SmartSunnahSuggestion(label: "\(prefix) · \(mulkName)", surahNumber: 67, ayahNumber: savedAyah, icon: "moon.stars.fill")
        }

        // 3. Morning Reflection (04:00 .. 10:00) -> Surah Ya-Sin
        if (hour >= 4 && hour <= 10) && activeSurahNum != 36 {
            let savedAyah = store.recentPositions.first(where: { $0.surahNumber == 36 })?.ayahNumber ?? 1
            let prefix = L.m(lang, en: "Morning", id: "Pagi", nl: "Ochtend", fr: "Matin", de: "Morgen", zh: "清晨", ja: "朝")
            return SmartSunnahSuggestion(label: "\(prefix) · Ya-Sin", surahNumber: 36, ayahNumber: savedAyah, icon: "sunrise.fill")
        }

        // 4. Secondary Active Surah from Recent History (instant switch back after a quick lookup!)
        if let prevSpot = store.recentPositions.dropFirst().first,
           prevSpot.surahNumber != activeSurahNum,
           let prevSurah = repository.surah(prevSpot.surahNumber) {
            let sName = store.isTranslationOnlyActive ? prevSurah.meaning(for: lang) : prevSurah.name
            return SmartSunnahSuggestion(
                label: "\(sName) · \(prevSpot.surahNumber):\(prevSpot.ayahNumber)",
                surahNumber: prevSpot.surahNumber,
                ayahNumber: prevSpot.ayahNumber,
                icon: "book.closed"
            )
        }
        return nil
    }

    private func recomputeMorphScrollCeiling() {
        let activeIDs = Set(store.homeWidgetSlots.map(\.id))
        let maxWidgetBottom = widgetRestingRects
            .filter { activeIDs.contains($0.key) }
            .values
            .map(\.maxY)
            .max() ?? 0
        let targetCeiling = min(1240.0, max(258.0, max(heroRestingRect.maxY, maxWidgetBottom) + 42.0))
        if abs(targetCeiling - morphScrollCeilingY) > 4.0 {
            morphScrollCeilingY = targetCeiling
        }
    }

    private var areHomeAmbientWidgetsPaused: Bool {
        isWidgetsSectionOffscreen
            || store.selectedTab != .read
            || !store.navigationPath.isEmpty
            || isSearchExpanded
            || store.isInsideSurahReader
    }

    private var lastReadHeroCard: some View {
        lastReadHeroCardView(isStaticMorphSnapshot: false)
    }

    private func lastReadHeroCardView(isStaticMorphSnapshot: Bool) -> some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let lang = store.language
        let isTranslationOnly = store.isTranslationOnlyActive
        let last = store.lastRead
        let surah = repository.surah(last?.surahNumber ?? 1)
        let targetAyahNum = last?.ayahNumber ?? 1
        let targetPage = last?.page ?? 1
        let targetJuz = last?.juz ?? 1
        let totalAyahs = max(1, surah?.ayahCount ?? 7)
        let isFinishedSurah = (last != nil && targetAyahNum >= totalAyahs)
        let nextSurahAfterFinished = isFinishedSurah ? repository.nextSurah(after: surah?.number ?? 1) : nil
        let playSurahNum = nextSurahAfterFinished?.number ?? (surah?.number ?? 1)
        let playAyahNum = nextSurahAfterFinished != nil ? 1 : targetAyahNum
        let displayTitle = isTranslationOnly
            ? (surah?.meaning(for: lang) ?? "The Opening")
            : (surah?.name ?? "Al-Fatihah")
        let surahMeaning = surah?.meaning(for: lang) ?? "The Opening"

        let verseProgressSubtitle: String = {
            if last == nil {
                return "\(surahMeaning) · \(totalAyahs) \(L.verses(lang))"
            }
            if let nextS = nextSurahAfterFinished {
                let nextTitle = isTranslationOnly ? nextS.meaning(for: lang) : nextS.name
                return L.m(
                    lang,
                    en: "Completed · Next \(nextTitle)",
                    id: "Selesai · Lanjut \(nextTitle)",
                    nl: "Voltooid · Volgende \(nextTitle)",
                    fr: "Terminé · Suivant \(nextTitle)",
                    de: "Abgeschlossen · Weiter \(nextTitle)",
                    zh: "已读完 · 下一章 \(nextTitle)",
                    ja: "読了 · 次は \(nextTitle)"
                )
            }
            return L.m(
                lang,
                en: "Verse \(targetAyahNum) of \(totalAyahs)",
                id: "Ayat \(targetAyahNum) dari \(totalAyahs)",
                nl: "Vers \(targetAyahNum) van \(totalAyahs)",
                fr: "Verset \(targetAyahNum) sur \(totalAyahs)",
                de: "Vers \(targetAyahNum) von \(totalAyahs)",
                zh: "第 \(targetAyahNum) / \(totalAyahs) 节",
                ja: "第\(targetAyahNum)節 / 全\(totalAyahs)節"
            )
        }()

        let bottomQuietDetail: String = {
            if isTranslationOnly {
                return surah?.name ?? "Al-Fatihah"
            }
            return last == nil
                ? (surah?.revelationLabel(for: lang) ?? "")
                : surahMeaning
        }()
        let zone = QuranSurahAtmosphereBackground.adaptiveZoneContrast(
            surahNumber: surah?.number ?? 1,
            isDark: isDark,
            tokens: t
        )

        return VStack(alignment: .leading, spacing: 11) {
            // Row 1: Quiet Minimalist Eyebrow & Location (Zone-Adaptive Top Sky Contrast)
            HStack(alignment: .center, spacing: 8) {
                Text(last == nil ? L.beginReadingTitle(lang) : L.lastRead(lang))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(zone.eyebrowInk)
                    .shadow(color: zone.eyebrowShadow, radius: 2.5, x: 0, y: 0.5)

                Spacer(minLength: 6)

                Text("\(L.juzNumber(lang, targetJuz)) · \(L.pageShort(lang)) \(targetPage)")
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(zone.topMetaInk)
                    .shadow(color: zone.topMetaShadow, radius: 2.5, x: 0, y: 0.5)

                if store.recentPositions.count > 1 {
                    if isStaticMorphSnapshot {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(zone.topMetaInk)
                            .frame(width: 26, height: 26)
                            .background(zone.actionPlatterFill.opacity(0.75), in: Circle())
                    } else {
                        Menu {
                            ForEach(store.recentPositions.prefix(6)) { pos in
                                let recentSurah = repository.surah(pos.surahNumber)
                                let rowName = isTranslationOnly
                                    ? (recentSurah?.meaning(for: lang) ?? "Surah \(pos.surahNumber)")
                                    : (recentSurah?.name ?? "Surah \(pos.surahNumber)")
                                Button {
                                    QuranHaptics.selection()
                                    store.openSurah(pos.surahNumber, ayah: pos.ayahNumber, page: pos.page)
                                } label: {
                                    Text("\(rowName) · \(L.verse(lang)) \(pos.ayahNumber)")
                                }
                            }
                        } label: {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(zone.topMetaInk)
                                .frame(width: 26, height: 26)
                                .background(zone.actionPlatterFill.opacity(0.65), in: Circle())
                                .contentShape(Circle())
                                .quranGlassOrb(interactive: true)
                        }
                        .accessibilityLabel(L.recentSpotsLabel(lang))
                    }
                }
            }

            // Row 2: Uncluttered Surah Title, Verse Position & Arabic Calligraphy (Zone-Adaptive Mid-Horizon Contrast)
            Button {
                QuranHaptics.soft()
                if let nextS = nextSurahAfterFinished {
                    store.openSurah(nextS.number, ayah: 1, page: nextS.startPage)
                } else {
                    store.openLastRead()
                }
            } label: {
                HStack(alignment: .center, spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(displayTitle)
                            .font(.system(size: 20.5, weight: .semibold))
                            .tracking(-0.35)
                            .foregroundStyle(zone.titleInk)
                            .shadow(color: zone.midLeftShadow, radius: 3, x: 0, y: 0.5)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                            .layoutPriority(2)

                        Text(verseProgressSubtitle)
                            .font(.system(size: 13, weight: .medium).monospacedDigit())
                            .foregroundStyle(zone.subtitleInk)
                            .shadow(color: zone.midLeftShadow, radius: 2.5, x: 0, y: 0.5)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                    }
                    .padding(.trailing, isTranslationOnly ? 116 : 6)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if !isTranslationOnly {
                        Text(surah?.arabicName ?? "الفاتحة")
                            .font(store.arabicFontChoice.swiftUIFont(size: 26))
                            .foregroundStyle(zone.arabicCalligraphyInk)
                            .shadow(color: zone.arabicShadow, radius: 3.5, x: 0, y: 0.5)
                            .lineLimit(1)
                            .padding(.vertical, 2)
                            .fixedSize(horizontal: true, vertical: false)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Row 3: Calm Meaning & Minimalist Liquid Glass Actions (Zone-Adaptive Foreground Ridge/Sea Contrast!)
            HomeLastReadActionRow(
                playSurahNum: playSurahNum,
                playAyahNum: playAyahNum,
                isHifzLocked: store.hifzBlurMode.isActive,
                isStaticSnapshot: isStaticMorphSnapshot,
                bottomQuietDetail: bottomQuietDetail,
                bottomDetailInk: zone.bottomDetailInk,
                bottomDetailShadow: zone.bottomDetailShadow,
                actionLabelInk: zone.actionLabelInk,
                actionIconInk: zone.actionIconInk,
                actionPlatterFill: zone.actionPlatterFill,
                continueTitle: isFinishedSurah && nextSurahAfterFinished != nil
                    ? L.m(lang, en: "Next", id: "Lanjut", nl: "Volgende", fr: "Suivant", de: "Weiter", zh: "下一章", ja: "次へ")
                    : (last == nil ? L.openLabel(lang) : L.continueLabel(lang)),
                language: lang,
                onContinue: {
                    QuranHaptics.soft()
                    if let nextS = nextSurahAfterFinished {
                        store.openSurah(nextS.number, ayah: 1, page: nextS.startPage)
                    } else {
                        store.openLastRead()
                    }
                }
            )
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .background {
            let heroShape = RoundedRectangle(cornerRadius: 22, style: .continuous)
            ZStack {
                heroShape
                    .fill(t.elevatedSurface)

                QuranSurahAtmosphereBackground(
                    surahNumber: surah?.number ?? 1,
                    isDark: isDark,
                    isPaused: isStaticMorphSnapshot || isHeroCardOffscreen || store.selectedTab != .read || !store.navigationPath.isEmpty || isSearchExpanded || store.isInsideSurahReader || QuranChromeOrchestrator.shared.activeDrawerCount > 0,
                    tokens: t,
                    isStaticSnapshot: isStaticMorphSnapshot
                )
                .id("hero-surah-atmo-\(surah?.number ?? 1)")
                .transition(.blurReplace)
            }
            .clipShape(heroShape)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: isDark ? Color.white.opacity(0.30) : Color.white.opacity(0.88), location: 0.0),
                            .init(color: isDark ? Color.white.opacity(0.10) : Color.white.opacity(0.35), location: 0.45),
                            .init(color: t.strongHairline.opacity(0.75), location: 1.0)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.95
                )
        )
        .shadow(
            color: Color.black.opacity(isDark ? 0.26 : 0.06),
            radius: 14,
            x: 0,
            y: 6
        )
        .animation(QuranLiquidSpring.viscous, value: surah?.number ?? 1)
    }

    /// Pure, ultra-smooth 120Hz Native iOS 26 / 27 Liquid Glass morphing vessel interpolating cleanly along an analytic
    /// continuous squircle-to-circle trajectory (`RoundedRectangle(cornerRadius:style:.continuous)` + `.glassEffect`)
    /// between the full Last Surah card and the circular orb left of Search.
    @ViewBuilder
    private func floatingHeroMorphVessel(progress rawP: CGFloat) -> some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let orbSize: CGFloat = isPrayerSlimPill ? 36 : 40
        let iconSz: CGFloat = isPrayerSlimPill ? 14 : 15

        let restRect = heroRestingRect
        let heroW = max(200, restRect.width)
        let heroH = max(110, restRect.height)
        let triggerY = max(56.0, restRect.minY) - 2.0

        let fallbackTargetMidX = restRect.maxX - orbSize - 8.0 - orbSize * 0.5
        let fallbackTargetMidY: CGFloat = 6.0 + orbSize * 0.5
        let targetMidX: CGFloat = searchOrbRect.width > 10
            ? (searchOrbRect.minX - 8.0 - orbSize * 0.5)
            : fallbackTargetMidX
        let targetMidY: CGFloat = searchOrbRect.height > 10
            ? searchOrbRect.midY
            : fallbackTargetMidY

        let u = Self.liquidGlide(0.0, 1.0, rawP, launchWeight: 0.58)

        // Instant-response smooth condensation paired with u so topY stays cleanly below the header bar until already orb-sized!
        let wEase = Self.liquidGlide(0.0, 0.76, rawP, launchWeight: 0.54)
        let hEase = Self.liquidGlide(0.0, 0.68, rawP, launchWeight: 0.56)
        let baseW = heroW + (orbSize - heroW) * wEase
        let baseH = heroH + (orbSize - heroH) * hEase

        // Whisper-subtle Dynamic Island velocity micro-breathing (0.0% when thumb is steady, <= 2.4% on fast flicks, 0.0% at endpoints)
        let velBreath = sin(rawP * .pi) * min(0.024, abs(liveScrollVelocityY) * 0.028)
        let stretchY = 1.0 + velBreath
        let squishX = 1.0 / max(0.95, sqrt(stretchY))

        let liveW = baseW * squishX
        let liveH = baseH * stretchY

        // Normalized continuous corner curvature: 22.0pt squircle -> 100% continuous Capsule / Circle (0.0pt seam at docking!)
        let maxR = min(liveW, liveH) * 0.5
        let startRoundFrac = min(1.0, 22.0 / max(22.0, min(heroW, heroH) * 0.5))
        let roundEase = Self.liquidGlide(0.0, 0.68, rawP, launchWeight: 0.45)
        let liveCornerRadius = maxR * (startRoundFrac + (1.0 - startRoundFrac) * roundEase)
        let liveShape = RoundedRectangle(cornerRadius: liveCornerRadius, style: .continuous)

        // Anchored trigger-line Bezier trajectory with 1:1 finger-tracking launch & zero header overlap!
        let p0X = restRect.midX
        let p0Y = triggerY + heroH * 0.5
        let dx = targetMidX - p0X
        let p1X = p0X + dx * 0.68
        let p1Y = p0Y - 34.0
        let p2X = targetMidX
        let p2Y = targetMidY + 22.0

        let liveMidX = Self.cubicBezier(p0X, p1X, p2X, targetMidX, u)
        let liveMidY = Self.cubicBezier(p0Y, p1Y, p2Y, targetMidY, u)

        // Seamless optical cross-dissolve directly into pure crystal-clear native iOS 26 Liquid Glass (zero empty frames, zero muddy color fills!)
        let cardOpacity = Double(1.0 - Self.smootherStep(0.08, 0.56, rawP))
        let orbIconReveal = Self.smootherStep(0.30, 0.72, rawP)
        let orbIconOpacity = Double(orbIconReveal)
        let orbIconScale = 0.78 + 0.22 * orbIconReveal
        let cardShadowOpacity = (isDark ? 0.24 : 0.06) * Double(1.0 - u)

        let heroCacheKey = "\(store.lastRead?.surahNumber ?? 1)-\(store.lastRead?.ayahNumber ?? 1)-\(theme.rawValue)-\(isDark)-\(lang.rawValue)-\(store.isTranslationOnlyActive)-\(store.hifzBlurMode.rawValue)"

        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .overlay(alignment: .topLeading) {
                ZStack {
                    if cardOpacity > 0.005 {
                        HomeMemoizedMorphSnapshot(
                            cacheKey: heroCacheKey,
                            width: heroW,
                            height: heroH
                        ) {
                            lastReadHeroCardView(isStaticMorphSnapshot: true)
                        }
                        .equatable()
                        .scaleEffect(
                            x: max(0.10, liveW / heroW),
                            y: max(0.10, liveH / heroH),
                            anchor: .center
                        )
                        .frame(width: liveW, height: liveH)
                        .clipShape(liveShape)
                        .opacity(cardOpacity)
                    }

                    if orbIconOpacity > 0.005 {
                        QuranRoundedIcon(
                            glyph: .mushafBook,
                            size: iconSz,
                            strokeWidth: 1.8
                        )
                        .foregroundStyle(t.primaryInk)
                        .scaleEffect(orbIconScale)
                        .opacity(orbIconOpacity)
                    }
                }
                .frame(width: liveW, height: liveH)
                .quranMorphingLiquidGlass(cornerRadius: liveCornerRadius, interactive: true)
                .shadow(
                    color: Color.black.opacity(cardShadowOpacity),
                    radius: 14.0 * (1.0 - u),
                    x: 0,
                    y: 6.0 * (1.0 - u)
                )
                .offset(
                    x: liveMidX - liveW * 0.5,
                    y: liveMidY - liveH * 0.5
                )
            }
            .allowsHitTesting(false)
    }

    /// Pure, ultra-smooth 120Hz Native iOS 26 / 27 Liquid Glass morphing vessel that condenses each Home Widget into a
    /// crystal-clear circular Liquid Glass orb below the header band before slipping seamlessly into the docked header orb!
    @ViewBuilder
    private func floatingWidgetMorphVessel(slot: HomeWidgetSlot, progress rawP: CGFloat) -> some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let orbSize: CGFloat = isPrayerSlimPill ? 36 : 40
        let iconSz: CGFloat = isPrayerSlimPill ? 14 : 15
        let isSquare = (slot.size == .small)
        let isHeroAlreadyDocked = (heroMorphProgress >= 0.96)

        let restRect = widgetRestingRects[slot.id] ?? heroRestingRect
        let startW = max(120, restRect.width)
        let startH = max(110, restRect.height)
        let triggerY = widgetMorphTriggerY(for: restRect)

        let fallbackTargetMidX = heroRestingRect.maxX - orbSize - 8.0 - orbSize * 0.5
        let fallbackTargetMidY: CGFloat = 6.0 + orbSize * 0.5
        let targetMidX: CGFloat = searchOrbRect.width > 10
            ? (searchOrbRect.minX - 8.0 - orbSize * 0.5)
            : fallbackTargetMidX
        let targetMidY: CGFloat = searchOrbRect.height > 10
            ? searchOrbRect.midY
            : fallbackTargetMidY

        let u = Self.liquidGlide(0.0, 1.0, rawP, launchWeight: 0.60)

        // Condense rapidly into compact orb proportions while STILL below the header bar so widgets never cover header buttons!
        let wEase = Self.liquidGlide(0.0, 0.68, rawP, launchWeight: 0.56)
        let hEase = Self.liquidGlide(0.0, 0.62, rawP, launchWeight: 0.58)
        let baseW = startW + (orbSize - startW) * wEase
        let baseH = startH + (orbSize - startH) * hEase

        let velBreath = sin(rawP * .pi) * min(0.024, abs(liveScrollVelocityY) * 0.028)
        let stretchY = 1.0 + velBreath
        let squishX = 1.0 / max(0.95, sqrt(stretchY))

        let liveW = baseW * squishX
        let liveH = baseH * stretchY

        let maxR = min(liveW, liveH) * 0.5
        let startRoundFrac = min(1.0, 22.0 / max(22.0, min(startW, startH) * 0.5))
        let roundEase = Self.liquidGlide(0.0, 0.62, rawP, launchWeight: 0.45)
        let liveCornerRadius = maxR * (startRoundFrac + (1.0 - startRoundFrac) * roundEase)
        let liveShape = RoundedRectangle(cornerRadius: liveCornerRadius, style: .continuous)

        // Horizontal sweep right while low in Y -> vertical approach straight into (targetMidX, targetMidY) from underneath (100% clear of top-left Prayer Pill!)
        let p0X = restRect.midX
        let p0Y = triggerY + startH * 0.5
        let dx = targetMidX - p0X
        let p1X = p0X + dx * 0.74
        let p1Y = p0Y - 34.0
        let p2X = targetMidX
        let p2Y = targetMidY + 28.0

        let liveMidX = Self.cubicBezier(p0X, p1X, p2X, targetMidX, u)
        let liveMidY = Self.cubicBezier(p0Y, p1Y, p2Y, targetMidY, u)

        let cardOpacity = Double(1.0 - Self.smootherStep(0.08, 0.50, rawP))
        let vesselVisibility = Double(1.0 - Self.smootherStep(0.76, 0.97, rawP))
        // When the header orb is already docked on top (.zIndex(20)), hand off the inner icon cleanly before docking so two icons never overlap!
        let iconRise = Self.smootherStep(0.28, 0.60, rawP)
        let iconHandoff = isHeroAlreadyDocked ? (1.0 - Self.smootherStep(0.58, 0.80, rawP)) : 1.0
        let orbIconOpacity = Double(iconRise * iconHandoff)
        let orbIconScale = 0.78 + 0.22 * iconRise
        let cardShadowOpacity = (isDark ? 0.24 : 0.06) * Double(1.0 - u) * vesselVisibility

        let widgetCacheKey = "\(slot.id.uuidString)-\(slot.kind.rawValue)-\(slot.size.rawValue)-\(theme.rawValue)-\(isDark)-\(lang.rawValue)-\(store.streakDays)-\(store.tasbihCount)"

        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .overlay(alignment: .topLeading) {
                ZStack {
                    if cardOpacity > 0.005 {
                        HomeMemoizedMorphSnapshot(
                            cacheKey: widgetCacheKey,
                            width: startW,
                            height: startH
                        ) {
                            widgetCardBody(kind: slot.kind, isSquare: isSquare, tokens: t, lang: lang, isPaused: true)
                                .padding(16)
                                .frame(width: startW, height: startH, alignment: .topLeading)
                                .clipped()
                                .background(
                                    HomeWidgetAtmosphericBackdrop(
                                        kind: slot.kind,
                                        tokens: t,
                                        isDark: isDark,
                                        isSquare: isSquare,
                                        presetID: store.prayerCityPresetID,
                                        isPaused: true
                                    )
                                )
                        }
                        .equatable()
                        .scaleEffect(
                            x: max(0.10, liveW / startW),
                            y: max(0.10, liveH / startH),
                            anchor: .center
                        )
                        .frame(width: liveW, height: liveH)
                        .clipShape(liveShape)
                        .opacity(cardOpacity)
                    }

                    if orbIconOpacity > 0.005 {
                        QuranRoundedIcon(glyph: .widgetBento, size: iconSz, strokeWidth: 1.8)
                            .foregroundStyle(t.primaryInk)
                            .scaleEffect(orbIconScale)
                            .opacity(orbIconOpacity)
                    }
                }
                .frame(width: liveW, height: liveH)
                .quranMorphingLiquidGlass(cornerRadius: liveCornerRadius, interactive: true)
                .shadow(
                    color: Color.black.opacity(cardShadowOpacity),
                    radius: 14.0 * (1.0 - u),
                    x: 0,
                    y: 6.0 * (1.0 - u)
                )
                .opacity(vesselVisibility)
                .offset(
                    x: liveMidX - liveW * 0.5,
                    y: liveMidY - liveH * 0.5
                )
            }
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private func morphTrackedHomeWidget(
        slot: HomeWidgetSlot,
        isSquare: Bool,
        squareSide: CGFloat,
        wideHeight: CGFloat,
        phaseSeed: Double,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let wp = widgetMorphProgress(for: slot.id)
        let isDragged = (draggingWidgetSlotID == slot.id)
        let widgetPaused = (wp > 0.002) || areHomeAmbientWidgetsPaused

        IOSJiggleWidgetContainer(
            slot: slot,
            isSquare: isSquare,
            squareSide: squareSide,
            wideHeight: wideHeight,
            isEditing: isEditingWidgets,
            isBeingDragged: isDragged,
            isBackdropPaused: widgetPaused,
            phaseSeed: phaseSeed,
            onEnterEditMode: enterWidgetJiggleMode,
            onPrimaryTap: { handleWidgetPrimaryTap(slot.kind) },
            onRemove: {
                scheduleJiggleAutoExit()
                withAnimation(.interpolatingSpring(mass: 0.72, stiffness: 320, damping: 25)) {
                    store.removeHomeWidget(id: slot.id)
                }
            },
            onInteractiveDragBegan: { startPointInBento in
                dropSettleTask?.cancel()
                isDropSettling = false
                jiggleInactivityTask?.cancel()
                if !isEditingWidgets {
                    QuranHaptics.medium()
                    withAnimation(QuranLiquidSpring.morph) {
                        isEditingWidgets = true
                    }
                } else {
                    QuranHaptics.selection()
                }
                let plan = currentWidgetBentoPlan()
                let slotRect = plan.framesByID[slot.id] ?? CGRect(
                    x: 0,
                    y: 0,
                    width: isSquare ? squareSide : max(240, widgetGridWidth),
                    height: isSquare ? squareSide : wideHeight
                )
                let anchorCenter = CGPoint(x: slotRect.midX, y: slotRect.midY)
                dragGrabOffsetFromCenter = CGSize(
                    width: startPointInBento.x - anchorCenter.x,
                    height: startPointInBento.y - anchorCenter.y
                )
                dragLiveCenterInBento = anchorCenter
                withAnimation(.interpolatingSpring(mass: 0.62, stiffness: 380, damping: 27)) {
                    draggingWidgetSlotID = slot.id
                }
            },
            onInteractiveDragChanged: { fingerPointInBento in
                guard draggingWidgetSlotID == slot.id, !isDropSettling else { return }
                jiggleInactivityTask?.cancel()
                let nextCenter = CGPoint(
                    x: fingerPointInBento.x - dragGrabOffsetFromCenter.width,
                    y: fingerPointInBento.y - dragGrabOffsetFromCenter.height
                )
                dragLiveCenterInBento = nextCenter

                let nowUptime = ProcessInfo.processInfo.systemUptime
                guard (nowUptime - lastWidgetSwapUptime) >= 0.15 else { return }

                let liveFrames = currentWidgetBentoPlan().framesByID
                for candidate in store.homeWidgetSlots where candidate.id != slot.id {
                    guard let targetRect = liveFrames[candidate.id] else { continue }
                    let hitZone = targetRect.insetBy(
                        dx: targetRect.width * 0.14,
                        dy: targetRect.height * 0.16
                    )
                    if hitZone.contains(fingerPointInBento) {
                        lastWidgetSwapUptime = nowUptime
                        QuranHaptics.selection()
                        withAnimation(.interpolatingSpring(mass: 0.70, stiffness: 315, damping: 24.5)) {
                            store.relocateHomeWidget(fromID: slot.id, toID: candidate.id)
                        }
                        break
                    }
                }
            },
            onInteractiveDragEnded: {
                guard draggingWidgetSlotID == slot.id, !isDropSettling else { return }
                QuranHaptics.light()
                let settledFrames = currentWidgetBentoPlan().framesByID
                withAnimation(.interpolatingSpring(mass: 0.64, stiffness: 390, damping: 28)) {
                    isDropSettling = true
                    if let settled = settledFrames[slot.id] {
                        dragLiveCenterInBento = CGPoint(x: settled.midX, y: settled.midY)
                    }
                }
                let settlingID = slot.id
                dropSettleTask?.cancel()
                dropSettleTask = Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 210_000_000)
                    guard !Task.isCancelled else { return }
                    if draggingWidgetSlotID == settlingID {
                        var tx = Transaction()
                        tx.disablesAnimations = true
                        withTransaction(tx) {
                            draggingWidgetSlotID = nil
                            isDropSettling = false
                        }
                    }
                    dragGrabOffsetFromCenter = .zero
                    scheduleJiggleAutoExit()
                }
            }
        ) {
            widgetCardBody(
                kind: slot.kind,
                isSquare: isSquare,
                tokens: t,
                lang: lang,
                isPaused: widgetPaused
            )
        }
        .zIndex(isDragged ? 40 : 1)
        .transition(
            .asymmetric(
                insertion: .scale(scale: 0.84).combined(with: .opacity),
                removal: .scale(scale: 0.80).combined(with: .opacity)
            )
        )
        .opacity(wp > 0.002 ? 0.0 : 1.0)
        .allowsHitTesting(wp <= 0.002)
        .onGeometryChange(for: CGRect.self) { geo in
            geo.frame(in: .named("readScrollContentSpace"))
        } action: { nextRect in
            if !isDragged && nextRect.width > 40 && widgetRestingRects[slot.id] != nextRect {
                widgetRestingRects[slot.id] = nextRect
                recomputeMorphScrollCeiling()
            }
        }
    }

    /// Live-animated floating lifted widget overlay decoupled from `HomeBentoWidgetFlowLayout` placement so
    /// 2D Bento reflow springs underneath never fight 120Hz finger tracking!
    @ViewBuilder
    private func floatingDraggedWidgetOverlay(
        slot: HomeWidgetSlot,
        squareSide: CGFloat,
        wideWidth: CGFloat,
        wideHeight: CGFloat,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let isSq = (slot.size == .small)
        let isDark = isDarkResolved
        let cardW = isSq ? squareSide : wideWidth
        let cardH = isSq ? squareSide : wideHeight
        let lifted = !isDropSettling

        widgetCardBody(kind: slot.kind, isSquare: isSq, tokens: t, lang: lang)
            .padding(16)
            .frame(width: cardW, height: cardH, alignment: .topLeading)
            .clipped()
            .background(
                HomeWidgetAtmosphericBackdrop(
                    kind: slot.kind,
                    tokens: t,
                    isDark: isDark,
                    isSquare: isSq,
                    presetID: store.prayerCityPresetID
                )
            )
            .frame(width: cardW, height: cardH)
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isDark ? 0.44 : 0.92),
                                t.accent.opacity(0.40)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.25
                    )
                    .opacity(lifted ? 1.0 : 0.0)
            }
            .scaleEffect(lifted ? 1.048 : 1.0)
            .rotationEffect(.degrees(lifted ? 0.85 : 0.0))
            .shadow(
                color: Color.black.opacity(lifted ? (isDark ? 0.50 : 0.22) : 0.0),
                radius: lifted ? 22 : 0,
                x: 0,
                y: lifted ? 12 : 0
            )
            .offset(
                x: dragLiveCenterInBento.x - cardW * 0.5,
                y: dragLiveCenterInBento.y - cardH * 0.5
            )
            .allowsHitTesting(false)
            .zIndex(90)
    }

    // MARK: - Native iOS Home Screen Widgets (120Hz Direct Touch-Hold-Drag Bento Flow Layout + Jiggle Mode!)

    @ViewBuilder
    private var iosWidgetStackGridSection: some View {
        let t = theme.tokens
        let lang = store.language
        let slots = store.homeWidgetSlots
        let addWidgetLabel = L.m(
            lang,
            en: "Add Widget",
            id: "Tambah Widget",
            ms: "Tambah Widget"
        )

        VStack(alignment: .leading, spacing: 11) {
            if isEditingWidgets {
                HStack(spacing: 10) {
                    Button {
                        QuranHaptics.selection()
                        store.showStackCustomizerSheet = true
                    } label: {
                        HStack(spacing: 5.5) {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .bold))
                            Text(addWidgetLabel)
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 13)
                        .frame(height: 32)
                        .quranGlassCapsule(interactive: true)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        QuranHaptics.selection()
                        dropSettleTask?.cancel()
                        jiggleInactivityTask?.cancel()
                        withAnimation(QuranLiquidSpring.morph) {
                            draggingWidgetSlotID = nil
                            isDropSettling = false
                            isEditingWidgets = false
                        }
                    } label: {
                        Text(L.doneLabel(lang))
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(t.primaryButtonLabel)
                            .padding(.horizontal, 15)
                            .frame(height: 32)
                            .background(t.accent, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 2)
                .transition(QuranTransition.glassExpandTop)
            }

            if slots.isEmpty {
                if showEmptyCanvasAddWidgetPrompt {
                    HStack {
                        Spacer()
                        Button {
                            QuranHaptics.selection()
                            emptyCanvasPromptTask?.cancel()
                            withAnimation(QuranLiquidSpring.morph) {
                                showEmptyCanvasAddWidgetPrompt = false
                            }
                            store.showStackCustomizerSheet = true
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                Text(addWidgetLabel)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 36)
                            .quranGlassCapsule(interactive: true)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                    }
                    .padding(.vertical, 2)
                    .transition(QuranTransition.microPop)
                }
            } else {
                let gridW = max(240, widgetGridWidth)
                let layoutPlan = currentWidgetBentoPlan()

                ZStack(alignment: .topLeading) {
                    HomeBentoWidgetFlowLayout(spacing: 12) {
                        ForEach(Array(slots.enumerated()), id: \.element.id) { idx, slot in
                            let isSq = (slot.size == .small)
                            morphTrackedHomeWidget(
                                slot: slot,
                                isSquare: isSq,
                                squareSide: layoutPlan.squareSide,
                                wideHeight: layoutPlan.wideHeight,
                                phaseSeed: Double(idx) * 1.63 + 0.35,
                                tokens: t,
                                lang: lang
                            )
                            .id(slot.id)
                            .layoutValue(key: HomeBentoSlotSizeLayoutKey.self, value: slot.size)
                        }

                        if isEditingWidgets && HomeBentoWidgetFlowLayout.hasUnpairedTrailingSmallSlot(slots, containerWidth: gridW) {
                            Button {
                                QuranHaptics.selection()
                                store.showStackCustomizerSheet = true
                            } label: {
                                Color.clear
                                    .frame(width: layoutPlan.squareSide, height: layoutPlan.squareSide)
                                    .overlay {
                                        VStack(spacing: 7) {
                                            Image(systemName: "plus")
                                                .font(.system(size: 17, weight: .semibold))
                                                .foregroundStyle(t.accent)
                                                .frame(width: 34, height: 34)
                                                .background(t.accent.opacity(0.12), in: Circle())
                                            Text(addWidgetLabel)
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundStyle(t.secondaryInk)
                                        }
                                    }
                                    .background(
                                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                                            .strokeBorder(t.strongHairline, style: StrokeStyle(lineWidth: 1.1, dash: [6, 5]))
                                    )
                            }
                            .buttonStyle(.plain)
                            .layoutValue(key: HomeBentoSlotSizeLayoutKey.self, value: .small)
                            .transition(.scale(scale: 0.86).combined(with: .opacity))
                        }
                    }

                    if let draggedID = draggingWidgetSlotID,
                       let draggedSlot = slots.first(where: { $0.id == draggedID }) {
                        floatingDraggedWidgetOverlay(
                            slot: draggedSlot,
                            squareSide: layoutPlan.squareSide,
                            wideWidth: layoutPlan.wideWidth,
                            wideHeight: layoutPlan.wideHeight,
                            tokens: t,
                            lang: lang
                        )
                    }
                }
                .coordinateSpace(name: "widgetBentoSpace")
            }
        }
        .animation(QuranLiquidSpring.morph, value: isEditingWidgets)
        .animation(QuranLiquidSpring.morph, value: showEmptyCanvasAddWidgetPrompt)
    }

    private func handleEmptyReadCanvasTap() {
        if isEditingWidgets {
            dropSettleTask?.cancel()
            jiggleInactivityTask?.cancel()
            withAnimation(QuranLiquidSpring.morph) {
                draggingWidgetSlotID = nil
                isDropSettling = false
                isEditingWidgets = false
            }
        } else if store.homeWidgetSlots.isEmpty {
            if showEmptyCanvasAddWidgetPrompt {
                emptyCanvasPromptTask?.cancel()
                withAnimation(QuranLiquidSpring.morph) {
                    showEmptyCanvasAddWidgetPrompt = false
                }
            } else {
                revealEmptyCanvasAddWidgetPrompt()
            }
        }
    }

    private func revealEmptyCanvasAddWidgetPrompt() {
        QuranHaptics.selection()
        emptyCanvasPromptTask?.cancel()
        withAnimation(QuranLiquidSpring.dropletPop) {
            showEmptyCanvasAddWidgetPrompt = true
        }
        emptyCanvasPromptTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 4_500_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(QuranLiquidSpring.morph) {
                showEmptyCanvasAddWidgetPrompt = false
            }
        }
    }

    private func enterWidgetJiggleMode() {
        if !isEditingWidgets {
            QuranHaptics.soft()
            withAnimation(QuranLiquidSpring.morph) {
                isEditingWidgets = true
            }
        }
        scheduleJiggleAutoExit()
    }

    private func scheduleJiggleAutoExit() {
        jiggleInactivityTask?.cancel()
        jiggleInactivityTask = Task {
            try? await Task.sleep(nanoseconds: 4_200_000_000)
            guard !Task.isCancelled else { return }
            if isEditingWidgets && !store.showStackCustomizerSheet && draggingWidgetSlotID == nil {
                withAnimation(QuranLiquidSpring.morph) {
                    isEditingWidgets = false
                }
            }
        }
    }

    private func handleWidgetPrimaryTap(_ kind: HomeSmartWidgetKind) {
        if isEditingWidgets {
            jiggleInactivityTask?.cancel()
            QuranHaptics.selection()
            withAnimation(QuranLiquidSpring.morph) {
                isEditingWidgets = false
            }
            return
        }
        switch kind {
        case .prayerSky:
            QuranHaptics.selection()
            store.openPrayerTimesPage(focusFasting: false)
        case .lunarStreak:
            QuranHaptics.selection()
            store.selectedTab = .settings
        case .celestialLastRead:
            QuranHaptics.soft()
            store.openLastRead()
        case .dailyVerse:
            QuranHaptics.light()
            let ref = QuranDailyMuslimLibrary.verseOfTheDay()
            if let s = repository.surah(ref.surah),
               let a = repository.ayah(surah: ref.surah, ayah: ref.ayah) {
                store.openSurah(s.number, ayah: a.number, page: a.page)
            }
        case .hijriHorizon:
            QuranHaptics.selection()
            store.selectedTab = .search
        case .tasbihSanctuary:
            let nextCount = store.tasbihCount + 1
            if nextCount % 100 == 0 {
                QuranHaptics.tasbihCycleMilestone(isFullHundred: true)
            } else if nextCount % 33 == 0 {
                QuranHaptics.tasbihCycleMilestone(isFullHundred: false)
            } else {
                QuranHaptics.tasbihBeadClick()
            }
            withAnimation(QuranLiquidSpring.morph) {
                store.tasbihCount = nextCount
            }
        case .adhkar:
            QuranHaptics.selection()
            store.openAdhkar(category: AdhkarCategory.recommendedForCurrentHour())
        case .fasting:
            QuranHaptics.selection()
            store.openPrayerTimesPage(focusFasting: true)
        case .qibla:
            QuranHaptics.selection()
            store.showQiblaSheet = true
        case .khatam:
            QuranHaptics.selection()
            store.showKhatamSheet = true
        }
    }

    // MARK: - Rich Apple-Grade Widget Card Visuals (Per-Pixel Animated Nature & Celestial Scenes + Non-Intrusive Micro-Controls!)

    static func canonicalNatureSurah(for kind: HomeSmartWidgetKind, lastSurah: Int) -> Int {
        switch kind {
        case .dailyVerse:
            return QuranDailyMuslimLibrary.verseOfTheDay().surah
        case .adhkar:
            let rec = AdhkarCategory.recommendedForCurrentHour()
            let hour = Calendar.current.component(.hour, from: Date())
            if rec == .morning { return 93 } // Ad-Duha golden sunrise valley & PSF Sun
            if rec == .evening || hour >= 18 || hour < 5 { return 67 } // Al-Mulk Galactic Milky Way & twinkling stars
            return 108 // Al-Kawthar turquoise shoals & sunlit water
        case .khatam:
            return 18 // Al-Kahf sunlit emerald highland valley & drifting mist
        case .celestialLastRead:
            return max(1, min(114, lastSurah))
        default:
            return 1
        }
    }

    static func streakLunarIllumination(days: Int) -> Double {
        guard days > 0 else { return 0.14 }
        if days >= 30 {
            let cycleDay = ((days - 1) % 30) + 1
            return min(1.0, 0.30 + 0.70 * pow(Double(cycleDay) / 30.0, 0.78))
        }
        switch days {
        case 1...3: return 0.18 + Double(days) * 0.06
        case 4...7: return 0.38 + Double(days - 4) * 0.05
        case 8...14: return 0.60 + Double(days - 8) * 0.045
        default: return min(1.0, 0.88 + Double(days - 14) * 0.008)
        }
    }

    static func streakLunarPhaseName(days: Int, lang: AppLanguage) -> String {
        let illum = streakLunarIllumination(days: days)
        if days == 0 {
            return L.m(lang, en: "New Moon", id: "Bulan Baru", ms: "Anak Bulan")
        } else if illum < 0.44 {
            return L.m(lang, en: "Waxing Crescent", id: "Hilal Sabit", ms: "Hilal Sabit")
        } else if illum < 0.64 {
            return L.m(lang, en: "First Quarter", id: "Paruh Pertama", ms: "Suku Pertama")
        } else if illum < 0.96 {
            return L.m(lang, en: "Waxing Gibbous", id: "Cembung Purnama", ms: "Cembung Purnama")
        } else {
            return L.m(lang, en: "Full Moon", id: "Purnama", ms: "Purnama")
        }
    }

    @ViewBuilder
    private func widgetCardBody(
        kind: HomeSmartWidgetKind,
        isSquare: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isPaused: Bool = false
    ) -> some View {
        let effectivePaused = isPaused || areHomeAmbientWidgetsPaused
        switch kind {
        case .prayerSky:
            prayerSkyWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        case .lunarStreak:
            lunarStreakWidgetBody(isSquare: isSquare, lang: lang)
        case .celestialLastRead:
            celestialLastReadWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        case .dailyVerse:
            dailyVerseWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        case .hijriHorizon:
            hijriHorizonWidgetBody(isSquare: isSquare, lang: lang)
        case .tasbihSanctuary:
            tasbihSanctuaryWidgetBody(isSquare: isSquare, lang: lang)
        case .adhkar:
            adhkarWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        case .fasting:
            fastingWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        case .qibla:
            QuranLiveInAppQiblaWidgetView(
                isSquare: isSquare,
                tokens: t,
                lang: lang,
                presetID: store.prayerCityPresetID,
                timeZone: currentTimeZone,
                isPaused: effectivePaused
            )
        case .khatam:
            khatamWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        }
    }

    private func lunarStreakWidgetBody(isSquare: Bool, lang: AppLanguage) -> some View {
        let days = store.streakDays
        let cycleDay = days > 0 ? (((days - 1) % 30) + 1) : 0
        let arc = max(0.06, min(1.0, Double(cycleDay) / 30.0))
        let phaseName = Self.streakLunarPhaseName(days: days, lang: lang)
        let todayPillars = store.todayCompletedHabitPillarsCount
        let skyPrimary = Color.white
        let skySecondary = Color.white.opacity(0.82)
        let lunarGold = Color(red: 1.00, green: 0.92, blue: 0.72)

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L.m(lang, en: "Lunar Streak", id: "Streak Bulan", ms: "Streak Bulan"))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)
                        .padding(.trailing, 58)

                    Spacer(minLength: 6)

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(days)")
                            .font(.system(size: 29, weight: .bold, design: .rounded).monospacedDigit())
                            .tracking(-0.8)
                            .foregroundStyle(skyPrimary)
                        Text(L.daysUnit(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(skySecondary)
                    }

                    Text(phaseName)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(lunarGold)
                        .lineLimit(1)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.18))
                            Capsule()
                                .fill(lunarGold)
                                .frame(width: max(8, geo.size.width * arc))
                        }
                    }
                    .frame(height: 3.5)
                    .padding(.top, 2)
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.m(lang, en: "Lunar Consistency", id: "Konsistensi Bulan", ms: "Konsistensi Bulan"))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(skySecondary)
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(days)")
                                .font(.system(size: 31, weight: .bold, design: .rounded).monospacedDigit())
                                .tracking(-0.8)
                                .foregroundStyle(skyPrimary)
                            Text("\(L.daysUnit(lang)) · \(phaseName)")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(lunarGold)
                                .lineLimit(1)
                        }
                    }
                    .padding(.trailing, 108)

                    Spacer(minLength: 6)

                    HStack(spacing: 10) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.18))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(red: 0.76, green: 0.86, blue: 1.0), lunarGold],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(10, geo.size.width * arc))
                            }
                        }
                        .frame(height: 4)

                        Text(L.m(lang, en: "\(todayPillars)/5 today", id: "\(todayPillars)/5 hari ini", ms: "\(todayPillars)/5 hari ini"))
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(skyPrimary.opacity(0.92))
                            .padding(.horizontal, 9)
                            .frame(height: 22)
                            .background(Color.white.opacity(0.15), in: Capsule(style: .continuous))
                    }
                }
            }
        }
        .shadow(color: Color.black.opacity(0.38), radius: 4, x: 0, y: 1.5)
    }

    private func hijriHorizonWidgetBody(isSquare: Bool, lang: AppLanguage) -> some View {
        let now = Date()
        let hComps = store.hijriComponents(for: now)
        let hDay = store.hijriDayNumber(date: now)
        let hMonth = QuranStore.canonicalHijriMonthName(hComps.month ?? 1, short: isSquare, language: lang)
        let hYear = L.hijriYearFormatted(lang, hComps.year ?? 1448)
        let dayCtx = store.islamicDayContext(for: now)
        let skyPrimary = Color.white
        let skySecondary = Color.white.opacity(0.80)
        let desertGold = Color(red: 1.00, green: 0.89, blue: 0.65)

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 3) {
                    Text(hYear)
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(skySecondary)
                        .padding(.trailing, 58)

                    Spacer(minLength: 6)

                    Text("\(hDay)")
                        .font(.system(size: 31, weight: .bold, design: .rounded).monospacedDigit())
                        .tracking(-0.9)
                        .foregroundStyle(skyPrimary)

                    Text(hMonth)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(desertGold)
                        .lineLimit(1)

                    if let label = dayCtx?.label, !label.isEmpty {
                        Text(label)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(skySecondary)
                            .lineLimit(1)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text(hYear)
                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(skySecondary)
                        .padding(.trailing, 108)

                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(hDay)")
                            .font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit())
                            .tracking(-0.9)
                            .foregroundStyle(skyPrimary)

                        Text(hMonth)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(desertGold)
                            .lineLimit(1)
                    }
                    .padding(.trailing, 104)

                    Spacer(minLength: 4)

                    HStack(spacing: 8) {
                        Text(
                            dayCtx?.label
                                ?? L.m(lang, en: "Starlit Desert Horizon", id: "Ufuk Malam Hijriah", ms: "Ufuk Malam Hijrah")
                        )
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)

                        Spacer(minLength: 4)

                        Text(L.m(lang, en: "Calendar ›", id: "Kalender ›", ms: "Kalendar ›"))
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(skyPrimary.opacity(0.92))
                            .padding(.horizontal, 9.5)
                            .frame(height: 22)
                            .background(Color.white.opacity(0.15), in: Capsule(style: .continuous))
                    }
                }
            }
        }
        .shadow(color: Color.black.opacity(0.38), radius: 4, x: 0, y: 1.5)
    }

    private func celestialLastReadWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let sNum = store.lastRead?.surahNumber ?? 1
        let aNum = store.lastRead?.ayahNumber ?? 1
        let pageNum = store.lastRead?.page ?? 1
        let s = repository.surah(sNum)
        let zone = QuranSurahAtmosphereBackground.adaptiveZoneContrast(
            surahNumber: sNum,
            isDark: isDarkResolved,
            tokens: t
        )
        let titleText = store.isTranslationOnlyActive
            ? (s?.meaning(for: lang) ?? "Al-Fatihah")
            : (s?.name ?? "Al-Fatihah")

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L.lastRead(lang))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(zone.eyebrowInk)
                        .shadow(color: zone.eyebrowShadow, radius: 3, x: 0, y: 1)
                        .padding(.trailing, 54)

                    Spacer(minLength: 6)

                    Text(titleText)
                        .font(.system(size: 17.5, weight: .bold))
                        .tracking(-0.3)
                        .foregroundStyle(zone.titleInk)
                        .lineLimit(1)
                        .shadow(color: zone.midLeftShadow, radius: 3.5, x: 0, y: 1)

                    HStack(alignment: .center, spacing: 6) {
                        Text("\(L.verse(lang)) \(aNum) · \(L.pageShort(lang)) \(pageNum)")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(zone.bottomDetailInk)
                            .shadow(color: zone.bottomDetailShadow, radius: 3, x: 0, y: 1)
                            .lineLimit(1)

                        Spacer(minLength: 2)

                        Image(systemName: "chevron.right")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(zone.actionIconInk)
                            .frame(width: 22, height: 22)
                            .background(zone.actionPlatterFill, in: Circle())
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("\(L.lastRead(lang)) · \(L.juzNumber(lang, s?.startJuz ?? 1))")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(zone.eyebrowInk)
                            .shadow(color: zone.eyebrowShadow, radius: 3, x: 0, y: 1)
                        Spacer()
                    }
                    .padding(.trailing, 102)

                    Text(titleText)
                        .font(.system(size: 20, weight: .bold))
                        .tracking(-0.35)
                        .foregroundStyle(zone.titleInk)
                        .lineLimit(1)
                        .shadow(color: zone.midLeftShadow, radius: 3.5, x: 0, y: 1)
                        .padding(.trailing, 92)

                    Spacer(minLength: 6)

                    HStack(alignment: .center, spacing: 8) {
                        Text("\(L.verse(lang)) \(aNum) · \(L.pageShort(lang)) \(pageNum)")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(zone.bottomDetailInk)
                            .shadow(color: zone.bottomDetailShadow, radius: 3, x: 0, y: 1)

                        Spacer(minLength: 4)

                        if let arabicName = s?.arabicName, !store.isTranslationOnlyActive {
                            Text(arabicName)
                                .font(store.arabicFontChoice.swiftUIFont(size: 17))
                                .foregroundStyle(zone.arabicCalligraphyInk)
                                .shadow(color: zone.arabicShadow, radius: 3, x: 0, y: 1)
                        }

                        HStack(spacing: 3.5) {
                            Text(L.continueLabel(lang))
                                .font(.system(size: 11, weight: .semibold))
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .bold))
                        }
                        .foregroundStyle(zone.actionLabelInk)
                        .padding(.horizontal, 10)
                        .frame(height: 24)
                        .background(zone.actionPlatterFill, in: Capsule(style: .continuous))
                    }
                }
            }
        }
    }

    private func tasbihSanctuaryWidgetBody(isSquare: Bool, lang: AppLanguage) -> some View {
        let count = store.tasbihCount
        let cycle = count % 33
        let frac = cycle == 0 && count > 0 ? 1.0 : Double(cycle) / 33.0
        let skyPrimary = Color.white
        let skySecondary = Color.white.opacity(0.82)
        let aquaGold = Color(red: 0.98, green: 0.91, blue: 0.70)

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L.tasbihTitle(lang))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(skySecondary)
                        .padding(.trailing, 58)

                    Spacer(minLength: 4)

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(count)")
                            .font(.system(size: 29, weight: .bold, design: .rounded).monospacedDigit())
                            .tracking(-0.8)
                            .foregroundStyle(skyPrimary)
                            .contentTransition(.numericText())
                        Text("/33")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(aquaGold)
                    }

                    HStack(spacing: 6) {
                        Text(L.m(lang, en: "Tap anywhere", id: "Ketuk hitung", ms: "Ketik kira"))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(skySecondary)
                            .lineLimit(1)

                        Spacer(minLength: 2)

                        if !isEditingWidgets && count > 0 {
                            Button {
                                QuranHaptics.light()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.tasbihCount = 0
                                }
                            } label: {
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(skyPrimary.opacity(0.85))
                                    .frame(width: 21, height: 21)
                                    .background(Color.white.opacity(0.16), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.18))
                            Capsule()
                                .fill(aquaGold)
                                .frame(width: max(6, geo.size.width * max(0.05, frac)))
                        }
                    }
                    .frame(height: 3.2)
                    .padding(.top, 2)
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                            .font(store.arabicFontChoice.swiftUIFont(size: 16.5))
                            .foregroundStyle(skyPrimary.opacity(0.95))
                            .lineLimit(1)
                        Text(L.m(lang, en: "Tap card to count dhikr", id: "Ketuk kartu untuk hitung dzikir", ms: "Ketik kad untuk kira zikir"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(skySecondary)
                            .lineLimit(1)
                    }
                    .padding(.trailing, 108)

                    Spacer(minLength: 6)

                    HStack(alignment: .center, spacing: 10) {
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text("\(count)")
                                .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                                .tracking(-0.8)
                                .foregroundStyle(skyPrimary)
                                .contentTransition(.numericText())
                            Text("(\(cycle)/33)")
                                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(aquaGold)
                        }

                        Spacer(minLength: 4)

                        if !isEditingWidgets {
                            if count > 0 {
                                Button {
                                    QuranHaptics.light()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.tasbihCount = 0
                                    }
                                } label: {
                                    Image(systemName: "arrow.counterclockwise")
                                        .font(.system(size: 9.5, weight: .bold))
                                        .foregroundStyle(skyPrimary.opacity(0.88))
                                        .frame(width: 23, height: 23)
                                        .background(Color.white.opacity(0.15), in: Circle())
                                }
                                .buttonStyle(.plain)
                            }

                            Button {
                                QuranHaptics.selection()
                                store.openAdhkar(category: AdhkarCategory.recommendedForCurrentHour())
                            } label: {
                                Text(L.adhkarTitle(lang) + " ›")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(skyPrimary.opacity(0.92))
                                    .padding(.horizontal, 9.5)
                                    .frame(height: 23)
                                    .background(Color.white.opacity(0.16), in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .shadow(color: Color.black.opacity(0.38), radius: 4, x: 0, y: 1.5)
    }

    private func prayerSkyWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let now = Date()
        let snap = QuranPrayerCalculator.snapshot(now: now, presetID: store.prayerCityPresetID, deviceTimeZone: currentTimeZone)
        let skyPrimary = Color.white
        let skySecondary = Color.white.opacity(0.82)
        let skyGold = Color(red: 1.00, green: 0.90, blue: 0.66)
        let pearlInk = Color(red: 0.08, green: 0.11, blue: 0.18)
        let obligatory: [PrayerKind] = [.fajr, .dhuhr, .asr, .maghrib, .isha]
        let nextKind = snap.nextPrayer.kind
        let activeEnteredKind = snap.todayEntries
            .filter { $0.kind.isObligatory && now >= $0.time }
            .last?.kind
        let completedToday = store.worshipEntry(for: now).completedPrayers

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 3) {
                    // Left-column header leaves the entire upper-right 64pt sky window 100% clear for the rotating Moon / Sun!
                    VStack(alignment: .leading, spacing: 2) {
                        Text(snap.preset.cityName)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(skySecondary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.78)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(nextKind.title(for: lang))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(skyGold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }
                    .padding(.trailing, 62)

                    Spacer(minLength: 6)

                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text(snap.formattedTime(snap.nextPrayer.time))
                            .font(.system(size: 26, weight: .bold).monospacedDigit())
                            .tracking(-0.8)
                            .foregroundStyle(skyPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)

                        Spacer(minLength: 2)

                        if !isEditingWidgets, let activeKind = activeEnteredKind {
                            let activeDone = completedToday.contains(activeKind.rawValue)
                            Button {
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.toggleWorshipPrayer(activeKind.rawValue, for: now)
                                }
                            } label: {
                                HStack(spacing: 3) {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 8.5, weight: .bold))
                                    Text(activeKind.shortLabel(for: lang))
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .lineLimit(1)
                                }
                                .foregroundStyle(activeDone ? pearlInk : skyPrimary.opacity(0.92))
                                .padding(.horizontal, 7)
                                .frame(height: 22)
                                .background(
                                    activeDone ? Color.white.opacity(0.92) : Color.white.opacity(0.19),
                                    in: Capsule(style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text(snap.formattedCountdown)
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.20))
                            Capsule()
                                .fill(skyGold)
                                .frame(width: max(8, geo.size.width * min(1.0, max(0.06, snap.progress))))
                        }
                    }
                    .frame(height: 3.5)
                    .padding(.top, 2)
                }
                .shadow(color: Color.black.opacity(0.36), radius: 4, x: 0, y: 1.5)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    // Left-aligned Prayer Header leaves the entire upper-right 114pt sky window unobstructed for the 3D Moon / Sun!
                    VStack(alignment: .leading, spacing: 2.5) {
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text(snap.preset.cityName)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(skySecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)

                            Text("· \(snap.formattedCountdown)")
                                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                .foregroundStyle(skyGold)
                                .lineLimit(1)
                        }

                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(nextKind.title(for: lang))
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(skyGold)
                                .lineLimit(1)

                            Text(snap.formattedTime(snap.nextPrayer.time))
                                .font(.system(size: 25, weight: .bold).monospacedDigit())
                                .tracking(-0.8)
                                .foregroundStyle(skyPrimary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.trailing, 108)
                    .shadow(color: Color.black.opacity(0.36), radius: 4, x: 0, y: 1.5)

                    Spacer(minLength: 18)

                    // Sleek Low-Profile Translucent 5-Prayer Log Dock (Strictly Time-Disciplined & Never Covers the Moon!)
                    HStack(spacing: 4.5) {
                        ForEach(obligatory) { pKind in
                            let done = completedToday.contains(pKind.rawValue)
                            let isNext = (pKind == nextKind)
                            let hasEntered = snap.todayEntries.first(where: { $0.kind == pKind }).map { now >= $0.time } ?? false
                            let isLockedUpcoming = (!done && !hasEntered)

                            Button {
                                guard !isEditingWidgets else { return }
                                guard !isLockedUpcoming else {
                                    QuranHaptics.light()
                                    store.showToast(
                                        L.m(
                                            lang,
                                            en: "\(pKind.title(for: lang)) time has not arrived yet",
                                            id: "Waktu \(pKind.title(for: lang)) belum tiba",
                                            ms: "Waktu \(pKind.title(for: lang)) belum masuk"
                                        )
                                    )
                                    return
                                }
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.toggleWorshipPrayer(pKind.rawValue, for: now)
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    if done {
                                        ZStack {
                                            Circle()
                                                .fill(Color.white.opacity(0.94))
                                                .frame(width: 13.5, height: 13.5)
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 7.5, weight: .black))
                                                .foregroundStyle(pearlInk)
                                        }
                                    } else {
                                        Circle()
                                            .fill(isNext ? skyGold : skyPrimary.opacity(hasEntered ? 0.42 : 0.20))
                                            .frame(width: isNext ? 5.0 : 3.8, height: isNext ? 5.0 : 3.8)
                                    }

                                    Text(pKind.shortLabel(for: lang))
                                        .font(.system(size: 10.5, weight: (done || isNext || hasEntered) ? .semibold : .medium))
                                        .foregroundStyle(done ? skyPrimary : (isNext ? skyGold : skySecondary.opacity(hasEntered ? 0.92 : 0.48)))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                }
                                .padding(.horizontal, 4)
                                .frame(maxWidth: .infinity)
                                .frame(height: 29)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(done ? Color.white.opacity(0.22) : (isNext ? Color.white.opacity(0.11) : Color.clear))
                                )
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(
                                            done ? Color.white.opacity(0.42) : (isNext ? skyGold.opacity(0.42) : Color.clear),
                                            lineWidth: 0.65
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3)
                    .background(
                        Capsule(style: .continuous)
                            .fill(Color.black.opacity(0.20))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.6)
                    )
                }
            }
        }
    }

    private func dailyVerseWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let ref = QuranDailyMuslimLibrary.verseOfTheDay()
        let s = repository.surah(ref.surah)
        let a = repository.ayah(surah: ref.surah, ayah: ref.ayah)
        let surahTitle = store.isTranslationOnlyActive ? (s?.meaning(for: lang) ?? "Al-Fatihah") : (s?.name ?? "Al-Fatihah")
        let zone = QuranSurahAtmosphereBackground.adaptiveZoneContrast(
            surahNumber: ref.surah,
            isDark: isDarkResolved,
            tokens: t
        )

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 6) {
                        Text(s.map { "\($0.number):\(a?.number ?? 1)" } ?? "1:1")
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(zone.actionLabelInk)
                            .padding(.horizontal, 8)
                            .frame(height: 21)
                            .background(zone.actionPlatterFill, in: Capsule())
                        Spacer()
                    }
                    .padding(.trailing, 46)

                    Spacer(minLength: 6)

                    if let a {
                        VStack(alignment: .leading, spacing: 4.5) {
                            QuranArabicText(
                                text: a.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: 16.5),
                                color: zone.arabicCalligraphyInk,
                                lineSpacing: 2.0,
                                lineLimit: 2
                            )
                            .shadow(color: zone.arabicShadow, radius: 3, x: 0, y: 1)

                            Text(a.translation(for: lang))
                                .font(.system(size: 11.2, weight: .medium))
                                .foregroundStyle(zone.titleInk.opacity(0.92))
                                .lineLimit(2)
                                .lineSpacing(1.5)
                                .shadow(color: zone.midLeftShadow, radius: 3, x: 0, y: 1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    // Clean Unobtrusive Header (Leaves Upper-Right Celestial Sky Open!)
                    HStack(alignment: .center, spacing: 7) {
                        if let s, let a {
                            Text("\(surahTitle) · \(s.number):\(a.number)")
                                .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(zone.actionLabelInk)
                                .padding(.horizontal, 8.5)
                                .frame(height: 21)
                                .background(zone.actionPlatterFill, in: Capsule())
                                .lineLimit(1)
                        }

                        if let s, let a, !isEditingWidgets {
                            HStack(spacing: 5) {
                                Button {
                                    QuranHaptics.selection()
                                    dailyTafsirTarget = TafsirSheetTarget(surah: s, initialAyahNumber: a.number)
                                } label: {
                                    QuranTafsirModeIcon(size: 11.5, strokeWidth: 1.72)
                                        .foregroundStyle(zone.actionIconInk)
                                        .frame(width: 23, height: 23)
                                        .background(zone.actionPlatterFill, in: Circle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    QuranHaptics.selection()
                                    store.startNoteWithQuote(surah: s, ayah: a)
                                } label: {
                                    Image(systemName: "pencil.line")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(zone.actionIconInk)
                                        .frame(width: 23, height: 23)
                                        .background(zone.actionPlatterFill, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Spacer(minLength: 4)
                    }
                    .padding(.trailing, 72)

                    Spacer(minLength: 6)

                    if let a {
                        VStack(alignment: .leading, spacing: 5.5) {
                            QuranArabicText(
                                text: a.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: 18),
                                color: zone.arabicCalligraphyInk,
                                lineSpacing: 2.5,
                                lineLimit: 2
                            )
                            .shadow(color: zone.arabicShadow, radius: 3.5, x: 0, y: 1)

                            Text(a.translation(for: lang))
                                .font(.system(size: 11.8, weight: .medium))
                                .foregroundStyle(zone.titleInk.opacity(0.93))
                                .lineLimit(2)
                                .lineSpacing(1.8)
                                .shadow(color: zone.midLeftShadow, radius: 3, x: 0, y: 1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    Spacer(minLength: 2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
    }

    private func adhkarWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let rec = AdhkarCategory.recommendedForCurrentHour()
        let items = QuranDailyMuslimLibrary.entries(for: rec)
        let total = max(1, items.count)
        let completed = items.filter { (store.adhkarCountsToday[$0.id] ?? 0) >= $0.targetCount }.count
        let frac = Double(completed) / Double(total)
        let sceneSurah = Self.canonicalNatureSurah(for: .adhkar, lastSurah: 1)
        let zone = QuranSurahAtmosphereBackground.adaptiveZoneContrast(
            surahNumber: sceneSurah,
            isDark: isDarkResolved,
            tokens: t
        )

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center, spacing: 6) {
                        Text("\(completed)/\(items.count)")
                            .font(.system(size: 10, weight: .bold).monospacedDigit())
                            .foregroundStyle(zone.actionLabelInk)
                            .padding(.horizontal, 8)
                            .frame(height: 21)
                            .background(zone.actionPlatterFill, in: Capsule())
                        Spacer()
                    }
                    .padding(.trailing, 48)

                    Spacer(minLength: 0)

                    Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                        .font(store.arabicFontChoice.swiftUIFont(size: 15.5))
                        .foregroundStyle(zone.arabicCalligraphyInk)
                        .shadow(color: zone.arabicShadow, radius: 3, x: 0, y: 1)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .environment(\.layoutDirection, .rightToLeft)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(rec.title(for: lang))
                            .font(.system(size: 16, weight: .bold))
                            .tracking(-0.3)
                            .foregroundStyle(zone.titleInk)
                            .shadow(color: zone.midLeftShadow, radius: 3, x: 0, y: 1)
                            .lineLimit(1)

                        Text("\(L.adhkarTitle(lang)) · \(L.tasbihTitle(lang)) \(store.tasbihCount)")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(zone.bottomDetailInk)
                            .shadow(color: zone.bottomDetailShadow, radius: 3, x: 0, y: 1)
                            .lineLimit(1)
                    }
                }
            } else {
                HStack(alignment: .bottom, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L.m(lang, en: "Adhkar & Du'a", id: "Dzikir & Doa", ms: "Zikir & Doa"))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(zone.eyebrowInk)
                            .shadow(color: zone.eyebrowShadow, radius: 3, x: 0, y: 1)

                        Spacer(minLength: 4)

                        Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                            .font(store.arabicFontChoice.swiftUIFont(size: 17))
                            .foregroundStyle(zone.arabicCalligraphyInk)
                            .shadow(color: zone.arabicShadow, radius: 3, x: 0, y: 1)
                            .lineLimit(1)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(
                                L.m(
                                    lang,
                                    en: "\(rec.title(for: lang)) Adhkar",
                                    id: "Dzikir \(rec.title(for: lang))",
                                    ms: "Zikir \(rec.title(for: lang))"
                                )
                            )
                            .font(.system(size: 17, weight: .bold))
                            .tracking(-0.3)
                            .foregroundStyle(zone.titleInk)
                            .shadow(color: zone.midLeftShadow, radius: 3, x: 0, y: 1)
                            .lineLimit(1)

                            Text(
                                L.m(
                                    lang,
                                    en: "\(completed) of \(items.count) completed · Tasbih \(store.tasbihCount)",
                                    id: "\(completed) dari \(items.count) selesai · Tasbih \(store.tasbihCount)",
                                    ms: "\(completed) daripada \(items.count) selesai · Tasbih \(store.tasbihCount)"
                                )
                            )
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(zone.bottomDetailInk)
                            .shadow(color: zone.bottomDetailShadow, radius: 3, x: 0, y: 1)
                            .lineLimit(1)
                        }
                    }
                    .frame(maxHeight: .infinity, alignment: .leading)

                    Spacer(minLength: 4)

                    ZStack {
                        Circle().stroke(zone.actionPlatterFill, lineWidth: 3.5)
                        Circle()
                            .trim(from: 0, to: max(0.08, frac))
                            .stroke(zone.actionLabelInk, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(completed)/\(items.count)")
                            .font(.system(size: 11, weight: .bold).monospacedDigit())
                            .foregroundStyle(zone.titleInk)
                    }
                    .frame(width: 44, height: 44)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func fastingWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let now = Date()
        let inRamadan = store.isHijriRamadan(date: now)
        let snap = QuranPrayerCalculator.snapshot(now: now, presetID: store.prayerCityPresetID, deviceTimeZone: currentTimeZone)
        let ctx = store.islamicDayContext(for: now)
        let fasted = store.isDateFasted(now)
        let dayProg = snap.fastingDayProgress(at: now) ?? 0.0
        let fastingWord = L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食")
        let skyPrimary = Color.white
        let skySecondary = Color.white.opacity(0.82)
        let skyGold = Color(red: 1.00, green: 0.90, blue: 0.66)
        let pearlInk = Color(red: 0.08, green: 0.11, blue: 0.18)

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 4) {
                    // Left-aligned title keeps the upper-right 64pt sky window 100% unobstructed for the rotating Moon / Sun!
                    Text(
                        inRamadan
                            ? L.ramadanTitle(lang)
                            : (ctx?.isSunnahFast == true
                                ? L.m(lang, en: "Sunnah Fast", id: "Puasa Sunnah", ms: "Puasa Sunat")
                                : fastingWord)
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(skyGold)
                    .lineLimit(2)
                    .minimumScaleFactor(0.80)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, 62)

                    Spacer(minLength: 6)

                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text(snap.formattedTime(snap.maghribTime))
                            .font(.system(size: 26, weight: .bold).monospacedDigit())
                            .tracking(-0.8)
                            .foregroundStyle(skyPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)

                        Spacer(minLength: 2)

                        if !isEditingWidgets && ctx?.isFastingForbidden != true {
                            let canLogFastNow = fasted || (now >= snap.imsakTime)
                            Button {
                                guard canLogFastNow else {
                                    QuranHaptics.light()
                                    store.showToast(
                                        L.m(
                                            lang,
                                            en: "Fasting log opens at Imsak (\(snap.formattedTime(snap.imsakTime)))",
                                            id: "Log puasa dibuka saat Imsak (\(snap.formattedTime(snap.imsakTime)))",
                                            ms: "Log puasa dibuka ketika Imsak (\(snap.formattedTime(snap.imsakTime)))"
                                        )
                                    )
                                    return
                                }
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.toggleFastLogged(for: now)
                                }
                            } label: {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(fasted ? pearlInk : skyPrimary.opacity(canLogFastNow ? 0.88 : 0.42))
                                    .frame(width: 24, height: 22)
                                    .background(
                                        fasted ? Color.white.opacity(0.92) : Color.white.opacity(canLogFastNow ? 0.18 : 0.09),
                                        in: Capsule(style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text("\(L.imsakLabel(lang)) \(snap.formattedTime(snap.imsakTime)) · \(L.maghribLabel(lang))")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(skySecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.20))
                            Capsule()
                                .fill(fasted ? Color.white : skyGold)
                                .frame(width: max(8, geo.size.width * max(0.08, dayProg)))
                        }
                    }
                    .frame(height: 3.5)
                    .padding(.top, 2)
                }
                .shadow(color: Color.black.opacity(0.36), radius: 4, x: 0, y: 1.5)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    // Left-aligned header & times keep the upper-right 114pt sky window 100% clear for the rotating Moon / Sun!
                    Text(
                        inRamadan
                            ? L.m(
                                lang,
                                en: "Ramadan Day \(store.hijriDayNumber(date: now))",
                                id: "Ramadhan Hari ke-\(store.hijriDayNumber(date: now))",
                                ms: "Ramadan Hari ke-\(store.hijriDayNumber(date: now))"
                            )
                            : (ctx?.label
                                ?? L.m(
                                    lang,
                                    en: "Fasting Schedule",
                                    id: "Jadwal Puasa",
                                    ms: "Jadual Puasa"
                                ))
                    )
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(skyGold)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
                    .padding(.trailing, 108)
                    .shadow(color: Color.black.opacity(0.36), radius: 3, x: 0, y: 1)

                    Spacer(minLength: 0)

                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(L.imsakLabel(lang))
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(skySecondary)
                            Text(snap.formattedTime(snap.imsakTime))
                                .font(.system(size: 22, weight: .bold).monospacedDigit())
                                .tracking(-0.6)
                                .foregroundStyle(skyPrimary)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text(L.maghribLabel(lang))
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(skyGold)
                            Text(snap.formattedTime(snap.maghribTime))
                                .font(.system(size: 22, weight: .bold).monospacedDigit())
                                .tracking(-0.6)
                                .foregroundStyle(skyPrimary)
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(.trailing, 96)
                    .shadow(color: Color.black.opacity(0.36), radius: 4, x: 0, y: 1.5)

                    HStack(alignment: .center, spacing: 10) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.20))
                                Capsule()
                                    .fill(fasted ? Color.white : skyGold)
                                    .frame(width: max(8, geo.size.width * max(0.08, dayProg)))
                            }
                        }
                        .frame(height: 4)

                        if !isEditingWidgets && ctx?.isFastingForbidden != true {
                            let canLogFastNow = fasted || (now >= snap.imsakTime)
                            Button {
                                guard canLogFastNow else {
                                    QuranHaptics.light()
                                    store.showToast(
                                        L.m(
                                            lang,
                                            en: "Fasting log opens at Imsak (\(snap.formattedTime(snap.imsakTime)))",
                                            id: "Log puasa dibuka saat Imsak (\(snap.formattedTime(snap.imsakTime)))",
                                            ms: "Log puasa dibuka ketika Imsak (\(snap.formattedTime(snap.imsakTime)))"
                                        )
                                    )
                                    return
                                }
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.toggleFastLogged(for: now)
                                }
                            } label: {
                                HStack(spacing: 4.5) {
                                    Image(systemName: fasted ? "checkmark" : "moon.stars")
                                        .font(.system(size: 9.5, weight: .bold))
                                    Text(fasted ? fastingWord : L.m(lang, en: "Mark Fast", id: "Tandai", ms: "Tandai"))
                                        .font(.system(size: 11, weight: .semibold))
                                }
                                .foregroundStyle(fasted ? pearlInk : skyPrimary.opacity(canLogFastNow ? 1.0 : 0.45))
                                .padding(.horizontal, 11)
                                .frame(height: 24)
                                .background(
                                    fasted ? Color.white.opacity(0.92) : Color.white.opacity(canLogFastNow ? 0.17 : 0.09),
                                    in: Capsule(style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func khatamWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let todayDone = store.readPagesToday.count
        let goal = max(1, store.dailyPageGoal)
        let frac = min(1.0, Double(todayDone) / Double(goal))
        let zone = QuranSurahAtmosphereBackground.adaptiveZoneContrast(
            surahNumber: 18,
            isDark: isDarkResolved,
            tokens: t
        )

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center) {
                        Text(store.khatamPercentText)
                            .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(zone.actionLabelInk)
                            .padding(.horizontal, 8)
                            .frame(height: 21)
                            .background(zone.actionPlatterFill, in: Capsule())
                        Spacer()
                    }
                    .padding(.trailing, 46)

                    Spacer(minLength: 0)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(todayDone) / \(goal) \(L.pagesUnit(lang))")
                            .font(.system(size: 18, weight: .bold).monospacedDigit())
                            .tracking(-0.4)
                            .foregroundStyle(zone.titleInk)
                            .shadow(color: zone.midLeftShadow, radius: 3, x: 0, y: 1)

                        Text("\(L.khatam(lang)) · \(store.readPagesAllTime.count)/604 \(L.pagesUnit(lang))")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(zone.bottomDetailInk)
                            .shadow(color: zone.bottomDetailShadow, radius: 3, x: 0, y: 1)
                            .lineLimit(1)
                    }
                }
            } else {
                HStack(alignment: .bottom, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(
                            L.m(
                                lang,
                                en: "Khatam Pace",
                                id: "Progres Khatam",
                                ms: "Progres Khatam"
                            )
                        )
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(zone.eyebrowInk)
                        .shadow(color: zone.eyebrowShadow, radius: 3, x: 0, y: 1)

                        Spacer(minLength: 0)

                        Text("\(todayDone) / \(goal) \(L.pagesFull(lang))")
                            .font(.system(size: 19, weight: .bold).monospacedDigit())
                            .foregroundStyle(zone.titleInk)
                            .shadow(color: zone.midLeftShadow, radius: 3, x: 0, y: 1)

                        Text("\(store.readPagesAllTime.count) / 604 \(L.pagesFull(lang)) (\(store.khatamPercentText))")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(zone.bottomDetailInk)
                            .shadow(color: zone.bottomDetailShadow, radius: 3, x: 0, y: 1)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    ZStack {
                        Circle().stroke(zone.actionPlatterFill, lineWidth: 4.0)
                        Circle()
                            .trim(from: 0, to: max(0.08, frac))
                            .stroke(zone.actionLabelInk, style: StrokeStyle(lineWidth: 4.0, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text(store.khatamPercentText)
                            .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(zone.titleInk)
                    }
                    .frame(width: 46, height: 46)
                }
            }
        }
    }

    // MARK: - Single Unified Morphing [Surah | Juz] + Category Filter Row (Pages Removed!)

    private var browseAndFilterRow: some View {
        let t = theme.tokens
        let lang = store.language
        let totalCount = repository.surahs.count
        let makkiCount = repository.makkiyahSurahs.count
        let madaniCount = repository.madaniyahSurahs.count
        let sajdahCount = repository.sajdahSurahs.count
        let visibleModes: [BrowseMode] = [.surah, .juz]

        return HStack(spacing: 10) {
            QuranSegmentedPillTrack {
                ForEach(visibleModes) { mode in
                    let isSelected = (pillVisualBrowseMode == mode)
                    Button {
                        guard browseMode != mode || pillVisualBrowseMode != mode else { return }
                        QuranHaptics.selection()
                        // 120Hz silky pill morph ONLY on the pill track; 0.0ms instant list swap (zero 114-row spring layout hitch!)
                        withAnimation(.spring(duration: 0.24, bounce: 0.08)) {
                            pillVisualBrowseMode = mode
                        }
                        var tx = Transaction()
                        tx.disablesAnimations = true
                        withTransaction(tx) {
                            browseMode = mode
                        }
                    } label: {
                        Text(mode.title(for: lang))
                            .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk)
                            .lineLimit(1)
                            .padding(.horizontal, 8)
                            .frame(maxWidth: .infinity)
                            .frame(height: 32)
                            .modifier(ActiveGlassPillModifier(isActive: isSelected, id: "browseSeg", namespace: browseNamespace))
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: pillVisualBrowseMode == .surah ? 138 : .infinity)

            if pillVisualBrowseMode == .surah {
                QuranScrollablePillTrack(bleedLeading: 2, bleedTrailing: 18, featherWidth: 20) {
                    HStack(spacing: 6) {
                        ForEach(SurahFilter.allCases) { f in
                            let isSelected = (pillVisualSurahFilter == f)
                            let count: Int = {
                                switch f {
                                case .all: return totalCount
                                case .makkiyah: return makkiCount
                                case .madaniyah: return madaniCount
                                case .sajdah: return sajdahCount
                                }
                            }()

                            Button {
                                guard surahFilter != f || pillVisualSurahFilter != f else { return }
                                QuranHaptics.selection()
                                withAnimation(.spring(duration: 0.22, bounce: 0.06)) {
                                    pillVisualSurahFilter = f
                                }
                                var tx = Transaction()
                                tx.disablesAnimations = true
                                withTransaction(tx) {
                                    surahFilter = f
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(f.title(for: lang))
                                        .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                                    Text("\(count)")
                                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                                        .opacity(isSelected ? 0.72 : 0.52)
                                }
                                .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk)
                                .padding(.horizontal, 12.5)
                                .frame(height: 34)
                                .modifier(
                                    ActiveGlassPillModifier(
                                        isActive: isSelected,
                                        id: "surahFilterPill",
                                        namespace: filterNamespace,
                                        showInactiveChipFill: true
                                    )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            pillVisualBrowseMode = browseMode
            pillVisualSurahFilter = surahFilter
        }
        .onChange(of: browseMode) { _, next in
            if pillVisualBrowseMode != next { pillVisualBrowseMode = next }
        }
        .onChange(of: surahFilter) { _, next in
            if pillVisualSurahFilter != next { pillVisualSurahFilter = next }
        }
    }

    private var surahListSection: some View {
        HomeSurahListSection(
            surahs: displayedSurahs,
            language: store.language,
            arabicFont: store.arabicFontChoice.swiftUIFont(size: 23),
            isTranslationOnly: store.isTranslationOnlyActive,
            lastReadPos: store.lastRead,
            isDark: isDarkResolved,
            surahFilter: surahFilter,
            isTwoColumnGrid: widgetGridWidth >= 590
        )
    }

    @ViewBuilder
    private var juzListSection: some View {
        let t = theme.tokens
        let lang = store.language
        let summaries = repository.juzSummaries
        let useTwoColumns = widgetGridWidth >= 590

        if useTwoColumns {
            let rowCount = (summaries.count + 1) / 2
            LazyVStack(spacing: 0) {
                ForEach(0..<rowCount, id: \.self) { rowIdx in
                    let leftIdx = rowIdx * 2
                    let rightIdx = leftIdx + 1
                    let leftInfo = summaries[leftIdx]
                    HStack(spacing: 0) {
                        juzRowButton(
                            info: leftInfo,
                            tokens: t,
                            lang: lang,
                            showDivider: leftIdx + 2 < summaries.count
                        )
                        .frame(maxWidth: .infinity)

                        Rectangle()
                            .fill(t.hairline.opacity(isDarkResolved ? 0.72 : 0.82))
                            .frame(width: 0.65)
                            .padding(.vertical, 8)

                        if rightIdx < summaries.count {
                            juzRowButton(
                                info: summaries[rightIdx],
                                tokens: t,
                                lang: lang,
                                showDivider: rightIdx + 2 < summaries.count
                            )
                            .frame(maxWidth: .infinity)
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .padding(.vertical, 4)
            .quranEditorialSurface(cornerRadius: 22, clipsContent: false)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(Array(summaries.enumerated()), id: \.element.id) { idx, info in
                    juzRowButton(
                        info: info,
                        tokens: t,
                        lang: lang,
                        showDivider: idx < summaries.count - 1
                    )
                }
            }
            .padding(.vertical, 4)
            .quranEditorialSurface(cornerRadius: 22, clipsContent: false)
        }
    }

    @ViewBuilder
    private func juzRowButton(
        info: QuranJuzInfo,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        showDivider: Bool
    ) -> some View {
        Button {
            QuranHaptics.light()
            store.openSurah(info.startSurahNumber, ayah: info.startAyahNumber, page: info.startPage)
        } label: {
            VStack(spacing: 0) {
                HStack(spacing: 13) {
                    QuranSurahMedallionBadge(number: info.juz, size: 40)

                    VStack(alignment: .leading, spacing: 2.5) {
                        Text(L.juzNumber(lang, info.juz))
                            .font(.system(size: 15, weight: .semibold))
                            .tracking(-0.18)
                            .foregroundStyle(t.primaryInk)
                        Text("\(info.startSurahName) · \(L.verse(lang)) \(info.startAyahNumber) · \(L.pageShort(lang)) \(info.startPage)")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    Text(info.startSurahArabic)
                        .font(store.arabicFontChoice.swiftUIFont(size: 21))
                        .foregroundStyle(t.accent)
                        .environment(\.layoutDirection, .rightToLeft)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11.5)
                .contentShape(Rectangle())

                if showDivider {
                    Rectangle()
                        .fill(t.hairline.opacity(isDarkResolved ? 0.72 : 0.82))
                        .frame(height: 0.65)
                        .padding(.leading, 67)
                        .padding(.trailing, 14)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Authentic iOS Home Screen Jiggle-Mode Widget Container (Touch & Hold -> Jiggle + `−` Delete Badge!)

struct HomeWidgetAtmosphericBackdrop: View {
    @EnvironmentObject private var store: QuranStore
    let kind: HomeSmartWidgetKind
    let tokens: QuranThemeTokens
    let isDark: Bool
    var isSquare: Bool = false
    var presetID: String = "jakarta"
    var isPaused: Bool = false
    var allowInSheetPreview: Bool = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        let now = Date()
        let effectivePaused = isPaused || (!allowInSheetPreview && (store.selectedTab != .read || !store.navigationPath.isEmpty || store.isInsideSurahReader))
        let isCelestialSky: Bool = {
            switch kind {
            case .prayerSky, .fasting, .lunarStreak, .hijriHorizon, .tasbihSanctuary:
                return true
            default:
                return false
            }
        }()

        ZStack {
            switch kind {
            case .prayerSky:
                let snap = QuranPrayerCalculator.snapshot(now: now, presetID: presetID)
                let hijriCal = Calendar(identifier: .islamicUmmAlQura)
                let hDay = hijriCal.component(.day, from: now)
                QuranInAppCelestialSkyBackdrop(
                    date: now,
                    snapshot: snap,
                    hijriDay: hDay,
                    isSquare: isSquare,
                    horizonBiome: .alpineRidge,
                    isPaused: effectivePaused,
                    allowInSheetPreview: allowInSheetPreview
                )

            case .fasting:
                let snap = QuranPrayerCalculator.snapshot(now: now, presetID: presetID)
                let hijriCal = Calendar(identifier: .islamicUmmAlQura)
                let hDay = hijriCal.component(.day, from: now)
                QuranInAppCelestialSkyBackdrop(
                    date: now,
                    snapshot: snap,
                    hijriDay: hDay,
                    isSquare: isSquare,
                    horizonBiome: .desertDunes,
                    isPaused: effectivePaused,
                    allowInSheetPreview: allowInSheetPreview
                )

            case .lunarStreak:
                let snap = QuranPrayerCalculator.snapshot(now: now, presetID: presetID)
                let illum = QuranHomeView.streakLunarIllumination(days: store.streakDays)
                QuranInAppCelestialSkyBackdrop(
                    date: now,
                    snapshot: snap,
                    hijriDay: max(1, min(30, store.streakDays)),
                    isSquare: isSquare,
                    horizonBiome: .galacticMassif,
                    forcedNocturnalIllumination: illum,
                    isPaused: effectivePaused,
                    allowInSheetPreview: allowInSheetPreview
                )

            case .hijriHorizon:
                let snap = QuranPrayerCalculator.snapshot(now: now, presetID: presetID)
                let hDay = store.hijriDayNumber(date: now)
                let phaseAngle = (Double(max(1, min(30, hDay))) - 0.5) / 29.53 * 2.0 * .pi
                let hIllum = min(1.0, max(0.14, 0.5 * (1.0 - cos(phaseAngle))))
                QuranInAppCelestialSkyBackdrop(
                    date: now,
                    snapshot: snap,
                    hijriDay: hDay,
                    isSquare: isSquare,
                    horizonBiome: .desertDunes,
                    forcedNocturnalIllumination: hIllum,
                    isPaused: effectivePaused,
                    allowInSheetPreview: allowInSheetPreview
                )

            case .tasbihSanctuary:
                let snap = QuranPrayerCalculator.snapshot(now: now, presetID: presetID)
                let hDay = store.hijriDayNumber(date: now)
                QuranInAppCelestialSkyBackdrop(
                    date: now,
                    snapshot: snap,
                    hijriDay: hDay,
                    isSquare: isSquare,
                    horizonBiome: .mirrorFjordLake,
                    isPaused: effectivePaused,
                    allowInSheetPreview: allowInSheetPreview
                )

            case .celestialLastRead, .dailyVerse, .adhkar, .khatam:
                let sceneSurah = QuranHomeView.canonicalNatureSurah(
                    for: kind,
                    lastSurah: store.lastRead?.surahNumber ?? 1
                )
                ZStack {
                    tokens.elevatedSurface
                    QuranSurahAtmosphereBackground(
                        surahNumber: sceneSurah,
                        isDark: isDark,
                        isPaused: effectivePaused,
                        tokens: tokens,
                        isStaticSnapshot: isPaused && !allowInSheetPreview,
                        showReadabilityVeil: true,
                        allowInSheetPreview: allowInSheetPreview
                    )
                    if kind == .dailyVerse {
                        LinearGradient(
                            colors: [
                                (isDark ? Color.black : tokens.elevatedSurface).opacity(isDark ? 0.24 : 0.20),
                                .clear
                            ],
                            startPoint: .bottomLeading,
                            endPoint: .topTrailing
                        )
                    }
                }

            case .qibla:
                QuranInAppQiblaAtmosphericBackdrop(
                    tokens: tokens,
                    isDark: isDark,
                    isSquare: isSquare,
                    isPaused: effectivePaused
                )
            }

            // Subtle top optical specular edge so every widget matches native iOS surface elevation
            LinearGradient(
                colors: [
                    Color.white.opacity(isCelestialSky ? 0.16 : (isDark ? 0.08 : 0.34)),
                    .clear
                ],
                startPoint: .top,
                endPoint: UnitPoint(x: 0.5, y: 0.32)
            )
        }
        .clipShape(shape)
        .overlay(
            shape.strokeBorder(
                isCelestialSky ? Color.white.opacity(0.18) : tokens.hairline.opacity(isDark ? 0.95 : 0.90),
                lineWidth: 0.75
            )
        )
        .shadow(
            color: Color.black.opacity(isDark ? 0.28 : 0.055),
            radius: 12,
            x: 0,
            y: 4
        )
    }
}

private struct HomeBentoSlotSizeLayoutKey: LayoutValueKey {
    static let defaultValue: HomeWidgetSize = .small
}

/// Single-Pass 2D Bento Flow Layout Keeping Permanent `slot.id` View Identity Across All Drag-and-Drop Reorders!
private struct HomeBentoWidgetFlowLayout: Layout {
    var spacing: CGFloat = 12

    struct BentoPlan {
        let squareSide: CGFloat
        let wideWidth: CGFloat
        let wideHeight: CGFloat
        let framesByID: [UUID: CGRect]
        let orderedFrames: [CGRect]
        let totalHeight: CGFloat
    }

    static func hasUnpairedTrailingSmallSlot(_ slots: [HomeWidgetSlot], containerWidth: CGFloat = 354) -> Bool {
        let cols = containerWidth >= 590 ? 4 : 2
        var colCursor = 0
        for s in slots {
            let span = (s.size == .medium) ? 2 : 1
            if colCursor + span > cols {
                colCursor = 0
            }
            colCursor += span
            if colCursor >= cols {
                colCursor = 0
            }
        }
        return colCursor > 0 && colCursor < cols
    }

    static func computePlan(
        slots: [HomeWidgetSlot],
        showsTrailingAddTile: Bool,
        containerWidth: CGFloat,
        spacing: CGFloat = 12
    ) -> BentoPlan {
        let safeW = max(220, containerWidth)
        let cols = safeW >= 590 ? 4 : 2
        let sq: CGFloat = (cols == 4)
            ? floor((safeW - spacing * 3.0) / 4.0)
            : floor((safeW - spacing) / 2.0)
        let wideW: CGFloat = (cols == 4) ? (sq * 2.0 + spacing) : safeW
        let wideH: CGFloat = (cols == 4) ? sq : max(162, min(174, sq))

        var sizes: [(UUID?, HomeWidgetSize)] = slots.map { ($0.id, $0.size) }
        if showsTrailingAddTile {
            sizes.append((nil, .small))
        }

        var framesByID: [UUID: CGRect] = Dictionary(minimumCapacity: slots.count)
        var ordered: [CGRect] = []
        ordered.reserveCapacity(sizes.count)

        var y: CGFloat = 0
        var colCursor = 0
        var rowHeight: CGFloat = 0

        for (idOpt, itemSize) in sizes {
            let span = (itemSize == .medium) ? 2 : 1
            let itemW = (itemSize == .medium) ? wideW : sq
            let itemH = (itemSize == .medium) ? wideH : sq

            if colCursor + span > cols {
                y += rowHeight + spacing
                colCursor = 0
                rowHeight = 0
            }

            let x = CGFloat(colCursor) * (sq + spacing)
            let rect = CGRect(x: x, y: y, width: itemW, height: itemH)
            if let idOpt { framesByID[idOpt] = rect }
            ordered.append(rect)

            colCursor += span
            rowHeight = max(rowHeight, itemH)

            if colCursor >= cols {
                y += rowHeight + spacing
                colCursor = 0
                rowHeight = 0
            }
        }

        if colCursor > 0 {
            y += rowHeight + spacing
        }

        let totalH = max(0, y - (ordered.isEmpty ? 0 : spacing))
        return BentoPlan(
            squareSide: sq,
            wideWidth: wideW,
            wideHeight: wideH,
            framesByID: framesByID,
            orderedFrames: ordered,
            totalHeight: totalH
        )
    }

    private func computeSubviewFrames(subviews: Subviews, containerWidth: CGFloat) -> (frames: [CGRect], totalHeight: CGFloat) {
        let safeW = max(220, containerWidth)
        let cols = safeW >= 590 ? 4 : 2
        let sq: CGFloat = (cols == 4)
            ? floor((safeW - spacing * 3.0) / 4.0)
            : floor((safeW - spacing) / 2.0)
        let wideW: CGFloat = (cols == 4) ? (sq * 2.0 + spacing) : safeW
        let wideH: CGFloat = (cols == 4) ? sq : max(162, min(174, sq))

        var frames: [CGRect] = []
        frames.reserveCapacity(subviews.count)
        var y: CGFloat = 0
        var colCursor = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let itemSize = subview[HomeBentoSlotSizeLayoutKey.self]
            let span = (itemSize == .medium) ? 2 : 1
            let itemW = (itemSize == .medium) ? wideW : sq
            let itemH = (itemSize == .medium) ? wideH : sq

            if colCursor + span > cols {
                y += rowHeight + spacing
                colCursor = 0
                rowHeight = 0
            }

            let x = CGFloat(colCursor) * (sq + spacing)
            frames.append(CGRect(x: x, y: y, width: itemW, height: itemH))

            colCursor += span
            rowHeight = max(rowHeight, itemH)

            if colCursor >= cols {
                y += rowHeight + spacing
                colCursor = 0
                rowHeight = 0
            }
        }

        if colCursor > 0 {
            y += rowHeight + spacing
        }

        let totalH = max(0, y - (frames.isEmpty ? 0 : spacing))
        return (frames, totalH)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = max(220, proposal.width ?? 354)
        let (_, totalH) = computeSubviewFrames(subviews: subviews, containerWidth: w)
        return CGSize(width: w, height: totalH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let (frames, _) = computeSubviewFrames(subviews: subviews, containerWidth: bounds.width)
        for (idx, subview) in subviews.enumerated() where idx < frames.count {
            let f = frames[idx]
            subview.place(
                at: CGPoint(x: bounds.minX + f.minX, y: bounds.minY + f.minY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: f.width, height: f.height)
            )
        }
    }
}

private struct IOSJiggleWidgetContainer<Content: View>: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let slot: HomeWidgetSlot
    let isSquare: Bool
    let squareSide: CGFloat
    let wideHeight: CGFloat
    let isEditing: Bool
    let isBeingDragged: Bool
    var isBackdropPaused: Bool = false
    let phaseSeed: Double
    let onEnterEditMode: () -> Void
    let onPrimaryTap: () -> Void
    let onRemove: () -> Void
    let onInteractiveDragBegan: (CGPoint) -> Void
    let onInteractiveDragChanged: (CGPoint) -> Void
    let onInteractiveDragEnded: () -> Void
    @ViewBuilder let content: () -> Content

    @State private var isPressing: Bool = false
    @State private var isHoldSequenceActive: Bool = false
    @GestureState private var isTouchGestureLive: Bool = false

    var body: some View {
        let t = theme.tokens
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let slotW: CGFloat? = isSquare ? squareSide : nil
        let slotH: CGFloat = isSquare ? squareSide : wideHeight

        let instantEditDragGesture = DragGesture(minimumDistance: 3, coordinateSpace: .named("widgetBentoSpace"))
            .updating($isTouchGestureLive) { _, state, _ in
                state = true
            }
            .onChanged { value in
                if !isBeingDragged {
                    onInteractiveDragBegan(value.startLocation)
                }
                onInteractiveDragChanged(value.location)
            }
            .onEnded { _ in
                onInteractiveDragEnded()
            }

        let holdThenDragGesture = LongPressGesture(minimumDuration: 0.32, maximumDistance: 22)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .named("widgetBentoSpace")))
            .updating($isTouchGestureLive) { phase, state, _ in
                switch phase {
                case .first(true), .second(true, _):
                    state = true
                default:
                    break
                }
            }
            .onChanged { phase in
                switch phase {
                case .first(true):
                    if !isPressing { isPressing = true }
                case .first(false):
                    if isPressing { isPressing = false }
                case .second(true, let dragOpt):
                    if isPressing { isPressing = false }
                    if let drag = dragOpt {
                        if !isHoldSequenceActive {
                            isHoldSequenceActive = true
                            onInteractiveDragBegan(drag.startLocation)
                        }
                        onInteractiveDragChanged(drag.location)
                    } else if !isHoldSequenceActive {
                        onEnterEditMode()
                    }
                case .second(false, _):
                    isPressing = false
                }
            }
            .onEnded { phase in
                isPressing = false
                if case .second(true, _) = phase {
                    if isBeingDragged {
                        onInteractiveDragEnded()
                    } else if !isEditing {
                        onEnterEditMode()
                    }
                }
                isHoldSequenceActive = false
            }

        TimelineView(.animation(paused: !isEditing || isBeingDragged)) { timeline in
            let now = (isEditing && !isBeingDragged) ? timeline.date.timeIntervalSinceReferenceDate : 0
            let angle = (isEditing && !isBeingDragged) ? sin(now * 21.5 + phaseSeed) * 1.25 : 0
            let dy = (isEditing && !isBeingDragged) ? cos(now * 17.5 + phaseSeed * 1.3) * 0.60 : 0

            let cardSurface = Group {
                if isSquare {
                    content()
                        .padding(16)
                        .frame(width: squareSide, height: squareSide, alignment: .topLeading)
                        .clipped()
                } else {
                    content()
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: wideHeight, alignment: .topLeading)
                        .clipped()
                }
            }
            .background(
                HomeWidgetAtmosphericBackdrop(
                    kind: slot.kind,
                    tokens: t,
                    isDark: isDark,
                    isSquare: isSquare,
                    presetID: store.prayerCityPresetID,
                    isPaused: isBackdropPaused
                )
            )
            .frame(width: slotW, height: slotH)
            .scaleEffect(isPressing && !isBeingDragged ? 0.972 : 1.0)
            .animation(QuranLiquidSpring.cardSquish, value: isPressing)
            // Keep alpha >= 0.015 while dragged so UIKit never drops the active gesture recognizer mid-drag!
            .opacity(isBeingDragged ? 0.015 : 1.0)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .onTapGesture {
                onPrimaryTap()
            }
            .highPriorityGesture(
                instantEditDragGesture,
                including: (isEditing && !isHoldSequenceActive) ? .all : .subviews
            )
            .gesture(
                holdThenDragGesture,
                including: (!isEditing || isHoldSequenceActive) ? .all : .subviews
            )

            ZStack(alignment: .topLeading) {
                if isBeingDragged {
                    // Recessed Liquid Glass Landing Socket glides smoothly through 2D Bento reflow underneath!
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(t.insetSurface.opacity(isDark ? 0.45 : 0.58))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(
                                    t.accent.opacity(isDark ? 0.36 : 0.25),
                                    style: StrokeStyle(lineWidth: 1.15, dash: [6, 4])
                                )
                        )
                        .frame(width: slotW, height: slotH)
                        .frame(maxWidth: isSquare ? nil : .infinity)
                        .allowsHitTesting(false)
                }

                cardSurface

                // Authentic iOS Top-Leading `−` Remove Badge (Hidden cleanly while actively dragging!)
                if isEditing && !isBeingDragged {
                    Button(action: onRemove) {
                        ZStack {
                            Circle()
                                .fill(isDark ? Color(white: 0.24) : Color(white: 0.90))
                                .shadow(color: Color.black.opacity(isDark ? 0.45 : 0.16), radius: 4, x: 0, y: 2)
                                .overlay(
                                    Circle()
                                        .strokeBorder(Color.white.opacity(isDark ? 0.20 : 0.85), lineWidth: 0.8)
                                )

                            Capsule(style: .continuous)
                                .fill(isDark ? Color.white : Color(white: 0.22))
                                .frame(width: 10.5, height: 2.2)
                        }
                        .frame(width: 26, height: 26)
                        .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .offset(x: -7, y: -7)
                    .transition(QuranTransition.microPop)
                }
            }
            .rotationEffect(.degrees(angle))
            .offset(y: dy)
        }
        .frame(width: slotW)
        .frame(maxWidth: isSquare ? nil : .infinity)
        .onChange(of: isTouchGestureLive) { _, live in
            if !live {
                if isPressing { isPressing = false }
                if isHoldSequenceActive { isHoldSequenceActive = false }
                if isBeingDragged {
                    onInteractiveDragEnded()
                }
            }
        }
    }
}

// MARK: - Search Liquid Glass Morph Modifiers

/// Zero-body-diffing Equatable static snapshot host backed by `.drawingGroup()` (contains zero nested `.glassEffect` layers)
/// so 120Hz scroll morph frames perform zero SwiftUI view-tree evaluations on dissolving card/widget interiors!
private struct HomeMemoizedMorphSnapshot<Content: View>: View, Equatable {
    let cacheKey: String
    let width: CGFloat
    let height: CGFloat
    let content: Content

    init(
        cacheKey: String,
        width: CGFloat,
        height: CGFloat,
        @ViewBuilder content: () -> Content
    ) {
        self.cacheKey = cacheKey
        self.width = width
        self.height = height
        self.content = content()
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.cacheKey == rhs.cacheKey
            && abs(lhs.width - rhs.width) < 0.5
            && abs(lhs.height - rhs.height) < 0.5
    }

    var body: some View {
        content
            .frame(width: width, height: height)
            .drawingGroup()
    }
}

private struct SearchGlassMorphOrbModifier: ViewModifier {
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

private struct SearchGlassMorphCapsuleModifier: ViewModifier {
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

private struct HomeLastReadActionRow: View {
    @Environment(\.quranAudioRef) private var audioRef
    @ObservedObject private var homeAudio = QuranHomeAudioState.shared

    let playSurahNum: Int
    let playAyahNum: Int
    let isHifzLocked: Bool
    var isStaticSnapshot: Bool = false
    let bottomQuietDetail: String
    let bottomDetailInk: Color
    let bottomDetailShadow: Color
    let actionLabelInk: Color
    let actionIconInk: Color
    let actionPlatterFill: Color
    let continueTitle: String
    let language: AppLanguage
    let onContinue: () -> Void

    @State private var showHifzNotice: Bool = false
    @State private var hifzNoticeTask: Task<Void, Never>? = nil

    private func triggerHifzNotice() {
        QuranHaptics.light()
        hifzNoticeTask?.cancel()
        withAnimation(QuranLiquidSpring.islandMorph) {
            showHifzNotice = true
        }
        hifzNoticeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(QuranLiquidSpring.islandMorph) {
                showHifzNotice = false
            }
        }
    }

    var body: some View {
        let isShowingHifzPill = isHifzLocked && showHifzNotice
        let isPlayingThisSpot = !isHifzLocked && (homeAudio.activeSurahNumber == playSurahNum)

        HStack(alignment: .center, spacing: 8) {
            if !isShowingHifzPill {
                Text(bottomQuietDetail)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(bottomDetailInk)
                    .shadow(color: bottomDetailShadow, radius: 3, x: 0, y: 0.5)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.opacity.combined(with: .scale(scale: 0.94, anchor: .leading)))
            }

            if isShowingHifzPill {
                Button {
                    QuranHaptics.light()
                    hifzNoticeTask?.cancel()
                    withAnimation(QuranLiquidSpring.islandMorph) {
                        showHifzNotice = false
                    }
                } label: {
                    HStack(spacing: 5.5) {
                        Image(systemName: "rectangle.portrait.on.rectangle.portrait.fill")
                            .font(.system(size: 11, weight: .semibold))
                        Text(
                            L.m(
                                language,
                                en: "Turn off Hifz mode first",
                                id: "Matikan mode Hifz dulu",
                                nl: "Zet Hifz-modus eerst uit",
                                fr: "Désactivez le mode Hifz",
                                de: "Hifz-Modus zuerst beenden",
                                zh: "请先关闭背诵模式",
                                ja: "先に暗記モードをオフに"
                            )
                        )
                        .font(.system(size: 11.5, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    }
                    .foregroundStyle(actionLabelInk)
                    .padding(.horizontal, 12.5)
                    .frame(maxWidth: .infinity, minHeight: 34, maxHeight: 34)
                    .background(actionPlatterFill, in: Capsule(style: .continuous))
                    .contentShape(Capsule())
                    .quranGlassCapsule(interactive: true)
                }
                .buttonStyle(.plain)
                .transition(
                    .asymmetric(
                        insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .trailing)),
                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .trailing))
                    )
                )
            } else {
                if isStaticSnapshot {
                    QuranRoundedIcon(glyph: .playTriangle, size: 14.5, strokeWidth: 1.78)
                        .foregroundStyle(actionIconInk)
                        .frame(width: 34, height: 34)
                        .background(actionPlatterFill, in: Circle())
                        .opacity(isHifzLocked ? 0.56 : 1.0)
                } else {
                    Button {
                        if isHifzLocked {
                            triggerHifzNotice()
                            return
                        }
                        guard let audio = audioRef else { return }
                        QuranHaptics.soft()
                        if isPlayingThisSpot {
                            audio.pause()
                        } else if audio.currentSurahNumber == playSurahNum
                                    && audio.currentAyahNumber == playAyahNum
                                    && !audio.isPlaying
                                    && (audio.isPlayingBismillahPrelude || audio.scrubber.currentTimeMs > 250) {
                            audio.resume()
                        } else if playAyahNum == 1 {
                            audio.playFromBismillah(surah: playSurahNum)
                        } else {
                            audio.play(surah: playSurahNum, ayah: playAyahNum)
                        }
                    } label: {
                        Group {
                            if isPlayingThisSpot {
                                AnimatedRecitationEqualizer(isPlaying: true, tint: actionLabelInk)
                                    .scaleEffect(0.74)
                            } else {
                                QuranRoundedIcon(glyph: .playTriangle, size: 14.5, strokeWidth: 1.78)
                                    .foregroundStyle(actionIconInk)
                            }
                        }
                        .frame(width: 34, height: 34)
                        .background(actionPlatterFill, in: Circle())
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .opacity(isHifzLocked ? 0.56 : 1.0)
                }
            }

            if isStaticSnapshot {
                HStack(spacing: 5) {
                    Text(continueTitle)
                        .font(.system(size: 12.5, weight: .semibold))
                        .lineLimit(1)
                    QuranRoundedIcon(glyph: .chevronRight, size: 9, strokeWidth: 2.0)
                }
                .foregroundStyle(actionLabelInk)
                .padding(.horizontal, 13.5)
                .frame(height: 34)
                .background(actionPlatterFill, in: Capsule(style: .continuous))
            } else {
                Button(action: onContinue) {
                    HStack(spacing: isShowingHifzPill ? 0 : 5) {
                        if !isShowingHifzPill {
                            Text(continueTitle)
                                .font(.system(size: 12.5, weight: .semibold))
                                .lineLimit(1)
                                .transition(.opacity)
                        }
                        QuranRoundedIcon(glyph: .chevronRight, size: isShowingHifzPill ? 10.5 : 9, strokeWidth: 2.0)
                    }
                    .foregroundStyle(actionLabelInk)
                    .padding(.horizontal, isShowingHifzPill ? 0 : 13.5)
                    .frame(width: isShowingHifzPill ? 34 : nil, height: 34)
                    .background(actionPlatterFill, in: Capsule(style: .continuous))
                    .contentShape(Capsule())
                    .quranGlassCapsule(interactive: true)
                }
                .buttonStyle(.plain)
            }
        }
        .animation(QuranLiquidSpring.islandMorph, value: isShowingHifzPill)
        .onChange(of: isHifzLocked) { _, locked in
            if !locked && showHifzNotice {
                hifzNoticeTask?.cancel()
                withAnimation(QuranLiquidSpring.islandMorph) {
                    showHifzNotice = false
                }
            }
        }
        .onDisappear {
            hifzNoticeTask?.cancel()
        }
    }
}

private struct HomeSurahListSection: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranAudioRef) private var audioRef
    @Environment(\.quranTheme) private var theme
    @ObservedObject private var homeAudio = QuranHomeAudioState.shared

    let surahs: [Surah]
    let language: AppLanguage
    let arabicFont: Font
    let isTranslationOnly: Bool
    let lastReadPos: QuranReadingPosition?
    let isDark: Bool
    let surahFilter: SurahFilter
    var isTwoColumnGrid: Bool = false

    @ViewBuilder
    private func surahCardButton(_ surah: Surah, isPlaying: Bool, isLastRead: Bool, showDivider: Bool) -> some View {
        Button {
            QuranHaptics.light()
            store.openSurah(surah.number, page: surah.startPage)
        } label: {
            SurahRowCard(
                surah: surah,
                language: language,
                arabicFont: arabicFont,
                isTranslationOnly: isTranslationOnly,
                isPlaying: isPlaying,
                isLastRead: isLastRead,
                lastReadAyah: isLastRead ? lastReadPos?.ayahNumber : nil,
                isDark: isDark,
                showsBottomDivider: showDivider
            )
            .equatable()
        }
        .buttonStyle(.plain)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contextMenu {
            Button {
                store.openSurah(surah.number, page: surah.startPage, mode: .ayahList)
            } label: {
                Label(ReaderDisplayMode.ayahList.title(for: language), systemImage: "text.alignright")
            }
            Button {
                store.openSurah(surah.number, page: surah.startPage, mode: .mushafPage)
            } label: {
                Label(ReaderDisplayMode.mushafPage.title(for: language), systemImage: "book.pages")
            }
            Button {
                store.openSurah(surah.number, page: surah.startPage, mode: .translationOnly)
            } label: {
                Label(ReaderDisplayMode.translationOnly.title(for: language), systemImage: "text.bubble")
            }
            if !store.hifzBlurMode.isActive {
                Button {
                    audioRef?.play(surah: surah.number, ayah: 1)
                } label: {
                    Label(L.playRecitation(language), systemImage: "play.fill")
                }
            }
        }
    }

    var body: some View {
        let activeSurah = homeAudio.playingSurahNumber
        let lastSurahNumber = surahs.last?.number

        if isTwoColumnGrid {
            let t = theme.tokens
            let rowCount = (surahs.count + 1) / 2
            LazyVStack(spacing: 0) {
                ForEach(0..<rowCount, id: \.self) { rowIdx in
                    let leftIdx = rowIdx * 2
                    let rightIdx = leftIdx + 1
                    let leftSurah = surahs[leftIdx]
                    let leftPlaying = (activeSurah == leftSurah.number)
                    let leftLastRead = (lastReadPos?.surahNumber == leftSurah.number)

                    HStack(spacing: 0) {
                        surahCardButton(
                            leftSurah,
                            isPlaying: leftPlaying,
                            isLastRead: leftLastRead,
                            showDivider: leftIdx + 2 < surahs.count
                        )
                        .frame(maxWidth: .infinity)

                        Rectangle()
                            .fill(t.hairline.opacity(isDark ? 0.72 : 0.85))
                            .frame(width: 0.65)
                            .padding(.vertical, 8)

                        if rightIdx < surahs.count {
                            let rightSurah = surahs[rightIdx]
                            let rightPlaying = (activeSurah == rightSurah.number)
                            let rightLastRead = (lastReadPos?.surahNumber == rightSurah.number)
                            surahCardButton(
                                rightSurah,
                                isPlaying: rightPlaying,
                                isLastRead: rightLastRead,
                                showDivider: rightIdx + 2 < surahs.count
                            )
                            .frame(maxWidth: .infinity)
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .padding(.vertical, 4)
            .quranEditorialSurface(cornerRadius: 22, clipsContent: false)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(surahs) { surah in
                    let isPlaying = (activeSurah == surah.number)
                    let isLastRead = (lastReadPos?.surahNumber == surah.number)
                    let showDivider = (surah.number != lastSurahNumber)
                    surahCardButton(surah, isPlaying: isPlaying, isLastRead: isLastRead, showDivider: showDivider)
                }
            }
            .padding(.vertical, 4)
            .quranEditorialSurface(cornerRadius: 22, clipsContent: false)
        }
    }
}

private struct SurahRowCard: View, Equatable {
    @Environment(\.quranTheme) private var theme
    let surah: Surah
    let language: AppLanguage
    let arabicFont: Font
    var isTranslationOnly: Bool = false
    let isPlaying: Bool
    let isLastRead: Bool
    var lastReadAyah: Int? = nil
    var isDark: Bool = false
    var showsBottomDivider: Bool = true

    static func == (lhs: SurahRowCard, rhs: SurahRowCard) -> Bool {
        lhs.surah.number == rhs.surah.number
            && lhs.language == rhs.language
            && lhs.isTranslationOnly == rhs.isTranslationOnly
            && lhs.isPlaying == rhs.isPlaying
            && lhs.isLastRead == rhs.isLastRead
            && lhs.lastReadAyah == rhs.lastReadAyah
            && lhs.isDark == rhs.isDark
            && lhs.showsBottomDivider == rhs.showsBottomDivider
    }

    var body: some View {
        let t = theme.tokens
        let active = isPlaying || isLastRead
        let primaryTitle = isTranslationOnly ? surah.meaning(for: language) : surah.name
        let meaningOrLatin = isTranslationOnly ? surah.name : surah.meaning(for: language)
        let metaLine = "\(surah.revelationLabel(for: language)) · \(surah.ayahCount) \(L.verses(language))"

        VStack(spacing: 0) {
            HStack(spacing: 11) {
                QuranSurahMedallionBadge(
                    number: surah.number,
                    size: 42,
                    isHighlighted: isLastRead,
                    isPlaying: isPlaying
                )

                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 5) {
                        Text(primaryTitle)
                            .font(.system(size: 15.5, weight: active ? .semibold : .medium))
                            .tracking(-0.22)
                            .foregroundStyle(active ? t.accent : t.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                            .layoutPriority(2)

                        if isPlaying {
                            AnimatedRecitationEqualizer(isPlaying: true, tint: t.accent)
                                .scaleEffect(0.72)
                        }
                    }

                    Text(meaningOrLatin)
                        .font(.system(size: 12.2, weight: .regular))
                        .foregroundStyle(t.primaryInk.opacity(isDark ? 0.72 : 0.66))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                        .layoutPriority(1)

                    HStack(spacing: 4) {
                        Text(metaLine)
                            .font(.system(size: 10.8, weight: .regular).monospacedDigit())
                            .foregroundStyle(t.secondaryInk.opacity(0.84))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        if isLastRead && !isPlaying, let ayah = lastReadAyah {
                            Text("· \(L.verse(language)) \(ayah)")
                                .font(.system(size: 10.8, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.accent.opacity(0.92))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 3) {
                    if !isTranslationOnly {
                        Text(surah.arabicName)
                            .font(arabicFont)
                            .foregroundStyle(active ? t.accent : t.primaryInk.opacity(0.94))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .environment(\.layoutDirection, .rightToLeft)
                    }

                    Text("\(L.pageShort(language)) \(surah.startPage)")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .tracking(-0.08)
                        .foregroundStyle(t.secondaryInk.opacity(0.76))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background {
                if active {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(t.accent.opacity(isPlaying ? (isDark ? 0.13 : 0.08) : (isDark ? 0.085 : 0.05)))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                }
            }
            .contentShape(Rectangle())

            if showsBottomDivider {
                Rectangle()
                    .fill(t.hairline.opacity(isDark ? 0.72 : 0.85))
                    .frame(height: 0.65)
                    .padding(.leading, 69)
                    .padding(.trailing, 14)
            }
        }
    }
}

// MARK: - Smart Dynamic-Island Liquid Glass Prayer Pillbar (Pure Typography + Rolling Digits — Zero Loading Bar, Zero Pulse!)

private struct HomePrayerHeaderPill: View {
    @Environment(\.quranTheme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared
    @Namespace private var islandMorphNS

    let presetID: String
    let timeZone: TimeZone
    let language: AppLanguage
    let isSlim: Bool
    let isRamadanActive: Bool
    var isVisibleOnScreen: Bool = true
    let glassNamespace: Namespace.ID
    let onTap: () -> Void

    var body: some View {
        let t = theme.tokens
        let shouldRunLiveTicker = isVisibleOnScreen
            && chrome.activeDrawerCount == 0
            && scenePhase == .active

        Group {
            if shouldRunLiveTicker {
                TimelineView(.periodic(from: .now, by: 1.0)) { context in
                    pillBody(now: context.date, tokens: t)
                }
            } else {
                pillBody(now: Date(), tokens: t)
            }
        }
    }

    @ViewBuilder
    private func pillBody(now: Date, tokens t: QuranThemeTokens) -> some View {
        let snap = QuranPrayerCalculator.snapshot(
            now: now,
            presetID: presetID,
            deviceTimeZone: timeZone
        )
            let entered = snap.activeJustEnteredPrayer
            let primaryName: String = {
                if let entered {
                    let nowBadge = L.m(
                        language,
                        en: "Now",
                        id: "Masuk",
                        nl: "Nu",
                        fr: "Maintenant",
                        de: "Jetzt",
                        zh: "当前",
                        ja: "現在"
                    )
                    return "\(nowBadge) · \(entered.kind.title(for: language))"
                }
                return snap.nextPrayer.kind.title(for: language)
            }()

            let activeIcon: String = entered?.kind.systemIcon ?? snap.nextPrayer.kind.systemIcon
            let prayerTimeText: String = snap.formattedTime((entered ?? snap.nextPrayer).time)

            glassContainer {
                Button(action: onTap) {
                    HStack(spacing: isSlim ? 6.5 : 8) {
                        // Matches neighboring top Liquid Glass button icon tint (`t.primaryInk`); only the prayer clock time uses `t.accent`!
                        Image(systemName: activeIcon)
                            .font(.system(size: isSlim ? 11.5 : 12.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .contentTransition(.symbolEffect(.replace))

                        if isSlim {
                            HStack(spacing: 5.5) {
                                Text(primaryName)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                                    .matchedGeometryEffect(id: "islandPrayerName", in: islandMorphNS)

                                Text("·")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(t.primaryInk.opacity(0.40))

                                Text(prayerTimeText)
                                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                                    .lineLimit(1)
                                    .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)
                            }
                        } else {
                            HStack(spacing: 6) {
                                Text(primaryName)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .tracking(-0.15)
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                                    .matchedGeometryEffect(id: "islandPrayerName", in: islandMorphNS)

                                Text(prayerTimeText)
                                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                                    .lineLimit(1)

                                if entered == nil {
                                    Text("·")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(t.primaryInk.opacity(0.38))

                                    Text("−\(snap.formattedCountdown)")
                                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                                        .foregroundStyle(t.primaryInk.opacity(0.84))
                                        .contentTransition(.numericText(countsDown: true))
                                        .animation(.snappy(duration: 0.25), value: snap.formattedCountdown)
                                        .lineLimit(1)
                                        .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)
                                }
                            }
                        }
                    }
                    .padding(.leading, isSlim ? 11 : 12.5)
                    .padding(.trailing, isSlim ? 12 : 14)
                    .frame(height: isSlim ? 36 : 40)
                    .contentShape(Capsule(style: .continuous))
                    .modifier(NativePrayerCapsuleGlassModifier(glassNamespace: glassNamespace))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(primaryName) \(snap.formattedTime(snap.nextPrayer.time)), \(snap.formattedCountdown) \(L.prayerLeft(language))")
            }
    }

    @ViewBuilder
    private func glassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 10) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }
}

private struct NativePrayerCapsuleGlassModifier: ViewModifier {
    let glassNamespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID("home-prayer-capsule", in: glassNamespace)
        } else {
            content.quranGlassCapsule(interactive: true)
        }
        #else
        content.quranGlassCapsule(interactive: true)
        #endif
    }
}

// MARK: - Shared Native Destination Builder Across Read, Agenda & Journal Stacks (Smart Back Everywhere!)

struct QuranSharedHomeRouteDestination: View {
    let route: HomeRoute

    var body: some View {
        switch route {
        case .reader(let readerRoute):
            SurahReaderView(route: readerRoute)
                .id(readerRoute.id)
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .surahContext(let contextRoute):
            SurahContextPageView(route: contextRoute)
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .prayerTimes:
            PrayerTimesPageView(scope: .prayerOnly)
                .environmentObject(QuranQiblaService.shared)
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .fastingAndQadha:
            PrayerTimesPageView(scope: .fastingOnly)
                .environmentObject(QuranQiblaService.shared)
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .adhkarDua:
            AdhkarDuaPageView()
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .habitSummary:
            HabitJourneySummaryPageView()
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .themeAtelier:
            ThemeAtelierPageView()
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .hijriCalendarSettings:
            HijriCalendarSettingsPageView()
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .tajwidGuide:
            TajwidGuidePageView()
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        }
    }
}

// MARK: - Minimalist Native iOS Habit Summary (Apple Health & SwiftCharts Grammar — Clean, Spacious, Interactive!)

struct HabitJourneySummaryPageView: View {
    var isInlineEmbedded: Bool = false
    var onOpenMoodTracker: (() -> Void)? = nil

    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss
    @Namespace private var periodSegNamespace
    @Namespace private var chartMetricNamespace

    private enum SummaryPeriod: String, CaseIterable, Identifiable {
        case days7
        case days30
        case days90
        case allTime

        var id: String { rawValue }

        var daySpan: Int? {
            switch self {
            case .days7: return 7
            case .days30: return 30
            case .days90: return 90
            case .allTime: return nil
            }
        }

        func title(for lang: AppLanguage) -> String {
            switch self {
            case .days7:
                return L.m(lang, en: "7 Days", id: "7 Hari", nl: "7 dagen", fr: "7 jours", de: "7 Tage", zh: "7天", ja: "7日間")
            case .days30:
                return L.m(lang, en: "30 Days", id: "30 Hari", nl: "30 dagen", fr: "30 jours", de: "30 Tage", zh: "30天", ja: "30日間")
            case .days90:
                return L.m(lang, en: "90 Days", id: "90 Hari", nl: "90 dagen", fr: "90 jours", de: "90 Tage", zh: "90天", ja: "90日間")
            case .allTime:
                return L.m(lang, en: "All Time", id: "Semua", nl: "Alles", fr: "Tout", de: "Gesamt", zh: "全部", ja: "全期間")
            }
        }
    }

    private enum ChartMetric: String, CaseIterable, Identifiable {
        case reading
        case prayers
        case activeDays

        var id: String { rawValue }

        func title(for lang: AppLanguage) -> String {
            switch self {
            case .reading:
                return L.m(lang, en: "Reading", id: "Tilawah", nl: "Lezen", fr: "Lecture", de: "Lesen", zh: "诵读", ja: "読誦")
            case .prayers:
                return L.m(lang, en: "Prayers", id: "Sholat", nl: "Gebed", fr: "Prière", de: "Gebet", zh: "礼拜", ja: "礼拝")
            case .activeDays:
                return L.m(lang, en: "Consistency", id: "Konsistensi", nl: "Ritme", fr: "Assiduité", de: "Konstanz", zh: "活跃", ja: "継続")
            }
        }
    }

    private struct HabitChartSlot: Identifiable {
        let index: Int
        let axisLabel: String
        let detailHeader: String
        let pagesRead: Int
        let prayersDone: Int
        let maxPrayersInSlot: Int
        let activeDaysInSlot: Int
        let maxDaysInSlot: Int
        let surahHint: String?
        let fastedInSlot: Int

        var id: Int { index }

        func value(for metric: ChartMetric) -> Int {
            switch metric {
            case .reading: return pagesRead
            case .prayers: return prayersDone
            case .activeDays: return activeDaysInSlot
            }
        }
    }

    private struct PrayerSummaryRow: Identifiable {
        let id: String
        let label: String
        let completedCount: Int
        let totalDays: Int
        let currentStreak: Int
    }

    private struct HabitPeriodSnapshot {
        let dateRangeLabel: String
        let activeDaysCount: Int
        let totalWindowDays: Int
        let longestStreak: Int
        let pagesReadCount: Int
        let goalMetDaysCount: Int
        let obligatoryPrayersLogged: Int
        let fullFivePrayerDays: Int
        let sunnahPrayersLogged: Int
        let prayerRows: [PrayerSummaryRow]
        let fastedDaysCount: Int
        let charityDaysCount: Int
        let agendaCompletedCount: Int
        let agendaPlannedCount: Int
        let activeRoutinesCount: Int
        let journalNotesCount: Int
        let highlightsCount: Int
        let dominantMood: DailyJournalMood?
        let slots: [HabitChartSlot]
        let isWeeklyAggregated: Bool
    }

    @State private var selectedPeriod: SummaryPeriod = .days30
    @State private var selectedMetric: ChartMetric = .reading
    @State private var selectedSlotIndex: Int? = nil
    @State private var focusedPrayerID: String? = nil
    @State private var inspectedMoodDayKey: String? = nil

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private static let isoParser: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static var cachedFormatters: [String: DateFormatter] = [:]

    private static func formatter(format: String, localeID: String) -> DateFormatter {
        let key = "\(localeID)|\(format)"
        if let hit = cachedFormatters[key] {
            return hit
        }
        let f = DateFormatter()
        f.locale = Locale(identifier: localeID)
        f.dateFormat = format
        cachedFormatters[key] = f
        return f
    }

    private func computeSnapshot(for period: SummaryPeriod, lang: AppLanguage) -> HabitPeriodSnapshot {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let todayKey = QuranStore.dateKey(for: todayStart)
        let locID = lang.localeIdentifier
        let obligatoryOrder: [(id: String, kind: PrayerKind)] = [
            ("fajr", .fajr),
            ("dhuhr", .dhuhr),
            ("asr", .asr),
            ("maghrib", .maghrib),
            ("isha", .isha)
        ]
        let obligatoryIDSet = Set(obligatoryOrder.map(\.id))
        let dayGoal = max(1, store.dailyPageGoal)

        var orderedDates: [Date] = []
        var dateKeys: Set<String> = []
        let startCutoff: Date?

        if let span = period.daySpan {
            let start = cal.date(byAdding: .day, value: -(span - 1), to: todayStart) ?? todayStart
            startCutoff = start
            orderedDates.reserveCapacity(span)
            for offset in stride(from: span - 1, through: 0, by: -1) {
                if let d = cal.date(byAdding: .day, value: -offset, to: todayStart) {
                    orderedDates.append(d)
                    dateKeys.insert(QuranStore.dateKey(for: d))
                }
            }
        } else {
            startCutoff = nil
            dateKeys.formUnion(store.dailyWorshipByDate.keys)
            dateKeys.formUnion(store.fastedDateKeys)
            dateKeys.formUnion(store.dailyMoodByDate.keys)
            dateKeys.formUnion(store.agendaTasksByDate.keys)
            dateKeys.formUnion(store.activeHabitDateKeys)
            dateKeys.insert(todayKey)
            orderedDates = dateKeys
                .compactMap { Self.isoParser.date(from: $0).map { cal.startOfDay(for: $0) } }
                .filter { $0 <= todayStart }
                .sorted()
            if orderedDates.isEmpty {
                orderedDates = [todayStart]
            }
        }

        let shortFmt = Self.formatter(format: "d MMM", localeID: locID)
        let fullEndFmt = Self.formatter(format: "d MMM yyyy", localeID: locID)
        let rangeFirst = orderedDates.first ?? todayStart
        let dateRangeLabel = "\(shortFmt.string(from: rangeFirst)) – \(fullEndFmt.string(from: todayStart))"

        var activeDays = 0
        var readingDays = 0
        var goalMetDays = 0
        var pagesUnion = Set<Int>()
        var totalPagesLogged = 0
        var obPrayers = 0
        var fullPrayerDays = 0
        var sunnahPrayers = 0
        var perPrayerMap: [String: Int] = [:]
        var fastDays = 0
        var charityDays = 0
        var agendaDoneCount = 0
        var agendaTotalCount = 0
        var moodCounts: [DailyJournalMood: Int] = [:]
        var longestStreak = 0
        var runningStreak = 0
        var prevActiveDate: Date? = nil
        let journalDateKeysSet: Set<String> = Set(
            store.journalNotes.filter { !$0.isLocked }.map { QuranStore.dateKey(for: $0.createdAt) }
        )

        for d in orderedDates {
            let key = QuranStore.dateKey(for: d)
            let entry: DailyWorshipEntry = (key == todayKey)
                ? store.worshipEntry(for: todayStart)
                : (store.dailyWorshipByDate[key] ?? DailyWorshipEntry())

            var touched = false

            if !entry.readPages.isEmpty {
                readingDays += 1
                pagesUnion.formUnion(entry.readPages)
                totalPagesLogged += entry.readPages.count
                if entry.readPages.count >= dayGoal { goalMetDays += 1 }
                touched = true
            }

            var dayOb = 0
            for item in obligatoryOrder where entry.completedPrayers.contains(item.id) {
                dayOb += 1
                perPrayerMap[item.id, default: 0] += 1
            }
            if dayOb > 0 { touched = true }
            obPrayers += dayOb
            if dayOb == 5 { fullPrayerDays += 1 }

            let extra = entry.completedPrayers.subtracting(obligatoryIDSet)
            if !extra.isEmpty { touched = true }
            sunnahPrayers += extra.count

            if store.fastedDateKeys.contains(key) || store.isDateFasted(d) {
                fastDays += 1
                touched = true
            }

            let dayTasks = store.agendaTasks(for: d)
            if !dayTasks.isEmpty {
                agendaTotalCount += dayTasks.count
                let doneTasks = dayTasks.filter(\.isCompleted)
                if !doneTasks.isEmpty {
                    agendaDoneCount += doneTasks.count
                    touched = true
                }
            }

            let didCharityViaAgenda = dayTasks.contains { $0.isCompleted && $0.linkedHabit == .charity }
            if entry.charityDone || didCharityViaAgenda {
                charityDays += 1
                touched = true
            }

            if let mood = store.dailyMoodByDate[key] {
                moodCounts[mood, default: 0] += 1
                touched = true
            } else if store.dailyMoodValenceByDate[key] != nil {
                touched = true
            }

            if journalDateKeysSet.contains(key) || store.activeHabitDateKeys.contains(key) {
                touched = true
            }

            if touched {
                activeDays += 1
                if let prev = prevActiveDate,
                   let diff = cal.dateComponents([.day], from: prev, to: d).day,
                   diff == 1 {
                    runningStreak += 1
                } else {
                    runningStreak = 1
                }
                prevActiveDate = d
                if runningStreak > longestStreak { longestStreak = runningStreak }
            } else if period.daySpan != nil {
                runningStreak = 0
                prevActiveDate = nil
            }
        }

        if period == .allTime {
            pagesUnion.formUnion(store.readPagesAllTime)
            totalPagesLogged = max(totalPagesLogged, pagesUnion.count)
            readingDays = max(readingDays, pagesUnion.isEmpty ? 0 : max(1, store.streakDays))
            activeDays = max(activeDays, readingDays)
            longestStreak = max(longestStreak, store.streakDays)
        } else if !store.readPagesToday.isEmpty && readingDays == 0 {
            readingDays = 1
            totalPagesLogged = store.readPagesToday.count
            if store.readPagesToday.count >= dayGoal { goalMetDays = 1 }
            activeDays = max(1, activeDays)
            longestStreak = max(1, longestStreak)
        }

        // Build clean SwiftCharts slots (7 daily bars, 30 daily bars, or 13 weekly bars)
        let isWeekly = (period == .days90 || period == .allTime)
        var slots: [HabitChartSlot] = []

        if !isWeekly {
            let count = (period == .days7) ? 7 : 30
            let weekdayFmt = Self.formatter(format: "EEE", localeID: locID)
            let detailFmt = Self.formatter(format: "EEE, d MMM", localeID: locID)
            slots.reserveCapacity(count)

            for i in 0..<count {
                let back = (count - 1) - i
                guard let d = cal.date(byAdding: .day, value: -back, to: todayStart) else { continue }
                let k = QuranStore.dateKey(for: d)
                let e = (k == todayKey) ? store.worshipEntry(for: todayStart) : (store.dailyWorshipByDate[k] ?? DailyWorshipEntry())
                let pDone = obligatoryOrder.filter { e.completedPrayers.contains($0.id) }.count
                let fasted = (store.fastedDateKeys.contains(k) || store.isDateFasted(d)) ? 1 : 0
                let dayAgendaDone = store.agendaTasks(for: d).contains(where: \.isCompleted)
                let hasDayActivity = !e.readPages.isEmpty
                    || pDone > 0
                    || fasted > 0
                    || e.charityDone
                    || dayAgendaDone
                    || store.dailyMoodByDate[k] != nil
                    || store.dailyMoodValenceByDate[k] != nil
                    || journalDateKeysSet.contains(k)
                    || store.activeHabitDateKeys.contains(k)
                let active = hasDayActivity ? 1 : 0
                let axisLbl = (count == 7) ? weekdayFmt.string(from: d) : "\(cal.component(.day, from: d))"
                let sHint = e.lastSurahNumber.flatMap { repository.surah($0)?.name }

                slots.append(
                    HabitChartSlot(
                        index: i,
                        axisLabel: axisLbl,
                        detailHeader: back == 0 ? L.today(lang) : detailFmt.string(from: d),
                        pagesRead: e.readPages.count,
                        prayersDone: pDone,
                        maxPrayersInSlot: 5,
                        activeDaysInSlot: active,
                        maxDaysInSlot: 1,
                        surahHint: sHint,
                        fastedInSlot: fasted
                    )
                )
            }
        } else {
            let monthFmt = Self.formatter(format: "MMM", localeID: locID)
            slots.reserveCapacity(13)
            for i in 0..<13 {
                let wBack = 12 - i
                let wEnd = cal.date(byAdding: .day, value: -(wBack * 7), to: todayStart) ?? todayStart
                let wStart = cal.date(byAdding: .day, value: -6, to: wEnd) ?? wEnd
                var sumPages = 0
                var sumPrayers = 0
                var sumActive = 0
                var sumFasted = 0
                var latestSurah: String? = nil

                for step in 0...6 {
                    if let d = cal.date(byAdding: .day, value: step, to: wStart) {
                        let k = QuranStore.dateKey(for: d)
                        let e = (k == todayKey) ? store.worshipEntry(for: todayStart) : (store.dailyWorshipByDate[k] ?? DailyWorshipEntry())
                        let pDone = obligatoryOrder.filter { e.completedPrayers.contains($0.id) }.count
                        let fasted = store.fastedDateKeys.contains(k) || store.isDateFasted(d)
                        sumPages += e.readPages.count
                        sumPrayers += pDone
                        if fasted { sumFasted += 1 }
                        let dayAgendaDone = store.agendaTasks(for: d).contains(where: \.isCompleted)
                        if !e.readPages.isEmpty
                            || pDone > 0
                            || fasted
                            || e.charityDone
                            || dayAgendaDone
                            || store.dailyMoodByDate[k] != nil
                            || store.dailyMoodValenceByDate[k] != nil
                            || journalDateKeysSet.contains(k)
                            || store.activeHabitDateKeys.contains(k) {
                            sumActive += 1
                        }
                        if let ls = e.lastSurahNumber, let sName = repository.surah(ls)?.name {
                            latestSurah = sName
                        }
                    }
                }

                slots.append(
                    HabitChartSlot(
                        index: i,
                        axisLabel: monthFmt.string(from: wEnd),
                        detailHeader: "\(shortFmt.string(from: wStart)) – \(shortFmt.string(from: wEnd))",
                        pagesRead: sumPages,
                        prayersDone: sumPrayers,
                        maxPrayersInSlot: 35,
                        activeDaysInSlot: sumActive,
                        maxDaysInSlot: 7,
                        surahHint: latestSurah,
                        fastedInSlot: sumFasted
                    )
                )
            }
        }

        // Build clean 5-Time Prayer Summary Rows
        let windowDaysCount = period.daySpan ?? max(1, orderedDates.count)
        let prayerRows: [PrayerSummaryRow] = obligatoryOrder.map { item in
            var pStreak = 0
            for back in 0..<365 {
                guard let d = cal.date(byAdding: .day, value: -back, to: todayStart) else { break }
                let k = QuranStore.dateKey(for: d)
                let e = (k == todayKey) ? store.worshipEntry(for: todayStart) : (store.dailyWorshipByDate[k] ?? DailyWorshipEntry())
                if e.completedPrayers.contains(item.id) {
                    pStreak += 1
                } else if back == 0 {
                    continue
                } else {
                    break
                }
            }
            return PrayerSummaryRow(
                id: item.id,
                label: item.kind.shortLabel(for: lang),
                completedCount: perPrayerMap[item.id] ?? 0,
                totalDays: windowDaysCount,
                currentStreak: pStreak
            )
        }

        let notesCount = store.journalNotes.filter { note in
            guard !note.isLocked else { return false }
            guard let cutoff = startCutoff else { return true }
            return note.updatedAt >= cutoff
        }.count

        let hlCount = store.textHighlights.filter { hl in
            guard let cutoff = startCutoff else { return true }
            return hl.updatedAt >= cutoff
        }.count

        let dominantMood = moodCounts.max(by: { $0.value < $1.value })?.key
        let allPages = store.readPagesAllTime.union(store.readPagesToday).union(pagesUnion)

        // Also count upcoming future planned tasks so planned agendas ahead are reflected!
        let futurePlannedCount: Int = store.agendaTasksByDate.reduce(0) { sum, pair in
            if pair.key > todayKey {
                return sum + pair.value.count
            }
            return sum
        }

        return HabitPeriodSnapshot(
            dateRangeLabel: dateRangeLabel,
            activeDaysCount: activeDays,
            totalWindowDays: windowDaysCount,
            longestStreak: max(longestStreak, store.streakDays),
            pagesReadCount: period == .allTime ? allPages.count : totalPagesLogged,
            goalMetDaysCount: goalMetDays,
            obligatoryPrayersLogged: obPrayers,
            fullFivePrayerDays: fullPrayerDays,
            sunnahPrayersLogged: sunnahPrayers,
            prayerRows: prayerRows,
            fastedDaysCount: fastDays,
            charityDaysCount: charityDays,
            agendaCompletedCount: agendaDoneCount,
            agendaPlannedCount: agendaTotalCount + futurePlannedCount,
            activeRoutinesCount: store.allRecurringAgendaItems.count,
            journalNotesCount: notesCount,
            highlightsCount: hlCount,
            dominantMood: dominantMood,
            slots: slots,
            isWeeklyAggregated: isWeekly
        )
    }

    @ViewBuilder
    private func summaryContentSections(
        snap: HabitPeriodSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isDark: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // 1. Interactive Mood Tracker Summary Card (Directly Underneath Streak Card on Me + Atmospheric Horizon Landscape!)
            moodTrackerSummaryCard(tokens: t, lang: lang, isDark: isDark)

            // 2. Clean Native Segmented Period Control
            QuranSegmentedPillTrack {
                ForEach(SummaryPeriod.allCases) { p in
                    let active = (selectedPeriod == p)
                    Button {
                        guard selectedPeriod != p else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            selectedPeriod = p
                            selectedSlotIndex = nil
                        }
                    } label: {
                        Text(p.title(for: lang))
                            .font(.system(size: 12.5, weight: active ? .semibold : .medium))
                            .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 34)
                            .modifier(ActiveGlassPillModifier(isActive: active, id: "habitSummaryPeriodPill", namespace: periodSegNamespace))
                    }
                    .buttonStyle(.plain)
                }
            }

            // 3. Native iOS Interactive Chart Card (Apple Health / Screen Time Style via SwiftCharts)
            nativeHealthChartCard(snap: snap, tokens: t, lang: lang, isDark: isDark)

            // 4. Clean Minimalist 5-Time Prayer Progress Card
            minimalistPrayerBreakdownCard(snap: snap, tokens: t, lang: lang)

            // 5. Native iOS Inset-Grouped Highlights Card (Unified Icon Colors!)
            nativeHighlightsGroupedCard(snap: snap, tokens: t, lang: lang, isDark: isDark)
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let snap = computeSnapshot(for: selectedPeriod, lang: lang)

        Group {
            if isInlineEmbedded {
                summaryContentSections(snap: snap, tokens: t, lang: lang, isDark: isDark)
            } else {
                ZStack(alignment: .top) {
                    QuranLiquidCanvas()

                    ScrollView(showsIndicators: false) {
                        summaryContentSections(snap: snap, tokens: t, lang: lang, isDark: isDark)
                            .padding(.horizontal, 18)
                            .quranSmartBottomClearance(hasNavbar: false)
                            .quranAdaptiveCanvasColumn()
                    }
                    .ignoresSafeArea(edges: .bottom)
                    .quranSubpageScrollTopClearance()
                    .quranStatusBarScrollBlur()

                    // Floating Native iOS 26 / 27 Liquid Glass Page Header
                    HStack(spacing: 8) {
                        Button {
                            QuranHaptics.light()
                            dismiss()
                        } label: {
                            QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 40, height: 40)
                                .contentShape(Circle())
                                .quranGlassOrb(interactive: true)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L.m(lang, en: "Back", id: "Kembali", nl: "Terug", fr: "Retour", de: "Zurück", zh: "返回", ja: "戻る"))

                        Text(
                            L.m(
                                lang,
                                en: "Habit Summary",
                                id: "Ringkasan Habit",
                                nl: "Gewoonte-overzicht",
                                fr: "Résumé des habitudes",
                                de: "Gewohnheitsübersicht",
                                zh: "日常功修概览",
                                ja: "習慣サマリー"
                            )
                        )
                        .font(.system(size: 15, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)

                        Spacer(minLength: 4)
                    }
                    .quranSubpageFloatingHeaderAnchor()
                    .quranAdaptiveCanvasColumn()
                    .zIndex(15)
                }
            }
        }
        .onChange(of: selectedSlotIndex) { oldVal, newVal in
            if newVal != nil && newVal != oldVal {
                QuranHaptics.selection()
            }
        }
    }

    // MARK: - Section 1: Genuine Apple SwiftCharts Activity Card

    @ViewBuilder
    private func nativeHealthChartCard(
        snap: HabitPeriodSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isDark: Bool
    ) -> some View {
        let dayGoal = max(1, store.dailyPageGoal)
        let selectedSlot: HabitChartSlot? = selectedSlotIndex.flatMap { idx in
            snap.slots.first(where: { $0.index == idx })
        }

        let targetLineValue: Int? = {
            switch selectedMetric {
            case .reading:
                return snap.isWeeklyAggregated ? (dayGoal * 7) : dayGoal
            case .prayers:
                return snap.isWeeklyAggregated ? 35 : 5
            case .activeDays:
                return nil
            }
        }()

        let chartTopDomain: Int = {
            let maxBar = snap.slots.map { $0.value(for: selectedMetric) }.max() ?? 0
            switch selectedMetric {
            case .reading:
                return max(maxBar + 1, (targetLineValue ?? dayGoal) + 1, 4)
            case .prayers:
                return snap.isWeeklyAggregated ? 35 : 5
            case .activeDays:
                return snap.isWeeklyAggregated ? 7 : 1
            }
        }()

        let xTickIndices: [Int] = {
            let n = snap.slots.count
            if n <= 7 { return Array(0..<n) }
            if n == 13 { return [0, 4, 8, 12] }
            return [0, 7, 14, 21, max(0, n - 1)]
        }()

        let headerEyebrow: String = selectedSlot?.detailHeader ?? snap.dateRangeLabel

        let primaryFigureAndUnit: (number: String, unit: String) = {
            if let slot = selectedSlot {
                switch selectedMetric {
                case .reading:
                    return ("\(slot.pagesRead)", L.pagesFull(lang).lowercased())
                case .prayers:
                    return ("\(slot.prayersDone)/\(slot.maxPrayersInSlot)", L.m(lang, en: "prayers", id: "waktu", nl: "gebeden", fr: "prières", de: "Gebete", zh: "次礼拜", ja: "回"))
                case .activeDays:
                    if snap.isWeeklyAggregated {
                        return ("\(slot.activeDaysInSlot)/7", L.daysUnit(lang).lowercased())
                    } else {
                        let status = slot.activeDaysInSlot > 0
                            ? L.m(lang, en: "Active", id: "Aktif", nl: "Actief", fr: "Actif", de: "Aktiv", zh: "已记录", ja: "記録あり")
                            : L.m(lang, en: "No Entry", id: "Belum Tercatat", nl: "Geen log", fr: "Aucun suivi", de: "Kein Eintrag", zh: "无记录", ja: "記録なし")
                        return (status, "")
                    }
                }
            } else {
                switch selectedMetric {
                case .reading:
                    return ("\(snap.pagesReadCount)", L.pagesFull(lang).lowercased())
                case .prayers:
                    return ("\(snap.obligatoryPrayersLogged)", L.m(lang, en: "prayers", id: "waktu sholat", nl: "gebeden", fr: "prières", de: "Gebete", zh: "次主命拜", ja: "回の礼拝"))
                case .activeDays:
                    return ("\(snap.activeDaysCount)", L.m(lang, en: "active days", id: "hari aktif", nl: "actieve dagen", fr: "jours actifs", de: "aktive Tage", zh: "天活跃", ja: "日アクティブ"))
                }
            }
        }()

        let subtitleLine: String = {
            if let slot = selectedSlot {
                var notes: [String] = []
                if let sName = slot.surahHint, slot.pagesRead > 0 {
                    notes.append(sName)
                }
                if selectedMetric != .prayers && slot.prayersDone > 0 {
                    notes.append(L.m(lang, en: "Prayers \(slot.prayersDone)/\(slot.maxPrayersInSlot)", id: "Sholat \(slot.prayersDone)/\(slot.maxPrayersInSlot)", nl: "Gebed \(slot.prayersDone)/\(slot.maxPrayersInSlot)", fr: "Prière \(slot.prayersDone)/\(slot.maxPrayersInSlot)", de: "Gebet \(slot.prayersDone)/\(slot.maxPrayersInSlot)", zh: "礼拜 \(slot.prayersDone)/\(slot.maxPrayersInSlot)", ja: "礼拝 \(slot.prayersDone)/\(slot.maxPrayersInSlot)"))
                }
                if slot.fastedInSlot > 0 {
                    notes.append(snap.isWeeklyAggregated ? "\(L.m(lang, en: "Fasted", id: "Puasa", nl: "Gevast", fr: "Jeûne", de: "Gefastet", zh: "斋戒", ja: "断食")) \(slot.fastedInSlot)x" : L.m(lang, en: "Fasted", id: "Puasa", nl: "Gevast", fr: "Jeûné", de: "Gefastet", zh: "已斋戒", ja: "断食"))
                }
                if notes.isEmpty {
                    return L.m(lang, en: "Tap bar again to clear selection", id: "Ketuk grafik untuk kembali ke total", nl: "Tik nogmaals om te wissen", fr: "Toucher pour réinitialiser", de: "Tippen zum Zurücksetzen", zh: "点按空白处返回总计", ja: "タップして合計に戻る")
                }
                return notes.joined(separator: " · ")
            } else {
                switch selectedMetric {
                case .reading:
                    let avg = Double(snap.pagesReadCount) / Double(max(1, snap.totalWindowDays))
                    let avgStr = String(format: avg >= 10 ? "%.0f" : "%.1f", avg)
                    return L.m(
                        lang,
                        en: "Daily average \(avgStr) pg · Goal \(dayGoal) pg (\(snap.goalMetDaysCount)× met)",
                        id: "Rata-rata \(avgStr) hal/hari · Target \(dayGoal) hal (\(snap.goalMetDaysCount)× tercapai)",
                        nl: "Gemiddeld \(avgStr) p/dag · Doel \(dayGoal) p",
                        fr: "Moyenne \(avgStr) p/jour · Objectif \(dayGoal) p",
                        de: "Ø \(avgStr) S/Tag · Ziel \(dayGoal) S",
                        zh: "日均 \(avgStr) 页 · 目标 \(dayGoal) 页",
                        ja: "1日平均 \(avgStr)頁 · 目標 \(dayGoal)頁"
                    )
                case .prayers:
                    return L.m(
                        lang,
                        en: "\(snap.fullFivePrayerDays) full 5/5 days in this period",
                        id: "\(snap.fullFivePrayerDays) hari sholat penuh 5/5 pada periode ini",
                        nl: "\(snap.fullFivePrayerDays) volledige 5/5 dagen",
                        fr: "\(snap.fullFivePrayerDays) jours complets 5/5",
                        de: "\(snap.fullFivePrayerDays) volle 5/5 Tage",
                        zh: "本周期内 \(snap.fullFivePrayerDays) 天满 5/5 主命拜",
                        ja: "期間中 5/5 達成 \(snap.fullFivePrayerDays)日"
                    )
                case .activeDays:
                    let pct = min(100, Int((Double(snap.activeDaysCount) / Double(max(1, snap.totalWindowDays)) * 100.0).rounded()))
                    return L.m(
                        lang,
                        en: "Current streak \(store.streakDays)d · Best \(snap.longestStreak)d · \(pct)%",
                        id: "Beruntun \(store.streakDays) hari · Terbaik \(snap.longestStreak) hari · \(pct)%",
                        nl: "Reeks \(store.streakDays)d · Beste \(snap.longestStreak)d · \(pct)%",
                        fr: "Série \(store.streakDays)j · Record \(snap.longestStreak)j · \(pct)%",
                        de: "Serie \(store.streakDays)T · Rekord \(snap.longestStreak)T · \(pct)%",
                        zh: "当前连续 \(store.streakDays) 天 · 最佳 \(snap.longestStreak) 天 · \(pct)%",
                        ja: "現在連続 \(store.streakDays)日 · 最長 \(snap.longestStreak)日 · \(pct)%"
                    )
                }
            }
        }()

        VStack(alignment: .leading, spacing: 14) {
            // Metric Pill Selector (Tilawah · Sholat · Konsistensi)
            HStack(spacing: 4) {
                ForEach(ChartMetric.allCases) { metric in
                    let active = (selectedMetric == metric)
                    Button {
                        guard selectedMetric != metric else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            selectedMetric = metric
                            selectedSlotIndex = nil
                        }
                    } label: {
                        Text(metric.title(for: lang))
                            .font(.system(size: 12, weight: active ? .semibold : .medium))
                            .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 30)
                            .background {
                                if active {
                                    Capsule(style: .continuous)
                                        .fill(t.elevatedSurface)
                                        .shadow(color: Color.black.opacity(isDark ? 0.22 : 0.06), radius: 3, x: 0, y: 1)
                                        .matchedGeometryEffect(id: "habitNativeChartMetric", in: chartMetricNamespace)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(t.insetSurface, in: Capsule(style: .continuous))

            // Apple Health Style Summary Header
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(headerEyebrow)
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(selectedSlot != nil ? t.accent : t.secondaryInk)

                    Spacer()

                    if selectedSlot != nil {
                        Button {
                            QuranHaptics.light()
                            selectedSlotIndex = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(t.secondaryInk.opacity(0.6))
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(primaryFigureAndUnit.number)
                        .font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit())
                        .tracking(-0.6)
                        .foregroundStyle(t.primaryInk)
                        .contentTransition(.numericText())

                    if !primaryFigureAndUnit.unit.isEmpty {
                        Text(primaryFigureAndUnit.unit)
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                    }
                }

                Text(subtitleLine)
                    .font(.system(size: 12, weight: .regular).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
            }

            // First-Party Native iOS SwiftCharts Bar Chart
            Chart {
                if let goalY = targetLineValue {
                    RuleMark(y: .value("Goal", goalY))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .foregroundStyle(t.softGold.opacity(0.65))
                }

                if let selIdx = selectedSlotIndex {
                    RuleMark(x: .value("Selected", selIdx))
                        .lineStyle(StrokeStyle(lineWidth: 1))
                        .foregroundStyle(t.secondaryInk.opacity(0.35))
                }

                ForEach(snap.slots) { slot in
                    let val = slot.value(for: selectedMetric)
                    let isSelected = (selectedSlotIndex == slot.index)
                    let isDimmed = (selectedSlotIndex != nil && !isSelected)
                    let barColor: Color = {
                        if val == 0 { return t.insetSurface }
                        if isDimmed { return t.accent.opacity(0.30) }
                        return t.accent
                    }()

                    BarMark(
                        x: .value("Index", slot.index),
                        y: .value("Value", val)
                    )
                    .foregroundStyle(barColor)
                    .clipShape(RoundedRectangle(cornerRadius: snap.slots.count > 15 ? 2.5 : 4.5, style: .continuous))
                }
            }
            .chartYScale(domain: 0...chartTopDomain)
            .chartXScale(domain: -0.5...(Double(max(1, snap.slots.count)) - 0.5))
            .chartXSelection(value: $selectedSlotIndex)
            .chartYAxis {
                if selectedMetric == .activeDays && !snap.isWeeklyAggregated {
                    AxisMarks(values: [0, 1]) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(t.hairline)
                    }
                } else {
                    AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(t.hairline)
                        AxisValueLabel {
                            if let intVal = value.as(Int.self) {
                                Text("\(intVal)")
                                    .font(.system(size: 10, weight: .regular).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                            }
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: xTickIndices) { value in
                    if let idx = value.as(Int.self), idx >= 0, idx < snap.slots.count {
                        AxisValueLabel {
                            Text(snap.slots[idx].axisLabel)
                                .font(.system(size: 10, weight: .regular).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }
                    }
                }
            }
            .frame(height: 156)
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20, clipsContent: false)
    }

    // MARK: - Section 2: Clean Minimalist 5-Time Prayer Breakdown

    @ViewBuilder
    private func minimalistPrayerBreakdownCard(
        snap: HabitPeriodSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .center) {
                Text(
                    L.m(
                        lang,
                        en: "Daily Prayers",
                        id: "Sholat Lima Waktu",
                        nl: "Dagelijkse gebeden",
                        fr: "Prières quotidiennes",
                        de: "Tägliche Gebete",
                        zh: "每日五番礼拜",
                        ja: "毎日の礼拝"
                    )
                )
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(t.primaryInk)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    store.openPrayerTimesPage()
                } label: {
                    HStack(spacing: 4) {
                        Text(
                            L.m(
                                lang,
                                en: "\(snap.fullFivePrayerDays) full days",
                                id: "\(snap.fullFivePrayerDays) hari penuh",
                                nl: "\(snap.fullFivePrayerDays) volle dagen",
                                fr: "\(snap.fullFivePrayerDays) jours complets",
                                de: "\(snap.fullFivePrayerDays) volle Tage",
                                zh: "\(snap.fullFivePrayerDays) 天满拜",
                                ja: "\(snap.fullFivePrayerDays)日達成"
                            )
                        )
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(t.secondaryInk)
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: 11) {
                ForEach(snap.prayerRows) { row in
                    let isSelected = (focusedPrayerID == row.id)
                    let ratio = min(1.0, Double(row.completedCount) / Double(max(1, row.totalDays)))
                    let pct = Int((ratio * 100.0).rounded())

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            focusedPrayerID = isSelected ? nil : row.id
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 10) {
                                Text(row.label)
                                    .font(.system(size: 13.5, weight: isSelected ? .semibold : .regular))
                                    .foregroundStyle(t.primaryInk)
                                    .frame(width: 62, alignment: .leading)

                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule(style: .continuous)
                                            .fill(t.insetSurface)
                                        if ratio > 0 {
                                            Capsule(style: .continuous)
                                                .fill(isSelected ? t.softGold : t.accent)
                                                .frame(width: max(6, geo.size.width * ratio))
                                        }
                                    }
                                }
                                .frame(height: 6)

                                Text(isSelected ? "\(pct)%" : "\(row.completedCount)/\(row.totalDays)")
                                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                                    .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk)
                                    .frame(width: 46, alignment: .trailing)
                            }

                            if isSelected && row.currentStreak > 0 {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Current streak: \(row.currentStreak) days in a row",
                                        id: "Tercatat \(row.currentStreak) hari berturut-turut",
                                        nl: "\(row.currentStreak) dagen op rij",
                                        fr: "\(row.currentStreak) jours consécutifs",
                                        de: "\(row.currentStreak) Tage in Folge",
                                        zh: "已连续记录 \(row.currentStreak) 天",
                                        ja: "\(row.currentStreak)日連続で記録"
                                    )
                                )
                                .font(.system(size: 11, weight: .regular))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 72)
                                .transition(.opacity)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20, clipsContent: false)
    }

    // MARK: - Section 2B: Interactive Mood Tracker Summary Card on Me Page

    @ViewBuilder
    private func moodTrackerSummaryCard(
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isDark: Bool
    ) -> some View {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let allRecorded = store.sortedRecordedMoodValences
        let byKey: [String: Double] = Dictionary(uniqueKeysWithValues: allRecorded.map { ($0.key, $0.valence) })

        let recent7Days: [(key: String, date: Date, valence: Double?)] = (0..<7).reversed().compactMap { offset in
            guard let d = cal.date(byAdding: .day, value: -offset, to: todayStart) else { return nil }
            let k = QuranStore.dateKey(for: d)
            return (k, d, byKey[k])
        }

        let periodLogged: [(key: String, date: Date, valence: Double)] = {
            if let span = selectedPeriod.daySpan,
               let cutoff = cal.date(byAdding: .day, value: -(span - 1), to: todayStart) {
                return allRecorded.filter { $0.date >= cutoff && $0.date <= todayStart }
            }
            return allRecorded
        }()

        let inspectedItem = recent7Days.first(where: { $0.key == inspectedMoodDayKey })
        let headlineValence: Double? = {
            if let item = inspectedItem {
                return item.valence
            }
            if let todayVal = byKey[QuranStore.dateKey(for: todayStart)] {
                return todayVal
            }
            guard !periodLogged.isEmpty else { return nil }
            return periodLogged.map(\.valence).reduce(0, +) / Double(periodLogged.count)
        }()

        let brightCount = periodLogged.filter { $0.valence >= 0.25 }.count
        let balancedCount = periodLogged.filter { $0.valence > -0.25 && $0.valence < 0.25 }.count
        let quietCount = periodLogged.filter { $0.valence <= -0.25 }.count
        let totalLogged = periodLogged.count

        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .center) {
                Text(
                    L.m(
                        lang,
                        en: "Mood Summary",
                        id: "Ringkasan Mood",
                        nl: "Stemmingsoverzicht",
                        fr: "Résumé d’humeur",
                        de: "Stimmungsübersicht",
                        zh: "心情概览",
                        ja: "気分サマリー"
                    )
                )
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(t.primaryInk)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    if let onOpenMoodTracker {
                        onOpenMoodTracker()
                    } else {
                        store.selectedTab = .bookmarks
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(
                            totalLogged > 0
                                ? L.m(lang, en: "\(totalLogged) days", id: "\(totalLogged) hari", nl: "\(totalLogged) dgn", fr: "\(totalLogged) j.", de: "\(totalLogged) Tage", zh: "\(totalLogged) 天", ja: "\(totalLogged)日")
                                : L.m(lang, en: "Open Moods", id: "Buka Mood", nl: "Openen", fr: "Ouvrir", de: "Öffnen", zh: "查看", ja: "開く")
                        )
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(t.secondaryInk)
                }
                .buttonStyle(.plain)
            }

            // Headline Current / Inspected Botanical Bloom + Nuance
            HStack(spacing: 11) {
                ZStack {
                    Circle()
                        .fill(t.insetSurface)
                        .frame(width: 38, height: 38)

                    if let v = headlineValence {
                        MoodLayeredStateOfMindBloom(valence: v, size: 27, isDark: isDark)
                    } else {
                        MoodLayeredStateOfMindBloom(valence: 0.0, size: 24, isDark: isDark)
                            .opacity(0.45)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        headlineValence.map { DailyJournalMood.gentleNuanceLabel(for: $0, lang: lang) }
                            ?? L.m(lang, en: "No mood logged yet", id: "Belum ada catatan mood", nl: "Nog geen stemming", fr: "Aucune humeur notée", de: "Noch keine Stimmung", zh: "暂无心情记录", ja: "まだ記録がありません")
                    )
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                    Text(
                        inspectedItem.map {
                            QuranCachedDateFormatter.string(from: $0.date, format: "EEEE, d MMM", localeID: lang.localeIdentifier)
                        } ?? (
                            byKey[QuranStore.dateKey(for: todayStart)] != nil
                                ? L.today(lang)
                                : snapDateCaption(totalLogged: totalLogged, lang: lang)
                        )
                    )
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
                }

                Spacer(minLength: 4)
            }

            // Interactive 7-Day Botanical Flower Strip
            HStack(spacing: 0) {
                ForEach(recent7Days, id: \.key) { day in
                    let isSelected = (inspectedMoodDayKey == day.key)
                    let isToday = cal.isDateInToday(day.date)
                    let shortDay = QuranCachedDateFormatter.string(
                        from: day.date,
                        format: "EEEEE",
                        localeID: lang.localeIdentifier
                    ).uppercased()

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            inspectedMoodDayKey = isSelected ? nil : day.key
                        }
                    } label: {
                        VStack(spacing: 5) {
                            ZStack {
                                Circle()
                                    .fill(isSelected ? t.accent.opacity(0.14) : t.insetSurface.opacity(0.75))
                                    .frame(width: 32, height: 32)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(
                                                isSelected ? t.accent.opacity(0.55) : (isToday ? t.strongHairline : Color.clear),
                                                lineWidth: isSelected ? 1.1 : 0.75
                                            )
                                    )

                                if let v = day.valence {
                                    MoodLayeredStateOfMindBloom(valence: v, size: 22, isDark: isDark)
                                } else {
                                    Circle()
                                        .fill(t.secondaryInk.opacity(0.22))
                                        .frame(width: 4.5, height: 4.5)
                                }
                            }

                            Text(shortDay)
                                .font(.system(size: 10, weight: (isSelected || isToday) ? .semibold : .regular))
                                .foregroundStyle(isSelected ? t.accent : (isToday ? t.primaryInk : t.secondaryInk))
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            // Proportional Period Spectrum Balance Strip (when >= 1 mood is logged)
            if totalLogged > 0 {
                let brightSp = ContinuousMoodSpectrum.sample(valence: 0.78, isDark: isDark).accent
                let calmSp = ContinuousMoodSpectrum.sample(valence: 0.0, isDark: isDark).accent
                let quietSp = ContinuousMoodSpectrum.sample(valence: -0.62, isDark: isDark).accent

                VStack(spacing: 6) {
                    GeometryReader { geo in
                        let w = max(20, geo.size.width)
                        let fBright = CGFloat(brightCount) / CGFloat(totalLogged)
                        let fBal = CGFloat(balancedCount) / CGFloat(totalLogged)
                        let fQuiet = CGFloat(quietCount) / CGFloat(totalLogged)

                        HStack(spacing: 2.5) {
                            if brightCount > 0 {
                                Capsule(style: .continuous)
                                    .fill(brightSp)
                                    .frame(width: max(8, w * fBright - 2))
                            }
                            if balancedCount > 0 {
                                Capsule(style: .continuous)
                                    .fill(calmSp)
                                    .frame(width: max(8, w * fBal - 2))
                            }
                            if quietCount > 0 {
                                Capsule(style: .continuous)
                                    .fill(quietSp)
                                    .frame(width: max(8, w * fQuiet - 2))
                            }
                        }
                    }
                    .frame(height: 6)

                    HStack(spacing: 12) {
                        moodLegendDot(
                            color: brightSp,
                            label: "\(DailyJournalMood.gentleNuanceLabel(for: 0.78, lang: lang)) \(brightCount)",
                            tokens: t
                        )
                        moodLegendDot(
                            color: calmSp,
                            label: "\(DailyJournalMood.gentleNuanceLabel(for: 0.0, lang: lang)) \(balancedCount)",
                            tokens: t
                        )
                        moodLegendDot(
                            color: quietSp,
                            label: "\(DailyJournalMood.gentleNuanceLabel(for: -0.62, lang: lang)) \(quietCount)",
                            tokens: t
                        )
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .padding(16)
        .background(
            QuranMoodSummaryOpticalBackdrop(
                edition: theme,
                tokens: t,
                isDark: isDark,
                valence: headlineValence,
                isPaused: store.selectedTab != .settings || store.isInsideSettingsSubpage
            )
        )
    }

    private func snapDateCaption(totalLogged: Int, lang: AppLanguage) -> String {
        if totalLogged > 0 {
            return L.m(
                lang,
                en: "Period average · \(selectedPeriod.title(for: lang))",
                id: "Rata-rata periode · \(selectedPeriod.title(for: lang))",
                nl: "Gemiddelde · \(selectedPeriod.title(for: lang))",
                fr: "Moyenne · \(selectedPeriod.title(for: lang))",
                de: "Durchschnitt · \(selectedPeriod.title(for: lang))",
                zh: "周期均值 · \(selectedPeriod.title(for: lang))",
                ja: "期間平均 · \(selectedPeriod.title(for: lang))"
            )
        }
        return L.m(
            lang,
            en: "Slide the mood bar in Journal anytime",
            id: "Geser bar mood di halaman Jurnal kapan saja",
            nl: "Gebruik de stemmingsbalk in Dagboek",
            fr: "Glissez la barre d’humeur dans Journal",
            de: "Stimmungsregler im Journal nutzen",
            zh: "可在札记页随时滑动记录今日心情",
            ja: "ジャーナルの気分バーから記録できます"
        )
    }

    private func moodLegendDot(color: Color, label: String, tokens t: QuranThemeTokens) -> some View {
        HStack(spacing: 4.5) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
        }
    }

    // MARK: - Section 3: Native iOS Inset-Grouped Highlights List

    @ViewBuilder
    private func nativeHighlightsGroupedCard(
        snap: HabitPeriodSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isDark: Bool
    ) -> some View {
        let allTimePages = store.readPagesAllTime.union(store.readPagesToday).count
        let qadhaLeft = max(0, store.qadhaTargetDays - store.qadhaCompletedDays)
        let adhkarDoneToday = store.adhkarCountsToday.values.filter { $0 > 0 }.count
        let unifiedTint = t.accent

        let fastingSubtitle: String = {
            if qadhaLeft > 0 {
                return L.m(
                    lang,
                    en: "\(qadhaLeft) Qadha days remaining",
                    id: "Sisa Qadha \(qadhaLeft) hari",
                    nl: "\(qadhaLeft) Qadha-dagen over",
                    fr: "\(qadhaLeft) jours Qadha restants",
                    de: "Noch \(qadhaLeft) Qadha-Tage",
                    zh: "剩余补斋 \(qadhaLeft) 天",
                    ja: "残りカダー \(qadhaLeft)日"
                )
            }
            return store.hijriDateString(date: Date())
        }()

        let journalSubtitle: String = {
            var base = L.m(
                lang,
                en: "\(snap.highlightsCount) verse highlights",
                id: "\(snap.highlightsCount) sorotan ayat",
                nl: "\(snap.highlightsCount) markeringen",
                fr: "\(snap.highlightsCount) surlignages",
                de: "\(snap.highlightsCount) Markierungen",
                zh: "\(snap.highlightsCount) 处经文高亮",
                ja: "ハイライト \(snap.highlightsCount)件"
            )
            if let mood = snap.dominantMood {
                base += " · \(mood.title(for: lang))"
            }
            return base
        }()

        let routinesSubtitle: String = {
            var parts: [String] = []
            if snap.activeRoutinesCount > 0 {
                parts.append(
                    L.m(
                        lang,
                        en: "\(snap.activeRoutinesCount) routines",
                        id: "\(snap.activeRoutinesCount) rutinitas aktif",
                        nl: "\(snap.activeRoutinesCount) routines",
                        fr: "\(snap.activeRoutinesCount) routines",
                        de: "\(snap.activeRoutinesCount) Routinen",
                        zh: "\(snap.activeRoutinesCount) 项日常",
                        ja: "\(snap.activeRoutinesCount)件の習慣"
                    )
                )
            }
            if snap.charityDaysCount > 0 {
                parts.append(
                    L.m(
                        lang,
                        en: "Charity \(snap.charityDaysCount)×",
                        id: "Sedekah \(snap.charityDaysCount)×",
                        nl: "Sadaqah \(snap.charityDaysCount)×",
                        fr: "Sadaqa \(snap.charityDaysCount)×",
                        de: "Sadaqa \(snap.charityDaysCount)×",
                        zh: "施舍 \(snap.charityDaysCount)次",
                        ja: "喜捨 \(snap.charityDaysCount)回"
                    )
                )
            }
            if parts.isEmpty {
                return L.m(
                    lang,
                    en: snap.agendaPlannedCount > 0 ? "\(snap.agendaPlannedCount) planned in Today" : "Plan daily habits & charity in Today",
                    id: snap.agendaPlannedCount > 0 ? "\(snap.agendaPlannedCount) terjadwal di Hari Ini" : "Atur agenda & habit rutin di Hari Ini",
                    nl: "Plan routines in Vandaag",
                    fr: "Planifier dans Aujourd’hui",
                    de: "Routinen unter Heute planen",
                    zh: "在今日页规划日常功修",
                    ja: "今日タブで習慣を設定"
                )
            }
            return parts.joined(separator: " · ")
        }()

        let routinesValue: String = {
            if snap.agendaPlannedCount > 0 {
                return "\(snap.agendaCompletedCount)/\(snap.agendaPlannedCount)"
            }
            if snap.charityDaysCount > 0 {
                return "\(snap.charityDaysCount)×"
            }
            return "0"
        }()

        VStack(spacing: 0) {
            nativeHighlightRow(
                customTabGlyph: .mushafBook,
                icon: "book",
                iconTint: unifiedTint,
                title: L.m(lang, en: "Khatam Progress", id: "Progres Khatam", nl: "Khatam-voortgang", fr: "Progression Khatam", de: "Khatam-Fortschritt", zh: "通读进度", ja: "ハタム進捗"),
                subtitle: "\(allTimePages) / 604 \(L.pagesFull(lang).lowercased())",
                value: store.khatamPercentText,
                tokens: t,
                isDark: isDark
            ) {
                QuranHaptics.selection()
                store.showKhatamSheet = true
            }

            Divider()
                .overlay(t.hairline)
                .padding(.leading, 56)

            nativeHighlightRow(
                icon: "calendar.badge.checkmark",
                iconTint: unifiedTint,
                title: L.m(lang, en: "Routines & Charity", id: "Agenda & Sedekah", nl: "Routines & Sadaqah", fr: "Routines & Sadaqa", de: "Routinen & Sadaqa", zh: "日常规划与施舍", ja: "習慣プランと喜捨"),
                subtitle: routinesSubtitle,
                value: routinesValue,
                tokens: t,
                isDark: isDark
            ) {
                QuranHaptics.selection()
                if !isInlineEmbedded {
                    dismiss()
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + (isInlineEmbedded ? 0.02 : 0.12)) {
                    store.selectedTab = .search
                }
            }

            Divider()
                .overlay(t.hairline)
                .padding(.leading, 56)

            nativeHighlightRow(
                icon: "moon.stars",
                iconTint: unifiedTint,
                title: L.m(lang, en: "Fasting & Qadha", id: "Puasa & Qadha", nl: "Vasten & Qadha", fr: "Jeûne & Qadha", de: "Fasten & Qadha", zh: "斋戒与补斋", ja: "断食とカダー"),
                subtitle: fastingSubtitle,
                value: "\(snap.fastedDaysCount) \(L.daysUnit(lang).lowercased())",
                tokens: t,
                isDark: isDark
            ) {
                QuranHaptics.selection()
                store.openFastingPage()
            }

            Divider()
                .overlay(t.hairline)
                .padding(.leading, 56)

            nativeHighlightRow(
                icon: "circle.dotted",
                iconTint: unifiedTint,
                title: L.m(lang, en: "Adhkar & Tasbih", id: "Dzikir & Tasbih", nl: "Adhkar & Tasbih", fr: "Adhkar & Tasbih", de: "Adhkar & Tasbih", zh: "赞词与念珠", ja: "ズィクルとタスビーフ"),
                subtitle: "\(L.tasbihTitle(lang)) \(store.tasbihCount)" + (snap.charityDaysCount > 0 ? " · \(L.m(lang, en: "Charity", id: "Sedekah", nl: "Sadaqah", fr: "Sadaqa", de: "Sadaqa", zh: "施舍", ja: "喜捨")) \(snap.charityDaysCount)x" : ""),
                value: L.m(lang, en: "\(adhkarDoneToday) today", id: "\(adhkarDoneToday) hari ini", nl: "\(adhkarDoneToday) vandaag", fr: "\(adhkarDoneToday) auj.", de: "\(adhkarDoneToday) heute", zh: "今日 \(adhkarDoneToday)", ja: "今日 \(adhkarDoneToday)"),
                tokens: t,
                isDark: isDark
            ) {
                QuranHaptics.selection()
                store.openAdhkar()
            }

            Divider()
                .overlay(t.hairline)
                .padding(.leading, 56)

            nativeHighlightRow(
                icon: "bookmark",
                iconTint: unifiedTint,
                title: L.m(lang, en: "Notes & Highlights", id: "Catatan & Sorotan", nl: "Notities & markeringen", fr: "Notes & surlignages", de: "Notizen & Markierungen", zh: "札记与高亮", ja: "ノートとハイライト"),
                subtitle: journalSubtitle,
                value: "\(snap.journalNotesCount)",
                tokens: t,
                isDark: isDark
            ) {
                QuranHaptics.selection()
                if !isInlineEmbedded {
                    dismiss()
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + (isInlineEmbedded ? 0.02 : 0.12)) {
                    store.selectedTab = .bookmarks
                }
            }
        }
        .quranEditorialSurface(cornerRadius: 20, clipsContent: false)
    }

    private func nativeHighlightRow(
        customTabGlyph: QuranGlyph? = nil,
        icon: String,
        iconTint: Color,
        title: String,
        subtitle: String,
        value: String,
        tokens t: QuranThemeTokens,
        isDark: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Group {
                    if let customTabGlyph {
                        Image(uiImage: QuranRoundedTabIcon.image(for: customTabGlyph))
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 17, height: 17)
                    } else {
                        Image(systemName: icon)
                            .font(.system(size: 13.5, weight: .semibold))
                    }
                }
                .foregroundStyle(iconTint)
                .frame(width: 30, height: 30)
                .background(iconTint.opacity(isDark ? 0.18 : 0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)

                    Text(subtitle)
                        .font(.system(size: 12, weight: .regular).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                HStack(spacing: 5) {
                    Text(value)
                        .font(.system(size: 13.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(t.secondaryInk.opacity(0.55))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
