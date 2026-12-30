import SwiftUI

#if targetEnvironment(simulator)
extension Notification.Name {
    static let watchSimulatorSceneChanged = Notification.Name("watchSimulatorSceneChanged")
    static let watchSimulatorDismissModals = Notification.Name("watchSimulatorDismissModals")
    static let watchSimulatorScrollHome = Notification.Name("watchSimulatorScrollHome")
    static let watchSimulatorScrollReader = Notification.Name("watchSimulatorScrollReader")
}
#endif

// MARK: - Al-Qur'an for Apple Watch (Native watchOS 26 / 27 Full-Bleed Liquid Glass Sanctuary)
// - Full-screen edge-to-edge Surah scrolling behind progressive native feathered top blur & Liquid Glass buttons
// - Center Hero 3D Rotating Selenographic Moon in Dzikir rotating 360° with every Dzikir count (ZERO water waves, ZERO corner moon!)
// - Bespoke Tasbih prayer-beads icon (`WatchTasbihBeadsGlyph`) & Official `ThuluthCalligraphyMark` app logo button
// - Native watchOS 26 Liquid Glass Dhikr phrase button + genuine native watchOS cylindrical wheel picker sheet

@main
struct AlQuranWatchApp: App {
    @StateObject private var repository = WatchQuranRepository()
    @StateObject private var store = WatchQuranStore()

    var body: some Scene {
        WindowGroup {
            WatchRootShellView()
                .environmentObject(repository)
                .environmentObject(store)
                .task {
                    await repository.loadIfNeeded()
                }
        }
    }
}

