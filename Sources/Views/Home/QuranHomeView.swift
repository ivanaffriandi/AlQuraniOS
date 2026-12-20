import SwiftUI

struct QuranHomeView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Namespace private var browseNamespace
    @Namespace private var filterNamespace
    @Namespace private var prayerPillNamespace

    @State private var browseMode: BrowseMode = .surah
    @State private var surahFilter: SurahFilter = .all
    @State private var currentTimeZone: TimeZone = .current
    @State private var isPrayerSlimPill: Bool = false
    @State private var lastScrollBand: Int = 0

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
                    VStack(alignment: .leading, spacing: 15) {
                        continueReadingCard
                        khatamSummaryStrip
                        browseSegmentedBar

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
                    .padding(.top, 64)
                    .padding(.bottom, 18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .containerRelativeFrame(.horizontal)
                }
                .onScrollGeometryChange(for: Int.self) { geo in
                    let y = max(0, geo.contentOffset.y + geo.contentInsets.top)
                    let maxOffset = max(1, geo.contentSize.height - geo.containerSize.height)
                    // Avoid bottom-bounce false triggers by clamping near the end of scroll content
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

                // Sticky Floating Liquid Glass Header (stays pinned while scrolling up/down)
                headerBar
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .zIndex(12)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ReaderRoute.self) { route in
                SurahReaderView(route: route)
                    .id(route.id)
                    .quranEnableNativeSwipeBack()
                    .toolbar(.hidden, for: .navigationBar)
                    .toolbar(.hidden, for: .tabBar)
                    .onAppear {
                        quranDismissKeyboard()
                    }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
                currentTimeZone = .current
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
                glassNamespace: prayerPillNamespace
            ) {
                QuranHaptics.selection()
                store.showPrayerSheet = true
            }

            Spacer(minLength: 4)

            QuranHeaderOrb(
                glyph: .compassJump,
                size: isPrayerSlimPill ? 38 : 44,
                iconSize: isPrayerSlimPill ? 15 : 16.5,
                accessibilityTitle: L.sheetJump(lang)
            ) {
                QuranHaptics.selection()
                store.showQuickJumpSheet = true
            }
        }
    }

    private var continueReadingCard: some View {
        let t = theme.tokens
        let lang = store.language
        let last = store.lastRead
        let surah = repository.surah(last?.surahNumber ?? 1)
        let targetAyah = last?.ayahNumber ?? 1
        let targetPage = last?.page ?? 1
        let targetJuz = last?.juz ?? 1
        let progress = store.khatamProgressFraction

        return Button {
            QuranHaptics.soft()
            store.openLastRead()
        } label: {
            VStack(alignment: .leading, spacing: 16) {
                // Eyebrow: Last Read status + Hijri Date
                HStack(alignment: .center) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(t.softGold)
                            .frame(width: 6, height: 6)
                        Text(last == nil ? L.startReading(lang) : L.lastRead(lang))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                    }

                    Spacer()

                    Text(store.hijriDateString())
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.82))
                        .lineLimit(1)
                }

                // Focal Surah Typography + Calligraphy
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(surah?.name ?? "Al-Fatihah")
                            .font(.system(size: 24, weight: .bold))
                            .tracking(-0.5)
                            .foregroundStyle(t.primaryInk)

                        Text("\(surah?.meaning(for: lang) ?? "The Opening") · \(L.verse(lang)) \(targetAyah) · \(L.page(lang)) \(targetPage)")
                            .font(.system(size: 12.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    Text(surah?.arabicName ?? "الفاتحة")
                        .font(store.arabicFontChoice.swiftUIFont(size: 36))
                        .foregroundStyle(t.primaryInk)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                Divider().overlay(t.hairline)

                // Footer: Khatam Progress Bar + Compact Continue Pill
                HStack(alignment: .center, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(t.insetSurface)
                                Capsule()
                                    .fill(t.accent)
                                    .frame(width: max(progress > 0 ? 8 : 0, geo.size.width * progress))
                            }
                        }
                        .frame(height: 4)

                        Text("Juz \(targetJuz) · \(store.readPagesAllTime.count)/604 \(L.pagesUnit(lang)) (\(store.khatamPercentText))")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }

                    HStack(spacing: 5) {
                        Text(last == nil ? L.openLabel(lang) : L.continueLabel(lang))
                            .font(.system(size: 12.5, weight: .semibold))
                        QuranRoundedIcon(glyph: .chevronRight, size: 10.5, strokeWidth: 2.1)
                    }
                    .foregroundStyle(t.primaryButtonLabel)
                    .padding(.horizontal, 14)
                    .frame(height: 34)
                    .background(t.primaryButtonFill, in: Capsule(style: .continuous))
                }
            }
            .padding(18)
            .quranEditorialSurface(cornerRadius: 22)
        }
        .quranElasticCardPress()
    }

    private var khatamSummaryStrip: some View {
        let t = theme.tokens
        let lang = store.language
        let todayCount = store.readPagesToday.count
        let goal = max(1, store.dailyPageGoal)
        let goalFrac = min(1.0, Double(todayCount) / Double(goal))
        let savedTotal = store.journalNotes.count + store.bookmarks.count

        return HStack(spacing: 0) {
            HStack(spacing: 9) {
                ZStack {
                    Circle()
                        .stroke(t.insetSurface, lineWidth: 2.6)
                    Circle()
                        .trim(from: 0, to: max(0.06, goalFrac))
                        .stroke(todayCount >= goal ? t.softGold : t.accent, style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: 22, height: 22)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L.today(lang))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                    Text("\(todayCount)/\(goal) \(L.pagesUnit(lang))")
                        .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.primaryInk)
                        .quranNumericRoll()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 13)
            .padding(.vertical, 12)

            verticalHairline

            readoutCell(
                title: L.streak(lang),
                value: "\(store.streakDays) \(L.daysUnit(lang))",
                accent: store.streakDays > 0 ? t.softGold : t.primaryInk
            )

            verticalHairline

            Button {
                QuranHaptics.selection()
                store.selectedTab = .bookmarks
            } label: {
                readoutCell(
                    title: L.savedTitle(lang),
                    value: "\(savedTotal)",
                    accent: t.primaryInk
                )
            }
            .buttonStyle(.plain)
        }
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func readoutCell(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(theme.tokens.secondaryInk)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 14, weight: .semibold).monospacedDigit())
                .foregroundStyle(accent)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .quranNumericRoll()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 11)
        .padding(.vertical, 11)
    }

    private var verticalHairline: some View {
        Rectangle()
            .fill(theme.tokens.hairline)
            .frame(width: 0.75, height: 24)
    }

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

