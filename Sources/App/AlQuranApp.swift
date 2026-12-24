import SwiftUI
import CoreSpotlight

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
                    let isMockupCapture = await applyMockupCaptureSceneIfNeeded()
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
    @MainActor
    private func applyMockupCaptureSceneIfNeeded() async -> Bool {
        guard let scene = ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"], !scene.isEmpty else {
            return false
        }
        store.prayerNotificationsEnabled = false
        store.autoSpecialDayThemeEnabled = false
        store.activeSpecialOccasionOverlay = nil
        store.showRamadanWelcomeOverlay = false
        store.showWidgetGuideSheet = false
        store.showQiblaSheet = false
        store.showQuickJumpSheet = false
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
        audio.stop()
        store.isAudioCurrentlyPlaying = false

        let arRahmanPos = QuranReadingPosition(surahNumber: 55, ayahNumber: 13, page: 531, juz: 27, updatedAt: Date())
        let alKahfPos = QuranReadingPosition(surahNumber: 18, ayahNumber: 10, page: 294, juz: 15, updatedAt: Date())
        let alMulkPos = QuranReadingPosition(surahNumber: 67, ayahNumber: 1, page: 562, juz: 29, updatedAt: Date())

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
                tags: ["fajr", "tadabbur"],
                tint: .sage,
                paperStyle: .plain,
                atmosphere: .rawdahGarden,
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
                    tags: ["patience"],
                    tint: .amber,
                    paperStyle: .plain,
                    atmosphere: .fajrMist,
                    quotedVerses: [QuotedVerse(surah: s94, ayah: a5)],
                    isPinned: false,
                    createdAt: Date().addingTimeInterval(-93600),
                    updatedAt: Date().addingTimeInterval(-93600)
                )
            )
        }
        store.journalNotes = seededNotes

        let todayKey = QuranStore.dateKey(for: Date())
        store.dailyMoodByDate[todayKey] = .peaceful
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

        switch scene {
        case "start_light":
            store.selectedTheme = .ivory
            store.appearanceMode = .light
            store.hasCompletedOnboarding = false
        case "start_dark":
            store.selectedTheme = .madinah
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = false
        case "home_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .ivory
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
        case "home_madinah":
            store.lastRead = alKahfPos
            store.selectedTheme = .madinah
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.audioLyricBarMode = .arabicAyahLine
            await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 18, ayah: 10, wordPosition: 4, wordFill: 0.62, language: store.language)
            store.isAudioCurrentlyPlaying = true
        case "home_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .ivory
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
        case "home_audio_dark":
            store.lastRead = alKahfPos
            store.selectedTheme = .madinah
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.audioLyricBarMode = .arabicAyahLine
            await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 18, ayah: 10, wordPosition: 4, wordFill: 0.62, language: store.language)
            store.isAudioCurrentlyPlaying = true
        case "reader_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .madinah
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openSurah(55, ayah: 1, page: 531, mode: .ayahList)
            store.audioLyricBarMode = .wordByWord
            await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 55, ayah: 2, wordPosition: 2, wordFill: 0.68, language: store.language)
            store.isAudioCurrentlyPlaying = true
        case "reader_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .ivory
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openSurah(67, ayah: 1, page: 562, mode: .ayahList)
            store.audioLyricBarMode = .wordByWord
            await audio.seedSimulatorShowcasePlayback(repository: repository, surah: 67, ayah: 1, wordPosition: 3, wordFill: 0.66, language: store.language)
            store.isAudioCurrentlyPlaying = true
        case "mushaf_light":
            store.lastRead = alKahfPos
            store.selectedTheme = .ivory
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openSurah(18, ayah: 1, page: 293, mode: .mushafPage)
        case "mushaf_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .madinah
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openSurah(67, ayah: 1, page: 562, mode: .mushafPage)
        case "prayer_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .ivory
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openPrayerTimesPage()
        case "prayer_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .madinah
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openPrayerTimesPage()
        case "adhkar_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .ivory
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openAdhkar(category: .morning)
        case "tasbih_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .madinah
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openAdhkar(category: .morning)
        case "tasbih_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .madinah
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openAdhkar(category: .evening)
        case "agenda_light", "today_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .ivory
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .search
            store.agendaNavigationPath = []
        case "today_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .madinah
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .search
            store.agendaNavigationPath = []
        case "journal_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .madinah
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .bookmarks
        case "journal_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .madinah
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .bookmarks
        case "journal_editor_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .ivory
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .bookmarks
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                store.pendingOpenNoteID = primaryNoteID
            }
        case "journal_editor_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .madinah
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .bookmarks
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                store.pendingOpenNoteID = primaryNoteID
            }
        case "share_card_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .ivory
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .bookmarks
        case "share_card_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .madinah
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .bookmarks
        case "theme_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .madinah
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openThemePage()
        case "theme_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .ramadan
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openThemePage()
        case "widgets_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .ivory
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                store.showWidgetGuideSheet = true
            }
        case "widgets_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .madinah
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                store.showWidgetGuideSheet = true
            }
        case "tajwid_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .ivory
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .read
            store.navigationPath = []
            store.openTajwidGuidePage()
        case "settings_light":
            store.lastRead = arRahmanPos
            store.selectedTheme = .ivory
            store.appearanceMode = .light
            store.hasCompletedOnboarding = true
            store.selectedTab = .settings
        case "settings_dark":
            store.lastRead = alMulkPos
            store.selectedTheme = .madinah
            store.appearanceMode = .dark
            store.hasCompletedOnboarding = true
            store.selectedTab = .settings
        default:
            break
        }
        AppearanceMode.applyWindowInterfaceStyle(store.appearanceMode)
        return true
    }
    #endif
}

