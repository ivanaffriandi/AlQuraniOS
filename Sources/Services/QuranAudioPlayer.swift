import Foundation
import AVFoundation
import MediaPlayer
import Combine

// MARK: - Isolated High-Frequency Scrubber State (Prevents 60Hz Full-Reader Re-Renders)

@MainActor
final class QuranAudioScrubberState: ObservableObject {
    @Published var currentTimeMs: Double = 0
    @Published var durationMs: Double = 0
    @Published var activeWordPosition: Int? = nil
    @Published var activeWordFill: Double = 0

    var progress: Double {
        guard durationMs > 1 else { return 0 }
        return min(1.0, max(0.0, currentTimeMs / durationMs))
    }

    func reset() {
        currentTimeMs = 0
        durationMs = 0
        activeWordPosition = nil
        activeWordFill = 0
    }
}

// MARK: - Native Background Murattal Audio Engine (Streaming + Offline Cache + Real-Time Word Sync + Lock Screen Controls)

@MainActor
final class QuranAudioPlayer: ObservableObject {
    @Published private(set) var currentSurahNumber: Int? = nil
    @Published private(set) var currentAyahNumber: Int? = nil
    @Published private(set) var isPlaying: Bool = false
    @Published private(set) var isBuffering: Bool = false
    @Published private(set) var errorText: String? = nil
    @Published private(set) var repeatMode: AudioRepeatMode = .off
    @Published private(set) var playbackRate: Float = 1.0
    @Published private(set) var sleepTimerOption: SleepTimerOption = .off
    @Published private(set) var sleepRemainingSeconds: Int = 0
    @Published private(set) var downloadedSurahProgress: [Int: Double] = [:]
    @Published private(set) var cacheSizeBytes: Int64 = 0
    @Published private(set) var reciter: QuranReciter = .alafasy
    @Published private(set) var activeWordPosition: Int? = nil
    @Published private(set) var activeTimeline: AyahWordTimeline? = nil

    let scrubber = QuranAudioScrubberState()

    var hasActiveTrack: Bool {
        currentSurahNumber != nil && currentAyahNumber != nil
    }

    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?
    private var statusObservation: NSKeyValueObservation?
    private var timeObserverToken: Any?
    private var sleepTask: Task<Void, Never>?
    private var prefetchTask: Task<Void, Never>?
    private var syncCalibrationTask: Task<Void, Never>?
    private weak var repository: QuranRepository?
    private var autoAdvanceSurah: Bool = true
    private var activeLanguage: AppLanguage = .english
    private var commandsConfigured: Bool = false

    private let cacheRootURL: URL = {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("MurattalCache", isDirectory: true)
    }()

    init() {
        Task { await refreshCacheSize() }
    }

    func attach(repository: QuranRepository, reciter: QuranReciter, autoAdvance: Bool, language: AppLanguage = .english) {
        self.repository = repository
        self.reciter = reciter
        self.autoAdvanceSurah = autoAdvance
        self.activeLanguage = language
        configureRemoteCommandsIfNeeded()
    }

    func updatePreferences(reciter newReciter: QuranReciter, autoAdvance: Bool, language: AppLanguage? = nil) {
        self.autoAdvanceSurah = autoAdvance
        if let language { self.activeLanguage = language }
        let changed = (self.reciter != newReciter)
        self.reciter = newReciter
        if changed, let s = currentSurahNumber, let a = currentAyahNumber {
            play(surah: s, ayah: a)
        }
    }

    // MARK: - Playback Controls

