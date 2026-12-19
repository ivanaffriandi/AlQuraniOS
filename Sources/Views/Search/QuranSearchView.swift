import SwiftUI

private enum SearchScope: String, CaseIterable, Identifiable {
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

struct QuranSearchView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Namespace private var scopeNamespace

    @State private var query: String = ""
    @State private var scope: SearchScope = .all
    @State private var matchingSurahs: [Surah] = []
    @State private var ayahHits: [QuranSearchHit] = []
    @State private var isSearching: Bool = false
    @State private var searchTask: Task<Void, Never>? = nil
    @State private var appeared: Bool = false
    @FocusState private var isFocused: Bool

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var visibleSurahs: [Surah] {
        scope == .verses ? [] : matchingSurahs
    }

    private var visibleHits: [QuranSearchHit] {
        scope == .surah ? [] : ayahHits
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        ZStack {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    headerBar
                    searchField

                    if !trimmedQuery.isEmpty {
                        scopeBar
                            .transition(QuranTransition.glassExpandTop)
                    }

                    Group {
                        if trimmedQuery.isEmpty {
                            VStack(alignment: .leading, spacing: 18) {
                                if !store.recentSearchQueries.isEmpty {
                                    recentSearchesSection
                                }
                                referenceTipCard
                                quickShortcutsSection
                                topicSuggestionsSection
                            }
                            .transition(
                                .asymmetric(
                                    insertion: AnyTransition(.blurReplace).combined(with: .offset(y: 8)),
                                    removal: AnyTransition(.blurReplace).combined(with: .offset(y: -6))
                                )
                            )
                        } else {
                            resultsSection(tokens: t, lang: lang)
                                .transition(
                                    .asymmetric(
                                        insertion: AnyTransition(.blurReplace).combined(with: .offset(y: 10)),
                                        removal: .opacity
                                    )
                                )
                        }
                    }
                    .animation(QuranLiquidSpring.viscous, value: trimmedQuery.isEmpty)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .containerRelativeFrame(.horizontal)
            }
            .scrollDismissesKeyboard(.interactively)
            .quranStatusBarScrollBlur()
        }
        .onAppear {
            if !appeared {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.80)) {
                    appeared = true
                }
            }
        }
        .onChange(of: query) { _, next in
            runDebouncedSearch(next)
        }
        .onChange(of: store.language) { _, _ in
            if !trimmedQuery.isEmpty {
                runDebouncedSearch(query)
            }
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab != .search {
                isFocused = false
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(L.doneLabel(lang)) {
                    isFocused = false
                    quranDismissKeyboard()
                }
                .fontWeight(.semibold)
            }
        }
    }

    private var headerBar: some View {
        let t = theme.tokens
        let lang = store.language
        return HStack {
            Text(L.searchTitle(lang))
                .font(.system(size: 24, weight: .semibold))
                .tracking(-0.45)
                .foregroundStyle(t.primaryInk)

            Spacer()

            if isSearching {
                HStack(spacing: 6) {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(t.accent)
                    Text(L.searchingLabel(lang))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                }
                .transition(QuranTransition.microPop)
            }
        }
        .animation(QuranLiquidSpring.morph, value: isSearching)
    }

    private var searchField: some View {
        let t = theme.tokens
        let lang = store.language
        return HStack(spacing: 10) {
            HStack(spacing: 10) {
                QuranRoundedIcon(glyph: .searchLens, size: 15, strokeWidth: 1.85)
                    .foregroundStyle(isFocused ? t.accent : t.secondaryInk)
                    .scaleEffect(isFocused ? 1.06 : 1.0)
                    .animation(QuranLiquidSpring.dropletPop, value: isFocused)

                TextField(L.searchPlaceholder(lang), text: $query)
                    .font(.system(size: 14.5))
                    .foregroundStyle(t.primaryInk)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .focused($isFocused)
                    .onSubmit {
                        if !trimmedQuery.isEmpty {
                            store.recordRecentSearch(trimmedQuery)
                        }
                    }

                if !query.isEmpty {
                    Button {
                        QuranHaptics.light()
                        withAnimation(QuranLiquidSpring.dropletPop) {
                            query = ""
                            matchingSurahs = []
                            ayahHits = []
                            isSearching = false
                            scope = .all
                        }
                    } label: {
                        QuranRoundedIcon(glyph: .closeCross, size: 11.5, strokeWidth: 2.0)
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 26, height: 26)
                            .background(t.insetSurface, in: Circle())
                            .contentShape(Circle())
                    }
                    .quranLiquidPress(intensity: 1.15)
                    .transition(QuranTransition.microPop)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background {
                ZStack {
                    if theme.scenicKind != nil {
                        Capsule(style: .continuous).fill(.ultraThinMaterial)
                    }
                    Capsule(style: .continuous).fill(t.elevatedSurface)
                }
            }
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(isFocused ? t.accent.opacity(0.65) : t.hairline, lineWidth: isFocused ? 1.35 : 0.85)
            )
            .shadow(color: isFocused ? t.accent.opacity(0.10) : Color.black.opacity(0.03), radius: isFocused ? 12 : 6, x: 0, y: 3)

            if isFocused {
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        isFocused = false
                    }
                } label: {
                    Text(L.cancelLabelShort(lang))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 4)
                }
                .quranLiquidPress(intensity: 0.9)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(QuranLiquidSpring.morph, value: isFocused)
        .animation(QuranLiquidSpring.morph, value: query.isEmpty)
    }

    private var scopeBar: some View {
        let t = theme.tokens
        let lang = store.language
        return QuranSegmentedPillTrack {
            ForEach(SearchScope.allCases) { item in
                let selected = scope == item
                let countText: String = {
                    switch item {
                    case .all: return "\(matchingSurahs.count + ayahHits.count)"
                    case .surah: return "\(matchingSurahs.count)"
                    case .verses: return "\(ayahHits.count)\(ayahHits.count == 80 ? "+" : "")"
                    }
                }()

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) { scope = item }
                } label: {
                    HStack(spacing: 4.5) {
                        Text(item.title(for: lang))
                            .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                        Text(countText)
                            .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                            .opacity(selected ? 0.72 : 0.52)
                    }
                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 33)
                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "searchScopePill", namespace: scopeNamespace))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var recentSearchesSection: some View {
        let t = theme.tokens
        let lang = store.language
        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(L.recentSearches(lang))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)
                    .padding(.leading, 2)
                Spacer()
                Button {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.morph) {
                        store.clearRecentSearches()
                    }
                } label: {
                    Text(L.clearLabel(lang))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.accent)
                }
                .buttonStyle(.plain)
            }

            QuranScrollablePillTrack(bleedLeading: 18, bleedTrailing: 18) {
                HStack(spacing: 8) {
                    ForEach(store.recentSearchQueries, id: \.self) { recent in
                        HStack(spacing: 6) {
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    query = recent
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "clock.arrow.circlepath")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(t.secondaryInk)
                                    Text(recent)
                                        .font(.system(size: 12.5, weight: .medium))
                                        .foregroundStyle(t.primaryInk)
                                        .lineLimit(1)
                                }
                            }
                            .buttonStyle(.plain)

                            Button {
                                QuranHaptics.light()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.removeRecentSearch(recent)
                                }
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.75))
                                    .padding(3)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.leading, 11)
                        .padding(.trailing, 8)
                        .frame(height: 33)
                        .background(t.insetSurface, in: Capsule(style: .continuous))
                        .overlay(Capsule().strokeBorder(t.hairline, lineWidth: 0.7))
                    }
                }
            }
        }
    }

    private var referenceTipCard: some View {
        let t = theme.tokens
        let lang = store.language
        return Button {
            QuranHaptics.selection()
            withAnimation(QuranLiquidSpring.morph) {
                query = "2:255"
                isFocused = false
            }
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
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var quickShortcutsSection: some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 10) {
            Text(L.frequentlyRead(store.language))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

            let items = QuranRepository.popularShortcuts.map { QuickShortcutItem(label: $0.label, surah: $0.surah, ayah: $0.ayah) }
            QuranUniformGrid(items: items, columns: 2, columnSpacing: 10, rowSpacing: 10) { item in
                let arab = repository.surah(item.surah)?.arabicName ?? ""
                Button {
                    QuranHaptics.light()
                    let p = repository.ayah(surah: item.surah, ayah: item.ayah)?.page
                    store.openSurah(item.surah, ayah: item.ayah, page: p)
                } label: {
                    HStack(alignment: .center, spacing: 6) {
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
                        if !arab.isEmpty {
                            Text(arab)
                                .font(store.arabicFontChoice.swiftUIFont(size: 18))
                                .foregroundStyle(t.accent.opacity(0.82))
                                .environment(\.layoutDirection, .rightToLeft)
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 13)
                    .quranEditorialSurface(cornerRadius: 16)
                }
                .quranElasticCardPress()
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 12)
    }

    private var topicSuggestionsSection: some View {
        let t = theme.tokens
        let lang = store.language
        return VStack(alignment: .leading, spacing: 10) {
            Text(L.searchByTopic(lang))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

            QuranScrollablePillTrack(bleedLeading: 18, bleedTrailing: 18) {
                HStack(spacing: 8) {
                    ForEach(L.topicSuggestions(lang), id: \.self) { word in
                        QuranMicroPill(title: word.capitalized, glyph: .searchLens) {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                query = word
                                scope = .all
                            }
                            store.recordRecentSearch(word)
                        }
                    }
                }
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 16)
    }

    private func resultsSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            if !visibleSurahs.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(L.scopeSurah(lang)) (\(visibleSurahs.count))")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 2)

                    ForEach(visibleSurahs.prefix(8)) { s in
                        Button {
                            QuranHaptics.light()
                            store.recordRecentSearch(trimmedQuery)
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
                                store.recordRecentSearch(trimmedQuery)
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

                                    Text(highlightedSnippet(hit.translation(for: lang), query: trimmedQuery, tokens: t))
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
                    Text(L.noResults(lang, trimmedQuery))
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
                .transition(QuranTransition.glassExpandTop)
            }
        }
        .animation(QuranLiquidSpring.morph, value: scope)
    }

    private func highlightedSnippet(_ source: String, query: String, tokens t: QuranThemeTokens) -> AttributedString {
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

    private func runDebouncedSearch(_ raw: String) {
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
            try? await Task.sleep(nanoseconds: 120_000_000)
            guard !Task.isCancelled else { return }
            let surahResults = repository.matchingSurahs(query: trimmed)
            let hitResults = repository.search(query: trimmed, language: currentLang, limit: 80)
            withAnimation(QuranLiquidSpring.viscous) {
                matchingSurahs = surahResults
                ayahHits = hitResults
                isSearching = false
            }
        }
    }
}

private struct QuickShortcutItem: Identifiable {
    let label: String
    let surah: Int
    let ayah: Int
    var id: String { "\(surah):\(ayah)" }
}
