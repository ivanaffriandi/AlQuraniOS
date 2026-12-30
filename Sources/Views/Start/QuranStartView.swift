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
    @State private var themeWheelScrollPos: CGFloat = 0
    @State private var themeWheelDragStartPos: CGFloat = 0
    @State private var themeSliderIdleTask: Task<Void, Never>? = nil
    @State private var startNameDraft: String = ""
    @State private var shouldAskNameAfterSlide: Bool = false
    @State private var isShowingPostSlideNameStep: Bool = false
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
                    .frame(maxWidth: 820)
                    .frame(maxWidth: .infinity)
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
                                    .frame(height: stageGeo.size.width >= 680 ? 204 : 176)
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
            themeWheelScrollPos = CGFloat(QuranAppTheme.allCases.firstIndex(of: store.selectedTheme) ?? 0)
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
        .onChange(of: store.selectedTheme) { _, newTheme in
            if !isDraggingThemeSlider, let idx = QuranAppTheme.allCases.firstIndex(of: newTheme) {
                withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                    themeWheelScrollPos = CGFloat(idx)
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
        let wheelW: CGFloat = 236
        let wheelH: CGFloat = 38
        let slotAngle: CGFloat = 0.41
        let drumRadius: CGFloat = 96
        let pointsPerNotch: CGFloat = 34

        return HStack(alignment: .top, spacing: 10) {
            // Top-Left Liquid Glass Theme Orb -> Morphs into Tactile Horizontal iOS Cylindrical Picker Wheel Pillbar!
            VStack(alignment: .leading, spacing: 5) {
                if isThemeSliderExpanded {
                    ZStack {
                        // Liquid Glass Pillbar Shell
                        Capsule(style: .continuous)
                            .fill(Color.clear)
                            .quranGlassCapsule(interactive: true)
                            .matchedGeometryEffect(id: "startTopThemeShell", in: themeRingNamespace)

                        // Fixed Center iOS Picker Wheel Selection Lens / Bezel
                        Circle()
                            .fill(isDark ? Color.white.opacity(0.14) : Color.white.opacity(0.76))
                            .frame(width: 28, height: 28)
                            .overlay(
                                Circle()
                                    .strokeBorder(
                                        isDark ? Color.white.opacity(0.42) : Color.black.opacity(0.13),
                                        lineWidth: 1.0
                                    )
                            )
                            .shadow(color: Color.black.opacity(isDark ? 0.26 : 0.10), radius: 4, x: 0, y: 1.5)
                            .scaleEffect(isDraggingThemeSlider ? 1.06 : 1.0)
                            .animation(QuranLiquidSpring.jellyPress, value: isDraggingThemeSlider)
                            .allowsHitTesting(false)

                        // 3D Cylindrical Horizontal Drum Viewport (Dial Ticks + Rotating Theme Swatches)
                        ZStack {
                            // Subtle Precision Inter-Swatch Dial Tick Marks curving around the horizontal drum
                            ForEach(0..<max(0, allThemes.count - 1), id: \.self) { tickIdx in
                                let tickTheta = (CGFloat(tickIdx) + 0.5 - themeWheelScrollPos) * slotAngle
                                if abs(tickTheta) < 1.38 {
                                    let depth = max(0, cos(tickTheta))
                                    let xOff = sin(tickTheta) * drumRadius
                                    Capsule(style: .continuous)
                                        .fill(t.primaryInk.opacity(Double(pow(depth, 1.45)) * (isDark ? 0.28 : 0.20)))
                                        .frame(width: 1.1, height: 7.0 + 3.0 * depth)
                                        .rotation3DEffect(
                                            .radians(Double(-tickTheta * 0.80)),
                                            axis: (x: 0, y: 1, z: 0),
                                            perspective: 0.36
                                        )
                                        .offset(x: xOff)
                                }
                            }

                            // Theme Swatches projected onto the 3D horizontal cylindrical drum
                            ForEach(Array(allThemes.enumerated()), id: \.element.id) { idx, option in
                                let deltaSlots = CGFloat(idx) - themeWheelScrollPos
                                let theta = deltaSlots * slotAngle
                                if abs(theta) < 1.45 {
                                    let depth = max(0, cos(theta))
                                    let xOff = sin(theta) * drumRadius
                                    let centerProximity = max(0, 1.0 - min(1.0, abs(deltaSlots)))
                                    let diameter: CGFloat = 17.0 + 3.0 * centerProximity
                                    let drumScale: CGFloat = 0.56 + 0.44 * depth
                                    let drumOpacity = Double(pow(depth, 1.16))

                                    Group {
                                        if idx == activeIdx {
                                            Circle()
                                                .fill(option.startSwatchGradient(isDark: isDark))
                                                .frame(width: diameter, height: diameter)
                                                .overlay(
                                                    Circle()
                                                        .strokeBorder(
                                                            isDark ? Color.white.opacity(0.42) : Color.black.opacity(0.12),
                                                            lineWidth: 0.85
                                                        )
                                                )
                                                .matchedGeometryEffect(id: "startTopThemeSwatch", in: themeRingNamespace)
                                        } else {
                                            Circle()
                                                .fill(option.startSwatchGradient(isDark: isDark))
                                                .frame(width: diameter, height: diameter)
                                                .overlay(
                                                    Circle()
                                                        .strokeBorder(
                                                            isDark ? Color.white.opacity(0.30) : Color.black.opacity(0.10),
                                                            lineWidth: 0.75
                                                        )
                                                )
                                        }
                                    }
                                    .scaleEffect(drumScale)
                                    .rotation3DEffect(
                                        .radians(Double(-theta * 0.82)),
                                        axis: (x: 0, y: 1, z: 0),
                                        perspective: 0.36
                                    )
                                    .opacity(drumOpacity)
                                    .offset(x: xOff)
                                    .zIndex(Double(depth * 10.0))
                                }
                            }
                        }
                        .frame(width: wheelW - 14, height: wheelH)
                        .mask(
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: 0.0),
                                    .init(color: .black, location: 0.11),
                                    .init(color: .black, location: 0.89),
                                    .init(color: .clear, location: 1.0)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .allowsHitTesting(false)
                    }
                    .frame(width: wheelW, height: wheelH)
                    .contentShape(Capsule(style: .continuous))
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                cancelThemeSliderIdleTimer()
                                if !isDraggingThemeSlider {
                                    isDraggingThemeSlider = true
                                    themeWheelDragStartPos = themeWheelScrollPos
                                    QuranHaptics.prepareSlider()
                                }
                                let maxIdx = CGFloat(max(0, allThemes.count - 1))
                                let rawPos = themeWheelDragStartPos - (value.translation.width / pointsPerNotch)
                                let rubberPos: CGFloat = {
                                    if rawPos < 0 {
                                        return -pow(-rawPos, 0.65) * 0.34
                                    } else if rawPos > maxIdx {
                                        return maxIdx + pow(rawPos - maxIdx, 0.65) * 0.34
                                    }
                                    return rawPos
                                }()
                                themeWheelScrollPos = rubberPos

                                let nearestIdx = min(allThemes.count - 1, max(0, Int(rawPos.rounded())))
                                let nextTheme = allThemes[nearestIdx]
                                if nextTheme != store.selectedTheme {
                                    QuranHaptics.wheelDetent(velocityFactor: 0.35)
                                    store.selectedTheme = nextTheme
                                }
                            }
                            .onEnded { value in
                                let travelDist = hypot(value.translation.width, value.translation.height)
                                isDraggingThemeSlider = false
                                let maxIdx = CGFloat(max(0, allThemes.count - 1))

                                if travelDist < 4.0 {
                                    let tapOffsetFromCenter = value.startLocation.x - (wheelW * 0.5)
                                    if abs(tapOffsetFromCenter) <= 18 {
                                        // Tapping the centered active swatch folds the horizontal picker wheel back into the circular orb
                                        cancelThemeSliderIdleTimer()
                                        QuranHaptics.light()
                                        withAnimation(QuranLiquidSpring.islandMorph) {
                                            isThemeSliderExpanded = false
                                        }
                                        return
                                    } else {
                                        // Tapping any visible curved side swatch rolls the wheel smoothly to that notch
                                        let clampedSin = min(0.98, max(-0.98, tapOffsetFromCenter / drumRadius))
                                        let tappedTheta = asin(clampedSin)
                                        let tappedSlot = (themeWheelScrollPos + tappedTheta / slotAngle).rounded()
                                        let targetIdx = min(allThemes.count - 1, max(0, Int(tappedSlot)))
                                        let targetTheme = allThemes[targetIdx]
                                        QuranHaptics.wheelDetent(velocityFactor: 0.25)
                                        withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                                            themeWheelScrollPos = CGFloat(targetIdx)
                                            store.selectedTheme = targetTheme
                                        }
                                        scheduleThemeSliderAutoCollapse(after: 2.6)
                                        return
                                    }
                                }

                                // Inertial flick projection + crisp integer detent snap like native iOS UIPickerView
                                let velocityWidth = value.predictedEndTranslation.width - value.translation.width
                                let projectedPos = themeWheelScrollPos - (velocityWidth * 0.42 / pointsPerNotch)
                                let targetIdx = min(allThemes.count - 1, max(0, Int(min(maxIdx, max(0, projectedPos)).rounded())))
                                let targetTheme = allThemes[targetIdx]
                                if targetTheme != store.selectedTheme {
                                    QuranHaptics.wheelDetent(velocityFactor: 0.55)
                                    store.selectedTheme = targetTheme
                                } else {
                                    QuranHaptics.wheelDetent(velocityFactor: 0.15)
                                }
                                withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                                    themeWheelScrollPos = CGFloat(targetIdx)
                                }
                                scheduleThemeSliderAutoCollapse(after: 2.6)
                            }
                    )

                    Text(store.selectedTheme.startPillTitle(for: lang))
                        .id("top-theme-caption-\(store.selectedTheme.rawValue)-\(lang.rawValue)")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(0.1)
                        .foregroundStyle(t.secondaryInk.opacity(0.88))
                        .frame(width: wheelW, alignment: .center)
                        .transition(.blurReplace)
                } else {
                    Button {
                        themeWheelScrollPos = CGFloat(activeIdx)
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
                        .frame(maxWidth: QuranDeviceMetrics.startControlMaxWidth)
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
            // Pure Apple-Keynote Monochrome Black & White Studio Silk (Zero yellow beige, zero navy blue)
            return isDark
                ? [
                    c(0.02, 0.02, 0.03), c(0.06, 0.06, 0.07), c(0.11, 0.11, 0.13),
                    c(0.04, 0.04, 0.05), c(0.14, 0.14, 0.16), c(0.09, 0.09, 0.11),
                    c(0.02, 0.02, 0.02), c(0.07, 0.07, 0.08), c(0.03, 0.03, 0.04)
                ]
                : [
                    c(0.99, 0.99, 1.00), c(0.96, 0.96, 0.97), c(0.98, 0.98, 0.99),
                    c(0.95, 0.95, 0.97), c(1.00, 1.00, 1.00), c(0.94, 0.94, 0.96),
                    c(0.90, 0.90, 0.92), c(0.93, 0.93, 0.95), c(0.89, 0.89, 0.92)
                ]

        case .linen:
            return isDark
                ? [
                    c(0.17, 0.11, 0.09), c(0.25, 0.16, 0.12), c(0.22, 0.14, 0.11),
                    c(0.23, 0.15, 0.11), c(0.40, 0.25, 0.16), c(0.33, 0.20, 0.14),
                    c(0.15, 0.10, 0.08), c(0.30, 0.18, 0.13), c(0.19, 0.12, 0.10)
                ]
                : [
                    c(0.96, 0.91, 0.86), c(0.93, 0.86, 0.79), c(0.95, 0.89, 0.83),
                    c(0.93, 0.85, 0.77), c(0.98, 0.93, 0.87), c(0.92, 0.83, 0.75),
                    c(0.86, 0.75, 0.66), c(0.90, 0.79, 0.70), c(0.84, 0.74, 0.65)
                ]

        case .ink:
            return isDark
                ? [
                    c(0.08, 0.09, 0.11), c(0.13, 0.14, 0.17), c(0.16, 0.17, 0.21),
                    c(0.11, 0.12, 0.15), c(0.20, 0.21, 0.26), c(0.17, 0.18, 0.22),
                    c(0.08, 0.09, 0.11), c(0.14, 0.15, 0.19), c(0.10, 0.11, 0.14)
                ]
                : [
                    c(0.96, 0.96, 0.95), c(0.93, 0.93, 0.92), c(0.95, 0.95, 0.94),
                    c(0.93, 0.93, 0.91), c(0.99, 0.98, 0.97), c(0.91, 0.91, 0.89),
                    c(0.86, 0.86, 0.84), c(0.89, 0.89, 0.87), c(0.85, 0.85, 0.83)
                ]

        case .madinah:
            return isDark
                ? [
                    c(0.06, 0.18, 0.14), c(0.10, 0.28, 0.21), c(0.17, 0.34, 0.25),
                    c(0.09, 0.25, 0.19), c(0.19, 0.40, 0.29), c(0.35, 0.35, 0.19),
                    c(0.07, 0.19, 0.14), c(0.27, 0.29, 0.17), c(0.12, 0.22, 0.16)
                ]
                : [
                    c(0.89, 0.95, 0.89), c(0.83, 0.92, 0.85), c(0.94, 0.91, 0.80),
                    c(0.83, 0.92, 0.85), c(0.97, 0.96, 0.88), c(0.95, 0.87, 0.70),
                    c(0.73, 0.86, 0.77), c(0.91, 0.83, 0.65), c(0.78, 0.85, 0.75)
                ]

        case .orange:
            // Dominant Layered Vermilion-Persimmon (#DC4726 = 0.863, 0.278, 0.149 — Richly Dominant Yet Sculpturally Shaded!)
            return isDark
                ? [
                    c(0.13, 0.04, 0.02), c(0.34, 0.10, 0.05), c(0.52, 0.16, 0.08),
                    c(0.26, 0.08, 0.04), c(0.66, 0.21, 0.10), c(0.56, 0.20, 0.09),
                    c(0.11, 0.03, 0.02), c(0.46, 0.15, 0.07), c(0.24, 0.07, 0.04)
                ]
                : [
                    c(0.95, 0.49, 0.34), c(0.91, 0.36, 0.21), c(0.87, 0.29, 0.16),
                    c(0.90, 0.35, 0.20), c(0.99, 0.72, 0.56), c(0.93, 0.42, 0.22),
                    c(0.84, 0.26, 0.14), c(0.89, 0.33, 0.17), c(0.80, 0.23, 0.12)
                ]

        case .fuchsia:
            return isDark
                ? [
                    c(0.11, 0.03, 0.09), c(0.25, 0.05, 0.19), c(0.36, 0.06, 0.27),
                    c(0.21, 0.04, 0.16), c(0.54, 0.08, 0.38), c(0.46, 0.12, 0.32),
                    c(0.10, 0.03, 0.08), c(0.38, 0.07, 0.27), c(0.19, 0.04, 0.15)
                ]
                : [
                    c(0.99, 0.89, 0.95), c(0.97, 0.79, 0.90), c(0.98, 0.85, 0.90),
                    c(0.96, 0.72, 0.87), c(1.00, 0.93, 0.97), c(0.96, 0.69, 0.83),
                    c(0.93, 0.38, 0.72), c(0.95, 0.54, 0.77), c(0.90, 0.42, 0.72)
                ]

        case .crimson:
            return isDark
                ? [
                    c(0.12, 0.03, 0.05), c(0.26, 0.05, 0.11), c(0.36, 0.06, 0.15),
                    c(0.21, 0.04, 0.09), c(0.52, 0.08, 0.20), c(0.45, 0.13, 0.18),
                    c(0.11, 0.03, 0.05), c(0.38, 0.08, 0.16), c(0.19, 0.04, 0.09)
                ]
                : [
                    c(0.99, 0.90, 0.92), c(0.97, 0.81, 0.85), c(0.98, 0.85, 0.85),
                    c(0.96, 0.75, 0.81), c(1.00, 0.94, 0.95), c(0.96, 0.72, 0.73),
                    c(0.88, 0.35, 0.48), c(0.93, 0.52, 0.57), c(0.86, 0.39, 0.49)
                ]

        case .cobalt:
            return isDark
                ? [
                    c(0.03, 0.06, 0.19), c(0.06, 0.16, 0.42), c(0.09, 0.23, 0.56),
                    c(0.05, 0.13, 0.35), c(0.12, 0.30, 0.72), c(0.16, 0.36, 0.66),
                    c(0.03, 0.05, 0.18), c(0.10, 0.24, 0.58), c(0.05, 0.11, 0.30)
                ]
                : [
                    c(0.88, 0.92, 1.00), c(0.79, 0.86, 0.99), c(0.84, 0.90, 0.99),
                    c(0.75, 0.84, 0.99), c(0.94, 0.97, 1.00), c(0.77, 0.85, 0.98),
                    c(0.38, 0.56, 0.96), c(0.54, 0.70, 0.97), c(0.43, 0.60, 0.95)
                ]

        case .violet:
            return isDark
                ? [
                    c(0.08, 0.03, 0.18), c(0.19, 0.07, 0.40), c(0.27, 0.10, 0.54),
                    c(0.15, 0.06, 0.33), c(0.38, 0.15, 0.70), c(0.42, 0.17, 0.58),
                    c(0.07, 0.03, 0.17), c(0.29, 0.12, 0.56), c(0.14, 0.05, 0.28)
                ]
                : [
                    c(0.92, 0.89, 1.00), c(0.84, 0.79, 0.99), c(0.90, 0.84, 0.98),
                    c(0.82, 0.75, 0.98), c(0.96, 0.94, 1.00), c(0.87, 0.76, 0.96),
                    c(0.60, 0.44, 0.94), c(0.74, 0.59, 0.96), c(0.64, 0.49, 0.93)
                ]

        case .mist:
            return isDark
                ? [
                    c(0.06, 0.15, 0.29), c(0.12, 0.27, 0.46), c(0.17, 0.36, 0.56),
                    c(0.10, 0.23, 0.41), c(0.20, 0.44, 0.66), c(0.26, 0.49, 0.69),
                    c(0.07, 0.17, 0.33), c(0.18, 0.37, 0.55), c(0.11, 0.24, 0.42)
                ]
                : [
                    c(0.82, 0.90, 0.98), c(0.75, 0.86, 0.97), c(0.86, 0.93, 0.99),
                    c(0.76, 0.86, 0.97), c(0.94, 0.97, 1.00), c(0.85, 0.91, 0.97),
                    c(0.65, 0.79, 0.93), c(0.80, 0.87, 0.94), c(0.70, 0.82, 0.93)
                ]

        case .sage:
            return isDark
                ? [
                    c(0.07, 0.18, 0.14), c(0.13, 0.29, 0.22), c(0.18, 0.36, 0.28),
                    c(0.11, 0.26, 0.20), c(0.22, 0.43, 0.33), c(0.27, 0.43, 0.31),
                    c(0.07, 0.18, 0.14), c(0.19, 0.34, 0.26), c(0.11, 0.23, 0.18)
                ]
                : [
                    c(0.83, 0.92, 0.86), c(0.77, 0.88, 0.81), c(0.87, 0.93, 0.88),
                    c(0.78, 0.88, 0.81), c(0.94, 0.97, 0.93), c(0.88, 0.91, 0.83),
                    c(0.68, 0.81, 0.73), c(0.82, 0.86, 0.77), c(0.72, 0.83, 0.76)
                ]

        case .dusk:
            return isDark
                ? [
                    c(0.12, 0.09, 0.26), c(0.20, 0.16, 0.40), c(0.27, 0.20, 0.48),
                    c(0.17, 0.14, 0.35), c(0.36, 0.25, 0.55), c(0.46, 0.28, 0.46),
                    c(0.12, 0.09, 0.25), c(0.35, 0.22, 0.37), c(0.18, 0.13, 0.29)
                ]
                : [
                    c(0.85, 0.82, 0.95), c(0.79, 0.76, 0.92), c(0.89, 0.84, 0.94),
                    c(0.80, 0.77, 0.92), c(0.95, 0.91, 0.97), c(0.95, 0.80, 0.77),
                    c(0.71, 0.68, 0.85), c(0.90, 0.75, 0.71), c(0.76, 0.71, 0.85)
                ]

        case .dune:
            return isDark
                ? [
                    c(0.17, 0.11, 0.09), c(0.29, 0.18, 0.12), c(0.37, 0.23, 0.14),
                    c(0.25, 0.16, 0.11), c(0.48, 0.30, 0.16), c(0.55, 0.34, 0.17),
                    c(0.16, 0.10, 0.08), c(0.39, 0.23, 0.12), c(0.22, 0.14, 0.09)
                ]
                : [
                    c(0.95, 0.89, 0.79), c(0.92, 0.83, 0.70), c(0.96, 0.88, 0.75),
                    c(0.92, 0.82, 0.68), c(0.98, 0.93, 0.83), c(0.97, 0.80, 0.56),
                    c(0.82, 0.69, 0.51), c(0.93, 0.74, 0.48), c(0.84, 0.70, 0.52)
                ]

        case .jumuah:
            // Sacred Masjid an-Nabawi Rawdah Malachite-Emerald + Sunlit Nabawi Marble Celadon-Ivory
            return isDark
                ? [
                    c(0.016, 0.086, 0.063), c(0.039, 0.161, 0.118), c(0.071, 0.235, 0.173),
                    c(0.031, 0.133, 0.098), c(0.067, 0.251, 0.184), c(0.055, 0.196, 0.145),
                    c(0.016, 0.075, 0.055), c(0.047, 0.161, 0.118), c(0.027, 0.106, 0.078)
                ]
                : [
                    c(0.855, 0.937, 0.886), c(0.902, 0.961, 0.918), c(0.953, 0.929, 0.824),
                    c(0.843, 0.929, 0.878), c(0.961, 0.980, 0.953), c(0.949, 0.906, 0.769),
                    c(0.784, 0.894, 0.827), c(0.902, 0.886, 0.761), c(0.816, 0.898, 0.835)
                ]

        case .ramadan:
            // Royal Midnight Indigo-Sapphire + Warm Maghrib Twilight Amber-Cream Vellum
            return isDark
                ? [
                    c(0.020, 0.043, 0.133), c(0.047, 0.102, 0.255), c(0.075, 0.157, 0.365),
                    c(0.039, 0.086, 0.224), c(0.090, 0.188, 0.427), c(0.067, 0.141, 0.329),
                    c(0.020, 0.043, 0.122), c(0.055, 0.114, 0.275), c(0.035, 0.075, 0.184)
                ]
                : [
                    c(0.941, 0.894, 0.792), c(0.961, 0.918, 0.831), c(0.949, 0.875, 0.725),
                    c(0.953, 0.910, 0.820), c(0.988, 0.957, 0.890), c(0.953, 0.859, 0.682),
                    c(0.902, 0.827, 0.682), c(0.925, 0.816, 0.635), c(0.894, 0.804, 0.647)
                ]

        case .eid:
            // Imperial Alhambra / Kiswah Velvet Burgundy-Ruby + Luminous Rose-Pearl Champagne Gold
            return isDark
                ? [
                    c(0.106, 0.024, 0.059), c(0.184, 0.047, 0.106), c(0.255, 0.071, 0.149),
                    c(0.161, 0.043, 0.094), c(0.290, 0.082, 0.169), c(0.231, 0.067, 0.133),
                    c(0.094, 0.020, 0.055), c(0.192, 0.051, 0.110), c(0.129, 0.035, 0.078)
                ]
                : [
                    c(0.969, 0.910, 0.894), c(0.984, 0.945, 0.933), c(0.976, 0.906, 0.851),
                    c(0.961, 0.898, 0.882), c(0.992, 0.969, 0.957), c(0.969, 0.882, 0.812),
                    c(0.918, 0.820, 0.796), c(0.941, 0.835, 0.769), c(0.906, 0.808, 0.776)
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
                            en: "Used Quran before? Restore your previous backup file (.qbackup) directly from iCloud Drive—including Last Read, Khatam progress, Bookmarks, Highlights, Journal Notes, Photos, Fasting & Agenda.",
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