    func play(surah: Int, ayah: Int) {
        guard let repo = repository,
              let sObj = repo.surah(surah),
              ayah >= 1 && ayah <= sObj.ayahCount,
              let aObj = repo.ayah(surah: surah, ayah: ayah) else {
            return
        }

        configureAudioSession()
        configureRemoteCommandsIfNeeded()

        currentSurahNumber = surah
        currentAyahNumber = ayah
        errorText = nil
        isBuffering = true
        scrubber.reset()

        // Tier-3 instant phonological timeline so word highlighting begins at millisecond 0!
        let instant = QuranWordSyncEngine.shared.instantTimeline(
            reciter: reciter,
            surah: surah,
            ayah: ayah,
            arabicText: aObj.arabic
        )
        activeTimeline = instant
        activeWordPosition = instant.segments.first?.position
        scrubber.activeWordPosition = instant.segments.first?.position
        scrubber.activeWordFill = 0
        scrubber.durationMs = instant.durationMs

        let currentLang = activeLanguage
        let currentReciter = reciter
        Task {
            await QuranWordByWordService.shared.ensureChapterLoaded(surah: surah, language: currentLang)
        }
        Task {
            await QuranWordSyncEngine.shared.prefetchChapterSegments(reciter: currentReciter, surah: surah)
            guard self.currentSurahNumber == surah, self.currentAyahNumber == ayah, self.reciter == currentReciter else { return }
            let local = self.localCacheURL(reciter: currentReciter, surah: surah, ayah: ayah)
            if FileManager.default.fileExists(atPath: local.path) {
                let upgraded = await QuranWordSyncEngine.shared.buildCalibratedTimeline(
                    reciter: currentReciter,
                    surah: surah,
                    ayah: ayah,
                    arabicText: aObj.arabic,
                    localMP3URL: local,
                    fallbackDurationMs: self.scrubber.durationMs > 200 ? self.scrubber.durationMs : instant.durationMs
                )
                guard self.currentSurahNumber == surah, self.currentAyahNumber == ayah else { return }
                self.activeTimeline = upgraded
                self.updateActiveWordForCurrentTime(self.scrubber.currentTimeMs)
            }
        }

        let localURL = localCacheURL(reciter: reciter, surah: surah, ayah: ayah)
        if FileManager.default.fileExists(atPath: localURL.path) {
            startPlayer(with: localURL, surah: sObj, ayah: ayah)
            scheduleAcousticCalibration(surah: surah, ayah: ayah, arabic: aObj.arabic, localURL: localURL)
        } else if let remoteURL = reciter.audioURL(surah: surah, ayah: ayah) {
            startPlayer(with: remoteURL, surah: sObj, ayah: ayah)
            cacheAndCalibrateInBackground(
                remoteURL: remoteURL,
                localURL: localURL,
                surah: surah,
                ayah: ayah,
                arabic: aObj.arabic
            )
        } else {
            isBuffering = false
            isPlaying = false
            errorText = "Audio URL unavailable."
        }

        prefetchNextAyah(afterSurah: surah, ayah: ayah)
    }

    func seek(to fraction: Double) {
        guard let player, scrubber.durationMs > 100 else { return }
        let clamped = min(0.995, max(0.0, fraction))
        let targetMs = clamped * scrubber.durationMs
        let cmTime = CMTime(seconds: targetMs / 1000.0, preferredTimescale: 600)
        scrubber.currentTimeMs = targetMs
        updateActiveWordForCurrentTime(targetMs)
        player.seek(to: cmTime, toleranceBefore: .zero, toleranceAfter: CMTime(seconds: 0.05, preferredTimescale: 600))
    }

    func seekToWord(position: Int) {
        guard let timeline = activeTimeline,
              let seg = timeline.segments.first(where: { $0.position == position }),
              let player else { return }
        let targetMs = max(0, seg.startMs)
        let cmTime = CMTime(seconds: targetMs / 1000.0, preferredTimescale: 600)
        scrubber.currentTimeMs = targetMs
        activeWordPosition = position
        scrubber.activeWordPosition = position
        scrubber.activeWordFill = 0
        player.seek(to: cmTime, toleranceBefore: .zero, toleranceAfter: CMTime(seconds: 0.04, preferredTimescale: 600))
    }

    func togglePlayPause() {
        guard hasActiveTrack else { return }
        if isPlaying {
            pause()
        } else {
            resume()
        }
    }

    func pause() {
        player?.pause()
        isPlaying = false
        updateNowPlayingInfo()
    }

    func resume() {
        configureAudioSession()
        guard let player else {
            if let s = currentSurahNumber, let a = currentAyahNumber {
                play(surah: s, ayah: a)
            }
            return
        }
        player.playImmediately(atRate: playbackRate)
        isPlaying = true
        updateNowPlayingInfo()
    }

