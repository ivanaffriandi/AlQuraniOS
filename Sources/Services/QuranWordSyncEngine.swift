import SwiftUI
import Foundation
import AVFoundation

// MARK: - 3-Tier Hybrid Word-by-Word Audio Synchronization Engine
// Tier 1: Quran.com v4 Forced-Alignment Recitation Word Segments (Persistent Disk Cache)
// Tier 2: On-Device AVAssetReader 16kHz Mono PCM Acoustic Envelope & Pause-Valley Alignment
// Tier 3: Instant Uthmani Tajwid Phonological Mora Estimator (Zero-Latency Fallback)

struct WordTimingSegment: Codable, Equatable, Sendable {
    let position: Int   // 1-indexed word position matching QuranWordByWordService
    let startMs: Double
    let endMs: Double
}

struct AyahWordTimeline: Equatable, Sendable {
    enum Source: String, Sendable {
        case forcedAlignedCalibrated
        case acousticProsodicDSP
        case phonologicalInstant
    }

    let surah: Int
    let ayah: Int
    let durationMs: Double
    let segments: [WordTimingSegment]
    let source: Source
}

struct AcousticEnvelope: Sendable {
    let frameMs: Double
    let rmsFrames: [Float]
    let speechStartMs: Double
    let speechEndMs: Double
    let totalDurationMs: Double
    let noiseFloor: Float
    let voiceThreshold: Float
    let localMinimaMs: [Double]
    let cumulativeEnergy: [Double]
}

private struct QuranComRecitationSegmentsResponse: Decodable {
    struct AudioFileObj: Decodable {
        let verse_key: String
        let url: String?
        let segments: [[Double]]?
    }
    struct PaginationObj: Decodable {
        let next_page: Int?
        let total_pages: Int?
    }
    let audio_files: [AudioFileObj]
    let pagination: PaginationObj?
}

private struct PersistedChapterSyncBundle: Codable, Sendable {
    var segmentsByAyah: [Int: [WordTimingSegment]]
    var audioURLByAyah: [Int: String]
}

@MainActor
final class QuranWordSyncEngine: ObservableObject {
    static let shared = QuranWordSyncEngine()

    @Published private(set) var revision: Int = 0

    // Key: "{reciterRaw}-{surah}" -> [ayahNumber: [WordTimingSegment]]
    private var memorySegments: [String: [Int: [WordTimingSegment]]] = [:]
    private var memoryAudioURLs: [String: [Int: String]] = [:]
    private var checkedDiskMisses: Set<String> = []
    private var inFlightPrefetches: [String: Task<Void, Never>] = [:]
    private var envelopeCache: [String: AcousticEnvelope] = [:]

