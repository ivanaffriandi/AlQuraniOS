import SwiftUI
import UIKit

// MARK: - Native iOS 26 / 27 Notes & Journal Workspace (Full-Screen Apple Notes Editor!)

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

struct BookmarksView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Namespace private var filterNamespace

    private enum NotesTabFilter: String, CaseIterable, Identifiable {
        case journal
        case verses
        case recent

        var id: String { rawValue }

        func title(for lang: AppLanguage) -> String {
            switch self {
            case .journal: return L.filterJournal(lang)
            case .verses: return L.filterAll(lang)
            case .recent: return L.filterRecent(lang)
            }
        }
    }

    @State private var notesNavPath: [NoteEditorRoute] = []
    @State private var filter: NotesTabFilter = .journal
    @State private var searchText: String = ""
    @State private var showSearchBar: Bool = false
    @State private var editVerseTarget: AyahActionTarget? = nil
    @FocusState private var isSearchFocused: Bool

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var filteredJournalNotes: [QuranJournalNote] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let base = store.journalNotes.filter { note in
            guard !q.isEmpty else { return true }
            if note.title.lowercased().contains(q) || note.body.lowercased().contains(q) { return true }
            if note.tags.contains(where: { $0.lowercased().contains(q) }) { return true }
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

    private var filteredBookmarks: [QuranBookmark] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let base = store.bookmarks.filter(\.hasAnyContent)
        guard !q.isEmpty else { return base }
        return base.filter { bm in
            if bm.note.lowercased().contains(q) { return true }
            if let s = repository.surah(bm.surahNumber), s.name.lowercased().contains(q) { return true }
            if let a = repository.ayah(surah: bm.surahNumber, ayah: bm.ayahNumber) {
                return a.translationEN.lowercased().contains(q) || a.translationID.lowercased().contains(q)
            }
            return false
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        NavigationStack(path: $notesNavPath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 15) {
                        if showSearchBar {
                            searchField(tokens: t, lang: lang)
                                .transition(QuranTransition.glassExpandTop)
                        }

                        QuranSegmentedPillTrack {
                            ForEach(NotesTabFilter.allCases) { item in
                                let selected = filter == item
                                Button {
                                    QuranHaptics.selection()
                                    isSearchFocused = false
                                    withAnimation(QuranLiquidSpring.morph) { filter = item }
                                } label: {
                                    Text(item.title(for: lang))
                                        .font(.system(size: 13, weight: selected ? .semibold : .medium))
                                        .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 34)
                                        .modifier(ActiveGlassPillModifier(isActive: selected, id: "notesTabFilter", namespace: filterNamespace))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        switch filter {
                        case .journal:
                            journalNotesSection(tokens: t, lang: lang)
                        case .verses:
                            bookmarksSection(tokens: t, lang: lang)
                        case .recent:
                            recentSection(tokens: t, lang: lang)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 60)
                    .padding(.bottom, 18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .containerRelativeFrame(.horizontal)
                    .animation(QuranLiquidSpring.viscous, value: showSearchBar)
                }
                .scrollDismissesKeyboard(.interactively)
                .quranStatusBarScrollBlur()

                headerBar(tokens: t, lang: lang)
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .zIndex(12)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: NoteEditorRoute.self) { route in
                NativeJournalEditorView(initialNote: route.note)
                    .toolbar(.hidden, for: .navigationBar)
                    .toolbar(.hidden, for: .tabBar)
            }
        }
        .onChange(of: store.showNewNoteEditor) { _, shouldOpen in
            guard shouldOpen else { return }
            store.showNewNoteEditor = false
            filter = .journal
            var draft = QuranJournalNote()
            if let quoted = store.pendingQuoteDraft {
                draft.quotedVerses = [quoted]
                draft.tint = .sky
                store.pendingQuoteDraft = nil
            }
            notesNavPath.append(NoteEditorRoute(note: draft))
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab != .bookmarks {
                isSearchFocused = false
            }
        }
        .quranDrawer(item: $editVerseTarget) { item in
            AyahActionSheet(target: item)
                .environmentObject(store)
                .environmentObject(audio)
        }
    }

    private func headerBar(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 10) {
            Text(L.savedTitle(lang))
                .font(.system(size: 24, weight: .semibold))
                .tracking(-0.45)
                .foregroundStyle(t.primaryInk)

            Spacer()

            QuranHeaderOrb(
                glyph: .searchLens,
                isActive: showSearchBar,
                size: 42,
                iconSize: 16,
                accessibilityTitle: L.searchTitle(lang)
            ) {
                QuranHaptics.selection()
                withAnimation(QuranLiquidSpring.morph) {
                    showSearchBar.toggle()
                    if showSearchBar {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            isSearchFocused = true
                        }
                    } else {
                        isSearchFocused = false
                        searchText = ""
                    }
                }
            }

            Button {
                QuranHaptics.soft()
                isSearchFocused = false
                notesNavPath.append(NoteEditorRoute(note: QuranJournalNote()))
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(t.accent)
                    .frame(width: 42, height: 42)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L.newNoteTitle(lang))
        }
    }

    private func searchField(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 8) {
            QuranRoundedIcon(glyph: .searchLens, size: 14, strokeWidth: 1.8)
                .foregroundStyle(isSearchFocused ? t.accent : t.secondaryInk)

            TextField(L.searchNotesPlaceholder(lang), text: $searchText)
                .font(.system(size: 14))
                .foregroundStyle(t.primaryInk)
                .focused($isSearchFocused)
                .submitLabel(.search)

            if !searchText.isEmpty {
                Button {
                    QuranHaptics.light()
                    searchText = ""
                } label: {
                    QuranRoundedIcon(glyph: .closeCross, size: 11, strokeWidth: 2.0)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 24, height: 24)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 42)
        .quranEditorialSurface(cornerRadius: 999)
    }

    // MARK: Journal Notes List (Pinned + Regular)

    private func journalNotesSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let notes = filteredJournalNotes
        let pinned = notes.filter(\.isPinned)
        let others = notes.filter { !$0.isPinned }

        return VStack(alignment: .leading, spacing: 14) {
            if notes.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "note.text.badge.plus")
                        .font(.system(size: 28, weight: .regular))
                        .foregroundStyle(t.accent.opacity(0.75))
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
                        notesNavPath.append(NoteEditorRoute(note: QuranJournalNote()))
                    }
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 42)
                .quranEditorialSurface(cornerRadius: 20)
            } else {
                if !pinned.isEmpty {
                    Text(L.pinnedLabel(lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 2)

                    LazyVStack(spacing: 10) {
                        ForEach(pinned) { note in
                            noteCard(note, tokens: t, lang: lang)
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

                    LazyVStack(spacing: 10) {
                        ForEach(others) { note in
                            noteCard(note, tokens: t, lang: lang)
                        }
                    }
                }
            }
        }
    }

    private func noteCard(_ note: QuranJournalNote, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let isDark = isDarkResolved
        let accent = note.tint != .none ? note.tint.swatchColor : t.accent
        let wash = note.tint != .none ? note.tint.washColor(isDark: isDark).opacity(0.45) : Color.clear

        return Button {
            QuranHaptics.light()
            isSearchFocused = false
            notesNavPath.append(NoteEditorRoute(note: note))
        } label: {
            noteCardBody(note, accent: accent, wash: wash, isDark: isDark, tokens: t, lang: lang)
        }
        .quranElasticCardPress()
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
            if let img = QuranShareCardRenderer.renderNoteImage(
                note: note,
                theme: store.selectedTheme,
                isDark: isDark,
                fontChoice: store.arabicFontChoice,
                language: lang
            ) {
                QuranShareCardRenderer.presentSystemShare(items: [img])
            }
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

    private func noteCardBody(
        _ note: QuranJournalNote,
        accent: Color,
        wash: Color,
        isDark: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center, spacing: 7) {
                if note.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(accent)
                } else if note.tint != .none {
                    Circle()
                        .fill(accent)
                        .frame(width: 8, height: 8)
                }

                Text(note.displayTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                Spacer()

                Text(note.updatedAt, style: .date)
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.85))
            }

            if !note.body.isEmpty {
                Text(note.body)
                    .font(.system(size: 13))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(3.2)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !note.quotedVerses.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(note.quotedVerses.prefix(2)) { quote in
                        quotedSnippetChip(quote, accent: accent, isDark: isDark, tokens: t, lang: lang)
                    }
                }
            }

            if !note.tags.isEmpty {
                HStack(spacing: 6) {
                    ForEach(note.tags.prefix(4), id: \.self) { raw in
                        if let tag = ReflectionTag(rawValue: raw) {
                            Text(tag.title(for: lang))
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(accent)
                                .padding(.horizontal, 8.5)
                                .padding(.vertical, 3)
                                .background(accent.opacity(0.12), in: Capsule())
                        }
                    }
                }
            }
        }
        .padding(15)
        .background(wash)
        .quranEditorialSurface(cornerRadius: 18)
        .overlay(alignment: .leading) {
            if note.tint != .none {
                RoundedRectangle(cornerRadius: 2)
                    .fill(accent)
                    .frame(width: 3)
                    .padding(.vertical, 14)
                    .padding(.leading, 1)
            }
        }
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
                Text("QS. \(quote.surahName) · \(quote.surahNumber):\(quote.ayahNumber)")
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(accent)
                Text(quote.translation(for: lang))
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.primaryInk.opacity(0.80))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(accent.opacity(isDark ? 0.14 : 0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    // MARK: Saved / Highlighted / Annotated Verses

    private func bookmarksSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let entries = filteredBookmarks
        return VStack(alignment: .leading, spacing: 10) {
            if entries.isEmpty {
                VStack(spacing: 10) {
                    QuranRoundedIcon(glyph: .bookmarkRibbon, size: 24, weight: .regular)
                        .foregroundStyle(t.secondaryInk.opacity(0.6))
                    Text(L.emptyMarks(lang))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                    Text(L.emptyBookmarksHint(lang))
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 44)
                .quranEditorialSurface(cornerRadius: 18)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(entries) { bm in
                        if let s = repository.surah(bm.surahNumber),
                           let a = repository.ayah(surah: bm.surahNumber, ayah: bm.ayahNumber) {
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
                                onEditNote: {
                                    QuranHaptics.selection()
                                    editVerseTarget = AyahActionTarget(surah: s, ayah: a, initialTab: .note)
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
        }
    }

    // MARK: Reading History

    private func recentSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if store.recentPositions.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "clock")
                        .font(.system(size: 24))
                        .foregroundStyle(t.secondaryInk.opacity(0.6))
                    Text(lang == .english ? "No recent history yet" : "Belum ada riwayat bacaan")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
                .quranEditorialSurface(cornerRadius: 18)
            } else {
                LazyVStack(spacing: 9) {
                    ForEach(store.recentPositions) { pos in
                        let s = repository.surah(pos.surahNumber)
                        Button {
                            QuranHaptics.light()
                            store.openSurah(pos.surahNumber, ayah: pos.ayahNumber, page: pos.page)
                        } label: {
                            HStack(spacing: 12) {
                                QuranRubElHizbBadge(number: pos.surahNumber, size: 36)
                                VStack(alignment: .leading, spacing: 2.5) {
                                    Text(s?.name ?? "Surah \(pos.surahNumber)")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)
                                    Text("\(L.verse(lang)) \(pos.ayahNumber) · Juz \(pos.juz) · \(L.pageShort(lang)) \(pos.page)")
                                        .font(.system(size: 11.5).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk)
                                }
                                Spacer()
                                Text(s?.arabicName ?? "")
                                    .font(store.arabicFontChoice.swiftUIFont(size: 21))
                                    .foregroundStyle(t.accent)
                                    .environment(\.layoutDirection, .rightToLeft)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .quranEditorialSurface(cornerRadius: 16)
                        }
                        .quranElasticCardPress()
                    }
                }
            }
        }
    }
}

