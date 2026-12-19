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
    @Namespace private var tabDockGlassNamespace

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
                mainShell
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
                bottomOverlay(tokens: t)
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

    // Concentric bottom overlay hugging the iPhone Home Indicator & rounded corners cleanly.
    private func bottomOverlay(tokens t: QuranThemeTokens) -> some View {
        VStack(spacing: 8) {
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
                if audio.hasActiveTrack && !store.isTabBarMinimized {
                    MiniAudioPlayerBar()
                        .padding(.horizontal, QuranDeviceMetrics.dockHorizontalMargin)
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.90, anchor: .bottom)).combined(with: .move(edge: .bottom)),
                                removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .bottom))
                            )
                        )
                }

                liquidMorphingTabDock(tokens: t)
                    .padding(.horizontal, QuranDeviceMetrics.dockHorizontalMargin)
                    .transition(QuranTransition.glassFloatBottom)
            }
        }
        .padding(.bottom, isInsideReader ? 84 : QuranDeviceMetrics.dockBottomMargin)
        .ignoresSafeArea(.container, edges: .bottom)
        .animation(QuranLiquidSpring.dropletPop, value: store.toastMessage)
        .animation(QuranLiquidSpring.islandMorph, value: store.isTabBarMinimized)
        .animation(QuranLiquidSpring.islandMorph, value: audio.hasActiveTrack)
        .animation(QuranLiquidSpring.viscous, value: isInsideReader)
    }

    // Keep all 4 root views mounted so scroll positions & NavigationStack state survive tab switches instantaneously.
    private var mainShell: some View {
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

    // MARK: - True Liquid Glass Morphing Floating Tab Dock
    // - Keeps exact restored @3x custom rounded tab bar icons
    // - Uses native iOS 26 GlassEffectContainer + glassEffectID for true melting/stretchy capsule <-> orb morph!
    // - Minimizes on scroll DOWN into orb + side-by-side inline audio pillbar; expands IMMEDIATELY on scroll UP mid-list!

    @ViewBuilder
    private func liquidMorphingTabDock(tokens t: QuranThemeTokens) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 24) {
                dockMorphContentiOS26(tokens: t)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            dockMorphContentLegacy(tokens: t)
        }
        #else
        dockMorphContentLegacy(tokens: t)
        #endif
    }

    #if compiler(>=6.2)
    @available(iOS 26.0, *)
    @ViewBuilder
    private func dockMorphContentiOS26(tokens t: QuranThemeTokens) -> some View {
        let lang = store.language
        let isMin = store.isTabBarMinimized
        let orbSize = QuranDeviceMetrics.tabDockMinOrbSize

        HStack(spacing: 10) {
            if isMin {
                Button {
                    QuranHaptics.soft()
                    withAnimation(QuranLiquidSpring.islandMorph) {
                        store.isTabBarMinimized = false
                    }
                } label: {
                    Image(uiImage: QuranRoundedTabIcon.image(for: glyph(for: store.selectedTab)))
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 22, height: 22)
                        .foregroundStyle(t.accent)
                        .frame(width: orbSize, height: orbSize)
                        .contentShape(Circle())
                }
                .quranLiquidPress(intensity: 1.08)
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID("tabdock-capsule", in: tabDockGlassNamespace)
                .transition(.scale(scale: 0.78, anchor: .leading).combined(with: .opacity))
                .accessibilityLabel("Expand navigation bar")

                if audio.hasActiveTrack {
                    inlineMiniAudioPill(tokens: t, height: orbSize)
                        .glassEffect(.regular.interactive(), in: .capsule)
                        .glassEffectID("tabdock-audio-bud", in: tabDockGlassNamespace)
                        .transition(.scale(scale: 0.82, anchor: .leading).combined(with: .opacity))
                } else {
                    Spacer(minLength: 0)
                }
            } else {
                HStack(spacing: 4) {
                    tabDockButton(.read, title: L.tabRead(lang), tokens: t)
                    tabDockButton(.search, title: L.tabSearch(lang), tokens: t)
                    tabDockButton(.bookmarks, title: L.tabSaved(lang), tokens: t)
                    tabDockButton(.settings, title: L.tabSettings(lang), tokens: t)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity)
                .frame(height: QuranDeviceMetrics.tabDockHeight)
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID("tabdock-capsule", in: tabDockGlassNamespace)
                .transition(.scale(scale: 0.90, anchor: .leading).combined(with: .opacity))
            }
        }
        .animation(QuranLiquidSpring.islandMorph, value: isMin)
        .animation(QuranLiquidSpring.islandMorph, value: audio.hasActiveTrack)
    }
    #endif

    // Smooth single-capsule spring morph fallback for iOS 18–25
    private func dockMorphContentLegacy(tokens t: QuranThemeTokens) -> some View {
        let lang = store.language
        let isMin = store.isTabBarMinimized
        let orbSize = QuranDeviceMetrics.tabDockMinOrbSize

        return HStack(spacing: 10) {
            ZStack {
                if isMin {
                    Button {
                        QuranHaptics.soft()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            store.isTabBarMinimized = false
                        }
                    } label: {
                        Image(uiImage: QuranRoundedTabIcon.image(for: glyph(for: store.selectedTab)))
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 22, height: 22)
                            .foregroundStyle(t.accent)
                            .frame(width: orbSize, height: orbSize)
                            .contentShape(Circle())
                    }
                    .quranLiquidPress(intensity: 1.08)
                    .transition(.scale(scale: 0.72).combined(with: .opacity))
                } else {
                    HStack(spacing: 4) {
                        tabDockButton(.read, title: L.tabRead(lang), tokens: t)
                        tabDockButton(.search, title: L.tabSearch(lang), tokens: t)
                        tabDockButton(.bookmarks, title: L.tabSaved(lang), tokens: t)
                        tabDockButton(.settings, title: L.tabSettings(lang), tokens: t)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 5)
                    .transition(.scale(scale: 0.90, anchor: .leading).combined(with: .opacity))
                }
            }
            .frame(maxWidth: isMin ? orbSize : .infinity)
            .frame(height: isMin ? orbSize : QuranDeviceMetrics.tabDockHeight)
            .quranGlassCapsule(interactive: true)
            .shadow(color: Color.black.opacity(0.10), radius: 16, x: 0, y: 6)

            if isMin && audio.hasActiveTrack {
                inlineMiniAudioPill(tokens: t, height: orbSize)
                    .quranGlassCapsule(interactive: true)
                    .shadow(color: Color.black.opacity(0.11), radius: 14, x: 0, y: 5)
                    .transition(.scale(scale: 0.78, anchor: .leading).combined(with: .opacity))
            } else if isMin {
                Spacer(minLength: 0)
            }
        }
        .animation(QuranLiquidSpring.islandMorph, value: isMin)
        .animation(QuranLiquidSpring.islandMorph, value: audio.hasActiveTrack)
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
            VStack(spacing: 2) {
                Image(uiImage: QuranRoundedTabIcon.image(for: glyph(for: tab)))
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                Text(title)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? t.accent : t.secondaryInk)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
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

    private func inlineMiniAudioPill(tokens t: QuranThemeTokens, height: CGFloat) -> some View {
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
        .frame(height: height)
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
