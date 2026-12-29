import SwiftUI

// MARK: - Al-Qur'an for Apple Watch (Minimalist watchOS 26 Native Liquid Glass · Zero Dots · Zero Truncation)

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
    @State private var selectedPage: Int = 0

    var body: some View {
        NavigationStack {
            TabView(selection: $selectedPage) {
                WatchSanctuaryDialPage()
                    .tag(0)

                WatchQuranBrowserPage()
                    .tag(1)

                WatchCrownTasbihPage()
                    .tag(2)

                WatchQiblaAndSchedulePage()
                    .tag(3)
            }
            .tabViewStyle(.verticalPage)
            .navigationDestination(item: $store.activeReaderTarget) { target in
                WatchSurahReaderView(
                    initialSurahNumber: target.surahNumber,
                    initialAyahNumber: target.initialAyah
                )
            }
        }
    }
}

// MARK: - Page 1: Minimalist Sanctuary Overview (3D Moon · Next Prayer Countdown · Native Liquid Glass Continue Pill)

struct WatchSanctuaryDialPage: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore
    @State private var showPrayerSchedule: Bool = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let now = context.date
            let lang = store.language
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
                WatchAtmosphericBackdrop(activePrayer: currentEntered ?? prayerSnap.nextPrayer.kind)

                VStack(alignment: .leading, spacing: 0) {
                    // Top Row: Real 3D Selenographic Moon + Quiet Hijri & Streak Text (Zero status dots!)
                    HStack(spacing: 8) {
                        WatchSelenographicMoonView(hijriDay: hijri.day, diameter: 26)

                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(hijri.day) \(hijri.monthName)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.90))

                            if store.streakDays > 0 {
                                Text("\(store.streakDays) \(AppLanguage.m(lang, en: "days", id: "hari", ms: "hari"))")
                                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                                    .foregroundStyle(Color.white.opacity(0.52))
                            }
                        }

                        Spacer(minLength: 0)
                    }

                    Spacer(minLength: 6)

                    // Center Hero: Clean Minimalist Next Prayer Countdown (Tap to open full schedule)
                    Button {
                        WatchHaptics.click()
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

                    // Bottom Action: Authentic Native Liquid Glass Continue Reading Capsule
                    Button {
                        store.openLastRead()
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "book.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.85))

                            Text("\(surahTitle) · \(store.lastSurahNumber):\(store.lastAyahNumber)")
                                .font(.system(size: 12, weight: .semibold).monospacedDigit())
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

// MARK: - Page 2: Clean Minimalist Al-Qur'an Browser (114 Surahs · 30 Juz · Search — Zero Truncated Labels)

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
        let quickJump = repository.parseQuickJump(searchText)

        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 7) {
                    // Top Row: Native Liquid Glass Switcher (Surah · Juz) + Liquid Glass Search Orb
                    HStack(spacing: 6) {
                        ForEach(BrowseSection.allCases) { item in
                            let selected = (section == item && !isSearchVisible)
                            Button {
                                WatchHaptics.click()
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
                            WatchHaptics.click()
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
                            AppLanguage.m(lang, en: "Surah or 18:10", id: "Surah / 18:10", ms: "Surah / 18:10"),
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
                                Text("\(sObj?.name ?? "Surah \(quickJump.surahNumber)") · \(quickJump.surahNumber):\(quickJump.initialAyah)")
                                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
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
                            minimalSurahRow(surah, lang: lang)
                        }
                    } else if section == .surah {
                        ForEach(repository.surahs) { surah in
                            minimalSurahRow(surah, lang: lang)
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
                                        Text("\(jInfo.startSurahName) \(jInfo.startSurahNumber):\(jInfo.startAyahNumber)")
                                            .font(.system(size: 10.5).monospacedDigit())
                                            .foregroundStyle(Color.white.opacity(0.54))
                                    }
                                    Spacer(minLength: 4)
                                    Text(jInfo.startSurahArabic)
                                        .font(WatchQuranRepository.arabicFont(size: 15.5))
                                        .foregroundStyle(Color.white.opacity(0.86))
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
    private func minimalSurahRow(_ surah: WatchSurah, lang: AppLanguage) -> some View {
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

                Text(surah.arabicName)
                    .font(WatchQuranRepository.arabicFont(size: 16))
                    .foregroundStyle(Color.white.opacity(0.88))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8.5)
            .watchGlassCard(cornerRadius: 14)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Full-Screen Minimalist Apple Watch Al-Qur'an Reader (Zero Truncation · Native Liquid Glass Controls)

struct WatchSurahReaderView: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore

    let initialSurahNumber: Int
    let initialAyahNumber: Int

    @State private var currentSurahNumber: Int = 1
    @State private var currentAyahNumber: Int = 1
    @State private var showDisplaySheet: Bool = false

    private var activeSurah: WatchSurah? {
        repository.surah(currentSurahNumber)
    }

    private var activeAyah: WatchAyah? {
        repository.ayah(surah: currentSurahNumber, ayah: currentAyahNumber)
    }

    var body: some View {
        let lang = store.language
        ZStack {
            Color.black.ignoresSafeArea()

            if let surah = activeSurah {
                if store.readerMode == .focusAyah {
                    focusAyahReaderBody(surah: surah, lang: lang)
                } else {
                    continuousFlowReaderBody(surah: surah, lang: lang)
                }
            } else {
                ProgressView()
            }
        }
        .navigationTitle(activeSurah?.name ?? "Al-Qur'an")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    WatchHaptics.click()
                    showDisplaySheet = true
                } label: {
                    Text("Aa")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white)
                }
            }
        }
        .sheet(isPresented: $showDisplaySheet) {
            if let surah = activeSurah {
                WatchReaderDisplaySheet(
                    surah: surah,
                    currentAyahNumber: $currentAyahNumber,
                    onJumpAyah: { chosen in
                        currentAyahNumber = chosen
                        if let ay = repository.ayah(surah: surah.number, ayah: chosen) {
                            store.recordReadingSpot(surah: surah, ayah: ay)
                        }
                    }
                )
                .environmentObject(store)
            }
        }
        .onAppear {
            currentSurahNumber = initialSurahNumber
            currentAyahNumber = initialAyahNumber
            if let s = repository.surah(initialSurahNumber),
               let a = repository.ayah(surah: initialSurahNumber, ayah: initialAyahNumber) {
                store.recordReadingSpot(surah: s, ayah: a)
            }
        }
    }

    @ViewBuilder
    private func focusAyahReaderBody(surah: WatchSurah, lang: AppLanguage) -> some View {
        let ayah = activeAyah ?? surah.ayahs.first
        let bookmarked = store.isBookmarked(surah: surah.number, ayah: currentAyahNumber)

        ScrollView {
            VStack(alignment: .trailing, spacing: 10) {
                // Quiet Minimalist Position Header
                HStack {
                    Text("\(surah.number):\(currentAyahNumber)")
                        .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Color.white.opacity(0.62))

                    Spacer()

                    if let ayah {
                        Text("Juz \(ayah.juz)")
                            .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.46))
                    }
                }

                if currentAyahNumber == 1 && surah.showHeaderBismillah && surah.number != 1 && surah.number != 9 {
                    Text(WatchQuranRepository.bismillahArabic)
                        .font(WatchQuranRepository.arabicFont(size: max(17, store.arabicFontSize - 4)))
                        .foregroundStyle(Color.white.opacity(0.84))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 2)
                }

                // Complete Uncut Amiri Mushaf Arabic Calligraphy + Complete Uncut Translation
                if let ayah {
                    Text(ayah.arabic + WatchArabicNumerals.medallion(ayah.number))
                        .font(WatchQuranRepository.arabicFont(size: store.arabicFontSize))
                        .foregroundStyle(Color.white)
                        .multilineTextAlignment(.trailing)
                        .lineSpacing(6)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .environment(\.layoutDirection, .rightToLeft)

                    if store.showTransliteration && !ayah.transliteration.isEmpty {
                        Text(ayah.transliteration)
                            .font(.system(size: 11.5, weight: .regular).italic())
                            .foregroundStyle(Color.white.opacity(0.66))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if store.showTranslation {
                        Text(ayah.translation(for: lang))
                            .font(.system(size: 12.5, weight: .regular))
                            .foregroundStyle(Color.white.opacity(0.76))
                            .multilineTextAlignment(.leading)
                            .lineSpacing(2.5)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                // Bottom Bar: Pure Native watchOS 26 Liquid Glass Orbs & Capsule!
                HStack(spacing: 6) {
                    Button {
                        stepVerse(in: surah, delta: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(currentAyahNumber > 1 || surah.number > 1 ? Color.white : Color.white.opacity(0.28))
                            .frame(width: 34, height: 34)
                            .watchGlassOrb()
                    }
                    .buttonStyle(.plain)
                    .disabled(currentAyahNumber <= 1 && surah.number <= 1)

                    Button {
                        store.toggleBookmark(surah: surah.number, ayah: currentAyahNumber)
                    } label: {
                        Image(systemName: bookmarked ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(bookmarked ? 1.0 : 0.72))
                            .frame(width: 34, height: 34)
                            .watchGlassOrb(prominent: bookmarked)
                    }
                    .buttonStyle(.plain)

                    Button {
                        stepVerse(in: surah, delta: 1)
                    } label: {
                        HStack(spacing: 4) {
                            Text(
                                currentAyahNumber < surah.ayahCount
                                    ? AppLanguage.m(lang, en: "Next", id: "Lanjut", ms: "Lanjut")
                                    : AppLanguage.m(lang, en: "Next Surah", id: "Surah", ms: "Surah")
                            )
                            .font(.system(size: 12, weight: .semibold))
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .watchGlassCapsule(prominent: true)
                    }
                    .buttonStyle(.plain)
                    .disabled(currentAyahNumber >= surah.ayahCount && surah.number >= 114)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 12)
        }
        .id("\(surah.number):\(currentAyahNumber)")
    }

    @ViewBuilder
    private func continuousFlowReaderBody(surah: WatchSurah, lang: AppLanguage) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    if surah.showHeaderBismillah && surah.number != 1 && surah.number != 9 {
                        Text(WatchQuranRepository.bismillahArabic)
                            .font(WatchQuranRepository.arabicFont(size: max(17, store.arabicFontSize - 4)))
                            .foregroundStyle(Color.white.opacity(0.84))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 2)
                    }

                    ForEach(surah.ayahs) { ayah in
                        let saved = store.isBookmarked(surah: surah.number, ayah: ayah.number)

                        VStack(alignment: .leading, spacing: 7) {
                            HStack {
                                Text("\(surah.number):\(ayah.number)")
                                    .font(.system(size: 10.5, weight: .semibold, design: .rounded).monospacedDigit())
                                    .foregroundStyle(Color.white.opacity(0.50))

                                Spacer()

                                if saved {
                                    Image(systemName: "bookmark.fill")
                                        .font(.system(size: 10))
                                        .foregroundStyle(Color.white.opacity(0.85))
                                }
                            }

                            Text(ayah.arabic + WatchArabicNumerals.medallion(ayah.number))
                                .font(WatchQuranRepository.arabicFont(size: store.arabicFontSize))
                                .foregroundStyle(Color.white)
                                .multilineTextAlignment(.trailing)
                                .lineSpacing(5.5)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .environment(\.layoutDirection, .rightToLeft)

                            if store.showTransliteration && !ayah.transliteration.isEmpty {
                                Text(ayah.transliteration)
                                    .font(.system(size: 11).italic())
                                    .foregroundStyle(Color.white.opacity(0.62))
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            if store.showTranslation {
                                Text(ayah.translation(for: lang))
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.white.opacity(0.76))
                                    .lineSpacing(2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            Divider()
                                .overlay(Color.white.opacity(0.10))
                                .padding(.top, 2)
                        }
                        .id(ayah.number)
                        .onTapGesture {
                            currentAyahNumber = ayah.number
                            store.recordReadingSpot(surah: surah, ayah: ayah)
                            WatchHaptics.click()
                        }
                    }

                    if surah.number < 114, let nextS = repository.surah(surah.number + 1) {
                        Button {
                            currentSurahNumber = nextS.number
                            currentAyahNumber = 1
                            if let firstA = nextS.ayahs.first {
                                store.recordReadingSpot(surah: nextS, ayah: firstA)
                            }
                            WatchHaptics.success()
                        } label: {
                            HStack {
                                Text("\(nextS.number). \(nextS.name)")
                                    .font(.system(size: 12.5, weight: .semibold))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10.5, weight: .bold))
                            }
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 13)
                            .frame(height: 36)
                            .watchGlassCapsule(prominent: true)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 14)
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    proxy.scrollTo(currentAyahNumber, anchor: .top)
                }
            }
        }
    }

    private func stepVerse(in surah: WatchSurah, delta: Int) {
        let target = currentAyahNumber + delta
        if target >= 1 && target <= surah.ayahCount {
            currentAyahNumber = target
            if let ay = repository.ayah(surah: surah.number, ayah: target) {
                store.recordReadingSpot(surah: surah, ayah: ay)
            }
            WatchHaptics.click()
        } else if delta > 0 && surah.number < 114, let nextS = repository.surah(surah.number + 1) {
            currentSurahNumber = nextS.number
            currentAyahNumber = 1
            if let first = nextS.ayahs.first {
                store.recordReadingSpot(surah: nextS, ayah: first)
            }
            WatchHaptics.success()
        } else if delta < 0 && surah.number > 1, let prevS = repository.surah(surah.number - 1) {
            currentSurahNumber = prevS.number
            currentAyahNumber = prevS.ayahCount
            if let last = prevS.ayahs.last {
                store.recordReadingSpot(surah: prevS, ayah: last)
            }
            WatchHaptics.click()
        }
    }
}

