import Foundation

// MARK: - Multi-Tier Cloudflare Edge Client (`alquran-edge.ivanaffriandi.workers.dev` + Automatic CDN #2 Failover)
// Tier 1: Cloudflare Workers + KV + Global Edge Cache (HTTP/3 QUIC, Southeast Asia SIN/CGK PoPs, HTTP 206 Audio Stream)
// Tier 2: Automatic Circuit-Breaker Failover to Direct Public CDNs (`api.quran.com`, `verses.quran.com`, `everyayah.com`, `cdn.jsdelivr.net`, `equran.id`)

struct EdgeWBWTuple: Decodable, Sendable {
    let position: Int
    let arabic: String
    let translation: String
    let transliteration: String

    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        self.position = try container.decode(Int.self)
        self.arabic = try container.decode(String.self)
        self.translation = (try? container.decode(String.self)) ?? ""
        self.transliteration = (try? container.decode(String.self)) ?? ""
    }
}

struct EdgeChapterQSyncResponse: Decodable, Sendable {
    let reciter: String
    let surah: Int
    let segmentsByAyah: [String: [[Double]]]
    let audioURLByAyah: [String: String]
}

struct EdgeChapterWBWResponse: Decodable, Sendable {
    let lang: String
    let surah: Int
    let verses: [String: [EdgeWBWTuple]]
}

struct EdgeChapterTafsirResponse: Decodable, Sendable {
    let edition: String
    let surah: Int
    let ayahs: [String: String]
}

final class QuranEdgeClient: @unchecked Sendable {
    static let shared = QuranEdgeClient()

    static let edgeHost = "alquran-edge.ivanaffriandi.workers.dev"
    static let baseURLString = "https://\(edgeHost)"

    private let lock = NSLock()
    private var degradedUntilUptime: TimeInterval = 0

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.waitsForConnectivity = false
        cfg.timeoutIntervalForRequest = 3.5
        cfg.timeoutIntervalForResource = 8.0
        cfg.httpMaximumConnectionsPerHost = 6
        return URLSession(configuration: cfg)
    }()

    private init() {}

    var isEdgeAvailable: Bool {
        lock.lock()
        let until = degradedUntilUptime
        lock.unlock()
        return ProcessInfo.processInfo.systemUptime >= until
    }

    func markEdgeHealthy() {
        lock.lock()
        degradedUntilUptime = 0
        lock.unlock()
    }

    func markEdgeDegraded(cooldownSeconds: TimeInterval = 180) {
        let next = ProcessInfo.processInfo.systemUptime + cooldownSeconds
        lock.lock()
        degradedUntilUptime = next
        lock.unlock()
    }

    static func isEdgeURL(_ url: URL) -> Bool {
        url.host?.lowercased() == edgeHost
    }

    /// Rewrites a direct origin MP3 URL (`everyayah.com` or `verses.quran.com`) into our HTTP/3 Edge `206 Partial Content` URL when Tier 1 is healthy.
    func acceleratedAudioURL(for directURL: URL) -> URL {
        guard isEdgeAvailable, let host = directURL.host?.lowercased() else {
            return directURL
        }
        let pathParts = directURL.path.split(separator: "/").map(String.init)
        if host == "everyayah.com",
           pathParts.count == 3,
           pathParts[0] == "data",
           let edgeURL = URL(string: "\(Self.baseURLString)/v1/audio/everyayah/\(pathParts[1])/\(pathParts[2])") {
            return edgeURL
        }
        if host == "verses.quran.com",
           !pathParts.isEmpty {
            let joined = pathParts.joined(separator: "/")
            if let edgeURL = URL(string: "\(Self.baseURLString)/v1/audio/qcom/\(joined)") {
                return edgeURL
            }
        }
        return directURL
    }

    // MARK: - Tier-1 Edge JSON Fetchers (Return `nil` on Any Network/5xx Failure for Seamless Tier-2 CDN Failover)

    func fetchChapterQSync(reciterRaw: String, surah: Int) async -> EdgeChapterQSyncResponse? {
        guard isEdgeAvailable,
              let url = URL(string: "\(Self.baseURLString)/v1/qsync/\(reciterRaw)/\(surah)") else {
            return nil
        }
        do {
            let (data, resp) = try await session.data(from: url)
            guard let http = resp as? HTTPURLResponse else {
                markEdgeDegraded()
                return nil
            }
            if (200..<300).contains(http.statusCode) {
                let decoded = try JSONDecoder().decode(EdgeChapterQSyncResponse.self, from: data)
                markEdgeHealthy()
                return decoded
            }
            if http.statusCode >= 500 {
                markEdgeDegraded(cooldownSeconds: 90)
            }
            return nil
        } catch {
            markEdgeDegraded()
            return nil
        }
    }

    func fetchChapterWordByWord(languageCode: String, surah: Int) async -> [Int: [QuranWordItem]]? {
        guard isEdgeAvailable,
              let url = URL(string: "\(Self.baseURLString)/v1/wbw/\(languageCode)/\(surah)") else {
            return nil
        }
        do {
            let (data, resp) = try await session.data(from: url)
            guard let http = resp as? HTTPURLResponse else {
                markEdgeDegraded()
                return nil
            }
            guard (200..<300).contains(http.statusCode) else {
                if http.statusCode >= 500 { markEdgeDegraded(cooldownSeconds: 90) }
                return nil
            }
            let decoded = try JSONDecoder().decode(EdgeChapterWBWResponse.self, from: data)
            var out: [Int: [QuranWordItem]] = [:]
            out.reserveCapacity(decoded.verses.count)
            for (vKey, tuples) in decoded.verses {
                guard let vNum = Int(vKey), !tuples.isEmpty else { continue }
                out[vNum] = tuples.map {
                    QuranWordItem(
                        position: $0.position,
                        arabic: $0.arabic,
                        translation: $0.translation,
                        transliteration: $0.transliteration
                    )
                }
            }
            guard !out.isEmpty else { return nil }
            markEdgeHealthy()
            return out
        } catch {
            markEdgeDegraded()
            return nil
        }
    }

    func fetchChapterTafsir(editionRaw: String, surah: Int) async -> [Int: String]? {
        guard isEdgeAvailable,
              let url = URL(string: "\(Self.baseURLString)/v1/tafsir/\(editionRaw)/\(surah)") else {
            return nil
        }
        do {
            let (data, resp) = try await session.data(from: url)
            guard let http = resp as? HTTPURLResponse else {
                markEdgeDegraded()
                return nil
            }
            guard (200..<300).contains(http.statusCode) else {
                if http.statusCode >= 500 { markEdgeDegraded(cooldownSeconds: 90) }
                return nil
            }
            let decoded = try JSONDecoder().decode(EdgeChapterTafsirResponse.self, from: data)
            var out: [Int: String] = [:]
            out.reserveCapacity(decoded.ayahs.count)
            for (aKey, text) in decoded.ayahs {
                let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if let aNum = Int(aKey), !cleaned.isEmpty {
                    out[aNum] = cleaned
                }
            }
            guard !out.isEmpty else { return nil }
            markEdgeHealthy()
            return out
        } catch {
            markEdgeDegraded()
            return nil
        }
    }
}
