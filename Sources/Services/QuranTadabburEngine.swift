import Foundation
import SwiftUI

// MARK: - Full-Corpus Offline Tadabbur, Thematic Cross-Reference & Mutasyabihat Diff Engine (6,236 Verses)
// Zero network dependency: builds a compact inverted stem + n-gram phrase index from memory-mapped Surahs in ~20ms
// to surface (1) Structured Deep Tadabbur & Mufradat Concordance, (2) Tafsir bil Qur'an Related Verses, and
// (3) Hifz Mutasyabihat Word-Level Diffs + Next-Verse Continuation Guards.

struct MutasyabihatWordToken: Identifiable, Equatable, Sendable {
    let id: Int
    let surfaceArabic: String
    let isSharedWithSource: Bool
}

struct MutasyabihatMatch: Identifiable, Equatable, Sendable {
    enum SimilarityKind: Equatable, Sendable {
        case identicalOpening(wordCount: Int)
        case sharedPhrase(wordCount: Int)
        case highLexicalOverlap(percent: Int)
    }

    let id: String
    let surahNumber: Int
    let surahName: String
    let surahArabic: String
    let ayahNumber: Int
    let juz: Int
    let page: Int
    let kind: SimilarityKind
    let similarityScore: Double
    let arabic: String
    let translation: String
    let diffTokens: [MutasyabihatWordToken]
    let nextVerseContinuationArabic: String?
    let nextVerseNumber: Int?

    func badgeText(for lang: AppLanguage) -> String {
        switch kind {
        case .identicalOpening(let count):
            return L.m(
                lang,
                en: "Same Opening · \(count) words",
                id: "Awal Ayat Sama · \(count) kata",
                nl: "Zelfde begin · \(count) woorden",
                fr: "Même début · \(count) mots",
                de: "Gleicher Anfang · \(count) Wörter",
                zh: "开头相同 · \(count)词",
                ja: "冒頭一致 · \(count)語"
            )
        case .sharedPhrase(let count):
            return L.m(
                lang,
                en: "Twin Phrase · \(count) words",
                id: "Frasa Kembar · \(count) kata",
                nl: "Gelijke frase · \(count) woorden",
                fr: "Expression jumelle · \(count) mots",
                de: "Gleiche Wendung · \(count) Wörter",
                zh: "相同短语 · \(count)词",
                ja: "共通フレーズ · \(count)語"
            )
        case .highLexicalOverlap(let pct):
            return L.m(
                lang,
                en: "\(pct)% Wording Similarity",
                id: "Lafaz \(pct)% Mirip",
                nl: "\(pct)% woordovereenkomst",
                fr: "\(pct)% de proximité verbale",
                de: "\(pct)% Wortähnlichkeit",
                zh: "措辞相似度 \(pct)%",
                ja: "語句一致度 \(pct)%"
            )
        }
    }
}

struct RelatedVerseLink: Identifiable, Equatable, Sendable {
    let id: String
    let surahNumber: Int
    let surahName: String
    let surahArabic: String
    let ayahNumber: Int
    let juz: Int
    let page: Int
    let arabic: String
    let translation: String
    let relationReason: String
    let sharedArabicKeyword: String?
    let isCuratedClassical: Bool
}

struct TadabburKeyLexeme: Identifiable, Equatable, Sendable {
    struct ConcordanceSample: Identifiable, Equatable, Sendable {
        let id: String
        let surahNumber: Int
        let surahName: String
        let ayahNumber: Int
        let page: Int
        let arabicSnippet: String
        let translationSnippet: String
    }

    let id: String
    let surfaceArabic: String
    let transliteration: String
    let meaning: String
    let stemKey: String
    let corpusVerseCount: Int
    let samples: [ConcordanceSample]
}

struct TadabburLens: Identifiable, Equatable, Sendable {
    let id: String
    let iconName: String
    let title: String
    let prompt: String
}

struct TadabburDeepProfile: Equatable, Sendable {
    let discourseBadge: String
    let discourseExplanation: String
    let thematicTags: [String]
    let divineSealTitle: String?
    let divineSealInsight: String?
    let keyLexemes: [TadabburKeyLexeme]
    let lenses: [TadabburLens]
}

struct VerseTadabburSnapshot: Equatable, Sendable {
    let surahNumber: Int
    let ayahNumber: Int
    let profile: TadabburDeepProfile
    let relatedVerses: [RelatedVerseLink]
    let mutasyabihat: [MutasyabihatMatch]
}

// MARK: - Indexed Corpus Data Structures

private struct IndexedCorpusVerse: Sendable {
    let globalIndex: Int // 0..<6236
    let surahNumber: Int
    let ayahNumber: Int
    let surfaceWords: [String]
    let normWords: [String]
    let stems: [String]
    let uniqueStems: Set<String>
    let openingBigram: String?
    let wordTrigrams: [String]
}

private struct CorpusConcordanceIndex: Sendable {
    let verses: [IndexedCorpusVerse]
    let indexByCoordinate: [Int: Int] // ((surah << 10) | ayah) -> globalIndex
    let stemPostings: [String: [Int]]
    let openingBigramPostings: [String: [Int]]
    let trigramPostings: [String: [Int]]
    let representativeSurfaceByStem: [String: String]
}

final class QuranTadabburEngine: @unchecked Sendable {
    static let shared = QuranTadabburEngine()

    private let lock = NSLock()
    private var cachedIndex: CorpusConcordanceIndex? = nil

    private init() {}

    func analyze(
        surah: Surah,
        ayah: Ayah,
        allSurahs: [Surah],
        surahsByNumber: [Int: Surah],
        wbwWords: [QuranWordItem],
        language: AppLanguage
    ) async -> VerseTadabburSnapshot {
        await Task.detached(priority: .userInitiated) {
            let index = self.ensureIndex(surahs: allSurahs)
            return Self.buildSnapshot(
                surah: surah,
                ayah: ayah,
                index: index,
                surahsByNumber: surahsByNumber,
                wbwWords: wbwWords,
                language: language
            )
        }.value
    }

    private func ensureIndex(surahs: [Surah]) -> CorpusConcordanceIndex {
        lock.lock()
        if let existing = cachedIndex {
            lock.unlock()
            return existing
        }
        lock.unlock()

        let built = Self.buildCorpusIndex(surahs: surahs)
        lock.lock()
        if cachedIndex == nil {
            cachedIndex = built
        }
        let resolved = cachedIndex ?? built
        lock.unlock()
        return resolved
    }

    // MARK: - Fast Single-Pass Inverted Index Builder (~20ms for 6,236 Verses)

    private nonisolated static func buildCorpusIndex(surahs: [Surah]) -> CorpusConcordanceIndex {
        var verses: [IndexedCorpusVerse] = []
        verses.reserveCapacity(6236)

        var coordMap: [Int: Int] = Dictionary(minimumCapacity: 6236)
        var stemPostings: [String: [Int]] = [:]
        var openingPostings: [String: [Int]] = [:]
        var trigramPostings: [String: [Int]] = [:]
        var repSurface: [String: String] = [:]

        var gIdx = 0
        for s in surahs {
            for a in s.ayahs {
                let surface = QuranWordByWordService.splitUthmaniWords(a.arabic)
                let norm = surface.map { QuranHifzVoiceService.normalizeSpokenArabic($0) }.filter { !$0.isEmpty }

                var stems: [String] = []
                stems.reserveCapacity(norm.count)
                var uniqueStems = Set<String>()

                for (wIdx, nw) in norm.enumerated() {
                    let stem = extractContentStem(fromNormalized: nw)
                    if !stem.isEmpty && !arabicStopWords.contains(nw) && !arabicStopWords.contains(stem) {
                        stems.append(stem)
                        if uniqueStems.insert(stem).inserted {
                            stemPostings[stem, default: []].append(gIdx)
                            if repSurface[stem] == nil && wIdx < surface.count {
                                repSurface[stem] = surface[wIdx]
                            }
                        }
                    }
                }

                let openBi: String? = norm.count >= 2 ? "\(norm[0]) \(norm[1])" : nil
                if let openBi {
                    openingPostings[openBi, default: []].append(gIdx)
                }

                var trigrams: [String] = []
                if norm.count >= 3 {
                    var seenTri = Set<String>()
                    for i in 0...(norm.count - 3) {
                        let tri = "\(norm[i]) \(norm[i + 1]) \(norm[i + 2])"
                        if seenTri.insert(tri).inserted {
                            trigrams.append(tri)
                            trigramPostings[tri, default: []].append(gIdx)
                        }
                    }
                }

                let coord = (s.number << 10) | a.number
                coordMap[coord] = gIdx
                verses.append(
                    IndexedCorpusVerse(
                        globalIndex: gIdx,
                        surahNumber: s.number,
                        ayahNumber: a.number,
                        surfaceWords: surface,
                        normWords: norm,
                        stems: stems,
                        uniqueStems: uniqueStems,
                        openingBigram: openBi,
                        wordTrigrams: trigrams
                    )
                )
                gIdx += 1
            }
        }

        return CorpusConcordanceIndex(
            verses: verses,
            indexByCoordinate: coordMap,
            stemPostings: stemPostings,
            openingBigramPostings: openingPostings,
            trigramPostings: trigramPostings,
            representativeSurfaceByStem: repSurface
        )
    }

