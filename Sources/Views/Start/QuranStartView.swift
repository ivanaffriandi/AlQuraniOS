import SwiftUI
import UIKit

// MARK: - Pure Animated Minimalist Start Page (7 Official Languages, Device Locale Auto-Select, Official Basmalah & iCloud Recovery!)

struct QuranStartView: View {
    @EnvironmentObject private var store: QuranStore
    @ObservedObject private var cloudSync = QuranCloudSyncService.shared
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    @Namespace private var themeRingNamespace
    @Namespace private var startBottomPillNamespace

    @State private var showTopBar: Bool = false
    @State private var showCalligraphy: Bool = false
    @State private var showBottomControls: Bool = false
    @State private var isLaunching: Bool = false
    @State private var showBismillahInterlude: Bool = false
    @State private var fadeOutBismillah: Bool = false
    @State private var isThemeSliderExpanded: Bool = false
    @State private var isDraggingThemeSlider: Bool = false
    @State private var themeSliderDragX: CGFloat = 0
    @State private var themeSliderIdleTask: Task<Void, Never>? = nil
    @State private var startNameDraft: String = ""
    @State private var shouldAskNameAfterSlide: Bool = false
    @State private var isShowingPostSlideNameStep: Bool = false
    @State private var didSeedStartNameState: Bool = false
    @State private var nameMorphBounceScale: CGFloat = 1.0
    @FocusState private var isStartNameFocused: Bool

    let onContinue: () -> Void

    private var isDarkResolved: Bool {
        systemScheme == .dark
    }

    var body: some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let lang = store.language

