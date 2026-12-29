import SwiftUI

// MARK: - Al-Qur'an for Apple Watch (Full Offline 114-Surah / 6,236-Ayah Reader · Lunar Prayer Dial · Crown Tasbih · Horological Qibla)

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
                WatchSanctuaryDialPage(onOpenQuranTab: {
                    withAnimation(.spring(duration: 0.32)) {
                        selectedPage = 1
                    }
                })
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

// MARK: - Page 1: Sanctuary Dial (Prayer Countdown · 3D Selenographic Moon · 5-Prayer Horizon · Quick Continue)

struct WatchSanctuaryDialPage: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore
    let onOpenQuranTab: () -> Void

    private static let goldAccent = Color(red: 0.93, green: 0.78, blue: 0.46)
    private static let emeraldAccent = Color(red: 0.32, green: 0.84, blue: 0.62)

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

                VStack(spacing: 7) {
                    // Row 1: Real 3D Selenographic Moon + Hijri Date + Streak
                    HStack(spacing: 6) {
                        WatchSelenographicMoonView(hijriDay: hijri.day, diameter: 22)

                        Text("\(hijri.day) \(hijri.monthName)")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.84))
                            .lineLimit(1)

                        Spacer(minLength: 2)

                        if store.streakDays > 0 {
                            HStack(spacing: 2.5) {
                                Circle()
                                    .fill(store.isTodayStreakActive ? Self.emeraldAccent : Self.goldAccent)
                                    .frame(width: 4.5, height: 4.5)
                                Text("\(store.streakDays)\(AppLanguage.m(lang, en: "d", id: "h", ms: "h"))")
                                    .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                                    .foregroundStyle(Self.goldAccent)
                            }
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 2.5)
                            .background(Color.white.opacity(0.10), in: Capsule())
                        }
                    }

                    Spacer(minLength: 0)

                    // Row 2: Next Prayer Name + Horological Countdown + Scheduled Clock
                    VStack(spacing: 1.5) {
                        HStack(spacing: 4) {
                            Image(systemName: prayerSnap.nextPrayer.kind.systemIcon)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(Self.goldAccent)
                            Text("\(prayerSnap.nextPrayer.kind.title(for: lang)) · \(prayerSnap.formattedTime(prayerSnap.nextPrayer.time))")
                                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                .foregroundStyle(Color.white.opacity(0.86))
                        }

                        Text("-\(prayerSnap.formattedCountdown)")
                            .font(.system(size: 25, weight: .bold, design: .rounded).monospacedDigit())
                            .tracking(-0.6)
                            .foregroundStyle(Color.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }

                    // Row 3: Interactive 5-Prayer Horizon Strip (Strict Adhan-Time Discipline!)
                    HStack(spacing: 4) {
                        ForEach(obligatory) { item in
                            let done = store.completedPrayers.contains(item.kind.rawValue)
                            let entered = now >= item.time
                            let isCurrent = (currentEntered == item.kind)

                            Button {
                                _ = store.togglePrayer(item.kind, in: prayerSnap, now: now)
                            } label: {
                                VStack(spacing: 2.5) {
                                    ZStack {
                                        Circle()
                                            .fill(
                                                done
                                                    ? Self.emeraldAccent.opacity(0.24)
                                                    : (isCurrent ? Self.goldAccent.opacity(0.22) : Color.white.opacity(0.07))
                                            )
                                            .frame(width: 18, height: 18)
                                            .overlay(
                                                Circle()
                                                    .strokeBorder(
                                                        done
                                                            ? Self.emeraldAccent
                                                            : (isCurrent ? Self.goldAccent : Color.white.opacity(entered ? 0.28 : 0.12)),
                                                        lineWidth: isCurrent || done ? 1.1 : 0.6
                                                    )
                                            )

                                        if done {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 8.5, weight: .bold))
                                                .foregroundStyle(Self.emeraldAccent)
                                        } else {
                                            Circle()
                                                .fill(isCurrent ? Self.goldAccent : Color.white.opacity(entered ? 0.55 : 0.22))
                                                .frame(width: 4.5, height: 4.5)
                                        }
                                    }

                                    Text(item.kind.shortLabel(for: lang))
                                        .font(.system(size: 9, weight: isCurrent ? .bold : .medium))
                                        .foregroundStyle(done ? Self.emeraldAccent : (isCurrent ? Color.white : Color.white.opacity(0.55)))
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)

                    Spacer(minLength: 0)

                    // Row 4: Liquid Glass Quick Continue Reading Capsule
                    Button {
                        store.openLastRead()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "book.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Self.goldAccent)

                            VStack(alignment: .leading, spacing: 0.5) {
                                Text("\(surahTitle) · \(store.lastSurahNumber):\(store.lastAyahNumber)")
                                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(Color.white)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 2)

                            Text(canonical.arabic)
                                .font(WatchQuranRepository.arabicFont(size: 13.5))
                                .foregroundStyle(Self.goldAccent)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 11)
                        .frame(height: 33)
                        .watchGlassCapsule()
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 9)
                .padding(.top, 2)
                .padding(.bottom, 5)
            }
        }
    }
}

