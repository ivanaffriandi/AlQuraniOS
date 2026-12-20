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
    @State private var activeWidgetID: HomeSmartWidgetKind? = nil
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
        let inRamadan = store.isHijriRamadan()

        NavigationStack(path: $store.navigationPath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        // Festive Subtle Animated Ramadan Banner (ONLY visible during Hijri Month 9 Ramadan!)
                        if inRamadan {
                            ramadanAtmosphericStrip
                        }

                        // 1. Clean Editorial Last Read Card
                        lastReadHeroCard

                        // 2. Single Compact Customizable iOS Smart Widget Stack (Replaces cluttered multiple cards!)
                        homeSmartWidgetStackSection

                        // 3. Surah / Juz / Page Browser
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

                // Sticky Floating Liquid Glass Header: Dynamic-Island Prayer Pill + Calendar + Quick Jump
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
            .onAppear {
                if activeWidgetID == nil {
                    activeWidgetID = store.activeHomeWidgets.first
                }
                if let lr = store.lastRead, let s = repository.surah(lr.surahNumber) {
                    store.syncWidgetSharedDefaults(surahName: s.name, surahArabic: s.arabicName)
                } else {
                    store.syncWidgetSharedDefaults()
                }
            }
            .onChange(of: store.lastRead) { _, nextLR in
                if let nextLR, let s = repository.surah(nextLR.surahNumber) {
                    store.syncWidgetSharedDefaults(surahName: s.name, surahArabic: s.arabicName)
                }
            }
        }
    }

    private var headerBar: some View {
        let t = theme.tokens
        let lang = store.language
        let orbSize: CGFloat = isPrayerSlimPill ? 36 : 42
        let iconSz: CGFloat = isPrayerSlimPill ? 14 : 15.5

        return HStack(alignment: .center, spacing: 8) {
            HomePrayerHeaderPill(
                presetID: store.prayerCityPresetID,
                timeZone: currentTimeZone,
                language: lang,
                isSlim: isPrayerSlimPill,
                isRamadanActive: store.isHijriRamadan(),
                glassNamespace: prayerPillNamespace
            ) {
                QuranHaptics.selection()
                store.showPrayerSheet = true
            }

            Spacer(minLength: 2)

            // Hijri–Gregorian Calendar Orb
            Button {
                QuranHaptics.selection()
                store.showCalendarSheet = true
            } label: {
                Image(systemName: "calendar")
                    .font(.system(size: iconSz, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                    .frame(width: orbSize, height: orbSize)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(lang == .english ? "Calendar" : "Kalender")

            QuranHeaderOrb(
                glyph: .compassJump,
                size: orbSize,
                iconSize: iconSz,
                accessibilityTitle: L.sheetJump(lang)
            ) {
                QuranHaptics.selection()
                store.showQuickJumpSheet = true
            }
        }
        .animation(QuranLiquidSpring.islandMorph, value: isPrayerSlimPill)
    }

    // MARK: - Subtle Festive Animated Ramadan Banner (Only During Hijri Month 9!)

    private var ramadanAtmosphericStrip: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let gold = Color(red: 0.90, green: 0.74, blue: 0.38)

        return Button {
            QuranHaptics.selection()
            store.showFastingSheet = true
        } label: {
            ZStack {
                TimelineView(.animation) { timeline in
                    let phase = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, size in
                        for i in 0..<10 {
                            let seed = Double(i) * 1.9
                            let x = size.width * (0.08 + 0.84 * abs(sin(seed * 1.7))) + CGFloat(sin(phase * 0.8 + seed) * 6)
                            let y = size.height * (0.2 + 0.6 * abs(cos(seed * 2.3)))
                            let alpha = 0.18 + 0.35 * (0.5 + 0.5 * sin(phase * 1.8 + seed))
                            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2.5, height: 2.5)), with: .color(gold.opacity(alpha)))
                        }
                    }
                }
                .allowsHitTesting(false)

                HStack(spacing: 10) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(gold)

                    Text("رمضان")
                        .font(ArabicFontChoice.amiriQuran.swiftUIFont(size: 19))
                        .foregroundStyle(t.primaryInk)

                    Text("·")
                        .foregroundStyle(t.secondaryInk.opacity(0.5))

                    Text(isEN ? "Ramadan Day \(store.hijriDayNumber())" : "Ramadhan Hari ke-\(store.hijriDayNumber())")
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)

                    Spacer()

                    Text(isEN ? "30-Juz & Imsak" : "30 Juz & Imsak")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(t.accent)
                }
                .padding(.horizontal, 14)
                .frame(height: 40)
            }
            .quranEditorialSurface(cornerRadius: 15)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Editorial Last Read Hero Card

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

        return VStack(alignment: .leading, spacing: 12) {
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

            VStack(alignment: .leading, spacing: 11) {
                Button {
                    QuranHaptics.soft()
                    store.openLastRead()
                } label: {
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
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)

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
                                ? (lang == .english ? "Start from Surah Al-Fatihah" : "Mulai dari Surah Al-Fatihah")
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

                    Button {
                        QuranHaptics.soft()
                        store.openLastRead()
                    } label: {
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
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(17)
        .quranEditorialSurface(cornerRadius: 22)
    }

    // MARK: - Single Compact Customizable iOS Smart Widget Stack (Swipeable, Calm & Uncluttered!)

    @ViewBuilder
    private var homeSmartWidgetStackSection: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let activeWidgets = store.activeHomeWidgets
        let currentSelected = activeWidgetID ?? activeWidgets.first

        if activeWidgets.isEmpty {
            HStack {
                Text(isEN ? "Daily widget stack hidden" : "Tumpukan widget disembunyikan")
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
                Spacer()
                Button {
                    QuranHaptics.selection()
                    store.showStackCustomizerSheet = true
                } label: {
                    Text(isEN ? "Customize" : "Atur Widget")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)
        } else {
            VStack(spacing: 7) {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 12) {
                        ForEach(activeWidgets) { kind in
                            smartStackCard(for: kind, tokens: t, lang: lang, isEN: isEN)
                                .containerRelativeFrame(.horizontal)
                                .id(kind)
                                .scrollTransition(.interactive, axis: .horizontal) { view, phase in
                                    view
                                        .scaleEffect(phase.isIdentity ? 1.0 : 0.96)
                                        .opacity(phase.isIdentity ? 1.0 : 0.78)
                                }
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $activeWidgetID)
                .contentMargins(.horizontal, 0, for: .scrollContent)
                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 20, style: .continuous))
                .contextMenu {
                    Button {
                        store.showStackCustomizerSheet = true
                    } label: {
                        Label(isEN ? "Customize Stack" : "Atur Widget", systemImage: "slider.horizontal.3")
                    }
                    Button {
                        store.showWidgetGuideSheet = true
                    } label: {
                        Label(isEN ? "iPhone Widgets" : "Widget iPhone", systemImage: "apps.iphone")
                    }
                }

                // Minimal Smart Stack Page Indicator Dots + Quick Customize Icon
                HStack(spacing: 6) {
                    ForEach(activeWidgets) { kind in
                        let selected = (currentSelected == kind)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                activeWidgetID = kind
                            }
                        } label: {
                            Capsule()
                                .fill(selected ? t.accent : t.strongHairline)
                                .frame(width: selected ? 14 : 5, height: 5)
                                .animation(QuranLiquidSpring.morph, value: selected)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    Button {
                        QuranHaptics.selection()
                        store.showStackCustomizerSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "square.stack.3d.up")
                                .font(.system(size: 10, weight: .semibold))
                            Text(isEN ? "Widgets" : "Widget")
                                .font(.system(size: 10.5, weight: .medium))
                        }
                        .foregroundStyle(t.secondaryInk.opacity(0.8))
                        .padding(.horizontal, 8)
                        .frame(height: 22)
                        .background(t.insetSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 4)
            }
        }
    }

    @ViewBuilder
    private func smartStackCard(
        for kind: HomeSmartWidgetKind,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isEN: Bool
    ) -> some View {
        switch kind {
        case .dailyVerse:
            dailyVerseStackCard(tokens: t, lang: lang)
        case .adhkar:
            adhkarStackCard(tokens: t, lang: lang, isEN: isEN)
        case .fasting:
            fastingStackCard(tokens: t, lang: lang, isEN: isEN)
        case .qibla:
            qiblaStackCard(tokens: t, lang: lang, isEN: isEN)
        case .khatam:
            khatamStackCard(tokens: t, lang: lang, isEN: isEN)
        }
    }

    private func dailyVerseStackCard(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let ref = QuranDailyMuslimLibrary.verseOfTheDay()
        let s = repository.surah(ref.surah)
        let a = repository.ayah(surah: ref.surah, ayah: ref.ayah)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                HStack(spacing: 5) {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(t.accent)
                    Text(L.dailyVerseTitle(lang))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                    if let s, let a {
                        Text("· \(s.name) \(s.number):\(a.number)")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .lineLimit(1)
                    }
                }

                Spacer()

                if let s, let a {
                    HStack(spacing: 6) {
                        Button {
                            QuranHaptics.selection()
                            dailyTafsirTarget = TafsirSheetTarget(surah: s, initialAyahNumber: a.number)
                        } label: {
                            Image(systemName: "text.book.closed")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                                .frame(width: 26, height: 26)
                                .background(t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            QuranHaptics.selection()
                            store.startNoteWithQuote(surah: s, ayah: a)
                        } label: {
                            Image(systemName: "pencil.line")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                                .frame(width: 26, height: 26)
                                .background(t.insetSurface, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if let s, let a {
                Button {
                    QuranHaptics.light()
                    store.openSurah(s.number, ayah: a.number, page: a.page)
                } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        QuranArabicText(
                            text: a.arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: 20),
                            color: t.primaryInk,
                            lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 6),
                            lineLimit: 2
                        )
                        Text(a.translation(for: lang))
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(2)
                            .lineSpacing(2.4)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: 126)
        .quranEditorialSurface(cornerRadius: 20)
    }

    private func adhkarStackCard(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let rec = AdhkarCategory.recommendedForCurrentHour()
        let items = QuranDailyMuslimLibrary.entries(for: rec)
        let completed = items.filter { (store.adhkarCountsToday[$0.id] ?? 0) >= $0.targetCount }.count
        let weekday = Calendar.current.component(.weekday, from: Date())
        let hour = Calendar.current.component(.hour, from: Date())
        let sunnahSurahTip: (num: Int, label: String)? = {
            if weekday == 6 && hour < 17 {
                return (18, isEN ? "Al-Kahf" : "Al-Kahf")
            } else if hour >= 20 || hour < 3 {
                return (67, "Al-Mulk")
            }
            return nil
        }()

        return VStack(alignment: .leading, spacing: 10) {
            Button {
                QuranHaptics.selection()
                store.openAdhkar(category: rec)
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "circle.dotted")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Text(isEN ? "Adhkar & Tasbih" : "Dzikir & Tasbih")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        Text("\(completed)/\(items.count)")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(isEN ? "\(rec.title(for: lang)) Adhkar" : "Dzikir \(rec.title(for: lang))")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(t.primaryInk)
                        Text(isEN ? "Hisnul Muslim · Qur'anic Rabbana Du'as · Tasbih (\(store.tasbihCount))" : "Hisnul Muslim · Doa Rabbana Qur'an · Tasbih (\(store.tasbihCount))")
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 8) {
                Button {
                    QuranHaptics.selection()
                    store.openAdhkar(category: rec)
                } label: {
                    Text(isEN ? "Open Adhkar" : "Buka Dzikir")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                }
                .buttonStyle(.plain)

                Spacer()

                if let tip = sunnahSurahTip {
                    Button {
                        QuranHaptics.light()
                        store.openSurah(tip.num, ayah: 1)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "book")
                                .font(.system(size: 10, weight: .semibold))
                            Text(tip.label)
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 9)
                        .frame(height: 24)
                        .background(t.insetSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: 126)
        .quranEditorialSurface(cornerRadius: 20)
    }

    private func fastingStackCard(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let now = Date()
        let inRamadan = store.isHijriRamadan(date: now)
        let snap = QuranPrayerCalculator.snapshot(now: now, presetID: store.prayerCityPresetID, deviceTimeZone: currentTimeZone)
        let ctx = store.islamicDayContext(for: now)
        let fastedToday = store.isDateFasted(now)

        return VStack(alignment: .leading, spacing: 10) {
            Button {
                QuranHaptics.selection()
                store.showFastingSheet = true
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "moon.stars")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.softGold)
                            Text(inRamadan ? L.ramadanTitle(lang) : (isEN ? "Fasting" : "Puasa"))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        Text("Imsak \(snap.formattedTime(snap.imsakTime)) · Maghrib \(snap.formattedTime(snap.maghribTime))")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(
                            inRamadan
                                ? (isEN ? "Ramadan Day \(store.hijriDayNumber(date: now))" : "Puasa Ramadhan Hari ke-\(store.hijriDayNumber(date: now))")
                                : (ctx?.label ?? (isEN ? "Sunnah & Qadha Fasting" : "Puasa Sunnah & Qadha"))
                        )
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)

                        Text(
                            inRamadan
                                ? (isEN ? "Fasted \(store.ramadanFastedDays.count)/30 · Khatam \(store.ramadanCompletedJuz.count)/30 Juz" : "Puasa \(store.ramadanFastedDays.count)/30 · Khatam \(store.ramadanCompletedJuz.count)/30 Juz")
                                : (isEN ? "Monday–Thursday · Ayyamul Bidh · Qadha Log" : "Senin–Kamis · Ayyamul Bidh · Catatan Qadha")
                        )
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack {
                Button {
                    QuranHaptics.selection()
                    store.showFastingSheet = true
                } label: {
                    Text(
                        fastedToday
                            ? (isEN ? "Fasting logged today" : "Tercatat puasa hari ini")
                            : (isEN ? "Open Fasting Schedule" : "Buka Jadwal & Catatan Puasa")
                    )
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(t.accent)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    QuranHaptics.selection()
                    store.showCalendarSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.system(size: 10, weight: .semibold))
                        Text(isEN ? "Calendar" : "Kalender")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(t.primaryInk)
                    .padding(.horizontal, 9)
                    .frame(height: 24)
                    .background(t.insetSurface, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: 126)
        .quranEditorialSurface(cornerRadius: 20)
    }

    private func qiblaStackCard(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let snap = QuranPrayerCalculator.snapshot(presetID: store.prayerCityPresetID, deviceTimeZone: currentTimeZone)

        return Button {
            QuranHaptics.selection()
            store.showQiblaSheet = true
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "location.north.line")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.accent)
                        Text(isEN ? "Qibla & Sunnah Times" : "Kiblat & Waktu Sunnah")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    Text("\(snap.preset.cityName)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                }

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)")
                        .font(.system(size: 20, weight: .bold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                    Text("· \(snap.distanceToMakkahKm.formatted()) km")
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                }

                HStack(spacing: 12) {
                    Text("Tahajjud \(snap.formattedTime(snap.lastThirdNightTime))")
                    Text("·")
                    Text("Dhuha \(snap.formattedTime(snap.dhuhaTime))")
                    Spacer()
                    Text(isEN ? "Compass" : "Kompas")
                        .fontWeight(.semibold)
                        .foregroundStyle(t.accent)
                }
                .font(.system(size: 11.5).monospacedDigit())
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 126)
            .quranEditorialSurface(cornerRadius: 20)
        }
        .buttonStyle(.plain)
    }

    private func khatamStackCard(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let todayDone = store.readPagesToday.count
        let goal = max(1, store.dailyPageGoal)
        let frac = min(1.0, Double(todayDone) / Double(goal))

        return Button {
            QuranHaptics.selection()
            store.showKhatamSheet = true
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "chart.pie")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.accent)
                        Text(isEN ? "Khatam Planner" : "Rencana Khatam")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    Text("\(store.readPagesAllTime.count)/604 \(L.pagesUnit(lang)) · \(store.khatamPercentText)")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                }

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(todayDone) / \(goal) \(L.pagesFull(lang))")
                        .font(.system(size: 19, weight: .bold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                    Text(L.today(lang).lowercased())
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                }

                VStack(spacing: 6) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(todayDone >= goal ? t.softGold : t.accent)
                                .frame(width: max(todayDone > 0 ? 8 : 0, geo.size.width * frac))
                        }
                    }
                    .frame(height: 4)

                    HStack {
                        Text(store.streakDays > 0 ? "\(store.streakDays)\(L.daysUnit(lang)) \(L.streak(lang).lowercased())" : (isEN ? "Tap to adjust daily target" : "Ketuk untuk atur target harian"))
                            .font(.system(size: 11))
                            .foregroundStyle(t.secondaryInk)
                        Spacer()
                        Text(isEN ? "Plan" : "Atur")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 126)
            .quranEditorialSurface(cornerRadius: 20)
        }
        .buttonStyle(.plain)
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
                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 18, style: .continuous))
                .contextMenu {
                    Button {
                        store.openSurah(surah.number, mode: .ayahList)
                    } label: {
                        Label(ReaderDisplayMode.ayahList.title(for: lang), systemImage: "text.alignright")
                    }
                    Button {
                        store.openSurah(surah.number, page: surah.startPage, mode: .mushafPage)
                    } label: {
                        Label("\(ReaderDisplayMode.mushafPage.title(for: lang))", systemImage: "book.pages")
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

// MARK: - Smart Dynamic-Island Liquid Glass Prayer Pillbar (Zero Ghost Context-Menu Preview, Pure Capsule Morph!)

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

                                if let entered {
                                    Text(snap.formattedTime(entered.time))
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
