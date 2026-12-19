import SwiftUI
import UIKit
import CoreImage

// MARK: - Appearance Mode (Every Theme Has Both Light & Dark Editions!)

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

// MARK: - Pre-Blurred Photographic Atmospheric Backdrop Cache (Light & Dark Variants Per Theme!)

@MainActor
enum QuranScenicBackdropCache {
    static let skyImage: UIImage? = loadBundledJPEG("backdrop_sky")
    static let groveImage: UIImage? = loadBundledJPEG("backdrop_grove")
    static let auroraImage: UIImage? = loadBundledJPEG("backdrop_aurora")

    private static let sharedCIContext = CIContext(options: [.useSoftwareRenderer: false])
    private static var canvasCache: [String: UIImage] = [:]
    private static var thumbCache: [String: UIImage] = [:]

    static func canvasImage(for kind: QuranAppTheme.ScenicKind, isDark: Bool) -> UIImage? {
        let key = "\(kind.rawValue)-\(isDark ? "d" : "l")"
        if let cached = canvasCache[key] { return cached }
        let rendered = makePreBlurredAtmosphere(
            for: kind,
            isDark: isDark,
            targetSize: CGSize(width: 420, height: 780),
            radius: 22
        )
        if let rendered { canvasCache[key] = rendered }
        return rendered
    }

    static func previewThumb(for kind: QuranAppTheme.ScenicKind, isDark: Bool) -> UIImage? {
        let key = "\(kind.rawValue)-\(isDark ? "d" : "l")"
        if let cached = thumbCache[key] { return cached }
        let rendered = makePreBlurredAtmosphere(
            for: kind,
            isDark: isDark,
            targetSize: CGSize(width: 180, height: 100),
            radius: 7
        )
        if let rendered { thumbCache[key] = rendered }
        return rendered
    }

    static func veilColors(for kind: QuranAppTheme.ScenicKind, isDark: Bool) -> [Color] {
        if isDark {
            switch kind {
            case .sky: return [Color(red: 0.04, green: 0.08, blue: 0.14).opacity(0.56), Color(red: 0.03, green: 0.06, blue: 0.11).opacity(0.78)]
            case .rose: return [Color(red: 0.13, green: 0.04, blue: 0.09).opacity(0.56), Color(red: 0.09, green: 0.03, blue: 0.07).opacity(0.78)]
            case .amber: return [Color(red: 0.12, green: 0.06, blue: 0.03).opacity(0.56), Color(red: 0.08, green: 0.04, blue: 0.02).opacity(0.78)]
            case .forest: return [Color(red: 0.04, green: 0.09, blue: 0.07).opacity(0.54), Color(red: 0.03, green: 0.06, blue: 0.05).opacity(0.76)]
            case .ocean: return [Color(red: 0.02, green: 0.10, blue: 0.14).opacity(0.54), Color(red: 0.01, green: 0.06, blue: 0.10).opacity(0.76)]
            case .indigo: return [Color(red: 0.06, green: 0.05, blue: 0.16).opacity(0.54), Color(red: 0.04, green: 0.03, blue: 0.12).opacity(0.76)]
            }
        } else {
            switch kind {
            case .sky: return [Color(red: 0.90, green: 0.95, blue: 0.99).opacity(0.42), Color(red: 0.88, green: 0.93, blue: 0.98).opacity(0.62)]
            case .rose: return [Color(red: 0.99, green: 0.91, blue: 0.94).opacity(0.46), Color(red: 0.97, green: 0.87, blue: 0.90).opacity(0.66)]
            case .amber: return [Color(red: 0.99, green: 0.93, blue: 0.82).opacity(0.44), Color(red: 0.97, green: 0.87, blue: 0.74).opacity(0.66)]
            case .forest: return [Color(red: 0.88, green: 0.94, blue: 0.90).opacity(0.46), Color(red: 0.85, green: 0.91, blue: 0.87).opacity(0.68)]
            case .ocean: return [Color(red: 0.86, green: 0.95, blue: 0.96).opacity(0.46), Color(red: 0.83, green: 0.92, blue: 0.94).opacity(0.68)]
            case .indigo: return [Color(red: 0.90, green: 0.89, blue: 0.98).opacity(0.46), Color(red: 0.87, green: 0.86, blue: 0.96).opacity(0.68)]
            }
        }
    }

