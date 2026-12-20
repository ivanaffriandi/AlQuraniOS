import Foundation
import CoreText

// MARK: - Pre-Indexed Offline Quran Repository (114 Surahs, 6,236 Ayahs, EN+ID, 604 Pages, 30 Juz)

private struct SearchIndexEntry: Sendable {
    let surahNumber: Int
    let surahName: String
    let surahArabic: String
    let normalizedSurah: String
    let ayah: Ayah
    let normalizedArabic: String
    let normalizedEN: String
    let normalizedID: String
    let normalizedTransliteration: String
}

private struct LoadedQuranPayload: Sendable {
    let surahs: [Surah]
    let surahsByNumber: [Int: Surah]
    let juzSummaries: [QuranJuzInfo]
    let pagesByNumber: [Int: MushafPageData]
    let searchEntries: [SearchIndexEntry]
}

@MainActor
final class QuranRepository: ObservableObject {
    @Published private(set) var isLoaded: Bool = false
    @Published private(set) var loadError: String? = nil
    @Published private(set) var surahs: [Surah] = []
    @Published private(set) var juzSummaries: [QuranJuzInfo] = []

    private var surahsByNumber: [Int: Surah] = [:]
    private var pagesByNumber: [Int: MushafPageData] = [:]
    private var searchEntries: [SearchIndexEntry] = []

    static let bismillahArabic = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
    static let popularShortcuts: [(label: String, surah: Int, ayah: Int)] = [
        ("Ayat al-Kursi", 2, 255),
        ("Al-Kahf", 18, 1),
        ("Ya-Sin", 36, 1),
        ("Ar-Rahman", 55, 1),
        ("Al-Waqi'ah", 56, 1),
        ("Al-Mulk", 67, 1)
    ]

    init() {
        Self.registerBundledFonts()
    }

    func loadIfNeeded() async {
        if isLoaded { return }
        do {
            let payload = try await Task.detached(priority: .userInitiated) {
                try Self.loadAndIndex()
            }.value

            self.surahs = payload.surahs
            self.surahsByNumber = payload.surahsByNumber
            self.juzSummaries = payload.juzSummaries
            self.pagesByNumber = payload.pagesByNumber
            self.searchEntries = payload.searchEntries
            self.isLoaded = true
            self.loadError = nil
        } catch {
            self.loadError = "Unable to load Quran data."
        }
    }

    func surah(_ number: Int) -> Surah? {
        surahsByNumber[number]
    }

    func ayah(surah number: Int, ayah ayahNumber: Int) -> Ayah? {
        guard let s = surahsByNumber[number], ayahNumber >= 1, ayahNumber <= s.ayahs.count else {
            return nil
        }
        return s.ayahs[ayahNumber - 1]
    }

    func pageData(_ page: Int) -> MushafPageData? {
        pagesByNumber[page]
    }

    func nextSurah(after surahNumber: Int) -> Surah? {
        surahsByNumber[surahNumber + 1]
    }

    func previousSurah(before surahNumber: Int) -> Surah? {
        surahsByNumber[surahNumber - 1]
    }

    // MARK: - Instant Full-Text Search (Arabic, EN, ID, Latin, 2:255 — Background Offloaded!)

    func searchAsync(query rawQuery: String, language: AppLanguage, limit: Int = 80) async -> [QuranSearchHit] {
        let trimmed = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, isLoaded else { return [] }

        if let direct = parseDirectAyahReference(trimmed),
           let s = surahsByNumber[direct.surah],
           let a = ayah(surah: direct.surah, ayah: direct.ayah) {
            return [
                QuranSearchHit(
                    id: "\(s.number):\(a.number)",
                    surahNumber: s.number,
                    surahName: s.name,
                    surahArabic: s.arabicName,
                    ayahNumber: a.number,
                    arabic: a.arabic,
                    translationEN: a.translationEN,
                    translationID: a.translationID,
                    transliteration: a.transliteration,
                    page: a.page,
                    juz: a.juz,
                    matchLabel: "\(s.number):\(a.number)"
                )
            ]
        }

        let entriesSnapshot = self.searchEntries
        return await Task.detached(priority: .userInitiated) {
            Self.executeSearch(trimmed: trimmed, entries: entriesSnapshot, language: language, limit: limit)
        }.value
    }