    // MARK: - Snapshot Assembly (Mutasyabihat + Related Verses + Deep Tadabbur)

    private nonisolated static func buildSnapshot(
        surah: Surah,
        ayah: Ayah,
        index: CorpusConcordanceIndex,
        surahsByNumber: [Int: Surah],
        wbwWords: [QuranWordItem],
        language: AppLanguage
    ) -> VerseTadabburSnapshot {
        let coord = (surah.number << 10) | ayah.number
        guard let srcIdx = index.indexByCoordinate[coord],
              srcIdx < index.verses.count else {
            let fallbackProfile = buildDeepProfile(
                surah: surah,
                ayah: ayah,
                srcVerse: nil,
                index: index,
                surahsByNumber: surahsByNumber,
                wbwWords: wbwWords,
                language: language
            )
            return VerseTadabburSnapshot(
                surahNumber: surah.number,
                ayahNumber: ayah.number,
                profile: fallbackProfile,
                relatedVerses: [],
                mutasyabihat: []
            )
        }

        let srcVerse = index.verses[srcIdx]

        // 1. Discover Mutasyabihat (Wording Twin / Near-Twin Verses + Word-Level LCS Diff + Next-Verse Guard)
        let mutasyabihat = findMutasyabihat(
            srcVerse: srcVerse,
            index: index,
            surahsByNumber: surahsByNumber,
            language: language
        )
        let mutasyabihatCoords = Set(mutasyabihat.map { ($0.surahNumber << 10) | $0.ayahNumber })

        // 2. Discover Thematic Cross-References (Curated Tafsir bil Qur'an + IDF Content-Stem Similarity)
        let related = findRelatedVerses(
            surah: surah,
            ayah: ayah,
            srcVerse: srcVerse,
            excludingCoords: mutasyabihatCoords,
            index: index,
            surahsByNumber: surahsByNumber,
            language: language
        )

        // 3. Build Deep Tadabbur Profile (Discourse Form, Themes, Fashilah Divine Seal, Mufradat Concordance, 3 Lenses)
        let profile = buildDeepProfile(
            surah: surah,
            ayah: ayah,
            srcVerse: srcVerse,
            index: index,
            surahsByNumber: surahsByNumber,
            wbwWords: wbwWords,
            language: language
        )

        return VerseTadabburSnapshot(
            surahNumber: surah.number,
            ayahNumber: ayah.number,
            profile: profile,
            relatedVerses: related,
            mutasyabihat: mutasyabihat
        )
    }

    // MARK: - 1. Mutasyabihat Finder & LCS Word-Diff Engine

    private nonisolated static func findMutasyabihat(
        srcVerse: IndexedCorpusVerse,
        index: CorpusConcordanceIndex,
        surahsByNumber: [Int: Surah],
        language: AppLanguage
    ) -> [MutasyabihatMatch] {
        guard srcVerse.normWords.count >= 2 else { return [] }

        var candidateIndices = Set<Int>()
        if let openBi = srcVerse.openingBigram,
           let list = index.openingBigramPostings[openBi],
           list.count <= 90 {
            for idx in list where idx != srcVerse.globalIndex {
                candidateIndices.insert(idx)
            }
        }
        for tri in srcVerse.wordTrigrams {
            if let list = index.trigramPostings[tri], list.count <= 120 {
                for idx in list where idx != srcVerse.globalIndex {
                    candidateIndices.insert(idx)
                }
            }
        }
        // For short 2-3 word verses (e.g. Juz 'Amma), also check shared rare stems
        if srcVerse.normWords.count <= 4 {
            for stem in srcVerse.uniqueStems {
                if let list = index.stemPostings[stem], list.count <= 45 {
                    for idx in list where idx != srcVerse.globalIndex {
                        candidateIndices.insert(idx)
                    }
                }
            }
        }

        struct ScoredCandidate {
            let verse: IndexedCorpusVerse
            let kind: MutasyabihatMatch.SimilarityKind
            let score: Double
        }

        var scored: [ScoredCandidate] = []
        let srcWords = srcVerse.normWords

        for candIdx in candidateIndices {
            let cand = index.verses[candIdx]
            let candWords = cand.normWords
            guard candWords.count >= 2 else { continue }

            // 1. Common opening prefix length
            var prefixLen = 0
            let minCount = min(srcWords.count, candWords.count)
            while prefixLen < minCount && srcWords[prefixLen] == candWords[prefixLen] {
                prefixLen += 1
            }
            // Skip trivial 2-word openings like "يا أيها الذين آمنوا" unless at least 4 words match!
            let startsWithYaAyyuha = srcWords.count >= 3 && srcWords[0].hasPrefix("يايها")
                || (srcWords.count >= 2 && srcWords[0] == "يا" && srcWords[1] == "ايها")
            let minOpeningRequired = startsWithYaAyyuha ? 4 : (srcWords.count <= 4 ? 2 : 3)

            // 2. Longest contiguous common phrase anywhere in the verse
            let contig = longestContiguousPhraseLength(srcWords, candWords)

            // 3. LCS word overlap ratio (Dice coefficient: 2 * LCS / (lenA + lenB))
            let lcsInfo = computeWordLCS(source: srcWords, target: candWords)
            let dice = (2.0 * Double(lcsInfo.lcsLength)) / Double(max(1, srcWords.count + candWords.count))

            let crossSurahBonus: Double = (cand.surahNumber != srcVerse.surahNumber) ? 0.14 : 0.0

            if prefixLen >= minOpeningRequired {
                let s = Double(prefixLen) * 0.28 + dice + crossSurahBonus
                scored.append(ScoredCandidate(verse: cand, kind: .identicalOpening(wordCount: prefixLen), score: s))
            } else if contig >= 3 && !(startsWithYaAyyuha && contig == 3 && candWords.starts(with: srcWords.prefix(3))) {
                let s = Double(contig) * 0.24 + dice + crossSurahBonus
                scored.append(ScoredCandidate(verse: cand, kind: .sharedPhrase(wordCount: contig), score: s))
            } else if dice >= 0.56 && lcsInfo.lcsLength >= 2 {
                let pct = min(99, max(55, Int((dice * 100.0).rounded())))
                let s = dice + crossSurahBonus
                scored.append(ScoredCandidate(verse: cand, kind: .highLexicalOverlap(percent: pct), score: s))
            }
        }

        scored.sort {
            if abs($0.score - $1.score) > 0.001 { return $0.score > $1.score }
            return $0.verse.globalIndex < $1.verse.globalIndex
        }

        var results: [MutasyabihatMatch] = []
        for item in scored.prefix(5) {
            guard let tSurah = surahsByNumber[item.verse.surahNumber],
                  item.verse.ayahNumber >= 1,
                  item.verse.ayahNumber <= tSurah.ayahs.count else { continue }
            let tAyah = tSurah.ayahs[item.verse.ayahNumber - 1]
            let lcs = computeWordLCS(source: srcWords, target: item.verse.normWords)

            let diffTokens: [MutasyabihatWordToken] = item.verse.surfaceWords.enumerated().map { idx, surf in
                MutasyabihatWordToken(
                    id: idx,
                    surfaceArabic: surf,
                    isSharedWithSource: lcs.matchedTargetIndices.contains(idx)
                )
            }

            // Next-verse continuation guard so a Hafiz sees where that Surah goes next!
            var nextPreview: String? = nil
            var nextNum: Int? = nil
            if item.verse.ayahNumber < tSurah.ayahs.count {
                let nextA = tSurah.ayahs[item.verse.ayahNumber]
                let nextWords = QuranWordByWordService.splitUthmaniWords(nextA.arabic)
                if !nextWords.isEmpty {
                    let snippet = nextWords.prefix(6).joined(separator: " ")
                    nextPreview = nextWords.count > 6 ? "\(snippet) …" : snippet
                    nextNum = nextA.number
                }
            }

            results.append(
                MutasyabihatMatch(
                    id: "mut-\(tSurah.number):\(tAyah.number)",
                    surahNumber: tSurah.number,
                    surahName: tSurah.name,
                    surahArabic: tSurah.arabicName,
                    ayahNumber: tAyah.number,
                    juz: tAyah.juz,
                    page: tAyah.page,
                    kind: item.kind,
                    similarityScore: item.score,
                    arabic: tAyah.arabic,
                    translation: tAyah.translation(for: language),
                    diffTokens: diffTokens,
                    nextVerseContinuationArabic: nextPreview,
                    nextVerseNumber: nextNum
                )
            )
        }

        return results
    }

