import SwiftUI
import CoreSpotlight

#if targetEnvironment(simulator)
extension Notification.Name {
    static let quranSimulatorSceneChanged = Notification.Name("quranSimulatorSceneChanged")
    static let quranSimulatorDismissModals = Notification.Name("quranSimulatorDismissModals")
}
#endif

@main
struct AlQuranApp: App {
    @StateObject private var repository = QuranRepository()
    @StateObject private var store = QuranStore()
    @StateObject private var audio = QuranAudioPlayer()
    @StateObject private var tafsir = QuranTafsirService()
    private let qibla = QuranQiblaService.shared

    var body: some Scene {
        WindowGroup {
            AlQuranRootView()
                .environment(\.quranAudioRef, audio)
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(audio)
                .environmentObject(tafsir)
                .environmentObject(qibla)
                .task {
                    QuranPrayerNotifier.shared.configure()
                    QuranPrayerNotifier.shared.onNotificationRoute = { kind in
                        switch kind {
                        case "fasting":
                            store.openFastingPage()
                        case "hilal_ramadan":
                            store.openHijriCalendarPage()
                        case "kahf":
                            store.openSurah(18, ayah: 1, page: 293)
                        case "mulk":
                            store.openSurah(67, ayah: 1, page: 562)
                        case "adhkar":
                            store.openAdhkar(category: .morning)
                        case "today_agenda":
                            store.selectedTab = .search
                            store.agendaNavigationPath = []
                        default:
                            store.openPrayerTimesPage()
                        }
                    }
                    await repository.loadIfNeeded()
                    audio.attach(
                        repository: repository,
                        reciter: store.selectedReciter,
                        autoAdvance: store.autoAdvanceSurah,
                        language: store.language,
                        useTranslatedNames: store.isTranslationOnlyActive
                    )
                    #if targetEnvironment(simulator)
                    let isDaemonCapture = (ProcessInfo.processInfo.environment["QURAN_CAPTURE_DAEMON"] == "1")
                    let isMockupCapture: Bool
                    if isDaemonCapture {
                        isMockupCapture = true
                        startSimulatorCaptureDaemon()
                    } else {
                        isMockupCapture = await applyMockupCaptureSceneIfNeeded()
                    }
                    #else
                    let isMockupCapture = false
                    #endif
                    QuranCloudSyncService.shared.attach(to: store)
                    if !isMockupCapture {
                        QuranSpotlightService.shared.indexCatalogIfNeeded(surahs: repository.surahs)
                        let lastPos = store.lastRead
                        QuranSpotlightService.shared.donateActiveSearchActivity(
                            surah: repository.surah(lastPos?.surahNumber ?? 1),
                            ayahNumber: lastPos?.ayahNumber ?? 1,
                            page: lastPos?.page ?? 1,
                            language: store.language
                        )
                        let nameMap = Dictionary(uniqueKeysWithValues: repository.surahs.map { ($0.number, $0.name) })
                        QuranSpotlightService.shared.scheduleUserContentReindex(
                            bookmarks: store.bookmarks,
                            highlights: store.textHighlights,
                            notes: store.journalNotes.filter { !$0.isLocked },
                            agendaTasksByDate: store.agendaTasksByDate,
                            surahNamesByNumber: nameMap
                        )
                        store.ingestInteractiveWidgetUpdates()
                        store.syncPrayerNotifications()
                        store.syncPrayerLiveActivity()
                    }
                }
        }
    }

    #if targetEnvironment(simulator)
    private static var didSeedSimulatorBaseFixtures: Bool = false
    private static let simulatorPrimaryNoteID = UUID()
    private static let simulatorFiveWidgets: [HomeWidgetSlot] = [
        HomeWidgetSlot(size: .medium, kind: .prayerSky),
        HomeWidgetSlot(size: .small, kind: .lunarStreak),
        HomeWidgetSlot(size: .small, kind: .qibla),
        HomeWidgetSlot(size: .medium, kind: .fasting),
        HomeWidgetSlot(size: .medium, kind: .dailyVerse)
    ]
    private static let simulatorThreeWidgets: [HomeWidgetSlot] = Array(simulatorFiveWidgets.prefix(3))
    private static let simulatorDefaultHighlights: [QuranTextHighlight] = [
        QuranTextHighlight(
            surahNumber: 55,
            ayahNumber: 13,
            layer: .translationEN,
            startUTF16Offset: 0,
            endUTF16Offset: 49,
            selectedText: "So which of the favors of your Lord would you deny?",
            color: .amber,
            note: "Recurring refrain across Surah Ar-Rahman reminding the heart of both seen and unseen blessings.",
            isPinned: true
        ),
        QuranTextHighlight(
            surahNumber: 94,
            ayahNumber: 5,
            endAyahNumber: 6,
            layer: .arabic,
            startUTF16Offset: 0,
            endUTF16Offset: 26,
            selectedText: "فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا",
            color: .sky,
            note: "Definite al-'usr paired with indefinite yusran — one hardship surrounded by two distinct eases.",
            isPinned: false
        )
    ]

    private static func simulatorSceneHasModal(_ scene: String) -> Bool {
        scene.contains("add_widgets_drawer")
            || scene.contains("display_font_drawer")
            || scene.contains("qibla_compass")
            || scene.contains("_qibla_")
            || scene.contains("_widgets_")
    }

    private static func simulatorSettleDurationNs(for scene: String) -> UInt64 {
        if scene.hasPrefix("iphone_theme__") {
            if scene.hasSuffix("__01_start_bismillah") {
                return 1_200_000_000
            }
            if simulatorSceneHasModal(scene)
                || scene.hasSuffix("__08_home_audio_dock")
                || scene.hasSuffix("__09_reader_ayah_tajwid")
                || scene.hasSuffix("__10_reader_mushaf")
                || scene.hasSuffix("__11_reader_tafsir_tadabbur")
                || scene.hasSuffix("__20_journal_editor")
                || scene.hasSuffix("__27_settings_apple_watch") {
                return 1_000_000_000
            }
            if scene.hasSuffix("__04_home_scrolled_morph") || scene.hasSuffix("__24_me_scrolled_streak_pill") {
                return 880_000_000
            }
            return 760_000_000
        }
        return scene.contains("_start_") ? 2_200_000_000 : 1_650_000_000
    }

