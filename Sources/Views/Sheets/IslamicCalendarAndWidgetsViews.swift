import SwiftUI

// MARK: - 1. Clean Native Hijri Calendar & 1st-of-Ramadan Full Page (Zero Drawer, Editorial iOS 26 / 27 Layout!)

private enum IslamicWelcomeFormatterPool {
    private static let lock = NSLock()
    private static var formatters: [String: DateFormatter] = [:]

    static func string(from date: Date, localeID: String, format: String) -> String {
        let key = "\(localeID)|\(format)"
        lock.lock()
        let f: DateFormatter
        if let hit = formatters[key] {
            f = hit
        } else {
            let created = DateFormatter()
            created.locale = Locale(identifier: localeID)
            created.dateFormat = format
            formatters[key] = created
            f = created
        }
        let result = f.string(from: date)
        lock.unlock()
        return result
    }

    static func fullDateString(from date: Date, localeID: String) -> String {
        let key = "\(localeID)|FULL_STYLE"
        lock.lock()
        let f: DateFormatter
        if let hit = formatters[key] {
            f = hit
        } else {
            let created = DateFormatter()
            created.locale = Locale(identifier: localeID)
            created.dateStyle = .full
            formatters[key] = created
            f = created
        }
        let result = f.string(from: date)
        lock.unlock()
        return result
    }
}

struct HijriCalendarSettingsPageView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Namespace private var offsetNamespace

    private let offsets: [Int] = [-2, -1, 0, 1, 2]

    @ViewBuilder
    private func headerGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let hSuffix: String = {
            switch lang {
            case .english: return "AH"
            case .indonesian, .malay: return "H"
            }
        }()
        let pageTitle = L.m(
            lang,
            en: "Hijri Calendar",
            id: "Kalender Hijriah",
            nl: "Hijri-kalender",
            fr: "Calendrier hégirien",
            de: "Hijri-Kalender",
            zh: "伊斯兰历",
            ja: "ヒジュラ暦"
        )
        let gregorianToday = IslamicWelcomeFormatterPool.fullDateString(
            from: Date(),
            localeID: lang.localeIdentifier
        )

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 18) {
                    // 1. Live Resulting Hijri Date Hero Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top, spacing: 12) {
                            QuranHilalHorizonIcon(size: 20, color: t.softGold)
                                .frame(width: 42, height: 42)
                                .background(t.softGold.opacity(0.14), in: RoundedRectangle(cornerRadius: 13, style: .continuous))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Active Hijri Date",
                                        id: "Tanggal Hijriah Aktif",
                                        nl: "Actieve Hijri-datum",
                                        fr: "Date hégirienne active",
                                        de: "Aktives Hijri-Datum",
                                        zh: "当前伊斯兰历日期",
                                        ja: "現在のヒジュラ暦日付"
                                    )
                                )
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)

                                Text(store.hijriDateString())
                                    .id("hilal-preview-\(store.hijriMethod.rawValue)-\(store.hijriDayOffset)")
                                    .font(.system(size: 21, weight: .bold))
                                    .tracking(-0.3)
                                    .foregroundStyle(t.primaryInk)
                                    .transition(.blurReplace)

                                Text(gregorianToday)
                                    .font(.system(size: 12))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 6)

                            Text(
                                store.hijriDayOffset == 0
                                    ? "±0 \(L.daysUnit(lang))"
                                    : (store.hijriDayOffset > 0
                                        ? "+\(store.hijriDayOffset) \(L.daysUnit(lang))"
                                        : "\(store.hijriDayOffset) \(L.daysUnit(lang))")
                            )
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(store.hijriDayOffset == 0 ? t.secondaryInk : t.accent)
                            .padding(.horizontal, 11)
                            .frame(height: 28)
                            .background(store.hijriDayOffset == 0 ? t.insetSurface : t.accent.opacity(0.13), in: Capsule())
                        }

                        if let upcoming = store.upcomingRamadanStartInfo() {
                            Divider().overlay(t.hairline)

                            HStack(spacing: 8) {
                                Image(systemName: "calendar")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(t.accent)

                                Text(
                                    upcoming.daysUntil <= 0
                                        ? L.m(
                                            lang,
                                            en: "Ramadan \(upcoming.hijriYear) \(hSuffix) · Started \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang))",
                                            id: "Ramadhan \(upcoming.hijriYear) \(hSuffix) · Mulai \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang))",
                                            nl: "Ramadan \(upcoming.hijriYear) \(hSuffix) · Begonnen op \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang))",
                                            fr: "Ramadan \(upcoming.hijriYear) \(hSuffix) · Débuté le \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang))",
                                            de: "Ramadan \(upcoming.hijriYear) \(hSuffix) · Begann am \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang))",
                                            zh: "\(hSuffix) \(upcoming.hijriYear) 斋月 · 始于 \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang))",
                                            ja: "\(hSuffix) \(upcoming.hijriYear) ラマダン · \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang)) 開始"
                                        )
                                        : L.m(
                                            lang,
                                            en: "1 Ramadan: \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang)) (\(upcoming.daysUntil) \(L.daysUnit(lang)))",
                                            id: "1 Ramadhan: \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang)) (\(upcoming.daysUntil) \(L.daysUnit(lang)) lagi)",
                                            nl: "1 Ramadan: \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang)) (over \(upcoming.daysUntil) \(L.daysUnit(lang)))",
                                            fr: "1er Ramadan : \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang)) (dans \(upcoming.daysUntil) \(L.daysUnit(lang)))",
                                            de: "1. Ramadan: \(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang)) (in \(upcoming.daysUntil) \(L.daysUnit(lang)))",
                                            zh: "斋月首日：\(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang))（还有 \(upcoming.daysUntil) 天）",
                                            ja: "ラマダン初日：\(ramadanFullDateLabel(for: upcoming.firstDayDate, lang: lang))（あと\(upcoming.daysUntil)日）"
                                        )
                                )
                                .font(.system(size: 12, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)

                                Spacer(minLength: 0)
                            }
                        }
                    }
                    .padding(16)
                    .quranEditorialSurface(cornerRadius: 20)

                    // 2. Direct 1st of Ramadan Start Date Selector ("Awal 1 Ramadhan Ikut Tanggal Mana")
                    let ramadanOptions = store.ramadanFirstDayOptions()
                    if !ramadanOptions.isEmpty {
                        let targetYear = ramadanOptions.first?.hijriYear ?? store.hijriYearNumber()
                        let isConfirmed = (store.confirmedRamadanStartYear == targetYear)

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(
                                    L.m(
                                        lang,
                                        en: "1st of Ramadan Start Date",
                                        id: "Awal 1 Ramadhan Ikut Tanggal Mana",
                                        nl: "Startdatum 1 Ramadan",
                                        fr: "Date du 1er Ramadan",
                                        de: "Startdatum 1. Ramadan",
                                        zh: "斋月首日跟随日期",
                                        ja: "ラマダン初日の開始日"
                                    )
                                )
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)

                                Spacer()

                                Text("\(targetYear) \(hSuffix)")
                                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                            }
                            .padding(.horizontal, 4)

                            VStack(alignment: .leading, spacing: 13) {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(ramadanOptions, id: \.offset) { opt in
                                            let picked = (store.hijriDayOffset == opt.offset)
                                            Button {
                                                QuranHaptics.selection()
                                                withAnimation(QuranLiquidSpring.islandMorph) {
                                                    store.hijriDayOffset = opt.offset
                                                    store.confirmedRamadanStartYear = opt.hijriYear
                                                    store.hasConfiguredRamadanStartOnce = true
                                                }
                                                store.syncPrayerNotifications()
                                            } label: {
                                                VStack(alignment: .leading, spacing: 3.5) {
                                                    Text(ramadanWeekdayLabel(for: opt.date, lang: lang))
                                                        .font(.system(size: 11, weight: .semibold))
                                                        .foregroundStyle(picked ? t.primaryButtonLabel.opacity(0.88) : t.secondaryInk)
                                                    Text(ramadanDayMonthLabel(for: opt.date, lang: lang))
                                                        .font(.system(size: 14.5, weight: .bold).monospacedDigit())
                                                        .foregroundStyle(picked ? t.primaryButtonLabel : t.primaryInk)
                                                }
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 10.5)
                                                .background(
                                                    picked ? t.accent : t.insetSurface.opacity(0.75),
                                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                )
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                        .strokeBorder(picked ? Color.clear : t.hairline, lineWidth: 0.8)
                                                )
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .padding(.vertical, 2)
                                }
                                .scrollClipDisabled()

                                Button {
                                    store.confirmRamadanStart(hijriYear: targetYear)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: isConfirmed ? "checkmark.circle.fill" : "calendar.badge.checkmark")
                                            .font(.system(size: 13.5, weight: .semibold))
                                        Text(
                                            isConfirmed
                                                ? L.m(
                                                    lang,
                                                    en: "1 Ramadan Date Saved",
                                                    id: "Tanggal Awal 1 Ramadhan Tersimpan",
                                                    nl: "1 Ramadan-datum opgeslagen",
                                                    fr: "Date du 1er Ramadan enregistrée",
                                                    de: "Datum für 1. Ramadan gespeichert",
                                                    zh: "已保存斋月首日日期",
                                                    ja: "ラマダン初日を保存済み"
                                                )
                                                : L.m(
                                                    lang,
                                                    en: "Save My 1st of Ramadan Date",
                                                    id: "Simpan Pilihan Awal 1 Ramadhan",
                                                    nl: "Sla mijn 1 Ramadan-datum op",
                                                    fr: "Enregistrer ma date du 1er Ramadan",
                                                    de: "Mein Datum für 1. Ramadan speichern",
                                                    zh: "保存所选斋月首日",
                                                    ja: "ラマダン初日を保存"
                                                )
                                        )
                                        .font(.system(size: 13, weight: .semibold))
                                    }
                                    .foregroundStyle(isConfirmed ? t.accent : t.primaryButtonLabel)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background(
                                        isConfirmed ? t.accent.opacity(0.14) : t.accent,
                                        in: Capsule()
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(16)
                            .quranEditorialSurface(cornerRadius: 20)
                        }
                    }

                    // 3. Calculation Standard Radio List
                    VStack(alignment: .leading, spacing: 8) {
                        Text(
                            L.m(
                                lang,
                                en: "Calculation Standard",
                                id: "Metode Rujukan",
                                nl: "Berekeningsstandaard",
                                fr: "Méthode de référence",
                                de: "Berechnungsstandard",
                                zh: "历法标准",
                                ja: "計算基準"
                            )
                        )
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 4)

                        VStack(spacing: 0) {
                            ForEach(Array(HijriCalendarMethod.allCases.enumerated()), id: \.element.id) { idx, method in
                                let selected = (store.hijriMethod == method)
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.hijriMethod = method
                                    }
                                } label: {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            if selected {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 13.5, weight: .bold))
                                                    .foregroundStyle(t.accent)
                                                    .transition(.scale(scale: 0.7).combined(with: .opacity))
                                            }
                                        }
                                        .frame(width: 20, height: 20)

                                        VStack(alignment: .leading, spacing: 2.5) {
                                            Text(method.shortTitle(for: lang))
                                                .font(.system(size: 14.5, weight: selected ? .semibold : .medium))
                                                .foregroundStyle(selected ? t.accent : t.primaryInk)
                                            Text(methodNote(for: method, lang: lang))
                                                .font(.system(size: 11.5))
                                                .foregroundStyle(t.secondaryInk)
                                        }

                                        Spacer()
                                    }
                                    .padding(.horizontal, 15)
                                    .padding(.vertical, 13)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if idx < HijriCalendarMethod.allCases.count - 1 {
                                    Divider().overlay(t.hairline).padding(.leading, 47)
                                }
                            }
                        }
                        .quranEditorialSurface(cornerRadius: 20)
                    }

                    // 4. Segmented Hilal Day Offset (-2 | -1 | 0 | +1 | +2)
                    VStack(alignment: .leading, spacing: 8) {
                        Text(
                            L.m(
                                lang,
                                en: "Manual Hilal Adjustment",
                                id: "Penyesuaian Hari Hilal",
                                nl: "Handmatige Hilal-correctie",
                                fr: "Ajustement manuel du croissant",
                                de: "Manuelle Hilal-Anpassung",
                                zh: "新月天数微调",
                                ja: "新月日数の手動補正"
                            )
                        )
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.leading, 4)

                        VStack(alignment: .leading, spacing: 11) {
                            QuranSegmentedPillTrack {
                                ForEach(offsets, id: \.self) { val in
                                    let selected = (store.hijriDayOffset == val)
                                    let label = val == 0 ? "0" : (val > 0 ? "+\(val)" : "\(val)")
                                    Button {
                                        QuranHaptics.selection()
                                        withAnimation(QuranLiquidSpring.morph) {
                                            store.hijriDayOffset = val
                                            store.hasConfiguredRamadanStartOnce = true
                                        }
                                    } label: {
                                        Text("\(label) \(L.daysUnit(lang))")
                                            .font(.system(size: 12.5, weight: selected ? .semibold : .medium).monospacedDigit())
                                            .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 35)
                                            .modifier(ActiveGlassPillModifier(isActive: selected, id: "hilalOffsetSeg", namespace: offsetNamespace))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            Text(
                                L.m(
                                    lang,
                                    en: "Shifts the Hijri date by ±1–2 days to match local hilal sighting announcements for Ramadan and Eid.",
                                    id: "Geser tanggal Hijriah ±1–2 hari mengikuti ketetapan sidang isbat atau pengamatan hilal setempat untuk Ramadhan dan Idul Fitri.",
                                    nl: "Verschuift de Hijri-datum met ±1–2 dagen volgens lokale maanwaarnemingen voor Ramadan en Eid.",
                                    fr: "Décale la date hégirienne de ±1–2 jours selon l’observation locale du croissant pour le Ramadan et l’Aïd.",
                                    de: "Verschiebt das Hijri-Datum um ±1–2 Tage entsprechend der lokalen Mondsichtung für Ramadan und Eid.",
                                    zh: "根据当地斋月与开斋节新月观测公告，将伊斯兰历微调 ±1–2 天。",
                                    ja: "現地の新月観測発表に合わせて、ラマダンやイードの日付を ±1〜2 日調整します。"
                                )
                            )
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(3.0)
                        }
                        .padding(16)
                        .quranEditorialSurface(cornerRadius: 20)
                    }
                }
                .padding(.horizontal, 18)
                .quranSmartBottomClearance(hasNavbar: false)
                .quranAdaptiveCanvasColumn()
            }
            .ignoresSafeArea(edges: .bottom)
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            // Floating Native Liquid Glass Back Orb + Title Capsule
            headerGlassContainer {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.light()
                        dismiss()
                    } label: {
                        QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.back(lang))

                    Text(pageTitle)
                        .font(.system(size: 15.5, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)

                    Spacer()
                }
            }
            .quranSubpageFloatingHeaderAnchor()
            .quranAdaptiveCanvasColumn()
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private func methodNote(for method: HijriCalendarMethod, lang: AppLanguage) -> String {
        switch method {
        case .kemenagMabims:
            return L.m(lang, en: "Umm al-Qura / MABIMS reference", id: "Rujukan standar MABIMS / Kemenag RI", nl: "Umm al-Qura / MABIMS-standaard", fr: "Référence Umm al-Qura / MABIMS", de: "Umm al-Qura / MABIMS-Referenz", zh: "乌姆古拉 / MABIMS 标准参考", ja: "ウンム・アル＝クラー / MABIMS 基準")
        case .hisabMuhammadiyah:
            return L.m(lang, en: "Astronomical Hisab / Global KHGT", id: "Hisab hakiki / Kalender Hijriah Global", nl: "Astronomische Hisab / Globale kalender", fr: "Calcul astronomique Hisab global", de: "Astronomischer Hisab / Globaler Kalender", zh: "天文历算 / 全球统一伊历", ja: "天文学的ヒサーブ / グローバル基準")
        case .rukyatLocal:
            return L.m(lang, en: "Observational lunar calendar", id: "Kalender pengamatan rukyatul hilal", nl: "Maankalender op basis van waarneming", fr: "Calendrier basé sur l’observation lunaire", de: "Auf Mondsichtung basierender Kalender", zh: "基于实地新月观测", ja: "現地の新月観測に基づく暦")
        }
    }

    private func ramadanWeekdayLabel(for date: Date, lang: AppLanguage) -> String {
        IslamicWelcomeFormatterPool.string(from: date, localeID: lang.localeIdentifier, format: "EEEE")
    }

    private func ramadanDayMonthLabel(for date: Date, lang: AppLanguage) -> String {
        IslamicWelcomeFormatterPool.string(from: date, localeID: lang.localeIdentifier, format: "d MMM")
    }

    private func ramadanFullDateLabel(for date: Date, lang: AppLanguage) -> String {
        IslamicWelcomeFormatterPool.string(from: date, localeID: lang.localeIdentifier, format: "EEE, d MMM yyyy")
    }
}

