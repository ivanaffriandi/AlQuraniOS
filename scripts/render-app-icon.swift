import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Apple-Design-Award inspired ultra-minimalist Al-Qur'an AppIcon (v2.1.0):
// Pure obsidian black background across Light, Dark, and Tinted variants,
// iconic layered open Mushaf pages in luminous pearl-ivory with a delicate warm-gold bookmark ribbon.
// Zero radial-gradient banding, zero sparkle shapes, razor-sharp tangent-continuous geometry.

enum IconVariant {
    case light
    case dark
    case tinted
}

/// Builds a razor-clean, tangent-continuous open-book wing.
func makeBookWing(cx: CGFloat, baseY: CGFloat, gap: CGFloat, w: CGFloat, h: CGFloat, lift: CGFloat, side: CGFloat) -> CGPath {
    let p = CGMutablePath()
    let x0 = cx + side * gap
    let x1 = x0 + side * w
    let r: CGFloat = 40

    p.move(to: CGPoint(x: x0, y: baseY + r))
    p.addQuadCurve(to: CGPoint(x: x0 + side * (r * 0.72), y: baseY), control: CGPoint(x: x0, y: baseY))
    p.addCurve(
        to: CGPoint(x: x1 - side * r, y: baseY + lift),
        control1: CGPoint(x: x0 + side * (w * 0.44), y: baseY + lift * 0.12),
        control2: CGPoint(x: x1 - side * (w * 0.42), y: baseY + lift * 0.92)
    )
    p.addQuadCurve(to: CGPoint(x: x1, y: baseY + lift + r), control: CGPoint(x: x1, y: baseY + lift))
    p.addLine(to: CGPoint(x: x1, y: baseY + lift + h - r))
    p.addQuadCurve(to: CGPoint(x: x1 - side * r, y: baseY + lift + h), control: CGPoint(x: x1, y: baseY + lift + h))
    p.addCurve(
        to: CGPoint(x: x0 + side * (r * 0.72), y: baseY + h),
        control1: CGPoint(x: x1 - side * (w * 0.42), y: baseY + lift + h),
        control2: CGPoint(x: x0 + side * (w * 0.44), y: baseY + h + lift * 0.08)
    )
    p.addQuadCurve(to: CGPoint(x: x0, y: baseY + h - r * 0.95), control: CGPoint(x: x0, y: baseY + h))
    p.closeSubpath()
    return p
}

/// Minimalist rounded bookmark tassel emerging cleanly below the center spine.
func makeSpineBookmark(cx: CGFloat, topY: CGFloat, bottomY: CGFloat, halfWidth: CGFloat) -> CGPath {
    let p = CGMutablePath()
    let notch: CGFloat = halfWidth * 0.72
    let r: CGFloat = 4.5
    p.move(to: CGPoint(x: cx - halfWidth, y: topY))
    p.addLine(to: CGPoint(x: cx + halfWidth, y: topY))
    p.addLine(to: CGPoint(x: cx + halfWidth, y: bottomY + r))
    p.addQuadCurve(
        to: CGPoint(x: cx + halfWidth - r * 0.8, y: bottomY + r * 0.4),
        control: CGPoint(x: cx + halfWidth, y: bottomY)
    )
    p.addLine(to: CGPoint(x: cx, y: bottomY + notch))
    p.addLine(to: CGPoint(x: cx - halfWidth + r * 0.8, y: bottomY + r * 0.4))
    p.addQuadCurve(
        to: CGPoint(x: cx - halfWidth, y: bottomY + r),
        control: CGPoint(x: cx - halfWidth, y: bottomY)
    )
    p.closeSubpath()
    return p
}

