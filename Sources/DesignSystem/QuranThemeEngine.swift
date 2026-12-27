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
        case (.system, .dutch): return "Auto"
        case (.system, .french): return "Auto"
        case (.system, .german): return "Auto"
        case (.system, .chinese): return "自动"
        case (.system, .japanese): return "自動"
        case (.system, _): return "Auto"

        case (.light, .indonesian): return "Terang"
        case (.light, .dutch): return "Licht"
        case (.light, .french): return "Clair"
        case (.light, .german): return "Hell"
        case (.light, .chinese): return "浅色"
        case (.light, .japanese): return "ライト"
        case (.light, _): return "Light"

        case (.dark, .indonesian): return "Gelap"
        case (.dark, .dutch): return "Donker"
        case (.dark, .french): return "Sombre"
        case (.dark, .german): return "Dunkel"
        case (.dark, .chinese): return "深色"
        case (.dark, .japanese): return "ダーク"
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

    static var isWideViewport: Bool {
        windowBounds.width >= 640
    }

    nonisolated static func isWideCanvas(for width: CGFloat) -> Bool {
        width >= 640
    }

    /// Maximum comfortable editorial width on iPad & unfolded iPhone Duo (full width on all standard/compact iPhones).
    nonisolated static let readableColumnMaxWidth: CGFloat = 820
    nonisolated static let readerColumnMaxWidth: CGFloat = 780
    nonisolated static let floatingDrawerMaxWidth: CGFloat = 560
    nonisolated static let floatingDockMaxWidth: CGFloat = 540

    static var drawerOuterGap: CGFloat {
        if isWideViewport { return 16.0 }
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
        case "cerise": return .fuchsia
        default: return nil
        }
    }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.ivory, .indonesian): return "Gading"
        case (.ivory, .dutch): return "Ivoor"
        case (.ivory, .french): return "Ivoire"
        case (.ivory, .german): return "Elfenbein"
        case (.ivory, .chinese): return "象牙"
        case (.ivory, .japanese): return "アイボリー"
        case (.ivory, _): return "Ivory"

        case (.madinah, .chinese): return "麦地那"
        case (.madinah, .japanese): return "マディーナ"
        case (.madinah, _): return "Madinah"

        case (.linen, .dutch): return "Linnen"
        case (.linen, .french): return "Lin"
        case (.linen, .german): return "Leinen"
        case (.linen, .chinese): return "亚麻"
        case (.linen, .japanese): return "リネン"
        case (.linen, _): return "Linen"

        case (.ink, .indonesian): return "Tinta"
        case (.ink, .dutch): return "Inkt"
        case (.ink, .french): return "Encre"
        case (.ink, .german): return "Tinte"
        case (.ink, .chinese): return "水墨"
        case (.ink, .japanese): return "墨"
        case (.ink, _): return "Ink"

        case (.fuchsia, .chinese): return "品红"
        case (.fuchsia, .japanese): return "フクシア"
        case (.fuchsia, _): return "Fuchsia"

        case (.crimson, .indonesian): return "Krimson"
        case (.crimson, .dutch): return "Karmozijn"
        case (.crimson, .french): return "Cramoisi"
        case (.crimson, .german): return "Karmesin"
        case (.crimson, .chinese): return "绯红"
        case (.crimson, .japanese): return "クリムゾン"
        case (.crimson, _): return "Crimson"

        case (.cobalt, .indonesian): return "Kobalt"
        case (.cobalt, .dutch): return "Kobalt"
        case (.cobalt, .german): return "Kobalt"
        case (.cobalt, .chinese): return "钴蓝"
        case (.cobalt, .japanese): return "コバルト"
        case (.cobalt, _): return "Cobalt"

        case (.violet, .dutch): return "Violet"
        case (.violet, .german): return "Violett"
        case (.violet, .chinese): return "紫罗兰"
        case (.violet, .japanese): return "バイオレット"
        case (.violet, _): return "Violet"

        case (.sage, .dutch): return "Salie"
        case (.sage, .french): return "Sauge"
        case (.sage, .german): return "Salbei"
        case (.sage, .chinese): return "青绿"
        case (.sage, .japanese): return "セージ"
        case (.sage, _): return "Sage"

        case (.mist, .indonesian): return "Kabut"
        case (.mist, .dutch): return "Nevel"
        case (.mist, .french): return "Brume"
        case (.mist, .german): return "Nebel"
        case (.mist, .chinese): return "晨雾"
        case (.mist, .japanese): return "霞"
        case (.mist, _): return "Mist"

        case (.dusk, .indonesian): return "Senja"
        case (.dusk, .dutch): return "Schemering"
        case (.dusk, .french): return "Crépuscule"
        case (.dusk, .german): return "Dämmerung"
        case (.dusk, .chinese): return "暮色"
        case (.dusk, .japanese): return "宵"
        case (.dusk, _): return "Dusk"

        case (.dune, .indonesian): return "Pasir"
        case (.dune, .dutch): return "Duin"
        case (.dune, .french): return "Dune"
        case (.dune, .german): return "Düne"
        case (.dune, .chinese): return "沙丘"
        case (.dune, .japanese): return "砂丘"
        case (.dune, _): return "Dune"

        case (.jumuah, .indonesian): return "Jum'at"
        case (.jumuah, .chinese): return "主麻日"
        case (.jumuah, .japanese): return "金曜礼拝"
        case (.jumuah, _): return "Jumu'ah"

        case (.ramadan, .indonesian): return "Ramadhan"
        case (.ramadan, .chinese): return "斋月"
        case (.ramadan, .japanese): return "ラマダン"
        case (.ramadan, _): return "Ramadan"

        case (.eid, .indonesian): return "Hari Besar"
        case (.eid, .dutch): return "Eid & Feestdagen"
        case (.eid, .french): return "Aïd & Fêtes"
        case (.eid, .german): return "Eid & Festtage"
        case (.eid, .chinese): return "节日盛典"
        case (.eid, .japanese): return "イード・祝祭"
        case (.eid, _): return "Eid & Holidays"
        }
    }

    /// Clean, single-word minimalist label for the Start Page inline expanding pillbar.
    func startPillTitle(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.eid, .indonesian): return "Hari Raya"
        case (.eid, .dutch): return "Eid"
        case (.eid, .french): return "Aïd"
        case (.eid, .german): return "Eid"
        case (.eid, .chinese): return "节日"
        case (.eid, .japanese): return "イード"
        case (.eid, _): return "Eid"
        case (.dusk, .german): return "Abend"
        case (.dusk, .dutch): return "Schemer"
        case (.jumuah, .chinese): return "主麻"
        case (.jumuah, .japanese): return "金曜"
        default:
            return title(for: language)
        }
    }

    /// Pure, serene, distinct minimalist satin swatch gradient for the Start Page theme dots (zero bullseye clutter).
    func startSwatchGradient(isDark: Bool) -> LinearGradient {
        let pair: (UInt32, UInt32) = {
            switch (self, isDark) {
            case (.ivory, false):   return (0xECE8DF, 0xD4CEC0)
            case (.ivory, true):    return (0xDCE4F2, 0xA9B8D1)
            case (.madinah, false): return (0x248260, 0x156347)
            case (.madinah, true):  return (0x5FD3A6, 0x38A37A)
            case (.linen, false):   return (0xBC673E, 0x994D28)
            case (.linen, true):    return (0xEC9F6E, 0xC87A4A)
            case (.ink, false):     return (0x2D2E33, 0x17181B)
            case (.ink, true):      return (0x9497A1, 0x676A73)
            case (.fuchsia, false): return (0xF400A1, 0xBE007D)
            case (.fuchsia, true):  return (0xFF4DC0, 0xF400A1)
            case (.crimson, false): return (0xCF0A36, 0x9E0628)
            case (.crimson, true):  return (0xFF5272, 0xD10A38)
            case (.cobalt, false):  return (0x1242EB, 0x0A2CB5)
            case (.cobalt, true):   return (0x6692FF, 0x1A4BF0)
            case (.violet, false):  return (0x701CE6, 0x5210B5)
            case (.violet, true):   return (0xB67AFF, 0x7624EB)
            case (.sage, false):    return (0x5E9674, 0x3F7555)
            case (.sage, true):     return (0x7AD1A2, 0x4FA678)
            case (.mist, false):    return (0x367AC9, 0x1F5CA6)
            case (.mist, true):     return (0x70B0FF, 0x4686D9)
            case (.dusk, false):    return (0x745DC2, 0x5741A3)
            case (.dusk, true):     return (0xB09AFF, 0x866FDB)
            case (.dune, false):    return (0xC97F34, 0xA6611C)
            case (.dune, true):     return (0xF0AC5C, 0xCC8537)
            case (.jumuah, false):  return (0x15684A, 0xC49128)
            case (.jumuah, true):   return (0x3AB889, 0xECC870)
            case (.ramadan, false): return (0x274073, 0xC89229)
            case (.ramadan, true):  return (0x3D5FA6, 0xF2C363)
            case (.eid, false):     return (0x8A2444, 0xD49B35)
            case (.eid, true):      return (0xC84B6E, 0xF6D27A)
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
            return L.m(language, en: "White & blue", id: "Putih & biru", nl: "Wit & blauw", fr: "Blanc & bleu", de: "Weiß & Blau", zh: "白底蓝字", ja: "白・ブルー")
        case (.ivory, true):
            return L.m(language, en: "Dark & blue", id: "Gelap & biru", nl: "Donker & blauw", fr: "Sombre & bleu", de: "Dunkel & Blau", zh: "深黑蓝调", ja: "ダーク・ブルー")
        case (.madinah, false):
            return L.m(language, en: "Warm cream & green", id: "Krem & hijau", nl: "Crème & groen", fr: "Crème & vert", de: "Creme & Grün", zh: "米白与绿", ja: "クリーム・グリーン")
        case (.madinah, true):
            return L.m(language, en: "Dark green", id: "Hijau gelap", nl: "Donkergroen", fr: "Vert foncé", de: "Dunkelgrün", zh: "深绿", ja: "ダークグリーン")
        case (.linen, false):
            return L.m(language, en: "Light beige & brown", id: "Krem hangat & cokelat", nl: "Lichtbeige & bruin", fr: "Beige clair & brun", de: "Hellbeige & Braun", zh: "浅米棕调", ja: "ベージュ・ブラウン")
        case (.linen, true):
            return L.m(language, en: "Dark brown", id: "Cokelat gelap", nl: "Donkerbruin", fr: "Brun foncé", de: "Dunkelbraun", zh: "深棕", ja: "ダークブラウン")
        case (.ink, false):
            return L.m(language, en: "Black & white", id: "Hitam & putih", nl: "Zwart & wit", fr: "Noir & blanc", de: "Schwarz & Weiß", zh: "黑白配色", ja: "モノクロ")
        case (.ink, true):
            return L.m(language, en: "Black & gray", id: "Hitam & abu-abu", nl: "Zwart & grijs", fr: "Noir & gris", de: "Schwarz & Grau", zh: "黑灰配色", ja: "ブラック・グレー")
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
            return L.m(language, en: "Soft green", id: "Hijau lembut", nl: "Zachtgroen", fr: "Vert doux", de: "Sanftes Grün", zh: "浅绿", ja: "ライトグリーン")
        case (.sage, true):
            return L.m(language, en: "Deep green", id: "Hijau tua", nl: "Diepgroen", fr: "Vert profond", de: "Tiefgrün", zh: "墨绿", ja: "ディープグリーン")
        case (.mist, false):
            return L.m(language, en: "Light blue", id: "Biru muda", nl: "Lichtblauw", fr: "Bleu clair", de: "Hellblau", zh: "浅蓝", ja: "ライトブルー")
        case (.mist, true):
            return L.m(language, en: "Slate blue", id: "Biru gelap", nl: "Leigrijs blauw", fr: "Bleu ardoise", de: "Schieferblau", zh: "深蓝灰", ja: "スレートブルー")
        case (.dusk, false):
            return L.m(language, en: "Light purple", id: "Ungu muda", nl: "Lichtpaars", fr: "Violet clair", de: "Hellviolett", zh: "浅紫", ja: "ライトパープル")
        case (.dusk, true):
            return L.m(language, en: "Dark purple", id: "Ungu gelap", nl: "Donkerpaars", fr: "Violet foncé", de: "Dunkelviolett", zh: "深紫", ja: "ダークパープル")
        case (.dune, false):
            return L.m(language, en: "Sand & orange", id: "Krem & oranye", nl: "Zand & oranje", fr: "Sable & orange", de: "Sand & Orange", zh: "沙色与橙", ja: "サンド・オレンジ")
        case (.dune, true):
            return L.m(language, en: "Dark sand & orange", id: "Gelap & oranye", nl: "Donker zand & oranje", fr: "Sable sombre & orange", de: "Dunkelsand & Orange", zh: "深沙橙调", ja: "ダークサンド・オレンジ")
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
        .fuchsia, .crimson, .violet, .cobalt,
        .mist, .sage, .dusk, .dune
    ]
    static let specialOccasionThemes: [QuranAppTheme] = [.jumuah, .ramadan, .eid]
    static let startPageQuickThemes: [QuranAppTheme] = [.ivory, .madinah, .fuchsia, .cobalt, .jumuah, .ramadan]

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
                lightCanvas: 0xFAF8F3, darkCanvas: 0x080A0F,
                lightGlow: Color(red: 0.22, green: 0.44, blue: 0.78).opacity(0.10),
                darkGlow: Color(red: 0.38, green: 0.58, blue: 0.96).opacity(0.11),
                lightGlow2: Color(red: 0.85, green: 0.72, blue: 0.46).opacity(0.11),
                darkGlow2: Color(red: 0.76, green: 0.64, blue: 0.38).opacity(0.05),
                lightCard: 0xFFFFFF, darkCard: 0x11151E,
                lightInset: 0xEFECE4, darkInset: 0x1A202D,
                lightInk: 0x14171F, darkInk: 0xF5F4F0,
                lightSec: 0x62615B, darkSec: 0x97A0B0,
                lightBtn: 0x1B365D, darkBtn: 0x86B6FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x08101C),
                lightAccent: 0x21508E, darkAccent: 0x82B4FF,
                lightGold: 0xB88730, darkGold: 0xE6C57A
            )

        case .madinah:
            return Self.adaptive(
                lightCanvas: 0xF6F0E2, darkCanvas: 0x060C09,
                lightGlow: Color(red: 0.08, green: 0.54, blue: 0.39).opacity(0.13),
                darkGlow: Color(red: 0.20, green: 0.76, blue: 0.56).opacity(0.12),
                lightGlow2: Color(red: 0.84, green: 0.65, blue: 0.26).opacity(0.11),
                darkGlow2: Color(red: 0.84, green: 0.66, blue: 0.28).opacity(0.06),
                lightCard: 0xFDF9F0, darkCard: 0x0E1713,
                lightInset: 0xEAE0CA, darkInset: 0x16241E,
                lightInk: 0x1E1A13, darkInk: 0xF4F1E8,
                lightSec: 0x685D4B, darkSec: 0x95A89E,
                lightBtn: 0x136348, darkBtn: 0x5CE0AF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x06150F),
                lightAccent: 0x127051, darkAccent: 0x5CE0AF,
                lightGold: 0xBF8924, darkGold: 0xEBC978
            )

        case .linen:
            return Self.adaptive(
                lightCanvas: 0xF4EDE3, darkCanvas: 0x0B0908,
                lightGlow: Color(red: 0.78, green: 0.42, blue: 0.22).opacity(0.12),
                darkGlow: Color(red: 0.88, green: 0.54, blue: 0.32).opacity(0.11),
                lightGlow2: Color(red: 0.82, green: 0.64, blue: 0.38).opacity(0.10),
                darkGlow2: Color(red: 0.70, green: 0.50, blue: 0.32).opacity(0.06),
                lightCard: 0xFCF8F2, darkCard: 0x14110F,
                lightInset: 0xE6DDD0, darkInset: 0x1F1A17,
                lightInk: 0x261D17, darkInk: 0xF5EFE8,
                lightSec: 0x6D5B4E, darkSec: 0xAC9D90,
                lightBtn: 0x8A4320, darkBtn: 0xF0A678,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x180E08),
                lightAccent: 0x9C4A22, darkAccent: 0xF0A678,
                lightGold: 0xB27E2A, darkGold: 0xE6C078
            )

        case .ink:
            return Self.adaptive(
                lightCanvas: 0xF6F6F4, darkCanvas: 0x050506,
                lightGlow: Color.black.opacity(0.035),
                darkGlow: Color.white.opacity(0.042),
                lightGlow2: Color(red: 0.72, green: 0.58, blue: 0.28).opacity(0.05),
                darkGlow2: Color.white.opacity(0.025),
                lightCard: 0xFFFFFF, darkCard: 0x101013,
                lightInset: 0xE9E9E6, darkInset: 0x1B1B20,
                lightInk: 0x121214, darkInk: 0xF6F6F4,
                lightSec: 0x636360, darkSec: 0x98989E,
                lightBtn: 0x151517, darkBtn: 0xF4F4F2,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x09090B),
                lightAccent: 0x1E1E22, darkAccent: 0xF2F2F0,
                lightGold: 0xB08834, darkGold: 0xE0C078
            )

        case .fuchsia:
            return Self.adaptive(
                lightCanvas: 0xF9E9F3, darkCanvas: 0x0B0509,
                lightGlow: Color(red: 0.957, green: 0.000, blue: 0.631).opacity(0.20),
                darkGlow: Color(red: 0.957, green: 0.080, blue: 0.650).opacity(0.14),
                lightGlow2: Color(red: 0.96, green: 0.42, blue: 0.68).opacity(0.16),
                darkGlow2: Color(red: 0.72, green: 0.18, blue: 0.62).opacity(0.08),
                lightCard: 0xFFF9FC, darkCard: 0x150B12,
                lightInset: 0xF0D2E5, darkInset: 0x21111C,
                lightInk: 0x220718, darkInk: 0xFAF3F7,
                lightSec: 0x6E3357, darkSec: 0xBC98AE,
                lightBtn: 0xE60098, darkBtn: 0xFF54C3,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1A0411),
                lightAccent: 0xD9008F, darkAccent: 0xFF62C8,
                lightGold: 0xBF832C, darkGold: 0xECC67C
            )

        case .crimson:
            return Self.adaptive(
                lightCanvas: 0xFAEAEF, darkCanvas: 0x0C0507,
                lightGlow: Color(red: 0.82, green: 0.04, blue: 0.22).opacity(0.19),
                darkGlow: Color(red: 0.92, green: 0.16, blue: 0.34).opacity(0.13),
                lightGlow2: Color(red: 0.94, green: 0.46, blue: 0.38).opacity(0.14),
                darkGlow2: Color(red: 0.74, green: 0.18, blue: 0.30).opacity(0.08),
                lightCard: 0xFFFAFB, darkCard: 0x160B0E,
                lightInset: 0xF1D4DC, darkInset: 0x231217,
                lightInk: 0x24080F, darkInk: 0xFAF2F4,
                lightSec: 0x703542, darkSec: 0xBD9CA3,
                lightBtn: 0xC40834, darkBtn: 0xFF5E7E,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1C040A),
                lightAccent: 0xBA0630, darkAccent: 0xFF6B88,
                lightGold: 0xBF852A, darkGold: 0xEDC77C
            )

        case .cobalt:
            return Self.adaptive(
                lightCanvas: 0xE9EFFD, darkCanvas: 0x040814,
                lightGlow: Color(red: 0.07, green: 0.26, blue: 0.92).opacity(0.20),
                darkGlow: Color(red: 0.22, green: 0.46, blue: 0.98).opacity(0.15),
                lightGlow2: Color(red: 0.26, green: 0.56, blue: 0.98).opacity(0.15),
                darkGlow2: Color(red: 0.14, green: 0.32, blue: 0.86).opacity(0.09),
                lightCard: 0xFAFBFD, darkCard: 0x0B1224,
                lightInset: 0xD2DFFA, darkInset: 0x131E38,
                lightInk: 0x08132C, darkInk: 0xF0F4FC,
                lightSec: 0x384E7E, darkSec: 0x95A8CC,
                lightBtn: 0x103EE6, darkBtn: 0x709BFF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x040B1E),
                lightAccent: 0x0E3AD9, darkAccent: 0x7BA3FF,
                lightGold: 0xB88730, darkGold: 0xEAC77E
            )

        case .violet:
            return Self.adaptive(
                lightCanvas: 0xEFEAFA, darkCanvas: 0x080512,
                lightGlow: Color(red: 0.44, green: 0.11, blue: 0.90).opacity(0.20),
                darkGlow: Color(red: 0.58, green: 0.28, blue: 0.98).opacity(0.14),
                lightGlow2: Color(red: 0.78, green: 0.34, blue: 0.88).opacity(0.14),
                darkGlow2: Color(red: 0.44, green: 0.16, blue: 0.82).opacity(0.08),
                lightCard: 0xFCFAFF, darkCard: 0x120D20,
                lightInset: 0xDDD2F5, darkInset: 0x1C1430,
                lightInk: 0x170A2E, darkInk: 0xF5F2FC,
                lightSec: 0x523B7A, darkSec: 0xAA9BC7,
                lightBtn: 0x6818E0, darkBtn: 0xB885FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0F0520),
                lightAccent: 0x6214D6, darkAccent: 0xC091FF,
                lightGold: 0xBA8632, darkGold: 0xECC780
            )

        case .sage:
            return Self.adaptive(
                lightCanvas: 0xECF4EE, darkCanvas: 0x060B09,
                lightGlow: Color(red: 0.16, green: 0.58, blue: 0.38).opacity(0.14),
                darkGlow: Color(red: 0.30, green: 0.78, blue: 0.54).opacity(0.11),
                lightGlow2: Color(red: 0.58, green: 0.76, blue: 0.44).opacity(0.10),
                darkGlow2: Color(red: 0.22, green: 0.52, blue: 0.44).opacity(0.06),
                lightCard: 0xF9FCFA, darkCard: 0x0F1713,
                lightInset: 0xDCE8DF, darkInset: 0x17241E,
                lightInk: 0x122219, darkInk: 0xEEF6F1,
                lightSec: 0x4E6858, darkSec: 0x93AE9E,
                lightBtn: 0x1E5E3E, darkBtn: 0x78D8A4,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x07150D),
                lightAccent: 0x216A46, darkAccent: 0x78D8A4,
                lightGold: 0xA88432, darkGold: 0xE4C67C
            )

        case .mist:
            return Self.adaptive(
                lightCanvas: 0xEDF4FC, darkCanvas: 0x060B13,
                lightGlow: Color(red: 0.14, green: 0.52, blue: 0.94).opacity(0.15),
                darkGlow: Color(red: 0.28, green: 0.64, blue: 1.00).opacity(0.12),
                lightGlow2: Color(red: 0.38, green: 0.76, blue: 0.96).opacity(0.12),
                darkGlow2: Color(red: 0.18, green: 0.44, blue: 0.84).opacity(0.07),
                lightCard: 0xFFFFFF, darkCard: 0x0E1623,
                lightInset: 0xDDE8F5, darkInset: 0x172336,
                lightInk: 0x0F1B2E, darkInk: 0xEEF4FC,
                lightSec: 0x52657E, darkSec: 0x92A7C2,
                lightBtn: 0x1557B0, darkBtn: 0x78B6FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x061120),
                lightAccent: 0x1762C4, darkAccent: 0x78B6FF,
                lightGold: 0xB28B3C, darkGold: 0xE6C680
            )

        case .dusk:
            return Self.adaptive(
                lightCanvas: 0xF2EFFA, darkCanvas: 0x080710,
                lightGlow: Color(red: 0.46, green: 0.32, blue: 0.88).opacity(0.14),
                darkGlow: Color(red: 0.60, green: 0.46, blue: 0.98).opacity(0.12),
                lightGlow2: Color(red: 0.88, green: 0.48, blue: 0.66).opacity(0.10),
                darkGlow2: Color(red: 0.74, green: 0.38, blue: 0.60).opacity(0.06),
                lightCard: 0xFCFBFF, darkCard: 0x12101E,
                lightInset: 0xE4DFF2, darkInset: 0x1C192E,
                lightInk: 0x1B152B, darkInk: 0xF3F0FA,
                lightSec: 0x5F5777, darkSec: 0xA29AB9,
                lightBtn: 0x523CA1, darkBtn: 0xB6A2FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0E0B1C),
                lightAccent: 0x5E45B2, darkAccent: 0xB6A2FF,
                lightGold: 0xB68440, darkGold: 0xE8C480
            )

        case .dune:
            return Self.adaptive(
                lightCanvas: 0xF7F0E4, darkCanvas: 0x0B0906,
                lightGlow: Color(red: 0.88, green: 0.56, blue: 0.18).opacity(0.14),
                darkGlow: Color(red: 0.94, green: 0.64, blue: 0.26).opacity(0.11),
                lightGlow2: Color(red: 0.92, green: 0.74, blue: 0.38).opacity(0.11),
                darkGlow2: Color(red: 0.74, green: 0.46, blue: 0.18).opacity(0.06),
                lightCard: 0xFFFDF8, darkCard: 0x15110C,
                lightInset: 0xEAE0CE, darkInset: 0x211B13,
                lightInk: 0x241C13, darkInk: 0xF6F0E6,
                lightSec: 0x6B5C4A, darkSec: 0xB0A08C,
                lightBtn: 0x995518, darkBtn: 0xF2B164,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x181006),
                lightAccent: 0xAA5F1B, darkAccent: 0xF2B164,
                lightGold: 0xBD8520, darkGold: 0xECC774
            )

        case .jumuah:
            return Self.adaptive(
                lightCanvas: 0xEFF7F2, darkCanvas: 0x050D0A,
                lightGlow: Color(red: 0.10, green: 0.56, blue: 0.39).opacity(0.17),
                darkGlow: Color(red: 0.18, green: 0.72, blue: 0.51).opacity(0.13),
                lightGlow2: Color(red: 0.86, green: 0.68, blue: 0.24).opacity(0.15),
                darkGlow2: Color(red: 0.92, green: 0.74, blue: 0.31).opacity(0.09),
                lightCard: 0xFCFDFB, darkCard: 0x0C1814,
                lightInset: 0xE0ECE4, darkInset: 0x142620,
                lightInk: 0x12221B, darkInk: 0xF0F7F3,
                lightSec: 0x50665B, darkSec: 0x96B2A4,
                lightBtn: 0x145E43, darkBtn: 0x5FD8A7,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x05140E),
                lightAccent: 0x156849, darkAccent: 0x5FD8A7,
                lightGold: 0xBD8A22, darkGold: 0xF2CE78
            )

        case .ramadan:
            return Self.adaptive(
                lightCanvas: 0xF8F2E4, darkCanvas: 0x050914,
                lightGlow: Color(red: 0.88, green: 0.64, blue: 0.16).opacity(0.21),
                darkGlow: Color(red: 0.96, green: 0.76, blue: 0.32).opacity(0.14),
                lightGlow2: Color(red: 0.15, green: 0.33, blue: 0.68).opacity(0.12),
                darkGlow2: Color(red: 0.20, green: 0.42, blue: 0.86).opacity(0.12),
                lightCard: 0xFFFDF8, darkCard: 0x0C1324,
                lightInset: 0xEDE2CA, darkInset: 0x152038,
                lightInk: 0x181D2B, darkInk: 0xF8F3E8,
                lightSec: 0x665C4A, darkSec: 0x9EAAC2,
                lightBtn: 0x172A4B, darkBtn: 0xF4C86A,
                lightBtnText: Self.hexColor(0xFDF6E4), darkBtnText: Self.hexColor(0x080F1E),
                lightAccent: 0xA36D12, darkAccent: 0xF4C86A,
                lightGold: 0xC98F1E, darkGold: 0xF7D17A
            )

        case .eid:
            return Self.adaptive(
                lightCanvas: 0xFCF5F3, darkCanvas: 0x0C0508,
                lightGlow: Color(red: 0.68, green: 0.18, blue: 0.33).opacity(0.13),
                darkGlow: Color(red: 0.96, green: 0.78, blue: 0.48).opacity(0.13),
                lightGlow2: Color(red: 0.86, green: 0.64, blue: 0.22).opacity(0.15),
                darkGlow2: Color(red: 0.74, green: 0.22, blue: 0.40).opacity(0.11),
                lightCard: 0xFFFCFA, darkCard: 0x160B10,
                lightInset: 0xF3E4DF, darkInset: 0x23121A,
                lightInk: 0x281219, darkInk: 0xFAF2EF,
                lightSec: 0x6E525A, darkSec: 0xB89FA7,
                lightBtn: 0x7D203D, darkBtn: 0xF4C284,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x18070D),
                lightAccent: 0x8A2444, darkAccent: 0xF4C284,
                lightGold: 0xC48A22, darkGold: 0xF7D482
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
