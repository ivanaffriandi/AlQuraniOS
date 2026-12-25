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

                // Pure 120fps Zero-CPU Centerpiece Calligraphy <-> Post-Slide Arabic Salutation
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
                        Group {
                            if isSpecialOccasionTheme {
                                specialOccasionIlluminatedCenterpiece(tokens: t, isDark: isDark)
                            } else {
                                Image("ThuluthCalligraphyMark")
                                    .renderingMode(.template)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 176)
                                    .foregroundStyle(calligraphyForegroundGradient(tokens: t, isDark: isDark))
                                    .shadow(color: calligraphyGlowColor(tokens: t, isDark: isDark), radius: 18, x: 0, y: 4)
                                    .padding(.vertical, 6)
                                    .drawingGroup()
                                    .accessibilityLabel("Al-Qur'an al-Karim")
                            }
                        }
                        .offset(y: showCalligraphy ? (floatCalligraphy ? -2.8 : 2.8) : 16)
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

    private var specialThemeFinialAngles: [Double] {
        switch store.selectedTheme {
        case .ramadan:
            return [0, 180]
        case .jumuah:
            return [0]
        case .eid:
            return [0, 90, 180, 270]
        default:
            return []
        }
    }

    @ViewBuilder
    private func specialOccasionIlluminatedCenterpiece(tokens t: QuranThemeTokens, isDark: Bool) -> some View {
        let pal = QuranSpecialTazhibPalette.resolve(for: store.selectedTheme, isDark: isDark)
        let ringRadius: CGFloat = 109.0

        VStack(spacing: 12) {
            ZStack {
                // Authentic 16-Petal DecoType Mishafi Gold Ottoman Rumi Botanical Floral Wreath
                QuranMushafIlluminationView(
                    kind: .rumiFloralWreath,
                    height: 284,
                    isDark: isDark,
                    topColor: pal.goldHighlight,
                    midColor: pal.goldMid,
                    bottomColor: pal.goldRich
                )
                .rotationEffect(.degrees(store.selectedTheme == .jumuah ? 11.25 : 0))
                .opacity(isDark ? 0.48 : 0.35)

                // Classical Mushaf Double Jadval Gold Compass Rulings
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                pal.goldHighlight.opacity(isDark ? 0.42 : 0.30),
                                pal.goldMid.opacity(isDark ? 0.20 : 0.16),
                                pal.goldRich.opacity(isDark ? 0.40 : 0.28)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
                    .frame(width: 210, height: 210)

                Circle()
                    .strokeBorder(pal.goldHighlight.opacity(isDark ? 0.22 : 0.16), lineWidth: 0.45)
                    .frame(width: 218, height: 218)

                // 1924 Royal Cairo Bulaq 16-Petal Chrysanthemum Jewel Finials
                ForEach(specialThemeFinialAngles, id: \.self) { deg in
                    let rad = deg * .pi / 180.0
                    let dx = CGFloat(sin(rad)) * ringRadius
                    let dy = -CGFloat(cos(rad)) * ringRadius
                    QuranMushafIlluminationView(
                        kind: .bulaqChrysanthemum,
                        height: 17,
                        isDark: isDark,
                        topColor: pal.goldHighlight,
                        midColor: pal.goldMid,
                        bottomColor: pal.goldRich
                    )
                    .rotationEffect(.degrees(deg))
                    .opacity(isDark ? 0.72 : 0.60)
                    .offset(x: dx, y: dy)
                }

                // Master Thuluth Al-Qur'an al-Karim Emblem
                Image("ThuluthCalligraphyMark")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 146)
                    .foregroundStyle(calligraphyForegroundGradient(tokens: t, isDark: isDark))
                    .shadow(color: calligraphyGlowColor(tokens: t, isDark: isDark), radius: 18, x: 0, y: 4)
            }
            .frame(width: 288, height: 288)
            .drawingGroup()
            .accessibilityLabel("Al-Qur'an al-Karim")

            // Inward-Embracing DecoType Mishafi Gold Swash Cartouche: ﴿ رمضان كريم ﴾ / ﴿ جمعة مباركة ﴾ / ﴿ عيد مبارك ﴾
            HStack(alignment: .center, spacing: 10) {
                QuranMushafIlluminationView(
                    kind: .embracingBracketLeft,
                    height: 25,
                    isDark: isDark,
                    topColor: pal.goldHighlight,
                    midColor: pal.goldMid,
                    bottomColor: pal.goldRich
                )
                .opacity(isDark ? 0.80 : 0.70)

                specialOccasionCartoucheCalligraphy(palette: pal, isDark: isDark)

                QuranMushafIlluminationView(
                    kind: .embracingBracketRight,
                    height: 25,
                    isDark: isDark,
                    topColor: pal.goldHighlight,
                    midColor: pal.goldMid,
                    bottomColor: pal.goldRich
                )
                .opacity(isDark ? 0.80 : 0.70)
            }
            .environment(\.layoutDirection, .leftToRight)
            .id("occasion-cartouche-\(store.selectedTheme.rawValue)")
        }
    }

    @ViewBuilder
    private func specialOccasionCartoucheCalligraphy(palette pal: QuranSpecialTazhibPalette, isDark: Bool) -> some View {
        let grad = [pal.goldHighlight, pal.goldMid, pal.goldRich]
        switch store.selectedTheme {
        case .ramadan:
            QuranOccasionCalligraphyView(
                occasion: .ramadan,
                color: pal.goldMid,
                gradientColors: grad
            )
            .frame(height: 24)
            .opacity(isDark ? 0.94 : 0.88)

        case .jumuah:
            QuranOccasionCalligraphyView(
                occasion: .jumuah,
                color: pal.goldMid,
                gradientColors: grad
            )
            .frame(height: 24)
            .opacity(isDark ? 0.94 : 0.88)

        case .eid:
            if let specificHoliday = activeEidHolidayOccasion {
                QuranOccasionCalligraphyView(
                    occasion: specificHoliday,
                    color: pal.goldMid,
                    gradientColors: grad
                )
                .frame(height: 24)
                .opacity(isDark ? 0.94 : 0.88)
            } else {
                QuranMushafIlluminationView(
                    kind: .eidMubarakThuluth,
                    height: 23,
                    isDark: isDark,
                    topColor: pal.goldHighlight,
                    midColor: pal.goldMid,
                    bottomColor: pal.goldRich
                )
                .opacity(isDark ? 0.94 : 0.88)
            }

        default:
            EmptyView()
        }
    }

    private func calligraphyForegroundGradient(tokens t: QuranThemeTokens, isDark: Bool) -> LinearGradient {
        switch store.selectedTheme {
        case .ramadan:
            return LinearGradient(
                colors: isDark
                    ? [Color(red: 1.00, green: 0.96, blue: 0.85), Color(red: 0.96, green: 0.79, blue: 0.40), Color(red: 0.99, green: 0.92, blue: 0.74)]
                    : [Color(red: 0.14, green: 0.22, blue: 0.42), Color(red: 0.56, green: 0.37, blue: 0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .jumuah:
            return LinearGradient(
                colors: isDark
                    ? [Color(red: 0.97, green: 0.98, blue: 0.93), Color(red: 0.93, green: 0.80, blue: 0.46), Color(red: 0.88, green: 0.96, blue: 0.90)]
                    : [Color(red: 0.09, green: 0.34, blue: 0.24), Color(red: 0.55, green: 0.40, blue: 0.11)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .eid:
            return LinearGradient(
                colors: isDark
                    ? [Color(red: 0.99, green: 0.96, blue: 0.87), Color(red: 0.95, green: 0.81, blue: 0.47), Color(red: 0.89, green: 0.96, blue: 0.93)]
                    : [Color(red: 0.11, green: 0.36, blue: 0.31), Color(red: 0.62, green: 0.45, blue: 0.13)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        default:
            return LinearGradient(
                colors: isDark
                    ? [Color.white, t.primaryInk, t.softGold.opacity(0.95)]
                    : [t.primaryInk, t.primaryInk.opacity(0.88)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private func calligraphyGlowColor(tokens t: QuranThemeTokens, isDark: Bool) -> Color {
        switch store.selectedTheme {
        case .ramadan, .jumuah, .eid:
            return t.softGold.opacity(isDark ? 0.34 : 0.16)
        default:
            return t.softGold.opacity(isDark ? 0.24 : 0.08)
        }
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

private struct QuranStartSanctuaryMeshBackdrop: View {
    let edition: QuranAppTheme
    let tokens: QuranThemeTokens
    let isDark: Bool
    var isPaused: Bool = false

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
            // Sacred Masjid an-Nabawi Rawdah Malachite-Emerald + Sunlit Nabawi Marble Ivory & Burnished Gold
            return isDark
                ? [
                    c(0.020, 0.078, 0.059), c(0.039, 0.145, 0.110), c(0.071, 0.216, 0.161),
                    c(0.031, 0.118, 0.090), c(0.067, 0.227, 0.169), c(0.055, 0.184, 0.137),
                    c(0.016, 0.067, 0.051), c(0.043, 0.149, 0.114), c(0.027, 0.098, 0.075)
                ]
                : [
                    c(0.918, 0.965, 0.933), c(0.945, 0.976, 0.949), c(0.973, 0.953, 0.871),
                    c(0.902, 0.957, 0.922), c(0.984, 0.992, 0.969), c(0.976, 0.933, 0.808),
                    c(0.847, 0.925, 0.878), c(0.945, 0.906, 0.780), c(0.882, 0.925, 0.867)
                ]

        case .ramadan:
            // Royal Lapis Lazuli & Midnight Sapphire + Illuminated Mushaf Vellum & Honey-Gold Parchment
            return isDark
                ? [
                    c(0.024, 0.047, 0.118), c(0.047, 0.094, 0.224), c(0.075, 0.145, 0.325),
                    c(0.039, 0.082, 0.196), c(0.090, 0.176, 0.388), c(0.067, 0.133, 0.298),
                    c(0.024, 0.043, 0.110), c(0.055, 0.110, 0.251), c(0.035, 0.067, 0.161)
                ]
                : [
                    c(0.969, 0.945, 0.890), c(0.980, 0.957, 0.902), c(0.965, 0.922, 0.824),
                    c(0.976, 0.953, 0.898), c(0.996, 0.980, 0.937), c(0.973, 0.918, 0.796),
                    c(0.945, 0.902, 0.812), c(0.957, 0.886, 0.745), c(0.933, 0.875, 0.761)
                ]

        case .eid:
            // Imperial Topkapi Iznik Turquoise-Teal + Festive Pearl Alabaster & Champagne Gold
            return isDark
                ? [
                    c(0.024, 0.082, 0.094), c(0.047, 0.157, 0.173), c(0.078, 0.227, 0.243),
                    c(0.035, 0.125, 0.141), c(0.075, 0.239, 0.255), c(0.063, 0.196, 0.208),
                    c(0.020, 0.071, 0.082), c(0.047, 0.161, 0.173), c(0.031, 0.106, 0.118)
                ]
                : [
                    c(0.922, 0.969, 0.957), c(0.957, 0.984, 0.973), c(0.976, 0.953, 0.882),
                    c(0.910, 0.961, 0.949), c(0.992, 0.992, 0.976), c(0.980, 0.933, 0.820),
                    c(0.855, 0.929, 0.914), c(0.953, 0.902, 0.788), c(0.890, 0.929, 0.902)
                ]
        }
    }

    private var isSpecialEdition: Bool {
        edition == .ramadan || edition == .jumuah || edition == .eid
    }

    var body: some View {
        ZStack {
            MeshGradient(
                width: 3,
                height: 3,
                points: [
                    SIMD2<Float>(0.00, 0.00), SIMD2<Float>(0.50, 0.00), SIMD2<Float>(1.00, 0.00),
                    SIMD2<Float>(0.00, 0.50), SIMD2<Float>(0.54, 0.46), SIMD2<Float>(1.00, 0.50),
                    SIMD2<Float>(0.00, 1.00), SIMD2<Float>(0.52, 1.00), SIMD2<Float>(1.00, 1.00)
                ],
                colors: Self.silkColors(for: edition, isDark: isDark),
                smoothsColors: true,
                colorSpace: .perceptual
            )

            if isSpecialEdition {
                let pal = QuranSpecialTazhibPalette.resolve(for: edition, isDark: isDark)

                RadialGradient(
                    stops: [
                        .init(color: pal.auraGlow.opacity(isDark ? 0.16 : 0.14), location: 0.0),
                        .init(color: pal.auraGlow.opacity(isDark ? 0.055 : 0.045), location: 0.46),
                        .init(color: Color.clear, location: 1.0)
                    ],
                    center: UnitPoint(x: 0.50, y: 0.46),
                    startRadius: 0,
                    endRadius: 340
                )

                QuranSpecialThemeCornerTazhibOverlay(
                    edition: edition,
                    isDark: isDark,
                    intensity: 1.0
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
