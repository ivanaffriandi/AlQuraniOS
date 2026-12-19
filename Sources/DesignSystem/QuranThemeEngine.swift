import SwiftUI
import UIKit
import CoreImage

// MARK: - Procedural Soft-Diffused Scenic Backdrop Cache (Zero Heavy Assets, Zero Live Blur Overhead)

@MainActor
enum QuranScenicBackdropCache {
    private static let sharedCIContext = CIContext(options: [.useSoftwareRenderer: false])
    private static var canvasCache: [QuranAppTheme.ScenicKind: UIImage] = [:]
    private static var thumbCache: [QuranAppTheme.ScenicKind: UIImage] = [:]

    static func canvasImage(for kind: QuranAppTheme.ScenicKind) -> UIImage? {
        if let cached = canvasCache[kind] {
            return cached
        }
        let rendered = makePreBlurredAtmosphere(
            for: kind,
            targetSize: CGSize(width: 360, height: 640),
            radius: 28
        )
        if let rendered {
            canvasCache[kind] = rendered
        }
        return rendered
    }

    static func previewThumb(for kind: QuranAppTheme.ScenicKind) -> UIImage? {
        if let cached = thumbCache[kind] {
            return cached
        }
        let rendered = makePreBlurredAtmosphere(
            for: kind,
            targetSize: CGSize(width: 160, height: 88),
            radius: 9
        )
        if let rendered {
            thumbCache[kind] = rendered
        }
        return rendered
    }

    static func veilColors(for kind: QuranAppTheme.ScenicKind) -> [Color] {
        switch kind {
        case .skyMist:
            return [
                Color(red: 0.94, green: 0.96, blue: 0.99).opacity(0.56),
                Color(red: 0.93, green: 0.95, blue: 0.98).opacity(0.72)
            ]
        case .groveDusk:
            return [
                Color(red: 0.05, green: 0.08, blue: 0.07).opacity(0.62),
                Color(red: 0.05, green: 0.07, blue: 0.07).opacity(0.78)
            ]
        case .goldenHour:
            return [
                Color(red: 0.99, green: 0.95, blue: 0.89).opacity(0.52),
                Color(red: 0.97, green: 0.91, blue: 0.84).opacity(0.70)
            ]
        case .auroraNight:
            return [
                Color(red: 0.04, green: 0.07, blue: 0.13).opacity(0.60),
                Color(red: 0.04, green: 0.06, blue: 0.10).opacity(0.78)
            ]
        case .roseDawn:
            return [
                Color(red: 0.99, green: 0.93, blue: 0.95).opacity(0.54),
                Color(red: 0.97, green: 0.90, blue: 0.92).opacity(0.72)
            ]
        case .oceanicAbyss:
            return [
                Color(red: 0.03, green: 0.09, blue: 0.12).opacity(0.60),
                Color(red: 0.02, green: 0.06, blue: 0.09).opacity(0.78)
            ]
        case .alpineFog:
            return [
                Color(red: 0.92, green: 0.95, blue: 0.94).opacity(0.54),
                Color(red: 0.89, green: 0.93, blue: 0.92).opacity(0.72)
            ]
        }
    }

    private static func makePreBlurredAtmosphere(
        for kind: QuranAppTheme.ScenicKind,
        targetSize: CGSize,
        radius: Double
    ) -> UIImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2.0

