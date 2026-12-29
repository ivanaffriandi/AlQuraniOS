import SwiftUI

// MARK: - Al-Qur'an for Apple Watch
// - 100% Customizable from the iPhone App (Theme, Pages, Home Elements, Fonts, Sizes, Modes, Language)
// - Pure Scrollable Surah Reader (Zero Next/Prev buttons, Zero Aa button, Zero 94:5 / Juz metadata clutter, Strictly Right-Aligned Arabic!)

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

private enum WatchPageID: String, Hashable, Identifiable {
    case sanctuary
    case quran
    case tasbih
    case qibla

    var id: String { rawValue }
}

struct WatchRootShellView: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore
    @State private var selectedPage: WatchPageID = .sanctuary

    private var enabledPages: [WatchPageID] {
        let cfg = store.watchConfig
        var list: [WatchPageID] = []
        if cfg.enablePrayerDialPage { list.append(.sanctuary) }
        if cfg.enableQuranBrowserPage { list.append(.quran) }
        if cfg.enableTasbihPage { list.append(.tasbih) }
        if cfg.enableQiblaPage { list.append(.qibla) }
        return list.isEmpty ? [.quran] : list
    }

    var body: some View {
        let pages = enabledPages
        NavigationStack {
            TabView(selection: $selectedPage) {
                ForEach(pages) { page in
                    switch page {
                    case .sanctuary:
                        WatchSanctuaryDialPage()
                            .tag(WatchPageID.sanctuary)
                    case .quran:
                        WatchQuranBrowserPage()
                            .tag(WatchPageID.quran)
                    case .tasbih:
                        WatchCrownTasbihPage()
                            .tag(WatchPageID.tasbih)
                    case .qibla:
                        WatchQiblaAndSchedulePage()
                            .tag(WatchPageID.qibla)
                    }
                }
            }
            .tabViewStyle(.verticalPage)
            .onChange(of: pages) { _, nextPages in
                if !nextPages.contains(selectedPage), let first = nextPages.first {
                    selectedPage = first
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

// MARK: - Page 1: Minimalist Sanctuary Overview (Fully Customizable from iPhone App!)

struct WatchSanctuaryDialPage: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore
    @State private var showPrayerSchedule: Bool = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let now = context.date
            let lang = store.language
            let cfg = store.watchConfig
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
            let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: store.lastSurahNumber)
            let surahTitle = repository.surah(store.lastSurahNumber)?.name ?? canonical.latin
            let obligatory = prayerSnap.todayEntries.filter(\.kind.isObligatory)
            let currentEntered = obligatory.filter { now >= $0.time }.last?.kind

            ZStack {
                WatchAtmosphericBackdrop(
                    activePrayer: currentEntered ?? prayerSnap.nextPrayer.kind,
                    backdropStyle: cfg.backdropStyle,
                    appThemeRaw: store.appThemeRaw
                )

                VStack(alignment: .leading, spacing: 0) {
                    if cfg.showMoonOnDial || cfg.showHijriOnDial || cfg.showStreakOnDial {
                        HStack(spacing: 8) {
                            if cfg.showMoonOnDial {
                                WatchSelenographicMoonView(hijriDay: hijri.day, diameter: 26)
                            }

                            VStack(alignment: .leading, spacing: 1) {
                                if cfg.showHijriOnDial {
                                    Text("\(hijri.day) \(hijri.monthName)")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Color.white.opacity(0.90))
                                }

                                if cfg.showStreakOnDial && store.streakDays > 0 {
                                    Text("\(store.streakDays) \(AppLanguage.m(lang, en: "days", id: "hari", ms: "hari"))")
                                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                                        .foregroundStyle(Color.white.opacity(0.52))
                                }
                            }

                            Spacer(minLength: 0)
                        }
                    }

                    Spacer(minLength: 6)

                    Button {
                        WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                        showPrayerSchedule = true
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(prayerSnap.nextPrayer.kind.title(for: lang)) · \(prayerSnap.formattedTime(prayerSnap.nextPrayer.time))")
                                .font(.system(size: 12, weight: .medium).monospacedDigit())
                                .foregroundStyle(Color.white.opacity(0.64))

                            Text("-\(prayerSnap.formattedCountdown)")
                                .font(.system(size: 28, weight: .semibold, design: .rounded).monospacedDigit())
                                .tracking(-0.7)
                                .foregroundStyle(Color.white)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 8)

                    if cfg.showQuickContinueOnDial {
                        Button {
                            store.openLastRead()
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "book.fill")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Color.white.opacity(0.85))

                                Text(surahTitle)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Color.white)
                                    .minimumScaleFactor(0.85)

                                Spacer(minLength: 2)

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Color.white.opacity(0.55))
                            }
                            .padding(.horizontal, 13)
                            .frame(height: 36)
                            .watchGlassCapsule(prominent: true)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 11)
                .padding(.top, 4)
                .padding(.bottom, 7)
            }
            .sheet(isPresented: $showPrayerSchedule) {
                WatchPrayerScheduleSheet(prayerSnap: prayerSnap, now: now)
                    .environmentObject(store)
            }
        }
    }
}

