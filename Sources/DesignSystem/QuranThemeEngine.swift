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
            case (.sage, false):    return (0x5E9674, 0x3F7555)
            case (.sage, true):     return (0x7AD1A2, 0x4FA678)
            case (.mist, false):    return (0x367AC9, 0x1F5CA6)
            case (.mist, true):     return (0x70B0FF, 0x4686D9)
            case (.dusk, false):    return (0x745DC2, 0x5741A3)
            case (.dusk, true):     return (0xB09AFF, 0x866FDB)
            case (.dune, false):    return (0xC97F34, 0xA6611C)
            case (.dune, true):     return (0xF0AC5C, 0xCC8537)
            case (.jumuah, false):  return (0x18694B, 0x0F4D36)
            case (.jumuah, true):   return (0x4AC495, 0x2A966C)
            case (.ramadan, false): return (0x274073, 0xC89229)
            case (.ramadan, true):  return (0x3D5FA6, 0xF2C363)
            case (.eid, false):     return (0xD6A840, 0xB88722)
            case (.eid, true):      return (0xF2CC74, 0xCFA344)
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
            return L.m(language, en: "Porcelain silk & royal sapphire", id: "Sutra porselen & safir klasik", nl: "Porseleinzijde & koninklijk saffier", fr: "Soie porcelaine & saphir royal", de: "Porzellanseide & Königssaphir", zh: "瓷白丝绸与皇家蓝宝石", ja: "白磁シルクとロイヤルサファイア")
        case (.ivory, true):
            return L.m(language, en: "Midnight obsidian & moonlit blue", id: "Obsidian malam & biru rembulan", nl: "Middernacht-obsidiaan & maanblauw", fr: "Obsidienne de minuit & bleu lunaire", de: "Mitternachtsobsidian & Mondblau", zh: "午夜黑曜与月光蓝", ja: "真夜中の黒曜石と月光ブルー")
        case (.madinah, false):
            return L.m(language, en: "Rawdah parchment & Nabawi emerald", id: "Krem Mushaf & zamrud Nabawi", nl: "Rawdah-perkament & Nabawi-smaragd", fr: "Parchemin Rawdah & émeraude Nabawi", de: "Rawdah-Pergament & Nabawi-Smaragd", zh: "圣寺羊皮纸与先知寺翡翠绿", ja: "ラウダの羊皮紙とナバウィ・エメラルド")
        case (.madinah, true):
            return L.m(language, en: "Sanctuary night & luminous jade", id: "Malam teduh & hijau giok", nl: "Heiligdomsnacht & lichtend jade", fr: "Nuit du sanctuaire & jade lumineux", de: "Heiligtumsnacht & leuchtende Jade", zh: "静谧圣夜与温润碧玉", ja: "聖域の夜と輝く翡翠")
        case (.linen, false):
            return L.m(language, en: "Artisanal cotton & warm terracotta", id: "Kertas katun hangat & terakota", nl: "Ambachtelijk katoen & warm terracotta", fr: "Coton artisanal & terre cuite chaude", de: "Handwerkliche Baumwolle & warmes Terrakotta", zh: "手作棉纸与暖调陶土", ja: "手漉きコットンと温かいテラコッタ")
        case (.linen, true):
            return L.m(language, en: "Velvet espresso & amber clay", id: "Espresso hangat & terakota lembut", nl: "Fluwelen espresso & amberklei", fr: "Espresso velouté & argile ambrée", de: "Samtiger Espresso & Amberton", zh: "丝绒浓咖与琥珀陶泥", ja: "ベルベットエスプレッソと琥珀色の粘土")
        case (.ink, false):
            return L.m(language, en: "Gallery monochrome & brass leaf", id: "Monokrom bersih & aksen emas", nl: "Galerie-monochroom & messingblad", fr: "Monochrome galerie & feuille de laiton", de: "Galerie-Monochrom & Messingblatt", zh: "画廊单色与黄铜金箔", ja: "ギャラリーモノクロームと真鍮箔")
        case (.ink, true):
            return L.m(language, en: "Pure matte carbon & crisp chalk", id: "Karbon matte & putih bersih", nl: "Zuiver mat carbon & helder krijt", fr: "Carbone mat pur & craie nette", de: "Reines Mattkarbon & klares Kreideweiß", zh: "纯粹哑光碳黑与清透粉白", ja: "純マットカーボンと鮮明なチョークホワイト")
        case (.sage, false):
            return L.m(language, en: "Eucalyptus mist & botanical jade", id: "Embun eukaliptus & hijau teduh", nl: "Eucalyptusnevel & botanisch jade", fr: "Brume d’eucalyptus & jade botanique", de: "Eukalyptusnebel & botanische Jade", zh: "尤加利薄雾与草木青玉", ja: "ユーカリの霧とボタニカルジェイド")
        case (.sage, true):
            return L.m(language, en: "Deep cypress & soft celadon", id: "Cemara malam & hijau lembut", nl: "Diepe cipres & zacht celadon", fr: "Cyprès profond & céladon doux", de: "Tiefe Zypresse & sanftes Seladon", zh: "深邃柏林与柔和青瓷", ja: "深い糸杉と柔らかな青磁")
        case (.mist, false):
            return L.m(language, en: "Morning sky & luminous cerulean", id: "Langit pagi & biru cerah", nl: "Ochtendhemel & helder ceruleum", fr: "Ciel du matin & céruléen lumineux", de: "Morgenhimmel & leuchtendes Coelinblau", zh: "晨曦晴空与澄澈天青", ja: "朝の空と澄んだセルリアン")
        case (.mist, true):
            return L.m(language, en: "Astral slate & glacier sky", id: "Langit malam & biru glasier", nl: "Astrale leisteen & gletsjerhemel", fr: "Ardoise astrale & ciel glacier", de: "Astralschiefer & Gletscherhimmel", zh: "星夜岩灰与冰川蓝", ja: "星夜のストレートと氷河の空")
        case (.dusk, false):
            return L.m(language, en: "Lavender horizon & velvet iris", id: "Ufuk lavender & ungu iris", nl: "Lavendelhorizon & fluwelen iris", fr: "Horizon lavande & iris velouté", de: "Lavendelhorizont & samtige Iris", zh: "薰衣草天际与丝绒鸢尾", ja: "ラベンダーの地平線とベルベットアイリス")
        case (.dusk, true):
            return L.m(language, en: "Twilight cosmos & soft amethyst", id: "Kosmos senja & ametis lembut", nl: "Schemerkosmos & zacht amethist", fr: "Cosmos crépusculaire & améthyste douce", de: "Dämmerungskosmos & sanfter Amethyst", zh: "暮色星空与柔光紫晶", ja: "黄昏の宇宙と柔らかなアメジスト")
        case (.dune, false):
            return L.m(language, en: "Golden Sahara & desert apricot", id: "Pasir keemasan & aprikot senja", nl: "Gouden Sahara & woestijnabrikoos", fr: "Sahara doré & abricot du désert", de: "Goldene Sahara & Wüstenaprikose", zh: "金色撒哈拉与沙漠杏黄", ja: "黄金のサハラと砂漠のアプリコット")
        case (.dune, true):
            return L.m(language, en: "Starlit desert & honey amber", id: "Gurun berbintang & madu amber", nl: "Sterrenwoestijn & honingamber", fr: "Désert étoilé & ambre miel", de: "Sternenwüste & Honigbernstein", zh: "星光大漠与蜂蜜琥珀", ja: "星明かりの砂漠とハニーアンバー")
        case (.jumuah, false):
            return L.m(language, en: "Rawdah sanctuary & sunlit brass", id: "Raudhah teduh & cahaya Jum'at", nl: "Rawdah-heiligdom & zonnig messing", fr: "Sanctuaire Rawdah & laiton ensoleillé", de: "Rawdah-Heiligtum & sonniges Messing", zh: "圣园静谧与主麻暖金", ja: "ラウダの聖域と金曜の陽光")
        case (.jumuah, true):
            return L.m(language, en: "Sanctuary Friday & luminous emerald", id: "Malam Jum'at & zamrud keemasan", nl: "Heiligdomsvrijdag & lichtend smaragd", fr: "Vendredi du sanctuaire & émeraude lumineuse", de: "Heiligtumsfreitag & leuchtender Smaragd", zh: "主麻静夜与流光翡翠", ja: "金曜の聖夜と輝くエメラルド")
        case (.ramadan, false):
            return L.m(language, en: "Warm parchment & dawn hilal gold", id: "Krem hangat & kilau fajar Ramadhan", nl: "Warm perkament & dageraadgoud", fr: "Parchemin chaud & or de l’aube", de: "Warmes Pergament & Morgengold", zh: "暖调羊皮纸与斋月晨金", ja: "温かな羊皮紙と夜明けの黄金")
        case (.ramadan, true):
            return L.m(language, en: "Midnight sapphire & quiet hilal gold", id: "Malam safir & teduh emas Ramadhan", nl: "Middernachtsaffier & sereen hilal-goud", fr: "Saphir de minuit & doux or du hilal", de: "Mitternachtssaphir & stilles Hilal-Gold", zh: "午夜蓝宝石与静谧新月金", ja: "真夜中のサファイアと静かな新月ゴールド")
        case (.eid, false):
            return L.m(language, en: "Pearl silk & festive champagne gold", id: "Sutra mutiara & cahaya hari raya", nl: "Parelzijde & feestelijk champagnegoud", fr: "Soie nacrée & or champagne festif", de: "Perlseide & festliches Champagnergold", zh: "珍珠丝绸与节日香槟金", ja: "パールシルクと祝祭のシャンパンゴールド")
        case (.eid, true):
            return L.m(language, en: "Royal emerald & celebratory gold", id: "Zamrud malam & kilau hari raya", nl: "Koninklijk smaragd & feestelijk goud", fr: "Émeraude royale & or de fête", de: "Königssmaragd & festliches Gold", zh: "皇家翡翠与盛典鎏金", ja: "ロイヤルエメラルドと祝祭のゴールド")
        }
    }

    static let essentialThemes: [QuranAppTheme] = [.ivory, .madinah, .linen, .ink]
    static let atmosphericThemes: [QuranAppTheme] = [.mist, .sage, .dusk, .dune]
    static let specialOccasionThemes: [QuranAppTheme] = [.jumuah, .ramadan, .eid]
    static let startPageQuickThemes: [QuranAppTheme] = [.ivory, .madinah, .mist, .jumuah, .dusk, .ramadan]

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
                lightCanvas: 0xF3F7F3, darkCanvas: 0x0A1411,
                lightGlow: Color(red: 0.12, green: 0.58, blue: 0.40).opacity(0.16),
                darkGlow: Color(red: 0.22, green: 0.78, blue: 0.56).opacity(0.19),
                lightGlow2: Color(red: 0.86, green: 0.68, blue: 0.24).opacity(0.13),
                darkGlow2: Color(red: 0.90, green: 0.72, blue: 0.30).opacity(0.15),
                lightCard: 0xFCFDFB, darkCard: 0x12211C,
                lightInset: 0xE3ECE4, darkInset: 0x1A2E27,
                lightInk: 0x14221C, darkInk: 0xECF5F0,
                lightSec: 0x52675D, darkSec: 0x99B4A7,
                lightBtn: 0x155E43, darkBtn: 0x58CF9E,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x081812),
                lightAccent: 0x166849, darkAccent: 0x5BD2A1,
                lightGold: 0xBA8924, darkGold: 0xECC870
            )

        case .ramadan:
            return Self.adaptive(
                lightCanvas: 0xF8F1E1, darkCanvas: 0x090F1D,
                lightGlow: Color(red: 0.88, green: 0.64, blue: 0.16).opacity(0.20),
                darkGlow: Color(red: 0.95, green: 0.74, blue: 0.28).opacity(0.22),
                lightGlow2: Color(red: 0.14, green: 0.34, blue: 0.68).opacity(0.11),
                darkGlow2: Color(red: 0.18, green: 0.38, blue: 0.82).opacity(0.20),
                lightCard: 0xFFFDF7, darkCard: 0x121B2E,
                lightInset: 0xECE1C9, darkInset: 0x1C2842,
                lightInk: 0x1A1E2B, darkInk: 0xF7F1E3,
                lightSec: 0x675D4B, darkSec: 0xA3AEC4,
                lightBtn: 0x182A4A, darkBtn: 0xF0C264,
                lightBtnText: Self.hexColor(0xFDF6E4), darkBtnText: Self.hexColor(0x0B1221),
                lightAccent: 0xA36D12, darkAccent: 0xF2C363,
                lightGold: 0xC88F1E, darkGold: 0xF5CC73
            )

        case .eid:
            return Self.adaptive(
                lightCanvas: 0xF8F6EE, darkCanvas: 0x0C1514,
                lightGlow: Color(red: 0.11, green: 0.42, blue: 0.35).opacity(0.16),
                darkGlow: Color(red: 0.95, green: 0.80, blue: 0.45).opacity(0.18),
                lightGlow2: Color(red: 0.78, green: 0.58, blue: 0.16).opacity(0.14),
                darkGlow2: Color(red: 0.22, green: 0.62, blue: 0.52).opacity(0.18),
                lightCard: 0xFFFDF8, darkCard: 0x142220,
                lightInset: 0xEAE6D7, darkInset: 0x1D2F2C,
                lightInk: 0x15221F, darkInk: 0xF5F2E8,
                lightSec: 0x56645F, darkSec: 0x9BB0A9,
                lightBtn: 0x1B6B5A, darkBtn: 0x68D6B4,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x091715),
                lightAccent: 0x1B6B5A, darkAccent: 0x68D6B4,
                lightGold: 0xC69328, darkGold: 0xF2CC74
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