        ZStack {
            // High-Definition 4x4 Perceptual Metal MeshGradient + Multi-Order Optical Refraction + Physical Archival Micro-Grain
            QuranStartSanctuaryMeshBackdrop(
                edition: store.selectedTheme,
                tokens: t,
                isDark: isDark,
                isPaused: isLaunching
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .animation(.easeInOut(duration: 0.48), value: store.selectedTheme)
            .animation(.easeInOut(duration: 0.38), value: isDark)

            VStack(spacing: 0) {
                // Symmetrical Minimal Top Bar: [ Top-Left Liquid Glass Theme Orb <-> Morphing Slider Pillbar ] · Spacer · [ 7-Language Picker Orb ]
                topUtilityBar(tokens: t, isDark: isDark, lang: lang)
                    .padding(.top, 10)
                    .opacity(showTopBar && !isLaunching ? 1 : 0)
                    .offset(y: showTopBar ? 0 : -8)

                Spacer(minLength: 32)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if isStartNameFocused {
                            isStartNameFocused = false
                            quranDismissKeyboard()
                        }
                        if isThemeSliderExpanded {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                isThemeSliderExpanded = false
                            }
                        }
                    }

                // Pure Animated Centerpiece Calligraphy <-> Post-Slide First-Install Serene Welcome Greeting
                ZStack {
                    if isShowingPostSlideNameStep {
                        VStack(spacing: 8) {
                            Text("Assalamu’alaikum")
                                .font(.system(size: 24, weight: .semibold))
                                .tracking(-0.35)
                                .foregroundStyle(t.primaryInk)

                            Text(
                                L.m(
                                    lang,
                                    en: "How would you like to be called?",
                                    id: "Siapa nama panggilanmu?",
                                    nl: "Hoe mogen we je noemen?",
                                    fr: "Comment souhaitez-vous être appelé ?",
                                    de: "Wie dürfen wir dich nennen?",
                                    zh: "希望我们如何称呼你？",
                                    ja: "お名前（呼び名）を教えてください"
                                )
                            )
                            .font(.system(size: 14.5, weight: .regular))
                            .foregroundStyle(t.secondaryInk.opacity(isDark ? 0.90 : 0.80))
                            .multilineTextAlignment(.center)
                        }
                        .padding(.horizontal, 16)
                        .scaleEffect(isLaunching ? 1.03 : 1.0)
                        .blur(radius: isLaunching ? 4 : 0)
                        .opacity(isLaunching ? 0 : 1)
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.95)).combined(with: .offset(y: 6)),
                                removal: .opacity.combined(with: .scale(scale: 1.02))
                            )
                        )
                    } else {
                        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: isLaunching)) { timeline in
                            let phase = timeline.date.timeIntervalSinceReferenceDate
                            let floatY = CGFloat(sin(phase * 1.15)) * 2.8
                            let breathScale = 1.0 + CGFloat(sin(phase * 0.95)) * 0.008

                            VStack(spacing: 10) {
                                Image("ThuluthCalligraphyMark")
                                    .renderingMode(.template)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 174)
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: isDark
                                                ? [Color.white, t.primaryInk, t.softGold.opacity(0.95)]
                                                : [t.primaryInk, t.primaryInk.opacity(0.88)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .shadow(color: t.softGold.opacity(isDark ? 0.30 : 0.10), radius: 24, x: 0, y: 4)
                                    .padding(.vertical, 6)
                                    .accessibilityLabel("Al-Qur'an al-Karim")
                            }
                            .offset(y: showCalligraphy ? floatY : 16)
                            .scaleEffect(showCalligraphy ? (isLaunching ? 1.04 : breathScale) : 0.91)
                            .blur(radius: showCalligraphy ? (isLaunching ? 4 : 0) : 14)
                            .opacity(showCalligraphy ? (isLaunching ? 0 : 1) : 0)
                        }
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace),
                                removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.94))
                            )
                        )
                    }
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    if isStartNameFocused {
                        isStartNameFocused = false
                        quranDismissKeyboard()
                    }
                    if isThemeSliderExpanded {
                        QuranHaptics.light()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isThemeSliderExpanded = false
                        }
                    }
                }
                .animation(QuranLiquidSpring.morph, value: store.selectedTheme)

                Spacer(minLength: 32)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if isStartNameFocused {
                            isStartNameFocused = false
                            quranDismissKeyboard()
                        }
                        if isThemeSliderExpanded {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                isThemeSliderExpanded = false
                            }
                        }
                    }

                // Pure Minimalist Bottom Controls: Tactile Haptic Liquid Glass Slide-to-Read + Copyright
                bottomControlsSection(tokens: t, isDark: isDark, lang: lang)
                    .padding(.bottom, 16)
                    .opacity(showBottomControls && !isLaunching ? 1 : 0)
                    .offset(y: showBottomControls ? 0 : 16)
            }
            .padding(.horizontal, 26)
            .allowsHitTesting(!isLaunching)

            // Post-Slide Official Localized Basmalah Greeting (Exact Official QS. 1:1 in All 7 Languages!)
            if showBismillahInterlude {
                Text(L.startBismillahTranslated(lang))
                    .font(.system(size: 16, weight: .regular))
                    .tracking(0.1)
                    .lineSpacing(4.8)
                    .foregroundStyle(t.primaryInk.opacity(isDark ? 0.94 : 0.88))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 312)
                    .padding(.horizontal, 26)
                    .opacity(fadeOutBismillah ? 0 : 1)
                    .scaleEffect(fadeOutBismillah ? 1.02 : 1.0)
                    .blur(radius: fadeOutBismillah ? 4 : 0)
                    .transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.96)).combined(with: AnyTransition(.blurReplace)),
                            removal: .opacity
                        )
                    )
                    .allowsHitTesting(false)
            }
        }
        .onAppear {
            AppearanceMode.applyWindowInterfaceStyle(.system)
            if !didSeedStartNameState {
                didSeedStartNameState = true
                let existingName = store.userDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
                startNameDraft = existingName
                #if targetEnvironment(simulator)
                let isAutomatedMockup = (ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"] != nil)
                #else
                let isAutomatedMockup = false
                #endif
                shouldAskNameAfterSlide = !isAutomatedMockup && !store.hasCompletedStartNamePrompt && existingName.isEmpty
                isShowingPostSlideNameStep = false
            }
            runEntranceChoreography()
        }
        .onChange(of: store.userDisplayName) { _, updated in
            let cleaned = updated.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cleaned.isEmpty {
                shouldAskNameAfterSlide = false
            }
        }
        .onChange(of: isThemeSliderExpanded) { _, expanded in
            if !expanded {
                cancelThemeSliderIdleTimer()
            }
        }
        .onDisappear {
            cancelThemeSliderIdleTimer()
        }
    }

    private func cancelThemeSliderIdleTimer() {
        themeSliderIdleTask?.cancel()
        themeSliderIdleTask = nil
    }

    private func scheduleThemeSliderAutoCollapse(after seconds: Double = 2.6) {
        cancelThemeSliderIdleTimer()
        themeSliderIdleTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled, isThemeSliderExpanded, !isDraggingThemeSlider, !isLaunching else { return }
            withAnimation(QuranLiquidSpring.islandMorph) {
                isThemeSliderExpanded = false
            }
        }
    }

    private func topUtilityBar(tokens t: QuranThemeTokens, isDark: Bool, lang: AppLanguage) -> some View {
        let allThemes = QuranAppTheme.allCases
        let activeIdx = allThemes.firstIndex(of: store.selectedTheme) ?? 0

        return HStack(alignment: .top, spacing: 10) {
            // Top-Left Liquid Glass Theme Orb -> Morphs into Tactile Horizontal Liquid Glass Theme Slider Pillbar!
            VStack(alignment: .leading, spacing: 5) {
                if isThemeSliderExpanded {
                    GeometryReader { geo in
                        let pillW = geo.size.width
                        let pillH: CGFloat = 36
                        let inset: CGFloat = 4
                        let knobSize: CGFloat = 28
                        let maxTravel = max(1, pillW - knobSize - inset * 2)
                        let stepFrac = CGFloat(activeIdx) / CGFloat(max(1, allThemes.count - 1))
                        let restingX = stepFrac * maxTravel
                        let liveX = isDraggingThemeSlider ? min(maxTravel, max(0, themeSliderDragX)) : restingX

                        ZStack(alignment: .leading) {
                            // Liquid Glass Pillbar Shell
                            Capsule(style: .continuous)
                                .fill(Color.clear)
                                .quranGlassCapsule(interactive: true)
                                .matchedGeometryEffect(id: "startTopThemeShell", in: themeRingNamespace)

                            // Subtle 11-Theme Micro-Detent Track Dots
                            HStack(spacing: 0) {
                                ForEach(Array(allThemes.enumerated()), id: \.element.id) { idx, option in
                                    Circle()
                                        .fill(option.startSwatchGradient(isDark: isDark))
                                        .frame(width: idx == activeIdx ? 6.5 : 5, height: idx == activeIdx ? 6.5 : 5)
                                        .opacity(idx == activeIdx ? 0.95 : 0.62)
                                        .frame(maxWidth: .infinity)
                                }
                            }
                            .padding(.horizontal, inset + knobSize * 0.34)
                            .allowsHitTesting(false)

                            // Draggable Circular Liquid Glass + Satin Theme Knob ("buletan di dalam pillbarnya")
                            ZStack {
                                Circle()
                                    .fill(isDark ? Color.white.opacity(0.94) : Color.white)
                                    .shadow(color: Color.black.opacity(isDark ? 0.28 : 0.14), radius: 5, x: 0, y: 2)

                                Circle()
                                    .fill(store.selectedTheme.startSwatchGradient(isDark: isDark))
                                    .frame(width: 17, height: 17)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(
                                                isDark ? Color.white.opacity(0.36) : Color.black.opacity(0.10),
                                                lineWidth: 0.75
                                            )
                                    )
                                    .matchedGeometryEffect(id: "startTopThemeSwatch", in: themeRingNamespace)
                            }
                            .frame(width: knobSize, height: knobSize)
                            .scaleEffect(isDraggingThemeSlider ? 1.07 : 1.0)
                            .animation(QuranLiquidSpring.jellyPress, value: isDraggingThemeSlider)
                            .offset(x: inset + liveX)
                            .allowsHitTesting(false)
                        }
                        .frame(width: pillW, height: pillH)
                        .contentShape(Capsule(style: .continuous))
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    cancelThemeSliderIdleTimer()
                                    let touchX = value.location.x - inset - knobSize * 0.5
                                    let clamped = min(maxTravel, max(0, touchX))
                                    if !isDraggingThemeSlider {
                                        isDraggingThemeSlider = true
                                        QuranHaptics.prepareSlider()
                                    }
                                    themeSliderDragX = clamped

                                    let rawIndex = (clamped / maxTravel) * CGFloat(max(1, allThemes.count - 1))
                                    let nextIndex = min(allThemes.count - 1, max(0, Int(rawIndex.rounded())))
                                    let nextTheme = allThemes[nextIndex]
                                    if nextTheme != store.selectedTheme {
                                        QuranHaptics.themeSliderDetent()
                                        withAnimation(.easeInOut(duration: 0.22)) {
                                            store.selectedTheme = nextTheme
                                        }
                                    }
                                }
                                .onEnded { value in
                                    let travelDist = hypot(value.translation.width, value.translation.height)
                                    let startOnKnob = abs((value.startLocation.x - inset - knobSize * 0.5) - restingX) <= knobSize * 0.65
                                    isDraggingThemeSlider = false

                                    if travelDist < 3.5 && startOnKnob {
                                        // Tapping the circular knob itself folds the slider pillbar smoothly back into the circular orb!
                                        cancelThemeSliderIdleTimer()
                                        QuranHaptics.light()
                                        withAnimation(QuranLiquidSpring.islandMorph) {
                                            isThemeSliderExpanded = false
                                        }
                                    } else {
                                        QuranHaptics.soft()
                                        scheduleThemeSliderAutoCollapse(after: 2.5)
                                    }
                                }
                        )
                    }
                    .frame(maxWidth: 236)
                    .frame(height: 36)

                    Text(store.selectedTheme.startPillTitle(for: lang))
                        .id("top-theme-caption-\(store.selectedTheme.rawValue)-\(lang.rawValue)")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(0.1)
                        .foregroundStyle(t.secondaryInk.opacity(0.88))
                        .padding(.leading, 8)
                        .transition(.blurReplace)
                } else {
                    Button {
                        QuranHaptics.prepareSlider()
                        QuranHaptics.themeSliderDetent()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isThemeSliderExpanded = true
                        }
                        scheduleThemeSliderAutoCollapse(after: 2.8)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color.clear)
                                .frame(width: 36, height: 36)
                                .quranGlassOrb(interactive: true)
                                .matchedGeometryEffect(id: "startTopThemeShell", in: themeRingNamespace)

                            Circle()
                                .fill(store.selectedTheme.startSwatchGradient(isDark: isDark))
                                .frame(width: 16, height: 16)
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            isDark ? Color.white.opacity(0.38) : Color.black.opacity(0.12),
                                            lineWidth: 0.8
                                        )
                                )
                                .matchedGeometryEffect(id: "startTopThemeSwatch", in: themeRingNamespace)
                        }
                        .frame(width: 36, height: 36)
                        .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(L.chooseAtmosphere(lang)): \(store.selectedTheme.title(for: lang))")
                }
            }

            Spacer(minLength: 10)

            // 7-Language Picker Orb (Pre-selected to Device Language on First Open!)
            Menu {
                ForEach(AppLanguage.allCases) { option in
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.language = option
                        }
                    } label: {
                        HStack {
                            Text(option.displayName)
                            if store.language == option {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                Text(lang.shortLabel)
                    .id("lang-orb-\(lang.rawValue)")
                    .font(.system(size: 11.5, weight: .semibold))
                    .tracking(0.3)
                    .foregroundStyle(t.primaryInk)
                    .transition(.blurReplace)
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
            }
            .accessibilityLabel(L.secLanguage(lang))
        }
    }

    private func handleSlideUnlocked() {
        isThemeSliderExpanded = false
        if shouldAskNameAfterSlide {
            // Kenyal Liquid Glass split from completed Slide-to-Read right into Welcome & Optional Name Input + Checkmark Orb!
            withAnimation(.interpolatingSpring(mass: 0.36, stiffness: 350, damping: 12.8)) {
                nameMorphBounceScale = 1.045
            }
            withAnimation(.interpolatingSpring(mass: 0.44, stiffness: 260, damping: 13.8)) {
                isShowingPostSlideNameStep = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(.interpolatingSpring(mass: 0.44, stiffness: 250, damping: 14.2)) {
                    nameMorphBounceScale = 1.0
                }
            }
        } else {
            triggerBismillahLaunch()
        }
    }

    private func completeStartNameOnboarding() {
        let cleaned = startNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        isStartNameFocused = false
        quranDismissKeyboard()
        if !cleaned.isEmpty {
            store.userDisplayName = cleaned
        }
        store.hasCompletedStartNamePrompt = true
        shouldAskNameAfterSlide = false
        QuranHaptics.success()
        triggerBismillahLaunch()
    }

    @ViewBuilder
    private func startBottomGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 10) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    private func bottomControlsSection(tokens t: QuranThemeTokens, isDark: Bool, lang: AppLanguage) -> some View {
        let trimmedDraft = startNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasTypedName = !trimmedDraft.isEmpty

        return VStack(spacing: 14) {
            startBottomGlassContainer {
                ZStack {
                    if !isShowingPostSlideNameStep {
                        // Step 1 (Always First!): Extra-Kenyal Native Liquid Glass Slide-to-Read Control
                        QuranLiquidSlideControl(
                            title: L.slideToRead(lang),
                            labelColor: t.secondaryInk.opacity(isDark ? 0.92 : 0.88),
                            shimmerColor: isDark ? Color.white.opacity(0.95) : t.primaryInk.opacity(0.78),
                            knobFill: isDark ? Color.white.opacity(0.96) : Color.white,
                            knobIconColor: isDark ? Color(white: 0.10) : t.primaryInk,
                            progressFill: t.primaryInk.opacity(isDark ? 0.13 : 0.06),
                            morphNamespace: startBottomPillNamespace,
                            trackMorphID: "startBottomLiquidTrack",
                            knobMorphID: "startBottomLiquidKnob"
                        ) {
                            handleSlideUnlocked()
                        }
                        .transition(.identity)
                    } else {
                        // Step 2 (First-Install Post-Slide Only): Separated Pure Typographic Liquid Glass Name Pillbar + Separate Checkmark Orb -> Bismillah!
                        HStack(spacing: 10) {
                            TextField(
                                L.m(
                                    lang,
                                    en: "Your name (optional)",
                                    id: "Nama panggilan (opsional)",
                                    nl: "Jouw naam (optioneel)",
                                    fr: "Votre prénom (optionnel)",
                                    de: "Dein Name (optional)",
                                    zh: "你的称呼（选填）",
                                    ja: "お名前（任意）"
                                ),
                                text: $startNameDraft
                            )
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                            .tint(t.accent)
                            .focused($isStartNameFocused)
                            .submitLabel(.done)
                            .autocorrectionDisabled()
                            .onSubmit {
                                completeStartNameOnboarding()
                            }
                            .padding(.horizontal, 20)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .frame(height: 56)
                            .contentShape(Capsule(style: .continuous))
                            .onTapGesture {
                                if !isStartNameFocused {
                                    QuranHaptics.selection()
                                    isStartNameFocused = true
                                }
                            }
                            .quranGlassCapsule(interactive: true)
                            .matchedGeometryEffect(id: "startBottomLiquidTrack", in: startBottomPillNamespace)

                            Button {
                                completeStartNameOnboarding()
                            } label: {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 16.5, weight: .bold))
                                    .foregroundStyle(
                                        hasTypedName
                                            ? t.primaryInk
                                            : t.primaryInk.opacity(isDark ? 0.78 : 0.64)
                                    )
                                    .scaleEffect(hasTypedName ? 1.06 : 0.95)
                                    .animation(QuranLiquidSpring.jellyPress, value: hasTypedName)
                                    .frame(width: 56, height: 56)
                                    .contentShape(Circle())
                                    .quranGlassOrb(interactive: true)
                                    .matchedGeometryEffect(id: "startBottomLiquidKnob", in: startBottomPillNamespace)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L.continueButton(lang))
                        }
                        .frame(maxWidth: 296)
                        .transition(.identity)
                    }
                }
            }
            .scaleEffect(x: nameMorphBounceScale, y: 2.0 - nameMorphBounceScale)

            Text(L.copyrightLine)
                .font(.system(size: 10.5, weight: .medium))
                .tracking(0.15)
                .foregroundStyle(t.secondaryInk.opacity(isDark ? 0.68 : 0.56))
        }
    }

    private func triggerBismillahLaunch() {
        guard !isLaunching else { return }
        withAnimation(.easeInOut(duration: 0.32)) {
            isLaunching = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
            withAnimation(.spring(duration: 0.65, bounce: 0.0)) {
                showBismillahInterlude = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.58) {
            withAnimation(.easeInOut(duration: 0.30)) {
                fadeOutBismillah = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.86) {
            onContinue()
            QuranCloudSyncService.shared.pullAndMergeFromCloud()
        }
    }

    private func runEntranceChoreography() {
        withAnimation(QuranLiquidSpring.startReveal.delay(0.04)) {
            showTopBar = true
        }
        withAnimation(.spring(duration: 0.85, bounce: 0.04).delay(0.12)) {
            showCalligraphy = true
        }
        withAnimation(QuranLiquidSpring.startReveal.delay(0.32)) {
            showBottomControls = true
        }
    }
}

// MARK: - Pure Seamless Atmospheric Silk Backdrop (Zero Grain/Noise Pattern, Zero Patchy Mesh Bands — Ultra-Clean Native iOS Sky & Horizon Glow)

private struct QuranStartSanctuaryMeshBackdrop: View {
    let edition: QuranAppTheme
    let tokens: QuranThemeTokens
    let isDark: Bool
    var isPaused: Bool = false

    @Environment(\.scenePhase) private var scenePhase

    struct CleanAtmospherePalette {
        let zenith: Color
        let upperSky: Color
        let midHorizon: Color
        let lowerBase: Color
        let centerAura: Color
        let horizonGlow: Color
    }

    static func palette(for edition: QuranAppTheme, isDark: Bool) -> CleanAtmospherePalette {
        func c(_ r: Double, _ g: Double, _ b: Double) -> Color {
            Color(red: r, green: g, blue: b)
        }
        switch edition {
        case .ivory:
            return isDark
                ? CleanAtmospherePalette(
                    zenith: c(0.12, 0.15, 0.25),
                    upperSky: c(0.16, 0.20, 0.32),
                    midHorizon: c(0.21, 0.22, 0.31),
                    lowerBase: c(0.17, 0.17, 0.23),
                    centerAura: c(0.92, 0.82, 0.64),
                    horizonGlow: c(0.54, 0.66, 0.90)
                )
                : CleanAtmospherePalette(
                    zenith: c(0.98, 0.97, 0.94),
                    upperSky: c(0.97, 0.95, 0.91),
                    midHorizon: c(0.96, 0.93, 0.87),
                    lowerBase: c(0.93, 0.89, 0.83),
                    centerAura: c(1.00, 0.98, 0.92),
                    horizonGlow: c(0.90, 0.83, 0.70)
                )

        case .linen:
            return isDark
                ? CleanAtmospherePalette(
                    zenith: c(0.17, 0.12, 0.11),
                    upperSky: c(0.23, 0.16, 0.14),
                    midHorizon: c(0.29, 0.20, 0.16),
                    lowerBase: c(0.21, 0.15, 0.13),
                    centerAura: c(0.96, 0.74, 0.52),
                    horizonGlow: c(0.82, 0.54, 0.40)
                )
                : CleanAtmospherePalette(
                    zenith: c(0.97, 0.94, 0.90),
                    upperSky: c(0.96, 0.91, 0.86),
                    midHorizon: c(0.94, 0.88, 0.82),
                    lowerBase: c(0.91, 0.84, 0.77),
                    centerAura: c(1.00, 0.96, 0.90),
                    horizonGlow: c(0.88, 0.72, 0.58)
                )

        case .ink:
            return isDark
                ? CleanAtmospherePalette(
                    zenith: c(0.11, 0.13, 0.19),
                    upperSky: c(0.15, 0.18, 0.25),
                    midHorizon: c(0.19, 0.22, 0.30),
                    lowerBase: c(0.14, 0.16, 0.22),
                    centerAura: c(0.86, 0.90, 0.98),
                    horizonGlow: c(0.60, 0.68, 0.84)
                )
                : CleanAtmospherePalette(
                    zenith: c(0.98, 0.98, 0.99),
                    upperSky: c(0.96, 0.96, 0.97),
                    midHorizon: c(0.94, 0.94, 0.96),
                    lowerBase: c(0.90, 0.91, 0.93),
                    centerAura: c(1.00, 1.00, 1.00),
                    horizonGlow: c(0.80, 0.82, 0.86)
                )

        case .madinah:
            return isDark
                ? CleanAtmospherePalette(
                    zenith: c(0.09, 0.18, 0.15),
                    upperSky: c(0.13, 0.25, 0.20),
                    midHorizon: c(0.19, 0.29, 0.22),
                    lowerBase: c(0.14, 0.22, 0.17),
                    centerAura: c(0.94, 0.82, 0.48),
                    horizonGlow: c(0.36, 0.78, 0.58)
                )
                : CleanAtmospherePalette(
                    zenith: c(0.94, 0.96, 0.93),
                    upperSky: c(0.92, 0.95, 0.90),
                    midHorizon: c(0.93, 0.92, 0.84),
                    lowerBase: c(0.87, 0.89, 0.81),
                    centerAura: c(0.99, 0.96, 0.84),
                    horizonGlow: c(0.56, 0.78, 0.66)
                )

        case .mist:
            return isDark
                ? CleanAtmospherePalette(
                    zenith: c(0.09, 0.17, 0.30),
                    upperSky: c(0.13, 0.25, 0.42),
                    midHorizon: c(0.18, 0.33, 0.51),
                    lowerBase: c(0.14, 0.24, 0.39),
                    centerAura: c(0.68, 0.88, 1.00),
                    horizonGlow: c(0.44, 0.78, 0.92)
                )
                : CleanAtmospherePalette(
                    zenith: c(0.90, 0.95, 0.99),
                    upperSky: c(0.86, 0.92, 0.98),
                    midHorizon: c(0.84, 0.90, 0.96),
                    lowerBase: c(0.79, 0.87, 0.94),
                    centerAura: c(1.00, 0.99, 0.97),
                    horizonGlow: c(0.58, 0.78, 0.94)
                )

        case .sage:
            return isDark
                ? CleanAtmospherePalette(
                    zenith: c(0.10, 0.18, 0.15),
                    upperSky: c(0.14, 0.26, 0.21),
                    midHorizon: c(0.19, 0.31, 0.25),
                    lowerBase: c(0.14, 0.23, 0.19),
                    centerAura: c(0.68, 0.90, 0.76),
                    horizonGlow: c(0.84, 0.82, 0.58)
                )
                : CleanAtmospherePalette(
                    zenith: c(0.91, 0.95, 0.92),
                    upperSky: c(0.87, 0.93, 0.89),
                    midHorizon: c(0.86, 0.91, 0.86),
                    lowerBase: c(0.80, 0.87, 0.82),
                    centerAura: c(0.99, 0.99, 0.94),
                    horizonGlow: c(0.56, 0.76, 0.64)
                )

        case .dusk:
            return isDark
                ? CleanAtmospherePalette(
                    zenith: c(0.13, 0.12, 0.26),
                    upperSky: c(0.19, 0.17, 0.35),
                    midHorizon: c(0.28, 0.21, 0.39),
                    lowerBase: c(0.21, 0.16, 0.30),
                    centerAura: c(0.94, 0.70, 0.76),
                    horizonGlow: c(0.68, 0.60, 0.96)
                )
                : CleanAtmospherePalette(
                    zenith: c(0.92, 0.90, 0.97),
                    upperSky: c(0.90, 0.88, 0.96),
                    midHorizon: c(0.93, 0.87, 0.91),
                    lowerBase: c(0.86, 0.81, 0.88),
                    centerAura: c(0.99, 0.92, 0.88),
                    horizonGlow: c(0.70, 0.60, 0.86)
                )

        case .dune:
            return isDark
                ? CleanAtmospherePalette(
                    zenith: c(0.17, 0.12, 0.12),
                    upperSky: c(0.25, 0.17, 0.14),
                    midHorizon: c(0.34, 0.22, 0.16),
                    lowerBase: c(0.24, 0.16, 0.13),
                    centerAura: c(0.98, 0.74, 0.44),
                    horizonGlow: c(0.88, 0.56, 0.36)
                )
                : CleanAtmospherePalette(
                    zenith: c(0.97, 0.94, 0.88),
                    upperSky: c(0.96, 0.90, 0.82),
                    midHorizon: c(0.95, 0.86, 0.74),
                    lowerBase: c(0.90, 0.80, 0.67),
                    centerAura: c(1.00, 0.95, 0.82),
                    horizonGlow: c(0.90, 0.68, 0.44)
                )

        case .jumuah:
            return isDark
                ? CleanAtmospherePalette(
                    zenith: c(0.09, 0.19, 0.16),
                    upperSky: c(0.14, 0.27, 0.22),
                    midHorizon: c(0.21, 0.31, 0.23),
                    lowerBase: c(0.15, 0.23, 0.18),
                    centerAura: c(0.96, 0.84, 0.48),
                    horizonGlow: c(0.36, 0.84, 0.66)
                )
                : CleanAtmospherePalette(
                    zenith: c(0.92, 0.96, 0.93),
                    upperSky: c(0.89, 0.94, 0.90),
                    midHorizon: c(0.93, 0.92, 0.82),
                    lowerBase: c(0.86, 0.88, 0.79),
                    centerAura: c(1.00, 0.96, 0.80),
                    horizonGlow: c(0.46, 0.76, 0.62)
                )

        case .ramadan:
            return isDark
                ? CleanAtmospherePalette(
                    zenith: c(0.09, 0.14, 0.28),
                    upperSky: c(0.14, 0.21, 0.38),
                    midHorizon: c(0.22, 0.25, 0.39),
                    lowerBase: c(0.16, 0.19, 0.31),
                    centerAura: c(0.96, 0.82, 0.46),
                    horizonGlow: c(0.48, 0.70, 0.96)
                )
                : CleanAtmospherePalette(
                    zenith: c(0.95, 0.94, 0.90),
                    upperSky: c(0.94, 0.92, 0.87),
                    midHorizon: c(0.95, 0.89, 0.79),
                    lowerBase: c(0.89, 0.84, 0.75),
                    centerAura: c(1.00, 0.94, 0.78),
                    horizonGlow: c(0.58, 0.66, 0.84)
                )

        case .eid:
            return isDark
                ? CleanAtmospherePalette(
                    zenith: c(0.09, 0.19, 0.21),
                    upperSky: c(0.14, 0.28, 0.28),
                    midHorizon: c(0.21, 0.32, 0.28),
                    lowerBase: c(0.15, 0.24, 0.22),
                    centerAura: c(0.98, 0.86, 0.56),
                    horizonGlow: c(0.42, 0.88, 0.78)
                )
                : CleanAtmospherePalette(
                    zenith: c(0.94, 0.97, 0.94),
                    upperSky: c(0.92, 0.95, 0.92),
                    midHorizon: c(0.95, 0.92, 0.84),
                    lowerBase: c(0.88, 0.89, 0.82),
                    centerAura: c(1.00, 0.96, 0.82),
                    horizonGlow: c(0.48, 0.80, 0.72)
                )
        }
    }

    var body: some View {
        let p = Self.palette(for: edition, isDark: isDark)

        ZStack {
            // 1. Deep Silky Seamless Atmospheric Base Canvas (Zero Grain/Noise Pattern, Zero Patchy Grid)
            LinearGradient(
                stops: [
                    .init(color: p.zenith, location: 0.00),
                    .init(color: p.upperSky, location: 0.36),
                    .init(color: p.midHorizon, location: 0.72),
                    .init(color: p.lowerBase, location: 1.00)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // 2. Luminous Multi-Layer Ethereal Light Blooms ("Pendar Cahaya" — Crown Glow, Sacred Calligraphy Halo, & Warm Horizon Uplight)
            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: isPaused || scenePhase != .active)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let crownX = 0.50 + CGFloat(sin(t * 0.24)) * 0.10
                let crownY = 0.12 + CGFloat(cos(t * 0.19)) * 0.03
                let haloBreath = 1.0 + CGFloat(sin(t * 0.52)) * 0.06
                let horizonX = 0.50 - CGFloat(sin(t * 0.21)) * 0.08

                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height

                    ZStack {
                        // A. Upper Celestial Crown Light Bloom (Soft Sky/Moonlight Aura Entering From Above)
                        RadialGradient(
                            stops: [
                                .init(color: p.horizonGlow.opacity(isDark ? 0.34 : 0.28), location: 0.00),
                                .init(color: p.centerAura.opacity(isDark ? 0.14 : 0.14), location: 0.42),
                                .init(color: Color.clear, location: 1.00)
                            ],
                            center: UnitPoint(x: crownX, y: crownY),
                            startRadius: 4,
                            endRadius: max(w * 0.92, h * 0.46)
                        )
                        .blendMode(isDark ? .plusLighter : .normal)

                        // B. Wide Outer Diffusion + Warm Luminous Core Halo Behind Thuluth Calligraphy
                        RadialGradient(
                            stops: [
                                .init(color: p.centerAura.opacity(isDark ? 0.38 : 0.46), location: 0.00),
                                .init(color: p.centerAura.opacity(isDark ? 0.18 : 0.22), location: 0.34),
                                .init(color: p.horizonGlow.opacity(isDark ? 0.08 : 0.07), location: 0.65),
                                .init(color: Color.clear, location: 1.00)
                            ],
                            center: UnitPoint(x: 0.50, y: 0.46),
                            startRadius: 2,
                            endRadius: max(w * 0.68, 250) * haloBreath
                        )
                        .blendMode(isDark ? .plusLighter : .normal)

                        // C. Warm Horizon Uplight Rising Behind the Liquid Glass Slider (Rich Glass Refraction!)
                        Ellipse()
                            .fill(
                                RadialGradient(
                                    stops: [
                                        .init(color: p.centerAura.opacity(isDark ? 0.26 : 0.22), location: 0.00),
                                        .init(color: p.horizonGlow.opacity(isDark ? 0.24 : 0.18), location: 0.44),
                                        .init(color: Color.clear, location: 1.00)
                                    ],
                                    center: .center,
                                    startRadius: 6,
                                    endRadius: w * 0.80
                                )
                            )
                            .frame(width: w * 1.55, height: h * 0.46)
                            .position(x: w * horizonX, y: h * 0.94)
                            .blendMode(isDark ? .plusLighter : .normal)
                    }
                }
            }
        }
    }
}

