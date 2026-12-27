import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass
import QuartzCore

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
private func smartAudioGlassContainer<Content: View>(spacing: CGFloat = 6, @ViewBuilder content: () -> Content) -> some View {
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

/// Clean Native Liquid Glass Circular Play / Pause Orb (Zero Slide-to-Stop Track):
/// - Quick tap: plays or pauses recitation (`onTap`).
/// - Long-press context menu when `canSlideToStop` is true: offers Play/Pause and destructive Stop Recitation (`onStop`).
struct QuranHoldSlideToStopPlayOrb: View {
    @Environment(\.quranTheme) private var theme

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

    @ViewBuilder
    private func applyOrbGlass<V: View>(_ view: V) -> some View {
        if usesMatchedGlassID {
            view.modifier(GlobalDockGlassOrbModifier(glassID: orbGlassID, namespace: namespace))
        } else {
            view.quranGlassOrb(interactive: true)
        }
    }

    var body: some View {
        let t = theme.tokens
        let orbButton = Button(action: onTap) {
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
        }
        .buttonStyle(.plain)
        .frame(width: orbSize, height: orbSize)
        .accessibilityLabel(L.playRecitation(language))

        if canSlideToStop {
            orbButton
                .contentShape(.contextMenuPreview, Circle())
                .contextMenu {
                    Button {
                        QuranHaptics.light()
                        onTap()
                    } label: {
                        Label(
                            isPlaying
                                ? L.m(language, en: "Pause", id: "Jeda", nl: "Pauzeer", fr: "Pause", de: "Pause", zh: "暂停", ja: "一時停止")
                                : L.m(language, en: "Play", id: "Putar", nl: "Speel af", fr: "Lire", de: "Abspielen", zh: "播放", ja: "再生"),
                            systemImage: isPlaying ? "pause.fill" : "play.fill"
                        )
                    }

                    Button(role: .destructive) {
                        QuranHaptics.light()
                        onStop()
                    } label: {
                        Label(
                            L.m(language, en: "Stop Recitation", id: "Hentikan Audio", nl: "Stop recitatie", fr: "Arrêter la récitation", de: "Rezitation stoppen", zh: "停止诵读", ja: "朗誦を停止"),
                            systemImage: "stop.circle"
                        )
                    }
                }
        } else {
            orbButton
        }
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

    @ViewBuilder
    private func wrapRowGlassContainer<Content: View>(spacing: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        if usesMatchedGlassID && wrapsInOwnGlassContainer {
            smartAudioGlassContainer(spacing: max(4, spacing - 2)) {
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
        let rowSpacing: CGFloat = 8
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
                    HStack(alignment: .center, spacing: rowSpacing) {
                        // 1. Single Persistent Native Liquid Glass Pillbar (interior morphs with .blurReplace; outer glass never flashes!)
                        applyRowCapsuleGlass(
                            ZStack {
                                if let activeNotice {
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
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                                    .allowsHitTesting(false)
                                    .transition(AnyTransition(.blurReplace))
                                } else if showAudioText, let lyricAyahObj {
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
                                                appliesGlassChrome: false,
                                                chapterSurahNumber: sNum,
                                                currentChapterAyahNumber: aNum,
                                                isPlayingBismillahPrelude: isBismillah
                                            )
                                        }
                                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                                        .contentShape(Capsule(style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                    .transition(AnyTransition(.blurReplace))
                                } else {
                                    pausedOrTrackInfoInterior(
                                        surahNumber: sNum,
                                        ayahNumber: aNum,
                                        surahName: surahName,
                                        isBismillah: isBismillah,
                                        tokens: t,
                                        lang: lang
                                    )
                                    .transition(AnyTransition(.blurReplace))
                                }
                            }
                            .frame(width: pillExactWidth, height: barHeight)
                            .frame(maxWidth: pillExactWidth == nil ? .infinity : nil)
                            .clipShape(Capsule(style: .continuous))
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

                        // 2. Strictly Separated Circular Native Liquid Glass Play / Pause Orb (100% Sejajar!)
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
                .frame(height: barHeight)
                .quranGlassCapsule(interactive: false)
                .allowsHitTesting(false)
                .transition(
                    .asymmetric(
                        insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .bottom)),
                        removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.92, anchor: .bottom))
                    )
                )
            }
        }
    }

    private func pausedOrTrackInfoInterior(
        surahNumber: Int,
        ayahNumber: Int,
        surahName: String,
        isBismillah: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let dlProg = audio.surahActiveDownloadProgress(surahNumber)
        let isOffline = audio.isSurahDownloaded(surahNumber)
        let titleText: String = isBismillah
            ? "\(surahName) · \(L.bismillahShortLabel(lang))"
            : (isCompactInline ? "\(surahName) · \(ayahNumber)" : "\(surahName) · \(L.verse(lang)) \(ayahNumber)")

        return HStack(spacing: isCompactInline ? 7 : 9) {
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

                        if !isCompactInline {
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
                        }
                    }
                    Spacer(minLength: 2)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 2) {
                if !isCompactInline {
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
                            .frame(width: isCompactInline ? 26 : 28, height: 30)
                    }
                    .quranLiquidPress(intensity: 1.05)
                    .transition(.opacity.combined(with: .scale(scale: 0.78)))
                }
            }
            .animation(QuranLiquidSpring.morph, value: audio.isPlaying)
        }
        .padding(.leading, isCompactInline ? 9 : 10)
        .padding(.trailing, isCompactInline ? 8 : 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 1B. Genuine Native iOS 26 / 27 Apple Music `tabViewBottomAccessory` (Root 4-Tab Navbar Only — Zero Lag, Integrated Play/Pause)

#if compiler(>=6.2)
@available(iOS 26.1, *)
struct QuranNativeTabBottomAccessoryView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let isInline = (placement == .inline)

        GeometryReader { proxy in
            let capH = max(38.0, proxy.size.height)
            let triggerSize: CGFloat = isInline ? 34.0 : 36.0
            let trailingPad: CGFloat = isInline ? 6.0 : 8.0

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
                                let isAccessoryActivelyVisible = !chrome.isTabBarHidden
                                    && chrome.activeDrawerCount == 0
                                    && scenePhase == .active
                                ReaderActiveWordSyncScope(wordSync: audio.wordSync, isEnabled: isAccessoryActivelyVisible) { liveWordPos in
                                    QuranLiveWordGlossBar(
                                        surahNumber: lyricSurahNum,
                                        ayah: lyricAyahObj,
                                        activeWordPosition: liveWordPos,
                                        scrubber: audio.scrubber,
                                        mode: store.audioLyricBarMode,
                                        language: lang,
                                        barHeight: capH,
                                        isCompactInline: isInline,
                                        appliesGlassChrome: false,
                                        chapterSurahNumber: sNum,
                                        currentChapterAyahNumber: aNum,
                                        isPlayingBismillahPrelude: isBismillah,
                                        isHostedInRootTabAccessory: true
                                    )
                                }
                                // Asymmetric inset: full leading width on the left, clean clearance only before the trailing Play/Pause button!
                                .padding(.leading, isInline ? 4.0 : 6.0)
                                .padding(.trailing, triggerSize + trailingPad + 3.0)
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
                                // Reserve trailing space for the integrated Play/Pause circle button
                                .padding(.trailing, triggerSize + trailingPad + 2.0)
                            }
                            .padding(.leading, isInline ? 8 : 11)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                        }
                    }

                    // 2. Clean Integrated Trailing Circular Play / Pause Button (Zero Slide-to-Stop!)
                    HStack(spacing: 0) {
                        Spacer(minLength: 0)

                        Button {
                            QuranHaptics.light()
                            audio.togglePlayPause()
                        } label: {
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
                            .contentShape(Circle())
                        }
                        .quranLiquidPress(intensity: 1.12)
                        .contextMenu {
                            Button {
                                QuranHaptics.light()
                                audio.togglePlayPause()
                            } label: {
                                Label(
                                    audio.isPlaying
                                        ? L.m(lang, en: "Pause", id: "Jeda", nl: "Pauzeer", fr: "Pause", de: "Pause", zh: "暂停", ja: "一時停止")
                                        : L.m(lang, en: "Play", id: "Putar", nl: "Speel af", fr: "Lire", de: "Abspielen", zh: "播放", ja: "再生"),
                                    systemImage: audio.isPlaying ? "pause.fill" : "play.fill"
                                )
                            }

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
                        .padding(.trailing, trailingPad)
                        .accessibilityLabel(L.playRecitation(lang))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(QuranLiquidSpring.islandMorph, value: showAudioText)
                .animation(QuranLiquidSpring.islandMorph, value: audio.isPlaying)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            QuranChromeOrchestrator.shared.setAccessoryState(mounted: true, inline: isInline)
        }
        .onChange(of: isInline) { _, nextInline in
            QuranChromeOrchestrator.shared.setAccessoryState(mounted: true, inline: nextInline)
        }
        .onDisappear {
            QuranChromeOrchestrator.shared.setAccessoryState(mounted: false, inline: false)
        }
    }
}
#endif