    private let storageDirectory: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("WordSyncTimelines", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    /// Maps local QuranReciter enum to Quran.com v4 forced-alignment recitation IDs.
    static func quranComRecitationID(for reciter: QuranReciter) -> Int? {
        switch reciter {
        case .alafasy: return 7
        case .husary: return 6
        case .minshawy: return 9
        case .sudais: return 3
        case .abdulBasit: return 2
        case .ghamadi: return nil
        }
    }

    private func cacheKey(reciter: QuranReciter, surah: Int) -> String {
        "\(reciter.rawValue)-\(surah)"
    }

    // MARK: - Tier 1: Prefetch & Disk-Cache Forced-Alignment Segments + 1:1 Master Audio URLs

    private nonisolated static func resolveQuranComAudioURL(_ rawPath: String?) -> String? {
        guard let rawPath = rawPath?.trimmingCharacters(in: .whitespacesAndNewlines), !rawPath.isEmpty else {
            return nil
        }
        if rawPath.hasPrefix("http://") || rawPath.hasPrefix("https://") {
            return rawPath
        }
        if rawPath.hasPrefix("//") {
            return "https:\(rawPath)"
        }
        let clean = rawPath.hasPrefix("/") ? String(rawPath.dropFirst()) : rawPath
        return "https://verses.quran.com/\(clean)"
    }

    /// Returns the direct CDN #2 master MP3 URL (`verses.quran.com` or `everyayah.com`) matching the forced-alignment timeline.
    func directAlignedRemoteAudioURL(reciter: QuranReciter, surah: Int, ayah: Int) -> URL? {
        let key = cacheKey(reciter: reciter, surah: surah)
        if let map = memoryAudioURLs[key], let s = map[ayah], let u = URL(string: s) {
            return u
        }
        if !checkedDiskMisses.contains(key) {
            if let bundle = loadBundleFromDisk(key: key) {
                memorySegments[key] = bundle.segmentsByAyah
                memoryAudioURLs[key] = bundle.audioURLByAyah
                if let s = bundle.audioURLByAyah[ayah], let u = URL(string: s) {
                    return u
                }
            } else {
                checkedDiskMisses.insert(key)
            }
        }
        return reciter.audioURL(surah: surah, ayah: ayah)
    }

    /// Returns the Tier-1 Cloudflare Edge `HTTP 206` audio stream URL when healthy, or seamlessly returns CDN #2 (`directAlignedRemoteAudioURL`).
    func alignedRemoteAudioURL(reciter: QuranReciter, surah: Int, ayah: Int) -> URL? {
        guard let direct = directAlignedRemoteAudioURL(reciter: reciter, surah: surah, ayah: ayah) else {
            return nil
        }
        return QuranEdgeClient.shared.acceleratedAudioURL(for: direct)
    }

    func cachedRemoteSegments(reciter: QuranReciter, surah: Int, ayah: Int) -> [WordTimingSegment]? {
        let key = cacheKey(reciter: reciter, surah: surah)
        if let chapter = memorySegments[key] {
            return chapter[ayah]
        }
        if !checkedDiskMisses.contains(key) {
            if let bundle = loadBundleFromDisk(key: key) {
                memorySegments[key] = bundle.segmentsByAyah
                memoryAudioURLs[key] = bundle.audioURLByAyah
                return bundle.segmentsByAyah[ayah]
            } else {
                checkedDiskMisses.insert(key)
            }
        }
        return nil
    }

    func prefetchChapterSegments(reciter: QuranReciter, surah: Int) async {
        guard let recitationID = Self.quranComRecitationID(for: reciter) else { return }
        let key = cacheKey(reciter: reciter, surah: surah)
        if let mem = memorySegments[key], !mem.isEmpty, memoryAudioURLs[key] != nil { return }
        if !checkedDiskMisses.contains(key) {
            let diskURL = storageDirectory.appendingPathComponent("seg-v2-\(key).json")
            let diskBundle = await Task.detached(priority: .utility) { () -> PersistedChapterSyncBundle? in
                guard let data = try? Data(contentsOf: diskURL) else { return nil }
                return try? JSONDecoder().decode(PersistedChapterSyncBundle.self, from: data)
            }.value
            if let bundle = diskBundle, !bundle.segmentsByAyah.isEmpty {
                memorySegments[key] = bundle.segmentsByAyah
                memoryAudioURLs[key] = bundle.audioURLByAyah
                revision &+= 1
                return
            } else {
                checkedDiskMisses.insert(key)
            }
        }
        if let existingTask = inFlightPrefetches[key] {
            await existingTask.value
            return
        }

        let reciterRaw = reciter.rawValue
        let targetDiskURL = storageDirectory.appendingPathComponent("seg-v2-\(key).json")
        let task = Task { @MainActor in
            defer { inFlightPrefetches.removeValue(forKey: key) }
            let fetched = await Task.detached(priority: .utility) { () -> PersistedChapterSyncBundle? in
                // Tier 1A: Single-request Cloudflare Edge KV / Cache (`alquran-edge.ivanaffriandi.workers.dev`)
                if let edgePayload = await QuranEdgeClient.shared.fetchChapterQSync(reciterRaw: reciterRaw, surah: surah) {
                    var edgeSegs: [Int: [WordTimingSegment]] = [:]
                    var edgeURLs: [Int: String] = [:]
                    for (aKey, rawArr) in edgePayload.segmentsByAyah {
                        guard let aNum = Int(aKey) else { continue }
                        let parsed = Self.normalizeRawSegments(rawArr)
                        if !parsed.isEmpty {
                            edgeSegs[aNum] = parsed
                        }
                    }
                    for (aKey, urlStr) in edgePayload.audioURLByAyah {
                        if let aNum = Int(aKey), !urlStr.isEmpty {
                            edgeURLs[aNum] = urlStr
                        }
                    }
                    if !edgeSegs.isEmpty {
                        let bundle = PersistedChapterSyncBundle(segmentsByAyah: edgeSegs, audioURLByAyah: edgeURLs)
                        if let encoded = try? JSONEncoder().encode(bundle) {
                            try? encoded.write(to: targetDiskURL, options: .atomic)
                        }
                        return bundle
                    }
                }

                // Tier 1B (Auto-Failover CDN #2): Direct Quran.com v4 Recitations API
                do {
                    var combinedSegs: [Int: [WordTimingSegment]] = [:]
                    var combinedURLs: [Int: String] = [:]
                    var page = 1

                    while page <= 4 {
                        guard let url = URL(
                            string: "https://api.quran.com/api/v4/recitations/\(recitationID)/by_chapter/\(surah)?fields=segments&per_page=300&page=\(page)"
                        ) else { break }

                        var req = URLRequest(url: url)
                        req.timeoutInterval = 4.0
                        let (data, resp) = try await URLSession.shared.data(for: req)
                        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { break }
                        let decoded = try JSONDecoder().decode(QuranComRecitationSegmentsResponse.self, from: data)

                        for file in decoded.audio_files {
                            let parts = file.verse_key.split(separator: ":")
                            guard parts.count == 2, let aNum = Int(parts[1]) else { continue }
                            if let resolvedURL = Self.resolveQuranComAudioURL(file.url) {
                                combinedURLs[aNum] = resolvedURL
                            }
                            if let rawSegs = file.segments {
                                let parsed = Self.normalizeRawSegments(rawSegs)
                                if !parsed.isEmpty {
                                    combinedSegs[aNum] = parsed
                                }
                            }
                        }

                        if let next = decoded.pagination?.next_page, next > page {
                            page = next
                        } else {
                            break
                        }
                    }

                    guard !combinedSegs.isEmpty else { return nil }
                    let bundle = PersistedChapterSyncBundle(segmentsByAyah: combinedSegs, audioURLByAyah: combinedURLs)
                    if let encoded = try? JSONEncoder().encode(bundle) {
                        try? encoded.write(to: targetDiskURL, options: .atomic)
                    }
                    return bundle
                } catch {
                    return nil
                }
            }.value

            if let bundle = fetched {
                checkedDiskMisses.remove(key)
                memorySegments[key] = bundle.segmentsByAyah
                memoryAudioURLs[key] = bundle.audioURLByAyah
                revision &+= 1
            }
        }
        inFlightPrefetches[key] = task
        await task.value
    }

    private nonisolated static func normalizeRawSegments(_ raw: [[Double]]) -> [WordTimingSegment] {
        // Supports both [wordPos, startMs, endMs] and [wordIdx, wordPos, startMs, endMs] formats
        var byWord: [Int: (start: Double, end: Double)] = [:]
        for entry in raw {
            let wordPos: Int
            let startMs: Double
            let endMs: Double
            if entry.count >= 4 {
                wordPos = Int(entry[1].rounded())
                startMs = entry[2]
                endMs = entry[3]
            } else if entry.count == 3 {
                wordPos = Int(entry[0].rounded())
                startMs = entry[1]
                endMs = entry[2]
            } else {
                continue
            }
            guard wordPos >= 1, endMs > startMs else { continue }
            if let existing = byWord[wordPos] {
                byWord[wordPos] = (min(existing.start, startMs), max(existing.end, endMs))
            } else {
                byWord[wordPos] = (startMs, endMs)
            }
        }
        return byWord.keys.sorted().compactMap { pos in
            guard let span = byWord[pos] else { return nil }
            return WordTimingSegment(position: pos, startMs: span.start, endMs: span.end)
        }
    }

    private func loadBundleFromDisk(key: String) -> PersistedChapterSyncBundle? {
        let v2URL = storageDirectory.appendingPathComponent("seg-v2-\(key).json")
        if let data = try? Data(contentsOf: v2URL),
           let bundle = try? JSONDecoder().decode(PersistedChapterSyncBundle.self, from: data) {
            return bundle
        }
        return nil
    }

    private func saveBundleToDisk(key: String, bundle: PersistedChapterSyncBundle) {
        let v2URL = storageDirectory.appendingPathComponent("seg-v2-\(key).json")
        if let data = try? JSONEncoder().encode(bundle) {
            try? data.write(to: v2URL, options: .atomic)
        }
    }

    // MARK: - Build Best Available Ayah Timeline (Fuses Tier 1 + Tier 2 + Tier 3)

    func instantTimeline(
        reciter: QuranReciter,
        surah: Int,
        ayah: Int,
        arabicText: String,
        durationMs: Double? = nil
    ) -> AyahWordTimeline {
        let words = QuranWordByWordService.splitUthmaniWords(arabicText)
        guard !words.isEmpty else {
            return AyahWordTimeline(surah: surah, ayah: ayah, durationMs: durationMs ?? 3000, segments: [], source: .phonologicalInstant)
        }

        if let remote = cachedRemoteSegments(reciter: reciter, surah: surah, ayah: ayah), !remote.isEmpty {
            let totalMs = durationMs ?? max(1200, remote.last?.endMs ?? 3000)
            let aligned = Self.fitSegmentsToWordCount(remote, targetCount: words.count, totalDurationMs: totalMs)
            return AyahWordTimeline(surah: surah, ayah: ayah, durationMs: totalMs, segments: aligned, source: .forcedAlignedCalibrated)
        }

        let weights = Self.phonologicalWeights(words: words)
        let totalMorae = max(1.0, weights.reduce(0.0) { $0 + $1.wordWeight + $1.pauseAfterWeight })
        let estimatedDurationMs = durationMs ?? max(2200, totalMorae * 235.0)
        let segs = Self.buildWeightedSegments(weights: weights, startMs: 120, endMs: max(600, estimatedDurationMs - 140))
        return AyahWordTimeline(surah: surah, ayah: ayah, durationMs: estimatedDurationMs, segments: segs, source: .phonologicalInstant)
    }

    func buildCalibratedTimeline(
        reciter: QuranReciter,
        surah: Int,
        ayah: Int,
        arabicText: String,
        localMP3URL: URL?,
        fallbackDurationMs: Double
    ) async -> AyahWordTimeline {
        let words = QuranWordByWordService.splitUthmaniWords(arabicText)
        guard !words.isEmpty else {
            return AyahWordTimeline(surah: surah, ayah: ayah, durationMs: fallbackDurationMs, segments: [], source: .phonologicalInstant)
        }

        let remote = cachedRemoteSegments(reciter: reciter, surah: surah, ayah: ayah)
        var envelope: AcousticEnvelope? = nil
        if let localMP3URL, FileManager.default.fileExists(atPath: localMP3URL.path) {
            let eKey = localMP3URL.path
            if let cached = envelopeCache[eKey] {
                envelope = cached
            } else {
                let analyzed = await Self.analyzeLocalMP3(url: localMP3URL)
                if let analyzed {
                    if envelopeCache.count > 48 { envelopeCache.removeAll(keepingCapacity: true) }
                    envelopeCache[eKey] = analyzed
                    envelope = analyzed
                }
            }
        }

        let resolvedDuration = max(800, envelope?.totalDurationMs ?? fallbackDurationMs)

        // Fuse Tier-1 forced-alignment segments with Tier-2 exact PCM speech bounds & dip snapping
        if let remote, !remote.isEmpty {
            let rawFitted = Self.fitSegmentsToWordCount(remote, targetCount: words.count, totalDurationMs: resolvedDuration)
            if let env = envelope {
                let calibrated = Self.calibrateForcedSegments(rawFitted, to: env)
                return AyahWordTimeline(
                    surah: surah,
                    ayah: ayah,
                    durationMs: resolvedDuration,
                    segments: calibrated,
                    source: .forcedAlignedCalibrated
                )
            }
            return AyahWordTimeline(
                surah: surah,
                ayah: ayah,
                durationMs: resolvedDuration,
                segments: rawFitted,
                source: .forcedAlignedCalibrated
            )
        }

        // Fuse Tier-2 PCM voiced-energy cumulative curve with Tier-3 Tajwid phonological mora weights
        let weights = Self.phonologicalWeights(words: words)
        if let env = envelope {
            let dspSegs = Self.buildAcousticProsodicSegments(weights: weights, envelope: env)
            return AyahWordTimeline(
                surah: surah,
                ayah: ayah,
                durationMs: resolvedDuration,
                segments: dspSegs,
                source: .acousticProsodicDSP
            )
        }

        let fallbackSegs = Self.buildWeightedSegments(
            weights: weights,
            startMs: 120,
            endMs: max(600, resolvedDuration - 140)
        )
        return AyahWordTimeline(
            surah: surah,
            ayah: ayah,
            durationMs: resolvedDuration,
            segments: fallbackSegs,
            source: .phonologicalInstant
        )
    }

    // MARK: - Binary Search Active Word & Sub-Word Progressive Fill Lookup

    nonisolated static func wordPosition(at timeMs: Double, in timeline: AyahWordTimeline) -> Int? {
        wordProgress(at: timeMs, in: timeline)?.position
    }

    /// Returns both the 1-indexed active word position and its continuous `0.0...1.0` intra-word fill fraction matching exact recitation tempo.
    nonisolated static func wordProgress(at timeMs: Double, in timeline: AyahWordTimeline) -> (position: Int, fill: Double)? {
        let segs = timeline.segments
        guard !segs.isEmpty else { return nil }
        if timeMs <= segs[0].startMs {
            return (segs[0].position, 0.0)
        }
        if timeMs >= segs[segs.count - 1].endMs {
            return (segs[segs.count - 1].position, 1.0)
        }

        var lo = 0
        var hi = segs.count - 1
        while lo <= hi {
            let mid = (lo + hi) >> 1
            let s = segs[mid]
            if timeMs < s.startMs {
                hi = mid - 1
            } else if timeMs > s.endMs {
                lo = mid + 1
            } else {
                let span = max(55.0, s.endMs - s.startMs)
                let fill = min(1.0, max(0.0, (timeMs - s.startMs) / span))
                return (s.position, fill)
            }
        }
        let settledIdx = max(0, min(segs.count - 1, hi))
        return (segs[settledIdx].position, 1.0)
    }

    // MARK: - Tier 2: On-Device AVAssetReader 16 kHz Mono PCM Acoustic Analyzer

    nonisolated static func analyzeLocalMP3(url: URL) async -> AcousticEnvelope? {
        await Task.detached(priority: .userInitiated) { () -> AcousticEnvelope? in
            let asset = AVURLAsset(url: url)
            guard let track = (try? await asset.loadTracks(withMediaType: .audio))?.first,
                  let reader = try? AVAssetReader(asset: asset) else {
                return nil
            }

            let sampleRate: Double = 16_000
            let samplesPerFrame = 160 // 10ms RMS frames
            let frameMs = 10.0
            let outputSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: sampleRate,
                AVNumberOfChannelsKey: 1,
                AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsFloatKey: false,
                AVLinearPCMIsBigEndianKey: false,
                AVLinearPCMIsNonInterleaved: false
            ]

            let output = AVAssetReaderTrackOutput(track: track, outputSettings: outputSettings)
            output.alwaysCopiesSampleData = false
            guard reader.canAdd(output) else { return nil }
            reader.add(output)
            guard reader.startReading() else { return nil }

            var rawRMS: [Float] = []
            rawRMS.reserveCapacity(1200)
            var sumSq: Double = 0
            var countInFrame = 0

            while let sampleBuffer = output.copyNextSampleBuffer() {
                guard let block = CMSampleBufferGetDataBuffer(sampleBuffer) else { continue }
                var length = 0
                var dataPointer: UnsafeMutablePointer<Int8>?
                let status = CMBlockBufferGetDataPointer(
                    block,
                    atOffset: 0,
                    lengthAtOffsetOut: nil,
                    totalLengthOut: &length,
                    dataPointerOut: &dataPointer
                )
                guard status == kCMBlockBufferNoErr, let ptr = dataPointer, length >= 2 else { continue }
                let sampleCount = length / 2
                ptr.withMemoryRebound(to: Int16.self, capacity: sampleCount) { pcm in
                    for i in 0..<sampleCount {
                        let s = Double(pcm[i]) / 32768.0
                        sumSq += s * s
                        countInFrame += 1
                        if countInFrame == samplesPerFrame {
                            rawRMS.append(Float(sqrt(sumSq / Double(samplesPerFrame))))
                            sumSq = 0
                            countInFrame = 0
                        }
                    }
                }
            }
            if countInFrame > 0 {
                rawRMS.append(Float(sqrt(sumSq / Double(countInFrame))))
            }

            guard rawRMS.count >= 20 else { return nil }

            // 3-tap smooth for stable envelope valleys
            var smooth = rawRMS
            for i in 1..<(rawRMS.count - 1) {
                smooth[i] = (rawRMS[i - 1] + rawRMS[i] * 2.0 + rawRMS[i + 1]) * 0.25
            }

            let sorted = smooth.sorted()
            let noiseFloor = sorted[min(sorted.count - 1, max(0, Int(Double(sorted.count) * 0.12)))]
            let peak = sorted[min(sorted.count - 1, max(0, Int(Double(sorted.count) * 0.96)))]
            let dynamicRange = max(0.004, peak - noiseFloor)
            let voiceThreshold = noiseFloor + dynamicRange * 0.13

            let firstVoicedIdx = smooth.firstIndex(where: { $0 >= voiceThreshold }) ?? 0
            let lastVoicedIdx = smooth.lastIndex(where: { $0 >= voiceThreshold }) ?? (smooth.count - 1)
            let totalMs = Double(smooth.count) * frameMs
            let speechStartMs = max(0, Double(firstVoicedIdx) * frameMs)
            let speechEndMs = min(totalMs, Double(max(firstVoicedIdx + 10, lastVoicedIdx + 1)) * frameMs)

            // Collect local RMS minima inside voiced span for boundary snapping
            var minimaMs: [Double] = []
            let minGapFrames = 11 // 110ms spacing
            var lastMinFrame = -minGapFrames
            let dipThreshold = noiseFloor + dynamicRange * 0.42
            if lastVoicedIdx > firstVoicedIdx + 8 {
                for i in (firstVoicedIdx + 4)..<(lastVoicedIdx - 4) {
                    if i - lastMinFrame < minGapFrames { continue }
                    let v = smooth[i]
                    if v <= dipThreshold && v <= smooth[i - 1] && v <= smooth[i + 1]
                        && v <= smooth[i - 2] && v <= smooth[i + 2] {
                        minimaMs.append(Double(i) * frameMs)
                        lastMinFrame = i
                    }
                }
            }

            // Build cumulative voiced-activity curve across the entire file
            var cumulative: [Double] = Array(repeating: 0, count: smooth.count + 1)
            for i in 0..<smooth.count {
                let activity: Double
                if i < firstVoicedIdx || i > lastVoicedIdx {
                    activity = 0
                } else {
                    let excess = Double(max(0, smooth[i] - noiseFloor))
                    let voiced = smooth[i] >= voiceThreshold ? 1.0 : 0.18
                    activity = 0.28 * voiced + 0.72 * min(1.8, excess / Double(max(0.01, dynamicRange * 0.45)))
                }
                cumulative[i + 1] = cumulative[i] + activity
            }

            return AcousticEnvelope(
                frameMs: frameMs,
                rmsFrames: smooth,
                speechStartMs: speechStartMs,
                speechEndMs: speechEndMs,
                totalDurationMs: totalMs,
                noiseFloor: noiseFloor,
                voiceThreshold: voiceThreshold,
                localMinimaMs: minimaMs,
                cumulativeEnergy: cumulative
            )
        }.value
    }