// MARK: - Page 2: Clean Minimalist Al-Qur'an Browser (114 Surahs · 30 Juz · Search)

struct WatchQuranBrowserPage: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore

    private enum BrowseSection: String, CaseIterable, Identifiable {
        case surah
        case juz

        var id: String { rawValue }

        var title: String {
            switch self {
            case .surah: return "Surah"
            case .juz: return "Juz"
            }
        }
    }

    @State private var section: BrowseSection = .surah
    @State private var isSearchVisible: Bool = false
    @State private var searchText: String = ""

    var body: some View {
        let lang = store.language
        let cfg = store.watchConfig
        let quickJump = repository.parseQuickJump(searchText)

        ZStack {
            WatchAtmosphericBackdrop(
                activePrayer: .isha,
                backdropStyle: cfg.backdropStyle,
                appThemeRaw: store.appThemeRaw
            )

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 6) {
                        ForEach(BrowseSection.allCases) { item in
                            let selected = (section == item && !isSearchVisible)
                            Button {
                                WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                                withAnimation(.spring(duration: 0.26)) {
                                    section = item
                                    isSearchVisible = false
                                    searchText = ""
                                }
                            } label: {
                                Text(item.title)
                                    .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(Color.white.opacity(selected ? 1.0 : 0.62))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 31)
                                    .watchGlassCapsule(prominent: selected)
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                            withAnimation(.spring(duration: 0.26)) {
                                isSearchVisible.toggle()
                                if !isSearchVisible {
                                    searchText = ""
                                }
                            }
                        } label: {
                            Image(systemName: isSearchVisible ? "xmark" : "magnifyingglass")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.88))
                                .frame(width: 31, height: 31)
                                .watchGlassOrb(prominent: isSearchVisible)
                        }
                        .buttonStyle(.plain)
                    }

                    if isSearchVisible {
                        TextField(
                            AppLanguage.m(lang, en: "Search Surah", id: "Cari Surah", ms: "Cari Surah"),
                            text: $searchText
                        )
                        .font(.system(size: 12.5))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(.horizontal, 12)
                        .frame(height: 33)
                        .watchGlassCapsule()
                    }

                    if let quickJump {
                        let sObj = repository.surah(quickJump.surahNumber)
                        Button {
                            store.openSurah(quickJump.surahNumber, ayah: quickJump.initialAyah)
                        } label: {
                            HStack {
                                Text(sObj?.name ?? "Surah \(quickJump.surahNumber)")
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(Color.white)
                                Spacer()
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(Color.white.opacity(0.7))
                            }
                            .padding(.horizontal, 12)
                            .frame(height: 34)
                            .watchGlassCapsule(prominent: true)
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
                    } else if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        ForEach(repository.filterSurahs(searchText)) { surah in
                            minimalSurahRow(surah, lang: lang, fontChoice: cfg.arabicFont)
                        }
                    } else if section == .surah {
                        ForEach(repository.surahs) { surah in
                            minimalSurahRow(surah, lang: lang, fontChoice: cfg.arabicFont)
                        }
                    } else {
                        ForEach(repository.juzList) { jInfo in
                            Button {
                                store.openSurah(jInfo.startSurahNumber, ayah: jInfo.startAyahNumber)
                            } label: {
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Juz \(jInfo.juz)")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Color.white)
                                        Text(jInfo.startSurahName)
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(Color.white.opacity(0.54))
                                    }
                                    Spacer(minLength: 4)
                                    Text("\u{200F}\(jInfo.startSurahArabic)")
                                        .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 15.5))
                                        .foregroundStyle(Color.white.opacity(0.88))
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 8.5)
                                .watchGlassCard(cornerRadius: 14)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 9)
                .padding(.bottom, 14)
            }
        }
    }

    @ViewBuilder
    private func minimalSurahRow(_ surah: WatchSurah, lang: AppLanguage, fontChoice: QuranWatchArabicFont) -> some View {
        let verseWord = AppLanguage.m(lang, en: "verses", id: "ayat", ms: "ayat")
        Button {
            let startAyah = (surah.number == store.lastSurahNumber) ? store.lastAyahNumber : 1
            store.openSurah(surah.number, ayah: startAyah)
        } label: {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(surah.number). \(surah.name)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("\(surah.ayahCount) \(verseWord)")
                        .font(.system(size: 10.5, weight: .regular).monospacedDigit())
                        .foregroundStyle(Color.white.opacity(0.50))
                }

                Spacer(minLength: 4)

                Text("\u{200F}\(surah.arabicName)")
                    .font(WatchQuranRepository.arabicFont(choice: fontChoice, size: 16))
                    .foregroundStyle(Color.white.opacity(0.88))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8.5)
            .watchGlassCard(cornerRadius: 14)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Pure Scrollable Surah Reader (Zero Next/Prev · Zero Aa · Mode Switch Button · Zero 94:5/Juz Clutter · Strictly Right-Aligned Arabic!)