// MARK: - 1C. Native Liquid Glass Smart Audio Bar for Pushed Subpages & iPad (Separated Circular Play/Pause Orb, 22pt Home Indicator Clearance)

/// Active ONLY on pushed non-Reader, non-JournalEditor subpages (plus iPad / < iOS 26.1 fallback):
/// - Strictly separated `[ Centered Per-Word Audio Pillbar (46pt) ]` + `[ ● Circular Play/Pause Orb (46×46) ]`
/// - Rests `22pt` above the physical bottom bezel (`9pt` clean breathing room above the iPhone Home Indicator!).
struct GlobalSmartAudioDockOverlay: View {
    @EnvironmentObject private var store: QuranStore
    @ObservedObject private var homeAudio = QuranHomeAudioState.shared
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared
    @Namespace private var subpageAudioDockNS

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

    private var subpageBottomOffset: CGFloat {
        let raw = QuranDeviceMetrics.rawBottomInset
        return raw > 0 ? max(21, raw - 12) : 12
    }

    var body: some View {
        let hasBlockingFullscreen = !store.hasCompletedOnboarding
            || store.activeSpecialOccasionOverlay != nil
            || store.showRamadanWelcomeOverlay
            || store.showNewNoteEditor
        // Strictly active ONLY on pushed non-Reader, non-JournalEditor subpages (plus iPad / < iOS 26.1 fallback) — ZERO duplicate bars!
        let shouldShowSubpageDock = (!usesNativePhoneBottomAccessory || store.isInsideFullSubscreen)
            && !hasBlockingFullscreen
            && !store.isInsideSurahReader
            && !store.isEditingJournalNote
            && !chrome.isKeyboardVisible
            && chrome.activeDrawerCount == 0
            && homeAudio.hasActiveTrack

        VStack(spacing: 0) {
            Spacer(minLength: 0)

            if shouldShowSubpageDock {
                smartAudioGlassContainer(spacing: 6) {
                    SmartAudioLiquidRow(
                        namespace: subpageAudioDockNS,
                        pillGlassID: "subpage-smart-audio-pill",
                        orbGlassID: "subpage-smart-audio-orb",
                        barHeight: 46,
                        isCompactInline: chrome.isSubpageDockCompact,
                        activeNotice: nil,
                        isSavedCheck: false,
                        usesMatchedGlassID: true,
                        wrapsInOwnGlassContainer: false
                    )
                }
                .frame(maxWidth: QuranDeviceMetrics.floatingDockMaxWidth)
                .padding(.horizontal, 18)
                .padding(.bottom, subpageBottomOffset)
                .transition(
                    .asymmetric(
                        insertion: AnyTransition(.blurReplace)
                            .combined(with: .scale(scale: 0.94, anchor: .bottom)),
                        removal: AnyTransition(.blurReplace)
                            .combined(with: .scale(scale: 0.95, anchor: .bottom))
                    )
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .animation(QuranLiquidSpring.islandMorph, value: shouldShowSubpageDock)
        .ignoresSafeArea(.container, edges: .bottom)
    }
}

/// Smart Audio Text Bar inside Journal Note Editor (`NativeJournalEditorView`):
/// Shares the parent `editorGlassContainer` so expanding/collapsing writing tools morphs natively via `.glassEffectTransition(.matchedGeometry)`!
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
            isSavedCheck: false,
            wrapsInOwnGlassContainer: false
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

// MARK: - 2. Theme Atelier Full Page (Native iOS 26 / 27 Full-Screen Pushed Page with Live Preview Stage)

struct ThemeAtelierPageView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss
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

    @ViewBuilder
    private func headerGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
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
        let useLabel = L.m(lang, en: "Use", id: "Pilih", nl: "Kies", fr: "Choisir", de: "Wählen", zh: "使用", ja: "設定")

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 15) {
                    // Crystal-Clear Live Theme Preview Stage
                    liveThemePreviewStage(edition: stagedTheme, isDark: isDark, lang: lang)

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
                                .frame(height: 34)
                                .modifier(ActiveGlassPillModifier(isActive: selected, id: "themeModeSeg", namespace: modeNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }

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
                        .padding(.vertical, 2)
                    }
                    .scrollClipDisabled()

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
                }
                .padding(.horizontal, 18)
                .quranSmartBottomClearance(hasNavbar: false)
                .quranAdaptiveCanvasColumn()
            }
            .ignoresSafeArea(edges: .bottom)
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            // Floating Native Liquid Glass Back Orb + Title Capsule + Trailing Use Action
            headerGlassContainer {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.light()
                        revertIfUncommitted()
                        dismiss()
                    } label: {
                        QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.back(lang))