    private nonisolated static func longestContiguousPhraseLength(_ a: [String], _ b: [String]) -> Int {
        guard !a.isEmpty, !b.isEmpty else { return 0 }
        // Bound lengths for O(N*M) speed on long verses like 2:282
        let aslice = a.count > 48 ? Array(a.prefix(48)) : a
        let bslice = b.count > 48 ? Array(b.prefix(48)) : b
        var prev = [Int](repeating: 0, count: bslice.count + 1)
        var curr = [Int](repeating: 0, count: bslice.count + 1)
        var best = 0
        for i in 1...aslice.count {
            for j in 1...bslice.count {
                if aslice[i - 1] == bslice[j - 1] {
                    let v = prev[j - 1] + 1
                    curr[j] = v
                    if v > best { best = v }
                } else {
                    curr[j] = 0
                }
            }
            swap(&prev, &curr)
        }
        return best
    }

    private nonisolated static func computeWordLCS(
        source: [String],
        target: [String]
    ) -> (lcsLength: Int, matchedTargetIndices: Set<Int>) {
        let n = min(source.count, 56)
        let m = min(target.count, 56)
        guard n > 0 && m > 0 else { return (0, []) }

        var dp = Array(repeating: Array(repeating: 0, count: m + 1), count: n + 1)
        for i in 1...n {
            for j in 1...m {
                if source[i - 1] == target[j - 1] {
                    dp[i][j] = dp[i - 1][j - 1] + 1
                } else {
                    dp[i][j] = max(dp[i - 1][j], dp[i][j - 1])
                }
            }
        }

        var matchedTarget = Set<Int>()
        var i = n
        var j = m
        while i > 0 && j > 0 {
            if source[i - 1] == target[j - 1] {
                matchedTarget.insert(j - 1)
                i -= 1
                j -= 1
            } else if dp[i - 1][j] >= dp[i][j - 1] {
                i -= 1
            } else {
                j -= 1
            }
        }

        // For words beyond cap 56 (e.g. 2:282), mark direct set membership
        if target.count > 56 {
            let srcSet = Set(source)
            for k in 56..<target.count where srcSet.contains(target[k]) {
                matchedTarget.insert(k)
            }
        }

        return (dp[n][m], matchedTarget)
    }

    // MARK: - 2. Thematic Cross-References (Curated Tafsir bil Qur'an + IDF Content-Stem Scorer)

    private nonisolated static func findRelatedVerses(
        surah: Surah,
        ayah: Ayah,
        srcVerse: IndexedCorpusVerse,
        excludingCoords: Set<Int>,
        index: CorpusConcordanceIndex,
        surahsByNumber: [Int: Surah],
        language: AppLanguage
    ) -> [RelatedVerseLink] {
        var links: [RelatedVerseLink] = []
        var usedCoords = excludingCoords
        usedCoords.insert((surah.number << 10) | ayah.number)

        // 2A. Curated Scholarly Tafsir bil Qur'an Connections
        let refKey = "\(surah.number):\(ayah.number)"
        if let curatedList = curatedCrossReferences[refKey] {
            for entry in curatedList {
                let cCoord = (entry.surah << 10) | entry.ayah
                guard !usedCoords.contains(cCoord),
                      let tSurah = surahsByNumber[entry.surah],
                      entry.ayah >= 1,
                      entry.ayah <= tSurah.ayahs.count else { continue }
                usedCoords.insert(cCoord)
                let tAyah = tSurah.ayahs[entry.ayah - 1]
                links.append(
                    RelatedVerseLink(
                        id: "rel-\(entry.surah):\(entry.ayah)",
                        surahNumber: tSurah.number,
                        surahName: tSurah.name,
                        surahArabic: tSurah.arabicName,
                        ayahNumber: tAyah.number,
                        juz: tAyah.juz,
                        page: tAyah.page,
                        arabic: tAyah.arabic,
                        translation: tAyah.translation(for: language),
                        relationReason: language == .indonesian ? entry.noteID : entry.noteEN,
                        sharedArabicKeyword: nil,
                        isCuratedClassical: true
                    )
                )
            }
        }

        // 2B. Corpus-Wide IDF-Weighted Content-Stem Cross-Reference Discovery
        let totalVerses = Double(max(1, index.verses.count))
        var candidateScores: [Int: (score: Double, bestStem: String, bestStemIDF: Double, sharedCount: Int)] = [:]

        for stem in srcVerse.uniqueStems {
            guard let postings = index.stemPostings[stem],
                  postings.count >= 2,
                  postings.count <= 420 else { continue }
            let idf = log(totalVerses / Double(postings.count))
            for candIdx in postings where candIdx != srcVerse.globalIndex {
                if var cur = candidateScores[candIdx] {
                    cur.score += idf
                    cur.sharedCount += 1
                    if idf > cur.bestStemIDF {
                        cur.bestStem = stem
                        cur.bestStemIDF = idf
                    }
                    candidateScores[candIdx] = cur
                } else {
                    candidateScores[candIdx] = (idf, stem, idf, 1)
                }
            }
        }

        let ranked = candidateScores
            .map { (gIdx, meta) -> (gIdx: Int, finalScore: Double, bestStem: String, sharedCount: Int) in
                let cand = index.verses[gIdx]
                // Boost cross-Surah thematic links & multi-concept matches; slightly normalize by verse length
                let crossSurahBoost = (cand.surahNumber != surah.number) ? 1.24 : 0.88
                let multiConceptBoost = meta.sharedCount >= 2 ? (1.0 + Double(meta.sharedCount - 1) * 0.32) : 1.0
                let lengthNorm = 1.0 / pow(Double(max(4, cand.uniqueStems.count)), 0.28)
                return (gIdx, meta.score * crossSurahBoost * multiConceptBoost * lengthNorm, meta.bestStem, meta.sharedCount)
            }
            .sorted { $0.finalScore > $1.finalScore }

        var addedPerSurah: [Int: Int] = [:]
        for item in ranked {
            if links.count >= 5 { break }
            let cand = index.verses[item.gIdx]
            let cCoord = (cand.surahNumber << 10) | cand.ayahNumber
            guard !usedCoords.contains(cCoord) else { continue }
            // Avoid flooding all slots from a single Surah so the reader sees breadth across the Qur'an
            if (addedPerSurah[cand.surahNumber] ?? 0) >= 2 { continue }
            guard let tSurah = surahsByNumber[cand.surahNumber],
                  cand.ayahNumber >= 1,
                  cand.ayahNumber <= tSurah.ayahs.count else { continue }

            usedCoords.insert(cCoord)
            addedPerSurah[cand.surahNumber, default: 0] += 1
            let tAyah = tSurah.ayahs[cand.ayahNumber - 1]
            let repArabic = index.representativeSurfaceByStem[item.bestStem]

            let reason: String
            if item.sharedCount >= 2 {
                reason = L.m(
                    language,
                    en: "Explains \(item.sharedCount) shared concepts",
                    id: "Menjelaskan \(item.sharedCount) konsep serumpun",
                    nl: "Verbindt \(item.sharedCount) kernbegrippen",
                    fr: "Relie \(item.sharedCount) concepts clés",
                    de: "Verbindet \(item.sharedCount) Kernbegriffe",
                    zh: "呼应 \(item.sharedCount) 个核心概念",
                    ja: "\(item.sharedCount)つの共通概念を解説"
                )
            } else {
                reason = L.m(
                    language,
                    en: "Thematic Qur'anic parallel",
                    id: "Penjelas tema serumpun",
                    nl: "Thematische parallel",
                    fr: "Parallèle thématique",
                    de: "Thematische Parallele",
                    zh: "主题经文互证",
                    ja: "主題の関連節"
                )
            }

            links.append(
                RelatedVerseLink(
                    id: "rel-\(tSurah.number):\(tAyah.number)",
                    surahNumber: tSurah.number,
                    surahName: tSurah.name,
                    surahArabic: tSurah.arabicName,
                    ayahNumber: tAyah.number,
                    juz: tAyah.juz,
                    page: tAyah.page,
                    arabic: tAyah.arabic,
                    translation: tAyah.translation(for: language),
                    relationReason: reason,
                    sharedArabicKeyword: repArabic,
                    isCuratedClassical: false
                )
            )
        }

        return links
    }