private struct WatchEquatableVerseRow: View, Equatable {
    let ayah: WatchAyah
    let language: AppLanguage
    let contentMode: QuranWatchContentMode
    let arabicFont: QuranWatchArabicFont
    let arabicSize: Double
    let translationSize: Double
    let showTransliteration: Bool
    let isLastInSurah: Bool

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.ayah.globalNumber == rhs.ayah.globalNumber
            && lhs.language == rhs.language
            && lhs.contentMode == rhs.contentMode
            && lhs.arabicFont == rhs.arabicFont
            && abs(lhs.arabicSize - rhs.arabicSize) < 0.05
            && abs(lhs.translationSize - rhs.translationSize) < 0.05
            && lhs.showTransliteration == rhs.showTransliteration
            && lhs.isLastInSurah == rhs.isLastInSurah
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 1. Arabic Verse — 100% Strictly Flush Right-Aligned (`rata kanan mutlak`)!
            if contentMode != .translationOnly {
                Text(WatchArabicNumerals.rtlVerseLine(arabic: ayah.arabic, ayahNumber: ayah.number))
                    .font(WatchQuranRepository.arabicFont(choice: arabicFont, size: CGFloat(arabicSize)))
                    .foregroundStyle(Color.white)
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(5.5)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .leftToRight)
            }

            // 2. Optional Latin Transliteration (Controlled from iPhone App)
            if showTransliteration && contentMode != .translationOnly && !ayah.transliteration.isEmpty {
                Text(ayah.transliteration)
                    .font(.system(size: max(10.5, CGFloat(translationSize) - 1.0), weight: .regular).italic())
                    .foregroundStyle(Color.white.opacity(0.60))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            // 3. Complete Uncut Translation (Matching App Language Automatically!)
            if contentMode != .arabicOnly {
                let rawTrans = ayah.translation(for: language)
                let displayTrans = (contentMode == .translationOnly) ? "\(ayah.number). \(rawTrans)" : rawTrans
                Text(displayTrans)
                    .font(.system(size: CGFloat(translationSize), weight: .regular))
                    .foregroundStyle(Color.white.opacity(contentMode == .translationOnly ? 0.90 : 0.74))
                    .multilineTextAlignment(.leading)
                    .lineSpacing(2.2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !isLastInSurah {
                Divider()
                    .overlay(Color.white.opacity(0.09))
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
    @State private var modeBannerText: String? = nil
    @State private var modeBannerTask: Task<Void, Never>? = nil

    private var activeSurah: WatchSurah? {
        repository.surah(currentSurahNumber)
    }

    private func modeTitle(_ mode: QuranWatchContentMode, lang: AppLanguage) -> String {
        switch mode {
        case .arabicAndTranslation:
            return AppLanguage.m(lang, en: "Arabic & Translation", id: "Arab & Terjemahan", ms: "Arab & Terjemahan")
        case .arabicOnly:
            return AppLanguage.m(lang, en: "Arabic Only", id: "Arab Saja", ms: "Arab Sahaja")
        case .translationOnly:
            return AppLanguage.m(lang, en: "Translation Only", id: "Terjemahan Saja", ms: "Terjemahan Sahaja")
        }
    }

    var body: some View {
        let lang = store.language
        let cfg = store.watchConfig

        ZStack(alignment: .top) {
            WatchAtmosphericBackdrop(
                activePrayer: .isha,
                backdropStyle: cfg.backdropStyle,
                appThemeRaw: store.appThemeRaw
            )

            if let surah = activeSurah {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 14) {
                            // Optional Bismillah Header (Strictly Right/Center Clean Calligraphy — Zero Surah:Ayah or Juz text!)
                            if cfg.showBismillahHeader && surah.showHeaderBismillah && surah.number != 1 && surah.number != 9 && cfg.contentMode != .translationOnly {
                                Text(WatchQuranRepository.bismillahArabic)
                                    .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: max(16.5, CGFloat(cfg.arabicFontSize) - 3.0)))
                                    .foregroundStyle(Color.white.opacity(0.84))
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
                                    isLastInSurah: ayah.number == surah.ayahCount
                                )
                                .equatable()
                                .id(ayah.number)
                                .onAppear {
                                    latestVisibleAyahNumber = ayah.number
                                    store.scheduleScrollReadingSpot(surah: surah, ayah: ayah)
                                }
                            }

                            // Seamless Next-Surah Flow Capsule at the End of the Surah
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
                                    .foregroundStyle(Color.white)
                                    .padding(.horizontal, 14)
                                    .frame(height: 35)
                                    .watchGlassCapsule(prominent: true)
                                }
                                .buttonStyle(.plain)
                                .padding(.top, 4)
                            }
                        }
                        .padding(.horizontal, 11)
                        .padding(.top, 4)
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

            // Ephemeral Minimalist Liquid Glass Mode Toast When Cycling Reading Modes
            if let banner = modeBannerText {
                Text(banner)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 12)
                    .frame(height: 26)
                    .watchGlassCapsule(prominent: true)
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
                        .foregroundStyle(Color.white)
                }
            }
        }
    }
}

