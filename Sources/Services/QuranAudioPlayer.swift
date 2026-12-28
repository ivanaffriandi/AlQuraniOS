import Foundation
import SwiftUI
import UIKit
import AVFoundation
import MediaPlayer
import Combine

extension Notification.Name {
    static let quranHifzModeDidActivate = Notification.Name("quran.hifzModeDidActivate")
}

// MARK: - Isolated High-Frequency Scrubber, Active-Verse, Home-Badge & Word-Sync States (Prevents Full-App & Full-Reader Re-Renders!)

@MainActor
final class QuranHomeAudioState: ObservableObject {
    static let shared = QuranHomeAudioState()

    @Published private(set) var playingSurahNumber: Int? = nil
    @Published private(set) var activeSurahNumber: Int? = nil
    @Published private(set) var hasActiveTrack: Bool = false
    @Published private(set) var isPlaying: Bool = false

    func sync(surah: Int?, ayah: Int?, isPlaying nextPlaying: Bool, isBuffering nextBuffering: Bool) {
        let hasTrack = (surah != nil && ayah != nil)
        let nextPlayingSurah = (hasTrack && nextPlaying) ? surah : nil
        let nextActiveSurah = (hasTrack && (nextPlaying || nextBuffering)) ? surah : nil
        if hasActiveTrack != hasTrack { hasActiveTrack = hasTrack }
        if isPlaying != nextPlaying { isPlaying = nextPlaying }
        if playingSurahNumber != nextPlayingSurah { playingSurahNumber = nextPlayingSurah }
        if activeSurahNumber != nextActiveSurah { activeSurahNumber = nextActiveSurah }
    }
}

private struct QuranAudioPlayerReferenceKey: EnvironmentKey {
    static let defaultValue: QuranAudioPlayer? = nil
}

extension EnvironmentValues {
    /// Non-subscribing reference to `QuranAudioPlayer` so container views (`AlQuranRootView`, `QuranHomeView`, `SurahReaderView`)
    /// can invoke playback actions without subscribing their `body` to `QuranAudioPlayer.objectWillChange`.
    var quranAudioRef: QuranAudioPlayer? {
        get { self[QuranAudioPlayerReferenceKey.self] }
        set { self[QuranAudioPlayerReferenceKey.self] = newValue }
    }
}

@MainActor
final class QuranActiveVerseState: ObservableObject {
    @Published private(set) var surahNumber: Int? = nil
    @Published private(set) var ayahNumber: Int? = nil
    @Published private(set) var isBismillahPrelude: Bool = false
    /// Increments strictly when playback advances from one verse to another (track finish or explicit skip),
    /// never on Play, Pause, Resume, or Stop — locking scroll offset rock-solid when toggling audio.
    @Published private(set) var autoAdvanceTick: UInt64 = 0

    var hasActiveTrack: Bool {
        surahNumber != nil && ayahNumber != nil
    }

    func sync(surah: Int?, ayah: Int?, bismillah: Bool, isAutoAdvance: Bool = false) {
        if surahNumber != surah { surahNumber = surah }
        if ayahNumber != ayah { ayahNumber = ayah }
        if isBismillahPrelude != bismillah { isBismillahPrelude = bismillah }
        if isAutoAdvance { autoAdvanceTick &+= 1 }
    }
}

@MainActor
final class QuranWordSyncState: ObservableObject {
    @Published var activeWordPosition: Int? = nil
}

@MainActor
final class QuranAudioScrubberState: ObservableObject {
    @Published var currentTimeMs: Double = 0
    @Published var durationMs: Double = 0
    @Published var activeWordPosition: Int? = nil
    @Published var activeWordFill: Double = 0
    @Published private(set) var isActivelyAdvancing: Bool = false
    fileprivate(set) var rawTimeMs: Double = 0
    fileprivate(set) var rawTimeAnchorUptime: TimeInterval = 0
    fileprivate(set) var liveRate: Double = 0 {
        didSet {
            let nextAdvancing = (liveRate > 0.01)
            if isActivelyAdvancing != nextAdvancing {
                isActivelyAdvancing = nextAdvancing
            }
        }
    }
    fileprivate(set) var activeWordStartMs: Double = 0
    fileprivate(set) var activeWordEndMs: Double = 0

    var progress: Double {
        guard durationMs > 1 else { return 0 }
        return min(1.0, max(0.0, currentTimeMs / durationMs))
    }