struct WatchRootShellView: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore
    @State private var isDzikirMode: Bool = false
    @State private var didApplySimulatorScene: Bool = false

    #if targetEnvironment(simulator)
    private func startWatchSimulatorCaptureDaemonIfNeeded() {
        guard ProcessInfo.processInfo.environment["WATCH_CAPTURE_DAEMON"] == "1" else { return }
        Task { @MainActor in
            while !repository.isLoaded && !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            guard let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
                return
            }
            let readyURL = docsDir.appendingPathComponent("sim_ready.txt")
            let sceneURL = docsDir.appendingPathComponent("sim_scene.txt")
            let ackURL = docsDir.appendingPathComponent("sim_ack.txt")

            applyWatchSimulatorCaptureScene("watch_01_home_emerald_rawdah")
            try? await Task.sleep(nanoseconds: 900_000_000)
            try? "READY".write(to: readyURL, atomically: true, encoding: .utf8)

            var lastProcessedScene = ""
            while !Task.isCancelled {
                if let raw = try? String(contentsOf: sceneURL, encoding: .utf8) {
                    let nextScene = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !nextScene.isEmpty && nextScene != lastProcessedScene {
                        let prevScene = lastProcessedScene
                        lastProcessedScene = nextScene
                        if nextScene == "__RUN_WATCH_USAGE_TOUR__" {
                            await runInteractiveWatchUsageSimulationTour()
                            try? nextScene.write(to: ackURL, atomically: true, encoding: .utf8)
                        } else {
                            let prevHadModalSheet = (prevSceneHadSurahSheet(prevScene))
                            let nextHasModalSheet = (prevSceneHadSurahSheet(nextScene))
                            if prevHadModalSheet && !nextHasModalSheet {
                                NotificationCenter.default.post(name: .watchSimulatorDismissModals, object: nil)
                                try? await Task.sleep(nanoseconds: 420_000_000)
                            }
                            applyWatchSimulatorCaptureScene(nextScene)
                            NotificationCenter.default.post(name: .watchSimulatorSceneChanged, object: nextScene)
                            let settleNs: UInt64 = nextHasModalSheet ? 1_100_000_000 : 850_000_000
                            try? await Task.sleep(nanoseconds: settleNs)
                            try? nextScene.write(to: ackURL, atomically: true, encoding: .utf8)
                        }
                    }
                }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
    }

    @MainActor
    private func runInteractiveWatchUsageSimulationTour() async {
        // 1. Watch Al-Qur'an Home (Emerald Rawdah) -> Smooth Surah Scroll Under Progressive Top Blur -> Theme Tour
        applyWatchSimulatorCaptureScene("watch_01_home_emerald_rawdah")
        try? await Task.sleep(nanoseconds: 1_400_000_000)
        NotificationCenter.default.post(name: .watchSimulatorScrollHome, object: Int(7))
        try? await Task.sleep(nanoseconds: 1_450_000_000)
        NotificationCenter.default.post(name: .watchSimulatorScrollHome, object: Int(0))
        try? await Task.sleep(nanoseconds: 1_150_000_000)

        for style in [QuranWatchBackdropStyle.pureWhite, .softPink, .rosePink, .emeraldRawdah] {
            withAnimation(.spring(duration: 0.34, bounce: 0.08)) {
                store.watchConfig.backdropStyle = style
            }
            try? await Task.sleep(nanoseconds: 1_050_000_000)
        }

        // 2. Open Surah Ar-Rahman Reader -> Smooth Edge-to-Edge Scroll Under Top Blur -> Mode Cycle (Full -> Mushaf -> Meaning) -> Quick-Jump Sheet
        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
            store.watchConfig.contentMode = .arabicAndTranslation
            store.openSurah(55, ayah: 1)
        }
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        for targetAyah in [4, 8, 1] {
            NotificationCenter.default.post(name: .watchSimulatorScrollReader, object: targetAyah)
            try? await Task.sleep(nanoseconds: 1_100_000_000)
        }

        _ = withAnimation(.spring(duration: 0.32, bounce: 0.10)) {
            store.cycleContentMode() // -> Continuous Mushaf
        }
        try? await Task.sleep(nanoseconds: 1_400_000_000)
        withAnimation(.spring(duration: 0.30)) {
            store.watchConfig.backdropStyle = .pureWhite
        }
        try? await Task.sleep(nanoseconds: 1_300_000_000)
        withAnimation(.spring(duration: 0.30)) {
            store.watchConfig.backdropStyle = .amberSahara
            _ = store.cycleContentMode() // -> Meaning
        }
        try? await Task.sleep(nanoseconds: 1_300_000_000)

        withAnimation(.spring(duration: 0.30)) {
            store.watchConfig.backdropStyle = .emeraldRawdah
            store.watchConfig.contentMode = .arabicAndTranslation
        }
        NotificationCenter.default.post(name: .watchSimulatorSceneChanged, object: "watch_11_reader_surah_picker_sheet")
        try? await Task.sleep(nanoseconds: 1_450_000_000)
        NotificationCenter.default.post(name: .watchSimulatorSceneChanged, object: "watch_06_reader_full_mode_emerald")
        try? await Task.sleep(nanoseconds: 700_000_000)
        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
            store.activeReaderTarget = nil
        }
        try? await Task.sleep(nanoseconds: 1_000_000_000)

        // 3. Switch to Dzikir Deep-Space Cosmos -> Live 3D Lunar Rotation Steps 28 -> 33/33 Full Moon Milestone -> 1-Tap Phrase Picker -> Back to Home
        store.watchConfig.backdropStyle = .sapphireFajr
        store.tasbihCycle = 33
        store.tasbihCount = 28
        store.tasbihPhraseIdx = 0
        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
            isDzikirMode = true
        }
        try? await Task.sleep(nanoseconds: 1_350_000_000)

        for _ in 0..<5 {
            store.incrementTasbih()
            try? await Task.sleep(nanoseconds: 620_000_000)
        }
        try? await Task.sleep(nanoseconds: 1_250_000_000)

        NotificationCenter.default.post(name: .watchSimulatorSceneChanged, object: "watch_14_dzikir_phrase_picker_overlay")
        try? await Task.sleep(nanoseconds: 1_550_000_000)
        withAnimation(.spring(duration: 0.32, bounce: 0.10)) {
            store.selectDhikrPhrase(1)
        }
        NotificationCenter.default.post(name: .watchSimulatorSceneChanged, object: "watch_12_dzikir_cosmos_moon_counter")
        try? await Task.sleep(nanoseconds: 1_100_000_000)
        store.incrementTasbih()
        try? await Task.sleep(nanoseconds: 650_000_000)
        store.incrementTasbih()
        try? await Task.sleep(nanoseconds: 1_100_000_000)

        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
            isDzikirMode = false
        }
        try? await Task.sleep(nanoseconds: 1_250_000_000)
    }

    private func applyWatchSimulatorCaptureSceneIfNeeded() {
        guard !didApplySimulatorScene else { return }
        if ProcessInfo.processInfo.environment["WATCH_CAPTURE_DAEMON"] == "1" {
            didApplySimulatorScene = true
            startWatchSimulatorCaptureDaemonIfNeeded()
            return
        }
        guard let scene = ProcessInfo.processInfo.environment["WATCH_CAPTURE_SCENE"],
              !scene.isEmpty else { return }
        didApplySimulatorScene = true
        applyWatchSimulatorCaptureScene(scene)
    }

    private func prevSceneHadSurahSheet(_ scene: String) -> Bool {
        scene == "watch_11_reader_surah_picker_sheet" || scene.hasSuffix("__08_reader_surah_picker")
    }

    private func applyWatchSimulatorCaptureScene(_ scene: String) {
        UserDefaults.standard.set(scene, forKey: "watch.simActiveScene")
        store.language = .english
        store.streakDays = 28
        store.isTodayStreakActive = true
        store.lastSurahNumber = 18
        store.lastAyahNumber = 10
        store.lastPage = 294
        store.lastJuz = 15
        store.tasbihCycle = 33
        store.tasbihCount = 21
        store.tasbihPhraseIdx = 0
        store.watchConfig.adhanNotificationsEnabled = false
        store.watchConfig.arabicFont = .amiri
        store.watchConfig.arabicFontSize = 21.0
        store.watchConfig.translationFontSize = 12.5
        store.watchConfig.showTransliteration = false
        store.watchConfig.contentMode = .arabicAndTranslation
        store.activeReaderTarget = nil
        isDzikirMode = false

        if scene.hasPrefix("theme__") {
            let parts = scene.components(separatedBy: "__")
            if parts.count >= 3, let style = QuranWatchBackdropStyle(rawValue: parts[1]) {
                store.watchConfig.backdropStyle = style
                let section = parts[2]
                switch section {
                case "01_home_top", "02_home_scrolled_blur":
                    break
                case "03_reader_full", "07_reader_mode_banner", "08_reader_surah_picker":
                    store.watchConfig.contentMode = .arabicAndTranslation
                    store.activeReaderTarget = WatchReaderTarget(surahNumber: 55, initialAyah: 1)
                case "04_reader_scrolled_blur":
                    store.watchConfig.contentMode = .arabicAndTranslation
                    store.activeReaderTarget = WatchReaderTarget(surahNumber: 55, initialAyah: 6)
                case "05_reader_mushaf":
                    store.watchConfig.contentMode = .arabicOnly
                    store.activeReaderTarget = WatchReaderTarget(surahNumber: 55, initialAyah: 1)
                case "06_reader_meaning":
                    store.watchConfig.contentMode = .translationOnly
                    store.activeReaderTarget = WatchReaderTarget(surahNumber: 94, initialAyah: 1)
                case "09_dzikir_moon_counter":
                    store.tasbihCount = 21
                    store.tasbihPhraseIdx = 0
                    isDzikirMode = true
                case "10_dzikir_full_moon_milestone":
                    store.tasbihCount = 33
                    store.tasbihPhraseIdx = 6
                    isDzikirMode = true
                case "11_dzikir_phrase_picker":
                    store.tasbihCount = 21
                    store.tasbihPhraseIdx = 2
                    isDzikirMode = true
                default:
                    break
                }
                return
            }
        }

        switch scene {
        case "watch_01_home_emerald_rawdah":
            store.watchConfig.backdropStyle = .emeraldRawdah
        case "watch_02_home_pure_white":
            store.watchConfig.backdropStyle = .pureWhite
        case "watch_03_home_soft_pink":
            store.watchConfig.backdropStyle = .softPink
        case "watch_04_home_rose_fuchsia":
            store.watchConfig.backdropStyle = .rosePink
        case "watch_05_home_pure_oled":
            store.watchConfig.backdropStyle = .pureOLED
        case "watch_06_reader_full_mode_emerald":
            store.watchConfig.backdropStyle = .emeraldRawdah
            store.watchConfig.contentMode = .arabicAndTranslation
            store.activeReaderTarget = WatchReaderTarget(surahNumber: 55, initialAyah: 1)
        case "watch_07_reader_mushaf_continuous_white":
            store.watchConfig.backdropStyle = .pureWhite
            store.watchConfig.contentMode = .arabicOnly
            store.activeReaderTarget = WatchReaderTarget(surahNumber: 55, initialAyah: 1)
        case "watch_08_reader_mushaf_continuous_sapphire":
            store.watchConfig.backdropStyle = .sapphireFajr
            store.watchConfig.contentMode = .arabicOnly
            store.activeReaderTarget = WatchReaderTarget(surahNumber: 18, initialAyah: 1)
        case "watch_09_reader_meaning_mode_amber":
            store.watchConfig.backdropStyle = .amberSahara
            store.watchConfig.contentMode = .translationOnly
            store.activeReaderTarget = WatchReaderTarget(surahNumber: 94, initialAyah: 1)
        case "watch_10_reader_scrolled_top_blur":
            store.watchConfig.backdropStyle = .violetLayl
            store.watchConfig.contentMode = .arabicAndTranslation
            store.activeReaderTarget = WatchReaderTarget(surahNumber: 55, initialAyah: 6)
        case "watch_11_reader_surah_picker_sheet":
            store.watchConfig.backdropStyle = .emeraldRawdah
            store.watchConfig.contentMode = .arabicAndTranslation
            store.activeReaderTarget = WatchReaderTarget(surahNumber: 55, initialAyah: 1)
        case "watch_12_dzikir_cosmos_moon_counter":
            store.watchConfig.backdropStyle = .sapphireFajr
            store.tasbihCount = 21
            store.tasbihPhraseIdx = 0
            isDzikirMode = true
        case "watch_13_dzikir_full_moon_milestone":
            store.watchConfig.backdropStyle = .emeraldRawdah
            store.tasbihCount = 33
            store.tasbihPhraseIdx = 1
            isDzikirMode = true
        case "watch_14_dzikir_phrase_picker_overlay":
            store.watchConfig.backdropStyle = .violetLayl
            store.tasbihCount = 21
            store.tasbihPhraseIdx = 2
            isDzikirMode = true
        default:
            break
        }
    }
    #endif

    private var watchNativeTransition: AnyTransition {
        if #available(watchOS 10.0, *) {
            return .opacity.combined(with: .scale(scale: 0.96))
        }
        return .opacity
    }

    var body: some View {
        let cfg = store.watchConfig

        ZStack {
            WatchAtmosphericBackdrop(
                backdropStyle: cfg.backdropStyle,
                appThemeRaw: store.appThemeRaw
            )

            if isDzikirMode {
                WatchDzikirSanctuaryPage(
                    onSwitchToQuran: {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
                            isDzikirMode = false
                        }
                    }
                )
                .transition(watchNativeTransition)
            } else if let target = store.activeReaderTarget {
                WatchSurahReaderView(
                    initialSurahNumber: target.surahNumber,
                    initialAyahNumber: target.initialAyah,
                    onClose: {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
                            store.activeReaderTarget = nil
                        }
                    }
                )
                .id(target.id)
                .transition(
                    .asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    )
                )
            } else {
                WatchQuranHomePage(
                    onSwitchToDzikir: {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
                            isDzikirMode = true
                        }
                    }
                )
                .transition(watchNativeTransition)
            }
        }
        .ignoresSafeArea()
        #if targetEnvironment(simulator)
        .onAppear {
            applyWatchSimulatorCaptureSceneIfNeeded()
        }
        #endif
    }
}