// MARK: - Page 3: Minimalist Digital Crown Tasbih (Continuous Hair-Thin Ring · Zero Dots)

struct WatchCrownTasbihPage: View {
    @EnvironmentObject private var store: WatchQuranStore

    @State private var crownAccumulator: Double = 0.0
    @State private var lastCrownStep: Int = 0
    @State private var showPhrasePicker: Bool = false

    var body: some View {
        let cfg = store.watchConfig
        let dhikr = store.currentDhikr
        let cycle = max(1, store.tasbihCycle)
        let within = store.tasbihCount % cycle
        let displayWithin = (store.tasbihCount > 0 && within == 0) ? cycle : within
        let progress = min(1.0, max(0.0, CGFloat(displayWithin) / CGFloat(cycle)))

        GeometryReader { geo in
            let ringSize = min(geo.size.width, geo.size.height) - 22

            ZStack {
                WatchAtmosphericBackdrop(
                    activePrayer: .isha,
                    backdropStyle: cfg.backdropStyle,
                    appThemeRaw: store.appThemeRaw
                )

                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.10), lineWidth: 2.2)

                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            Color.white.opacity(0.88),
                            style: StrokeStyle(lineWidth: 2.2, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(duration: 0.24, bounce: 0.04), value: progress)
                }
                .frame(width: ringSize, height: ringSize)
                .offset(y: 4)
                .allowsHitTesting(false)

