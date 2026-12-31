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
        case (.system, .indonesian): return "Otomatis"
        case (.system, .malay): return "Automatik"
        case (.system, _): return "Auto"

        case (.light, .indonesian), (.light, .malay): return "Terang"
        case (.light, _): return "Light"

        case (.dark, .indonesian), (.dark, .malay): return "Gelap"
        case (.dark, _): return "Dark"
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

// MARK: - Universal Adaptive Device Metrics (All iPhones SE..Pro Max, iPad Split View/Stage Manager, & iPhone Duo Folded/Unfolded)

@MainActor
enum QuranDeviceMetrics {
    private static var activeWindowScene: UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first(where: { $0.activationState == .foregroundActive })
            ?? scenes.first(where: { $0.activationState == .foregroundInactive })
            ?? scenes.first
    }

    private static var activeKeyWindow: UIWindow? {
        let scene = activeWindowScene
        return scene?.windows.first(where: \.isKeyWindow) ?? scene?.windows.first
    }

    /// Live app window viewport bounds (dynamically reflects iPad Split View / Stage Manager & iPhone Duo fold/unfold!).
    static var windowBounds: CGRect {
        if let win = activeKeyWindow, win.bounds.width > 120, win.bounds.height > 120 {
            return win.bounds
        }
        return screenBounds
    }

    static var screenBounds: CGRect {
        if let win = activeKeyWindow, win.bounds.width > 120, win.bounds.height > 120 {
            return win.bounds
        }
        return activeWindowScene?.screen.bounds ?? CGRect(x: 0, y: 0, width: 393, height: 852)
    }

    private static var screenScale: CGFloat {
        activeWindowScene?.screen.scale ?? 3.0
    }

    static var isPadIdiom: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    static var isWideViewport: Bool {
        windowBounds.width >= 640
    }

    nonisolated static func isWideCanvas(for width: CGFloat) -> Bool {
        width >= 640
    }

    nonisolated static func isSplitStudyCapable(for width: CGFloat) -> Bool {
        width >= 660
    }

    /// Maximum comfortable editorial width on iPad & unfolded iPhone Duo (full width on all standard/compact iPhones).
    nonisolated static let readableColumnMaxWidth: CGFloat = 980
    nonisolated static let journalColumnMaxWidth: CGFloat = 860
    nonisolated static let readerColumnMaxWidth: CGFloat = 820
    nonisolated static let readerDockMaxWidth: CGFloat = 660
    nonisolated static let floatingDrawerMaxWidth: CGFloat = 580
    nonisolated static let floatingDockMaxWidth: CGFloat = 560
    nonisolated static let startControlMaxWidth: CGFloat = 404

    static var drawerOuterGap: CGFloat {
        if isWideViewport { return 20.0 }
        return rawBottomSafeInset > 0 ? 9.0 : 8.0
    }

    static var displayCornerRadius: CGFloat {
        if isWideViewport { return 38.0 }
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
        case 320...365: return topSafe >= 44 ? 42.0 : 28.0
        default: return width >= 400 ? 62.0 : 50.0
        }
    }

    static var drawerCornerRadius: CGFloat {
        if isWideViewport { return 30.0 }
        guard rawBottomSafeInset > 0 else { return 22.0 }
        return max(26.0, displayCornerRadius - drawerOuterGap)
    }

    static var topSafeInset: CGFloat {
        max(20, activeKeyWindow?.safeAreaInsets.top ?? 59)
    }

    private static var rawBottomSafeInset: CGFloat {
        activeKeyWindow?.safeAreaInsets.bottom ?? 34
    }

    static var bottomSafeInset: CGFloat { max(16, rawBottomSafeInset) }
    static var rawBottomInset: CGFloat { rawBottomSafeInset }
}

// MARK: - Theme Tokens

struct QuranThemeTokens: Sendable {
    let canvas: Color
    let ambientGlow: Color
    let secondaryGlow: Color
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

// MARK: - 9 Handcrafted Editorial & Atmospheric Themes (Including Special Total Ramadan Edition!)

enum QuranAppTheme: String, CaseIterable, Identifiable, Codable, Sendable {
    case cobalt
    case ivory
    case madinah
    case linen
    case ink
    case orange
    case fuchsia
    case crimson
    case violet
    case mist
    case sage
    case dusk
    case dune
    case jumuah
    case ramadan
    case eid

    static let storageKey = "alquran.selectedTheme.v5"
    private static let prevStorageKey = "alquran.selectedTheme.v4"
    private static let legacyStorageKey = "alquran.selectedTheme.v3"

    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        let raw = (try? c.decode(String.self)) ?? ""
        self = Self.migrate(rawValue: raw) ?? .cobalt
    }