    // MARK: - 3. Deep Tadabbur Studio Analyzer (Discourse Form, Themes, Fashilah Seal, Mufradat, 3 Reflection Lenses)

    private nonisolated static func buildDeepProfile(
        surah: Surah,
        ayah: Ayah,
        srcVerse: IndexedCorpusVerse?,
        index: CorpusConcordanceIndex,
        surahsByNumber: [Int: Surah],
        wbwWords: [QuranWordItem],
        language: AppLanguage
    ) -> TadabburDeepProfile {
        let normFull = QuranHifzVoiceService.normalizeSpokenArabic(ayah.arabic)
        let transLower = (ayah.translationEN + " " + ayah.translationID).lowercased()

        // A. Detect Qur'anic Discourse Form (Uslub Al-Qur'an)
        let (discourseBadge, discourseExp, customMuhasabah): (String, String, String) = detectDiscourseForm(
            normArabic: normFull,
            surah: surah,
            ayah: ayah,
            language: language
        )

        // B. Detect Thematic Axes (Up to 3)
        let themes = detectThematicTags(normArabic: normFull, transLower: transLower, surah: surah, language: language)

        // C. Detect Closing Divine Names / Fashilah Seal
        let seal = detectDivineSeal(normArabic: normFull, language: language)

        // D. Extract Top 4 Key Qur'anic Lexemes (Mufradat) with Corpus Concordance Samples
        var lexemes: [TadabburKeyLexeme] = []
        if let srcVerse {
            var seenStems = Set<String>()
            var candidates: [(wordIdx: Int, surface: String, stem: String, count: Int)] = []

            for (wIdx, nw) in srcVerse.normWords.enumerated() where wIdx < srcVerse.surfaceWords.count {
                let stem = extractContentStem(fromNormalized: nw)
                guard !stem.isEmpty,
                      !arabicStopWords.contains(nw),
                      !arabicStopWords.contains(stem),
                      seenStems.insert(stem).inserted else { continue }
                let count = index.stemPostings[stem]?.count ?? 1
                candidates.append((wIdx, srcVerse.surfaceWords[wIdx], stem, count))
            }

            // Prefer meaningful medium-frequency Qur'anic concepts first, then rare gems
            candidates.sort { a, b in
                let scoreA = (a.count >= 3 && a.count <= 350) ? 2 : 1
                let scoreB = (b.count >= 3 && b.count <= 350) ? 2 : 1
                if scoreA != scoreB { return scoreA > scoreB }
                return a.wordIdx < b.wordIdx
            }

            for cand in candidates.prefix(4) {
                let matchedWBW: QuranWordItem? = {
                    if cand.wordIdx < wbwWords.count {
                        return wbwWords[cand.wordIdx]
                    }
                    return wbwWords.first(where: {
                        QuranHifzVoiceService.normalizeSpokenArabic($0.arabic) == QuranHifzVoiceService.normalizeSpokenArabic(cand.surface)
                    })
                }()
                let gloss: String = {
                    if let matchedWBW {
                        return QuranWordByWordService.resolvedWordMeaning(
                            item: matchedWBW,
                            wordIndex: cand.wordIdx,
                            totalWords: max(1, srcVerse.surfaceWords.count),
                            ayah: ayah,
                            language: language
                        )
                    }
                    return ""
                }()
                let translit = matchedWBW?.transliteration ?? ""

                var samples: [TadabburKeyLexeme.ConcordanceSample] = []
                if let postings = index.stemPostings[cand.stem] {
                    for pIdx in postings where pIdx != srcVerse.globalIndex {
                        if samples.count >= 3 { break }
                        let pv = index.verses[pIdx]
                        guard let ps = surahsByNumber[pv.surahNumber],
                              pv.ayahNumber >= 1,
                              pv.ayahNumber <= ps.ayahs.count else { continue }
                        let pa = ps.ayahs[pv.ayahNumber - 1]
                        let trText = pa.translation(for: language)
                        let trimmedTr = trText.count > 108 ? String(trText.prefix(106)) + "…" : trText
                        let arWords = pv.surfaceWords
                        let trimmedAr = arWords.count > 10 ? arWords.prefix(10).joined(separator: " ") + " …" : pa.arabic
                        samples.append(
                            TadabburKeyLexeme.ConcordanceSample(
                                id: "\(cand.stem)-\(ps.number):\(pa.number)",
                                surahNumber: ps.number,
                                surahName: ps.name,
                                ayahNumber: pa.number,
                                page: pa.page,
                                arabicSnippet: trimmedAr,
                                translationSnippet: trimmedTr
                            )
                        )
                    }
                }

                lexemes.append(
                    TadabburKeyLexeme(
                        id: "lex-\(surah.number)-\(ayah.number)-\(cand.stem)",
                        surfaceArabic: cand.surface,
                        transliteration: translit,
                        meaning: gloss,
                        stemKey: cand.stem,
                        corpusVerseCount: cand.count,
                        samples: samples
                    )
                )
            }
        }

        // E. 3 Tailored Contemplation Lenses
        let primaryThemeLabel = themes.first ?? surah.meaning(for: language)
        let lenses: [TadabburLens] = [
            TadabburLens(
                id: "lens-message",
                iconName: "sparkles",
                title: L.m(language, en: "Divine Message", id: "Pesan Ilahi", nl: "Goddelijke boodschap", fr: "Message divin", de: "Göttliche Botschaft", zh: "启示核心", ja: "啓示の核心"),
                prompt: L.m(
                    language,
                    en: "Notice how QS. \(surah.name) \(surah.number):\(ayah.number) anchors \(primaryThemeLabel.lowercased()) in certainty toward Allah's wisdom.",
                    id: "Perhatikan bagaimana QS. \(surah.name) \(surah.number):\(ayah.number) menautkan tema \(primaryThemeLabel.lowercased()) langsung kepada ketetapan dan kasih sayang Allah.",
                    nl: "Zie hoe QS. \(surah.name) \(surah.number):\(ayah.number) \(primaryThemeLabel.lowercased()) verbindt met Allah's wijsheid.",
                    fr: "Observez comment QS. \(surah.name) \(surah.number):\(ayah.number) relie \(primaryThemeLabel.lowercased()) à la sagesse d'Allah.",
                    de: "Beachte, wie QS. \(surah.name) \(surah.number):\(ayah.number) \(primaryThemeLabel.lowercased()) in Allahs Weisheit verankert.",
                    zh: "体会《\(surah.name)》\(surah.number):\(ayah.number) 如何将「\(primaryThemeLabel)」引向对真主智慧的笃信。",
                    ja: "\(surah.name) \(surah.number):\(ayah.number) が「\(primaryThemeLabel)」をアッラーの御知恵へと結びつける点に注目しましょう。"
                )
            ),
            TadabburLens(
                id: "lens-mirror",
                iconName: "heart.text.square",
                title: L.m(language, en: "Self-Mirror · Muhasabah", id: "Cermin Diri · Muhasabah", nl: "Zelfreflectie", fr: "Examen du cœur", de: "Selbstreflexion", zh: "内心省思", ja: "自己省察"),
                prompt: customMuhasabah
            ),
            TadabburLens(
                id: "lens-action",
                iconName: "leaf",
                title: L.m(language, en: "Living the Verse Today", id: "Amal Nyata Hari Ini", nl: "Praktijk vandaag", fr: "Mise en pratique", de: "Umsetzung heute", zh: "今日践行", ja: "今日の実践"),
                prompt: L.m(
                    language,
                    en: "Pick one attitude or habit in your day right now where you can consciously apply this verse before sleeping tonight.",
                    id: "Pilih satu sikap, ucapan, atau keputusan hari ini yang paling perlu diselaraskan dengan pesan ayat ini sebelum tidur malam nanti.",
                    nl: "Kies vandaag één concrete houding of gewoonte om dit vers bewust toe te passen.",
                    fr: "Choisissez une attitude concrète aujourd'hui où appliquer ce verset avant ce soir.",
                    de: "Wähle heute eine konkrete Handlung, in der du diesen Vers bewusst umsetzt.",
                    zh: "在今天的言行中选择一件小事，在睡前切实履行这节经文的指引。",
                    ja: "今日眠る前に、この節の教えを意識して実践できる具体的な行動を一つ選びましょう。"
                )
            )
        ]

        return TadabburDeepProfile(
            discourseBadge: discourseBadge,
            discourseExplanation: discourseExp,
            thematicTags: themes,
            divineSealTitle: seal?.title,
            divineSealInsight: seal?.insight,
            keyLexemes: lexemes,
            lenses: lenses
        )
    }

