import Foundation
import SwiftUI
import AVFoundation
import Speech

// MARK: - Isolated High-Frequency Voice Waveform Meter (Zero SurahReaderView Re-Renders on Audio Ticks!)

@MainActor
final class HifzVoiceLevelMeter: ObservableObject {
    @Published var level: CGFloat = 0.08
    @Published var bands: [CGFloat] = [0.18, 0.30, 0.42, 0.28, 0.20]

    func reset() {
        level = 0.08
        bands = [0.18, 0.30, 0.42, 0.28, 0.20]
    }

    func pushNormalizedPower(_ power: CGFloat) {
        let clamped = min(1.0, max(0.06, power))
        let smoothed = level * 0.42 + clamped * 0.58
        level = smoothed
        let t = ProcessInfo.processInfo.systemUptime
        bands = [
            min(1.0, max(0.14, smoothed * (0.68 + 0.24 * CGFloat(sin(t * 7.5))))),
            min(1.0, max(0.18, smoothed * (0.88 + 0.20 * CGFloat(sin(t * 9.3 + 1.1))))),
            min(1.0, max(0.22, smoothed * (1.05 + 0.16 * CGFloat(sin(t * 11.1 + 2.2))))),
            min(1.0, max(0.18, smoothed * (0.84 + 0.22 * CGFloat(sin(t * 8.7 + 3.4))))),
            min(1.0, max(0.14, smoothed * (0.64 + 0.24 * CGFloat(sin(t * 10.2 + 4.5)))))
        ]
    }
}

// MARK: - Lock-Protected Realtime Audio Tap Bridge (CoreAudio Realtime Thread <-> MainActor Safe)

private final class HifzAudioTapBridge: @unchecked Sendable {
    private let lock = NSLock()
    private var activeRequest: SFSpeechAudioBufferRecognitionRequest? = nil
    private var lastMeterPushUptime: TimeInterval = 0

    func setRequest(_ req: SFSpeechAudioBufferRecognitionRequest?) {
        lock.lock()
        activeRequest = req
        lock.unlock()
    }

    func appendBufferAndSampleShouldMeter(_ buffer: AVAudioPCMBuffer, now: TimeInterval) -> Bool {
        lock.lock()
        let req = activeRequest
        let shouldMeter = (now - lastMeterPushUptime) >= 0.042
        if shouldMeter {
            lastMeterPushUptime = now
        }
        lock.unlock()
        req?.append(buffer)
        return shouldMeter
    }
}

// MARK: - Real-Time Qur'anic Uthmani <-> Arabic ASR Hifz Voice Reveal Engine

@MainActor
final class QuranHifzVoiceService: ObservableObject {
    struct TargetWordSlot: Sendable {
        let wordIndex: Int
        let displayArabic: String
        let normalizedExact: String
        let rasmSkeleton: String
        let phoneticSkeleton: String
        let isVeiledSlot: Bool
        let veiledOrdinal: Int // 1-indexed revealedSteps target after speaking this word
    }

    @Published private(set) var isListening: Bool = false
    @Published private(set) var isAuthorizing: Bool = false
    @Published private(set) var targetSurahNumber: Int = 1
    @Published private(set) var targetAyahNumber: Int = 1
    @Published private(set) var revealedVeiledCount: Int = 0
    @Published private(set) var totalVeiledCount: Int = 0
    @Published private(set) var lastMatchedArabicWord: String? = nil
    @Published private(set) var statusErrorMessage: String? = nil

    let meter = HifzVoiceLevelMeter()

    /// Fired whenever one or more veiled words in `ayahNumber` are matched by voice, passing the new `revealedSteps` count and whether the entire verse is now unveiled.
    var onProgressUpdate: ((_ ayahNumber: Int, _ newRevealedSteps: Int, _ completedVerse: Bool) -> Void)?
    /// Fired when a verse finishes and Voice Hifz automatically moves its cursor to the next verse in the Surah.
    var onAdvanceToNextVerse: ((_ nextAyahNumber: Int) -> Void)?

    private var surah: Surah? = nil
    private var revealStyle: HifzRevealStyle = .sequential
    private var activeSlots: [TargetWordSlot] = []
    private var slotCursor: Int = 0
    private var consumedASRTokenCount: Int = 0
    private var lastMatchUptime: TimeInterval = 0
    private var emaSecondsPerWord: Double = 0.55

    private var audioEngine: AVAudioEngine? = nil
    private let tapBridge = HifzAudioTapBridge()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest? = nil
    private var recognitionTask: SFSpeechRecognitionTask? = nil
    private var speechRecognizer: SFSpeechRecognizer? = nil
    private var sessionRolloverTask: Task<Void, Never>? = nil
    private var interruptionObserver: NSObjectProtocol? = nil
    private var isRollingOverSession: Bool = false
    private var sessionGeneration: UInt64 = 0

    func toggleListening(
        surah: Surah,
        startingAyahNumber: Int,
        style: HifzRevealStyle,
        existingRevealedWords: [Int: Int],
        existingRevealedAyahs: Set<Int>,
        language: AppLanguage
    ) {
        if isListening || isAuthorizing {
            stopListening()
        } else {
            Task {
                await startListening(
                    surah: surah,
                    startingAyahNumber: startingAyahNumber,
                    style: style,
                    existingRevealedWords: existingRevealedWords,
                    existingRevealedAyahs: existingRevealedAyahs,
                    language: language
                )
            }
        }
    }