    @MainActor
    private func startSimulatorCaptureDaemon() {
        Task { @MainActor in
            guard let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
                return
            }
            let readyURL = docsDir.appendingPathComponent("sim_ready.txt")
            let sceneURL = docsDir.appendingPathComponent("sim_scene.txt")
            let ackURL = docsDir.appendingPathComponent("sim_ack.txt")

            let initialScene = ProcessInfo.processInfo.environment["QURAN_INITIAL_SCENE"] ?? "ipad_03_home_clean_surah_light"
            _ = await applyMockupCaptureSceneIfNeeded(sceneOverride: initialScene)
            try? await Task.sleep(nanoseconds: 1_100_000_000)
            try? "READY".write(to: readyURL, atomically: true, encoding: .utf8)

            var lastProcessedScene = ""
            while !Task.isCancelled {
                if let raw = try? String(contentsOf: sceneURL, encoding: .utf8) {
                    let nextScene = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !nextScene.isEmpty && nextScene != lastProcessedScene {
                        let prevScene = lastProcessedScene
                        lastProcessedScene = nextScene
                        if nextScene == "__RUN_IPAD_USAGE_TOUR__" {
                            await runInteractivePadUsageSimulationTour()
                            try? nextScene.write(to: ackURL, atomically: true, encoding: .utf8)
                        } else {
                            if Self.simulatorSceneHasModal(prevScene) {
                                NotificationCenter.default.post(name: .quranSimulatorDismissModals, object: nil)
                                store.showStackCustomizerSheet = false
                                store.showQiblaSheet = false
                                store.showWidgetGuideSheet = false
                                store.showQuickJumpSheet = false
                                try? await Task.sleep(nanoseconds: 420_000_000)
                            }
                            _ = await applyMockupCaptureSceneIfNeeded(sceneOverride: nextScene)
                            NotificationCenter.default.post(name: .quranSimulatorSceneChanged, object: nextScene)
                            let settleNs = Self.simulatorSettleDurationNs(for: nextScene)
                            try? await Task.sleep(nanoseconds: settleNs)
                            try? nextScene.write(to: ackURL, atomically: true, encoding: .utf8)
                        }
                    }
                }
                try? await Task.sleep(nanoseconds: 80_000_000)
            }
        }
    }

    @MainActor
    private func runInteractivePadUsageSimulationTour() async {
        // 1. Already pre-staged on Bismillah Start Page -> Theme Wheel Preview -> Unlock straight into Home!
        try? await Task.sleep(nanoseconds: 1_100_000_000)
        withAnimation(QuranLiquidSpring.morph) {
            store.selectedTheme = .madinah
        }
        try? await Task.sleep(nanoseconds: 900_000_000)
        withAnimation(QuranLiquidSpring.morph) {
            store.selectedTheme = .mist
        }
        try? await Task.sleep(nanoseconds: 800_000_000)
        store.selectedTab = .read
        withAnimation(QuranLiquidSpring.viscous) {
            store.hasCompletedOnboarding = true
        }
        try? await Task.sleep(nanoseconds: 1_100_000_000)

        // 2. Show Floating Top Pill -> Smoothly Activate `[ ◧ ]` iPadOS 26 Tiled Liquid Glass Sidebar -> Reveal 4-Col Bento Widgets
        QuranChromeOrchestrator.shared.setPadSidebarExpanded(false, animated: false)
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        QuranChromeOrchestrator.shared.setPadSidebarExpanded(true, animated: true)
        try? await Task.sleep(nanoseconds: 1_300_000_000)

        withAnimation(QuranLiquidSpring.morph) {
            store.homeWidgetSlots = [
                HomeWidgetSlot(size: .medium, kind: .prayerSky),
                HomeWidgetSlot(size: .small, kind: .lunarStreak),
                HomeWidgetSlot(size: .small, kind: .qibla),
                HomeWidgetSlot(size: .medium, kind: .fasting),
                HomeWidgetSlot(size: .medium, kind: .dailyVerse)
            ]
        }
        try? await Task.sleep(nanoseconds: 1_500_000_000)

        // 3. Smooth Scroll Down Home (Hero + Bento Widgets Morph into Docked Glass Orb & Unified 2-Col Surahs 1..114 Glide!) -> Back Up
        QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: 540, animated: true)
        try? await Task.sleep(nanoseconds: 1_650_000_000)
        QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: 0, animated: true)
        try? await Task.sleep(nanoseconds: 1_450_000_000)

        // 4. Switch to 30-Juz 2-Column Sheet -> Inline Smart Search ("2:255" Ayat Kursi) -> Back to Surah List
        NotificationCenter.default.post(name: .quranSimulatorSceneChanged, object: "ipad_06_home_juz_table_light")
        try? await Task.sleep(nanoseconds: 1_350_000_000)
        NotificationCenter.default.post(name: .quranSimulatorSceneChanged, object: "ipad_07_home_smart_search_light")
        try? await Task.sleep(nanoseconds: 1_750_000_000)
        NotificationCenter.default.post(name: .quranSimulatorSceneChanged, object: "ipad_04_home_bento_widgets_light")
        try? await Task.sleep(nanoseconds: 850_000_000)

        // 5. Surah Ar-Rahman Reader -> Word-by-Word Audio Sync -> Tajwid Droplet -> Side-by-Side Split-Sanctuary Tafsir -> Display & Font Drawer -> Mushaf -> Hifz
        store.openSurah(55, ayah: 1, page: 531, mode: .ayahList)
        store.audioLyricBarMode = .wordByWord
        await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 55, ayah: 2, wordPosition: 1, wordFill: 0.45, language: store.language)
        store.isAudioCurrentlyPlaying = true
        try? await Task.sleep(nanoseconds: 900_000_000)
        await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 55, ayah: 2, wordPosition: 2, wordFill: 0.72, language: store.language)
        NotificationCenter.default.post(name: .quranSimulatorSceneChanged, object: "ipad_10_reader_ayah_tajwid_light")
        try? await Task.sleep(nanoseconds: 1_450_000_000)

        NotificationCenter.default.post(name: .quranSimulatorSceneChanged, object: "ipad_14_reader_split_tafsir_light")
        try? await Task.sleep(nanoseconds: 1_900_000_000)

        NotificationCenter.default.post(name: .quranSimulatorSceneChanged, object: "ipad_17_reader_display_font_drawer_light")
        try? await Task.sleep(nanoseconds: 1_650_000_000)
        NotificationCenter.default.post(name: .quranSimulatorSceneChanged, object: "ipad_12_reader_mushaf_light")
        audio.stop()
        store.isAudioCurrentlyPlaying = false
        withAnimation(QuranLiquidSpring.viscous) {
            store.readerDisplayMode = .mushafPage
        }
        try? await Task.sleep(nanoseconds: 1_650_000_000)

        withAnimation(QuranLiquidSpring.viscous) {
            store.readerDisplayMode = .ayahList
            store.hifzBlurMode = .arabicOnly
        }
        try? await Task.sleep(nanoseconds: 1_550_000_000)
        store.hifzBlurMode = .off

        // 6. Today Dual-Pane Hijri Calendar & Daily Routine Habits -> Prayer Times -> Fasting -> Qibla Compass
        store.navigationPath = []
        try? await Task.sleep(nanoseconds: 450_000_000)
        store.selectedTab = .search
        try? await Task.sleep(nanoseconds: 1_450_000_000)
        let todayKey = QuranStore.dateKey(for: Date())
        if var items = store.agendaTasksByDate[todayKey], items.count > 1 {
            withAnimation(QuranLiquidSpring.morph) {
                items[1].isCompleted = true
                store.agendaTasksByDate[todayKey] = items
            }
        }
        try? await Task.sleep(nanoseconds: 1_100_000_000)

        store.selectedTab = .read
        try? await Task.sleep(nanoseconds: 350_000_000)
        store.openPrayerTimesPage()
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        store.navigationPath = []
        try? await Task.sleep(nanoseconds: 450_000_000)
        store.openFastingPage()
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        store.navigationPath = []
        try? await Task.sleep(nanoseconds: 450_000_000)
        store.showQiblaSheet = true
        try? await Task.sleep(nanoseconds: 1_550_000_000)
        store.showQiblaSheet = false
        try? await Task.sleep(nanoseconds: 450_000_000)

        // 7. Journal Timeline -> Mood Scrub -> Full Stationery Note Editor -> Highlights
        store.selectedTab = .bookmarks
        NotificationCenter.default.post(name: .quranSimulatorSceneChanged, object: "ipad_24_journal_timeline_light")
        try? await Task.sleep(nanoseconds: 1_450_000_000)
        withAnimation(QuranLiquidSpring.morph) {
            store.dailyMoodValenceByDate[todayKey] = 0.90
            store.dailyMoodByDate[todayKey] = DailyJournalMood.from(valence: 0.90)
        }
        try? await Task.sleep(nanoseconds: 950_000_000)
        if let firstID = store.journalNotes.first?.id {
            store.pendingOpenNoteID = firstID
        }
        try? await Task.sleep(nanoseconds: 1_750_000_000)
        NotificationCenter.default.post(name: .quranSimulatorSceneChanged, object: "ipad_27_journal_highlights_light")
        try? await Task.sleep(nanoseconds: 1_450_000_000)

        // 8. Me Dashboard -> Apple Watch Studio -> Dusk Dark Mode Finale on Home Bento + Open Sidebar
        store.selectedTab = .settings
        store.pendingSettingsSubpageRaw = "__root__"
        try? await Task.sleep(nanoseconds: 1_700_000_000)
        store.pendingSettingsSubpageRaw = "appleWatch"
        try? await Task.sleep(nanoseconds: 1_650_000_000)

        store.pendingSettingsSubpageRaw = "__root__"
        store.selectedTheme = .dusk
        store.appearanceMode = .dark
        AppearanceMode.applyWindowInterfaceStyle(.dark)
        store.selectedTab = .read
        QuranChromeOrchestrator.shared.setPadSidebarExpanded(true, animated: true)
        try? await Task.sleep(nanoseconds: 2_000_000_000)
    }

    @MainActor
    private func applyMockupCaptureSceneIfNeeded(sceneOverride: String? = nil) async -> Bool {
        let resolvedScene = sceneOverride ?? ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"] ?? ""
        guard !resolvedScene.isEmpty else {
            return false
        }
        let scene = resolvedScene
        UserDefaults.standard.set(scene, forKey: "alquran.simActiveScene")
        store.prayerNotificationsEnabled = false
        store.prayerCityPresetID = "jakarta"
        store.autoSpecialDayThemeEnabled = false
        store.activeSpecialOccasionOverlay = nil
        store.showRamadanWelcomeOverlay = false
        store.showWidgetGuideSheet = false
        store.showStackCustomizerSheet = false
        store.showQiblaSheet = false
        store.showQuickJumpSheet = false
        UserDefaults.standard.set(true, forKey: "alquran.devSimulateWatchConnected")
        qibla.seedSimulatorAcceptedState()
        if !Self.didSeedSimulatorBaseFixtures {
            await QuranPrayerNotifier.shared.refreshAuthorizationStatus()
        }
        store.language = .english
        store.showTajwid = true
        store.showTranslation = true
        store.showTransliteration = false
        store.arabicFontChoice = .amiriQuran
        store.readerDisplayMode = .ayahList
        store.hifzBlurMode = .off
        store.audioWordSyncEnabled = true
        store.audioLyricBarMode = .arabicAyahLine
        store.tasbihCount = 21
        if !scene.hasPrefix("iphone_theme__") {
            store.homeWidgetSlots = []
        }
        audio.stop()
        store.isAudioCurrentlyPlaying = false

        let arRahmanPos = QuranReadingPosition(surahNumber: 55, ayahNumber: 13, page: 531, juz: 27, updatedAt: Date())
        let alKahfPos = QuranReadingPosition(surahNumber: 18, ayahNumber: 10, page: 294, juz: 15, updatedAt: Date())
        let alMulkPos = QuranReadingPosition(surahNumber: 67, ayahNumber: 1, page: 562, juz: 29, updatedAt: Date())

        // Fast-path for 15-theme x 28-section iPhone matrix: seed heavy 48-day fixtures ONCE!
        if scene.hasPrefix("iphone_theme__") {
            if !Self.didSeedSimulatorBaseFixtures {
                Self.didSeedSimulatorBaseFixtures = true
                store.readPagesToday = [531, 532, 533, 534, 535]
                store.readPagesAllTime = Set(1...186)
                store.dailyPageGoal = 4
                store.userDisplayName = "Ivan Affriandi"
                store.hasCompletedStartNamePrompt = true
                store.qadhaTargetDays = 7
                store.qadhaCompletedDays = 4

                let cal = Calendar.current
                let todayStart = cal.startOfDay(for: Date())
                let pageCountsPattern = [5, 4, 6, 4, 3, 5, 4, 7, 4, 5, 2, 4, 6, 5, 4, 3, 5, 4, 6, 4, 5, 4, 3, 6, 4, 5, 4, 4, 5, 6]
                let moodPattern: [Double] = [0.68, 0.88, 0.42, -0.36, 0.0, 0.54, 0.92, -0.68, 0.34, 0.76, -0.18, 0.46, 0.84, 0.0, -0.78, 0.62, 0.95, 0.38]
                for dayOffset in 0..<48 {
                    guard let d = cal.date(byAdding: .day, value: -dayOffset, to: todayStart) else { continue }
                    let k = QuranStore.dateKey(for: d)
                    store.activeHabitDateKeys.insert(k)
                    let pCount = pageCountsPattern[dayOffset % pageCountsPattern.count]
                    let basePage = ((dayOffset * 4) % 580) + 1
                    var entry = DailyWorshipEntry()
                    entry.readPages = Set(basePage..<(basePage + pCount))
                    if dayOffset == 0 {
                        entry.completedPrayers = ["fajr", "dhuhr", "asr"]
                        entry.charityDone = true
                    } else if dayOffset % 5 == 0 {
                        entry.completedPrayers = ["fajr", "dhuhr", "maghrib", "isha"]
                    } else {
                        entry.completedPrayers = ["fajr", "dhuhr", "asr", "maghrib", "isha"]
                    }
                    store.dailyWorshipByDate[k] = entry
                    if dayOffset % 4 == 1 {
                        store.fastedDateKeys.insert(k)
                    }
                    if dayOffset < moodPattern.count {
                        let v = moodPattern[dayOffset]
                        store.dailyMoodValenceByDate[k] = v
                        if let mapped = DailyJournalMood.from(valence: v) {
                            store.dailyMoodByDate[k] = mapped
                        }
                    }
                }
                UserDefaults.standard.set(QuranStore.dateKey(for: todayStart), forKey: "alquran.lastStreakDate")
                store.streakDays = 48
                store.recalculateUnifiedHabitStreak()

                let voiceWave: [Float] = [
                    0.18, 0.34, 0.56, 0.42, 0.78, 0.92, 0.66, 0.38,
                    0.52, 0.84, 0.71, 0.44, 0.29, 0.62, 0.88, 0.74,
                    0.49, 0.35, 0.68, 0.81, 0.54, 0.32, 0.46, 0.24
                ]
                var seededNotes: [QuranJournalNote] = []
                if let s55 = repository.surah(55), let a13 = repository.ayah(surah: 55, ayah: 13) {
                    let q55 = QuotedVerse(surah: s55, ayah: a13)
                    let introText = "Paused after Fajr reflecting on 2:255 and how every quiet breath is already a sign of mercy."
                    var note1 = QuranJournalNote(
                        id: Self.simulatorPrimaryNoteID,
                        title: "Gratitude after Fajr",
                        body: introText,
                        tags: [],
                        tint: .sky,
                        paperStyle: .plain,
                        atmosphere: .fajrMist,
                        quotedVerses: [q55],
                        blocks: [
                            .text(id: UUID(), plainText: introText, rtfBase64: nil),
                            .quote(id: UUID(), verse: q55),
                            .voiceNote(id: UUID(), fileName: "fajr-reflection.m4a", durationSeconds: 18.0, waveformSamples: voiceWave),
                            .text(id: UUID(), plainText: "Keep returning gently to remembrance throughout the day.", rtfBase64: nil)
                        ],
                        isPinned: true,
                        createdAt: Date().addingTimeInterval(-3600),
                        updatedAt: Date().addingTimeInterval(-3600)
                    )
                    note1.syncDerivedFields()
                    seededNotes.append(note1)
                }
                if let s94 = repository.surah(94), let a5 = repository.ayah(surah: 94, ayah: 5) {
                    seededNotes.append(
                        QuranJournalNote(
                            title: "Ease alongside hardship",
                            body: "Ease does not arrive only after difficulty ends — it is already woven right beside it.",
                            tags: [],
                            tint: .lavender,
                            paperStyle: .plain,
                            atmosphere: .lavenderDusk,
                            quotedVerses: [QuotedVerse(surah: s94, ayah: a5)],
                            isPinned: false,
                            createdAt: Date().addingTimeInterval(-93600),
                            updatedAt: Date().addingTimeInterval(-93600)
                        )
                    )
                }
                store.journalNotes = seededNotes
                store.trashedJournalNotes = [
                    QuranJournalNote(
                        title: "Draft Notes on Patience (Sabr)",
                        body: "Early scratchpad lines from last week — automatically kept in Trash for 30 days before permanent removal.",
                        tags: [],
                        tint: .amber,
                        paperStyle: .plain,
                        atmosphere: .none,
                        quotedVerses: [],
                        isPinned: false,
                        createdAt: Date().addingTimeInterval(-172_800),
                        updatedAt: Date().addingTimeInterval(-86_400),
                        deletedAt: Date().addingTimeInterval(-86_400)
                    )
                ]
                let todayKey = QuranStore.dateKey(for: Date())
                store.dailyMoodValenceByDate[todayKey] = 0.68
                store.dailyMoodByDate[todayKey] = DailyJournalMood.from(valence: 0.68)
                store.agendaTasksByDate[todayKey] = [
                    AgendaTaskItem(
                        title: "Fajr & Morning Adhkar",
                        notes: "Ayatul Kursi & 3 Qul",
                        isCompleted: true,
                        scheduledHour: 5,
                        scheduledMinute: 15,
                        reminderEnabled: true
                    ),
                    AgendaTaskItem(
                        title: "Surah Al-Kahf Reading",
                        notes: "Pages 293 – 304",
                        isCompleted: false,
                        scheduledHour: 16,
                        scheduledMinute: 30,
                        reminderEnabled: true
                    ),
                    AgendaTaskItem(
                        title: "Evening Tadabbur & Journal",
                        notes: "Surah Ar-Rahman reflection",
                        isCompleted: false,
                        scheduledHour: 18,
                        scheduledMinute: 20,
                        reminderEnabled: false
                    )
                ]
                store.recentPositions = [arRahmanPos, alKahfPos, alMulkPos]
            }

            let parts = scene.components(separatedBy: "__")
            guard parts.count >= 4,
                  let targetTheme = QuranAppTheme(rawValue: parts[1]) else {
                return false
            }
            let isDark = (parts[2] == "dark")
            let sectionKey = parts[3]

            store.selectedTheme = targetTheme
            store.appearanceMode = isDark ? .dark : .light
            store.textHighlights = (sectionKey == "12_reader_hifz_mode") ? [] : Self.simulatorDefaultHighlights
            store.pendingOpenNoteID = nil
            store.pendingSettingsSubpageRaw = nil

            let staysInReader = sectionKey.hasPrefix("09_reader_")
                || sectionKey.hasPrefix("10_reader_")
                || sectionKey.hasPrefix("11_reader_")
                || sectionKey.hasPrefix("12_reader_")
                || sectionKey.hasPrefix("13_reader_")

            if !staysInReader && (!store.navigationPath.isEmpty || !store.agendaNavigationPath.isEmpty) {
                var tx = Transaction()
                tx.disablesAnimations = true
                withTransaction(tx) {
                    store.navigationPath = []
                    store.agendaNavigationPath = []
                }
                try? await Task.sleep(nanoseconds: 140_000_000)
            }

            if !sectionKey.contains("_journal_") {
                store.isEditingJournalNote = false
                store.isInsideHighlightsSubpage = false
                store.isInsideJournalTrashSubpage = false
                store.isInsideLockedVaultSubpage = false
            }
            if !sectionKey.contains("_settings_") {
                store.isInsideSettingsSubpage = false
            }

            let defaultPos = isDark ? alMulkPos : arRahmanPos
            store.lastRead = defaultPos

            switch sectionKey {
            case "01_start_bismillah":
                store.selectedTab = .read
                store.hasCompletedStartNamePrompt = true
                store.hasCompletedOnboarding = false
            case "02_home_surah":
                store.hasCompletedOnboarding = true
                store.homeWidgetSlots = []
                store.selectedTab = .read
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: -999, animated: false)
                }
            case "03_home_bento_widgets":
                store.hasCompletedOnboarding = true
                store.homeWidgetSlots = Self.simulatorFiveWidgets
                store.selectedTab = .read
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: -999, animated: false)
                }
            case "04_home_scrolled_morph":
                store.hasCompletedOnboarding = true
                store.homeWidgetSlots = Self.simulatorFiveWidgets
                store.selectedTab = .read
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: 920, animated: false)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: 920, animated: false)
                }
            case "05_home_juz", "06_home_smart_search":
                store.hasCompletedOnboarding = true
                store.homeWidgetSlots = []
                store.selectedTab = .read
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: -999, animated: false)
                }
            case "07_home_add_widgets_drawer":
                store.hasCompletedOnboarding = true
                store.homeWidgetSlots = Self.simulatorThreeWidgets
                store.selectedTab = .read
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: -999, animated: false)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                    store.showStackCustomizerSheet = true
                }
            case "08_home_audio_dock":
                store.hasCompletedOnboarding = true
                store.homeWidgetSlots = []
                store.lastRead = alKahfPos
                store.selectedTab = .read
                store.audioLyricBarMode = .arabicAyahLine
                await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 18, ayah: 10, wordPosition: 4, wordFill: 0.62, language: store.language)
                store.isAudioCurrentlyPlaying = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: -999, animated: false)
                }
            case "09_reader_ayah_tajwid":
                store.hasCompletedOnboarding = true
                store.selectedTab = .read
                let sNum = isDark ? 67 : 55
                let pNum = isDark ? 562 : 531
                store.openSurah(sNum, ayah: 1, page: pNum, mode: .ayahList)
                store.audioLyricBarMode = .wordByWord
                await audio.seedSimulatorShowcasePlayback(repository: repository, surah: sNum, ayah: isDark ? 1 : 2, wordPosition: isDark ? 3 : 2, wordFill: 0.68, language: store.language)
                store.isAudioCurrentlyPlaying = true
            case "10_reader_mushaf":
                store.hasCompletedOnboarding = true
                store.selectedTab = .read
                store.readerDisplayMode = .mushafPage
                store.openSurah(isDark ? 67 : 18, ayah: 1, page: isDark ? 562 : 293, mode: .mushafPage)
            case "11_reader_tafsir_tadabbur":
                store.hasCompletedOnboarding = true
                store.selectedTab = .read
                store.openSurah(isDark ? 67 : 55, ayah: 1, page: isDark ? 562 : 531, mode: .ayahList)
            case "12_reader_hifz_mode":
                store.hasCompletedOnboarding = true
                store.selectedTab = .read
                store.hifzBlurMode = .arabicOnly
                store.openSurah(94, ayah: 1, page: 596, mode: .ayahList)
            case "13_reader_display_font_drawer":
                store.hasCompletedOnboarding = true
                store.selectedTab = .read
                store.openSurah(isDark ? 67 : 55, ayah: 1, page: isDark ? 562 : 531, mode: .ayahList)
            case "14_calendar_today":
                store.hasCompletedOnboarding = true
                store.selectedTab = .search
            case "15_prayer_times":
                store.hasCompletedOnboarding = true
                store.selectedTab = .read
                store.openPrayerTimesPage()
            case "16_fasting_qadha":
                store.hasCompletedOnboarding = true
                store.selectedTab = .read
                store.openFastingPage()
            case "17_qibla_compass":
                store.hasCompletedOnboarding = true
                store.homeWidgetSlots = []
                store.selectedTab = .read
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: -999, animated: false)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                    store.showQiblaSheet = true
                }
            case "18_adhkar_tasbih":
                store.hasCompletedOnboarding = true
                store.selectedTab = .read
                store.openAdhkar(category: isDark ? .evening : .morning)
            case "19_journal_timeline", "20_journal_editor", "21_journal_highlights", "22_journal_trash":
                store.hasCompletedOnboarding = true
                store.selectedTab = .bookmarks
                if sectionKey == "20_journal_editor" {
                    store.pendingOpenNoteID = Self.simulatorPrimaryNoteID
                }
            case "23_me_dashboard":
                store.hasCompletedOnboarding = true
                store.selectedTab = .settings
                store.pendingSettingsSubpageRaw = "__root__"
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: -999, animated: false)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: -999, animated: false)
                }
            case "24_me_scrolled_streak_pill":
                store.hasCompletedOnboarding = true
                store.selectedTab = .settings
                store.pendingSettingsSubpageRaw = "__root__"
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: 270, animated: false)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
                    QuranChromeOrchestrator.shared.smoothScrollPrimaryScrollView(toY: 270, animated: false)
                }
            case "25_settings_overview":
                store.hasCompletedOnboarding = true
                store.selectedTab = .settings
                store.pendingSettingsSubpageRaw = "allSettings"
            case "26_settings_themes_atelier":
                store.hasCompletedOnboarding = true
                store.selectedTab = .settings
                store.pendingSettingsSubpageRaw = "themeAtelier"
            case "27_settings_apple_watch":
                store.hasCompletedOnboarding = true
                store.selectedTab = .settings
                store.pendingSettingsSubpageRaw = "appleWatch"
            case "28_settings_tajwid_guide":
                store.hasCompletedOnboarding = true
                store.selectedTab = .settings
                store.pendingSettingsSubpageRaw = "tajwidGuide"
            default:
                break
            }

            AppearanceMode.applyWindowInterfaceStyle(store.appearanceMode)
            QuranTabBarAnimator.syncStoreSubscreenState(store.isInsideFullSubscreen, animated: false)
            return true
        }

        store.readPagesToday = [531, 532, 533, 534, 535]
        store.readPagesAllTime = Set(1...186)
        store.dailyPageGoal = 4
        store.userDisplayName = "Ivan Affriandi"
        store.hasCompletedStartNamePrompt = true
        store.qadhaTargetDays = 7
        store.qadhaCompletedDays = 4

        let isDuskScene = scene.contains("dusk")
        let noteTintPrimary: VerseHighlightColor = isDuskScene ? .lavender : .sky
        let noteAtmosPrimary: JournalPaperAtmosphere = isDuskScene ? .lavenderDusk : .fajrMist

        // Seed 48 consecutive days of realistic worship, reading pages, fasting & continuous mood spectrum history
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let pageCountsPattern = [5, 4, 6, 4, 3, 5, 4, 7, 4, 5, 2, 4, 6, 5, 4, 3, 5, 4, 6, 4, 5, 4, 3, 6, 4, 5, 4, 4, 5, 6]
        let moodPattern: [Double] = [0.68, 0.88, 0.42, -0.36, 0.0, 0.54, 0.92, -0.68, 0.34, 0.76, -0.18, 0.46, 0.84, 0.0, -0.78, 0.62, 0.95, 0.38]
        for dayOffset in 0..<48 {
            guard let d = cal.date(byAdding: .day, value: -dayOffset, to: todayStart) else { continue }
            let k = QuranStore.dateKey(for: d)
            store.activeHabitDateKeys.insert(k)
            let pCount = pageCountsPattern[dayOffset % pageCountsPattern.count]
            let basePage = ((dayOffset * 4) % 580) + 1
            var entry = DailyWorshipEntry()
            entry.readPages = Set(basePage..<(basePage + pCount))
            if dayOffset == 0 {
                entry.completedPrayers = ["fajr", "dhuhr", "asr"]
                entry.charityDone = true
            } else if dayOffset % 5 == 0 {
                entry.completedPrayers = ["fajr", "dhuhr", "maghrib", "isha"]
            } else {
                entry.completedPrayers = ["fajr", "dhuhr", "asr", "maghrib", "isha"]
            }
            store.dailyWorshipByDate[k] = entry
            if dayOffset % 4 == 1 {
                store.fastedDateKeys.insert(k)
            }
            if dayOffset < moodPattern.count {
                let v = moodPattern[dayOffset]
                store.dailyMoodValenceByDate[k] = v
                if let mapped = DailyJournalMood.from(valence: v) {
                    store.dailyMoodByDate[k] = mapped
                }
            }
        }
        UserDefaults.standard.set(QuranStore.dateKey(for: todayStart), forKey: "alquran.lastStreakDate")
        store.streakDays = 48
        store.recalculateUnifiedHabitStreak()

        let voiceWave: [Float] = [
            0.18, 0.34, 0.56, 0.42, 0.78, 0.92, 0.66, 0.38,
            0.52, 0.84, 0.71, 0.44, 0.29, 0.62, 0.88, 0.74,
            0.49, 0.35, 0.68, 0.81, 0.54, 0.32, 0.46, 0.24
        ]
        let primaryNoteID = UUID()
        var seededNotes: [QuranJournalNote] = []
        if let s55 = repository.surah(55), let a13 = repository.ayah(surah: 55, ayah: 13) {
            let q55 = QuotedVerse(surah: s55, ayah: a13)
            let introText = "Paused after Fajr reflecting on 2:255 and how every quiet breath is already a sign of mercy."
            var note1 = QuranJournalNote(
                id: primaryNoteID,
                title: "Gratitude after Fajr",
                body: introText,
                tags: [],
                tint: noteTintPrimary,
                paperStyle: .plain,
                atmosphere: noteAtmosPrimary,
                quotedVerses: [q55],
                blocks: [
                    .text(id: UUID(), plainText: introText, rtfBase64: nil),
                    .quote(id: UUID(), verse: q55),
                    .voiceNote(id: UUID(), fileName: "fajr-reflection.m4a", durationSeconds: 18.0, waveformSamples: voiceWave),
                    .text(id: UUID(), plainText: "Keep returning gently to remembrance throughout the day.", rtfBase64: nil)
                ],
                isPinned: true,
                createdAt: Date().addingTimeInterval(-3600),
                updatedAt: Date().addingTimeInterval(-3600)
            )
            note1.syncDerivedFields()
            seededNotes.append(note1)
        }
        if let s94 = repository.surah(94), let a5 = repository.ayah(surah: 94, ayah: 5) {
            seededNotes.append(
                QuranJournalNote(
                    title: "Ease alongside hardship",
                    body: "Ease does not arrive only after difficulty ends — it is already woven right beside it.",
                    tags: [],
                    tint: isDuskScene ? .sky : .lavender,
                    paperStyle: .plain,
                    atmosphere: isDuskScene ? .moonlitLake : .lavenderDusk,
                    quotedVerses: [QuotedVerse(surah: s94, ayah: a5)],
                    isPinned: false,
                    createdAt: Date().addingTimeInterval(-93600),
                    updatedAt: Date().addingTimeInterval(-93600)
                )
            )
        }
        store.journalNotes = seededNotes
        store.trashedJournalNotes = [
            QuranJournalNote(
                title: "Draft Notes on Patience (Sabr)",
                body: "Early scratchpad lines from last week — automatically kept in Trash for 30 days before permanent removal.",
                tags: [],
                tint: .amber,
                paperStyle: .plain,
                atmosphere: .none,
                quotedVerses: [],
                isPinned: false,
                createdAt: Date().addingTimeInterval(-172_800),
                updatedAt: Date().addingTimeInterval(-86_400),
                deletedAt: Date().addingTimeInterval(-86_400)
            )
        ]
        store.textHighlights = scene.contains("_hifz_") ? [] : [
            QuranTextHighlight(
                surahNumber: 55,
                ayahNumber: 13,
                layer: .translationEN,
                startUTF16Offset: 0,
                endUTF16Offset: 49,
                selectedText: "So which of the favors of your Lord would you deny?",
                color: .amber,
                note: "Recurring refrain across Surah Ar-Rahman reminding the heart of both seen and unseen blessings.",
                isPinned: true
            ),
            QuranTextHighlight(
                surahNumber: 94,
                ayahNumber: 5,
                endAyahNumber: 6,
                layer: .arabic,
                startUTF16Offset: 0,
                endUTF16Offset: 26,
                selectedText: "فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا",
                color: .sky,
                note: "Definite al-'usr paired with indefinite yusran — one hardship surrounded by two distinct eases.",
                isPinned: false
            )
        ]

        let todayKey = QuranStore.dateKey(for: Date())
        let todayValence: Double = isDuskScene ? 0.88 : 0.46
        store.dailyMoodValenceByDate[todayKey] = todayValence
        store.dailyMoodByDate[todayKey] = DailyJournalMood.from(valence: todayValence)
        store.agendaTasksByDate[todayKey] = [
            AgendaTaskItem(
                title: "Fajr & Morning Adhkar",
                notes: "Ayatul Kursi & 3 Qul",
                isCompleted: true,
                scheduledHour: 5,
                scheduledMinute: 15,
                reminderEnabled: true
            ),
            AgendaTaskItem(
                title: "Surah Al-Kahf Reading",
                notes: "Pages 293 – 304",
                isCompleted: false,
                scheduledHour: 16,
                scheduledMinute: 30,
                reminderEnabled: true
            ),
            AgendaTaskItem(
                title: "Evening Tadabbur & Journal",
                notes: "Surah Ar-Rahman reflection",
                isCompleted: false,
                scheduledHour: 18,
                scheduledMinute: 20,
                reminderEnabled: false
            )
        ]

        // Multi-Theme & Multi-Mode Complete WWDC Showcase Matrix
        let resolvedTheme: QuranAppTheme = {
            if scene.contains("madinah") { return .madinah }
            if scene.contains("linen") { return .linen }
            if scene.contains("dusk") { return .dusk }
            return .mist
        }()
        let resolvedDark: Bool = scene.hasSuffix("_dark")
        store.selectedTheme = resolvedTheme
        store.appearanceMode = resolvedDark ? .dark : .light
        store.hasCompletedOnboarding = true
        if !store.navigationPath.isEmpty || !store.agendaNavigationPath.isEmpty {
            var tx = Transaction()
            tx.disablesAnimations = true
            withTransaction(tx) {
                store.navigationPath = []
                store.agendaNavigationPath = []
            }
            try? await Task.sleep(nanoseconds: 420_000_000)
        }
        store.pendingOpenNoteID = nil
        store.pendingSettingsSubpageRaw = nil

        switch scene {
        case "dusk_start_dark", "mist_start_dark", "wwdc_start_dark":
            store.hasCompletedOnboarding = false
        case "mist_start_light", "dusk_start_light", "wwdc_start_light":
            store.hasCompletedOnboarding = false
        case "wwdc_special_ramadan_dark":
            store.selectedTheme = .ramadan
            store.appearanceMode = .dark
            store.lastRead = alKahfPos
            store.activeSpecialOccasionOverlay = .ramadan
        case "wwdc_special_jumuah_light":
            store.selectedTheme = .jumuah
            store.appearanceMode = .light
            store.lastRead = alKahfPos
            store.activeSpecialOccasionOverlay = .jumuah
        case "wwdc_special_nuzulul_dark":
            store.selectedTheme = .ramadan
            store.appearanceMode = .dark
            store.lastRead = alMulkPos
            store.activeSpecialOccasionOverlay = .nuzululQuran
        case "mist_home_light", "wwdc_home_mist_light":
            store.lastRead = arRahmanPos
            store.selectedTab = .read
        case "mist_home_dark":
            store.lastRead = alMulkPos
            store.selectedTab = .read
        case "dusk_home_light":
            store.lastRead = alKahfPos
            store.selectedTab = .read
        case "dusk_home_dark", "wwdc_home_dusk_dark":
            store.lastRead = alMulkPos
            store.selectedTab = .read
        case "dusk_home_audio_light", "mist_home_audio_light":
            store.lastRead = alKahfPos
            store.selectedTab = .read
            store.audioLyricBarMode = .arabicAyahLine
            await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 18, ayah: 10, wordPosition: 4, wordFill: 0.62, language: store.language)
            store.isAudioCurrentlyPlaying = true
        case "dusk_home_audio_dark", "mist_home_audio_dark":
            store.lastRead = alKahfPos
            store.selectedTab = .read
            store.audioLyricBarMode = .arabicAyahLine
            await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 18, ayah: 10, wordPosition: 4, wordFill: 0.62, language: store.language)
            store.isAudioCurrentlyPlaying = true
        case "mist_reader_light", "dusk_reader_light", "wwdc_reader_droplet_light":
            store.lastRead = arRahmanPos
            store.selectedTab = .read
            store.openSurah(55, ayah: 1, page: 531, mode: .ayahList)
            store.audioLyricBarMode = .wordByWord
            await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 55, ayah: 2, wordPosition: 2, wordFill: 0.68, language: store.language)
            store.isAudioCurrentlyPlaying = true
        case "dusk_reader_dark", "mist_reader_dark", "wwdc_reader_droplet_dark":
            store.lastRead = alMulkPos
            store.selectedTab = .read
            store.openSurah(67, ayah: 1, page: 562, mode: .ayahList)
            store.audioLyricBarMode = .wordByWord
            await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 67, ayah: 1, wordPosition: 3, wordFill: 0.66, language: store.language)
            store.isAudioCurrentlyPlaying = true
        case "dusk_mushaf_light", "mist_mushaf_light", "wwdc_mushaf_madinah_light":
            store.lastRead = alKahfPos
            store.selectedTab = .read
            store.openSurah(18, ayah: 1, page: 293, mode: .mushafPage)
        case "mist_mushaf_dark", "dusk_mushaf_dark", "wwdc_mushaf_mist_dark":
            store.lastRead = alMulkPos
            store.selectedTab = .read
            store.openSurah(67, ayah: 1, page: 562, mode: .mushafPage)
        case "mist_prayer_light", "dusk_prayer_light", "mist_prayer_dark", "dusk_prayer_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .read
            store.openPrayerTimesPage()
        case "dusk_fasting_light", "mist_fasting_dark", "wwdc_fasting_mist_light", "wwdc_qadha_dusk_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .read
            store.openFastingPage()
        case "mist_qibla_light", "dusk_qibla_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .read
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.40) {
                store.showQiblaSheet = true
            }
        case "dusk_tasbih_light", "dusk_tasbih_dark", "mist_tasbih_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .read
            store.openAdhkar(category: resolvedDark ? .evening : .morning)
        case "mist_adhkar_light":
            store.lastRead = arRahmanPos
            store.selectedTab = .read
            store.openAdhkar(category: .morning)
        case "mist_today_light", "dusk_today_light", "mist_today_dark", "dusk_today_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .search
        case "dusk_journal_light", "mist_journal_light", "dusk_journal_dark", "mist_journal_dark",
             "wwdc_journal_mist_light", "wwdc_journal_dusk_dark",
             "wwdc_moods_mist_light", "wwdc_moods_dusk_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .bookmarks
        case "mist_editor_light", "dusk_editor_light", "mist_editor_dark", "dusk_editor_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .bookmarks
            store.pendingOpenNoteID = primaryNoteID
        case "dusk_share_light", "mist_share_light", "dusk_share_dark", "mist_share_dark", "wwdc_share_mist_light":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .bookmarks
        case "wwdc_me_mist_light", "wwdc_me_dusk_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .settings
        case "mist_widgets_light", "dusk_widgets_dark", "mist_widgets_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .read
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.40) {
                store.showWidgetGuideSheet = true
            }
        case "dusk_theme_light", "mist_theme_light", "dusk_theme_dark", "mist_theme_dark", "wwdc_themes_light", "wwdc_themes_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .read
            store.openThemePage()
        case "mist_tajwid_light", "dusk_tajwid_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .read
            store.openTajwidGuidePage()
        case "dusk_maqam_light", "dusk_maqam_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .settings
            store.pendingSettingsSubpageRaw = "prayerTone"
        case "mist_audio_qari_light", "mist_audio_qari_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .settings
            store.pendingSettingsSubpageRaw = "audio"
        case "mist_habit_light", "dusk_habit_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .settings
        case "mist_icloud_light", "dusk_icloud_dark":
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .settings
            store.pendingSettingsSubpageRaw = "iCloudSync"

        // MARK: - Complete iPadOS 26 / 27 Raw Unframed Full-App Section Matrix (36 Screens)
        case "ipad_01_start_bismillah_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .read
            store.hasCompletedStartNamePrompt = true
            store.hasCompletedOnboarding = false
        case "ipad_02_start_bismillah_dark":
            store.selectedTheme = .dusk
            store.appearanceMode = .dark
            store.lastRead = alMulkPos
            store.selectedTab = .read
            store.hasCompletedStartNamePrompt = true
            store.hasCompletedOnboarding = false
        case "ipad_03_home_clean_surah_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.homeWidgetSlots = []
            store.lastRead = arRahmanPos
            store.recentPositions = [arRahmanPos, alKahfPos, alMulkPos]
            store.selectedTab = .read
        case "ipad_04_home_bento_widgets_light", "ipad_05_home_bento_widgets_dark":
            store.selectedTheme = resolvedDark ? .dusk : .mist
            store.appearanceMode = resolvedDark ? .dark : .light
            store.homeWidgetSlots = [
                HomeWidgetSlot(size: .medium, kind: .prayerSky),
                HomeWidgetSlot(size: .small, kind: .lunarStreak),
                HomeWidgetSlot(size: .small, kind: .qibla),
                HomeWidgetSlot(size: .medium, kind: .fasting),
                HomeWidgetSlot(size: .medium, kind: .dailyVerse)
            ]
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.recentPositions = [arRahmanPos, alKahfPos, alMulkPos]
            store.selectedTab = .read
        case "ipad_06_home_juz_table_light":
            store.selectedTheme = .madinah
            store.appearanceMode = .light
            store.homeWidgetSlots = []
            store.lastRead = alKahfPos
            store.selectedTab = .read
        case "ipad_07_home_smart_search_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .read
        case "ipad_08_home_add_widgets_drawer_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.homeWidgetSlots = [
                HomeWidgetSlot(size: .medium, kind: .prayerSky),
                HomeWidgetSlot(size: .small, kind: .lunarStreak),
                HomeWidgetSlot(size: .small, kind: .qibla)
            ]
            store.lastRead = arRahmanPos
            store.selectedTab = .read
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.50) {
                store.showStackCustomizerSheet = true
            }
        case "ipad_09_home_audio_dock_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = alKahfPos
            store.selectedTab = .read
            store.audioLyricBarMode = .arabicAyahLine
            await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 18, ayah: 10, wordPosition: 4, wordFill: 0.62, language: store.language)
            store.isAudioCurrentlyPlaying = true
        case "ipad_10_reader_ayah_tajwid_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .read
            store.openSurah(55, ayah: 1, page: 531, mode: .ayahList)
            store.audioLyricBarMode = .wordByWord
            await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 55, ayah: 2, wordPosition: 2, wordFill: 0.68, language: store.language)
            store.isAudioCurrentlyPlaying = true
        case "ipad_11_reader_ayah_tajwid_dark":
            store.selectedTheme = .dusk
            store.appearanceMode = .dark
            store.lastRead = alMulkPos
            store.selectedTab = .read
            store.openSurah(67, ayah: 1, page: 562, mode: .ayahList)
            store.audioLyricBarMode = .wordByWord
            await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 67, ayah: 1, wordPosition: 3, wordFill: 0.66, language: store.language)
            store.isAudioCurrentlyPlaying = true
        case "ipad_12_reader_mushaf_light":
            store.selectedTheme = .madinah
            store.appearanceMode = .light
            store.readerDisplayMode = .mushafPage
            store.lastRead = alKahfPos
            store.selectedTab = .read
            store.openSurah(18, ayah: 1, page: 293, mode: .mushafPage)
        case "ipad_13_reader_mushaf_dark":
            store.selectedTheme = .dusk
            store.appearanceMode = .dark
            store.readerDisplayMode = .mushafPage
            store.lastRead = alMulkPos
            store.selectedTab = .read
            store.openSurah(67, ayah: 1, page: 562, mode: .mushafPage)
        case "ipad_14_reader_split_tafsir_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .read
            store.openSurah(55, ayah: 1, page: 531, mode: .ayahList)
        case "ipad_15_reader_split_tafsir_dark":
            store.selectedTheme = .dusk
            store.appearanceMode = .dark
            store.lastRead = alMulkPos
            store.selectedTab = .read
            store.openSurah(67, ayah: 1, page: 562, mode: .ayahList)
        case "ipad_16_reader_hifz_mode_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.hifzBlurMode = .arabicOnly
            store.isAudioCurrentlyPlaying = false
            store.selectedTab = .read
            store.openSurah(94, ayah: 1, page: 596, mode: .ayahList)
        case "ipad_17_reader_display_font_drawer_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .read
            store.openSurah(55, ayah: 1, page: 531, mode: .ayahList)
        case "ipad_18_calendar_dual_pane_light", "ipad_19_calendar_dual_pane_dark":
            store.selectedTheme = resolvedDark ? .dusk : .mist
            store.appearanceMode = resolvedDark ? .dark : .light
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .search
        case "ipad_20_prayer_times_sky_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .read
            store.openPrayerTimesPage()
        case "ipad_21_fasting_qadha_horizon_dark":
            store.selectedTheme = .dusk
            store.appearanceMode = .dark
            store.lastRead = alMulkPos
            store.selectedTab = .read
            store.openFastingPage()
        case "ipad_22_qibla_compass_drawer_dark":
            store.selectedTheme = .dusk
            store.appearanceMode = .dark
            store.lastRead = alMulkPos
            store.selectedTab = .read
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.50) {
                store.showQiblaSheet = true
            }
        case "ipad_23_adhkar_tasbih_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .read
            store.openAdhkar(category: .morning)
        case "ipad_24_journal_timeline_light", "ipad_25_journal_timeline_dark":
            store.selectedTheme = resolvedDark ? .dusk : .mist
            store.appearanceMode = resolvedDark ? .dark : .light
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .bookmarks
        case "ipad_26_journal_editor_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .bookmarks
            store.pendingOpenNoteID = primaryNoteID
        case "ipad_27_journal_highlights_light", "ipad_28_journal_trash_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .bookmarks
        case "ipad_29_me_dashboard_light", "ipad_30_me_dashboard_dark":
            store.selectedTheme = resolvedDark ? .dusk : .mist
            store.appearanceMode = resolvedDark ? .dark : .light
            store.lastRead = resolvedDark ? alMulkPos : arRahmanPos
            store.selectedTab = .settings
            store.pendingSettingsSubpageRaw = "__root__"
        case "ipad_31_settings_overview_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .settings
            store.pendingSettingsSubpageRaw = "allSettings"
        case "ipad_32_settings_themes_atelier_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .settings
            store.pendingSettingsSubpageRaw = "themeAtelier"
        case "ipad_33_settings_apple_watch_studio_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .settings
            store.pendingSettingsSubpageRaw = "appleWatch"
        case "ipad_34_settings_tajwid_guide_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .settings
            store.pendingSettingsSubpageRaw = "tajwidGuide"
        case "ipad_35_settings_audio_qari_light":
            store.selectedTheme = .mist
            store.appearanceMode = .light
            store.lastRead = arRahmanPos
            store.selectedTab = .settings
            store.pendingSettingsSubpageRaw = "audio"
        case "ipad_36_special_ramadan_overlay_dark":
            store.selectedTheme = .ramadan
            store.appearanceMode = .dark
            store.lastRead = alKahfPos
            store.activeSpecialOccasionOverlay = .ramadan
        default:
            break
        }
        AppearanceMode.applyWindowInterfaceStyle(store.appearanceMode)
        if store.hasCompletedOnboarding && store.activeSpecialOccasionOverlay == nil {
            QuranChromeOrchestrator.shared.setPadSidebarExpanded(true, animated: false)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                QuranChromeOrchestrator.shared.setPadSidebarExpanded(true, animated: false)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
                QuranChromeOrchestrator.shared.syncPadSidebarSafeAreaInsets()
            }
        }
        return true
    }
    #endif
}

