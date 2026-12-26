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
                        if isShowingPostNameWelcomeStep {
                            QuranOpticalGlassWelcomeStage(
                                firstName: submittedFirstName.isEmpty ? "Friend" : submittedFirstName,
                                language: lang,
                                tokens: t,
                                isDark: isDark
                            )
                            .scaleEffect(isLaunching ? 1.03 : 1.0)
                            .blur(radius: isLaunching ? 4 : 0)
                            .opacity(isLaunching ? 0 : 1)
                            .transition(
                                .asymmetric(
                                    insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.94)).combined(with: .offset(y: 12)),
                                    removal: .opacity.combined(with: .scale(scale: 1.02))
                                )
                            )
                        } else if isShowingPostSlideNameStep {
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
                    if isShowingPostNameWelcomeStep {
                        // Step 3 (After Name Entry): Native Liquid Glass Slide Pillbar to Enter (No Login Buttons!)
                        QuranLiquidSlideControl(
                            title: L.m(
                                lang,
                                en: "Slide to begin",
                                id: "Geser untuk mulai",
                                nl: "Veeg om te beginnen",
                                fr: "Glisser pour commencer",
                                de: "Zum Starten schieben",
                                zh: "滑动开启",
                                ja: "スライドしてはじめる"
                            ),
                            labelColor: t.secondaryInk.opacity(isDark ? 0.92 : 0.88),
                            shimmerColor: isDark ? Color.white.opacity(0.95) : t.primaryInk.opacity(0.78),
                            knobFill: isDark ? Color.white.opacity(0.96) : Color.white,
                            knobIconColor: isDark ? Color(white: 0.10) : t.primaryInk,
                            progressFill: t.primaryInk.opacity(isDark ? 0.13 : 0.06),
                            morphNamespace: startBottomPillNamespace,
                            trackMorphID: "startBottomLiquidTrack",
                            knobMorphID: "startBottomLiquidKnob"
                        ) {
                            triggerBismillahLaunch()
                        }
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    } else if !isShowingPostSlideNameStep {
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

// MARK: - Post-Name Interactive Optical Glass Lens Welcome Stage (Iridescent Pearls + Draggable Chromatic Lens Orb)

private struct OpticalPearlBubble: Identifiable {
    let id: Int
    let xFrac: CGFloat
    let baseY: CGFloat
    let diameter: CGFloat
    let speed: Double
    let phase: Double
    let primary: Color
    let secondary: Color
}

private struct QuranOpticalGlassWelcomeStage: View {
    let firstName: String
    let language: AppLanguage
    let tokens: QuranThemeTokens
    let isDark: Bool

    @State private var lensOffset: CGSize = .zero
    @State private var isDraggingLens: Bool = false
    @State private var appeared: Bool = false

    private var headline: String {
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

    private var subtitle: String {
        L.m(
            language,
            en: "Your quiet space for reading,\nreflection, and daily prayer.",
            id: "Ruang tenangmu untuk membaca,\nmerenung, dan menjaga ibadah.",
            nl: "Jouw rustige plek om te lezen,\nte reflecteren en te bidden.",
            fr: "Votre espace calme pour lire,\nméditer et prier chaque jour.",
            de: "Dein ruhiger Raum zum Lesen,\nNachdenken und täglichen Gebet.",
            zh: "属于你的宁静空间，\n阅读、省思与每日礼拜。",
            ja: "読書・内省・日々の礼拝のための\n静かな空間です。"
        )
    }

    private var pearls: [OpticalPearlBubble] {
        [
            .init(id: 0, xFrac: 0.14, baseY: 36, diameter: 42, speed: 0.55, phase: 0.2, primary: tokens.accent, secondary: Color(red: 0.56, green: 0.78, blue: 1.0)),
            .init(id: 1, xFrac: 0.30, baseY: 16, diameter: 28, speed: 0.72, phase: 1.1, primary: Color(red: 0.96, green: 0.70, blue: 0.56), secondary: tokens.accent),
            .init(id: 2, xFrac: 0.44, baseY: 66, diameter: 54, speed: 0.42, phase: 2.3, primary: Color(red: 0.68, green: 0.84, blue: 0.98), secondary: Color(red: 0.88, green: 0.74, blue: 0.96)),
            .init(id: 3, xFrac: 0.59, baseY: 22, diameter: 34, speed: 0.64, phase: 3.1, primary: tokens.softGold, secondary: Color(red: 0.98, green: 0.74, blue: 0.62)),
            .init(id: 4, xFrac: 0.74, baseY: 52, diameter: 48, speed: 0.48, phase: 0.9, primary: Color(red: 0.50, green: 0.82, blue: 0.78), secondary: tokens.accent),
            .init(id: 5, xFrac: 0.86, baseY: 24, diameter: 32, speed: 0.68, phase: 4.0, primary: Color(red: 0.86, green: 0.72, blue: 0.98), secondary: Color(red: 0.62, green: 0.84, blue: 1.0)),
            .init(id: 6, xFrac: 0.38, baseY: 112, diameter: 22, speed: 0.82, phase: 1.7, primary: tokens.softGold, secondary: tokens.accent),
            .init(id: 7, xFrac: 0.66, baseY: 104, diameter: 26, speed: 0.76, phase: 2.8, primary: Color(red: 0.96, green: 0.68, blue: 0.76), secondary: Color(red: 0.72, green: 0.84, blue: 1.0)),
            .init(id: 8, xFrac: 0.50, baseY: 138, diameter: 18, speed: 0.90, phase: 0.4, primary: tokens.accent, secondary: tokens.softGold)
        ]
    }

    var body: some View {
        GeometryReader { geo in
            let w = max(240, geo.size.width)
            let h = max(320, geo.size.height)
            let baseOrbSize: CGFloat = isDraggingLens ? 92 : 70
            let orbRestCenter = CGPoint(x: w * 0.5, y: h * 0.41)
            let orbCenter = CGPoint(x: orbRestCenter.x + lensOffset.width, y: orbRestCenter.y + lensOffset.height)

            ZStack {
                // 1. Floating Translucent Iridescent Glass Pearls near Top (Ambient 60/120fps Drift)
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    ZStack {
                        ForEach(pearls) { p in
                            let dx = CGFloat(sin(t * p.speed + p.phase)) * 10
                            let dy = CGFloat(cos(t * p.speed * 0.82 + p.phase)) * 8
                            let scale = appeared ? 1.0 : 0.25

                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [
                                            Color.white.opacity(isDark ? 0.55 : 0.82),
                                            p.primary.opacity(isDark ? 0.44 : 0.34),
                                            p.secondary.opacity(isDark ? 0.28 : 0.20)
                                        ],
                                        center: UnitPoint(x: 0.32, y: 0.28),
                                        startRadius: 2,
                                        endRadius: p.diameter * 0.58
                                    )
                                )
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            LinearGradient(
                                                colors: [
                                                    Color.white.opacity(isDark ? 0.52 : 0.82),
                                                    p.secondary.opacity(0.32),
                                                    Color.clear
                                                ],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 0.9
                                        )
                                )
                                .shadow(color: p.primary.opacity(isDark ? 0.24 : 0.14), radius: 8, y: 4)
                                .frame(width: p.diameter, height: p.diameter)
                                .scaleEffect(scale)
                                .opacity(appeared ? 0.88 : 0.0)
                                .position(x: w * p.xFrac + dx, y: p.baseY + dy)
                        }
                    }
                    .allowsHitTesting(false)
                }

                // 2. Crisp Minimalist Centered Welcome Typography
                welcomeTypographyBlock(scale: 1.0)
                    .position(x: w * 0.5, y: h * 0.58)

                // 3. Draggable Chromatic Optical Glass Lens Sphere (Magnifies text underneath!)
                ZStack {
                    // Magnified refracted copy masked inside the glass lens
                    welcomeTypographyBlock(scale: 1.24)
                        .position(x: w * 0.5, y: h * 0.58)
                        .mask {
                            Circle()
                                .frame(width: baseOrbSize, height: baseOrbSize)
                                .position(x: orbCenter.x, y: orbCenter.y)
                        }
                        .allowsHitTesting(false)

                    // Physical optical glass orb shell + chromatic dispersion rim + specular highlight
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.white.opacity(isDark ? 0.22 : 0.42),
                                    Color.white.opacity(isDark ? 0.05 : 0.10),
                                    tokens.accent.opacity(isDark ? 0.10 : 0.06)
                                ],
                                center: UnitPoint(x: 0.34, y: 0.28),
                                startRadius: 4,
                                endRadius: baseOrbSize * 0.56
                            )
                        )
                        .overlay(
                            Circle()
                                .strokeBorder(
                                    AngularGradient(
                                        colors: [
                                            Color.white.opacity(isDark ? 0.72 : 0.90),
                                            Color(red: 1.0, green: 0.72, blue: 0.44).opacity(0.65),
                                            Color(red: 0.52, green: 0.82, blue: 1.0).opacity(0.65),
                                            Color(red: 0.88, green: 0.62, blue: 0.96).opacity(0.55),
                                            Color.white.opacity(isDark ? 0.72 : 0.90)
                                        ],
                                        center: .center
                                    ),
                                    lineWidth: isDraggingLens ? 2.4 : 1.5
                                )
                        )
                        .overlay(alignment: .topLeading) {
                            Ellipse()
                                .fill(Color.white.opacity(isDark ? 0.58 : 0.85))
                                .frame(width: baseOrbSize * 0.34, height: baseOrbSize * 0.18)
                                .rotationEffect(.degrees(-28))
                                .offset(x: baseOrbSize * 0.20, y: baseOrbSize * 0.14)
                        }
                        .shadow(color: tokens.accent.opacity(isDark ? 0.28 : 0.16), radius: isDraggingLens ? 20 : 12, y: 8)
                        .frame(width: baseOrbSize, height: baseOrbSize)
                        .position(x: orbCenter.x, y: orbCenter.y)
                        .animation(.interpolatingSpring(mass: 0.42, stiffness: 280, damping: 18), value: isDraggingLens)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    if !isDraggingLens {
                                        isDraggingLens = true
                                        QuranHaptics.light()
                                    }
                                    var tx = Transaction()
                                    tx.disablesAnimations = true
                                    withTransaction(tx) {
                                        let maxX = w * 0.36
                                        let maxY = h * 0.28
                                        let nx = max(-maxX, min(maxX, value.translation.width))
                                        let ny = max(-maxY, min(maxY, value.translation.height))
                                        lensOffset = CGSize(width: nx, height: ny)
                                    }
                                }
                                .onEnded { _ in
                                    QuranHaptics.soft()
                                    withAnimation(.interpolatingSpring(mass: 0.56, stiffness: 220, damping: 16)) {
                                        isDraggingLens = false
                                        lensOffset = .zero
                                    }
                                }
                        )
                }
            }
            .frame(width: w, height: h)
        }
        .onAppear {
            withAnimation(.interpolatingSpring(mass: 0.65, stiffness: 190, damping: 18).delay(0.08)) {
                appeared = true
            }
        }
    }

    private func welcomeTypographyBlock(scale: CGFloat) -> some View {
        VStack(spacing: 10) {
            Text(headline)
                .font(.system(size: 31, weight: .semibold))
                .tracking(-0.7)
                .foregroundStyle(tokens.primaryInk)
                .multilineTextAlignment(.center)

            Text(subtitle)
                .font(.system(size: 16.5, weight: .regular))
                .tracking(-0.15)
                .foregroundStyle(tokens.secondaryInk.opacity(isDark ? 0.88 : 0.78))
                .lineSpacing(3.5)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 26)
        .scaleEffect(scale)
    }
}