                VStack(spacing: 2) {
                    Text("\u{200F}\(dhikr.arabic)")
                        .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 17.5))
                        .foregroundStyle(Color.white.opacity(0.88))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.72)
                        .frame(maxWidth: ringSize * 0.74)

                    Text("\(displayWithin)")
                        .font(.system(size: 32, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Color.white)
                        .contentTransition(.numericText())

                    Text("\(dhikr.latin) · \(cycle)")
                        .font(.system(size: 10, weight: .medium).monospacedDigit())
                        .foregroundStyle(Color.white.opacity(0.50))
                        .minimumScaleFactor(0.80)
                        .frame(maxWidth: ringSize * 0.74)
                }
                .offset(y: 4)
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
                            Image(systemName: "line.3.horizontal")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.88))
                                .frame(width: 28, height: 28)
                                .watchGlassOrb()
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button {
                            store.resetTasbih()
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.82))
                                .frame(width: 28, height: 28)
                                .watchGlassOrb()
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 9)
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
            ScrollView {
                VStack(alignment: .leading, spacing: 7) {
                    Button {
                        store.toggleTasbihCycle()
                    } label: {
                        HStack {
                            Text(AppLanguage.m(store.language, en: "Cycle Target", id: "Target Putaran", ms: "Sasaran Kitaran"))
                                .font(.system(size: 12, weight: .medium))
                            Spacer()
                            Text("\(store.tasbihCycle)")
                                .font(.system(size: 12.5, weight: .semibold, design: .rounded).monospacedDigit())
                        }
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .watchGlassCapsule(prominent: true)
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
                                        .foregroundStyle(Color.white)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer()
                                    if selected {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(Color.white)
                                    }
                                }
                                Text("\u{200F}\(item.arabic)")
                                    .font(WatchQuranRepository.arabicFont(choice: cfg.arabicFont, size: 15.5))
                                    .foregroundStyle(Color.white.opacity(0.84))
                                    .multilineTextAlignment(.trailing)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .watchGlassCard(cornerRadius: 14, prominent: selected)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 9)
            }
        }
    }
}

// MARK: - Page 4: Clean Minimalist Wrist Qibla & Full 5-Prayer Schedule

struct WatchQiblaAndSchedulePage: View {
    @EnvironmentObject private var store: WatchQuranStore
    @StateObject private var qibla = WatchQiblaHeadingService()
    @State private var showFullSchedule: Bool = false

