import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

enum IconVariant {
    case light
    case dark
    case tinted
}

func makeRoundedSquarePath(center: CGPoint, side: CGFloat, cornerRadius: CGFloat) -> CGPath {
    let rect = CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
    return CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
}

func drawRubElHizb(in ctx: CGContext, center: CGPoint, size: CGFloat, cornerRadius: CGFloat, strokeWidth: CGFloat, strokeColor: CGColor, fillColor: CGColor?) {
    // Two overlapping rounded squares rotated by 0° and 45° — draw opaque strokes after soft backing fill
    let square = makeRoundedSquarePath(center: center, side: size, cornerRadius: cornerRadius)

    if let fill = fillColor {
        let union = CGMutablePath()
        for angle in [CGFloat(0), CGFloat.pi / 4.0] {
            var t = CGAffineTransform(translationX: center.x, y: center.y)
                .rotated(by: angle)
                .translatedBy(x: -center.x, y: -center.y)
            if let transformed = square.copy(using: &t) {
                union.addPath(transformed)
            }
        }
        ctx.addPath(union)
        ctx.setFillColor(fill)
        ctx.fillPath(using: .winding)
    }

    for angle in [CGFloat(0), CGFloat.pi / 4.0] {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: angle)
        ctx.translateBy(x: -center.x, y: -center.y)
        ctx.addPath(square)
        ctx.setStrokeColor(strokeColor)
        ctx.setLineWidth(strokeWidth)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()
    }
}

func renderIcon(variant: IconVariant, outURL: URL) throws {
    let dim = 1024
    let size = CGSize(width: dim, height: dim)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: dim,
        height: dim,
        bitsPerComponent: 8,
        bytesPerRow: dim * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw NSError(domain: "AppIcon", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create CGContext"])
    }

    let rect = CGRect(origin: .zero, size: size)
    let center = CGPoint(x: size.width / 2, y: size.height / 2)

    switch variant {
    case .light:
        // Warm archival alabaster gradient with subtle sage warmth
        let colors = [
            CGColor(red: 0.969, green: 0.961, blue: 0.941, alpha: 1.0),
            CGColor(red: 0.922, green: 0.910, blue: 0.878, alpha: 1.0)
        ] as CFArray
        if let grad = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: dim), end: CGPoint(x: dim, y: 0), options: [])
        }
        // Subtle radial ambient glow
        let glowColors = [
            CGColor(red: 0.82, green: 0.88, blue: 0.83, alpha: 0.42),
            CGColor(red: 0.82, green: 0.88, blue: 0.83, alpha: 0.0)
        ] as CFArray
        if let glow = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(glow, startCenter: center, startRadius: 40, endCenter: center, endRadius: 520, options: [])
        }

        // Faint outer hairline compass circle
        ctx.setStrokeColor(CGColor(red: 0.14, green: 0.28, blue: 0.18, alpha: 0.10))
        ctx.setLineWidth(3)
        ctx.strokeEllipse(in: CGRect(x: center.x - 365, y: center.y - 365, width: 730, height: 730))

        // Main Rub el Hizb geometric mark in deep forest ink
        drawRubElHizb(
            in: ctx,
            center: center,
            size: 420,
            cornerRadius: 56,
            strokeWidth: 26,
            strokeColor: CGColor(red: 0.133, green: 0.278, blue: 0.188, alpha: 1.0),
            fillColor: CGColor(red: 0.133, green: 0.278, blue: 0.188, alpha: 0.05)
        )

        // Quiet inner concentric circle + serene golden dot
        ctx.setStrokeColor(CGColor(red: 0.133, green: 0.278, blue: 0.188, alpha: 0.22))
        ctx.setLineWidth(14)
        ctx.strokeEllipse(in: CGRect(x: center.x - 108, y: center.y - 108, width: 216, height: 216))

        ctx.setFillColor(CGColor(red: 0.69, green: 0.55, blue: 0.30, alpha: 0.95))
        ctx.fillEllipse(in: CGRect(x: center.x - 34, y: center.y - 34, width: 68, height: 68))

    case .dark:
        // Deep pine-obsidian OLED gradient
        let colors = [
            CGColor(red: 0.067, green: 0.106, blue: 0.086, alpha: 1.0),
            CGColor(red: 0.024, green: 0.039, blue: 0.031, alpha: 1.0)
        ] as CFArray
        if let grad = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: dim), end: CGPoint(x: dim, y: 0), options: [])
        }
        let glowColors = [
            CGColor(red: 0.48, green: 0.72, blue: 0.56, alpha: 0.24),
            CGColor(red: 0.48, green: 0.72, blue: 0.56, alpha: 0.0)
        ] as CFArray
        if let glow = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(glow, startCenter: center, startRadius: 20, endCenter: center, endRadius: 480, options: [])
        }

        ctx.setStrokeColor(CGColor(red: 0.78, green: 0.89, blue: 0.82, alpha: 0.12))
        ctx.setLineWidth(3)
        ctx.strokeEllipse(in: CGRect(x: center.x - 365, y: center.y - 365, width: 730, height: 730))

        drawRubElHizb(
            in: ctx,
            center: center,
            size: 420,
            cornerRadius: 56,
            strokeWidth: 26,
            strokeColor: CGColor(red: 0.85, green: 0.92, blue: 0.87, alpha: 1.0),
            fillColor: CGColor(red: 0.66, green: 0.83, blue: 0.71, alpha: 0.08)
        )

        ctx.setStrokeColor(CGColor(red: 0.82, green: 0.91, blue: 0.85, alpha: 0.26))
        ctx.setLineWidth(14)
        ctx.strokeEllipse(in: CGRect(x: center.x - 108, y: center.y - 108, width: 216, height: 216))

        ctx.setFillColor(CGColor(red: 0.87, green: 0.73, blue: 0.47, alpha: 0.96))
        ctx.fillEllipse(in: CGRect(x: center.x - 34, y: center.y - 34, width: 68, height: 68))

    case .tinted:
        // Pure monochrome high-contrast for iOS 18–27 Liquid Glass Tinted mode
        ctx.setFillColor(CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 1.0))
        ctx.fill(rect)

        drawRubElHizb(
            in: ctx,
            center: center,
            size: 420,
            cornerRadius: 52,
            strokeWidth: 28,
            strokeColor: CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
            fillColor: nil
        )

        ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.55))
        ctx.setLineWidth(16)
        ctx.strokeEllipse(in: CGRect(x: center.x - 108, y: center.y - 108, width: 216, height: 216))

        ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0))
        ctx.fillEllipse(in: CGRect(x: center.x - 34, y: center.y - 34, width: 68, height: 68))
    }

    guard let image = ctx.makeImage() else {
        throw NSError(domain: "AppIcon", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to make CGImage"])
    }
    guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "AppIcon", code: 3, userInfo: [NSLocalizedDescriptionKey: "Failed to create PNG destination"])
    }
    CGImageDestinationAddImage(dest, image, nil)
    if !CGImageDestinationFinalize(dest) {
        throw NSError(domain: "AppIcon", code: 4, userInfo: [NSLocalizedDescriptionKey: "Failed to finalize PNG"])
    }
}

let args = CommandLine.arguments
let outDir = args.count > 1 ? args[1] : "Resources/Assets.xcassets/AppIcon.appiconset"
let fm = FileManager.default
try fm.createDirectory(atPath: outDir, withIntermediateDirectories: true)

try renderIcon(variant: .light, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-1024.png"))
try renderIcon(variant: .dark, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-Dark-1024.png"))
try renderIcon(variant: .tinted, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-Tinted-1024.png"))
print("Rendered 3 AppIcon variants into \(outDir)")