// MARK: - Full-Screen Native iOS 26 / 27 Apple Notes Style Editor

private struct NativeJournalEditorView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    let initialNote: QuranJournalNote

    @State private var draft: QuranJournalNote
    @State private var showVersePicker: Bool = false
    @State private var didSaveExplicitly: Bool = false
    @State private var didDelete: Bool = false
    @FocusState private var focusedField: EditorField?

    private enum EditorField: Hashable {
        case title
        case body
    }

    init(initialNote: QuranJournalNote) {
        self.initialNote = initialNote
        _draft = State(initialValue: initialNote)
    }

    private var isExisting: Bool {
        store.journalNotes.contains(where: { $0.id == initialNote.id })
    }

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var hasUnsavedMeaningfulContent: Bool {
        draft.isMeaningful && draft != initialNote
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let accent = draft.tint != .none ? draft.tint.swatchColor : t.accent

        ZStack(alignment: .top) {
            // Calm Apple Notes paper canvas (whisper of theme tint, zero harsh background noise!)
            QuranLiquidCanvas(readingFocus: true)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    // Metadata line like Apple Notes ("Dec 19, 2026 at 19:35")
                    HStack(spacing: 8) {
                        Text(draft.updatedAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.system(size: 12, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk.opacity(0.85))

                        if draft.tint != .none {
                            Circle()
                                .fill(accent)
                                .frame(width: 7, height: 7)
                        }

                        Spacer()

                        if !draft.body.isEmpty {
                            Text("\(draft.body.split(whereSeparator: \.isWhitespace).count) \(lang == .english ? "words" : "kata")")
                                .font(.system(size: 11.5).monospacedDigit())
                                .foregroundStyle(t.secondaryInk.opacity(0.65))
                        }
                    }

                    // Seamless Open-Canvas Large Title (No Box!)
                    TextField(L.noteTitlePlaceholder(lang), text: $draft.title, axis: .vertical)
                        .font(.system(size: 27, weight: .bold))
                        .tracking(-0.5)
                        .foregroundStyle(t.primaryInk)
                        .focused($focusedField, equals: .title)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .body }

                    // Inline Active Tags (tap × to remove)
                    if !draft.tags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(draft.tags, id: \.self) { raw in
                                    if let tag = ReflectionTag(rawValue: raw) {
                                        Button {
                                            QuranHaptics.light()
                                            withAnimation(QuranLiquidSpring.morph) {
                                                draft.tags.removeAll { $0 == raw }
                                            }
                                        } label: {
                                            HStack(spacing: 4) {
                                                Text(tag.title(for: lang))
                                                    .font(.system(size: 11.5, weight: .semibold))
                                                Image(systemName: "xmark")
                                                    .font(.system(size: 8.5, weight: .bold))
                                                    .opacity(0.75)
                                            }
                                            .foregroundStyle(accent)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 4.5)
                                            .background(accent.opacity(0.12), in: Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    // Embedded Quoted Quran Verses on the Note Canvas
                    if !draft.quotedVerses.isEmpty {
                        VStack(spacing: 10) {
                            ForEach(draft.quotedVerses) { quote in
                                embeddedQuoteCard(quote, accent: accent, tokens: t, lang: lang)
                            }
                        }
                        .padding(.vertical, 2)
                    }

                    // Full-Height Borderless Native Writing Canvas
                    ZStack(alignment: .topLeading) {
                        if draft.body.isEmpty {
                            Text(L.noteBodyPlaceholder(lang))
                                .font(.system(size: 16.5))
                                .foregroundStyle(t.secondaryInk.opacity(0.50))
                                .padding(.top, 8)
                                .padding(.leading, 4)
                                .allowsHitTesting(false)
                        }

                        TextEditor(text: $draft.body)
                            .font(.system(size: 16.5))
                            .foregroundStyle(t.primaryInk)
                            .lineSpacing(5.5)
                            .scrollContentBackground(.hidden)
                            .focused($focusedField, equals: .body)
                            .frame(minHeight: 360)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 64)
                .padding(.bottom, 100)
                .frame(maxWidth: .infinity, alignment: .leading)
                .containerRelativeFrame(.horizontal)
            }
            .scrollDismissesKeyboard(.interactively)
            .quranStatusBarScrollBlur()

            // Native iOS 26 / 27 Liquid Glass Editor Navigation Bar
            editorTopBar(accent: accent, tokens: t, lang: lang)
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .zIndex(15)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Floating Apple Notes Style Liquid Glass Bottom Toolbar
            editorBottomToolbar(accent: accent, tokens: t, lang: lang)
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
        }
        .onAppear {
            if !isExisting && draft.quotedVerses.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
                    focusedField = .title
                }
            } else if !isExisting && !draft.quotedVerses.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
                    focusedField = .body
                }
            }
        }
        .onDisappear {
            if !didDelete && !didSaveExplicitly && hasUnsavedMeaningfulContent {
                store.saveJournalNote(draft)
            }
        }
        .quranDrawer(isPresented: $showVersePicker) {
            VerseQuotePickerSheet { quoted in
                if !draft.quotedVerses.contains(where: { $0.id == quoted.id }) {
                    withAnimation(QuranLiquidSpring.viscous) {
                        draft.quotedVerses.append(quoted)
                    }
                }
            }
            .environmentObject(repository)
            .environmentObject(store)
        }
    }

    private func editorTopBar(accent: Color, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 8) {
            QuranHeaderOrb(glyph: .backArrow, size: 42, iconSize: 16, accessibilityTitle: L.savedTitle(lang)) {
                saveAndClose()
            }

            Spacer()

            QuranHeaderPillGroup(height: 42) {
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.dropletPop) {
                        draft.isPinned.toggle()
                    }
                } label: {
                    Image(systemName: draft.isPinned ? "pin.fill" : "pin")
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(draft.isPinned ? accent : t.primaryInk)
                        .frame(width: 38, height: 42)
                        .contentShape(Rectangle())
                }
                .quranLiquidPress(intensity: 1.1)

                if draft.isMeaningful {
                    Button {
                        focusedField = nil
                        quranDismissKeyboard()
                        if let img = QuranShareCardRenderer.renderNoteImage(
                            note: draft,
                            theme: store.selectedTheme,
                            isDark: isDarkResolved,
                            fontChoice: store.arabicFontChoice,
                            language: lang
                        ) {
                            QuranShareCardRenderer.presentSystemShare(items: [img])
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 38, height: 42)
                            .contentShape(Rectangle())
                    }
                    .quranLiquidPress(intensity: 1.1)
                }

                if isExisting {
                    Button {
                        didDelete = true
                        focusedField = nil
                        quranDismissKeyboard()
                        store.deleteJournalNote(id: draft.id)
                        dismiss()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(Color.red.opacity(0.88))
                            .frame(width: 38, height: 42)
                            .contentShape(Rectangle())
                    }
                    .quranLiquidPress(intensity: 1.1)
                }
            }

            if focusedField != nil || draft.isMeaningful {
                Button {
                    saveOrDismissKeyboard()
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(t.accent)
                        .frame(width: 42, height: 42)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L.doneLabel(lang))
            }
        }
    }

    private func editorBottomToolbar(accent: Color, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 2) {
                // Quote Quran Verse Button
                Button {
                    QuranHaptics.selection()
                    focusedField = nil
                    quranDismissKeyboard()
                    showVersePicker = true
                } label: {
                    HStack(spacing: 5.5) {
                        Image(systemName: "book.closed")
                            .font(.system(size: 14, weight: .medium))
                        Text(L.quoteVerseLabel(lang))
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(t.primaryInk)
                    .padding(.horizontal, 13)
                    .frame(height: 42)
                    .contentShape(Rectangle())
                }
                .quranLiquidPress(intensity: 1.08)

                Divider().frame(height: 18).overlay(t.hairline)

                // Color Tint Menu
                Menu {
                    ForEach(VerseHighlightColor.allCases) { color in
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.dropletPop) {
                                draft.tint = color
                            }
                        } label: {
                            HStack {
                                Text(color.title(for: lang))
                                if draft.tint == color { Image(systemName: "checkmark") }
                            }
                        }
                    }
                } label: {
                    Circle()
                        .fill(draft.tint == .none ? t.secondaryInk.opacity(0.35) : draft.tint.swatchColor)
                        .frame(width: 17, height: 17)
                        .overlay(Circle().strokeBorder(t.strongHairline, lineWidth: 0.7))
                        .frame(width: 40, height: 42)
                        .contentShape(Rectangle())
                }

                Divider().frame(height: 18).overlay(t.hairline)

                // Tags Menu
                Menu {
                    ForEach(ReflectionTag.allCases) { tag in
                        let key = tag.rawValue
                        let active = draft.tags.contains(key)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                if active { draft.tags.removeAll { $0 == key } } else { draft.tags.append(key) }
                            }
                        } label: {
                            HStack {
                                Text(tag.title(for: lang))
                                if active { Image(systemName: "checkmark") }
                            }
                        }
                    }
                } label: {
                    Image(systemName: draft.tags.isEmpty ? "tag" : "tag.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(draft.tags.isEmpty ? t.primaryInk : accent)
                        .frame(width: 40, height: 42)
                        .contentShape(Rectangle())
                }
            }
            .padding(.horizontal, 4)
            .quranGlassCapsule(interactive: true)

            Spacer()

            if focusedField != nil {
                Button {
                    QuranHaptics.light()
                    focusedField = nil
                    quranDismissKeyboard()
                } label: {
                    Image(systemName: "keyboard.chevron.compact.down")
                        .font(.system(size: 15.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 42, height: 42)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)
                .transition(QuranTransition.microPop)
            }
        }
        .animation(QuranLiquidSpring.morph, value: focusedField != nil)
    }

    private func embeddedQuoteCard(_ quote: QuotedVerse, accent: Color, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("QS. \(quote.surahName) · \(quote.surahNumber):\(quote.ayahNumber)")
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(accent)
                Spacer()
                Button {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.morph) {
                        draft.quotedVerses.removeAll { $0.id == quote.id }
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 22, height: 22)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(.plain)
            }

            QuranArabicText(
                text: quote.arabic,
                font: store.arabicFontChoice.swiftUIFont(size: 21),
                color: t.primaryInk,
                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8)
            )

            Text("“\(quote.translation(for: lang))”")
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .lineSpacing(3)
        }
        .padding(14)
        .background(accent.opacity(isDarkResolved ? 0.14 : 0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2)
                .fill(accent)
                .frame(width: 3)
                .padding(.vertical, 12)
                .padding(.leading, 1)
        }
    }

    private func saveOrDismissKeyboard() {
        focusedField = nil
        quranDismissKeyboard()
        if draft.isMeaningful {
            didSaveExplicitly = true
            store.saveJournalNote(draft)
            dismiss()
        } else {
            dismiss()
        }
    }

    private func saveAndClose() {
        focusedField = nil
        quranDismissKeyboard()
        if draft.isMeaningful && draft != initialNote {
            didSaveExplicitly = true
            store.saveJournalNote(draft)
        }
        dismiss()
    }
}

