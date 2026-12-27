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
    case cerise
    case crimson
    case tangerine
    case citrine
    case emerald
    case turquoise
    case cobalt
    case violet
    case sage
    case mist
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
        case "forest": return .sage
        case "sky", "ocean": return .mist
        case "rose", "indigo": return .dusk
        case "amber": return .dune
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

        case (.cerise, .chinese): return "玫红"
        case (.cerise, .japanese): return "チェリーピンク"
        case (.cerise, _): return "Cerise"

        case (.crimson, .indonesian): return "Krimson"
        case (.crimson, .dutch): return "Karmozijn"
        case (.crimson, .french): return "Cramoisi"
        case (.crimson, .german): return "Karmesin"
        case (.crimson, .chinese): return "绯红"
        case (.crimson, .japanese): return "クリムゾン"
        case (.crimson, _): return "Crimson"

        case (.tangerine, .indonesian): return "Mandarin"
        case (.tangerine, .french): return "Mandarine"
        case (.tangerine, .german): return "Mandarine"
        case (.tangerine, .chinese): return "炽橙"
        case (.tangerine, .japanese): return "タンジェリン"
        case (.tangerine, _): return "Tangerine"

        case (.citrine, .indonesian): return "Sitrin"
        case (.citrine, .dutch): return "Citrien"
        case (.citrine, .german): return "Citrin"
        case (.citrine, .chinese): return "明黄"
        case (.citrine, .japanese): return "シトリン"
        case (.citrine, _): return "Citrine"

        case (.emerald, .indonesian): return "Zamrud"
        case (.emerald, .dutch): return "Smaragd"
        case (.emerald, .french): return "Émeraude"
        case (.emerald, .german): return "Smaragd"
        case (.emerald, .chinese): return "翡翠"
        case (.emerald, .japanese): return "エメラルド"
        case (.emerald, _): return "Emerald"

        case (.turquoise, .indonesian): return "Toska"
        case (.turquoise, .dutch): return "Turkoois"
        case (.turquoise, .german): return "Türkis"
        case (.turquoise, .chinese): return "青绿松石"
        case (.turquoise, .japanese): return "ターコイズ"
        case (.turquoise, _): return "Turquoise"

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
            case (.fuchsia, false): return (0xF400A1, 0xC40082)
            case (.fuchsia, true):  return (0xFF33B8, 0xF400A1)
            case (.cerise, false):  return (0xFF005C, 0xCC0049)
            case (.cerise, true):   return (0xFF4284, 0xFF005C)
            case (.crimson, false): return (0xE0002B, 0xB30022)
            case (.crimson, true):  return (0xFF4265, 0xE0002B)
            case (.tangerine, false): return (0xFF4D00, 0xCC3D00)
            case (.tangerine, true):  return (0xFF7338, 0xFF4D00)
            case (.citrine, false): return (0xF5A300, 0xCC8400)
            case (.citrine, true):  return (0xFFCA28, 0xF5A300)
            case (.emerald, false): return (0x00B359, 0x008A44)
            case (.emerald, true):  return (0x24EB88, 0x00B359)
            case (.turquoise, false): return (0x00AED1, 0x0085A3)
            case (.turquoise, true):  return (0x2EE0FF, 0x00AED1)
            case (.cobalt, false):  return (0x003CFF, 0x002CC2)
            case (.cobalt, true):   return (0x5988FF, 0x003CFF)
            case (.violet, false):  return (0x7B00FF, 0x5E00C7)
            case (.violet, true):   return (0xB870FF, 0x7B00FF)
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
            return L.m(language, en: "Bold fuchsia pink", id: "Pink fuchsia pekat", nl: "Fel fuchsiaroze", fr: "Rose fuchsia intense", de: "Kräftiges Fuchsiapink", zh: "浓郁品红粉", ja: "ビビッドフクシア")
        case (.fuchsia, true):
            return L.m(language, en: "Deep fuchsia pink", id: "Fuchsia gelap pekat", nl: "Diep fuchsiaroze", fr: "Fuchsia nocturne intense", de: "Tiefes Fuchsiapink", zh: "深邃品红粉", ja: "ディープフクシア")
        case (.cerise, false):
            return L.m(language, en: "Vivid hot rose", id: "Pink rose menyala", nl: "Helder ceriseroze", fr: "Rose cerise vif", de: "Leuchtendes Kirschrosa", zh: "鲜艳玫红", ja: "ビビッドローズ")
        case (.cerise, true):
            return L.m(language, en: "Deep hot rose", id: "Rose gelap menyala", nl: "Diep ceriseroze", fr: "Cerise sombre vif", de: "Tiefes Kirschrosa", zh: "深邃玫红", ja: "ディープローズ")
        case (.crimson, false):
            return L.m(language, en: "Bold crimson red", id: "Merah krimson berani", nl: "Fel karmozijnrood", fr: "Rouge cramoisi vif", de: "Kräftiges Karmesinrot", zh: "浓郁绯红", ja: "ボールドクリムゾン")
        case (.crimson, true):
            return L.m(language, en: "Deep crimson red", id: "Merah krimson gelap", nl: "Diep karmozijnrood", fr: "Cramoisi sombre intense", de: "Tiefes Karmesinrot", zh: "深邃绯红", ja: "ディープクリムゾン")
        case (.tangerine, false):
            return L.m(language, en: "Fiery tangerine", id: "Oranye terang pekat", nl: "Vurig mandarijnoranje", fr: "Orange mandarine vif", de: "Feuriges Mandarinenorange", zh: "炽烈亮橙", ja: "ビビッドオレンジ")
        case (.tangerine, true):
            return L.m(language, en: "Deep ember orange", id: "Oranye bara pekat", nl: "Diep gloedoranje", fr: "Orange braise profond", de: "Tiefes Glutorange", zh: "深邃炽橙", ja: "ディープオレンジ")
        case (.citrine, false):
            return L.m(language, en: "Bold solar yellow", id: "Kuning emas menyala", nl: "Helder citroengeel", fr: "Jaune citrine intense", de: "Kräftiges Sonnengelb", zh: "明亮金黄", ja: "ソーラーイエロー")
        case (.citrine, true):
            return L.m(language, en: "Deep saffron gold", id: "Kuning safron gelap", nl: "Diep saffraangoud", fr: "Or safran profond", de: "Tiefes Safrangold", zh: "深邃琥珀黄", ja: "ディープシトリン")
        case (.emerald, false):
            return L.m(language, en: "Vivid emerald green", id: "Hijau zamrud pekat", nl: "Helder smaragdgroen", fr: "Vert émeraude intense", de: "Kräftiges Smaragdgrün", zh: "浓郁翡翠绿", ja: "ビビッドエメラルド")
        case (.emerald, true):
            return L.m(language, en: "Deep malachite green", id: "Zamrud gelap pekat", nl: "Diep smaragdgroen", fr: "Émeraude nocturne", de: "Tiefes Smaragdgrün", zh: "深邃翡翠绿", ja: "ディープエメラルド")
        case (.turquoise, false):
            return L.m(language, en: "Bold electric cyan", id: "Toska sian pekat", nl: "Helder turkoois", fr: "Turquoise électrique", de: "Kräftiges Türkis", zh: "亮丽松石青", ja: "エレクトリックシアン")
        case (.turquoise, true):
            return L.m(language, en: "Deep lagoon cyan", id: "Toska gelap pekat", nl: "Diep laguneturkoois", fr: "Turquoise profond", de: "Tiefes Lagunentürkis", zh: "深邃松石青", ja: "ディープターコイズ")
        case (.cobalt, false):
            return L.m(language, en: "Electric cobalt blue", id: "Biru kobalt elektrik", nl: "Elektrisch kobaltblauw", fr: "Bleu cobalt électrique", de: "Elektrisches Kobaltblau", zh: "电光钴蓝", ja: "エレクトリックコバルト")
        case (.cobalt, true):
            return L.m(language, en: "Deep ultramarine", id: "Biru kobalt gelap", nl: "Diep ultramarijn", fr: "Outremer profond", de: "Tiefes Ultramarin", zh: "深邃群青蓝", ja: "ディープコバルト")
        case (.violet, false):
            return L.m(language, en: "Bold electric violet", id: "Ungu violet pekat", nl: "Fel elektrisch violet", fr: "Violet électrique vif", de: "Kräftiges Violett", zh: "浓郁电光紫", ja: "ビビッドバイオレット")
        case (.violet, true):
            return L.m(language, en: "Deep royal violet", id: "Violet gelap pekat", nl: "Diep koningsviolet", fr: "Violet royal profond", de: "Tiefes Königsviolett", zh: "深邃紫罗兰", ja: "ディープバイオレット")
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
        .fuchsia, .cerise, .crimson, .tangerine, .citrine,
        .emerald, .turquoise, .cobalt, .violet,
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
                lightCanvas: 0xFAF8F3, darkCanvas: 0x101319,
                lightGlow: Color(red: 0.22, green: 0.44, blue: 0.78).opacity(0.10),
                darkGlow: Color(red: 0.36, green: 0.56, blue: 0.94).opacity(0.15),
                lightGlow2: Color(red: 0.85, green: 0.72, blue: 0.46).opacity(0.11),
                darkGlow2: Color(red: 0.78, green: 0.62, blue: 0.32).opacity(0.08),
                lightCard: 0xFFFFFF, darkCard: 0x181C24,
                lightInset: 0xEFECE4, darkInset: 0x222733,
                lightInk: 0x14171F, darkInk: 0xF1EFE9,
                lightSec: 0x62615B, darkSec: 0x9C9E9A,
                lightBtn: 0x1B365D, darkBtn: 0x8AB7F9,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0D1624),
                lightAccent: 0x21508E, darkAccent: 0x84B4FA,
                lightGold: 0xB88730, darkGold: 0xE5C375
            )

        case .madinah:
            return Self.adaptive(
                lightCanvas: 0xF6F0E2, darkCanvas: 0x0E1612,
                lightGlow: Color(red: 0.08, green: 0.54, blue: 0.39).opacity(0.13),
                darkGlow: Color(red: 0.22, green: 0.76, blue: 0.56).opacity(0.16),
                lightGlow2: Color(red: 0.84, green: 0.65, blue: 0.26).opacity(0.11),
                darkGlow2: Color(red: 0.84, green: 0.66, blue: 0.28).opacity(0.09),
                lightCard: 0xFDF9F0, darkCard: 0x16211B,
                lightInset: 0xEAE0CA, darkInset: 0x202F27,
                lightInk: 0x1E1A13, darkInk: 0xF3EEE0,
                lightSec: 0x685D4B, darkSec: 0x9CA9A0,
                lightBtn: 0x136348, darkBtn: 0x62D1A5,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x091912),
                lightAccent: 0x127051, darkAccent: 0x5FD3A6,
                lightGold: 0xBF8924, darkGold: 0xE8C270
            )

        case .linen:
            return Self.adaptive(
                lightCanvas: 0xF4EDE3, darkCanvas: 0x16110E,
                lightGlow: Color(red: 0.78, green: 0.42, blue: 0.22).opacity(0.12),
                darkGlow: Color(red: 0.90, green: 0.52, blue: 0.30).opacity(0.15),
                lightGlow2: Color(red: 0.82, green: 0.64, blue: 0.38).opacity(0.10),
                darkGlow2: Color(red: 0.68, green: 0.46, blue: 0.28).opacity(0.09),
                lightCard: 0xFCF8F2, darkCard: 0x211A16,
                lightInset: 0xE6DDD0, darkInset: 0x2E241E,
                lightInk: 0x261D17, darkInk: 0xF4ECE3,
                lightSec: 0x6D5B4E, darkSec: 0xB39F90,
                lightBtn: 0x8A4320, darkBtn: 0xEAA071,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1E120B),
                lightAccent: 0x9C4A22, darkAccent: 0xEC9F6E,
                lightGold: 0xB27E2A, darkGold: 0xE4BC72
            )

        case .ink:
            return Self.adaptive(
                lightCanvas: 0xF6F6F4, darkCanvas: 0x0E0E10,
                lightGlow: Color.black.opacity(0.035),
                darkGlow: Color.white.opacity(0.055),
                lightGlow2: Color(red: 0.72, green: 0.58, blue: 0.28).opacity(0.05),
                darkGlow2: Color(red: 0.76, green: 0.62, blue: 0.32).opacity(0.05),
                lightCard: 0xFFFFFF, darkCard: 0x18181B,
                lightInset: 0xE9E9E6, darkInset: 0x242429,
                lightInk: 0x121214, darkInk: 0xF2F2EF,
                lightSec: 0x636360, darkSec: 0x9A9A96,
                lightBtn: 0x151517, darkBtn: 0xEFEFEC,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x101012),
                lightAccent: 0x1E1E22, darkAccent: 0xEAEAE6,
                lightGold: 0xB08834, darkGold: 0xDFBD70
            )

        case .fuchsia:
            // Dominant #F400A1 Vivid Magenta-Fuchsia Edition
            return Self.adaptive(
                lightCanvas: 0xFFCBEB, darkCanvas: 0x240218,
                lightGlow: Color(red: 0.957, green: 0.000, blue: 0.631).opacity(0.32),
                darkGlow: Color(red: 0.957, green: 0.000, blue: 0.631).opacity(0.40),
                lightGlow2: Color(red: 1.00, green: 0.20, blue: 0.72).opacity(0.24),
                darkGlow2: Color(red: 0.72, green: 0.00, blue: 0.88).opacity(0.26),
                lightCard: 0xFFEBF7, darkCard: 0x360525,
                lightInset: 0xFAABDC, darkInset: 0x52093A,
                lightInk: 0x240218, darkInk: 0xFFF0FA,
                lightSec: 0x6E1B52, darkSec: 0xE294C7,
                lightBtn: 0xF400A1, darkBtn: 0xFF33B8,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x210015),
                lightAccent: 0xD9008F, darkAccent: 0xFF42BD,
                lightGold: 0xC47D18, darkGold: 0xF7CA72
            )

        case .cerise:
            // Dominant #FF005C Hot Rose-Cerise Edition
            return Self.adaptive(
                lightCanvas: 0xFFCCDE, darkCanvas: 0x240210,
                lightGlow: Color(red: 1.00, green: 0.00, blue: 0.36).opacity(0.31),
                darkGlow: Color(red: 1.00, green: 0.00, blue: 0.38).opacity(0.39),
                lightGlow2: Color(red: 0.96, green: 0.14, blue: 0.56).opacity(0.23),
                darkGlow2: Color(red: 0.86, green: 0.00, blue: 0.52).opacity(0.25),
                lightCard: 0xFFEBF2, darkCard: 0x38051A,
                lightInset: 0xFCACC8, darkInset: 0x540828,
                lightInk: 0x260210, darkInk: 0xFFF0F5,
                lightSec: 0x701C3C, darkSec: 0xE695B2,
                lightBtn: 0xF00056, darkBtn: 0xFF387E,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x22000D),
                lightAccent: 0xDB004F, darkAccent: 0xFF4587,
                lightGold: 0xC4821A, darkGold: 0xF6CB74
            )

        case .crimson:
            // Dominant #E0002B Scarlet Crimson Edition
            return Self.adaptive(
                lightCanvas: 0xFFCDD6, darkCanvas: 0x230309,
                lightGlow: Color(red: 0.88, green: 0.00, blue: 0.17).opacity(0.30),
                darkGlow: Color(red: 0.96, green: 0.06, blue: 0.24).opacity(0.38),
                lightGlow2: Color(red: 1.00, green: 0.24, blue: 0.30).opacity(0.22),
                darkGlow2: Color(red: 0.78, green: 0.00, blue: 0.26).opacity(0.24),
                lightCard: 0xFFECF0, darkCard: 0x360610,
                lightInset: 0xFAADB9, darkInset: 0x520A19,
                lightInk: 0x260309, darkInk: 0xFFF0F2,
                lightSec: 0x701E2C, darkSec: 0xE396A3,
                lightBtn: 0xDC002B, darkBtn: 0xFF3B5C,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x220007),
                lightAccent: 0xCC0027, darkAccent: 0xFF4A68,
                lightGold: 0xC6881C, darkGold: 0xF7CD74
            )

        case .tangerine:
            // Dominant #FF4D00 Fiery Aerospace Orange Edition
            return Self.adaptive(
                lightCanvas: 0xFFD6C2, darkCanvas: 0x240900,
                lightGlow: Color(red: 1.00, green: 0.30, blue: 0.00).opacity(0.31),
                darkGlow: Color(red: 1.00, green: 0.34, blue: 0.02).opacity(0.38),
                lightGlow2: Color(red: 1.00, green: 0.56, blue: 0.08).opacity(0.24),
                darkGlow2: Color(red: 0.90, green: 0.16, blue: 0.00).opacity(0.25),
                lightCard: 0xFFF0E8, darkCard: 0x361003,
                lightInset: 0xFCBA9A, darkInset: 0x521905,
                lightInk: 0x260A00, darkInk: 0xFFF3ED,
                lightSec: 0x733018, darkSec: 0xE6A58A,
                lightBtn: 0xF24800, darkBtn: 0xFF6E2E,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x220800),
                lightAccent: 0xDC4100, darkAccent: 0xFF773B,
                lightGold: 0xBD8214, darkGold: 0xF6CB6E
            )

        case .citrine:
            // Dominant #F5A300 Solar Saffron-Citrine Edition
            return Self.adaptive(
                lightCanvas: 0xFFE9A8, darkCanvas: 0x1F1400,
                lightGlow: Color(red: 0.98, green: 0.68, blue: 0.00).opacity(0.32),
                darkGlow: Color(red: 1.00, green: 0.74, blue: 0.04).opacity(0.36),
                lightGlow2: Color(red: 1.00, green: 0.52, blue: 0.00).opacity(0.22),
                darkGlow2: Color(red: 0.88, green: 0.48, blue: 0.00).opacity(0.24),
                lightCard: 0xFFF8E0, darkCard: 0x302003,
                lightInset: 0xFAD878, darkInset: 0x4A3105,
                lightInk: 0x241700, darkInk: 0xFFF8E6,
                lightSec: 0x6E4E12, darkSec: 0xE0C17E,
                lightBtn: 0xD48300, darkBtn: 0xFFC226,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x211500),
                lightAccent: 0xBD7200, darkAccent: 0xFFC736,
                lightGold: 0xB86E00, darkGold: 0xFFD460
            )

        case .emerald:
            // Dominant #00B359 Vivid Malachite Emerald Edition
            return Self.adaptive(
                lightCanvas: 0xBFF5D9, darkCanvas: 0x011F10,
                lightGlow: Color(red: 0.00, green: 0.74, blue: 0.37).opacity(0.31),
                darkGlow: Color(red: 0.04, green: 0.86, blue: 0.46).opacity(0.37),
                lightGlow2: Color(red: 0.00, green: 0.82, blue: 0.58).opacity(0.22),
                darkGlow2: Color(red: 0.00, green: 0.58, blue: 0.42).opacity(0.25),
                lightCard: 0xE8FCF1, darkCard: 0x04301B,
                lightInset: 0x99EAC0, darkInset: 0x084A2A,
                lightInk: 0x022413, darkInk: 0xEBFFF4,
                lightSec: 0x1B6640, darkSec: 0x8AD9B0,
                lightBtn: 0x00994C, darkBtn: 0x1CE882,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x001F0F),
                lightAccent: 0x008A44, darkAccent: 0x28EB89,
                lightGold: 0xBA861E, darkGold: 0xF5CB70
            )

        case .turquoise:
            // Dominant #00AED1 Electric Cyan-Turquoise Edition
            return Self.adaptive(
                lightCanvas: 0xBEEFFA, darkCanvas: 0x011B24,
                lightGlow: Color(red: 0.00, green: 0.72, blue: 0.86).opacity(0.32),
                darkGlow: Color(red: 0.06, green: 0.84, blue: 0.98).opacity(0.37),
                lightGlow2: Color(red: 0.00, green: 0.82, blue: 0.74).opacity(0.23),
                darkGlow2: Color(red: 0.00, green: 0.54, blue: 0.82).opacity(0.25),
                lightCard: 0xE8FAFE, darkCard: 0x042A36,
                lightInset: 0x96E3F5, darkInset: 0x084052,
                lightInk: 0x021F28, darkInk: 0xEBFCFF,
                lightSec: 0x1A5E70, darkSec: 0x88CEE0,
                lightBtn: 0x008FB3, darkBtn: 0x24DBFA,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x001B22),
                lightAccent: 0x0080A1, darkAccent: 0x33DFFA,
                lightGold: 0xBA8822, darkGold: 0xF4CA74
            )

        case .cobalt:
            // Dominant #003CFF Electric Yves-Klein Cobalt Edition
            return Self.adaptive(
                lightCanvas: 0xC9D8FF, darkCanvas: 0x020A26,
                lightGlow: Color(red: 0.00, green: 0.24, blue: 1.00).opacity(0.31),
                darkGlow: Color(red: 0.14, green: 0.40, blue: 1.00).opacity(0.40),
                lightGlow2: Color(red: 0.18, green: 0.52, blue: 1.00).opacity(0.24),
                darkGlow2: Color(red: 0.04, green: 0.22, blue: 0.92).opacity(0.28),
                lightCard: 0xEBF0FF, darkCard: 0x06133B,
                lightInset: 0xA8C0FC, darkInset: 0x0C205C,
                lightInk: 0x040E2E, darkInk: 0xEEF3FF,
                lightSec: 0x243D80, darkSec: 0x94AEF0,
                lightBtn: 0x0038F0, darkBtn: 0x5485FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x020A24),
                lightAccent: 0x0033DB, darkAccent: 0x6390FF,
                lightGold: 0xBD8A26, darkGold: 0xF5CB76
            )

        case .violet:
            // Dominant #7B00FF Electric Ultra-Violet Edition
            return Self.adaptive(
                lightCanvas: 0xDEC9FF, darkCanvas: 0x120226,
                lightGlow: Color(red: 0.48, green: 0.00, blue: 1.00).opacity(0.31),
                darkGlow: Color(red: 0.58, green: 0.14, blue: 1.00).opacity(0.40),
                lightGlow2: Color(red: 0.78, green: 0.12, blue: 0.96).opacity(0.23),
                darkGlow2: Color(red: 0.38, green: 0.00, blue: 0.90).opacity(0.27),
                lightCard: 0xF3EBFF, darkCard: 0x1D053B,
                lightInset: 0xC7A6FC, darkInset: 0x2E0A5C,
                lightInk: 0x16032E, darkInk: 0xF5EEFF,
                lightSec: 0x4C2480, darkSec: 0xBE99F0,
                lightBtn: 0x7300F0, darkBtn: 0xB366FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x120026),
                lightAccent: 0x6800DB, darkAccent: 0xBC75FF,
                lightGold: 0xBF8828, darkGold: 0xF5CA78
            )

        case .sage:
            return Self.adaptive(
                lightCanvas: 0xECF4EE, darkCanvas: 0x0D1511,
                lightGlow: Color(red: 0.16, green: 0.58, blue: 0.38).opacity(0.14),
                darkGlow: Color(red: 0.32, green: 0.78, blue: 0.54).opacity(0.16),
                lightGlow2: Color(red: 0.58, green: 0.76, blue: 0.44).opacity(0.10),
                darkGlow2: Color(red: 0.22, green: 0.52, blue: 0.44).opacity(0.10),
                lightCard: 0xF9FCFA, darkCard: 0x15211B,
                lightInset: 0xDCE8DF, darkInset: 0x203128,
                lightInk: 0x122219, darkInk: 0xEAF4EE,
                lightSec: 0x4E6858, darkSec: 0x94B09F,
                lightBtn: 0x1E5E3E, darkBtn: 0x7AD1A2,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x091810),
                lightAccent: 0x216A46, darkAccent: 0x76D1A0,
                lightGold: 0xA88432, darkGold: 0xE2C378
            )

        case .mist:
            return Self.adaptive(
                lightCanvas: 0xEDF4FC, darkCanvas: 0x0B1320,
                lightGlow: Color(red: 0.14, green: 0.52, blue: 0.94).opacity(0.15),
                darkGlow: Color(red: 0.28, green: 0.62, blue: 1.00).opacity(0.18),
                lightGlow2: Color(red: 0.38, green: 0.76, blue: 0.96).opacity(0.12),
                darkGlow2: Color(red: 0.18, green: 0.42, blue: 0.82).opacity(0.12),
                lightCard: 0xFFFFFF, darkCard: 0x141F31,
                lightInset: 0xDDE8F5, darkInset: 0x1F2E46,
                lightInk: 0x0F1B2E, darkInk: 0xECF2FA,
                lightSec: 0x52657E, darkSec: 0x94A8C4,
                lightBtn: 0x1557B0, darkBtn: 0x72B2FF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x081426),
                lightAccent: 0x1762C4, darkAccent: 0x6EB0FF,
                lightGold: 0xB28B3C, darkGold: 0xE4C47C
            )

        case .dusk:
            return Self.adaptive(
                lightCanvas: 0xF2EFFA, darkCanvas: 0x110E1C,
                lightGlow: Color(red: 0.46, green: 0.32, blue: 0.88).opacity(0.14),
                darkGlow: Color(red: 0.60, green: 0.44, blue: 0.98).opacity(0.18),
                lightGlow2: Color(red: 0.88, green: 0.48, blue: 0.66).opacity(0.10),
                darkGlow2: Color(red: 0.78, green: 0.36, blue: 0.60).opacity(0.10),
                lightCard: 0xFCFBFF, darkCard: 0x1A162A,
                lightInset: 0xE4DFF2, darkInset: 0x27213D,
                lightInk: 0x1B152B, darkInk: 0xF1EDFA,
                lightSec: 0x5F5777, darkSec: 0xA49BC0,
                lightBtn: 0x523CA1, darkBtn: 0xB49EFF,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x130E24),
                lightAccent: 0x5E45B2, darkAccent: 0xB09AFF,
                lightGold: 0xB68440, darkGold: 0xE6C27E
            )

        case .dune:
            return Self.adaptive(
                lightCanvas: 0xF7F0E4, darkCanvas: 0x16120C,
                lightGlow: Color(red: 0.88, green: 0.56, blue: 0.18).opacity(0.14),
                darkGlow: Color(red: 0.94, green: 0.64, blue: 0.24).opacity(0.16),
                lightGlow2: Color(red: 0.92, green: 0.74, blue: 0.38).opacity(0.11),
                darkGlow2: Color(red: 0.74, green: 0.44, blue: 0.16).opacity(0.10),
                lightCard: 0xFFFDF8, darkCard: 0x221C14,
                lightInset: 0xEAE0CE, darkInset: 0x30271C,
                lightInk: 0x241C13, darkInk: 0xF5EDE0,
                lightSec: 0x6B5C4A, darkSec: 0xB5A38D,
                lightBtn: 0x995518, darkBtn: 0xF0AD5E,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1D1308),
                lightAccent: 0xAA5F1B, darkAccent: 0xF0AC5C,
                lightGold: 0xBD8520, darkGold: 0xEAC46E
            )

        case .jumuah:
            return Self.adaptive(
                lightCanvas: 0xEFF7F2, darkCanvas: 0x06140F,
                lightGlow: Color(red: 0.10, green: 0.56, blue: 0.39).opacity(0.17),
                darkGlow: Color(red: 0.18, green: 0.72, blue: 0.51).opacity(0.21),
                lightGlow2: Color(red: 0.86, green: 0.68, blue: 0.24).opacity(0.15),
                darkGlow2: Color(red: 0.92, green: 0.74, blue: 0.31).opacity(0.17),
                lightCard: 0xFCFDFB, darkCard: 0x0F211B,
                lightInset: 0xE0ECE4, darkInset: 0x182F27,
                lightInk: 0x12221B, darkInk: 0xEEF6F1,
                lightSec: 0x50665B, darkSec: 0x9AB6A8,
                lightBtn: 0x145E43, darkBtn: 0x58CF9E,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x071711),
                lightAccent: 0x156849, darkAccent: 0x5BD2A1,
                lightGold: 0xBD8A22, darkGold: 0xF0CB73
            )

        case .ramadan:
            return Self.adaptive(
                lightCanvas: 0xF8F2E4, darkCanvas: 0x070E1D,
                lightGlow: Color(red: 0.88, green: 0.64, blue: 0.16).opacity(0.21),
                darkGlow: Color(red: 0.96, green: 0.75, blue: 0.29).opacity(0.22),
                lightGlow2: Color(red: 0.15, green: 0.33, blue: 0.68).opacity(0.12),
                darkGlow2: Color(red: 0.20, green: 0.40, blue: 0.86).opacity(0.24),
                lightCard: 0xFFFDF8, darkCard: 0x101A30,
                lightInset: 0xEDE2CA, darkInset: 0x1A2845,
                lightInk: 0x181D2B, darkInk: 0xF8F2E4,
                lightSec: 0x665C4A, darkSec: 0xA4B0C7,
                lightBtn: 0x172A4B, darkBtn: 0xF2C466,
                lightBtnText: Self.hexColor(0xFDF6E4), darkBtnText: Self.hexColor(0x091120),
                lightAccent: 0xA36D12, darkAccent: 0xF3C565,
                lightGold: 0xC98F1E, darkGold: 0xF6CE75
            )

        case .eid:
            return Self.adaptive(
                lightCanvas: 0xFCF5F3, darkCanvas: 0x16070D,
                lightGlow: Color(red: 0.68, green: 0.18, blue: 0.33).opacity(0.13),
                darkGlow: Color(red: 0.96, green: 0.78, blue: 0.46).opacity(0.19),
                lightGlow2: Color(red: 0.86, green: 0.64, blue: 0.22).opacity(0.15),
                darkGlow2: Color(red: 0.74, green: 0.20, blue: 0.38).opacity(0.24),
                lightCard: 0xFFFCFA, darkCard: 0x230D17,
                lightInset: 0xF3E4DF, darkInset: 0x331422,
                lightInk: 0x281219, darkInk: 0xF9F0EC,
                lightSec: 0x6E525A, darkSec: 0xBDA3AC,
                lightBtn: 0x7D203D, darkBtn: 0xF2C879,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1D0810),
                lightAccent: 0x8A2444, darkAccent: 0xF0B878,
                lightGold: 0xC48A22, darkGold: 0xF6D27E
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