    private static func migrate(rawValue: String) -> QuranAppTheme? {
        if let exact = QuranAppTheme(rawValue: rawValue) { return exact }
        switch rawValue {
        case "minimal": return .ivory
        case "parchment": return .madinah
        case "forest", "emerald": return .sage
        case "sky", "ocean", "turquoise": return .mist
        case "rose", "indigo": return .dusk
        case "amber", "tangerine", "citrine": return .dune
        case "vermilion", "persimmon": return .orange
        case "cerise": return .fuchsia
        default: return nil
        }
    }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.cobalt, .indonesian), (.cobalt, .malay): return "Kobalt"
        case (.cobalt, _): return "Cobalt"

        case (.ivory, .indonesian), (.ivory, .malay): return "Gading"
        case (.ivory, _): return "Ivory"

        case (.madinah, _): return "Madinah"

        case (.linen, _): return "Linen"

        case (.ink, .indonesian), (.ink, .malay): return "Tinta"
        case (.ink, _): return "Ink"

        case (.orange, .indonesian): return "Oranye"
        case (.orange, .malay): return "Oren"
        case (.orange, _): return "Orange"

        case (.fuchsia, _): return "Fuchsia"

        case (.crimson, .indonesian), (.crimson, .malay): return "Krimson"
        case (.crimson, _): return "Crimson"

        case (.violet, _): return "Violet"

        case (.sage, _): return "Sage"

        case (.mist, .indonesian), (.mist, .malay): return "Kabut"
        case (.mist, _): return "Mist"

        case (.dusk, .indonesian), (.dusk, .malay): return "Senja"
        case (.dusk, _): return "Dusk"

        case (.dune, .indonesian), (.dune, .malay): return "Pasir"
        case (.dune, _): return "Dune"

        case (.jumuah, .indonesian): return "Jum'at"
        case (.jumuah, .malay): return "Jumaat"
        case (.jumuah, _): return "Jumu'ah"

        case (.ramadan, .indonesian): return "Ramadhan"
        case (.ramadan, .malay), (.ramadan, _): return "Ramadan"

        case (.eid, .indonesian): return "Hari Besar"
        case (.eid, .malay): return "Hari Kebesaran"
        case (.eid, _): return "Eid & Holidays"
        }
    }

    /// Clean, single-word minimalist label for the Start Page inline expanding pillbar.
    func startPillTitle(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.eid, .indonesian), (.eid, .malay): return "Hari Raya"
        case (.eid, _): return "Eid"
        default:
            return title(for: language)
        }
    }

    /// Pure, serene, distinct minimalist satin swatch gradient for the Start Page theme dots (zero bullseye clutter).
    func startSwatchGradient(isDark: Bool) -> LinearGradient {
        let pair: (UInt32, UInt32) = {
            switch (self, isDark) {
            case (.cobalt, false):  return (0x0A36F0, 0x051FA8)
            case (.cobalt, true):   return (0x4D80FF, 0x0D3CE8)
            case (.ivory, false):   return (0xFFFFFF, 0xB8B8C0)
            case (.ivory, true):    return (0x44444C, 0x000000)
            case (.madinah, false): return (0x117550, 0x085236)
            case (.madinah, true):  return (0x3CE0A4, 0x1D9C6D)
            case (.linen, false):   return (0xB55324, 0x8C3812)
            case (.linen, true):    return (0xF59558, 0xC96830)
            case (.ink, false):     return (0x2D2E33, 0x17181B)
            case (.ink, true):      return (0x9497A1, 0x676A73)
            case (.orange, false):  return (0xEE4A22, 0xBD2B0D)
            case (.orange, true):   return (0xFF6338, 0xDC4726)
            case (.fuchsia, false): return (0xF400A1, 0xAD0072)
            case (.fuchsia, true):  return (0xFF36B8, 0xE60098)
            case (.crimson, false): return (0xC9042E, 0x910220)
            case (.crimson, true):  return (0xFF3D63, 0xC9042E)
            case (.violet, false):  return (0x640EE3, 0x4307A8)
            case (.violet, true):   return (0xA863FF, 0x6814E6)
            case (.sage, false):    return (0x3B8759, 0x22663D)
            case (.sage, true):     return (0x5AD692, 0x329E63)
            case (.mist, false):    return (0x1A66C4, 0x0C4899)
            case (.mist, true):     return (0x57A3FF, 0x2A72D1)
            case (.dusk, false):    return (0x5E42BA, 0x402796)
            case (.dusk, true):     return (0xA085FF, 0x6F52D4)
            case (.dune, false):    return (0xC76D16, 0x9C4E06)
            case (.dune, true):     return (0xF7A440, 0xC9741C)
            case (.jumuah, false):  return (0x0A6141, 0xC48A16)
            case (.jumuah, true):   return (0x28BF88, 0xF2C65C)
            case (.ramadan, false): return (0x183369, 0xC98B14)
            case (.ramadan, true):  return (0x2E53A6, 0xF7C14F)
            case (.eid, false):     return (0x821638, 0xD4921E)
            case (.eid, true):      return (0xCC3960, 0xF7CC64)
            }
        }()
        return LinearGradient(
            colors: [Self.hexColor(pair.0), Self.hexColor(pair.1)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    func subtitle(for language: AppLanguage, isDark: Bool) -> String {
        switch (self, isDark) {
        case (.cobalt, false):
            return L.m(language, en: "Royal cobalt blue", id: "Biru kobalt pekat", nl: "Koningskobalt", fr: "Bleu cobalt royal", de: "Königliches Kobaltblau", zh: "皇家钴蓝", ja: "ロイヤルコバルト")
        case (.cobalt, true):
            return L.m(language, en: "Midnight ultramarine", id: "Biru kobalt malam", nl: "Diep ultramarijn", fr: "Outremer nocturne", de: "Tiefes Ultramarin", zh: "深邃群青", ja: "ディープコバルト")
        case (.ivory, false):
            return L.m(language, en: "Pure white & black", id: "Putih & hitam murni", ms: "Putih & hitam tulen")
        case (.ivory, true):
            return L.m(language, en: "Pure black & white", id: "Hitam & putih murni", ms: "Hitam & putih tulen")
        case (.madinah, false):
            return L.m(language, en: "Rich emerald & cream", id: "Hijau Nabawi pekat", ms: "Hijau Nabawi pekat")
        case (.madinah, true):
            return L.m(language, en: "Deep Nabawi green", id: "Hijau Nabawi gelap", ms: "Hijau Nabawi gelap")
        case (.linen, false):
            return L.m(language, en: "Rich sienna & linen", id: "Terakota & linen pekat", ms: "Terakota & linen pekat")
        case (.linen, true):
            return L.m(language, en: "Deep sienna brown", id: "Cokelat sienna gelap", ms: "Coklat sienna gelap")
        case (.ink, false):
            return L.m(language, en: "Warm charcoal & paper", id: "Arang & kertas hangat", ms: "Arang & kertas hangat")
        case (.ink, true):
            return L.m(language, en: "Charcoal & warm gray", id: "Hitam arang & abu-abu", ms: "Hitam arang & kelabu")
        case (.orange, false):
            return L.m(language, en: "Bold vermilion orange", id: "Oranye vermilion pekat", ms: "Oren vermilion pekat")
        case (.orange, true):
            return L.m(language, en: "Deep ember orange", id: "Oranye bara pekat", ms: "Oren bara pekat")
        case (.fuchsia, false):
            return L.m(language, en: "Bold jewel fuchsia", id: "Pink fuchsia pekat", nl: "Diep fuchsiaroze", fr: "Rose fuchsia intense", de: "Sattes Fuchsiapink", zh: "浓郁品红", ja: "ジュエルフクシア")
        case (.fuchsia, true):
            return L.m(language, en: "Nocturnal fuchsia", id: "Fuchsia malam pekat", nl: "Nachtelijk fuchsia", fr: "Fuchsia nocturne", de: "Tiefes Nachtfuchsia", zh: "深邃品红", ja: "ディープフクシア")
        case (.crimson, false):
            return L.m(language, en: "Ruby garnet red", id: "Merah delima pekat", nl: "Robijnrood", fr: "Rouge grenat intense", de: "Sattes Rubinrot", zh: "浓郁石榴红", ja: "ルビークリムゾン")
        case (.crimson, true):
            return L.m(language, en: "Deep velvet ruby", id: "Merah delima gelap", nl: "Diep robijnrood", fr: "Grenat nocturne", de: "Tiefes Samtrubin", zh: "深邃绯红", ja: "ディープクリムゾン")
        case (.violet, false):
            return L.m(language, en: "Royal iris violet", id: "Ungu violet pekat", nl: "Koningsviolet", fr: "Violet iris royal", de: "Königliches Violett", zh: "皇家紫罗兰", ja: "ロイヤルバイオレット")
        case (.violet, true):
            return L.m(language, en: "Deep amethyst night", id: "Violet malam pekat", nl: "Diep amethist", fr: "Améthyste nocturne", de: "Tiefes Amethystviolett", zh: "深邃紫晶", ja: "ディープバイオレット")
        case (.sage, false):
            return L.m(language, en: "Rich botanical green", id: "Hijau sage pekat", ms: "Hijau sage pekat")
        case (.sage, true):
            return L.m(language, en: "Deep forest green", id: "Hijau hutan pekat", ms: "Hijau hutan pekat")
        case (.mist, false):
            return L.m(language, en: "Rich cerulean blue", id: "Biru langit pekat", ms: "Biru langit pekat")
        case (.mist, true):
            return L.m(language, en: "Deep ocean slate", id: "Biru samudra gelap", ms: "Biru lautan gelap")
        case (.dusk, false):
            return L.m(language, en: "Deep twilight plum", id: "Ungu senja pekat", ms: "Ungu senja pekat")
        case (.dusk, true):
            return L.m(language, en: "Midnight plum", id: "Ungu malam pekat", ms: "Ungu malam pekat")
        case (.dune, false):
            return L.m(language, en: "Rich Sahara amber", id: "Amber gurun pekat", ms: "Amber gurun pekat")
        case (.dune, true):
            return L.m(language, en: "Deep desert amber", id: "Amber gurun gelap", ms: "Amber gurun gelap")
        case (.jumuah, false):
            return L.m(language, en: "Green & gold", id: "Hijau & emas pekat", nl: "Groen & goud", fr: "Vert & or", de: "Grün & Gold", zh: "绿配金", ja: "グリーン・ゴールド")
        case (.jumuah, true):
            return L.m(language, en: "Dark green & gold", id: "Hijau gelap & emas", nl: "Donkergroen & goud", fr: "Vert foncé & or", de: "Dunkelgrün & Gold", zh: "深绿金调", ja: "深緑・ゴールド")
        case (.ramadan, false):
            return L.m(language, en: "Amber gold & indigo", id: "Emas & indigo pekat", nl: "Crème & goud", fr: "Crème & or", de: "Creme & Gold", zh: "米白金调", ja: "クリーム・ゴールド")
        case (.ramadan, true):
            return L.m(language, en: "Navy & gold", id: "Biru tua & emas", nl: "Marine & goud", fr: "Bleu nuit & or", de: "Nachtblau & Gold", zh: "深蓝金调", ja: "ネイビー・ゴールド")
        case (.eid, false):
            return L.m(language, en: "Rose ruby & gold", id: "Marun & emas pekat", nl: "Parel & goud", fr: "Perle & or", de: "Perlmutt & Gold", zh: "珍珠金调", ja: "パール・ゴールド")
        case (.eid, true):
            return L.m(language, en: "Burgundy & gold", id: "Marun gelap & emas", nl: "Bordeaux & goud", fr: "Bordeaux & or", de: "Burgund & Gold", zh: "酒红金调", ja: "バーガンディ・ゴールド")
        }
    }

    static let essentialThemes: [QuranAppTheme] = [.cobalt, .ivory, .madinah, .linen, .ink]
    static let atmosphericThemes: [QuranAppTheme] = [
        .orange, .fuchsia, .crimson, .violet,
        .mist, .sage, .dusk, .dune
    ]
    static let specialOccasionThemes: [QuranAppTheme] = [.jumuah, .ramadan, .eid]
    static let startPageQuickThemes: [QuranAppTheme] = [.cobalt, .ivory, .orange, .madinah, .fuchsia, .jumuah, .ramadan]

    static var persisted: QuranAppTheme {
        if let raw = UserDefaults.standard.string(forKey: storageKey),
           let parsed = migrate(rawValue: raw) {
            return parsed
        }
        if let prev = UserDefaults.standard.string(forKey: prevStorageKey),
           prev != "ivory",
           let migrated = migrate(rawValue: prev) {
            return migrated
        }
        if let legacy = UserDefaults.standard.string(forKey: legacyStorageKey),
           legacy != "ivory",
           let migrated = migrate(rawValue: legacy) {
            return migrated
        }
        return .cobalt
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
        case .cobalt:
            // #1 Default Signature Theme — Deep, Vivid Royal Ultramarine-Cobalt (Light & Dark)
            return Self.adaptive(
                lightCanvas: 0xA8C3FA, darkCanvas: 0x040E2B,
                lightGlow: Color(red: 0.03, green: 0.20, blue: 0.94).opacity(0.48),
                darkGlow: Color(red: 0.12, green: 0.36, blue: 1.00).opacity(0.44),
                lightGlow2: Color(red: 0.14, green: 0.46, blue: 0.98).opacity(0.38),
                darkGlow2: Color(red: 0.08, green: 0.24, blue: 0.90).opacity(0.30),
                lightCard: 0xF3F7FF, darkCard: 0x0B1A40,
                lightInset: 0x93B4F7, darkInset: 0x132B63,
                lightInk: 0x040B1F, darkInk: 0xF2F6FF,
                lightSec: 0x1E366B, darkSec: 0x9EB4DE,
                lightBtn: 0x072FD4, darkBtn: 0x5E8EFF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x030A1C),
                lightAccent: 0x062BC4, darkAccent: 0x6996FF,
                lightGold: 0xAF7B1E, darkGold: 0xF0CA7A
            )

        case .ivory:
            // Pure Apple-Keynote Architectural Monochrome Black & White (High-Contrast Studio Alabaster/White & True #000000 OLED Black)
            return Self.adaptive(
                lightCanvas: 0xEFEFF4, darkCanvas: 0x000000,
                lightGlow: Color.white.opacity(0.96),
                darkGlow: Color.white.opacity(0.11),
                lightGlow2: Color.black.opacity(0.068),
                darkGlow2: Color(white: 0.78).opacity(0.055),
                lightCard: 0xFFFFFF, darkCard: 0x121215,
                lightInset: 0xDFDFE6, darkInset: 0x202026,
                lightInk: 0x000000, darkInk: 0xFFFFFF,
                lightSec: 0x4E4E54, darkSec: 0xA0A0A8,
                lightBtn: 0x000000, darkBtn: 0xFFFFFF,
                lightBtnText: .white, darkBtnText: .black,
                lightAccent: 0x0A0A0C, darkAccent: 0xFFFFFF,
                lightGold: 0x1F1F24, darkGold: 0xE2E2E8
            )

        case .madinah:
            return Self.adaptive(
                lightCanvas: 0xDCCBA6, darkCanvas: 0x051811,
                lightGlow: Color(red: 0.03, green: 0.54, blue: 0.36).opacity(0.36),
                darkGlow: Color(red: 0.12, green: 0.82, blue: 0.55).opacity(0.36),
                lightGlow2: Color(red: 0.84, green: 0.58, blue: 0.14).opacity(0.30),
                darkGlow2: Color(red: 0.90, green: 0.68, blue: 0.22).opacity(0.22),
                lightCard: 0xFCF7EB, darkCard: 0x0D281D,
                lightInset: 0xCBB992, darkInset: 0x163D2D,
                lightInk: 0x14120B, darkInk: 0xF4F2EA,
                lightSec: 0x4E4330, darkSec: 0x9BB8AA,
                lightBtn: 0x0A573C, darkBtn: 0x4AE6AB,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x04130D),
                lightAccent: 0x086143, darkAccent: 0x4AE6AB,
                lightGold: 0xB37A14, darkGold: 0xF2CE74
            )

        case .linen:
            return Self.adaptive(
                lightCanvas: 0xE0C5A6, darkCanvas: 0x170D09,
                lightGlow: Color(red: 0.78, green: 0.35, blue: 0.13).opacity(0.36),
                darkGlow: Color(red: 0.92, green: 0.48, blue: 0.22).opacity(0.34),
                lightGlow2: Color(red: 0.82, green: 0.56, blue: 0.24).opacity(0.28),
                darkGlow2: Color(red: 0.78, green: 0.48, blue: 0.22).opacity(0.22),
                lightCard: 0xFBF4EC, darkCard: 0x261711,
                lightInset: 0xD1B18E, darkInset: 0x38231A,
                lightInk: 0x20150E, darkInk: 0xF7F0E8,
                lightSec: 0x574132, darkSec: 0xBAA694,
                lightBtn: 0x7A3210, darkBtn: 0xF79E68,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x170B05),
                lightAccent: 0x8A3812, darkAccent: 0xF79E68,
                lightGold: 0xA86E18, darkGold: 0xECC272
            )

        case .ink:
            return Self.adaptive(
                lightCanvas: 0xEAE8E1, darkCanvas: 0x050506,
                lightGlow: Color.black.opacity(0.075),
                darkGlow: Color.white.opacity(0.065),
                lightGlow2: Color(red: 0.72, green: 0.56, blue: 0.24).opacity(0.10),
                darkGlow2: Color.white.opacity(0.038),
                lightCard: 0xFAF9F6, darkCard: 0x111114,
                lightInset: 0xDAD8D0, darkInset: 0x1D1D22,
                lightInk: 0x101012, darkInk: 0xF6F6F4,
                lightSec: 0x575752, darkSec: 0x9A9AA0,
                lightBtn: 0x141416, darkBtn: 0xF4F4F2,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x09090B),
                lightAccent: 0x1C1C20, darkAccent: 0xF2F2F0,
                lightGold: 0xA8802A, darkGold: 0xE2C278
            )

        case .orange:
            // Bold Dominant Multi-Layered Vermilion-Persimmon (#DC4726 Signature — Deeply Saturated Yet Organically Shaded!)
            return Self.adaptive(
                lightCanvas: 0xE86540, darkCanvas: 0x1F0703,
                lightGlow: Color(red: 0.863, green: 0.278, blue: 0.149).opacity(0.68),
                darkGlow: Color(red: 0.863, green: 0.278, blue: 0.149).opacity(0.52),
                lightGlow2: Color(red: 0.74, green: 0.19, blue: 0.08).opacity(0.46),
                darkGlow2: Color(red: 0.96, green: 0.42, blue: 0.12).opacity(0.36),
                lightCard: 0xFFF1EB, darkCard: 0x300E07,
                lightInset: 0xF0A187, darkInset: 0x47170C,
                lightInk: 0x110301, darkInk: 0xFFF3EE,
                lightSec: 0x451307, darkSec: 0xD9A896,
                lightBtn: 0xBD2B0E, darkBtn: 0xFF5930,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1A0401),
                lightAccent: 0xB5270B, darkAccent: 0xFF643D,
                lightGold: 0xA6520A, darkGold: 0xF7B859
            )

        case .fuchsia:
            return Self.adaptive(
                lightCanvas: 0xF09FD0, darkCanvas: 0x1C0415,
                lightGlow: Color(red: 0.957, green: 0.000, blue: 0.631).opacity(0.50),
                darkGlow: Color(red: 0.957, green: 0.040, blue: 0.650).opacity(0.44),
                lightGlow2: Color(red: 0.82, green: 0.08, blue: 0.56).opacity(0.38),
                darkGlow2: Color(red: 0.76, green: 0.12, blue: 0.64).opacity(0.28),
                lightCard: 0xFFF2F9, darkCard: 0x2D0A22,
                lightInset: 0xE887C1, darkInset: 0x421133,
                lightInk: 0x1C0312, darkInk: 0xFCF2F8,
                lightSec: 0x54153C, darkSec: 0xCCA1BC,
                lightBtn: 0xD1008A, darkBtn: 0xFF45BC,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1A0311),
                lightAccent: 0xC40081, darkAccent: 0xFF52C1,
                lightGold: 0xB5761B, darkGold: 0xF2C879
            )

        case .crimson:
            return Self.adaptive(
                lightCanvas: 0xF0A5B5, darkCanvas: 0x1E0409,
                lightGlow: Color(red: 0.84, green: 0.02, blue: 0.20).opacity(0.48),
                darkGlow: Color(red: 0.94, green: 0.10, blue: 0.30).opacity(0.42),
                lightGlow2: Color(red: 0.74, green: 0.08, blue: 0.22).opacity(0.36),
                darkGlow2: Color(red: 0.78, green: 0.12, blue: 0.26).opacity(0.28),
                lightCard: 0xFFF2F5, darkCard: 0x300A12,
                lightInset: 0xE88B9F, darkInset: 0x47101C,
                lightInk: 0x1F0309, darkInk: 0xFCF2F4,
                lightSec: 0x571624, darkSec: 0xCCA3AC,
                lightBtn: 0xB5032A, darkBtn: 0xFF4D70,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1C0309),
                lightAccent: 0xAA0227, darkAccent: 0xFF5B7B,
                lightGold: 0xB5781A, darkGold: 0xF2C979
            )

        case .violet:
            return Self.adaptive(
                lightCanvas: 0xC5AFF8, darkCanvas: 0x110529,
                lightGlow: Color(red: 0.42, green: 0.07, blue: 0.94).opacity(0.48),
                darkGlow: Color(red: 0.54, green: 0.20, blue: 1.00).opacity(0.44),
                lightGlow2: Color(red: 0.68, green: 0.16, blue: 0.88).opacity(0.36),
                darkGlow2: Color(red: 0.44, green: 0.12, blue: 0.86).opacity(0.28),
                lightCard: 0xF6F2FF, darkCard: 0x1E0D3D,
                lightInset: 0xB196F5, darkInset: 0x2F165C,
                lightInk: 0x110426, darkInk: 0xF6F2FF,
                lightSec: 0x391E66, darkSec: 0xB8A6DB,
                lightBtn: 0x580CD4, darkBtn: 0xAD73FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0E0420),
                lightAccent: 0x5009C4, darkAccent: 0xB782FF,
                lightGold: 0xB07A20, darkGold: 0xF0CA7D
            )

        case .sage:
            return Self.adaptive(
                lightCanvas: 0xB5DBC2, darkCanvas: 0x061910,
                lightGlow: Color(red: 0.08, green: 0.56, blue: 0.34).opacity(0.38),
                darkGlow: Color(red: 0.20, green: 0.82, blue: 0.50).opacity(0.36),
                lightGlow2: Color(red: 0.42, green: 0.72, blue: 0.32).opacity(0.28),
                darkGlow2: Color(red: 0.14, green: 0.56, blue: 0.40).opacity(0.22),
                lightCard: 0xF2FAF5, darkCard: 0x0F291D,
                lightInset: 0x9CCBB0, darkInset: 0x183D2C,
                lightInk: 0x0A1A11, darkInk: 0xEEF7F1,
                lightSec: 0x2E4F3B, darkSec: 0x9ABAA7,
                lightBtn: 0x115232, darkBtn: 0x62DE98,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x04130B),
                lightAccent: 0x135C38, darkAccent: 0x62DE98,
                lightGold: 0xA17820, darkGold: 0xE8C878
            )

        case .mist:
            return Self.adaptive(
                lightCanvas: 0xB2D1F5, darkCanvas: 0x051529,
                lightGlow: Color(red: 0.06, green: 0.46, blue: 0.94).opacity(0.40),
                darkGlow: Color(red: 0.18, green: 0.62, blue: 1.00).opacity(0.36),
                lightGlow2: Color(red: 0.22, green: 0.70, blue: 0.96).opacity(0.30),
                darkGlow2: Color(red: 0.12, green: 0.42, blue: 0.88).opacity(0.24),
                lightCard: 0xF2F8FF, darkCard: 0x0D2440,
                lightInset: 0x98C0F0, darkInset: 0x16365E,
                lightInk: 0x071426, darkInk: 0xEEF5FC,
                lightSec: 0x2D486B, darkSec: 0x9AB4D4,
                lightBtn: 0x0A479E, darkBtn: 0x63ABFF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x040F1F),
                lightAccent: 0x0C51B3, darkAccent: 0x63ABFF,
                lightGold: 0xAA7F28, darkGold: 0xEAC87C
            )

        case .dusk:
            return Self.adaptive(
                lightCanvas: 0xC8BAF2, darkCanvas: 0x110A24,
                lightGlow: Color(red: 0.40, green: 0.22, blue: 0.88).opacity(0.38),
                darkGlow: Color(red: 0.54, green: 0.38, blue: 0.98).opacity(0.36),
                lightGlow2: Color(red: 0.86, green: 0.34, blue: 0.60).opacity(0.28),
                darkGlow2: Color(red: 0.78, green: 0.30, blue: 0.56).opacity(0.22),
                lightCard: 0xF6F3FF, darkCard: 0x1D1438,
                lightInset: 0xB3A2EB, darkInset: 0x2C2052,
                lightInk: 0x130C24, darkInk: 0xF4F0FC,
                lightSec: 0x413561, darkSec: 0xB0A6CF,
                lightBtn: 0x402794, darkBtn: 0xAA91FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0C081C),
                lightAccent: 0x492DA3, darkAccent: 0xAA91FF,
                lightGold: 0xAD762A, darkGold: 0xECC67C
            )

        case .dune:
            return Self.adaptive(
                lightCanvas: 0xE8C693, darkCanvas: 0x1A0F05,
                lightGlow: Color(red: 0.90, green: 0.50, blue: 0.08).opacity(0.40),
                darkGlow: Color(red: 0.96, green: 0.58, blue: 0.16).opacity(0.36),
                lightGlow2: Color(red: 0.92, green: 0.68, blue: 0.24).opacity(0.30),
                darkGlow2: Color(red: 0.80, green: 0.44, blue: 0.12).opacity(0.22),
                lightCard: 0xFFF9F0, darkCard: 0x2B1A0B,
                lightInset: 0xDCB376, darkInset: 0x402812,
                lightInk: 0x1F150A, darkInk: 0xF7F1E6,
                lightSec: 0x57432C, darkSec: 0xC2AE93,
                lightBtn: 0x8A4306, darkBtn: 0xF7A84D,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x170D04),
                lightAccent: 0x9C4C08, darkAccent: 0xF7A84D,
                lightGold: 0xB57910, darkGold: 0xF0C96E
            )

        case .jumuah:
            return Self.adaptive(
                lightCanvas: 0xBAE0CA, darkCanvas: 0x041A12,
                lightGlow: Color(red: 0.04, green: 0.56, blue: 0.36).opacity(0.40),
                darkGlow: Color(red: 0.12, green: 0.78, blue: 0.50).opacity(0.36),
                lightGlow2: Color(red: 0.88, green: 0.66, blue: 0.14).opacity(0.34),
                darkGlow2: Color(red: 0.94, green: 0.74, blue: 0.24).opacity(0.24),
                lightCard: 0xF4FBF7, darkCard: 0x0B2B1E,
                lightInset: 0xA0D1B5, darkInset: 0x14402F,
                lightInk: 0x0B1A13, darkInk: 0xF0F8F4,
                lightSec: 0x335243, darkSec: 0x9EC2B0,
                lightBtn: 0x0B5439, darkBtn: 0x4EE0A5,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x04130D),
                lightAccent: 0x0C5E40, darkAccent: 0x4EE0A5,
                lightGold: 0xB57F12, darkGold: 0xF6D072
            )

        case .ramadan:
            return Self.adaptive(
                lightCanvas: 0xEAD1A0, darkCanvas: 0x051029,
                lightGlow: Color(red: 0.90, green: 0.62, blue: 0.08).opacity(0.42),
                darkGlow: Color(red: 0.98, green: 0.74, blue: 0.22).opacity(0.34),
                lightGlow2: Color(red: 0.10, green: 0.28, blue: 0.70).opacity(0.28),
                darkGlow2: Color(red: 0.14, green: 0.38, blue: 0.92).opacity(0.32),
                lightCard: 0xFFFBF2, darkCard: 0x0D1E42,
                lightInset: 0xDCBE84, darkInset: 0x172E61,
                lightInk: 0x111624, darkInk: 0xF9F4E8,
                lightSec: 0x52452F, darkSec: 0xA6B6D4,
                lightBtn: 0x112447, darkBtn: 0xF8C558,
                lightBtnText: Self.hexColor(0xFDF6E4), darkBtnText: Self.hexColor(0x070E1D),
                lightAccent: 0x945D06, darkAccent: 0xF8C558,
                lightGold: 0xC28310, darkGold: 0xFAD273
            )

        case .eid:
            return Self.adaptive(
                lightCanvas: 0xF0C2B9, darkCanvas: 0x1C050D,
                lightGlow: Color(red: 0.72, green: 0.12, blue: 0.30).opacity(0.36),
                darkGlow: Color(red: 0.96, green: 0.76, blue: 0.42).opacity(0.32),
                lightGlow2: Color(red: 0.88, green: 0.62, blue: 0.14).opacity(0.34),
                darkGlow2: Color(red: 0.80, green: 0.16, blue: 0.36).opacity(0.30),
                lightCard: 0xFFF7F5, darkCard: 0x2E0C18,
                lightInset: 0xE5ABA0, darkInset: 0x451325,
                lightInk: 0x220A11, darkInk: 0xFCF2EF,
                lightSec: 0x5C3640, darkSec: 0xC9A8B2,
                lightBtn: 0x731533, darkBtn: 0xF8BE74,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x18060C),
                lightAccent: 0x801839, darkAccent: 0xF8BE74,
                lightGold: 0xBD7E14, darkGold: 0xFAD57A
            )
        }
    }

    private static func adaptive(
        lightCanvas: UInt32, darkCanvas: UInt32,
        lightGlow: Color, darkGlow: Color,
        lightGlow2: Color, darkGlow2: Color,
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
            secondaryGlow: dynColor(lightGlow2, darkGlow2),
            elevatedSurface: dyn(lightCard, darkCard, lightAlpha: 0.96, darkAlpha: 0.97),
            insetSurface: dyn(lightInset, darkInset, lightAlpha: 0.90, darkAlpha: 0.94),
            subtleFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.075) : UIColor.black.withAlphaComponent(0.05) }),
            closeButtonFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.13) : UIColor.black.withAlphaComponent(0.07) }),
            hairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.105) : UIColor.black.withAlphaComponent(0.07) }),
            strongHairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.185) : UIColor.black.withAlphaComponent(0.13) }),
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
            secondaryGlow: r(base.secondaryGlow),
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
    static let defaultValue: QuranAppTheme = .cobalt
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
