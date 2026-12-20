import SwiftUI
import UIKit
import PhotosUI

// MARK: - Native iOS 26 / 27 Notes & Journal Workspace (Rich Block Editor + Native To-Do + Gallery Photos + Highlights)

private struct NoteEditorRoute: Identifiable, Hashable {
    let id: UUID
    let note: QuranJournalNote

    init(note: QuranJournalNote) {
        self.id = note.id
        self.note = note
    }

    static func == (lhs: NoteEditorRoute, rhs: NoteEditorRoute) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

private struct FullscreenPhotoItem: Identifiable {
    let id = UUID()
    let fileName: String
    let caption: String?
}

private enum JournalNavRoute: Hashable {
    case editor(NoteEditorRoute)
    case highlights
}

struct BookmarksView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Namespace private var notesSearchMorphNamespace

    @State private var notesNavPath: [JournalNavRoute] = []
    @State private var searchText: String = ""
    @State private var showSearchBar: Bool = false
    @State private var editingHighlight: QuranTextHighlight? = nil
    @State private var fullTafsirTarget: TafsirSheetTarget? = nil
    @State private var isScrollingJournal: Bool = false
    @State private var scrollHideTask: Task<Void, Never>? = nil
    @State private var journalScrollProgress: CGFloat = 0
    @State private var journalViewportHeight: CGFloat = 680
    @State private var noteMidYByID: [UUID: CGFloat] = [:]
    @FocusState private var isSearchFocused: Bool

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filteredJournalNotes: [QuranJournalNote] {
        let q = trimmedSearch.lowercased()
        let base = store.journalNotes.filter { note in
            guard !q.isEmpty else { return true }
            if note.title.lowercased().contains(q) || note.body.lowercased().contains(q) { return true }
            return note.quotedVerses.contains {
                $0.surahName.lowercased().contains(q)
                    || $0.translationEN.lowercased().contains(q)
                    || $0.translationID.lowercased().contains(q)
            }
        }
        return base.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
            return a.updatedAt > b.updatedAt
        }
    }

    private var filteredHighlights: [QuranTextHighlight] {
        let q = trimmedSearch.lowercased()
        let base = store.textHighlights
        let matching = q.isEmpty ? base : base.filter { h in
            if h.note.lowercased().contains(q) { return true }
            if h.selectedText.lowercased().contains(q) { return true }
            if let s = repository.surah(h.surahNumber), s.name.lowercased().contains(q) { return true }
            if let a = repository.ayah(surah: h.surahNumber, ayah: h.ayahNumber) {
                return a.translationEN.lowercased().contains(q) || a.translationID.lowercased().contains(q)
            }
            return false
        }
        return matching.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
            return a.updatedAt > b.updatedAt
        }
    }

    private var filteredBookmarks: [QuranBookmark] {
        let q = trimmedSearch.lowercased()
        let base = store.bookmarks.filter(\.isBookmarked)
        let matching = q.isEmpty ? base : base.filter { bm in
            if let s = repository.surah(bm.surahNumber), s.name.lowercased().contains(q) { return true }
            if let a = repository.ayah(surah: bm.surahNumber, ayah: bm.ayahNumber) {
                return a.translationEN.lowercased().contains(q) || a.translationID.lowercased().contains(q)
            }
            return false
        }
        return matching.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
            return a.updatedAt > b.updatedAt
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        NavigationStack(path: $notesNavPath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                if showSearchBar {
                    notesInlineSearchWorkspace(tokens: t, lang: lang)
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .offset(y: 8)),
                                removal: AnyTransition(.blurReplace)
                            )
                        )
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 15) {
                            journalNotesSection(tokens: t, lang: lang)
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 60)
                        .padding(.bottom, 96)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .coordinateSpace(name: "journalScrollViewport")
                    .scrollDismissesKeyboard(.interactively)
                    .onScrollPhaseChange { _, newPhase in
                        let unpinnedCount = filteredJournalNotes.filter { !$0.isPinned }.count
                        guard unpinnedCount > 0 else {
                            if isScrollingJournal {
                                withAnimation(QuranLiquidSpring.viscous) {
                                    isScrollingJournal = false
                                }
                            }
                            return
                        }
                        if newPhase == .interacting || newPhase == .decelerating || newPhase == .animating {
                            scrollHideTask?.cancel()
                            if !isScrollingJournal {
                                withAnimation(QuranLiquidSpring.viscous) {
                                    isScrollingJournal = true
                                }
                            }
                        } else if newPhase == .idle {
                            scheduleTimelineAutoHide()
                        }
                    }
                    .onScrollGeometryChange(for: JournalScrollMetrics.self) { geo in
                        let y = max(0, geo.contentOffset.y + geo.contentInsets.top)
                        let maxScroll = max(1, geo.contentSize.height - geo.containerSize.height)
                        let progress = geo.contentSize.height > geo.containerSize.height + 6
                            ? min(1, max(0, y / maxScroll))
                            : 0
                        return JournalScrollMetrics(
                            progress: progress,
                            viewportHeight: max(320, geo.containerSize.height)
                        )
                    } action: { _, metrics in
                        journalScrollProgress = metrics.progress
                        journalViewportHeight = metrics.viewportHeight
                    }
                    .quranStatusBarScrollBlur()
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.985))
                        )
                    )
                }

                if isScrollingJournal && !showSearchBar,
                   let activeDate = activeScrollingTimelineDate {
                    HStack {
                        Spacer(minLength: 16)
                        JournalPathFloatingClockBadge(
                            date: activeDate,
                            language: lang,
                            tokens: t,
                            isDark: isDarkResolved
                        )
                    }
                    .padding(.trailing, 18)
                    .offset(y: max(62, floatingTimelineTrackY - 17))
                    .transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.88, anchor: .trailing)),
                            removal: .opacity.combined(with: .scale(scale: 0.92, anchor: .trailing))
                        )
                    )
                    .allowsHitTesting(false)
                    .zIndex(19)
                }

                headerBar(tokens: t, lang: lang)
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .zIndex(20)
            }
            .quranRootTabBarVisibility()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: JournalNavRoute.self) { destination in
                switch destination {
                case .editor(let route):
                    let liveNote = store.journalNotes.first(where: { $0.id == route.id }) ?? route.note
                    NativeJournalEditorView(
                        initialNote: liveNote,
                        onCloseEditor: {
                            if !notesNavPath.isEmpty {
                                notesNavPath.removeLast()
                            } else {
                                store.isEditingJournalNote = false
                            }
                        }
                    )
                    .toolbar(.hidden, for: .navigationBar)
                    .quranEnableNativeSwipeBack()

                case .highlights:
                    HighlightsSubpageView(
                        onBack: {
                            if !notesNavPath.isEmpty {
                                notesNavPath.removeLast()
                            }
                        },
                        onEditHighlight: { h in
                            editingHighlight = h
                        },
                        onOpenTafsir: { target in
                            fullTafsirTarget = target
                        }
                    )
                    .environmentObject(repository)
                    .environmentObject(store)
                    .toolbar(.hidden, for: .navigationBar)
                    .quranEnableNativeSwipeBack()
                }
            }
        }
        .onChange(of: store.showNewNoteEditor) { _, shouldOpen in
            guard shouldOpen else { return }
            store.showNewNoteEditor = false
            showSearchBar = false
            isSearchFocused = false
            var draft = QuranJournalNote(paperStyle: store.defaultJournalPaperStyle)
            if let preTitle = store.pendingPrefilledNoteTitle {
                draft.title = preTitle
                store.pendingPrefilledNoteTitle = nil
            }
            if let preDate = store.pendingPrefilledNoteDate {
                draft.createdAt = preDate
                store.pendingPrefilledNoteDate = nil
            }
            if let quoted = store.pendingQuoteDraft {
                let excerpt = store.pendingTafsirExcerpt
                let trailingText = (excerpt != nil && !excerpt!.isEmpty) ? "\(excerpt!)\n\n" : ""
                draft.quotedVerses = [quoted]
                draft.blocks = [
                    .quote(id: UUID(), verse: quoted),
                    .text(id: UUID(), plainText: trailingText, rtfBase64: nil)
                ]
                draft.syncDerivedFields()
                store.pendingQuoteDraft = nil
                store.pendingTafsirExcerpt = nil
            }
            notesNavPath.append(.editor(NoteEditorRoute(note: draft)))
            store.isEditingJournalNote = true
        }
        .onChange(of: store.pendingOpenNoteID) { _, targetID in
            guard let targetID else { return }
            store.pendingOpenNoteID = nil
            guard let targetNote = store.journalNotes.first(where: { $0.id == targetID }) else { return }
            showSearchBar = false
            isSearchFocused = false
            store.isEditingJournalNote = true
            notesNavPath = [.editor(NoteEditorRoute(note: targetNote))]
        }
        .onAppear {
            if !store.showNewNoteEditor && store.pendingQuoteDraft == nil {
                store.isEditingJournalNote = notesNavPath.contains {
                    if case .editor = $0 { return true }
                    return false
                }
            }
            store.isInsideHighlightsSubpage = notesNavPath.contains(.highlights)
        }
        .onChange(of: notesNavPath) { _, newPath in
            let editing = newPath.contains {
                if case .editor = $0 { return true }
                return false
            }
            let inHighlights = newPath.contains(.highlights)
            if editing || inHighlights {
                scrollHideTask?.cancel()
                isScrollingJournal = false
            }
            withAnimation(QuranLiquidSpring.viscous) {
                store.isEditingJournalNote = editing
                store.isInsideHighlightsSubpage = inHighlights
            }
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab != .bookmarks {
                isSearchFocused = false
            }
        }
        .quranDrawer(item: $editingHighlight) { item in
            HighlightQuickEditSheet(highlight: item)
                .environmentObject(repository)
                .environmentObject(store)
        }
        .quranDrawer(item: $fullTafsirTarget) { item in
            TafsirReaderSheet(surah: item.surah, initialAyahNumber: item.initialAyahNumber)
                .environmentObject(store)
                .environmentObject(tafsir)
        }
    }

    @ViewBuilder
    private func notesGlassMorphContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    private func headerBar(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        notesGlassMorphContainer {
            HStack(spacing: 8) {
                if showSearchBar {
                    // Expanded Top Native Liquid Glass Search Bar (Identical UX to Read Tab!)
                    HStack(spacing: 9) {
                        QuranRoundedIcon(glyph: .searchLens, size: 15, strokeWidth: 1.85)
                            .foregroundStyle(t.accent)
                            .matchedGeometryEffect(id: "notesLensGlyph", in: notesSearchMorphNamespace)

                        TextField(L.searchNotesPlaceholder(lang), text: $searchText)
                            .font(.system(size: 14.5))
                            .foregroundStyle(t.primaryInk)
                            .focused($isSearchFocused)
                            .submitLabel(.search)

                        if !searchText.isEmpty {
                            Button {
                                QuranHaptics.light()
                                searchText = ""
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
                    .modifier(NotesSearchGlassMorphCapsuleModifier(glassID: "notes-search-glass", namespace: notesSearchMorphNamespace))

                    Button {
                        QuranHaptics.selection()
                        isSearchFocused = false
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            showSearchBar = false
                            searchText = ""
                        }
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
                    Text(L.savedTitle(lang))
                        .font(.system(size: 15.5, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)
                        .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .leading)))

                    Spacer()

                    Button {
                        QuranHaptics.selection()
                        isSearchFocused = false
                        notesNavPath.append(.highlights)
                    } label: {
                        QuranRoundedBookmarkIcon(size: 16.5, filled: false, strokeWidth: 1.75)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .trailing)))
                    .accessibilityLabel(L.filterAll(lang))

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            showSearchBar = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                            isSearchFocused = true
                        }
                    } label: {
                        QuranRoundedIcon(glyph: .searchLens, size: 15, strokeWidth: 1.8)
                            .foregroundStyle(t.primaryInk)
                            .matchedGeometryEffect(id: "notesLensGlyph", in: notesSearchMorphNamespace)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .modifier(NotesSearchGlassMorphOrbModifier(glassID: "notes-search-glass", namespace: notesSearchMorphNamespace))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.searchTitle(lang))

                    Button {
                        QuranHaptics.soft()
                        isSearchFocused = false
                        store.isEditingJournalNote = true
                        notesNavPath.append(.editor(NoteEditorRoute(note: QuranJournalNote(paperStyle: store.defaultJournalPaperStyle))))
                    } label: {
                        QuranFeatherQuillIcon(size: 16.5, strokeWidth: 1.75)
                            .foregroundStyle(t.accent)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .trailing)))
                    .accessibilityLabel(L.newNoteTitle(lang))
                }
            }
        }
    }

    private func notesInlineSearchWorkspace(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let notes = filteredJournalNotes
        let highlights = filteredHighlights
        let bms = filteredBookmarks
        let isEN = (lang == .english)

        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                if trimmedSearch.isEmpty {
                    if !notes.isEmpty {
                        Text(L.filterJournal(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)

                        LazyVStack(spacing: 10) {
                            ForEach(notes.prefix(6)) { note in
                                swipeableNoteRow(note, tokens: t, lang: lang)
                            }
                        }
                    }

                    if !highlights.isEmpty {
                        Text(L.filterAll(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)

                        LazyVStack(spacing: 10) {
                            ForEach(highlights.prefix(6)) { h in
                                textHighlightCardItem(h, lang: lang)
                            }
                        }
                    }

                    if !bms.isEmpty {
                        Text(L.bookmarkedSectionLabel(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)

                        LazyVStack(spacing: 10) {
                            ForEach(bms.prefix(6)) { bm in
                                bookmarkCardItem(bm, lang: lang)
                            }
                        }
                    }

                    if notes.isEmpty && highlights.isEmpty && bms.isEmpty {
                        VStack(spacing: 8) {
                            QuranRoundedIcon(glyph: .searchLens, size: 22, strokeWidth: 1.6)
                                .foregroundStyle(t.secondaryInk.opacity(0.6))
                            Text(isEN ? "Search your journal and highlights" : "Cari di dalam jurnal dan sorotan ayat")
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 44)
                        .quranEditorialSurface(cornerRadius: 18)
                    }
                } else {
                    if notes.isEmpty && highlights.isEmpty && bms.isEmpty {
                        emptySearchCard(tokens: t, lang: lang)
                    } else {
                        if !notes.isEmpty {
                            Text("\(L.filterJournal(lang)) (\(notes.count))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            LazyVStack(spacing: 10) {
                                ForEach(notes) { note in
                                    swipeableNoteRow(note, tokens: t, lang: lang)
                                }
                            }
                        }

                        if !highlights.isEmpty {
                            Text("\(L.filterAll(lang)) (\(highlights.count))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            LazyVStack(spacing: 10) {
                                ForEach(highlights) { h in
                                    textHighlightCardItem(h, lang: lang)
                                }
                            }
                        }

                        if !bms.isEmpty {
                            Text("\(L.bookmarkedSectionLabel(lang)) (\(bms.count))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            LazyVStack(spacing: 10) {
                                ForEach(bms) { bm in
                                    bookmarkCardItem(bm, lang: lang)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 64)
            .padding(.bottom, 22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollDismissesKeyboard(.interactively)
        .quranStatusBarScrollBlur()
    }

    // MARK: Journal Notes List (Pinned Full-Title + Chronological Vertical Timeline)

    private func journalNotesSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let notes = filteredJournalNotes
        let pinned = notes.filter(\.isPinned)
        let others = notes.filter { !$0.isPinned }

        return VStack(alignment: .leading, spacing: 14) {
            if notes.isEmpty {
                if !trimmedSearch.isEmpty {
                    emptySearchCard(tokens: t, lang: lang)
                } else {
                    VStack(spacing: 12) {
                        QuranFeatherQuillIcon(size: 27, strokeWidth: 1.65)
                            .foregroundStyle(t.accent.opacity(0.80))
                        Text(L.emptyJournal(lang))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text(L.emptyJournalHint(lang))
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 18)

                        QuranPrimaryPill(title: L.newNoteTitle(lang)) {
                            QuranHaptics.soft()
                            store.isEditingJournalNote = true
                            notesNavPath.append(.editor(NoteEditorRoute(note: QuranJournalNote(paperStyle: store.defaultJournalPaperStyle))))
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 42)
                    .quranEditorialSurface(cornerRadius: 20)
                }
            } else {
                if !pinned.isEmpty {
                    HStack(spacing: 6) {
                        QuranSymmetricalPinIcon(size: 11.5, filled: true)
                            .foregroundStyle(t.accent)

                        Text(L.pinnedLabel(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)

                        Text("\(pinned.count)")
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .padding(.horizontal, 6.5)
                            .frame(height: 17)
                            .background(t.accent.opacity(isDarkResolved ? 0.18 : 0.10), in: Capsule())
                    }
                    .padding(.leading, 2)

                    LazyVStack(spacing: 10) {
                        ForEach(pinned) { note in
                            swipeableNoteRow(note, tokens: t, lang: lang)
                        }
                    }
                }

                if !others.isEmpty {
                    if !pinned.isEmpty {
                        Text(L.allNotesLabel(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)
                            .padding(.top, 4)
                    }

                    journalScrollRevealList(others, tokens: t, lang: lang)
                }
            }
        }
    }

    private struct JournalScrollMetrics: Equatable {
        let progress: CGFloat
        let viewportHeight: CGFloat
    }

    private var floatingTimelineTrackY: CGFloat {
        let minY: CGFloat = 94
        let maxY: CGFloat = max(minY + 40, journalViewportHeight - 126)
        return minY + journalScrollProgress * (maxY - minY)
    }

    private var activeScrollingTimelineDate: Date? {
        let others = filteredJournalNotes.filter { !$0.isPinned }
        guard !others.isEmpty else { return nil }
        let targetY = floatingTimelineTrackY
        var closestNote: QuranJournalNote? = nil
        var bestDist = CGFloat.greatestFiniteMagnitude
        for note in others {
            if let midY = noteMidYByID[note.id],
               midY > -120 && midY < journalViewportHeight + 120 {
                let dist = abs(midY - targetY)
                if dist < bestDist {
                    bestDist = dist
                    closestNote = note
                }
            }
        }
        if let closestNote {
            return closestNote.updatedAt
        }
        let fallbackIdx = min(
            others.count - 1,
            max(0, Int((journalScrollProgress * CGFloat(max(0, others.count - 1))).rounded()))
        )
        return others[fallbackIdx].updatedAt
    }

    private func scheduleTimelineAutoHide() {
        scrollHideTask?.cancel()
        scrollHideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 650_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(QuranLiquidSpring.viscous) {
                isScrollingJournal = false
            }
        }
    }

    private func journalScrollRevealList(
        _ notes: [QuranJournalNote],
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let cal = Calendar.current
        let activeDate = activeScrollingTimelineDate

        return LazyVStack(spacing: 0) {
            ForEach(Array(notes.enumerated()), id: \.element.id) { index, note in
                let isFirstOfDay: Bool = {
                    guard index > 0 else { return true }
                    return !cal.isDate(notes[index - 1].updatedAt, inSameDayAs: note.updatedAt)
                }()
                let isLastItem = (index == notes.count - 1)
                let dotColor = note.tint != .none ? note.tint.swatchColor : t.accent
                let isActiveNode: Bool = {
                    guard let activeDate else { return false }
                    return abs(note.updatedAt.timeIntervalSince(activeDate)) < 1.0
                }()

                swipeableNoteRow(note, tokens: t, lang: lang)
                    .padding(.leading, isScrollingJournal ? 18 : 0)
                    .padding(.bottom, isLastItem ? 0 : 10)
                    .overlay(alignment: .leading) {
                        // Ultra-thin connected Path timeline thread — revealed ONLY while scrolling!
                        VStack(spacing: 0) {
                            Rectangle()
                                .fill(index == 0 ? Color.clear : t.accent.opacity(isDarkResolved ? 0.34 : 0.26))
                                .frame(width: 1, height: 22)

                            Circle()
                                .fill(isActiveNode || isFirstOfDay ? dotColor : t.elevatedSurface)
                                .frame(width: isActiveNode ? 7 : 5.5, height: isActiveNode ? 7 : 5.5)
                                .overlay(
                                    Circle()
                                        .strokeBorder(dotColor, lineWidth: isActiveNode || isFirstOfDay ? 0 : 1.25)
                                )
                                .shadow(
                                    color: isActiveNode ? dotColor.opacity(0.45) : .clear,
                                    radius: 4,
                                    x: 0,
                                    y: 0
                                )

                            Rectangle()
                                .fill(isLastItem ? Color.clear : t.accent.opacity(isDarkResolved ? 0.34 : 0.26))
                                .frame(width: 1)
                                .frame(maxHeight: .infinity)
                        }
                        .frame(width: 10)
                        .opacity(isScrollingJournal ? 1 : 0)
                        .scaleEffect(x: isScrollingJournal ? 1 : 0.6, y: 1, anchor: .leading)
                        .allowsHitTesting(false)
                    }
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.frame(in: .named("journalScrollViewport")).midY
                    } action: { midY in
                        noteMidYByID[note.id] = midY
                    }
            }
        }
    }

    private func swipeableNoteRow(
        _ note: QuranJournalNote,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        QuranSwipeActionRow(
            cornerRadius: 18,
            leadingAction: QuranSwipeActionSpec(
                title: note.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang),
                systemIcon: note.isPinned ? "pin.slash.fill" : "pin.fill",
                tint: t.accent,
                action: {
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.togglePinJournalNote(id: note.id)
                    }
                }
            ),
            trailingAction: QuranSwipeActionSpec(
                title: L.deleteLabel(lang),
                systemIcon: "trash.fill",
                tint: Color(red: 0.86, green: 0.27, blue: 0.25),
                action: {
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.deleteJournalNote(id: note.id)
                    }
                }
            )
        ) {
            noteCard(note, tokens: t, lang: lang)
        }
    }

    private func emptySearchCard(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(spacing: 8) {
            QuranRoundedIcon(glyph: .searchLens, size: 22, weight: .regular)
                .foregroundStyle(t.secondaryInk.opacity(0.6))
            Text(L.noResults(lang, trimmedSearch))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(t.primaryInk)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func noteCard(_ note: QuranJournalNote, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let isDark = isDarkResolved
        let accent = note.tint != .none ? note.tint.swatchColor : t.accent
        let wash = note.tint != .none ? note.tint.washColor(isDark: isDark).opacity(0.42) : Color.clear

        return Button {
            QuranHaptics.light()
            isSearchFocused = false
            store.isEditingJournalNote = true
            notesNavPath.append(.editor(NoteEditorRoute(note: note)))
        } label: {
            noteCardBody(note, accent: accent, wash: wash, isDark: isDark, tokens: t, lang: lang)
        }
        .quranElasticCardPress()
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contextMenu {
            noteContextMenu(note, isDark: isDark, lang: lang)
        }
    }

    @ViewBuilder
    private func noteContextMenu(_ note: QuranJournalNote, isDark: Bool, lang: AppLanguage) -> some View {
        Button {
            withAnimation(QuranLiquidSpring.viscous) {
                store.togglePinJournalNote(id: note.id)
            }
        } label: {
            Label(note.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang), systemImage: note.isPinned ? "pin.slash" : "pin")
        }
        Button {
            QuranShareCardRenderer.shareNote(
                note: note,
                theme: store.effectiveTheme,
                isDark: isDark,
                fontChoice: store.arabicFontChoice,
                language: lang
            )
        } label: {
            Label(L.shareCard(lang), systemImage: "square.and.arrow.up")
        }
        Button(role: .destructive) {
            withAnimation(QuranLiquidSpring.viscous) {
                store.deleteJournalNote(id: note.id)
            }
        } label: {
            Label(L.deleteLabel(lang), systemImage: "trash")
        }
    }

    private enum NotePreviewSlice: Identifiable {
        case text(id: UUID, content: String)
        case checklist(id: UUID, items: [JournalTodoItem], doneCount: Int, totalCount: Int)
        case quote(id: UUID, verse: QuotedVerse)
        case photos(id: UUID, fileNames: [String])

        var id: UUID {
            switch self {
            case .text(let id, _), .checklist(let id, _, _, _), .quote(let id, _), .photos(let id, _):
                return id
            }
        }
    }

    private func orderedPreviewSlices(for note: QuranJournalNote) -> [NotePreviewSlice] {
        var slices: [NotePreviewSlice] = []
        var bufferedPhotos: [String] = []
        var bufferedPhotoID = UUID()

        func flushPhotos() {
            if !bufferedPhotos.isEmpty {
                slices.append(.photos(id: bufferedPhotoID, fileNames: bufferedPhotos))
                bufferedPhotos = []
            }
        }

        for block in note.blocks {
            switch block {
            case .text(let id, let plain, _):
                let trimmed = plain.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    flushPhotos()
                    slices.append(.text(id: id, content: trimmed))
                }
            case .checklist(let id, let items):
                let meaningful = items.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                if !meaningful.isEmpty {
                    flushPhotos()
                    let done = meaningful.filter(\.isCompleted).count
                    slices.append(.checklist(id: id, items: meaningful, doneCount: done, totalCount: meaningful.count))
                }
            case .quote(let id, let verse):
                flushPhotos()
                slices.append(.quote(id: id, verse: verse))
            case .photo(let id, let fileName, _):
                if bufferedPhotos.isEmpty { bufferedPhotoID = id }
                bufferedPhotos.append(fileName)
            }
        }
        flushPhotos()
        return Array(slices.prefix(4))
    }

    private func noteCardBody(
        _ note: QuranJournalNote,
        accent: Color,
        wash: Color,
        isDark: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let allPreviewSlices = orderedPreviewSlices(for: note)
        let previewSlices = note.isPinned ? Array(allPreviewSlices.prefix(2)) : allPreviewSlices
        let pageFill = note.tint.journalPageColor(isDark: isDark, fallback: t.elevatedSurface)
        let cardShape = RoundedRectangle(cornerRadius: 18, style: .continuous)

        return VStack(alignment: .leading, spacing: 9) {
            // Card Header: Symmetrical Rounded Pin Orb + Full Title (Never Truncated When Pinned!) + Date
            HStack(alignment: note.isPinned ? .top : .center, spacing: 8) {
                if note.isPinned {
                    ZStack {
                        Circle()
                            .fill(accent.opacity(isDark ? 0.22 : 0.13))
                        QuranSymmetricalPinIcon(size: 11, filled: true)
                            .foregroundStyle(accent)
                    }
                    .frame(width: 22, height: 22)
                    .padding(.top, 1)
                }

                Text(note.displayTitle)
                    .font(.system(size: note.isPinned ? 15.5 : 15, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(note.isPinned ? nil : 1)
                    .fixedSize(horizontal: false, vertical: note.isPinned)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 4)

                if note.paperStyle != .plain {
                    Image(systemName: note.paperStyle.systemIcon)
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk.opacity(0.75))
                        .frame(width: 20, height: 20)
                        .background(t.primaryInk.opacity(isDark ? 0.08 : 0.05), in: Circle())
                }

                Text(note.updatedAt, style: .date)
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.82))
                    .padding(.top, note.isPinned ? 2 : 0)
            }

            if let emotion = note.emotionLog {
                JournalEmotionCompactPill(emotion: emotion, language: lang, tokens: t, isDark: isDark)
            }

            // Exact Block-Order Preview Slices (Matches Order Authored Inside Note!)
            ForEach(previewSlices) { slice in
                switch slice {
                case .text(_, let content):
                    Text(content)
                        .font(.system(size: 13))
                        .foregroundStyle(t.primaryInk.opacity(isDark ? 0.88 : 0.80))
                        .lineSpacing(3.2)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)

                case .checklist(_, let items, let doneCount, let totalCount):
                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(items.prefix(2)) { item in
                            HStack(spacing: 7) {
                                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(item.isCompleted ? accent : t.secondaryInk.opacity(0.65))
                                Text(item.text)
                                    .font(.system(size: 12.5))
                                    .strikethrough(item.isCompleted, color: t.secondaryInk.opacity(0.6))
                                    .foregroundStyle(item.isCompleted ? t.secondaryInk.opacity(0.65) : t.primaryInk.opacity(0.88))
                                    .lineLimit(1)
                            }
                        }
                        if totalCount > 2 {
                            Text("+\(totalCount - 2) · \(doneCount)/\(totalCount)")
                                .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.secondaryInk.opacity(0.72))
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(t.insetSurface.opacity(0.55), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                case .quote(_, let quote):
                    quotedSnippetChip(quote, accent: accent, isDark: isDark, tokens: t, lang: lang)

                case .photos(_, let fileNames):
                    if fileNames.count == 1,
                       let thumb = JournalPhotoStorage.loadThumbnail(named: fileNames[0], maxPixelSize: 420) {
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: 82)
                            .overlay {
                                Image(uiImage: thumb)
                                    .resizable()
                                    .scaledToFill()
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(t.hairline, lineWidth: 0.7)
                            )
                    } else if fileNames.count > 1 {
                        HStack(spacing: 7) {
                            ForEach(Array(fileNames.prefix(3).enumerated()), id: \.offset) { idx, fName in
                                if let thumb = JournalPhotoStorage.loadThumbnail(named: fName, maxPixelSize: 260) {
                                    ZStack(alignment: .bottomTrailing) {
                                        Color.clear
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 72)
                                            .overlay {
                                                Image(uiImage: thumb)
                                                    .resizable()
                                                    .scaledToFill()
                                            }
                                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                                    .strokeBorder(t.hairline, lineWidth: 0.7)
                                            )

                                        if idx == 2 && fileNames.count > 3 {
                                            Text("+\(fileNames.count - 3)")
                                                .font(.system(size: 10, weight: .bold).monospacedDigit())
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.black.opacity(0.62), in: Capsule())
                                                .padding(5)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                cardShape.fill(pageFill)
                if note.isPinned && note.tint == .none {
                    cardShape.fill(
                        LinearGradient(
                            colors: [
                                accent.opacity(isDark ? 0.10 : 0.05),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
                if note.paperStyle != .plain {
                    JournalCardPaperMotif(style: note.paperStyle, accent: accent, isDark: isDark, ink: t.primaryInk)
                }
            }
        }
        .clipShape(cardShape)
        .overlay(
            cardShape.strokeBorder(
                note.isPinned
                    ? accent.opacity(isDark ? 0.34 : 0.22)
                    : (note.tint != .none ? accent.opacity(isDark ? 0.26 : 0.18) : t.hairline),
                lineWidth: note.isPinned ? 0.95 : 0.75
            )
        )
    }

    private func quotedSnippetChip(
        _ quote: QuotedVerse,
        accent: Color,
        isDark: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(accent.opacity(0.85))
                .frame(width: 2.5)
            VStack(alignment: .leading, spacing: 2) {
                Text("QS. \(quote.surahName) · \(quote.referenceBadge)")
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(accent)
                Text(quote.translation(for: lang))
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.primaryInk.opacity(0.80))
                    .lineLimit(quote.isRange ? 2 : 1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(accent.opacity(isDark ? 0.14 : 0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    @ViewBuilder
    private func textHighlightCardItem(_ h: QuranTextHighlight, lang: AppLanguage) -> some View {
        let t = theme.tokens
        if let s = repository.surah(h.surahNumber),
           let a = repository.ayah(surah: h.surahNumber, ayah: h.ayahNumber) {
            QuranSwipeActionRow(
                cornerRadius: 18,
                leadingAction: QuranSwipeActionSpec(
                    title: h.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang),
                    systemIcon: h.isPinned ? "pin.slash.fill" : "pin.fill",
                    tint: t.accent,
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinTextHighlight(id: h.id)
                        }
                    }
                ),
                trailingAction: QuranSwipeActionSpec(
                    title: L.deleteLabel(lang),
                    systemIcon: "trash.fill",
                    tint: Color(red: 0.86, green: 0.27, blue: 0.25),
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeTextHighlight(id: h.id)
                        }
                    }
                )
            ) {
                TextHighlightRowCard(
                    surah: s,
                    ayah: a,
                    highlight: h,
                    language: lang,
                    isDark: isDarkResolved,
                    onOpen: {
                        QuranHaptics.light()
                        store.openSurah(s.number, ayah: a.number, page: a.page)
                    },
                    onEdit: {
                        QuranHaptics.selection()
                        editingHighlight = h
                    },
                    onOpenTafsir: {
                        QuranHaptics.selection()
                        fullTafsirTarget = TafsirSheetTarget(surah: s, initialAyahNumber: a.number)
                    },
                    onTogglePin: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinTextHighlight(id: h.id)
                        }
                    },
                    onDelete: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeTextHighlight(id: h.id)
                        }
                    }
                )
            }
        }
    }

    @ViewBuilder
    private func bookmarkCardItem(_ bm: QuranBookmark, lang: AppLanguage) -> some View {
        let t = theme.tokens
        if let s = repository.surah(bm.surahNumber),
           let a = repository.ayah(surah: bm.surahNumber, ayah: bm.ayahNumber) {
            QuranSwipeActionRow(
                cornerRadius: 18,
                leadingAction: QuranSwipeActionSpec(
                    title: bm.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang),
                    systemIcon: bm.isPinned ? "pin.slash.fill" : "pin.fill",
                    tint: t.accent,
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinBookmark(id: bm.id)
                        }
                    }
                ),
                trailingAction: QuranSwipeActionSpec(
                    title: L.deleteLabel(lang),
                    systemIcon: "trash.fill",
                    tint: Color(red: 0.86, green: 0.27, blue: 0.25),
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeBookmark(id: bm.id)
                        }
                    }
                )
            ) {
                BookmarkRowCard(
                    surah: s,
                    ayah: a,
                    bookmark: bm,
                    language: lang,
                    isDark: isDarkResolved,
                    onOpen: {
                        QuranHaptics.light()
                        store.openSurah(s.number, ayah: a.number, page: a.page)
                    },
                    onOpenTafsir: {
                        QuranHaptics.selection()
                        fullTafsirTarget = TafsirSheetTarget(surah: s, initialAyahNumber: a.number)
                    },
                    onTogglePin: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinBookmark(id: bm.id)
                        }
                    },
                    onDelete: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeBookmark(id: bm.id)
                        }
                    }
                )
            }
        }
    }

    // MARK: - Reading History removed (accessible cleanly from Last Read card on Read tab)
}