private struct AlQuranRootView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranAudioRef) private var audioRef
    @ObservedObject private var homeAudio = QuranHomeAudioState.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var localCalendarDay: Int = QuranRoundedTabIcon.currentLocalDayOfMonth()

    var body: some View {
        let withObservers = applyRootObservers(to: rootCanvasStack)
        return applyRootDrawers(to: withObservers)
    }

    private var rootCanvasStack: some View {
        let t = store.effectiveTheme.tokens
        let lang = store.language

        return ZStack {
            if !repository.isLoaded {
                launchSplash
                    .transition(.opacity.combined(with: .scale(scale: 1.02)))
            } else if !store.hasCompletedOnboarding {
                QuranStartView {
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.hasCompletedOnboarding = true
                    }
                    store.checkSpecialOccasionOnOpen()
                }
                .transition(
                    .asymmetric(
                        insertion: .opacity,
                        removal: .opacity.combined(with: .scale(scale: 1.03))
                    )
                )
            } else {
                mainTabShell(lang: lang, accent: t.accent, primaryInk: t.primaryInk)
                    .transition(.opacity.combined(with: .scale(scale: 0.985)))
                    .onAppear {
                        store.checkSpecialOccasionOnOpen()
                    }
            }

            if let occasion = store.activeSpecialOccasionOverlay ?? (store.showRamadanWelcomeOverlay ? .ramadan : nil) {
                SpecialOccasionWelcomeView(occasion: occasion) {
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.activeSpecialOccasionOverlay = nil
                        store.showRamadanWelcomeOverlay = false
                    }
                }
                .environmentObject(store)
                .environmentObject(repository)
                .transition(.opacity.combined(with: .scale(scale: 1.02)))
                .zIndex(90)
            }
        }
        .quranThemeRoot(store.effectiveTheme, appearance: store.hasCompletedOnboarding ? store.appearanceMode : .system)
        .overlay(alignment: .top) {
            if repository.isLoaded && store.hasCompletedOnboarding && !store.isInsideSurahReader {
                TopNonIntrusiveFeedbackOverlay(tokens: t)
            }
        }
        .overlay {
            if repository.isLoaded && store.hasCompletedOnboarding {
                GlobalSmartAudioDockOverlay()
            }
        }
    }

    private func applyRootObservers<Content: View>(to content: Content) -> some View {
        let step1 = content
            .onAppear {
                AppearanceMode.applyWindowInterfaceStyle(store.hasCompletedOnboarding ? store.appearanceMode : .system)
                let tok = store.effectiveTheme.tokens
                QuranChromeOrchestrator.shared.updateTabBarTintPalette(
                    expanded: UIColor(tok.accent),
                    minimized: UIColor(tok.primaryInk)
                )
            }
            .onChange(of: store.hasCompletedOnboarding) { _, completed in
                AppearanceMode.applyWindowInterfaceStyle(completed ? store.appearanceMode : .system)
            }
            .onChange(of: store.effectiveTheme) { _, nextTheme in
                let tok = nextTheme.tokens
                QuranChromeOrchestrator.shared.updateTabBarTintPalette(
                    expanded: UIColor(tok.accent),
                    minimized: UIColor(tok.primaryInk)
                )
            }
            .onChange(of: store.appearanceMode) { _, _ in
                let tok = store.effectiveTheme.tokens
                QuranChromeOrchestrator.shared.updateTabBarTintPalette(
                    expanded: UIColor(tok.accent),
                    minimized: UIColor(tok.primaryInk)
                )
            }
            .onChange(of: store.hijriDayOffset) { _, _ in
                store.checkRamadanArrivalOnOpen()
            }
            .onChange(of: store.hijriMethod) { _, _ in
                store.checkRamadanArrivalOnOpen()
            }
            .onChange(of: store.selectedTab) { _, _ in
                quranDismissKeyboard()
                if scenePhase == .active && store.hasCompletedOnboarding {
                    QuranHaptics.selection()
                }
                QuranChromeOrchestrator.shared.handleTabSwitched()
                QuranTabBarAnimator.syncStoreSubscreenState(store.isInsideFullSubscreen, animated: true)
            }
            .onChange(of: scenePhase) { _, nextPhase in
                if nextPhase != .active {
                    QuranQiblaService.shared.stopCompass()
                }
            }
            .onChange(of: store.isInsideFullSubscreen) { _, insideSubscreen in
                if QuranTabBarAnimator.isStoreSubscreenActive != insideSubscreen {
                    QuranTabBarAnimator.syncStoreSubscreenState(insideSubscreen, animated: true)
                }
            }
            .onChange(of: store.prayerNotificationsEnabled) { _, _ in
                store.syncPrayerNotifications()
            }
            .onChange(of: store.notifyPrayerTimes) { _, _ in
                store.syncPrayerNotifications()
            }

        let step2 = step1
            .onChange(of: store.notifyDailyReadingAndAdhkar) { _, _ in
                store.syncPrayerNotifications()
            }
            .onChange(of: store.notifyFastingAndJumuah) { _, _ in
                store.syncPrayerNotifications()
            }
            .onChange(of: store.prayerCityPresetID) { _, _ in
                store.syncPrayerNotifications()
                store.syncPrayerLiveActivity()
            }
            .onChange(of: store.isInsideSurahReader) { _, _ in
                store.syncPrayerLiveActivity()
            }
            .onChange(of: homeAudio.isPlaying) { _, playing in
                store.isAudioCurrentlyPlaying = playing
                store.syncPrayerLiveActivity()
            }
            .onChange(of: store.prayerAlertSound) { _, _ in
                store.syncPrayerNotifications()
            }
            .onChange(of: store.language) { _, next in
                audioRef?.updatePreferences(
                    reciter: store.selectedReciter,
                    autoAdvance: store.autoAdvanceSurah,
                    language: next,
                    useTranslatedNames: store.isTranslationOnlyActive
                )
                store.syncPrayerNotifications()
                store.syncWidgetSharedDefaults()
                store.syncPrayerLiveActivity()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    QuranWatchSyncService.shared.activateIfNeeded()
                    store.ingestInteractiveWidgetUpdates()
                    store.checkSpecialOccasionOnOpen()
                    if store.hasCompletedOnboarding {
                        QuranCloudSyncService.shared.pullAndMergeFromCloud()
                    } else {
                        QuranCloudSyncService.shared.probeCloudBackupForRecovery()
                    }
                    let sObj = repository.surah((store.activeReaderLiveSpot ?? store.lastRead)?.surahNumber ?? 1)
                    store.syncWidgetSharedDefaults(surahName: sObj?.name, surahArabic: sObj?.arabicName)
                    store.syncPrayerLiveActivity()
                    consumePendingShortcutIfAny()
                    consumePendingControlRouteIfAny()
                    if repository.isLoaded {
                        QuranSpotlightService.shared.indexCatalogIfNeeded(surahs: repository.surahs)
                        let lastPos = store.lastRead
                        QuranSpotlightService.shared.donateActiveSearchActivity(
                            surah: repository.surah(lastPos?.surahNumber ?? 1),
                            ayahNumber: lastPos?.ayahNumber ?? 1,
                            page: lastPos?.page ?? 1,
                            language: store.language
                        )
                    }
                } else {
                    if let liveSpot = store.activeReaderLiveSpot {
                        store.markRead(
                            surahNumber: liveSpot.surahNumber,
                            ayahNumber: liveSpot.ayahNumber,
                            page: liveSpot.page,
                            juz: liveSpot.juz
                        )
                    }
                    store.flushPendingPersistence()
                    let sObj = repository.surah((store.activeReaderLiveSpot ?? store.lastRead)?.surahNumber ?? 1)
                    store.syncWidgetSharedDefaults(surahName: sObj?.name, surahArabic: sObj?.arabicName)
                    QuranCloudSyncService.shared.pushNow()
                }
            }

        let step3 = step2
            .onOpenURL { url in
                handleDeepLink(url)
            }
            .onContinueUserActivity(CSSearchableItemActionType) { activity in
                guard let id = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
                      let route = QuranSpotlightService.parseIdentifier(id) else { return }
                if !store.hasCompletedOnboarding {
                    store.hasCompletedOnboarding = true
                }
                handleSpotlightRoute(route)
            }
            .onContinueUserActivity(QuranSpotlightService.openActivityType) { activity in
                if !store.hasCompletedOnboarding {
                    store.hasCompletedOnboarding = true
                }
                if let id = activity.userInfo?["spotlightID"] as? String,
                   let route = QuranSpotlightService.parseIdentifier(id) {
                    handleSpotlightRoute(route)
                } else {
                    store.openLastRead()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .quranShortcutCommandTriggered)) { _ in
                consumePendingShortcutIfAny()
            }
            .onReceive(NotificationCenter.default.publisher(for: .quranControlRouteTriggered)) { _ in
                consumePendingControlRouteIfAny()
            }
            .onReceive(NotificationCenter.default.publisher(for: .quranWatchPayloadDidArrive)) { note in
                if let payload = note.object as? QuranWatchIncomingPayload {
                    store.applyIncomingWatchPayload(payload)
                } else {
                    store.ingestInteractiveWidgetUpdates()
                }
            }

        let step4 = step3
            .onChange(of: store.bookmarks) { _, nextBMs in
                reindexSpotlightUserItems(bookmarks: nextBMs, highlights: store.textHighlights, notes: store.journalNotes)
            }
            .onChange(of: store.textHighlights) { _, nextHLs in
                reindexSpotlightUserItems(bookmarks: store.bookmarks, highlights: nextHLs, notes: store.journalNotes)
            }
            .onChange(of: store.journalNotes) { _, nextNotes in
                reindexSpotlightUserItems(bookmarks: store.bookmarks, highlights: store.textHighlights, notes: nextNotes)
            }
            .onChange(of: store.selectedReciter) { _, next in
                audioRef?.updatePreferences(
                    reciter: next,
                    autoAdvance: store.autoAdvanceSurah,
                    language: store.language,
                    useTranslatedNames: store.isTranslationOnlyActive
                )
            }
            .onChange(of: store.autoAdvanceSurah) { _, next in
                audioRef?.updatePreferences(
                    reciter: store.selectedReciter,
                    autoAdvance: next,
                    language: store.language,
                    useTranslatedNames: store.isTranslationOnlyActive
                )
            }

        return step4
            .onChange(of: store.readerDisplayMode) { _, _ in
                audioRef?.updatePreferences(
                    reciter: store.selectedReciter,
                    autoAdvance: store.autoAdvanceSurah,
                    language: store.language,
                    useTranslatedNames: store.isTranslationOnlyActive
                )
            }
            .onChange(of: store.showArabic) { _, _ in
                audioRef?.updatePreferences(
                    reciter: store.selectedReciter,
                    autoAdvance: store.autoAdvanceSurah,
                    language: store.language,
                    useTranslatedNames: store.isTranslationOnlyActive
                )
            }
            .onChange(of: scenePhase) { _, nextPhase in
                if nextPhase == .active {
                    let today = QuranRoundedTabIcon.currentLocalDayOfMonth()
                    if localCalendarDay != today {
                        localCalendarDay = today
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                localCalendarDay = QuranRoundedTabIcon.currentLocalDayOfMonth()
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
                localCalendarDay = QuranRoundedTabIcon.currentLocalDayOfMonth()
            }
    }

    private func applyRootDrawers<Content: View>(to content: Content) -> some View {
        let firstBatch = content
            .quranDrawer(isPresented: $store.showQuickJumpSheet) {
                QuickJumpSheet()
                    .environmentObject(repository)
                    .environmentObject(store)
            }
            .quranDrawer(isPresented: $store.showSourcesSheet) {
                QuranSourcesDisclaimerSheet()
                    .environmentObject(store)
            }

        return firstBatch
            .quranDrawer(isPresented: $store.showQiblaSheet) {
                QiblaCompassSheet()
                    .environmentObject(store)
                    .environmentObject(QuranQiblaService.shared)
            }
            .quranDrawer(isPresented: $store.showKhatamSheet) {
                KhatamPlannerSheet()
                    .environmentObject(repository)
                    .environmentObject(store)
            }
            .quranDrawer(isPresented: $store.showStackCustomizerSheet) {
                HomeStackCustomizerSheet()
                    .environmentObject(repository)
                    .environmentObject(store)
            }
            .quranDrawer(isPresented: $store.showWidgetGuideSheet) {
                HomeScreenWidgetsGuideSheet()
                    .environmentObject(repository)
                    .environmentObject(store)
            }
            .animation(QuranLiquidSpring.viscous, value: repository.isLoaded)
            .animation(QuranLiquidSpring.viscous, value: store.hasCompletedOnboarding)
    }

    // Exact native iOS 26 / 27 TabView architecture matching noonios:
    // - Real Apple Liquid Glass refraction, lensing, bottom curve geometry & drag-to-scrub
    // - Native `.tabBarMinimizeBehavior(.onScrollDown)` (never falsely expands at the bottom bounce!)
    // - Restored original custom `@3x` rounded icons (`QuranRoundedTabIcon`)
    // - Synchronized `GlobalSmartAudioDockOverlay` morphs into an Apple Music Trio (`[ Left Navbar ] · [ Center Audio Text Pillbar ] · [ Right Play/Pause Orb ]`) when minimized!
    private var tabSelectionBinding: Binding<QuranTab> {
        Binding(
            get: { store.selectedTab },
            set: { nextTab in
                if nextTab == store.selectedTab {
                    let idx: Int = {
                        switch nextTab {
                        case .read: return 0
                        case .search: return 1
                        case .bookmarks: return 2
                        case .settings: return 3
                        }
                    }()
                    QuranTabReselectBroadcaster.notifyReselected(index: idx)
                } else {
                    store.selectedTab = nextTab
                }
            }
        )
    }

    @ViewBuilder
    private func mainTabShell(lang: AppLanguage, accent: Color, primaryInk: Color) -> some View {
        let shouldShowRootAccessory = repository.isLoaded
            && store.hasCompletedOnboarding
            && !store.isInsideFullSubscreen
            && !store.isInsideSurahReader
            && !store.isEditingJournalNote
            && !store.showNewNoteEditor
            && store.activeSpecialOccasionOverlay == nil
            && !store.showRamadanWelcomeOverlay
            && homeAudio.hasActiveTrack

        let baseTabView = TabView(selection: tabSelectionBinding) {
            QuranHomeView()
                .tabItem {
                    Label {
                        Text(L.tabRead(lang))
                    } icon: {
                        Image(uiImage: QuranRoundedTabIcon.image(for: .homeHouse))
                            .renderingMode(.template)
                    }
                }
                .tag(QuranTab.read)

            QuranAgendaView()
                .tabItem {
                    Label {
                        Text(L.tabAgenda(lang))
                    } icon: {
                        Image(uiImage: QuranRoundedTabIcon.image(for: .calendarAgenda, dayOfMonth: localCalendarDay))
                            .renderingMode(.template)
                    }
                }
                .tag(QuranTab.search)

            BookmarksView()
                .tabItem {
                    Label {
                        Text(L.tabSaved(lang))
                    } icon: {
                        Image(uiImage: QuranRoundedTabIcon.image(for: .bookmarkRibbon))
                            .renderingMode(.template)
                    }
                }
                .tag(QuranTab.bookmarks)

            SettingsView()
                .tabItem {
                    Label {
                        Text(L.tabMe(lang))
                    } icon: {
                        Image(uiImage: QuranRoundedTabIcon.image(for: .profileMe))
                            .renderingMode(.template)
                    }
                }
                .tag(QuranTab.settings)
        }
        .quranMinimizedAwareTabTint(expanded: accent, minimized: primaryInk)
        .quranAdaptiveTabChrome()
        .background {
            if UIDevice.current.userInterfaceIdiom == .pad {
                iPadHardwareKeyboardShortcutsBridge
            }
        }

        #if compiler(>=6.2)
        if #available(iOS 26.1, *), UIDevice.current.userInterfaceIdiom == .phone {
            baseTabView
                .tabViewBottomAccessory(isEnabled: shouldShowRootAccessory) {
                    if let audio = audioRef {
                        QuranNativeTabBottomAccessoryView()
                            .tint(accent)
                            .environmentObject(repository)
                            .environmentObject(store)
                            .environmentObject(audio)
                    }
                }
        } else {
            baseTabView
        }
        #else
        baseTabView
        #endif
    }

    @ViewBuilder
    private var iPadHardwareKeyboardShortcutsBridge: some View {
        ZStack {
            Button("") { store.selectedTab = .read }
                .keyboardShortcut("1", modifiers: .command)
            Button("") { store.selectedTab = .search }
                .keyboardShortcut("2", modifiers: .command)
            Button("") { store.selectedTab = .bookmarks }
                .keyboardShortcut("3", modifiers: .command)
            Button("") { store.selectedTab = .settings }
                .keyboardShortcut("4", modifiers: .command)
            Button("") { openSmartSearchOrFeature(query: "") }
                .keyboardShortcut("f", modifiers: .command)
            Button("") { store.openLastRead() }
                .keyboardShortcut("l", modifiers: .command)
            Button("") {
                store.selectedTab = .bookmarks
                store.navigationPath.removeAll()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    store.showNewNoteEditor = true
                }
            }
            .keyboardShortcut("n", modifiers: .command)
        }
        .labelsHidden()
        .opacity(0)
        .frame(width: 0, height: 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "alquran" else { return }
        if !store.hasCompletedOnboarding {
            store.hasCompletedOnboarding = true
        }
        let host = url.host ?? ""
        let parts = url.pathComponents.filter { $0 != "/" }
        switch host {
        case "lastread":
            store.openLastRead()
        case "prayer":
            store.openPrayerTimesPage()
        case "fasting":
            store.openFastingPage()
        case "adhkar":
            store.openAdhkar()
        case "qibla":
            store.showQiblaSheet = true
        case "khatam":
            store.showKhatamSheet = true
        case "tajwid":
            store.openTajwidGuidePage()
        case "search":
            let q = parts.first ?? ""
            openSmartSearchOrFeature(query: q)
        case "agenda":
            store.selectedTab = .search
        case "ayah":
            if parts.count >= 2, let s = Int(parts[0]), let a = Int(parts[1]) {
                let page = repository.ayah(surah: s, ayah: a)?.page
                store.openSurah(s, ayah: a, page: page)
            } else {
                store.openLastRead()
            }
        default:
            break
        }
    }

    private func reindexSpotlightUserItems(
        bookmarks: [QuranBookmark],
        highlights: [QuranTextHighlight],
        notes: [QuranJournalNote]
    ) {
        guard repository.isLoaded else { return }
        let nameMap = Dictionary(uniqueKeysWithValues: repository.surahs.map { ($0.number, $0.name) })
        QuranSpotlightService.shared.scheduleUserContentReindex(
            bookmarks: bookmarks,
            highlights: highlights,
            notes: notes.filter { !$0.isLocked },
            agendaTasksByDate: store.agendaTasksByDate,
            surahNamesByNumber: nameMap
        )
    }

    private func handleSpotlightRoute(_ route: QuranSpotlightRoute) {
        switch route {
        case .surah(let sNum):
            let p = repository.surah(sNum)?.startPage
            store.openSurah(sNum, ayah: 1, page: p)
        case .ayah(let sNum, let aNum):
            let p = repository.ayah(surah: sNum, ayah: aNum)?.page
            store.openSurah(sNum, ayah: aNum, page: p)
        case .juz(let jNum):
            if let jInfo = repository.juzSummaries.first(where: { $0.juz == jNum }) {
                store.openSurah(jInfo.startSurahNumber, ayah: jInfo.startAyahNumber, page: jInfo.startPage)
            }
        case .feature(let feat):
            routeToNamedFeature(feat)
        case .searchQuery(let q):
            openSmartSearchOrFeature(query: q)
        case .journalNote(let noteID):
            store.selectedTab = .bookmarks
            store.navigationPath.removeAll()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                store.pendingOpenNoteID = noteID
            }
        }
    }

    private func routeToNamedFeature(_ feat: String) {
        switch feat {
        case "lastread":
            store.openLastRead()
        case "prayer":
            store.openPrayerTimesPage()
        case "fasting":
            store.openFastingPage()
        case "qibla":
            store.showQiblaSheet = true
        case "adhkar":
            store.openAdhkar()
        case "hifz":
            if !store.hifzBlurMode.isActive {
                store.hifzBlurMode = .arabicOnly
            }
            store.openLastRead()
        case "khatam":
            store.showKhatamSheet = true
        case "tajwid":
            store.openTajwidGuidePage()
        case "agenda":
            store.selectedTab = .search
            store.navigationPath.removeAll()
        case "journal":
            store.selectedTab = .bookmarks
            store.navigationPath.removeAll()
        case "highlights":
            store.selectedTab = .bookmarks
            store.navigationPath.removeAll()
        case "search":
            openSmartSearchOrFeature(query: "")
        default:
            store.openLastRead()
        }
    }

    private func openSmartSearchOrFeature(query raw: String) {
        let q = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let low = q.lowercased()

        // Feature keyword shortcuts ("kiblat", "sholat", "puasa", "dzikir", "tajwid", "khatam", "jurnal", "kalender", "hafalan")
        if !low.isEmpty {
            if low.contains("kiblat") || low.contains("qibla") {
                routeToNamedFeature("qibla")
                return
            } else if low == "sholat" || low == "jadwal sholat" || low == "prayer" || low == "prayer times" || low == "adzan" {
                routeToNamedFeature("prayer")
                return
            } else if low == "puasa" || low.contains("qadha") || low == "imsak" || low == "fasting" {
                routeToNamedFeature("fasting")
                return
            } else if low == "dzikir" || low == "tasbih" || low == "adhkar" {
                routeToNamedFeature("adhkar")
                return
            } else if low == "tajwid" || low == "tajweed" {
                routeToNamedFeature("tajwid")
                return
            } else if low == "khatam" {
                routeToNamedFeature("khatam")
                return
            } else if low == "hafalan" || low == "hifz" || low == "murajaah" {
                routeToNamedFeature("hifz")
                return
            }

            if let target = repository.parseSmartJump(q, contextSurahNumber: store.lastRead?.surahNumber) {
                switch target {
                case .ayah(let s, let a, _, _):
                    store.openSurah(s.number, ayah: a.number, page: a.page)
                    return
                case .surah(let s):
                    store.openSurah(s.number, ayah: 1, page: s.startPage)
                    return
                case .juz(let jInfo):
                    store.openSurah(jInfo.startSurahNumber, ayah: jInfo.startAyahNumber, page: jInfo.startPage)
                    return
                }
            }
        }

        store.selectedTab = .read
        store.navigationPath.removeAll()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            store.pendingSmartSearchQuery = q
        }
    }

    private func consumePendingShortcutIfAny() {
        guard repository.isLoaded, let cmd = QuranShortcutBridge.shared.pendingCommand else { return }
        QuranShortcutBridge.shared.pendingCommand = nil
        if !store.hasCompletedOnboarding {
            store.hasCompletedOnboarding = true
        }
        switch cmd {
        case .continueLastRead:
            store.openLastRead()
        case .openSurah(let num, let ayah):
            let clamped = max(1, min(114, num))
            let p = ayah.flatMap { repository.ayah(surah: clamped, ayah: $0)?.page } ?? repository.surah(clamped)?.startPage
            store.openSurah(clamped, ayah: ayah ?? 1, page: p)
        case .openJuz(let jNum):
            if let jInfo = repository.juzSummaries.first(where: { $0.juz == jNum }) {
                store.openSurah(jInfo.startSurahNumber, ayah: jInfo.startAyahNumber, page: jInfo.startPage)
            }
        case .smartSearch(let query):
            openSmartSearchOrFeature(query: query)
        case .playRecitation(let sOpt, let aOpt):
            let sNum = sOpt ?? store.lastRead?.surahNumber ?? 1
            let aNum = aOpt ?? (sOpt == nil ? (store.lastRead?.ayahNumber ?? 1) : 1)
            let p = repository.ayah(surah: sNum, ayah: aNum)?.page
            store.openSurah(sNum, ayah: aNum, page: p)
            audioRef?.play(surah: sNum, ayah: aNum)
        case .toggleHifzMode:
            store.hifzBlurMode = store.hifzBlurMode.isActive ? .off : .arabicOnly
            store.openLastRead()
            store.showToast(store.hifzBlurMode.shortBadge(for: store.language))
        case .openJournalNewNote:
            store.selectedTab = .bookmarks
            store.navigationPath.removeAll()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                store.showNewNoteEditor = true
            }
        case .openFeature(let feat):
            routeToNamedFeature(feat)
        }
    }

    private func consumePendingControlRouteIfAny() {
        guard repository.isLoaded,
              let route = QuranPendingControlRouteBridge.consumeFreshRoute() else { return }
        if !store.hasCompletedOnboarding {
            store.hasCompletedOnboarding = true
        }
        switch route {
        case .continueLastRead:
            store.openLastRead()
        case .playRecitation:
            let sNum = store.lastRead?.surahNumber ?? 1
            let aNum = store.lastRead?.ayahNumber ?? 1
            let p = repository.ayah(surah: sNum, ayah: aNum)?.page
            store.openSurah(sNum, ayah: aNum, page: p)
            audioRef?.play(surah: sNum, ayah: aNum)
        case .openQibla:
            store.showQiblaSheet = true
        case .toggleHifz:
            if !store.hifzBlurMode.isActive {
                store.hifzBlurMode = .arabicOnly
            }
            store.openLastRead()
        case .openAdhkar:
            store.openAdhkar()
        case .openPrayerSchedule:
            store.openPrayerTimesPage()
        }
    }

    private var launchSplash: some View {
        let t = store.selectedTheme.tokens
        return ZStack {
            QuranLiquidCanvas(readingFocus: true)
            VStack(spacing: 14) {
                Image("ThuluthCalligraphyMark")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 164)
                    .foregroundStyle(t.primaryInk)

                if let err = repository.loadError {
                    Text(err)
                        .font(.system(size: 12.5))
                        .foregroundStyle(Color.orange)
                        .padding(.top, 6)
                }
            }
        }
    }
}

