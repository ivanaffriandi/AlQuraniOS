import SwiftUI

struct BookmarksView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Namespace private var filterNamespace

    private enum BookmarkFilter: String, CaseIterable, Identifiable {
        case all = "semua"
        case bookmarks = "penanda"
        case notes = "catatan"
        case recent = "terakhir"

        var id: String { rawValue }
    }

    @State private var filter: BookmarkFilter = .all
    @State private var editTarget: AyahActionTarget? = nil

    private var filteredBookmarks: [QuranBookmark] {
        switch filter {
        case .all, .bookmarks:
            return store.bookmarks
        case .notes:
            return store.bookmarks.filter { !$0.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        case .recent:
            return []
        }
    }

    var body: some View {
        let t = theme.tokens
        ZStack {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("simpan")
                            .font(.system(size: 22, weight: .semibold))
                            .tracking(-0.4)
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text("\(store.bookmarks.count) ayat")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .padding(.horizontal, 11)
                            .frame(height: 28)
                            .background(t.insetSurface, in: Capsule())
                    }

                    QuranSegmentedPillTrack {
                        ForEach(BookmarkFilter.allCases) { item in
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    filter = item
                                }
                            } label: {
                                Text(item.rawValue)
                                    .font(.system(size: 12.5, weight: filter == item ? .semibold : .medium))
                                    .foregroundStyle(filter == item ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 33)
                                    .modifier(ActiveGlassPillModifier(isActive: filter == item, id: "bmFilter", namespace: filterNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if filter == .recent || filter == .all {
                        if !store.recentPositions.isEmpty {
                            recentSection
                        }
                    }

                    if filter != .recent {
                        bookmarksSection
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, audio.hasActiveTrack ? 96 : 24)
                .frame(maxWidth: .infinity, alignment: .leading)
                .containerRelativeFrame(.horizontal)
            }
            .quranStatusBarScrollBlur()
        }
        .quranDrawer(item: $editTarget) { item in
            AyahActionSheet(target: item)
                .environmentObject(store)
                .environmentObject(audio)
        }
    }

    private var recentSection: some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 9) {
            Text("riwayat bacaan")
                .font(.system(size: 11.5, weight: .semibold))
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
                                Text("ayat \(pos.ayahNumber) · hal \(pos.page)")
                                    .font(.system(size: 10.5).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .frame(minWidth: 130, alignment: .leading)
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
        return VStack(alignment: .leading, spacing: 10) {
            Text(filter == .notes ? "catatan tadabbur" : "ayat tersimpan")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

            if filteredBookmarks.isEmpty {
                VStack(spacing: 10) {
                    QuranRoundedIcon(glyph: filter == .notes ? .notePen : .bookmarkRibbon, size: 24, strokeWidth: 1.55)
                        .foregroundStyle(t.secondaryInk.opacity(0.6))
                    Text(filter == .notes ? "belum ada catatan tadabbur" : "belum ada ayat yang ditandai")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                    Text("ketuk ayat saat membaca (atau ketuk dua kali) untuk menyimpan penanda dan catatan.")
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
                    ForEach(filteredBookmarks) { bm in
                        if let s = repository.surah(bm.surahNumber),
                           let a = repository.ayah(surah: bm.surahNumber, ayah: bm.ayahNumber) {
                            BookmarkRowCard(
                                surah: s,
                                ayah: a,
                                bookmark: bm,
                                onOpen: {
                                    QuranHaptics.light()
                                    store.openSurah(s.number, ayah: a.number, page: a.page)
                                },
                                onEdit: {
                                    QuranHaptics.selection()
                                    editTarget = AyahActionTarget(surah: s, ayah: a)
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
    let onOpen: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let t = theme.tokens
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    QuranRoundedIcon(glyph: .bookmarkFilled, size: 12)
                        .foregroundStyle(t.accent)
                    Text("\(surah.name) · \(surah.number):\(ayah.number)")
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                    Text("· hal \(ayah.page)")
                        .font(.system(size: 11.5).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture(perform: onOpen)

                Button(action: onEdit) {
                    QuranRoundedIcon(glyph: .notePen, size: 13, strokeWidth: 1.75)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 30, height: 30)
                        .background(t.insetSurface, in: Circle())
                }
                .quranLiquidPress()

                Button(action: onDelete) {
                    QuranRoundedIcon(glyph: .trashBin, size: 13, strokeWidth: 1.75)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 30, height: 30)
                        .background(t.insetSurface, in: Circle())
                }
                .quranLiquidPress()
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(ayah.arabic)
                    .font(store.arabicFontChoice.swiftUIFont(size: 22))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .rightToLeft)

                Text(ayah.translation)
                    .font(.system(size: 12.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if !bookmark.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    HStack(alignment: .top, spacing: 7) {
                        Rectangle()
                            .fill(t.softGold)
                            .frame(width: 2.5)
                            .clipShape(Capsule())
                        Text(bookmark.note)
                            .font(.system(size: 12))
                            .foregroundStyle(t.primaryInk.opacity(0.88))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)
                    .background(t.softGold.opacity(0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onOpen)
        }
        .padding(15)
        .quranEditorialSurface(cornerRadius: 18)
    }
}