    // MARK: - Discourse, Theme & Fashilah Detectors

    private nonisolated static func detectDiscourseForm(
        normArabic: String,
        surah: Surah,
        ayah: Ayah,
        language: AppLanguage
    ) -> (badge: String, explanation: String, muhasabah: String) {
        if normArabic.hasPrefix("يايها الذين امنوا") || normArabic.hasPrefix("يا ايها الذين امنوا") {
            return (
                L.m(language, en: "Direct Call of Faith", id: "Panggilan Langsung Orang Beriman", nl: "Oproep aan gelovigen", fr: "Appel aux croyants", de: "Ruf an die Gläubigen", zh: "对信士的直接呼唤", ja: "信仰者への直接の呼びかけ"),
                L.m(
                    language,
                    en: "Ibn Mas'ud said: 'Whenever you hear Ya Ayyuhalladhina Amanu, lend it your full ear—for it is either a good you are commanded to do, or an evil you are protected from.'",
                    id: "Ibnu Mas'ud berkata: \"Bila engkau mendengar 'Ya ayyuhalladzina amanu', pasanglah pendengaranmu baik-baik—karena setelahnya pasti ada kebaikan yang diperintahkan atau keburukan yang dicegah.\"",
                    nl: "Ibn Mas'ud zei: luister aandachtig bij deze aanroep, want er volgt een gebod tot het goede of bescherming tegen het kwade.",
                    fr: "Ibn Mas'ud disait : prêtez toute votre attention à cet appel, car il annonce un bien ordonné ou un mal interdit.",
                    de: "Ibn Mas'ud sagte: Höre aufmerksam zu, denn es folgt ein Gebot zum Guten oder Schutz vor Übel.",
                    zh: "伊本·麦斯欧德说：每当你听到“归信的人们啊”，请倾耳细听——这必是一项命你履行的善行，或一项护你远离的恶事。",
                    ja: "イブン・マスウードは言いました。「信仰する者たちよ」と聞いたら耳を傾けよ。善への命か悪からの戒めが続くからである。"
                ),
                L.m(
                    language,
                    en: "If Allah is addressing me personally by my faith in this verse, how ready is my heart to answer 'Sam'an wa Tha'atan' (I hear and obey)?",
                    id: "Saat Allah menyapaku langsung lewat imanku di ayat ini, bagian mana dari diriku yang masih ragu menjawab \"Sami'na wa atha'na\"?",
                    nl: "Hoe bereid is mijn hart om direct gehoor te geven aan deze persoonlijke oproep?",
                    fr: "Mon cœur est-il prêt à répondre immédiatement à cet appel personnel ?",
                    de: "Wie bereit ist mein Herz, diesem Ruf unmittelbar zu folgen?",
                    zh: "当真主以信仰直接呼唤我时，我的内心是否已准备好坦然回应“我们听从了”？",
                    ja: "信仰によって直接呼びかけられている今、私の心はどこまで素直に応えられているだろうか？"
                )
            )
        }

        if normArabic.contains("ربنا ") || normArabic.hasPrefix("رب ") || normArabic.contains(" اللهم ") {
            return (
                L.m(language, en: "Qur'anic Du'a & Munajat", id: "Doa & Munajat Qur'ani", nl: "Koranische smeekbede", fr: "Invocation coranique", de: "Koranisches Bittgebet", zh: "古兰经祈祷词", ja: "クルアーンの祈り"),
                L.m(
                    language,
                    en: "Allah Himself taught the exact wording of this supplication in revelation—making it among the most beloved prayers to recite in sujud and quiet hours.",
                    id: "Lafaz doa ini diajarkan langsung oleh Allah di dalam wahyu-Nya—menjadikannya salah satu untaian permohonan terbaik untuk dibaca saat sujud dan waktu mustajab.",
                    nl: "Deze smeekbede is door Allah Zelf in de openbaring onderwezen.",
                    fr: "Cette invocation est enseignée par Allah Lui-même dans la révélation.",
                    de: "Dieses Bittgebet wurde von Allah Selbst in der Offenbarung gelehrt.",
                    zh: "这段祈祷词由真主在启示中亲自教导，最适合在叩头与静夜中诵念。",
                    ja: "この祈りの言葉は啓示の中でアッラーご自身が教えられた最良のドゥアーの一つです。"
                ),
                L.m(
                    language,
                    en: "Do I merely read this Qur'anic prayer with my tongue, or am I bringing my real worries and hopes into every word of it today?",
                    id: "Apakah selama ini aku baru melafalkan doa ini di lisan, atau sudah benar-benar menitipkan kegelisahan dan harapanku di dalamnya?",
                    nl: "Spreek ik dit gebed alleen uit met mijn tong, of ook met mijn volle hart?",
                    fr: "Est-ce que je récite cette prière du bout des lèvres ou avec toute ma sincérité ?",
                    de: "Spreche ich dieses Gebet nur mit der Zunge oder mit ganzem Herzen?",
                    zh: "我只是口头诵读这段祈祷，还是把当下真实的忧虑与期盼都交付其中？",
                    ja: "舌先だけでなく、今の自分の本当の願いや不安をこの祈りに込められているだろうか？"
                )
            )
        }

        if ayah.number <= 3 && (normArabic.hasPrefix("وال") || normArabic.hasPrefix("لا اقسم") || normArabic.hasPrefix("فلا اقسم")) {
            return (
                L.m(language, en: "Divine Oath · Qasam", id: "Sumpah Ilahi · Qasam", nl: "Goddelijke eed", fr: "Serment divin", de: "Göttlicher Schwur", zh: "神圣誓言", ja: "神聖な誓い"),
                L.m(
                    language,
                    en: "When Allah swears by creation (time, dawn, sun, night, or soul), He draws our eyes to a profound sign in nature that witnesses the truth of what follows.",
                    id: "Ketika Allah bersumpah dengan makhluk-Nya (waktu, matahari, malam, atau jiwa), Dia sedang mengarahkan mata hati kita pada tanda agung yang menjadi saksi kebenaran pesan berikutnya.",
                    nl: "Wanneer Allah zweert bij Zijn schepping, wijst Hij op een groots teken dat de waarheid bevestigt.",
                    fr: "Lorsqu'Allah jure par Sa création, Il attire notre regard sur un signe majeur.",
                    de: "Wenn Allah bei Seiner Schöpfung schwört, lenkt Er den Blick auf ein gewaltiges Zeichen.",
                    zh: "当真主以受造物（时光、日月、昼夜或灵魂）起誓时，是在引导我们参悟印证真理的自然迹象。",
                    ja: "アッラーが被造物にかけて誓われる時、続く真理を証言する大いなる徴へと私たちの目を向けられています。"
                ),
                L.m(
                    language,
                    en: "When I witness this sign in my daily life, does it awaken remembrance of Allah or pass by unnoticed?",
                    id: "Setiap kali aku melihat tanda ciptaan yang disebut di ayat ini, apakah hatiku ikut tersadar atau justru lewat begitu saja?",
                    nl: "Herinnert dit teken in het dagelijks leven mij aan Allah?",
                    fr: "Ce signe du quotidien éveille-t-il en moi le rappel d'Allah ?",
                    de: "Weckt dieses Zeichen in meinem Alltag das Gedenken an Allah?",
                    zh: "当我在日常中目睹这一迹象时，它是否唤醒了我对真主的记念？",
                    ja: "日常の中でこの徴を目にした時、私の心はアッラーの想起へと目覚めているだろうか？"
                )
            )
        }

        if normArabic.contains("افلا يتدبرون") || normArabic.contains("افلا يعقلون") || normArabic.contains("افلا تتفكرون") || normArabic.contains("لعلكم تعقلون") || normArabic.contains("لاولي الالباب") {
            return (
                L.m(language, en: "Invitation to Deep Reason", id: "Gugahan Akal & Tadabbur", nl: "Oproep tot bezinning", fr: "Appel à la méditation", de: "Aufruf zum Nachdenken", zh: "深思与参悟的召唤", ja: "熟考への呼びかけ"),
                L.m(
                    language,
                    en: "This verse explicitly challenges the intellect and heart to pause, question assumptions, and look beneath surface appearances.",
                    id: "Ayat ini secara tegas menggugah akal sehat dan mata batin agar berhenti sejenak, tidak hidup secara otomatis, dan menembus makna di balik fenomena.",
                    nl: "Dit vers nodigt het verstand en hart uit om stil te staan en diep na te denken.",
                    fr: "Ce verset invite explicitement l'esprit et le cœur à méditer en profondeur.",
                    de: "Dieser Vers fordert Verstand und Herz ausdrücklich zum Innehalten auf.",
                    zh: "这节经文直接叩问理智与心灵，呼唤我们停下匆忙的脚步深入省思。",
                    ja: "この節は理性と心に立ち止まり、表面の奥にある真理を熟考するよう促しています。"
                ),
                L.m(
                    language,
                    en: "What distraction or lock on my heart keeps me from pausing to reflect deeply on Allah's signs right now?",
                    id: "Kesibukan atau penghalang batin apa yang belakangan ini membuat hatiku terburu-buru dan jarang merenung secara jernih?",
                    nl: "Welke afleiding houdt mij tegen om echt stil te staan bij Allah's tekenen?",
                    fr: "Quelle distraction m'empêche de méditer sereinement sur ces signes ?",
                    de: "Welche Ablenkung hält mein Herz davon ab, tief nachzudenken?",
                    zh: "最近是什么样的分心或执念，阻碍了我的心灵静下来参悟真主的迹象？",
                    ja: "最近、心を静めて深く省みることを妨げている雑念や忙しさは何だろうか？"
                )
            )
        }

        if normArabic.contains("مثل ") || normArabic.contains("كمثل ") || normArabic.contains("الامثال") {
            return (
                L.m(language, en: "Qur'anic Parable · Matsal", id: "Perumpamaan · Matsal Qur'ani", nl: "Koranische gelijkenis", fr: "Parabole coranique", de: "Koranisches Gleichnis", zh: "古兰经譬喻", ja: "クルアーンの譬え"),
                L.m(
                    language,
                    en: "Allah strikes vivid visual parables in the Qur'an to make unseen spiritual realities tangible to the human heart.",
                    id: "Allah membuat perumpamaan visual yang hidup di dalam Al-Qur'an agar hakikat batin yang tak kasatmata menjadi terang dan mudah dirasakan hati.",
                    nl: "Allah gebruikt levendige gelijkenissen om geestelijke waarheden tastbaar te maken.",
                    fr: "Allah donne des paraboles vivantes pour rendre tangibles les réalités spirituelles.",
                    de: "Allah prägt anschauliche Gleichnisse, um geistige Wahrheiten greifbar zu machen.",
                    zh: "真主以生动的譬喻，将无形的精神实相化作人心可直接感知的画面。",
                    ja: "アッラーは目に見えない精神的真理を心に鮮やかに映し出すため、譬えを用いられます。"
                ),
                L.m(
                    language,
                    en: "Where do I see myself inside the picture drawn by this parable today?",
                    id: "Jika perumpamaan di ayat ini adalah cermin, posisi hatiku saat ini lebih dekat ke gambaran yang mana?",
                    nl: "Waar herken ik mijzelf vandaag in het beeld van deze gelijkenis?",
                    fr: "Où est-ce que je me situe aujourd'hui dans l'image de cette parabole ?",
                    de: "Wo erkenne ich mich heute im Bild dieses Gleichnisses wieder?",
                    zh: "如果这则譬喻是一面镜子，我当下的内心状态正处于画面中的哪个位置？",
                    ja: "この譬えが描く情景の中で、今の自分の心はどの姿に近いだろうか？"
                )
            )
        }

        let revContext = surah.isMakkiyah
            ? L.m(language, en: "Meccan Revelation · Anchoring Faith", id: "Wahyu Makkiyah · Penancap Aqidah & Jiwa", nl: "Mekkaanse openbaring", fr: "Révélation mecquoise", de: "Mekkanische Offenbarung", zh: "麦加启示 · 坚固信仰根基", ja: "マッカ啓示 · 信仰の礎")
            : L.m(language, en: "Medinan Revelation · Living Guidance", id: "Wahyu Madaniyah · Tuntunan Hidup & Adab", nl: "Medinensische openbaring", fr: "Révélation médinoise", de: "Medinensische Offenbarung", zh: "麦地那启示 · 生活与伦理指引", ja: "マディーナ啓示 · 実践と規範")

        let exp = surah.isMakkiyah
            ? L.m(language, en: "Revealed in the Meccan period to awaken pure tawhid, patience under trial, and vivid awareness of the Hereafter.", id: "Diturunkan pada fase Makkiyah untuk menghidupkan kemurnian tauhid, ketangguhan sabar, dan kesadaran tajam akan negeri akhirat.", nl: "Geopenbaard in Mekka om zuiver geloof en geduld te versterken.", fr: "Révélé à La Mecque pour éveiller le tawhid pur et la patience.", de: "In Mekka offenbart, um reinen Glauben und Geduld zu stärken.", zh: "降示于麦加时期，旨在唤醒纯粹的认主独一、逆境中的坚忍与对后世的清醒认知。", ja: "純粋なタウヒードと忍耐、来世への意識を呼び覚ますマッカ期の啓示です。")
            : L.m(language, en: "Revealed in the Medinan period to shape a just heart, clean worship, family trust, and daily ethical conduct.", id: "Diturunkan pada fase Madaniyah untuk menata ketulusan ibadah, kejujuran muamalah, amanah keluarga, dan adab keseharian.", nl: "Geopenbaard in Medina om aanbidding en dagelijks gedrag te vormen.", fr: "Révélé à Médine pour guider l'adoration et l'éthique quotidienne.", de: "In Medina offenbart, um Gottesdienst und Ethik im Alltag zu formen.", zh: "降示于麦地那时期，旨在塑造真诚的崇拜、家庭责任与日常道德准则。", ja: "誠実な礼拝と家族の信頼、日々の倫理を形作るマディーナ期の啓示です。")

        let muh = L.m(
            language,
            en: "What quiet assumption or habit in my life is this verse gently correcting today?",
            id: "Kebiasaan atau cara pandang apa dalam hidupku sehari-hari yang sedang diluruskan dengan lembut oleh ayat ini?",
            nl: "Welke gewoonte in mijn leven corrigeert dit vers vandaag op zachte wijze?",
            fr: "Quelle habitude ou pensée ce verset vient-il corriger doucement en moi ?",
            de: "Welche Gewohnheit in meinem Leben korrigiert dieser Vers heute sanft?",
            zh: "这节经文今天正在温柔地纠正我生活中的哪一种惯性想法或习惯？",
            ja: "この節は今、私の日々のどんな思い込みや習慣を優しく正してくれているだろうか？"
        )
        return (revContext, exp, muh)
    }

