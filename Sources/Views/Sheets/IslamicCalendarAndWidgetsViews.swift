import SwiftUI

// MARK: - 1. Clean Native Hijri Calendar & 1st-of-Ramadan Full Page (Zero Drawer, Editorial iOS 26 / 27 Layout!)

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
            case .chinese: return "伊历"
            case .japanese: return "ヒジュラ暦"
            default: return "H"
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
        let gregorianToday: String = {
            let df = DateFormatter()
            df.locale = Locale(identifier: lang.localeIdentifier)
            df.dateStyle = .full
            return df.string(from: Date())
        }()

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

                                Text(lang == .chinese || lang == .japanese ? "\(hSuffix) \(targetYear)" : "\(targetYear) \(hSuffix)")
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
        let f = DateFormatter()
        f.locale = Locale(identifier: lang.localeIdentifier)
        f.dateFormat = "EEEE"
        return f.string(from: date)
    }

    private func ramadanDayMonthLabel(for date: Date, lang: AppLanguage) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: lang.localeIdentifier)
        f.dateFormat = "d MMM"
        return f.string(from: date)
    }

    private func ramadanFullDateLabel(for date: Date, lang: AppLanguage) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: lang.localeIdentifier)
        f.dateFormat = "EEE, d MMM yyyy"
        return f.string(from: date)
    }
}