private struct WatchTopBlurStepPreferenceKey: PreferenceKey {
    static var defaultValue: Int = 0
    static func reduce(value: inout Int, nextValue: () -> Int) {
        value = nextValue()
    }
}

private struct WatchScrollTopBlurProbe: View {
    let spaceName: String

    var body: some View {
        GeometryReader { geo in
            let minY = geo.frame(in: .named(spaceName)).minY
            let rawProgress = min(1.0, max(0.0, (-minY - 1.0) / 22.0))
            Color.clear
                .preference(key: WatchTopBlurStepPreferenceKey.self, value: Int((rawProgress * 24.0).rounded()))
        }
        .frame(height: 0)
    }
}

@ViewBuilder
private func watchFloatingGlassBarContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
    #if compiler(>=6.2)
    if #available(watchOS 26.0, *) {
        GlassEffectContainer(spacing: 6) {
            content()
        }
    } else {
        content()
    }
    #else
    content()
    #endif
}

// MARK: - Mode 1: Minimalist Full-Bleed Al-Qur'an Home (3D Streak Moon + Bespoke Tasbih Beads Button + 114 Surahs)

struct WatchQuranHomePage: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore
    let onSwitchToDzikir: () -> Void
    @State private var topBlurStep: Int = 0

    var body: some View {
        let cfg = store.watchConfig
        let p = store.resolvedPalette
        let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: store.lastSurahNumber)
        let lastSurahTitle = repository.surah(store.lastSurahNumber)?.name ?? canonical.latin
        let lastSurahArabic = repository.surah(store.lastSurahNumber)?.arabicName ?? canonical.arabic
        let streakIllum = min(1.0, max(0.18, Double(max(1, store.streakDays % 30 == 0 && store.streakDays > 0 ? 30 : store.streakDays % 30)) / 30.0))

        ZStack(alignment: .top) {
            ScrollViewReader { homeProxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 7) {
                    WatchScrollTopBlurProbe(spaceName: "watchHomeScrollSpace")

                    // Top clearance so initial cards sit neatly below the watchOS top-right clock & floating blurred header!
                    Color.clear.frame(height: 64)
                        .id("watch-home-top")

                    // Clean Hero Resume Last-Read Surah Capsule
                    Button {
                        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
                            store.openLastRead()
                        }
                    } label: {
                        HStack(spacing: 7) {
                            WatchAppLogoGlyph(
                                size: 15,
                                color: p.isLightCanvas ? p.accent : p.primaryInk.opacity(0.92)
                            )

                            Text(lastSurahTitle)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(p.primaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.84)

                            Spacer(minLength: 4)

                            Text("\u{200F}\(lastSurahArabic)")
                                .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 14.5))
                                .foregroundStyle(p.secondaryInk)
                                .environment(\.layoutDirection, .leftToRight)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(p.secondaryInk.opacity(0.75))
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 35)
                        .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)

                    if !repository.isLoaded {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                        .padding(.vertical, 16)
                    } else {
                        ForEach(repository.surahs) { surah in
                            minimalSurahRow(surah, fontChoice: cfg.arabicFont, palette: p)
                                .id("home-surah-\(surah.number)")
                        }
                    }
                }
                .padding(.horizontal, 11)
                .padding(.bottom, 22)
            }
            .coordinateSpace(name: "watchHomeScrollSpace")
            .onPreferenceChange(WatchTopBlurStepPreferenceKey.self) { next in
                if topBlurStep != next { topBlurStep = next }
            }
            .ignoresSafeArea()
            #if targetEnvironment(simulator)
            .onAppear {
                let activeScene = ProcessInfo.processInfo.environment["WATCH_CAPTURE_SCENE"] ?? UserDefaults.standard.string(forKey: "watch.simActiveScene") ?? ""
                if activeScene.hasSuffix("__02_home_scrolled_blur") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                        homeProxy.scrollTo("home-surah-7", anchor: .top)
                        topBlurStep = 24
                    }
                } else if activeScene.hasSuffix("__01_home_top") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                        homeProxy.scrollTo("watch-home-top", anchor: .top)
                        topBlurStep = 0
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .watchSimulatorSceneChanged)) { note in
                if let scene = note.object as? String {
                    if scene.hasSuffix("__02_home_scrolled_blur") {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                            homeProxy.scrollTo("home-surah-7", anchor: .top)
                            topBlurStep = 24
                        }
                    } else if scene.hasSuffix("__01_home_top") || scene.hasPrefix("watch_0") {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                            homeProxy.scrollTo("watch-home-top", anchor: .top)
                            topBlurStep = 0
                        }
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .watchSimulatorScrollHome)) { note in
                if let targetNum = note.object as? Int {
                    withAnimation(.easeInOut(duration: 0.85)) {
                        if targetNum <= 0 {
                            homeProxy.scrollTo("watch-home-top", anchor: .top)
                            topBlurStep = 0
                        } else {
                            homeProxy.scrollTo("home-surah-\(targetNum)", anchor: .top)
                            topBlurStep = 24
                        }
                    }
                }
            }
            #endif
            }

            // Scroll-Reactive Progressive Native Optical Blur Behind Floating Top Bar
            WatchTopProgressiveBlurVeil(
                palette: p,
                scrollProgress: CGFloat(topBlurStep) / 24.0,
                height: 72
            )

            // Floating Top Header: 3D Reading-Streak Moon on Left + Bespoke Tasbih Beads Button on Right!
            watchFloatingGlassBarContainer {
                HStack(spacing: 6) {
                    WatchSelenographicMoonView(
                        diameter: 23,
                        isLightSurface: p.isLightCanvas,
                        customIllumination: streakIllum
                    )

                    if store.streakDays > 0 {
                        Text("\(store.streakDays)")
                            .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(p.secondaryInk)
                    }

                    Spacer(minLength: 4)

                    Button(action: onSwitchToDzikir) {
                        WatchTasbihBeadsGlyph(size: 15.5, color: p.primaryInk)
                            .frame(width: 30, height: 30)
                            .watchGlassOrb(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 13)
            .padding(.top, 31)
        }
        .toolbar(.hidden, for: .navigationBar)
        .ignoresSafeArea()
    }

    @ViewBuilder
    private func minimalSurahRow(
        _ surah: WatchSurah,
        fontChoice: QuranWatchArabicFont,
        palette p: WatchThemePalette
    ) -> some View {
        Button {
            let startAyah = (surah.number == store.lastSurahNumber) ? store.lastAyahNumber : 1
            withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
                store.openSurah(surah.number, ayah: startAyah)
            }
        } label: {
            HStack(spacing: 8) {
                Text("\(surah.number)")
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(p.secondaryInk)
                    .frame(minWidth: 18, alignment: .leading)

                Text(surah.name)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(p.primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 4)

                Text("\u{200F}\(surah.arabicName)")
                    .font(WatchQuranRepository.arabicFont(choice: fontChoice, size: 15))
                    .foregroundStyle(p.primaryInk.opacity(0.88))
                    .environment(\.layoutDirection, .leftToRight)
            }
            .padding(.horizontal, 12)
            .frame(height: 35)
            .watchGlassCard(cornerRadius: 13, isLight: p.isLightCanvas)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Full-Screen Edge-to-Edge Surah Reader (Verses Glide Under Blurred Floating Back · Title · Mode Controls!)

private struct WatchMushafPageGroup: Identifiable, Equatable {
    let page: Int
    let ayahs: [WatchAyah]
    var id: Int { page }
}

private struct WatchEquatableMushafPageBlock: View, Equatable {
    let group: WatchMushafPageGroup
    let arabicFont: QuranWatchArabicFont
    let arabicSize: Double
    let showTopDivider: Bool
    let palette: WatchThemePalette

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.group == rhs.group
            && lhs.arabicFont == rhs.arabicFont
            && abs(lhs.arabicSize - rhs.arabicSize) < 0.05
            && lhs.showTopDivider == rhs.showTopDivider
            && lhs.palette == rhs.palette
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 10) {
            if showTopDivider {
                Divider()
                    .overlay(palette.hairline)
            }

            Text(
                WatchArabicNumerals.attributedContinuousPassage(
                    ayahs: group.ayahs,
                    fontChoice: arabicFont,
                    fontSize: CGFloat(arabicSize),
                    textColor: palette.primaryInk,
                    medallionColor: palette.medallionGold
                )
            )
            .multilineTextAlignment(.trailing)
            .lineSpacing(6.2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .environment(\.layoutDirection, .leftToRight)
        }
    }
}

private struct WatchEquatableVerseRow: View, Equatable {
    let ayah: WatchAyah
    let language: AppLanguage
    let contentMode: QuranWatchContentMode
    let arabicFont: QuranWatchArabicFont
    let arabicSize: Double
    let translationSize: Double
    let showTransliteration: Bool
    let isLastInSurah: Bool
    let palette: WatchThemePalette

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.ayah.globalNumber == rhs.ayah.globalNumber
            && lhs.language == rhs.language
            && lhs.contentMode == rhs.contentMode
            && lhs.arabicFont == rhs.arabicFont
            && abs(lhs.arabicSize - rhs.arabicSize) < 0.05
            && abs(lhs.translationSize - rhs.translationSize) < 0.05
            && lhs.showTransliteration == rhs.showTransliteration
            && lhs.isLastInSurah == rhs.isLastInSurah
            && lhs.palette == rhs.palette
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if contentMode != .translationOnly {
                Text(
                    WatchArabicNumerals.attributedVerse(
                        arabic: ayah.arabic,
                        ayahNumber: ayah.number,
                        fontChoice: arabicFont,
                        fontSize: CGFloat(arabicSize),
                        textColor: palette.primaryInk,
                        medallionColor: palette.medallionGold
                    )
                )
                .multilineTextAlignment(.trailing)
                .lineSpacing(5.5)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .leftToRight)
            }

            if showTransliteration && contentMode != .translationOnly && !ayah.transliteration.isEmpty {
                Text(ayah.transliteration)
                    .font(.system(size: max(10.5, CGFloat(translationSize) - 1.0), weight: .regular).italic())
                    .foregroundStyle(palette.secondaryInk)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if contentMode != .arabicOnly {
                let rawTrans = ayah.translation(for: language)
                let displayTrans = (contentMode == .translationOnly) ? "\(ayah.number). \(rawTrans)" : rawTrans
                Text(displayTrans)
                    .font(.system(size: CGFloat(translationSize), weight: .regular))
                    .foregroundStyle(contentMode == .translationOnly ? palette.primaryInk : palette.secondaryInk)
                    .multilineTextAlignment(.leading)
                    .lineSpacing(2.2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !isLastInSurah {
                Divider()
                    .overlay(palette.hairline)
                    .padding(.top, 3)
            }
        }
    }
}

struct WatchSurahReaderView: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore

    let initialSurahNumber: Int
    let initialAyahNumber: Int
    let onClose: () -> Void

    @State private var currentSurahNumber: Int = 1
    @State private var latestVisibleAyahNumber: Int = 1
    @State private var showSurahQuickPicker: Bool = false
    @State private var modeBannerText: String? = nil
    @State private var modeBannerTask: Task<Void, Never>? = nil
    @State private var topBlurStep: Int = 0

    private var activeSurah: WatchSurah? {
        repository.surah(currentSurahNumber)
    }

    private func buildMushafPageGroups(for surah: WatchSurah) -> [WatchMushafPageGroup] {
        var groups: [WatchMushafPageGroup] = []
        var currentPage: Int? = nil
        var bucket: [WatchAyah] = []

        for ayah in surah.ayahs {
            if let cp = currentPage, cp != ayah.page {
                groups.append(WatchMushafPageGroup(page: cp, ayahs: bucket))
                bucket = [ayah]
                currentPage = ayah.page
            } else {
                currentPage = ayah.page
                bucket.append(ayah)
            }
        }
        if let cp = currentPage, !bucket.isEmpty {
            groups.append(WatchMushafPageGroup(page: cp, ayahs: bucket))
        }
        return groups
    }

    #if targetEnvironment(simulator)
    private func applyReaderWatchSceneFlags(_ scene: String, proxy: ScrollViewProxy? = nil) {
        modeBannerTask?.cancel()
        if scene == "watch_10_reader_scrolled_top_blur" || scene.hasSuffix("__04_reader_scrolled_blur") {
            showSurahQuickPicker = false
            modeBannerText = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                proxy?.scrollTo(6, anchor: .top)
                topBlurStep = 24
            }
        } else if scene.hasSuffix("__07_reader_mode_banner") {
            showSurahQuickPicker = false
            topBlurStep = 0
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                proxy?.scrollTo("watch-surah-top", anchor: .top)
                modeBannerText = modeTitle(store.watchConfig.contentMode, lang: store.language)
            }
        } else if scene == "watch_11_reader_surah_picker_sheet" || scene.hasSuffix("__08_reader_surah_picker") {
            modeBannerText = nil
            topBlurStep = 0
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                showSurahQuickPicker = true
            }
        } else {
            showSurahQuickPicker = false
            modeBannerText = nil
            topBlurStep = 0
            if initialAyahNumber <= 1 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    proxy?.scrollTo("watch-surah-top", anchor: .top)
                }
            }
        }
    }
    #endif

    private func modeTitle(_ mode: QuranWatchContentMode, lang: AppLanguage) -> String {
        switch mode {
        case .arabicAndTranslation:
            return AppLanguage.m(lang, en: "Full", id: "Lengkap", ms: "Lengkap")
        case .arabicOnly:
            return "Mushaf"
        case .translationOnly:
            return AppLanguage.m(lang, en: "Meaning", id: "Arti", ms: "Makna")
        }
    }

    var body: some View {
        let lang = store.language
        let cfg = store.watchConfig
        let p = store.resolvedPalette
        let isContinuousMushaf = (cfg.contentMode == .arabicOnly)

        ZStack(alignment: .top) {
            if let surah = activeSurah {
                let pageGroups = isContinuousMushaf ? buildMushafPageGroups(for: surah) : []

                // Full-Screen Edge-to-Edge ScrollView — Verses Glide All the Way Under the Floating Blurred Top Controls!
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            WatchScrollTopBlurProbe(spaceName: "watchReaderScrollSpace")

                            Color.clear
                                .frame(height: 64)
                                .id("watch-surah-top")

                            // Standard Mushaf Bismillah Header (Automatically shown except Surah 1 & Surah 9)
                            if surah.showHeaderBismillah && surah.number != 1 && surah.number != 9 && cfg.contentMode != .translationOnly {
                                Text(WatchQuranRepository.bismillahArabic)
                                    .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: max(16.5, CGFloat(cfg.arabicFontSize) - 3.0)))
                                    .foregroundStyle(p.primaryInk.opacity(0.86))
                                    .multilineTextAlignment(.trailing)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                    .environment(\.layoutDirection, .leftToRight)
                                    .padding(.bottom, 2)
                            }

                            if isContinuousMushaf {
                                ForEach(Array(pageGroups.enumerated()), id: \.element.id) { idx, group in
                                    WatchEquatableMushafPageBlock(
                                        group: group,
                                        arabicFont: cfg.arabicFont,
                                        arabicSize: cfg.arabicFontSize,
                                        showTopDivider: idx > 0,
                                        palette: p
                                    )
                                    .equatable()
                                    .id("page-\(group.page)")
                                    .onAppear {
                                        if let firstAy = group.ayahs.first {
                                            latestVisibleAyahNumber = firstAy.number
                                            store.scheduleScrollReadingSpot(surah: surah, ayah: firstAy)
                                        }
                                    }
                                }
                            } else {
                                ForEach(surah.ayahs) { ayah in
                                    WatchEquatableVerseRow(
                                        ayah: ayah,
                                        language: lang,
                                        contentMode: cfg.contentMode,
                                        arabicFont: cfg.arabicFont,
                                        arabicSize: cfg.arabicFontSize,
                                        translationSize: cfg.translationFontSize,
                                        showTransliteration: cfg.showTransliteration,
                                        isLastInSurah: ayah.number == surah.ayahCount,
                                        palette: p
                                    )
                                    .equatable()
                                    .id(ayah.number)
                                    .onAppear {
                                        latestVisibleAyahNumber = ayah.number
                                        store.scheduleScrollReadingSpot(surah: surah, ayah: ayah)
                                    }
                                }
                            }

                            if surah.number < 114, let nextS = repository.surah(surah.number + 1) {
                                Button {
                                    withAnimation(.spring(duration: 0.30, bounce: 0.08)) {
                                        currentSurahNumber = nextS.number
                                        latestVisibleAyahNumber = 1
                                    }
                                    if let firstA = nextS.ayahs.first {
                                        store.flushReadingSpotImmediately(surah: nextS, ayah: firstA)
                                    }
                                    WatchHaptics.success(enabled: cfg.crownHapticsEnabled)
                                    withAnimation(.spring(duration: 0.28)) {
                                        proxy.scrollTo("watch-surah-top", anchor: .top)
                                    }
                                } label: {
                                    HStack {
                                        Text(nextS.name)
                                            .font(.system(size: 12.5, weight: .semibold))
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 10, weight: .bold))
                                    }
                                    .foregroundStyle(p.primaryInk)
                                    .padding(.horizontal, 14)
                                    .frame(height: 35)
                                    .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                                }
                                .buttonStyle(.plain)
                                .padding(.top, 4)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 22)
                    }
                    .coordinateSpace(name: "watchReaderScrollSpace")
                    .onPreferenceChange(WatchTopBlurStepPreferenceKey.self) { next in
                        if topBlurStep != next { topBlurStep = next }
                    }
                    .ignoresSafeArea()
                    .onAppear {
                        currentSurahNumber = initialSurahNumber
                        latestVisibleAyahNumber = initialAyahNumber
                        if let ay = repository.ayah(surah: initialSurahNumber, ayah: initialAyahNumber) {
                            store.flushReadingSpotImmediately(surah: surah, ayah: ay)
                        }
                        if initialAyahNumber > 1 {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                                if isContinuousMushaf, let ay = repository.ayah(surah: initialSurahNumber, ayah: initialAyahNumber) {
                                    proxy.scrollTo("page-\(ay.page)", anchor: .top)
                                } else {
                                    proxy.scrollTo(initialAyahNumber, anchor: .top)
                                }
                            }
                        }
                        #if targetEnvironment(simulator)
                        if let scene = ProcessInfo.processInfo.environment["WATCH_CAPTURE_SCENE"] ?? UserDefaults.standard.string(forKey: "watch.simActiveScene"),
                           !scene.isEmpty {
                            applyReaderWatchSceneFlags(scene, proxy: proxy)
                        }
                        #endif
                    }
                    #if targetEnvironment(simulator)
                    .onReceive(NotificationCenter.default.publisher(for: .watchSimulatorSceneChanged)) { note in
                        if let scene = note.object as? String {
                            applyReaderWatchSceneFlags(scene, proxy: proxy)
                        }
                    }
                    .onReceive(NotificationCenter.default.publisher(for: .watchSimulatorDismissModals)) { _ in
                        modeBannerTask?.cancel()
                        modeBannerText = nil
                        showSurahQuickPicker = false
                    }
                    .onReceive(NotificationCenter.default.publisher(for: .watchSimulatorScrollReader)) { note in
                        if let targetAyah = note.object as? Int {
                            withAnimation(.easeInOut(duration: 0.85)) {
                                if targetAyah <= 1 {
                                    proxy.scrollTo("watch-surah-top", anchor: .top)
                                    topBlurStep = 0
                                } else {
                                    proxy.scrollTo(targetAyah, anchor: .top)
                                    topBlurStep = 24
                                }
                            }
                        }
                    }
                    #endif
                    .onDisappear {
                        if let ay = repository.ayah(surah: surah.number, ayah: latestVisibleAyahNumber) {
                            store.flushReadingSpotImmediately(surah: surah, ayah: ay)
                        }
                    }
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Scroll-Reactive Progressive Native Optical Blur Behind Floating Top Controls!
            WatchTopProgressiveBlurVeil(
                palette: p,
                scrollProgress: CGFloat(topBlurStep) / 24.0,
                height: 72
            )

            // Floating watchOS 26 / 27 Liquid Glass Controls: [ < ] · [ Pure Icon-Free Surah Title ] · [ Mode ]
            watchFloatingGlassBarContainer {
                HStack(spacing: 5) {
                    Button(action: onClose) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(p.primaryInk)
                            .frame(width: 28, height: 28)
                            .watchGlassOrb(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)

                    Button {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        showSurahQuickPicker = true
                    } label: {
                        Text(activeSurah?.name ?? "Quran")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(p.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.74)
                            .padding(.horizontal, 9)
                            .frame(maxWidth: .infinity)
                            .frame(height: 28)
                            .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)

                    Button {
                        let next = withAnimation(.spring(duration: 0.32, bounce: 0.10)) {
                            store.cycleContentMode()
                        }
                        modeBannerTask?.cancel()
                        withAnimation(.spring(duration: 0.24)) {
                            modeBannerText = modeTitle(next, lang: lang)
                        }
                        modeBannerTask = Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 1_050_000_000)
                            guard !Task.isCancelled else { return }
                            withAnimation(.spring(duration: 0.24)) {
                                modeBannerText = nil
                            }
                        }
                    } label: {
                        Image(systemName: cfg.contentMode.modeSymbolName)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(p.primaryInk)
                            .frame(width: 28, height: 28)
                            .watchGlassOrb(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 11)
            .padding(.top, 31)

            if let banner = modeBannerText {
                Text(banner)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.primaryInk)
                    .padding(.horizontal, 12)
                    .frame(height: 25)
                    .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                    .padding(.top, 63)
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    .allowsHitTesting(false)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .ignoresSafeArea()
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { val in
                    if val.startLocation.x < 28 && val.translation.width > 42 && abs(val.translation.height) < 36 {
                        onClose()
                    }
                }
        )
        .sheet(isPresented: $showSurahQuickPicker) {
            ZStack {
                WatchAtmosphericBackdrop(
                    backdropStyle: cfg.backdropStyle,
                    appThemeRaw: store.appThemeRaw
                )

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 6.5) {
                        ForEach(repository.surahs) { s in
                            let isCurrent = (s.number == currentSurahNumber)
                            Button {
                                WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                                currentSurahNumber = s.number
                                latestVisibleAyahNumber = 1
                                if let firstA = s.ayahs.first {
                                    store.flushReadingSpotImmediately(surah: s, ayah: firstA)
                                }
                                showSurahQuickPicker = false
                            } label: {
                                HStack(spacing: 8) {
                                    Text("\(s.number)")
                                        .font(.system(size: 10.5, weight: .semibold, design: .rounded).monospacedDigit())
                                        .foregroundStyle(p.secondaryInk)
                                        .frame(minWidth: 18, alignment: .leading)

                                    Text(s.name)
                                        .font(.system(size: 12.2, weight: isCurrent ? .semibold : .medium))
                                        .foregroundStyle(p.primaryInk)
                                        .lineLimit(1)

                                    Spacer(minLength: 4)

                                    Text("\u{200F}\(s.arabicName)")
                                        .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 14.5))
                                        .foregroundStyle(p.primaryInk.opacity(0.88))
                                        .environment(\.layoutDirection, .leftToRight)
                                }
                                .padding(.horizontal, 11)
                                .frame(height: 34)
                                .watchGlassCard(cornerRadius: 13, prominent: isCurrent, isLight: p.isLightCanvas)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                }
            }
        }
    }
}