// MARK: - Minimalist Watch Reader Display & Verse Jump Sheet (Pure Native Liquid Glass Controls)

private struct WatchReaderDisplaySheet: View {
    @EnvironmentObject private var store: WatchQuranStore
    @Environment(\.dismiss) private var dismiss

    let surah: WatchSurah
    @Binding var currentAyahNumber: Int
    let onJumpAyah: (Int) -> Void

    @State private var wheelVerse: Int = 1

    var body: some View {
        let lang = store.language
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                // Mode Pills: Pure Native Liquid Glass
                HStack(spacing: 6) {
                    ForEach(WatchReaderMode.allCases) { mode in
                        let active = (store.readerMode == mode)
                        Button {
                            store.setReaderMode(mode)
                        } label: {
                            Text(mode.title(for: lang))
                                .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                                .foregroundStyle(Color.white.opacity(active ? 1.0 : 0.65))
                                .frame(maxWidth: .infinity)
                                .frame(height: 32)
                                .watchGlassCapsule(prominent: active)
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Arabic Font Size Orbs
                HStack {
                    Button {
                        store.adjustArabicFontSize(delta: -1.5)
                    } label: {
                        Text("A−")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .frame(width: 38, height: 34)
                            .watchGlassOrb()
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text("\(Int(store.arabicFontSize.rounded())) pt")
                        .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Color.white.opacity(0.88))

                    Spacer()

                    Button {
                        store.adjustArabicFontSize(delta: 1.5)
                    } label: {
                        Text("A+")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .frame(width: 38, height: 34)
                            .watchGlassOrb()
                    }
                    .buttonStyle(.plain)
                }

                Toggle(
                    AppLanguage.m(lang, en: "Translation", id: "Terjemahan", ms: "Terjemahan"),
                    isOn: Binding(
                        get: { store.showTranslation },
                        set: { store.setShowTranslation($0) }
                    )
                )
                .font(.system(size: 12.5))

                Toggle(
                    AppLanguage.m(lang, en: "Transliteration", id: "Latin", ms: "Rumi"),
                    isOn: Binding(
                        get: { store.showTransliteration },
                        set: { store.setShowTransliteration($0) }
                    )
                )
                .font(.system(size: 12.5))

                Picker(
                    AppLanguage.m(lang, en: "Verse", id: "Ayat", ms: "Ayat"),
                    selection: $wheelVerse
                ) {
                    ForEach(1...max(1, surah.ayahCount), id: \.self) { num in
                        Text("\(AppLanguage.m(lang, en: "Verse", id: "Ayat", ms: "Ayat")) \(num)")
                            .tag(num)
                    }
                }
                .frame(height: 52)

                Button {
                    onJumpAyah(wheelVerse)
                    dismiss()
                } label: {
                    Text("\(AppLanguage.m(lang, en: "Open", id: "Buka Ayat", ms: "Buka Ayat")) \(surah.number):\(wheelVerse)")
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .watchGlassCapsule(prominent: true)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
        }
        .onAppear {
            wheelVerse = currentAyahNumber
        }
    }
}

// MARK: - Page 3: Minimalist Digital Crown Tasbih (Continuous Hair-Thin Ring · Zero Dots · Zero Pulsing Halos!)

struct WatchCrownTasbihPage: View {
    @EnvironmentObject private var store: WatchQuranStore

    @State private var crownAccumulator: Double = 0.0
    @State private var lastCrownStep: Int = 0
    @State private var showPhrasePicker: Bool = false

    var body: some View {
        let dhikr = store.currentDhikr
        let cycle = max(1, store.tasbihCycle)
        let within = store.tasbihCount % cycle
        let displayWithin = (store.tasbihCount > 0 && within == 0) ? cycle : within
        let progress = min(1.0, max(0.0, CGFloat(displayWithin) / CGFloat(cycle)))

        GeometryReader { geo in
            let ringSize = min(geo.size.width, geo.size.height) - 22

            ZStack {
                Color.black.ignoresSafeArea()

                // Continuous Hair-Thin Minimalist Progress Ring (Zero dots, zero pulsing halos!)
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

                // Spacious Center Counter & Dhikr Typography
                VStack(spacing: 2) {
                    Text(dhikr.arabic)
                        .font(WatchQuranRepository.arabicFont(size: 17.5))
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

                // Top Corner Native Liquid Glass Orbs
                VStack {
                    HStack {
                        Button {
                            WatchHaptics.click()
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
            isHapticFeedbackEnabled: true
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
                                Text(item.arabic)
                                    .font(WatchQuranRepository.arabicFont(size: 15.5))
                                    .foregroundStyle(Color.white.opacity(0.84))
                                    .fixedSize(horizontal: false, vertical: true)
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
        let bearingInt = Int(qibla.qiblaBearingDegrees.rounded()) % 360

        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 6) {
                GeometryReader { geo in
                    let side = min(geo.size.width, geo.size.height)
                    let dialRotation = qibla.hasLiveHeading ? -qibla.headingDegrees : 0
                    let qiblaPointerAngle = qibla.hasLiveHeading ? qibla.relativeTurnAngle : qibla.qiblaBearingDegrees

                    ZStack {
                        // Clean Minimalist 36-Tick Watchmaker Compass Ring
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

                        // Sleek Monochrome Qibla Pointer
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

                        // Center Degree Readout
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

                // Native Liquid Glass Prayer Schedule Capsule
                Button {
                    WatchHaptics.click()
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
