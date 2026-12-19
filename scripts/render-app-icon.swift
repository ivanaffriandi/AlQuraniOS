import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Apple-Design-Award inspired ultra-minimalist Al-Qur'an AppIcon (v1.9.0):
// Iconic layered open Mushaf in luminous pearl ivory floating over a serene sapphire-sky canvas
// (Light), serene midnight sapphire slate (Dark), and HIG pure white-on-black (Tinted).
// Mathematically tangent-continuous arcs, zero radial-gradient holes, zero visual clutter.

enum IconVariant {
    case light
    case dark
    case tinted
}

/// Builds a razor-clean, tangent-continuous open-book wing (flat spine crease -> gentle upward arc -> soft rounded outer top).
func makeBookWing(cx: CGFloat, baseY: CGFloat, gap: CGFloat, w: CGFloat, h: CGFloat, lift: CGFloat, side: CGFloat) -> CGPath {
    let p = CGMutablePath()
    let x0 = cx + side * gap
    let x1 = x0 + side * w
    let r: CGFloat = 38

    // Start along vertical inner edge near bottom spine
    p.move(to: CGPoint(x: x0, y: baseY + r))
    // Inner-bottom rounded corner
    p.addQuadCurve(to: CGPoint(x: x0 + side * (r * 0.72), y: baseY), control: CGPoint(x: x0, y: baseY))
    // Smooth bottom sweep rising slightly toward the outer edge
    p.addCurve(
        to: CGPoint(x: x1 - side * r, y: baseY + lift),
        control1: CGPoint(x: x0 + side * (w * 0.44), y: baseY + lift * 0.12),
        control2: CGPoint(x: x1 - side * (w * 0.42), y: baseY + lift * 0.92)
    )
    // Outer-bottom corner (exact horizontal tangent!)
    p.addQuadCurve(to: CGPoint(x: x1, y: baseY + lift + r), control: CGPoint(x: x1, y: baseY + lift))
    // Clean straight outer vertical edge
    p.addLine(to: CGPoint(x: x1, y: baseY + lift + h - r))
    // Outer-top corner (exact vertical-to-horizontal tangent!)
    p.addQuadCurve(to: CGPoint(x: x1 - side * r, y: baseY + lift + h), control: CGPoint(x: x1, y: baseY + lift + h))
    // Graceful upper page crest dipping smoothly into spine center
    p.addCurve(
        to: CGPoint(x: x0 + side * (r * 0.72), y: baseY + h),
        control1: CGPoint(x: x1 - side * (w * 0.42), y: baseY + lift + h),
        control2: CGPoint(x: x0 + side * (w * 0.44), y: baseY + h + lift * 0.08)
    )
    // Inner-top corner
    p.addQuadCurve(to: CGPoint(x: x0, y: baseY + h - r * 0.95), control: CGPoint(x: x0, y: baseY + h))
    p.closeSubpath()
    return p
}

