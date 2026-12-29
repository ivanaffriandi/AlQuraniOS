import SwiftUI

// MARK: - Al-Qur'an for Apple Watch (Pure 2-Mode Sanctuary: Al-Qur'an & Dzikir)
// - ZERO bottom pillbar navbar · ONE single Liquid Glass button directly toggling Al-Qur'an <-> Dzikir
// - Real 3D Rotating Selenographic Moon in header · Instant 114 Surah List & Search
// - Pixel-exact iPhone gold verse medallions (100% Rata Kanan) · Uncut spacious Dzikir & Digital Crown counter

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

// MARK: - Mode 1: Al-Qur'an (3D Rotating Moon + Single Switch Button to Dzikir + Search + 114 Surahs)

struct WatchQuranHomePage: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore
    let onSwitchToDzikir: () -> Void

    private enum BrowseMode: String, CaseIterable, Identifiable {
        case surah
        case juz
        var id: String { rawValue }
    }

    @State private var browseMode: BrowseMode = .surah
    @State private var searchText: String = ""
    @State private var isSearchExpanded: Bool = false

    var body: some View {
        let lang = store.language
        let cfg = store.watchConfig
        let p = store.resolvedPalette
        let hijri = QuranWidgetSharedBridge.canonicalHijriInfo(
            for: Date(),
            methodRaw: store.hijriMethodRaw,
            dayOffset: store.hijriDayOffset,
            lang: lang
        )
        let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: store.lastSurahNumber)
        let lastSurahTitle = repository.surah(store.lastSurahNumber)?.name ?? canonical.latin
        let quickJump = repository.parseQuickJump(searchText)
        let trimmedQuery = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        ScrollView {
            LazyVStack(alignment: .leading, spacing: 7.5) {
                // Top Header: Real 3D Rotating Selenographic Moon + Hijri Date + Search + Single Switch Button to Dzikir!
                HStack(spacing: 6) {
                    WatchSelenographicMoonView(
                        hijriDay: hijri.day,
                        diameter: 24,
                        isLightSurface: p.isLightCanvas
                    )

                    Text("\(hijri.day) \(hijri.monthName)")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(p.primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                    Spacer(minLength: 4)

                    Button {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        withAnimation(.spring(duration: 0.25)) {
                            isSearchExpanded.toggle()
                            if !isSearchExpanded {
                                searchText = ""
                            }
                        }
                    } label: {
                        Image(systemName: isSearchExpanded ? "xmark" : "magnifyingglass")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(p.primaryInk)
                            .frame(width: 31, height: 31)
                            .watchGlassOrb(prominent: isSearchExpanded, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)

                    // Single One-Tap Mode Toggle Button -> Switches directly to Dzikir!
                    Button(action: onSwitchToDzikir) {
                        Image(systemName: "circle.dotted")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(p.primaryInk)
                            .frame(width: 31, height: 31)
                            .watchGlassOrb(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 4)
                .padding(.top, 2)

                if isSearchExpanded {
                    TextField(
                        AppLanguage.m(lang, en: "Search Surah or 2:255", id: "Cari Surah / 2:255", ms: "Cari Surah / 2:255"),
                        text: $searchText
                    )
                    .font(.system(size: 12.5))
                    .foregroundStyle(p.primaryInk)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(.horizontal, 12)
                    .frame(height: 33)
                    .watchGlassCapsule(isLight: p.isLightCanvas)
                } else {
                    // Quick Continue Last Read Surah Capsule
                    Button {
                        store.openLastRead()
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "book.closed.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(p.isLightCanvas ? p.accent : p.primaryInk.opacity(0.90))

                            Text(lastSurahTitle)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(p.primaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)

                            Spacer(minLength: 2)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(p.secondaryInk)
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)

                    // Clean 114 Surah / 30 Juz Filter
                    HStack(spacing: 6) {
                        ForEach(BrowseMode.allCases) { mode in
                            let selected = (browseMode == mode)
                            let titleText = (mode == .surah)
                                ? "114 Surah"
                                : AppLanguage.m(lang, en: "30 Juz", id: "30 Juz", ms: "30 Juzuk")
                            Button {
                                guard browseMode != mode else { return }
                                WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                                withAnimation(.spring(duration: 0.24)) {
                                    browseMode = mode
                                }
                            } label: {
                                Text(titleText)
                                    .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? p.primaryInk : p.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 29)
                                    .watchGlassCapsule(prominent: selected, isLight: p.isLightCanvas)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if let quickJump {
                    let sObj = repository.surah(quickJump.surahNumber)
                    Button {
                        store.openSurah(quickJump.surahNumber, ayah: quickJump.initialAyah)
                    } label: {
                        HStack {
                            Text(sObj?.name ?? "Surah \(quickJump.surahNumber)")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(p.primaryInk)
                            Spacer()
                            Image(systemName: "arrow.right")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(p.secondaryInk)
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)
                }

                if !repository.isLoaded {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                    .padding(.vertical, 16)
                } else if !trimmedQuery.isEmpty {
                    ForEach(repository.filterSurahs(trimmedQuery)) { surah in
                        surahListRow(surah, lang: lang, fontChoice: cfg.arabicFont, palette: p)
                    }
                } else if browseMode == .surah {
                    ForEach(repository.surahs) { surah in
                        surahListRow(surah, lang: lang, fontChoice: cfg.arabicFont, palette: p)
                    }
                } else {
                    ForEach(repository.juzList) { jInfo in
                        Button {
                            store.openSurah(jInfo.startSurahNumber, ayah: jInfo.startAyahNumber)
                        } label: {
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Juz \(jInfo.juz)")
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(p.primaryInk)
                                    Text(jInfo.startSurahName)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(p.secondaryInk)
                                }
                                Spacer(minLength: 4)
                                Text("\u{200F}\(jInfo.startSurahArabic)")
                                    .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 15.5))
                                    .foregroundStyle(p.primaryInk.opacity(0.90))
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .watchGlassCard(cornerRadius: 14, isLight: p.isLightCanvas)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 9)
            .padding(.top, 2)
            .padding(.bottom, 16)
        }
    }

    @ViewBuilder
    private func surahListRow(
        _ surah: WatchSurah,
        lang: AppLanguage,
        fontChoice: QuranWatchArabicFont,
        palette p: WatchThemePalette
    ) -> some View {
        let verseWord = AppLanguage.m(lang, en: "verses", id: "ayat", ms: "ayat")
        Button {
            let startAyah = (surah.number == store.lastSurahNumber) ? store.lastAyahNumber : 1
            store.openSurah(surah.number, ayah: startAyah)
        } label: {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1.5) {
                    Text("\(surah.number). \(surah.name)")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(p.primaryInk)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("\(surah.ayahCount) \(verseWord)")
                        .font(.system(size: 10.2, weight: .regular).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                }

                Spacer(minLength: 4)

                Text("\u{200F}\(surah.arabicName)")
                    .font(WatchQuranRepository.arabicFont(choice: fontChoice, size: 15.5))
                    .foregroundStyle(p.primaryInk.opacity(0.90))
                    .environment(\.layoutDirection, .leftToRight)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .watchGlassCard(cornerRadius: 14, isLight: p.isLightCanvas)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Pure Scrollable Surah Reader (Pixel-Exact iPhone Gold Medallions · 100% Rata Kanan · Quick List/Search · Mode Switch)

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
    @State private var quickPickerSearch: String = ""
    @State private var modeBannerText: String? = nil
    @State private var modeBannerTask: Task<Void, Never>? = nil

    private var activeSurah: WatchSurah? {
        repository.surah(currentSurahNumber)
    }

    private func modeTitle(_ mode: QuranWatchContentMode, lang: AppLanguage) -> String {
        switch mode {
        case .arabicAndTranslation:
            return AppLanguage.m(lang, en: "Full", id: "Lengkap", ms: "Lengkap")
        case .arabicOnly:
            return AppLanguage.m(lang, en: "Arabic", id: "Arab", ms: "Arab")
        case .translationOnly:
            return AppLanguage.m(lang, en: "Meaning", id: "Arti", ms: "Makna")
        }
    }

    var body: some View {
        let lang = store.language
        let cfg = store.watchConfig
        let p = store.resolvedPalette

        ZStack(alignment: .top) {
            WatchAtmosphericBackdrop(
                backdropStyle: cfg.backdropStyle,
                appThemeRaw: store.appThemeRaw
            )

            if let surah = activeSurah {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 14) {
                            // Tappable Surah Header Pill -> Instant 114 Surah List & Search!
                            Button {
                                WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                                quickPickerSearch = ""
                                showSurahQuickPicker = true
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "list.bullet")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(p.secondaryInk)
                                    Text(surah.name)
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundStyle(p.primaryInk)
                                    Image(systemName: "magnifyingglass")
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(p.secondaryInk)
                                }
                                .padding(.horizontal, 11)
                                .frame(height: 27)
                                .watchGlassCapsule(isLight: p.isLightCanvas)
                            }
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity, alignment: .center)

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

                            if surah.number < 114, let nextS = repository.surah(surah.number + 1) {
                                Button {
                                    currentSurahNumber = nextS.number
                                    latestVisibleAyahNumber = 1
                                    if let firstA = nextS.ayahs.first {
                                        store.flushReadingSpotImmediately(surah: nextS, ayah: firstA)
                                    }
                                    WatchHaptics.success(enabled: cfg.crownHapticsEnabled)
                                    withAnimation(.spring(duration: 0.28)) {
                                        proxy.scrollTo(1, anchor: .top)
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
                                proxy.scrollTo(initialAyahNumber, anchor: .top)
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
                    .frame(height: 26)
                    .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                    .padding(.top, 4)
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    .allowsHitTesting(false)
            }
        }
        .navigationTitle(activeSurah?.name ?? "Al-Qur'an")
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
                        try? await Task.sleep(nanoseconds: 1_150_000_000)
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
                        TextField(
                            AppLanguage.m(lang, en: "Search Surah", id: "Cari Surah", ms: "Cari Surah"),
                            text: $quickPickerSearch
                        )
                        .font(.system(size: 12.5))
                        .foregroundStyle(p.primaryInk)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(.horizontal, 12)
                        .frame(height: 33)
                        .watchGlassCapsule(isLight: p.isLightCanvas)

                        let list = quickPickerSearch.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? repository.surahs
                            : repository.filterSurahs(quickPickerSearch)

                        ForEach(list) { s in
                            Button {
                                WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                                currentSurahNumber = s.number
                                latestVisibleAyahNumber = 1
                                if let firstA = s.ayahs.first {
                                    store.flushReadingSpotImmediately(surah: s, ayah: firstA)
                                }
                                showSurahQuickPicker = false
                            } label: {
                                HStack {
                                    Text("\(s.number). \(s.name)")
                                        .font(.system(size: 12.5, weight: s.number == currentSurahNumber ? .bold : .medium))
                                        .foregroundStyle(p.primaryInk)
                                    Spacer(minLength: 4)
                                    Text("\u{200F}\(s.arabicName)")
                                        .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 15))
                                        .foregroundStyle(p.primaryInk.opacity(0.88))
                                        .environment(\.layoutDirection, .leftToRight)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7.5)
                                .watchGlassCard(cornerRadius: 13, prominent: s.number == currentSurahNumber, isLight: p.isLightCanvas)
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

// MARK: - Mode 2: Spacious Uncut Dzikir & Digital Crown Tasbih (Zero Truncation · 3D Moon · Single Switch Button Back to Al-Qur'an!)

struct WatchDzikirSanctuaryPage: View {
    @EnvironmentObject private var store: WatchQuranStore
    let onSwitchToQuran: () -> Void

    @State private var crownAccumulator: Double = 0.0
    @State private var lastCrownStep: Int = 0
    @State private var showPhrasePicker: Bool = false

    var body: some View {
        let lang = store.language
        let cfg = store.watchConfig
        let p = store.resolvedPalette
        let dhikr = store.currentDhikr
        let cycle = max(1, store.tasbihCycle)
        let within = store.tasbihCount % cycle
        let displayWithin = (store.tasbihCount > 0 && within == 0) ? cycle : within
        let progress = min(1.0, max(0.0, CGFloat(displayWithin) / CGFloat(cycle)))
        let hijri = QuranWidgetSharedBridge.canonicalHijriInfo(
            for: Date(),
            methodRaw: store.hijriMethodRaw,
            dayOffset: store.hijriDayOffset,
            lang: lang
        )

        VStack(spacing: 6) {
            // Top Header: 3D Moon + Phrase Picker Orb + Reset Orb + Single Switch Button to Al-Qur'an!
            HStack(spacing: 6) {
                WatchSelenographicMoonView(
                    hijriDay: hijri.day,
                    diameter: 23,
                    isLightSurface: p.isLightCanvas
                )

                Button {
                    WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                    showPhrasePicker = true
                } label: {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(p.primaryInk)
                        .frame(width: 29, height: 29)
                        .watchGlassOrb(isLight: p.isLightCanvas)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 2)

                Button {
                    store.resetTasbih()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(p.primaryInk.opacity(0.86))
                        .frame(width: 29, height: 29)
                        .watchGlassOrb(isLight: p.isLightCanvas)
                }
                .buttonStyle(.plain)

                // Single One-Tap Mode Toggle Button -> Switches directly back to Al-Qur'an!
                Button(action: onSwitchToQuran) {
                    Image(systemName: "book.closed")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(p.primaryInk)
                        .frame(width: 31, height: 31)
                        .watchGlassOrb(prominent: true, isLight: p.isLightCanvas)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 13)
            .padding(.top, 4)

            // Full Uncut Spacious Dzikir Card (Tappable anywhere + Digital Crown rotatable — ZERO clipped Arabic or Latin!)
            Button {
                store.incrementTasbih()
            } label: {
                VStack(spacing: 6) {
                    Spacer(minLength: 0)

                    Text("\u{200F}\(dhikr.arabic)")
                        .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 19))
                        .foregroundStyle(p.primaryInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                        .environment(\.layoutDirection, .leftToRight)

                    Text(dhikr.latin)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(p.secondaryInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)

                    Spacer(minLength: 0)

                    // Smooth Hair-Thin Linear Progress Track + Big Tactile Count
                    VStack(spacing: 5) {
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text("\(displayWithin)")
                                .font(.system(size: 27, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(p.primaryInk)
                                .contentTransition(.numericText())

                            Text("/ \(cycle)")
                                .font(.system(size: 11.5, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(p.secondaryInk)
                        }

                        GeometryReader { barGeo in
                            ZStack(alignment: .leading) {
                                Capsule(style: .continuous)
                                    .fill(p.hairline)
                                    .frame(height: 3.5)

                                Capsule(style: .continuous)
                                    .fill(p.isLightCanvas ? p.accent : p.primaryInk)
                                    .frame(width: max(4, barGeo.size.width * progress), height: 3.5)
                                    .animation(.spring(duration: 0.24, bounce: 0.04), value: progress)
                            }
                        }
                        .frame(height: 3.5)
                        .padding(.horizontal, 14)
                    }
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .watchGlassCard(cornerRadius: 18, prominent: true, isLight: p.isLightCanvas)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 9)
            .padding(.bottom, 8)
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
                store.incrementTasbih()
            }
        }
        .sheet(isPresented: $showPhrasePicker) {
            ZStack {
                WatchAtmosphericBackdrop(
                    backdropStyle: cfg.backdropStyle,
                    appThemeRaw: store.appThemeRaw
                )
                ScrollView {
                    VStack(alignment: .leading, spacing: 7) {
                        Button {
                            store.toggleTasbihCycle()
                        } label: {
                            HStack {
                                Text(AppLanguage.m(store.language, en: "Cycle", id: "Putaran", ms: "Kitaran"))
                                    .font(.system(size: 12, weight: .medium))
                                Spacer()
                                Text("\(store.tasbihCycle)")
                                    .font(.system(size: 12.5, weight: .semibold, design: .rounded).monospacedDigit())
                            }
                            .foregroundStyle(p.primaryInk)
                            .padding(.horizontal, 12)
                            .frame(height: 34)
                            .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                        }
                        .buttonStyle(.plain)

                        ForEach(WatchDhikrPhrase.catalog) { item in
                            let selected = (item.index == store.tasbihPhraseIdx)
                            Button {
                                store.selectDhikrPhrase(item.index)
                                showPhrasePicker = false
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(alignment: .top) {
                                        Text(item.latin)
                                            .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                            .foregroundStyle(p.primaryInk)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer(minLength: 4)
                                        if selected {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(p.isLightCanvas ? p.accent : p.primaryInk)
                                        }
                                    }
                                    Text("\u{200F}\(item.arabic)")
                                        .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 16))
                                        .foregroundStyle(p.primaryInk.opacity(0.88))
                                        .multilineTextAlignment(.trailing)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                        .environment(\.layoutDirection, .leftToRight)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 8.5)
                                .watchGlassCard(cornerRadius: 14, prominent: selected, isLight: p.isLightCanvas)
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
