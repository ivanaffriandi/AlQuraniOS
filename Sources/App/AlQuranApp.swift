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
    @Namespace private var tabIndicatorNamespace

    private var isInsideReader: Bool {
        store.selectedTab == .read && !store.navigationPath.isEmpty
    }

    var body: some View {
        let t = store.selectedTheme.tokens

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
                mainShell(tokens: t)
                    .transition(.opacity.combined(with: .scale(scale: 0.985)))
            }
        }
        .quranThemeRoot(store.selectedTheme, appearance: store.appearanceMode)
        .onAppear {
            AppearanceMode.applyWindowInterfaceStyle(store.appearanceMode)
        }
        .onChange(of: store.selectedTab) { _, _ in
            QuranHaptics.selection()
            if store.isTabBarMinimized {
                withAnimation(QuranLiquidSpring.islandMorph) {
                    store.isTabBarMinimized = false
                }
            }
        }
        .onChange(of: store.selectedReciter) { _, next in
            audio.updatePreferences(reciter: next, autoAdvance: store.autoAdvanceSurah)
        }
        .onChange(of: store.autoAdvanceSurah) { _, next in
            audio.updatePreferences(reciter: store.selectedReciter, autoAdvance: next)
        }
        .overlay(alignment: .bottom) {
            if repository.isLoaded && store.hasCompletedOnboarding {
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

                    if !isInsideReader {
                        // Expanded audio bar floats cleanly above expanded dock; when minimized, audio sits SIDE-BY-SIDE!
                        if audio.hasActiveTrack && !store.isTabBarMinimized {
                            MiniAudioPlayerBar()
                                .padding(.horizontal, 16)
                                .transition(QuranTransition.glassFloatBottom)
                        }

                        floatingTabDock(tokens: t)
                            .transition(QuranTransition.glassFloatBottom)
                    }
                }
                .padding(.bottom, isInsideReader ? 88 : 8)
                .animation(QuranLiquidSpring.dropletPop, value: store.toastMessage)
                .animation(QuranLiquidSpring.islandMorph, value: store.isTabBarMinimized)
                .animation(QuranLiquidSpring.viscous, value: audio.hasActiveTrack)
                .animation(QuranLiquidSpring.viscous, value: isInsideReader)
            }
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
        .quranDrawer(isPresented: $store.showPrayerSheet) {
            PrayerTimesSheet()
                .environmentObject(store)
        }
        .animation(QuranLiquidSpring.viscous, value: repository.isLoaded)
        .animation(QuranLiquidSpring.viscous, value: store.hasCompletedOnboarding)
    }

    // Keep all 4 root views mounted so scroll positions & NavigationStack state survive tab switches instantaneously.
    private func mainShell(tokens t: QuranThemeTokens) -> some View {
        ZStack {
            QuranHomeView()
                .opacity(store.selectedTab == .read ? 1 : 0)
                .allowsHitTesting(store.selectedTab == .read)
                .zIndex(store.selectedTab == .read ? 1 : 0)

            QuranSearchView()
                .opacity(store.selectedTab == .search ? 1 : 0)
                .allowsHitTesting(store.selectedTab == .search)
                .zIndex(store.selectedTab == .search ? 1 : 0)

            BookmarksView()
                .opacity(store.selectedTab == .bookmarks ? 1 : 0)
                .allowsHitTesting(store.selectedTab == .bookmarks)
                .zIndex(store.selectedTab == .bookmarks ? 1 : 0)

            SettingsView()
                .opacity(store.selectedTab == .settings ? 1 : 0)
                .allowsHitTesting(store.selectedTab == .settings)
                .zIndex(store.selectedTab == .settings ? 1 : 0)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    // Custom Liquid Glass Floating Tab Dock:
    // - Keeps exact restored @3x custom rounded tab bar icons
    // - Minimizes on scroll DOWN into a compact glass orb (side-by-side with inline audio pillbar!)
    // - Expands IMMEDIATELY on scroll UP mid-list (never waits for scroll offset 0!)
    private func floatingTabDock(tokens t: QuranThemeTokens) -> some View {
        let lang = store.language
        let isMin = store.isTabBarMinimized

        return HStack(spacing: 10) {
            if isMin {
                // Minimized active tab orb (tap to expand smoothly)
                Button {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.islandMorph) {
                        store.isTabBarMinimized = false
                    }
                } label: {
                    Image(uiImage: QuranRoundedTabIcon.image(for: glyph(for: store.selectedTab)))
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 23, height: 23)
                        .foregroundStyle(t.accent)
                        .frame(width: 54, height: 54)
                        .contentShape(Circle())
                }
                .quranLiquidPress(intensity: 1.05)
                .quranGlassOrb()
                .shadow(color: Color.black.opacity(0.11), radius: 14, x: 0, y: 5)
                .accessibilityLabel("Expand navigation bar")

                // Inline audio pillbar right beside the minimized tab orb!
                if audio.hasActiveTrack {
                    inlineMiniAudioPill(tokens: t)
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                } else {
                    Spacer(minLength: 0)
                }
            } else {
                // Full 4-tab floating Liquid Glass capsule
                HStack(spacing: 4) {
                    tabDockButton(.read, title: L.tabRead(lang), tokens: t)
                    tabDockButton(.search, title: L.tabSearch(lang), tokens: t)
                    tabDockButton(.bookmarks, title: L.tabSaved(lang), tokens: t)
                    tabDockButton(.settings, title: L.tabSettings(lang), tokens: t)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 6)
                .frame(height: 62)
                .quranGlassCapsule()
                .shadow(color: Color.black.opacity(0.10), radius: 18, x: 0, y: 6)
            }
        }
        .padding(.horizontal, isMin ? 18 : 20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func tabDockButton(_ tab: QuranTab, title: String, tokens t: QuranThemeTokens) -> some View {
        let isSelected = (store.selectedTab == tab)
        return Button {
            if store.selectedTab == tab && tab == .read && !store.navigationPath.isEmpty {
                store.navigationPath.removeAll()
            } else {
                store.selectedTab = tab
            }
        } label: {
            VStack(spacing: 2.5) {
                Image(uiImage: QuranRoundedTabIcon.image(for: glyph(for: tab)))
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 21, height: 21)
                Text(title)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? t.accent : t.secondaryInk)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background {
                if isSelected {
                    Capsule(style: .continuous)
                        .fill(t.accent.opacity(0.12))
                        .matchedGeometryEffect(id: "floatingTabActiveCapsule", in: tabIndicatorNamespace)
                }
            }
            .contentShape(Capsule(style: .continuous))
        }
        .quranLiquidPress(intensity: 0.85)
    }

    private func inlineMiniAudioPill(tokens t: QuranThemeTokens) -> some View {
        let sNum = audio.currentSurahNumber ?? 1
        let aNum = audio.currentAyahNumber ?? 1
        let surahName = repository.surah(sNum)?.name ?? "Surah \(sNum)"

        return HStack(spacing: 8) {
            Button {
                QuranHaptics.selection()
                store.showAudioPlayerSheet = true
            } label: {
                HStack(spacing: 8) {
                    if audio.isBuffering {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(t.accent)
                            .frame(width: 16, height: 16)
                    } else {
                        AnimatedRecitationEqualizer(isPlaying: audio.isPlaying, tint: t.accent)
                            .scaleEffect(0.84)
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(surahName) · \(aNum)")
                            .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                        Text(audio.reciter.shortName)
                            .font(.system(size: 10.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 2)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                QuranHaptics.light()
                audio.togglePlayPause()
            } label: {
                QuranRoundedIcon(glyph: audio.isPlaying ? .pauseBars : .playTriangle, size: 13.5)
                    .foregroundStyle(t.primaryInk)
                    .frame(width: 34, height: 34)
                    .background(t.subtleFill, in: Circle())
            }
            .quranLiquidPress(intensity: 1.05)

            Button {
                QuranHaptics.light()
                audio.nextAyah()
            } label: {
                QuranRoundedIcon(glyph: .skipNext, size: 13, weight: .medium)
                    .foregroundStyle(t.primaryInk)
                    .frame(width: 30, height: 30)
            }
            .quranLiquidPress(intensity: 1.05)
        }
        .padding(.leading, 14)
        .padding(.trailing, 9)
        .frame(maxWidth: .infinity)
        .frame(height: 54)
        .quranGlassCapsule()
        .shadow(color: Color.black.opacity(0.11), radius: 14, x: 0, y: 5)
    }

    private func glyph(for tab: QuranTab) -> QuranGlyph {
        switch tab {
        case .read: return .mushafBook
        case .search: return .searchLens
        case .bookmarks: return .bookmarkRibbon
        case .settings: return .settingsSliders
        }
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