/// Delicate four-point celestial star.
func makeStar(center: CGPoint, radius: CGFloat, pinch: CGFloat = 0.16) -> CGPath {
    let p = CGMutablePath()
    let r = radius
    let k = radius * pinch
    p.move(to: CGPoint(x: center.x, y: center.y + r))
    p.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y), control: CGPoint(x: center.x + k, y: center.y + k))
    p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r), control: CGPoint(x: center.x + k, y: center.y - k))
    p.addQuadCurve(to: CGPoint(x: center.x - r, y: center.y), control: CGPoint(x: center.x - k, y: center.y - k))
    p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + r), control: CGPoint(x: center.x - k, y: center.y + k))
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

    let cx: CGFloat = 512
    let baseY: CGFloat = 290
    let w: CGFloat = 282
    let h: CGFloat = 304
    let gap: CGFloat = 17
    let lift: CGFloat = 54
    let starCenter = CGPoint(x: cx, y: 742)

    // Subtle secondary folio peeking underneath for tactile editorial depth
    let backL = makeBookWing(cx: cx, baseY: baseY - 30, gap: gap - 2, w: w + 16, h: h - 14, lift: lift - 4, side: -1)
    let backR = makeBookWing(cx: cx, baseY: baseY - 30, gap: gap - 2, w: w + 16, h: h - 14, lift: lift - 4, side: 1)

    // Primary open pages
    let left = makeBookWing(cx: cx, baseY: baseY, gap: gap, w: w, h: h, lift: lift, side: -1)
    let right = makeBookWing(cx: cx, baseY: baseY, gap: gap, w: w, h: h, lift: lift, side: 1)
    let star = makeStar(center: starCenter, radius: 52, pinch: 0.16)

    // Ultra-subtle center crescent cradle arc beneath the pages (suggests calm harmony / rehal)
    let stand = CGMutablePath()
    stand.move(to: CGPoint(x: cx - 122, y: 212))
    stand.addQuadCurve(to: CGPoint(x: cx + 122, y: 212), control: CGPoint(x: cx, y: 176))

    switch variant {
    case .light:
        // Iconic luminous sapphire-cerulean sky gradient (stands out crisply on any iOS wallpaper!)
        let bg = [
            CGColor(red: 0.255, green: 0.506, blue: 0.941, alpha: 1.0), // radiant sky sapphire
            CGColor(red: 0.114, green: 0.294, blue: 0.678, alpha: 1.0)  // serene royal cobalt
        ] as CFArray
        if let g = CGGradient(colorsSpace: space, colors: bg, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: 512, y: 1024), end: CGPoint(x: 512, y: 0), options: [])
        }
        // Soft diffused sunlit top glow (startRadius: 0 so NO center dot!)
        let glow = [
            CGColor(red: 0.72, green: 0.86, blue: 1.0, alpha: 0.36),
            CGColor(red: 0.72, green: 0.86, blue: 1.0, alpha: 0.0)
        ] as CFArray
        if let rg = CGGradient(colorsSpace: space, colors: glow, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(rg, startCenter: CGPoint(x: cx, y: 780), startRadius: 0, endCenter: CGPoint(x: cx, y: 780), endRadius: 520, options: [])
        }

        // Translucent frosted back folio
        ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.28))
        ctx.addPath(backL)
        ctx.fillPath()
        ctx.addPath(backR)
        ctx.fillPath()

        // Luminous warm-ivory front open pages with crisp soft shadow
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 42, color: CGColor(red: 0.04, green: 0.12, blue: 0.32, alpha: 0.30))
        ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0))
        ctx.addPath(left)
        ctx.fillPath()
        ctx.addPath(right)
        ctx.fillPath()
        ctx.restoreGState()

        fillLinear(
            ctx: ctx, path: left,
            colors: [CGColor(red: 1.0, green: 0.998, blue: 0.992, alpha: 1.0), CGColor(red: 0.886, green: 0.925, blue: 0.984, alpha: 1.0)],
            start: CGPoint(x: 240, y: 660), end: CGPoint(x: 500, y: 290), space: space
        )
        fillLinear(
            ctx: ctx, path: right,
            colors: [CGColor(red: 0.992, green: 0.994, blue: 1.0, alpha: 1.0), CGColor(red: 0.862, green: 0.906, blue: 0.976, alpha: 1.0)],
            start: CGPoint(x: 784, y: 660), end: CGPoint(x: 524, y: 290), space: space
        )

        // Subtle champagne-gold accent star & minimal curved base line
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 20, color: CGColor(red: 1.0, green: 0.86, blue: 0.56, alpha: 0.45))
        ctx.setFillColor(CGColor(red: 0.965, green: 0.835, blue: 0.533, alpha: 1.0))
        ctx.addPath(star)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.36))
        ctx.setLineWidth(14)
        ctx.setLineCap(.round)
        ctx.addPath(stand)
        ctx.strokePath()

    case .dark:
        // Calm midnight sapphire slate (matching Minimal Dark #111824)
        let bg = [
            CGColor(red: 0.094, green: 0.145, blue: 0.224, alpha: 1.0),
            CGColor(red: 0.047, green: 0.075, blue: 0.125, alpha: 1.0)
        ] as CFArray
        if let g = CGGradient(colorsSpace: space, colors: bg, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: 512, y: 1024), end: CGPoint(x: 512, y: 0), options: [])
        }
        let glow = [
            CGColor(red: 0.447, green: 0.675, blue: 1.0, alpha: 0.24),
            CGColor(red: 0.447, green: 0.675, blue: 1.0, alpha: 0.0)
        ] as CFArray
        if let rg = CGGradient(colorsSpace: space, colors: glow, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(rg, startCenter: CGPoint(x: cx, y: 650), startRadius: 0, endCenter: CGPoint(x: cx, y: 650), endRadius: 480, options: [])
        }

        // Subtle sky-blue back folio
        ctx.setFillColor(CGColor(red: 0.447, green: 0.675, blue: 1.0, alpha: 0.26))
        ctx.addPath(backL)
        ctx.fillPath()
        ctx.addPath(backR)
        ctx.fillPath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 36, color: CGColor(red: 0.45, green: 0.68, blue: 1.0, alpha: 0.24))
        ctx.setFillColor(CGColor(red: 0.93, green: 0.96, blue: 1.0, alpha: 1.0))
        ctx.addPath(left)
        ctx.fillPath()
        ctx.addPath(right)
        ctx.fillPath()
        ctx.restoreGState()

        fillLinear(
            ctx: ctx, path: left,
            colors: [CGColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 1.0), CGColor(red: 0.76, green: 0.85, blue: 0.97, alpha: 1.0)],
            start: CGPoint(x: 240, y: 660), end: CGPoint(x: 500, y: 290), space: space
        )
        fillLinear(
            ctx: ctx, path: right,
            colors: [CGColor(red: 0.94, green: 0.97, blue: 1.0, alpha: 1.0), CGColor(red: 0.72, green: 0.82, blue: 0.95, alpha: 1.0)],
            start: CGPoint(x: 784, y: 660), end: CGPoint(x: 524, y: 290), space: space
        )

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 24, color: CGColor(red: 0.92, green: 0.79, blue: 0.50, alpha: 0.44))
        ctx.setFillColor(CGColor(red: 0.925, green: 0.796, blue: 0.514, alpha: 1.0))
        ctx.addPath(star)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.setStrokeColor(CGColor(red: 0.447, green: 0.675, blue: 1.0, alpha: 0.36))
        ctx.setLineWidth(14)
        ctx.setLineCap(.round)
        ctx.addPath(stand)
        ctx.strokePath()

    case .tinted:
        ctx.setFillColor(CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 1.0))
        ctx.fill(CGRect(x: 0, y: 0, width: dim, height: dim))

        ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.36))
        ctx.addPath(backL)
        ctx.fillPath()
        ctx.addPath(backR)
        ctx.fillPath()

        ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0))
        ctx.addPath(left)
        ctx.fillPath()
        ctx.addPath(right)
        ctx.fillPath()
        ctx.addPath(star)
        ctx.fillPath()

        ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.55))
        ctx.setLineWidth(14)
        ctx.setLineCap(.round)
        ctx.addPath(stand)
        ctx.strokePath()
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
print("Rendered polished v1.9.0 sapphire & ivory AppIcon variants into \(outDir)")