// MARK: - 2. Native iOS 26 Liquid Glass Special-Day Welcome Screen (Zero Top Badge, Zero X, Zero Icon Clutter!)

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

    @State private var revealTitle: Bool = false
    @State private var revealDetails: Bool = false
    @State private var isSlidingIn: Bool = false
    @State private var showBismillahInterlude: Bool = false
    @State private var breatheHorizon: Bool = false

    private var isDarkResolved: Bool {
        (store.appearanceMode.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let lang = store.language
        let isDark = isDarkResolved
        let occasionTheme = occasion.recommendedTheme
        let t = occasionTheme.previewTokens(isDark: isDark)
        let hijriStr = store.hijriDateString()

        ZStack {
            // Pure Native Theme Canvas
            QuranLiquidCanvas(readingFocus: false)

            // Distinct Natural Optical Horizon Landscape for Each of the 11 Islamic Occasions (0.0% Continuous CPU!)
            ZStack {
                Canvas { ctx, size in
                    let w = size.width
                    let h = size.height
                    guard w > 30, h > 30 else { return }

                    let sunU: Double
                    let seed: Double
                    let roughness: Double
                    let crease: Double
                    let isWaterScene: Bool
                    let isDesertScene: Bool
                    let showsHilal: Bool
                    let starCount: Int
                    let farTint: Color
                    let nearTint: Color

                    switch occasion {
                    case .jumuah:
                        sunU = 0.72; seed = 2.1; roughness = 0.56; crease = 0.10
                        isWaterScene = false; isDesertScene = false; showsHilal = false; starCount = 0
                        farTint = t.accent; nearTint = t.primaryInk
                    case .ramadan:
                        sunU = 0.76; seed = 3.7; roughness = 0.56; crease = 0.14
                        isWaterScene = false; isDesertScene = false; showsHilal = true; starCount = isDark ? 10 : 6
                        farTint = t.softGold; nearTint = t.primaryInk
                    case .laylatulQadr:
                        sunU = 0.50; seed = 5.9; roughness = 0.62; crease = 0.22
                        isWaterScene = true; isDesertScene = false; showsHilal = false; starCount = isDark ? 16 : 8
                        farTint = t.softGold; nearTint = isDark ? Color(red: 0.14, green: 0.22, blue: 0.38) : t.primaryInk
                    case .nuzululQuran:
                        sunU = 0.68; seed = 7.3; roughness = 0.80; crease = 0.46
                        isWaterScene = false; isDesertScene = false; showsHilal = true; starCount = isDark ? 14 : 7
                        farTint = t.softGold; nearTint = t.primaryInk
                    case .eidAlFitr:
                        sunU = 0.64; seed = 9.1; roughness = 0.52; crease = 0.08
                        isWaterScene = false; isDesertScene = false; showsHilal = false; starCount = 0
                        farTint = t.accent; nearTint = t.primaryInk
                    case .dayOfArafah:
                        sunU = 0.30; seed = 11.4; roughness = 0.28; crease = 0.28
                        isWaterScene = false; isDesertScene = true; showsHilal = false; starCount = 0
                        farTint = t.softGold; nearTint = t.accent
                    case .eidAlAdha:
                        sunU = 0.70; seed = 13.8; roughness = 0.64; crease = 0.20
                        isWaterScene = false; isDesertScene = false; showsHilal = false; starCount = 0
                        farTint = t.softGold; nearTint = t.accent
                    case .islamicNewYear:
                        sunU = 0.74; seed = 15.2; roughness = 0.42; crease = 0.18
                        isWaterScene = false; isDesertScene = true; showsHilal = true; starCount = isDark ? 12 : 6
                        farTint = t.accent; nearTint = t.primaryInk
                    case .dayOfAshura:
                        sunU = 0.62; seed = 17.6; roughness = 0.46; crease = 0.06
                        isWaterScene = true; isDesertScene = false; showsHilal = false; starCount = 0
                        farTint = t.accent; nearTint = t.primaryInk
                    case .mawlidNabi:
                        sunU = 0.56; seed = 19.3; roughness = 0.50; crease = 0.08
                        isWaterScene = false; isDesertScene = false; showsHilal = false; starCount = 0
                        farTint = t.accent; nearTint = t.softGold
                    case .israMiraj:
                        sunU = 0.52; seed = 21.7; roughness = 0.68; crease = 0.28
                        isWaterScene = false; isDesertScene = false; showsHilal = false; starCount = isDark ? 18 : 9
                        farTint = Color(red: 0.48, green: 0.62, blue: 0.88); nearTint = t.primaryInk
                    }

                    // 1. Soft atmospheric horizon glow rising from lower third
                    let horizonCenter = CGPoint(x: w * CGFloat(sunU), y: h * 0.86)
                    let horizonR = max(w, h) * 0.68
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: horizonCenter.x - horizonR, y: horizonCenter.y - horizonR * 0.65, width: horizonR * 2, height: horizonR * 1.3)),
                        with: .radialGradient(
                            Gradient(colors: [
                                t.softGold.opacity(isDark ? 0.16 : 0.13),
                                t.accent.opacity(isDark ? 0.06 : 0.05),
                                Color.clear
                            ]),
                            center: horizonCenter,
                            startRadius: 8,
                            endRadius: horizonR
                        )
                    )

                    // 2. Subtle high-altitude sky depth + pinpoint stars + optional razor-thin astronomical Hilal
                    if starCount > 0 {
                        if isDark {
                            let skyR = max(w, h) * 0.56
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: w * CGFloat(sunU) - skyR, y: h * 0.14 - skyR * 0.6, width: skyR * 2, height: skyR * 1.2)),
                                with: .radialGradient(
                                    Gradient(colors: [
                                        Color(red: 0.14, green: 0.25, blue: 0.48).opacity(0.20),
                                        .clear
                                    ]),
                                    center: CGPoint(x: w * CGFloat(sunU), y: h * 0.14),
                                    startRadius: 6,
                                    endRadius: skyR
                                )
                            )
                        }

                        QuranHorizonOptics.drawPinpointStars(
                            ctx: &ctx,
                            w: w,
                            h: h,
                            seed: seed,
                            color: isDark ? Color(red: 0.96, green: 0.95, blue: 0.91) : t.primaryInk.opacity(0.45),
                            count: starCount,
                            maxYFrac: 0.38,
                            baseAlpha: isDark ? 0.66 : 0.22
                        )
                    }

                    if showsHilal {
                        QuranHorizonOptics.drawAstronomicalHilal(
                            ctx: &ctx,
                            center: CGPoint(x: w * 0.76, y: h * 0.16),
                            radius: 16,
                            tiltRadians: -0.52,
                            litColor: isDark ? Color(red: 0.97, green: 0.93, blue: 0.83) : t.softGold.opacity(0.86),
                            earthshineOpacity: isDark ? 0.035 : 0.02,
                            haloOpacity: isDark ? 0.20 : 0.14
                        )
                    }

                    // 3. Occasion-specific natural horizon silhouette along bottom 22% (zero clip-art!)
                    if isWaterScene {
                        let farPts = QuranHorizonOptics.sampleRidgePoints(w: w, h: h, baseYFrac: 0.82, amplitudeFrac: 0.032, seed: seed, roughness: roughness, crease: crease)
                        ctx.fill(
                            QuranHorizonOptics.closedTerrainPolygon(from: farPts, w: w, h: h),
                            with: .linearGradient(
                                Gradient(colors: [farTint.opacity(isDark ? 0.14 : 0.09), .clear]),
                                startPoint: CGPoint(x: w * 0.5, y: h * 0.78),
                                endPoint: CGPoint(x: w * 0.5, y: h * 0.88)
                            )
                        )
                        let wy = h * 0.84
                        ctx.fill(
                            Path(CGRect(x: 0, y: wy, width: w, height: h - wy + 2)),
                            with: .linearGradient(
                                Gradient(colors: [t.softGold.opacity(isDark ? 0.12 : 0.10), nearTint.opacity(isDark ? 0.16 : 0.06)]),
                                startPoint: CGPoint(x: w * 0.5, y: wy),
                                endPoint: CGPoint(x: w * 0.5, y: h)
                            )
                        )
                        let gx = w * CGFloat(sunU)
                        for i in 0..<5 {
                            let u = Double(i) / 4.0
                            let sy = wy + (h - wy) * CGFloat(0.14 + u * u * 0.72)
                            let hw = w * CGFloat(0.03 + u * 0.08)
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: gx - hw, y: sy, width: hw * 2, height: 1.0)),
                                with: .color(Color.white.opacity((isDark ? 0.16 : 0.28) * (1.0 - u * 0.5)))
                            )
                        }
                    } else if isDesertScene {
                        for (idx, by) in [CGFloat(0.84), CGFloat(0.89)].enumerated() {
                            let pts = QuranHorizonOptics.sampleRidgePoints(w: w, h: h, baseYFrac: by, amplitudeFrac: idx == 0 ? 0.044 : 0.034, seed: seed + Double(idx) * 2.6, roughness: roughness, crease: crease)
                            ctx.fill(
                                QuranHorizonOptics.closedTerrainPolygon(from: pts, w: w, h: h),
                                with: .linearGradient(
                                    Gradient(stops: [
                                        .init(color: nearTint.opacity(isDark ? 0.14 : 0.08), location: 0.0),
                                        .init(color: farTint.opacity(isDark ? 0.16 : 0.11), location: sunU)
                                    ]),
                                    startPoint: CGPoint(x: 0, y: h * by),
                                    endPoint: CGPoint(x: w, y: h)
                                )
                            )
                            ctx.stroke(
                                QuranHorizonOptics.smoothOpenContour(from: pts),
                                with: .color(t.softGold.opacity(isDark ? 0.18 : 0.16)),
                                style: StrokeStyle(lineWidth: 0.65, lineCap: .round)
                            )
                        }
                    } else {
                        let farPts = QuranHorizonOptics.sampleRidgePoints(
                            w: w, h: h, baseYFrac: 0.84, amplitudeFrac: 0.050, seed: seed, roughness: roughness, crease: crease
                        )
                        ctx.fill(
                            QuranHorizonOptics.closedTerrainPolygon(from: farPts, w: w, h: h),
                            with: .linearGradient(
                                Gradient(stops: [
                                    .init(color: farTint.opacity(isDark ? 0.14 : 0.10), location: 0.0),
                                    .init(color: t.canvas.opacity(0.0), location: 1.0)
                                ]),
                                startPoint: CGPoint(x: w * 0.5, y: h * 0.78),
                                endPoint: CGPoint(x: w * 0.5, y: h)
                            )
                        )
                        let nearPts = QuranHorizonOptics.sampleRidgePoints(
                            w: w, h: h, baseYFrac: 0.89, amplitudeFrac: 0.036, seed: seed + 3.4, roughness: max(0.38, roughness - 0.1), crease: max(0.0, crease - 0.1)
                        )
                        ctx.fill(
                            QuranHorizonOptics.closedTerrainPolygon(from: nearPts, w: w, h: h),
                            with: .linearGradient(
                                Gradient(stops: [
                                    .init(color: nearTint.opacity(isDark ? 0.10 : 0.05), location: 0.0),
                                    .init(color: nearTint.opacity(isDark ? 0.04 : 0.02), location: 1.0)
                                ]),
                                startPoint: CGPoint(x: w * 0.5, y: h * 0.84),
                                endPoint: CGPoint(x: w * 0.5, y: h)
                            )
                        )
                        ctx.stroke(
                            QuranHorizonOptics.smoothOpenContour(from: farPts),
                            with: .color(t.softGold.opacity(isDark ? 0.16 : 0.14)),
                            style: StrokeStyle(lineWidth: 0.65, lineCap: .round)
                        )
                    }
                }

                // Gentle CoreAnimation horizon breath (0.0% App CPU)
                GeometryReader { geo in
                    let r = max(geo.size.width * 0.85, geo.size.height * 0.45)
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    t.softGold.opacity(isDark ? 0.12 : 0.09),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 8,
                                endRadius: r * 0.5
                            )
                        )
                        .frame(width: r, height: r)
                        .position(x: geo.size.width * 0.5, y: geo.size.height * 0.86)
                        .scaleEffect(breatheHorizon ? 1.08 : 0.94)
                        .opacity(breatheHorizon ? 0.90 : 0.52)
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 20) {
                Spacer(minLength: 48)

                // Authentic DecoType Diwan Thuluth Calligraphy Centerpiece
                VStack(spacing: 14) {
                    if !occasion.showsHilalAdjuster {
                        Text(hijriStr)
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .tracking(0.6)
                            .foregroundStyle(t.secondaryInk.opacity(0.86))
                    }

                    QuranOccasionCalligraphyView(
                        occasion: occasion,
                        color: t.primaryInk,
                        gradientColors: isDark
                            ? [t.primaryInk, t.softGold.opacity(0.92), t.primaryInk]
                            : [t.primaryInk, t.primaryInk.opacity(0.86)]
                    )
                    .frame(maxWidth: 236, maxHeight: 84)
                    .shadow(color: t.softGold.opacity(isDark ? 0.16 : 0.06), radius: 14, x: 0, y: 3)
                    .accessibilityLabel(occasion.arabicCalligraphy)
                    .opacity(revealTitle ? 1 : 0)
                    .scaleEffect(revealTitle ? 1.0 : 0.94)
                    .blur(radius: revealTitle ? 0 : 8)

                    Text(occasion.headline(for: lang))
                        .font(.system(size: 16.5, weight: .semibold))
                        .tracking(-0.25)
                        .foregroundStyle(t.primaryInk)
                        .multilineTextAlignment(.center)

                    Text(occasion.message(for: lang, hijriDate: hijriStr))
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4.0)
                        .frame(maxWidth: 296)
                }
                .opacity(revealDetails && !isSlidingIn ? 1 : 0)
                .offset(y: revealDetails ? 0 : 10)

                Spacer()

                VStack(spacing: 16) {
                    // Minimalist Symmetrical Hilal Date Stepper Pill (Ramadan Only)
                    if occasion.showsHilalAdjuster {
                        HStack(spacing: 14) {
                            Button {
                                guard store.hijriDayOffset > -2 else { return }
                                QuranHaptics.selection()
                                store.hijriDayOffset -= 1
                            } label: {
                                Text("−")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(store.hijriDayOffset > -2 ? t.primaryInk : t.secondaryInk.opacity(0.35))
                                    .frame(width: 26, height: 26)
                                    .background(t.insetSurface.opacity(isDark ? 0.85 : 0.92), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(store.hijriDayOffset <= -2)
                            .accessibilityLabel(L.m(lang, en: "Previous day", id: "Mundur 1 hari", nl: "Vorige dag", fr: "Jour précédent", de: "Vorheriger Tag", zh: "减一天", ja: "前日"))

                            Text(hijriStr)
                                .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)
                                .contentTransition(.numericText())

                            Button {
                                guard store.hijriDayOffset < 2 else { return }
                                QuranHaptics.selection()
                                store.hijriDayOffset += 1
                            } label: {
                                Text("+")
                                    .font(.system(size: 14.5, weight: .medium))
                                    .foregroundStyle(store.hijriDayOffset < 2 ? t.primaryInk : t.secondaryInk.opacity(0.35))
                                    .frame(width: 26, height: 26)
                                    .background(t.insetSurface.opacity(isDark ? 0.85 : 0.92), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(store.hijriDayOffset >= 2)
                            .accessibilityLabel(L.m(lang, en: "Next day", id: "Maju 1 hari", nl: "Volgende dag", fr: "Jour suivant", de: "Nächster Tag", zh: "加一天", ja: "翌日"))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .quranGlassCapsule(interactive: true)
                    }

                    // Native Liquid Glass Slide Control (Reveals localized Bismillah then enters app / suggested Surah!)
                    QuranLiquidSlideControl(
                        title: occasion.slideTitle(for: lang),
                        labelColor: t.secondaryInk,
                        shimmerColor: t.primaryInk,
                        knobFill: isDark ? Color.white.opacity(0.95) : Color.white,
                        knobIconColor: isDark ? Color(white: 0.10) : t.primaryInk,
                        progressFill: t.accent.opacity(0.12)
                    ) {
                        guard !isSlidingIn else { return }
                        withAnimation(.easeInOut(duration: 0.28)) {
                            isSlidingIn = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
                            withAnimation(.spring(duration: 0.58, bounce: 0.0)) {
                                showBismillahInterlude = true
                            }
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.38) {
                            onDismiss()
                            if let suggested = occasion.suggestedReading {
                                let targetAyah: Int
                                if occasion == .jumuah {
                                    targetAyah = store.recentPositions.first(where: { $0.surahNumber == suggested.surah })?.ayahNumber ?? suggested.ayah
                                } else {
                                    targetAyah = suggested.ayah
                                }
                                let page = repository.ayah(surah: suggested.surah, ayah: targetAyah)?.page
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                                    store.openSurah(suggested.surah, ayah: targetAyah, page: page)
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 28)
                .opacity(revealDetails && !isSlidingIn ? 1 : 0)
            }
            .padding(.horizontal, 26)
            .allowsHitTesting(!isSlidingIn)

            if showBismillahInterlude {
                Text(L.startBismillahTranslated(store.language))
                    .font(.system(size: 16, weight: .regular))
                    .tracking(0.1)
                    .lineSpacing(4.5)
                    .foregroundStyle(t.primaryInk.opacity(isDark ? 0.94 : 0.88))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 292)
                    .padding(.horizontal, 28)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)).combined(with: AnyTransition(.blurReplace)))
                    .allowsHitTesting(false)
            }
        }
        .quranThemeRoot(occasionTheme, appearance: store.appearanceMode)
        .onAppear {
            withAnimation(.easeInOut(duration: 8.5).repeatForever(autoreverses: true)) {
                breatheHorizon = true
            }
            withAnimation(.spring(duration: 0.72, bounce: 0.0).delay(0.08)) {
                revealTitle = true
            }
            withAnimation(.spring(duration: 0.65, bounce: 0.0).delay(0.22)) {
                revealDetails = true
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

    @State private var selectedKind: HomeSmartWidgetKind = .adhkar
    @State private var selectedSize: HomeWidgetSize = .small

    private var existingSlot: HomeWidgetSlot? {
        store.homeWidgetSlots.first(where: { $0.kind == selectedKind })
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let inRamadan = store.isHijriRamadan()

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.m(lang, en: "Add Widgets", id: "Tambah Widget", nl: "Widgets toevoegen", fr: "Ajouter des widgets", de: "Widgets hinzufügen", zh: "添加小组件", ja: "ウィジェットを追加"),
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 18) {
                // 1. Horizontal Widget Kind Pill Strip
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(HomeSmartWidgetKind.allCases) { kind in
                            let active = (selectedKind == kind)
                            let isPlaced = store.homeWidgetSlots.contains(where: { $0.kind == kind })
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    selectedKind = kind
                                    if let placed = store.homeWidgetSlots.first(where: { $0.kind == kind }) {
                                        selectedSize = placed.size
                                    } else {
                                        selectedSize = (kind == .dailyVerse) ? .medium : .small
                                    }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: kind.systemIcon)
                                        .font(.system(size: 11.5, weight: .semibold))
                                    Text(kind.title(for: lang, isRamadan: inRamadan))
                                        .font(.system(size: 13, weight: active ? .semibold : .medium))
                                    if isPlaced {
                                        Circle()
                                            .fill(active ? t.primaryButtonLabel : t.accent)
                                            .frame(width: 5, height: 5)
                                    }
                                }
                                .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                                .padding(.horizontal, 14)
                                .frame(height: 35)
                                .background(active ? t.accent : t.insetSurface, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 2)
                }

                // 2. Native iOS Frosted Gallery Stage with Live 1:1 Widget Preview
                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(t.insetSurface.opacity(isDark ? 0.55 : 0.72))
                            .overlay(
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .strokeBorder(t.hairline, lineWidth: 0.75)
                            )

                        let isSquarePreview = (selectedSize == .small)
                        let previewHeight: CGFloat = isSquarePreview ? 170 : 168
                        liveWidgetPreview(kind: selectedKind, isSquare: isSquarePreview, tokens: t, lang: lang)
                            .padding(16)
                            .frame(
                                width: isSquarePreview ? 170 : nil,
                                height: previewHeight,
                                alignment: .topLeading
                            )
                            .frame(maxWidth: isSquarePreview ? 170 : .infinity, alignment: .leading)
                            .clipped()
                            .quranEditorialSurface(cornerRadius: 22, expandsHorizontally: !isSquarePreview)
                            .frame(width: isSquarePreview ? 170 : nil, height: previewHeight)
                            .shadow(color: Color.black.opacity(isDark ? 0.36 : 0.09), radius: 16, x: 0, y: 8)
                            .padding(.horizontal, isSquarePreview ? 0 : 18)
                            .id("gallery-\(selectedKind.rawValue)-\(selectedSize.rawValue)")
                            .transition(.blurReplace)
                    }
                    .frame(height: 214)
                    .animation(QuranLiquidSpring.morph, value: selectedKind)
                    .animation(QuranLiquidSpring.morph, value: selectedSize)

                    // Widget Name & Editorial Caption
                    VStack(spacing: 4) {
                        Text(selectedKind.title(for: lang, isRamadan: inRamadan))
                            .font(.system(size: 17, weight: .bold))
                            .tracking(-0.3)
                            .foregroundStyle(t.primaryInk)

                        Text(galleryDescription(for: selectedKind, lang: lang, inRamadan: inRamadan))
                            .font(.system(size: 13))
                            .foregroundStyle(t.secondaryInk)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                    }

                    // Size Switcher: Small (Square) vs Wide
                    QuranSegmentedPillTrack {
                        ForEach(HomeWidgetSize.allCases) { sz in
                            let active = (selectedSize == sz)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    selectedSize = sz
                                }
                            } label: {
                                HStack(spacing: 5.5) {
                                    Image(systemName: sz == .small ? "square.grid.2x2" : "rectangle.grid.1x2")
                                        .font(.system(size: 11.5, weight: .medium))
                                    Text(sz.shortTitle(for: lang))
                                        .font(.system(size: 13, weight: active ? .semibold : .medium))
                                }
                                .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .modifier(ActiveGlassPillModifier(isActive: active, id: "widgetGallerySize", namespace: sizeNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: 230)
                }

                // 3. Primary Add / Update / Remove Action
                VStack(spacing: 10) {
                    if let placed = existingSlot {
                        if placed.size != selectedSize {
                            QuranPrimaryPill(
                                title: L.m(
                                    lang,
                                    en: "Update to \(selectedSize.shortTitle(for: lang))",
                                    id: "Ubah ke Ukuran \(selectedSize.shortTitle(for: lang))",
                                    nl: "Wijzig naar \(selectedSize.shortTitle(for: lang))",
                                    fr: "Passer en \(selectedSize.shortTitle(for: lang))",
                                    de: "Ändern auf \(selectedSize.shortTitle(for: lang))",
                                    zh: "更改为\(selectedSize.shortTitle(for: lang))",
                                    ja: "\(selectedSize.shortTitle(for: lang))に変更"
                                ),
                                glyph: .checkMark
                            ) {
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.addHomeWidget(kind: selectedKind, size: selectedSize)
                                }
                                dismiss()
                            }
                            .frame(maxWidth: .infinity)
                        } else {
                            Button {
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.removeHomeWidget(id: placed.id)
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text(L.m(lang, en: "Remove from Read", id: "Hapus dari Halaman Baca", nl: "Verwijder van Lezen", fr: "Retirer de Lecture", de: "Von Lesen entfernen", zh: "从阅读页移除", ja: "読書タブから削除"))
                                        .font(.system(size: 14, weight: .semibold))
                                }
                                .foregroundStyle(Color.red.opacity(0.88))
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(Color.red.opacity(0.10), in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    } else {
                        QuranPrimaryPill(
                            title: L.m(lang, en: "Add Widget", id: "Tambah Widget", nl: "Widget toevoegen", fr: "Ajouter le widget", de: "Widget hinzufügen", zh: "添加小组件", ja: "ウィジェットを追加"),
                            glyph: .plusSign
                        ) {
                            withAnimation(QuranLiquidSpring.morph) {
                                store.addHomeWidget(kind: selectedKind, size: selectedSize)
                            }
                            dismiss()
                        }
                        .frame(maxWidth: .infinity)
                    }

                    Text(
                        L.m(
                            lang,
                            en: "Tip: Touch and hold any widget on Read to rearrange or remove it.",
                            id: "Tip: Tekan dan tahan widget di halaman Baca untuk mengubah ukuran atau menghapusnya.",
                            nl: "Tip: Houd een widget op Lezen ingedrukt om deze aan te passen of te verwijderen.",
                            fr: "Astuce : Maintenez un widget sur Lecture pour changer sa taille ou le retirer.",
                            de: "Tipp: Widget auf Lesen gedrückt halten, um Größe zu ändern oder es zu entfernen.",
                            zh: "提示：在阅读页长按任意小组件即可调整尺寸或移除。",
                            ja: "ヒント：読書タブのウィジェットを長押しするとサイズ変更や削除ができます。"
                        )
                    )
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 12)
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

    private func galleryDescription(for kind: HomeSmartWidgetKind, lang: AppLanguage, inRamadan: Bool) -> String {
        switch kind {
        case .dailyVerse:
            return L.m(lang, en: "A curated daily Qur'anic verse with Arabic script and translation.", id: "Ayat pilihan harian lengkap dengan teks Arab dan terjemahan.", nl: "Een dagelijks gekozen Koranvers met Arabisch schrift en vertaling.", fr: "Un verset quotidien choisi avec texte arabe et traduction.", de: "Ein ausgewählter täglicher Qur'an-Vers mit Arabisch und Übersetzung.", zh: "每日精选古兰经文，含阿拉伯原文与译文。", ja: "毎日選ばれるクルアーンの聖句（アラビア語と翻訳付き）。")
        case .adhkar:
            return L.m(lang, en: "Time-aware Morning, Evening, and Post-Prayer Adhkar with Tasbih.", id: "Dzikir Pagi, Petang, dan Ba'da Sholat sesuai waktu beserta Tasbih.", nl: "Ochtend-, avond- en gebedsadhkar met Tasbih.", fr: "Adhkar du matin, du soir et d’après-prière avec Tasbih.", de: "Zeitbezogene Morgen-, Abend- und Gebets-Adhkar mit Tasbih.", zh: "按时段智能切换的早晚与拜后赞念及念珠。", ja: "時間帯に応じた朝夕・礼拝後のズィクルとタスビーフ。")
        case .fasting:
            return inRamadan
                ? L.m(lang, en: "Live Imsak & Maghrib progress for Ramadan fasting.", id: "Progres waktu Imsak & Maghrib harian selama Ramadhan.", nl: "Live Imsak- & Maghrib-voortgang tijdens Ramadan.", fr: "Progression Imsak & Maghrib en direct pour le Ramadan.", de: "Live-Imsak- & Maghrib-Fortschritt im Ramadan.", zh: "斋月每日封斋与开斋实时进度。", ja: "ラマダン中のイムサックとマグリブの進行状況。")
                : L.m(lang, en: "Sunnah fasting reminders with daily Imsak and Maghrib times.", id: "Pengingat puasa Sunnah lengkap dengan jam Imsak dan Maghrib.", nl: "Herinneringen voor Sunnah-vasten met Imsak- en Maghrib-tijden.", fr: "Rappels de jeûne sounnah avec horaires d’Imsak et de Maghrib.", de: "Sunnah-Fasten-Erinnerungen mit Imsak- und Maghrib-Zeiten.", zh: "圣行斋戒提醒及每日封斋与开斋时刻。", ja: "スンナ断食の案内とイムサック・マグリブ時刻。")
        case .qibla:
            return L.m(lang, en: "Instant Qibla compass bearing and direction from your city.", id: "Arah kompas Kiblat akurat langsung dari kota kamu.", nl: "Directe Qibla-kompasrichting vanuit jouw stad.", fr: "Direction précise de la Qibla depuis votre ville.", de: "Direkte Qibla-Kompassrichtung von Ihrer Stadt aus.", zh: "基于当前城市的精准天房朝向指南。", ja: "現在地からの正確なキブラ方位。")
        case .khatam:
            return L.m(lang, en: "Track today's reading goal toward completing 604 Mushaf pages.", id: "Pantau target halaman harian menuju khatam 604 halaman Mushaf.", nl: "Volg je dagelijkse leesdoel richting alle 604 Mushaf-pagina’s.", fr: "Suivez votre objectif quotidien vers les 604 pages du Mushaf.", de: "Verfolgen Sie Ihr Tagesziel auf dem Weg zu allen 604 Mushaf-Seiten.", zh: "追踪每日阅读目标，稳步完成 604 页定本通读。", ja: "全604ページ完読に向けた1日の読書目標を記録。")
        }
    }

    @ViewBuilder
    private func liveWidgetPreview(
        kind: HomeSmartWidgetKind,
        isSquare: Bool,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        let snap = QuranPrayerCalculator.snapshot(presetID: store.prayerCityPresetID)
        switch kind {
        case .dailyVerse:
            let ref = QuranDailyMuslimLibrary.verseOfTheDay()
            let s = repository.surah(ref.surah)
            let a = repository.ayah(surah: ref.surah, ayah: ref.ayah)
            let surahTitle = store.isTranslationOnlyActive ? (s?.meaning(for: lang) ?? "Al-Fatihah") : (s?.name ?? "Al-Fatihah")
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(t.accent)
                        .frame(width: 24, height: 24)
                        .background(t.accent.opacity(0.12), in: Circle())
                    if !isSquare {
                        Text(L.dailyVerseTitle(lang))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    Text(isSquare ? "\(s?.number ?? 1):\(a?.number ?? 1)" : "\(surahTitle) \(s?.number ?? 1):\(a?.number ?? 1)")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 8)
                        .frame(height: 22)
                        .background(t.accent.opacity(0.10), in: Capsule())
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                if let a {
                    VStack(alignment: .leading, spacing: 5) {
                        QuranArabicText(
                            text: a.arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: isSquare ? 16.5 : 18),
                            color: t.primaryInk,
                            lineSpacing: 2.2,
                            lineLimit: 2
                        )
                        Text(a.translation(for: lang))
                            .font(.system(size: isSquare ? 11 : 12))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(2)
                            .lineSpacing(1.8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                Spacer(minLength: 2)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

        case .adhkar:
            let rec = AdhkarCategory.recommendedForCurrentHour()
            let items = QuranDailyMuslimLibrary.entries(for: rec)
            let done = items.filter { (store.adhkarCountsToday[$0.id] ?? 0) >= $0.targetCount }.count
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Group {
                        if rec == .morning {
                            Image(systemName: "sun.horizon.fill")
                                .font(.system(size: 12.5, weight: .semibold))
                        } else if rec == .evening {
                            Image(systemName: "sunset.fill")
                                .font(.system(size: 12.5, weight: .semibold))
                        } else {
                            QuranAdhkarBeadsIcon(size: 14, strokeWidth: 1.72)
                        }
                    }
                    .foregroundStyle(t.accent)
                    Spacer()
                    Text("\(done)/\(items.count)")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(t.accent)
                }
                Spacer(minLength: 0)
                Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                    .font(store.arabicFontChoice.swiftUIFont(size: 15.5))
                    .foregroundStyle(t.primaryInk.opacity(0.84))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .rightToLeft)
                Text(rec.title(for: lang))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(t.primaryInk)
                Text("\(L.adhkarTitle(lang)) · \(L.tasbihTitle(lang)) \(store.tasbihCount)")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
            }

        case .fasting:
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.softGold)
                    Spacer()
                    Text("\(L.imsakLabel(lang)) \(snap.formattedTime(snap.imsakTime))")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                }
                Spacer(minLength: 0)
                Text(store.isHijriRamadan() ? L.ramadanTitle(lang) : L.m(lang, en: "Sunnah Fast", id: "Puasa Sunnah", nl: "Sunnah-vasten", fr: "Jeûne sounnah", de: "Sunnah-Fasten", zh: "圣行斋戒", ja: "スンナ断食"))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(t.primaryInk)
                Text("\(L.maghribLabel(lang)) \(snap.formattedTime(snap.maghribTime))")
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.accent)
            }

        case .qibla:
            VStack(alignment: .leading, spacing: 6) {
                Text(L.qiblaTitle(lang))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)
                Text("\(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)")
                    .font(.system(size: 18, weight: .bold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Spacer(minLength: 0)
                HStack {
                    Text(snap.preset.cityName)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                    Spacer()
                    Image(systemName: "location.north.circle.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(t.accent)
                        .rotationEffect(.degrees(snap.qiblaBearingDegrees))
                }
            }

        case .khatam:
            let todayDone = store.readPagesToday.count
            let goal = max(1, store.dailyPageGoal)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "chart.pie")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                    Spacer()
                    Text(store.khatamPercentText)
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(t.accent)
                }
                Spacer(minLength: 0)
                Text("\(todayDone) / \(goal) \(L.pagesUnit(lang))")
                    .font(.system(size: 18, weight: .bold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Text("\(store.readPagesAllTime.count) / 604 \(L.pagesUnit(lang))")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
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
                // Horizontal Interactive Widget Gallery Carousel (Atmospheric + Pure Minimalist Variations!)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        // 1. Atmospheric Prayer Countdown Widget
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(snap.preset.cityName)
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(1)
                                Spacer()
                                Image(systemName: "circle")
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(t.secondaryInk.opacity(0.45))
                            }
                            Spacer(minLength: 4)
                            Text(snap.nextPrayer.kind.title(for: lang))
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Text(snap.formattedTime(snap.nextPrayer.time))
                                .font(.system(size: 26, weight: .semibold).monospacedDigit())
                                .tracking(-0.8)
                                .foregroundStyle(t.primaryInk)
                            Capsule()
                                .fill(t.accent.opacity(0.18))
                                .frame(height: 3.5)
                                .overlay(alignment: .leading) {
                                    Capsule().fill(t.accent).frame(width: 64, height: 3.5)
                                }
                                .padding(.top, 3)
                        }
                        .padding(15)
                        .frame(width: 144, height: 144, alignment: .leading)
                        .background {
                            ZStack {
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .fill(t.elevatedSurface)
                                RadialGradient(
                                    colors: [t.accent.opacity(0.16), .clear],
                                    center: .topTrailing,
                                    startRadius: 4,
                                    endRadius: 120
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            }
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(t.hairline, lineWidth: 0.75)
                        )

                        // 2. Pure Minimalist Prayer Variation (Matte Editorial Typography!)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(snap.nextPrayer.kind.title(for: lang))
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                            Spacer(minLength: 6)
                            Text(snap.formattedTime(snap.nextPrayer.time))
                                .font(.system(size: 31, weight: .light).monospacedDigit())
                                .tracking(-1.1)
                                .foregroundStyle(t.primaryInk)
                            Text(L.m(lang, en: "Minimal", id: "Minimalis", nl: "Minimaal", fr: "Minimal", de: "Minimal", zh: "极简", ja: "ミニマル"))
                                .font(.system(size: 10.5, weight: .regular))
                                .foregroundStyle(t.secondaryInk.opacity(0.8))
                        }
                        .padding(15)
                        .frame(width: 144, height: 144, alignment: .leading)
                        .quranEditorialSurface(cornerRadius: 24)

                        // 3. Interactive Tasbih Widget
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

                        // 4. Small Last Read & Khatam Widget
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

                        // 5. Medium Daily Worship & Fasting Interactive Widget
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(L.m(lang, en: "Daily Worship", id: "Ibadah Harian", nl: "Dagelijkse aanbidding", fr: "Adoration quotidienne", de: "Tägliche Gebete", zh: "每日功修", ja: "日々の礼拝"))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                Spacer()
                                Text(L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食"))
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .padding(.horizontal, 9)
                                    .frame(height: 22)
                                    .background(t.insetSurface, in: Capsule())
                            }
                            HStack(spacing: 6) {
                                ForEach(obligatoryKinds) { pKind in
                                    let isFirst = (pKind == .fajr)
                                    VStack(spacing: 4) {
                                        Image(systemName: isFirst ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 13.5, weight: .medium))
                                            .foregroundStyle(isFirst ? t.accent : t.secondaryInk.opacity(0.42))
                                        Text(pKind.shortLabel(for: lang))
                                            .font(.system(size: 9.5, weight: .medium))
                                            .foregroundStyle(t.secondaryInk)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.75)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 46)
                                    .background(t.insetSurface.opacity(0.65), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                }
                            }
                            HStack {
                                Text("\(L.imsakLabel(lang)) \(snap.formattedTime(snap.imsakTime))")
                                Spacer()
                                Text("\(L.maghribLabel(lang)) \(snap.formattedTime(snap.maghribTime))")
                            }
                            .font(.system(size: 10, weight: .regular).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                        }
                        .padding(14)
                        .frame(width: 268, height: 144, alignment: .leading)
                        .quranEditorialSurface(cornerRadius: 24)

                        // 6. Small Hijri & Moon Phase Widget
                        let hComps = store.hijriComponents(for: Date())
                        let hMonthName = QuranStore.canonicalHijriMonthName(hComps.month ?? 1, short: false, language: lang)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Circle()
                                    .fill(t.softGold.opacity(0.82))
                                    .frame(width: 20, height: 20)
                                Spacer()
                                Text(L.hijriYearFormatted(lang, hComps.year ?? 1448))
                                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                            }
                            Spacer(minLength: 4)
                            Text("\(store.hijriDayNumber())")
                                .font(.system(size: 31, weight: .light).monospacedDigit())
                                .tracking(-1.0)
                                .foregroundStyle(t.primaryInk)
                            Text(hMonthName)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(t.primaryInk.opacity(0.92))
                                .lineLimit(1)
                        }
                        .padding(15)
                        .frame(width: 144, height: 144, alignment: .leading)
                        .quranEditorialSurface(cornerRadius: 24)

                        // 7. Medium Minimalist Daily Verse Widget
                        if let surah, let ayah {
                            VStack(alignment: .leading, spacing: 6) {
                                Spacer(minLength: 0)
                                QuranArabicText(
                                    text: ayah.arabic,
                                    font: store.arabicFontChoice.swiftUIFont(size: 18.5),
                                    color: t.primaryInk,
                                    lineSpacing: 3.5,
                                    lineLimit: 2
                                )
                                Text(ayah.translation(for: lang))
                                    .font(.system(size: 11))
                                    .foregroundStyle(t.secondaryInk)
                                    .lineLimit(2)
                                Spacer(minLength: 0)
                                Text("\(surah.name) · \(surah.number):\(ayah.number)")
                                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk.opacity(0.72))
                            }
                            .padding(15)
                            .frame(width: 268, height: 144, alignment: .leading)
                            .quranEditorialSurface(cornerRadius: 24)
                        }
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
