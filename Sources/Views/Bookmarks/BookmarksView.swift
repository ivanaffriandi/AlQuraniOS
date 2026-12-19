import SwiftUI
import UIKit
import PhotosUI

// MARK: - Native iOS 26 / 27 Notes & Journal Workspace (Rich Block Editor + Highlights Tab)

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
        case highlights
        case recent

        var id: String { rawValue }

        func title(for lang: AppLanguage) -> String {
            switch self {
            case .journal: return L.filterJournal(lang)
            case .highlights: return L.filterAll(lang)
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
                        case .highlights:
                            highlightsSection(tokens: t, lang: lang)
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
                draft.blocks = [
                    .quote(id: UUID(), verse: quoted),
                    .text(id: UUID(), plainText: "", rtfBase64: nil)
                ]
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

    // MARK: Journal Notes List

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
        let thumbImage = note.photoFileNames.first.flatMap { JournalPhotoStorage.loadImage(named: $0) }

        return VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .top, spacing: 11) {
                VStack(alignment: .leading, spacing: 6) {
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

                        Spacer(minLength: 4)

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
                }

                if let thumbImage {
                    Image(uiImage: thumbImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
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

    // MARK: Highlights & Bookmarked Verses Tab

    private func highlightsSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let entries = filteredBookmarks
        let highlighted = entries.filter(\.hasHighlight)
        let bookmarkedOnly = entries.filter { !$0.hasHighlight }

        return VStack(alignment: .leading, spacing: 12) {
            if entries.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "highlighter")
                        .font(.system(size: 24, weight: .regular))
                        .foregroundStyle(t.secondaryInk.opacity(0.62))
                    Text(L.emptyHighlights(lang))
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                    Text(L.emptyBookmarksHint(lang))
                        .font(.system(size: 12.5))
                        .foregroundStyle(t.secondaryInk)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 44)
                .quranEditorialSurface(cornerRadius: 18)
            } else {
                if !highlighted.isEmpty {
                    LazyVStack(spacing: 10) {
                        ForEach(highlighted) { bm in
                            bookmarkCardItem(bm, lang: lang)
                        }
                    }
                }

                if !bookmarkedOnly.isEmpty {
                    if !highlighted.isEmpty {
                        Text(L.bookmarkedSectionLabel(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)
                            .padding(.top, 4)
                    }

                    LazyVStack(spacing: 10) {
                        ForEach(bookmarkedOnly) { bm in
                            bookmarkCardItem(bm, lang: lang)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func bookmarkCardItem(_ bm: QuranBookmark, lang: AppLanguage) -> some View {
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

// MARK: - Rich Text Commands & RTF Persistence Codec

private enum RichFormatCommand {
    case bold
    case italic
    case underline
    case strikethrough
    case heading
    case bullet
    case checklist
    case highlight
    case alignLeft
    case alignCenter
    case alignRight
}

private enum RichTextCodec {
    static let bodyFontSize: CGFloat = 16.5
    static let headingFontSize: CGFloat = 22.0

    static func decode(plainText: String, rtfBase64: String?, inkColor: UIColor) -> NSAttributedString {
        if let b64 = rtfBase64,
           let data = Data(base64Encoded: b64),
           let parsed = try? NSMutableAttributedString(
               data: data,
               options: [.documentType: NSAttributedString.DocumentType.rtf],
               documentAttributes: nil
           ) {
            normalizeInk(parsed, to: inkColor)
            return parsed
        }
        let para = NSMutableParagraphStyle()
        para.lineSpacing = 5.0
        return NSAttributedString(
            string: plainText,
            attributes: [
                .font: UIFont.systemFont(ofSize: bodyFontSize, weight: .regular),
                .foregroundColor: inkColor,
                .paragraphStyle: para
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

    /// Maps neutral grayscale foreground colors written by RTF back to the active theme ink
    /// so notes stay crystal clear in both Light and Dark mode.
    static func normalizeInk(_ attr: NSMutableAttributedString, to inkColor: UIColor) {
        let full = NSRange(location: 0, length: attr.length)
        guard full.length > 0 else { return }
        attr.enumerateAttribute(.foregroundColor, in: full, options: []) { value, range, _ in
            guard let existing = value as? UIColor else {
                attr.addAttribute(.foregroundColor, value: inkColor, range: range)
                return
            }
            var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            if existing.getHue(&h, saturation: &s, brightness: &b, alpha: &a), s < 0.14 {
                attr.addAttribute(.foregroundColor, value: inkColor, range: range)
            }
        }
    }

    static func defaultTypingAttributes(inkColor: UIColor) -> [NSAttributedString.Key: Any] {
        let para = NSMutableParagraphStyle()
        para.lineSpacing = 5.0
        return [
            .font: UIFont.systemFont(ofSize: bodyFontSize, weight: .regular),
            .foregroundColor: inkColor,
            .paragraphStyle: para
        ]
    }
}

@MainActor
private final class RichEditorCoordinator: ObservableObject {
    weak var activeTextView: UITextView?
    var activeBlockID: UUID?
    var activeCursorLocation: Int = 0
    @Published var isKeyboardActive: Bool = false

    var currentInkColor: UIColor = .label
    var currentAccentColor: UIColor = .systemBlue

    func dismissKeyboard() {
        activeTextView?.resignFirstResponder()
        quranDismissKeyboard()
        isKeyboardActive = false
    }

    func focusTextView(_ tv: UITextView) {
        tv.becomeFirstResponder()
    }

    func apply(_ command: RichFormatCommand) {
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
        case .checklist:
            toggleChecklistPrefix(on: tv, storage: storage, range: range)
        case .alignLeft:
            setAlignment(.left, on: tv, storage: storage, range: range)
        case .alignCenter:
            setAlignment(.center, on: tv, storage: storage, range: range)
        case .alignRight:
            setAlignment(.right, on: tv, storage: storage, range: range)
        }

        tv.delegate?.textViewDidChange?(tv)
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
        let tint = currentAccentColor.withAlphaComponent(0.26)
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
        let lineRange = nsStr.paragraphRange(for: range)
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
        let paraRange = nsStr.paragraphRange(for: range)
        let lineText = nsStr.substring(with: paraRange)
        storage.beginEditing()
        if lineText.hasPrefix(prefix) {
            storage.replaceCharacters(in: NSRange(location: paraRange.location, length: (prefix as NSString).length), with: "")
            let nextLoc = max(0, range.location - (prefix as NSString).length)
            tv.selectedRange = NSRange(location: nextLoc, length: 0)
        } else {
            let insert = NSAttributedString(string: prefix, attributes: RichTextCodec.defaultTypingAttributes(inkColor: currentInkColor))
            storage.insert(insert, at: paraRange.location)
            tv.selectedRange = NSRange(location: range.location + (prefix as NSString).length, length: 0)
        }
        storage.endEditing()
    }

    private func toggleChecklistPrefix(on tv: UITextView, storage: NSTextStorage, range: NSRange) {
        let nsStr = storage.string as NSString
        let paraRange = nsStr.paragraphRange(for: range)
        let lineText = nsStr.substring(with: paraRange)
        let unchecked = "☐ "
        let checked = "☑ "
        storage.beginEditing()
        if lineText.hasPrefix(unchecked) {
            storage.replaceCharacters(in: NSRange(location: paraRange.location, length: (unchecked as NSString).length), with: checked)
        } else if lineText.hasPrefix(checked) {
            storage.replaceCharacters(in: NSRange(location: paraRange.location, length: (checked as NSString).length), with: "")
            let nextLoc = max(0, range.location - (checked as NSString).length)
            tv.selectedRange = NSRange(location: nextLoc, length: 0)
        } else {
            let insert = NSAttributedString(string: unchecked, attributes: RichTextCodec.defaultTypingAttributes(inkColor: currentInkColor))
            storage.insert(insert, at: paraRange.location)
            tv.selectedRange = NSRange(location: range.location + (unchecked as NSString).length, length: 0)
        }
        storage.endEditing()
    }

    private func setAlignment(_ alignment: NSTextAlignment, on tv: UITextView, storage: NSTextStorage, range: NSRange) {
        let nsStr = storage.string as NSString
        let paraRange = nsStr.paragraphRange(for: range)
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 5.0
        style.alignment = alignment
        if paraRange.length > 0 {
            storage.beginEditing()
            storage.addAttribute(.paragraphStyle, value: style, range: paraRange)
            storage.endEditing()
        }
        var attrs = tv.typingAttributes
        attrs[.paragraphStyle] = style
        tv.typingAttributes = attrs
    }

    /// Splits the currently active text block at the user's cursor (if inside the middle of text)
    /// and returns `(before, after)` serialized text pairs so Quotes/Photos land right below where they typed!
    func splitActiveTextForInsertion() -> (beforePlain: String, beforeRTF: String?, afterPlain: String, afterRTF: String?)? {
        guard let tv = activeTextView else { return nil }
        let full = tv.attributedText ?? NSAttributedString()
        guard full.length > 0 else {
            return ("", nil, "", nil)
        }
        let clamped = min(max(0, activeCursorLocation), full.length)
        // If near the end of text, keep entire block before the inserted quote/photo
        if clamped >= full.length - 1 {
            return (full.string, RichTextCodec.encodeRTF(full), "", nil)
        }
        // Find end of the current paragraph so we insert cleanly BELOW the line where the user last typed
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
    @ObservedObject var coordinator: RichEditorCoordinator
    let onChange: (String, String?) -> Void

    func makeCoordinator() -> Delegate {
        Delegate(parent: self)
    }

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.isScrollEnabled = false
        tv.backgroundColor = .clear
        tv.textContainerInset = UIEdgeInsets(top: 4, left: 0, bottom: 4, right: 0)
        tv.textContainer.lineFragmentPadding = 0
        tv.allowsEditingTextAttributes = true
        tv.tintColor = accentColor
        tv.attributedText = RichTextCodec.decode(plainText: plainText, rtfBase64: rtfBase64, inkColor: inkColor)
        tv.typingAttributes = RichTextCodec.defaultTypingAttributes(inkColor: inkColor)
        tv.delegate = context.coordinator
        tv.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let placeholderLabel = UILabel()
        placeholderLabel.text = placeholder
        placeholderLabel.font = UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize, weight: .regular)
        placeholderLabel.textColor = inkColor.withAlphaComponent(0.38)
        placeholderLabel.numberOfLines = 0
        placeholderLabel.tag = 9901
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        tv.addSubview(placeholderLabel)
        NSLayoutConstraint.activate([
            placeholderLabel.topAnchor.constraint(equalTo: tv.topAnchor, constant: 4),
            placeholderLabel.leadingAnchor.constraint(equalTo: tv.leadingAnchor),
            placeholderLabel.trailingAnchor.constraint(equalTo: tv.trailingAnchor)
        ])
        placeholderLabel.isHidden = !plainText.isEmpty

        return tv
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        context.coordinator.parent = self
        uiView.tintColor = accentColor
        if let ph = uiView.viewWithTag(9901) as? UILabel {
            ph.text = placeholder
            ph.textColor = inkColor.withAlphaComponent(0.38)
            ph.isHidden = !uiView.text.isEmpty
        }

        // Only replace attributedText when external data changed (never fight active typing!)
        if context.coordinator.lastSyncedID != blockID || (!uiView.isFirstResponder && context.coordinator.lastPlainText != plainText) {
            context.coordinator.lastSyncedID = blockID
            context.coordinator.lastPlainText = plainText
            uiView.attributedText = RichTextCodec.decode(plainText: plainText, rtfBase64: rtfBase64, inkColor: inkColor)
            uiView.typingAttributes = RichTextCodec.defaultTypingAttributes(inkColor: inkColor)
        }
        if coordinator.activeBlockID == blockID {
            coordinator.activeTextView = uiView
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        let targetWidth = max(120, proposal.width ?? UIScreen.main.bounds.width - 44)
        let fitting = uiView.sizeThatFits(CGSize(width: targetWidth, height: .greatestFiniteMagnitude))
        return CGSize(width: targetWidth, height: max(42, ceil(fitting.height)))
    }

    final class Delegate: NSObject, UITextViewDelegate {
        var parent: RichNoteTextView
        var lastSyncedID: UUID?
        var lastPlainText: String = ""

        init(parent: RichNoteTextView) {
            self.parent = parent
            self.lastSyncedID = parent.blockID
            self.lastPlainText = parent.plainText
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            parent.coordinator.activeTextView = textView
            parent.coordinator.activeBlockID = parent.blockID
            parent.coordinator.activeCursorLocation = textView.selectedRange.location
            parent.coordinator.isKeyboardActive = true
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
            }
        }

        func textViewDidChange(_ textView: UITextView) {
            if let ph = textView.viewWithTag(9901) as? UILabel {
                ph.isHidden = !textView.text.isEmpty
            }
            let currentPlain = textView.text ?? ""
            lastPlainText = currentPlain
            let encoded = RichTextCodec.encodeRTF(textView.attributedText ?? NSAttributedString())
            parent.onChange(currentPlain, encoded)
        }
    }
}

// MARK: - Full-Screen Native iOS 26 / 27 Block-Based Apple Notes Editor

private struct NativeJournalEditorView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    let initialNote: QuranJournalNote

    @State private var draft: QuranJournalNote
    @StateObject private var richCoordinator = RichEditorCoordinator()
    @State private var showVersePicker: Bool = false
    @State private var showFormatBar: Bool = false
    @State private var pickedPhotoItems: [PhotosPickerItem] = []
    @State private var fullscreenPhoto: FullscreenPhotoItem? = nil
    @State private var didSaveExplicitly: Bool = false
    @State private var didDelete: Bool = false
    @FocusState private var isTitleFocused: Bool

    init(initialNote: QuranJournalNote) {
        self.initialNote = initialNote
        var seeded = initialNote
        if seeded.blocks.isEmpty {
            seeded.blocks = QuranJournalNote.buildInitialBlocks(body: seeded.body, quotes: seeded.quotedVerses)
        }
        _draft = State(initialValue: seeded)
    }

    private var isExisting: Bool {
        store.journalNotes.contains(where: { $0.id == initialNote.id })
    }

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var hasUnsavedMeaningfulContent: Bool {
        var check = draft
        check.syncDerivedFields()
        return check.isMeaningful && check != initialNote
    }

    private var totalWordCount: Int {
        draft.blocks.reduce(0) { sum, block in
            if case .text(_, let t, _) = block {
                return sum + t.split(whereSeparator: \.isWhitespace).count
            }
            return sum
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let accent = draft.tint != .none ? draft.tint.swatchColor : t.accent

        ZStack(alignment: .top) {
            QuranLiquidCanvas(readingFocus: true)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    // Metadata row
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

                        if totalWordCount > 0 {
                            Text("\(totalWordCount) \(lang == .english ? "words" : "kata")")
                                .font(.system(size: 11.5).monospacedDigit())
                                .foregroundStyle(t.secondaryInk.opacity(0.65))
                        }
                    }

                    // Borderless Large Title
                    TextField(L.noteTitlePlaceholder(lang), text: $draft.title, axis: .vertical)
                        .font(.system(size: 27, weight: .bold))
                        .tracking(-0.5)
                        .foregroundStyle(t.primaryInk)
                        .focused($isTitleFocused)
                        .submitLabel(.next)

                    // Inline Active Tags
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

                    // Ordered Document Blocks (Rich Text + Inline Compact Quotes + Gallery Photos)
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(draft.blocks) { block in
                            blockRowView(block, accent: accent, tokens: t, lang: lang)
                        }
                    }
                    .padding(.top, 2)

                    // Tap area below blocks to keep writing easily
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .frame(height: 180)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if let last = draft.blocks.last, case .text(let lid, _, _) = last {
                                richCoordinator.activeBlockID = lid
                                if let tv = richCoordinator.activeTextView {
                                    richCoordinator.focusTextView(tv)
                                }
                            } else {
                                let newID = UUID()
                                draft.blocks.append(.text(id: newID, plainText: "", rtfBase64: nil))
                                richCoordinator.activeBlockID = newID
                            }
                        }
                }
                .padding(.horizontal, 22)
                .padding(.top, 64)
                .padding(.bottom, 120)
                .frame(maxWidth: .infinity, alignment: .leading)
                .containerRelativeFrame(.horizontal)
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

                editorBottomToolbar(accent: accent, tokens: t, lang: lang)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 10)
            }
            .animation(QuranLiquidSpring.morph, value: showFormatBar)
        }
        .onAppear {
            richCoordinator.currentInkColor = UIColor(t.primaryInk)
            richCoordinator.currentAccentColor = UIColor(accent)
            if richCoordinator.activeBlockID == nil {
                richCoordinator.activeBlockID = draft.blocks.last(where: \.isText)?.id ?? draft.blocks.first(where: \.isText)?.id
            }
            if !isExisting && draft.quotedVerses.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                    isTitleFocused = true
                }
            }
        }
        .onChange(of: pickedPhotoItems) { _, items in
            guard !items.isEmpty else { return }
            let batch = items
            pickedPhotoItems = []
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
                                    insertBlockAtCursor(.photo(id: UUID(), fileName: savedName))
                                }
                            }
                        }
                    }
                }
                QuranHaptics.success()
            }
        }
        .onDisappear {
            if !didDelete && !didSaveExplicitly && hasUnsavedMeaningfulContent {
                var clean = draft
                clean.syncDerivedFields()
                store.saveJournalNote(clean)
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
        .fullScreenCover(item: $fullscreenPhoto) { item in
            FullscreenPhotoPreview(fileName: item.fileName)
        }
    }

    @ViewBuilder
    private func blockRowView(_ block: JournalContentBlock, accent: Color, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        switch block {
        case .text(let id, let plain, let rtf):
            RichNoteTextView(
                blockID: id,
                plainText: plain,
                rtfBase64: rtf,
                placeholder: isFirstTextBlock(id) ? L.noteBodyPlaceholder(lang) : "",
                inkColor: UIColor(t.primaryInk),
                accentColor: UIColor(accent),
                coordinator: richCoordinator
            ) { newPlain, newRTF in
                updateTextBlock(id: id, plainText: newPlain, rtfBase64: newRTF)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

        case .quote(let id, let quote):
            compactEmbeddedQuoteBlock(blockID: id, quote: quote, accent: accent, tokens: t, lang: lang)

        case .photo(let id, let fileName):
            embeddedPhotoBlock(blockID: id, fileName: fileName, tokens: t)
        }
    }

    private func isFirstTextBlock(_ id: UUID) -> Bool {
        draft.blocks.first(where: \.isText)?.id == id
    }

    private func updateTextBlock(id: UUID, plainText: String, rtfBase64: String?) {
        guard let idx = draft.blocks.firstIndex(where: { $0.id == id }) else { return }
        draft.blocks[idx] = .text(id: id, plainText: plainText, rtfBase64: rtfBase64)
        draft.syncDerivedFields()
    }

    /// Inserts a Quote or Photo block directly BELOW where the user last typed (splitting the active text block if mid-note!)
    private func insertBlockAtCursor(_ newBlock: JournalContentBlock) {
        let targetID = richCoordinator.activeBlockID ?? draft.blocks.last(where: \.isText)?.id
        guard let targetID, let idx = draft.blocks.firstIndex(where: { $0.id == targetID }) else {
            draft.blocks.append(newBlock)
            draft.blocks.append(.text(id: UUID(), plainText: "", rtfBase64: nil))
            draft.syncDerivedFields()
            return
        }

        if let split = richCoordinator.splitActiveTextForInsertion(),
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
        draft.syncDerivedFields()
    }

    private func removeBlock(id: UUID) {
        if let block = draft.blocks.first(where: { $0.id == id }),
           case .photo(_, let fileName) = block {
            // Delay file deletion until save? Only delete immediately if it wasn't persisted yet.
            let wasSaved = initialNote.photoFileNames.contains(fileName)
            if !wasSaved {
                JournalPhotoStorage.delete(named: fileName)
            }
        }
        draft.blocks.removeAll { $0.id == id }
        if !draft.blocks.contains(where: \.isText) {
            draft.blocks.append(.text(id: UUID(), plainText: "", rtfBase64: nil))
        }
        draft.syncDerivedFields()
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
                        isTitleFocused = false
                        richCoordinator.dismissKeyboard()
                        var shareNote = draft
                        shareNote.syncDerivedFields()
                        if let img = QuranShareCardRenderer.renderNoteImage(
                            note: shareNote,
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
                        isTitleFocused = false
                        richCoordinator.dismissKeyboard()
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

            if isTitleFocused || richCoordinator.isKeyboardActive || draft.isMeaningful {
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

    private func richFormattingStrip(accent: Color, tokens t: QuranThemeTokens) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                formatButton("B", weight: .bold, tokens: t) { richCoordinator.apply(.bold) }
                formatButton("I", italic: true, tokens: t) { richCoordinator.apply(.italic) }
                formatButton("U", underline: true, tokens: t) { richCoordinator.apply(.underline) }
                formatButton("S", strike: true, tokens: t) { richCoordinator.apply(.strikethrough) }

                Divider().frame(height: 18).overlay(t.hairline).padding(.horizontal, 2)

                formatIconButton("textformat.size.larger", tokens: t) { richCoordinator.apply(.heading) }
                formatIconButton("list.bullet", tokens: t) { richCoordinator.apply(.bullet) }
                formatIconButton("checklist", tokens: t) { richCoordinator.apply(.checklist) }
                formatIconButton("highlighter", tint: accent, tokens: t) { richCoordinator.apply(.highlight) }

                Divider().frame(height: 18).overlay(t.hairline).padding(.horizontal, 2)

                formatIconButton("text.alignleft", tokens: t) { richCoordinator.apply(.alignLeft) }
                formatIconButton("text.aligncenter", tokens: t) { richCoordinator.apply(.alignCenter) }
                formatIconButton("text.alignright", tokens: t) { richCoordinator.apply(.alignRight) }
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
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 14, weight: weight))
                .italic(italic)
                .underline(underline)
                .strikethrough(strike)
                .foregroundStyle(t.primaryInk)
                .frame(width: 32, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func formatIconButton(
        _ systemName: String,
        tint: Color? = nil,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(tint ?? t.primaryInk)
                .frame(width: 32, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func editorBottomToolbar(accent: Color, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 1) {
                // Aa Formatting Toggle
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        showFormatBar.toggle()
                    }
                } label: {
                    Text("Aa")
                        .font(.system(size: 14, weight: showFormatBar ? .bold : .semibold))
                        .foregroundStyle(showFormatBar ? accent : t.primaryInk)
                        .frame(width: 40, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L.formatLabel(lang))

                Divider().frame(height: 18).overlay(t.hairline)

                // Compact Quote Insertion (below active cursor!)
                Button {
                    QuranHaptics.selection()
                    isTitleFocused = false
                    richCoordinator.dismissKeyboard()
                    showVersePicker = true
                } label: {
                    HStack(spacing: 4.5) {
                        Image(systemName: "book.closed")
                            .font(.system(size: 13.5, weight: .medium))
                        Text(L.quoteVerseLabel(lang))
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                    .foregroundStyle(t.primaryInk)
                    .padding(.horizontal, 11)
                    .frame(height: 42)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().frame(height: 18).overlay(t.hairline)

                // Gallery Photo Picker
                PhotosPicker(selection: $pickedPhotoItems, maxSelectionCount: 5, matching: .images) {
                    Image(systemName: "photo")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 38, height: 42)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(L.addPhotoLabel(lang))

                Divider().frame(height: 18).overlay(t.hairline)

                // Note Color Tint Menu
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
                        .frame(width: 16, height: 16)
                        .overlay(Circle().strokeBorder(t.strongHairline, lineWidth: 0.7))
                        .frame(width: 36, height: 42)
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
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(draft.tags.isEmpty ? t.primaryInk : accent)
                        .frame(width: 36, height: 42)
                        .contentShape(Rectangle())
                }
            }
            .padding(.horizontal, 3)
            .quranGlassCapsule(interactive: true)

            Spacer()

            if isTitleFocused || richCoordinator.isKeyboardActive {
                Button {
                    QuranHaptics.light()
                    isTitleFocused = false
                    richCoordinator.dismissKeyboard()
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
        }
        .animation(QuranLiquidSpring.morph, value: isTitleFocused || richCoordinator.isKeyboardActive)
    }

    private func compactEmbeddedQuoteBlock(
        blockID: UUID,
        quote: QuotedVerse,
        accent: Color,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Button {
                    QuranHaptics.light()
                    store.openSurah(quote.surahNumber, ayah: quote.ayahNumber, page: quote.page)
                } label: {
                    HStack(spacing: 5) {
                        Text("QS. \(quote.surahName) · \(quote.surahNumber):\(quote.ayahNumber)")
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
                font: store.arabicFontChoice.swiftUIFont(size: 17.5),
                color: t.primaryInk,
                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 5),
                lineLimit: 2
            )

            Text("“\(quote.translation(for: lang))”")
                .font(.system(size: 11.5))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(2)
                .lineSpacing(2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(accent.opacity(isDarkResolved ? 0.13 : 0.075), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2)
                .fill(accent)
                .frame(width: 2.5)
                .padding(.vertical, 8)
                .padding(.leading, 1)
        }
    }

    private func embeddedPhotoBlock(blockID: UUID, fileName: String, tokens t: QuranThemeTokens) -> some View {
        let image = JournalPhotoStorage.loadImage(named: fileName)
        return ZStack(alignment: .topTrailing) {
            if let image {
                Button {
                    QuranHaptics.light()
                    fullscreenPhoto = FullscreenPhotoItem(fileName: fileName)
                } label: {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(maxHeight: 240)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(t.hairline, lineWidth: 0.75)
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
                .frame(height: 80)
                .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            Button {
                QuranHaptics.light()
                withAnimation(QuranLiquidSpring.morph) {
                    removeBlock(id: blockID)
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 26, height: 26)
                    .background(Color.black.opacity(0.55), in: Circle())
            }
            .buttonStyle(.plain)
            .padding(9)
        }
    }

    private func saveOrDismissKeyboard() {
        isTitleFocused = false
        richCoordinator.dismissKeyboard()
        var clean = draft
        clean.syncDerivedFields()
        if clean.isMeaningful {
            didSaveExplicitly = true
            store.saveJournalNote(clean)
            dismiss()
        } else {
            dismiss()
        }
    }

    private func saveAndClose() {
        isTitleFocused = false
        richCoordinator.dismissKeyboard()
        var clean = draft
        clean.syncDerivedFields()
        if clean.isMeaningful && clean != initialNote {
            didSaveExplicitly = true
            store.saveJournalNote(clean)
        }
        dismiss()
    }
}

private struct FullscreenPhotoPreview: View {
    @Environment(\.dismiss) private var dismiss
    let fileName: String

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            if let img = JournalPhotoStorage.loadImage(named: fileName) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Color.white.opacity(0.18), in: Circle())
            }
            .buttonStyle(.plain)
            .padding(20)
        }
    }
}

// MARK: - Upgraded Verse Quote Picker (Fast Search + Slider, No Wheel!)

private struct VerseQuotePickerSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    let onPick: (QuotedVerse) -> Void

    @State private var query: String = ""
    @State private var selectedSurah: Int = 1
    @State private var selectedAyah: Int = 1

    private var currentSurahObj: Surah? { repository.surah(selectedSurah) }

    private var filteredSurahs: [Surah] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return repository.surahs }
        return repository.surahs.filter {
            String($0.number) == q
                || $0.name.lowercased().contains(q)
                || $0.meaningEN.lowercased().contains(q)
                || $0.meaningID.lowercased().contains(q)
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let maxAyah = max(1, currentSurahObj?.ayahCount ?? 7)

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(title: L.pickVerseTitle(lang), onClose: { dismiss() })
        } content: {
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    QuranRoundedIcon(glyph: .searchLens, size: 13.5, strokeWidth: 1.8)
                        .foregroundStyle(t.secondaryInk)
                    TextField(L.quickJumpHint(lang), text: $query)
                        .font(.system(size: 13.5))
                        .foregroundStyle(t.primaryInk)
                    if !query.isEmpty {
                        Button { query = "" } label: {
                            QuranRoundedIcon(glyph: .closeCross, size: 10, strokeWidth: 2.0)
                                .foregroundStyle(t.secondaryInk)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .frame(height: 38)
                .quranEditorialSurface(cornerRadius: 999)

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 4) {
                        ForEach(filteredSurahs) { s in
                            let selected = (s.number == selectedSurah)
                            Button {
                                QuranHaptics.selection()
                                selectedSurah = s.number
                                selectedAyah = 1
                            } label: {
                                HStack(spacing: 10) {
                                    QuranRubElHizbBadge(number: s.number, size: 28, highlighted: selected)
                                    Text(s.name)
                                        .font(.system(size: 13.5, weight: selected ? .semibold : .medium))
                                        .foregroundStyle(t.primaryInk)
                                    Spacer()
                                    Text(s.arabicName)
                                        .font(store.arabicFontChoice.swiftUIFont(size: 17))
                                        .foregroundStyle(selected ? t.accent : t.primaryInk.opacity(0.8))
                                        .environment(\.layoutDirection, .rightToLeft)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(selected ? t.accent.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(6)
                }
                .frame(height: 175)
                .quranEditorialSurface(cornerRadius: 16)

                if let s = currentSurahObj, let a = repository.ayah(surah: s.number, ayah: selectedAyah) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("\(s.name) · \(L.verse(lang)) \(selectedAyah) / \(maxAyah)")
                                .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.accent)
                            Spacer()
                            Stepper("", value: $selectedAyah, in: 1...maxAyah)
                                .labelsHidden()
                        }

                        if maxAyah > 1 {
                            Slider(
                                value: Binding(
                                    get: { Double(selectedAyah) },
                                    set: { selectedAyah = Int($0.rounded()) }
                                ),
                                in: 1...Double(maxAyah),
                                step: 1
                            )
                            .tint(t.accent)
                        }

                        QuranArabicText(
                            text: a.arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: 18),
                            color: t.primaryInk,
                            lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 6),
                            lineLimit: 2
                        )
                        Text(a.translation(for: lang))
                            .font(.system(size: 11.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(2)
                    }
                    .padding(12)
                    .quranEditorialSurface(cornerRadius: 15)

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
                    .frame(width: 3)
                    .padding(.vertical, 14)
                    .padding(.leading, 1)
            }
        }
    }
}