    private nonisolated static func fitSegmentsToWordCount(
        _ segs: [WordTimingSegment],
        targetCount: Int,
        totalDurationMs: Double
    ) -> [WordTimingSegment] {
        guard !segs.isEmpty, targetCount > 0 else { return segs }
        let sorted = segs.sorted { $0.position < $1.position }
        let rawLastEnd = max(200, sorted.last!.endMs)

        // Only scale timestamps proportionally if actual AVPlayerItem duration differs materially from segment track
        let scale: Double = {
            if totalDurationMs > 300 && rawLastEnd > totalDurationMs + 120 {
                return totalDurationMs / rawLastEnd
            }
            return 1.0
        }()

        if sorted.count == targetCount {
            return sorted.enumerated().map { idx, s in
                let t0 = s.startMs * scale
                let t1 = max(t0 + 50, s.endMs * scale)
                return WordTimingSegment(position: idx + 1, startMs: t0, endMs: t1)
            }
        }

        // Piecewise-monotonic interpolation through the ACTUAL forced-aligned timestamps (preserves Madd, Ghunnah & breath pauses!)
        let srcCount = Double(sorted.count)
        let dstCount = Double(targetCount)

        func timeAtFractionalWord(_ u: Double) -> Double {
            let clamped = min(srcCount, max(0.0, u))
            if clamped <= 0.0 { return sorted[0].startMs * scale }
            if clamped >= srcCount { return sorted[sorted.count - 1].endMs * scale }
            let k = min(sorted.count - 1, Int(clamped.rounded(.down)))
            let frac = clamped - Double(k)
            let s0 = sorted[k].startMs * scale
            let e0 = sorted[k].endMs * scale
            let nextStart = (k + 1 < sorted.count) ? (sorted[k + 1].startMs * scale) : e0
            let boundaryEnd = max(e0, (e0 + nextStart) * 0.5)
            return s0 + frac * (boundaryEnd - s0)
        }

        return (0..<targetCount).map { idx in
            let t0 = timeAtFractionalWord(Double(idx) * srcCount / dstCount)
            let t1 = timeAtFractionalWord(Double(idx + 1) * srcCount / dstCount)
            return WordTimingSegment(position: idx + 1, startMs: t0, endMs: max(t0 + 55, t1))
        }
    }

