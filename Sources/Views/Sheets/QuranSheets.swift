import SwiftUI
import UIKit

// MARK: - 1A. Global iOS 26 / 27 Smart Liquid Glass Audio Text Dock & Apple Music Minimized-Navbar Trio

struct QuranMatchedGlassOrbModifier: ViewModifier {
    let glassID: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID(glassID, in: namespace)
                .glassEffectTransition(.matchedGeometry)
        } else {
            content
                .quranGlassOrb(interactive: true)
                .matchedGeometryEffect(id: glassID, in: namespace)
        }
        #else
        content
            .quranGlassOrb(interactive: true)
            .matchedGeometryEffect(id: glassID, in: namespace)
        #endif
    }
}

private typealias GlobalDockGlassOrbModifier = QuranMatchedGlassOrbModifier

struct QuranMatchedGlassCapsuleModifier: ViewModifier {
    let glassID: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID(glassID, in: namespace)
                .glassEffectTransition(.matchedGeometry)
        } else {
            content
                .quranGlassCapsule(interactive: true)
                .matchedGeometryEffect(id: glassID, in: namespace)
        }
        #else
        content
            .quranGlassCapsule(interactive: true)
            .matchedGeometryEffect(id: glassID, in: namespace)
        #endif
    }
}

private typealias GlobalDockGlassCapsuleModifier = QuranMatchedGlassCapsuleModifier

@ViewBuilder
private func smartAudioGlassContainer<Content: View>(spacing: CGFloat = 8, @ViewBuilder content: () -> Content) -> some View {
    #if compiler(>=6.2)
    if #available(iOS 26.0, *) {
        GlassEffectContainer(spacing: spacing) {
            content()
        }
    } else {
        content()
    }
    #else
    content()
    #endif
}

/// Interactive Native Liquid Glass Play / Pause Orb with Hold + Slide-Left-to-Stop Slider:
/// - Quick tap: plays or pauses recitation (`onTap`).
/// - Hold (or drag left) when `canSlideToStop` is true: expands a tactile right-anchored Liquid Glass Slide-to-Stop track;
///   sliding left stops recitation (`onStop`) and smoothly resets the button back to the Play state.
struct QuranHoldSlideToStopPlayOrb: View {
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let namespace: Namespace.ID
    var orbGlassID: String = "global-smart-audio-orb"
    var orbSize: CGFloat = 46
    var iconSize: CGFloat = 15
    let isPlaying: Bool
    let isBuffering: Bool
    let canSlideToStop: Bool
    let language: AppLanguage
    var usesMatchedGlassID: Bool = true
    var onSlideArmedChange: ((Bool) -> Void)? = nil
    let onTap: () -> Void
    let onStop: () -> Void

    @State private var isPressing: Bool = false
    @State private var isSlideArmed: Bool = false
    @State private var dragLeft: CGFloat = 0
    @State private var lastHapticNotch: Int = 0
    @State private var didCompleteStop: Bool = false
    @State private var holdArmTask: Task<Void, Never>? = nil

    private var sliderTrackWidth: CGFloat { 228 }
    private let trackInset: CGFloat = 3.5
    private var thumbSize: CGFloat { max(34, orbSize - trackInset * 2) }
    private var maxSlideTravel: CGFloat { max(60, sliderTrackWidth - thumbSize - trackInset * 2) }

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    @ViewBuilder
    private func applyOrbGlass<V: View>(_ view: V) -> some View {
        if usesMatchedGlassID {
            view.modifier(GlobalDockGlassOrbModifier(glassID: orbGlassID, namespace: namespace))
        } else {
            view.quranGlassOrb(interactive: true)
        }
    }

    private func cancelHoldTimer() {
        holdArmTask?.cancel()
        holdArmTask = nil
    }

    private func armSlideToStopIfNeeded() {
        guard canSlideToStop, !isSlideArmed, !didCompleteStop else { return }
        QuranHaptics.prepareSlider()
        QuranHaptics.themeSliderDetent()
        lastHapticNotch = 0
        withAnimation(QuranLiquidSpring.islandMorph) {
            isSlideArmed = true
        }
    }

    private func triggerStopCompletion() {
        guard !didCompleteStop else { return }
        didCompleteStop = true
        cancelHoldTimer()
        QuranHaptics.slideUnlockSuccess()
        withAnimation(QuranLiquidSpring.islandMorph) {
            dragLeft = maxSlideTravel
        }
        onStop()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(QuranLiquidSpring.islandMorph) {
                isSlideArmed = false
                isPressing = false
                dragLeft = 0
                lastHapticNotch = 0
                didCompleteStop = false
            }
        }
    }

    var body: some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let stopCoral = Color(red: 0.90, green: 0.28, blue: 0.26)
        let progress = min(1.0, max(0.0, dragLeft / maxSlideTravel))
        let slideStopLabel = L.m(
            language,
            en: "Slide to Stop",
            id: "Geser untuk Stop",
            nl: "Schuif om te stoppen",
            fr: "Glisser pour arrêter",
            de: "Zum Stoppen schieben",
            zh: "左滑停止",
            ja: "左へスライドで停止"
        )

        ZStack {
            // Base Circular Play / Pause Liquid Glass Orb
            applyOrbGlass(
                ZStack {
                    if isBuffering {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(t.accent)
                            .transition(.opacity.combined(with: .scale(scale: 0.78)))
                    } else {
                        QuranRoundedIcon(
                            glyph: isPlaying ? .pauseBars : .playTriangle,
                            size: iconSize
                        )
                        .foregroundStyle(t.primaryInk)
                        .id(isPlaying)
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.72)),
                                removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.72))
                            )
                        )
                    }
                }
                .animation(QuranLiquidSpring.dropletPop, value: isPlaying)
                .frame(width: orbSize, height: orbSize)
                .contentShape(Circle())
            )
            .opacity(isSlideArmed ? 0.0 : 1.0)
            .scaleEffect(isPressing && !isSlideArmed ? 0.92 : 1.0)
            .animation(QuranLiquidSpring.jellyPress, value: isPressing)
        }
        .frame(width: orbSize, height: orbSize)
        .overlay(alignment: .trailing) {
            if isSlideArmed && canSlideToStop {
                ZStack(alignment: .trailing) {
                    // Right-Anchored Satin-Frosted Slide-to-Stop Capsule Track ( avoids nested GlassEffectContainer SDF collision & text bleed-through!)
                    Capsule(style: .continuous)
                        .fill(t.elevatedSurface.opacity(isDark ? 0.97 : 0.98))
                        .overlay(
                            Capsule(style: .continuous)
                                .fill(stopCoral.opacity(isDark ? (0.10 + progress * 0.16) : (0.06 + progress * 0.12)))
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [
                                            stopCoral.opacity(0.32 + progress * 0.36),
                                            isDark ? Color.white.opacity(0.16) : Color.black.opacity(0.08)
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ),
                                    lineWidth: 0.95
                                )
                        )
                        .shadow(color: Color.black.opacity(isDark ? 0.34 : 0.14), radius: 14, x: 0, y: 4)

                    // Right-to-Left Coral Progress Trail Following Thumb
                    if dragLeft > 2 {
                        Capsule(style: .continuous)
                            .fill(stopCoral.opacity(isDark ? 0.22 : 0.14))
                            .frame(width: min(sliderTrackWidth, thumbSize + trackInset * 2 + dragLeft), height: orbSize)
                    }

                    // Left Target Stop Icon + Prompt Label
                    HStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(stopCoral.opacity(0.16 + progress * 0.22))
                                .frame(width: 26, height: 26)
                            Image(systemName: "stop.fill")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(stopCoral)
                        }

                        HStack(spacing: 3) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 9.5, weight: .bold))
                            Text(slideStopLabel)
                                .font(.system(size: 12, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                        }
                        .foregroundStyle(t.primaryInk.opacity(0.88))
                        .opacity(max(0, 1.0 - progress * 1.65))

                        Spacer(minLength: thumbSize + 8)
                    }
                    .padding(.leading, 10)
                    .allowsHitTesting(false)

                    // Tactile Draggable Circular Knob (Starts on Right, Slides Left to Stop!)
                    ZStack {
                        Circle()
                            .fill(progress >= 0.55 ? stopCoral : (isDark ? Color.white.opacity(0.95) : Color.white))
                            .shadow(color: Color.black.opacity(0.20), radius: 6, x: 0, y: 2)
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.white.opacity(0.34), lineWidth: 0.75)
                            )

                        if progress >= 0.20 {
                            Image(systemName: "stop.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(progress >= 0.55 ? Color.white : stopCoral)
                                .transition(.scale.combined(with: .opacity))
                        } else {
                            QuranRoundedIcon(
                                glyph: isPlaying ? .pauseBars : .playTriangle,
                                size: iconSize - 1
                            )
                            .foregroundStyle(isDark ? Color(white: 0.10) : t.primaryInk)
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .frame(width: thumbSize, height: thumbSize)
                    .offset(x: -(trackInset + dragLeft))
                    .animation(.easeOut(duration: 0.12), value: progress >= 0.55)
                    .allowsHitTesting(false)
                }
                .frame(width: sliderTrackWidth, height: orbSize)
                .transition(
                    .asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.86, anchor: .trailing)),
                        removal: .opacity.combined(with: .scale(scale: 0.90, anchor: .trailing))
                    )
                )
            }
        }
        .contentShape(Circle())
        .highPriorityGesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { value in
                    guard !didCompleteStop else { return }
                    if !isPressing {
                        isPressing = true
                        if canSlideToStop && !isSlideArmed {
                            cancelHoldTimer()
                            holdArmTask = Task { @MainActor in
                                try? await Task.sleep(nanoseconds: 165_000_000)
                                guard !Task.isCancelled, isPressing, !isSlideArmed else { return }
                                armSlideToStopIfNeeded()
                            }
                        }
                    }

                    let dx = value.translation.width
                    let dy = value.translation.height

                    if !isSlideArmed {
                        if abs(dy) > 18 && abs(dy) > abs(dx) * 1.25 {
                            cancelHoldTimer()
                        } else if canSlideToStop && dx <= -8 && abs(dx) > abs(dy) * 1.12 {
                            cancelHoldTimer()
                            armSlideToStopIfNeeded()
                        }
                    }

                    if isSlideArmed && canSlideToStop {
                        let nextLeft = min(maxSlideTravel, max(0, -dx))
                        dragLeft = nextLeft
                        let pct = nextLeft / maxSlideTravel
                        let notch = min(10, max(0, Int((pct * 10.0).rounded())))
                        if notch != lastHapticNotch {
                            lastHapticNotch = notch
                            if notch > 0 {
                                QuranHaptics.slideTrackTick(progress: pct)
                            }
                        }
                        if pct >= 0.86 {
                            triggerStopCompletion()
                        }
                    }
                }
                .onEnded { value in
                    cancelHoldTimer()
                    let wasArmed = isSlideArmed
                    isPressing = false
                    guard !didCompleteStop else { return }

                    if wasArmed && canSlideToStop {
                        let pct = dragLeft / maxSlideTravel
                        let projectedLeft = -value.predictedEndTranslation.width
                        if pct >= 0.62 || (pct >= 0.34 && projectedLeft >= maxSlideTravel * 0.88) {
                            triggerStopCompletion()
                        } else {
                            QuranHaptics.soft()
                            lastHapticNotch = 0
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                dragLeft = 0
                                isSlideArmed = false
                            }
                        }
                    } else {
                        let dist = hypot(value.translation.width, value.translation.height)
                        if dist <= 20 {
                            onTap()
                        }
                    }
                }
        )
        .onChange(of: isSlideArmed) { _, armed in
            onSlideArmedChange?(armed)
        }
        .onChange(of: canSlideToStop) { _, active in
            if !active {
                cancelHoldTimer()
                isSlideArmed = false
                isPressing = false
                dragLeft = 0
                didCompleteStop = false
                onSlideArmedChange?(false)
            }
        }
        .zIndex(isSlideArmed ? 50 : 1)
        .accessibilityLabel(L.playRecitation(language))
    }
}

/// Shared Liquid Glass Row: `[ Center/Left Audio Text Pillbar (or Paused Track / Toast Morph) ]` + `[ Right Circular Play/Pause Orb ]`
struct SmartAudioLiquidRow: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme

    let namespace: Namespace.ID
    var pillGlassID: String = "global-smart-audio-pill"
    var orbGlassID: String = "global-smart-audio-orb"
    var barHeight: CGFloat = 46
    var isCompactInline: Bool = false
    var activeNotice: String? = nil
    var isSavedCheck: Bool = false
    var suppressLiveLyrics: Bool = false
    var explicitTotalWidth: CGFloat? = nil
    var usesMatchedGlassID: Bool = true
    var wrapsInOwnGlassContainer: Bool = true

    @State private var isSlideStopArmed: Bool = false

    @ViewBuilder
    private func wrapRowGlassContainer<Content: View>(spacing: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        if usesMatchedGlassID && wrapsInOwnGlassContainer {
            smartAudioGlassContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
    }

    @ViewBuilder
    private func applyRowCapsuleGlass<V: View>(_ view: V) -> some View {
        if usesMatchedGlassID {
            view.modifier(GlobalDockGlassCapsuleModifier(glassID: pillGlassID, namespace: namespace))
        } else {
            view.quranGlassCapsule(interactive: true)
        }
    }

    @ViewBuilder
    private func applyRowOrbGlass<V: View>(_ view: V) -> some View {
        if usesMatchedGlassID {
            view.modifier(GlobalDockGlassOrbModifier(glassID: orbGlassID, namespace: namespace))
        } else {
            view.quranGlassOrb(interactive: true)
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let rowSpacing: CGFloat = isCompactInline ? 10 : 8
        let pillExactWidth: CGFloat? = explicitTotalWidth.map { max(96, $0 - barHeight - rowSpacing) }

        Group {
            if let sNum = audio.currentSurahNumber, let aNum = audio.currentAyahNumber {
                let surahObj = repository.surah(sNum)
                let useTranslated = store.isTranslationOnlyActive
                let surahName = surahObj?.displayTitle(for: lang, translationOnly: useTranslated) ?? "Surah \(sNum)"
                let isBismillah = audio.isPlayingBismillahPrelude
                let lyricSurahNum = isBismillah ? 1 : sNum
                let lyricAyahObj = repository.ayah(surah: lyricSurahNum, ayah: isBismillah ? 1 : aNum)
                let showAudioText = (activeNotice == nil)
                    && !suppressLiveLyrics
                    && store.audioWordSyncEnabled
                    && store.audioLyricBarMode != .off
                    && audio.isPlaying
                    && (lyricAyahObj != nil)

                wrapRowGlassContainer(spacing: rowSpacing) {
                    HStack(spacing: rowSpacing) {
                        // 1. Independent Liquid Glass Pillbar: Toast Notice <-> Live Progressive Audio Text <-> Paused Track Info
                        Group {
                            if let activeNotice {
                                applyRowCapsuleGlass(
                                    HStack(spacing: 8) {
                                        if isSavedCheck {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 15, weight: .semibold))
                                                .foregroundStyle(t.accent)
                                        }
                                        Text(activeNotice)
                                            .font(.system(size: 12.8, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.85)
                                    }
                                    .padding(.horizontal, 15)
                                    .frame(width: pillExactWidth, height: barHeight)
                                    .frame(maxWidth: pillExactWidth == nil ? .infinity : nil)
                                )
                                .allowsHitTesting(false)
                                .transition(.opacity.combined(with: .scale(scale: 0.94)))
                            } else if showAudioText, let lyricAyahObj {
                                applyRowCapsuleGlass(
                                    Button {
                                        QuranHaptics.selection()
                                        let p = repository.ayah(surah: sNum, ayah: aNum)?.page
                                        store.jumpToActiveAudioVerse(surah: sNum, ayah: aNum, page: p)
                                    } label: {
                                        ReaderActiveWordSyncScope(wordSync: audio.wordSync, isEnabled: true) { liveWordPos in
                                            QuranLiveWordGlossBar(
                                                surahNumber: lyricSurahNum,
                                                ayah: lyricAyahObj,
                                                activeWordPosition: liveWordPos,
                                                scrubber: audio.scrubber,
                                                mode: store.audioLyricBarMode,
                                                language: lang,
                                                barHeight: barHeight,
                                                isCompactInline: isCompactInline,
                                                appliesGlassChrome: false
                                            )
                                        }
                                        .frame(width: pillExactWidth, height: barHeight)
                                        .frame(maxWidth: pillExactWidth == nil ? .infinity : nil)
                                        .contentShape(Capsule(style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                )
                                .contentShape(.contextMenuPreview, Capsule(style: .continuous))
                                .contextMenu {
                                    AudioPillbarContextMenuItems(
                                        surahNumber: sNum,
                                        ayahNumber: aNum,
                                        surah: surahObj,
                                        useTranslatedNames: useTranslated
                                    )
                                }
                                .transition(.opacity.combined(with: .scale(scale: 0.95)))
                            } else {
                                pausedOrTrackInfoCapsule(
                                    surahNumber: sNum,
                                    ayahNumber: aNum,
                                    surahName: surahName,
                                    surahObj: surahObj,
                                    isBismillah: isBismillah,
                                    useTranslated: useTranslated,
                                    tokens: t,
                                    lang: lang,
                                    explicitWidth: pillExactWidth
                                )
                                .transition(.opacity.combined(with: .scale(scale: 0.95)))
                            }
                        }
                        .opacity(isSlideStopArmed ? 0.14 : 1.0)
                        .scaleEffect(isSlideStopArmed ? 0.97 : 1.0)
                        .allowsHitTesting(!isSlideStopArmed)
                        .animation(QuranLiquidSpring.islandMorph, value: isSlideStopArmed)

                        // 2. Right Circular Native Liquid Glass Play / Pause + Hold-Slide-Left-to-Stop Orb
                        QuranHoldSlideToStopPlayOrb(
                            namespace: namespace,
                            orbGlassID: orbGlassID,
                            orbSize: barHeight,
                            iconSize: isCompactInline ? 14.5 : 15,
                            isPlaying: audio.isPlaying,
                            isBuffering: audio.isBuffering,
                            canSlideToStop: audio.hasActiveTrack,
                            language: lang,
                            usesMatchedGlassID: usesMatchedGlassID,
                            onSlideArmedChange: { armed in
                                isSlideStopArmed = armed
                            },
                            onTap: {
                                QuranHaptics.light()
                                audio.togglePlayPause()
                            },
                            onStop: {
                                audio.stop()
                            }
                        )
                    }
                }
                .frame(width: explicitTotalWidth, height: barHeight)
                .frame(maxWidth: explicitTotalWidth == nil ? .infinity : nil)
                .animation(QuranLiquidSpring.islandMorph, value: showAudioText)
                .animation(QuranLiquidSpring.islandMorph, value: activeNotice)
                .animation(QuranLiquidSpring.islandMorph, value: audio.isPlaying)
            } else if let activeNotice {
                HStack(spacing: 8) {
                    if isSavedCheck {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 15.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                    }
                    Text(activeNotice)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                }
                .padding(.horizontal, 18)
                .frame(height: 46)
                .quranGlassCapsule(interactive: false)
                .allowsHitTesting(false)
                .transition(
                    .asymmetric(
                        insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.86, anchor: .bottom)),
                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.90, anchor: .bottom))
                    )
                )
            }
        }
    }

    private func pausedOrTrackInfoCapsule(
        surahNumber: Int,
        ayahNumber: Int,
        surahName: String,
        surahObj: Surah?,
        isBismillah: Bool,
        useTranslated: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        explicitWidth: CGFloat? = nil
    ) -> some View {
        let dlProg = audio.surahActiveDownloadProgress(surahNumber)
        let isOffline = audio.isSurahDownloaded(surahNumber)
        let titleText: String = isBismillah
            ? "\(surahName) · \(L.bismillahShortLabel(lang))"
            : "\(surahName) · \(L.verse(lang)) \(ayahNumber)"

        return applyRowCapsuleGlass(
            HStack(spacing: isCompactInline ? 7 : 9) {
                Button {
                    QuranHaptics.selection()
                    let p = repository.ayah(surah: surahNumber, ayah: ayahNumber)?.page
                    store.jumpToActiveAudioVerse(surah: surahNumber, ayah: ayahNumber, page: p)
                } label: {
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(t.accent.opacity(0.15))
                                .frame(width: isCompactInline ? 27 : 30, height: isCompactInline ? 27 : 30)
                            if audio.isBuffering {
                                ProgressView()
                                    .controlSize(.mini)
                                    .tint(t.accent)
                            } else {
                                AnimatedRecitationEqualizer(isPlaying: audio.isPlaying, tint: t.accent)
                                    .scaleEffect(isCompactInline ? 0.76 : 0.84)
                            }
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text(titleText)
                                .font(.system(size: 12.6, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)

                            HStack(spacing: 4) {
                                Text(audio.reciter.shortName)
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                                if let dlProg {
                                    Text("· \(Int(dlProg * 100))%")
                                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.accent)
                                } else if isOffline {
                                    Image(systemName: "arrow.down.circle.fill")
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(t.accent.opacity(0.85))
                                }
                            }
                            .frame(height: isCompactInline ? 0 : 13, alignment: .top)
                            .opacity(isCompactInline ? 0 : 1)
                            .clipped()
                        }
                        Spacer(minLength: 2)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                HStack(spacing: 2) {
                    Button {
                        QuranHaptics.light()
                        audio.nextAyah()
                    } label: {
                        QuranRoundedIcon(glyph: .skipNext, size: 13.5, strokeWidth: 1.75)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 28, height: 30)
                    }
                    .quranLiquidPress(intensity: 1.05)

                    // Hide Close (×) button while actively playing; reveal smoothly when paused!
                    if !audio.isPlaying {
                        Button {
                            QuranHaptics.light()
                            audio.stop()
                        } label: {
                            QuranRoundedIcon(glyph: .closeCross, size: 11, weight: .semibold)
                                .foregroundStyle(t.secondaryInk)
                                .frame(width: 28, height: 30)
                        }
                        .quranLiquidPress(intensity: 1.05)
                        .transition(.opacity.combined(with: .scale(scale: 0.78)))
                    }
                }
                .frame(width: isCompactInline ? 0 : nil, alignment: .trailing)
                .opacity(isCompactInline ? 0 : 1)
                .scaleEffect(isCompactInline ? 0.75 : 1.0, anchor: .trailing)
                .clipped()
                .allowsHitTesting(!isCompactInline)
                .animation(QuranLiquidSpring.morph, value: audio.isPlaying)
            }
            .padding(.leading, isCompactInline ? 9 : 10)
            .padding(.trailing, isCompactInline ? 10 : 8)
            .frame(width: explicitWidth, height: barHeight)
            .frame(maxWidth: explicitWidth == nil ? .infinity : nil)
            .clipShape(Capsule(style: .continuous))
            .animation(QuranLiquidSpring.tabBarLockstep, value: isCompactInline)
        )
        .contentShape(.contextMenuPreview, Capsule(style: .continuous))
        .contextMenu {
            AudioPillbarContextMenuItems(
                surahNumber: surahNumber,
                ayahNumber: ayahNumber,
                surah: surahObj,
                useTranslatedNames: useTranslated
            )
        }
    }
}