                    Text(L.sheetThemes(lang))
                        .font(.system(size: 15.5, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)

                    Spacer(minLength: 6)

                    Button {
                        commitSelection()
                    } label: {
                        Text(useLabel)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(hasUnsavedSelection ? t.primaryButtonLabel : t.accent)
                            .padding(.horizontal, 16)
                            .frame(height: 40)
                            .background {
                                if hasUnsavedSelection {
                                    Capsule(style: .continuous).fill(t.accent)
                                }
                            }
                            .quranGlassCapsule(
                                prominentTint: hasUnsavedSelection ? t.accent : t.accent.opacity(0.14),
                                interactive: true
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .quranSubpageFloatingHeaderAnchor()
            .quranAdaptiveCanvasColumn()
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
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

                themeRowSwatch(option: option, tokens: et, activeAccent: t.accent, isStaged: isStaged, isDark: isDark)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func liveThemePreviewStage(edition: QuranAppTheme, isDark: Bool, lang: AppLanguage) -> some View {
        let et = edition.previewTokens(isDark: isDark)
        let previewAyah: AttributedString = {
            var part1 = AttributedString("إِنَّآ أَعْطَيْنَٰكَ ")
            part1.foregroundColor = et.primaryInk
            var part2 = AttributedString("ٱلْكَوْثَرَ")
            part2.foregroundColor = et.accent
            return part1 + part2
        }()

        return ZStack {
            QuranThemeHorizonPreview(edition: edition, isDark: isDark, compact: false)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text(edition.title(for: lang))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(et.accent)
                        .padding(.horizontal, 8.5)
                        .frame(height: 20)
                        .background(et.accent.opacity(isDark ? 0.22 : 0.14), in: Capsule())

                    Text("Al-Kawthar · 108:1")
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(et.secondaryInk)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    HStack(spacing: 4.5) {
                        Circle()
                            .fill(et.canvas)
                            .frame(width: 10, height: 10)
                            .overlay(Circle().strokeBorder(et.strongHairline, lineWidth: 0.7))
                        Circle()
                            .fill(et.elevatedSurface)
                            .frame(width: 10, height: 10)
                            .overlay(Circle().strokeBorder(et.strongHairline, lineWidth: 0.7))
                        Circle()
                            .fill(et.accent)
                            .frame(width: 10, height: 10)
                        Circle()
                            .fill(et.softGold)
                            .frame(width: 10, height: 10)
                    }
                    .padding(.horizontal, 6.5)
                    .frame(height: 20)
                    .background(et.insetSurface.opacity(0.88), in: Capsule())
                }

                Text(previewAyah)
                    .font(store.arabicFontChoice.swiftUIFont(size: 20.5))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .environment(\.layoutDirection, .rightToLeft)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(
                    L.m(
                        lang,
                        en: "Indeed, We have granted you Al-Kawthar.",
                        id: "Sungguh, Kami telah memberimu nikmat yang banyak.",
                        nl: "Waarlijk, Wij hebben jou Al-Kawthar geschonken.",
                        fr: "Nous t’avons certes accordé l’Abondance.",
                        de: "Gewiss, Wir haben dir die Fülle gegeben.",
                        zh: "我确已赐你多福。",
                        ja: "本当にわれは、あなたにカウサルを授けた。"
                    )
                )
                .font(.system(size: 11.5))
                .foregroundStyle(et.secondaryInk)
                .lineLimit(1)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 11)
            .background(
                et.elevatedSurface.opacity(isDark ? 0.90 : 0.93),
                in: RoundedRectangle(cornerRadius: 13.5, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13.5, style: .continuous)
                    .strokeBorder(et.hairline, lineWidth: 0.75)
            )
            .shadow(color: Color.black.opacity(isDark ? 0.32 : 0.09), radius: 11, x: 0, y: 4)
            .padding(12)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 130)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(et.strongHairline, lineWidth: 0.9)
        )
    }