    private nonisolated static func calibrateForcedSegments(
        _ segs: [WordTimingSegment],
        to env: AcousticEnvelope
    ) -> [WordTimingSegment] {
        guard !segs.isEmpty else { return segs }
        let rawStart = segs[0].startMs
        let rawEnd = max(rawStart + 250, segs[segs.count - 1].endMs)
        let rawSpan = max(250, rawEnd - rawStart)
        let envSpan = max(250, env.speechEndMs - env.speechStartMs)

        // Check if scaling correction is meaningful (keeps exact alignment if already matched within 12%)
        let scale = envSpan / rawSpan
        let shouldAffine = abs(rawStart - env.speechStartMs) > 180 || scale < 0.86 || scale > 1.16

        var mapped: [WordTimingSegment] = segs.map { seg in
            if shouldAffine {
                let s = env.speechStartMs + ((seg.startMs - rawStart) / rawSpan) * envSpan
                let e = env.speechStartMs + ((seg.endMs - rawStart) / rawSpan) * envSpan
                return WordTimingSegment(position: seg.position, startMs: max(0, s), endMs: min(env.totalDurationMs, max(s + 55, e)))
            }
            return seg
        }

        // Gently snap interior word boundaries within ±75ms to the nearest acoustic RMS energy valley
        guard mapped.count > 1, !env.localMinimaMs.isEmpty else { return mapped }
        for i in 0..<(mapped.count - 1) {
            let boundary = mapped[i].endMs
            if let dip = env.localMinimaMs.min(by: { abs($0 - boundary) < abs($1 - boundary) }),
               abs(dip - boundary) <= 75,
               dip > mapped[i].startMs + 80,
               dip < mapped[i + 1].endMs - 80 {
                mapped[i] = WordTimingSegment(position: mapped[i].position, startMs: mapped[i].startMs, endMs: dip)
                mapped[i + 1] = WordTimingSegment(position: mapped[i + 1].position, startMs: dip, endMs: mapped[i + 1].endMs)
            }
        }
        return mapped
    }

