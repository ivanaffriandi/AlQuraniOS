import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Museum-Grade Illuminated Thuluth Jali Calligraphic AppIcon Generator (v3.8.0)
// Renders Light (Illuminated Mushaf Vellum & Deep Qalam Ink), Dark (Kiswah Obsidian & 24K Champagne Gold),
// Tinted (Monochrome iOS Tinted), plus all 17 resized iPhone/iPad AppIcon slices.

enum IconVariant {
    case light
    case dark
    case tinted
}

struct MaskData {
    let image: CGImage
    let bbox: CGRect // in pixel coordinates of `image` (top-down)
}

func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
    let t = min(1.0, max(0.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)
}

/// Loads `scripts/thuluth-alquran-mask.png` (white calligraphy on black) and converts luminance
/// into a razor-clean premultiplied white-alpha `CGImage` along with its tight ink bounding box.
func loadCalligraphyMask(path: String) throws -> MaskData {
    let url = URL(fileURLWithPath: path)
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let raw = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        throw NSError(domain: "AppIcon", code: 10, userInfo: [NSLocalizedDescriptionKey: "Missing mask at \(path)"])
    }

    let w = raw.width
    let h = raw.height
    let space = CGColorSpaceCreateDeviceRGB()
    var pixels = [UInt8](repeating: 0, count: w * h * 4)

    guard let readCtx = CGContext(
        data: &pixels,
        width: w,
        height: h,
        bitsPerComponent: 8,
        bytesPerRow: w * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw NSError(domain: "AppIcon", code: 11)
    }
    readCtx.draw(raw, in: CGRect(x: 0, y: 0, width: w, height: h))

    var minX = w, minY = h, maxX = 0, maxY = 0
    var outPixels = [UInt8](repeating: 0, count: w * h * 4)

    for y in 0..<h {
        for x in 0..<w {
            let idx = (y * w + x) * 4
            let r = Double(pixels[idx])
            let g = Double(pixels[idx + 1])
            let b = Double(pixels[idx + 2])
            let lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
            // Crisp smoothstep curve removes faint compression noise while keeping silky anti-aliased curves
            let alpha = smoothstep(0.06, 0.92, lum)
            if alpha > 0.02 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
            let a8 = UInt8(clamping: Int((alpha * 255.0).rounded()))
            // Premultiplied white with alpha = a8
            outPixels[idx] = a8
            outPixels[idx + 1] = a8
            outPixels[idx + 2] = a8
            outPixels[idx + 3] = a8
        }
    }

    guard let maskCtx = CGContext(
        data: &outPixels,
        width: w,
        height: h,
        bitsPerComponent: 8,
        bytesPerRow: w * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ), let maskImg = maskCtx.makeImage() else {
        throw NSError(domain: "AppIcon", code: 12)
    }

    let bbox = CGRect(
        x: CGFloat(minX),
        y: CGFloat(minY),
        width: CGFloat(max(1, maxX - minX + 1)),
        height: CGFloat(max(1, maxY - minY + 1))
    )
    return MaskData(image: maskImg, bbox: bbox)
}

/// Builds a classical 8-pointed Rub el Hizb / Shamsa star polygon path (two overlapping squares rotated 45° or star octagram).
func makeRotatedSquare(center: CGPoint, halfSide: CGFloat, angle: CGFloat, cornerRadius: CGFloat) -> CGPath {
    let rect = CGRect(x: -halfSide, y: -halfSide, width: halfSide * 2, height: halfSide * 2)
    let base = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    var transform = CGAffineTransform(translationX: center.x, y: center.y).rotated(by: angle)
    return base.copy(using: &transform) ?? base
}