// MARK: - Page 2: Complete Offline Al-Qur'an Browser (114 Surahs · 30 Juz · Sunnah Picks · Bookmarks · Quick Verse Jump)

struct WatchQuranBrowserPage: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore

    private enum BrowseFilter: String, CaseIterable, Identifiable {
        case surah
        case juz
        case sunnah
        case saved

        var id: String { rawValue }

        func label(for lang: AppLanguage) -> String {
            switch self {
            case .surah: return "Surah"
            case .juz: return "Juz"
            case .sunnah: return "Sunnah"
            case .saved: return "★"
            }
        }
    }

    @State private var filter: BrowseFilter = .surah
    @State private var searchText: String = ""

    private static let goldAccent = Color(red: 0.93, green: 0.78, blue: 0.46)

    var body: some View {
        let lang = store.language
        let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: store.lastSurahNumber)
        let lastSurahName = repository.surah(store.lastSurahNumber)?.name ?? canonical.latin
        let quickJump = repository.parseQuickJump(searchText)

        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 7) {
                    // 1. Continue Reading Hero Card
                    Button {
                        store.openLastRead()
                    } label: {
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(AppLanguage.m(lang, en: "Continue Reading", id: "Lanjut Baca", ms: "Sambung Baca"))
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(Self.goldAccent)
                                Text(lastSurahName)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Color.white)
                                    .lineLimit(1)
                                Text("\(AppLanguage.m(lang, en: "Verse", id: "Ayat", ms: "Ayat")) \(store.lastAyahNumber) · Juz \(store.lastJuz)")
                                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                                    .foregroundStyle(Color.white.opacity(0.65))
                            }

                            Spacer(minLength: 4)

                            Text(canonical.arabic)
                                .font(WatchQuranRepository.arabicFont(size: 18))
                                .foregroundStyle(Color.white.opacity(0.92))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 9)
                        .watchGlassCard(cornerRadius: 15)
                    }
                    .buttonStyle(.plain)

                    // 2. Native Wrist Search & Direct Reference Jump ("18:10", "Kahf", "2:255")
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.55))

                        TextField(
                            AppLanguage.m(lang, en: "Surah or 18:10", id: "Surah / 18:10", ms: "Surah / 18:10"),
                            text: $searchText
                        )
                        .font(.system(size: 12))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.white.opacity(0.5))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 31)
                    .watchGlassCapsule()

                    if let quickJump {
                        let sObj = repository.surah(quickJump.surahNumber)
                        Button {
                            store.openSurah(quickJump.surahNumber, ayah: quickJump.initialAyah)
                        } label: {
                            HStack {
                                Image(systemName: "arrow.forward.circle.fill")
                                    .foregroundStyle(Self.goldAccent)
                                Text("\(sObj?.name ?? "Surah \(quickJump.surahNumber)") · \(quickJump.surahNumber):\(quickJump.initialAyah)")
                                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(Color.white)
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 32)
                            .watchGlassCapsule(prominentTint: Self.goldAccent)
                        }
                        .buttonStyle(.plain)
                    }

                    // 3. Filter Segment Strip (Surah · Juz · Sunnah · ★)
                    if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        HStack(spacing: 4) {
                            ForEach(BrowseFilter.allCases) { item in
                                let active = (filter == item)
                                Button {
                                    WatchHaptics.click()
                                    withAnimation(.spring(duration: 0.25)) {
                                        filter = item
                                    }
                                } label: {
                                    Text(item.label(for: lang))
                                        .font(.system(size: 11, weight: active ? .bold : .medium))
                                        .foregroundStyle(active ? Color.black : Color.white.opacity(0.78))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 26)
                                        .background(
                                            active ? Self.goldAccent : Color.white.opacity(0.09),
                                            in: Capsule(style: .continuous)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // 4. Filtered Quran Catalog Rows
                    if !repository.isLoaded {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                        .padding(.vertical, 16)
                    } else if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        ForEach(repository.filterSurahs(searchText)) { surah in
                            surahRow(surah, lang: lang)
                        }
                    } else {
                        switch filter {
                        case .surah:
                            ForEach(repository.surahs) { surah in
                                surahRow(surah, lang: lang)
                            }
                        case .juz:
                            ForEach(repository.juzList) { jInfo in
                                Button {
                                    store.openSurah(jInfo.startSurahNumber, ayah: jInfo.startAyahNumber)
                                } label: {
                                    HStack(spacing: 8) {
                                        Text("\(jInfo.juz)")
                                            .font(.system(size: 11.5, weight: .bold, design: .rounded).monospacedDigit())
                                            .foregroundStyle(Self.goldAccent)
                                            .frame(width: 24, height: 24)
                                            .background(Self.goldAccent.opacity(0.16), in: Circle())

                                        VStack(alignment: .leading, spacing: 1.5) {
                                            Text("Juz \(jInfo.juz)")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(Color.white)
                                            Text("\(jInfo.startSurahName) · \(jInfo.startSurahNumber):\(jInfo.startAyahNumber)")
                                                .font(.system(size: 10.5).monospacedDigit())
                                                .foregroundStyle(Color.white.opacity(0.6))
                                                .lineLimit(1)
                                        }

                                        Spacer(minLength: 2)

                                        Text(jInfo.startSurahArabic)
                                            .font(WatchQuranRepository.arabicFont(size: 15))
                                            .foregroundStyle(Color.white.opacity(0.86))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7.5)
                                    .watchGlassCard(cornerRadius: 13)
                                }
                                .buttonStyle(.plain)
                            }
                        case .sunnah:
                            ForEach(WatchQuranRepository.sunnahPicks) { pick in
                                Button {
                                    store.openSurah(pick.surahNumber, ayah: pick.ayahNumber)
                                } label: {
                                    HStack(spacing: 8) {
                                        VStack(alignment: .leading, spacing: 1.5) {
                                            Text(pick.title)
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(Color.white)
                                            Text(lang == .english ? pick.subtitleEN : pick.subtitleID)
                                                .font(.system(size: 10.5).monospacedDigit())
                                                .foregroundStyle(Self.goldAccent.opacity(0.9))
                                        }
                                        Spacer(minLength: 2)
                                        Text(pick.arabicTitle)
                                            .font(WatchQuranRepository.arabicFont(size: 15.5))
                                            .foregroundStyle(Color.white.opacity(0.9))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .watchGlassCard(cornerRadius: 13)
                                }
                                .buttonStyle(.plain)
                            }
                        case .saved:
                            if store.bookmarkedVerseKeys.isEmpty {
                                Text(AppLanguage.m(lang, en: "Tap ★ on any verse while reading to save it here.", id: "Ketuk ★ pada ayat saat membaca untuk menyimpannya di sini.", ms: "Ketik ★ pada ayat semasa membaca untuk simpan di sini."))
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(Color.white.opacity(0.6))
                                    .multilineTextAlignment(.center)
                                    .padding(.vertical, 14)
                                    .frame(maxWidth: .infinity)
                            } else {
                                ForEach(store.bookmarkedVerseKeys, id: \.self) { key in
                                    let parts = key.split(separator: ":").compactMap { Int($0) }
                                    if parts.count == 2,
                                       let sObj = repository.surah(parts[0]) {
                                        Button {
                                            store.openSurah(parts[0], ayah: parts[1])
                                        } label: {
                                            HStack {
                                                Image(systemName: "star.fill")
                                                    .font(.system(size: 10.5))
                                                    .foregroundStyle(Self.goldAccent)
                                                VStack(alignment: .leading, spacing: 1) {
                                                    Text("\(sObj.name) · \(parts[0]):\(parts[1])")
                                                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                                        .foregroundStyle(Color.white)
                                                    Text(sObj.meaning(for: lang))
                                                        .font(.system(size: 10))
                                                        .foregroundStyle(Color.white.opacity(0.55))
                                                }
                                                Spacer()
                                                Text(sObj.arabicName)
                                                    .font(WatchQuranRepository.arabicFont(size: 15))
                                                    .foregroundStyle(Color.white.opacity(0.88))
                                            }
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 8)
                                            .watchGlassCard(cornerRadius: 13)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 14)
            }
        }
    }

    @ViewBuilder
    private func surahRow(_ surah: WatchSurah, lang: AppLanguage) -> some View {
        Button {
            let startAyah = (surah.number == store.lastSurahNumber) ? store.lastAyahNumber : 1
            store.openSurah(surah.number, ayah: startAyah)
        } label: {
            HStack(spacing: 8) {
                Text("\(surah.number)")
                    .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(Self.goldAccent)
                    .frame(width: 24, height: 24)
                    .background(Color.white.opacity(0.08), in: Circle())

                VStack(alignment: .leading, spacing: 1.5) {
                    Text(surah.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                    Text("\(surah.meaning(for: lang)) · \(surah.ayahCount)")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.white.opacity(0.56))
                        .lineLimit(1)
                }

                Spacer(minLength: 2)

                Text(surah.arabicName)
                    .font(WatchQuranRepository.arabicFont(size: 15.5))
                    .foregroundStyle(Color.white.opacity(0.92))
                    .lineLimit(1)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7.5)
            .watchGlassCard(cornerRadius: 13)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Dedicated Full-Screen Apple Watch Al-Qur'an Reader (Focus Ayah Mode + Continuous Stream Mode!)

struct WatchSurahReaderView: View {
    @EnvironmentObject private var repository: WatchQuranRepository
    @EnvironmentObject private var store: WatchQuranStore

    let initialSurahNumber: Int
    let initialAyahNumber: Int

    @State private var currentSurahNumber: Int = 1
    @State private var currentAyahNumber: Int = 1
    @State private var showDisplaySheet: Bool = false

    private static let goldAccent = Color(red: 0.93, green: 0.78, blue: 0.46)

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
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Self.goldAccent)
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
            VStack(alignment: .trailing, spacing: 9) {
                // Metadata Pill Bar
                HStack(spacing: 5) {
                    Text("\(surah.number):\(currentAyahNumber) / \(surah.ayahCount)")
                        .font(.system(size: 10.5, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Self.goldAccent)

                    Spacer()

                    if let ayah {
                        Text("Juz \(ayah.juz) · \(AppLanguage.m(lang, en: "p.", id: "hal.", ms: "hlm.")) \(ayah.page)")
                            .font(.system(size: 10, weight: .medium).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.56))
                    }
                }

                // Bismillah Header on Verse 1 (except Surah 1 & Surah 9)
                if currentAyahNumber == 1 && surah.showHeaderBismillah && surah.number != 1 && surah.number != 9 {
                    Text(WatchQuranRepository.bismillahArabic)
                        .font(WatchQuranRepository.arabicFont(size: max(17, store.arabicFontSize - 4)))
                        .foregroundStyle(Self.goldAccent.opacity(0.92))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 3)
                }

                // Authentic Amiri Mushaf Arabic Calligraphy + Ornamental Verse Medallion
                if let ayah {
                    Text(ayah.arabic + WatchArabicNumerals.medallion(ayah.number))
                        .font(WatchQuranRepository.arabicFont(size: store.arabicFontSize))
                        .foregroundStyle(Color.white)
                        .multilineTextAlignment(.trailing)
                        .lineSpacing(6)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .environment(\.layoutDirection, .rightToLeft)
                        .padding(.vertical, 2)

                    if store.showTransliteration && !ayah.transliteration.isEmpty {
                        Text(ayah.transliteration)
                            .font(.system(size: 11.5, weight: .regular).italic())
                            .foregroundStyle(Self.goldAccent.opacity(0.84))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if store.showTranslation {
                        Divider()
                            .overlay(Color.white.opacity(0.14))

                        Text(ayah.translation(for: lang))
                            .font(.system(size: 12.5, weight: .regular))
                            .foregroundStyle(Color.white.opacity(0.84))
                            .multilineTextAlignment(.leading)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                // Tactile Bottom Verse Stepper + Bookmark Bar
                HStack(spacing: 6) {
                    Button {
                        stepVerse(in: surah, delta: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(currentAyahNumber > 1 || surah.number > 1 ? Color.white : Color.white.opacity(0.28))
                            .frame(maxWidth: .infinity)
                            .frame(height: 32)
                            .watchGlassCapsule()
                    }
                    .buttonStyle(.plain)
                    .disabled(currentAyahNumber <= 1 && surah.number <= 1)

                    Button {
                        store.toggleBookmark(surah: surah.number, ayah: currentAyahNumber)
                    } label: {
                        Image(systemName: bookmarked ? "star.fill" : "star")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(bookmarked ? Self.goldAccent : Color.white.opacity(0.8))
                            .frame(width: 36, height: 32)
                            .watchGlassCapsule()
                    }
                    .buttonStyle(.plain)

                    Button {
                        stepVerse(in: surah, delta: 1)
                    } label: {
                        HStack(spacing: 3) {
                            Text(
                                currentAyahNumber < surah.ayahCount
                                    ? AppLanguage.m(lang, en: "Next", id: "Lanjut", ms: "Lanjut")
                                    : AppLanguage.m(lang, en: "Surah", id: "Surah", ms: "Surah")
                            )
                            .font(.system(size: 11.5, weight: .semibold))
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10.5, weight: .bold))
                        }
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(Self.goldAccent, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(currentAyahNumber >= surah.ayahCount && surah.number >= 114)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 9)
            .padding(.bottom, 12)
        }
        .id("\(surah.number):\(currentAyahNumber)")
    }

    @ViewBuilder
    private func continuousFlowReaderBody(surah: WatchSurah, lang: AppLanguage) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if surah.showHeaderBismillah && surah.number != 1 && surah.number != 9 {
                        Text(WatchQuranRepository.bismillahArabic)
                            .font(WatchQuranRepository.arabicFont(size: max(17, store.arabicFontSize - 4)))
                            .foregroundStyle(Self.goldAccent)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }

                    ForEach(surah.ayahs) { ayah in
                        let isCurrent = (ayah.number == currentAyahNumber)
                        let saved = store.isBookmarked(surah: surah.number, ayah: ayah.number)

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("\(surah.number):\(ayah.number)")
                                    .font(.system(size: 10.5, weight: .bold, design: .rounded).monospacedDigit())
                                    .foregroundStyle(isCurrent ? Self.goldAccent : Color.white.opacity(0.6))

                                Spacer()

                                Button {
                                    store.toggleBookmark(surah: surah.number, ayah: ayah.number)
                                } label: {
                                    Image(systemName: saved ? "star.fill" : "star")
                                        .font(.system(size: 11))
                                        .foregroundStyle(saved ? Self.goldAccent : Color.white.opacity(0.45))
                                }
                                .buttonStyle(.plain)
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
                                    .foregroundStyle(Self.goldAccent.opacity(0.82))
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            if store.showTranslation {
                                Text(ayah.translation(for: lang))
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.white.opacity(0.80))
                                    .lineSpacing(1.5)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(10)
                        .watchGlassCard(cornerRadius: 14)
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
                                    .font(.system(size: 12.5, weight: .bold))
                                Spacer()
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .foregroundStyle(Color.black)
                            .padding(.horizontal, 12)
                            .frame(height: 34)
                            .background(Self.goldAccent, in: Capsule(style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 8)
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

// MARK: - Watch Reader Typography, Mode & Verse Wheel Jump Sheet

private struct WatchReaderDisplaySheet: View {
    @EnvironmentObject private var store: WatchQuranStore
    @Environment(\.dismiss) private var dismiss

    let surah: WatchSurah
    @Binding var currentAyahNumber: Int
    let onJumpAyah: (Int) -> Void

    @State private var wheelVerse: Int = 1

    private static let goldAccent = Color(red: 0.93, green: 0.78, blue: 0.46)

    var body: some View {
        let lang = store.language
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                // Reading Mode Toggle
                HStack(spacing: 5) {
                    ForEach(WatchReaderMode.allCases) { mode in
                        let active = (store.readerMode == mode)
                        Button {
                            store.setReaderMode(mode)
                        } label: {
                            Text(mode.title(for: lang))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(active ? Color.black : Color.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 30)
                                .background(
                                    active ? Self.goldAccent : Color.white.opacity(0.10),
                                    in: Capsule(style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Arabic Calligraphy Size Controls
                HStack {
                    Button {
                        store.adjustArabicFontSize(delta: -1.5)
                    } label: {
                        Text("A-")
                            .font(.system(size: 12.5, weight: .bold))
                            .frame(width: 42, height: 32)
                            .watchGlassCapsule()
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text("\(Int(store.arabicFontSize.rounded())) pt")
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Self.goldAccent)

                    Spacer()

                    Button {
                        store.adjustArabicFontSize(delta: 1.5)
                    } label: {
                        Text("A+")
                            .font(.system(size: 13.5, weight: .bold))
                            .frame(width: 42, height: 32)
                            .watchGlassCapsule()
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
                .tint(Self.goldAccent)

                Toggle(
                    AppLanguage.m(lang, en: "Transliteration", id: "Latin", ms: "Rumi"),
                    isOn: Binding(
                        get: { store.showTransliteration },
                        set: { store.setShowTransliteration($0) }
                    )
                )
                .font(.system(size: 12.5))
                .tint(Self.goldAccent)

                // Direct Ayah Wheel Picker Jump
                VStack(spacing: 4) {
                    Picker(
                        AppLanguage.m(lang, en: "Jump to Verse", id: "Lompat ke Ayat", ms: "Lompat ke Ayat"),
                        selection: $wheelVerse
                    ) {
                        ForEach(1...max(1, surah.ayahCount), id: \.self) { num in
                            Text("\(AppLanguage.m(lang, en: "Verse", id: "Ayat", ms: "Ayat")) \(num)")
                                .tag(num)
                        }
                    }
                    .frame(height: 54)

                    Button {
                        onJumpAyah(wheelVerse)
                        dismiss()
                    } label: {
                        Text("\(AppLanguage.m(lang, en: "Go to", id: "Buka Ayat", ms: "Buka Ayat")) \(surah.number):\(wheelVerse)")
                            .font(.system(size: 12, weight: .bold).monospacedDigit())
                            .foregroundStyle(Color.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 32)
                            .background(Self.goldAccent, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
        }
        .onAppear {
            wheelVerse = currentAyahNumber
        }
    }
}

// MARK: - Page 3: Eyes-Free Digital Crown Haptic Tasbih (33-Bead Horological Perimeter Ring)

struct WatchCrownTasbihPage: View {
    @EnvironmentObject private var store: WatchQuranStore

    @State private var crownAccumulator: Double = 0.0
    @State private var lastCrownStep: Int = 0
    @State private var showPhrasePicker: Bool = false

    private static let goldAccent = Color(red: 0.93, green: 0.78, blue: 0.46)
    private static let tealAccent = Color(red: 0.30, green: 0.82, blue: 0.72)

    var body: some View {
        let dhikr = store.currentDhikr
        let cycle = store.tasbihCycle
        let within = store.tasbihCount % cycle
        let displayWithin = (store.tasbihCount > 0 && within == 0) ? cycle : within

        GeometryReader { geo in
            let ringDiameter = min(geo.size.width, geo.size.height) - 10

            ZStack {
                Color.black.ignoresSafeArea()

                RadialGradient(
                    colors: [
                        Self.tealAccent.opacity(0.16),
                        Color.black
                    ],
                    center: .center,
                    startRadius: 6,
                    endRadius: ringDiameter * 0.62
                )
                .ignoresSafeArea()

                // Precision 33-Bead Horological Ring
                Canvas { ctx, size in
                    let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5 + 3)
                    let radius = min(size.width, size.height) * 0.435
                    let beadTotal = 33
                    let litBeads = Int((Double(displayWithin) / Double(max(1, cycle)) * Double(beadTotal)).rounded())

                    for i in 0..<beadTotal {
                        let angle = (Double(i) / Double(beadTotal)) * 2.0 * .pi - (.pi * 0.5)
                        let pt = CGPoint(
                            x: center.x + CGFloat(cos(angle)) * radius,
                            y: center.y + CGFloat(sin(angle)) * radius
                        )
                        let isMilestone = ((i + 1) % 11 == 0)
                        let isLit = (i < litBeads)
                        let isHead = (i == max(0, litBeads - 1) && displayWithin > 0)
                        let dotR: CGFloat = isHead ? 3.5 : (isMilestone ? 2.8 : 2.1)
                        let rect = CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2)

                        if isHead {
                            let halo = rect.insetBy(dx: -2.6, dy: -2.6)
                            ctx.fill(Path(ellipseIn: halo), with: .color(Self.goldAccent.opacity(0.32)))
                        }

                        let fillCol: Color = isLit
                            ? (isMilestone ? Self.goldAccent : Self.tealAccent)
                            : Color.white.opacity(isMilestone ? 0.28 : 0.13)
                        ctx.fill(Path(ellipseIn: rect), with: .color(fillCol))
                    }
                }
                .allowsHitTesting(false)

                // Center Interactive Tap Zone
                VStack(spacing: 2) {
                    Text(dhikr.arabic)
                        .font(WatchQuranRepository.arabicFont(size: 18))
                        .foregroundStyle(Self.goldAccent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                        .frame(maxWidth: ringDiameter * 0.68)

                    HStack(alignment: .firstTextBaseline, spacing: 2.5) {
                        Text("\(displayWithin)")
                            .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(Color.white)
                            .contentTransition(.numericText())
                        Text("/\(cycle)")
                            .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.5))
                    }

                    Text(dhikr.latin)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.72))
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                        .frame(maxWidth: ringDiameter * 0.66)
                }
                .offset(y: 3)
                .contentShape(Circle())
                .onTapGesture {
                    store.incrementTasbih()
                }

                // Top Corner Phrase & Reset Controls
                VStack {
                    HStack {
                        Button {
                            WatchHaptics.click()
                            showPhrasePicker = true
                        } label: {
                            Image(systemName: "list.bullet")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(Color.white.opacity(0.85))
                                .frame(width: 26, height: 26)
                                .watchGlassOrb()
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button {
                            store.resetTasbih()
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Color.white.opacity(0.75))
                                .frame(width: 26, height: 26)
                                .watchGlassOrb()
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 8)
                    .padding(.top, 1)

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
                VStack(alignment: .leading, spacing: 6) {
                    Button {
                        store.toggleTasbihCycle()
                    } label: {
                        HStack {
                            Text(AppLanguage.m(store.language, en: "Target Cycle", id: "Putaran Target", ms: "Kitaran Sasaran"))
                                .font(.system(size: 12, weight: .semibold))
                            Spacer()
                            Text("\(store.tasbihCycle)")
                                .font(.system(size: 12.5, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(Self.goldAccent)
                        }
                        .padding(.horizontal, 10)
                        .frame(height: 32)
                        .watchGlassCapsule()
                    }
                    .buttonStyle(.plain)

                    ForEach(WatchDhikrPhrase.catalog) { item in
                        let selected = (item.index == store.tasbihPhraseIdx)
                        Button {
                            store.selectDhikrPhrase(item.index)
                            showPhrasePicker = false
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(item.latin)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(selected ? Self.goldAccent : Color.white)
                                        .lineLimit(1)
                                    Spacer()
                                    if selected {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(Self.goldAccent)
                                    }
                                }
                                Text(item.arabic)
                                    .font(WatchQuranRepository.arabicFont(size: 15))
                                    .foregroundStyle(Color.white.opacity(0.88))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .watchGlassCard(cornerRadius: 13)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
            }
        }
    }
}

// MARK: - Page 4: Horological Wrist Qibla Compass & Full 5-Prayer Schedule Sheet

struct WatchQiblaAndSchedulePage: View {
    @EnvironmentObject private var store: WatchQuranStore
    @StateObject private var qibla = WatchQiblaHeadingService()
    @State private var showFullSchedule: Bool = false

    private static let goldAccent = Color(red: 0.93, green: 0.78, blue: 0.46)
    private static let emeraldAccent = Color(red: 0.32, green: 0.84, blue: 0.62)

    var body: some View {
        let lang = store.language
        let aligned = qibla.isAlignedToKaaba
        let bearingInt = Int(qibla.qiblaBearingDegrees.rounded()) % 360
        let ringColor = aligned ? Self.emeraldAccent : Self.goldAccent

        ZStack {
            Color.black.ignoresSafeArea()

            RadialGradient(
                colors: [
                    ringColor.opacity(aligned ? 0.22 : 0.12),
                    Color.black
                ],
                center: .center,
                startRadius: 6,
                endRadius: 96
            )
            .ignoresSafeArea()

            VStack(spacing: 4) {
                // Watchmaker 72-Tick Qibla Dial
                GeometryReader { geo in
                    let side = min(geo.size.width, geo.size.height)
                    let dialRotation = qibla.hasLiveHeading ? -qibla.headingDegrees : 0
                    let qiblaPointerAngle = qibla.hasLiveHeading ? qibla.relativeTurnAngle : qibla.qiblaBearingDegrees

                    ZStack {
                        // Rotating Compass Bezel
                        Canvas { ctx, size in
                            let c = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                            let r = min(size.width, size.height) * 0.45

                            for idx in 0..<72 {
                                let deg = Double(idx) * 5.0
                                let rad = (deg - 90.0) * .pi / 180.0
                                let isCardinal = (idx % 18 == 0)
                                let isMajor = (idx % 6 == 0)
                                let tickLen: CGFloat = isCardinal ? 7.5 : (isMajor ? 5.0 : 2.8)
                                let p1 = CGPoint(x: c.x + CGFloat(cos(rad)) * r, y: c.y + CGFloat(sin(rad)) * r)
                                let p2 = CGPoint(x: c.x + CGFloat(cos(rad)) * (r - tickLen), y: c.y + CGFloat(sin(rad)) * (r - tickLen))

                                var tick = Path()
                                tick.move(to: p1)
                                tick.addLine(to: p2)
                                let col: Color = (idx == 0)
                                    ? Color(red: 0.95, green: 0.36, blue: 0.36)
                                    : Color.white.opacity(isCardinal ? 0.80 : (isMajor ? 0.42 : 0.18))
                                ctx.stroke(tick, with: .color(col), lineWidth: isCardinal ? 1.5 : 0.8)
                            }
                        }
                        .rotationEffect(.degrees(dialRotation))

                        // Precision Qibla Needle Pointing to Makkah
                        ZStack {
                            Capsule(style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [ringColor, ringColor.opacity(0.18)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: 2.5, height: side * 0.36)
                                .offset(y: -side * 0.18)

                            Image(systemName: "location.north.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(ringColor)
                                .offset(y: -side * 0.37)
                        }
                        .rotationEffect(.degrees(qiblaPointerAngle))
                        .animation(.spring(duration: 0.28, bounce: 0.06), value: qiblaPointerAngle)

                        // Center Bearing Readout
                        VStack(spacing: 1) {
                            Text("\(bearingInt)°")
                                .font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(aligned ? Self.emeraldAccent : Color.white)
                            Text(
                                aligned
                                    ? AppLanguage.m(lang, en: "Makkah ✓", id: "Kiblat ✓", ms: "Kiblat ✓")
                                    : qibla.locationLabel
                            )
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(aligned ? Self.emeraldAccent : Color.white.opacity(0.62))
                            .lineLimit(1)
                        }
                    }
                    .frame(width: side, height: side)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                // Bottom Schedule Sheet Pill
                Button {
                    WatchHaptics.click()
                    showFullSchedule = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "clock")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Self.goldAccent)
                        Text(AppLanguage.m(lang, en: "Today's Prayers", id: "Jadwal Sholat", ms: "Waktu Solat"))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(Color.white)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 29)
                    .watchGlassCapsule()
                }
                .buttonStyle(.plain)
                .padding(.bottom, 4)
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
            ScrollView {
                VStack(spacing: 6) {
                    HStack {
                        Text(snap.preset.cityName)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Self.goldAccent)
                        Spacer()
                        Text("\(AppLanguage.m(lang, en: "Imsak", id: "Imsak", ms: "Imsak")) \(snap.formattedTime(snap.imsakTime))")
                            .font(.system(size: 10.5).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.6))
                    }
                    .padding(.horizontal, 4)

                    ForEach(snap.todayEntries) { item in
                        let done = store.completedPrayers.contains(item.kind.rawValue)
                        let entered = now >= item.time
                        Button {
                            if item.kind.isObligatory {
                                _ = store.togglePrayer(item.kind, in: snap, now: now)
                            }
                        } label: {
                            HStack {
                                Image(systemName: done ? "checkmark.circle.fill" : item.kind.systemIcon)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(done ? Self.emeraldAccent : (entered ? Self.goldAccent : Color.white.opacity(0.5)))
                                    .frame(width: 18)

                                Text(item.kind.title(for: lang))
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(Color.white)

                                Spacer()

                                Text(snap.formattedTime(item.time))
                                    .font(.system(size: 12, weight: .medium, design: .rounded).monospacedDigit())
                                    .foregroundStyle(done ? Self.emeraldAccent : Color.white.opacity(0.82))
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 33)
                            .watchGlassCard(cornerRadius: 12)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
            }
        }
    }
}
