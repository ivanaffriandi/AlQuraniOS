import SwiftUI

struct QuranSearchView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme

    @State private var query: String = ""
    @State private var matchingSurahs: [Surah] = []
    @State private var ayahHits: [QuranSearchHit] = []
    @State private var searchTask: Task<Void, Never>? = nil
    @FocusState private var isFocused: Bool

    private let topicSuggestions: [String] = ["sabar", "syukur", "doa", "ampunan", "rezeki", "cahaya"]

    var body: some View {
        let t = theme.tokens
        ZStack {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    headerBar
                    searchField

                    if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        quickShortcutsSection
                        topicSuggestionsSection
                    } else {
                        resultsSection
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, audio.hasActiveTrack ? 96 : 24)
                .frame(maxWidth: .infinity, alignment: .leading)
                .containerRelativeFrame(.horizontal)
            }
            .scrollDismissesKeyboard(.interactively)
            .quranStatusBarScrollBlur()
        }
        .onChange(of: query) { _, next in
            runDebouncedSearch(next)
        }
    }

    private var headerBar: some View {
        HStack {
            Text("cari")
                .font(.system(size: 22, weight: .semibold))
                .tracking(-0.4)
                .foregroundStyle(theme.tokens.primaryInk)
            Spacer()
            Text("6.236 ayat offline")
                .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                .foregroundStyle(theme.tokens.secondaryInk)
                .padding(.horizontal, 11)
                .frame(height: 28)
                .background(theme.tokens.insetSurface, in: Capsule())
        }
    }

    private var searchField: some View {
        let t = theme.tokens
        return HStack(spacing: 10) {
            QuranRoundedIcon(glyph: .searchLens, size: 15, strokeWidth: 1.8)
                .foregroundStyle(t.secondaryInk)

            TextField("surah, terjemahan, arab, atau 2:255…", text: $query)
                .font(.system(size: 14))
                .foregroundStyle(t.primaryInk)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($isFocused)

            if !query.isEmpty {
                Button {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.dropletPop) {
                        query = ""
                        matchingSurahs = []
                        ayahHits = []
                    }
                } label: {
                    QuranRoundedIcon(glyph: .closeCross, size: 12, strokeWidth: 1.9)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 30, height: 30)
                        .contentShape(Circle())
                }
                .quranLiquidPress()
                .transition(QuranTransition.microPop)
            }
        }
        .padding(.horizontal, 15)
        .frame(height: 46)
        .quranEditorialSurface(cornerRadius: 999)
    }

    private var quickShortcutsSection: some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 10) {
            Text("sering dibaca")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

            let items = QuranRepository.popularShortcuts.map { QuickShortcutItem(label: $0.label, surah: $0.surah, ayah: $0.ayah) }
            QuranUniformGrid(items: items, columns: 2, columnSpacing: 10, rowSpacing: 10) { item in
                Button {
                    QuranHaptics.light()
                    let p = repository.ayah(surah: item.surah, ayah: item.ayah)?.page
                    store.openSurah(item.surah, ayah: item.ayah, page: p)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.label)
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                            Text("\(item.surah):\(item.ayah)")
                                .font(.system(size: 11).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 12)
                            .foregroundStyle(t.secondaryInk)
                    }
                    .padding(14)
                    .quranEditorialSurface(cornerRadius: 16)
                }
                .quranElasticCardPress()
            }
        }
    }

    private var topicSuggestionsSection: some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 10) {
            Text("cari berdasarkan tema")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

            QuranScrollablePillTrack(bleedLeading: 18, bleedTrailing: 18) {
                HStack(spacing: 8) {
                    ForEach(topicSuggestions, id: \.self) { word in
                        QuranMicroPill(title: word, glyph: .searchLens) {
                            QuranHaptics.selection()
                            query = word
                        }
                    }
                }
            }
        }
    }

    private var resultsSection: some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 14) {
            if !matchingSurahs.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("surah (\(matchingSurahs.count))")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 2)

                    ForEach(matchingSurahs.prefix(6)) { s in
                        Button {
                            QuranHaptics.light()
                            store.openSurah(s.number)
                        } label: {
                            HStack(spacing: 12) {
                                QuranRubElHizbBadge(number: s.number, size: 34)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.name)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)
                                    Text(s.shortMetaLine)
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

            if !ayahHits.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("ayat (\(ayahHits.count)\(ayahHits.count == 80 ? "+" : ""))")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 2)

                    LazyVStack(spacing: 9) {
                        ForEach(ayahHits) { hit in
                            Button {
                                QuranHaptics.light()
                                store.openSurah(hit.surahNumber, ayah: hit.ayahNumber, page: hit.page)
                            } label: {
                                VStack(alignment: .leading, spacing: 10) {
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

                                    Text(hit.arabic)
                                        .font(store.arabicFontChoice.swiftUIFont(size: 22))
                                        .foregroundStyle(t.primaryInk)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.trailing)
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                        .environment(\.layoutDirection, .rightToLeft)

                                    Text(hit.translation)
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(t.secondaryInk)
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

            if matchingSurahs.isEmpty && ayahHits.isEmpty {
                VStack(spacing: 8) {
                    QuranRoundedIcon(glyph: .searchLens, size: 24, strokeWidth: 1.5)
                        .foregroundStyle(t.secondaryInk.opacity(0.6))
                    Text("tidak ada hasil untuk “\(query)”")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                    Text("coba kata kunci lain, teks arab, atau format 2:255.")
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 42)
                .quranEditorialSurface(cornerRadius: 18)
            }
        }
    }

    private func runDebouncedSearch(_ raw: String) {
        searchTask?.cancel()
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            matchingSurahs = []
            ayahHits = []
            return
        }
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 140_000_000)
            guard !Task.isCancelled else { return }
            let surahs = repository.matchingSurahs(query: trimmed)
            let hits = repository.search(query: trimmed, limit: 80)
            matchingSurahs = surahs
            ayahHits = hits
        }
    }
}

private struct QuickShortcutItem: Identifiable {
    let label: String
    let surah: Int
    let ayah: Int
    var id: String { "\(surah):\(ayah)" }
}