    func stop() {
        tearDownPlayer()
        currentSurahNumber = nil
        currentAyahNumber = nil
        activeWordPosition = nil
        activeTimeline = nil
        scrubber.reset()
        isPlaying = false
        isBuffering = false
        cancelSleepTimer()
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    func nextAyah() {
        guard let repo = repository,
              let s = currentSurahNumber,
              let a = currentAyahNumber,
              let surahObj = repo.surah(s) else { return }

        if a < surahObj.ayahCount {
            play(surah: s, ayah: a + 1)
        } else if repeatMode == .surah {
            play(surah: s, ayah: 1)
        } else if autoAdvanceSurah, let next = repo.nextSurah(after: s) {
            play(surah: next.number, ayah: 1)
        } else {
            pause()
        }
    }

    func previousAyah() {
        guard let repo = repository,
              let s = currentSurahNumber,
              let a = currentAyahNumber else { return }

        if a > 1 {
            play(surah: s, ayah: a - 1)
        } else if let prev = repo.previousSurah(before: s) {
            play(surah: prev.number, ayah: prev.ayahCount)
        } else {
            play(surah: s, ayah: 1)
        }
    }

    func cycleRepeatMode() {
        repeatMode = repeatMode.next
    }

    func setPlaybackRate(_ rate: Float) {
        playbackRate = rate
        if isPlaying {
            player?.rate = rate
        }
        updateNowPlayingInfo()
    }

    // MARK: - Sleep Timer

    func setSleepTimer(_ option: SleepTimerOption) {
        sleepTimerOption = option
        sleepTask?.cancel()
        guard option != .off else {
            sleepRemainingSeconds = 0
            return
        }
        sleepRemainingSeconds = option.rawValue * 60
        sleepTask = Task {
            while sleepRemainingSeconds > 0 && !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                sleepRemainingSeconds -= 1
            }
            if !Task.isCancelled && sleepRemainingSeconds == 0 {
                pause()
                sleepTimerOption = .off
            }
        }
    }

    func cancelSleepTimer() {
        sleepTask?.cancel()
        sleepTimerOption = .off
        sleepRemainingSeconds = 0
    }

    // MARK: - Offline Surah Download & Cache Management

    func isSurahCached(_ surah: Surah, for selectedReciter: QuranReciter? = nil) -> Bool {
        let r = selectedReciter ?? reciter
        guard surah.ayahCount > 0 else { return false }
        let fm = FileManager.default
        let first = localCacheURL(reciter: r, surah: surah.number, ayah: 1)
        let last = localCacheURL(reciter: r, surah: surah.number, ayah: surah.ayahCount)
        return fm.fileExists(atPath: first.path) && fm.fileExists(atPath: last.path)
    }

    func downloadSurah(_ surah: Surah) async {
        let targetReciter = reciter
        let total = surah.ayahCount
        guard total > 0 else { return }
        downloadedSurahProgress[surah.number] = 0.01

        let fm = FileManager.default
        var done = 0
        for ayahNum in 1...total {
            let local = localCacheURL(reciter: targetReciter, surah: surah.number, ayah: ayahNum)
            if fm.fileExists(atPath: local.path) {
                done += 1
                downloadedSurahProgress[surah.number] = Double(done) / Double(total)
                continue
            }
            guard let remote = targetReciter.audioURL(surah: surah.number, ayah: ayahNum) else { continue }
            do {
                let (data, response) = try await URLSession.shared.data(from: remote)
                if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode), data.count > 512 {
                    try fm.createDirectory(at: local.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try data.write(to: local, options: .atomic)
                }
            } catch {
                // Stop gracefully if offline
                break
            }
            done += 1
            downloadedSurahProgress[surah.number] = Double(done) / Double(total)
        }
        await refreshCacheSize()
    }

    func refreshCacheSize() async {
        let root = cacheRootURL
        let size = await Task.detached(priority: .utility) { () -> Int64 in
            let fm = FileManager.default
            guard let enumerator = fm.enumerator(
                at: root,
                includingPropertiesForKeys: [.fileSizeKey],
                options: [.skipsHiddenFiles]
            ) else { return 0 }
            var total: Int64 = 0
            for case let fileURL as URL in enumerator {
                let vals = try? fileURL.resourceValues(forKeys: [.fileSizeKey])
                total += Int64(vals?.fileSize ?? 0)
            }
            return total
        }.value
        cacheSizeBytes = size
    }