// MARK: - Isolated 1Hz Native Scroll-Morphing Liquid Glass Prayer Pillbar (Always Horizontal Capsule!)

private struct HomePrayerHeaderPill: View {
    @Environment(\.quranTheme) private var theme
    let presetID: String
    let timeZone: TimeZone
    let language: AppLanguage
    let isSlim: Bool
    let glassNamespace: Namespace.ID
    let action: () -> Void

    var body: some View {
        let t = theme.tokens
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let snap = QuranPrayerCalculator.snapshot(
                now: context.date,
                presetID: presetID,
                deviceTimeZone: timeZone
            )
            let progress = max(0.06, min(1.0, snap.progress))

            glassContainer {
                Button(action: action) {
                    Group {
                        if isSlim {
                            // Slim Single-Line Dynamic-Island Horizontal Pillbar on Scroll Down
                            HStack(spacing: 7) {
                                ZStack {
                                    Circle()
                                        .stroke(t.hairline, lineWidth: 1.7)
                                    Circle()
                                        .trim(from: 0, to: progress)
                                        .stroke(t.accent, style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
                                        .rotationEffect(.degrees(-90))
                                    Image(systemName: snap.nextPrayer.kind.systemIcon)
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(t.accent)
                                }
                                .frame(width: 20, height: 20)

                                Text(snap.nextPrayer.kind.title(for: language))
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)

                                Text("·")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.5))

                                Text(snap.formattedCountdown)
                                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                                    .contentTransition(.numericText(countsDown: true))
                                    .lineLimit(1)
                            }
                            .padding(.leading, 8)
                            .padding(.trailing, 12)
                            .frame(height: 36)
                        } else {
                            // Full Detailed Two-Line Liquid Glass Pillbar at Top / Scroll Up
                            HStack(spacing: 9.5) {
                                ZStack {
                                    Circle()
                                        .fill(t.accent.opacity(0.10))
                                    Circle()
                                        .stroke(t.hairline.opacity(0.8), lineWidth: 2.0)
                                    Circle()
                                        .trim(from: 0, to: progress)
                                        .stroke(
                                            LinearGradient(
                                                colors: [t.accent, t.softGold],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            style: StrokeStyle(lineWidth: 2.1, lineCap: .round)
                                        )
                                        .rotationEffect(.degrees(-90))

                                    Image(systemName: snap.nextPrayer.kind.systemIcon)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(t.accent)
                                }
                                .frame(width: 30, height: 30)

                                VStack(alignment: .leading, spacing: 1.5) {
                                    HStack(spacing: 5) {
                                        Text(snap.nextPrayer.kind.title(for: language))
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                            .lineLimit(1)
                                        Text(snap.formattedTime(snap.nextPrayer.time))
                                            .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(t.accent)
                                            .lineLimit(1)
                                        Text(snap.timeZoneBadge)
                                            .font(.system(size: 9.5, weight: .semibold))
                                            .foregroundStyle(t.secondaryInk)
                                            .padding(.horizontal, 5.5)
                                            .padding(.vertical, 1.5)
                                            .background(t.subtleFill, in: Capsule())
                                    }

                                    HStack(spacing: 4) {
                                        Text("−\(snap.formattedCountdown)")
                                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(t.secondaryInk)
                                            .contentTransition(.numericText(countsDown: true))
                                        Text(L.prayerLeft(language))
                                            .font(.system(size: 10.5, weight: .regular))
                                            .foregroundStyle(t.secondaryInk.opacity(0.82))
                                            .lineLimit(1)
                                    }
                                }

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.6))
                                    .padding(.leading, 1)
                            }
                            .padding(.leading, 8)
                            .padding(.trailing, 13)
                            .frame(height: 46)
                        }
                    }
                    .contentShape(Capsule(style: .continuous))
                    .modifier(NativePrayerCapsuleGlassModifier(glassNamespace: glassNamespace))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(snap.nextPrayer.kind.title(for: language)) \(snap.formattedTime(snap.nextPrayer.time)), \(snap.formattedCountdown) \(L.prayerLeft(language))")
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
