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
    case ivory
    case madinah
    case linen
    case ink
    case orange
    case fuchsia
    case crimson
    case violet
    case cobalt
    case mist
    case sage
    case dusk
    case dune
    case jumuah
    case ramadan
    case eid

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

        case (.cobalt, .indonesian), (.cobalt, .malay): return "Kobalt"
        case (.cobalt, _): return "Cobalt"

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
            case (.ivory, false):   return (0xFFFFFF, 0xD6D6DC)
            case (.ivory, true):    return (0x323238, 0x08080A)
            case (.madinah, false): return (0x1B7D59, 0x0E5C3F)
            case (.madinah, true):  return (0x54DBA8, 0x2EA377)
            case (.linen, false):   return (0xBA5E32, 0x94431E)
            case (.linen, true):    return (0xF29E68, 0xCC7440)
            case (.ink, false):     return (0x2D2E33, 0x17181B)
            case (.ink, true):      return (0x9497A1, 0x676A73)
            case (.orange, false):  return (0xEE542B, 0xC63514)
            case (.orange, true):   return (0xFF6E45, 0xDC4726)
            case (.fuchsia, false): return (0xF400A1, 0xB80078)
            case (.fuchsia, true):  return (0xFF47BE, 0xE80098)
            case (.crimson, false): return (0xCC0632, 0x990324)
            case (.crimson, true):  return (0xFF4D6E, 0xCC0632)
            case (.cobalt, false):  return (0x0D3CE8, 0x0625B0)
            case (.cobalt, true):   return (0x5E8CFF, 0x1444EB)
            case (.violet, false):  return (0x6B14E6, 0x4C0BB0)
            case (.violet, true):   return (0xB273FF, 0x6F1CE8)
            case (.sage, false):    return (0x4D8F67, 0x316E49)
            case (.sage, true):     return (0x70D49D, 0x42A36F)
            case (.mist, false):    return (0x2870C7, 0x1452A1)
            case (.mist, true):     return (0x69ADFF, 0x3A7ED6)
            case (.dusk, false):    return (0x6A50BF, 0x4C349E)
            case (.dusk, true):     return (0xAC94FF, 0x7D63D9)
            case (.dune, false):    return (0xC97724, 0xA3580E)
            case (.dune, true):     return (0xF5AB53, 0xCC7F29)
            case (.jumuah, false):  return (0x0F6647, 0xC48E1E)
            case (.jumuah, true):   return (0x34BA88, 0xF0CA6A)
            case (.ramadan, false): return (0x203A6E, 0xC98F1E)
            case (.ramadan, true):  return (0x3659A6, 0xF5C35B)
            case (.eid, false):     return (0x871D3E, 0xD4962A)
            case (.eid, true):      return (0xCC4368, 0xF7D072)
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
        case (.ivory, false):
            return L.m(language, en: "Pure white & black", id: "Putih & hitam bersih", ms: "Putih & hitam bersih")
        case (.ivory, true):
            return L.m(language, en: "Pure black & white", id: "Hitam & putih bersih", ms: "Hitam & putih bersih")
        case (.madinah, false):
            return L.m(language, en: "Warm cream & green", id: "Krem & hijau", nl: "Crème & groen", fr: "Crème & vert", de: "Creme & Grün", zh: "米白与绿", ja: "クリーム・グリーン")
        case (.madinah, true):
            return L.m(language, en: "Dark green", id: "Hijau gelap", nl: "Donkergroen", fr: "Vert foncé", de: "Dunkelgrün", zh: "深绿", ja: "ダークグリーン")
        case (.linen, false):
            return L.m(language, en: "Light beige & brown", id: "Krem hangat & cokelat", nl: "Lichtbeige & bruin", fr: "Beige clair & brun", de: "Hellbeige & Braun", zh: "浅米棕调", ja: "ベージュ・ブラウン")
        case (.linen, true):
            return L.m(language, en: "Dark brown", id: "Cokelat gelap", nl: "Donkerbruin", fr: "Brun foncé", de: "Dunkelbraun", zh: "深棕", ja: "ダークブラウン")
        case (.ink, false):
            return L.m(language, en: "Warm charcoal & paper", id: "Arang & kertas hangat", ms: "Arang & kertas hangat")
        case (.ink, true):
            return L.m(language, en: "Charcoal & warm gray", id: "Hitam arang & abu-abu", ms: "Hitam arang & kelabu")
        case (.orange, false):
            return L.m(language, en: "Bold vermilion orange", id: "Oranye vermilion pekat", ms: "Oren vermilion pekat")
        case (.orange, true):
            return L.m(language, en: "Deep ember orange", id: "Oranye bara malam", ms: "Oren bara malam")
        case (.fuchsia, false):
            return L.m(language, en: "Bold jewel fuchsia", id: "Pink fuchsia pekat", nl: "Diep fuchsiaroze", fr: "Rose fuchsia intense", de: "Sattes Fuchsiapink", zh: "浓郁品红", ja: "ジュエルフクシア")
        case (.fuchsia, true):
            return L.m(language, en: "Nocturnal fuchsia", id: "Fuchsia malam pekat", nl: "Nachtelijk fuchsia", fr: "Fuchsia nocturne", de: "Tiefes Nachtfuchsia", zh: "深邃品红", ja: "ディープフクシア")
        case (.crimson, false):
            return L.m(language, en: "Ruby garnet red", id: "Merah delima pekat", nl: "Robijnrood", fr: "Rouge grenat intense", de: "Sattes Rubinrot", zh: "浓郁石榴红", ja: "ルビークリムゾン")
        case (.crimson, true):
            return L.m(language, en: "Deep velvet ruby", id: "Merah delima gelap", nl: "Diep robijnrood", fr: "Grenat nocturne", de: "Tiefes Samtrubin", zh: "深邃绯红", ja: "ディープクリムゾン")
        case (.cobalt, false):
            return L.m(language, en: "Royal cobalt blue", id: "Biru kobalt pekat", nl: "Koningskobalt", fr: "Bleu cobalt royal", de: "Königliches Kobaltblau", zh: "皇家钴蓝", ja: "ロイヤルコバルト")
        case (.cobalt, true):
            return L.m(language, en: "Midnight ultramarine", id: "Biru kobalt malam", nl: "Diep ultramarijn", fr: "Outremer nocturne", de: "Tiefes Ultramarin", zh: "深邃群青", ja: "ディープコバルト")
        case (.violet, false):
            return L.m(language, en: "Royal iris violet", id: "Ungu violet pekat", nl: "Koningsviolet", fr: "Violet iris royal", de: "Königliches Violett", zh: "皇家紫罗兰", ja: "ロイヤルバイオレット")
        case (.violet, true):
            return L.m(language, en: "Deep amethyst night", id: "Violet malam pekat", nl: "Diep amethist", fr: "Améthyste nocturne", de: "Tiefes Amethystviolett", zh: "深邃紫晶", ja: "ディープバイオレット")
        case (.sage, false):
            return L.m(language, en: "Rich botanical green", id: "Hijau sage pekat", ms: "Hijau sage pekat")
        case (.sage, true):
            return L.m(language, en: "Deep forest green", id: "Hijau hutan gelap", ms: "Hijau hutan gelap")
        case (.mist, false):
            return L.m(language, en: "Cerulean sky blue", id: "Biru langit cerah", ms: "Biru langit cerah")
        case (.mist, true):
            return L.m(language, en: "Deep slate blue", id: "Biru batu gelap", ms: "Biru batu gelap")
        case (.dusk, false):
            return L.m(language, en: "Twilight lavender", id: "Ungu senja pekat", ms: "Ungu senja pekat")
        case (.dusk, true):
            return L.m(language, en: "Midnight plum", id: "Ungu malam gelap", ms: "Ungu malam gelap")
        case (.dune, false):
            return L.m(language, en: "Golden Sahara amber", id: "Krem pasir & amber", ms: "Krim pasir & amber")
        case (.dune, true):
            return L.m(language, en: "Dark desert amber", id: "Gelap pasir & amber", ms: "Gelap pasir & amber")
        case (.jumuah, false):
            return L.m(language, en: "Green & gold", id: "Hijau & emas", nl: "Groen & goud", fr: "Vert & or", de: "Grün & Gold", zh: "绿配金", ja: "グリーン・ゴールド")
        case (.jumuah, true):
            return L.m(language, en: "Dark green & gold", id: "Hijau gelap & emas", nl: "Donkergroen & goud", fr: "Vert foncé & or", de: "Dunkelgrün & Gold", zh: "深绿金调", ja: "深緑・ゴールド")
        case (.ramadan, false):
            return L.m(language, en: "Cream & gold", id: "Krem & emas", nl: "Crème & goud", fr: "Crème & or", de: "Creme & Gold", zh: "米白金调", ja: "クリーム・ゴールド")
        case (.ramadan, true):
            return L.m(language, en: "Navy & gold", id: "Biru tua & emas", nl: "Marine & goud", fr: "Bleu nuit & or", de: "Nachtblau & Gold", zh: "深蓝金调", ja: "ネイビー・ゴールド")
        case (.eid, false):
            return L.m(language, en: "Pearl & gold", id: "Mutiara & emas", nl: "Parel & goud", fr: "Perle & or", de: "Perlmutt & Gold", zh: "珍珠金调", ja: "パール・ゴールド")
        case (.eid, true):
            return L.m(language, en: "Burgundy & gold", id: "Marun & emas", nl: "Bordeaux & goud", fr: "Bordeaux & or", de: "Burgund & Gold", zh: "酒红金调", ja: "バーガンディ・ゴールド")
        }
    }

    static let essentialThemes: [QuranAppTheme] = [.ivory, .madinah, .linen, .ink]
    static let atmosphericThemes: [QuranAppTheme] = [
        .orange, .fuchsia, .crimson, .violet, .cobalt,
        .mist, .sage, .dusk, .dune
    ]
    static let specialOccasionThemes: [QuranAppTheme] = [.jumuah, .ramadan, .eid]
    static let startPageQuickThemes: [QuranAppTheme] = [.ivory, .orange, .madinah, .fuchsia, .cobalt, .jumuah, .ramadan]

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
            // Pure Apple-Keynote Studio Monochrome Black & White (Zero yellow beige, zero navy/baby-blue tint)
            return Self.adaptive(
                lightCanvas: 0xF5F5F7, darkCanvas: 0x030304,
                lightGlow: Color.white.opacity(0.92),
                darkGlow: Color.white.opacity(0.08),
                lightGlow2: Color(white: 0.10).opacity(0.045),
                darkGlow2: Color(white: 0.78).opacity(0.038),
                lightCard: 0xFFFFFF, darkCard: 0x111114,
                lightInset: 0xE7E7EC, darkInset: 0x1C1C21,
                lightInk: 0x09090B, darkInk: 0xFAFAFC,
                lightSec: 0x5C5C63, darkSec: 0x9898A0,
                lightBtn: 0x0C0C0E, darkBtn: 0xF5F5F7,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x070709),
                lightAccent: 0x0F0F12, darkAccent: 0xF5F5F7,
                lightGold: 0x4A4A52, darkGold: 0xC8C8D0
            )

        case .madinah:
            return Self.adaptive(
                lightCanvas: 0xEFE6D0, darkCanvas: 0x050E0A,
                lightGlow: Color(red: 0.06, green: 0.56, blue: 0.39).opacity(0.18),
                darkGlow: Color(red: 0.16, green: 0.80, blue: 0.56).opacity(0.18),
                lightGlow2: Color(red: 0.86, green: 0.65, blue: 0.22).opacity(0.15),
                darkGlow2: Color(red: 0.88, green: 0.68, blue: 0.26).opacity(0.09),
                lightCard: 0xFDF9F0, darkCard: 0x0C1A14,
                lightInset: 0xDFD2B5, darkInset: 0x152B22,
                lightInk: 0x1A1710, darkInk: 0xF4F1E8,
                lightSec: 0x5E5240, darkSec: 0x94ADA1,
                lightBtn: 0x0E5E42, darkBtn: 0x54E3AE,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x05140E),
                lightAccent: 0x0D6B4B, darkAccent: 0x54E3AE,
                lightGold: 0xBC841E, darkGold: 0xEECB76
            )

        case .linen:
            return Self.adaptive(
                lightCanvas: 0xEFE2D2, darkCanvas: 0x0D0907,
                lightGlow: Color(red: 0.80, green: 0.40, blue: 0.18).opacity(0.18),
                darkGlow: Color(red: 0.90, green: 0.52, blue: 0.28).opacity(0.17),
                lightGlow2: Color(red: 0.84, green: 0.62, blue: 0.34).opacity(0.14),
                darkGlow2: Color(red: 0.74, green: 0.50, blue: 0.28).opacity(0.09),
                lightCard: 0xFCF7F0, darkCard: 0x18120F,
                lightInset: 0xDECBB6, darkInset: 0x261C17,
                lightInk: 0x241A13, darkInk: 0xF6EFE8,
                lightSec: 0x665143, darkSec: 0xB09E8E,
                lightBtn: 0x853C18, darkBtn: 0xF4A472,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x180D07),
                lightAccent: 0x96431B, darkAccent: 0xF4A472,
                lightGold: 0xB07822, darkGold: 0xE8C074
            )

        case .ink:
            return Self.adaptive(
                lightCanvas: 0xF4F3EF, darkCanvas: 0x050506,
                lightGlow: Color.black.opacity(0.045),
                darkGlow: Color.white.opacity(0.048),
                lightGlow2: Color(red: 0.72, green: 0.58, blue: 0.28).opacity(0.065),
                darkGlow2: Color.white.opacity(0.028),
                lightCard: 0xFFFFFF, darkCard: 0x101013,
                lightInset: 0xE5E4DF, darkInset: 0x1B1B20,
                lightInk: 0x121214, darkInk: 0xF6F6F4,
                lightSec: 0x60605C, darkSec: 0x98989E,
                lightBtn: 0x151517, darkBtn: 0xF4F4F2,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x09090B),
                lightAccent: 0x1E1E22, darkAccent: 0xF2F2F0,
                lightGold: 0xB08834, darkGold: 0xE0C078
            )

        case .orange:
            // Dominant Multi-Layered Vermilion-Persimmon (#DC4726 Signature — Richly Saturated Yet Organically Shaded, Never Flat!)
            return Self.adaptive(
                lightCanvas: 0xF5B59E, darkCanvas: 0x140603,
                lightGlow: Color(red: 0.863, green: 0.278, blue: 0.149).opacity(0.46),
                darkGlow: Color(red: 0.863, green: 0.278, blue: 0.149).opacity(0.36),
                lightGlow2: Color(red: 0.95, green: 0.46, blue: 0.18).opacity(0.38),
                darkGlow2: Color(red: 0.94, green: 0.42, blue: 0.14).opacity(0.24),
                lightCard: 0xFFF6F2, darkCard: 0x220C07,
                lightInset: 0xF4C8B6, darkInset: 0x33130B,
                lightInk: 0x140602, darkInk: 0xFFF3EE,
                lightSec: 0x662414, darkSec: 0xCFA090,
                lightBtn: 0xD43B1A, darkBtn: 0xFF5E36,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1A0501),
                lightAccent: 0xCC3716, darkAccent: 0xFF6842,
                lightGold: 0xB86214, darkGold: 0xF2B45A
            )

        case .fuchsia:
            return Self.adaptive(
                lightCanvas: 0xF7D9EC, darkCanvas: 0x0E040B,
                lightGlow: Color(red: 0.957, green: 0.000, blue: 0.631).opacity(0.27),
                darkGlow: Color(red: 0.957, green: 0.060, blue: 0.650).opacity(0.21),
                lightGlow2: Color(red: 0.96, green: 0.36, blue: 0.66).opacity(0.22),
                darkGlow2: Color(red: 0.74, green: 0.14, blue: 0.62).opacity(0.12),
                lightCard: 0xFFF8FC, darkCard: 0x1A0A15,
                lightInset: 0xEBBDD9, darkInset: 0x291022,
                lightInk: 0x200516, darkInk: 0xFAF3F7,
                lightSec: 0x692A50, darkSec: 0xC09AB1,
                lightBtn: 0xE00094, darkBtn: 0xFF4EC1,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1A0411),
                lightAccent: 0xD4008C, darkAccent: 0xFF5CC6,
                lightGold: 0xBF8126, darkGold: 0xEEC67A
            )

        case .crimson:
            return Self.adaptive(
                lightCanvas: 0xF8DAE2, darkCanvas: 0x0F0407,
                lightGlow: Color(red: 0.84, green: 0.03, blue: 0.21).opacity(0.26),
                darkGlow: Color(red: 0.94, green: 0.14, blue: 0.32).opacity(0.20),
                lightGlow2: Color(red: 0.94, green: 0.40, blue: 0.34).opacity(0.20),
                darkGlow2: Color(red: 0.76, green: 0.14, blue: 0.28).opacity(0.12),
                lightCard: 0xFFF9FA, darkCard: 0x1C0A0E,
                lightInset: 0xECBECB, darkInset: 0x2B1017,
                lightInk: 0x22060D, darkInk: 0xFAF2F4,
                lightSec: 0x6B2C3A, darkSec: 0xC29EA6,
                lightBtn: 0xBF0630, darkBtn: 0xFF5779,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1C040A),
                lightAccent: 0xB5042C, darkAccent: 0xFF6483,
                lightGold: 0xBF8324, darkGold: 0xEEC77A
            )

        case .cobalt:
            return Self.adaptive(
                lightCanvas: 0xDCE7FC, darkCanvas: 0x030818,
                lightGlow: Color(red: 0.05, green: 0.24, blue: 0.94).opacity(0.27),
                darkGlow: Color(red: 0.20, green: 0.44, blue: 1.00).opacity(0.22),
                lightGlow2: Color(red: 0.22, green: 0.54, blue: 0.98).opacity(0.21),
                darkGlow2: Color(red: 0.12, green: 0.30, blue: 0.88).opacity(0.13),
                lightCard: 0xF9FBFF, darkCard: 0x0A132B,
                lightInset: 0xBFD3F8, darkInset: 0x122145,
                lightInk: 0x061028, darkInk: 0xF0F4FC,
                lightSec: 0x2F477A, darkSec: 0x96AAD1,
                lightBtn: 0x0C38E0, darkBtn: 0x6996FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x040B1E),
                lightAccent: 0x0A34D4, darkAccent: 0x739EFF,
                lightGold: 0xB8852A, darkGold: 0xECC77C
            )

        case .violet:
            return Self.adaptive(
                lightCanvas: 0xE5DCFA, darkCanvas: 0x090416,
                lightGlow: Color(red: 0.42, green: 0.09, blue: 0.92).opacity(0.27),
                darkGlow: Color(red: 0.56, green: 0.24, blue: 1.00).opacity(0.21),
                lightGlow2: Color(red: 0.78, green: 0.28, blue: 0.88).opacity(0.20),
                darkGlow2: Color(red: 0.44, green: 0.14, blue: 0.84).opacity(0.12),
                lightCard: 0xFBFAFF, darkCard: 0x140B27,
                lightInset: 0xCEBEF3, darkInset: 0x21133C,
                lightInk: 0x15082B, darkInk: 0xF5F2FC,
                lightSec: 0x4A3275, darkSec: 0xAD9DCD,
                lightBtn: 0x6212DC, darkBtn: 0xB47EFF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0F0520),
                lightAccent: 0x5B0FD1, darkAccent: 0xBD8BFF,
                lightGold: 0xBA842C, darkGold: 0xEEC77E
            )

        case .sage:
            return Self.adaptive(
                lightCanvas: 0xDFEFE4, darkCanvas: 0x050D09,
                lightGlow: Color(red: 0.12, green: 0.58, blue: 0.36).opacity(0.21),
                darkGlow: Color(red: 0.26, green: 0.80, blue: 0.52).opacity(0.17),
                lightGlow2: Color(red: 0.54, green: 0.76, blue: 0.38).opacity(0.15),
                darkGlow2: Color(red: 0.18, green: 0.54, blue: 0.42).opacity(0.09),
                lightCard: 0xF8FCFA, darkCard: 0x0D1A14,
                lightInset: 0xC7DFCF, darkInset: 0x152A21,
                lightInk: 0x0F1F16, darkInk: 0xEEF6F1,
                lightSec: 0x435F4E, darkSec: 0x93B09F,
                lightBtn: 0x185A3A, darkBtn: 0x70DBA0,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x06140C),
                lightAccent: 0x1B6641, darkAccent: 0x70DBA0,
                lightGold: 0xA8822C, darkGold: 0xE6C67A
            )

        case .mist:
            return Self.adaptive(
                lightCanvas: 0xDEEBF9, darkCanvas: 0x050B16,
                lightGlow: Color(red: 0.10, green: 0.50, blue: 0.94).opacity(0.22),
                darkGlow: Color(red: 0.24, green: 0.64, blue: 1.00).opacity(0.18),
                lightGlow2: Color(red: 0.32, green: 0.74, blue: 0.96).opacity(0.17),
                darkGlow2: Color(red: 0.16, green: 0.44, blue: 0.86).opacity(0.10),
                lightCard: 0xFAFCFF, darkCard: 0x0C1728,
                lightInset: 0xC7DAF2, darkInset: 0x152640,
                lightInk: 0x0C182B, darkInk: 0xEEF4FC,
                lightSec: 0x465C78, darkSec: 0x92AAC7,
                lightBtn: 0x1052AD, darkBtn: 0x70B2FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x051020),
                lightAccent: 0x125CC2, darkAccent: 0x70B2FF,
                lightGold: 0xB28934, darkGold: 0xE8C67E
            )

        case .dusk:
            return Self.adaptive(
                lightCanvas: 0xE7E0F8, darkCanvas: 0x090614,
                lightGlow: Color(red: 0.44, green: 0.28, blue: 0.88).opacity(0.21),
                darkGlow: Color(red: 0.58, green: 0.42, blue: 0.98).opacity(0.18),
                lightGlow2: Color(red: 0.88, green: 0.42, blue: 0.64).opacity(0.16),
                darkGlow2: Color(red: 0.76, green: 0.34, blue: 0.58).opacity(0.09),
                lightCard: 0xFBFAFF, darkCard: 0x140F24,
                lightInset: 0xD2C8EE, darkInset: 0x201938,
                lightInk: 0x181129, darkInk: 0xF3F0FA,
                lightSec: 0x554B70, darkSec: 0xA49BBF,
                lightBtn: 0x4B339E, darkBtn: 0xB29CFF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0D0A1C),
                lightAccent: 0x553BAD, darkAccent: 0xB29CFF,
                lightGold: 0xB68138, darkGold: 0xEAC47E
            )

        case .dune:
            return Self.adaptive(
                lightCanvas: 0xF2E4CC, darkCanvas: 0x0E0905,
                lightGlow: Color(red: 0.90, green: 0.54, blue: 0.14).opacity(0.21),
                darkGlow: Color(red: 0.96, green: 0.62, blue: 0.22).opacity(0.18),
                lightGlow2: Color(red: 0.94, green: 0.72, blue: 0.32).opacity(0.17),
                darkGlow2: Color(red: 0.78, green: 0.46, blue: 0.16).opacity(0.09),
                lightCard: 0xFFFDF8, darkCard: 0x1A120A,
                lightInset: 0xE2CCA8, darkInset: 0x291D11,
                lightInk: 0x22190F, darkInk: 0xF6F0E6,
                lightSec: 0x63523E, darkSec: 0xB5A38C,
                lightBtn: 0x964F10, darkBtn: 0xF5AE5B,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x180F05),
                lightAccent: 0xA85812, darkAccent: 0xF5AE5B,
                lightGold: 0xBD821A, darkGold: 0xEEC770
            )

        case .jumuah:
            return Self.adaptive(
                lightCanvas: 0xE1F1E7, darkCanvas: 0x040E0A,
                lightGlow: Color(red: 0.08, green: 0.56, blue: 0.38).opacity(0.23),
                darkGlow: Color(red: 0.16, green: 0.74, blue: 0.51).opacity(0.19),
                lightGlow2: Color(red: 0.88, green: 0.68, blue: 0.20).opacity(0.20),
                darkGlow2: Color(red: 0.94, green: 0.74, blue: 0.28).opacity(0.12),
                lightCard: 0xFCFDFB, darkCard: 0x0A1B15,
                lightInset: 0xC9E3D3, darkInset: 0x122C23,
                lightInk: 0x0F1F18, darkInk: 0xF0F7F3,
                lightSec: 0x455E52, darkSec: 0x96B5A6,
                lightBtn: 0x105C40, darkBtn: 0x58DBA7,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x05140E),
                lightAccent: 0x116647, darkAccent: 0x58DBA7,
                lightGold: 0xBD881C, darkGold: 0xF4CE74
            )

        case .ramadan:
            return Self.adaptive(
                lightCanvas: 0xF4E8CE, darkCanvas: 0x040917,
                lightGlow: Color(red: 0.90, green: 0.64, blue: 0.14).opacity(0.26),
                darkGlow: Color(red: 0.98, green: 0.76, blue: 0.28).opacity(0.20),
                lightGlow2: Color(red: 0.13, green: 0.31, blue: 0.68).opacity(0.17),
                darkGlow2: Color(red: 0.18, green: 0.42, blue: 0.88).opacity(0.17),
                lightCard: 0xFFFDF8, darkCard: 0x0B142A,
                lightInset: 0xE4D2AE, darkInset: 0x142344,
                lightInk: 0x151A28, darkInk: 0xF8F3E8,
                lightSec: 0x5E5340, darkSec: 0x9FADC7,
                lightBtn: 0x14274A, darkBtn: 0xF6C763,
                lightBtnText: Self.hexColor(0xFDF6E4), darkBtnText: Self.hexColor(0x080F1E),
                lightAccent: 0x9E670C, darkAccent: 0xF6C763,
                lightGold: 0xC98C18, darkGold: 0xF8D176
            )

        case .eid:
            return Self.adaptive(
                lightCanvas: 0xF8E6E2, darkCanvas: 0x0F0408,
                lightGlow: Color(red: 0.70, green: 0.15, blue: 0.31).opacity(0.19),
                darkGlow: Color(red: 0.96, green: 0.78, blue: 0.46).opacity(0.19),
                lightGlow2: Color(red: 0.88, green: 0.64, blue: 0.18).opacity(0.20),
                darkGlow2: Color(red: 0.76, green: 0.20, blue: 0.38).opacity(0.16),
                lightCard: 0xFFFCFA, darkCard: 0x1B0A11,
                lightInset: 0xEBD0C9, darkInset: 0x2B111C,
                lightInk: 0x260F16, darkInk: 0xFAF2EF,
                lightSec: 0x684851, darkSec: 0xBD9FA8,
                lightBtn: 0x7A1B39, darkBtn: 0xF6C17E,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x18070D),
                lightAccent: 0x871F40, darkAccent: 0xF6C17E,
                lightGold: 0xC4871C, darkGold: 0xF8D47E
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
