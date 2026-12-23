import SwiftUI

struct QuranHomeView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
    @EnvironmentObject private var qibla: QuranQiblaService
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
    @State private var currentTimeZone: TimeZone = .current
    @State private var isPrayerSlimPill: Bool = false
    @State private var isHomeScrolling: Bool = false
    @State private var lastScrollBand: Int = 0
    @State private var dailyTafsirTarget: TafsirSheetTarget? = nil
    @State private var isEditingWidgets: Bool = false
    @State private var jiggleInactivityTask: Task<Void, Never>? = nil
    @State private var widgetGridWidth: CGFloat = 354
    @State private var showEmptyCanvasAddWidgetPrompt: Bool = false
    @State private var emptyCanvasPromptTask: Task<Void, Never>? = nil

    // Inline Expanding Native Liquid Glass Smart Search & Verse Jump State (Unified Quick Jump + Search!)
    @State private var isSearchExpanded: Bool = false
    @State private var searchQuery: String = ""
    @State private var searchScope: InlineSearchScope = .all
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
        case .makkiyah: return repository.surahs.filter(\.isMakkiyah)
        case .madaniyah: return repository.surahs.filter { !$0.isMakkiyah }
        case .sajdah: return repository.surahs.filter(\.hasSajda)
        }
    }

    // Pairs consecutive `.small` (Square) widget slots into 2-up rows just like iOS Home Screen!
    private enum WidgetGridRow: Identifiable {
        case wide(HomeWidgetSlot)
        case pair(HomeWidgetSlot, HomeWidgetSlot?)

        var id: String {
            switch self {
            case .wide(let s): return "wide-\(s.id.uuidString)"
            case .pair(let a, let b): return "pair-\(a.id.uuidString)-\(b?.id.uuidString ?? "single")"
            }
        }
    }

    private var widgetGridRows: [WidgetGridRow] {
        let slots = store.homeWidgetSlots
        var rows: [WidgetGridRow] = []
        var idx = 0
        while idx < slots.count {
            let current = slots[idx]
            if current.size == .medium {
                rows.append(.wide(current))
                idx += 1
            } else {
                if idx + 1 < slots.count && slots[idx + 1].size == .small {
                    rows.append(.pair(current, slots[idx + 1]))
                    idx += 2
                } else {
                    rows.append(.pair(current, nil))
                    idx += 1
                }
            }
        }
        return rows
    }

    var body: some View {
        let inRamadan = store.isHijriRamadan()

        NavigationStack(path: $store.navigationPath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                if isSearchExpanded {
                    // Dedicated Inline Search Workspace (Shown while other Home components hide smoothly!)
                    inlineSearchWorkspace
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .offset(y: 8)),
                                removal: AnyTransition(.blurReplace)
                            )
                        )
                } else {
                    // Main Read Feed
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

                                    if !store.homeWidgetSlots.isEmpty || isEditingWidgets || showEmptyCanvasAddWidgetPrompt {
                                        iosWidgetStackGridSection
                                    }

                                    browseAndFilterRow
                                        .padding(.top, 2)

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
                            .onGeometryChange(for: CGFloat.self) { geo in
                                geo.size.width - 36
                            } action: { nextW in
                                if nextW > 180 && abs(nextW - widgetGridWidth) > 0.5 {
                                    widgetGridWidth = nextW
                                }
                            }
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
                        .onReceive(NotificationCenter.default.publisher(for: .quranActiveTabReselected)) { note in
                            guard (note.userInfo?["index"] as? Int) == 0,
                                  store.navigationPath.isEmpty else { return }
                            QuranHaptics.selection()
                            lastScrollBand = 0
                            withAnimation(QuranLiquidSpring.viscous) {
                                isPrayerSlimPill = false
                                showEmptyCanvasAddWidgetPrompt = false
                                homeScrollProxy.scrollTo("read-root-top", anchor: .top)
                            }
                        }
                        .onScrollPhaseChange { _, phase in
                            let moving = (phase != .idle)
                            if isHomeScrolling != moving {
                                isHomeScrolling = moving
                            }
                        }
                        .onScrollGeometryChange(for: Int.self) { geo in
                            let y = max(0, geo.contentOffset.y + geo.contentInsets.top)
                            let maxOffset = max(1, geo.contentSize.height - geo.containerSize.height)
                            let clamped = min(y, maxOffset)
                            return Int((clamped / 10.0).rounded(.down))
                        } action: { _, nextBand in
                            let delta = nextBand - lastScrollBand
                            guard delta != 0 else { return }
                            lastScrollBand = nextBand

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
                    }
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.985))
                        )
                    )
                }

                // Sticky Floating Liquid Glass Header (Morphs seamlessly into Top Liquid Glass Search Bar!)
                headerBar
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .quranAdaptiveCanvasColumn()
                    .zIndex(20)
            }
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
                    .environmentObject(store)
                    .environmentObject(tafsir)
            }
            .onAppear {
                if let lr = store.lastRead, let s = repository.surah(lr.surahNumber) {
                    store.syncWidgetSharedDefaults(surahName: s.name, surahArabic: s.arabicName)
                } else {
                    store.syncWidgetSharedDefaults()
                }
            }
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
                    .transition(QuranTransition.microPop)
                    .accessibilityLabel(L.cancelLabelShort(lang))
                } else {
                    // Normal Header: Dynamic-Island Prayer Pill + Single Unified Smart Search & Verse Jump Orb!
                    HomePrayerHeaderPill(
                        presetID: store.prayerCityPresetID,
                        timeZone: currentTimeZone,
                        language: lang,
                        isSlim: isPrayerSlimPill,
                        isRamadanActive: store.isHijriRamadan(),
                        glassNamespace: prayerPillNamespace
                    ) {
                        QuranHaptics.selection()
                        store.openPrayerTimesPage()
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.94, anchor: .leading)))

                    Spacer(minLength: 2)

                    // Circular Native Liquid Glass Habit & Worship Summary Orb (Pushes Full Habit Summary Page!)
                    Button {
                        QuranHaptics.selection()
                        store.openHabitSummaryPage()
                    } label: {
                        QuranHabitOrbitIcon(size: iconSz, strokeWidth: 1.8)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: orbSize, height: orbSize)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .trailing)))
                    .accessibilityLabel(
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
                    .accessibilityLabel(L.smartSearchAndJumpTitle(lang))
                }
            }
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
                    // 1. Unified Specific Verse & Juz Navigator Card (Replaces Separate Quick Jump Drawer — Zero Pages Option!)
                    inlineUnifiedNavigatorCard(tokens: t, lang: lang)

                    // 1B. Instant Topic & Theme Discovery Chips
                    VStack(alignment: .leading, spacing: 9) {
                        Text(L.searchByTopic(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 7) {
                                ForEach(L.topicSuggestions(lang), id: \.self) { topic in
                                    Button {
                                        QuranHaptics.selection()
                                        isSearchFieldFocused = false
                                        withAnimation(QuranLiquidSpring.morph) {
                                            searchQuery = topic
                                        }
                                    } label: {
                                        HStack(spacing: 5) {
                                            QuranRoundedIcon(glyph: .sparklesStar, size: 11, strokeWidth: 1.75)
                                                .foregroundStyle(t.accent)
                                            Text(topic.capitalized)
                                                .font(.system(size: 12.5, weight: .medium))
                                                .foregroundStyle(t.primaryInk)
                                        }
                                        .padding(.horizontal, 12)
                                        .frame(height: 32)
                                        .quranGlassCapsule(interactive: true)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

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
                        }
                    }

                    // Frequently Read 2-Column Grid
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L.frequentlyRead(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)

                        let cols = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
                        LazyVGrid(columns: cols, spacing: 10) {
                            ForEach(Array(QuranRepository.popularShortcuts.enumerated()), id: \.offset) { _, item in
                                let arab = repository.surah(item.surah)?.arabicName ?? ""
                                Button {
                                    QuranHaptics.light()
                                    let p = repository.ayah(surah: item.surah, ayah: item.ayah)?.page
                                    isSearchFieldFocused = false
                                    store.openSurah(item.surah, ayah: item.ayah, page: p)
                                } label: {
                                    HStack(spacing: 6) {
                                        VStack(alignment: .leading, spacing: 2.5) {
                                            Text(item.label)
                                                .font(.system(size: 13.5, weight: .semibold))
                                                .foregroundStyle(t.primaryInk)
                                                .lineLimit(1)
                                            Text("\(item.surah):\(item.ayah)")
                                                .font(.system(size: 11).monospacedDigit())
                                                .foregroundStyle(t.secondaryInk)
                                        }
                                        Spacer(minLength: 4)
                                        Text(arab)
                                            .font(store.arabicFontChoice.swiftUIFont(size: 18))
                                            .foregroundStyle(t.accent.opacity(0.85))
                                            .environment(\.layoutDirection, .rightToLeft)
                                            .lineLimit(1)
                                    }
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 13)
                                    .quranEditorialSurface(cornerRadius: 16)
                                }
                                .quranElasticCardPress()
                            }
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
                            let selected = (searchScope == item)
                            let countLabel: String = {
                                switch item {
                                case .all: return "\(matchingSurahs.count + ayahHits.count)"
                                case .surah: return "\(matchingSurahs.count)"
                                case .verses: return "\(ayahHits.count)\(ayahHits.count == 80 ? "+" : "")"
                                }
                            }()
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) { searchScope = item }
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
                            Text("Juz \(a.juz) · \(s.meaning(for: lang))")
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
                        Text("Juz \(jInfo.juz)")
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
                        Text("\(s.meaning(for: lang)) · \(s.ayahCount) \(L.verses(lang)) · Juz \(s.startJuz)")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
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
                            Text(s.shortMetaLine(for: lang))
                                .font(.system(size: 11.5))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        if !store.isTranslationOnlyActive {
                            Text(s.arabicName)
                                .font(store.arabicFontChoice.swiftUIFont(size: 19))
                                .foregroundStyle(t.accent)
                                .environment(\.layoutDirection, .rightToLeft)
                                .lineLimit(1)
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

                        topGlassMorphContainer {
                            HStack(spacing: 7) {
                                Button {
                                    QuranHaptics.light()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        inlineMatchedAyahNumber = max(1, clampedVerse - 1)
                                    }
                                } label: {
                                    Image(systemName: "minus")
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(clampedVerse > 1 ? t.primaryInk : t.secondaryInk.opacity(0.35))
                                        .frame(width: 36, height: 36)
                                        .contentShape(Circle())
                                        .quranGlassOrb(interactive: true)
                                }
                                .buttonStyle(.plain)
                                .disabled(clampedVerse <= 1)

                                Button {
                                    QuranHaptics.light()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        inlineMatchedAyahNumber = min(s.ayahCount, clampedVerse + 1)
                                    }
                                } label: {
                                    Image(systemName: "plus")
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(clampedVerse < s.ayahCount ? t.primaryInk : t.secondaryInk.opacity(0.35))
                                        .frame(width: 36, height: 36)
                                        .contentShape(Circle())
                                        .quranGlassOrb(interactive: true)
                                }
                                .buttonStyle(.plain)
                                .disabled(clampedVerse >= s.ayahCount)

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
                        }
                    }

                    Slider(
                        value: Binding(
                            get: { Double(clampedVerse) },
                            set: { inlineMatchedAyahNumber = Int($0.rounded()) }
                        ),
                        in: 1...Double(max(2, s.ayahCount)),
                        step: 1
                    )
                    .tint(t.accent)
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
        let dateText: String = {
            let f = DateFormatter()
            f.locale = Locale(identifier: lang.localeIdentifier)
            f.dateFormat = "EEE, d MMM"
            return f.string(from: info.firstDayDate)
        }()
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
            store.showHilalSettingsSheet = true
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
                    Text(
                        L.m(
                            lang,
                            en: "Currently \(dateText) · Tap to choose your start date",
                            id: "Saat ini \(dateText) · Ketuk untuk atur tanggal 1 Ramadhan",
                            nl: "Nu \(dateText) · Tik om je startdatum te kiezen",
                            fr: "Actuellement \(dateText) · Touchez pour choisir la date",
                            de: "Aktuell \(dateText) · Tippen zum Wählen des Startdatums",
                            zh: "当前设为 \(dateText) · 轻点更改斋月首日",
                            ja: "現在 \(dateText) · タップして開始日を選択"
                        )
                    )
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

    private var lastReadHeroCard: some View {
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
        let isPlayingThisSpot = (audio.isPlaying && audio.currentSurahNumber == (surah?.number ?? 1))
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

                Text("Juz \(targetJuz) · \(L.pageShort(lang)) \(targetPage)")
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(zone.topMetaInk)
                    .shadow(color: zone.topMetaShadow, radius: 2.5, x: 0, y: 0.5)

                if store.recentPositions.count > 1 {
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
                            .minimumScaleFactor(0.85)

                        Text(verseProgressSubtitle)
                            .font(.system(size: 13, weight: .medium).monospacedDigit())
                            .foregroundStyle(zone.subtitleInk)
                            .shadow(color: zone.midLeftShadow, radius: 2.5, x: 0, y: 0.5)
                            .lineLimit(1)
                    }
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
            HStack(alignment: .center, spacing: 10) {
                Text(bottomQuietDetail)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(zone.bottomDetailInk)
                    .shadow(color: zone.bottomDetailShadow, radius: 3, x: 0, y: 0.5)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.soft()
                        let sNum = surah?.number ?? 1
                        if isPlayingThisSpot {
                            audio.pause()
                        } else {
                            audio.play(surah: sNum, ayah: targetAyahNum)
                        }
                    } label: {
                        Group {
                            if isPlayingThisSpot {
                                AnimatedRecitationEqualizer(isPlaying: true, tint: zone.actionLabelInk)
                                    .scaleEffect(0.74)
                            } else {
                                QuranRoundedIcon(glyph: .playTriangle, size: 14.5, strokeWidth: 1.78)
                                    .foregroundStyle(zone.actionIconInk)
                            }
                        }
                        .frame(width: 34, height: 34)
                        .background(zone.actionPlatterFill, in: Circle())
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)

                    Button {
                        QuranHaptics.soft()
                        if let nextS = nextSurahAfterFinished {
                            store.openSurah(nextS.number, ayah: 1, page: nextS.startPage)
                        } else {
                            store.openLastRead()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(
                                isFinishedSurah && nextSurahAfterFinished != nil
                                    ? L.m(lang, en: "Next", id: "Lanjut", nl: "Volgende", fr: "Suivant", de: "Weiter", zh: "下一章", ja: "次へ")
                                    : (last == nil ? L.openLabel(lang) : L.continueLabel(lang))
                            )
                            .font(.system(size: 12.5, weight: .semibold))
                            QuranRoundedIcon(glyph: .chevronRight, size: 9, strokeWidth: 2.0)
                        }
                        .foregroundStyle(zone.actionLabelInk)
                        .padding(.horizontal, 13.5)
                        .frame(height: 34)
                        .background(
                            zone.actionPlatterFill,
                            in: Capsule(style: .continuous)
                        )
                        .contentShape(Capsule())
                        .quranGlassCapsule(interactive: true)
                    }
                    .buttonStyle(.plain)
                }
            }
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
                    isPaused: isHomeScrolling || lastScrollBand > 24 || store.selectedTab != .read || !store.navigationPath.isEmpty || isSearchExpanded,
                    tokens: t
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

    // MARK: - Native iOS Home Screen Widgets (Touch & Hold Jiggle Mode with `−` Delete & `+` Add Gallery!)

    @ViewBuilder
    private var iosWidgetStackGridSection: some View {
        let t = theme.tokens
        let lang = store.language
        let rows = widgetGridRows
        let addWidgetLabel = L.m(
            lang,
            en: "Add Widget",
            id: "Tambah Widget",
            nl: "Widget toevoegen",
            fr: "Ajouter un widget",
            de: "Widget hinzufügen",
            zh: "添加小组件",
            ja: "ウィジェットを追加"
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
                        jiggleInactivityTask?.cancel()
                        withAnimation(QuranLiquidSpring.morph) {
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

            if rows.isEmpty {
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
                let squareSide = floor((max(240, widgetGridWidth) - 12) / 2)
                VStack(spacing: 12) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { rowIdx, row in
                        switch row {
                        case .wide(let slot):
                            IOSJiggleWidgetContainer(
                                slot: slot,
                                isSquare: false,
                                squareSide: squareSide,
                                isEditing: isEditingWidgets,
                                phaseSeed: Double(rowIdx) * 1.37,
                                canMovePrev: store.homeWidgetSlots.first?.id != slot.id,
                                canMoveNext: store.homeWidgetSlots.last?.id != slot.id,
                                onEnterEditMode: enterWidgetJiggleMode,
                                onPrimaryTap: { handleWidgetPrimaryTap(slot.kind) },
                                onRemove: {
                                    scheduleJiggleAutoExit()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.removeHomeWidget(id: slot.id)
                                    }
                                },
                                onToggleSize: {
                                    scheduleJiggleAutoExit()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleHomeWidgetSize(id: slot.id)
                                    }
                                },
                                onMove: { dir in
                                    scheduleJiggleAutoExit()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.moveHomeWidget(id: slot.id, direction: dir)
                                    }
                                }
                            ) {
                                widgetCardBody(kind: slot.kind, isSquare: false, tokens: t, lang: lang)
                            }

                        case .pair(let leftSlot, let rightSlot):
                            HStack(spacing: 12) {
                                IOSJiggleWidgetContainer(
                                    slot: leftSlot,
                                    isSquare: true,
                                    squareSide: squareSide,
                                    isEditing: isEditingWidgets,
                                    phaseSeed: Double(rowIdx) * 1.71 + 0.3,
                                    canMovePrev: store.homeWidgetSlots.first?.id != leftSlot.id,
                                    canMoveNext: store.homeWidgetSlots.last?.id != leftSlot.id,
                                    onEnterEditMode: enterWidgetJiggleMode,
                                    onPrimaryTap: { handleWidgetPrimaryTap(leftSlot.kind) },
                                    onRemove: {
                                        scheduleJiggleAutoExit()
                                        withAnimation(QuranLiquidSpring.morph) {
                                            store.removeHomeWidget(id: leftSlot.id)
                                        }
                                    },
                                    onToggleSize: {
                                        scheduleJiggleAutoExit()
                                        withAnimation(QuranLiquidSpring.morph) {
                                            store.toggleHomeWidgetSize(id: leftSlot.id)
                                        }
                                    },
                                    onMove: { dir in
                                        scheduleJiggleAutoExit()
                                        withAnimation(QuranLiquidSpring.morph) {
                                            store.moveHomeWidget(id: leftSlot.id, direction: dir)
                                        }
                                    }
                                ) {
                                    widgetCardBody(kind: leftSlot.kind, isSquare: true, tokens: t, lang: lang)
                                }

                                if let rightSlot {
                                    IOSJiggleWidgetContainer(
                                        slot: rightSlot,
                                        isSquare: true,
                                        squareSide: squareSide,
                                        isEditing: isEditingWidgets,
                                        phaseSeed: Double(rowIdx) * 2.13 + 1.4,
                                        canMovePrev: store.homeWidgetSlots.first?.id != rightSlot.id,
                                        canMoveNext: store.homeWidgetSlots.last?.id != rightSlot.id,
                                        onEnterEditMode: enterWidgetJiggleMode,
                                        onPrimaryTap: { handleWidgetPrimaryTap(rightSlot.kind) },
                                        onRemove: {
                                            scheduleJiggleAutoExit()
                                            withAnimation(QuranLiquidSpring.morph) {
                                                store.removeHomeWidget(id: rightSlot.id)
                                            }
                                        },
                                        onToggleSize: {
                                            scheduleJiggleAutoExit()
                                            withAnimation(QuranLiquidSpring.morph) {
                                                store.toggleHomeWidgetSize(id: rightSlot.id)
                                            }
                                        },
                                        onMove: { dir in
                                            scheduleJiggleAutoExit()
                                            withAnimation(QuranLiquidSpring.morph) {
                                                store.moveHomeWidget(id: rightSlot.id, direction: dir)
                                            }
                                        }
                                    ) {
                                        widgetCardBody(kind: rightSlot.kind, isSquare: true, tokens: t, lang: lang)
                                    }
                                } else if isEditingWidgets {
                                    Button {
                                        QuranHaptics.selection()
                                        store.showStackCustomizerSheet = true
                                    } label: {
                                        Color.clear
                                            .frame(width: squareSide, height: squareSide)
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
                                } else {
                                    Spacer(minLength: 0)
                                        .frame(width: squareSide, height: squareSide)
                                }
                            }
                        }
                    }
                }
            }
        }
        .animation(QuranLiquidSpring.morph, value: isEditingWidgets)
        .animation(QuranLiquidSpring.morph, value: showEmptyCanvasAddWidgetPrompt)
    }

    private func handleEmptyReadCanvasTap() {
        if isEditingWidgets {
            jiggleInactivityTask?.cancel()
            withAnimation(QuranLiquidSpring.morph) {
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
            if isEditingWidgets && !store.showStackCustomizerSheet {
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
        case .dailyVerse:
            QuranHaptics.light()
            let ref = QuranDailyMuslimLibrary.verseOfTheDay()
            if let s = repository.surah(ref.surah),
               let a = repository.ayah(surah: ref.surah, ayah: ref.ayah) {
                store.openSurah(s.number, ayah: a.number, page: a.page)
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

    // MARK: - Rich Apple-Grade Widget Card Visuals (Zero Stack Dots, Zero Empty Dead Space!)

    @ViewBuilder
    private func widgetCardBody(
        kind: HomeSmartWidgetKind,
        isSquare: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        switch kind {
        case .dailyVerse:
            dailyVerseWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        case .adhkar:
            adhkarWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        case .fasting:
            fastingWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        case .qibla:
            qiblaWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        case .khatam:
            khatamWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        }
    }

    private func dailyVerseWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let ref = QuranDailyMuslimLibrary.verseOfTheDay()
        let s = repository.surah(ref.surah)
        let a = repository.ayah(surah: ref.surah, ayah: ref.ayah)
        let surahTitle = store.isTranslationOnlyActive ? (s?.meaning(for: lang) ?? "Al-Fatihah") : (s?.name ?? "Al-Fatihah")

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 6) {
                        Image(systemName: "quote.opening")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(t.accent)
                            .frame(width: 26, height: 26)
                            .background(t.accent.opacity(0.12), in: Circle())
                        Spacer()
                        Text(s.map { "\($0.number):\(a?.number ?? 1)" } ?? "1:1")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .padding(.horizontal, 8.5)
                            .frame(height: 22)
                            .background(t.accent.opacity(0.10), in: Capsule())
                    }

                    Spacer(minLength: 6)

                    if let a {
                        VStack(alignment: .leading, spacing: 5) {
                            QuranArabicText(
                                text: a.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: 16.5),
                                color: t.primaryInk,
                                lineSpacing: 2.0,
                                lineLimit: 2
                            )
                            Text(a.translation(for: lang))
                                .font(.system(size: 11.5))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(2)
                                .lineSpacing(1.6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    // Symmetrical Top Header Strip
                    HStack(alignment: .center, spacing: 8) {
                        HStack(spacing: 7) {
                            Image(systemName: "quote.opening")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(t.accent)
                                .frame(width: 26, height: 26)
                                .background(t.accent.opacity(0.12), in: Circle())

                            Text(L.dailyVerseTitle(lang))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)

                            if let s, let a {
                                Text("\(surahTitle) \(s.number):\(a.number)")
                                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                                    .padding(.horizontal, 8)
                                    .frame(height: 22)
                                    .background(t.accent.opacity(0.10), in: Capsule())
                                    .lineLimit(1)
                            }
                        }

                        Spacer(minLength: 6)

                        if let s, let a, !isEditingWidgets {
                            HStack(spacing: 6) {
                                Button {
                                    QuranHaptics.selection()
                                    dailyTafsirTarget = TafsirSheetTarget(surah: s, initialAyahNumber: a.number)
                                } label: {
                                    QuranTafsirModeIcon(size: 12.5, strokeWidth: 1.72)
                                        .foregroundStyle(t.secondaryInk)
                                        .frame(width: 27, height: 27)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    QuranHaptics.selection()
                                    store.startNoteWithQuote(surah: s, ayah: a)
                                } label: {
                                    Image(systemName: "pencil.line")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(t.secondaryInk)
                                        .frame(width: 27, height: 27)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Spacer(minLength: 6)

                    // Vertically & Horizontally Symmetrical Verse Body
                    if let a {
                        VStack(alignment: .leading, spacing: 6) {
                            QuranArabicText(
                                text: a.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: 18),
                                color: t.primaryInk,
                                lineSpacing: 2.5,
                                lineLimit: 2
                            )

                            Text(a.translation(for: lang))
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(2)
                                .lineSpacing(2.0)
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

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center) {
                        Group {
                            if rec == .morning {
                                Image(systemName: "sun.horizon.fill")
                                    .font(.system(size: 12.5, weight: .semibold))
                            } else if rec == .evening {
                                Image(systemName: "sunset.fill")
                                    .font(.system(size: 12.5, weight: .semibold))
                            } else {
                                QuranAdhkarBeadsIcon(size: 14, strokeWidth: 1.72)
                            }
                        }
                        .foregroundStyle(t.accent)
                        .frame(width: 28, height: 28)
                        .background(t.accent.opacity(0.12), in: Circle())

                        Spacer()

                        ZStack {
                            Circle().stroke(t.insetSurface, lineWidth: 2.3)
                            Circle()
                                .trim(from: 0, to: max(0.08, frac))
                                .stroke(t.accent, style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            Text("\(completed)/\(items.count)")
                                .font(.system(size: 8.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                        }
                        .frame(width: 30, height: 30)
                    }

                    Spacer(minLength: 0)

                    Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                        .font(store.arabicFontChoice.swiftUIFont(size: 15.5))
                        .foregroundStyle(t.primaryInk.opacity(0.82))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .environment(\.layoutDirection, .rightToLeft)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(rec.title(for: lang))
                            .font(.system(size: 16, weight: .bold))
                            .tracking(-0.3)
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)

                        Text("\(L.adhkarTitle(lang)) · Tasbih \(store.tasbihCount)")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                }
            } else {
                HStack(alignment: .center, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Group {
                                if rec == .morning {
                                    Image(systemName: "sun.horizon.fill")
                                        .font(.system(size: 11.5, weight: .semibold))
                                } else if rec == .evening {
                                    Image(systemName: "sunset.fill")
                                        .font(.system(size: 11.5, weight: .semibold))
                                } else {
                                    QuranAdhkarBeadsIcon(size: 13.5, strokeWidth: 1.72)
                                }
                            }
                            .foregroundStyle(t.accent)
                            .frame(width: 26, height: 26)
                            .background(t.accent.opacity(0.12), in: Circle())

                            Text(
                                L.m(
                                    lang,
                                    en: "Adhkar & Du'a",
                                    id: "Dzikir & Doa",
                                    nl: "Adhkar & Du'a",
                                    fr: "Adhkar & Du'a",
                                    de: "Adhkar & Du'a",
                                    zh: "赞词与祈祷",
                                    ja: "ズィクルとドゥアー"
                                )
                            )
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }

                        Spacer(minLength: 4)

                        Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                            .font(store.arabicFontChoice.swiftUIFont(size: 16.5))
                            .foregroundStyle(t.primaryInk.opacity(0.86))
                            .lineLimit(1)

                        VStack(alignment: .leading, spacing: 2.5) {
                            Text(
                                L.m(
                                    lang,
                                    en: "\(rec.title(for: lang)) Adhkar",
                                    id: "Dzikir \(rec.title(for: lang))",
                                    nl: "\(rec.title(for: lang)) Adhkar",
                                    fr: "Adhkar · \(rec.title(for: lang))",
                                    de: "\(rec.title(for: lang))-Adhkar",
                                    zh: "\(rec.title(for: lang))赞词",
                                    ja: "\(rec.title(for: lang))のズィクル"
                                )
                            )
                                .font(.system(size: 17, weight: .bold))
                                .tracking(-0.3)
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)

                            Text(
                                L.m(
                                    lang,
                                    en: "\(completed) of \(items.count) completed · Tasbih \(store.tasbihCount)",
                                    id: "\(completed) dari \(items.count) selesai · Tasbih \(store.tasbihCount)",
                                    nl: "\(completed) van \(items.count) voltooid · Tasbih \(store.tasbihCount)",
                                    fr: "\(completed) sur \(items.count) terminés · Tasbih \(store.tasbihCount)",
                                    de: "\(completed) von \(items.count) erledigt · Tasbih \(store.tasbihCount)",
                                    zh: "已完成 \(completed)/\(items.count) · 赞珠 \(store.tasbihCount)",
                                    ja: "\(completed)/\(items.count) 完了 · タスビーフ \(store.tasbihCount)"
                                )
                            )
                                .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxHeight: .infinity, alignment: .leading)

                    Spacer(minLength: 4)

                    ZStack {
                        Circle().stroke(t.insetSurface, lineWidth: 5)
                        Circle()
                            .trim(from: 0, to: max(0.08, frac))
                            .stroke(t.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(completed)/\(items.count)")
                            .font(.system(size: 12.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                    }
                    .frame(width: 58, height: 58)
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

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "moon.stars.fill")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(t.softGold)
                            .frame(width: 28, height: 28)
                            .background(t.softGold.opacity(0.14), in: Circle())

                        Spacer()

                        Text(fasted ? fastingWord : "Imsak \(snap.formattedTime(snap.imsakTime))")
                            .font(.system(size: 10, weight: .semibold).monospacedDigit())
                            .foregroundStyle(fasted ? t.accent : t.secondaryInk)
                            .padding(.horizontal, 7.5)
                            .frame(height: 21)
                            .background(fasted ? t.accent.opacity(0.12) : t.insetSurface, in: Capsule())
                    }

                    Spacer(minLength: 0)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(LinearGradient(colors: [t.accent, t.softGold], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(dayProg > 0 ? 8 : 4, geo.size.width * max(0.08, dayProg)))
                        }
                    }
                    .frame(height: 4)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(
                            inRamadan
                                ? L.m(
                                    lang,
                                    en: "Day \(store.hijriDayNumber(date: now))",
                                    id: "Hari ke-\(store.hijriDayNumber(date: now))",
                                    nl: "Dag \(store.hijriDayNumber(date: now))",
                                    fr: "Jour \(store.hijriDayNumber(date: now))",
                                    de: "Tag \(store.hijriDayNumber(date: now))",
                                    zh: "第 \(store.hijriDayNumber(date: now)) 天",
                                    ja: "\(store.hijriDayNumber(date: now))日目"
                                )
                                : (ctx?.isSunnahFast == true
                                    ? L.m(lang, en: "Sunnah Fast", id: "Puasa Sunnah", nl: "Sunnah-vasten", fr: "Jeûne Sunnah", de: "Sunnah-Fasten", zh: "圣行斋", ja: "スンナ断食")
                                    : fastingWord)
                        )
                        .font(.system(size: 16, weight: .bold))
                        .tracking(-0.3)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)

                        Text("Maghrib \(snap.formattedTime(snap.maghribTime))")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .lineLimit(1)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "moon.stars.fill")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.softGold)
                            Text(
                                inRamadan
                                    ? L.ramadanTitle(lang)
                                    : L.m(lang, en: "Fasting Schedule", id: "Jadwal Puasa", nl: "Vastenschema", fr: "Horaires de jeûne", de: "Fastenplan", zh: "斋戒时间表", ja: "断食スケジュール")
                            )
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        Text("Imsak \(snap.formattedTime(snap.imsakTime)) · Maghrib \(snap.formattedTime(snap.maghribTime))")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    Text(
                        inRamadan
                            ? L.m(
                                lang,
                                en: "Ramadan Day \(store.hijriDayNumber(date: now))",
                                id: "Ramadhan Hari ke-\(store.hijriDayNumber(date: now))",
                                nl: "Ramadan dag \(store.hijriDayNumber(date: now))",
                                fr: "Ramadan jour \(store.hijriDayNumber(date: now))",
                                de: "Ramadan Tag \(store.hijriDayNumber(date: now))",
                                zh: "斋月第 \(store.hijriDayNumber(date: now)) 天",
                                ja: "ラマダン\(store.hijriDayNumber(date: now))日目"
                            )
                            : (ctx?.label
                                ?? L.m(
                                    lang,
                                    en: "Monday–Thursday · Ayyamul Bidh",
                                    id: "Senin–Kamis · Ayyamul Bidh",
                                    nl: "Maandag–Donderdag · Ayyamul Bidh",
                                    fr: "Lundi–Jeudi · Ayyamul Bidh",
                                    de: "Montag–Donnerstag · Ayyamul Bidh",
                                    zh: "周一与周四 · 白昼斋",
                                    ja: "月曜・木曜 · 白き日々の断食"
                                ))
                    )
                    .font(.system(size: 16.5, weight: .bold))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(LinearGradient(colors: [t.accent, t.softGold], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(8, geo.size.width * max(0.08, dayProg)))
                        }
                    }
                    .frame(height: 4.5)
                }
            }
        }
    }

    private func qiblaWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let snap = QuranPrayerCalculator.snapshot(presetID: store.prayerCityPresetID, deviceTimeZone: currentTimeZone)
        let bearing = snap.qiblaBearingDegrees

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(L.qiblaTitle(lang))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                            Text("\(Int(bearing.rounded()))° \(snap.qiblaCardinalLabel)")
                                .font(.system(size: 17, weight: .bold).monospacedDigit())
                                .tracking(-0.4)
                                .foregroundStyle(t.primaryInk)
                        }
                        Spacer()
                    }

                    Spacer(minLength: 0)

                    HStack(alignment: .bottom) {
                        Text(snap.preset.cityName)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)

                        Spacer(minLength: 4)

                        miniCompassDial(bearing: bearing, size: 46, tokens: t)
                    }
                }
            } else {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Image(systemName: "location.north.line")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Text(L.qiblaTitle(lang))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }

                        Spacer(minLength: 0)

                        Text("\(Int(bearing.rounded()))° \(snap.qiblaCardinalLabel)")
                            .font(.system(size: 20, weight: .bold).monospacedDigit())
                            .tracking(-0.4)
                            .foregroundStyle(t.primaryInk)

                        Text("\(snap.preset.cityName) · \(snap.distanceToMakkahKm.formatted()) km")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    miniCompassDial(bearing: bearing, size: 58, tokens: t)
                }
            }
        }
    }

    private func miniCompassDial(bearing: Double, size: CGFloat, tokens t: QuranThemeTokens) -> some View {
        ZStack {
            Circle()
                .fill(t.insetSurface)
                .overlay(Circle().strokeBorder(t.strongHairline, lineWidth: 0.85))

            ForEach(0..<12, id: \.self) { i in
                Rectangle()
                    .fill(i == 0 ? Color.red.opacity(0.8) : t.secondaryInk.opacity(0.4))
                    .frame(width: i % 3 == 0 ? 1.4 : 0.9, height: i % 3 == 0 ? 4.5 : 2.8)
                    .offset(y: -(size * 0.5 - 4.5))
                    .rotationEffect(.degrees(Double(i) * 30.0))
            }

            Image(systemName: "location.north.fill")
                .font(.system(size: size * 0.34, weight: .semibold))
                .foregroundStyle(t.accent)
                .rotationEffect(.degrees(bearing))
        }
        .frame(width: size, height: size)
    }

    private func khatamWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let todayDone = store.readPagesToday.count
        let goal = max(1, store.dailyPageGoal)
        let frac = min(1.0, Double(todayDone) / Double(goal))

        return Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center) {
                        ZStack {
                            Circle().stroke(t.insetSurface, lineWidth: 3.0)
                            Circle()
                                .trim(from: 0, to: max(0.08, frac))
                                .stroke(todayDone >= goal ? t.softGold : t.accent, style: StrokeStyle(lineWidth: 3.0, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        .frame(width: 28, height: 28)

                        Spacer()

                        Text(store.khatamPercentText)
                            .font(.system(size: 11, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .padding(.horizontal, 8)
                            .frame(height: 22)
                            .background(t.accent.opacity(0.11), in: Capsule())
                    }

                    Spacer(minLength: 0)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(todayDone) / \(goal) \(L.pagesUnit(lang))")
                            .font(.system(size: 18, weight: .bold).monospacedDigit())
                            .tracking(-0.4)
                            .foregroundStyle(t.primaryInk)

                        Text("\(L.khatam(lang)) · \(store.readPagesAllTime.count)/604 \(L.pagesUnit(lang))")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                }
            } else {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: "chart.pie")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Text(
                                L.m(
                                    lang,
                                    en: "Khatam Pace",
                                    id: "Progres Khatam",
                                    nl: "Khatam-voortgang",
                                    fr: "Progression Khatam",
                                    de: "Khatam-Fortschritt",
                                    zh: "通读进度",
                                    ja: "ハタム進捗"
                                )
                            )
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }

                        Spacer(minLength: 0)

                        Text("\(todayDone) / \(goal) \(L.pagesFull(lang))")
                            .font(.system(size: 18, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)

                        Text("\(store.readPagesAllTime.count) / 604 \(L.pagesFull(lang)) (\(store.khatamPercentText))")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    ZStack {
                        Circle().stroke(t.insetSurface, lineWidth: 4.5)
                        Circle()
                            .trim(from: 0, to: max(0.08, frac))
                            .stroke(todayDone >= goal ? t.softGold : t.accent, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text(store.khatamPercentText)
                            .font(.system(size: 11, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                    }
                    .frame(width: 52, height: 52)
                }
            }
        }
    }

    // MARK: - Single Unified Morphing [Surah | Juz] + Category Filter Row (Pages Removed!)

    private var browseAndFilterRow: some View {
        let t = theme.tokens
        let lang = store.language
        let allSurahs = repository.surahs
        let totalCount = allSurahs.count
        let makkiCount = allSurahs.reduce(0) { $0 + ($1.isMakkiyah ? 1 : 0) }
        let madaniCount = totalCount - makkiCount
        let sajdahCount = allSurahs.reduce(0) { $0 + ($1.hasSajda ? 1 : 0) }
        let visibleModes: [BrowseMode] = [.surah, .juz]

        return HStack(spacing: 10) {
            QuranSegmentedPillTrack {
                ForEach(visibleModes) { mode in
                    let isSelected = (browseMode == mode)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            browseMode = mode
                        }
                    } label: {
                        Text(mode.title(for: lang))
                            .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity)
                            .frame(height: 30)
                            .modifier(ActiveGlassPillModifier(isActive: isSelected, id: "browseSeg", namespace: browseNamespace))
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: browseMode == .surah ? 128 : .infinity)

            if browseMode == .surah {
                QuranScrollablePillTrack(bleedLeading: 2, bleedTrailing: 18, featherWidth: 20) {
                    HStack(spacing: 6) {
                        ForEach(SurahFilter.allCases) { f in
                            let isSelected = (surahFilter == f)
                            let count: Int = {
                                switch f {
                                case .all: return totalCount
                                case .makkiyah: return makkiCount
                                case .madaniyah: return madaniCount
                                case .sajdah: return sajdahCount
                                }
                            }()

                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) { surahFilter = f }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(f.title(for: lang))
                                        .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                                    Text("\(count)")
                                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                                        .opacity(isSelected ? 0.72 : 0.52)
                                }
                                .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk)
                                .padding(.horizontal, 11.5)
                                .frame(height: 32)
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
                .transition(
                    .asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    )
                )
            }
        }
        .animation(QuranLiquidSpring.islandMorph, value: browseMode)
    }

    private var surahListSection: some View {
        let lang = store.language
        let arabicFont = store.arabicFontChoice.swiftUIFont(size: 23)
        let activeSurah = audio.isPlaying ? audio.currentSurahNumber : nil
        let lastReadPos = store.lastRead
        let isDark = isDarkResolved

        return LazyVStack(spacing: 9) {
            ForEach(displayedSurahs) { surah in
                let isPlaying = (activeSurah == surah.number)
                let isLastRead = (lastReadPos?.surahNumber == surah.number)

                Button {
                    QuranHaptics.light()
                    store.openSurah(surah.number)
                } label: {
                    SurahRowCard(
                        surah: surah,
                        language: lang,
                        arabicFont: arabicFont,
                        isTranslationOnly: store.isTranslationOnlyActive,
                        isPlaying: isPlaying,
                        isLastRead: isLastRead,
                        lastReadAyah: isLastRead ? lastReadPos?.ayahNumber : nil,
                        isDark: isDark
                    )
                    .equatable()
                }
                .quranElasticCardPress()
                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 18, style: .continuous))
                .contextMenu {
                    Button {
                        store.openSurah(surah.number, mode: .ayahList)
                    } label: {
                        Label(ReaderDisplayMode.ayahList.title(for: lang), systemImage: "text.alignright")
                    }
                    Button {
                        store.openSurah(surah.number, page: surah.startPage, mode: .mushafPage)
                    } label: {
                        Label(ReaderDisplayMode.mushafPage.title(for: lang), systemImage: "book.pages")
                    }
                    Button {
                        store.openSurah(surah.number, mode: .translationOnly)
                    } label: {
                        Label(ReaderDisplayMode.translationOnly.title(for: lang), systemImage: "text.bubble")
                    }
                    Button {
                        audio.play(surah: surah.number, ayah: 1)
                    } label: {
                        Label(L.playRecitation(lang), systemImage: "play.fill")
                    }
                }
            }
        }
        .animation(QuranLiquidSpring.morph, value: surahFilter)
    }

    private var juzListSection: some View {
        let t = theme.tokens
        let lang = store.language
        return LazyVStack(spacing: 9) {
            ForEach(repository.juzSummaries) { info in
                Button {
                    QuranHaptics.light()
                    store.openSurah(info.startSurahNumber, ayah: info.startAyahNumber, page: info.startPage)
                } label: {
                    HStack(spacing: 13) {
                        QuranSurahMedallionBadge(number: info.juz, size: 38)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Juz \(info.juz)")
                                .font(.system(size: 14.5, weight: .semibold))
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
                    .padding(.vertical, 12)
                    .quranEditorialSurface(cornerRadius: 18)
                }
                .quranElasticCardPress()
            }
        }
    }
}

