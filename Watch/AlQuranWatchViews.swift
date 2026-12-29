import SwiftUI

// MARK: - Al-Qur'an for Apple Watch (Native watchOS 26 / 27 Full-Bleed Liquid Glass Sanctuary)
// - Full-screen edge-to-edge Surah scrolling behind progressive native feathered top blur & Liquid Glass buttons
// - Center Hero 3D Rotating Selenographic Moon in Dzikir rotating 360° with every Dzikir count (ZERO water waves, ZERO corner moon!)
// - Bespoke Tasbih prayer-beads icon (`WatchTasbihBeadsGlyph`) & Official `ThuluthCalligraphyMark` app logo button
// - Native watchOS 26 Liquid Glass Dhikr phrase button + genuine native watchOS cylindrical wheel picker sheet

@main
struct AlQuranWatchApp: App {
    @StateObject private var repository = WatchQuranRepository()
    @StateObject private var store = WatchQuranStore()

    var body: some Scene {
        WindowGroup {
            WatchRootShellView()
                .environmentObject(repository)
                .environmentObject(store)
                .task {
                    await repository.loadIfNeeded()
                }
        }
    }
}

struct WatchRootShellView: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore
    @State private var isDzikirMode: Bool = false

    private var watchNativeTransition: AnyTransition {
        if #available(watchOS 10.0, *) {
            return .opacity.combined(with: .scale(scale: 0.96))
        }
        return .opacity
    }

    var body: some View {
        let cfg = store.watchConfig

        ZStack {
            WatchAtmosphericBackdrop(
                backdropStyle: cfg.backdropStyle,
                appThemeRaw: store.appThemeRaw
            )

            if isDzikirMode {
                WatchDzikirSanctuaryPage(
                    onSwitchToQuran: {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
                            isDzikirMode = false
                        }
                    }
                )
                .transition(watchNativeTransition)
            } else if let target = store.activeReaderTarget {
                WatchSurahReaderView(
                    initialSurahNumber: target.surahNumber,
                    initialAyahNumber: target.initialAyah,
                    onClose: {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
                            store.activeReaderTarget = nil
                        }
                    }
                )
                .id(target.id)
                .transition(
                    .asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    )
                )
            } else {
                WatchQuranHomePage(
                    onSwitchToDzikir: {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
                            isDzikirMode = true
                        }
                    }
                )
                .transition(watchNativeTransition)
            }
        }
        .ignoresSafeArea()
    }
}

private struct WatchTopBlurStepPreferenceKey: PreferenceKey {
    static var defaultValue: Int = 0
    static func reduce(value: inout Int, nextValue: () -> Int) {
        value = nextValue()
    }
}

private struct WatchScrollTopBlurProbe: View {
    let spaceName: String

    var body: some View {
        GeometryReader { geo in
            let minY = geo.frame(in: .named(spaceName)).minY
            let rawProgress = min(1.0, max(0.0, (-minY - 1.0) / 22.0))
            Color.clear
                .preference(key: WatchTopBlurStepPreferenceKey.self, value: Int((rawProgress * 24.0).rounded()))
        }
        .frame(height: 0)
    }
}

@ViewBuilder
private func watchFloatingGlassBarContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
    #if compiler(>=6.2)
    if #available(watchOS 26.0, *) {
        GlassEffectContainer(spacing: 6) {
            content()
        }
    } else {
        content()
    }
    #else
    content()
    #endif
}

// MARK: - Mode 1: Minimalist Full-Bleed Al-Qur'an Home (3D Streak Moon + Bespoke Tasbih Beads Button + 114 Surahs)

