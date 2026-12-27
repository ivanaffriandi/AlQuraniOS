import SwiftUI
import UIKit
import PhotosUI
import AVFoundation

// MARK: - Automatic Qur'an Verse Cross-Link Detection & Quick Preview Drawer + 60fps Voice Note Recorder Engine

struct JournalVerseCrossLink: Identifiable, Equatable, Hashable {
    let surahNumber: Int
    let surahName: String
    let startAyah: Int
    let endAyah: Int

    var id: String { "\(surahNumber):\(startAyah)-\(endAyah)" }

    var referenceCode: String {
        startAyah == endAyah ? "\(surahNumber):\(startAyah)" : "\(surahNumber):\(startAyah)-\(endAyah)"
    }

    var badgeLabel: String {
        "\(surahName) · \(referenceCode)"
    }
}

private final class CachedCrossLinksBox: NSObject {
    let links: [JournalVerseCrossLink]
    init(_ links: [JournalVerseCrossLink]) { self.links = links }
}

@MainActor
private enum JournalVerseCrossLinkDetector {
    private static let cache: NSCache<NSString, CachedCrossLinksBox> = {
        let c = NSCache<NSString, CachedCrossLinksBox>()
        c.countLimit = 320
        return c
    }()

    private static let regex: NSRegularExpression? = {
        // Group 1: optional explicit QS prefix; Group 2: surah (no leading 0); Group 3: start ayah (no leading 0); Group 4: optional end ayah
        let pattern = #"(?i)(\bQS\.?\s*)?\b([1-9]\d{0,2})\s*:\s*([1-9]\d{0,2})(?:\s*[-–—]\s*([1-9]\d{0,2}))?\b"#
        return try? NSRegularExpression(pattern: pattern, options: [])
    }()

    private static let clockSuffixWords = ["am", "pm", "wib", "wita", "wit", "utc", "gmt"]

    static func detect(in text: String, repository: QuranRepository, limit: Int = 6) -> [JournalVerseCrossLink] {
        guard text.contains(":"), !repository.surahs.isEmpty else { return [] }
        let cacheKey = "\(text.hashValue)-\(text.count)-\(limit)" as NSString
        if let hit = cache.object(forKey: cacheKey) {
            return hit.links
        }

        guard let regex else { return [] }
        let ns = text as NSString
        let fullLen = ns.length
        let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: fullLen))
        if matches.isEmpty {
            cache.setObject(CachedCrossLinksBox([]), forKey: cacheKey)
            return []
        }

        var results: [JournalVerseCrossLink] = []
        var seen = Set<String>()

        for match in matches {
            let hasExplicitQS = match.range(at: 1).location != NSNotFound
            let surahRange = match.range(at: 2)
            let startRange = match.range(at: 3)
            guard surahRange.location != NSNotFound, startRange.location != NSNotFound else { continue }

            if !hasExplicitQS {
                // Reject sub-parts of HH:MM:SS timestamps, URLs (// or /), or leading-zero hours like 08:30
                if surahRange.location > 0 {
                    let prevChar = ns.substring(with: NSRange(location: surahRange.location - 1, length: 1))
                    if prevChar == ":" || prevChar == "/" || prevChar == "0" {
                        continue
                    }
                }
                let matchEnd = match.range.location + match.range.length
                if matchEnd < fullLen {
                    let nextChar = ns.substring(with: NSRange(location: matchEnd, length: 1))
                    if nextChar == ":" { continue }

                    let tailLen = min(10, fullLen - matchEnd)
                    let tail = ns.substring(with: NSRange(location: matchEnd, length: tailLen))
                        .trimmingCharacters(in: .whitespaces)
                        .lowercased()
                    if clockSuffixWords.contains(where: { word in
                        tail.hasPrefix(word) && (tail.count == word.count || !(tail.dropFirst(word.count).first?.isLetter ?? false))
                    }) {
                        continue
                    }
                }
            }

            guard let sNum = Int(ns.substring(with: surahRange)),
                  (1...114).contains(sNum),
                  let surah = repository.surah(sNum),
                  let aStart = Int(ns.substring(with: startRange)),
                  aStart >= 1, aStart <= surah.ayahCount else {
                continue
            }

            var aEnd = aStart
            let endRange = match.range(at: 4)
            if endRange.location != NSNotFound,
               let parsedEnd = Int(ns.substring(with: endRange)) {
                guard parsedEnd >= aStart, parsedEnd <= surah.ayahCount else { continue }
                aEnd = parsedEnd
            }

            let link = JournalVerseCrossLink(
                surahNumber: sNum,
                surahName: surah.name,
                startAyah: aStart,
                endAyah: aEnd
            )
            if seen.insert(link.id).inserted {
                results.append(link)
                if results.count >= limit { break }
            }
        }

        cache.setObject(CachedCrossLinksBox(results), forKey: cacheKey)
        return results
    }
}

private struct JournalVerseCrossLinkBadgeStrip: View {
    let links: [JournalVerseCrossLink]
    let accent: Color
    let isDark: Bool
    let onTap: (JournalVerseCrossLink) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(links) { link in
                    Button {
                        QuranHaptics.selection()
                        onTap(link)
                    } label: {
                        HStack(spacing: 4.5) {
                            Image(systemName: "book.closed.fill")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text(link.badgeLabel)
                                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                .lineLimit(1)
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 8.5, weight: .bold))
                                .opacity(0.82)
                        }
                        .foregroundStyle(accent)
                        .padding(.horizontal, 9.5)
                        .frame(height: 23)
                        .background(accent.opacity(isDark ? 0.21 : 0.12), in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(accent.opacity(isDark ? 0.36 : 0.22), lineWidth: 0.75)
                        )
                    }
                    .quranLiquidPress(intensity: 1.15)
                }
            }
            .padding(.vertical, 2)
        }
        .scrollClipDisabled()
    }
}

private struct JournalVerseQuickPreviewSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss

    let link: JournalVerseCrossLink
    var onEmbedQuote: ((QuotedVerse) -> Void)? = nil
    var onBeforeJumpToMushaf: (() -> Void)? = nil

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: "QS. \(link.badgeLabel)",
                onClose: { dismiss() }
            )
        } content: {
            if let surah = repository.surah(link.surahNumber) {
                let quote = QuotedVerse(surah: surah, startAyah: link.startAyah, endAyah: link.endAyah)
                let isThisPlaying = audio.currentSurahNumber == surah.number
                    && audio.currentAyahNumber == link.startAyah
                    && (audio.isPlaying || audio.isBuffering)

                VStack(alignment: .leading, spacing: 14) {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 12) {
                            QuranArabicText(
                                text: quote.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: 22),
                                color: t.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8),
                                lineLimit: nil
                            )
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .background(
                                t.insetSurface.opacity(isDark ? 0.65 : 0.78),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )

                            Text(quote.translation(for: lang))
                                .font(.system(size: 13.5))
                                .foregroundStyle(t.primaryInk.opacity(isDark ? 0.90 : 0.84))
                                .lineSpacing(3.6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .frame(maxHeight: 280)

                    HStack(spacing: 8) {
                        Button {
                            guard !store.hifzBlurMode.isActive else { return }
                            QuranHaptics.selection()
                            if audio.currentSurahNumber == surah.number && audio.currentAyahNumber == link.startAyah {
                                audio.togglePlayPause()
                            } else {
                                audio.play(surah: surah.number, ayah: link.startAyah)
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: (isThisPlaying && !store.hifzBlurMode.isActive) ? "pause.fill" : "play.fill")
                                    .font(.system(size: 11.5, weight: .bold))
                                Text(
                                    (isThisPlaying && !store.hifzBlurMode.isActive)
                                        ? L.m(lang, en: "Pause", id: "Jeda", nl: "Pauze", fr: "Pause", de: "Pause", zh: "暂停", ja: "一時停止")
                                        : L.m(lang, en: "Listen", id: "Dengar", nl: "Luister", fr: "Écouter", de: "Anhören", zh: "聆听", ja: "再生")
                                )
                                .font(.system(size: 12.5, weight: .semibold))
                                .lineLimit(1)
                            }
                            .foregroundStyle(t.primaryInk)
                            .padding(.horizontal, 13)
                            .frame(height: 38)
                            .background(t.elevatedSurface, in: Capsule(style: .continuous))
                            .overlay(Capsule(style: .continuous).strokeBorder(t.hairline, lineWidth: 0.8))
                        }
                        .quranLiquidPress(intensity: 1.15)
                        .disabled(store.hifzBlurMode.isActive)
                        .opacity(store.hifzBlurMode.isActive ? 0.38 : 1.0)

                        if let onEmbedQuote {
                            Button {
                                QuranHaptics.success()
                                onEmbedQuote(quote)
                                dismiss()
                            } label: {
                                HStack(spacing: 5.5) {
                                    Image(systemName: "quote.opening")
                                        .font(.system(size: 11, weight: .bold))
                                    Text(L.m(lang, en: "Embed", id: "Kutip", nl: "Invoegen", fr: "Citer", de: "Zitieren", zh: "引用", ja: "引用"))
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .lineLimit(1)
                                }
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 13)
                                .frame(height: 38)
                                .background(t.accent.opacity(isDark ? 0.20 : 0.12), in: Capsule(style: .continuous))
                                .overlay(Capsule(style: .continuous).strokeBorder(t.accent.opacity(0.32), lineWidth: 0.8))
                            }
                            .quranLiquidPress(intensity: 1.15)
                        }

                        Spacer(minLength: 0)

                        Button {
                            QuranHaptics.light()
                            onBeforeJumpToMushaf?()
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                                store.openSurah(surah.number, ayah: link.startAyah, page: quote.page)
                            }
                        } label: {
                            HStack(spacing: 5.5) {
                                Text(L.m(lang, en: "Open Verse", id: "Buka Ayat", nl: "Open vers", fr: "Ouvrir", de: "Vers öffnen", zh: "打开经文", ja: "節を開く"))
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .lineLimit(1)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 10.5, weight: .bold))
                            }
                            .foregroundStyle(t.primaryButtonLabel)
                            .padding(.horizontal, 15)
                            .frame(height: 38)
                            .background(t.accent, in: Capsule(style: .continuous))
                        }
                        .quranLiquidPress(intensity: 1.15)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 2)
                .padding(.bottom, 16)
            }
        }
    }
}

@MainActor
private final class JournalVoiceNoteEngine: NSObject, ObservableObject {
    static let barCount: Int = 44

    @Published private(set) var isRecording: Bool = false
    @Published private(set) var elapsedSeconds: Double = 0
    @Published private(set) var liveBars: [Float] = Array(repeating: 0.06, count: 44)
    @Published private(set) var instantLevel: Float = 0

    @Published private(set) var playingBlockID: UUID? = nil
    @Published private(set) var isPlayingVoiceNote: Bool = false
    @Published private(set) var playbackProgress: Double = 0
    @Published private(set) var playbackCurrentTime: Double = 0

    private var recorder: AVAudioRecorder?
    private var activeRecordingFileName: String?
    private var recordingStartUptime: TimeInterval = 0
    private var allRecordedPeaks: [Float] = []
    private var meterTask: Task<Void, Never>?

    private var player: AVAudioPlayer?
    private var playbackTask: Task<Void, Never>?

    func startRecording(
        pausing audio: QuranAudioPlayer,
        onPermissionDenied: @escaping () -> Void
    ) {
        guard !isRecording else { return }
        stopPlayback()
        if audio.isPlaying || audio.isBuffering {
            audio.pause()
        }

        Task { @MainActor in
            let granted = await AVAudioApplication.requestRecordPermission()
            guard granted else {
                QuranHaptics.error()
                onPermissionDenied()
                return
            }
            self.beginRecorderSession(pausing: audio)
        }
    }

    private func beginRecorderSession(pausing audio: QuranAudioPlayer) {
        if audio.isPlaying || audio.isBuffering {
            audio.pause()
        }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true)
        } catch {
            return
        }

        let fileName = JournalVoiceNoteStorage.makeNewFileName()
        let url = JournalVoiceNoteStorage.fileURL(for: fileName)
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        guard let rec = try? AVAudioRecorder(url: url, settings: settings) else {
            restorePlaybackSession()
            return
        }
        rec.isMeteringEnabled = true
        rec.prepareToRecord()
        guard rec.record() else {
            restorePlaybackSession()
            return
        }

        recorder = rec
        activeRecordingFileName = fileName
        recordingStartUptime = ProcessInfo.processInfo.systemUptime
        elapsedSeconds = 0
        instantLevel = 0.0
        liveBars = Array(repeating: 0.04, count: Self.barCount)
        allRecordedPeaks.removeAll(keepingCapacity: true)

        QuranHaptics.medium()
        withAnimation(QuranLiquidSpring.islandMorph) {
            isRecording = true
        }

        meterTask?.cancel()
        meterTask = Task { @MainActor [weak self] in
            var tickCounter = 0
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 16_600_000)
                guard !Task.isCancelled, let self, self.isRecording else { break }
                tickCounter &+= 1
                self.sampleRecorderMeterTick(recordPeakSample: tickCounter.isMultiple(of: 2))
            }
        }
    }

    private func sampleRecorderMeterTick(recordPeakSample: Bool) {
        guard let rec = recorder, rec.isRecording else { return }
        rec.updateMeters()
        let avgDB = rec.averagePower(forChannel: 0)
        let peakDB = rec.peakPower(forChannel: 0)
        // Noise-gated [-45 dB ... -2 dB]: dead-straight horizontal line in silence, billowing iOS 8 Siri waves on speech!
        let blendedDB = avgDB * 0.56 + peakDB * 0.44
        let gated: Float
        if blendedDB <= -45.0 {
            gated = 0.0
        } else {
            let norm = min(1.0, max(0.0, (blendedDB + 45.0) / 42.0))
            gated = Float(pow(Double(norm), 0.82))
        }

        let smoothed: Float
        if gated <= 0.004 {
            let decayed = instantLevel * 0.78
            smoothed = decayed < 0.006 ? 0.0 : decayed
        } else {
            smoothed = instantLevel * 0.34 + gated * 0.66
        }

        instantLevel = smoothed
        elapsedSeconds = max(0, ProcessInfo.processInfo.systemUptime - recordingStartUptime)

        if recordPeakSample {
            let barAmp = min(1.0, max(0.08, max(gated, smoothed)))
            allRecordedPeaks.append(barAmp)
            var next = liveBars
            if !next.isEmpty {
                next.removeFirst()
            }
            next.append(barAmp)
            liveBars = next
        }
    }

    func finishRecording() -> (fileName: String, duration: Double, samples: [Float])? {
        guard isRecording else { return nil }
        meterTask?.cancel()
        meterTask = nil

        let finalDuration = max(recorder?.currentTime ?? elapsedSeconds, elapsedSeconds)
        recorder?.stop()
        recorder = nil
        let savedName = activeRecordingFileName
        activeRecordingFileName = nil
        restorePlaybackSession()

        withAnimation(QuranLiquidSpring.islandMorph) {
            isRecording = false
            instantLevel = 0
        }

        guard let fileName = savedName else { return nil }
        guard finalDuration >= 0.35, JournalVoiceNoteStorage.exists(named: fileName) else {
            JournalVoiceNoteStorage.delete(named: fileName)
            return nil
        }

        let summarySamples = Self.downsampleWaveform(allRecordedPeaks, targetCount: 40)
        allRecordedPeaks.removeAll()
        QuranHaptics.success()
        return (fileName, finalDuration, summarySamples)
    }

    func cancelRecording() {
        guard isRecording else { return }
        meterTask?.cancel()
        meterTask = nil
        recorder?.stop()
        recorder = nil
        if let fName = activeRecordingFileName {
            JournalVoiceNoteStorage.delete(named: fName)
        }
        activeRecordingFileName = nil
        allRecordedPeaks.removeAll()
        restorePlaybackSession()
        QuranHaptics.light()
        withAnimation(QuranLiquidSpring.islandMorph) {
            isRecording = false
            instantLevel = 0
        }
    }

    func togglePlayback(blockID: UUID, fileName: String, pausing audio: QuranAudioPlayer) {
        if isRecording { return }
        if playingBlockID == blockID, let p = player {
            if p.isPlaying {
                p.pause()
                isPlayingVoiceNote = false
                playbackTask?.cancel()
            } else {
                if audio.isPlaying || audio.isBuffering {
                    audio.pause()
                }
                configurePlaybackSession()
                p.play()
                isPlayingVoiceNote = true
                startPlaybackTicker()
            }
            return
        }

        stopPlayback()
        if audio.isPlaying || audio.isBuffering {
            audio.pause()
        }
        let url = JournalVoiceNoteStorage.fileURL(for: fileName)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        configurePlaybackSession()
        guard let newPlayer = try? AVAudioPlayer(contentsOf: url) else { return }
        newPlayer.prepareToPlay()
        guard newPlayer.play() else { return }

        player = newPlayer
        playingBlockID = blockID
        isPlayingVoiceNote = true
        playbackProgress = 0
        playbackCurrentTime = 0
        startPlaybackTicker()
    }

    func seekPlayback(blockID: UUID, fileName: String, fraction: Double, pausing audio: QuranAudioPlayer) {
        let clamped = min(0.995, max(0.0, fraction))
        if playingBlockID != blockID || player == nil {
            let url = JournalVoiceNoteStorage.fileURL(for: fileName)
            guard FileManager.default.fileExists(atPath: url.path) else { return }
            if audio.isPlaying || audio.isBuffering {
                audio.pause()
            }
            configurePlaybackSession()
            guard let newPlayer = try? AVAudioPlayer(contentsOf: url) else { return }
            newPlayer.prepareToPlay()
            player = newPlayer
            playingBlockID = blockID
            isPlayingVoiceNote = false
        }
        guard let p = player, p.duration > 0.05 else { return }
        let targetTime = clamped * p.duration
        p.currentTime = targetTime
        playbackCurrentTime = targetTime
        playbackProgress = clamped
    }

    func stopPlayback() {
        playbackTask?.cancel()
        playbackTask = nil
        player?.stop()
        player = nil
        playingBlockID = nil
        isPlayingVoiceNote = false
        playbackProgress = 0
        playbackCurrentTime = 0
    }

    private func startPlaybackTicker() {
        playbackTask?.cancel()
        playbackTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 33_000_000)
                guard !Task.isCancelled, let self, let p = self.player else { break }
                if p.isPlaying {
                    let dur = max(0.05, p.duration)
                    self.playbackCurrentTime = p.currentTime
                    self.playbackProgress = min(1.0, max(0.0, p.currentTime / dur))
                } else {
                    self.isPlayingVoiceNote = false
                    self.playbackProgress = 0
                    self.playbackCurrentTime = 0
                    self.playingBlockID = nil
                    self.player = nil
                    break
                }
            }
        }
    }

    private func configurePlaybackSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true)
    }

    private func restorePlaybackSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
    }

    private static func downsampleWaveform(_ raw: [Float], targetCount: Int) -> [Float] {
        guard !raw.isEmpty, targetCount > 0 else {
            return Array(repeating: 0.18, count: max(1, targetCount))
        }
        if raw.count <= targetCount {
            var padded = raw
            while padded.count < targetCount {
                padded.append(raw.last ?? 0.15)
            }
            return padded.map { min(1.0, max(0.08, $0)) }
        }
        var out: [Float] = []
        out.reserveCapacity(targetCount)
        let step = Double(raw.count) / Double(targetCount)
        for i in 0..<targetCount {
            let start = Int(floor(Double(i) * step))
            let end = min(raw.count, max(start + 1, Int(ceil(Double(i + 1) * step))))
            var peak: Float = 0.08
            var sum: Float = 0
            for j in start..<end {
                peak = max(peak, raw[j])
                sum += raw[j]
            }
            let mean = sum / Float(max(1, end - start))
            out.append(min(1.0, max(0.08, peak * 0.68 + mean * 0.32)))
        }
        return out
    }
}

/// Hardware-Accelerated 60-120Hz CoreGraphics iOS 8 Siri Multi-Filament Waveform:
/// Adapts harmoniously to all 11 app themes + custom note tints in both Light & Dark Mode,
/// with uniform delicate hairline filaments (zero thick outlier wave) and dual-stage vocal physics.
private struct SiriWaveRGB: Equatable {
    let r: CGFloat
    let g: CGFloat
    let b: CGFloat

    func uiColor(alpha: CGFloat) -> UIColor {
        UIColor(red: r, green: g, blue: b, alpha: alpha)
    }
}

private struct SiriThemeAdaptivePalette: Equatable {
    let core: SiriWaveRGB
    let strandA: SiriWaveRGB
    let strandB: SiriWaveRGB
    let strandC: SiriWaveRGB
}

private final class SiriIOS8AcousticWaveUIView: UIView {
    private struct HarmonicStrandKinematics {
        let colorIndex: Int // 0 = strandA, 1 = strandB, 2 = strandC, 3 = strandA/B blend, 4 = core
        let ampGain: CGFloat
        let freq1: Double
        let freq2: Double
        let dir1: Double
        let dir2: Double
        let phaseSeed: Double
        let curtainAlphaDark: CGFloat
        let curtainAlphaLight: CGFloat
        let strokeWidth: CGFloat
        let strokeAlpha: CGFloat
    }

    private static let rgbSpace = CGColorSpaceCreateDeviceRGB()

    // Uniform delicate hairline stroke widths (0.95pt - 1.08pt) across all 5 strands — zero thick outlier main line
    private static let strands: [HarmonicStrandKinematics] = [
        HarmonicStrandKinematics(
            colorIndex: 0,
            ampGain: 0.88, freq1: 1.68, freq2: 2.85, dir1: 1.00, dir2: 0.84, phaseSeed: 0.45,
            curtainAlphaDark: 0.25, curtainAlphaLight: 0.19, strokeWidth: 1.05, strokeAlpha: 0.78
        ),
        HarmonicStrandKinematics(
            colorIndex: 1,
            ampGain: -0.80, freq1: 2.08, freq2: 3.30, dir1: -1.10, dir2: 0.94, phaseSeed: 1.90,
            curtainAlphaDark: 0.23, curtainAlphaLight: 0.18, strokeWidth: 1.02, strokeAlpha: 0.76
        ),
        HarmonicStrandKinematics(
            colorIndex: 2,
            ampGain: 0.66, freq1: 2.48, freq2: 3.85, dir1: 1.22, dir2: -1.02, phaseSeed: 3.20,
            curtainAlphaDark: 0.21, curtainAlphaLight: 0.16, strokeWidth: 0.98, strokeAlpha: 0.70
        ),
        HarmonicStrandKinematics(
            colorIndex: 3,
            ampGain: -0.52, freq1: 1.40, freq2: 2.52, dir1: -0.88, dir2: -0.76, phaseSeed: 4.60,
            curtainAlphaDark: 0.17, curtainAlphaLight: 0.13, strokeWidth: 0.95, strokeAlpha: 0.62
        ),
        HarmonicStrandKinematics(
            colorIndex: 4,
            ampGain: 0.96, freq1: 1.52, freq2: 2.70, dir1: -1.04, dir2: 0.80, phaseSeed: 0.0,
            curtainAlphaDark: 0.16, curtainAlphaLight: 0.12, strokeWidth: 1.08, strokeAlpha: 0.86
        )
    ]

    var targetRawLevel: CGFloat = 0
    var palette: SiriThemeAdaptivePalette = SiriThemeAdaptivePalette(
        core: SiriWaveRGB(r: 0.98, g: 0.96, b: 0.91),
        strandA: SiriWaveRGB(r: 0.90, g: 0.74, b: 0.44),
        strandB: SiriWaveRGB(r: 0.48, g: 0.68, b: 0.86),
        strandC: SiriWaveRGB(r: 0.84, g: 0.56, b: 0.42)
    ) {
        didSet {
            if oldValue != palette { setNeedsDisplay() }
        }
    }
    var isDark: Bool = true {
        didSet {
            if oldValue != isDark { setNeedsDisplay() }
        }
    }
    var isActive: Bool = false {
        didSet {
            if oldValue != isActive {
                updateDisplayLinkState()
            }
        }
    }

    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval = 0
    private var primaryLevel: CGFloat = 0
    private var secondaryResonance: CGFloat = 0
    private var primaryPhase: Double = 0
    private var secondaryPhase: Double = 0
    private let sampleSteps: Int = 168
    private var pointBuffer: [CGPoint] = Array(repeating: .zero, count: 169)

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        isOpaque = false
        backgroundColor = .clear
        isUserInteractionEnabled = false
        contentMode = .redraw
        contentScaleFactor = UIScreen.main.scale
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateDisplayLinkState()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        contentScaleFactor = window?.screen.scale ?? UIScreen.main.scale
        setNeedsDisplay()
    }

    func invalidateLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    private func updateDisplayLinkState() {
        let shouldRun = isActive && window != nil
        if shouldRun {
            if displayLink == nil {
                let link = CADisplayLink(target: self, selector: #selector(handleDisplayTick(_:)))
                if #available(iOS 15.0, *) {
                    link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
                }
                link.add(to: .main, forMode: .common)
                displayLink = link
            }
            lastTimestamp = 0
            displayLink?.isPaused = false
        } else {
            displayLink?.isPaused = true
            lastTimestamp = 0
            if !isActive {
                primaryLevel = 0
                secondaryResonance = 0
                setNeedsDisplay()
            }
        }
    }

    @objc private func handleDisplayTick(_ link: CADisplayLink) {
        let now = link.targetTimestamp
        let dt: Double = (lastTimestamp > 0) ? min(0.05, max(0.001, now - lastTimestamp)) : (1.0 / 60.0)
        lastTimestamp = now

        let clamped = min(1.0, max(0.0, targetRawLevel))
        let gated = max(0.0, clamped - 0.012) / 0.988
        let vocalDrive = pow(gated, 0.74)
        let idleShimmer: CGFloat = isActive ? (0.014 + 0.005 * CGFloat(sin(primaryPhase * 0.7))) : 0.0
        let desired = max(idleShimmer, min(1.0, vocalDrive))

        let coeff: CGFloat = (desired > primaryLevel)
            ? CGFloat(1.0 - exp(-dt * 28.0))
            : CGFloat(1.0 - exp(-dt * 7.6))
        primaryLevel += (desired - primaryLevel) * coeff

        let tailCoeff = CGFloat(1.0 - exp(-dt * 4.4))
        secondaryResonance += (primaryLevel - secondaryResonance) * tailCoeff

        primaryPhase += dt * (2.70 + Double(primaryLevel) * 4.00)
        secondaryPhase += dt * (1.92 + Double(secondaryResonance) * 2.80)
        if primaryPhase > 10_000 { primaryPhase -= 10_000 }
        if secondaryPhase > 10_000 { secondaryPhase -= 10_000 }

        setNeedsDisplay()
    }

    private func resolveStrandColor(index: Int) -> SiriWaveRGB {
        switch index {
        case 0: return palette.strandA
        case 1: return palette.strandB
        case 2: return palette.strandC
        case 3:
            return SiriWaveRGB(
                r: (palette.strandA.r + palette.strandB.r) * 0.5,
                g: (palette.strandA.g + palette.strandB.g) * 0.5,
                b: (palette.strandA.b + palette.strandB.b) * 0.5
            )
        default:
            return palette.core
        }
    }

    private func buildSmoothWavePath(count: Int) -> CGPath {
        let path = CGMutablePath()
        guard count >= 2 else { return path }
        path.move(to: pointBuffer[0])
        if count == 2 {
            path.addLine(to: pointBuffer[1])
            return path
        }
        for i in 1..<(count - 1) {
            let p = pointBuffer[i]
            let next = pointBuffer[i + 1]
            let mid = CGPoint(x: (p.x + next.x) * 0.5, y: (p.y + next.y) * 0.5)
            path.addQuadCurve(to: mid, control: p)
        }
        path.addLine(to: pointBuffer[count - 1])
        return path
    }

    override func draw(_ rect: CGRect) {
        guard let cg = UIGraphicsGetCurrentContext() else { return }
        let w = bounds.width
        let h = bounds.height
        guard w > 14, h > 10 else { return }

        let midY = h * 0.5
        let dark = isDark
        let level = min(1.0, max(0.0, primaryLevel))
        let resonance = min(1.0, max(0.0, secondaryResonance))
        let maxAmp = max(9.0, h * 0.45) * min(1.0, level * 1.08)

        // 1. Horizontal edge-tapered horizon filament harmonized to active theme
        let horizonYield = max(0.22, 1.0 - Double(min(1.0, level * 2.3)) * 0.66)
        let horizonCoreAlpha = CGFloat((dark ? 0.84 : 0.66) * horizonYield)
        let horizonColors: [CGColor] = [
            palette.strandA.uiColor(alpha: 0.0).cgColor,
            palette.strandA.uiColor(alpha: horizonCoreAlpha * 0.58).cgColor,
            palette.core.uiColor(alpha: horizonCoreAlpha).cgColor,
            palette.strandB.uiColor(alpha: horizonCoreAlpha * 0.58).cgColor,
            palette.strandB.uiColor(alpha: 0.0).cgColor
        ]
        let horizonLocs: [CGFloat] = [0.0, 0.14, 0.50, 0.86, 1.0]
        if let hGrad = CGGradient(colorsSpace: Self.rgbSpace, colors: horizonColors as CFArray, locations: horizonLocs) {
            cg.saveGState()
            cg.beginPath()
            cg.move(to: CGPoint(x: 0, y: midY))
            cg.addLine(to: CGPoint(x: w, y: midY))
            cg.setLineWidth(1.0)
            cg.setLineCap(.round)
            cg.replacePathWithStrokedPath()
            cg.clip()
            cg.drawLinearGradient(hGrad, start: CGPoint(x: 0, y: midY), end: CGPoint(x: w, y: midY), options: [])
            cg.restoreGState()
        }

        guard maxAmp > 0.18 else { return }

        // 2. Soft theme-harmonized ambient center bloom
        if level > 0.03 {
            let bloomAlpha = min(0.28, level * (dark ? 0.30 : 0.18))
            let bloomColors: [CGColor] = [
                palette.strandA.uiColor(alpha: bloomAlpha * 0.72).cgColor,
                palette.strandB.uiColor(alpha: bloomAlpha * 0.42).cgColor,
                palette.strandA.uiColor(alpha: 0.0).cgColor
            ]
            let bloomLocs: [CGFloat] = [0.0, 0.52, 1.0]
            if let bGrad = CGGradient(colorsSpace: Self.rgbSpace, colors: bloomColors as CFArray, locations: bloomLocs) {
                cg.saveGState()
                if dark { cg.setBlendMode(.plusLighter) }
                let cx = w * 0.5
                let rx = max(36.0, w * 0.45)
                let ry = max(12.0, h * 0.48)
                cg.translateBy(x: cx, y: midY)
                cg.scaleBy(x: 1.0, y: ry / rx)
                cg.drawRadialGradient(
                    bGrad,
                    startCenter: .zero,
                    startRadius: 1.0,
                    endCenter: .zero,
                    endRadius: rx,
                    options: []
                )
                cg.restoreGState()
            }
        }

        let steps = sampleSteps
        let invSteps = 1.0 / Double(steps)
        let presence = min(1.0, max(0.18, level * 3.5))

        // 3. Five Cohesive Theme-Harmonized Gossamer Strands (Uniform ~1.0pt Hairline Filaments)
        for (idx, spec) in Self.strands.enumerated() {
            let isCore = (idx == Self.strands.count - 1)
            let rgb = resolveStrandColor(index: spec.colorIndex)
            let strandEnergy: CGFloat = (idx % 2 == 0) ? maxAmp : (maxAmp * 0.64 + max(9.0, h * 0.45) * resonance * 0.40)
            var peakDist: CGFloat = 1.0

            for i in 0...steps {
                let frac = Double(i) * invSteps
                let x = CGFloat(frac) * w
                let u = frac * 2.0 - 1.0
                let u2 = u * u
                let edgePin = pow(max(0.0, 1.0 - u2), 1.25)
                let cauchyBell = pow(4.0 / (4.0 + pow(abs(u) * 2.14, 3.8)), 2.30)
                let spatialEnv = edgePin * cauchyBell

                let h1 = sin(.pi * spec.freq1 * u + primaryPhase * spec.dir1 + spec.phaseSeed)
                let h2 = sin(.pi * spec.freq2 * u - secondaryPhase * spec.dir2 + spec.phaseSeed * 1.65)
                let h3 = cos(.pi * (spec.freq1 * 1.90) * u + primaryPhase * 0.62 * spec.dir1)
                let wave = 0.66 * h1 + 0.24 * h2 + 0.10 * h3

                let disp = strandEnergy * spec.ampGain * CGFloat(spatialEnv * wave)
                if abs(disp) > peakDist { peakDist = abs(disp) }
                pointBuffer[i] = CGPoint(x: x, y: midY + disp)
            }

            let waveCurve = buildSmoothWavePath(count: steps + 1)

            let curtainPath = CGMutablePath()
            curtainPath.addPath(waveCurve)
            curtainPath.addLine(to: CGPoint(x: w, y: midY))
            curtainPath.addLine(to: CGPoint(x: 0, y: midY))
            curtainPath.closeSubpath()

            let peakAlpha = (dark ? spec.curtainAlphaDark : spec.curtainAlphaLight) * presence
            let cTop = rgb.uiColor(alpha: peakAlpha).cgColor
            let cHorizon = rgb.uiColor(alpha: peakAlpha * 0.04).cgColor
            let cLocs: [CGFloat] = [0.0, 0.50, 1.0]

            cg.saveGState()
            if dark && !isCore {
                cg.setBlendMode(.plusLighter)
            }
            if let curtainGrad = CGGradient(
                colorsSpace: Self.rgbSpace,
                colors: [cTop, cHorizon, cTop] as CFArray,
                locations: cLocs
            ) {
                cg.saveGState()
                cg.addPath(curtainPath)
                cg.clip()
                cg.drawLinearGradient(
                    curtainGrad,
                    start: CGPoint(x: w * 0.5, y: midY - peakDist),
                    end: CGPoint(x: w * 0.5, y: midY + peakDist),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
                cg.restoreGState()
            }

            // Uniform delicate edge-tapered hairline filament stroke (no thick outlier core!)
            let edgeAlpha = spec.strokeAlpha * presence * (dark ? 1.0 : 0.92)
            let edgeColors: [CGColor] = [
                rgb.uiColor(alpha: 0.0).cgColor,
                rgb.uiColor(alpha: edgeAlpha * 0.72).cgColor,
                rgb.uiColor(alpha: edgeAlpha).cgColor,
                rgb.uiColor(alpha: edgeAlpha * 0.72).cgColor,
                rgb.uiColor(alpha: 0.0).cgColor
            ]
            let edgeLocs: [CGFloat] = [0.0, 0.10, 0.50, 0.90, 1.0]
            if let sGrad = CGGradient(colorsSpace: Self.rgbSpace, colors: edgeColors as CFArray, locations: edgeLocs) {
                cg.addPath(waveCurve)
                cg.setLineWidth(spec.strokeWidth)
                cg.setLineCap(.round)
                cg.setLineJoin(.round)
                cg.replacePathWithStrokedPath()
                cg.clip()
                cg.drawLinearGradient(sGrad, start: CGPoint(x: 0, y: midY), end: CGPoint(x: w, y: midY), options: [])
            }
            cg.restoreGState()
        }
    }
}

private struct MassiveLiveVoiceWaveformView: UIViewRepresentable {
    let bars: [Float]
    let instantLevel: Float
    let accent: Color
    var theme: QuranAppTheme = .ivory
    var hasCustomTint: Bool = false
    let isDark: Bool
    var isActive: Bool = true

    nonisolated private static func extractRGB(from color: Color, fallback: SiriWaveRGB) -> SiriWaveRGB {
        let ui = UIColor(color)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        if ui.getRed(&r, green: &g, blue: &b, alpha: &a) {
            return SiriWaveRGB(r: r, g: g, b: b)
        }
        return fallback
    }

    nonisolated private static func resolvePalette(
        theme: QuranAppTheme,
        accent: Color,
        hasCustomTint: Bool,
        isDark: Bool
    ) -> SiriThemeAdaptivePalette {
        let base: SiriThemeAdaptivePalette
        switch theme {
        case .ivory:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.98, g: 0.96, b: 0.91),
                    strandA: SiriWaveRGB(r: 0.90, g: 0.74, b: 0.44),
                    strandB: SiriWaveRGB(r: 0.48, g: 0.68, b: 0.86),
                    strandC: SiriWaveRGB(r: 0.84, g: 0.56, b: 0.42)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.18, g: 0.15, b: 0.12),
                    strandA: SiriWaveRGB(r: 0.74, g: 0.54, b: 0.24),
                    strandB: SiriWaveRGB(r: 0.36, g: 0.54, b: 0.48),
                    strandC: SiriWaveRGB(r: 0.78, g: 0.44, b: 0.32)
                )
        case .linen:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.98, g: 0.94, b: 0.88),
                    strandA: SiriWaveRGB(r: 0.92, g: 0.64, b: 0.38),
                    strandB: SiriWaveRGB(r: 0.86, g: 0.46, b: 0.42),
                    strandC: SiriWaveRGB(r: 0.84, g: 0.74, b: 0.48)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.24, g: 0.16, b: 0.12),
                    strandA: SiriWaveRGB(r: 0.76, g: 0.44, b: 0.26),
                    strandB: SiriWaveRGB(r: 0.68, g: 0.52, b: 0.28),
                    strandC: SiriWaveRGB(r: 0.72, g: 0.36, b: 0.34)
                )
        case .ink:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 1.00, g: 1.00, b: 1.00),
                    strandA: SiriWaveRGB(r: 0.82, g: 0.85, b: 0.90),
                    strandB: SiriWaveRGB(r: 0.64, g: 0.70, b: 0.78),
                    strandC: SiriWaveRGB(r: 0.86, g: 0.80, b: 0.70)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.10, g: 0.11, b: 0.13),
                    strandA: SiriWaveRGB(r: 0.34, g: 0.38, b: 0.44),
                    strandB: SiriWaveRGB(r: 0.52, g: 0.48, b: 0.42),
                    strandC: SiriWaveRGB(r: 0.24, g: 0.28, b: 0.34)
                )
        case .madinah:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.95, g: 0.98, b: 0.95),
                    strandA: SiriWaveRGB(r: 0.24, g: 0.82, b: 0.58),
                    strandB: SiriWaveRGB(r: 0.92, g: 0.76, b: 0.40),
                    strandC: SiriWaveRGB(r: 0.28, g: 0.72, b: 0.70)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.10, g: 0.24, b: 0.18),
                    strandA: SiriWaveRGB(r: 0.12, g: 0.58, b: 0.40),
                    strandB: SiriWaveRGB(r: 0.74, g: 0.56, b: 0.22),
                    strandC: SiriWaveRGB(r: 0.18, g: 0.52, b: 0.54)
                )
        case .fuchsia:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 1.00, g: 0.94, b: 0.98),
                    strandA: SiriWaveRGB(r: 0.957, g: 0.08, b: 0.65),
                    strandB: SiriWaveRGB(r: 0.82, g: 0.24, b: 0.98),
                    strandC: SiriWaveRGB(r: 1.00, g: 0.36, b: 0.58)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.22, g: 0.02, b: 0.15),
                    strandA: SiriWaveRGB(r: 0.957, g: 0.00, b: 0.631),
                    strandB: SiriWaveRGB(r: 0.68, g: 0.08, b: 0.86),
                    strandC: SiriWaveRGB(r: 0.92, g: 0.12, b: 0.44)
                )
        case .cerise:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 1.00, g: 0.94, b: 0.96),
                    strandA: SiriWaveRGB(r: 1.00, g: 0.18, b: 0.48),
                    strandB: SiriWaveRGB(r: 0.96, g: 0.24, b: 0.74),
                    strandC: SiriWaveRGB(r: 1.00, g: 0.52, b: 0.38)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.24, g: 0.02, b: 0.10),
                    strandA: SiriWaveRGB(r: 0.94, g: 0.00, b: 0.34),
                    strandB: SiriWaveRGB(r: 0.88, g: 0.06, b: 0.58),
                    strandC: SiriWaveRGB(r: 0.90, g: 0.32, b: 0.22)
                )
        case .crimson:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 1.00, g: 0.94, b: 0.95),
                    strandA: SiriWaveRGB(r: 0.98, g: 0.20, b: 0.34),
                    strandB: SiriWaveRGB(r: 0.98, g: 0.52, b: 0.28),
                    strandC: SiriWaveRGB(r: 0.94, g: 0.18, b: 0.58)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.24, g: 0.02, b: 0.06),
                    strandA: SiriWaveRGB(r: 0.86, g: 0.00, b: 0.17),
                    strandB: SiriWaveRGB(r: 0.86, g: 0.34, b: 0.12),
                    strandC: SiriWaveRGB(r: 0.82, g: 0.06, b: 0.42)
                )
        case .tangerine:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 1.00, g: 0.95, b: 0.92),
                    strandA: SiriWaveRGB(r: 1.00, g: 0.42, b: 0.12),
                    strandB: SiriWaveRGB(r: 1.00, g: 0.72, b: 0.18),
                    strandC: SiriWaveRGB(r: 0.98, g: 0.22, b: 0.36)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.24, g: 0.07, b: 0.01),
                    strandA: SiriWaveRGB(r: 0.94, g: 0.28, b: 0.00),
                    strandB: SiriWaveRGB(r: 0.86, g: 0.54, b: 0.04),
                    strandC: SiriWaveRGB(r: 0.88, g: 0.12, b: 0.26)
                )
        case .citrine:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 1.00, g: 0.97, b: 0.90),
                    strandA: SiriWaveRGB(r: 1.00, g: 0.76, b: 0.14),
                    strandB: SiriWaveRGB(r: 1.00, g: 0.50, b: 0.12),
                    strandC: SiriWaveRGB(r: 0.68, g: 0.86, b: 0.24)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.22, g: 0.14, b: 0.01),
                    strandA: SiriWaveRGB(r: 0.82, g: 0.52, b: 0.00),
                    strandB: SiriWaveRGB(r: 0.88, g: 0.34, b: 0.04),
                    strandC: SiriWaveRGB(r: 0.46, g: 0.62, b: 0.08)
                )
        case .emerald:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.93, g: 1.00, b: 0.96),
                    strandA: SiriWaveRGB(r: 0.10, g: 0.90, b: 0.50),
                    strandB: SiriWaveRGB(r: 0.18, g: 0.82, b: 0.84),
                    strandC: SiriWaveRGB(r: 0.62, g: 0.92, b: 0.34)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.02, g: 0.20, b: 0.11),
                    strandA: SiriWaveRGB(r: 0.00, g: 0.62, b: 0.32),
                    strandB: SiriWaveRGB(r: 0.02, g: 0.56, b: 0.62),
                    strandC: SiriWaveRGB(r: 0.34, g: 0.66, b: 0.14)
                )
        case .turquoise:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.93, g: 0.99, b: 1.00),
                    strandA: SiriWaveRGB(r: 0.12, g: 0.86, b: 0.98),
                    strandB: SiriWaveRGB(r: 0.14, g: 0.88, b: 0.68),
                    strandC: SiriWaveRGB(r: 0.34, g: 0.56, b: 0.98)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.02, g: 0.18, b: 0.22),
                    strandA: SiriWaveRGB(r: 0.00, g: 0.58, b: 0.74),
                    strandB: SiriWaveRGB(r: 0.00, g: 0.62, b: 0.48),
                    strandC: SiriWaveRGB(r: 0.16, g: 0.36, b: 0.82)
                )
        case .cobalt:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.94, g: 0.96, b: 1.00),
                    strandA: SiriWaveRGB(r: 0.28, g: 0.52, b: 1.00),
                    strandB: SiriWaveRGB(r: 0.20, g: 0.82, b: 0.98),
                    strandC: SiriWaveRGB(r: 0.62, g: 0.38, b: 1.00)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.03, g: 0.08, b: 0.26),
                    strandA: SiriWaveRGB(r: 0.00, g: 0.24, b: 0.94),
                    strandB: SiriWaveRGB(r: 0.02, g: 0.56, b: 0.84),
                    strandC: SiriWaveRGB(r: 0.42, g: 0.16, b: 0.88)
                )
        case .violet:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.97, g: 0.94, b: 1.00),
                    strandA: SiriWaveRGB(r: 0.68, g: 0.34, b: 1.00),
                    strandB: SiriWaveRGB(r: 0.96, g: 0.24, b: 0.76),
                    strandC: SiriWaveRGB(r: 0.34, g: 0.62, b: 1.00)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.14, g: 0.03, b: 0.26),
                    strandA: SiriWaveRGB(r: 0.48, g: 0.00, b: 0.94),
                    strandB: SiriWaveRGB(r: 0.84, g: 0.06, b: 0.58),
                    strandC: SiriWaveRGB(r: 0.16, g: 0.40, b: 0.88)
                )
        case .mist:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.95, g: 0.98, b: 1.00),
                    strandA: SiriWaveRGB(r: 0.34, g: 0.76, b: 0.96),
                    strandB: SiriWaveRGB(r: 0.36, g: 0.86, b: 0.80),
                    strandC: SiriWaveRGB(r: 0.56, g: 0.60, b: 0.94)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.12, g: 0.20, b: 0.30),
                    strandA: SiriWaveRGB(r: 0.18, g: 0.52, b: 0.78),
                    strandB: SiriWaveRGB(r: 0.20, g: 0.62, b: 0.64),
                    strandC: SiriWaveRGB(r: 0.40, g: 0.46, b: 0.76)
                )
        case .sage:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.95, g: 0.98, b: 0.95),
                    strandA: SiriWaveRGB(r: 0.42, g: 0.82, b: 0.60),
                    strandB: SiriWaveRGB(r: 0.84, g: 0.78, b: 0.48),
                    strandC: SiriWaveRGB(r: 0.36, g: 0.72, b: 0.66)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.14, g: 0.24, b: 0.18),
                    strandA: SiriWaveRGB(r: 0.24, g: 0.58, b: 0.40),
                    strandB: SiriWaveRGB(r: 0.62, g: 0.58, b: 0.28),
                    strandC: SiriWaveRGB(r: 0.26, g: 0.52, b: 0.48)
                )
        case .dusk:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.97, g: 0.95, b: 1.00),
                    strandA: SiriWaveRGB(r: 0.68, g: 0.54, b: 0.96),
                    strandB: SiriWaveRGB(r: 0.94, g: 0.52, b: 0.64),
                    strandC: SiriWaveRGB(r: 0.46, g: 0.70, b: 0.94)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.20, g: 0.15, b: 0.30),
                    strandA: SiriWaveRGB(r: 0.48, g: 0.34, b: 0.78),
                    strandB: SiriWaveRGB(r: 0.78, g: 0.36, b: 0.48),
                    strandC: SiriWaveRGB(r: 0.30, g: 0.50, b: 0.76)
                )
        case .dune:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.99, g: 0.95, b: 0.88),
                    strandA: SiriWaveRGB(r: 0.96, g: 0.68, b: 0.34),
                    strandB: SiriWaveRGB(r: 0.90, g: 0.46, b: 0.34),
                    strandC: SiriWaveRGB(r: 0.88, g: 0.78, b: 0.46)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.24, g: 0.16, b: 0.10),
                    strandA: SiriWaveRGB(r: 0.80, g: 0.48, b: 0.18),
                    strandB: SiriWaveRGB(r: 0.74, g: 0.32, b: 0.24),
                    strandC: SiriWaveRGB(r: 0.68, g: 0.56, b: 0.26)
                )
        case .jumuah:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.96, g: 0.98, b: 0.96),
                    strandA: SiriWaveRGB(r: 0.26, g: 0.84, b: 0.62),
                    strandB: SiriWaveRGB(r: 0.94, g: 0.78, b: 0.38),
                    strandC: SiriWaveRGB(r: 0.32, g: 0.76, b: 0.78)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.10, g: 0.24, b: 0.18),
                    strandA: SiriWaveRGB(r: 0.12, g: 0.60, b: 0.42),
                    strandB: SiriWaveRGB(r: 0.76, g: 0.58, b: 0.20),
                    strandC: SiriWaveRGB(r: 0.16, g: 0.54, b: 0.58)
                )
        case .ramadan:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.99, g: 0.96, b: 0.89),
                    strandA: SiriWaveRGB(r: 0.96, g: 0.76, b: 0.36),
                    strandB: SiriWaveRGB(r: 0.40, g: 0.68, b: 0.92),
                    strandC: SiriWaveRGB(r: 0.90, g: 0.52, b: 0.44)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.16, g: 0.16, b: 0.26),
                    strandA: SiriWaveRGB(r: 0.78, g: 0.56, b: 0.18),
                    strandB: SiriWaveRGB(r: 0.24, g: 0.44, b: 0.72),
                    strandC: SiriWaveRGB(r: 0.74, g: 0.38, b: 0.32)
                )
        case .eid:
            base = isDark
                ? SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.97, g: 0.98, b: 0.96),
                    strandA: SiriWaveRGB(r: 0.30, g: 0.84, b: 0.72),
                    strandB: SiriWaveRGB(r: 0.96, g: 0.80, b: 0.44),
                    strandC: SiriWaveRGB(r: 0.92, g: 0.58, b: 0.62)
                )
                : SiriThemeAdaptivePalette(
                    core: SiriWaveRGB(r: 0.11, g: 0.24, b: 0.22),
                    strandA: SiriWaveRGB(r: 0.14, g: 0.58, b: 0.50),
                    strandB: SiriWaveRGB(r: 0.78, g: 0.58, b: 0.22),
                    strandC: SiriWaveRGB(r: 0.74, g: 0.40, b: 0.46)
                )
        }

        if hasCustomTint {
            let customRGB = extractRGB(from: accent, fallback: base.strandA)
            return SiriThemeAdaptivePalette(
                core: base.core,
                strandA: customRGB,
                strandB: base.strandB,
                strandC: base.strandA
            )
        }
        return base
    }

    func makeUIView(context: Context) -> SiriIOS8AcousticWaveUIView {
        let v = SiriIOS8AcousticWaveUIView()
        v.isDark = isDark
        v.palette = Self.resolvePalette(theme: theme, accent: accent, hasCustomTint: hasCustomTint, isDark: isDark)
        v.targetRawLevel = smoothedInputLevel()
        v.isActive = isActive
        return v
    }

    func updateUIView(_ uiView: SiriIOS8AcousticWaveUIView, context: Context) {
        uiView.isDark = isDark
        uiView.palette = Self.resolvePalette(theme: theme, accent: accent, hasCustomTint: hasCustomTint, isDark: isDark)
        uiView.targetRawLevel = smoothedInputLevel()
        uiView.isActive = isActive
    }

    static func dismantleUIView(_ uiView: SiriIOS8AcousticWaveUIView, coordinator: ()) {
        uiView.invalidateLink()
    }

    private func smoothedInputLevel() -> CGFloat {
        let prev1 = bars.last ?? instantLevel
        let prev2 = bars.dropLast().last ?? prev1
        let raw = instantLevel * 0.62 + prev1 * 0.26 + prev2 * 0.12
        return CGFloat(min(1.0, max(0.0, raw)))
    }
}

/// Strictly Symmetrical (46pt capsule centered inside 56pt = 2 × 28pt pitch, concentric 6pt bezels & matching 34×34 circles)
/// & Freely Movable Voice Note Block via Direct Touch-and-Hold + Drag Up/Down (Zero Sort/Order Arrow Button)!
private struct JournalVoiceNoteBlockView: View {
    let blockID: UUID
    let fileName: String
    let durationSeconds: Double
    let waveformSamples: [Float]
    let accent: Color
    let isDark: Bool
    let tokens: QuranThemeTokens
    let language: AppLanguage
    @ObservedObject var engine: JournalVoiceNoteEngine
    let onPlayToggle: () -> Void
    let onScrub: (Double) -> Void
    let onMoveStep: (Int) -> Void
    let onDelete: () -> Void

    @State private var isDraggingReorder: Bool = false
    @State private var dragVisualOffsetY: CGFloat = 0
    @State private var consumedStepCount: Int = 0
    @GestureState private var isHoldDragGestureLive: Bool = false

    nonisolated private static func drawSymmetricPlaybackBars(
        ctx: inout GraphicsContext,
        size: CGSize,
        samples: [Float],
        isActive: Bool,
        progress: Double,
        playedTint: Color,
        unplayedTint: Color
    ) {
        let midY = size.height * 0.5
        let maxH = max(10.0, size.height - 6.0)
        let barW: CGFloat = 2.6
        let minPitch: CGFloat = 4.5
        let count = max(10, min(samples.count, Int(floor(size.width / minPitch))))
        let spacing: CGFloat = count > 1
            ? min(3.4, max(1.8, (size.width - CGFloat(count) * barW) / CGFloat(count - 1)))
            : 2.0
        let usedW = CGFloat(count) * barW + CGFloat(max(0, count - 1)) * spacing
        let startX = max(0, (size.width - usedW) * 0.5)
        let denom = Double(max(1, count - 1))

        for i in 0..<count {
            let amp = JournalVoiceNoteStorage.sampledAmplitude(samples, barIndex: i, barCount: count, minFloor: 0.12)
            let edgeDist = min(i, count - 1 - i)
            let taper: CGFloat = edgeDist == 0 ? 0.72 : (edgeDist == 1 ? 0.88 : 1.0)
            let h = max(3.6, maxH * amp * taper)
            let x = startX + CGFloat(i) * (barW + spacing)
            let barFrac = Double(i) / denom
            let isPlayed = isActive && barFrac <= progress
            let rect = CGRect(x: x, y: midY - h * 0.5, width: barW, height: h)
            ctx.fill(
                Path(roundedRect: rect, cornerRadius: barW * 0.5),
                with: .color(isPlayed ? playedTint : unplayedTint)
            )
        }
    }

    var body: some View {
        let isActive = (engine.playingBlockID == blockID)
        let isPlaying = isActive && engine.isPlayingVoiceNote
        let progress = isActive ? engine.playbackProgress : 0.0
        let shownTime = isActive && (isPlaying || engine.playbackCurrentTime > 0.05)
            ? engine.playbackCurrentTime
            : durationSeconds
        let samples = waveformSamples.isEmpty ? Array(repeating: Float(0.28), count: 36) : waveformSamples

        let holdAndDragReorder = LongPressGesture(minimumDuration: 0.22, maximumDistance: 18)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
            .updating($isHoldDragGestureLive) { value, state, _ in
                if case .second(true, _) = value {
                    state = true
                }
            }
            .onChanged { value in
                guard case .second(true, let dragOpt) = value else { return }
                if !isDraggingReorder {
                    QuranHaptics.medium()
                    withAnimation(QuranLiquidSpring.islandMorph) {
                        isDraggingReorder = true
                    }
                    consumedStepCount = 0
                }
                guard let drag = dragOpt else { return }
                let stepThreshold: CGFloat = 34.0
                let rawY = drag.translation.height
                let residual = rawY - CGFloat(consumedStepCount) * stepThreshold
                if residual <= -stepThreshold {
                    consumedStepCount -= 1
                    onMoveStep(-1)
                    dragVisualOffsetY = (rawY - CGFloat(consumedStepCount) * stepThreshold) * 0.36
                } else if residual >= stepThreshold {
                    consumedStepCount += 1
                    onMoveStep(1)
                    dragVisualOffsetY = (rawY - CGFloat(consumedStepCount) * stepThreshold) * 0.36
                } else {
                    dragVisualOffsetY = residual * 0.36
                }
            }
            .onEnded { _ in
                if isDraggingReorder {
                    withAnimation(QuranLiquidSpring.islandMorph) {
                        isDraggingReorder = false
                        dragVisualOffsetY = 0
                        consumedStepCount = 0
                    }
                }
            }

        HStack(spacing: 10) {
            // Left 34×34 Concentric Play/Pause Circle (6pt inset from 46pt capsule)
            Button(action: {
                guard !isDraggingReorder else { return }
                QuranHaptics.selection()
                onPlayToggle()
            }) {
                ZStack {
                    Circle()
                        .fill(accent)
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 12.8, weight: .bold))
                        .foregroundStyle(tokens.primaryButtonLabel)
                        .offset(x: isPlaying ? 0 : 0.8)
                        .contentTransition(.symbolEffect(.replace))
                }
                .frame(width: 34, height: 34)
            }
            .quranLiquidPress(intensity: 1.15)

            // Center Symmetrical Scrubbable Waveform + Balanced Monospaced Time Pill
            GeometryReader { geo in
                let w = max(40, geo.size.width)
                let playedTint = accent
                let unplayedTint = tokens.primaryInk.opacity(isDark ? 0.30 : 0.22)
                Canvas { ctx, size in
                    Self.drawSymmetricPlaybackBars(
                        ctx: &ctx,
                        size: size,
                        samples: samples,
                        isActive: isActive,
                        progress: progress,
                        playedTint: playedTint,
                        unplayedTint: unplayedTint
                    )
                }
                .contentShape(Rectangle())
                .onTapGesture(coordinateSpace: .local) { loc in
                    guard !isDraggingReorder else { return }
                    let frac = min(1.0, max(0.0, Double(loc.x / w)))
                    onScrub(frac)
                }
                .gesture(
                    DragGesture(minimumDistance: 10)
                        .onChanged { val in
                            guard !isDraggingReorder,
                                  abs(val.translation.width) > abs(val.translation.height) else { return }
                            let frac = min(1.0, max(0.0, Double(val.location.x / w)))
                            onScrub(frac)
                        }
                )
            }
            .frame(maxWidth: .infinity)
            .frame(height: 30)

            Text(JournalVoiceNoteStorage.formatDuration(shownTime))
                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                .foregroundStyle(isPlaying ? accent : tokens.secondaryInk)
                .padding(.horizontal, 7.5)
                .frame(height: 22)
                .background(tokens.insetSurface.opacity(isDark ? 0.82 : 0.72), in: Capsule(style: .continuous))
                .fixedSize(horizontal: true, vertical: false)

            // Right 34×34 Concentric Remove Circle (Mirrors Left 34×34 Circle for 100% Left-Right Symmetry — Zero Sort Button!)
            Button {
                guard !isDraggingReorder else { return }
                onDelete()
            } label: {
                ZStack {
                    Circle()
                        .fill(tokens.insetSurface.opacity(0.90))
                    Image(systemName: "xmark")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(tokens.secondaryInk.opacity(0.88))
                }
                .frame(width: 34, height: 34)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L.deleteLabel(language))
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .frame(height: 46)
        .background(
            ZStack {
                Capsule(style: .continuous).fill(tokens.elevatedSurface.opacity(isDark ? 0.94 : 0.97))
                Capsule(style: .continuous).fill(accent.opacity(isDraggingReorder ? (isDark ? 0.20 : 0.12) : (isDark ? 0.12 : 0.065)))
            }
        )
        .clipShape(Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(
                    isDraggingReorder
                        ? accent.opacity(0.88)
                        : (isPlaying ? accent.opacity(0.55) : tokens.hairline),
                    lineWidth: (isDraggingReorder || isPlaying) ? 1.25 : 0.8
                )
        )
        .shadow(
            color: Color.black.opacity(isDraggingReorder ? (isDark ? 0.42 : 0.16) : 0.0),
            radius: isDraggingReorder ? 14 : 0,
            x: 0,
            y: isDraggingReorder ? 5 : 0
        )
        .scaleEffect(isDraggingReorder ? 1.024 : 1.0)
        .offset(y: dragVisualOffsetY)
        .zIndex(isDraggingReorder ? 20 : 0)
        .contentShape(Capsule(style: .continuous))
        .simultaneousGesture(holdAndDragReorder)
        .onChange(of: isHoldDragGestureLive) { _, live in
            if !live && isDraggingReorder {
                withAnimation(QuranLiquidSpring.islandMorph) {
                    isDraggingReorder = false
                    dragVisualOffsetY = 0
                    consumedStepCount = 0
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: RichTextCodec.linePitch * 2, alignment: .center)
    }
}

// MARK: - Native iOS 26 / 27 Notes & Journal Workspace (Rich Block Editor + Native To-Do + Gallery Photos + Highlights)

private struct NoteEditorRoute: Identifiable, Hashable {
    let id: UUID
    let note: QuranJournalNote

    init(note: QuranJournalNote) {
        self.id = note.id
        self.note = note
    }

    static func == (lhs: NoteEditorRoute, rhs: NoteEditorRoute) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

private struct FullscreenPhotoItem: Identifiable {
    let id = UUID()
    let fileName: String
    let caption: String?
}

private enum JournalNavRoute: Hashable {
    case editor(NoteEditorRoute)
    case highlights
    case moodTracker
    case lockedVault
    case sharedRoute(HomeRoute)
}

private final class JournalNoteMidYBox {
    var byID: [UUID: CGFloat] = [:]
}

private final class CachedPreviewAttributedBox: NSObject {
    let value: AttributedString
    init(_ value: AttributedString) { self.value = value }
}

struct BookmarksView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var vault = QuranJournalVaultSecurity.shared
    @Namespace private var notesSearchMorphNamespace
    @Namespace private var journalHeaderMorphNamespace

    @State private var notesNavPath: [JournalNavRoute] = []
    @State private var searchText: String = ""
    @State private var showSearchBar: Bool = false
    @State private var showPinSetupForNoteID: UUID? = nil
    @State private var editingHighlight: QuranTextHighlight? = nil
    @State private var fullTafsirTarget: TafsirSheetTarget? = nil
    @State private var previewingCrossLink: JournalVerseCrossLink? = nil
    @State private var sharingNoteStudioTarget: QuranJournalNote? = nil
    @State private var isScrollingJournal: Bool = false
    @State private var scrollHideTask: Task<Void, Never>? = nil
    @State private var liveMoodValenceScrub: Double? = nil
    @FocusState private var isSearchFocused: Bool

    private static let previewAttrCache: NSCache<NSString, CachedPreviewAttributedBox> = {
        let c = NSCache<NSString, CachedPreviewAttributedBox>()
        c.countLimit = 240
        return c
    }()

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filteredJournalNotes: [QuranJournalNote] {
        let q = trimmedSearch.lowercased()
        let lang = store.language
        let base = store.journalNotes.filter { note in
            guard !q.isEmpty else { return true }
            if note.title.lowercased().contains(q) || note.body.lowercased().contains(q) { return true }
            return note.quotedVerses.contains {
                $0.surahName.lowercased().contains(q)
                    || $0.translation(for: lang).lowercased().contains(q)
                    || $0.translationEN.lowercased().contains(q)
                    || $0.translationID.lowercased().contains(q)
            }
        }
        return base.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
            return a.createdAt > b.createdAt
        }
    }

    private var filteredHighlights: [QuranTextHighlight] {
        let q = trimmedSearch.lowercased()
        let lang = store.language
        let base = store.textHighlights
        let matching = q.isEmpty ? base : base.filter { h in
            if h.note.lowercased().contains(q) { return true }
            if h.selectedText.lowercased().contains(q) { return true }
            if let s = repository.surah(h.surahNumber),
               (s.name.lowercased().contains(q) || s.meaning(for: lang).lowercased().contains(q)) {
                return true
            }
            if let a = repository.ayah(surah: h.surahNumber, ayah: h.ayahNumber) {
                return a.translation(for: lang).lowercased().contains(q)
                    || a.translationEN.lowercased().contains(q)
                    || a.translationID.lowercased().contains(q)
            }
            return false
        }
        return matching.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
            return a.updatedAt > b.updatedAt
        }
    }

    private var filteredBookmarks: [QuranBookmark] {
        let q = trimmedSearch.lowercased()
        let lang = store.language
        let base = store.bookmarks.filter(\.isBookmarked)
        let matching = q.isEmpty ? base : base.filter { bm in
            if let s = repository.surah(bm.surahNumber),
               (s.name.lowercased().contains(q) || s.meaning(for: lang).lowercased().contains(q)) {
                return true
            }
            if let a = repository.ayah(surah: bm.surahNumber, ayah: bm.ayahNumber) {
                return a.translation(for: lang).lowercased().contains(q)
                    || a.translationEN.lowercased().contains(q)
                    || a.translationID.lowercased().contains(q)
            }
            return false
        }
        return matching.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
            return a.updatedAt > b.updatedAt
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let currentMoodValence = liveMoodValenceScrub ?? store.dailyMoodValence(for: Date())

        NavigationStack(path: $notesNavPath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                JournalContinuousMoodAtmosphereBackdrop(
                    valence: currentMoodValence,
                    isActivelyScrubbing: liveMoodValenceScrub != nil,
                    isDark: isDarkResolved
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)

                if showSearchBar {
                    notesInlineSearchWorkspace(tokens: t, lang: lang)
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .offset(y: 8)),
                                removal: AnyTransition(.blurReplace)
                            )
                        )
                } else {
                    ScrollViewReader { journalScrollProxy in
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 0) {
                                Color.clear
                                    .frame(height: 68)
                                    .id("journal-root-top")

                                VStack(alignment: .leading, spacing: 15) {
                                    journalNotesSection(tokens: t, lang: lang)
                                }
                                .padding(.horizontal, 18)
                                .quranSmartBottomClearance(hasNavbar: true)
                                .quranAdaptiveCanvasColumn()
                            }
                        }
                        .coordinateSpace(name: "journalScrollViewport")
                        .scrollDismissesKeyboard(.interactively)
                        .onReceive(NotificationCenter.default.publisher(for: .quranActiveTabReselected)) { note in
                            guard (note.userInfo?["index"] as? Int) == 2,
                                  notesNavPath.isEmpty else { return }
                            QuranHaptics.selection()
                            scrollHideTask?.cancel()
                            withAnimation(QuranLiquidSpring.viscous) {
                                isScrollingJournal = false
                                journalScrollProxy.scrollTo("journal-root-top", anchor: .top)
                            }
                        }
                        .onScrollPhaseChange { _, newPhase in
                        guard !filteredJournalNotes.isEmpty else {
                            if isScrollingJournal {
                                withAnimation(QuranLiquidSpring.islandMorph) {
                                    isScrollingJournal = false
                                }
                            }
                            return
                        }
                        if newPhase == .interacting || newPhase == .decelerating || newPhase == .animating {
                            scrollHideTask?.cancel()
                            if !isScrollingJournal {
                                withAnimation(QuranLiquidSpring.islandMorph) {
                                    isScrollingJournal = true
                                }
                            }
                        } else if newPhase == .idle {
                            scheduleTimelineAutoHide()
                        }
                    }
                    .onScrollGeometryChange(for: Int.self) { geo in
                        let rawY = max(0, geo.contentOffset.y + geo.contentInsets.top)
                        return Int((rawY / 24.0).rounded(.down))
                    } action: { oldBand, nextBand in
                        if !filteredJournalNotes.isEmpty && nextBand != oldBand && nextBand >= 1 && !isScrollingJournal {
                            scrollHideTask?.cancel()
                            withAnimation(QuranLiquidSpring.chromeSync) {
                                isScrollingJournal = true
                            }
                        }
                    }
                    .quranStatusBarScrollBlur(syncsRootTabBar: true)
                    }
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.985))
                        )
                    )
                }

                headerBar(tokens: t, lang: lang)
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .quranAdaptiveCanvasColumn()
                    .zIndex(20)
            }
            .quranRootTabBarVisibility()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: JournalNavRoute.self) { destination in
                switch destination {
                case .editor(let route):
                    let liveNote = store.journalNotes.first(where: { $0.id == route.id }) ?? route.note
                    NativeJournalEditorView(
                        initialNote: liveNote,
                        onCloseEditor: {
                            if !notesNavPath.isEmpty {
                                notesNavPath.removeLast()
                            } else {
                                store.isEditingJournalNote = false
                            }
                            if notesNavPath.isEmpty {
                                store.consumeCrossTabReturnIfNeeded(from: .bookmarks)
                            }
                        }
                    )
                    .toolbar(.hidden, for: .navigationBar)
                    .toolbar(.hidden, for: .tabBar)
                    .quranEnableNativeSwipeBack()

                case .highlights:
                    HighlightsSubpageView(
                        onBack: {
                            if !notesNavPath.isEmpty {
                                notesNavPath.removeLast()
                            }
                        },
                        onEditHighlight: { h in
                            editingHighlight = h
                        },
                        onOpenTafsir: { target in
                            fullTafsirTarget = target
                        }
                    )
                    .environmentObject(repository)
                    .environmentObject(store)
                    .environmentObject(audio)
                    .toolbar(.hidden, for: .navigationBar)
                    .toolbar(.hidden, for: .tabBar)
                    .quranEnableNativeSwipeBack()

                case .moodTracker:
                    JournalMoodTrackerSubpageView(
                        onBack: {
                            if !notesNavPath.isEmpty {
                                notesNavPath.removeLast()
                            }
                        },
                        onOpenNote: { targetNote in
                            store.isEditingJournalNote = true
                            notesNavPath.append(.editor(NoteEditorRoute(note: targetNote)))
                        }
                    )
                    .environmentObject(repository)
                    .environmentObject(store)
                    .toolbar(.hidden, for: .navigationBar)
                    .toolbar(.hidden, for: .tabBar)
                    .quranEnableNativeSwipeBack()

                case .lockedVault:
                    LockedJournalVaultSubpageView(
                        onBack: {
                            vault.lockSession()
                            if !notesNavPath.isEmpty {
                                notesNavPath.removeLast()
                            }
                        },
                        onOpenLockedNote: { lockedNote in
                            store.isEditingJournalNote = true
                            notesNavPath.append(.editor(NoteEditorRoute(note: lockedNote)))
                        },
                        onCreateLockedNote: {
                            var fresh = QuranJournalNote(paperStyle: store.defaultJournalPaperStyle, isLocked: true)
                            fresh.syncDerivedFields()
                            store.isEditingJournalNote = true
                            notesNavPath.append(.editor(NoteEditorRoute(note: fresh)))
                        }
                    )
                    .environmentObject(repository)
                    .environmentObject(store)
                    .environmentObject(audio)
                    .toolbar(.hidden, for: .navigationBar)
                    .toolbar(.hidden, for: .tabBar)
                    .quranEnableNativeSwipeBack()

                case .sharedRoute(let homeRoute):
                    QuranSharedHomeRouteDestination(route: homeRoute)
                }
            }
        }
        .onChange(of: store.pendingJournalSharedRoute) { _, nextRoute in
            guard let nextRoute else { return }
            store.pendingJournalSharedRoute = nil
            let wrapped = JournalNavRoute.sharedRoute(nextRoute)
            if notesNavPath.last != wrapped {
                store.isInsideJournalSharedSubpage = true
                notesNavPath.append(wrapped)
            }
        }
        .onChange(of: store.showNewNoteEditor) { _, shouldOpen in
            guard shouldOpen else { return }
            store.showNewNoteEditor = false
            showSearchBar = false
            isSearchFocused = false
            var draft = QuranJournalNote(paperStyle: store.defaultJournalPaperStyle)
            if let preTitle = store.pendingPrefilledNoteTitle {
                draft.title = preTitle
                store.pendingPrefilledNoteTitle = nil
            }
            if let preDate = store.pendingPrefilledNoteDate {
                draft.createdAt = preDate
                store.pendingPrefilledNoteDate = nil
            }
            if let quoted = store.pendingQuoteDraft {
                let excerpt = store.pendingTafsirExcerpt
                let trailingText = (excerpt != nil && !excerpt!.isEmpty) ? "\(excerpt!)\n\n" : ""
                draft.quotedVerses = [quoted]
                draft.blocks = [
                    .quote(id: UUID(), verse: quoted),
                    .text(id: UUID(), plainText: trailingText, rtfBase64: nil)
                ]
                draft.syncDerivedFields()
                store.pendingQuoteDraft = nil
                store.pendingTafsirExcerpt = nil
            }
            notesNavPath.append(.editor(NoteEditorRoute(note: draft)))
            store.isEditingJournalNote = true
        }
        .onChange(of: store.pendingOpenNoteID) { _, targetID in
            guard let targetID else { return }
            store.pendingOpenNoteID = nil
            guard let targetNote = store.journalNotes.first(where: { $0.id == targetID }),
                  (!targetNote.isLocked || vault.isSessionUnlocked) else { return }
            showSearchBar = false
            isSearchFocused = false
            store.isEditingJournalNote = true
            notesNavPath = [.editor(NoteEditorRoute(note: targetNote))]
        }
        .onChange(of: scenePhase) { _, nextPhase in
            if nextPhase != .active {
                vault.lockSession()
                if notesNavPath.contains(.lockedVault) {
                    notesNavPath.removeAll { $0 == .lockedVault }
                    store.isInsideLockedVaultSubpage = false
                }
            }
        }
        .onAppear {
            if let targetID = store.pendingOpenNoteID {
                store.pendingOpenNoteID = nil
                if let targetNote = store.journalNotes.first(where: { $0.id == targetID }),
                   (!targetNote.isLocked || vault.isSessionUnlocked) {
                    store.isEditingJournalNote = true
                    notesNavPath = [.editor(NoteEditorRoute(note: targetNote))]
                }
            }
            if !store.showNewNoteEditor && store.pendingQuoteDraft == nil {
                store.isEditingJournalNote = notesNavPath.contains {
                    if case .editor = $0 { return true }
                    return false
                }
            }
            store.isInsideHighlightsSubpage = notesNavPath.contains(.highlights)
            store.isInsideMoodTrackerSubpage = notesNavPath.contains(.moodTracker)
            store.isInsideLockedVaultSubpage = notesNavPath.contains(.lockedVault)
            store.isInsideJournalSharedSubpage = notesNavPath.contains {
                if case .sharedRoute = $0 { return true }
                return false
            }
            #if targetEnvironment(simulator)
            if let scene = ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"] {
                if scene.contains("share") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.40) {
                        sharingNoteStudioTarget = store.journalNotes.first
                    }
                } else if scene.contains("moods") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        store.isInsideMoodTrackerSubpage = true
                        notesNavPath = [.moodTracker]
                    }
                }
            }
            #endif
        }
        .onChange(of: notesNavPath) { oldPath, newPath in
            let editing = newPath.contains {
                if case .editor = $0 { return true }
                return false
            }
            let inHighlights = newPath.contains(.highlights)
            let inMoodTracker = newPath.contains(.moodTracker)
            let inVault = newPath.contains(.lockedVault)
            let inShared = newPath.contains {
                if case .sharedRoute = $0 { return true }
                return false
            }
            if !inVault && !editing {
                vault.lockSession()
            }
            if editing || inHighlights || inMoodTracker || inVault || inShared {
                scrollHideTask?.cancel()
                isScrollingJournal = false
            }
            if store.selectedTab == .bookmarks {
                QuranTabBarAnimator.syncStoreSubscreenState(!newPath.isEmpty, animated: true)
            }
            if store.isEditingJournalNote != editing { store.isEditingJournalNote = editing }
            if store.isInsideHighlightsSubpage != inHighlights { store.isInsideHighlightsSubpage = inHighlights }
            if store.isInsideMoodTrackerSubpage != inMoodTracker { store.isInsideMoodTrackerSubpage = inMoodTracker }
            if store.isInsideLockedVaultSubpage != inVault { store.isInsideLockedVaultSubpage = inVault }
            if store.isInsideJournalSharedSubpage != inShared { store.isInsideJournalSharedSubpage = inShared }
            if !oldPath.isEmpty && newPath.isEmpty {
                store.consumeCrossTabReturnIfNeeded(from: .bookmarks)
            }
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab != .bookmarks {
                isSearchFocused = false
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .quranActiveTabReselected)) { note in
            guard (note.userInfo?["index"] as? Int) == 2,
                  notesNavPath.isEmpty,
                  showSearchBar else { return }
            QuranHaptics.selection()
            isSearchFocused = false
            withAnimation(QuranLiquidSpring.islandMorph) {
                showSearchBar = false
                searchText = ""
            }
        }
        .quranDrawer(item: $editingHighlight) { item in
            HighlightQuickEditSheet(highlight: item)
                .environmentObject(repository)
                .environmentObject(store)
        }
        .quranDrawer(item: $fullTafsirTarget) { item in
            TafsirReaderSheet(surah: item.surah, initialAyahNumber: item.initialAyahNumber)
                .environmentObject(store)
                .environmentObject(tafsir)
        }
        .quranDrawer(item: $previewingCrossLink) { link in
            JournalVerseQuickPreviewSheet(link: link)
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(audio)
        }
        .quranDrawer(item: $sharingNoteStudioTarget) { targetNote in
            QuranShareCardStudioSheet(payload: .note(targetNote))
                .environmentObject(store)
        }
        .quranDrawer(
            isPresented: Binding(
                get: { showPinSetupForNoteID != nil },
                set: { if !$0 { showPinSetupForNoteID = nil } }
            )
        ) {
            JournalVaultPinManagerSheet {
                if let targetID = showPinSetupForNoteID {
                    showPinSetupForNoteID = nil
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.setLockJournalNote(id: targetID, locked: true)
                    }
                    store.showToast(
                        L.m(lang, en: "Note locked", id: "Catatan dikunci", nl: "Notitie vergrendeld", fr: "Note verrouillée", de: "Notiz gesperrt", zh: "札记已锁定", ja: "ノートをロックしました")
                    )
                }
            }
            .environmentObject(store)
        }
    }

    @ViewBuilder
    private func notesGlassMorphContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    private func headerBar(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        notesGlassMorphContainer {
            HStack(spacing: 8) {
                if showSearchBar {
                    // Expanded Top Native Liquid Glass Search Bar (Identical UX to Read Tab!)
                    HStack(spacing: 9) {
                        QuranRoundedIcon(glyph: .searchLens, size: 15, strokeWidth: 1.85)
                            .foregroundStyle(t.accent)
                            .matchedGeometryEffect(id: "notesLensGlyph", in: notesSearchMorphNamespace)

                        TextField(L.searchNotesPlaceholder(lang), text: $searchText)
                            .font(.system(size: 14.5))
                            .foregroundStyle(t.primaryInk)
                            .focused($isSearchFocused)
                            .submitLabel(.search)

                        if !searchText.isEmpty {
                            Button {
                                QuranHaptics.light()
                                searchText = ""
                            } label: {
                                QuranRoundedIcon(glyph: .closeCross, size: 10.5, strokeWidth: 2.0)
                                    .foregroundStyle(t.secondaryInk)
                                    .frame(width: 24, height: 24)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .modifier(NotesSearchGlassMorphCapsuleModifier(glassID: "notes-search-glass", namespace: notesSearchMorphNamespace))

                    Button {
                        QuranHaptics.selection()
                        isSearchFocused = false
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            showSearchBar = false
                            searchText = ""
                        }
                    } label: {
                        QuranRoundedIcon(glyph: .closeCross, size: 13, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .transition(QuranTransition.microPop)
                    .accessibilityLabel(L.cancelLabelShort(lang))
                } else {
                    Text(L.savedTitle(lang))
                        .id("journal-header-title")
                        .font(.system(size: 15.5, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .modifier(JournalHeaderMorphGlassModifier(glassID: "journal-title-pill-glass", namespace: journalHeaderMorphNamespace))
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .leading)),
                                removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .leading))
                            )
                        )

                    Spacer()

                    Button {
                        QuranHaptics.selection()
                        isSearchFocused = false
                        store.isInsideHighlightsSubpage = true
                        notesNavPath.append(.highlights)
                    } label: {
                        QuranRoundedBookmarkIcon(size: 16.5, filled: false, strokeWidth: 1.75)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.84, anchor: .trailing)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.84, anchor: .trailing))
                        )
                    )
                    .accessibilityLabel(L.filterAll(lang))

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            showSearchBar = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                            isSearchFocused = true
                        }
                    } label: {
                        QuranRoundedIcon(glyph: .searchLens, size: 15, strokeWidth: 1.8)
                            .foregroundStyle(t.primaryInk)
                            .matchedGeometryEffect(id: "notesLensGlyph", in: notesSearchMorphNamespace)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .modifier(NotesSearchGlassMorphOrbModifier(glassID: "notes-search-glass", namespace: notesSearchMorphNamespace))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.searchTitle(lang))

                    Button {
                        QuranHaptics.soft()
                        isSearchFocused = false
                        store.isEditingJournalNote = true
                        notesNavPath.append(.editor(NoteEditorRoute(note: QuranJournalNote(paperStyle: store.defaultJournalPaperStyle))))
                    } label: {
                        QuranFeatherQuillIcon(size: 16.5, strokeWidth: 1.75)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.84, anchor: .trailing)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.84, anchor: .trailing))
                        )
                    )
                    .accessibilityLabel(L.newNoteTitle(lang))
                }
            }
            .animation(QuranLiquidSpring.islandMorph, value: showSearchBar)
        }
    }

    private func notesInlineSearchWorkspace(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let notes = filteredJournalNotes
        let highlights = filteredHighlights
        let bms = filteredBookmarks

        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                if trimmedSearch.isEmpty {
                    if !notes.isEmpty {
                        Text(L.filterJournal(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)

                        LazyVStack(spacing: 10) {
                            ForEach(notes.prefix(6)) { note in
                                swipeableNoteRow(note, tokens: t, lang: lang)
                            }
                        }
                    }

                    if !highlights.isEmpty {
                        Text(L.filterAll(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)

                        LazyVStack(spacing: 10) {
                            ForEach(highlights.prefix(6)) { h in
                                textHighlightCardItem(h, lang: lang)
                            }
                        }
                    }

                    if !bms.isEmpty {
                        Text(L.bookmarkedSectionLabel(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.leading, 2)

                        LazyVStack(spacing: 10) {
                            ForEach(bms.prefix(6)) { bm in
                                bookmarkCardItem(bm, lang: lang)
                            }
                        }
                    }

                    if notes.isEmpty && highlights.isEmpty && bms.isEmpty {
                        VStack(spacing: 8) {
                            QuranRoundedIcon(glyph: .searchLens, size: 22, strokeWidth: 1.6)
                                .foregroundStyle(t.secondaryInk.opacity(0.6))
                            Text(L.m(lang, en: "Search your journal and highlights", id: "Cari di dalam jurnal dan sorotan ayat", nl: "Zoek in je dagboek en markeringen", fr: "Rechercher dans votre journal et vos surlignages", de: "Journal und Markierungen durchsuchen", zh: "搜索札记与高亮内容", ja: "ジャーナルとハイライトを検索"))
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 44)
                        .quranEditorialSurface(cornerRadius: 18)
                    }
                } else {
                    if notes.isEmpty && highlights.isEmpty && bms.isEmpty {
                        emptySearchCard(tokens: t, lang: lang)
                    } else {
                        if !notes.isEmpty {
                            Text("\(L.filterJournal(lang)) (\(notes.count))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            LazyVStack(spacing: 10) {
                                ForEach(notes) { note in
                                    swipeableNoteRow(note, tokens: t, lang: lang)
                                }
                            }
                        }

                        if !highlights.isEmpty {
                            Text("\(L.filterAll(lang)) (\(highlights.count))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            LazyVStack(spacing: 10) {
                                ForEach(highlights) { h in
                                    textHighlightCardItem(h, lang: lang)
                                }
                            }
                        }

                        if !bms.isEmpty {
                            Text("\(L.bookmarkedSectionLabel(lang)) (\(bms.count))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            LazyVStack(spacing: 10) {
                                ForEach(bms) { bm in
                                    bookmarkCardItem(bm, lang: lang)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 70)
            .quranSmartBottomClearance(hasNavbar: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollDismissesKeyboard(.interactively)
        .quranStatusBarScrollBlur(syncsRootTabBar: true)
    }

    // MARK: Journal Notes List (Pinned Full-Title + Chronological Vertical Timeline)

    private func journalNotesSection(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let notes = filteredJournalNotes
        let pinned = notes.filter(\.isPinned)
        let others = notes.filter { !$0.isPinned }

        return VStack(alignment: .leading, spacing: 14) {
            if notes.isEmpty {
                if !trimmedSearch.isEmpty {
                    emptySearchCard(tokens: t, lang: lang)
                } else {
                    DailyMoodLiquidGlassBar(
                        tokens: t,
                        lang: lang,
                        isDark: isDarkResolved,
                        liveValenceScrub: $liveMoodValenceScrub,
                        onOpenMoodTracker: { openMoodTrackerPage() }
                    )

                    VStack(spacing: 12) {
                        QuranFeatherQuillIcon(size: 27, strokeWidth: 1.65)
                            .foregroundStyle(t.accent.opacity(0.80))
                        Text(L.emptyJournal(lang))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text(L.emptyJournalHint(lang))
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 18)

                        QuranPrimaryPill(title: L.newNoteTitle(lang)) {
                            QuranHaptics.soft()
                            store.isEditingJournalNote = true
                            notesNavPath.append(.editor(NoteEditorRoute(note: QuranJournalNote(paperStyle: store.defaultJournalPaperStyle))))
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 42)
                    .quranEditorialSurface(cornerRadius: 20)
                }
            } else {
                if !pinned.isEmpty {
                    LazyVStack(spacing: 10) {
                        ForEach(pinned) { note in
                            swipeableNoteRow(note, tokens: t, lang: lang)
                        }
                    }
                }

                // Left Continuous Liquid Glass Mood Slider Pillbar + Right Morphing Lock Vault Orb
                if trimmedSearch.isEmpty {
                    DailyMoodLiquidGlassBar(
                        tokens: t,
                        lang: lang,
                        isDark: isDarkResolved,
                        liveValenceScrub: $liveMoodValenceScrub,
                        onOpenMoodTracker: { openMoodTrackerPage() }
                    )
                    .padding(.top, pinned.isEmpty ? 0 : 2)
                }

                if !others.isEmpty {
                    journalScrollRevealList(others, tokens: t, lang: lang)
                }
            }
        }
    }

    private func scheduleTimelineAutoHide() {
        scrollHideTask?.cancel()
        scrollHideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_150_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.44, dampingFraction: 0.76)) {
                isScrollingJournal = false
            }
        }
    }

    private func openMoodTrackerPage() {
        isSearchFocused = false
        showSearchBar = false
        store.isInsideMoodTrackerSubpage = true
        if !notesNavPath.contains(.moodTracker) {
            notesNavPath.append(.moodTracker)
        }
    }

    private func openLockedVaultPage() {
        isSearchFocused = false
        showSearchBar = false
        vault.isSessionUnlocked = true
        store.isInsideLockedVaultSubpage = true
        if !notesNavPath.contains(.lockedVault) {
            notesNavPath.append(.lockedVault)
        }
    }

    private func journalScrollRevealList(
        _ notes: [QuranJournalNote],
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let cal = Calendar.current
        let solidRailColor = JournalContinuousTimelineCellRail.resolvedSolidRailColor(
            accent: t.accent,
            canvas: t.canvas,
            isDark: isDarkResolved
        )

        return LazyVStack(spacing: 0) {
            ForEach(Array(notes.enumerated()), id: \.element.id) { index, note in
                let isFirstOfDay: Bool = {
                    guard index > 0 else { return true }
                    return !cal.isDate(notes[index - 1].createdAt, inSameDayAs: note.createdAt)
                }()
                let isLastItem = (index == notes.count - 1)
                let dotColor: Color = {
                    if note.tint != .none { return note.tint.swatchColor }
                    let dayMoodVal = cal.isDateInToday(note.createdAt)
                        ? (liveMoodValenceScrub ?? store.existingDailyMoodValence(for: note.createdAt))
                        : store.existingDailyMoodValence(for: note.createdAt)
                    if let mv = dayMoodVal, abs(mv) >= 0.09 {
                        return ContinuousMoodSpectrum.sample(valence: mv, isDark: isDarkResolved).accent
                    }
                    return t.accent
                }()
                let dayMoodValence: Double? = cal.isDateInToday(note.createdAt)
                    ? (liveMoodValenceScrub ?? store.existingDailyMoodValence(for: note.createdAt))
                    : store.existingDailyMoodValence(for: note.createdAt)
                let dateTopPad: CGFloat = (index == 0) ? 0 : 7
                let datePillH: CGFloat = 22
                let dateBottomPad: CGFloat = 7
                let expandedHeaderH: CGFloat = dateTopPad + datePillH + dateBottomPad
                let activeHeaderH: CGFloat = (isFirstOfDay && isScrollingJournal) ? expandedHeaderH : 0

                VStack(alignment: .leading, spacing: 0) {
                    if isFirstOfDay {
                        // Flush-left with the Mood Slider Pillbar above (`leading = 0`), with 22x22 Liquid Glass Mood Orb centered directly on the vertical timeline rail (`x = 11`)!
                        JournalTimelineDateDividerPill(
                            date: note.createdAt,
                            language: lang,
                            tokens: t,
                            moodValence: dayMoodValence,
                            isDark: isDarkResolved,
                            isVisible: isScrollingJournal
                        )
                        .padding(.top, dateTopPad)
                        .padding(.bottom, dateBottomPad)
                        .frame(height: activeHeaderH, alignment: .top)
                        .opacity(isScrollingJournal ? 1.0 : 0.0)
                        .clipped()
                        .zIndex(2)
                    }

                    swipeableNoteRow(note, tokens: t, lang: lang)
                        .padding(.leading, isScrollingJournal ? 24 : 0)
                        .padding(.bottom, isLastItem ? 0 : 10)
                }
                .background(alignment: .topLeading) {
                    JournalContinuousTimelineCellRail(
                        isFirstCell: index == 0,
                        isLastCell: isLastItem,
                        hasDateHeader: isFirstOfDay,
                        pillTopY: dateTopPad,
                        pillBottomY: dateTopPad + datePillH,
                        noteDotY: activeHeaderH + 22.0,
                        isActiveNode: isFirstOfDay,
                        isFirstOfDay: isFirstOfDay,
                        dotColor: dotColor,
                        solidRailColor: solidRailColor,
                        surfaceColor: t.elevatedSurface,
                        isVisible: isScrollingJournal
                    )
                }
                .animation(QuranLiquidSpring.islandMorph, value: isScrollingJournal)
            }
        }
    }

    private func swipeableNoteRow(
        _ note: QuranJournalNote,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        QuranSwipeActionRow(
            cornerRadius: 18,
            leadingAction: QuranSwipeActionSpec(
                title: note.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang),
                systemIcon: note.isPinned ? "star.slash.fill" : "star.fill",
                tint: t.accent,
                action: {
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.togglePinJournalNote(id: note.id)
                    }
                }
            ),
            trailingAction: QuranSwipeActionSpec(
                title: L.deleteLabel(lang),
                systemIcon: "trash.fill",
                tint: Color(red: 0.86, green: 0.27, blue: 0.25),
                action: {
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.deleteJournalNote(id: note.id)
                    }
                }
            ),
            onTap: {
                QuranHaptics.light()
                isSearchFocused = false
                store.isEditingJournalNote = true
                notesNavPath.append(.editor(NoteEditorRoute(note: note)))
            }
        ) {
            noteCard(note, tokens: t, lang: lang)
        }
    }

    private func emptySearchCard(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(spacing: 8) {
            QuranRoundedIcon(glyph: .searchLens, size: 22, weight: .regular)
                .foregroundStyle(t.secondaryInk.opacity(0.6))
            Text(L.noResults(lang, trimmedSearch))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(t.primaryInk)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func noteCard(_ note: QuranJournalNote, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let isDark = isDarkResolved
        let accent = note.tint != .none ? note.tint.swatchColor : t.accent
        let wash = note.tint != .none ? note.tint.washColor(isDark: isDark).opacity(0.42) : Color.clear

        return noteCardBody(note, accent: accent, wash: wash, isDark: isDark, tokens: t, lang: lang)
            .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contextMenu {
                noteContextMenu(note, isDark: isDark, lang: lang)
            }
    }

    private func duplicateJournalNote(_ note: QuranJournalNote, lang: AppLanguage) {
        QuranHaptics.selection()
        let copyTitle = note.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let suffix = L.m(lang, en: "Copy", id: "Salinan", nl: "Kopie", fr: "Copie", de: "Kopie", zh: "副本", ja: "コピー")
        var blockMap: [String: String] = [:]
        let clonedBlocks: [JournalContentBlock] = note.blocks.map { block in
            switch block {
            case .text(_, let plain, let rtf):
                return .text(id: UUID(), plainText: plain, rtfBase64: rtf)
            case .checklist(let oldID, let items):
                let newID = UUID()
                if let title = note.checklistTitles[oldID.uuidString] {
                    blockMap[newID.uuidString] = title
                }
                let clonedItems = items.map { JournalTodoItem(id: UUID(), text: $0.text, isCompleted: $0.isCompleted) }
                return .checklist(id: newID, items: clonedItems)
            case .quote(_, let v):
                return .quote(id: UUID(), verse: v)
            case .photo(_, let fileName, let cap):
                return .photo(id: UUID(), fileName: fileName, caption: cap)
            case .timestamp(_, let stampDate):
                return .timestamp(id: UUID(), date: stampDate)
            case .voiceNote(_, let fileName, let dur, let samples):
                let copiedFile = JournalVoiceNoteStorage.duplicateFile(named: fileName) ?? fileName
                return .voiceNote(id: UUID(), fileName: copiedFile, durationSeconds: dur, waveformSamples: samples)
            }
        }
        var duplicated = QuranJournalNote(
            title: copyTitle.isEmpty ? "" : "\(copyTitle) (\(suffix))",
            body: note.body,
            tags: note.tags,
            tint: note.tint,
            paperStyle: note.paperStyle,
            atmosphere: note.atmosphere,
            quotedVerses: note.quotedVerses,
            blocks: clonedBlocks,
            checklistTitles: blockMap,
            isPinned: false,
            createdAt: Date(),
            updatedAt: Date()
        )
        duplicated.syncDerivedFields()
        withAnimation(QuranLiquidSpring.viscous) {
            store.saveJournalNote(duplicated, silent: true)
        }
        store.showToast(
            L.m(lang, en: "Note duplicated", id: "Catatan diduplikasi", nl: "Notitie gedupliceerd", fr: "Note dupliquée", de: "Notiz dupliziert", zh: "已复制札记", ja: "ノートを複製しました")
        )
    }

    private func copyNotePlainText(_ note: QuranJournalNote, lang: AppLanguage) {
        QuranHaptics.selection()
        var parts: [String] = []
        let cleanTitle = note.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanTitle.isEmpty {
            parts.append(cleanTitle)
        }
        let cleanBody = note.body.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanBody.isEmpty {
            parts.append(cleanBody)
        }
        for q in note.quotedVerses {
            parts.append("QS. \(q.surahName) (\(q.referenceBadge)): \"\(q.translation(for: lang))\"")
        }
        UIPasteboard.general.string = parts.joined(separator: "\n\n")
        store.showToast(
            L.m(lang, en: "Copied to clipboard", id: "Teks catatan disalin", nl: "Gekopieerd", fr: "Texte copié", de: "Text kopiert", zh: "已复制文本", ja: "テキストをコピーしました")
        )
    }

    @ViewBuilder
    private func noteContextMenu(_ note: QuranJournalNote, isDark: Bool, lang: AppLanguage) -> some View {
        Button {
            withAnimation(QuranLiquidSpring.viscous) {
                store.togglePinJournalNote(id: note.id)
            }
        } label: {
            Label(note.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang), systemImage: note.isPinned ? "star.slash" : "star")
        }
        Button {
            copyNotePlainText(note, lang: lang)
        } label: {
            Label(
                L.m(lang, en: "Copy Text", id: "Salin Teks", nl: "Kopieer tekst", fr: "Copier le texte", de: "Text kopieren", zh: "复制文本", ja: "テキストをコピー"),
                systemImage: "doc.on.doc"
            )
        }
        Button {
            duplicateJournalNote(note, lang: lang)
        } label: {
            Label(
                L.m(lang, en: "Duplicate", id: "Duplikat Catatan", nl: "Dupliceer", fr: "Dupliquer", de: "Duplizieren", zh: "创建副本", ja: "複製"),
                systemImage: "plus.square.on.square"
            )
        }
        Button {
            QuranHaptics.selection()
            var targetNote = note
            targetNote.syncDerivedFields()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                sharingNoteStudioTarget = targetNote
            }
        } label: {
            Label(L.shareCard(lang), systemImage: "square.and.arrow.up")
        }
        Divider()
        Button(role: .destructive) {
            withAnimation(QuranLiquidSpring.viscous) {
                store.deleteJournalNote(id: note.id)
            }
        } label: {
            Label(L.deleteLabel(lang), systemImage: "trash")
        }
    }

    private enum NotePreviewSlice: Identifiable {
        case text(id: UUID, content: String, rtfBase64: String?)
        case checklist(id: UUID, title: String, items: [JournalTodoItem], doneCount: Int, totalCount: Int)
        case quote(id: UUID, verse: QuotedVerse)
        case photos(id: UUID, fileNames: [String])
        case timestamp(id: UUID, date: Date)
        case voiceNote(id: UUID, durationSeconds: Double, waveformSamples: [Float])

        var id: UUID {
            switch self {
            case .text(let id, _, _), .checklist(let id, _, _, _, _), .quote(let id, _), .photos(let id, _), .timestamp(let id, _), .voiceNote(let id, _, _):
                return id
            }
        }
    }

    private func inlinePreviewAttributedText(
        content: String,
        rtfBase64: String?,
        ink: Color,
        accent: Color,
        isDark: Bool
    ) -> AttributedString {
        guard let rtfBase64 else {
            var plain = AttributedString(content)
            plain.foregroundColor = ink
            return plain
        }
        let cacheKey = "\(content.hashValue)-\(rtfBase64.hashValue)-\(isDark ? 1 : 0)" as NSString
        if let hit = Self.previewAttrCache.object(forKey: cacheKey) {
            return hit.value
        }
        let uiInk = RichTextCodec.resolvedUIColor(ink, isDark: isDark)
        let uiAccent = RichTextCodec.resolvedUIColor(accent, isDark: isDark)
        let nsAttr = RichTextCodec.decode(
            plainText: content,
            rtfBase64: rtfBase64,
            inkColor: uiInk,
            accentColor: uiAccent,
            isDark: isDark
        )
        let trimmed = nsAttr.string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            var plain = AttributedString(content)
            plain.foregroundColor = ink
            return plain
        }
        var out = AttributedString(trimmed)
        out.foregroundColor = ink
        let fullNS = nsAttr.string as NSString
        let trimRangeInFull = fullNS.range(of: trimmed)
        let highlightFill = accent.opacity(isDark ? 0.30 : 0.22)
        nsAttr.enumerateAttribute(.backgroundColor, in: NSRange(location: 0, length: nsAttr.length), options: []) { val, range, _ in
            guard val != nil, trimRangeInFull.location != NSNotFound else { return }
            let inter = NSIntersectionRange(range, trimRangeInFull)
            guard inter.length > 0 else { return }
            let localStart = inter.location - trimRangeInFull.location
            let localNS = NSRange(location: localStart, length: inter.length)
            if let strRange = Range(localNS, in: trimmed),
               let attrStart = AttributedString.Index(strRange.lowerBound, within: out),
               let attrEnd = AttributedString.Index(strRange.upperBound, within: out) {
                out[attrStart..<attrEnd].backgroundColor = highlightFill
            }
        }
        Self.previewAttrCache.setObject(CachedPreviewAttributedBox(out), forKey: cacheKey)
        return out
    }

    private func orderedPreviewSlices(for note: QuranJournalNote) -> [NotePreviewSlice] {
        var slices: [NotePreviewSlice] = []
        var bufferedPhotos: [String] = []
        var bufferedPhotoID = UUID()

        func flushPhotos() {
            if !bufferedPhotos.isEmpty {
                slices.append(.photos(id: bufferedPhotoID, fileNames: bufferedPhotos))
                bufferedPhotos = []
            }
        }

        for block in note.blocks {
            switch block {
            case .text(let id, let plain, let rtf):
                let trimmed = plain.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    flushPhotos()
                    slices.append(.text(id: id, content: trimmed, rtfBase64: rtf))
                }
            case .checklist(let id, let items):
                let meaningful = items.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                let listTitle = note.checklistTitle(for: id).trimmingCharacters(in: .whitespacesAndNewlines)
                if !meaningful.isEmpty || !listTitle.isEmpty {
                    flushPhotos()
                    let done = meaningful.filter(\.isCompleted).count
                    slices.append(.checklist(id: id, title: listTitle, items: meaningful, doneCount: done, totalCount: meaningful.count))
                }
            case .quote(let id, let verse):
                flushPhotos()
                slices.append(.quote(id: id, verse: verse))
            case .photo(let id, let fileName, _):
                if bufferedPhotos.isEmpty { bufferedPhotoID = id }
                bufferedPhotos.append(fileName)
            case .timestamp(let id, let stampDate):
                flushPhotos()
                slices.append(.timestamp(id: id, date: stampDate))
            case .voiceNote(let id, _, let dur, let samples):
                flushPhotos()
                slices.append(.voiceNote(id: id, durationSeconds: dur, waveformSamples: samples))
            }
        }
        flushPhotos()
        return Array(slices.prefix(4))
    }

    private func unquotedCrossLinks(for note: QuranJournalNote) -> [JournalVerseCrossLink] {
        var quotedIDs = Set<String>()
        for q in note.quotedVerses {
            quotedIDs.insert("\(q.surahNumber):\(q.ayahNumber)-\(q.resolvedEndAyah)")
        }
        let detected = JournalVerseCrossLinkDetector.detect(in: note.body, repository: repository, limit: 4)
        return detected.filter { !quotedIDs.contains($0.id) }
    }

    @ViewBuilder
    private func notePreviewSliceRow(
        _ slice: NotePreviewSlice,
        accent: Color,
        isDark: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        switch slice {
        case .text(_, let content, let rtf):
            Text(
                inlinePreviewAttributedText(
                    content: content,
                    rtfBase64: rtf,
                    ink: t.primaryInk.opacity(isDark ? 0.88 : 0.80),
                    accent: accent,
                    isDark: isDark
                )
            )
            .font(.system(size: 13))
            .lineSpacing(3.2)
            .lineLimit(2)
            .frame(maxWidth: .infinity, alignment: .leading)

        case .checklist(_, let listTitle, let items, let doneCount, let totalCount):
            VStack(alignment: .leading, spacing: 5) {
                if !listTitle.isEmpty {
                    Text(listTitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                }
                ForEach(items.prefix(2)) { item in
                    HStack(spacing: 7) {
                        Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(item.isCompleted ? accent : t.secondaryInk.opacity(0.65))
                        Text(item.text)
                            .font(.system(size: 12.5))
                            .strikethrough(item.isCompleted, color: t.secondaryInk.opacity(0.6))
                            .foregroundStyle(item.isCompleted ? t.secondaryInk.opacity(0.65) : t.primaryInk.opacity(0.88))
                            .lineLimit(1)
                    }
                }
                if totalCount > 2 {
                    let extraCount = totalCount - 2
                    Text("+\(extraCount) · \(doneCount)/\(totalCount)")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.72))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(t.insetSurface.opacity(0.55), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

        case .quote(_, let quote):
            quotedSnippetChip(quote, accent: accent, isDark: isDark, tokens: t, lang: lang)

        case .timestamp(_, let stampDate):
            HStack(spacing: 4.5) {
                Image(systemName: "clock")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(accent)
                Text(stampDate.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
            }
            .padding(.horizontal, 9)
            .frame(height: 22)
            .quranGlassCapsule(interactive: false)

        case .voiceNote(_, let dur, let samples):
            HStack(spacing: 8) {
                Image(systemName: "waveform")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(width: 24, height: 24)
                    .background(accent.opacity(isDark ? 0.22 : 0.13), in: Circle())

                let barTint = accent.opacity(isDark ? 0.72 : 0.58)
                Canvas { ctx, size in
                    let midY = size.height * 0.5
                    let count = min(24, max(10, Int(size.width / 4.2)))
                    let barW: CGFloat = 2.2
                    let step = count > 1 ? (size.width - CGFloat(count) * barW) / CGFloat(count - 1) : 2.0
                    for i in 0..<count {
                        let amp = JournalVoiceNoteStorage.sampledAmplitude(samples, barIndex: i, barCount: count, minFloor: 0.12)
                        let h = max(3.0, (size.height - 2.0) * amp)
                        let rect = CGRect(x: CGFloat(i) * (barW + step), y: midY - h * 0.5, width: barW, height: h)
                        ctx.fill(Path(roundedRect: rect, cornerRadius: 1.1), with: .color(barTint))
                    }
                }
                .frame(maxWidth: 132)
                .frame(height: 18)

                Text(JournalVoiceNoteStorage.formatDuration(dur))
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
            }
            .padding(.leading, 6)
            .padding(.trailing, 11)
            .frame(height: 32)
            .background(t.insetSurface.opacity(isDark ? 0.65 : 0.72), in: Capsule(style: .continuous))

        case .photos(_, let fileNames):
            if fileNames.count == 1,
               let thumb = JournalPhotoStorage.loadThumbnail(named: fileNames[0], maxPixelSize: 420) {
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: 82)
                    .overlay {
                        Image(uiImage: thumb)
                            .resizable()
                            .scaledToFill()
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(t.hairline, lineWidth: 0.7)
                    )
            } else if fileNames.count > 1 {
                HStack(spacing: 7) {
                    ForEach(Array(fileNames.prefix(3).enumerated()), id: \.offset) { idx, fName in
                        if let thumb = JournalPhotoStorage.loadThumbnail(named: fName, maxPixelSize: 260) {
                            ZStack(alignment: .bottomTrailing) {
                                Color.clear
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 72)
                                    .overlay {
                                        Image(uiImage: thumb)
                                            .resizable()
                                            .scaledToFill()
                                    }
                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .strokeBorder(t.hairline, lineWidth: 0.7)
                                    )

                                if idx == 2 && fileNames.count > 3 {
                                    let extraPhotos = fileNames.count - 3
                                    Text("+\(extraPhotos)")
                                        .font(.system(size: 10, weight: .bold).monospacedDigit())
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.black.opacity(0.62), in: Capsule())
                                        .padding(5)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func noteCardBody(
        _ note: QuranJournalNote,
        accent: Color,
        wash: Color,
        isDark: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let allPreviewSlices = orderedPreviewSlices(for: note)
        let previewSlices = note.isPinned ? Array(allPreviewSlices.prefix(2)) : allPreviewSlices
        let pageFill = note.tint.journalPageColor(isDark: isDark, fallback: t.elevatedSurface)
        let cardShape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let explicitTitle = note.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasExplicitTitle = !explicitTitle.isEmpty

        return VStack(alignment: .leading, spacing: 9) {
            // Only show a Title Row if the user actually filled in a Title — untitled notes never show a fake/duplicated title!
            if hasExplicitTitle {
                HStack(alignment: note.isPinned ? .top : .center, spacing: 8) {
                    if note.isPinned {
                        ZStack {
                            Circle()
                                .fill(accent.opacity(isDark ? 0.22 : 0.13))
                            QuranSymmetricalPinIcon(size: 12.5, filled: true, strokeWidth: 1.75)
                                .foregroundStyle(accent)
                        }
                        .frame(width: 24, height: 24)
                        .padding(.top, 0.5)
                    }

                    Text(explicitTitle)
                        .font(.system(size: note.isPinned ? 15.5 : 15, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(note.isPinned ? nil : 1)
                        .fixedSize(horizontal: false, vertical: note.isPinned)
                        .multilineTextAlignment(.leading)

                    Spacer(minLength: 4)

                    Text(note.createdAt, style: .date)
                        .font(.system(size: 11).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.82))
                        .padding(.top, note.isPinned ? 2 : 0)
                }
            } else if note.isPinned {
                HStack(spacing: 6) {
                    ZStack {
                        Circle()
                            .fill(accent.opacity(isDark ? 0.22 : 0.13))
                        QuranSymmetricalPinIcon(size: 11.5, filled: true, strokeWidth: 1.75)
                            .foregroundStyle(accent)
                    }
                    .frame(width: 22, height: 22)

                    Spacer(minLength: 4)

                    Text(note.createdAt, style: .date)
                        .font(.system(size: 11).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.78))
                }
            }

            // Exact Block-Order Preview Slices (Matches Order Authored Inside Note — Inline Highlight Strictly on Highlighted Text!)
            ForEach(previewSlices) { slice in
                notePreviewSliceRow(slice, accent: accent, isDark: isDark, tokens: t, lang: lang)
            }

            let cardCrossLinks = unquotedCrossLinks(for: note)
            if !cardCrossLinks.isEmpty {
                JournalVerseCrossLinkBadgeStrip(
                    links: cardCrossLinks,
                    accent: accent,
                    isDark: isDark
                ) { tappedLink in
                    previewingCrossLink = tappedLink
                }
            }

            let todos = note.allTodoItems
            let showFooterRow = !todos.isEmpty || (!hasExplicitTitle && !note.isPinned)

            if showFooterRow {
                HStack(spacing: 6) {
                    if !todos.isEmpty {
                        let doneTodos = todos.filter(\.isCompleted).count
                        HStack(spacing: 3.5) {
                            Image(systemName: doneTodos == todos.count ? "checkmark.circle.fill" : "checklist")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text("\(doneTodos)/\(todos.count)")
                                .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        }
                        .foregroundStyle(doneTodos == todos.count ? accent : t.secondaryInk)
                        .padding(.horizontal, 7)
                        .frame(height: 20)
                        .background(t.insetSurface.opacity(isDark ? 0.85 : 0.72), in: Capsule())
                    }

                    Spacer(minLength: 0)

                    if !hasExplicitTitle && !note.isPinned {
                        Text(note.createdAt, style: .date)
                            .font(.system(size: 10.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk.opacity(0.72))
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            // Distinct Elevated Tonal Surface in Dark Mode (Zero Harsh Outline!) & Crisp Soft Paper in Light Mode
            ZStack {
                if isDark {
                    cardShape.fill(t.elevatedSurface)
                }
                cardShape.fill(pageFill)
                if isDark {
                    if note.tint == .none && note.atmosphere.previewGradientColors(isDark: true) == nil {
                        cardShape.fill(Color.white.opacity(0.068))
                        cardShape.fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.036),
                                    Color.clear
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    } else if note.tint != .none {
                        cardShape.fill(Color.white.opacity(0.028))
                    }
                }
                if let gradColors = note.atmosphere.previewGradientColors(isDark: isDark) {
                    cardShape.fill(
                        LinearGradient(
                            colors: gradColors.map { $0.opacity(note.tint == .none ? 0.92 : 0.56) },
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                } else if note.isPinned && note.tint == .none {
                    cardShape.fill(
                        LinearGradient(
                            colors: [
                                accent.opacity(isDark ? 0.14 : 0.055),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
            }
        }
        .clipShape(cardShape)
        .overlay {
            if !isDark {
                cardShape.strokeBorder(
                    note.isPinned
                        ? accent.opacity(0.22)
                        : (note.tint != .none ? accent.opacity(0.16) : t.hairline.opacity(0.75)),
                    lineWidth: note.isPinned ? 0.85 : 0.65
                )
            }
        }
        .shadow(
            color: Color.black.opacity(isDark ? 0.38 : 0.048),
            radius: isDark ? 14 : 8,
            x: 0,
            y: isDark ? 6 : 3
        )
    }

    private func quotedSnippetChip(
        _ quote: QuotedVerse,
        accent: Color,
        isDark: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                HStack(spacing: 4) {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 8.5, weight: .bold))
                    Text("QS. \(quote.surahName) · \(quote.referenceBadge)")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                }
                .foregroundStyle(accent)
                .padding(.horizontal, 8)
                .frame(height: 20)
                .background(accent.opacity(isDark ? 0.20 : 0.12), in: Capsule())

                Spacer(minLength: 4)

                Image(systemName: "sparkles")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(accent.opacity(0.55))
            }

            Text("“\(quote.translation(for: lang))”")
                .font(.system(size: 12, weight: .regular))
                .italic()
                .foregroundStyle(t.primaryInk.opacity(isDark ? 0.88 : 0.82))
                .lineLimit(quote.isRange ? 2 : 2)
                .lineSpacing(2.2)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9.5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [
                    accent.opacity(isDark ? 0.15 : 0.085),
                    accent.opacity(isDark ? 0.06 : 0.03)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 13, style: .continuous)
        )
    }

    @ViewBuilder
    private func textHighlightCardItem(_ h: QuranTextHighlight, lang: AppLanguage) -> some View {
        let t = theme.tokens
        if let s = repository.surah(h.surahNumber),
           let a = repository.ayah(surah: h.surahNumber, ayah: h.ayahNumber) {
            QuranSwipeActionRow(
                cornerRadius: 18,
                leadingAction: QuranSwipeActionSpec(
                    title: h.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang),
                    systemIcon: h.isPinned ? "star.slash.fill" : "star.fill",
                    tint: t.accent,
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinTextHighlight(id: h.id)
                        }
                    }
                ),
                trailingAction: QuranSwipeActionSpec(
                    title: L.deleteLabel(lang),
                    systemIcon: "trash.fill",
                    tint: Color(red: 0.86, green: 0.27, blue: 0.25),
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeTextHighlight(id: h.id)
                        }
                    }
                )
            ) {
                TextHighlightRowCard(
                    surah: s,
                    ayah: a,
                    highlight: h,
                    language: lang,
                    isDark: isDarkResolved,
                    onOpen: {
                        QuranHaptics.light()
                        store.openSurah(s.number, ayah: a.number, page: a.page)
                    },
                    onEdit: {
                        QuranHaptics.selection()
                        editingHighlight = h
                    },
                    onOpenTafsir: {
                        QuranHaptics.selection()
                        fullTafsirTarget = TafsirSheetTarget(surah: s, initialAyahNumber: a.number)
                    },
                    onTogglePin: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinTextHighlight(id: h.id)
                        }
                    },
                    onDelete: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeTextHighlight(id: h.id)
                        }
                    }
                )
            }
        }
    }

    @ViewBuilder
    private func bookmarkCardItem(_ bm: QuranBookmark, lang: AppLanguage) -> some View {
        let t = theme.tokens
        if let s = repository.surah(bm.surahNumber),
           let a = repository.ayah(surah: bm.surahNumber, ayah: bm.ayahNumber) {
            QuranSwipeActionRow(
                cornerRadius: 18,
                leadingAction: QuranSwipeActionSpec(
                    title: bm.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang),
                    systemIcon: bm.isPinned ? "star.slash.fill" : "star.fill",
                    tint: t.accent,
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinBookmark(id: bm.id)
                        }
                    }
                ),
                trailingAction: QuranSwipeActionSpec(
                    title: L.deleteLabel(lang),
                    systemIcon: "trash.fill",
                    tint: Color(red: 0.86, green: 0.27, blue: 0.25),
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeBookmark(id: bm.id)
                        }
                    }
                ),
                onTap: {
                    QuranHaptics.light()
                    store.openSurah(s.number, ayah: a.number, page: a.page)
                }
            ) {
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
                    onOpenTafsir: {
                        QuranHaptics.selection()
                        fullTafsirTarget = TafsirSheetTarget(surah: s, initialAyahNumber: a.number)
                    },
                    onTogglePin: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinBookmark(id: bm.id)
                        }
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

    // MARK: - Reading History removed (accessible cleanly from Last Read card on Read tab)
}

// MARK: - Rich Text Commands, Active Style State & RTF Persistence Codec

private enum RichFormatCommand {
    case undo
    case redo
    case bold
    case italic
    case underline
    case strikethrough
    case heading
    case bullet
    case numbered
    case highlight
    case insertTimestamp
    case alignLeft
    case alignCenter
    case alignRight
}

private struct RichFormatActiveState: Equatable {
    var canUndo: Bool = false
    var canRedo: Bool = false
    var isBold: Bool = false
    var isItalic: Bool = false
    var isUnderline: Bool = false
    var isStrikethrough: Bool = false
    var isHeading: Bool = false
    var isHighlight: Bool = false
    var isBullet: Bool = false
    var isNumbered: Bool = false
    var alignment: NSTextAlignment = .left
}

private enum RichTextCodec {
    static let bodyFontSize: CGFloat = 16.5
    static let headingFontSize: CGFloat = 20.5
    static let linePitch: CGFloat = 28.0
    static let firstRuleY: CGFloat = 24.8

    static func resolvedUIColor(_ color: Color, isDark: Bool) -> UIColor {
        let trait = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        return UIColor(color).resolvedColor(with: trait)
    }

    static func makeParagraphStyle(alignment: NSTextAlignment = .left) -> NSMutableParagraphStyle {
        let para = NSMutableParagraphStyle()
        para.minimumLineHeight = linePitch
        para.maximumLineHeight = linePitch
        para.lineSpacing = 0
        para.paragraphSpacing = 0
        para.alignment = alignment
        return para
    }

    static func decode(
        plainText: String,
        rtfBase64: String?,
        inkColor: UIColor,
        accentColor: UIColor? = nil,
        isDark: Bool = false
    ) -> NSAttributedString {
        if let b64 = rtfBase64,
           let data = Data(base64Encoded: b64),
           let parsed = try? NSMutableAttributedString(
               data: data,
               options: [.documentType: NSAttributedString.DocumentType.rtf],
               documentAttributes: nil
           ) {
            normalizeInkAndLineMetrics(parsed, to: inkColor, accentColor: accentColor, isDark: isDark)
            return parsed
        }
        return NSAttributedString(
            string: plainText,
            attributes: [
                .font: UIFont.systemFont(ofSize: bodyFontSize, weight: .regular),
                .foregroundColor: inkColor,
                .paragraphStyle: makeParagraphStyle()
            ]
        )
    }

    static func encodeRTF(_ attr: NSAttributedString) -> String? {
        guard attr.length > 0 else { return nil }
        let full = NSRange(location: 0, length: attr.length)
        guard let data = try? attr.data(
            from: full,
            documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf]
        ) else { return nil }
        return data.base64EncodedString()
    }

    static func mergeBlocks(
        firstPlain: String, firstRTF: String?,
        secondPlain: String, secondRTF: String?,
        inkColor: UIColor,
        accentColor: UIColor? = nil,
        isDark: Bool = false
    ) -> (plainText: String, rtfBase64: String?) {
        let aTrim = firstPlain.trimmingCharacters(in: .whitespacesAndNewlines)
        let bTrim = secondPlain.trimmingCharacters(in: .whitespacesAndNewlines)
        if aTrim.isEmpty { return (secondPlain, secondRTF) }
        if bTrim.isEmpty { return (firstPlain, firstRTF) }

        let mut = NSMutableAttributedString(attributedString: decode(plainText: firstPlain, rtfBase64: firstRTF, inkColor: inkColor, accentColor: accentColor, isDark: isDark))
        if !mut.string.hasSuffix("\n") {
            mut.append(NSAttributedString(string: "\n", attributes: defaultTypingAttributes(inkColor: inkColor)))
        }
        mut.append(decode(plainText: secondPlain, rtfBase64: secondRTF, inkColor: inkColor, accentColor: accentColor, isDark: isDark))
        return (mut.string, encodeRTF(mut))
    }

    static func normalizeInkAndLineMetrics(
        _ attr: NSMutableAttributedString,
        to inkColor: UIColor,
        accentColor: UIColor? = nil,
        isDark: Bool = false
    ) {
        let full = NSRange(location: 0, length: attr.length)
        guard full.length > 0 else { return }
        attr.beginEditing()
        // Always enforce current theme/mode resolved ink so Light-saved RTF text never becomes dark-on-dark in Dark Mode!
        attr.addAttribute(.foregroundColor, value: inkColor, range: full)
        if let accentColor {
            let normalizedHighlight = accentColor.withAlphaComponent(isDark ? 0.30 : 0.22)
            attr.enumerateAttribute(.backgroundColor, in: full, options: []) { value, range, _ in
                if value != nil {
                    attr.addAttribute(.backgroundColor, value: normalizedHighlight, range: range)
                }
            }
        }
        attr.enumerateAttribute(.font, in: full, options: []) { value, range, _ in
            if let f = value as? UIFont, f.pointSize > headingFontSize {
                let traits = f.fontDescriptor.symbolicTraits
                if let desc = f.fontDescriptor.withSymbolicTraits(traits) {
                    attr.addAttribute(.font, value: UIFont(descriptor: desc, size: headingFontSize), range: range)
                } else {
                    attr.addAttribute(.font, value: UIFont.systemFont(ofSize: headingFontSize, weight: .bold), range: range)
                }
            }
        }
        attr.enumerateAttribute(.paragraphStyle, in: full, options: []) { value, range, _ in
            let align = (value as? NSParagraphStyle)?.alignment ?? .left
            attr.addAttribute(.paragraphStyle, value: makeParagraphStyle(alignment: align), range: range)
        }
        attr.endEditing()
    }

    static func defaultTypingAttributes(inkColor: UIColor, alignment: NSTextAlignment = .left) -> [NSAttributedString.Key: Any] {
        [
            .font: UIFont.systemFont(ofSize: bodyFontSize, weight: .regular),
            .foregroundColor: inkColor,
            .paragraphStyle: makeParagraphStyle(alignment: alignment)
        ]
    }
}

private final class WeakTextViewBox {
    weak var view: UITextView?
    init(_ view: UITextView) { self.view = view }
}

@MainActor
private final class RichEditorCoordinator: ObservableObject {
    weak var activeTextView: UITextView?
    var activeBlockID: UUID?
    var activeCursorLocation: Int = 0
    var savedInsertBlockID: UUID?
    var savedInsertCursorLocation: Int?
    var pendingFocusBlockID: UUID?

    private var mountedTextViews: [UUID: WeakTextViewBox] = [:]

    @Published var isKeyboardActive: Bool = false
    @Published var activeFormat = RichFormatActiveState()
    @Published var layoutRevision: Int = 0

    var currentInkColor: UIColor = .label
    var currentAccentColor: UIColor = .systemBlue

    func register(_ tv: UITextView, for id: UUID) {
        mountedTextViews[id] = WeakTextViewBox(tv)
        if pendingFocusBlockID == id {
            pendingFocusBlockID = nil
            DispatchQueue.main.async {
                self.focus(blockID: id, moveCursorToEnd: true)
            }
        }
    }

    func flushActiveTextView(update: (UUID, String, String?) -> Void) {
        guard let blockID = activeBlockID,
              let tv = mountedTextViews[blockID]?.view ?? activeTextView else { return }
        let plain = tv.text ?? ""
        let rtf = RichTextCodec.encodeRTF(tv.attributedText ?? NSAttributedString())
        update(blockID, plain, rtf)
    }

    func snapshotCursorForInsertion() {
        savedInsertBlockID = activeBlockID
        savedInsertCursorLocation = activeTextView?.selectedRange.location ?? activeCursorLocation
    }

    func dismissKeyboard() {
        activeTextView?.resignFirstResponder()
        quranDismissKeyboard()
        isKeyboardActive = false
    }

    func focus(blockID: UUID, moveCursorToEnd: Bool = true) {
        activeBlockID = blockID
        if let tv = mountedTextViews[blockID]?.view {
            activeTextView = tv
            if moveCursorToEnd {
                let end = (tv.text as NSString?)?.length ?? 0
                tv.selectedRange = NSRange(location: end, length: 0)
            }
            tv.becomeFirstResponder()
        } else {
            pendingFocusBlockID = blockID
        }
    }

    func refreshActiveFormat(from tv: UITextView) {
        let range = tv.selectedRange
        let storage = tv.textStorage
        let attrs: [NSAttributedString.Key: Any] = {
            if storage.length > 0 {
                let loc = min(max(0, range.length > 0 ? range.location : max(0, range.location - 1)), storage.length - 1)
                return storage.attributes(at: loc, effectiveRange: nil)
            }
            return tv.typingAttributes
        }()

        let font = (attrs[.font] as? UIFont) ?? UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize)
        let traits = font.fontDescriptor.symbolicTraits
        let underline = ((attrs[.underlineStyle] as? Int) ?? 0) != 0
        let strike = ((attrs[.strikethroughStyle] as? Int) ?? 0) != 0
        let highlight = attrs[.backgroundColor] != nil
        let para = attrs[.paragraphStyle] as? NSParagraphStyle

        let nsStr = storage.string as NSString
        let lineText: String = {
            guard nsStr.length > 0 else { return "" }
            let safeRange = NSRange(location: min(range.location, nsStr.length), length: 0)
            let pRange = nsStr.paragraphRange(for: safeRange)
            return nsStr.substring(with: pRange)
        }()

        let nextState = RichFormatActiveState(
            canUndo: tv.undoManager?.canUndo ?? false,
            canRedo: tv.undoManager?.canRedo ?? false,
            isBold: traits.contains(.traitBold) && font.pointSize < 20,
            isItalic: traits.contains(.traitItalic),
            isUnderline: underline,
            isStrikethrough: strike,
            isHeading: font.pointSize >= 20,
            isHighlight: highlight,
            isBullet: lineText.hasPrefix("• "),
            isNumbered: Self.numberedPrefixLength(in: lineText) != nil,
            alignment: para?.alignment ?? .left
        )
        if activeFormat != nextState {
            activeFormat = nextState
        }
    }

    static func numberedPrefixLength(in line: String) -> (number: Int, prefixUTF16Len: Int)? {
        let chars = Array(line)
        var i = 0
        var digits = ""
        while i < chars.count && chars[i].isASCII && chars[i].isNumber && digits.count < 4 {
            digits.append(chars[i])
            i += 1
        }
        guard !digits.isEmpty,
              let num = Int(digits),
              i + 1 < chars.count,
              chars[i] == ".",
              chars[i + 1] == " " else {
            return nil
        }
        let prefix = "\(digits). "
        return (num, (prefix as NSString).length)
    }

    /// Detects a bare `"N."` stub (e.g. when a line only contains `"1."` or `"12."`) so Return/Backspace handles it cleanly without duplicating prefixes.
    static func bareNumberedStubLength(in trimmedLine: String) -> (number: Int, stubUTF16Len: Int)? {
        let chars = Array(trimmedLine)
        guard chars.count >= 2, chars.last == "." else { return nil }
        let digitChars = chars.dropLast()
        guard digitChars.count <= 4, digitChars.allSatisfy({ $0.isASCII && $0.isNumber }),
              let num = Int(String(digitChars)) else {
            return nil
        }
        return (num, (trimmedLine as NSString).length)
    }

    /// Automatically renumbers any contiguous block of numbered lines (`1. `, `2. `, `3. `, ...) surrounding `anchorLocation`,
    /// adjusting `cursorLocation` by exact UTF-16 delta so the caret never jumps!
    static func renumberContiguousBlock(
        in storage: NSTextStorage,
        around anchorLocation: Int,
        inkColor: UIColor,
        adjusting cursorLocation: inout Int
    ) {
        let ns0 = storage.string as NSString
        guard ns0.length > 0 else { return }

        // Gather all paragraph ranges in the text storage
        var paragraphs: [NSRange] = []
        var idx = 0
        while idx < ns0.length {
            let pRange = ns0.paragraphRange(for: NSRange(location: idx, length: 0))
            paragraphs.append(pRange)
            let next = pRange.location + pRange.length
            if next <= idx { break }
            idx = next
        }
        guard !paragraphs.isEmpty else { return }

        let clampedAnchor = min(max(0, anchorLocation), max(0, ns0.length - 1))
        guard let anchorParaIdx = paragraphs.firstIndex(where: {
            clampedAnchor >= $0.location && clampedAnchor <= $0.location + $0.length
        }) else { return }

        func isNumberedPara(_ pIdx: Int, in str: NSString, list: [NSRange]) -> Bool {
            guard pIdx >= 0 && pIdx < list.count else { return false }
            let sub = str.substring(with: list[pIdx])
            return numberedPrefixLength(in: sub) != nil
        }

        // Locate contiguous numbered run either containing anchorParaIdx or immediately adjacent to it (e.g. after removing an item)
        var seedIdx: Int? = nil
        if isNumberedPara(anchorParaIdx, in: ns0, list: paragraphs) {
            seedIdx = anchorParaIdx
        } else if isNumberedPara(anchorParaIdx + 1, in: ns0, list: paragraphs) {
            seedIdx = anchorParaIdx + 1
        } else if isNumberedPara(anchorParaIdx - 1, in: ns0, list: paragraphs) {
            seedIdx = anchorParaIdx - 1
        }
        guard let seed = seedIdx else { return }

        var runStart = seed
        while runStart > 0 && isNumberedPara(runStart - 1, in: ns0, list: paragraphs) {
            runStart -= 1
        }
        var runEnd = seed
        while runEnd + 1 < paragraphs.count && isNumberedPara(runEnd + 1, in: ns0, list: paragraphs) {
            runEnd += 1
        }

        let attrs = RichTextCodec.defaultTypingAttributes(inkColor: inkColor)
        var cumulativeDelta = 0
        storage.beginEditing()
        for step in runStart...runEnd {
            let expectedNum = (step - runStart) + 1
            let shiftedLoc = paragraphs[step].location + cumulativeDelta
            let shiftedLen = paragraphs[step].length
            let liveNS = storage.string as NSString
            guard shiftedLoc + shiftedLen <= liveNS.length else { break }
            let liveLine = liveNS.substring(with: NSRange(location: shiftedLoc, length: shiftedLen))
            guard let info = numberedPrefixLength(in: liveLine) else { break }
            if info.number != expectedNum {
                let replacement = "\(expectedNum). "
                let newLen = (replacement as NSString).length
                let oldLen = info.prefixUTF16Len
                storage.replaceCharacters(
                    in: NSRange(location: shiftedLoc, length: oldLen),
                    with: NSAttributedString(string: replacement, attributes: attrs)
                )
                let delta = newLen - oldLen
                if cursorLocation >= shiftedLoc + oldLen {
                    cursorLocation += delta
                } else if cursorLocation > shiftedLoc {
                    cursorLocation = shiftedLoc + newLen
                }
                cumulativeDelta += delta
            }
        }
        storage.endEditing()
    }

    func apply(_ command: RichFormatCommand, fallbackBlockID: UUID?) {
        if activeTextView == nil, let fb = activeBlockID ?? fallbackBlockID, let tv = mountedTextViews[fb]?.view {
            activeTextView = tv
            activeBlockID = fb
        }
        guard let tv = activeTextView else { return }
        if !tv.isFirstResponder {
            let docLen = tv.textStorage.length
            let targetLoc = (activeCursorLocation == 0 && docLen > 0) ? docLen : min(max(0, activeCursorLocation), docLen)
            tv.becomeFirstResponder()
            tv.selectedRange = NSRange(location: targetLoc, length: 0)
        }
        let range = tv.selectedRange
        let storage = tv.textStorage

        switch command {
        case .undo:
            if tv.undoManager?.canUndo == true {
                tv.undoManager?.undo()
            }
        case .redo:
            if tv.undoManager?.canRedo == true {
                tv.undoManager?.redo()
            }
        case .bold:
            toggleTrait(.traitBold, on: tv, range: range)
        case .italic:
            toggleTrait(.traitItalic, on: tv, range: range)
        case .underline:
            toggleIntAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, on: tv, range: range)
        case .strikethrough:
            toggleIntAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, on: tv, range: range)
        case .highlight:
            toggleHighlight(on: tv, range: range)
        case .heading:
            toggleHeading(on: tv, storage: storage, range: range)
        case .bullet:
            toggleLinePrefix("• ", on: tv, storage: storage, range: range)
        case .numbered:
            toggleNumberedPrefix(on: tv, storage: storage, range: range)
        case .insertTimestamp:
            insertInlineTimestamp(on: tv, storage: storage, range: range)
        case .alignLeft:
            setAlignment(.left, on: tv, storage: storage, range: range)
        case .alignCenter:
            setAlignment(.center, on: tv, storage: storage, range: range)
        case .alignRight:
            setAlignment(.right, on: tv, storage: storage, range: range)
        }

        tv.invalidateIntrinsicContentSize()
        layoutRevision &+= 1
        tv.delegate?.textViewDidChange?(tv)
        refreshActiveFormat(from: tv)
        QuranHaptics.light()
    }

    private func toggleTrait(_ trait: UIFontDescriptor.SymbolicTraits, on tv: UITextView, range: NSRange) {
        let storage = tv.textStorage
        if range.length > 0 {
            let sampleFont = (storage.attribute(.font, at: range.location, effectiveRange: nil) as? UIFont)
                ?? UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize)
            let shouldAdd = !sampleFont.fontDescriptor.symbolicTraits.contains(trait)
            storage.beginEditing()
            storage.enumerateAttribute(.font, in: range, options: []) { value, subRange, _ in
                let font = (value as? UIFont) ?? UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize)
                var traits = font.fontDescriptor.symbolicTraits
                if shouldAdd { traits.insert(trait) } else { traits.remove(trait) }
                if let desc = font.fontDescriptor.withSymbolicTraits(traits) {
                    storage.addAttribute(.font, value: UIFont(descriptor: desc, size: font.pointSize), range: subRange)
                }
            }
            storage.endEditing()
        } else {
            var attrs = tv.typingAttributes
            let font = (attrs[.font] as? UIFont) ?? UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize)
            var traits = font.fontDescriptor.symbolicTraits
            if traits.contains(trait) { traits.remove(trait) } else { traits.insert(trait) }
            if let desc = font.fontDescriptor.withSymbolicTraits(traits) {
                attrs[.font] = UIFont(descriptor: desc, size: font.pointSize)
                tv.typingAttributes = attrs
            }
        }
    }

    private func toggleIntAttribute(_ key: NSAttributedString.Key, value: Int, on tv: UITextView, range: NSRange) {
        let storage = tv.textStorage
        if range.length > 0 {
            let current = (storage.attribute(key, at: range.location, effectiveRange: nil) as? Int) ?? 0
            storage.beginEditing()
            if current == 0 {
                storage.addAttribute(key, value: value, range: range)
            } else {
                storage.removeAttribute(key, range: range)
            }
            storage.endEditing()
        } else {
            var attrs = tv.typingAttributes
            let current = (attrs[key] as? Int) ?? 0
            attrs[key] = current == 0 ? value : 0
            tv.typingAttributes = attrs
        }
    }

    private func toggleHighlight(on tv: UITextView, range: NSRange) {
        let storage = tv.textStorage
        let tint = currentAccentColor.withAlphaComponent(0.24)
        if range.length > 0 {
            let existing = storage.attribute(.backgroundColor, at: range.location, effectiveRange: nil)
            storage.beginEditing()
            if existing == nil {
                storage.addAttribute(.backgroundColor, value: tint, range: range)
            } else {
                storage.removeAttribute(.backgroundColor, range: range)
            }
            storage.endEditing()
        } else {
            var attrs = tv.typingAttributes
            if attrs[.backgroundColor] == nil {
                attrs[.backgroundColor] = tint
            } else {
                attrs.removeValue(forKey: .backgroundColor)
            }
            tv.typingAttributes = attrs
        }
    }

    private func toggleHeading(on tv: UITextView, storage: NSTextStorage, range: NSRange) {
        let nsStr = storage.string as NSString
        let safeLoc = min(range.location, nsStr.length)
        let lineRange = nsStr.paragraphRange(for: NSRange(location: safeLoc, length: min(range.length, nsStr.length - safeLoc)))
        let isCurrentlyHeading: Bool = {
            if lineRange.length > 0 {
                let f = (storage.attribute(.font, at: lineRange.location, effectiveRange: nil) as? UIFont)
                return (f?.pointSize ?? 0) >= 20
            }
            let f = (tv.typingAttributes[.font] as? UIFont)
            return (f?.pointSize ?? 0) >= 20
        }()
        let nextFont = isCurrentlyHeading
            ? UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize, weight: .regular)
            : UIFont.systemFont(ofSize: RichTextCodec.headingFontSize, weight: .bold)

        if lineRange.length > 0 {
            storage.beginEditing()
            storage.addAttribute(.font, value: nextFont, range: lineRange)
            storage.endEditing()
        }
        var attrs = tv.typingAttributes
        attrs[.font] = nextFont
        tv.typingAttributes = attrs
    }

    private func toggleLinePrefix(_ prefix: String, on tv: UITextView, storage: NSTextStorage, range: NSRange) {
        let nsStr = storage.string as NSString
        let safeLoc = min(range.location, nsStr.length)
        let paraRange = nsStr.paragraphRange(for: NSRange(location: safeLoc, length: 0))
        let lineText = nsStr.substring(with: paraRange)
        let pLen = (prefix as NSString).length
        let attrs = RichTextCodec.defaultTypingAttributes(inkColor: currentInkColor)
        var nextCursor = safeLoc

        // IMPORTANT: Always finish storage.endEditing() BEFORE mutating tv.selectedRange so TextKit never clamps the cursor back to 0!
        storage.beginEditing()
        if lineText.hasPrefix(prefix) {
            storage.replaceCharacters(in: NSRange(location: paraRange.location, length: pLen), with: "")
            nextCursor = max(paraRange.location, safeLoc - pLen)
        } else if let numInfo = Self.numberedPrefixLength(in: lineText) {
            let insert = NSAttributedString(string: prefix, attributes: attrs)
            storage.replaceCharacters(in: NSRange(location: paraRange.location, length: numInfo.prefixUTF16Len), with: insert)
            nextCursor = max(paraRange.location + pLen, safeLoc - numInfo.prefixUTF16Len + pLen)
        } else {
            let insert = NSAttributedString(string: prefix, attributes: attrs)
            storage.insert(insert, at: paraRange.location)
            nextCursor = safeLoc + pLen
        }
        storage.endEditing()

        Self.renumberContiguousBlock(in: storage, around: paraRange.location, inkColor: currentInkColor, adjusting: &nextCursor)
        let clampedCursor = min(max(0, nextCursor), storage.length)
        tv.selectedRange = NSRange(location: clampedCursor, length: 0)
        tv.typingAttributes = attrs
        activeCursorLocation = clampedCursor
    }

    private func toggleNumberedPrefix(on tv: UITextView, storage: NSTextStorage, range: NSRange) {
        let nsStr = storage.string as NSString
        let safeLoc = min(range.location, nsStr.length)
        let safeLen = min(range.length, nsStr.length - safeLoc)
        let attrs = RichTextCodec.defaultTypingAttributes(inkColor: currentInkColor)

        // Support both single-line caret AND multi-paragraph text selections!
        let spanRange = nsStr.paragraphRange(for: NSRange(location: safeLoc, length: safeLen))
        var targetParagraphs: [NSRange] = []
        if spanRange.length == 0 {
            targetParagraphs = [NSRange(location: safeLoc, length: 0)]
        } else {
            var pIdx = spanRange.location
            while pIdx < spanRange.location + spanRange.length {
                let pRange = nsStr.paragraphRange(for: NSRange(location: pIdx, length: 0))
                targetParagraphs.append(pRange)
                let next = pRange.location + pRange.length
                if next <= pIdx { break }
                pIdx = next
            }
        }

        let allAlreadyNumbered = !targetParagraphs.isEmpty && targetParagraphs.allSatisfy { pRange in
            let sub = nsStr.substring(with: pRange)
            let trimmed = sub.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty && targetParagraphs.count > 1 { return true }
            return Self.numberedPrefixLength(in: sub) != nil || Self.bareNumberedStubLength(in: trimmed) != nil
        }

        // Infer starting number from the paragraph immediately preceding spanRange if it is numbered
        var runningNumber = 1
        if spanRange.location > 0 {
            let prevPara = nsStr.paragraphRange(for: NSRange(location: max(0, spanRange.location - 1), length: 0))
            let prevLine = nsStr.substring(with: prevPara)
            if let prevNum = Self.numberedPrefixLength(in: prevLine) {
                runningNumber = prevNum.number + 1
            }
        }

        var nextCursor = safeLoc
        var nextSelLen = safeLen
        var cumulativeDelta = 0

        // CRITICAL: Complete storage.endEditing() BEFORE assigning tv.selectedRange so TextKit flushes the new length first!
        storage.beginEditing()
        for (idx, origPara) in targetParagraphs.enumerated() {
            let liveLoc = origPara.location + cumulativeDelta
            let liveLen = origPara.length
            let liveNS = storage.string as NSString
            let lineText = liveLen > 0 ? liveNS.substring(with: NSRange(location: liveLoc, length: liveLen)) : ""
            let trimmed = lineText.trimmingCharacters(in: .newlines)

            if allAlreadyNumbered {
                if let numInfo = Self.numberedPrefixLength(in: lineText) {
                    storage.replaceCharacters(in: NSRange(location: liveLoc, length: numInfo.prefixUTF16Len), with: "")
                    let removed = numInfo.prefixUTF16Len
                    cumulativeDelta -= removed
                    if safeLen == 0 {
                        nextCursor = max(liveLoc, safeLoc - removed)
                    } else {
                        nextSelLen = max(0, nextSelLen - removed)
                    }
                } else if let stub = Self.bareNumberedStubLength(in: trimmed) {
                    storage.replaceCharacters(in: NSRange(location: liveLoc, length: stub.stubUTF16Len), with: "")
                    cumulativeDelta -= stub.stubUTF16Len
                    if safeLen == 0 {
                        nextCursor = liveLoc
                    } else {
                        nextSelLen = max(0, nextSelLen - stub.stubUTF16Len)
                    }
                }
            } else {
                if targetParagraphs.count > 1 && trimmed.isEmpty && idx == targetParagraphs.count - 1 {
                    continue
                }
                let prefix = "\(runningNumber). "
                let pLen = (prefix as NSString).length
                runningNumber += 1

                if let numInfo = Self.numberedPrefixLength(in: lineText) {
                    storage.replaceCharacters(
                        in: NSRange(location: liveLoc, length: numInfo.prefixUTF16Len),
                        with: NSAttributedString(string: prefix, attributes: attrs)
                    )
                    let delta = pLen - numInfo.prefixUTF16Len
                    cumulativeDelta += delta
                    if safeLen == 0 {
                        nextCursor = max(liveLoc + pLen, safeLoc + delta)
                    } else {
                        nextSelLen = max(0, nextSelLen + delta)
                    }
                } else if let stub = Self.bareNumberedStubLength(in: trimmed) {
                    storage.replaceCharacters(
                        in: NSRange(location: liveLoc, length: stub.stubUTF16Len),
                        with: NSAttributedString(string: prefix, attributes: attrs)
                    )
                    let delta = pLen - stub.stubUTF16Len
                    cumulativeDelta += delta
                    if safeLen == 0 {
                        nextCursor = liveLoc + pLen
                    } else {
                        nextSelLen = max(0, nextSelLen + delta)
                    }
                } else if lineText.hasPrefix("• ") {
                    storage.replaceCharacters(
                        in: NSRange(location: liveLoc, length: 2),
                        with: NSAttributedString(string: prefix, attributes: attrs)
                    )
                    let delta = pLen - 2
                    cumulativeDelta += delta
                    if safeLen == 0 {
                        nextCursor = max(liveLoc + pLen, safeLoc + delta)
                    } else {
                        nextSelLen = max(0, nextSelLen + delta)
                    }
                } else {
                    storage.insert(NSAttributedString(string: prefix, attributes: attrs), at: liveLoc)
                    cumulativeDelta += pLen
                    if safeLen == 0 {
                        nextCursor = max(liveLoc + pLen, safeLoc + pLen)
                    } else {
                        nextSelLen += pLen
                    }
                }
            }
        }
        storage.endEditing()

        Self.renumberContiguousBlock(in: storage, around: spanRange.location, inkColor: currentInkColor, adjusting: &nextCursor)
        let clampedLoc = min(max(0, nextCursor), storage.length)
        let clampedLen = min(max(0, nextSelLen), storage.length - clampedLoc)
        tv.selectedRange = NSRange(location: clampedLoc, length: safeLen > 0 ? clampedLen : 0)
        tv.typingAttributes = attrs
        activeCursorLocation = clampedLoc
    }

    private func insertInlineTimestamp(on tv: UITextView, storage: NSTextStorage, range: NSRange) {
        let stamp = Date().formatted(date: .omitted, time: .shortened) + " — "
        let safeLoc = min(range.location, storage.length)
        let safeLen = min(range.length, storage.length - safeLoc)
        let attrs = RichTextCodec.defaultTypingAttributes(inkColor: currentInkColor)
        storage.beginEditing()
        storage.replaceCharacters(in: NSRange(location: safeLoc, length: safeLen), with: NSAttributedString(string: stamp, attributes: attrs))
        storage.endEditing()
        tv.selectedRange = NSRange(location: safeLoc + (stamp as NSString).length, length: 0)
    }

    private func setAlignment(_ alignment: NSTextAlignment, on tv: UITextView, storage: NSTextStorage, range: NSRange) {
        let nsStr = storage.string as NSString
        let safeLoc = min(range.location, nsStr.length)
        let paraRange = nsStr.paragraphRange(for: NSRange(location: safeLoc, length: min(range.length, nsStr.length - safeLoc)))
        let style = RichTextCodec.makeParagraphStyle(alignment: alignment)
        if paraRange.length > 0 {
            storage.beginEditing()
            storage.addAttribute(.paragraphStyle, value: style, range: paraRange)
            storage.endEditing()
        }
        var attrs = tv.typingAttributes
        attrs[.paragraphStyle] = style
        tv.typingAttributes = attrs
    }

    func splitTextForInsertion(blockID: UUID) -> (beforePlain: String, beforeRTF: String?, afterPlain: String, afterRTF: String?)? {
        guard let tv = mountedTextViews[blockID]?.view ?? activeTextView else { return nil }
        let full = tv.attributedText ?? NSAttributedString()
        guard full.length > 0 else {
            return ("", nil, "", nil)
        }
        let rawLoc = (savedInsertBlockID == blockID ? savedInsertCursorLocation : nil) ?? activeCursorLocation
        savedInsertBlockID = nil
        savedInsertCursorLocation = nil

        let clamped = min(max(0, rawLoc), full.length)
        if clamped >= full.length {
            let trimmedEnd = full.string.hasSuffix("\n") && full.length > 0
                ? full.attributedSubstring(from: NSRange(location: 0, length: full.length - 1))
                : full
            return (trimmedEnd.string, RichTextCodec.encodeRTF(trimmedEnd), "", nil)
        }

        let nsStr = full.string as NSString
        let paraRange = nsStr.paragraphRange(for: NSRange(location: clamped, length: 0))
        let splitIdx = min(full.length, paraRange.location + paraRange.length)
        let beforeAttr = full.attributedSubstring(from: NSRange(location: 0, length: splitIdx))
        let afterAttr = splitIdx < full.length
            ? full.attributedSubstring(from: NSRange(location: splitIdx, length: full.length - splitIdx))
            : NSAttributedString()

        let trimmedBefore = beforeAttr.string.hasSuffix("\n") && beforeAttr.length > 0
            ? beforeAttr.attributedSubstring(from: NSRange(location: 0, length: beforeAttr.length - 1))
            : beforeAttr

        return (
            trimmedBefore.string,
            RichTextCodec.encodeRTF(trimmedBefore),
            afterAttr.string,
            RichTextCodec.encodeRTF(afterAttr)
        )
    }
}

// MARK: - Auto-Sizing Rich UITextView Block

private struct RichNoteTextView: UIViewRepresentable {
    let blockID: UUID
    let plainText: String
    let rtfBase64: String?
    let placeholder: String
    let inkColor: UIColor
    let accentColor: UIColor
    let isDark: Bool
    let themeID: String
    let layoutRevision: Int
    @ObservedObject var coordinator: RichEditorCoordinator
    let onChange: (String, String?) -> Void

    func makeCoordinator() -> Delegate {
        Delegate(parent: self)
    }

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.isScrollEnabled = false
        tv.backgroundColor = .clear
        // Zero vertical container inset + locked 28.0pt linePitch guarantees 100% baseline-to-line precision!
        tv.textContainerInset = .zero
        tv.textContainer.lineFragmentPadding = 0
        tv.allowsEditingTextAttributes = true
        tv.overrideUserInterfaceStyle = isDark ? .dark : .light
        tv.textColor = inkColor
        tv.tintColor = accentColor
        tv.attributedText = RichTextCodec.decode(
            plainText: plainText,
            rtfBase64: rtfBase64,
            inkColor: inkColor,
            accentColor: accentColor,
            isDark: isDark
        )
        tv.typingAttributes = RichTextCodec.defaultTypingAttributes(inkColor: inkColor)
        tv.delegate = context.coordinator
        tv.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let placeholderLabel = UILabel()
        placeholderLabel.text = placeholder
        placeholderLabel.font = UIFont.systemFont(ofSize: RichTextCodec.bodyFontSize, weight: .regular)
        placeholderLabel.textColor = inkColor.withAlphaComponent(isDark ? 0.44 : 0.38)
        placeholderLabel.numberOfLines = 1
        placeholderLabel.tag = 9901
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        tv.addSubview(placeholderLabel)
        NSLayoutConstraint.activate([
            placeholderLabel.topAnchor.constraint(equalTo: tv.topAnchor, constant: 8.3),
            placeholderLabel.leadingAnchor.constraint(equalTo: tv.leadingAnchor),
            placeholderLabel.trailingAnchor.constraint(equalTo: tv.trailingAnchor)
        ])
        placeholderLabel.isHidden = !plainText.isEmpty

        coordinator.register(tv, for: blockID)
        return tv
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        context.coordinator.parent = self
        coordinator.register(uiView, for: blockID)
        uiView.overrideUserInterfaceStyle = isDark ? .dark : .light
        uiView.textColor = inkColor
        uiView.tintColor = accentColor

        if let ph = uiView.viewWithTag(9901) as? UILabel {
            ph.text = placeholder
            ph.textColor = inkColor.withAlphaComponent(isDark ? 0.44 : 0.38)
            ph.isHidden = !uiView.text.isEmpty
        }

        let themeModeChanged = (context.coordinator.lastIsDark != isDark || context.coordinator.lastThemeID != themeID)
        let externalDataChanged = !uiView.isFirstResponder
            && (context.coordinator.lastPlainText != plainText || context.coordinator.lastRTF != rtfBase64)

        if context.coordinator.lastSyncedID != blockID || externalDataChanged || themeModeChanged {
            context.coordinator.lastSyncedID = blockID
            context.coordinator.lastPlainText = plainText
            context.coordinator.lastRTF = rtfBase64
            context.coordinator.lastIsDark = isDark
            context.coordinator.lastThemeID = themeID
            let selected = uiView.selectedRange
            if themeModeChanged && uiView.isFirstResponder, let existing = uiView.attributedText, existing.length > 0 {
                let mut = NSMutableAttributedString(attributedString: existing)
                RichTextCodec.normalizeInkAndLineMetrics(mut, to: inkColor, accentColor: accentColor, isDark: isDark)
                uiView.attributedText = mut
            } else {
                uiView.attributedText = RichTextCodec.decode(
                    plainText: plainText,
                    rtfBase64: rtfBase64,
                    inkColor: inkColor,
                    accentColor: accentColor,
                    isDark: isDark
                )
            }
            if uiView.isFirstResponder && selected.location <= uiView.attributedText.length {
                uiView.selectedRange = selected
            }
            uiView.typingAttributes = RichTextCodec.defaultTypingAttributes(inkColor: inkColor)
            uiView.invalidateIntrinsicContentSize()
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        _ = layoutRevision
        let targetWidth = max(120, proposal.width ?? (QuranDeviceMetrics.windowBounds.width - 44))
        let fitting = uiView.sizeThatFits(CGSize(width: targetWidth, height: .greatestFiniteMagnitude))
        let pitch = RichTextCodec.linePitch
        let rawH = max(pitch, ceil(fitting.height))
        let snappedH = ceil(rawH / pitch) * pitch
        return CGSize(width: targetWidth, height: snappedH)
    }

    final class Delegate: NSObject, UITextViewDelegate {
        var parent: RichNoteTextView
        var lastSyncedID: UUID?
        var lastPlainText: String = ""
        var lastRTF: String?
        var lastIsDark: Bool
        var lastThemeID: String

        init(parent: RichNoteTextView) {
            self.parent = parent
            self.lastSyncedID = parent.blockID
            self.lastPlainText = parent.plainText
            self.lastRTF = parent.rtfBase64
            self.lastIsDark = parent.isDark
            self.lastThemeID = parent.themeID
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
            let storage = textView.textStorage
            let nsStr = storage.string as NSString
            guard range.location <= nsStr.length else { return true }

            // 1. Clean Single-Backspace Exit from Numbered ("1. ") or Bullet ("• ") Prefix
            if text.isEmpty, range.length == 1 {
                let paraRange = nsStr.paragraphRange(for: NSRange(location: range.location, length: 0))
                let lineText = nsStr.substring(with: paraRange)
                if let numInfo = RichEditorCoordinator.numberedPrefixLength(in: lineText),
                   range.location == paraRange.location + numInfo.prefixUTF16Len - 1 {
                    let attrs = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                    storage.beginEditing()
                    storage.replaceCharacters(in: NSRange(location: paraRange.location, length: numInfo.prefixUTF16Len), with: "")
                    storage.endEditing()
                    var nextLoc = paraRange.location
                    RichEditorCoordinator.renumberContiguousBlock(in: storage, around: paraRange.location, inkColor: parent.inkColor, adjusting: &nextLoc)
                    textView.selectedRange = NSRange(location: min(max(0, nextLoc), storage.length), length: 0)
                    textView.typingAttributes = attrs
                    textViewDidChange(textView)
                    parent.coordinator.refreshActiveFormat(from: textView)
                    return false
                } else if lineText.hasPrefix("• "), range.location == paraRange.location + 1 {
                    let attrs = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                    storage.beginEditing()
                    storage.replaceCharacters(in: NSRange(location: paraRange.location, length: 2), with: "")
                    storage.endEditing()
                    textView.selectedRange = NSRange(location: paraRange.location, length: 0)
                    textView.typingAttributes = attrs
                    textViewDidChange(textView)
                    parent.coordinator.refreshActiveFormat(from: textView)
                    return false
                }
            }

            // 2. Smart Markdown Auto-Bullet ("- " / "* ") & Auto-Numbered ("1. " / "1) ") at line start
            if text == " ", range.length == 0 {
                let paraRange = nsStr.paragraphRange(for: NSRange(location: range.location, length: 0))
                let prefixLen = range.location - paraRange.location
                if prefixLen == 1 {
                    let firstChar = nsStr.substring(with: NSRange(location: paraRange.location, length: 1))
                    if firstChar == "-" || firstChar == "*" {
                        let attrs = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                        storage.beginEditing()
                        storage.replaceCharacters(in: NSRange(location: paraRange.location, length: 1), with: NSAttributedString(string: "• ", attributes: attrs))
                        storage.endEditing()
                        textView.selectedRange = NSRange(location: paraRange.location + 2, length: 0)
                        textView.typingAttributes = attrs
                        textViewDidChange(textView)
                        parent.coordinator.refreshActiveFormat(from: textView)
                        return false
                    }
                } else if prefixLen >= 2 && prefixLen <= 5 {
                    let lead = nsStr.substring(with: NSRange(location: paraRange.location, length: prefixLen))
                    if (lead.hasSuffix(".") || lead.hasSuffix(")")),
                       let num = Int(String(lead.dropLast())), num > 0 {
                        let normalized = "\(num). "
                        let nLen = (normalized as NSString).length
                        let attrs = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                        storage.beginEditing()
                        storage.replaceCharacters(in: NSRange(location: paraRange.location, length: prefixLen), with: NSAttributedString(string: normalized, attributes: attrs))
                        storage.endEditing()
                        textView.selectedRange = NSRange(location: paraRange.location + nLen, length: 0)
                        textView.typingAttributes = attrs
                        textViewDidChange(textView)
                        parent.coordinator.refreshActiveFormat(from: textView)
                        return false
                    }
                }
            }

            guard text == "\n", range.length == 0 else { return true }

            let paraRange = nsStr.paragraphRange(for: NSRange(location: range.location, length: 0))
            let lineText = nsStr.substring(with: paraRange)
            let trimmedLine = lineText.trimmingCharacters(in: .newlines)

            if trimmedLine == "• " || trimmedLine == "•" {
                let removeLen = min(paraRange.length, (trimmedLine as NSString).length)
                storage.beginEditing()
                storage.replaceCharacters(in: NSRange(location: paraRange.location, length: removeLen), with: "")
                storage.endEditing()
                textView.selectedRange = NSRange(location: paraRange.location, length: 0)
                textView.typingAttributes = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                textViewDidChange(textView)
                parent.coordinator.refreshActiveFormat(from: textView)
                return false
            } else if lineText.hasPrefix("• ") && range.location >= paraRange.location + 2 {
                let insertStr = "\n• "
                let attrs = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                storage.beginEditing()
                storage.replaceCharacters(in: range, with: NSAttributedString(string: insertStr, attributes: attrs))
                storage.endEditing()
                textView.selectedRange = NSRange(location: range.location + (insertStr as NSString).length, length: 0)
                textView.typingAttributes = attrs
                textViewDidChange(textView)
                parent.coordinator.refreshActiveFormat(from: textView)
                return false
            }

            // 3. Auto-continue or cleanly exit Numbered Lists ("1. " -> "2. ") + contiguous renumbering of items below!
            if let stub = RichEditorCoordinator.bareNumberedStubLength(in: trimmedLine) {
                let removeLen = min(paraRange.length, stub.stubUTF16Len)
                let attrs = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                storage.beginEditing()
                storage.replaceCharacters(in: NSRange(location: paraRange.location, length: removeLen), with: "")
                storage.endEditing()
                var nextLoc = paraRange.location
                RichEditorCoordinator.renumberContiguousBlock(in: storage, around: paraRange.location, inkColor: parent.inkColor, adjusting: &nextLoc)
                textView.selectedRange = NSRange(location: min(max(0, nextLoc), storage.length), length: 0)
                textView.typingAttributes = attrs
                textViewDidChange(textView)
                parent.coordinator.refreshActiveFormat(from: textView)
                return false
            }

            if let numInfo = RichEditorCoordinator.numberedPrefixLength(in: trimmedLine) {
                let contentAfterPrefix = (trimmedLine as NSString).substring(from: numInfo.prefixUTF16Len).trimmingCharacters(in: .whitespaces)
                if contentAfterPrefix.isEmpty {
                    let removeLen = min(paraRange.length, (trimmedLine as NSString).length)
                    let attrs = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                    storage.beginEditing()
                    storage.replaceCharacters(in: NSRange(location: paraRange.location, length: removeLen), with: "")
                    storage.endEditing()
                    var nextLoc = paraRange.location
                    RichEditorCoordinator.renumberContiguousBlock(in: storage, around: paraRange.location, inkColor: parent.inkColor, adjusting: &nextLoc)
                    textView.selectedRange = NSRange(location: min(max(0, nextLoc), storage.length), length: 0)
                    textView.typingAttributes = attrs
                    textViewDidChange(textView)
                    parent.coordinator.refreshActiveFormat(from: textView)
                    return false
                } else {
                    let insertPoint = max(range.location, paraRange.location + numInfo.prefixUTF16Len)
                    let insertStr = "\n\(numInfo.number + 1). "
                    let attrs = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                    storage.beginEditing()
                    storage.replaceCharacters(in: NSRange(location: insertPoint, length: 0), with: NSAttributedString(string: insertStr, attributes: attrs))
                    storage.endEditing()
                    var nextLoc = insertPoint + (insertStr as NSString).length
                    RichEditorCoordinator.renumberContiguousBlock(in: storage, around: insertPoint + 1, inkColor: parent.inkColor, adjusting: &nextLoc)
                    textView.selectedRange = NSRange(location: min(max(0, nextLoc), storage.length), length: 0)
                    textView.typingAttributes = attrs
                    textViewDidChange(textView)
                    parent.coordinator.refreshActiveFormat(from: textView)
                    return false
                }
            }

            if let currentFont = textView.typingAttributes[.font] as? UIFont, currentFont.pointSize >= 20 {
                let bodyAttrs = RichTextCodec.defaultTypingAttributes(inkColor: parent.inkColor)
                storage.beginEditing()
                storage.replaceCharacters(in: range, with: NSAttributedString(string: "\n", attributes: bodyAttrs))
                storage.endEditing()
                textView.selectedRange = NSRange(location: range.location + 1, length: 0)
                textView.typingAttributes = bodyAttrs
                textViewDidChange(textView)
                return false
            }
            return true
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            parent.coordinator.activeTextView = textView
            parent.coordinator.activeBlockID = parent.blockID
            parent.coordinator.activeCursorLocation = textView.selectedRange.location
            parent.coordinator.isKeyboardActive = true
            parent.coordinator.refreshActiveFormat(from: textView)
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            parent.coordinator.activeCursorLocation = textView.selectedRange.location
            DispatchQueue.main.async {
                if !(self.parent.coordinator.activeTextView?.isFirstResponder ?? false) {
                    self.parent.coordinator.isKeyboardActive = false
                }
            }
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            if textView.isFirstResponder {
                parent.coordinator.activeTextView = textView
                parent.coordinator.activeBlockID = parent.blockID
                parent.coordinator.activeCursorLocation = textView.selectedRange.location
                parent.coordinator.refreshActiveFormat(from: textView)
            }
        }

        func textViewDidChange(_ textView: UITextView) {
            if let ph = textView.viewWithTag(9901) as? UILabel {
                ph.isHidden = !textView.text.isEmpty
            }
            textView.invalidateIntrinsicContentSize()
            let currentPlain = textView.text ?? ""
            let encoded = RichTextCodec.encodeRTF(textView.attributedText ?? NSAttributedString())
            lastPlainText = currentPlain
            lastRTF = encoded
            parent.onChange(currentPlain, encoded)
        }
    }
}

// MARK: - First-Class Native Interactive To-Do Checklist Block (Zero-Clip Auto-Sizing UIKit Text Row!)

private final class TodoItemNativeUITextView: UITextView {
    var onBackspaceWhenEmpty: (() -> Void)?

    override var contentOffset: CGPoint {
        get { .zero }
        set { super.contentOffset = .zero }
    }

    override func setContentOffset(_ contentOffset: CGPoint, animated: Bool) {
        super.setContentOffset(.zero, animated: false)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if super.contentOffset != .zero {
            super.setContentOffset(.zero, animated: false)
        }
    }

    override func deleteBackward() {
        if (text ?? "").isEmpty {
            onBackspaceWhenEmpty?()
            return
        }
        super.deleteBackward()
    }
}

private struct JournalTodoItemTextView: UIViewRepresentable {
    let itemID: UUID
    let text: String
    let placeholder: String
    let isCompleted: Bool
    let inkColor: UIColor
    let completedInkColor: UIColor
    let placeholderColor: UIColor
    let strikethroughColor: UIColor
    let tintColor: UIColor
    @Binding var focusedItemID: UUID?
    let onTextChange: (String) -> Void
    let onSubmit: () -> Void
    let onBackspaceEmpty: () -> Void

    private static let placeholderTag = 9921

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    private func makeTypingAttributes() -> [NSAttributedString.Key: Any] {
        let font = UIFont.systemFont(ofSize: 15.5, weight: isCompleted ? .regular : .medium)
        let fg = isCompleted ? completedInkColor : inkColor
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 2.5
        var attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: fg,
            .paragraphStyle: paragraph
        ]
        if isCompleted {
            attrs[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
            attrs[.strikethroughColor] = strikethroughColor
        }
        return attrs
    }

    private func applyStyledText(_ raw: String, to tv: TodoItemNativeUITextView, preserveSelection: Bool) {
        let oldRange = tv.selectedRange
        let attrs = makeTypingAttributes()
        tv.typingAttributes = attrs
        tv.attributedText = NSAttributedString(string: raw, attributes: attrs)
        if preserveSelection {
            let maxLen = (raw as NSString).length
            let clampedLoc = min(max(0, oldRange.location), maxLen)
            let clampedLen = min(max(0, oldRange.length), maxLen - clampedLoc)
            tv.selectedRange = NSRange(location: clampedLoc, length: clampedLen)
        }
        if let ph = tv.viewWithTag(Self.placeholderTag) as? UILabel {
            ph.text = placeholder
            ph.textColor = placeholderColor
            ph.isHidden = !raw.isEmpty
        }
    }

    func makeUIView(context: Context) -> TodoItemNativeUITextView {
        let tv = TodoItemNativeUITextView()
        tv.delegate = context.coordinator
        tv.isScrollEnabled = false
        tv.showsVerticalScrollIndicator = false
        tv.showsHorizontalScrollIndicator = false
        tv.backgroundColor = .clear
        tv.textContainerInset = UIEdgeInsets(top: 3.0, left: 0, bottom: 3.0, right: 0)
        tv.textContainer.lineFragmentPadding = 0
        tv.textContainer.widthTracksTextView = true
        tv.returnKeyType = .next
        tv.tintColor = tintColor
        tv.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        tv.setContentCompressionResistancePriority(.required, for: .vertical)
        tv.setContentHuggingPriority(.required, for: .vertical)
        tv.onBackspaceWhenEmpty = { [weak coordinator = context.coordinator] in
            coordinator?.parent.onBackspaceEmpty()
        }

        let ph = UILabel()
        ph.tag = Self.placeholderTag
        ph.text = placeholder
        ph.font = UIFont.systemFont(ofSize: 15.5, weight: .regular)
        ph.textColor = placeholderColor
        ph.numberOfLines = 1
        ph.translatesAutoresizingMaskIntoConstraints = false
        ph.isUserInteractionEnabled = false
        tv.addSubview(ph)
        NSLayoutConstraint.activate([
            ph.leadingAnchor.constraint(equalTo: tv.leadingAnchor),
            ph.topAnchor.constraint(equalTo: tv.topAnchor, constant: 3.0),
            ph.trailingAnchor.constraint(lessThanOrEqualTo: tv.trailingAnchor)
        ])

        applyStyledText(text, to: tv, preserveSelection: false)
        return tv
    }

    func updateUIView(_ uiView: TodoItemNativeUITextView, context: Context) {
        context.coordinator.parent = self
        uiView.tintColor = tintColor
        uiView.onBackspaceWhenEmpty = { [weak coordinator = context.coordinator] in
            coordinator?.parent.onBackspaceEmpty()
        }

        let currentPlain = uiView.text ?? ""
        let stateChanged = (context.coordinator.lastCompleted != isCompleted)
            || (context.coordinator.lastInkColor != inkColor)
        if currentPlain != text || stateChanged {
            context.coordinator.isProgrammaticUpdate = true
            applyStyledText(text, to: uiView, preserveSelection: uiView.isFirstResponder)
            context.coordinator.lastCompleted = isCompleted
            context.coordinator.lastInkColor = inkColor
            context.coordinator.isProgrammaticUpdate = false
            uiView.invalidateIntrinsicContentSize()
        } else if let ph = uiView.viewWithTag(Self.placeholderTag) as? UILabel {
            ph.text = placeholder
            ph.textColor = placeholderColor
            ph.isHidden = !currentPlain.isEmpty
        }

        let shouldFocus = (focusedItemID == itemID)
        if shouldFocus && !uiView.isFirstResponder {
            DispatchQueue.main.async {
                guard self.focusedItemID == self.itemID, !uiView.isFirstResponder, uiView.window != nil else { return }
                uiView.becomeFirstResponder()
                let endPos = (uiView.text as NSString?)?.length ?? 0
                uiView.selectedRange = NSRange(location: endPos, length: 0)
            }
        } else if !shouldFocus && uiView.isFirstResponder && focusedItemID == nil {
            DispatchQueue.main.async {
                if self.focusedItemID == nil && uiView.isFirstResponder {
                    uiView.resignFirstResponder()
                }
            }
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: TodoItemNativeUITextView, context: Context) -> CGSize? {
        let fallbackWidth = max(120, QuranDeviceMetrics.windowBounds.width - 116)
        let targetWidth = max(80, proposal.width ?? fallbackWidth)
        if abs(uiView.bounds.width - targetWidth) > 0.5 {
            uiView.textContainer.size = CGSize(width: targetWidth, height: .greatestFiniteMagnitude)
        }
        let fitted = uiView.sizeThatFits(CGSize(width: targetWidth, height: .greatestFiniteMagnitude))
        return CGSize(width: targetWidth, height: max(25, ceil(fitted.height)))
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: JournalTodoItemTextView
        var isProgrammaticUpdate: Bool = false
        var lastCompleted: Bool
        var lastInkColor: UIColor

        init(parent: JournalTodoItemTextView) {
            self.parent = parent
            self.lastCompleted = parent.isCompleted
            self.lastInkColor = parent.inkColor
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            if parent.focusedItemID != parent.itemID {
                let id = parent.itemID
                DispatchQueue.main.async {
                    self.parent.focusedItemID = id
                }
            }
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            let id = parent.itemID
            DispatchQueue.main.async {
                if self.parent.focusedItemID == id {
                    self.parent.focusedItemID = nil
                }
            }
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
            if text == "\n" {
                parent.onSubmit()
                return false
            }
            if text.contains("\n") {
                let sanitized = text.replacingOccurrences(of: "\r\n", with: " ").replacingOccurrences(of: "\n", with: " ")
                let current = (textView.text ?? "") as NSString
                guard range.location + range.length <= current.length else { return false }
                let updated = current.replacingCharacters(in: range, with: sanitized)
                if let todoTV = textView as? TodoItemNativeUITextView {
                    isProgrammaticUpdate = true
                    parent.applyStyledText(updated, to: todoTV, preserveSelection: false)
                    todoTV.selectedRange = NSRange(location: min((updated as NSString).length, range.location + (sanitized as NSString).length), length: 0)
                    isProgrammaticUpdate = false
                }
                parent.onTextChange(updated)
                return false
            }
            return true
        }

        func textViewDidChange(_ textView: UITextView) {
            guard !isProgrammaticUpdate else { return }
            let nextText = textView.text ?? ""
            if let ph = textView.viewWithTag(JournalTodoItemTextView.placeholderTag) as? UILabel {
                ph.isHidden = !nextText.isEmpty
            }
            textView.typingAttributes = parent.makeTypingAttributes()
            textView.invalidateIntrinsicContentSize()
            parent.onTextChange(nextText)
        }
    }
}

private struct JournalChecklistBlockView: View {
    @Environment(\.quranTheme) private var theme
    let blockID: UUID
    let title: String
    let items: [JournalTodoItem]
    let accent: Color
    let isDark: Bool
    let language: AppLanguage
    @Binding var focusedTodoID: UUID?
    var focusedChecklistTitleID: FocusState<UUID?>.Binding
    let onUpdateTitle: (String) -> Void
    let onToggleItem: (UUID) -> Void
    let onUpdateText: (UUID, String) -> Void
    let onSubmitItem: (UUID) -> Void
    let onDeleteItem: (UUID) -> Void
    let onBackspaceEmptyItem: (UUID) -> Void
    let onAddItem: () -> Void
    let onDeleteChecklist: () -> Void

    @State private var hideCompleted: Bool = false
    @State private var pulsedItemID: UUID? = nil
    @State private var isEditingTitleRow: Bool = false

    var body: some View {
        let t = theme.tokens
        let doneCount = items.filter(\.isCompleted).count
        let allDone = (!items.isEmpty && doneCount == items.count)
        let visibleItems = (hideCompleted && !allDone) ? items.filter { !$0.isCompleted } : items
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let isTitleFocused = (focusedChecklistTitleID.wrappedValue == blockID)
        let showTitleRow = !trimmedTitle.isEmpty || isTitleFocused || isEditingTitleRow
        let primaryUI = RichTextCodec.resolvedUIColor(t.primaryInk, isDark: isDark)
        let completedUI = RichTextCodec.resolvedUIColor(t.secondaryInk.opacity(0.60), isDark: isDark)
        let placeholderUI = RichTextCodec.resolvedUIColor(t.secondaryInk.opacity(0.42), isDark: isDark)
        let strikeUI = RichTextCodec.resolvedUIColor(accent.opacity(0.55), isDark: isDark)
        let accentUI = RichTextCodec.resolvedUIColor(accent, isDark: isDark)

        VStack(alignment: .leading, spacing: 10) {
            // Optional Custom Title Row — Hidden Completely When Empty (Zero Forced "To-Do List" Label!)
            if showTitleRow {
                HStack(spacing: 8) {
                    TextField(
                        L.m(
                            language,
                            en: "List title",
                            id: "Judul daftar",
                            nl: "Lijsttitel",
                            fr: "Titre de la liste",
                            de: "Listentitel",
                            zh: "清单标题",
                            ja: "リスト名"
                        ),
                        text: Binding(
                            get: { title },
                            set: { onUpdateTitle($0) }
                        )
                    )
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(allDone ? accent : t.primaryInk)
                    .focused(focusedChecklistTitleID, equals: blockID)
                    .submitLabel(.next)
                    .onSubmit {
                        focusedChecklistTitleID.wrappedValue = nil
                        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            onUpdateTitle("")
                            withAnimation(QuranLiquidSpring.morph) {
                                isEditingTitleRow = false
                            }
                        } else if let firstID = visibleItems.first?.id {
                            focusedTodoID = firstID
                        }
                    }

                    if !title.isEmpty && isTitleFocused {
                        Button {
                            QuranHaptics.light()
                            onUpdateTitle("")
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(t.secondaryInk.opacity(0.65))
                        }
                        .buttonStyle(.plain)
                    }

                    Button(action: onDeleteChecklist) {
                        Image(systemName: "trash")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 24, height: 24)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                Divider().overlay(t.hairline.opacity(0.75))
            }

            VStack(alignment: .leading, spacing: 6) {
                ForEach(visibleItems) { item in
                    let isFocused = (focusedTodoID == item.id)
                    let isPulsing = (pulsedItemID == item.id)

                    HStack(alignment: .top, spacing: 11) {
                        Button {
                            pulsedItemID = item.id
                            onToggleItem(item.id)
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                                if pulsedItemID == item.id {
                                    pulsedItemID = nil
                                }
                            }
                        } label: {
                            ZStack {
                                if isPulsing {
                                    Circle()
                                        .stroke(accent.opacity(0.35), lineWidth: 1.8)
                                        .frame(width: 28, height: 28)
                                        .scaleEffect(1.18)
                                        .transition(.opacity)
                                }

                                Circle()
                                    .strokeBorder(
                                        item.isCompleted ? accent : t.strongHairline,
                                        lineWidth: item.isCompleted ? 0 : 1.65
                                    )
                                    .background(
                                        Circle()
                                            .fill(
                                                item.isCompleted
                                                    ? LinearGradient(colors: [accent, accent.opacity(0.84)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                                    : LinearGradient(colors: [Color.clear, Color.clear], startPoint: .top, endPoint: .bottom)
                                            )
                                    )
                                    .frame(width: 22, height: 22)
                                    .scaleEffect(isPulsing ? 1.14 : 1.0)

                                if item.isCompleted {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundStyle(.white)
                                        .transition(.scale(scale: 0.35).combined(with: .opacity))
                                }
                            }
                            .frame(width: 24, height: 25)
                            .animation(QuranLiquidSpring.dropletPop, value: item.isCompleted)
                            .animation(QuranLiquidSpring.dropletPop, value: isPulsing)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        JournalTodoItemTextView(
                            itemID: item.id,
                            text: item.text,
                            placeholder: L.todoPlaceholder(language),
                            isCompleted: item.isCompleted,
                            inkColor: primaryUI,
                            completedInkColor: completedUI,
                            placeholderColor: placeholderUI,
                            strikethroughColor: strikeUI,
                            tintColor: accentUI,
                            focusedItemID: $focusedTodoID,
                            onTextChange: { updated in
                                onUpdateText(item.id, updated)
                            },
                            onSubmit: {
                                onSubmitItem(item.id)
                            },
                            onBackspaceEmpty: {
                                onBackspaceEmptyItem(item.id)
                            }
                        )
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)

                        if isFocused || items.count > 1 {
                            Button {
                                onDeleteItem(item.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(t.secondaryInk.opacity(isFocused ? 0.85 : 0.45))
                                    .frame(width: 22, height: 22)
                                    .background(isFocused ? t.insetSurface : Color.clear, in: Circle())
                                    .frame(width: 24, height: 25)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .transition(.opacity)
                        }
                    }
                    .padding(.vertical, 3.5)
                    .padding(.horizontal, 6)
                    .background(
                        isFocused
                            ? accent.opacity(0.06)
                            : Color.clear,
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )
                    .transition(.opacity)
                }
            }
            .animation(QuranLiquidSpring.morph, value: visibleItems.map(\.id))

            HStack(spacing: 6) {
                Button(action: onAddItem) {
                    HStack(spacing: 5) {
                        Image(systemName: "plus")
                            .font(.system(size: 10.5, weight: .bold))
                        Text(L.addTodoItem(language))
                            .font(.system(size: 11.5, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(accent)
                    .padding(.horizontal, 10.5)
                    .frame(height: 27)
                    .background(accent.opacity(0.11), in: Capsule())
                    .contentShape(Capsule())
                }
                .quranLiquidPress(intensity: 1.15)

                if !showTitleRow {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            isEditingTitleRow = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            focusedChecklistTitleID.wrappedValue = blockID
                        }
                    } label: {
                        Text(
                            L.m(
                                language,
                                en: "+ Title",
                                id: "+ Judul",
                                nl: "+ Titel",
                                fr: "+ Titre",
                                de: "+ Titel",
                                zh: "+ 标题",
                                ja: "+ タイトル"
                            )
                        )
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.horizontal, 9)
                        .frame(height: 27)
                        .background(t.insetSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 4)

                if doneCount > 0 && !allDone {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            hideCompleted.toggle()
                        }
                    } label: {
                        Text(
                            hideCompleted
                                ? L.m(language, en: "Show \(doneCount)", id: "Tampil \(doneCount)", nl: "Toon \(doneCount)", fr: "Voir \(doneCount)", de: "Zeige \(doneCount)", zh: "显示 \(doneCount)", ja: "\(doneCount)件表示")
                                : L.m(language, en: "Hide done", id: "Sembunyi", nl: "Verberg", fr: "Masquer", de: "Ausblenden", zh: "隐藏完成", ja: "完了を隠す")
                        )
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(hideCompleted ? accent : t.secondaryInk)
                        .padding(.horizontal, 8)
                        .frame(height: 24)
                        .background(
                            hideCompleted ? accent.opacity(0.13) : t.insetSurface,
                            in: Capsule()
                        )
                    }
                    .buttonStyle(.plain)
                }

                if items.count > 1 || doneCount > 0 {
                    Text("\(doneCount)/\(items.count)")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(allDone ? accent : t.secondaryInk)
                        .contentTransition(.numericText())
                }

                if !showTitleRow {
                    Button(action: onDeleteChecklist) {
                        Image(systemName: "trash")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 24, height: 24)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 2)
        }
        .onChange(of: isTitleFocused) { _, focused in
            if !focused && title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                if !title.isEmpty { onUpdateTitle("") }
                withAnimation(QuranLiquidSpring.morph) {
                    isEditingTitleRow = false
                }
            }
        }
        .padding(14)
        .background {
            if allDone {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(accent.opacity(0.045))
            }
        }
        .quranEditorialSurface(cornerRadius: 20)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(allDone ? accent.opacity(0.28) : Color.clear, lineWidth: 0.9)
        )
    }
}

// MARK: - Editorial Framed Journal Photo Block (Natural Aspect Ratio + Caption!)

private struct JournalPhotoBlockView: View {
    @Environment(\.quranTheme) private var theme
    let fileName: String
    let caption: String?
    let language: AppLanguage
    var isCaptionFocused: FocusState<UUID?>.Binding
    let blockID: UUID
    let onUpdateCaption: (String) -> Void
    let onExpand: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let t = theme.tokens
        let image = JournalPhotoStorage.loadImage(named: fileName)
        let captionText = caption ?? ""

        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                if let image {
                    let rawRatio = image.size.width / max(1.0, image.size.height)
                    // Clamp gracefully between 4:5 portrait (0.80) and 16:9 landscape (1.75) so layout is crisp & zero-overflow!
                    let clampedAspect = min(1.75, max(0.80, rawRatio))

                    Button(action: onExpand) {
                        Color.clear
                            .aspectRatio(clampedAspect, contentMode: .fit)
                            .frame(maxWidth: .infinity)
                            .overlay {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 15, style: .continuous)
                                    .strokeBorder(t.hairline, lineWidth: 0.65)
                            )
                    }
                    .buttonStyle(.plain)
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "photo")
                        Text(
                            L.m(
                                language,
                                en: "Photo unavailable",
                                id: "Foto tidak tersedia",
                                nl: "Foto niet beschikbaar",
                                fr: "Photo indisponible",
                                de: "Foto nicht verfügbar",
                                zh: "照片不可用",
                                ja: "写真を表示できません"
                            )
                        )
                            .font(.system(size: 12.5))
                    }
                    .foregroundStyle(t.secondaryInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 92)
                    .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                // Clean Translucent Top-Right Controls (Expand + Remove)
                HStack(spacing: 6) {
                    if image != nil {
                        Button(action: onExpand) {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 27, height: 27)
                                .background(Color.black.opacity(0.46), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    Button(action: onDelete) {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 27, height: 27)
                            .background(Color.black.opacity(0.46), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(10)
            }

            // Minimalist Editorial Photo Caption Field
            TextField(
                L.photoCaptionPlaceholder(language),
                text: Binding(
                    get: { captionText },
                    set: { onUpdateCaption($0) }
                ),
                axis: .vertical
            )
            .font(.system(size: 12.5, weight: .regular))
            .foregroundStyle(t.secondaryInk)
            .focused(isCaptionFocused, equals: blockID)
            .padding(.horizontal, 4)
            .padding(.top, 9)
            .padding(.bottom, 2)
        }
        .padding(9)
        .quranEditorialSurface(cornerRadius: 20)
    }
}

// MARK: - Pitch-Locked Inline Native iOS Liquid Glass Timestamp Pillbar Block

private struct JournalTimestampPillBlockView: View {
    let date: Date
    let noteCreatedAt: Date
    let accent: Color
    let tokens: QuranThemeTokens
    let language: AppLanguage
    let onUpdateDate: (Date) -> Void
    let onDelete: () -> Void

    @State private var showPickerPopover: Bool = false

    private var formattedStamp: String {
        let sameDay = Calendar.current.isDate(date, inSameDayAs: noteCreatedAt)
        if sameDay {
            return date.formatted(date: .omitted, time: .shortened)
        }
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    var body: some View {
        HStack(spacing: 10) {
            LinearGradient(
                colors: [.clear, tokens.hairline.opacity(0.65)],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 0.7)

            Button {
                QuranHaptics.selection()
                showPickerPopover = true
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "clock")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(accent)

                    Text(formattedStamp)
                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(tokens.primaryInk.opacity(0.86))
                        .lineLimit(1)
                }
                .padding(.horizontal, 11)
                .frame(height: 23.5)
                .contentShape(Capsule(style: .continuous))
                .quranGlassCapsule(interactive: true)
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showPickerPopover, arrowEdge: .top) {
                VStack(spacing: 10) {
                    DatePicker(
                        "",
                        selection: Binding(
                            get: { date },
                            set: { onUpdateDate(min($0, Date())) }
                        ),
                        in: ...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .labelsHidden()
                    .datePickerStyle(.compact)

                    Divider().overlay(tokens.hairline)

                    HStack(spacing: 10) {
                        Button {
                            QuranHaptics.selection()
                            onUpdateDate(Date())
                            showPickerPopover = false
                        } label: {
                            Text(L.m(language, en: "Now", id: "Sekarang", nl: "Nu", fr: "Maintenant", de: "Jetzt", zh: "现在", ja: "現在"))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(accent)
                                .padding(.horizontal, 12)
                                .frame(height: 30)
                                .background(accent.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Spacer(minLength: 4)

                        Button(role: .destructive) {
                            showPickerPopover = false
                            onDelete()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "trash")
                                    .font(.system(size: 11, weight: .semibold))
                                Text(L.deleteLabel(language))
                                    .font(.system(size: 12.5, weight: .semibold))
                            }
                            .foregroundStyle(Color.red)
                            .padding(.horizontal, 12)
                            .frame(height: 30)
                            .background(Color.red.opacity(0.11), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
                .frame(minWidth: 230)
                .presentationCompactAdaptation(.popover)
            }

            LinearGradient(
                colors: [tokens.hairline.opacity(0.65), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 0.7)
        }
        .frame(maxWidth: .infinity)
        .frame(height: RichTextCodec.linePitch)
    }
}

// MARK: - Full-Screen Native iOS 26 / 27 Block-Based Apple Notes Editor

private struct NativeJournalEditorView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss

    let initialNote: QuranJournalNote
    var onCloseEditor: () -> Void = {}

    @State private var draft: QuranJournalNote
    @State private var lastPersistedSnapshot: QuranJournalNote
    @StateObject private var richCoordinator = RichEditorCoordinator()
    @StateObject private var voiceEngine = JournalVoiceNoteEngine()
    @State private var showVersePicker: Bool = false
    @State private var previewingEditorCrossLink: JournalVerseCrossLink? = nil
    @State private var editorShareNotePayload: QuranJournalNote? = nil
    @State private var showFormatBar: Bool = false
    @State private var showStationeryPopover: Bool = false
    @State private var showDeleteConfirm: Bool = false
    @State private var showEditorVaultPinSetup: Bool = false
    @State private var showNoteDatePicker: Bool = false
    @State private var pickedPhotoItems: [PhotosPickerItem] = []
    @State private var fullscreenPhoto: FullscreenPhotoItem? = nil
    @State private var expandedQuoteBlockIDs: Set<UUID> = []
    @State private var didSaveExplicitly: Bool = false
    @State private var didDelete: Bool = false
    @State private var isTitleEditing: Bool = false
    @State private var isEditorToolbarMinimized: Bool = false
    @State private var toolbarIdleMinimizeTask: Task<Void, Never>? = nil
    @State private var showInlineSavedPill: Bool = false
    @State private var inlineSavedResetTask: Task<Void, Never>? = nil
    @State private var lastEditorScrollY: CGFloat = 0
    @Namespace private var journalAudioDockNS
    @Namespace private var editorToolbarMorphNS
    @State private var focusedTodoID: UUID? = nil
    @FocusState private var focusedChecklistTitleID: UUID?
    @FocusState private var focusedPhotoCaptionID: UUID?

    init(initialNote: QuranJournalNote, onCloseEditor: @escaping () -> Void = {}) {
        self.initialNote = initialNote
        self.onCloseEditor = onCloseEditor
        var seeded = initialNote
        if seeded.blocks.isEmpty {
            seeded.blocks = QuranJournalNote.buildInitialBlocks(body: seeded.body, quotes: seeded.quotedVerses)
        }
        seeded.syncDerivedFields()
        _draft = State(initialValue: seeded)
        _lastPersistedSnapshot = State(initialValue: seeded)
    }

    private var isExisting: Bool {
        store.journalNotes.contains(where: { $0.id == draft.id })
    }

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var isAnyKeyboardOpen: Bool {
        isTitleEditing || richCoordinator.isKeyboardActive || focusedTodoID != nil || focusedChecklistTitleID != nil || focusedPhotoCaptionID != nil
    }

    /// True whenever an option drawer/popover directly owned by the 5-tool pillbar (`Aa`, Pick Verse, Stationery/Background) is visible!
    private var isRelatedToolbarOptionOpen: Bool {
        showFormatBar || showStationeryPopover || showVersePicker
    }

    private func scheduleEditorToolbarIdleMinimize(delayNanoseconds: UInt64 = 2_800_000_000) {
        toolbarIdleMinimizeTask?.cancel()
        guard !isRelatedToolbarOptionOpen else { return }
        toolbarIdleMinimizeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: delayNanoseconds)
            guard !Task.isCancelled, !isRelatedToolbarOptionOpen, !isEditorToolbarMinimized else { return }
            withAnimation(QuranLiquidSpring.chromeSync) {
                isEditorToolbarMinimized = true
            }
        }
    }

    private var hasUnsavedChanges: Bool {
        var check = draft
        check.syncDerivedFields()
        return check.isMeaningful && check != lastPersistedSnapshot
    }

    private var totalWordCount: Int {
        draft.blocks.reduce(0) { sum, block in
            switch block {
            case .text(_, let t, _):
                return sum + t.split(whereSeparator: \.isWhitespace).count
            case .checklist(_, let items):
                return sum + items.reduce(0) { $0 + $1.text.split(whereSeparator: \.isWhitespace).count }
            default:
                return sum
            }
        }
    }

    private var editorScrollContentBottomClearance: CGFloat {
        let isRecordingVoice = voiceEngine.isRecording
        let shouldTuck = isAnyKeyboardOpen || showFormatBar || showStationeryPopover || showVersePicker || isRecordingVoice
        let isInlineMinimizedAudio = audio.hasActiveTrack && !shouldTuck && isEditorToolbarMinimized && !isRelatedToolbarOptionOpen
        let hasTopAudioRow = audio.hasActiveTrack && !shouldTuck && !isInlineMinimizedAudio && !isRecordingVoice
        let hasFormatRow = showFormatBar && !isRecordingVoice
        let extraRowsHeight: CGFloat = (hasTopAudioRow ? 54 : 0) + (hasFormatRow ? 52 : 0)
        if isAnyKeyboardOpen {
            return 64 + extraRowsHeight
        }
        let raw = QuranDeviceMetrics.rawBottomInset
        let dockOffset = raw > 0 ? max(21, raw - 12) : 12
        return max(48, (dockOffset + 44 + 14 + extraRowsHeight) - raw)
    }

    var body: some View {
        let withObservers = applyEditorLifecycleObservers(to: editorMainWorkspace)
        return applyEditorModalSheets(to: withObservers)
    }

    private func isCrossLinkAlreadyEmbedded(_ link: JournalVerseCrossLink) -> Bool {
        for q in draft.quotedVerses {
            if q.surahNumber == link.surahNumber && q.ayahNumber == link.startAyah && q.resolvedEndAyah == link.endAyah {
                return true
            }
        }
        return false
    }

    private var editorMainWorkspace: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let accent = draft.tint != .none ? draft.tint.swatchColor : t.accent
        let pageColor = draft.tint.journalPageColor(isDark: isDark, fallback: t.canvas)

        return ZStack(alignment: .top) {
            ZStack {
                if draft.tint == .none {
                    QuranLiquidCanvas(readingFocus: true)
                } else {
                    ZStack {
                        pageColor.ignoresSafeArea()
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isDark ? 0.035 : 0.32),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .center
                        )
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                    }
                }

                if draft.atmosphere != .none {
                    JournalPaperAtmosphereView(atmosphere: draft.atmosphere, isDark: isDark, intensity: 1.0)
                        .ignoresSafeArea()
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.28), value: draft.tint)
            .animation(.easeInOut(duration: 0.32), value: draft.atmosphere)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    GeometryReader { proxy in
                        Color.clear
                            .onChange(of: proxy.frame(in: .named("editorScrollSpace")).minY) { _, minY in
                                let offset = max(0, -minY)
                                let delta = offset - lastEditorScrollY
                                if abs(delta) > 5 {
                                    lastEditorScrollY = offset
                                    if delta > 10 && offset > 24 {
                                        if showStationeryPopover || showFormatBar {
                                            withAnimation(QuranLiquidSpring.chromeSync) {
                                                showStationeryPopover = false
                                                showFormatBar = false
                                            }
                                        }
                                        if !isEditorToolbarMinimized {
                                            toolbarIdleMinimizeTask?.cancel()
                                            withAnimation(QuranLiquidSpring.chromeSync) {
                                                isEditorToolbarMinimized = true
                                            }
                                        }
                                    } else if delta < -14 && isEditorToolbarMinimized {
                                        withAnimation(QuranLiquidSpring.chromeSync) {
                                            isEditorToolbarMinimized = false
                                        }
                                        scheduleEditorToolbarIdleMinimize()
                                    }
                                }
                            }
                    }
                    .frame(height: 0)

                    // Optional Subtle Checklist / Word-Count Summary (Zero Top Date Pill & Zero Template Chips!)
                    let todos = draft.allTodoItems
                    if !todos.isEmpty || totalWordCount > 0 {
                        HStack(spacing: 8) {
                            if !todos.isEmpty {
                                let done = todos.filter(\.isCompleted).count
                                HStack(spacing: 3.5) {
                                    Image(systemName: done == todos.count ? "checkmark.circle.fill" : "checklist")
                                        .font(.system(size: 10, weight: .semibold))
                                    Text("\(done)/\(todos.count)")
                                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                }
                                .foregroundStyle(done == todos.count ? accent : t.secondaryInk)
                                .padding(.horizontal, 8.5)
                                .frame(height: 23)
                                .background(t.insetSurface.opacity(0.78), in: Capsule())
                            }

                            Spacer()

                            if totalWordCount > 0 {
                                let wordsWord = L.m(lang, en: "words", id: "kata", nl: "woorden", fr: "mots", de: "Wörter", zh: "词", ja: "語")
                                let readMins = max(1, Int(ceil(Double(totalWordCount) / 180.0)))
                                let minUnit = L.m(lang, en: "m", id: "mnt", nl: "m", fr: "min", de: "Min.", zh: "分钟", ja: "分")
                                Text("\(totalWordCount) \(wordsWord) · \(readMins) \(minUnit)")
                                    .font(.system(size: 11.5).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk.opacity(0.68))
                            }
                        }
                        .padding(.horizontal, 22)
                        .padding(.bottom, 8)
                    }

                    if draft.paperStyle != .plain {
                        VStack(spacing: 2) {
                            Rectangle()
                                .fill(accent.opacity(isDark ? 0.34 : 0.26))
                                .frame(height: 0.9)
                            Rectangle()
                                .fill(t.hairline.opacity(0.75))
                                .frame(height: 0.6)
                        }
                    }

                    // Precision 28.0pt Pitch-Locked Stationery Writing Canvas (Plain / Lined / Grid / Dotted)
                    ZStack(alignment: .topLeading) {
                        if draft.paperStyle != .plain {
                            JournalStationeryBackdrop(
                                style: draft.paperStyle,
                                pitch: RichTextCodec.linePitch,
                                firstRuleY: RichTextCodec.firstRuleY,
                                marginX: 16,
                                gridOriginX: 22,
                                accent: accent,
                                isDark: isDark,
                                tokens: t
                            )
                            .allowsHitTesting(false)
                        }

                        VStack(alignment: .leading, spacing: 0) {
                            JournalPitchSnapStack(pitch: RichTextCodec.linePitch) {
                                ForEach(draft.blocks) { block in
                                    blockRowView(block, accent: accent, isDark: isDark, tokens: t, lang: lang)
                                }
                            }

                            // Clean breathing space (~1 line pitch = 28pt) directly below the last written line
                            Color.clear
                                .frame(maxWidth: .infinity)
                                .frame(height: RichTextCodec.linePitch)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    isTitleEditing = false
                                    focusedTodoID = nil
                                    focusedPhotoCaptionID = nil
                                    focusFirstOrTrailingTextBlock(preferFirst: false)
                                }

                            // Editable Journal Entry Date (`draft.createdAt`) Aligned Cleanly on the Stationery Pitch
                            HStack(alignment: .center, spacing: 10) {
                                Spacer(minLength: 6)

                                Button {
                                    QuranHaptics.selection()
                                    dismissAllKeyboards()
                                    showNoteDatePicker = true
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "calendar")
                                            .font(.system(size: 11, weight: .medium))
                                        Text(draft.createdAt.formatted(date: .abbreviated, time: .shortened))
                                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                                            .lineLimit(1)
                                            .fixedSize(horizontal: true, vertical: false)
                                    }
                                    .foregroundStyle(t.secondaryInk.opacity(0.84))
                                    .padding(.horizontal, 8)
                                    .frame(height: 24)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(
                                    L.m(lang, en: "Change Note Date", id: "Atur Tanggal Jurnal", nl: "Wijzig notitiedatum", fr: "Modifier la date", de: "Notizdatum ändern", zh: "修改札记日期", ja: "ノートの作成日を変更")
                                )
                            }
                            .frame(height: RichTextCodec.linePitch)

                            // Compact tap area below timestamp (exact 2 × 28pt = 56pt)
                            Color.clear
                                .frame(maxWidth: .infinity)
                                .frame(height: RichTextCodec.linePitch * 2)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    isTitleEditing = false
                                    focusedTodoID = nil
                                    focusedPhotoCaptionID = nil
                                    focusFirstOrTrailingTextBlock(preferFirst: false)
                                }
                        }
                        .padding(.horizontal, 22)
                    }
                }
                .padding(.top, 68)
                .padding(.bottom, editorScrollContentBottomClearance)
                .animation(QuranLiquidSpring.tabBarLockstep, value: editorScrollContentBottomClearance)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .coordinateSpace(name: "editorScrollSpace")
            .scrollDismissesKeyboard(.interactively)
            .quranStatusBarScrollBlur()
            .onChange(of: isRelatedToolbarOptionOpen) { _, optionOpen in
                if optionOpen {
                    toolbarIdleMinimizeTask?.cancel()
                    if isEditorToolbarMinimized {
                        withAnimation(QuranLiquidSpring.chromeSync) {
                            isEditorToolbarMinimized = false
                        }
                    }
                } else {
                    scheduleEditorToolbarIdleMinimize()
                }
            }

            if showStationeryPopover {
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .onTapGesture {
                        QuranHaptics.light()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            showStationeryPopover = false
                        }
                    }
                    .zIndex(14)
            }

            editorTopBar(accent: accent, tokens: t, lang: lang)
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .zIndex(15)

            let isRecordingVoice = voiceEngine.isRecording
            let shouldTuckAudioInEditor = isAnyKeyboardOpen || showFormatBar || showStationeryPopover || showVersePicker || isRecordingVoice
            let isInlineMinimizedAudio = audio.hasActiveTrack && !shouldTuckAudioInEditor && isEditorToolbarMinimized && !isRelatedToolbarOptionOpen
            let snugEditorBottomPad: CGFloat = {
                if isAnyKeyboardOpen { return 8 }
                let raw = QuranDeviceMetrics.rawBottomInset
                return raw > 0 ? max(21, raw - 12) : 12
            }()

            VStack(spacing: 0) {
                Spacer(minLength: 0)

                editorGlassContainer {
                    VStack(spacing: 8) {
                        if showStationeryPopover && !isRecordingVoice {
                            unifiedStationeryBubbleCard(accent: accent, tokens: t, lang: lang)
                                .padding(.horizontal, 16)
                                .transition(
                                    .asymmetric(
                                        insertion: AnyTransition(.blurReplace)
                                            .combined(with: .scale(scale: 0.88, anchor: .bottom)),
                                        removal: AnyTransition(.blurReplace)
                                            .combined(with: .scale(scale: 0.90, anchor: .bottom))
                                    )
                                )
                        }

                        if showFormatBar && !isRecordingVoice {
                            richFormattingStrip(accent: accent, tokens: t)
                                .padding(.horizontal, 16)
                                .transition(QuranTransition.glassFloatBottom)
                        }

                        if audio.hasActiveTrack && !shouldTuckAudioInEditor && !isInlineMinimizedAudio && !isRecordingVoice {
                            JournalEditorSmartAudioBar(namespace: journalAudioDockNS)
                                .padding(.horizontal, 16)
                                .transition(
                                    .asymmetric(
                                        insertion: AnyTransition(.blurReplace)
                                            .combined(with: .scale(scale: 0.90, anchor: .bottom)),
                                        removal: AnyTransition(.blurReplace)
                                            .combined(with: .scale(scale: 0.92, anchor: .bottom))
                                    )
                                )
                        }

                        // Bottom Bar: [ Aa · Checklist · Quote · Photo · Paper+Colour ]  Spacer  [ Audio ]  [ Voice Note <-> Massive Live Waveform Pillbar ]  [ ✓ Save ]
                        editorBottomToolbar(
                            accent: accent,
                            tokens: t,
                            lang: lang,
                            showInlineAudioRow: isInlineMinimizedAudio && !isRecordingVoice,
                            showCompactAudioOrb: audio.hasActiveTrack && shouldTuckAudioInEditor && !isRecordingVoice
                        )
                        .padding(.horizontal, 16)
                        .padding(.bottom, snugEditorBottomPad)
                    }
                }
                .animation(QuranLiquidSpring.morph, value: showFormatBar)
                .animation(QuranLiquidSpring.islandMorph, value: showStationeryPopover)
                .animation(QuranLiquidSpring.islandMorph, value: shouldTuckAudioInEditor)
                .animation(QuranLiquidSpring.chromeSync, value: isInlineMinimizedAudio)
                .animation(QuranLiquidSpring.islandMorph, value: audio.hasActiveTrack)
                .animation(QuranLiquidSpring.islandMorph, value: isAnyKeyboardOpen)
                .animation(QuranLiquidSpring.islandMorph, value: isRecordingVoice)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .ignoresSafeArea(.container, edges: .bottom)
            .zIndex(16)
        }
    }

    private func applyEditorLifecycleObservers<V: View>(to base: V) -> some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let accent = draft.tint != .none ? draft.tint.swatchColor : t.accent

        return base
            .onAppear {
                store.isEditingJournalNote = true
                scheduleEditorToolbarIdleMinimize(delayNanoseconds: 3_000_000_000)
                richCoordinator.currentInkColor = RichTextCodec.resolvedUIColor(t.primaryInk, isDark: isDark)
                richCoordinator.currentAccentColor = RichTextCodec.resolvedUIColor(accent, isDark: isDark)
                if richCoordinator.activeBlockID == nil {
                    richCoordinator.activeBlockID = draft.blocks.last(where: \.isText)?.id ?? draft.blocks.first(where: \.isText)?.id
                }
                if !isExisting && draft.quotedVerses.isEmpty && draft.title.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.26) {
                        focusFirstOrTrailingTextBlock(preferFirst: true)
                    }
                } else if !isExisting && !draft.quotedVerses.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.26) {
                        focusFirstOrTrailingTextBlock(preferFirst: false)
                    }
                }
            }
            .onChange(of: draft.tint) { _, nextTint in
                let nextAccent = nextTint != .none ? nextTint.swatchColor : theme.tokens.accent
                richCoordinator.currentAccentColor = RichTextCodec.resolvedUIColor(nextAccent, isDark: isDarkResolved)
            }
            .onChange(of: isDarkResolved) { _, nextDark in
                let nextAccent = draft.tint != .none ? draft.tint.swatchColor : theme.tokens.accent
                richCoordinator.currentInkColor = RichTextCodec.resolvedUIColor(theme.tokens.primaryInk, isDark: nextDark)
                richCoordinator.currentAccentColor = RichTextCodec.resolvedUIColor(nextAccent, isDark: nextDark)
            }
            .onChange(of: theme) { _, nextTheme in
                let nextAccent = draft.tint != .none ? draft.tint.swatchColor : nextTheme.tokens.accent
                richCoordinator.currentInkColor = RichTextCodec.resolvedUIColor(nextTheme.tokens.primaryInk, isDark: isDarkResolved)
                richCoordinator.currentAccentColor = RichTextCodec.resolvedUIColor(nextAccent, isDark: isDarkResolved)
            }
            .onChange(of: scenePhase) { _, nextPhase in
                if nextPhase != .active && !didDelete {
                    autoPersistSilentlyIfNeeded()
                }
            }
            .onChange(of: pickedPhotoItems) { _, items in
                guard !items.isEmpty else { return }
                let batch = items
                pickedPhotoItems = []
                richCoordinator.snapshotCursorForInsertion()
                Task {
                    for item in batch {
                        if let data = try? await item.loadTransferable(type: Data.self),
                           let image = UIImage(data: data) {
                            let savedName = await Task.detached(priority: .userInitiated) {
                                JournalPhotoStorage.saveJPEG(image)
                            }.value
                            if let savedName {
                                await MainActor.run {
                                    withAnimation(QuranLiquidSpring.viscous) {
                                        insertBlockAtCursor(.photo(id: UUID(), fileName: savedName, caption: nil))
                                    }
                                }
                            }
                        }
                    }
                    QuranHaptics.success()
                }
            }
            .onDisappear {
                toolbarIdleMinimizeTask?.cancel()
                inlineSavedResetTask?.cancel()
                voiceEngine.stopPlayback()
                if didDelete {
                    voiceEngine.cancelRecording()
                } else if voiceEngine.isRecording {
                    finalizeVoiceRecordingIfActive()
                }
                if !didDelete && hasUnsavedChanges {
                    var clean = draft
                    clean.syncDerivedFields()
                    store.saveJournalNote(clean, silent: true)
                }
            }
    }

    private func applyEditorModalSheets<V: View>(to base: V) -> some View {
        let lang = store.language
        return base
            .quranDrawer(isPresented: $showVersePicker) {
                VerseQuotePickerSheet { quoted in
                    withAnimation(QuranLiquidSpring.viscous) {
                        insertBlockAtCursor(.quote(id: UUID(), verse: quoted))
                    }
                }
                .environmentObject(repository)
                .environmentObject(store)
            }
            .quranDrawer(item: $previewingEditorCrossLink) { link in
                let alreadyEmbedded = isCrossLinkAlreadyEmbedded(link)
                let embedHandler: ((QuotedVerse) -> Void)? = alreadyEmbedded ? nil : { quoted in
                    richCoordinator.snapshotCursorForInsertion()
                    withAnimation(QuranLiquidSpring.viscous) {
                        insertBlockAtCursor(.quote(id: UUID(), verse: quoted))
                    }
                }
                JournalVerseQuickPreviewSheet(
                    link: link,
                    onEmbedQuote: embedHandler,
                    onBeforeJumpToMushaf: {
                        dismissAllKeyboards()
                        autoPersistSilentlyIfNeeded()
                    }
                )
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(audio)
            }
            .quranDrawer(isPresented: $showEditorVaultPinSetup) {
                JournalVaultPinManagerSheet {
                    performEditorLockToggle(lang: store.language)
                }
                .environmentObject(store)
            }
            .quranDrawer(isPresented: $showNoteDatePicker) {
                QuranAutosizingSheet(prefersFullWhenRich: false) {
                    QuranSheetHeader(
                        title: L.m(lang, en: "Journal Date", id: "Tanggal Jurnal", nl: "Notitiedatum", fr: "Date du journal", de: "Journaldatum", zh: "札记日期", ja: "ノートの日付"),
                        onClose: {
                            showNoteDatePicker = false
                        }
                    ) {
                        Button {
                            QuranHaptics.selection()
                            draft.createdAt = Date()
                        } label: {
                            Text(L.today(lang))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(theme.tokens.accent)
                                .padding(.horizontal, 12)
                                .frame(height: 30)
                                .background(theme.tokens.accent.opacity(0.13), in: Capsule(style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                } content: {
                    VStack(spacing: 8) {
                        DatePicker(
                            "",
                            selection: Binding(
                                get: { draft.createdAt },
                                set: { draft.createdAt = min($0, Date()) }
                            ),
                            in: ...Date(),
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .tint(theme.tokens.accent)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
            }
            .quranDrawer(item: $editorShareNotePayload) { targetNote in
                QuranShareCardStudioSheet(payload: .note(targetNote))
                    .environmentObject(store)
            }
            .fullScreenCover(item: $fullscreenPhoto) { item in
                FullscreenPhotoPreview(fileName: item.fileName, caption: item.caption)
            }
            .confirmationDialog(
                L.m(lang, en: "Delete this note?", id: "Hapus catatan ini?", nl: "Deze notitie verwijderen?", fr: "Supprimer cette note ?", de: "Diese Notiz löschen?", zh: "确定删除这篇札记？", ja: "このノートを削除しますか？"),
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button(L.deleteLabel(lang), role: .destructive) {
                    didDelete = true
                    dismissAllKeyboards()
                    store.deleteJournalNote(id: draft.id)
                    onCloseEditor()
                }
                Button(L.cancelLabel(lang), role: .cancel) {}
            }
    }

    private func dismissAllKeyboards() {
        isTitleEditing = false
        focusedTodoID = nil
        focusedPhotoCaptionID = nil
        richCoordinator.dismissKeyboard()
        quranDismissKeyboard()
    }

    private func focusFirstOrTrailingTextBlock(preferFirst: Bool) {
        let target = preferFirst ? draft.blocks.first(where: \.isText) : draft.blocks.last(where: \.isText)
        if let target {
            richCoordinator.focus(blockID: target.id, moveCursorToEnd: !preferFirst)
        } else {
            let newID = UUID()
            draft.blocks.append(.text(id: newID, plainText: "", rtfBase64: nil))
            richCoordinator.focus(blockID: newID, moveCursorToEnd: true)
        }
    }

    private func autoPersistSilentlyIfNeeded() {
        var clean = draft
        clean.syncDerivedFields()
        guard clean.isMeaningful && clean != lastPersistedSnapshot else { return }
        store.saveJournalNote(clean, silent: true)
        lastPersistedSnapshot = clean
    }

    @ViewBuilder
    private func blockRowView(
        _ block: JournalContentBlock,
        accent: Color,
        isDark: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        switch block {
        case .text(let id, let plain, let rtf):
            let detectedLinks = JournalVerseCrossLinkDetector.detect(in: plain, repository: repository)
            VStack(alignment: .leading, spacing: 0) {
                RichNoteTextView(
                    blockID: id,
                    plainText: plain,
                    rtfBase64: rtf,
                    placeholder: isFirstTextBlock(id) ? L.noteBodyPlaceholder(lang) : "",
                    inkColor: RichTextCodec.resolvedUIColor(t.primaryInk, isDark: isDark),
                    accentColor: RichTextCodec.resolvedUIColor(accent, isDark: isDark),
                    isDark: isDark,
                    themeID: theme.rawValue,
                    layoutRevision: richCoordinator.layoutRevision,
                    coordinator: richCoordinator
                ) { newPlain, newRTF in
                    updateTextBlock(id: id, plainText: newPlain, rtfBase64: newRTF)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if !detectedLinks.isEmpty {
                    JournalVerseCrossLinkBadgeStrip(
                        links: detectedLinks,
                        accent: accent,
                        isDark: isDark
                    ) { tappedLink in
                        dismissAllKeyboards()
                        previewingEditorCrossLink = tappedLink
                    }
                    .frame(height: RichTextCodec.linePitch)
                }
            }

        case .checklist(let id, let items):
            JournalChecklistBlockView(
                blockID: id,
                title: draft.checklistTitle(for: id),
                items: items,
                accent: accent,
                isDark: isDark,
                language: lang,
                focusedTodoID: $focusedTodoID,
                focusedChecklistTitleID: $focusedChecklistTitleID,
                onUpdateTitle: { nextTitle in
                    draft.setChecklistTitle(nextTitle, for: id)
                },
                onToggleItem: { itemID in
                    toggleTodoItem(blockID: id, itemID: itemID)
                },
                onUpdateText: { itemID, nextText in
                    updateTodoText(blockID: id, itemID: itemID, text: nextText)
                },
                onSubmitItem: { itemID in
                    submitTodoItem(blockID: id, itemID: itemID)
                },
                onDeleteItem: { itemID in
                    deleteTodoItem(blockID: id, itemID: itemID, focusPrevious: focusedTodoID == itemID)
                },
                onBackspaceEmptyItem: { itemID in
                    deleteTodoItem(blockID: id, itemID: itemID, focusPrevious: true)
                },
                onAddItem: {
                    addTodoItem(blockID: id)
                },
                onDeleteChecklist: {
                    QuranHaptics.light()
                    focusedTodoID = nil
                    withAnimation(QuranLiquidSpring.morph) {
                        draft.setChecklistTitle("", for: id)
                        removeBlock(id: id)
                    }
                }
            )
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 6)

        case .quote(let id, let quote):
            compactEmbeddedQuoteBlock(blockID: id, quote: quote, accent: accent, tokens: t, lang: lang)
                .padding(.vertical, 6)

        case .photo(let id, let fileName, let caption):
            JournalPhotoBlockView(
                fileName: fileName,
                caption: caption,
                language: lang,
                isCaptionFocused: $focusedPhotoCaptionID,
                blockID: id,
                onUpdateCaption: { nextCaption in
                    updatePhotoCaption(blockID: id, caption: nextCaption)
                },
                onExpand: {
                    QuranHaptics.light()
                    dismissAllKeyboards()
                    fullscreenPhoto = FullscreenPhotoItem(fileName: fileName, caption: caption)
                },
                onDelete: {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.morph) {
                        removeBlock(id: id)
                    }
                }
            )
            .padding(.vertical, 6)

        case .timestamp(let id, let stampDate):
            JournalTimestampPillBlockView(
                date: stampDate,
                noteCreatedAt: draft.createdAt,
                accent: accent,
                tokens: t,
                language: lang,
                onUpdateDate: { updatedDate in
                    updateTimestampBlock(id: id, date: updatedDate)
                },
                onDelete: {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.morph) {
                        removeBlock(id: id)
                    }
                }
            )
            .frame(height: RichTextCodec.linePitch)

        case .voiceNote(let id, let fileName, let durationSeconds, let waveformSamples):
            JournalVoiceNoteBlockView(
                blockID: id,
                fileName: fileName,
                durationSeconds: durationSeconds,
                waveformSamples: waveformSamples,
                accent: accent,
                isDark: isDark,
                tokens: t,
                language: lang,
                engine: voiceEngine,
                onPlayToggle: {
                    voiceEngine.togglePlayback(blockID: id, fileName: fileName, pausing: audio)
                },
                onScrub: { frac in
                    voiceEngine.seekPlayback(blockID: id, fileName: fileName, fraction: frac, pausing: audio)
                },
                onMoveStep: { stepDir in
                    moveVoiceNoteBlock(id: id, direction: stepDir)
                },
                onDelete: {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.morph) {
                        removeBlock(id: id)
                    }
                }
            )
        }
    }

    private func insertTimestampPillBlock() {
        QuranHaptics.selection()
        richCoordinator.flushActiveTextView { id, plain, rtf in
            updateTextBlock(id: id, plainText: plain, rtfBase64: rtf)
        }
        richCoordinator.snapshotCursorForInsertion()
        withAnimation(QuranLiquidSpring.islandMorph) {
            insertBlockAtCursor(.timestamp(id: UUID(), date: Date()))
        }
        if let nextTextID = richCoordinator.activeBlockID {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                richCoordinator.focus(blockID: nextTextID, moveCursorToEnd: false)
            }
        }
    }

    private func updateTimestampBlock(id: UUID, date: Date) {
        guard let idx = draft.blocks.firstIndex(where: { $0.id == id }),
              case .timestamp(let tid, _) = draft.blocks[idx] else { return }
        draft.blocks[idx] = .timestamp(id: tid, date: date)
        draft.syncDerivedFields()
    }

    // MARK: - To-Do Checklist Actions

    private func insertChecklistBlock() {
        richCoordinator.snapshotCursorForInsertion()
        let firstItem = JournalTodoItem()
        withAnimation(QuranLiquidSpring.viscous) {
            insertBlockAtCursor(.checklist(id: UUID(), items: [firstItem]))
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            focusedTodoID = firstItem.id
        }
    }

    private func toggleTodoItem(blockID: UUID, itemID: UUID) {
        guard let bIdx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .checklist(let cid, var items) = draft.blocks[bIdx],
              let iIdx = items.firstIndex(where: { $0.id == itemID }) else { return }
        QuranHaptics.selection()
        withAnimation(QuranLiquidSpring.dropletPop) {
            items[iIdx].isCompleted.toggle()
            draft.blocks[bIdx] = .checklist(id: cid, items: items)
            draft.syncDerivedFields()
        }
    }

    private func updateTodoText(blockID: UUID, itemID: UUID, text: String) {
        guard let bIdx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .checklist(let cid, var items) = draft.blocks[bIdx],
              let iIdx = items.firstIndex(where: { $0.id == itemID }) else { return }
        items[iIdx].text = text
        draft.blocks[bIdx] = .checklist(id: cid, items: items)
        draft.syncDerivedFields()
    }

    private func submitTodoItem(blockID: UUID, itemID: UUID) {
        guard let bIdx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .checklist(let cid, var items) = draft.blocks[bIdx],
              let iIdx = items.firstIndex(where: { $0.id == itemID }) else { return }

        let currentTrimmed = items[iIdx].text.trimmingCharacters(in: .whitespacesAndNewlines)
        if currentTrimmed.isEmpty && items.count > 1 {
            // Empty trailing item -> exit checklist cleanly into the text block below!
            items.remove(at: iIdx)
            draft.blocks[bIdx] = .checklist(id: cid, items: items)
            draft.syncDerivedFields()
            focusedTodoID = nil
            if bIdx + 1 < draft.blocks.count, draft.blocks[bIdx + 1].isText {
                richCoordinator.focus(blockID: draft.blocks[bIdx + 1].id, moveCursorToEnd: false)
            } else {
                let nextTextID = UUID()
                draft.blocks.insert(.text(id: nextTextID, plainText: "", rtfBase64: nil), at: bIdx + 1)
                richCoordinator.focus(blockID: nextTextID, moveCursorToEnd: true)
            }
            return
        }

        let newItem = JournalTodoItem()
        withAnimation(QuranLiquidSpring.morph) {
            items.insert(newItem, at: iIdx + 1)
            draft.blocks[bIdx] = .checklist(id: cid, items: items)
            draft.syncDerivedFields()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            focusedTodoID = newItem.id
        }
    }

    private func addTodoItem(blockID: UUID) {
        guard let bIdx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .checklist(let cid, var items) = draft.blocks[bIdx] else { return }
        QuranHaptics.light()
        let newItem = JournalTodoItem()
        withAnimation(QuranLiquidSpring.morph) {
            items.append(newItem)
            draft.blocks[bIdx] = .checklist(id: cid, items: items)
            draft.syncDerivedFields()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            focusedTodoID = newItem.id
        }
    }

    private func deleteTodoItem(blockID: UUID, itemID: UUID, focusPrevious: Bool = false) {
        guard let bIdx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .checklist(let cid, var items) = draft.blocks[bIdx] else { return }
        let removedIdx = items.firstIndex(where: { $0.id == itemID }) ?? 0
        QuranHaptics.light()
        withAnimation(QuranLiquidSpring.morph) {
            items.removeAll { $0.id == itemID }
            if items.isEmpty {
                focusedTodoID = nil
                removeBlock(id: blockID)
                if focusPrevious {
                    let prevText = draft.blocks.prefix(bIdx).last(where: \.isText) ?? draft.blocks.first(where: \.isText)
                    if let prevText {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                            richCoordinator.focus(blockID: prevText.id, moveCursorToEnd: true)
                        }
                    }
                }
            } else {
                draft.blocks[bIdx] = .checklist(id: cid, items: items)
                draft.syncDerivedFields()
                if focusPrevious {
                    let targetIdx = min(items.count - 1, max(0, removedIdx - 1))
                    let nextFocusID = items[targetIdx].id
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                        focusedTodoID = nextFocusID
                    }
                } else if focusedTodoID == itemID {
                    focusedTodoID = nil
                }
            }
        }
    }

    private func updatePhotoCaption(blockID: UUID, caption: String) {
        guard let idx = draft.blocks.firstIndex(where: { $0.id == blockID }),
              case .photo(let pid, let fName, _) = draft.blocks[idx] else { return }
        draft.blocks[idx] = .photo(id: pid, fileName: fName, caption: caption.isEmpty ? nil : caption)
        draft.syncDerivedFields()
    }

    // MARK: - Block Helpers

    private func isFirstTextBlock(_ id: UUID) -> Bool {
        draft.blocks.first(where: \.isText)?.id == id
    }

    private func updateTextBlock(id: UUID, plainText: String, rtfBase64: String?) {
        guard let idx = draft.blocks.firstIndex(where: { $0.id == id }) else { return }
        draft.blocks[idx] = .text(id: id, plainText: plainText, rtfBase64: rtfBase64)
        draft.syncDerivedFields()
    }

    private func insertBlockAtCursor(_ newBlock: JournalContentBlock) {
        let targetID = richCoordinator.savedInsertBlockID
            ?? richCoordinator.activeBlockID
            ?? draft.blocks.last(where: \.isText)?.id

        guard let targetID, let idx = draft.blocks.firstIndex(where: { $0.id == targetID }) else {
            let nextTextID = UUID()
            draft.blocks.append(newBlock)
            draft.blocks.append(.text(id: nextTextID, plainText: "", rtfBase64: nil))
            draft.syncDerivedFields()
            richCoordinator.activeBlockID = nextTextID
            return
        }

        if let split = richCoordinator.splitTextForInsertion(blockID: targetID),
           case .text(let origID, _, _) = draft.blocks[idx] {
            draft.blocks[idx] = .text(id: origID, plainText: split.beforePlain, rtfBase64: split.beforeRTF)
            let insertAt = idx + 1
            draft.blocks.insert(newBlock, at: insertAt)

            let afterTrimmed = split.afterPlain.trimmingCharacters(in: .whitespacesAndNewlines)
            if !afterTrimmed.isEmpty {
                let afterID = UUID()
                draft.blocks.insert(.text(id: afterID, plainText: split.afterPlain, rtfBase64: split.afterRTF), at: insertAt + 1)
                richCoordinator.activeBlockID = afterID
            } else if insertAt + 1 >= draft.blocks.count || !draft.blocks[insertAt + 1].isText {
                let nextID = UUID()
                draft.blocks.insert(.text(id: nextID, plainText: "", rtfBase64: nil), at: insertAt + 1)
                richCoordinator.activeBlockID = nextID
            } else {
                richCoordinator.activeBlockID = draft.blocks[insertAt + 1].id
            }
        } else {
            let insertAt = idx + 1
            draft.blocks.insert(newBlock, at: insertAt)
            if insertAt + 1 >= draft.blocks.count || !draft.blocks[insertAt + 1].isText {
                let nextID = UUID()
                draft.blocks.insert(.text(id: nextID, plainText: "", rtfBase64: nil), at: insertAt + 1)
                richCoordinator.activeBlockID = nextID
            }
        }

        if draft.blocks.count >= 3,
           case .text(_, let firstPlain, _) = draft.blocks[0],
           firstPlain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !draft.blocks[1].isText {
            draft.blocks.removeFirst()
        }

        if case .voiceNote = newBlock {
            normalizeBlocksAroundVoiceNotes()
        }

        draft.syncDerivedFields()
    }

    nonisolated private static func trimBoundaryNewlines(
        _ attr: NSAttributedString,
        leading: Bool,
        trailing: Bool
    ) -> NSAttributedString {
        let ns = attr.string as NSString
        guard ns.length > 0 else { return attr }
        var start = 0
        var end = ns.length
        if leading {
            while start < end {
                let c = ns.character(at: start)
                if c == 10 || c == 13 { start += 1 } else { break }
            }
        }
        if trailing {
            while end > start {
                let c = ns.character(at: end - 1)
                if c == 10 || c == 13 { end -= 1 } else { break }
            }
        }
        if start == 0 && end == ns.length { return attr }
        return attr.attributedSubstring(from: NSRange(location: start, length: max(0, end - start)))
    }

    private func normalizeBlocksAroundVoiceNotes() {
        coalesceAdjacentTextBlocks()
        let ink = RichTextCodec.resolvedUIColor(theme.tokens.primaryInk, isDark: isDarkResolved)
        let accentUI = RichTextCodec.resolvedUIColor(
            draft.tint != .none ? draft.tint.swatchColor : theme.tokens.accent,
            isDark: isDarkResolved
        )

        // 1. Remove phantom empty text blocks wedged before or between media blocks (preserving only the trailing cursor slot)
        var cleaned: [JournalContentBlock] = []
        for (i, blk) in draft.blocks.enumerated() {
            let isLast = (i == draft.blocks.count - 1)
            if case .text(_, let plain, _) = blk,
               plain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               !isLast {
                continue
            }
            cleaned.append(blk)
        }
        if cleaned.isEmpty || !(cleaned.last?.isText ?? false) {
            cleaned.append(.text(id: UUID(), plainText: "", rtfBase64: nil))
        }

        // 2. Strip phantom trailing/leading newlines directly bordering Voice Notes so top & bottom margins stay 100% symmetrical!
        for i in cleaned.indices {
            guard case .text(let tid, let plain, let rtf) = cleaned[i],
                  !plain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
            let nextIsVoice: Bool = {
                guard i + 1 < cleaned.count else { return false }
                if case .voiceNote = cleaned[i + 1] { return true }
                return false
            }()
            let prevIsVoice: Bool = {
                guard i > 0 else { return false }
                if case .voiceNote = cleaned[i - 1] { return true }
                return false
            }()
            guard nextIsVoice || prevIsVoice else { continue }
            let decoded = RichTextCodec.decode(
                plainText: plain,
                rtfBase64: rtf,
                inkColor: ink,
                accentColor: accentUI,
                isDark: isDarkResolved
            )
            let trimmed = Self.trimBoundaryNewlines(decoded, leading: prevIsVoice, trailing: nextIsVoice)
            if trimmed.string != plain {
                cleaned[i] = .text(id: tid, plainText: trimmed.string, rtfBase64: RichTextCodec.encodeRTF(trimmed))
            }
        }

        draft.blocks = cleaned
        richCoordinator.layoutRevision &+= 1
    }

    private func canMoveVoiceNote(id: UUID, direction: Int) -> Bool {
        guard let idx = draft.blocks.firstIndex(where: { $0.id == id }) else { return false }
        if direction < 0 {
            guard idx > 0 else { return false }
            return draft.blocks[0..<idx].contains { blk in
                if case .text(_, let plain, _) = blk {
                    return !plain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                }
                return true
            }
        } else {
            guard idx + 1 < draft.blocks.count else { return false }
            return draft.blocks[(idx + 1)..<draft.blocks.count].contains { blk in
                if case .text(_, let plain, _) = blk {
                    return !plain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                }
                return true
            }
        }
    }

    private func moveVoiceNoteBlock(id: UUID, direction: Int) {
        guard direction != 0 else { return }
        richCoordinator.flushActiveTextView { bid, plain, rtf in
            updateTextBlock(id: bid, plainText: plain, rtfBase64: rtf)
        }
        guard canMoveVoiceNote(id: id, direction: direction) else { return }
        dismissAllKeyboards()

        let ink = RichTextCodec.resolvedUIColor(theme.tokens.primaryInk, isDark: isDarkResolved)
        let accentUI = RichTextCodec.resolvedUIColor(
            draft.tint != .none ? draft.tint.swatchColor : theme.tokens.accent,
            isDark: isDarkResolved
        )

        QuranHaptics.selection()
        withAnimation(QuranLiquidSpring.morph) {
            normalizeBlocksAroundVoiceNotes()
            guard let idx = draft.blocks.firstIndex(where: { $0.id == id }) else { return }

            if direction < 0 {
                guard idx > 0 else { return }
                let prev = draft.blocks[idx - 1]
                if case .text(let prevID, let prevPlain, let prevRTF) = prev,
                   !prevPlain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    let decoded = RichTextCodec.decode(
                        plainText: prevPlain,
                        rtfBase64: prevRTF,
                        inkColor: ink,
                        accentColor: accentUI,
                        isDark: isDarkResolved
                    )
                    let cleanAttr = Self.trimBoundaryNewlines(decoded, leading: false, trailing: true)
                    let ns = cleanAttr.string as NSString
                    let nlRange = ns.range(of: "\n", options: .backwards)
                    if nlRange.location != NSNotFound {
                        let headAttr = Self.trimBoundaryNewlines(
                            cleanAttr.attributedSubstring(from: NSRange(location: 0, length: nlRange.location)),
                            leading: false,
                            trailing: true
                        )
                        let tailStart = nlRange.location + nlRange.length
                        let lastParaAttr = Self.trimBoundaryNewlines(
                            cleanAttr.attributedSubstring(from: NSRange(location: tailStart, length: max(0, ns.length - tailStart))),
                            leading: true,
                            trailing: false
                        )
                        if headAttr.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            draft.blocks.swapAt(idx - 1, idx)
                        } else {
                            draft.blocks[idx - 1] = .text(
                                id: prevID,
                                plainText: headAttr.string,
                                rtfBase64: RichTextCodec.encodeRTF(headAttr)
                            )
                            if !lastParaAttr.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                draft.blocks.insert(
                                    .text(
                                        id: UUID(),
                                        plainText: lastParaAttr.string,
                                        rtfBase64: RichTextCodec.encodeRTF(lastParaAttr)
                                    ),
                                    at: idx + 1
                                )
                            }
                        }
                    } else {
                        draft.blocks.swapAt(idx - 1, idx)
                    }
                } else {
                    draft.blocks.swapAt(idx - 1, idx)
                }
            } else {
                guard idx + 1 < draft.blocks.count else { return }
                let next = draft.blocks[idx + 1]
                if case .text(let nextID, let nextPlain, let nextRTF) = next {
                    if nextPlain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        if idx + 2 < draft.blocks.count {
                            draft.blocks.remove(at: idx + 1)
                            draft.blocks.swapAt(idx, idx + 1)
                        }
                    } else {
                        let decoded = RichTextCodec.decode(
                            plainText: nextPlain,
                            rtfBase64: nextRTF,
                            inkColor: ink,
                            accentColor: accentUI,
                            isDark: isDarkResolved
                        )
                        let cleanAttr = Self.trimBoundaryNewlines(decoded, leading: true, trailing: false)
                        let ns = cleanAttr.string as NSString
                        let nlRange = ns.range(of: "\n")
                        if nlRange.location != NSNotFound {
                            let firstParaAttr = Self.trimBoundaryNewlines(
                                cleanAttr.attributedSubstring(from: NSRange(location: 0, length: nlRange.location)),
                                leading: true,
                                trailing: true
                            )
                            let tailStart = nlRange.location + nlRange.length
                            let tailAttr = Self.trimBoundaryNewlines(
                                cleanAttr.attributedSubstring(from: NSRange(location: tailStart, length: max(0, ns.length - tailStart))),
                                leading: true,
                                trailing: false
                            )
                            if tailAttr.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                draft.blocks.swapAt(idx, idx + 1)
                            } else {
                                draft.blocks[idx + 1] = .text(
                                    id: nextID,
                                    plainText: tailAttr.string,
                                    rtfBase64: RichTextCodec.encodeRTF(tailAttr)
                                )
                                if !firstParaAttr.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    draft.blocks.insert(
                                        .text(
                                            id: UUID(),
                                            plainText: firstParaAttr.string,
                                            rtfBase64: RichTextCodec.encodeRTF(firstParaAttr)
                                        ),
                                        at: idx
                                    )
                                }
                            }
                        } else {
                            draft.blocks.swapAt(idx, idx + 1)
                        }
                    }
                } else {
                    draft.blocks.swapAt(idx, idx + 1)
                }
            }

            coalesceAdjacentTextBlocks()
            normalizeBlocksAroundVoiceNotes()
            draft.syncDerivedFields()
        }
    }

    private func removeBlock(id: UUID) {
        if let block = draft.blocks.first(where: { $0.id == id }) {
            switch block {
            case .photo(_, let fileName, _):
                let wasSaved = lastPersistedSnapshot.photoFileNames.contains(fileName)
                if !wasSaved {
                    JournalPhotoStorage.delete(named: fileName)
                }
            case .voiceNote(let vid, let fileName, _, _):
                if voiceEngine.playingBlockID == vid {
                    voiceEngine.stopPlayback()
                }
                let wasSaved = lastPersistedSnapshot.voiceNoteFileNames.contains(fileName)
                if !wasSaved {
                    JournalVoiceNoteStorage.delete(named: fileName)
                }
            default:
                break
            }
        }
        draft.blocks.removeAll { $0.id == id }
        coalesceAdjacentTextBlocks()
        if !draft.blocks.contains(where: \.isText) {
            draft.blocks.append(.text(id: UUID(), plainText: "", rtfBase64: nil))
        }
        draft.syncDerivedFields()
    }

    private func coalesceAdjacentTextBlocks() {
        guard draft.blocks.count > 1 else { return }
        let ink = RichTextCodec.resolvedUIColor(theme.tokens.primaryInk, isDark: isDarkResolved)
        let accentUI = RichTextCodec.resolvedUIColor(draft.tint != .none ? draft.tint.swatchColor : theme.tokens.accent, isDark: isDarkResolved)
        var merged: [JournalContentBlock] = []
        for block in draft.blocks {
            if case .text(let curID, let curPlain, let curRTF) = block,
               let last = merged.last,
               case .text(let prevID, let prevPlain, let prevRTF) = last {
                let combined = RichTextCodec.mergeBlocks(
                    firstPlain: prevPlain, firstRTF: prevRTF,
                    secondPlain: curPlain, secondRTF: curRTF,
                    inkColor: ink,
                    accentColor: accentUI,
                    isDark: isDarkResolved
                )
                merged[merged.count - 1] = .text(id: prevID, plainText: combined.plainText, rtfBase64: combined.rtfBase64)
                if richCoordinator.activeBlockID == curID {
                    richCoordinator.activeBlockID = prevID
                }
            } else {
                merged.append(block)
            }
        }
        draft.blocks = merged
    }

    // MARK: - Top Bar (Title Inside Native Liquid Glass Pillbar + Lock Button Left of Share — Zero In-Editor Pin!)

    private func toggleLockAction(lang: AppLanguage) {
        richCoordinator.flushActiveTextView { id, plain, rtf in
            updateTextBlock(id: id, plainText: plain, rtfBase64: rtf)
        }
        dismissAllKeyboards()
        if !QuranJournalVaultSecurity.shared.hasConfiguredPin {
            QuranHaptics.selection()
            // Defer slightly so any active UIMenu or keyboard teardown completes cleanly before presenting the 6-digit PIN creation sheet!
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                showEditorVaultPinSetup = true
            }
            return
        }
        performEditorLockToggle(lang: lang)
    }

    private func performEditorLockToggle(lang: AppLanguage) {
        withAnimation(QuranLiquidSpring.dropletPop) {
            draft.isLocked.toggle()
            if draft.isLocked {
                draft.isPinned = false
            }
        }
        if draft.isLocked {
            QuranHaptics.success()
        } else {
            QuranHaptics.selection()
        }
        var clean = draft
        clean.syncDerivedFields()
        if clean.isMeaningful || isExisting {
            didSaveExplicitly = true
            store.saveJournalNote(clean, silent: true)
            lastPersistedSnapshot = clean
            store.showToast(
                clean.isLocked
                    ? L.m(lang, en: "Note locked", id: "Catatan dikunci", nl: "Notitie vergrendeld", fr: "Note verrouillée", de: "Notiz gesperrt", zh: "札记已锁定", ja: "ノートをロックしました")
                    : L.m(lang, en: "Note unlocked", id: "Kunci catatan dibuka", nl: "Notitie ontgrendeld", fr: "Note déverrouillée", de: "Notiz entsperrt", zh: "已解除锁定", ja: "ロックを解除しました")
            )
            // When locking a note from the main Journal (outside the Vault session), move it immediately into the Vault!
            if clean.isLocked && !store.isInsideLockedVaultSubpage {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                    onCloseEditor()
                }
            }
        } else {
            store.showToast(
                clean.isLocked
                    ? L.m(lang, en: "Will save as locked note", id: "Akan disimpan sebagai catatan terkunci", nl: "Wordt vergrendeld opgeslagen", fr: "Sera enregistrée verrouillée", de: "Wird gesperrt gespeichert", zh: "将保存为加密札记", ja: "ロック付きで保存されます")
                    : L.m(lang, en: "Note unlocked", id: "Kunci catatan dibuka", nl: "Notitie ontgrendeld", fr: "Note déverrouillée", de: "Notiz entsperrt", zh: "已解除锁定", ja: "ロックを解除しました")
            )
        }
    }

    private func shareNoteAction(lang: AppLanguage) {
        finalizeVoiceRecordingIfActive()
        voiceEngine.stopPlayback()
        richCoordinator.flushActiveTextView { id, plain, rtf in
            updateTextBlock(id: id, plainText: plain, rtfBase64: rtf)
        }
        dismissAllKeyboards()
        var shareNote = draft
        shareNote.syncDerivedFields()
        guard shareNote.isMeaningful else { return }
        QuranHaptics.selection()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            editorShareNotePayload = shareNote
        }
    }

    private func deleteNoteAction() {
        QuranHaptics.light()
        if isExisting {
            showDeleteConfirm = true
        } else {
            didDelete = true
            dismissAllKeyboards()
            onCloseEditor()
        }
    }

    private func measureTitleTextWidth(_ text: String) -> CGFloat {
        let font = UIFont.systemFont(ofSize: 14.5, weight: .semibold)
        let size = (text as NSString).size(withAttributes: [.font: font])
        return ceil(size.width)
    }

    private func editorTopBar(accent: Color, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let canShare = draft.isMeaningful
        let showTrash = isExisting || draft.isMeaningful
        let destructiveRed = Color(red: 0.90, green: 0.23, blue: 0.22)
        let trimmedTitle = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let placeholder = L.noteTitlePlaceholder(lang)
        let sizingString = draft.title.isEmpty ? placeholder : draft.title
        let measuredWidth = measureTitleTextWidth(sizingString)
        let innerHorizPad: CGFloat = 28

        return GeometryReader { geo in
            // Strictly locked to parent container width — child text can NEVER inflate barW or push buttons off-screen!
            let barW = max(260, geo.size.width)
            let expandedRightWidth: CGFloat = showTrash ? 88 : 40
            let maxExpandedPillWidth = max(84, barW - 40 - 8 - expandedRightWidth - 8)
            let compactCenterPillWidth = max(110, barW - 40 - 8 - 8 - 40)

            let shouldCompactRightActions = (measuredWidth + innerHorizPad) > maxExpandedPillWidth
            let activePillWidth: CGFloat = shouldCompactRightActions
                ? compactCenterPillWidth
                : min(maxExpandedPillWidth, max(108, measuredWidth + innerHorizPad))
            let shouldRunMarquee = !isTitleEditing && !trimmedTitle.isEmpty && (measuredWidth + innerHorizPad) > activePillWidth

            editorGlassContainer {
                HStack(spacing: 8) {
                    QuranHeaderOrb(glyph: .backArrow, size: 40, iconSize: 15.5, accessibilityTitle: L.savedTitle(lang)) {
                        saveAndClose()
                    }

                    // Always-Editable Native Liquid Glass Title Pillbar (UITextField Stays Mounted Underneath Marquee!)
                    ZStack(alignment: .leading) {
                        JournalTopPillTitleTextField(
                            text: $draft.title,
                            isEditing: $isTitleEditing,
                            placeholder: placeholder,
                            textColor: UIColor(t.primaryInk),
                            placeholderColor: UIColor(t.secondaryInk.opacity(0.60)),
                            tintColor: UIColor(accent),
                            isConcealedByMarquee: shouldRunMarquee
                        )
                        .padding(.horizontal, 14)
                        .frame(width: activePillWidth, height: 40)

                        if shouldRunMarquee {
                            JournalTitleRunningMarquee(
                                text: trimmedTitle,
                                textColor: t.primaryInk,
                                containerWidth: activePillWidth,
                                measuredTextWidth: measuredWidth
                            )
                            .contentShape(Capsule())
                            .onTapGesture {
                                QuranHaptics.selection()
                                isTitleEditing = true
                            }
                            .accessibilityLabel(trimmedTitle)
                            .accessibilityAddTraits(.isButton)
                        }
                    }
                    .frame(width: activePillWidth, height: 40, alignment: .leading)
                    .clipShape(Capsule(style: .continuous))
                    .quranGlassCapsule(interactive: false)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(isTitleEditing ? accent.opacity(0.48) : Color.clear, lineWidth: 0.95)
                    )

                    if !shouldCompactRightActions {
                        Spacer(minLength: 0)

                        Button {
                            shareNoteAction(lang: lang)
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(canShare ? t.primaryInk : t.secondaryInk.opacity(0.35))
                                .frame(width: 40, height: 40)
                                .contentShape(Circle())
                                .quranGlassOrb(interactive: true)
                        }
                        .quranLiquidPress(intensity: 1.15)
                        .disabled(!canShare)
                        .accessibilityLabel(L.shareCard(lang))
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.86)),
                                removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.84))
                            )
                        )

                        if showTrash {
                            Button {
                                deleteNoteAction()
                            } label: {
                                QuranRoundedIcon(glyph: .trashBin, size: 15, strokeWidth: 1.85)
                                    .foregroundStyle(Color.white)
                                    .frame(width: 40, height: 40)
                                    .background(destructiveRed, in: Circle())
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white.opacity(0.24), lineWidth: 0.75)
                                    )
                                    .shadow(color: destructiveRed.opacity(0.26), radius: 7, x: 0, y: 3)
                                    .contentShape(Circle())
                            }
                            .quranLiquidPress(intensity: 1.15)
                            .transition(QuranTransition.microPop)
                            .accessibilityLabel(L.deleteLabel(lang))
                        }
                    } else {
                        // Copy, Share & Delete collapse cleanly into ONE single circular Liquid Glass orb!
                        Menu {
                            Button {
                                richCoordinator.flushActiveTextView { id, plain, rtf in
                                    updateTextBlock(id: id, plainText: plain, rtfBase64: rtf)
                                }
                                var snapshot = draft
                                snapshot.syncDerivedFields()
                                var parts: [String] = []
                                let ct = snapshot.title.trimmingCharacters(in: .whitespacesAndNewlines)
                                if !ct.isEmpty { parts.append(ct) }
                                let cb = snapshot.body.trimmingCharacters(in: .whitespacesAndNewlines)
                                if !cb.isEmpty { parts.append(cb) }
                                UIPasteboard.general.string = parts.joined(separator: "\n\n")
                                QuranHaptics.selection()
                                store.showToast(
                                    L.m(lang, en: "Copied to clipboard", id: "Teks catatan disalin", nl: "Gekopieerd", fr: "Texte copié", de: "Text kopiert", zh: "已复制文本", ja: "テキストをコピーしました")
                                )
                            } label: {
                                Label(
                                    L.m(lang, en: "Copy Text", id: "Salin Teks", nl: "Kopieer tekst", fr: "Copier le texte", de: "Text kopieren", zh: "复制文本", ja: "テキストをコピー"),
                                    systemImage: "doc.on.doc"
                                )
                            }
                            .disabled(!canShare)

                            Button {
                                shareNoteAction(lang: lang)
                            } label: {
                                Label(L.shareCard(lang), systemImage: "square.and.arrow.up")
                            }
                            .disabled(!canShare)

                            if showTrash {
                                Divider()
                                Button(role: .destructive) {
                                    deleteNoteAction()
                                } label: {
                                    Label(L.deleteLabel(lang), systemImage: "trash")
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 40, height: 40)
                                .contentShape(Circle())
                                .quranGlassOrb(interactive: true)
                        }
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80)),
                                removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80))
                            )
                        )
                        .accessibilityLabel(L.m(lang, en: "Note actions", id: "Aksi catatan", nl: "Notitie-acties", fr: "Actions de la note", de: "Notizaktionen", zh: "札记操作", ja: "ノートの操作"))
                    }
                }
                .frame(width: barW, height: 40)
            }
            .animation(QuranLiquidSpring.islandMorph, value: shouldCompactRightActions)
            .animation(QuranLiquidSpring.morph, value: showTrash)
            .animation(QuranLiquidSpring.morph, value: isTitleEditing)
        }
        .frame(height: 40)
    }

    // MARK: - Rich Formatting Strip (Shown Above Bottom Bar When `Aa` Active)

    private func richFormattingStrip(accent: Color, tokens t: QuranThemeTokens) -> some View {
        let state = richCoordinator.activeFormat
        let fallbackID = draft.blocks.last(where: \.isText)?.id

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 3) {
                formatIconButton("arrow.uturn.backward", isActive: false, accent: accent, tokens: t) {
                    richCoordinator.apply(.undo, fallbackBlockID: fallbackID)
                }
                .opacity(state.canUndo ? 1.0 : 0.36)
                .disabled(!state.canUndo)

                formatIconButton("arrow.uturn.forward", isActive: false, accent: accent, tokens: t) {
                    richCoordinator.apply(.redo, fallbackBlockID: fallbackID)
                }
                .opacity(state.canRedo ? 1.0 : 0.36)
                .disabled(!state.canRedo)

                Divider().frame(height: 18).overlay(t.hairline).padding(.horizontal, 2)

                formatButton("B", weight: .bold, isActive: state.isBold, accent: accent, tokens: t) {
                    richCoordinator.apply(.bold, fallbackBlockID: fallbackID)
                }
                formatButton("I", italic: true, isActive: state.isItalic, accent: accent, tokens: t) {
                    richCoordinator.apply(.italic, fallbackBlockID: fallbackID)
                }
                formatButton("U", underline: true, isActive: state.isUnderline, accent: accent, tokens: t) {
                    richCoordinator.apply(.underline, fallbackBlockID: fallbackID)
                }
                formatButton("S", strike: true, isActive: state.isStrikethrough, accent: accent, tokens: t) {
                    richCoordinator.apply(.strikethrough, fallbackBlockID: fallbackID)
                }

                Divider().frame(height: 18).overlay(t.hairline).padding(.horizontal, 2)

                formatIconButton("textformat.size.larger", isActive: state.isHeading, accent: accent, tokens: t) {
                    richCoordinator.apply(.heading, fallbackBlockID: fallbackID)
                }
                formatIconButton("list.bullet", isActive: state.isBullet, accent: accent, tokens: t) {
                    richCoordinator.apply(.bullet, fallbackBlockID: fallbackID)
                }
                formatIconButton("list.number", isActive: state.isNumbered, accent: accent, tokens: t) {
                    richCoordinator.apply(.numbered, fallbackBlockID: fallbackID)
                }
                formatIconButton("highlighter", isActive: state.isHighlight, accent: accent, tokens: t) {
                    richCoordinator.apply(.highlight, fallbackBlockID: fallbackID)
                }
                formatIconButton("clock", isActive: false, accent: accent, tokens: t) {
                    insertTimestampPillBlock()
                }

                Divider().frame(height: 18).overlay(t.hairline).padding(.horizontal, 2)

                formatIconButton("text.alignleft", isActive: state.alignment == .left, accent: accent, tokens: t) {
                    richCoordinator.apply(.alignLeft, fallbackBlockID: fallbackID)
                }
                formatIconButton("text.aligncenter", isActive: state.alignment == .center, accent: accent, tokens: t) {
                    richCoordinator.apply(.alignCenter, fallbackBlockID: fallbackID)
                }
                formatIconButton("text.alignright", isActive: state.alignment == .right, accent: accent, tokens: t) {
                    richCoordinator.apply(.alignRight, fallbackBlockID: fallbackID)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
        }
        .frame(height: 40)
        .quranGlassCapsule(interactive: true)
    }

    private func formatButton(
        _ label: String,
        weight: Font.Weight = .semibold,
        italic: Bool = false,
        underline: Bool = false,
        strike: Bool = false,
        isActive: Bool,
        accent: Color,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 14, weight: weight))
                .italic(italic)
                .underline(underline)
                .strikethrough(strike)
                .foregroundStyle(isActive ? accent : t.primaryInk)
                .frame(width: 32, height: 30)
                .background(isActive ? accent.opacity(0.15) : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func formatIconButton(
        _ systemName: String,
        isActive: Bool,
        accent: Color,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13.5, weight: isActive ? .semibold : .medium))
                .foregroundStyle(isActive ? accent : t.primaryInk)
                .frame(width: 32, height: 30)
                .background(isActive ? accent.opacity(0.15) : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Unified Liquid Glass Bubble Card for Page Colour + Paper Style

    private func unifiedStationeryBubbleCard(accent: Color, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let isDark = isDarkResolved

        return VStack(alignment: .leading, spacing: 11) {
            // 1. Page Colour Swatches Row
            VStack(alignment: .leading, spacing: 6) {
                Text(
                    L.m(
                        lang,
                        en: "Page Colour",
                        id: "Warna Kertas",
                        nl: "Paginakleur",
                        fr: "Couleur de page",
                        de: "Seitenfarbe",
                        zh: "纸张底色",
                        ja: "ページカラー"
                    )
                )
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

                HStack(spacing: 10) {
                    ForEach(VerseHighlightColor.allCases) { color in
                        let selected = (draft.tint == color)
                        let fill = color == .none
                            ? t.elevatedSurface
                            : color.journalPageColor(isDark: isDark, fallback: t.elevatedSurface)
                        let ringTint = color == .none ? t.accent : color.swatchColor

                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.dropletPop) {
                                draft.tint = color
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(fill)
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(
                                                color == .none ? t.strongHairline : color.swatchColor.opacity(0.75),
                                                lineWidth: 1.15
                                            )
                                    )

                                if color != .none {
                                    Circle()
                                        .fill(color.swatchColor)
                                        .frame(width: 11, height: 11)
                                }

                                if selected {
                                    Circle()
                                        .strokeBorder(ringTint, lineWidth: 2.0)
                                        .frame(width: 34, height: 34)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Divider().overlay(t.hairline.opacity(0.7))

            // 2. Paper Style Pills Row
            VStack(alignment: .leading, spacing: 6) {
                Text(
                    L.m(
                        lang,
                        en: "Paper Style",
                        id: "Jenis Kertas",
                        nl: "Papierstijl",
                        fr: "Style de papier",
                        de: "Papierstil",
                        zh: "纸张样式",
                        ja: "用紙スタイル"
                    )
                )
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

                HStack(spacing: 5) {
                    ForEach(JournalPaperStyle.allCases) { style in
                        let selected = (draft.paperStyle == style)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                draft.paperStyle = style
                                store.defaultJournalPaperStyle = style
                            }
                        } label: {
                            HStack(spacing: 4.5) {
                                Image(systemName: style.systemIcon)
                                    .font(.system(size: 11, weight: selected ? .semibold : .medium))
                                Text(style.title(for: lang))
                                    .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                            .foregroundStyle(selected ? accent : t.primaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 32)
                            .background(
                                selected ? accent.opacity(0.15) : t.insetSurface.opacity(0.75),
                                in: Capsule(style: .continuous)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(selected ? accent.opacity(0.32) : Color.clear, lineWidth: 0.8)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Divider().overlay(t.hairline.opacity(0.7))

            // 3. Handcrafted Optical Atmosphere Gallery (14 Scenic Paper Themes!)
            VStack(alignment: .leading, spacing: 6) {
                Text(
                    L.m(
                        lang,
                        en: "Atmosphere",
                        id: "Tema Latar Kertas",
                        nl: "Achtergrondthema",
                        fr: "Atmosphère du papier",
                        de: "Papier-Atmosphäre",
                        zh: "纸张意境",
                        ja: "背景テーマ"
                    )
                )
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 2)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(JournalPaperAtmosphere.allCases) { atm in
                            let selected = (draft.atmosphere == atm)
                            let baseFill = draft.tint == .none
                                ? t.elevatedSurface
                                : draft.tint.journalPageColor(isDark: isDark, fallback: t.elevatedSurface)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.islandMorph) {
                                    draft.atmosphere = atm
                                }
                            } label: {
                                VStack(spacing: 4) {
                                    JournalAtmosphereSwatchThumbnail(
                                        atmosphere: atm,
                                        isDark: isDark,
                                        baseColor: baseFill
                                    )
                                    .frame(width: 58, height: 38)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(
                                                selected ? accent : t.strongHairline.opacity(0.65),
                                                lineWidth: selected ? 1.85 : 0.75
                                            )
                                    )
                                    .overlay(alignment: .topTrailing) {
                                        if selected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(accent, Color.white)
                                                .padding(3)
                                        }
                                    }

                                    Text(atm.title(for: lang))
                                        .font(.system(size: 9.8, weight: selected ? .semibold : .medium))
                                        .foregroundStyle(selected ? accent : t.secondaryInk)
                                        .lineLimit(1)
                                        .frame(width: 60)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 2)
                }
                .padding(.horizontal, -13)
            }
        }
        .padding(13)
        .quranGlassCard(cornerRadius: 22)
        .shadow(color: Color.black.opacity(0.12), radius: 16, x: 0, y: 6)
    }

    @ViewBuilder
    private func editorGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    // MARK: - Bottom Bar: [ Aa · Checklist · Pick Verse · Photo · Paper+Colour ]  Spacer  [ Audio ]  [ Voice Note <-> Massive Live Waveform Pillbar ]  [ ✓ Save ]

    private func startVoiceNoteRecordingAction(lang: AppLanguage) {
        toolbarIdleMinimizeTask?.cancel()
        if showStationeryPopover || showFormatBar {
            withAnimation(QuranLiquidSpring.islandMorph) {
                showStationeryPopover = false
                showFormatBar = false
            }
        }
        richCoordinator.flushActiveTextView { id, plain, rtf in
            updateTextBlock(id: id, plainText: plain, rtfBase64: rtf)
        }
        richCoordinator.snapshotCursorForInsertion()
        dismissAllKeyboards()
        voiceEngine.startRecording(pausing: audio) {
            store.showToast(
                L.m(
                    lang,
                    en: "Enable Microphone in Settings to record voice notes",
                    id: "Aktifkan izin Mikrofon di Pengaturan untuk merekam suara",
                    nl: "Schakel microfoon in via Instellingen",
                    fr: "Activez le microphone dans Réglages",
                    de: "Mikrofon in Einstellungen aktivieren",
                    zh: "请在系统设置中允许麦克风权限",
                    ja: "設定でマイクへのアクセスを許可してください"
                )
            )
        }
    }

    private func finalizeVoiceRecordingIfActive() {
        guard voiceEngine.isRecording else { return }
        if let recorded = voiceEngine.finishRecording() {
            withAnimation(QuranLiquidSpring.viscous) {
                insertBlockAtCursor(
                    .voiceNote(
                        id: UUID(),
                        fileName: recorded.fileName,
                        durationSeconds: recorded.duration,
                        waveformSamples: recorded.samples
                    )
                )
            }
        }
        scheduleEditorToolbarIdleMinimize(delayNanoseconds: 3_000_000_000)
    }

    private func editorBottomToolbar(
        accent: Color,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        showInlineAudioRow: Bool = false,
        showCompactAudioOrb: Bool = false
    ) -> some View {
        let canSave = draft.isMeaningful
        let isRecordingVoice = voiceEngine.isRecording
        let hasCustomStationery = (draft.paperStyle != .plain || draft.tint != .none || draft.atmosphere != .none)
        let toolbarHeight: CGFloat = 44
        let activeBarHeight: CGFloat = isRecordingVoice ? 48 : toolbarHeight
        // Smart left-control adaptation: whenever the right ✓ orb morphs into the "Saved" pillbar,
        // left writing tools minimize to (+) and any inline audio bar condenses to a compact orb so zero collision ever occurs!
        let isSavedPillExpanded = showInlineSavedPill && !isRecordingVoice
        let isToolsCollapsed = isSavedPillExpanded || (isEditorToolbarMinimized && !isRelatedToolbarOptionOpen)
        let effectiveShowInlineAudioRow = showInlineAudioRow && !isSavedPillExpanded
        let effectiveShowCompactAudioOrb = showCompactAudioOrb || (showInlineAudioRow && isSavedPillExpanded)
        let expandedToolsWidth: CGFloat = 204
        let savedLabelText = L.m(
            lang,
            en: "Saved",
            id: "Tersimpan",
            nl: "Opgeslagen",
            fr: "Enregistré",
            de: "Gespeichert",
            zh: "已保存",
            ja: "保存済み"
        )
        let savedLabelMeasured = ceil((savedLabelText as NSString).size(withAttributes: [
            .font: UIFont.systemFont(ofSize: 13, weight: .semibold)
        ]).width)
        let expandedSavedPillWidth: CGFloat = max(98, savedLabelMeasured + 46)
        let liquidMorphSpring = Animation.spring(response: 0.36, dampingFraction: 0.80, blendDuration: 0.06)
        let liveCoral = Color(red: 0.94, green: 0.25, blue: 0.30)

        return HStack(alignment: .center, spacing: 8) {
            if isRecordingVoice {
                // Left Slot During Voice Note Recording: Clean 44×44 Cancel Recording Orb
                Button {
                    voiceEngine.cancelRecording()
                    scheduleEditorToolbarIdleMinimize(delayNanoseconds: 3_000_000_000)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14.5, weight: .bold))
                        .foregroundStyle(liveCoral)
                        .frame(width: toolbarHeight, height: toolbarHeight)
                        .contentShape(Circle())
                        .modifier(QuranMatchedGlassOrbModifier(glassID: "journal-tools-glass", namespace: journalAudioDockNS))
                }
                .quranLiquidPress(intensity: 1.18)
                .transition(
                    .asymmetric(
                        insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80, anchor: .leading)),
                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80, anchor: .leading))
                    )
                )
                .accessibilityLabel(L.cancelLabel(lang))
            } else {
                // Single Persistent Liquid Glass Shell that stretches continuously between 44×44 (+) Orb and 204×44 5-Tool Pillbar!
                ZStack {
                    // 1. Expanded 5-Tool Writing Row (Unfurls smoothly inside the stretching glass shell)
                    HStack(spacing: 0) {
                        Button {
                            QuranHaptics.selection()
                            withAnimation(liquidMorphSpring) {
                                if showStationeryPopover { showStationeryPopover = false }
                                showFormatBar.toggle()
                            }
                            if !showFormatBar {
                                scheduleEditorToolbarIdleMinimize()
                            } else {
                                toolbarIdleMinimizeTask?.cancel()
                            }
                        } label: {
                            Text("Aa")
                                .font(.system(size: 13.5, weight: showFormatBar ? .bold : .semibold))
                                .foregroundStyle(showFormatBar ? accent : t.primaryInk)
                                .frame(width: 38, height: toolbarHeight)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L.formatLabel(lang))

                        Divider().frame(height: 16).overlay(t.hairline)

                        Button {
                            QuranHaptics.selection()
                            showStationeryPopover = false
                            showFormatBar = false
                            insertChecklistBlock()
                            scheduleEditorToolbarIdleMinimize()
                        } label: {
                            Image(systemName: "checklist")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 38, height: toolbarHeight)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L.checklistLabel(lang))

                        Divider().frame(height: 16).overlay(t.hairline)

                        Button {
                            QuranHaptics.selection()
                            toolbarIdleMinimizeTask?.cancel()
                            showStationeryPopover = false
                            showFormatBar = false
                            richCoordinator.snapshotCursorForInsertion()
                            dismissAllKeyboards()
                            showVersePicker = true
                        } label: {
                            QuranPickVerseCompactIcon(size: 16, strokeWidth: 1.75)
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 38, height: toolbarHeight)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L.quoteVerseLabel(lang))

                        Divider().frame(height: 16).overlay(t.hairline)

                        PhotosPicker(selection: $pickedPhotoItems, maxSelectionCount: 5, matching: .images) {
                            Image(systemName: "photo")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 38, height: toolbarHeight)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel(L.addPhotoLabel(lang))

                        Divider().frame(height: 16).overlay(t.hairline)

                        Button {
                            QuranHaptics.selection()
                            withAnimation(liquidMorphSpring) {
                                if showFormatBar { showFormatBar = false }
                                showStationeryPopover.toggle()
                            }
                            if !showStationeryPopover {
                                scheduleEditorToolbarIdleMinimize()
                            } else {
                                toolbarIdleMinimizeTask?.cancel()
                            }
                        } label: {
                            QuranPaperAndColorUnifiedIcon(
                                size: 16.5,
                                swatchColor: draft.tint == .none ? nil : draft.tint.swatchColor,
                                hasPattern: draft.paperStyle != .plain,
                                strokeWidth: 1.75
                            )
                            .foregroundStyle(showStationeryPopover || hasCustomStationery ? accent : t.primaryInk)
                            .frame(width: 38, height: toolbarHeight)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L.m(lang, en: "Page Colour & Paper", id: "Warna & Jenis Kertas", nl: "Paginakleur & papier", fr: "Couleur & papier", de: "Seitenfarbe & Papier", zh: "纸张底色与样式", ja: "ページカラーと用紙"))
                    }
                    .padding(.horizontal, 5)
                    .frame(width: expandedToolsWidth, height: toolbarHeight)
                    .opacity(isToolsCollapsed ? 0.0 : 1.0)
                    .scaleEffect(isToolsCollapsed ? 0.72 : 1.0, anchor: .leading)
                    .blur(radius: isToolsCollapsed ? 5.0 : 0.0)
                    .allowsHitTesting(!isToolsCollapsed)

                    // 2. Collapsed (+) Trigger Centered Inside the Exact Same Stretching Liquid Glass Shell
                    Button {
                        QuranHaptics.selection()
                        inlineSavedResetTask?.cancel()
                        withAnimation(liquidMorphSpring) {
                            showInlineSavedPill = false
                            isEditorToolbarMinimized = false
                        }
                        scheduleEditorToolbarIdleMinimize(delayNanoseconds: 3_200_000_000)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 15.5, weight: .semibold))
                            .foregroundStyle(hasCustomStationery ? accent : t.primaryInk)
                            .rotationEffect(.degrees(isToolsCollapsed ? 0 : 90))
                            .scaleEffect(isToolsCollapsed ? 1.0 : 0.45)
                            .frame(width: toolbarHeight, height: toolbarHeight)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .opacity(isToolsCollapsed ? 1.0 : 0.0)
                    .blur(radius: isToolsCollapsed ? 0.0 : 4.0)
                    .allowsHitTesting(isToolsCollapsed)
                    .accessibilityLabel(L.m(lang, en: "Expand writing tools", id: "Buka alat catatan", nl: "Schrijftools tonen", fr: "Afficher les outils", de: "Werkzeuge einblenden", zh: "展开编辑工具", ja: "編集ツールを展開"))
                }
                .frame(width: isToolsCollapsed ? toolbarHeight : expandedToolsWidth, height: toolbarHeight)
                .clipShape(Capsule(style: .continuous))
                .contentShape(Capsule(style: .continuous))
                .modifier(QuranMatchedGlassCapsuleModifier(glassID: "journal-tools-glass", namespace: journalAudioDockNS))

                if effectiveShowInlineAudioRow {
                    SmartAudioLiquidRow(
                        namespace: journalAudioDockNS,
                        pillGlassID: "journal-smart-audio-pill",
                        orbGlassID: "journal-smart-audio-orb",
                        barHeight: toolbarHeight,
                        isCompactInline: true,
                        activeNotice: nil,
                        isSavedCheck: false,
                        wrapsInOwnGlassContainer: false
                    )
                } else {
                    Spacer(minLength: 4)
                }

                if effectiveShowCompactAudioOrb,
                   let sNum = audio.currentSurahNumber,
                   let aNum = audio.currentAyahNumber {
                    let sObj = repository.surah(sNum)
                    QuranHoldSlideToStopPlayOrb(
                        namespace: journalAudioDockNS,
                        orbGlassID: "journal-smart-audio-orb",
                        orbSize: toolbarHeight,
                        iconSize: 14.5,
                        isPlaying: audio.isPlaying,
                        isBuffering: audio.isBuffering,
                        canSlideToStop: audio.hasActiveTrack,
                        language: lang,
                        usesMatchedGlassID: true,
                        onTap: {
                            QuranHaptics.light()
                            audio.togglePlayPause()
                        },
                        onStop: {
                            audio.stop()
                        }
                    )
                    .contentShape(.contextMenuPreview, Circle())
                    .contextMenu {
                        AudioPillbarContextMenuItems(
                            surahNumber: sNum,
                            ayahNumber: aNum,
                            surah: sObj,
                            useTranslatedNames: store.isTranslationOnlyActive
                        )
                    }
                }
            }

            // Single Persistent Stretching Shell: 44×44 Voice Note Button Beside ✓  <->  Full-Width Massive Live Voice Waveform Pillbar!
            ZStack {
                // Expanded Massive Live Waveform Interior
                HStack(spacing: 9) {
                    HStack(spacing: 5.5) {
                        Circle()
                            .fill(liveCoral)
                            .frame(width: 7.5, height: 7.5)
                            .shadow(color: liveCoral.opacity(0.65), radius: 5, x: 0, y: 0)
                            .scaleEffect(0.92 + CGFloat(min(0.45, voiceEngine.instantLevel * 0.55)))

                        Text(JournalVoiceNoteStorage.formatDuration(voiceEngine.elapsedSeconds))
                            .font(.system(size: 12, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                            .frame(minWidth: 32, alignment: .leading)
                    }

                    MassiveLiveVoiceWaveformView(
                        bars: voiceEngine.liveBars,
                        instantLevel: voiceEngine.instantLevel,
                        accent: accent,
                        theme: theme,
                        hasCustomTint: draft.tint != .none,
                        isDark: isDarkResolved,
                        isActive: isRecordingVoice
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                }
                .padding(.leading, 13)
                .padding(.trailing, 11)
                .opacity(isRecordingVoice ? 1.0 : 0.0)
                .scaleEffect(isRecordingVoice ? 1.0 : 0.72, anchor: .trailing)
                .blur(radius: isRecordingVoice ? 0.0 : 4.5)
                .allowsHitTesting(isRecordingVoice)

                // Collapsed 44×44 Circular Voice Note Trigger Centered Inside the Exact Same Shell
                Button {
                    inlineSavedResetTask?.cancel()
                    showInlineSavedPill = false
                    startVoiceNoteRecordingAction(lang: lang)
                } label: {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .scaleEffect(isRecordingVoice ? 0.45 : 1.0)
                        .frame(width: toolbarHeight, height: toolbarHeight)
                        .contentShape(Circle())
                }
                .quranLiquidPress(intensity: 1.18)
                .opacity(isRecordingVoice ? 0.0 : 1.0)
                .blur(radius: isRecordingVoice ? 4.0 : 0.0)
                .allowsHitTesting(!isRecordingVoice)
                .accessibilityLabel(
                    L.m(lang, en: "Record Voice Note", id: "Rekam Catatan Suara", nl: "Spraaknotitie opnemen", fr: "Note vocale", de: "Sprachnotiz aufnehmen", zh: "录制语音札记", ja: "ボイスノートを録音")
                )
            }
            .frame(width: isRecordingVoice ? nil : toolbarHeight, height: activeBarHeight)
            .frame(maxWidth: isRecordingVoice ? .infinity : nil)
            .clipShape(Capsule(style: .continuous))
            .contentShape(Capsule(style: .continuous))
            .modifier(QuranMatchedGlassCapsuleModifier(glassID: "journal-voicenote-glass", namespace: journalAudioDockNS))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(
                        isRecordingVoice
                            ? liveCoral.opacity(0.38 + Double(min(0.45, voiceEngine.instantLevel * 0.55)))
                            : Color.clear,
                        lineWidth: 1.15
                    )
            )

            // Right Action Shell: 44×44 ✓ Save Orb <-> Stretching Native Liquid Glass "✓ Saved" Pillbar (Stays Inside Journal Page!)
            Button {
                if isRecordingVoice {
                    finalizeVoiceRecordingIfActive()
                } else {
                    explicitSaveButtonTapped()
                }
            } label: {
                ZStack {
                    // Expanded "✓ Saved" / "✓ Tersimpan" Native Liquid Glass Notification Interior
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14.8, weight: .semibold))
                            .foregroundStyle(t.accent)
                        Text(savedLabelText)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.horizontal, 13)
                    .opacity(isSavedPillExpanded ? 1.0 : 0.0)
                    .scaleEffect(isSavedPillExpanded ? 1.0 : 0.72, anchor: .trailing)
                    .blur(radius: isSavedPillExpanded ? 0.0 : 4.0)

                    // Collapsed 44×44 ✓ Checkmark Trigger Inside the Exact Same Stretching Liquid Glass Shell
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(
                            isRecordingVoice
                                ? accent
                                : ((canSave || isExisting) ? t.accent : t.secondaryInk.opacity(0.45))
                        )
                        .scaleEffect(isSavedPillExpanded ? 0.45 : 1.0)
                        .opacity(isSavedPillExpanded ? 0.0 : 1.0)
                        .blur(radius: isSavedPillExpanded ? 4.0 : 0.0)
                        .frame(width: toolbarHeight, height: toolbarHeight)
                }
                .frame(width: isSavedPillExpanded ? expandedSavedPillWidth : toolbarHeight, height: toolbarHeight)
                .clipShape(Capsule(style: .continuous))
                .contentShape(Capsule(style: .continuous))
                .modifier(QuranMatchedGlassCapsuleModifier(glassID: "journal-save-glass", namespace: journalAudioDockNS))
            }
            .quranLiquidPress(intensity: 1.18)
            .disabled(!isRecordingVoice && !canSave && !isExisting)
            .accessibilityLabel(isSavedPillExpanded ? savedLabelText : L.doneLabel(lang))
        }
        .frame(height: activeBarHeight)
        .animation(liquidMorphSpring, value: isToolsCollapsed)
        .animation(liquidMorphSpring, value: isRecordingVoice)
        .animation(liquidMorphSpring, value: isSavedPillExpanded)
        .animation(QuranLiquidSpring.islandMorph, value: isAnyKeyboardOpen)
    }

    private func compactEmbeddedQuoteBlock(
        blockID: UUID,
        quote: QuotedVerse,
        accent: Color,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let isExpanded = expandedQuoteBlockIDs.contains(blockID) || quote.isRange

        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Button {
                    QuranHaptics.light()
                    dismissAllKeyboards()
                    autoPersistSilentlyIfNeeded()
                    store.openSurah(quote.surahNumber, ayah: quote.ayahNumber, page: quote.page)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "quote.opening")
                            .font(.system(size: 9, weight: .bold))
                        Text("QS. \(quote.surahName) · \(quote.referenceBadge)")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 8.5, weight: .bold))
                            .opacity(0.8)
                    }
                    .foregroundStyle(accent)
                    .padding(.horizontal, 9.5)
                    .frame(height: 23)
                    .background(accent.opacity(isDarkResolved ? 0.20 : 0.12), in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        if expandedQuoteBlockIDs.contains(blockID) {
                            expandedQuoteBlockIDs.remove(blockID)
                        } else {
                            expandedQuoteBlockIDs.insert(blockID)
                        }
                    }
                } label: {
                    Image(systemName: expandedQuoteBlockIDs.contains(blockID) ? "chevron.up" : "chevron.down")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 22, height: 22)
                        .background(t.insetSurface.opacity(0.85), in: Circle())
                }
                .buttonStyle(.plain)

                Button {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.morph) {
                        removeBlock(id: blockID)
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 22, height: 22)
                        .background(t.insetSurface.opacity(0.85), in: Circle())
                }
                .buttonStyle(.plain)
            }

            QuranArabicText(
                text: quote.arabic,
                font: store.arabicFontChoice.swiftUIFont(size: 19),
                color: t.primaryInk,
                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 6),
                lineLimit: expandedQuoteBlockIDs.contains(blockID) ? nil : (isExpanded ? 5 : 2)
            )
            .padding(.horizontal, 11)
            .padding(.vertical, 8.5)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .background(
                Color.primary.opacity(isDarkResolved ? 0.055 : 0.032),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )

            Text("“\(quote.translation(for: lang))”")
                .font(.system(size: 12.5))
                .italic()
                .foregroundStyle(t.primaryInk.opacity(isDarkResolved ? 0.86 : 0.80))
                .lineLimit(expandedQuoteBlockIDs.contains(blockID) ? nil : (isExpanded ? 5 : 2))
                .lineSpacing(3.0)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 12)
        .background(
            LinearGradient(
                colors: [
                    accent.opacity(isDarkResolved ? 0.14 : 0.085),
                    t.insetSurface.opacity(isDarkResolved ? 0.45 : 0.35)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
    }

    private func explicitSaveButtonTapped() {
        finalizeVoiceRecordingIfActive()
        voiceEngine.stopPlayback()
        richCoordinator.flushActiveTextView { id, plain, rtf in
            updateTextBlock(id: id, plainText: plain, rtfBase64: rtf)
        }
        dismissAllKeyboards()
        var clean = draft
        clean.syncDerivedFields()
        guard clean.isMeaningful else { return }

        didSaveExplicitly = true
        // Save silently so no top-center feedback banner appears; instead morph the ✓ button natively into "✓ Saved"!
        store.saveJournalNote(clean, silent: true)
        lastPersistedSnapshot = clean
        QuranHaptics.success()

        inlineSavedResetTask?.cancel()
        let morphSpring = Animation.spring(response: 0.36, dampingFraction: 0.80, blendDuration: 0.06)
        withAnimation(morphSpring) {
            if showFormatBar { showFormatBar = false }
            if showStationeryPopover { showStationeryPopover = false }
            showInlineSavedPill = true
        }
        inlineSavedResetTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_850_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(morphSpring) {
                showInlineSavedPill = false
            }
        }
    }

    private func saveAndClose() {
        finalizeVoiceRecordingIfActive()
        voiceEngine.stopPlayback()
        richCoordinator.flushActiveTextView { id, plain, rtf in
            updateTextBlock(id: id, plainText: plain, rtfBase64: rtf)
        }
        dismissAllKeyboards()
        var clean = draft
        clean.syncDerivedFields()
        if clean.isMeaningful && hasUnsavedChanges {
            didSaveExplicitly = true
            store.saveJournalNote(clean, silent: true)
            lastPersistedSnapshot = clean
        }
        onCloseEditor()
    }
}

// MARK: - Zoomable Fullscreen Photo Viewer

private struct FullscreenPhotoPreview: View {
    @Environment(\.dismiss) private var dismiss
    let fileName: String
    let caption: String?

    @State private var scale: CGFloat = 1.0

    var body: some View {
        let img = JournalPhotoStorage.loadImage(named: fileName)

        ZStack {
            Color.black.ignoresSafeArea()

            if let img {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(scale)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onTapGesture(count: 2) {
                        withAnimation(QuranLiquidSpring.morph) {
                            scale = scale > 1.05 ? 1.0 : 2.0
                        }
                    }
                    .gesture(
                        MagnifyGesture()
                            .onChanged { val in
                                scale = min(4.0, max(1.0, val.magnification))
                            }
                            .onEnded { _ in
                                if scale < 1.05 {
                                    withAnimation(QuranLiquidSpring.morph) { scale = 1.0 }
                                }
                            }
                    )
            }

            VStack {
                HStack {
                    if let img {
                        Button {
                            QuranShareCardRenderer.presentSystemShare(items: [img])
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 38, height: 38)
                                .background(Color.white.opacity(0.18), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(Color.white.opacity(0.18), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)

                Spacer()

                if let cap = caption, !cap.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(cap)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.88))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.black.opacity(0.48), in: Capsule())
                        .padding(.bottom, 24)
                }
            }
        }
    }
}

// MARK: - Spacious, Effortless Native iOS 26 / 27 Multi-Verse Quote Picker Drawer

private struct VerseQuotePickerSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    let onPick: (QuotedVerse) -> Void

    @State private var query: String = ""
    @State private var selectedSurah: Int = 1
    @State private var startAyah: Int = 1
    @State private var endAyah: Int = 1
    @State private var isPickingSurah: Bool = false
    @FocusState private var isQueryFocused: Bool

    private var currentSurahObj: Surah? { repository.surah(selectedSurah) }

    private var parsedRef: (surah: Surah, start: Int, end: Int)? {
        let cleaned = query.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
            .replacingOccurrences(of: " ", with: ":")
            .replacingOccurrences(of: ".", with: ":")
        let parts = cleaned.split(separator: ":")
        guard parts.count == 2,
              let sNum = Int(parts[0]),
              let s = repository.surah(sNum) else { return nil }

        let ayahSpec = String(parts[1])
        if ayahSpec.contains("-") {
            let rangeParts = ayahSpec.split(separator: "-")
            guard rangeParts.count == 2,
                  let aStart = Int(rangeParts[0]),
                  let aEnd = Int(rangeParts[1]),
                  aStart >= 1, aStart <= s.ayahCount else { return nil }
            let clampedEnd = min(s.ayahCount, max(aStart, aEnd))
            return (s, aStart, clampedEnd)
        } else if let aNum = Int(ayahSpec), aNum >= 1, aNum <= s.ayahCount {
            return (s, aNum, aNum)
        }
        return nil
    }

    private var isSearchingSurahByText: Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && parsedRef == nil
    }

    private var showSurahBrowser: Bool {
        isPickingSurah || isSearchingSurahByText
    }

    private var filteredSurahs: [Surah] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty, parsedRef == nil else { return repository.surahs }
        return repository.surahs.filter {
            String($0.number) == q
                || $0.name.lowercased().contains(q)
                || $0.meaningEN.lowercased().contains(q)
                || $0.meaningID.lowercased().contains(q)
                || $0.arabicName.contains(q)
        }
    }

    private var quickSurahNumbers: [Int] {
        var nums: [Int] = []
        if let lr = store.lastRead {
            nums.append(lr.surahNumber)
        }
        for preset in [1, 2, 18, 36, 55, 67] where !nums.contains(preset) {
            nums.append(preset)
        }
        return Array(nums.prefix(6))
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let maxAyah = max(1, currentSurahObj?.ayahCount ?? 7)

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(title: L.pickVerseTitle(lang), onClose: { dismiss() })
        } content: {
            VStack(alignment: .leading, spacing: 10) {
                // 1. Unified Compact Surah Pill + Quick Reference / Search Bar in One Clean Row!
                HStack(spacing: 8) {
                    if let s = currentSurahObj {
                        Button {
                            QuranHaptics.selection()
                            isQueryFocused = false
                            withAnimation(QuranLiquidSpring.morph) {
                                if isSearchingSurahByText {
                                    query = ""
                                    isPickingSurah = false
                                } else {
                                    isPickingSurah.toggle()
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Text("\(s.number)")
                                    .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                                    .padding(.horizontal, 6.5)
                                    .frame(height: 21)
                                    .background(t.accent.opacity(0.14), in: Capsule())

                                Text(s.name)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)

                                Image(systemName: showSurahBrowser ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(t.secondaryInk)
                            }
                            .padding(.leading, 9)
                            .padding(.trailing, 11)
                            .frame(height: 38)
                            .quranGlassCapsule(interactive: true)
                        }
                        .buttonStyle(.plain)
                        .fixedSize(horizontal: true, vertical: false)
                    }

                    HStack(spacing: 7) {
                        QuranRoundedIcon(glyph: .searchLens, size: 13.5, strokeWidth: 1.85)
                            .foregroundStyle(isQueryFocused ? t.accent : t.secondaryInk)

                        TextField(
                            L.m(lang, en: "Surah or 2:255", id: "Surah atau 2:255", nl: "Soera of 2:255", fr: "Sourate ou 2:255", de: "Sure oder 2:255", zh: "章名或 2:255", ja: "章名または 2:255"),
                            text: $query
                        )
                        .font(.system(size: 13.5))
                        .foregroundStyle(t.primaryInk)
                        .focused($isQueryFocused)
                        .submitLabel(.done)
                        .onSubmit { isQueryFocused = false }
                        .onChange(of: query) { _, _ in
                            if let ref = parsedRef {
                                withAnimation(QuranLiquidSpring.morph) {
                                    selectedSurah = ref.surah.number
                                    startAyah = ref.start
                                    endAyah = ref.end
                                    isPickingSurah = false
                                }
                            }
                        }

                        if !query.isEmpty {
                            Button {
                                QuranHaptics.light()
                                withAnimation(QuranLiquidSpring.morph) { query = "" }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundStyle(t.secondaryInk.opacity(0.65))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .quranEditorialSurface(cornerRadius: 999)
                }

                // 2A. Compact Collapsible Surah Picker List
                if showSurahBrowser {
                    VStack(alignment: .leading, spacing: 8) {
                        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(quickSurahNumbers, id: \.self) { num in
                                        if let qs = repository.surah(num) {
                                            let active = (num == selectedSurah)
                                            Button {
                                                QuranHaptics.selection()
                                                withAnimation(QuranLiquidSpring.morph) {
                                                    selectedSurah = qs.number
                                                    startAyah = 1
                                                    endAyah = 1
                                                    isPickingSurah = false
                                                }
                                            } label: {
                                                Text(qs.name)
                                                    .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                                                    .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                                                    .padding(.horizontal, 10)
                                                    .frame(height: 27)
                                                    .background(active ? t.accent : t.insetSurface, in: Capsule())
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                            .scrollClipDisabled()
                        }

                        ScrollViewReader { proxy in
                            ScrollView(showsIndicators: false) {
                                LazyVStack(spacing: 3) {
                                    if filteredSurahs.isEmpty {
                                        Text(L.noResults(lang, query))
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(t.secondaryInk)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 24)
                                    } else {
                                        ForEach(filteredSurahs) { s in
                                            let selected = (s.number == selectedSurah)
                                            Button {
                                                QuranHaptics.selection()
                                                isQueryFocused = false
                                                withAnimation(QuranLiquidSpring.morph) {
                                                    selectedSurah = s.number
                                                    startAyah = 1
                                                    endAyah = 1
                                                    if isSearchingSurahByText { query = "" }
                                                    isPickingSurah = false
                                                }
                                            } label: {
                                                HStack(spacing: 10) {
                                                    Text("\(s.number)")
                                                        .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                                        .foregroundStyle(selected ? t.accent : t.secondaryInk)
                                                        .frame(width: 26, height: 26)
                                                        .background(
                                                            selected ? t.accent.opacity(0.16) : t.insetSurface,
                                                            in: Circle()
                                                        )

                                                    Text(s.name)
                                                        .font(.system(size: 13.5, weight: selected ? .semibold : .medium))
                                                        .foregroundStyle(t.primaryInk)

                                                    Text("· \(s.ayahCount)")
                                                        .font(.system(size: 11.5).monospacedDigit())
                                                        .foregroundStyle(t.secondaryInk)

                                                    Spacer()

                                                    Text(s.arabicName)
                                                        .font(store.arabicFontChoice.swiftUIFont(size: 17.5))
                                                        .foregroundStyle(selected ? t.accent : t.primaryInk.opacity(0.82))
                                                        .environment(\.layoutDirection, .rightToLeft)
                                                }
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 7)
                                                .background(
                                                    selected ? t.accent.opacity(0.10) : Color.clear,
                                                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                                                )
                                            }
                                            .buttonStyle(.plain)
                                            .id(s.number)
                                        }
                                    }
                                }
                                .padding(6)
                            }
                            .frame(height: 214)
                            .quranEditorialSurface(cornerRadius: 16)
                            .onAppear {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                    proxy.scrollTo(selectedSurah, anchor: .center)
                                }
                            }
                        }
                    }
                    .transition(QuranTransition.glassReveal)
                } else if let s = currentSurahObj {
                    // 2B. Compact Single-Row Verse Range Capsule + Live Preview + Insert Pill
                    let clampedEnd = min(maxAyah, max(startAyah, endAyah))
                    let previewQuote = QuotedVerse(surah: s, startAyah: startAyah, endAyah: clampedEnd)

                    VStack(alignment: .leading, spacing: 10) {
                        VStack(spacing: 8) {
                            HStack(spacing: 8) {
                                compactInlineVerseStepper(
                                    prefix: L.m(lang, en: "From", id: "Dari", nl: "Van", fr: "De", de: "Von", zh: "起", ja: "開始"),
                                    value: startAyah,
                                    canDec: startAyah > 1,
                                    canInc: startAyah < maxAyah,
                                    tokens: t,
                                    onDec: {
                                        QuranHaptics.selection()
                                        startAyah = max(1, startAyah - 1)
                                        if endAyah < startAyah { endAyah = startAyah }
                                    },
                                    onInc: {
                                        QuranHaptics.selection()
                                        startAyah = min(maxAyah, startAyah + 1)
                                        if endAyah < startAyah { endAyah = startAyah }
                                    }
                                )

                                Image(systemName: "arrow.right")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.6))

                                compactInlineVerseStepper(
                                    prefix: L.m(lang, en: "To", id: "Ke", nl: "Tot", fr: "À", de: "Bis", zh: "至", ja: "終了"),
                                    value: clampedEnd,
                                    canDec: clampedEnd > startAyah,
                                    canInc: clampedEnd < maxAyah,
                                    tokens: t,
                                    onDec: {
                                        QuranHaptics.selection()
                                        endAyah = max(startAyah, clampedEnd - 1)
                                    },
                                    onInc: {
                                        QuranHaptics.selection()
                                        endAyah = min(maxAyah, clampedEnd + 1)
                                    }
                                )
                            }

                            if maxAyah > 10 {
                                Slider(
                                    value: Binding(
                                        get: { Double(startAyah) },
                                        set: { newVal in
                                            let target = min(maxAyah, max(1, Int(newVal.rounded())))
                                            if target != startAyah {
                                                let preservedSpan = max(0, clampedEnd - startAyah)
                                                startAyah = target
                                                endAyah = min(maxAyah, target + preservedSpan)
                                            }
                                        }
                                    ),
                                    in: 1...Double(maxAyah),
                                    step: 1
                                )
                                .tint(t.accent)
                            }
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 9)
                        .quranEditorialSurface(cornerRadius: 16)

                        // Sleek Compact Live Verse Preview Card
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("QS. \(s.name) · \(previewQuote.referenceBadge)")
                                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                                Spacer()
                                Text("\(previewQuote.verseCount) \(previewQuote.isRange ? L.verses(lang) : L.verse(lang))")
                                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                            }

                            ScrollView(showsIndicators: false) {
                                VStack(alignment: .leading, spacing: 7) {
                                    QuranArabicText(
                                        text: previewQuote.arabic,
                                        font: store.arabicFontChoice.swiftUIFont(size: 19),
                                        color: t.primaryInk,
                                        lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 6),
                                        lineLimit: 3
                                    )

                                    Text(previewQuote.translation(for: lang))
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(t.secondaryInk)
                                        .lineSpacing(2.8)
                                        .lineLimit(3)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .frame(maxHeight: 112)
                        }
                        .padding(13)
                        .quranEditorialSurface(cornerRadius: 16)

                        QuranPrimaryPill(
                            title: "\(L.quoteVerseLabel(lang)) · \(previewQuote.referenceBadge)",
                            glyph: .checkMark
                        ) {
                            QuranHaptics.success()
                            onPick(previewQuote)
                            dismiss()
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .transition(QuranTransition.glassReveal)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 14)
            .animation(QuranLiquidSpring.morph, value: showSurahBrowser)
        }
        .onAppear {
            if let lr = store.lastRead {
                selectedSurah = lr.surahNumber
                startAyah = lr.ayahNumber
                endAyah = lr.ayahNumber
            }
        }
    }

    private func compactInlineVerseStepper(
        prefix: String,
        value: Int,
        canDec: Bool,
        canInc: Bool,
        tokens t: QuranThemeTokens,
        onDec: @escaping () -> Void,
        onInc: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 5) {
            Text(prefix)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)

            Spacer(minLength: 2)

            Button(action: onDec) {
                Image(systemName: "minus")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(canDec ? t.primaryInk : t.secondaryInk.opacity(0.30))
                    .frame(width: 25, height: 25)
                    .background(t.insetSurface, in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(!canDec)

            Text("\(value)")
                .font(.system(size: 14, weight: .bold).monospacedDigit())
                .foregroundStyle(t.primaryInk)
                .frame(minWidth: 24)
                .contentTransition(.numericText())

            Button(action: onInc) {
                Image(systemName: "plus")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(canInc ? t.primaryInk : t.secondaryInk.opacity(0.30))
                    .frame(width: 25, height: 25)
                    .background(t.insetSurface, in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(!canInc)
        }
        .padding(.leading, 9)
        .padding(.trailing, 6)
        .frame(height: 36)
        .frame(maxWidth: .infinity)
        .background(t.elevatedSurface, in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(t.hairline, lineWidth: 0.75)
        )
    }
}

private struct HighlightsSubpageView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let onBack: () -> Void
    let onEditHighlight: (QuranTextHighlight) -> Void
    let onOpenTafsir: (TafsirSheetTarget) -> Void

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var sortedHighlights: [QuranTextHighlight] {
        store.textHighlights.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
            return a.updatedAt > b.updatedAt
        }
    }

    private var sortedBookmarks: [QuranBookmark] {
        store.bookmarks
            .filter(\.isBookmarked)
            .sorted { a, b in
                if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
                return a.updatedAt > b.updatedAt
            }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let allHighlights = sortedHighlights
        let pinnedHighlights = allHighlights.filter(\.isPinned)
        let otherHighlights = allHighlights.filter { !$0.isPinned }
        let bookmarkedEntries = sortedBookmarks
        let isEmptyAll = allHighlights.isEmpty && bookmarkedEntries.isEmpty

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    if isEmptyAll {
                        VStack(spacing: 10) {
                            QuranRoundedBookmarkIcon(size: 26, filled: false, strokeWidth: 1.75)
                                .foregroundStyle(t.secondaryInk.opacity(0.62))
                            Text(L.emptyHighlights(lang))
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                            Text(
                                L.m(
                                    lang,
                                    en: "Hold and drag directly on Arabic or translation text in the reader to highlight phrases and add notes.",
                                    id: "Tahan dan seret langsung pada teks Arab atau terjemahan di halaman baca untuk menyorot kata dan menambahkan catatan.",
                                    nl: "Houd vast en sleep over Arabische of vertaalde tekst om zinnen te markeren en notities toe te voegen.",
                                    fr: "Maintenez et glissez sur le texte arabe ou la traduction pour surligner des passages et ajouter des notes.",
                                    de: "Halten und ziehen Sie über den arabischen Text oder die Übersetzung, um Stellen zu markieren und Notizen hinzuzufügen.",
                                    zh: "在阅读页长按并拖动阿文或译文即可高亮词句并添加批注。",
                                    ja: "読書画面でアラビア語または翻訳を長押し・ドラッグするとハイライトやメモを追加できます。"
                                )
                            )
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 48)
                        .quranEditorialSurface(cornerRadius: 18)
                    } else {
                        if !pinnedHighlights.isEmpty {
                            LazyVStack(spacing: 10) {
                                ForEach(pinnedHighlights) { h in
                                    highlightRow(h, tokens: t, lang: lang)
                                }
                            }
                        }

                        if !otherHighlights.isEmpty {
                            if !pinnedHighlights.isEmpty {
                                Text(L.filterAll(lang))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                    .padding(.leading, 2)
                                    .padding(.top, 4)
                            }

                            LazyVStack(spacing: 10) {
                                ForEach(otherHighlights) { h in
                                    highlightRow(h, tokens: t, lang: lang)
                                }
                            }
                        }

                        if !bookmarkedEntries.isEmpty {
                            if !allHighlights.isEmpty {
                                Text(L.bookmarkedSectionLabel(lang))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                    .padding(.leading, 2)
                                    .padding(.top, 4)
                            }

                            LazyVStack(spacing: 10) {
                                ForEach(bookmarkedEntries) { bm in
                                    bookmarkRow(bm, tokens: t, lang: lang)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .quranSmartBottomClearance(hasNavbar: false)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .ignoresSafeArea(.container, edges: .bottom)
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            // Floating Native iOS 26 / 27 Liquid Glass Header (Back Orb + Title Pill)
            highlightsGlassContainer {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.light()
                        onBack()
                    } label: {
                        QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.m(lang, en: "Back", id: "Kembali", nl: "Terug", fr: "Retour", de: "Zurück", zh: "返回", ja: "戻る"))

                    HStack(spacing: 7) {
                        QuranRoundedBookmarkIcon(size: 14.5, filled: false, strokeWidth: 1.75)
                            .foregroundStyle(t.primaryInk)
                        Text(L.filterAll(lang))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                    }
                    .padding(.horizontal, 15)
                    .frame(height: 40)
                    .quranGlassCapsule(interactive: false)

                    Spacer()
                }
            }
            .quranSubpageFloatingHeaderAnchor()
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    @ViewBuilder
    private func highlightsGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    @ViewBuilder
    private func highlightRow(_ h: QuranTextHighlight, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        if let s = repository.surah(h.surahNumber),
           let a = repository.ayah(surah: h.surahNumber, ayah: h.ayahNumber) {
            QuranSwipeActionRow(
                cornerRadius: 18,
                leadingAction: QuranSwipeActionSpec(
                    title: h.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang),
                    systemIcon: h.isPinned ? "star.slash.fill" : "star.fill",
                    tint: t.accent,
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinTextHighlight(id: h.id)
                        }
                    }
                ),
                trailingAction: QuranSwipeActionSpec(
                    title: L.deleteLabel(lang),
                    systemIcon: "trash.fill",
                    tint: Color(red: 0.86, green: 0.27, blue: 0.25),
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeTextHighlight(id: h.id)
                        }
                    }
                )
            ) {
                TextHighlightRowCard(
                    surah: s,
                    ayah: a,
                    highlight: h,
                    language: lang,
                    isDark: isDarkResolved,
                    onOpen: {
                        QuranHaptics.light()
                        store.openSurah(s.number, ayah: a.number, page: a.page)
                    },
                    onEdit: {
                        QuranHaptics.selection()
                        onEditHighlight(h)
                    },
                    onOpenTafsir: {
                        QuranHaptics.selection()
                        onOpenTafsir(TafsirSheetTarget(surah: s, initialAyahNumber: a.number))
                    },
                    onTogglePin: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinTextHighlight(id: h.id)
                        }
                    },
                    onDelete: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeTextHighlight(id: h.id)
                        }
                    }
                )
            }
        }
    }

    @ViewBuilder
    private func bookmarkRow(_ bm: QuranBookmark, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        if let s = repository.surah(bm.surahNumber),
           let a = repository.ayah(surah: bm.surahNumber, ayah: bm.ayahNumber) {
            QuranSwipeActionRow(
                cornerRadius: 18,
                leadingAction: QuranSwipeActionSpec(
                    title: bm.isPinned ? L.unpinLabel(lang) : L.pinLabel(lang),
                    systemIcon: bm.isPinned ? "star.slash.fill" : "star.fill",
                    tint: t.accent,
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinBookmark(id: bm.id)
                        }
                    }
                ),
                trailingAction: QuranSwipeActionSpec(
                    title: L.deleteLabel(lang),
                    systemIcon: "trash.fill",
                    tint: Color(red: 0.86, green: 0.27, blue: 0.25),
                    action: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.removeBookmark(id: bm.id)
                        }
                    }
                ),
                onTap: {
                    QuranHaptics.light()
                    store.openSurah(s.number, ayah: a.number, page: a.page)
                }
            ) {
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
                    onOpenTafsir: {
                        QuranHaptics.selection()
                        onOpenTafsir(TafsirSheetTarget(surah: s, initialAyahNumber: a.number))
                    },
                    onTogglePin: {
                        withAnimation(QuranLiquidSpring.viscous) {
                            store.togglePinBookmark(id: bm.id)
                        }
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

private struct TextHighlightRowCard: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme

    let surah: Surah
    let ayah: Ayah
    let highlight: QuranTextHighlight
    let language: AppLanguage
    let isDark: Bool
    let onOpen: () -> Void
    let onEdit: () -> Void
    let onOpenTafsir: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void

    private func inlineHighlightedPassage(
        primaryInk: Color,
        wash: Color
    ) -> AttributedString {
        let fullVerse = highlight.layer.isArabic ? ayah.arabic : ayah.translation(for: language)
        let trimmedSel = highlight.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)

        // Multi-verse highlight span: highlight strictly the selected text characters inline (zero card/box fill!)
        if highlight.endAyahNumber > highlight.ayahNumber && !trimmedSel.isEmpty {
            var attr = AttributedString(trimmedSel)
            attr.foregroundColor = primaryInk
            attr.backgroundColor = wash
            return attr
        }

        let nsFull = fullVerse as NSString
        var highlightNSRange: NSRange? = nil
        if highlight.endUTF16Offset > highlight.startUTF16Offset,
           highlight.startUTF16Offset >= 0,
           highlight.endUTF16Offset <= nsFull.length {
            highlightNSRange = NSRange(
                location: highlight.startUTF16Offset,
                length: highlight.endUTF16Offset - highlight.startUTF16Offset
            )
        } else if !trimmedSel.isEmpty {
            let found = nsFull.range(of: trimmedSel)
            if found.location != NSNotFound {
                highlightNSRange = found
            }
        }

        var attr = AttributedString(fullVerse)
        attr.foregroundColor = primaryInk.opacity(0.84)
        if let nsR = highlightNSRange,
           let strR = Range(nsR, in: fullVerse),
           let sIdx = AttributedString.Index(strR.lowerBound, within: attr),
           let eIdx = AttributedString.Index(strR.upperBound, within: attr) {
            attr[sIdx..<eIdx].foregroundColor = primaryInk
            attr[sIdx..<eIdx].backgroundColor = wash
        } else {
            attr.foregroundColor = primaryInk
            attr.backgroundColor = wash
        }
        return attr
    }

    var body: some View {
        let t = theme.tokens
        let swatch = highlight.color.swatchColor
        let wash = highlight.color.washColor(isDark: isDark)

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 7) {
                    if highlight.isPinned {
                        QuranSymmetricalPinIcon(size: 11, filled: true)
                            .foregroundStyle(t.accent)
                    }
                    Circle()
                        .fill(swatch)
                        .frame(width: 7.5, height: 7.5)

                    Text("\(surah.name) · \(highlight.referenceBadge)")
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)

                    Text("· \(highlight.layer.badgeTitle(for: language))")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk)

                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture(perform: onOpen)

                Button(action: onEdit) {
                    QuranRoundedIcon(glyph: .notePen, size: 13, weight: .medium)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 30, height: 30)
                        .background(t.insetSurface, in: Circle())
                }
                .quranLiquidPress(intensity: 1.05)
            }

            // Strictly Inline Character-Level Highlight ONLY — Zero Colored Box / Zero Full-Card Wash!
            VStack(alignment: .leading, spacing: 9) {
                if highlight.layer.isArabic {
                    Text(inlineHighlightedPassage(primaryInk: t.primaryInk, wash: wash))
                        .font(store.arabicFontChoice.swiftUIFont(size: 22))
                        .lineSpacing(store.arabicFontChoice.lineSpacingAdjustment(for: 10))
                        .multilineTextAlignment(.leading)
                        .environment(\.layoutDirection, .rightToLeft)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                } else {
                    Text(inlineHighlightedPassage(primaryInk: t.primaryInk, wash: wash))
                        .font(.system(size: 14))
                        .lineSpacing(4.2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if highlight.hasNote {
                    Divider().overlay(t.hairline.opacity(0.75))

                    Text(highlight.note)
                        .font(.system(size: 13))
                        .foregroundStyle(t.primaryInk.opacity(0.90))
                        .lineSpacing(3.2)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onOpen)
        }
        .padding(14)
        .quranEditorialSurface(cornerRadius: 18)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contextMenu {
            Button(action: onTogglePin) {
                Label(highlight.isPinned ? L.unpinLabel(language) : L.pinLabel(language), systemImage: highlight.isPinned ? "star.slash" : "star")
            }
            Button(action: onEdit) {
                Label(L.m(language, en: "Edit Note", id: "Edit Catatan", nl: "Notitie bewerken", fr: "Modifier la note", de: "Notiz bearbeiten", zh: "编辑批注", ja: "メモを編集"), systemImage: "pencil.line")
            }
            Button(action: onOpen) {
                Label(L.openVerse(language), systemImage: "book")
            }
            Button(action: onOpenTafsir) {
                Label(L.tafsirTitle(language), systemImage: "text.book.closed")
            }
            Button(role: .destructive, action: onDelete) {
                Label(L.deleteLabel(language), systemImage: "trash")
            }
        }
    }
}

private struct HighlightQuickEditSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss

    let highlight: QuranTextHighlight
    @State private var selectedColor: VerseHighlightColor = .amber
    @State private var noteDraft: String = ""
    @State private var didSeed: Bool = false
    @FocusState private var isFocused: Bool

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var passageText: String {
        let trimmed = highlight.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if let a = repository.ayah(surah: highlight.surahNumber, ayah: highlight.ayahNumber) {
            return highlight.layer.isArabic ? a.arabic : a.translation(for: store.language)
        }
        return ""
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let surahName = repository.surah(highlight.surahNumber)?.name ?? "Surah \(highlight.surahNumber)"
        let paletteColors: [VerseHighlightColor] = [.amber, .sage, .sky, .rose, .lavender]

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: "\(surahName) · \(highlight.referenceBadge)",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                // Strictly Inline Highlighted Passage Preview (Zero Colored Box!)
                Group {
                    let inlineAttr: AttributedString = {
                        var a = AttributedString(passageText)
                        a.foregroundColor = t.primaryInk
                        a.backgroundColor = selectedColor.washColor(isDark: isDarkResolved)
                        return a
                    }()
                    if highlight.layer.isArabic {
                        Text(inlineAttr)
                            .font(store.arabicFontChoice.swiftUIFont(size: 22))
                            .lineSpacing(store.arabicFontChoice.lineSpacingAdjustment(for: 10))
                            .multilineTextAlignment(.leading)
                            .environment(\.layoutDirection, .rightToLeft)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    } else {
                        Text(inlineAttr)
                            .font(.system(size: 14))
                            .lineSpacing(4.2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .quranEditorialSurface(cornerRadius: 13)
                .animation(QuranLiquidSpring.morph, value: selectedColor)

                // Color Swatches + Delete
                HStack(spacing: 8) {
                    Text(highlight.layer.badgeTitle(for: lang))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(selectedColor.swatchColor)
                        .padding(.horizontal, 10)
                        .frame(height: 26)
                        .background(selectedColor.swatchColor.opacity(0.14), in: Capsule())

                    Spacer(minLength: 4)

                    ForEach(paletteColors) { color in
                        let selected = (selectedColor == color)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) { selectedColor = color }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(color.swatchColor)
                                    .frame(width: 24, height: 24)
                                if selected {
                                    Circle()
                                        .strokeBorder(t.primaryInk.opacity(0.85), lineWidth: 1.8)
                                        .frame(width: 30, height: 30)
                                }
                            }
                            .frame(width: 30, height: 30)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        store.removeTextHighlight(id: highlight.id)
                        dismiss()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(red: 0.86, green: 0.27, blue: 0.25))
                            .frame(width: 32, height: 32)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                // Matched 42pt Liquid Glass Note Pillbar + 42×42 Checkmark Orb
                HStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "pencil.line")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(selectedColor.swatchColor)

                        TextField(
                            L.m(lang, en: "Add a note to highlight", id: "Tambah catatan sorotan", nl: "Voeg een notitie toe aan markering", fr: "Ajouter une note au surlignage", de: "Notiz zur Markierung hinzufügen", zh: "为高亮添加笔记", ja: "ハイライトにメモを追加"),
                            text: $noteDraft
                        )
                        .font(.system(size: 14))
                        .foregroundStyle(t.primaryInk)
                        .focused($isFocused)
                        .submitLabel(.done)
                        .onSubmit(saveAndClose)
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                    .quranGlassCapsule(interactive: true)

                    Button(action: saveAndClose) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(t.accent)
                            .frame(width: 42, height: 42)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 14)
        }
        .onAppear {
            guard !didSeed else { return }
            didSeed = true
            selectedColor = highlight.color == .none ? .amber : highlight.color
            noteDraft = highlight.note
        }
    }

    private func saveAndClose() {
        isFocused = false
        quranDismissKeyboard()
        store.updateTextHighlight(id: highlight.id, color: selectedColor, note: noteDraft)
        dismiss()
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
    let onOpenTafsir: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let t = theme.tokens
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                if bookmark.isPinned {
                    QuranSymmetricalPinIcon(size: 11, filled: true)
                        .foregroundStyle(t.accent)
                }
                QuranRoundedIcon(glyph: .bookmarkFilled, size: 12)
                    .foregroundStyle(t.accent)
                Text("\(surah.name) · \(surah.number):\(ayah.number)")
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Text("· \(L.pageShort(language)) \(ayah.page)")
                    .font(.system(size: 11.5).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
                Spacer()
            }

            QuranArabicText(
                text: ayah.arabic,
                font: store.arabicFontChoice.swiftUIFont(size: 22),
                color: t.primaryInk,
                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 10),
                lineLimit: 2
            )

            Text(ayah.translation(for: language))
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(15)
        .quranEditorialSurface(cornerRadius: 18)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contextMenu {
            Button(action: onTogglePin) {
                Label(bookmark.isPinned ? L.unpinLabel(language) : L.pinLabel(language), systemImage: bookmark.isPinned ? "star.slash" : "star")
            }
            Button(action: onOpen) {
                Label(L.openVerse(language), systemImage: "book")
            }
            Button(action: onOpenTafsir) {
                Label(L.tafsirTitle(language), systemImage: "text.book.closed")
            }
            Button(role: .destructive, action: onDelete) {
                Label(L.deleteLabel(language), systemImage: "trash")
            }
        }
    }
}

private struct NotesSearchGlassMorphOrbModifier: ViewModifier {
    let glassID: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID(glassID, in: namespace)
                .glassEffectTransition(.matchedGeometry)
        } else {
            content
                .quranGlassOrb(interactive: true)
                .matchedGeometryEffect(id: glassID, in: namespace)
        }
        #else
        content
            .quranGlassOrb(interactive: true)
            .matchedGeometryEffect(id: glassID, in: namespace)
        #endif
    }
}

private struct NotesSearchGlassMorphCapsuleModifier: ViewModifier {
    let glassID: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID(glassID, in: namespace)
                .glassEffectTransition(.matchedGeometry)
        } else {
            content
                .quranGlassCapsule(interactive: true)
                .matchedGeometryEffect(id: glassID, in: namespace)
        }
        #else
        content
            .quranGlassCapsule(interactive: true)
            .matchedGeometryEffect(id: glassID, in: namespace)
        #endif
    }
}

// MARK: - Mathematical Pitch-Snapped Layout & Stationery Paper Canvas (100% Baseline-to-Line Precision!)

private struct JournalPitchSnapStack: Layout {
    let pitch: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = max(100, proposal.width ?? 340)
        var totalH: CGFloat = 0
        for sub in subviews {
            let sz = sub.sizeThatFits(ProposedViewSize(width: width, height: nil))
            let snapped = max(pitch, ceil(sz.height / pitch) * pitch)
            totalH += snapped
        }
        return CGSize(width: width, height: totalH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let width = bounds.width
        var cursorY = bounds.minY
        for sub in subviews {
            let sz = sub.sizeThatFits(ProposedViewSize(width: width, height: nil))
            let snapped = max(pitch, ceil(sz.height / pitch) * pitch)
            // Center non-text cards vertically inside their quantized slot; exact-multiple text blocks have padY == 0!
            let padY = max(0, (snapped - sz.height) * 0.5)
            sub.place(
                at: CGPoint(x: bounds.minX, y: cursorY + padY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: width, height: nil)
            )
            cursorY += snapped
        }
    }
}

private struct JournalStationeryBackdrop: View {
    let style: JournalPaperStyle
    let pitch: CGFloat
    let firstRuleY: CGFloat
    let marginX: CGFloat
    let gridOriginX: CGFloat
    let accent: Color
    let isDark: Bool
    let tokens: QuranThemeTokens

    var body: some View {
        Canvas { ctx, size in
            let majorRuleTint = tokens.primaryInk.opacity(isDark ? 0.145 : 0.105)
            let minorRuleTint = tokens.primaryInk.opacity(isDark ? 0.078 : 0.058)
            let dotTint = tokens.primaryInk.opacity(isDark ? 0.25 : 0.185)

            switch style {
            case .plain:
                break

            case .lined:
                var rulePath = Path()
                var y = firstRuleY
                while y <= size.height {
                    rulePath.move(to: CGPoint(x: 0, y: y))
                    rulePath.addLine(to: CGPoint(x: size.width, y: y))
                    y += pitch
                }
                ctx.stroke(rulePath, with: .color(majorRuleTint), lineWidth: 0.75)

                // Classic Twin Atelier Stationery Left Margin Rules
                var marginPrimary = Path()
                marginPrimary.move(to: CGPoint(x: marginX, y: 0))
                marginPrimary.addLine(to: CGPoint(x: marginX, y: size.height))
                ctx.stroke(marginPrimary, with: .color(accent.opacity(isDark ? 0.28 : 0.22)), lineWidth: 0.85)

                var marginSecondary = Path()
                marginSecondary.move(to: CGPoint(x: marginX + 2.4, y: 0))
                marginSecondary.addLine(to: CGPoint(x: marginX + 2.4, y: size.height))
                ctx.stroke(marginSecondary, with: .color(accent.opacity(isDark ? 0.14 : 0.10)), lineWidth: 0.55)

            case .grid:
                // Refined Two-Weight Architectural Graph Grid (14pt sub-grid + 28pt baseline major grid)
                let subPitch = pitch * 0.5
                var minorPath = Path()
                var majorPath = Path()

                var rowIdx = 0
                var y = firstRuleY - subPitch
                while y < 0 { y += subPitch }
                while y <= size.height {
                    let isBaseline = abs((y - firstRuleY).remainder(dividingBy: pitch)) < 1.0
                    if isBaseline {
                        majorPath.move(to: CGPoint(x: 0, y: y))
                        majorPath.addLine(to: CGPoint(x: size.width, y: y))
                    } else {
                        minorPath.move(to: CGPoint(x: 0, y: y))
                        minorPath.addLine(to: CGPoint(x: size.width, y: y))
                    }
                    y += subPitch
                    rowIdx += 1
                }

                var startX = gridOriginX
                while startX - subPitch >= 0 { startX -= subPitch }
                var x = startX
                while x <= size.width {
                    let isMajorCol = abs((x - gridOriginX).remainder(dividingBy: pitch)) < 1.0
                    if isMajorCol {
                        majorPath.move(to: CGPoint(x: x, y: 0))
                        majorPath.addLine(to: CGPoint(x: x, y: size.height))
                    } else {
                        minorPath.move(to: CGPoint(x: x, y: 0))
                        minorPath.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    x += subPitch
                }

                ctx.stroke(minorPath, with: .color(minorRuleTint), lineWidth: 0.48)
                ctx.stroke(majorPath, with: .color(majorRuleTint), lineWidth: 0.72)

            case .dotted:
                // Fine Rhodia / Leuchtturm1917 14pt Half-Pitch Micro-Dot Matrix Aligned to 28pt Baselines
                let dotPitch = pitch * 0.5
                var majorDots = Path()
                var minorDots = Path()
                let rMajor: CGFloat = 1.10
                let rMinor: CGFloat = 0.78

                var startX = gridOriginX
                while startX - dotPitch >= 10 { startX -= dotPitch }
                var startY = firstRuleY
                while startY - dotPitch >= 8 { startY -= dotPitch }

                var y = startY
                while y <= size.height {
                    let isBaselineY = abs((y - firstRuleY).remainder(dividingBy: pitch)) < 1.0
                    var x = startX
                    while x <= size.width - 10 {
                        let isMajorX = abs((x - gridOriginX).remainder(dividingBy: pitch)) < 1.0
                        if isBaselineY && isMajorX {
                            majorDots.addEllipse(in: CGRect(x: x - rMajor, y: y - rMajor, width: rMajor * 2, height: rMajor * 2))
                        } else {
                            minorDots.addEllipse(in: CGRect(x: x - rMinor, y: y - rMinor, width: rMinor * 2, height: rMinor * 2))
                        }
                        x += dotPitch
                    }
                    y += dotPitch
                }
                ctx.fill(minorDots, with: .color(dotTint.opacity(0.62)))
                ctx.fill(majorDots, with: .color(dotTint))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct JournalCardPaperMotif: View {
    let style: JournalPaperStyle
    var accent: Color = .accentColor
    let isDark: Bool
    let ink: Color

    var body: some View {
        Canvas { ctx, size in
            let step: CGFloat = 18
            let strokeTint = ink.opacity(isDark ? 0.085 : 0.062)
            let subTint = ink.opacity(isDark ? 0.042 : 0.032)
            let dotTint = ink.opacity(isDark ? 0.16 : 0.125)

            switch style {
            case .plain:
                break
            case .lined:
                var p = Path()
                var y: CGFloat = 22
                while y < size.height {
                    p.move(to: CGPoint(x: 0, y: y))
                    p.addLine(to: CGPoint(x: size.width, y: y))
                    y += step
                }
                ctx.stroke(p, with: .color(strokeTint), lineWidth: 0.65)

                var margin = Path()
                margin.move(to: CGPoint(x: 11, y: 0))
                margin.addLine(to: CGPoint(x: 11, y: size.height))
                ctx.stroke(margin, with: .color(accent.opacity(isDark ? 0.22 : 0.16)), lineWidth: 0.65)

            case .grid:
                var major = Path()
                var minor = Path()
                let half = step * 0.5
                var idxY = 0
                var y: CGFloat = half
                while y < size.height {
                    if idxY % 2 == 1 {
                        major.move(to: CGPoint(x: 0, y: y))
                        major.addLine(to: CGPoint(x: size.width, y: y))
                    } else {
                        minor.move(to: CGPoint(x: 0, y: y))
                        minor.addLine(to: CGPoint(x: size.width, y: y))
                    }
                    y += half
                    idxY += 1
                }
                var idxX = 0
                var x: CGFloat = half
                while x < size.width {
                    if idxX % 2 == 1 {
                        major.move(to: CGPoint(x: x, y: 0))
                        major.addLine(to: CGPoint(x: x, y: size.height))
                    } else {
                        minor.move(to: CGPoint(x: x, y: 0))
                        minor.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    x += half
                    idxX += 1
                }
                ctx.stroke(minor, with: .color(subTint), lineWidth: 0.45)
                ctx.stroke(major, with: .color(strokeTint), lineWidth: 0.60)

            case .dotted:
                var p = Path()
                let r: CGFloat = 0.85
                let dotStep: CGFloat = 12
                var y: CGFloat = dotStep
                while y < size.height - 4 {
                    var x: CGFloat = dotStep
                    while x < size.width - 4 {
                        p.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                        x += dotStep
                    }
                    y += dotStep
                }
                ctx.fill(p, with: .color(dotTint))
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Native iOS 26 / 27 Liquid Glass Daily Mood Bubbles (Selected Mood Morphs Beside Today Bubble!)

private struct JournalHeaderMorphGlassModifier: ViewModifier {
    let glassID: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular, in: .capsule)
                .glassEffectID(glassID, in: namespace)
        } else {
            content.quranGlassCapsule(interactive: false)
        }
        #else
        content.quranGlassCapsule(interactive: false)
        #endif
    }
}

private struct MoodChipLiquidGlassModifier: ViewModifier {
    var prominentTint: Color? = nil

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if let prominentTint {
                content
                    .glassEffect(.regular.tint(prominentTint).interactive(), in: .capsule)
            } else {
                content
                    .glassEffect(.regular.interactive(), in: .capsule)
            }
        } else {
            content.quranGlassCapsule(prominentTint: prominentTint, interactive: true)
        }
        #else
        content.quranGlassCapsule(prominentTint: prominentTint, interactive: true)
        #endif
    }
}

private struct MoodTimelineOrbLiquidGlassModifier: ViewModifier {
    var prominentTint: Color? = nil

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if let prominentTint {
                content
                    .glassEffect(.regular.tint(prominentTint), in: .circle)
            } else {
                content
                    .glassEffect(.regular, in: .circle)
            }
        } else {
            content.quranGlassOrb(interactive: false)
        }
        #else
        content.quranGlassOrb(interactive: false)
        #endif
    }
}

/// Seamless, Unbroken Vertical Timeline Rail Spanning Full Cell Height (Directly Intersecting Left Edge of Date Pillbar!)
private struct JournalContinuousTimelineCellRail: View {
    let isFirstCell: Bool
    let isLastCell: Bool
    let hasDateHeader: Bool
    let pillTopY: CGFloat
    let pillBottomY: CGFloat
    let noteDotY: CGFloat
    let isActiveNode: Bool
    let isFirstOfDay: Bool
    let dotColor: Color
    let solidRailColor: Color
    let surfaceColor: Color
    let isVisible: Bool

    static func resolvedSolidRailColor(accent: Color, canvas: Color, isDark: Bool) -> Color {
        let style: UIUserInterfaceStyle = isDark ? .dark : .light
        let traits = UITraitCollection(userInterfaceStyle: style)
        let uiAccent = UIColor(accent).resolvedColor(with: traits)
        let uiCanvas = UIColor(canvas).resolvedColor(with: traits)
        var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 1
        var cr: CGFloat = 0, cg: CGFloat = 0, cb: CGFloat = 0, ca: CGFloat = 1
        uiAccent.getRed(&ar, green: &ag, blue: &ab, alpha: &aa)
        uiCanvas.getRed(&cr, green: &cg, blue: &cb, alpha: &ca)
        let mix: CGFloat = isDark ? 0.42 : 0.34
        return Color(
            red: Double(cr + (ar - cr) * mix),
            green: Double(cg + (ag - cg) * mix),
            blue: Double(cb + (ab - cb) * mix)
        )
    }

    var body: some View {
        let first = isFirstCell
        let last = isLastCell
        let showHeader = hasDateHeader
        let pTop = pillTopY
        let pBot = pillBottomY
        let dY = noteDotY
        let active = isActiveNode
        let dayStart = isFirstOfDay
        let nodeTint = dotColor
        let railTint = solidRailColor
        let surf = surfaceColor

        Canvas { ctx, size in
            guard size.height > 2 else { return }
            let railX: CGFloat = 11.0
            let endY: CGFloat = last ? dY : (size.height + 1.2)

            if showHeader {
                // Upper incoming segment from previous day cell directly into the top of the flush-left date pillbar
                if !first && pTop > 0 {
                    var upperRail = Path()
                    upperRail.move(to: CGPoint(x: railX, y: -1.2))
                    upperRail.addLine(to: CGPoint(x: railX, y: pTop + 1.5))
                    ctx.stroke(
                        upperRail,
                        with: .color(railTint),
                        style: StrokeStyle(lineWidth: 1.35, lineCap: .round)
                    )
                }
                // Lower segment emerging directly from the bottom-left of the date pillbar down through note nodes
                let lowerStart = pBot - 1.0
                if endY > lowerStart {
                    var lowerRail = Path()
                    lowerRail.move(to: CGPoint(x: railX, y: lowerStart))
                    lowerRail.addLine(to: CGPoint(x: railX, y: endY))
                    ctx.stroke(
                        lowerRail,
                        with: .color(railTint),
                        style: StrokeStyle(lineWidth: 1.35, lineCap: .round)
                    )
                }
            } else {
                let startY: CGFloat = first ? dY : -1.2
                if endY > startY {
                    var rail = Path()
                    rail.move(to: CGPoint(x: railX, y: startY))
                    rail.addLine(to: CGPoint(x: railX, y: endY))
                    ctx.stroke(
                        rail,
                        with: .color(railTint),
                        style: StrokeStyle(lineWidth: 1.35, lineCap: .round)
                    )
                }
            }

            // Note Card Node Dot (opaque backing cleanly masks the rail behind hollow rings!)
            let dotR: CGFloat = active ? 3.6 : 2.95
            let haloR: CGFloat = dotR + 1.4
            ctx.fill(
                Path(ellipseIn: CGRect(x: railX - haloR, y: dY - haloR, width: haloR * 2, height: haloR * 2)),
                with: .color(surf)
            )
            let dotRect = CGRect(x: railX - dotR, y: dY - dotR, width: dotR * 2, height: dotR * 2)
            if active || dayStart {
                ctx.fill(Path(ellipseIn: dotRect), with: .color(nodeTint))
            } else {
                ctx.stroke(Path(ellipseIn: dotRect), with: .color(nodeTint), lineWidth: 1.3)
            }
        }
        .frame(width: 24)
        .frame(maxHeight: .infinity)
        .opacity(isVisible ? 1.0 : 0.0)
        .scaleEffect(x: isVisible ? 1.0 : 0.65, y: 1.0, anchor: .leading)
        .allowsHitTesting(false)
    }
}

// MARK: - Continuous Multi-Anchor Mood Spectrum (Center = 0.0 Neutral, Free-Sliding -1.0 ... +1.0, Rich Pekat Depth)

private struct ContinuousMoodSpectrumSample {
    let zenith: Color
    let mid: Color
    let glow: Color
    let accent: Color
    let intensity: Double
}

private enum ContinuousMoodSpectrum {
    private struct RGBStop {
        let pos: Double
        let zr: Double, zg: Double, zb: Double
        let mr: Double, mg: Double, mb: Double
        let gr: Double, gg: Double, gb: Double
        let ar: Double, ag: Double, ab: Double
    }

    private static let darkStops: [RGBStop] = [
        // -1.0: Deep Pekat Midnight Dusk Indigo-Plum
        RGBStop(pos: -1.0, zr: 0.12, zg: 0.13, zb: 0.38, mr: 0.24, mg: 0.17, mb: 0.46, gr: 0.46, gg: 0.32, gb: 0.68, ar: 0.68, ag: 0.56, ab: 0.94),
        // -0.5: Deep Pekat Rain-Washed Fjord Cobalt & Slate
        RGBStop(pos: -0.5, zr: 0.09, zg: 0.23, zb: 0.44, mr: 0.16, mg: 0.35, mb: 0.58, gr: 0.32, gg: 0.56, gb: 0.80, ar: 0.54, ag: 0.76, ab: 0.96),
        //  0.0: Center Equilibrium
        RGBStop(pos:  0.0, zr: 0.10, zg: 0.26, zb: 0.34, mr: 0.16, mg: 0.38, mb: 0.46, gr: 0.30, gg: 0.60, gb: 0.68, ar: 0.54, ag: 0.76, ab: 0.82),
        // +0.5: Deep Pekat Sanctuary Emerald-Teal & Celadon
        RGBStop(pos:  0.5, zr: 0.06, zg: 0.34, zb: 0.27, mr: 0.12, mg: 0.50, mb: 0.40, gr: 0.24, gg: 0.76, gb: 0.60, ar: 0.38, ag: 0.86, ab: 0.68),
        // +1.0: Luminous Rose-Coral & Warm Champagne Peony Radiance (Harmonizes cleanly on Dark Dusk, Mist & Paper without muddy brown!)
        RGBStop(pos:  1.0, zr: 0.36, zg: 0.17, zb: 0.28, mr: 0.62, mg: 0.33, mb: 0.46, gr: 0.94, gg: 0.58, gb: 0.66, ar: 0.96, ag: 0.66, ab: 0.72)
    ]

    private static let lightStops: [RGBStop] = [
        // -1.0: Rich Pekat Dusk Indigo-Slate & Soft Amethyst Mist
        RGBStop(pos: -1.0, zr: 0.34, zg: 0.38, zb: 0.66, mr: 0.50, mg: 0.44, mb: 0.68, gr: 0.64, gg: 0.54, gb: 0.78, ar: 0.38, ag: 0.36, ab: 0.68),
        // -0.5: Rich Pekat Fjord Blue-Slate & Overcast Mist
        RGBStop(pos: -0.5, zr: 0.34, zg: 0.52, zb: 0.74, mr: 0.50, mg: 0.66, mb: 0.84, gr: 0.66, gg: 0.80, gb: 0.92, ar: 0.26, ag: 0.48, ab: 0.72),
        //  0.0: Center Equilibrium
        RGBStop(pos:  0.0, zr: 0.34, zg: 0.56, zb: 0.66, mr: 0.48, mg: 0.70, mb: 0.76, gr: 0.64, gg: 0.82, gb: 0.84, ar: 0.26, ag: 0.52, ab: 0.60),
        // +0.5: Rich Pekat Botanical Emerald-Seafoam
        RGBStop(pos:  0.5, zr: 0.22, zg: 0.60, zb: 0.50, mr: 0.40, mg: 0.75, mb: 0.64, gr: 0.64, gg: 0.88, gb: 0.76, ar: 0.16, ag: 0.56, ab: 0.45),
        // +1.0: Luminous Rose-Peony & Warm Petal Blush
        RGBStop(pos:  1.0, zr: 0.84, zg: 0.48, zb: 0.58, mr: 0.92, mg: 0.58, mb: 0.66, gr: 0.98, gg: 0.74, gb: 0.78, ar: 0.80, ag: 0.36, ab: 0.48)
    ]

    static func sample(valence rawValence: Double, isDark: Bool) -> ContinuousMoodSpectrumSample {
        let v = min(1.0, max(-1.0, rawValence))
        let stops = isDark ? darkStops : lightStops
        var lower = stops[0]
        var upper = stops[stops.count - 1]
        for i in 0..<(stops.count - 1) {
            if v >= stops[i].pos && v <= stops[i + 1].pos {
                lower = stops[i]
                upper = stops[i + 1]
                break
            }
        }
        let span = max(0.0001, upper.pos - lower.pos)
        let rawT = min(1.0, max(0.0, (v - lower.pos) / span))
        // Smooth Hermite interpolation so hue transitions have zero piecewise corners
        let t = rawT * rawT * (3.0 - 2.0 * rawT)
        func lerp(_ a: Double, _ b: Double) -> Double { a + (b - a) * t }

        let mag = abs(v)
        let pekatIntensity = mag < 0.015 ? 0.0 : min(1.0, pow(mag, 0.64))

        return ContinuousMoodSpectrumSample(
            zenith: Color(red: lerp(lower.zr, upper.zr), green: lerp(lower.zg, upper.zg), blue: lerp(lower.zb, upper.zb)),
            mid: Color(red: lerp(lower.mr, upper.mr), green: lerp(lower.mg, upper.mg), blue: lerp(lower.mb, upper.mb)),
            glow: Color(red: lerp(lower.gr, upper.gr), green: lerp(lower.gg, upper.gg), blue: lerp(lower.gb, upper.gb)),
            accent: Color(red: lerp(lower.ar, upper.ar), green: lerp(lower.ag, upper.ag), blue: lerp(lower.ab, upper.ab)),
            intensity: pekatIntensity
        )
    }
}

// MARK: - Ultra-Detailed Macro 3D Rosebud-to-Peony Cascade Botanical Flower Sculpture

private struct MoodBloomLayerPalette {
    let throatShadow: Color
    let deepRoot: Color
    let midSilk: Color
    let tipLight: Color
    let backUnderside: Color
    let filamentGold: Color
    let antherPollen: Color
    let pistilCrown: Color

    static func sample(valence: Double, isDark: Bool) -> MoodBloomLayerPalette {
        let v = min(1.0, max(-1.0, valence))
        struct Stop {
            let pos: Double
            let throat: (Double, Double, Double)
            let root: (Double, Double, Double)
            let mid: (Double, Double, Double)
            let tip: (Double, Double, Double)
            let back: (Double, Double, Double)
            let fil: (Double, Double, Double)
            let pol: (Double, Double, Double)
        }
        let stops: [Stop] = [
            // -1.0: Moonlit Indigo-Violet Peony Rosebud
            Stop(pos: -1.0,
                 throat: (0.08, 0.10, 0.36),
                 root:   (0.18, 0.22, 0.60),
                 mid:    (0.36, 0.44, 0.88),
                 tip:    (0.76, 0.83, 1.00),
                 back:   (0.26, 0.33, 0.74),
                 fil:    (0.55, 0.64, 0.96),
                 pol:    (0.88, 0.92, 1.00)),
            // -0.45: Misty Morning Blue-Camellia
            Stop(pos: -0.45,
                 throat: (0.08, 0.22, 0.46),
                 root:   (0.15, 0.37, 0.70),
                 mid:    (0.30, 0.60, 0.90),
                 tip:    (0.79, 0.91, 1.00),
                 back:   (0.22, 0.48, 0.80),
                 fil:    (0.66, 0.84, 0.98),
                 pol:    (0.93, 0.97, 1.00)),
            // 0.0: Serene Porcelain Water-Camellia (Dewy Silver-Mist -> Pure Pearl Ivory + Warm-Champagne Heart)
            Stop(pos: 0.0,
                 throat: isDark ? (0.19, 0.26, 0.37) : (0.26, 0.34, 0.46),
                 root:   isDark ? (0.32, 0.41, 0.54) : (0.40, 0.49, 0.62),
                 mid:    isDark ? (0.56, 0.66, 0.79) : (0.63, 0.72, 0.83),
                 tip:    (0.95, 0.98, 1.00),
                 back:   (0.48, 0.58, 0.71),
                 fil:    (0.88, 0.85, 0.70),
                 pol:    (0.99, 0.96, 0.84)),
            // +0.42: Dewy Jade-Celadon Lotus Blossom with Golden Silk Stamens
            Stop(pos: +0.42,
                 throat: (0.03, 0.28, 0.26),
                 root:   (0.06, 0.47, 0.42),
                 mid:    (0.19, 0.75, 0.65),
                 tip:    (0.80, 0.97, 0.90),
                 back:   (0.12, 0.60, 0.53),
                 fil:    (0.95, 0.79, 0.28),
                 pol:    (1.00, 0.95, 0.72)),
            // +0.76: Sunlit Honey-Apricot Garden Rose / Peony
            Stop(pos: +0.76,
                 throat: (0.48, 0.16, 0.03),
                 root:   (0.78, 0.33, 0.07),
                 mid:    (0.99, 0.63, 0.20),
                 tip:    (1.00, 0.91, 0.64),
                 back:   (0.90, 0.48, 0.14),
                 fil:    (0.98, 0.76, 0.18),
                 pol:    (1.00, 0.96, 0.76)),
            // +1.0: Lush Blush-Coral & Ivory Imperial Peony / Sakura-Camellia in Full Sunlit Bloom
            Stop(pos: +1.0,
                 throat: (0.46, 0.07, 0.17),
                 root:   (0.76, 0.16, 0.29),
                 mid:    (0.98, 0.45, 0.47),
                 tip:    (1.00, 0.88, 0.83),
                 back:   (0.88, 0.29, 0.38),
                 fil:    (0.98, 0.74, 0.18),
                 pol:    (1.00, 0.95, 0.74))
        ]

        var lo = stops[0]
        var hi = stops[stops.count - 1]
        for i in 0..<(stops.count - 1) {
            if v >= stops[i].pos && v <= stops[i + 1].pos {
                lo = stops[i]
                hi = stops[i + 1]
                break
            }
        }
        let span = max(0.0001, hi.pos - lo.pos)
        let rawT = min(1.0, max(0.0, (v - lo.pos) / span))
        let f = rawT * rawT * (3.0 - 2.0 * rawT)
        func mix(_ a: (Double, Double, Double), _ b: (Double, Double, Double)) -> Color {
            Color(
                red: a.0 + (b.0 - a.0) * f,
                green: a.1 + (b.1 - a.1) * f,
                blue: a.2 + (b.2 - a.2) * f
            )
        }
        return MoodBloomLayerPalette(
            throatShadow: mix(lo.throat, hi.throat),
            deepRoot: mix(lo.root, hi.root),
            midSilk: mix(lo.mid, hi.mid),
            tipLight: mix(lo.tip, hi.tip),
            backUnderside: mix(lo.back, hi.back),
            filamentGold: mix(lo.fil, hi.fil),
            antherPollen: mix(lo.pol, hi.pol),
            pistilCrown: mix(lo.pol, hi.tip)
        )
    }
}

/// True 120Hz `Animatable` 3D Macro Botanical Blossom (`3 × 5 = 15` Sculpted Heart-Cleft Petals + `16` Curved Golden-Silk Stamen Filaments + `3`-Carpel Pistil):
/// - At `-1.0`: Plump, tightly-cupped 3D spiral rosebud (rolled petal lips wrapped across the dome, concealing the inner stamens)
/// - At ` 0.0`: Serene, dewy porcelain water-camellia resting gracefully half-unfurled with fanned gossamer silk veins
/// - At `+1.0`: Lush 4-stage wave-unfurled imperial peony/sakura blossom with true cyclic pinwheel shingling, inter-petal contact shadows, velvet nectar throat, and curved golden-silk stamens tipped with bilobed pollen pearls
private struct MoodLayeredStateOfMindBloom: View, Animatable {
    var valence: Double
    var size: CGFloat
    var isDark: Bool = false
    var withDieCutStickerRim: Bool = false

    var animatableData: Double {
        get { valence }
        set { valence = newValue }
    }

    private struct SculptedPetalGeometry {
        let path: Path
        let curledLipPath: Path?
        let rightCastShadowPath: Path
        let basePt: CGPoint
        let tipPt: CGPoint
        let veinPaths: [Path]
    }

    private static func buildSculptedPetal(
        center: CGPoint,
        angle: CGFloat,
        rOpenBase: CGFloat,
        rFullTip: CGFloat,
        fullHalfWidth: CGFloat,
        openness: CGFloat,
        cleftDepth: CGFloat,
        spiralCurl: CGFloat,
        includeVeins: Bool
    ) -> SculptedPetalGeometry {
        let op = min(1.0, max(0.0, openness))
        // When closed in a rosebud (op=0), rBase overlaps across the center dome (-0.13 * rFullTip) so cupped petals wrap snugly with zero pinhole
        let rBase = (-0.13 * rFullTip) * (1.0 - op) + rOpenBase * op
        let radialProj = 0.70 + 0.30 * sin(op * .pi * 0.5)
        let rTip = rFullTip * radialProj
        let halfW = fullHalfWidth * (1.06 - 0.06 * op)
        let len = max(0.5, rTip - rBase)
        let curl = spiralCurl * pow(1.0 - op, 1.32)

        func pt(_ u: CGFloat, _ vFrac: CGFloat) -> CGPoint {
            let ly = rBase + len * vFrac
            let lx = u * halfW
            let a = angle + curl * (vFrac * vFrac)
            let ca = cos(a)
            let sa = sin(a)
            return CGPoint(
                x: center.x + ly * ca - lx * sa,
                y: center.y + ly * sa + lx * ca
            )
        }

        let pBase = pt(0.0, 0.0)
        let lBellyC1 = pt(-0.60, 0.22)
        let lBellyC2 = pt(-1.04, 0.58)
        let lCrest   = pt(-0.56, 0.94)

        let effectiveCleft = cleftDepth * (0.18 + 0.82 * op)
        let pCrownNotch = pt(0.0, 1.0 - effectiveCleft)
        let lCrownC1 = pt(-0.36, 1.032)
        let lCrownC2 = pt(-0.14, 1.008 - effectiveCleft * 0.4)

        let rCrownC1 = pt(0.14, 1.008 - effectiveCleft * 0.4)
        let rCrownC2 = pt(0.36, 1.032)
        let rCrest   = pt(0.56, 0.94)

        let rBellyC1 = pt(1.04, 0.58)
        let rBellyC2 = pt(0.60, 0.22)

        var path = Path()
        path.move(to: pBase)
        path.addCurve(to: lCrest, control1: lBellyC1, control2: lBellyC2)
        path.addCurve(to: pCrownNotch, control1: lCrownC1, control2: lCrownC2)
        path.addCurve(to: rCrest, control1: rCrownC1, control2: rCrownC2)
        path.addCurve(to: pBase, control1: rBellyC1, control2: rBellyC2)
        path.closeSubpath()

        var shadowPath = Path()
        let sShift: CGFloat = 0.125
        shadowPath.move(to: pt(0.05, 0.05))
        shadowPath.addCurve(
            to: pt(0.55 + sShift, 0.89),
            control1: pt(0.65 + sShift, 0.24),
            control2: pt(1.06 + sShift, 0.58)
        )
        shadowPath.addCurve(
            to: pt(0.05, 0.05),
            control1: pt(0.90, 0.54),
            control2: pt(0.50, 0.20)
        )
        shadowPath.closeSubpath()

        var lipPath: Path? = nil
        let cupAmount = max(0.0, 1.0 - op * 1.25)
        if cupAmount > 0.05 {
            let lipThickness = 0.11 + 0.13 * cupAmount
            var lp = Path()
            lp.move(to: lCrest)
            lp.addCurve(to: pCrownNotch, control1: lCrownC1, control2: lCrownC2)
            lp.addCurve(to: rCrest, control1: rCrownC1, control2: rCrownC2)
            lp.addCurve(
                to: pt(0.0, 1.0 - effectiveCleft - lipThickness),
                control1: pt(0.32, 0.99 - lipThickness * 0.8),
                control2: pt(0.12, 0.98 - effectiveCleft - lipThickness)
            )
            lp.addCurve(
                to: lCrest,
                control1: pt(-0.12, 0.98 - effectiveCleft - lipThickness),
                control2: pt(-0.32, 0.99 - lipThickness * 0.8)
            )
            lp.closeSubpath()
            lipPath = lp
        }

        var veins: [Path] = []
        if includeVeins {
            let lanes: [CGFloat] = [-0.56, -0.28, 0.0, 0.28, 0.56]
            for lane in lanes {
                let reach: CGFloat = (1.0 - abs(lane) * 0.22) * 0.86
                var vp = Path()
                vp.move(to: pt(lane * 0.10, 0.14))
                vp.addCurve(
                    to: pt(lane * 0.82, reach),
                    control1: pt(lane * 0.34, 0.38),
                    control2: pt(lane * 0.72, 0.65)
                )
                veins.append(vp)
            }
        }

        return SculptedPetalGeometry(
            path: path,
            curledLipPath: lipPath,
            rightCastShadowPath: shadowPath,
            basePt: pBase,
            tipPt: pCrownNotch,
            veinPaths: veins
        )
    }

    var body: some View {
        let v = min(1.0, max(-1.0, valence))
        let t = CGFloat((v + 1.0) * 0.5)
        let pal = MoodBloomLayerPalette.sample(valence: v, isDark: isDark)

        Canvas { ctx, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let center = CGPoint(x: w * 0.5, y: h * 0.5)
            let stickerPad: CGFloat = withDieCutStickerRim ? max(1.95, size * 0.072) : 0
            let maxR = (min(w, h) * 0.488) - stickerPad
            let showMacroDetail = size >= 24

            let nPetals = 5
            let stepA = (.pi * 2.0) / CGFloat(nPetals)

            let angleJitters: [CGFloat]   = [-0.026, 0.022, -0.018, 0.025, -0.012]
            let tipJitters: [CGFloat]     = [1.00, 0.976, 1.014, 0.984, 1.008]
            let staggerOffsets: [CGFloat] = [0.00, 0.042, 0.020, 0.052, 0.028]

            // 4-Stage Wave-Cascade Unfurling Choreography (-1.0 -> 0.0 -> +1.0)
            let w1GlobalOpen = min(1.0, max(0.0, pow(t, 0.74)))
            let w2GlobalOpen = min(1.0, max(0.0, (t - 0.06) / 0.84))
            let w3GlobalOpen = min(1.0, max(0.0, (t - 0.24) / 0.76))
            let stamenOpen   = min(1.0, max(0.0, (t - 0.34) / 0.66))

            let baseSpin = (-0.36 + 0.68 * t) - (.pi * 0.5)

            let w1Petals: [SculptedPetalGeometry] = (0..<nPetals).map { k in
                let localOpen = min(1.0, max(0.0, (w1GlobalOpen * 1.05) - staggerOffsets[k] * (1.0 - w1GlobalOpen)))
                let a = baseSpin + CGFloat(k) * stepA + angleJitters[k] * (0.35 + 0.65 * localOpen)
                return Self.buildSculptedPetal(
                    center: center,
                    angle: a,
                    rOpenBase: maxR * 0.055,
                    rFullTip: maxR * 0.99 * tipJitters[k],
                    fullHalfWidth: maxR * 0.53,
                    openness: localOpen,
                    cleftDepth: 0.052,
                    spiralCurl: 0.62,
                    includeVeins: showMacroDetail
                )
            }

            let w2Phase = stepA * (0.22 + 0.28 * w2GlobalOpen)
            let w2Petals: [SculptedPetalGeometry] = (0..<nPetals).map { k in
                let localOpen = min(1.0, max(0.0, (w2GlobalOpen * 1.05) - staggerOffsets[(k + 2) % nPetals] * 0.8))
                let a = baseSpin + w2Phase + CGFloat(k) * stepA - angleJitters[(k + 1) % nPetals] * 0.7
                return Self.buildSculptedPetal(
                    center: center,
                    angle: a,
                    rOpenBase: maxR * 0.032,
                    rFullTip: maxR * 0.84 * tipJitters[(k + 2) % nPetals],
                    fullHalfWidth: maxR * 0.45,
                    openness: localOpen,
                    cleftDepth: 0.060,
                    spiralCurl: 0.56,
                    includeVeins: showMacroDetail
                )
            }

            let w3Phase = stepA * (0.04 - 0.04 * w3GlobalOpen)
            let w3Petals: [SculptedPetalGeometry] = (0..<nPetals).map { k in
                let localOpen = min(1.0, max(0.0, (w3GlobalOpen * 1.05) - staggerOffsets[(k + 3) % nPetals] * 0.7))
                let a = baseSpin + w3Phase + CGFloat(k) * stepA + angleJitters[(k + 3) % nPetals] * 0.6
                return Self.buildSculptedPetal(
                    center: center,
                    angle: a,
                    rOpenBase: maxR * 0.020,
                    rFullTip: maxR * 0.62 * tipJitters[(k + 1) % nPetals],
                    fullHalfWidth: maxR * 0.345,
                    openness: localOpen,
                    cleftDepth: 0.065,
                    spiralCurl: 0.46,
                    includeVeins: showMacroDetail && size >= 34
                )
            }

            if withDieCutStickerRim {
                let rimStroke = stickerPad * 2.0
                var unionPath = Path()
                for p in w1Petals { unionPath.addPath(p.path) }
                if w2GlobalOpen > 0.06 {
                    for p in w2Petals { unionPath.addPath(p.path) }
                }
                let rimColor = isDark ? Color.white.opacity(0.95) : Color.white
                ctx.stroke(
                    unionPath,
                    with: .color(rimColor),
                    style: StrokeStyle(lineWidth: rimStroke, lineCap: .round, lineJoin: .round)
                )
                ctx.fill(unionPath, with: .color(rimColor))
            }

            func renderSinglePetal(
                in targetCtx: inout GraphicsContext,
                petal: SculptedPetalGeometry,
                neighborReceivingShadowPath: Path,
                openness: CGFloat,
                alphaScale: Double,
                castShadowAlpha: Double,
                veinAlpha: Double,
                rimAlpha: Double
            ) {
                // Physical contact cast shadow clipped strictly onto the receiving neighbor petal beneath (zero shadow in empty air!)
                if castShadowAlpha > 0.01 {
                    targetCtx.drawLayer { shCtx in
                        shCtx.clip(to: neighborReceivingShadowPath)
                        shCtx.fill(
                            petal.rightCastShadowPath,
                            with: .color(pal.throatShadow.opacity(castShadowAlpha * alphaScale))
                        )
                    }
                }

                let budVelvet = Double(1.0 - openness)
                targetCtx.fill(
                    petal.path,
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: pal.throatShadow.opacity(0.96 * alphaScale), location: 0.00),
                            .init(color: pal.deepRoot.opacity(0.95 * alphaScale), location: 0.22 + 0.08 * budVelvet),
                            .init(color: pal.midSilk.opacity((0.92 + 0.05 * budVelvet) * alphaScale), location: 0.58),
                            .init(color: pal.tipLight.opacity((0.96 - 0.06 * budVelvet) * alphaScale), location: 1.00)
                        ]),
                        startPoint: petal.basePt,
                        endPoint: petal.tipPt
                    )
                )

                // Clip fanned gossamer veins & 3D rolled outer petal lip strictly inside petal contour
                if (!petal.veinPaths.isEmpty && veinAlpha > 0.01) || petal.curledLipPath != nil {
                    targetCtx.drawLayer { innerCtx in
                        innerCtx.clip(to: petal.path)

                        if !petal.veinPaths.isEmpty && veinAlpha > 0.01 {
                            let veinLW = max(0.38, size * 0.0135)
                            for (vIdx, vp) in petal.veinPaths.enumerated() {
                                let centerBoost = (vIdx == 2) ? 1.25 : 0.85
                                innerCtx.stroke(
                                    vp,
                                    with: .linearGradient(
                                        Gradient(stops: [
                                            .init(color: pal.deepRoot.opacity(0.18 * veinAlpha * alphaScale), location: 0.0),
                                            .init(color: Color.white.opacity(0.30 * centerBoost * veinAlpha * alphaScale), location: 0.52),
                                            .init(color: Color.white.opacity(0.0), location: 1.0)
                                        ]),
                                        startPoint: petal.basePt,
                                        endPoint: petal.tipPt
                                    ),
                                    style: StrokeStyle(lineWidth: veinLW, lineCap: .round)
                                )
                            }
                        }

                        if let lip = petal.curledLipPath {
                            let cupStrength = Double(max(0.0, 1.0 - openness * 1.25))
                            innerCtx.fill(
                                lip,
                                with: .linearGradient(
                                    Gradient(colors: [
                                        pal.backUnderside.opacity(0.42 * cupStrength * alphaScale),
                                        pal.tipLight.opacity(0.88 * cupStrength * alphaScale)
                                    ]),
                                    startPoint: petal.basePt,
                                    endPoint: petal.tipPt
                                )
                            )
                        }
                    }
                }

                targetCtx.stroke(
                    petal.path,
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: pal.throatShadow.opacity(0.22 * alphaScale), location: 0.0),
                            .init(color: Color.white.opacity(rimAlpha * 0.55 * alphaScale), location: 0.45),
                            .init(color: Color.white.opacity(rimAlpha * alphaScale), location: 1.0)
                        ]),
                        startPoint: petal.basePt,
                        endPoint: petal.tipPt
                    ),
                    lineWidth: max(0.38, size * 0.0155)
                )
            }

            func drawPinwheelWhorl(
                petals: [SculptedPetalGeometry],
                firstAngle: CGFloat,
                openness: CGFloat,
                alphaScale: Double,
                castShadowAlpha: Double,
                veinAlpha: Double,
                rimAlpha: Double
            ) {
                guard alphaScale > 0.01 else { return }
                var whorlSilhouette = Path()
                for p in petals { whorlSilhouette.addPath(p.path) }

                for k in 0..<nPetals {
                    renderSinglePetal(
                        in: &ctx,
                        petal: petals[k],
                        neighborReceivingShadowPath: whorlSilhouette,
                        openness: openness,
                        alphaScale: alphaScale,
                        castShadowAlpha: castShadowAlpha,
                        veinAlpha: veinAlpha,
                        rimAlpha: rimAlpha
                    )
                }
                // Cyclic Pinwheel Wrap-Around: tuck petal 0's left edge under petal 4 while overlapping petal 0's right edge over petal 1!
                ctx.drawLayer { wrapCtx in
                    let dirX = cos(firstAngle)
                    let dirY = sin(firstAngle)
                    let perpX = -dirY
                    let perpY = dirX
                    let big = maxR * 2.2
                    var halfPlane = Path()
                    halfPlane.move(to: center)
                    halfPlane.addLine(to: CGPoint(x: center.x + dirX * big, y: center.y + dirY * big))
                    halfPlane.addLine(to: CGPoint(x: center.x + dirX * big + perpX * big, y: center.y + dirY * big + perpY * big))
                    halfPlane.addLine(to: CGPoint(x: center.x + perpX * big, y: center.y + perpY * big))
                    halfPlane.closeSubpath()
                    wrapCtx.clip(to: halfPlane)
                    renderSinglePetal(
                        in: &wrapCtx,
                        petal: petals[0],
                        neighborReceivingShadowPath: whorlSilhouette,
                        openness: openness,
                        alphaScale: alphaScale,
                        castShadowAlpha: castShadowAlpha,
                        veinAlpha: veinAlpha,
                        rimAlpha: rimAlpha
                    )
                }
            }

            // 1. Outermost Whorl 1
            drawPinwheelWhorl(
                petals: w1Petals,
                firstAngle: baseSpin + angleJitters[0],
                openness: w1GlobalOpen,
                alphaScale: 1.0,
                castShadowAlpha: 0.23,
                veinAlpha: 0.90,
                rimAlpha: 0.54
            )

            // Velvet Bowl Ambient-Occlusion Shadow Between Whorl 1 & Whorl 2
            let ao1R = maxR * (0.36 + 0.40 * w2GlobalOpen)
            ctx.fill(
                Path(ellipseIn: CGRect(x: center.x - ao1R, y: center.y - ao1R, width: ao1R * 2, height: ao1R * 2)),
                with: .radialGradient(
                    Gradient(colors: [
                        pal.throatShadow.opacity(0.46),
                        pal.deepRoot.opacity(0.18),
                        Color.clear
                    ]),
                    center: center,
                    startRadius: 0,
                    endRadius: ao1R
                )
            )

            // 2. Middle Interleaved Whorl 2
            let w2Alpha = Double(min(1.0, 0.55 + w2GlobalOpen * 0.45))
            drawPinwheelWhorl(
                petals: w2Petals,
                firstAngle: baseSpin + w2Phase - angleJitters[1] * 0.7,
                openness: w2GlobalOpen,
                alphaScale: w2Alpha,
                castShadowAlpha: 0.21,
                veinAlpha: 0.95,
                rimAlpha: 0.62
            )

            // 3. Inner Ruffled Heart Whorl 3
            if w3GlobalOpen > 0.01 {
                let ao2R = maxR * (0.20 + 0.30 * w3GlobalOpen)
                let w3Alpha = Double(min(1.0, w3GlobalOpen * 1.18))
                ctx.fill(
                    Path(ellipseIn: CGRect(x: center.x - ao2R, y: center.y - ao2R, width: ao2R * 2, height: ao2R * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            pal.throatShadow.opacity(0.44 * w3Alpha),
                            Color.clear
                        ]),
                        center: center,
                        startRadius: 0,
                        endRadius: ao2R
                    )
                )

                drawPinwheelWhorl(
                    petals: w3Petals,
                    firstAngle: baseSpin + w3Phase + angleJitters[3] * 0.6,
                    openness: w3GlobalOpen,
                    alphaScale: w3Alpha,
                    castShadowAlpha: 0.19,
                    veinAlpha: 0.95,
                    rimAlpha: 0.68
                )
            } else {
                let budSwirlR = maxR * 0.26
                ctx.fill(
                    Path(ellipseIn: CGRect(x: center.x - budSwirlR, y: center.y - budSwirlR, width: budSwirlR * 2, height: budSwirlR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            pal.throatShadow.opacity(0.52),
                            pal.deepRoot.opacity(0.24),
                            Color.clear
                        ]),
                        center: center,
                        startRadius: 0,
                        endRadius: budSwirlR
                    )
                )
            }

            // 4. Deep Velvet Nectar Cup + Radiant Crown of 16 Curved Golden-Silk Stamen Filaments & Sculpted 3-Carpel Pistil
            let heartReveal = min(1.0, max(0.0, (t - 0.14) / 0.50))
            if heartReveal > 0.01 {
                let hAlpha = Double(heartReveal)
                let cupR = maxR * (0.10 + 0.16 * stamenOpen)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: center.x - cupR, y: center.y - cupR, width: cupR * 2, height: cupR * 2)),
                    with: .radialGradient(
                        Gradient(stops: [
                            .init(color: pal.throatShadow.opacity(0.70 * hAlpha), location: 0.0),
                            .init(color: pal.deepRoot.opacity(0.40 * hAlpha), location: 0.55),
                            .init(color: Color.clear, location: 1.0)
                        ]),
                        center: center,
                        startRadius: 0,
                        endRadius: cupR
                    )
                )

                let heartGlowR = maxR * (0.08 + 0.17 * stamenOpen)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: center.x - heartGlowR, y: center.y - heartGlowR, width: heartGlowR * 2, height: heartGlowR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            pal.antherPollen.opacity(0.86 * hAlpha),
                            pal.filamentGold.opacity(0.48 * hAlpha),
                            Color.clear
                        ]),
                        center: center,
                        startRadius: 0,
                        endRadius: heartGlowR
                    )
                )

                if stamenOpen > 0.03 {
                    let stAlpha = Double(min(1.0, stamenOpen * 1.18))
                    let filamentCount = size >= 28 ? 16 : 10
                    let filamentLW = max(0.42, size * 0.015)

                    for i in 0..<filamentCount {
                        let isOuterRing = (i % 2 == 0)
                        let baseAng = baseSpin * 0.45 + (CGFloat(i) / CGFloat(filamentCount)) * (.pi * 2.0)
                        let reachFrac: CGFloat = isOuterRing ? (0.10 + 0.175 * stamenOpen) : (0.07 + 0.125 * stamenOpen)
                        let rEnd = maxR * reachFrac
                        let rStart = maxR * 0.032
                        let curveBend: CGFloat = (isOuterRing ? 0.16 : -0.14) * stamenOpen

                        let p0 = CGPoint(x: center.x + rStart * cos(baseAng), y: center.y + rStart * sin(baseAng))
                        let pCtrl = CGPoint(
                            x: center.x + (rEnd * 0.58) * cos(baseAng + curveBend),
                            y: center.y + (rEnd * 0.58) * sin(baseAng + curveBend)
                        )
                        let pTip = CGPoint(
                            x: center.x + rEnd * cos(baseAng + curveBend * 0.65),
                            y: center.y + rEnd * sin(baseAng + curveBend * 0.65)
                        )

                        if size >= 22 {
                            var filPath = Path()
                            filPath.move(to: p0)
                            filPath.addQuadCurve(to: pTip, control: pCtrl)
                            ctx.stroke(
                                filPath,
                                with: .linearGradient(
                                    Gradient(colors: [
                                        pal.throatShadow.opacity(0.45 * stAlpha),
                                        pal.filamentGold.opacity(0.95 * stAlpha),
                                        pal.antherPollen.opacity(stAlpha)
                                    ]),
                                    startPoint: p0,
                                    endPoint: pTip
                                ),
                                style: StrokeStyle(lineWidth: filamentLW, lineCap: .round)
                            )
                        }

                        let antherW = max(0.85, maxR * (isOuterRing ? 0.044 : 0.036))
                        let antherH = antherW * 0.74
                        ctx.drawLayer { aCtx in
                            aCtx.translateBy(x: pTip.x, y: pTip.y)
                            aCtx.rotate(by: .radians(Double(baseAng + .pi * 0.5)))
                            let aRect = CGRect(x: -antherW, y: -antherH, width: antherW * 2, height: antherH * 2)
                            aCtx.fill(Path(ellipseIn: aRect), with: .color(pal.filamentGold.opacity(0.92 * stAlpha)))
                            let hiRect = CGRect(x: -antherW * 0.72, y: -antherH * 0.72, width: antherW * 1.44, height: antherH * 1.2)
                            aCtx.fill(Path(ellipseIn: hiRect), with: .color(pal.antherPollen.opacity(stAlpha)))
                        }
                    }
                }

                let pistilR = max(0.8, maxR * (0.038 + 0.028 * stamenOpen))
                for c in 0..<3 {
                    let ca = baseSpin + CGFloat(c) * (.pi * 2.0 / 3.0)
                    let cxOff = center.x + pistilR * 0.52 * cos(ca)
                    let cyOff = center.y + pistilR * 0.52 * sin(ca)
                    let lobeR = pistilR * 0.68
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: cxOff - lobeR, y: cyOff - lobeR, width: lobeR * 2, height: lobeR * 2)),
                        with: .radialGradient(
                            Gradient(colors: [
                                Color.white.opacity(0.95 * hAlpha),
                                pal.pistilCrown.opacity(0.92 * hAlpha),
                                pal.filamentGold.opacity(0.85 * hAlpha)
                            ]),
                            center: CGPoint(x: cxOff - lobeR * 0.2, y: cyOff - lobeR * 0.2),
                            startRadius: 0,
                            endRadius: lobeR * 1.3
                        )
                    )
                }
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

/// High-precision 120Hz animatable progress driver so both Liquid Glass capsules in `DailyMoodLiquidGlassBar`
/// morph continuously as persistent single-shell views (zero `if / else` subtree swaps, zero frame jumps, authentic kenyal overshoot).
private struct DailyMoodMorphProgressDriver<Content: View>: View, Animatable {
    var progress: CGFloat
    private let content: (CGFloat) -> Content

    init(progress: CGFloat, @ViewBuilder content: @escaping (CGFloat) -> Content) {
        self.progress = progress
        self.content = content
    }

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        content(progress)
    }
}

private struct DailyMoodLiquidGlassBar: View {
    @EnvironmentObject private var store: QuranStore
    let tokens: QuranThemeTokens
    let lang: AppLanguage
    let isDark: Bool
    @Binding var liveValenceScrub: Double?
    var onOpenMoodTracker: () -> Void = {}

    @State private var isDraggingMood: Bool = false
    @State private var dragVelocityStretch: CGFloat = 0
    @State private var edgeRubberOffset: CGFloat = 0
    @State private var pillReleaseBounce: CGFloat = 0
    @State private var lastThumbTapTimestamp: TimeInterval = 0
    @State private var lastHapticMicroBucket: Int? = nil
    @State private var lastHapticStageIndex: Int? = nil

    // Touch routing guards across persistent morphing shells
    @State private var didBeginLeftTouch: Bool = false
    @State private var leftGestureStartedCollapsed: Bool = false
    @State private var isPressingCollapsedLeftOrb: Bool = false

    // Right-Side Kenyal Slide-to-Open Mood Tracker Pillbar State
    @State private var isTrackerSlideExpanded: Bool = false
    @State private var trackerSlideDragX: CGFloat = 0
    @State private var isDraggingTrackerSlide: Bool = false
    @State private var didUnlockTrackerSlide: Bool = false
    @State private var trackerVelocityStretch: CGFloat = 0
    @State private var trackerEdgeRubberOffset: CGFloat = 0
    @State private var trackerCompletionBounce: CGFloat = 0
    @State private var trackerLastHapticNotch: Int = 0
    @State private var trackerShimmerPhase: CGFloat = -0.85
    @State private var trackerIdleCollapseTask: Task<Void, Never>? = nil
    @State private var didBeginRightTouch: Bool = false
    @State private var rightGestureStartedCollapsed: Bool = false
    @State private var isPressingCollapsedRightOrb: Bool = false

    private var kenyalGrabSpring: Animation {
        .interpolatingSpring(mass: 0.34, stiffness: 325, damping: 10.2)
    }

    private var kenyalMoodSpring: Animation {
        .interpolatingSpring(mass: 0.36, stiffness: 292, damping: 10.8)
    }

    private var kenyalMorphSpring: Animation {
        .interpolatingSpring(mass: 0.36, stiffness: 245, damping: 10.2)
    }

    /// 9-stage haptic detent progression across `-1.0 ... +1.0`.
    fileprivate static func moodStageIndex(for valence: Double) -> Int {
        let v = min(1.0, max(-1.0, valence))
        if v < -0.78 { return 0 }
        if v < -0.54 { return 1 }
        if v < -0.32 { return 2 }
        if v < -0.09 { return 3 }
        if v <= 0.09 { return 4 }
        if v < 0.34  { return 5 }
        if v < 0.58  { return 6 }
        if v < 0.82  { return 7 }
        return 8
    }

    private static func slideToMoodTrackerPrompt(for lang: AppLanguage) -> String {
        L.m(
            lang,
            en: "Slide to Mood Tracker",
            id: "Geser ke Mood Tracker",
            nl: "Schuif naar Stemmingen",
            fr: "Glisser vers Humeurs",
            de: "Zu Stimmung schieben",
            zh: "滑动打开心情追踪",
            ja: "スライドして気分履歴へ"
        )
    }

    var body: some View {
        let today = Date()
        let persistedValence = store.dailyMoodValence(for: today)
        let activeValence = liveValenceScrub ?? persistedValence
        let spectrum = ContinuousMoodSpectrum.sample(valence: activeValence, isDark: isDark)
        let isNeutral = abs(activeValence) < 0.09
        let glassTint: Color? = spectrum.intensity > 0.04
            ? spectrum.accent.opacity((isDark ? 0.22 : 0.16) * spectrum.intensity)
            : nil
        let trackerTint: Color? = spectrum.intensity > 0.04
            ? spectrum.accent.opacity((isDark ? 0.18 : 0.13) * spectrum.intensity)
            : nil
        let activeAccent: Color = isNeutral ? tokens.accent : spectrum.accent
        let barH: CGFloat = 40

        GeometryReader { outerGeo in
            let totalW = max(180, outerGeo.size.width)
            let collapsedW: CGFloat = barH
            let baseGap: CGFloat = 12
            let expandedW = max(120, totalW - collapsedW - baseGap)

            DailyMoodMorphProgressDriver(progress: isTrackerSlideExpanded ? 1.0 : 0.0) { rawP in
                let clampedP = min(1.0, max(0.0, rawP))
                let overExpand = max(0.0, rawP - 1.0)
                let overCollapse = max(0.0, -rawP)
                let midFlightBulge = sin(clampedP * .pi)

                // Strictly non-overlapping complementary widths: leftSlotW + liveGap + rightSlotW == totalW at every 120Hz frame!
                let liveGap: CGFloat = max(8.5, baseGap - (overExpand + overCollapse) * 22.0)
                let leftSlotW: CGFloat = {
                    if overExpand > 0 {
                        return max(35.5, collapsedW - overExpand * 30.0)
                    } else if overCollapse > 0 {
                        let rightCushion = max(35.5, collapsedW - overCollapse * 30.0)
                        return max(collapsedW, totalW - rightCushion - liveGap)
                    } else {
                        return collapsedW + (expandedW - collapsedW) * (1.0 - clampedP)
                    }
                }()
                let rightSlotW: CGFloat = max(35.5, totalW - leftSlotW - liveGap)

                HStack(spacing: liveGap) {
                    // =========================================================================
                    // 1. PERSISTENT LEFT CAPSULE: Continuous Mood Slider <-> 40×40 Mood Orb
                    // =========================================================================
                    let leftPull = max(0, -edgeRubberOffset) * (1.0 - clampedP)
                    let rightPull = max(0, edgeRubberOffset) * (1.0 - clampedP)
                    let leftLeadX: CGFloat = rightPull > 0 ? (rightPull * 0.82) : -leftPull
                    let leftTrailX: CGFloat = rightPull > 0
                        ? (leftSlotW + min(1.5, rightPull * 0.20))
                        : (leftSlotW - leftPull * 0.22)
                    let leftCapsuleW = max(35.5, leftTrailX - leftLeadX)

                    let inset: CGFloat = 4
                    let knobSize: CGFloat = 32
                    let localMinCenter = min(leftCapsuleW * 0.5, inset + knobSize * 0.5)
                    let localMaxCenter = max(localMinCenter, leftCapsuleW - inset - knobSize * 0.5)
                    let localMidCenter = (localMinCenter + localMaxCenter) * 0.5
                    let localHalfTravel = max(0, (localMaxCenter - localMinCenter) * 0.5)
                    let baseHalfTravel = max(1, (expandedW - inset * 2 - knobSize) * 0.5)
                    let baseMidCenter = expandedW * 0.5

                    let clampedVal = min(1.0, max(-1.0, activeValence))
                    let knobCenterX = localMidCenter + CGFloat(clampedVal) * localHalfTravel

                    let leftTrackOpacity = max(0.0, min(1.0, (1.0 - clampedP - 0.18) / 0.52))
                    let leftKnobDiscOpacity = max(0.0, min(1.0, 1.0 - clampedP * 1.32))
                    let labelOpacity = min(1.0, max(0.0, (abs(clampedVal) - 0.08) / 0.14)) * leftTrackOpacity
                    let nuanceText = DailyJournalMood.gentleNuanceLabel(for: clampedVal, lang: lang)

                    let leftVerticalScale: CGFloat = 1.0
                        + (isDraggingMood ? 0.042 : 0.0)
                        - (leftPull + rightPull) * 0.0055
                        - dragVelocityStretch * 0.11
                        + pillReleaseBounce * 0.036
                        + overExpand * 0.36
                        - overCollapse * 0.25
                        + midFlightBulge * 0.025
                    let leftPressScale: CGFloat = isPressingCollapsedLeftOrb ? 0.91 : 1.0
                    let leftThumbUniformScale: CGFloat = (isDraggingMood ? (1.08 + dragVelocityStretch * 0.18) : 1.0) + pillReleaseBounce * 0.055

                    ZStack(alignment: .leading) {
                        // Single persistent Native iOS 26/27 Liquid Glass Shell (never destroyed on morph!)
                        Capsule(style: .continuous)
                            .fill(Color.clear)
                            .modifier(MoodChipLiquidGlassModifier(prominentTint: glassTint))

                        // Track internals clipped cleanly inside the morphing capsule bounds (Full-Bleed Unified Glass Wash — Zero Inner Mini-Capsule!)
                        ZStack(alignment: .leading) {
                            if abs(clampedVal) > 0.02 && leftTrackOpacity > 0.01 {
                                let washStrength = min(1.0, abs(clampedVal))
                                LinearGradient(
                                    colors: clampedVal >= 0
                                        ? [
                                            Color.clear,
                                            spectrum.glow.opacity((isDark ? 0.11 : 0.09) * washStrength),
                                            spectrum.accent.opacity((isDark ? 0.24 : 0.18) * washStrength)
                                        ]
                                        : [
                                            spectrum.accent.opacity((isDark ? 0.24 : 0.18) * washStrength),
                                            spectrum.glow.opacity((isDark ? 0.11 : 0.09) * washStrength),
                                            Color.clear
                                        ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                                .frame(width: leftCapsuleW, height: barH)
                            }

                            if leftTrackOpacity > 0.01 {
                                Capsule(style: .continuous)
                                    .fill(tokens.primaryInk.opacity(isNeutral ? 0.24 : 0.18))
                                    .frame(width: 1.5, height: 11)
                                    .position(x: localMidCenter, y: barH * 0.5)

                                HStack {
                                    MoodLayeredStateOfMindBloom(
                                        valence: -1.0,
                                        size: 13.5,
                                        isDark: isDark
                                    )
                                    .opacity(max(0.0, min(0.82, (clampedVal + 0.56) / 0.24)))

                                    Spacer(minLength: 0)

                                    MoodLayeredStateOfMindBloom(
                                        valence: 1.0,
                                        size: 14,
                                        isDark: isDark
                                    )
                                    .opacity(max(0.0, min(0.85, (0.56 - clampedVal) / 0.24)))
                                }
                                .padding(.horizontal, 13)
                            }

                            if labelOpacity > 0.01 {
                                HStack {
                                    if clampedVal > 0 {
                                        Text(nuanceText)
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .foregroundStyle(tokens.primaryInk.opacity(0.88))
                                            .lineLimit(1)
                                            .padding(.leading, 36)
                                        Spacer(minLength: 0)
                                    } else {
                                        Spacer(minLength: 0)
                                        Text(nuanceText)
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .foregroundStyle(tokens.primaryInk.opacity(0.88))
                                            .lineLimit(1)
                                            .padding(.trailing, 36)
                                    }
                                }
                                .opacity(labelOpacity)
                            }
                        }
                        .frame(width: leftCapsuleW, height: barH)
                        .opacity(leftTrackOpacity)
                        .clipShape(Capsule(style: .continuous))
                        .allowsHitTesting(false)

                        // Persistent Mood Thumb: glides smoothly from valence position to exact orb center (20, 20) as white satin disc melts into glass
                        ZStack {
                            Circle()
                                .fill(isDark ? Color.white.opacity(0.95) : Color.white)
                                .overlay(
                                    Circle()
                                        .fill(
                                            isNeutral
                                                ? Color.clear
                                                : spectrum.glow.opacity(isDark ? 0.20 : 0.17)
                                        )
                                )
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            isDark ? Color.white.opacity(0.48) : Color.black.opacity(0.08),
                                            lineWidth: 0.75
                                        )
                                )
                                .shadow(
                                    color: (isNeutral ? Color.black : spectrum.mid).opacity((isDark ? 0.38 : 0.22) * leftKnobDiscOpacity),
                                    radius: isDraggingMood ? 9 : 4.5,
                                    x: 0,
                                    y: 2
                                )
                                .opacity(leftKnobDiscOpacity)
                                .scaleEffect(0.76 + 0.24 * leftKnobDiscOpacity)

                            // Full-bleed 5-layer volumetric State-of-Mind bloom filling the thumb pearl & collapsed 40×40 glass orb
                            MoodLayeredStateOfMindBloom(
                                valence: clampedVal,
                                size: 28.0 - 4.0 * (1.0 - leftKnobDiscOpacity),
                                isDark: isDark
                            )
                        }
                        .frame(width: knobSize, height: knobSize)
                        .scaleEffect(
                            x: leftThumbUniformScale,
                            y: leftThumbUniformScale / max(0.5, leftVerticalScale)
                        )
                        .animation(kenyalGrabSpring, value: isDraggingMood)
                        .animation(kenyalMoodSpring, value: pillReleaseBounce)
                        .position(x: knobCenterX, y: barH * 0.5)
                        .allowsHitTesting(false)
                    }
                    .frame(width: leftCapsuleW, height: barH)
                    .scaleEffect(x: leftPressScale, y: leftVerticalScale * leftPressScale, anchor: .center)
                    .offset(x: leftLeadX)
                    .animation(kenyalGrabSpring, value: isDraggingMood)
                    .animation(kenyalGrabSpring, value: isPressingCollapsedLeftOrb)
                    .animation(kenyalMoodSpring, value: pillReleaseBounce)
                    .frame(width: leftSlotW, height: barH, alignment: .leading)
                    .contentShape(Capsule(style: .continuous))
                    .gesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .local)
                            .onChanged { value in
                                if !didBeginLeftTouch {
                                    didBeginLeftTouch = true
                                    leftGestureStartedCollapsed = isTrackerSlideExpanded
                                    if leftGestureStartedCollapsed {
                                        withAnimation(kenyalGrabSpring) {
                                            isPressingCollapsedLeftOrb = true
                                        }
                                        return
                                    }
                                }
                                guard !leftGestureStartedCollapsed else { return }

                                let rawVal = Double((value.location.x - baseMidCenter) / baseHalfTravel)
                                let nextVal = min(1.0, max(-1.0, rawVal))
                                let nextStage = Self.moodStageIndex(for: nextVal)
                                let nextBucket = Int((nextVal * 10.0).rounded())

                                if !isDraggingMood {
                                    isDraggingMood = true
                                    lastHapticStageIndex = Self.moodStageIndex(for: liveValenceScrub ?? persistedValence)
                                    lastHapticMicroBucket = Int(((liveValenceScrub ?? persistedValence) * 10.0).rounded())
                                    QuranHaptics.prepareSlider()
                                    QuranHaptics.light()
                                }

                                let speed = abs(value.velocity.width)
                                let nextStretch = min(0.18, CGFloat(tanh(Double(speed) / 1150.0)) * 0.18)
                                let nextEdgePull: CGFloat = {
                                    if rawVal < -1.0 {
                                        let overPts = CGFloat(abs(rawVal + 1.0)) * baseHalfTravel
                                        return -min(7.0, log1p(overPts * 0.40) * 2.6)
                                    } else if rawVal > 1.0 {
                                        let overPts = CGFloat(rawVal - 1.0) * baseHalfTravel
                                        return min(6.5, log1p(overPts * 0.40) * 2.5)
                                    }
                                    return 0
                                }()

                                var tx = Transaction()
                                tx.disablesAnimations = true
                                withTransaction(tx) {
                                    liveValenceScrub = nextVal
                                    dragVelocityStretch = nextStretch
                                    edgeRubberOffset = nextEdgePull
                                }

                                if lastHapticStageIndex != nextStage {
                                    lastHapticStageIndex = nextStage
                                    lastHapticMicroBucket = nextBucket
                                    if nextStage == 4 {
                                        QuranHaptics.selection()
                                    } else if nextStage == 0 || nextStage == 8 {
                                        QuranHaptics.themeSliderDetent()
                                    } else {
                                        QuranHaptics.slideTrackTick(progress: CGFloat(abs(nextVal)))
                                    }
                                } else if lastHapticMicroBucket != nextBucket {
                                    lastHapticMicroBucket = nextBucket
                                    QuranHaptics.slideTrackTick(progress: CGFloat(abs(nextVal) * 0.65))
                                }
                            }
                            .onEnded { value in
                                let wasCollapsed = leftGestureStartedCollapsed
                                didBeginLeftTouch = false
                                withAnimation(kenyalGrabSpring) {
                                    isPressingCollapsedLeftOrb = false
                                }
                                let travel = hypot(value.translation.width, value.translation.height)
                                if wasCollapsed {
                                    if travel < 26 {
                                        collapseTrackerSlideBar()
                                    }
                                    return
                                }

                                let nowTs = Date().timeIntervalSinceReferenceDate
                                let currentKnobX = baseMidCenter + CGFloat(min(1.0, max(-1.0, activeValence))) * baseHalfTravel
                                let startedNearKnob = abs(value.startLocation.x - currentKnobX) <= knobSize * 0.85
                                lastHapticMicroBucket = nil
                                lastHapticStageIndex = nil

                                withAnimation(kenyalMoodSpring) {
                                    isDraggingMood = false
                                    dragVelocityStretch = 0
                                    edgeRubberOffset = 0
                                    pillReleaseBounce = 1.0
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
                                    withAnimation(kenyalMoodSpring) {
                                        pillReleaseBounce = 0.0
                                    }
                                }

                                if travel < 4.5 && startedNearKnob && (nowTs - lastThumbTapTimestamp) < 0.36 {
                                    lastThumbTapTimestamp = 0
                                    QuranHaptics.selection()
                                    withAnimation(kenyalMoodSpring) {
                                        liveValenceScrub = nil
                                        store.clearDailyMood(for: today)
                                    }
                                } else {
                                    if travel < 4.5 && startedNearKnob {
                                        lastThumbTapTimestamp = nowTs
                                    } else {
                                        lastThumbTapTimestamp = 0
                                    }
                                    let rawFinal = Double((value.location.x - baseMidCenter) / baseHalfTravel)
                                    let clampedFinal = min(1.0, max(-1.0, rawFinal))
                                    let finalVal = abs(clampedFinal) < 0.035 ? 0.0 : clampedFinal
                                    if abs(finalVal) > 0.82 {
                                        QuranHaptics.themeSliderDetent()
                                    } else {
                                        QuranHaptics.soft()
                                    }
                                    withAnimation(kenyalMoodSpring) {
                                        store.setDailyMoodValence(finalVal, for: today)
                                        liveValenceScrub = nil
                                    }
                                }
                            }
                    )

                    // =========================================================================
                    // 2. PERSISTENT RIGHT CAPSULE: 40×40 Mood Tracker Button <-> Kenyal Slide-to-Open Pillbar
                    // =========================================================================
                    let thumbSize: CGFloat = 32
                    let maxTravel = max(1, expandedW - thumbSize - inset * 2)
                    let activeDragX = (didUnlockTrackerSlide ? maxTravel : min(maxTravel, max(0, trackerSlideDragX))) * clampedP
                    let slideProgress = min(1.0, max(0.0, activeDragX / maxTravel))
                    let promptText = Self.slideToMoodTrackerPrompt(for: lang)

                    let rLeftRubber = max(0, -trackerEdgeRubberOffset) * clampedP
                    let rRightRubber = max(0, trackerEdgeRubberOffset) * clampedP
                    let rLeadX: CGFloat = rLeftRubber > 0 ? min(1.5, -rLeftRubber * 0.20) : (rRightRubber * 0.35)
                    let rightCapsuleW = max(35.5, rightSlotW - abs(rLeadX) + rRightRubber * 0.45)

                    let rightTrackOpacity = max(0.0, min(1.0, (clampedP - 0.30) / 0.54))
                    let rightKnobDiscOpacity = max(0.0, min(1.0, (clampedP - 0.08) / 0.58))
                    let knobRestLeadX = min(inset, max(1.5, (rightCapsuleW - thumbSize) * 0.5))

                    let rightVerticalScale: CGFloat = 1.0
                        + (isDraggingTrackerSlide ? 0.040 : 0.0)
                        - trackerVelocityStretch * 0.11
                        + trackerCompletionBounce * 0.045
                        - overExpand * 0.25
                        + overCollapse * 0.36
                        + midFlightBulge * 0.048
                    let rightPressScale: CGFloat = isPressingCollapsedRightOrb ? 0.90 : 1.0
                    let rightThumbUniformScale: CGFloat = (isDraggingTrackerSlide ? (1.08 + trackerVelocityStretch * 0.18) : 1.0) + trackerCompletionBounce * 0.055

                    ZStack(alignment: .leading) {
                        // Single persistent Native iOS 26/27 Liquid Glass Shell (stretches kenyally from 40pt orb -> full slide pillbar!)
                        Capsule(style: .continuous)
                            .fill(Color.clear)
                            .modifier(MoodChipLiquidGlassModifier(prominentTint: trackerTint))

                        // Unfurling Slide Track Internals (Seamless Full-Bleed Glass Illumination — Zero Inner Mini-Capsule!)
                        ZStack(alignment: .leading) {
                            if slideProgress > 0.01 {
                                LinearGradient(
                                    colors: [
                                        activeAccent.opacity((isDark ? 0.08 : 0.06) * Double(slideProgress)),
                                        activeAccent.opacity((isDark ? 0.24 : 0.17) * Double(slideProgress))
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                                .frame(width: rightCapsuleW, height: barH)
                            }

                            HStack(spacing: 5) {
                                Text(promptText)
                                    .font(.system(size: 12, weight: .semibold))
                                    .tracking(-0.1)
                                    .foregroundStyle(tokens.primaryInk.opacity(isDark ? 0.86 : 0.78))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.84)
                                    .overlay {
                                        GeometryReader { lGeo in
                                            let lw = max(48, lGeo.size.width)
                                            LinearGradient(
                                                stops: [
                                                    .init(color: .clear, location: 0.0),
                                                    .init(color: isDark ? Color.white.opacity(0.92) : tokens.primaryInk, location: 0.50),
                                                    .init(color: .clear, location: 1.0)
                                                ],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                            .frame(width: lw * 0.52)
                                            .offset(x: trackerShimmerPhase * lw)
                                        }
                                        .mask {
                                            Text(promptText)
                                                .font(.system(size: 12, weight: .semibold))
                                                .tracking(-0.1)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.84)
                                        }
                                    }

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(activeAccent.opacity(0.82))
                            }
                            .padding(.leading, thumbSize + 10)
                            .padding(.trailing, 14)
                            .frame(width: expandedW, height: barH, alignment: .center)
                            .offset(x: (1.0 - clampedP) * 10.0)
                            .opacity(rightTrackOpacity * max(0, 1.0 - slideProgress * 1.65))
                        }
                        .frame(width: rightCapsuleW, height: barH, alignment: .leading)
                        .clipShape(Capsule(style: .continuous))
                        .allowsHitTesting(false)

                        // Concentric 32×32 Leading Knob: sits centered at (20, 20) inside the 40×40 Mood Tracker button when collapsed,
                        // rides the stretching leading edge leftward across the screen, blooms its white satin disc, and morphs chart.bar -> arrow.right!
                        ZStack {
                            Circle()
                                .fill(isDark ? Color.white.opacity(0.96) : Color.white)
                                .overlay(
                                    Circle()
                                        .fill(isNeutral ? Color.clear : spectrum.glow.opacity(isDark ? 0.16 : 0.13))
                                )
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            isDark ? Color.white.opacity(0.46) : Color.black.opacity(0.08),
                                            lineWidth: 0.75
                                        )
                                )
                                .shadow(
                                    color: (isNeutral ? Color.black : spectrum.mid).opacity((isDark ? 0.34 : 0.18) * rightKnobDiscOpacity),
                                    radius: isDraggingTrackerSlide ? 8 : 4,
                                    x: 0,
                                    y: 2
                                )
                                .opacity(rightKnobDiscOpacity)
                                .scaleEffect(0.74 + 0.26 * rightKnobDiscOpacity)

                            // Collapsed cute & cohesive native iOS monoline Mood Tracker icon inside 40×40 glass orb
                            Image(systemName: "face.smiling")
                                .font(.system(size: 15.5, weight: .medium))
                                .foregroundStyle(isNeutral ? tokens.primaryInk.opacity(0.84) : spectrum.accent)
                                .opacity(max(0, 1.0 - clampedP * 2.15))
                                .scaleEffect(1.0 - clampedP * 0.24)

                            // Expanded slide-to-open arrow icon (blooms smoothly on top of white satin knob disc)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(
                                    isNeutral
                                        ? (isDark ? Color(white: 0.14) : tokens.primaryInk)
                                        : (isDark ? spectrum.mid : spectrum.accent)
                                )
                                .opacity(min(1.0, max(0, (clampedP - 0.28) / 0.50)))
                                .scaleEffect(0.72 + 0.28 * min(1.0, max(0, (clampedP - 0.20) / 0.62)))
                                .offset(x: slideProgress * 1.2 - (1.0 - clampedP) * 2.5)
                        }
                        .frame(width: thumbSize, height: thumbSize)
                        .scaleEffect(
                            x: rightThumbUniformScale,
                            y: rightThumbUniformScale / max(0.5, rightVerticalScale)
                        )
                        .animation(kenyalGrabSpring, value: isDraggingTrackerSlide)
                        .animation(kenyalMoodSpring, value: trackerCompletionBounce)
                        .offset(x: knobRestLeadX + activeDragX)
                        .allowsHitTesting(false)
                    }
                    .frame(width: rightCapsuleW, height: barH)
                    .scaleEffect(x: rightPressScale, y: rightVerticalScale * rightPressScale, anchor: .center)
                    .offset(x: max(0, rLeadX))
                    .animation(kenyalGrabSpring, value: isDraggingTrackerSlide)
                    .animation(kenyalGrabSpring, value: isPressingCollapsedRightOrb)
                    .animation(kenyalMoodSpring, value: trackerCompletionBounce)
                    .frame(width: rightSlotW, height: barH, alignment: .leading)
                    .contentShape(Capsule(style: .continuous))
                    .accessibilityLabel(
                        L.m(
                            lang,
                            en: "Mood Tracker",
                            id: "Mood Tracker",
                            nl: "Stemmingen",
                            fr: "Suivi d’humeur",
                            de: "Stimmungsverlauf",
                            zh: "心情追踪",
                            ja: "気分トラッカー"
                        )
                    )
                    .gesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .local)
                            .onChanged { value in
                                if !didBeginRightTouch {
                                    didBeginRightTouch = true
                                    rightGestureStartedCollapsed = !isTrackerSlideExpanded
                                    if rightGestureStartedCollapsed {
                                        withAnimation(kenyalGrabSpring) {
                                            isPressingCollapsedRightOrb = true
                                        }
                                        return
                                    }
                                }
                                guard !rightGestureStartedCollapsed, !didUnlockTrackerSlide else { return }
                                cancelTrackerIdleTimer()

                                if !isDraggingTrackerSlide {
                                    isDraggingTrackerSlide = true
                                    QuranHaptics.prepareSlider()
                                    QuranHaptics.slideTrackTick(progress: 0.14)
                                }

                                let rawTx = value.location.x - inset - thumbSize * 0.5
                                let clamped = min(maxTravel, max(0, rawTx))
                                let speed = abs(value.velocity.width)
                                let stretch = min(0.18, CGFloat(tanh(Double(speed) / 1180.0)) * 0.18)
                                let rubber: CGFloat = {
                                    if rawTx < 0 {
                                        return -min(5.5, log1p(abs(rawTx) * 0.36) * 2.1)
                                    } else if rawTx > maxTravel {
                                        return min(6.0, log1p((rawTx - maxTravel) * 0.36) * 2.2)
                                    }
                                    return 0
                                }()

                                var tx = Transaction()
                                tx.disablesAnimations = true
                                withTransaction(tx) {
                                    trackerSlideDragX = clamped
                                    trackerVelocityStretch = stretch
                                    trackerEdgeRubberOffset = rubber
                                }

                                let pct = clamped / maxTravel
                                let notch = min(10, max(0, Int((pct * 10.0).rounded())))
                                if notch != trackerLastHapticNotch {
                                    trackerLastHapticNotch = notch
                                    if notch > 0 {
                                        QuranHaptics.slideTrackTick(progress: pct)
                                    }
                                }

                                if pct >= 0.90 {
                                    completeTrackerSlideUnlock(maxTravel: maxTravel)
                                }
                            }
                            .onEnded { value in
                                let wasCollapsed = rightGestureStartedCollapsed
                                didBeginRightTouch = false
                                withAnimation(kenyalGrabSpring) {
                                    isPressingCollapsedRightOrb = false
                                }
                                let travel = hypot(value.translation.width, value.translation.height)

                                if wasCollapsed {
                                    if travel < 26 {
                                        openTrackerSlideBar()
                                    }
                                    return
                                }

                                guard !didUnlockTrackerSlide else { return }
                                let startOnKnob = value.startLocation.x <= (inset + thumbSize + 10)
                                let currentPct = trackerSlideDragX / maxTravel
                                let projectedPct = (trackerSlideDragX + (value.predictedEndTranslation.width - value.translation.width)) / maxTravel

                                if travel < 5.0 && startOnKnob {
                                    // Gentle tap on the leading knob folds the pillbar kenyally back into the 40×40 circular orb
                                    isDraggingTrackerSlide = false
                                    collapseTrackerSlideBar()
                                } else if currentPct >= 0.74 || (currentPct >= 0.46 && projectedPct >= 0.88) {
                                    completeTrackerSlideUnlock(maxTravel: maxTravel)
                                } else {
                                    trackerLastHapticNotch = 0
                                    QuranHaptics.soft()
                                    withAnimation(kenyalMoodSpring) {
                                        isDraggingTrackerSlide = false
                                        trackerSlideDragX = 0
                                        trackerVelocityStretch = 0
                                        trackerEdgeRubberOffset = 0
                                        trackerCompletionBounce = 0.7
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
                                        withAnimation(kenyalMoodSpring) {
                                            trackerCompletionBounce = 0
                                        }
                                    }
                                    scheduleTrackerIdleCollapse(after: 4.0)
                                }
                            }
                    )
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: barH)
        .onDisappear {
            cancelTrackerIdleTimer()
        }
    }

    private func cancelTrackerIdleTimer() {
        trackerIdleCollapseTask?.cancel()
        trackerIdleCollapseTask = nil
    }

    private func scheduleTrackerIdleCollapse(after seconds: Double = 4.2) {
        cancelTrackerIdleTimer()
        trackerIdleCollapseTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled, isTrackerSlideExpanded, !isDraggingTrackerSlide, !didUnlockTrackerSlide else { return }
            withAnimation(kenyalMorphSpring) {
                isTrackerSlideExpanded = false
                trackerSlideDragX = 0
                trackerVelocityStretch = 0
                trackerEdgeRubberOffset = 0
            }
        }
    }

    private func openTrackerSlideBar() {
        QuranHaptics.prepareSlider()
        QuranHaptics.selection()
        didUnlockTrackerSlide = false
        isDraggingTrackerSlide = false
        trackerSlideDragX = 0
        trackerVelocityStretch = 0
        trackerEdgeRubberOffset = 0
        trackerCompletionBounce = 0
        trackerLastHapticNotch = 0
        trackerShimmerPhase = -0.85

        withAnimation(kenyalMorphSpring) {
            isTrackerSlideExpanded = true
        }
        withAnimation(.linear(duration: 2.4).repeatForever(autoreverses: false)) {
            trackerShimmerPhase = 1.35
        }
        scheduleTrackerIdleCollapse(after: 4.5)
    }

    private func collapseTrackerSlideBar() {
        cancelTrackerIdleTimer()
        QuranHaptics.light()
        withAnimation(kenyalMorphSpring) {
            isTrackerSlideExpanded = false
            isDraggingTrackerSlide = false
            didUnlockTrackerSlide = false
            trackerSlideDragX = 0
            trackerVelocityStretch = 0
            trackerEdgeRubberOffset = 0
            trackerCompletionBounce = 0
        }
    }

    private func completeTrackerSlideUnlock(maxTravel: CGFloat) {
        guard !didUnlockTrackerSlide else { return }
        cancelTrackerIdleTimer()
        didUnlockTrackerSlide = true
        QuranHaptics.slideUnlockSuccess()

        withAnimation(kenyalGrabSpring) {
            isDraggingTrackerSlide = false
            trackerSlideDragX = maxTravel
            trackerVelocityStretch = 0
            trackerEdgeRubberOffset = 0
            trackerCompletionBounce = 1.0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            onOpenMoodTracker()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
            var tx = Transaction()
            tx.disablesAnimations = true
            withTransaction(tx) {
                isTrackerSlideExpanded = false
                didUnlockTrackerSlide = false
                trackerSlideDragX = 0
                trackerCompletionBounce = 0
            }
        }
    }
}

// MARK: - Tactile Shape-Following Die-Cut Vinyl Mood Bloom Sticker for Monthly Mood Calendar

private struct CalendarDayMoodStickerView: View {
    let valence: Double
    let daySeed: Int
    let isDark: Bool
    let isSelected: Bool
    let isActivelyScrubbing: Bool

    var body: some View {
        let clamped = min(1.0, max(-1.0, valence))
        let isNeutral = abs(clamped) < 0.09
        let spectrum = ContinuousMoodSpectrum.sample(valence: clamped, isDark: isDark)
        // Subtle deterministic hand-placed sticker tilt (-3.2° ... +3.2°), straightening gently when selected
        let baseTilt = Double(((daySeed * 7 + 3) % 9) - 4) * 0.80
        let activeTilt = isSelected ? (baseTilt * 0.35) : baseTilt

        let shadowTint: Color = isNeutral
            ? Color.black.opacity(isDark ? 0.38 : 0.14)
            : spectrum.mid.opacity(isDark ? 0.44 : 0.26)

        MoodLayeredStateOfMindBloom(
            valence: clamped,
            size: 32.5,
            isDark: isDark,
            withDieCutStickerRim: true
        )
        .shadow(
            color: Color.black.opacity(isDark ? 0.34 : 0.11),
            radius: isSelected ? 3.8 : 2.2,
            x: 0,
            y: isSelected ? 2.2 : 1.4
        )
        .shadow(
            color: shadowTint,
            radius: isSelected ? 5.5 : 2.8,
            x: 0,
            y: 1.5
        )
        .rotationEffect(.degrees(activeTilt))
        .scaleEffect(isSelected ? (isActivelyScrubbing ? 1.11 : 1.03) : 1.0)
        .animation(.interpolatingSpring(mass: 0.30, stiffness: 320, damping: 10.2), value: isSelected)
        .animation(.interpolatingSpring(mass: 0.28, stiffness: 335, damping: 9.8), value: isActivelyScrubbing)
    }
}

// MARK: - Native Minimalist Interactive Mood Tracker Subpage (Apple Health State-of-Mind Valence Chart + Monthly Calendar + Kenyal Day Slider)

private enum MoodTrackerRangeOption: String, CaseIterable, Identifiable {
    case week
    case month
    case quarter
    case allTime

    var id: String { rawValue }

    var dayCount: Int? {
        switch self {
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        case .allTime: return nil
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .week:
            return L.m(lang, en: "7 Days", id: "7 Hari", nl: "7 dagen", fr: "7 jours", de: "7 Tage", zh: "7天", ja: "7日間")
        case .month:
            return L.m(lang, en: "30 Days", id: "30 Hari", nl: "30 dagen", fr: "30 jours", de: "30 Tage", zh: "30天", ja: "30日間")
        case .quarter:
            return L.m(lang, en: "90 Days", id: "90 Hari", nl: "90 dagen", fr: "90 jours", de: "90 Tage", zh: "90天", ja: "90日間")
        case .allTime:
            return L.m(lang, en: "All Time", id: "Semua", nl: "Alles", fr: "Tout", de: "Gesamt", zh: "全部", ja: "全期間")
        }
    }
}

private struct JournalMoodTrackerSubpageView: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var repository: QuranRepository
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let onBack: () -> Void
    let onOpenNote: (QuranJournalNote) -> Void

    @Namespace private var rangePillNamespace

    @State private var selectedRange: MoodTrackerRangeOption = .month
    @State private var scrubbedChartDateKey: String? = nil
    @State private var displayedMonthStart: Date = {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: Date())
        return cal.date(from: comps) ?? Date()
    }()
    @State private var selectedCalendarDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var liveDayValenceScrub: Double? = nil
    @State private var isDraggingDaySlider: Bool = false
    @State private var daySliderStretch: CGFloat = 0
    @State private var daySliderBounce: CGFloat = 0
    @State private var lastDaySliderStage: Int? = nil
    @State private var lastDaySliderBucket: Int? = nil
    @State private var lastDayThumbTapTs: TimeInterval = 0

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var kenyalGrabSpring: Animation {
        .interpolatingSpring(mass: 0.34, stiffness: 325, damping: 10.2)
    }

    private var kenyalReleaseSpring: Animation {
        .interpolatingSpring(mass: 0.36, stiffness: 292, damping: 10.8)
    }

    @ViewBuilder
    private func headerGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    private struct ChartSlot: Identifiable {
        let id: String
        let date: Date
        let valence: Double?
    }

    private func buildChartSlots(allEntries: [(key: String, date: Date, valence: Double)]) -> [ChartSlot] {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        var byKey: [String: Double] = [:]
        for item in allEntries {
            byKey[item.key] = item.valence
        }

        let startDate: Date = {
            if let count = selectedRange.dayCount {
                return cal.date(byAdding: .day, value: -(count - 1), to: todayStart) ?? todayStart
            } else if let earliest = allEntries.first?.date {
                let earliestDay = cal.startOfDay(for: earliest)
                let minSpanStart = cal.date(byAdding: .day, value: -13, to: todayStart) ?? todayStart
                return min(earliestDay, minSpanStart)
            } else {
                return cal.date(byAdding: .day, value: -29, to: todayStart) ?? todayStart
            }
        }()

        let totalDays = max(1, (cal.dateComponents([.day], from: startDate, to: todayStart).day ?? 0) + 1)
        // Cap slot count to <= 92 for All Time by sampling daily up to 92 days or binning smoothly if years of history exist
        if totalDays <= 92 {
            return (0..<totalDays).compactMap { offset in
                guard let d = cal.date(byAdding: .day, value: offset, to: startDate) else { return nil }
                let key = QuranStore.dateKey(for: d)
                return ChartSlot(id: key, date: d, valence: byKey[key])
            }
        } else {
            let bucketCount = 60
            let step = Double(totalDays) / Double(bucketCount)
            return (0..<bucketCount).compactMap { b in
                let startOff = Int((Double(b) * step).rounded(.down))
                let endOff = max(startOff + 1, Int((Double(b + 1) * step).rounded(.down)))
                var vals: [Double] = []
                var repDate: Date? = nil
                for off in startOff..<min(totalDays, endOff) {
                    if let d = cal.date(byAdding: .day, value: off, to: startDate) {
                        if repDate == nil { repDate = d }
                        let k = QuranStore.dateKey(for: d)
                        if let v = byKey[k] {
                            vals.append(v)
                            repDate = d
                        }
                    }
                }
                guard let finalDate = repDate else { return nil }
                let avg: Double? = vals.isEmpty ? nil : (vals.reduce(0, +) / Double(vals.count))
                return ChartSlot(id: QuranStore.dateKey(for: finalDate), date: finalDate, valence: avg)
            }
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let allEntries = store.sortedRecordedMoodValences
        let slots = buildChartSlots(allEntries: allEntries)
        let loggedSlots = slots.compactMap { s -> (date: Date, valence: Double)? in
            guard let v = s.valence else { return nil }
            return (s.date, v)
        }
        let activeDayValence = liveDayValenceScrub ?? store.existingDailyMoodValence(for: selectedCalendarDate)
        let ambientValence: Double = {
            if let scrubKey = scrubbedChartDateKey,
               let slot = slots.first(where: { $0.id == scrubKey }),
               let sv = slot.valence {
                return sv
            }
            return activeDayValence ?? store.dailyMoodValence(for: Date())
        }()

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            JournalContinuousMoodAtmosphereBackdrop(
                valence: ambientValence,
                isActivelyScrubbing: liveDayValenceScrub != nil,
                isDark: isDark
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    // 1. Native Segmented Period Pillbar (Identical Clean Rhythm to Me Page!)
                    periodSegmentedControl(tokens: t, isDark: isDark, lang: lang)

                    // 2. Interactive Scrubbable Continuous Mood Spectrum Chart Card
                    valenceChartCard(
                        slots: slots,
                        loggedSlots: loggedSlots,
                        tokens: t,
                        isDark: isDark,
                        lang: lang
                    )

                    // 3. Interactive Monthly Mood Calendar + Any-Day Extra-Kenyal Mood Slider + Linked Notes
                    monthlyCalendarAndDayInspectorCard(
                        tokens: t,
                        isDark: isDark,
                        lang: lang
                    )

                    // 4. Clean Minimalist Mood Distribution Breakdown Card
                    if !loggedSlots.isEmpty {
                        moodBalanceDistributionCard(
                            loggedSlots: loggedSlots,
                            tokens: t,
                            isDark: isDark,
                            lang: lang
                        )
                    }
                }
                .padding(.horizontal, 18)
                .quranSmartBottomClearance(hasNavbar: false)
                .quranAdaptiveCanvasColumn()
            }
            .ignoresSafeArea(.container, edges: .bottom)
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            // Floating Native iOS 26/27 Liquid Glass Header
            headerGlassContainer {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.light()
                        onBack()
                    } label: {
                        QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.m(lang, en: "Back", id: "Kembali", nl: "Terug", fr: "Retour", de: "Zurück", zh: "返回", ja: "戻る"))

                    Text(
                        L.m(
                            lang,
                            en: "Moods",
                            id: "Mood Tracker",
                            nl: "Stemmingen",
                            fr: "Humeurs",
                            de: "Stimmung",
                            zh: "心情记录",
                            ja: "気分ログ"
                        )
                    )
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                    .padding(.horizontal, 16)
                    .frame(height: 40)
                    .quranGlassCapsule(interactive: false)

                    Spacer()
                }
            }
            .quranSubpageFloatingHeaderAnchor()
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    // MARK: 1. Segmented Period Pillbar

    private func periodSegmentedControl(tokens t: QuranThemeTokens, isDark: Bool, lang: AppLanguage) -> some View {
        HStack(spacing: 4) {
            ForEach(MoodTrackerRangeOption.allCases) { option in
                let isSelected = (selectedRange == option)
                Button {
                    guard selectedRange != option else { return }
                    QuranHaptics.selection()
                    scrubbedChartDateKey = nil
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                        selectedRange = option
                    }
                } label: {
                    Text(option.title(for: lang))
                        .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background {
                            if isSelected {
                                Capsule(style: .continuous)
                                    .fill(isDark ? t.elevatedSurface : Color.white)
                                    .shadow(color: Color.black.opacity(isDark ? 0.28 : 0.06), radius: 4, x: 0, y: 1.5)
                                    .matchedGeometryEffect(id: "moodRangeActiveSegment", in: rangePillNamespace)
                            }
                        }
                        .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(t.insetSurface.opacity(isDark ? 0.78 : 0.72), in: Capsule(style: .continuous))
    }

    // MARK: 2. Interactive Apple Health State-of-Mind Valence Spectrum Chart Card

    private func valenceChartCard(
        slots: [ChartSlot],
        loggedSlots: [(date: Date, valence: Double)],
        tokens t: QuranThemeTokens,
        isDark: Bool,
        lang: AppLanguage
    ) -> some View {
        let inspectedSlot: ChartSlot? = {
            guard let key = scrubbedChartDateKey else { return nil }
            return slots.first(where: { $0.id == key })
        }()
        let avgValence: Double = loggedSlots.isEmpty
            ? 0.0
            : (loggedSlots.reduce(0.0) { $0 + $1.valence } / Double(loggedSlots.count))
        let displayValence: Double? = inspectedSlot != nil ? inspectedSlot?.valence : (loggedSlots.isEmpty ? nil : avgValence)
        let sample = ContinuousMoodSpectrum.sample(valence: displayValence ?? 0.0, isDark: isDark)
        let isNeutralDisplay = abs(displayValence ?? 0.0) < 0.09

        let rangeHeaderText: String = {
            if let inspectedSlot {
                return inspectedSlot.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year())
            }
            guard let first = slots.first?.date, let last = slots.last?.date else { return "" }
            let fStr = first.formatted(.dateTime.day().month(.abbreviated))
            let lStr = last.formatted(.dateTime.day().month(.abbreviated).year())
            return "\(fStr) – \(lStr)"
        }()

        let headlineTitle: String = {
            if let v = displayValence {
                return DailyJournalMood.gentleNuanceLabel(for: v, lang: lang)
            }
            if inspectedSlot != nil {
                return L.m(lang, en: "Not Logged", id: "Belum Diisi", nl: "Niet ingevuld", fr: "Non renseigné", de: "Nicht erfasst", zh: "未记录", ja: "未記録")
            }
            return L.m(lang, en: "No Moods Logged", id: "Belum Ada Riwayat", nl: "Nog geen stemming", fr: "Aucune humeur", de: "Noch keine Einträge", zh: "暂无心情记录", ja: "記録はまだありません")
        }()

        let subtitleLine: String = {
            let count = loggedSlots.count
            if let inspectedSlot {
                let dayNotes = notesForCalendarDay(inspectedSlot.date).count
                if dayNotes > 0 {
                    let noteWord = L.m(lang, en: "\(dayNotes) journal entry", id: "\(dayNotes) catatan jurnal", nl: "\(dayNotes) notitie", fr: "\(dayNotes) note", de: "\(dayNotes) Eintrag", zh: "\(dayNotes) 篇日记", ja: "\(dayNotes) 件のノート")
                    return noteWord
                }
                return L.m(lang, en: "Tap or drag across chart to inspect", id: "Geser grafik untuk melihat hari lain", nl: "Sleep over grafiek", fr: "Glissez sur le graphique", de: "Über Diagramm streichen", zh: "滑动图表查看每日状态", ja: "グラフをなぞって日別に確認")
            }
            if count == 0 {
                return L.m(lang, en: "Slide the mood bar in Journal or below to start tracking", id: "Geser pillbar mood di Jurnal atau kalender di bawah untuk mulai mencatat", nl: "Gebruik de schuifbalk om te beginnen", fr: "Utilisez le curseur pour commencer", de: "Schieberegler nutzen, um zu starten", zh: "滑动心情条即可开始记录", ja: "スライダーを動かして記録を始めましょう")
            }
            let daysWord = L.m(lang, en: "\(count) days logged", id: "\(count) hari tercatat", nl: "\(count) dagen", fr: "\(count) jours", de: "\(count) Tage erfasst", zh: "已记录 \(count) 天", ja: "\(count) 日記録済み")
            return daysWord
        }()

        return VStack(alignment: .leading, spacing: 14) {
            // Card Summary Header
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(rangeHeaderText)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(t.secondaryInk)

                    HStack(alignment: .center, spacing: 9) {
                        Text(headlineTitle)
                            .font(.system(size: 26, weight: .bold))
                            .tracking(-0.4)
                            .foregroundStyle(
                                displayValence == nil
                                    ? t.primaryInk
                                    : (isNeutralDisplay ? t.primaryInk : sample.accent)
                            )
                            .contentTransition(.interpolate)

                        if let v = displayValence {
                            MoodLayeredStateOfMindBloom(
                                valence: v,
                                size: 26,
                                isDark: isDark
                            )
                        }
                    }

                    Text(subtitleLine)
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)

                if scrubbedChartDateKey != nil {
                    Button {
                        QuranHaptics.light()
                        withAnimation(.easeOut(duration: 0.18)) {
                            scrubbedChartDateKey = nil
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 26, height: 26)
                            .background(t.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
            }

            // Interactive Valence Spectrum Plot (-1.0 bottom ... 0.0 middle ... +1.0 top)
            GeometryReader { geo in
                let fullW = max(120, geo.size.width)
                let axisTrailW: CGFloat = 22
                let plotW = max(80, fullW - axisTrailW)
                let plotH: CGFloat = 152
                let topPad: CGFloat = 12
                let botPad: CGFloat = 12
                let usableH = plotH - topPad - botPad
                let midY = topPad + usableH * 0.5
                let stepX = slots.count > 1 ? plotW / CGFloat(slots.count - 1) : plotW * 0.5

                ZStack(alignment: .topLeading) {
                    // Top (+1), Center (0 Neutral), Bottom (-1) Horizontal Guides
                    Canvas { ctx, _ in
                        for frac in [0.0, 1.0] {
                            let y = topPad + CGFloat(frac) * usableH
                            var line = Path()
                            line.move(to: CGPoint(x: 0, y: y))
                            line.addLine(to: CGPoint(x: plotW, y: y))
                            ctx.stroke(line, with: .color(t.hairline.opacity(0.65)), lineWidth: 0.65)
                        }

                        // Dashed Neutral Equilibrium Baseline (0.0)
                        var zeroLine = Path()
                        zeroLine.move(to: CGPoint(x: 0, y: midY))
                        zeroLine.addLine(to: CGPoint(x: plotW, y: midY))
                        ctx.stroke(
                            zeroLine,
                            with: .color(t.strongHairline.opacity(0.85)),
                            style: StrokeStyle(lineWidth: 0.9, lineCap: .round, dash: [4, 4])
                        )

                        // Collect plotted coordinates for logged slots
                        var plotted: [(idx: Int, slot: ChartSlot, pt: CGPoint, valence: Double)] = []
                        for (idx, slot) in slots.enumerated() {
                            guard let v = slot.valence else { continue }
                            let x = slots.count > 1 ? CGFloat(idx) * stepX : plotW * 0.5
                            let norm = CGFloat((1.0 - min(1.0, max(-1.0, v))) * 0.5)
                            let y = topPad + norm * usableH
                            plotted.append((idx, slot, CGPoint(x: x, y: y), v))
                        }

                        // Smooth Catmull-Rom / Monotone Bezier Curve + Soft Area Wash Toward Neutral Baseline
                        if plotted.count >= 2 {
                            var curve = Path()
                            curve.move(to: plotted[0].pt)
                            for i in 0..<(plotted.count - 1) {
                                let p0 = plotted[i].pt
                                let p1 = plotted[i + 1].pt
                                let midX = (p0.x + p1.x) * 0.5
                                curve.addCurve(
                                    to: p1,
                                    control1: CGPoint(x: midX, y: p0.y),
                                    control2: CGPoint(x: midX, y: p1.y)
                                )
                            }

                            var area = curve
                            if let lastPt = plotted.last?.pt, let firstPt = plotted.first?.pt {
                                area.addLine(to: CGPoint(x: lastPt.x, y: midY))
                                area.addLine(to: CGPoint(x: firstPt.x, y: midY))
                                area.closeSubpath()
                            }

                            let topSpec = ContinuousMoodSpectrum.sample(valence: 0.72, isDark: isDark)
                            let botSpec = ContinuousMoodSpectrum.sample(valence: -0.72, isDark: isDark)
                            ctx.fill(
                                area,
                                with: .linearGradient(
                                    Gradient(stops: [
                                        .init(color: topSpec.glow.opacity(isDark ? 0.24 : 0.18), location: 0.0),
                                        .init(color: Color.clear, location: 0.50),
                                        .init(color: botSpec.glow.opacity(isDark ? 0.24 : 0.18), location: 1.0)
                                    ]),
                                    startPoint: CGPoint(x: 0, y: topPad),
                                    endPoint: CGPoint(x: 0, y: topPad + usableH)
                                )
                            )

                            ctx.stroke(
                                curve,
                                with: .linearGradient(
                                    Gradient(stops: [
                                        .init(color: topSpec.accent, location: 0.0),
                                        .init(color: t.accent.opacity(0.75), location: 0.50),
                                        .init(color: botSpec.accent, location: 1.0)
                                    ]),
                                    startPoint: CGPoint(x: 0, y: topPad),
                                    endPoint: CGPoint(x: 0, y: topPad + usableH)
                                ),
                                style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
                            )
                        }

                        // Active Scrubbing Vertical Hairline
                        if let scrubKey = scrubbedChartDateKey,
                           let sIdx = slots.firstIndex(where: { $0.id == scrubKey }) {
                            let sx = slots.count > 1 ? CGFloat(sIdx) * stepX : plotW * 0.5
                            var vGuide = Path()
                            vGuide.move(to: CGPoint(x: sx, y: 4))
                            vGuide.addLine(to: CGPoint(x: sx, y: plotH - 4))
                            ctx.stroke(vGuide, with: .color(t.primaryInk.opacity(0.26)), lineWidth: 1.0)
                        }

                        // Luminous Mood Spectrum Droplets
                        let dense = slots.count > 36
                        for item in plotted {
                            let isScrubbed = (scrubbedChartDateKey == item.slot.id)
                            let sp = ContinuousMoodSpectrum.sample(valence: item.valence, isDark: isDark)
                            let dotCol = abs(item.valence) < 0.09 ? t.secondaryInk : sp.accent
                            let r: CGFloat = isScrubbed ? 5.6 : (dense ? 2.8 : 4.0)

                            if isScrubbed {
                                let halo = CGRect(x: item.pt.x - 10, y: item.pt.y - 10, width: 20, height: 20)
                                ctx.fill(Path(ellipseIn: halo), with: .color(dotCol.opacity(isDark ? 0.28 : 0.20)))
                            }
                            let bgR = r + 1.4
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: item.pt.x - bgR, y: item.pt.y - bgR, width: bgR * 2, height: bgR * 2)),
                                with: .color(t.elevatedSurface)
                            )
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: item.pt.x - r, y: item.pt.y - r, width: r * 2, height: r * 2)),
                                with: .color(dotCol)
                            )
                        }
                    }
                    .frame(width: plotW, height: plotH)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                guard !slots.isEmpty else { return }
                                let clampedX = min(plotW, max(0, value.location.x))
                                let idx: Int = slots.count > 1
                                    ? min(slots.count - 1, max(0, Int((clampedX / stepX).rounded())))
                                    : 0
                                let targetSlot = slots[idx]
                                if scrubbedChartDateKey != targetSlot.id {
                                    scrubbedChartDateKey = targetSlot.id
                                    selectedCalendarDate = Calendar.current.startOfDay(for: targetSlot.date)
                                    let comps = Calendar.current.dateComponents([.year, .month], from: targetSlot.date)
                                    if let mStart = Calendar.current.date(from: comps), mStart != displayedMonthStart {
                                        displayedMonthStart = mStart
                                    }
                                    QuranHaptics.selection()
                                }
                            }
                    )

                    // Minimalist Right-Axis Volumetric Blooms (Full Bloom, Equilibrium Dot, Crystalline Wave)
                    VStack {
                        MoodLayeredStateOfMindBloom(
                            valence: 1.0,
                            size: 14,
                            isDark: isDark
                        )
                        .opacity(0.86)
                        Spacer()
                        Circle()
                            .fill(t.secondaryInk.opacity(0.55))
                            .frame(width: 4, height: 4)
                        Spacer()
                        MoodLayeredStateOfMindBloom(
                            valence: -1.0,
                            size: 13.5,
                            isDark: isDark
                        )
                        .opacity(0.86)
                    }
                    .frame(width: axisTrailW, height: usableH + 8)
                    .offset(x: plotW + 2, y: topPad - 4)
                    .allowsHitTesting(false)

                    // Clean X-Axis Date Labels
                    HStack {
                        ForEach(xAxisIndices(count: slots.count), id: \.self) { idx in
                            Text(xAxisLabel(for: slots[idx].date))
                                .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk.opacity(0.78))
                            if idx != xAxisIndices(count: slots.count).last {
                                Spacer(minLength: 0)
                            }
                        }
                    }
                    .frame(width: plotW)
                    .offset(y: plotH + 4)
                    .allowsHitTesting(false)
                }
            }
            .frame(height: 174)
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)
    }

    private func xAxisIndices(count: Int) -> [Int] {
        guard count > 1 else { return count == 1 ? [0] : [] }
        if count <= 7 {
            return Array(0..<count)
        }
        let ticks = 5
        return (0..<ticks).map { i in
            min(count - 1, Int((Double(i) / Double(ticks - 1) * Double(count - 1)).rounded()))
        }
    }

    private func xAxisLabel(for date: Date) -> String {
        switch selectedRange {
        case .week:
            return date.formatted(.dateTime.weekday(.narrow))
        case .month, .quarter:
            return date.formatted(.dateTime.day())
        case .allTime:
            return date.formatted(.dateTime.month(.abbreviated))
        }
    }

    // MARK: 3. Monthly Mood Rhythm Calendar + Inline Extra-Kenyal Any-Day Mood Slider + Linked Notes

    private func monthlyCalendarAndDayInspectorCard(
        tokens t: QuranThemeTokens,
        isDark: Bool,
        lang: AppLanguage
    ) -> some View {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let currentMonthStart = cal.date(from: cal.dateComponents([.year, .month], from: todayStart)) ?? todayStart
        let canAdvanceMonth = displayedMonthStart < currentMonthStart
        let monthTitle = displayedMonthStart.formatted(.dateTime.month(.wide).year())
        let weekdaySymbols = orderedWeekdayShortSymbols(calendar: cal)
        let dayCells = calendarCellsForDisplayedMonth(calendar: cal)

        let persistedDayVal = store.existingDailyMoodValence(for: selectedCalendarDate)
        let activeDayVal = liveDayValenceScrub ?? persistedDayVal
        let sliderVal = activeDayVal ?? 0.0
        let daySpectrum = ContinuousMoodSpectrum.sample(valence: sliderVal, isDark: isDark)
        let isDayNeutral = abs(sliderVal) < 0.09
        let matchingNotes = notesForCalendarDay(selectedCalendarDate)

        return VStack(alignment: .leading, spacing: 14) {
            // Month Navigation Header
            HStack(spacing: 8) {
                Text(monthTitle)
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundStyle(t.primaryInk)

                Spacer()

                if !cal.isDate(selectedCalendarDate, inSameDayAs: todayStart) || displayedMonthStart != currentMonthStart {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                            displayedMonthStart = currentMonthStart
                            selectedCalendarDate = todayStart
                            scrubbedChartDateKey = nil
                        }
                    } label: {
                        Text(L.m(lang, en: "Today", id: "Hari Ini", nl: "Vandaag", fr: "Aujourd’hui", de: "Heute", zh: "今天", ja: "今日"))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                            .padding(.horizontal, 10)
                            .frame(height: 26)
                            .background(t.accent.opacity(isDark ? 0.18 : 0.11), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 4) {
                    Button {
                        QuranHaptics.light()
                        if let prev = cal.date(byAdding: .month, value: -1, to: displayedMonthStart) {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                                displayedMonthStart = prev
                            }
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 30, height: 30)
                            .background(t.insetSurface.opacity(0.8), in: Circle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        guard canAdvanceMonth else { return }
                        QuranHaptics.light()
                        if let next = cal.date(byAdding: .month, value: 1, to: displayedMonthStart) {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                                displayedMonthStart = min(next, currentMonthStart)
                            }
                        }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(canAdvanceMonth ? t.primaryInk : t.secondaryInk.opacity(0.32))
                            .frame(width: 30, height: 30)
                            .background(t.insetSurface.opacity(canAdvanceMonth ? 0.8 : 0.35), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!canAdvanceMonth)
                }
            }

            // 7-Column Weekday Header
            HStack(spacing: 0) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, sym in
                    Text(sym)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(t.secondaryInk.opacity(0.72))
                        .frame(maxWidth: .infinity)
                }
            }

            // 7-Column Mood Sticker Calendar Grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 8) {
                ForEach(Array(dayCells.enumerated()), id: \.offset) { _, cellDate in
                    if let d = cellDate {
                        let isFuture = d > todayStart
                        let isSelected = cal.isDate(d, inSameDayAs: selectedCalendarDate)
                        let isToday = cal.isDate(d, inSameDayAs: todayStart)
                        let loggedVal: Double? = cal.isDate(d, inSameDayAs: selectedCalendarDate)
                            ? activeDayVal
                            : store.existingDailyMoodValence(for: d)
                        let dayNum = cal.component(.day, from: d)
                        let monthNum = cal.component(.month, from: d)
                        let daySeed = monthNum * 31 + dayNum

                        Button {
                            guard !isFuture else { return }
                            QuranHaptics.selection()
                            liveDayValenceScrub = nil
                            withAnimation(.interpolatingSpring(mass: 0.32, stiffness: 310, damping: 11.2)) {
                                selectedCalendarDate = d
                                scrubbedChartDateKey = QuranStore.dateKey(for: d)
                            }
                        } label: {
                            VStack(spacing: 3) {
                                // Date Numeral Above Sticker Slot
                                Text("\(dayNum)")
                                    .font(.system(size: 10.5, weight: (isToday || isSelected) ? .bold : (loggedVal != nil ? .semibold : .medium)).monospacedDigit())
                                    .foregroundStyle(
                                        isFuture
                                            ? t.secondaryInk.opacity(0.28)
                                            : (isToday
                                                ? t.accent
                                                : (isSelected ? t.primaryInk : t.secondaryInk.opacity(loggedVal != nil ? 0.92 : 0.68)))
                                    )
                                    .padding(.horizontal, isToday ? 5 : 0)
                                    .padding(.vertical, 1)
                                    .background {
                                        if isToday {
                                            Capsule(style: .continuous)
                                                .fill(t.accent.opacity(isDark ? 0.20 : 0.12))
                                        }
                                    }

                                // 36×36 Mood Sticker Slot (Tactile Die-Cut Mood Sticker When Logged, Clean Minimalist Slot When Empty)
                                ZStack {
                                    if let v = loggedVal {
                                        let sp = ContinuousMoodSpectrum.sample(valence: v, isDark: isDark)
                                        let neutralSticker = abs(v) < 0.09

                                        if isSelected {
                                            Circle()
                                                .strokeBorder(
                                                    neutralSticker ? t.accent.opacity(0.82) : sp.accent.opacity(0.88),
                                                    lineWidth: 1.5
                                                )
                                                .frame(width: 37.5, height: 37.5)
                                        }

                                        CalendarDayMoodStickerView(
                                            valence: v,
                                            daySeed: daySeed,
                                            isDark: isDark,
                                            isSelected: isSelected,
                                            isActivelyScrubbing: isSelected && isDraggingDaySlider
                                        )
                                        .transition(
                                            .scale(scale: 0.32)
                                                .combined(with: .opacity)
                                        )
                                    } else if isFuture {
                                        Circle()
                                            .fill(t.hairline.opacity(isDark ? 0.45 : 0.65))
                                            .frame(width: 4.5, height: 4.5)
                                    } else {
                                        Circle()
                                            .fill(t.insetSurface.opacity(isDark ? 0.45 : 0.52))
                                            .frame(width: 29, height: 29)
                                            .overlay(
                                                Circle()
                                                    .strokeBorder(
                                                        isSelected
                                                            ? t.accent
                                                            : (isToday ? t.accent.opacity(0.45) : t.strongHairline.opacity(isDark ? 0.55 : 0.72)),
                                                        style: StrokeStyle(
                                                            lineWidth: isSelected ? 1.75 : 0.85,
                                                            lineCap: .round,
                                                            dash: isSelected ? [] : [2.4, 2.8]
                                                        )
                                                    )
                                                    .frame(width: isSelected ? 32 : 29, height: isSelected ? 32 : 29)
                                            )
                                    }
                                }
                                .frame(width: 38, height: 38)
                                .animation(.interpolatingSpring(mass: 0.28, stiffness: 330, damping: 9.8), value: loggedVal != nil)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(isFuture)
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                    }
                }
            }

            Divider()
                .overlay(t.hairline)
                .padding(.vertical, 2)

            // Selected Day Header + Inline Extra-Kenyal Mood Slider (Log or Edit Any Day's Mood!)
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedCalendarDate.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)

                        Text(
                            activeDayVal != nil
                                ? DailyJournalMood.gentleNuanceLabel(for: sliderVal, lang: lang)
                                : L.m(lang, en: "Slide below to log this day’s mood", id: "Geser di bawah untuk mencatat mood hari ini", nl: "Schuif hieronder om stemming vast te leggen", fr: "Glissez ci-dessous pour noter l’humeur", de: "Unten schieben, um Stimmung zu erfassen", zh: "在下方滑动记录当日心情", ja: "下のスライダーでこの日の気分を記録")
                        )
                        .font(.system(size: 12, weight: activeDayVal != nil ? .semibold : .regular))
                        .foregroundStyle(
                            activeDayVal != nil
                                ? (isDayNeutral ? t.secondaryInk : daySpectrum.accent)
                                : t.secondaryInk
                        )
                    }

                    Spacer()

                    if persistedDayVal != nil {
                        Button {
                            QuranHaptics.light()
                            withAnimation(kenyalReleaseSpring) {
                                liveDayValenceScrub = nil
                                store.clearDailyMood(for: selectedCalendarDate)
                            }
                        } label: {
                            Text(L.m(lang, en: "Clear", id: "Reset", nl: "Wis", fr: "Effacer", de: "Löschen", zh: "清除", ja: "リセット"))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.horizontal, 10)
                                .frame(height: 25)
                                .background(t.insetSurface, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Inline Extra-Kenyal Continuous Mood Slider for Selected Calendar Day
                GeometryReader { sGeo in
                    let barW = max(140, sGeo.size.width)
                    let barH: CGFloat = 40
                    let inset: CGFloat = 4
                    let knobSize: CGFloat = 32
                    let halfTravel = max(1, (barW - inset * 2 - knobSize) * 0.5)
                    let midCenter = barW * 0.5
                    let clamped = min(1.0, max(-1.0, sliderVal))
                    let knobX = midCenter + CGFloat(clamped) * halfTravel
                    let ribLeft = min(midCenter, knobX)
                    let ribW = abs(knobX - midCenter)
                    let dayPillVerticalScale: CGFloat = 1.0 + (isDraggingDaySlider ? 0.038 : 0) - daySliderStretch * 0.10 + daySliderBounce * 0.034
                    let dayThumbUniformScale: CGFloat = (isDraggingDaySlider ? (1.08 + daySliderStretch * 0.18) : 1.0) + daySliderBounce * 0.055
                    let tint: Color? = daySpectrum.intensity > 0.04
                        ? daySpectrum.mid.opacity((isDark ? 0.34 : 0.24) * daySpectrum.intensity)
                        : nil

                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(Color.clear)
                            .modifier(MoodChipLiquidGlassModifier(prominentTint: tint))

                        if ribW > 1.5 && activeDayVal != nil {
                            Capsule(style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: clamped >= 0
                                            ? [daySpectrum.mid.opacity(0.10), daySpectrum.glow.opacity(isDark ? 0.44 : 0.34)]
                                            : [daySpectrum.glow.opacity(isDark ? 0.44 : 0.34), daySpectrum.mid.opacity(0.10)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: ribW + knobSize * 0.45, height: knobSize)
                                .offset(x: ribLeft - (clamped < 0 ? 0 : knobSize * 0.22))
                                .allowsHitTesting(false)
                        }

                        Capsule(style: .continuous)
                            .fill(t.primaryInk.opacity(0.20))
                            .frame(width: 1.5, height: 11)
                            .position(x: midCenter, y: barH * 0.5)
                            .allowsHitTesting(false)

                        HStack {
                            MoodLayeredStateOfMindBloom(
                                valence: -1.0,
                                size: 13.5,
                                isDark: isDark
                            )
                            .opacity(max(0.0, min(0.82, (clamped + 0.56) / 0.24)))
                            Spacer()
                            MoodLayeredStateOfMindBloom(
                                valence: 1.0,
                                size: 14,
                                isDark: isDark
                            )
                            .opacity(max(0.0, min(0.85, (0.56 - clamped) / 0.24)))
                        }
                        .padding(.horizontal, 13)
                        .allowsHitTesting(false)

                        ZStack {
                            Circle()
                                .fill(isDark ? Color.white.opacity(0.95) : Color.white)
                                .overlay(
                                    Circle()
                                        .fill(isDayNeutral || activeDayVal == nil ? Color.clear : daySpectrum.glow.opacity(isDark ? 0.20 : 0.16))
                                )
                                .overlay(
                                    Circle()
                                        .strokeBorder(isDark ? Color.white.opacity(0.45) : Color.black.opacity(0.08), lineWidth: 0.75)
                                )
                                .shadow(
                                    color: (isDayNeutral ? Color.black : daySpectrum.mid).opacity(isDark ? 0.36 : 0.20),
                                    radius: isDraggingDaySlider ? 8.5 : 4.5,
                                    x: 0,
                                    y: 2
                                )

                            MoodLayeredStateOfMindBloom(
                                valence: clamped,
                                size: 28,
                                isDark: isDark
                            )
                        }
                        .frame(width: knobSize, height: knobSize)
                        .scaleEffect(
                            x: dayThumbUniformScale,
                            y: dayThumbUniformScale / max(0.5, dayPillVerticalScale)
                        )
                        .animation(kenyalGrabSpring, value: isDraggingDaySlider)
                        .animation(kenyalReleaseSpring, value: daySliderBounce)
                        .position(x: knobX, y: barH * 0.5)
                        .allowsHitTesting(false)
                    }
                    .frame(width: barW, height: barH)
                    .scaleEffect(
                        x: 1.0,
                        y: dayPillVerticalScale
                    )
                    .animation(kenyalGrabSpring, value: isDraggingDaySlider)
                    .animation(kenyalReleaseSpring, value: daySliderBounce)
                    .contentShape(Capsule(style: .continuous))
                    .gesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .local)
                            .onChanged { val in
                                let raw = Double((val.location.x - midCenter) / halfTravel)
                                let nextVal = min(1.0, max(-1.0, raw))
                                let nextStage = DailyMoodLiquidGlassBar.moodStageIndex(for: nextVal)
                                let nextBucket = Int((nextVal * 10.0).rounded())

                                if !isDraggingDaySlider {
                                    isDraggingDaySlider = true
                                    lastDaySliderStage = nextStage
                                    lastDaySliderBucket = nextBucket
                                    QuranHaptics.prepareSlider()
                                    QuranHaptics.light()
                                }

                                let speed = abs(val.velocity.width)
                                let stretch = min(0.18, CGFloat(tanh(Double(speed) / 1150.0)) * 0.18)
                                var tx = Transaction()
                                tx.disablesAnimations = true
                                withTransaction(tx) {
                                    liveDayValenceScrub = nextVal
                                    daySliderStretch = stretch
                                }

                                if lastDaySliderStage != nextStage {
                                    lastDaySliderStage = nextStage
                                    lastDaySliderBucket = nextBucket
                                    if nextStage == 4 {
                                        QuranHaptics.selection()
                                    } else if nextStage == 0 || nextStage == 8 {
                                        QuranHaptics.themeSliderDetent()
                                    } else {
                                        QuranHaptics.slideTrackTick(progress: CGFloat(abs(nextVal)))
                                    }
                                } else if lastDaySliderBucket != nextBucket {
                                    lastDaySliderBucket = nextBucket
                                    QuranHaptics.slideTrackTick(progress: CGFloat(abs(nextVal) * 0.65))
                                }
                            }
                            .onEnded { val in
                                let travel = hypot(val.translation.width, val.translation.height)
                                let nowTs = Date().timeIntervalSinceReferenceDate
                                let startedNearKnob = abs(val.startLocation.x - knobX) <= knobSize * 0.85
                                lastDaySliderStage = nil
                                lastDaySliderBucket = nil

                                withAnimation(kenyalReleaseSpring) {
                                    isDraggingDaySlider = false
                                    daySliderStretch = 0
                                    daySliderBounce = 1.0
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
                                    withAnimation(kenyalReleaseSpring) {
                                        daySliderBounce = 0
                                    }
                                }

                                if travel < 4.5 && startedNearKnob && (nowTs - lastDayThumbTapTs) < 0.36 {
                                    lastDayThumbTapTs = 0
                                    QuranHaptics.selection()
                                    withAnimation(kenyalReleaseSpring) {
                                        liveDayValenceScrub = nil
                                        store.clearDailyMood(for: selectedCalendarDate)
                                    }
                                } else {
                                    lastDayThumbTapTs = (travel < 4.5 && startedNearKnob) ? nowTs : 0
                                    let rawFinal = Double((val.location.x - midCenter) / halfTravel)
                                    let clampedFinal = min(1.0, max(-1.0, rawFinal))
                                    let finalVal = abs(clampedFinal) < 0.035 ? 0.0 : clampedFinal
                                    if abs(finalVal) > 0.82 {
                                        QuranHaptics.themeSliderDetent()
                                    } else {
                                        QuranHaptics.soft()
                                    }
                                    withAnimation(kenyalReleaseSpring) {
                                        store.setDailyMoodValence(finalVal, for: selectedCalendarDate)
                                        liveDayValenceScrub = nil
                                    }
                                }
                            }
                    )
                }
                .frame(height: 40)

                // Linked Journal Entries Authored on Selected Calendar Day
                if !matchingNotes.isEmpty {
                    VStack(spacing: 7) {
                        ForEach(matchingNotes) { note in
                            Button {
                                QuranHaptics.selection()
                                onOpenNote(note)
                            } label: {
                                HStack(spacing: 9) {
                                    QuranFeatherQuillIcon(size: 13.5, strokeWidth: 1.7)
                                        .foregroundStyle(t.accent)
                                        .frame(width: 28, height: 28)
                                        .background(t.accent.opacity(isDark ? 0.18 : 0.10), in: Circle())

                                    VStack(alignment: .leading, spacing: 1.5) {
                                        Text(summaryTitle(for: note, lang: lang))
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                            .lineLimit(1)

                                        Text(note.createdAt.formatted(date: .omitted, time: .shortened))
                                            .font(.system(size: 11).monospacedDigit())
                                            .foregroundStyle(t.secondaryInk)
                                    }

                                    Spacer(minLength: 4)

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(t.secondaryInk.opacity(0.6))
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 8.5)
                                .background(t.insetSurface.opacity(isDark ? 0.72 : 0.68), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 2)
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)
    }

    // MARK: 4. Minimalist Mood Rhythm Breakdown Card

    private struct MoodBandSummary: Identifiable {
        let id: String
        let label: String
        let repValence: Double
        let count: Int
    }

    private func moodBalanceDistributionCard(
        loggedSlots: [(date: Date, valence: Double)],
        tokens t: QuranThemeTokens,
        isDark: Bool,
        lang: AppLanguage
    ) -> some View {
        let total = max(1, loggedSlots.count)
        let bands: [MoodBandSummary] = [
            MoodBandSummary(
                id: "grateful",
                label: DailyJournalMood.gentleNuanceLabel(for: 0.88, lang: lang),
                repValence: 0.88,
                count: loggedSlots.filter { $0.valence >= 0.74 }.count
            ),
            MoodBandSummary(
                id: "bright",
                label: DailyJournalMood.gentleNuanceLabel(for: 0.52, lang: lang),
                repValence: 0.52,
                count: loggedSlots.filter { $0.valence >= 0.38 && $0.valence < 0.74 }.count
            ),
            MoodBandSummary(
                id: "calm",
                label: DailyJournalMood.gentleNuanceLabel(for: 0.20, lang: lang),
                repValence: 0.20,
                count: loggedSlots.filter { $0.valence >= 0.06 && $0.valence < 0.38 }.count
            ),
            MoodBandSummary(
                id: "neutral",
                label: DailyJournalMood.gentleNuanceLabel(for: 0.0, lang: lang),
                repValence: 0.0,
                count: loggedSlots.filter { abs($0.valence) < 0.06 }.count
            ),
            MoodBandSummary(
                id: "quiet",
                label: DailyJournalMood.gentleNuanceLabel(for: -0.52, lang: lang),
                repValence: -0.52,
                count: loggedSlots.filter { $0.valence <= -0.06 }.count
            )
        ]

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(
                    L.m(
                        lang,
                        en: "Mood Balance",
                        id: "Sebaran Suasana Hati",
                        nl: "Stemmingsbalans",
                        fr: "Répartition",
                        de: "Stimmungsverteilung",
                        zh: "心情分布",
                        ja: "気分の内訳"
                    )
                )
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(t.primaryInk)

                Spacer()

                Text("\(loggedSlots.count) \(L.m(lang, en: "days", id: "hari", nl: "dgn", fr: "j.", de: "Tage", zh: "天", ja: "日"))")
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
            }

            VStack(spacing: 10) {
                ForEach(bands) { band in
                    let sp = ContinuousMoodSpectrum.sample(valence: band.repValence, isDark: isDark)
                    let barColor = abs(band.repValence) < 0.06 ? t.secondaryInk.opacity(0.62) : sp.accent
                    let frac = CGFloat(band.count) / CGFloat(total)

                    HStack(spacing: 10) {
                        MoodLayeredStateOfMindBloom(
                            valence: band.repValence,
                            size: 18,
                            isDark: isDark
                        )
                        .frame(width: 20)

                        Text(band.label)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 96, alignment: .leading)
                            .lineLimit(1)

                        GeometryReader { bGeo in
                            let w = max(12, bGeo.size.width)
                            ZStack(alignment: .leading) {
                                Capsule(style: .continuous)
                                    .fill(t.insetSurface.opacity(isDark ? 0.85 : 0.78))
                                    .frame(height: 7)

                                if band.count > 0 {
                                    Capsule(style: .continuous)
                                        .fill(barColor)
                                        .frame(width: max(7, w * frac), height: 7)
                                }
                            }
                            .frame(maxHeight: .infinity)
                        }
                        .frame(height: 18)

                        Text("\(band.count)")
                            .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(band.count > 0 ? t.primaryInk : t.secondaryInk.opacity(0.55))
                            .frame(width: 26, alignment: .trailing)
                    }
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 20)
    }

    // MARK: Calendar & Note Helpers

    private func orderedWeekdayShortSymbols(calendar cal: Calendar) -> [String] {
        let raw = cal.veryShortStandaloneWeekdaySymbols
        guard raw.count == 7 else { return ["M", "T", "W", "T", "F", "S", "S"] }
        let startIdx = max(0, min(6, cal.firstWeekday - 1))
        return Array(raw[startIdx...]) + Array(raw[..<startIdx])
    }

    private func calendarCellsForDisplayedMonth(calendar cal: Calendar) -> [Date?] {
        guard let range = cal.range(of: .day, in: .month, for: displayedMonthStart) else { return [] }
        let firstWeekdayOfMonth = cal.component(.weekday, from: displayedMonthStart)
        let leadingBlanks = (firstWeekdayOfMonth - cal.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for day in range {
            if let d = cal.date(byAdding: .day, value: day - 1, to: displayedMonthStart) {
                cells.append(cal.startOfDay(for: d))
            }
        }
        return cells
    }

    private func notesForCalendarDay(_ day: Date) -> [QuranJournalNote] {
        let cal = Calendar.current
        return store.journalNotes
            .filter { cal.isDate($0.createdAt, inSameDayAs: day) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    private func summaryTitle(for note: QuranJournalNote, lang: AppLanguage) -> String {
        let cleanTitle = note.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanTitle.isEmpty { return cleanTitle }
        let cleanBody = note.body.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanBody.isEmpty {
            return String(cleanBody.split(whereSeparator: \.isNewline).first ?? Substring(cleanBody))
        }
        if let q = note.quotedVerses.first {
            return "QS. \(q.surahName) · \(q.referenceBadge)"
        }
        return L.m(lang, en: "Journal Entry", id: "Catatan Jurnal", nl: "Notitie", fr: "Note", de: "Eintrag", zh: "日记", ja: "ジャーナル")
    }
}

// MARK: - Hidden UIKit NumberPad Input Field for Instant 4-Digit PIN Typing

struct VaultNumericPinHiddenField: UIViewRepresentable {
    @Binding var text: String
    @Binding var isFocused: Bool
    var maxDigits: Int = QuranJournalVaultSecurity.pinLength

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> UITextField {
        let tf = UITextField(frame: .zero)
        tf.keyboardType = .numberPad
        tf.isSecureTextEntry = true
        tf.textContentType = .oneTimeCode
        tf.autocorrectionType = .no
        tf.delegate = context.coordinator
        tf.addTarget(context.coordinator, action: #selector(Coordinator.editingChanged(_:)), for: .editingChanged)
        return tf
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        context.coordinator.parent = self
        if uiView.text != text {
            uiView.text = text
        }
        if isFocused && !uiView.isFirstResponder {
            DispatchQueue.main.async {
                if self.isFocused && !uiView.isFirstResponder {
                    uiView.becomeFirstResponder()
                }
            }
        } else if !isFocused && uiView.isFirstResponder {
            DispatchQueue.main.async {
                if !self.isFocused && uiView.isFirstResponder {
                    uiView.resignFirstResponder()
                }
            }
        }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: VaultNumericPinHiddenField
        init(parent: VaultNumericPinHiddenField) { self.parent = parent }

        @objc func editingChanged(_ sender: UITextField) {
            let clean = QuranJournalVaultSecurity.sanitizeDigits(sender.text ?? "", maxLength: parent.maxDigits)
            if sender.text != clean {
                sender.text = clean
            }
            if parent.text != clean {
                parent.text = clean
            }
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            if !parent.isFocused { parent.isFocused = true }
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            if parent.isFocused { parent.isFocused = false }
        }
    }
}

// MARK: - Scroll-Revealed Native Liquid Glass Date Boundary Pillbar Along Journal Timeline (Zero Truncation!)

private struct JournalTimelineDateDividerPill: View {
    let date: Date
    let language: AppLanguage
    let tokens: QuranThemeTokens
    var moodValence: Double? = nil
    var isDark: Bool = false
    var isVisible: Bool = true

    private static let formatterLock = NSLock()
    private static var sameYearShortFormatters: [String: DateFormatter] = [:]
    private static var otherYearShortFormatters: [String: DateFormatter] = [:]

    @ViewBuilder
    private func timelineHeaderGlassPair<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 5.5) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    private var shortDateLabel: String {
        let cal = Calendar.current
        if cal.isDateInToday(date) {
            return L.today(language)
        }

        let sameYear = cal.component(.year, from: date) == cal.component(.year, from: Date())
        let locID = language.localeIdentifier

        Self.formatterLock.lock()
        let formatter: DateFormatter = {
            if sameYear {
                if let hit = Self.sameYearShortFormatters[locID] { return hit }
                let f = DateFormatter()
                f.locale = Locale(identifier: locID)
                f.setLocalizedDateFormatFromTemplate("dMMM")
                Self.sameYearShortFormatters[locID] = f
                return f
            } else {
                if let hit = Self.otherYearShortFormatters[locID] { return hit }
                let f = DateFormatter()
                f.locale = Locale(identifier: locID)
                f.setLocalizedDateFormatFromTemplate("dMMMyy")
                Self.otherYearShortFormatters[locID] = f
                return f
            }
        }()
        Self.formatterLock.unlock()

        return formatter.string(from: date)
    }

    @ViewBuilder
    private var moodOrbView: some View {
        if let v = moodValence {
            let sample = ContinuousMoodSpectrum.sample(valence: v, isDark: isDark)
            let isNeutral = abs(v) < 0.09
            let orbTint: Color = isNeutral
                ? tokens.softGold.opacity(isDark ? 0.24 : 0.18)
                : sample.mid.opacity(isDark ? 0.58 : 0.44)

            ZStack {
                // Luminous Continuous Mood Color Droplet Core
                Circle()
                    .fill(
                        RadialGradient(
                            colors: isNeutral
                                ? [tokens.softGold.opacity(isDark ? 0.34 : 0.26), tokens.softGold.opacity(0.06)]
                                : [sample.glow.opacity(isDark ? 0.72 : 0.58), sample.mid.opacity(isDark ? 0.34 : 0.24)],
                            center: UnitPoint(x: 0.35, y: 0.30),
                            startRadius: 1,
                            endRadius: 14
                        )
                    )

                MoodLayeredStateOfMindBloom(
                    valence: v,
                    size: 17.5,
                    isDark: isDark
                )
            }
            .frame(width: 22, height: 22)
            .modifier(MoodTimelineOrbLiquidGlassModifier(prominentTint: orbTint))
            .overlay(
                Circle()
                    .strokeBorder(
                        isNeutral
                            ? tokens.hairline.opacity(0.85)
                            : sample.accent.opacity(isDark ? 0.52 : 0.38),
                        lineWidth: 0.75
                    )
            )
        } else {
            // Unrecorded past day: clean translucent Liquid Glass orb with quiet equilibrium pearl dot
            ZStack {
                Circle()
                    .fill(tokens.secondaryInk.opacity(isDark ? 0.36 : 0.26))
                    .frame(width: 5.5, height: 5.5)
            }
            .frame(width: 22, height: 22)
            .modifier(MoodTimelineOrbLiquidGlassModifier(prominentTint: nil))
            .overlay(
                Circle()
                    .strokeBorder(tokens.hairline.opacity(0.75), lineWidth: 0.7)
            )
        }
    }

    var body: some View {
        timelineHeaderGlassPair {
            HStack(spacing: 5.5) {
                moodOrbView

                Text(shortDateLabel)
                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(tokens.primaryInk.opacity(0.90))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 8.5)
                    .frame(height: 22)
                    .quranGlassCapsule(interactive: false)

                Spacer(minLength: 0)
            }
        }
        .opacity(isVisible ? 1.0 : 0.0)
        .scaleEffect(isVisible ? 1.0 : 0.90, anchor: .leading)
        .blur(radius: isVisible ? 0.0 : 3.5)
        .animation(QuranLiquidSpring.islandMorph, value: isVisible)
        .allowsHitTesting(false)
    }
}

// MARK: - Dedicated Locked Journal Vault Subpage + Reusable Keychain PIN Settings Sheet

private struct LockedJournalVaultSubpageView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let onBack: () -> Void
    let onOpenLockedNote: (QuranJournalNote) -> Void
    let onCreateLockedNote: () -> Void

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var lockedNotes: [QuranJournalNote] {
        store.journalNotes
            .filter(\.isLocked)
            .sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let notes = lockedNotes
        let cal = Calendar.current

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    if notes.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "lock.shield")
                                .font(.system(size: 28, weight: .medium))
                                .foregroundStyle(t.accent.opacity(0.85))

                            Text(
                                L.m(
                                    lang,
                                    en: "No Locked Notes",
                                    id: "Belum Ada Jurnal Terkunci",
                                    nl: "Geen vergrendelde notities",
                                    fr: "Aucune note verrouillée",
                                    de: "Keine gesperrten Notizen",
                                    zh: "暂无加密札记",
                                    ja: "ロックされたノートはありません"
                                )
                            )
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(t.primaryInk)

                            QuranPrimaryPill(
                                title: L.m(lang, en: "New Locked Note", id: "Tulis Jurnal Terkunci", nl: "Nieuwe vergrendelde notitie", fr: "Nouvelle note verrouillée", de: "Neue gesperrte Notiz", zh: "新建加密札记", ja: "ロック付きノート作成")
                            ) {
                                QuranHaptics.soft()
                                onCreateLockedNote()
                            }
                            .padding(.top, 2)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 44)
                        .quranEditorialSurface(cornerRadius: 20)
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(notes.enumerated()), id: \.element.id) { index, note in
                                let isFirstOfDay: Bool = {
                                    guard index > 0 else { return true }
                                    return !cal.isDate(notes[index - 1].createdAt, inSameDayAs: note.createdAt)
                                }()
                                let isLast = (index == notes.count - 1)

                                VStack(alignment: .leading, spacing: 0) {
                                    if isFirstOfDay {
                                        JournalTimelineDateDividerPill(
                                            date: note.createdAt,
                                            language: lang,
                                            tokens: t,
                                            moodValence: store.existingDailyMoodValence(for: note.createdAt),
                                            isDark: isDarkResolved,
                                            isVisible: true
                                        )
                                        .padding(.top, index == 0 ? 2 : 6)
                                        .padding(.bottom, 8)
                                    }

                                    QuranSwipeActionRow(
                                        cornerRadius: 18,
                                        leadingAction: QuranSwipeActionSpec(
                                            title: L.m(lang, en: "Unlock", id: "Buka Kunci", nl: "Ontgrendel", fr: "Déverrouiller", de: "Entsperren", zh: "解锁", ja: "解除"),
                                            systemIcon: "lock.open",
                                            tint: t.accent,
                                            action: {
                                                withAnimation(QuranLiquidSpring.viscous) {
                                                    store.setLockJournalNote(id: note.id, locked: false)
                                                }
                                                store.showToast(
                                                    L.m(lang, en: "Moved to Journal", id: "Dikembalikan ke Jurnal", nl: "Verplaatst naar dagboek", fr: "Déplacée vers le journal", de: "Ins Journal verschoben", zh: "已移回札记", ja: "ジャーナルへ戻しました")
                                                )
                                            }
                                        ),
                                        trailingAction: QuranSwipeActionSpec(
                                            title: L.deleteLabel(lang),
                                            systemIcon: "trash.fill",
                                            tint: Color(red: 0.86, green: 0.27, blue: 0.25),
                                            action: {
                                                withAnimation(QuranLiquidSpring.viscous) {
                                                    store.deleteJournalNote(id: note.id)
                                                }
                                            }
                                        ),
                                        onTap: {
                                            QuranHaptics.light()
                                            onOpenLockedNote(note)
                                        }
                                    ) {
                                        vaultNoteSummaryCard(note: note, tokens: t, lang: lang)
                                    }
                                    .padding(.bottom, isLast ? 0 : 10)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .quranSmartBottomClearance(hasNavbar: false)
                .quranAdaptiveCanvasColumn()
            }
            .ignoresSafeArea(edges: .bottom)
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            // Floating Native Liquid Glass Header
            HStack(spacing: 8) {
                Button {
                    QuranHaptics.light()
                    onBack()
                } label: {
                    QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 40, height: 40)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)

                HStack(spacing: 6) {
                    QuranPadlockOutlineIcon(size: 13.5, isUnlocked: false, strokeWidth: 1.75)
                        .foregroundStyle(t.accent)
                    Text(
                        L.m(
                            lang,
                            en: "Locked · \(notes.count)",
                            id: "Terkunci · \(notes.count)",
                            nl: "Vergrendeld · \(notes.count)",
                            fr: "Verrouillées · \(notes.count)",
                            de: "Gesperrt · \(notes.count)",
                            zh: "已锁定 · \(notes.count)",
                            ja: "ロック中 · \(notes.count)"
                        )
                    )
                    .font(.system(size: 14.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                }
                .padding(.horizontal, 14)
                .frame(height: 40)
                .quranGlassCapsule(interactive: false)

                Spacer()

                Button {
                    QuranHaptics.soft()
                    onCreateLockedNote()
                } label: {
                    QuranFeatherQuillIcon(size: 16.5, strokeWidth: 1.75)
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 40, height: 40)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)
            }
            .quranSubpageFloatingHeaderAnchor()
            .quranAdaptiveCanvasColumn()
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private func vaultNoteSummaryCard(note: QuranJournalNote, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let isDark = isDarkResolved
        let accent = note.tint != .none ? note.tint.swatchColor : t.accent
        let pageFill = note.tint.journalPageColor(isDark: isDark, fallback: t.elevatedSurface)
        let cardShape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let cleanTitle = note.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBody = note.body.trimmingCharacters(in: .whitespacesAndNewlines)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                QuranPadlockOutlineIcon(size: 12, isUnlocked: false, strokeWidth: 1.65)
                    .foregroundStyle(accent)
                    .frame(width: 22, height: 22)
                    .background(accent.opacity(isDark ? 0.22 : 0.13), in: Circle())

                if !cleanTitle.isEmpty {
                    Text(cleanTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Text(note.createdAt, style: .date)
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.80))
            }

            if !cleanBody.isEmpty {
                Text(cleanBody)
                    .font(.system(size: 13))
                    .foregroundStyle(t.primaryInk.opacity(isDark ? 0.88 : 0.80))
                    .lineSpacing(3.2)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else if let firstQuote = note.quotedVerses.first {
                Text("QS. \(firstQuote.surahName) · \(firstQuote.referenceBadge)")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(accent)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                if isDark { cardShape.fill(t.elevatedSurface) }
                cardShape.fill(pageFill)
                if isDark && note.tint == .none {
                    cardShape.fill(Color.white.opacity(0.068))
                }
            }
        }
        .clipShape(cardShape)
        .overlay {
            if !isDark {
                cardShape.strokeBorder(t.hairline.opacity(0.75), lineWidth: 0.65)
            }
        }
        .shadow(color: Color.black.opacity(isDark ? 0.36 : 0.048), radius: isDark ? 14 : 8, x: 0, y: isDark ? 6 : 3)
        .contextMenu {
            Button {
                withAnimation(QuranLiquidSpring.viscous) {
                    store.setLockJournalNote(id: note.id, locked: false)
                }
            } label: {
                Label(
                    L.m(lang, en: "Unlock Note", id: "Buka Kunci Catatan", nl: "Ontgrendel notitie", fr: "Déverrouiller", de: "Entsperren", zh: "解除锁定", ja: "ロック解除"),
                    systemImage: "lock.open"
                )
            }
            Button(role: .destructive) {
                withAnimation(QuranLiquidSpring.viscous) {
                    store.deleteJournalNote(id: note.id)
                }
            } label: {
                Label(L.deleteLabel(lang), systemImage: "trash")
            }
        }
    }
}

struct JournalVaultPinManagerSheet: View {
    @EnvironmentObject private var store: QuranStore
    @ObservedObject private var vault = QuranJournalVaultSecurity.shared
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    var onPinConfigured: (() -> Void)? = nil

    private enum FlowStep {
        case createFirst
        case confirmFirst(String)
        case chooseAction
        case verifyCurrentForChange
        case enterNewPin(String)
        case confirmNewPin(current: String, next: String)
        case verifyCurrentForDisable
    }

    @State private var step: FlowStep = .createFirst
    @State private var digits: String = ""
    @State private var isFocused: Bool = false
    @State private var isRejecting: Bool = false
    @State private var isConfirmedSuccess: Bool = false
    @State private var shakeX: CGFloat = 0
    @State private var didSeed: Bool = false

    private let pinDigits = QuranJournalVaultSecurity.pinLength
    private var crimson: Color { Color(red: 0.90, green: 0.24, blue: 0.24) }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let cooldown = vault.remainingCooldownSeconds()

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: L.m(lang, en: "Journal Lock", id: "Kunci Jurnal", nl: "Dagboekslot", fr: "Verrou du journal", de: "Journal-Sperre", zh: "札记密码锁", ja: "ジャーナルロック"),
                onClose: {
                    isFocused = false
                    quranDismissKeyboard()
                    dismiss()
                }
            )
        } content: {
            VStack(spacing: 16) {
                if case .chooseAction = step {
                    VStack(spacing: 0) {
                        Button {
                            QuranHaptics.selection()
                            digits = ""
                            withAnimation(QuranLiquidSpring.morph) {
                                step = .verifyCurrentForChange
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                                isFocused = true
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "key.fill")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .frame(width: 30, height: 30)
                                    .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                Text(L.m(lang, en: "Change PIN", id: "Ubah PIN", nl: "Wijzig PIN", fr: "Modifier le PIN", de: "PIN ändern", zh: "更改密码", ja: "PINを変更"))
                                    .font(.system(size: 14.5, weight: .medium))
                                    .foregroundStyle(t.primaryInk)
                                Spacer()
                                QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                    .foregroundStyle(t.secondaryInk.opacity(0.65))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Divider().overlay(t.hairline).padding(.leading, 56)

                        Button {
                            QuranHaptics.selection()
                            digits = ""
                            withAnimation(QuranLiquidSpring.morph) {
                                step = .verifyCurrentForDisable
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                                isFocused = true
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "lock.slash.fill")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(crimson)
                                    .frame(width: 30, height: 30)
                                    .background(crimson.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                Text(L.m(lang, en: "Turn Off PIN Lock", id: "Matikan Kunci PIN", nl: "PIN-slot uitschakelen", fr: "Désactiver le code PIN", de: "PIN-Sperre deaktivieren", zh: "关闭密码锁", ja: "PINロックをオフ"))
                                    .font(.system(size: 14.5, weight: .medium))
                                    .foregroundStyle(crimson)
                                Spacer()
                                QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                    .foregroundStyle(t.secondaryInk.opacity(0.65))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .quranEditorialSurface(cornerRadius: 18)
                } else {
                    ZStack {
                        VaultNumericPinHiddenField(text: $digits, isFocused: $isFocused, maxDigits: pinDigits)
                            .frame(width: 1, height: 1)
                            .opacity(0.01)

                        VStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill((isRejecting ? crimson : t.accent).opacity(0.13))
                                    .frame(width: 52, height: 52)

                                QuranPadlockOutlineIcon(
                                    size: 22,
                                    isUnlocked: isConfirmedSuccess,
                                    strokeWidth: 1.85
                                )
                                .foregroundStyle(isRejecting ? crimson : t.accent)
                            }

                            Text(isRejecting ? L.m(lang, en: "PIN didn't match", id: "PIN tidak sesuai", nl: "PIN komt niet overeen", fr: "Code PIN incorrect", de: "PIN stimmt nicht", zh: "密码不匹配", ja: "PINが一致しません") : stepPrompt(for: lang))
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(isRejecting ? crimson : t.primaryInk)
                                .id("pin-step-title-\(isRejecting ? "err" : stepPrompt(for: lang))")
                                .transition(AnyTransition(.blurReplace))

                            if cooldown > 0 {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Try again in \(cooldown)s",
                                        id: "Coba lagi dalam \(cooldown) detik",
                                        nl: "Probeer opnieuw over \(cooldown)s",
                                        fr: "Réessayez dans \(cooldown)s",
                                        de: "Erneut versuchen in \(cooldown)s",
                                        zh: "请在 \(cooldown) 秒后重试",
                                        ja: "\(cooldown)秒後に再試行してください"
                                    )
                                )
                                .font(.system(size: 12.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(crimson)
                            } else {
                                HStack(spacing: 14) {
                                    ForEach(0..<pinDigits, id: \.self) { idx in
                                        let filled = idx < digits.count || isConfirmedSuccess
                                        let col: Color = isRejecting ? crimson : (filled ? t.primaryInk : t.strongHairline)

                                        Circle()
                                            .fill(filled || isRejecting ? col : Color.clear)
                                            .overlay(Circle().strokeBorder(col, lineWidth: (filled || isRejecting) ? 0 : 1.4))
                                            .frame(width: 12.5, height: 12.5)
                                            .animation(.easeOut(duration: 0.14), value: filled)
                                    }
                                }
                                .padding(.vertical, 6)
                                .offset(x: shakeX)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                        .quranEditorialSurface(cornerRadius: 20)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            isFocused = true
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 16)
        }
        .onAppear {
            guard !didSeed else { return }
            didSeed = true
            if vault.hasConfiguredPin {
                step = .chooseAction
            } else {
                step = .createFirst
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    isFocused = true
                }
            }
        }
        .onChange(of: digits) { _, val in
            handleSheetDigits(val, lang: lang)
        }
    }

    private func stepPrompt(for lang: AppLanguage) -> String {
        switch step {
        case .createFirst:
            return L.m(lang, en: "Create 6-digit PIN", id: "Buat PIN 6 angka", nl: "Maak 6-cijferige PIN", fr: "Créer un code PIN à 6 chiffres", de: "6-stellige PIN erstellen", zh: "设置 6 位数字密码", ja: "6桁のPINを作成")
        case .confirmFirst:
            return L.m(lang, en: "Confirm 6-digit PIN", id: "Ulangi PIN 6 angka", nl: "Bevestig je PIN", fr: "Confirmez votre PIN", de: "PIN bestätigen", zh: "再次输入确认密码", ja: "PINを再入力")
        case .chooseAction:
            return ""
        case .verifyCurrentForChange, .verifyCurrentForDisable:
            return L.m(lang, en: "Enter current PIN", id: "Masukkan PIN saat ini", nl: "Voer huidige PIN in", fr: "Saisissez le PIN actuel", de: "Aktuelle PIN eingeben", zh: "输入当前密码", ja: "現在のPINを入力")
        case .enterNewPin:
            return L.m(lang, en: "Enter new 6-digit PIN", id: "Masukkan PIN baru 6 angka", nl: "Voer nieuwe 6-cijferige PIN in", fr: "Nouveau PIN à 6 chiffres", de: "Neue 6-stellige PIN eingeben", zh: "输入新 6 位密码", ja: "新しい6桁のPINを入力")
        case .confirmNewPin:
            return L.m(lang, en: "Confirm new PIN", id: "Ulangi PIN baru", nl: "Bevestig nieuwe PIN", fr: "Confirmez le nouveau PIN", de: "Neue PIN bestätigen", zh: "确认新密码", ja: "新しいPINを再入力")
        }
    }

    private func rejectInSheet(revertTo fallback: FlowStep? = nil) {
        QuranHaptics.error()
        isRejecting = true
        let steps: [(Double, CGFloat)] = [
            (0.00, -11),
            (0.05,  10),
            (0.10,  -7),
            (0.15,   5),
            (0.20,  -2),
            (0.25,   0)
        ]
        for s in steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + s.0) {
                withAnimation(.easeInOut(duration: 0.05)) {
                    shakeX = s.1
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
            withAnimation(.easeOut(duration: 0.16)) {
                if let fallback { step = fallback }
                digits = ""
                isRejecting = false
            }
            isFocused = true
        }
    }

    private func playSheetConfirmCelebration(toast: String, completion: @escaping () -> Void) {
        QuranHaptics.success()
        isFocused = false
        quranDismissKeyboard()
        withAnimation(.easeOut(duration: 0.16)) {
            isConfirmedSuccess = true
        }
        store.showToast(toast)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            completion()
        }
    }

    private func handleSheetDigits(_ val: String, lang: AppLanguage) {
        if !isRejecting && !val.isEmpty && val.count < pinDigits {
            QuranHaptics.light()
        }
        guard !isRejecting, !isConfirmedSuccess, val.count == pinDigits else { return }
        if vault.remainingCooldownSeconds() > 0 {
            rejectInSheet()
            return
        }

        switch step {
        case .createFirst:
            QuranHaptics.selection()
            let captured = val
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                withAnimation(QuranLiquidSpring.islandMorph) {
                    step = .confirmFirst(captured)
                    digits = ""
                }
            }

        case .confirmFirst(let first):
            if val == first, vault.configureInitialPin(val) {
                let cb = onPinConfigured
                playSheetConfirmCelebration(
                    toast: L.m(lang, en: "6-digit PIN saved", id: "PIN 6 angka aktif", nl: "PIN opgeslagen", fr: "PIN enregistré", de: "PIN gespeichert", zh: "6位密码锁已启用", ja: "6桁のPINを設定しました")
                ) {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                        cb?()
                    }
                }
            } else {
                rejectInSheet(revertTo: .createFirst)
            }

        case .chooseAction:
            break

        case .verifyCurrentForChange:
            if vault.verifyPin(val) {
                QuranHaptics.selection()
                let cur = val
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    withAnimation(QuranLiquidSpring.morph) {
                        step = .enterNewPin(cur)
                        digits = ""
                    }
                }
            } else {
                rejectInSheet()
            }

        case .enterNewPin(let cur):
            QuranHaptics.selection()
            let next = val
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                withAnimation(QuranLiquidSpring.morph) {
                    step = .confirmNewPin(current: cur, next: next)
                    digits = ""
                }
            }

        case .confirmNewPin(let cur, let next):
            if val == next, vault.changePin(currentPin: cur, newPin: val) {
                playSheetConfirmCelebration(
                    toast: L.m(lang, en: "PIN updated", id: "PIN berhasil diubah", nl: "PIN bijgewerkt", fr: "PIN mis à jour", de: "PIN aktualisiert", zh: "密码已更新", ja: "PINを変更しました")
                ) {
                    dismiss()
                }
            } else {
                rejectInSheet(revertTo: .enterNewPin(cur))
            }

        case .verifyCurrentForDisable:
            if vault.disablePin(currentPin: val, store: store) {
                playSheetConfirmCelebration(
                    toast: L.m(lang, en: "Journal Lock turned off", id: "Kunci PIN dimatikan", nl: "PIN-slot uitgeschakeld", fr: "Verrou désactivé", de: "PIN-Sperre deaktiviert", zh: "已关闭密码锁", ja: "PINロックをオフにしました")
                ) {
                    dismiss()
                }
            } else {
                rejectInSheet()
            }
        }
    }
}

// MARK: - Temporary Rich ("Pekat") Full-Page Continuous Perceptual Mood Atmosphere (Blooms While Sliding, Gradually Dissolves Back to Normal!)

private struct JournalContinuousMoodAtmosphereBackdrop: View {
    let valence: Double
    var isActivelyScrubbing: Bool = false
    let isDark: Bool

    @State private var atmosphereVisibility: Double = 0.0
    @State private var displayedValence: Double = 0.0
    @State private var didFinishInitialMount: Bool = false
    @State private var fadeOutTask: Task<Void, Never>? = nil

    private func triggerTemporaryBloomOrFade(newValence: Double, scrubbing: Bool) {
        fadeOutTask?.cancel()
        if scrubbing {
            if abs(newValence) > 0.018 {
                displayedValence = newValence
                if atmosphereVisibility < 0.99 {
                    withAnimation(.easeOut(duration: 0.24)) {
                        atmosphereVisibility = 1.0
                    }
                }
            } else {
                withAnimation(.easeOut(duration: 0.28)) {
                    atmosphereVisibility = 0.0
                }
            }
        } else {
            if abs(newValence) > 0.018 {
                displayedValence = newValence
                if atmosphereVisibility < 0.98 {
                    withAnimation(.easeOut(duration: 0.30)) {
                        atmosphereVisibility = 1.0
                    }
                }
                fadeOutTask = Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 1_150_000_000)
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeInOut(duration: 3.2)) {
                        atmosphereVisibility = 0.0
                    }
                }
            } else {
                withAnimation(.easeInOut(duration: 0.85)) {
                    atmosphereVisibility = 0.0
                }
            }
        }
    }

    var body: some View {
        let activeVal = isActivelyScrubbing ? valence : displayedValence

        ZStack {
            if atmosphereVisibility > 0.004 || (isActivelyScrubbing && abs(valence) > 0.018) {
                let s = ContinuousMoodSpectrum.sample(valence: activeVal, isDark: isDark)
                let depth = s.intensity
                let clamped = min(1.0, max(-1.0, activeVal))
                let glowX = Float(0.50 + clamped * 0.34)
                let glowY = Float(0.18 - abs(clamped) * 0.05)

                ZStack {
                    // 1. Perceptual 3x3 Metal MeshGradient Wash (Deep Pekat Saturation Proportional to Continuous Valence)
                    MeshGradient(
                        width: 3,
                        height: 3,
                        points: [
                            SIMD2<Float>(0.0, 0.0), SIMD2<Float>(0.5, 0.0), SIMD2<Float>(1.0, 0.0),
                            SIMD2<Float>(0.0, 0.45), SIMD2<Float>(glowX, glowY + 0.24), SIMD2<Float>(1.0, 0.45),
                            SIMD2<Float>(0.0, 1.0), SIMD2<Float>(0.5, 1.0), SIMD2<Float>(1.0, 1.0)
                        ],
                        colors: [
                            s.zenith.opacity((isDark ? 0.80 : 0.64) * depth),
                            s.glow.opacity((isDark ? 0.72 : 0.58) * depth),
                            s.zenith.opacity((isDark ? 0.76 : 0.60) * depth),

                            s.mid.opacity((isDark ? 0.58 : 0.44) * depth),
                            s.glow.opacity((isDark ? 0.54 : 0.42) * depth),
                            s.mid.opacity((isDark ? 0.58 : 0.44) * depth),

                            s.zenith.opacity((isDark ? 0.28 : 0.18) * depth),
                            Color.clear,
                            s.mid.opacity((isDark ? 0.26 : 0.18) * depth)
                        ],
                        smoothsColors: true,
                        colorSpace: .perceptual
                    )

                    // 2. Deep Upper-Horizon Optical Light Fall for Rich Pekat Presence
                    GeometryReader { geo in
                        let w = geo.size.width
                        let h = geo.size.height
                        RadialGradient(
                            colors: [
                                s.glow.opacity((isDark ? 0.48 : 0.40) * depth),
                                s.mid.opacity((isDark ? 0.24 : 0.20) * depth),
                                Color.clear
                            ],
                            center: UnitPoint(x: Double(glowX), y: 0.08),
                            startRadius: 4,
                            endRadius: max(w, h) * 0.76
                        )
                    }
                }
                .opacity(atmosphereVisibility)
            }
        }
        .onAppear {
            displayedValence = valence
            didFinishInitialMount = true
        }
        .onChange(of: isActivelyScrubbing) { _, scrubbing in
            guard didFinishInitialMount else { return }
            triggerTemporaryBloomOrFade(newValence: valence, scrubbing: scrubbing)
        }
        .onChange(of: valence) { oldVal, nextVal in
            guard didFinishInitialMount, abs(nextVal - oldVal) > 0.002 else { return }
            triggerTemporaryBloomOrFade(newValence: nextVal, scrubbing: isActivelyScrubbing)
        }
        .onDisappear {
            fadeOutTask?.cancel()
            fadeOutTask = nil
        }
    }
}

// MARK: - Top-Left Journal Header Morphing Timeline Pill Content

private struct JournalHeaderTimelinePillContent: View {
    let date: Date
    let language: AppLanguage
    let tokens: QuranThemeTokens

    private static let formatterLock = NSLock()
    private static var monthFormatters: [String: DateFormatter] = [:]

    private var monthYearText: String {
        let locID = language.localeIdentifier
        Self.formatterLock.lock()
        defer { Self.formatterLock.unlock() }
        if let cached = Self.monthFormatters[locID] {
            return cached.string(from: date)
        }
        let f = DateFormatter()
        f.locale = Locale(identifier: locID)
        f.dateFormat = "MMM yyyy"
        Self.monthFormatters[locID] = f
        return f.string(from: date)
    }

    private var dayText: String {
        "\(Calendar.current.component(.day, from: date))"
    }

    var body: some View {
        let cal = Calendar.current
        let hour = Double(cal.component(.hour, from: date) % 12)
        let minute = Double(cal.component(.minute, from: date))
        let hourAngle = ((hour + minute / 60.0) / 12.0) * 2.0 * .pi - (.pi / 2.0)
        let minuteAngle = (minute / 60.0) * 2.0 * .pi - (.pi / 2.0)

        HStack(spacing: 6.5) {
            Canvas { ctx, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let radius = min(size.width, size.height) * 0.5 - 1.0
                let ringRect = CGRect(
                    x: center.x - radius,
                    y: center.y - radius,
                    width: radius * 2,
                    height: radius * 2
                )
                ctx.stroke(Path(ellipseIn: ringRect), with: .color(tokens.accent), lineWidth: 1.25)

                var hands = Path()
                hands.move(to: center)
                hands.addLine(to: CGPoint(
                    x: center.x + CGFloat(cos(hourAngle)) * radius * 0.50,
                    y: center.y + CGFloat(sin(hourAngle)) * radius * 0.50
                ))
                hands.move(to: center)
                hands.addLine(to: CGPoint(
                    x: center.x + CGFloat(cos(minuteAngle)) * radius * 0.75,
                    y: center.y + CGFloat(sin(minuteAngle)) * radius * 0.75
                ))
                ctx.stroke(hands, with: .color(tokens.accent), style: StrokeStyle(lineWidth: 1.25, lineCap: .round))
            }
            .frame(width: 14, height: 14)

            HStack(spacing: 4) {
                Text(dayText)
                    .font(.system(size: 13.5, weight: .bold).monospacedDigit())
                    .foregroundStyle(tokens.accent)
                    .contentTransition(.numericText())

                Text(monthYearText)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(tokens.primaryInk)
                    .contentTransition(.numericText())
            }
            .lineLimit(1)
        }
    }
}

// MARK: - Smooth Seamless Running-Text Marquee for Long Journal Titles Inside Top Pillbar (Strictly Width-Isolated!)

private struct JournalTitleRunningMarquee: View {
    let text: String
    let textColor: Color
    let containerWidth: CGFloat
    let measuredTextWidth: CGFloat
    var fontSize: CGFloat = 14.5
    var gap: CGFloat = 38
    var speed: CGFloat = 30
    var initialPause: Double = 1.0

    @State private var exactTextWidth: CGFloat = 0
    @State private var startDate: Date = Date()

    var body: some View {
        let effectiveTextW = max(measuredTextWidth, exactTextWidth)
        let innerVisibleW = max(40, containerWidth - 26)
        let shouldScroll = effectiveTextW > innerVisibleW
        let cycleDistance = max(1, effectiveTextW + gap)

        Color.clear
            .frame(width: containerWidth, height: 40)
            .overlay(alignment: .leading) {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !shouldScroll)) { timeline in
                    let elapsed = max(0, timeline.date.timeIntervalSince(startDate) - initialPause)
                    let rawOffset = shouldScroll ? CGFloat(elapsed) * speed : 0
                    let loopOffset = rawOffset.truncatingRemainder(dividingBy: cycleDistance)

                    HStack(spacing: gap) {
                        Text(text)
                            .font(.system(size: fontSize, weight: .semibold))
                            .foregroundStyle(textColor)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { w in
                                if w > 1 && abs(w - exactTextWidth) > 0.5 {
                                    exactTextWidth = w
                                }
                            }

                        if shouldScroll {
                            Text(text)
                                .font(.system(size: fontSize, weight: .semibold))
                                .foregroundStyle(textColor)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                    .offset(x: 13 - loopOffset)
                }
            }
            .clipped()
            .mask {
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: .black, location: 0.07),
                        .init(color: .black, location: 0.93),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
            .onAppear {
                startDate = Date()
            }
            .onChange(of: text) { _, _ in
                startDate = Date()
            }
    }
}

// MARK: - Always-Mounted UIKit Title Field Inside Top Liquid Glass Pillbar (Instant Re-Edit From Marquee!)

private struct JournalTopPillTitleTextField: UIViewRepresentable {
    @Binding var text: String
    @Binding var isEditing: Bool
    let placeholder: String
    let textColor: UIColor
    let placeholderColor: UIColor
    let tintColor: UIColor
    let isConcealedByMarquee: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> UITextField {
        let tf = UITextField(frame: .zero)
        tf.delegate = context.coordinator
        tf.font = .systemFont(ofSize: 14.5, weight: .semibold)
        tf.borderStyle = .none
        tf.backgroundColor = .clear
        tf.returnKeyType = .done
        tf.clearButtonMode = .whileEditing
        tf.autocapitalizationType = .words
        tf.autocorrectionType = .default
        tf.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        tf.setContentHuggingPriority(.defaultLow, for: .horizontal)
        tf.addTarget(context.coordinator, action: #selector(Coordinator.textChanged(_:)), for: .editingChanged)
        return tf
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        context.coordinator.parent = self
        uiView.textColor = textColor
        uiView.tintColor = tintColor
        uiView.alpha = isConcealedByMarquee ? 0.005 : 1.0
        uiView.isUserInteractionEnabled = !isConcealedByMarquee

        if context.coordinator.lastPlaceholder != placeholder || context.coordinator.lastPlaceholderColor != placeholderColor {
            context.coordinator.lastPlaceholder = placeholder
            context.coordinator.lastPlaceholderColor = placeholderColor
            uiView.attributedPlaceholder = NSAttributedString(
                string: placeholder,
                attributes: [
                    .foregroundColor: placeholderColor,
                    .font: UIFont.systemFont(ofSize: 14.5, weight: .medium)
                ]
            )
        }

        if uiView.markedTextRange == nil && uiView.text != text {
            uiView.text = text
        }

        if isEditing && !uiView.isFirstResponder {
            DispatchQueue.main.async {
                if self.isEditing && !uiView.isFirstResponder && uiView.window != nil {
                    uiView.becomeFirstResponder()
                }
            }
        } else if !isEditing && uiView.isFirstResponder {
            DispatchQueue.main.async {
                if !self.isEditing && uiView.isFirstResponder {
                    uiView.resignFirstResponder()
                }
            }
        }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: JournalTopPillTitleTextField
        var lastPlaceholder: String = ""
        var lastPlaceholderColor: UIColor?

        init(parent: JournalTopPillTitleTextField) {
            self.parent = parent
        }

        @objc func textChanged(_ sender: UITextField) {
            guard sender.markedTextRange == nil else { return }
            let next = sender.text ?? ""
            if parent.text != next {
                parent.text = next
            }
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            if !parent.isEditing {
                DispatchQueue.main.async {
                    self.parent.isEditing = true
                }
            }
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            let next = textField.text ?? ""
            if parent.text != next {
                parent.text = next
            }
            if parent.isEditing {
                DispatchQueue.main.async {
                    self.parent.isEditing = false
                }
            }
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            parent.isEditing = false
            textField.resignFirstResponder()
            return true
        }
    }
}