    func interpolatedLiveTimeMs(at uptime: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Double {
        let dt = liveRate > 0.01 ? min(0.55, max(0.0, uptime - rawTimeAnchorUptime)) : 0.0
        let est = rawTimeMs + dt * 1000.0 * liveRate
        if durationMs > 50 {
            return min(durationMs, max(0.0, est))
        }
        return max(0.0, est)
    }

    func interpolatedActiveWordFill(at uptime: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Double {
        let span = activeWordEndMs - activeWordStartMs
        if span > 25.0 && liveRate > 0.01 {
            let liveMs = interpolatedLiveTimeMs(at: uptime)
            return min(1.0, max(0.0, (liveMs - activeWordStartMs) / span))
        }
        return min(1.0, max(0.0, activeWordFill))
    }

    /// Smooth C1 ease-in / cruise / ease-out envelope so flowing text starts and lands gently without robotic stiffness.
    private static func gentleCruiseCurve(_ u: Double) -> Double {
        let x = min(1.0, max(0.0, u))
        let e = 0.08
        let v = 1.0 / (1.0 - e)
        if x < e {
            return 0.5 * v * (x * x) / e
        } else if x > 1.0 - e {
            let d = 1.0 - x
            return 1.0 - 0.5 * v * (d * d) / e
        } else {
            return v * (x - 0.5 * e)
        }
    }

    /// Continuous 120Hz RTL reading-point fraction in [0, 1] (0 = right edge of word 1, 1 = left edge of final word).
    func arabicReadingPointFraction(
        totalWordCount: Int,
        at uptime: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> Double {
        let hasValidDuration = (durationMs > 120)
        let rawTimeProg: Double = {
            guard hasValidDuration else { return 0 }
            let estMs = interpolatedLiveTimeMs(at: uptime)
            let leadIn = min(75.0, durationMs * 0.025)
            let tailHold = min(115.0, durationMs * 0.038)
            let span = max(180.0, durationMs - leadIn - tailHold)
            return min(1.0, max(0.0, (estMs - leadIn) / span))
        }()

        if totalWordCount > 1, let pos = activeWordPosition {
            let clampedPos = min(totalWordCount, max(1, pos))
            let subFill = interpolatedActiveWordFill(at: uptime)
            let wordProg = min(1.0, max(0.0, (Double(clampedPos - 1) + subFill) / Double(totalWordCount)))
            if hasValidDuration {
                let blended = min(1.0, max(0.0, 0.68 * wordProg + 0.32 * rawTimeProg))
                return Self.gentleCruiseCurve(blended)
            }
            return Self.gentleCruiseCurve(wordProg)
        }

        return hasValidDuration ? Self.gentleCruiseCurve(rawTimeProg) : 0.0
    }

    func smoothFlowProgress(
        isTranslation: Bool,
        totalWordCount: Int = 0,
        at uptime: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> Double {
        return arabicReadingPointFraction(totalWordCount: isTranslation ? 0 : totalWordCount, at: uptime)
    }

    func reset() {
        rawTimeMs = 0
        rawTimeAnchorUptime = ProcessInfo.processInfo.systemUptime
        liveRate = 0
        activeWordStartMs = 0
        activeWordEndMs = 0
        currentTimeMs = 0
        durationMs = 0
        activeWordPosition = nil
        activeWordFill = 0
    }
}

struct ReciterOfflineDownloadState: Equatable, Sendable {
    var isDownloading: Bool
    var completedSurahs: Int
    var currentSurahNumber: Int
    var fraction: Double
}

// MARK: - Native Background Murattal Audio Engine (Online Streaming by Default + Explicit Offline Downloads + Millisecond Word Sync)

@MainActor
final class QuranAudioPlayer: ObservableObject {
    @Published private(set) var currentSurahNumber: Int? = nil
    @Published private(set) var currentAyahNumber: Int? = nil
    @Published private(set) var isPlayingBismillahPrelude: Bool = false
    @Published private(set) var isPlaying: Bool = false
    @Published private(set) var isBuffering: Bool = false
    @Published private(set) var errorText: String? = nil
    @Published private(set) var repeatMode: AudioRepeatMode = .off
    @Published private(set) var playbackRate: Float = 1.0
    @Published private(set) var sleepTimerOption: SleepTimerOption = .off
    private(set) var sleepRemainingSeconds: Int = 0
    @Published private(set) var reciter: QuranReciter = .alafasy
    @Published private(set) var previewingReciter: QuranReciter? = nil
    private var samplePreviewPlayer: AVPlayer? = nil
    private var samplePreviewEndObserver: NSObjectProtocol? = nil

    // Isolated active-verse observer for SurahReaderView lists (zero re-renders on Pause/Resume/Buffering/Downloads!)
    let activeVerse = QuranActiveVerseState()
    // Isolated coarse Surah-level observer for Root TabView, Home Surah List, and Smart Bottom Clearance (0 emissions across 286 verse advances!)
    let homeState = QuranHomeAudioState.shared

    // Isolated from QuranAudioPlayer.objectWillChange so scrolling 286 verses never stutters during word sync!
    let wordSync = QuranWordSyncState()
    var activeWordPosition: Int? {
        get { wordSync.activeWordPosition }
        set {
            if wordSync.activeWordPosition != newValue {
                wordSync.activeWordPosition = newValue
            }
        }
    }
    private var activeTimeline: AyahWordTimeline? = nil

    // Explicit Offline Download Manager State (Per-Surah & Per-Reciter)
    @Published private(set) var reciterDownloads: [QuranReciter: ReciterOfflineDownloadState] = [:]
    @Published private(set) var surahDownloadProgress: [String: Double] = [:]
    @Published private(set) var downloadedSurahsByReciter: [QuranReciter: Set<Int>] = [:]
    @Published private(set) var bytesByReciter: [QuranReciter: Int64] = [:]
    @Published private(set) var cacheSizeBytes: Int64 = 0

    let scrubber = QuranAudioScrubberState()

    var hasActiveTrack: Bool {
        currentSurahNumber != nil && currentAyahNumber != nil
    }

    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?
    private var statusObservation: NSKeyValueObservation?
    private var timeObserverToken: Any?
    private var sleepTask: Task<Void, Never>?
    private var playSetupTask: Task<Void, Never>?
    private var syncCalibrationTask: Task<Void, Never>?
    private var nextAssetPrewarmTask: Task<Void, Never>?
    private var prewarmedAssetEntry: (url: URL, asset: AVURLAsset)? = nil
    private var reciterDownloadTasks: [QuranReciter: Task<Void, Never>] = [:]
    private var surahDownloadTasks: [String: Task<Void, Never>] = [:]
    private var playGeneration: UInt64 = 0
    private weak var repository: QuranRepository?
    private var autoAdvanceSurah: Bool = true
    private var activeLanguage: AppLanguage = .english
    private var useTranslatedSurahNames: Bool = false
    private var commandsConfigured: Bool = false
    private var audioSessionObserversConfigured: Bool = false
    private var isAudioSessionConfiguredAndActive: Bool = false
    private var hasLoadedOfflineInventory: Bool = false
    private var isPendingAutoAdvanceTransition: Bool = false
    private var didDismissLiveActivitiesForSession: Bool = false
    private static let audioSessionQueue = DispatchQueue(label: "com.ivanaffriandi.alquran.audiosession", qos: .userInitiated)
    private static let nowPlayingQueue = DispatchQueue(label: "com.ivanaffriandi.alquran.nowplaying", qos: .utility)
    private var interruptionObserver: NSObjectProtocol?
    private var routeChangeObserver: NSObjectProtocol?
    private var mediaResetObserver: NSObjectProtocol?
    private var hifzLockObserver: NSObjectProtocol?

    var isLockedByHifzMode: Bool {
        let raw = UserDefaults.standard.string(forKey: "alquran.hifzBlurMode") ?? ""
        return (HifzBlurMode(rawValue: raw) ?? .off).isActive
    }

    private func syncHomeAudioState() {
        homeState.sync(
            surah: currentSurahNumber,
            ayah: currentAyahNumber,
            isPlaying: isPlaying,
            isBuffering: isBuffering
        )
    }

    private func setActiveTrackState(surah: Int?, ayah: Int?, bismillah: Bool, isAutoAdvance: Bool = false) {
        if currentSurahNumber != surah { currentSurahNumber = surah }
        if currentAyahNumber != ayah { currentAyahNumber = ayah }
        if isPlayingBismillahPrelude != bismillah { isPlayingBismillahPrelude = bismillah }
        activeVerse.sync(surah: surah, ayah: ayah, bismillah: bismillah, isAutoAdvance: isAutoAdvance)
        syncHomeAudioState()
    }

    private func setPlayingState(_ next: Bool) {
        if isPlaying != next {
            isPlaying = next
            syncHomeAudioState()
        }
    }

    private func setBufferingState(_ next: Bool) {
        if isBuffering != next {
            isBuffering = next
            syncHomeAudioState()
        }
    }

    // Persistent Offline Audio Vault in Application Support (Never silently filled during online streaming; never randomly purged by OS!)
    private let offlineVaultRootURL: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("OfflineMurattal", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    // Legacy cache folder (cleaned up once so old implicit cache doesn't waste user storage)
    private let legacyImplicitCacheURL: URL = {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("MurattalCache", isDirectory: true)
    }()

    init() {
        let legacy = legacyImplicitCacheURL
        Task.detached(priority: .utility) {
            if FileManager.default.fileExists(atPath: legacy.path) {
                try? FileManager.default.removeItem(at: legacy)
            }
        }
        hifzLockObserver = NotificationCenter.default.addObserver(
            forName: .quranHifzModeDidActivate,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.stopReciterSamplePreview()
                if self.hasActiveTrack || self.isPlaying || self.isBuffering {
                    self.stop()
                }
            }
        }
    }

    func attach(
        repository: QuranRepository,
        reciter: QuranReciter,
        autoAdvance: Bool,
        language: AppLanguage = .english,
        useTranslatedNames: Bool = false
    ) {
        self.repository = repository
        self.reciter = reciter
        self.autoAdvanceSurah = autoAdvance
        self.activeLanguage = language
        self.useTranslatedSurahNames = useTranslatedNames
        configureRemoteCommandsIfNeeded()
        Task { await refreshOfflineInventory() }
    }

    #if targetEnvironment(simulator)
    func seedSimulatorShowcasePlayback(
        repository repo: QuranRepository,
        surah: Int,
        ayah: Int,
        wordPosition: Int = 3,
        wordFill: Double = 0.64,
        language: AppLanguage = .english
    ) async {
        self.repository = repo
        self.activeLanguage = language
        guard let aObj = repo.ayah(surah: surah, ayah: ayah) else { return }
        await QuranWordByWordService.shared.ensureChapterLoaded(surah: surah, language: language)
        playSetupTask?.cancel()
        syncCalibrationTask?.cancel()
        tearDownPlayer()
        setActiveTrackState(surah: surah, ayah: ayah, bismillah: false, isAutoAdvance: false)
        setPlayingState(true)
        setBufferingState(false)
        errorText = nil
        scrubber.reset()

        let seed = QuranWordSyncEngine.shared.instantTimeline(
            reciter: reciter,
            surah: surah,
            ayah: ayah,
            arabicText: aObj.arabic
        )
        activeTimeline = seed
        let clampedPos = min(max(1, wordPosition), max(1, seed.segments.count))
        activeWordPosition = clampedPos
        scrubber.durationMs = max(1200, seed.durationMs)
        if let seg = seed.segments.first(where: { $0.position == clampedPos }) {
            let midMs = seg.startMs + max(40.0, seg.endMs - seg.startMs) * wordFill
            scrubber.rawTimeMs = midMs
            scrubber.rawTimeAnchorUptime = ProcessInfo.processInfo.systemUptime
            scrubber.liveRate = 0
            scrubber.activeWordStartMs = seg.startMs
            scrubber.activeWordEndMs = seg.endMs
            scrubber.currentTimeMs = midMs
        } else {
            let midMs = scrubber.durationMs * 0.45
            scrubber.rawTimeMs = midMs
            scrubber.currentTimeMs = midMs
        }
        scrubber.activeWordPosition = clampedPos
        scrubber.activeWordFill = wordFill
    }
    #endif

    func updatePreferences(
        reciter newReciter: QuranReciter,
        autoAdvance: Bool,
        language: AppLanguage? = nil,
        useTranslatedNames: Bool? = nil
    ) {
        self.autoAdvanceSurah = autoAdvance
        var metadataChanged = false
        if let language, self.activeLanguage != language {
            self.activeLanguage = language
            metadataChanged = true
        }
        if let useTranslatedNames, self.useTranslatedSurahNames != useTranslatedNames {
            self.useTranslatedSurahNames = useTranslatedNames
            metadataChanged = true
        }
        let reciterChanged = (self.reciter != newReciter)
        self.reciter = newReciter
        if reciterChanged, let s = currentSurahNumber, let a = currentAyahNumber {
            if isPlayingBismillahPrelude {
                playFromBismillah(surah: s)
            } else {
                play(surah: s, ayah: a)
            }
        } else if metadataChanged, hasActiveTrack {
            updateNowPlayingInfo()
        }
    }

    // MARK: - Playback Controls (Online Streaming by Default; Offline Instant Playback When Downloaded!)

    /// Recites the Surah's opening Bismillah (`001001.mp3`) first, then seamlessly continues into Ayah 1, 2, ... of `surah`.
    func playFromBismillah(surah: Int) {
        guard !isLockedByHifzMode else {
            if hasActiveTrack || isPlaying || isBuffering { stop() }
            return
        }
        guard let repo = repository,
              let sObj = repo.surah(surah) else {
            return
        }
        // Surah 1 (Al-Fatihah: Ayah 1 is already Bismillah) & Surah 9 (At-Tawbah: no Bismillah) play Ayah 1 directly.
        guard sObj.showHeaderBismillah,
              let bismillahAyah = repo.ayah(surah: 1, ayah: 1) else {
            if isPlayingBismillahPrelude { isPlayingBismillahPrelude = false }
            play(surah: surah, ayah: 1)
            return
        }

        let isAutoAdv = isPendingAutoAdvanceTransition
        isPendingAutoAdvanceTransition = false

        stopReciterSamplePreview()
        playSetupTask?.cancel()
        playSetupTask = nil
        syncCalibrationTask?.cancel()
        suspendActiveItemForTransition()
        playGeneration &+= 1
        let gen = playGeneration

        configureAudioSessionAsync()
        configureRemoteCommandsIfNeeded()

        setActiveTrackState(surah: surah, ayah: 1, bismillah: true, isAutoAdvance: isAutoAdv)
        if errorText != nil { errorText = nil }
        setPlayingState(true)
        setBufferingState(true)
        scrubber.reset()

        let seed = QuranWordSyncEngine.shared.instantTimeline(
            reciter: reciter,
            surah: 1,
            ayah: 1,
            arabicText: bismillahAyah.arabic
        )
        activeTimeline = seed
        activeWordPosition = seed.segments.first?.position
        scrubber.activeWordPosition = seed.segments.first?.position
        scrubber.activeWordFill = 0
        scrubber.durationMs = seed.durationMs

        let currentLang = activeLanguage
        let currentReciter = reciter
        Task {
            await QuranWordByWordService.shared.ensureChapterLoaded(surah: 1, language: currentLang)
            await QuranWordByWordService.shared.ensureChapterLoaded(surah: surah, language: currentLang)
            await QuranWordSyncEngine.shared.prefetchChapterSegments(reciter: currentReciter, surah: surah)
        }

        let offlineURL = localOfflineURL(reciter: currentReciter, surah: 1, ayah: 1)
        playSetupTask = Task { @MainActor in
            let hasOfflineFile = await Task.detached(priority: .userInitiated) {
                FileManager.default.fileExists(atPath: offlineURL.path)
            }.value
            guard !Task.isCancelled,
                  self.playGeneration == gen,
                  self.currentSurahNumber == surah,
                  self.isPlayingBismillahPrelude,
                  self.reciter == currentReciter else { return }

            if hasOfflineFile {
                await self.startPlayerAsync(
                    with: offlineURL,
                    surah: sObj,
                    ayah: 1,
                    sourceAudioSurah: 1,
                    sourceAudioAyah: 1,
                    generation: gen
                )
                guard !Task.isCancelled, self.playGeneration == gen else { return }
                self.scheduleAcousticCalibration(
                    surah: surah,
                    ayah: 1,
                    sourceAudioSurah: 1,
                    sourceAudioAyah: 1,
                    expectBismillahPrelude: true,
                    arabic: bismillahAyah.arabic,
                    localURL: offlineURL,
                    generation: gen
                )
                Task {
                    await QuranWordSyncEngine.shared.prefetchChapterSegments(reciter: currentReciter, surah: 1)
                    guard self.playGeneration == gen,
                          self.currentSurahNumber == surah,
                          self.isPlayingBismillahPrelude,
                          self.reciter == currentReciter else { return }
                    let upgraded = await QuranWordSyncEngine.shared.buildCalibratedTimeline(
                        reciter: currentReciter,
                        surah: 1,
                        ayah: 1,
                        arabicText: bismillahAyah.arabic,
                        localMP3URL: offlineURL,
                        fallbackDurationMs: max(1200, self.scrubber.durationMs)
                    )
                    guard self.playGeneration == gen, self.isPlayingBismillahPrelude else { return }
                    self.activeTimeline = upgraded
                    self.updateActiveWordForCurrentTime(self.scrubber.rawTimeMs)
                }
                return
            }

            // Start streaming MP3 immediately without blocking on chapter word-timing JSON HTTP fetch!
            Task { @MainActor [weak self] in
                await QuranWordSyncEngine.shared.prefetchChapterSegments(reciter: currentReciter, surah: 1)
                guard let self,
                      self.playGeneration == gen,
                      self.currentSurahNumber == surah,
                      self.isPlayingBismillahPrelude,
                      self.reciter == currentReciter else { return }
                let exactTimeline = QuranWordSyncEngine.shared.instantTimeline(
                    reciter: currentReciter,
                    surah: 1,
                    ayah: 1,
                    arabicText: bismillahAyah.arabic,
                    durationMs: self.scrubber.durationMs > 250 ? self.scrubber.durationMs : nil
                )
                if self.activeTimeline?.source != .acousticProsodicDSP {
                    self.activeTimeline = exactTimeline
                    self.updateActiveWordForCurrentTime(self.scrubber.rawTimeMs)
                }
            }

            if let streamURL = QuranWordSyncEngine.shared.alignedRemoteAudioURL(
                reciter: currentReciter,
                surah: 1,
                ayah: 1
            ) {
                await self.startPlayerAsync(
                    with: streamURL,
                    surah: sObj,
                    ayah: 1,
                    sourceAudioSurah: 1,
                    sourceAudioAyah: 1,
                    generation: gen
                )
            } else {
                self.isPendingAutoAdvanceTransition = isAutoAdv
                self.play(surah: surah, ayah: 1)
            }
        }
    }

    func play(surah: Int, ayah: Int) {
        guard !isLockedByHifzMode else {
            if hasActiveTrack || isPlaying || isBuffering { stop() }
            return
        }
        guard let repo = repository,
              let sObj = repo.surah(surah),
              ayah >= 1 && ayah <= sObj.ayahCount,
              let aObj = repo.ayah(surah: surah, ayah: ayah) else {
            return
        }

        let isAutoAdv = isPendingAutoAdvanceTransition
        isPendingAutoAdvanceTransition = false

        stopReciterSamplePreview()
        playSetupTask?.cancel()
        playSetupTask = nil
        syncCalibrationTask?.cancel()
        suspendActiveItemForTransition()
        playGeneration &+= 1
        let gen = playGeneration

        configureAudioSessionAsync()
        configureRemoteCommandsIfNeeded()

        setActiveTrackState(surah: surah, ayah: ayah, bismillah: false, isAutoAdvance: isAutoAdv)
        if errorText != nil { errorText = nil }
        setPlayingState(true)
        setBufferingState(true)
        scrubber.reset()

        // Seed immediate timeline (uses cached forced-alignment segments if already fetched, else Tajwid prosody)
        let seed = QuranWordSyncEngine.shared.instantTimeline(
            reciter: reciter,
            surah: surah,
            ayah: ayah,
            arabicText: aObj.arabic
        )
        activeTimeline = seed
        activeWordPosition = seed.segments.first?.position
        scrubber.activeWordPosition = seed.segments.first?.position
        scrubber.activeWordFill = 0
        scrubber.durationMs = seed.durationMs

        let currentLang = activeLanguage
        let currentReciter = reciter
        Task {
            await QuranWordByWordService.shared.ensureChapterLoaded(surah: surah, language: currentLang)
        }

        let offlineURL = localOfflineURL(reciter: currentReciter, surah: surah, ayah: ayah)
        playSetupTask = Task { @MainActor in
            let hasOfflineFile = await Task.detached(priority: .userInitiated) {
                FileManager.default.fileExists(atPath: offlineURL.path)
            }.value
            guard !Task.isCancelled,
                  self.playGeneration == gen,
                  self.currentSurahNumber == surah,
                  self.currentAyahNumber == ayah,
                  self.reciter == currentReciter else { return }

            if hasOfflineFile {
                // 1. Explicitly Downloaded Offline Playback (0 network needed, prepared off main thread!)
                await self.startPlayerAsync(with: offlineURL, surah: sObj, ayah: ayah, generation: gen)
                guard !Task.isCancelled, self.playGeneration == gen else { return }
                self.scheduleAcousticCalibration(surah: surah, ayah: ayah, arabic: aObj.arabic, localURL: offlineURL, generation: gen)
                Task {
                    await QuranWordSyncEngine.shared.prefetchChapterSegments(reciter: currentReciter, surah: surah)
                    guard self.playGeneration == gen,
                          self.currentSurahNumber == surah,
                          self.currentAyahNumber == ayah,
                          self.reciter == currentReciter else { return }
                    let upgraded = await QuranWordSyncEngine.shared.buildCalibratedTimeline(
                        reciter: currentReciter,
                        surah: surah,
                        ayah: ayah,
                        arabicText: aObj.arabic,
                        localMP3URL: offlineURL,
                        fallbackDurationMs: max(1200, self.scrubber.durationMs)
                    )
                    guard self.playGeneration == gen else { return }
                    self.activeTimeline = upgraded
                    self.updateActiveWordForCurrentTime(self.scrubber.rawTimeMs)
                }
                return
            }

            // 2. Pure Online Streaming — launch MP3 stream IMMEDIATELY (0ms block on JSON!) while word-timing segments fetch concurrently!
            Task { @MainActor [weak self] in
                await QuranWordSyncEngine.shared.prefetchChapterSegments(reciter: currentReciter, surah: surah)
                guard let self,
                      self.playGeneration == gen,
                      self.currentSurahNumber == surah,
                      self.currentAyahNumber == ayah,
                      !self.isPlayingBismillahPrelude,
                      self.reciter == currentReciter else { return }
                let exactTimeline = QuranWordSyncEngine.shared.instantTimeline(
                    reciter: currentReciter,
                    surah: surah,
                    ayah: ayah,
                    arabicText: aObj.arabic,
                    durationMs: self.scrubber.durationMs > 250 ? self.scrubber.durationMs : nil
                )
                if self.activeTimeline?.source != .acousticProsodicDSP {
                    self.activeTimeline = exactTimeline
                    self.updateActiveWordForCurrentTime(self.scrubber.rawTimeMs)
                }
            }

            if let streamURL = QuranWordSyncEngine.shared.alignedRemoteAudioURL(
                reciter: currentReciter,
                surah: surah,
                ayah: ayah
            ) {
                await self.startPlayerAsync(with: streamURL, surah: sObj, ayah: ayah, generation: gen)
            } else {
                self.setBufferingState(false)
                self.setPlayingState(false)
                self.errorText = "Audio stream unavailable."
            }
        }
    }

    func seek(to fraction: Double) {
        guard let player, scrubber.durationMs > 100 else { return }
        let clamped = min(0.995, max(0.0, fraction))
        let targetMs = clamped * scrubber.durationMs
        let cmTime = CMTime(seconds: targetMs / 1000.0, preferredTimescale: 600)
        scrubber.currentTimeMs = targetMs
        scrubber.rawTimeMs = targetMs
        updateActiveWordForCurrentTime(targetMs)
        player.seek(to: cmTime, toleranceBefore: .zero, toleranceAfter: CMTime(seconds: 0.05, preferredTimescale: 600))
        updateNowPlayingInfo()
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
        guard !isLockedByHifzMode else {
            stop()
            return
        }
        guard hasActiveTrack else { return }
        if isPlaying || isBuffering {
            pause()
        } else {
            resume()
        }
    }

    func pause() {
        playSetupTask?.cancel()
        playSetupTask = nil
        if player == nil {
            playGeneration &+= 1
        }
        player?.pause()
        scrubber.liveRate = 0
        setPlayingState(false)
        setBufferingState(false)
        updateNowPlayingInfo()
    }

    func resume() {
        guard !isLockedByHifzMode else {
            stop()
            return
        }
        configureAudioSessionAsync()
        guard let player, player.currentItem != nil else {
            if let s = currentSurahNumber, let a = currentAyahNumber {
                if isPlayingBismillahPrelude {
                    playFromBismillah(surah: s)
                } else {
                    play(surah: s, ayah: a)
                }
            }
            return
        }
        player.playImmediately(atRate: playbackRate)
        scrubber.rawTimeAnchorUptime = ProcessInfo.processInfo.systemUptime
        scrubber.liveRate = Double(playbackRate)
        setPlayingState(true)
        updateNowPlayingInfo()
    }

    func stop() {
        playSetupTask?.cancel()
        playSetupTask = nil
        isPendingAutoAdvanceTransition = false
        didDismissLiveActivitiesForSession = false
        playGeneration &+= 1
        tearDownPlayer()
        setActiveTrackState(surah: nil, ayah: nil, bismillah: false, isAutoAdvance: false)
        activeWordPosition = nil
        activeTimeline = nil
        scrubber.reset()
        setPlayingState(false)
        setBufferingState(false)
        cancelSleepTimer()
        Self.nowPlayingQueue.async {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        }
        QuranLiveActivityManager.shared.endRecitationLiveActivity()
    }

    func nextAyah() {
        guard !isLockedByHifzMode else {
            stop()
            return
        }
        guard let repo = repository,
              let s = currentSurahNumber,
              let a = currentAyahNumber,
              let surahObj = repo.surah(s) else { return }

        if isPlayingBismillahPrelude {
            isPendingAutoAdvanceTransition = true
            play(surah: s, ayah: 1)
            return
        }

        if a < surahObj.ayahCount {
            isPendingAutoAdvanceTransition = true
            play(surah: s, ayah: a + 1)
        } else if repeatMode == .surah {
            isPendingAutoAdvanceTransition = true
            if surahObj.showHeaderBismillah {
                playFromBismillah(surah: s)
            } else {
                play(surah: s, ayah: 1)
            }
        } else if autoAdvanceSurah, let next = repo.nextSurah(after: s) {
            isPendingAutoAdvanceTransition = true
            if next.showHeaderBismillah {
                playFromBismillah(surah: next.number)
            } else {
                play(surah: next.number, ayah: 1)
            }
        } else {
            pause()
        }
    }

    func previousAyah() {
        guard !isLockedByHifzMode else {
            stop()
            return
        }
        guard let repo = repository,
              let s = currentSurahNumber,
              let a = currentAyahNumber else { return }

        isPendingAutoAdvanceTransition = true
        if !isPlayingBismillahPrelude, a == 1, repo.surah(s)?.showHeaderBismillah == true {
            playFromBismillah(surah: s)
        } else if a > 1 {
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

    func setRepeatMode(_ mode: AudioRepeatMode) {
        repeatMode = mode
    }

    func setPlaybackRate(_ rate: Float) {
        playbackRate = rate
        if isPlaying {
            player?.rate = rate
            scrubber.rawTimeAnchorUptime = ProcessInfo.processInfo.systemUptime
            scrubber.liveRate = Double(rate)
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

    // MARK: - Explicit Offline Download Manager (Per-Surah from Pillbar Hold Menu & Per-Reciter All-114 in Settings)

    private func surahDownloadKey(reciter r: QuranReciter, surahNumber: Int) -> String {
        "\(r.rawValue)-\(surahNumber)"
    }

    func isSurahDownloaded(_ surahNumber: Int, for selectedReciter: QuranReciter? = nil) -> Bool {
        let r = selectedReciter ?? reciter
        if let set = downloadedSurahsByReciter[r], set.contains(surahNumber) {
            return true
        }
        if hasLoadedOfflineInventory {
            return false
        }
        guard let sObj = repository?.surah(surahNumber), sObj.ayahCount > 0 else { return false }
        let fm = FileManager.default
        let first = localOfflineURL(reciter: r, surah: surahNumber, ayah: 1)
        let last = localOfflineURL(reciter: r, surah: surahNumber, ayah: sObj.ayahCount)
        return fm.fileExists(atPath: first.path) && fm.fileExists(atPath: last.path)
    }

    func isSurahCached(_ surah: Surah, for selectedReciter: QuranReciter? = nil) -> Bool {
        isSurahDownloaded(surah.number, for: selectedReciter)
    }

    func surahActiveDownloadProgress(_ surahNumber: Int, for selectedReciter: QuranReciter? = nil) -> Double? {
        let r = selectedReciter ?? reciter
        return surahDownloadProgress[surahDownloadKey(reciter: r, surahNumber: surahNumber)]
    }

    func downloadedSurahCount(for targetReciter: QuranReciter) -> Int {
        downloadedSurahsByReciter[targetReciter]?.count ?? 0
    }

    func formattedSize(for targetReciter: QuranReciter) -> String {
        Self.formatBytes(bytesByReciter[targetReciter] ?? 0)
    }

    var formattedCacheSize: String {
        Self.formatBytes(cacheSizeBytes)
    }

    private static func formatBytes(_ bytes: Int64) -> String {
        if bytes <= 0 { return "0 MB" }
        let mb = Double(bytes) / (1024.0 * 1024.0)
        if mb < 1.0 {
            return String(format: "%.0f KB", Double(bytes) / 1024.0)
        }
        if mb >= 1024.0 {
            return String(format: "%.2f GB", mb / 1024.0)
        }
        return String(format: "%.1f MB", mb)
    }

    private func setSurahDownloadProgress(key: String, value: Double) {
        surahDownloadProgress[key] = value
    }

    private func setReciterDownloadState(_ targetReciter: QuranReciter, state: ReciterOfflineDownloadState) {
        reciterDownloads[targetReciter] = state
    }

    func startSurahDownload(_ surah: Surah, for selectedReciter: QuranReciter? = nil) {
        let targetReciter = selectedReciter ?? reciter
        let key = surahDownloadKey(reciter: targetReciter, surahNumber: surah.number)
        guard surahDownloadTasks[key] == nil else { return }

        surahDownloadProgress[key] = 0.01
        let task = Task { @MainActor in
            defer {
                surahDownloadTasks.removeValue(forKey: key)
                surahDownloadProgress.removeValue(forKey: key)
            }
            let ok = await performSurahDownload(surah: surah, reciter: targetReciter, minProgressStep: 0.02) { [weak self] prog in
                self?.setSurahDownloadProgress(key: key, value: prog)
            }
            if ok {
                var set = downloadedSurahsByReciter[targetReciter] ?? []
                set.insert(surah.number)
                downloadedSurahsByReciter[targetReciter] = set
            }
            await refreshOfflineInventory()
        }
        surahDownloadTasks[key] = task
    }

    func cancelSurahDownload(_ surahNumber: Int, for selectedReciter: QuranReciter? = nil) {
        let targetReciter = selectedReciter ?? reciter
        let key = surahDownloadKey(reciter: targetReciter, surahNumber: surahNumber)
        surahDownloadTasks[key]?.cancel()
        surahDownloadTasks.removeValue(forKey: key)
        surahDownloadProgress.removeValue(forKey: key)
    }

    func downloadAllSurahs(for targetReciter: QuranReciter) {
        guard reciterDownloadTasks[targetReciter] == nil,
              let allSurahs = repository?.surahs,
              !allSurahs.isEmpty else { return }

        let initialDone = downloadedSurahCount(for: targetReciter)
        reciterDownloads[targetReciter] = ReciterOfflineDownloadState(
            isDownloading: true,
            completedSurahs: initialDone,
            currentSurahNumber: 1,
            fraction: Double(initialDone) / 114.0
        )

        let task = Task { @MainActor in
            defer {
                reciterDownloadTasks.removeValue(forKey: targetReciter)
                reciterDownloads.removeValue(forKey: targetReciter)
            }

            var completedCount = 0
            for surah in allSurahs {
                if Task.isCancelled { break }
                if isSurahDownloaded(surah.number, for: targetReciter) {
                    completedCount += 1
                    reciterDownloads[targetReciter] = ReciterOfflineDownloadState(
                        isDownloading: true,
                        completedSurahs: completedCount,
                        currentSurahNumber: surah.number,
                        fraction: Double(completedCount) / Double(allSurahs.count)
                    )
                    continue
                }

                reciterDownloads[targetReciter] = ReciterOfflineDownloadState(
                    isDownloading: true,
                    completedSurahs: completedCount,
                    currentSurahNumber: surah.number,
                    fraction: Double(completedCount) / Double(allSurahs.count)
                )

                let totalSurahCount = allSurahs.count
                let completedSnapshot = completedCount
                let currentSurahNum = surah.number
                let ok = await performSurahDownload(surah: surah, reciter: targetReciter, minProgressStep: 0.05) { [weak self] intraProg in
                    let overall = (Double(completedSnapshot) + intraProg) / Double(totalSurahCount)
                    self?.setReciterDownloadState(
                        targetReciter,
                        state: ReciterOfflineDownloadState(
                            isDownloading: true,
                            completedSurahs: completedSnapshot,
                            currentSurahNumber: currentSurahNum,
                            fraction: min(1.0, overall)
                        )
                    )
                }

                if Task.isCancelled { break }
                if ok {
                    completedCount += 1
                    var set = downloadedSurahsByReciter[targetReciter] ?? []
                    set.insert(surah.number)
                    downloadedSurahsByReciter[targetReciter] = set
                    if completedCount % 3 == 0 {
                        await refreshOfflineInventory()
                    }
                } else {
                    // Network unreachable — stop gracefully without corrupting partial state
                    break
                }
            }
            await refreshOfflineInventory()
        }
        reciterDownloadTasks[targetReciter] = task
    }

    func cancelReciterDownload(_ targetReciter: QuranReciter) {
        reciterDownloadTasks[targetReciter]?.cancel()
        reciterDownloadTasks.removeValue(forKey: targetReciter)
        reciterDownloads.removeValue(forKey: targetReciter)
    }

    private func performSurahDownload(
        surah: Surah,
        reciter targetReciter: QuranReciter,
        minProgressStep: Double = 0.02,
        onProgress: @escaping @MainActor (Double) -> Void
    ) async -> Bool {
        let total = surah.ayahCount
        guard total > 0 else { return false }

        // Prefetch & persist word-sync timeline JSON for offline word-by-word accuracy!
        await QuranWordSyncEngine.shared.prefetchChapterSegments(reciter: targetReciter, surah: surah.number)
        if Task.isCancelled { return false }

        var targets: [(ayah: Int, primaryRemote: URL, fallbackRemote: URL, local: URL)] = []
        targets.reserveCapacity(total)
        let fm = FileManager.default
        var alreadyHave = 0

        for ayahNum in 1...total {
            let local = localOfflineURL(reciter: targetReciter, surah: surah.number, ayah: ayahNum)
            if fm.fileExists(atPath: local.path) {
                alreadyHave += 1
            } else if let directRemote = QuranWordSyncEngine.shared.directAlignedRemoteAudioURL(
                reciter: targetReciter,
                surah: surah.number,
                ayah: ayahNum
            ) {
                let primaryRemote = QuranEdgeClient.shared.acceleratedAudioURL(for: directRemote)
                targets.append((ayahNum, primaryRemote, directRemote, local))
            }
        }

        if targets.isEmpty {
            onProgress(1.0)
            return true
        }

        let folderURL = localSurahFolderURL(reciter: targetReciter, surah: surah.number)
        try? fm.createDirectory(at: folderURL, withIntermediateDirectories: true)

        var done = alreadyHave
        var lastReportedProg = Double(done) / Double(total)
        onProgress(lastReportedProg)

        // Download in clean concurrent batches of 6 verses for fast, polite throughput
        let batchSize = 6
        var cursor = 0
        while cursor < targets.count {
            if Task.isCancelled { return false }
            let slice = Array(targets[cursor..<min(targets.count, cursor + batchSize)])
            let batchSucceeded = await withTaskGroup(of: Bool.self) { group -> Int in
                for item in slice {
                    group.addTask {
                        if Task.isCancelled { return false }
                        let candidateURLs: [URL] = (item.primaryRemote == item.fallbackRemote)
                            ? [item.primaryRemote]
                            : [item.primaryRemote, item.fallbackRemote]

                        for (idx, url) in candidateURLs.enumerated() {
                            if Task.isCancelled { return false }
                            var req = URLRequest(url: url)
                            req.timeoutInterval = (idx == 0 && QuranEdgeClient.isEdgeURL(url)) ? 8.0 : 20.0
                            if let (data, resp) = try? await URLSession.shared.data(for: req),
                               let http = resp as? HTTPURLResponse,
                               (200...299).contains(http.statusCode),
                               data.count > 400 {
                                if QuranEdgeClient.isEdgeURL(url) {
                                    QuranEdgeClient.shared.markEdgeHealthy()
                                }
                                do {
                                    try data.write(to: item.local, options: .atomic)
                                    return true
                                } catch {
                                    return false
                                }
                            } else if QuranEdgeClient.isEdgeURL(url) {
                                QuranEdgeClient.shared.markEdgeDegraded()
                            }
                        }
                        return false
                    }
                }
                var okCount = 0
                for await ok in group where ok {
                    okCount += 1
                }
                return okCount
            }

            if batchSucceeded == 0 && !Task.isCancelled {
                return false
            }
            done += batchSucceeded
            let nextProg = min(1.0, Double(done) / Double(total))
            if nextProg >= 0.999 || (nextProg - lastReportedProg) >= minProgressStep {
                lastReportedProg = nextProg
                onProgress(nextProg)
            }
            cursor += batchSize
        }

        return done >= total
    }

    func removeOfflineSurah(_ surahNumber: Int, for selectedReciter: QuranReciter? = nil) async {
        let targetReciter = selectedReciter ?? reciter
        cancelSurahDownload(surahNumber, for: targetReciter)
        let folder = localSurahFolderURL(reciter: targetReciter, surah: surahNumber)
        let legacyFlatPrefix = String(format: "%03d", surahNumber)
        let reciterRoot = offlineVaultRootURL.appendingPathComponent(targetReciter.folderName, isDirectory: true)

        await Task.detached(priority: .utility) {
            let fm = FileManager.default
            try? fm.removeItem(at: folder)
            if let items = try? fm.contentsOfDirectory(at: reciterRoot, includingPropertiesForKeys: nil) {
                for url in items where url.lastPathComponent.hasPrefix(legacyFlatPrefix) && url.pathExtension == "mp3" {
                    try? fm.removeItem(at: url)
                }
            }
        }.value

        downloadedSurahsByReciter[targetReciter]?.remove(surahNumber)
        await refreshOfflineInventory()
    }

    func removeOfflineReciter(_ targetReciter: QuranReciter) async {
        cancelReciterDownload(targetReciter)
        let folder = offlineVaultRootURL.appendingPathComponent(targetReciter.folderName, isDirectory: true)
        await Task.detached(priority: .utility) {
            try? FileManager.default.removeItem(at: folder)
        }.value
        downloadedSurahsByReciter[targetReciter] = []
        bytesByReciter[targetReciter] = 0
        await refreshOfflineInventory()
    }

    func clearAudioCache() async {
        for r in QuranReciter.allCases {
            cancelReciterDownload(r)
        }
        for key in Array(surahDownloadTasks.keys) {
            surahDownloadTasks[key]?.cancel()
        }
        surahDownloadTasks.removeAll()
        surahDownloadProgress.removeAll()

        let root = offlineVaultRootURL
        await Task.detached(priority: .utility) {
            try? FileManager.default.removeItem(at: root)
            try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        }.value

        downloadedSurahsByReciter.removeAll()
        bytesByReciter.removeAll()
        cacheSizeBytes = 0
    }

    func refreshOfflineInventory() async {
        let root = offlineVaultRootURL
        let surahCounts: [Int: Int] = Dictionary(
            uniqueKeysWithValues: (repository?.surahs ?? []).map { ($0.number, $0.ayahCount) }
        )

        let snapshot = await Task.detached(priority: .utility) { () -> (byReciterBytes: [QuranReciter: Int64], byReciterSurahs: [QuranReciter: Set<Int>], total: Int64) in
            let fm = FileManager.default
            var bytesMap: [QuranReciter: Int64] = [:]
            var surahMap: [QuranReciter: Set<Int>] = [:]
            var grandTotal: Int64 = 0

            for rec in QuranReciter.allCases {
                let recDir = root.appendingPathComponent(rec.folderName, isDirectory: true)
                guard fm.fileExists(atPath: recDir.path) else { continue }

                var recBytes: Int64 = 0
                var completedSet: Set<Int> = []

                for (sNum, expectedAyahs) in surahCounts where expectedAyahs > 0 {
                    let sDir = recDir.appendingPathComponent(String(format: "%03d", sNum), isDirectory: true)
                    let firstFile = sDir.appendingPathComponent(String(format: "%03d%03d.mp3", sNum, 1))
                    let lastFile = sDir.appendingPathComponent(String(format: "%03d%03d.mp3", sNum, expectedAyahs))
                    if fm.fileExists(atPath: firstFile.path) && fm.fileExists(atPath: lastFile.path) {
                        completedSet.insert(sNum)
                    }
                }

                if let enumerator = fm.enumerator(
                    at: recDir,
                    includingPropertiesForKeys: [.fileSizeKey],
                    options: [.skipsHiddenFiles]
                ), let fileURLs = enumerator.allObjects as? [URL] {
                    for fileURL in fileURLs {
                        let vals = try? fileURL.resourceValues(forKeys: [.fileSizeKey])
                        recBytes += Int64(vals?.fileSize ?? 0)
                    }
                }

                bytesMap[rec] = recBytes
                surahMap[rec] = completedSet
                grandTotal += recBytes
            }
            return (bytesMap, surahMap, grandTotal)
        }.value

        bytesByReciter = snapshot.byReciterBytes
        downloadedSurahsByReciter = snapshot.byReciterSurahs
        cacheSizeBytes = snapshot.total
        hasLoadedOfflineInventory = true
    }

    func refreshOfflineInventoryIfNeeded() async {
        guard !hasLoadedOfflineInventory else { return }
        await refreshOfflineInventory()
    }

    // MARK: - Internal AVPlayer Setup (Off-Main-Thread Asset Prep & Persistent AVPlayer Reuse)

    private func suspendActiveItemForTransition() {
        syncCalibrationTask?.cancel()
        syncCalibrationTask = nil
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
        statusObservation?.invalidate()
        statusObservation = nil
        player?.pause()
    }

    private func prewarmUpcomingVerseAsset(currentSurah: Surah, currentAyah: Int, wasBismillah: Bool) {
        nextAssetPrewarmTask?.cancel()
        let currentReciter = reciter
        let nextTarget: (surah: Int, ayah: Int)? = {
            if wasBismillah {
                return (currentSurah.number, 1)
            }
            if repeatMode == .ayah {
                return (currentSurah.number, currentAyah)
            }
            if currentAyah < currentSurah.ayahCount {
                return (currentSurah.number, currentAyah + 1)
            }
            if autoAdvanceSurah, let nextS = repository?.nextSurah(after: currentSurah.number) {
                return nextS.showHeaderBismillah ? (1, 1) : (nextS.number, 1)
            }
            return nil
        }()
        guard let nextTarget else { return }
        let offlineNext = localOfflineURL(reciter: currentReciter, surah: nextTarget.surah, ayah: nextTarget.ayah)
        let remoteNext = QuranWordSyncEngine.shared.alignedRemoteAudioURL(
            reciter: currentReciter,
            surah: nextTarget.surah,
            ayah: nextTarget.ayah
        )
        if let cached = prewarmedAssetEntry, (cached.url == offlineNext || cached.url == remoteNext) {
            return
        }
        nextAssetPrewarmTask = Task { @MainActor [weak self] in
            let prepared: (URL, AVURLAsset)? = await Task.detached(priority: .utility) {
                let targetURL: URL? = FileManager.default.fileExists(atPath: offlineNext.path) ? offlineNext : remoteNext
                guard let targetURL else { return nil }
                let asset = AVURLAsset(url: targetURL, options: [AVURLAssetPreferPreciseDurationAndTimingKey: targetURL.isFileURL])
                if targetURL.isFileURL {
                    _ = try? await asset.load(.isPlayable)
                }
                return (targetURL, asset)
            }.value
            guard !Task.isCancelled, let self, let prepared else { return }
            self.prewarmedAssetEntry = (url: prepared.0, asset: prepared.1)
        }
    }

    private func startPlayerAsync(
        with url: URL,
        surah: Surah,
        ayah: Int,
        sourceAudioSurah: Int? = nil,
        sourceAudioAyah: Int? = nil,
        generation: UInt64,
        allowEdgeFailover: Bool = true
    ) async {
        // Reuse prewarmed AVURLAsset in 0.0ms when advancing sequentially, else prepare off main thread!
        let preparedAsset: AVURLAsset
        if let prewarmed = prewarmedAssetEntry, prewarmed.url == url {
            preparedAsset = prewarmed.asset
            prewarmedAssetEntry = nil
        } else {
            preparedAsset = await Task.detached(priority: .userInitiated) {
                let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: url.isFileURL])
                if url.isFileURL {
                    _ = try? await asset.load(.isPlayable)
                }
                return asset
            }.value
        }

        guard !Task.isCancelled, self.playGeneration == generation else { return }

        let preparedItem = AVPlayerItem(asset: preparedAsset)
        preparedItem.preferredForwardBufferDuration = 4.0

        suspendActiveItemForTransition()

        let srcSurah = sourceAudioSurah ?? surah.number
        let srcAyah = sourceAudioAyah ?? ayah

        let activePlayer: AVPlayer
        if let existing = self.player {
            if let token = timeObserverToken {
                existing.removeTimeObserver(token)
                timeObserverToken = nil
            }
            existing.replaceCurrentItem(with: preparedItem)
            activePlayer = existing
        } else {
            let created = AVPlayer(playerItem: preparedItem)
            created.automaticallyWaitsToMinimizeStalling = true
            self.player = created
            activePlayer = created
        }

        statusObservation = preparedItem.observe(\.status, options: [.new]) { [weak self] observed, _ in
            Task { @MainActor [weak self] in
                guard let self, self.playGeneration == generation, self.player?.currentItem === observed else { return }
                switch observed.status {
                case .readyToPlay:
                    if QuranEdgeClient.isEdgeURL(url) {
                        QuranEdgeClient.shared.markEdgeHealthy()
                    }
                    self.setBufferingState(false)
                    if self.errorText != nil { self.errorText = nil }
                    self.prewarmUpcomingVerseAsset(
                        currentSurah: surah,
                        currentAyah: ayah,
                        wasBismillah: self.isPlayingBismillahPrelude
                    )
                    let secs = CMTimeGetSeconds(observed.duration)
                    if secs.isFinite && secs > 0.2 {
                        let durMs = secs * 1000.0
                        self.scrubber.durationMs = durMs
                        if let aObj = self.repository?.ayah(surah: srcSurah, ayah: srcAyah) {
                            let refreshed = QuranWordSyncEngine.shared.instantTimeline(
                                reciter: self.reciter,
                                surah: srcSurah,
                                ayah: srcAyah,
                                arabicText: aObj.arabic,
                                durationMs: durMs
                            )
                            if self.activeTimeline?.source != .acousticProsodicDSP {
                                self.activeTimeline = refreshed
                            }
                        }
                        self.updateNowPlayingInfo(surah: surah, ayah: ayah)
                    }
                case .failed:
                    if allowEdgeFailover,
                       QuranEdgeClient.isEdgeURL(url),
                       let directFallback = QuranWordSyncEngine.shared.directAlignedRemoteAudioURL(
                           reciter: self.reciter,
                           surah: srcSurah,
                           ayah: srcAyah
                       ),
                       directFallback != url {
                        QuranEdgeClient.shared.markEdgeDegraded()
                        await self.startPlayerAsync(
                            with: directFallback,
                            surah: surah,
                            ayah: ayah,
                            sourceAudioSurah: sourceAudioSurah,
                            sourceAudioAyah: sourceAudioAyah,
                            generation: generation,
                            allowEdgeFailover: false
                        )
                        return
                    }
                    self.setBufferingState(false)
                    self.setPlayingState(false)
                    self.scrubber.liveRate = 0
                    self.errorText = L.audioError(self.activeLanguage)
                default:
                    break
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: preparedItem,
            queue: .main
        ) { [weak self] note in
            let endedItem = note.object as? AVPlayerItem
            Task { @MainActor [weak self] in
                guard let self,
                      self.playGeneration == generation,
                      endedItem == nil || self.player?.currentItem === endedItem else { return }
                self.handleTrackFinished()
            }
        }

        var didResolveItemDuration = false
        // 15Hz periodic observer cuts main-actor AVFoundation callbacks by 38% while CADisplayLink interpolates sub-word sweep smoothly via systemUptime!
        let interval = CMTime(value: 1, timescale: 15)
        timeObserverToken = activePlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] cmTime in
            let secs = CMTimeGetSeconds(cmTime)
            guard secs.isFinite && secs >= 0 else { return }
            MainActor.assumeIsolated {
                guard let self, self.playGeneration == generation else { return }
                let ms = secs * 1000.0
                self.scrubber.rawTimeMs = ms
                self.scrubber.rawTimeAnchorUptime = ProcessInfo.processInfo.systemUptime
                self.scrubber.liveRate = Double(self.player?.rate ?? 0)
                if ms > 40 && self.isBuffering {
                    self.setBufferingState(false)
                }
                guard UIApplication.shared.applicationState != .background else { return }
                if abs(ms - self.scrubber.currentTimeMs) >= 400 {
                    self.scrubber.currentTimeMs = ms
                }
                if !didResolveItemDuration && self.scrubber.durationMs < 250,
                   let item = self.player?.currentItem,
                   item.status == .readyToPlay {
                    let durSecs = CMTimeGetSeconds(item.duration)
                    if durSecs.isFinite && durSecs > 0.2 {
                        didResolveItemDuration = true
                        let durMs = durSecs * 1000.0
                        if abs(durMs - self.scrubber.durationMs) > 60 {
                            self.scrubber.durationMs = durMs
                            if self.activeTimeline?.source == .phonologicalInstant,
                               let sNum = self.currentSurahNumber,
                               let aNum = self.currentAyahNumber {
                                let effS = self.isPlayingBismillahPrelude ? 1 : sNum
                                let effA = self.isPlayingBismillahPrelude ? 1 : aNum
                                if let aObj = self.repository?.ayah(surah: effS, ayah: effA) {
                                    self.activeTimeline = QuranWordSyncEngine.shared.instantTimeline(
                                        reciter: self.reciter,
                                        surah: effS,
                                        ayah: effA,
                                        arabicText: aObj.arabic,
                                        durationMs: durMs
                                    )
                                }
                            }
                        }
                    }
                }
                self.updateActiveWordForCurrentTime(ms)
            }
        }

        activePlayer.playImmediately(atRate: playbackRate)
        scrubber.rawTimeAnchorUptime = ProcessInfo.processInfo.systemUptime
        scrubber.liveRate = Double(playbackRate)
        setPlayingState(true)
        updateNowPlayingInfo(surah: surah, ayah: ayah)
    }

    func toggleReciterSamplePreview(_ qari: QuranReciter) {
        guard !isLockedByHifzMode else {
            stopReciterSamplePreview()
            return
        }
        if previewingReciter == qari {
            stopReciterSamplePreview()
            return
        }
        if isPlaying {
            pause()
        }
        stopReciterSamplePreview()
        configureAudioSessionAsync()

        let offlineURL = localOfflineURL(reciter: qari, surah: 1, ayah: 1)
        let url: URL? = FileManager.default.fileExists(atPath: offlineURL.path)
            ? offlineURL
            : QuranWordSyncEngine.shared.alignedRemoteAudioURL(reciter: qari, surah: 1, ayah: 1)
        guard let url else { return }

        let item = AVPlayerItem(url: url)
        let p = AVPlayer(playerItem: item)
        samplePreviewEndObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.stopReciterSamplePreview()
            }
        }
        samplePreviewPlayer = p
        previewingReciter = qari
        p.play()
    }

    func stopReciterSamplePreview() {
        samplePreviewPlayer?.pause()
        samplePreviewPlayer = nil
        if let obs = samplePreviewEndObserver {
            NotificationCenter.default.removeObserver(obs)
            samplePreviewEndObserver = nil
        }
        if previewingReciter != nil {
            previewingReciter = nil
        }
    }

    private func updateActiveWordForCurrentTime(_ timeMs: Double) {
        guard let timeline = activeTimeline else { return }
        guard let (nextPos, nextFill) = QuranWordSyncEngine.wordProgress(at: timeMs, in: timeline) else { return }
        if let seg = timeline.segments.first(where: { $0.position == nextPos }) {
            scrubber.activeWordStartMs = seg.startMs
            scrubber.activeWordEndMs = seg.endMs
        }
        let wordChanged = (activeWordPosition != nextPos)
        if wordChanged {
            activeWordPosition = nextPos
        }
        // Keep active word position & timing live at all times (even during scroll!) so UIKit CADisplayLink audio text
        // and verse ink overlays keep gliding seamlessly without freezing; throttle @Published activeWordFill to 0.085 steps.
        if scrubber.activeWordPosition != nextPos || abs(scrubber.activeWordFill - nextFill) >= 0.085 {
            scrubber.activeWordPosition = nextPos
            scrubber.activeWordFill = nextFill
        }
    }

    private func scheduleAcousticCalibration(
        surah: Int,
        ayah: Int,
        sourceAudioSurah: Int? = nil,
        sourceAudioAyah: Int? = nil,
        expectBismillahPrelude: Bool = false,
        arabic: String,
        localURL: URL,
        generation: UInt64
    ) {
        syncCalibrationTask?.cancel()
        let currentReciter = reciter
        let srcS = sourceAudioSurah ?? surah
        let srcA = sourceAudioAyah ?? ayah
        let fallbackMs = max(2000, scrubber.durationMs)
        syncCalibrationTask = Task {
            let calibrated = await QuranWordSyncEngine.shared.buildCalibratedTimeline(
                reciter: currentReciter,
                surah: srcS,
                ayah: srcA,
                arabicText: arabic,
                localMP3URL: localURL,
                fallbackDurationMs: fallbackMs
            )
            guard !Task.isCancelled,
                  self.playGeneration == generation,
                  self.currentSurahNumber == surah,
                  self.currentAyahNumber == ayah,
                  self.isPlayingBismillahPrelude == expectBismillahPrelude,
                  self.reciter == currentReciter else { return }
            self.activeTimeline = calibrated
            if calibrated.durationMs > 200 {
                self.scrubber.durationMs = calibrated.durationMs
            }
            self.updateActiveWordForCurrentTime(self.scrubber.rawTimeMs)
        }
    }

    private func handleTrackFinished() {
        guard let s = currentSurahNumber, let a = currentAyahNumber else { return }
        if isPlayingBismillahPrelude {
            isPendingAutoAdvanceTransition = true
            play(surah: s, ayah: 1)
            return
        }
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
        nextAssetPrewarmTask?.cancel()
        nextAssetPrewarmTask = nil
        prewarmedAssetEntry = nil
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

    private func localSurahFolderURL(reciter: QuranReciter, surah: Int) -> URL {
        offlineVaultRootURL
            .appendingPathComponent(reciter.folderName, isDirectory: true)
            .appendingPathComponent(String(format: "%03d", surah), isDirectory: true)
    }

    private func localOfflineURL(reciter: QuranReciter, surah: Int, ayah: Int) -> URL {
        localSurahFolderURL(reciter: reciter, surah: surah)
            .appendingPathComponent(reciter.cacheFileName(surah: surah, ayah: ayah))
    }

    private func configureAudioSessionAsync() {
        configureAudioSessionObserversIfNeeded()
        guard !isAudioSessionConfiguredAndActive else { return }
        isAudioSessionConfiguredAndActive = true
        Self.audioSessionQueue.async { [weak self] in
            let session = AVAudioSession.sharedInstance()
            if session.category != .playback
                || session.mode != .spokenAudio
                || session.categoryOptions.contains(.mixWithOthers) {
                try? session.setCategory(.playback, mode: .spokenAudio, options: [.allowAirPlay, .allowBluetoothA2DP])
            }
            do {
                try session.setActive(true)
            } catch {
                Task { @MainActor [weak self] in
                    self?.isAudioSessionConfiguredAndActive = false
                }
            }
        }
    }

    private func configureAudioSessionObserversIfNeeded() {
        guard !audioSessionObserversConfigured else { return }
        audioSessionObserversConfigured = true
        let nc = NotificationCenter.default

        interruptionObserver = nc.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] note in
            let rawType = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            let rawOpts = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt
            MainActor.assumeIsolated {
                guard let self,
                      let rawType,
                      let type = AVAudioSession.InterruptionType(rawValue: rawType) else { return }
                switch type {
                case .began:
                    self.isAudioSessionConfiguredAndActive = false
                    if self.isPlaying || self.isBuffering {
                        self.pause()
                    }
                case .ended:
                    self.isAudioSessionConfiguredAndActive = false
                    if let rawOpts,
                       AVAudioSession.InterruptionOptions(rawValue: rawOpts).contains(.shouldResume),
                       self.hasActiveTrack {
                        self.resume()
                    }
                @unknown default:
                    break
                }
            }
        }

        routeChangeObserver = nc.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] note in
            let rawReason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            MainActor.assumeIsolated {
                guard let self,
                      let rawReason,
                      let reason = AVAudioSession.RouteChangeReason(rawValue: rawReason) else { return }
                if reason == .oldDeviceUnavailable && (self.isPlaying || self.isBuffering) {
                    self.pause()
                }
            }
        }

        mediaResetObserver = nc.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.isAudioSessionConfiguredAndActive = false
            }
        }
    }

    private func configureRemoteCommandsIfNeeded() {
        guard !commandsConfigured else { return }
        commandsConfigured = true
        let cc = MPRemoteCommandCenter.shared()

        cc.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.isLockedByHifzMode else { return }
                self.resume()
            }
            return .success
        }
        cc.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }
        cc.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.isLockedByHifzMode else { return }
                self.nextAyah()
            }
            return .success
        }
        cc.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.isLockedByHifzMode else { return }
                self.previousAyah()
            }
            return .success
        }
        cc.changePlaybackPositionCommand.isEnabled = true
        cc.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let posEvent = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            Task { @MainActor in
                guard let self, self.scrubber.durationMs > 200 else { return }
                let frac = (posEvent.positionTime * 1000.0) / self.scrubber.durationMs
                self.seek(to: frac)
            }
            return .success
        }
    }

    private func updateNowPlayingInfo(surah: Surah? = nil, ayah: Int? = nil) {
        let sNum = surah?.number ?? currentSurahNumber
        let aNum = ayah ?? currentAyahNumber
        guard let sNum, let aNum else { return }
        let sObj = surah ?? repository?.surah(sNum)
        let titleSurah = sObj?.displayTitle(for: activeLanguage, translationOnly: useTranslatedSurahNames) ?? "Surah \(sNum)"
        let verseWord = L.verse(activeLanguage)
        let revelationText = sObj?.revelationLabel(for: activeLanguage) ?? (sObj?.revelation ?? "")
        let arabicForDisplay = useTranslatedSurahNames ? "" : (sObj?.arabicName ?? "")
        let currentReciter = reciter
        let translatedMode = useTranslatedSurahNames
        let langCode = activeLanguage.rawValue
        let trackDetailLabel = isPlayingBismillahPrelude
            ? L.bismillahShortLabel(activeLanguage)
            : "\(verseWord) \(aNum)"
        let elapsedSeconds = max(0, scrubber.rawTimeMs / 1000.0)
        let rateValue: Float = isPlaying ? playbackRate : 0.0
        let durationSeconds: Double? = scrubber.durationMs > 200 ? (scrubber.durationMs / 1000.0) : nil

        Self.nowPlayingQueue.async {
            let artwork = QuranNowPlayingArtworkRenderer.artwork(
                surahNumber: sNum,
                surahName: titleSurah,
                surahArabic: arabicForDisplay,
                revelation: revelationText,
                reciter: currentReciter,
                isTranslatedMode: translatedMode,
                languageCode: langCode
            )
            var info: [String: Any] = [
                MPMediaItemPropertyTitle: "\(titleSurah) · \(trackDetailLabel)",
                MPMediaItemPropertyArtist: currentReciter.name,
                MPMediaItemPropertyAlbumTitle: "Al-Qur'an al-Karim",
                MPMediaItemPropertyArtwork: artwork,
                MPNowPlayingInfoPropertyElapsedPlaybackTime: elapsedSeconds,
                MPNowPlayingInfoPropertyPlaybackRate: rateValue
            ]
            if let durationSeconds {
                info[MPMediaItemPropertyPlaybackDuration] = durationSeconds
            }
            MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        }

        // Dismiss Lock Screen Live Activity widgets once per playback session (avoid redundant per-verse ActivityKit IPC)
        if !didDismissLiveActivitiesForSession {
            didDismissLiveActivitiesForSession = true
            QuranLiveActivityManager.shared.endRecitationLiveActivity()
            if isPlaying {
                QuranLiveActivityManager.shared.endAllPrayerActivities()
            }
        }
    }
}