    private nonisolated static func buildAcousticProsodicSegments(
        weights: [(wordWeight: Double, pauseAfterWeight: Double)],
        envelope env: AcousticEnvelope
    ) -> [WordTimingSegment] {
        guard !weights.isEmpty else { return [] }
        let totalEnergy = env.cumulativeEnergy.last ?? 0
        guard totalEnergy > 0.01 else {
            return buildWeightedSegments(weights: weights, startMs: env.speechStartMs, endMs: env.speechEndMs)
        }

        let totalWeight = max(1.0, weights.reduce(0.0) { $0 + $1.wordWeight + $1.pauseAfterWeight })
        var cursorWeight: Double = 0
        var boundariesMs: [Double] = [env.speechStartMs]
        var frameIdxCursor = 0

        for idx in 0..<weights.count {
            cursorWeight += weights[idx].wordWeight
            let targetFraction = min(1.0, cursorWeight / totalWeight)
            let targetEnergy = targetFraction * totalEnergy

            while frameIdxCursor < env.cumulativeEnergy.count - 1 && env.cumulativeEnergy[frameIdxCursor] < targetEnergy {
                frameIdxCursor += 1
            }
            var tMs = Double(frameIdxCursor) * env.frameMs
            // Snap interior boundary within ±65ms to nearest RMS dip for organic inter-word lock
            if idx < weights.count - 1,
               let dip = env.localMinimaMs.min(by: { abs($0 - tMs) < abs($1 - tMs) }),
               abs(dip - tMs) <= 65,
               dip > boundariesMs.last! + 90 {
                tMs = dip
            }
            let minNext = boundariesMs.last! + 80
            boundariesMs.append(min(env.speechEndMs, max(minNext, tMs)))
            cursorWeight += weights[idx].pauseAfterWeight
        }

        if let last = boundariesMs.last, last < env.speechEndMs {
            boundariesMs[boundariesMs.count - 1] = env.speechEndMs
        }

        return (0..<weights.count).map { idx in
            let s = boundariesMs[idx]
            let e = max(s + 60, boundariesMs[idx + 1])
            return WordTimingSegment(position: idx + 1, startMs: s, endMs: e)
        }
    }

