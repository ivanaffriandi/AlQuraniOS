import Foundation

// MARK: - Multi-Edition Tafsir Engine (Ibn Kathir · Al-Jalalayn · Ma'ariful Qur'an · Kemenag RI)
// Permanent offline caching per surah/verse + clean editorial paragraph formatting + automatic CDN/API fallback.

private struct EQuranTafsirResponse: Decodable {
    let data: EQuranTafsirData
}

private struct EQuranTafsirData: Decodable {
    let tafsir: [EQuranTafsirItem]
}

private struct EQuranTafsirItem: Decodable {
    let ayat: Int
    let teks: String
}

private struct SpaSingleTafsirResponse: Decodable {
    let text: String
}

private struct SpaSurahTafsirResponse: Decodable {
    let ayahs: [SpaSurahAyahItem]

    init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(),
           let directList = try? single.decode([SpaSurahAyahItem].self) {
            self.ayahs = directList
            return
        }
        let keyed = try decoder.container(keyedBy: CodingKeys.self)
        self.ayahs = try keyed.decode([SpaSurahAyahItem].self, forKey: .ayahs)
    }

    private enum CodingKeys: String, CodingKey {
        case ayahs
    }
}

private struct SpaSurahAyahItem: Decodable {
    let ayah: Int
    let text: String
}

private struct QuranComTafsirResponse: Decodable {
    struct Payload: Decodable {
        let text: String
    }
    let tafsir: Payload
}

struct TafsirPayload: Equatable, Sendable {
    let edition: TafsirEdition
    let surahNumber: Int
    let ayahNumber: Int
    let rawText: String
    let paragraphs: [String]
}

@MainActor
final class QuranTafsirService: ObservableObject {
    @Published private(set) var activeLoadingKeys: Set<String> = []
    @Published private(set) var failedKeys: Set<String> = []

    private var memoryCache: [String: String] = [:]
    private var loadedSurahEditions: Set<String> = []

