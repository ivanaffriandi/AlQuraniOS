import SwiftUI
import UIKit
import CoreImage

// MARK: - Pre-Blurred Photographic Atmospheric Backdrop Cache (Inspired by noonios)

@MainActor
enum QuranScenicBackdropCache {
    static let skyImage: UIImage? = loadBundledJPEG("backdrop_sky")
    static let groveImage: UIImage? = loadBundledJPEG("backdrop_grove")
    static let auroraImage: UIImage? = loadBundledJPEG("backdrop_aurora")

    private static let sharedCIContext = CIContext(options: [.useSoftwareRenderer: false])
    private static var canvasCache: [QuranAppTheme.ScenicKind: UIImage] = [:]
    private static var thumbCache: [QuranAppTheme.ScenicKind: UIImage] = [:]

    static func canvasImage(for kind: QuranAppTheme.ScenicKind) -> UIImage? {
        if let cached = canvasCache[kind] {
            return cached
        }
        let rendered = makePreBlurredAtmosphere(
            for: kind,
            targetSize: CGSize(width: 420, height: 780),
            radius: 22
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
            targetSize: CGSize(width: 180, height: 100),
            radius: 7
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
                Color(red: 0.90, green: 0.95, blue: 0.99).opacity(0.42),
                Color(red: 0.89, green: 0.94, blue: 0.99).opacity(0.62)
            ]
        case .roseDawn:
            return [
                Color(red: 0.99, green: 0.90, blue: 0.93).opacity(0.46),
                Color(red: 0.97, green: 0.87, blue: 0.90).opacity(0.66)
            ]
        case .goldenHour:
            return [
                Color(red: 0.99, green: 0.92, blue: 0.80).opacity(0.42),
                Color(red: 0.97, green: 0.86, blue: 0.72).opacity(0.64)
            ]
        case .sageCourtyard:
            return [
                Color(red: 0.87, green: 0.93, blue: 0.89).opacity(0.46),
                Color(red: 0.85, green: 0.91, blue: 0.87).opacity(0.68)
            ]
        case .pineDusk:
            return [
                Color(red: 0.04, green: 0.09, blue: 0.07).opacity(0.50),
                Color(red: 0.03, green: 0.06, blue: 0.05).opacity(0.72)
            ]
        case .oceanicAbyss:
            return [
                Color(red: 0.02, green: 0.11, blue: 0.16).opacity(0.48),
                Color(red: 0.01, green: 0.07, blue: 0.12).opacity(0.72)
            ]
        case .auroraIndigo:
            return [
                Color(red: 0.06, green: 0.05, blue: 0.16).opacity(0.50),
                Color(red: 0.04, green: 0.04, blue: 0.12).opacity(0.74)
            ]
        case .velvetPlum:
            return [
                Color(red: 0.14, green: 0.04, blue: 0.09).opacity(0.54),
                Color(red: 0.10, green: 0.03, blue: 0.07).opacity(0.76)
            ]
        }
    }

    private static func loadBundledJPEG(_ name: String) -> UIImage? {
        let candidates: [URL?] = [
            Bundle.main.url(forResource: name, withExtension: "jpg"),
            Bundle.main.url(forResource: name, withExtension: "jpg", subdirectory: "Backdrops")
        ]
        guard let url = candidates.compactMap({ $0 }).first,
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return UIImage(data: data)
    }

    private static func makePreBlurredAtmosphere(
        for kind: QuranAppTheme.ScenicKind,
        targetSize: CGSize,
        radius: Double
    ) -> UIImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2.0

        let basePhoto: UIImage? = {
            switch kind {
            case .skyMist, .roseDawn, .goldenHour:
                return skyImage ?? groveImage
            case .sageCourtyard, .pineDusk:
                return groveImage ?? skyImage
            case .oceanicAbyss, .auroraIndigo, .velvetPlum:
                return auroraImage ?? groveImage
            }
        }()

        let composed = UIGraphicsImageRenderer(size: targetSize, format: format).image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: targetSize)

            // 1. Rich tonal base gradient unique to each theme family
            drawAtmosphericGradient(in: cg, rect: rect, kind: kind)

            // 2. Real photographic cloud / grove / aurora grain texture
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
                let (blend, alpha): (CGBlendMode, CGFloat) = {
                    switch kind {
                    case .skyMist: return (.normal, 0.90)
                    case .pineDusk: return (.normal, 0.88)
                    case .auroraIndigo: return (.normal, 0.78)
                    case .roseDawn: return (.softLight, 0.72)
                    case .goldenHour: return (.softLight, 0.78)
                    case .sageCourtyard: return (.softLight, 0.62)
                    case .oceanicAbyss: return (.screen, 0.52)
                    case .velvetPlum: return (.overlay, 0.48)
                    }
                }()
                photo.draw(in: drawRect, blendMode: blend, alpha: alpha)
            }

            // 3. Sculpted atmospheric light blooms
            drawAtmosphericBlooms(in: cg, size: targetSize, kind: kind)
        }

        guard let ciInput = CIImage(image: composed),
              let filter = CIFilter(name: "CIGaussianBlur") else {
            return composed
        }
        filter.setValue(ciInput.clampedToExtent(), forKey: kCIInputImageKey)
        filter.setValue(radius, forKey: kCIInputRadiusKey)
        guard let output = filter.outputImage,
              let cgImg = sharedCIContext.createCGImage(output, from: ciInput.extent) else {
            return composed
        }
        return UIImage(cgImage: cgImg, scale: composed.scale, orientation: .up)
    }

    private static func drawAtmosphericGradient(in cg: CGContext, rect: CGRect, kind: QuranAppTheme.ScenicKind) {
        let colors: [UIColor]
        switch kind {
        case .skyMist:
            colors = [UIColor(red: 0.45, green: 0.69, blue: 0.93, alpha: 1), UIColor(red: 0.84, green: 0.91, blue: 0.98, alpha: 1)]
        case .roseDawn:
            colors = [UIColor(red: 0.95, green: 0.67, blue: 0.76, alpha: 1), UIColor(red: 0.99, green: 0.86, blue: 0.88, alpha: 1), UIColor(red: 0.94, green: 0.78, blue: 0.81, alpha: 1)]
        case .goldenHour:
            colors = [UIColor(red: 0.95, green: 0.68, blue: 0.36, alpha: 1), UIColor(red: 0.99, green: 0.84, blue: 0.62, alpha: 1), UIColor(red: 0.90, green: 0.66, blue: 0.44, alpha: 1)]
        case .sageCourtyard:
            colors = [UIColor(red: 0.62, green: 0.78, blue: 0.68, alpha: 1), UIColor(red: 0.84, green: 0.90, blue: 0.85, alpha: 1), UIColor(red: 0.68, green: 0.80, blue: 0.72, alpha: 1)]
        case .pineDusk:
            colors = [UIColor(red: 0.05, green: 0.14, blue: 0.10, alpha: 1), UIColor(red: 0.10, green: 0.22, blue: 0.15, alpha: 1), UIColor(red: 0.03, green: 0.07, blue: 0.05, alpha: 1)]
        case .oceanicAbyss:
            colors = [UIColor(red: 0.02, green: 0.18, blue: 0.26, alpha: 1), UIColor(red: 0.04, green: 0.30, blue: 0.38, alpha: 1), UIColor(red: 0.01, green: 0.09, blue: 0.14, alpha: 1)]
        case .auroraIndigo:
            colors = [UIColor(red: 0.08, green: 0.07, blue: 0.24, alpha: 1), UIColor(red: 0.14, green: 0.12, blue: 0.36, alpha: 1), UIColor(red: 0.05, green: 0.05, blue: 0.16, alpha: 1)]
        case .velvetPlum:
            colors = [UIColor(red: 0.26, green: 0.06, blue: 0.14, alpha: 1), UIColor(red: 0.36, green: 0.10, blue: 0.20, alpha: 1), UIColor(red: 0.12, green: 0.03, blue: 0.08, alpha: 1)]
        }

        let space = CGColorSpaceCreateDeviceRGB()
        if let grad = CGGradient(colorsSpace: space, colors: colors.map(\.cgColor) as CFArray, locations: nil) {
            cg.drawLinearGradient(
                grad,
                start: CGPoint(x: rect.minX, y: rect.minY),
                end: CGPoint(x: rect.maxX * 0.7, y: rect.maxY),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }
    }

    private static func drawAtmosphericBlooms(in cg: CGContext, size: CGSize, kind: QuranAppTheme.ScenicKind) {
        let blooms: [(CGPoint, CGFloat, UIColor)]
        switch kind {
        case .skyMist:
            blooms = [(CGPoint(x: size.width * 0.72, y: size.height * 0.18), size.width * 0.72, UIColor.white.withAlphaComponent(0.35))]
        case .roseDawn:
            blooms = [
                (CGPoint(x: size.width * 0.28, y: size.height * 0.22), size.width * 0.78, UIColor(red: 1.0, green: 0.62, blue: 0.74, alpha: 0.52)),
                (CGPoint(x: size.width * 0.80, y: size.height * 0.76), size.width * 0.72, UIColor(red: 1.0, green: 0.86, blue: 0.72, alpha: 0.45))
            ]
        case .goldenHour:
            blooms = [
                (CGPoint(x: size.width * 0.68, y: size.height * 0.20), size.width * 0.80, UIColor(red: 1.0, green: 0.76, blue: 0.36, alpha: 0.68)),
                (CGPoint(x: size.width * 0.22, y: size.height * 0.78), size.width * 0.72, UIColor(red: 0.92, green: 0.48, blue: 0.28, alpha: 0.38))
            ]
        case .sageCourtyard:
            blooms = [
                (CGPoint(x: size.width * 0.30, y: size.height * 0.20), size.width * 0.76, UIColor(red: 0.92, green: 0.98, blue: 0.90, alpha: 0.46)),
                (CGPoint(x: size.width * 0.78, y: size.height * 0.74), size.width * 0.68, UIColor(red: 0.44, green: 0.68, blue: 0.52, alpha: 0.34))
            ]
        case .pineDusk:
            blooms = [
                (CGPoint(x: size.width * 0.48, y: size.height * 0.14), size.width * 0.68, UIColor(red: 0.46, green: 0.72, blue: 0.56, alpha: 0.30))
            ]
        case .oceanicAbyss:
            blooms = [
                (CGPoint(x: size.width * 0.66, y: size.height * 0.24), size.width * 0.76, UIColor(red: 0.14, green: 0.82, blue: 0.88, alpha: 0.42)),
                (CGPoint(x: size.width * 0.20, y: size.height * 0.76), size.width * 0.68, UIColor(red: 0.08, green: 0.46, blue: 0.72, alpha: 0.36))
            ]
        case .auroraIndigo:
            blooms = [
                (CGPoint(x: size.width * 0.30, y: size.height * 0.20), size.width * 0.74, UIColor(red: 0.56, green: 0.40, blue: 1.0, alpha: 0.48)),
                (CGPoint(x: size.width * 0.78, y: size.height * 0.64), size.width * 0.68, UIColor(red: 0.24, green: 0.86, blue: 0.74, alpha: 0.36))
            ]
        case .velvetPlum:
            blooms = [
                (CGPoint(x: size.width * 0.66, y: size.height * 0.22), size.width * 0.74, UIColor(red: 0.88, green: 0.36, blue: 0.54, alpha: 0.44)),
                (CGPoint(x: size.width * 0.24, y: size.height * 0.76), size.width * 0.66, UIColor(red: 0.78, green: 0.54, blue: 0.38, alpha: 0.28))
            ]
        }

        let space = CGColorSpaceCreateDeviceRGB()
        for (center, r, color) in blooms {
            let colors = [color.cgColor, color.withAlphaComponent(0).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: space, colors: colors, locations: [0.0, 1.0]) {
                cg.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: r, options: [])
            }
        }
    }
}

