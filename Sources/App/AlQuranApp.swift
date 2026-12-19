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
        ZStack {
            if !repository.isLoaded {
                launchSplash
                    .transition(.opacity.combined(with: .scale(scale: 1.02)))
            } else {
                TabView(selection: $store.selectedTab) {
                    QuranHomeView()
                        .tabItem {
                            Label {
                                Text("baca")
                            } icon: {
                                Image(uiImage: QuranRoundedTabIcon.image(for: .mushafBook))
                            }
                        }
                        .tag(QuranTab.read)

                    QuranSearchView()
                        .tabItem {
                            Label {
                                Text("cari")
                            } icon: {
                                Image(uiImage: QuranRoundedTabIcon.image(for: .searchLens))
                            }
                        }
                        .tag(QuranTab.search)

                    BookmarksView()
                        .tabItem {
                            Label {
                                Text("simpan")
                            } icon: {
                                Image(uiImage: QuranRoundedTabIcon.image(for: .bookmarkRibbon))
                            }
                        }
                        .tag(QuranTab.bookmarks)

                    SettingsView()
                        .tabItem {
                            Label {
                                Text("atur")
                            } icon: {
                                Image(uiImage: QuranRoundedTabIcon.image(for: .settingsSliders))
                            }
                        }
                        .tag(QuranTab.settings)
                }
                .tint(t.accent)
                .quranAdaptiveTabChrome()
                .transition(.opacity)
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
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 17)
                        .padding(.vertical, 10)
                        .quranGlassCapsule()
                        .allowsHitTesting(false)
                        .transition(QuranTransition.glassFloatBottom)
                }

                if repository.isLoaded && audio.hasActiveTrack && !isInsideReader {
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
    }

    private var launchSplash: some View {
        let t = store.selectedTheme.tokens
        return ZStack {
            QuranLiquidCanvas()
            VStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(t.accent.opacity(0.88), lineWidth: 2.0)
                        .frame(width: 48, height: 48)
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(t.softGold.opacity(0.82), lineWidth: 1.7)
                        .frame(width: 48, height: 48)
                        .rotationEffect(.degrees(45))
                    Circle()
                        .fill(t.softGold)
                        .frame(width: 9, height: 9)
                }
                Text("al-qur'an")
                    .font(.system(size: 18, weight: .semibold))
                    .tracking(-0.3)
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