        let composed = UIGraphicsImageRenderer(size: targetSize, format: format).image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: targetSize)
            drawAtmosphericGradient(in: cg, rect: rect, kind: kind)
            drawAtmosphericBlooms(in: cg, size: targetSize, kind: kind)
        }

        guard let ciInput = CIImage(image: composed),
              let filter = CIFilter(name: "CIGaussianBlur") else {
            return composed
        }
        let clamped = ciInput.clampedToExtent()
        filter.setValue(clamped, forKey: kCIInputImageKey)
        filter.setValue(radius, forKey: kCIInputRadiusKey)
        guard let output = filter.outputImage,
              let cgImg = sharedCIContext.createCGImage(output, from: ciInput.extent) else {
            return composed
        }
        return UIImage(cgImage: cgImg, scale: composed.scale, orientation: .up)
    }

    private static func drawAtmosphericGradient(
        in cg: CGContext,
        rect: CGRect,
        kind: QuranAppTheme.ScenicKind
    ) {
        let colors: [UIColor]
        switch kind {
        case .skyMist:
            colors = [
                UIColor(red: 0.72, green: 0.83, blue: 0.95, alpha: 1),
                UIColor(red: 0.88, green: 0.92, blue: 0.97, alpha: 1)
            ]
        case .groveDusk:
            colors = [
                UIColor(red: 0.05, green: 0.12, blue: 0.09, alpha: 1),
                UIColor(red: 0.09, green: 0.18, blue: 0.14, alpha: 1),
                UIColor(red: 0.04, green: 0.07, blue: 0.06, alpha: 1)
            ]
        case .goldenHour:
            colors = [
                UIColor(red: 0.97, green: 0.82, blue: 0.65, alpha: 1),
                UIColor(red: 0.99, green: 0.91, blue: 0.81, alpha: 1),
                UIColor(red: 0.94, green: 0.86, blue: 0.78, alpha: 1)
            ]
        case .auroraNight:
            colors = [
                UIColor(red: 0.04, green: 0.07, blue: 0.15, alpha: 1),
                UIColor(red: 0.08, green: 0.22, blue: 0.24, alpha: 1),
                UIColor(red: 0.09, green: 0.09, blue: 0.19, alpha: 1)
            ]
        case .roseDawn:
            colors = [
                UIColor(red: 0.94, green: 0.79, blue: 0.84, alpha: 1),
                UIColor(red: 0.98, green: 0.90, blue: 0.91, alpha: 1),
                UIColor(red: 0.95, green: 0.89, blue: 0.87, alpha: 1)
            ]
        case .oceanicAbyss:
            colors = [
                UIColor(red: 0.03, green: 0.12, blue: 0.17, alpha: 1),
                UIColor(red: 0.06, green: 0.22, blue: 0.27, alpha: 1),
                UIColor(red: 0.02, green: 0.07, blue: 0.11, alpha: 1)
            ]
        case .alpineFog:
            colors = [
                UIColor(red: 0.74, green: 0.83, blue: 0.82, alpha: 1),
                UIColor(red: 0.88, green: 0.92, blue: 0.91, alpha: 1),
                UIColor(red: 0.81, green: 0.86, blue: 0.85, alpha: 1)
            ]
        }
        let space = CGColorSpaceCreateDeviceRGB()
        let cgColors = colors.map(\.cgColor) as CFArray
        if let grad = CGGradient(colorsSpace: space, colors: cgColors, locations: nil) {
            cg.drawLinearGradient(
                grad,
                start: CGPoint(x: rect.minX, y: rect.minY),
                end: CGPoint(x: rect.maxX * 0.65, y: rect.maxY),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }
    }

    private static func drawAtmosphericBlooms(
        in cg: CGContext,
        size: CGSize,
        kind: QuranAppTheme.ScenicKind
    ) {
        let blooms: [(center: CGPoint, radius: CGFloat, color: UIColor)]
        switch kind {
        case .skyMist:
            blooms = [
                (CGPoint(x: size.width * 0.72, y: size.height * 0.20), size.width * 0.65, UIColor.white.withAlphaComponent(0.38)),
                (CGPoint(x: size.width * 0.22, y: size.height * 0.72), size.width * 0.62, UIColor(red: 0.56, green: 0.74, blue: 0.94, alpha: 0.28))
            ]
        case .groveDusk:
            blooms = [
                (CGPoint(x: size.width * 0.28, y: size.height * 0.26), size.width * 0.68, UIColor(red: 0.34, green: 0.64, blue: 0.49, alpha: 0.30)),
                (CGPoint(x: size.width * 0.78, y: size.height * 0.72), size.width * 0.60, UIColor(red: 0.24, green: 0.44, blue: 0.35, alpha: 0.22))
            ]
        case .goldenHour:
            blooms = [
                (CGPoint(x: size.width * 0.68, y: size.height * 0.22), size.width * 0.75, UIColor(red: 1.0, green: 0.78, blue: 0.48, alpha: 0.60)),
                (CGPoint(x: size.width * 0.22, y: size.height * 0.74), size.width * 0.72, UIColor(red: 0.94, green: 0.64, blue: 0.52, alpha: 0.38))
            ]
        case .auroraNight:
            blooms = [
                (CGPoint(x: size.width * 0.30, y: size.height * 0.24), size.width * 0.72, UIColor(red: 0.24, green: 0.85, blue: 0.64, alpha: 0.40)),
                (CGPoint(x: size.width * 0.76, y: size.height * 0.66), size.width * 0.68, UIColor(red: 0.46, green: 0.38, blue: 0.92, alpha: 0.34))
            ]
        case .roseDawn:
            blooms = [
                (CGPoint(x: size.width * 0.34, y: size.height * 0.24), size.width * 0.74, UIColor(red: 1.0, green: 0.74, blue: 0.82, alpha: 0.50)),
                (CGPoint(x: size.width * 0.76, y: size.height * 0.70), size.width * 0.68, UIColor(red: 0.98, green: 0.86, blue: 0.72, alpha: 0.42))
            ]
        case .oceanicAbyss:
            blooms = [
                (CGPoint(x: size.width * 0.66, y: size.height * 0.26), size.width * 0.74, UIColor(red: 0.20, green: 0.72, blue: 0.78, alpha: 0.36)),
                (CGPoint(x: size.width * 0.24, y: size.height * 0.74), size.width * 0.70, UIColor(red: 0.14, green: 0.42, blue: 0.68, alpha: 0.32))
            ]
        case .alpineFog:
            blooms = [
                (CGPoint(x: size.width * 0.28, y: size.height * 0.20), size.width * 0.72, UIColor(red: 0.96, green: 0.99, blue: 0.98, alpha: 0.52)),
                (CGPoint(x: size.width * 0.74, y: size.height * 0.72), size.width * 0.68, UIColor(red: 0.52, green: 0.68, blue: 0.64, alpha: 0.36))
            ]
        }

        let space = CGColorSpaceCreateDeviceRGB()
        for bloom in blooms {
            let colors = [bloom.color.cgColor, bloom.color.withAlphaComponent(0).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: space, colors: colors, locations: [0.0, 1.0]) {
                cg.drawRadialGradient(
                    grad,
                    startCenter: bloom.center,
                    startRadius: 0,
                    endCenter: bloom.center,
                    endRadius: bloom.radius,
                    options: []
                )
            }
        }
    }
}

