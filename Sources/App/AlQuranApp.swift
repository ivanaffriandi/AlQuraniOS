import SwiftUI

@main
struct AlQuranApp: App {
    @StateObject private var repository = QuranRepository()
    @StateObject private var store = QuranStore()
    @StateObject private var audio = QuranAudioPlayer()

    var body: some Scene {
        WindowGroup {
            AlQuranRootView()
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(audio)
                .task {
                    await repository.loadIfNeeded()
                    audio.attach(
                        repository: repository,
                        reciter: store.selectedReciter,
                        autoAdvance: store.autoAdvanceSurah
                    )
                }
        }
    }
}

private struct AlQuranRootView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer

    private var isInsideReader: Bool {
        store.selectedTab == .read && !store.navigationPath.isEmpty
    }

    var body: some View {
        let t = store.selectedTheme.tokens
        let lang = store.language

        ZStack {
            if !repository.isLoaded {
                launchSplash
                    .transition(.opacity.combined(with: .scale(scale: 1.02)))
            } else if !store.hasCompletedOnboarding {
                QuranStartView {
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.hasCompletedOnboarding = true
                    }
                }
                .transition(
                    .asymmetric(
                        insertion: .opacity,
                        removal: .opacity.combined(with: .scale(scale: 1.03))
                    )
                )
            } else {
                mainTabShell(lang: lang, accent: t.accent)
                    .transition(.opacity.combined(with: .scale(scale: 0.985)))
            }
        }
        .quranThemeRoot(store.selectedTheme)
        .onAppear {
            QuranAppTheme.applyWindowInterfaceStyle(store.selectedTheme)
        }
        .onChange(of: store.selectedTab) { _, _ in
            QuranHaptics.selection()
        }
        .onChange(of: store.selectedReciter) { _, next in
            audio.updatePreferences(reciter: next, autoAdvance: store.autoAdvanceSurah)
        }
        .onChange(of: store.autoAdvanceSurah) { _, next in
            audio.updatePreferences(reciter: store.selectedReciter, autoAdvance: next)
        }
        .overlay(alignment: .bottom) {
            VStack(spacing: 10) {
                if let toast = store.toastMessage {
                    Text(toast)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .quranGlassCapsule()
                        .allowsHitTesting(false)
                        .transition(QuranTransition.glassFloatBottom)
                }

                // Fallback floating mini-player only when OS < iOS 26.1 (where tabViewBottomAccessory isn't active)
                if shouldShowLegacyMiniPlayer {
                    MiniAudioPlayerBar()
                        .padding(.horizontal, 16)
                        .transition(QuranTransition.glassFloatBottom)
                }
            }
            .padding(.bottom, isInsideReader ? 82 : 64)
            .animation(QuranLiquidSpring.dropletPop, value: store.toastMessage)
            .animation(QuranLiquidSpring.viscous, value: audio.hasActiveTrack)
            .animation(QuranLiquidSpring.viscous, value: isInsideReader)
        }
        .quranDrawer(isPresented: $store.showThemeSheet) {
            ThemeAtelierSheet()
                .environmentObject(store)
        }
        .quranDrawer(isPresented: $store.showQuickJumpSheet) {
            QuickJumpSheet()
                .environmentObject(repository)
                .environmentObject(store)
        }
        .quranDrawer(isPresented: $store.showAudioPlayerSheet) {
            AudioPlayerSheet()
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(audio)
        }
        .animation(QuranLiquidSpring.viscous, value: repository.isLoaded)
        .animation(QuranLiquidSpring.viscous, value: store.hasCompletedOnboarding)
    }

    private var shouldShowLegacyMiniPlayer: Bool {
        guard repository.isLoaded && store.hasCompletedOnboarding && audio.hasActiveTrack && !isInsideReader else {
            return false
        }
        #if compiler(>=6.2)
        if #available(iOS 26.1, *) {
            return false
        }
        return true
        #else
        return true
        #endif
    }

    @ViewBuilder
    private func mainTabShell(lang: AppLanguage, accent: Color) -> some View {
        let baseTabView = TabView(selection: $store.selectedTab) {
            QuranHomeView()
                .tabItem {
                    Label {
                        Text(L.tabRead(lang))
                    } icon: {
                        Image(uiImage: QuranRoundedTabIcon.image(for: .mushafBook))
                    }
                }
                .tag(QuranTab.read)

            QuranSearchView()
                .tabItem {
                    Label {
                        Text(L.tabSearch(lang))
                    } icon: {
                        Image(uiImage: QuranRoundedTabIcon.image(for: .searchLens))
                    }
                }
                .tag(QuranTab.search)

            BookmarksView()
                .tabItem {
                    Label {
                        Text(L.tabSaved(lang))
                    } icon: {
                        Image(uiImage: QuranRoundedTabIcon.image(for: .bookmarkRibbon))
                    }
                }
                .tag(QuranTab.bookmarks)

            SettingsView()
                .tabItem {
                    Label {
                        Text(L.tabSettings(lang))
                    } icon: {
                        Image(uiImage: QuranRoundedTabIcon.image(for: .settingsSliders))
                    }
                }
                .tag(QuranTab.settings)
        }
        .tint(accent)
        .quranAdaptiveTabChrome()

        #if compiler(>=6.2)
        if #available(iOS 26.1, *) {
            // Native iOS 26 / 27 bottom accessory: automatically morphs inline SIDE-BY-SIDE
            // next to the minimized floating tab bar when scrolling down!
            baseTabView
                .tabViewBottomAccessory(isEnabled: audio.hasActiveTrack && !isInsideReader) {
                    AdaptiveTabAudioAccessory()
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

    private var launchSplash: some View {
        let t = store.selectedTheme.tokens
        return ZStack {
            QuranLiquidCanvas()
            VStack(spacing: 14) {
                QuranBrandMarkIcon(size: 58, pageColor: t.accent, starColor: t.softGold)
                Text("Al-Qur'an")
                    .font(.system(size: 20, weight: .semibold))
                    .tracking(-0.35)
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
