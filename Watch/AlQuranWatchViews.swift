import SwiftUI

// MARK: - Al-Qur'an for Apple Watch (Clean 3-Pillar Architecture: Al-Qur'an · Tasbih · Notif Adzan)
// - 1-Tap Bottom Liquid Glass Dock for instant access to Al-Qur'an (List 114 Surahs + Search), Tasbih, and Adzan Notifications
// - Pure Scrollable Surah Reader (Zero Next/Prev buttons, Zero Aa button, Zero 94:5/Juz metadata, 100% Flush Right-Aligned Arabic!)
// - 15 Rich Colorful, Light & Atmospheric Themes + Automatic App Language Sync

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

enum WatchFeatureTab: String, CaseIterable, Identifiable {
    case quran
    case tasbih
    case adhan

    var id: String { rawValue }

    func symbolName(selected: Bool) -> String {
        switch self {
        case .quran: return selected ? "book.closed.fill" : "book.closed"
        case .tasbih: return "circle.dotted"
        case .adhan: return selected ? "bell.fill" : "bell"
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .quran: return "Al-Qur'an"
        case .tasbih: return "Tasbih"
        case .adhan: return AppLanguage.m(lang, en: "Adhan", id: "Adzan", ms: "Azan")
        }
    }
}

struct WatchRootShellView: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore
    @State private var selectedTab: WatchFeatureTab = .quran

    var body: some View {
        let p = store.resolvedPalette
        let cfg = store.watchConfig

        NavigationStack {
            ZStack(alignment: .bottom) {
                WatchAtmosphericBackdrop(
                    backdropStyle: cfg.backdropStyle,
                    appThemeRaw: store.appThemeRaw
                )

                Group {
                    switch selectedTab {
                    case .quran:
                        WatchQuranHomePage()
                    case .tasbih:
                        WatchCrownTasbihPage()
                    case .adhan:
                        WatchAdhanAlertsPage()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Always-Accessible Native Liquid Glass 3-Feature Capsule Dock (Qur'an · Tasbih · Adzan)
                WatchBottomFeatureDock(
                    selectedTab: $selectedTab,
                    palette: p,
                    hapticsEnabled: cfg.crownHapticsEnabled
                )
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

private struct WatchBottomFeatureDock: View {
    @Binding var selectedTab: WatchFeatureTab
    let palette: WatchThemePalette
    let hapticsEnabled: Bool

    var body: some View {
        HStack(spacing: 4) {
            ForEach(WatchFeatureTab.allCases) { tab in
                let active = (selectedTab == tab)
                Button {
                    guard selectedTab != tab else { return }
                    WatchHaptics.click(enabled: hapticsEnabled)
                    withAnimation(.spring(duration: 0.25, bounce: 0.08)) {
                        selectedTab = tab
                    }
                } label: {
                    Image(systemName: tab.symbolName(selected: active))
                        .font(.system(size: 13, weight: active ? .semibold : .medium))
                        .foregroundStyle(active ? palette.primaryInk : palette.secondaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 29)
                        .background {
                            if active {
                                Capsule(style: .continuous)
                                    .fill(
                                        palette.isLightCanvas
                                            ? palette.accent.opacity(0.16)
                                            : Color.white.opacity(0.20)
                                    )
                            }
                        }
                        .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3.5)
        .frame(height: 36)
        .background(.ultraThinMaterial, in: Capsule(style: .continuous))
        .watchGlassCapsule(prominent: false, isLight: palette.isLightCanvas)
        .padding(.horizontal, 14)
        .padding(.bottom, 3)
    }
}

// MARK: - Feature 1: Al-Qur'an (Instant Continue + Prominent Search + Full 114 Surah & 30 Juz List!)

struct WatchQuranHomePage: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore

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
        let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: store.lastSurahNumber)
        let lastSurahTitle = repository.surah(store.lastSurahNumber)?.name ?? canonical.latin
        let quickJump = repository.parseQuickJump(searchText)
        let trimmedQuery = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        ScrollView {
            LazyVStack(alignment: .leading, spacing: 7) {
                // Top Action Row: 1-Tap Continue Reading + 1-Tap Search Button
                HStack(spacing: 6) {
                    Button {
                        store.openLastRead()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "book.closed.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(p.isLightCanvas ? p.accent : p.primaryInk.opacity(0.90))

                            Text(lastSurahTitle)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(p.primaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)

                            Spacer(minLength: 2)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(p.secondaryInk)
                        }
                        .padding(.horizontal, 11)
                        .frame(height: 34)
                        .watchGlassCapsule(prominent: true, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)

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
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(p.primaryInk)
                            .frame(width: 34, height: 34)
                            .watchGlassOrb(prominent: isSearchExpanded, isLight: p.isLightCanvas)
                    }
                    .buttonStyle(.plain)
                }

                // Instant Native Search Field (Surah Name or Surah:Ayah like 18 / 2:255)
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
                    // Clean 114 Surah / 30 Juz Switcher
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

                // Full 114 Surah List or 30 Juz List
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
            .padding(.bottom, 48)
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

// MARK: - Pure Scrollable Surah Reader (Zero Next/Prev · Zero Aa · Mode Switch + Quick Surah List/Search · 100% Rata Kanan!)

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
                Text(WatchArabicNumerals.rtlVerseLine(arabic: ayah.arabic, ayahNumber: ayah.number))
                    .font(WatchQuranRepository.arabicFont(choice: arabicFont, size: CGFloat(arabicSize)))
                    .foregroundStyle(palette.primaryInk)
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
            return AppLanguage.m(lang, en: "Arabic & Meaning", id: "Arab & Arti", ms: "Arab & Makna")
        case .arabicOnly:
            return AppLanguage.m(lang, en: "Arabic Only", id: "Arab Saja", ms: "Arab Sahaja")
        case .translationOnly:
            return AppLanguage.m(lang, en: "Meaning Only", id: "Arti Saja", ms: "Makna Sahaja")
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
                            // Tappable Minimalist Surah Header Pill -> Opens 114 Surah List & Search Immediately!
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

                            // Optional Bismillah Header (Strictly Right-Aligned — Zero 94:5 or Juz text!)
                            if cfg.showBismillahHeader && surah.showHeaderBismillah && surah.number != 1 && surah.number != 9 && cfg.contentMode != .translationOnly {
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
                        try? await Task.sleep(nanoseconds: 1_250_000_000)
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

// MARK: - Feature 2: Minimalist Digital Crown Tasbih (Continuous Hair-Thin Ring · Zero Dots)

struct WatchCrownTasbihPage: View {
    @EnvironmentObject private var store: WatchQuranStore

    @State private var crownAccumulator: Double = 0.0
    @State private var lastCrownStep: Int = 0
    @State private var showPhrasePicker: Bool = false

    var body: some View {
        let cfg = store.watchConfig
        let p = store.resolvedPalette
        let dhikr = store.currentDhikr
        let cycle = max(1, store.tasbihCycle)
        let within = store.tasbihCount % cycle
        let displayWithin = (store.tasbihCount > 0 && within == 0) ? cycle : within
        let progress = min(1.0, max(0.0, CGFloat(displayWithin) / CGFloat(cycle)))

        GeometryReader { geo in
            let ringSize = max(96, min(geo.size.width - 26, geo.size.height - 54))

            ZStack {
                ZStack {
                    Circle()
                        .stroke(p.hairline, lineWidth: 2.3)

                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            p.isLightCanvas ? p.accent : p.primaryInk.opacity(0.90),
                            style: StrokeStyle(lineWidth: 2.3, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(duration: 0.24, bounce: 0.04), value: progress)
                }
                .frame(width: ringSize, height: ringSize)
                .offset(y: -14)
                .allowsHitTesting(false)

                VStack(spacing: 1.5) {
                    Text("\u{200F}\(dhikr.arabic)")
                        .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 16.5))
                        .foregroundStyle(p.primaryInk.opacity(0.92))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.72)
                        .frame(maxWidth: ringSize * 0.76)

                    Text("\(displayWithin)")
                        .font(.system(size: 29, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(p.primaryInk)
                        .contentTransition(.numericText())

                    Text("\(dhikr.latin) · \(cycle)")
                        .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(p.secondaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                        .frame(maxWidth: ringSize * 0.76)
                }
                .offset(y: -14)
                .contentShape(Circle())
                .onTapGesture {
                    store.incrementTasbih()
                }

                VStack {
                    HStack {
                        Button {
                            WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                            showPhrasePicker = true
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(p.primaryInk)
                                .frame(width: 29, height: 29)
                                .watchGlassOrb(isLight: p.isLightCanvas)
                        }
                        .buttonStyle(.plain)

                        Spacer()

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
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 2)

                    Spacer()
                }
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
                                Text(AppLanguage.m(store.language, en: "Cycle Target", id: "Putaran Tasbih", ms: "Kitaran Tasbih"))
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
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(item.latin)
                                            .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                            .foregroundStyle(p.primaryInk)
                                        Spacer()
                                        if selected {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(p.isLightCanvas ? p.accent : p.primaryInk)
                                        }
                                    }
                                    Text("\u{200F}\(item.arabic)")
                                        .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 15.5))
                                        .foregroundStyle(p.primaryInk.opacity(0.86))
                                        .multilineTextAlignment(.trailing)
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                        .environment(\.layoutDirection, .leftToRight)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 8)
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

// MARK: - Feature 3: Prayer Schedule & Wrist Adzan Notifications (Subuh · Dzuhur · Ashar · Maghrib · Isya)

struct WatchAdhanAlertsPage: View {
    @EnvironmentObject private var store: WatchQuranStore

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let now = context.date
            let lang = store.language
            let cfg = store.watchConfig
            let p = store.resolvedPalette
            let prayerSnap = QuranPrayerCalculator.snapshot(
                now: now,
                presetID: store.prayerCityPresetID,
                deviceTimeZone: .current
            )
            let hijri = QuranWidgetSharedBridge.canonicalHijriInfo(
                for: now,
                methodRaw: store.hijriMethodRaw,
                dayOffset: store.hijriDayOffset,
                lang: lang
            )
            let obligatory = prayerSnap.todayEntries.filter(\.kind.isObligatory)

            ScrollView {
                VStack(alignment: .leading, spacing: 7) {
                    // Next Prayer Countdown + Master Adzan Notification Bell
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 7) {
                            WatchSelenographicMoonView(hijriDay: hijri.day, diameter: 20)

                            Text("\(hijri.day) \(hijri.monthName)")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(p.secondaryInk)
                                .lineLimit(1)

                            Spacer(minLength: 4)

                            Button {
                                store.toggleMasterAdhanNotifications()
                            } label: {
                                Image(systemName: cfg.adhanNotificationsEnabled ? "bell.fill" : "bell.slash")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(cfg.adhanNotificationsEnabled ? (p.isLightCanvas ? p.accent : p.primaryInk) : p.secondaryInk)
                                    .frame(width: 28, height: 28)
                                    .watchGlassOrb(prominent: cfg.adhanNotificationsEnabled, isLight: p.isLightCanvas)
                            }
                            .buttonStyle(.plain)
                        }

                        Text("\(prayerSnap.nextPrayer.kind.title(for: lang)) · \(prayerSnap.formattedTime(prayerSnap.nextPrayer.time))")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(p.secondaryInk)

                        Text("-\(prayerSnap.formattedCountdown)")
                            .font(.system(size: 23, weight: .semibold, design: .rounded).monospacedDigit())
                            .tracking(-0.6)
                            .foregroundStyle(p.primaryInk)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .watchGlassCard(cornerRadius: 15, prominent: true, isLight: p.isLightCanvas)

                    // 5 Obligatory Prayer Rows with Individual Adzan Alert Bell Toggles
                    ForEach(obligatory) { item in
                        let alertOn = cfg.isPrayerAdhanEnabled(item.kind.rawValue)
                        let isNext = (item.kind == prayerSnap.nextPrayer.kind)

                        Button {
                            store.togglePrayerAdhanAlert(item.kind)
                        } label: {
                            HStack(spacing: 7) {
                                Text(item.kind.title(for: lang))
                                    .font(.system(size: 12.5, weight: isNext ? .semibold : .medium))
                                    .foregroundStyle(p.primaryInk)

                                Spacer(minLength: 4)

                                Text(prayerSnap.formattedTime(item.time))
                                    .font(.system(size: 11.5, weight: .medium, design: .rounded).monospacedDigit())
                                    .foregroundStyle(p.secondaryInk)

                                Image(systemName: alertOn ? "bell.fill" : "bell.slash")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(alertOn ? (p.isLightCanvas ? p.accent : p.primaryInk) : p.tertiaryInk)
                                    .frame(width: 22)
                            }
                            .padding(.horizontal, 11)
                            .frame(height: 34)
                            .watchGlassCard(cornerRadius: 13, prominent: isNext, isLight: p.isLightCanvas)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 9)
                .padding(.top, 2)
                .padding(.bottom, 48)
            }
        }
    }
}