// MARK: - Bespoke Luxury Editorial Now Playing Cover Artwork (Lazy Off-Main-Thread Rendering for Zero Play Tap Stall!)

private enum QuranNowPlayingArtworkRenderer {
    private static let lock = NSLock()
    private static var artworkCache: [String: MPMediaItemArtwork] = [:]
    private static var imageCache: [String: UIImage] = [:]

    static func artwork(
        surahNumber: Int,
        surahName: String,
        surahArabic: String,
        revelation: String,
        reciter: QuranReciter,
        isTranslatedMode: Bool = false,
        languageCode: String = "en"
    ) -> MPMediaItemArtwork {
        let key = "\(surahNumber)-\(reciter.rawValue)-\(languageCode)-\(isTranslatedMode ? "tr" : "ar")"
        lock.lock()
        if let existing = artworkCache[key] {
            lock.unlock()
            return existing
        }
        lock.unlock()

        let side: CGFloat = 768
        let canvasSize = CGSize(width: side, height: side)
        let reciterDisplayName = reciter.name

        let built = MPMediaItemArtwork(boundsSize: canvasSize) { _ in
            Self.renderCachedImage(
                key: key,
                side: side,
                surahNumber: surahNumber,
                surahName: surahName,
                surahArabic: surahArabic,
                revelation: revelation,
                reciterName: reciterDisplayName,
                isTranslatedMode: isTranslatedMode
            )
        }

        lock.lock()
        if artworkCache.count >= 32 {
            artworkCache.removeAll(keepingCapacity: true)
        }
        artworkCache[key] = built
        lock.unlock()
        return built
    }