// MARK: - 1B. Direct 120Hz UIKit Global Smart Audio Dock Host (0.000ms RenderServer Lockstep with Native UITabBar)

private struct HostedGlobalSmartAudioDockContent: View {
    let repository: QuranRepository
    let store: QuranStore
    let audio: QuranAudioPlayer
    let theme: QuranAppTheme
    let appearance: AppearanceMode
    let barHeight: CGFloat
    let isCompactInline: Bool
    let activeNotice: String?
    let isSavedCheck: Bool

    @Namespace private var globalAudioDockNS

    var body: some View {
        let t = theme.tokens
        Group {
            if audio.hasActiveTrack {
                smartAudioGlassContainer(spacing: isCompactInline ? 10 : 8) {
                    SmartAudioLiquidRow(
                        namespace: globalAudioDockNS,
                        pillGlassID: "global-smart-audio-pill",
                        orbGlassID: "global-smart-audio-orb",
                        barHeight: barHeight,
                        isCompactInline: isCompactInline,
                        activeNotice: activeNotice,
                        isSavedCheck: isSavedCheck,
                        explicitTotalWidth: nil,
                        usesMatchedGlassID: false,
                        wrapsInOwnGlassContainer: false
                    )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let activeNotice {
                HStack(spacing: 8) {
                    if isSavedCheck {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(t.accent)
                    }
                    Text(activeNotice)
                        .font(.system(size: 12.8, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .padding(.horizontal, 16)
                .frame(height: 46)
                .quranGlassCapsule(interactive: false)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .allowsHitTesting(false)
            }
        }
        .environmentObject(repository)
        .environmentObject(store)
        .environmentObject(audio)
        .environment(\.quranTheme, theme)
        .environment(\.quranAppearance, appearance)
    }
}

private final class GlobalDockPassThroughContainerView: UIView {
    weak var hostedDockView: UIView?
    var isDockInteractive: Bool = false

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard isDockInteractive,
              let hv = hostedDockView,
              !hv.isHidden,
              hv.alpha > 0.05 else {
            return false
        }
        return hv.frame.insetBy(dx: -8, dy: -8).contains(point)
    }
}

@MainActor
private final class GlobalSmartAudioDockHostController: UIViewController, QuranLiveAudioDockHost {
    var repository: QuranRepository
    var store: QuranStore
    var audio: QuranAudioPlayer
    var theme: QuranAppTheme
    var appearance: AppearanceMode
    var isDockVisible: Bool = false
    var hasActiveTrack: Bool = false
    var activeNotice: String? = nil
    var isSavedCheck: Bool = false
    var isStoreSubpageActive: Bool = false

    private let passThroughRoot = GlobalDockPassThroughContainerView()
    private var hostingController: UIHostingController<HostedGlobalSmartAudioDockContent>?
    private var currentRootLeadX: CGFloat = 20.0
    private var currentRootTrailX: CGFloat = 370.0
    private var currentRootCenterY: CGFloat = 727.5
    private var currentRootHeight: CGFloat = 48.0
    private var currentSubpageS: CGFloat = (UIDevice.current.userInterfaceIdiom == .pad) ? 1.0 : 0.0
    private var currentIsMinimizedTarget: Bool = false
    private var currentIsNavbarHiddenTarget: Bool = (UIDevice.current.userInterfaceIdiom == .pad)
    private var appliedIsCompact: Bool? = nil
    private var appliedTargetBarH: CGFloat = -1
    private var appliedVisibilityState: Bool? = nil
    private var visibilityAnimationToken: Int = 0

    init(
        repository: QuranRepository,
        store: QuranStore,
        audio: QuranAudioPlayer,
        theme: QuranAppTheme,
        appearance: AppearanceMode
    ) {
        self.repository = repository
        self.store = store
        self.audio = audio
        self.theme = theme
        self.appearance = appearance
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        passThroughRoot.backgroundColor = .clear
        passThroughRoot.isOpaque = false
        passThroughRoot.clipsToBounds = false
        self.view = passThroughRoot
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let chrome = QuranChromeOrchestrator.shared
        let liveMetrics = chrome.currentLiveDockFrameMetrics()
        currentRootLeadX = liveMetrics.leadX
        currentRootTrailX = liveMetrics.trailX
        currentRootCenterY = liveMetrics.centerY
        currentRootHeight = liveMetrics.height
        currentSubpageS = liveMetrics.subpage
        currentIsMinimizedTarget = chrome.isTabBarMinimized
        currentIsNavbarHiddenTarget = chrome.isTabBarHidden || isStoreSubpageActive || (UIDevice.current.userInterfaceIdiom == .pad)

        let compact = currentIsMinimizedTarget && !currentIsNavbarHiddenTarget
        let targetH: CGFloat = compact ? max(46, min(54, round(chrome.minimizedBarHeight))) : 48.0
        appliedIsCompact = compact
        appliedTargetBarH = targetH

        let initialRoot = makeHostedContent(barHeight: targetH, isCompact: compact)
        let hc = UIHostingController(rootView: initialRoot)
        hc.safeAreaRegions = []
        hc.sizingOptions = []
        hc.view.backgroundColor = .clear
        hc.view.isOpaque = false
        hc.view.clipsToBounds = false
        hc.view.autoresizingMask = []
        hc.view.isHidden = true
        hc.view.alpha = 0.0

        addChild(hc)
        passThroughRoot.addSubview(hc.view)
        hc.didMove(toParent: self)
        passThroughRoot.hostedDockView = hc.view
        hostingController = hc

        chrome.attachLiveDockHost(self)
        if isDockVisible {
            hc.view.isHidden = false
            hc.view.alpha = 1.0
            hc.view.transform = .identity
            appliedVisibilityState = true
            syncGeometryAndContent(forceContentRebuild: true)
        } else {
            appliedVisibilityState = false
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        QuranChromeOrchestrator.shared.attachLiveDockHost(self)
        syncGeometryAndContent(forceContentRebuild: false)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        syncGeometryAndContent(forceContentRebuild: false)
    }

    private var subscreenBottomOffset: CGFloat {
        let raw = QuranDeviceMetrics.rawBottomInset
        return raw > 0 ? max(16, round(raw - 12.5)) : 12
    }

    private func makeHostedContent(barHeight: CGFloat, isCompact: Bool) -> HostedGlobalSmartAudioDockContent {
        HostedGlobalSmartAudioDockContent(
            repository: repository,
            store: store,
            audio: audio,
            theme: theme,
            appearance: appearance,
            barHeight: barHeight,
            isCompactInline: isCompact,
            activeNotice: activeNotice,
            isSavedCheck: isSavedCheck
        )
    }

    func updateExternalInputs(
        repository: QuranRepository,
        store: QuranStore,
        audio: QuranAudioPlayer,
        theme: QuranAppTheme,
        appearance: AppearanceMode,
        isVisible: Bool,
        hasActiveTrack: Bool,
        activeNotice: String?,
        isSavedCheck: Bool,
        isStoreSubpageActive: Bool
    ) {
        let contentChanged = (self.hasActiveTrack != hasActiveTrack)
            || (self.activeNotice != activeNotice)
            || (self.isSavedCheck != isSavedCheck)
            || (self.theme != theme)
            || (self.appearance != appearance)
        let subpageChanged = (self.isStoreSubpageActive != isStoreSubpageActive)
        let visibilityChanged = (self.isDockVisible != isVisible) || (appliedVisibilityState == nil)

        self.repository = repository
        self.store = store
        self.audio = audio
        self.theme = theme
        self.appearance = appearance
        self.isDockVisible = isVisible
        self.hasActiveTrack = hasActiveTrack
        self.activeNotice = activeNotice
        self.isSavedCheck = isSavedCheck
        self.isStoreSubpageActive = isStoreSubpageActive

        passThroughRoot.isDockInteractive = isVisible && hasActiveTrack
        guard hostingController != nil else { return }

        if contentChanged || subpageChanged || isVisible {
            syncGeometryAndContent(forceContentRebuild: contentChanged)
        }
        if visibilityChanged {
            let isReturningToNativeRootAccessory: Bool = {
                #if compiler(>=6.2)
                if #available(iOS 26.1, *), UIDevice.current.userInterfaceIdiom == .phone {
                    return !isVisible && hasActiveTrack && !store.isInsideSurahReader
                }
                return false
                #else
                return false
                #endif
            }()
            applyVisibilityTransition(
                visible: isVisible,
                animated: (appliedVisibilityState != nil) && !isReturningToNativeRootAccessory
            )
            appliedVisibilityState = isVisible
        }
    }

    func applyLiveChromeFrame(
        rootDockLeadX: CGFloat,
        rootDockTrailX: CGFloat,
        rootDockCenterY: CGFloat,
        rootDockHeight: CGFloat,
        subpageProgress: CGFloat,
        isMinimizedTarget: Bool,
        isNavbarHiddenTarget: Bool
    ) {
        currentRootLeadX = rootDockLeadX
        currentRootTrailX = rootDockTrailX
        currentRootCenterY = rootDockCenterY
        currentRootHeight = rootDockHeight
        currentSubpageS = subpageProgress
        currentIsMinimizedTarget = isMinimizedTarget
        currentIsNavbarHiddenTarget = isNavbarHiddenTarget
        guard isDockVisible || (hostingController?.view.isHidden == false) else { return }
        syncGeometryAndContent(forceContentRebuild: false)
    }

    private func syncGeometryAndContent(forceContentRebuild: Bool) {
        guard let hc = hostingController else { return }
        let chrome = QuranChromeOrchestrator.shared
        let win = passThroughRoot.window
        let winBounds = win?.bounds ?? passThroughRoot.bounds
        let winW = max(280.0, winBounds.width)
        let winH = max(320.0, winBounds.height)
        guard passThroughRoot.bounds.width > 100 else { return }

        // Direct 480Hz Capsule-SDF collision-verified window coordinates from QuranChromeOrchestrator (0.000pt overlap guaranteed!):
        let effectiveNavbarHidden = currentIsNavbarHiddenTarget || isStoreSubpageActive || (UIDevice.current.userInterfaceIdiom == .pad)
        let rawS = isStoreSubpageActive ? max(currentSubpageS, 1.0) : currentSubpageS
        let s = min(1.0, max(0.0, rawS))
        let sSmooth = s * s * (3.0 - 2.0 * s)

        let rootLeadX = currentRootLeadX
        let rootTrailX = currentRootTrailX
        let rootCenterY = currentRootCenterY
        let rootBarH = currentRootHeight

        let subBarH: CGFloat = 48.0
        let subWidth = min(QuranDeviceMetrics.floatingDockMaxWidth, max(160.0, winW - 40.0))
        let subLeadX = (winW - subWidth) * 0.5
        let subTrailX = subLeadX + subWidth
        let subCenterY = winH - subscreenBottomOffset - subBarH * 0.5

        let liveLeadX = rootLeadX + (subLeadX - rootLeadX) * sSmooth
        let liveTrailX = rootTrailX + (subTrailX - rootTrailX) * sSmooth
        let liveBarH: CGFloat = hasActiveTrack
            ? (rootBarH + (subBarH - rootBarH) * sSmooth)
            : 46.0
        let liveWidth: CGFloat = hasActiveTrack
            ? max(140.0, liveTrailX - liveLeadX)
            : subWidth
        let winCenterX: CGFloat = hasActiveTrack
            ? ((liveLeadX + liveTrailX) * 0.5)
            : (winW * 0.5)
        let winCenterY: CGFloat = hasActiveTrack
            ? (rootCenterY + (subCenterY - rootCenterY) * sSmooth)
            : (chrome.noticeCenterYInWindow + ((subCenterY + 1.0) - chrome.noticeCenterYInWindow) * sSmooth)

        let localCenter: CGPoint = {
            if let win {
                return passThroughRoot.convert(CGPoint(x: winCenterX, y: winCenterY), from: win)
            }
            return CGPoint(x: winCenterX, y: winCenterY)
        }()

        let isCompact = !effectiveNavbarHidden && currentIsMinimizedTarget && hasActiveTrack
        let targetComponentBarH: CGFloat = isCompact
            ? max(46, min(54, round(chrome.minimizedBarHeight)))
            : 48.0

        // Only update SwiftUI rootView when logical mode or content changes (ZERO SwiftUI re-diffs across intermediate 120Hz glide frames!)
        if forceContentRebuild || appliedIsCompact != isCompact || abs(appliedTargetBarH - targetComponentBarH) > 0.5 {
            appliedIsCompact = isCompact
            appliedTargetBarH = targetComponentBarH
            hc.rootView = makeHostedContent(barHeight: targetComponentBarH, isCompact: isCompact)
        }

        let targetBounds = CGRect(x: 0, y: 0, width: liveWidth, height: liveBarH)
        let sizeChanged = abs(hc.view.bounds.width - targetBounds.width) > 0.05
            || abs(hc.view.bounds.height - targetBounds.height) > 0.05
        let posChanged = abs(hc.view.center.x - localCenter.x) > 0.05
            || abs(hc.view.center.y - localCenter.y) > 0.05

        if sizeChanged {
            hc.view.bounds = targetBounds
        }
        if posChanged {
            hc.view.center = localCenter
        }
        if forceContentRebuild || sizeChanged {
            hc.view.setNeedsLayout()
            hc.view.layoutIfNeeded()
        }
    }

    private func applyVisibilityTransition(visible: Bool, animated: Bool) {
        guard let hv = hostingController?.view else { return }
        visibilityAnimationToken += 1
        let token = visibilityAnimationToken

        if visible {
            syncGeometryAndContent(forceContentRebuild: true)
            if hv.isHidden {
                hv.isHidden = false
                if animated {
                    hv.alpha = 0.0
                    hv.transform = CGAffineTransform(translationX: 0, y: 12).scaledBy(x: 0.94, y: 0.94)
                }
            }
            if animated {
                UIView.animate(
                    springDuration: 0.28,
                    bounce: 0.04,
                    initialSpringVelocity: 0.0,
                    options: [.allowUserInteraction, .beginFromCurrentState]
                ) {
                    hv.alpha = 1.0
                    hv.transform = .identity
                }
            } else {
                hv.alpha = 1.0
                hv.transform = .identity
            }
        } else {
            guard !hv.isHidden else { return }
            if animated {
                UIView.animate(
                    springDuration: 0.22,
                    bounce: 0.0,
                    initialSpringVelocity: 0.0,
                    options: [.beginFromCurrentState]
                ) {
                    hv.alpha = 0.0
                    hv.transform = CGAffineTransform(translationX: 0, y: 10).scaledBy(x: 0.95, y: 0.95)
                } completion: { [weak self] _ in
                    guard let self, self.visibilityAnimationToken == token, !self.isDockVisible else { return }
                    hv.isHidden = true
                    hv.transform = .identity
                }
            } else {
                hv.alpha = 0.0
                hv.isHidden = true
                hv.transform = .identity
            }
        }
    }
}

private struct GlobalSmartAudioDockRepresentable: UIViewControllerRepresentable {
    let repository: QuranRepository
    let store: QuranStore
    let audio: QuranAudioPlayer
    let theme: QuranAppTheme
    let appearance: AppearanceMode
    let isVisible: Bool
    let hasActiveTrack: Bool
    let activeNotice: String?
    let isSavedCheck: Bool
    let isStoreSubpageActive: Bool

    func makeUIViewController(context: Context) -> GlobalSmartAudioDockHostController {
        let vc = GlobalSmartAudioDockHostController(
            repository: repository,
            store: store,
            audio: audio,
            theme: theme,
            appearance: appearance
        )
        vc.isDockVisible = isVisible
        vc.hasActiveTrack = hasActiveTrack
        vc.activeNotice = activeNotice
        vc.isSavedCheck = isSavedCheck
        vc.isStoreSubpageActive = isStoreSubpageActive
        return vc
    }

    func updateUIViewController(_ uiViewController: GlobalSmartAudioDockHostController, context: Context) {
        uiViewController.updateExternalInputs(
            repository: repository,
            store: store,
            audio: audio,
            theme: theme,
            appearance: appearance,
            isVisible: isVisible,
            hasActiveTrack: hasActiveTrack,
            activeNotice: activeNotice,
            isSavedCheck: isSavedCheck,
            isStoreSubpageActive: isStoreSubpageActive
        )
    }
}

// MARK: - 1C. Genuine Native iOS 26 / 27 Apple Music `tabViewBottomAccessory` Content (0.000ms OS RenderServer Lockstep)

#if compiler(>=6.2)
@available(iOS 26.1, *)
struct QuranNativeTabBottomAccessoryView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    @State private var isPressingPlay: Bool = false
    @State private var isSlideArmed: Bool = false
    @State private var dragLeft: CGFloat = 0
    @State private var lastHapticNotch: Int = 0
    @State private var didCompleteStop: Bool = false
    @State private var holdArmTask: Task<Void, Never>? = nil

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private func cancelHoldTimer() {
        holdArmTask?.cancel()
        holdArmTask = nil
    }

    private func armSlideToStopIfNeeded() {
        guard audio.hasActiveTrack, !isSlideArmed, !didCompleteStop else { return }
        QuranHaptics.prepareSlider()
        QuranHaptics.themeSliderDetent()
        lastHapticNotch = 0
        withAnimation(QuranLiquidSpring.islandMorph) {
            isSlideArmed = true
        }
    }

    private func triggerStopCompletion(maxTravel: CGFloat) {
        guard !didCompleteStop else { return }
        didCompleteStop = true
        cancelHoldTimer()
        QuranHaptics.slideUnlockSuccess()
        withAnimation(QuranLiquidSpring.islandMorph) {
            dragLeft = maxTravel
        }
        audio.stop()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(QuranLiquidSpring.islandMorph) {
                isSlideArmed = false
                isPressingPlay = false
                dragLeft = 0
                lastHapticNotch = 0
                didCompleteStop = false
            }
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let isInline = (placement == .inline)
        let stopCoral = Color(red: 0.90, green: 0.28, blue: 0.26)

        GeometryReader { proxy in
            let capW = max(160.0, proxy.size.width)
            let capH = max(38.0, proxy.size.height)
            let triggerSize: CGFloat = isInline ? 34.0 : 37.0
            let trailingPad: CGFloat = isInline ? 6.0 : 8.0
            let thumbSize: CGFloat = max(32.0, min(40.0, capH - 8.0))
            let trackInset: CGFloat = 4.5
            let maxSlideTravel = max(72.0, capW - thumbSize - trackInset * 2.0)
            let slideProgress = min(1.0, max(0.0, dragLeft / maxSlideTravel))

            if let sNum = audio.currentSurahNumber, let aNum = audio.currentAyahNumber {
                let surahObj = repository.surah(sNum)
                let useTranslated = store.isTranslationOnlyActive
                let surahName = surahObj?.displayTitle(for: lang, translationOnly: useTranslated) ?? "Surah \(sNum)"
                let isBismillah = audio.isPlayingBismillahPrelude
                let lyricSurahNum = isBismillah ? 1 : sNum
                let lyricAyahObj = repository.ayah(surah: lyricSurahNum, ayah: isBismillah ? 1 : aNum)
                let showAudioText = store.audioWordSyncEnabled
                    && store.audioLyricBarMode != .off
                    && audio.isPlaying
                    && (lyricAyahObj != nil)

                ZStack {
                    // 1. Primary Interior Content (Optically Centered Per-Word Audio Text OR Paused/Track Info)
                    Group {
                        if showAudioText, let lyricAyahObj {
                            Button {
                                QuranHaptics.selection()
                                let p = repository.ayah(surah: sNum, ayah: aNum)?.page
                                store.jumpToActiveAudioVerse(surah: sNum, ayah: aNum, page: p)
                            } label: {
                                ReaderActiveWordSyncScope(wordSync: audio.wordSync, isEnabled: true) { liveWordPos in
                                    QuranLiveWordGlossBar(
                                        surahNumber: lyricSurahNum,
                                        ayah: lyricAyahObj,
                                        activeWordPosition: liveWordPos,
                                        scrubber: audio.scrubber,
                                        mode: store.audioLyricBarMode,
                                        language: lang,
                                        barHeight: capH,
                                        isCompactInline: isInline,
                                        appliesGlassChrome: false
                                    )
                                }
                                // Symmetric horizontal inset so centered per-word Arabic + meaning sits at true optical dead-center!
                                .padding(.horizontal, triggerSize + trailingPad + 4.0)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                AudioPillbarContextMenuItems(
                                    surahNumber: sNum,
                                    ayahNumber: aNum,
                                    surah: surahObj,
                                    useTranslatedNames: useTranslated
                                )
                            }
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                        } else {
                            let dlProg = audio.surahActiveDownloadProgress(sNum)
                            let isOffline = audio.isSurahDownloaded(sNum)
                            let titleText: String = isBismillah
                                ? "\(surahName) · \(L.bismillahShortLabel(lang))"
                                : (isInline ? "\(surahName) · \(aNum)" : "\(surahName) · \(L.verse(lang)) \(aNum)")

                            HStack(spacing: isInline ? 6 : 9) {
                                Button {
                                    QuranHaptics.selection()
                                    let p = repository.ayah(surah: sNum, ayah: aNum)?.page
                                    store.jumpToActiveAudioVerse(surah: sNum, ayah: aNum, page: p)
                                } label: {
                                    HStack(spacing: isInline ? 7 : 8) {
                                        ZStack {
                                            Circle()
                                                .fill(t.accent.opacity(0.16))
                                                .frame(width: isInline ? 26 : 30, height: isInline ? 26 : 30)
                                            if audio.isBuffering {
                                                ProgressView()
                                                    .controlSize(.mini)
                                                    .tint(t.accent)
                                            } else {
                                                AnimatedRecitationEqualizer(isPlaying: audio.isPlaying, tint: t.accent)
                                                    .scaleEffect(isInline ? 0.72 : 0.84)
                                            }
                                        }

                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(titleText)
                                                .font(.system(size: isInline ? 12.2 : 12.8, weight: .semibold).monospacedDigit())
                                                .foregroundStyle(t.primaryInk)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.82)

                                            if !isInline {
                                                HStack(spacing: 4) {
                                                    Text(audio.reciter.shortName)
                                                        .font(.system(size: 10.6))
                                                        .foregroundStyle(t.secondaryInk)
                                                        .lineLimit(1)
                                                    if let dlProg {
                                                        Text("· \(Int(dlProg * 100))%")
                                                            .font(.system(size: 10, weight: .semibold).monospacedDigit())
                                                            .foregroundStyle(t.accent)
                                                    } else if isOffline {
                                                        Image(systemName: "arrow.down.circle.fill")
                                                            .font(.system(size: 9.5))
                                                            .foregroundStyle(t.accent.opacity(0.85))
                                                    }
                                                }
                                            }
                                        }

                                        Spacer(minLength: 2)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    AudioPillbarContextMenuItems(
                                        surahNumber: sNum,
                                        ayahNumber: aNum,
                                        surah: surahObj,
                                        useTranslatedNames: useTranslated
                                    )
                                }

                                HStack(spacing: 2) {
                                    if !isInline {
                                        Button {
                                            QuranHaptics.light()
                                            audio.nextAyah()
                                        } label: {
                                            QuranRoundedIcon(glyph: .skipNext, size: 13.5, strokeWidth: 1.75)
                                                .foregroundStyle(t.primaryInk)
                                                .frame(width: 28, height: 30)
                                        }
                                        .quranLiquidPress(intensity: 1.05)
                                    }

                                    if !audio.isPlaying {
                                        Button {
                                            QuranHaptics.light()
                                            audio.stop()
                                        } label: {
                                            QuranRoundedIcon(glyph: .closeCross, size: 11, weight: .semibold)
                                                .foregroundStyle(t.secondaryInk)
                                                .frame(width: isInline ? 26 : 28, height: 30)
                                        }
                                        .quranLiquidPress(intensity: 1.05)
                                        .transition(.opacity.combined(with: .scale(scale: 0.78)))
                                    }
                                }
                                // Reserve trailing space for the permanent Play/Pause trigger
                                .padding(.trailing, triggerSize + trailingPad + 2.0)
                            }
                            .padding(.leading, isInline ? 8 : 11)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                        }
                    }
                    .opacity(isSlideArmed ? 0.0 : 1.0)
                    .allowsHitTesting(!isSlideArmed)

                    // 2. Slide-to-Stop Interior Track (Appears smoothly inside the native Liquid Glass capsule when held/slid left!)
                    if isSlideArmed {
                        let slideStopLabel = L.m(
                            lang,
                            en: "Slide to Stop",
                            id: "Geser untuk Stop",
                            nl: "Schuif om te stoppen",
                            fr: "Glisser pour arrêter",
                            de: "Zum Stoppen schieben",
                            zh: "左滑停止",
                            ja: "左へスライドで停止"
                        )

                        ZStack(alignment: .trailing) {
                            Capsule(style: .continuous)
                                .fill(stopCoral.opacity(isDark ? (0.14 + slideProgress * 0.18) : (0.09 + slideProgress * 0.14)))

                            if dragLeft > 2 {
                                Capsule(style: .continuous)
                                    .fill(stopCoral.opacity(isDark ? 0.24 : 0.16))
                                    .frame(width: min(capW, thumbSize + trackInset * 2 + dragLeft), height: max(32, capH - 4))
                                    .padding(.trailing, 2)
                            }

                            HStack(spacing: 6) {
                                ZStack {
                                    Circle()
                                        .fill(stopCoral.opacity(0.18 + slideProgress * 0.24))
                                        .frame(width: 26, height: 26)
                                    Image(systemName: "stop.fill")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundStyle(stopCoral)
                                }

                                HStack(spacing: 3) {
                                    Image(systemName: "chevron.left")
                                        .font(.system(size: 9.5, weight: .bold))
                                    Text(slideStopLabel)
                                        .font(.system(size: 12, weight: .semibold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.82)
                                }
                                .foregroundStyle(t.primaryInk.opacity(0.90))
                                .opacity(max(0, 1.0 - slideProgress * 1.65))

                                Spacer(minLength: thumbSize + 8)
                            }
                            .padding(.leading, 10)

                            ZStack {
                                Circle()
                                    .fill(slideProgress >= 0.55 ? stopCoral : (isDark ? Color.white.opacity(0.95) : Color.white))
                                    .shadow(color: Color.black.opacity(0.18), radius: 5, x: 0, y: 2)

                                if slideProgress >= 0.20 {
                                    Image(systemName: "stop.fill")
                                        .font(.system(size: 12.5, weight: .bold))
                                        .foregroundStyle(slideProgress >= 0.55 ? Color.white : stopCoral)
                                } else {
                                    QuranRoundedIcon(
                                        glyph: audio.isPlaying ? .pauseBars : .playTriangle,
                                        size: 13.5
                                    )
                                    .foregroundStyle(isDark ? Color(white: 0.10) : t.primaryInk)
                                }
                            }
                            .frame(width: thumbSize, height: thumbSize)
                            .offset(x: -(trackInset + dragLeft))
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipShape(Capsule(style: .continuous))
                        .allowsHitTesting(false)
                        .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .trailing)))
                    }

                    // 3. Permanent Trailing Play / Pause + Hold-Slide-Left-to-Stop Gesture Anchor (never unmounted mid-drag!)
                    HStack(spacing: 0) {
                        Spacer(minLength: 0)

                        ZStack {
                            Circle()
                                .fill(t.primaryInk.opacity(isDark ? 0.11 : 0.065))

                            if audio.isBuffering {
                                ProgressView()
                                    .controlSize(.mini)
                                    .tint(t.accent)
                            } else {
                                QuranRoundedIcon(
                                    glyph: audio.isPlaying ? .pauseBars : .playTriangle,
                                    size: isInline ? 13.8 : 14.8
                                )
                                .foregroundStyle(t.primaryInk)
                                .id(audio.isPlaying)
                                .transition(
                                    .asymmetric(
                                        insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.74)),
                                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.74))
                                    )
                                )
                            }
                        }
                        .frame(width: triggerSize, height: triggerSize)
                        .scaleEffect(isPressingPlay && !isSlideArmed ? 0.90 : 1.0)
                        .opacity(isSlideArmed ? 0.001 : 1.0)
                        .contentShape(Circle())
                        .padding(.trailing, trailingPad)
                        .highPriorityGesture(
                            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                                .onChanged { value in
                                    guard !didCompleteStop else { return }
                                    if !isPressingPlay {
                                        isPressingPlay = true
                                        if audio.hasActiveTrack && !isSlideArmed {
                                            cancelHoldTimer()
                                            holdArmTask = Task { @MainActor in
                                                try? await Task.sleep(nanoseconds: 165_000_000)
                                                guard !Task.isCancelled, isPressingPlay, !isSlideArmed else { return }
                                                armSlideToStopIfNeeded()
                                            }
                                        }
                                    }

                                    let dx = value.translation.width
                                    let dy = value.translation.height

                                    if !isSlideArmed {
                                        if abs(dy) > 18 && abs(dy) > abs(dx) * 1.25 {
                                            cancelHoldTimer()
                                        } else if audio.hasActiveTrack && dx <= -8 && abs(dx) > abs(dy) * 1.12 {
                                            cancelHoldTimer()
                                            armSlideToStopIfNeeded()
                                        }
                                    }

                                    if isSlideArmed {
                                        let nextLeft = min(maxSlideTravel, max(0, -dx))
                                        dragLeft = nextLeft
                                        let pct = nextLeft / maxSlideTravel
                                        let notch = min(10, max(0, Int((pct * 10.0).rounded())))
                                        if notch != lastHapticNotch {
                                            lastHapticNotch = notch
                                            if notch > 0 {
                                                QuranHaptics.slideTrackTick(progress: pct)
                                            }
                                        }
                                        if pct >= 0.86 {
                                            triggerStopCompletion(maxTravel: maxSlideTravel)
                                        }
                                    }
                                }
                                .onEnded { value in
                                    cancelHoldTimer()
                                    let wasArmed = isSlideArmed
                                    isPressingPlay = false
                                    guard !didCompleteStop else { return }

                                    if wasArmed {
                                        let pct = dragLeft / maxSlideTravel
                                        let projectedLeft = -value.predictedEndTranslation.width
                                        if pct >= 0.60 || (pct >= 0.34 && projectedLeft >= maxSlideTravel * 0.86) {
                                            triggerStopCompletion(maxTravel: maxSlideTravel)
                                        } else {
                                            QuranHaptics.soft()
                                            lastHapticNotch = 0
                                            withAnimation(QuranLiquidSpring.islandMorph) {
                                                dragLeft = 0
                                                isSlideArmed = false
                                            }
                                        }
                                    } else {
                                        let dist = hypot(value.translation.width, value.translation.height)
                                        if dist <= 20 {
                                            QuranHaptics.light()
                                            audio.togglePlayPause()
                                        }
                                    }
                                }
                        )
                        .accessibilityLabel(L.playRecitation(lang))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(QuranLiquidSpring.islandMorph, value: isInline)
                .animation(QuranLiquidSpring.islandMorph, value: showAudioText)
                .animation(QuranLiquidSpring.islandMorph, value: audio.isPlaying)
                .animation(QuranLiquidSpring.jellyPress, value: isPressingPlay)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: audio.hasActiveTrack) { _, active in
            if !active {
                cancelHoldTimer()
                isSlideArmed = false
                isPressingPlay = false
                dragLeft = 0
                didCompleteStop = false
            }
        }
    }
}
#endif

