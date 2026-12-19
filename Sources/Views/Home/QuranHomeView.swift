import SwiftUI

struct QuranHomeView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Namespace private var browseNamespace
    @Namespace private var filterNamespace

    @State private var browseMode: BrowseMode = .surah
    @State private var surahFilter: SurahFilter = .all
    @State private var showQuickSettings: Bool = false

    private var displayedSurahs: [Surah] {
        switch surahFilter {
        case .all:
            return repository.surahs
        case .makkiyah:
            return repository.surahs.filter(\.isMakkiyah)
        case .madaniyah:
            return repository.surahs.filter { !$0.isMakkiyah }
        case .sajdah:
            return repository.surahs.filter(\.hasSajda)
        }
    }

    var body: some View {
        NavigationStack(path: $store.navigationPath) {
            ZStack {
                QuranLiquidCanvas()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 15) {
                        headerBar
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
                    .padding(.top, 8)
                    .padding(.bottom, audio.hasActiveTrack ? 96 : 24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .containerRelativeFrame(.horizontal)
                }
                .quranStatusBarScrollBlur()
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ReaderRoute.self) { route in
                SurahReaderView(route: route)
                    .id(route.id)
                    .toolbar(.hidden, for: .navigationBar)
                    .toolbar(.hidden, for: .tabBar)
            }
            .quranDrawer(isPresented: $showQuickSettings) {
                ReadingSettingsSheet()
                    .environmentObject(store)
            }
        }
    }

    // MARK: - Top Header

    private var headerBar: some View {
        HStack(alignment: .center) {
            QuranHeaderBrandMark(isOfflineReady: repository.isLoaded)

            Spacer()

            HStack(spacing: 8) {
                QuranHeaderOrb(glyph: .compassJump, accessibilityTitle: "lompat cepat") {
                    QuranHaptics.selection()
                    store.showQuickJumpSheet = true
                }

                QuranHeaderOrb(glyph: .typeAa, accessibilityTitle: "tampilan bacaan") {
                    QuranHaptics.selection()
                    showQuickSettings = true
                }

                QuranHeaderOrb(glyph: .searchLens, accessibilityTitle: "cari ayat") {
                    QuranHaptics.selection()
                    store.selectedTab = .search
                }
            }
        }
    }

    // MARK: - Hero Continue Reading Card

    private var continueReadingCard: some View {
        let t = theme.tokens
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
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(t.softGold)
                                .frame(width: 6, height: 6)
                            Text(last == nil ? "mulai membaca" : "terakhir dibaca")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }

                        Text(surah?.name ?? "Al-Fatihah")
                            .font(.system(size: 22, weight: .semibold))
                            .tracking(-0.4)
                            .foregroundStyle(t.primaryInk)

                        Text("ayat \(targetAyah) · juz \(targetJuz) · hal \(targetPage)")
                            .font(.system(size: 12.5, weight: .regular).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }

                    Spacer()

                    Text(surah?.arabicName ?? "الفاتحة")
                        .font(store.arabicFontChoice.swiftUIFont(size: 32))
                        .foregroundStyle(t.accent)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                VStack(spacing: 8) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [t.accent, t.softGold],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(progress > 0 ? 8 : 0, geo.size.width * progress))
                        }
                    }
                    .frame(height: 4.5)

                    HStack {
                        Text("\(store.readPagesAllTime.count) / 604 halaman · \(store.khatamPercentText)")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)

                        Spacer()

                        HStack(spacing: 5) {
                            Text(last == nil ? "buka" : "lanjutkan")
                                .font(.system(size: 12, weight: .semibold))
                            QuranRoundedIcon(glyph: .chevronRight, size: 11.5, strokeWidth: 2.0)
                        }
                        .foregroundStyle(t.accent)
                    }
                }
            }
            .padding(18)
            .quranEditorialSurface(cornerRadius: 22)
        }
        .quranElasticCardPress()
    }

    // MARK: - Architectural Daily Progress Strip (Inspired by noonios pulseSummaryStrip)

    private var khatamSummaryStrip: some View {
        let t = theme.tokens
        let todayCount = store.readPagesToday.count
        let goal = store.dailyPageGoal

        return HStack(spacing: 0) {
            readoutCell(
                title: "hari ini",
                value: "\(todayCount)/\(goal) hal",
                accent: todayCount >= goal ? t.accent : t.primaryInk
            )
            verticalHairline
            readoutCell(
                title: "streak",
                value: "\(store.streakDays) hr",
                accent: store.streakDays > 0 ? t.softGold : t.secondaryInk
            )
            verticalHairline
            readoutCell(
                title: "khatam",
                value: store.khatamPercentText,
                accent: t.primaryInk
            )
            verticalHairline
            readoutCell(
                title: "penanda",
                value: "\(store.bookmarks.count)",
                accent: t.primaryInk
            )
        }
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func readoutCell(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10.5, weight: .regular))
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

    // MARK: - Segmented Browse Mode & Feathered Filter Strip

    private var browseSegmentedBar: some View {
        let t = theme.tokens
        return QuranSegmentedPillTrack {
            ForEach(BrowseMode.allCases) { mode in
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        browseMode = mode
                    }
                } label: {
                    Text(mode.rawValue)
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
        return QuranScrollablePillTrack(bleedLeading: 18, bleedTrailing: 18) {
            HStack(spacing: 8) {
                ForEach(SurahFilter.allCases) { f in
                    let isSelected = surahFilter == f
                    let count: Int = {
                        switch f {
                        case .all: return repository.surahs.count
                        case .makkiyah: return repository.surahs.filter(\.isMakkiyah).count
                        case .madaniyah: return repository.surahs.filter { !$0.isMakkiyah }.count
                        case .sajdah: return repository.surahs.filter(\.hasSajda).count
                        }
                    }()

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            surahFilter = f
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(f.rawValue)
                                .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                            Text("\(count)")
                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                .opacity(isSelected ? 0.72 : 0.55)
                        }
                        .foregroundStyle(isSelected ? t.primaryInk : t.secondaryInk)
                        .padding(.horizontal, 13)
                        .frame(height: 32)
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

    // MARK: - Surah List (114 Surahs)

    private var surahListSection: some View {
        LazyVStack(spacing: 9) {
            ForEach(displayedSurahs) { surah in
                let isCurrentlyPlaying = (audio.currentSurahNumber == surah.number && audio.isPlaying)
                let isLastRead = (store.lastRead?.surahNumber == surah.number)

                Button {
                    QuranHaptics.light()
                    store.openSurah(surah.number)
                } label: {
                    SurahRowCard(
                        surah: surah,
                        isPlaying: isCurrentlyPlaying,
                        isLastRead: isLastRead
                    )
                }
                .quranElasticCardPress()
                .contextMenu {
                    Button {
                        store.openSurah(surah.number, mode: .ayahList)
                    } label: {
                        Label("baca mode ayat", systemImage: "text.alignright")
                    }
                    Button {
                        store.openSurah(surah.number, page: surah.startPage, mode: .mushafPage)
                    } label: {
                        Label("baca mode mushaf (hal \(surah.startPage))", systemImage: "book.pages")
                    }
                    Button {
                        audio.play(surah: surah.number, ayah: 1)
                    } label: {
                        Label("putar murattal", systemImage: "play.fill")
                    }
                }
            }
        }
        .animation(QuranLiquidSpring.morph, value: surahFilter)
    }

    // MARK: - Juz List (30 Juz)

    private var juzListSection: some View {
        let t = theme.tokens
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
                            Text("\(info.startSurahName) · ayat \(info.startAyahNumber) · hal \(info.startPage)")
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

    // MARK: - Page List (604 Madani Mushaf Pages)

    private var pageListSection: some View {
        let t = theme.tokens
        return LazyVStack(spacing: 8) {
            ForEach(1...604, id: \.self) { pageNum in
                if let pData = repository.pageData(pageNum) {
                    let isRead = store.readPagesAllTime.contains(pageNum)
                    Button {
                        QuranHaptics.light()
                        if let first = pData.segments.first {
                            store.openSurah(
                                first.surahNumber,
                                ayah: first.ayahs.first?.number,
                                page: pageNum,
                                mode: .mushafPage
                            )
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
                                Text("juz \(pData.juz) · hizb \(pData.hizb)")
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
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    let surah: Surah
    let isPlaying: Bool
    let isLastRead: Bool

    var body: some View {
        let t = theme.tokens
        HStack(spacing: 13) {
            QuranRubElHizbBadge(
                number: surah.number,
                size: 38,
                highlighted: isPlaying || isLastRead
            )

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(surah.name)
                        .font(.system(size: 14.5, weight: .semibold))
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

                Text(surah.shortMetaLine)
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(surah.arabicName)
                    .font(store.arabicFontChoice.swiftUIFont(size: 22))
                    .foregroundStyle(isPlaying ? t.accent : t.primaryInk)
                    .environment(\.layoutDirection, .rightToLeft)

                Text("hal \(surah.startPage)")
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.75))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11.5)
        .quranEditorialSurface(cornerRadius: 18)
    }
}
