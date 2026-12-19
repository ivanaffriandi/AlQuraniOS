import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Refined ultra-minimalist Al-Qur'an AppIcon:
// Clean continuous-curve open Mushaf silhouette (zero clutter, zero harsh lines)
// crowned with a balanced four-point champagne-gold light star, optically centered
// for iOS 26 / 27 Liquid Glass squircle masks.

enum IconVariant {
    case light
    case dark
    case tinted
}

func makeSmoothPageWing(cx: CGFloat, spineBottomY: CGFloat, wingW: CGFloat, pageH: CGFloat, side: CGFloat) -> CGPath {
    let p = CGMutablePath()
    let sx = cx + side * 16
    let topSpineY = spineBottomY + pageH - 22
    let outerX = sx + side * wingW
    let outerBottomY = spineBottomY + 46
    let outerTopY = outerBottomY + pageH - 12
    let outerTopX = outerX - side * 14
    let rBottom: CGFloat = 44
    let rTop: CGFloat = 44

    // Bottom spine rounded start
    p.move(to: CGPoint(x: sx, y: spineBottomY + 26))
    p.addQuadCurve(
        to: CGPoint(x: sx + side * 24, y: spineBottomY + 12),
        control: CGPoint(x: sx, y: spineBottomY + 4)
    )
    // Silky smooth bottom arch into outer bottom edge
    p.addCurve(
        to: CGPoint(x: outerX - side * rBottom, y: outerBottomY),
        control1: CGPoint(x: sx + side * (wingW * 0.42), y: spineBottomY + 38),
        control2: CGPoint(x: outerX - side * (wingW * 0.34), y: outerBottomY - 4)
    )
    p.addQuadCurve(
        to: CGPoint(x: outerX, y: outerBottomY + rBottom),
        control: CGPoint(x: outerX, y: outerBottomY + 2)
    )

    // Smooth vertical outer edge
    p.addLine(to: CGPoint(x: outerTopX, y: outerTopY - rTop))

    // Tangent-matched top outer corner (zero bump!)
    p.addQuadCurve(
        to: CGPoint(x: outerTopX - side * (rTop + 8), y: outerTopY + 14),
        control: CGPoint(x: outerTopX - side * 4, y: outerTopY + 14)
    )
    // Graceful continuous crest sweeping down to upper spine
    p.addCurve(
        to: CGPoint(x: sx + side * 22, y: topSpineY + 12),
        control1: CGPoint(x: outerTopX - side * (wingW * 0.38), y: outerTopY + 16),
        control2: CGPoint(x: sx + side * (wingW * 0.38), y: topSpineY + 30)
    )
    p.addQuadCurve(
        to: CGPoint(x: sx, y: topSpineY - 12),
        control: CGPoint(x: sx, y: topSpineY + 4)
    )
    p.closeSubpath()
    return p
}

func makeFourPointStar(center: CGPoint, radius: CGFloat, innerRatio: CGFloat = 0.22) -> CGPath {
    let p = CGMutablePath()
    let r = radius
    let k = radius * innerRatio
    p.move(to: CGPoint(x: center.x, y: center.y + r))
    p.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y), control: CGPoint(x: center.x + k, y: center.y + k))
    p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r), control: CGPoint(x: center.x + k, y: center.y - k))
    p.addQuadCurve(to: CGPoint(x: center.x - r, y: center.y), control: CGPoint(x: center.x - k, y: center.y - k))
    p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + r), control: CGPoint(x: center.x - k, y: center.y + k))
    p.closeSubpath()
    return p
}

