import SwiftUI
import UIKit

// MARK: - Appearance Mode (Every Theme Has Handcrafted Light & Dark Editions!)

enum AppearanceMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case light
    case dark

    static let storageKey = "alquran.appearanceMode"

    var id: String { rawValue }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var uiInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.system, .english): return "Auto"
        case (.system, .indonesian): return "Otomatis"
        case (.light, .english): return "Light"
        case (.light, .indonesian): return "Terang"
        case (.dark, .english): return "Dark"
        case (.dark, .indonesian): return "Gelap"
        }
    }

    static var persisted: AppearanceMode {
        guard let raw = UserDefaults.standard.string(forKey: storageKey),
              let parsed = AppearanceMode(rawValue: raw) else {
            return .system
        }
        return parsed
    }

    @MainActor
    static func applyWindowInterfaceStyle(_ mode: AppearanceMode) {
        let style = mode.uiInterfaceStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows where window.overrideUserInterfaceStyle != style {
                window.overrideUserInterfaceStyle = style
            }
        }
    }
}

// MARK: - Physical iPhone Concentric Screen Metrics

@MainActor
enum QuranDeviceMetrics {
    static var drawerOuterGap: CGFloat { rawBottomSafeInset > 0 ? 9.0 : 8.0 }

    static var displayCornerRadius: CGFloat {
        guard rawBottomSafeInset > 0 else { return 28.0 }
        let width = round(min(screenBounds.width, screenBounds.height))
        let topSafe = topSafeInset
        switch width {
        case 402, 420, 440: return 62.0
        case 393, 430: return 55.0
        case 428: return 53.33
        case 390: return 47.33
        case 414: return screenScale <= 2.1 ? 41.5 : 39.0
        case 375: return topSafe >= 50 ? 44.0 : 39.0
        default: return width >= 400 ? 62.0 : 55.0
        }
    }

    static var drawerCornerRadius: CGFloat {
        guard rawBottomSafeInset > 0 else { return 20.0 }
        return max(26.0, displayCornerRadius - drawerOuterGap)
    }

    static var screenBounds: CGRect {
        (UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.screen.bounds)
            ?? CGRect(x: 0, y: 0, width: 393, height: 852)
    }

    private static var screenScale: CGFloat {
        (UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.screen.scale) ?? 3.0
    }

    static var topSafeInset: CGFloat {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let window = scene?.windows.first(where: \.isKeyWindow) ?? scene?.windows.first
        return max(20, window?.safeAreaInsets.top ?? 59)
    }

    private static var rawBottomSafeInset: CGFloat {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let window = scene?.windows.first(where: \.isKeyWindow) ?? scene?.windows.first
        return window?.safeAreaInsets.bottom ?? 34
    }

    static var bottomSafeInset: CGFloat { max(20, rawBottomSafeInset) }
    static var rawBottomInset: CGFloat { rawBottomSafeInset }
}

// MARK: - Theme Tokens

struct QuranThemeTokens: Sendable {
    let canvas: Color
    let ambientGlow: Color
    let elevatedSurface: Color
    let insetSurface: Color
    let subtleFill: Color
    let closeButtonFill: Color
    let hairline: Color
    let strongHairline: Color
    let primaryInk: Color
    let secondaryInk: Color
    let primaryButtonFill: Color
    let primaryButtonLabel: Color
    let accent: Color
    let softGold: Color
}

// MARK: - 8 Curated Editorial Reading & Journaling Themes (Clean Minimalism × Light & Dark!)
// Designed specifically for effortless long-form Qur'an reading & reflective journaling:
// zero noisy photo wallpapers behind text, gentle low-glare paper surfaces, museum-grade ink contrast.

enum QuranAppTheme: String, CaseIterable, Identifiable, Codable, Sendable {
    case ivory
    case madinah
    case linen
    case ink
    case sage
    case mist
    case dusk
    case dune