/// Builds a delicate 16-petal Shamsa rosette path around `center`.
func makeShamsaRosette(center: CGPoint, innerR: CGFloat, outerR: CGFloat, petals: Int = 16) -> CGPath {
    let path = CGMutablePath()
    let step = (CGFloat.pi * 2.0) / CGFloat(petals)
    for i in 0..<petals {
        let a0 = CGFloat(i) * step
        let aMid = a0 + step * 0.5
        let a1 = a0 + step

        let p0 = CGPoint(x: center.x + cos(a0) * innerR, y: center.y + sin(a0) * innerR)
        let tip = CGPoint(x: center.x + cos(aMid) * outerR, y: center.y + sin(aMid) * outerR)
        let p1 = CGPoint(x: center.x + cos(a1) * innerR, y: center.y + sin(a1) * innerR)

        let c1 = CGPoint(
            x: center.x + cos(a0 + step * 0.22) * (innerR + (outerR - innerR) * 0.72),
            y: center.y + sin(a0 + step * 0.22) * (innerR + (outerR - innerR) * 0.72)
        )
        let c2 = CGPoint(
            x: center.x + cos(a1 - step * 0.22) * (innerR + (outerR - innerR) * 0.72),
            y: center.y + sin(a1 - step * 0.22) * (innerR + (outerR - innerR) * 0.72)
        )

        if i == 0 {
            path.move(to: p0)
        }
        path.addQuadCurve(to: tip, control: c1)
        path.addQuadCurve(to: p1, control: c2)
    }
    path.closeSubpath()
    return path
}

/// Draws subtle illuminated Shamsa & Rub el Hizb geometric filigree behind the Thuluth Jali calligraphy.
func drawSacredShamsaFiligree(ctx: CGContext, center: CGPoint, primaryStroke: CGColor, secondaryStroke: CGColor, jewelFill: CGColor) {
    ctx.saveGState()
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    // Outer Rub el Hizb (two overlapping rounded squares at 0° and 45°)
    let sqHalf: CGFloat = 336
    let sq0 = makeRotatedSquare(center: center, halfSide: sqHalf, angle: 0, cornerRadius: 28)
    let sq45 = makeRotatedSquare(center: center, halfSide: sqHalf, angle: .pi / 4.0, cornerRadius: 28)

    ctx.setStrokeColor(secondaryStroke)
    ctx.setLineWidth(2.2)
    ctx.addPath(sq0)
    ctx.strokePath()
    ctx.addPath(sq45)
    ctx.strokePath()

    // Fine inner Rub el Hizb echo
    let sqInnerHalf: CGFloat = 322
    let sqIn0 = makeRotatedSquare(center: center, halfSide: sqInnerHalf, angle: 0, cornerRadius: 24)
    let sqIn45 = makeRotatedSquare(center: center, halfSide: sqInnerHalf, angle: .pi / 4.0, cornerRadius: 24)
    ctx.setStrokeColor(secondaryStroke.copy(alpha: secondaryStroke.alpha * 0.55) ?? secondaryStroke)
    ctx.setLineWidth(1.2)
    ctx.addPath(sqIn0)
    ctx.strokePath()
    ctx.addPath(sqIn45)
    ctx.strokePath()

    // 24-petal Shamsa scalloped medallion ring
    let rosette = makeShamsaRosette(center: center, innerR: 382, outerR: 404, petals: 24)
    ctx.setStrokeColor(primaryStroke)
    ctx.setLineWidth(2.0)
    ctx.addPath(rosette)
    ctx.strokePath()

    // Inner circular manuscript compass ring
    let ringR: CGFloat = 368
    ctx.setStrokeColor(secondaryStroke)
    ctx.setLineWidth(1.6)
    ctx.strokeEllipse(in: CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2))

    // 8 cardinal & intercardinal diamond jewels along the outer ring
    let jewelOrbit: CGFloat = 434
    let jewelSize: CGFloat = 6.5
    ctx.setFillColor(jewelFill)
    for i in 0..<8 {
        let angle = CGFloat(i) * (.pi / 4.0)
        let jx = center.x + cos(angle) * jewelOrbit
        let jy = center.y + sin(angle) * jewelOrbit
        let diamond = makeRotatedSquare(center: CGPoint(x: jx, y: jy), halfSide: jewelSize, angle: .pi / 4.0, cornerRadius: 1.2)
        ctx.addPath(diamond)
        ctx.fillPath()
    }

    ctx.restoreGState()
}