private struct AlQuranRootView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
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
                QuranTabBarAnimator.syncStoreSubscreenState(insideSubscreen, animated: true)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    QuranTabBarAnimator.syncStoreSubscreenState(store.isInsideFullSubscreen, animated: true)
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
            .onChange(of: audio.isPlaying) { _, playing in
                store.isAudioCurrentlyPlaying = playing
                store.syncPrayerLiveActivity()
            }
            .onChange(of: store.prayerAlertSound) { _, _ in
                store.syncPrayerNotifications()
            }
            .onChange(of: store.language) { _, next in
                audio.updatePreferences(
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
                    store.ingestInteractiveWidgetUpdates()
                    store.checkSpecialOccasionOnOpen()
                    if store.hasCompletedOnboarding {
                        QuranCloudSyncService.shared.pullAndMergeFromCloud()
                    } else {
                        QuranCloudSyncService.shared.probeCloudBackupForRecovery()
                    }
                    store.syncPrayerLiveActivity()
                    consumePendingShortcutIfAny()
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
                    store.flushPendingPersistence()
                    let sObj = repository.surah(store.lastRead?.surahNumber ?? 1)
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
                audio.updatePreferences(
                    reciter: next,
                    autoAdvance: store.autoAdvanceSurah,
                    language: store.language,
                    useTranslatedNames: store.isTranslationOnlyActive
                )
            }
            .onChange(of: store.autoAdvanceSurah) { _, next in
                audio.updatePreferences(
                    reciter: store.selectedReciter,
                    autoAdvance: next,
                    language: store.language,
                    useTranslatedNames: store.isTranslationOnlyActive
                )
            }

        return step4
            .onChange(of: store.readerDisplayMode) { _, _ in
                audio.updatePreferences(
                    reciter: store.selectedReciter,
                    autoAdvance: store.autoAdvanceSurah,
                    language: store.language,
                    useTranslatedNames: store.isTranslationOnlyActive
                )
            }
            .onChange(of: store.showArabic) { _, _ in
                audio.updatePreferences(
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
            && audio.hasActiveTrack

        let baseTabView = TabView(selection: tabSelectionBinding) {
            QuranHomeView()
                .tabItem {
                    Label {
                        Text(L.tabRead(lang))
                    } icon: {
                        Image(uiImage: QuranRoundedTabIcon.image(for: .mushafBook))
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
                        Text(L.tabSettings(lang))
                    } icon: {
                        Image(uiImage: QuranRoundedTabIcon.image(for: .settingsSliders))
                            .renderingMode(.template)
                    }
                }
                .tag(QuranTab.settings)
        }
        .quranMinimizedAwareTabTint(expanded: accent, minimized: primaryInk)
        .quranAdaptiveTabChrome()

        #if compiler(>=6.2)
        if #available(iOS 26.1, *), UIDevice.current.userInterfaceIdiom == .phone {
            baseTabView
                .tabViewBottomAccessory(isEnabled: shouldShowRootAccessory) {
                    QuranNativeTabBottomAccessoryView()
                        .tint(accent)
                        .environmentObject(repository)
                        .environmentObject(store)
                        .environmentObject(audio)
                }
        } else {
            baseTabView
        }
        #else
        baseTabView
        #endif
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
            audio.play(surah: sNum, ayah: aNum)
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
                    .shadow(color: t.softGold.opacity(0.14), radius: 14, x: 0, y: 3)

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