/// Subpage & iPad Smart Audio Text Dock:
/// - On iOS 26.1+ iPhone root tabs, Apple's genuine native `TabView` + `.tabViewBottomAccessory` (`QuranNativeTabBottomAccessoryView`)
///   handles the entire Apple Music Liquid Glass navbar + audio pillbar interaction natively at `0.000ms`!
/// - On pushed subpages (`Prayer Times`, `Fasting`, `Adhkar`, `Highlights`, `Settings` subpages) & iPad, this rests cleanly at bottom baseline.
struct GlobalSmartAudioDockOverlay: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared

    private var usesNativePhoneBottomAccessory: Bool {
        #if compiler(>=6.2)
        if #available(iOS 26.1, *), UIDevice.current.userInterfaceIdiom == .phone {
            return true
        }
        return false
        #else
        return false
        #endif
    }

    var body: some View {
        let hasBlockingFullscreen = !repository.isLoaded
            || !store.hasCompletedOnboarding
            || store.activeSpecialOccasionOverlay != nil
            || store.showRamadanWelcomeOverlay
            || store.showNewNoteEditor
        // Strictly prevent duplicate stacking with native iPhone `.tabViewBottomAccessory`:
        // On iOS 26.1+ iPhone, only activate this overlay inside pushed non-Reader subpages once the native tab bar is hidden!
        let shouldHostHere = !usesNativePhoneBottomAccessory
            || (store.isInsideFullSubscreen && chrome.isTabBarHidden)
        let showAudioDock = shouldHostHere
            && !hasBlockingFullscreen
            && !store.isInsideSurahReader
            && !store.isEditingJournalNote
            && !chrome.isKeyboardVisible
            && chrome.activeDrawerCount == 0
            && audio.hasActiveTrack

        GlobalSmartAudioDockRepresentable(
            repository: repository,
            store: store,
            audio: audio,
            theme: theme,
            appearance: appearance,
            isVisible: showAudioDock,
            hasActiveTrack: audio.hasActiveTrack,
            activeNotice: nil,
            isSavedCheck: false,
            isStoreSubpageActive: store.isInsideFullSubscreen
        )
        .ignoresSafeArea(.all)
    }
}

/// Smart Audio Text Bar inside Journal Note Editor (`NativeJournalEditorView`):
/// Shown above the editor toolbar while reading/reviewing; automatically tucks into a compact circular Play/Pause orb while typing or formatting!
struct JournalEditorSmartAudioBar: View {
    let namespace: Namespace.ID

    var body: some View {
        SmartAudioLiquidRow(
            namespace: namespace,
            pillGlassID: "journal-smart-audio-pill",
            orbGlassID: "journal-smart-audio-orb",
            barHeight: 44,
            isCompactInline: false,
            activeNotice: nil,
            isSavedCheck: false
        )
    }
}

// MARK: - 1C. Compact Native iOS 26 / 27 Liquid Glass Context Menu on Audio Pillbar Hold