// MARK: - 2. Unified Start-Page-Twin Special-Day Welcome Screen (Identical Poised Crest Logo, Distinct @3x Masterpiece & Extra-Kenyal Liquid Glass Slide!)

struct RamadanWelcomeCelebrationView: View {
    let onDismiss: () -> Void

    var body: some View {
        SpecialOccasionWelcomeView(occasion: .ramadan, onDismiss: onDismiss)
    }
}

struct SpecialOccasionWelcomeView: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var repository: QuranRepository
    @Environment(\.colorScheme) private var systemScheme
    let occasion: IslamicSpecialOccasion
    let onDismiss: () -> Void

    @Namespace private var ramadanStartNamespace

    @State private var showCalligraphy: Bool = false
    @State private var morphToSpecialStage: Bool = false
    @State private var showBottomControls: Bool = false
    @State private var floatCalligraphy: Bool = false
    @State private var isLaunching: Bool = false
    @State private var showBismillahInterlude: Bool = false
    @State private var fadeOutBismillah: Bool = false
    @State private var isRamadanDatePickerExpanded: Bool = false

    private var isDarkResolved: Bool {
        (store.appearanceMode.preferredColorScheme ?? systemScheme) == .dark
    }

    @ViewBuilder
    private func welcomeBottomGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    var body: some View {
        let lang = store.language
        let isDark = isDarkResolved
        let occasionTheme = occasion.recommendedTheme
        let t = occasionTheme.previewTokens(isDark: isDark)
        let ramadanOptions = occasion.showsHilalAdjuster ? store.ramadanFirstDayOptions() : []
        let footerHijriStr = occasionHijriFooterString(lang: lang, ramadanOptions: ramadanOptions)

        ZStack {
            // Identical 120fps Zero-CPU Perceptual Silk Backdrop as Start Page, Bespoke per Special Occasion in Light & Dark Mode!
            QuranStartSanctuaryMeshBackdrop(
                edition: occasionTheme,
                tokens: t,
                isDark: isDark,
                isPaused: isLaunching,
                specificOccasion: occasion
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                // Top safe-area balance matching Start Page top utility bar slot (36pt + 10pt top padding)
                Color.clear
                    .frame(height: 36)
                    .padding(.top, 10)
                    .allowsHitTesting(false)

                // Identical Stage Choreography as Start Page: Gliding Unobstructed Crest Logo + Distinct Special-Day Masterpiece
                GeometryReader { stageGeo in
                    let stageH = max(300, stageGeo.size.height)
                    let isCompactStage = stageH < 470
                    let logoScale: CGFloat = morphToSpecialStage ? (isCompactStage ? 0.43 : 0.49) : 1.0
                    let logoYOffset: CGFloat = morphToSpecialStage ? -min(188, max(116, stageH * 0.31)) : 0
                    let centerpieceScale: CGFloat = isCompactStage ? 0.80 : 1.0
                    let centerpieceYOffset: CGFloat = isCompactStage ? 26 : 36

                    ZStack {
                        if morphToSpecialStage {
                            QuranSpecialStartCenterpieceView(
                                edition: occasionTheme,
                                isDark: isDark,
                                activeEidHoliday: occasion
                            )
                            .scaleEffect(centerpieceScale)
                            .offset(y: centerpieceYOffset + (floatCalligraphy ? -2.2 : 2.2))
                            .transition(
                                .asymmetric(
                                    insertion: AnyTransition(.blurReplace)
                                        .combined(with: .scale(scale: 0.90))
                                        .combined(with: .opacity),
                                    removal: AnyTransition(.blurReplace)
                                        .combined(with: .scale(scale: 0.93))
                                        .combined(with: .opacity)
                                )
                            )
                        }

                        Image("ThuluthCalligraphyMark")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 176)
                            .foregroundStyle(
                                QuranSpecialTazhibPalette.crestCalligraphyGradient(
                                    for: occasionTheme,
                                    tokens: t,
                                    isDark: isDark,
                                    occasion: occasion
                                )
                            )
                            .shadow(
                                color: QuranSpecialTazhibPalette.crestCalligraphyGlow(
                                    for: occasionTheme,
                                    tokens: t,
                                    isDark: isDark,
                                    occasion: occasion
                                ),
                                radius: 18,
                                x: 0,
                                y: 4
                            )
                            .padding(.vertical, 6)
                            .drawingGroup()
                            .scaleEffect(logoScale)
                            .offset(y: logoYOffset + (floatCalligraphy ? -2.6 : 2.6))
                            .accessibilityLabel("Al-Qur'an al-Karim")
                    }
                    .offset(y: showCalligraphy ? 0 : 16)
                    .scaleEffect(showCalligraphy ? (isLaunching ? 1.04 : 1.0) : 0.91)
                    .blur(radius: showCalligraphy ? (isLaunching ? 4 : 0) : 14)
                    .opacity(showCalligraphy ? (isLaunching ? 0 : 1) : 0)
                    .frame(width: stageGeo.size.width, height: stageGeo.size.height)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if isRamadanDatePickerExpanded {
                            QuranHaptics.light()
                            withAnimation(.interpolatingSpring(mass: 0.40, stiffness: 285, damping: 13.4)) {
                                isRamadanDatePickerExpanded = false
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Extra-Kenyal Native Liquid Glass Controls + Minimalist Hijri Date Footer
                VStack(spacing: 12) {
                    welcomeBottomGlassContainer {
                        VStack(spacing: 10) {
                            if occasion.showsHilalAdjuster, !ramadanOptions.isEmpty {
                                ramadanStartSelectorPill(
                                    options: ramadanOptions,
                                    tokens: t,
                                    isDark: isDark,
                                    lang: lang
                                )
                            }

                            QuranLiquidSlideControl(
                                title: occasion.slideTitle(for: lang),
                                labelColor: isDark ? t.secondaryInk.opacity(0.94) : t.primaryInk.opacity(0.84),
                                shimmerColor: isDark ? Color.white.opacity(0.96) : t.primaryInk,
                                knobFill: isDark ? Color.white.opacity(0.96) : Color.white,
                                knobIconColor: isDark ? Color(white: 0.10) : t.primaryInk,
                                progressFill: t.primaryInk.opacity(isDark ? 0.13 : 0.08)
                            ) {
                                triggerOccasionSlideLaunch(ramadanOptions: ramadanOptions)
                            }
                        }
                    }

                    if !(occasion.showsHilalAdjuster && !ramadanOptions.isEmpty) {
                        Text(footerHijriStr)
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .tracking(0.15)
                            .foregroundStyle(isDark ? t.secondaryInk.opacity(0.74) : t.primaryInk.opacity(0.68))
                            .contentTransition(.numericText())
                    }
                }
                .padding(.bottom, 16)
                .opacity(showBottomControls && !isLaunching ? 1 : 0)
                .offset(y: showBottomControls ? 0 : 16)
            }
            .padding(.horizontal, 26)
            .allowsHitTesting(!isLaunching)

            // Post-Slide Official Localized Basmalah Greeting (Identical to Start Page!)
            if showBismillahInterlude {
                Text(L.startBismillahTranslated(lang))
                    .font(.system(size: 16, weight: .regular))
                    .tracking(0.1)
                    .lineSpacing(4.8)
                    .foregroundStyle(t.primaryInk.opacity(isDark ? 0.94 : 0.88))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 312)
                    .padding(.horizontal, 26)
                    .opacity(fadeOutBismillah ? 0 : 1)
                    .scaleEffect(fadeOutBismillah ? 1.02 : 1.0)
                    .blur(radius: fadeOutBismillah ? 4 : 0)
                    .transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.96)).combined(with: AnyTransition(.blurReplace)),
                            removal: .opacity
                        )
                    )
                    .allowsHitTesting(false)
            }
        }
        .quranThemeRoot(occasionTheme, appearance: store.appearanceMode)
        .onAppear {
            withAnimation(.spring(duration: 0.72, bounce: 0.04).delay(0.04)) {
                showCalligraphy = true
            }
            withAnimation(.spring(response: 0.60, dampingFraction: 0.83).delay(0.18)) {
                morphToSpecialStage = true
            }
            withAnimation(QuranLiquidSpring.startReveal.delay(0.28)) {
                showBottomControls = true
            }
            withAnimation(.easeInOut(duration: 3.6).repeatForever(autoreverses: true)) {
                floatCalligraphy = true
            }
        }
    }

    @ViewBuilder
    private func ramadanStartSelectorPill(
        options: [(offset: Int, date: Date, hijriYear: Int)],
        tokens t: QuranThemeTokens,
        isDark: Bool,
        lang: AppLanguage
    ) -> some View {
        let selectedIdx = options.firstIndex(where: { $0.offset == store.hijriDayOffset }) ?? (options.count / 2)
        let activeOption = options[min(max(0, selectedIdx), options.count - 1)]

        if isRamadanDatePickerExpanded {
            HStack(spacing: 4) {
                ForEach(Array(options.enumerated()), id: \.element.offset) { idx, opt in
                    let isPicked = (idx == selectedIdx)
                    Button {
                        applyRamadanStartOption(opt)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            withAnimation(.interpolatingSpring(mass: 0.40, stiffness: 285, damping: 13.4)) {
                                isRamadanDatePickerExpanded = false
                            }
                        }
                    } label: {
                        VStack(spacing: 2) {
                            Text(shortWeekdayLabel(for: opt.date, lang: lang))
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(
                                    isPicked
                                        ? (isDark ? Color(white: 0.16) : t.primaryButtonLabel.opacity(0.88))
                                        : t.secondaryInk.opacity(isDark ? 0.82 : 0.76)
                                )
                                .lineLimit(1)

                            Text(shortDayMonthLabel(for: opt.date, lang: lang))
                                .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(
                                    isPicked
                                        ? (isDark ? Color(white: 0.08) : t.primaryButtonLabel)
                                        : t.primaryInk
                                )
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background {
                            if isPicked {
                                Capsule(style: .continuous)
                                    .fill(isDark ? Color.white.opacity(0.95) : t.primaryButtonFill)
                                    .shadow(color: Color.black.opacity(isDark ? 0.24 : 0.12), radius: 4, x: 0, y: 1.5)
                                    .matchedGeometryEffect(id: "ramadanWelcomeActiveDayChip", in: ramadanStartNamespace)
                            }
                        }
                        .contentShape(Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 5)
            .frame(maxWidth: 296)
            .frame(height: 54)
            .quranGlassCapsule(interactive: true)
            .matchedGeometryEffect(id: "ramadanWelcomeStartPillShell", in: ramadanStartNamespace)
        } else {
            HStack(spacing: 4) {
                Button {
                    guard selectedIdx > 0 else { return }
                    applyRamadanStartOption(options[selectedIdx - 1])
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(t.primaryInk.opacity(selectedIdx > 0 ? (isDark ? 0.86 : 0.78) : 0.26))
                        .frame(width: 32, height: 32)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(selectedIdx <= 0)
                .accessibilityLabel(L.m(lang, en: "Earlier start date", id: "Majukan awal Ramadhan", nl: "Eerdere startdatum", fr: "Date plus tôt", de: "Früheres Startdatum", zh: "提前一天", ja: "開始日を1日前へ"))

                Button {
                    QuranHaptics.selection()
                    withAnimation(.interpolatingSpring(mass: 0.36, stiffness: 300, damping: 12.6)) {
                        isRamadanDatePickerExpanded = true
                    }
                } label: {
                    HStack(spacing: 5.5) {
                        Text(ramadanStartSummaryLabel(for: activeOption.date, lang: lang))
                            .id("ramadan-start-summary-\(activeOption.offset)-\(lang.rawValue)")
                            .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                            .tracking(-0.1)
                            .foregroundStyle(t.primaryInk.opacity(isDark ? 0.95 : 0.90))
                            .lineLimit(1)
                            .minimumScaleFactor(0.86)
                            .transition(.blurReplace)

                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(t.softGold.opacity(isDark ? 0.92 : 0.85))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button {
                    guard selectedIdx < options.count - 1 else { return }
                    applyRamadanStartOption(options[selectedIdx + 1])
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(t.primaryInk.opacity(selectedIdx < options.count - 1 ? (isDark ? 0.86 : 0.78) : 0.26))
                        .frame(width: 32, height: 32)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(selectedIdx >= options.count - 1)
                .accessibilityLabel(L.m(lang, en: "Later start date", id: "Undurkan awal Ramadhan", nl: "Latere startdatum", fr: "Date plus tard", de: "Späteres Startdatum", zh: "推迟一天", ja: "開始日を1日後へ"))
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: 296)
            .frame(height: 38)
            .quranGlassCapsule(interactive: true)
            .matchedGeometryEffect(id: "ramadanWelcomeStartPillShell", in: ramadanStartNamespace)
        }
    }

    private func applyRamadanStartOption(_ opt: (offset: Int, date: Date, hijriYear: Int)) {
        QuranHaptics.selection()
        withAnimation(.interpolatingSpring(mass: 0.38, stiffness: 290, damping: 13.0)) {
            store.hijriDayOffset = opt.offset
            store.confirmedRamadanStartYear = opt.hijriYear
            store.hasConfiguredRamadanStartOnce = true
        }
        store.syncPrayerNotifications()
        store.syncWidgetSharedDefaults()
    }

    private func shortWeekdayLabel(for date: Date, lang: AppLanguage) -> String {
        IslamicWelcomeFormatterPool.string(from: date, localeID: lang.localeIdentifier, format: "EEE")
    }

    private func shortDayMonthLabel(for date: Date, lang: AppLanguage) -> String {
        IslamicWelcomeFormatterPool.string(from: date, localeID: lang.localeIdentifier, format: "d MMM")
    }

    private func ramadanStartSummaryLabel(for date: Date, lang: AppLanguage) -> String {
        let dateStr = IslamicWelcomeFormatterPool.string(from: date, localeID: lang.localeIdentifier, format: "EEE, d MMM")
        return L.m(
            lang,
            en: "1 Ramadan · \(dateStr)",
            id: "Awal Ramadhan · \(dateStr)",
            ms: "Awal Ramadan · \(dateStr)"
        )
    }

    private func occasionHijriFooterString(
        lang: AppLanguage,
        ramadanOptions: [(offset: Int, date: Date, hijriYear: Int)]
    ) -> String {
        let liveComps = store.hijriComponents(for: Date())
        let liveMonth = liveComps.month ?? 1
        let liveDay = liveComps.day ?? 1
        let baseYear = ramadanOptions.first?.hijriYear ?? (liveComps.year ?? 1448)
        let suffix: String = (lang == .english) ? "AH" : "H"
        func formatCanonical(day: Int, month: Int, year: Int) -> String {
            let mName = QuranStore.canonicalHijriMonthName(month, short: false, language: lang)
            return "\(day) \(mName) \(year) \(suffix)"
        }

        switch occasion {
        case .jumuah:
            return store.hijriDateString()
        case .ramadan:
            return formatCanonical(day: 1, month: 9, year: baseYear)
        case .laylatulQadr:
            if liveMonth == 9 && liveDay >= 21 {
                return store.hijriDateString()
            }
            return formatCanonical(day: 27, month: 9, year: baseYear)
        case .nuzululQuran:
            return formatCanonical(day: 17, month: 9, year: baseYear)
        case .eidAlFitr:
            return formatCanonical(day: 1, month: 10, year: baseYear)
        case .dayOfArafah:
            return formatCanonical(day: 9, month: 12, year: baseYear)
        case .eidAlAdha:
            return formatCanonical(day: 10, month: 12, year: baseYear)
        case .islamicNewYear:
            return formatCanonical(day: 1, month: 1, year: liveMonth >= 11 ? baseYear + 1 : baseYear)
        case .dayOfAshura:
            return formatCanonical(day: 10, month: 1, year: liveMonth >= 11 ? baseYear + 1 : baseYear)
        case .mawlidNabi:
            return formatCanonical(day: 12, month: 3, year: baseYear)
        case .israMiraj:
            return formatCanonical(day: 27, month: 7, year: baseYear)
        }
    }

    private func triggerOccasionSlideLaunch(ramadanOptions: [(offset: Int, date: Date, hijriYear: Int)]) {
        guard !isLaunching else { return }
        isRamadanDatePickerExpanded = false
        if occasion == .ramadan, let first = ramadanOptions.first {
            store.confirmedRamadanStartYear = first.hijriYear
            store.hasConfiguredRamadanStartOnce = true
            store.syncPrayerNotifications()
            store.syncWidgetSharedDefaults()
        }
        withAnimation(.easeInOut(duration: 0.32)) {
            isLaunching = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
            withAnimation(.spring(duration: 0.65, bounce: 0.0)) {
                showBismillahInterlude = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.48) {
            withAnimation(.easeInOut(duration: 0.28)) {
                fadeOutBismillah = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.74) {
            onDismiss()
            if let suggested = occasion.suggestedReading {
                let targetAyah = max(1, suggested.ayah)
                let page = repository.ayah(surah: suggested.surah, ayah: targetAyah)?.page
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                    store.openSurahFromWelcomeScreen(suggested.surah, ayah: targetAyah, page: page)
                }
            }
        }
    }
}

// MARK: - 3. Authentic Apple iOS "Add Widgets" Gallery Drawer (Live 1:1 Widget Showcase + Small/Wide Morph!)

struct HomeStackCustomizerSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var sizeNamespace
    @Namespace private var actionMorphNamespace

    @State private var selectedKind: HomeSmartWidgetKind = .adhkar
    @State private var selectedSize: HomeWidgetSize = .small
    @State private var actionPulse: Bool = false

    private var kenyalSpring: Animation {
        .interpolatingSpring(mass: 0.42, stiffness: 270, damping: 16.5)
    }

    private var existingSlot: HomeWidgetSlot? {
        store.homeWidgetSlots.first(where: { $0.kind == selectedKind })
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let inRamadan = store.isHijriRamadan()
        let isPlaced = (existingSlot != nil)

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: L.m(lang, en: "Widgets", id: "Widget", nl: "Widgets", fr: "Widgets", de: "Widgets", zh: "小组件", ja: "ウィジェット"),
                onClose: { dismiss() }
            )
        } content: {
            VStack(spacing: 16) {
                // 1. Clean Floating Native iOS Paging Stage (Zero Outer Gray Box, Viscous Small <-> Wide Morph!)
                TabView(selection: $selectedKind) {
                    ForEach(HomeSmartWidgetKind.allCases) { kind in
                        let isSquarePreview = (selectedSize == .small)
                        let previewHeight: CGFloat = isSquarePreview ? 168 : 166

                        ZStack {
                            liveWidgetPreview(kind: kind, isSquare: isSquarePreview, tokens: t, lang: lang)
                                .padding(16)
                                .frame(
                                    width: isSquarePreview ? 168 : nil,
                                    height: previewHeight,
                                    alignment: .topLeading
                                )
                                .frame(maxWidth: isSquarePreview ? 168 : .infinity, alignment: .leading)
                                .clipped()
                                .background(
                                    HomeWidgetAtmosphericBackdrop(
                                        kind: kind,
                                        tokens: t,
                                        isDark: isDark,
                                        isSquare: isSquarePreview,
                                        presetID: store.prayerCityPresetID,
                                        allowInSheetPreview: true
                                    )
                                )
                                .frame(width: isSquarePreview ? 168 : nil, height: previewHeight)
                                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                                .shadow(color: Color.black.opacity(isDark ? 0.34 : 0.11), radius: 16, x: 0, y: 7)
                                .padding(.horizontal, isSquarePreview ? 0 : 12)
                                .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                                .onTapGesture {
                                    QuranHaptics.selection()
                                    let nextSize: HomeWidgetSize = (selectedSize == .small) ? .medium : .small
                                    withAnimation(kenyalSpring) {
                                        selectedSize = nextSize
                                        if store.homeWidgetSlots.contains(where: { $0.kind == kind }) {
                                            store.addHomeWidget(kind: kind, size: nextSize)
                                        }
                                    }
                                }
                                .animation(kenyalSpring, value: selectedSize)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .tag(kind)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 196)
                .onChange(of: selectedKind) { _, nextKind in
                    QuranHaptics.selection()
                    withAnimation(kenyalSpring) {
                        if let placed = store.homeWidgetSlots.first(where: { $0.kind == nextKind }) {
                            selectedSize = placed.size
                        } else if selectedKind == .dailyVerse && selectedSize == .small {
                            selectedSize = .medium
                        }
                    }
                }

                // 2. Minimalist Centered Widget Title + Interactive Kenyal Liquid Page Dots
                VStack(spacing: 10) {
                    Text(selectedKind.title(for: lang, isRamadan: inRamadan))
                        .id("wtitle-\(selectedKind.rawValue)")
                        .font(.system(size: 16, weight: .semibold))
                        .tracking(-0.25)
                        .foregroundStyle(t.primaryInk)
                        .transition(.blurReplace)
                        .animation(kenyalSpring, value: selectedKind)

                    HStack(spacing: 7) {
                        ForEach(HomeSmartWidgetKind.allCases) { kind in
                            let active = (selectedKind == kind)
                            let added = store.homeWidgetSlots.contains(where: { $0.kind == kind })
                            Button {
                                guard selectedKind != kind else { return }
                                withAnimation(kenyalSpring) {
                                    selectedKind = kind
                                }
                            } label: {
                                Capsule(style: .continuous)
                                    .fill(
                                        active
                                            ? t.accent
                                            : (added ? t.accent.opacity(0.45) : t.primaryInk.opacity(isDark ? 0.22 : 0.16))
                                    )
                                    .frame(width: active ? 18 : 6, height: 6)
                                    .animation(kenyalSpring, value: selectedKind)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 20)
                }

                // 3. Compact Native Kenyal Dual-Pill Row: [ Small | Wide ] + [ + Add / Added ]
                QuranGlassCluster(spacing: 10) {
                    HStack(spacing: 10) {
                        QuranSegmentedPillTrack {
                            ForEach(HomeWidgetSize.allCases) { sz in
                                let active = (selectedSize == sz)
                                Button {
                                    guard selectedSize != sz else { return }
                                    QuranHaptics.selection()
                                    withAnimation(kenyalSpring) {
                                        selectedSize = sz
                                        if existingSlot != nil {
                                            store.addHomeWidget(kind: selectedKind, size: sz)
                                        }
                                    }
                                } label: {
                                    Text(sz.shortTitle(for: lang))
                                        .font(.system(size: 13, weight: active ? .semibold : .medium))
                                        .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 36)
                                        .modifier(ActiveGlassPillModifier(isActive: active, id: "widgetGallerySize", namespace: sizeNamespace))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .frame(maxWidth: 158)

                        Button {
                            QuranHaptics.medium()
                            withAnimation(kenyalSpring) {
                                actionPulse = true
                                if let placed = existingSlot {
                                    store.removeHomeWidget(id: placed.id)
                                } else {
                                    store.addHomeWidget(kind: selectedKind, size: selectedSize)
                                }
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                withAnimation(kenyalSpring) {
                                    actionPulse = false
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: isPlaced ? "checkmark" : "plus")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .contentTransition(.symbolEffect(.replace))

                                Text(
                                    isPlaced
                                        ? L.m(lang, en: "Added", id: "Terpasang", nl: "Toegevoegd", fr: "Ajouté", de: "Hinzugefügt", zh: "已添加", ja: "追加済み")
                                        : L.m(lang, en: "Add", id: "Tambah", nl: "Voeg toe", fr: "Ajouter", de: "Hinzufügen", zh: "添加", ja: "追加")
                                )
                                .font(.system(size: 14, weight: .semibold))
                                .lineLimit(1)
                            }
                            .foregroundStyle(isPlaced ? t.accent : t.primaryButtonLabel)
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isPlaced ? t.accent.opacity(isDark ? 0.18 : 0.13) : t.accent)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(isPlaced ? t.accent.opacity(0.32) : Color.clear, lineWidth: 0.9)
                            )
                            .scaleEffect(actionPulse ? 0.95 : 1.0)
                            .contentShape(Capsule(style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .matchedGeometryEffect(id: "widgetAddActionPill", in: actionMorphNamespace)
                    }
                }
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 14)
        }
        .onAppear {
            if let firstUnplaced = HomeSmartWidgetKind.allCases.first(where: { k in !store.homeWidgetSlots.contains(where: { $0.kind == k }) }) {
                selectedKind = firstUnplaced
                selectedSize = (firstUnplaced == .dailyVerse) ? .medium : .small
            } else if let first = store.homeWidgetSlots.first {
                selectedKind = first.kind
                selectedSize = first.size
            }
        }
    }

    @ViewBuilder
    private func liveWidgetPreview(
        kind: HomeSmartWidgetKind,
        isSquare: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let snap = QuranPrayerCalculator.snapshot(presetID: store.prayerCityPresetID)
        switch kind {
        case .prayerSky:
            let skyGold = Color(red: 1.00, green: 0.90, blue: 0.66)
            VStack(alignment: .leading, spacing: 4) {
                Text(snap.preset.cityName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.82))
                    .padding(.trailing, 54)
                Spacer(minLength: 4)
                Text(snap.nextPrayer.kind.title(for: lang))
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(skyGold)
                Text(snap.formattedTime(snap.nextPrayer.time))
                    .font(.system(size: isSquare ? 28 : 26, weight: .bold).monospacedDigit())
                    .tracking(-0.8)
                    .foregroundStyle(.white)
                Text(snap.formattedCountdown)
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Color.white.opacity(0.82))
            }
            .shadow(color: Color.black.opacity(0.36), radius: 4, x: 0, y: 1.5)

        case .lunarStreak:
            let days = store.streakDays
            let phaseName = QuranHomeView.streakLunarPhaseName(days: days, lang: lang)
            let lunarGold = Color(red: 1.00, green: 0.92, blue: 0.72)
            VStack(alignment: .leading, spacing: 3) {
                Text(L.m(lang, en: "Lunar Streak", id: "Streak Bulan", ms: "Streak Bulan"))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.80))
                    .padding(.trailing, 54)
                Spacer(minLength: 4)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(days)")
                        .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                        .tracking(-0.8)
                        .foregroundStyle(.white)
                    Text(L.daysUnit(lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.82))
                }
                Text(phaseName)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(lunarGold)
                    .lineLimit(1)
            }
            .shadow(color: Color.black.opacity(0.38), radius: 4, x: 0, y: 1.5)

        case .celestialLastRead:
            let sNum = store.lastRead?.surahNumber ?? 1
            let aNum = store.lastRead?.ayahNumber ?? 1
            let pNum = store.lastRead?.page ?? 1
            let s = repository.surah(sNum)
            let zone = QuranSurahAtmosphereBackground.adaptiveZoneContrast(surahNumber: sNum, isDark: isDark, tokens: t)
            VStack(alignment: .leading, spacing: 3) {
                Text(L.lastRead(lang))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(zone.eyebrowInk)
                    .shadow(color: zone.eyebrowShadow, radius: 3, x: 0, y: 1)
                    .padding(.trailing, 52)
                Spacer(minLength: 4)
                Text(s?.name ?? "Al-Fatihah")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(zone.titleInk)
                    .shadow(color: zone.midLeftShadow, radius: 3, x: 0, y: 1)
                    .lineLimit(1)
                Text("\(L.verse(lang)) \(aNum) · \(L.pageShort(lang)) \(pNum)")
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(zone.bottomDetailInk)
                    .shadow(color: zone.bottomDetailShadow, radius: 3, x: 0, y: 1)
            }

        case .dailyVerse:
            let ref = QuranDailyMuslimLibrary.verseOfTheDay()
            let s = repository.surah(ref.surah)
            let a = repository.ayah(surah: ref.surah, ayah: ref.ayah)
            let surahTitle = store.isTranslationOnlyActive ? (s?.meaning(for: lang) ?? "Al-Fatihah") : (s?.name ?? "Al-Fatihah")
            let zone = QuranSurahAtmosphereBackground.adaptiveZoneContrast(surahNumber: ref.surah, isDark: isDark, tokens: t)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Text(isSquare ? "\(s?.number ?? 1):\(a?.number ?? 1)" : "\(surahTitle) · \(s?.number ?? 1):\(a?.number ?? 1)")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(zone.actionLabelInk)
                        .padding(.horizontal, 8)
                        .frame(height: 21)
                        .background(zone.actionPlatterFill, in: Capsule())
                        .lineLimit(1)
                    Spacer()
                }
                .padding(.trailing, 46)
                Spacer(minLength: 6)
                if let a {
                    VStack(alignment: .leading, spacing: 5) {
                        QuranArabicText(
                            text: a.arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: isSquare ? 16.5 : 18),
                            color: zone.arabicCalligraphyInk,
                            lineSpacing: 2.2,
                            lineLimit: 2
                        )
                        .shadow(color: zone.arabicShadow, radius: 3, x: 0, y: 1)
                        Text(a.translation(for: lang))
                            .font(.system(size: isSquare ? 11 : 12, weight: .medium))
                            .foregroundStyle(zone.titleInk.opacity(0.92))
                            .shadow(color: zone.midLeftShadow, radius: 3, x: 0, y: 1)
                            .lineLimit(2)
                            .lineSpacing(1.8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                Spacer(minLength: 2)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

        case .hijriHorizon:
            let hComps = store.hijriComponents(for: Date())
            let hDay = store.hijriDayNumber()
            let hMonth = QuranStore.canonicalHijriMonthName(hComps.month ?? 1, short: isSquare, language: lang)
            let desertGold = Color(red: 1.00, green: 0.89, blue: 0.65)
            VStack(alignment: .leading, spacing: 3) {
                Text(L.hijriYearFormatted(lang, hComps.year ?? 1448))
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Color.white.opacity(0.80))
                    .padding(.trailing, 54)
                Spacer(minLength: 4)
                Text("\(hDay)")
                    .font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit())
                    .tracking(-0.9)
                    .foregroundStyle(.white)
                Text(hMonth)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(desertGold)
                    .lineLimit(1)
            }
            .shadow(color: Color.black.opacity(0.38), radius: 4, x: 0, y: 1.5)

        case .tasbihSanctuary:
            let aquaGold = Color(red: 0.98, green: 0.91, blue: 0.70)
            VStack(alignment: .leading, spacing: 3) {
                Text(L.tasbihTitle(lang))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.82))
                    .padding(.trailing, 54)
                Spacer(minLength: 4)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(store.tasbihCount)")
                        .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                        .tracking(-0.8)
                        .foregroundStyle(.white)
                    Text("/33")
                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(aquaGold)
                }
                Text(L.m(lang, en: "Tap anywhere", id: "Ketuk hitung", ms: "Ketik kira"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.82))
            }
            .shadow(color: Color.black.opacity(0.38), radius: 4, x: 0, y: 1.5)

        case .adhkar:
            let rec = AdhkarCategory.recommendedForCurrentHour()
            let items = QuranDailyMuslimLibrary.entries(for: rec)
            let done = items.filter { (store.adhkarCountsToday[$0.id] ?? 0) >= $0.targetCount }.count
            let sceneSurah = QuranHomeView.canonicalNatureSurah(for: .adhkar, lastSurah: 1)
            let zone = QuranSurahAtmosphereBackground.adaptiveZoneContrast(surahNumber: sceneSurah, isDark: isDark, tokens: t)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("\(done)/\(items.count)")
                        .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                        .foregroundStyle(zone.actionLabelInk)
                        .padding(.horizontal, 8)
                        .frame(height: 21)
                        .background(zone.actionPlatterFill, in: Capsule())
                    Spacer()
                }
                .padding(.trailing, 46)
                Spacer(minLength: 0)
                Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                    .font(store.arabicFontChoice.swiftUIFont(size: 15.5))
                    .foregroundStyle(zone.arabicCalligraphyInk)
                    .shadow(color: zone.arabicShadow, radius: 3, x: 0, y: 1)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .rightToLeft)
                Text(rec.title(for: lang))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(zone.titleInk)
                    .shadow(color: zone.midLeftShadow, radius: 3, x: 0, y: 1)
                Text("\(L.adhkarTitle(lang)) · \(L.tasbihTitle(lang)) \(store.tasbihCount)")
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(zone.bottomDetailInk)
                    .shadow(color: zone.bottomDetailShadow, radius: 3, x: 0, y: 1)
            }

        case .fasting:
            let skyGold = Color(red: 1.00, green: 0.90, blue: 0.66)
            VStack(alignment: .leading, spacing: 5) {
                Text(store.isHijriRamadan() ? L.ramadanTitle(lang) : L.m(lang, en: "Sunnah Fast", id: "Puasa Sunnah", nl: "Sunnah-vasten", fr: "Jeûne sounnah", de: "Sunnah-Fasten", zh: "圣行斋戒", ja: "スンナ断食"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(skyGold)
                    .padding(.trailing, 54)
                Spacer(minLength: 4)
                Text(snap.formattedTime(snap.maghribTime))
                    .font(.system(size: 27, weight: .bold).monospacedDigit())
                    .tracking(-0.8)
                    .foregroundStyle(.white)
                Text("\(L.imsakLabel(lang)) \(snap.formattedTime(snap.imsakTime)) · \(L.maghribLabel(lang))")
                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Color.white.opacity(0.82))
            }
            .shadow(color: Color.black.opacity(0.36), radius: 4, x: 0, y: 1.5)

        case .qibla:
            QuranLiveInAppQiblaWidgetView(
                isSquare: isSquare,
                tokens: t,
                lang: lang,
                presetID: store.prayerCityPresetID,
                timeZone: .current
            )

        case .khatam:
            let todayDone = store.readPagesToday.count
            let goal = max(1, store.dailyPageGoal)
            let zone = QuranSurahAtmosphereBackground.adaptiveZoneContrast(surahNumber: 18, isDark: isDark, tokens: t)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(store.khatamPercentText)
                        .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                        .foregroundStyle(zone.actionLabelInk)
                        .padding(.horizontal, 8)
                        .frame(height: 21)
                        .background(zone.actionPlatterFill, in: Capsule())
                    Spacer()
                }
                Spacer(minLength: 0)
                Text("\(todayDone) / \(goal) \(L.pagesUnit(lang))")
                    .font(.system(size: 18, weight: .bold).monospacedDigit())
                    .foregroundStyle(zone.titleInk)
                    .shadow(color: zone.midLeftShadow, radius: 3, x: 0, y: 1)
                Text("\(store.readPagesAllTime.count) / 604 \(L.pagesUnit(lang))")
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(zone.bottomDetailInk)
                    .shadow(color: zone.bottomDetailShadow, radius: 3, x: 0, y: 1)
            }
        }
    }
}