// MARK: - Rich Text Commands, Active Style State & RTF Persistence Codec

private enum RichFormatCommand {
    case bold
    case italic
    case underline
    case strikethrough
    case heading
    case bullet
    case highlight
    case alignLeft
    case alignCenter
    case alignRight
}

private struct RichFormatActiveState: Equatable {
    var isBold: Bool = false
    var isItalic: Bool = false
    var isUnderline: Bool = false
    var isStrikethrough: Bool = false
    var isHeading: Bool = false
    var isHighlight: Bool = false
    var isBullet: Bool = false
    var alignment: NSTextAlignment = .left
}

private enum RichTextCodec {
    static let bodyFontSize: CGFloat = 16.5
    static let headingFontSize: CGFloat = 20.5
    static let linePitch: CGFloat = 28.0
    static let firstRuleY: CGFloat = 24.8

    static func resolvedUIColor(_ color: Color, isDark: Bool) -> UIColor {
        let trait = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        return UIColor(color).resolvedColor(with: trait)
    }

    static func makeParagraphStyle(alignment: NSTextAlignment = .left) -> NSMutableParagraphStyle {
        let para = NSMutableParagraphStyle()
        para.minimumLineHeight = linePitch
        para.maximumLineHeight = linePitch
        para.lineSpacing = 0
        para.paragraphSpacing = 0
        para.alignment = alignment
        return para
    }

    static func decode(
        plainText: String,
        rtfBase64: String?,
        inkColor: UIColor,
        accentColor: UIColor? = nil,
        isDark: Bool = false
    ) -> NSAttributedString {
        if let b64 = rtfBase64,
           let data = Data(base64Encoded: b64),
           let parsed = try? NSMutableAttributedString(
               data: data,
               options: [.documentType: NSAttributedString.DocumentType.rtf],
               documentAttributes: nil
           ) {
            normalizeInkAndLineMetrics(parsed, to: inkColor, accentColor: accentColor, isDark: isDark)
            return parsed
        }
        return NSAttributedString(
            string: plainText,
            attributes: [
                .font: UIFont.systemFont(ofSize: bodyFontSize, weight: .regular),
                .foregroundColor: inkColor,
                .paragraphStyle: makeParagraphStyle()
            ]
        )
    }

    static func encodeRTF(_ attr: NSAttributedString) -> String? {
        guard attr.length > 0 else { return nil }
        let full = NSRange(location: 0, length: attr.length)
        guard let data = try? attr.data(
            from: full,
            documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf]
        ) else { return nil }
        return data.base64EncodedString()
    }

    static func mergeBlocks(
        firstPlain: String, firstRTF: String?,
        secondPlain: String, secondRTF: String?,
        inkColor: UIColor,
        accentColor: UIColor? = nil,
        isDark: Bool = false
    ) -> (plainText: String, rtfBase64: String?) {
        let aTrim = firstPlain.trimmingCharacters(in: .whitespacesAndNewlines)
        let bTrim = secondPlain.trimmingCharacters(in: .whitespacesAndNewlines)
        if aTrim.isEmpty { return (secondPlain, secondRTF) }
        if bTrim.isEmpty { return (firstPlain, firstRTF) }

        let mut = NSMutableAttributedString(attributedString: decode(plainText: firstPlain, rtfBase64: firstRTF, inkColor: inkColor, accentColor: accentColor, isDark: isDark))
        if !mut.string.hasSuffix("\n") {
            mut.append(NSAttributedString(string: "\n", attributes: defaultTypingAttributes(inkColor: inkColor)))
        }
        mut.append(decode(plainText: secondPlain, rtfBase64: secondRTF, inkColor: inkColor, accentColor: accentColor, isDark: isDark))
        return (mut.string, encodeRTF(mut))
    }

    static func normalizeInkAndLineMetrics(
        _ attr: NSMutableAttributedString,
        to inkColor: UIColor,
        accentColor: UIColor? = nil,
        isDark: Bool = false
    ) {
        let full = NSRange(location: 0, length: attr.length)
        guard full.length > 0 else { return }
        attr.beginEditing()
        // Always enforce current theme/mode resolved ink so Light-saved RTF text never becomes dark-on-dark in Dark Mode!
        attr.addAttribute(.foregroundColor, value: inkColor, range: full)
        if let accentColor {
            let normalizedHighlight = accentColor.withAlphaComponent(isDark ? 0.30 : 0.22)
            attr.enumerateAttribute(.backgroundColor, in: full, options: []) { value, range, _ in
                if value != nil {
                    attr.addAttribute(.backgroundColor, value: normalizedHighlight, range: range)
                }
            }
        }
        attr.enumerateAttribute(.font, in: full, options: []) { value, range, _ in
            if let f = value as? UIFont, f.pointSize > headingFontSize {
                let traits = f.fontDescriptor.symbolicTraits
                if let desc = f.fontDescriptor.withSymbolicTraits(traits) {
                    attr.addAttribute(.font, value: UIFont(descriptor: desc, size: headingFontSize), range: range)
                } else {
                    attr.addAttribute(.font, value: UIFont.systemFont(ofSize: headingFontSize, weight: .bold), range: range)
                }
            }
        }
        attr.enumerateAttribute(.paragraphStyle, in: full, options: []) { value, range, _ in
            let align = (value as? NSParagraphStyle)?.alignment ?? .left
            attr.addAttribute(.paragraphStyle, value: makeParagraphStyle(alignment: align), range: range)
        }
        attr.endEditing()
    }

    static func defaultTypingAttributes(inkColor: UIColor, alignment: NSTextAlignment = .left) -> [NSAttributedString.Key: Any] {
        [
            .font: UIFont.systemFont(ofSize: bodyFontSize, weight: .regular),
            .foregroundColor: inkColor,
            .paragraphStyle: makeParagraphStyle(alignment: alignment)
        ]
    }
}