// MARK: - Device Concentric Screen Metrics (Matches Physical iPhone Bezel Curvature)

@MainActor
enum QuranDeviceMetrics {
    static var drawerOuterGap: CGFloat {
        rawBottomSafeInset > 0 ? 9.0 : 8.0
    }

    static var displayCornerRadius: CGFloat {
        guard rawBottomSafeInset > 0 else { return 28.0 }
        let width = round(min(screenBounds.width, screenBounds.height))
        let topSafe = topSafeInset

        switch width {
        case 402, 420, 440:
            // iPhone 16 Pro / 16 Pro Max / 17 / 17 Air / 17 Pro / 17 Pro Max
            return 62.0
        case 393, 430:
            // iPhone 14 Pro / 15 / 16 series
            return 55.0
        case 428:
            return 53.33
        case 390:
            return 47.33
        case 414:
            return screenScale <= 2.1 ? 41.5 : 39.0
        case 375:
            return topSafe >= 50 ? 44.0 : 39.0
        default:
            return width >= 400 ? 62.0 : 55.0
        }
    }

    static var drawerCornerRadius: CGFloat {
        guard rawBottomSafeInset > 0 else { return 20.0 }
        return max(26.0, displayCornerRadius - drawerOuterGap)
    }

    static var screenBounds: CGRect {
        (UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.screen.bounds) ?? CGRect(x: 0, y: 0, width: 393, height: 852)
    }

    private static var screenScale: CGFloat {
        (UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.screen.scale) ?? 3.0
    }

    static var topSafeInset: CGFloat {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first
        let window = scene?.windows.first(where: \.isKeyWindow) ?? scene?.windows.first
        return max(20, window?.safeAreaInsets.top ?? 59)
    }

    private static var rawBottomSafeInset: CGFloat {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first
        let window = scene?.windows.first(where: \.isKeyWindow) ?? scene?.windows.first
        return window?.safeAreaInsets.bottom ?? 34
    }

    static var bottomSafeInset: CGFloat {
        max(20, rawBottomSafeInset)
    }
}

// MARK: - Theme Tokens & Environment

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

// MARK: - 18 Eye-Soothing Editorial Themes (Adapted from noonios for Long Quran Reading)