    private nonisolated static func buildWeightedSegments(
        weights: [(wordWeight: Double, pauseAfterWeight: Double)],
        startMs: Double,
        endMs: Double
    ) -> [WordTimingSegment] {
        guard !weights.isEmpty else { return [] }
        let span = max(400, endMs - startMs)
        let total = max(1.0, weights.reduce(0.0) { $0 + $1.wordWeight + $1.pauseAfterWeight })
        var cursor = startMs
        var out: [WordTimingSegment] = []

        for (idx, w) in weights.enumerated() {
            let wordDur = (w.wordWeight / total) * span
            let pauseDur = (w.pauseAfterWeight / total) * span
            let segEnd = (idx == weights.count - 1) ? endMs : (cursor + wordDur)
            out.append(WordTimingSegment(position: idx + 1, startMs: cursor, endMs: max(cursor + 60, segEnd)))
            cursor = segEnd + pauseDur
        }
        return out
    }

    // MARK: - Tier 3: Uthmani Tajwid Phonological Mora Estimator

    nonisolated static func phonologicalWeights(words: [String]) -> [(wordWeight: Double, pauseAfterWeight: Double)] {
        let count = words.count
        return words.enumerated().map { idx, word in
            let scalars = Array(word.unicodeScalars)
            var morae: Double = 0
            var hasPauseMark = false

            var i = 0
            while i < scalars.count {
                let v = scalars[i].value
                let isDiacritic = (v >= 0x064B && v <= 0x065F) || v == 0x0670 || (v >= 0x06D6 && v <= 0x06ED)
                if v >= 0x06D6 && v <= 0x06DC {
                    hasPauseMark = true
                }
                if isDiacritic {
                    i += 1
                    continue
                }
                // Check attached diacritics following this base consonant
                var hasFatha = false
                var hasDamma = false
                var hasKasra = false
                var hasTanwin = false
                var hasSukun = false
                var hasShaddah = false
                var hasMaddah = false
                var hasDaggerAlif = false

                var j = i + 1
                while j < scalars.count {
                    let dv = scalars[j].value
                    switch dv {
                    case 0x064E: hasFatha = true
                    case 0x064F: hasDamma = true
                    case 0x0650: hasKasra = true
                    case 0x064B, 0x064C, 0x064D: hasTanwin = true
                    case 0x0652, 0x06E1: hasSukun = true
                    case 0x0651: hasShaddah = true
                    case 0x0653: hasMaddah = true
                    case 0x0670, 0x06E5, 0x06E6: hasDaggerAlif = true
                    case 0x06D6...0x06DC: hasPauseMark = true
                    default: break
                    }
                    if (dv >= 0x064B && dv <= 0x065F) || dv == 0x0670 || (dv >= 0x06D6 && dv <= 0x06ED) {
                        j += 1
                    } else {
                        break
                    }
                }

                // Muqatta'at (opening disconnected letters bearing maddah, e.g., الٓمٓ)
                if hasMaddah && words.count <= 2 && scalars.count <= 9 {
                    morae += 5.8
                } else if hasMaddah {
                    morae += (hasShaddah || hasSukun) ? 5.2 : 4.2
                } else if hasDaggerAlif {
                    morae += 2.2
                } else if (v == 0x0646 || v == 0x0645) && hasShaddah {
                    // Ghunnah on Nun/Mim Mushaddadah
                    morae += 2.45
                } else if hasTanwin {
                    morae += 1.65
                } else if hasShaddah {
                    morae += 1.75
                } else if hasSukun {
                    morae += 0.60
                } else if hasFatha || hasDamma || hasKasra {
                    morae += 1.05
                } else if v == 0x0627 || v == 0x0648 || v == 0x064A || v == 0x0649 {
                    // Natural Madd (Alif / Waw / Ya)
                    morae += 1.65
                } else if v == 0x0671 {
                    // Hamzatul Wasl (often silent mid-sentence)
                    morae += (idx == 0 ? 0.9 : 0.15)
                }

                i = j
            }

            // Final word of an ayah carries natural Mad 'Arid Lissukun lengthening
            if idx == count - 1 {
                morae += 2.2
            }
            let clamped = max(1.1, morae)
            let pauseWeight = hasPauseMark ? 1.7 : 0.0
            return (clamped, pauseWeight)
        }
    }