private final class WeakTextViewBox {
    weak var view: UITextView?
    init(_ view: UITextView) { self.view = view }
}

@MainActor
private final class RichEditorCoordinator: ObservableObject {
    weak var activeTextView: UITextView?
    var activeBlockID: UUID?
    var activeCursorLocation: Int = 0
    var savedInsertBlockID: UUID?
    var savedInsertCursorLocation: Int?
    var pendingFocusBlockID: UUID?

    private var mountedTextViews: [UUID: WeakTextViewBox] = [:]

    @Published var isKeyboardActive: Bool = false
    @Published var activeFormat = RichFormatActiveState()
    @Published var layoutRevision: Int = 0

    var currentInkColor: UIColor = .label
    var currentAccentColor: UIColor = .systemBlue

    func register(_ tv: UITextView, for id: UUID) {
        mountedTextViews[id] = WeakTextViewBox(tv)
        if pendingFocusBlockID == id {
            pendingFocusBlockID = nil
            DispatchQueue.main.async {
                self.focus(blockID: id, moveCursorToEnd: true)
            }
        }
    }

    func flushActiveTextView(update: (UUID, String, String?) -> Void) {
        guard let blockID = activeBlockID,
              let tv = mountedTextViews[blockID]?.view ?? activeTextView else { return }
        let plain = tv.text ?? ""
        let rtf = RichTextCodec.encodeRTF(tv.attributedText ?? NSAttributedString())
        update(blockID, plain, rtf)
    }

    func snapshotCursorForInsertion() {
        savedInsertBlockID = activeBlockID
        savedInsertCursorLocation = activeTextView?.selectedRange.location ?? activeCursorLocation
    }

    func dismissKeyboard() {
        activeTextView?.resignFirstResponder()
        quranDismissKeyboard()
        isKeyboardActive = false
    }

    func focus(blockID: UUID, moveCursorToEnd: Bool = true) {
        activeBlockID = blockID
        if let tv = mountedTextViews[blockID]?.view {
            activeTextView = tv
            if moveCursorToEnd {
                let end = (tv.text as NSString?)?.length ?? 0
                tv.selectedRange = NSRange(location: end, length: 0)
            }
            tv.becomeFirstResponder()
        } else {
            pendingFocusBlockID = blockID
        }
    }

    func refreshActiveFormat(from tv: UITextView) {
        let range = tv.selectedRange
        let storage = tv.textStorage
        let attrs: [NSAttributedString.Key: Any] = {
            if storage.length > 0 {
                let loc = min(max(0, range.length > 0 ? range.location : max(0, range.location - 1)), storage.length - 1)
                return storage.attributes(at: loc, effectiveRange: nil)
            }
            return tv.typingAttributes
        }()

        let font = (attrs[.font] as? UIFont) ?? UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize)
        let traits = font.fontDescriptor.symbolicTraits
        let underline = ((attrs[.underlineStyle] as? Int) ?? 0) != 0
        let strike = ((attrs[.strikethroughStyle] as? Int) ?? 0) != 0
        let highlight = attrs[.backgroundColor] != nil
        let para = attrs[.paragraphStyle] as? NSParagraphStyle

        let nsStr = storage.string as NSString
        let lineText: String = {
            guard nsStr.length > 0 else { return "" }
            let safeRange = NSRange(location: min(range.location, nsStr.length), length: 0)
            let pRange = nsStr.paragraphRange(for: safeRange)
            return nsStr.substring(with: pRange)
        }()

        let nextState = RichFormatActiveState(
            isBold: traits.contains(.traitBold) && font.pointSize < 20,
            isItalic: traits.contains(.traitItalic),
            isUnderline: underline,
            isStrikethrough: strike,
            isHeading: font.pointSize >= 20,
            isHighlight: highlight,
            isBullet: lineText.hasPrefix("• "),
            alignment: para?.alignment ?? .left
        )
        if activeFormat != nextState {
            activeFormat = nextState
        }
    }

    func apply(_ command: RichFormatCommand, fallbackBlockID: UUID?) {
        if activeTextView == nil, let fb = activeBlockID ?? fallbackBlockID, let tv = mountedTextViews[fb]?.view {
            activeTextView = tv
            activeBlockID = fb
        }
        guard let tv = activeTextView else { return }
        if !tv.isFirstResponder {
            tv.becomeFirstResponder()
        }
        let range = tv.selectedRange
        let storage = tv.textStorage

        switch command {
        case .bold:
            toggleTrait(.traitBold, on: tv, range: range)
        case .italic:
            toggleTrait(.traitItalic, on: tv, range: range)
        case .underline:
            toggleIntAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, on: tv, range: range)
        case .strikethrough:
            toggleIntAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, on: tv, range: range)
        case .highlight:
            toggleHighlight(on: tv, range: range)
        case .heading:
            toggleHeading(on: tv, storage: storage, range: range)
        case .bullet:
            toggleLinePrefix("• ", on: tv, storage: storage, range: range)
        case .alignLeft:
            setAlignment(.left, on: tv, storage: storage, range: range)
        case .alignCenter:
            setAlignment(.center, on: tv, storage: storage, range: range)
        case .alignRight:
            setAlignment(.right, on: tv, storage: storage, range: range)
        }

        tv.invalidateIntrinsicContentSize()
        layoutRevision &+= 1
        tv.delegate?.textViewDidChange?(tv)
        refreshActiveFormat(from: tv)
        QuranHaptics.light()
    }

    private func toggleTrait(_ trait: UIFontDescriptor.SymbolicTraits, on tv: UITextView, range: NSRange) {
        let storage = tv.textStorage
        if range.length > 0 {
            let sampleFont = (storage.attribute(.font, at: range.location, effectiveRange: nil) as? UIFont)
                ?? UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize)
            let shouldAdd = !sampleFont.fontDescriptor.symbolicTraits.contains(trait)
            storage.beginEditing()
            storage.enumerateAttribute(.font, in: range, options: []) { value, subRange, _ in
                let font = (value as? UIFont) ?? UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize)
                var traits = font.fontDescriptor.symbolicTraits
                if shouldAdd { traits.insert(trait) } else { traits.remove(trait) }
                if let desc = font.fontDescriptor.withSymbolicTraits(traits) {
                    storage.addAttribute(.font, value: UIFont(descriptor: desc, size: font.pointSize), range: subRange)
                }
            }
            storage.endEditing()
        } else {
            var attrs = tv.typingAttributes
            let font = (attrs[.font] as? UIFont) ?? UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize)
            var traits = font.fontDescriptor.symbolicTraits
            if traits.contains(trait) { traits.remove(trait) } else { traits.insert(trait) }
            if let desc = font.fontDescriptor.withSymbolicTraits(traits) {
                attrs[.font] = UIFont(descriptor: desc, size: font.pointSize)
                tv.typingAttributes = attrs
            }
        }
    }

    private func toggleIntAttribute(_ key: NSAttributedString.Key, value: Int, on tv: UITextView, range: NSRange) {
        let storage = tv.textStorage
        if range.length > 0 {
            let current = (storage.attribute(key, at: range.location, effectiveRange: nil) as? Int) ?? 0
            storage.beginEditing()
            if current == 0 {
                storage.addAttribute(key, value: value, range: range)
            } else {
                storage.removeAttribute(key, range: range)
            }
            storage.endEditing()
        } else {
            var attrs = tv.typingAttributes
            let current = (attrs[key] as? Int) ?? 0
            attrs[key] = current == 0 ? value : 0
            tv.typingAttributes = attrs
        }
    }

    private func toggleHighlight(on tv: UITextView, range: NSRange) {
        let storage = tv.textStorage
        let tint = currentAccentColor.withAlphaComponent(0.24)
        if range.length > 0 {
            let existing = storage.attribute(.backgroundColor, at: range.location, effectiveRange: nil)
            storage.beginEditing()
            if existing == nil {
                storage.addAttribute(.backgroundColor, value: tint, range: range)
            } else {
                storage.removeAttribute(.backgroundColor, range: range)
            }
            storage.endEditing()
        } else {
            var attrs = tv.typingAttributes
            if attrs[.backgroundColor] == nil {
                attrs[.backgroundColor] = tint
            } else {
                attrs.removeValue(forKey: .backgroundColor)
            }
            tv.typingAttributes = attrs
        }
    }

    private func toggleHeading(on tv: UITextView, storage: NSTextStorage, range: NSRange) {
        let nsStr = storage.string as NSString
        let safeLoc = min(range.location, nsStr.length)
        let lineRange = nsStr.paragraphRange(for: NSRange(location: safeLoc, length: min(range.length, nsStr.length - safeLoc)))
        let isCurrentlyHeading: Bool = {
            if lineRange.length > 0 {
                let f = (storage.attribute(.font, at: lineRange.location, effectiveRange: nil) as? UIFont)
                return (f?.pointSize ?? 0) >= 20
            }
            let f = (tv.typingAttributes[.font] as? UIFont)
            return (f?.pointSize ?? 0) >= 20
        }()
        let nextFont = isCurrentlyHeading
            ? UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize, weight: .regular)
            : UIFont.systemFont(ofSize: RichTextCodec.headingFontSize, weight: .bold)

        if lineRange.length > 0 {
            storage.beginEditing()
            storage.addAttribute(.font, value: nextFont, range: lineRange)
            storage.endEditing()
        }
        var attrs = tv.typingAttributes
        attrs[.font] = nextFont
        tv.typingAttributes = attrs
    }

    private func toggleLinePrefix(_ prefix: String, on tv: UITextView, storage: NSTextStorage, range: NSRange) {
        let nsStr = storage.string as NSString
        let safeLoc = min(range.location, nsStr.length)
        let paraRange = nsStr.paragraphRange(for: NSRange(location: safeLoc, length: 0))
        let lineText = nsStr.substring(with: paraRange)
        let pLen = (prefix as NSString).length
        storage.beginEditing()
        if lineText.hasPrefix(prefix) {
            storage.replaceCharacters(in: NSRange(location: paraRange.location, length: pLen), with: "")
            tv.selectedRange = NSRange(location: max(paraRange.location, safeLoc - pLen), length: 0)
        } else {
            let insert = NSAttributedString(string: prefix, attributes: RichTextCodec.defaultTypingAttributes(inkColor: currentInkColor))
            storage.insert(insert, at: paraRange.location)
            tv.selectedRange = NSRange(location: safeLoc + pLen, length: 0)
        }
        storage.endEditing()
    }

    private func setAlignment(_ alignment: NSTextAlignment, on tv: UITextView, storage: NSTextStorage, range: NSRange) {
        let nsStr = storage.string as NSString
        let safeLoc = min(range.location, nsStr.length)
        let paraRange = nsStr.paragraphRange(for: NSRange(location: safeLoc, length: min(range.length, nsStr.length - safeLoc)))
        let style = RichTextCodec.makeParagraphStyle(alignment: alignment)
        if paraRange.length > 0 {
            storage.beginEditing()
            storage.addAttribute(.paragraphStyle, value: style, range: paraRange)
            storage.endEditing()
        }
        var attrs = tv.typingAttributes
        attrs[.paragraphStyle] = style
        tv.typingAttributes = attrs
    }

    func splitTextForInsertion(blockID: UUID) -> (beforePlain: String, beforeRTF: String?, afterPlain: String, afterRTF: String?)? {
        guard let tv = mountedTextViews[blockID]?.view ?? activeTextView else { return nil }
        let full = tv.attributedText ?? NSAttributedString()
        guard full.length > 0 else {
            return ("", nil, "", nil)
        }
        let rawLoc = (savedInsertBlockID == blockID ? savedInsertCursorLocation : nil) ?? activeCursorLocation
        savedInsertBlockID = nil
        savedInsertCursorLocation = nil

        let clamped = min(max(0, rawLoc), full.length)
        if clamped >= full.length - 1 {
            return (full.string, RichTextCodec.encodeRTF(full), "", nil)
        }

        let nsStr = full.string as NSString
        let paraRange = nsStr.paragraphRange(for: NSRange(location: clamped, length: 0))
        let splitIdx = min(full.length, paraRange.location + paraRange.length)
        let beforeAttr = full.attributedSubstring(from: NSRange(location: 0, length: splitIdx))
        let afterAttr = splitIdx < full.length
            ? full.attributedSubstring(from: NSRange(location: splitIdx, length: full.length - splitIdx))
            : NSAttributedString()

        let trimmedBefore = beforeAttr.string.hasSuffix("\n") && beforeAttr.length > 0
            ? beforeAttr.attributedSubstring(from: NSRange(location: 0, length: beforeAttr.length - 1))
            : beforeAttr

        return (
            trimmedBefore.string,
            RichTextCodec.encodeRTF(trimmedBefore),
            afterAttr.string,
            RichTextCodec.encodeRTF(afterAttr)
        )
    }
}

// MARK: - Auto-Sizing Rich UITextView Block

private struct RichNoteTextView: UIViewRepresentable {
    let blockID: UUID
    let plainText: String
    let rtfBase64: String?
    let placeholder: String
    let inkColor: UIColor
    let accentColor: UIColor
    let isDark: Bool
    let themeID: String
    let layoutRevision: Int
    @ObservedObject var coordinator: RichEditorCoordinator
    let onChange: (String, String?) -> Void

    func makeCoordinator() -> Delegate {
        Delegate(parent: self)
    }

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.isScrollEnabled = false
        tv.backgroundColor = .clear
        // Zero vertical container inset + locked 28.0pt linePitch guarantees 100% baseline-to-line precision!
        tv.textContainerInset = .zero
        tv.textContainer.lineFragmentPadding = 0
        tv.allowsEditingTextAttributes = true
        tv.overrideUserInterfaceStyle = isDark ? .dark : .light
        tv.textColor = inkColor
        tv.tintColor = accentColor
        tv.attributedText = RichTextCodec.decode(
            plainText: plainText,
            rtfBase64: rtfBase64,
            inkColor: inkColor,
            accentColor: accentColor,
            isDark: isDark
        )
        tv.typingAttributes = RichTextCodec.defaultTypingAttributes(inkColor: inkColor)
        tv.delegate = context.coordinator
        tv.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let placeholderLabel = UILabel()
        placeholderLabel.text = placeholder
        placeholderLabel.font = UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize, weight: .regular)
        placeholderLabel.textColor = inkColor.withAlphaComponent(isDark ? 0.44 : 0.38)
        placeholderLabel.numberOfLines = 1
        placeholderLabel.tag = 9901
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        tv.addSubview(placeholderLabel)
        NSLayoutConstraint.activate([
            placeholderLabel.topAnchor.constraint(equalTo: tv.topAnchor, constant: 8.3),
            placeholderLabel.leadingAnchor.constraint(equalTo: tv.leadingAnchor),
            placeholderLabel.trailingAnchor.constraint(equalTo: tv.trailingAnchor)
        ])
        placeholderLabel.isHidden = !plainText.isEmpty

        coordinator.register(tv, for: blockID)
        return tv
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        context.coordinator.parent = self
        coordinator.register(uiView, for: blockID)
        uiView.overrideUserInterfaceStyle = isDark ? .dark : .light
        uiView.textColor = inkColor
        uiView.tintColor = accentColor

        if let ph = uiView.viewWithTag(9901) as? UILabel {
            ph.text = placeholder
            ph.textColor = inkColor.withAlphaComponent(isDark ? 0.44 : 0.38)
            ph.isHidden = !uiView.text.isEmpty
        }

        let themeModeChanged = (context.coordinator.lastIsDark != isDark || context.coordinator.lastThemeID != themeID)
        let externalDataChanged = !uiView.isFirstResponder
            && (context.coordinator.lastPlainText != plainText || context.coordinator.lastRTF != rtfBase64)

        if context.coordinator.lastSyncedID != blockID || externalDataChanged || themeModeChanged {
            context.coordinator.lastSyncedID = blockID
            context.coordinator.lastPlainText = plainText
            context.coordinator.lastRTF = rtfBase64
            context.coordinator.lastIsDark = isDark
            context.coordinator.lastThemeID = themeID
            let selected = uiView.selectedRange
            if themeModeChanged && uiView.isFirstResponder, let existing = uiView.attributedText, existing.length > 0 {
                let mut = NSMutableAttributedString(attributedString: existing)
                RichTextCodec.normalizeInkAndLineMetrics(mut, to: inkColor, accentColor: accentColor, isDark: isDark)
                uiView.attributedText = mut
            } else {
                uiView.attributedText = RichTextCodec.decode(
                    plainText: plainText,
                    rtfBase64: rtfBase64,
                    inkColor: inkColor,
                    accentColor: accentColor,
                    isDark: isDark
                )
            }
            if uiView.isFirstResponder && selected.location <= uiView.attributedText.length {
                uiView.selectedRange = selected
            }
            uiView.typingAttributes = RichTextCodec.defaultTypingAttributes(inkColor: inkColor)
            uiView.invalidateIntrinsicContentSize()
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        _ = layoutRevision
        let targetWidth = max(120, proposal.width ?? UIScreen.main.bounds.width - 44)
        let fitting = uiView.sizeThatFits(CGSize(width: targetWidth, height: .greatestFiniteMagnitude))
        let pitch = RichTextCodec.linePitch
        let rawH = max(pitch, ceil(fitting.height))
        let snappedH = ceil(rawH / pitch) * pitch
        return CGSize(width: targetWidth, height: snappedH)
    }

    final class Delegate: NSObject, UITextViewDelegate {
        var parent: RichNoteTextView
        var lastSyncedID: UUID?
        var lastPlainText: String = ""
        var lastRTF: String?
        var lastIsDark: Bool
        var lastThemeID: String

        init(parent: RichNoteTextView) {
            self.parent = parent
            self.lastSyncedID = parent.blockID
            self.lastPlainText = parent.plainText
            self.lastRTF = parent.rtfBase64
            self.lastIsDark = parent.isDark
            self.lastThemeID = parent.themeID
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
            guard text == "\n", range.length == 0 else { return true }
            let storage = textView.textStorage
            let nsStr = storage.string as NSString
            guard range.location <= nsStr.length else { return true }

            let paraRange = nsStr.paragraphRange(for: NSRange(location: range.location, length: 0))
            let lineText = nsStr.substring(with: paraRange)
            let trimmedLine = lineText.trimmingCharacters(in: .newlines)

            if trimmedLine == "• " || trimmedLine == "•" {
                let removeLen = min(paraRange.length, (trimmedLine as NSString).length)
                storage.beginEditing()
                storage.replaceCharacters(in: NSRange(location: paraRange.location, length: removeLen), with: "")
                storage.endEditing()
                textView.selectedRange = NSRange(location: paraRange.location, length: 0)
                textView.typingAttributes = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                textViewDidChange(textView)
                return false
            } else if lineText.hasPrefix("• ") && range.location >= paraRange.location + 2 {
                let insertStr = "\n• "
                let attrs = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                storage.beginEditing()
                storage.replaceCharacters(in: range, with: NSAttributedString(string: insertStr, attributes: attrs))
                storage.endEditing()
                textView.selectedRange = NSRange(location: range.location + (insertStr as NSString).length, length: 0)
                textView.typingAttributes = attrs
                textViewDidChange(textView)
                return false
            }

            if let currentFont = textView.typingAttributes[.font] as? UIFont, currentFont.pointSize >= 20 {
                let bodyAttrs = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                storage.beginEditing()
                storage.replaceCharacters(in: range, with: NSAttributedString(string: "\n", attributes: bodyAttrs))
                storage.endEditing()
                textView.selectedRange = NSRange(location: range.location + 1, length: 0)
                textView.typingAttributes = bodyAttrs
                textViewDidChange(textView)
                return false
            }
            return true
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            parent.coordinator.activeTextView = textView
            parent.coordinator.activeBlockID = parent.blockID
            parent.coordinator.activeCursorLocation = textView.selectedRange.location
            parent.coordinator.isKeyboardActive = true
            parent.coordinator.refreshActiveFormat(from: textView)
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            parent.coordinator.activeCursorLocation = textView.selectedRange.location
            DispatchQueue.main.async {
                if !(self.parent.coordinator.activeTextView?.isFirstResponder ?? false) {
                    self.parent.coordinator.isKeyboardActive = false
                }
            }
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            if textView.isFirstResponder {
                parent.coordinator.activeTextView = textView
                parent.coordinator.activeBlockID = parent.blockID
                parent.coordinator.activeCursorLocation = textView.selectedRange.location
                parent.coordinator.refreshActiveFormat(from: textView)
            }
        }

        func textViewDidChange(_ textView: UITextView) {
            if let ph = textView.viewWithTag(9901) as? UILabel {
                ph.isHidden = !textView.text.isEmpty
            }
            textView.invalidateIntrinsicContentSize()
            let currentPlain = textView.text ?? ""
            let encoded = RichTextCodec.encodeRTF(textView.attributedText ?? NSAttributedString())
            lastPlainText = currentPlain
            lastRTF = encoded
            parent.onChange(currentPlain, encoded)
        }
    }
}