    private static func renderCachedImage(
        key: String,
        side: CGFloat,
        surahNumber: Int,
        surahName: String,
        surahArabic: String,
        revelation: String,
        reciterName: String,
        isTranslatedMode: Bool
    ) -> UIImage {
        lock.lock()
        if let hit = imageCache[key] {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let canvasSize = CGSize(width: side, height: side)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true

        let image = UIGraphicsImageRenderer(size: canvasSize, format: format).image { rendererCtx in
            let cg = rendererCtx.cgContext
            let bounds = CGRect(origin: .zero, size: canvasSize)
            let colorSpace = CGColorSpaceCreateDeviceRGB()

            // 1. Deep Obsidian-Emerald Velvet Canvas Gradient
            let bgColors = [
                UIColor(red: 0.043, green: 0.063, blue: 0.058, alpha: 1.0).cgColor,
                UIColor(red: 0.075, green: 0.114, blue: 0.102, alpha: 1.0).cgColor,
                UIColor(red: 0.035, green: 0.047, blue: 0.045, alpha: 1.0).cgColor
            ] as CFArray
            if let grad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.52, 1.0]) {
                cg.drawLinearGradient(
                    grad,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: side, y: side),
                    options: []
                )
            }

            // 2. Warm Champagne-Gold Ambient Radial Glow
            let glowColors = [
                UIColor(red: 0.86, green: 0.73, blue: 0.48, alpha: 0.19).cgColor,
                UIColor(red: 0.22, green: 0.46, blue: 0.38, alpha: 0.07).cgColor,
                UIColor(red: 0.04, green: 0.06, blue: 0.05, alpha: 0.0).cgColor
            ] as CFArray
            if let radial = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 0.55, 1.0]) {
                let center = CGPoint(x: side * 0.5, y: side * 0.38)
                cg.drawRadialGradient(
                    radial,
                    startCenter: center,
                    startRadius: 12,
                    endCenter: center,
                    endRadius: side * 0.54,
                    options: []
                )
            }

            let goldPrimary = UIColor(red: 0.88, green: 0.76, blue: 0.53, alpha: 1.0)
            let ivoryInk = UIColor(red: 0.975, green: 0.958, blue: 0.925, alpha: 1.0)

            // 3. Double Hairline Mushaf Frame + Subtle Rub el Hizb Diamond Accents
            let outerFrame = UIBezierPath(roundedRect: bounds.insetBy(dx: 32, dy: 32), cornerRadius: 52)
            outerFrame.lineWidth = 1.6
            goldPrimary.withAlphaComponent(0.32).setStroke()
            outerFrame.stroke()

            let innerFrame = UIBezierPath(roundedRect: bounds.insetBy(dx: 46, dy: 46), cornerRadius: 40)
            innerFrame.lineWidth = 1.0
            goldPrimary.withAlphaComponent(0.16).setStroke()
            innerFrame.stroke()

            // 4. Top Thuluth Jali Calligraphy Brand Emblem
            if let thuluthImg = UIImage(named: "ThuluthCalligraphyMark")?.withTintColor(
                goldPrimary.withAlphaComponent(0.94),
                renderingMode: .alwaysOriginal
            ) {
                let maxH: CGFloat = 148
                let aspect = max(0.4, thuluthImg.size.width / max(1, thuluthImg.size.height))
                let drawW = min(260, maxH * aspect)
                let drawRect = CGRect(x: (side - drawW) * 0.5, y: 78, width: drawW, height: maxH)
                thuluthImg.draw(in: drawRect)
            }

            // 5. Fine Gold Filigree Divider with Center Diamond
            let ruleY: CGFloat = 254
            let leftRule = UIBezierPath()
            leftRule.move(to: CGPoint(x: 176, y: ruleY))
            leftRule.addLine(to: CGPoint(x: side * 0.5 - 18, y: ruleY))
            leftRule.lineWidth = 1.1
            goldPrimary.withAlphaComponent(0.34).setStroke()
            leftRule.stroke()

            let rightRule = UIBezierPath()
            rightRule.move(to: CGPoint(x: side * 0.5 + 18, y: ruleY))
            rightRule.addLine(to: CGPoint(x: side - 176, y: ruleY))
            rightRule.lineWidth = 1.1
            rightRule.stroke()

            let diamond = UIBezierPath()
            diamond.move(to: CGPoint(x: side * 0.5, y: ruleY - 6))
            diamond.addLine(to: CGPoint(x: side * 0.5 + 6, y: ruleY))
            diamond.addLine(to: CGPoint(x: side * 0.5, y: ruleY + 6))
            diamond.addLine(to: CGPoint(x: side * 0.5 - 6, y: ruleY))
            diamond.close()
            goldPrimary.withAlphaComponent(0.75).setFill()
            diamond.fill()

            let centerPara = NSMutableParagraphStyle()
            centerPara.alignment = .center
            centerPara.lineBreakMode = .byTruncatingTail

            // 6. Hero Surah Title (Translated Hero Title in Translation-Only Mode; Calligraphic Arabic + Latin Name Otherwise)
            if isTranslatedMode {
                let heroFont = UIFont.systemFont(ofSize: 56, weight: .semibold)
                let heroShadow = NSShadow()
                heroShadow.shadowColor = goldPrimary.withAlphaComponent(0.24)
                heroShadow.shadowBlurRadius = 14
                heroShadow.shadowOffset = CGSize(width: 0, height: 2)
                let heroAttrs: [NSAttributedString.Key: Any] = [
                    .font: heroFont,
                    .foregroundColor: ivoryInk,
                    .paragraphStyle: centerPara,
                    .kern: -0.6,
                    .shadow: heroShadow
                ]
                let heroSize = (surahName as NSString).size(withAttributes: heroAttrs)
                let heroRect = CGRect(
                    x: 56,
                    y: 396 - heroSize.height * 0.5,
                    width: side - 112,
                    height: max(76, heroSize.height + 12)
                )
                (surahName as NSString).draw(in: heroRect, withAttributes: heroAttrs)
            } else {
                let displayArabic = surahArabic.isEmpty ? "القرآن" : surahArabic
                let arFont = UIFont(name: "AmiriQuran-Regular", size: 96)
                    ?? UIFont(name: "KFGQPCUthmanicScriptHAFS", size: 92)
                    ?? UIFont(name: "GeezaPro-Bold", size: 84)
                    ?? UIFont.boldSystemFont(ofSize: 82)
                let arShadow = NSShadow()
                arShadow.shadowColor = goldPrimary.withAlphaComponent(0.28)
                arShadow.shadowBlurRadius = 18
                arShadow.shadowOffset = CGSize(width: 0, height: 3)

                let arAttrs: [NSAttributedString.Key: Any] = [
                    .font: arFont,
                    .foregroundColor: ivoryInk,
                    .paragraphStyle: centerPara,
                    .shadow: arShadow
                ]
                let arSize = (displayArabic as NSString).size(withAttributes: arAttrs)
                let arRect = CGRect(
                    x: 64,
                    y: 356 - arSize.height * 0.5,
                    width: side - 128,
                    height: max(120, arSize.height + 16)
                )
                (displayArabic as NSString).draw(in: arRect, withAttributes: arAttrs)

                // 7. Crisp Latin Surah Name
                let titleFont = UIFont.systemFont(ofSize: 36, weight: .semibold)
                let titleAttrs: [NSAttributedString.Key: Any] = [
                    .font: titleFont,
                    .foregroundColor: ivoryInk.withAlphaComponent(0.96),
                    .paragraphStyle: centerPara,
                    .kern: -0.4
                ]
                (surahName as NSString).draw(
                    in: CGRect(x: 64, y: 472, width: side - 128, height: 48),
                    withAttributes: titleAttrs
                )
            }

            // 8. Gold Metadata Capsule ("SURAH N · REVELATION")
            let metaRaw = revelation.isEmpty ? "SURAH \(surahNumber)" : "SURAH \(surahNumber)  ·  \(revelation.uppercased())"
            let metaFont = UIFont.systemFont(ofSize: 17, weight: .bold)
            let metaAttrs: [NSAttributedString.Key: Any] = [
                .font: metaFont,
                .foregroundColor: goldPrimary,
                .paragraphStyle: centerPara,
                .kern: 1.5
            ]
            let metaTextSize = (metaRaw as NSString).size(withAttributes: metaAttrs)
            let pillW = min(side - 140, metaTextSize.width + 44)
            let pillRect = CGRect(x: (side - pillW) * 0.5, y: 536, width: pillW, height: 38)
            let pillPath = UIBezierPath(roundedRect: pillRect, cornerRadius: 19)
            goldPrimary.withAlphaComponent(0.13).setFill()
            pillPath.fill()
            goldPrimary.withAlphaComponent(0.36).setStroke()
            pillPath.lineWidth = 1.1
            pillPath.stroke()
            (metaRaw as NSString).draw(
                in: CGRect(x: pillRect.minX, y: pillRect.minY + 9, width: pillRect.width, height: 24),
                withAttributes: metaAttrs
            )

            // 9. Reciter Credit Footer
            let reciterFont = UIFont.systemFont(ofSize: 21, weight: .medium)
            let reciterAttrs: [NSAttributedString.Key: Any] = [
                .font: reciterFont,
                .foregroundColor: ivoryInk.withAlphaComponent(0.68),
                .paragraphStyle: centerPara
            ]
            (reciterName as NSString).draw(
                in: CGRect(x: 68, y: 636, width: side - 136, height: 32),
                withAttributes: reciterAttrs
            )
        }

        lock.lock()
        if imageCache.count >= 16 {
            imageCache.removeAll(keepingCapacity: true)
        }
        imageCache[key] = image
        lock.unlock()
        return image
    }
}