    // MARK: - Monotonic Keyword Translation Progressive Span Aligner

    nonisolated static func translationActiveUTF16Range(
        fullTranslation: String,
        words: [QuranWordItem],
        activeWordPosition: Int
    ) -> NSRange? {
        guard activeWordPosition >= 1, !words.isEmpty else { return nil }
        let tokens = fullTranslation.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
        guard !tokens.isEmpty else { return nil }

        let (clampedStart, clampedEnd) = resolveTranslationTokenBounds(
            tokens: tokens,
            words: words,
            activeWordPosition: activeWordPosition
        )

        var utf16Cursor = 0
        var rangeStart = 0
        var rangeEnd = 0
        for (i, tok) in tokens.enumerated() {
            if i == clampedStart {
                rangeStart = utf16Cursor
            }
            utf16Cursor += tok.utf16.count
            if i == clampedEnd - 1 {
                rangeEnd = utf16Cursor
                break
            }
            if i < tokens.count - 1 {
                utf16Cursor += 1
            }
        }
        guard rangeEnd > rangeStart else { return nil }
        return NSRange(location: rangeStart, length: rangeEnd - rangeStart)
    }

    private nonisolated static func resolveTranslationTokenBounds(
        tokens: [String],
        words: [QuranWordItem],
        activeWordPosition: Int
    ) -> (start: Int, end: Int) {
        let wordCount = words.count
        let tokenCount = tokens.count
        let normalizedTokens = tokens.map { cleanKeyword($0) }
        var anchors: [(wordIdx: Int, tokenIdx: Int)] = []
        var searchStart = 0

        for (wIdx, w) in words.enumerated() {
            let glossWords = w.translation
                .lowercased()
                .split(whereSeparator: { !$0.isLetter })
                .map(String.init)
                .filter { $0.count >= 3 && !stopWords.contains($0) }

            guard !glossWords.isEmpty else { continue }
            var foundIdx: Int? = nil
            let lookAhead = min(tokenCount, searchStart + max(5, Int(ceil(Double(tokenCount) / Double(max(1, wordCount)))) + 4))
            for tIdx in searchStart..<lookAhead {
                let tok = normalizedTokens[tIdx]
                if tok.count >= 3 && glossWords.contains(where: { tok == $0 || (tok.count >= 4 && $0.count >= 4 && (tok.hasPrefix($0.prefix(4)) || $0.hasPrefix(tok.prefix(4)))) }) {
                    foundIdx = tIdx
                    break
                }
            }
            if let hit = foundIdx {
                anchors.append((wIdx, hit))
                searchStart = hit + 1
            }
        }

        let activeIdx = min(wordCount - 1, max(0, activeWordPosition - 1))

        func tokenIndexForWord(_ wIdx: Int) -> Double {
            if let exact = anchors.first(where: { $0.wordIdx == wIdx }) {
                return Double(exact.tokenIdx)
            }
            let prev = anchors.last(where: { $0.wordIdx < wIdx })
            let next = anchors.first(where: { $0.wordIdx > wIdx })
            if let prev, let next {
                let frac = Double(wIdx - prev.wordIdx) / Double(max(1, next.wordIdx - prev.wordIdx))
                return Double(prev.tokenIdx) + frac * Double(next.tokenIdx - prev.tokenIdx)
            } else if let prev {
                let frac = Double(wIdx - prev.wordIdx) / Double(max(1, wordCount - prev.wordIdx))
                return Double(prev.tokenIdx) + frac * Double(max(1, tokenCount - 1 - prev.tokenIdx))
            } else if let next {
                let frac = Double(wIdx) / Double(max(1, next.wordIdx))
                return frac * Double(next.tokenIdx)
            } else {
                return (Double(wIdx) / Double(max(1, wordCount))) * Double(tokenCount)
            }
        }

        let startTok = Int(floor(tokenIndexForWord(activeIdx)))
        let nextWordTok = (activeIdx + 1 < wordCount) ? Int(ceil(tokenIndexForWord(activeIdx + 1))) : tokenCount
        let clampedStart = min(tokenCount - 1, max(0, startTok))
        let clampedEnd = min(tokenCount, max(clampedStart + 1, nextWordTok))
        return (clampedStart, clampedEnd)
    }