// MARK: - 4. Upgraded iPhone Home Screen Widgets Showcase Drawer (Zero Subtitle, Spacious Gallery!)

struct HomeScreenWidgetsGuideSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let snap = QuranPrayerCalculator.snapshot(presetID: store.prayerCityPresetID)
        let dailyRef = QuranDailyMuslimLibrary.verseOfTheDay()
        let surah = repository.surah(dailyRef.surah)
        let ayah = repository.ayah(surah: dailyRef.surah, ayah: dailyRef.ayah)
        let obligatoryKinds: [PrayerKind] = [.fajr, .dhuhr, .asr, .maghrib, .isha]

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.m(lang, en: "iPhone Widgets", id: "Widget iPhone", nl: "iPhone-widgets", fr: "Widgets iPhone", de: "iPhone-Widgets", zh: "iPhone 桌面小组件", ja: "iPhone ウィジェット"),
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 15) {
                // Horizontal Interactive Widget Gallery Carousel (Astronomical Sun & Real Selenographic Moon + Archival Paper Variations!)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        // 1. Astronomical Giant Sun & Moon Prayer Sky Widget
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(snap.preset.cityName)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(Color.white.opacity(0.82))
                                    .lineLimit(1)
                                Spacer()
                                Image(systemName: "circle")
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(Color.white.opacity(0.75))
                            }
                            Spacer(minLength: 4)
                            Text(snap.nextPrayer.kind.title(for: lang))
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(Color(red: 1.0, green: 0.90, blue: 0.66))
                            Text(snap.formattedTime(snap.nextPrayer.time))
                                .font(.system(size: 26, weight: .bold).monospacedDigit())
                                .tracking(-0.8)
                                .foregroundStyle(Color.white)
                            Capsule()
                                .fill(Color.white.opacity(0.20))
                                .frame(height: 3.5)
                                .overlay(alignment: .leading) {
                                    Capsule()
                                        .fill(Color(red: 1.0, green: 0.90, blue: 0.66))
                                        .frame(width: 64, height: 3.5)
                                }
                                .padding(.top, 3)
                        }
                        .shadow(color: Color.black.opacity(0.40), radius: 4, x: 0, y: 1.5)
                        .padding(15)
                        .frame(width: 144, height: 144, alignment: .leading)
                        .background {
                            ZStack {
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.07, green: 0.22, blue: 0.48),
                                        Color(red: 0.14, green: 0.36, blue: 0.64),
                                        Color(red: 0.26, green: 0.48, blue: 0.72)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                                if let sunCG = InAppWidgetPreviewCelestialTextures.solarPhotosphereImage {
                                    Image(decorative: sunCG, scale: 2.0)
                                        .resizable()
                                        .interpolation(.high)
                                        .frame(width: 108, height: 108)
                                        .offset(x: 34, y: -26)
                                }
                                LinearGradient(
                                    colors: [.clear, Color.black.opacity(0.32)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.75)
                        )

                        // 2. Giant Lunar Streak Selenographic Moon Widget Preview
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Streak")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.75))

                            Spacer(minLength: 4)

                            HStack(alignment: .firstTextBaseline, spacing: 3.5) {
                                Text("\(max(1, store.streakDays))")
                                    .font(.system(size: 28, weight: .bold).monospacedDigit())
                                    .tracking(-0.8)
                                    .foregroundStyle(Color.white)
                                Text(L.daysUnit(lang))
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(Color.white.opacity(0.78))
                            }

                            Text(L.m(lang, en: "Lunar Streak", id: "Streak Bulan", nl: "Maanreeks", fr: "Série lunaire", de: "Mondserie", zh: "月相连续", ja: "月相連続"))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color(red: 0.98, green: 0.90, blue: 0.70))
                        }
                        .shadow(color: Color.black.opacity(0.42), radius: 4, x: 0, y: 1.5)
                        .padding(15)
                        .frame(width: 144, height: 144, alignment: .leading)
                        .background {
                            ZStack {
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.032, green: 0.048, blue: 0.112),
                                        Color(red: 0.075, green: 0.114, blue: 0.218)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                if let moonCG = InAppWidgetPreviewCelestialTextures.gibbousMoonImage {
                                    Image(decorative: moonCG, scale: 2.0)
                                        .resizable()
                                        .interpolation(.high)
                                        .frame(width: 116, height: 116)
                                        .shadow(color: Color.white.opacity(0.24), radius: 12)
                                        .offset(x: 42, y: -36)
                                }
                                LinearGradient(
                                    colors: [.clear, Color.black.opacity(0.34)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
                        )

                        // 3. Interactive Tasbih Mineral Widget
                        VStack(spacing: 5) {
                            HStack {
                                Text("SubhanAllah")
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(t.secondaryInk)
                                Spacer()
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.system(size: 9.5, weight: .medium))
                                    .foregroundStyle(t.secondaryInk.opacity(0.65))
                            }
                            ZStack {
                                Circle().stroke(t.hairline, lineWidth: 3)
                                Circle()
                                    .trim(from: 0, to: 0.42)
                                    .stroke(t.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                Text("\(store.tasbihCount % 33)")
                                    .font(.system(size: 22, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.primaryInk)
                            }
                            .frame(width: 62, height: 62)
                            Text("سُبْحَانَ اللَّهِ")
                                .font(store.arabicFontChoice.swiftUIFont(size: 14))
                                .foregroundStyle(t.primaryInk.opacity(0.88))
                                .environment(\.layoutDirection, .rightToLeft)
                        }
                        .padding(14)
                        .frame(width: 144, height: 144)
                        .quranEditorialSurface(cornerRadius: 24)

                        // 4. Small Last Read & Khatam Archival Paper Widget
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(L.lastRead(lang))
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                                Spacer()
                                Text("+1")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .padding(.horizontal, 6.5)
                                    .frame(height: 18)
                                    .background(t.insetSurface, in: Capsule())
                            }
                            Spacer(minLength: 4)
                            Text(repository.surah(store.lastRead?.surahNumber ?? 1)?.name ?? "Al-Fatihah")
                                .font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)
                            Text("\(L.verse(lang)) \(store.lastRead?.ayahNumber ?? 1) · \(L.pageShort(lang)) \(store.lastRead?.page ?? 1)")
                                .font(.system(size: 10.5).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                            Text("\(store.readPagesToday.count)/\(store.dailyPageGoal) · \(store.khatamPercentText)")
                                .font(.system(size: 10, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }
                        .padding(15)
                        .frame(width: 144, height: 144, alignment: .leading)
                        .quranEditorialSurface(cornerRadius: 24)

                        // 5. Medium Daily Worship & Fasting Astronomical Horizon Widget
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(L.m(lang, en: "Daily Worship", id: "Ibadah Harian", nl: "Dagelijkse aanbidding", fr: "Adoration quotidienne", de: "Tägliche Gebete", zh: "每日功修", ja: "日々の礼拝"))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color.white)
                                Spacer()
                                Text(L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食"))
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(Color.white)
                                    .padding(.horizontal, 9)
                                    .frame(height: 22)
                                    .background(Color.white.opacity(0.16), in: Capsule())
                            }
                            HStack(spacing: 6) {
                                ForEach(obligatoryKinds) { pKind in
                                    let isFirst = (pKind == .fajr)
                                    VStack(spacing: 4) {
                                        Image(systemName: isFirst ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 13.5, weight: .medium))
                                            .foregroundStyle(isFirst ? Color(red: 0.44, green: 0.94, blue: 0.72) : Color.white.opacity(0.45))
                                        Text(pKind.shortLabel(for: lang))
                                            .font(.system(size: 9.5, weight: .medium))
                                            .foregroundStyle(Color.white.opacity(0.85))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.75)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 46)
                                    .background(Color.white.opacity(0.11), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                }
                            }
                            HStack {
                                Text("\(L.imsakLabel(lang)) \(snap.formattedTime(snap.imsakTime))")
                                Spacer()
                                Text("\(L.maghribLabel(lang)) \(snap.formattedTime(snap.maghribTime))")
                            }
                            .font(.system(size: 10, weight: .medium).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.75))
                        }
                        .padding(14)
                        .frame(width: 268, height: 144, alignment: .leading)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.10, green: 0.18, blue: 0.40),
                                    Color(red: 0.25, green: 0.26, blue: 0.48),
                                    Color(red: 0.56, green: 0.36, blue: 0.32)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.15), lineWidth: 0.75)
                        )

                        // 6. Small Hijri & Giant Selenographic Moon Phase Widget
                        let hComps = store.hijriComponents(for: Date())
                        let hMonthName = QuranStore.canonicalHijriMonthName(hComps.month ?? 1, short: false, language: lang)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(L.hijriYearFormatted(lang, hComps.year ?? 1448))
                                .font(.system(size: 10, weight: .semibold).monospacedDigit())
                                .foregroundStyle(Color.white.opacity(0.74))
                            Spacer(minLength: 4)
                            Text("\(store.hijriDayNumber())")
                                .font(.system(size: 32, weight: .bold).monospacedDigit())
                                .tracking(-1.0)
                                .foregroundStyle(Color.white)
                            Text(hMonthName)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.94))
                                .lineLimit(1)
                        }
                        .shadow(color: Color.black.opacity(0.42), radius: 4, x: 0, y: 1.5)
                        .padding(15)
                        .frame(width: 144, height: 144, alignment: .leading)
                        .background {
                            ZStack {
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.032, green: 0.048, blue: 0.112),
                                        Color(red: 0.088, green: 0.134, blue: 0.252)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                if let moonCG = InAppWidgetPreviewCelestialTextures.gibbousMoonImage {
                                    Image(decorative: moonCG, scale: 2.0)
                                        .resizable()
                                        .interpolation(.high)
                                        .frame(width: 118, height: 118)
                                        .shadow(color: Color.white.opacity(0.24), radius: 12)
                                        .offset(x: 42, y: -36)
                                }
                                LinearGradient(
                                    colors: [.clear, Color.black.opacity(0.34)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
                        )

                        // 7. Medium Per-Pixel Alpine Mirror-Lake & Celestial Daily Verse Widget Preview
                        if let surah, let ayah {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("\(surah.name) · \(surah.number):\(ayah.number)")
                                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(Color(red: 1.0, green: 0.90, blue: 0.68))
                                    .padding(.trailing, 76)
                                Spacer(minLength: 0)
                                QuranArabicText(
                                    text: ayah.arabic,
                                    font: store.arabicFontChoice.swiftUIFont(size: 18),
                                    color: .white,
                                    lineSpacing: 3.0,
                                    lineLimit: 2
                                )
                                Text(ayah.translation(for: lang))
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.86))
                                    .lineLimit(2)
                            }
                            .shadow(color: Color.black.opacity(0.44), radius: 4, x: 0, y: 1.5)
                            .padding(15)
                            .frame(width: 268, height: 144, alignment: .leading)
                            .background {
                                ZStack {
                                    QuranInAppCelestialSkyBackdrop(
                                        date: Date(),
                                        snapshot: snap,
                                        hijriDay: store.hijriDayNumber(),
                                        isSquare: false,
                                        horizonBiome: .mirrorFjordLake,
                                        allowInSheetPreview: true
                                    )
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            }
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.75)
                            )
                        }

                        // 8. Small Per-Pixel Wind-Rippled Desert Dunes & Starlit Reading Horizon Widget Preview
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L.lastRead(lang))
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(Color(red: 1.0, green: 0.89, blue: 0.64))
                                .padding(.trailing, 48)
                            Spacer(minLength: 4)
                            Text(repository.surah(store.lastRead?.surahNumber ?? 1)?.name ?? "Al-Fatihah")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            HStack {
                                Text("\(L.verse(lang)) \(store.lastRead?.ayahNumber ?? 1) · \(L.pageShort(lang)) \(store.lastRead?.page ?? 1)")
                                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(Color.white.opacity(0.84))
                                    .lineLimit(1)
                                Spacer(minLength: 2)
                                Text("+1")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 7)
                                    .frame(height: 19)
                                    .background(Color.white.opacity(0.18), in: Capsule())
                            }
                        }
                        .shadow(color: Color.black.opacity(0.42), radius: 4, x: 0, y: 1.5)
                        .padding(15)
                        .frame(width: 144, height: 144, alignment: .leading)
                        .background {
                            QuranInAppCelestialSkyBackdrop(
                                date: Date(),
                                snapshot: snap,
                                hijriDay: store.hijriDayNumber(),
                                isSquare: true,
                                horizonBiome: .desertDunes,
                                allowInSheetPreview: true
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.75)
                        )
                    }
                    .padding(.vertical, 2)
                }

                // Clean Native 3-Step Add Instructions
                VStack(spacing: 0) {
                    widgetStepRow(
                        icon: "hand.tap",
                        title: L.m(lang, en: "Hold Home Screen", id: "Tahan Layar Utama", nl: "Houd beginscherm vast", fr: "Maintenir l’écran d’accueil", de: "Home-Bildschirm halten", zh: "长按主屏幕空白处", ja: "ホーム画面を長押し"),
                        detail: L.m(lang, en: "Touch and hold an empty area until apps jiggle.", id: "Tekan dan tahan area kosong di Home Screen iPhone.", nl: "Houd een leeg gebied ingedrukt tot de apps bewegen.", fr: "Maintenez une zone vide jusqu’à ce que les icônes vibrent.", de: "Leeren Bereich gedrückt halten, bis die Apps wackeln.", zh: "按住主屏幕空白区域直至图标轻晃。", ja: "アプリアイコンが揺れるまで空白部分を長押しします。"),
                        tokens: t
                    )
                    Divider().overlay(t.hairline).padding(.leading, 46)
                    widgetStepRow(
                        icon: "plus.circle",
                        title: L.m(lang, en: "Tap Edit → Add Widget", id: "Ketuk Edit → Tambah Widget", nl: "Tik op Wijzig → Voeg widget toe", fr: "Toucher Modifier → Ajouter un widget", de: "Auf Bearbeiten → Widget hinzufügen", zh: "轻点编辑 → 添加小组件", ja: "編集 → ウィジェットを追加"),
                        detail: L.m(lang, en: "Search Al-Qur'an in the iOS widget gallery.", id: "Cari Al-Qur'an di galeri widget iOS.", nl: "Zoek Al-Qur'an in de iOS-widgetgalerij.", fr: "Recherchez Al-Qur'an dans la galerie de widgets iOS.", de: "Suchen Sie Al-Qur'an in der iOS-Widget-Galerie.", zh: "在 iOS 小组件库中搜索 Al-Qur'an。", ja: "ウィジェットギャラリーで Al-Qur'an を検索します。"),
                        tokens: t
                    )
                    Divider().overlay(t.hairline).padding(.leading, 46)
                    widgetStepRow(
                        icon: "rectangle.3.group",
                        title: L.m(lang, en: "Pick Size & Place", id: "Pilih Ukuran & Pasang", nl: "Kies formaat & plaats", fr: "Choisir la taille & placer", de: "Größe wählen & platzieren", zh: "选择尺寸并放置", ja: "サイズを選んで配置"),
                        detail: L.m(lang, en: "Available for Small, Medium, and Lock Screen.", id: "Tersedia ukuran Kotak, Lebar, serta Lock Screen.", nl: "Beschikbaar voor Klein, Middel en Toegangsscherm.", fr: "Disponible en Petit, Moyen et Écran verrouillé.", de: "Verfügbar in Klein, Mittel und auf dem Sperrbildschirm.", zh: "支持小号、中号、大号及锁屏小组件。", ja: "小・中・大およびロック画面に対応しています。"),
                        tokens: t
                    )
                }
                .quranEditorialSurface(cornerRadius: 18)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
        }
        .onAppear {
            let sObj = repository.surah(store.lastRead?.surahNumber ?? 1)
            store.syncWidgetSharedDefaults(surahName: sObj?.name, surahArabic: sObj?.arabicName)
        }
    }

    private func widgetStepRow(icon: String, title: String, detail: String, tokens t: QuranThemeTokens) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(t.accent)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                Text(detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12.5)
    }
}