/// Isolated overlay so `QuranChromeOrchestrator.shared` is never created on Frame 0 before `repository.isLoaded`
/// and never invalidates the root `TabView` body during keyboard, drawer, or tab-bar geometry updates.
private struct TopNonIntrusiveFeedbackOverlay: View {
    @EnvironmentObject private var store: QuranStore
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared
    let tokens: QuranThemeTokens

    private var hasActiveDrawerOrBottomEditor: Bool {
        store.isEditingJournalNote
            || chrome.activeDrawerCount > 0
            || chrome.isKeyboardVisible
            || store.showQuickJumpSheet
            || store.showSourcesSheet
            || store.showQiblaSheet
            || store.showKhatamSheet
            || store.showStackCustomizerSheet
            || store.showWidgetGuideSheet
            || store.showNewNoteEditor
    }

    var body: some View {
        Group {
            if let savedMsg = store.savedFeedbackText {
                QuranSavedConfirmationBadge(message: savedMsg)
                    .allowsHitTesting(false)
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace)
                                .combined(with: .scale(scale: 0.88, anchor: .top))
                                .combined(with: .move(edge: .top)),
                            removal: AnyTransition(.blurReplace)
                                .combined(with: .scale(scale: 0.92, anchor: .top))
                        )
                    )
            } else if let toast = store.toastMessage {
                Text(toast)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tokens.primaryInk)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .quranGlassCapsule()
                    .allowsHitTesting(false)
                    .transition(QuranTransition.glassFloatTop)
            }
        }
        .padding(.top, 10)
        .animation(QuranLiquidSpring.islandMorph, value: store.savedFeedbackText)
        .animation(QuranLiquidSpring.islandMorph, value: store.toastMessage)
    }
}