/// Applies deterministic triangular micro-dither (+/- 1 LSB) to eliminate 8-bit gradient banding on OLED screens.
func applyAntiBandingMicroDither(buffer: inout [UInt8], width: Int, height: Int) {
    var state: UInt64 = 0x9E3779B97F4A7C15
    @inline(__always) func nextRand() -> Double {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        z = z ^ (z >> 31)
        return Double(z & 0xFFFF) / 65535.0
    }

    for i in stride(from: 0, to: width * height * 4, by: 4) {
        let tri = (nextRand() - nextRand()) * 0.85
        for c in 0..<3 {
            let v = Double(buffer[i + c]) + tri
            buffer[i + c] = UInt8(clamping: Int(v.rounded()))
        }
    }
}

/// Computes destination rect in CoreGraphics bottom-up coordinates so the ink bbox of `mask`
/// is scaled to `targetHeight` and optically centered at `(centerX, centerY)`.
func computeCalligraphyDestRect(mask: MaskData, targetHeight: CGFloat, centerX: CGFloat, centerY: CGFloat) -> CGRect {
    let imgW = CGFloat(mask.image.width)
    let imgH = CGFloat(mask.image.height)
    let scale = targetHeight / mask.bbox.height

    let destW = imgW * scale
    let destH = imgH * scale

    // In CGImage top-down pixel coordinates, bbox center is:
    let bboxCenterX = mask.bbox.midX
    // Convert top-down Y to CoreGraphics bottom-up Y within the drawn image rect:
    let bboxCenterYBottomUp = imgH - mask.bbox.midY

    let originX = centerX - bboxCenterX * scale
    let originY = centerY - bboxCenterYBottomUp * scale
    return CGRect(x: originX, y: originY, width: destW, height: destH)
}

/// Draws the calligraphy mask filled with a multi-stop linear gradient.
func drawGradientMaskedCalligraphy(
    ctx: CGContext,
    maskImage: CGImage,
    destRect: CGRect,
    colors: [CGColor],
    locations: [CGFloat],
    start: CGPoint,
    end: CGPoint,
    space: CGColorSpace
) {
    ctx.saveGState()
    ctx.clip(to: destRect, mask: maskImage)
    if let grad = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: locations) {
        ctx.drawLinearGradient(grad, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    ctx.restoreGState()
}

/// Draws the calligraphy mask filled with a solid color (used for crisp drop shadows / rim highlights).
func drawSolidMaskedCalligraphy(
    ctx: CGContext,
    maskImage: CGImage,
    destRect: CGRect,
    color: CGColor,
    shadowOffset: CGSize? = nil,
    shadowBlur: CGFloat = 0,
    shadowColor: CGColor? = nil
) {
    let dim = ctx.width
    let space = CGColorSpaceCreateDeviceRGB()
    // Render tinted silhouette in an offscreen layer so CGContext shadow wraps cleanly around alpha
    guard let layer = CGContext(
        data: nil,
        width: dim,
        height: dim,
        bitsPerComponent: 8,
        bytesPerRow: dim * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return }
    layer.interpolationQuality = .high
    layer.clip(to: destRect, mask: maskImage)
    layer.setFillColor(color)
    layer.fill(CGRect(x: 0, y: 0, width: dim, height: dim))
    guard let silhouette = layer.makeImage() else { return }

    ctx.saveGState()
    if let sOff = shadowOffset, let sCol = shadowColor {
        ctx.setShadow(offset: sOff, blur: shadowBlur, color: sCol)
    }
    ctx.draw(silhouette, in: CGRect(x: 0, y: 0, width: dim, height: dim))
    ctx.restoreGState()
}

func savePNG(_ image: CGImage, to url: URL) throws {
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "AppIcon", code: 20)
    }
    CGImageDestinationAddImage(dest, image, nil)
    if !CGImageDestinationFinalize(dest) {
        throw NSError(domain: "AppIcon", code: 21)
    }
}