    private func themeRowSwatch(
        option: QuranAppTheme,
        tokens et: QuranThemeTokens,
        activeAccent: Color,
        isStaged: Bool,
        isDark: Bool
    ) -> some View {
        ZStack(alignment: .bottomLeading) {
            QuranThemeHorizonPreview(edition: option, isDark: isDark, compact: true)

            HStack(spacing: 5) {
                HStack(spacing: 3) {
                    Circle()
                        .fill(et.accent)
                        .frame(width: 6.5, height: 6.5)
                    Circle()
                        .fill(et.softGold)
                        .frame(width: 6.5, height: 6.5)
                }

                Spacer(minLength: 2)

                Text("آية")
                    .font(store.arabicFontChoice.swiftUIFont(size: 11.5))
                    .foregroundStyle(et.primaryInk)
            }
            .padding(.horizontal, 6)
            .frame(height: 22)
            .background(
                et.elevatedSurface.opacity(isDark ? 0.90 : 0.93),
                in: RoundedRectangle(cornerRadius: 6.5, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                    .strokeBorder(et.hairline, lineWidth: 0.6)
            )
            .padding(4.5)
        }
        .frame(width: 62, height: 42)
        .clipShape(RoundedRectangle(cornerRadius: 10.5, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10.5, style: .continuous)
                .strokeBorder(isStaged ? activeAccent : et.strongHairline, lineWidth: isStaged ? 1.5 : 0.8)
        )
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

// MARK: - 3. Native iOS 26 / 27 Display & Font Drawer ("AA")

private enum UnifiedHifzWheelState: String, Hashable, CaseIterable {
    case off
    case sequential
    case randomCloze
}

struct ReadingSettingsSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var modeNamespace

    private static let arabicSizeOptions: [QuranHorizontalWheelOption<Int>] = (18...44).map {
        QuranHorizontalWheelOption(value: $0, label: "\($0)")
    }

    private static let lineSpacingOptions: [QuranHorizontalWheelOption<Int>] = (4...22).map {
        QuranHorizontalWheelOption(value: $0, label: "\($0)")
    }

    private static let translationSizeOptions: [QuranHorizontalWheelOption<Int>] = (22...39).map { halfSteps in
        let val = Double(halfSteps) * 0.5
        let label = halfSteps % 2 == 0 ? "\(halfSteps / 2)" : String(format: "%.1f", val)
        return QuranHorizontalWheelOption(value: halfSteps, label: label)
    }

    private var isCustomTypographySize: Bool {
        abs(store.arabicFontSize - 22.0) > 0.1
            || abs(store.translationFontSize - 12.5) > 0.1
            || abs(store.arabicLineSpacing - 10.0) > 0.1
    }

    private var arabicSizeIntBinding: Binding<Int> {
        Binding(
            get: { min(44, max(18, Int(store.arabicFontSize.rounded()))) },
            set: { store.arabicFontSize = Double($0) }
        )
    }

    private var lineSpacingIntBinding: Binding<Int> {
        Binding(
            get: { min(22, max(4, Int(store.arabicLineSpacing.rounded()))) },
            set: { store.arabicLineSpacing = Double($0) }
        )
    }

    private var translationHalfStepBinding: Binding<Int> {
        Binding(
            get: { min(39, max(22, Int((store.translationFontSize * 2.0).rounded()))) },
            set: { store.translationFontSize = Double($0) * 0.5 }
        )
    }

    private var unifiedHifzBinding: Binding<UnifiedHifzWheelState> {
        Binding(
            get: {
                guard store.hifzBlurMode.isActive else { return .off }
                return store.hifzRevealStyle == .randomCloze ? .randomCloze : .sequential
            },
            set: { next in
                withAnimation(AppMotion.glassMorph) {
                    switch next {
                    case .off:
                        store.hifzBlurMode = .off
                    case .sequential:
                        store.hifzRevealStyle = .sequential
                        store.hifzBlurMode = .arabicOnly
                        if !store.showArabic {
                            store.showArabic = true
                            store.readerDisplayMode = .ayahList
                        }
                    case .randomCloze:
                        store.hifzRevealStyle = .randomCloze
                        store.hifzBlurMode = .arabicOnly
                        if !store.showArabic {
                            store.showArabic = true
                            store.readerDisplayMode = .ayahList
                        }
                    }
                }
            }
        )
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: L.sheetDisplay(lang),
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                // 1. Live Verse Specimen Preview (Dynamic Height — Zero Clipping!)
                previewCard

                // 2. Reading View Segmented Track (List · Mushaf · Translation)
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
                            withAnimation(AppMotion.glassMorph) {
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
                                    .minimumScaleFactor(0.80)
                            }
                            .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 33)
                            .modifier(ActiveGlassPillModifier(isActive: active, id: "readerModePill", namespace: modeNamespace))
                        }
                        .buttonStyle(.plain)
                    }
                }

                // 3. Native iOS Horizontal Cylindrical Wheel Typography Group
                VStack(alignment: .leading, spacing: 11) {
                    if !store.isTranslationOnlyActive {
                        VStack(alignment: .leading, spacing: 5) {
                            wheelRowHeader(
                                title: L.arabicFont(lang),
                                valueBadge: store.arabicFontChoice.title(for: lang),
                                tokens: t
                            )
                            QuranHorizontalWheelPicker(
                                options: ArabicFontChoice.allCases.map {
                                    QuranHorizontalWheelOption(value: $0, label: $0.title(for: lang))
                                },
                                selection: $store.arabicFontChoice,
                                density: .wideLabel,
                                height: 35
                            )
                        }

                        Divider().overlay(t.hairline)

                        VStack(alignment: .leading, spacing: 5) {
                            wheelRowHeader(
                                title: L.arabicSize(lang),
                                valueBadge: "\(Int(store.arabicFontSize.rounded())) pt",
                                tokens: t
                            )
                            QuranHorizontalWheelPicker(
                                options: Self.arabicSizeOptions,
                                selection: arabicSizeIntBinding,
                                density: .numeric,
                                height: 34
                            )
                        }

                        Divider().overlay(t.hairline)

                        VStack(alignment: .leading, spacing: 5) {
                            wheelRowHeader(
                                title: L.arabicSpacing(lang),
                                valueBadge: "\(Int(store.arabicLineSpacing.rounded())) pt",
                                tokens: t
                            )
                            QuranHorizontalWheelPicker(
                                options: Self.lineSpacingOptions,
                                selection: lineSpacingIntBinding,
                                density: .numeric,
                                height: 34
                            )
                        }

                        Divider().overlay(t.hairline)
                    }

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(L.translationSize(lang))
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)

                            Spacer(minLength: 8)

                            if isCustomTypographySize {
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(AppMotion.wheelSnap) {
                                        store.arabicFontSize = 22.0
                                        store.translationFontSize = 12.5
                                        store.arabicLineSpacing = 10.0
                                    }
                                } label: {
                                    Text(L.m(lang, en: "Reset", id: "Reset", nl: "Reset", fr: "Réinit.", de: "Reset", zh: "重置", ja: "リセット"))
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(t.accent)
                                        .padding(.horizontal, 8)
                                        .frame(height: 20)
                                        .background(t.accent.opacity(0.12), in: Capsule(style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }

                            Text("\(formatFontSize(store.translationFontSize)) pt")
                                .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(t.accent)
                                .quranNumericRoll()
                        }

                        QuranHorizontalWheelPicker(
                            options: Self.translationSizeOptions,
                            selection: translationHalfStepBinding,
                            density: .numeric,
                            height: 34
                        )
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .quranEditorialSurface(cornerRadius: 18)

                // 4. Horizontal Wheel Controls for Memorize (Hifz) & Audio Text
                VStack(alignment: .leading, spacing: 11) {
                    VStack(alignment: .leading, spacing: 5) {
                        wheelRowHeader(
                            title: L.m(lang, en: "Memorize · Hifz", id: "Hafalan · Hifz", nl: "Memoriseren · Hifz", fr: "Mémorisation · Hifz", de: "Auswendiglernen · Hifz", zh: "背诵与温习", ja: "暗記・復習"),
                            valueBadge: hifzStateLabel(unifiedHifzBinding.wrappedValue, lang: lang),
                            tokens: t
                        )
                        QuranHorizontalWheelPicker(
                            options: UnifiedHifzWheelState.allCases.map {
                                QuranHorizontalWheelOption(value: $0, label: hifzStateLabel($0, lang: lang))
                            },
                            selection: unifiedHifzBinding,
                            density: .label,
                            height: 34
                        )
                    }

                    Divider().overlay(t.hairline)

                    VStack(alignment: .leading, spacing: 5) {
                        let effectiveLyric: AudioLyricBarMode = store.hifzBlurMode.isActive ? .off : store.audioLyricBarMode
                        wheelRowHeader(
                            title: L.m(lang, en: "Audio Text", id: "Teks Audio", nl: "Audiotekst", fr: "Texte audio", de: "Audiotext", zh: "音频同步文本", ja: "オーディオテキスト"),
                            valueBadge: effectiveLyric.shortTitle(for: lang),
                            tokens: t
                        )
                        QuranHorizontalWheelPicker(
                            options: AudioLyricBarMode.allCases.map {
                                QuranHorizontalWheelOption(value: $0, label: $0.shortTitle(for: lang))
                            },
                            selection: Binding(
                                get: { store.hifzBlurMode.isActive ? .off : store.audioLyricBarMode },
                                set: { next in
                                    guard !store.hifzBlurMode.isActive else { return }
                                    store.audioLyricBarMode = next
                                }
                            ),
                            density: .label,
                            height: 34
                        )
                    }
                    .disabled(store.hifzBlurMode.isActive)
                    .opacity(store.hifzBlurMode.isActive ? 0.42 : 1.0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .quranEditorialSurface(cornerRadius: 18)

                // 5. Clean Native iOS Inset-Grouped Layer Switches (Zero Clipping!)
                VStack(spacing: 0) {
                    nativeLayerToggleRow(
                        title: L.showTajwid(lang),
                        isOn: Binding(
                            get: { !store.isTranslationOnlyActive && store.showTajwid },
                            set: { store.showTajwid = $0 }
                        ),
                        disabled: store.isTranslationOnlyActive,
                        tokens: t
                    )
                    Divider().overlay(t.hairline).padding(.leading, 14)

                    nativeLayerToggleRow(
                        title: L.showTranslation(lang),
                        isOn: Binding(
                            get: { store.showTranslation },
                            set: { next in
                                store.showTranslation = next
                                if !next && !store.showArabic {
                                    store.showArabic = true
                                    if store.readerDisplayMode == .translationOnly {
                                        store.readerDisplayMode = .ayahList
                                    }
                                }
                            }
                        ),
                        tokens: t
                    )
                    Divider().overlay(t.hairline).padding(.leading, 14)

                    nativeLayerToggleRow(
                        title: L.showWordByWord(lang),
                        isOn: Binding(
                            get: { !store.isTranslationOnlyActive && store.showWordByWord },
                            set: { store.showWordByWord = $0 }
                        ),
                        disabled: store.isTranslationOnlyActive,
                        tokens: t
                    )
                    Divider().overlay(t.hairline).padding(.leading, 14)

                    nativeLayerToggleRow(
                        title: L.showTranslit(lang),
                        isOn: $store.showTransliteration,
                        tokens: t
                    )
                    Divider().overlay(t.hairline).padding(.leading, 14)

                    nativeLayerToggleRow(
                        title: L.m(lang, en: "Word Highlight Sync", id: "Sorot Kata Audio", nl: "Woordsynchronisatie", fr: "Surbrillance audio", de: "Audio-Wortsync", zh: "音频逐词高亮", ja: "音声単語ハイライト"),
                        isOn: Binding(
                            get: { !store.hifzBlurMode.isActive && store.audioWordSyncEnabled },
                            set: { next in
                                guard !store.hifzBlurMode.isActive else { return }
                                store.audioWordSyncEnabled = next
                            }
                        ),
                        disabled: store.hifzBlurMode.isActive,
                        tokens: t
                    )
                }
                .quranEditorialSurface(cornerRadius: 18)

                // 6. Clean Native Navigation Shortcuts: Tajwid Guide & Theme
                VStack(spacing: 0) {
                    Button {
                        QuranHaptics.selection()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                            store.openTajwidGuidePage()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Text(L.tajwidGuideTitle(lang))
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                .foregroundStyle(t.secondaryInk.opacity(0.75))
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 42)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Divider().overlay(t.hairline).padding(.leading, 14)

                    Button {
                        QuranHaptics.selection()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                            store.openThemePage()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Text(L.m(lang, en: "Theme", id: "Tema", nl: "Thema", fr: "Thème", de: "Thema", zh: "主题", ja: "テーマ"))
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Circle()
                                .fill(t.accent)
                                .frame(width: 10, height: 10)
                            Text(store.selectedTheme.title(for: lang))
                                .font(.system(size: 13, weight: .regular))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                            QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                                .foregroundStyle(t.secondaryInk.opacity(0.75))
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 42)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .quranEditorialSurface(cornerRadius: 18)
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 12)
        }
        .onAppear {
            QuranHaptics.prewarmAll()
        }
    }

    private func formatFontSize(_ value: Double) -> String {
        let halfSteps = Int((value * 2.0).rounded())
        return halfSteps % 2 == 0 ? "\(halfSteps / 2)" : String(format: "%.1f", Double(halfSteps) * 0.5)
    }

    private func hifzStateLabel(_ state: UnifiedHifzWheelState, lang: AppLanguage) -> String {
        switch state {
        case .off:
            return L.m(lang, en: "Off", id: "Mati", nl: "Uit", fr: "Off", de: "Aus", zh: "关闭", ja: "オフ")
        case .sequential:
            return L.m(lang, en: "Swipe Words", id: "Usap Kata", nl: "Veeg woorden", fr: "Par mot", de: "Wortweise", zh: "逐词滑动", ja: "単語スワイプ")
        case .randomCloze:
            return L.m(lang, en: "Random Words", id: "Kata Acak", nl: "Willekeurig", fr: "Aléatoire", de: "Zufällig", zh: "随机隐词", ja: "ランダム")
        }
    }

    private func wheelRowHeader(title: String, valueBadge: String, tokens t: QuranThemeTokens) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(t.primaryInk)
                .lineLimit(1)

            Spacer(minLength: 8)

            Text(valueBadge)
                .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(t.accent)
                .lineLimit(1)
                .quranNumericRoll()
        }
    }

    private func nativeLayerToggleRow(
        title: String,
        isOn: Binding<Bool>,
        disabled: Bool = false,
        tokens t: QuranThemeTokens
    ) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(t.primaryInk)
                .lineLimit(1)
                .minimumScaleFactor(0.86)
        }
        .tint(t.accent)
        .padding(.horizontal, 14)
        .frame(height: 42)
        .disabled(disabled)
        .opacity(disabled ? 0.42 : 1.0)
    }

    private var previewCard: some View {
        let t = theme.tokens
        let lang = store.language
        let translationOnly = (store.readerDisplayMode == .translationOnly || !store.showArabic)
        return VStack(alignment: .leading, spacing: 7) {
            if !translationOnly {
                QuranArabicText(
                    text: "ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ \u{FD3F}٢\u{FD3E}",
                    font: store.arabicFontChoice.swiftUIFont(size: min(34, store.arabicFontSize)),
                    color: t.primaryInk,
                    lineSpacing: min(14, store.arabicLineSpacing),
                    lineLimit: 2
                )
                .fixedSize(horizontal: false, vertical: true)
            }

            if store.showTransliteration {
                Text("Al-hamdu lillaahi rabbil 'aalamiin")
                    .font(.system(size: max(10.5, store.translationFontSize - 1.0)))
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
                    .font(.system(size: min(18.0, translationOnly ? max(14.0, store.translationFontSize + 1.0) : store.translationFontSize)))
                    .foregroundStyle(translationOnly ? t.primaryInk.opacity(0.93) : t.secondaryInk)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .quranEditorialSurface(cornerRadius: 16)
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

    @State private var isShowingShareStudio: Bool = false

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
                title: isShowingShareStudio
                    ? L.m(lang, en: "Share", id: "Bagikan", nl: "Deel", fr: "Partager", de: "Teilen", zh: "分享", ja: "共有")
                    : "\(surahTitle) · \(target.surah.number):\(target.ayah.number)",
                onClose: { dismiss() }
            ) {
                if isShowingShareStudio {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isShowingShareStudio = false
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 10, weight: .bold))
                            Text(L.m(lang, en: "Actions", id: "Aksi", nl: "Acties", fr: "Actions", de: "Aktionen", zh: "返回", ja: "戻る"))
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 10)
                        .frame(height: 26)
                        .background(t.accent.opacity(0.12), in: Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                } else {
                    Text("\(L.juzNumber(lang, target.ayah.juz)) · \(L.pageShort(lang)) \(target.ayah.page)")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 9)
                        .frame(height: 25)
                        .background(t.accent.opacity(0.11), in: Capsule(style: .continuous))
                }
            }
        } content: {
            if isShowingShareStudio {
                QuranShareCardStudioView(
                    payload: .verse(surah: target.surah, ayah: target.ayah),
                    onDone: { dismiss() }
                )
                .padding(.horizontal, 18)
                .padding(.top, 2)
                .padding(.bottom, 10)
                .transition(AnyTransition(.blurReplace))
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    versePreviewCard(tokens: t, lang: lang)
                    actionsTabContent(tokens: t, lang: lang)
                }
                .padding(.horizontal, 18)
                .padding(.top, 2)
                .padding(.bottom, 10)
                .transition(AnyTransition(.blurReplace))
            }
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
                    guard !store.hifzBlurMode.isActive else { return }
                    QuranHaptics.light()
                    if isPlayingThisVerse {
                        audio.pause()
                    } else {
                        audio.play(surah: target.surah.number, ayah: target.ayah.number)
                        dismiss()
                    }
                }
                .disabled(store.hifzBlurMode.isActive)
                .opacity(store.hifzBlurMode.isActive ? 0.38 : 1.0)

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

                if let onOpenFullTafsir {
                    Divider().overlay(t.hairline).padding(.leading, 42)

                    compactListRow(
                        systemIcon: "point.3.connected.trianglepath.dotted",
                        title: L.m(
                            lang,
                            en: "Tadabbur & Related Verses",
                            id: "Tadabbur & Ayat Terkait",
                            nl: "Tadabbur & verwante verzen",
                            fr: "Tadabbur & versets liés",
                            de: "Tadabbur & verwandte Verse",
                            zh: "深度参悟与关联经文",
                            ja: "タダッブル・関連節・類似節"
                        ),
                        trailingBadge: "Mutasyabihat",
                        tokens: t
                    ) {
                        QuranHaptics.selection()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                            onOpenFullTafsir()
                        }
                    }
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
                    systemIcon: "square.and.arrow.up",
                    title: L.m(
                        lang,
                        en: "Share",
                        id: "Bagikan",
                        nl: "Deel",
                        fr: "Partager",
                        de: "Teilen",
                        zh: "分享",
                        ja: "共有"
                    ),
                    trailingBadge: nil,
                    tokens: t
                ) {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.islandMorph) {
                        isShowingShareStudio = true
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
                                                    Text(L.juzNumber(lang, hit.juz))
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
                        Text(L.juzNumber(lang, jInfo.juz))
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
                    Text(L.juzNumber(lang, selectedJuz))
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

struct TajwidGuidePageView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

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

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollViewReader { scrollProxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 14) {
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
                        LazyVStack(spacing: 10) {
                            ForEach(visibleRules) { rule in
                                tajwidRuleCard(rule, tokens: t, lang: lang, isDark: isDark)
                                    .id("tajwid-rule-\(rule.rawValue)")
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
                    .padding(.horizontal, 18)
                    .quranSmartBottomClearance(hasNavbar: false)
                    .quranAdaptiveCanvasColumn()
                    .onAppear {
                        if let target = store.focusedTajwidRule {
                            expandedRule = target
                            store.focusedTajwidRule = nil
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                                withAnimation(QuranLiquidSpring.morph) {
                                    scrollProxy.scrollTo("tajwid-rule-\(target.rawValue)", anchor: .center)
                                }
                            }
                        }
                    }
                }
                .ignoresSafeArea(edges: .bottom)
                .quranSubpageScrollTopClearance()
                .quranStatusBarScrollBlur()
            }

            // Floating Native Liquid Glass Back Orb + Title Capsule
            tajwidFilterGlassContainer {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.light()
                        dismiss()
                    } label: {
                        QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.back(lang))

                    Text(L.tajwidGuideTitle(lang))
                        .font(.system(size: 15.5, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)

                    Spacer()
                }
            }
            .quranSubpageFloatingHeaderAnchor()
            .quranAdaptiveCanvasColumn()
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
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

