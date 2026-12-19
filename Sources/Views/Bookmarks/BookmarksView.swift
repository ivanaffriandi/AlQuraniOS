import SwiftUI
import UIKit

// MARK: - Notes & Journal Workspace (With Quoted Verses, Pinning, Smart Keyboard & Verse Highlights)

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

    @State private var filter: NotesTabFilter = .journal
    @State private var searchText: String = ""
    @State private var showSearchBar: Bool = false
    @State private var editingNote: QuranJournalNote? = nil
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

            // Sticky Elastic Liquid Glass Header
            headerBar(tokens: t, lang: lang)
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .zIndex(12)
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
            editingNote = draft
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab != .bookmarks {
                isSearchFocused = false
            }
        }
        .quranDrawer(item: $editingNote) { noteDraft in
            JournalNoteEditorSheet(initialNote: noteDraft)
                .environmentObject(repository)
                .environmentObject(store)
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

            QuranHeaderPillGroup(height: 42) {
                QuranHeaderGroupButton(
                    glyph: .searchLens,
                    isActive: showSearchBar,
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
            }

            Button {
                QuranHaptics.soft()
                isSearchFocused = false
                editingNote = QuranJournalNote()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 17, weight: .semibold))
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
                        editingNote = QuranJournalNote()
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
            editingNote = note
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

// MARK: - Rich Liquid Glass Journal Note Editor Drawer (Smart Keyboard + Quote Verse Picker!)

private struct JournalNoteEditorSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss

    let initialNote: QuranJournalNote

    @State private var draft: QuranJournalNote
    @State private var showVersePicker: Bool = false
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

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let accent = draft.tint != .none ? draft.tint.swatchColor : t.accent

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: isExisting ? L.editNoteTitle(lang) : L.newNoteTitle(lang),
                onClose: {
                    focusedField = nil
                    quranDismissKeyboard()
                    dismiss()
                }
            ) {
                HStack(spacing: 6) {
                    Button {
                        QuranHaptics.selection()
                        draft.isPinned.toggle()
                    } label: {
                        Image(systemName: draft.isPinned ? "pin.fill" : "pin")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(draft.isPinned ? accent : t.secondaryInk)
                            .frame(width: 30, height: 30)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)

                    if isExisting {
                        Button {
                            focusedField = nil
                            quranDismissKeyboard()
                            store.deleteJournalNote(id: draft.id)
                            dismiss()
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.red.opacity(0.85))
                                .frame(width: 30, height: 30)
                                .background(t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                // Title Field
                TextField(L.noteTitlePlaceholder(lang), text: $draft.title)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                    .focused($focusedField, equals: .title)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .body }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(t.elevatedSurface, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).strokeBorder(t.hairline, lineWidth: 0.8))

                // Multiline Reflection Body with Smart Placeholder
                ZStack(alignment: .topLeading) {
                    if draft.body.isEmpty {
                        Text(L.noteBodyPlaceholder(lang))
                            .font(.system(size: 14.5))
                            .foregroundStyle(t.secondaryInk.opacity(0.65))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $draft.body)
                        .font(.system(size: 14.5))
                        .foregroundStyle(t.primaryInk)
                        .scrollContentBackground(.hidden)
                        .focused($focusedField, equals: .body)
                        .frame(minHeight: 155, maxHeight: 260)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                }
                .background(t.elevatedSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(focusedField == .body ? accent.opacity(0.60) : t.hairline, lineWidth: focusedField == .body ? 1.2 : 0.8)
                )

                // Quoted Verses Section
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(L.quotedVersesLabel(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                        Spacer()
                        QuranMicroPill(title: L.quoteVerseLabel(lang), glyph: .mushafBook, isProminent: true) {
                            focusedField = nil
                            quranDismissKeyboard()
                            showVersePicker = true
                        }
                    }

                    ForEach(draft.quotedVerses) { quote in
                        VStack(alignment: .leading, spacing: 6) {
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
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(t.secondaryInk)
                                        .frame(width: 22, height: 22)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            QuranArabicText(
                                text: quote.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: 20),
                                color: t.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8)
                            )
                            Text(quote.translation(for: lang))
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(3)
                        }
                        .padding(12)
                        .background(accent.opacity(isDarkResolved ? 0.14 : 0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }

                // Color Tint Strip
                VStack(alignment: .leading, spacing: 6) {
                    Text(L.highlightLabel(lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                    HStack(spacing: 10) {
                        ForEach(VerseHighlightColor.allCases) { color in
                            let selected = draft.tint == color
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.dropletPop) {
                                    draft.tint = color
                                }
                            } label: {
                                ZStack {
                                    if color == .none {
                                        Circle().fill(t.insetSurface).frame(width: 28, height: 28)
                                            .overlay(Image(systemName: "nosign").font(.system(size: 12)).foregroundStyle(t.secondaryInk))
                                    } else {
                                        Circle().fill(color.swatchColor).frame(width: 28, height: 28)
                                            .overlay { if selected { Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white) } }
                                    }
                                    if selected {
                                        Circle().strokeBorder(color == .none ? t.accent : color.swatchColor, lineWidth: 1.9).frame(width: 35, height: 35)
                                    }
                                }
                                .frame(width: 37, height: 37)
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                    }
                }

                // Tags Strip
                QuranScrollablePillTrack(bleedLeading: 20, bleedTrailing: 20) {
                    HStack(spacing: 8) {
                        ForEach(ReflectionTag.allCases) { tag in
                            let key = tag.rawValue
                            let active = draft.tags.contains(key)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    if active { draft.tags.removeAll { $0 == key } } else { draft.tags.append(key) }
                                }
                            } label: {
                                Text(tag.title(for: lang))
                                    .font(.system(size: 12.5, weight: active ? .semibold : .medium))
                                    .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                                    .padding(.horizontal, 13)
                                    .frame(height: 31)
                                    .background(active ? accent : t.insetSurface, in: Capsule())
                            }
                            .quranLiquidPress()
                        }
                    }
                }

                // Bottom Action Row: Share + Save
                HStack(spacing: 10) {
                    if draft.isMeaningful {
                        QuranSecondaryPill(title: lang == .english ? "Share" : "Bagikan", glyph: .shareUp) {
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
                        }
                    }
                    Spacer()
                    QuranPrimaryPill(title: L.saveNote(lang), glyph: .checkMark, isDisabled: !draft.isMeaningful) {
                        focusedField = nil
                        quranDismissKeyboard()
                        store.saveJournalNote(draft)
                        dismiss()
                    }
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(L.doneLabel(lang)) {
                    focusedField = nil
                    quranDismissKeyboard()
                }
                .fontWeight(.semibold)
            }
        }
        .onAppear {
            if !isExisting && draft.quotedVerses.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
                    focusedField = .title
                }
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