// MARK: - Native Liquid Glass Fresh-Install iCloud Recovery Drawer

private struct StartICloudRecoveryDrawer: View {
    @EnvironmentObject private var store: QuranStore
    @ObservedObject private var cloudSync = QuranCloudSyncService.shared
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    let onCompletedRestore: () -> Void

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: L.m(
                    lang,
                    en: "Restore from iCloud",
                    id: "Pulihkan dari iCloud",
                    nl: "Herstel vanuit iCloud",
                    fr: "Restaurer depuis iCloud",
                    de: "Aus iCloud wiederherstellen",
                    zh: "从 iCloud 恢复数据",
                    ja: "iCloudからデータを復元"
                ),
                onClose: {
                    cloudSync.hasDismissedOnboardingRestorePrompt = true
                    dismiss()
                }
            )
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                if let summary = cloudSync.discoveredCloudBackup {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 11) {
                            Image(systemName: "icloud.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .frame(width: 40, height: 40)
                                .background(t.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                            VStack(alignment: .leading, spacing: 2.5) {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Previous App Data Found",
                                        id: "Data Sebelumnya Ditemukan di iCloud",
                                        nl: "Eerdere app-gegevens gevonden",
                                        fr: "Données précédentes détectées",
                                        de: "Frühere App-Daten gefunden",
                                        zh: "已找到先前的 iCloud 数据",
                                        ja: "以前のiCloudデータが見つかりました"
                                    )
                                )
                                .font(.system(size: 14.5, weight: .bold))
                                .foregroundStyle(t.primaryInk)

                                Text(formattedSummaryText(summary: summary, lang: lang))
                                    .font(.system(size: 12))
                                    .foregroundStyle(t.secondaryInk)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        Button {
                            QuranHaptics.selection()
                            if cloudSync.restoreFromNativeICloudBackup() {
                                onCompletedRestore()
                            }
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "arrow.clockwise.icloud.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                Text(
                                    L.m(
                                        lang,
                                        en: "Restore Detected iCloud Backup",
                                        id: "Pulihkan Cadangan iCloud Ini",
                                        nl: "Herstel deze iCloud-back-up",
                                        fr: "Restaurer cette sauvegarde iCloud",
                                        de: "Diese iCloud-Sicherung wiederherstellen",
                                        zh: "立即恢复此 iCloud 备份",
                                        ja: "このiCloudバックアップを復元"
                                    )
                                )
                                .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(t.primaryButtonLabel)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(t.accent, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(16)
                    .quranEditorialSurface(cornerRadius: 18)
                } else {
                    Text(
                        L.m(
                            lang,
                            en: "Used Al-Qur'an before? Restore your previous backup file (.qbackup) directly from iCloud Drive—including Last Read, Khatam progress, Bookmarks, Highlights, Journal Notes, Photos, Fasting & Agenda.",
                            id: "Pernah memakai aplikasi ini sebelumnya? Pulihkan file cadangan (.qbackup) langsung dari iCloud Drive—lengkap dengan Terakhir Baca, Khatam, Penanda, Sorotan, Jurnal, Foto, Puasa & Agenda.",
                            nl: "Eerder deze app gebruikt? Herstel je eerdere back-up (.qbackup) direct vanuit iCloud Drive inclusief notities, markeringen en voortgang.",
                            fr: "Vous avez déjà utilisé l’application ? Restaurez votre sauvegarde (.qbackup) depuis iCloud Drive avec vos notes, surlignages et lectures.",
                            de: "App zuvor genutzt? Stelle deine Sicherung (.qbackup) direkt aus iCloud Drive wieder her—inklusive Lesezeichen, Notizen und Fotos.",
                            zh: "之前使用过本应用？可直接从 iCloud 云盘选择备份文件（.qbackup），完整恢复上次阅读、通读进度、高亮、札记与照片。",
                            ja: "以前このアプリをご利用でしたか？iCloud Driveからバックアップ（.qbackup）を選択して、しおり・進捗・ハイライト・ノート・写真を復元できます。"
                        )
                    )
                    .font(.system(size: 13))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(3.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(15)
                    .quranEditorialSurface(cornerRadius: 18)
                }

                Button {
                    QuranHaptics.selection()
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                        cloudSync.presentRestoreFromICloudDrivePicker { ok in
                            if ok {
                                onCompletedRestore()
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "folder.fill.badge.person.crop")
                            .font(.system(size: 13.5, weight: .semibold))
                        Text(
                            L.m(
                                lang,
                                en: "Choose Backup from iCloud Drive",
                                id: "Pilih File Cadangan dari iCloud Drive",
                                nl: "Kies back-up uit iCloud Drive",
                                fr: "Choisir une sauvegarde sur iCloud Drive",
                                de: "Sicherung aus iCloud Drive wählen",
                                zh: "从 iCloud 云盘选择备份文件",
                                ja: "iCloud Driveからバックアップを選択"
                            )
                        )
                        .font(.system(size: 13.5, weight: .semibold))
                    }
                    .foregroundStyle(t.accent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .quranGlassCapsule(prominentTint: t.accent.opacity(0.13), interactive: true)
                }
                .buttonStyle(.plain)

                Button {
                    QuranHaptics.light()
                    cloudSync.hasDismissedOnboardingRestorePrompt = true
                    dismiss()
                } label: {
                    Text(
                        L.m(
                            lang,
                            en: "Start Fresh Without Restoring",
                            id: "Mulai Baru Tanpa Memulihkan",
                            nl: "Begin opnieuw zonder herstel",
                            fr: "Commencer à neuf sans restaurer",
                            de: "Neu beginnen ohne Wiederherstellung",
                            zh: "不恢复，全新开始",
                            ja: "復元せずに新しく始める"
                        )
                    )
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 14)
        }
    }

    private func formattedSummaryText(summary: QuranBackupSummary, lang: AppLanguage) -> String {
        var parts: [String] = []
        if let s = summary.lastSurahNumber, let a = summary.lastAyahNumber {
            parts.append("QS \(s):\(a)")
        }
        if summary.readPagesCount > 0 {
            parts.append("\(summary.readPagesCount) \(L.pagesFull(lang))")
        }
        if summary.notesCount > 0 {
            let notesWord = L.m(
                lang,
                en: "notes",
                id: "catatan",
                nl: "notities",
                fr: "notes",
                de: "Notizen",
                zh: "篇札记",
                ja: "件のノート"
            )
            parts.append("\(summary.notesCount) \(notesWord)")
        }
        if summary.highlightsCount > 0 {
            let hlWord = L.m(
                lang,
                en: "highlights",
                id: "sorotan",
                nl: "markeringen",
                fr: "surlignages",
                de: "Markierungen",
                zh: "处高亮",
                ja: "件のハイライト"
            )
            parts.append("\(summary.highlightsCount) \(hlWord)")
        }
        let rel = RelativeDateTimeFormatter()
        rel.unitsStyle = .short
        rel.locale = Locale(identifier: lang.localeIdentifier)
        parts.append(rel.localizedString(for: summary.modifiedAt, relativeTo: Date()))
        return parts.joined(separator: " · ")
    }
}