struct WatchQuranHomePage: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore
    let onSwitchToDzikir: () -> Void
    @State private var topBlurStep: Int = 0

    var body: some View {
        let cfg = store.watchConfig
        let p = store.resolvedPalette
        let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: store.lastSurahNumber)
        let lastSurahTitle = repository.surah(store.lastSurahNumber)?.name ?? canonical.latin
        let lastSurahArabic = repository.surah(store.lastSurahNumber)?.arabicName ?? canonical.arabic
        let streakIllum = min(1.0, max(0.18, Double(max(1, store.streakDays % 30 == 0 && store.streakDays > 0 ? 30 : store.streakDays % 30)) / 30.0))

        ZStack(alignment: .top) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 7) {
                    WatchScrollTopBlurProbe(spaceName: "watchHomeScrollSpace")

                    // Top clearance so initial cards sit neatly below the floating blurred header while scrolling glides behind it!
                    Color.clear.frame(height: 40)

                    // Clean Hero Resume Last-Read Surah Capsule
                    Button {
                        withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
                            store.openLastRead()
                        }
                    } label: {
                        HStack(spacing: 7) {
                            WatchAppLogoGlyph(
                                size: 15,
                                color: p.isLightCanvas ? p.accent : p.primaryInk.opacity(0.92)
                            )

                            Text(lastSurahTitle)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(p.primaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.84)

                            Spacer(minLength: 4)

                            Text("\u{200F}\(lastSurahArabic)")
                                .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 14.5))
                                .foregroundStyle(p.secondaryInk)
                                .environment(\.layoutDirection, .leftToRight)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(p.secondaryInk.opacity(0.75))
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 35)
                        .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)

                    if !repository.isLoaded {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                        .padding(.vertical, 16)
                    } else {
                        ForEach(repository.surahs) { surah in
                            minimalSurahRow(surah, fontChoice: cfg.arabicFont, palette: p)
                        }
                    }
                }
                .padding(.horizontal, 11)
                .padding(.bottom, 22)
            }
            .coordinateSpace(name: "watchHomeScrollSpace")
            .onPreferenceChange(WatchTopBlurStepPreferenceKey.self) { next in
                if topBlurStep != next { topBlurStep = next }
            }
            .ignoresSafeArea()

            // Scroll-Reactive Progressive Native Optical Blur Behind Floating Top Bar
            WatchTopProgressiveBlurVeil(
                palette: p,
                scrollProgress: CGFloat(topBlurStep) / 24.0,
                height: 50
            )

            // Floating Top Header: 3D Reading-Streak Moon on Left + Bespoke Tasbih Beads Button on Right!
            watchFloatingGlassBarContainer {
                HStack(spacing: 6) {
                    WatchSelenographicMoonView(
                        diameter: 23,
                        isLightSurface: p.isLightCanvas,
                        customIllumination: streakIllum
                    )

                    if store.streakDays > 0 {
                        Text("\(store.streakDays)")
                            .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(p.secondaryInk)
                    }

                    Spacer(minLength: 4)

                    Button(action: onSwitchToDzikir) {
                        WatchTasbihBeadsGlyph(size: 15.5, color: p.primaryInk)
                            .frame(width: 30, height: 30)
                            .watchGlassOrb(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 15)
            .padding(.top, 9)
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private func minimalSurahRow(
        _ surah: WatchSurah,
        fontChoice: QuranWatchArabicFont,
        palette p: WatchThemePalette
    ) -> some View {
        Button {
            let startAyah = (surah.number == store.lastSurahNumber) ? store.lastAyahNumber : 1
            withAnimation(.spring(duration: 0.34, bounce: 0.10)) {
                store.openSurah(surah.number, ayah: startAyah)
            }
        } label: {
            HStack(spacing: 8) {
                Text("\(surah.number)")
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(p.secondaryInk)
                    .frame(minWidth: 18, alignment: .leading)

                Text(surah.name)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(p.primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 4)

                Text("\u{200F}\(surah.arabicName)")
                    .font(WatchQuranRepository.arabicFont(choice: fontChoice, size: 15))
                    .foregroundStyle(p.primaryInk.opacity(0.88))
                    .environment(\.layoutDirection, .leftToRight)
            }
            .padding(.horizontal, 12)
            .frame(height: 35)
            .watchGlassCard(cornerRadius: 13, isLight: p.isLightCanvas)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Full-Screen Edge-to-Edge Surah Reader (Verses Glide Under Blurred Floating Back · Title · Mode Controls!)

private struct WatchMushafPageGroup: Identifiable, Equatable {
    let page: Int
    let ayahs: [WatchAyah]
    var id: Int { page }
}

private struct WatchEquatableMushafPageBlock: View, Equatable {
    let group: WatchMushafPageGroup
    let arabicFont: QuranWatchArabicFont
    let arabicSize: Double
    let showTopDivider: Bool
    let palette: WatchThemePalette

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.group == rhs.group
            && lhs.arabicFont == rhs.arabicFont
            && abs(lhs.arabicSize - rhs.arabicSize) < 0.05
            && lhs.showTopDivider == rhs.showTopDivider
            && lhs.palette == rhs.palette
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 10) {
            if showTopDivider {
                Divider()
                    .overlay(palette.hairline)
            }

            Text(
                WatchArabicNumerals.attributedContinuousPassage(
                    ayahs: group.ayahs,
                    fontChoice: arabicFont,
                    fontSize: CGFloat(arabicSize),
                    textColor: palette.primaryInk,
                    medallionColor: palette.medallionGold
                )
            )
            .multilineTextAlignment(.trailing)
            .lineSpacing(6.2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .environment(\.layoutDirection, .leftToRight)
        }
    }
}

private struct WatchEquatableVerseRow: View, Equatable {
    let ayah: WatchAyah
    let language: AppLanguage
    let contentMode: QuranWatchContentMode
    let arabicFont: QuranWatchArabicFont
    let arabicSize: Double
    let translationSize: Double
    let showTransliteration: Bool
    let isLastInSurah: Bool
    let palette: WatchThemePalette

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.ayah.globalNumber == rhs.ayah.globalNumber
            && lhs.language == rhs.language
            && lhs.contentMode == rhs.contentMode
            && lhs.arabicFont == rhs.arabicFont
            && abs(lhs.arabicSize - rhs.arabicSize) < 0.05
            && abs(lhs.translationSize - rhs.translationSize) < 0.05
            && lhs.showTransliteration == rhs.showTransliteration
            && lhs.isLastInSurah == rhs.isLastInSurah
            && lhs.palette == rhs.palette
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if contentMode != .translationOnly {
                Text(
                    WatchArabicNumerals.attributedVerse(
                        arabic: ayah.arabic,
                        ayahNumber: ayah.number,
                        fontChoice: arabicFont,
                        fontSize: CGFloat(arabicSize),
                        textColor: palette.primaryInk,
                        medallionColor: palette.medallionGold
                    )
                )
                .multilineTextAlignment(.trailing)
                .lineSpacing(5.5)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .leftToRight)
            }

            if showTransliteration && contentMode != .translationOnly && !ayah.transliteration.isEmpty {
                Text(ayah.transliteration)
                    .font(.system(size: max(10.5, CGFloat(translationSize) - 1.0), weight: .regular).italic())
                    .foregroundStyle(palette.secondaryInk)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if contentMode != .arabicOnly {
                let rawTrans = ayah.translation(for: language)
                let displayTrans = (contentMode == .translationOnly) ? "\(ayah.number). \(rawTrans)" : rawTrans
                Text(displayTrans)
                    .font(.system(size: CGFloat(translationSize), weight: .regular))
                    .foregroundStyle(contentMode == .translationOnly ? palette.primaryInk : palette.secondaryInk)
                    .multilineTextAlignment(.leading)
                    .lineSpacing(2.2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !isLastInSurah {
                Divider()
                    .overlay(palette.hairline)
                    .padding(.top, 3)
            }
        }
    }
}

struct WatchSurahReaderView: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore

    let initialSurahNumber: Int
    let initialAyahNumber: Int
    let onClose: () -> Void

    @State private var currentSurahNumber: Int = 1
    @State private var latestVisibleAyahNumber: Int = 1
    @State private var showSurahQuickPicker: Bool = false
    @State private var modeBannerText: String? = nil
    @State private var modeBannerTask: Task<Void, Never>? = nil
    @State private var topBlurStep: Int = 0

    private var activeSurah: WatchSurah? {
        repository.surah(currentSurahNumber)
    }

    private func buildMushafPageGroups(for surah: WatchSurah) -> [WatchMushafPageGroup] {
        var groups: [WatchMushafPageGroup] = []
        var currentPage: Int? = nil
        var bucket: [WatchAyah] = []

        for ayah in surah.ayahs {
            if let cp = currentPage, cp != ayah.page {
                groups.append(WatchMushafPageGroup(page: cp, ayahs: bucket))
                bucket = [ayah]
                currentPage = ayah.page
            } else {
                currentPage = ayah.page
                bucket.append(ayah)
            }
        }
        if let cp = currentPage, !bucket.isEmpty {
            groups.append(WatchMushafPageGroup(page: cp, ayahs: bucket))
        }
        return groups
    }

    private func modeTitle(_ mode: QuranWatchContentMode, lang: AppLanguage) -> String {
        switch mode {
        case .arabicAndTranslation:
            return AppLanguage.m(lang, en: "Full", id: "Lengkap", ms: "Lengkap")
        case .arabicOnly:
            return "Mushaf"
        case .translationOnly:
            return AppLanguage.m(lang, en: "Meaning", id: "Arti", ms: "Makna")
        }
    }

    var body: some View {
        let lang = store.language
        let cfg = store.watchConfig
        let p = store.resolvedPalette
        let isContinuousMushaf = (cfg.contentMode == .arabicOnly)

        ZStack(alignment: .top) {
            if let surah = activeSurah {
                let pageGroups = isContinuousMushaf ? buildMushafPageGroups(for: surah) : []

                // Full-Screen Edge-to-Edge ScrollView — Verses Glide All the Way Under the Floating Blurred Top Controls!
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            WatchScrollTopBlurProbe(spaceName: "watchReaderScrollSpace")

                            Color.clear
                                .frame(height: 40)
                                .id("watch-surah-top")

                            // Standard Mushaf Bismillah Header (Automatically shown except Surah 1 & Surah 9)
                            if surah.showHeaderBismillah && surah.number != 1 && surah.number != 9 && cfg.contentMode != .translationOnly {
                                Text(WatchQuranRepository.bismillahArabic)
                                    .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: max(16.5, CGFloat(cfg.arabicFontSize) - 3.0)))
                                    .foregroundStyle(p.primaryInk.opacity(0.86))
                                    .multilineTextAlignment(.trailing)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                    .environment(\.layoutDirection, .leftToRight)
                                    .padding(.bottom, 2)
                            }

                            if isContinuousMushaf {
                                ForEach(Array(pageGroups.enumerated()), id: \.element.id) { idx, group in
                                    WatchEquatableMushafPageBlock(
                                        group: group,
                                        arabicFont: cfg.arabicFont,
                                        arabicSize: cfg.arabicFontSize,
                                        showTopDivider: idx > 0,
                                        palette: p
                                    )
                                    .equatable()
                                    .id("page-\(group.page)")
                                    .onAppear {
                                        if let firstAy = group.ayahs.first {
                                            latestVisibleAyahNumber = firstAy.number
                                            store.scheduleScrollReadingSpot(surah: surah, ayah: firstAy)
                                        }
                                    }
                                }
                            } else {
                                ForEach(surah.ayahs) { ayah in
                                    WatchEquatableVerseRow(
                                        ayah: ayah,
                                        language: lang,
                                        contentMode: cfg.contentMode,
                                        arabicFont: cfg.arabicFont,
                                        arabicSize: cfg.arabicFontSize,
                                        translationSize: cfg.translationFontSize,
                                        showTransliteration: cfg.showTransliteration,
                                        isLastInSurah: ayah.number == surah.ayahCount,
                                        palette: p
                                    )
                                    .equatable()
                                    .id(ayah.number)
                                    .onAppear {
                                        latestVisibleAyahNumber = ayah.number
                                        store.scheduleScrollReadingSpot(surah: surah, ayah: ayah)
                                    }
                                }
                            }

                            if surah.number < 114, let nextS = repository.surah(surah.number + 1) {
                                Button {
                                    withAnimation(.spring(duration: 0.30, bounce: 0.08)) {
                                        currentSurahNumber = nextS.number
                                        latestVisibleAyahNumber = 1
                                    }
                                    if let firstA = nextS.ayahs.first {
                                        store.flushReadingSpotImmediately(surah: nextS, ayah: firstA)
                                    }
                                    WatchHaptics.success(enabled: cfg.crownHapticsEnabled)
                                    withAnimation(.spring(duration: 0.28)) {
                                        proxy.scrollTo("watch-surah-top", anchor: .top)
                                    }
                                } label: {
                                    HStack {
                                        Text(nextS.name)
                                            .font(.system(size: 12.5, weight: .semibold))
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 10, weight: .bold))
                                    }
                                    .foregroundStyle(p.primaryInk)
                                    .padding(.horizontal, 14)
                                    .frame(height: 35)
                                    .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                                }
                                .buttonStyle(.plain)
                                .padding(.top, 4)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 22)
                    }
                    .coordinateSpace(name: "watchReaderScrollSpace")
                    .onPreferenceChange(WatchTopBlurStepPreferenceKey.self) { next in
                        if topBlurStep != next { topBlurStep = next }
                    }
                    .ignoresSafeArea()
                    .onAppear {
                        currentSurahNumber = initialSurahNumber
                        latestVisibleAyahNumber = initialAyahNumber
                        if let ay = repository.ayah(surah: initialSurahNumber, ayah: initialAyahNumber) {
                            store.flushReadingSpotImmediately(surah: surah, ayah: ay)
                        }
                        if initialAyahNumber > 1 {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                                if isContinuousMushaf, let ay = repository.ayah(surah: initialSurahNumber, ayah: initialAyahNumber) {
                                    proxy.scrollTo("page-\(ay.page)", anchor: .top)
                                } else {
                                    proxy.scrollTo(initialAyahNumber, anchor: .top)
                                }
                            }
                        }
                    }
                    .onDisappear {
                        if let ay = repository.ayah(surah: surah.number, ayah: latestVisibleAyahNumber) {
                            store.flushReadingSpotImmediately(surah: surah, ayah: ay)
                        }
                    }
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Scroll-Reactive Progressive Native Optical Blur Behind Floating Top Controls!
            WatchTopProgressiveBlurVeil(
                palette: p,
                scrollProgress: CGFloat(topBlurStep) / 24.0,
                height: 52
            )

            // Floating watchOS 26 / 27 Liquid Glass Controls: [ < ] · [ Pure Icon-Free Surah Title ] · [ Mode ]
            watchFloatingGlassBarContainer {
                HStack(spacing: 5) {
                    Button(action: onClose) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(p.primaryInk)
                            .frame(width: 28, height: 28)
                            .watchGlassOrb(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 2)

                    Button {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        showSurahQuickPicker = true
                    } label: {
                        Text(activeSurah?.name ?? "Al-Qur'an")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(p.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .padding(.horizontal, 13)
                            .frame(height: 28)
                            .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 2)

                    Button {
                        let next = withAnimation(.spring(duration: 0.32, bounce: 0.10)) {
                            store.cycleContentMode()
                        }
                        modeBannerTask?.cancel()
                        withAnimation(.spring(duration: 0.24)) {
                            modeBannerText = modeTitle(next, lang: lang)
                        }
                        modeBannerTask = Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 1_050_000_000)
                            guard !Task.isCancelled else { return }
                            withAnimation(.spring(duration: 0.24)) {
                                modeBannerText = nil
                            }
                        }
                    } label: {
                        Image(systemName: cfg.contentMode.modeSymbolName)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(p.primaryInk)
                            .frame(width: 28, height: 28)
                            .watchGlassOrb(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 9)

            if let banner = modeBannerText {
                Text(banner)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.primaryInk)
                    .padding(.horizontal, 12)
                    .frame(height: 25)
                    .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                    .padding(.top, 42)
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { val in
                    if val.startLocation.x < 28 && val.translation.width > 42 && abs(val.translation.height) < 36 {
                        onClose()
                    }
                }
        )
        .sheet(isPresented: $showSurahQuickPicker) {
            ZStack {
                WatchAtmosphericBackdrop(
                    backdropStyle: cfg.backdropStyle,
                    appThemeRaw: store.appThemeRaw
                )

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 6.5) {
                        ForEach(repository.surahs) { s in
                            let isCurrent = (s.number == currentSurahNumber)
                            Button {
                                WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                                currentSurahNumber = s.number
                                latestVisibleAyahNumber = 1
                                if let firstA = s.ayahs.first {
                                    store.flushReadingSpotImmediately(surah: s, ayah: firstA)
                                }
                                showSurahQuickPicker = false
                            } label: {
                                HStack(spacing: 8) {
                                    Text("\(s.number)")
                                        .font(.system(size: 10.5, weight: .semibold, design: .rounded).monospacedDigit())
                                        .foregroundStyle(p.secondaryInk)
                                        .frame(minWidth: 18, alignment: .leading)

                                    Text(s.name)
                                        .font(.system(size: 12.2, weight: isCurrent ? .semibold : .medium))
                                        .foregroundStyle(p.primaryInk)
                                        .lineLimit(1)

                                    Spacer(minLength: 4)

                                    Text("\u{200F}\(s.arabicName)")
                                        .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 14.5))
                                        .foregroundStyle(p.primaryInk.opacity(0.88))
                                        .environment(\.layoutDirection, .leftToRight)
                                }
                                .padding(.horizontal, 11)
                                .frame(height: 34)
                                .watchGlassCard(cornerRadius: 13, prominent: isCurrent, isLight: p.isLightCanvas)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                }
            }
        }
    }
}