// MARK: - 10. Floating Native iOS 26 Liquid Glass Tajwid Bubble Droplets (Pure Stadium Capsule + Dewdrop Pinch-Off, Zero Scrim, Zero Box Clutter!)

private struct TajwidDropletFramePreferenceKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if next != .zero {
            value = next
        }
    }
}

/// Passive non-blocking UIKit window touch & scroll monitor mounted ONLY while a Tajwid Bubble Droplet is visible.
/// Never delays or cancels touches, so scrolling starts at 120fps on the first flick and tapping another Tajwid word hops in 1 tap.
private final class TajwidPassiveWindowTouchRecognizer: UIGestureRecognizer {
    var dropletGlobalFrame: CGRect = .zero
    var onOutsideTap: (() -> Void)?
    var onScrollDrag: (() -> Void)?

    private var startPointGlobal: CGPoint = .zero
    private var didFireDrag: Bool = false

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let touch = touches.first,
              let win = (view as? UIWindow) ?? view?.window else {
            state = .failed
            return
        }
        let pt = touch.location(in: win)
        if dropletGlobalFrame.insetBy(dx: -8, dy: -8).contains(pt) {
            // Touch started inside the droplet — let the droplet button handle it exclusively!
            state = .failed
            return
        }
        startPointGlobal = pt
        didFireDrag = false
        state = .possible
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let touch = touches.first,
              let win = (view as? UIWindow) ?? view?.window else { return }
        let pt = touch.location(in: win)
        if !didFireDrag && hypot(pt.x - startPointGlobal.x, pt.y - startPointGlobal.y) > 7.0 {
            didFireDrag = true
            state = .failed
            let callback = onScrollDrag
            DispatchQueue.main.async {
                callback?()
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        let shouldFireTap = !didFireDrag
        state = .failed
        if shouldFireTap {
            let callback = onOutsideTap
            DispatchQueue.main.async {
                callback?()
            }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .failed
    }
}

private struct TajwidDropletOutsideTouchMonitor: UIViewRepresentable {
    var dropletGlobalFrame: CGRect
    var onOutsideTap: () -> Void
    var onScrollDrag: () -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        let recognizer = TajwidPassiveWindowTouchRecognizer()
        weak var attachedWindow: UIWindow?

        override init() {
            super.init()
            recognizer.cancelsTouchesInView = false
            recognizer.delaysTouchesBegan = false
            recognizer.delaysTouchesEnded = false
            recognizer.delegate = self
        }

        func attach(to window: UIWindow?) {
            guard let window else { return }
            if attachedWindow !== window {
                detach()
                window.addGestureRecognizer(recognizer)
                attachedWindow = window
            }
        }

        func detach() {
            if let win = attachedWindow {
                win.removeGestureRecognizer(recognizer)
            } else {
                recognizer.view?.removeGestureRecognizer(recognizer)
            }
            attachedWindow = nil
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }

    final class HostPassthroughView: UIView {
        weak var coordinator: Coordinator?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if let window {
                coordinator?.attach(to: window)
            } else {
                coordinator?.detach()
            }
        }

        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            nil
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> HostPassthroughView {
        let v = HostPassthroughView()
        v.backgroundColor = .clear
        v.isUserInteractionEnabled = false
        v.coordinator = context.coordinator
        context.coordinator.recognizer.dropletGlobalFrame = dropletGlobalFrame
        context.coordinator.recognizer.onOutsideTap = onOutsideTap
        context.coordinator.recognizer.onScrollDrag = onScrollDrag
        return v
    }

    func updateUIView(_ uiView: HostPassthroughView, context: Context) {
        uiView.coordinator = context.coordinator
        context.coordinator.recognizer.dropletGlobalFrame = dropletGlobalFrame
        context.coordinator.recognizer.onOutsideTap = onOutsideTap
        context.coordinator.recognizer.onScrollDrag = onScrollDrag
        if let win = uiView.window {
            context.coordinator.attach(to: win)
        }
    }

    static func dismantleUIView(_ uiView: HostPassthroughView, coordinator: Coordinator) {
        coordinator.detach()
    }
}

/// Hardware CoreAnimation 2D/3D projective Genie funnel (`CALayer.transform`, zero offscreen rasterization so `UIGlassEffect`
/// continues refracting the live Mushaf at 120fps while streaming out of — and sucking back into — the exact tapped Tajwid letter!).
private struct TajwidGenieProjectionEffect: GeometryEffect {
    var progress: CGFloat
    let fromBelow: Bool
    let anchorOffsetX: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let p = progress
        if abs(p - 1.0) < 0.0006 {
            return ProjectionTransform(.identity)
        }

        let clampedP = min(1.0, max(0.0, p))
        let overP = max(0.0, p - 1.0)
        let w = max(1, size.width)
        let h = max(1, size.height)

        // Exact tapped Arabic glyph origin in the droplet's local coordinate system
        let hoverGap: CGFloat = 10
        let originX = w * 0.5 + anchorOffsetX
        let originY: CGFloat = fromBelow ? -hoverGap : (h + hoverGap)

        // Staged Genie timing: rises rapidly as a narrow stream (yProg leads xProg), then billows wide;
        // on dismiss, pinches into a narrow funnel neck first, then whooshes straight down into the tapped letter!
        let yProg = CGFloat(pow(Double(clampedP), 0.68))
        let xProg = CGFloat(pow(Double(clampedP), 1.32))

        let scaleX = max(0.05, xProg) + overP * 0.12
        let scaleY = max(0.07, yProg) - overP * 0.10

        let curCenterX = originX + (w * 0.5 - originX) * xProg
        let curCenterY = originY + (h * 0.5 - originY) * yProg

        // Projective Genie goblet taper (`m24` pinches the edge closest to the tapped letter while flaring the upper cloud)
        // and diagonal S-lean shear (`m21` aims the narrow stem straight at `anchorOffsetX`).
        let funnelIntensity = sin(clampedP * .pi) * 0.52 + (1.0 - clampedP) * 0.68
        let taperSign: CGFloat = fromBelow ? -1.0 : 1.0
        var funnelM = CATransform3DIdentity
        funnelM.m24 = taperSign * (funnelIntensity * 0.86) / max(44.0, h * scaleY)
        funnelM.m21 = taperSign * (anchorOffsetX / max(52.0, h)) * (1.0 - clampedP) * 0.78

        let tToOrigin = CATransform3DMakeTranslation(-w * 0.5, -h * 0.5, 0)
        let scaleM = CATransform3DMakeScale(scaleX, scaleY, 1.0)
        let tToCur = CATransform3DMakeTranslation(curCenterX, curCenterY, 0)

        var m = CATransform3DConcat(tToOrigin, scaleM)
        m = CATransform3DConcat(m, funnelM)
        m = CATransform3DConcat(m, tToCur)
        return ProjectionTransform(m)
    }
}

private struct TajwidGenieFunnelModifier: ViewModifier, Animatable {
    var progress: CGFloat
    let fromBelow: Bool
    let anchorOffsetX: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        // Keep Liquid Glass 100% opaque down to p = 0.18 so the eye sees the full Genie funnel suck into the letter!
        let clampedP = min(1.0, max(0.0, progress))
        let pinpointAlpha = Double(min(1.0, clampedP / 0.18))