// MARK: - First-Class Native Interactive To-Do Checklist Block

private struct JournalChecklistBlockView: View {
    @Environment(\.quranTheme) private var theme
    let blockID: UUID
    let items: [JournalTodoItem]
    let accent: Color
    let language: AppLanguage
    var focusedTodoID: FocusState<UUID?>.Binding
    let onToggleItem: (UUID) -> Void
    let onUpdateText: (UUID, String) -> Void
    let onSubmitItem: (UUID) -> Void
    let onDeleteItem: (UUID) -> Void
    let onAddItem: () -> Void
    let onDeleteChecklist: () -> Void

    var body: some View {
        let t = theme.tokens
        let doneCount = items.filter(\.isCompleted).count
        let totalCount = max(1, items.count)
        let progress = Double(doneCount) / Double(totalCount)

        VStack(alignment: .leading, spacing: 10) {
            // Subtle To-Do Header with Live Completion Progress
            HStack(spacing: 8) {
                HStack(spacing: 5.5) {
                    Image(systemName: "checklist")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(accent)
                    Text(L.checklistLabel(language))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                }

                Spacer()

                HStack(spacing: 7) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(accent)
                                .frame(width: max(progress > 0 ? 5 : 0, geo.size.width * progress))
                                .animation(QuranLiquidSpring.morph, value: progress)
                        }
                    }
                    .frame(width: 44, height: 4)

                    Text("\(doneCount)/\(items.count)")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(doneCount == items.count && !items.isEmpty ? accent : t.secondaryInk)
                }