    private nonisolated static func detectThematicTags(
        normArabic: String,
        transLower: String,
        surah: Surah,
        language: AppLanguage
    ) -> [String] {
        struct ThemeRule {
            let arKeys: [String]
            let trKeys: [String]
            let en: String
            let id: String
        }

        let rules: [ThemeRule] = [
            ThemeRule(arKeys: ["اله", "رب", "رحمن", "سبحان", "عرش", "خلق"], trKeys: ["lord", "almighty", "maha esa", "pencipta"], en: "Tawhid & Divine Majesty", id: "Tauhid & Keagungan Allah"),
            ThemeRule(arKeys: ["صبر", "صابر", "توكل", "حسبنا"], trKeys: ["patien", "sabar", "tawakal", "trust"], en: "Patience & Reliance", id: "Sabar & Tawakkal"),
            ThemeRule(arKeys: ["شكر", "شاكر", "نعمه", "الاء", "فضل"], trKeys: ["grateful", "syukur", "nikmat", "blessing", "karunia"], en: "Gratitude & Grace", id: "Syukur & Nikmat"),
            ThemeRule(arKeys: ["توب", "غفر", "مغفره", "رحيم", "عفو", "استغفر"], trKeys: ["forgiv", "ampun", "taubat", "mercy", "rahmat"], en: "Mercy & Repentance", id: "Rahmat & Ampunan"),
            ThemeRule(arKeys: ["صلوه", "سجد", "ركع", "ذكر", "قران"], trKeys: ["prayer", "shalat", "salat", "sujud", "remembrance", "dzikir"], en: "Prayer & Remembrance", id: "Shalat & Dzikir"),
            ThemeRule(arKeys: ["انفق", "زكوه", "صدقه", "رزق", "مسكين", "يتيم"], trKeys: ["spend", "charity", "infak", "sedekah", "rezeki", "orphan"], en: "Provision & Generosity", id: "Rezeki & Kepedulian"),
            ThemeRule(arKeys: ["جنه", "انهار", "فوز", "نعيم", "خالدين"], trKeys: ["paradise", "gardens", "surga", "eternal", "kekal"], en: "Promise of Jannah", id: "Kabar Gembira & Surga"),
            ThemeRule(arKeys: ["يوم القيامه", "حساب", "ساعه", "بعث", "اخره"], trKeys: ["judgment", "hereafter", "akhirat", "kiamat", "resurrection"], en: "Hereafter & Accountability", id: "Akhirat & Perhitungan"),
            ThemeRule(arKeys: ["والدين", "اهل", "ازواج", "ذريه", "ارحام"], trKeys: ["parents", "family", "ibu", "bapak", "orang tua", "keluarga"], en: "Family & Kinship", id: "Keluarga & Birrul Walidain"),
            ThemeRule(arKeys: ["عدل", "قسط", "امانه", "عهد", "صدق"], trKeys: ["justice", "adil", "amanah", "truth", "jujur"], en: "Justice & Integrity", id: "Keadilan & Amanah"),
            ThemeRule(arKeys: ["سماء", "ارض", "شمس", "قمر", "ليل", "نهار", "بحر"], trKeys: ["heavens", "earth", "langit", "bumi", "matahari", "bulan"], en: "Cosmic Signs", id: "Ayat Kauniyah & Alam"),
            ThemeRule(arKeys: ["موسي", "ابراهيم", "نوح", "عيسي", "يوسف", "رسول", "نبي"], trKeys: ["prophet", "messenger", "nabi", "rasul"], en: "Prophetic Legacy", id: "Jejak & Ibrah Para Nabi")
        ]

        var matched: [String] = []
        for rule in rules {
            let hitAr = rule.arKeys.contains { normArabic.contains($0) }
            let hitTr = rule.trKeys.contains { transLower.contains($0) }
            if hitAr || hitTr {
                matched.append(language == .indonesian ? rule.id : rule.en)
                if matched.count >= 3 { break }
            }
        }
        if matched.isEmpty {
            matched.append(surah.meaning(for: language))
        }
        return matched
    }