// MARK: - Mode 2: Center Side-by-Side 3D Moon + Counter, Top-Left Circular Phrase Button & Bottom Sacred Arabic

struct WatchDzikirSanctuaryPage: View {
    @EnvironmentObject private var store: WatchQuranStore
    let onSwitchToQuran: () -> Void

    @State private var crownAccumulator: Double = 0
    @State private var lastCrownStep: Int = 0
    @State private var showGlassPhraseOverlay: Bool = false
    @State private var phraseSlideDirection: Int = 1

    private func triggerDzikirStep() {
        store.incrementTasbih()
    }

    private func stepDhikrPhrase(delta: Int) {
        let total = WatchDhikrPhrase.catalog.count
        guard total > 0 else { return }
        phraseSlideDirection = delta >= 0 ? 1 : -1
        let next = ((store.tasbihPhraseIdx + delta) % total + total) % total
        withAnimation(.spring(duration: 0.32, bounce: 0.12)) {
            store.selectDhikrPhrase(next)
        }
    }

    var body: some View {
        let cfg = store.watchConfig
        let p = store.resolvedPalette
        let dhikr = store.currentDhikr
        let cycle = max(1, store.tasbihCycle)
        let within = store.tasbihCount % cycle
        let completedJustNow = (store.tasbihCount > 0 && within == 0)
        let displayWithin = completedJustNow ? cycle : within
        let progress = Double(displayWithin) / Double(cycle)
        let completedRounds = store.tasbihCount / cycle
        let centralLunarIllumination = 0.24 + 0.76 * progress
        let spaceInk = Color.white
        let spaceSecondary = Color.white.opacity(0.56)
        let spaceGold = Color(red: 0.96, green: 0.82, blue: 0.54)

        ZStack {
            // 1. Real Long-Exposure Deep-Space Starfield & Star-Resolved Milky Way Backdrop (310+ Pinpoint Blackbody Stars!)
            WatchDeepSpaceCosmosBackdrop(
                themeTint: p.isLightCanvas ? p.accent : p.canvasTop
            )

            // 2. Main Meditative Dzikir Space (Side-by-Side 3D Animated Moon + Counter & Pure Bottom Arabic Calligraphy!)
            VStack(spacing: 0) {
                // Top clearance for the watchOS top-right clock & floating symmetric circular buttons
                Color.clear
                    .frame(height: 62)

                // Center Hero Tap Zone: 3D Animated Crater-Terminator Moon & Counter Numbers Side-by-Side (`Sebelah-sebelahan`)!
                GeometryReader { geo in
                    let availW = max(136, geo.size.width)
                    let availH = max(84, geo.size.height)
                    let moonDiameter = min(82, min(availH * 0.80, max(64, availW * 0.42)))
                    let countFontSize = round(moonDiameter * 0.44)
                    let counterMinWidth = round(moonDiameter * 0.56)

                    ZStack {
                        Color.white.opacity(0.001)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        HStack(alignment: .center, spacing: round(moonDiameter * 0.17)) {
                            WatchSelenographicMoonView(
                                diameter: moonDiameter,
                                isLightSurface: false,
                                customIllumination: centralLunarIllumination,
                                customRotationStep: store.tasbihCount,
                                isFullMoonMilestone: completedJustNow,
                                radiatesInDeepSpace: true
                            )

                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(displayWithin)")
                                    .font(.system(size: countFontSize, weight: .semibold, design: .rounded).monospacedDigit())
                                    .foregroundStyle(spaceInk)
                                    .contentTransition(.numericText(value: Double(displayWithin)))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.70)

                                HStack(alignment: .firstTextBaseline, spacing: 3) {
                                    Text("/\(cycle)")
                                        .font(.system(size: 12, weight: .medium, design: .rounded).monospacedDigit())
                                        .foregroundStyle(spaceSecondary)
                                        .contentTransition(.numericText(value: Double(cycle)))

                                    if completedRounds > 0 {
                                        Text("· \(completedRounds)×")
                                            .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                                            .foregroundStyle(spaceGold)
                                            .contentTransition(.numericText(value: Double(completedRounds)))
                                    }
                                }
                            }
                            .frame(minWidth: counterMinWidth, alignment: .leading)
                        }
                        .padding(.horizontal, 12)
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    guard !showGlassPhraseOverlay else { return }
                    triggerDzikirStep()
                }
                .onLongPressGesture(minimumDuration: 0.55) {
                    guard !showGlassPhraseOverlay else { return }
                    store.resetTasbih()
                }

                // Bottom Sacred Arabic Calligraphy (`ARAB TETEP DI BAWAH` — Pure Floating Calligraphy in Space!)
                WatchOverflowMarqueeText(
                    text: dhikr.arabic,
                    font: WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 17.5),
                    color: Color(red: 0.985, green: 0.975, blue: 0.935),
                    isRTL: true,
                    speed: 19.0,
                    gap: 28.0,
                    height: 24
                )
                .shadow(color: Color.black.opacity(0.72), radius: 4, x: 0, y: 1)
                .id("ar-\(dhikr.index)")
                .transition(
                    .asymmetric(
                        insertion: .offset(x: CGFloat(phraseSlideDirection) * 20).combined(with: .opacity),
                        removal: .offset(x: CGFloat(-phraseSlideDirection) * 20).combined(with: .opacity)
                    )
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
                .allowsHitTesting(false)
            }
            .blur(radius: showGlassPhraseOverlay ? 6.0 : 0)
            .scaleEffect(showGlassPhraseOverlay ? 0.96 : 1.0)
            .opacity(showGlassPhraseOverlay ? 0.34 : 1.0)
            .allowsHitTesting(!showGlassPhraseOverlay)
            .gesture(
                DragGesture(minimumDistance: 20)
                    .onEnded { val in
                        guard !showGlassPhraseOverlay else { return }
                        if abs(val.translation.width) > abs(val.translation.height) * 1.25 {
                            if val.translation.width < -22 {
                                stepDhikrPhrase(delta: 1)
                            } else if val.translation.width > 22 {
                                stepDhikrPhrase(delta: -1)
                            }
                        }
                    }
            )

            // 3. Seamless 1-Tap Frosted Liquid Glass Phrase Overlay (Triggered by Top-Left Small Circular Button!)
            if showGlassPhraseOverlay {
                WatchInlineLiquidGlassPhraseOverlay(
                    arabicFont: cfg.arabicFont,
                    selectedIndex: store.tasbihPhraseIdx,
                    onSelect: { idx in
                        phraseSlideDirection = idx >= store.tasbihPhraseIdx ? 1 : -1
                        store.selectDhikrPhrase(idx)
                        withAnimation(.spring(duration: 0.30, bounce: 0.08)) {
                            showGlassPhraseOverlay = false
                        }
                    },
                    onDismiss: {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        withAnimation(.spring(duration: 0.28, bounce: 0.08)) {
                            showGlassPhraseOverlay = false
                        }
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.94)))
                .zIndex(10)
            }