                Button(action: onDeleteChecklist) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 20, height: 20)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(.plain)
            }

            Divider().overlay(t.hairline)

            VStack(alignment: .leading, spacing: 9) {
                ForEach(items) { item in
                    HStack(alignment: .top, spacing: 11) {
                        Button {
                            onToggleItem(item.id)
                        } label: {
                            ZStack {
                                Circle()
                                    .strokeBorder(
                                        item.isCompleted ? accent : t.strongHairline.opacity(0.95),
                                        lineWidth: item.isCompleted ? 0 : 1.65
                                    )
                                    .background(
                                        Circle()
                                            .fill(item.isCompleted ? accent : Color.clear)
                                    )
                                    .frame(width: 22, height: 22)

                                if item.isCompleted {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundStyle(.white)
                                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                                }
                            }
                            .padding(.top, 1)
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)

                        TextField(
                            L.todoPlaceholder(language),
                            text: Binding(
                                get: { item.text },
                                set: { onUpdateText(item.id, $0) }
                            ),
                            axis: .vertical
                        )
                        .font(.system(size: 15.5, weight: .regular))
                        .foregroundStyle(item.isCompleted ? t.secondaryInk.opacity(0.62) : t.primaryInk)
                        .strikethrough(item.isCompleted, color: t.secondaryInk.opacity(0.55))
                        .focused(focusedTodoID, equals: item.id)
                        .submitLabel(.next)
                        .onChange(of: item.text) { _, nextVal in
                            if nextVal.contains("\n") {
                                let stripped = nextVal.replacingOccurrences(of: "\n", with: "")
                                onUpdateText(item.id, stripped)
                                onSubmitItem(item.id)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        if focusedTodoID.wrappedValue == item.id || items.count > 1 {
                            Button {
                                onDeleteItem(item.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.65))
                                    .frame(width: 22, height: 22)
                                    .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Button(action: onAddItem) {
                HStack(spacing: 7) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(accent)
                    Text(L.addTodoItem(language))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(accent)
                }
                .padding(.top, 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .quranEditorialSurface(cornerRadius: 18)
    }
}

// MARK: - Editorial Framed Journal Photo Block (Natural Aspect Ratio + Caption!)

private struct JournalPhotoBlockView: View {
    @Environment(\.quranTheme) private var theme
    let fileName: String
    let caption: String?
    let language: AppLanguage
    var isCaptionFocused: FocusState<UUID?>.Binding
    let blockID: UUID
    let onUpdateCaption: (String) -> Void
    let onExpand: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let t = theme.tokens
        let image = JournalPhotoStorage.loadImage(named: fileName)
        let captionText = caption ?? ""

        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                if let image {
                    let rawRatio = image.size.width / max(1.0, image.size.height)
                    // Clamp gracefully between 4:5 portrait (0.80) and 16:9 landscape (1.75) so layout is crisp & zero-overflow!
                    let clampedAspect = min(1.75, max(0.80, rawRatio))

                    Button(action: onExpand) {
                        Color.clear
                            .aspectRatio(clampedAspect, contentMode: .fit)
                            .frame(maxWidth: .infinity)
                            .overlay {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 15, style: .continuous)
                                    .strokeBorder(t.hairline, lineWidth: 0.65)
                            )
                    }
                    .buttonStyle(.plain)
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "photo")
                        Text("Photo unavailable")
                            .font(.system(size: 12.5))
                    }
                    .foregroundStyle(t.secondaryInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 92)
                    .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                // Clean Translucent Top-Right Controls (Expand + Remove)
                HStack(spacing: 6) {
                    if image != nil {
                        Button(action: onExpand) {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 27, height: 27)
                                .background(Color.black.opacity(0.46), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    Button(action: onDelete) {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 27, height: 27)
                            .background(Color.black.opacity(0.46), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(10)
            }

            // Minimalist Editorial Photo Caption Field
            TextField(
                L.photoCaptionPlaceholder(language),
                text: Binding(
                    get: { captionText },
                    set: { onUpdateCaption($0) }
                ),
                axis: .vertical
            )
            .font(.system(size: 12.5, weight: .regular))
            .foregroundStyle(t.secondaryInk)
            .focused(isCaptionFocused, equals: blockID)
            .padding(.horizontal, 4)
            .padding(.top, 9)
            .padding(.bottom, 2)
        }
        .padding(9)
        .quranEditorialSurface(cornerRadius: 20)
    }
}

// MARK: - Full-Screen Native iOS 26 / 27 Block-Based Apple Notes Editor

private struct NativeJournalEditorView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss

    let initialNote: QuranJournalNote
    var onCloseEditor: () -> Void = {}

    @State private var draft: QuranJournalNote
    @State private var lastPersistedSnapshot: QuranJournalNote
    @StateObject private var richCoordinator = RichEditorCoordinator()
    @State private var showVersePicker: Bool = false
    @State private var showEmotionLogger: Bool = false
    @State private var showFormatBar: Bool = false
    @State private var showDeleteConfirm: Bool = false
    @State private var pickedPhotoItems: [PhotosPickerItem] = []
    @State private var fullscreenPhoto: FullscreenPhotoItem? = nil
    @State private var expandedQuoteBlockIDs: Set<UUID> = []
    @State private var didSaveExplicitly: Bool = false
    @State private var didDelete: Bool = false
    @FocusState private var isTitleFocused: Bool
    @FocusState private var focusedTodoID: UUID?
    @FocusState private var focusedPhotoCaptionID: UUID?

    init(initialNote: QuranJournalNote, onCloseEditor: @escaping () -> Void = {}) {
        self.initialNote = initialNote
        self.onCloseEditor = onCloseEditor
        var seeded = initialNote
        if seeded.blocks.isEmpty {
            seeded.blocks = QuranJournalNote.buildInitialBlocks(body: seeded.body, quotes: seeded.quotedVerses)
        }
        seeded.syncDerivedFields()
        _draft = State(initialValue: seeded)
        _lastPersistedSnapshot = State(initialValue: seeded)
    }

    private var isExisting: Bool {
        store.journalNotes.contains(where: { $0.id == draft.id })
    }

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var isAnyKeyboardOpen: Bool {
        isTitleFocused || richCoordinator.isKeyboardActive || focusedTodoID != nil || focusedPhotoCaptionID != nil
    }

    private var hasUnsavedChanges: Bool {
        var check = draft
        check.syncDerivedFields()
        return check.isMeaningful && check != lastPersistedSnapshot
    }

    private var totalWordCount: Int {
        draft.blocks.reduce(0) { sum, block in
            switch block {
            case .text(_, let t, _):
                return sum + t.split(whereSeparator: \.isWhitespace).count
            case .checklist(_, let items):
                return sum + items.reduce(0) { $0 + $1.text.split(whereSeparator: \.isWhitespace).count }
            default:
                return sum
            }
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let accent = draft.tint != .none ? draft.tint.swatchColor : t.accent
        let pageColor = draft.tint.journalPageColor(isDark: isDark, fallback: t.canvas)

        ZStack(alignment: .top) {
            Group {
                if draft.tint == .none {
                    QuranLiquidCanvas(readingFocus: true)
                } else {
                    ZStack {
                        pageColor.ignoresSafeArea()
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isDark ? 0.035 : 0.32),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .center
                        )
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                    }
                }
            }
            .animation(.easeInOut(duration: 0.28), value: draft.tint)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    // Editorial Header Margin (Date, Word Count, State of Mind Emotion Pill & Title — NO Top-Right Paper Button!)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Text(draft.updatedAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.system(size: 12, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk.opacity(0.85))

                            Spacer()

                            if totalWordCount > 0 {
                                Text("\(totalWordCount) \(lang == .english ? "words" : "kata")")
                                    .font(.system(size: 11.5).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk.opacity(0.68))
                            }
                        }

                        if let emotion = draft.emotionLog {
                            Button {
                                QuranHaptics.selection()
                                dismissAllKeyboards()
                                showEmotionLogger = true
                            } label: {
                                JournalEmotionCompactPill(
                                    emotion: emotion,
                                    language: lang,
                                    tokens: t,
                                    isDark: isDark,
                                    showChevron: true
                                )
                            }
                            .buttonStyle(.plain)
                            .transition(QuranTransition.glassReveal)
                        }

                        TextField(L.noteTitlePlaceholder(lang), text: $draft.title, axis: .vertical)
                            .font(.system(size: 27, weight: .bold))
                            .tracking(-0.5)
                            .foregroundStyle(t.primaryInk)
                            .focused($isTitleFocused)
                            .submitLabel(.next)
                            .onSubmit {
                                focusFirstOrTrailingTextBlock(preferFirst: true)
                            }
                    }
                    .padding(.horizontal, 22)
                    .padding(.bottom, 12)

                    if draft.paperStyle != .plain {
                        VStack(spacing: 2) {
                            Rectangle()
                                .fill(accent.opacity(isDark ? 0.34 : 0.26))
                                .frame(height: 0.9)
                            Rectangle()
                                .fill(t.hairline.opacity(0.75))
                                .frame(height: 0.6)
                        }
                    }

                    // Precision 28.0pt Pitch-Locked Stationery Writing Canvas (Plain / Lined / Grid / Dotted)
                    ZStack(alignment: .topLeading) {
                        if draft.paperStyle != .plain {
                            JournalStationeryBackdrop(
                                style: draft.paperStyle,
                                pitch: RichTextCodec.linePitch,
                                firstRuleY: RichTextCodec.firstRuleY,
                                marginX: 16,
                                gridOriginX: 22,
                                accent: accent,
                                isDark: isDark,
                                tokens: t
                            )
                            .allowsHitTesting(false)
                        }

                        VStack(alignment: .leading, spacing: 0) {
                            JournalPitchSnapStack(pitch: RichTextCodec.linePitch) {
                                ForEach(draft.blocks) { block in
                                    blockRowView(block, accent: accent, isDark: isDark, tokens: t, lang: lang)
                                }
                            }

                            // Tap area below blocks (exact 8 × 28pt = 224pt so stationery lines continue smoothly!)
                            Color.clear
                                .frame(maxWidth: .infinity)
                                .frame(height: RichTextCodec.linePitch * 8)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    isTitleFocused = false
                                    focusedTodoID = nil
                                    focusedPhotoCaptionID = nil
                                    focusFirstOrTrailingTextBlock(preferFirst: false)
                                }
                        }
                        .padding(.horizontal, 22)
                    }
                }
                .padding(.top, 64)
                .padding(.bottom, 120)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            .quranStatusBarScrollBlur()

            editorTopBar(accent: accent, tokens: t, lang: lang)
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .zIndex(15)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                if showFormatBar {
                    richFormattingStrip(accent: accent, tokens: t)
                        .padding(.horizontal, 16)
                        .transition(QuranTransition.glassFloatBottom)
                }

                // Bottom Bar: [ Aa · Checklist · Quote · Photo · Tint ]  Spacer  [ Keyboard Down ]  [ ✓ Save ]
                editorBottomToolbar(accent: accent, tokens: t, lang: lang)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 10)
            }
            .animation(QuranLiquidSpring.morph, value: showFormatBar)
        }
        .onAppear {
            store.isEditingJournalNote = true
            richCoordinator.currentInkColor = RichTextCodec.resolvedUIColor(t.primaryInk, isDark: isDark)
            richCoordinator.currentAccentColor = RichTextCodec.resolvedUIColor(accent, isDark: isDark)
            if richCoordinator.activeBlockID == nil {
                richCoordinator.activeBlockID = draft.blocks.last(where: \.isText)?.id ?? draft.blocks.first(where: \.isText)?.id
            }
            if !isExisting && draft.quotedVerses.isEmpty && draft.title.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.26) {
                    isTitleFocused = true
                }
            } else if !isExisting && !draft.quotedVerses.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.26) {
                    focusFirstOrTrailingTextBlock(preferFirst: false)
                }
            }
        }
        .onChange(of: draft.tint) { _, nextTint in
            let nextAccent = nextTint != .none ? nextTint.swatchColor : theme.tokens.accent
            richCoordinator.currentAccentColor = RichTextCodec.resolvedUIColor(nextAccent, isDark: isDarkResolved)
        }
        .onChange(of: isDarkResolved) { _, nextDark in
            let nextAccent = draft.tint != .none ? draft.tint.swatchColor : theme.tokens.accent
            richCoordinator.currentInkColor = RichTextCodec.resolvedUIColor(theme.tokens.primaryInk, isDark: nextDark)
            richCoordinator.currentAccentColor = RichTextCodec.resolvedUIColor(nextAccent, isDark: nextDark)
        }
        .onChange(of: theme) { _, nextTheme in
            let nextAccent = draft.tint != .none ? draft.tint.swatchColor : nextTheme.tokens.accent
            richCoordinator.currentInkColor = RichTextCodec.resolvedUIColor(nextTheme.tokens.primaryInk, isDark: isDarkResolved)
            richCoordinator.currentAccentColor = RichTextCodec.resolvedUIColor(nextAccent, isDark: isDarkResolved)
        }
        .onChange(of: scenePhase) { _, nextPhase in
            if nextPhase != .active && !didDelete {
                autoPersistSilentlyIfNeeded()
            }
        }
        .onChange(of: pickedPhotoItems) { _, items in
            guard !items.isEmpty else { return }
            let batch = items
            pickedPhotoItems = []
            richCoordinator.snapshotCursorForInsertion()
            Task {
                for item in batch {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        let savedName = await Task.detached(priority: .userInitiated) {
                            JournalPhotoStorage.saveJPEG(image)
                        }.value
                        if let savedName {
                            await MainActor.run {
                                withAnimation(QuranLiquidSpring.viscous) {
                                    insertBlockAtCursor(.photo(id: UUID(), fileName: savedName, caption: nil))
                                }
                            }
                        }
                    }
                }
                QuranHaptics.success()
            }
        }
        .onDisappear {
            if !didDelete && !didSaveExplicitly && hasUnsavedChanges {
                var clean = draft
                clean.syncDerivedFields()
                store.saveJournalNote(clean, silent: true)
            }
        }
        .quranDrawer(isPresented: $showVersePicker) {
            VerseQuotePickerSheet { quoted in
                withAnimation(QuranLiquidSpring.viscous) {
                    insertBlockAtCursor(.quote(id: UUID(), verse: quoted))
                }
            }
            .environmentObject(repository)
            .environmentObject(store)
        }
        .quranDrawer(isPresented: $showEmotionLogger) {
            JournalEmotionLoggerSheet(
                initialEmotion: draft.emotionLog,
                onSave: { logged in
                    withAnimation(QuranLiquidSpring.morph) {
                        draft.emotionLog = logged
                    }
                },
                onRemove: draft.emotionLog != nil ? {
                    withAnimation(QuranLiquidSpring.morph) {
                        draft.emotionLog = nil
                    }
                } : nil
            )
            .environmentObject(store)
        }
        .fullScreenCover(item: $fullscreenPhoto) { item in
            FullscreenPhotoPreview(fileName: item.fileName, caption: item.caption)
        }
        .confirmationDialog(
            lang == .english ? "Delete this note?" : "Hapus catatan ini?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(L.deleteLabel(lang), role: .destructive) {
                didDelete = true
                dismissAllKeyboards()
                store.deleteJournalNote(id: draft.id)
                onCloseEditor()
            }
            Button(L.cancelLabel(lang), role: .cancel) {}
        }
    }

    private func dismissAllKeyboards() {
        isTitleFocused = false
        focusedTodoID = nil
        focusedPhotoCaptionID = nil
        richCoordinator.dismissKeyboard()
    }

    private func focusFirstOrTrailingTextBlock(preferFirst: Bool) {
        let target = preferFirst ? draft.blocks.first(where: \.isText) : draft.blocks.last(where: \.isText)
        if let target {
            richCoordinator.focus(blockID: target.id, moveCursorToEnd: !preferFirst)
        } else {
            let newID = UUID()
            draft.blocks.append(.text(id: newID, plainText: "", rtfBase64: nil))
            richCoordinator.focus(blockID: newID, moveCursorToEnd: true)
        }
    }

    private func autoPersistSilentlyIfNeeded() {
        var clean = draft
        clean.syncDerivedFields()
        guard clean.isMeaningful && clean != lastPersistedSnapshot else { return }
        store.saveJournalNote(clean, silent: true)
        lastPersistedSnapshot = clean
    }

    @ViewBuilder
    private func blockRowView(
        _ block: JournalContentBlock,
        accent: Color,
        isDark: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        switch block {
        case .text(let id, let plain, let rtf):
            RichNoteTextView(
                blockID: id,
                plainText: plain,
                rtfBase64: rtf,
                placeholder: isFirstTextBlock(id) ? L.noteBodyPlaceholder(lang) : "",
                inkColor: RichTextCodec.resolvedUIColor(t.primaryInk, isDark: isDark),
                accentColor: RichTextCodec.resolvedUIColor(accent, isDark: isDark),
                isDark: isDark,
                themeID: theme.rawValue,
                layoutRevision: richCoordinator.layoutRevision,
                coordinator: richCoordinator
            ) { newPlain, newRTF in
                updateTextBlock(id: id, plainText: newPlain, rtfBase64: newRTF)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

        case .checklist(let id, let items):
            JournalChecklistBlockView(
                blockID: id,
                items: items,
                accent: accent,
                language: lang,
                focusedTodoID: $focusedTodoID,
                onToggleItem: { itemID in
                    toggleTodoItem(blockID: id, itemID: itemID)
                },
                onUpdateText: { itemID, nextText in
                    updateTodoText(blockID: id, itemID: itemID, text: nextText)
                },
                onSubmitItem: { itemID in
                    submitTodoItem(blockID: id, itemID: itemID)
                },
                onDeleteItem: { itemID in
                    deleteTodoItem(blockID: id, itemID: itemID)
                },
                onAddItem: {
                    addTodoItem(blockID: id)
                },
                onDeleteChecklist: {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.morph) {
                        removeBlock(id: id)
                    }
                }
            )
            .padding(.vertical, 6)

        case .quote(let id, let quote):
            compactEmbeddedQuoteBlock(blockID: id, quote: quote, accent: accent, tokens: t, lang: lang)
                .padding(.vertical, 6)

        case .photo(let id, let fileName, let caption):
            JournalPhotoBlockView(
                fileName: fileName,
                caption: caption,
                language: lang,
                isCaptionFocused: $focusedPhotoCaptionID,
                blockID: id,
                onUpdateCaption: { nextCaption in
                    updatePhotoCaption(blockID: id, caption: nextCaption)
                },
                onExpand: {
                    QuranHaptics.light()
                    dismissAllKeyboards()
                    fullscreenPhoto = FullscreenPhotoItem(fileName: fileName, caption: caption)
                },
                onDelete: {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.morph) {
                        removeBlock(id: id)
                    }
                }
            )
            .padding(.vertical, 6)
        }
    }

    // MARK: - To-Do Checklist Actions

    private func insertChecklistBlock() {
        richCoordinator.snapshotCursorForInsertion()
        let firstItem = JournalTodoItem()
        withAnimation(QuranLiquidSpring.viscous) {
            insertBlockAtCursor(.checklist(id: UUID(), items: [firstItem]))
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            focusedTodoID = firstItem.id
        }
    }

    private func toggleTodoItem(blockID: UUID, itemID: UUID) {
        guard let bIdx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .checklist(let cid, var items) = draft.blocks[bIdx],
              let iIdx = items.firstIndex(where: { $0.id == itemID }) else { return }
        QuranHaptics.selection()
        withAnimation(QuranLiquidSpring.dropletPop) {
            items[iIdx].isCompleted.toggle()
            draft.blocks[bIdx] = .checklist(id: cid, items: items)
            draft.syncDerivedFields()
        }
    }

    private func updateTodoText(blockID: UUID, itemID: UUID, text: String) {
        guard let bIdx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .checklist(let cid, var items) = draft.blocks[bIdx],
              let iIdx = items.firstIndex(where: { $0.id == itemID }) else { return }
        items[iIdx].text = text
        draft.blocks[bIdx] = .checklist(id: cid, items: items)
        draft.syncDerivedFields()
    }

    private func submitTodoItem(blockID: UUID, itemID: UUID) {
        guard let bIdx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .checklist(let cid, var items) = draft.blocks[bIdx],
              let iIdx = items.firstIndex(where: { $0.id == itemID }) else { return }

        let currentTrimmed = items[iIdx].text.trimmingCharacters(in: .whitespacesAndNewlines)
        if currentTrimmed.isEmpty && items.count > 1 {
            // Empty trailing item -> exit checklist cleanly into the text block below!
            items.remove(at: iIdx)
            draft.blocks[bIdx] = .checklist(id: cid, items: items)
            draft.syncDerivedFields()
            focusedTodoID = nil
            if bIdx + 1 < draft.blocks.count, draft.blocks[bIdx + 1].isText {
                richCoordinator.focus(blockID: draft.blocks[bIdx + 1].id, moveCursorToEnd: false)
            } else {
                let nextTextID = UUID()
                draft.blocks.insert(.text(id: nextTextID, plainText: "", rtfBase64: nil), at: bIdx + 1)
                richCoordinator.focus(blockID: nextTextID, moveCursorToEnd: true)
            }
            return
        }

        let newItem = JournalTodoItem()
        withAnimation(QuranLiquidSpring.morph) {
            items.insert(newItem, at: iIdx + 1)
            draft.blocks[bIdx] = .checklist(id: cid, items: items)
            draft.syncDerivedFields()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            focusedTodoID = newItem.id
        }
    }

    private func addTodoItem(blockID: UUID) {
        guard let bIdx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .checklist(let cid, var items) = draft.blocks[bIdx] else { return }
        QuranHaptics.light()
        let newItem = JournalTodoItem()
        withAnimation(QuranLiquidSpring.morph) {
            items.append(newItem)
            draft.blocks[bIdx] = .checklist(id: cid, items: items)
            draft.syncDerivedFields()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            focusedTodoID = newItem.id
        }
    }

    private func deleteTodoItem(blockID: UUID, itemID: UUID) {
        guard let bIdx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .checklist(let cid, var items) = draft.blocks[bIdx] else { return }
        QuranHaptics.light()
        withAnimation(QuranLiquidSpring.morph) {
            items.removeAll { $0.id == itemID }
            if items.isEmpty {
                removeBlock(id: blockID)
            } else {
                draft.blocks[bIdx] = .checklist(id: cid, items: items)
                draft.syncDerivedFields()
            }
        }
    }

    private func updatePhotoCaption(blockID: UUID, caption: String) {
        guard let idx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .photo(let pid, let fName, _) = draft.blocks[idx] else { return }
        draft.blocks[idx] = .photo(id: pid, fileName: fName, caption: caption.isEmpty ? nil : caption)
        draft.syncDerivedFields()
    }

    // MARK: - Block Helpers

    private func isFirstTextBlock(_ id: UUID) -> Bool {
        draft.blocks.first(where: \.isText)?.id == id
    }

    private func updateTextBlock(id: UUID, plainText: String, rtfBase64: String?) {
        guard let idx = draft.blocks.firstIndex(where: { $0.id == id }) else { return }
        draft.blocks[idx] = .text(id: id, plainText: plainText, rtfBase64: rtfBase64)
        draft.syncDerivedFields()
    }

    private func insertBlockAtCursor(_ newBlock: JournalContentBlock) {
        let targetID = richCoordinator.savedInsertBlockID
            ?? richCoordinator.activeBlockID
            ?? draft.blocks.last(where: \.isText)?.id

        guard let targetID, let idx = draft.blocks.firstIndex(where: { $0.id == targetID }) else {
            let nextTextID = UUID()
            draft.blocks.append(newBlock)
            draft.blocks.append(.text(id: nextTextID, plainText: "", rtfBase64: nil))
            draft.syncDerivedFields()
            richCoordinator.activeBlockID = nextTextID
            return
        }

        if let split = richCoordinator.splitTextForInsertion(blockID: targetID),
           case .text(let origID, _, _) = draft.blocks[idx] {
            draft.blocks[idx] = .text(id: origID, plainText: split.beforePlain, rtfBase64: split.beforeRTF)
            let insertAt = idx + 1
            draft.blocks.insert(newBlock, at: insertAt)

            let afterTrimmed = split.afterPlain.trimmingCharacters(in: .whitespacesAndNewlines)
            if !afterTrimmed.isEmpty {
                let afterID = UUID()
                draft.blocks.insert(.text(id: afterID, plainText: split.afterPlain, rtfBase64: split.afterRTF), at: insertAt + 1)
                richCoordinator.activeBlockID = afterID
            } else if insertAt + 1 >= draft.blocks.count || !draft.blocks[insertAt + 1].isText {
                let nextID = UUID()
                draft.blocks.insert(.text(id: nextID, plainText: "", rtfBase64: nil), at: insertAt + 1)
                richCoordinator.activeBlockID = nextID
            } else {
                richCoordinator.activeBlockID = draft.blocks[insertAt + 1].id
            }
        } else {
            let insertAt = idx + 1
            draft.blocks.insert(newBlock, at: insertAt)
            if insertAt + 1 >= draft.blocks.count || !draft.blocks[insertAt + 1].isText {
                let nextID = UUID()
                draft.blocks.insert(.text(id: nextID, plainText: "", rtfBase64: nil), at: insertAt + 1)
                richCoordinator.activeBlockID = nextID
            }
        }

        if draft.blocks.count >= 3,
           case .text(_, let firstPlain, _) = draft.blocks[0],
           firstPlain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !draft.blocks[1].isText {
            draft.blocks.removeFirst()
        }

        draft.syncDerivedFields()
    }

    private func removeBlock(id: UUID) {
        if let block = draft.blocks.first(where: { $0.id == id }),
           case .photo(_, let fileName, _) = block {
            let wasSaved = lastPersistedSnapshot.photoFileNames.contains(fileName)
            if !wasSaved {
                JournalPhotoStorage.delete(named: fileName)
            }
        }
        draft.blocks.removeAll { $0.id == id }
        coalesceAdjacentTextBlocks()
        if !draft.blocks.contains(where: \.isText) {
            draft.blocks.append(.text(id: UUID(), plainText: "", rtfBase64: nil))
        }
        draft.syncDerivedFields()
    }

    private func coalesceAdjacentTextBlocks() {
        guard draft.blocks.count > 1 else { return }
        let ink = RichTextCodec.resolvedUIColor(theme.tokens.primaryInk, isDark: isDarkResolved)
        let accentUI = RichTextCodec.resolvedUIColor(draft.tint != .none ? draft.tint.swatchColor : theme.tokens.accent, isDark: isDarkResolved)
        var merged: [JournalContentBlock] = []
        for block in draft.blocks {
            if case .text(let curID, let curPlain, let curRTF) = block,
               let last = merged.last,
               case .text(let prevID, let prevPlain, let prevRTF) = last {
                let combined = RichTextCodec.mergeBlocks(
                    firstPlain: prevPlain, firstRTF: prevRTF,
                    secondPlain: curPlain, secondRTF: curRTF,
                    inkColor: ink,
                    accentColor: accentUI,
                    isDark: isDarkResolved
                )
                merged[merged.count - 1] = .text(id: prevID, plainText: combined.plainText, rtfBase64: combined.rtfBase64)
                if richCoordinator.activeBlockID == curID {
                    richCoordinator.activeBlockID = prevID
                }
            } else {
                merged.append(block)
            }
        }
        draft.blocks = merged
    }

    // MARK: - Top Bar (Working Pin, Share & Delete Controls — Save Lives at Bottom-Right!)

    private func editorTopBar(accent: Color, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let isEN = (lang == .english)
        let canShare = draft.isMeaningful
        let showTrash = isExisting || draft.isMeaningful

        return HStack(spacing: 8) {
            QuranHeaderOrb(glyph: .backArrow, size: 40, iconSize: 15.5, accessibilityTitle: L.savedTitle(lang)) {
                saveAndClose()
            }

            Spacer()

            QuranHeaderPillGroup(height: 40) {
                Button {
                    richCoordinator.flushActiveTextView { id, plain, rtf in
                        updateTextBlock(id: id, plainText: plain, rtfBase64: rtf)
                    }
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.dropletPop) {
                        draft.isPinned.toggle()
                    }
                    var clean = draft
                    clean.syncDerivedFields()
                    if clean.isMeaningful || isExisting {
                        store.saveJournalNote(clean, silent: true)
                        lastPersistedSnapshot = clean
                        store.showToast(
                            clean.isPinned
                                ? (isEN ? "Note pinned" : "Catatan disematkan")
                                : (isEN ? "Note unpinned" : "Semat dilepas")
                        )
                    }
                } label: {
                    QuranSymmetricalPinIcon(size: 15, filled: draft.isPinned, strokeWidth: 1.70)
                        .foregroundStyle(draft.isPinned ? accent : t.primaryInk)
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(draft.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang))

                Divider().frame(height: 16).overlay(t.hairline)

                Button {
                    richCoordinator.flushActiveTextView { id, plain, rtf in
                        updateTextBlock(id: id, plainText: plain, rtfBase64: rtf)
                    }
                    dismissAllKeyboards()
                    var shareNote = draft
                    shareNote.syncDerivedFields()
                    guard shareNote.isMeaningful else { return }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                        QuranShareCardRenderer.shareNote(
                            note: shareNote,
                            theme: store.effectiveTheme,
                            isDark: isDarkResolved,
                            fontChoice: store.arabicFontChoice,
                            language: lang
                        )
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(canShare ? t.primaryInk : t.secondaryInk.opacity(0.35))
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!canShare)
                .accessibilityLabel(L.shareCard(lang))

                if showTrash {
                    Divider().frame(height: 16).overlay(t.hairline)

                    Button {
                        QuranHaptics.light()
                        if isExisting {
                            showDeleteConfirm = true
                        } else {
                            didDelete = true
                            dismissAllKeyboards()
                            onCloseEditor()
                        }
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(Color.red.opacity(0.86))
                            .frame(width: 40, height: 40)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.deleteLabel(lang))
                }
            }
        }
    }

    // MARK: - Rich Formatting Strip (Shown Above Bottom Bar When `Aa` Active)

    private func richFormattingStrip(accent: Color, tokens t: QuranThemeTokens) -> some View {
        let state = richCoordinator.activeFormat
        let fallbackID = draft.blocks.last(where: \.isText)?.id

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 3) {
                formatButton("B", weight: .bold, isActive: state.isBold, accent: accent, tokens: t) {
                    richCoordinator.apply(.bold, fallbackBlockID: fallbackID)
                }
                formatButton("I", italic: true, isActive: state.isItalic, accent: accent, tokens: t) {
                    richCoordinator.apply(.italic, fallbackBlockID: fallbackID)
                }
                formatButton("U", underline: true, isActive: state.isUnderline, accent: accent, tokens: t) {
                    richCoordinator.apply(.underline, fallbackBlockID: fallbackID)
                }
                formatButton("S", strike: true, isActive: state.isStrikethrough, accent: accent, tokens: t) {
                    richCoordinator.apply(.strikethrough, fallbackBlockID: fallbackID)
                }

                Divider().frame(height: 18).overlay(t.hairline).padding(.horizontal, 2)

                formatIconButton("textformat.size.larger", isActive: state.isHeading, accent: accent, tokens: t) {
                    richCoordinator.apply(.heading, fallbackBlockID: fallbackID)
                }
                formatIconButton("list.bullet", isActive: state.isBullet, accent: accent, tokens: t) {
                    richCoordinator.apply(.bullet, fallbackBlockID: fallbackID)
                }
                formatIconButton("highlighter", isActive: state.isHighlight, accent: accent, tokens: t) {
                    richCoordinator.apply(.highlight, fallbackBlockID: fallbackID)
                }

                Divider().frame(height: 18).overlay(t.hairline).padding(.horizontal, 2)

                formatIconButton("text.alignleft", isActive: state.alignment == .left, accent: accent, tokens: t) {
                    richCoordinator.apply(.alignLeft, fallbackBlockID: fallbackID)
                }
                formatIconButton("text.aligncenter", isActive: state.alignment == .center, accent: accent, tokens: t) {
                    richCoordinator.apply(.alignCenter, fallbackBlockID: fallbackID)
                }
                formatIconButton("text.alignright", isActive: state.alignment == .right, accent: accent, tokens: t) {
                    richCoordinator.apply(.alignRight, fallbackBlockID: fallbackID)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
        }
        .frame(height: 40)
        .quranGlassCapsule(interactive: true)
    }

    private func formatButton(
        _ label: String,
        weight: Font.Weight = .semibold,
        italic: Bool = false,
        underline: Bool = false,
        strike: Bool = false,
        isActive: Bool,
        accent: Color,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 14, weight: weight))
                .italic(italic)
                .underline(underline)
                .strikethrough(strike)
                .foregroundStyle(isActive ? accent : t.primaryInk)
                .frame(width: 32, height: 30)
                .background(isActive ? accent.opacity(0.15) : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func formatIconButton(
        _ systemName: String,
        isActive: Bool,
        accent: Color,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13.5, weight: isActive ? .semibold : .medium))
                .foregroundStyle(isActive ? accent : t.primaryInk)
                .frame(width: 32, height: 30)
                .background(isActive ? accent.opacity(0.15) : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Bottom Bar: [ Aa · Checklist · Quote · Photo · Tint · Tag ]  Spacer  [ Keyboard Down ]  [ ✓ Save ]

    private func editorBottomToolbar(accent: Color, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let canSave = draft.isMeaningful

        return HStack(spacing: 6) {
            // Left Compact Liquid Glass Tool Pillbar
            HStack(spacing: 0) {
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        showFormatBar.toggle()
                    }
                } label: {
                    Text("Aa")
                        .font(.system(size: 13.5, weight: showFormatBar ? .bold : .semibold))
                        .foregroundStyle(showFormatBar ? accent : t.primaryInk)
                        .frame(width: 36, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L.formatLabel(lang))

                Divider().frame(height: 16).overlay(t.hairline)

                // Insert Native To-Do Checklist Block
                Button {
                    QuranHaptics.selection()
                    insertChecklistBlock()
                } label: {
                    Image(systemName: "checklist")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 35, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L.checklistLabel(lang))

                Divider().frame(height: 16).overlay(t.hairline)

                // Quote Quran Verse Below Cursor
                Button {
                    QuranHaptics.selection()
                    richCoordinator.snapshotCursorForInsertion()
                    dismissAllKeyboards()
                    showVersePicker = true
                } label: {
                    Image(systemName: "book.closed")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 35, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L.quoteVerseLabel(lang))

                Divider().frame(height: 16).overlay(t.hairline)

                // Add Gallery Photo
                PhotosPicker(selection: $pickedPhotoItems, maxSelectionCount: 5, matching: .images) {
                    Image(systemName: "photo")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 35, height: 42)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(L.addPhotoLabel(lang))

                Divider().frame(height: 16).overlay(t.hairline)

                // Apple Journal-Style State of Mind / Emotion Log
                Button {
                    QuranHaptics.selection()
                    dismissAllKeyboards()
                    showEmotionLogger = true
                } label: {
                    Group {
                        if let emotion = draft.emotionLog {
                            AppleStateOfMindOrbView(valence: emotion.valence, animated: false, size: 17)
                        } else {
                            Image(systemName: "circle.hexagongrid")
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                        }
                    }
                    .frame(width: 34, height: 42)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(lang == .english ? "Log Emotion" : "Catat Emosi")

                Divider().frame(height: 16).overlay(t.hairline)

                // Single Paper Style Menu (Plain / Lined / Grid / Dotted)
                Menu {
                    ForEach(JournalPaperStyle.allCases) { style in
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                draft.paperStyle = style
                                store.defaultJournalPaperStyle = style
                            }
                        } label: {
                            HStack {
                                Label(style.title(for: lang), systemImage: style.systemIcon)
                                if draft.paperStyle == style { Image(systemName: "checkmark") }
                            }
                        }
                    }
                } label: {
                    Image(systemName: draft.paperStyle.systemIcon)
                        .font(.system(size: 13.5, weight: draft.paperStyle == .plain ? .medium : .semibold))
                        .foregroundStyle(draft.paperStyle == .plain ? t.primaryInk : accent)
                        .frame(width: 33, height: 42)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(lang == .english ? "Paper Style" : "Motif Kertas")

                Divider().frame(height: 16).overlay(t.hairline)

                // Page / Paper Color Menu (Affects Full Editor Canvas & List Preview Card!)
                Menu {
                    Section(lang == .english ? "Page Color" : "Warna Kertas") {
                        ForEach(VerseHighlightColor.allCases) { color in
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.dropletPop) {
                                    draft.tint = color
                                }
                            } label: {
                                HStack {
                                    Text(color == .none ? (lang == .english ? "Default Paper" : "Kertas Bawaan") : color.title(for: lang))
                                    if draft.tint == color { Image(systemName: "checkmark") }
                                }
                            }
                        }
                    }
                } label: {
                    RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                        .fill(
                            draft.tint == .none
                                ? t.elevatedSurface
                                : draft.tint.journalPageColor(isDark: isDarkResolved, fallback: t.elevatedSurface)
                        )
                        .frame(width: 15.5, height: 15.5)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                                .strokeBorder(draft.tint == .none ? t.strongHairline : draft.tint.swatchColor, lineWidth: 1.1)
                        )
                        .frame(width: 34, height: 42)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(lang == .english ? "Page Color" : "Warna Kertas")
            }
            .padding(.horizontal, 5)
            .quranGlassCapsule(interactive: true)

            Spacer(minLength: 4)

            // Keyboard Dismiss Button — Immediately to the LEFT of Save!
            if isAnyKeyboardOpen {
                Button {
                    QuranHaptics.light()
                    dismissAllKeyboards()
                } label: {
                    Image(systemName: "keyboard.chevron.compact.down")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 42, height: 42)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)
                .transition(QuranTransition.microPop)
            }

            // Save (Checkmark) Button — Anchored at Bottom-Right Aligned with Tool Pillbar!
            Button {
                explicitSaveButtonTapped()
            } label: {
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(canSave ? t.accent : t.secondaryInk.opacity(0.45))
                    .frame(width: 42, height: 42)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
            }
            .buttonStyle(.plain)
            .disabled(!canSave && !isExisting)
            .accessibilityLabel(L.doneLabel(lang))
        }
        .animation(QuranLiquidSpring.morph, value: isAnyKeyboardOpen)
    }

    private func compactEmbeddedQuoteBlock(
        blockID: UUID,
        quote: QuotedVerse,
        accent: Color,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let isExpanded = expandedQuoteBlockIDs.contains(blockID) || quote.isRange

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Button {
                    QuranHaptics.light()
                    dismissAllKeyboards()
                    autoPersistSilentlyIfNeeded()
                    store.openSurah(quote.surahNumber, ayah: quote.ayahNumber, page: quote.page)
                } label: {
                    HStack(spacing: 5) {
                        Text("QS. \(quote.surahName) · \(quote.referenceBadge)")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(accent)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(accent.opacity(0.75))
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        if expandedQuoteBlockIDs.contains(blockID) {
                            expandedQuoteBlockIDs.remove(blockID)
                        } else {
                            expandedQuoteBlockIDs.insert(blockID)
                        }
                    }
                } label: {
                    Image(systemName: expandedQuoteBlockIDs.contains(blockID) ? "chevron.up" : "chevron.down")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 20, height: 20)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(.plain)

                Button {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.morph) {
                        removeBlock(id: blockID)
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 20, height: 20)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(.plain)
            }

            QuranArabicText(
                text: quote.arabic,
                font: store.arabicFontChoice.swiftUIFont(size: 18.5),
                color: t.primaryInk,
                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 6),
                lineLimit: expandedQuoteBlockIDs.contains(blockID) ? nil : (isExpanded ? 5 : 2)
            )

            Text("“\(quote.translation(for: lang))”")
                .font(.system(size: 12))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(expandedQuoteBlockIDs.contains(blockID) ? nil : (isExpanded ? 5 : 2))
                .lineSpacing(2.6)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(accent.opacity(isDarkResolved ? 0.13 : 0.075), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2)
                .fill(accent)
                .frame(width: 2.5)
                .padding(.vertical, 8)
                .padding(.leading, 1)
        }
    }

    private func explicitSaveButtonTapped() {
        richCoordinator.flushActiveTextView { id, plain, rtf in
            updateTextBlock(id: id, plainText: plain, rtfBase64: rtf)
        }
        dismissAllKeyboards()
        var clean = draft
        clean.syncDerivedFields()
        if clean.isMeaningful {
            didSaveExplicitly = true
            store.saveJournalNote(clean, silent: false)
            lastPersistedSnapshot = clean
            onCloseEditor()
        } else {
            onCloseEditor()
        }
    }

    private func saveAndClose() {
        richCoordinator.flushActiveTextView { id, plain, rtf in
            updateTextBlock(id: id, plainText: plain, rtfBase64: rtf)
        }
        dismissAllKeyboards()
        var clean = draft
        clean.syncDerivedFields()
        if clean.isMeaningful && hasUnsavedChanges {
            didSaveExplicitly = true
            store.saveJournalNote(clean, silent: false)
            lastPersistedSnapshot = clean
        }
        onCloseEditor()
    }
}