func fillLinear(ctx: CGContext, path: CGPath, colors: [CGColor], start: CGPoint, end: CGPoint, space: CGColorSpace) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    if let grad = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil) {
        ctx.drawLinearGradient(grad, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    ctx.restoreGState()
}

func renderIcon(variant: IconVariant, outURL: URL) throws {
    let dim = 1024
    let space = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: dim,
        height: dim,
        bitsPerComponent: 8,
        bytesPerRow: dim * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { throw NSError(domain: "AppIcon", code: 1) }

    // Optically centered open Mushaf geometry
    let cx: CGFloat = 512
    let baseY: CGFloat = 336
    let w: CGFloat = 290
    let h: CGFloat = 326
    let gap: CGFloat = 17
    let lift: CGFloat = 56

    // Secondary folio peeking underneath for tactile Apple-style depth
    let backL = makeBookWing(cx: cx, baseY: baseY - 30, gap: gap - 2, w: w + 16, h: h - 14, lift: lift - 4, side: -1)
    let backR = makeBookWing(cx: cx, baseY: baseY - 30, gap: gap - 2, w: w + 16, h: h - 14, lift: lift - 4, side: 1)

    // Primary open Mushaf pages
    let left = makeBookWing(cx: cx, baseY: baseY, gap: gap, w: w, h: h, lift: lift, side: -1)
    let right = makeBookWing(cx: cx, baseY: baseY, gap: gap, w: w, h: h, lift: lift, side: 1)

    // Delicate bookmark ribbon emerging smoothly from the spine shadow
    let ribbon = makeSpineBookmark(cx: cx, topY: baseY + 34, bottomY: baseY - 62, halfWidth: 12.5)

    switch variant {
    case .light:
        // Pure deep obsidian black canvas (smooth vertical finish, zero banding!)
        let bg = [
            CGColor(red: 0.047, green: 0.047, blue: 0.052, alpha: 1.0),
            CGColor(red: 0.000, green: 0.000, blue: 0.000, alpha: 1.0)
        ] as CFArray
        if let g = CGGradient(colorsSpace: space, colors: bg, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: 512, y: 1024), end: CGPoint(x: 512, y: 0), options: [])
        }

        // Translucent frosted secondary folio
        ctx.setFillColor(CGColor(red: 1.0, green: 0.99, blue: 0.97, alpha: 0.20))
        ctx.addPath(backL)
        ctx.fillPath()
        ctx.addPath(backR)
        ctx.fillPath()

        // Warm champagne-gold spine bookmark ribbon (fades out cleanly into spine crease at top)
        fillLinear(
            ctx: ctx, path: ribbon,
            colors: [
                CGColor(red: 0.925, green: 0.796, blue: 0.525, alpha: 0.0),
                CGColor(red: 0.925, green: 0.796, blue: 0.525, alpha: 1.0),
                CGColor(red: 0.780, green: 0.635, blue: 0.365, alpha: 1.0)
            ],
            start: CGPoint(x: cx, y: baseY + 34), end: CGPoint(x: cx, y: baseY - 62), space: space
        )

        // Crisp luminous pearl-white open pages
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 34, color: CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.72))
        ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0))
        ctx.addPath(left)
        ctx.fillPath()
        ctx.addPath(right)
        ctx.fillPath()
        ctx.restoreGState()

        fillLinear(
            ctx: ctx, path: left,
            colors: [CGColor(red: 0.998, green: 0.996, blue: 0.992, alpha: 1.0), CGColor(red: 0.902, green: 0.892, blue: 0.870, alpha: 1.0)],
            start: CGPoint(x: 230, y: 710), end: CGPoint(x: 500, y: 336), space: space
        )
        fillLinear(
            ctx: ctx, path: right,
            colors: [CGColor(red: 0.994, green: 0.992, blue: 0.988, alpha: 1.0), CGColor(red: 0.884, green: 0.874, blue: 0.852, alpha: 1.0)],
            start: CGPoint(x: 794, y: 710), end: CGPoint(x: 524, y: 336), space: space
        )

    case .dark:
        // Pure pitch black canvas
        let bg = [
            CGColor(red: 0.024, green: 0.024, blue: 0.028, alpha: 1.0),
            CGColor(red: 0.000, green: 0.000, blue: 0.000, alpha: 1.0)
        ] as CFArray
        if let g = CGGradient(colorsSpace: space, colors: bg, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: 512, y: 1024), end: CGPoint(x: 512, y: 0), options: [])
        }

        ctx.setFillColor(CGColor(red: 0.96, green: 0.95, blue: 0.93, alpha: 0.17))
        ctx.addPath(backL)
        ctx.fillPath()
        ctx.addPath(backR)
        ctx.fillPath()

        fillLinear(
            ctx: ctx, path: ribbon,
            colors: [
                CGColor(red: 0.898, green: 0.765, blue: 0.494, alpha: 0.0),
                CGColor(red: 0.898, green: 0.765, blue: 0.494, alpha: 1.0),
                CGColor(red: 0.745, green: 0.600, blue: 0.340, alpha: 1.0)
            ],
            start: CGPoint(x: cx, y: baseY + 34), end: CGPoint(x: cx, y: baseY - 62), space: space
        )

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 32, color: CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.80))
        ctx.setFillColor(CGColor(red: 0.95, green: 0.94, blue: 0.92, alpha: 1.0))
        ctx.addPath(left)
        ctx.fillPath()
        ctx.addPath(right)
        ctx.fillPath()
        ctx.restoreGState()

        fillLinear(
            ctx: ctx, path: left,
            colors: [CGColor(red: 0.965, green: 0.960, blue: 0.950, alpha: 1.0), CGColor(red: 0.845, green: 0.835, blue: 0.812, alpha: 1.0)],
            start: CGPoint(x: 230, y: 710), end: CGPoint(x: 500, y: 336), space: space
        )
        fillLinear(
            ctx: ctx, path: right,
            colors: [CGColor(red: 0.955, green: 0.950, blue: 0.940, alpha: 1.0), CGColor(red: 0.825, green: 0.815, blue: 0.792, alpha: 1.0)],
            start: CGPoint(x: 794, y: 710), end: CGPoint(x: 524, y: 336), space: space
        )

    case .tinted:
        ctx.setFillColor(CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 1.0))
        ctx.fill(CGRect(x: 0, y: 0, width: dim, height: dim))

        ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.30))
        ctx.addPath(backL)
        ctx.fillPath()
        ctx.addPath(backR)
        ctx.fillPath()

        ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.72))
        ctx.addPath(ribbon)
        ctx.fillPath()

        ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0))
        ctx.addPath(left)
        ctx.fillPath()
        ctx.addPath(right)
        ctx.fillPath()
    }

    guard let image = ctx.makeImage(),
          let dest = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "AppIcon", code: 2)
    }
    CGImageDestinationAddImage(dest, image, nil)
    if !CGImageDestinationFinalize(dest) { throw NSError(domain: "AppIcon", code: 3) }
}

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/Assets.xcassets/AppIcon.appiconset"
try FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
try renderIcon(variant: .light, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-1024.png"))
try renderIcon(variant: .dark, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-Dark-1024.png"))
try renderIcon(variant: .tinted, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-Tinted-1024.png"))
print("Rendered ultra-clean v2.1.0 black-background AppIcon variants into \(outDir)")