            // 4. Symmetric Floating Top Liquid Glass Orbs:
            //    Top-Left (`Pojok Kiri Atas`): Small Circular Phrase Picker Button (`Buletan Kecil`)
            //    Top-Right (`Pojok Kanan Atas`): Official Al-Qur'an Mode Switcher (or 33/99 Cycle Target inside overlay!)
            VStack {
                watchFloatingGlassBarContainer {
                    HStack(alignment: .center, spacing: 6) {
                        Button {
                            WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                            withAnimation(.spring(duration: 0.30, bounce: 0.10)) {
                                showGlassPhraseOverlay.toggle()
                            }
                        } label: {
                            Image(systemName: showGlassPhraseOverlay ? "xmark" : "list.bullet")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(spaceInk)
                                .contentTransition(.symbolEffect(.replace))
                                .frame(width: 30, height: 30)
                                .watchGlassOrb(prominent: true, isLight: false)
                        }
                        .buttonStyle(.plain)

                        Spacer(minLength: 4)

                        if showGlassPhraseOverlay {
                            HStack(spacing: 5) {
                                if store.tasbihCount > 0 {
                                    Button {
                                        store.resetTasbih()
                                    } label: {
                                        Image(systemName: "arrow.counterclockwise")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundStyle(spaceInk.opacity(0.86))
                                            .frame(width: 28, height: 28)
                                            .watchGlassOrb(prominent: false, isLight: false)
                                    }
                                    .buttonStyle(.plain)
                                }

                                Button {
                                    store.toggleTasbihCycle()
                                } label: {
                                    Text("\(cycle)")
                                        .font(.system(size: 11.5, weight: .bold, design: .rounded).monospacedDigit())
                                        .foregroundStyle(spaceInk)
                                        .contentTransition(.numericText(value: Double(cycle)))
                                        .padding(.horizontal, 10)
                                        .frame(height: 28)
                                        .watchGlassCapsule(prominent: true, isLight: false)
                                }
                                .buttonStyle(.plain)
                            }
                            .transition(.opacity.combined(with: .scale(scale: 0.90)))
                        } else {
                            Button(action: onSwitchToQuran) {
                                WatchAppLogoGlyph(size: 16.5, color: spaceInk)
                                    .frame(width: 30, height: 30)
                                    .watchGlassOrb(prominent: true, isLight: false)
                            }
                            .buttonStyle(.plain)
                            .transition(.opacity.combined(with: .scale(scale: 0.90)))
                        }
                    }
                }
                .padding(.horizontal, 13)
                .padding(.top, 31)

                Spacer(minLength: 0)
            }
            .zIndex(20)
        }
        .toolbar(.hidden, for: .navigationBar)
        .environment(\.colorScheme, .dark)
        .ignoresSafeArea()
        #if targetEnvironment(simulator)
        .onAppear {
            let activeScene = ProcessInfo.processInfo.environment["WATCH_CAPTURE_SCENE"] ?? UserDefaults.standard.string(forKey: "watch.simActiveScene") ?? ""
            showGlassPhraseOverlay = (activeScene == "watch_14_dzikir_phrase_picker_overlay" || activeScene.hasSuffix("__11_dzikir_phrase_picker"))
        }
        .onReceive(NotificationCenter.default.publisher(for: .watchSimulatorSceneChanged)) { note in
            if let scene = note.object as? String {
                withAnimation(.spring(duration: 0.26, bounce: 0.08)) {
                    showGlassPhraseOverlay = (scene == "watch_14_dzikir_phrase_picker_overlay" || scene.hasSuffix("__11_dzikir_phrase_picker"))
                }
            }
        }
        #endif
        .focusable(!showGlassPhraseOverlay)
        .digitalCrownRotation(
            $crownAccumulator,
            from: -10000,
            through: 10000,
            by: 1.0,
            sensitivity: .medium,
            isContinuous: true,
            isHapticFeedbackEnabled: cfg.crownHapticsEnabled
        )
        .onChange(of: crownAccumulator) { _, nextVal in
            guard !showGlassPhraseOverlay else { return }
            let step = Int(nextVal.rounded())
            if step != lastCrownStep {
                lastCrownStep = step
                triggerDzikirStep()
            }
        }
    }
}