func renderIcon(variant: IconVariant, outURL: URL) throws {
    let dim = 1024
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
        throw NSError(domain: "AppIcon", code: 1)
    }

    let cx: CGFloat = 512
    let spineBottomY: CGFloat = 290
    let wingW: CGFloat = 278
    let pageH: CGFloat = 316
    let starCenter = CGPoint(x: cx, y: 718)

    let leftPage = makeSmoothPageWing(cx: cx, spineBottomY: spineBottomY, wingW: wingW, pageH: pageH, side: -1)
    let rightPage = makeSmoothPageWing(cx: cx, spineBottomY: spineBottomY, wingW: wingW, pageH: pageH, side: 1)
    let star = makeFourPointStar(center: starCenter, radius: 46, innerRatio: 0.21)

    switch variant {
    case .light:
        let bgColors = [
            CGColor(red: 0.980, green: 0.974, blue: 0.961, alpha: 1.0),
            CGColor(red: 0.922, green: 0.910, blue: 0.882, alpha: 1.0)
        ] as CFArray
        if let grad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(grad, start: CGPoint(x: 512, y: 1024), end: CGPoint(x: 512, y: 0), options: [])
        }
        let halo = [
            CGColor(red: 0.78, green: 0.68, blue: 0.48, alpha: 0.24),
            CGColor(red: 0.78, green: 0.68, blue: 0.48, alpha: 0.0)
        ] as CFArray
        if let rad = CGGradient(colorsSpace: colorSpace, colors: halo, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(rad, startCenter: starCenter, startRadius: 0, endCenter: starCenter, endRadius: 420, options: [])
        }

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 40, color: CGColor(red: 0.07, green: 0.13, blue: 0.10, alpha: 0.14))
        ctx.setFillColor(CGColor(red: 0.106, green: 0.220, blue: 0.157, alpha: 1.0))
        ctx.addPath(leftPage)
        ctx.fillPath()
        ctx.addPath(rightPage)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.setFillColor(CGColor(red: 0.745, green: 0.580, blue: 0.290, alpha: 1.0))
        ctx.addPath(star)
        ctx.fillPath()

    case .dark:
        let bgColors = [
            CGColor(red: 0.062, green: 0.102, blue: 0.082, alpha: 1.0),
            CGColor(red: 0.018, green: 0.025, blue: 0.022, alpha: 1.0)
        ] as CFArray
        if let grad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(grad, start: CGPoint(x: 512, y: 1024), end: CGPoint(x: 512, y: 0), options: [])
        }
        let halo = [
            CGColor(red: 0.52, green: 0.78, blue: 0.62, alpha: 0.20),
            CGColor(red: 0.52, green: 0.78, blue: 0.62, alpha: 0.0)
        ] as CFArray
        if let rad = CGGradient(colorsSpace: colorSpace, colors: halo, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(rad, startCenter: starCenter, startRadius: 0, endCenter: starCenter, endRadius: 430, options: [])
        }

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 42, color: CGColor(red: 0.58, green: 0.80, blue: 0.66, alpha: 0.18))
        ctx.setFillColor(CGColor(red: 0.902, green: 0.933, blue: 0.906, alpha: 0.98))
        ctx.addPath(leftPage)
        ctx.fillPath()
        ctx.addPath(rightPage)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.setFillColor(CGColor(red: 0.910, green: 0.768, blue: 0.494, alpha: 1.0))
        ctx.addPath(star)
        ctx.fillPath()

    case .tinted:
        ctx.setFillColor(CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 1.0))
        ctx.fill(CGRect(x: 0, y: 0, width: dim, height: dim))

        ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0))
        ctx.addPath(leftPage)
        ctx.fillPath()
        ctx.addPath(rightPage)
        ctx.fillPath()
        ctx.addPath(star)
        ctx.fillPath()
    }

    guard let image = ctx.makeImage(),
          let dest = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "AppIcon", code: 2)
    }
    CGImageDestinationAddImage(dest, image, nil)
    if !CGImageDestinationFinalize(dest) {
        throw NSError(domain: "AppIcon", code: 3)
    }
}

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/Assets.xcassets/AppIcon.appiconset"
try FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
try renderIcon(variant: .light, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-1024.png"))
try renderIcon(variant: .dark, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-Dark-1024.png"))
try renderIcon(variant: .tinted, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-Tinted-1024.png"))
print("Rendered refined minimalist AppIcon variants into \(outDir)")
