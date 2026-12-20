import SwiftUI

struct QuranHomeView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var tafsir: QuranTafsirService
    @Environment(\.quranTheme) private var theme
    @Namespace private var browseNamespace
    @Namespace private var filterNamespace
    @Namespace private var prayerPillNamespace

    @State private var browseMode: BrowseMode = .surah
    @State private var surahFilter: SurahFilter = .all
    @State private var currentTimeZone: TimeZone = .current
    @State private var isPrayerSlimPill: Bool = false
    @State private var lastScrollBand: Int = 0
    @State private var dailyTafsirTarget: TafsirSheetTarget? = nil

    private var displayedSurahs: [Surah] {
        switch surahFilter {
        case .all: return repository.surahs
        case .makkiyah: return repository.surahs.filter(\.isMakkiyah)
        case .madaniyah: return repository.surahs.filter { !$0.isMakkiyah }
        case .sajdah: return repository.surahs.filter(\.hasSajda)
        }
    }

    var body: some View {
        NavigationStack(path: $store.navigationPath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        lastReadHeroCard
                        muslimDailyQuickRow

                        if store.isRamadanActiveOnHome {
                            ramadanHomeCard
                        }

                        contextualSunnahPill

                        if store.showDailyVerseOnHome {
                            dailyVerseCard
                        }

                        browseSegmentedBar
                            .padding(.top, 2)

                        if browseMode == .surah {
                            surahFilterStrip
                            surahListSection
                        } else if browseMode == .juz {
                            juzListSection
                        } else {
                            pageListSection
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 62)
                    .padding(.bottom, 18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .containerRelativeFrame(.horizontal)
                }
                .onScrollGeometryChange(for: Int.self) { geo in
                    let y = max(0, geo.contentOffset.y + geo.contentInsets.top)
                    let maxOffset = max(1, geo.contentSize.height - geo.containerSize.height)
                    let clamped = min(y, maxOffset)
                    return Int((clamped / 16.0).rounded(.down))
                } action: { _, nextBand in
                    let delta = nextBand - lastScrollBand
                    guard delta != 0 else { return }
                    lastScrollBand = nextBand

                    if nextBand <= 2 {
                        if isPrayerSlimPill {
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                isPrayerSlimPill = false
                            }
                        }
                    } else if delta >= 1 && nextBand >= 3 && !isPrayerSlimPill {
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isPrayerSlimPill = true
                        }
                    } else if delta <= -2 && isPrayerSlimPill {
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isPrayerSlimPill = false
                        }
                    }
                }
                .quranStatusBarScrollBlur()

                // Sticky Floating Liquid Glass Header (Dynamic-Island Prayer Pill + Quick Jump Orb)
                headerBar
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .zIndex(12)
            }
            .quranRootTabBarVisibility()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ReaderRoute.self) { route in
                SurahReaderView(route: route)
                    .id(route.id)
                    .quranEnableNativeSwipeBack()
                    .toolbar(.hidden, for: .navigationBar)
                    .onAppear {
                        quranDismissKeyboard()
                    }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
                currentTimeZone = .current
            }
            .quranDrawer(item: $dailyTafsirTarget) { item in
                TafsirReaderSheet(surah: item.surah, initialAyahNumber: item.initialAyahNumber)
                    .environmentObject(store)
                    .environmentObject(tafsir)
            }
        }
    }

    private var headerBar: some View {
        let lang = store.language
        return HStack(alignment: .center, spacing: 10) {
            HomePrayerHeaderPill(
                presetID: store.prayerCityPresetID,
                timeZone: currentTimeZone,
                language: lang,
                isSlim: isPrayerSlimPill,
                isRamadanActive: store.isRamadanActiveOnHome,
                glassNamespace: prayerPillNamespace,
                onTap: {
                    QuranHaptics.selection()
                    store.showPrayerSheet = true
                },
                onOpenQibla: {
                    QuranHaptics.selection()
                    store.showQiblaSheet = true
                },
                onOpenAdhkar: {
                    QuranHaptics.selection()
                    store.openAdhkar()
                },
                onOpenRamadan: {
                    QuranHaptics.selection()
                    store.showRamadanSheet = true
                }
            )

            Spacer(minLength: 4)

            QuranHeaderOrb(
                glyph: .compassJump,
                size: isPrayerSlimPill ? 36 : 42,
                iconSize: isPrayerSlimPill ? 14.5 : 16,
                accessibilityTitle: L.sheetJump(lang)
            ) {
                QuranHaptics.selection()
                store.showQuickJumpSheet = true
            }
            .animation(QuranLiquidSpring.islandMorph, value: isPrayerSlimPill)
        }
    }

    // MARK: - Editorial Last Read Hero Card (Exact Verse Memory, Recent Spots Switcher, Play & Resume)

    private var lastReadHeroCard: some View {
        let t = theme.tokens
        let lang = store.language
        let last = store.lastRead
        let surah = repository.surah(last?.surahNumber ?? 1)
        let targetAyahNum = last?.ayahNumber ?? 1
        let targetAyahObj = repository.ayah(surah: surah?.number ?? 1, ayah: targetAyahNum)
        let targetPage = last?.page ?? 1
        let targetJuz = last?.juz ?? 1
        let totalAyahs = max(1, surah?.ayahCount ?? 7)
        let surahProgress = last == nil ? 0.0 : min(1.0, Double(targetAyahNum) / Double(totalAyahs))
        let isPlayingThisSpot = (audio.isPlaying && audio.currentSurahNumber == (surah?.number ?? 1))

        return VStack(alignment: .leading, spacing: 13) {
            // Eyebrow Row: Status + Relative Time on Left, Page/Juz + Optional Recent Spots Menu on Right
            HStack(alignment: .center, spacing: 6) {
                Circle()
                    .fill(last == nil ? t.accent : t.softGold)
                    .frame(width: 6, height: 6)

                Text(last == nil ? L.beginReadingTitle(lang) : L.lastRead(lang))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)

                if let last {
                    Text("· \(store.relativeTimeShort(from: last.updatedAt))")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.75))
                }

                Spacer(minLength: 4)

                if last != nil {
                    Text("Juz \(targetJuz) · \(L.pageShort(lang)) \(targetPage)")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk.opacity(0.85))
                } else {
                    Text(store.hijriDateString())
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.82))
                        .lineLimit(1)
                }

                if store.recentPositions.count > 1 {
                    Menu {
                        ForEach(store.recentPositions.prefix(6)) { pos in
                            let recentSurah = repository.surah(pos.surahNumber)
                            Button {
                                QuranHaptics.selection()
                                store.openSurah(pos.surahNumber, ayah: pos.ayahNumber, page: pos.page)
                            } label: {
                                Text("\(recentSurah?.name ?? "Surah \(pos.surahNumber)") · \(L.verse(lang)) \(pos.ayahNumber)")
                            }
                        }
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                            .frame(width: 24, height: 24)
                            .background(t.insetSurface, in: Circle())
                    }
                    .accessibilityLabel(L.recentSpotsLabel(lang))
                }
            }

            // Main Tappable Surah + Exact Verse Area
            Button {
                QuranHaptics.soft()
                store.openLastRead()
            } label: {
                VStack(alignment: .leading, spacing: 11) {
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(surah?.name ?? "Al-Fatihah")
                                    .font(.system(size: 23, weight: .bold))
                                    .tracking(-0.45)
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)

                                if last != nil {
                                    Text("\(L.verse(lang)) \(targetAyahNum)")
                                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.accent)
                                        .padding(.horizontal, 8.5)
                                        .frame(height: 21)
                                        .background(t.accent.opacity(0.12), in: Capsule())
                                }
                            }

                            if last != nil, let snippet = targetAyahObj?.translation(for: lang), !snippet.isEmpty {
                                Text(snippet)
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                            } else {
                                Text("\(surah?.meaning(for: lang) ?? "The Opening") · \(totalAyahs) \(L.verses(lang))")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                            }
                        }

                        Spacer(minLength: 8)

                        Text(surah?.arabicName ?? "الفاتحة")
                            .font(store.arabicFontChoice.swiftUIFont(size: 35))
                            .foregroundStyle(t.primaryInk)
                            .environment(\.layoutDirection, .rightToLeft)
                    }

                    Divider().overlay(t.hairline)

                    // Bottom Bar: Surah Verse Progress + Play From Spot + Resume Pill
                    HStack(alignment: .center, spacing: 10) {
                        VStack(alignment: .leading, spacing: 5) {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(t.insetSurface)
                                    Capsule()
                                        .fill(t.accent)
                                        .frame(width: max(surahProgress > 0 ? 8 : 0, geo.size.width * surahProgress))
                                }
                            }
                            .frame(height: 3.5)

                            Text(
                                last == nil
                                    ? (lang == .english ? "Tap to start from Surah Al-Fatihah" : "Ketuk untuk mulai dari Al-Fatihah")
                                    : "\(targetAyahNum) / \(totalAyahs) \(L.verses(lang)) · \(store.hijriDateString())"
                            )
                            .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk.opacity(0.82))
                            .lineLimit(1)
                        }

                        Button {
                            QuranHaptics.soft()
                            let sNum = surah?.number ?? 1
                            if isPlayingThisSpot {
                                audio.pause()
                            } else {
                                audio.play(surah: sNum, ayah: targetAyahNum)
                            }
                        } label: {
                            QuranRoundedIcon(
                                glyph: isPlayingThisSpot ? .pauseBars : .playTriangle,
                                size: 12,
                                weight: .semibold
                            )
                            .foregroundStyle(isPlayingThisSpot ? t.accent : t.primaryInk)
                            .frame(width: 34, height: 34)
                            .background(isPlayingThisSpot ? t.accent.opacity(0.14) : t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)

                        HStack(spacing: 5) {
                            Text(last == nil ? L.openLabel(lang) : L.continueLabel(lang))
                                .font(.system(size: 12.5, weight: .semibold))
                            QuranRoundedIcon(glyph: .chevronRight, size: 10, strokeWidth: 2.1)
                        }
                        .foregroundStyle(t.primaryButtonLabel)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .background(t.primaryButtonFill, in: Capsule(style: .continuous))
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(17)
        .quranEditorialSurface(cornerRadius: 22)
    }

    // MARK: - Minimalist 3-Tile Muslim Daily Strip (Adhkar & Tasbih · Qibla Compass · Khatam Pace)

    private var muslimDailyQuickRow: some View {
        let t = theme.tokens
        let lang = store.language
        let snap = QuranPrayerCalculator.snapshot(presetID: store.prayerCityPresetID, deviceTimeZone: currentTimeZone)
        let recAdhkar = AdhkarCategory.recommendedForCurrentHour()
        let todayPages = store.readPagesToday.count
        let dailyGoal = max(1, store.dailyPageGoal)
        let goalFrac = min(1.0, Double(todayPages) / Double(dailyGoal))

        return HStack(spacing: 9) {
            // 1. Adhkar & Tasbih
            Button {
                QuranHaptics.selection()
                store.openAdhkar(category: recAdhkar)
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "circle.dotted")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk.opacity(0.5))
                    }
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(L.adhkarTitle(lang))
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                        Text(recAdhkar.title(for: lang))
                            .font(.system(size: 11))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .quranEditorialSurface(cornerRadius: 16)
            }
            .quranElasticCardPress()

            // 2. Qibla Compass
            Button {
                QuranHaptics.selection()
                store.showQiblaSheet = true
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "location.north.line")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk.opacity(0.5))
                    }
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(L.qiblaTitle(lang))
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                        Text("\(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)")
                            .font(.system(size: 11).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .quranEditorialSurface(cornerRadius: 16)
            }
            .quranElasticCardPress()

            // 3. Khatam Planner
            Button {
                QuranHaptics.selection()
                store.showKhatamSheet = true
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        ZStack {
                            Circle()
                                .stroke(t.insetSurface, lineWidth: 2.0)
                            Circle()
                                .trim(from: 0, to: max(0.08, goalFrac))
                                .stroke(todayPages >= dailyGoal ? t.softGold : t.accent, style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        .frame(width: 14, height: 14)

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk.opacity(0.5))
                    }
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(L.khatam(lang))
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                        Text("\(todayPages)/\(dailyGoal) \(L.pagesUnit(lang))")
                            .font(.system(size: 11).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                            .quranNumericRoll()
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .quranEditorialSurface(cornerRadius: 16)
            }
            .quranElasticCardPress()
        }
    }

    // MARK: - Dedicated Ramadan Companion Home Card (Auto in Hijri Ramadan or Pinned)

    private var ramadanHomeCard: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let snap = QuranPrayerCalculator.snapshot(presetID: store.prayerCityPresetID, deviceTimeZone: currentTimeZone)
        let dayProg = snap.fastingDayProgress()

        return Button {
            QuranHaptics.selection()
            store.showRamadanSheet = true
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "moon.stars")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(t.softGold)
                    Text(
                        store.isHijriRamadan()
                            ? "\(L.ramadanTitle(lang)) \(store.hijriDayNumber())"
                            : (isEN ? "Ramadan Companion" : "Pendamping Ramadhan")
                    )
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                    Spacer()

                    Text("Imsak \(snap.formattedTime(snap.imsakTime)) · Maghrib \(snap.formattedTime(snap.maghribTime))")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                }

                if let dayProg {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(LinearGradient(colors: [t.accent, t.softGold], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(8, geo.size.width * dayProg))
                        }
                    }
                    .frame(height: 3.5)
                }

                HStack {
                    Text(isEN ? "Fasted \(store.ramadanFastedDays.count)/30 · Khatam \(store.ramadanCompletedJuz.count)/30 Juz" : "Puasa \(store.ramadanFastedDays.count)/30 · Khatam \(store.ramadanCompletedJuz.count)/30 Juz")
                        .font(.system(size: 11.5).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                    Spacer()
                    Text(L.openLabel(lang))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                }
            }
            .padding(14)
            .quranEditorialSurface(cornerRadius: 18)
        }
        .quranElasticCardPress()
    }

    // MARK: - Quiet Single-Line Contextual Sunnah & Ramadan Access Strip

    private var contextualSunnahPill: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let now = Date()
        let cal = Calendar.current
        let weekday = cal.component(.weekday, from: now) // 6 == Friday
        let hour = cal.component(.hour, from: now)

        let suggestion: (icon: String, title: String, action: () -> Void) = {
            if weekday == 6 && hour < 16 {
                return (
                    "book",
                    isEN ? "Jumu'ah Sunnah · Surah Al-Kahf" : "Sunnah Jumat · Baca Surah Al-Kahf",
                    { store.openSurah(18, ayah: 1) }
                )
            } else if hour >= 20 || hour < 3 {
                return (
                    "moon",
                    isEN ? "Night Sunnah · Surah Al-Mulk" : "Sunnah Malam · Baca Surah Al-Mulk",
                    { store.openSurah(67, ayah: 1) }
                )
            } else if hour >= 4 && hour < 10 {
                return (
                    "sunrise",
                    isEN ? "Morning Adhkar · Hisnul Muslim" : "Dzikir Pagi · Hisnul Muslim",
                    { store.openAdhkar(category: .morning) }
                )
            } else if hour >= 15 && hour < 18 {
                return (
                    "sunset",
                    isEN ? "Evening Adhkar · Hisnul Muslim" : "Dzikir Petang · Hisnul Muslim",
                    { store.openAdhkar(category: .evening) }
                )
            } else {
                return (
                    "book.closed",
                    isEN ? "Qur'anic Du'a · Rabbana Collection" : "Doa Qur'ani · Kumpulan Doa Rabbana",
                    { store.openAdhkar(category: .quranicDua) }
                )
            }
        }()

        return HStack(spacing: 8) {
            Button {
                QuranHaptics.light()
                suggestion.action()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: suggestion.icon)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.accent)
                    Text(suggestion.title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk.opacity(0.55))
                }
                .padding(.horizontal, 13)
                .frame(height: 38)
                .quranEditorialSurface(cornerRadius: 14)
            }
            .buttonStyle(.plain)

            if !store.isRamadanActiveOnHome {
                Button {
                    QuranHaptics.selection()
                    store.showRamadanSheet = true
                } label: {
                    HStack(spacing: 5.5) {
                        Image(systemName: "moon.stars")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.softGold)
                        Text(L.ramadanTitle(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .quranEditorialSurface(cornerRadius: 14)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Editorial Daily Verse Card (Verbatim Bundled Rasm Uthmani + 1-Tap Tafsir / Quote / Open)

    @ViewBuilder
    private var dailyVerseCard: some View {
        let ref = QuranDailyMuslimLibrary.verseOfTheDay()
        if let s = repository.surah(ref.surah),
           let a = repository.ayah(surah: ref.surah, ayah: ref.ayah) {
            let t = theme.tokens
            let lang = store.language

            VStack(alignment: .leading, spacing: 11) {
                HStack(alignment: .center) {
                    Text(L.dailyVerseTitle(lang))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                    Text("· \(s.name) \(s.number):\(a.number)")
                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)

                    Spacer()

                    HStack(spacing: 6) {
                        Button {
                            QuranHaptics.selection()
                            dailyTafsirTarget = TafsirSheetTarget(surah: s, initialAyahNumber: a.number)
                        } label: {
                            Image(systemName: "text.book.closed")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                                .frame(width: 27, height: 27)
                                .background(t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L.tafsirTitle(lang))

                        Button {
                            QuranHaptics.selection()
                            store.startNoteWithQuote(surah: s, ayah: a)
                        } label: {
                            Image(systemName: "pencil.line")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                                .frame(width: 27, height: 27)
                                .background(t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L.quoteVerseLabel(lang))
                    }
                }

                Button {
                    QuranHaptics.light()
                    store.openSurah(s.number, ayah: a.number, page: a.page)
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        QuranArabicText(
                            text: a.arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: 22),
                            color: t.primaryInk,
                            lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8),
                            lineLimit: 3
                        )

                        Text(a.translation(for: lang))
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(3.2)
                            .lineLimit(3)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(15)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: - Surah / Juz / Page Browser

    private var browseSegmentedBar: some View {
        let t = theme.tokens
        let lang = store.language
        return QuranSegmentedPillTrack {
            ForEach(BrowseMode.allCases) { mode in
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) { browseMode = mode }
                } label: {
                    Text(mode.title(for: lang))
                        .font(.system(size: 13, weight: browseMode == mode ? .semibold : .medium))
                        .foregroundStyle(browseMode == mode ? t.primaryInk : t.secondaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .modifier(ActiveGlassPillModifier(isActive: browseMode == mode, id: "browseSeg", namespace: browseNamespace))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var surahFilterStrip: some View {
        let t = theme.tokens
        let lang = store.language
        let allSurahs = repository.surahs
        let totalCount = allSurahs.count
        let makkiCount = allSurahs.reduce(0) { $0 + ($1.isMakkiyah ? 1 : 0) }
        let madaniCount = totalCount - makkiCount
        let sajdahCount = allSurahs.reduce(0) { $0 + ($1.hasSajda ? 1 : 0) }

        return QuranScrollablePillTrack(bleedLeading: 18, bleedTrailing: 18) {
            HStack(spacing: 8) {
                ForEach(SurahFilter.allCases) { f in
                    let isSelected = surahFilter == f
                    let count: Int = {
                        switch f {
                        case .all: return totalCount
                        case .makkiyah: return makkiCount
                        case .madaniyah: return madaniCount
                        case .sajdah: return sajdahCount
                        }
                    }()

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) { surahFilter = f }
                    } label: {
                        HStack(spacing: 5) {
                            Text(f.title(for: lang))
                                .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                            Text("\(count)")
                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                .opacity(isSelected ? 0.72 : 0.55)
                        }
                        .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk)
                        .padding(.horizontal, 13.5)
                        .frame(height: 33)
                        .modifier(
                            ActiveGlassPillModifier(
                                isActive: isSelected,
                                id: "surahFilterPill",
                                namespace: filterNamespace,
                                showInactiveChipFill: true
                            )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var surahListSection: some View {
        let lang = store.language
        let arabicFont = store.arabicFontChoice.swiftUIFont(size: 22)
        let activeSurah = audio.isPlaying ? audio.currentSurahNumber : nil
        let lastReadSurah = store.lastRead?.surahNumber

        return LazyVStack(spacing: 9) {
            ForEach(displayedSurahs) { surah in
                let isPlaying = (activeSurah == surah.number)
                let isLastRead = (lastReadSurah == surah.number)

                Button {
                    QuranHaptics.light()
                    store.openSurah(surah.number)
                } label: {
                    SurahRowCard(
                        surah: surah,
                        language: lang,
                        arabicFont: arabicFont,
                        isPlaying: isPlaying,
                        isLastRead: isLastRead
                    )
                }
                .quranElasticCardPress()
                .contextMenu {
                    Button {
                        store.openSurah(surah.number, mode: .ayahList)
                    } label: {
                        Label(ReaderDisplayMode.ayahList.title(for: lang), systemImage: "text.alignright")
                    }
                    Button {
                        store.openSurah(surah.number, page: surah.startPage, mode: .mushafPage)
                    } label: {
                        Label("\(ReaderDisplayMode.mushafPage.title(for: lang)) (\(L.pageShort(lang)) \(surah.startPage))", systemImage: "book.pages")
                    }
                    Button {
                        audio.play(surah: surah.number, ayah: 1)
                    } label: {
                        Label(L.playRecitation(lang), systemImage: "play.fill")
                    }
                }
            }
        }
        .animation(QuranLiquidSpring.morph, value: surahFilter)
    }

    private var juzListSection: some View {
        let t = theme.tokens
        let lang = store.language
        return LazyVStack(spacing: 9) {
            ForEach(repository.juzSummaries) { info in
                Button {
                    QuranHaptics.light()
                    store.openSurah(info.startSurahNumber, ayah: info.startAyahNumber, page: info.startPage)
                } label: {
                    HStack(spacing: 13) {
                        QuranRubElHizbBadge(number: info.juz, size: 38)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Juz \(info.juz)")
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                            Text("\(info.startSurahName) · \(L.verse(lang)) \(info.startAyahNumber) · \(L.pageShort(lang)) \(info.startPage)")
                                .font(.system(size: 11.5).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 8)

                        Text(info.startSurahArabic)
                            .font(store.arabicFontChoice.swiftUIFont(size: 21))
                            .foregroundStyle(t.accent)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .quranEditorialSurface(cornerRadius: 18)
                }
                .quranElasticCardPress()
            }
        }
    }

    private var pageListSection: some View {
        let t = theme.tokens
        return LazyVStack(spacing: 8) {
            ForEach(1...604, id: \.self) { pageNum in
                if let pData = repository.pageData(pageNum) {
                    let isRead = store.readPagesAllTime.contains(pageNum)
                    Button {
                        QuranHaptics.light()
                        if let first = pData.segments.first {
                            store.openSurah(first.surahNumber, ayah: first.ayahs.first?.number, page: pageNum, mode: .mushafPage)
                        }
                    } label: {
                        HStack(spacing: 13) {
                            Text("\(pageNum)")
                                .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(isRead ? t.accent : t.primaryInk)
                                .frame(width: 44, height: 36)
                                .background(isRead ? t.accent.opacity(0.12) : t.insetSurface, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                            VStack(alignment: .leading, spacing: 2.5) {
                                Text(pData.primarySurahName)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                Text("Juz \(pData.juz) · Hizb \(pData.hizb)")
                                    .font(.system(size: 11.5).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                            }

                            Spacer()

                            if isRead {
                                QuranRoundedIcon(glyph: .checkMark, size: 12, strokeWidth: 2.1)
                                    .foregroundStyle(t.accent)
                            }

                            Text(pData.primarySurahArabic)
                                .font(store.arabicFontChoice.swiftUIFont(size: 20))
                                .foregroundStyle(t.primaryInk)
                                .environment(\.layoutDirection, .rightToLeft)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .quranEditorialSurface(cornerRadius: 16)
                    }
                    .quranElasticCardPress()
                }
            }
        }
    }
}

private struct SurahRowCard: View {
    @Environment(\.quranTheme) private var theme
    let surah: Surah
    let language: AppLanguage
    let arabicFont: Font
    let isPlaying: Bool
    let isLastRead: Bool

    var body: some View {
        let t = theme.tokens
        let active = isPlaying || isLastRead

        HStack(spacing: 13) {
            Text("\(surah.number)")
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .foregroundStyle(isPlaying ? t.primaryButtonLabel : (isLastRead ? t.accent : t.secondaryInk))
                .frame(width: 38, height: 38)
                .background(
                    isPlaying ? t.accent : (isLastRead ? t.accent.opacity(0.12) : t.insetSurface),
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(surah.name)
                        .font(.system(size: 15, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)

                    if isPlaying {
                        AnimatedRecitationEqualizer(isPlaying: true, tint: t.accent)
                            .scaleEffect(0.72)
                    } else if isLastRead {
                        Circle()
                            .fill(t.softGold)
                            .frame(width: 5.5, height: 5.5)
                    }
                }

                Text(surah.shortMetaLine(for: language))
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(surah.arabicName)
                    .font(arabicFont)
                    .foregroundStyle(active ? t.accent : t.primaryInk)
                    .environment(\.layoutDirection, .rightToLeft)

                Text("\(L.pageShort(language)) \(surah.startPage)")
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.75))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .quranEditorialSurface(cornerRadius: 18)
    }
}

// MARK: - Smart Dynamic-Island Liquid Glass Prayer Pillbar (Single-Tree Matched-Geometry Morph, Never a Circle!)

private struct HomePrayerHeaderPill: View {
    @Environment(\.quranTheme) private var theme
    @Namespace private var islandMorphNS

    let presetID: String
    let timeZone: TimeZone
    let language: AppLanguage
    let isSlim: Bool
    let isRamadanActive: Bool
    let glassNamespace: Namespace.ID
    let onTap: () -> Void
    let onOpenQibla: () -> Void
    let onOpenAdhkar: () -> Void
    let onOpenRamadan: () -> Void

    var body: some View {
        let t = theme.tokens
        let isEN = (language == .english)

        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let now = context.date
            let snap = QuranPrayerCalculator.snapshot(
                now: now,
                presetID: presetID,
                deviceTimeZone: timeZone
            )
            let entered = snap.activeJustEnteredPrayer
            let isSoon = snap.isApproachingSoon
            let sunnahBadge = snap.activeSunnahWindow(at: now, language: language)
            let progress = max(0.07, min(1.0, snap.progress))
            let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)
            let ringTint: Color = (entered != nil) ? emerald : (isSoon ? t.softGold : t.accent)

            let primaryName: String = {
                if let entered {
                    return "\(isEN ? "Now" : "Masuk") · \(entered.kind.title(for: language))"
                }
                return snap.nextPrayer.kind.title(for: language)
            }()

            let activeIcon: String = entered?.kind.systemIcon ?? snap.nextPrayer.kind.systemIcon

            let badgeText: String = {
                if isRamadanActive, now >= snap.fajrTime && now <= snap.maghribTime {
                    return "Iftar \(snap.formattedTime(snap.maghribTime))"
                }
                if let sunnahBadge {
                    return sunnahBadge
                }
                return snap.timeZoneBadge
            }()

            glassContainer {
                Button(action: onTap) {
                    HStack(spacing: isSlim ? 8 : 10) {
                        // Single Persistent Solar Progress Ring (Scales fluidly 30pt <-> 21pt without unmounting!)
                        ZStack {
                            Circle()
                                .fill(ringTint.opacity(isSlim ? 0.0 : 0.10))
                            Circle()
                                .stroke(t.hairline.opacity(0.82), lineWidth: isSlim ? 1.65 : 2.0)
                            Circle()
                                .trim(from: 0, to: entered != nil ? 1.0 : progress)
                                .stroke(
                                    ringTint,
                                    style: StrokeStyle(lineWidth: isSlim ? 1.75 : 2.1, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))

                            Image(systemName: activeIcon)
                                .font(.system(size: isSlim ? 9.5 : 12.5, weight: .semibold))
                                .foregroundStyle(ringTint)
                                .contentTransition(.symbolEffect(.replace))
                        }
                        .frame(width: isSlim ? 21 : 30, height: isSlim ? 21 : 30)

                        // Matched-Geometry Dynamic-Island Content (Countdown glides seamlessly from Line 2 -> Line 1!)
                        if isSlim {
                            HStack(spacing: 6) {
                                Text(primaryName)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                                    .matchedGeometryEffect(id: "islandPrayerName", in: islandMorphNS)

                                Circle()
                                    .fill(ringTint)
                                    .frame(width: 3.5, height: 3.5)

                                if entered != nil {
                                    Text(snap.formattedTime(entered!.time))
                                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(emerald)
                                        .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)
                                } else {
                                    Text(snap.formattedCountdown)
                                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(isSoon ? t.softGold : t.accent)
                                        .contentTransition(.numericText(countsDown: true))
                                        .lineLimit(1)
                                        .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)
                                }
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5.5) {
                                    Text(primaryName)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)
                                        .lineLimit(1)
                                        .matchedGeometryEffect(id: "islandPrayerName", in: islandMorphNS)

                                    if entered == nil {
                                        Text(snap.formattedTime(snap.nextPrayer.time))
                                            .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(t.accent)
                                            .lineLimit(1)
                                    }

                                    Text(badgeText)
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(sunnahBadge != nil ? t.accent : t.secondaryInk)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 1.5)
                                        .background(sunnahBadge != nil ? t.accent.opacity(0.12) : t.subtleFill, in: Capsule())
                                        .lineLimit(1)
                                }

                                HStack(spacing: 4.5) {
                                    Circle()
                                        .fill(ringTint)
                                        .frame(width: 4.5, height: 4.5)

                                    if let entered {
                                        Text("\(snap.formattedTime(entered.time)) · \(snap.preset.cityName)")
                                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(emerald)
                                            .lineLimit(1)
                                            .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)
                                    } else {
                                        Text("−\(snap.formattedCountdown)")
                                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(isSoon ? t.softGold : t.secondaryInk)
                                            .contentTransition(.numericText(countsDown: true))
                                            .matchedGeometryEffect(id: "islandTimer", in: islandMorphNS)

                                        Text("· \(snap.preset.cityName)")
                                            .font(.system(size: 10.5, weight: .regular))
                                            .foregroundStyle(t.secondaryInk.opacity(0.78))
                                            .lineLimit(1)
                                    }
                                }
                            }

                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(t.secondaryInk.opacity(0.55))
                                .padding(.leading, 1)
                        }
                    }
                    .padding(.leading, isSlim ? 8 : 9)
                    .padding(.trailing, isSlim ? 12 : 13)
                    .frame(height: isSlim ? 36 : 46)
                    .contentShape(Capsule(style: .continuous))
                    .modifier(NativePrayerCapsuleGlassModifier(glassNamespace: glassNamespace))
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button(action: onTap) {
                        Label(L.prayerTimesTitle(language), systemImage: "clock")
                    }
                    Button(action: onOpenQibla) {
                        Label("\(L.qiblaTitle(language)) · \(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)", systemImage: "location.north.line")
                    }
                    Button(action: onOpenAdhkar) {
                        Label(isEN ? "Adhkar & Tasbih" : "Dzikir & Tasbih", systemImage: "circle.dotted")
                    }
                    Button(action: onOpenRamadan) {
                        Label(isEN ? "Ramadan Companion" : "Pendamping Ramadhan", systemImage: "moon.stars")
                    }
                }
                .accessibilityLabel("\(primaryName) \(snap.formattedTime(snap.nextPrayer.time)), \(snap.formattedCountdown) \(L.prayerLeft(language))")
            }
        }
    }

    @ViewBuilder
    private func glassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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
}

private struct NativePrayerCapsuleGlassModifier: ViewModifier {
    let glassNamespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID("home-prayer-capsule", in: glassNamespace)
        } else {
            content.quranGlassCapsule(interactive: true)
        }
        #else
        content.quranGlassCapsule(interactive: true)
        #endif
    }
}
