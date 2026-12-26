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
    @State private var floatCalligraphy: Bool = false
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
    @State private var isShowingPostNameWelcomeStep: Bool = false
    @State private var submittedFirstName: String = ""
    @State private var didSeedStartNameState: Bool = false
    @State private var nameMorphBounceScale: CGFloat = 1.0
    @State private var emptyNameShakeX: CGFloat = 0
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

            if !isShowingPostNameWelcomeStep {
                VStack(spacing: 0) {
                    // Symmetrical Minimal Top Bar: [ Top-Left Liquid Glass Theme Orb <-> Morphing Slider Pillbar ] · Spacer · [ 7-Language Picker Orb ]
                    topUtilityBar(tokens: t, isDark: isDark, lang: lang)
                        .padding(.top, 10)
                        .opacity(showTopBar && !isLaunching ? 1 : 0)
                        .offset(y: showTopBar ? 0 : -8)

                    // Pure 120fps Zero-CPU Stage: Animated Gliding Crest Logo + Distinct Special-Day Masterpiece <-> Post-Slide Arabic Salutation
                    GeometryReader { stageGeo in
                        let stageH = max(300, stageGeo.size.height)
                        let isCompactStage = stageH < 470
                        let isSpecial = isSpecialOccasionTheme
                        let logoScale: CGFloat = isSpecial ? (isCompactStage ? 0.43 : 0.49) : 1.0
                        let logoYOffset: CGFloat = isSpecial ? -min(188, max(116, stageH * 0.31)) : 0
                        let centerpieceScale: CGFloat = isCompactStage ? 0.80 : 1.0
                        let centerpieceYOffset: CGFloat = isCompactStage ? 26 : 36

                        ZStack {
                            if isShowingPostSlideNameStep {
                                VStack(spacing: 12) {
                                    Text("السَّلَامُ عَلَيْكُمْ")
                                        .font(store.arabicFontChoice.swiftUIFont(size: 38))
                                        .foregroundStyle(calligraphyForegroundGradient(tokens: t, isDark: isDark))
                                        .environment(\.layoutDirection, .rightToLeft)
                                        .multilineTextAlignment(.center)
                                        .accessibilityLabel("Assalamu’alaikum")

                                    Text(
                                        L.m(
                                            lang,
                                            en: "What is your name?",
                                            id: "Siapa nama panggilanmu?",
                                            nl: "Hoe heet je?",
                                            fr: "Quel est votre prénom ?",
                                            de: "Wie heißt du?",
                                            zh: "请问怎么称呼你？",
                                            ja: "お名前を教えてください"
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
                                ZStack {
                                    if isSpecial {
                                        QuranSpecialStartCenterpieceView(
                                            edition: store.selectedTheme,
                                            isDark: isDark,
                                            activeEidHoliday: activeEidHolidayOccasion
                                        )
                                        .scaleEffect(centerpieceScale)
                                        .offset(y: centerpieceYOffset + (floatCalligraphy ? -2.2 : 2.2))
                                        .id("special-centerpiece-\(store.selectedTheme.rawValue)")
                                        .transition(
                                            .asymmetric(
                                                insertion: AnyTransition(.blurReplace)
                                                    .combined(with: .scale(scale: 0.90))
                                                    .combined(with: .opacity),
                                                removal: AnyTransition(.blurReplace)
                                                    .combined(with: .scale(scale: 0.93))
                                                    .combined(with: .opacity)
                                            )
                                        )
                                    }

                                    // Persistent Unobstructed Master Logo: Glides & Shrinks Smoothly to Upper Crest on Special Themes!
                                    Image("ThuluthCalligraphyMark")
                                        .renderingMode(.template)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(height: 176)
                                        .foregroundStyle(calligraphyForegroundGradient(tokens: t, isDark: isDark))
                                        .shadow(color: calligraphyGlowColor(tokens: t, isDark: isDark), radius: 18, x: 0, y: 4)
                                        .padding(.vertical, 6)
                                        .drawingGroup()
                                        .scaleEffect(logoScale)
                                        .offset(y: logoYOffset + (floatCalligraphy ? -2.6 : 2.6))
                                        .accessibilityLabel("Al-Qur'an al-Karim")
                                }
                                .offset(y: showCalligraphy ? 0 : 16)
                                .scaleEffect(showCalligraphy ? (isLaunching ? 1.04 : 1.0) : 0.91)
                                .blur(radius: showCalligraphy ? (isLaunching ? 4 : 0) : 14)
                                .opacity(showCalligraphy ? (isLaunching ? 0 : 1) : 0)
                                .transition(
                                    .asymmetric(
                                        insertion: AnyTransition(.blurReplace),
                                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.94))
                                    )
                                )
                            }
                        }
                        .frame(width: stageGeo.size.width, height: stageGeo.size.height)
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
                        .animation(.spring(response: 0.56, dampingFraction: 0.83), value: store.selectedTheme)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // Pure Minimalist Bottom Controls: Step 1 Slide-to-Read OR Step 2 Mandatory Name Input
                    bottomControlsSection(tokens: t, isDark: isDark, lang: lang)
                        .padding(.bottom, 16)
                        .opacity(showBottomControls && !isLaunching ? 1 : 0)
                        .offset(y: showBottomControls ? 0 : 16)
                }
                .padding(.horizontal, 26)
                .allowsHitTesting(!isLaunching)
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else {
                // Full-Bleed Edge-to-Edge Native Liquid Glass Dome & 3D Chromatic Optical Sphere Entry (Zero Horizontal Slider!)
                QuranNativeLiquidGlassWelcomeOverlay(
                    firstName: submittedFirstName.isEmpty ? "Friend" : submittedFirstName,
                    edition: store.selectedTheme,
                    language: lang,
                    tokens: t,
                    isDark: isDark,
                    isLaunching: isLaunching,
                    onSwipeUpEnter: {
                        triggerBismillahLaunch()
                    }
                )
                .ignoresSafeArea()
                .allowsHitTesting(!isLaunching)
                .transition(.opacity)
            }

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
                                        withAnimation(.spring(response: 0.54, dampingFraction: 0.83)) {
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

    private var isSpecialOccasionTheme: Bool {
        store.selectedTheme == .ramadan || store.selectedTheme == .jumuah || store.selectedTheme == .eid
    }

    private var activeEidHolidayOccasion: IslamicSpecialOccasion? {
        guard let current = store.currentSpecialOccasion() else { return nil }
        switch current {
        case .eidAlFitr, .eidAlAdha, .dayOfArafah, .islamicNewYear, .dayOfAshura, .mawlidNabi, .israMiraj:
            return current
        case .jumuah, .ramadan, .laylatulQadr, .nuzululQuran:
            return nil
        }
    }

    private func calligraphyForegroundGradient(tokens t: QuranThemeTokens, isDark: Bool) -> LinearGradient {
        QuranSpecialTazhibPalette.crestCalligraphyGradient(for: store.selectedTheme, tokens: t, isDark: isDark)
    }

    private func calligraphyGlowColor(tokens t: QuranThemeTokens, isDark: Bool) -> Color {
        QuranSpecialTazhibPalette.crestCalligraphyGlow(for: store.selectedTheme, tokens: t, isDark: isDark)
    }

    private func handleSlideUnlocked() {
        isThemeSliderExpanded = false
        if shouldAskNameAfterSlide {
            RefractedMarbleAtlas.prewarmAsync()
            // Kenyal Liquid Glass morph from completed Slide-to-Read into Mandatory Centered Name Input Pillbar!
            withAnimation(.interpolatingSpring(mass: 0.36, stiffness: 340, damping: 12.6)) {
                nameMorphBounceScale = 1.045
            }
            withAnimation(.interpolatingSpring(mass: 0.44, stiffness: 255, damping: 13.4)) {
                isShowingPostSlideNameStep = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(.interpolatingSpring(mass: 0.44, stiffness: 245, damping: 14.0)) {
                    nameMorphBounceScale = 1.0
                }
            }
        } else {
            triggerBismillahLaunch()
        }
    }

    private func rejectEmptyMandatoryStartName() {
        QuranHaptics.error()
        let shakeSteps: [(Double, CGFloat)] = [
            (0.00, -10),
            (0.05,   9),
            (0.10,  -6),
            (0.15,   4),
            (0.20,  -2),
            (0.25,   0)
        ]
        for s in shakeSteps {
            DispatchQueue.main.asyncAfter(deadline: .now() + s.0) {
                withAnimation(.easeInOut(duration: 0.05)) {
                    emptyNameShakeX = s.1
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            isStartNameFocused = true
        }
    }

    private func submitMandatoryStartNameFromKeyboard() {
        let cleaned = startNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            rejectEmptyMandatoryStartName()
            return
        }
        isStartNameFocused = false
        quranDismissKeyboard()
        store.userDisplayName = cleaned
        store.hasCompletedStartNamePrompt = true
        shouldAskNameAfterSlide = false
        submittedFirstName = cleaned.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? cleaned
        QuranHaptics.success()
        withAnimation(.interpolatingSpring(mass: 0.50, stiffness: 250, damping: 20)) {
            isShowingPostSlideNameStep = false
            isShowingPostNameWelcomeStep = true
        }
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
        let namePlaceholder = L.m(
            lang,
            en: "Your name",
            id: "Nama panggilanmu",
            nl: "Jouw naam",
            fr: "Votre prénom",
            de: "Dein Name",
            zh: "你的称呼",
            ja: "お名前"
        )

        return VStack(spacing: 14) {
            startBottomGlassContainer {
                ZStack {
                    if !isShowingPostSlideNameStep {
                        // Step 1 (Always First!): 120fps Extra-Kenyal Native Liquid Glass Slide-to-Read Control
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
                        // Step 2 (First-Install Post-Slide): Pure Centered Mandatory Name Input Liquid Glass Pillbar (Submit Directly From Keyboard!)
                        ZStack {
                            if startNameDraft.isEmpty {
                                Text(namePlaceholder)
                                    .font(.system(size: 15.5, weight: .medium))
                                    .foregroundStyle(t.secondaryInk.opacity(isDark ? 0.74 : 0.64))
                                    .lineLimit(1)
                                    .allowsHitTesting(false)
                            }

                            TextField("", text: $startNameDraft)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .tint(t.accent)
                                .multilineTextAlignment(.center)
                                .focused($isStartNameFocused)
                                .submitLabel(.done)
                                .autocorrectionDisabled()
                                .onSubmit {
                                    submitMandatoryStartNameFromKeyboard()
                                }
                                .padding(.horizontal, 22)
                                .frame(maxWidth: .infinity)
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
                        .offset(x: emptyNameShakeX)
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
        withAnimation(.easeInOut(duration: 3.6).repeatForever(autoreverses: true)) {
            floatCalligraphy = true
        }
    }
}

// MARK: - 120fps Zero-CPU Static Metal Perceptual Silk Backdrop (Zero Circles/Ellipses, Zero Grain/Pattern, Distinct Ramadan & Jumu'ah Atmospheres!)

struct QuranStartSanctuaryMeshBackdrop: View {
    let edition: QuranAppTheme
    let tokens: QuranThemeTokens
    let isDark: Bool
    var isPaused: Bool = false
    var specificOccasion: IslamicSpecialOccasion? = nil

    /// Distinct 3x3 perceptual Oklab Metal MeshGradient silk palettes for each of the 11 Islamic special days in both Dark & Light Mode!
    static func occasionSilkColors(for occasion: IslamicSpecialOccasion, isDark: Bool) -> [Color] {
        func c(_ r: Double, _ g: Double, _ b: Double) -> Color {
            Color(red: r, green: g, blue: b)
        }
        switch occasion {
        case .ramadan:
            return silkColors(for: .ramadan, isDark: isDark)
        case .jumuah:
            return silkColors(for: .jumuah, isDark: isDark)
        case .eidAlFitr:
            return silkColors(for: .eid, isDark: isDark)
        case .laylatulQadr:
            // Celestial Deep Qadr Amethyst-Obsidian (Dark) / Crisp Iris-Alabaster Dawn Silk (Light)
            return isDark
                ? [
                    c(0.035, 0.024, 0.098), c(0.067, 0.047, 0.176), c(0.106, 0.071, 0.247),
                    c(0.055, 0.039, 0.149), c(0.125, 0.086, 0.286), c(0.098, 0.067, 0.224),
                    c(0.031, 0.024, 0.090), c(0.082, 0.059, 0.196), c(0.051, 0.035, 0.129)
                ]
                : [
                    c(0.929, 0.914, 0.980), c(0.953, 0.941, 0.992), c(0.969, 0.933, 0.965),
                    c(0.922, 0.906, 0.976), c(0.980, 0.969, 0.996), c(0.965, 0.922, 0.910),
                    c(0.875, 0.855, 0.953), c(0.925, 0.886, 0.929), c(0.890, 0.867, 0.949)
                ]
        case .nuzululQuran:
            // Royal Mamluk Lapis-Teal & Gold Leaf (Dark) / Illuminated Parchment-Vellum & Lapis Wash (Light)
            return isDark
                ? [
                    c(0.016, 0.059, 0.118), c(0.031, 0.110, 0.196), c(0.047, 0.157, 0.259),
                    c(0.027, 0.094, 0.173), c(0.059, 0.184, 0.298), c(0.051, 0.149, 0.235),
                    c(0.016, 0.051, 0.106), c(0.039, 0.122, 0.208), c(0.024, 0.078, 0.149)
                ]
                : [
                    c(0.914, 0.945, 0.969), c(0.953, 0.957, 0.933), c(0.969, 0.933, 0.859),
                    c(0.922, 0.949, 0.965), c(0.988, 0.976, 0.933), c(0.965, 0.918, 0.820),
                    c(0.863, 0.914, 0.945), c(0.937, 0.898, 0.808), c(0.886, 0.910, 0.914)
                ]
        case .dayOfArafah:
            // Makkah Afternoon Terracotta-Ochre & Solar Bronze (Dark) / Sunlit Sandstone-Limestone Silk (Light)
            return isDark
                ? [
                    c(0.098, 0.051, 0.027), c(0.169, 0.090, 0.043), c(0.235, 0.129, 0.059),
                    c(0.145, 0.078, 0.039), c(0.275, 0.153, 0.071), c(0.220, 0.122, 0.055),
                    c(0.086, 0.047, 0.024), c(0.180, 0.098, 0.047), c(0.118, 0.063, 0.031)
                ]
                : [
                    c(0.976, 0.929, 0.859), c(0.988, 0.949, 0.890), c(0.984, 0.910, 0.804),
                    c(0.973, 0.922, 0.843), c(0.996, 0.969, 0.922), c(0.980, 0.890, 0.761),
                    c(0.941, 0.863, 0.757), c(0.957, 0.855, 0.714), c(0.933, 0.847, 0.741)
                ]
        case .eidAlAdha:
            // Regal Makkah & Mina Golden-Hour Dawn: Warm Espresso-Bronze & 24k Dawn Gold (Dark) / Sunlit Champagne-Ivory & Apricot-Amber Silk (Light)
            return isDark
                ? [
                    c(0.067, 0.047, 0.035), c(0.122, 0.082, 0.051), c(0.176, 0.118, 0.067),
                    c(0.114, 0.075, 0.047), c(0.247, 0.161, 0.082), c(0.196, 0.129, 0.067),
                    c(0.055, 0.039, 0.027), c(0.145, 0.094, 0.051), c(0.082, 0.055, 0.035)
                ]
                : [
                    c(0.969, 0.941, 0.886), c(0.988, 0.961, 0.914), c(0.984, 0.925, 0.827),
                    c(0.965, 0.929, 0.863), c(0.996, 0.976, 0.937), c(0.984, 0.910, 0.788),
                    c(0.929, 0.875, 0.780), c(0.957, 0.878, 0.745), c(0.922, 0.863, 0.765)
                ]
        case .islamicNewYear:
            // Hijrah Horizon Midnight-Slate & Copper-Gold (Dark) / Crisp Pearl-Mist & Slate-Copper (Light)
            return isDark
                ? [
                    c(0.031, 0.055, 0.098), c(0.059, 0.098, 0.165), c(0.098, 0.133, 0.212),
                    c(0.051, 0.086, 0.145), c(0.122, 0.157, 0.243), c(0.114, 0.129, 0.196),
                    c(0.027, 0.047, 0.086), c(0.078, 0.106, 0.173), c(0.047, 0.075, 0.125)
                ]
                : [
                    c(0.910, 0.933, 0.965), c(0.945, 0.957, 0.980), c(0.965, 0.937, 0.902),
                    c(0.906, 0.929, 0.961), c(0.980, 0.984, 0.992), c(0.961, 0.922, 0.875),
                    c(0.855, 0.890, 0.937), c(0.925, 0.898, 0.859), c(0.871, 0.898, 0.933)
                ]
        case .dayOfAshura:
            // Red-Sea Prussian Teal & Silver-Gold (Dark) / Clear Aegean-Aquamarine Mist & Antique Gold (Light)
            return isDark
                ? [
                    c(0.016, 0.067, 0.094), c(0.031, 0.122, 0.161), c(0.051, 0.173, 0.216),
                    c(0.027, 0.102, 0.137), c(0.059, 0.196, 0.243), c(0.047, 0.153, 0.192),
                    c(0.016, 0.059, 0.082), c(0.039, 0.129, 0.169), c(0.024, 0.086, 0.118)
                ]
                : [
                    c(0.890, 0.949, 0.961), c(0.933, 0.973, 0.980), c(0.961, 0.953, 0.906),
                    c(0.882, 0.945, 0.957), c(0.973, 0.992, 0.992), c(0.957, 0.941, 0.875),
                    c(0.831, 0.914, 0.933), c(0.914, 0.918, 0.855), c(0.851, 0.918, 0.929)
                ]
        case .mawlidNabi:
            // Madinah Quba Olive-Cypress & Damascus Rose-Gold (Dark) / Soft Jasmine-Cream & Olive-Rose (Light)
            return isDark
                ? [
                    c(0.039, 0.075, 0.047), c(0.075, 0.133, 0.086), c(0.122, 0.157, 0.102),
                    c(0.063, 0.114, 0.075), c(0.145, 0.184, 0.118), c(0.149, 0.137, 0.110),
                    c(0.035, 0.067, 0.043), c(0.098, 0.129, 0.086), c(0.055, 0.094, 0.063)
                ]
                : [
                    c(0.937, 0.957, 0.918), c(0.969, 0.976, 0.945), c(0.980, 0.941, 0.914),
                    c(0.929, 0.953, 0.910), c(0.992, 0.988, 0.969), c(0.976, 0.925, 0.890),
                    c(0.886, 0.922, 0.863), c(0.945, 0.906, 0.867), c(0.898, 0.922, 0.875)
                ]
        case .israMiraj:
            // Al-Aqsa Dome of the Rock Cobalt-Turquoise & Celestial Gold (Dark) / Luminous Sky-Porcelain & Iznik Cobalt (Light)
            return isDark
                ? [
                    c(0.016, 0.055, 0.133), c(0.031, 0.106, 0.235), c(0.047, 0.169, 0.314),
                    c(0.027, 0.090, 0.204), c(0.059, 0.196, 0.357), c(0.047, 0.149, 0.282),
                    c(0.016, 0.047, 0.118), c(0.039, 0.122, 0.251), c(0.024, 0.075, 0.176)
                ]
                : [
                    c(0.882, 0.937, 0.984), c(0.925, 0.961, 0.992), c(0.965, 0.949, 0.894),
                    c(0.875, 0.933, 0.980), c(0.973, 0.988, 1.000), c(0.961, 0.933, 0.855),
                    c(0.820, 0.898, 0.965), c(0.914, 0.910, 0.847), c(0.843, 0.906, 0.961)
                ]
        }
    }

    /// 3x3 perceptual Oklab Metal MeshGradient nodes (topL, topC, topR, midL, center, midR, botL, botC, botR) — continuous edge-to-edge silk with zero circular boundaries and 0.0% per-frame CPU!
    static func silkColors(for edition: QuranAppTheme, isDark: Bool) -> [Color] {
        func c(_ r: Double, _ g: Double, _ b: Double) -> Color {
            Color(red: r, green: g, blue: b)
        }
        switch edition {
        case .ivory:
            return isDark
                ? [
                    c(0.10, 0.13, 0.22), c(0.14, 0.18, 0.30), c(0.19, 0.23, 0.36),
                    c(0.13, 0.16, 0.26), c(0.23, 0.25, 0.36), c(0.26, 0.25, 0.33),
                    c(0.11, 0.13, 0.20), c(0.21, 0.20, 0.25), c(0.15, 0.16, 0.22)
                ]
                : [
                    c(0.98, 0.97, 0.94), c(0.96, 0.95, 0.91), c(0.94, 0.94, 0.92),
                    c(0.97, 0.95, 0.90), c(0.99, 0.98, 0.94), c(0.95, 0.93, 0.88),
                    c(0.92, 0.89, 0.83), c(0.95, 0.91, 0.84), c(0.91, 0.88, 0.82)
                ]

        case .linen:
            return isDark
                ? [
                    c(0.15, 0.10, 0.09), c(0.22, 0.15, 0.12), c(0.19, 0.13, 0.11),
                    c(0.20, 0.14, 0.11), c(0.35, 0.23, 0.16), c(0.29, 0.19, 0.14),
                    c(0.14, 0.10, 0.09), c(0.26, 0.17, 0.13), c(0.17, 0.12, 0.10)
                ]
                : [
                    c(0.97, 0.94, 0.90), c(0.95, 0.90, 0.85), c(0.96, 0.92, 0.88),
                    c(0.95, 0.89, 0.83), c(0.99, 0.95, 0.90), c(0.94, 0.88, 0.82),
                    c(0.90, 0.82, 0.75), c(0.93, 0.85, 0.78), c(0.89, 0.81, 0.74)
                ]

        case .ink:
            return isDark
                ? [
                    c(0.09, 0.11, 0.15), c(0.14, 0.16, 0.22), c(0.17, 0.20, 0.27),
                    c(0.12, 0.14, 0.19), c(0.22, 0.25, 0.33), c(0.19, 0.22, 0.29),
                    c(0.09, 0.11, 0.15), c(0.16, 0.18, 0.24), c(0.11, 0.13, 0.18)
                ]
                : [
                    c(0.97, 0.97, 0.98), c(0.94, 0.95, 0.96), c(0.96, 0.96, 0.97),
                    c(0.95, 0.95, 0.96), c(0.99, 0.99, 1.00), c(0.93, 0.94, 0.95),
                    c(0.89, 0.90, 0.92), c(0.92, 0.92, 0.94), c(0.88, 0.89, 0.91)
                ]

        case .madinah:
            return isDark
                ? [
                    c(0.07, 0.16, 0.13), c(0.11, 0.25, 0.20), c(0.17, 0.30, 0.23),
                    c(0.10, 0.22, 0.17), c(0.20, 0.36, 0.27), c(0.33, 0.33, 0.20),
                    c(0.08, 0.17, 0.13), c(0.25, 0.27, 0.17), c(0.13, 0.20, 0.15)
                ]
                : [
                    c(0.93, 0.96, 0.92), c(0.88, 0.94, 0.89), c(0.95, 0.93, 0.85),
                    c(0.88, 0.94, 0.89), c(0.98, 0.97, 0.91), c(0.96, 0.90, 0.77),
                    c(0.81, 0.89, 0.83), c(0.93, 0.87, 0.73), c(0.85, 0.88, 0.80)
                ]

        case .mist:
            return isDark
                ? [
                    c(0.07, 0.14, 0.26), c(0.12, 0.24, 0.40), c(0.17, 0.32, 0.50),
                    c(0.10, 0.21, 0.36), c(0.20, 0.39, 0.58), c(0.26, 0.45, 0.63),
                    c(0.08, 0.16, 0.29), c(0.18, 0.33, 0.49), c(0.12, 0.22, 0.37)
                ]
                : [
                    c(0.87, 0.93, 0.98), c(0.82, 0.90, 0.97), c(0.90, 0.95, 0.99),
                    c(0.83, 0.90, 0.97), c(0.96, 0.98, 1.00), c(0.90, 0.94, 0.97),
                    c(0.75, 0.85, 0.94), c(0.87, 0.91, 0.94), c(0.79, 0.87, 0.94)
                ]

        case .sage:
            return isDark
                ? [
                    c(0.08, 0.16, 0.13), c(0.13, 0.25, 0.20), c(0.18, 0.31, 0.25),
                    c(0.12, 0.23, 0.18), c(0.22, 0.38, 0.30), c(0.27, 0.39, 0.29),
                    c(0.08, 0.16, 0.13), c(0.19, 0.30, 0.24), c(0.12, 0.20, 0.16)
                ]
                : [
                    c(0.88, 0.94, 0.90), c(0.84, 0.91, 0.86), c(0.91, 0.95, 0.91),
                    c(0.84, 0.91, 0.86), c(0.96, 0.98, 0.95), c(0.92, 0.94, 0.88),
                    c(0.77, 0.86, 0.80), c(0.88, 0.90, 0.83), c(0.80, 0.87, 0.82)
                ]

        case .dusk:
            return isDark
                ? [
                    c(0.11, 0.09, 0.23), c(0.18, 0.15, 0.35), c(0.24, 0.19, 0.42),
                    c(0.16, 0.14, 0.31), c(0.32, 0.23, 0.48), c(0.42, 0.27, 0.42),
                    c(0.12, 0.10, 0.22), c(0.31, 0.21, 0.33), c(0.17, 0.13, 0.26)
                ]
                : [
                    c(0.89, 0.87, 0.96), c(0.85, 0.83, 0.94), c(0.93, 0.89, 0.95),
                    c(0.86, 0.84, 0.94), c(0.96, 0.93, 0.97), c(0.97, 0.86, 0.83),
                    c(0.79, 0.77, 0.88), c(0.93, 0.82, 0.78), c(0.83, 0.79, 0.88)
                ]

        case .dune:
            return isDark
                ? [
                    c(0.15, 0.10, 0.10), c(0.25, 0.16, 0.13), c(0.32, 0.21, 0.15),
                    c(0.22, 0.15, 0.12), c(0.42, 0.27, 0.17), c(0.49, 0.31, 0.18),
                    c(0.14, 0.10, 0.09), c(0.34, 0.21, 0.13), c(0.19, 0.13, 0.10)
                ]
                : [
                    c(0.96, 0.92, 0.85), c(0.94, 0.88, 0.78), c(0.97, 0.91, 0.81),
                    c(0.94, 0.87, 0.76), c(0.99, 0.95, 0.87), c(0.98, 0.85, 0.65),
                    c(0.86, 0.76, 0.62), c(0.95, 0.80, 0.58), c(0.88, 0.77, 0.62)
                ]

        case .jumuah:
            // Sacred Masjid an-Nabawi Rawdah Malachite-Emerald + Sunlit Nabawi Marble Celadon-Ivory
            return isDark
                ? [
                    c(0.016, 0.075, 0.055), c(0.035, 0.137, 0.102), c(0.063, 0.200, 0.149),
                    c(0.027, 0.114, 0.086), c(0.059, 0.212, 0.157), c(0.047, 0.169, 0.125),
                    c(0.016, 0.063, 0.047), c(0.039, 0.137, 0.102), c(0.024, 0.090, 0.067)
                ]
                : [
                    c(0.898, 0.953, 0.918), c(0.937, 0.973, 0.945), c(0.965, 0.949, 0.875),
                    c(0.890, 0.949, 0.914), c(0.973, 0.988, 0.969), c(0.961, 0.933, 0.831),
                    c(0.847, 0.922, 0.875), c(0.925, 0.918, 0.824), c(0.867, 0.925, 0.878)
                ]

        case .ramadan:
            // Royal Midnight Indigo-Sapphire + Warm Maghrib Twilight Amber-Cream Vellum
            return isDark
                ? [
                    c(0.020, 0.039, 0.114), c(0.043, 0.086, 0.216), c(0.067, 0.133, 0.310),
                    c(0.035, 0.075, 0.188), c(0.078, 0.161, 0.365), c(0.059, 0.122, 0.282),
                    c(0.020, 0.039, 0.106), c(0.047, 0.098, 0.235), c(0.031, 0.063, 0.157)
                ]
                : [
                    c(0.957, 0.922, 0.843), c(0.973, 0.941, 0.875), c(0.961, 0.906, 0.788),
                    c(0.969, 0.937, 0.867), c(0.992, 0.969, 0.914), c(0.965, 0.894, 0.753),
                    c(0.929, 0.871, 0.757), c(0.945, 0.859, 0.710), c(0.922, 0.851, 0.725)
                ]

        case .eid:
            // Imperial Alhambra / Kiswah Velvet Burgundy-Ruby + Luminous Rose-Pearl Champagne Gold
            return isDark
                ? [
                    c(0.090, 0.024, 0.055), c(0.157, 0.043, 0.094), c(0.216, 0.063, 0.129),
                    c(0.137, 0.039, 0.082), c(0.247, 0.075, 0.149), c(0.196, 0.059, 0.118),
                    c(0.082, 0.020, 0.051), c(0.165, 0.047, 0.098), c(0.110, 0.031, 0.067)
                ]
                : [
                    c(0.980, 0.941, 0.929), c(0.992, 0.965, 0.957), c(0.984, 0.937, 0.898),
                    c(0.976, 0.933, 0.922), c(0.996, 0.980, 0.973), c(0.980, 0.918, 0.867),
                    c(0.945, 0.875, 0.855), c(0.961, 0.882, 0.831), c(0.937, 0.863, 0.839)
                ]
        }
    }

    private var isSpecialEdition: Bool {
        edition == .ramadan || edition == .jumuah || edition == .eid
    }

    var body: some View {
        let meshColors = specificOccasion.map { Self.occasionSilkColors(for: $0, isDark: isDark) }
            ?? Self.silkColors(for: edition, isDark: isDark)

        ZStack {
            MeshGradient(
                width: 3,
                height: 3,
                points: [
                    SIMD2<Float>(0.00, 0.00), SIMD2<Float>(0.50, 0.00), SIMD2<Float>(1.00, 0.00),
                    SIMD2<Float>(0.00, 0.50), SIMD2<Float>(0.54, 0.46), SIMD2<Float>(1.00, 0.50),
                    SIMD2<Float>(0.00, 1.00), SIMD2<Float>(0.52, 1.00), SIMD2<Float>(1.00, 1.00)
                ],
                colors: meshColors,
                smoothsColors: true,
                colorSpace: .perceptual
            )

            if let specificOccasion, QuranOccasionFullScreenNatureBackdrop.usesFullScreenNatureVista(specificOccasion) {
                QuranOccasionFullScreenNatureBackdrop(
                    occasion: specificOccasion,
                    isDark: isDark
                )
            } else if isSpecialEdition || specificOccasion != nil {
                let pal = QuranSpecialTazhibPalette.resolve(for: edition, isDark: isDark)

                RadialGradient(
                    stops: [
                        .init(color: pal.auraGlow.opacity(isDark ? 0.14 : 0.15), location: 0.0),
                        .init(color: pal.auraGlow.opacity(isDark ? 0.045 : 0.05), location: 0.48),
                        .init(color: Color.clear, location: 1.0)
                    ],
                    center: UnitPoint(x: 0.50, y: 0.53),
                    startRadius: 0,
                    endRadius: 340
                )
            }
        }
        .drawingGroup(opaque: true)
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

// MARK: - Full-Bleed Native iOS 26 Liquid Glass Dome + 3D Spherical Chromatic Refraction + Buoyant Marble Physics

private struct BuoyantGlassMarble: Identifiable {
    let id: Int
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    let radius: CGFloat
    let paletteIndex: Int
    let rotationDeg: Double
    var scale: CGFloat
    let spawnDelay: Double
    var elapsed: Double = 0
}

@MainActor
private final class LiquidMarblePhysicsStore: ObservableObject {
    @Published private(set) var marbles: [BuoyantGlassMarble] = []

    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval = 0
    private var nextID: Int = 100
    var viewportSize: CGSize = .zero
    var lensCenter: CGPoint = CGPoint(x: -999, y: -999)
    var lensRadius: CGFloat = 0
    var lensActive: Bool = false

    func startIfNeeded(size: CGSize) {
        viewportSize = size
        if marbles.isEmpty && size.width > 100 {
            seedInitialPlume(size: size)
        }
        guard displayLink == nil else { return }
        let proxy = DisplayLinkTarget { [weak self] link in
            guard let self else {
                link.invalidate()
                return
            }
            self.step(link: link)
        }
        let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkTarget.tick(_:)))
        if #available(iOS 15.0, *) {
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        }
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func stop() {
        displayLink?.invalidate()
        displayLink = nil
        lastTimestamp = 0
    }

    private func seedInitialPlume(size: CGSize) {
        let cx = size.width * 0.5
        let originY = size.height * 0.36
        let radii: [CGFloat] = [
            30, 25, 28, 21, 24, 18, 27, 16, 22, 14,
            19, 13, 23, 15, 11, 20, 12, 17, 10
        ]
        var list: [BuoyantGlassMarble] = []
        list.reserveCapacity(radii.count)
        for (idx, r) in radii.enumerated() {
            let angle = Double(idx) * 2.39996
            let spreadX = CGFloat(cos(angle)) * CGFloat(14 + (idx % 5) * 18)
            let spreadY = CGFloat((idx % 4) * 14)
            list.append(
                BuoyantGlassMarble(
                    id: idx,
                    x: cx + spreadX,
                    y: originY + spreadY,
                    vx: CGFloat(sin(angle * 1.7)) * 68,
                    vy: -CGFloat(120 + (idx % 5) * 34),
                    radius: r,
                    paletteIndex: idx % RefractedMarbleAtlas.paletteCount,
                    rotationDeg: Double((idx * 47) % 360),
                    scale: 0.01,
                    spawnDelay: 0.10 + Double(idx) * 0.032
                )
            )
        }
        marbles = list
    }

    func eruptFountainBurst(from origin: CGPoint, count: Int = 10) {
        guard viewportSize.width > 100 else { return }
        var updated = marbles
        if updated.count > 30 {
            updated.removeFirst(min(count, updated.count - 22))
        }
        let burstRadii: [CGFloat] = [13, 19, 24, 15, 28, 17, 21, 12, 26, 16, 22, 14]
        for i in 0..<count {
            let id = nextID
            nextID += 1
            let r = burstRadii[i % burstRadii.count]
            let spread = CGFloat(i - count / 2) * 11.0 + CGFloat((id * 17) % 13 - 6)
            updated.append(
                BuoyantGlassMarble(
                    id: id,
                    x: min(viewportSize.width - r - 12, max(r + 12, origin.x + spread)),
                    y: origin.y - CGFloat(i * 4),
                    vx: spread * 3.1,
                    vy: -CGFloat(210 + (i % 4) * 55),
                    radius: r,
                    paletteIndex: id % RefractedMarbleAtlas.paletteCount,
                    rotationDeg: Double((id * 61) % 360),
                    scale: 0.15,
                    spawnDelay: Double(i) * 0.018
                )
            )
        }
        marbles = updated
    }

    private func step(link: CADisplayLink) {
        let now = link.timestamp
        if lastTimestamp == 0 {
            lastTimestamp = now
            return
        }
        let dt = CGFloat(min(0.032, max(0.004, now - lastTimestamp)))
        lastTimestamp = now

        let w = viewportSize.width
        let h = viewportSize.height
        guard w > 100, h > 100, !marbles.isEmpty else { return }

        var items = marbles
        let centerX = w * 0.5
        let damping = exp(-3.1 * dt)
        let islandHalfW: CGFloat = 65
        let islandCenterY: CGFloat = 29
        let islandHalfH: CGFloat = 19

        for i in items.indices {
            items[i].elapsed += Double(dt)
            guard items[i].elapsed >= items[i].spawnDelay else { continue }

            if items[i].scale < 1.0 {
                items[i].scale = min(1.0, items[i].scale + dt * 5.2)
            }

            // Upward buoyancy + gentle horizontal plume attraction toward Dynamic Island axis
            let ambientDriftX = CGFloat(sin(now * 1.15 + Double(items[i].id) * 1.3)) * 16.0
            let pullToAxis = (centerX - items[i].x) * 1.25
            items[i].vx += (pullToAxis + ambientDriftX) * dt
            items[i].vy += -225.0 * dt

            // Main Liquid Glass Lens Sphere fluid repulsion when dragged near marbles
            if lensActive && lensRadius > 20 {
                let dx = items[i].x - lensCenter.x
                let dy = items[i].y - lensCenter.y
                let dist = hypot(dx, dy)
                let minDist = items[i].radius + lensRadius + 6
                if dist < minDist && dist > 0.1 {
                    let nx = dx / dist
                    let ny = dy / dist
                    let push = (minDist - dist)
                    items[i].x += nx * push * 0.65
                    items[i].y += ny * push * 0.65
                    items[i].vx += nx * push * 11.0
                    items[i].vy += ny * push * 11.0
                }
            }

            items[i].vx *= damping
            items[i].vy *= damping
            items[i].x += items[i].vx * dt
            items[i].y += items[i].vy * dt
        }

        // 4-pass circle-circle + Dynamic Island + screen bezel relaxation (zero messy overlaps!)
        for _ in 0..<4 {
            for i in 0..<items.count {
                guard items[i].elapsed >= items[i].spawnDelay else { continue }
                let ri = items[i].radius * items[i].scale

                for j in (i + 1)..<items.count {
                    guard items[j].elapsed >= items[j].spawnDelay else { continue }
                    let rj = items[j].radius * items[j].scale
                    let dx = items[j].x - items[i].x
                    let dy = items[j].y - items[i].y
                    let dist = hypot(dx, dy)
                    let minSep = ri + rj + 2.4
                    if dist < minSep {
                        let nx: CGFloat = dist > 0.01 ? (dx / dist) : 0.707
                        let ny: CGFloat = dist > 0.01 ? (dy / dist) : -0.707
                        let overlap = (minSep - dist) * 0.5
                        items[i].x -= nx * overlap
                        items[i].y -= ny * overlap
                        items[j].x += nx * overlap
                        items[j].y += ny * overlap
                    }
                }

                // Dynamic Island capsule collider (lets smaller marbles nestle left & right of Dynamic Island, larger ones beneath!)
                let clampedX = min(centerX + islandHalfW - islandHalfH, max(centerX - islandHalfW + islandHalfH, items[i].x))
                let dxIsl = items[i].x - clampedX
                let dyIsl = items[i].y - islandCenterY
                let distIsl = hypot(dxIsl, dyIsl)
                let minIsl = ri + islandHalfH + 3.5
                if distIsl < minIsl && distIsl > 0.01 {
                    let push = minIsl - distIsl
                    items[i].x += (dxIsl / distIsl) * push
                    items[i].y += (dyIsl / distIsl) * push
                }

                // Physical screen walls & top bezel
                let pad: CGFloat = 8
                if items[i].x < ri + pad {
                    items[i].x = ri + pad
                    items[i].vx = abs(items[i].vx) * 0.35
                } else if items[i].x > w - ri - pad {
                    items[i].x = w - ri - pad
                    items[i].vx = -abs(items[i].vx) * 0.35
                }
                if items[i].y < ri + pad {
                    items[i].y = ri + pad
                    items[i].vy = abs(items[i].vy) * 0.25
                } else if items[i].y > h * 0.74 {
                    items[i].y = h * 0.74
                }
            }
        }

        marbles = items
    }
}

private final class DisplayLinkTarget: NSObject {
    private let callback: (CADisplayLink) -> Void
    init(_ callback: @escaping (CADisplayLink) -> Void) {
        self.callback = callback
    }
    @objc func tick(_ link: CADisplayLink) {
        callback(link)
    }
}

/// Pre-rendered ray-traced 3D blown-glass optical marble textures (cached once off-main-thread, 0% per-frame CPU, zero flat vector look!).
private enum RefractedMarbleAtlas {
    static let paletteCount = 8
    private static let lock = NSLock()
    private static var cachedLight: [UIImage] = []
    private static var cachedDark: [UIImage] = []

    static func prewarmAsync() {
        DispatchQueue.global(qos: .userInitiated).async {
            _ = image(index: 0, isDark: false)
            _ = image(index: 0, isDark: true)
        }
    }

    static func image(index: Int, isDark: Bool) -> UIImage {
        lock.lock()
        if isDark {
            if cachedDark.isEmpty { cachedDark = buildAll(isDark: true) }
            let img = cachedDark[index % cachedDark.count]
            lock.unlock()
            return img
        } else {
            if cachedLight.isEmpty { cachedLight = buildAll(isDark: false) }
            let img = cachedLight[index % cachedLight.count]
            lock.unlock()
            return img
        }
    }

    private static func buildAll(isDark: Bool) -> [UIImage] {
        struct Palette {
            let c0: (Double, Double, Double)
            let c1: (Double, Double, Double)
            let c2: (Double, Double, Double)
            let core: (Double, Double, Double)
        }
        let palettes: [Palette] = [
            // 0: Cobalt Sapphire · Warm Amber · Ivory
            .init(c0: (0.12, 0.34, 0.94), c1: (0.98, 0.58, 0.24), c2: (0.96, 0.88, 0.76), core: (0.09, 0.11, 0.24)),
            // 1: Terracotta Coral · Sunlit Gold · Rose
            .init(c0: (0.95, 0.32, 0.26), c1: (0.99, 0.78, 0.32), c2: (0.96, 0.62, 0.74), core: (0.24, 0.08, 0.12)),
            // 2: Sacred Emerald · Cyan Lagoon · Champagne
            .init(c0: (0.08, 0.62, 0.50), c1: (0.34, 0.82, 0.96), c2: (0.96, 0.88, 0.64), core: (0.05, 0.17, 0.16)),
            // 3: Amethyst Iris · Electric Sky · Peach
            .init(c0: (0.52, 0.30, 0.92), c1: (0.36, 0.76, 0.99), c2: (0.98, 0.68, 0.56), core: (0.14, 0.08, 0.26)),
            // 4: Obsidian Espresso · 24k Gold · Alabaster
            .init(c0: (0.20, 0.16, 0.15), c1: (0.94, 0.74, 0.36), c2: (0.95, 0.92, 0.88), core: (0.08, 0.07, 0.08)),
            // 5: Ruby Pomegranate · Cobalt · Warm Cream
            .init(c0: (0.88, 0.18, 0.36), c1: (0.20, 0.44, 0.96), c2: (0.98, 0.86, 0.74), core: (0.18, 0.06, 0.14)),
            // 6: Turquoise Iznik · Honey Amber · Pearl
            .init(c0: (0.10, 0.58, 0.84), c1: (0.98, 0.70, 0.26), c2: (0.94, 0.95, 0.98), core: (0.06, 0.15, 0.25)),
            // 7: Rose Dawn · Violet Dusk · Mint
            .init(c0: (0.94, 0.48, 0.64), c1: (0.44, 0.36, 0.90), c2: (0.56, 0.90, 0.84), core: (0.16, 0.10, 0.22))
        ]

        let side = 144
        return palettes.enumerated().map { idx, pal in
            var pixels = [UInt8](repeating: 0, count: side * side * 4)
            let half = Double(side) * 0.5
            let rad = half - 1.5
            let phase = Double(idx) * 0.95

            for py in 0..<side {
                for px in 0..<side {
                    let dx = (Double(px) + 0.5 - half) / rad
                    let dy = (Double(py) + 0.5 - half) / rad
                    let r2 = dx * dx + dy * dy
                    if r2 > 1.04 { continue }

                    let r = sqrt(r2)
                    let aa = max(0.0, min(1.0, (1.02 - r) * rad * 0.85))
                    if aa <= 0.001 { continue }

                    let clampedR = min(0.999, r)
                    let nz = sqrt(max(0.001, 1.0 - clampedR * clampedR))

                    let bend = 1.0 / (0.42 + 0.58 * nz)
                    let u = dx * bend
                    let v = dy * bend
                    let waveA = 0.5 + 0.5 * sin(u * 2.5 + v * 1.4 + phase)
                    let waveB = 0.5 + 0.5 * cos(v * 2.7 - u * 1.6 - phase * 0.7)
                    let coreMask = pow(max(0.0, 1.0 - abs(u * 0.75 + v * 0.55)), 2.6) * (1.0 - clampedR * 0.45)

                    var cr = pal.c0.0 * waveA + pal.c1.0 * (1.0 - waveA)
                    var cg = pal.c0.1 * waveA + pal.c1.1 * (1.0 - waveA)
                    var cb = pal.c0.2 * waveA + pal.c1.2 * (1.0 - waveA)

                    cr = cr * (1.0 - waveB * 0.52) + pal.c2.0 * (waveB * 0.52)
                    cg = cg * (1.0 - waveB * 0.52) + pal.c2.1 * (waveB * 0.52)
                    cb = cb * (1.0 - waveB * 0.52) + pal.c2.2 * (waveB * 0.52)

                    let coreBlend = min(0.76, coreMask * 0.78)
                    cr = cr * (1.0 - coreBlend) + pal.core.0 * coreBlend
                    cg = cg * (1.0 - coreBlend) + pal.core.1 * coreBlend
                    cb = cb * (1.0 - coreBlend) + pal.core.2 * coreBlend

                    let fresnelRing = exp(-pow((clampedR - 0.92) / 0.055, 2.0))
                    if isDark {
                        cr += fresnelRing * 0.20
                        cg += fresnelRing * 0.24
                        cb += fresnelRing * 0.32
                    } else {
                        let rimDarken = 1.0 - fresnelRing * 0.44
                        cr *= rimDarken
                        cg *= rimDarken
                        cb *= rimDarken
                    }

                    let specDot = max(0.0, (-dx * 0.52 - dy * 0.64 + nz * 0.56))
                    let primarySpec = pow(specDot, 16.0) * 0.92
                    let bounceDot = max(0.0, (dx * 0.48 + dy * 0.62 + nz * 0.30))
                    let secondarySpec = pow(bounceDot, 10.0) * 0.34 * smoothstepD(0.55, 0.95, clampedR)

                    let spec = min(1.0, primarySpec + secondarySpec)
                    cr = min(1.0, cr + spec * (1.0 - cr * 0.35))
                    cg = min(1.0, cg + spec * (1.0 - cg * 0.35))
                    cb = min(1.0, cb + spec * (1.0 - cb * 0.35))

                    let alpha = aa * (isDark ? 0.92 : 0.94)
                    let offset = (py * side + px) * 4
                    pixels[offset + 0] = UInt8(max(0, min(255, Int(cr * alpha * 255.0))))
                    pixels[offset + 1] = UInt8(max(0, min(255, Int(cg * alpha * 255.0))))
                    pixels[offset + 2] = UInt8(max(0, min(255, Int(cb * alpha * 255.0))))
                    pixels[offset + 3] = UInt8(max(0, min(255, Int(alpha * 255.0))))
                }
            }

            let cs = CGColorSpaceCreateDeviceRGB()
            let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
            if let provider = CGDataProvider(data: Data(pixels) as CFData),
               let cg = CGImage(
                   width: side,
                   height: side,
                   bitsPerComponent: 8,
                   bitsPerPixel: 32,
                   bytesPerRow: side * 4,
                   space: cs,
                   bitmapInfo: CGBitmapInfo(rawValue: bitmapInfo),
                   provider: provider,
                   decode: nil,
                   shouldInterpolate: true,
                   intent: .defaultIntent
               ) {
                return UIImage(cgImage: cg, scale: 3.0, orientation: .up)
            }
            return UIImage()
        }
    }

    private static func smoothstepD(_ e0: Double, _ e1: Double, _ x: Double) -> Double {
        let t = max(0.0, min(1.0, (x - e0) / max(0.0001, e1 - e0)))
        return t * t * (3.0 - 2.0 * t)
    }
}

private struct QuranNativeLiquidGlassWelcomeOverlay: View {
    let firstName: String
    let edition: QuranAppTheme
    let language: AppLanguage
    let tokens: QuranThemeTokens
    let isDark: Bool
    let isLaunching: Bool
    let onSwipeUpEnter: () -> Void

    @StateObject private var marblePhysics = LiquidMarblePhysicsStore()

    @State private var dragOffset: CGSize = .zero
    @State private var isDraggingDome: Bool = false
    @State private var touchEnergy: CGFloat = 0.0
    @State private var didCommitEnter: Bool = false
    @State private var commitCollapseProgress: CGFloat = 0.0
    @State private var domeAppearProgress: CGFloat = 0.0
    @State private var domeBreathPhase: Bool = false
    @State private var lastHapticTier: Int = 0

    private var headlineText: String {
        L.m(
            language,
            en: "Welcome, \(firstName).",
            id: "Selamat datang, \(firstName).",
            nl: "Welkom, \(firstName).",
            fr: "Bienvenue, \(firstName).",
            de: "Willkommen, \(firstName).",
            zh: "欢迎，\(firstName)。",
            ja: "ようこそ、\(firstName)さん。"
        )
    }

    private var subheadlineText: String {
        L.m(
            language,
            en: "Your quiet space for the Qur'an\nis ready.",
            id: "Ruang tenangmu bersama\nAl-Qur'an telah siap.",
            nl: "Jouw rustige plek voor de Koran\nstaat klaar.",
            fr: "Votre espace calme pour le Coran\nest prêt.",
            de: "Dein ruhiger Raum für den Qur'an\nist bereit.",
            zh: "属于你的古兰经宁静空间\n现已就绪。",
            ja: "クルアーンと向き合う静かな空間が\n整いました。"
        )
    }

    private var swipeUpPromptText: String {
        L.m(
            language,
            en: "Swipe up to enter",
            id: "Usap ke atas untuk masuk",
            nl: "Veeg omhoog om binnen te gaan",
            fr: "Balayez vers le haut pour entrer",
            de: "Nach oben wischen zum Öffnen",
            zh: "向上轻扫以进入",
            ja: "上にスワイプして入る"
        )
    }

    @ViewBuilder
    private func liquidGlassClusterContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    var body: some View {
        GeometryReader { geo in
            let w = max(320, geo.size.width)
            let h = max(560, geo.size.height)

            // Resting Giant Hemisphere Dome at Bottom Bezel <-> Lifted 3D Spherical Lens <-> Settled 74pt Crystal Orb!
            let restRadius = w * 0.62
            let restCenterY = h + restRadius * 0.24 + (1.0 - domeAppearProgress) * 140.0 + (domeBreathPhase && !isDraggingDome ? -3.0 : 2.0)
            let settledTargetY = h * 0.34
            let settledRadius: CGFloat = 37.0

            let rawCenterX = w * 0.5 + dragOffset.width * (1.0 - commitCollapseProgress)
            let rawCenterY = restCenterY + dragOffset.height
            let orbCenterX = rawCenterX * (1.0 - commitCollapseProgress) + (w * 0.5) * commitCollapseProgress
            let orbCenterY = rawCenterY * (1.0 - commitCollapseProgress) + settledTargetY * commitCollapseProgress

            let liftSpan = max(160.0, restCenterY - h * 0.45)
            let rawLift = min(1.18, max(0.0, (restCenterY - orbCenterY) / liftSpan))
            let effectiveLift = max(rawLift, commitCollapseProgress)

            // Smooth concentric radius contraction: 244pt giant dome -> 96pt thick magnifying spherical lens -> 37pt crystal jewel orb
            let draggedLensRadius: CGFloat = {
                let t = min(1.0, max(0.0, rawLift))
                let eased = 1.0 - pow(1.0 - t, 1.85)
                return restRadius + (96.0 - restRadius) * eased
            }()
            let orbRadius = max(24.0, draggedLensRadius * (1.0 - commitCollapseProgress) + settledRadius * commitCollapseProgress)
            let orbDiameter = orbRadius * 2.0

            ZStack {
                // 1. Opaque Full-Bleed Scene Layer Passed Through Metal 120fps 3D Spherical Chromatic Refraction Shader
                ZStack {
                    QuranStartSanctuaryMeshBackdrop(
                        edition: edition,
                        tokens: tokens,
                        isDark: isDark,
                        isPaused: isLaunching
                    )

                    // Buoyant 2D Physics Blown-Glass Marbles Clustering Near Dynamic Island & Top Bezel
                    liquidGlassClusterContainer {
                        ZStack {
                            ForEach(marblePhysics.marbles) { m in
                                if m.elapsed >= m.spawnDelay {
                                    let d = max(4, m.radius * 2.0 * m.scale)
                                    Image(uiImage: RefractedMarbleAtlas.image(index: m.paletteIndex, isDark: isDark))
                                        .resizable()
                                        .frame(width: d, height: d)
                                        .rotationEffect(.degrees(m.rotationDeg))
                                        .quranClearGlassOrb()
                                        .shadow(
                                            color: Color.black.opacity(isDark ? 0.28 : 0.08),
                                            radius: m.radius * 0.25,
                                            x: 0,
                                            y: 2
                                        )
                                        .position(x: m.x, y: m.y)
                                }
                            }
                        }
                    }
                    .allowsHitTesting(false)

                    // Centered Minimalist Editorial Welcome Copy (Refracted & Chromatically Dispersed When Glass Sphere Passes Over!)
                    VStack(spacing: 8) {
                        Text(headlineText)
                            .font(.system(size: 27, weight: .medium))
                            .tracking(-0.55)
                            .foregroundStyle(tokens.primaryInk)
                            .multilineTextAlignment(.center)

                        Text(subheadlineText)
                            .font(.system(size: 22, weight: .regular))
                            .tracking(-0.35)
                            .foregroundStyle(tokens.primaryInk.opacity(isDark ? 0.76 : 0.70))
                            .lineSpacing(3.0)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 30)
                    .opacity(Double(domeAppearProgress))
                    .offset(y: didCommitEnter ? 22 : 0)
                    .position(x: w * 0.5, y: h * 0.465)
                }
                .frame(width: w, height: h)
                .clipped()
                .layerEffect(
                    ShaderLibrary.quranLiquidGlassLens(
                        .float2(orbCenterX, orbCenterY),
                        .float(orbRadius),
                        .float(effectiveLift),
                        .float(touchEnergy),
                        .float(isDark ? 1.0 : 0.0)
                    ),
                    maxSampleOffset: CGSize(width: 150, height: 150)
                )

                // 2. Real Native iOS 26 Interactive Clear Liquid Glass Sphere Overlaid 1:1 on the Optical Lens Bounds!
                liquidGlassClusterContainer {
                    Circle()
                        .fill(Color.white.opacity(0.001))
                        .frame(width: orbDiameter, height: orbDiameter)
                        .quranClearGlassOrb(interactive: true)
                        .position(x: orbCenterX, y: orbCenterY)
                }
                .allowsHitTesting(false)

                // 3. Quiet "Swipe up to enter" Caption Sitting Inside the Lower Resting Liquid Glass Dome (Zero Horizontal Slider!)
                Text(swipeUpPromptText)
                    .font(.system(size: 13.5, weight: .medium))
                    .tracking(-0.1)
                    .foregroundStyle(tokens.secondaryInk.opacity(isDark ? 0.72 : 0.56))
                    .opacity(Double(max(0.0, 1.0 - effectiveLift * 4.2) * domeAppearProgress))
                    .position(x: w * 0.5, y: h - 54)
                    .allowsHitTesting(false)
            }
            .frame(width: w, height: h)
            .scaleEffect(isLaunching ? 1.035 : 1.0)
            .blur(radius: isLaunching ? 6 : 0)
            .opacity(isLaunching ? 0 : 1)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard !didCommitEnter, !isLaunching else { return }
                        let distMoved = hypot(value.translation.width, value.translation.height)

                        if !isDraggingDome {
                            if value.startLocation.y < h * 0.34 && distMoved < 10 {
                                return
                            }
                            isDraggingDome = true
                            lastHapticTier = 0
                            QuranHaptics.prepareSlider()
                            QuranHaptics.soft()
                            withAnimation(.easeOut(duration: 0.18)) {
                                touchEnergy = 1.0
                            }
                        }

                        var tx = Transaction()
                        tx.disablesAnimations = true
                        withTransaction(tx) {
                            let clampedX = max(-w * 0.42, min(w * 0.42, value.translation.width * 0.92))
                            let clampedY = max(-(restCenterY - 82), min(90, value.translation.height))
                            dragOffset = CGSize(width: clampedX, height: clampedY)
                        }

                        let liveY = restCenterY + dragOffset.height
                        let liveLift = min(1.0, max(0.0, (restCenterY - liveY) / liftSpan))
                        marblePhysics.lensActive = liveLift > 0.08
                        marblePhysics.lensCenter = CGPoint(x: w * 0.5 + dragOffset.width * 0.92, y: liveY)
                        marblePhysics.lensRadius = max(48, restRadius + (96.0 - restRadius) * (1.0 - pow(1.0 - liveLift, 1.85)))

                        let tier = Int((liveLift * 5.0).rounded(.down))
                        if tier != lastHapticTier && tier > 0 {
                            lastHapticTier = tier
                            QuranHaptics.slideTrackTick(progress: liveLift * 0.85)
                        }
                    }
                    .onEnded { value in
                        guard !didCommitEnter, !isLaunching else { return }
                        let travel = hypot(value.translation.width, value.translation.height)

                        if travel < 8 {
                            isDraggingDome = false
                            marblePhysics.lensActive = false
                            QuranHaptics.light()
                            let spawnOrigin = value.startLocation.y < h * 0.55
                                ? value.startLocation
                                : CGPoint(x: w * 0.5, y: h * 0.68)
                            marblePhysics.eruptFountainBurst(from: spawnOrigin, count: 5)
                            withAnimation(.easeOut(duration: 0.35)) {
                                touchEnergy = 0.0
                            }
                            withAnimation(.interpolatingSpring(mass: 0.52, stiffness: 220, damping: 15)) {
                                dragOffset = .zero
                            }
                            return
                        }

                        isDraggingDome = false
                        let liveY = restCenterY + dragOffset.height
                        let liveLift = (restCenterY - liveY) / liftSpan
                        let vy = value.velocity.height
                        let upwardSwipeCommitted = (liveLift >= 0.64 && vy < 180)
                            || (value.translation.height <= -95 && vy <= -460)

                        if upwardSwipeCommitted {
                            didCommitEnter = true
                            marblePhysics.lensActive = false
                            QuranHaptics.slideUnlockSuccess()
                            withAnimation(.easeOut(duration: 0.26)) {
                                touchEnergy = 0.0
                            }
                            withAnimation(.interpolatingSpring(mass: 0.54, stiffness: 235, damping: 19)) {
                                commitCollapseProgress = 1.0
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                                marblePhysics.eruptFountainBurst(
                                    from: CGPoint(x: w * 0.5, y: settledTargetY - 12),
                                    count: 12
                                )
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.78) {
                                onSwipeUpEnter()
                            }
                        } else {
                            marblePhysics.lensActive = false
                            QuranHaptics.soft()
                            if liveLift > 0.22 {
                                marblePhysics.eruptFountainBurst(
                                    from: CGPoint(x: w * 0.5 + dragOffset.width * 0.5, y: liveY - 36),
                                    count: 4
                                )
                            }
                            withAnimation(.easeOut(duration: 0.34)) {
                                touchEnergy = 0.0
                            }
                            withAnimation(.interpolatingSpring(mass: 0.58, stiffness: 205, damping: 15.5)) {
                                dragOffset = .zero
                            }
                        }
                    }
            )
            .onAppear {
                marblePhysics.startIfNeeded(size: CGSize(width: w, height: h))
                withAnimation(.interpolatingSpring(mass: 0.68, stiffness: 180, damping: 19)) {
                    domeAppearProgress = 1.0
                }
                withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                    domeBreathPhase = true
                }
            }
            .onChange(of: geo.size) { _, newSize in
                marblePhysics.viewportSize = newSize
            }
            .onDisappear {
                marblePhysics.stop()
            }
        }
        .ignoresSafeArea()
    }
}