    func search(query rawQuery: String, language: AppLanguage, limit: Int = 80) -> [QuranSearchHit] {
        let trimmed = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, isLoaded else { return [] }

        if let direct = parseDirectAyahReference(trimmed),
           let s = surahsByNumber[direct.surah],
           let a = ayah(surah: direct.surah, ayah: direct.ayah) {
            return [
                QuranSearchHit(
                    id: "\(s.number):\(a.number)",
                    surahNumber: s.number,
                    surahName: s.name,
                    surahArabic: s.arabicName,
                    ayahNumber: a.number,
                    arabic: a.arabic,
                    translationEN: a.translationEN,
                    translationID: a.translationID,
                    transliteration: a.transliteration,
                    page: a.page,
                    juz: a.juz,
                    matchLabel: "\(s.number):\(a.number)"
                )
            ]
        }
        return Self.executeSearch(trimmed: trimmed, entries: searchEntries, language: language, limit: limit)
    }

    nonisolated private static func executeSearch(
        trimmed: String,
        entries: [SearchIndexEntry],
        language: AppLanguage,
        limit: Int
    ) -> [QuranSearchHit] {
        let isArabicQuery = trimmed.unicodeScalars.contains { $0.value >= 0x0600 && $0.value <= 0x06FF }
        let normArab = isArabicQuery ? QuranTextNormalizer.normalizeArabic(trimmed) : ""
        let normLatin = QuranTextNormalizer.normalizeLatin(trimmed)

        var hits: [QuranSearchHit] = []
        hits.reserveCapacity(min(limit, 32))

        for entry in entries {
            var reason: String? = nil
            if isArabicQuery {
                if !normArab.isEmpty && entry.normalizedArabic.contains(normArab) {
                    reason = L.matchArabic(language)
                }
            } else {
                let primaryMatch = language == .english ? entry.normalizedEN : entry.normalizedID
                let secondaryMatch = language == .english ? entry.normalizedID : entry.normalizedEN
                if primaryMatch.contains(normLatin) || secondaryMatch.contains(normLatin) {
                    reason = L.matchTranslation(language)
                } else if entry.normalizedTransliteration.contains(normLatin) {
                    reason = L.matchTranslit(language)
                } else if entry.ayah.number == 1 && entry.normalizedSurah.contains(normLatin) {
                    reason = L.matchSurah(language)
                }
            }

            if let reason {
                hits.append(
                    QuranSearchHit(
                        id: "\(entry.surahNumber):\(entry.ayah.number)",
                        surahNumber: entry.surahNumber,
                        surahName: entry.surahName,
                        surahArabic: entry.surahArabic,
                        ayahNumber: entry.ayah.number,
                        arabic: entry.ayah.arabic,
                        translationEN: entry.ayah.translationEN,
                        translationID: entry.ayah.translationID,
                        transliteration: entry.ayah.transliteration,
                        page: entry.ayah.page,
                        juz: entry.ayah.juz,
                        matchLabel: reason
                    )
                )
                if hits.count >= limit { break }
            }
        }
        return hits
    }

    func matchingSurahs(query rawQuery: String) -> [Surah] {
        let trimmed = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let norm = QuranTextNormalizer.normalizeLatin(trimmed)
        let num = Int(trimmed)
        return surahs.filter { s in
            if let num, s.number == num { return true }
            let nName = QuranTextNormalizer.normalizeLatin(s.name)
            let nEN = QuranTextNormalizer.normalizeLatin(s.meaningEN)
            let nID = QuranTextNormalizer.normalizeLatin(s.meaningID)
            return nName.contains(norm) || nEN.contains(norm) || nID.contains(norm) || s.arabicName.contains(trimmed)
        }
    }

    private func parseDirectAyahReference(_ input: String) -> (surah: Int, ayah: Int)? {
        let separators = CharacterSet(charactersIn: ":.,/ ")
        let parts = input.components(separatedBy: separators).filter { !$0.isEmpty }
        guard parts.count == 2,
              let s = Int(parts[0]),
              let a = Int(parts[1]),
              s >= 1 && s <= 114,
              let surah = surahsByNumber[s],
              a >= 1 && a <= surah.ayahCount else {
            return nil
        }
        return (s, a)
    }

