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
    @State private var hasCompletedStartNameStep: Bool = false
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

                // Pure Animated Centerpiece Calligraphy (30fps Smooth GPU Transform — Zero Thermal Overhead!)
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
                            .shadow(color: t.softGold.opacity(isDark ? 0.28 : 0.09), radius: 22, x: 0, y: 4)
                            .padding(.vertical, 6)
                            .accessibilityLabel("Al-Qur'an al-Karim")
                    }
                    .offset(y: showCalligraphy ? floatY : 16)
                    .scaleEffect(showCalligraphy ? (isLaunching ? 1.04 : breathScale) : 0.91)
                    .blur(radius: showCalligraphy ? (isLaunching ? 4 : 0) : 14)
                    .opacity(showCalligraphy ? (isLaunching ? 0 : 1) : 0)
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
                // Never auto-focus keyboard on appear!
                hasCompletedStartNameStep = isAutomatedMockup || store.hasCompletedStartNamePrompt || !existingName.isEmpty
            }
            runEntranceChoreography()
        }
        .onChange(of: store.userDisplayName) { _, updated in
            let cleaned = updated.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cleaned.isEmpty && !hasCompletedStartNameStep {
                withAnimation(.interpolatingSpring(mass: 0.48, stiffness: 255, damping: 14.2)) {
                    hasCompletedStartNameStep = true
                }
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

    private func completeStartNameOnboarding() {
        let cleaned = startNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        isStartNameFocused = false
        quranDismissKeyboard()
        if !cleaned.isEmpty {
            store.userDisplayName = cleaned
        }
        store.hasCompletedStartNamePrompt = true
        QuranHaptics.success()

        // Elastic kenyal pre-squeeze followed by single-body Liquid Glass morph into Slide to Read!
        withAnimation(.interpolatingSpring(mass: 0.36, stiffness: 360, damping: 13.0)) {
            nameMorphBounceScale = 1.045
        }
        withAnimation(.interpolatingSpring(mass: 0.48, stiffness: 250, damping: 13.8)) {
            hasCompletedStartNameStep = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            withAnimation(.interpolatingSpring(mass: 0.46, stiffness: 245, damping: 14.5)) {
                nameMorphBounceScale = 1.0
            }
        }
    }

    private func bottomControlsSection(tokens t: QuranThemeTokens, isDark: Bool, lang: AppLanguage) -> some View {
        let trimmedDraft = startNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasTypedName = !trimmedDraft.isEmpty

        return VStack(spacing: 14) {
            ZStack {
                if hasCompletedStartNameStep {
                    // Full Liquid Glass Track + Tactile Progressive Haptic Liquid Glass Droplet Arrow Thumb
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
                        isThemeSliderExpanded = false
                        triggerBismillahLaunch()
                    }
                    .transition(.identity)
                } else {
                    // First-Install Native Liquid Glass Name Input Pillbar (Zero Auto-Keyboard; Kenyal Morphs Into Slider on Checkmark!)
                    HStack(spacing: 10) {
                        Image(systemName: "person")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(isStartNameFocused || hasTypedName ? t.primaryInk.opacity(0.88) : t.secondaryInk.opacity(0.76))
                            .padding(.leading, 14)

                        TextField(
                            L.m(
                                lang,
                                en: "Your name",
                                id: "Nama panggilanmu",
                                nl: "Jouw naam",
                                fr: "Votre prénom",
                                de: "Dein Name",
                                zh: "你的称呼",
                                ja: "お名前"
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
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Button {
                            completeStartNameOnboarding()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(
                                        hasTypedName
                                            ? (isDark ? Color.white.opacity(0.96) : Color.white)
                                            : (isDark ? Color.white.opacity(0.84) : Color.white.opacity(0.92))
                                    )
                                    .overlay(
                                        Circle()
                                            .fill(
                                                RadialGradient(
                                                    colors: [
                                                        Color.white.opacity(0.65),
                                                        Color.white.opacity(0.0)
                                                    ],
                                                    center: UnitPoint(x: 0.30, y: 0.24),
                                                    startRadius: 1,
                                                    endRadius: 24
                                                )
                                            )
                                    )
                                    .overlay(
                                        Circle()
                                            .strokeBorder(
                                                LinearGradient(
                                                    colors: [
                                                        Color.white.opacity(0.95),
                                                        Color.black.opacity(0.08)
                                                    ],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                ),
                                                lineWidth: 0.8
                                            )
                                    )
                                    .shadow(color: Color.black.opacity(isDark ? 0.26 : 0.14), radius: 8, x: 0, y: 3)

                                Image(systemName: "checkmark")
                                    .font(.system(size: 15.5, weight: .bold))
                                    .foregroundStyle(
                                        hasTypedName
                                            ? (isDark ? Color(white: 0.10) : t.primaryInk)
                                            : (isDark ? Color(white: 0.18).opacity(0.75) : t.primaryInk.opacity(0.65))
                                    )
                                    .scaleEffect(hasTypedName ? 1.04 : 0.94)
                                    .animation(QuranLiquidSpring.jellyPress, value: hasTypedName)
                            }
                            .frame(width: 48, height: 48)
                            .matchedGeometryEffect(id: "startBottomLiquidKnob", in: startBottomPillNamespace)
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, 4)
                        .accessibilityLabel(L.continueButton(lang))
                    }
                    .frame(maxWidth: 296)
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
                    .transition(.identity)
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

// MARK: - 16-Node Perceptual Metal MeshGradient + Architectural Light Refraction & Fine Archival Micro-Grain Backdrop

private struct QuranStartSanctuaryMeshBackdrop: View {
    let edition: QuranAppTheme
    let tokens: QuranThemeTokens
    let isDark: Bool
    var isPaused: Bool = false

    @Environment(\.scenePhase) private var scenePhase

    struct ThemeMeshMatrix {
        let colors: [Color] // 16 nodes (4x4)
        let causticPrimary: Color
        let causticSecondary: Color
        let beamAngleDegrees: Double
        let beamOriginX: CGFloat
    }

    /// Pre-rendered 128x128 physical Gaussian film/parchment micro-grain tile (0.0% per-frame CPU, eliminates all 8-bit OLED gradient banding).
    static let archivalGrainTile: UIImage = {
        let dim = 128
        let total = dim * dim
        var pixels = [UInt8](repeating: 0, count: total * 4)
        var state: UInt64 = 0x9E37_79B9_7F4A_7C15
        func nextUnit() -> Double {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            z = z ^ (z >> 31)
            return Double(z & 0xFFFF_FFFF) / Double(UInt32.max)
        }
        for i in 0..<total {
            let u1 = max(1e-6, nextUnit())
            let u2 = nextUnit()
            let gauss = sqrt(-2.0 * log(u1)) * cos(2.0 * .pi * u2)
            let centered = min(255.0, max(0.0, 128.0 + gauss * 38.0))
            let lum = UInt8(centered)
            let base = i * 4
            pixels[base] = lum
            pixels[base + 1] = lum
            pixels[base + 2] = lum
            pixels[base + 3] = 255
        }
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cgImg = CGImage(
                  width: dim,
                  height: dim,
                  bitsPerComponent: 8,
                  bitsPerPixel: 32,
                  bytesPerRow: dim * 4,
                  space: colorSpace,
                  bitmapInfo: bitmapInfo,
                  provider: provider,
                  decode: nil,
                  shouldInterpolate: false,
                  intent: .defaultIntent
              ) else {
            return UIImage()
        }
        return UIImage(cgImage: cgImg, scale: 2.0, orientation: .up)
    }()

    static func matrix(for edition: QuranAppTheme, isDark: Bool) -> ThemeMeshMatrix {
        func c(_ r: Double, _ g: Double, _ b: Double) -> Color {
            Color(red: r, green: g, blue: b)
        }
        switch edition {
        case .ivory:
            return isDark
                ? ThemeMeshMatrix(
                    colors: [
                        c(0.12, 0.15, 0.25), c(0.16, 0.20, 0.34), c(0.22, 0.26, 0.40), c(0.14, 0.18, 0.29),
                        c(0.15, 0.18, 0.29), c(0.25, 0.29, 0.44), c(0.32, 0.31, 0.42), c(0.18, 0.22, 0.34),
                        c(0.17, 0.19, 0.28), c(0.30, 0.27, 0.33), c(0.38, 0.32, 0.28), c(0.21, 0.21, 0.28),
                        c(0.13, 0.14, 0.21), c(0.22, 0.20, 0.25), c(0.26, 0.23, 0.23), c(0.14, 0.15, 0.22)
                    ],
                    causticPrimary: c(0.94, 0.84, 0.64),
                    causticSecondary: c(0.52, 0.66, 0.94),
                    beamAngleDegrees: -24,
                    beamOriginX: 0.74
                )
                : ThemeMeshMatrix(
                    colors: [
                        c(0.97, 0.96, 0.93), c(0.95, 0.94, 0.90), c(0.93, 0.93, 0.91), c(0.96, 0.95, 0.92),
                        c(0.96, 0.94, 0.90), c(0.99, 0.97, 0.93), c(0.92, 0.93, 0.92), c(0.95, 0.94, 0.90),
                        c(0.94, 0.91, 0.85), c(0.97, 0.93, 0.86), c(0.95, 0.90, 0.82), c(0.93, 0.90, 0.85),
                        c(0.91, 0.88, 0.82), c(0.94, 0.89, 0.81), c(0.92, 0.87, 0.79), c(0.90, 0.87, 0.81)
                    ],
                    causticPrimary: c(1.00, 0.96, 0.86),
                    causticSecondary: c(0.84, 0.76, 0.60),
                    beamAngleDegrees: -22,
                    beamOriginX: 0.72
                )

        case .linen:
            return isDark
                ? ThemeMeshMatrix(
                    colors: [
                        c(0.18, 0.13, 0.12), c(0.26, 0.18, 0.15), c(0.23, 0.16, 0.14), c(0.17, 0.12, 0.11),
                        c(0.23, 0.16, 0.13), c(0.39, 0.25, 0.18), c(0.33, 0.21, 0.17), c(0.21, 0.15, 0.13),
                        c(0.21, 0.15, 0.12), c(0.37, 0.24, 0.18), c(0.45, 0.29, 0.20), c(0.23, 0.16, 0.14),
                        c(0.16, 0.11, 0.10), c(0.25, 0.17, 0.14), c(0.29, 0.20, 0.15), c(0.16, 0.12, 0.11)
                    ],
                    causticPrimary: c(0.98, 0.72, 0.48),
                    causticSecondary: c(0.84, 0.52, 0.38),
                    beamAngleDegrees: 21,
                    beamOriginX: 0.28
                )
                : ThemeMeshMatrix(
                    colors: [
                        c(0.96, 0.93, 0.89), c(0.94, 0.89, 0.84), c(0.96, 0.92, 0.88), c(0.95, 0.91, 0.87),
                        c(0.94, 0.88, 0.82), c(0.98, 0.94, 0.89), c(0.93, 0.87, 0.81), c(0.95, 0.90, 0.85),
                        c(0.92, 0.85, 0.78), c(0.95, 0.88, 0.80), c(0.96, 0.90, 0.83), c(0.91, 0.84, 0.77),
                        c(0.89, 0.81, 0.73), c(0.92, 0.84, 0.76), c(0.90, 0.82, 0.74), c(0.88, 0.80, 0.73)
                    ],
                    causticPrimary: c(1.00, 0.94, 0.86),
                    causticSecondary: c(0.86, 0.64, 0.48),
                    beamAngleDegrees: 20,
                    beamOriginX: 0.28
                )

        case .ink:
            return isDark
                ? ThemeMeshMatrix(
                    colors: [
                        c(0.11, 0.13, 0.18), c(0.16, 0.19, 0.26), c(0.20, 0.23, 0.31), c(0.13, 0.15, 0.21),
                        c(0.14, 0.17, 0.23), c(0.24, 0.28, 0.37), c(0.28, 0.31, 0.40), c(0.16, 0.19, 0.26),
                        c(0.14, 0.16, 0.22), c(0.22, 0.25, 0.33), c(0.29, 0.29, 0.35), c(0.16, 0.18, 0.24),
                        c(0.10, 0.12, 0.17), c(0.17, 0.19, 0.25), c(0.20, 0.21, 0.27), c(0.11, 0.13, 0.18)
                    ],
                    causticPrimary: c(0.90, 0.93, 0.99),
                    causticSecondary: c(0.66, 0.74, 0.90),
                    beamAngleDegrees: -18,
                    beamOriginX: 0.66
                )
                : ThemeMeshMatrix(
                    colors: [
                        c(0.96, 0.96, 0.97), c(0.93, 0.94, 0.95), c(0.95, 0.95, 0.96), c(0.96, 0.96, 0.97),
                        c(0.94, 0.94, 0.95), c(0.98, 0.98, 0.99), c(0.91, 0.92, 0.93), c(0.95, 0.95, 0.96),
                        c(0.92, 0.92, 0.93), c(0.95, 0.95, 0.96), c(0.93, 0.93, 0.94), c(0.90, 0.91, 0.92),
                        c(0.88, 0.89, 0.90), c(0.91, 0.91, 0.92), c(0.89, 0.90, 0.91), c(0.87, 0.88, 0.89)
                    ],
                    causticPrimary: c(1.00, 1.00, 1.00),
                    causticSecondary: c(0.76, 0.78, 0.82),
                    beamAngleDegrees: -18,
                    beamOriginX: 0.66
                )

        case .madinah:
            return isDark
                ? ThemeMeshMatrix(
                    colors: [
                        c(0.09, 0.19, 0.15), c(0.13, 0.27, 0.22), c(0.19, 0.33, 0.26), c(0.11, 0.21, 0.17),
                        c(0.12, 0.25, 0.20), c(0.19, 0.39, 0.30), c(0.30, 0.39, 0.27), c(0.15, 0.27, 0.21),
                        c(0.13, 0.24, 0.19), c(0.28, 0.37, 0.26), c(0.42, 0.37, 0.22), c(0.17, 0.27, 0.20),
                        c(0.09, 0.18, 0.14), c(0.18, 0.27, 0.20), c(0.25, 0.27, 0.18), c(0.10, 0.19, 0.15)
                    ],
                    causticPrimary: c(0.96, 0.82, 0.46),
                    causticSecondary: c(0.32, 0.82, 0.60),
                    beamAngleDegrees: -25,
                    beamOriginX: 0.74
                )
                : ThemeMeshMatrix(
                    colors: [
                        c(0.92, 0.94, 0.90), c(0.87, 0.92, 0.87), c(0.93, 0.93, 0.86), c(0.94, 0.93, 0.88),
                        c(0.88, 0.93, 0.88), c(0.96, 0.97, 0.92), c(0.95, 0.91, 0.80), c(0.91, 0.92, 0.86),
                        c(0.84, 0.90, 0.84), c(0.94, 0.92, 0.82), c(0.96, 0.88, 0.72), c(0.88, 0.90, 0.83),
                        c(0.79, 0.87, 0.80), c(0.89, 0.88, 0.77), c(0.92, 0.84, 0.68), c(0.82, 0.86, 0.78)
                    ],
                    causticPrimary: c(0.99, 0.94, 0.78),
                    causticSecondary: c(0.36, 0.68, 0.52),
                    beamAngleDegrees: -24,
                    beamOriginX: 0.74
                )

        case .mist:
            return isDark
                ? ThemeMeshMatrix(
                    colors: [
                        c(0.09, 0.17, 0.30), c(0.14, 0.26, 0.43), c(0.19, 0.34, 0.52), c(0.11, 0.20, 0.35),
                        c(0.12, 0.24, 0.40), c(0.21, 0.40, 0.60), c(0.27, 0.46, 0.66), c(0.16, 0.28, 0.45),
                        c(0.14, 0.26, 0.42), c(0.25, 0.44, 0.63), c(0.35, 0.51, 0.68), c(0.18, 0.31, 0.48),
                        c(0.10, 0.18, 0.32), c(0.18, 0.31, 0.48), c(0.23, 0.36, 0.52), c(0.11, 0.20, 0.34)
                    ],
                    causticPrimary: c(0.66, 0.88, 1.00),
                    causticSecondary: c(0.42, 0.82, 0.92),
                    beamAngleDegrees: -20,
                    beamOriginX: 0.66
                )
                : ThemeMeshMatrix(
                    colors: [
                        c(0.85, 0.91, 0.97), c(0.80, 0.88, 0.96), c(0.88, 0.93, 0.98), c(0.86, 0.92, 0.97),
                        c(0.82, 0.89, 0.96), c(0.94, 0.97, 0.99), c(0.86, 0.92, 0.97), c(0.89, 0.93, 0.97),
                        c(0.78, 0.87, 0.95), c(0.89, 0.93, 0.96), c(0.95, 0.93, 0.88), c(0.84, 0.90, 0.95),
                        c(0.73, 0.83, 0.92), c(0.83, 0.89, 0.94), c(0.90, 0.90, 0.87), c(0.77, 0.85, 0.92)
                    ],
                    causticPrimary: c(1.00, 0.99, 0.95),
                    causticSecondary: c(0.48, 0.72, 0.90),
                    beamAngleDegrees: -20,
                    beamOriginX: 0.66
                )

        case .sage:
            return isDark
                ? ThemeMeshMatrix(
                    colors: [
                        c(0.10, 0.19, 0.16), c(0.15, 0.28, 0.23), c(0.20, 0.34, 0.28), c(0.12, 0.22, 0.18),
                        c(0.14, 0.26, 0.21), c(0.23, 0.41, 0.33), c(0.28, 0.44, 0.35), c(0.16, 0.28, 0.23),
                        c(0.14, 0.25, 0.21), c(0.26, 0.41, 0.33), c(0.34, 0.44, 0.33), c(0.18, 0.29, 0.23),
                        c(0.10, 0.18, 0.15), c(0.18, 0.28, 0.23), c(0.21, 0.31, 0.25), c(0.11, 0.19, 0.16)
                    ],
                    causticPrimary: c(0.66, 0.92, 0.76),
                    causticSecondary: c(0.90, 0.86, 0.60),
                    beamAngleDegrees: -22,
                    beamOriginX: 0.70
                )
                : ThemeMeshMatrix(
                    colors: [
                        c(0.86, 0.92, 0.88), c(0.82, 0.89, 0.84), c(0.89, 0.93, 0.89), c(0.87, 0.92, 0.88),
                        c(0.83, 0.90, 0.85), c(0.94, 0.97, 0.93), c(0.88, 0.93, 0.87), c(0.86, 0.91, 0.87),
                        c(0.79, 0.87, 0.82), c(0.89, 0.93, 0.86), c(0.94, 0.92, 0.83), c(0.83, 0.89, 0.84),
                        c(0.74, 0.83, 0.77), c(0.83, 0.88, 0.82), c(0.88, 0.88, 0.80), c(0.77, 0.84, 0.79)
                    ],
                    causticPrimary: c(0.98, 0.98, 0.90),
                    causticSecondary: c(0.46, 0.68, 0.54),
                    beamAngleDegrees: -22,
                    beamOriginX: 0.70
                )

        case .dusk:
            return isDark
                ? ThemeMeshMatrix(
                    colors: [
                        c(0.14, 0.12, 0.27), c(0.21, 0.18, 0.39), c(0.27, 0.21, 0.45), c(0.16, 0.14, 0.30),
                        c(0.18, 0.16, 0.34), c(0.33, 0.25, 0.53), c(0.41, 0.28, 0.49), c(0.21, 0.18, 0.36),
                        c(0.20, 0.17, 0.33), c(0.38, 0.27, 0.46), c(0.51, 0.33, 0.43), c(0.24, 0.19, 0.34),
                        c(0.14, 0.12, 0.24), c(0.24, 0.18, 0.33), c(0.30, 0.21, 0.33), c(0.15, 0.13, 0.26)
                    ],
                    causticPrimary: c(0.96, 0.68, 0.74),
                    causticSecondary: c(0.68, 0.60, 0.98),
                    beamAngleDegrees: -26,
                    beamOriginX: 0.72
                )
                : ThemeMeshMatrix(
                    colors: [
                        c(0.88, 0.86, 0.95), c(0.84, 0.82, 0.93), c(0.91, 0.87, 0.94), c(0.89, 0.87, 0.95),
                        c(0.85, 0.83, 0.93), c(0.95, 0.92, 0.97), c(0.94, 0.86, 0.90), c(0.89, 0.86, 0.93),
                        c(0.82, 0.80, 0.90), c(0.92, 0.85, 0.89), c(0.97, 0.84, 0.78), c(0.87, 0.82, 0.89),
                        c(0.77, 0.75, 0.86), c(0.87, 0.80, 0.85), c(0.93, 0.80, 0.75), c(0.81, 0.77, 0.86)
                    ],
                    causticPrimary: c(0.99, 0.88, 0.80),
                    causticSecondary: c(0.62, 0.52, 0.82),
                    beamAngleDegrees: -25,
                    beamOriginX: 0.72
                )

        case .dune:
            return isDark
                ? ThemeMeshMatrix(
                    colors: [
                        c(0.18, 0.13, 0.13), c(0.28, 0.19, 0.16), c(0.34, 0.23, 0.17), c(0.20, 0.14, 0.13),
                        c(0.24, 0.17, 0.14), c(0.43, 0.28, 0.18), c(0.51, 0.33, 0.20), c(0.27, 0.19, 0.15),
                        c(0.23, 0.16, 0.13), c(0.41, 0.27, 0.18), c(0.55, 0.35, 0.20), c(0.28, 0.19, 0.15),
                        c(0.16, 0.12, 0.11), c(0.27, 0.18, 0.14), c(0.33, 0.22, 0.15), c(0.17, 0.12, 0.11)
                    ],
                    causticPrimary: c(1.00, 0.74, 0.40),
                    causticSecondary: c(0.90, 0.52, 0.34),
                    beamAngleDegrees: -27,
                    beamOriginX: 0.76
                )
                : ThemeMeshMatrix(
                    colors: [
                        c(0.95, 0.91, 0.84), c(0.93, 0.87, 0.77), c(0.96, 0.90, 0.80), c(0.95, 0.90, 0.83),
                        c(0.93, 0.86, 0.76), c(0.98, 0.94, 0.86), c(0.97, 0.86, 0.69), c(0.94, 0.87, 0.77),
                        c(0.90, 0.81, 0.68), c(0.96, 0.86, 0.70), c(0.98, 0.82, 0.58), c(0.92, 0.82, 0.68),
                        c(0.85, 0.74, 0.60), c(0.92, 0.79, 0.62), c(0.94, 0.76, 0.53), c(0.87, 0.75, 0.60)
                    ],
                    causticPrimary: c(1.00, 0.92, 0.74),
                    causticSecondary: c(0.86, 0.58, 0.32),
                    beamAngleDegrees: -26,
                    beamOriginX: 0.76
                )

        case .jumuah:
            return isDark
                ? ThemeMeshMatrix(
                    colors: [
                        c(0.09, 0.20, 0.17), c(0.14, 0.29, 0.24), c(0.20, 0.35, 0.27), c(0.11, 0.22, 0.19),
                        c(0.13, 0.27, 0.22), c(0.21, 0.42, 0.33), c(0.32, 0.42, 0.29), c(0.16, 0.28, 0.23),
                        c(0.13, 0.25, 0.20), c(0.29, 0.39, 0.28), c(0.44, 0.40, 0.23), c(0.18, 0.28, 0.22),
                        c(0.09, 0.18, 0.15), c(0.19, 0.28, 0.22), c(0.26, 0.28, 0.19), c(0.10, 0.19, 0.16)
                    ],
                    causticPrimary: c(0.98, 0.84, 0.46),
                    causticSecondary: c(0.32, 0.86, 0.66),
                    beamAngleDegrees: -24,
                    beamOriginX: 0.75
                )
                : ThemeMeshMatrix(
                    colors: [
                        c(0.89, 0.94, 0.90), c(0.84, 0.92, 0.87), c(0.93, 0.94, 0.88), c(0.91, 0.94, 0.90),
                        c(0.85, 0.92, 0.87), c(0.96, 0.98, 0.93), c(0.96, 0.92, 0.78), c(0.90, 0.93, 0.87),
                        c(0.81, 0.89, 0.84), c(0.93, 0.92, 0.81), c(0.98, 0.88, 0.67), c(0.87, 0.90, 0.83),
                        c(0.76, 0.86, 0.80), c(0.88, 0.88, 0.76), c(0.93, 0.84, 0.64), c(0.80, 0.86, 0.79)
                    ],
                    causticPrimary: c(1.00, 0.94, 0.74),
                    causticSecondary: c(0.28, 0.68, 0.52),
                    beamAngleDegrees: -24,
                    beamOriginX: 0.75
                )

        case .ramadan:
            return isDark
                ? ThemeMeshMatrix(
                    colors: [
                        c(0.09, 0.14, 0.28), c(0.14, 0.21, 0.40), c(0.19, 0.26, 0.46), c(0.11, 0.16, 0.31),
                        c(0.12, 0.19, 0.36), c(0.21, 0.31, 0.53), c(0.32, 0.32, 0.47), c(0.16, 0.22, 0.38),
                        c(0.14, 0.20, 0.35), c(0.28, 0.30, 0.43), c(0.45, 0.36, 0.26), c(0.19, 0.23, 0.36),
                        c(0.09, 0.14, 0.26), c(0.19, 0.21, 0.33), c(0.27, 0.24, 0.25), c(0.11, 0.15, 0.27)
                    ],
                    causticPrimary: c(0.98, 0.82, 0.44),
                    causticSecondary: c(0.46, 0.70, 0.98),
                    beamAngleDegrees: -25,
                    beamOriginX: 0.76
                )
                : ThemeMeshMatrix(
                    colors: [
                        c(0.93, 0.91, 0.87), c(0.89, 0.89, 0.88), c(0.95, 0.91, 0.83), c(0.94, 0.91, 0.86),
                        c(0.89, 0.88, 0.87), c(0.97, 0.95, 0.90), c(0.97, 0.89, 0.74), c(0.93, 0.90, 0.84),
                        c(0.86, 0.85, 0.84), c(0.95, 0.89, 0.77), c(0.97, 0.84, 0.61), c(0.90, 0.86, 0.78),
                        c(0.81, 0.80, 0.80), c(0.90, 0.84, 0.72), c(0.93, 0.79, 0.56), c(0.85, 0.81, 0.74)
                    ],
                    causticPrimary: c(1.00, 0.91, 0.70),
                    causticSecondary: c(0.46, 0.56, 0.78),
                    beamAngleDegrees: -25,
                    beamOriginX: 0.76
                )

        case .eid:
            return isDark
                ? ThemeMeshMatrix(
                    colors: [
                        c(0.09, 0.20, 0.22), c(0.14, 0.29, 0.30), c(0.20, 0.35, 0.33), c(0.11, 0.22, 0.24),
                        c(0.13, 0.27, 0.27), c(0.21, 0.42, 0.39), c(0.33, 0.42, 0.32), c(0.16, 0.29, 0.29),
                        c(0.13, 0.25, 0.25), c(0.29, 0.41, 0.34), c(0.44, 0.40, 0.27), c(0.18, 0.29, 0.27),
                        c(0.09, 0.18, 0.19), c(0.19, 0.28, 0.26), c(0.26, 0.28, 0.22), c(0.10, 0.19, 0.20)
                    ],
                    causticPrimary: c(1.00, 0.86, 0.54),
                    causticSecondary: c(0.38, 0.90, 0.80),
                    beamAngleDegrees: -22,
                    beamOriginX: 0.66
                )
                : ThemeMeshMatrix(
                    colors: [
                        c(0.93, 0.95, 0.92), c(0.88, 0.93, 0.90), c(0.95, 0.94, 0.88), c(0.94, 0.94, 0.91),
                        c(0.89, 0.93, 0.90), c(0.98, 0.98, 0.94), c(0.97, 0.92, 0.80), c(0.93, 0.93, 0.88),
                        c(0.85, 0.91, 0.88), c(0.95, 0.93, 0.83), c(0.98, 0.88, 0.70), c(0.90, 0.91, 0.85),
                        c(0.80, 0.88, 0.85), c(0.90, 0.89, 0.79), c(0.94, 0.84, 0.67), c(0.84, 0.87, 0.82)
                    ],
                    causticPrimary: c(1.00, 0.95, 0.78),
                    causticSecondary: c(0.36, 0.74, 0.66),
                    beamAngleDegrees: -22,
                    beamOriginX: 0.66
                )
        }
    }

    var body: some View {
        let m = Self.matrix(for: edition, isDark: isDark)

        ZStack {
            // 1. Living 16-Node Bicubic Perceptual Metal MeshGradient (Silky Lissajous Interior Light Drift)
            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: isPaused || scenePhase != .active)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let d1x = Float(sin(t * 0.34) * 0.055)
                let d1y = Float(cos(t * 0.27) * 0.045)
                let d2x = Float(cos(t * 0.31 + 1.1) * 0.055)
                let d2y = Float(sin(t * 0.25 + 0.7) * 0.045)
                let d3x = Float(sin(t * 0.29 + 2.2) * 0.052)
                let d3y = Float(cos(t * 0.33 + 1.6) * 0.042)
                let d4x = Float(cos(t * 0.26 + 2.9) * 0.052)
                let d4y = Float(sin(t * 0.30 + 2.4) * 0.042)

                MeshGradient(
                    width: 4,
                    height: 4,
                    points: [
                        SIMD2<Float>(0.00, 0.00), SIMD2<Float>(0.33, 0.00), SIMD2<Float>(0.67, 0.00), SIMD2<Float>(1.00, 0.00),
                        SIMD2<Float>(0.00, 0.33), SIMD2<Float>(0.33 + d1x, 0.32 + d1y), SIMD2<Float>(0.67 + d2x, 0.33 + d2y), SIMD2<Float>(1.00, 0.33),
                        SIMD2<Float>(0.00, 0.67), SIMD2<Float>(0.33 + d3x, 0.67 + d3y), SIMD2<Float>(0.67 + d4x, 0.66 + d4y), SIMD2<Float>(1.00, 0.67),
                        SIMD2<Float>(0.00, 1.00), SIMD2<Float>(0.33, 1.00), SIMD2<Float>(0.67, 1.00), SIMD2<Float>(1.00, 1.00)
                    ],
                    colors: m.colors,
                    smoothsColors: true,
                    colorSpace: .perceptual
                )
            }

            // 2. Soft Architectural Sanctuary Light Refraction & Center Luminance Cradle (Zero Vector Shapes!)
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let diag = hypot(w, h)

                ZStack {
                    // Anamorphic Sanctuary Light Shaft (Diffused Indirect Window Light — Luminous in Both Light & Dark Mode)
                    Ellipse()
                        .fill(
                            RadialGradient(
                                colors: [
                                    m.causticPrimary.opacity(isDark ? 0.30 : 0.24),
                                    m.causticSecondary.opacity(isDark ? 0.16 : 0.10),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 8,
                                endRadius: diag * 0.56
                            )
                        )
                        .frame(width: diag * 1.02, height: w * 0.78)
                        .rotationEffect(.degrees(m.beamAngleDegrees))
                        .position(x: w * m.beamOriginX, y: h * 0.22)
                        .blendMode(isDark ? .plusLighter : .normal)

                    // Luminous Optical Cradle Behind Centerpiece Thuluth Calligraphy
                    RadialGradient(
                        colors: [
                            m.causticPrimary.opacity(isDark ? 0.22 : 0.18),
                            m.causticSecondary.opacity(isDark ? 0.10 : 0.0),
                            Color.clear
                        ],
                        center: UnitPoint(x: 0.5, y: 0.47),
                        startRadius: 6,
                        endRadius: max(w * 0.76, 260)
                    )
                    .blendMode(isDark ? .plusLighter : .normal)

                    // Soft Horizon Uplight (Dark Mode) / Subtle Lower Depth (Light Mode) Behind Liquid Glass Pillbar
                    if isDark {
                        RadialGradient(
                            colors: [
                                m.causticSecondary.opacity(0.18),
                                m.causticPrimary.opacity(0.09),
                                Color.clear
                            ],
                            center: UnitPoint(x: 0.5, y: 0.92),
                            startRadius: 8,
                            endRadius: max(w * 0.82, 280)
                        )
                        .blendMode(.plusLighter)
                    } else {
                        LinearGradient(
                            colors: [
                                Color.clear,
                                tokens.canvas.opacity(0.14)
                            ],
                            startPoint: UnitPoint(x: 0.5, y: 0.74),
                            endPoint: UnitPoint(x: 0.5, y: 1.0)
                        )
                    }
                }
            }

            // 3. Physical Archival Film / Parchment Micro-Grain (Zero OLED Banding, Tactile Depth)
            Image(uiImage: Self.archivalGrainTile)
                .resizable(resizingMode: .tile)
                .blendMode(.overlay)
                .opacity(isDark ? 0.032 : 0.022)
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