private enum InAppWidgetPreviewCelestialTextures {
    private static func hash2D(_ ix: Int, _ iy: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Double(n & 0x7fffffff) / Double(0x7fffffff)
    }

    private static func valueNoise(_ x: Double, _ y: Double) -> Double {
        let ix = Int(floor(x)), iy = Int(floor(y))
        let fx = x - floor(x), fy = y - floor(y)
        let ux = fx * fx * (3.0 - 2.0 * fx)
        let uy = fy * fy * (3.0 - 2.0 * fy)
        let a = hash2D(ix, iy), b = hash2D(ix + 1, iy)
        let c = hash2D(ix, iy + 1), d = hash2D(ix + 1, iy + 1)
        return (a * (1 - ux) + b * ux) * (1 - uy) + (c * (1 - ux) + d * ux) * uy
    }

    private static func fbm(_ x: Double, _ y: Double, octaves: Int = 4) -> Double {
        var sum = 0.0, amp = 0.5, freq = 1.0, norm = 0.0
        for _ in 0..<octaves {
            sum += amp * valueNoise(x * freq, y * freq)
            norm += amp; amp *= 0.5; freq *= 2.07
        }
        return sum / max(0.0001, norm)
    }

    static let solarPhotosphereImage: CGImage? = {
        let dim = 192
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)
        let invR = 2.0 / Double(dim)
        let discR = 0.44
        for py in 0..<dim {
            let ny = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Double(px) + 0.5) * invR - 1.0
                let r = hypot(nx, ny)
                if r >= 1.0 { continue }
                let idx = (py * dim + px) * 4
                var sr = 1.0, sg = 1.0, sb = 1.0, alpha = 0.0
                if r <= discR {
                    let u = r / discR
                    let mu = sqrt(max(0.0, 1.0 - u * u))
                    let core = pow(mu, 0.55)
                    sr = 1.0
                    sg = min(1.0, 0.995 * core + 0.91 * (1.0 - core))
                    sb = min(1.0, 0.980 * pow(mu, 0.80) + 0.70 * (1.0 - pow(mu, 0.80)))
                    alpha = u > 0.92 ? (1.0 - 0.08 * ((u - 0.92) / 0.08)) : 1.0
                } else {
                    let d = (r - discR) / (1.0 - discR)
                    let glow = min(0.92, (exp(-d * 5.6) * 0.86 + exp(-d * 2.35) * 0.30) * pow(max(0.0, 1.0 - d), 1.85))
                    sr = 1.0
                    sg = 0.92 * (1.0 - d * 0.16)
                    sb = max(0.20, 0.70 * (1.0 - d * 0.38))
                    alpha = glow
                }
                let aByte = UInt8(max(0, min(255, Int((alpha * 255.0).rounded()))))
                let af = Double(aByte) / 255.0
                pixels[idx + 0] = UInt8((sr * af * 255.0).rounded())
                pixels[idx + 1] = UInt8((sg * af * 255.0).rounded())
                pixels[idx + 2] = UInt8((sb * af * 255.0).rounded())
                pixels[idx + 3] = aByte
            }
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }()

    static let gibbousMoonImage: CGImage? = makeGibbousMoonImage()

    private static func makeGibbousMoonImage() -> CGImage? {
        let dim = 176
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)
        let maria: [(Double, Double, Double, Double, Double)] = [
            (33.0, -17.0, 21.0, 24.0, 0.44), (27.0, 18.0, 18.0, 20.0, 0.46), (9.0, 30.0, 18.0, 22.0, 0.45),
            (17.0, 58.0, 12.0, 14.0, 0.48), (18.0, -44.0, 28.0, 24.0, 0.42), (-20.0, -15.0, 18.0, 19.0, 0.39)
        ]
        let sunX: Double = 0.62
        let sunY: Double = -0.06
        let sunZ: Double = 0.78
        let invR: Double = 2.0 / Double(dim)
        for py in 0..<dim {
            let ny: Double = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx: Double = (Double(px) + 0.5) * invR - 1.0
                let r2: Double = nx * nx + ny * ny
                if r2 > 1.0 { continue }
                let idx = (py * dim + px) * 4
                let r: Double = sqrt(r2)
                let nz: Double = sqrt(max(0.0004, 1.0 - r2))
                let latDeg: Double = asin(max(-1.0, min(1.0, -ny))) * 180.0 / .pi
                let lonDeg: Double = atan2(nx, nz) * 180.0 / .pi
                let reg: Double = fbm(lonDeg * 0.16 + 11.0, latDeg * 0.16 + 5.0, octaves: 4)
                let c0: Double = fbm(lonDeg * 0.48 + 23.0, latDeg * 0.48 + 17.0, octaves: 4)
                let c1: Double = fbm((lonDeg + 0.9) * 0.48 + 23.0, latDeg * 0.48 + 17.0, octaves: 4)
                var alb: Double = 0.80 + 0.18 * reg + 0.24 * (c1 - c0)
                var mare: Double = 0.0
                for m in maria {
                    let dist: Double = hypot((latDeg - m.0) / m.2, (lonDeg - m.1) / m.3)
                    if dist < 1.32 {
                        let f: Double = max(0.0, min(1.0, (1.28 - dist) / 0.82))
                        let smoothF: Double = f * f * (3.0 - 2.0 * f)
                        mare += smoothF * m.4 * (1.0 - mare * 0.6)
                    }
                }
                alb = max(0.18, min(1.0, alb - min(0.56, mare) * 0.92))
                let bump: Double = (c1 - c0) * 0.26
                let dot: Double = nx * sunX + ny * sunY + nz * sunZ + bump
                let term: Double = max(0.0, min(1.0, (dot + 0.05) / 0.12))
                let smooth: Double = term * term * (3.0 - 2.0 * term)
                let mu0: Double = max(0.0, dot)
                let lommel: Double = (mu0 / max(0.001, mu0 + 0.46 * nz + 0.04)) * 1.52
                let lit: Double = alb * lommel * smooth
                let es: Double = alb * 0.08 * (1.0 - smooth)
                let edgeAA: Double = max(0.0, min(1.0, (1.0 - r) * Double(dim) * 0.52))
                let aByte = UInt8((edgeAA * 255.0).rounded())
                let af: Double = Double(aByte) / 255.0
                let rChan: Double = min(1.0, lit * 1.01 + es * 0.8) * af * 255.0
                let gChan: Double = min(1.0, lit * 0.99 + es * 0.9) * af * 255.0
                let bChan: Double = min(1.0, lit * 0.95 + es * 1.1) * af * 255.0
                pixels[idx + 0] = UInt8(rChan.rounded())
                pixels[idx + 1] = UInt8(gChan.rounded())
                pixels[idx + 2] = UInt8(bChan.rounded())
                pixels[idx + 3] = aByte
            }
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }
}