    private static func registerBundledFonts() {
        let fontNames = ["AmiriQuran-Regular", "ScheherazadeNew-Regular"]
        for name in fontNames {
            let candidates: [URL?] = [
                Bundle.main.url(forResource: name, withExtension: "ttf"),
                Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts")
            ]
            if let url = candidates.compactMap({ $0 }).first {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }

    nonisolated private static func loadAndIndex() throws -> LoadedQuranPayload {
        let candidates: [URL?] = [
            Bundle.main.url(forResource: "quran", withExtension: "json"),
            Bundle.main.url(forResource: "quran", withExtension: "json", subdirectory: "Data")
        ]
        guard let url = candidates.compactMap({ $0 }).first else {
            throw NSError(domain: "QuranRepository", code: 404, userInfo: [NSLocalizedDescriptionKey: "quran.json missing"])
        }

        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        let db = try JSONDecoder().decode(QuranDatabase.self, from: data)

        var surahsByNum: [Int: Surah] = Dictionary(minimumCapacity: 114)
        var juzFirst: [Int: (Surah, Ayah)] = [:]
        var juzCounts: [Int: Int] = [:]
        var pageBuckets: [Int: [(Surah, Ayah)]] = Dictionary(minimumCapacity: 604)
        var entries: [SearchIndexEntry] = []
        entries.reserveCapacity(6236)

        for surah in db.surahs {
            surahsByNum[surah.number] = surah
            let normSurah = QuranTextNormalizer.normalizeLatin("\(surah.name) \(surah.meaningEN) \(surah.meaningID)")

            for ayah in surah.ayahs {
                if juzFirst[ayah.juz] == nil {
                    juzFirst[ayah.juz] = (surah, ayah)
                }
                juzCounts[ayah.juz, default: 0] += 1
                pageBuckets[ayah.page, default: []].append((surah, ayah))

                entries.append(
                    SearchIndexEntry(
                        surahNumber: surah.number,
                        surahName: surah.name,
                        surahArabic: surah.arabicName,
                        normalizedSurah: normSurah,
                        ayah: ayah,
                        normalizedArabic: QuranTextNormalizer.normalizeArabic(ayah.arabic),
                        normalizedEN: QuranTextNormalizer.normalizeLatin(ayah.translationEN),
                        normalizedID: QuranTextNormalizer.normalizeLatin(ayah.translationID),
                        normalizedTransliteration: QuranTextNormalizer.normalizeLatin(ayah.transliteration)
                    )
                )
            }
        }

        var juzSummaries: [QuranJuzInfo] = []
        juzSummaries.reserveCapacity(30)
        for j in 1...30 {
            if let (s, a) = juzFirst[j] {
                juzSummaries.append(
                    QuranJuzInfo(
                        juz: j,
                        startSurahNumber: s.number,
                        startSurahName: s.name,
                        startSurahArabic: s.arabicName,
                        startAyahNumber: a.number,
                        startPage: a.page,
                        previewArabic: String(a.arabic.prefix(38)),
                        totalAyahs: juzCounts[j] ?? 0
                    )
                )
            }
        }

        var pagesByNum: [Int: MushafPageData] = Dictionary(minimumCapacity: 604)
        for p in 1...604 {
            guard let pairs = pageBuckets[p], !pairs.isEmpty else { continue }
            var segments: [MushafPageSegment] = []
            var currentSurah: Surah? = nil
            var buffer: [Ayah] = []

            func flush() {
                guard let cs = currentSurah, !buffer.isEmpty else { return }
                let startsSurah = (buffer.first?.number == 1)
                segments.append(
                    MushafPageSegment(
                        id: "\(p)-\(cs.number)",
                        surahNumber: cs.number,
                        surahName: cs.name,
                        surahArabic: cs.arabicName,
                        startsSurah: startsSurah,
                        showBismillah: startsSurah && cs.showHeaderBismillah,
                        ayahs: buffer
                    )
                )
                buffer.removeAll()
            }

            for (s, a) in pairs {
                if currentSurah?.number != s.number {
                    flush()
                    currentSurah = s
                }
                buffer.append(a)
            }
            flush()

            let first = pairs[0]
            pagesByNum[p] = MushafPageData(
                page: p,
                juz: first.1.juz,
                hizb: max(1, (first.1.hizbQuarter + 3) / 4),
                primarySurahName: first.0.name,
                primarySurahArabic: first.0.arabicName,
                segments: segments
            )
        }

        return LoadedQuranPayload(
            surahs: db.surahs,
            surahsByNumber: surahsByNum,
            juzSummaries: juzSummaries,
            pagesByNumber: pagesByNum,
            searchEntries: entries
        )
    }
}