func renderMasterIcon(variant: IconVariant, mask: MaskData, outURL: URL) throws -> CGImage {
    let dim = 1024
    let space = CGColorSpaceCreateDeviceRGB()
    var pixelBuffer = [UInt8](repeating: 0, count: dim * dim * 4)

    guard let ctx = CGContext(
        data: &pixelBuffer,
        width: dim,
        height: dim,
        bitsPerComponent: 8,
        bytesPerRow: dim * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw NSError(domain: "AppIcon", code: 2)
    }
    ctx.interpolationQuality = .high
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    let center = CGPoint(x: 512, y: 512)
    // Enlarged, commanding Thuluth Jali presence (738pt height vs ~680pt previously), optically balanced vertically
    let calligRect = computeCalligraphyDestRect(mask: mask, targetHeight: 734, centerX: 512, centerY: 508)

    switch variant {
    case .light:
        // 1. Warm Royal Illuminated Mushaf Vellum Canvas (#FCF9F2 -> #EDE2CC)
        let bgColors = [
            CGColor(red: 0.992, green: 0.980, blue: 0.953, alpha: 1.0),
            CGColor(red: 0.969, green: 0.945, blue: 0.896, alpha: 1.0),
            CGColor(red: 0.918, green: 0.876, blue: 0.796, alpha: 1.0)
        ] as CFArray
        let bgLocs: [CGFloat] = [0.0, 0.58, 1.0]
        if let rad = CGGradient(colorsSpace: space, colors: bgColors, locations: bgLocs) {
            ctx.drawRadialGradient(
                rad,
                startCenter: CGPoint(x: 512, y: 560),
                startRadius: 20,
                endCenter: center,
                endRadius: 740,
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }
        applyAntiBandingMicroDither(buffer: &pixelBuffer, width: dim, height: dim)

        // 2. Whisper-Fine Illuminated Champagne-Gold Shamsa & Rub el Hizb Medallion
        drawSacredShamsaFiligree(
            ctx: ctx,
            center: center,
            primaryStroke: CGColor(red: 0.745, green: 0.584, blue: 0.294, alpha: 0.34),
            secondaryStroke: CGColor(red: 0.745, green: 0.584, blue: 0.294, alpha: 0.22),
            jewelFill: CGColor(red: 0.760, green: 0.592, blue: 0.282, alpha: 0.52)
        )

        // 3. Subtle Warm Antique-Gold Embossed Offset Rim + Soft Vellum Contact Shadow
        let goldRimRect = calligRect.offsetBy(dx: 1.6, dy: -2.0)
        drawSolidMaskedCalligraphy(
            ctx: ctx,
            maskImage: mask.image,
            destRect: goldRimRect,
            color: CGColor(red: 0.812, green: 0.655, blue: 0.345, alpha: 0.55)
        )

        drawSolidMaskedCalligraphy(
            ctx: ctx,
            maskImage: mask.image,
            destRect: calligRect,
            color: CGColor(red: 0.055, green: 0.118, blue: 0.098, alpha: 1.0),
            shadowOffset: CGSize(width: 0, height: -10),
            shadowBlur: 24,
            shadowColor: CGColor(red: 0.28, green: 0.20, blue: 0.08, alpha: 0.18)
        )

        // 4. Rich Royal Kiswah Obsidian-Emerald Qalam Ink Finish across the Thuluth Jali strokes
        drawGradientMaskedCalligraphy(
            ctx: ctx,
            maskImage: mask.image,
            destRect: calligRect,
            colors: [
                CGColor(red: 0.086, green: 0.192, blue: 0.157, alpha: 1.0), // Top emerald-ink luster
                CGColor(red: 0.043, green: 0.098, blue: 0.082, alpha: 1.0), // Deep velvety qalam core
                CGColor(red: 0.075, green: 0.157, blue: 0.129, alpha: 1.0), // Mid stroke richness
                CGColor(red: 0.031, green: 0.067, blue: 0.055, alpha: 1.0)  // Grounded ink base
            ],
            locations: [0.0, 0.38, 0.72, 1.0],
            start: CGPoint(x: 260, y: 880),
            end: CGPoint(x: 760, y: 150),
            space: space
        )

    case .dark:
        // 1. Deep Royal Kiswah Obsidian Velvet Canvas (#111716 -> #050708 -> #010202)
        let bgColors = [
            CGColor(red: 0.082, green: 0.106, blue: 0.098, alpha: 1.0),
            CGColor(red: 0.031, green: 0.039, blue: 0.043, alpha: 1.0),
            CGColor(red: 0.008, green: 0.010, blue: 0.012, alpha: 1.0)
        ] as CFArray
        let bgLocs: [CGFloat] = [0.0, 0.56, 1.0]
        if let rad = CGGradient(colorsSpace: space, colors: bgColors, locations: bgLocs) {
            ctx.drawRadialGradient(
                rad,
                startCenter: CGPoint(x: 512, y: 535),
                startRadius: 16,
                endCenter: center,
                endRadius: 720,
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }

        // Subtle warm golden sanctuary aura behind the calligraphy
        let glowColors = [
            CGColor(red: 0.898, green: 0.733, blue: 0.404, alpha: 0.11),
            CGColor(red: 0.898, green: 0.733, blue: 0.404, alpha: 0.0)
        ] as CFArray
        if let glow = CGGradient(colorsSpace: space, colors: glowColors, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(
                glow,
                startCenter: center,
                startRadius: 10,
                endCenter: center,
                endRadius: 430,
                options: []
            )
        }
        applyAntiBandingMicroDither(buffer: &pixelBuffer, width: dim, height: dim)

        // 2. Whisper-Fine Muted 24K Gold Shamsa & Rub el Hizb Filigree
        drawSacredShamsaFiligree(
            ctx: ctx,
            center: center,
            primaryStroke: CGColor(red: 0.886, green: 0.737, blue: 0.439, alpha: 0.25),
            secondaryStroke: CGColor(red: 0.886, green: 0.737, blue: 0.439, alpha: 0.16),
            jewelFill: CGColor(red: 0.933, green: 0.800, blue: 0.514, alpha: 0.44)
        )

        // 3. Deep Dimensional Obsidian Drop Shadow + Top-Left Specular Pearl Edge
        drawSolidMaskedCalligraphy(
            ctx: ctx,
            maskImage: mask.image,
            destRect: calligRect,
            color: CGColor(red: 0.82, green: 0.66, blue: 0.36, alpha: 1.0),
            shadowOffset: CGSize(width: 0, height: -14),
            shadowBlur: 28,
            shadowColor: CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.78)
        )

        let specularRect = calligRect.offsetBy(dx: -1.2, dy: 1.5)
        drawSolidMaskedCalligraphy(
            ctx: ctx,
            maskImage: mask.image,
            destRect: specularRect,
            color: CGColor(red: 1.0, green: 0.969, blue: 0.875, alpha: 0.45)
        )

        // 4. Hand-Gilded 24K Kiswah Champagne-Gold Calligraphic Sheen
        drawGradientMaskedCalligraphy(
            ctx: ctx,
            maskImage: mask.image,
            destRect: calligRect,
            colors: [
                CGColor(red: 0.992, green: 0.949, blue: 0.827, alpha: 1.0), // Luminous pearl-gold crest
                CGColor(red: 0.918, green: 0.776, blue: 0.482, alpha: 1.0), // Warm 24K champagne gold
                CGColor(red: 0.776, green: 0.604, blue: 0.306, alpha: 1.0), // Rich burnished antique gold
                CGColor(red: 0.949, green: 0.835, blue: 0.569, alpha: 1.0), // Reflected warm gold sheen
                CGColor(red: 0.808, green: 0.639, blue: 0.341, alpha: 1.0)  // Grounded gold base
            ],
            locations: [0.0, 0.28, 0.56, 0.80, 1.0],
            start: CGPoint(x: 250, y: 885),
            end: CGPoint(x: 775, y: 145),
            space: space
        )

    case .tinted:
        // Pure monochrome black & white per Apple iOS 18/26 tinted icon specification
        ctx.setFillColor(CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 1.0))
        ctx.fill(CGRect(x: 0, y: 0, width: dim, height: dim))

        drawSacredShamsaFiligree(
            ctx: ctx,
            center: center,
            primaryStroke: CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.22),
            secondaryStroke: CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.14),
            jewelFill: CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.36)
        )

        drawSolidMaskedCalligraphy(
            ctx: ctx,
            maskImage: mask.image,
            destRect: calligRect,
            color: CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
        )
    }

    guard let finalImage = ctx.makeImage() else {
        throw NSError(domain: "AppIcon", code: 3)
    }
    try savePNG(finalImage, to: outURL)
    return finalImage
}