// MARK: - Physical iPhone Concentric Screen Metrics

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

// MARK: - 12 Unmistakably Distinct Editorial & Photographic Atmospheric Themes

enum QuranAppTheme: String, CaseIterable, Identifiable, Codable, Sendable {
    // Essential (4 completely different base surfaces)
    case system
    case paper
    case parchment
    case oled

    // Photographic Atmospheric (8 totally distinct hue & light worlds)
    case skyMist
    case roseDawn
    case goldenHour
    case sageCourtyard
    case pineDusk
    case oceanicAbyss
    case auroraIndigo
    case velvetPlum

    static let storageKey = "alquran.selectedTheme.v2"

    var id: String { rawValue }

    enum ScenicKind: String, Hashable, Sendable {
        case skyMist
        case roseDawn
        case goldenHour
        case sageCourtyard
        case pineDusk
        case oceanicAbyss
        case auroraIndigo
        case velvetPlum
    }

    var scenicKind: ScenicKind? {
        switch self {
        case .skyMist: return .skyMist
        case .roseDawn: return .roseDawn
        case .goldenHour: return .goldenHour
        case .sageCourtyard: return .sageCourtyard
        case .pineDusk: return .pineDusk
        case .oceanicAbyss: return .oceanicAbyss
        case .auroraIndigo: return .auroraIndigo
        case .velvetPlum: return .velvetPlum
        default: return nil
        }
    }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.system, .english): return "Auto"
        case (.system, .indonesian): return "Otomatis"
        case (.paper, .english): return "Gallery Paper"
        case (.paper, .indonesian): return "Kertas Putih"
        case (.parchment, .english): return "Warm Parchment"
        case (.parchment, .indonesian): return "Kertas Mushaf"
        case (.oled, .english): return "Midnight OLED"
        case (.oled, .indonesian): return "Hitam OLED"
        case (.skyMist, .english): return "Sky Mist"
        case (.skyMist, .indonesian): return "Embun Langit"
        case (.roseDawn, .english): return "Rosewater Dawn"
        case (.roseDawn, .indonesian): return "Fajar Mawar"
        case (.goldenHour, .english): return "Golden Hour"
        case (.goldenHour, .indonesian): return "Senja Emas"
        case (.sageCourtyard, .english): return "Sage Courtyard"
        case (.sageCourtyard, .indonesian): return "Halaman Sage"
        case (.pineDusk, .english): return "Pine Dusk"
        case (.pineDusk, .indonesian): return "Hutan Senja"
        case (.oceanicAbyss, .english): return "Pacific Abyss"
        case (.oceanicAbyss, .indonesian): return "Samudra Dalam"
        case (.auroraIndigo, .english): return "Aurora Indigo"
        case (.auroraIndigo, .indonesian): return "Aurora Indigo"
        case (.velvetPlum, .english): return "Velvet Plum"
        case (.velvetPlum, .indonesian): return "Plum Beludru"
        }
    }

    func subtitle(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.system, .english): return "Follows iPhone Light & Dark"
        case (.system, .indonesian): return "Ikuti terang & gelap iPhone"
        case (.paper, .english): return "Crisp neutral white & charcoal"
        case (.paper, .indonesian): return "Putih bersih & tinta arang"
        case (.parchment, .english): return "Vintage sepia ivory & walnut"
        case (.parchment, .indonesian): return "Krem mushaf hangat di mata"
        case (.oled, .english): return "Pure black screen & soft ivory"
        case (.oled, .indonesian): return "Hitam murni & tinta gading"
        case (.skyMist, .english): return "Airy cerulean cloud daylight"
        case (.skyMist, .indonesian): return "Awan biru pagi yang lapang"
        case (.roseDawn, .english): return "Soft blush sunrise clouds"
        case (.roseDawn, .indonesian): return "Awan fajar merah muda lembut"
        case (.goldenHour, .english): return "Amber sunset warmth & honey"
        case (.goldenHour, .indonesian): return "Bias hangat senja keemasan"
        case (.sageCourtyard, .english): return "Calm botanical eucalyptus mist"
        case (.sageCourtyard, .indonesian): return "Hijau pucat sejuk & teduh"
        case (.pineDusk, .english): return "Misty emerald forest twilight"
        case (.pineDusk, .indonesian): return "Kabut hutan pinus temaram"
        case (.oceanicAbyss, .english): return "Deep teal sea & aqua glow"
        case (.oceanicAbyss, .indonesian): return "Biru laut dalam & cahaya pirus"
        case (.auroraIndigo, .english): return "Polar violet & emerald night"
        case (.auroraIndigo, .indonesian): return "Indigo malam & cahaya aurora"
        case (.velvetPlum, .english): return "Deep burgundy & rose gold"
        case (.velvetPlum, .indonesian): return "Burgundy gelap & emas mawar"
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .paper, .parchment, .skyMist, .roseDawn, .goldenHour, .sageCourtyard: return .light
        case .oled, .pineDusk, .oceanicAbyss, .auroraIndigo, .velvetPlum: return .dark
        }
    }

    var uiInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .paper, .parchment, .skyMist, .roseDawn, .goldenHour, .sageCourtyard: return .light
        case .oled, .pineDusk, .oceanicAbyss, .auroraIndigo, .velvetPlum: return .dark
        }
    }

    static let essentialThemes: [QuranAppTheme] = [.system, .paper, .parchment, .oled]
    static let atmosphericThemes: [QuranAppTheme] = [
        .skyMist, .roseDawn, .goldenHour, .sageCourtyard,
        .pineDusk, .oceanicAbyss, .auroraIndigo, .velvetPlum
    ]
    static let startPageQuickThemes: [QuranAppTheme] = [.system, .parchment, .skyMist, .pineDusk]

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
                elevatedSurface: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.095, green: 0.102, blue: 0.100, alpha: 0.88) : UIColor(red: 1.0, green: 0.996, blue: 0.990, alpha: 0.88) }),
                insetSurface: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.09) : UIColor(red: 0.910, green: 0.898, blue: 0.872, alpha: 0.84) }),
                subtleFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.10) : UIColor(white: 0, alpha: 0.055) }),
                closeButtonFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.15) : UIColor(white: 0, alpha: 0.075) }),
                hairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.11) : UIColor(white: 0, alpha: 0.075) }),
                strongHairline: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.21) : UIColor(white: 0, alpha: 0.14) }),
                primaryInk: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.955, green: 0.955, blue: 0.94, alpha: 1) : UIColor(red: 0.085, green: 0.095, blue: 0.09, alpha: 1) }),
                secondaryInk: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.64, green: 0.67, blue: 0.65, alpha: 1) : UIColor(red: 0.40, green: 0.39, blue: 0.36, alpha: 1) }),
                primaryButtonFill: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.74, green: 0.87, blue: 0.79, alpha: 1) : UIColor(red: 0.114, green: 0.240, blue: 0.165, alpha: 1) }),
                primaryButtonLabel: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.05, green: 0.09, blue: 0.07, alpha: 1) : UIColor.white }),
                accent: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.68, green: 0.85, blue: 0.73, alpha: 1) : UIColor(red: 0.130, green: 0.268, blue: 0.180, alpha: 1) }),
                softGold: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.88, green: 0.74, blue: 0.47, alpha: 1) : UIColor(red: 0.70, green: 0.54, blue: 0.27, alpha: 1) })
            )

        case .paper:
            return Self.makeLight(0xF6F6F4, Color.gray.opacity(0.10), 0xFFFFFF, 0xECECE8, 0x111112, 0x5C5C60, 0x141416, 0x1E1E22, 0x9C7E46)

        case .parchment:
            return Self.makeLight(0xEFE2C9, Color(red: 0.82, green: 0.64, blue: 0.36).opacity(0.28), 0xFBF4E6, 0xE3D1B0, 0x2B1E10, 0x6F583B, 0x4E3418, 0x5C3B1A, 0xB37D24)

        case .oled:
            return Self.makeDark(0x000000, Color.white.opacity(0.06), 0x111113, 0x1D1D20, 0xF5F5F5, 0x9B9BA0, 0xF2F2F2, 0x0A0A0C, 0xE4E4E7, 0xD4B574)

        case .skyMist:
            return QuranThemeTokens(
                canvas: Self.hexColor(0xCDE0F4),
                ambientGlow: Color.white.opacity(0.32),
                elevatedSurface: Color.white.opacity(0.76),
                insetSurface: Color(red: 0.82, green: 0.89, blue: 0.96).opacity(0.74),
                subtleFill: Color(red: 0.08, green: 0.22, blue: 0.42).opacity(0.08),
                closeButtonFill: Color.white.opacity(0.76),
                hairline: Color(red: 0.08, green: 0.22, blue: 0.42).opacity(0.10),
                strongHairline: Color(red: 0.08, green: 0.22, blue: 0.42).opacity(0.19),
                primaryInk: Self.hexColor(0x0E1F36),
                secondaryInk: Self.hexColor(0x415A77),
                primaryButtonFill: Self.hexColor(0x164479),
                primaryButtonLabel: .white,
                accent: Self.hexColor(0x1D5BA1),
                softGold: Self.hexColor(0x9C7632)
            )

        case .roseDawn:
            return QuranThemeTokens(
                canvas: Self.hexColor(0xF5D9E1),
                ambientGlow: Color(red: 0.96, green: 0.62, blue: 0.74).opacity(0.28),
                elevatedSurface: Color(red: 1.0, green: 0.975, blue: 0.985).opacity(0.78),
                insetSurface: Color(red: 0.93, green: 0.82, blue: 0.86).opacity(0.74),
                subtleFill: Color(red: 0.38, green: 0.12, blue: 0.22).opacity(0.075),
                closeButtonFill: Color.white.opacity(0.78),
                hairline: Color(red: 0.38, green: 0.12, blue: 0.22).opacity(0.10),
                strongHairline: Color(red: 0.38, green: 0.12, blue: 0.22).opacity(0.19),
                primaryInk: Self.hexColor(0x2F111E),
                secondaryInk: Self.hexColor(0x784A5D),
                primaryButtonFill: Self.hexColor(0x7D2A4A),
                primaryButtonLabel: .white,
                accent: Self.hexColor(0xA63661),
                softGold: Self.hexColor(0xA9723B)
            )

        case .goldenHour:
            return QuranThemeTokens(
                canvas: Self.hexColor(0xF4DAB5),
                ambientGlow: Color(red: 0.98, green: 0.68, blue: 0.30).opacity(0.30),
                elevatedSurface: Color(red: 1.0, green: 0.975, blue: 0.93).opacity(0.76),
                insetSurface: Color(red: 0.91, green: 0.80, blue: 0.64).opacity(0.72),
                subtleFill: Color(red: 0.38, green: 0.20, blue: 0.05).opacity(0.08),
                closeButtonFill: Color.white.opacity(0.76),
                hairline: Color(red: 0.38, green: 0.20, blue: 0.05).opacity(0.105),
                strongHairline: Color(red: 0.38, green: 0.20, blue: 0.05).opacity(0.20),
                primaryInk: Self.hexColor(0x2C1706),
                secondaryInk: Self.hexColor(0x754D28),
                primaryButtonFill: Self.hexColor(0x8A4610),
                primaryButtonLabel: .white,
                accent: Self.hexColor(0xB35A12),
                softGold: Self.hexColor(0xA66E12)
            )

        case .sageCourtyard:
            return QuranThemeTokens(
                canvas: Self.hexColor(0xD3E3D7),
                ambientGlow: Color(red: 0.44, green: 0.68, blue: 0.52).opacity(0.26),
                elevatedSurface: Color(red: 0.97, green: 0.99, blue: 0.975).opacity(0.78),
                insetSurface: Color(red: 0.78, green: 0.86, blue: 0.80).opacity(0.74),
                subtleFill: Color(red: 0.09, green: 0.24, blue: 0.14).opacity(0.075),
                closeButtonFill: Color.white.opacity(0.78),
                hairline: Color(red: 0.09, green: 0.24, blue: 0.14).opacity(0.10),
                strongHairline: Color(red: 0.09, green: 0.24, blue: 0.14).opacity(0.19),
                primaryInk: Self.hexColor(0x0E2416),
                secondaryInk: Self.hexColor(0x41614B),
                primaryButtonFill: Self.hexColor(0x1D5433),
                primaryButtonLabel: .white,
                accent: Self.hexColor(0x246B40),
                softGold: Self.hexColor(0x96752B)
            )

        case .pineDusk:
            return QuranThemeTokens(
                canvas: Self.hexColor(0x0A1511),
                ambientGlow: Color(red: 0.36, green: 0.68, blue: 0.52).opacity(0.20),
                elevatedSurface: Color(red: 0.08, green: 0.15, blue: 0.12).opacity(0.76),
                insetSurface: Color.white.opacity(0.10),
                subtleFill: Color.white.opacity(0.09),
                closeButtonFill: Color.white.opacity(0.16),
                hairline: Color.white.opacity(0.12),
                strongHairline: Color.white.opacity(0.22),
                primaryInk: Self.hexColor(0xECF5EF),
                secondaryInk: Self.hexColor(0x97B6A2),
                primaryButtonFill: Self.hexColor(0xB4E2C4),
                primaryButtonLabel: Self.hexColor(0x0A1911),
                accent: Self.hexColor(0x7FD19E),
                softGold: Self.hexColor(0xDFC17C)
            )

        case .oceanicAbyss:
            return QuranThemeTokens(
                canvas: Self.hexColor(0x041720),
                ambientGlow: Color(red: 0.14, green: 0.78, blue: 0.86).opacity(0.22),
                elevatedSurface: Color(red: 0.05, green: 0.16, blue: 0.22).opacity(0.76),
                insetSurface: Color.white.opacity(0.10),
                subtleFill: Color.white.opacity(0.09),
                closeButtonFill: Color.white.opacity(0.16),
                hairline: Color.white.opacity(0.12),
                strongHairline: Color.white.opacity(0.22),
                primaryInk: Self.hexColor(0xEAF7FA),
                secondaryInk: Self.hexColor(0x88B9C6),
                primaryButtonFill: Self.hexColor(0x9CE8F2),
                primaryButtonLabel: Self.hexColor(0x041821),
                accent: Self.hexColor(0x52D6E6),
                softGold: Self.hexColor(0xE0C684)
            )

        case .auroraIndigo:
            return QuranThemeTokens(
                canvas: Self.hexColor(0x0E0C24),
                ambientGlow: Color(red: 0.56, green: 0.42, blue: 1.0).opacity(0.24),
                elevatedSurface: Color(red: 0.11, green: 0.10, blue: 0.24).opacity(0.76),
                insetSurface: Color.white.opacity(0.10),
                subtleFill: Color.white.opacity(0.09),
                closeButtonFill: Color.white.opacity(0.16),
                hairline: Color.white.opacity(0.12),
                strongHairline: Color.white.opacity(0.22),
                primaryInk: Self.hexColor(0xF1EFFE),
                secondaryInk: Self.hexColor(0xA49FD1),
                primaryButtonFill: Self.hexColor(0xC6B8FF),
                primaryButtonLabel: Self.hexColor(0x130D2E),
                accent: Self.hexColor(0xA892FF),
                softGold: Self.hexColor(0x7DE3C7)
            )

        case .velvetPlum:
            return QuranThemeTokens(
                canvas: Self.hexColor(0x1E0812),
                ambientGlow: Color(red: 0.86, green: 0.34, blue: 0.52).opacity(0.22),
                elevatedSurface: Color(red: 0.21, green: 0.08, blue: 0.14).opacity(0.76),
                insetSurface: Color.white.opacity(0.10),
                subtleFill: Color.white.opacity(0.09),
                closeButtonFill: Color.white.opacity(0.16),
                hairline: Color.white.opacity(0.12),
                strongHairline: Color.white.opacity(0.22),
                primaryInk: Self.hexColor(0xFAF0F4),
                secondaryInk: Self.hexColor(0xC99FB0),
                primaryButtonFill: Self.hexColor(0xF0B6C9),
                primaryButtonLabel: Self.hexColor(0x280A17),
                accent: Self.hexColor(0xEB8FAF),
                softGold: Self.hexColor(0xE8C288)
            )
        }
    }

    private static func makeLight(
        _ canvasHex: UInt32, _ glow: Color, _ cardHex: UInt32, _ insetHex: UInt32,
        _ inkHex: UInt32, _ secHex: UInt32, _ btnHex: UInt32, _ accentHex: UInt32, _ goldHex: UInt32
    ) -> QuranThemeTokens {
        let ink = hexColor(inkHex)
        return QuranThemeTokens(
            canvas: hexColor(canvasHex),
            ambientGlow: glow,
            elevatedSurface: hexColor(cardHex).opacity(0.90),
            insetSurface: hexColor(insetHex).opacity(0.86),
            subtleFill: ink.opacity(0.055),
            closeButtonFill: ink.opacity(0.075),
            hairline: ink.opacity(0.08),
            strongHairline: ink.opacity(0.15),
            primaryInk: ink,
            secondaryInk: hexColor(secHex),
            primaryButtonFill: hexColor(btnHex),
            primaryButtonLabel: .white,
            accent: hexColor(accentHex),
            softGold: hexColor(goldHex)
        )
    }

    private static func makeDark(
        _ canvasHex: UInt32, _ glow: Color, _ cardHex: UInt32, _ insetHex: UInt32,
        _ inkHex: UInt32, _ secHex: UInt32, _ btnHex: UInt32, _ btnLabelHex: UInt32, _ accentHex: UInt32, _ goldHex: UInt32
    ) -> QuranThemeTokens {
        QuranThemeTokens(
            canvas: hexColor(canvasHex),
            ambientGlow: glow,
            elevatedSurface: hexColor(cardHex).opacity(0.90),
            insetSurface: hexColor(insetHex).opacity(0.88),
            subtleFill: Color.white.opacity(0.09),
            closeButtonFill: Color.white.opacity(0.15),
            hairline: Color.white.opacity(0.11),
            strongHairline: Color.white.opacity(0.20),
            primaryInk: hexColor(inkHex),
            secondaryInk: hexColor(secHex),
            primaryButtonFill: hexColor(btnHex),
            primaryButtonLabel: hexColor(btnLabelHex),
            accent: hexColor(accentHex),
            softGold: hexColor(goldHex)
        )
    }

    static func hexColor(_ hex: UInt32) -> Color {
        Color(.sRGB, red: Double((hex >> 16) & 0xFF) / 255.0, green: Double((hex >> 8) & 0xFF) / 255.0, blue: Double(hex & 0xFF) / 255.0, opacity: 1.0)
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