struct AudioPillbarContextMenuItems: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer

    let surahNumber: Int
    let ayahNumber: Int
    let surah: Surah?
    var useTranslatedNames: Bool? = nil

    private let rates: [Float] = [0.75, 1.0, 1.25, 1.5]

    var body: some View {
        let lang = store.language
        let resolvedTranslated = useTranslatedNames ?? store.isTranslationOnlyActive
        let sName = surah?.displayTitle(for: lang, translationOnly: resolvedTranslated) ?? "Surah \(surahNumber)"

        Button {
            QuranHaptics.selection()
            let p = repository.ayah(surah: surahNumber, ayah: ayahNumber)?.page
            store.jumpToActiveAudioVerse(surah: surahNumber, ayah: ayahNumber, page: p)
        } label: {
            Label(
                L.m(lang, en: "Go to \(sName) · \(surahNumber):\(ayahNumber)", id: "Ke Ayat \(sName) · \(surahNumber):\(ayahNumber)", nl: "Ga naar \(sName) · \(surahNumber):\(ayahNumber)", fr: "Aller à \(sName) · \(surahNumber):\(ayahNumber)", de: "Gehe zu \(sName) · \(surahNumber):\(ayahNumber)", zh: "跳转至 \(sName) · \(surahNumber):\(ayahNumber)", ja: "\(sName) · \(surahNumber):\(ayahNumber) へ移動"),
                systemImage: "text.magnifyingglass"
            )
        }

        if let prog = audio.surahActiveDownloadProgress(surahNumber) {
            Button(role: .destructive) {
                QuranHaptics.light()
                audio.cancelSurahDownload(surahNumber)
            } label: {
                Label(
                    L.m(lang, en: "Cancel Download (\(Int(prog * 100))%)", id: "Batalkan Unduhan (\(Int(prog * 100))%)", nl: "Annuleer download (\(Int(prog * 100))%)", fr: "Annuler le téléchargement (\(Int(prog * 100))%)", de: "Download abbrechen (\(Int(prog * 100))%)", zh: "取消下载 (\(Int(prog * 100))%)", ja: "ダウンロードを中止 (\(Int(prog * 100))%)"),
                    systemImage: "xmark.circle"
                )
            }
        } else if audio.isSurahDownloaded(surahNumber) {
            Button(role: .destructive) {
                QuranHaptics.light()
                Task { await audio.removeOfflineSurah(surahNumber) }
            } label: {
                Label(
                    L.m(lang, en: "Remove Offline Audio (\(sName))", id: "Hapus Audio Offline (\(sName))", nl: "Verwijder offline audio (\(sName))", fr: "Supprimer l’audio hors ligne (\(sName))", de: "Offline-Audio entfernen (\(sName))", zh: "移除离线音频 (\(sName))", ja: "オフライン音声を削除 (\(sName))"),
                    systemImage: "trash"
                )
            }
        } else if let surah {
            Button {
                QuranHaptics.selection()
                audio.startSurahDownload(surah)
            } label: {
                Label(
                    L.m(lang, en: "Download \(sName) Offline", id: "Unduh \(sName) Offline", nl: "Download \(sName) offline", fr: "Télécharger \(sName) hors ligne", de: "\(sName) offline laden", zh: "离线下载 \(sName)", ja: "\(sName) をオフライン保存"),
                    systemImage: "arrow.down.circle"
                )
            }
        }

        Divider()

        Menu {
            ForEach(AudioLyricBarMode.allCases) { lyricMode in
                Button {
                    QuranHaptics.selection()
                    store.audioLyricBarMode = lyricMode
                } label: {
                    if store.audioLyricBarMode == lyricMode {
                        Label(lyricMode.shortTitle(for: lang), systemImage: "checkmark")
                    } else {
                        Text(lyricMode.shortTitle(for: lang))
                    }
                }
            }
        } label: {
            let audioTextLabel = L.m(lang, en: "Audio Text", id: "Teks Audio", nl: "Audiotekst", fr: "Texte audio", de: "Audiotext", zh: "音频文本", ja: "オーディオテキスト")
            Label(
                "\(audioTextLabel): \(store.audioLyricBarMode.shortTitle(for: lang))",
                systemImage: "text.line.first.and.arrowtriangle.forward"
            )
        }

        Menu {
            ForEach(QuranReciter.allCases) { qari in
                Button {
                    QuranHaptics.selection()
                    store.selectedReciter = qari
                    audio.updatePreferences(
                        reciter: qari,
                        autoAdvance: store.autoAdvanceSurah,
                        language: lang,
                        useTranslatedNames: resolvedTranslated
                    )
                } label: {
                    if store.selectedReciter == qari {
                        Label(qari.name, systemImage: "checkmark")
                    } else {
                        Text(qari.name)
                    }
                }
            }
        } label: {
            let reciterWord = L.m(lang, en: "Reciter", id: "Qari", nl: "Recitant", fr: "Récitateur", de: "Rezitator", zh: "诵读者", ja: "朗誦者")
            Label("\(reciterWord) · \(audio.reciter.shortName)", systemImage: "person.wave.2")
        }

        Menu {
            ForEach(rates, id: \.self) { rate in
                Button {
                    QuranHaptics.selection()
                    audio.setPlaybackRate(rate)
                } label: {
                    if audio.playbackRate == rate {
                        Label(String(format: "%.2g×", rate), systemImage: "checkmark")
                    } else {
                        Text(String(format: "%.2g×", rate))
                    }
                }
            }
        } label: {
            let speedWord = L.m(lang, en: "Speed", id: "Kecepatan", nl: "Snelheid", fr: "Vitesse", de: "Tempo", zh: "倍速", ja: "再生速度")
            Label(
                "\(speedWord) · \(String(format: "%.2g×", audio.playbackRate))",
                systemImage: "gauge.with.dots.needle.50percent"
            )
        }

        Menu {
            ForEach(AudioRepeatMode.allCases) { mode in
                Button {
                    QuranHaptics.selection()
                    audio.setRepeatMode(mode)
                } label: {
                    if audio.repeatMode == mode {
                        Label(mode.title(for: lang), systemImage: "checkmark")
                    } else {
                        Text(mode.title(for: lang))
                    }
                }
            }
        } label: {
            Label(audio.repeatMode.title(for: lang), systemImage: audio.repeatMode == .ayah ? "repeat.1" : "repeat")
        }

        Menu {
            ForEach(SleepTimerOption.allCases) { opt in
                Button {
                    QuranHaptics.selection()
                    audio.setSleepTimer(opt)
                } label: {
                    if audio.sleepTimerOption == opt {
                        Label(opt.title(for: lang), systemImage: "checkmark")
                    } else {
                        Text(opt.title(for: lang))
                    }
                }
            }
        } label: {
            Label(L.sleepTimer(lang), systemImage: "moon.zzz")
        }

        Button {
            QuranHaptics.selection()
            store.audioWordSyncEnabled.toggle()
        } label: {
            Label(
                L.m(lang, en: "Word-by-Word Follow", id: "Teks Jalan Perkata", nl: "Woord-voor-woord volgen", fr: "Suivi mot à mot", de: "Wort-für-Wort-Sync", zh: "逐词同步高亮", ja: "単語ごとの同期"),
                systemImage: store.audioWordSyncEnabled ? "checkmark.circle.fill" : "circle"
            )
        }

        Divider()

        Button(role: .destructive) {
            QuranHaptics.light()
            audio.stop()
        } label: {
            Label(
                L.m(lang, en: "Stop Recitation", id: "Hentikan Audio", nl: "Stop recitatie", fr: "Arrêter la récitation", de: "Rezitation stoppen", zh: "停止诵读", ja: "朗誦を停止"),
                systemImage: "stop.circle"
            )
        }
    }
}

// MARK: - 2. Theme Atelier Drawer (Native iOS Inset-Grouped Preview-First Picker Matching Ringtone UI)

