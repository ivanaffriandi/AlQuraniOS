import SwiftUI
import UIKit

// MARK: - Native iOS 26 / 27 Watch.app-Caliber Apple Watch Companion Studio
// - Strictly Al-Qur'an & Dzikir on Watch (Zero bottom pillbar navbar · Single 1-tap toggle button · Real 3D Rotating Moon!)
// - Single-word Reading Modes (Lengkap / Arab / Arti) · Zero Bismillah toggle · Pixel-exact iPhone Gold Verse Medallions
// - 16 Watch Themes including Pure Crisp White (#FFFFFF) & Pretty Pinks (Pink Muda, Pink Mawar, Fuchsia)
// - Live Watch Face Prayer Time Complication Gallery (Circular, Rectangular, 3-Schedule & Smart Stack)

struct AppleWatchSettingsStudioView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    @Namespace private var watchModeNS
    @Namespace private var watchFontNS
    @Namespace private var watchCycleNS

    let onOpenAppearance: () -> Void

    @State private var simIsDzikirMode: Bool = false
    @State private var simOpenedSurah: Int? = nil
    @State private var simBrowseJuz: Bool = false
    @State private var simSearchActive: Bool = false
    @State private var simSearchQuery: String = ""

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private static let arabicSizeWheelOptions: [QuranHorizontalWheelOption<Int>] = (17...30).map {
        QuranHorizontalWheelOption(value: $0, label: "\($0)")
    }

    private static let translationHalfWheelOptions: [QuranHorizontalWheelOption<Int>] = (22...32).map { half in
        let text = (half % 2 == 0) ? "\(half / 2)" : "\(half / 2).5"
        return QuranHorizontalWheelOption(value: half, label: text)
    }

    private static let dhikrCatalog: [(index: Int, latin: String, arabic: String)] = [
        (0, "Subhanallah", "سُبْحَانَ اللَّهِ"),
        (1, "Alhamdulillah", "الْحَمْدُ لِلَّهِ"),
        (2, "Allahu Akbar", "اللَّهُ أَكْبَرُ"),
        (3, "La ilaha illallah", "لَا إِلَٰهَ إِلَّا اللَّهُ"),
        (4, "Astaghfirullah", "أَسْتَغْفِرُ اللَّهَ"),
        (5, "Subhanallahi wa bihamdih", "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ"),
        (6, "La hawla wa la quwwata", "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ"),
        (7, "Allahumma salli 'ala Muhammad", "اللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ"),
        (8, "Hasbunallahu wa ni'mal wakil", "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ"),
        (9, "Subhanallahil 'Azim", "سُبْحَانَ اللَّهِ الْعَظِيمِ")
    ]

    private struct PreviewThemeSpec {
        let isLight: Bool
        let top: Color
        let bottom: Color
        let glow: Color
        let accent: Color
        let gold: Color
        var customInk: Color? = nil

        var primaryInk: Color { customInk ?? (isLight ? Color(red: 0.08, green: 0.09, blue: 0.12) : .white) }
        var secondaryInk: Color { primaryInk.opacity(isLight ? 0.60 : 0.68) }
        var hairline: Color { isLight ? Color.black.opacity(0.075) : Color.white.opacity(0.13) }
    }

    static func themeTitle(_ style: QuranWatchBackdropStyle, lang: AppLanguage) -> String {
        switch style {
        case .matchAppTheme: return L.m(lang, en: "App Theme", id: "Tema App", ms: "Tema Aplikasi")
        case .pureWhite: return L.m(lang, en: "Pure White", id: "Putih", ms: "Putih")
        case .softPink: return L.m(lang, en: "Blossom Pink", id: "Pink Muda", ms: "Merah Jambu Muda")
        case .rosePink: return L.m(lang, en: "Rose Pink", id: "Pink Mawar", ms: "Pink Mawar")
        case .berryFuchsia: return "Fuchsia"
        case .emeraldRawdah: return L.m(lang, en: "Emerald", id: "Zamrud", ms: "Zamrud")
        case .sapphireFajr: return L.m(lang, en: "Sapphire", id: "Safir", ms: "Nilam")
        case .tealOcean: return L.m(lang, en: "Turquoise", id: "Firuz", ms: "Firus")
        case .cobaltSky: return L.m(lang, en: "Cobalt", id: "Biru", ms: "Biru")
        case .violetLayl: return L.m(lang, en: "Violet", id: "Ungu", ms: "Ungu")
        case .crimsonDawn: return L.m(lang, en: "Crimson", id: "Delima", ms: "Delima")
        case .amberSahara: return L.m(lang, en: "Gold", id: "Emas", ms: "Emas")
        case .oliveSage: return L.m(lang, en: "Sage", id: "Zaitun", ms: "Zaitun")
        case .lunarMidnight: return L.m(lang, en: "Midnight", id: "Malam", ms: "Malam")
        case .pureOLED: return "OLED"
        }
    }

    static func singleWordModeTitle(_ mode: QuranWatchContentMode, lang: AppLanguage) -> String {
        switch mode {
        case .arabicAndTranslation:
            return L.m(lang, en: "Full", id: "Lengkap", ms: "Lengkap")
        case .arabicOnly:
            return L.m(lang, en: "Arabic", id: "Arab", ms: "Arab")
        case .translationOnly:
            return L.m(lang, en: "Meaning", id: "Arti", ms: "Makna")
        }
    }

    static func directorySummary(config: QuranWatchCustomizationConfig, lang: AppLanguage) -> String {
        "\(themeTitle(config.backdropStyle, lang: lang)) · \(singleWordModeTitle(config.contentMode, lang: lang))"
    }

    var body: some View {
        let lang = store.language
        VStack(alignment: .leading, spacing: 18) {
            watchFaceGalleryHeroCard(lang: lang)
            watchQuranSettingsSection(lang: lang)
            watchDzikirSettingsSection(lang: lang)
            watchFacePrayerComplicationsSection(lang: lang)
            watchLanguageAndSyncSection(lang: lang)
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(theme.tokens.secondaryInk)
            .padding(.horizontal, 4)
    }

    private func watchSwiftUIFont(choice: QuranWatchArabicFont, size: CGFloat) -> Font {
        switch choice {
        case .amiri: return ArabicFontChoice.amiriQuran.swiftUIFont(size: size)
        case .scheherazade: return ArabicFontChoice.scheherazade.swiftUIFont(size: size)
        case .damascus: return ArabicFontChoice.systemNaskh.swiftUIFont(size: size)
        }
    }

    /// Deterministic RLO (`\u{202E}...\u{202C}`) + Word Joiner (`\u{2060}`) gold Mushaf medallion — 100% identical to iPhone reader!
    private func attributedPreviewVerse(
        arabic: String,
        number: Int,
        fontChoice: QuranWatchArabicFont,
        fontSize: CGFloat,
        spec: PreviewThemeSpec
    ) -> AttributedString {
        let arabicDigits = Array(Ayah.toArabicDigits(number))
        let reversedJoined = arabicDigits.reversed().map(String.init).joined(separator: "\u{2060}")
        let medallion = "\u{202E}\u{FD3F}\u{2060}\(reversedJoined)\u{2060}\u{FD3E}\u{202C}\u{200F}"

        var v = AttributedString("\u{200F}\(arabic)\u{00A0}")
        v.font = watchSwiftUIFont(choice: fontChoice, size: fontSize)
        v.foregroundColor = spec.primaryInk

        var m = AttributedString(medallion)
        m.font = watchSwiftUIFont(choice: fontChoice, size: max(11.5, fontSize - 1.8))
        m.foregroundColor = spec.gold
        v.append(m)
        return v
    }

    private func themeSpec(_ style: QuranWatchBackdropStyle) -> PreviewThemeSpec {
        switch style {
        case .pureWhite:
            return .init(
                isLight: true,
                top: .white,
                bottom: Color(red: 0.955, green: 0.960, blue: 0.972),
                glow: Color(red: 0.90, green: 0.93, blue: 0.98).opacity(0.55),
                accent: Color(red: 0.14, green: 0.46, blue: 0.39),
                gold: Color(red: 0.66, green: 0.48, blue: 0.14),
                customInk: Color(red: 0.07, green: 0.08, blue: 0.11)
            )
        case .softPink:
            return .init(
                isLight: true,
                top: Color(red: 1.00, green: 0.945, blue: 0.968),
                bottom: Color(red: 0.985, green: 0.855, blue: 0.908),
                glow: Color.white.opacity(0.60),
                accent: Color(red: 0.84, green: 0.18, blue: 0.48),
                gold: Color(red: 0.78, green: 0.22, blue: 0.48),
                customInk: Color(red: 0.24, green: 0.07, blue: 0.15)
            )
        case .rosePink:
            return .init(
                isLight: false,
                top: Color(red: 0.88, green: 0.22, blue: 0.52),
                bottom: Color(red: 0.48, green: 0.08, blue: 0.27),
                glow: Color(red: 1.00, green: 0.62, blue: 0.80).opacity(0.36),
                accent: Color(red: 1.00, green: 0.78, blue: 0.88),
                gold: Color(red: 1.00, green: 0.86, blue: 0.64)
            )
        case .berryFuchsia:
            return .init(
                isLight: false,
                top: Color(red: 0.68, green: 0.08, blue: 0.44),
                bottom: Color(red: 0.24, green: 0.03, blue: 0.16),
                glow: Color(red: 0.98, green: 0.36, blue: 0.72).opacity(0.34),
                accent: Color(red: 1.0, green: 0.66, blue: 0.86),
                gold: Color(red: 0.98, green: 0.82, blue: 0.54)
            )
        case .pureOLED:
            return .init(
                isLight: false,
                top: Color(red: 0.02, green: 0.02, blue: 0.03),
                bottom: .black,
                glow: Color.white.opacity(0.05),
                accent: .white,
                gold: Color(red: 0.86, green: 0.69, blue: 0.36)
            )
        case .lunarMidnight:
            return .init(
                isLight: false,
                top: Color(red: 0.09, green: 0.14, blue: 0.27),
                bottom: Color(red: 0.02, green: 0.04, blue: 0.09),
                glow: Color(red: 0.44, green: 0.64, blue: 0.96).opacity(0.28),
                accent: Color(red: 0.64, green: 0.80, blue: 1.0),
                gold: Color(red: 0.90, green: 0.74, blue: 0.42)
            )
        case .emeraldRawdah:
            return .init(
                isLight: false,
                top: Color(red: 0.08, green: 0.34, blue: 0.25),
                bottom: Color(red: 0.03, green: 0.13, blue: 0.10),
                glow: Color(red: 0.26, green: 0.78, blue: 0.56).opacity(0.30),
                accent: Color(red: 0.48, green: 0.92, blue: 0.72),
                gold: Color(red: 0.92, green: 0.78, blue: 0.46)
            )
        case .sapphireFajr:
            return .init(
                isLight: false,
                top: Color(red: 0.10, green: 0.26, blue: 0.52),
                bottom: Color(red: 0.03, green: 0.09, blue: 0.22),
                glow: Color(red: 0.36, green: 0.64, blue: 0.98).opacity(0.32),
                accent: Color(red: 0.58, green: 0.80, blue: 1.0),
                gold: Color(red: 0.92, green: 0.76, blue: 0.44)
            )
        case .tealOcean:
            return .init(
                isLight: false,
                top: Color(red: 0.07, green: 0.35, blue: 0.39),
                bottom: Color(red: 0.02, green: 0.13, blue: 0.16),
                glow: Color(red: 0.24, green: 0.82, blue: 0.84).opacity(0.28),
                accent: Color(red: 0.48, green: 0.92, blue: 0.92),
                gold: Color(red: 0.92, green: 0.78, blue: 0.48)
            )
        case .cobaltSky:
            return .init(
                isLight: false,
                top: Color(red: 0.16, green: 0.34, blue: 0.68),
                bottom: Color(red: 0.05, green: 0.12, blue: 0.30),
                glow: Color(red: 0.46, green: 0.70, blue: 1.0).opacity(0.32),
                accent: Color(red: 0.66, green: 0.84, blue: 1.0),
                gold: Color(red: 0.94, green: 0.80, blue: 0.48)
            )
        case .violetLayl:
            return .init(
                isLight: false,
                top: Color(red: 0.27, green: 0.17, blue: 0.49),
                bottom: Color(red: 0.09, green: 0.05, blue: 0.19),
                glow: Color(red: 0.64, green: 0.48, blue: 0.98).opacity(0.30),
                accent: Color(red: 0.78, green: 0.66, blue: 1.0),
                gold: Color(red: 0.92, green: 0.76, blue: 0.48)
            )
        case .crimsonDawn:
            return .init(
                isLight: false,
                top: Color(red: 0.48, green: 0.14, blue: 0.20),
                bottom: Color(red: 0.17, green: 0.04, blue: 0.07),
                glow: Color(red: 0.94, green: 0.42, blue: 0.46).opacity(0.28),
                accent: Color(red: 0.98, green: 0.66, blue: 0.68),
                gold: Color(red: 0.96, green: 0.80, blue: 0.50)
            )
        case .amberSahara:
            return .init(
                isLight: false,
                top: Color(red: 0.42, green: 0.27, blue: 0.11),
                bottom: Color(red: 0.15, green: 0.09, blue: 0.03),
                glow: Color(red: 0.96, green: 0.72, blue: 0.32).opacity(0.28),
                accent: Color(red: 0.98, green: 0.80, blue: 0.46),
                gold: Color(red: 0.98, green: 0.84, blue: 0.52)
            )
        case .oliveSage:
            return .init(
                isLight: false,
                top: Color(red: 0.21, green: 0.32, blue: 0.22),
                bottom: Color(red: 0.07, green: 0.12, blue: 0.08),
                glow: Color(red: 0.56, green: 0.78, blue: 0.56).opacity(0.26),
                accent: Color(red: 0.72, green: 0.90, blue: 0.70),
                gold: Color(red: 0.90, green: 0.78, blue: 0.46)
            )
        case .matchAppTheme:
            switch store.effectiveTheme.rawValue {
            case "madinah", "jumuah": return themeSpec(.emeraldRawdah)
            case "sage": return themeSpec(.oliveSage)
            case "mist": return themeSpec(.tealOcean)
            case "cobalt", "ramadan": return themeSpec(.cobaltSky)
            case "violet": return themeSpec(.violetLayl)
            case "fuchsia": return themeSpec(.berryFuchsia)
            case "rose", "blossom": return themeSpec(.rosePink)
            case "dusk": return themeSpec(.softPink)
            case "crimson", "eid": return themeSpec(.crimsonDawn)
            case "dune", "amber": return themeSpec(.amberSahara)
            case "ivory", "linen": return themeSpec(.pureWhite)
            case "ink": return themeSpec(.pureOLED)
            default: return themeSpec(.sapphireFajr)
            }
        }
    }

    // MARK: - 1. Watch.app Hero Stage & Color Dial Swatches

    private func watchFaceGalleryHeroCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let cfg = store.watchConfig

        return VStack(spacing: 16) {
            HStack {
                Spacer(minLength: 0)
                interactiveWatchSimulator(lang: lang)
                Spacer(minLength: 0)
            }
            .padding(.top, 2)

            Divider().overlay(t.hairline)

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(L.m(lang, en: "Color", id: "Warna", ms: "Warna"))
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                    Spacer()
                    Text(Self.themeTitle(cfg.backdropStyle, lang: lang))
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(QuranWatchBackdropStyle.allCases) { style in
                            let selected = (cfg.backdropStyle == style)
                            let spec = themeSpec(style)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    store.watchConfig.backdropStyle = style
                                }
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: [spec.top, spec.bottom],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 30, height: 30)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(
                                                    spec.isLight ? Color.black.opacity(0.14) : Color.white.opacity(0.24),
                                                    lineWidth: 0.8
                                                )
                                        )

                                    if style == .matchAppTheme {
                                        Image(systemName: "iphone")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundStyle(spec.primaryInk.opacity(0.86))
                                    }

                                    if selected {
                                        Circle()
                                            .strokeBorder(t.accent, lineWidth: 2.0)
                                            .frame(width: 36, height: 36)
                                    }
                                }
                                .frame(width: 36, height: 36)
                                .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Self.themeTitle(style, lang: lang))
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .padding(16)
        .quranEditorialSurface(cornerRadius: 22)
    }

    // MARK: - 2. Native Watch.app Inset-Grouped Reading Settings (1-Word Modes · Zero Bismillah Toggle!)

    private func watchQuranSettingsSection(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let cfg = store.watchConfig

        return VStack(alignment: .leading, spacing: 7) {
            sectionHeader("Al-Qur'an")

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 11) {
                    watchRowBadge(icon: "book.closed", tint: t.accent)
                    QuranSegmentedPillTrack {
                        ForEach(QuranWatchContentMode.allCases) { mode in
                            let selected = (cfg.contentMode == mode)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    simIsDzikirMode = false
                                    if simOpenedSurah == nil {
                                        simOpenedSurah = store.lastRead?.surahNumber ?? 94
                                    }
                                    store.watchConfig.contentMode = mode
                                }
                            } label: {
                                Text(Self.singleWordModeTitle(mode, lang: lang))
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                    .lineLimit(1)
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 32)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "watchStudioMode1Word", namespace: watchModeNS))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().overlay(t.hairline)

                HStack(spacing: 11) {
                    watchRowBadge(icon: "character", tint: t.accent)
                    QuranSegmentedPillTrack {
                        ForEach(QuranWatchArabicFont.allCases) { fontChoice in
                            let selected = (cfg.arabicFont == fontChoice)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    simIsDzikirMode = false
                                    if simOpenedSurah == nil {
                                        simOpenedSurah = store.lastRead?.surahNumber ?? 94
                                    }
                                    store.watchConfig.arabicFont = fontChoice
                                }
                            } label: {
                                Text(fontChoice.displayTitle)
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                    .lineLimit(1)
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 32)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "watchStudioFontSeg2", namespace: watchFontNS))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().overlay(t.hairline)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 11) {
                        watchRowBadge(icon: "textformat.size.larger", tint: t.accent)
                        Text(L.arabicSize(lang))
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text("\(Int(cfg.arabicFontSize.rounded())) pt")
                            .font(.system(size: 13, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .contentTransition(.numericText())
                    }

                    QuranHorizontalWheelPicker(
                        options: Self.arabicSizeWheelOptions,
                        selection: Binding(
                            get: { Int(store.watchConfig.arabicFontSize.rounded()) },
                            set: { next in
                                simIsDzikirMode = false
                                if simOpenedSurah == nil {
                                    simOpenedSurah = store.lastRead?.surahNumber ?? 94
                                }
                                store.watchConfig.arabicFontSize = Double(next)
                            }
                        ),
                        density: .numeric,
                        height: 35
                    )
                }

                Divider().overlay(t.hairline)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 11) {
                        watchRowBadge(icon: "textformat.size.smaller", tint: t.accent)
                        Text(L.translationSize(lang))
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text(
                            cfg.translationFontSize.truncatingRemainder(dividingBy: 1.0) == 0
                                ? "\(Int(cfg.translationFontSize)) pt"
                                : String(format: "%.1f pt", cfg.translationFontSize)
                        )
                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                        .contentTransition(.numericText())
                    }

                    QuranHorizontalWheelPicker(
                        options: Self.translationHalfWheelOptions,
                        selection: Binding(
                            get: { max(22, min(32, Int((store.watchConfig.translationFontSize * 2.0).rounded()))) },
                            set: { half in
                                simIsDzikirMode = false
                                if simOpenedSurah == nil {
                                    simOpenedSurah = store.lastRead?.surahNumber ?? 94
                                }
                                store.watchConfig.translationFontSize = Double(half) * 0.5
                            }
                        ),
                        density: .numeric,
                        height: 35
                    )
                }

                Divider().overlay(t.hairline)

                HStack(spacing: 11) {
                    watchRowBadge(icon: "character.phonetic", tint: t.accent)
                    Text(L.showTranslit(lang))
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                    Spacer()
                    Toggle(
                        "",
                        isOn: Binding(
                            get: { store.watchConfig.showTransliteration },
                            set: { next in
                                withAnimation(QuranLiquidSpring.morph) {
                                    simIsDzikirMode = false
                                    if simOpenedSurah == nil {
                                        simOpenedSurah = store.lastRead?.surahNumber ?? 94
                                    }
                                    store.watchConfig.showTransliteration = next
                                }
                            }
                        )
                    )
                    .labelsHidden()
                    .tint(t.accent)
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)
        }
    }

    // MARK: - 3. Dzikir & Wrist Haptics Section

    private func watchDzikirSettingsSection(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let activeDhikrIdx = max(0, min(Self.dhikrCatalog.count - 1, store.tasbihPhraseIndex))

        return VStack(alignment: .leading, spacing: 7) {
            sectionHeader(L.m(lang, en: "Dhikr", id: "Dzikir", ms: "Zikir"))

            VStack(alignment: .leading, spacing: 13) {
                QuranSettingsOptionPickerRow(
                    language: lang,
                    icon: "circle.dotted",
                    title: L.m(lang, en: "Phrase", id: "Bacaan", ms: "Bacaan"),
                    valueText: Self.dhikrCatalog[activeDhikrIdx].latin,
                    selection: Binding(
                        get: { activeDhikrIdx },
                        set: { nextIdx in
                            simIsDzikirMode = true
                            store.tasbihPhraseIndex = nextIdx
                        }
                    ),
                    sections: [
                        QuranSettingsOptionSection(
                            id: "watch-dhikr-native",
                            items: Self.dhikrCatalog.map { item in
                                QuranSettingsOptionItem(
                                    value: item.index,
                                    title: item.latin,
                                    subtitle: nil,
                                    trailingText: item.arabic
                                )
                            }
                        )
                    ]
                )

                Divider().overlay(t.hairline)

                HStack(spacing: 11) {
                    watchRowBadge(icon: "repeat", tint: t.accent)
                    Text(L.m(lang, en: "Cycle", id: "Putaran", ms: "Kitaran"))
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)

                    Spacer(minLength: 10)

                    QuranSegmentedPillTrack {
                        ForEach([33, 99], id: \.self) { cyc in
                            let selected = (store.tasbihCycle == cyc)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    simIsDzikirMode = true
                                    store.tasbihCycle = cyc
                                }
                            } label: {
                                Text("\(cyc)")
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium).monospacedDigit())
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(width: 48, height: 30)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "watchStudioCycleNative", namespace: watchCycleNS))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(width: 106)
                }

                Divider().overlay(t.hairline)

                HStack(spacing: 11) {
                    watchRowBadge(icon: "applewatch.radiowaves.left.and.right", tint: t.accent)
                    Text(L.m(lang, en: "Haptics", id: "Getar Haptik", ms: "Getaran Haptik"))
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                    Spacer()
                    Toggle("", isOn: $store.watchConfig.crownHapticsEnabled)
                        .labelsHidden()
                        .tint(t.accent)
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)
        }
    }

    // MARK: - 4. Watch Face Prayer Time Widgets Preview Card

    private func watchFacePrayerComplicationsSection(lang: AppLanguage) -> some View {
        let t = theme.tokens
        let now = Date()
        let snap = QuranPrayerCalculator.snapshot(
            now: now,
            presetID: store.prayerCityPresetID,
            deviceTimeZone: .current
        )
        let nextTitle = snap.nextPrayer.kind.title(for: lang)
        let nextTime = snap.formattedTime(snap.nextPrayer.time)
        let upcoming = Array(snap.todayEntries.filter { $0.kind.isObligatory && $0.time >= now }.prefix(3))
        let rows = upcoming.isEmpty ? Array(snap.todayEntries.filter(\.kind.isObligatory).prefix(3)) : upcoming

        return VStack(alignment: .leading, spacing: 7) {
            sectionHeader(L.m(lang, en: "Watch Face Widgets", id: "Widget Waktu Sholat · Watch Face", ms: "Widget Waktu Solat · Watch Face"))

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    // 1. Circular Complication
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.16), lineWidth: 3.5)
                        Circle()
                            .trim(from: 0, to: max(0.15, min(0.92, CGFloat(snap.progress))))
                            .stroke(Color(red: 0.44, green: 0.86, blue: 0.70), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 1) {
                            Image(systemName: snap.nextPrayer.kind.systemIcon)
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(Color(red: 0.44, green: 0.86, blue: 0.70))
                            Text(nextTime)
                                .font(.system(size: 10, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(width: 54, height: 54)
                    .padding(8)
                    .background(Color(red: 0.07, green: 0.08, blue: 0.11), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                    // 2. Rectangular Countdown Complication
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 4) {
                            Image(systemName: snap.nextPrayer.kind.systemIcon)
                                .font(.system(size: 10, weight: .semibold))
                            Text("\(nextTitle) · \(nextTime)")
                                .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                                .lineLimit(1)
                        }
                        .foregroundStyle(Color(red: 0.44, green: 0.86, blue: 0.70))

                        Text("-\(snap.formattedCountdown)")
                            .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white)

                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.16)).frame(height: 3)
                                Capsule()
                                    .fill(Color(red: 0.44, green: 0.86, blue: 0.70))
                                    .frame(width: max(8, g.size.width * max(0.18, CGFloat(snap.progress))), height: 3)
                            }
                        }
                        .frame(height: 3)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 9)
                    .frame(maxWidth: .infinity, minHeight: 70)
                    .background(Color(red: 0.07, green: 0.08, blue: 0.11), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                    // 3. 3-Schedule Stack Complication
                    VStack(alignment: .leading, spacing: 2.5) {
                        ForEach(Array(rows.enumerated()), id: \.offset) { idx, item in
                            HStack(spacing: 4) {
                                Text(item.kind.title(for: lang))
                                    .font(.system(size: 9.8, weight: idx == 0 ? .bold : .medium))
                                    .foregroundStyle(idx == 0 ? Color(red: 0.44, green: 0.86, blue: 0.70) : Color.white.opacity(0.68))
                                    .lineLimit(1)
                                Spacer(minLength: 3)
                                Text(snap.formattedTime(item.time))
                                    .font(.system(size: 9.8, weight: idx == 0 ? .bold : .regular, design: .rounded).monospacedDigit())
                                    .foregroundStyle(idx == 0 ? .white : Color.white.opacity(0.62))
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, minHeight: 70)
                    .background(Color(red: 0.07, green: 0.08, blue: 0.11), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                Text(
                    L.m(
                        lang,
                        en: "Prayer times sync automatically to Apple Watch Smart Stack & Watch Face complications.",
                        id: "Jadwal sholat tersinkron otomatis ke Smart Stack & komplikasi Watch Face.",
                        ms: "Waktu solat disegerakkan automatik ke Smart Stack & komplikasi Watch Face."
                    )
                )
                .font(.system(size: 12))
                .foregroundStyle(t.secondaryInk)
            }
            .padding(15)
            .quranEditorialSurface(cornerRadius: 20)
        }
    }

    // MARK: - 5. Language & Sync Section

    private func watchLanguageAndSyncSection(lang: AppLanguage) -> some View {
        let t = theme.tokens
        return VStack(spacing: 0) {
            HStack(spacing: 11) {
                Button {
                    QuranHaptics.selection()
                    onOpenAppearance()
                } label: {
                    HStack(spacing: 11) {
                        watchRowBadge(icon: "globe", tint: t.accent)
                        Text(store.language.displayName)
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        QuranRoundedIcon(glyph: .chevronRight, size: 11)
                            .foregroundStyle(t.secondaryInk.opacity(0.65))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer(minLength: 8)

                if store.watchConfig != QuranWatchCustomizationConfig() {
                    QuranMicroPill(title: L.resetLabel(lang)) {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.watchConfig = QuranWatchCustomizationConfig()
                        }
                    }
                }

                QuranMicroPill(title: L.m(lang, en: "Sync", id: "Sinkron", ms: "Segerak")) {
                    QuranHaptics.selection()
                    QuranWatchSyncService.shared.activateIfNeeded()
                    store.syncWidgetSharedDefaults()
                    if let snap = QuranWidgetSharedBridge.readSnapshot() {
                        QuranWatchSyncService.shared.pushSnapshot(snap, force: true)
                    }
                    store.showToast(L.m(lang, en: "Synced to Apple Watch", id: "Tersinkron ke Apple Watch", ms: "Disegerakkan ke Apple Watch"))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
        }
        .quranEditorialSurface(cornerRadius: 20)
    }

    @ViewBuilder
    private func watchRowBadge(icon: String, tint: Color) -> some View {
        Image(systemName: icon)
            .font(.system(size: 13.5, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 29, height: 29)
            .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    // MARK: - Live Interactive Apple Watch Simulator (Al-Qur'an <-> Dzikir via 1 Button · 3D Moon · Zero Navbar!)

    @ViewBuilder
    private func interactiveWatchSimulator(lang: AppLanguage) -> some View {
        let cfg = store.watchConfig
        let spec = themeSpec(cfg.backdropStyle)

        ZStack(alignment: .trailing) {
            VStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .fill(LinearGradient(colors: [Color(white: 0.58), Color(white: 0.30)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 5, height: 32)

                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(Color(white: 0.38))
                    .frame(width: 3.5, height: 42)
            }
            .offset(x: 4, y: -12)

            ZStack {
                RoundedRectangle(cornerRadius: 46, style: .continuous)
                    .fill(LinearGradient(colors: [Color(white: 0.28), Color(white: 0.12)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(
                        RoundedRectangle(cornerRadius: 46, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.35), Color.white.opacity(0.08)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.1
                            )
                    )

                ZStack {
                    LinearGradient(colors: [spec.top, spec.bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
                    RadialGradient(colors: [spec.glow, .clear], center: UnitPoint(x: 0.80, y: 0.12), startRadius: 4, endRadius: 145)

                    if simIsDzikirMode {
                        simDzikirView(spec: spec, lang: lang)
                    } else if let openedNum = simOpenedSurah {
                        simSurahReaderView(surahNumber: openedNum, spec: spec, lang: lang)
                    } else {
                        simQuranHomeView(spec: spec, lang: lang)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 40, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 40, style: .continuous)
                        .strokeBorder(spec.isLight ? Color.black.opacity(0.08) : Color.white.opacity(0.12), lineWidth: 0.75)
                )
                .padding(7)
            }
            .frame(width: 212, height: 254)
            .shadow(color: Color.black.opacity(isDarkResolved ? 0.34 : 0.15), radius: 14, x: 0, y: 7)
        }
    }

    @ViewBuilder
    private func simMoonOrb(hijriDay: Int) -> some View {
        let nocturnal = store.effectiveTheme.previewTokens(isDark: true)
        ManazilSphericalMoonOrbView(
            illumination: max(0.12, MeManazilLunarStreakWidget.lunarIllumination(for: max(1, hijriDay))),
            orbitalArc: MeManazilLunarStreakWidget.orbitalArc(for: max(1, hijriDay)),
            isTodayActive: true,
            haloPulse: false,
            tokens: nocturnal,
            isDark: true,
            isPaused: false
        )
        .frame(width: 21, height: 21)
    }

    @ViewBuilder
    private func simQuranHomeView(spec: PreviewThemeSpec, lang: AppLanguage) -> some View {
        let hijri = QuranWidgetSharedBridge.canonicalHijriInfo(
            for: Date(),
            methodRaw: store.hijriMethod.rawValue,
            dayOffset: store.hijriDayOffset,
            lang: lang
        )
        let lastNum = store.lastRead?.surahNumber ?? 94
        let lastTitle = repository.surah(lastNum)?.name ?? QuranWidgetSharedBridge.canonicalSurahNames(for: lastNum).latin
        let query = simSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let filteredSurahs: [Surah] = {
            if query.isEmpty { return repository.surahs }
            return repository.surahs.filter {
                $0.name.localizedCaseInsensitiveContains(query)
                    || "\($0.number)".hasPrefix(query)
                    || $0.meaning(for: lang).localizedCaseInsensitiveContains(query)
            }
        }()
        let pillFill = spec.isLight ? Color.black.opacity(0.05) : Color.white.opacity(0.15)
        let cardFill = spec.isLight ? Color.black.opacity(0.036) : Color.white.opacity(0.10)

        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 6) {
                // Header: Real 3D Rotating Moon + Hijri Date + Search + Single Switch Button to Dzikir
                HStack(spacing: 5) {
                    simMoonOrb(hijriDay: hijri.day)

                    Text("\(hijri.day) \(hijri.monthName)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(spec.primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Spacer(minLength: 2)

                    Button {
                        QuranHaptics.selection()
                        withAnimation(.spring(duration: 0.24)) {
                            simSearchActive.toggle()
                            if !simSearchActive { simSearchQuery = "" }
                        }
                    } label: {
                        Image(systemName: simSearchActive ? "xmark" : "magnifyingglass")
                            .font(.system(size: 9.8, weight: .semibold))
                            .foregroundStyle(spec.primaryInk)
                            .frame(width: 26, height: 26)
                            .background(pillFill, in: Circle())
                            .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)

                    // Single Toggle Button -> Dzikir!
                    Button {
                        QuranHaptics.selection()
                        withAnimation(.spring(duration: 0.26)) {
                            simIsDzikirMode = true
                        }
                    } label: {
                        Image(systemName: "circle.dotted")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(spec.primaryInk)
                            .frame(width: 26, height: 26)
                            .background(pillFill, in: Circle())
                            .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 4)

                if simSearchActive {
                    TextField(
                        L.m(lang, en: "Search Surah", id: "Cari Surah", ms: "Cari Surah"),
                        text: $simSearchQuery
                    )
                    .font(.system(size: 10.5))
                    .foregroundStyle(spec.primaryInk)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(.horizontal, 10)
                    .frame(height: 27)
                    .background(pillFill, in: Capsule())
                    .overlay(Capsule().strokeBorder(spec.hairline, lineWidth: 0.7))
                } else {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(.spring(duration: 0.25)) {
                            simOpenedSurah = lastNum
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "book.closed.fill")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(spec.isLight ? spec.accent : spec.primaryInk)
                            Text(lastTitle)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(spec.primaryInk)
                                .lineLimit(1)
                            Spacer(minLength: 2)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(spec.secondaryInk)
                        }
                        .padding(.horizontal, 10)
                        .frame(height: 28)
                        .background(pillFill, in: Capsule())
                        .overlay(Capsule().strokeBorder(spec.hairline, lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 4.5) {
                        Button {
                            QuranHaptics.selection()
                            simBrowseJuz = false
                        } label: {
                            Text("114 Surah")
                                .font(.system(size: 9.8, weight: !simBrowseJuz ? .semibold : .medium))
                                .foregroundStyle(!simBrowseJuz ? spec.primaryInk : spec.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 23)
                                .background(!simBrowseJuz ? pillFill : cardFill, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            QuranHaptics.selection()
                            simBrowseJuz = true
                        } label: {
                            Text(L.m(lang, en: "30 Juz", id: "30 Juz", ms: "30 Juzuk"))
                                .font(.system(size: 9.8, weight: simBrowseJuz ? .semibold : .medium))
                                .foregroundStyle(simBrowseJuz ? spec.primaryInk : spec.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 23)
                                .background(simBrowseJuz ? pillFill : cardFill, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                if simBrowseJuz && !simSearchActive {
                    ForEach(repository.juzSummaries) { j in
                        Button {
                            QuranHaptics.selection()
                            withAnimation(.spring(duration: 0.25)) {
                                simOpenedSurah = j.startSurahNumber
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Juz \(j.juz)")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundStyle(spec.primaryInk)
                                    Text(j.startSurahName)
                                        .font(.system(size: 8.8))
                                        .foregroundStyle(spec.secondaryInk)
                                }
                                Spacer(minLength: 3)
                                Text("\u{200F}\(j.startSurahArabic)")
                                    .font(watchSwiftUIFont(choice: store.watchConfig.arabicFont, size: 13))
                                    .foregroundStyle(spec.primaryInk.opacity(0.9))
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(cardFill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(spec.hairline, lineWidth: 0.6))
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    ForEach(filteredSurahs) { s in
                        Button {
                            QuranHaptics.selection()
                            withAnimation(.spring(duration: 0.25)) {
                                simOpenedSurah = s.number
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("\(s.number). \(s.name)")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundStyle(spec.primaryInk)
                                        .lineLimit(1)
                                    Text("\(s.ayahs.count) \(L.m(lang, en: "verses", id: "ayat", ms: "ayat"))")
                                        .font(.system(size: 8.8).monospacedDigit())
                                        .foregroundStyle(spec.secondaryInk)
                                }
                                Spacer(minLength: 3)
                                Text("\u{200F}\(s.arabicName)")
                                    .font(watchSwiftUIFont(choice: store.watchConfig.arabicFont, size: 13))
                                    .foregroundStyle(spec.primaryInk.opacity(0.9))
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(cardFill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(spec.hairline, lineWidth: 0.6))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 11)
            .padding(.top, 11)
            .padding(.bottom, 14)
        }
    }

    @ViewBuilder
    private func simSurahReaderView(surahNumber: Int, spec: PreviewThemeSpec, lang: AppLanguage) -> some View {
        let cfg = store.watchConfig
        let surahObj = repository.surah(surahNumber)
        let titleText = surahObj?.name ?? QuranWidgetSharedBridge.canonicalSurahNames(for: surahNumber).latin
        let previewArabSize = max(13.5, min(22.0, CGFloat(cfg.arabicFontSize) * 0.78))
        let previewTransSize = max(9.5, min(13.5, CGFloat(cfg.translationFontSize) * 0.84))
        let verses = Array((surahObj?.ayahs ?? []).prefix(14))
        let pillFill = spec.isLight ? Color.black.opacity(0.055) : Color.white.opacity(0.15)

        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Button {
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.25)) {
                        simOpenedSurah = nil
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(spec.primaryInk)
                        .frame(width: 24, height: 24)
                        .background(pillFill, in: Circle())
                        .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)

                Spacer(minLength: 2)

                Button {
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.25)) {
                        simOpenedSurah = nil
                    }
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: "list.bullet")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(spec.secondaryInk)
                        Text(titleText)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(spec.primaryInk)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 8)
                    .frame(height: 23)
                    .background(pillFill, in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer(minLength: 2)

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        store.watchConfig.contentMode = store.watchConfig.contentMode.nextMode
                    }
                } label: {
                    Image(systemName: cfg.contentMode.modeSymbolName)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(spec.primaryInk)
                        .frame(width: 24, height: 24)
                        .background(pillFill, in: Circle())
                        .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 15)
            .padding(.top, 12)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 7) {
                    if surahNumber != 1 && surahNumber != 9 && cfg.contentMode != .translationOnly {
                        Text("\u{200F}بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ")
                            .font(watchSwiftUIFont(choice: cfg.arabicFont, size: max(12.0, previewArabSize - 2.5)))
                            .foregroundStyle(spec.primaryInk.opacity(0.84))
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .environment(\.layoutDirection, .leftToRight)
                    }

                    ForEach(verses) { ay in
                        VStack(spacing: 4) {
                            if cfg.contentMode != .translationOnly {
                                Text(
                                    attributedPreviewVerse(
                                        arabic: ay.arabic,
                                        number: ay.number,
                                        fontChoice: cfg.arabicFont,
                                        fontSize: previewArabSize,
                                        spec: spec
                                    )
                                )
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .environment(\.layoutDirection, .leftToRight)
                            }
                            if cfg.showTransliteration && cfg.contentMode != .translationOnly && !ay.transliteration.isEmpty {
                                Text(ay.transliteration)
                                    .font(.system(size: max(8.5, previewTransSize - 1.0)).italic())
                                    .foregroundStyle(spec.secondaryInk)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            if cfg.contentMode != .arabicOnly {
                                let rawT = ay.translation(for: lang)
                                Text(cfg.contentMode == .translationOnly ? "\(ay.number). \(rawT)" : rawT)
                                    .font(.system(size: previewTransSize))
                                    .foregroundStyle(cfg.contentMode == .translationOnly ? spec.primaryInk : spec.secondaryInk)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        Divider().overlay(spec.hairline)
                    }
                }
                .padding(.horizontal, 11)
                .padding(.bottom, 12)
            }
        }
    }

    @ViewBuilder
    private func simDzikirView(spec: PreviewThemeSpec, lang: AppLanguage) -> some View {
        let dhikrIdx = max(0, min(Self.dhikrCatalog.count - 1, store.tasbihPhraseIndex))
        let dhikr = Self.dhikrCatalog[dhikrIdx]
        let cycle = max(1, store.tasbihCycle)
        let within = store.tasbihCount % cycle
        let displayWithin = (store.tasbihCount > 0 && within == 0) ? cycle : within
        let progress = min(1.0, max(0.0, CGFloat(displayWithin) / CGFloat(cycle)))
        let hijri = QuranWidgetSharedBridge.canonicalHijriInfo(
            for: Date(),
            methodRaw: store.hijriMethod.rawValue,
            dayOffset: store.hijriDayOffset,
            lang: lang
        )
        let pillFill = spec.isLight ? Color.black.opacity(0.055) : Color.white.opacity(0.15)
        let cardFill = spec.isLight ? Color.black.opacity(0.04) : Color.white.opacity(0.11)

        VStack(spacing: 6) {
            // Header: 3D Moon + Phrase Cycle Orb + Reset Orb + Single Switch Button Back to Al-Qur'an!
            HStack(spacing: 5) {
                simMoonOrb(hijriDay: hijri.day)

                Button {
                    QuranHaptics.selection()
                    store.tasbihPhraseIndex = (dhikrIdx + 1) % Self.dhikrCatalog.count
                } label: {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(spec.primaryInk)
                        .frame(width: 25, height: 25)
                        .background(pillFill, in: Circle())
                        .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)

                Spacer(minLength: 2)

                Button {
                    QuranHaptics.selection()
                    store.tasbihCount = 0
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(spec.primaryInk)
                        .frame(width: 25, height: 25)
                        .background(pillFill, in: Circle())
                        .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)

                // Single Toggle Button -> Back to Al-Qur'an!
                Button {
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.26)) {
                        simIsDzikirMode = false
                    }
                } label: {
                    Image(systemName: "book.closed")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(spec.primaryInk)
                        .frame(width: 26, height: 26)
                        .background(pillFill, in: Circle())
                        .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 15)
            .padding(.top, 12)

            // Full Uncut Spacious Dzikir Stage (Zero Clipped Text!)
            Button {
                QuranHaptics.light()
                store.tasbihCount = (store.tasbihCount + 1) % (cycle * 3)
            } label: {
                VStack(spacing: 6) {
                    Spacer(minLength: 0)

                    Text("\u{200F}\(dhikr.arabic)")
                        .font(watchSwiftUIFont(choice: store.watchConfig.arabicFont, size: 15.5))
                        .foregroundStyle(spec.primaryInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                        .environment(\.layoutDirection, .leftToRight)

                    Text(dhikr.latin)
                        .font(.system(size: 9.8, weight: .medium))
                        .foregroundStyle(spec.secondaryInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)

                    Spacer(minLength: 0)

                    VStack(spacing: 4.5) {
                        HStack(alignment: .firstTextBaseline, spacing: 2.5) {
                            Text("\(displayWithin)")
                                .font(.system(size: 24, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(spec.primaryInk)
                            Text("/ \(cycle)")
                                .font(.system(size: 10, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(spec.secondaryInk)
                        }

                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(spec.hairline).frame(height: 3)
                                Capsule()
                                    .fill(spec.isLight ? spec.accent : spec.primaryInk)
                                    .frame(width: max(4, g.size.width * progress), height: 3)
                            }
                        }
                        .frame(height: 3)
                        .padding(.horizontal, 12)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(cardFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(spec.hairline, lineWidth: 0.7))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 10)
            .padding(.bottom, 10)
        }
    }
}
