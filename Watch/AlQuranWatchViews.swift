import SwiftUI

// MARK: - Al-Qur'an for Apple Watch (Pure Minimalist 2-Mode Sanctuary: Al-Qur'an & Dzikir)
// - ZERO bottom pillbar navbar · ZERO Hijri text clutter · ZERO search button clutter
// - ONE single Liquid Glass button toggling Al-Qur'an <-> Dzikir (using official ThuluthCalligraphyMark app logo!)
// - Continuous flowing Mushaf mode (`berkelanjutan` right-aligned with pixel-exact iPhone gold verse medallions)
// - Dzikir-linked 3D Waxing Moon + iPhone-matched Liquid Water-Wave Ripples & Rising Tide + Horizontal Phrase WheelPicker + Auto-Marquee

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

    var body: some View {
        let cfg = store.watchConfig

        NavigationStack {
            ZStack {
                WatchAtmosphericBackdrop(
                    backdropStyle: cfg.backdropStyle,
                    appThemeRaw: store.appThemeRaw
                )

                if isDzikirMode {
                    WatchDzikirSanctuaryPage(
                        onSwitchToQuran: {
                            WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                            withAnimation(.spring(duration: 0.28, bounce: 0.10)) {
                                isDzikirMode = false
                            }
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                } else {
                    WatchQuranHomePage(
                        onSwitchToDzikir: {
                            WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                            withAnimation(.spring(duration: 0.28, bounce: 0.10)) {
                                isDzikirMode = true
                            }
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
            .navigationDestination(item: $store.activeReaderTarget) { target in
                WatchSurahReaderView(
                    initialSurahNumber: target.surahNumber,
                    initialAyahNumber: target.initialAyah
                )
            }
        }
    }
}

// MARK: - Mode 1: Ultra-Clean Minimalist Al-Qur'an Home (3D Streak Moon + 1-Tap Dzikir Button + Resume + 114 Surahs)

struct WatchQuranHomePage: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore
    let onSwitchToDzikir: () -> Void

    var body: some View {
        let cfg = store.watchConfig
        let p = store.resolvedPalette
        let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: store.lastSurahNumber)
        let lastSurahTitle = repository.surah(store.lastSurahNumber)?.name ?? canonical.latin
        let lastSurahArabic = repository.surah(store.lastSurahNumber)?.arabicName ?? canonical.arabic
        // Moon illumination reflects reading consistency (waxing across 30-day streak cycle, min soft crescent)
        let streakIllum = min(1.0, max(0.18, Double(max(1, store.streakDays % 30 == 0 && store.streakDays > 0 ? 30 : store.streakDays % 30)) / 30.0))

        ScrollView {
            LazyVStack(alignment: .leading, spacing: 7) {
                // Minimalist Header: 3D Reading-Streak Moon on Left + Single 1-Tap Dzikir Switch Orb on Right (Zero Hijri Text, Zero Search!)
                HStack(spacing: 6) {
                    WatchSelenographicMoonView(
                        diameter: 24,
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
                        Image(systemName: "circle.dotted")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(p.primaryInk)
                            .frame(width: 31, height: 31)
                            .watchGlassOrb(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 5)
                .padding(.top, 2)

                // Clean Hero Resume Last-Read Surah Capsule
                Button {
                    store.openLastRead()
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

                // Pure Minimalist 114 Surah List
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
            .padding(.horizontal, 10)
            .padding(.top, 2)
            .padding(.bottom, 16)
        }
    }

    @ViewBuilder
    private func minimalSurahRow(
        _ surah: WatchSurah,
        fontChoice: QuranWatchArabicFont,
        palette p: WatchThemePalette
    ) -> some View {
        Button {
            let startAyah = (surah.number == store.lastSurahNumber) ? store.lastAyahNumber : 1
            store.openSurah(surah.number, ayah: startAyah)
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

// MARK: - Continuous Flowing Mushaf Page Block & Clean Verse-by-Verse Reader (Icon-Free Surah Pillbar!)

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

    @State private var currentSurahNumber: Int = 1
    @State private var latestVisibleAyahNumber: Int = 1
    @State private var showSurahQuickPicker: Bool = false
    @State private var modeBannerText: String? = nil
    @State private var modeBannerTask: Task<Void, Never>? = nil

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
            return AppLanguage.m(lang, en: "Mushaf", id: "Mushaf", ms: "Mushaf")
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
            WatchAtmosphericBackdrop(
                backdropStyle: cfg.backdropStyle,
                appThemeRaw: store.appThemeRaw
            )

            if let surah = activeSurah {
                let pageGroups = isContinuousMushaf ? buildMushafPageGroups(for: surah) : []

                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            // Pure Center Surah Name Pillbar — ZERO Icons Inside!
                            Button {
                                WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                                showSurahQuickPicker = true
                            } label: {
                                Text(surah.name)
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(p.primaryInk)
                                    .lineLimit(1)
                                    .padding(.horizontal, 14)
                                    .frame(height: 26)
                                    .watchGlassCapsule(isLight: p.isLightCanvas)
                            }
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity, alignment: .center)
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
                                // Continuous Inline Mushaf Flow (`berkelanjutan` matching iPhone Mushaf view!)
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
                                    currentSurahNumber = nextS.number
                                    latestVisibleAyahNumber = 1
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
                        .padding(.horizontal, 11)
                        .padding(.top, 2)
                        .padding(.bottom, 16)
                    }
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
            }

            if let banner = modeBannerText {
                Text(banner)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.primaryInk)
                    .padding(.horizontal, 12)
                    .frame(height: 25)
                    .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                    .padding(.top, 4)
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    .allowsHitTesting(false)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    let next = store.cycleContentMode()
                    modeBannerTask?.cancel()
                    withAnimation(.spring(duration: 0.24)) {
                        modeBannerText = modeTitle(next, lang: lang)
                    }
                    modeBannerTask = Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 1_100_000_000)
                        guard !Task.isCancelled else { return }
                        withAnimation(.spring(duration: 0.24)) {
                            modeBannerText = nil
                        }
                    }
                } label: {
                    Image(systemName: cfg.contentMode.modeSymbolName)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(p.primaryInk)
                }
            }
        }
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

// MARK: - Mode 2: Lunar Water-Wave Dzikir Sanctuary (Dzikir-Driven 3D Moon + Water Ripples & Tide + App Logo Button + Horizontal WheelPicker!)

struct WatchDzikirSanctuaryPage: View {
    @EnvironmentObject private var store: WatchQuranStore
    let onSwitchToQuran: () -> Void

    @State private var crownAccumulator: Double = 0
    @State private var lastCrownStep: Int = 0
    @State private var waterImpulses: [WatchWaterWaveImpulse] = []
    @State private var pruneTask: Task<Void, Never>? = nil
    @State private var orbPulse: Bool = false

    private func triggerDzikirPulse() {
        store.incrementTasbih()
        let now = Date.timeIntervalSinceReferenceDate
        waterImpulses.append(WatchWaterWaveImpulse(startTime: now))
        if waterImpulses.count > 5 {
            waterImpulses.removeFirst(waterImpulses.count - 5)
        }
        withAnimation(.spring(duration: 0.18, bounce: 0.25)) {
            orbPulse = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            withAnimation(.spring(duration: 0.28, bounce: 0.15)) {
                orbPulse = false
            }
        }
        pruneTask?.cancel()
        pruneTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_900_000_000)
            guard !Task.isCancelled else { return }
            let cutoff = Date.timeIntervalSinceReferenceDate - WatchDzikirWaterRippleField.lifetime
            waterImpulses.removeAll { $0.startTime < cutoff }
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
        // 3D Moon illumination waxes directly from thin crescent (0.10) at 0/33 to luminous Full Moon (1.00) at 33/33!
        let dzikirLunarIllumination = 0.10 + 0.90 * progress
        let waterTint = p.isLightCanvas ? p.accent : (completedJustNow ? p.medallionGold : p.accent)

        ZStack {
            // Outward-Radiating Calm-Water Dipole Ripples (Matching iPhone Tasbih Water Waves!)
            WatchDzikirWaterRippleField(
                impulses: waterImpulses,
                tint: waterTint,
                isLightCanvas: p.isLightCanvas
            )

            VStack(spacing: 4) {
                // Ultra-Minimal Header: Dzikir-Phase 3D Waxing Moon on Left + Single Official App Logo Button on Right!
                HStack(spacing: 5) {
                    WatchSelenographicMoonView(
                        diameter: 23,
                        isLightSurface: p.isLightCanvas,
                        customIllumination: dzikirLunarIllumination,
                        customRotationStep: store.tasbihCount,
                        isFullMoonMilestone: completedJustNow
                    )

                    if completedRounds > 0 {
                        Text("\(completedRounds)×")
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(completedJustNow ? p.medallionGold : p.secondaryInk)
                            .contentTransition(.numericText())
                    }

                    Spacer(minLength: 4)

                    // Single 1-Tap Switch Back to Al-Qur'an Using the Official App Logo!
                    Button(action: onSwitchToQuran) {
                        WatchAppLogoGlyph(size: 16.5, color: p.primaryInk)
                            .frame(width: 31, height: 31)
                            .watchGlassOrb(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 13)
                .padding(.top, 2)

                // Zero-Truncation Arabic Dhikr Line (Smoothly Marquee-Scrolls Horizontally If Too Long!)
                WatchOverflowMarqueeText(
                    text: dhikr.arabic,
                    font: WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 16.5),
                    color: p.primaryInk,
                    isRTL: true,
                    speed: 20.0,
                    gap: 28.0,
                    height: 24
                )
                .padding(.horizontal, 12)

                Spacer(minLength: 0)

                // Central Liquid Water-Wave Dzikir Orb (Tap or Digital Crown to Recite; Long-Press to Reset!)
                ZStack {
                    // Rising Lunar-Pulled Tidal Water Wave Inside the Circle
                    WatchLiquidTideOrbFill(
                        progress: progress,
                        waveEnergy: waterImpulses.isEmpty ? 0.15 : 1.0,
                        waterTint: waterTint,
                        isLightCanvas: p.isLightCanvas
                    )
                    .clipShape(Circle())

                    // Subtle Glass Rim + 33-Cycle Progress Ring
                    Circle()
                        .strokeBorder(p.hairline, lineWidth: 0.85)

                    Circle()
                        .trim(from: 0, to: max(0.01, CGFloat(progress)))
                        .stroke(
                            completedJustNow ? p.medallionGold : waterTint,
                            style: StrokeStyle(lineWidth: 2.6, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .padding(1.5)
                        .animation(.spring(duration: 0.28, bounce: 0.08), value: progress)

                    VStack(spacing: 1) {
                        Text("\(displayWithin)")
                            .font(.system(size: 27, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(p.primaryInk)
                            .contentTransition(.numericText())

                        Text("/ \(cycle)")
                            .font(.system(size: 10, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(p.secondaryInk)
                    }
                }
                .frame(width: 96, height: 96)
                .watchGlassOrb(prominent: true, isLight: p.isLightCanvas)
                .scaleEffect(orbPulse ? 0.94 : 1.0)
                .contentShape(Circle())
                .onTapGesture {
                    triggerDzikirPulse()
                }
                .onLongPressGesture(minimumDuration: 0.55) {
                    store.resetTasbih()
                }

                Spacer(minLength: 0)

                // Sleek Horizontal WheelPicker for Dhikr Phrases (Auto-Marquee Horizontally When Phrase Exceeds Pill!)
                WatchHorizontalDhikrWheelPicker(
                    phrases: WatchDhikrPhrase.catalog,
                    selectedIndex: store.tasbihPhraseIdx,
                    palette: p,
                    hapticsEnabled: cfg.crownHapticsEnabled,
                    onSelect: { nextIdx in
                        store.selectDhikrPhrase(nextIdx)
                    }
                )
                .padding(.horizontal, 10)
                .padding(.bottom, 5)
            }
        }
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
                triggerDzikirPulse()
            }
        }
    }
}