// MARK: - Mode 2: Center Hero 3D Rotating Moon Dzikir Sanctuary (Zero Water Wave · Native watchOS Wheel Picker Sheet!)

struct WatchDzikirSanctuaryPage: View {
    @EnvironmentObject private var store: WatchQuranStore
    let onSwitchToQuran: () -> Void

    @State private var crownAccumulator: Double = 0
    @State private var lastCrownStep: Int = 0
    @State private var moonPulse: Bool = false
    @State private var showNativePhraseWheelSheet: Bool = false

    private func triggerDzikirStep() {
        store.incrementTasbih()
        withAnimation(.spring(duration: 0.18, bounce: 0.22)) {
            moonPulse = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            withAnimation(.spring(duration: 0.28, bounce: 0.12)) {
                moonPulse = false
            }
        }
    }

    var body: some View {
        let cfg = store.watchConfig
        let p = store.resolvedPalette
        let dhikr = store.currentDhikr
        let cycle = max(1, store.tasbihCycle)
        let within = store.tasbihCount % cycle
        let completedJustNow = (store.tasbihCount > 0 && within == 0)
        let displayWithin = completedJustNow ? cycle : within
        let progress = Double(displayWithin) / Double(cycle)
        let completedRounds = store.tasbihCount / cycle
        // Central 3D Moon illumination grows smoothly from rich crescent (0.28) to luminous Full Moon (1.00) across the cycle,
        // while rotating 360° around its 3D lunar axis on EVERY Dzikir count!
        let centralLunarIllumination = 0.26 + 0.74 * progress
        let spaceInk = Color.white
        let spaceSecondary = Color.white.opacity(0.68)
        let spaceGold = Color(red: 0.96, green: 0.82, blue: 0.52)

        ZStack {
            // Real Deep Outer-Space Starfield & Milky Way Galactic Dust Backdrop (160+ Twinkling Blackbody Stars!)
            WatchDeepSpaceCosmosBackdrop(
                themeTint: p.isLightCanvas ? p.accent : p.canvasTop
            )

            VStack(spacing: 4) {
                // Top Minimal Row: Crisp Luminous Count on Left + Single Official App Logo Button on Right!
                watchFloatingGlassBarContainer {
                    HStack(alignment: .center, spacing: 4) {
                        HStack(alignment: .firstTextBaseline, spacing: 2.5) {
                            Text("\(displayWithin)")
                                .font(.system(size: 18, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(spaceInk)
                                .contentTransition(.numericText())

                            Text("/\(cycle)")
                                .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(spaceSecondary)

                            if completedRounds > 0 {
                                Text("· \(completedRounds)×")
                                    .font(.system(size: 10.5, weight: .semibold, design: .rounded).monospacedDigit())
                                    .foregroundStyle(spaceGold)
                            }
                        }

                        Spacer(minLength: 4)

                        Button(action: onSwitchToQuran) {
                            WatchAppLogoGlyph(size: 16.5, color: spaceInk)
                                .frame(width: 30, height: 30)
                                .watchGlassOrb(prominent: true, isLight: false)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 15)
                .padding(.top, 9)

                Spacer(minLength: 0)

                // CENTERPIECE: Free-Floating Glowing 3D Selenographic Moon in Deep Starry Outer Space (ZERO Artificial Ring!)
                WatchSelenographicMoonView(
                    diameter: 90,
                    isLightSurface: false,
                    customIllumination: centralLunarIllumination,
                    customRotationStep: store.tasbihCount,
                    isFullMoonMilestone: completedJustNow,
                    radiatesInDeepSpace: true
                )
                .scaleEffect(moonPulse ? 0.945 : 1.0)
                .contentShape(Circle())
                .onTapGesture {
                    triggerDzikirStep()
                }
                .onLongPressGesture(minimumDuration: 0.55) {
                    store.resetTasbih()
                }

                Spacer(minLength: 0)

                // Truly Native watchOS 26 / 27 Liquid Glass Dhikr Phrase Button Floating Over Deep Space
                Button {
                    WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                    showNativePhraseWheelSheet = true
                } label: {
                    HStack(spacing: 6) {
                        WatchOverflowMarqueeText(
                            text: dhikr.latin,
                            font: .system(size: 11.5, weight: .semibold),
                            color: spaceInk,
                            speed: 20.0,
                            gap: 24.0,
                            height: 22
                        )
                        .frame(maxWidth: .infinity)

                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(spaceSecondary)
                    }
                    .padding(.horizontal, 13)
                    .frame(height: 31)
                    .watchGlassCapsule(prominent: true, isLight: false)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 13)
                .padding(.bottom, 10)
            }
        }
        .environment(\.colorScheme, .dark)
        .ignoresSafeArea()
        .focusable(true)
        .digitalCrownRotation(
            $crownAccumulator,
            from: -10000,
            through: 10000,
            by: 1.0,
            sensitivity: .medium,
            isContinuous: true,
            isHapticFeedbackEnabled: cfg.crownHapticsEnabled
        )
        .onChange(of: crownAccumulator) { _, nextVal in
            let step = Int(nextVal.rounded())
            if step != lastCrownStep {
                lastCrownStep = step
                triggerDzikirStep()
            }
        }
        .sheet(isPresented: $showNativePhraseWheelSheet) {
            WatchNativeDhikrWheelPickerSheet()
                .environmentObject(store)
        }
    }
}

/// Genuine native watchOS `.pickerStyle(.wheel)` Digital Crown Dhikr Selector + Cycle Toggle
private struct WatchNativeDhikrWheelPickerSheet: View {
    @EnvironmentObject private var store: WatchQuranStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let cfg = store.watchConfig
        let p = store.resolvedPalette
        let dhikr = store.currentDhikr

        ZStack {
            WatchDeepSpaceCosmosBackdrop(
                themeTint: p.isLightCanvas ? p.accent : p.canvasTop,
                starCount: 110
            )

            VStack(spacing: 6) {
                WatchOverflowMarqueeText(
                    text: dhikr.arabic,
                    font: WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 16),
                    color: .white,
                    isRTL: true,
                    speed: 20.0,
                    gap: 26.0,
                    height: 23
                )
                .padding(.horizontal, 10)

                Picker(
                    AppLanguage.m(store.language, en: "Dhikr", id: "Dzikir", ms: "Zikir"),
                    selection: Binding(
                        get: { store.tasbihPhraseIdx },
                        set: { next in
                            store.selectDhikrPhrase(next)
                        }
                    )
                ) {
                    ForEach(WatchDhikrPhrase.catalog) { item in
                        Text(item.latin)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .lineLimit(1)
                            .tag(item.index)
                    }
                }
                .pickerStyle(.wheel)
                .labelsHidden()
                .frame(maxHeight: .infinity)

                HStack(spacing: 6) {
                    Button {
                        store.toggleTasbihCycle()
                    } label: {
                        Text("\(store.tasbihCycle)×")
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 12)
                            .frame(height: 28)
                            .watchGlassCapsule(isLight: false)
                    }
                    .buttonStyle(.plain)

                    Button {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        dismiss()
                    } label: {
                        Text(AppLanguage.m(store.language, en: "Done", id: "Selesai", ms: "Selesai"))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 28)
                            .watchGlassCapsule(prominent: true, isLight: false)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 4)
            }
            .padding(.top, 4)
        }
        .environment(\.colorScheme, .dark)
    }
}