enum QuranAppTheme: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case alabaster
    case mushafPaper
    case celadon
    case terracotta
    case obsidian
    case graphite
    case espresso
    case pineForest
    case midnight
    case merlot
    case skyMist
    case groveDusk
    case goldenHour
    case aurora
    case roseDawn
    case oceanic
    case alpine

    static let storageKey = "alquran.selectedTheme"

    var id: String { rawValue }

    enum ScenicKind: String, Hashable, Sendable {
        case skyMist
        case groveDusk
        case goldenHour
        case auroraNight
        case roseDawn
        case oceanicAbyss
        case alpineFog
    }

    var scenicKind: ScenicKind? {
        switch self {
        case .skyMist: return .skyMist
        case .groveDusk: return .groveDusk
        case .goldenHour: return .goldenHour
        case .aurora: return .auroraNight
        case .roseDawn: return .roseDawn
        case .oceanic: return .oceanicAbyss
        case .alpine: return .alpineFog
        default: return nil
        }
    }

    var title: String {
        switch self {
        case .system: return "otomatis"
        case .alabaster: return "alabaster"
        case .mushafPaper: return "kertas mushaf"
        case .celadon: return "celadon"
        case .terracotta: return "tanah liat"
        case .obsidian: return "obsidian"
        case .graphite: return "grafit"
        case .espresso: return "espresso"
        case .pineForest: return "hutan pinus"
        case .midnight: return "malam biru"
        case .merlot: return "merlot"
        case .skyMist: return "embun pagi"
        case .groveDusk: return "senja hutan"
        case .goldenHour: return "lembayung"
        case .aurora: return "aurora"
        case .roseDawn: return "fajar mawar"
        case .oceanic: return "samudra"
        case .alpine: return "kabut pegunungan"
        }
    }

    var subtitle: String {
        switch self {
        case .system: return "ikuti terang & gelap iphone"
        case .alabaster: return "putih kertas galeri & tinta arang"
        case .mushafPaper: return "krem mushaf hangat, nyaman di mata"
        case .celadon: return "hijau pucat teduh & tinta hutan"
        case .terracotta: return "hangat tanah liat & cokelat tua"
        case .obsidian: return "hitam murni oled & tinta gading"
        case .graphite: return "abu titanium & perak tenang"
        case .espresso: return "kayu kenari gelap & emas lembut"
        case .pineForest: return "hijau malam teduh & sage lembut"
        case .midnight: return "biru arsitektural & cahaya es"
        case .merlot: return "plum gelap & mawar temaram"
        case .skyMist: return "kabut langit lembut & jernih"
        case .groveDusk: return "cahaya senja pepohonan tenang"
        case .goldenHour: return "bias hangat senja keemasan"
        case .aurora: return "indigo malam & hijau lembut"
        case .roseDawn: return "awan fajar merah muda lembut"
        case .oceanic: return "biru laut dalam & embun halus"
        case .alpine: return "sejuk kabut pinus & perak"
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system:
            return nil
        case .alabaster, .mushafPaper, .celadon, .terracotta, .skyMist, .goldenHour, .roseDawn, .alpine:
            return .light
        case .obsidian, .graphite, .espresso, .pineForest, .midnight, .merlot, .groveDusk, .aurora, .oceanic:
            return .dark
        }
    }

    var uiInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system:
            return .unspecified
        case .alabaster, .mushafPaper, .celadon, .terracotta, .skyMist, .goldenHour, .roseDawn, .alpine:
            return .light
        case .obsidian, .graphite, .espresso, .pineForest, .midnight, .merlot, .groveDusk, .aurora, .oceanic:
            return .dark
        }
    }

    static let readingLightThemes: [QuranAppTheme] = [.system, .alabaster, .mushafPaper, .celadon, .terracotta]
    static let readingDarkThemes: [QuranAppTheme] = [.obsidian, .graphite, .espresso, .pineForest, .midnight, .merlot]
    static let atmosphericThemes: [QuranAppTheme] = [.skyMist, .groveDusk, .goldenHour, .aurora, .roseDawn, .oceanic, .alpine]

    @MainActor
    static func applyWindowInterfaceStyle(_ theme: QuranAppTheme) {
        let targetStyle = theme.uiInterfaceStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows where window.overrideUserInterfaceStyle != targetStyle {
                window.overrideUserInterfaceStyle = targetStyle
            }
        }
    }

    static var persisted: QuranAppTheme {
        guard let raw = UserDefaults.standard.string(forKey: storageKey),
              let parsed = QuranAppTheme(rawValue: raw) else {
            return .system
        }
        return parsed
    }

    var tokens: QuranThemeTokens {
        switch self {
        case .system:
            return QuranThemeTokens(
                canvas: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.032, green: 0.035, blue: 0.038, alpha: 1) : UIColor(red: 0.961, green: 0.953, blue: 0.933, alpha: 1) }),
                ambientGlow: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.36, green: 0.56, blue: 0.44, alpha: 0.14) : UIColor(red: 0.78, green: 0.84, blue: 0.77, alpha: 0.32) }),
                elevatedSurface: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.090, green: 0.098, blue: 0.095, alpha: 0.94) : UIColor(red: 1.0, green: 0.996, blue: 0.988, alpha: 0.95) }),
                insetSurface: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.08) : UIColor(red: 0.914, green: 0.902, blue: 0.875, alpha: 0.92) }),
                subtleFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.09) : UIColor(white: 0, alpha: 0.052) }),
                closeButtonFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.14) : UIColor(white: 0, alpha: 0.072) }),
                hairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.105) : UIColor(white: 0, alpha: 0.075) }),
                strongHairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.19) : UIColor(white: 0, alpha: 0.135) }),
                primaryInk: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.955, green: 0.955, blue: 0.94, alpha: 1) : UIColor(red: 0.085, green: 0.095, blue: 0.09, alpha: 1) }),
                secondaryInk: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.62, green: 0.65, blue: 0.63, alpha: 1) : UIColor(red: 0.41, green: 0.40, blue: 0.37, alpha: 1) }),
                primaryButtonFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.72, green: 0.86, blue: 0.77, alpha: 1) : UIColor(red: 0.133, green: 0.278, blue: 0.188, alpha: 1) }),
                primaryButtonLabel: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.05, green: 0.09, blue: 0.07, alpha: 1) : UIColor.white }),
                accent: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.66, green: 0.83, blue: 0.71, alpha: 1) : UIColor(red: 0.141, green: 0.282, blue: 0.184, alpha: 1) }),
                softGold: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.86, green: 0.73, blue: 0.46, alpha: 1) : UIColor(red: 0.66, green: 0.52, blue: 0.26, alpha: 1) })
            )

        case .alabaster:
            return Self.makeLightTokens(
                canvasHex: 0xF5F3EE,
                glowColor: Color(red: 0.85, green: 0.80, blue: 0.72).opacity(0.32),
                cardHex: 0xFFFFFF,
                insetHex: 0xEAE6DE,
                inkHex: 0x131315,
                secondaryHex: 0x656159,
                buttonFillHex: 0x141514,
                accentHex: 0x1F442E,
                goldHex: 0xA88442
            )

        case .mushafPaper:
            return Self.makeLightTokens(
                canvasHex: 0xF3ECE0,
                glowColor: Color(red: 0.84, green: 0.72, blue: 0.50).opacity(0.28),
                cardHex: 0xFCF8F0,
                insetHex: 0xE6DCCB,
                inkHex: 0x251E14,
                secondaryHex: 0x6E5F4A,
                buttonFillHex: 0x2F4A34,
                accentHex: 0x2F4A34,
                goldHex: 0xA3792D
            )

        case .celadon:
            return Self.makeLightTokens(
                canvasHex: 0xE6EDE7,
                glowColor: Color(red: 0.56, green: 0.72, blue: 0.60).opacity(0.26),
                cardHex: 0xF8FBF8,
                insetHex: 0xD5E1D7,
                inkHex: 0x122116,
                secondaryHex: 0x4A6350,
                buttonFillHex: 0x22492F,
                accentHex: 0x22492F,
                goldHex: 0x9B7B3C
            )

        case .terracotta:
            return Self.makeLightTokens(
                canvasHex: 0xEFE5DF,
                glowColor: Color(red: 0.82, green: 0.56, blue: 0.44).opacity(0.24),
                cardHex: 0xFCF8F6,
                insetHex: 0xE5D5CC,
                inkHex: 0x261510,
                secondaryHex: 0x6E5147,
                buttonFillHex: 0x823A24,
                accentHex: 0x823A24,
                goldHex: 0xA37039
            )

        case .obsidian:
            return Self.makeDarkTokens(
                canvasHex: 0x000000,
                glowColor: Color(red: 0.42, green: 0.56, blue: 0.48).opacity(0.11),
                cardHex: 0x121215,
                insetHex: 0x1E1E22,
                inkHex: 0xF5F5F0,
                secondaryHex: 0x9A9A96,
                buttonFillHex: 0xD2E3D7,
                buttonLabelHex: 0x0B130E,
                accentHex: 0xB8D8C2,
                goldHex: 0xD7B876
            )

        case .graphite:
            return Self.makeDarkTokens(
                canvasHex: 0x141518,
                glowColor: Color(red: 0.58, green: 0.62, blue: 0.70).opacity(0.13),
                cardHex: 0x1E2025,
                insetHex: 0x2A2D34,
                inkHex: 0xF3F4F6,
                secondaryHex: 0x9CA2AE,
                buttonFillHex: 0xE1E4EB,
                buttonLabelHex: 0x121418,
                accentHex: 0xC6CDD8,
                goldHex: 0xD4B881
            )

        case .espresso:
            return Self.makeDarkTokens(
                canvasHex: 0x16100C,
                glowColor: Color(red: 0.78, green: 0.54, blue: 0.32).opacity(0.16),
                cardHex: 0x221914,
                insetHex: 0x2F231C,
                inkHex: 0xF6EFE9,
                secondaryHex: 0xB8A190,
                buttonFillHex: 0xDFB082,
                buttonLabelHex: 0x1A110B,
                accentHex: 0xDFB082,
                goldHex: 0xE5BE7C
            )

        case .pineForest:
            return Self.makeDarkTokens(
                canvasHex: 0x0C1712,
                glowColor: Color(red: 0.36, green: 0.66, blue: 0.48).opacity(0.16),
                cardHex: 0x14231B,
                insetHex: 0x1E3228,
                inkHex: 0xEEF5F0,
                secondaryHex: 0x96B3A1,
                buttonFillHex: 0xA8D4B7,
                buttonLabelHex: 0x0B1811,
                accentHex: 0x99CDAE,
                goldHex: 0xDABF81
            )

        case .midnight:
            return Self.makeDarkTokens(
                canvasHex: 0x0A1220,
                glowColor: Color(red: 0.34, green: 0.54, blue: 0.88).opacity(0.17),
                cardHex: 0x121D33,
                insetHex: 0x1B2A47,
                inkHex: 0xEFF4FC,
                secondaryHex: 0x94A8C9,
                buttonFillHex: 0xB4CEFA,
                buttonLabelHex: 0x091324,
                accentHex: 0x8DB5F5,
                goldHex: 0xDEC185
            )

        case .merlot:
            return Self.makeDarkTokens(
                canvasHex: 0x1A0D12,
                glowColor: Color(red: 0.76, green: 0.36, blue: 0.48).opacity(0.16),
                cardHex: 0x27141C,
                insetHex: 0x361C27,
                inkHex: 0xF8EEF2,
                secondaryHex: 0xBEA0AC,
                buttonFillHex: 0xE5B5C4,
                buttonLabelHex: 0x210D15,
                accentHex: 0xDBA0B3,
                goldHex: 0xE2BF84
            )

        case .skyMist:
            return QuranThemeTokens(
                canvas: Self.hexColor(0xDCE7F3),
                ambientGlow: Color.white.opacity(0.24),
                elevatedSurface: Color.white.opacity(0.88),
                insetSurface: Color(red: 0.88, green: 0.92, blue: 0.96).opacity(0.84),
                subtleFill: Color(red: 0.10, green: 0.22, blue: 0.38).opacity(0.075),
                closeButtonFill: Color.white.opacity(0.82),
                hairline: Color(red: 0.10, green: 0.22, blue: 0.38).opacity(0.10),
                strongHairline: Color(red: 0.10, green: 0.22, blue: 0.38).opacity(0.18),
                primaryInk: Self.hexColor(0x101E2E),
                secondaryInk: Self.hexColor(0x4A5E75),
                primaryButtonFill: Self.hexColor(0x17375E),
                primaryButtonLabel: Color.white,
                accent: Self.hexColor(0x23538F),
                softGold: Self.hexColor(0x9C7B3E)
            )

        case .groveDusk:
            return QuranThemeTokens(
                canvas: Self.hexColor(0x101715),
                ambientGlow: Color(red: 0.42, green: 0.62, blue: 0.52).opacity(0.16),
                elevatedSurface: Color(red: 0.10, green: 0.14, blue: 0.13).opacity(0.84),
                insetSurface: Color.white.opacity(0.09),
                subtleFill: Color.white.opacity(0.08),
                closeButtonFill: Color.white.opacity(0.14),
                hairline: Color.white.opacity(0.11),
                strongHairline: Color.white.opacity(0.20),
                primaryInk: Self.hexColor(0xF1F5F2),
                secondaryInk: Self.hexColor(0x9BAFA3),
                primaryButtonFill: Self.hexColor(0xCBE3D3),
                primaryButtonLabel: Self.hexColor(0x0F1714),
                accent: Self.hexColor(0x97C4AA),
                softGold: Self.hexColor(0xDCBE80)
            )

        case .goldenHour:
            return QuranThemeTokens(
                canvas: Self.hexColor(0xF4E6D3),
                ambientGlow: Color(red: 0.96, green: 0.72, blue: 0.42).opacity(0.26),
                elevatedSurface: Color(red: 1.0, green: 0.985, blue: 0.96).opacity(0.89),
                insetSurface: Color(red: 0.92, green: 0.85, blue: 0.76).opacity(0.82),
                subtleFill: Color(red: 0.34, green: 0.21, blue: 0.08).opacity(0.065),
                closeButtonFill: Color.white.opacity(0.82),
                hairline: Color(red: 0.34, green: 0.21, blue: 0.08).opacity(0.095),
                strongHairline: Color(red: 0.34, green: 0.21, blue: 0.08).opacity(0.18),
                primaryInk: Self.hexColor(0x2B1B0E),
                secondaryInk: Self.hexColor(0x745840),
                primaryButtonFill: Self.hexColor(0x5E3817),
                primaryButtonLabel: Color.white,
                accent: Self.hexColor(0x9B5C24),
                softGold: Self.hexColor(0xA6762C)
            )

        case .aurora:
            return QuranThemeTokens(
                canvas: Self.hexColor(0x0B111C),
                ambientGlow: Color(red: 0.28, green: 0.82, blue: 0.64).opacity(0.18),
                elevatedSurface: Color(red: 0.09, green: 0.13, blue: 0.20).opacity(0.84),
                insetSurface: Color.white.opacity(0.09),
                subtleFill: Color.white.opacity(0.08),
                closeButtonFill: Color.white.opacity(0.14),
                hairline: Color.white.opacity(0.11),
                strongHairline: Color.white.opacity(0.20),
                primaryInk: Self.hexColor(0xEDF5F4),
                secondaryInk: Self.hexColor(0x95AEB6),
                primaryButtonFill: Self.hexColor(0xB8EFE0),
                primaryButtonLabel: Self.hexColor(0x081318),
                accent: Self.hexColor(0x6EDBB8),
                softGold: Self.hexColor(0xDEC385)
            )

        case .roseDawn:
            return QuranThemeTokens(
                canvas: Self.hexColor(0xF5E5E9),
                ambientGlow: Color(red: 0.94, green: 0.68, blue: 0.76).opacity(0.24),
                elevatedSurface: Color(red: 1.0, green: 0.985, blue: 0.99).opacity(0.88),
                insetSurface: Color(red: 0.93, green: 0.85, blue: 0.88).opacity(0.82),
                subtleFill: Color(red: 0.34, green: 0.14, blue: 0.20).opacity(0.065),
                closeButtonFill: Color.white.opacity(0.82),
                hairline: Color(red: 0.34, green: 0.14, blue: 0.20).opacity(0.095),
                strongHairline: Color(red: 0.34, green: 0.14, blue: 0.20).opacity(0.18),
                primaryInk: Self.hexColor(0x2A141C),
                secondaryInk: Self.hexColor(0x74525E),
                primaryButtonFill: Self.hexColor(0x632A3E),
                primaryButtonLabel: Color.white,
                accent: Self.hexColor(0x91425E),
                softGold: Self.hexColor(0xA67C46)
            )

        case .oceanic:
            return QuranThemeTokens(
                canvas: Self.hexColor(0x08141A),
                ambientGlow: Color(red: 0.22, green: 0.68, blue: 0.76).opacity(0.18),
                elevatedSurface: Color(red: 0.07, green: 0.14, blue: 0.18).opacity(0.85),
                insetSurface: Color.white.opacity(0.09),
                subtleFill: Color.white.opacity(0.08),
                closeButtonFill: Color.white.opacity(0.14),
                hairline: Color.white.opacity(0.11),
                strongHairline: Color.white.opacity(0.20),
                primaryInk: Self.hexColor(0xECF5F8),
                secondaryInk: Self.hexColor(0x8EADBA),
                primaryButtonFill: Self.hexColor(0xB8E4EE),
                primaryButtonLabel: Self.hexColor(0x07151B),
                accent: Self.hexColor(0x6BC4D4),
                softGold: Self.hexColor(0xD8BF84)
            )

        case .alpine:
            return QuranThemeTokens(
                canvas: Self.hexColor(0xE2EAE8),
                ambientGlow: Color(red: 0.62, green: 0.76, blue: 0.74).opacity(0.24),
                elevatedSurface: Color(red: 0.985, green: 0.992, blue: 0.99).opacity(0.89),
                insetSurface: Color(red: 0.86, green: 0.91, blue: 0.90).opacity(0.84),
                subtleFill: Color(red: 0.12, green: 0.22, blue: 0.20).opacity(0.068),
                closeButtonFill: Color.white.opacity(0.84),
                hairline: Color(red: 0.12, green: 0.22, blue: 0.20).opacity(0.095),
                strongHairline: Color(red: 0.12, green: 0.22, blue: 0.20).opacity(0.18),
                primaryInk: Self.hexColor(0x13221F),
                secondaryInk: Self.hexColor(0x4E6460),
                primaryButtonFill: Self.hexColor(0x21413B),
                primaryButtonLabel: Color.white,
                accent: Self.hexColor(0x316158),
                softGold: Self.hexColor(0x9E7D3F)
            )
        }
    }

    private static func makeLightTokens(
        canvasHex: UInt32,
        glowColor: Color,
        cardHex: UInt32,
        insetHex: UInt32,
        inkHex: UInt32,
        secondaryHex: UInt32,
        buttonFillHex: UInt32,
        accentHex: UInt32,
        goldHex: UInt32
    ) -> QuranThemeTokens {
        let ink = hexColor(inkHex)
        return QuranThemeTokens(
            canvas: hexColor(canvasHex),
            ambientGlow: glowColor,
            elevatedSurface: hexColor(cardHex).opacity(0.95),
            insetSurface: hexColor(insetHex).opacity(0.92),
            subtleFill: ink.opacity(0.055),
            closeButtonFill: ink.opacity(0.075),
            hairline: ink.opacity(0.075),
            strongHairline: ink.opacity(0.14),
            primaryInk: ink,
            secondaryInk: hexColor(secondaryHex),
            primaryButtonFill: hexColor(buttonFillHex),
            primaryButtonLabel: .white,
            accent: hexColor(accentHex),
            softGold: hexColor(goldHex)
        )
    }

    private static func makeDarkTokens(
        canvasHex: UInt32,
        glowColor: Color,
        cardHex: UInt32,
        insetHex: UInt32,
        inkHex: UInt32,
        secondaryHex: UInt32,
        buttonFillHex: UInt32,
        buttonLabelHex: UInt32,
        accentHex: UInt32,
        goldHex: UInt32
    ) -> QuranThemeTokens {
        QuranThemeTokens(
            canvas: hexColor(canvasHex),
            ambientGlow: glowColor,
            elevatedSurface: hexColor(cardHex).opacity(0.94),
            insetSurface: hexColor(insetHex).opacity(0.92),
            subtleFill: Color.white.opacity(0.09),
            closeButtonFill: Color.white.opacity(0.14),
            hairline: Color.white.opacity(0.105),
            strongHairline: Color.white.opacity(0.19),
            primaryInk: hexColor(inkHex),
            secondaryInk: hexColor(secondaryHex),
            primaryButtonFill: hexColor(buttonFillHex),
            primaryButtonLabel: hexColor(buttonLabelHex),
            accent: hexColor(accentHex),
            softGold: hexColor(goldHex)
        )
    }

    static func hexColor(_ hex: UInt32) -> Color {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        return Color(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}

private struct QuranThemeKey: EnvironmentKey {
    static let defaultValue: QuranAppTheme = .system
}

extension EnvironmentValues {
    var quranTheme: QuranAppTheme {
        get { self[QuranThemeKey.self] }
        set { self[QuranThemeKey.self] = newValue }
    }
}

extension View {
    func quranThemeRoot(_ theme: QuranAppTheme) -> some View {
        self
            .environment(\.quranTheme, theme)
            .preferredColorScheme(theme.preferredColorScheme)
    }
}
