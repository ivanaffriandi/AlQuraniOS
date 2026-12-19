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
    @State private var currentTimeZone: TimeZone = .current
    @State private var isPrayerCompact: Bool = false
    @Namespace private var prayerGlassNS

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
                .onScrollGeometryChange(for: Bool.self) { geo in
                    (geo.contentOffset.y + geo.contentInsets.top) > 36
                } action: { _, shouldCompact in
                    guard shouldCompact != isPrayerCompact else { return }
                    withAnimation(QuranLiquidSpring.islandMorph) {
                        isPrayerCompact = shouldCompact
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
                isCompact: isPrayerCompact,
                glassNamespace: prayerGlassNS
            ) {
                QuranHaptics.selection()
                store.showPrayerSheet = true
            }

            Spacer(minLength: 4)

            QuranHeaderOrb(glyph: .compassJump, size: 44, iconSize: 16.5, accessibilityTitle: L.sheetJump(lang)) {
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
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(t.softGold)
                                .frame(width: 6, height: 6)
                            Text(last == nil ? L.startReading(lang) : L.lastRead(lang))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }

                        Text(surah?.name ?? "Al-Fatihah")
                            .font(.system(size: 22, weight: .semibold))
                            .tracking(-0.4)
                            .foregroundStyle(t.primaryInk)

                        Text("\(L.verse(lang)) \(targetAyah) · Juz \(targetJuz) · \(L.page(lang)) \(targetPage)")
                            .font(.system(size: 12.5).monospacedDigit())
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
                        Text("\(store.readPagesAllTime.count) / 604 \(L.pagesFull(lang)) · \(store.khatamPercentText)")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)

                        Spacer()

                        HStack(spacing: 5) {
                            Text(last == nil ? L.openLabel(lang) : L.continueLabel(lang))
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

    private var khatamSummaryStrip: some View {
        let t = theme.tokens
        let lang = store.language
        let todayCount = store.readPagesToday.count
        let goal = store.dailyPageGoal

        return HStack(spacing: 0) {
            readoutCell(title: L.today(lang), value: "\(todayCount)/\(goal) \(L.pagesUnit(lang))", accent: todayCount >= goal ? t.accent : t.primaryInk)
            verticalHairline
            readoutCell(title: L.streak(lang), value: "\(store.streakDays) \(L.daysUnit(lang))", accent: store.streakDays > 0 ? t.softGold : t.secondaryInk)
            verticalHairline
            readoutCell(title: L.khatam(lang), value: store.khatamPercentText, accent: t.primaryInk)
            verticalHairline
            readoutCell(title: L.bookmarks(lang), value: "\(store.bookmarks.count)", accent: t.primaryInk)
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
        return LazyVStack(spacing: 9) {
            ForEach(displayedSurahs) { surah in
                let isPlaying = (audio.currentSurahNumber == surah.number && audio.isPlaying)
                let isLastRead = (store.lastRead?.surahNumber == surah.number)

                Button {
                    QuranHaptics.light()
                    store.openSurah(surah.number)
                } label: {
                    SurahRowCard(surah: surah, language: lang, isPlaying: isPlaying, isLastRead: isLastRead)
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
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    let surah: Surah
    let language: AppLanguage
    let isPlaying: Bool
    let isLastRead: Bool

    var body: some View {
        let t = theme.tokens
        HStack(spacing: 13) {
            QuranRubElHizbBadge(number: surah.number, size: 38, highlighted: isPlaying || isLastRead)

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

                Text(surah.shortMetaLine(for: language))
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(surah.arabicName)
                    .font(store.arabicFontChoice.swiftUIFont(size: 22))
                    .foregroundStyle(isPlaying ? t.accent : t.primaryInk)
                    .environment(\.layoutDirection, .rightToLeft)

                Text("\(L.pageShort(language)) \(surah.startPage)")
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.78))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11.5)
        .quranEditorialSurface(cornerRadius: 18)
    }
}

// MARK: - Isolated 1Hz Prayer Header Pill (Expanded Capsule ↔ Compact Circular Countdown Orb)

private struct HomePrayerHeaderPill: View {
    @Environment(\.quranTheme) private var theme
    let presetID: String
    let timeZone: TimeZone
    let language: AppLanguage
    let isCompact: Bool
    let glassNamespace: Namespace.ID
    let action: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let snap = QuranPrayerCalculator.snapshot(
                now: context.date,
                presetID: presetID,
                deviceTimeZone: timeZone
            )
            let remainingFraction = max(0.05, min(1.0, 1.0 - snap.progress))

            pillContainer {
                Button(action: action) {
                    Group {
                        if isCompact {
                            compactOrbContent(snap: snap, remainingFraction: remainingFraction)
                        } else {
                            expandedCapsuleContent(snap: snap)
                        }
                    }
                    .frame(width: isCompact ? 44 : nil, height: 44)
                    .contentShape(Capsule(style: .continuous))
                    .modifier(PrayerPillGlassModifier(glassNamespace: glassNamespace))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(snap.nextPrayer.kind.title(for: language)) \(snap.formattedTime(snap.nextPrayer.time)), \(snap.formattedCountdown) \(L.prayerLeft(language))")
            }
        }
    }

    @ViewBuilder
    private func pillContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    private func compactOrbContent(snap: PrayerSnapshot, remainingFraction: Double) -> some View {
        let t = theme.tokens
        return ZStack {
            Circle()
                .stroke(t.hairline.opacity(0.75), lineWidth: 2.2)
                .padding(3.5)

            Circle()
                .trim(from: 0, to: remainingFraction)
                .stroke(
                    LinearGradient(
                        colors: [t.accent, t.softGold],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 2.4, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .padding(3.5)
                .animation(.easeInOut(duration: 0.55), value: remainingFraction)

            VStack(spacing: 0.5) {
                Image(systemName: snap.nextPrayer.kind.systemIcon)
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(t.accent)
                Text(snap.compactCountdown)
                    .font(.system(size: 8.8, weight: .bold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .padding(.horizontal, 4)
                    .contentTransition(.numericText(countsDown: true))
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.85)))
    }

    private func expandedCapsuleContent(snap: PrayerSnapshot) -> some View {
        let t = theme.tokens
        return HStack(spacing: 9) {
            Image(systemName: snap.nextPrayer.kind.systemIcon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(t.accent)
                .frame(width: 26, height: 26)
                .background(t.accent.opacity(0.13), in: Circle())

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(snap.nextPrayer.kind.title(for: language))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                    Text(snap.formattedTime(snap.nextPrayer.time))
                        .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                        .lineLimit(1)
                }

                HStack(spacing: 4) {
                    Text(snap.formattedCountdown)
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .contentTransition(.numericText(countsDown: true))
                    Text("· \(snap.timeZoneBadge)")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.85))
                        .lineLimit(1)
                }
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(t.secondaryInk.opacity(0.65))
                .padding(.leading, 1)
        }
        .padding(.leading, 8)
        .padding(.trailing, 13)
        .transition(.opacity.combined(with: .scale(scale: 0.94, anchor: .leading)))
    }
}

private struct PrayerPillGlassModifier: ViewModifier {
    let glassNamespace: Namespace.ID

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID("home-prayer-pill", in: glassNamespace)
        } else {
            content.quranGlassCapsule(interactive: true)
        }
        #else
        content.quranGlassCapsule(interactive: true)
        #endif
    }
}