    nonisolated static func alignedTranslationAttributedString(
        fullTranslation: String,
        words: [QuranWordItem],
        activeWordPosition: Int?,
        primaryInk: Color,
        secondaryInk: Color,
        accent: Color,
        isDark: Bool,
        fontSize: Double,
        isArabicHidden: Bool = false
    ) -> AttributedString {
        let baseFont = Font.system(size: fontSize, weight: .regular)

        guard let activePos = activeWordPosition, activePos >= 1, !words.isEmpty else {
            var plain = AttributedString(fullTranslation)
            plain.font = baseFont
            plain.foregroundColor = isArabicHidden ? primaryInk.opacity(0.93) : secondaryInk
            return plain
        }

        let tokens = fullTranslation.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
        guard !tokens.isEmpty else {
            var plain = AttributedString(fullTranslation)
            plain.font = baseFont
            plain.foregroundColor = secondaryInk
            return plain
        }

        let (clampedStart, clampedEnd) = resolveTranslationTokenBounds(
            tokens: tokens,
            words: words,
            activeWordPosition: activePos
        )

        var out = AttributedString()
        for (i, tok) in tokens.enumerated() {
            var run = AttributedString(tok)
            run.font = baseFont
            if i < clampedStart {
                run.foregroundColor = isArabicHidden ? primaryInk.opacity(0.94) : primaryInk.opacity(isDark ? 0.88 : 0.84)
            } else if i >= clampedStart && i < clampedEnd {
                run.foregroundColor = accent
            } else {
                run.foregroundColor = isArabicHidden ? primaryInk.opacity(0.38) : secondaryInk.opacity(0.45)
            }
            out.append(run)

            if i < tokens.count - 1 {
                var sp = AttributedString(" ")
                sp.font = baseFont
                out.append(sp)
            }
        }
        return out
    }

    private nonisolated static func cleanKeyword(_ raw: String) -> String {
        raw.lowercased().filter { $0.isLetter }
    }

    private nonisolated static let stopWords: Set<String> = [
        "the", "and", "for", "that", "this", "with", "from", "into", "upon", "not", "who",
        "yang", "dan", "dari", "pada", "untuk", "dengan", "akan", "tidak", "ini", "itu", "kepada", "dalam"
    ]
}