private struct VerseQuotePickerSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    let onPick: (QuotedVerse) -> Void

    @State private var selectedSurah: Int = 1
    @State private var selectedAyah: Int = 1

    private var currentSurahObj: Surah? { repository.surah(selectedSurah) }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(title: L.pickVerseTitle(lang), onClose: { dismiss() })
        } content: {
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    Picker("Surah", selection: $selectedSurah) {
                        ForEach(repository.surahs) { s in
                            Text("\(s.number). \(s.name)").tag(s.number)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(maxWidth: .infinity, maxHeight: 155)

                    let maxAyah = max(1, currentSurahObj?.ayahCount ?? 7)
                    Picker(L.verse(lang), selection: $selectedAyah) {
                        ForEach(1...maxAyah, id: \.self) { a in
                            Text("\(L.verse(lang)) \(a)").tag(a)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(width: 112, height: 155)
                }
                .onChange(of: selectedSurah) { _, _ in selectedAyah = 1 }
                .quranEditorialSurface(cornerRadius: 18)

                if let s = currentSurahObj, let a = repository.ayah(surah: s.number, ayah: selectedAyah) {
                    VStack(alignment: .leading, spacing: 6) {
                        QuranArabicText(
                            text: a.arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: 20),
                            color: t.primaryInk,
                            lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8),
                            lineLimit: 2
                        )
                        Text(a.translation(for: lang))
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(2)
                    }
                    .padding(12)
                    .quranEditorialSurface(cornerRadius: 14)

                    QuranPrimaryPill(title: L.quoteVerseLabel(lang), glyph: .checkMark) {
                        QuranHaptics.success()
                        onPick(QuotedVerse(surah: s, ayah: a))
                        dismiss()
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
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
    let onEditNote: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let t = theme.tokens
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 7) {
                    if bookmark.hasHighlight {
                        Circle()
                            .fill(bookmark.highlight.swatchColor)
                            .frame(width: 9, height: 9)
                    } else {
                        QuranRoundedIcon(glyph: .bookmarkFilled, size: 12)
                            .foregroundStyle(t.accent)
                    }
                    Text("\(surah.name) · \(surah.number):\(ayah.number)")
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                    Text("· \(L.pageShort(language)) \(ayah.page)")
                        .font(.system(size: 11.5).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture(perform: onOpen)

                Button(action: onEditNote) {
                    QuranRoundedIcon(glyph: .notePen, size: 13, weight: .medium)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 30, height: 30)
                        .background(t.insetSurface, in: Circle())
                }
                .quranLiquidPress(intensity: 1.05)

                Button(action: onDelete) {
                    QuranRoundedIcon(glyph: .trashBin, size: 13, weight: .medium)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 30, height: 30)
                        .background(t.insetSurface, in: Circle())
                }
                .quranLiquidPress(intensity: 1.05)
            }

            VStack(alignment: .leading, spacing: 10) {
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

                if !bookmark.tags.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(bookmark.tags, id: \.self) { raw in
                            if let tag = ReflectionTag(rawValue: raw) {
                                Text(tag.title(for: language))
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(bookmark.hasHighlight ? bookmark.highlight.swatchColor : t.accent)
                                    .padding(.horizontal, 8.5)
                                    .padding(.vertical, 3)
                                    .background((bookmark.hasHighlight ? bookmark.highlight.swatchColor : t.accent).opacity(0.13), in: Capsule())
                            }
                        }
                    }
                }

                if bookmark.hasNote {
                    HStack(alignment: .top, spacing: 7) {
                        Rectangle()
                            .fill(bookmark.hasHighlight ? bookmark.highlight.swatchColor : t.softGold)
                            .frame(width: 2.5)
                            .clipShape(Capsule())
                        Text(bookmark.note)
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.primaryInk.opacity(0.90))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 7)
                    .padding(.horizontal, 10)
                    .background((bookmark.hasHighlight ? bookmark.highlight.swatchColor : t.softGold).opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onOpen)
        }
        .padding(15)
        .background(bookmark.hasHighlight ? bookmark.highlight.washColor(isDark: isDark).opacity(0.55) : Color.clear)
        .quranEditorialSurface(cornerRadius: 18)
        .overlay(alignment: .leading) {
            if bookmark.hasHighlight {
                RoundedRectangle(cornerRadius: 2)
                    .fill(bookmark.highlight.swatchColor)
                    .frame(width: 3.5)
                    .padding(.vertical, 14)
                    .padding(.leading, 1)
            }
        }
    }
}