    private static func loadBundledJPEG(_ name: String) -> UIImage? {
        let candidates: [URL?] = [
            Bundle.main.url(forResource: name, withExtension: "jpg"),
            Bundle.main.url(forResource: name, withExtension: "jpg", subdirectory: "Backdrops")
        ]
        guard let url = candidates.compactMap({ $0 }).first,
              let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    private static func makePreBlurredAtmosphere(
        for kind: QuranAppTheme.ScenicKind,
        isDark: Bool,
        targetSize: CGSize,
        radius: Double
    ) -> UIImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2.0

        let basePhoto: UIImage? = {
            switch kind {
            case .sky, .rose, .amber: return skyImage ?? groveImage
            case .forest: return groveImage ?? skyImage
            case .ocean, .indigo: return auroraImage ?? groveImage
            }
        }()

        let composed = UIGraphicsImageRenderer(size: targetSize, format: format).image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: targetSize)

            drawAtmosphericGradient(in: cg, rect: rect, kind: kind, isDark: isDark)

            if let photo = basePhoto, photo.size.width > 0, photo.size.height > 0 {
                let scale = max(targetSize.width / photo.size.width, targetSize.height / photo.size.height)
                let drawW = photo.size.width * scale
                let drawH = photo.size.height * scale
                let drawRect = CGRect(
                    x: (targetSize.width - drawW) * 0.5,
                    y: (targetSize.height - drawH) * 0.5,
                    width: drawW,
                    height: drawH
                )
                let blend: CGBlendMode = isDark ? .screen : .softLight
                let alpha: CGFloat = {
                    if !isDark && kind == .sky { return 0.90 }
                    if isDark && kind == .forest { return 0.85 }
                    if isDark && kind == .indigo { return 0.72 }
                    return isDark ? 0.45 : 0.72
                }()
                let effectiveBlend: CGBlendMode = ((!isDark && kind == .sky) || (isDark && (kind == .forest || kind == .indigo))) ? .normal : blend
                photo.draw(in: drawRect, blendMode: effectiveBlend, alpha: alpha)
            }