// MARK: - Zoomable Fullscreen Photo Viewer

private struct FullscreenPhotoPreview: View {
    @Environment(\.dismiss) private var dismiss
    let fileName: String
    let caption: String?

    @State private var scale: CGFloat = 1.0

    var body: some View {
        let img = JournalPhotoStorage.loadImage(named: fileName)

        ZStack {
            Color.black.ignoresSafeArea()

            if let img {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(scale)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onTapGesture(count: 2) {
                        withAnimation(QuranLiquidSpring.morph) {
                            scale = scale > 1.05 ? 1.0 : 2.0
                        }
                    }
                    .gesture(
                        MagnifyGesture()
                            .onChanged { val in
                                scale = min(4.0, max(1.0, val.magnification))
                            }
                            .onEnded { _ in
                                if scale < 1.05 {
                                    withAnimation(QuranLiquidSpring.morph) { scale = 1.0 }
                                }
                            }
                    )
            }

            VStack {
                HStack {
                    if let img {
                        Button {
                            QuranShareCardRenderer.presentSystemShare(items: [img])
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 38, height: 38)
                                .background(Color.white.opacity(0.18), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(Color.white.opacity(0.18), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)

                Spacer()

                if let cap = caption, !cap.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(cap)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.88))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.black.opacity(0.48), in: Capsule())
                        .padding(.bottom, 24)
                }
            }
        }
    }
}

// MARK: - Spacious, Effortless Native iOS 26 / 27 Multi-Verse Quote Picker Drawer

private struct VerseQuotePickerSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    let onPick: (QuotedVerse) -> Void

    @State private var query: String = ""
    @State private var selectedSurah: Int = 1
    @State private var startAyah: Int = 1
    @State private var endAyah: Int = 1
    @State private var isPickingSurah: Bool = false
    @FocusState private var isQueryFocused: Bool

    private var currentSurahObj: Surah? { repository.surah(selectedSurah) }

    private var parsedRef: (surah: Surah, start: Int, end: Int)? {
        let cleaned = query.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
            .replacingOccurrences(of: " ", with: ":")
            .replacingOccurrences(of: ".", with: ":")
        let parts = cleaned.split(separator: ":")
        guard parts.count == 2,
              let sNum = Int(parts[0]),
              let s = repository.surah(sNum) else { return nil }

        let ayahSpec = String(parts[1])
        if ayahSpec.contains("-") {
            let rangeParts = ayahSpec.split(separator: "-")
            guard rangeParts.count == 2,
                  let aStart = Int(rangeParts[0]),
                  let aEnd = Int(rangeParts[1]),
                  aStart >= 1, aStart <= s.ayahCount else { return nil }
            let clampedEnd = min(s.ayahCount, max(aStart, aEnd))
            return (s, aStart, clampedEnd)
        } else if let aNum = Int(ayahSpec), aNum >= 1, aNum <= s.ayahCount {
            return (s, aNum, aNum)
        }
        return nil
    }

    private var isSearchingSurahByText: Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && parsedRef == nil
    }

    private var showSurahBrowser: Bool {
        isPickingSurah || isSearchingSurahByText
    }

    private var filteredSurahs: [Surah] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty, parsedRef == nil else { return repository.surahs }
        return repository.surahs.filter {
            String($0.number) == q
                || $0.name.lowercased().contains(q)
                || $0.meaningEN.lowercased().contains(q)
                || $0.meaningID.lowercased().contains(q)
                || $0.arabicName.contains(q)
        }
    }

    private var quickSurahNumbers: [Int] {
        var nums: [Int] = []
        if let lr = store.lastRead {
            nums.append(lr.surahNumber)
        }
        for preset in [1, 2, 18, 36, 55, 67] where !nums.contains(preset) {
            nums.append(preset)
        }
        return Array(nums.prefix(6))
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let maxAyah = max(1, currentSurahObj?.ayahCount ?? 7)

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(title: L.pickVerseTitle(lang), onClose: { dismiss() })
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                // 1. Direct Reference (`2:255`, `2:285-286`) or Surah Search Bar
                HStack(spacing: 10) {
                    QuranRoundedIcon(glyph: .searchLens, size: 14.5, strokeWidth: 1.85)
                        .foregroundStyle(isQueryFocused ? t.accent : t.secondaryInk)

                    TextField(
                        isEN ? "Search Surah or type 2:285-286" : "Cari Surah atau ketik 2:285-286",
                        text: $query
                    )
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(t.primaryInk)
                    .focused($isQueryFocused)
                    .submitLabel(.done)
                    .onSubmit { isQueryFocused = false }
                    .onChange(of: query) { _, _ in
                        if let ref = parsedRef {
                            withAnimation(QuranLiquidSpring.morph) {
                                selectedSurah = ref.surah.number
                                startAyah = ref.start
                                endAyah = ref.end
                                isPickingSurah = false
                            }
                        }
                    }

                    if !query.isEmpty {
                        Button {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.morph) {
                                query = ""
                            }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 15))
                                .foregroundStyle(t.secondaryInk.opacity(0.65))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 44)
                .quranEditorialSurface(cornerRadius: 999)

                // 2. Selected Surah Selector Card (Tap to expand full spacious Surah Browser)
                if let s = currentSurahObj {
                    Button {
                        QuranHaptics.selection()
                        isQueryFocused = false
                        withAnimation(QuranLiquidSpring.morph) {
                            if isSearchingSurahByText {
                                query = ""
                                isPickingSurah = false
                            } else {
                                isPickingSurah.toggle()
                            }
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Text("\(s.number)")
                                .font(.system(size: 13, weight: .bold).monospacedDigit())
                                .foregroundStyle(t.accent)
                                .frame(width: 36, height: 36)
                                .background(t.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                            VStack(alignment: .leading, spacing: 2.5) {
                                Text(s.name)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                Text("\(s.meaning(for: lang)) · \(s.ayahCount) \(L.versesLabel(lang))")
                                    .font(.system(size: 12))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 8)

                            Text(s.arabicName)
                                .font(store.arabicFontChoice.swiftUIFont(size: 20))
                                .foregroundStyle(t.primaryInk.opacity(0.88))
                                .environment(\.layoutDirection, .rightToLeft)

                            HStack(spacing: 4) {
                                Text(showSurahBrowser ? (isEN ? "Done" : "Selesai") : (isEN ? "Change" : "Ganti"))
                                    .font(.system(size: 11.5, weight: .semibold))
                                Image(systemName: showSurahBrowser ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(t.accent)
                            .padding(.horizontal, 10)
                            .frame(height: 28)
                            .background(t.accent.opacity(0.12), in: Capsule())
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .quranEditorialSurface(cornerRadius: 18)
                    }
                    .buttonStyle(.plain)
                }

                // 3A. Spacious Surah Browser (Shown only while picking/searching a Surah)
                if showSurahBrowser {
                    VStack(alignment: .leading, spacing: 10) {
                        // Quick Surah Chips (Last Read + Frequent Surahs)
                        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 7) {
                                    if let lr = store.lastRead, let lrSurah = repository.surah(lr.surahNumber) {
                                        Button {
                                            QuranHaptics.selection()
                                            withAnimation(QuranLiquidSpring.morph) {
                                                selectedSurah = lr.surahNumber
                                                startAyah = min(lrSurah.ayahCount, max(1, lr.ayahNumber))
                                                endAyah = startAyah
                                                isPickingSurah = false
                                            }
                                        } label: {
                                            HStack(spacing: 5) {
                                                Image(systemName: "bookmark.fill")
                                                    .font(.system(size: 10))
                                                Text("\(lrSurah.name) \(lr.surahNumber):\(lr.ayahNumber)")
                                                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                            }
                                            .foregroundStyle(t.accent)
                                            .padding(.horizontal, 11)
                                            .frame(height: 30)
                                            .background(t.accent.opacity(0.13), in: Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }

                                    ForEach(quickSurahNumbers, id: \.self) { num in
                                        if let qs = repository.surah(num) {
                                            let active = (num == selectedSurah)
                                            Button {
                                                QuranHaptics.selection()
                                                withAnimation(QuranLiquidSpring.morph) {
                                                    selectedSurah = qs.number
                                                    startAyah = 1
                                                    endAyah = 1
                                                    isPickingSurah = false
                                                }
                                            } label: {
                                                Text(qs.name)
                                                    .font(.system(size: 12, weight: active ? .semibold : .medium))
                                                    .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                                                    .padding(.horizontal, 11)
                                                    .frame(height: 30)
                                                    .background(active ? t.accent : t.insetSurface, in: Capsule())
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }

                        ScrollViewReader { proxy in
                            ScrollView(showsIndicators: false) {
                                LazyVStack(spacing: 5) {
                                    if filteredSurahs.isEmpty {
                                        Text(L.noResults(lang, query))
                                            .font(.system(size: 13.5, weight: .medium))
                                            .foregroundStyle(t.secondaryInk)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 36)
                                    } else {
                                        ForEach(filteredSurahs) { s in
                                            let selected = (s.number == selectedSurah)
                                            Button {
                                                QuranHaptics.selection()
                                                isQueryFocused = false
                                                withAnimation(QuranLiquidSpring.morph) {
                                                    selectedSurah = s.number
                                                    startAyah = 1
                                                    endAyah = 1
                                                    if isSearchingSurahByText {
                                                        query = ""
                                                    }
                                                    isPickingSurah = false
                                                }
                                            } label: {
                                                HStack(spacing: 12) {
                                                    Text("\(s.number)")
                                                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                                        .foregroundStyle(selected ? t.accent : t.secondaryInk)
                                                        .frame(width: 32, height: 32)
                                                        .background(
                                                            selected ? t.accent.opacity(0.16) : t.insetSurface,
                                                            in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                        )

                                                    VStack(alignment: .leading, spacing: 2) {
                                                        Text(s.name)
                                                            .font(.system(size: 14, weight: selected ? .semibold : .medium))
                                                            .foregroundStyle(t.primaryInk)
                                                        Text("\(s.meaning(for: lang)) · \(s.ayahCount) \(L.versesLabel(lang))")
                                                            .font(.system(size: 11.5))
                                                            .foregroundStyle(t.secondaryInk)
                                                            .lineLimit(1)
                                                    }

                                                    Spacer()

                                                    Text(s.arabicName)
                                                        .font(store.arabicFontChoice.swiftUIFont(size: 19))
                                                        .foregroundStyle(selected ? t.accent : t.primaryInk.opacity(0.82))
                                                        .environment(\.layoutDirection, .rightToLeft)

                                                    if selected {
                                                        Image(systemName: "checkmark.circle.fill")
                                                            .font(.system(size: 15))
                                                            .foregroundStyle(t.accent)
                                                    }
                                                }
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 9)
                                                .background(
                                                    selected ? t.accent.opacity(0.10) : Color.clear,
                                                    in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                )
                                            }
                                            .buttonStyle(.plain)
                                            .id(s.number)
                                        }
                                    }
                                }
                                .padding(8)
                            }
                            .frame(height: 310)
                            .quranEditorialSurface(cornerRadius: 18)
                            .onAppear {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                    proxy.scrollTo(selectedSurah, anchor: .center)
                                }
                            }
                        }
                    }
                    .transition(QuranTransition.glassReveal)
                } else if let s = currentSurahObj {
                    // 3B. Spacious Verse Range Controls + Live Multi-Verse Preview + Primary Action
                    let clampedEnd = min(maxAyah, max(startAyah, endAyah))
                    let previewQuote = QuotedVerse(surah: s, startAyah: startAyah, endAyah: clampedEnd)

                    VStack(alignment: .leading, spacing: 14) {
                        // Verse Range Panel
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                verseEndpointStepper(
                                    label: isEN ? "From Verse" : "Dari Ayat",
                                    value: startAyah,
                                    canDec: startAyah > 1,
                                    canInc: startAyah < maxAyah,
                                    tokens: t,
                                    onDec: {
                                        QuranHaptics.selection()
                                        startAyah = max(1, startAyah - 1)
                                        if endAyah < startAyah { endAyah = startAyah }
                                    },
                                    onInc: {
                                        QuranHaptics.selection()
                                        startAyah = min(maxAyah, startAyah + 1)
                                        if endAyah < startAyah { endAyah = startAyah }
                                    }
                                )

                                verseEndpointStepper(
                                    label: isEN ? "To Verse" : "Sampai Ayat",
                                    value: clampedEnd,
                                    canDec: clampedEnd > startAyah,
                                    canInc: clampedEnd < maxAyah,
                                    tokens: t,
                                    onDec: {
                                        QuranHaptics.selection()
                                        endAyah = max(startAyah, clampedEnd - 1)
                                    },
                                    onInc: {
                                        QuranHaptics.selection()
                                        endAyah = min(maxAyah, clampedEnd + 1)
                                    }
                                )
                            }

                            // Fast Verse Slider for longer Surahs (so jumping to verse 255 takes < 1 second!)
                            if maxAyah > 10 {
                                VStack(spacing: 4) {
                                    HStack {
                                        Text(isEN ? "Quick Jump Verse" : "Geser Cepat Ayat")
                                            .font(.system(size: 11.5, weight: .medium))
                                            .foregroundStyle(t.secondaryInk)
                                        Spacer()
                                        Text("\(startAyah) / \(maxAyah)")
                                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(t.accent)
                                    }

                                    Slider(
                                        value: Binding(
                                            get: { Double(startAyah) },
                                            set: { newVal in
                                                let target = min(maxAyah, max(1, Int(newVal.rounded())))
                                                if target != startAyah {
                                                    let preservedSpan = max(0, clampedEnd - startAyah)
                                                    startAyah = target
                                                    endAyah = min(maxAyah, target + preservedSpan)
                                                }
                                            }
                                        ),
                                        in: 1...Double(maxAyah),
                                        step: 1
                                    )
                                    .tint(t.accent)
                                }
                                .padding(.horizontal, 2)
                            }
                        }
                        .padding(14)
                        .quranEditorialSurface(cornerRadius: 18)

                        // Generous Live Multi-Verse Preview Card
                        VStack(alignment: .leading, spacing: 11) {
                            HStack(spacing: 8) {
                                Text("QS. \(s.name) · \(previewQuote.referenceBadge)")
                                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)

                                Spacer()

                                Text(
                                    previewQuote.isRange
                                        ? (isEN ? "\(previewQuote.verseCount) verses" : "\(previewQuote.verseCount) ayat")
                                        : (isEN ? "1 verse" : "1 ayat")
                                )
                                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                                .padding(.horizontal, 9)
                                .frame(height: 22)
                                .background(t.insetSurface, in: Capsule())
                            }

                            Divider().overlay(t.hairline)

                            ScrollView(showsIndicators: false) {
                                VStack(alignment: .leading, spacing: 10) {
                                    QuranArabicText(
                                        text: previewQuote.arabic,
                                        font: store.arabicFontChoice.swiftUIFont(size: 21),
                                        color: t.primaryInk,
                                        lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8)
                                    )

                                    Text(previewQuote.translation(for: lang))
                                        .font(.system(size: 13))
                                        .foregroundStyle(t.secondaryInk)
                                        .lineSpacing(3.5)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding(.vertical, 2)
                            }
                            .frame(minHeight: 88, maxHeight: 175)
                        }
                        .padding(16)
                        .quranEditorialSurface(cornerRadius: 18)

                        // Primary Insert Quote CTA
                        QuranPrimaryPill(
                            title: previewQuote.isRange
                                ? (isEN ? "Quote \(previewQuote.verseCount) Verses (\(previewQuote.referenceBadge))" : "Kutip \(previewQuote.verseCount) Ayat (\(previewQuote.referenceBadge))")
                                : "\(L.quoteVerseLabel(lang)) (\(previewQuote.referenceBadge))",
                            glyph: .checkMark
                        ) {
                            QuranHaptics.success()
                            onPick(previewQuote)
                            dismiss()
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .transition(QuranTransition.glassReveal)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 16)
            .animation(QuranLiquidSpring.morph, value: showSurahBrowser)
        }
        .onAppear {
            if let lr = store.lastRead {
                selectedSurah = lr.surahNumber
                startAyah = lr.ayahNumber
                endAyah = lr.ayahNumber
            }
        }
    }

    private func verseEndpointStepper(
        label: String,
        value: Int,
        canDec: Bool,
        canInc: Bool,
        tokens t: QuranThemeTokens,
        onDec: @escaping () -> Void,
        onInc: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(label)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)

            HStack(spacing: 4) {
                Button(action: onDec) {
                    Image(systemName: "minus")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(canDec ? t.primaryInk : t.secondaryInk.opacity(0.32))
                        .frame(width: 28, height: 28)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canDec)

                Spacer(minLength: 2)

                Text("\(value)")
                    .font(.system(size: 16, weight: .bold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)
                    .fixedSize(horizontal: true, vertical: false)
                    .contentTransition(.numericText())

                Spacer(minLength: 2)

                Button(action: onInc) {
                    Image(systemName: "plus")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(canInc ? t.primaryInk : t.secondaryInk.opacity(0.32))
                        .frame(width: 28, height: 28)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canInc)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(t.elevatedSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(t.hairline, lineWidth: 0.75)
        )
    }
}

private struct HighlightsSubpageView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let onBack: () -> Void
    let onEditHighlight: (QuranTextHighlight) -> Void
    let onOpenTafsir: (TafsirSheetTarget) -> Void

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var sortedHighlights: [QuranTextHighlight] {
        store.textHighlights.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
            return a.updatedAt > b.updatedAt
        }
    }

    private var sortedBookmarks: [QuranBookmark] {
        store.bookmarks
            .filter(\.isBookmarked)
            .sorted { a, b in
                if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
                return a.updatedAt > b.updatedAt
            }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let allHighlights = sortedHighlights
        let pinnedHighlights = allHighlights.filter(\.isPinned)
        let otherHighlights = allHighlights.filter { !$0.isPinned }
        let bookmarkedEntries = sortedBookmarks
        let isEmptyAll = allHighlights.isEmpty && bookmarkedEntries.isEmpty

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    if isEmptyAll {
                        VStack(spacing: 10) {
                            QuranRoundedBookmarkIcon(size: 26, filled: false, strokeWidth: 1.75)
                                .foregroundStyle(t.secondaryInk.opacity(0.62))
                            Text(L.emptyHighlights(lang))
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                            Text(
                                lang == .english
                                    ? "Hold and drag directly on Arabic or translation text in the reader to highlight phrases and add notes."
                                    : "Tahan dan seret langsung pada teks Arab atau terjemahan di halaman baca untuk menyorot kata dan menambahkan catatan."
                            )
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 48)
                        .quranEditorialSurface(cornerRadius: 18)
                    } else {
                        if !pinnedHighlights.isEmpty {
                            Text(L.pinnedLabel(lang))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            LazyVStack(spacing: 10) {
                                ForEach(pinnedHighlights) { h in
                                    highlightRow(h, tokens: t, lang: lang)
                                }
                            }
                        }

                        if !otherHighlights.isEmpty {
                            if !pinnedHighlights.isEmpty {
                                Text(L.filterAll(lang))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                    .padding(.leading, 2)
                                    .padding(.top, 4)
                            }

                            LazyVStack(spacing: 10) {
                                ForEach(otherHighlights) { h in
                                    highlightRow(h, tokens: t, lang: lang)
                                }
                            }
                        }

                        if !bookmarkedEntries.isEmpty {
                            if !allHighlights.isEmpty {
                                Text(L.bookmarkedSectionLabel(lang))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                    .padding(.leading, 2)
                                    .padding(.top, 4)
                            }

                            LazyVStack(spacing: 10) {
                                ForEach(bookmarkedEntries) { bm in
                                    bookmarkRow(bm, tokens: t, lang: lang)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 64)
                .padding(.bottom, max(54, QuranDeviceMetrics.rawBottomInset + 32))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .ignoresSafeArea(.container, edges: .bottom)
            .quranStatusBarScrollBlur()

            // Floating Native iOS 26 / 27 Liquid Glass Header (Back Orb + Title Pill)
            highlightsGlassContainer {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.light()
                        onBack()
                    } label: {
                        QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(lang == .english ? "Back" : "Kembali")

                    HStack(spacing: 7) {
                        QuranRoundedBookmarkIcon(size: 14.5, filled: false, strokeWidth: 1.75)
                            .foregroundStyle(t.accent)
                        Text(L.filterAll(lang))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                    }
                    .padding(.horizontal, 15)
                    .frame(height: 40)
                    .quranGlassCapsule(interactive: false)

                    Spacer()
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .zIndex(20)
        }
    }

    @ViewBuilder
    private func highlightsGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    @ViewBuilder
    private func highlightRow(_ h: QuranTextHighlight, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        if let s = repository.surah(h.surahNumber),
           let a = repository.ayah(surah: h.surahNumber, ayah: h.ayahNumber) {
            QuranSwipeActionRow(
                cornerRadius: 18,
                leadingAction: QuranSwipeActionSpec(
                    title: h.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang),
                    systemIcon: h.isPinned ? "pin.slash.fill" : "pin.fill",
                    tint: t.accent,
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinTextHighlight(id: h.id)
                        }
                    }
                ),
                trailingAction: QuranSwipeActionSpec(
                    title: L.deleteLabel(lang),
                    systemIcon: "trash.fill",
                    tint: Color(red: 0.86, green: 0.27, blue: 0.25),
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeTextHighlight(id: h.id)
                        }
                    }
                )
            ) {
                TextHighlightRowCard(
                    surah: s,
                    ayah: a,
                    highlight: h,
                    language: lang,
                    isDark: isDarkResolved,
                    onOpen: {
                        QuranHaptics.light()
                        store.openSurah(s.number, ayah: a.number, page: a.page)
                    },
                    onEdit: {
                        QuranHaptics.selection()
                        onEditHighlight(h)
                    },
                    onOpenTafsir: {
                        QuranHaptics.selection()
                        onOpenTafsir(TafsirSheetTarget(surah: s, initialAyahNumber: a.number))
                    },
                    onTogglePin: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinTextHighlight(id: h.id)
                        }
                    },
                    onDelete: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeTextHighlight(id: h.id)
                        }
                    }
                )
            }
        }
    }

    @ViewBuilder
    private func bookmarkRow(_ bm: QuranBookmark, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        if let s = repository.surah(bm.surahNumber),
           let a = repository.ayah(surah: bm.surahNumber, ayah: bm.ayahNumber) {
            QuranSwipeActionRow(
                cornerRadius: 18,
                leadingAction: QuranSwipeActionSpec(
                    title: bm.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang),
                    systemIcon: bm.isPinned ? "pin.slash.fill" : "pin.fill",
                    tint: t.accent,
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinBookmark(id: bm.id)
                        }
                    }
                ),
                trailingAction: QuranSwipeActionSpec(
                    title: L.deleteLabel(lang),
                    systemIcon: "trash.fill",
                    tint: Color(red: 0.86, green: 0.27, blue: 0.25),
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeBookmark(id: bm.id)
                        }
                    }
                )
            ) {
                BookmarkRowCard(
                    surah: s,
                    ayah: a,
                    bookmark: bm,
                    language: lang,
                    isDark: isDarkResolved,
                    onOpen: {
                        QuranHaptics.light()
                        store.openSurah(s.number, ayah: a.number, page: a.page)
                    },
                    onOpenTafsir: {
                        QuranHaptics.selection()
                        onOpenTafsir(TafsirSheetTarget(surah: s, initialAyahNumber: a.number))
                    },
                    onTogglePin: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinBookmark(id: bm.id)
                        }
                    },
                    onDelete: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeBookmark(id: bm.id)
                        }
                    }
                )
            }
        }
    }
}

