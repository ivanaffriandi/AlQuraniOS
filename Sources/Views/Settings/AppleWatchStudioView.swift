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
        let centralLunarIllum = 0.26 + 0.74 * progress
        let spaceFill = Color.white.opacity(0.14)
        let spaceBorder = Color.white.opacity(0.16)
        let spaceGold = Color(red: 0.96, green: 0.82, blue: 0.52)

        ZStack {
            // Real Deep Outer-Space Starfield & Milky Way Galactic Dust Backdrop
            SimWatchDeepSpaceCosmosView(themeTint: spec.isLight ? spec.accent : spec.top)

            VStack(spacing: 4) {
                // Top Minimal Row: Crisp Luminous Count on Left + Single Official App Logo Button on Right!
                HStack(alignment: .center, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("\(displayWithin)")
                            .font(.system(size: 14.5, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(Color.white)
                            .contentTransition(.numericText())
                        Text("/\(cycle)")
                            .font(.system(size: 9.2, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.68))
                        if completedRounds > 0 {
                            Text("· \(completedRounds)×")
                                .font(.system(size: 8.8, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(spaceGold)
                        }
                    }

                    Spacer(minLength: 2)

                    Button {
                        QuranHaptics.selection()
                        withAnimation(.spring(duration: 0.30, bounce: 0.10)) {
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
                .environment(\.colorScheme, .dark)
                .padding(.horizontal, 14)
                .padding(.top, 9)

                Spacer(minLength: 0)

                // CENTER HERO: Free-Floating Glowing 3D Selenographic Moon in Deep Starry Outer Space (ZERO Ring!)
                SimWatchGlowingDeepSpaceMoon(
                    illumination: centralLunarIllum,
                    rotationStep: store.tasbihCount,
                    diameter: 76,
                    isFullMoonMilestone: completedJustNow
                )
                .contentShape(Circle())
                .onTapGesture {
                    QuranHaptics.light()
                    withAnimation(.spring(duration: 0.28)) {
                        store.tasbihCount = (store.tasbihCount + 1) % (cycle * 4)
                        simWaveTick &+= 1
                    }
                }
                .onLongPressGesture(minimumDuration: 0.5) {
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.3)) {
                        store.tasbihCount = 0
                    }
                }

                Spacer(minLength: 0)

                // Native watchOS 26 / 27 Liquid Glass Dhikr Phrase Button Floating Over Deep Space
                Button {
                    QuranHaptics.selection()
                    withAnimation(.spring(duration: 0.25)) {
                        store.tasbihPhraseIndex = (dhikrIdx + 1) % Self.dhikrCatalog.count
                    }
                } label: {
                    HStack(spacing: 4) {
                        SimWatchAutoMarqueeText(
                            text: dhikr.latin,
                            font: .system(size: 9.8, weight: .semibold),
                            color: .white,
                            isRTL: false,
                            height: 20
                        )
                        .frame(maxWidth: .infinity)

                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 8.2, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.68))
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 25)
                    .background(.ultraThinMaterial, in: Capsule())
                    .background(spaceFill, in: Capsule())
                    .overlay(Capsule().strokeBorder(spaceBorder, lineWidth: 0.65))
                }
                .buttonStyle(.plain)
                .environment(\.colorScheme, .dark)
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }
        }
    }
}

private enum SimWatchDeepSpaceBackdropCache {
    private static let lock = NSLock()
    private static var milkyWayImage: CGImage? = nil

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