    func retarget(
        surah: Surah,
        ayahNumber: Int,
        style: HifzRevealStyle,
        currentRevealedSteps: Int,
        isFullyRevealed: Bool
    ) {
        self.surah = surah
        self.revealStyle = style
        self.targetSurahNumber = surah.number
        let clamped = min(max(1, ayahNumber), max(1, surah.ayahCount))
        loadVerseSlots(
            surah: surah,
            ayahNumber: clamped,
            style: style,
            initialRevealedSteps: isFullyRevealed ? Int.max : currentRevealedSteps
        )
        // Consume existing transcript up to this point so prior words don't re-trigger on the newly focused verse
        if isListening {
            restartRecognitionStreamPreservingEngine()
        }
    }

    /// Reveals 1 veiled word manually when the user taps the Hint button while reciting.
    func revealSingleWordHint() {
        guard let surah,
              targetAyahNumber >= 1,
              targetAyahNumber <= surah.ayahs.count else { return }

        // Find the next unrevealed veiled slot
        while slotCursor < activeSlots.count && (!activeSlots[slotCursor].isVeiledSlot || activeSlots[slotCursor].veiledOrdinal <= revealedVeiledCount) {
            slotCursor += 1
        }
        guard slotCursor < activeSlots.count else {
            advanceToNextUnrevealedVerseIfPossible()
            return
        }

        let slot = activeSlots[slotCursor]
        slotCursor += 1
        revealedVeiledCount = slot.veiledOrdinal
        lastMatchedArabicWord = slot.displayArabic
        let finished = (revealedVeiledCount >= totalVeiledCount)
        QuranHaptics.selection()
        onProgressUpdate?(targetAyahNumber, revealedVeiledCount, finished)

        if finished {
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 260_000_000)
                self?.advanceToNextUnrevealedVerseIfPossible()
            }
        }
    }

    func startListening(
        surah: Surah,
        startingAyahNumber: Int,
        style: HifzRevealStyle,
        existingRevealedWords: [Int: Int],
        existingRevealedAyahs: Set<Int>,
        language: AppLanguage
    ) async {
        guard !isListening && !isAuthorizing else { return }
        isAuthorizing = true
        statusErrorMessage = nil

        let authorized = await Self.requestSpeechAndMicPermissions()
        isAuthorizing = false

        guard authorized else {
            QuranHaptics.warning()
            statusErrorMessage = L.m(
                language,
                en: "Enable Microphone & Speech Recognition in Settings",
                id: "Aktifkan izin Mikrofon & Pengenalan Suara di Pengaturan",
                nl: "Schakel microfoon en spraakherkenning in",
                fr: "Activez Micro et Reconnaissance vocale",
                de: "Mikrofon & Spracherkennung aktivieren",
                zh: "请在设置中允许麦克风与语音识别权限",
                ja: "設定でマイクと音声認識を許可してください"
            )
            return
        }

        let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ar-SA"))
            ?? SFSpeechRecognizer(locale: Locale(identifier: "ar"))
        guard let recognizer, recognizer.isAvailable else {
            QuranHaptics.warning()
            statusErrorMessage = L.m(
                language,
                en: "Arabic speech recognition is currently unavailable",
                id: "Pengenalan suara Arab belum tersedia di perangkat ini",
                nl: "Arabische spraakherkenning niet beschikbaar",
                fr: "Reconnaissance vocale arabe indisponible",
                de: "Arabische Spracherkennung nicht verfügbar",
                zh: "当前设备暂不支持阿拉伯语语音识别",
                ja: "アラビア語音声認識が利用できません"
            )
            return
        }

        self.speechRecognizer = recognizer
        self.surah = surah
        self.revealStyle = style
        self.targetSurahNumber = surah.number

        // Pick the first verse at or after `startingAyahNumber` that still has veiled words
        let resolvedStart = Self.resolveFirstVeiledVerse(
            in: surah,
            preferredAyah: startingAyahNumber,
            style: style,
            revealedWords: existingRevealedWords,
            revealedAyahs: existingRevealedAyahs
        )
        let startSteps = existingRevealedAyahs.contains(resolvedStart)
            ? Int.max
            : (existingRevealedWords[resolvedStart] ?? 0)
        loadVerseSlots(
            surah: surah,
            ayahNumber: resolvedStart,
            style: style,
            initialRevealedSteps: startSteps
        )

        do {
            try await startAudioEngineAndRecognitionWithSettleRetry(recognizer: recognizer)
            isListening = true
            QuranHaptics.soft()
        } catch {
            stopListening()
            statusErrorMessage = L.m(
                language,
                en: "Microphone busy — tap mic again",
                id: "Mikrofon sibuk — ketuk ikon mik lagi",
                nl: "Microfoon bezet — tik opnieuw",
                fr: "Micro occupé — réessayez",
                de: "Mikrofon belegt — erneut tippen",
                zh: "麦克风正忙，请再次轻点",
                ja: "マイク準備中・もう一度タップ"
            )
        }
    }

    func stopListening() {
        sessionGeneration &+= 1
        let stopGen = sessionGeneration
        sessionRolloverTask?.cancel()
        sessionRolloverTask = nil
        isRollingOverSession = false

        if let obs = interruptionObserver {
            NotificationCenter.default.removeObserver(obs)
            interruptionObserver = nil
        }

        tapBridge.setRequest(nil)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil

        if let engine = audioEngine {
            engine.inputNode.removeTap(onBus: 0)
            if engine.isRunning {
                engine.stop()
            }
            engine.reset()
        }
        audioEngine = nil

        let wasListening = isListening
        isListening = false
        isAuthorizing = false
        lastMatchedArabicWord = nil
        meter.reset()

        if wasListening {
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 120_000_000)
                guard let self,
                      !self.isListening,
                      !self.isAuthorizing,
                      self.sessionGeneration == stopGen else { return }
                Task.detached(priority: .utility) {
                    let session = AVAudioSession.sharedInstance()
                    try? session.setActive(false, options: .notifyOthersOnDeactivation)
                    try? session.setCategory(.playback, mode: .spokenAudio, options: [.allowAirPlay, .allowBluetoothA2DP])
                }
            }
        }
    }

    // MARK: - Audio Engine & Rolling SFSpeechRecognizer Pipeline

    private func startAudioEngineAndRecognitionWithSettleRetry(recognizer: SFSpeechRecognizer) async throws {
        do {
            try startAudioEngineAndRecognition(recognizer: recognizer)
        } catch {
            // If QuranAudioPlayer or iOS CoreAudio route was still releasing hardware, wait 90ms and retry cleanly once.
            try? await Task.sleep(nanoseconds: 90_000_000)
            try startAudioEngineAndRecognition(recognizer: recognizer)
        }
    }

    private static func activateRecordingAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        // Deactivate any lingering `.playback`-only session cleanly before switching to input-capable category
        if session.category == .playback {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
        }

        // Tier 1: Proven iPhone Voice-Note playAndRecord configuration (speaker + Bluetooth HFP)
        do {
            try session.setCategory(
                .playAndRecord,
                mode: .default,
                options: [.defaultToSpeaker, .allowBluetoothHFP]
            )
            try session.setActive(true)
            if session.isInputAvailable { return }
        } catch {
            // Fall through to Tier 2 pure `.record` category
        }

        // Tier 2: Pure `.record` session (works even when output route rejects `.defaultToSpeaker`)
        do {
            try session.setCategory(.record, mode: .measurement, options: [.allowBluetoothHFP])
            try session.setActive(true)
            return
        } catch {
            // Tier 3: Minimal `.record` default mode with zero route option flags
            try session.setCategory(.record, mode: .default, options: [])
            try session.setActive(true)
        }
    }

    private func startAudioEngineAndRecognition(recognizer: SFSpeechRecognizer) throws {
        sessionGeneration &+= 1
        let gen = sessionGeneration

        if let prev = audioEngine {
            prev.inputNode.removeTap(onBus: 0)
            if prev.isRunning {
                prev.stop()
            }
            prev.reset()
            audioEngine = nil
        }

        // CRITICAL: Configure & activate AVAudioSession FIRST before instantiating AVAudioEngine!
        // Accessing `AVAudioEngine.inputNode` while AVAudioSession is still `.playback` locks the input unit to 0 channels/0Hz!
        try Self.activateRecordingAudioSession()

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        inputNode.removeTap(onBus: 0)

        let outFormat = inputNode.outputFormat(forBus: 0)
        let hwFormat = inputNode.inputFormat(forBus: 0)
        let tapFormat: AVAudioFormat? = {
            if outFormat.sampleRate > 0 && outFormat.channelCount > 0 {
                return outFormat
            }
            if hwFormat.sampleRate > 0 && hwFormat.channelCount > 0 {
                return hwFormat
            }
            return nil // Passing nil tells AVAudioEngine to bind directly to the live hardware bus format
        }()

        beginNewRecognitionTask(recognizer: recognizer, generation: gen)

        let bridge = self.tapBridge
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: tapFormat) { [weak self] buffer, _ in
            let now = ProcessInfo.processInfo.systemUptime
            let shouldPush = bridge.appendBufferAndSampleShouldMeter(buffer, now: now)

            guard shouldPush else { return }
            let frameLen = Int(buffer.frameLength)
            guard frameLen > 0 else { return }

            var rms: Float = 0.000_1
            if let channelData = buffer.floatChannelData?[0] {
                var sumSquares: Float = 0
                let step = max(1, frameLen / 128)
                var count = 0
                var i = 0
                while i < frameLen {
                    let s = channelData[i]
                    sumSquares += s * s
                    count += 1
                    i += step
                }
                rms = sqrt(sumSquares / Float(max(1, count)))
            } else if let int16Data = buffer.int16ChannelData?[0] {
                var sumSquares: Float = 0
                let step = max(1, frameLen / 128)
                var count = 0
                var i = 0
                while i < frameLen {
                    let s = Float(int16Data[i]) / 32768.0
                    sumSquares += s * s
                    count += 1
                    i += step
                }
                rms = sqrt(sumSquares / Float(max(1, count)))
            }

            let db = 20.0 * log10(max(rms, 0.000_02))
            let normalized = CGFloat(min(1.0, max(0.06, (db + 52.0) / 38.0)))

            Task { @MainActor [weak self] in
                guard let self, self.isListening, self.sessionGeneration == gen else { return }
                self.meter.pushNormalizedPower(normalized)
            }
        }

        engine.prepare()
        try engine.start()
        self.audioEngine = engine

        if let obs = interruptionObserver {
            NotificationCenter.default.removeObserver(obs)
        }
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] note in
            let rawType = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            if rawType == AVAudioSession.InterruptionType.began.rawValue {
                Task { @MainActor [weak self] in
                    self?.stopListening()
                }
            }
        }
    }

    private func beginNewRecognitionTask(recognizer: SFSpeechRecognizer, generation: UInt64) {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()

        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        if #available(iOS 16.0, *) {
            req.addsPunctuation = false
        }
        // Contextual hint words from the current & next verse dramatically boost Qur'anic Arabic accuracy!
        req.contextualStrings = buildContextualVocabularyHints()

        self.consumedASRTokenCount = 0
        self.recognitionRequest = req
        self.tapBridge.setRequest(req)

        recognitionTask = recognizer.recognitionTask(with: req) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self,
                      self.isListening,
                      self.sessionGeneration == generation else { return }

                if let result {
                    self.processRecognitionResult(result)
                    if result.isFinal && !self.isRollingOverSession {
                        self.restartRecognitionStreamPreservingEngine()
                    }
                } else if error != nil && !self.isRollingOverSession {
                    self.restartRecognitionStreamPreservingEngine(allowServerFallback: true)
                }
            }
        }

        // Proactively roll over every 46s before Apple's ~60s stream limit
        sessionRolloverTask?.cancel()
        sessionRolloverTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 46_000_000_000)
            guard !Task.isCancelled,
                  let self,
                  self.isListening,
                  self.sessionGeneration == generation else { return }
            self.restartRecognitionStreamPreservingEngine()
        }
    }

    private func restartRecognitionStreamPreservingEngine(allowServerFallback: Bool = false) {
        guard isListening, let recognizer = speechRecognizer else { return }
        isRollingOverSession = true
        defer { isRollingOverSession = false }

        let gen = sessionGeneration
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()

        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        if #available(iOS 16.0, *) {
            req.addsPunctuation = false
        }
        req.contextualStrings = buildContextualVocabularyHints()
        if !allowServerFallback && recognizer.supportsOnDeviceRecognition {
            req.requiresOnDeviceRecognition = true
        }

        self.consumedASRTokenCount = 0
        self.recognitionRequest = req
        self.tapBridge.setRequest(req)

        recognitionTask = recognizer.recognitionTask(with: req) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self,
                      self.isListening,
                      self.sessionGeneration == gen else { return }
                if let result {
                    self.processRecognitionResult(result)
                    if result.isFinal && !self.isRollingOverSession {
                        self.restartRecognitionStreamPreservingEngine(allowServerFallback: allowServerFallback)
                    }
                } else if error != nil && !allowServerFallback {
                    self.restartRecognitionStreamPreservingEngine(allowServerFallback: true)
                }
            }
        }
    }

    private func buildContextualVocabularyHints() -> [String] {
        guard let surah else { return [] }
        var hints: [String] = []
        var seen = Set<String>()
        let upper = min(surah.ayahs.count, targetAyahNumber + 2)
        if targetAyahNumber >= 1 && targetAyahNumber <= upper {
            for aNum in targetAyahNumber...upper {
                let words = QuranWordByWordService.splitUthmaniWords(surah.ayahs[aNum - 1].arabic)
                for w in words.prefix(26) {
                    let clean = QuranTextNormalizer.normalizeArabic(w)
                    if !clean.isEmpty && seen.insert(clean).inserted {
                        hints.append(clean)
                    }
                    let msa = Self.uthmaniToMSAHint(w)
                    if !msa.isEmpty && seen.insert(msa).inserted {
                        hints.append(msa)
                    }
                }
            }
        }
        return Array(hints.prefix(96))
    }

    private nonisolated static func uthmaniToMSAHint(_ uthmani: String) -> String {
        var norm = normalizeSpokenArabic(uthmani)
        for pair in [
            ("صلوه", "صلاة"),
            ("زكوه", "زكاة"),
            ("حيوه", "حياة"),
            ("مشكوه", "مشكاة"),
            ("غدوه", "غداة"),
            ("نجوه", "نجاة"),
            ("سموت", "سماوات"),
            ("ءامنوا", "آمنوا"),
            ("قرءان", "قرآن"),
            ("رحمن", "رحمان"),
            ("ملئكه", "ملائكة"),
            ("شيطين", "شياطين")
        ] {
            if norm.contains(pair.0) {
                norm = norm.replacingOccurrences(of: pair.0, with: pair.1)
            }
        }
        return norm
    }

    // MARK: - Sequential Uthmani Slot Builder & Fuzzy Phonetic Transcript Matcher

    private static func resolveFirstVeiledVerse(
        in surah: Surah,
        preferredAyah: Int,
        style: HifzRevealStyle,
        revealedWords: [Int: Int],
        revealedAyahs: Set<Int>
    ) -> Int {
        let clampedStart = min(max(1, preferredAyah), max(1, surah.ayahCount))
        for aNum in clampedStart...max(1, surah.ayahCount) {
            if !revealedAyahs.contains(aNum) {
                let a = surah.ayahs[aNum - 1]
                let totalSlots = QuranHifzWordTokenizer.veiledRanges(
                    globalAyahNumber: a.globalNumber,
                    rawText: a.arabic,
                    style: style,
                    revealedSteps: 0
                ).totalVeiledSlots
                let cur = revealedWords[aNum] ?? 0
                if cur < totalSlots {
                    return aNum
                }
            }
        }
        return clampedStart
    }

    private func loadVerseSlots(
        surah: Surah,
        ayahNumber: Int,
        style: HifzRevealStyle,
        initialRevealedSteps: Int
    ) {
        self.targetAyahNumber = ayahNumber
        guard ayahNumber >= 1 && ayahNumber <= surah.ayahs.count else {
            activeSlots = []
            slotCursor = 0
            revealedVeiledCount = 0
            totalVeiledCount = 0
            return
        }

        let ayah = surah.ayahs[ayahNumber - 1]
        let ns = ayah.arabic as NSString
        let wordRanges = QuranHifzWordTokenizer.wordUTF16Ranges(in: ayah.arabic)
        let totalWords = wordRanges.count

        var built: [TargetWordSlot] = []
        built.reserveCapacity(totalWords)
        var runningVeiled = 0

        for (idx, r) in wordRanges.enumerated() {
            let surface = ns.substring(with: r)
            let isOpen = QuranHifzWordTokenizer.isWordInitiallyOpen(
                globalAyahNumber: ayah.globalNumber,
                wordIndex: idx,
                totalWords: totalWords,
                style: style
            )
            let isVeiled = !isOpen
            if isVeiled {
                runningVeiled += 1
            }
            built.append(
                TargetWordSlot(
                    wordIndex: idx,
                    displayArabic: surface,
                    normalizedExact: Self.normalizeSpokenArabic(surface),
                    rasmSkeleton: Self.consonantalRasmSkeleton(surface),
                    phoneticSkeleton: Self.softPhoneticSkeleton(surface),
                    isVeiledSlot: isVeiled,
                    veiledOrdinal: runningVeiled
                )
            )
        }

        self.activeSlots = built
        self.totalVeiledCount = runningVeiled
        let clampedRevealed = min(runningVeiled, max(0, initialRevealedSteps))
        self.revealedVeiledCount = clampedRevealed

        // Position slotCursor right before the first unrevealed veiled slot
        if clampedRevealed == 0 {
            self.slotCursor = 0
        } else if let nextIdx = built.firstIndex(where: { $0.isVeiledSlot && $0.veiledOrdinal > clampedRevealed }) {
            self.slotCursor = nextIdx
        } else {
            self.slotCursor = built.count
        }
    }

    /// Multi-hypothesis N-best lattice & Tajwid-adaptive matcher:
    /// Inspects `bestTranscription` plus up to 5 alternative `result.transcriptions` hypotheses,
    /// handling 1->1, 2->1 split words, 1->2 fast-Hadr compound words, Idgham/Iqlab assimilation, and adaptive recitation tempo!
    private func processRecognitionResult(_ result: SFSpeechRecognitionResult) {
        let bestString = result.bestTranscription.formattedString
        let rawTokens = Self.tokenizeTranscript(bestString)
        guard !rawTokens.isEmpty, !activeSlots.isEmpty else { return }

        // Gather trailing tokens from alternative N-best phonetic hypotheses (#2..#5) for classical Uthmani disambiguation
        var altTrailingCandidates: [String] = []
        if result.transcriptions.count > 1 {
            for alt in result.transcriptions.dropFirst().prefix(4) {
                let altTokens = Self.tokenizeTranscript(alt.formattedString)
                for tok in altTokens.suffix(3) where !altTrailingCandidates.contains(tok) {
                    altTrailingCandidates.append(tok)
                }
                if altTokens.count >= 2 {
                    let tailPair = altTokens[altTokens.count - 2] + altTokens[altTokens.count - 1]
                    if !altTrailingCandidates.contains(tailPair) {
                        altTrailingCandidates.append(tailPair)
                    }
                }
            }
        }

        // Allow 1-token lookback in case SFSpeechRecognizer refined the last partial word
        var asrIdx = max(0, min(rawTokens.count - 1, consumedASRTokenCount > 0 ? consumedASRTokenCount - 1 : 0))
        if rawTokens.count < consumedASRTokenCount {
            asrIdx = 0
            consumedASRTokenCount = 0
        }

        var didAdvanceVeiled = false
        var latestMatchedSurface: String? = nil

        func recordMatchedSlot(_ slot: TargetWordSlot) {
            if slot.isVeiledSlot && slot.veiledOrdinal > revealedVeiledCount {
                revealedVeiledCount = slot.veiledOrdinal
                latestMatchedSurface = slot.displayArabic
                didAdvanceVeiled = true
                let now = ProcessInfo.processInfo.systemUptime
                if lastMatchUptime > 0 {
                    let dt = now - lastMatchUptime
                    if dt >= 0.12 && dt <= 2.4 {
                        emaSecondsPerWord = emaSecondsPerWord * 0.68 + dt * 0.32
                    }
                }
                lastMatchUptime = now
            }
        }

        while asrIdx < rawTokens.count && slotCursor < activeSlots.count {
            let currentSlot = activeSlots[slotCursor]
            if currentSlot.isVeiledSlot && currentSlot.veiledOrdinal <= revealedVeiledCount {
                slotCursor += 1
                continue
            }

            let spokenSingle = rawTokens[asrIdx]
            let spokenMergedNext: String? = (asrIdx + 1 < rawTokens.count)
                ? (rawTokens[asrIdx] + rawTokens[asrIdx + 1])
                : nil

            // 1A. Compound 1-Token -> 2-Slots Fast-Hadr Fusion (e.g. "فيقلوبهم" == "فِي" + "قُلُوبِهِمْ" or "منربهم" == "مِن" + "رَّبِّهِمْ")
            if slotCursor + 1 < activeSlots.count,
               Self.matchesCompoundTwoSlots(spoken: spokenSingle, first: currentSlot, second: activeSlots[slotCursor + 1]) {
                let nextSlot = activeSlots[slotCursor + 1]
                recordMatchedSlot(currentSlot)
                recordMatchedSlot(nextSlot)
                slotCursor += 2
                asrIdx += 1
                consumedASRTokenCount = asrIdx
                continue
            }

            // 1B. Direct 1->1 match on current slot
            if Self.matchesSlot(spoken: spokenSingle, slot: currentSlot) {
                recordMatchedSlot(currentSlot)
                slotCursor += 1
                asrIdx += 1
                consumedASRTokenCount = asrIdx
                continue
            }

            // 1C. Split 2->1 match (e.g. "يا" + "أيها" == "يَـٰٓأَيُّهَا")
            if let merged = spokenMergedNext, Self.matchesSlot(spoken: merged, slot: currentSlot) {
                recordMatchedSlot(currentSlot)
                slotCursor += 1
                asrIdx += 2
                consumedASRTokenCount = asrIdx
                continue
            }

            // 1D. At the live trailing edge of speech, consult N-best alternative hypotheses (#2..#5)
            let isAtTrailingFrontier = (asrIdx >= rawTokens.count - 2)
            if isAtTrailingFrontier && !altTrailingCandidates.isEmpty {
                if altTrailingCandidates.contains(where: { Self.matchesSlot(spoken: $0, slot: currentSlot) }) {
                    recordMatchedSlot(currentSlot)
                    slotCursor += 1
                    asrIdx += 1
                    consumedASRTokenCount = asrIdx
                    continue
                }
                if slotCursor + 1 < activeSlots.count,
                   altTrailingCandidates.contains(where: { Self.matchesCompoundTwoSlots(spoken: $0, first: currentSlot, second: activeSlots[slotCursor + 1]) }) {
                    let nextSlot = activeSlots[slotCursor + 1]
                    recordMatchedSlot(currentSlot)
                    recordMatchedSlot(nextSlot)
                    slotCursor += 2
                    asrIdx += 1
                    consumedASRTokenCount = asrIdx
                    continue
                }
            }

            // 2. If `currentSlot` is an ALREADY-OPEN word in `.randomCloze` mode, allow matching directly onto the next veiled slot!
            if !currentSlot.isVeiledSlot,
               slotCursor + 1 < activeSlots.count {
                let nextSlot = activeSlots[slotCursor + 1]
                if Self.matchesSlot(spoken: spokenSingle, slot: nextSlot) {
                    recordMatchedSlot(nextSlot)
                    slotCursor += 2
                    asrIdx += 1
                    consumedASRTokenCount = asrIdx
                    continue
                }
            }

            // 3. Honest 2-Word Confirmation Bridge: if ASR misheard 1 short particle/word, ONLY bridge over `slotCursor`
            // if the user clearly spoke BOTH `slotCursor + 1` AND `slotCursor + 2` in sequence!
            if slotCursor + 2 < activeSlots.count && asrIdx + 1 < rawTokens.count {
                let slot1 = activeSlots[slotCursor + 1]
                let slot2 = activeSlots[slotCursor + 2]
                if Self.matchesSlot(spoken: rawTokens[asrIdx], slot: slot1)
                    && Self.matchesSlot(spoken: rawTokens[asrIdx + 1], slot: slot2) {
                    recordMatchedSlot(currentSlot)
                    recordMatchedSlot(slot1)
                    recordMatchedSlot(slot2)
                    slotCursor += 3
                    asrIdx += 2
                    consumedASRTokenCount = asrIdx
                    continue
                }
            }

            asrIdx += 1
        }

        if didAdvanceVeiled {
            if let latestMatchedSurface {
                lastMatchedArabicWord = latestMatchedSurface
            }
            let finishedVerse = (totalVeiledCount > 0 && revealedVeiledCount >= totalVeiledCount)
            if finishedVerse {
                QuranHaptics.success()
            } else {
                QuranHaptics.light()
            }
            onProgressUpdate?(targetAyahNumber, revealedVeiledCount, finishedVerse)

            if finishedVerse {
                consumedASRTokenCount = rawTokens.count
                let completedAyah = targetAyahNumber
                // Adapt verse transition delay to the reciter's live Tartil vs Hadr tempo (135ms..235ms)
                let adaptiveDelayNs = UInt64(min(235_000_000.0, max(135_000_000.0, emaSecondsPerWord * 340_000_000.0)))
                Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: adaptiveDelayNs)
                    guard let self, self.isListening, self.targetAyahNumber == completedAyah else { return }
                    self.advanceToNextUnrevealedVerseIfPossible()
                }
            }
        }
    }

    private nonisolated static func tokenizeTranscript(_ rawTranscript: String) -> [String] {
        rawTranscript
            .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map(String.init)
            .filter { !$0.isEmpty }
    }

    private func advanceToNextUnrevealedVerseIfPossible() {
        guard let surah else { return }
        let nextAyah = targetAyahNumber + 1
        guard nextAyah <= surah.ayahCount else {
            // Completed the final verse of the Surah!
            QuranHaptics.success()
            stopListening()
            return
        }
        loadVerseSlots(
            surah: surah,
            ayahNumber: nextAyah,
            style: revealStyle,
            initialRevealedSteps: 0
        )
        onAdvanceToNextVerse?(nextAyah)
        // Fresh recognition window per verse prevents old transcript drift across long Surahs
        restartRecognitionStreamPreservingEngine()
    }

    // MARK: - Qur'anic Uthmani <-> Modern Standard Arabic + Tajwid Phonetic Equivalence

    private nonisolated static func matchesCompoundTwoSlots(
        spoken: String,
        first: TargetWordSlot,
        second: TargetWordSlot
    ) -> Bool {
        let spokenNorm = normalizeSpokenArabic(spoken)
        guard spokenNorm.count >= 4 else { return false }

        let combinedExact = first.normalizedExact + second.normalizedExact
        if spokenNorm == combinedExact {
            return true
        }

        let spokenRasm = consonantalRasmSkeleton(spoken)
        let combinedRasm = collapseAdjacentDuplicateScalars(first.rasmSkeleton + second.rasmSkeleton)
        guard spokenRasm.count >= 3, combinedRasm.count >= 3 else { return false }

        if spokenRasm == combinedRasm {
            return true
        }

        // Tajwid Idgham (ن + ي/ر/م/ل/و/ن -> assimilated) & Iqlab (ن + ب -> م + ب) across the two-word boundary!
        if first.rasmSkeleton.last == "ن", let nextLead = second.rasmSkeleton.first {
            let droppedNoon = collapseAdjacentDuplicateScalars(String(first.rasmSkeleton.dropLast()) + second.rasmSkeleton)
            if ("يرملون".contains(nextLead) && spokenRasm == droppedNoon) {
                return true
            }
            if nextLead == "ب" {
                let iqlabMeem = collapseAdjacentDuplicateScalars(String(first.rasmSkeleton.dropLast()) + "م" + second.rasmSkeleton)
                if spokenRasm == iqlabMeem {
                    return true
                }
            }
        }

        if spokenRasm.count >= 5 && combinedRasm.count >= 5 && abs(spokenRasm.count - combinedRasm.count) <= 1 {
            if levenshteinWithinOne(spokenRasm, combinedRasm) {
                return true
            }
        }
        return false
    }

    private nonisolated static func collapseAdjacentDuplicateScalars(_ s: String) -> String {
        var out = ""
        out.reserveCapacity(s.count)
        var prev: UnicodeScalar? = nil
        for sc in s.unicodeScalars {
            if prev == sc { continue }
            out.unicodeScalars.append(sc)
            prev = sc
        }
        return out
    }

    private nonisolated static func matchesSlot(spoken: String, slot: TargetWordSlot) -> Bool {
        let spokenNorm = normalizeSpokenArabic(spoken)
        guard !spokenNorm.isEmpty, !slot.normalizedExact.isEmpty else { return false }

        if spokenNorm == slot.normalizedExact {
            return true
        }

        let spokenRasm = consonantalRasmSkeleton(spoken)
        if !spokenRasm.isEmpty && spokenRasm == slot.rasmSkeleton {
            return true
        }

        // Tajwid internal Iqlab (أنبئهم -> أمبئهم) & Lam-Shamsiyyah assimilation tolerance
        let assimilatedSpoken = spokenRasm.replacingOccurrences(of: "مب", with: "نب")
        if !assimilatedSpoken.isEmpty && assimilatedSpoken == slot.rasmSkeleton {
            return true
        }

        // Handle optional "و" / "ف" / "ب" / "ل" prefix attachment differences in ASR ("والشمس" vs "و الشمس")
        if spokenRasm.count >= 3 && slot.rasmSkeleton.count >= 3 {
            if spokenRasm.dropFirst() == slot.rasmSkeleton[...] && ("وفبل".contains(spokenRasm.first!)) {
                return true
            }
            if slot.rasmSkeleton.dropFirst() == spokenRasm[...] && ("وفبل".contains(slot.rasmSkeleton.first!)) {
                return true
            }
        }

        // Bounded edit-distance tolerance (<= 1 substitution/deletion) on words with >= 4 consonantal letters
        if spokenRasm.count >= 4 && slot.rasmSkeleton.count >= 4 && abs(spokenRasm.count - slot.rasmSkeleton.count) <= 1 {
            if levenshteinWithinOne(spokenRasm, slot.rasmSkeleton) {
                return true
            }
        }

        // Near-homophone Tajwid articulation fallback (e.g. ص/س, ط/ت, ذ/ز/ظ, ق/ك) for >= 3-consonant words
        let spokenPhon = softPhoneticSkeleton(spoken)
        if spokenPhon.count >= 3 && spokenPhon == slot.phoneticSkeleton {
            return true
        }

        return false
    }

    nonisolated static func normalizeSpokenArabic(_ text: String) -> String {
        var out = ""
        out.reserveCapacity(text.count)
        var lastAppended: UnicodeScalar? = nil
        for scalar in text.unicodeScalars {
            let v = scalar.value
            // Skip harakat, tatweel, Qur'anic pause/tajwid annotations, zero-width & ornate brackets
            if (v >= 0x0610 && v <= 0x061A)
                || (v >= 0x064B && v <= 0x065F)
                || v == 0x0670
                || v == 0x0640
                || (v >= 0x06D6 && v <= 0x06ED)
                || v == 0x06DD || v == 0x06DE
                || v == 0xFD3E || v == 0xFD3F
                || v == 0xFEFF {
                continue
            }
            let mapped: UnicodeScalar? = {
                switch v {
                case 0x0671, 0x0622, 0x0623, 0x0625:
                    return UnicodeScalar(0x0627) // ا
                case 0x0649, 0x06CC:
                    return UnicodeScalar(0x064A) // ي
                case 0x0629:
                    return UnicodeScalar(0x0647) // ه (Waqf/MSA equivalence)
                case 0x0624:
                    return UnicodeScalar(0x0648) // ؤ -> و
                case 0x0626:
                    return UnicodeScalar(0x064A) // ئ -> ي
                default:
                    return (v >= 0x0621 && v <= 0x064A) ? scalar : nil
                }
            }()
            if let m = mapped {
                // Collapse elongated Madd vowels (اااا -> ا, ووو -> و, ييي -> ي) produced during 4-6 harakat Madd!
                let isLongVowel = (m.value == 0x0627 || m.value == 0x0648 || m.value == 0x064A)
                if isLongVowel && lastAppended == m {
                    continue
                }
                out.unicodeScalars.append(m)
                lastAppended = m
            }
        }
        return out
    }

    /// Strips alifs (`ا`), hamzas (`ء`), and Uthmani `لوه/كوه/يوه` waw-orthography so Uthmani `مَـٰلِكِ / ٱلصَّلَوٰةَ / ٱلسَّمَـٰوَٰتِ / ٱلصِّرَٰطَ`
    /// and Modern Standard Arabic ASR `مالك / الصلاة / السماوات / الصراط` reduce to identical consonantal Rasm skeletons!
    nonisolated static func consonantalRasmSkeleton(_ text: String) -> String {
        var norm = normalizeSpokenArabic(text)
        // Uthmani صلوة / زكوة / حيوة / مشكوة / غدوة / نجوة -> صله / زكه / حيه ...
        for pair in [("لوه", "له"), ("كوه", "كه"), ("يوه", "يه"), ("ربوا", "ربو")] {
            if norm.hasSuffix(pair.0) {
                norm = String(norm.dropLast(pair.0.count)) + pair.1
            }
        }
        var skeleton = ""
        skeleton.reserveCapacity(norm.count)
        var prev: UnicodeScalar? = nil
        for scalar in norm.unicodeScalars {
            // Drop weak alif (U+0627) and standalone hamza (U+0621)
            if scalar.value == 0x0627 || scalar.value == 0x0621 {
                continue
            }
            // Collapse geminated double letters (e.g. اللَّه -> اله)
            if prev == scalar {
                continue
            }
            skeleton.unicodeScalars.append(scalar)
            prev = scalar
        }
        return skeleton
    }

    nonisolated static func softPhoneticSkeleton(_ text: String) -> String {
        let rasm = consonantalRasmSkeleton(text)
        var out = ""
        out.reserveCapacity(rasm.count)
        for ch in rasm {
            switch ch {
            case "ص", "ث": out.append("س")
            case "ط": out.append("ت")
            case "ذ", "ظ": out.append("ز")
            case "ض": out.append("د")
            case "ق": out.append("ك")
            case "ح": out.append("ه")
            default: out.append(ch)
            }
        }
        return out
    }

    private nonisolated static func levenshteinWithinOne(_ a: String, _ b: String) -> Bool {
        let ac = Array(a)
        let bc = Array(b)
        let n = ac.count
        let m = bc.count
        if abs(n - m) > 1 { return false }
        if n == m {
            var diffs = 0
            for i in 0..<n where ac[i] != bc[i] {
                diffs += 1
                if diffs > 1 { return false }
            }
            return true
        }
        let shorter = n < m ? ac : bc
        let longer = n < m ? bc : ac
        var i = 0
        var j = 0
        var skipped = 0
        while i < shorter.count && j < longer.count {
            if shorter[i] == longer[j] {
                i += 1
                j += 1
            } else {
                skipped += 1
                if skipped > 1 { return false }
                j += 1
            }
        }
        return true
    }

    // MARK: - Permissions Helper

    private static func requestSpeechAndMicPermissions() async -> Bool {
        let speechOK: Bool = await withCheckedContinuation { cont in
            let current = SFSpeechRecognizer.authorizationStatus()
            if current == .authorized {
                cont.resume(returning: true)
                return
            }
            if current == .denied || current == .restricted {
                cont.resume(returning: false)
                return
            }
            SFSpeechRecognizer.requestAuthorization { status in
                cont.resume(returning: status == .authorized)
            }
        }
        guard speechOK else { return false }

        let micOK: Bool = await withCheckedContinuation { cont in
            AVAudioApplication.requestRecordPermission { granted in
                cont.resume(returning: granted)
            }
        }
        return micOK
    }
}
