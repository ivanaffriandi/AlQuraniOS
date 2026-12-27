import Foundation
import CoreText
import UIKit

// MARK: - Pre-Indexed Offline Quran Repository (114 Surahs, 6,236 Ayahs, 7 Official Languages, 604 Pages, 30 Juz)

private struct BundledExtraTranslationsArchive: Decodable {
    let version: Int
    let ayahs: [String: [String]]
    let meanings: [String: [String]]
}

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
    let makkiyahSurahs: [Surah]
    let madaniyahSurahs: [Surah]
    let sajdahSurahs: [Surah]
    let surahsByNumber: [Int: Surah]
    let juzSummaries: [QuranJuzInfo]
    let pagesByNumber: [Int: MushafPageData]
}

private final class LazyFallbackSearchCache: @unchecked Sendable {
    private let lock = NSLock()
    private var cachedEntries: [SearchIndexEntry]? = nil

    func entries(for surahs: [Surah]) -> [SearchIndexEntry] {
        lock.lock()
        if let cachedEntries {
            lock.unlock()
            return cachedEntries
        }
        lock.unlock()

        var built: [SearchIndexEntry] = []
        built.reserveCapacity(6236)
        for surah in surahs {
            let normSurah = QuranTextNormalizer.normalizeLatin("\(surah.name) \(surah.meaningEN) \(surah.meaningID)")
            for ayah in surah.ayahs {
                built.append(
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

        lock.lock()
        cachedEntries = built
        lock.unlock()
        return built
    }
}

@MainActor
final class QuranRepository: ObservableObject {
    @Published private(set) var isLoaded: Bool = false
    @Published private(set) var loadError: String? = nil
    @Published private(set) var surahs: [Surah] = []
    @Published private(set) var makkiyahSurahs: [Surah] = []
    @Published private(set) var madaniyahSurahs: [Surah] = []
    @Published private(set) var sajdahSurahs: [Surah] = []
    @Published private(set) var juzSummaries: [QuranJuzInfo] = []

    private var surahsByNumber: [Int: Surah] = [:]
    private var pagesByNumber: [Int: MushafPageData] = [:]
    private let fallbackSearchCache = LazyFallbackSearchCache()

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
            self.makkiyahSurahs = payload.makkiyahSurahs
            self.madaniyahSurahs = payload.madaniyahSurahs
            self.sajdahSurahs = payload.sajdahSurahs
            self.surahsByNumber = payload.surahsByNumber
            self.juzSummaries = payload.juzSummaries
            self.pagesByNumber = payload.pagesByNumber
            self.isLoaded = true
            self.loadError = nil
            QuranSQLiteFTS5Engine.shared.prepareIndexInBackground(surahs: payload.surahs)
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

    // MARK: - Instant Smart Search & Specific Verse Pinpoint Engine (Arabic, EN, ID, Latin, "2:255", "Baqarah 255", "Kahfi 1-10", "Juz 30"!)

    private static func normalizeDigits(_ raw: String) -> String {
        var out = ""
        out.reserveCapacity(raw.count)
        for scalar in raw.unicodeScalars {
            if scalar.value >= 0x0660 && scalar.value <= 0x0669 {
                let d = scalar.value - 0x0660
                out.unicodeScalars.append(UnicodeScalar(0x30 + d)!)
            } else if scalar.value >= 0x06F0 && scalar.value <= 0x06F9 {
                let d = scalar.value - 0x06F0
                out.unicodeScalars.append(UnicodeScalar(0x30 + d)!)
            } else {
                out.unicodeScalars.append(scalar)
            }
        }
        return out
    }

    /// Parses natural references like "2:255", "2 255", "Baqarah 255", "Al Kahfi 1-10", "Yasin:58", "Ayat Kursi", "Juz 30", or "Verse 12".
    func parseSmartJump(_ rawQuery: String, contextSurahNumber: Int? = nil) -> SmartQuranJumpTarget? {
        guard isLoaded else { return nil }
        let digitNorm = Self.normalizeDigits(rawQuery).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !digitNorm.isEmpty else { return nil }

        let lower = QuranTextNormalizer.normalizeLatin(digitNorm)

        // 1. Famous named verses & passages
        if lower == "ayat kursi" || lower == "ayatul kursi" || lower == "ayat al kursi" || lower == "kursi" {
            if let s = surahsByNumber[2], let a = ayah(surah: 2, ayah: 255) {
                return .ayah(surah: s, ayah: a, endAyah: nil, label: "Ayat al-Kursi")
            }
        }
        if lower == "amanarrasul" || lower == "amana rasul" || lower == "amanar rasul" {
            if let s = surahsByNumber[2], let a = ayah(surah: 2, ayah: 285) {
                return .ayah(surah: s, ayah: a, endAyah: 286, label: "Amanar-Rasul")
            }
        }

        // 2. Juz queries ("Juz 30", "Juz Amma", "Juz Tabarak")
        if lower == "juz amma" || lower == "juzamma" {
            if let j = juzSummaries.first(where: { $0.juz == 30 }) { return .juz(j) }
        }
        if lower == "juz tabarak" {
            if let j = juzSummaries.first(where: { $0.juz == 29 }) { return .juz(j) }
        }
        if lower.hasPrefix("juz ") || lower.hasPrefix("juz:") {
            let tail = lower.dropFirst(4).trimmingCharacters(in: .whitespacesAndNewlines)
            if let jNum = Int(tail), (1...30).contains(jNum),
               let j = juzSummaries.first(where: { $0.juz == jNum }) {
                return .juz(j)
            }
        }

        // Strip optional "QS." / "Q.S." / "Surah" / "Surat" prefix for coordinate parsing
        var cleaned = digitNorm
        let lowerTrimmed = cleaned.lowercased()
        for prefix in ["q.s.", "qs.", "q.s ", "qs ", "surah ", "surat ", "quran "] {
            if lowerTrimmed.hasPrefix(prefix) {
                cleaned = String(cleaned.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }

        // 3. Context-relative verse query ("Verse 255", "Ayat 18", "v 10", "#45")
        if let ctxNum = contextSurahNumber, let ctxSurah = surahsByNumber[ctxNum] {
            let ctxLower = cleaned.lowercased()
            for kw in ["ayat ", "verse ", "ayah ", "v.", "v ", "#"] {
                if ctxLower.hasPrefix(kw) {
                    let rest = String(ctxLower.dropFirst(kw.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                    if let range = Self.parseAyahNumberOrRange(rest),
                       range.start >= 1 && range.start <= ctxSurah.ayahCount,
                       let aObj = ayah(surah: ctxSurah.number, ayah: range.start) {
                        let clampedEnd = range.end.map { min(ctxSurah.ayahCount, max(range.start, $0)) }
                        return .ayah(surah: ctxSurah, ayah: aObj, endAyah: clampedEnd, label: nil)
                    }
                }
            }
        }

        // 4. Direct numeric "2:255", "2 255", "2.255", "18:1-10"
        if let numericRef = parseNumericSurahAndAyah(cleaned),
           let s = surahsByNumber[numericRef.surah],
           let a = ayah(surah: s.number, ayah: numericRef.startAyah) {
            let end = numericRef.endAyah.map { min(s.ayahCount, max(numericRef.startAyah, $0)) }
            return .ayah(surah: s, ayah: a, endAyah: end, label: nil)
        }

        // 5. Named Surah + Specific Verse / Range ("Al-Baqarah 255", "Baqarah:255", "Kahfi 1-10", "Yasin 58", "Baqarah ayat 186")
        if let namedRef = parseNamedSurahAndAyah(cleaned),
           let a = ayah(surah: namedRef.surah.number, ayah: namedRef.startAyah) {
            let end = namedRef.endAyah.map { min(namedRef.surah.ayahCount, max(namedRef.startAyah, $0)) }
            return .ayah(surah: namedRef.surah, ayah: a, endAyah: end, label: nil)
        }

        return nil
    }

    private static func parseAyahNumberOrRange(_ text: String) -> (start: Int, end: Int?)? {
        let normalizedDash = text
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let dashParts = normalizedDash.split(separator: "-").map { $0.trimmingCharacters(in: .whitespaces) }
        if dashParts.count == 1, let v = Int(dashParts[0]), v >= 1 {
            return (v, nil)
        }
        if dashParts.count == 2, let s = Int(dashParts[0]), let e = Int(dashParts[1]), s >= 1, e >= s {
            return (s, e)
        }
        return nil
    }

    private func parseNumericSurahAndAyah(_ input: String) -> (surah: Int, startAyah: Int, endAyah: Int?)? {
        let normDash = input
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
        let seps = CharacterSet(charactersIn: ":.,/ ")
        let rawParts = normDash.components(separatedBy: seps).filter { !$0.isEmpty }
        guard rawParts.count == 2,
              let s = Int(rawParts[0]),
              (1...114).contains(s),
              let surah = surahsByNumber[s],
              let range = Self.parseAyahNumberOrRange(rawParts[1]),
              range.start >= 1 && range.start <= surah.ayahCount else {
            return nil
        }
        return (s, range.start, range.end)
    }

    private func parseNamedSurahAndAyah(_ input: String) -> (surah: Surah, startAyah: Int, endAyah: Int?)? {
        let normDash = input
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
            .replacingOccurrences(of: ":", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let tokens = normDash.split(whereSeparator: \.isWhitespace).map(String.init)
        guard tokens.count >= 2 else { return nil }

        // Check if last token is a verse or range ("255" or "1-10"), or last two tokens are "- 10"
        var rangeResult: (start: Int, end: Int?)? = nil
        var prefixTokenCount = tokens.count - 1

        if let r = Self.parseAyahNumberOrRange(tokens[tokens.count - 1]) {
            rangeResult = r
            prefixTokenCount = tokens.count - 1
        } else if tokens.count >= 4 && tokens[tokens.count - 2] == "-",
                  let sNum = Int(tokens[tokens.count - 3]),
                  let eNum = Int(tokens[tokens.count - 1]),
                  eNum >= sNum {
            rangeResult = (sNum, eNum)
            prefixTokenCount = tokens.count - 3
        }

        guard let range = rangeResult, prefixTokenCount >= 1 else { return nil }

        var surahWords = Array(tokens.prefix(prefixTokenCount))
        if let lastWord = surahWords.last?.lowercased(),
           ["ayat", "verse", "ayah", "v", "v.", "no", "no."].contains(lastWord) {
            surahWords.removeLast()
        }
        let surahQuery = surahWords.joined(separator: " ").trimmingCharacters(in: CharacterSet(charactersIn: ":.,- "))
        guard !surahQuery.isEmpty,
              let matched = bestMatchingSurah(for: surahQuery),
              range.start >= 1 && range.start <= matched.ayahCount else {
            return nil
        }
        return (matched, range.start, range.end)
    }

    func bestMatchingSurah(for rawName: String) -> Surah? {
        let trimmed = Self.normalizeDigits(rawName).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let num = Int(trimmed), let s = surahsByNumber[num] { return s }

        let targetFull = QuranTextNormalizer.compactSurahSlug(trimmed, stripArticle: false)
        let targetCore = QuranTextNormalizer.compactSurahSlug(trimmed, stripArticle: true)

        if targetCore == "tabarak" { return surahsByNumber[67] }
        if targetCore == "ikhlas" { return surahsByNumber[112] }

        // 1. Exact slug match on name (with or without Al-/Ar-/At-)
        if !targetCore.isEmpty {
            if let exact = surahs.first(where: {
                QuranTextNormalizer.compactSurahSlug($0.name, stripArticle: false) == targetFull
                    || QuranTextNormalizer.compactSurahSlug($0.name, stripArticle: true) == targetCore
            }) {
                return exact
            }
        }

        // 2. Exact Arabic name or exact translated meaning match
        let normLatin = QuranTextNormalizer.normalizeLatin(trimmed)
        let normArab = QuranTextNormalizer.normalizeArabic(trimmed)
        if let exactMeaning = surahs.first(where: {
            QuranTextNormalizer.normalizeLatin($0.meaningEN) == normLatin
                || QuranTextNormalizer.normalizeLatin($0.meaningID) == normLatin
                || (!normArab.isEmpty && QuranTextNormalizer.normalizeArabic($0.arabicName).contains(normArab))
        }) {
            return exactMeaning
        }

        // 3. Strong prefix match on core slug (>= 3 chars, e.g., "baqar" -> Al-Baqarah, "fatih" -> Al-Fatihah)
        if targetCore.count >= 3 {
            let prefixMatches = surahs.filter {
                let core = QuranTextNormalizer.compactSurahSlug($0.name, stripArticle: true)
                let full = QuranTextNormalizer.compactSurahSlug($0.name, stripArticle: false)
                return core.hasPrefix(targetCore) || full.hasPrefix(targetFull)
            }
            if prefixMatches.count == 1 {
                return prefixMatches[0]
            }
            if let shortest = prefixMatches.min(by: { $0.name.count < $1.name.count }) {
                return shortest
            }
        }

        let general = matchingSurahs(query: trimmed)
        return general.count == 1 ? general[0] : nil
    }

    private func extractScopedSurahAndKeyword(_ trimmed: String) -> (surahNumber: Int, keyword: String)? {
        let words = trimmed.split(whereSeparator: \.isWhitespace).map(String.init)
        guard words.count >= 2 else { return nil }

        // Try 2-word surah prefix first ("Al Baqarah sabar", "Ali Imran doa"), then 1-word ("Baqarah sabar", "Yusuf mimpi")
        for prefixLen in [2, 1] where words.count > prefixLen {
            let prefix = words.prefix(prefixLen).joined(separator: " ")
            let rest = words.dropFirst(prefixLen).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
            guard rest.count >= 2, Int(rest) == nil else { continue }
            let pCore = QuranTextNormalizer.compactSurahSlug(prefix, stripArticle: true)
            let pFull = QuranTextNormalizer.compactSurahSlug(prefix, stripArticle: false)
            guard pCore.count >= 4 else { continue }
            if let exact = surahs.first(where: {
                QuranTextNormalizer.compactSurahSlug($0.name, stripArticle: true) == pCore
                    || QuranTextNormalizer.compactSurahSlug($0.name, stripArticle: false) == pFull
            }) {
                return (exact.number, rest)
            }
        }
        return nil
    }

    private func buildDirectJumpHits(for target: SmartQuranJumpTarget, limit: Int) -> [QuranSearchHit] {
        switch target {
        case .ayah(let s, let startAyah, let endAyah, let customLabel):
            let upper = min(s.ayahCount, endAyah ?? startAyah.number)
            var results: [QuranSearchHit] = []
            for vNum in startAyah.number...upper {
                guard let a = ayah(surah: s.number, ayah: vNum) else { continue }
                results.append(
                    QuranSearchHit(
                        id: "\(s.number):\(a.number)",
                        surahNumber: s.number,
                        surahName: s.name,
                        surahArabic: s.arabicName,
                        ayahNumber: a.number,
                        globalNumber: a.globalNumber,
                        arabic: a.arabic,
                        translationEN: a.translationEN,
                        translationID: a.translationID,
                        transliteration: a.transliteration,
                        page: a.page,
                        juz: a.juz,
                        matchLabel: customLabel ?? "\(s.number):\(a.number)"
                    )
                )
                if results.count >= limit { break }
            }
            return results
        case .juz(let jInfo):
            if let s = surahsByNumber[jInfo.startSurahNumber],
               let a = ayah(surah: jInfo.startSurahNumber, ayah: jInfo.startAyahNumber) {
                return [
                    QuranSearchHit(
                        id: "\(s.number):\(a.number)",
                        surahNumber: s.number,
                        surahName: s.name,
                        surahArabic: s.arabicName,
                        ayahNumber: a.number,
                        globalNumber: a.globalNumber,
                        arabic: a.arabic,
                        translationEN: a.translationEN,
                        translationID: a.translationID,
                        transliteration: a.transliteration,
                        page: a.page,
                        juz: a.juz,
                        matchLabel: "Juz \(jInfo.juz)"
                    )
                ]
            }
            return []
        case .surah:
            return []
        }
    }

    func searchAsync(
        query rawQuery: String,
        language: AppLanguage,
        limit: Int = 80,
        contextSurahNumber: Int? = nil
    ) async -> [QuranSearchHit] {
        let trimmed = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, isLoaded else { return [] }

        if let smartTarget = parseSmartJump(trimmed, contextSurahNumber: contextSurahNumber) {
            let directHits = buildDirectJumpHits(for: smartTarget, limit: limit)
            if !directHits.isEmpty { return directHits }
        }

        let scoped = extractScopedSurahAndKeyword(trimmed)
        let surahsSnapshot = self.surahs
        let surahsMapSnapshot = self.surahsByNumber
        let fallbackCache = self.fallbackSearchCache
        return await Task.detached(priority: .userInitiated) {
            if let scoped {
                let inSurah = Self.executeHybridSearch(
                    trimmed: scoped.keyword,
                    surahs: surahsSnapshot,
                    surahsByNumber: surahsMapSnapshot,
                    fallbackCache: fallbackCache,
                    language: language,
                    limit: limit,
                    restrictSurahNumber: scoped.surahNumber
                )
                if !inSurah.isEmpty { return inSurah }
            }
            return Self.executeHybridSearch(
                trimmed: trimmed,
                surahs: surahsSnapshot,
                surahsByNumber: surahsMapSnapshot,
                fallbackCache: fallbackCache,
                language: language,
                limit: limit
            )
        }.value
    }

    func search(
        query rawQuery: String,
        language: AppLanguage,
        limit: Int = 80,
        contextSurahNumber: Int? = nil
    ) -> [QuranSearchHit] {
        let trimmed = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, isLoaded else { return [] }

        if let smartTarget = parseSmartJump(trimmed, contextSurahNumber: contextSurahNumber) {
            let directHits = buildDirectJumpHits(for: smartTarget, limit: limit)
            if !directHits.isEmpty { return directHits }
        }

        if let scoped = extractScopedSurahAndKeyword(trimmed) {
            let inSurah = Self.executeHybridSearch(
                trimmed: scoped.keyword,
                surahs: surahs,
                surahsByNumber: surahsByNumber,
                fallbackCache: fallbackSearchCache,
                language: language,
                limit: limit,
                restrictSurahNumber: scoped.surahNumber
            )
            if !inSurah.isEmpty { return inSurah }
        }
        return Self.executeHybridSearch(
            trimmed: trimmed,
            surahs: surahs,
            surahsByNumber: surahsByNumber,
            fallbackCache: fallbackSearchCache,
            language: language,
            limit: limit
        )
    }

    nonisolated private static func executeHybridSearch(
        trimmed: String,
        surahs: [Surah],
        surahsByNumber: [Int: Surah],
        fallbackCache: LazyFallbackSearchCache,
        language: AppLanguage,
        limit: Int,
        restrictSurahNumber: Int? = nil
    ) -> [QuranSearchHit] {
        let isArabicQuery = trimmed.unicodeScalars.contains { $0.value >= 0x0600 && $0.value <= 0x06FF }

        // Primary Tier: Sub-millisecond C-API SQLite3 FTS5 Inverted Index with BM25 ranking
        if let ftsHits = QuranSQLiteFTS5Engine.shared.search(
            trimmedQuery: trimmed,
            isArabicQuery: isArabicQuery,
            language: language,
            limit: limit,
            restrictSurahNumber: restrictSurahNumber
        ), !ftsHits.isEmpty {
            var resolved: [QuranSearchHit] = []
            resolved.reserveCapacity(ftsHits.count)
            for hit in ftsHits {
                guard let s = surahsByNumber[hit.surahNumber],
                      hit.ayahNumber >= 1,
                      hit.ayahNumber <= s.ayahs.count else { continue }
                let a = s.ayahs[hit.ayahNumber - 1]
                let label: String
                switch hit.kind {
                case .arabic: label = L.matchArabic(language)
                case .translation: label = L.matchTranslation(language)
                case .transliteration: label = L.matchTranslit(language)
                case .surah: label = L.matchSurah(language)
                }
                resolved.append(
                    QuranSearchHit(
                        id: "\(s.number):\(a.number)",
                        surahNumber: s.number,
                        surahName: s.name,
                        surahArabic: s.arabicName,
                        ayahNumber: a.number,
                        globalNumber: a.globalNumber,
                        arabic: a.arabic,
                        translationEN: a.translationEN,
                        translationID: a.translationID,
                        transliteration: a.transliteration,
                        page: a.page,
                        juz: a.juz,
                        matchLabel: label
                    )
                )
            }
            if !resolved.isEmpty {
                return resolved
            }
        }

        // Secondary Tier: Multilingual CJK / Infix Substring Fallback
        let entries = fallbackCache.entries(for: surahs)
        return executeSearch(
            trimmed: trimmed,
            entries: entries,
            language: language,
            limit: limit,
            restrictSurahNumber: restrictSurahNumber
        )
    }

    nonisolated private static func executeSearch(
        trimmed: String,
        entries: [SearchIndexEntry],
        language: AppLanguage,
        limit: Int,
        restrictSurahNumber: Int? = nil
    ) -> [QuranSearchHit] {
        let isArabicQuery = trimmed.unicodeScalars.contains { $0.value >= 0x0600 && $0.value <= 0x06FF }
        let normArab = isArabicQuery ? QuranTextNormalizer.normalizeArabic(trimmed) : ""
        let normLatin = QuranTextNormalizer.normalizeLatin(trimmed)
        let tokens = normLatin.split(whereSeparator: \.isWhitespace).map(String.init).filter { $0.count >= 2 }

        var exactHits: [QuranSearchHit] = []
        var tokenAndHits: [QuranSearchHit] = []
        exactHits.reserveCapacity(min(limit, 32))

        for entry in entries {
            if let restrictSurahNumber, entry.surahNumber != restrictSurahNumber {
                continue
            }

            var reason: String? = nil
            var isExactPhrase = true

            if isArabicQuery {
                if !normArab.isEmpty && entry.normalizedArabic.contains(normArab) {
                    reason = L.matchArabic(language)
                }
            } else {
                let activeText: String = {
                    switch language {
                    case .english: return entry.normalizedEN
                    case .indonesian: return entry.normalizedID
                    case .dutch, .french, .german, .chinese, .japanese:
                        let raw = QuranMultilingualCorpus.ayahTranslation(globalNumber: entry.ayah.globalNumber, language: language) ?? ""
                        return QuranTextNormalizer.normalizeLatin(raw)
                    }
                }()
                let fallbackEN = entry.normalizedEN
                let fallbackID = entry.normalizedID
                let localizedMeaning: String = {
                    guard entry.ayah.number == 1 && restrictSurahNumber == nil else { return "" }
                    if let m = QuranMultilingualCorpus.surahMeaning(surahNumber: entry.surahNumber, language: language) {
                        return QuranTextNormalizer.normalizeLatin(m)
                    }
                    return ""
                }()

                if (!normLatin.isEmpty && activeText.contains(normLatin))
                    || fallbackEN.contains(normLatin)
                    || fallbackID.contains(normLatin) {
                    reason = L.matchTranslation(language)
                } else if entry.normalizedTransliteration.contains(normLatin) {
                    reason = L.matchTranslit(language)
                } else if entry.ayah.number == 1 && restrictSurahNumber == nil
                            && (entry.normalizedSurah.contains(normLatin) || (!localizedMeaning.isEmpty && localizedMeaning.contains(normLatin))) {
                    reason = L.matchSurah(language)
                } else if tokens.count >= 2 {
                    if tokens.allSatisfy({ activeText.contains($0) })
                        || tokens.allSatisfy({ fallbackEN.contains($0) })
                        || tokens.allSatisfy({ fallbackID.contains($0) }) {
                        reason = L.matchTranslation(language)
                        isExactPhrase = false
                    } else if tokens.allSatisfy({ entry.normalizedTransliteration.contains($0) }) {
                        reason = L.matchTranslit(language)
                        isExactPhrase = false
                    }
                }
            }

            if let reason {
                let hit = QuranSearchHit(
                    id: "\(entry.surahNumber):\(entry.ayah.number)",
                    surahNumber: entry.surahNumber,
                    surahName: entry.surahName,
                    surahArabic: entry.surahArabic,
                    ayahNumber: entry.ayah.number,
                    globalNumber: entry.ayah.globalNumber,
                    arabic: entry.ayah.arabic,
                    translationEN: entry.ayah.translationEN,
                    translationID: entry.ayah.translationID,
                    transliteration: entry.ayah.transliteration,
                    page: entry.ayah.page,
                    juz: entry.ayah.juz,
                    matchLabel: reason
                )
                if isExactPhrase {
                    exactHits.append(hit)
                    if exactHits.count >= limit { break }
                } else if exactHits.count + tokenAndHits.count < limit * 2 {
                    tokenAndHits.append(hit)
                }
            }
        }

        if exactHits.count >= limit {
            return exactHits
        }
        let remaining = limit - exactHits.count
        return exactHits + tokenAndHits.prefix(remaining)
    }

    func matchingSurahs(query rawQuery: String) -> [Surah] {
        let trimmed = Self.normalizeDigits(rawQuery).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        // If user typed a named surah + verse ("Baqarah 255", "Kahfi 10"), still surface that Surah cleanly!
        if let named = parseNamedSurahAndAyah(trimmed) {
            return [named.surah]
        }

        var cleaned = trimmed
        let low = cleaned.lowercased()
        for p in ["q.s.", "qs.", "q.s ", "qs ", "surah ", "surat "] where low.hasPrefix(p) {
            cleaned = String(cleaned.dropFirst(p.count)).trimmingCharacters(in: .whitespacesAndNewlines)
            break
        }

        let norm = QuranTextNormalizer.normalizeLatin(cleaned)
        let slugFull = QuranTextNormalizer.compactSurahSlug(cleaned, stripArticle: false)
        let slugCore = QuranTextNormalizer.compactSurahSlug(cleaned, stripArticle: true)
        let num = Int(cleaned)
        let normArab = QuranTextNormalizer.normalizeArabic(cleaned)

        return surahs.filter { s in
            if let num, s.number == num { return true }
            if slugCore == "tabarak" && s.number == 67 { return true }
            let nName = QuranTextNormalizer.normalizeLatin(s.name)
            let nEN = QuranTextNormalizer.normalizeLatin(s.meaningEN)
            let nID = QuranTextNormalizer.normalizeLatin(s.meaningID)
            if nName.contains(norm) || nEN.contains(norm) || nID.contains(norm) { return true }
            for extraLang in [AppLanguage.dutch, .french, .german, .chinese, .japanese] {
                if let m = QuranMultilingualCorpus.surahMeaning(surahNumber: s.number, language: extraLang),
                   QuranTextNormalizer.normalizeLatin(m).contains(norm) {
                    return true
                }
            }
            if !slugCore.isEmpty && slugCore.count >= 2 {
                let sFull = QuranTextNormalizer.compactSurahSlug(s.name, stripArticle: false)
                let sCore = QuranTextNormalizer.compactSurahSlug(s.name, stripArticle: true)
                if sFull.contains(slugFull) || sCore.contains(slugCore) { return true }
            }
            if !normArab.isEmpty && QuranTextNormalizer.normalizeArabic(s.arabicName).contains(normArab) {
                return true
            }
            return s.arabicName.contains(cleaned)
        }
    }

    private static func registerBundledFonts() {
        let fontNames = ["AmiriQuran-Regular", "ScheherazadeNew-Regular"]
        for name in fontNames {
            if UIFont(name: name, size: 16) != nil {
                continue
            }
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
        // Primary Engine: Memory-Mapped Binary Mushaf Pack (`quran.qpack` via `mmap`, 0 JSON decode overhead)
        // Fallback Engine: `quran.json` if `quran.qpack` is absent
        let allSurahs: [Surah]
        if let binarySurahs = QuranBinaryPackReader.loadBundledSurahs(), binarySurahs.count == 114 {
            allSurahs = binarySurahs
        } else {
            let candidates: [URL?] = [
                Bundle.main.url(forResource: "quran", withExtension: "json"),
                Bundle.main.url(forResource: "quran", withExtension: "json", subdirectory: "Data")
            ]
            guard let url = candidates.compactMap({ $0 }).first else {
                throw NSError(domain: "QuranRepository", code: 404, userInfo: [NSLocalizedDescriptionKey: "quran.qpack / quran.json missing"])
            }
            let data = try Data(contentsOf: url, options: .mappedIfSafe)
            let db = try JSONDecoder().decode(QuranDatabase.self, from: data)
            allSurahs = db.surahs
        }

        var surahStartOffsets: [Int: Int] = Dictionary(minimumCapacity: 114)
        for s in allSurahs {
            if let firstGlobal = s.ayahs.first?.globalNumber {
                surahStartOffsets[s.number] = firstGlobal
            }
        }

        // Load compressed offline multilingual corpus (NL, FR, DE, ZH, JA · 6,236 ayahs + 114 meanings each)
        let i18nCandidates: [URL?] = [
            Bundle.main.url(forResource: "quran_i18n", withExtension: "zlib"),
            Bundle.main.url(forResource: "quran_i18n", withExtension: "zlib", subdirectory: "Data")
        ]
        if let i18nURL = i18nCandidates.compactMap({ $0 }).first,
           let compData = try? Data(contentsOf: i18nURL, options: .mappedIfSafe),
           let rawData = try? (compData as NSData).decompressed(using: .zlib) as Data,
           let archive = try? JSONDecoder().decode(BundledExtraTranslationsArchive.self, from: rawData) {
            var ayahsMap: [AppLanguage: [String]] = [:]
            var meaningsMap: [AppLanguage: [String]] = [:]
            for lang in [AppLanguage.dutch, .french, .german, .chinese, .japanese] {
                if let list = archive.ayahs[lang.rawValue], list.count == 6236 {
                    ayahsMap[lang] = list
                }
                if let mList = archive.meanings[lang.rawValue], mList.count == 114 {
                    meaningsMap[lang] = mList
                }
            }
            QuranMultilingualCorpus.install(
                ayahs: ayahsMap,
                meanings: meaningsMap,
                surahOffsets: surahStartOffsets
            )
        }

        var surahsByNum: [Int: Surah] = Dictionary(minimumCapacity: 114)
        var juzFirst: [Int: (Surah, Ayah)] = [:]
        var juzCounts: [Int: Int] = [:]
        var pageBuckets: [Int: [(Surah, Ayah)]] = Dictionary(minimumCapacity: 604)

        for surah in allSurahs {
            surahsByNum[surah.number] = surah

            for ayah in surah.ayahs {
                if juzFirst[ayah.juz] == nil {
                    juzFirst[ayah.juz] = (surah, ayah)
                }
                juzCounts[ayah.juz, default: 0] += 1
                pageBuckets[ayah.page, default: []].append((surah, ayah))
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
            surahs: allSurahs,
            makkiyahSurahs: allSurahs.filter(\.isMakkiyah),
            madaniyahSurahs: allSurahs.filter { !$0.isMakkiyah },
            sajdahSurahs: allSurahs.filter(\.hasSajda),
            surahsByNumber: surahsByNum,
            juzSummaries: juzSummaries,
            pagesByNumber: pagesByNum
        )
    }
}