    func clearAudioCache() async {
        let root = cacheRootURL
        await Task.detached(priority: .utility) {
            try? FileManager.default.removeItem(at: root)
        }.value
        downloadedSurahProgress.removeAll()
        cacheSizeBytes = 0
    }

    var formattedCacheSize: String {
        if cacheSizeBytes <= 0 { return "0 MB" }
        let mb = Double(cacheSizeBytes) / (1024.0 * 1024.0)
        if mb < 1.0 {
            return String(format: "%.0f KB", Double(cacheSizeBytes) / 1024.0)
        }
        return String(format: "%.1f MB", mb)
    }

    // MARK: - Internal AVPlayer Setup

    private func startPlayer(with url: URL, surah: Surah, ayah: Int) {
        tearDownPlayer()

        let item = AVPlayerItem(url: url)
        let newPlayer = AVPlayer(playerItem: item)
        newPlayer.automaticallyWaitsToMinimizeStalling = true
        self.player = newPlayer

        statusObservation = item.observe(\.status, options: [.new]) { [weak self] observed, _ in
            Task { @MainActor in
                guard let self else { return }
                switch observed.status {
                case .readyToPlay:
                    self.isBuffering = false
                    self.errorText = nil
                    let secs = CMTimeGetSeconds(observed.duration)
                    if secs.isFinite && secs > 0.2 {
                        let durMs = secs * 1000.0
                        self.scrubber.durationMs = durMs
                        if let tl = self.activeTimeline, tl.source == .phonologicalInstant,
                           let aObj = self.repository?.ayah(surah: surah.number, ayah: ayah) {
                            let refreshed = QuranWordSyncEngine.shared.instantTimeline(
                                reciter: self.reciter,
                                surah: surah.number,
                                ayah: ayah,
                                arabicText: aObj.arabic,
                                durationMs: durMs
                            )
                            self.activeTimeline = refreshed
                        }
                    }
                case .failed:
                    self.isBuffering = false
                    self.isPlaying = false
                    self.errorText = "Unable to stream recitation audio."
                default:
                    break
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleTrackFinished()
            }
        }

        // High-precision 60Hz periodic observer: writes continuous ms into isolated scrubber state,
        // and ONLY publishes `activeWordPosition` when the active integer word index actually changes!
        let interval = CMTime(value: 1, timescale: 60)
        timeObserverToken = newPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] cmTime in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let secs = CMTimeGetSeconds(cmTime)
                guard secs.isFinite && secs >= 0 else { return }
                let ms = secs * 1000.0
                self.scrubber.currentTimeMs = ms
                if let itemDur = self.player?.currentItem?.duration {
                    let durSecs = CMTimeGetSeconds(itemDur)
                    if durSecs.isFinite && durSecs > 0.2 && abs(durSecs * 1000.0 - self.scrubber.durationMs) > 60 {
                        self.scrubber.durationMs = durSecs * 1000.0
                    }
                }
                self.updateActiveWordForCurrentTime(ms)
            }
        }

        newPlayer.playImmediately(atRate: playbackRate)
        isPlaying = true
        updateNowPlayingInfo(surah: surah, ayah: ayah)
    }

    private func updateActiveWordForCurrentTime(_ timeMs: Double) {
        guard let timeline = activeTimeline else { return }
        guard let (nextPos, nextFill) = QuranWordSyncEngine.wordProgress(at: timeMs, in: timeline) else { return }
        if activeWordPosition != nextPos {
            activeWordPosition = nextPos
        }
        if scrubber.activeWordPosition != nextPos || abs(scrubber.activeWordFill - nextFill) >= 0.012 {
            scrubber.activeWordPosition = nextPos
            scrubber.activeWordFill = nextFill
        }
    }

    private func scheduleAcousticCalibration(surah: Int, ayah: Int, arabic: String, localURL: URL) {
        syncCalibrationTask?.cancel()
        let currentReciter = reciter
        let fallbackMs = max(2000, scrubber.durationMs)
        syncCalibrationTask = Task {
            let calibrated = await QuranWordSyncEngine.shared.buildCalibratedTimeline(
                reciter: currentReciter,
                surah: surah,
                ayah: ayah,
                arabicText: arabic,
                localMP3URL: localURL,
                fallbackDurationMs: fallbackMs
            )
            guard !Task.isCancelled,
                  self.currentSurahNumber == surah,
                  self.currentAyahNumber == ayah,
                  self.reciter == currentReciter else { return }
            self.activeTimeline = calibrated
            if calibrated.durationMs > 200 {
                self.scrubber.durationMs = calibrated.durationMs
            }
            self.updateActiveWordForCurrentTime(self.scrubber.currentTimeMs)
        }
    }

    private func handleTrackFinished() {
        guard let s = currentSurahNumber, let a = currentAyahNumber else { return }
        switch repeatMode {
        case .ayah:
            play(surah: s, ayah: a)
        case .off, .surah:
            nextAyah()
        }
    }

    private func tearDownPlayer() {
        syncCalibrationTask?.cancel()
        syncCalibrationTask = nil
        if let token = timeObserverToken, let p = player {
            p.removeTimeObserver(token)
        }
        timeObserverToken = nil
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
        statusObservation?.invalidate()
        statusObservation = nil
        player?.pause()
        player = nil
    }

    private func localCacheURL(reciter: QuranReciter, surah: Int, ayah: Int) -> URL {
        cacheRootURL
            .appendingPathComponent(reciter.folderName, isDirectory: true)
            .appendingPathComponent(reciter.cacheFileName(surah: surah, ayah: ayah))
    }

    private func cacheAndCalibrateInBackground(
        remoteURL: URL,
        localURL: URL,
        surah: Int,
        ayah: Int,
        arabic: String
    ) {
        let fm = FileManager.default
        if fm.fileExists(atPath: localURL.path) {
            scheduleAcousticCalibration(surah: surah, ayah: ayah, arabic: arabic, localURL: localURL)
            return
        }
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let (data, response) = try? await URLSession.shared.data(from: remoteURL),
                  let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  data.count > 512 else { return }
            try? fm.createDirectory(at: localURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: localURL, options: .atomic)
            await self?.refreshCacheSize()
            await MainActor.run {
                guard let self,
                      self.currentSurahNumber == surah,
                      self.currentAyahNumber == ayah else { return }
                self.scheduleAcousticCalibration(surah: surah, ayah: ayah, arabic: arabic, localURL: localURL)
            }
        }
    }

    private func prefetchNextAyah(afterSurah s: Int, ayah a: Int) {
        prefetchTask?.cancel()
        guard let repo = repository, let surahObj = repo.surah(s) else { return }
        let nextPair: (Int, Int)? = {
            if a < surahObj.ayahCount { return (s, a + 1) }
            if autoAdvanceSurah, let next = repo.nextSurah(after: s) { return (next.number, 1) }
            return nil
        }()
        guard let (ns, na) = nextPair else { return }
        let local = localCacheURL(reciter: reciter, surah: ns, ayah: na)
        guard !FileManager.default.fileExists(atPath: local.path),
              let remote = reciter.audioURL(surah: ns, ayah: na) else { return }
        prefetchTask = Task.detached(priority: .background) {
            guard let (data, response) = try? await URLSession.shared.data(from: remote),
                  let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  data.count > 512 else { return }
            try? FileManager.default.createDirectory(at: local.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: local, options: .atomic)
        }
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.allowAirPlay, .allowBluetoothA2DP])
        try? session.setActive(true)
    }

    private func configureRemoteCommandsIfNeeded() {
        guard !commandsConfigured else { return }
        commandsConfigured = true
        let cc = MPRemoteCommandCenter.shared()

        cc.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.resume() }
            return .success
        }
        cc.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }
        cc.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.nextAyah() }
            return .success
        }
        cc.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previousAyah() }
            return .success
        }
    }

    private func updateNowPlayingInfo(surah: Surah? = nil, ayah: Int? = nil) {
        let sNum = surah?.number ?? currentSurahNumber
        let aNum = ayah ?? currentAyahNumber
        guard let sNum, let aNum else { return }
        let titleSurah = surah?.name ?? repository?.surah(sNum)?.name ?? "Surah \(sNum)"
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: "\(titleSurah) · Ayat \(aNum)",
            MPMediaItemPropertyArtist: reciter.name,
            MPMediaItemPropertyAlbumTitle: "Al-Qur'an",
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? playbackRate : 0.0
        ]
    }
}