    static let storageKey = "alquran.selectedTheme.v4"
    private static let legacyStorageKey = "alquran.selectedTheme.v3"

    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        let raw = (try? c.decode(String.self)) ?? ""
        self = Self.migrate(rawValue: raw) ?? .ivory
    }

    private static func migrate(rawValue: String) -> QuranAppTheme? {
        if let exact = QuranAppTheme(rawValue: rawValue) { return exact }
        switch rawValue {
        case "minimal": return .ivory
        case "parchment": return .madinah
        case "forest": return .sage
        case "sky", "ocean": return .mist
        case "rose", "indigo": return .dusk
        case "amber": return .dune
        default: return nil
        }
    }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.ivory, .english): return "Ivory"
        case (.ivory, .indonesian): return "Gading"
        case (.madinah, .english): return "Madinah"
        case (.madinah, .indonesian): return "Madinah"
        case (.linen, .english): return "Linen"
        case (.linen, .indonesian): return "Linen"
        case (.ink, .english): return "Ink"
        case (.ink, .indonesian): return "Tinta"
        case (.sage, .english): return "Sage"
        case (.sage, .indonesian): return "Sage"
        case (.mist, .english): return "Mist"
        case (.mist, .indonesian): return "Kabut"
        case (.dusk, .english): return "Dusk"
        case (.dusk, .indonesian): return "Senja"
        case (.dune, .english): return "Dune"
        case (.dune, .indonesian): return "Pasir"
        }
    }

    func subtitle(for language: AppLanguage, isDark: Bool) -> String {
        switch (self, isDark, language) {
        case (.ivory, false, .english): return "Warm porcelain paper & slate"
        case (.ivory, false, .indonesian): return "Kertas porselen hangat & slate"
        case (.ivory, true, .english): return "Warm obsidian & soft chalk"
        case (.ivory, true, .indonesian): return "Obsidian hangat & kapur lembut"

        case (.madinah, false, .english): return "Mushaf chamois cream & emerald"
        case (.madinah, false, .indonesian): return "Krem Mushaf klasik & zamrud"
        case (.madinah, true, .english): return "Deep olive night & jade"
        case (.madinah, true, .indonesian): return "Zaitun malam & hijau giok"

        case (.linen, false, .english): return "Oatmeal journal paper & sienna"
        case (.linen, false, .indonesian): return "Kertas jurnal linen & terakota"
        case (.linen, true, .english): return "Roasted espresso & warm sand"
        case (.linen, true, .indonesian): return "Espresso hangat & pasir"

        case (.ink, false, .english): return "Pure monochrome paper & ink"
        case (.ink, false, .indonesian): return "Kertas monokrom murni & tinta"
        case (.ink, true, .english): return "Matte carbon & crisp chalk"
        case (.ink, true, .indonesian): return "Karbon matte & putih bersih"

        case (.sage, false, .english): return "Botanical celadon mist & pine"
        case (.sage, false, .indonesian): return "Hijau sage sejuk & pinus"
        case (.sage, true, .english): return "Deep cypress & soft celadon"
        case (.sage, true, .indonesian): return "Hijau cemara malam & celadon"

        case (.mist, false, .english): return "Nordic alabaster & fjord blue"
        case (.mist, false, .indonesian): return "Putih sejuk & biru fjord"
        case (.mist, true, .english): return "Midnight slate & glacier blue"
        case (.mist, true, .indonesian): return "Slate malam & biru glasier"

        case (.dusk, false, .english): return "Mineral stone & quiet iris"
        case (.dusk, false, .indonesian): return "Batu mineral & ungu iris"
        case (.dusk, true, .english): return "Twilight plum & soft lilac"
        case (.dusk, true, .indonesian): return "Senja plum & ungu lembut"

        case (.dune, false, .english): return "Limestone sand & warm ochre"
        case (.dune, false, .indonesian): return "Pasir kapur hangat & oker"
        case (.dune, true, .english): return "Desert night & soft amber"
        case (.dune, true, .indonesian): return "Malam gurun & amber lembut"
        }
    }

    static let essentialThemes: [QuranAppTheme] = [.ivory, .madinah, .linen, .ink]
    static let atmosphericThemes: [QuranAppTheme] = [.sage, .mist, .dusk, .dune]
    static let startPageQuickThemes: [QuranAppTheme] = [.ivory, .madinah, .linen, .sage, .mist]

    static var persisted: QuranAppTheme {
        if let raw = UserDefaults.standard.string(forKey: storageKey),
           let parsed = migrate(rawValue: raw) {
            return parsed
        }
        if let legacy = UserDefaults.standard.string(forKey: legacyStorageKey),
           let migrated = migrate(rawValue: legacy) {
            return migrated
        }
        return .ivory
    }

    private static let cachedTokens: [QuranAppTheme: QuranThemeTokens] = {
        var map: [QuranAppTheme: QuranThemeTokens] = [:]
        for theme in QuranAppTheme.allCases {
            map[theme] = theme.buildTokens()
        }
        return map
    }()

    /// O(1) pre-built adaptive tokens (zero dynamic UIColor closure allocations during 120Hz scrolling!).
    var tokens: QuranThemeTokens {
        Self.cachedTokens[self] ?? buildTokens()
    }

    private func buildTokens() -> QuranThemeTokens {
        switch self {
        case .ivory:
            return Self.adaptive(
                lightCanvas: 0xF8F6F1, darkCanvas: 0x131417,
                lightGlow: Color(red: 0.78, green: 0.70, blue: 0.54).opacity(0.11),
                darkGlow: Color(red: 0.45, green: 0.58, blue: 0.82).opacity(0.10),
                lightCard: 0xFFFFFF, darkCard: 0x1B1D22,
                lightInset: 0xECE9E1, darkInset: 0x25282F,
                lightInk: 0x17181C, darkInk: 0xECEAE4,
                lightSec: 0x66645E, darkSec: 0x9B9992,
                lightBtn: 0x1D2D44, darkBtn: 0xDCE6F5,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x111824),
                lightAccent: 0x264B7D, darkAccent: 0x88B2F0,
                lightGold: 0xAE863B, darkGold: 0xDEC07C
            )

        case .madinah:
            return Self.adaptive(
                lightCanvas: 0xF4EDE0, darkCanvas: 0x131714,
                lightGlow: Color(red: 0.14, green: 0.48, blue: 0.36).opacity(0.09),
                darkGlow: Color(red: 0.30, green: 0.68, blue: 0.52).opacity(0.11),
                lightCard: 0xFBF7EE, darkCard: 0x1B211D,
                lightInset: 0xE7DEC9, darkInset: 0x252D27,
                lightInk: 0x211C14, darkInk: 0xEFEAD9,
                lightSec: 0x6B604E, darkSec: 0x9FA69B,
                lightBtn: 0x1A5943, darkBtn: 0x6AC5A1,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0D1B14),
                lightAccent: 0x1B684E, darkAccent: 0x68C7A3,
                lightGold: 0xB58429, darkGold: 0xE3BD72
            )

        case .linen:
            return Self.adaptive(
                lightCanvas: 0xEFE9DF, darkCanvas: 0x171311,
                lightGlow: Color(red: 0.72, green: 0.44, blue: 0.26).opacity(0.10),
                darkGlow: Color(red: 0.84, green: 0.54, blue: 0.34).opacity(0.11),
                lightCard: 0xF9F5EE, darkCard: 0x211B18,
                lightInset: 0xE2D9CB, darkInset: 0x2E2621,
                lightInk: 0x281F19, darkInk: 0xF2EAE1,
                lightSec: 0x6E5D50, darkSec: 0xB09E90,
                lightBtn: 0x7A4123, darkBtn: 0xE2A278,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1F140E),
                lightAccent: 0x8C4A27, darkAccent: 0xE29E72,
                lightGold: 0xA87A31, darkGold: 0xDFB773
            )

        case .ink:
            return Self.adaptive(
                lightCanvas: 0xF4F4F3, darkCanvas: 0x121212,
                lightGlow: Color.black.opacity(0.03),
                darkGlow: Color.white.opacity(0.04),
                lightCard: 0xFFFFFF, darkCard: 0x1C1C1C,
                lightInset: 0xE6E6E4, darkInset: 0x282828,
                lightInk: 0x141414, darkInk: 0xEDEDEB,
                lightSec: 0x666663, darkSec: 0x999995,
                lightBtn: 0x181818, darkBtn: 0xEAEAE7,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x121212),
                lightAccent: 0x242424, darkAccent: 0xE2E2DF,
                lightGold: 0xA6833A, darkGold: 0xD8B66E
            )

        case .sage:
            return Self.adaptive(
                lightCanvas: 0xEDF2EE, darkCanvas: 0x101714,
                lightGlow: Color(red: 0.24, green: 0.52, blue: 0.36).opacity(0.10),
                darkGlow: Color(red: 0.38, green: 0.72, blue: 0.54).opacity(0.11),
                lightCard: 0xF8FBF9, darkCard: 0x17211D,
                lightInset: 0xDFE8E1, darkInset: 0x223029,
                lightInk: 0x15231B, darkInk: 0xE8F1EC,
                lightSec: 0x52695B, darkSec: 0x93AC9D,
                lightBtn: 0x23563C, darkBtn: 0x82C9A0,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0C1A12),
                lightAccent: 0x276244, darkAccent: 0x7EC79D,
                lightGold: 0x9D8039, darkGold: 0xDCBE7A
            )

        case .mist:
            return Self.adaptive(
                lightCanvas: 0xF1F5F9, darkCanvas: 0x101622,
                lightGlow: Color(red: 0.22, green: 0.46, blue: 0.86).opacity(0.10),
                darkGlow: Color(red: 0.34, green: 0.58, blue: 0.96).opacity(0.12),
                lightCard: 0xFFFFFF, darkCard: 0x182131,
                lightInset: 0xE2E9F2, darkInset: 0x232F44,
                lightInk: 0x121C2D, darkInk: 0xEAF0F8,
                lightSec: 0x57687F, darkSec: 0x94A6BF,
                lightBtn: 0x1E4E96, darkBtn: 0x7AB0FA,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0C1729),
                lightAccent: 0x2359A8, darkAccent: 0x74AAFA,
                lightGold: 0xA88744, darkGold: 0xDFC17E
            )

        case .dusk:
            return Self.adaptive(
                lightCanvas: 0xF3F1F7, darkCanvas: 0x14121D,
                lightGlow: Color(red: 0.44, green: 0.34, blue: 0.78).opacity(0.09),
                darkGlow: Color(red: 0.58, green: 0.46, blue: 0.94).opacity(0.12),
                lightCard: 0xFCFBFE, darkCard: 0x1D1A29,
                lightInset: 0xE5E1EE, darkInset: 0x292439,
                lightInk: 0x1D182B, darkInk: 0xEFEBF7,
                lightSec: 0x625B76, darkSec: 0xA39BB8,
                lightBtn: 0x4C3D87, darkBtn: 0xB3A3F7,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x161124),
                lightAccent: 0x59479C, darkAccent: 0xAC9AF5,
                lightGold: 0xAA8047, darkGold: 0xE0BE82
            )

        case .dune:
            return Self.adaptive(
                lightCanvas: 0xF4EFE7, darkCanvas: 0x171410,
                lightGlow: Color(red: 0.80, green: 0.56, blue: 0.24).opacity(0.10),
                darkGlow: Color(red: 0.88, green: 0.62, blue: 0.30).opacity(0.11),
                lightCard: 0xFCF9F4, darkCard: 0x221D17,
                lightInset: 0xE6DDD0, darkInset: 0x302820,
                lightInk: 0x251E16, darkInk: 0xF3EBE0,
                lightSec: 0x6D5F4E, darkSec: 0xB0A08D,
                lightBtn: 0x874F1C, darkBtn: 0xE6AB68,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1E150B),
                lightAccent: 0x9B5A20, darkAccent: 0xE6A762,
                lightGold: 0xB38126, darkGold: 0xE5BF73
            )
        }
    }

    private static func adaptive(
        lightCanvas: UInt32, darkCanvas: UInt32,
        lightGlow: Color, darkGlow: Color,
        lightCard: UInt32, darkCard: UInt32,
        lightInset: UInt32, darkInset: UInt32,
        lightInk: UInt32, darkInk: UInt32,
        lightSec: UInt32, darkSec: UInt32,
        lightBtn: UInt32, darkBtn: UInt32,
        lightBtnText: Color, darkBtnText: Color,
        lightAccent: UInt32, darkAccent: UInt32,
        lightGold: UInt32, darkGold: UInt32
    ) -> QuranThemeTokens {
        QuranThemeTokens(
            canvas: dyn(lightCanvas, darkCanvas),
            ambientGlow: dynColor(lightGlow, darkGlow),
            elevatedSurface: dyn(lightCard, darkCard, lightAlpha: 0.96, darkAlpha: 0.94),
            insetSurface: dyn(lightInset, darkInset, lightAlpha: 0.90, darkAlpha: 0.90),
            subtleFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.08) : UIColor.black.withAlphaComponent(0.05) }),
            closeButtonFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.14) : UIColor.black.withAlphaComponent(0.07) }),
            hairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.09) : UIColor.black.withAlphaComponent(0.07) }),
            strongHairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.17) : UIColor.black.withAlphaComponent(0.13) }),
            primaryInk: dyn(lightInk, darkInk),
            secondaryInk: dyn(lightSec, darkSec),
            primaryButtonFill: dyn(lightBtn, darkBtn),
            primaryButtonLabel: dynColor(lightBtnText, darkBtnText),
            accent: dyn(lightAccent, darkAccent),
            softGold: dyn(lightGold, darkGold)
        )
    }

    private static func uiHex(_ hex: UInt32, alpha: CGFloat = 1.0) -> UIColor {
        UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255.0, green: CGFloat((hex >> 8) & 0xFF) / 255.0, blue: CGFloat(hex & 0xFF) / 255.0, alpha: alpha)
    }

    private static func dyn(_ light: UInt32, _ dark: UInt32, lightAlpha: CGFloat = 1.0, darkAlpha: CGFloat = 1.0) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? uiHex(dark, alpha: darkAlpha) : uiHex(light, alpha: lightAlpha) })
    }

    private static func dynColor(_ light: Color, _ dark: Color) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light) })
    }

    static func hexColor(_ hex: UInt32) -> Color {
        Color(.sRGB, red: Double((hex >> 16) & 0xFF) / 255.0, green: Double((hex >> 8) & 0xFF) / 255.0, blue: Double(hex & 0xFF) / 255.0, opacity: 1.0)
    }

    /// Concrete preview tokens for a specific mode (used in Theme Atelier & Share cards).
    func previewTokens(isDark: Bool) -> QuranThemeTokens {
        let trait = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        let base = tokens
        func r(_ c: Color) -> Color { Color(uiColor: UIColor(c).resolvedColor(with: trait)) }
        return QuranThemeTokens(
            canvas: r(base.canvas),
            ambientGlow: r(base.ambientGlow),
            elevatedSurface: r(base.elevatedSurface),
            insetSurface: r(base.insetSurface),
            subtleFill: r(base.subtleFill),
            closeButtonFill: r(base.closeButtonFill),
            hairline: r(base.hairline),
            strongHairline: r(base.strongHairline),
            primaryInk: r(base.primaryInk),
            secondaryInk: r(base.secondaryInk),
            primaryButtonFill: r(base.primaryButtonFill),
            primaryButtonLabel: r(base.primaryButtonLabel),
            accent: r(base.accent),
            softGold: r(base.softGold)
        )
    }
}

private struct QuranThemeKey: EnvironmentKey {
    static let defaultValue: QuranAppTheme = .ivory
}

private struct QuranAppearanceKey: EnvironmentKey {
    static let defaultValue: AppearanceMode = .system
}

extension EnvironmentValues {
    var quranTheme: QuranAppTheme {
        get { self[QuranThemeKey.self] }
        set { self[QuranThemeKey.self] = newValue }
    }

    var quranAppearance: AppearanceMode {
        get { self[QuranAppearanceKey.self] }
        set { self[QuranAppearanceKey.self] = newValue }
    }
}

extension View {
    func quranThemeRoot(_ theme: QuranAppTheme, appearance: AppearanceMode = .system) -> some View {
        self
            .environment(\.quranTheme, theme)
            .environment(\.quranAppearance, appearance)
            .preferredColorScheme(appearance.preferredColorScheme)
    }
}