struct ThemeAtelierSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var modeNamespace

    @State private var initialTheme: QuranAppTheme = .ivory
    @State private var initialAppearance: AppearanceMode = .system
    @State private var stagedTheme: QuranAppTheme = .ivory
    @State private var categoryFilter: String = "all"
    @State private var didSeed: Bool = false
    @State private var didCommit: Bool = false

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var hasUnsavedSelection: Bool {
        stagedTheme != initialTheme || store.appearanceMode != initialAppearance
    }

    private var specialThemes: [QuranAppTheme] {
        [.jumuah, .ramadan, .eid]
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let useLabel = L.m(lang, en: "Use", id: "Pilih", nl: "Kies", fr: "Choisir", de: "Wählen", zh: "使用", ja: "設定")

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.sheetThemes(lang),
                onClose: {
                    revertIfUncommitted()
                    dismiss()
                }
            ) {
                Button {
                    commitSelection()
                } label: {
                    Text(useLabel)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(hasUnsavedSelection ? t.primaryButtonLabel : t.accent)
                        .padding(.horizontal, 14)
                        .frame(height: 30)
                        .background(
                            hasUnsavedSelection ? t.accent : t.accent.opacity(0.14),
                            in: Capsule(style: .continuous)
                        )
                }
                .buttonStyle(.plain)
            }
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                Text(
                    L.m(
                        lang,
                        en: "Tap a theme to preview live · Tap Use to apply",
                        id: "Ketuk tema untuk pratinjau langsung · Ketuk Pilih untuk simpan",
                        nl: "Tik op een thema voor live voorbeeld · Tik op Kies om op te slaan",
                        fr: "Touchez un thème pour un aperçu direct · Touchez Choisir pour appliquer",
                        de: "Design für Live-Vorschau antippen · Wählen zum Speichern",
                        zh: "轻点主题实时预览 · 轻点“使用”确认应用",
                        ja: "タップしてライブプレビュー · 「設定」で保存します"
                    )
                )
                .font(.system(size: 12))
                .foregroundStyle(t.secondaryInk)
                .padding(.horizontal, 20)

                // Appearance Mode Segmented Switcher
                QuranSegmentedPillTrack {
                    ForEach(AppearanceMode.allCases) { mode in
                        let selected = store.appearanceMode == mode
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.appearanceMode = mode
                            }
                        } label: {
                            HStack(spacing: 5.5) {
                                Image(systemName: mode == .light ? "sun.max" : (mode == .dark ? "moon" : "circle.lefthalf.filled"))
                                    .font(.system(size: 11.5, weight: .medium))
                                Text(mode.title(for: lang))
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                            }
                            .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 33)
                            .modifier(ActiveGlassPillModifier(isActive: selected, id: "themeModeSeg", namespace: modeNamespace))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)

                // Horizontal Category Filter Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        filterPill(
                            id: "all",
                            title: L.m(lang, en: "All", id: "Semua", nl: "Alles", fr: "Tout", de: "Alle", zh: "全部", ja: "すべて"),
                            tokens: t
                        )
                        filterPill(
                            id: "essential",
                            title: L.secEssential(lang),
                            tokens: t
                        )
                        filterPill(
                            id: "atmospheric",
                            title: L.secAtmospheric(lang),
                            tokens: t
                        )
                        filterPill(
                            id: "special",
                            title: L.m(lang, en: "Special", id: "Istimewa", nl: "Speciaal", fr: "Spécial", de: "Spezial", zh: "特辑", ja: "特別"),
                            tokens: t
                        )
                    }
                    .padding(.horizontal, 20)
                }

                // Native iOS Inset-Grouped Theme Sections
                VStack(alignment: .leading, spacing: 18) {
                    if categoryFilter == "all" || categoryFilter == "essential" {
                        groupedThemeSection(
                            header: L.secEssential(lang),
                            themes: QuranAppTheme.essentialThemes,
                            isDark: isDark,
                            tokens: t,
                            lang: lang
                        )
                    }

                    if categoryFilter == "all" || categoryFilter == "atmospheric" {
                        groupedThemeSection(
                            header: L.secAtmospheric(lang),
                            themes: QuranAppTheme.atmosphericThemes,
                            isDark: isDark,
                            tokens: t,
                            lang: lang
                        )
                    }

                    if categoryFilter == "all" || categoryFilter == "special" {
                        groupedThemeSection(
                            header: L.m(lang, en: "Special Editions", id: "Edisi Hari Istimewa", nl: "Speciale edities", fr: "Éditions spéciales", de: "Sondereditionen", zh: "节日特辑主题", ja: "特別エディション"),
                            themes: specialThemes,
                            isDark: isDark,
                            tokens: t,
                            lang: lang
                        )
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
            .padding(.top, 2)
        }
        .onAppear {
            guard !didSeed else { return }
            didSeed = true
            initialTheme = store.selectedTheme
            initialAppearance = store.appearanceMode
            stagedTheme = store.effectiveTheme
            didCommit = false
        }
        .onDisappear {
            revertIfUncommitted()
        }
    }

    private func filterPill(id: String, title: String, tokens t: QuranThemeTokens) -> some View {
        let selected = (categoryFilter == id)
        return Button {
            QuranHaptics.selection()
            withAnimation(QuranLiquidSpring.morph) {
                categoryFilter = id
            }
        } label: {
            Text(title)
                .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk)
                .padding(.horizontal, 13)
                .frame(height: 32)
                .background(
                    selected ? t.accent : t.insetSurface,
                    in: Capsule(style: .continuous)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(selected ? Color.clear : t.hairline, lineWidth: 0.75)
                )
        }
        .buttonStyle(.plain)
    }

    private func groupedThemeSection(
        header: String,
        themes: [QuranAppTheme],
        isDark: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(header)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(t.secondaryInk)
                .padding(.leading, 6)

            VStack(spacing: 0) {
                ForEach(Array(themes.enumerated()), id: \.element.id) { idx, option in
                    themeRow(option: option, isDark: isDark, tokens: t, lang: lang)
                    if idx < themes.count - 1 {
                        Divider()
                            .overlay(t.hairline)
                            .padding(.leading, 44)
                    }
                }
            }
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func themeRow(
        option: QuranAppTheme,
        isDark: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let isStaged = (stagedTheme == option)
        let isPreviouslySaved = (initialTheme == option)
        let et = option.previewTokens(isDark: isDark)
        let badgeText: String? = {
            switch option {
            case .jumuah:
                return L.m(lang, en: "Friday", id: "Jum'at", nl: "Vrijdag", fr: "Vendredi", de: "Freitag", zh: "主麻", ja: "金曜")
            case .ramadan, .eid:
                return L.m(lang, en: "Special", id: "Khusus", nl: "Speciaal", fr: "Spécial", de: "Spezial", zh: "特辑", ja: "特別")
            default:
                return nil
            }
        }()

        return Button {
            QuranHaptics.selection()
            withAnimation(QuranLiquidSpring.morph) {
                stagedTheme = option
                store.selectedTheme = option
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    if isStaged {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(t.accent)
                            .transition(.scale(scale: 0.7).combined(with: .opacity))
                    } else if isPreviouslySaved && hasUnsavedSelection {
                        Circle()
                            .fill(t.secondaryInk.opacity(0.4))
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(width: 20, height: 20)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(option.title(for: lang))
                            .font(.system(size: 14.5, weight: isStaged ? .semibold : .medium))
                            .foregroundStyle(isStaged ? t.accent : t.primaryInk)
                            .lineLimit(1)

                        if let badgeText {
                            Text(badgeText)
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(et.accent)
                                .padding(.horizontal, 6.5)
                                .frame(height: 16)
                                .background(et.accent.opacity(0.14), in: Capsule())
                        }
                    }

                    Text(option.subtitle(for: lang, isDark: isDark))
                        .font(.system(size: 11.5))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                ZStack {
                    QuranThemeHorizonPreview(edition: option, isDark: isDark, compact: true)
                    Text("ع")
                        .font(store.arabicFontChoice.swiftUIFont(size: 14))
                        .foregroundStyle(et.primaryInk)
                        .offset(y: -1)
                }
                .frame(width: 44, height: 30)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(isStaged ? t.accent : et.strongHairline, lineWidth: isStaged ? 1.3 : 0.75)
                )
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func revertIfUncommitted() {
        guard didSeed && !didCommit else { return }
        if store.selectedTheme != initialTheme || store.appearanceMode != initialAppearance {
            withAnimation(QuranLiquidSpring.morph) {
                store.selectedTheme = initialTheme
                store.appearanceMode = initialAppearance
            }
        }
    }

    private func commitSelection() {
        didCommit = true
        store.selectedTheme = stagedTheme
        QuranHaptics.success()
        dismiss()
    }
}

// MARK: - 3. Compact Native iOS 26 / 27 Reading Display & Typography Drawer ("AA")

struct ReadingSettingsSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var modeNamespace
    @Namespace private var fontNamespace
    @Namespace private var hifzNamespace

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: L.sheetDisplay(lang),
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 11) {
                // 1. Compact Live Typography Preview
                previewCard

                // 2. Compact 3-Mode Segmented Pill Track (Unified Icons!)
                QuranSegmentedPillTrack {
                    ForEach(ReaderDisplayMode.allCases) { mode in
                        let glyph: QuranGlyph = {
                            switch mode {
                            case .ayahList: return .listMode
                            case .mushafPage: return .pagesMode
                            case .translationOnly: return .translateBubble
                            }
                        }()
                        let active = (store.readerDisplayMode == mode)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.readerDisplayMode = mode
                                if mode == .translationOnly {
                                    store.showTranslation = true
                                } else if !store.showArabic {
                                    store.showArabic = true
                                }
                            }
                        } label: {
                            HStack(spacing: 5) {
                                QuranRoundedIcon(glyph: glyph, size: 12.5, strokeWidth: 1.72)
                                Text(mode.title(for: lang))
                                    .font(.system(size: 12, weight: active ? .semibold : .medium))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.82)
                            }
                            .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 32)
                            .modifier(ActiveGlassPillModifier(isActive: active, id: "readerModePill", namespace: modeNamespace))
                        }
                        .buttonStyle(.plain)
                    }
                }

                // 3. Compact Horizontal Arabic Font Selector Track
                if !store.isTranslationOnlyActive {
                    QuranSegmentedPillTrack {
                        ForEach(ArabicFontChoice.allCases) { choice in
                            let selected = (store.arabicFontChoice == choice)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.arabicFontChoice = choice
                                }
                            } label: {
                                Text(choice.title(for: lang))
                                    .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.80)
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 30)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "readerFontPill", namespace: fontNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // 4. Compact Inline Typography Sliders (Single-Row Label + Slider + Value!)
                VStack(spacing: 8) {
                    if !store.isTranslationOnlyActive {
                        compactSliderRow(
                            icon: "character",
                            title: L.arabicSize(lang),
                            valueText: "\(Int(store.arabicFontSize))",
                            value: $store.arabicFontSize,
                            range: 22...46,
                            step: 1
                        )
                        Divider().overlay(t.hairline)
                        compactSliderRow(
                            icon: "arrow.up.and.down.text.horizontal",
                            title: L.arabicSpacing(lang),
                            valueText: "\(Int(store.arabicLineSpacing))",
                            value: $store.arabicLineSpacing,
                            range: 4...22,
                            step: 1
                        )
                        Divider().overlay(t.hairline)
                    }
                    compactSliderRow(
                        icon: "textformat.size.smaller",
                        title: L.translationSize(lang),
                        valueText: String(format: "%.1f", store.translationFontSize),
                        value: $store.translationFontSize,
                        range: 12...20,
                        step: 0.5
                    )
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .quranEditorialSurface(cornerRadius: 16)

                // 5. Compact 2-Column Pill Toggle Grid (Zero Bulky Subtitles!)
                let cols = [GridItem(.flexible(), spacing: 7), GridItem(.flexible(), spacing: 7)]
                LazyVGrid(columns: cols, spacing: 7) {
                    compactFeatureChip(
                        title: L.showArabic(lang),
                        icon: "character.ar",
                        isOn: store.readerDisplayMode != .translationOnly && store.showArabic,
                        tokens: t
                    ) {
                        let next = !(store.readerDisplayMode != .translationOnly && store.showArabic)
                        withAnimation(QuranLiquidSpring.morph) {
                            store.showArabic = next
                            if !next {
                                store.showTranslation = true
                                store.readerDisplayMode = .translationOnly
                            } else if store.readerDisplayMode == .translationOnly {
                                store.readerDisplayMode = .ayahList
                            }
                        }
                    }

                    compactFeatureChip(
                        title: L.showTranslation(lang),
                        icon: "text.alignleft",
                        isOn: store.showTranslation,
                        tokens: t
                    ) {
                        withAnimation(QuranLiquidSpring.morph) {
                            store.showTranslation.toggle()
                            if !store.showTranslation && !store.showArabic {
                                store.showArabic = true
                                if store.readerDisplayMode == .translationOnly {
                                    store.readerDisplayMode = .ayahList
                                }
                            }
                        }
                    }

                    compactFeatureChip(
                        title: L.showTajwid(lang),
                        icon: "paintpalette",
                        isOn: store.showTajwid,
                        disabled: store.isTranslationOnlyActive,
                        tokens: t
                    ) {
                        withAnimation(QuranLiquidSpring.morph) { store.showTajwid.toggle() }
                    }

                    compactFeatureChip(
                        title: L.showWordByWord(lang),
                        icon: "rectangle.split.3x1",
                        isOn: store.showWordByWord,
                        disabled: store.isTranslationOnlyActive,
                        tokens: t
                    ) {
                        withAnimation(QuranLiquidSpring.morph) { store.showWordByWord.toggle() }
                    }

                    compactFeatureChip(
                        title: L.showTranslit(lang),
                        icon: "textformat.abc",
                        isOn: store.showTransliteration,
                        tokens: t
                    ) {
                        withAnimation(QuranLiquidSpring.morph) { store.showTransliteration.toggle() }
                    }

                    compactFeatureChip(
                        title: L.m(lang, en: "Word Sync", id: "Teks Jalan", nl: "Woordsync", fr: "Sync mots", de: "Wortsync", zh: "逐词同步", ja: "単語同期"),
                        icon: "waveform",
                        isOn: store.audioWordSyncEnabled,
                        tokens: t
                    ) {
                        withAnimation(QuranLiquidSpring.morph) { store.audioWordSyncEnabled.toggle() }
                    }
                }

                // 5B. Live Audio Text Pillbar Mode (Words · Verse · Off — Works in All Modes!)
                VStack(alignment: .leading, spacing: 6) {
                    Text(L.m(lang, en: "Audio Text Bar", id: "Baris Teks Audio", nl: "Audiotekst-pil", fr: "Barre de texte audio", de: "Audiotext-Leiste", zh: "音频同步文本栏", ja: "オーディオテキストバー"))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 2)

                    QuranSegmentedPillTrack {
                        ForEach(AudioLyricBarMode.allCases) { lMode in
                            let active = (store.audioLyricBarMode == lMode)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.islandMorph) {
                                    store.audioLyricBarMode = lMode
                                }
                            } label: {
                                Text(lMode.shortTitle(for: lang))
                                    .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                                    .lineLimit(1)
                                    .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 30)
                                    .background {
                                        if active {
                                            Capsule(style: .continuous)
                                                .fill(t.elevatedSurface)
                                                .overlay(Capsule(style: .continuous).strokeBorder(t.hairline, lineWidth: 0.7))
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // 5C. Hifz / Muraja'ah Memorization Blur Selector
                VStack(alignment: .leading, spacing: 6) {
                    Text(L.m(lang, en: "Memorize (Hifz / Muraja'ah)", id: "Mode Hafalan (Hifz / Muraja'ah)", nl: "Memoriseren (Hifz / Muraja'ah)", fr: "Mémorisation (Hifz / Muraja'ah)", de: "Auswendiglernen (Hifz / Muraja'ah)", zh: "背诵与温习 (Hifz / Muraja'ah)", ja: "暗記・復習 (Hifz / Muraja'ah)"))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 2)

                    QuranSegmentedPillTrack {
                        ForEach(HifzBlurMode.allCases) { hMode in
                            let active = (store.hifzBlurMode == hMode)
                            let shortLabel: String = {
                                switch hMode {
                                case .off:
                                    return L.m(lang, en: "Off", id: "Mati", nl: "Uit", fr: "Off", de: "Aus", zh: "关闭", ja: "オフ")
                                case .arabicOnly:
                                    return L.m(lang, en: "Arabic Hifz", id: "Hifz Arab", nl: "Arabisch Hifz", fr: "Hifz Arabe", de: "Arabisch Hifz", zh: "阿文背诵", ja: "アラビア語暗記")
                                }
                            }()
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.hifzBlurMode = hMode
                                    if hMode == .arabicOnly && !store.showArabic {
                                        store.showArabic = true
                                        store.readerDisplayMode = .ayahList
                                    }
                                }
                            } label: {
                                Text(shortLabel)
                                    .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                                    .lineLimit(1)
                                    .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 30)
                                    .modifier(ActiveGlassPillModifier(isActive: active, id: "readerHifzPill", namespace: hifzNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // 6. Side-by-Side Quick Shortcuts: Tajwid Guide & Theme Atelier
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.selection()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.26) {
                            store.showTajwidGuideSheet = true
                        }
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "paintpalette")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Text(L.tajwidGuideTitle(lang))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                            Spacer(minLength: 2)
                            QuranRoundedIcon(glyph: .chevronRight, size: 10.5)
                                .foregroundStyle(t.secondaryInk)
                        }
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .quranEditorialSurface(cornerRadius: 14)
                    }
                    .buttonStyle(.plain)

                    Button {
                        QuranHaptics.selection()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.26) {
                            store.showThemeSheet = true
                        }
                    } label: {
                        HStack(spacing: 7) {
                            Circle()
                                .fill(t.accent)
                                .frame(width: 13, height: 13)
                            Text(store.selectedTheme.title(for: lang))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                            Spacer(minLength: 2)
                            QuranRoundedIcon(glyph: .chevronRight, size: 10.5)
                                .foregroundStyle(t.secondaryInk)
                        }
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .quranEditorialSurface(cornerRadius: 14)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 10)
        }
    }

    private var previewCard: some View {
        let t = theme.tokens
        let lang = store.language
        let translationOnly = (store.readerDisplayMode == .translationOnly || !store.showArabic)
        return VStack(alignment: .leading, spacing: 6) {
            if !translationOnly {
                QuranArabicText(
                    text: "ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ \u{FD3F}٢\u{FD3E}",
                    font: store.arabicFontChoice.swiftUIFont(size: min(34, store.arabicFontSize)),
                    color: t.primaryInk,
                    lineSpacing: min(14, store.arabicLineSpacing),
                    lineLimit: 1
                )
            }

            if store.showTransliteration {
                Text("Al-hamdu lillaahi rabbil 'aalamiin")
                    .font(.system(size: max(11.5, store.translationFontSize - 1.5)))
                    .italic()
                    .foregroundStyle(t.accent)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if store.showTranslation || translationOnly {
                Text(
                    L.m(
                        lang,
                        en: "[All] praise is [due] to Allah, Lord of the worlds.",
                        id: "Segala puji bagi Allah, Tuhan seluruh alam.",
                        nl: "Alle lof zij Allah, de Heer der Werelden.",
                        fr: "Louange à Allah, Seigneur de l’univers.",
                        de: "Alles Lob gebührt Allah, dem Herrn der Welten.",
                        zh: "一切赞颂，全归真主，全世界的主。",
                        ja: "万有の主、アッラーにこそ凡ての称讃あれ。"
                    )
                )
                    .font(.system(size: min(17.5, translationOnly ? max(15.0, store.translationFontSize + 0.5) : store.translationFontSize)))
                    .foregroundStyle(translationOnly ? t.primaryInk.opacity(0.93) : t.secondaryInk)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .quranEditorialSurface(cornerRadius: 15)
    }

    private func compactSliderRow(
        icon: String,
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double
    ) -> some View {
        let t = theme.tokens
        return HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(t.primaryInk)
                .lineLimit(1)
                .frame(width: 104, alignment: .leading)

            Slider(value: value, in: range, step: step)
                .tint(t.accent)

            Text(valueText)
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                .foregroundStyle(t.accent)
                .frame(width: 30, alignment: .trailing)
                .quranNumericRoll()
        }
    }

    private func compactFeatureChip(
        title: String,
        icon: String,
        isOn: Bool,
        disabled: Bool = false,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            guard !disabled else { return }
            QuranHaptics.selection()
            action()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(isOn ? t.accent : t.secondaryInk.opacity(0.55))

                Text(title)
                    .font(.system(size: 12, weight: isOn ? .semibold : .medium))
                    .foregroundStyle(isOn ? t.primaryInk : t.secondaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 11)
            .frame(height: 36)
            .background(
                isOn ? t.accent.opacity(0.12) : t.elevatedSurface,
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isOn ? t.accent.opacity(0.32) : t.hairline, lineWidth: 0.75)
            )
            .opacity(disabled ? 0.42 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }
}

// MARK: - 4. Compact Ayah Quick Actions Drawer (Zero Tafsir Option — Dedicated Tafsir Button Lives in Reader Header!)

struct AyahActionSheet: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss

    let target: AyahActionTarget
    var onOpenFullTafsir: (() -> Void)? = nil

    @State private var storyImage: UIImage? = nil
    @State private var didSeedState: Bool = false

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var isBookmarked: Bool {
        store.isBookmarked(surah: target.surah.number, ayah: target.ayah.number)
    }

    private var isPlayingThisVerse: Bool {
        audio.isPlaying && audio.currentSurahNumber == target.surah.number && audio.currentAyahNumber == target.ayah.number
    }

    private var shareText: String {
        "\(target.ayah.arabic)\n\n“\(target.ayah.translation(for: store.language))”\n— QS. \(target.surah.name) : \(target.ayah.number)"
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let surahTitle = target.surah.displayTitle(for: lang, translationOnly: store.isTranslationOnlyActive)

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: "\(surahTitle) · \(target.surah.number):\(target.ayah.number)",
                onClose: { dismiss() }
            ) {
                Text("Juz \(target.ayah.juz) · \(L.pageShort(lang)) \(target.ayah.page)")
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.accent)
                    .padding(.horizontal, 9)
                    .frame(height: 25)
                    .background(t.accent.opacity(0.11), in: Capsule(style: .continuous))
            }
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                versePreviewCard(tokens: t, lang: lang)
                actionsTabContent(tokens: t, lang: lang)
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 12)
        }
        .onAppear {
            guard !didSeedState else { return }
            didSeedState = true
            storyImage = QuranShareCardRenderer.renderStoryImage(
                surah: target.surah,
                ayah: target.ayah,
                theme: store.selectedTheme,
                isDark: isDarkResolved,
                fontChoice: store.arabicFontChoice,
                language: store.language
            )
        }
    }

    private func versePreviewCard(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(t.accent.opacity(0.75))
                .frame(width: 3)
                .padding(.vertical, 2)

            VStack(alignment: .leading, spacing: 6) {
                if store.showArabic && !store.isTranslationOnlyActive {
                    QuranArabicText(
                        text: target.ayah.arabic + " " + target.ayah.ornateMarker,
                        font: store.arabicFontChoice.swiftUIFont(size: 20),
                        color: t.primaryInk,
                        lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 5),
                        lineLimit: 2
                    )
                }

                Text(target.ayah.translation(for: lang))
                    .font(.system(size: 12.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(2.5)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .quranEditorialSurface(cornerRadius: 16)
    }

    private func actionsTabContent(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            // 1. Clean 3-Up Native Liquid Glass Quick Tiles: [ Play/Pause · Bookmark · Tafsir / Note ]
            HStack(spacing: 8) {
                compactActionTile(
                    glyph: isPlayingThisVerse ? .pauseBars : .playTriangle,
                    title: isPlayingThisVerse
                        ? L.m(lang, en: "Pause", id: "Jeda", nl: "Pauze", fr: "Pause", de: "Pause", zh: "暂停", ja: "一時停止")
                        : L.playVerse(lang),
                    isActive: isPlayingThisVerse,
                    tokens: t
                ) {
                    QuranHaptics.light()
                    if isPlayingThisVerse {
                        audio.pause()
                    } else {
                        audio.play(surah: target.surah.number, ayah: target.ayah.number)
                        dismiss()
                    }
                }

                compactActionTile(
                    glyph: isBookmarked ? .bookmarkFilled : .bookmarkRibbon,
                    title: isBookmarked ? L.bookmarked(lang) : L.bookmark(lang),
                    isActive: isBookmarked,
                    tokens: t
                ) {
                    store.toggleBookmark(surah: target.surah.number, ayah: target.ayah.number)
                }

                if let onOpenFullTafsir {
                    compactActionTile(
                        glyph: .tafsirBook,
                        title: L.tafsirTitle(lang),
                        isActive: false,
                        tokens: t
                    ) {
                        QuranHaptics.selection()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                            onOpenFullTafsir()
                        }
                    }
                }
            }

            // 2. Clean Grouped Secondary Actions Card
            VStack(spacing: 0) {
                compactListRow(
                    systemIcon: "bookmark.square",
                    title: L.markLastRead(lang),
                    trailingBadge: "\(L.pageShort(lang)) \(target.ayah.page) · Juz \(target.ayah.juz)",
                    tokens: t
                ) {
                    store.markRead(
                        surahNumber: target.surah.number,
                        ayahNumber: target.ayah.number,
                        page: target.ayah.page,
                        juz: target.ayah.juz,
                        silent: false
                    )
                    dismiss()
                }

                Divider().overlay(t.hairline).padding(.leading, 42)

                compactListRow(
                    systemIcon: "square.and.pencil",
                    title: L.m(
                        lang,
                        en: "Quote in Journal",
                        id: "Kutip ke Jurnal",
                        nl: "Citeer in dagboek",
                        fr: "Citer au journal",
                        de: "Im Journal zitieren",
                        zh: "引用至笔记",
                        ja: "ジャーナルに引用"
                    ),
                    trailingBadge: nil,
                    tokens: t
                ) {
                    QuranHaptics.selection()
                    let s = target.surah
                    let a = target.ayah
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                        store.startNoteWithQuote(surah: s, ayah: a)
                    }
                }

                Divider().overlay(t.hairline).padding(.leading, 42)

                compactListRow(
                    systemIcon: "doc.on.doc",
                    title: L.copyBoth(lang),
                    trailingBadge: nil,
                    tokens: t
                ) {
                    UIPasteboard.general.string = shareText
                    QuranHaptics.success()
                    store.showToast(L.toastCopied(lang))
                    dismiss()
                }

                Divider().overlay(t.hairline).padding(.leading, 42)

                compactListRow(
                    systemIcon: "character.textbox",
                    title: L.copyArabic(lang),
                    trailingBadge: nil,
                    tokens: t
                ) {
                    UIPasteboard.general.string = target.ayah.arabic
                    QuranHaptics.light()
                    store.showToast(L.toastArabicCopied(lang))
                    dismiss()
                }

                Divider().overlay(t.hairline).padding(.leading, 42)

                compactListRow(
                    systemIcon: "arrow.up.forward.app",
                    title: L.shareStoryIG(lang),
                    trailingBadge: "9:16",
                    tokens: t
                ) {
                    let img = storyImage ?? QuranShareCardRenderer.renderStoryImage(
                        surah: target.surah,
                        ayah: target.ayah,
                        theme: store.selectedTheme,
                        isDark: isDarkResolved,
                        fontChoice: store.arabicFontChoice,
                        language: lang
                    )
                    guard let img else { return }
                    let openedDirect = QuranShareCardRenderer.openInstagramStory(image: img)
                    if openedDirect {
                        QuranHaptics.success()
                        dismiss()
                    } else {
                        UIPasteboard.general.image = img
                        store.showToast(L.storyReadyToast(lang))
                        QuranShareCardRenderer.presentSystemShare(items: [img])
                    }
                }
            }
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func compactActionTile(
        glyph: QuranGlyph,
        title: String,
        isActive: Bool,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                QuranRoundedIcon(glyph: glyph, size: 15, strokeWidth: 1.8)
                    .foregroundStyle(isActive ? t.primaryButtonLabel : t.accent)
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(isActive ? t.primaryButtonLabel : t.primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                isActive ? t.accent : t.elevatedSurface,
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isActive ? Color.clear : t.hairline, lineWidth: 0.75)
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .quranLiquidPress(intensity: 0.95)
    }

    private func compactListRow(
        systemIcon: String,
        title: String,
        trailingBadge: String?,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemIcon)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(t.accent)
                    .frame(width: 20)

                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let trailingBadge {
                    Text(trailingBadge)
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(t.secondaryInk.opacity(0.55))
            }
            .padding(.horizontal, 13)
            .frame(height: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 5. Unified Smart Search & Specific Verse / Juz Navigator Drawer (Zero Pages Tab!)

struct QuickJumpSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var jumpNamespace

    @State private var mode: BrowseMode = .surah
    @State private var query: String = ""
    @State private var selectedSurah: Int = 1
    @State private var selectedAyah: Int = 1
    @State private var selectedJuz: Int = 1
    @State private var verseSearchHits: [QuranSearchHit] = []
    @State private var isSearchingVerses: Bool = false
    @State private var searchTask: Task<Void, Never>? = nil
    @FocusState private var isQueryFocused: Bool

    private var currentSurahObj: Surah? { repository.surah(selectedSurah) }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var smartTarget: SmartQuranJumpTarget? {
        repository.parseSmartJump(trimmedQuery, contextSurahNumber: selectedSurah)
    }

    private var filteredSurahs: [Surah] {
        guard !trimmedQuery.isEmpty else { return repository.surahs }
        return repository.matchingSurahs(query: trimmedQuery)
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(title: L.smartSearchAndJumpTitle(lang), onClose: { dismiss() })
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                // Unified Smart Search & Reference Bar ("2:255", "Baqarah 255", "Kahfi 1-10", "Verse 18", "Juz 30", or any keyword!)
                HStack(spacing: 8) {
                    QuranRoundedIcon(glyph: .searchLens, size: 14, strokeWidth: 1.8)
                        .foregroundStyle(isQueryFocused ? t.accent : t.secondaryInk)

                    TextField(L.quickJumpHint(lang), text: $query)
                        .font(.system(size: 14))
                        .foregroundStyle(t.primaryInk)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($isQueryFocused)
                        .submitLabel(.go)
                        .onSubmit {
                            if let target = smartTarget {
                                executeSmartTarget(target)
                            } else if filteredSurahs.count == 1, let only = filteredSurahs.first {
                                jumpTo(surah: only.number, ayah: 1)
                            }
                        }

                    if isSearchingVerses {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(t.accent)
                    } else if !query.isEmpty {
                        Button {
                            QuranHaptics.light()
                            query = ""
                            verseSearchHits = []
                        } label: {
                            QuranRoundedIcon(glyph: .closeCross, size: 10.5, strokeWidth: 2.0)
                                .foregroundStyle(t.secondaryInk)
                                .frame(width: 24, height: 24)
                                .background(t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 13)
                .frame(height: 42)
                .quranEditorialSurface(cornerRadius: 999)

                // Quick Landmark & Reference Chips when empty
                if trimmedQuery.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(QuranRepository.popularShortcuts, id: \.label) { item in
                                Button {
                                    QuranHaptics.selection()
                                    jumpTo(surah: item.surah, ayah: item.ayah)
                                } label: {
                                    HStack(spacing: 4.5) {
                                        Text(item.label)
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                        Text("\(item.surah):\(item.ayah)")
                                            .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                                            .foregroundStyle(t.accent)
                                    }
                                    .padding(.horizontal, 11)
                                    .frame(height: 29)
                                    .quranGlassCapsule(interactive: true)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Instant 1-Tap Pinpoint Jump Banner ("2:255", "Baqarah 255", "Kahfi 10", "Ayat Kursi", "Verse 45", "Juz 30")
                if let target = smartTarget {
                    smartTargetBanner(target, tokens: t, lang: lang)
                        .transition(QuranTransition.glassExpandTop)
                }

                // Live Search Matches when typing keywords inside the sheet, or iOS Cylindrical Wheel Scroller when browsing!
                if !trimmedQuery.isEmpty {
                    if !filteredSurahs.isEmpty {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("\(BrowseMode.surah.title(for: lang)) (\(filteredSurahs.count))")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            ScrollView(showsIndicators: false) {
                                LazyVStack(spacing: 5) {
                                    ForEach(filteredSurahs) { s in
                                        Button {
                                            QuranHaptics.selection()
                                            store.recordRecentSearch(trimmedQuery)
                                            jumpTo(surah: s.number, ayah: 1)
                                        } label: {
                                            HStack(spacing: 11) {
                                                QuranRubElHizbBadge(number: s.number, size: 30, highlighted: s.number == selectedSurah)
                                                VStack(alignment: .leading, spacing: 1.5) {
                                                    Text(store.isTranslationOnlyActive ? s.meaning(for: lang) : s.name)
                                                        .font(.system(size: 13.5, weight: .semibold))
                                                        .foregroundStyle(t.primaryInk)
                                                        .lineLimit(1)
                                                    Text("\(s.meaning(for: lang)) · \(s.ayahCount) \(L.verses(lang))")
                                                        .font(.system(size: 11).monospacedDigit())
                                                        .foregroundStyle(t.secondaryInk)
                                                        .lineLimit(1)
                                                }
                                                Spacer(minLength: 6)
                                                if !store.isTranslationOnlyActive {
                                                    Text(s.arabicName)
                                                        .font(store.arabicFontChoice.swiftUIFont(size: 18))
                                                        .foregroundStyle(t.accent)
                                                        .environment(\.layoutDirection, .rightToLeft)
                                                }
                                                QuranRoundedIcon(glyph: .chevronRight, size: 11.5, strokeWidth: 2.0)
                                                    .foregroundStyle(t.secondaryInk.opacity(0.65))
                                            }
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 9)
                                            .quranEditorialSurface(cornerRadius: 14)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .frame(maxHeight: verseSearchHits.isEmpty ? 280 : 165)
                        }
                    }

                    if !verseSearchHits.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(L.scopeVerses(lang)) (\(verseSearchHits.count)\(verseSearchHits.count == 25 ? "+" : ""))")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                            ScrollView(showsIndicators: false) {
                                LazyVStack(spacing: 8) {
                                    ForEach(verseSearchHits) { hit in
                                        Button {
                                            QuranHaptics.selection()
                                            store.recordRecentSearch(trimmedQuery)
                                            jumpTo(surah: hit.surahNumber, ayah: hit.ayahNumber)
                                        } label: {
                                            VStack(alignment: .leading, spacing: 6) {
                                                HStack {
                                                    Text("\(hit.surahName) · \(hit.surahNumber):\(hit.ayahNumber)")
                                                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                                        .foregroundStyle(t.accent)
                                                    Spacer()
                                                    Text("Juz \(hit.juz)")
                                                        .font(.system(size: 10.5).monospacedDigit())
                                                        .foregroundStyle(t.secondaryInk)
                                                }
                                                if !store.isTranslationOnlyActive {
                                                    QuranArabicText(
                                                        text: hit.arabic,
                                                        font: store.arabicFontChoice.swiftUIFont(size: 20),
                                                        color: t.primaryInk,
                                                        lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8),
                                                        lineLimit: 2
                                                    )
                                                }
                                                Text(hit.translation(for: lang))
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(t.secondaryInk)
                                                    .lineLimit(2)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                            }
                                            .padding(12)
                                            .quranEditorialSurface(cornerRadius: 15)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .frame(maxHeight: 280)
                        }
                    }
                } else {
                    QuranIOSWheelJumpNavigator(
                        initialSurah: selectedSurah,
                        initialAyah: selectedAyah,
                        initialJuz: selectedJuz,
                        showsOuterCard: false
                    ) { sNum, aNum in
                        isQueryFocused = false
                        jumpTo(surah: sNum, ayah: aNum)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 16)
            .animation(QuranLiquidSpring.morph, value: smartTarget != nil)
        }
        .onAppear {
            if let live = store.activeReaderLiveSpot ?? store.lastRead {
                selectedSurah = live.surahNumber
                selectedAyah = live.ayahNumber
                selectedJuz = live.juz
            }
        }
        .onChange(of: query) { _, next in
            runSheetVerseSearch(next)
        }
        .onDisappear {
            searchTask?.cancel()
        }
    }

    @ViewBuilder
    private func smartTargetBanner(_ target: SmartQuranJumpTarget, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        switch target {
        case .ayah(let s, let a, let endAyah, let customLabel):
            let coord = (endAyah != nil && endAyah != a.number) ? "\(s.number):\(a.number)–\(endAyah!)" : "\(s.number):\(a.number)"
            Button {
                QuranHaptics.success()
                executeSmartTarget(target)
            } label: {
                HStack(spacing: 10) {
                    QuranRubElHizbBadge(number: s.number, size: 32, highlighted: true)
                    VStack(alignment: .leading, spacing: 1.5) {
                        HStack(spacing: 6) {
                            Text("\(store.isTranslationOnlyActive ? s.meaning(for: lang) : s.name) · \(coord)")
                                .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                            if let customLabel {
                                Text(customLabel)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(t.accent)
                            }
                        }
                        Text(a.translation(for: lang))
                            .font(.system(size: 11.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer()
                    QuranRoundedIcon(glyph: .chevronRight, size: 12.5, strokeWidth: 2.0)
                        .foregroundStyle(t.accent)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(t.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(t.accent.opacity(0.32), lineWidth: 0.9))
            }
            .buttonStyle(.plain)

        case .juz(let jInfo):
            Button {
                QuranHaptics.success()
                executeSmartTarget(target)
            } label: {
                HStack(spacing: 10) {
                    QuranSurahMedallionBadge(number: jInfo.juz, size: 32, isHighlighted: true, isPlaying: false)
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text("Juz \(jInfo.juz)")
                            .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                        Text("\(jInfo.startSurahName) · \(L.verse(lang)) \(jInfo.startAyahNumber)")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    QuranRoundedIcon(glyph: .chevronRight, size: 12.5, strokeWidth: 2.0)
                        .foregroundStyle(t.accent)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(t.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(t.accent.opacity(0.32), lineWidth: 0.9))
            }
            .buttonStyle(.plain)

        case .surah(let s):
            Button {
                QuranHaptics.success()
                executeSmartTarget(target)
            } label: {
                HStack(spacing: 10) {
                    QuranRubElHizbBadge(number: s.number, size: 32, highlighted: true)
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(store.isTranslationOnlyActive ? s.meaning(for: lang) : s.name)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text("\(s.meaning(for: lang)) · \(s.ayahCount) \(L.verses(lang))")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    QuranRoundedIcon(glyph: .chevronRight, size: 12.5, strokeWidth: 2.0)
                        .foregroundStyle(t.accent)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(t.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(t.accent.opacity(0.32), lineWidth: 0.9))
            }
            .buttonStyle(.plain)
        }
    }

    private func executeSmartTarget(_ target: SmartQuranJumpTarget) {
        if !trimmedQuery.isEmpty {
            store.recordRecentSearch(trimmedQuery)
        }
        switch target {
        case .ayah(let s, let a, _, _):
            jumpTo(surah: s.number, ayah: a.number)
        case .surah(let s):
            jumpTo(surah: s.number, ayah: 1)
        case .juz(let jInfo):
            jumpTo(surah: jInfo.startSurahNumber, ayah: jInfo.startAyahNumber)
        }
    }

    private func runSheetVerseSearch(_ raw: String) {
        searchTask?.cancel()
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            verseSearchHits = []
            isSearchingVerses = false
            return
        }
        isSearchingVerses = true
        let currentLang = store.language
        let ctxSurah = selectedSurah
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 100_000_000)
            guard !Task.isCancelled else { return }
            let hits = await repository.searchAsync(
                query: trimmed,
                language: currentLang,
                limit: 25,
                contextSurahNumber: ctxSurah
            )
            guard !Task.isCancelled else { return }
            withAnimation(QuranLiquidSpring.morph) {
                verseSearchHits = hits
                isSearchingVerses = false
            }
        }
    }

    private func surahJumpPanel(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let sObj = currentSurahObj
        let maxAyah = max(1, sObj?.ayahCount ?? 7)

        return VStack(spacing: 12) {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 4) {
                    ForEach(filteredSurahs) { s in
                        let isSelected = (s.number == selectedSurah)
                        Button {
                            QuranHaptics.selection()
                            isQueryFocused = false
                            withAnimation(QuranLiquidSpring.morph) {
                                selectedSurah = s.number
                                selectedAyah = 1
                            }
                        } label: {
                            HStack(spacing: 11) {
                                QuranRubElHizbBadge(number: s.number, size: 30, highlighted: isSelected)
                                VStack(alignment: .leading, spacing: 1.5) {
                                    Text(s.name)
                                        .font(.system(size: 13.5, weight: isSelected ? .semibold : .medium))
                                        .foregroundStyle(t.primaryInk)
                                        .lineLimit(1)
                                    Text("\(s.meaning(for: lang)) · \(s.ayahCount) \(L.verses(lang))")
                                        .font(.system(size: 11).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 6)
                                Text(s.arabicName)
                                    .font(store.arabicFontChoice.swiftUIFont(size: 18))
                                    .foregroundStyle(isSelected ? t.accent : t.primaryInk.opacity(0.85))
                                    .environment(\.layoutDirection, .rightToLeft)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .background(
                                isSelected ? t.accent.opacity(0.12) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(6)
            }
            .frame(height: 274)
            .quranEditorialSurface(cornerRadius: 18)

            // Selected Surah Verse Picker Bar + Equal-Height 42pt Native Liquid Glass Controls
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(store.isTranslationOnlyActive ? (sObj?.meaning(for: lang) ?? "The Opening") : (sObj?.name ?? "Al-Fatihah"))
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                        Text("\(L.verse(lang)) \(selectedAyah) / \(maxAyah)")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .contentTransition(.numericText())
                    }

                    Spacer(minLength: 4)

                    quickJumpGlassRow {
                        if maxAyah > 1 {
                            quickJumpStepOrb(systemIcon: "minus", isEnabled: selectedAyah > 1) {
                                withAnimation(QuranLiquidSpring.morph) {
                                    selectedAyah = max(1, selectedAyah - 1)
                                }
                            }
                            quickJumpStepOrb(systemIcon: "plus", isEnabled: selectedAyah < maxAyah) {
                                withAnimation(QuranLiquidSpring.morph) {
                                    selectedAyah = min(maxAyah, selectedAyah + 1)
                                }
                            }
                        }
                        quickJumpOpenGlassButton(title: L.openSurahLabel(lang), expand: false) {
                            QuranHaptics.selection()
                            jumpTo(surah: selectedSurah, ayah: selectedAyah)
                        }
                    }
                }

                if maxAyah > 1 {
                    if maxAyah >= 10 {
                        let marks = Array(Set([1, min(maxAyah, 10), max(1, maxAyah / 2), maxAyah])).sorted()
                        HStack(spacing: 6) {
                            ForEach(marks, id: \.self) { m in
                                let picked = (selectedAyah == m)
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        selectedAyah = m
                                    }
                                } label: {
                                    Text("\(L.verse(lang)) \(m)")
                                        .font(.system(size: 11, weight: picked ? .semibold : .medium).monospacedDigit())
                                        .foregroundStyle(picked ? t.accent : t.secondaryInk)
                                        .padding(.horizontal, 9)
                                        .frame(height: 24)
                                        .background(picked ? t.accent.opacity(0.14) : t.insetSurface, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer(minLength: 0)
                        }
                    }

                    Slider(
                        value: Binding(
                            get: { Double(selectedAyah) },
                            set: { selectedAyah = Int($0.rounded()) }
                        ),
                        in: 1...Double(maxAyah),
                        step: 1
                    )
                    .tint(t.accent)
                }
            }
            .padding(14)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func juzJumpPanel(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let info = repository.juzSummaries.first(where: { $0.juz == selectedJuz })
        let cols = Array(repeating: GridItem(.flexible(), spacing: 8), count: 6)

        return VStack(spacing: 14) {
            LazyVGrid(columns: cols, spacing: 8) {
                ForEach(1...30, id: \.self) { num in
                    let active = (selectedJuz == num)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            selectedJuz = num
                        }
                    } label: {
                        Text("\(num)")
                            .font(.system(size: 13.5, weight: active ? .bold : .medium).monospacedDigit())
                            .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(
                                active ? t.accent : t.insetSurface,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .quranEditorialSurface(cornerRadius: 18)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Juz \(selectedJuz)")
                        .font(.system(size: 15, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                    if let info {
                        Text("\(info.startSurahName) · \(L.verse(lang)) \(info.startAyahNumber) · \(L.pageShort(lang)) \(info.startPage)")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                }
                Spacer()
                quickJumpGlassRow {
                    quickJumpOpenGlassButton(title: L.openNow(lang), expand: false) {
                        QuranHaptics.selection()
                        performJump()
                    }
                }
            }
            .padding(14)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    @ViewBuilder
    private func quickJumpGlassRow<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    content()
                }
            }
        } else {
            HStack(spacing: 8) {
                content()
            }
        }
        #else
        HStack(spacing: 8) {
            content()
        }
        #endif
    }

    private func quickJumpStepOrb(
        systemIcon: String,
        isEnabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let t = theme.tokens
        return Button {
            guard isEnabled else { return }
            QuranHaptics.light()
            action()
        } label: {
            Image(systemName: systemIcon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isEnabled ? t.primaryInk : t.secondaryInk.opacity(0.32))
                .frame(width: 42, height: 42)
                .contentShape(Circle())
                .quranGlassOrb(interactive: true)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }

    @ViewBuilder
    private func quickJumpOpenGlassButton(
        title: String,
        expand: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let t = theme.tokens
        let label = HStack(spacing: 6) {
            Text(title)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(t.accent)
                .lineLimit(1)
            QuranRoundedIcon(glyph: .chevronRight, size: 11.5, strokeWidth: 2.1)
                .foregroundStyle(t.accent)
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: expand ? .infinity : nil)
        .frame(height: 42)
        .contentShape(Capsule(style: .continuous))

        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            Button(action: action) {
                label
                    .glassEffect(.regular.tint(t.accent.opacity(0.20)).interactive(), in: .capsule)
            }
            .buttonStyle(.plain)
        } else {
            Button(action: action) {
                label
                    .quranGlassCapsule(interactive: true)
            }
            .buttonStyle(.plain)
        }
        #else
        Button(action: action) {
            label
                .quranGlassCapsule(interactive: true)
        }
        .buttonStyle(.plain)
        #endif
    }

    private func jumpTo(surah: Int, ayah: Int) {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            let page = repository.ayah(surah: surah, ayah: ayah)?.page
            store.openSurah(surah, ayah: ayah, page: page)
        }
    }

    private func performJump() {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            switch mode {
            case .surah:
                let page = repository.ayah(surah: selectedSurah, ayah: selectedAyah)?.page
                store.openSurah(selectedSurah, ayah: selectedAyah, page: page)
            case .juz:
                if let info = repository.juzSummaries.first(where: { $0.juz == selectedJuz }) {
                    store.openSurah(info.startSurahNumber, ayah: info.startAyahNumber, page: info.startPage)
                }
            }
        }
    }
}

// MARK: - 8. Mushaf Translation Drawer (Authentic Concentric Liquid Glass Sheet + Live Karaoke Highlight!)

struct MushafTranslationSheet: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @ObservedObject private var wbwService = QuranWordByWordService.shared
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss

    let surah: Surah
    let focusAyahNumber: Int?
    let onSelectAyah: (Ayah) -> Void

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: "\(L.translationLabel(lang)) · \(surah.name)",
                onClose: { dismiss() }
            )
        } content: {
            ScrollViewReader { proxy in
                LazyVStack(alignment: .leading, spacing: 10) {
                    if surah.ayahs.isEmpty {
                        Text(L.mushafTranslationEmpty(lang))
                            .font(.system(size: 13))
                            .foregroundStyle(t.secondaryInk)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 28)
                    } else {
                        ForEach(surah.ayahs) { ayah in
                            translationRow(ayah, tokens: t, lang: lang)
                                .id(ayah.number)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 16)
                .onAppear {
                    if let focus = focusAyahNumber, focus > 1 {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            withAnimation(QuranLiquidSpring.viscous) {
                                proxy.scrollTo(focus, anchor: .top)
                            }
                        }
                    }
                }
            }
        }
    }

    private func translationRow(_ ayah: Ayah, tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let numText = String(ayah.number)
        let transSize = max(13.5, store.translationFontSize)
        let translitSize = max(12, store.translationFontSize - 1.5)
        let isAudioPlayingThis = (audio.currentSurahNumber == surah.number && audio.currentAyahNumber == ayah.number)
        let isFocused = (focusAyahNumber == ayah.number) || isAudioPlayingThis
        let _ = wbwService.revision

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(numText)
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(isFocused ? t.primaryButtonLabel : t.accent)
                    .padding(.horizontal, 8)
                    .frame(minWidth: 28)
                    .frame(height: 22)
                    .background(isFocused ? t.accent : t.accent.opacity(0.12), in: Capsule())

                Spacer()

                // Strictly ONLY the 3-Dots Button opens AyahActionSheet!
                Button {
                    QuranHaptics.selection()
                    onSelectAyah(ayah)
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(t.secondaryInk.opacity(0.78))
                        .frame(width: 34, height: 25)
                        .background(t.insetSurface, in: Capsule(style: .continuous))
                        .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 4) {
                if store.showTransliteration {
                    Text(ayah.transliteration)
                        .font(.system(size: translitSize))
                        .italic()
                        .foregroundStyle(t.accent.opacity(0.90))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if isAudioPlayingThis && store.audioWordSyncEnabled {
                    SheetWordAlignedTranslationText(
                        wordSync: audio.wordSync,
                        fullTranslation: ayah.translation(for: lang),
                        words: wbwService.words(surah: surah.number, ayah: ayah, language: lang),
                        primaryInk: t.primaryInk,
                        secondaryInk: t.secondaryInk,
                        accent: t.accent,
                        isDark: isDarkResolved,
                        fontSize: transSize
                    )
                } else {
                    Text(ayah.translation(for: lang))
                        .font(.system(size: transSize))
                        .foregroundStyle(t.primaryInk.opacity(0.92))
                        .lineSpacing(4.5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(isFocused ? t.accent.opacity(0.08) : Color.clear)
        .quranEditorialSurface(cornerRadius: 16)
    }
}

// MARK: - 9. Complete Tajwid Guide Drawer

private struct SheetWordAlignedTranslationText: View {
    @ObservedObject var wordSync: QuranWordSyncState
    let fullTranslation: String
    let words: [QuranWordItem]
    let primaryInk: Color
    let secondaryInk: Color
    let accent: Color
    let isDark: Bool
    let fontSize: Double

    var body: some View {
        let aligned = QuranWordSyncEngine.alignedTranslationAttributedString(
            fullTranslation: fullTranslation,
            words: words,
            activeWordPosition: wordSync.activeWordPosition,
            primaryInk: primaryInk,
            secondaryInk: secondaryInk,
            accent: accent,
            isDark: isDark,
            fontSize: fontSize,
            isArabicHidden: true
        )
        Text(aligned)
            .lineSpacing(4.5)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct TajwidGuideSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss

    @Namespace private var tajwidFilterNamespace
    @State private var selectedGroup: TajwidRule.RuleGroup = .all
    @State private var expandedRule: TajwidRule? = nil

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var visibleRules: [TajwidRule] {
        if selectedGroup == .all {
            return TajwidRule.allCases
        }
        return TajwidRule.allCases.filter { $0.ruleGroup == selectedGroup }
    }

    @ViewBuilder
    private func tajwidFilterGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 7) {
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
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.tajwidGuideTitle(lang),
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                // 1. Clean Color-Coded Tajwid Toggle Card
                QuranToggleRow(
                    title: L.showTajwid(lang),
                    subtitle: L.showTajwidSub(lang),
                    isOn: $store.showTajwid
                )
                .padding(15)
                .quranEditorialSurface(cornerRadius: 18)

                // 2. Morphing Native Liquid Glass Rule Group Filter Pills (Zero Dots!)
                tajwidFilterGlassContainer {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 7) {
                            ForEach(TajwidRule.RuleGroup.allCases) { grp in
                                let picked = (selectedGroup == grp)
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.islandMorph) {
                                        selectedGroup = grp
                                    }
                                } label: {
                                    Text(grp.title(for: lang))
                                        .font(.system(size: 12.5, weight: picked ? .semibold : .medium))
                                        .foregroundStyle(picked ? t.primaryButtonLabel : t.primaryInk)
                                        .padding(.horizontal, 14)
                                        .frame(height: 33)
                                        .background {
                                            if picked {
                                                Capsule(style: .continuous)
                                                    .fill(t.accent)
                                                    .matchedGeometryEffect(id: "tajwidGroupGlassPill", in: tajwidFilterNamespace)
                                            }
                                        }
                                        .quranGlassCapsule(interactive: true)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                // 3. Editorial Tajwid Rule Cards (Zero Dots, Zero Pulses, Tap-to-Morph Practice Detail!)
                VStack(spacing: 10) {
                    ForEach(visibleRules) { rule in
                        tajwidRuleCard(rule, tokens: t, lang: lang, isDark: isDark)
                            .transition(
                                .asymmetric(
                                    insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.96)),
                                    removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.96))
                                )
                            )
                    }

                    if selectedGroup == .all || selectedGroup == .nasalAndMerging {
                        // Reference entry for uncolored Izhar rules (Clean Pill Tag, Zero Circle Dot!)
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .center, spacing: 8) {
                                Text(TajwidRule.izharTitle(for: lang))
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                Spacer()
                                Text(L.clearInkLabel(lang))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                    .padding(.horizontal, 9)
                                    .frame(height: 23)
                                    .background(t.insetSurface, in: Capsule())
                            }

                            Text(TajwidRule.izharDesc(for: lang))
                                .font(.system(size: 13))
                                .foregroundStyle(t.secondaryInk)
                                .lineSpacing(4)
                        }
                        .padding(15)
                        .quranEditorialSurface(cornerRadius: 18)
                    }
                }

                Text(L.tajwidAidNote(lang))
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk.opacity(0.85))
                    .lineSpacing(3)
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 16)
            .onAppear {
                if let target = store.focusedTajwidRule {
                    expandedRule = target
                    store.focusedTajwidRule = nil
                }
            }
        }
    }

    private func tajwidRuleCard(_ rule: TajwidRule, tokens t: QuranThemeTokens, lang: AppLanguage, isDark: Bool) -> some View {
        let color = rule.color(isDark: isDark)
        let isExpanded = (expandedRule == rule)

        return Button {
            QuranHaptics.selection()
            withAnimation(QuranLiquidSpring.islandMorph) {
                expandedRule = isExpanded ? nil : rule
            }
        } label: {
            VStack(alignment: .leading, spacing: 11) {
                // Top Row: Tinted Rule Badge Pill + Arabic Term + Harakat Duration Capsule (Zero Dots!)
                HStack(alignment: .center, spacing: 8) {
                    Text(rule.title(for: lang))
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(color)
                        .padding(.horizontal, 10.5)
                        .frame(height: 26)
                        .background(color.opacity(isDark ? 0.17 : 0.11), in: Capsule(style: .continuous))

                    Text(rule.arabicName)
                        .font(store.arabicFontChoice.swiftUIFont(size: 15.5))
                        .foregroundStyle(t.secondaryInk)
                        .environment(\.layoutDirection, .rightToLeft)

                    Spacer(minLength: 4)

                    Text(rule.harakat(for: lang))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(t.primaryInk.opacity(0.82))
                        .padding(.horizontal, 9)
                        .frame(height: 24)
                        .background(t.insetSurface, in: Capsule(style: .continuous))
                }

                // Middle Row: Easy-to-Read Explanation + Spacious Calligraphic Mushaf Example Tile
                HStack(alignment: .center, spacing: 12) {
                    Text(rule.explanation(for: lang))
                        .font(.system(size: 13))
                        .foregroundStyle(t.primaryInk.opacity(0.88))
                        .lineSpacing(4)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(rule.sampleArabic)
                        .font(store.arabicFontChoice.swiftUIFont(size: 24))
                        .foregroundStyle(color)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 7)
                        .background(
                            color.opacity(isDark ? 0.13 : 0.08),
                            in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .strokeBorder(color.opacity(0.24), lineWidth: 0.8)
                        )
                        .environment(\.layoutDirection, .rightToLeft)
                }

                // Expandable Practice Letters & Articulation Strip (Smooth Liquid Glass Morph!)
                if isExpanded {
                    HStack(spacing: 8) {
                        Text(rule.practiceKeyLetters(for: lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(color.opacity(isDark ? 0.14 : 0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.94, anchor: .top)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.95, anchor: .top))
                        )
                    )
                }
            }
            .padding(15)
            .quranEditorialSurface(cornerRadius: 18)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(isExpanded ? color.opacity(0.45) : Color.clear, lineWidth: 1.0)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 10. Floating Native Liquid Glass Tajwid Callout Card (Zero Dots, Zero Pulse, Fluid Morph!)

struct TajwidCalloutBubble: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let info: TajwidTapInfo
    let onOpenGuide: () -> Void
    let onOpenVerse: () -> Void
    let onDismiss: () -> Void

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let ruleColor = info.rule.color(isDark: isDark)
        let bubbleW: CGFloat = 310

        GeometryReader { geo in
            let screenW = geo.size.width
            let screenH = geo.size.height
            let minTop = QuranDeviceMetrics.topSafeInset + 58
            let showBelow = info.anchorGlobal.y < (minTop + 190)
            let clampedX = min(max(bubbleW * 0.5 + 16, info.anchorGlobal.x), screenW - bubbleW * 0.5 - 16)
            let targetY: CGFloat = showBelow
                ? min(screenH - 148, info.anchorGlobal.y + 114)
                : max(minTop + 100, info.anchorGlobal.y - 118)
            let morphAnchor: UnitPoint = showBelow ? .top : .bottom

            ZStack {
                Button(action: onDismiss) {
                    Color.black
                        .opacity(isDark ? 0.18 : 0.06)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                bubbleCard(ruleColor: ruleColor, tokens: t, lang: lang, isDark: isDark)
                    .frame(width: bubbleW)
                    .position(x: clampedX, y: targetY)
                    .animation(QuranLiquidSpring.islandMorph, value: info)
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace)
                                .combined(with: .scale(scale: 0.80, anchor: morphAnchor)),
                            removal: AnyTransition(.blurReplace)
                                .combined(with: .scale(scale: 0.84, anchor: morphAnchor))
                        )
                    )
            }
        }
        .ignoresSafeArea()
    }

    private func bubbleCard(ruleColor: Color, tokens t: QuranThemeTokens, lang: AppLanguage, isDark: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        let displaySnippet = info.snippet.isEmpty ? info.rule.sampleArabic : info.snippet

        return VStack(alignment: .leading, spacing: 11) {
            // 1. Clean Tinted Rule Pill + Duration Pill + Close Orb (Zero Dots!)
            HStack(spacing: 7) {
                Text(info.rule.title(for: lang))
                    .id("tajwid-title-\(info.rule.rawValue)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(ruleColor)
                    .lineLimit(1)
                    .padding(.horizontal, 10.5)
                    .frame(height: 26)
                    .background(ruleColor.opacity(isDark ? 0.20 : 0.13), in: Capsule(style: .continuous))
                    .transition(.blurReplace)

                Text(info.rule.harakat(for: lang))
                    .id("tajwid-harakat-\(info.rule.rawValue)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(t.primaryInk.opacity(0.82))
                    .padding(.horizontal, 8.5)
                    .frame(height: 24)
                    .background(t.insetSurface.opacity(0.85), in: Capsule(style: .continuous))
                    .transition(.blurReplace)

                Spacer(minLength: 4)

                Button(action: onDismiss) {
                    QuranRoundedIcon(glyph: .closeCross, size: 10.5, strokeWidth: 2.0)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 27, height: 27)
                        .background(t.insetSurface.opacity(0.85), in: Circle())
                }
                .quranLiquidPress()
            }

            // 2. Spacious Calligraphic Arabic Snippet Showcase
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(info.rule.arabicName)
                        .font(store.arabicFontChoice.swiftUIFont(size: 15.5))
                        .foregroundStyle(t.secondaryInk)
                        .environment(\.layoutDirection, .rightToLeft)
                    Text(info.rule.practiceKeyLetters(for: lang))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.86))
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                Text(displaySnippet)
                    .id("tajwid-snip-\(displaySnippet)-\(info.rule.rawValue)")
                    .font(store.arabicFontChoice.swiftUIFont(size: 27))
                    .foregroundStyle(ruleColor)
                    .environment(\.layoutDirection, .rightToLeft)
                    .transition(.blurReplace)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(
                ruleColor.opacity(isDark ? 0.13 : 0.08),
                in: RoundedRectangle(cornerRadius: 15, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(ruleColor.opacity(0.24), lineWidth: 0.75)
            )

            // 3. Comfortable Editorial Explanation Paragraph
            Text(info.rule.explanation(for: lang))
                .id("tajwid-desc-\(info.rule.rawValue)")
                .font(.system(size: 13))
                .foregroundStyle(t.primaryInk.opacity(0.92))
                .lineSpacing(4.0)
                .fixedSize(horizontal: false, vertical: true)
                .transition(.blurReplace)

            // 4. Native Liquid Glass Quick Action Capsules
            HStack(spacing: 8) {
                Button(action: onOpenGuide) {
                    Text(L.allRulesLabel(lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .quranGlassCapsule(interactive: true)
                }
                .buttonStyle(.plain)

                Button(action: onOpenVerse) {
                    Text("\(L.verse(lang)) \(info.surahNumber):\(info.ayahNumber)")
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .quranGlassCapsule(interactive: true)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 0)
            }
        }
        .padding(16)
        .background {
            ZStack {
                shape.fill(t.elevatedSurface.opacity(isDark ? 0.42 : 0.54))
                Color.clear.contentShape(shape).onTapGesture {}
            }
        }
        .clipShape(shape)
        .quranGlassCard(cornerRadius: 24)
        .overlay(
            shape.strokeBorder(
                LinearGradient(
                    colors: [
                        ruleColor.opacity(isDark ? 0.48 : 0.36),
                        Color.white.opacity(isDark ? 0.16 : 0.55),
                        t.hairline
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 1.0
            )
        )
        .shadow(color: Color.black.opacity(isDark ? 0.38 : 0.14), radius: 22, x: 0, y: 10)
    }
}

private struct TrianglePointerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - 9B. Native iOS Cylindrical Drum Wheel Surah, Verse & Juz Scroller (Search & Jump)

struct QuranIOSWheelJumpNavigator: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Namespace private var wheelModeNamespace

    var initialSurah: Int? = nil
    var initialAyah: Int? = nil
    var initialJuz: Int? = nil
    var showsOuterCard: Bool = true
    let onJump: (Int, Int) -> Void

    @State private var jumpScope: BrowseMode = .surah
    @State private var wheelSurah: Int = 1
    @State private var wheelAyah: Int = 1
    @State private var wheelJuz: Int = 1
    @State private var didSeedInitial: Bool = false

    private var selectedSurahObj: Surah? {
        repository.surah(wheelSurah)
    }

    private var maxAyahCount: Int {
        max(1, selectedSurahObj?.ayahCount ?? 7)
    }

    private var clampedAyah: Int {
        min(maxAyahCount, max(1, wheelAyah))
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        let core = VStack(alignment: .leading, spacing: 12) {
            // Header Row: Section Title + [ Surah | Juz ] Segmented Glass Track
            HStack(spacing: 10) {
                Text(
                    L.m(
                        lang,
                        en: "Jump to Surah & Verse",
                        id: "Putar ke Surah & Ayat",
                        nl: "Scroll naar Soera & vers",
                        fr: "Aller à Sourate & Verset",
                        de: "Zu Sure & Vers drehen",
                        zh: "滚轮跳转章与节",
                        ja: "ホイールで章・節へ移動"
                    )
                )
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(t.secondaryInk)

                Spacer()

                QuranSegmentedPillTrack {
                    ForEach(BrowseMode.allCases) { item in
                        let selected = (jumpScope == item)
                        Button {
                            QuranHaptics.selection()
                            quranDismissKeyboard()
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                jumpScope = item
                            }
                        } label: {
                            Text(item.title(for: lang))
                                .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                .padding(.horizontal, 14)
                                .frame(height: 28)
                                .modifier(ActiveGlassPillModifier(isActive: selected, id: "wheelJumpScopeSeg", namespace: wheelModeNamespace))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .fixedSize()
            }

            if jumpScope == .surah {
                // Dual Side-by-Side iOS Cylindrical Wheel Drums: [ Surah 1..114 | Verse 1..N ]
                HStack(spacing: 0) {
                    Picker(
                        L.m(lang, en: "Surah", id: "Surah", nl: "Soera", fr: "Sourate", de: "Sure", zh: "章", ja: "章"),
                        selection: $wheelSurah
                    ) {
                        ForEach(repository.surahs) { s in
                            let sTitle = store.isTranslationOnlyActive ? s.meaning(for: lang) : s.name
                            Text("\(s.number). \(sTitle)")
                                .font(.system(size: 14.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                                .tag(s.number)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(maxWidth: .infinity)
                    .frame(height: 142)
                    .clipped()

                    Rectangle()
                        .fill(t.hairline)
                        .frame(width: 0.75, height: 88)

                    Picker(
                        L.verse(lang),
                        selection: $wheelAyah
                    ) {
                        ForEach(1...maxAyahCount, id: \.self) { n in
                            Text("\(L.verse(lang)) \(n)")
                                .font(.system(size: 14, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                                .tag(n)
                        }
                    }
                    .pickerStyle(.wheel)
                    .id("wheel-ayah-\(wheelSurah)-\(maxAyahCount)")
                    .frame(width: 114)
                    .frame(height: 142)
                    .clipped()
                }
                .padding(.horizontal, 4)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(t.insetSurface.opacity(0.62))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(t.hairline, lineWidth: 0.75)
                        )
                )
                .onChange(of: wheelSurah) { _, nextS in
                    let nextMax = max(1, repository.surah(nextS)?.ayahCount ?? 7)
                    if wheelAyah > nextMax {
                        wheelAyah = nextMax
                    } else if wheelAyah < 1 {
                        wheelAyah = 1
                    }
                }

                // Selected Coordinate Summary + Prominent Liquid Glass Open Pill
                HStack(spacing: 10) {
                    QuranRubElHizbBadge(number: wheelSurah, size: 32, highlighted: true)

                    VStack(alignment: .leading, spacing: 1.5) {
                        HStack(spacing: 6) {
                            Text(store.isTranslationOnlyActive ? (selectedSurahObj?.meaning(for: lang) ?? "The Opening") : (selectedSurahObj?.name ?? "Al-Fatihah"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)

                            if !store.isTranslationOnlyActive, let arab = selectedSurahObj?.arabicName {
                                Text(arab)
                                    .font(store.arabicFontChoice.swiftUIFont(size: 16.5))
                                    .foregroundStyle(t.accent)
                                    .lineLimit(1)
                            }
                        }

                        Text("\(selectedSurahObj?.meaning(for: lang) ?? "") · \(L.verse(lang)) \(clampedAyah)/\(maxAyahCount)")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                            .contentTransition(.numericText())
                    }

                    Spacer(minLength: 6)

                    Button {
                        QuranHaptics.selection()
                        quranDismissKeyboard()
                        onJump(wheelSurah, clampedAyah)
                    } label: {
                        HStack(spacing: 5.5) {
                            Text("\(L.openLabel(lang)) \(wheelSurah):\(clampedAyah)")
                                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                .lineLimit(1)
                            QuranRoundedIcon(glyph: .chevronRight, size: 10.5, strokeWidth: 2.1)
                        }
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .contentShape(Capsule(style: .continuous))
                        .quranGlassCapsule(prominentTint: t.accent.opacity(0.18), interactive: true)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                // Full-Width iOS Cylindrical Juz Wheel (1..30)
                let juzList = repository.juzSummaries
                let activeJuzInfo = juzList.first(where: { $0.juz == wheelJuz })

                Picker("Juz", selection: $wheelJuz) {
                    ForEach(juzList) { j in
                        let startName = store.isTranslationOnlyActive
                            ? (repository.surah(j.startSurahNumber)?.meaning(for: lang) ?? j.startSurahName)
                            : j.startSurahName
                        Text("Juz \(j.juz)  ·  \(startName) \(j.startSurahNumber):\(j.startAyahNumber)")
                            .font(.system(size: 14.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                            .tag(j.juz)
                    }
                }
                .pickerStyle(.wheel)
                .frame(maxWidth: .infinity)
                .frame(height: 142)
                .clipped()
                .padding(.horizontal, 6)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(t.insetSurface.opacity(0.62))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(t.hairline, lineWidth: 0.75)
                        )
                )

                HStack(spacing: 10) {
                    QuranSurahMedallionBadge(number: wheelJuz, size: 32, isHighlighted: true, isPlaying: false)

                    VStack(alignment: .leading, spacing: 1.5) {
                        Text("Juz \(wheelJuz)")
                            .font(.system(size: 14.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.primaryInk)
                        if let info = activeJuzInfo {
                            Text("\(info.startSurahName) \(info.startSurahNumber):\(info.startAyahNumber) · \(L.pageShort(lang)) \(info.startPage)")
                                .font(.system(size: 11.5).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 6)

                    Button {
                        QuranHaptics.selection()
                        quranDismissKeyboard()
                        if let info = activeJuzInfo {
                            onJump(info.startSurahNumber, info.startAyahNumber)
                        } else {
                            onJump(1, 1)
                        }
                    } label: {
                        HStack(spacing: 5.5) {
                            Text("\(L.openLabel(lang)) Juz \(wheelJuz)")
                                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                .lineLimit(1)
                            QuranRoundedIcon(glyph: .chevronRight, size: 10.5, strokeWidth: 2.1)
                        }
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .contentShape(Capsule(style: .continuous))
                        .quranGlassCapsule(prominentTint: t.accent.opacity(0.18), interactive: true)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .onAppear {
            guard !didSeedInitial else { return }
            didSeedInitial = true
            let spot = store.activeReaderLiveSpot ?? store.lastRead
            let sSeed = initialSurah ?? spot?.surahNumber ?? 1
            let maxA = max(1, repository.surah(sSeed)?.ayahCount ?? 7)
            wheelSurah = max(1, min(114, sSeed))
            wheelAyah = max(1, min(maxA, initialAyah ?? spot?.ayahNumber ?? 1))
            wheelJuz = max(1, min(30, initialJuz ?? spot?.juz ?? 1))
        }

        if showsOuterCard {
            core
                .padding(14)
                .quranEditorialSurface(cornerRadius: 20)
        } else {
            core
        }
    }
}

// MARK: - 10. Dedicated Editorial Tafsir Reader Drawer (Verse-by-Verse Wheel Stepping + Multi-Edition + Journal Link + Full-Surah Mode!)

struct TafsirReaderSheet: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var tafsirEditionNamespace

    let surah: Surah
    let initialAyahNumber: Int
    var onOpenInSurahMode: ((Int) -> Void)? = nil

    @State private var currentAyahNumber: Int
    @State private var activeEdition: TafsirEdition = .ibnKathir
    @State private var showArabicVerse: Bool = true
    @State private var showVerseWheelPicker: Bool = false
    @State private var payload: TafsirPayload? = nil
    @State private var didSeed: Bool = false

    init(surah: Surah, initialAyahNumber: Int, onOpenInSurahMode: ((Int) -> Void)? = nil) {
        self.surah = surah
        self.initialAyahNumber = initialAyahNumber
        self.onOpenInSurahMode = onOpenInSurahMode
        _currentAyahNumber = State(initialValue: min(max(1, initialAyahNumber), max(1, surah.ayahCount)))
    }

    private var currentAyah: Ayah? {
        guard currentAyahNumber >= 1 && currentAyahNumber <= surah.ayahs.count else { return surah.ayahs.first }
        return surah.ayahs[currentAyahNumber - 1]
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isLoading = tafsir.isLoading(edition: activeEdition, surah: surah.number, ayah: currentAyahNumber)
        let surahTitle = store.isTranslationOnlyActive ? surah.meaning(for: lang) : surah.name

        let editions = TafsirEdition.selectableEditions

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: "\(L.tafsirTitle(lang)) · \(surahTitle)",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                // Row 1: Full-Bleed Edge-to-Edge Unclipped Horizontal Tafsir Edition Scroller
                ScrollViewReader { edProxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(editions) { ed in
                                drawerEditionButton(ed, tokens: t, lang: lang) {
                                    withAnimation(QuranLiquidSpring.morph) {
                                        edProxy.scrollTo("drawer-ed-\(ed.id)", anchor: .center)
                                    }
                                }
                                .id("drawer-ed-\(ed.id)")
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 4)
                    }
                    .padding(.horizontal, -20)
                    .onAppear {
                        DispatchQueue.main.async {
                            edProxy.scrollTo("drawer-ed-\(activeEdition.id)", anchor: .center)
                        }
                    }
                }

                // Row 2: Single iOS Drum Wheel Verse Jump Scroller (Zero duplicate stepper/font buttons)
                if surah.ayahCount > 1 {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            showVerseWheelPicker.toggle()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text("\(L.verse(lang)) \(currentAyahNumber) / \(surah.ayahCount)")
                                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                                .contentTransition(.numericText())

                            Spacer()

                            QuranRoundedIcon(glyph: .chevronDown, size: 10.5, strokeWidth: 2.0)
                                .foregroundStyle(t.accent)
                                .rotationEffect(.degrees(showVerseWheelPicker ? 180 : 0))
                        }
                        .padding(.horizontal, 14)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(
                            showVerseWheelPicker ? t.accent.opacity(0.14) : t.insetSurface,
                            in: Capsule(style: .continuous)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(showVerseWheelPicker ? t.accent.opacity(0.30) : t.hairline, lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(.plain)

                    if showVerseWheelPicker {
                        Picker(L.verse(lang), selection: $currentAyahNumber) {
                            ForEach(1...surah.ayahCount, id: \.self) { vNum in
                                Text("\(L.verse(lang)) \(vNum)")
                                    .font(.system(size: 15, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                                    .tag(vNum)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(maxWidth: .infinity)
                        .frame(height: 142)
                        .clipped()
                        .quranEditorialSurface(cornerRadius: 18)
                        .transition(QuranTransition.glassExpandTop)
                    }
                }

                // Compact Collapsible Verse Reference Card
                if let ayah = currentAyah {
                    VStack(alignment: .leading, spacing: 9) {
                        Button {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.morph) {
                                showArabicVerse.toggle()
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Capsule()
                                    .fill(t.accent)
                                    .frame(width: 3, height: 14)

                                Text("QS. \(surahTitle) · \(surah.number):\(ayah.number) · Juz \(ayah.juz)")
                                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)

                                Spacer()

                                Image(systemName: showArabicVerse ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                            }
                        }
                        .buttonStyle(.plain)

                        if showArabicVerse {
                            if !store.isTranslationOnlyActive {
                                QuranArabicText(
                                    text: ayah.arabic + " " + ayah.ornateMarker,
                                    font: store.arabicFontChoice.swiftUIFont(size: 23),
                                    color: t.primaryInk,
                                    lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8)
                                )
                            }

                            Text(ayah.translation(for: lang))
                                .font(.system(size: 13))
                                .foregroundStyle(t.secondaryInk)
                                .lineSpacing(3.8)
                        }
                    }
                    .padding(14)
                    .quranEditorialSurface(cornerRadius: 18)
                }

                // Commentary Paragraphs Body
                if let data = payload, data.edition == activeEdition, data.ayahNumber == currentAyahNumber {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text(activeEdition.fullTitle(for: lang))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Spacer()
                            Text("\(L.verse(lang)) \(currentAyahNumber) / \(surah.ayahCount)")
                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }

                        Divider().overlay(t.hairline)

                        ForEach(Array(data.paragraphs.enumerated()), id: \.offset) { idx, para in
                            HStack(alignment: .top, spacing: 10) {
                                if idx == 0 {
                                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                                        .fill(t.accent.opacity(0.45))
                                        .frame(width: 2.5)
                                        .padding(.vertical, 3)
                                }
                                Text(para)
                                    .font(.system(size: store.tafsirFontSize))
                                    .foregroundStyle(t.primaryInk.opacity(0.95))
                                    .lineSpacing(6.4)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .textSelection(.enabled)
                            }
                        }

                        Divider().overlay(t.hairline)

                        Button {
                            QuranHaptics.selection()
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                                store.showSourcesSheet = true
                            }
                        } label: {
                            HStack(alignment: .top, spacing: 7) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 11.5, weight: .regular))
                                    .foregroundStyle(t.secondaryInk.opacity(0.75))
                                    .padding(.top, 1.5)
                                Text(L.tafsirSourceNote(lang, activeEdition.fullTitle(for: lang)))
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineSpacing(2.6)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 4)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.55))
                                    .padding(.top, 3)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(18)
                    .quranEditorialSurface(cornerRadius: 20)

                    // Full-Width Unclipped Action Footer: [ Save to Journal | Copy ] + Optional [ Full Surah Tafsir View ]
                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            if let ayah = currentAyah {
                                Button {
                                    let excerpt = "\(activeEdition.fullTitle(for: lang)) (\(surah.name) \(surah.number):\(currentAyahNumber)):\n\(data.rawText)"
                                    QuranHaptics.selection()
                                    dismiss()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                                        store.startNoteWithQuote(surah: surah, ayah: ayah, tafsirExcerpt: excerpt)
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        QuranRoundedIcon(glyph: .notePen, size: 13, strokeWidth: 1.75)
                                        Text(
                                            L.m(
                                                lang,
                                                en: "Save to Journal",
                                                id: "Catat ke Jurnal",
                                                nl: "Naar dagboek",
                                                fr: "Noter au journal",
                                                de: "Ins Journal",
                                                zh: "记入笔记",
                                                ja: "ジャーナルへ"
                                            )
                                        )
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.82)
                                    }
                                    .foregroundStyle(t.primaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .quranEditorialSurface(cornerRadius: 999)
                                }
                                .buttonStyle(.plain)
                            }

                            Button {
                                UIPasteboard.general.string = "\(surah.name) \(surah.number):\(currentAyahNumber) — \(activeEdition.fullTitle(for: lang))\n\n\(data.rawText)"
                                QuranHaptics.success()
                                store.showToast(L.tafsirCopiedToast(lang))
                            } label: {
                                HStack(spacing: 6) {
                                    QuranRoundedIcon(glyph: .copyStack, size: 13, strokeWidth: 1.75)
                                    Text(L.tafsirCopy(lang))
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.82)
                                }
                                .foregroundStyle(t.primaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .quranEditorialSurface(cornerRadius: 999)
                            }
                            .buttonStyle(.plain)
                        }

                        if let onOpenInSurahMode {
                            Button {
                                QuranHaptics.selection()
                                let targetAyah = currentAyahNumber
                                dismiss()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
                                    onOpenInSurahMode(targetAyah)
                                }
                            } label: {
                                HStack(spacing: 7) {
                                    QuranRoundedIcon(glyph: .tafsirBook, size: 13.5, strokeWidth: 1.78)
                                    Text(
                                        L.m(
                                            lang,
                                            en: "Open Full Surah Tafsir Page",
                                            id: "Buka Mode Halaman Tafsir Surah",
                                            nl: "Open volledige Soera-tafsir",
                                            fr: "Ouvrir le Tafsir pleine page",
                                            de: "Suren-Tafsir als Seite öffnen",
                                            zh: "在章内全屏打开经注模式",
                                            ja: "章内タフスィール画面で開く"
                                        )
                                    )
                                    .font(.system(size: 13, weight: .semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                }
                                .foregroundStyle(t.primaryButtonLabel)
                                .frame(maxWidth: .infinity)
                                .frame(height: 42)
                                .background(t.accent, in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else if isLoading {
                    VStack(spacing: 12) {
                        ProgressView().tint(t.accent)
                        Text(L.tafsirLoading(lang))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 48)
                    .quranEditorialSurface(cornerRadius: 20)
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "icloud.and.arrow.down")
                            .font(.system(size: 24))
                            .foregroundStyle(t.secondaryInk.opacity(0.65))
                        Text(L.tafsirOfflineTitle(lang))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text(L.tafsirOfflineHint(lang))
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                        QuranPrimaryPill(title: L.tafsirRetry(lang)) {
                            QuranHaptics.light()
                            loadCurrent(force: true)
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36)
                    .quranEditorialSurface(cornerRadius: 20)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 18)
        }
        .onAppear {
            guard !didSeed else { return }
            didSeed = true
            activeEdition = store.selectedTafsirEdition.resolved(for: store.language)
            loadCurrent(force: false)
        }
        .onChange(of: currentAyahNumber) { _, _ in
            QuranHaptics.selection()
            loadCurrent(force: false)
        }
    }

    private func drawerEditionButton(
        _ ed: TafsirEdition,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        onScrolledToCenter: @escaping () -> Void
    ) -> some View {
        let selected = (activeEdition == ed)
        return Button {
            QuranHaptics.selection()
            withAnimation(QuranLiquidSpring.islandMorph) {
                activeEdition = ed
            }
            store.selectedTafsirEdition = ed
            onScrolledToCenter()
            loadCurrent(force: false)
        } label: {
            HStack(spacing: 5.5) {
                Text(ed.shortTitle(for: lang))
                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                    .fixedSize(horizontal: true, vertical: false)
                Text(ed.languageBadge)
                    .font(.system(size: 9.5, weight: .bold))
                    .opacity(selected ? 0.88 : 0.56)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk)
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background {
                if selected {
                    Capsule(style: .continuous)
                        .fill(t.accent)
                        .matchedGeometryEffect(id: "tafsirDrawerEdPill", in: tafsirEditionNamespace)
                } else {
                    Capsule(style: .continuous)
                        .fill(t.insetSurface)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(t.hairline, lineWidth: 0.75)
                        )
                }
            }
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func loadCurrent(force: Bool) {
        let ed = activeEdition
        let lang = store.language
        let aNum = currentAyahNumber
        if !force, let hit = tafsir.cached(edition: ed, language: lang, surah: surah.number, ayah: aNum) {
            payload = hit
            return
        }
        payload = nil
        Task {
            if let fetched = await tafsir.load(edition: ed, language: lang, surah: surah.number, ayah: aNum, forceRefresh: force),
               aNum == currentAyahNumber, ed == activeEdition {
                payload = fetched
            }
        }
    }
}

// MARK: - 11. Clean Editorial Text Sources & Scholarly Note Drawer (Zero Clipart / Zero AI-Template Styling)

struct QuranSourcesDisclaimerSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.sourcesDisclaimerRow(lang),
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                // Clean Editorial Specification Table (No flashy icons, pure typographic hierarchy)
                VStack(spacing: 0) {
                    colophonRow(
                        label: L.m(lang, en: "Mushaf Script", id: "Teks Mushaf", nl: "Mushaf-schrift", fr: "Texte du Mushaf", de: "Mushaf-Schrift", zh: "奥斯曼定本经文", ja: "ムスハフ本文"),
                        edition: "Rasm Uthmani · 114 Surahs · 6,236 Ayahs",
                        archive: "Tanzil Project · King Fahd Complex",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: "Bahasa Indonesia",
                        edition: "Al-Qur'an dan Terjemahannya & Tafsir Tahlili",
                        archive: "LPMQ Kementerian Agama RI",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: "English",
                        edition: "Saheeh International",
                        archive: "Abul-Qasim Publishing · AlQuran Cloud",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: "Nederlands (Dutch)",
                        edition: "De Edele Koran — Sofian S. Siregar",
                        archive: "Stichting ICCN · King Fahd Complex",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: "Français (French)",
                        edition: "Le Saint Coran — Muhammad Hamidullah",
                        archive: "Complexe du Roi Fahd, Médine",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: "Deutsch (German)",
                        edition: "Der edle Qur'an — Frank Bubenheim & Nadeem Elyas",
                        archive: "König-Fahd-Komplex, Medina",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: "中文 (Chinese)",
                        edition: "《古兰经》马坚译本 (Ma Jian)",
                        archive: "中国社会科学出版社 · 法赫德国王古兰经印制局",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: "日本語 (Japanese)",
                        edition: "『聖クルアーン』三田了一訳 (Ryoichi Mita)",
                        archive: "宗教法人日本ムスリム協会 (JMA)",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: L.m(lang, en: "Classical Tafsir", id: "Kitab Tafsir", nl: "Klassieke Tafsir", fr: "Tafsir classique", de: "Klassischer Tafsir", zh: "经典经注", ja: "古典タフスィール"),
                        edition: "Ibn Kathir · Al-Jalalayn · Ma'ariful Qur'an · Kemenag",
                        archive: "Quran.com v4 · Open Tafsir Library",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    colophonRow(
                        label: L.m(lang, en: "Adhkar & Audio", id: "Dzikir & Audio", nl: "Adhkar & Audio", fr: "Adhkar & Audio", de: "Adhkar & Audio", zh: "赞念与诵读音频", ja: "ズィクル・朗誦音声"),
                        edition: "Hisnul Muslim · Murattal Recitations",
                        archive: "EveryAyah.com · Quran.com Audio",
                        tokens: t
                    )
                }
                .quranEditorialSurface(cornerRadius: 18)

                // Quiet, dignified editorial note
                VStack(alignment: .leading, spacing: 7) {
                    Text(L.m(lang, en: "Reader Note", id: "Catatan Pembaca", nl: "Noot voor de lezer", fr: "Note au lecteur", de: "Hinweis für Leser", zh: "读者说明", ja: "ご利用にあたって"))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                    Text(
                        L.m(
                            lang,
                            en: "All Qur'an script, translations, tafsir, and adhkar are displayed verbatim from their original scholarly sources without alteration. As an independent reading tool rather than an official tashih or fatwa body, we encourage consulting a certified printed Mushaf and qualified teachers (ulama / ustadz) for recitation (talaqqi) and religious rulings (fiqh).",
                            id: "Seluruh teks Arab Al-Qur'an, terjemahan, tafsir, dan dzikir ditampilkan sesuai naskah sumbernya tanpa pengubahan. Aplikasi ini dibuat sebagai pendamping baca harian independen, bukan lembaga fatwa atau instansi tashih resmi. Untuk bimbingan bacaan (talaqqi) dan hukum fikih, silakan merujuk pada mushaf cetak bertashih resmi serta guru atau ustadz/ulama.",
                            nl: "Alle Koranteksten, vertalingen, tafsir en adhkar worden ongewijzigd weergegeven uit hun oorspronkelijke wetenschappelijke bronnen. Raadpleeg een gecertificeerde gedrukte Mushaf en bevoegde geleerden (ulama) voor recitatie (talaqqi) en religieuze oordelen (fiqh).",
                            fr: "L’ensemble du texte coranique, des traductions, du tafsir et des adhkar est reproduit fidèlement à partir de ses sources académiques officielles. Pour l’apprentissage de la récitation (talaqqi) et les avis juridiques (fiqh), veuillez consulter un Mushaf certifié et des savants qualifiés.",
                            de: "Alle Qur'an-Texte, Übersetzungen, Tafsir und Adhkar werden wortgetreu aus ihren wissenschaftlichen Originalquellen wiedergegeben. Für Rezitationsunterricht (Talaqqi) und Rechtsfragen (Fiqh) konsultieren Sie bitte einen zertifizierten Mushaf und qualifizierte Gelehrte.",
                            zh: "本应用内所有古兰经原文、译本、经注及赞词均原样引自权威学术与官方出版源，未作任何改动。本应用为独立日常阅读工具，有关诵读口授（Talaqqi）与教法判例（Fiqh），请以权威印刷定本为准并咨询专业学者。",
                            ja: "すべてのクルアーン本文、翻訳、タフスィール、およびズィクルは、原典の学術・公認資料から改変なくそのまま掲載しています。朗誦の指導（タラッキー）や法学上の判断（フィクフ）については、公認の印刷ムスハフおよび専門の学者をご参照ください。"
                        )
                    )
                    .font(.system(size: 12.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(3.8)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .quranEditorialSurface(cornerRadius: 16)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 18)
        }
    }

    private func colophonRow(
        label: String,
        edition: String,
        archive: String,
        tokens t: QuranThemeTokens
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                Spacer(minLength: 8)
                Text(archive)
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.72))
                    .lineLimit(1)
            }

            Text(edition)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(t.primaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12.5)
    }
}
