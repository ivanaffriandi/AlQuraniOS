import SwiftUI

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
    @State private var currentTimeZone: TimeZone = .current
    @State private var isPrayerSlimPill: Bool = false
    @State private var isHeroCardOffscreen: Bool = false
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
        case .makkiyah: return repository.makkiyahSurahs
        case .madaniyah: return repository.madaniyahSurahs
        case .sajdah: return repository.sajdahSurahs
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
                            withAnimation(QuranLiquidSpring.viscous) {
                                isPrayerSlimPill = false
                                isHeroCardOffscreen = false
                                showEmptyCanvasAddWidgetPrompt = false
                                homeScrollProxy.scrollTo("read-root-top", anchor: .top)
                            }
                        }
                        .onScrollGeometryChange(for: Int.self) { geo in
                            let y = max(0, geo.contentOffset.y + geo.contentInsets.top)
                            let maxOffset = max(1, geo.contentSize.height - geo.containerSize.height)
                            let clamped = min(y, maxOffset)
                            return Int((clamped / 24.0).rounded(.down))
                        } action: { oldBand, nextBand in
                            let offscreen = (nextBand >= 12)
                            if isHeroCardOffscreen != offscreen {
                                isHeroCardOffscreen = offscreen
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
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.84, anchor: .trailing)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.84, anchor: .trailing))
                        )
                    )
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
                        Text("\(s.meaning(for: lang)) · \(s.ayahCount) \(L.verses(lang)) · \(L.juzNumber(lang, s.startJuz))")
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
                    HomeLastReadPlayOrb(
                        playSurahNum: playSurahNum,
                        playAyahNum: playAyahNum,
                        actionLabelInk: zone.actionLabelInk,
                        actionIconInk: zone.actionIconInk,
                        actionPlatterFill: zone.actionPlatterFill
                    )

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
                    isPaused: isHeroCardOffscreen || store.selectedTab != .read || !store.navigationPath.isEmpty || isSearchExpanded || store.isInsideSurahReader || QuranChromeOrchestrator.shared.activeDrawerCount > 0,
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

                        Text("\(L.adhkarTitle(lang)) · \(L.tasbihTitle(lang)) \(store.tasbihCount)")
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

                        Text(fasted ? fastingWord : "\(L.imsakLabel(lang)) \(snap.formattedTime(snap.imsakTime))")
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

                        Text("\(L.maghribLabel(lang)) \(snap.formattedTime(snap.maghribTime))")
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
                        Text("\(L.imsakLabel(lang)) \(snap.formattedTime(snap.imsakTime)) · \(L.maghribLabel(lang)) \(snap.formattedTime(snap.maghribTime))")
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
        let totalCount = repository.surahs.count
        let makkiCount = repository.makkiyahSurahs.count
        let madaniCount = repository.madaniyahSurahs.count
        let sajdahCount = repository.sajdahSurahs.count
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
        HomeSurahListSection(
            surahs: displayedSurahs,
            language: store.language,
            arabicFont: store.arabicFontChoice.swiftUIFont(size: 23),
            isTranslationOnly: store.isTranslationOnlyActive,
            lastReadPos: store.lastRead,
            isDark: isDarkResolved,
            surahFilter: surahFilter
        )
    }

    private var juzListSection: some View {
        let t = theme.tokens
        let lang = store.language
        let summaries = repository.juzSummaries
        return LazyVStack(spacing: 0) {
            ForEach(Array(summaries.enumerated()), id: \.element.id) { idx, info in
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

                        if idx < summaries.count - 1 {
                            Rectangle()
                                .fill(t.hairline.opacity(0.82))
                                .frame(height: 0.65)
                                .padding(.leading, 67)
                                .padding(.trailing, 14)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
        .quranEditorialSurface(cornerRadius: 22, clipsContent: false)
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

private struct HomeLastReadPlayOrb: View {
    @Environment(\.quranAudioRef) private var audioRef
    @ObservedObject private var homeAudio = QuranHomeAudioState.shared

    let playSurahNum: Int
    let playAyahNum: Int
    let actionLabelInk: Color
    let actionIconInk: Color
    let actionPlatterFill: Color

    var body: some View {
        let isPlayingThisSpot = (homeAudio.activeSurahNumber == playSurahNum)
        Button {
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
    }
}

private struct HomeSurahListSection: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranAudioRef) private var audioRef
    @ObservedObject private var homeAudio = QuranHomeAudioState.shared

    let surahs: [Surah]
    let language: AppLanguage
    let arabicFont: Font
    let isTranslationOnly: Bool
    let lastReadPos: QuranReadingPosition?
    let isDark: Bool
    let surahFilter: SurahFilter

    var body: some View {
        let activeSurah = homeAudio.playingSurahNumber
        let lastSurahNumber = surahs.last?.number

        LazyVStack(spacing: 0) {
            ForEach(surahs) { surah in
                let isPlaying = (activeSurah == surah.number)
                let isLastRead = (lastReadPos?.surahNumber == surah.number)
                let showDivider = (surah.number != lastSurahNumber)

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
                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 14, style: .continuous))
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
                    Button {
                        audioRef?.play(surah: surah.number, ayah: 1)
                    } label: {
                        Label(L.playRecitation(language), systemImage: "play.fill")
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .quranEditorialSurface(cornerRadius: 22, clipsContent: false)
        .animation(QuranLiquidSpring.morph, value: surahFilter)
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
            HStack(spacing: 13) {
                QuranSurahMedallionBadge(
                    number: surah.number,
                    size: 42,
                    isHighlighted: isLastRead,
                    isPlaying: isPlaying
                )

                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 6) {
                        Text(primaryTitle)
                            .font(.system(size: 15.5, weight: active ? .semibold : .medium))
                            .tracking(-0.22)
                            .foregroundStyle(active ? t.accent : t.primaryInk)
                            .lineLimit(1)

                        if isPlaying {
                            AnimatedRecitationEqualizer(isPlaying: true, tint: t.accent)
                                .scaleEffect(0.72)
                        } else if isLastRead, let ayah = lastReadAyah {
                            Text("· \(L.verse(language)) \(ayah)")
                                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.accent.opacity(0.90))
                                .lineLimit(1)
                                .fixedSize()
                        }
                    }

                    Text(meaningOrLatin)
                        .font(.system(size: 12.2, weight: .regular))
                        .foregroundStyle(t.primaryInk.opacity(isDark ? 0.72 : 0.66))
                        .lineLimit(1)

                    Text(metaLine)
                        .font(.system(size: 10.8, weight: .regular).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.84))
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 3) {
                    if !isTranslationOnly {
                        Text(surah.arabicName)
                            .font(arabicFont)
                            .foregroundStyle(active ? t.accent : t.primaryInk.opacity(0.94))
                            .environment(\.layoutDirection, .rightToLeft)
                    }

                    Text("\(L.pageShort(language)) \(surah.startPage)")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .tracking(-0.08)
                        .foregroundStyle(t.secondaryInk.opacity(0.76))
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

// MARK: - Horizontal & 2D Tactile Scrub Gesture Overlay (120Hz Scrubbing Without Blocking Vertical Page Scroll!)

private struct HabitCanvasScrubOverlay: UIViewRepresentable {
    let onLocation: (CGPoint, Bool) -> Void
    var onScrubEnded: (() -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(onLocation: onLocation, onScrubEnded: onScrubEnded)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isOpaque = false

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        pan.cancelsTouchesInView = false
        pan.delegate = context.coordinator
        context.coordinator.panRecognizer = pan
        view.addGestureRecognizer(pan)

        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onLocation = onLocation
        context.coordinator.onScrubEnded = onScrubEnded
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onLocation: (CGPoint, Bool) -> Void
        var onScrubEnded: (() -> Void)?
        weak var panRecognizer: UIPanGestureRecognizer?

        init(onLocation: @escaping (CGPoint, Bool) -> Void, onScrubEnded: (() -> Void)?) {
            self.onLocation = onLocation
            self.onScrubEnded = onScrubEnded
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            if gestureRecognizer === panRecognizer,
               let pan = gestureRecognizer as? UIPanGestureRecognizer,
               let v = pan.view {
                let vel = pan.velocity(in: v)
                // Yield vertical swipes cleanly to parent ScrollView; claim horizontal/diagonal scrubs immediately!
                return abs(vel.x) > abs(vel.y) * 0.82
            }
            return true
        }

        @objc func handleTap(_ recognizer: UITapGestureRecognizer) {
            guard recognizer.state == .ended, let v = recognizer.view else { return }
            onLocation(recognizer.location(in: v), true)
        }

        @objc func handlePan(_ recognizer: UIPanGestureRecognizer) {
            guard let v = recognizer.view else { return }
            switch recognizer.state {
            case .began, .changed:
                onLocation(recognizer.location(in: v), false)
            case .ended, .cancelled, .failed:
                onScrubEnded?()
            default:
                break
            }
        }
    }
}

// MARK: - Editorial Interactive Habit & Worship Telemetry Page (Zero AI Clichés, Zero Duplicate Forms!)

struct HabitJourneySummaryPageView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss
    @Namespace private var periodSegNamespace
    @Namespace private var lensSegNamespace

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

    private enum MosaicLens: String, CaseIterable, Identifiable {
        case all
        case reading
        case prayers
        case fasting

        var id: String { rawValue }

        func title(for lang: AppLanguage) -> String {
            switch self {
            case .all:
                return L.m(lang, en: "Overall", id: "Semua", nl: "Totaal", fr: "Global", de: "Gesamt", zh: "综合", ja: "総合")
            case .reading:
                return L.m(lang, en: "Reading", id: "Tilawah", nl: "Lezen", fr: "Lecture", de: "Lesen", zh: "诵读", ja: "読誦")
            case .prayers:
                return L.m(lang, en: "Prayers", id: "Sholat", nl: "Gebed", fr: "Prière", de: "Gebet", zh: "礼拜", ja: "礼拝")
            case .fasting:
                return L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食")
            }
        }
    }

    private struct DayRecordCell: Identifiable {
        let key: String
        let date: Date
        let dayOfMonth: Int
        let weekdayShort: String
        let isToday: Bool
        let isFuturePlaceholder: Bool
        let pagesRead: Int
        let lastSurahNumber: Int?
        let completedFardhuIDs: Set<String>
        let fardhuCount: Int
        let sunnahCount: Int
        let isFasted: Bool
        let charityDone: Bool
        let mood: DailyJournalMood?

        var id: String { key }

        func intensity(for lens: MosaicLens, dailyGoal: Int) -> Double {
            guard !isFuturePlaceholder else { return 0 }
            let safeGoal = Double(max(1, dailyGoal))
            switch lens {
            case .all:
                var s = 0.0
                if pagesRead > 0 {
                    s += 0.22 + 0.23 * min(1.0, Double(pagesRead) / safeGoal)
                }
                s += (Double(fardhuCount) / 5.0) * 0.40
                if isFasted { s += 0.15 }
                if charityDone || mood != nil || sunnahCount > 0 { s += 0.08 }
                return min(1.0, s)
            case .reading:
                guard pagesRead > 0 else { return 0 }
                return min(1.0, 0.28 + 0.72 * (Double(pagesRead) / safeGoal))
            case .prayers:
                guard fardhuCount > 0 else { return 0 }
                return Double(fardhuCount) / 5.0
            case .fasting:
                return isFasted ? 1.0 : 0.0
            }
        }
    }

    private struct ReadingChartBucket: Identifiable {
        let id: String
        let label: String
        let detailDateLabel: String
        let pages: Int
        let targetPages: Int
        let dominantSurahNumber: Int?
    }

    private struct PrayerTimeRowAnalytics: Identifiable {
        let id: String
        let kind: PrayerKind
        let label: String
        let initialLetter: String
        let completedCount: Int
        let totalDays: Int
        let currentStreak: Int
        /// Values in `0.0 ... 1.0` per chronological column (`7` days, `30` days, or `13` weeks).
        let columnValues: [Double]
    }

    private struct JuzCoverageSlice: Identifiable {
        let juz: Int
        let startPage: Int
        let endPage: Int
        let startSurahNumber: Int
        let startSurahName: String
        let startAyahNumber: Int
        let allTimeReadCount: Int
        let periodReadCount: Int

        var id: Int { juz }
        var totalPages: Int { max(1, endPage - startPage + 1) }
        var allTimeRatio: Double { min(1.0, Double(allTimeReadCount) / Double(totalPages)) }
        var periodRatio: Double { min(1.0, Double(periodReadCount) / Double(totalPages)) }
    }

    private struct FastingBreakdown {
        let total: Int
        let ramadan: Int
        let mondayThursday: Int
        let ayyamulBidh: Int
        let other: Int
    }

    private struct HabitPeriodSnapshot {
        let dateRangeLabel: String
        let activeDaysCount: Int
        let totalWindowDays: Int
        let longestStreakInWindow: Int
        let activeReadingDays: Int
        let pagesReadCount: Int
        let previousPeriodPagesDelta: Int?
        let goalMetDaysCount: Int
        let obligatoryPrayersLogged: Int
        let fullFivePrayerDays: Int
        let sunnahPrayersLogged: Int
        let prayerRows: [PrayerTimeRowAnalytics]
        let strongestPrayerLabel: String?
        let attentionPrayerLabel: String?
        let fasting: FastingBreakdown
        let charityDaysCount: Int
        let journalNotesCount: Int
        let highlightsCount: Int
        let topMoods: [(mood: DailyJournalMood, count: Int)]
        let totalMoodDays: Int
        /// For 7D -> 7 cells; 30D -> 30 cells; 90D / AllTime -> 91 cells (13 weeks x 7 Mon..Sun rows).
        let mosaicCells: [DayRecordCell]
        let matrixMonthHeaders: [(colIndex: Int, title: String)]
        let readingBuckets: [ReadingChartBucket]
        let juzSlices: [JuzCoverageSlice]
    }

    @State private var selectedPeriod: SummaryPeriod = .days30
    @State private var activeLens: MosaicLens = .all
    @State private var inspectedDayKey: String = QuranStore.dateKey(for: Date())
    @State private var scrubbedReadingBucketID: String? = nil
    @State private var inspectedJuzNumber: Int? = nil
    @State private var focusedPrayerID: String? = nil
    @State private var focusedMood: DailyJournalMood? = nil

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

    private func buildDayCell(
        date: Date,
        todayStart: Date,
        todayKey: String,
        localeID: String,
        obligatoryIDs: Set<String>
    ) -> DayRecordCell {
        let cal = Calendar.current
        if date > todayStart {
            let k = QuranStore.dateKey(for: date)
            let wd = Self.formatter(format: "EEEEE", localeID: localeID).string(from: date)
            return DayRecordCell(
                key: k,
                date: date,
                dayOfMonth: cal.component(.day, from: date),
                weekdayShort: wd,
                isToday: false,
                isFuturePlaceholder: true,
                pagesRead: 0,
                lastSurahNumber: nil,
                completedFardhuIDs: [],
                fardhuCount: 0,
                sunnahCount: 0,
                isFasted: false,
                charityDone: false,
                mood: nil
            )
        }

        let k = QuranStore.dateKey(for: date)
        let entry: DailyWorshipEntry = (k == todayKey)
            ? store.worshipEntry(for: todayStart)
            : (store.dailyWorshipByDate[k] ?? DailyWorshipEntry())
        let fardhuDone = entry.completedPrayers.intersection(obligatoryIDs)
        let sunnahDone = entry.completedPrayers.subtracting(obligatoryIDs)
        let fasted = store.fastedDateKeys.contains(k) || store.isDateFasted(date)
        let wd = Self.formatter(format: "EEE", localeID: localeID).string(from: date)

        return DayRecordCell(
            key: k,
            date: date,
            dayOfMonth: cal.component(.day, from: date),
            weekdayShort: wd,
            isToday: k == todayKey,
            isFuturePlaceholder: false,
            pagesRead: entry.readPages.count,
            lastSurahNumber: entry.lastSurahNumber,
            completedFardhuIDs: fardhuDone,
            fardhuCount: fardhuDone.count,
            sunnahCount: sunnahDone.count,
            isFasted: fasted,
            charityDone: entry.charityDone,
            mood: store.dailyMoodByDate[k]
        )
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

        // 1. Collect target date keys in period
        var orderedWindowDates: [Date] = []
        var dateKeys: Set<String> = []
        let startCutoff: Date?

        if let span = period.daySpan {
            let start = cal.date(byAdding: .day, value: -(span - 1), to: todayStart) ?? todayStart
            startCutoff = start
            orderedWindowDates.reserveCapacity(span)
            for offset in stride(from: span - 1, through: 0, by: -1) {
                if let d = cal.date(byAdding: .day, value: -offset, to: todayStart) {
                    orderedWindowDates.append(d)
                    dateKeys.insert(QuranStore.dateKey(for: d))
                }
            }
        } else {
            startCutoff = nil
            dateKeys.formUnion(store.dailyWorshipByDate.keys)
            dateKeys.formUnion(store.fastedDateKeys)
            dateKeys.formUnion(store.dailyMoodByDate.keys)
            dateKeys.insert(todayKey)
            orderedWindowDates = dateKeys
                .compactMap { Self.isoParser.date(from: $0).map { cal.startOfDay(for: $0) } }
                .filter { $0 <= todayStart }
                .sorted()
            if orderedWindowDates.isEmpty {
                orderedWindowDates = [todayStart]
            }
        }

        // Range label
        let dateFmt = Self.formatter(format: "d MMM", localeID: locID)
        let yearFmt = Self.formatter(format: "d MMM yyyy", localeID: locID)
        let rangeFirst = orderedWindowDates.first ?? todayStart
        let dateRangeLabel = "\(dateFmt.string(from: rangeFirst)) – \(yearFmt.string(from: todayStart))"

        // 2. Aggregate core counters across period
        var anyHabitActiveDays = 0
        var readingDays = 0
        var goalMetDays = 0
        var periodPagesUnion = Set<Int>()
        var totalPagesLogged = 0
        var obPrayers = 0
        var fullPrayerDays = 0
        var sunnahPrayers = 0
        var perPrayerMap: [String: Int] = [:]
        var fastTotal = 0
        var fastRamadan = 0
        var fastMonThu = 0
        var fastBidh = 0
        var fastOther = 0
        var charityDays = 0
        var moodCounts: [DailyJournalMood: Int] = [:]
        var longestStreak = 0
        var runningStreak = 0
        var prevActiveDate: Date? = nil

        for d in orderedWindowDates {
            let key = QuranStore.dateKey(for: d)
            let entry: DailyWorshipEntry = (key == todayKey)
                ? store.worshipEntry(for: todayStart)
                : (store.dailyWorshipByDate[key] ?? DailyWorshipEntry())

            var touched = false

            if !entry.readPages.isEmpty {
                readingDays += 1
                periodPagesUnion.formUnion(entry.readPages)
                totalPagesLogged += entry.readPages.count
                if entry.readPages.count >= dayGoal {
                    goalMetDays += 1
                }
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

            let fasted = store.fastedDateKeys.contains(key) || store.isDateFasted(d)
            if fasted {
                fastTotal += 1
                touched = true
                if store.isHijriRamadan(date: d) {
                    fastRamadan += 1
                } else {
                    let hDay = store.hijriDayNumber(date: d)
                    let wd = cal.component(.weekday, from: d) // 2 = Mon, 5 = Thu
                    if (13...15).contains(hDay) {
                        fastBidh += 1
                    } else if wd == 2 || wd == 5 {
                        fastMonThu += 1
                    } else {
                        fastOther += 1
                    }
                }
            }

            if entry.charityDone {
                charityDays += 1
                touched = true
            }

            if let mood = store.dailyMoodByDate[key] {
                moodCounts[mood, default: 0] += 1
                touched = true
            }

            if touched {
                anyHabitActiveDays += 1
                if let prev = prevActiveDate,
                   let diff = cal.dateComponents([.day], from: prev, to: d).day,
                   diff == 1 {
                    runningStreak += 1
                } else {
                    runningStreak = 1
                }
                prevActiveDate = d
                if runningStreak > longestStreak {
                    longestStreak = runningStreak
                }
            } else if period.daySpan != nil {
                runningStreak = 0
                prevActiveDate = nil
            }
        }

        if period == .allTime {
            periodPagesUnion.formUnion(store.readPagesAllTime)
            totalPagesLogged = max(totalPagesLogged, periodPagesUnion.count)
            readingDays = max(readingDays, periodPagesUnion.isEmpty ? 0 : max(1, store.streakDays))
            anyHabitActiveDays = max(anyHabitActiveDays, readingDays)
            longestStreak = max(longestStreak, store.streakDays)
        } else if !store.readPagesToday.isEmpty && readingDays == 0 {
            readingDays = 1
            totalPagesLogged = store.readPagesToday.count
            if store.readPagesToday.count >= dayGoal { goalMetDays = 1 }
            anyHabitActiveDays = max(1, anyHabitActiveDays)
            longestStreak = max(1, longestStreak)
        }

        // Previous period reading comparison delta
        var prevDelta: Int? = nil
        if let span = period.daySpan {
            var prevPages = 0
            for back in span..<(span * 2) {
                if let pd = cal.date(byAdding: .day, value: -back, to: todayStart) {
                    let pk = QuranStore.dateKey(for: pd)
                    prevPages += (store.dailyWorshipByDate[pk]?.readPages.count ?? 0)
                }
            }
            if prevPages > 0 || totalPagesLogged > 0 {
                prevDelta = totalPagesLogged - prevPages
            }
        }

        // 3. Build Adaptive Mosaic Cells (7D -> 7, 30D -> 30, 90D/All -> 91 aligned Mon..Sun)
        var mosaicCells: [DayRecordCell] = []
        var monthHeaders: [(colIndex: Int, title: String)] = []

        switch period {
        case .days7:
            for back in stride(from: 6, through: 0, by: -1) {
                if let d = cal.date(byAdding: .day, value: -back, to: todayStart) {
                    mosaicCells.append(
                        buildDayCell(date: d, todayStart: todayStart, todayKey: todayKey, localeID: locID, obligatoryIDs: obligatoryIDSet)
                    )
                }
            }
        case .days30:
            for back in stride(from: 29, through: 0, by: -1) {
                if let d = cal.date(byAdding: .day, value: -back, to: todayStart) {
                    mosaicCells.append(
                        buildDayCell(date: d, todayStart: todayStart, todayKey: todayKey, localeID: locID, obligatoryIDs: obligatoryIDSet)
                    )
                }
            }
        case .days90, .allTime:
            // Align 13 columns x 7 rows (Monday = row 0 ... Sunday = row 6) ending in current week
            let todayWeekday = cal.component(.weekday, from: todayStart) // 1 = Sun, 2 = Mon ... 7 = Sat
            let mondayOffset = (todayWeekday + 5) % 7 // 0 for Mon ... 6 for Sun
            let currentWeekMonday = cal.date(byAdding: .day, value: -mondayOffset, to: todayStart) ?? todayStart
            let gridStartMonday = cal.date(byAdding: .day, value: -(12 * 7), to: currentWeekMonday) ?? currentWeekMonday
            let monthFmt = Self.formatter(format: "MMM", localeID: locID)
            var lastSeenMonth = -1

            mosaicCells.reserveCapacity(91)
            for col in 0..<13 {
                let colMonday = cal.date(byAdding: .day, value: col * 7, to: gridStartMonday) ?? gridStartMonday
                let mComp = cal.component(.month, from: colMonday)
                if mComp != lastSeenMonth {
                    lastSeenMonth = mComp
                    monthHeaders.append((colIndex: col, title: monthFmt.string(from: colMonday)))
                }
                for row in 0..<7 {
                    let cellDate = cal.date(byAdding: .day, value: col * 7 + row, to: gridStartMonday) ?? colMonday
                    mosaicCells.append(
                        buildDayCell(date: cellDate, todayStart: todayStart, todayKey: todayKey, localeID: locID, obligatoryIDs: obligatoryIDSet)
                    )
                }
            }
        }

        // 4. Build Reading Pace Chart Buckets (7 daily, 30 daily, or 13 weekly)
        var readingBuckets: [ReadingChartBucket] = []
        switch period {
        case .days7, .days30:
            let count = (period == .days7) ? 7 : 30
            let dayDetailFmt = Self.formatter(format: "EEE, d MMM", localeID: locID)
            for back in stride(from: count - 1, through: 0, by: -1) {
                guard let d = cal.date(byAdding: .day, value: -back, to: todayStart) else { continue }
                let k = QuranStore.dateKey(for: d)
                let e = (k == todayKey) ? store.worshipEntry(for: todayStart) : (store.dailyWorshipByDate[k] ?? DailyWorshipEntry())
                let lbl = (period == .days7)
                    ? Self.formatter(format: "EEE", localeID: locID).string(from: d)
                    : "\(cal.component(.day, from: d))"
                readingBuckets.append(
                    ReadingChartBucket(
                        id: k,
                        label: lbl,
                        detailDateLabel: back == 0 ? L.today(lang) : dayDetailFmt.string(from: d),
                        pages: e.readPages.count,
                        targetPages: dayGoal,
                        dominantSurahNumber: e.lastSurahNumber
                    )
                )
            }
        case .days90, .allTime:
            for wBack in stride(from: 12, through: 0, by: -1) {
                let wEnd = cal.date(byAdding: .day, value: -(wBack * 7), to: todayStart) ?? todayStart
                let wStart = cal.date(byAdding: .day, value: -6, to: wEnd) ?? wEnd
                var sumPages = 0
                var latestSurah: Int? = nil
                for step in 0...6 {
                    if let d = cal.date(byAdding: .day, value: step, to: wStart) {
                        let k = QuranStore.dateKey(for: d)
                        let e = (k == todayKey) ? store.worshipEntry(for: todayStart) : (store.dailyWorshipByDate[k] ?? DailyWorshipEntry())
                        sumPages += e.readPages.count
                        if let ls = e.lastSurahNumber { latestSurah = ls }
                    }
                }
                let spanText = "\(dateFmt.string(from: wStart)) – \(dateFmt.string(from: wEnd))"
                let weekPrefix = (lang == .indonesian) ? "M" : "W"
                readingBuckets.append(
                    ReadingChartBucket(
                        id: "week-\(wBack)",
                        label: "\(weekPrefix)\(13 - wBack)",
                        detailDateLabel: spanText,
                        pages: sumPages,
                        targetPages: dayGoal * 7,
                        dominantSurahNumber: latestSurah
                    )
                )
            }
        }

        // 5. Build 30-Juz Mushaf Coverage Map
        let summaries = repository.juzSummaries
        let allRead = store.readPagesAllTime.union(store.readPagesToday).union(periodPagesUnion)
        var juzSlices: [JuzCoverageSlice] = []
        juzSlices.reserveCapacity(30)
        for j in 1...30 {
            let info = summaries.first(where: { $0.juz == j })
            let nextInfo = summaries.first(where: { $0.juz == j + 1 })
            let sPage = info?.startPage ?? ((j - 1) * 20 + 1)
            let ePage = (j < 30) ? max(sPage, (nextInfo?.startPage ?? (j * 20 + 1)) - 1) : 604
            var allHits = 0
            var perHits = 0
            for p in sPage...ePage {
                if allRead.contains(p) { allHits += 1 }
                if periodPagesUnion.contains(p) { perHits += 1 }
            }
            juzSlices.append(
                JuzCoverageSlice(
                    juz: j,
                    startPage: sPage,
                    endPage: ePage,
                    startSurahNumber: info?.startSurahNumber ?? 1,
                    startSurahName: info?.startSurahName ?? "Juz \(j)",
                    startAyahNumber: info?.startAyahNumber ?? 1,
                    allTimeReadCount: allHits,
                    periodReadCount: perHits
                )
            )
        }

        // 6. Build 5-Time Prayer Matrix Rows (7 days, 30 days, or 13 weekly densities)
        let windowDaysCount = period.daySpan ?? max(1, orderedWindowDates.count)
        var prayerRows: [PrayerTimeRowAnalytics] = []
        prayerRows.reserveCapacity(5)

        for item in obligatoryOrder {
            // Current consecutive streak up to today/yesterday for this specific prayer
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

            var cols: [Double] = []
            switch period {
            case .days7, .days30:
                let n = (period == .days7) ? 7 : 30
                cols.reserveCapacity(n)
                for back in stride(from: n - 1, through: 0, by: -1) {
                    guard let d = cal.date(byAdding: .day, value: -back, to: todayStart) else { continue }
                    let k = QuranStore.dateKey(for: d)
                    let e = (k == todayKey) ? store.worshipEntry(for: todayStart) : (store.dailyWorshipByDate[k] ?? DailyWorshipEntry())
                    cols.append(e.completedPrayers.contains(item.id) ? 1.0 : 0.0)
                }
            case .days90, .allTime:
                cols.reserveCapacity(13)
                for wBack in stride(from: 12, through: 0, by: -1) {
                    let wEnd = cal.date(byAdding: .day, value: -(wBack * 7), to: todayStart) ?? todayStart
                    var hits = 0
                    for step in 0...6 {
                        if let d = cal.date(byAdding: .day, value: -step, to: wEnd) {
                            let k = QuranStore.dateKey(for: d)
                            let e = (k == todayKey) ? store.worshipEntry(for: todayStart) : (store.dailyWorshipByDate[k] ?? DailyWorshipEntry())
                            if e.completedPrayers.contains(item.id) { hits += 1 }
                        }
                    }
                    cols.append(Double(hits) / 7.0)
                }
            }

            let shortLbl = item.kind.shortLabel(for: lang)
            let initial = String(shortLbl.prefix(1)).uppercased()
            prayerRows.append(
                PrayerTimeRowAnalytics(
                    id: item.id,
                    kind: item.kind,
                    label: shortLbl,
                    initialLetter: initial,
                    completedCount: perPrayerMap[item.id] ?? 0,
                    totalDays: windowDaysCount,
                    currentStreak: pStreak,
                    columnValues: cols
                )
            )
        }

        let nonZeroPrayers = prayerRows.filter { $0.completedCount > 0 }
        let strongestLabel: String? = nonZeroPrayers.max(by: { $0.completedCount < $1.completedCount })?.label
        let weakestCandidate = prayerRows.min(by: { $0.completedCount < $1.completedCount })
        let attentionLabel: String? = {
            guard !nonZeroPrayers.isEmpty,
                  let w = weakestCandidate,
                  let best = nonZeroPrayers.max(by: { $0.completedCount < $1.completedCount }),
                  w.completedCount < best.completedCount else { return nil }
            return w.label
        }()

        // 7. Notes, Highlights & Mood Distribution
        let notesCount = store.journalNotes.filter { note in
            guard !note.isLocked else { return false }
            guard let cutoff = startCutoff else { return true }
            return note.updatedAt >= cutoff
        }.count

        let hlCount = store.textHighlights.filter { hl in
            guard let cutoff = startCutoff else { return true }
            return hl.updatedAt >= cutoff
        }.count

        let sortedMoods = moodCounts
            .sorted { a, b in
                if a.value != b.value { return a.value > b.value }
                return a.key.rawValue < b.key.rawValue
            }
            .map { (mood: $0.key, count: $0.value) }
        let totalMoodDays = sortedMoods.reduce(0) { $0 + $1.count }

        return HabitPeriodSnapshot(
            dateRangeLabel: dateRangeLabel,
            activeDaysCount: anyHabitActiveDays,
            totalWindowDays: windowDaysCount,
            longestStreakInWindow: max(longestStreak, period == .allTime ? store.streakDays : longestStreak),
            activeReadingDays: readingDays,
            pagesReadCount: period == .allTime ? allRead.count : totalPagesLogged,
            previousPeriodPagesDelta: prevDelta,
            goalMetDaysCount: goalMetDays,
            obligatoryPrayersLogged: obPrayers,
            fullFivePrayerDays: fullPrayerDays,
            sunnahPrayersLogged: sunnahPrayers,
            prayerRows: prayerRows,
            strongestPrayerLabel: strongestLabel,
            attentionPrayerLabel: attentionLabel,
            fasting: FastingBreakdown(
                total: fastTotal,
                ramadan: fastRamadan,
                mondayThursday: fastMonThu,
                ayyamulBidh: fastBidh,
                other: fastOther
            ),
            charityDaysCount: charityDays,
            journalNotesCount: notesCount,
            highlightsCount: hlCount,
            topMoods: sortedMoods,
            totalMoodDays: totalMoodDays,
            mosaicCells: mosaicCells,
            matrixMonthHeaders: monthHeaders,
            readingBuckets: readingBuckets,
            juzSlices: juzSlices
        )
    }

    private func resolvedInspectedCell(in cells: [DayRecordCell]) -> DayRecordCell? {
        let valid = cells.filter { !$0.isFuturePlaceholder }
        if let hit = valid.first(where: { $0.key == inspectedDayKey }) {
            return hit
        }
        return valid.last
    }

    private func formattedInspectDate(_ date: Date, lang: AppLanguage) -> String {
        if Calendar.current.isDateInToday(date) {
            return L.today(lang)
        }
        return Self.formatter(format: "EEE, d MMM", localeID: lang.localeIdentifier).string(from: date)
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let snap = computeSnapshot(for: selectedPeriod, lang: lang)

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    // 1. Period Lens Selector (Transforms every visual module below!)
                    QuranSegmentedPillTrack {
                        ForEach(SummaryPeriod.allCases) { p in
                            let active = (selectedPeriod == p)
                            Button {
                                guard selectedPeriod != p else { return }
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.islandMorph) {
                                    selectedPeriod = p
                                    scrubbedReadingBucketID = nil
                                    inspectedDayKey = QuranStore.dateKey(for: Date())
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

                    // 2. Module 1 — Adaptive Rhythm Mosaic & Day X-Ray Inspector
                    rhythmMosaicSection(snap: snap, tokens: t, lang: lang, isDark: isDark)

                    // 3. Module 2 — Tilawah Pace Chart & 30-Juz Mushaf Territory Map
                    readingTelemetrySection(snap: snap, tokens: t, lang: lang, isDark: isDark)

                    // 4. Module 3 — 5-Waktu Prayer Cadence Matrix
                    prayerMatrixSection(snap: snap, tokens: t, lang: lang, isDark: isDark)

                    // 5. Module 4 — Puasa, Dzikir & Tadabbur Unified Visual Ledger
                    worshipAndReflectionLedgerSection(snap: snap, tokens: t, lang: lang, isDark: isDark)
                }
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

    // MARK: - Module 1: Adaptive Rhythm Mosaic (7D Stacked Totems · 30D 10x3 Calendar Grid · 90D/All 13x7 Matrix)

    @ViewBuilder
    private func rhythmMosaicSection(
        snap: HabitPeriodSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isDark: Bool
    ) -> some View {
        let inspected = resolvedInspectedCell(in: snap.mosaicCells)
        let activeKey = inspected?.key ?? inspectedDayKey
        let dayGoal = max(1, store.dailyPageGoal)
        let consistencyPct = min(100, Int((Double(snap.activeDaysCount) / Double(max(1, snap.totalWindowDays)) * 100.0).rounded()))

        VStack(alignment: .leading, spacing: 13) {
            // Editorial Header: Period Span + Primary Tabular Ratio + Factual Streak Ledger
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(snap.dateRangeLabel)
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)

                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("\(snap.activeDaysCount)")
                            .font(.system(size: 28, weight: .bold).monospacedDigit())
                            .tracking(-0.7)
                            .foregroundStyle(t.primaryInk)
                            .contentTransition(.numericText())

                        if selectedPeriod == .allTime {
                            Text(
                                L.m(
                                    lang,
                                    en: "active days logged",
                                    id: "hari aktif tercatat",
                                    nl: "actieve dagen",
                                    fr: "jours actifs",
                                    de: "aktive Tage",
                                    zh: "天有记录",
                                    ja: "日記録済"
                                )
                            )
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                        } else {
                            Text("/ \(snap.totalWindowDays) \(L.daysUnit(lang).lowercased()) · \(consistencyPct)%")
                                .font(.system(size: 13.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                                .contentTransition(.numericText())
                        }
                    }
                }

                Spacer(minLength: 6)

                let daySuffix = L.m(lang, en: "d", id: " hr", nl: "d", fr: "j", de: "T", zh: "天", ja: "日")
                VStack(alignment: .trailing, spacing: 3) {
                    HStack(spacing: 4) {
                        Text(L.m(lang, en: "Current", id: "Beruntun", nl: "Huidig", fr: "Série", de: "Aktuell", zh: "当前连续", ja: "現在連続"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                        Text("\(store.streakDays)\(daySuffix)")
                            .font(.system(size: 12, weight: .bold).monospacedDigit())
                            .foregroundStyle(store.streakDays > 0 ? t.accent : t.primaryInk)
                    }
                    HStack(spacing: 4) {
                        Text(L.m(lang, en: "Best", id: "Terbaik", nl: "Beste", fr: "Record", de: "Rekord", zh: "最佳连续", ja: "最長連続"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                        Text("\(snap.longestStreakInWindow)\(daySuffix)")
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                    }
                }
                .padding(.top, 2)
            }

            // Layer Filter Strip: Overall · Reading · Prayers · Fasting
            HStack(spacing: 5) {
                ForEach(MosaicLens.allCases) { lens in
                    let picked = (activeLens == lens)
                    Button {
                        guard activeLens != lens else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            activeLens = lens
                        }
                    } label: {
                        Text(lens.title(for: lang))
                            .font(.system(size: 11.5, weight: picked ? .semibold : .medium))
                            .foregroundStyle(picked ? (lens == .fasting ? t.softGold : t.accent) : t.secondaryInk)
                            .padding(.horizontal, 10.5)
                            .frame(height: 26)
                            .background {
                                if picked {
                                    Capsule(style: .continuous)
                                        .fill((lens == .fasting ? t.softGold : t.accent).opacity(isDark ? 0.19 : 0.13))
                                        .overlay(
                                            Capsule(style: .continuous)
                                                .strokeBorder((lens == .fasting ? t.softGold : t.accent).opacity(0.35), lineWidth: 0.75)
                                        )
                                        .matchedGeometryEffect(id: "habitMosaicLensPill", in: lensSegNamespace)
                                } else {
                                    Capsule(style: .continuous)
                                        .fill(t.insetSurface.opacity(0.65))
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 0)
            }

            // Adaptive Interactive Rhythm Canvas
            Group {
                switch selectedPeriod {
                case .days7:
                    sevenDayTotemCanvas(cells: snap.mosaicCells, activeKey: activeKey, dayGoal: dayGoal, tokens: t, isDark: isDark)
                case .days30:
                    thirtyDayGridCanvas(cells: snap.mosaicCells, activeKey: activeKey, dayGoal: dayGoal, tokens: t, isDark: isDark)
                case .days90, .allTime:
                    ninetyOneDayMatrixCanvas(
                        cells: snap.mosaicCells,
                        monthHeaders: snap.matrixMonthHeaders,
                        activeKey: activeKey,
                        dayGoal: dayGoal,
                        tokens: t,
                        lang: lang,
                        isDark: isDark
                    )
                }
            }

            Divider().overlay(t.hairline.opacity(0.8))

            // Scrubbed Day X-Ray Readout (Zero Duplicate Input Forms — Pure Detailed Inspection!)
            if let cell = inspected {
                dayXRayReadout(cell: cell, prayerRows: snap.prayerRows, tokens: t, lang: lang, isDark: isDark)
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20, clipsContent: false)
    }

    private func sevenDayTotemCanvas(
        cells: [DayRecordCell],
        activeKey: String,
        dayGoal: Int,
        tokens t: QuranThemeTokens,
        isDark: Bool
    ) -> some View {
        let count = max(1, cells.count)
        let activeTint: Color = (activeLens == .fasting) ? t.softGold : t.accent

        return GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let labelH: CGFloat = 20
            let barAreaH = max(44, h - labelH - 6)
            let gap: CGFloat = 7
            let colW = max(16, (w - gap * CGFloat(count - 1)) / CGFloat(count))

            ZStack {
                Canvas { ctx, _ in
                    for (idx, cell) in cells.enumerated() {
                        let x = CGFloat(idx) * (colW + gap)
                        let trackRect = CGRect(x: x, y: 0, width: colW, height: barAreaH)
                        let isSelected = (cell.key == activeKey)
                        let trackPath = Path(roundedRect: trackRect, cornerRadius: 8, style: .continuous)

                        ctx.fill(trackPath, with: .color(t.insetSurface.opacity(isDark ? 0.85 : 0.92)))

                        let level = cell.intensity(for: activeLens, dailyGoal: dayGoal)
                        if activeLens == .all {
                            // Creative 2-strata stacked totem: Tilawah base (accent) + Sholat upper stack (softGold) + Fasting crown dot
                            let readFrac = cell.pagesRead > 0 ? min(0.54, 0.16 + 0.38 * min(1.0, Double(cell.pagesRead) / Double(dayGoal))) : 0.0
                            let prayFrac = (Double(cell.fardhuCount) / 5.0) * 0.42
                            let totalFrac = min(1.0, readFrac + prayFrac + (cell.isFasted ? 0.10 : 0.0))

                            if totalFrac > 0.02 {
                                let fillH = max(7, barAreaH * totalFrac)
                                let fillRect = CGRect(x: x, y: barAreaH - fillH, width: colW, height: fillH)
                                var clippedCtx = ctx
                                clippedCtx.clip(to: Path(roundedRect: fillRect, cornerRadius: 8, style: .continuous))

                                if readFrac > 0 && prayFrac > 0 {
                                    let readH = fillH * (readFrac / max(0.01, readFrac + prayFrac))
                                    let prayRect = CGRect(x: x, y: barAreaH - fillH, width: colW, height: max(3, fillH - readH))
                                    let readRect = CGRect(x: x, y: barAreaH - readH, width: colW, height: readH)
                                    clippedCtx.fill(Path(prayRect), with: .color(t.softGold.opacity(isDark ? 0.82 : 0.78)))
                                    clippedCtx.fill(Path(readRect), with: .color(t.accent))
                                } else if prayFrac > 0 {
                                    clippedCtx.fill(Path(fillRect), with: .color(t.softGold.opacity(isDark ? 0.85 : 0.80)))
                                } else {
                                    clippedCtx.fill(Path(fillRect), with: .color(t.accent))
                                }
                            }

                            if cell.isFasted {
                                let dotRect = CGRect(x: trackRect.midX - 2.5, y: 5.5, width: 5, height: 5)
                                ctx.fill(Path(ellipseIn: dotRect), with: .color(isDark ? Color.white : t.softGold))
                            }
                        } else if level > 0.01 {
                            let fillH = max(7, barAreaH * level)
                            let fillRect = CGRect(x: x, y: barAreaH - fillH, width: colW, height: fillH)
                            ctx.fill(
                                Path(roundedRect: fillRect, cornerRadius: 8, style: .continuous),
                                with: .color(activeTint.opacity(0.32 + 0.68 * level))
                            )
                        }

                        if isSelected {
                            ctx.stroke(
                                trackPath,
                                with: .color(t.primaryInk.opacity(0.88)),
                                lineWidth: 1.4
                            )
                        } else if cell.isToday {
                            ctx.stroke(
                                trackPath,
                                with: .color(t.accent.opacity(0.50)),
                                lineWidth: 0.9
                            )
                        }

                        let lbl = ctx.resolve(
                            Text("\(cell.weekdayShort.prefix(2)) \(cell.dayOfMonth)")
                                .font(.system(size: 9.5, weight: isSelected ? .bold : .medium).monospacedDigit())
                                .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk)
                        )
                        ctx.draw(lbl, at: CGPoint(x: trackRect.midX, y: barAreaH + 6 + labelH * 0.5), anchor: .center)
                    }
                }

                HabitCanvasScrubOverlay { pt, _ in
                    let idx = min(count - 1, max(0, Int(pt.x / max(1, colW + gap))))
                    let nextKey = cells[idx].key
                    if nextKey != inspectedDayKey {
                        QuranHaptics.selection()
                        inspectedDayKey = nextKey
                    }
                }
            }
        }
        .frame(height: 102)
    }

    private func thirtyDayGridCanvas(
        cells: [DayRecordCell],
        activeKey: String,
        dayGoal: Int,
        tokens t: QuranThemeTokens,
        isDark: Bool
    ) -> some View {
        let cols = 10
        let rows = 3
        let activeTint: Color = (activeLens == .fasting) ? t.softGold : t.accent

        return GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let gapX: CGFloat = 5
            let gapY: CGFloat = 5
            let cellW = max(14, (w - gapX * CGFloat(cols - 1)) / CGFloat(cols))
            let cellH = max(18, (h - gapY * CGFloat(rows - 1)) / CGFloat(rows))

            ZStack {
                Canvas { ctx, _ in
                    for (idx, cell) in cells.prefix(30).enumerated() {
                        let r = idx / cols
                        let c = idx % cols
                        let x = CGFloat(c) * (cellW + gapX)
                        let y = CGFloat(r) * (cellH + gapY)
                        let rect = CGRect(x: x, y: y, width: cellW, height: cellH)
                        let shape = Path(roundedRect: rect, cornerRadius: 6.5, style: .continuous)
                        let level = cell.intensity(for: activeLens, dailyGoal: dayGoal)
                        let isSelected = (cell.key == activeKey)

                        if level > 0.02 {
                            ctx.fill(shape, with: .color(activeTint.opacity(0.20 + 0.76 * level)))
                        } else {
                            ctx.fill(shape, with: .color(t.insetSurface.opacity(isDark ? 0.82 : 0.92)))
                        }

                        // Subtle gold corner indicator when fasted or 5/5 full prayers
                        if (cell.isFasted || cell.fardhuCount == 5) && activeLens == .all {
                            let dot = CGRect(x: rect.maxX - 6.5, y: rect.minY + 3.0, width: 3.5, height: 3.5)
                            ctx.fill(
                                Path(ellipseIn: dot),
                                with: .color(level > 0.62 ? t.primaryButtonLabel.opacity(0.9) : t.softGold)
                            )
                        }

                        if isSelected {
                            ctx.stroke(shape, with: .color(t.primaryInk), lineWidth: 1.45)
                        } else if cell.isToday {
                            ctx.stroke(shape, with: .color(t.accent.opacity(0.55)), lineWidth: 0.9)
                        }

                        let textCol: Color = level > 0.58
                            ? t.primaryButtonLabel
                            : (isSelected ? t.primaryInk : t.secondaryInk.opacity(0.85))
                        let numText = ctx.resolve(
                            Text("\(cell.dayOfMonth)")
                                .font(.system(size: 9.2, weight: (isSelected || cell.isToday) ? .bold : .medium).monospacedDigit())
                                .foregroundStyle(textCol)
                        )
                        ctx.draw(numText, at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
                    }
                }

                HabitCanvasScrubOverlay { pt, _ in
                    let c = min(cols - 1, max(0, Int(pt.x / max(1, cellW + gapX))))
                    let r = min(rows - 1, max(0, Int(pt.y / max(1, cellH + gapY))))
                    let idx = min(cells.count - 1, max(0, r * cols + c))
                    guard idx < cells.count else { return }
                    let nextKey = cells[idx].key
                    if nextKey != inspectedDayKey {
                        QuranHaptics.selection()
                        inspectedDayKey = nextKey
                    }
                }
            }
        }
        .frame(height: 92)
    }

    private func ninetyOneDayMatrixCanvas(
        cells: [DayRecordCell],
        monthHeaders: [(colIndex: Int, title: String)],
        activeKey: String,
        dayGoal: Int,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isDark: Bool
    ) -> some View {
        let cols = 13
        let rows = 7
        let activeTint: Color = (activeLens == .fasting) ? t.softGold : t.accent
        let weekdayAxis: [(row: Int, label: String)] = {
            switch lang {
            case .indonesian: return [(0, "S"), (2, "R"), (4, "J"), (6, "M")]
            default: return [(0, "M"), (2, "W"), (4, "F"), (6, "S")]
            }
        }()

        return GeometryReader { geo in
            let leftAxisW: CGFloat = 14
            let topHeaderH: CGFloat = 14
            let gridW = max(120, geo.size.width - leftAxisW)
            let gridH = max(64, geo.size.height - topHeaderH)
            let gap: CGFloat = 3.5
            let cellW = max(7, (gridW - gap * CGFloat(cols - 1)) / CGFloat(cols))
            let cellH = max(7, (gridH - gap * CGFloat(rows - 1)) / CGFloat(rows))

            ZStack {
                Canvas { ctx, _ in
                    // Month boundary headers
                    var lastDrawnMaxX: CGFloat = -20
                    for mh in monthHeaders {
                        let mx = leftAxisW + CGFloat(mh.colIndex) * (cellW + gap)
                        guard mx >= lastDrawnMaxX + 18 else { continue }
                        let resolved = ctx.resolve(
                            Text(mh.title)
                                .font(.system(size: 9.2, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                        )
                        ctx.draw(resolved, at: CGPoint(x: mx, y: 0), anchor: .topLeading)
                        lastDrawnMaxX = mx + 22
                    }

                    // Weekday left axis
                    for item in weekdayAxis {
                        let ry = topHeaderH + CGFloat(item.row) * (cellH + gap) + cellH * 0.5
                        let resolved = ctx.resolve(
                            Text(item.label)
                                .font(.system(size: 8.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk.opacity(0.75))
                        )
                        ctx.draw(resolved, at: CGPoint(x: 0, y: ry), anchor: .leading)
                    }

                    // 13 x 7 cells
                    for idx in 0..<min(91, cells.count) {
                        let cell = cells[idx]
                        if cell.isFuturePlaceholder { continue }
                        let c = idx / 7
                        let r = idx % 7
                        let x = leftAxisW + CGFloat(c) * (cellW + gap)
                        let y = topHeaderH + CGFloat(r) * (cellH + gap)
                        let rect = CGRect(x: x, y: y, width: cellW, height: cellH)
                        let shape = Path(roundedRect: rect, cornerRadius: 3.2, style: .continuous)
                        let level = cell.intensity(for: activeLens, dailyGoal: dayGoal)
                        let isSelected = (cell.key == activeKey)

                        if level > 0.02 {
                            ctx.fill(shape, with: .color(activeTint.opacity(0.22 + 0.78 * level)))
                        } else {
                            ctx.fill(shape, with: .color(t.insetSurface.opacity(isDark ? 0.80 : 0.92)))
                        }

                        if isSelected {
                            ctx.stroke(shape, with: .color(t.primaryInk), lineWidth: 1.35)
                        } else if cell.isToday {
                            ctx.stroke(shape, with: .color(t.accent.opacity(0.60)), lineWidth: 0.85)
                        }
                    }
                }

                HabitCanvasScrubOverlay { pt, _ in
                    let localX = pt.x - leftAxisW
                    let localY = pt.y - topHeaderH
                    guard localX >= -6, localY >= -6 else { return }
                    let c = min(cols - 1, max(0, Int(localX / max(1, cellW + gap))))
                    let r = min(rows - 1, max(0, Int(localY / max(1, cellH + gap))))
                    let idx = c * 7 + r
                    guard idx >= 0 && idx < cells.count, !cells[idx].isFuturePlaceholder else { return }
                    let nextKey = cells[idx].key
                    if nextKey != inspectedDayKey {
                        QuranHaptics.selection()
                        inspectedDayKey = nextKey
                    }
                }
            }
        }
        .frame(height: 112)
    }

    @ViewBuilder
    private func dayXRayReadout(
        cell: DayRecordCell,
        prayerRows: [PrayerTimeRowAnalytics],
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isDark: Bool
    ) -> some View {
        let hijriStr = store.hijriDateString(date: cell.date)
        let surahTag: String? = cell.lastSurahNumber.flatMap { sNum in
            repository.surah(sNum)?.displayTitle(for: lang, translationOnly: store.isTranslationOnlyActive)
        }
        let detailText: String = {
            var parts: [String] = []
            if cell.pagesRead > 0 {
                let pgStr = L.m(
                    lang,
                    en: "\(cell.pagesRead) pg",
                    id: "\(cell.pagesRead) hal",
                    nl: "\(cell.pagesRead) p.",
                    fr: "\(cell.pagesRead) p.",
                    de: "\(cell.pagesRead) S.",
                    zh: "\(cell.pagesRead)页",
                    ja: "\(cell.pagesRead)頁"
                )
                if let surahTag {
                    parts.append("\(pgStr) (\(surahTag))")
                } else {
                    parts.append(pgStr)
                }
            }
            if cell.fardhuCount > 0 {
                parts.append(
                    L.m(
                        lang,
                        en: "Prayers \(cell.fardhuCount)/5",
                        id: "Sholat \(cell.fardhuCount)/5",
                        nl: "Gebed \(cell.fardhuCount)/5",
                        fr: "Prière \(cell.fardhuCount)/5",
                        de: "Gebet \(cell.fardhuCount)/5",
                        zh: "礼拜 \(cell.fardhuCount)/5",
                        ja: "礼拝 \(cell.fardhuCount)/5"
                    )
                )
            }
            if cell.isFasted {
                parts.append(L.m(lang, en: "Fasted", id: "Puasa", nl: "Gevast", fr: "Jeûné", de: "Gefastet", zh: "斋戒", ja: "断食"))
            }
            if cell.charityDone {
                parts.append(L.m(lang, en: "Charity", id: "Sedekah", nl: "Sadaqah", fr: "Sadaqa", de: "Sadaqa", zh: "施舍", ja: "喜捨"))
            }
            if let mood = cell.mood {
                parts.append(mood.title(for: lang))
            }
            if parts.isEmpty {
                return L.m(
                    lang,
                    en: "No worship entries logged on this date",
                    id: "Belum ada aktivitas tercatat pada tanggal ini",
                    nl: "Geen activiteit geregistreerd op deze dag",
                    fr: "Aucune activité enregistrée à cette date",
                    de: "Kein Eintrag an diesem Datum",
                    zh: "当日暂无记录",
                    ja: "この日の記録はありません"
                )
            }
            return parts.joined(separator: " · ")
        }()

        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 8) {
                Text("\(formattedInspectDate(cell.date, lang: lang)) · \(hijriStr)")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                Spacer(minLength: 6)

                // 5-Waktu visual micro-signature for the inspected day (Subuh..Isya)
                HStack(spacing: 3.5) {
                    ForEach(prayerRows) { pRow in
                        let done = cell.completedFardhuIDs.contains(pRow.id)
                        Text(pRow.initialLetter)
                            .font(.system(size: 8.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(done ? t.primaryButtonLabel : t.secondaryInk.opacity(0.60))
                            .frame(width: 15, height: 15)
                            .background(
                                done ? t.accent : t.insetSurface,
                                in: RoundedRectangle(cornerRadius: 4.2, style: .continuous)
                            )
                    }
                }
            }

            Text(detailText)
                .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
    }

    // MARK: - Module 2: Tilawah Pace Spark-Bars & 30-Juz Mushaf Territory Map

    @ViewBuilder
    private func readingTelemetrySection(
        snap: HabitPeriodSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isDark: Bool
    ) -> some View {
        let dayGoal = max(1, store.dailyPageGoal)
        let avgPerDay = Double(snap.pagesReadCount) / Double(max(1, snap.totalWindowDays))
        let avgFormatted = String(format: avgPerDay >= 10 ? "%.0f" : "%.1f", avgPerDay)
        let activeBucket = snap.readingBuckets.first(where: { $0.id == scrubbedReadingBucketID })
        let inspectedJuz = inspectedJuzNumber.flatMap { j in snap.juzSlices.first(where: { $0.juz == j }) }
        let totalAllTimePages = store.readPagesAllTime.union(store.readPagesToday).count

        VStack(alignment: .leading, spacing: 13) {
            // Section Title + Khatam Target Sheet Link (Single clean entry point — zero duplicate +/- stepper!)
            HStack(alignment: .center) {
                Text(
                    L.m(
                        lang,
                        en: "Qur'an Reading & Mushaf Map",
                        id: "Ritme Tilawah & Peta Mushaf",
                        nl: "Koranlezing & Mushaf-kaart",
                        fr: "Rythme de lecture & Carte du Mushaf",
                        de: "Leserhythmus & Mushaf-Karte",
                        zh: "诵读节奏与经卷版图",
                        ja: "読誦リズムとムスハフ地図"
                    )
                )
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(t.secondaryInk)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    store.showKhatamSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Text("\(L.khatamWord(lang)) \(store.khatamPercentText)")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        Image(systemName: "chevron.right")
                            .font(.system(size: 8.5, weight: .bold))
                    }
                    .foregroundStyle(t.accent)
                    .padding(.horizontal, 9.5)
                    .frame(height: 24)
                    .background(t.accent.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            // Primary Reading Volume + Delta / Target Met Summary
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("\(snap.pagesReadCount)")
                            .font(.system(size: 25, weight: .bold).monospacedDigit())
                            .tracking(-0.6)
                            .foregroundStyle(t.primaryInk)
                            .contentTransition(.numericText())

                        Text(L.pagesFull(lang).lowercased())
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(t.secondaryInk)

                        if let delta = snap.previousPeriodPagesDelta, delta != 0 {
                            let sign = delta > 0 ? "+" : ""
                            Text("\(sign)\(delta)")
                                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                .foregroundStyle(delta > 0 ? t.accent : t.secondaryInk)
                                .padding(.horizontal, 6.5)
                                .frame(height: 19)
                                .background((delta > 0 ? t.accent : t.secondaryInk).opacity(0.12), in: Capsule())
                        }
                    }

                    if let bucket = activeBucket {
                        let sTitle = bucket.dominantSurahNumber.flatMap { repository.surah($0)?.name }
                        let suffix = sTitle.map { " · \($0)" } ?? ""
                        Text("\(bucket.detailDateLabel) · \(bucket.pages) \(L.pageShort(lang))\(suffix)")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .lineLimit(1)
                    } else {
                        Text(
                            L.m(
                                lang,
                                en: "Avg \(avgFormatted) pg/day · Goal \(dayGoal) pg",
                                id: "Rata-rata \(avgFormatted) hal/hr · Target \(dayGoal) hal",
                                nl: "Gem. \(avgFormatted) p/dag · Doel \(dayGoal) p",
                                fr: "Moy. \(avgFormatted) p/j · Objectif \(dayGoal) p",
                                de: "Ø \(avgFormatted) S/Tag · Ziel \(dayGoal) S",
                                zh: "日均 \(avgFormatted) 页 · 目标 \(dayGoal) 页",
                                ja: "平均 \(avgFormatted)頁/日 · 目標 \(dayGoal)頁"
                            )
                        )
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(snap.goalMetDaysCount)x")
                        .font(.system(size: 17, weight: .bold).monospacedDigit())
                        .foregroundStyle(snap.goalMetDaysCount > 0 ? t.accent : t.primaryInk)
                    Text(L.m(lang, en: "goal reached", id: "target tercapai", nl: "doel gehaald", fr: "objectif atteint", de: "Ziel erreicht", zh: "达标天数", ja: "目標達成"))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                }
            }

            // Interactive Pages-Over-Time Bar/Stem Chart with Dashed Daily Goal Line
            readingPaceBarCanvas(buckets: snap.readingBuckets, tokens: t, isDark: isDark)

            Divider().overlay(t.hairline.opacity(0.8))

            // Creative 30-Juz Mushaf Territory Strip (Shows exact reading footprint across Juz 1..30!)
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .center, spacing: 6) {
                    if let jSlice = inspectedJuz {
                        Text("Juz \(jSlice.juz) · \(jSlice.startSurahName) · \(jSlice.allTimeReadCount)/\(jSlice.totalPages) \(L.pageShort(lang))")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)

                        Spacer(minLength: 4)

                        Button {
                            QuranHaptics.soft()
                            store.openSurah(jSlice.startSurahNumber, ayah: jSlice.startAyahNumber, page: jSlice.startPage)
                        } label: {
                            HStack(spacing: 3) {
                                Text("\(L.pageShort(lang)) \(jSlice.startPage)")
                                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 8.5, weight: .bold))
                            }
                            .foregroundStyle(t.accent)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text(
                            L.m(
                                lang,
                                en: "30-Juz Footprint (scrub to inspect)",
                                id: "Jejak 30 Juz (geser untuk detail)",
                                nl: "30-Juz dekking (veeg voor detail)",
                                fr: "Empreinte 30 Juz (glisser pour voir)",
                                de: "30-Juz-Abdeckung (streichen für Detail)",
                                zh: "三十卷进度版图（滑动查看）",
                                ja: "全30ジュズ読破マップ（なぞって確認）"
                            )
                        )
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk)

                        Spacer(minLength: 4)

                        Text("\(totalAllTimePages)/604 \(L.pageShort(lang))")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                    }
                }

                mushafJuzFootprintCanvas(slices: snap.juzSlices, tokens: t, isDark: isDark)
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20, clipsContent: false)
    }

    private func readingPaceBarCanvas(
        buckets: [ReadingChartBucket],
        tokens t: QuranThemeTokens,
        isDark: Bool
    ) -> some View {
        let count = max(1, buckets.count)
        let targetVal = max(1, buckets.first?.targetPages ?? store.dailyPageGoal)
        let peakPages = max(targetVal, buckets.map(\.pages).max() ?? targetVal, 2)
        let yMax = Double(peakPages) * 1.15

        return GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let axisH: CGFloat = 15
            let plotH = max(40, h - axisH - 4)
            let gap: CGFloat = count <= 7 ? 8.0 : (count <= 13 ? 5.0 : 2.6)
            let barW = max(3.0, (w - gap * CGFloat(count - 1)) / CGFloat(count))
            let targetY = plotH - CGFloat(Double(targetVal) / yMax) * plotH

            ZStack {
                Canvas { ctx, _ in
                    // Dashed Target Horizon Line
                    var dashPath = Path()
                    dashPath.move(to: CGPoint(x: 0, y: targetY))
                    dashPath.addLine(to: CGPoint(x: w, y: targetY))
                    ctx.stroke(
                        dashPath,
                        with: .color(t.softGold.opacity(isDark ? 0.55 : 0.65)),
                        style: StrokeStyle(lineWidth: 0.9, dash: [3.5, 3.0])
                    )

                    for (idx, b) in buckets.enumerated() {
                        let x = CGFloat(idx) * (barW + gap)
                        let isScrubbed = (b.id == scrubbedReadingBucketID)
                        let corner = min(5.0, barW * 0.45)

                        if isScrubbed {
                            var cursorLine = Path()
                            cursorLine.move(to: CGPoint(x: x + barW * 0.5, y: 0))
                            cursorLine.addLine(to: CGPoint(x: x + barW * 0.5, y: plotH))
                            ctx.stroke(cursorLine, with: .color(t.primaryInk.opacity(0.28)), lineWidth: 1.0)
                        }

                        if b.pages > 0 {
                            let barH = max(4.5, CGFloat(Double(b.pages) / yMax) * plotH)
                            let rect = CGRect(x: x, y: plotH - barH, width: barW, height: barH)
                            let metGoal = b.pages >= b.targetPages
                            let fillCol: Color = isScrubbed
                                ? t.primaryInk
                                : (metGoal ? t.accent : t.accent.opacity(isDark ? 0.46 : 0.40))
                            ctx.fill(Path(roundedRect: rect, cornerRadius: corner, style: .continuous), with: .color(fillCol))
                        } else {
                            let tickRect = CGRect(x: x, y: plotH - 2.2, width: barW, height: 2.2)
                            ctx.fill(
                                Path(roundedRect: tickRect, cornerRadius: 1.1),
                                with: .color(isScrubbed ? t.primaryInk : t.insetSurface)
                            )
                        }

                        // Sparse clean X-axis ticks (all 7 for 7D; every 5th + ends for 30D; every 3rd for 13W)
                        let shouldDrawLabel: Bool = {
                            if count <= 7 { return true }
                            if count <= 13 { return idx == 0 || idx == 4 || idx == 8 || idx == count - 1 }
                            return idx == 0 || idx == 9 || idx == 19 || idx == count - 1
                        }()
                        if shouldDrawLabel {
                            let anchor: UnitPoint = (idx == 0 && count > 7) ? .leading : ((idx == count - 1 && count > 7) ? .trailing : .center)
                            let anchorX: CGFloat = (idx == 0 && count > 7) ? x : ((idx == count - 1 && count > 7) ? x + barW : x + barW * 0.5)
                            let lbl = ctx.resolve(
                                Text(b.label)
                                    .font(.system(size: 9, weight: .medium).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk.opacity(0.8))
                            )
                            ctx.draw(lbl, at: CGPoint(x: anchorX, y: plotH + 4 + axisH * 0.5), anchor: anchor)
                        }
                    }
                }

                HabitCanvasScrubOverlay(
                    onLocation: { pt, isTap in
                        let idx = min(count - 1, max(0, Int(pt.x / max(1, barW + gap))))
                        let bid = buckets[idx].id
                        if isTap && scrubbedReadingBucketID == bid {
                            QuranHaptics.selection()
                            scrubbedReadingBucketID = nil
                        } else if scrubbedReadingBucketID != bid {
                            QuranHaptics.selection()
                            scrubbedReadingBucketID = bid
                        }
                    },
                    onScrubEnded: nil
                )
            }
        }
        .frame(height: 82)
    }

    private func mushafJuzFootprintCanvas(
        slices: [JuzCoverageSlice],
        tokens t: QuranThemeTokens,
        isDark: Bool
    ) -> some View {
        let count = 30

        return GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let labelH: CGFloat = 13
            let barH = max(18, h - labelH - 3)
            let gap: CGFloat = 2.4
            let colW = max(4.0, (w - gap * CGFloat(count - 1)) / CGFloat(count))

            ZStack {
                Canvas { ctx, _ in
                    for (idx, slice) in slices.prefix(30).enumerated() {
                        let x = CGFloat(idx) * (colW + gap)
                        let bgRect = CGRect(x: x, y: 0, width: colW, height: barH)
                        let isSelected = (inspectedJuzNumber == slice.juz)
                        let cr = min(3.2, colW * 0.45)
                        let bgPath = Path(roundedRect: bgRect, cornerRadius: cr, style: .continuous)

                        ctx.fill(bgPath, with: .color(t.insetSurface.opacity(isDark ? 0.85 : 0.94)))

                        if slice.allTimeRatio > 0.01 {
                            let allH = max(3.0, barH * slice.allTimeRatio)
                            let allRect = CGRect(x: x, y: barH - allH, width: colW, height: allH)
                            ctx.fill(
                                Path(roundedRect: allRect, cornerRadius: cr, style: .continuous),
                                with: .color(t.accent.opacity(isDark ? 0.42 : 0.34))
                            )
                        }

                        if slice.periodRatio > 0.01 {
                            let perH = max(3.0, barH * slice.periodRatio)
                            let perRect = CGRect(x: x, y: barH - perH, width: colW, height: perH)
                            ctx.fill(
                                Path(roundedRect: perRect, cornerRadius: cr, style: .continuous),
                                with: .color(t.accent)
                            )
                        }

                        if isSelected {
                            ctx.stroke(bgPath, with: .color(t.primaryInk), lineWidth: 1.25)
                        }

                        if slice.juz == 1 || slice.juz == 10 || slice.juz == 20 || slice.juz == 30 {
                            let anchor: UnitPoint = slice.juz == 1 ? .leading : (slice.juz == 30 ? .trailing : .center)
                            let ax: CGFloat = slice.juz == 1 ? x : (slice.juz == 30 ? x + colW : x + colW * 0.5)
                            let lbl = ctx.resolve(
                                Text("J\(slice.juz)")
                                    .font(.system(size: 8.8, weight: isSelected ? .bold : .medium).monospacedDigit())
                                    .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk.opacity(0.75))
                            )
                            ctx.draw(lbl, at: CGPoint(x: ax, y: barH + 3 + labelH * 0.5), anchor: anchor)
                        }
                    }
                }

                HabitCanvasScrubOverlay { pt, isTap in
                    let idx = min(count - 1, max(0, Int(pt.x / max(1, colW + gap))))
                    let nextJuz = idx + 1
                    if isTap && inspectedJuzNumber == nextJuz {
                        QuranHaptics.selection()
                        inspectedJuzNumber = nil
                    } else if inspectedJuzNumber != nextJuz {
                        QuranHaptics.selection()
                        inspectedJuzNumber = nextJuz
                    }
                }
            }
        }
        .frame(height: 41)
    }

    // MARK: - Module 3: 5-Waktu Prayer Cadence Matrix (Subuh · Dzuhur · Ashar · Maghrib · Isya)

    @ViewBuilder
    private func prayerMatrixSection(
        snap: HabitPeriodSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isDark: Bool
    ) -> some View {
        let focusedRow = snap.prayerRows.first(where: { $0.id == focusedPrayerID })

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Text(
                    L.m(
                        lang,
                        en: "Five Daily Prayers",
                        id: "Matriks Sholat Lima Waktu",
                        nl: "Vijf dagelijkse gebeden",
                        fr: "Matrice des cinq prières",
                        de: "Fünf tägliche Gebete",
                        zh: "五番主命拜矩阵",
                        ja: "一日五回の礼拝マトリクス"
                    )
                )
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(t.secondaryInk)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    store.openPrayerTimesPage()
                } label: {
                    HStack(spacing: 4) {
                        Text(
                            L.m(
                                lang,
                                en: "\(snap.fullFivePrayerDays) full 5/5 days",
                                id: "\(snap.fullFivePrayerDays) hari penuh 5/5",
                                nl: "\(snap.fullFivePrayerDays) dagen 5/5",
                                fr: "\(snap.fullFivePrayerDays) jours 5/5",
                                de: "\(snap.fullFivePrayerDays) Tage 5/5",
                                zh: "\(snap.fullFivePrayerDays) 天满 5/5",
                                ja: "5/5達成 \(snap.fullFivePrayerDays)日"
                            )
                        )
                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        Image(systemName: "chevron.right")
                            .font(.system(size: 8.5, weight: .bold))
                    }
                    .foregroundStyle(snap.fullFivePrayerDays > 0 ? t.accent : t.secondaryInk)
                }
                .buttonStyle(.plain)
            }

            // 5 Interactive Prayer Cadence Rows
            VStack(spacing: 6) {
                ForEach(snap.prayerRows) { row in
                    let isFocused = (focusedPrayerID == row.id)
                    let pct = min(100, Int((Double(row.completedCount) / Double(max(1, row.totalDays)) * 100.0).rounded()))

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            focusedPrayerID = (focusedPrayerID == row.id) ? nil : row.id
                        }
                    } label: {
                        HStack(spacing: 9) {
                            Text(row.label)
                                .font(.system(size: 12, weight: isFocused ? .bold : .medium))
                                .foregroundStyle(isFocused ? t.accent : t.primaryInk)
                                .frame(width: 58, alignment: .leading)
                                .lineLimit(1)

                            prayerCadenceRowCanvas(
                                values: row.columnValues,
                                isFocused: isFocused,
                                isDimmed: focusedPrayerID != nil && !isFocused,
                                tokens: t,
                                isDark: isDark
                            )
                            .frame(height: 17)

                            Text(isFocused ? "\(row.completedCount)/\(row.totalDays)" : "\(pct)%")
                                .font(.system(size: 11, weight: isFocused ? .bold : .semibold).monospacedDigit())
                                .foregroundStyle(isFocused ? t.accent : (pct >= 80 ? t.primaryInk : t.secondaryInk))
                                .frame(width: 42, alignment: .trailing)
                                .lineLimit(1)
                        }
                        .padding(.vertical, 2)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider().overlay(t.hairline.opacity(0.8))

            // Honest Analytical Summary Strip (Responds to Tapped Prayer Row!)
            if let fRow = focusedRow {
                HStack {
                    Text("\(fRow.label) · \(fRow.completedCount)/\(fRow.totalDays) \(L.daysUnit(lang).lowercased())")
                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)

                    Spacer()

                    Text(
                        L.m(
                            lang,
                            en: "Current streak \(fRow.currentStreak)d",
                            id: "Beruntun \(fRow.currentStreak) hari",
                            nl: "Reeks \(fRow.currentStreak)d",
                            fr: "Série \(fRow.currentStreak)j",
                            de: "Serie \(fRow.currentStreak)T",
                            zh: "连续 \(fRow.currentStreak) 天",
                            ja: "連続 \(fRow.currentStreak)日"
                        )
                    )
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(fRow.currentStreak > 0 ? t.accent : t.secondaryInk)
                }
            } else {
                HStack(spacing: 6) {
                    Text(
                        L.m(
                            lang,
                            en: "\(snap.obligatoryPrayersLogged) fardhu logged",
                            id: "\(snap.obligatoryPrayersLogged) waktu wajib tercatat",
                            nl: "\(snap.obligatoryPrayersLogged) fardhu gelogd",
                            fr: "\(snap.obligatoryPrayersLogged) prières notées",
                            de: "\(snap.obligatoryPrayersLogged) Pflichtgebete",
                            zh: "累计记录 \(snap.obligatoryPrayersLogged) 次主命拜",
                            ja: "義務礼拝 \(snap.obligatoryPrayersLogged)回記録"
                        )
                    )
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)

                    Spacer(minLength: 4)

                    if snap.sunnahPrayersLogged > 0 {
                        Text("+\(snap.sunnahPrayersLogged) sunnah")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.softGold)
                    } else if let best = snap.strongestPrayerLabel {
                        let tail = snap.attentionPrayerLabel.map { " · ↓ \($0)" } ?? ""
                        Text("↑ \(best)\(tail)")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                    }
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20, clipsContent: false)
    }

    private func prayerCadenceRowCanvas(
        values: [Double],
        isFocused: Bool,
        isDimmed: Bool,
        tokens t: QuranThemeTokens,
        isDark: Bool
    ) -> some View {
        let count = max(1, values.count)

        return Canvas { ctx, size in
            let gap: CGFloat = count <= 7 ? 4.5 : (count <= 13 ? 3.5 : 1.8)
            let segW = max(2.0, (size.width - gap * CGFloat(count - 1)) / CGFloat(count))
            let segH = size.height
            let cr = min(4.0, segW * 0.45)
            let dimFactor: Double = isDimmed ? 0.45 : 1.0

            for (idx, val) in values.enumerated() {
                let x = CGFloat(idx) * (segW + gap)
                let rect = CGRect(x: x, y: 0, width: segW, height: segH)
                let shape = Path(roundedRect: rect, cornerRadius: cr, style: .continuous)

                if val > 0.02 {
                    let baseTint = isFocused ? t.softGold : t.accent
                    let alpha = (0.28 + 0.72 * min(1.0, val)) * dimFactor
                    ctx.fill(shape, with: .color(baseTint.opacity(alpha)))
                } else {
                    ctx.fill(shape, with: .color(t.insetSurface.opacity((isDark ? 0.80 : 0.92) * dimFactor)))
                }
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Module 4: Unified Puasa, Dzikir & Tadabbur Ledger (High Density, Zero Duplicate Forms!)

    @ViewBuilder
    private func worshipAndReflectionLedgerSection(
        snap: HabitPeriodSnapshot,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isDark: Bool
    ) -> some View {
        let adhkarDoneToday = store.adhkarCountsToday.values.filter { $0 > 0 }.count
        let fastBreakdownText: String = {
            var tags: [String] = []
            if snap.fasting.ramadan > 0 {
                tags.append("Ramadhan \(snap.fasting.ramadan)")
            }
            if snap.fasting.mondayThursday > 0 {
                tags.append(
                    L.m(
                        lang,
                        en: "Mon–Thu \(snap.fasting.mondayThursday)",
                        id: "Senin–Kamis \(snap.fasting.mondayThursday)",
                        nl: "Ma–Do \(snap.fasting.mondayThursday)",
                        fr: "Lun–Jeu \(snap.fasting.mondayThursday)",
                        de: "Mo–Do \(snap.fasting.mondayThursday)",
                        zh: "周一/周四 \(snap.fasting.mondayThursday)",
                        ja: "月・木曜 \(snap.fasting.mondayThursday)"
                    )
                )
            }
            if snap.fasting.ayyamulBidh > 0 {
                tags.append("Ayyamul Bidh \(snap.fasting.ayyamulBidh)")
            }
            if snap.fasting.other > 0 {
                tags.append(
                    L.m(
                        lang,
                        en: "Other \(snap.fasting.other)",
                        id: "Sunnah lain \(snap.fasting.other)",
                        nl: "Overig \(snap.fasting.other)",
                        fr: "Autre \(snap.fasting.other)",
                        de: "Sonstige \(snap.fasting.other)",
                        zh: "其他 \(snap.fasting.other)",
                        ja: "その他 \(snap.fasting.other)"
                    )
                )
            }
            if tags.isEmpty {
                return store.hijriDateString(date: Date())
            }
            return tags.joined(separator: " · ")
        }()

        VStack(alignment: .leading, spacing: 13) {
            // 1. Fasting Row (Categorized by Ramadan / Mon-Thu / Ayyamul Bidh + Qadha Progress)
            Button {
                QuranHaptics.selection()
                store.openFastingPage()
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食"))
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)

                        Spacer()

                        if store.qadhaTargetDays > 0 {
                            Text("\(L.qadhaWord(lang)) \(store.qadhaCompletedDays)/\(store.qadhaTargetDays)")
                                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.softGold)
                                .padding(.horizontal, 8)
                                .frame(height: 20)
                                .background(t.softGold.opacity(0.14), in: Capsule())
                        }

                        HStack(spacing: 4) {
                            Text("\(snap.fasting.total) \(L.daysUnit(lang).lowercased())")
                                .font(.system(size: 15, weight: .bold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(t.secondaryInk.opacity(0.6))
                        }
                    }

                    Text(fastBreakdownText)
                        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(snap.fasting.total > 0 ? t.primaryInk.opacity(0.82) : t.secondaryInk)
                        .lineLimit(1)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Divider().overlay(t.hairline.opacity(0.8))

            // 2. Compact 3-Column Tabular Strip: Today's Wirid · Tasbih · Charity Days
            Button {
                QuranHaptics.selection()
                store.openAdhkar()
            } label: {
                HStack(spacing: 0) {
                    ledgerStatColumn(
                        label: L.m(lang, en: "Adhkar Today", id: "Wirid Hari Ini", nl: "Adhkar vandaag", fr: "Adhkar du jour", de: "Adhkar heute", zh: "今日赞词", ja: "今日のズィクル"),
                        value: "\(adhkarDoneToday)",
                        tokens: t,
                        alignment: .leading
                    )

                    Rectangle()
                        .fill(t.hairline.opacity(0.8))
                        .frame(width: 0.75, height: 28)

                    ledgerStatColumn(
                        label: L.tasbihTitle(lang),
                        value: "\(store.tasbihCount)",
                        tokens: t,
                        alignment: .center
                    )

                    Rectangle()
                        .fill(t.hairline.opacity(0.8))
                        .frame(width: 0.75, height: 28)

                    ledgerStatColumn(
                        label: L.m(lang, en: "Charity Days", id: "Hari Sedekah", nl: "Sadaqah-dagen", fr: "Jours Sadaqa", de: "Sadaqa-Tage", zh: "施舍天数", ja: "喜捨日数"),
                        value: "\(snap.charityDaysCount)",
                        tokens: t,
                        alignment: .trailing
                    )
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Divider().overlay(t.hairline.opacity(0.8))

            // 3. Tadabbur Notes/Highlights + Proportional Mood Distribution Spectrum (Zero Duplicate Input Form!)
            VStack(alignment: .leading, spacing: 9) {
                Button {
                    QuranHaptics.selection()
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                        store.selectedTab = .bookmarks
                    }
                } label: {
                    HStack {
                        Text(
                            L.m(
                                lang,
                                en: "Reflections & Highlights",
                                id: "Catatan & Sorotan Ayat",
                                nl: "Reflecties & markeringen",
                                fr: "Notes & surlignages",
                                de: "Notizen & Markierungen",
                                zh: "读经札记与高亮",
                                ja: "省察ノートとハイライト"
                            )
                        )
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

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
                                    zh: "\(snap.journalNotesCount) 札记 · \(snap.highlightsCount) 高亮",
                                    ja: "ノート\(snap.journalNotesCount) · ハイライト\(snap.highlightsCount)"
                                )
                            )
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(t.secondaryInk.opacity(0.6))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if !snap.topMoods.isEmpty && snap.totalMoodDays > 0 {
                    // Proportional Stacked Mood Spectrum Bar
                    GeometryReader { geo in
                        let totalW = geo.size.width
                        let gapCount = max(0, snap.topMoods.count - 1)
                        let usableW = max(20, totalW - CGFloat(gapCount) * 2.5)

                        HStack(spacing: 2.5) {
                            ForEach(snap.topMoods, id: \.mood.id) { item in
                                let frac = CGFloat(item.count) / CGFloat(max(1, snap.totalMoodDays))
                                let isMoodFocused = (focusedMood == item.mood)
                                let dimmed = (focusedMood != nil && !isMoodFocused)
                                Capsule(style: .continuous)
                                    .fill(item.mood.resolvedTint(isDark: isDark).opacity(dimmed ? 0.32 : 0.92))
                                    .frame(width: max(8, usableW * frac), height: isMoodFocused ? 9 : 7)
                            }
                        }
                        .frame(maxHeight: .infinity, alignment: .center)
                    }
                    .frame(height: 10)

                    // Interactive Mood Distribution Chips (Tap to inspect exact share%)
                    HStack(spacing: 6) {
                        ForEach(snap.topMoods.prefix(4), id: \.mood.id) { item in
                            let isMoodFocused = (focusedMood == item.mood)
                            let pct = Int((Double(item.count) / Double(max(1, snap.totalMoodDays)) * 100.0).rounded())
                            let mTint = item.mood.resolvedTint(isDark: isDark)

                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    focusedMood = (focusedMood == item.mood) ? nil : item.mood
                                }
                            } label: {
                                HStack(spacing: 4.5) {
                                    Circle()
                                        .fill(mTint)
                                        .frame(width: 6, height: 6)
                                    Text(isMoodFocused ? "\(item.mood.title(for: lang)) \(pct)% (\(item.count))" : "\(item.mood.title(for: lang)) \(item.count)")
                                        .font(.system(size: 11, weight: isMoodFocused ? .semibold : .medium).monospacedDigit())
                                        .foregroundStyle(isMoodFocused ? t.primaryInk : t.secondaryInk)
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, 8.5)
                                .frame(height: 23)
                                .background(
                                    isMoodFocused ? mTint.opacity(isDark ? 0.22 : 0.14) : t.insetSurface.opacity(0.68),
                                    in: Capsule()
                                )
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20, clipsContent: false)
    }

    private func ledgerStatColumn(
        label: String,
        value: String,
        tokens t: QuranThemeTokens,
        alignment: HorizontalAlignment
    ) -> some View {
        VStack(alignment: alignment, spacing: 2.5) {
            Text(value)
                .font(.system(size: 16, weight: .bold).monospacedDigit())
                .foregroundStyle(t.primaryInk)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
    }
}