private struct TextHighlightRowCard: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme

    let surah: Surah
    let ayah: Ayah
    let highlight: QuranTextHighlight
    let language: AppLanguage
    let isDark: Bool
    let onOpen: () -> Void
    let onEdit: () -> Void
    let onOpenTafsir: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void

    private var passageText: String {
        let trimmed = highlight.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return highlight.layer.isArabic ? ayah.arabic : ayah.translation(for: language)
    }

    var body: some View {
        let t = theme.tokens
        let swatch = highlight.color.swatchColor
        let wash = highlight.color.washColor(isDark: isDark)

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 7) {
                    if highlight.isPinned {
                        QuranSymmetricalPinIcon(size: 11, filled: true)
                            .foregroundStyle(t.accent)
                    }
                    Circle()
                        .fill(swatch)
                        .frame(width: 9, height: 9)

                    Text("\(surah.name) · \(highlight.referenceBadge)")
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)

                    Text(highlight.layer.badgeTitle(for: language))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(swatch)
                        .padding(.horizontal, 7.5)
                        .frame(height: 19)
                        .background(swatch.opacity(0.14), in: Capsule())

                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture(perform: onOpen)

                Button(action: onEdit) {
                    QuranRoundedIcon(glyph: .notePen, size: 13, weight: .medium)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 30, height: 30)
                        .background(t.insetSurface, in: Circle())
                }
                .quranLiquidPress(intensity: 1.05)
            }

            VStack(alignment: .leading, spacing: 9) {
                if highlight.layer.isArabic {
                    Text(passageText)
                        .font(store.arabicFontChoice.swiftUIFont(size: 22))
                        .foregroundStyle(t.primaryInk)
                        .lineSpacing(store.arabicFontChoice.lineSpacingAdjustment(for: 10))
                        .multilineTextAlignment(.leading)
                        .environment(\.layoutDirection, .rightToLeft)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background(
                            wash.opacity(isDark ? 0.84 : 0.78),
                            in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(swatch.opacity(isDark ? 0.30 : 0.20), lineWidth: 0.65)
                        )
                        .frame(maxWidth: .infinity, alignment: .trailing)
                } else {
                    Text(passageText)
                        .font(.system(size: 14))
                        .foregroundStyle(t.primaryInk.opacity(0.94))
                        .lineSpacing(4)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(
                            wash.opacity(isDark ? 0.84 : 0.78),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(swatch.opacity(isDark ? 0.30 : 0.20), lineWidth: 0.65)
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if highlight.hasNote {
                    HStack(alignment: .top, spacing: 7) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(swatch)
                            .frame(width: 2.5)
                        Text(highlight.note)
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.primaryInk.opacity(0.90))
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 7)
                    .padding(.horizontal, 10)
                    .background(swatch.opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onOpen)
        }
        .padding(14)
        .quranEditorialSurface(cornerRadius: 18)
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2)
                .fill(swatch)
                .frame(width: 3)
                .padding(.vertical, 14)
                .padding(.leading, 1)
        }
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contextMenu {
            Button(action: onTogglePin) {
                Label(highlight.isPinned ? L.unpinLabel(language) : L.pinLabel(language), systemImage: highlight.isPinned ? "pin.slash" : "pin")
            }
            Button(action: onEdit) {
                Label(language == .english ? "Edit Note" : "Edit Catatan", systemImage: "pencil.line")
            }
            Button(action: onOpen) {
                Label(L.openVerse(language), systemImage: "book")
            }
            Button(action: onOpenTafsir) {
                Label(L.tafsirTitle(language), systemImage: "text.book.closed")
            }
            Button(role: .destructive, action: onDelete) {
                Label(L.deleteLabel(language), systemImage: "trash")
            }
        }
    }
}

private struct HighlightQuickEditSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss

    let highlight: QuranTextHighlight
    @State private var selectedColor: VerseHighlightColor = .amber
    @State private var noteDraft: String = ""
    @State private var didSeed: Bool = false
    @FocusState private var isFocused: Bool

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var passageText: String {
        let trimmed = highlight.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if let a = repository.ayah(surah: highlight.surahNumber, ayah: highlight.ayahNumber) {
            return highlight.layer.isArabic ? a.arabic : a.translation(for: store.language)
        }
        return ""
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let surahName = repository.surah(highlight.surahNumber)?.name ?? "Surah \(highlight.surahNumber)"
        let paletteColors: [VerseHighlightColor] = [.amber, .sage, .sky, .rose, .lavender]

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: "\(surahName) · \(highlight.referenceBadge)",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                // Highlighted Passage Preview (Content-Hugging Size)
                Group {
                    if highlight.layer.isArabic {
                        Text(passageText)
                            .font(store.arabicFontChoice.swiftUIFont(size: 22))
                            .foregroundStyle(t.primaryInk)
                            .lineSpacing(store.arabicFontChoice.lineSpacingAdjustment(for: 10))
                            .multilineTextAlignment(.leading)
                            .environment(\.layoutDirection, .rightToLeft)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(
                                selectedColor.washColor(isDark: isDarkResolved),
                                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                            )
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    } else {
                        Text(passageText)
                            .font(.system(size: 14))
                            .foregroundStyle(t.primaryInk.opacity(0.94))
                            .lineSpacing(4)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .background(
                                selectedColor.washColor(isDark: isDarkResolved),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .animation(QuranLiquidSpring.morph, value: selectedColor)

                // Color Swatches + Delete
                HStack(spacing: 8) {
                    Text(highlight.layer.badgeTitle(for: lang))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(selectedColor.swatchColor)
                        .padding(.horizontal, 10)
                        .frame(height: 26)
                        .background(selectedColor.swatchColor.opacity(0.14), in: Capsule())

                    Spacer(minLength: 4)

                    ForEach(paletteColors) { color in
                        let selected = (selectedColor == color)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) { selectedColor = color }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(color.swatchColor)
                                    .frame(width: 24, height: 24)
                                if selected {
                                    Circle()
                                        .strokeBorder(t.primaryInk.opacity(0.85), lineWidth: 1.8)
                                        .frame(width: 30, height: 30)
                                }
                            }
                            .frame(width: 30, height: 30)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        store.removeTextHighlight(id: highlight.id)
                        dismiss()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(red: 0.86, green: 0.27, blue: 0.25))
                            .frame(width: 32, height: 32)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                // Matched 42pt Liquid Glass Note Pillbar + 42×42 Checkmark Orb
                HStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "pencil.line")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(selectedColor.swatchColor)

                        TextField(
                            lang == .english ? "Add a note to highlight" : "Tambah catatan sorotan",
                            text: $noteDraft
                        )
                        .font(.system(size: 14))
                        .foregroundStyle(t.primaryInk)
                        .focused($isFocused)
                        .submitLabel(.done)
                        .onSubmit(saveAndClose)
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                    .quranGlassCapsule(interactive: true)

                    Button(action: saveAndClose) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(t.accent)
                            .frame(width: 42, height: 42)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 14)
        }
        .onAppear {
            guard !didSeed else { return }
            didSeed = true
            selectedColor = highlight.color == .none ? .amber : highlight.color
            noteDraft = highlight.note
        }
    }

    private func saveAndClose() {
        isFocused = false
        quranDismissKeyboard()
        store.updateTextHighlight(id: highlight.id, color: selectedColor, note: noteDraft)
        dismiss()
    }
}

private struct BookmarkRowCard: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme

    let surah: Surah
    let ayah: Ayah
    let bookmark: QuranBookmark
    let language: AppLanguage
    let isDark: Bool
    let onOpen: () -> Void
    let onOpenTafsir: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let t = theme.tokens
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                if bookmark.isPinned {
                    QuranSymmetricalPinIcon(size: 11, filled: true)
                        .foregroundStyle(t.accent)
                }
                QuranRoundedIcon(glyph: .bookmarkFilled, size: 12)
                    .foregroundStyle(t.accent)
                Text("\(surah.name) · \(surah.number):\(ayah.number)")
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Text("· \(L.pageShort(language)) \(ayah.page)")
                    .font(.system(size: 11.5).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
                Spacer()
            }

            QuranArabicText(
                text: ayah.arabic,
                font: store.arabicFontChoice.swiftUIFont(size: 22),
                color: t.primaryInk,
                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 10),
                lineLimit: 2
            )

            Text(ayah.translation(for: language))
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(15)
        .quranEditorialSurface(cornerRadius: 18)
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contextMenu {
            Button(action: onTogglePin) {
                Label(bookmark.isPinned ? L.unpinLabel(language) : L.pinLabel(language), systemImage: bookmark.isPinned ? "pin.slash" : "pin")
            }
            Button(action: onOpen) {
                Label(L.openVerse(language), systemImage: "book")
            }
            Button(action: onOpenTafsir) {
                Label(L.tafsirTitle(language), systemImage: "text.book.closed")
            }
            Button(role: .destructive, action: onDelete) {
                Label(L.deleteLabel(language), systemImage: "trash")
            }
        }
    }
}

private struct NotesSearchGlassMorphOrbModifier: ViewModifier {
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

private struct NotesSearchGlassMorphCapsuleModifier: ViewModifier {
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

// MARK: - Mathematical Pitch-Snapped Layout & Stationery Paper Canvas (100% Baseline-to-Line Precision!)

private struct JournalPitchSnapStack: Layout {
    let pitch: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = max(100, proposal.width ?? 340)
        var totalH: CGFloat = 0
        for sub in subviews {
            let sz = sub.sizeThatFits(ProposedViewSize(width: width, height: nil))
            let snapped = max(pitch, ceil(sz.height / pitch) * pitch)
            totalH += snapped
        }
        return CGSize(width: width, height: totalH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let width = bounds.width
        var cursorY = bounds.minY
        for sub in subviews {
            let sz = sub.sizeThatFits(ProposedViewSize(width: width, height: nil))
            let snapped = max(pitch, ceil(sz.height / pitch) * pitch)
            // Center non-text cards vertically inside their quantized slot; exact-multiple text blocks have padY == 0!
            let padY = max(0, (snapped - sz.height) * 0.5)
            sub.place(
                at: CGPoint(x: bounds.minX, y: cursorY + padY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: width, height: sz.height)
            )
            cursorY += snapped
        }
    }
}

private struct JournalStationeryBackdrop: View {
    let style: JournalPaperStyle
    let pitch: CGFloat
    let firstRuleY: CGFloat
    let marginX: CGFloat
    let gridOriginX: CGFloat
    let accent: Color
    let isDark: Bool
    let tokens: QuranThemeTokens

