import Foundation

// MARK: - On-Demand Tafsir Service (English: Ibn Kathir · Indonesian: Kemenag RI) with Disk Cache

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

private struct SpaTafsirResponse: Decodable {
    let text: String
}

struct TafsirResult: Sendable {
    let sourceName: String
    let text: String
}

@MainActor
final class QuranTafsirService: ObservableObject {
    @Published private(set) var loadingKey: String? = nil
    @Published private(set) var errorByKey: [String: String] = [:]

    private var memoryCache: [String: String] = [:]
    private var equranSurahCache: [Int: [Int: String]] = [:]

    private let cacheRootURL: URL = {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("TafsirCache", isDirectory: true)
    }()

    func key(surah: Int, ayah: Int, language: AppLanguage) -> String {
        "\(language.rawValue)-\(surah)-\(ayah)"
    }

    func sourceName(for language: AppLanguage) -> String {
        language == .english ? "Tafsir Ibn Kathir" : "Tafsir Kemenag RI"
    }

    func cachedTafsir(surah: Int, ayah: Int, language: AppLanguage) -> TafsirResult? {
        let k = key(surah: surah, ayah: ayah, language: language)
        if let hit = memoryCache[k] {
            return TafsirResult(sourceName: sourceName(for: language), text: hit)
        }
        return nil
    }

    func fetchTafsir(surah: Int, ayah: Int, language: AppLanguage) async -> TafsirResult? {
        let k = key(surah: surah, ayah: ayah, language: language)
        if let hit = memoryCache[k] {
            errorByKey[k] = nil
            return TafsirResult(sourceName: sourceName(for: language), text: hit)
        }

        // Check disk cache
        if let diskText = readDiskCache(key: k) {
            memoryCache[k] = diskText
            errorByKey[k] = nil
            return TafsirResult(sourceName: sourceName(for: language), text: diskText)
        }

        loadingKey = k
        errorByKey[k] = nil
        defer {
            if loadingKey == k { loadingKey = nil }
        }

        do {
            let fetchedText: String
            switch language {
            case .english:
                guard let url = URL(string: "https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/en-tafisr-ibn-kathir/\(surah)/\(ayah).json") else {
                    throw URLError(.badURL)
                }
                let (data, response) = try await URLSession.shared.data(from: url)
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                    throw URLError(.badServerResponse)
                }
                let decoded = try JSONDecoder().decode(SpaTafsirResponse.self, from: data)
                fetchedText = Self.cleanText(decoded.text)

            case .indonesian:
                if let cachedSurah = equranSurahCache[surah], let verseText = cachedSurah[ayah] {
                    fetchedText = verseText
                } else {
                    guard let url = URL(string: "https://equran.id/api/v2/tafsir/\(surah)") else {
                        throw URLError(.badURL)
                    }
                    let (data, response) = try await URLSession.shared.data(from: url)
                    guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                        throw URLError(.badServerResponse)
                    }
                    let decoded = try JSONDecoder().decode(EQuranTafsirResponse.self, from: data)
                    var map: [Int: String] = [:]
                    for item in decoded.data.tafsir {
                        let clean = Self.cleanText(item.teks)
                        map[item.ayat] = clean
                        let itemKey = key(surah: surah, ayah: item.ayat, language: .indonesian)
                        memoryCache[itemKey] = clean
                        writeDiskCache(key: itemKey, text: clean)
                    }
                    equranSurahCache[surah] = map
                    guard let verseText = map[ayah] else {
                        throw URLError(.cannotParseResponse)
                    }
                    fetchedText = verseText
                }
            }

            let trimmed = fetchedText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                throw URLError(.cannotParseResponse)
            }
            memoryCache[k] = trimmed
            writeDiskCache(key: k, text: trimmed)
            return TafsirResult(sourceName: sourceName(for: language), text: trimmed)
        } catch {
            errorByKey[k] = L.tafsirError(language)
            return nil
        }
    }

    private func fileURL(for key: String) -> URL {
        cacheRootURL.appendingPathComponent("\(key).txt")
    }

    private func readDiskCache(key: String) -> String? {
        let url = fileURL(for: key)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    private func writeDiskCache(key: String, text: String) {
        let url = fileURL(for: key)
        Task.detached(priority: .utility) {
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? text.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    private static func cleanText(_ raw: String) -> String {
        var s = raw
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "<br>", with: "\n")
            .replacingOccurrences(of: "<br/>", with: "\n")
            .replacingOccurrences(of: "<br />", with: "\n")
        if let regex = try? NSRegularExpression(pattern: "<[^>]+>") {
            s = regex.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "")
        }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

