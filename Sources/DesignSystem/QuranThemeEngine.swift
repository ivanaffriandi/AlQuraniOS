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
            return L.m(language, en: "Royal cobalt blue", id: "Biru kobalt", nl: "Koningskobalt", fr: "Bleu cobalt royal", de: "Königliches Kobaltblau", zh: "皇家钴蓝", ja: "ロイヤルコバルト")
        case (.cobalt, true):
            return L.m(language, en: "Midnight ultramarine", id: "Biru kobalt malam", nl: "Diep ultramarijn", fr: "Outremer nocturne", de: "Tiefes Ultramarin", zh: "深邃群青", ja: "ディープコバルト")
        case (.ivory, false):
            return L.m(language, en: "Pure white & black", id: "Putih & hitam murni", ms: "Putih & hitam tulen")
        case (.ivory, true):
            return L.m(language, en: "Pure black & white", id: "Hitam & putih murni", ms: "Hitam & putih tulen")
        case (.madinah, false):
            return L.m(language, en: "Emerald & warm cream", id: "Hijau Nabawi & krem", ms: "Hijau Nabawi & krim")
        case (.madinah, true):
            return L.m(language, en: "Deep Nabawi green", id: "Hijau Nabawi gelap", ms: "Hijau Nabawi gelap")
        case (.linen, false):
            return L.m(language, en: "Warm linen & terracotta", id: "Linen hangat & terakota", ms: "Linen hangat & terakota")
        case (.linen, true):
            return L.m(language, en: "Deep sienna brown", id: "Cokelat sienna gelap", ms: "Coklat sienna gelap")
        case (.ink, false):
            return L.m(language, en: "Warm charcoal & paper", id: "Arang & kertas hangat", ms: "Arang & kertas hangat")
        case (.ink, true):
            return L.m(language, en: "Charcoal & warm gray", id: "Hitam arang & abu-abu", ms: "Hitam arang & kelabu")
        case (.orange, false):
            return L.m(language, en: "Warm vermilion orange", id: "Oranye vermilion", ms: "Oren vermilion")
        case (.orange, true):
            return L.m(language, en: "Deep ember orange", id: "Oranye bara malam", ms: "Oren bara malam")
        case (.fuchsia, false):
            return L.m(language, en: "Vibrant fuchsia pink", id: "Pink fuchsia cerah", nl: "Helder fuchsiaroze", fr: "Rose fuchsia vif", de: "Klares Fuchsiapink", zh: "鲜亮品红", ja: "ビビッドフクシア")
        case (.fuchsia, true):
            return L.m(language, en: "Nocturnal fuchsia", id: "Fuchsia malam", nl: "Nachtelijk fuchsia", fr: "Fuchsia nocturne", de: "Tiefes Nachtfuchsia", zh: "深邃品红", ja: "ディープフクシア")
        case (.crimson, false):
            return L.m(language, en: "Ruby crimson red", id: "Merah delima", nl: "Robijnrood", fr: "Rouge grenat", de: "Rubinrot", zh: "石榴红", ja: "ルビークリムゾン")
        case (.crimson, true):
            return L.m(language, en: "Deep velvet ruby", id: "Merah delima gelap", nl: "Diep robijnrood", fr: "Grenat nocturne", de: "Tiefes Samtrubin", zh: "深邃绯红", ja: "ディープクリムゾン")
        case (.violet, false):
            return L.m(language, en: "Royal iris violet", id: "Ungu violet", nl: "Koningsviolet", fr: "Violet iris royal", de: "Königliches Violett", zh: "皇家紫罗兰", ja: "ロイヤルバイオレット")
        case (.violet, true):
            return L.m(language, en: "Deep amethyst night", id: "Violet malam", nl: "Diep amethist", fr: "Améthyste nocturne", de: "Tiefes Amethystviolett", zh: "深邃紫晶", ja: "ディープバイオレット")
        case (.sage, false):
            return L.m(language, en: "Soft botanical green", id: "Hijau sage tenang", ms: "Hijau sage tenang")
        case (.sage, true):
            return L.m(language, en: "Deep forest green", id: "Hijau hutan gelap", ms: "Hijau hutan gelap")
        case (.mist, false):
            return L.m(language, en: "Clear cerulean blue", id: "Biru langit jernih", ms: "Biru langit jernih")
        case (.mist, true):
            return L.m(language, en: "Deep ocean slate", id: "Biru samudra gelap", ms: "Biru lautan gelap")
        case (.dusk, false):
            return L.m(language, en: "Soft twilight plum", id: "Ungu senja", ms: "Ungu senja")
        case (.dusk, true):
            return L.m(language, en: "Midnight plum", id: "Ungu malam", ms: "Ungu malam")
        case (.dune, false):
            return L.m(language, en: "Warm desert sand", id: "Pasir gurun hangat", ms: "Pasir gurun hangat")
        case (.dune, true):
            return L.m(language, en: "Deep desert amber", id: "Amber gurun gelap", ms: "Amber gurun gelap")
        case (.jumuah, false):
            return L.m(language, en: "Green & gold", id: "Hijau & emas", nl: "Groen & goud", fr: "Vert & or", de: "Grün & Gold", zh: "绿配金", ja: "グリーン・ゴールド")
        case (.jumuah, true):
            return L.m(language, en: "Dark green & gold", id: "Hijau gelap & emas", nl: "Donkergroen & goud", fr: "Vert foncé & or", de: "Dunkelgrün & Gold", zh: "深绿金调", ja: "深緑・ゴールド")
        case (.ramadan, false):
            return L.m(language, en: "Cream & gold", id: "Krem & emas", nl: "Crème & goud", fr: "Crème & or", de: "Creme & Gold", zh: "米白金调", ja: "クリーム・ゴールド")
        case (.ramadan, true):
            return L.m(language, en: "Navy & gold", id: "Biru tua & emas", nl: "Marine & goud", fr: "Bleu nuit & or", de: "Nachtblau & Gold", zh: "深蓝金调", ja: "ネイビー・ゴールド")
        case (.eid, false):
            return L.m(language, en: "Rose pearl & gold", id: "Mutiara & emas", nl: "Parel & goud", fr: "Perle & or", de: "Perlmutt & Gold", zh: "珍珠金调", ja: "パール・ゴールド")
        case (.eid, true):
            return L.m(language, en: "Burgundy & gold", id: "Marun & emas", nl: "Bordeaux & goud", fr: "Bordeaux & or", de: "Burgund & Gold", zh: "酒红金调", ja: "バーガンディ・ゴールド")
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
            // #1 Default Signature Theme — Balanced, Luminous Royal Cobalt (Rich Character Without Heavy Oversaturation)
            return Self.adaptive(
                lightCanvas: 0xD2E1FC, darkCanvas: 0x03091C,
                lightGlow: Color(red: 0.05, green: 0.24, blue: 0.94).opacity(0.30),
                darkGlow: Color(red: 0.16, green: 0.40, blue: 1.00).opacity(0.26),
                lightGlow2: Color(red: 0.20, green: 0.52, blue: 0.98).opacity(0.23),
                darkGlow2: Color(red: 0.10, green: 0.28, blue: 0.88).opacity(0.16),
                lightCard: 0xF8FAFF, darkCard: 0x0A142F,
                lightInset: 0xB6CDF8, darkInset: 0x13244C,
                lightInk: 0x060F26, darkInk: 0xF1F5FF,
                lightSec: 0x2B4375, darkSec: 0x99AED6,
                lightBtn: 0x0A35DC, darkBtn: 0x6693FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x040A1C),
                lightAccent: 0x0930CC, darkAccent: 0x709BFF,
                lightGold: 0xB48126, darkGold: 0xEEC87B
            )

        case .ivory:
            // Pure Apple-Keynote Architectural Monochrome Black & White (Crisp #F5F5F7 Gallery Alabaster/White & True #000000 OLED Black)
            return Self.adaptive(
                lightCanvas: 0xF5F5F7, darkCanvas: 0x000000,
                lightGlow: Color.white.opacity(0.95),
                darkGlow: Color.white.opacity(0.09),
                lightGlow2: Color.black.opacity(0.042),
                darkGlow2: Color(white: 0.78).opacity(0.042),
                lightCard: 0xFFFFFF, darkCard: 0x111114,
                lightInset: 0xE6E6EC, darkInset: 0x1E1E24,
                lightInk: 0x000000, darkInk: 0xFFFFFF,
                lightSec: 0x56565D, darkSec: 0x9E9EA6,
                lightBtn: 0x000000, darkBtn: 0xFFFFFF,
                lightBtnText: .white, darkBtnText: .black,
                lightAccent: 0x0A0A0C, darkAccent: 0xFFFFFF,
                lightGold: 0x2A2A30, darkGold: 0xDCDCE2
            )

        case .madinah:
            return Self.adaptive(
                lightCanvas: 0xE9E0C8, darkCanvas: 0x05110C,
                lightGlow: Color(red: 0.05, green: 0.55, blue: 0.38).opacity(0.22),
                darkGlow: Color(red: 0.14, green: 0.80, blue: 0.56).opacity(0.22),
                lightGlow2: Color(red: 0.85, green: 0.63, blue: 0.20).opacity(0.18),
                darkGlow2: Color(red: 0.89, green: 0.68, blue: 0.24).opacity(0.12),
                lightCard: 0xFDF9F1, darkCard: 0x0C1F17,
                lightInset: 0xD8C9AB, darkInset: 0x153024,
                lightInk: 0x18150E, darkInk: 0xF4F1E9,
                lightSec: 0x594E3B, darkSec: 0x97B1A4,
                lightBtn: 0x0C5B3F, darkBtn: 0x50E4AC,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x04130D),
                lightAccent: 0x0B6647, darkAccent: 0x50E4AC,
                lightGold: 0xB8801A, darkGold: 0xF0CC75
            )

        case .linen:
            return Self.adaptive(
                lightCanvas: 0xEAD9C5, darkCanvas: 0x100A07,
                lightGlow: Color(red: 0.79, green: 0.38, blue: 0.16).opacity(0.22),
                darkGlow: Color(red: 0.91, green: 0.50, blue: 0.26).opacity(0.21),
                lightGlow2: Color(red: 0.83, green: 0.60, blue: 0.30).opacity(0.17),
                darkGlow2: Color(red: 0.76, green: 0.49, blue: 0.26).opacity(0.12),
                lightCard: 0xFCF7F0, darkCard: 0x1C130F,
                lightInset: 0xD9C3AC, darkInset: 0x2B1E18,
                lightInk: 0x221811, darkInk: 0xF6EFE8,
                lightSec: 0x614C3E, darkSec: 0xB3A090,
                lightBtn: 0x803815, darkBtn: 0xF5A16E,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x170C06),
                lightAccent: 0x903E17, darkAccent: 0xF5A16E,
                lightGold: 0xAD741E, darkGold: 0xEAC173
            )

        case .ink:
            return Self.adaptive(
                lightCanvas: 0xF1F0EA, darkCanvas: 0x050506,
                lightGlow: Color.black.opacity(0.052),
                darkGlow: Color.white.opacity(0.052),
                lightGlow2: Color(red: 0.72, green: 0.57, blue: 0.26).opacity(0.075),
                darkGlow2: Color.white.opacity(0.030),
                lightCard: 0xFDFCF9, darkCard: 0x101013,
                lightInset: 0xE2E1DA, darkInset: 0x1C1C21,
                lightInk: 0x111113, darkInk: 0xF6F6F4,
                lightSec: 0x5D5D58, darkSec: 0x99999F,
                lightBtn: 0x151517, darkBtn: 0xF4F4F2,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x09090B),
                lightAccent: 0x1D1D21, darkAccent: 0xF2F2F0,
                lightGold: 0xAD8530, darkGold: 0xE1C178
            )

        case .orange:
            // Dominant Multi-Layered Vermilion-Persimmon (#DC4726 Signature — Organically Shaded & Dominant Without Glare)
            return Self.adaptive(
                lightCanvas: 0xF3A68C, darkCanvas: 0x160603,
                lightGlow: Color(red: 0.863, green: 0.278, blue: 0.149).opacity(0.48),
                darkGlow: Color(red: 0.863, green: 0.278, blue: 0.149).opacity(0.38),
                lightGlow2: Color(red: 0.94, green: 0.44, blue: 0.18).opacity(0.34),
                darkGlow2: Color(red: 0.95, green: 0.42, blue: 0.14).opacity(0.24),
                lightCard: 0xFFF6F1, darkCard: 0x250C07,
                lightInset: 0xF1BDAB, darkInset: 0x38130B,
                lightInk: 0x130502, darkInk: 0xFFF3EE,
                lightSec: 0x5E2011, darkSec: 0xD2A292,
                lightBtn: 0xCC3515, darkBtn: 0xFF5D34,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1A0501),
                lightAccent: 0xC43112, darkAccent: 0xFF6640,
                lightGold: 0xB25D10, darkGold: 0xF4B65A
            )

        case .fuchsia:
            return Self.adaptive(
                lightCanvas: 0xF6CCE5, darkCanvas: 0x12040E,
                lightGlow: Color(red: 0.957, green: 0.000, blue: 0.631).opacity(0.31),
                darkGlow: Color(red: 0.957, green: 0.050, blue: 0.650).opacity(0.26),
                lightGlow2: Color(red: 0.92, green: 0.28, blue: 0.63).opacity(0.24),
                darkGlow2: Color(red: 0.75, green: 0.13, blue: 0.63).opacity(0.16),
                lightCard: 0xFFF7FC, darkCard: 0x200A19,
                lightInset: 0xEAB2D4, darkInset: 0x311026,
                lightInk: 0x1F0415, darkInk: 0xFBF2F8,
                lightSec: 0x622349, darkSec: 0xC49DB5,
                lightBtn: 0xDB0090, darkBtn: 0xFF4AC0,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1A0411),
                lightAccent: 0xCE0087, darkAccent: 0xFF57C4,
                lightGold: 0xBB7D22, darkGold: 0xF0C77A
            )

        case .crimson:
            return Self.adaptive(
                lightCanvas: 0xF6CED8, darkCanvas: 0x130408,
                lightGlow: Color(red: 0.84, green: 0.03, blue: 0.21).opacity(0.30),
                darkGlow: Color(red: 0.94, green: 0.12, blue: 0.31).opacity(0.25),
                lightGlow2: Color(red: 0.90, green: 0.32, blue: 0.32).opacity(0.23),
                darkGlow2: Color(red: 0.77, green: 0.13, blue: 0.27).opacity(0.15),
                lightCard: 0xFFF8FA, darkCard: 0x220A0F,
                lightInset: 0xEBB4C1, darkInset: 0x331018,
                lightInk: 0x21050C, darkInk: 0xFBF2F4,
                lightSec: 0x642433, darkSec: 0xC6A0A8,
                lightBtn: 0xBB052D, darkBtn: 0xFF5375,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1C040A),
                lightAccent: 0xB0032A, darkAccent: 0xFF6080,
                lightGold: 0xBB7F20, darkGold: 0xF0C87A
            )

        case .violet:
            return Self.adaptive(
                lightCanvas: 0xDDD1FA, darkCanvas: 0x0B041B,
                lightGlow: Color(red: 0.42, green: 0.08, blue: 0.93).opacity(0.31),
                darkGlow: Color(red: 0.55, green: 0.22, blue: 1.00).opacity(0.26),
                lightGlow2: Color(red: 0.75, green: 0.24, blue: 0.88).opacity(0.23),
                darkGlow2: Color(red: 0.44, green: 0.13, blue: 0.85).opacity(0.16),
                lightCard: 0xFAF8FF, darkCard: 0x170C2E,
                lightInset: 0xC5B3F4, darkInset: 0x251345,
                lightInk: 0x130629, darkInk: 0xF5F2FD,
                lightSec: 0x432B6F, darkSec: 0xB1A0D2,
                lightBtn: 0x5E10D9, darkBtn: 0xB17AFF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0E0520),
                lightAccent: 0x560DCC, darkAccent: 0xBA87FF,
                lightGold: 0xB68027, darkGold: 0xEEC87D
            )

        case .sage:
            return Self.adaptive(
                lightCanvas: 0xD5EADD, darkCanvas: 0x05110B,
                lightGlow: Color(red: 0.10, green: 0.57, blue: 0.35).opacity(0.25),
                darkGlow: Color(red: 0.24, green: 0.81, blue: 0.51).opacity(0.22),
                lightGlow2: Color(red: 0.50, green: 0.74, blue: 0.36).opacity(0.18),
                darkGlow2: Color(red: 0.16, green: 0.55, blue: 0.41).opacity(0.12),
                lightCard: 0xF7FCF9, darkCard: 0x0D1E17,
                lightInset: 0xBCDAC6, darkInset: 0x163024,
                lightInk: 0x0D1D14, darkInk: 0xEEF6F1,
                lightSec: 0x3C5947, darkSec: 0x95B4A2,
                lightBtn: 0x155636, darkBtn: 0x6ADC9D,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x05130C),
                lightAccent: 0x18623D, darkAccent: 0x6ADC9D,
                lightGold: 0xA57E27, darkGold: 0xE7C779
            )

        case .mist:
            return Self.adaptive(
                lightCanvas: 0xD3E5F8, darkCanvas: 0x050E1B,
                lightGlow: Color(red: 0.08, green: 0.48, blue: 0.94).opacity(0.26),
                darkGlow: Color(red: 0.22, green: 0.63, blue: 1.00).opacity(0.22),
                lightGlow2: Color(red: 0.29, green: 0.72, blue: 0.96).opacity(0.20),
                darkGlow2: Color(red: 0.14, green: 0.43, blue: 0.87).opacity(0.13),
                lightCard: 0xF7FBFF, darkCard: 0x0C1B2F,
                lightInset: 0xBBD3F2, darkInset: 0x152B49,
                lightInk: 0x0A1629, darkInk: 0xEEF4FC,
                lightSec: 0x3E5573, darkSec: 0x95AECB,
                lightBtn: 0x0E4DA6, darkBtn: 0x6BAFFF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x051020),
                lightAccent: 0x1057BA, darkAccent: 0x6BAFFF,
                lightGold: 0xAE852F, darkGold: 0xE9C77D
            )

        case .dusk:
            return Self.adaptive(
                lightCanvas: 0xDFD7F6, darkCanvas: 0x0B0718,
                lightGlow: Color(red: 0.42, green: 0.26, blue: 0.88).opacity(0.25),
                darkGlow: Color(red: 0.56, green: 0.40, blue: 0.98).opacity(0.22),
                lightGlow2: Color(red: 0.87, green: 0.39, blue: 0.62).opacity(0.19),
                darkGlow2: Color(red: 0.77, green: 0.32, blue: 0.57).opacity(0.12),
                lightCard: 0xFAF9FF, darkCard: 0x16102A,
                lightInset: 0xCAC0EE, darkInset: 0x241B40,
                lightInk: 0x160F27, darkInk: 0xF3F0FB,
                lightSec: 0x4E436A, darkSec: 0xA89FC4,
                lightBtn: 0x462E99, darkBtn: 0xAF97FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0C091C),
                lightAccent: 0x5035A8, darkAccent: 0xAF97FF,
                lightGold: 0xB27C32, darkGold: 0xEBC57D
            )

        case .dune:
            return Self.adaptive(
                lightCanvas: 0xEEDDC0, darkCanvas: 0x110A05,
                lightGlow: Color(red: 0.90, green: 0.52, blue: 0.12).opacity(0.26),
                darkGlow: Color(red: 0.96, green: 0.60, blue: 0.20).opacity(0.22),
                lightGlow2: Color(red: 0.93, green: 0.70, blue: 0.29).opacity(0.20),
                darkGlow2: Color(red: 0.79, green: 0.45, blue: 0.15).opacity(0.12),
                lightCard: 0xFFFCF6, darkCard: 0x1F140A,
                lightInset: 0xE0C59A, darkInset: 0x301F10,
                lightInk: 0x21170D, darkInk: 0xF6F0E6,
                lightSec: 0x5E4C37, darkSec: 0xB9A78F,
                lightBtn: 0x914A0C, darkBtn: 0xF6AC55,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x170E05),
                lightAccent: 0xA2530E, darkAccent: 0xF6AC55,
                lightGold: 0xBA7E16, darkGold: 0xEFC86F
            )

        case .jumuah:
            return Self.adaptive(
                lightCanvas: 0xD7ECE0, darkCanvas: 0x04120C,
                lightGlow: Color(red: 0.06, green: 0.56, blue: 0.37).opacity(0.27),
                darkGlow: Color(red: 0.14, green: 0.76, blue: 0.51).opacity(0.23),
                lightGlow2: Color(red: 0.88, green: 0.67, blue: 0.18).opacity(0.23),
                darkGlow2: Color(red: 0.94, green: 0.74, blue: 0.26).opacity(0.15),
                lightCard: 0xF9FDFA, darkCard: 0x0B2017,
                lightInset: 0xBEDECA, darkInset: 0x133225,
                lightInk: 0x0D1D16, darkInk: 0xF0F7F3,
                lightSec: 0x3E594C, darkSec: 0x99B9AA,
                lightBtn: 0x0E583D, darkBtn: 0x54DDA6,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x04130D),
                lightAccent: 0x0F6244, darkAccent: 0x54DDA6,
                lightGold: 0xBA8418, darkGold: 0xF5CF73
            )

        case .ramadan:
            return Self.adaptive(
                lightCanvas: 0xF1E2C2, darkCanvas: 0x040B1C,
                lightGlow: Color(red: 0.90, green: 0.63, blue: 0.12).opacity(0.29),
                darkGlow: Color(red: 0.98, green: 0.75, blue: 0.26).opacity(0.23),
                lightGlow2: Color(red: 0.12, green: 0.30, blue: 0.69).opacity(0.20),
                darkGlow2: Color(red: 0.16, green: 0.40, blue: 0.90).opacity(0.20),
                lightCard: 0xFFFDF7, darkCard: 0x0C1731,
                lightInset: 0xE2CBA2, darkInset: 0x15274D,
                lightInk: 0x141826, darkInk: 0xF8F3E8,
                lightSec: 0x594E3A, darkSec: 0xA2B0CB,
                lightBtn: 0x132648, darkBtn: 0xF7C65E,
                lightBtnText: Self.hexColor(0xFDF6E4), darkBtnText: Self.hexColor(0x080F1E),
                lightAccent: 0x9A6309, darkAccent: 0xF7C65E,
                lightGold: 0xC68815, darkGold: 0xF9D175
            )

        case .eid:
            return Self.adaptive(
                lightCanvas: 0xF5DCD6, darkCanvas: 0x130408,
                lightGlow: Color(red: 0.72, green: 0.14, blue: 0.31).opacity(0.24),
                darkGlow: Color(red: 0.96, green: 0.76, blue: 0.43).opacity(0.23),
                lightGlow2: Color(red: 0.88, green: 0.64, blue: 0.18).opacity(0.22),
                darkGlow2: Color(red: 0.78, green: 0.17, blue: 0.36).opacity(0.18),
                lightCard: 0xFFFAF9, darkCard: 0x220A12,
                lightInset: 0xEBC4BC, darkInset: 0x35101C,
                lightInk: 0x220B12, darkInk: 0xFCF2F0,
                lightSec: 0x5E3A43, darkSec: 0xC6A7B0,
                lightBtn: 0x761735, darkBtn: 0xF7BF77,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x18060C),
                lightAccent: 0x831A3B, darkAccent: 0xF7BF77,
                lightGold: 0xBF8016, darkGold: 0xFAD57B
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