// MARK: - Authentic iOS Home Screen Jiggle-Mode Widget Container (Touch & Hold -> Jiggle + `−` Delete Badge!)

private struct IOSJiggleWidgetContainer<Content: View>: View {
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let slot: HomeWidgetSlot
    let isSquare: Bool
    let squareSide: CGFloat
    let isEditing: Bool
    let phaseSeed: Double
    let canMovePrev: Bool
    let canMoveNext: Bool
    let onEnterEditMode: () -> Void
    let onPrimaryTap: () -> Void
    let onRemove: () -> Void
    let onToggleSize: () -> Void
    let onMove: (Int) -> Void
    @ViewBuilder let content: () -> Content

    @State private var isPressing: Bool = false

    var body: some View {
        let t = theme.tokens
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark

        TimelineView(.animation(paused: !isEditing)) { timeline in
            let now = isEditing ? timeline.date.timeIntervalSinceReferenceDate : 0
            let angle = isEditing ? sin(now * 22.5 + phaseSeed) * 1.35 : 0
            let dy = isEditing ? cos(now * 18.0 + phaseSeed * 1.3) * 0.65 : 0

            ZStack(alignment: .topLeading) {
                let wideHeight = max(162, min(174, squareSide))
                Group {
                    if isSquare {
                        // Exact deterministic 1:1 geometric square on every iPhone & iPad width!
                        content()
                            .padding(16)
                            .frame(width: squareSide, height: squareSide, alignment: .topLeading)
                            .clipped()
                    } else {
                        // Harmonious iOS 2x1 Wide widget matching Square grid height for 100% symmetrical proportions!
                        content()
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .frame(height: wideHeight, alignment: .topLeading)
                            .clipped()
                    }
                }
                .quranEditorialSurface(cornerRadius: 22, expandsHorizontally: !isSquare)
                .frame(width: isSquare ? squareSide : nil, height: isSquare ? squareSide : wideHeight)
                    .scaleEffect(isPressing ? 0.972 : 1.0)
                    .animation(QuranLiquidSpring.cardSquish, value: isPressing)
                    .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .onTapGesture {
                        onPrimaryTap()
                    }
                    .onLongPressGesture(
                        minimumDuration: 0.36,
                        maximumDistance: 24,
                        pressing: { pressing in
                            isPressing = pressing
                        },
                        perform: {
                            isPressing = false
                            onEnterEditMode()
                        }
                    )
                    .overlay(alignment: .bottomTrailing) {
                        if isEditing {
                            HStack(spacing: 4) {
                                if canMovePrev {
                                    Button {
                                        onMove(-1)
                                    } label: {
                                        Image(systemName: "chevron.left")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(t.primaryInk)
                                            .frame(width: 24, height: 24)
                                            .background(t.insetSurface.opacity(0.95), in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                }

                                if canMoveNext {
                                    Button {
                                        onMove(1)
                                    } label: {
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(t.primaryInk)
                                            .frame(width: 24, height: 24)
                                            .background(t.insetSurface.opacity(0.95), in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                }

                                Button(action: onToggleSize) {
                                    Image(systemName: isSquare ? "arrow.up.left.and.arrow.down.right" : "arrow.down.right.and.arrow.up.left")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(t.accent)
                                        .frame(width: 26, height: 26)
                                        .background(t.insetSurface.opacity(0.95), in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(8)
                            .transition(QuranTransition.microPop)
                        }
                    }

                // Authentic iOS Top-Leading `−` Remove Badge
                if isEditing {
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
        .frame(width: isSquare ? squareSide : nil)
        .frame(maxWidth: isSquare ? nil : .infinity)
    }
}

// MARK: - Search Liquid Glass Morph Modifiers

private struct SearchGlassMorphOrbModifier: ViewModifier {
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

private struct SearchGlassMorphCapsuleModifier: ViewModifier {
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

    static func == (lhs: SurahRowCard, rhs: SurahRowCard) -> Bool {
        lhs.surah.number == rhs.surah.number
            && lhs.language == rhs.language
            && lhs.isTranslationOnly == rhs.isTranslationOnly
            && lhs.isPlaying == rhs.isPlaying
            && lhs.isLastRead == rhs.isLastRead
            && lhs.lastReadAyah == rhs.lastReadAyah
            && lhs.isDark == rhs.isDark
    }

    var body: some View {
        let t = theme.tokens
        let active = isPlaying || isLastRead
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let primaryTitle = isTranslationOnly ? surah.meaning(for: language) : surah.name
        let subLine: String = {
            if isTranslationOnly {
                return "\(surah.name) · \(surah.ayahCount) \(L.verses(language)) · \(surah.revelationLabel(for: language))"
            }
            return surah.shortMetaLine(for: language)
        }()

        HStack(spacing: 13) {
            QuranSurahMedallionBadge(
                number: surah.number,
                size: 40,
                isHighlighted: isLastRead,
                isPlaying: isPlaying
            )

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6.5) {
                    Text(primaryTitle)
                        .font(.system(size: 15.5, weight: isLastRead ? .bold : .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)

                    if isPlaying {
                        AnimatedRecitationEqualizer(isPlaying: true, tint: t.accent)
                            .scaleEffect(0.72)
                    } else if isLastRead, let ayah = lastReadAyah {
                        Text("\(L.verse(language)) \(ayah)")
                            .font(.system(size: 9.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .padding(.horizontal, 6.5)
                            .frame(height: 17)
                            .background(t.accent.opacity(isDark ? 0.16 : 0.10), in: Capsule())
                            .fixedSize()
                    }
                }

                Text(subLine)
                    .font(.system(size: 11.5))
                    .foregroundStyle(isLastRead ? t.primaryInk.opacity(0.68) : t.secondaryInk)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                if !isTranslationOnly {
                    Text(surah.arabicName)
                        .font(arabicFont)
                        .foregroundStyle(active ? t.accent : t.primaryInk)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                Text("\(L.pageShort(language)) \(surah.startPage)")
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.76))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                shape.fill(t.elevatedSurface)
                if isLastRead {
                    shape.fill(t.accent.opacity(isDark ? 0.085 : 0.052))
                } else if isPlaying {
                    shape.fill(t.accent.opacity(isDark ? 0.11 : 0.068))
                }
            }
        }
        .clipShape(shape)
        .overlay(
            shape.strokeBorder(
                (isLastRead || isPlaying)
                    ? t.accent.opacity(isDark ? 0.28 : 0.20)
                    : (isDark ? Color.white.opacity(0.11) : t.hairline),
                lineWidth: (isLastRead || isPlaying) ? 0.9 : 0.7
            )
        )
    }
}

// MARK: - Smart Dynamic-Island Liquid Glass Prayer Pillbar (Pure Typography + Rolling Digits — Zero Loading Bar, Zero Pulse!)

private struct HomePrayerHeaderPill: View {
    @Environment(\.quranTheme) private var theme
    @Namespace private var islandMorphNS

    let presetID: String
    let timeZone: TimeZone
    let language: AppLanguage
    let isSlim: Bool
    let isRamadanActive: Bool
    let glassNamespace: Namespace.ID
    let onTap: () -> Void

    var body: some View {
        let t = theme.tokens

        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let now = context.date
            let snap = QuranPrayerCalculator.snapshot(
                now: now,
                presetID: presetID,
                deviceTimeZone: timeZone
            )
            let entered = snap.activeJustEnteredPrayer
            let isSoon = snap.isApproachingSoon
            let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)
            let iconTint: Color = (entered != nil) ? emerald : (isSoon ? t.softGold : t.accent)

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

            glassContainer {
                Button(action: onTap) {
                    HStack(spacing: isSlim ? 6.5 : 8) {
                        Image(systemName: activeIcon)
                            .font(.system(size: isSlim ? 11.5 : 12.5, weight: .semibold))
                            .foregroundStyle(iconTint)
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
                                    .foregroundStyle(t.secondaryInk.opacity(0.45))

                                if let entered {
                                    Text(snap.formattedTime(entered.time))
                                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(emerald)
                                        .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)
                                } else {
                                    Text(snap.formattedCountdown)
                                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(isSoon ? t.softGold : t.accent)
                                        .contentTransition(.numericText(countsDown: true))
                                        .animation(.snappy(duration: 0.25), value: snap.formattedCountdown)
                                        .lineLimit(1)
                                        .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)
                                }
                            }
                        } else {
                            HStack(spacing: 6) {
                                Text(primaryName)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .tracking(-0.15)
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                                    .matchedGeometryEffect(id: "islandPrayerName", in: islandMorphNS)

                                if let entered {
                                    Text(snap.formattedTime(entered.time))
                                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(emerald)
                                        .lineLimit(1)
                                        .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)
                                } else {
                                    Text(snap.formattedTime(snap.nextPrayer.time))
                                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.accent)
                                        .lineLimit(1)

                                    Text("·")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(t.secondaryInk.opacity(0.42))

                                    Text("−\(snap.formattedCountdown)")
                                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                                        .foregroundStyle(isSoon ? t.softGold : t.secondaryInk)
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
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var qibla: QuranQiblaService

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
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(audio)
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .prayerTimes:
            PrayerTimesPageView(scope: .prayerOnly)
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(audio)
                .environmentObject(qibla)
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .fastingAndQadha:
            PrayerTimesPageView(scope: .fastingOnly)
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(audio)
                .environmentObject(qibla)
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .adhkarDua:
            AdhkarDuaPageView()
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(audio)
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        case .habitSummary:
            HabitJourneySummaryPageView()
                .environmentObject(store)
                .quranEnableNativeSwipeBack()
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .onAppear {
                    quranDismissKeyboard()
                }
        }
    }
}

// MARK: - Serene Native Liquid Glass Habit & Worship Period Summary Page (Full Pushed Page, Zero Stiff Charts!)

struct HabitJourneySummaryPageView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Namespace private var periodSegNamespace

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

    private enum RingFocusMode: String, CaseIterable {
        case combined
        case reading
        case prayers

        var next: RingFocusMode {
            switch self {
            case .combined: return .reading
            case .reading: return .prayers
            case .prayers: return .combined
            }
        }
    }

    private struct HabitPeriodSnapshot {
        let activeDaysCount: Int
        let activeReadingDays: Int
        let pagesReadCount: Int
        let obligatoryPrayersLogged: Int
        let fullFivePrayerDays: Int
        let sunnahPrayersLogged: Int
        let perObligatoryCounts: [(id: String, label: String, count: Int)]
        let fastedDaysCount: Int
        let charityDaysCount: Int
        let journalNotesCount: Int
        let highlightsCount: Int
        let topMoods: [(mood: DailyJournalMood, count: Int)]
        let recentDayIntensities: [(key: String, date: Date, dayNumber: Int, level: Double, isToday: Bool)]
        let totalWindowDays: Int
    }

    @State private var selectedPeriod: SummaryPeriod = .days30
    @State private var animateRings: Bool = false
    @State private var ringFocus: RingFocusMode = .combined
    @State private var inspectedDayKey: String = QuranStore.dateKey(for: Date())

    private static let isoParser: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private func computeSnapshot(for period: SummaryPeriod, lang: AppLanguage) -> HabitPeriodSnapshot {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let todayKey = QuranStore.dateKey(for: todayStart)
        let obligatoryOrder: [(id: String, kind: PrayerKind)] = [
            ("fajr", .fajr),
            ("dhuhr", .dhuhr),
            ("asr", .asr),
            ("maghrib", .maghrib),
            ("isha", .isha)
        ]

        var dateKeys: Set<String> = []
        let startCutoff: Date?
        if let span = period.daySpan {
            startCutoff = cal.date(byAdding: .day, value: -(span - 1), to: todayStart)
            for offset in 0..<span {
                if let d = cal.date(byAdding: .day, value: -offset, to: todayStart) {
                    dateKeys.insert(QuranStore.dateKey(for: d))
                }
            }
        } else {
            startCutoff = nil
            dateKeys.formUnion(store.dailyWorshipByDate.keys)
            dateKeys.formUnion(store.fastedDateKeys)
            dateKeys.formUnion(store.dailyMoodByDate.keys)
            dateKeys.insert(todayKey)
        }

        var anyHabitActiveDays = 0
        var readingDays = 0
        var pagesUnion = Set<Int>()
        var totalPagesLogged = 0
        var obPrayers = 0
        var fullPrayerDays = 0
        var sunnahPrayers = 0
        var perPrayerMap: [String: Int] = [:]
        var fastDays = 0
        var charityDays = 0
        var moodCounts: [DailyJournalMood: Int] = [:]

        for key in dateKeys {
            let entry: DailyWorshipEntry = (key == todayKey)
                ? store.worshipEntry(for: todayStart)
                : (store.dailyWorshipByDate[key] ?? DailyWorshipEntry())

            var touchedToday = false

            if !entry.readPages.isEmpty {
                readingDays += 1
                pagesUnion.formUnion(entry.readPages)
                totalPagesLogged += entry.readPages.count
                touchedToday = true
            }

            var dayOb = 0
            for item in obligatoryOrder where entry.completedPrayers.contains(item.id) {
                dayOb += 1
                perPrayerMap[item.id, default: 0] += 1
            }
            if dayOb > 0 { touchedToday = true }
            obPrayers += dayOb
            if dayOb == 5 { fullPrayerDays += 1 }

            let extraPrayers = entry.completedPrayers.subtracting(["fajr", "dhuhr", "asr", "maghrib", "isha"])
            if !extraPrayers.isEmpty { touchedToday = true }
            sunnahPrayers += extraPrayers.count

            if store.fastedDateKeys.contains(key) {
                fastDays += 1
                touchedToday = true
            } else if let parsedDate = Self.isoParser.date(from: key), store.isDateFasted(parsedDate) {
                fastDays += 1
                touchedToday = true
            }

            if entry.charityDone {
                charityDays += 1
                touchedToday = true
            }

            if let mood = store.dailyMoodByDate[key] {
                moodCounts[mood, default: 0] += 1
                touchedToday = true
            }

            if touchedToday {
                anyHabitActiveDays += 1
            }
        }

        if period == .allTime {
            pagesUnion.formUnion(store.readPagesAllTime)
            totalPagesLogged = max(totalPagesLogged, pagesUnion.count)
            readingDays = max(readingDays, pagesUnion.isEmpty ? 0 : max(1, store.streakDays))
            anyHabitActiveDays = max(anyHabitActiveDays, readingDays)
        } else if !store.readPagesToday.isEmpty && readingDays == 0 {
            readingDays = 1
            totalPagesLogged = store.readPagesToday.count
            anyHabitActiveDays = max(1, anyHabitActiveDays)
        }

        // Build clean 14-day recent tactile pebble strip (oldest -> today)
        var recentPebbles: [(key: String, date: Date, dayNumber: Int, level: Double, isToday: Bool)] = []
        for back in stride(from: 13, through: 0, by: -1) {
            guard let d = cal.date(byAdding: .day, value: -back, to: todayStart) else { continue }
            let k = QuranStore.dateKey(for: d)
            let e = (k == todayKey) ? store.worshipEntry(for: todayStart) : (store.dailyWorshipByDate[k] ?? DailyWorshipEntry())
            var score = 0.0
            if !e.readPages.isEmpty { score += 0.38 }
            let pCount = obligatoryOrder.filter { e.completedPrayers.contains($0.id) }.count
            score += (Double(pCount) / 5.0) * 0.42
            if store.fastedDateKeys.contains(k) || store.isDateFasted(d) || store.dailyMoodByDate[k] != nil || e.charityDone {
                score += 0.20
            }
            recentPebbles.append((
                key: k,
                date: d,
                dayNumber: cal.component(.day, from: d),
                level: min(1.0, score),
                isToday: back == 0
            ))
        }

        let notesCount = store.journalNotes.filter { note in
            guard let cutoff = startCutoff else { return true }
            return note.updatedAt >= cutoff
        }.count

        let hlCount = store.textHighlights.filter { hl in
            guard let cutoff = startCutoff else { return true }
            return hl.updatedAt >= cutoff
        }.count

        let perObligatory = obligatoryOrder.map { item in
            (id: item.id, label: item.kind.shortLabel(for: lang), count: perPrayerMap[item.id] ?? 0)
        }

        let sortedMoods = moodCounts
            .sorted { a, b in
                if a.value != b.value { return a.value > b.value }
                return a.key.rawValue < b.key.rawValue
            }
            .map { (mood: $0.key, count: $0.value) }

        return HabitPeriodSnapshot(
            activeDaysCount: anyHabitActiveDays,
            activeReadingDays: readingDays,
            pagesReadCount: period == .allTime ? store.readPagesAllTime.count : totalPagesLogged,
            obligatoryPrayersLogged: obPrayers,
            fullFivePrayerDays: fullPrayerDays,
            sunnahPrayersLogged: sunnahPrayers,
            perObligatoryCounts: perObligatory,
            fastedDaysCount: fastDays,
            charityDaysCount: charityDays,
            journalNotesCount: notesCount,
            highlightsCount: hlCount,
            topMoods: sortedMoods,
            recentDayIntensities: recentPebbles,
            totalWindowDays: period.daySpan ?? max(1, dateKeys.count)
        )
    }

    private func inspectedDayDate(from pebbles: [(key: String, date: Date, dayNumber: Int, level: Double, isToday: Bool)]) -> Date {
        if let hit = pebbles.first(where: { $0.key == inspectedDayKey }) {
            return hit.date
        }
        return Calendar.current.startOfDay(for: Date())
    }

    private func shortInspectDateLabel(_ date: Date, lang: AppLanguage) -> String {
        if Calendar.current.isDateInToday(date) {
            return L.today(lang)
        }
        let f = DateFormatter()
        f.locale = Locale(identifier: lang.localeIdentifier)
        f.dateFormat = "EEE, d MMM"
        return f.string(from: date)
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let snap = computeSnapshot(for: selectedPeriod, lang: lang)
        let windowDays = max(1, snap.totalWindowDays)
        let readingRatio = min(1.0, Double(snap.activeReadingDays) / Double(windowDays))
        let prayerRatio = min(1.0, Double(snap.obligatoryPrayersLogged) / Double(windowDays * 5))
        let consistencyPct = min(100, Int((Double(snap.activeDaysCount) / Double(windowDays) * 100.0).rounded()))
        let readingPct = min(100, Int((readingRatio * 100.0).rounded()))
        let prayerPct = min(100, Int((prayerRatio * 100.0).rounded()))
        let displayedRingPct: Int = {
            switch ringFocus {
            case .combined: return consistencyPct
            case .reading: return readingPct
            case .prayers: return prayerPct
            }
        }()
        let activeInspectDate = inspectedDayDate(from: snap.recentDayIntensities)
        let activeInspectKey = QuranStore.dateKey(for: activeInspectDate)
        let isInspectingToday = Calendar.current.isDateInToday(activeInspectDate)
        let inspectedEntry: DailyWorshipEntry = isInspectingToday
            ? store.worshipEntry(for: activeInspectDate)
            : (store.dailyWorshipByDate[activeInspectKey] ?? DailyWorshipEntry())
        let inspectedFasted = store.isDateFasted(activeInspectDate)
        let remainingKhatamPages = max(0, 604 - store.readPagesAllTime.count)
        let estDaysToKhatam = remainingKhatamPages == 0 ? 0 : Int(ceil(Double(remainingKhatamPages) / Double(max(1, store.dailyPageGoal))))

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    // 1. Clean Time-Window Pill Selector
                    QuranSegmentedPillTrack {
                        ForEach(SummaryPeriod.allCases) { p in
                            let active = (selectedPeriod == p)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.islandMorph) {
                                    selectedPeriod = p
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

                // 2. Interactive Hero Concentric Harmony Emblem & Tappable 14-Day Rhythm Inspector
                VStack(alignment: .leading, spacing: 13) {
                    HStack(spacing: 15) {
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                ringFocus = ringFocus.next
                            }
                        } label: {
                            ZStack {
                                // Outer Ring: Tilawah Rhythm
                                Circle()
                                    .stroke(t.insetSurface, lineWidth: 5.2)
                                Circle()
                                    .trim(from: 0, to: animateRings ? max(0.06, readingRatio) : 0.02)
                                    .stroke(
                                        t.accent.opacity(ringFocus == .prayers ? 0.30 : 1.0),
                                        style: StrokeStyle(lineWidth: ringFocus == .reading ? 6.0 : 5.2, lineCap: .round)
                                    )
                                    .rotationEffect(.degrees(-90))

                                // Inner Ring: 5 Daily Prayers Rhythm
                                Circle()
                                    .stroke(t.insetSurface.opacity(0.85), lineWidth: 4.5)
                                    .padding(8.5)
                                Circle()
                                    .trim(from: 0, to: animateRings ? max(0.06, prayerRatio) : 0.02)
                                    .stroke(
                                        t.softGold.opacity(ringFocus == .reading ? 0.30 : 1.0),
                                        style: StrokeStyle(lineWidth: ringFocus == .prayers ? 5.3 : 4.5, lineCap: .round)
                                    )
                                    .rotationEffect(.degrees(-90))
                                    .padding(8.5)

                                Text("\(displayedRingPct)%")
                                    .font(.system(size: 12.5, weight: .bold).monospacedDigit())
                                    .foregroundStyle(ringFocus == .prayers ? t.softGold : (ringFocus == .reading ? t.accent : t.primaryInk))
                                    .contentTransition(.numericText())
                            }
                            .frame(width: 66, height: 66)
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 6) {
                                Text(
                                    L.m(
                                        lang,
                                        en: "\(snap.activeDaysCount) Active Days",
                                        id: "\(snap.activeDaysCount) Hari Aktif",
                                        nl: "\(snap.activeDaysCount) Actieve dagen",
                                        fr: "\(snap.activeDaysCount) Jours actifs",
                                        de: "\(snap.activeDaysCount) Aktive Tage",
                                        zh: "\(snap.activeDaysCount) 天活跃记录",
                                        ja: "\(snap.activeDaysCount)日のアクティブ記録"
                                    )
                                )
                                .font(.system(size: 18, weight: .bold).monospacedDigit())
                                .tracking(-0.35)
                                .foregroundStyle(t.primaryInk)
                                .contentTransition(.numericText())

                                if store.streakDays > 0 {
                                    HStack(spacing: 3) {
                                        Image(systemName: "flame.fill")
                                            .font(.system(size: 10, weight: .semibold))
                                        Text("\(store.streakDays)")
                                            .font(.system(size: 11, weight: .bold).monospacedDigit())
                                    }
                                    .foregroundStyle(t.softGold)
                                    .padding(.horizontal, 7.5)
                                    .frame(height: 21)
                                    .background(t.softGold.opacity(0.14), in: Capsule())
                                }
                            }

                            // Interactive Ring Legend Chips (Tap to isolate Reading vs Prayer consistency!)
                            HStack(spacing: 6) {
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        ringFocus = (ringFocus == .reading) ? .combined : .reading
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Circle().fill(t.accent).frame(width: 6, height: 6)
                                        Text("\(L.m(lang, en: "Reading", id: "Tilawah", nl: "Lezen", fr: "Lecture", de: "Lesen", zh: "诵读", ja: "読誦")) \(readingPct)%")
                                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                    }
                                    .foregroundStyle(ringFocus == .reading ? t.accent : t.secondaryInk)
                                    .padding(.horizontal, 8.5)
                                    .frame(height: 23)
                                    .background(ringFocus == .reading ? t.accent.opacity(0.14) : t.insetSurface, in: Capsule())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        ringFocus = (ringFocus == .prayers) ? .combined : .prayers
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Circle().fill(t.softGold).frame(width: 6, height: 6)
                                        Text("\(L.m(lang, en: "Prayers", id: "Sholat", nl: "Gebed", fr: "Prière", de: "Gebet", zh: "礼拜", ja: "礼拝")) \(prayerPct)%")
                                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                    }
                                    .foregroundStyle(ringFocus == .prayers ? t.softGold : t.secondaryInk)
                                    .padding(.horizontal, 8.5)
                                    .frame(height: 23)
                                    .background(ringFocus == .prayers ? t.softGold.opacity(0.15) : t.insetSurface, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Spacer(minLength: 0)
                    }

                    // 14-Day Interactive Daily Pebbles (Tap any day to inspect & toggle worship logs!)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(
                                L.m(
                                    lang,
                                    en: "Last 14 Days · Tap a day",
                                    id: "Jejak 14 Hari · Ketuk tanggal",
                                    nl: "Laatste 14 dagen · Tik op dag",
                                    fr: "14 derniers jours · Touchez un jour",
                                    de: "Letzte 14 Tage · Tag antippen",
                                    zh: "近14天轨迹 · 点击日期查看",
                                    ja: "直近14日間 · 日付をタップ"
                                )
                            )
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)

                            Spacer()

                            if !isInspectingToday {
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        inspectedDayKey = QuranStore.dateKey(for: Date())
                                    }
                                } label: {
                                    Text(L.today(lang))
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundStyle(t.accent)
                                }
                                .buttonStyle(.plain)
                            } else {
                                Text(L.today(lang))
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                            }
                        }

                        HStack(spacing: 4.5) {
                            ForEach(snap.recentDayIntensities, id: \.key) { pebble in
                                let hasActivity = pebble.level > 0.02
                                let isSelectedPebble = (pebble.key == activeInspectKey)
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        inspectedDayKey = pebble.key
                                    }
                                } label: {
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(
                                            hasActivity
                                                ? t.accent.opacity(0.22 + 0.72 * pebble.level)
                                                : t.insetSurface
                                        )
                                        .frame(maxWidth: .infinity)
                                        .frame(height: isSelectedPebble ? 28 : 24)
                                        .overlay {
                                            Text("\(pebble.dayNumber)")
                                                .font(.system(size: 9, weight: (isSelectedPebble || pebble.isToday) ? .bold : .medium).monospacedDigit())
                                                .foregroundStyle(
                                                    pebble.level > 0.55
                                                        ? t.primaryButtonLabel
                                                        : ((isSelectedPebble || pebble.isToday) ? t.accent : t.secondaryInk.opacity(0.8))
                                                )
                                        }
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(
                                                    isSelectedPebble ? t.primaryInk : (pebble.isToday ? t.accent : Color.clear),
                                                    lineWidth: isSelectedPebble ? 1.5 : 1.0
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .frame(height: 28)

                        // Interactive Day Breakdown & Direct Quick-Check Strip for Inspected Date!
                        let dayObligatoryDone = ["fajr", "dhuhr", "asr", "maghrib", "isha"].filter { inspectedEntry.completedPrayers.contains($0) }.count
                        VStack(alignment: .leading, spacing: 7) {
                            HStack(spacing: 6) {
                                Text("\(shortInspectDateLabel(activeInspectDate, lang: lang)) · \(store.hijriDateString(date: activeInspectDate))")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)

                                Spacer()

                                Text(
                                    L.m(
                                        lang,
                                        en: "\(inspectedEntry.readPages.count) pg · \(dayObligatoryDone)/5 prayers",
                                        id: "\(inspectedEntry.readPages.count) hal · \(dayObligatoryDone)/5 sholat",
                                        nl: "\(inspectedEntry.readPages.count) p. · \(dayObligatoryDone)/5 gebeden",
                                        fr: "\(inspectedEntry.readPages.count) p. · \(dayObligatoryDone)/5 prières",
                                        de: "\(inspectedEntry.readPages.count) S. · \(dayObligatoryDone)/5 Gebete",
                                        zh: "\(inspectedEntry.readPages.count) 页 · \(dayObligatoryDone)/5 礼拜",
                                        ja: "\(inspectedEntry.readPages.count)頁 · 礼拝\(dayObligatoryDone)/5"
                                    )
                                )
                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                            }

                            HStack(spacing: 6) {
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleFastLogged(for: activeInspectDate)
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: inspectedFasted ? "checkmark.circle.fill" : "moon.stars")
                                            .font(.system(size: 10.5, weight: .semibold))
                                        Text(L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食"))
                                            .font(.system(size: 11, weight: .semibold))
                                    }
                                    .foregroundStyle(inspectedFasted ? t.primaryButtonLabel : t.primaryInk)
                                    .padding(.horizontal, 10)
                                    .frame(height: 26)
                                    .background(inspectedFasted ? t.softGold : t.elevatedSurface, in: Capsule())
                                    .overlay(Capsule().strokeBorder(inspectedFasted ? Color.clear : t.hairline, lineWidth: 0.75))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleDailyCharity(for: activeInspectDate)
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: inspectedEntry.charityDone ? "checkmark.circle.fill" : "heart")
                                            .font(.system(size: 10.5, weight: .semibold))
                                        Text(L.m(lang, en: "Charity", id: "Sedekah", nl: "Sadaqah", fr: "Sadaqa", de: "Sadaqah", zh: "施舍", ja: "サダカ"))
                                            .font(.system(size: 11, weight: .semibold))
                                    }
                                    .foregroundStyle(inspectedEntry.charityDone ? t.primaryButtonLabel : t.primaryInk)
                                    .padding(.horizontal, 10)
                                    .frame(height: 26)
                                    .background(inspectedEntry.charityDone ? t.accent : t.elevatedSurface, in: Capsule())
                                    .overlay(Capsule().strokeBorder(inspectedEntry.charityDone ? Color.clear : t.hairline, lineWidth: 0.75))
                                }
                                .buttonStyle(.plain)

                                if let dayMood = store.dailyMoodByDate[activeInspectKey] {
                                    HStack(spacing: 4) {
                                        Image(systemName: "\(dayMood.systemIcon).fill")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(dayMood.tintColor)
                                        Text(dayMood.title(for: lang))
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(t.primaryInk)
                                    }
                                    .padding(.horizontal, 9)
                                    .frame(height: 26)
                                    .background(dayMood.tintColor.opacity(0.14), in: Capsule())
                                }

                                Spacer(minLength: 0)
                            }
                        }
                        .padding(10)
                        .background(t.insetSurface.opacity(0.62), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    }
                }
                .padding(15)
                .quranEditorialSurface(cornerRadius: 20)

                // 3. Interactive Tilawah, Daily Goal Adjuster & Continue Reading Card
                VStack(alignment: .leading, spacing: 11) {
                    HStack(alignment: .center) {
                        Label(
                            L.m(
                                lang,
                                en: "Qur'an Reading",
                                id: "Tilawah Al-Qur'an",
                                nl: "Koranlezing",
                                fr: "Lecture du Coran",
                                de: "Koran-Lesung",
                                zh: "古兰经诵读",
                                ja: "クルアーン読誦"
                            ),
                            systemImage: "book.pages"
                        )
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.accent)

                        Spacer()

                        Button {
                            QuranHaptics.selection()
                            store.showKhatamSheet = true
                        } label: {
                            HStack(spacing: 3.5) {
                                Text("\(store.readPagesAllTime.count)/604 · \(store.khatamPercentText)")
                                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 9, weight: .bold))
                            }
                            .foregroundStyle(t.secondaryInk)
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(alignment: .center, spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(snap.pagesReadCount) \(L.pagesFull(lang))")
                                .font(.system(size: 20, weight: .bold).monospacedDigit())
                                .tracking(-0.4)
                                .foregroundStyle(t.primaryInk)
                                .contentTransition(.numericText())

                            Text(
                                L.m(
                                    lang,
                                    en: "\(snap.activeReadingDays) reading days · today \(store.readPagesToday.count)/\(store.dailyPageGoal) pg",
                                    id: "\(snap.activeReadingDays) hari mengaji · hari ini \(store.readPagesToday.count)/\(store.dailyPageGoal) hal",
                                    nl: "\(snap.activeReadingDays) leesdagen · vandaag \(store.readPagesToday.count)/\(store.dailyPageGoal) p.",
                                    fr: "\(snap.activeReadingDays) jours · aujourd'hui \(store.readPagesToday.count)/\(store.dailyPageGoal) p.",
                                    de: "\(snap.activeReadingDays) Tage · heute \(store.readPagesToday.count)/\(store.dailyPageGoal) S.",
                                    zh: "\(snap.activeReadingDays) 天诵读 · 今日 \(store.readPagesToday.count)/\(store.dailyPageGoal) 页",
                                    ja: "\(snap.activeReadingDays)日読誦 · 今日 \(store.readPagesToday.count)/\(store.dailyPageGoal)頁"
                                )
                            )
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                        }

                        Spacer()

                        Button {
                            QuranHaptics.soft()
                            store.openLastRead()
                        } label: {
                            HStack(spacing: 4.5) {
                                Text(L.continueLabel(lang))
                                    .font(.system(size: 12, weight: .semibold))
                                QuranRoundedIcon(glyph: .chevronRight, size: 8.5, strokeWidth: 2.0)
                            }
                            .foregroundStyle(t.primaryButtonLabel)
                            .padding(.horizontal, 12.5)
                            .frame(height: 31)
                            .background(t.accent, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(LinearGradient(colors: [t.accent, t.softGold], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(8, geo.size.width * max(0.03, store.khatamProgressFraction)))
                        }
                    }
                    .frame(height: 5)

                    // Interactive Daily Page Goal Adjuster & Live Khatam Projection
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(
                                L.m(
                                    lang,
                                    en: "Daily Target: \(store.dailyPageGoal) pages/day",
                                    id: "Target Harian: \(store.dailyPageGoal) hal/hari",
                                    nl: "Dagdoel: \(store.dailyPageGoal) p./dag",
                                    fr: "Objectif: \(store.dailyPageGoal) p./jour",
                                    de: "Tagesziel: \(store.dailyPageGoal) S./Tag",
                                    zh: "每日目标: \(store.dailyPageGoal) 页/天",
                                    ja: "1日の目標: \(store.dailyPageGoal) ページ"
                                )
                            )
                            .font(.system(size: 11.8, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                            .contentTransition(.numericText())

                            Text(
                                estDaysToKhatam == 0
                                    ? L.m(lang, en: "Alhamdulillah, 604 pages completed!", id: "Alhamdulillah, 604 halaman selesai!", nl: "604 pagina's voltooid!", fr: "604 pages terminées !", de: "604 Seiten abgeschlossen!", zh: "已完成全部604页！", ja: "全604ページ達成！")
                                    : L.m(
                                        lang,
                                        en: "Est. Khatam in ~\(estDaysToKhatam) days",
                                        id: "Estimasi khatam ~\(estDaysToKhatam) hari lagi",
                                        nl: "Geschatte Khatam over ~\(estDaysToKhatam) dagen",
                                        fr: "Khatam estimé dans ~\(estDaysToKhatam) jours",
                                        de: "Geschätzter Khatam in ~\(estDaysToKhatam) Tagen",
                                        zh: "预计约 \(estDaysToKhatam) 天通读完",
                                        ja: "完了まで約\(estDaysToKhatam)日"
                                    )
                            )
                            .font(.system(size: 10.8).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .contentTransition(.numericText())
                        }

                        Spacer()

                        HStack(spacing: 6) {
                            Button {
                                guard store.dailyPageGoal > 1 else { return }
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.dailyPageGoal -= 1
                                }
                            } label: {
                                Image(systemName: "minus")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(store.dailyPageGoal > 1 ? t.primaryInk : t.secondaryInk.opacity(0.35))
                                    .frame(width: 29, height: 29)
                                    .background(t.elevatedSurface, in: Circle())
                                    .overlay(Circle().strokeBorder(t.hairline, lineWidth: 0.75))
                            }
                            .buttonStyle(.plain)
                            .disabled(store.dailyPageGoal <= 1)

                            Button {
                                guard store.dailyPageGoal < 40 else { return }
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.dailyPageGoal += 1
                                }
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(store.dailyPageGoal < 40 ? t.primaryInk : t.secondaryInk.opacity(0.35))
                                    .frame(width: 29, height: 29)
                                    .background(t.elevatedSurface, in: Circle())
                                    .overlay(Circle().strokeBorder(t.hairline, lineWidth: 0.75))
                            }
                            .buttonStyle(.plain)
                            .disabled(store.dailyPageGoal >= 40)
                        }
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8.5)
                    .background(t.insetSurface.opacity(0.62), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                .padding(15)
                .quranEditorialSurface(cornerRadius: 20)

                // 4. Interactive Five Daily Prayers & Sunnah Quick-Toggle Card
                VStack(alignment: .leading, spacing: 11) {
                    HStack {
                        VStack(alignment: .leading, spacing: 1.5) {
                            Text(
                                L.m(
                                    lang,
                                    en: "Daily Prayers",
                                    id: "Sholat Harian",
                                    nl: "Dagelijkse gebeden",
                                    fr: "Prières quotidiennes",
                                    de: "Tägliche Gebete",
                                    zh: "每日礼拜",
                                    ja: "毎日の礼拝"
                                )
                            )
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)

                            Text(
                                L.m(
                                    lang,
                                    en: "Tap prayer to check/uncheck for \(shortInspectDateLabel(activeInspectDate, lang: lang))",
                                    id: "Ketuk waktu sholat untuk catat di \(shortInspectDateLabel(activeInspectDate, lang: lang))",
                                    nl: "Tik om te loggen voor \(shortInspectDateLabel(activeInspectDate, lang: lang))",
                                    fr: "Touchez pour noter (\(shortInspectDateLabel(activeInspectDate, lang: lang)))",
                                    de: "Antippen für \(shortInspectDateLabel(activeInspectDate, lang: lang))",
                                    zh: "点击切换 \(shortInspectDateLabel(activeInspectDate, lang: lang)) 的礼拜记录",
                                    ja: "タップして\(shortInspectDateLabel(activeInspectDate, lang: lang))を記録"
                                )
                            )
                            .font(.system(size: 10.8))
                            .foregroundStyle(t.secondaryInk)
                        }

                        Spacer()

                        Button {
                            QuranHaptics.selection()
                            store.openPrayerTimesPage()
                        } label: {
                            HStack(spacing: 3.5) {
                                Text("\(snap.fullFivePrayerDays) × 5/5")
                                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 9, weight: .bold))
                            }
                            .foregroundStyle(t.accent)
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(spacing: 7) {
                        ForEach(snap.perObligatoryCounts, id: \.id) { item in
                            let ratio = min(1.0, Double(item.count) / Double(windowDays))
                            let isDoneOnInspectedDay = inspectedEntry.completedPrayers.contains(item.id)

                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.toggleWorshipPrayer(item.id, for: activeInspectDate)
                                }
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: isDoneOnInspectedDay ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(isDoneOnInspectedDay ? t.accent : t.secondaryInk.opacity(0.45))

                                    Text("\(item.count)")
                                        .font(.system(size: 14, weight: .bold).monospacedDigit())
                                        .foregroundStyle(item.count > 0 ? t.primaryInk : t.secondaryInk.opacity(0.55))
                                        .contentTransition(.numericText())

                                    Text(item.label)
                                        .font(.system(size: 10.2, weight: isDoneOnInspectedDay ? .semibold : .medium))
                                        .foregroundStyle(isDoneOnInspectedDay ? t.primaryInk : t.secondaryInk)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8.5)
                                .background(
                                    t.accent.opacity(isDoneOnInspectedDay ? 0.16 : (item.count > 0 ? (0.06 + 0.12 * ratio) : 0.0)),
                                    in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .strokeBorder(
                                            isDoneOnInspectedDay ? t.accent.opacity(0.65) : (item.count > 0 ? t.accent.opacity(0.22) : t.hairline),
                                            lineWidth: isDoneOnInspectedDay ? 1.15 : 0.75
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Interactive Sunnah Prayer Chips for Inspected Day
                    let sunnahItems: [(id: String, label: String)] = {
                        var arr: [(String, String)] = [
                            ("dhuha", L.m(lang, en: "Dhuha", id: "Dhuha", nl: "Dhuha", fr: "Dhuha", de: "Dhuha", zh: "杜哈拜", ja: "ドゥハー")),
                            ("tahajjud", L.m(lang, en: "Tahajjud", id: "Tahajud", nl: "Tahajjud", fr: "Tahajjud", de: "Tahajjud", zh: "夜间拜", ja: "タハッジュド")),
                            ("witr", L.m(lang, en: "Witr", id: "Witir", nl: "Witr", fr: "Witr", de: "Witr", zh: "奇数拜", ja: "ウィトル"))
                        ]
                        if store.isHijriRamadan(date: activeInspectDate) {
                            arr.append(("tarawih", L.m(lang, en: "Tarawih", id: "Tarawih", nl: "Tarawih", fr: "Tarawih", de: "Tarawih", zh: "泰拉威拜", ja: "タラーウィーフ")))
                        }
                        return arr
                    }()

                    HStack(spacing: 6) {
                        ForEach(sunnahItems, id: \.id) { sItem in
                            let done = inspectedEntry.completedPrayers.contains(sItem.id)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.toggleWorshipPrayer(sItem.id, for: activeInspectDate)
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: done ? "checkmark.circle.fill" : "plus.circle")
                                        .font(.system(size: 10.5, weight: .semibold))
                                    Text(sItem.label)
                                        .font(.system(size: 11, weight: .semibold))
                                }
                                .foregroundStyle(done ? t.softGold : t.secondaryInk)
                                .padding(.horizontal, 9.5)
                                .frame(height: 26)
                                .background(done ? t.softGold.opacity(0.15) : t.insetSurface.opacity(0.75), in: Capsule())
                                .overlay(Capsule().strokeBorder(done ? t.softGold.opacity(0.45) : t.hairline, lineWidth: 0.75))
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer(minLength: 0)

                        if snap.sunnahPrayersLogged > 0 {
                            Text("+\(snap.sunnahPrayersLogged)")
                                .font(.system(size: 11, weight: .bold).monospacedDigit())
                                .foregroundStyle(t.softGold)
                        }
                    }
                }
                .padding(15)
                .quranEditorialSurface(cornerRadius: 20)

                // 5. Interactive Two-Up Summary Tiles: Fasting & Qadha  |  Adhkar & Tasbih
                HStack(spacing: 11) {
                    Button {
                        QuranHaptics.selection()
                        store.openFastingPage()
                    } label: {
                        VStack(alignment: .leading, spacing: 7) {
                            HStack(spacing: 6) {
                                Image(systemName: "moon.stars.fill")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.softGold)
                                Text(L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食"))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.55))
                            }

                            Text("\(snap.fastedDaysCount) \(L.daysUnit(lang))")
                                .font(.system(size: 18.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                                .contentTransition(.numericText())

                            Text(
                                store.qadhaTargetDays > 0
                                    ? "Qadha \(store.qadhaCompletedDays)/\(store.qadhaTargetDays)"
                                    : L.m(
                                        lang,
                                        en: "\(snap.charityDaysCount) charity days",
                                        id: "\(snap.charityDaysCount) hari sedekah",
                                        nl: "\(snap.charityDaysCount) sadaqah-dagen",
                                        fr: "\(snap.charityDaysCount) jours sadaqa",
                                        de: "\(snap.charityDaysCount) Sadaqa-Tage",
                                        zh: "\(snap.charityDaysCount) 天施舍",
                                        ja: "喜捨 \(snap.charityDaysCount)日"
                                    )
                            )
                            .font(.system(size: 11).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .quranEditorialSurface(cornerRadius: 18)
                    }
                    .buttonStyle(.plain)

                    let adhkarDoneToday = store.adhkarCountsToday.values.filter { $0 > 0 }.count
                    VStack(alignment: .leading, spacing: 7) {
                        Button {
                            QuranHaptics.selection()
                            store.openAdhkar()
                        } label: {
                            VStack(alignment: .leading, spacing: 7) {
                                HStack(spacing: 6) {
                                    QuranAdhkarBeadsIcon(size: 13.5, strokeWidth: 1.72)
                                        .foregroundStyle(t.accent)
                                    Text(L.adhkarTitle(lang))
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(t.secondaryInk)
                                        .lineLimit(1)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 9.5, weight: .bold))
                                        .foregroundStyle(t.secondaryInk.opacity(0.55))
                                }

                                Text("Tasbih \(store.tasbihCount)")
                                    .font(.system(size: 18.5, weight: .bold).monospacedDigit())
                                    .foregroundStyle(t.primaryInk)
                                    .contentTransition(.numericText())
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        HStack(spacing: 6) {
                            Text(
                                L.m(
                                    lang,
                                    en: "\(adhkarDoneToday) Adhkar",
                                    id: "\(adhkarDoneToday) dzikir",
                                    nl: "\(adhkarDoneToday) adhkar",
                                    fr: "\(adhkarDoneToday) adhkar",
                                    de: "\(adhkarDoneToday) Adhkar",
                                    zh: "今日 \(adhkarDoneToday)",
                                    ja: "今日 \(adhkarDoneToday)"
                                )
                            )
                            .font(.system(size: 11).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)

                            Spacer(minLength: 2)

                            Button {
                                QuranHaptics.light()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.tasbihCount += 1
                                }
                            } label: {
                                Text("+1")
                                    .font(.system(size: 11, weight: .bold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                                    .padding(.horizontal, 8.5)
                                    .frame(height: 22)
                                    .background(t.accent.opacity(0.14), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .quranEditorialSurface(cornerRadius: 18)
                }

                // 6. Interactive Journal Reflections, Highlights & Mood Check-In Card
                VStack(alignment: .leading, spacing: 10) {
                    Button {
                        QuranHaptics.selection()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            store.selectedTab = .bookmarks
                        }
                    } label: {
                        HStack {
                            HStack(spacing: 6) {
                                QuranFeatherQuillIcon(size: 13.5, strokeWidth: 1.72)
                                    .foregroundStyle(t.accent)
                                Text(L.savedTitle(lang))
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                            }
                            Spacer()
                            HStack(spacing: 4) {
                                Text(
                                    L.m(
                                        lang,
                                        en: "\(snap.journalNotesCount) notes · \(snap.highlightsCount) highlights",
                                        id: "\(snap.journalNotesCount) catatan · \(snap.highlightsCount) sorotan",
                                        nl: "\(snap.journalNotesCount) notities · \(snap.highlightsCount) markeringen",
                                        fr: "\(snap.journalNotesCount) notes · \(snap.highlightsCount) surlignages",
                                        de: "\(snap.journalNotesCount) Notizen · \(snap.highlightsCount) Markierungen",
                                        zh: "\(snap.journalNotesCount) 篇札记 · \(snap.highlightsCount) 处高亮",
                                        ja: "ノート\(snap.journalNotesCount) · ハイライト\(snap.highlightsCount)"
                                    )
                                )
                                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.6))
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    let activeDayMood = store.dailyMoodByDate[activeInspectKey]
                    let moodCountLookup = Dictionary(uniqueKeysWithValues: snap.topMoods.map { ($0.mood, $0.count) })

                    Text(
                        L.m(
                            lang,
                            en: "Mood on \(shortInspectDateLabel(activeInspectDate, lang: lang))",
                            id: "Suasana hati (\(shortInspectDateLabel(activeInspectDate, lang: lang)))",
                            nl: "Stemming op \(shortInspectDateLabel(activeInspectDate, lang: lang))",
                            fr: "Humeur (\(shortInspectDateLabel(activeInspectDate, lang: lang)))",
                            de: "Stimmung (\(shortInspectDateLabel(activeInspectDate, lang: lang)))",
                            zh: "\(shortInspectDateLabel(activeInspectDate, lang: lang)) 的心情",
                            ja: "\(shortInspectDateLabel(activeInspectDate, lang: lang))の気分"
                        )
                    )
                    .font(.system(size: 10.8, weight: .medium))
                    .foregroundStyle(t.secondaryInk)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 7) {
                            ForEach(DailyJournalMood.allCases) { mood in
                                let isPicked = (activeDayMood == mood)
                                let count = moodCountLookup[mood] ?? 0
                                Button {
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleDailyMood(mood, for: activeInspectDate)
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: isPicked ? "\(mood.systemIcon).fill" : mood.systemIcon)
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(isPicked ? Color.white : mood.tintColor)
                                        Text(mood.title(for: lang))
                                            .font(.system(size: 12, weight: isPicked ? .semibold : .medium))
                                            .foregroundStyle(isPicked ? Color.white : t.primaryInk)
                                        if count > 0 {
                                            Text("· \(count)")
                                                .font(.system(size: 11, weight: .bold).monospacedDigit())
                                                .foregroundStyle(isPicked ? Color.white.opacity(0.88) : t.secondaryInk)
                                        }
                                    }
                                    .padding(.horizontal, 11)
                                    .frame(height: 30)
                                    .background(isPicked ? mood.tintColor : mood.tintColor.opacity(0.12), in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(15)
                .quranEditorialSurface(cornerRadius: 20)
            }
            .padding(.horizontal, 18)
            .quranSmartBottomClearance(hasNavbar: false)
            .quranAdaptiveCanvasColumn()
            .animation(QuranLiquidSpring.morph, value: selectedPeriod)
            .animation(QuranLiquidSpring.morph, value: inspectedDayKey)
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
        .onAppear {
            withAnimation(.spring(response: 0.72, dampingFraction: 0.84)) {
                animateRings = true
            }
        }
    }

    private func pTitleLower(_ period: SummaryPeriod, lang: AppLanguage) -> String {
        period.title(for: lang).lowercased()
    }
}