    private nonisolated static func detectDivineSeal(
        normArabic: String,
        language: AppLanguage
    ) -> (title: String, insight: String)? {
        let suffixWindow = String(normArabic.suffix(36))
        if suffixWindow.contains("غفور رحيم") || suffixWindow.contains("غفورا رحيما") || suffixWindow.contains("الغفور الرحيم") {
            return (
                "الغَفُورُ الرَّحِيم · Al-Ghafur Ar-Rahim",
                L.m(
                    language,
                    en: "Sealed with Forgiveness and Mercy: Al-Ghafur covers past slips without humiliation, while Ar-Rahim pours fresh grace for your next step forward.",
                    id: "Ditutup dengan Al-Ghafur & Ar-Rahim: Allah tidak hanya menutupi kekhilafan yang lalu tanpa mempermalukan (Al-Ghafur), tetapi juga melimpahkan kasih sayang baru untuk langkahmu ke depan (Ar-Rahim).",
                    nl: "Verzegeld met Vergeving en Genade.",
                    fr: "Scellé par le Pardon et la Miséricorde.",
                    de: "Versiegelt mit Vergebung und Barmherzigkeit.",
                    zh: "以「至赦、至慈」作结：既遮蔽过往的过失，又赐予前行的慈恩。",
                    ja: "「至赦・至慈」の結び：過去の過ちを覆い赦し、次の一歩に新たな慈悲を注がれます。"
                )
            )
        }
        if suffixWindow.contains("عليم حكيم") || suffixWindow.contains("عليما حكيما") || suffixWindow.contains("العليم الحكيم") {
            return (
                "العَلِيمُ الحَكِيم · Al-'Alim Al-Hakim",
                L.m(
                    language,
                    en: "Sealed with All-Knowing Wisdom: Nothing in your situation is hidden from His knowledge (Al-'Alim), and every decree or timing is placed with exact wisdom (Al-Hakim).",
                    id: "Ditutup dengan Al-'Alim & Al-Hakim: Tiada satu pun keadaanmu yang luput dari pengetahuan-Nya (Al-'Alim), dan setiap ketetapan maupun waktunya diletakkan secara paling tepat (Al-Hakim).",
                    nl: "Verzegeld met Alwetende Wijsheid.",
                    fr: "Scellé par la Science et la Sagesse parfaites.",
                    de: "Versiegelt mit allwissender Weisheit.",
                    zh: "以「全知、至睿」作结：你的处境丝毫不隐于主，一切安排皆恰如其分。",
                    ja: "「全知・至叡」の結び：すべてをご存知の上で、最も的確な御知恵によって定められています。"
                )
            )
        }
        if suffixWindow.contains("عزيز حكيم") || suffixWindow.contains("العزيز الحكيم") {
            return (
                "العَزِيزُ الحَكِيم · Al-'Aziz Al-Hakim",
                L.m(
                    language,
                    en: "Sealed with Unconquerable Might & Wisdom: Absolute power (Al-'Aziz) paired with perfect wisdom (Al-Hakim)—so His strength is never harsh and His decree never fails.",
                    id: "Ditutup dengan Al-'Aziz & Al-Hakim: Perpaduan kemuliaan kuasa yang tak terkalahkan (Al-'Aziz) dengan kebijaksanaan sempurna (Al-Hakim), sehingga pertolongan-Nya pasti namun selalu penuh hikmah.",
                    nl: "Verzegeld met Almacht en Wijsheid.",
                    fr: "Scellé par la Puissance et la Sagesse.",
                    de: "Versiegelt mit Macht und Weisheit.",
                    zh: "以「万能、至睿」作结：绝对的权能伴随至美的智慧。",
                    ja: "「威力ならびなく至叡」の結び：揺るぎない御力と完全な御知恵の調和を示します。"
                )
            )
        }
        if suffixWindow.contains("سميع بصير") || suffixWindow.contains("سميعا بصيرا") || suffixWindow.contains("السميع البصير") || suffixWindow.contains("سميع عليم") {
            return (
                "السَّمِيعُ البَصِير · As-Sami' Al-Basir",
                L.m(
                    language,
                    en: "Sealed with Nearness: Even unspoken whispers are heard (As-Sami') and unseen struggles are witnessed closely (Al-Basir).",
                    id: "Ditutup dengan As-Sami' & Al-Basir: Bisikan doa yang paling lirih pun didengar-Nya, dan perjuangan yang tak dilihat manusia disaksikan-Nya dari dekat.",
                    nl: "Verzegeld met Alhorende Nabijheid.",
                    fr: "Scellé par l'Écoute et la Clairvoyance divines.",
                    de: "Versiegelt mit Allhörender Nähe.",
                    zh: "以「全聪、全明」作结：无声的祈祷祂皆垂听，隐秘的坚守祂皆明察。",
                    ja: "「全聴・全視」の結び：声にならぬ祈りも聞かれ、誰も見ない努力も見守られています。"
                )
            )
        }
        if suffixWindow.contains("كل شيء قدير") {
            return (
                "عَلَىٰ كُلِّ شَيْءٍ قَدِير · 'Ala Kulli Shay'in Qadir",
                L.m(
                    language,
                    en: "Sealed with Boundless Power: What feels impossible by human calculation remains effortless for Allah's command.",
                    id: "Ditutup dengan Kemahakuasaan Mutlak: Hal yang terasa mustahil dalam hitungan manusia tetap ringan dan mudah bagi kehendak Allah.",
                    nl: "Verzegeld met Onbegrensde Macht.",
                    fr: "Scellé par l'Omnipotence absolue.",
                    de: "Versiegelt mit unbegrenzter Allmacht.",
                    zh: "以「对万事全能」作结：人算中看似不可能之事，在真主御前易如反掌。",
                    ja: "「万事に全能」の結び：人間の計算では不可能に見えることも、アッラーには容易です。"
                )
            )
        }
        return nil
    }

    // MARK: - Light Arabic Stemmer & Stopword Table

    private nonisolated static func extractContentStem(fromNormalized word: String) -> String {
        var s = word
        guard s.count >= 3 else { return s }
        // Strip single-letter conjunction prefixes و / ف + definite article ال / بال / كال / وال / فال / لل
        for prefix in ["وال", "فال", "بال", "كال", "لل", "ال"] where s.count >= prefix.count + 3 && s.hasPrefix(prefix) {
            s.removeFirst(prefix.count)
            break
        }
        if (s.hasPrefix("و") || s.hasPrefix("ف")) && s.count >= 5 {
            let tail = String(s.dropFirst())
            if tail.hasPrefix("ال") && tail.count >= 5 {
                s = String(tail.dropFirst(2))
            }
        }
        // Strip common pronominal/plural suffixes while keeping >= 3 root letters
        for suffix in ["كم", "هم", "نا", "ون", "ين", "ات", "ها"] where s.count >= suffix.count + 3 && s.hasSuffix(suffix) {
            s.removeLast(suffix.count)
            break
        }
        return s
    }

