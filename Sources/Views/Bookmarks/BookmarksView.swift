import SwiftUI

struct BookmarksView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Namespace private var filterNamespace

    private enum BookmarkFilter: String, CaseIterable, Identifiable {
        case all
        case highlights
        case notes
        case recent

        var id: String { rawValue }

        func title(for lang: AppLanguage) -> String {
            switch self {
            case .all: return L.filterAll(lang)
            case .highlights: return L.filterHighlights(lang)
            case .notes: return L.filterNotes(lang)
            case .recent: return L.filterRecent(lang)
            }
        }
    }

    @State private var filter: BookmarkFilter = .all
    @State private var editTarget: AyahActionTarget? = nil

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var filteredEntries: [QuranBookmark] {
        switch filter {
        case .all:
            return store.bookmarks.filter(\.hasAnyContent)
        case .highlights:
            return store.bookmarks.filter(\.hasHighlight)
        case .notes:
            return store.bookmarks.filter(\.hasNote)
        case .recent:
            return []
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        ZStack {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text(L.savedTitle(lang))
                            .font(.system(size: 24, weight: .semibold))
                            .tracking(-0.45)
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text("\(store.bookmarks.count)")
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .padding(.horizontal, 11)
                            .frame(height: 28)
                            .background(t.insetSurface, in: Capsule())
                    }

                    QuranSegmentedPillTrack {
                        ForEach(BookmarkFilter.allCases) { item in
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) { filter = item }
                            } label: {
                                Text(item.title(for: lang))
                                    .font(.system(size: 12.5, weight: filter == item ? .semibold : .medium))
                                    .foregroundStyle(filter == item ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 33)
                                    .modifier(ActiveGlassPillModifier(isActive: filter == item, id: "bmFilter", namespace: filterNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if (filter == .recent || filter == .all) && !store.recentPositions.isEmpty {
                        recentSection
                    }

                    if filter != .recent {
                        bookmarksSection
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, audio.hasActiveTrack ? 104 : 28)
                .frame(maxWidth: .infinity, alignment: .leading)
                .containerRelativeFrame(.horizontal)
            }
            .quranStatusBarScrollBlur()
        }
        .quranDrawer(item: $editTarget) { item in
            AyahActionSheet(target: item)
                .environmentObject(store)
                .environmentObject(audio)
                .environmentObject(tafsir)
        }
    }

    private var recentSection: some View {
        let t = theme.tokens
        let lang = store.language
        return VStack(alignment: .leading, spacing: 9) {
            Text(L.recentHistory(lang))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

            QuranScrollablePillTrack(bleedLeading: 18, bleedTrailing: 18) {
                HStack(spacing: 10) {
                    ForEach(store.recentPositions) { pos in
                        let s = repository.surah(pos.surahNumber)
                        Button {
                            QuranHaptics.light()
                            store.openSurah(pos.surahNumber, ayah: pos.ayahNumber, page: pos.page)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(s?.arabicName ?? "")
                                    .font(store.arabicFontChoice.swiftUIFont(size: 20))
                                    .foregroundStyle(t.accent)
                                    .environment(\.layoutDirection, .rightToLeft)
                                Text(s?.name ?? "Surah \(pos.surahNumber)")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                Text("\(L.verse(lang)) \(pos.ayahNumber) · \(L.pageShort(lang)) \(pos.page)")
                                    .font(.system(size: 10.5).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .frame(minWidth: 132, alignment: .leading)
                            .quranEditorialSurface(cornerRadius: 16)
                        }
                        .quranElasticCardPress()
                    }
                }
            }
        }
    }

    private var bookmarksSection: some View {
        let t = theme.tokens
        let lang = store.language
        let heading: String = {
            switch filter {
            case .highlights: return L.highlightedVerses(lang)
            case .notes: return L.reflectionNotes(lang)
            default: return L.savedVerses(lang)
            }
        }()

        return VStack(alignment: .leading, spacing: 10) {
            Text(heading)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

            if filteredEntries.isEmpty {
                let emptyGlyph: QuranGlyph = filter == .notes ? .notePen : (filter == .highlights ? .sparklesStar : .bookmarkRibbon)
                let emptyTitle: String = {
                    switch filter {
                    case .notes: return L.emptyNotes(lang)
                    case .highlights: return L.emptyHighlights(lang)
                    default: return L.emptyMarks(lang)
                    }
                }()
                VStack(spacing: 10) {
                    QuranRoundedIcon(glyph: emptyGlyph, size: 24, weight: .regular)
                        .foregroundStyle(t.secondaryInk.opacity(0.6))
                    Text(emptyTitle)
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
                    ForEach(filteredEntries) { bm in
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
                                    editTarget = AyahActionTarget(surah: s, ayah: a, initialTab: .note)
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
                    lineSpacing: 11,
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
