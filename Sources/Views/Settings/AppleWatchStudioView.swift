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
    @ObservedObject private var watchSync = QuranWatchSyncService.shared
    @AppStorage("alquran.devSimulateWatchConnected") private var devSimulateWatchConnected: Bool = false
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    @Namespace private var watchModeNS
    @Namespace private var watchFontNS
    @Namespace private var watchCycleNS

    let onOpenAppearance: () -> Void

    @State private var simIsDzikirMode: Bool = false
    @State private var simOpenedSurah: Int? = nil
    @State private var simWaveTick: Int = 0
    @State private var simHomeTopBlurProgress: CGFloat = 0.0
    @State private var simReaderTopBlurProgress: CGFloat = 0.0
    @State private var simShowPhraseOverlay: Bool = false
    @State private var simPhraseSlideDir: Int = 1
    @State private var simMoonShimmer: Double = 0.0

    private var isWatchConnected: Bool {
        watchSync.isPaired || watchSync.isReachable || devSimulateWatchConnected
    }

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
        (6, "La hawla wa la quwwata illa billah", "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ"),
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
        case .pureOLED: return "OLED"
        case .softPink: return L.m(lang, en: "Blossom Pink", id: "Pink Muda", ms: "Pink Muda")
        case .rosePink: return "Fuchsia"
        case .crimsonDawn: return L.m(lang, en: "Ruby Red", id: "Merah Delima", ms: "Merah Delima")
        case .amberSahara: return L.m(lang, en: "Amber Gold", id: "Emas", ms: "Emas")
        case .emeraldRawdah: return L.m(lang, en: "Emerald", id: "Zamrud", ms: "Zamrud")
        case .sapphireFajr: return L.m(lang, en: "Sapphire", id: "Biru Safir", ms: "Biru Nilam")
        case .violetLayl: return L.m(lang, en: "Violet", id: "Ungu", ms: "Ungu")
        }
    }

    static func singleWordModeTitle(_ mode: QuranWatchContentMode, lang: AppLanguage) -> String {
        switch mode {
        case .arabicAndTranslation:
            return L.m(lang, en: "Full", id: "Lengkap", ms: "Lengkap")
        case .arabicOnly:
            return "Mushaf"
        case .translationOnly:
            return L.m(lang, en: "Meaning", id: "Arti", ms: "Makna")
        }
    }

    static func directorySummary(config: QuranWatchCustomizationConfig, lang: AppLanguage) -> String {
        "\(themeTitle(config.backdropStyle, lang: lang)) · \(singleWordModeTitle(config.contentMode, lang: lang))"
    }

    var body: some View {
        let lang = store.language
        let connected = isWatchConnected

        VStack(alignment: .leading, spacing: 18) {
            if !connected {
                watchDisconnectedNoticeCard(lang: lang)
            }

            VStack(alignment: .leading, spacing: 18) {
                watchFaceGalleryHeroCard(lang: lang)
                watchQuranSettingsSection(lang: lang)
                watchDzikirSettingsSection(lang: lang)
                watchFacePrayerComplicationsSection(lang: lang)
                watchLanguageAndSyncSection(lang: lang)
            }
            .disabled(!connected)
            .allowsHitTesting(connected)
            .opacity(connected ? 1.0 : 0.44)
        }
        .onAppear {
            watchSync.activateIfNeeded()
        }
    }

    private func watchDisconnectedNoticeCard(lang: AppLanguage) -> some View {
        let t = theme.tokens
        return HStack(alignment: .top, spacing: 13) {
            Image(systemName: "applewatch.radiowaves.left.and.right")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(t.accent)
                .frame(width: 38, height: 38)
                .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            VStack(alignment: .leading, spacing: 3.5) {
                Text(
                    L.m(
                        lang,
                        en: "Apple Watch Not Connected",
                        id: "Apple Watch Belum Terhubung",
                        ms: "Apple Watch Belum Tersambung"
                    )
                )
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(t.primaryInk)

                Text(
                    L.m(
                        lang,
                        en: "Pair and connect your Apple Watch to customize themes, reading view, typography, and Dhikr.",
                        id: "Hubungkan Apple Watch ke iPhone terlebih dahulu agar pengaturan tema, tampilan bacaan, font, dan dzikir aktif.",
                        ms: "Sambungkan Apple Watch ke iPhone terlebih dahulu supaya tetapan tema, paparan bacaan, fon, dan zikir aktif."
                    )
                )
                .font(.system(size: 12.5))
                .foregroundStyle(t.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .quranEditorialSurface(cornerRadius: 20)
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

    private func attributedPreviewContinuousPassage(
        ayahs: [Ayah],
        fontChoice: QuranWatchArabicFont,
        fontSize: CGFloat,
        spec: PreviewThemeSpec
    ) -> AttributedString {
        let vFont = watchSwiftUIFont(choice: fontChoice, size: fontSize)
        let mFont = watchSwiftUIFont(choice: fontChoice, size: max(11.5, fontSize - 1.8))
        var out = AttributedString("\u{200F}")
        out.font = vFont
        out.foregroundColor = spec.primaryInk

        for (idx, ay) in ayahs.enumerated() {
            let prefix = idx == 0 ? "" : " "
            var tRun = AttributedString("\(prefix)\(ay.arabic)\u{00A0}")
            tRun.font = vFont
            tRun.foregroundColor = spec.primaryInk
            out.append(tRun)

            let arabicDigits = Array(Ayah.toArabicDigits(ay.number))
            let reversedJoined = arabicDigits.reversed().map(String.init).joined(separator: "\u{2060}")
            var mRun = AttributedString("\u{202E}\u{FD3F}\u{2060}\(reversedJoined)\u{2060}\u{FD3E}\u{202C}\u{200F}")
            mRun.font = mFont
            mRun.foregroundColor = spec.gold
            out.append(mRun)
        }
        return out
    }

    private func themeSpec(_ style: QuranWatchBackdropStyle) -> PreviewThemeSpec {
        switch style {
        case .pureWhite:
            return .init(
                isLight: true,
                top: .white,
                bottom: Color(red: 0.955, green: 0.960, blue: 0.972),
                glow: Color(red: 0.90, green: 0.93, blue: 0.98).opacity(0.55),
                accent: Color(red: 0.12, green: 0.46, blue: 0.38),
                gold: Color(red: 0.66, green: 0.48, blue: 0.14),
                customInk: Color(red: 0.07, green: 0.08, blue: 0.11)
            )
        case .pureOLED:
            return .init(
                isLight: false,
                top: .black,
                bottom: .black,
                glow: Color.white.opacity(0.04),
                accent: .white,
                gold: Color(red: 0.86, green: 0.69, blue: 0.36)
            )
        case .softPink:
            return .init(
                isLight: true,
                top: Color(red: 1.00, green: 0.945, blue: 0.968),
                bottom: Color(red: 0.982, green: 0.842, blue: 0.900),
                glow: Color.white.opacity(0.62),
                accent: Color(red: 0.84, green: 0.16, blue: 0.48),
                gold: Color(red: 0.78, green: 0.22, blue: 0.48),
                customInk: Color(red: 0.24, green: 0.07, blue: 0.15)
            )
        case .rosePink:
            return .init(
                isLight: false,
                top: Color(red: 0.86, green: 0.10, blue: 0.48),
                bottom: Color(red: 0.36, green: 0.04, blue: 0.20),
                glow: Color(red: 1.00, green: 0.50, blue: 0.78).opacity(0.36),
                accent: Color(red: 1.00, green: 0.74, blue: 0.88),
                gold: Color(red: 1.00, green: 0.85, blue: 0.60)
            )
        case .crimsonDawn:
            return .init(
                isLight: false,
                top: Color(red: 0.68, green: 0.13, blue: 0.13),
                bottom: Color(red: 0.23, green: 0.04, blue: 0.04),
                glow: Color(red: 0.98, green: 0.38, blue: 0.34).opacity(0.30),
                accent: Color(red: 1.00, green: 0.68, blue: 0.64),
                gold: Color(red: 0.98, green: 0.82, blue: 0.50)
            )
        case .amberSahara:
            return .init(
                isLight: false,
                top: Color(red: 0.62, green: 0.38, blue: 0.08),
                bottom: Color(red: 0.20, green: 0.11, blue: 0.02),
                glow: Color(red: 0.98, green: 0.74, blue: 0.30).opacity(0.30),
                accent: Color(red: 1.00, green: 0.82, blue: 0.46),
                gold: Color(red: 0.98, green: 0.85, blue: 0.52)
            )
        case .emeraldRawdah:
            return .init(
                isLight: false,
                top: Color(red: 0.06, green: 0.44, blue: 0.29),
                bottom: Color(red: 0.02, green: 0.14, blue: 0.09),
                glow: Color(red: 0.26, green: 0.84, blue: 0.58).opacity(0.30),
                accent: Color(red: 0.50, green: 0.94, blue: 0.74),
                gold: Color(red: 0.92, green: 0.78, blue: 0.46)
            )
        case .sapphireFajr:
            return .init(
                isLight: false,
                top: Color(red: 0.10, green: 0.32, blue: 0.74),
                bottom: Color(red: 0.03, green: 0.10, blue: 0.26),
                glow: Color(red: 0.38, green: 0.68, blue: 1.00).opacity(0.32),
                accent: Color(red: 0.62, green: 0.84, blue: 1.00),
                gold: Color(red: 0.94, green: 0.78, blue: 0.46)
            )
        case .violetLayl:
            return .init(
                isLight: false,
                top: Color(red: 0.39, green: 0.17, blue: 0.68),
                bottom: Color(red: 0.12, green: 0.04, blue: 0.24),
                glow: Color(red: 0.70, green: 0.48, blue: 1.00).opacity(0.32),
                accent: Color(red: 0.82, green: 0.68, blue: 1.00),
                gold: Color(red: 0.94, green: 0.78, blue: 0.48)
            )
        case .matchAppTheme:
            switch store.effectiveTheme.rawValue {
            case "madinah", "jumuah", "sage", "mist": return themeSpec(.emeraldRawdah)
            case "cobalt", "ramadan": return themeSpec(.sapphireFajr)
            case "violet": return themeSpec(.violetLayl)
            case "fuchsia", "rose", "blossom": return themeSpec(.rosePink)
            case "dusk": return themeSpec(.softPink)
            case "crimson", "eid": return themeSpec(.crimsonDawn)
            case "orange", "vermilion", "persimmon", "dune", "amber": return themeSpec(.amberSahara)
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
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 11) {
                        watchRowBadge(icon: "book.closed", tint: t.accent)
                        Text(L.readingMode(lang))
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text(Self.singleWordModeTitle(cfg.contentMode, lang: lang))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(t.accent)
                    }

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
                                    .padding(.horizontal, 10)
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

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 11) {
                        watchRowBadge(icon: "character", tint: t.accent)
                        Text(L.arabicFont(lang))
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text(cfg.arabicFont.displayTitle)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(t.accent)
                    }

                    QuranHorizontalWheelPicker(
                        options: QuranWatchArabicFont.allCases.map {
                            QuranHorizontalWheelOption(value: $0, label: $0.displayTitle)
                        },
                        selection: Binding(
                            get: { store.watchConfig.arabicFont },
                            set: { next in
                                simIsDzikirMode = false
                                if simOpenedSurah == nil {
                                    simOpenedSurah = store.lastRead?.surahNumber ?? 94
                                }
                                store.watchConfig.arabicFont = next
                            }
                        ),
                        density: .wideLabel,
                        height: 35
                    )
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
    private func simMoonOrb(illumination: Double, diameter: CGFloat = 21, rotationProgress: Double? = nil) -> some View {
        let nocturnal = store.effectiveTheme.previewTokens(isDark: true)
        let clamped = max(0.12, min(1.0, illumination))
        ManazilSphericalMoonOrbView(
            illumination: clamped,
            orbitalArc: rotationProgress ?? clamped,
            isTodayActive: true,
            haloPulse: clamped > 0.96,
            tokens: nocturnal,
            isDark: true,
            isPaused: false
        )
        .frame(width: diameter, height: diameter)
    }

    @ViewBuilder
    private func simTopProgressiveBlur(spec: PreviewThemeSpec, progress: CGFloat, height: CGFloat = 44) -> some View {
        let reveal = Double(min(1.0, max(0.0, progress)))
        ZStack(alignment: .top) {
            WatchStudioVariableTopBlurRepresentable(progress: progress, maxRadius: 8.5)
                .frame(maxWidth: .infinity)
                .frame(height: height)

            LinearGradient(
                stops: [
                    .init(color: spec.top.opacity(spec.isLight ? 0.74 : 0.68), location: 0.0),
                    .init(color: spec.top.opacity(spec.isLight ? 0.46 : 0.42), location: 0.36),
                    .init(color: spec.top.opacity(0.16), location: 0.68),
                    .init(color: spec.top.opacity(0.03), location: 0.88),
                    .init(color: .clear, location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: height)
            .opacity(reveal)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func simQuranHomeView(spec: PreviewThemeSpec, lang: AppLanguage) -> some View {
        let lastNum = store.lastRead?.surahNumber ?? 94
        let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: lastNum)
        let lastTitle = repository.surah(lastNum)?.name ?? canonical.latin
        let lastArabic = repository.surah(lastNum)?.arabicName ?? canonical.arabic
        let pillFill = spec.isLight ? Color.white.opacity(0.76) : Color.white.opacity(0.16)
        let cardFill = spec.isLight ? Color.black.opacity(0.036) : Color.white.opacity(0.095)
        let streakCount = store.streakDays
        let streakIllum = min(1.0, max(0.18, Double(max(1, streakCount % 30 == 0 && streakCount > 0 ? 30 : streakCount % 30)) / 30.0))

        ZStack(alignment: .top) {
            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 5.5) {
                    SimWatchScrollTopProbe(spaceName: "simWatchHomeScrollSpace")
                    Color.clear.frame(height: 33)

                    // Clean Hero Last-Read Capsule with Official App Logo
                    Button {
                        QuranHaptics.selection()
                        withAnimation(.spring(duration: 0.30, bounce: 0.10)) {
                            simOpenedSurah = lastNum
                        }
                    } label: {
                        HStack(spacing: 5.5) {
                            Image("ThuluthCalligraphyMark")
                                .renderingMode(.template)
                                .resizable()
                                .interpolation(.high)
                                .scaledToFit()
                                .foregroundStyle(spec.isLight ? spec.accent : spec.primaryInk)
                                .frame(width: 13, height: 13)

                            Text(lastTitle)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(spec.primaryInk)
                                .lineLimit(1)

                            Spacer(minLength: 2)

                            Text("\u{200F}\(lastArabic)")
                                .font(watchSwiftUIFont(choice: store.watchConfig.arabicFont, size: 12))
                                .foregroundStyle(spec.secondaryInk)
                                .environment(\.layoutDirection, .leftToRight)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(spec.secondaryInk)
                        }
                        .padding(.horizontal, 10)
                        .frame(height: 28)
                        .background(pillFill, in: Capsule())
                        .overlay(Capsule().strokeBorder(spec.hairline, lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)

                    ForEach(repository.surahs) { s in
                        Button {
                            QuranHaptics.selection()
                            withAnimation(.spring(duration: 0.30, bounce: 0.10)) {
                                simOpenedSurah = s.number
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Text("\(s.number)")
                                    .font(.system(size: 9, weight: .semibold, design: .rounded).monospacedDigit())
                                    .foregroundStyle(spec.secondaryInk)
                                    .frame(minWidth: 14, alignment: .leading)

                                Text(s.name)
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(spec.primaryInk)
                                    .lineLimit(1)

                                Spacer(minLength: 3)

                                Text("\u{200F}\(s.arabicName)")
                                    .font(watchSwiftUIFont(choice: store.watchConfig.arabicFont, size: 12.5))
                                    .foregroundStyle(spec.primaryInk.opacity(0.88))
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                            .padding(.horizontal, 9.5)
                            .frame(height: 28)
                            .background(cardFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(spec.hairline, lineWidth: 0.6))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 11)
                .padding(.bottom, 14)
            }
            .coordinateSpace(name: "simWatchHomeScrollSpace")
            .onPreferenceChange(SimWatchTopBlurPreferenceKey.self) { step in
                let next = CGFloat(step) / 24.0
                if abs(simHomeTopBlurProgress - next) > 0.01 {
                    simHomeTopBlurProgress = next
                }
            }

            simTopProgressiveBlur(spec: spec, progress: simHomeTopBlurProgress, height: 44)

            // Floating Header: 3D Streak Moon + Bespoke Tasbih Prayer-Beads Button!
            HStack(spacing: 5) {
                simMoonOrb(illumination: streakIllum)

                if streakCount > 0 {
                    Text("\(streakCount)")
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(spec.secondaryInk)
                }

                Spacer(minLength: 2)

                Button {
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.30, bounce: 0.10)) {
                        simIsDzikirMode = true
                    }
                } label: {
                    SimWatchTasbihBeadsGlyph(size: 13.5, color: spec.primaryInk)
                        .frame(width: 25, height: 25)
                        .background(.ultraThinMaterial, in: Circle())
                        .background(pillFill, in: Circle())
                        .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.top, 9)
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
        let pillFill = spec.isLight ? Color.white.opacity(0.76) : Color.white.opacity(0.16)
        let isContinuousMushaf = (cfg.contentMode == .arabicOnly)

        // Full-Screen Edge-to-Edge ZStack — Verses Scroll All the Way Behind the Blurred Floating Top Controls!
        ZStack(alignment: .top) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 7) {
                    SimWatchScrollTopProbe(spaceName: "simWatchReaderScrollSpace")
                    Color.clear.frame(height: 33)

                    if surahNumber != 1 && surahNumber != 9 && cfg.contentMode != .translationOnly {
                        Text("\u{200F}بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ")
                            .font(watchSwiftUIFont(choice: cfg.arabicFont, size: max(12.0, previewArabSize - 2.5)))
                            .foregroundStyle(spec.primaryInk.opacity(0.84))
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .environment(\.layoutDirection, .leftToRight)
                    }

                    if isContinuousMushaf {
                        Text(
                            attributedPreviewContinuousPassage(
                                ayahs: verses,
                                fontChoice: cfg.arabicFont,
                                fontSize: previewArabSize,
                                spec: spec
                            )
                        )
                        .multilineTextAlignment(.trailing)
                        .lineSpacing(4.2)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .environment(\.layoutDirection, .leftToRight)
                    } else {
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
                }
                .padding(.horizontal, 11)
                .padding(.bottom, 16)
            }
            .coordinateSpace(name: "simWatchReaderScrollSpace")
            .onPreferenceChange(SimWatchTopBlurPreferenceKey.self) { step in
                let next = CGFloat(step) / 24.0
                if abs(simReaderTopBlurProgress - next) > 0.01 {
                    simReaderTopBlurProgress = next
                }
            }
            .onAppear { simReaderTopBlurProgress = 0.0 }

            simTopProgressiveBlur(spec: spec, progress: simReaderTopBlurProgress, height: 46)

            // Floating Frosted Liquid Glass Controls: [ < ] · [ Icon-Free Surah Name ] · [ Mode ]
            HStack(spacing: 4) {
                Button {
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.30, bounce: 0.10)) {
                        simOpenedSurah = nil
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(spec.primaryInk)
                        .frame(width: 24, height: 24)
                        .background(.ultraThinMaterial, in: Circle())
                        .background(pillFill, in: Circle())
                        .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)

                Spacer(minLength: 2)

                Button {
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.30, bounce: 0.10)) {
                        simOpenedSurah = nil
                    }
                } label: {
                    Text(titleText)
                        .font(.system(size: 10.2, weight: .semibold))
                        .foregroundStyle(spec.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 11)
                        .frame(height: 23)
                        .background(.ultraThinMaterial, in: Capsule())
                        .background(pillFill, in: Capsule())
                        .overlay(Capsule().strokeBorder(spec.hairline, lineWidth: 0.6))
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
                        .font(.system(size: 9.8, weight: .semibold))
                        .foregroundStyle(spec.primaryInk)
                        .frame(width: 24, height: 24)
                        .background(.ultraThinMaterial, in: Circle())
                        .background(pillFill, in: Capsule())
                        .overlay(Circle().strokeBorder(spec.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)
            }
            .environment(\.colorScheme, spec.isLight ? .light : .dark)
            .padding(.horizontal, 14)
            .padding(.top, 9)
        }
    }

    @ViewBuilder
    private func simDzikirView(spec: PreviewThemeSpec, lang: AppLanguage) -> some View {
        let dhikrIdx = max(0, min(Self.dhikrCatalog.count - 1, store.tasbihPhraseIndex))
        let dhikr = Self.dhikrCatalog[dhikrIdx]
        let cycle = max(1, store.tasbihCycle)
        let within = store.tasbihCount % cycle
        let completedJustNow = (store.tasbihCount > 0 && within == 0)
        let displayWithin = completedJustNow ? cycle : within
        let progress = Double(displayWithin) / Double(cycle)
        let completedRounds = store.tasbihCount / cycle
        let centralLunarIllum = 0.24 + 0.76 * progress
        let spaceFill = Color.white.opacity(0.14)
        let spaceBorder = Color.white.opacity(0.16)
        let spaceGold = Color(red: 0.96, green: 0.82, blue: 0.54)

        ZStack {
            // Real Deep Outer-Space Starfield & Star-Resolved Milky Way Backdrop
            SimWatchDeepSpaceCosmosView(themeTint: spec.isLight ? spec.accent : spec.top)

            VStack(spacing: 0) {
                // Top clearance for symmetric floating circular buttons (Top-Left Phrase Orb & Top-Right Al-Qur'an Orb)
                Color.clear.frame(height: 36)

                // Center Hero Tap Zone: 3D Animated Crater-Terminator Moon & Counter Side-by-Side (`Sebelah-sebelahan`)!
                ZStack {
                    Color.white.opacity(0.001)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    HStack(alignment: .center, spacing: 11) {
                        SimWatchGlowingDeepSpaceMoon(
                            illumination: centralLunarIllum,
                            rotationStep: store.tasbihCount,
                            diameter: 66,
                            isFullMoonMilestone: completedJustNow,
                            tapShimmer: simMoonShimmer
                        )

                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(displayWithin)")
                                .font(.system(size: 29, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(Color.white)
                                .contentTransition(.numericText(value: Double(displayWithin)))
                                .lineLimit(1)
                                .minimumScaleFactor(0.70)

                            HStack(alignment: .firstTextBaseline, spacing: 2.5) {
                                Text("/\(cycle)")
                                    .font(.system(size: 10.2, weight: .medium, design: .rounded).monospacedDigit())
                                    .foregroundStyle(Color.white.opacity(0.56))
                                    .contentTransition(.numericText(value: Double(cycle)))

                                if completedRounds > 0 {
                                    Text("· \(completedRounds)×")
                                        .font(.system(size: 9.4, weight: .semibold, design: .rounded).monospacedDigit())
                                        .foregroundStyle(spaceGold)
                                        .contentTransition(.numericText(value: Double(completedRounds)))
                                }
                            }
                        }
                        .frame(minWidth: 38, alignment: .leading)
                    }
                    .padding(.horizontal, 10)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    guard !simShowPhraseOverlay else { return }
                    QuranHaptics.light()
                    store.tasbihCount = (store.tasbihCount + 1) % (cycle * 4)
                    simWaveTick &+= 1
                }
                .onLongPressGesture(minimumDuration: 0.5) {
                    guard !simShowPhraseOverlay else { return }
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.3)) {
                        store.tasbihCount = 0
                    }
                }

                // Bottom Sacred Arabic Calligraphy (`ARAB TETEP DI BAWAH` — Pure Floating Calligraphy in Space!)
                SimWatchAutoMarqueeText(
                    text: dhikr.arabic,
                    font: watchSwiftUIFont(choice: store.watchConfig.arabicFont, size: 14.5),
                    color: Color(red: 0.985, green: 0.975, blue: 0.935),
                    isRTL: true,
                    height: 20
                )
                .shadow(color: Color.black.opacity(0.70), radius: 3, x: 0, y: 1)
                .id("sim-ar-\(dhikrIdx)")
                .transition(
                    .asymmetric(
                        insertion: .offset(x: CGFloat(simPhraseSlideDir) * 14).combined(with: .opacity),
                        removal: .offset(x: CGFloat(-simPhraseSlideDir) * 14).combined(with: .opacity)
                    )
                )
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
                .allowsHitTesting(false)
            }
            .blur(radius: simShowPhraseOverlay ? 4.8 : 0)
            .scaleEffect(simShowPhraseOverlay ? 0.96 : 1.0)
            .opacity(simShowPhraseOverlay ? 0.34 : 1.0)
            .allowsHitTesting(!simShowPhraseOverlay)
            .gesture(
                DragGesture(minimumDistance: 18)
                    .onEnded { val in
                        guard !simShowPhraseOverlay else { return }
                        if abs(val.translation.width) > abs(val.translation.height) * 1.2 {
                            let total = Self.dhikrCatalog.count
                            if val.translation.width < -18 {
                                QuranHaptics.selection()
                                simPhraseSlideDir = 1
                                withAnimation(.spring(duration: 0.30, bounce: 0.12)) {
                                    store.tasbihPhraseIndex = (dhikrIdx + 1) % total
                                }
                            } else if val.translation.width > 18 {
                                QuranHaptics.selection()
                                simPhraseSlideDir = -1
                                withAnimation(.spring(duration: 0.30, bounce: 0.12)) {
                                    store.tasbihPhraseIndex = (dhikrIdx - 1 + total) % total
                                }
                            }
                        }
                    }
            )

            // 1-Tap Frosted Liquid Glass Phrase Overlay Right Over the Softly Blurred Glowing Moon!
            if simShowPhraseOverlay {
                ZStack {
                    Color.black.opacity(0.34)
                        .onTapGesture {
                            withAnimation(.spring(duration: 0.26)) {
                                simShowPhraseOverlay = false
                            }
                        }

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 5) {
                            Color.clear.frame(height: 36)
                            ForEach(Self.dhikrCatalog, id: \.index) { item in
                                let sel = (item.index == dhikrIdx)
                                Button {
                                    QuranHaptics.selection()
                                    simPhraseSlideDir = item.index >= dhikrIdx ? 1 : -1
                                    withAnimation(.spring(duration: 0.28, bounce: 0.10)) {
                                        store.tasbihPhraseIndex = item.index
                                        simShowPhraseOverlay = false
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        SimWatchAutoMarqueeText(
                                            text: item.arabic,
                                            font: watchSwiftUIFont(choice: store.watchConfig.arabicFont, size: 12),
                                            color: sel ? Color(red: 1.0, green: 0.94, blue: 0.78) : Color.white.opacity(0.90),
                                            isRTL: true,
                                            height: 17
                                        )

                                        SimWatchAutoMarqueeText(
                                            text: item.latin,
                                            font: .system(size: 9.5, weight: sel ? .semibold : .medium),
                                            color: sel ? Color.white : Color.white.opacity(0.70),
                                            isRTL: false,
                                            height: 14
                                        )
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                                    .background(Color.white.opacity(sel ? 0.21 : 0.09), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .strokeBorder(sel ? spaceGold.opacity(0.55) : Color.white.opacity(0.14), lineWidth: sel ? 0.9 : 0.7)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                            Color.clear.frame(height: 8)
                        }
                        .padding(.horizontal, 10)
                    }
                    .environment(\.colorScheme, .dark)
                }
                .transition(.opacity.combined(with: .scale(scale: 0.94)))
                .zIndex(10)
            }

            // Symmetric Floating Top Circular Liquid Glass Orbs:
            // Top-Left (`Pojok Kiri Atas`): Small Circular Phrase Picker Button (`Buletan Kecil`)
            // Top-Right (`Pojok Kanan Atas`): Official Al-Qur'an Mode Switcher (or 33/99 Cycle Target inside overlay!)
            VStack {
                HStack(alignment: .center, spacing: 4) {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(.spring(duration: 0.28, bounce: 0.10)) {
                            simShowPhraseOverlay.toggle()
                        }
                    } label: {
                        Image(systemName: simShowPhraseOverlay ? "xmark" : "list.bullet")
                            .font(.system(size: 9.8, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .frame(width: 25, height: 25)
                            .background(.ultraThinMaterial, in: Circle())
                            .background(spaceFill, in: Circle())
                            .overlay(Circle().strokeBorder(spaceBorder, lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 2)

                    if simShowPhraseOverlay {
                        Button {
                            QuranHaptics.selection()
                            withAnimation(.spring(duration: 0.26)) {
                                store.tasbihCycle = (store.tasbihCycle == 33) ? 99 : 33
                            }
                        } label: {
                            Text("\(cycle)")
                                .font(.system(size: 9.8, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(Color.white)
                                .padding(.horizontal, 8)
                                .frame(height: 24)
                                .background(.ultraThinMaterial, in: Capsule())
                                .background(spaceFill, in: Capsule())
                                .overlay(Capsule().strokeBorder(spaceBorder, lineWidth: 0.7))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button {
                            QuranHaptics.selection()
                            withAnimation(.spring(duration: 0.30, bounce: 0.10)) {
                                simShowPhraseOverlay = false
                                simIsDzikirMode = false
                            }
                        } label: {
                            Image("ThuluthCalligraphyMark")
                                .renderingMode(.template)
                                .resizable()
                                .interpolation(.high)
                                .scaledToFit()
                                .foregroundStyle(Color.white)
                                .frame(width: 14, height: 14)
                                .frame(width: 25, height: 25)
                                .background(.ultraThinMaterial, in: Circle())
                                .background(spaceFill, in: Circle())
                                .overlay(Circle().strokeBorder(spaceBorder, lineWidth: 0.7))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .environment(\.colorScheme, .dark)
                .padding(.horizontal, 14)
                .padding(.top, 9)

                Spacer(minLength: 0)
            }
            .zIndex(20)
        }
    }
}

private enum SimWatchDeepSpaceBackdropCache {
    private static let totalRotationSlots = 720
    private static let mapW = 512
    private static let mapH = 256
    private static let dim = 160
    private static let lock = NSLock()
    private static var milkyWayImage: CGImage? = nil
    private static var equirectMap: SimLunarEquirectMap? = nil
    private static var sphereLUT: SimSphereLUT? = nil
    private static var litMoonCache: [Int: CGImage] = [:]
    private static var litCacheOrder: [Int] = []

    private struct SimLunarEquirectMap {
        let albedo: [Float]
        let basalt: [Float]
        let dEast: [Float]
        let dNorth: [Float]
    }

    private struct SimSphereLUT {
        let count: Int
        let indices: [Int]
        let edgeAlpha: [Float]
        let vnx: [Float]; let vny: [Float]; let vnz: [Float]
        let eastX: [Float]; let eastY: [Float]; let eastZ: [Float]
        let northX: [Float]; let northY: [Float]; let northZ: [Float]
        let baseLonTexX: [Float]
        let latRow0: [Int]; let latRow1: [Int]; let latFrac: [Float]
    }

    private struct Crater3D {
        let ux: Double; let uy: Double; let uz: Double
        let chordRad: Double; let minDot: Double; let depth: Double; let rimLift: Double
        let hasPeak: Bool; let darkFloor: Bool
    }

    private static let craters3D: [Crater3D] = {
        func make(lat: Double, lon: Double, radDeg: Double, depth: Double, rim: Double, peak: Bool, dark: Bool = false) -> Crater3D {
            let latR = lat * .pi / 180.0, lonR = lon * .pi / 180.0
            let uy = -sin(latR), cl = cos(latR), ux = cl * sin(lonR), uz = cl * cos(lonR)
            let cRad = max(0.022, 2.0 * sin((radDeg * .pi / 180.0) * 0.5))
            let outer = cRad * 1.46
            return Crater3D(ux: ux, uy: uy, uz: uz, chordRad: cRad, minDot: 1.0 - 0.5 * outer * outer, depth: depth, rimLift: rim, hasPeak: peak, darkFloor: dark)
        }
        var list: [Crater3D] = [
            make(lat: -43.3, lon: -11.2, radDeg: 4.1, depth: 0.31, rim: 0.15, peak: true),
            make(lat:   9.6, lon: -20.1, radDeg: 4.5, depth: 0.33, rim: 0.16, peak: true),
            make(lat:  51.6, lon:  -9.3, radDeg: 4.6, depth: 0.25, rim: 0.14, peak: false, dark: true),
            make(lat: -58.4, lon: -14.4, radDeg: 7.6, depth: 0.29, rim: 0.13, peak: false),
            make(lat: -11.4, lon:  26.4, radDeg: 4.4, depth: 0.30, rim: 0.14, peak: true),
            make(lat: -13.2, lon:  24.0, radDeg: 4.1, depth: 0.25, rim: 0.12, peak: true),
            make(lat: -18.0, lon:  23.6, radDeg: 4.3, depth: 0.24, rim: 0.11, peak: false),
            make(lat:  -8.9, lon:  60.9, radDeg: 5.2, depth: 0.29, rim: 0.14, peak: true),
            make(lat: -25.3, lon:  60.4, radDeg: 5.8, depth: 0.28, rim: 0.13, peak: true),
            make(lat:  -5.2, lon: -68.6, radDeg: 6.2, depth: 0.25, rim: 0.12, peak: false, dark: true),
            make(lat: -17.5, lon: -39.9, radDeg: 4.6, depth: 0.25, rim: 0.12, peak: true),
            make(lat:  23.7, lon: -47.4, radDeg: 2.8, depth: 0.31, rim: 0.15, peak: true),
            make(lat:   8.1, lon: -38.0, radDeg: 2.6, depth: 0.27, rim: 0.13, peak: false),
            make(lat:  29.7, lon:  -4.0, radDeg: 3.9, depth: 0.24, rim: 0.12, peak: false, dark: true),
            make(lat:  33.9, lon:   1.2, radDeg: 2.9, depth: 0.27, rim: 0.13, peak: true),
            make(lat:  14.5, lon: -11.3, radDeg: 3.0, depth: 0.27, rim: 0.13, peak: true),
            make(lat:  31.8, lon:  29.9, radDeg: 4.3, depth: 0.23, rim: 0.11, peak: false),
            make(lat:  27.7, lon:  55.5, radDeg: 4.9, depth: 0.26, rim: 0.12, peak: true),
            make(lat:  -9.2, lon:  -1.9, radDeg: 5.5, depth: 0.25, rim: 0.11, peak: false),
            make(lat: -13.4, lon:  -2.8, radDeg: 4.6, depth: 0.26, rim: 0.12, peak: true),
            make(lat: -18.2, lon:  -1.9, radDeg: 4.3, depth: 0.28, rim: 0.13, peak: true),
            make(lat: -11.2, lon:   4.1, radDeg: 4.9, depth: 0.26, rim: 0.12, peak: true),
            make(lat: -20.4, lon: 129.1, radDeg: 6.0, depth: 0.31, rim: 0.14, peak: true, dark: true),
            make(lat:  11.4, lon: 142.0, radDeg: 3.6, depth: 0.29, rim: 0.14, peak: true)
        ]
        for k in 0..<28 {
            let h1 = hash2D(k &* 41 &+ 7, 113), h2 = hash2D(k &* 59 &+ 13, 157), h3 = hash2D(k &* 73 &+ 19, 199)
            let rad = 2.2 + 3.4 * pow(h3, 1.7)
            list.append(make(lat: -64.0 + 112.0 * pow(h1, 1.35), lon: -175.0 + 350.0 * h2, radDeg: rad, depth: 0.18 + 0.09 * h3, rim: 0.085 + 0.04 * h3, peak: rad > 4.4))
        }
        return list
    }()

    @inline(__always)
    static func hash2D(_ ix: Int, _ iy: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Double(n & 0x7fffffff) / Double(0x7fffffff)
    }

    private static func valueNoise(_ x: Double, _ y: Double) -> Double {
        let ix = Int(floor(x)), iy = Int(floor(y))
        let fx = x - floor(x), fy = y - floor(y)
        let ux = fx * fx * (3.0 - 2.0 * fx), uy = fy * fy * (3.0 - 2.0 * fy)
        let a = hash2D(ix, iy), b = hash2D(ix + 1, iy), c = hash2D(ix, iy + 1), d = hash2D(ix + 1, iy + 1)
        return (a * (1.0 - ux) + b * ux) * (1.0 - uy) + (c * (1.0 - ux) + d * ux) * uy
    }

    private static func fbm(_ x: Double, _ y: Double, octaves: Int = 5) -> Double {
        var sum = 0.0, amp = 0.5, freq = 1.0, norm = 0.0
        for _ in 0..<octaves {
            sum += amp * valueNoise(x * freq, y * freq)
            norm += amp; amp *= 0.5; freq *= 2.07
        }
        return sum / max(0.0001, norm)
    }

    private static func wrapLon(_ d: Double) -> Double {
        var r = fmod(d + 180.0, 360.0)
        if r < 0 { r += 360.0 }
        return r - 180.0
    }

    private static func ensureMapAndLUT() -> (SimLunarEquirectMap, SimSphereLUT) {
        lock.lock()
        if let m = equirectMap, let lut = sphereLUT {
            lock.unlock()
            return (m, lut)
        }
        lock.unlock()

        let maria: [(lat: Double, lon: Double, rLat: Double, rLon: Double, depth: Double)] = [
            (33, -17, 21, 24, 0.33), (27, 18, 18, 20, 0.35), (9, 30, 18, 22, 0.34),
            (17, 58, 12, 14, 0.36), (-4, 50, 17, 16, 0.29), (-15, 34, 12, 13, 0.28),
            (18, -44, 28, 24, 0.31), (-4, -42, 22, 20, 0.29), (-20, -15, 18, 19, 0.29),
            (-24, -39, 12, 13, 0.30), (56, -2, 9, 38, 0.24), (7, 12, 9, 10, 0.25),
            (28, 146, 15, 16, 0.26), (-19, -95, 16, 16, 0.27), (-33, 162, 19, 22, 0.24)
        ]
        let rays: [(lat: Double, lon: Double, core: Double, reach: Double, str: Double, freq: Double)] = [
            (-43.3, -11.2, 3.3, 62.0, 0.27, 18.0), (9.6, -20.1, 3.6, 36.0, 0.24, 14.0),
            (8.1, -38.0, 2.3, 22.0, 0.19, 11.0), (23.7, -47.4, 2.1, 17.0, 0.28, 9.0)
        ]

        let total = mapW * mapH
        var albMap = [Float](repeating: 0, count: total)
        var basMap = [Float](repeating: 0, count: total)
        var dEMap = [Float](repeating: 0, count: total)
        var dNMap = [Float](repeating: 0, count: total)

        for v in 0..<mapH {
            let latRad = ((Double(v) + 0.5) / Double(mapH) - 0.5) * .pi
            let sinLat = sin(latRad), cosLat = max(0.0005, cos(latRad))
            let by = -sinLat, latDeg = latRad * 180.0 / .pi
            for u in 0..<mapW {
                let lonRad = (Double(u) / Double(mapW)) * (2.0 * .pi) - .pi
                let sinLon = sin(lonRad), cosLon = cos(lonRad)
                let bx = cosLat * sinLon, bz = cosLat * cosLon
                let lonDeg = lonRad * 180.0 / .pi
                let tex = cosLon, tez = -sinLon
                let tnx = -sinLat * sinLon, tny = -cosLat, tnz = -sinLat * cosLon

                let warpX = fbm(bx * 3.2 + 4.1, by * 3.2 + bz * 2.2, octaves: 4) - 0.5
                let warpY = fbm(bx * 2.2 - bz * 3.2, by * 3.2 + 9.3, octaves: 4) - 0.5
                let wLat = latDeg + warpX * 14.5, wLon = lonDeg + warpY * 17.5 / max(0.35, cosLat)

                var mareMask = 0.0
                for m in maria {
                    let dist = hypot((wLat - m.lat) / m.rLat, wrapLon(wLon - m.lon) / m.rLon)
                    if dist < 1.38 {
                        let fo = max(0.0, min(1.0, (1.32 - dist) / 0.88))
                        mareMask += fo * fo * (3.0 - 2.0 * fo) * m.depth * (1.0 - mareMask * 0.68)
                    }
                }
                mareMask = min(0.43, mareMask)

                let fineReg = fbm(bx * 5.6 + 11.0, by * 5.6 + bz * 3.9 + 5.0, octaves: 5)
                let m0 = fbm(bx * 15.5 + 23.0, by * 15.5 - bz * 10.4 + 17.0, octaves: 4)
                let mX = fbm((bx + 0.012) * 15.5 + 23.0, by * 15.5 - bz * 10.4 + 17.0, octaves: 4)
                let mY = fbm(bx * 15.5 + 23.0, (by + 0.012) * 15.5 - bz * 10.4 + 17.0, octaves: 4)
                let mZ = fbm(bx * 15.5 + 23.0, by * 15.5 - (bz + 0.012) * 10.4 + 17.0, octaves: 4)

                let bScale = 0.025 + 0.125 * max(0.0, 1.0 - mareMask * 2.35)
                var gbx = (mX - m0) * 10.0 * bScale
                var gby = (mY - m0) * 10.0 * bScale
                var gbz = (mZ - m0) * 10.0 * bScale

                var albedo = 0.86 + 0.13 * fineReg
                let mareDet = fbm(bx * 8.2 + 31.0, by * 8.2 + bz * 6.3 + 47.0, octaves: 4)
                albedo -= mareMask * (0.78 + 0.28 * (0.5 - mareDet))

                for rc in rays {
                    let dLat = latDeg - rc.lat, dLon = wrapLon(lonDeg - rc.lon) * cos(rc.lat * .pi / 180.0)
                    let dist = hypot(dLat, dLon)
                    if dist < rc.reach && dist > rc.core * 0.45 {
                        let ang = atan2(dLat, dLon)
                        let rn = fbm(cos(ang) * rc.freq + rc.lat, sin(ang) * rc.freq + rc.lon, octaves: 3)
                        albedo += rc.str * max(0.0, rn - 0.46) * 2.15 * pow(max(0.0, 1.0 - dist / rc.reach), 1.55)
                    }
                }

                for c in craters3D {
                    let dot = bx * c.ux + by * c.uy + bz * c.uz
                    guard dot > c.minDot else { continue }
                    let uDist = sqrt(max(0.0, 2.0 * (1.0 - dot))) / c.chordRad
                    guard uDist < 1.46 else { continue }
                    var tx = bx - dot * c.ux, ty = by - dot * c.uy, tz = bz - dot * c.uz
                    let tLen = sqrt(tx * tx + ty * ty + tz * tz)
                    if tLen > 0.00001 { tx /= tLen; ty /= tLen; tz /= tLen }
                    var dH = 0.0
                    if uDist < 0.78 {
                        dH = 2.15 * c.depth * (uDist / 0.78)
                        if c.hasPeak && uDist < 0.28 {
                            let pw = uDist / 0.14
                            dH -= 1.35 * c.depth * pw * exp(-pw * pw)
                            albedo += 0.12 * exp(-pw * pw)
                        }
                        if c.darkFloor { albedo = min(albedo, 0.42 + 0.05 * fineReg) }
                    } else if uDist < 1.0 {
                        let s = (uDist - 0.78) / 0.22
                        dH = (c.depth + c.rimLift) * 4.2 * s * (1.0 - s)
                        albedo += 0.15 * exp(-pow((uDist - 0.98) / 0.10, 2.0))
                    } else {
                        let s = (uDist - 1.0) / 0.46
                        dH = -c.rimLift * 3.1 * (1.0 - s) * (1.0 - s)
                        albedo += 0.07 * (1.0 - s) * (1.0 - s)
                    }
                    gbx -= dH * tx; gby -= dH * ty; gbz -= dH * tz
                }

                let idx = v * mapW + u
                albMap[idx] = Float(max(0.24, min(1.04, albedo)))
                basMap[idx] = Float(min(1.0, mareMask * 1.85))
                dEMap[idx] = Float(gbx * tex + gbz * tez)
                dNMap[idx] = Float(gbx * tnx + gby * tny + gbz * tnz)
            }
        }

        let rollR = -4.2 * .pi / 180.0, pitchR = 5.6 * .pi / 180.0
        let cR = cos(rollR), sR = sin(rollR), cP = cos(pitchR), sP = sin(pitchR)
        let invR = 2.0 / Double(dim)

        var indices: [Int] = [], edgeA: [Float] = []
        var vnx: [Float] = [], vny: [Float] = [], vnz: [Float] = []
        var eX: [Float] = [], eY: [Float] = [], eZ: [Float] = []
        var nX: [Float] = [], nY: [Float] = [], nZ: [Float] = []
        var bLon: [Float] = [], lR0: [Int] = [], lR1: [Int] = [], lFr: [Float] = []

        for py in 0..<dim {
            let ny = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Double(px) + 0.5) * invR - 1.0
                let r2 = nx * nx + ny * ny
                guard r2 <= 1.0 else { continue }
                let nz = sqrt(max(0.0, 1.0 - r2))

                let x1 = nx * cR - ny * sR, y1 = nx * sR + ny * cR
                let ax = x1, ay = y1 * cP - nz * sP, az = y1 * sP + nz * cP
                let latRad = asin(max(-1.0, min(1.0, -ay)))
                let cosLat = max(0.0005, cos(latRad))
                let sinB = ax / cosLat, cosB = az / cosLat
                let baseLonRad = atan2(ax, az)

                let ey1 = -sinB * sP, ez1 = -sinB * cP
                let evx = cosB * cR + ey1 * sR, evy = -cosB * sR + ey1 * cR, evz = ez1

                let nax = ay * sinB, nay = -cosLat, naz = ay * cosB
                let ny1 = nay * cP + naz * sP, nz1 = -nay * sP + naz * cP
                let nvx = nax * cR + ny1 * sR, nvy = -nax * sR + ny1 * cR, nvz = nz1

                let lon01 = (baseLonRad / (2.0 * .pi)) + 0.5
                let latC = ((latRad / .pi) + 0.5) * Double(mapH) - 0.5
                let r0 = max(0, min(mapH - 1, Int(floor(latC))))
                let r1 = min(mapH - 1, r0 + 1)

                indices.append((py * dim + px) * 4)
                edgeA.append(Float(max(0.0, min(1.0, (1.0 - sqrt(r2)) * Double(dim) * 0.54))))
                vnx.append(Float(nx)); vny.append(Float(ny)); vnz.append(Float(nz))
                eX.append(Float(evx)); eY.append(Float(evy)); eZ.append(Float(evz))
                nX.append(Float(nvx)); nY.append(Float(nvy)); nZ.append(Float(nvz))
                bLon.append(Float(lon01 * Double(mapW)))
                lR0.append(r0 * mapW); lR1.append(r1 * mapW)
                lFr.append(Float(max(0.0, min(1.0, latC - Double(r0)))))
            }
        }

        let m = SimLunarEquirectMap(albedo: albMap, basalt: basMap, dEast: dEMap, dNorth: dNMap)
        let lut = SimSphereLUT(
            count: indices.count, indices: indices, edgeAlpha: edgeA,
            vnx: vnx, vny: vny, vnz: vnz, eastX: eX, eastY: eY, eastZ: eZ,
            northX: nX, northY: nY, northZ: nZ, baseLonTexX: bLon,
            latRow0: lR0, latRow1: lR1, latFrac: lFr
        )
        lock.lock()
        equirectMap = m
        sphereLUT = lut
        lock.unlock()
        return (m, lut)
    }

    static func continuousLitMoonImage(illumination rawIllum: Double, rotationRadians: Double) -> CGImage? {
        let clamped = min(1.0, max(0.08, rawIllum))
        let twoPi = 2.0 * Double.pi
        var wrapped = fmod(rotationRadians, twoPi)
        if wrapped < 0 { wrapped += twoPi }
        let slot = Int((wrapped / twoPi) * Double(totalRotationSlots)) % totalRotationSlots
        let bucket = slot * 256 + Int((clamped * 120.0).rounded())

        lock.lock()
        if let hit = litMoonCache[bucket] { lock.unlock(); return hit }
        lock.unlock()

        let (map, lut) = ensureMapAndLUT()
        let qRot = (Double(slot) / Double(totalRotationSlots)) * twoPi
        let texShift = Float((qRot / twoPi) * Double(mapW))
        let mask = mapW - 1
        let mapWf = Float(mapW)

        let phaseAngle = acos(max(-1.0, min(1.0, 2.0 * clamped - 1.0)))
        let rlx = sin(phaseAngle), rly = -0.105 + 0.042 * sin(qRot), rlz = cos(phaseAngle)
        let lLen = sqrt(rlx * rlx + rly * rly + rlz * rlz)
        let lx = Float(rlx / lLen), ly = Float(rly / lLen), lz = Float(rlz / lLen)

        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)
        for i in 0..<lut.count {
            var tx = lut.baseLonTexX[i] - texShift
            while tx < 0 { tx += mapWf }
            while tx >= mapWf { tx -= mapWf }
            let u0 = Int(tx) & mask, u1 = (u0 + 1) & mask
            let uf = tx - Float(Int(tx)), invUf = 1.0 - uf
            let r0 = lut.latRow0[i], r1 = lut.latRow1[i]
            let vf = lut.latFrac[i], invVf = 1.0 - vf

            let i00 = r0 + u0, i10 = r0 + u1, i01 = r1 + u0, i11 = r1 + u1
            let w00 = invUf * invVf, w10 = uf * invVf, w01 = invUf * vf, w11 = uf * vf

            let alb = map.albedo[i00] * w00 + map.albedo[i10] * w10 + map.albedo[i01] * w01 + map.albedo[i11] * w11
            let bas = map.basalt[i00] * w00 + map.basalt[i10] * w10 + map.basalt[i01] * w01 + map.basalt[i11] * w11
            let dE  = map.dEast[i00]  * w00 + map.dEast[i10]  * w10 + map.dEast[i01]  * w01 + map.dEast[i11]  * w11
            let dN  = map.dNorth[i00] * w00 + map.dNorth[i10] * w10 + map.dNorth[i01] * w01 + map.dNorth[i11] * w11

            var nx = lut.vnx[i] + dE * lut.eastX[i] + dN * lut.northX[i]
            var ny = lut.vny[i] + dE * lut.eastY[i] + dN * lut.northY[i]
            var nz = lut.vnz[i] + dE * lut.eastZ[i] + dN * lut.northZ[i]
            let invL = 1.0 / max(Float(0.0001), sqrtf(nx * nx + ny * ny + nz * nz))
            nx *= invL; ny *= invL; nz *= invL

            let ndotl = nx * lx + ny * ly + nz * lz
            let vz = lut.vnz[i], aa = lut.edgeAlpha[i]
            let sunVis = min(Float(1.0), max(Float(0.0), (ndotl + 0.045) / 0.115))
            let posN = max(Float(0.0), ndotl)
            let ls = posN / max(Float(0.03), posN + 0.22 * vz)
            let sunlit = min(Float(1.06), alb * (0.14 + 0.96 * (0.72 * ls + 0.28 * powf(posN, 0.46))))
            let earth = alb * 0.105 * (0.48 + 0.52 * vz)

            let r = (earth * 0.72 * (1.0 - sunVis) + min(Float(1.0), sunlit * (1.005 - 0.038 * bas)) * sunVis) * aa
            let g = (earth * 0.84 * (1.0 - sunVis) + min(Float(1.0), sunlit * (0.990 - 0.020 * bas)) * sunVis) * aa
            let b = (earth * 1.16 * (1.0 - sunVis) + min(Float(1.0), sunlit * (0.952 + 0.026 * bas)) * sunVis) * aa

            let out = lut.indices[i]
            pixels[out] = UInt8(max(0, min(255, Int((r * 255.0).rounded()))))
            pixels[out + 1] = UInt8(max(0, min(255, Int((g * 255.0).rounded()))))
            pixels[out + 2] = UInt8(max(0, min(255, Int((b * 255.0).rounded()))))
            pixels[out + 3] = UInt8(max(0, min(255, Int((aa * 255.0).rounded()))))
        }

        let cs = CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cg = CGImage(
                  width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
                  space: cs, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else { return nil }
        lock.lock()
        if litMoonCache.count >= 48, let old = litCacheOrder.first {
            litCacheOrder.removeFirst()
            litMoonCache.removeValue(forKey: old)
        }
        litMoonCache[bucket] = cg
        litCacheOrder.append(bucket)
        lock.unlock()
        return cg
    }

    static func galacticImage() -> CGImage? {
        lock.lock()
        if let hit = milkyWayImage { lock.unlock(); return hit }
        lock.unlock()

        let w = 180, h = 220
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let cosT = cos(-0.62), sinT = sin(-0.62)

        for py in 0..<h {
            let ny = (Double(py) / Double(h - 1)) * 2.0 - 1.0
            for px in 0..<w {
                let nx = (Double(px) / Double(w - 1)) * 2.0 - 1.0
                let gx = nx * cosT - ny * sinT
                let gy = nx * sinT + ny * cosT
                let warp = (fbm(gx * 1.8 + 3.7, gy * 2.3 + 8.1, octaves: 4) - 0.5) * 0.26
                let planeDist = abs(gy + warp)
                let band = exp(-pow(planeDist / 0.44, 1.90))
                let coreBulge = exp(-pow(gx * 1.15, 2.0) - pow(planeDist / 0.28, 2.0))
                let cloud = fbm(gx * 3.8 + 12.3, gy * 5.2 + 5.9, octaves: 5)
                let dust = fbm(gx * 9.6 + 21.0, gy * 11.4 + 14.4, octaves: 4)
                let powder = 1.0 + 0.34 * pow(hash2D(px &* 17 &+ 3, py &* 29 &+ 7), 3.0) * band
                let rift = exp(-pow(abs(gy + warp * 0.62 - 0.025) / 0.105, 2.0)) * max(0.0, dust - 0.33) * 1.65
                let lum = max(0.0, (band * (0.036 + 0.092 * pow(cloud, 1.42)) + coreBulge * 0.034 * cloud) * powder * (1.0 - min(0.78, rift)))
                let vig = max(0.0, 1.0 - 0.18 * (nx * nx + ny * ny))

                let br = 0.002 + 0.005 * (1.0 - (ny + 1.0) * 0.5)
                let bg = 0.004 + 0.009 * (1.0 - (ny + 1.0) * 0.5)
                let bb = 0.011 + 0.020 * (1.0 - (ny + 1.0) * 0.5)

                let idx = (py * w + px) * 4
                pixels[idx] = UInt8(max(0, min(255, Int((min(1.0, (br + lum * (0.82 + 0.22 * coreBulge)) * vig) * 255.0).rounded()))))
                pixels[idx + 1] = UInt8(max(0, min(255, Int((min(1.0, (bg + lum * (0.89 + 0.10 * coreBulge)) * vig) * 255.0).rounded()))))
                pixels[idx + 2] = UInt8(max(0, min(255, Int((min(1.0, (bb + lum * (1.16 - 0.08 * coreBulge)) * vig) * 255.0).rounded()))))
                pixels[idx + 3] = 255
            }
        }
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cg = CGImage(
                  width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                  space: cs, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else { return nil }
        lock.lock()
        milkyWayImage = cg
        lock.unlock()
        return cg
    }
}

private struct SimWatchDeepSpaceCosmosView: View {
    let themeTint: Color

    var body: some View {
        ZStack {
            Color(red: 0.002, green: 0.004, blue: 0.011)

            if let mw = SimWatchDeepSpaceBackdropCache.galacticImage() {
                Image(decorative: mw, scale: 1.0)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
            }

            RadialGradient(
                colors: [themeTint.opacity(0.075), .clear],
                center: UnitPoint(x: 0.18, y: 0.12),
                startRadius: 4,
                endRadius: 135
            )

            TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { ctx, sz in
                    let w = Double(sz.width), h = Double(sz.height)
                    guard w > 10, h > 10 else { return }
                    let cosT = cos(-0.62), sinT = sin(-0.62)
                    for i in 0..<260 {
                        let h1 = SimWatchDeepSpaceBackdropCache.hash2D(i &* 37 &+ 11, 67)
                        let h2 = SimWatchDeepSpaceBackdropCache.hash2D(i &* 53 &+ 19, 103)
                        let h3 = SimWatchDeepSpaceBackdropCache.hash2D(i &* 71 &+ 23, 149)
                        let hTemp = SimWatchDeepSpaceBackdropCache.hash2D(i &* 89 &+ 31, 191)
                        let hFreq = SimWatchDeepSpaceBackdropCache.hash2D(i &* 97 &+ 43, 229)

                        let xN: Double
                        let yN: Double
                        if i < 10 {
                            let ang = h1 * 2.0 * .pi
                            let rad = pow(h2, 0.7) * 0.068
                            xN = 0.21 + cos(ang) * rad
                            yN = 0.27 + sin(ang) * rad * 0.85
                        } else if i % 11 < 5 {
                            let along = h1 * 2.24 - 1.12
                            let spread = (h2 - 0.5) * (h2 - 0.5) * (h2 < 0.5 ? -2.25 : 2.25) * 0.52
                            let nx = along * cosT + spread * sinT
                            let ny = -along * sinT + spread * cosT
                            xN = min(0.99, max(0.01, (nx + 1.0) * 0.5))
                            yN = min(0.99, max(0.01, (ny + 1.0) * 0.5))
                        } else {
                            xN = 0.01 + 0.98 * h1
                            yN = 0.01 + 0.98 * h2
                        }

                        let x = xN * w, y = yN * h
                        let lumCurve = i < 4 ? (0.55 + 0.40 * h3) : pow(h3, 3.35)
                        let freq = 0.70 + hFreq * 1.60
                        let ph = Double(i) * 2.399963
                        let w1 = 0.5 + 0.5 * sin(t * freq + ph)
                        let w2 = 0.5 + 0.5 * cos(t * (freq * 1.71) - ph * 0.55)
                        let floorTw = 0.30 + 0.46 * lumCurve
                        let tw = floorTw + (1.0 - floorTw) * pow(w1 * 0.70 + w2 * 0.30, 1.85)
                        let alpha = min(0.98, (0.18 + 0.82 * pow(max(h3, i < 4 ? 0.82 : 0.0), 1.45)) * tw)
                        let r = (0.19 + 0.62 * lumCurve) * (0.90 + 0.14 * tw)

                        let col: Color
                        if i < 10 || hTemp > 0.75 { col = Color(red: 0.78, green: 0.88, blue: 1.00) }
                        else if hTemp > 0.35 { col = Color(red: 0.97, green: 0.98, blue: 1.00) }
                        else if hTemp > 0.13 { col = Color(red: 1.00, green: 0.96, blue: 0.87) }
                        else { col = Color(red: 1.00, green: 0.85, blue: 0.68) }

                        if lumCurve > 0.52 {
                            let psfR = r * (2.9 + 1.3 * tw)
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: x - psfR, y: y - psfR, width: psfR * 2, height: psfR * 2)),
                                with: .radialGradient(
                                    Gradient(colors: [col.opacity(min(0.36, alpha * 0.32)), col.opacity(min(0.10, alpha * 0.09)), .clear]),
                                    center: CGPoint(x: x, y: y), startRadius: 0, endRadius: psfR
                                )
                            )
                        }
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(col.opacity(alpha)))
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct SimWatchGlowingDeepSpaceMoon: View {
    let illumination: Double
    let rotationStep: Int
    let diameter: CGFloat
    let isFullMoonMilestone: Bool
    var tapShimmer: Double = 0.0

    @State private var spinFrom: Double = 0.0
    @State private var spinTo: Double = 0.0
    @State private var illumFrom: Double = 0.24
    @State private var illumTo: Double = 0.24
    @State private var impulseTime: TimeInterval = 0.0
    @State private var lastStep: Int = 0
    @State private var ready: Bool = false

    private static let stepRad: Double = (2.0 * .pi) / 33.0
    private static let dur: TimeInterval = 0.72

    private func ease(_ dt: TimeInterval) -> Double {
        let t = min(1.0, max(0.0, dt / Self.dur))
        return 1.0 - pow(1.0 - t, 3.6)
    }

    private func liveAngle(at now: TimeInterval) -> Double {
        guard ready else { return Double(rotationStep) * Self.stepRad }
        return spinFrom + (spinTo - spinFrom) * ease(now - impulseTime)
    }

    private func liveIllum(at now: TimeInterval) -> Double {
        let target = min(1.0, max(0.14, illumination))
        guard ready else { return target }
        return illumFrom + (illumTo - illumFrom) * ease(now - impulseTime)
    }

    var body: some View {
        let moonHalf = diameter * 0.5
        let coreTint = isFullMoonMilestone ? Color(red: 1.00, green: 0.96, blue: 0.84) : Color(red: 0.98, green: 0.988, blue: 1.00)
        let midTint = isFullMoonMilestone ? Color(red: 1.00, green: 0.91, blue: 0.70) : Color(red: 0.80, green: 0.88, blue: 1.00)

        TimelineView(.animation(minimumInterval: 1.0 / 32.0)) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            let dt = max(0.0, now - impulseTime)
            let tau = min(1.0, dt / Self.dur)
            let impulseWave = (dt < Self.dur) ? sin(pow(tau, 0.52) * .pi) * (1.0 - tau * 0.88) : 0.0
            let shimmer = max(tapShimmer, impulseWave)
            let breath = (0.96 + 0.045 * sin(now * 1.25)) * (1.0 + 0.24 * shimmer)
            let illum = min(1.0, max(0.14, liveIllum(at: now)))
            let rotRad = liveAngle(at: now) + now * 0.048 + 0.024 * sin(now * 0.38)
            let sunShiftX = diameter * 0.09 * CGFloat(1.0 - illum)
            let nightSideWeight = 0.10 + 0.90 * pow(illum, 3.4)
            let floatY = CGFloat(sin(now * 0.96) * 1.0)
            let swellScale = 1.0 + CGFloat(0.022 * shimmer)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: midTint.opacity(min(1.0, (0.24 + 0.15 * illum) * breath)), location: 0.0),
                                .init(color: midTint.opacity(min(1.0, (0.13 + 0.09 * illum) * breath)), location: 0.28),
                                .init(color: Color(red: 0.52, green: 0.68, blue: 0.96).opacity(min(1.0, (0.055 + 0.04 * illum) * breath)), location: 0.58),
                                .init(color: Color(red: 0.42, green: 0.58, blue: 0.90).opacity(min(1.0, 0.016 * breath)), location: 0.82),
                                .init(color: .clear, location: 1.0)
                            ],
                            center: .center,
                            startRadius: moonHalf * 0.88,
                            endRadius: moonHalf * 2.42
                        )
                    )
                    .frame(width: diameter * 2.42, height: diameter * 2.42)
                    .offset(x: sunShiftX * 0.55)
                    .blendMode(.screen)

                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: coreTint.opacity(min(1.0, (0.56 + 0.26 * illum) * breath)), location: 0.0),
                                .init(color: coreTint.opacity(min(1.0, (0.34 + 0.18 * illum) * breath)), location: 0.16),
                                .init(color: midTint.opacity(min(1.0, (0.17 + 0.10 * illum) * breath)), location: 0.38),
                                .init(color: midTint.opacity(min(1.0, (0.065 + 0.04 * illum) * breath)), location: 0.65),
                                .init(color: midTint.opacity(min(1.0, 0.018 * breath)), location: 0.84),
                                .init(color: .clear, location: 1.0)
                            ],
                            center: .center,
                            startRadius: moonHalf * 0.86,
                            endRadius: moonHalf * 1.74
                        )
                    )
                    .frame(width: diameter * 1.74, height: diameter * 1.74)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .black.opacity(nightSideWeight), location: 0.0),
                                .init(color: .black.opacity(0.32 + 0.68 * nightSideWeight), location: 0.38),
                                .init(color: .black, location: 0.62),
                                .init(color: .black, location: 1.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .blendMode(.screen)

                Circle()
                    .fill(Color(red: 0.006, green: 0.010, blue: 0.022))
                    .frame(width: diameter - 0.5, height: diameter - 0.5)

                if let cg = SimWatchDeepSpaceBackdropCache.continuousLitMoonImage(illumination: illum, rotationRadians: rotRad) {
                    Image(decorative: cg, scale: 2.0)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: diameter, height: diameter)
                        .overlay {
                            ZStack {
                                Circle()
                                    .trim(from: 0.0, to: 0.46)
                                    .rotation(.degrees(-82))
                                    .stroke(
                                        LinearGradient(
                                            colors: [Color.white.opacity(0.35), Color(red: 1.0, green: 0.995, blue: 0.95).opacity(0.88), Color.white.opacity(0.35)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        ),
                                        style: StrokeStyle(lineWidth: max(0.6, diameter * 0.013), lineCap: .round)
                                    )

                                Circle()
                                    .trim(from: 0.0, to: 0.44)
                                    .rotation(.degrees(100))
                                    .stroke(
                                        Color(red: 0.58, green: 0.72, blue: 0.96).opacity(0.22),
                                        style: StrokeStyle(lineWidth: max(0.5, diameter * 0.010), lineCap: .round)
                                    )
                            }
                            .padding(0.3)
                        }
                }
            }
            .scaleEffect(swellScale)
            .offset(y: floatY)
        }
        .frame(width: diameter, height: diameter)
        .onAppear {
            let initA = Double(rotationStep) * Self.stepRad
            let initI = min(1.0, max(0.14, illumination))
            spinFrom = initA; spinTo = initA
            illumFrom = initI; illumTo = initI
            lastStep = rotationStep
            impulseTime = Date.timeIntervalSinceReferenceDate - 10.0
            ready = true
        }
        .onChange(of: rotationStep) { _, next in
            let now = Date.timeIntervalSinceReferenceDate
            let curA = liveAngle(at: now)
            let curI = liveIllum(at: now)
            spinFrom = curA
            if next == 0 && lastStep != 0 {
                spinTo = curA + 0.58 * .pi
            } else {
                let delta = next - lastStep
                let prop = spinTo + Double(delta) * Self.stepRad
                spinTo = min(curA + 2.2 * .pi, max(curA - 2.2 * .pi, prop))
            }
            illumFrom = curI
            illumTo = min(1.0, max(0.14, illumination))
            impulseTime = now
            lastStep = next
        }
        .onChange(of: illumination) { _, next in
            let now = Date.timeIntervalSinceReferenceDate
            illumFrom = liveIllum(at: now)
            illumTo = min(1.0, max(0.14, next))
        }
    }
}

private struct SimWatchTasbihBeadsGlyph: View {
    let size: CGFloat
    let color: Color

    var body: some View {
        Canvas { ctx, sz in
            let w = sz.width
            let h = sz.height
            let cx = w * 0.5
            let cy = h * 0.56
            let rx = w * 0.34
            let ry = h * 0.33

            var loop = Path()
            for step in 0...28 {
                let frac = Double(step) / 28.0
                let ang = -Double.pi * 0.5 + frac * 2.0 * Double.pi
                let px = cx + CGFloat(cos(ang)) * rx
                let py = cy + CGFloat(sin(ang)) * ry
                if step == 0 { loop.move(to: CGPoint(x: px, y: py)) }
                else { loop.addLine(to: CGPoint(x: px, y: py)) }
            }
            loop.closeSubpath()
            ctx.stroke(loop, with: .color(color.opacity(0.32)), lineWidth: max(0.7, size * 0.05))

            let beadCount = 9
            let beadR = max(1.2, size * 0.092)
            for i in 1...beadCount {
                let frac = Double(i) / Double(beadCount + 1)
                let ang = -Double.pi * 0.5 + frac * 2.0 * Double.pi
                let bx = cx + CGFloat(cos(ang)) * rx
                let by = cy + CGFloat(sin(ang)) * ry
                ctx.fill(Path(ellipseIn: CGRect(x: bx - beadR, y: by - beadR, width: beadR * 2, height: beadR * 2)), with: .color(color))
            }

            let imameW = max(2.0, size * 0.145)
            let imameH = max(3.2, size * 0.23)
            let imameY = cy - ry - imameH * 0.42
            ctx.fill(Path(roundedRect: CGRect(x: cx - imameW * 0.5, y: imameY, width: imameW, height: imameH), cornerRadius: imameW * 0.5), with: .color(color))

            var tassel = Path()
            tassel.move(to: CGPoint(x: cx, y: imameY))
            tassel.addLine(to: CGPoint(x: cx - size * 0.10, y: max(0.4, imameY - size * 0.13)))
            tassel.move(to: CGPoint(x: cx, y: imameY))
            tassel.addLine(to: CGPoint(x: cx + size * 0.10, y: max(0.4, imameY - size * 0.13)))
            ctx.stroke(tassel, with: .color(color), style: StrokeStyle(lineWidth: max(0.9, size * 0.068), lineCap: .round))
        }
        .frame(width: size, height: size)
    }
}

private struct SimWatchAutoMarqueeText: View {
    let text: String
    let font: Font
    let color: Color
    let isRTL: Bool
    let height: CGFloat

    @State private var textW: CGFloat = 0
    @State private var anchor: Date = Date()

    var body: some View {
        GeometryReader { geo in
            let cw = max(30, geo.size.width)
            if textW > cw - 3 {
                let gap: CGFloat = 22
                let cycle = max(1, textW + gap)
                TimelineView(.animation(minimumInterval: 1.0 / 36.0)) { tl in
                    let shift = CGFloat(max(0, tl.date.timeIntervalSince(anchor)) * 18.0).truncatingRemainder(dividingBy: cycle)
                    HStack(spacing: gap) {
                        labelView
                        labelView
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .offset(x: isRTL ? shift - cycle : -shift)
                    .frame(width: cw, height: height, alignment: .leading)
                }
                .clipped()
            } else {
                labelView
                    .frame(width: cw, height: height, alignment: .center)
            }
        }
        .frame(height: height)
        .background(
            labelView
                .fixedSize(horizontal: true, vertical: false)
                .hidden()
                .background(
                    GeometryReader { mg in
                        Color.clear
                            .onAppear { textW = ceil(mg.size.width); anchor = Date() }
                            .onChange(of: mg.size.width) { _, nw in textW = ceil(nw); anchor = Date() }
                    }
                )
        )
    }

    private var labelView: some View {
        Text(isRTL ? "\u{200F}\(text)" : text)
            .font(font)
            .foregroundStyle(color)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .environment(\.layoutDirection, .leftToRight)
    }
}

/// Hardware-accelerated untinted optical `CAFilter("variableBlur")` progressive top blur for the interactive Apple Watch Studio simulator.
private final class WatchStudioVariableTopBlurUIView: UIVisualEffectView {
    private static let maskImage: CGImage? = {
        let w = 24
        let h = 112
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w * 4,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        for row in 0..<h {
            let tTop = 1.0 - (Double(row) / Double(max(1, h - 1)))
            let normalized: Double
            if tTop <= 0.36 {
                normalized = 1.0 - (tTop / 0.36) * 0.10
            } else {
                let u = min(1.0, max(0.0, (tTop - 0.36) / 0.64))
                let inv = 1.0 - u
                normalized = min(1.0, max(0.0, 0.90 * inv * inv * inv * (u * 1.60 + 1.0)))
            }
            ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: CGFloat(normalized))
            ctx.fill(CGRect(x: 0, y: row, width: w, height: 1))
        }
        return ctx.makeImage()
    }()

    private typealias FilterWithTypeIMP = @convention(c) (AnyClass, Selector, NSString) -> AnyObject?

    private static func makeVariableBlurFilter() -> NSObject? {
        guard let cls = NSClassFromString("CAFilter") as? NSObject.Type else { return nil }
        let sel = NSSelectorFromString("filterWithType:")
        guard let m = class_getClassMethod(cls, sel) else { return nil }
        let fn = unsafeBitCast(method_getImplementation(m), to: FilterWithTypeIMP.self)
        return fn(cls, sel, "variableBlur" as NSString) as? NSObject
    }

    private lazy var variableBlurFilter: NSObject? = Self.makeVariableBlurFilter()
    private let maxBlurRadius: CGFloat
    private var currentProgress: CGFloat = -1.0

    init(maxRadius: CGFloat) {
        self.maxBlurRadius = maxRadius
        super.init(effect: UIBlurEffect(style: .regular))
        isUserInteractionEnabled = false
        backgroundColor = .clear
        isOpaque = false
        alpha = 0.0
        isHidden = true

        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: Self, _) in
            view.enforceProgressiveVariableBlur()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        enforceProgressiveVariableBlur()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        enforceProgressiveVariableBlur()
    }

    func setScrollProgress(_ raw: CGFloat) {
        let clamped = min(1.0, max(0.0, raw))
        guard abs(clamped - currentProgress) > 0.008 else { return }
        currentProgress = clamped
        if clamped <= 0.005 {
            alpha = 0.0
            isHidden = true
            return
        }
        if isHidden {
            isHidden = false
            enforceProgressiveVariableBlur()
        }
        alpha = clamped
    }

    private func hideTintSubviews() {
        for sub in subviews.dropFirst() {
            if sub.alpha != 0 { sub.alpha = 0 }
            if !sub.isHidden { sub.isHidden = true }
        }
    }

    private func enforceProgressiveVariableBlur() {
        hideTintSubviews()
        guard let backdropView = subviews.first else { return }
        let backdropLayer = backdropView.layer
        if let filter = variableBlurFilter ?? Self.makeVariableBlurFilter(),
           let mask = Self.maskImage {
            variableBlurFilter = filter
            if (backdropLayer.filters?.count != 1) || ((backdropLayer.filters?.first as AnyObject?) !== filter) {
                filter.setValue(Double(maxBlurRadius), forKey: "inputRadius")
                filter.setValue(mask, forKey: "inputMaskImage")
                filter.setValue(true, forKey: "inputNormalizeEdges")
                backdropLayer.filters = [filter]
                backdropLayer.mask = nil
                layer.mask = nil
            }
        }
        hideTintSubviews()
    }
}

private struct WatchStudioVariableTopBlurRepresentable: UIViewRepresentable {
    let progress: CGFloat
    var maxRadius: CGFloat = 8.5

    func makeUIView(context: Context) -> WatchStudioVariableTopBlurUIView {
        let v = WatchStudioVariableTopBlurUIView(maxRadius: maxRadius)
        v.setScrollProgress(progress)
        return v
    }

    func updateUIView(_ uiView: WatchStudioVariableTopBlurUIView, context: Context) {
        uiView.setScrollProgress(progress)
    }
}

private struct SimWatchTopBlurPreferenceKey: PreferenceKey {
    static var defaultValue: Int = 0
    static func reduce(value: inout Int, nextValue: () -> Int) {
        value = nextValue()
    }
}

private struct SimWatchScrollTopProbe: View {
    let spaceName: String

    var body: some View {
        GeometryReader { geo in
            let minY = geo.frame(in: .named(spaceName)).minY
            let raw = min(1.0, max(0.0, (-minY - 1.0) / 18.0))
            Color.clear
                .preference(key: SimWatchTopBlurPreferenceKey.self, value: Int((raw * 24.0).rounded()))
        }
        .frame(height: 0)
    }
}