    private nonisolated static let arabicStopWords: Set<String> = [
        "من", "في", "علي", "الي", "عن", "ان", "ما", "لا", "لم", "لن", "قد", "بل", "ام", "او", "ثم",
        "اذ", "اذا", "هم", "كم", "هو", "هي", "نحن", "انت", "انتم", "انا", "له", "لها", "لهم", "لكم", "لنا",
        "به", "بها", "بهم", "بكم", "بما", "عما", "مما", "فيها", "فيه", "فيهم", "عليها", "عليه", "عليهم", "عليكم",
        "منها", "منه", "منهم", "منكم", "اليها", "اليه", "اليهم", "اليك", "اليكم", "انه", "انها", "انهم", "انكم", "انما",
        "الذي", "الذين", "التي", "اللاي", "هذا", "هذه", "ذلك", "ذلكم", "تلك", "اوليك", "هولاء", "كل", "بعض",
        "غير", "دون", "عند", "بين", "فوق", "تحت", "قبل", "بعد", "حتي", "كان", "كانت", "كانوا", "يكون", "تكون",
        "قال", "قالوا", "قل", "قيل", "قول", "يا", "ايها", "يايها", "كذلك", "ولكن", "لكن", "لعلكم", "لعلهم"
    ]

    // MARK: - Curated Classical Tafsir bil Qur'an Network

    private struct CuratedLink: Sendable {
        let surah: Int
        let ayah: Int
        let noteEN: String
        let noteID: String
    }

    private nonisolated static let curatedCrossReferences: [String: [CuratedLink]] = [
        "1:1": [
            CuratedLink(surah: 27, ayah: 30, noteEN: "Sulayman's letter opening with Bismillahir-Rahmanir-Rahim", noteID: "Surat Nabi Sulaiman yang dibuka dengan Bismillahir-Rahmanir-Rahim"),
            CuratedLink(surah: 17, ayah: 110, noteEN: "Calling upon Allah or Ar-Rahman—all Most Beautiful Names belong to Him", noteID: "Menyeru Allah atau Ar-Rahman, milik-Nya seluruh Asmaul Husna")
        ],
        "1:2": [
            CuratedLink(surah: 39, ayah: 75, noteEN: "All creation & angels sealing eternal praise with Alhamdulillahi Rabbil 'Alamin", noteID: "Pujian malaikat & penghuni akhirat: Alhamdulillahi Rabbil 'Alamin"),
            CuratedLink(surah: 31, ayah: 26, noteEN: "Praise belongs to Allah in heavens and earth", noteID: "Segala puji milik Allah di langit dan di bumi")
        ],
        "1:4": [
            CuratedLink(surah: 82, ayah: 19, noteEN: "Tafsir of 'Day of Recompense': the Day when all command belongs solely to Allah", noteID: "Tafsir langsung 'Hari Pembalasan': hari ketika segala urusan mutlak milik Allah")
        ],
        "1:5": [
            CuratedLink(surah: 11, ayah: 123, noteEN: "Worship Him and rely solely upon Him", noteID: "Sembahlah Dia dan bertawakkallah hanya kepada-Nya"),
            CuratedLink(surah: 51, ayah: 56, noteEN: "Purpose of creation: pure worship of Allah", noteID: "Tujuan penciptaan jin dan manusia: beribadah kepada Allah")
        ],
        "1:6": [
            CuratedLink(surah: 42, ayah: 52, noteEN: "Revelation guides directly to Sirat Mustaqim", noteID: "Al-Qur'an membimbing menuju Shirathal Mustaqim")
        ],
        "1:7": [
            CuratedLink(surah: 4, ayah: 69, noteEN: "Classical Tafsir bil Qur'an defining 'those whom Allah has blessed': Prophets, Siddiqin, Martyrs & Righteous", noteID: "Tafsir bil Qur'an siapa 'orang yang diberi nikmat': para Nabi, Shiddiqin, Syuhada, dan Shalihin")
        ],
        "2:45": [
            CuratedLink(surah: 2, ayah: 153, noteEN: "Seeking help through patience & prayer—for Allah is with the patient", noteID: "Memohon pertolongan lewat sabar & shalat—Allah bersama orang yang sabar")
        ],
        "2:152": [
            CuratedLink(surah: 14, ayah: 7, noteEN: "Gratitude multiplies Allah's blessings", noteID: "Janji Allah: jika bersyukur, pasti Aku tambah nikmat-Ku")
        ],
        "2:186": [
            CuratedLink(surah: 40, ayah: 60, noteEN: "'Call upon Me; I will respond to you'", noteID: "\"Berdoalah kepada-Ku, niscaya Aku perkenankan bagimu\""),
            CuratedLink(surah: 50, ayah: 16, noteEN: "Allah's closeness and complete knowledge of every whisper within the soul", noteID: "Kedekatan Allah yang mengetahui setiap bisikan hati manusia")
        ],
        "2:255": [
            CuratedLink(surah: 3, ayah: 2, noteEN: "Twin opening of Ali 'Imran: Allahu la ilaha illa Huwal-Hayyul-Qayyum", noteID: "Pasangan pembuka Ali 'Imran: Allahu la ilaha illa Huwal-Hayyul-Qayyum"),
            CuratedLink(surah: 59, ayah: 22, noteEN: "Culmination of Divine Names & Attributes in Al-Hashr", noteID: "Rangkaian agung Asmaul Husna di penutup Surah Al-Hasyr"),
            CuratedLink(surah: 112, ayah: 1, noteEN: "Pure essence of Tawhid in Surah Al-Ikhlas", noteID: "Intisari kemurnian Tauhid dalam Surah Al-Ikhlas")
        ],
        "2:286": [
            CuratedLink(surah: 65, ayah: 7, noteEN: "Allah never burdens a soul beyond what He has given it, and brings ease after hardship", noteID: "Allah tidak membebani seseorang melampaui apa yang diberikan-Nya, dan memberi kelapangan sesudah sempit"),
            CuratedLink(surah: 94, ayah: 5, noteEN: "With hardship comes ease", noteID: "Bersama kesulitan ada kemudahan")
        ],
        "18:10": [
            CuratedLink(surah: 3, ayah: 8, noteEN: "Supplication of the steadfast asking for mercy and guidance", noteID: "Doa memohon rahmat dan keteguhan petunjuk")
        ],
        "24:35": [
            CuratedLink(surah: 57, ayah: 12, noteEN: "The light of believers running before them on the Day of Resurrection", noteID: "Cahaya orang beriman yang memancar di hadapan mereka")
        ],
        "39:53": [
            CuratedLink(surah: 12, ayah: 87, noteEN: "Never despair of the soothing mercy of Allah", noteID: "Jangan berputus asa dari rahmat Allah"),
            CuratedLink(surah: 4, ayah: 110, noteEN: "Whoever seeks forgiveness finds Allah Forgiving, Merciful", noteID: "Siapa yang memohon ampun niscaya mendapati Allah Maha Pengampun lagi Maha Penyayang")
        ],
        "65:2": [
            CuratedLink(surah: 65, ayah: 3, noteEN: "Taqwa opens an unexpected way out and unimagined provision", noteID: "Takwa membuka jalan keluar dan rezeki dari arah yang tak disangka"),
            CuratedLink(surah: 94, ayah: 5, noteEN: "Promise of double ease accompanying every hardship", noteID: "Janji dua kemudahan yang menyertai kesulitan")
        ],
        "67:2": [
            CuratedLink(surah: 18, ayah: 7, noteEN: "Life's adornments as a test of who excels best in deeds", noteID: "Perhiasan bumi sebagai ujian siapa yang paling baik amalnya")
        ],
        "94:5": [
            CuratedLink(surah: 94, ayah: 6, noteEN: "Emphatic repetition: one hardship cannot overcome two eases", noteID: "Penegasan berulang: satu kesulitan tidak akan mengalahkan dua kemudahan"),
            CuratedLink(surah: 65, ayah: 7, noteEN: "Allah will surely bring about ease after hardship", noteID: "Allah kelak memberikan kelapangan sesudah kesempitan")
        ],
        "112:1": [
            CuratedLink(surah: 2, ayah: 255, noteEN: "Ayat al-Kursi: supreme exposition of Divine Oneness and Self-Subsistence", noteID: "Ayat Kursi: penjabaran agung keesaan dan kemandirian Allah"),
            CuratedLink(surah: 42, ayah: 11, noteEN: "There is nothing like unto Him, and He is the All-Hearing, All-Seeing", noteID: "Tidak ada sesuatu pun yang serupa dengan Dia")
        ]
    ]
}
