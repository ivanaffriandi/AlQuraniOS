import SwiftUI

struct QuranHomeView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
    @EnvironmentObject private var qibla: QuranQiblaService
    @Environment(\.quranTheme) private var theme

    @Namespace private var browseNamespace
    @Namespace private var filterNamespace
    @Namespace private var prayerPillNamespace
    @Namespace private var searchMorphNamespace
    @Namespace private var searchScopeNamespace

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
    @State private var lastScrollBand: Int = 0
    @State private var dailyTafsirTarget: TafsirSheetTarget? = nil

    // Inline Expanding Native Liquid Glass Search State
    @State private var isSearchExpanded: Bool = false
    @State private var searchQuery: String = ""
    @State private var searchScope: InlineSearchScope = .all
    @State private var matchingSurahs: [Surah] = []
    @State private var ayahHits: [QuranSearchHit] = []
    @State private var isSearching: Bool = false
    @State private var searchTask: Task<Void, Never>? = nil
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
        let slots = store.homeWidgetSlots.filter { !$0.cards.isEmpty }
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
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 14) {
                            if inRamadan {
                                ramadanAtmosphericStrip
                            }

                            lastReadHeroCard

                            iosWidgetStackGridSection

                            browseSegmentedBar
                                .padding(.top, 2)

                            if browseMode == .surah {
                                surahFilterStrip
                                surahListSection
                            } else if browseMode == .juz {
                                juzListSection
                            } else {
                                pageListSection
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 62)
                        .padding(.bottom, 18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .containerRelativeFrame(.horizontal)
                    }
                    .onScrollGeometryChange(for: Int.self) { geo in
                        let y = max(0, geo.contentOffset.y + geo.contentInsets.top)
                        let maxOffset = max(1, geo.contentSize.height - geo.containerSize.height)
                        let clamped = min(y, maxOffset)
                        return Int((clamped / 16.0).rounded(.down))
                    } action: { _, nextBand in
                        let delta = nextBand - lastScrollBand
                        guard delta != 0 else { return }
                        lastScrollBand = nextBand

                        if nextBand <= 2 {
                            if isPrayerSlimPill {
                                withAnimation(QuranLiquidSpring.islandMorph) {
                                    isPrayerSlimPill = false
                                }
                            }
                        } else if delta >= 1 && nextBand >= 3 && !isPrayerSlimPill {
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                isPrayerSlimPill = true
                            }
                        } else if delta <= -2 && isPrayerSlimPill {
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                isPrayerSlimPill = false
                            }
                        }
                    }
                    .quranStatusBarScrollBlur()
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
                    .zIndex(20)
            }
            .quranRootTabBarVisibility()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .reader(let readerRoute):
                    SurahReaderView(route: readerRoute)
                        .id(readerRoute.id)
                        .quranEnableNativeSwipeBack()
                        .toolbar(.hidden, for: .navigationBar)
                        .onAppear {
                            quranDismissKeyboard()
                        }
                case .prayerTimes:
                    PrayerTimesPageView()
                        .environmentObject(store)
                        .environmentObject(qibla)
                        .quranEnableNativeSwipeBack()
                        .toolbar(.hidden, for: .navigationBar)
                        .onAppear {
                            quranDismissKeyboard()
                        }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
                currentTimeZone = .current
            }
            .onChange(of: searchQuery) { _, next in
                runDebouncedInlineSearch(next)
            }
            .onChange(of: store.language) { _, _ in
                if !trimmedSearchQuery.isEmpty {
                    runDebouncedInlineSearch(searchQuery)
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
        let orbSize: CGFloat = isPrayerSlimPill ? 36 : 42
        let iconSz: CGFloat = isPrayerSlimPill ? 14 : 15.5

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
                                if !trimmedSearchQuery.isEmpty {
                                    store.recordRecentSearch(trimmedSearchQuery)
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
                    // Normal Header: Dynamic-Island Prayer Pill (Opens Dedicated Prayer Page) + Search Orb + Compass Orb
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

                    // Search Orb (Expands fluidly into the full top Liquid Glass Search Bar!)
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
                    .accessibilityLabel(L.searchTitle(lang))

                    QuranHeaderOrb(
                        glyph: .compassJump,
                        size: orbSize,
                        iconSize: iconSz,
                        accessibilityTitle: L.sheetJump(lang)
                    ) {
                        QuranHaptics.selection()
                        store.showQuickJumpSheet = true
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .trailing)))
                }
            }
        }
        .animation(QuranLiquidSpring.islandMorph, value: isPrayerSlimPill)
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
        }
    }

    // MARK: - Inline Expanding Search Workspace

    private var inlineSearchWorkspace: some View {
        let t = theme.tokens
        let lang = store.language
        let visibleSurahs = (searchScope == .verses) ? [] : matchingSurahs
        let visibleHits = (searchScope == .surah) ? [] : ayahHits

        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                if !trimmedSearchQuery.isEmpty {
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
                }

                if trimmedSearchQuery.isEmpty {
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

                    // Reference Tip Card
                    Button {
                        QuranHaptics.selection()
                        searchQuery = "2:255"
                        isSearchFieldFocused = false
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "arrow.turn.down.right")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .frame(width: 34, height: 34)
                                .background(t.accent.opacity(0.12), in: Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(L.quickRefTitle(lang))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                Text(L.quickRefSub(lang))
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(t.secondaryInk)
                            }
                            Spacer()
                            Text("2:255")
                                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(t.accent.opacity(0.11), in: Capsule())
                        }
                        .padding(14)
                        .quranEditorialSurface(cornerRadius: 18)
                    }
                    .quranElasticCardPress()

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
                    // Live Search Results
                    if !visibleSurahs.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(L.scopeSurah(lang)) (\(visibleSurahs.count))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            ForEach(visibleSurahs.prefix(8)) { s in
                                Button {
                                    QuranHaptics.light()
                                    isSearchFieldFocused = false
                                    store.recordRecentSearch(trimmedSearchQuery)
                                    store.openSurah(s.number)
                                } label: {
                                    HStack(spacing: 12) {
                                        QuranRubElHizbBadge(number: s.number, size: 34)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(s.name)
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(t.primaryInk)
                                            Text(s.shortMetaLine(for: lang))
                                                .font(.system(size: 11.5))
                                                .foregroundStyle(t.secondaryInk)
                                        }
                                        Spacer()
                                        Text(s.arabicName)
                                            .font(store.arabicFontChoice.swiftUIFont(size: 20))
                                            .foregroundStyle(t.accent)
                                            .environment(\.layoutDirection, .rightToLeft)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 11)
                                    .quranEditorialSurface(cornerRadius: 16)
                                }
                                .quranElasticCardPress()
                            }
                        }
                    }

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

                    if !isSearching && visibleSurahs.isEmpty && visibleHits.isEmpty {
                        VStack(spacing: 8) {
                            QuranRoundedIcon(glyph: .searchLens, size: 24, strokeWidth: 1.5)
                                .foregroundStyle(t.secondaryInk.opacity(0.6))
                            Text(L.noResults(lang, trimmedSearchQuery))
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(L.noResultsHint(lang))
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
            .padding(.top, 64)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerRelativeFrame(.horizontal)
        }
        .scrollDismissesKeyboard(.interactively)
        .quranStatusBarScrollBlur()
    }

    private func highlightedSearchSnippet(_ source: String, query: String, tokens t: QuranThemeTokens) -> AttributedString {
        var attr = AttributedString(source)
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard needle.count >= 2 else { return attr }
        var searchStart = source.startIndex
        while searchStart < source.endIndex,
              let range = source.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive], range: searchStart..<source.endIndex),
              let attrRange = Range(range, in: attr) {
            attr[attrRange].foregroundColor = t.accent
            attr[attrRange].backgroundColor = t.accent.opacity(0.13)
            attr[attrRange].inlinePresentationIntent = .stronglyEmphasized
            searchStart = range.upperBound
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
            return
        }
        isSearching = true
        let currentLang = store.language
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 100_000_000)
            guard !Task.isCancelled else { return }
            let surahResults = repository.matchingSurahs(query: trimmed)
            let hitResults = await repository.searchAsync(query: trimmed, language: currentLang, limit: 80)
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
        let isEN = (lang == .english)
        let gold = Color(red: 0.90, green: 0.74, blue: 0.38)

        return Button {
            QuranHaptics.selection()
            store.showFastingSheet = true
        } label: {
            ZStack {
                TimelineView(.animation) { timeline in
                    let phase = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, size in
                        for i in 0..<10 {
                            let seed = Double(i) * 1.9
                            let x = size.width * (0.08 + 0.84 * abs(sin(seed * 1.7))) + CGFloat(sin(phase * 0.8 + seed) * 6)
                            let y = size.height * (0.2 + 0.6 * abs(cos(seed * 2.3)))
                            let alpha = 0.18 + 0.35 * (0.5 + 0.5 * sin(phase * 1.8 + seed))
                            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2.5, height: 2.5)), with: .color(gold.opacity(alpha)))
                        }
                    }
                }
                .allowsHitTesting(false)

                HStack(spacing: 10) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(gold)

                    Text("رمضان")
                        .font(ArabicFontChoice.amiriQuran.swiftUIFont(size: 19))
                        .foregroundStyle(t.primaryInk)

                    Text("·")
                        .foregroundStyle(t.secondaryInk.opacity(0.5))

                    Text(isEN ? "Ramadan Day \(store.hijriDayNumber())" : "Ramadhan Hari ke-\(store.hijriDayNumber())")
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)

                    Spacer()

                    Text(isEN ? "30-Juz & Imsak" : "30 Juz & Imsak")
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

    // MARK: - Editorial Last Read Hero Card

    private var lastReadHeroCard: some View {
        let t = theme.tokens
        let lang = store.language
        let last = store.lastRead
        let surah = repository.surah(last?.surahNumber ?? 1)
        let targetAyahNum = last?.ayahNumber ?? 1
        let targetAyahObj = repository.ayah(surah: surah?.number ?? 1, ayah: targetAyahNum)
        let targetPage = last?.page ?? 1
        let targetJuz = last?.juz ?? 1
        let totalAyahs = max(1, surah?.ayahCount ?? 7)
        let surahProgress = last == nil ? 0.0 : min(1.0, Double(targetAyahNum) / Double(totalAyahs))
        let isPlayingThisSpot = (audio.isPlaying && audio.currentSurahNumber == (surah?.number ?? 1))

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 6) {
                Circle()
                    .fill(last == nil ? t.accent : t.softGold)
                    .frame(width: 6, height: 6)

                Text(last == nil ? L.beginReadingTitle(lang) : L.lastRead(lang))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)

                if let last {
                    Text("· \(store.relativeTimeShort(from: last.updatedAt))")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.75))
                }

                Spacer(minLength: 4)

                if last != nil {
                    Text("Juz \(targetJuz) · \(L.pageShort(lang)) \(targetPage)")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.85))
                } else {
                    Text(store.hijriDateString())
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.82))
                        .lineLimit(1)
                }

                if store.recentPositions.count > 1 {
                    Menu {
                        ForEach(store.recentPositions.prefix(6)) { pos in
                            let recentSurah = repository.surah(pos.surahNumber)
                            Button {
                                QuranHaptics.selection()
                                store.openSurah(pos.surahNumber, ayah: pos.ayahNumber, page: pos.page)
                            } label: {
                                Text("\(recentSurah?.name ?? "Surah \(pos.surahNumber)") · \(L.verse(lang)) \(pos.ayahNumber)")
                            }
                        }
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 24, height: 24)
                            .background(t.insetSurface, in: Circle())
                    }
                    .accessibilityLabel(L.recentSpotsLabel(lang))
                }
            }

            VStack(alignment: .leading, spacing: 11) {
                Button {
                    QuranHaptics.soft()
                    store.openLastRead()
                } label: {
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(surah?.name ?? "Al-Fatihah")
                                    .font(.system(size: 23, weight: .bold))
                                    .tracking(-0.45)
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)

                                if last != nil {
                                    Text("\(L.verse(lang)) \(targetAyahNum)")
                                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.accent)
                                        .padding(.horizontal, 8.5)
                                        .frame(height: 21)
                                        .background(t.accent.opacity(0.12), in: Capsule())
                                }
                            }

                            if last != nil, let snippet = targetAyahObj?.translation(for: lang), !snippet.isEmpty {
                                Text(snippet)
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                            } else {
                                Text("\(surah?.meaning(for: lang) ?? "The Opening") · \(totalAyahs) \(L.verses(lang))")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                            }
                        }

                        Spacer(minLength: 8)

                        Text(surah?.arabicName ?? "الفاتحة")
                            .font(store.arabicFontChoice.swiftUIFont(size: 35))
                            .foregroundStyle(t.primaryInk)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)

                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 5) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(t.insetSurface)
                                Capsule()
                                    .fill(t.accent)
                                    .frame(width: max(surahProgress > 0 ? 8 : 0, geo.size.width * surahProgress))
                            }
                        }
                        .frame(height: 3.5)

                        Text(
                            last == nil
                                ? (lang == .english ? "Start from Surah Al-Fatihah" : "Mulai dari Surah Al-Fatihah")
                                : "\(targetAyahNum) / \(totalAyahs) \(L.verses(lang)) · \(store.hijriDateString())"
                        )
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.82))
                        .lineLimit(1)
                    }

                    Button {
                        QuranHaptics.soft()
                        let sNum = surah?.number ?? 1
                        if isPlayingThisSpot {
                            audio.pause()
                        } else {
                            audio.play(surah: sNum, ayah: targetAyahNum)
                        }
                    } label: {
                        QuranRoundedIcon(
                            glyph: isPlayingThisSpot ? .pauseBars : .playTriangle,
                            size: 12,
                            weight: .semibold
                        )
                        .foregroundStyle(isPlayingThisSpot ? t.accent : t.primaryInk)
                        .frame(width: 34, height: 34)
                        .background(isPlayingThisSpot ? t.accent.opacity(0.14) : t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        QuranHaptics.soft()
                        store.openLastRead()
                    } label: {
                        HStack(spacing: 5) {
                            Text(last == nil ? L.openLabel(lang) : L.continueLabel(lang))
                                .font(.system(size: 12.5, weight: .semibold))
                            QuranRoundedIcon(glyph: .chevronRight, size: 10, strokeWidth: 2.1)
                        }
                        .foregroundStyle(t.primaryButtonLabel)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .background(t.primaryButtonFill, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(17)
        .quranEditorialSurface(cornerRadius: 22)
    }

    // MARK: - Native iOS Widget Grid & Vertical Stack-Card System (2-Up Square Stacks & Full-Width Wide Stacks!)

    @ViewBuilder
    private var iosWidgetStackGridSection: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let rows = widgetGridRows

        if rows.isEmpty {
            HStack {
                Text(isEN ? "Widgets hidden" : "Widget disembunyikan")
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
                Spacer()
                Button {
                    QuranHaptics.selection()
                    store.showStackCustomizerSheet = true
                } label: {
                    Text(isEN ? "Edit Widgets" : "Atur Widget")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)
        } else {
            VStack(spacing: 12) {
                ForEach(rows) { row in
                    switch row {
                    case .wide(let slot):
                        IOSWidgetStackSlotView(
                            slot: slot,
                            isSquare: false,
                            onStepCard: { delta in
                                store.stepWidgetSlotCard(slotID: slot.id, delta: delta)
                            },
                            onToggleSize: {
                                toggleSlotSize(id: slot.id)
                            },
                            onEditWidgets: {
                                store.showStackCustomizerSheet = true
                            },
                            onOpenHomeScreenWidgets: {
                                store.showWidgetGuideSheet = true
                            }
                        ) { activeKind in
                            widgetCardBody(kind: activeKind, isSquare: false, tokens: t, lang: lang, isEN: isEN)
                        }

                    case .pair(let leftSlot, let rightSlot):
                        HStack(spacing: 12) {
                            IOSWidgetStackSlotView(
                                slot: leftSlot,
                                isSquare: true,
                                onStepCard: { delta in
                                    store.stepWidgetSlotCard(slotID: leftSlot.id, delta: delta)
                                },
                                onToggleSize: {
                                    toggleSlotSize(id: leftSlot.id)
                                },
                                onEditWidgets: {
                                    store.showStackCustomizerSheet = true
                                },
                                onOpenHomeScreenWidgets: {
                                    store.showWidgetGuideSheet = true
                                }
                            ) { activeKind in
                                widgetCardBody(kind: activeKind, isSquare: true, tokens: t, lang: lang, isEN: isEN)
                            }

                            if let rightSlot {
                                IOSWidgetStackSlotView(
                                    slot: rightSlot,
                                    isSquare: true,
                                    onStepCard: { delta in
                                        store.stepWidgetSlotCard(slotID: rightSlot.id, delta: delta)
                                    },
                                    onToggleSize: {
                                        toggleSlotSize(id: rightSlot.id)
                                    },
                                    onEditWidgets: {
                                        store.showStackCustomizerSheet = true
                                    },
                                    onOpenHomeScreenWidgets: {
                                        store.showWidgetGuideSheet = true
                                    }
                                ) { activeKind in
                                    widgetCardBody(kind: activeKind, isSquare: true, tokens: t, lang: lang, isEN: isEN)
                                }
                            } else {
                                // Clean Add Second Square Widget Tile when an odd square stands alone
                                Button {
                                    QuranHaptics.selection()
                                    store.showStackCustomizerSheet = true
                                } label: {
                                    VStack(spacing: 7) {
                                        Image(systemName: "plus")
                                            .font(.system(size: 18, weight: .medium))
                                            .foregroundStyle(t.accent)
                                            .frame(width: 34, height: 34)
                                            .background(t.accent.opacity(0.12), in: Circle())
                                        Text(isEN ? "Add Widget" : "Tambah Widget")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 152)
                                    .quranEditorialSurface(cornerRadius: 22)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }

    private func toggleSlotSize(id: UUID) {
        guard let idx = store.homeWidgetSlots.firstIndex(where: { $0.id == id }) else { return }
        QuranHaptics.selection()
        withAnimation(QuranLiquidSpring.morph) {
            store.homeWidgetSlots[idx].size = (store.homeWidgetSlots[idx].size == .small) ? .medium : .small
        }
    }

    // MARK: - Square (`Small`) & Wide (`Medium`) Widget Card Content Builders

    @ViewBuilder
    private func widgetCardBody(
        kind: HomeSmartWidgetKind,
        isSquare: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isEN: Bool
    ) -> some View {
        switch kind {
        case .dailyVerse:
            dailyVerseWidgetBody(isSquare: isSquare, tokens: t, lang: lang)
        case .adhkar:
            adhkarWidgetBody(isSquare: isSquare, tokens: t, lang: lang, isEN: isEN)
        case .fasting:
            fastingWidgetBody(isSquare: isSquare, tokens: t, lang: lang, isEN: isEN)
        case .qibla:
            qiblaWidgetBody(isSquare: isSquare, tokens: t, lang: lang, isEN: isEN)
        case .khatam:
            khatamWidgetBody(isSquare: isSquare, tokens: t, lang: lang, isEN: isEN)
        }
    }

    private func dailyVerseWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let ref = QuranDailyMuslimLibrary.verseOfTheDay()
        let s = repository.surah(ref.surah)
        let a = repository.ayah(surah: ref.surah, ayah: ref.ayah)

        return Group {
            if isSquare {
                Button {
                    QuranHaptics.light()
                    if let s, let a { store.openSurah(s.number, ayah: a.number, page: a.page) }
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 5) {
                            Image(systemName: "quote.opening")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(t.accent)
                            Text(s.map { "\($0.number):\(a?.number ?? 1)" } ?? "1:1")
                                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.accent)
                            Spacer()
                        }

                        Spacer(minLength: 0)

                        if let a {
                            QuranArabicText(
                                text: a.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: 17.5),
                                color: t.primaryInk,
                                lineSpacing: 4,
                                lineLimit: 2
                            )
                            Text(a.translation(for: lang))
                                .font(.system(size: 11))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(2)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .center) {
                        HStack(spacing: 5) {
                            Image(systemName: "quote.opening")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(t.accent)
                            Text(L.dailyVerseTitle(lang))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                            if let s, let a {
                                Text("· \(s.name) \(s.number):\(a.number)")
                                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                                    .lineLimit(1)
                            }
                        }

                        Spacer()

                        if let s, let a {
                            HStack(spacing: 6) {
                                Button {
                                    QuranHaptics.selection()
                                    dailyTafsirTarget = TafsirSheetTarget(surah: s, initialAyahNumber: a.number)
                                } label: {
                                    Image(systemName: "text.book.closed")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(t.secondaryInk)
                                        .frame(width: 26, height: 26)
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
                                        .frame(width: 26, height: 26)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.trailing, 8)
                        }
                    }

                    if let s, let a {
                        Button {
                            QuranHaptics.light()
                            store.openSurah(s.number, ayah: a.number, page: a.page)
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                QuranArabicText(
                                    text: a.arabic,
                                    font: store.arabicFontChoice.swiftUIFont(size: 19.5),
                                    color: t.primaryInk,
                                    lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 5),
                                    lineLimit: 2
                                )
                                Text(a.translation(for: lang))
                                    .font(.system(size: 12))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(2)
                                    .lineSpacing(2.2)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func adhkarWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let rec = AdhkarCategory.recommendedForCurrentHour()
        let items = QuranDailyMuslimLibrary.entries(for: rec)
        let completed = items.filter { (store.adhkarCountsToday[$0.id] ?? 0) >= $0.targetCount }.count

        return Button {
            QuranHaptics.selection()
            store.openAdhkar(category: rec)
        } label: {
            if isSquare {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "circle.dotted")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                        Spacer()
                        Text("\(completed)/\(items.count)")
                            .font(.system(size: 11, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .padding(.trailing, 8)
                    }

                    Spacer(minLength: 2)

                    Text(L.adhkarTitle(lang))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                    Text(rec.title(for: lang))
                        .font(.system(size: 17, weight: .bold))
                        .tracking(-0.3)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)

                    Text("Tasbih · \(store.tasbihCount)")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }
                .contentShape(Rectangle())
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "circle.dotted")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Text(isEN ? "Adhkar & Tasbih" : "Dzikir & Tasbih")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        Text("\(completed)/\(items.count)")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .padding(.trailing, 8)
                    }

                    Spacer(minLength: 0)

                    Text(isEN ? "\(rec.title(for: lang)) Adhkar" : "Dzikir \(rec.title(for: lang))")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(t.primaryInk)

                    Text(isEN ? "Hisnul Muslim · Qur'anic Rabbana Du'as · Tasbih (\(store.tasbihCount))" : "Hisnul Muslim · Doa Rabbana Qur'an · Tasbih (\(store.tasbihCount))")
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
    }

    private func fastingWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let now = Date()
        let inRamadan = store.isHijriRamadan(date: now)
        let snap = QuranPrayerCalculator.snapshot(now: now, presetID: store.prayerCityPresetID, deviceTimeZone: currentTimeZone)
        let ctx = store.islamicDayContext(for: now)

        return Button {
            QuranHaptics.selection()
            store.showFastingSheet = true
        } label: {
            if isSquare {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "moon.stars")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(t.softGold)
                        Spacer()
                        Text(store.isDateFasted(now) ? "✓" : "")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(t.accent)
                            .padding(.trailing, 8)
                    }

                    Spacer(minLength: 2)

                    Text(inRamadan ? L.ramadanTitle(lang) : (isEN ? "Fasting" : "Puasa"))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                    Text(
                        inRamadan
                            ? (isEN ? "Day \(store.hijriDayNumber(date: now))" : "Hari \(store.hijriDayNumber(date: now))")
                            : (isEN ? "Sunnah" : "Sunnah")
                    )
                    .font(.system(size: 17, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                    Text("Maghrib \(snap.formattedTime(snap.maghribTime))")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.accent)
                        .lineLimit(1)
                }
                .contentShape(Rectangle())
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "moon.stars")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.softGold)
                            Text(inRamadan ? L.ramadanTitle(lang) : (isEN ? "Fasting" : "Puasa"))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        Text("Imsak \(snap.formattedTime(snap.imsakTime)) · Maghrib \(snap.formattedTime(snap.maghribTime))")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .padding(.trailing, 8)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    Text(
                        inRamadan
                            ? (isEN ? "Ramadan Day \(store.hijriDayNumber(date: now))" : "Puasa Ramadhan Hari ke-\(store.hijriDayNumber(date: now))")
                            : (ctx?.label ?? (isEN ? "Sunnah & Qadha Fasting" : "Puasa Sunnah & Qadha"))
                    )
                    .font(.system(size: 16.5, weight: .bold))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                    Text(
                        inRamadan
                            ? (isEN ? "Fasted \(store.ramadanFastedDays.count)/30 · Khatam \(store.ramadanCompletedJuz.count)/30 Juz" : "Puasa \(store.ramadanFastedDays.count)/30 · Khatam \(store.ramadanCompletedJuz.count)/30 Juz")
                            : (isEN ? "Monday–Thursday · Ayyamul Bidh · Qadha" : "Senin–Kamis · Ayyamul Bidh · Qadha")
                    )
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
                }
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
    }

    private func qiblaWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let snap = QuranPrayerCalculator.snapshot(presetID: store.prayerCityPresetID, deviceTimeZone: currentTimeZone)

        return Button {
            QuranHaptics.selection()
            store.showQiblaSheet = true
        } label: {
            if isSquare {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "location.north.line")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                        Spacer()
                        Text(snap.qiblaCardinalLabel)
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.trailing, 8)
                    }

                    Spacer(minLength: 2)

                    Text(L.qiblaTitle(lang))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                    Text("\(Int(snap.qiblaBearingDegrees.rounded()))°")
                        .font(.system(size: 22, weight: .bold).monospacedDigit())
                        .tracking(-0.5)
                        .foregroundStyle(t.primaryInk)

                    Text(snap.preset.cityName)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }
                .contentShape(Rectangle())
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "location.north.line")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Text(isEN ? "Qibla & Sunnah" : "Kiblat & Sunnah")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        Text(snap.preset.cityName)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.trailing, 8)
                    }

                    Spacer(minLength: 0)

                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)")
                            .font(.system(size: 20, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                        Text("· \(snap.distanceToMakkahKm.formatted()) km")
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }

                    Text("Tahajjud \(snap.formattedTime(snap.lastThirdNightTime)) · Dhuha \(snap.formattedTime(snap.dhuhaTime))")
                        .font(.system(size: 11.5).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
    }

    private func khatamWidgetBody(isSquare: Bool, tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let todayDone = store.readPagesToday.count
        let goal = max(1, store.dailyPageGoal)
        let frac = min(1.0, Double(todayDone) / Double(goal))

        return Button {
            QuranHaptics.selection()
            store.showKhatamSheet = true
        } label: {
            if isSquare {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        ZStack {
                            Circle().stroke(t.insetSurface, lineWidth: 2.3)
                            Circle()
                                .trim(from: 0, to: max(0.08, frac))
                                .stroke(todayDone >= goal ? t.softGold : t.accent, style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        .frame(width: 18, height: 18)

                        Spacer()

                        Text(store.khatamPercentText)
                            .font(.system(size: 11, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .padding(.trailing, 8)
                    }

                    Spacer(minLength: 2)

                    Text(L.khatam(lang))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                    Text("\(todayDone)/\(goal) \(L.pagesUnit(lang))")
                        .font(.system(size: 19, weight: .bold).monospacedDigit())
                        .tracking(-0.4)
                        .foregroundStyle(t.primaryInk)

                    Text("\(store.readPagesAllTime.count)/604 \(L.pagesUnit(lang))")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }
                .contentShape(Rectangle())
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "chart.pie")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Text(isEN ? "Khatam Pace" : "Progres Khatam")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        Text("\(store.readPagesAllTime.count)/604 \(L.pagesUnit(lang)) · \(store.khatamPercentText)")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .padding(.trailing, 8)
                    }

                    Spacer(minLength: 0)

                    HStack(alignment: .firstTextBaseline, spacing: 7) {
                        Text("\(todayDone) / \(goal) \(L.pagesFull(lang))")
                            .font(.system(size: 19, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                        Text(L.today(lang).lowercased())
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(todayDone >= goal ? t.softGold : t.accent)
                                .frame(width: max(todayDone > 0 ? 8 : 0, geo.size.width * frac))
                        }
                    }
                    .frame(height: 4)
                }
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Surah / Juz / Page Browser

    private var browseSegmentedBar: some View {
        let t = theme.tokens
        let lang = store.language
        return QuranSegmentedPillTrack {
            ForEach(BrowseMode.allCases) { mode in
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) { browseMode = mode }
                } label: {
                    Text(mode.title(for: lang))
                        .font(.system(size: 13, weight: browseMode == mode ? .semibold : .medium))
                        .foregroundStyle(browseMode == mode ? t.primaryInk : t.secondaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .modifier(ActiveGlassPillModifier(isActive: browseMode == mode, id: "browseSeg", namespace: browseNamespace))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var surahFilterStrip: some View {
        let t = theme.tokens
        let lang = store.language
        let allSurahs = repository.surahs
        let totalCount = allSurahs.count
        let makkiCount = allSurahs.reduce(0) { $0 + ($1.isMakkiyah ? 1 : 0) }
        let madaniCount = totalCount - makkiCount
        let sajdahCount = allSurahs.reduce(0) { $0 + ($1.hasSajda ? 1 : 0) }

        return QuranScrollablePillTrack(bleedLeading: 18, bleedTrailing: 18) {
            HStack(spacing: 8) {
                ForEach(SurahFilter.allCases) { f in
                    let isSelected = surahFilter == f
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
                        HStack(spacing: 5) {
                            Text(f.title(for: lang))
                                .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                            Text("\(count)")
                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                .opacity(isSelected ? 0.72 : 0.55)
                        }
                        .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk)
                        .padding(.horizontal, 13.5)
                        .frame(height: 33)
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
    }

    private var surahListSection: some View {
        let lang = store.language
        let arabicFont = store.arabicFontChoice.swiftUIFont(size: 22)
        let activeSurah = audio.isPlaying ? audio.currentSurahNumber : nil
        let lastReadSurah = store.lastRead?.surahNumber

        return LazyVStack(spacing: 9) {
            ForEach(displayedSurahs) { surah in
                let isPlaying = (activeSurah == surah.number)
                let isLastRead = (lastReadSurah == surah.number)

                Button {
                    QuranHaptics.light()
                    store.openSurah(surah.number)
                } label: {
                    SurahRowCard(
                        surah: surah,
                        language: lang,
                        arabicFont: arabicFont,
                        isPlaying: isPlaying,
                        isLastRead: isLastRead
                    )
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
                        QuranRubElHizbBadge(number: info.juz, size: 38)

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

    private var pageListSection: some View {
        let t = theme.tokens
        return LazyVStack(spacing: 8) {
            ForEach(1...604, id: \.self) { pageNum in
                if let pData = repository.pageData(pageNum) {
                    let isRead = store.readPagesAllTime.contains(pageNum)
                    Button {
                        QuranHaptics.light()
                        if let first = pData.segments.first {
                            store.openSurah(first.surahNumber, ayah: first.ayahs.first?.number, page: pageNum, mode: .mushafPage)
                        }
                    } label: {
                        HStack(spacing: 13) {
                            Text("\(pageNum)")
                                .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(isRead ? t.accent : t.primaryInk)
                                .frame(width: 44, height: 36)
                                .background(isRead ? t.accent.opacity(0.12) : t.insetSurface, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                            VStack(alignment: .leading, spacing: 2.5) {
                                Text(pData.primarySurahName)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                Text("Juz \(pData.juz) · Hizb \(pData.hizb)")
                                    .font(.system(size: 11.5).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                            }

                            Spacer()

                            if isRead {
                                QuranRoundedIcon(glyph: .checkMark, size: 12, strokeWidth: 2.1)
                                    .foregroundStyle(t.accent)
                            }

                            Text(pData.primarySurahArabic)
                                .font(store.arabicFontChoice.swiftUIFont(size: 20))
                                .foregroundStyle(t.primaryInk)
                                .environment(\.layoutDirection, .rightToLeft)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .quranEditorialSurface(cornerRadius: 16)
                    }
                    .quranElasticCardPress()
                }
            }
        }
    }
}

// MARK: - Authentic iOS Vertical Smart-Stack Widget Card Container (Zero Horizontal Slide — Vertical Stack Flip + Depth Lip!)

private struct IOSWidgetStackSlotView<Content: View>: View {
    @Environment(\.quranTheme) private var theme
    @EnvironmentObject private var store: QuranStore

    let slot: HomeWidgetSlot
    let isSquare: Bool
    let onStepCard: (Int) -> Void
    let onToggleSize: () -> Void
    let onEditWidgets: () -> Void
    let onOpenHomeScreenWidgets: () -> Void
    @ViewBuilder let content: (HomeSmartWidgetKind) -> Content

    @State private var flipUpward: Bool = true

    private var activeKind: HomeSmartWidgetKind {
        slot.currentCard ?? .dailyVerse
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let cardHeight: CGFloat = isSquare ? 152 : 132
        let isStack = slot.cards.count > 1

        ZStack(alignment: .trailing) {
            // Subtle Layered Stack-Card Lips Peeking Underneath When 2+ Cards Are Stacked!
            if isStack {
                if slot.cards.count > 2 {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(t.elevatedSurface.opacity(0.45))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(t.hairline.opacity(0.55), lineWidth: 0.7)
                        )
                        .scaleEffect(x: 0.89, y: 1.0)
                        .offset(y: 7.5)
                        .frame(height: cardHeight)
                }

                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(t.elevatedSurface.opacity(0.75))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(t.hairline.opacity(0.8), lineWidth: 0.75)
                    )
                    .scaleEffect(x: 0.945, y: 1.0)
                    .offset(y: 4.0)
                    .frame(height: cardHeight)
            }

            // Front Active iOS Widget Card (Flips Vertically With Native Spring Depth!)
            ZStack {
                content(activeKind)
                    .id("\(slot.id.uuidString)-\(slot.activeIndex)-\(activeKind.rawValue)")
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace)
                                .combined(with: .offset(y: flipUpward ? 22 : -22))
                                .combined(with: .scale(scale: 0.95)),
                            removal: AnyTransition(.blurReplace)
                                .combined(with: .offset(y: flipUpward ? -20 : 20))
                                .combined(with: .scale(scale: 0.95))
                        )
                    )
            }
            .padding(isSquare ? 14 : 15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: cardHeight)
            .clipped()
            .quranEditorialSurface(cornerRadius: 22)

            // Native iOS Vertical Smart-Stack Capsule Dots & Vertical Flick Zone on Right Edge
            if isStack {
                VStack(spacing: 4) {
                    ForEach(0..<slot.cards.count, id: \.self) { idx in
                        let selected = (idx == min(slot.activeIndex, slot.cards.count - 1))
                        Capsule(style: .continuous)
                            .fill(selected ? t.accent : t.strongHairline.opacity(0.85))
                            .frame(width: 3.5, height: selected ? 11 : 4)
                            .animation(QuranLiquidSpring.morph, value: selected)
                    }
                }
                .padding(.vertical, 16)
                .padding(.leading, 14)
                .padding(.trailing, 7)
                .contentShape(Rectangle())
                .onTapGesture {
                    QuranHaptics.selection()
                    flipUpward = true
                    withAnimation(.spring(duration: 0.36, bounce: 0.08)) {
                        onStepCard(1)
                    }
                }
                .highPriorityGesture(
                    DragGesture(minimumDistance: 8)
                        .onEnded { val in
                            guard abs(val.translation.height) > 10 else { return }
                            QuranHaptics.selection()
                            if val.translation.height < 0 {
                                flipUpward = true
                                withAnimation(.spring(duration: 0.36, bounce: 0.08)) {
                                    onStepCard(1)
                                }
                            } else {
                                flipUpward = false
                                withAnimation(.spring(duration: 0.36, bounce: 0.08)) {
                                    onStepCard(-1)
                                }
                            }
                        }
                )
            }
        }
        .padding(.bottom, isStack ? 4 : 0)
        .frame(maxWidth: .infinity)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 22, style: .continuous))
        .contextMenu {
            if isStack {
                Button {
                    QuranHaptics.selection()
                    flipUpward = true
                    withAnimation(.spring(duration: 0.36, bounce: 0.08)) {
                        onStepCard(1)
                    }
                } label: {
                    Label(isEN ? "Next Card" : "Kartu Berikutnya", systemImage: "arrow.up.and.down.square")
                }
            }

            Button(action: onToggleSize) {
                Label(
                    isSquare
                        ? (isEN ? "Make Wide Widget" : "Ubah Jadi Lebar")
                        : (isEN ? "Make Square Widget" : "Ubah Jadi Kotak"),
                    systemImage: isSquare ? "rectangle" : "square.split.2x1"
                )
            }

            Button(action: onEditWidgets) {
                Label(isEN ? "Edit Widgets" : "Atur Widget", systemImage: "square.stack.3d.up")
            }

            Button(action: onOpenHomeScreenWidgets) {
                Label(isEN ? "iPhone Widgets" : "Widget iPhone", systemImage: "apps.iphone")
            }
        }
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

private struct SurahRowCard: View {
    @Environment(\.quranTheme) private var theme
    let surah: Surah
    let language: AppLanguage
    let arabicFont: Font
    let isPlaying: Bool
    let isLastRead: Bool

    var body: some View {
        let t = theme.tokens
        let active = isPlaying || isLastRead

        HStack(spacing: 13) {
            Text("\(surah.number)")
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .foregroundStyle(isPlaying ? t.primaryButtonLabel : (isLastRead ? t.accent : t.secondaryInk))
                .frame(width: 38, height: 38)
                .background(
                    isPlaying ? t.accent : (isLastRead ? t.accent.opacity(0.12) : t.insetSurface),
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(surah.name)
                        .font(.system(size: 15, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)

                    if isPlaying {
                        AnimatedRecitationEqualizer(isPlaying: true, tint: t.accent)
                            .scaleEffect(0.72)
                    } else if isLastRead {
                        Circle()
                            .fill(t.softGold)
                            .frame(width: 5.5, height: 5.5)
                    }
                }

                Text(surah.shortMetaLine(for: language))
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(surah.arabicName)
                    .font(arabicFont)
                    .foregroundStyle(active ? t.accent : t.primaryInk)
                    .environment(\.layoutDirection, .rightToLeft)

                Text("\(L.pageShort(language)) \(surah.startPage)")
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.75))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .quranEditorialSurface(cornerRadius: 18)
    }
}

// MARK: - Smart Dynamic-Island Liquid Glass Prayer Pillbar (Tapping Opens Full Prayer Times Page!)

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
        let isEN = (language == .english)

        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let now = context.date
            let snap = QuranPrayerCalculator.snapshot(
                now: now,
                presetID: presetID,
                deviceTimeZone: timeZone
            )
            let entered = snap.activeJustEnteredPrayer
            let isSoon = snap.isApproachingSoon
            let sunnahBadge = snap.activeSunnahWindow(at: now, language: language)
            let progress = max(0.07, min(1.0, snap.progress))
            let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)
            let ringTint: Color = (entered != nil) ? emerald : (isSoon ? t.softGold : t.accent)

            let primaryName: String = {
                if let entered {
                    return "\(isEN ? "Now" : "Masuk") · \(entered.kind.title(for: language))"
                }
                return snap.nextPrayer.kind.title(for: language)
            }()

            let activeIcon: String = entered?.kind.systemIcon ?? snap.nextPrayer.kind.systemIcon

            let badgeText: String = {
                if isRamadanActive, now >= snap.fajrTime && now <= snap.maghribTime {
                    return "Iftar \(snap.formattedTime(snap.maghribTime))"
                }
                if let sunnahBadge {
                    return sunnahBadge
                }
                return snap.timeZoneBadge
            }()

            glassContainer {
                Button(action: onTap) {
                    HStack(spacing: isSlim ? 8 : 10) {
                        ZStack {
                            Circle()
                                .fill(ringTint.opacity(isSlim ? 0.0 : 0.10))
                            Circle()
                                .stroke(t.hairline.opacity(0.82), lineWidth: isSlim ? 1.65 : 2.0)
                            Circle()
                                .trim(from: 0, to: entered != nil ? 1.0 : progress)
                                .stroke(
                                    ringTint,
                                    style: StrokeStyle(lineWidth: isSlim ? 1.75 : 2.1, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))

                            Image(systemName: activeIcon)
                                .font(.system(size: isSlim ? 9.5 : 12.5, weight: .semibold))
                                .foregroundStyle(ringTint)
                                .contentTransition(.symbolEffect(.replace))
                        }
                        .frame(width: isSlim ? 21 : 30, height: isSlim ? 21 : 30)

                        if isSlim {
                            HStack(spacing: 6) {
                                Text(primaryName)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                                    .matchedGeometryEffect(id: "islandPrayerName", in: islandMorphNS)

                                Circle()
                                    .fill(ringTint)
                                    .frame(width: 3.5, height: 3.5)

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
                                        .lineLimit(1)
                                        .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)
                                }
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5.5) {
                                    Text(primaryName)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)
                                        .lineLimit(1)
                                        .matchedGeometryEffect(id: "islandPrayerName", in: islandMorphNS)

                                    if entered == nil {
                                        Text(snap.formattedTime(snap.nextPrayer.time))
                                            .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(t.accent)
                                            .lineLimit(1)
                                    }

                                    Text(badgeText)
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(sunnahBadge != nil ? t.accent : t.secondaryInk)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 1.5)
                                        .background(sunnahBadge != nil ? t.accent.opacity(0.12) : t.subtleFill, in: Capsule())
                                        .lineLimit(1)
                                }

                                HStack(spacing: 4.5) {
                                    Circle()
                                        .fill(ringTint)
                                        .frame(width: 4.5, height: 4.5)

                                    if let entered {
                                        Text("\(snap.formattedTime(entered.time)) · \(snap.preset.cityName)")
                                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(emerald)
                                            .lineLimit(1)
                                            .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)
                                    } else {
                                        Text("−\(snap.formattedCountdown)")
                                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(isSoon ? t.softGold : t.secondaryInk)
                                            .contentTransition(.numericText(countsDown: true))
                                            .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)

                                        Text("· \(snap.preset.cityName)")
                                            .font(.system(size: 10.5, weight: .regular))
                                            .foregroundStyle(t.secondaryInk.opacity(0.78))
                                            .lineLimit(1)
                                    }
                                }
                            }

                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(t.secondaryInk.opacity(0.55))
                                .padding(.leading, 1)
                        }
                    }
                    .padding(.leading, isSlim ? 8 : 9)
                    .padding(.trailing, isSlim ? 12 : 13)
                    .frame(height: isSlim ? 36 : 46)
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