    private let storageDirectory: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("TafsirLibrary", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    func cacheKey(edition: TafsirEdition, surah: Int, ayah: Int) -> String {
        "\(edition.rawValue)-\(surah)-\(ayah)"
    }

    func isLoading(edition: TafsirEdition, surah: Int, ayah: Int) -> Bool {
        activeLoadingKeys.contains(cacheKey(edition: edition, surah: surah, ayah: ayah))
    }

    func hasFailed(edition: TafsirEdition, surah: Int, ayah: Int) -> Bool {
        failedKeys.contains(cacheKey(edition: edition, surah: surah, ayah: ayah))
    }

    func cached(edition rawEdition: TafsirEdition, language: AppLanguage, surah: Int, ayah: Int) -> TafsirPayload? {
        let edition = rawEdition.resolved(for: language)
        let k = cacheKey(edition: edition, surah: surah, ayah: ayah)
        if let mem = memoryCache[k], !mem.isEmpty {
            return Self.makePayload(edition: edition, surah: surah, ayah: ayah, text: mem)
        }
        if let disk = readDisk(key: k), !disk.isEmpty {
            memoryCache[k] = disk
            return Self.makePayload(edition: edition, surah: surah, ayah: ayah, text: disk)
        }
        return nil
    }

    @discardableResult
    func load(edition rawEdition: TafsirEdition, language: AppLanguage, surah: Int, ayah: Int, forceRefresh: Bool = false) async -> TafsirPayload? {
        let edition = rawEdition.resolved(for: language)
        let k = cacheKey(edition: edition, surah: surah, ayah: ayah)

        if !forceRefresh, let existing = cached(edition: edition, language: language, surah: surah, ayah: ayah) {
            failedKeys.remove(k)
            return existing
        }

        activeLoadingKeys.insert(k)
        failedKeys.remove(k)
        defer { activeLoadingKeys.remove(k) }

        do {
            // Tier 1: Single-request Cloudflare Edge KV / Cache whole-Surah Tafsir shard
            if let edgeSurahMap = await QuranEdgeClient.shared.fetchChapterTafsir(editionRaw: edition.rawValue, surah: surah) {
                var diskBatch: [(String, String)] = []
                diskBatch.reserveCapacity(edgeSurahMap.count)
                for (aNum, rawAyahText) in edgeSurahMap {
                    let clean = Self.sanitize(rawAyahText)
                    guard !clean.isEmpty else { continue }
                    let itemKey = cacheKey(edition: edition, surah: surah, ayah: aNum)
                    memoryCache[itemKey] = clean
                    diskBatch.append((itemKey, clean))
                }
                loadedSurahEditions.insert("\(edition.rawValue)-\(surah)")
                writeDiskBatch(diskBatch)
                if let targetClean = memoryCache[k], !targetClean.isEmpty {
                    return Self.makePayload(edition: edition, surah: surah, ayah: ayah, text: targetClean)
                }
            }

            // Tier 2 (Auto-Failover CDN #2): Direct Origin CDNs (`equran.id`, `cdn.jsdelivr.net`, `api.quran.com`)
            let text: String
            switch edition {
            case .kemenag:
                text = try await fetchKemenagSurah(surah: surah, targetAyah: ayah)
            case .ibnKathir:
                text = try await fetchEnglishEdition(
                    spaSlug: "en-tafisr-ibn-kathir",
                    quranComFallbackID: 169,
                    edition: .ibnKathir,
                    surah: surah,
                    ayah: ayah
                )
            case .jalalayn:
                text = try await fetchEnglishEdition(
                    spaSlug: "en-al-jalalayn",
                    quranComFallbackID: nil,
                    edition: .jalalayn,
                    surah: surah,
                    ayah: ayah
                )
            case .maarif:
                text = try await fetchEnglishEdition(
                    spaSlug: "en-tafsir-maarif-ul-quran",
                    quranComFallbackID: 168,
                    edition: .maarif,
                    surah: surah,
                    ayah: ayah
                )
            case .autoLanguage:
                return nil
            }

            let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleaned.isEmpty else { throw URLError(.cannotParseResponse) }
            memoryCache[k] = cleaned
            writeDisk(key: k, text: cleaned)
            return Self.makePayload(edition: edition, surah: surah, ayah: ayah, text: cleaned)
        } catch {
            failedKeys.insert(k)
            return nil
        }
    }

    // MARK: - Network Fetchers & Whole-Surah Prefetch Caching

    private func fetchKemenagSurah(surah: Int, targetAyah: Int) async throws -> String {
        guard let url = URL(string: "https://equran.id/api/v2/tafsir/\(surah)") else {
            throw URLError(.badURL)
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(EQuranTafsirResponse.self, from: data)
        var found: String? = nil
        var diskBatch: [(String, String)] = []

        for item in decoded.data.tafsir {
            let clean = Self.sanitize(item.teks)
            guard !clean.isEmpty else { continue }
            let itemKey = cacheKey(edition: .kemenag, surah: surah, ayah: item.ayat)
            memoryCache[itemKey] = clean
            diskBatch.append((itemKey, clean))
            if item.ayat == targetAyah { found = clean }
        }

        writeDiskBatch(diskBatch)
        guard let found else { throw URLError(.cannotParseResponse) }
        return found
    }

    private func fetchEnglishEdition(
        spaSlug: String,
        quranComFallbackID: Int?,
        edition: TafsirEdition,
        surah: Int,
        ayah: Int
    ) async throws -> String {
        // 1. Fast single-ayah jsDelivr endpoint
        if let singleURL = URL(string: "https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/\(spaSlug)/\(surah)/\(ayah).json") {
            if let (data, response) = try? await URLSession.shared.data(from: singleURL),
               let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
               let parsed = try? JSONDecoder().decode(SpaSingleTafsirResponse.self, from: data) {
                let clean = Self.sanitize(parsed.text)
                if !clean.isEmpty {
                    // Background-prefetch the rest of the surah so stepping Next/Prev verse is instant!
                    prefetchWholeEnglishSurahInBackground(spaSlug: spaSlug, edition: edition, surah: surah)
                    return clean
                }
            }
        }

        // 2. Fallback to Quran.com v4 API if available
        if let fallbackID = quranComFallbackID,
           let quranURL = URL(string: "https://api.quran.com/api/v4/tafsirs/\(fallbackID)/by_ayah/\(surah):\(ayah)") {
            let (data, response) = try await URLSession.shared.data(from: quranURL)
            if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) {
                let parsed = try JSONDecoder().decode(QuranComTafsirResponse.self, from: data)
                let clean = Self.sanitize(parsed.tafsir.text)
                if !clean.isEmpty { return clean }
            }
        }

        throw URLError(.cannotConnectToHost)
    }

    private func prefetchWholeEnglishSurahInBackground(spaSlug: String, edition: TafsirEdition, surah: Int) {
        let marker = "\(edition.rawValue)-\(surah)"
        guard !loadedSurahEditions.contains(marker) else { return }
        loadedSurahEditions.insert(marker)

        guard let bulkURL = URL(string: "https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/\(spaSlug)/\(surah).json") else {
            return
        }
        Task {
            guard let (data, response) = try? await URLSession.shared.data(from: bulkURL),
                  let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let parsed = try? JSONDecoder().decode(SpaSurahTafsirResponse.self, from: data) else {
                return
            }
            var batch: [(String, String)] = []
            for item in parsed.ayahs {
                let clean = Self.sanitize(item.text)
                guard !clean.isEmpty else { continue }
                let k = cacheKey(edition: edition, surah: surah, ayah: item.ayah)
                if memoryCache[k] == nil {
                    memoryCache[k] = clean
                    batch.append((k, clean))
                }
            }
            writeDiskBatch(batch)
        }
    }

    // MARK: - Persistent Disk Storage

    private nonisolated static func fileURL(root: URL, key: String) -> URL {
        root.appendingPathComponent("\(key).txt")
    }

    private func readDisk(key: String) -> String? {
        let url = Self.fileURL(root: storageDirectory, key: key)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    private func writeDisk(key: String, text: String) {
        let root = storageDirectory
        Task.detached(priority: .utility) {
            let url = Self.fileURL(root: root, key: key)
            try? text.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    private func writeDiskBatch(_ items: [(String, String)]) {
        guard !items.isEmpty else { return }
        let root = storageDirectory
        Task.detached(priority: .utility) {
            for (key, text) in items {
                let url = Self.fileURL(root: root, key: key)
                if !FileManager.default.fileExists(atPath: url.path) {
                    try? text.write(to: url, atomically: true, encoding: .utf8)
                }
            }
        }
    }

    // MARK: - Editorial Paragraph Formatter

    private nonisolated static func makePayload(edition: TafsirEdition, surah: Int, ayah: Int, text: String) -> TafsirPayload {
        let paragraphs = splitIntoReadableParagraphs(text)
        return TafsirPayload(
            edition: edition,
            surahNumber: surah,
            ayahNumber: ayah,
            rawText: text,
            paragraphs: paragraphs
        )
    }

    private nonisolated static func sanitize(_ raw: String) -> String {
        var s = raw
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "</p>", with: "\n\n")
            .replacingOccurrences(of: "</h2>", with: "\n\n")
            .replacingOccurrences(of: "</h3>", with: "\n\n")
            .replacingOccurrences(of: "<br>", with: "\n")
            .replacingOccurrences(of: "<br/>", with: "\n")
            .replacingOccurrences(of: "<br />", with: "\n")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&nbsp;", with: " ")

        if let regex = try? NSRegularExpression(pattern: "<[^>]+>") {
            s = regex.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "")
        }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private nonisolated static func splitIntoReadableParagraphs(_ text: String) -> [String] {
        let explicit = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if explicit.count > 1 {
            return explicit
        }

        // If a single dense block is very long (>520 chars), split cleanly every ~3 sentences for comfortable editorial reading!
        guard let single = explicit.first, single.count > 520 else {
            return explicit
        }

        var result: [String] = []
        var buffer = ""
        var sentenceCount = 0
        let parts = single.components(separatedBy: ". ")
        for (idx, part) in parts.enumerated() {
            let piece = idx < parts.count - 1 ? (part + ".") : part
            buffer += (buffer.isEmpty ? "" : " ") + piece
            sentenceCount += 1
            if sentenceCount >= 3 && buffer.count >= 260 {
                result.append(buffer)
                buffer = ""
                sentenceCount = 0
            }
        }
        if !buffer.isEmpty {
            result.append(buffer)
        }
        return result.isEmpty ? [single] : result
    }
}