/// Sleek 1-Tap Frosted watchOS 26 Liquid Glass Phrase Deck Floating Over the Softly Blurred Glowing Moon
private struct WatchInlineLiquidGlassPhraseOverlay: View {
    let arabicFont: QuranWatchArabicFont
    let selectedIndex: Int
    let onSelect: (Int) -> Void
    let onDismiss: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.opacity(0.36)
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 6) {
                        // Top clearance so phrase cards glide cleanly below the floating top-left close orb & 33/99 pill!
                        Color.clear.frame(height: 64)

                        ForEach(WatchDhikrPhrase.catalog) { item in
                            let isSelected = (item.index == selectedIndex)
                            Button {
                                onSelect(item.index)
                            } label: {
                                VStack(alignment: .leading, spacing: 2.5) {
                                    WatchOverflowMarqueeText(
                                        text: item.arabic,
                                        font: WatchQuranRepository.arabicFont(choice: arabicFont, size: 14.5),
                                        color: isSelected ? Color(red: 1.0, green: 0.94, blue: 0.78) : Color.white.opacity(0.90),
                                        isRTL: true,
                                        speed: 18.0,
                                        gap: 24.0,
                                        height: 20
                                    )

                                    WatchOverflowMarqueeText(
                                        text: item.latin,
                                        font: .system(size: 11.0, weight: isSelected ? .semibold : .medium),
                                        color: isSelected ? Color.white : Color.white.opacity(0.70),
                                        isRTL: false,
                                        speed: 18.0,
                                        gap: 22.0,
                                        height: 16
                                    )
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .watchGlassCard(cornerRadius: 15, prominent: isSelected, isLight: false)
                            }
                            .buttonStyle(.plain)
                            .id(item.index)
                        }

                        Color.clear.frame(height: 16)
                    }
                    .padding(.horizontal, 14)
                }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                        proxy.scrollTo(selectedIndex, anchor: .center)
                    }
                }
            }
        }
    }
}