            drawAtmosphericBlooms(in: cg, size: targetSize, kind: kind, isDark: isDark)
        }

        guard let ciInput = CIImage(image: composed),
              let filter = CIFilter(name: "CIGaussianBlur") else { return composed }
        filter.setValue(ciInput.clampedToExtent(), forKey: kCIInputImageKey)
        filter.setValue(radius, forKey: kCIInputRadiusKey)
        guard let output = filter.outputImage,
              let cgImg = sharedCIContext.createCGImage(output, from: ciInput.extent) else { return composed }
        return UIImage(cgImage: cgImg, scale: composed.scale, orientation: .up)
    }

    private static func drawAtmosphericGradient(in cg: CGContext, rect: CGRect, kind: QuranAppTheme.ScenicKind, isDark: Bool) {
        let colors: [UIColor]
        switch (kind, isDark) {
        case (.sky, false):
            colors = [UIColor(red: 0.46, green: 0.70, blue: 0.94, alpha: 1), UIColor(red: 0.84, green: 0.91, blue: 0.98, alpha: 1)]
        case (.sky, true):
            colors = [UIColor(red: 0.05, green: 0.13, blue: 0.24, alpha: 1), UIColor(red: 0.08, green: 0.18, blue: 0.30, alpha: 1), UIColor(red: 0.03, green: 0.07, blue: 0.14, alpha: 1)]
        case (.rose, false):
            colors = [UIColor(red: 0.95, green: 0.69, blue: 0.78, alpha: 1), UIColor(red: 0.99, green: 0.88, blue: 0.90, alpha: 1), UIColor(red: 0.94, green: 0.79, blue: 0.82, alpha: 1)]
        case (.rose, true):
            colors = [UIColor(red: 0.26, green: 0.07, blue: 0.15, alpha: 1), UIColor(red: 0.35, green: 0.11, blue: 0.20, alpha: 1), UIColor(red: 0.12, green: 0.03, blue: 0.08, alpha: 1)]
        case (.amber, false):
            colors = [UIColor(red: 0.96, green: 0.71, blue: 0.39, alpha: 1), UIColor(red: 0.99, green: 0.86, blue: 0.66, alpha: 1), UIColor(red: 0.92, green: 0.70, blue: 0.47, alpha: 1)]
        case (.amber, true):
            colors = [UIColor(red: 0.22, green: 0.10, blue: 0.04, alpha: 1), UIColor(red: 0.30, green: 0.14, blue: 0.05, alpha: 1), UIColor(red: 0.10, green: 0.04, blue: 0.02, alpha: 1)]
        case (.forest, false):
            colors = [UIColor(red: 0.62, green: 0.79, blue: 0.68, alpha: 1), UIColor(red: 0.85, green: 0.91, blue: 0.86, alpha: 1), UIColor(red: 0.68, green: 0.81, blue: 0.72, alpha: 1)]
        case (.forest, true):
            colors = [UIColor(red: 0.05, green: 0.14, blue: 0.10, alpha: 1), UIColor(red: 0.10, green: 0.22, blue: 0.15, alpha: 1), UIColor(red: 0.03, green: 0.07, blue: 0.05, alpha: 1)]
        case (.ocean, false):
            colors = [UIColor(red: 0.56, green: 0.84, blue: 0.88, alpha: 1), UIColor(red: 0.84, green: 0.94, blue: 0.96, alpha: 1), UIColor(red: 0.64, green: 0.86, blue: 0.90, alpha: 1)]
        case (.ocean, true):
            colors = [UIColor(red: 0.02, green: 0.18, blue: 0.26, alpha: 1), UIColor(red: 0.04, green: 0.29, blue: 0.37, alpha: 1), UIColor(red: 0.01, green: 0.09, blue: 0.14, alpha: 1)]
        case (.indigo, false):
            colors = [UIColor(red: 0.68, green: 0.66, blue: 0.94, alpha: 1), UIColor(red: 0.88, green: 0.87, blue: 0.98, alpha: 1), UIColor(red: 0.74, green: 0.72, blue: 0.95, alpha: 1)]
        case (.indigo, true):
            colors = [UIColor(red: 0.08, green: 0.07, blue: 0.24, alpha: 1), UIColor(red: 0.15, green: 0.12, blue: 0.36, alpha: 1), UIColor(red: 0.05, green: 0.05, blue: 0.16, alpha: 1)]
        }
        let space = CGColorSpaceCreateDeviceRGB()
        if let grad = CGGradient(colorsSpace: space, colors: colors.map(\.cgColor) as CFArray, locations: nil) {
            cg.drawLinearGradient(grad, start: CGPoint(x: rect.minX, y: rect.minY), end: CGPoint(x: rect.maxX * 0.7, y: rect.maxY), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
    }

    private static func drawAtmosphericBlooms(in cg: CGContext, size: CGSize, kind: QuranAppTheme.ScenicKind, isDark: Bool) {
        let bloomColor: UIColor = {
            switch (kind, isDark) {
            case (.sky, false): return UIColor.white.withAlphaComponent(0.35)
            case (.sky, true): return UIColor(red: 0.32, green: 0.60, blue: 0.96, alpha: 0.32)
            case (.rose, false): return UIColor(red: 1.0, green: 0.62, blue: 0.74, alpha: 0.50)
            case (.rose, true): return UIColor(red: 0.90, green: 0.36, blue: 0.54, alpha: 0.42)
            case (.amber, false): return UIColor(red: 1.0, green: 0.78, blue: 0.38, alpha: 0.64)
            case (.amber, true): return UIColor(red: 0.96, green: 0.54, blue: 0.20, alpha: 0.38)
            case (.forest, false): return UIColor(red: 0.46, green: 0.72, blue: 0.54, alpha: 0.34)
            case (.forest, true): return UIColor(red: 0.44, green: 0.74, blue: 0.56, alpha: 0.30)
            case (.ocean, false): return UIColor(red: 0.24, green: 0.78, blue: 0.86, alpha: 0.34)
            case (.ocean, true): return UIColor(red: 0.14, green: 0.82, blue: 0.88, alpha: 0.40)
            case (.indigo, false): return UIColor(red: 0.56, green: 0.48, blue: 0.96, alpha: 0.32)
            case (.indigo, true): return UIColor(red: 0.56, green: 0.42, blue: 1.0, alpha: 0.46)
            }
        }()
        let space = CGColorSpaceCreateDeviceRGB()
        let colors = [bloomColor.cgColor, bloomColor.withAlphaComponent(0).cgColor] as CFArray
        if let grad = CGGradient(colorsSpace: space, colors: colors, locations: [0.0, 1.0]) {
            cg.drawRadialGradient(
                grad,
                startCenter: CGPoint(x: size.width * 0.65, y: size.height * 0.22),
                startRadius: 0,
                endCenter: CGPoint(x: size.width * 0.65, y: size.height * 0.22),
                endRadius: size.width * 0.76,
                options: []
            )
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

    /// Concentric floating bottom margin hugging the iPhone Home Indicator & rounded display corners.
    static var dockBottomMargin: CGFloat {
        rawBottomSafeInset > 0 ? max(16.0, rawBottomSafeInset - 14.0) : 12.0
    }

    static var dockHorizontalMargin: CGFloat {
        rawBottomSafeInset > 0 ? 18.0 : 14.0
    }

    static let tabDockHeight: CGFloat = 56.0
    static let tabDockMinOrbSize: CGFloat = 52.0

    /// Exact clearance inside a ScrollView (which already includes rawBottomSafeInset) so pages never end with a huge empty gap.
    static func scrollBottomPadding(hasAudio: Bool) -> CGFloat {
        let safe = rawBottomSafeInset
        let dockTopFromBottom = dockBottomMargin + tabDockHeight
        let dockOverhang = max(0, dockTopFromBottom - safe)
        let audioStack: CGFloat = hasAudio ? 62.0 : 0.0
        return dockOverhang + audioStack + 16.0
    }

    /// Compact bottom clearance for Reader views without the tab dock.
    static func readerBottomPadding(hasAudio: Bool, hasMushafBar: Bool) -> CGFloat {
        let safe = rawBottomSafeInset
        if hasAudio && hasMushafBar { return max(112, 128 - safe + 16) }
        if hasAudio { return max(78, 86 - safe + 16) }
        if hasMushafBar { return max(54, 62 - safe + 16) }
        return max(20, 28 - safe + 12)
    }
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

// MARK: - 8 Distinct Color Worlds (EACH Supports Both Light AND Dark Mode!)

enum QuranAppTheme: String, CaseIterable, Identifiable, Codable, Sendable {
    case minimal
    case parchment
    case sky
    case rose
    case amber
    case forest
    case ocean
    case indigo

    static let storageKey = "alquran.selectedTheme.v3"
    var id: String { rawValue }

    enum ScenicKind: String, Hashable, Sendable {
        case sky
        case rose
        case amber
        case forest
        case ocean
        case indigo
    }

    var scenicKind: ScenicKind? {
        switch self {
        case .sky: return .sky
        case .rose: return .rose
        case .amber: return .amber
        case .forest: return .forest
        case .ocean: return .ocean
        case .indigo: return .indigo
        default: return nil
        }
    }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.minimal, .english): return "Minimal"
        case (.minimal, .indonesian): return "Minimal"
        case (.parchment, .english): return "Parchment"
        case (.parchment, .indonesian): return "Mushaf"
        case (.sky, .english): return "Sky"
        case (.sky, .indonesian): return "Langit"
        case (.rose, .english): return "Rose"
        case (.rose, .indonesian): return "Mawar"
        case (.amber, .english): return "Amber"
        case (.amber, .indonesian): return "Senja"
        case (.forest, .english): return "Forest"
        case (.forest, .indonesian): return "Hutan"
        case (.ocean, .english): return "Ocean"
        case (.ocean, .indonesian): return "Samudra"
        case (.indigo, .english): return "Indigo"
        case (.indigo, .indonesian): return "Indigo"
        }
    }

    func subtitle(for language: AppLanguage, isDark: Bool) -> String {
        switch (self, isDark, language) {
        case (.minimal, false, .english): return "Gallery white & charcoal"
        case (.minimal, false, .indonesian): return "Putih bersih & arang"
        case (.minimal, true, .english): return "Pure OLED black & ivory"
        case (.minimal, true, .indonesian): return "Hitam OLED & gading"
        case (.parchment, false, .english): return "Warm sepia cream paper"
        case (.parchment, false, .indonesian): return "Krem kertas hangat"
        case (.parchment, true, .english): return "Roasted espresso & sand"
        case (.parchment, true, .indonesian): return "Espresso gelap hangat"
        case (.sky, false, .english): return "Airy morning cloud light"
        case (.sky, false, .indonesian): return "Awan biru pagi cerah"
        case (.sky, true, .english): return "Deep twilight sky blue"
        case (.sky, true, .indonesian): return "Biru langit senja"
        case (.rose, false, .english): return "Blush sunrise mist"
        case (.rose, false, .indonesian): return "Fajar merah muda lembut"
        case (.rose, true, .english): return "Deep velvet plum"
        case (.rose, true, .indonesian): return "Plum beludru gelap"
        case (.amber, false, .english): return "Golden honey sunlight"
        case (.amber, false, .indonesian): return "Bias emas hangat"
        case (.amber, true, .english): return "Dark bronze & ember"
        case (.amber, true, .indonesian): return "Perunggu hangat gelap"
        case (.forest, false, .english): return "Botanical sage mist"
        case (.forest, false, .indonesian): return "Sage teduh sejuk"
        case (.forest, true, .english): return "Misty pine dusk"
        case (.forest, true, .indonesian): return "Kabut hutan pinus"
        case (.ocean, false, .english): return "Crisp coastal aqua"
        case (.ocean, false, .indonesian): return "Pirus pantai jernih"
        case (.ocean, true, .english): return "Deep Pacific teal"
        case (.ocean, true, .indonesian): return "Biru laut dalam"
        case (.indigo, false, .english): return "Soft periwinkle calm"
        case (.indigo, false, .indonesian): return "Lavender pagi tenang"
        case (.indigo, true, .english): return "Polar aurora night"
        case (.indigo, true, .indonesian): return "Malam aurora indigo"
        }
    }

    static let essentialThemes: [QuranAppTheme] = [.minimal, .parchment]
    static let atmosphericThemes: [QuranAppTheme] = [.sky, .rose, .amber, .forest, .ocean, .indigo]
    static let startPageQuickThemes: [QuranAppTheme] = [.minimal, .parchment, .sky, .forest]

    static var persisted: QuranAppTheme {
        guard let raw = UserDefaults.standard.string(forKey: storageKey),
              let parsed = QuranAppTheme(rawValue: raw) else {
            return .minimal
        }
        return parsed
    }

    /// Adaptive tokens that automatically respond to System, Light, AND Dark!
    var tokens: QuranThemeTokens {
        switch self {
        case .minimal:
            return Self.adaptive(
                lightCanvas: 0xF6F6F3, darkCanvas: 0x000000,
                lightGlow: Color.gray.opacity(0.10), darkGlow: Color.white.opacity(0.06),
                lightCard: 0xFFFFFF, darkCard: 0x111114,
                lightInset: 0xECECE8, darkInset: 0x1D1D22,
                lightInk: 0x111213, darkInk: 0xF5F5F5,
                lightSec: 0x5E5E62, darkSec: 0x9B9BA2,
                lightBtn: 0x141416, darkBtn: 0xF2F2F3,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x0A0A0C),
                lightAccent: 0x1B3B28, darkAccent: 0xB8D8C2,
                lightGold: 0xA6813B, darkGold: 0xDFBE78
            )
        case .parchment:
            return Self.adaptive(
                lightCanvas: 0xF1E4CD, darkCanvas: 0x18110C,
                lightGlow: Color(red: 0.84, green: 0.66, blue: 0.36).opacity(0.26), darkGlow: Color(red: 0.80, green: 0.56, blue: 0.30).opacity(0.18),
                lightCard: 0xFCF5E8, darkCard: 0x241A13,
                lightInset: 0xE5D3B3, darkInset: 0x33251B,
                lightInk: 0x2B1E10, darkInk: 0xF6EEE4,
                lightSec: 0x70583B, darkSec: 0xBDA38B,
                lightBtn: 0x4E3317, darkBtn: 0xE6B985,
                lightBtnText: .white, darkBtnText: Self.hexColor(0x1C1108),
                lightAccent: 0x613E18, darkAccent: 0xE6B985,
                lightGold: 0xB07A22, darkGold: 0xE6BE76
            )
        case .sky:
            return Self.adaptiveScenic(
                lightCanvas: 0xCCE0F5, darkCanvas: 0x0A1626,
                lightGlow: Color.white.opacity(0.32), darkGlow: Color(red: 0.34, green: 0.62, blue: 0.96).opacity(0.20),
                lightCard: UIColor.white.withAlphaComponent(0.76), darkCard: UIColor(red: 0.08, green: 0.16, blue: 0.26, alpha: 0.76),
                lightInset: UIColor(red: 0.82, green: 0.89, blue: 0.97, alpha: 0.76), darkInset: UIColor.white.withAlphaComponent(0.10),
                lightInk: 0x0D1F38, darkInk: 0xEDF4FC,
                lightSec: 0x415B78, darkSec: 0x94B0CF,
                lightBtn: 0x16467A, darkBtn: 0xA8CEFA,
                darkBtnText: Self.hexColor(0x09182B),
                lightAccent: 0x1C5BA1, darkAccent: 0x7CB4FA,
                lightGold: 0x9E7830, darkGold: 0xE2C482
            )
        case .rose:
            return Self.adaptiveScenic(
                lightCanvas: 0xF5D9E1, darkCanvas: 0x1E0812,
                lightGlow: Color(red: 0.96, green: 0.62, blue: 0.74).opacity(0.26), darkGlow: Color(red: 0.86, green: 0.34, blue: 0.52).opacity(0.22),
                lightCard: UIColor(red: 1, green: 0.975, blue: 0.985, alpha: 0.78), darkCard: UIColor(red: 0.21, green: 0.08, blue: 0.14, alpha: 0.76),
                lightInset: UIColor(red: 0.93, green: 0.82, blue: 0.86, alpha: 0.76), darkInset: UIColor.white.withAlphaComponent(0.10),
                lightInk: 0x30111E, darkInk: 0xFAF0F4,
                lightSec: 0x784A5D, darkSec: 0xC99FB0,
                lightBtn: 0x7F294A, darkBtn: 0xF2B5CA,
                darkBtnText: Self.hexColor(0x280A17),
                lightAccent: 0xA83661, darkAccent: 0xEE92B2,
                lightGold: 0xA9723B, darkGold: 0xE8C288
            )
        case .amber:
            return Self.adaptiveScenic(
                lightCanvas: 0xF4DAB5, darkCanvas: 0x1C0E06,
                lightGlow: Color(red: 0.98, green: 0.68, blue: 0.30).opacity(0.28), darkGlow: Color(red: 0.96, green: 0.52, blue: 0.20).opacity(0.22),
                lightCard: UIColor(red: 1, green: 0.976, blue: 0.935, alpha: 0.78), darkCard: UIColor(red: 0.19, green: 0.11, blue: 0.06, alpha: 0.76),
                lightInset: UIColor(red: 0.91, green: 0.80, blue: 0.64, alpha: 0.74), darkInset: UIColor.white.withAlphaComponent(0.10),
                lightInk: 0x2C1706, darkInk: 0xFBF2E8,
                lightSec: 0x754D28, darkSec: 0xCBA686,
                lightBtn: 0x8A4610, darkBtn: 0xF4BE80,
                darkBtnText: Self.hexColor(0x241205),
                lightAccent: 0xB35A12, darkAccent: 0xF0A65A,
                lightGold: 0xA66E12, darkGold: 0xE9C37B
            )
        case .forest:
            return Self.adaptiveScenic(
                lightCanvas: 0xD3E3D7, darkCanvas: 0x0A1511,
                lightGlow: Color(red: 0.44, green: 0.68, blue: 0.52).opacity(0.24), darkGlow: Color(red: 0.36, green: 0.68, blue: 0.52).opacity(0.20),
                lightCard: UIColor(red: 0.97, green: 0.99, blue: 0.975, alpha: 0.78), darkCard: UIColor(red: 0.08, green: 0.15, blue: 0.12, alpha: 0.76),
                lightInset: UIColor(red: 0.78, green: 0.86, blue: 0.80, alpha: 0.76), darkInset: UIColor.white.withAlphaComponent(0.10),
                lightInk: 0x0E2416, darkInk: 0xECF5EF,
                lightSec: 0x41614B, darkSec: 0x97B6A2,
                lightBtn: 0x1D5433, darkBtn: 0xB4E2C4,
                darkBtnText: Self.hexColor(0x0A1911),
                lightAccent: 0x246B40, darkAccent: 0x7FD19E,
                lightGold: 0x96752B, darkGold: 0xDFC17C
            )
        case .ocean:
            return Self.adaptiveScenic(
                lightCanvas: 0xCBE7EC, darkCanvas: 0x041720,
                lightGlow: Color(red: 0.22, green: 0.76, blue: 0.84).opacity(0.22), darkGlow: Color(red: 0.14, green: 0.78, blue: 0.86).opacity(0.22),
                lightCard: UIColor(red: 0.96, green: 0.99, blue: 0.995, alpha: 0.78), darkCard: UIColor(red: 0.05, green: 0.16, blue: 0.22, alpha: 0.76),
                lightInset: UIColor(red: 0.76, green: 0.88, blue: 0.91, alpha: 0.76), darkInset: UIColor.white.withAlphaComponent(0.10),
                lightInk: 0x08262F, darkInk: 0xEAF7FA,
                lightSec: 0x39616E, darkSec: 0x88B9C6,
                lightBtn: 0x0E5A6C, darkBtn: 0x9CE8F2,
                darkBtnText: Self.hexColor(0x041821),
                lightAccent: 0x12738A, darkAccent: 0x52D6E6,
                lightGold: 0x9B7B32, darkGold: 0xE0C684
            )
        case .indigo:
            return Self.adaptiveScenic(
                lightCanvas: 0xDBD9F4, darkCanvas: 0x0E0C24,
                lightGlow: Color(red: 0.56, green: 0.48, blue: 0.96).opacity(0.22), darkGlow: Color(red: 0.56, green: 0.42, blue: 1.0).opacity(0.24),
                lightCard: UIColor(red: 0.98, green: 0.98, blue: 1.0, alpha: 0.78), darkCard: UIColor(red: 0.11, green: 0.10, blue: 0.24, alpha: 0.76),
                lightInset: UIColor(red: 0.84, green: 0.83, blue: 0.94, alpha: 0.76), darkInset: UIColor.white.withAlphaComponent(0.10),
                lightInk: 0x17143A, darkInk: 0xF1EFFE,
                lightSec: 0x4E4A7D, darkSec: 0xA49FD1,
                lightBtn: 0x423699, darkBtn: 0xC6B8FF,
                darkBtnText: Self.hexColor(0x130D2E),
                lightAccent: 0x5445C2, darkAccent: 0xA892FF,
                lightGold: 0x2F8578, darkGold: 0x7DE3C7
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
            elevatedSurface: dyn(lightCard, darkCard, lightAlpha: 0.92, darkAlpha: 0.90),
            insetSurface: dyn(lightInset, darkInset, lightAlpha: 0.88, darkAlpha: 0.88),
            subtleFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.09) : UIColor.black.withAlphaComponent(0.055) }),
            closeButtonFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.15) : UIColor.black.withAlphaComponent(0.075) }),
            hairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.11) : UIColor.black.withAlphaComponent(0.08) }),
            strongHairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.20) : UIColor.black.withAlphaComponent(0.15) }),
            primaryInk: dyn(lightInk, darkInk),
            secondaryInk: dyn(lightSec, darkSec),
            primaryButtonFill: dyn(lightBtn, darkBtn),
            primaryButtonLabel: dynColor(lightBtnText, darkBtnText),
            accent: dyn(lightAccent, darkAccent),
            softGold: dyn(lightGold, darkGold)
        )
    }

    private static func adaptiveScenic(
        lightCanvas: UInt32, darkCanvas: UInt32,
        lightGlow: Color, darkGlow: Color,
        lightCard: UIColor, darkCard: UIColor,
        lightInset: UIColor, darkInset: UIColor,
        lightInk: UInt32, darkInk: UInt32,
        lightSec: UInt32, darkSec: UInt32,
        lightBtn: UInt32, darkBtn: UInt32,
        darkBtnText: Color,
        lightAccent: UInt32, darkAccent: UInt32,
        lightGold: UInt32, darkGold: UInt32
    ) -> QuranThemeTokens {
        QuranThemeTokens(
            canvas: dyn(lightCanvas, darkCanvas),
            ambientGlow: dynColor(lightGlow, darkGlow),
            elevatedSurface: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? darkCard : lightCard }),
            insetSurface: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? darkInset : lightInset }),
            subtleFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.09) : uiHex(lightInk).withAlphaComponent(0.075) }),
            closeButtonFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.16) : UIColor.white.withAlphaComponent(0.80) }),
            hairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.12) : uiHex(lightInk).withAlphaComponent(0.10) }),
            strongHairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.22) : uiHex(lightInk).withAlphaComponent(0.19) }),
            primaryInk: dyn(lightInk, darkInk),
            secondaryInk: dyn(lightSec, darkSec),
            primaryButtonFill: dyn(lightBtn, darkBtn),
            primaryButtonLabel: dynColor(.white, darkBtnText),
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

    /// Concrete preview tokens for a specific mode (used in Theme Atelier swatch cards!).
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
    static let defaultValue: QuranAppTheme = .minimal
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