    static func galacticImage() -> CGImage? {
        lock.lock()
        if let hit = milkyWayImage { lock.unlock(); return hit }
        lock.unlock()

        let w = 148, h = 182
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let cosT = cos(-0.60), sinT = sin(-0.60)

        for py in 0..<h {
            let ny = (Double(py) / Double(h - 1)) * 2.0 - 1.0
            for px in 0..<w {
                let nx = (Double(px) / Double(w - 1)) * 2.0 - 1.0
                let gx = nx * cosT - ny * sinT
                let gy = nx * sinT + ny * cosT
                let warp = (fbm(gx * 1.9 + 3.7, gy * 2.4 + 8.1, octaves: 4) - 0.5) * 0.28
                let band = exp(-pow(abs(gy + warp) / 0.52, 1.85))
                let cloud = fbm(gx * 3.4 + 12.3, gy * 4.6 + 5.9, octaves: 5)
                let dust = fbm(gx * 7.8 + 21.0, gy * 9.2 + 14.4, octaves: 4)
                let rift = exp(-pow(abs(gy + warp * 0.65 - 0.03) / 0.13, 2.0)) * max(0.0, dust - 0.36) * 1.45
                let lum = max(0.0, band * (0.042 + 0.095 * pow(cloud, 1.45)) * (1.0 - min(0.72, rift)))
                let vig = max(0.0, 1.0 - 0.22 * (nx * nx + ny * ny))

                let br = 0.006 + 0.010 * (1.0 - (ny + 1.0) * 0.5)
                let bg = 0.011 + 0.018 * (1.0 - (ny + 1.0) * 0.5)
                let bb = 0.026 + 0.038 * (1.0 - (ny + 1.0) * 0.5)

                let idx = (py * w + px) * 4
                pixels[idx] = UInt8(max(0, min(255, Int((min(1.0, (br + lum * 0.76) * vig) * 255.0).rounded()))))
                pixels[idx + 1] = UInt8(max(0, min(255, Int((min(1.0, (bg + lum * 0.88) * vig) * 255.0).rounded()))))
                pixels[idx + 2] = UInt8(max(0, min(255, Int((min(1.0, (bb + lum * 1.18) * vig) * 255.0).rounded()))))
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
            Color(red: 0.006, green: 0.010, blue: 0.024)

            if let mw = SimWatchDeepSpaceBackdropCache.galacticImage() {
                Image(decorative: mw, scale: 1.0)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
            }

            RadialGradient(
                colors: [themeTint.opacity(0.11), .clear],
                center: UnitPoint(x: 0.18, y: 0.12),
                startRadius: 4,
                endRadius: 135
            )

            TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { ctx, sz in
                    let w = Double(sz.width), h = Double(sz.height)
                    guard w > 10, h > 10 else { return }
                    let cosT = cos(-0.60), sinT = sin(-0.60)
                    for i in 0..<195 {
                        let h1 = SimWatchDeepSpaceBackdropCache.hash2D(i &* 37 &+ 11, 67)
                        let h2 = SimWatchDeepSpaceBackdropCache.hash2D(i &* 53 &+ 19, 103)
                        let h3 = SimWatchDeepSpaceBackdropCache.hash2D(i &* 71 &+ 23, 149)
                        let hTemp = SimWatchDeepSpaceBackdropCache.hash2D(i &* 89 &+ 31, 191)
                        let hFreq = SimWatchDeepSpaceBackdropCache.hash2D(i &* 97 &+ 43, 229)

                        let xN: Double
                        let yN: Double
                        if i % 12 < 5 {
                            let along = h1 * 2.2 - 1.1
                            let spread = (h2 - 0.5) * (h2 - 0.5) * (h2 < 0.5 ? -2.3 : 2.3) * 0.56
                            let nx = along * cosT + spread * sinT
                            let ny = -along * sinT + spread * cosT
                            xN = min(0.988, max(0.012, (nx + 1.0) * 0.5))
                            yN = min(0.988, max(0.012, (ny + 1.0) * 0.5))
                        } else {
                            xN = 0.012 + 0.976 * h1
                            yN = 0.012 + 0.976 * h2
                        }

                        let x = xN * w, y = yN * h
                        let lumCurve = pow(h3, 3.1)
                        let freq = 0.75 + hFreq * 1.65
                        let ph = Double(i) * 2.399963
                        let w1 = 0.5 + 0.5 * sin(t * freq + ph)
                        let w2 = 0.5 + 0.5 * cos(t * (freq * 1.68) - ph * 0.55)
                        let floorTw = 0.28 + 0.44 * lumCurve
                        let tw = floorTw + (1.0 - floorTw) * pow(w1 * 0.70 + w2 * 0.30, 1.85)
                        let alpha = min(0.98, (0.20 + 0.80 * pow(h3, 1.50)) * tw)
                        let r = (0.26 + 0.66 * lumCurve) * (0.90 + 0.14 * tw)

                        let col: Color
                        if hTemp > 0.76 { col = Color(red: 0.79, green: 0.88, blue: 1.00) }
                        else if hTemp > 0.36 { col = Color(red: 0.97, green: 0.98, blue: 1.00) }
                        else if hTemp > 0.14 { col = Color(red: 1.00, green: 0.96, blue: 0.88) }
                        else { col = Color(red: 1.00, green: 0.87, blue: 0.70) }

                        if h3 > 0.84 {
                            let psfR = r * (2.8 + 1.3 * tw)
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

    private static func terminatorShadowPath(cx: CGFloat, cy: CGFloat, r: CGFloat, k: CGFloat) -> Path {
        var p = Path()
        p.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
        let steps = 28
        for s in 0...steps {
            let theta: Double = (-.pi * 0.5) + (Double(s) / Double(steps)) * .pi
            p.addLine(to: CGPoint(x: cx + k * r * CGFloat(cos(theta)), y: cy + r * CGFloat(sin(theta))))
        }
        p.closeSubpath()
        return p
    }

    var body: some View {
        let illum = min(1.0, max(0.14, illumination))
        let f = CGFloat(illum)
        let sunShiftX = diameter * 0.09 * CGFloat(1.0 - illum)
        let moonHalf = diameter * 0.5
        let nightSideWeight = 0.12 + 0.88 * pow(illum, 3.4)
        let coreTint = isFullMoonMilestone ? Color(red: 1.00, green: 0.96, blue: 0.84) : Color(red: 0.98, green: 0.985, blue: 1.00)
        let midTint = isFullMoonMilestone ? Color(red: 1.00, green: 0.91, blue: 0.70) : Color(red: 0.80, green: 0.88, blue: 1.00)

        TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { timeline in
            let breath = 0.96 + 0.06 * sin(timeline.date.timeIntervalSinceReferenceDate * 1.45)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: midTint.opacity((0.22 + 0.14 * illum) * breath), location: 0.0),
                                .init(color: midTint.opacity((0.12 + 0.09 * illum) * breath), location: 0.28),
                                .init(color: Color(red: 0.52, green: 0.68, blue: 0.96).opacity((0.05 + 0.04 * illum) * breath), location: 0.58),
                                .init(color: Color(red: 0.42, green: 0.58, blue: 0.90).opacity(0.015 * breath), location: 0.82),
                                .init(color: .clear, location: 1.0)
                            ],
                            center: .center,
                            startRadius: moonHalf * 0.88,
                            endRadius: moonHalf * 2.38
                        )
                    )
                    .frame(width: diameter * 2.38, height: diameter * 2.38)
                    .offset(x: sunShiftX * 0.55)
                    .blendMode(.screen)

                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: coreTint.opacity((0.52 + 0.26 * illum) * breath), location: 0.0),
                                .init(color: coreTint.opacity((0.32 + 0.18 * illum) * breath), location: 0.16),
                                .init(color: midTint.opacity((0.16 + 0.10 * illum) * breath), location: 0.38),
                                .init(color: midTint.opacity((0.06 + 0.04 * illum) * breath), location: 0.65),
                                .init(color: midTint.opacity(0.016 * breath), location: 0.84),
                                .init(color: .clear, location: 1.0)
                            ],
                            center: .center,
                            startRadius: moonHalf * 0.86,
                            endRadius: moonHalf * 1.72
                        )
                    )
                    .frame(width: diameter * 1.72, height: diameter * 1.72)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .black.opacity(nightSideWeight), location: 0.0),
                                .init(color: .black.opacity(0.35 + 0.65 * nightSideWeight), location: 0.38),
                                .init(color: .black, location: 0.62),
                                .init(color: .black, location: 1.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .blendMode(.screen)

                Circle()
                    .fill(Color(red: 0.010, green: 0.015, blue: 0.032))
                    .frame(width: diameter - 0.6, height: diameter - 0.6)

                Canvas { ctx, size in
                    let cx = size.width * 0.5, cy = size.height * 0.5
                    let moonR = max(2.0, min(cx, cy) - 0.6)
                    let moonRect = CGRect(x: cx - moonR, y: cy - moonR, width: moonR * 2, height: moonR * 2)
                    let moonCircle = Path(ellipseIn: moonRect)

                    ctx.drawLayer { sphereCtx in
                        sphereCtx.clip(to: moonCircle)
                        if let cg = MeLunarSelenography.rotatingMoonAlbedoImage(step: rotationStep) {
                            sphereCtx.draw(sphereCtx.resolve(Image(decorative: cg, scale: 2.0)), in: moonRect)
                        } else {
                            sphereCtx.fill(moonCircle, with: .color(Color(white: 0.92)))
                        }

                        let kBase = 1.0 - 2.0 * f
                        sphereCtx.blendMode = .softLight
                        sphereCtx.fill(
                            moonCircle,
                            with: .radialGradient(
                                Gradient(colors: [
                                    Color(red: 1.0, green: 0.988, blue: 0.93).opacity(0.68),
                                    Color(red: 0.96, green: 0.90, blue: 0.76).opacity(0.25),
                                    .clear
                                ]),
                                center: CGPoint(x: cx + moonR * 0.42, y: cy - moonR * 0.14),
                                startRadius: 1,
                                endRadius: moonR * 1.65
                            )
                        )
                        sphereCtx.blendMode = .normal

                        if f < 0.995 {
                            let slices = 12
                            let sliceAlpha = 1.0 - pow(1.0 - 0.835, 1.0 / Double(slices))
                            for i in 0..<slices {
                                let frac = (CGFloat(i) / CGFloat(slices - 1)) * 2.0 - 1.0
                                let ki = max(-1.02, min(1.02, kBase + frac * 0.18))
                                let shadowPath = Self.terminatorShadowPath(cx: cx, cy: cy, r: moonR * 1.02, k: ki)
                                sphereCtx.fill(
                                    shadowPath,
                                    with: .linearGradient(
                                        Gradient(colors: [
                                            Color(red: 0.05, green: 0.08, blue: 0.17).opacity(sliceAlpha),
                                            Color(red: 0.025, green: 0.04, blue: 0.10).opacity(sliceAlpha * 1.04)
                                        ]),
                                        startPoint: CGPoint(x: cx - moonR, y: cy - moonR),
                                        endPoint: CGPoint(x: cx + moonR * 0.4, y: cy + moonR)
                                    )
                                )
                            }
                        }

                        var sunLimb = Path()
                        sunLimb.addArc(center: CGPoint(x: cx, y: cy), radius: max(1.0, moonR - 0.35), startAngle: .degrees(-84), endAngle: .degrees(84), clockwise: false)
                        sphereCtx.stroke(
                            sunLimb,
                            with: .linearGradient(
                                Gradient(colors: [Color.white.opacity(0.48), Color(red: 1.0, green: 0.995, blue: 0.95).opacity(0.95), Color.white.opacity(0.48)]),
                                startPoint: CGPoint(x: cx, y: cy - moonR),
                                endPoint: CGPoint(x: cx, y: cy + moonR)
                            ),
                            style: StrokeStyle(lineWidth: max(0.75, moonR * 0.042), lineCap: .round)
                        )

                        var nightLimb = Path()
                        nightLimb.addArc(center: CGPoint(x: cx, y: cy), radius: max(1.0, moonR - 0.30), startAngle: .degrees(98), endAngle: .degrees(262), clockwise: false)
                        sphereCtx.stroke(
                            nightLimb,
                            with: .color(Color(red: 0.64, green: 0.76, blue: 0.96).opacity(0.24)),
                            style: StrokeStyle(lineWidth: max(0.55, moonR * 0.030), lineCap: .round)
                        )
                    }
                }
                .frame(width: diameter, height: diameter)
            }
        }
        .frame(width: diameter, height: diameter)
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
