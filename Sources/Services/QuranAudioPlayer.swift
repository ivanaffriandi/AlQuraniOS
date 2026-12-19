import Foundation
import AVFoundation
import MediaPlayer
import Combine

// MARK: - Native Background Murattal Audio Engine (Streaming + Offline Cache + Lock Screen Controls)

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

    var hasActiveTrack: Bool {
        currentSurahNumber != nil && currentAyahNumber != nil
    }

    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?
    private var statusObservation: NSKeyValueObservation?
    private var sleepTask: Task<Void, Never>?
    private var prefetchTask: Task<Void, Never>?
    private weak var repository: QuranRepository?
    private var autoAdvanceSurah: Bool = true
    private var commandsConfigured: Bool = false

    private let cacheRootURL: URL = {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("MurattalCache", isDirectory: true)
    }()

    init() {
        Task { await refreshCacheSize() }
    }

    func attach(repository: QuranRepository, reciter: QuranReciter, autoAdvance: Bool) {
        self.repository = repository
        self.reciter = reciter
        self.autoAdvanceSurah = autoAdvance
        configureRemoteCommandsIfNeeded()
    }

    func updatePreferences(reciter newReciter: QuranReciter, autoAdvance: Bool) {
        self.autoAdvanceSurah = autoAdvance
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
              ayah >= 1 && ayah <= sObj.ayahCount else {
            return
        }

        configureAudioSession()
        configureRemoteCommandsIfNeeded()

        currentSurahNumber = surah
        currentAyahNumber = ayah
        errorText = nil
        isBuffering = true

        let localURL = localCacheURL(reciter: reciter, surah: surah, ayah: ayah)
        if FileManager.default.fileExists(atPath: localURL.path) {
            startPlayer(with: localURL, surah: sObj, ayah: ayah)
        } else if let remoteURL = reciter.audioURL(surah: surah, ayah: ayah) {
            startPlayer(with: remoteURL, surah: sObj, ayah: ayah)
            cacheInBackground(remoteURL: remoteURL, localURL: localURL)
        } else {
            isBuffering = false
            isPlaying = false
            errorText = "URL audio tidak tersedia."
        }

        prefetchNextAyah(afterSurah: surah, ayah: ayah)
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
        player.play()
        player.rate = playbackRate
        isPlaying = true
        updateNowPlayingInfo()
    }

    func stop() {
        tearDownPlayer()
        currentSurahNumber = nil
        currentAyahNumber = nil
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
                case .failed:
                    self.isBuffering = false
                    self.isPlaying = false
                    self.errorText = "Periksa koneksi internet untuk memutar audio."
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

        newPlayer.play()
        newPlayer.rate = playbackRate
        isPlaying = true
        updateNowPlayingInfo(surah: surah, ayah: ayah)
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

    private func cacheInBackground(remoteURL: URL, localURL: URL) {
        let fm = FileManager.default
        if fm.fileExists(atPath: localURL.path) { return }
        Task.detached(priority: .utility) { [weak self] in
            guard let (data, response) = try? await URLSession.shared.data(from: remoteURL),
                  let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  data.count > 512 else { return }
            try? fm.createDirectory(at: localURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: localURL, options: .atomic)
            await self?.refreshCacheSize()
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