    var body: some View {
        Canvas { ctx, size in
            let majorRuleTint = tokens.primaryInk.opacity(isDark ? 0.145 : 0.105)
            let minorRuleTint = tokens.primaryInk.opacity(isDark ? 0.078 : 0.058)
            let dotTint = tokens.primaryInk.opacity(isDark ? 0.25 : 0.185)

            switch style {
            case .plain:
                break

            case .lined:
                var rulePath = Path()
                var y = firstRuleY
                while y <= size.height {
                    rulePath.move(to: CGPoint(x: 0, y: y))
                    rulePath.addLine(to: CGPoint(x: size.width, y: y))
                    y += pitch
                }
                ctx.stroke(rulePath, with: .color(majorRuleTint), lineWidth: 0.75)

                // Classic Twin Atelier Stationery Left Margin Rules
                var marginPrimary = Path()
                marginPrimary.move(to: CGPoint(x: marginX, y: 0))
                marginPrimary.addLine(to: CGPoint(x: marginX, y: size.height))
                ctx.stroke(marginPrimary, with: .color(accent.opacity(isDark ? 0.28 : 0.22)), lineWidth: 0.85)

                var marginSecondary = Path()
                marginSecondary.move(to: CGPoint(x: marginX + 2.4, y: 0))
                marginSecondary.addLine(to: CGPoint(x: marginX + 2.4, y: size.height))
                ctx.stroke(marginSecondary, with: .color(accent.opacity(isDark ? 0.14 : 0.10)), lineWidth: 0.55)

            case .grid:
                // Refined Two-Weight Architectural Graph Grid (14pt sub-grid + 28pt baseline major grid)
                let subPitch = pitch * 0.5
                var minorPath = Path()
                var majorPath = Path()

                var rowIdx = 0
                var y = firstRuleY - subPitch
                while y < 0 { y += subPitch }
                while y <= size.height {
                    let isBaseline = abs((y - firstRuleY).remainder(dividingBy: pitch)) < 1.0
                    if isBaseline {
                        majorPath.move(to: CGPoint(x: 0, y: y))
                        majorPath.addLine(to: CGPoint(x: size.width, y: y))
                    } else {
                        minorPath.move(to: CGPoint(x: 0, y: y))
                        minorPath.addLine(to: CGPoint(x: size.width, y: y))
                    }
                    y += subPitch
                    rowIdx += 1
                }

                var startX = gridOriginX
                while startX - subPitch >= 0 { startX -= subPitch }
                var x = startX
                while x <= size.width {
                    let isMajorCol = abs((x - gridOriginX).remainder(dividingBy: pitch)) < 1.0
                    if isMajorCol {
                        majorPath.move(to: CGPoint(x: x, y: 0))
                        majorPath.addLine(to: CGPoint(x: x, y: size.height))
                    } else {
                        minorPath.move(to: CGPoint(x: x, y: 0))
                        minorPath.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    x += subPitch
                }

                ctx.stroke(minorPath, with: .color(minorRuleTint), lineWidth: 0.48)
                ctx.stroke(majorPath, with: .color(majorRuleTint), lineWidth: 0.72)

            case .dotted:
                // Fine Rhodia / Leuchtturm1917 14pt Half-Pitch Micro-Dot Matrix Aligned to 28pt Baselines
                let dotPitch = pitch * 0.5
                var majorDots = Path()
                var minorDots = Path()
                let rMajor: CGFloat = 1.10
                let rMinor: CGFloat = 0.78

                var startX = gridOriginX
                while startX - dotPitch >= 10 { startX -= dotPitch }
                var startY = firstRuleY
                while startY - dotPitch >= 8 { startY -= dotPitch }

                var y = startY
                while y <= size.height {
                    let isBaselineY = abs((y - firstRuleY).remainder(dividingBy: pitch)) < 1.0
                    var x = startX
                    while x <= size.width - 10 {
                        let isMajorX = abs((x - gridOriginX).remainder(dividingBy: pitch)) < 1.0
                        if isBaselineY && isMajorX {
                            majorDots.addEllipse(in: CGRect(x: x - rMajor, y: y - rMajor, width: rMajor * 2, height: rMajor * 2))
                        } else {
                            minorDots.addEllipse(in: CGRect(x: x - rMinor, y: y - rMinor, width: rMinor * 2, height: rMinor * 2))
                        }
                        x += dotPitch
                    }
                    y += dotPitch
                }
                ctx.fill(minorDots, with: .color(dotTint.opacity(0.62)))
                ctx.fill(majorDots, with: .color(dotTint))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct JournalCardPaperMotif: View {
    let style: JournalPaperStyle
    var accent: Color = .accentColor
    let isDark: Bool
    let ink: Color

    var body: some View {
        Canvas { ctx, size in
            let step: CGFloat = 18
            let strokeTint = ink.opacity(isDark ? 0.085 : 0.062)
            let subTint = ink.opacity(isDark ? 0.042 : 0.032)
            let dotTint = ink.opacity(isDark ? 0.16 : 0.125)

            switch style {
            case .plain:
                break
            case .lined:
                var p = Path()
                var y: CGFloat = 22
                while y < size.height {
                    p.move(to: CGPoint(x: 0, y: y))
                    p.addLine(to: CGPoint(x: size.width, y: y))
                    y += step
                }
                ctx.stroke(p, with: .color(strokeTint), lineWidth: 0.65)

                var margin = Path()
                margin.move(to: CGPoint(x: 11, y: 0))
                margin.addLine(to: CGPoint(x: 11, y: size.height))
                ctx.stroke(margin, with: .color(accent.opacity(isDark ? 0.22 : 0.16)), lineWidth: 0.65)

            case .grid:
                var major = Path()
                var minor = Path()
                let half = step * 0.5
                var idxY = 0
                var y: CGFloat = half
                while y < size.height {
                    if idxY % 2 == 1 {
                        major.move(to: CGPoint(x: 0, y: y))
                        major.addLine(to: CGPoint(x: size.width, y: y))
                    } else {
                        minor.move(to: CGPoint(x: 0, y: y))
                        minor.addLine(to: CGPoint(x: size.width, y: y))
                    }
                    y += half
                    idxY += 1
                }
                var idxX = 0
                var x: CGFloat = half
                while x < size.width {
                    if idxX % 2 == 1 {
                        major.move(to: CGPoint(x: x, y: 0))
                        major.addLine(to: CGPoint(x: x, y: size.height))
                    } else {
                        minor.move(to: CGPoint(x: x, y: 0))
                        minor.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    x += half
                    idxX += 1
                }
                ctx.stroke(minor, with: .color(subTint), lineWidth: 0.45)
                ctx.stroke(major, with: .color(strokeTint), lineWidth: 0.60)

            case .dotted:
                var p = Path()
                let r: CGFloat = 0.85
                let dotStep: CGFloat = 12
                var y: CGFloat = dotStep
                while y < size.height - 4 {
                    var x: CGFloat = dotStep
                    while x < size.width - 4 {
                        p.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                        x += dotStep
                    }
                    y += dotStep
                }
                ctx.fill(p, with: .color(dotTint))
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Apple iOS Journal-Style State of Mind / Emotion Harmonic Bloom & Logger

private struct AppleStateOfMindOrbView: View {
    let valence: Double
    var animated: Bool = true
    var size: CGFloat = 120

    var body: some View {
        let model = JournalEmotionLog(valence: valence)
        if animated {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                let phase = timeline.date.timeIntervalSinceReferenceDate
                orbCanvas(model: model, phase: phase)
            }
            .frame(width: size, height: size)
        } else {
            orbCanvas(model: model, phase: 0.8)
                .frame(width: size, height: size)
        }
    }

    private func orbCanvas(model: JournalEmotionLog, phase: Double) -> some View {
        Canvas { ctx, sz in
            let cx = sz.width * 0.5
            let cy = sz.height * 0.5
            let baseR = min(sz.width, sz.height) * 0.43
            let v = min(1.0, max(-1.0, valence))

            // Continuous polar harmonic parameters matching Apple State of Mind:
            // Negative valence -> 7–8 sharper faceted/wave ridges
            // Neutral (0) -> pure calm concentric circles (amplitude ~ 0.025)
            // Positive valence -> 5–6 lush rounded flower petals
            let lobes: Double = v < -0.1 ? 8.0 : (v > 0.1 ? 6.0 : 5.0)
            let ampMag: Double = abs(v) < 0.12 ? 0.028 : (0.045 + abs(v) * 0.135)
            let sharpness: Double = v < 0 ? (1.0 + abs(v) * 0.85) : 0.72

            let layers: [(scale: CGFloat, alpha: Double, rotSpeed: Double, useSecondary: Bool)] = [
                (1.00, 0.24, 0.22, true),
                (0.80, 0.36, -0.30, false),
                (0.60, 0.56, 0.38, true),
                (0.38, 0.88, -0.25, false)
            ]

            for (idx, layer) in layers.enumerated() {
                let r0 = Double(baseR * layer.scale) * (1.0 + 0.018 * sin(phase * 1.4 + Double(idx)))
                let rot = phase * layer.rotSpeed + Double(idx) * 0.42
                let steps = 96
                var p = Path()

                for step in 0...steps {
                    let theta = (Double(step) / Double(steps)) * 2.0 * Double.pi
                    let rawWave = cos(lobes * (theta + rot))
                    let shaped: Double
                    if v < -0.15 {
                        // Slightly crisper inner valleys for unpleasant states
                        shaped = -pow(abs(min(0, rawWave)), sharpness) + max(0, rawWave) * 0.65
                    } else {
                        // Lush rounded petals for neutral/pleasant states
                        shaped = sin((rawWave + 1.0) * 0.5 * Double.pi) * 2.0 - 1.0
                    }
                    let r = r0 * (1.0 + ampMag * shaped * (1.0 - Double(idx) * 0.12))
                    let pt = CGPoint(
                        x: cx + CGFloat(cos(theta) * r),
                        y: cy + CGFloat(sin(theta) * r)
                    )
                    if step == 0 {
                        p.move(to: pt)
                    } else {
                        p.addLine(to: pt)
                    }
                }
                p.closeSubpath()

                let c1 = layer.useSecondary ? model.secondaryColor : model.primaryColor
                let c2 = layer.useSecondary ? model.primaryColor : model.secondaryColor
                ctx.fill(
                    p,
                    with: .radialGradient(
                        Gradient(colors: [c1.opacity(layer.alpha * 1.1), c2.opacity(layer.alpha * 0.82)]),
                        center: CGPoint(x: cx, y: cy),
                        startRadius: 1,
                        endRadius: baseR * layer.scale * 1.15
                    )
                )
                ctx.stroke(
                    p,
                    with: .color(Color.white.opacity(0.22 * layer.alpha + 0.06)),
                    lineWidth: size > 40 ? 0.85 : 0.45
                )
            }
        }
    }
}

private struct JournalEmotionCompactPill: View {
    let emotion: JournalEmotionLog
    let language: AppLanguage
    let tokens: QuranThemeTokens
    let isDark: Bool
    var showChevron: Bool = false

    var body: some View {
        let feelingLabels = emotion.feelings
            .prefix(2)
            .map { JournalEmotionLog.localizedFeelingLabel($0, lang: language) }
            .joined(separator: ", ")

        HStack(spacing: 6.5) {
            AppleStateOfMindOrbView(valence: emotion.valence, animated: false, size: 17)

            Text(emotion.valenceTitle(for: language))
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(tokens.primaryInk)

            if !feelingLabels.isEmpty {
                Text("· \(feelingLabels)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(tokens.secondaryInk)
                    .lineLimit(1)
            }

            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(tokens.secondaryInk.opacity(0.6))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            emotion.primaryColor.opacity(isDark ? 0.18 : 0.11),
            in: Capsule(style: .continuous)
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(emotion.primaryColor.opacity(isDark ? 0.30 : 0.20), lineWidth: 0.65)
        )
    }
}

private struct JournalEmotionLoggerSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss

    let initialEmotion: JournalEmotionLog?
    let onSave: (JournalEmotionLog) -> Void
    let onRemove: (() -> Void)?

    @State private var valence: Double
    @State private var selectedFeelings: [String]
    @State private var lastTierHaptic: Int

    init(
        initialEmotion: JournalEmotionLog?,
        onSave: @escaping (JournalEmotionLog) -> Void,
        onRemove: (() -> Void)?
    ) {
        let seededValence = initialEmotion?.valence ?? 0.32
        self.initialEmotion = initialEmotion
        self.onSave = onSave
        self.onRemove = onRemove
        _valence = State(initialValue: seededValence)
        _selectedFeelings = State(initialValue: initialEmotion?.feelings ?? [])
        _lastTierHaptic = State(initialValue: JournalEmotionLog(valence: seededValence).tierIndex)
    }

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let isDark = isDarkResolved
        let liveModel = JournalEmotionLog(valence: valence, feelings: selectedFeelings)
        let suggestions = JournalEmotionLog.suggestedFeelings(for: valence, lang: lang)

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: isEN ? "State of Mind" : "Suasana Hati",
                onClose: { dismiss() }
            ) {
                if let onRemove {
                    Button {
                        QuranHaptics.light()
                        onRemove()
                        dismiss()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(Color(red: 0.86, green: 0.27, blue: 0.25))
                            .frame(width: 30, height: 30)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        } content: {
            VStack(spacing: 18) {
                // 1. Living Apple State-of-Mind Multi-Petal Harmonic Bloom
                VStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        liveModel.primaryColor.opacity(isDark ? 0.26 : 0.18),
                                        Color.clear
                                    ],
                                    center: .center,
                                    startRadius: 6,
                                    endRadius: 88
                                )
                            )
                            .frame(width: 168, height: 168)

                        AppleStateOfMindOrbView(valence: valence, animated: true, size: 132)
                    }

                    Text(liveModel.valenceTitle(for: lang))
                        .id("som-tier-\(liveModel.tierIndex)-\(lang.rawValue)")
                        .font(.system(size: 20, weight: .bold))
                        .tracking(-0.3)
                        .foregroundStyle(t.primaryInk)
                        .transition(.blurReplace)
                }
                .animation(QuranLiquidSpring.morph, value: liveModel.tierIndex)

                // 2. Smooth Continuous Valence Slider
                VStack(spacing: 7) {
                    Slider(
                        value: Binding(
                            get: { valence },
                            set: { nextVal in
                                valence = nextVal
                                let nextTier = JournalEmotionLog(valence: nextVal).tierIndex
                                if nextTier != lastTierHaptic {
                                    lastTierHaptic = nextTier
                                    QuranHaptics.selection()
                                }
                            }
                        ),
                        in: -1.0...1.0
                    )
                    .tint(liveModel.primaryColor)

                    HStack {
                        Text(isEN ? "VERY UNPLEASANT" : "SANGAT BERAT")
                            .font(.system(size: 9.5, weight: .semibold))
                            .tracking(0.3)
                            .foregroundStyle(t.secondaryInk)
                        Spacer()
                        Text(isEN ? "VERY PLEASANT" : "SANGAT BERSYUKUR")
                            .font(.system(size: 9.5, weight: .semibold))
                            .tracking(0.3)
                            .foregroundStyle(t.secondaryInk)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .quranEditorialSurface(cornerRadius: 16)

                // 3. Adaptive Feeling Descriptors (Up to 3)
                VStack(alignment: .leading, spacing: 9) {
                    Text(isEN ? "What best describes this feeling?" : "Apa yang paling menggambarkan perasaanmu?")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 2)

                    let cols = [GridItem(.adaptive(minimum: 94), spacing: 8)]
                    LazyVGrid(columns: cols, alignment: .leading, spacing: 8) {
                        ForEach(suggestions, id: \.id) { item in
                            let isSelected = selectedFeelings.contains(item.id)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    if let idx = selectedFeelings.firstIndex(of: item.id) {
                                        selectedFeelings.remove(at: idx)
                                    } else {
                                        if selectedFeelings.count >= 3 {
                                            selectedFeelings.removeFirst()
                                        }
                                        selectedFeelings.append(item.id)
                                    }
                                }
                            } label: {
                                Text(item.label)
                                    .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                                    .foregroundStyle(isSelected ? .white : t.primaryInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.82)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 34)
                                    .background(
                                        isSelected ? liveModel.primaryColor : t.elevatedSurface,
                                        in: Capsule(style: .continuous)
                                    )
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(isSelected ? Color.clear : t.hairline, lineWidth: 0.75)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // 4. Save State of Mind CTA
                Button {
                    QuranHaptics.success()
                    onSave(
                        JournalEmotionLog(
                            valence: valence,
                            feelings: selectedFeelings,
                            loggedAt: Date()
                        )
                    )
                    dismiss()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13.5, weight: .bold))
                        Text(isEN ? "Log State of Mind" : "Simpan Suasana Hati")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(liveModel.primaryColor, in: Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 18)
        }
    }
}

// MARK: - Path-Inspired Scroll-Only Liquid Glass Clock & Month/Year Indicator

private struct JournalPathFloatingClockBadge: View {
    let date: Date
    let language: AppLanguage
    let tokens: QuranThemeTokens
    let isDark: Bool

    private var monthYearText: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: language == .english ? "en_US" : "id_ID")
        f.dateFormat = "MMMM yyyy"
        return f.string(from: date)
    }

    private var dayTimeText: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: language == .english ? "en_US" : "id_ID")
        f.dateFormat = "d MMM · HH:mm"
        return f.string(from: date)
    }

    var body: some View {
        let cal = Calendar.current
        let hour = Double(cal.component(.hour, from: date) % 12)
        let minute = Double(cal.component(.minute, from: date))
        let hourAngle = ((hour + minute / 60.0) / 12.0) * 2.0 * .pi - (.pi / 2.0)
        let minuteAngle = (minute / 60.0) * 2.0 * .pi - (.pi / 2.0)

        HStack(spacing: 7.5) {
            Canvas { ctx, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let radius = min(size.width, size.height) * 0.5 - 1.0
                let ringRect = CGRect(
                    x: center.x - radius,
                    y: center.y - radius,
                    width: radius * 2,
                    height: radius * 2
                )
                ctx.stroke(
                    Path(ellipseIn: ringRect),
                    with: .color(tokens.accent),
                    lineWidth: 1.25
                )

                var hands = Path()
                let hourLen = radius * 0.50
                hands.move(to: center)
                hands.addLine(
                    to: CGPoint(
                        x: center.x + CGFloat(cos(hourAngle)) * hourLen,
                        y: center.y + CGFloat(sin(hourAngle)) * hourLen
                    )
                )

                let minLen = radius * 0.74
                hands.move(to: center)
                hands.addLine(
                    to: CGPoint(
                        x: center.x + CGFloat(cos(minuteAngle)) * minLen,
                        y: center.y + CGFloat(sin(minuteAngle)) * minLen
                    )
                )

                ctx.stroke(
                    hands,
                    with: .color(tokens.accent),
                    style: StrokeStyle(lineWidth: 1.25, lineCap: .round)
                )
            }
            .frame(width: 15, height: 15)

            HStack(spacing: 5) {
                Text(monthYearText)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(tokens.primaryInk)
                    .contentTransition(.numericText())

                Text("· \(dayTimeText)")
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(tokens.secondaryInk)
                    .contentTransition(.numericText())
            }
            .animation(QuranLiquidSpring.morph, value: monthYearText)
        }
        .padding(.horizontal, 12)
        .frame(height: 33)
        .quranGlassCapsule(interactive: false)
        .shadow(
            color: Color.black.opacity(isDark ? 0.28 : 0.10),
            radius: 10,
            x: 0,
            y: 4
        )
    }
}