        content
            .modifier(
                TajwidGenieProjectionEffect(
                    progress: progress,
                    fromBelow: fromBelow,
                    anchorOffsetX: anchorOffsetX
                )
            )
            .opacity(pinpointAlpha)
    }
}

private struct TajwidGenieTransition: Transition {
    let fromBelow: Bool
    let anchorOffsetX: CGFloat

    func body(content: Content, phase: TransitionPhase) -> some View {
        content.modifier(
            TajwidGenieFunnelModifier(
                progress: phase.isIdentity ? 1.0 : 0.0,
                fromBelow: fromBelow,
                anchorOffsetX: anchorOffsetX
            )
        )
    }
}

struct TajwidCalloutBubble: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    let info: TajwidTapInfo
    let onOpenGuide: () -> Void
    var shouldDismissOnOutsideTap: () -> Bool = { true }
    let onDismiss: () -> Void

    @State private var liveDropletGlobalFrame: CGRect = .zero
    @State private var dropletHopPulse: CGFloat = 0
    @State private var isDropdownExpanded: Bool = false

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var dropletGlideSpring: Animation {
        .interpolatingSpring(mass: 0.36, stiffness: 285, damping: 19.0)
    }

    private var dropdownSpring: Animation {
        .interpolatingSpring(mass: 0.34, stiffness: 295, damping: 18.8)
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let rawRuleColor = info.rule.color(isDark: isDark)
        let effectiveRuleColor: Color = (info.rule == .silentLetter)
            ? t.primaryInk.opacity(isDark ? 0.80 : 0.72)
            : rawRuleColor

        GeometryReader { geo in
            let globalOrigin = geo.frame(in: .global).origin
            let screenW = max(280, geo.size.width)
            let screenH = max(400, geo.size.height)
            let dropletW: CGFloat = min(258, screenW - 32)
            let minTop = QuranDeviceMetrics.topSafeInset + 54

            let localAnchorX = info.anchorGlobal.x - globalOrigin.x
            let localWordTopY: CGFloat = {
                if let rect = info.anchorRectGlobal {
                    return rect.minY - globalOrigin.y
                }
                return (info.anchorGlobal.y - globalOrigin.y) - 18
            }()
            let localWordBottomY: CGFloat = {
                if let rect = info.anchorRectGlobal {
                    return rect.maxY - globalOrigin.y
                }
                return (info.anchorGlobal.y - globalOrigin.y) + 18
            }()

            // Flip below the tapped word only when there isn't room above for the droplet
            let showBelow = localWordTopY < (minTop + 82)
            let clampedCenterX = min(max(dropletW * 0.5 + 16, localAnchorX), screenW - dropletW * 0.5 - 16)
            let leftX = clampedCenterX - dropletW * 0.5
            let genieAnchorOffsetX = min(dropletW * 0.5 + 10, max(-(dropletW * 0.5 + 10), localAnchorX - clampedCenterX))

            let requiredTopClearance: CGFloat = isDropdownExpanded ? 194 : 68
            let requiredBottomClearance: CGFloat = isDropdownExpanded ? 208 : 88
            let bottomAnchorY = min(screenH - 76, max(minTop + requiredTopClearance, localWordTopY - 8))
            let topAnchorY = max(minTop + 6, min(screenH - requiredBottomClearance, localWordBottomY + 8))

            ZStack(alignment: .topLeading) {
                TajwidDropletOutsideTouchMonitor(
                    dropletGlobalFrame: liveDropletGlobalFrame,
                    onOutsideTap: {
                        if shouldDismissOnOutsideTap() {
                            onDismiss()
                        }
                    },
                    onScrollDrag: {
                        onDismiss()
                    }
                )
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)

                if showBelow {
                    tajwidLiquidDroplet(
                        dropletW: dropletW,
                        ruleColor: effectiveRuleColor,
                        tokens: t,
                        lang: lang,
                        isDark: isDark
                    )
                    .transition(TajwidGenieTransition(fromBelow: true, anchorOffsetX: genieAnchorOffsetX))
                    .offset(x: leftX, y: topAnchorY)
                    .animation(dropletGlideSpring, value: clampedCenterX)
                    .animation(dropdownSpring, value: topAnchorY)
                } else {
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        tajwidLiquidDroplet(
                            dropletW: dropletW,
                            ruleColor: effectiveRuleColor,
                            tokens: t,
                            lang: lang,
                            isDark: isDark
                        )
                        .transition(TajwidGenieTransition(fromBelow: false, anchorOffsetX: genieAnchorOffsetX))
                    }
                    .frame(width: dropletW, height: bottomAnchorY, alignment: .bottom)
                    .offset(x: leftX, y: 0)
                    .animation(dropletGlideSpring, value: clampedCenterX)
                    .animation(dropdownSpring, value: bottomAnchorY)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .ignoresSafeArea()
        .onPreferenceChange(TajwidDropletFramePreferenceKey.self) { nextRect in
            if nextRect != .zero {
                liveDropletGlobalFrame = nextRect
            }
        }
        .onAppear {
            #if targetEnvironment(simulator)
            if let scene = ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"],
               scene.contains("droplet") {
                isDropdownExpanded = true
            }
            #endif
        }
        .onChange(of: info.id) { _, _ in
            if isDropdownExpanded {
                withAnimation(dropdownSpring) {
                    isDropdownExpanded = false
                }
            }
            withAnimation(.interpolatingSpring(mass: 0.28, stiffness: 360, damping: 12.0)) {
                dropletHopPulse = 1.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
                withAnimation(.interpolatingSpring(mass: 0.34, stiffness: 290, damping: 15.0)) {
                    dropletHopPulse = 0.0
                }
            }
        }
    }

    @ViewBuilder
    private func tajwidLiquidDroplet(
        dropletW: CGFloat,
        ruleColor: Color,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isDark: Bool
    ) -> some View {
        let displaySnippet = info.snippet.isEmpty ? info.rule.sampleArabic : info.snippet
        let dropletCornerRadius: CGFloat = 27

        let interior = VStack(alignment: .leading, spacing: 0) {
            // 1. Snug Compact Droplet Header Row (Tapping Anywhere Toggles Smooth Dropdown Explanation!)
            Button {
                QuranHaptics.selection()
                withAnimation(dropdownSpring) {
                    isDropdownExpanded.toggle()
                }
            } label: {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(info.rule.title(for: lang))
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(ruleColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                            .contentTransition(.interpolate)

                        Text("\(info.rule.harakat(for: lang)) · \(info.rule.arabicName)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .contentTransition(.interpolate)
                    }

                    Spacer(minLength: 6)

                    Text(displaySnippet)
                        .font(store.arabicFontChoice.swiftUIFont(size: 22))
                        .foregroundStyle(
                            info.rule == .silentLetter
                                ? t.primaryInk.opacity(isDark ? 0.58 : 0.48)
                                : ruleColor
                        )
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .environment(\.layoutDirection, .rightToLeft)
                        .contentTransition(.interpolate)

                    ZStack {
                        Circle()
                            .fill(t.primaryInk.opacity(isDark ? 0.11 : 0.06))
                            .frame(width: 24, height: 24)

                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(t.secondaryInk)
                            .rotationEffect(.degrees(isDropdownExpanded ? -180 : 0))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .frame(width: dropletW, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // 2. Smooth Kenyal Dropdown Explanation Inside the Same Continuous Liquid Glass Droplet Shell
            if isDropdownExpanded {
                VStack(alignment: .leading, spacing: 8.5) {
                    Rectangle()
                        .fill(t.primaryInk.opacity(isDark ? 0.11 : 0.08))
                        .frame(height: 0.65)

                    Text(info.rule.practiceKeyLetters(for: lang))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ruleColor.opacity(0.94))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(info.rule.explanation(for: lang))
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(t.primaryInk.opacity(isDark ? 0.90 : 0.86))
                        .lineSpacing(2.4)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack {
                        Spacer(minLength: 0)
                        Button(action: onOpenGuide) {
                            HStack(spacing: 3.5) {
                                Text(L.allRulesLabel(lang))
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 9.5, weight: .bold))
                            }
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                            .padding(.vertical, 2)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 13)
                .frame(width: dropletW, alignment: .leading)
                .transition(
                    .opacity.combined(
                        with: .scale(scale: 0.94, anchor: .top)
                    )
                )
            }
        }
        .frame(width: dropletW, alignment: .leading)
        .clipShape(RoundedRectangle(cornerRadius: dropletCornerRadius, style: .continuous))
        .background(
            GeometryReader { proxy in
                Color.clear.preference(
                    key: TajwidDropletFramePreferenceKey.self,
                    value: proxy.frame(in: .global)
                )
            }
        )
        .scaleEffect(
            x: 1.0 + dropletHopPulse * 0.034,
            y: 1.0 - dropletHopPulse * 0.028
        )

        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            interior
                .glassEffect(.regular.interactive(), in: .rect(cornerRadius: dropletCornerRadius))
        } else {
            let fallbackShape = RoundedRectangle(cornerRadius: dropletCornerRadius, style: .continuous)
            interior
                .background(.ultraThinMaterial, in: fallbackShape)
                .overlay(
                    fallbackShape
                        .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75)
                )
                .shadow(color: Color.black.opacity(isDark ? 0.28 : 0.10), radius: 14, x: 0, y: 6)
        }
        #else
        let fallbackShape = RoundedRectangle(cornerRadius: dropletCornerRadius, style: .continuous)
        interior
            .background(.ultraThinMaterial, in: fallbackShape)
            .overlay(
                fallbackShape
                    .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75)
            )
            .shadow(color: Color.black.opacity(isDark ? 0.28 : 0.10), radius: 14, x: 0, y: 6)
        #endif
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
                        Text("\(L.juzNumber(lang, j.juz))  ·  \(startName) \(j.startSurahNumber):\(j.startAyahNumber)")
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
                        Text(L.juzNumber(lang, wheelJuz))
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
                            Text("\(L.openLabel(lang)) \(L.juzNumber(lang, wheelJuz))")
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
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var tafsirEditionNamespace

    let surah: Surah
    let initialAyahNumber: Int
    var onOpenInSurahMode: ((Int) -> Void)? = nil

    @State private var activeSurahNumber: Int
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
        _activeSurahNumber = State(initialValue: surah.number)
        _currentAyahNumber = State(initialValue: min(max(1, initialAyahNumber), max(1, surah.ayahCount)))
    }

    private var activeSurah: Surah {
        repository.surah(activeSurahNumber) ?? surah
    }

    private var currentAyah: Ayah? {
        let s = activeSurah
        guard currentAyahNumber >= 1 && currentAyahNumber <= s.ayahs.count else { return s.ayahs.first }
        return s.ayahs[currentAyahNumber - 1]
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let resolvedSurah = activeSurah
        let isLoading = tafsir.isLoading(edition: activeEdition, surah: resolvedSurah.number, ayah: currentAyahNumber)
        let surahTitle = store.isTranslationOnlyActive ? resolvedSurah.meaning(for: lang) : resolvedSurah.name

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
                if resolvedSurah.ayahCount > 1 {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            showVerseWheelPicker.toggle()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text("\(L.verse(lang)) \(currentAyahNumber) / \(resolvedSurah.ayahCount)")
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
                            ForEach(1...resolvedSurah.ayahCount, id: \.self) { vNum in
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

                                Text("QS. \(surahTitle) · \(resolvedSurah.number):\(ayah.number) · Juz \(ayah.juz)")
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
                if let data = payload, data.edition == activeEdition, data.surahNumber == resolvedSurah.number, data.ayahNumber == currentAyahNumber {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text(activeEdition.fullTitle(for: lang))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Spacer()
                            Text("\(L.verse(lang)) \(currentAyahNumber) / \(resolvedSurah.ayahCount)")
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
                                    let excerpt = "\(activeEdition.fullTitle(for: lang)) (\(resolvedSurah.name) \(resolvedSurah.number):\(currentAyahNumber)):\n\(data.rawText)"
                                    QuranHaptics.selection()
                                    dismiss()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                                        store.startNoteWithQuote(surah: resolvedSurah, ayah: ayah, tafsirExcerpt: excerpt)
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
                                UIPasteboard.general.string = "\(resolvedSurah.name) \(resolvedSurah.number):\(currentAyahNumber) — \(activeEdition.fullTitle(for: lang))\n\n\(data.rawText)"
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

                        if let onOpenInSurahMode, resolvedSurah.number == surah.number {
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

                // Offline-First Deep Tadabbur, Thematic Related Verses & Mutasyabihat Wording Diff Studio
                if let ayah = currentAyah {
                    QuranTadabburInsightsSection(
                        surah: resolvedSurah,
                        ayah: ayah,
                        onStudyVerseInPlace: { targetSurahNum, targetAyahNum in
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                showVerseWheelPicker = false
                                activeSurahNumber = targetSurahNum
                                currentAyahNumber = targetAyahNum
                            }
                            loadCurrent(force: false)
                        },
                        onOpenVerseInMushaf: { targetSurahNum, targetAyahNum, targetPage in
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                                store.openSurah(targetSurahNum, ayah: targetAyahNum, page: targetPage)
                            }
                        }
                    )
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
            loadCurrent(force: false)
        }
        .onChange(of: activeSurahNumber) { _, _ in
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
        let sNum = activeSurah.number
        let aNum = currentAyahNumber
        if !force, let hit = tafsir.cached(edition: ed, language: lang, surah: sNum, ayah: aNum) {
            payload = hit
            return
        }
        payload = nil
        Task {
            if let fetched = await tafsir.load(edition: ed, language: lang, surah: sNum, ayah: aNum, forceRefresh: force),
               sNum == activeSurah.number, aNum == currentAyahNumber, ed == activeEdition {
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
            .padding(.bottom, 10)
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