    var body: some View {
        let lang = store.language
        let cfg = store.watchConfig
        let bearingInt = Int(qibla.qiblaBearingDegrees.rounded()) % 360

        ZStack {
            WatchAtmosphericBackdrop(
                activePrayer: .isha,
                backdropStyle: cfg.backdropStyle,
                appThemeRaw: store.appThemeRaw
            )

            VStack(spacing: 6) {
                GeometryReader { geo in
                    let side = min(geo.size.width, geo.size.height)
                    let dialRotation = qibla.hasLiveHeading ? -qibla.headingDegrees : 0
                    let qiblaPointerAngle = qibla.hasLiveHeading ? qibla.relativeTurnAngle : qibla.qiblaBearingDegrees

                    ZStack {
                        Canvas { ctx, size in
                            let c = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                            let r = min(size.width, size.height) * 0.44

                            for idx in 0..<36 {
                                let deg = Double(idx) * 10.0
                                let rad = (deg - 90.0) * .pi / 180.0
                                let isCardinal = (idx % 9 == 0)
                                let tickLen: CGFloat = isCardinal ? 6.5 : 3.2
                                let p1 = CGPoint(x: c.x + CGFloat(cos(rad)) * r, y: c.y + CGFloat(sin(rad)) * r)
                                let p2 = CGPoint(x: c.x + CGFloat(cos(rad)) * (r - tickLen), y: c.y + CGFloat(sin(rad)) * (r - tickLen))

                                var tick = Path()
                                tick.move(to: p1)
                                tick.addLine(to: p2)
                                let alpha = isCardinal ? 0.72 : 0.22
                                ctx.stroke(tick, with: .color(Color.white.opacity(alpha)), lineWidth: isCardinal ? 1.3 : 0.75)
                            }
                        }
                        .rotationEffect(.degrees(dialRotation))

                        ZStack {
                            Capsule(style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white, Color.white.opacity(0.14)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: 2.0, height: side * 0.34)
                                .offset(y: -side * 0.17)

                            Image(systemName: "location.north.fill")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(Color.white)
                                .offset(y: -side * 0.355)
                        }
                        .rotationEffect(.degrees(qiblaPointerAngle))
                        .animation(.spring(duration: 0.28, bounce: 0.04), value: qiblaPointerAngle)

                        VStack(spacing: 1) {
                            Text("\(bearingInt)°")
                                .font(.system(size: 21, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(Color.white)
                            Text(qibla.locationLabel)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.54))
                        }
                    }
                    .frame(width: side, height: side)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                Button {
                    WatchHaptics.click(enabled: cfg.crownHapticsEnabled)
                    showFullSchedule = true
                } label: {
                    Text(AppLanguage.m(lang, en: "Prayer Times", id: "Jadwal Sholat", ms: "Waktu Solat"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 16)
                        .frame(height: 32)
                        .watchGlassCapsule(prominent: true)
                }
                .buttonStyle(.plain)
                .padding(.bottom, 5)
            }
        }
        .onAppear {
            qibla.start(presetID: store.prayerCityPresetID)
        }
        .onDisappear {
            qibla.stop()
        }
        .sheet(isPresented: $showFullSchedule) {
            let now = Date()
            let snap = QuranPrayerCalculator.snapshot(now: now, presetID: store.prayerCityPresetID)
            WatchPrayerScheduleSheet(prayerSnap: snap, now: now)
                .environmentObject(store)
        }
    }
}

private struct WatchPrayerScheduleSheet: View {
    @EnvironmentObject private var store: WatchQuranStore
    let prayerSnap: PrayerSnapshot
    let now: Date

    var body: some View {
        let lang = store.language
        ScrollView {
            VStack(spacing: 6) {
                HStack {
                    Text(prayerSnap.preset.cityName)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Color.white)
                    Spacer()
                    Text("Imsak \(prayerSnap.formattedTime(prayerSnap.imsakTime))")
                        .font(.system(size: 10.5).monospacedDigit())
                        .foregroundStyle(Color.white.opacity(0.54))
                }
                .padding(.horizontal, 4)
                .padding(.bottom, 2)

                ForEach(prayerSnap.todayEntries) { item in
                    let done = store.completedPrayers.contains(item.kind.rawValue)
                    let entered = now >= item.time
                    Button {
                        if item.kind.isObligatory {
                            _ = store.togglePrayer(item.kind, in: prayerSnap, now: now)
                        }
                    } label: {
                        HStack {
                            Text(item.kind.title(for: lang))
                                .font(.system(size: 12.5, weight: done ? .semibold : .medium))
                                .foregroundStyle(Color.white.opacity(entered ? 1.0 : 0.62))

                            Spacer()

                            if done {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Color.white)
                                    .padding(.trailing, 4)
                            }

                            Text(prayerSnap.formattedTime(item.time))
                                .font(.system(size: 12, weight: .medium, design: .rounded).monospacedDigit())
                                .foregroundStyle(Color.white.opacity(entered ? 0.90 : 0.54))
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 35)
                        .watchGlassCard(cornerRadius: 13, prominent: done)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
    }
}