func writeResizedIcon(source: CGImage, pixelSize: Int, outURL: URL) throws {
    let space = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: pixelSize,
        height: pixelSize,
        bitsPerComponent: 8,
        bytesPerRow: pixelSize * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw NSError(domain: "AppIcon", code: 30)
    }
    ctx.interpolationQuality = .high
    ctx.draw(source, in: CGRect(x: 0, y: 0, width: pixelSize, height: pixelSize))
    guard let scaled = ctx.makeImage() else {
        throw NSError(domain: "AppIcon", code: 31)
    }
    try savePNG(scaled, to: outURL)
}

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/Assets.xcassets/AppIcon.appiconset"
let maskPath = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "scripts/thuluth-alquran-mask.png"

try FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
let mask = try loadCalligraphyMask(path: maskPath)

let lightMaster = try renderMasterIcon(variant: .light, mask: mask, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-1024.png"))
_ = try renderMasterIcon(variant: .dark, mask: mask, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-Dark-1024.png"))
_ = try renderMasterIcon(variant: .tinted, mask: mask, outURL: URL(fileURLWithPath: "\(outDir)/AppIcon-Tinted-1024.png"))

// Regenerate all 17 iPhone & iPad icon slices referenced in Contents.json
let slices: [(String, Int)] = [
    ("AppIcon-20@2x.png", 40),
    ("AppIcon-20@3x.png", 60),
    ("AppIcon-29@2x.png", 58),
    ("AppIcon-29@3x.png", 87),
    ("AppIcon-40@2x.png", 80),
    ("AppIcon-40@3x.png", 120),
    ("AppIcon-60@2x.png", 120),
    ("AppIcon-60@3x.png", 180),
    ("AppIcon-20~ipad.png", 20),
    ("AppIcon-20@2x~ipad.png", 40),
    ("AppIcon-29~ipad.png", 29),
    ("AppIcon-29@2x~ipad.png", 58),
    ("AppIcon-40~ipad.png", 40),
    ("AppIcon-40@2x~ipad.png", 80),
    ("AppIcon-76~ipad.png", 76),
    ("AppIcon-76@2x~ipad.png", 152),
    ("AppIcon-83.5@2x~ipad.png", 167)
]

for (filename, px) in slices {
    try writeResizedIcon(source: lightMaster, pixelSize: px, outURL: URL(fileURLWithPath: "\(outDir)/\(filename)"))
}

print("Rendered illuminated Thuluth Jali calligraphic AppIcons (Light, Dark, Tinted + 17 slices) into \(outDir)")
