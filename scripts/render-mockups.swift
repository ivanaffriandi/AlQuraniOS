#!/usr/bin/env swift
import Foundation
import CoreGraphics
import CoreImage
import AppKit
import ImageIO
import UniformTypeIdentifiers

// MARK: - 100% Mathematical Non-AI Apple iPhone Pro Titanium Hardware Mockup Renderer

enum TitaniumFinish {
    case natural
    case black
    case white
    case desert

    var outerBandColors: [CGColor] {
        switch self {
        case .natural:
            return [
                rgba(0.84, 0.83, 0.80, 1.0),
                rgba(0.69, 0.68, 0.65, 1.0),
                rgba(0.79, 0.78, 0.75, 1.0),
                rgba(0.58, 0.57, 0.54, 1.0),
                rgba(0.75, 0.74, 0.71, 1.0)
            ]
        case .black:
            return [
                rgba(0.28, 0.28, 0.30, 1.0),
                rgba(0.14, 0.14, 0.16, 1.0),
                rgba(0.22, 0.22, 0.24, 1.0),
                rgba(0.10, 0.10, 0.11, 1.0),
                rgba(0.20, 0.20, 0.22, 1.0)
            ]
        case .white:
            return [
                rgba(0.95, 0.95, 0.96, 1.0),
                rgba(0.83, 0.84, 0.86, 1.0),
                rgba(0.92, 0.92, 0.94, 1.0),
                rgba(0.76, 0.77, 0.79, 1.0),
                rgba(0.89, 0.90, 0.92, 1.0)
            ]
        case .desert:
            return [
                rgba(0.87, 0.80, 0.72, 1.0),
                rgba(0.72, 0.64, 0.55, 1.0),
                rgba(0.82, 0.75, 0.66, 1.0),
                rgba(0.62, 0.54, 0.46, 1.0),
                rgba(0.78, 0.70, 0.61, 1.0)
            ]
        }
    }

    var buttonColor: CGColor {
        switch self {
        case .natural: return rgba(0.64, 0.63, 0.60, 1.0)
        case .black:   return rgba(0.20, 0.20, 0.22, 1.0)
        case .white:   return rgba(0.80, 0.81, 0.83, 1.0)
        case .desert:  return rgba(0.68, 0.60, 0.51, 1.0)
        }
    }

    var edgeSpecular: CGColor {
        switch self {
        case .black:   return rgba(1.0, 1.0, 1.0, 0.22)
        case .white:   return rgba(1.0, 1.0, 1.0, 0.78)
        default:       return rgba(1.0, 1.0, 1.0, 0.52)
        }
    }

    var antennaColor: CGColor {
        switch self {
        case .black:   return rgba(0.06, 0.06, 0.07, 0.80)
        default:       return rgba(0.45, 0.44, 0.42, 0.42)
        }
    }
}

struct StudioBackdrop {
    let topColor: CGColor
    let bottomColor: CGColor
    let radialGlowColor: CGColor
    let isDark: Bool

    static let galleryWhite = StudioBackdrop(
        topColor: rgba(0.968, 0.968, 0.972, 1.0),
        bottomColor: rgba(0.925, 0.927, 0.935, 1.0),
        radialGlowColor: rgba(1.0, 1.0, 1.0, 0.75),
        isDark: false
    )

    static let warmAlabaster = StudioBackdrop(
        topColor: rgba(0.965, 0.955, 0.935, 1.0),
        bottomColor: rgba(0.915, 0.900, 0.872, 1.0),
        radialGlowColor: rgba(1.0, 0.99, 0.97, 0.72),
        isDark: false
    )

    static let softSage = StudioBackdrop(
        topColor: rgba(0.932, 0.952, 0.938, 1.0),
        bottomColor: rgba(0.875, 0.908, 0.885, 1.0),
        radialGlowColor: rgba(0.99, 1.0, 0.99, 0.62),
        isDark: false
    )

    static let obsidianDark = StudioBackdrop(
        topColor: rgba(0.088, 0.092, 0.104, 1.0),
        bottomColor: rgba(0.042, 0.045, 0.052, 1.0),
        radialGlowColor: rgba(0.24, 0.27, 0.34, 0.28),
        isDark: true
    )

    static let madinahDark = StudioBackdrop(
        topColor: rgba(0.062, 0.096, 0.084, 1.0),
        bottomColor: rgba(0.032, 0.052, 0.046, 1.0),
        radialGlowColor: rgba(0.16, 0.34, 0.27, 0.26),
        isDark: true
    )
}

struct PhonePlacement {
    let screenPath: String
    let finish: TitaniumFinish
    let centerX: CGFloat   // normalized 0...1
    let centerY: CGFloat   // normalized 0...1 (top=0, bottom=1)
    let heightRatio: CGFloat // phone height relative to canvas height
    let shadowStrength: CGFloat
}

func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat) -> CGColor {
    CGColor(colorSpace: CGColorSpaceCreateDeviceRGB(), components: [r, g, b, a])!
}

/// Exact Apple-style continuous rounded rectangle path (squircle feel via smooth cubic curves)
func continuousRoundedRectPath(_ rect: CGRect, radius: CGFloat) -> CGPath {
    let r = min(radius, min(rect.width, rect.height) * 0.5)
    let path = CGMutablePath()
    let minX = rect.minX, midX = rect.midX, maxX = rect.maxX
    let minY = rect.minY, midY = rect.midY, maxY = rect.maxY
    // Apple continuous corners extend ~1.28x tangent length for seamless curvature transition
    let k: CGFloat = 0.4477 * r
    let ext: CGFloat = min(r * 1.24, min(rect.width, rect.height) * 0.48)

    path.move(to: CGPoint(x: midX, y: minY))
    path.addLine(to: CGPoint(x: maxX - ext, y: minY))
    path.addCurve(
        to: CGPoint(x: maxX, y: minY + ext),
        control1: CGPoint(x: maxX - k, y: minY),
        control2: CGPoint(x: maxX, y: minY + k)
    )
    path.addLine(to: CGPoint(x: maxX, y: maxY - ext))
    path.addCurve(
        to: CGPoint(x: maxX - ext, y: maxY),
        control1: CGPoint(x: maxX, y: maxY - k),
        control2: CGPoint(x: maxX - k, y: maxY)
    )
    path.addLine(to: CGPoint(x: minX + ext, y: maxY))
    path.addCurve(
        to: CGPoint(x: minX, y: maxY - ext),
        control1: CGPoint(x: minX + k, y: maxY),
        control2: CGPoint(x: minX, y: maxY - k)
    )
    path.addLine(to: CGPoint(x: minX, y: minY + ext))
    path.addCurve(
        to: CGPoint(x: minX + ext, y: minY),
        control1: CGPoint(x: minX, y: minY + k),
        control2: CGPoint(x: minX + k, y: minY)
    )
    path.closeSubpath()
    return path
}

func loadCGImage(at path: String) -> CGImage? {
    guard let url = URL(fileURLWithPath: path) as CFURL?,
          let src = CGImageSourceCreateWithURL(url, nil) else {
        return nil
    }
    return CGImageSourceCreateImageAtIndex(src, 0, nil)
}

func drawBackdrop(ctx: CGContext, width: CGFloat, height: CGFloat, backdrop: StudioBackdrop) {
    let cs = CGColorSpaceCreateDeviceRGB()
    if let grad = CGGradient(colorsSpace: cs, colors: [backdrop.topColor, backdrop.bottomColor] as CFArray, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            grad,
            start: CGPoint(x: width * 0.5, y: height),
            end: CGPoint(x: width * 0.5, y: 0),
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
        )
    }

    // Subtle overhead studio softbox radial highlight
    let clear = rgba(1, 1, 1, 0)
    if let radial = CGGradient(colorsSpace: cs, colors: [backdrop.radialGlowColor, clear] as CFArray, locations: [0.0, 1.0]) {
        let center = CGPoint(x: width * 0.5, y: height * 0.62)
        ctx.drawRadialGradient(
            radial,
            startCenter: center,
            startRadius: 0,
            endCenter: center,
            endRadius: max(width, height) * 0.68,
            options: []
        )
    }
}

func drawIPhone(
    ctx: CGContext,
    screenImage: CGImage,
    finish: TitaniumFinish,
    centerX: CGFloat,
    centerYFromBottom: CGFloat,
    phoneHeight: CGFloat,
    shadowStrength: CGFloat,
    isDarkBackdrop: Bool
) {
    // True iPhone 16 Pro / 17 Pro aspect ratio (71.5mm × 149.6mm ≈ 0.478, screen ratio ≈ 0.460)
    let screenAspect = CGFloat(screenImage.width) / CGFloat(screenImage.height)
    let bezelRatio: CGFloat = 0.0305 // ultra-thin Pro bezel + Titanium frame
    let screenHeight = phoneHeight * (1.0 - bezelRatio * 2.0)
    let screenWidth = screenHeight * screenAspect
    let bezelThickness = phoneHeight * bezelRatio
    let frameBand = bezelThickness * 0.34
    let phoneWidth = screenWidth + bezelThickness * 2.0

    let outerRect = CGRect(
        x: centerX - phoneWidth * 0.5,
        y: centerYFromBottom - phoneHeight * 0.5,
        width: phoneWidth,
        height: phoneHeight
    )
    let blackGlassRect = outerRect.insetBy(dx: frameBand, dy: frameBand)
    let screenRect = outerRect.insetBy(dx: bezelThickness, dy: bezelThickness)

    let outerRadius = phoneWidth * 0.168
    let blackGlassRadius = outerRadius - frameBand * 0.85
    let screenRadius = outerRadius - bezelThickness * 0.88

    let outerPath = continuousRoundedRectPath(outerRect, radius: outerRadius)
    let blackGlassPath = continuousRoundedRectPath(blackGlassRect, radius: blackGlassRadius)
    let screenPath = continuousRoundedRectPath(screenRect, radius: screenRadius)

    // 1. Multi-layer physical studio drop shadows (wide ambient + mid depth + tight contact)
    let shadowAlphaBase: CGFloat = (isDarkBackdrop ? 0.65 : 0.24) * shadowStrength
    let shadowLayers: [(dx: CGFloat, dy: CGFloat, blur: CGFloat, alpha: CGFloat)] = [
        (0, -phoneHeight * 0.055, phoneHeight * 0.095, shadowAlphaBase * 0.92),
        (0, -phoneHeight * 0.022, phoneHeight * 0.036, shadowAlphaBase * 0.68),
        (0, -phoneHeight * 0.006, phoneHeight * 0.012, shadowAlphaBase * 0.48)
    ]

    for layer in shadowLayers {
        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: layer.dx, height: layer.dy),
            blur: layer.blur,
            color: rgba(0.03, 0.04, 0.06, layer.alpha)
        )
        ctx.addPath(outerPath)
        ctx.setFillColor(rgba(0.06, 0.06, 0.07, 1.0))
        ctx.fillPath()
        ctx.restoreGState()
    }

    // 2. Physical side hardware buttons (Action, Volume Up, Volume Down on left; Power on right)
    let btnW = max(2.5, phoneWidth * 0.0095)
    let btnR = btnW * 0.45
    let buttons: [CGRect] = [
        // Action button (left top)
        CGRect(x: outerRect.minX - btnW * 0.72, y: outerRect.maxY - phoneHeight * 0.215, width: btnW, height: phoneHeight * 0.036),
        // Volume Up
        CGRect(x: outerRect.minX - btnW * 0.72, y: outerRect.maxY - phoneHeight * 0.305, width: btnW, height: phoneHeight * 0.068),
        // Volume Down
        CGRect(x: outerRect.minX - btnW * 0.72, y: outerRect.maxY - phoneHeight * 0.390, width: btnW, height: phoneHeight * 0.068),
        // Power / Side button (right)
        CGRect(x: outerRect.maxX - btnW * 0.28, y: outerRect.maxY - phoneHeight * 0.345, width: btnW, height: phoneHeight * 0.105)
    ]
    ctx.saveGState()
    ctx.setFillColor(finish.buttonColor)
    for b in buttons {
        let bp = CGPath(roundedRect: b, cornerWidth: btnR, cornerHeight: btnR, transform: nil)
        ctx.addPath(bp)
        ctx.fillPath()
    }
    ctx.restoreGState()

    // 3. Machined Brushed Titanium Outer Chassis Band
    ctx.saveGState()
    ctx.addPath(outerPath)
    ctx.clip()
    let cs = CGColorSpaceCreateDeviceRGB()
    if let bandGrad = CGGradient(
        colorsSpace: cs,
        colors: finish.outerBandColors as CFArray,
        locations: [0.0, 0.22, 0.50, 0.78, 1.0]
    ) {
        ctx.drawLinearGradient(
            bandGrad,
            start: CGPoint(x: outerRect.minX, y: outerRect.maxY),
            end: CGPoint(x: outerRect.maxX, y: outerRect.minY),
            options: []
        )
    }

    // Subtle machined antenna bands on the Titanium rails
    ctx.setFillColor(finish.antennaColor)
    let antH = max(2.0, phoneHeight * 0.0028)
    let antYs = [outerRect.maxY - phoneHeight * 0.095, outerRect.minY + phoneHeight * 0.095]
    for ay in antYs {
        ctx.fill(CGRect(x: outerRect.minX, y: ay, width: frameBand * 1.15, height: antH))
        ctx.fill(CGRect(x: outerRect.maxX - frameBand * 1.15, y: ay, width: frameBand * 1.15, height: antH))
    }
    ctx.restoreGState()

    // Fine metallic chamfer highlight on outer edge
    ctx.saveGState()
    ctx.addPath(outerPath)
    ctx.setStrokeColor(finish.edgeSpecular)
    ctx.setLineWidth(max(1.2, phoneWidth * 0.0022))
    ctx.strokePath()
    ctx.restoreGState()

    // 4. Deep Piano-Black OLED Glass Bezel
    ctx.saveGState()
    ctx.addPath(blackGlassPath)
    ctx.setFillColor(rgba(0.025, 0.026, 0.030, 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // 5. Real Pixel-Perfect iOS App Screenshot Clipped to Display Corners
    ctx.saveGState()
    ctx.addPath(screenPath)
    ctx.clip()
    ctx.interpolationQuality = .high
    ctx.draw(screenImage, in: screenRect)

    // Ultra-subtle inner OLED edge vignette (hairline depth)
    ctx.addPath(screenPath)
    ctx.setStrokeColor(rgba(0.0, 0.0, 0.0, 0.16))
    ctx.setLineWidth(max(1.0, phoneWidth * 0.0018))
    ctx.strokePath()
    ctx.restoreGState()

    // 6. Precision Hardware Dynamic Island Pill + Optical Sapphire Camera Lens
    let diWidth = screenWidth * 0.295
    let diHeight = screenWidth * 0.086
    let diTopOffset = screenHeight * 0.0132
    let diRect = CGRect(
        x: screenRect.midX - diWidth * 0.5,
        y: screenRect.maxY - diTopOffset - diHeight,
        width: diWidth,
        height: diHeight
    )
    let diPath = CGPath(roundedRect: diRect, cornerWidth: diHeight * 0.5, cornerHeight: diHeight * 0.5, transform: nil)
    ctx.saveGState()
    ctx.addPath(diPath)
    ctx.setFillColor(rgba(0.018, 0.018, 0.022, 1.0))
    ctx.fillPath()

    // Camera lens housing on right side of Dynamic Island
    let lensD = diHeight * 0.52
    let lensCenter = CGPoint(x: diRect.maxX - diHeight * 0.56, y: diRect.midY)
    let lensOuter = CGRect(x: lensCenter.x - lensD * 0.5, y: lensCenter.y - lensD * 0.5, width: lensD, height: lensD)
    ctx.setFillColor(rgba(0.07, 0.08, 0.12, 1.0))
    ctx.fillEllipse(in: lensOuter)

    let lensInnerD = lensD * 0.56
    let lensInner = CGRect(x: lensCenter.x - lensInnerD * 0.5, y: lensCenter.y - lensInnerD * 0.5, width: lensInnerD, height: lensInnerD)
    if let lensGrad = CGGradient(
        colorsSpace: cs,
        colors: [rgba(0.18, 0.28, 0.48, 0.85), rgba(0.03, 0.05, 0.10, 0.95)] as CFArray,
        locations: [0.0, 1.0]
    ) {
        ctx.saveGState()
        ctx.addEllipse(in: lensInner)
        ctx.clip()
        ctx.drawLinearGradient(
            lensGrad,
            start: CGPoint(x: lensInner.minX, y: lensInner.maxY),
            end: CGPoint(x: lensInner.maxX, y: lensInner.minY),
            options: []
        )
        ctx.restoreGState()
    }
    ctx.restoreGState()
}

func renderComposition(
    width: Int,
    height: Int,
    backdrop: StudioBackdrop,
    phones: [PhonePlacement],
    outputPath: String
) {
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fputs("ERROR: Failed to create CGContext for \(outputPath)\n", stderr)
        return
    }

    let w = CGFloat(width)
    let h = CGFloat(height)
    drawBackdrop(ctx: ctx, width: w, height: h, backdrop: backdrop)

    for p in phones {
        guard let img = loadCGImage(at: p.screenPath) else {
            fputs("WARN: Missing screenshot at \(p.screenPath), skipping phone\n", stderr)
            continue
        }
        drawIPhone(
            ctx: ctx,
            screenImage: img,
            finish: p.finish,
            centerX: w * p.centerX,
            centerYFromBottom: h * (1.0 - p.centerY),
            phoneHeight: h * p.heightRatio,
            shadowStrength: p.shadowStrength,
            isDarkBackdrop: backdrop.isDark
        )
    }

    guard let outImage = ctx.makeImage() else { return }
    let outURL = URL(fileURLWithPath: outputPath)
    try? FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fputs("ERROR: Failed to create PNG destination at \(outputPath)\n", stderr)
        return
    }
    CGImageDestinationAddImage(dest, outImage, nil)
    if CGImageDestinationFinalize(dest) {
        print("Rendered: \(outputPath) (\(width)x\(height))")
    } else {
        fputs("ERROR: Failed to write \(outputPath)\n", stderr)
    }
}

// MARK: - Main Batch Export (Instagram 4:5 Portrait + X/GitHub 16:9 4K Hero)

let cwd = FileManager.default.currentDirectoryPath
let rawDir = "\(cwd)/mockups/raw-screens"
let igDir = "\(cwd)/mockups/instagram-4x5"
let heroDir = "\(cwd)/mockups/hero-16x9"

func raw(_ name: String) -> String { "\(rawDir)/\(name).png" }

// 1. Instagram Feed Portrait (4:5 — 2160 × 2700 px) — Pure Clean Apple Showcase
let soloIGSpecs: [(out: String, screen: String, finish: TitaniumFinish, backdrop: StudioBackdrop)] = [
    ("01-start-light-4x5.png",        "start_light",   .natural, .galleryWhite),
    ("02-start-dark-4x5.png",         "start_dark",    .black,   .madinahDark),
    ("03-home-ivory-4x5.png",         "home_light",    .natural, .galleryWhite),
    ("04-home-madinah-4x5.png",       "home_madinah",  .desert,  .softSage),
    ("05-home-dark-4x5.png",          "home_dark",     .black,   .obsidianDark),
    ("06-reader-ar-rahman-4x5.png",   "reader_light",  .natural, .warmAlabaster),
    ("07-reader-al-mulk-dark-4x5.png","reader_dark",   .black,   .obsidianDark),
    ("08-agenda-prayer-4x5.png",      "agenda_light",  .natural, .galleryWhite),
    ("09-journal-tadabbur-4x5.png",   "journal_light", .desert,  .softSage)
]

for spec in soloIGSpecs {
    guard FileManager.default.fileExists(atPath: raw(spec.screen)) else { continue }
    renderComposition(
        width: 2160,
        height: 2700,
        backdrop: spec.backdrop,
        phones: [
            PhonePlacement(
                screenPath: raw(spec.screen),
                finish: spec.finish,
                centerX: 0.50,
                centerY: 0.50,
                heightRatio: 0.84,
                shadowStrength: 1.0
            )
        ],
        outputPath: "\(igDir)/\(spec.out)"
    )
}

// 10. Instagram 4:5 Dual Light & Dark Showcase
if FileManager.default.fileExists(atPath: raw("home_light")),
   FileManager.default.fileExists(atPath: raw("home_dark")) {
    renderComposition(
        width: 2160,
        height: 2700,
        backdrop: .galleryWhite,
        phones: [
            PhonePlacement(screenPath: raw("home_dark"),  finish: .black,   centerX: 0.635, centerY: 0.535, heightRatio: 0.72, shadowStrength: 0.85),
            PhonePlacement(screenPath: raw("home_light"), finish: .natural, centerX: 0.365, centerY: 0.465, heightRatio: 0.76, shadowStrength: 1.05)
        ],
        outputPath: "\(igDir)/10-dual-light-dark-4x5.png"
    )
}

// 2. X / Threads / GitHub Hero Landscape (16:9 — 3840 × 2160 px 4K)
// Hero 01: 3-iPhone Apple Keynote Lineup (Light)
if FileManager.default.fileExists(atPath: raw("start_light")),
   FileManager.default.fileExists(atPath: raw("home_light")),
   FileManager.default.fileExists(atPath: raw("reader_light")) {
    renderComposition(
        width: 3840,
        height: 2160,
        backdrop: .galleryWhite,
        phones: [
            PhonePlacement(screenPath: raw("start_light"),  finish: .natural, centerX: 0.255, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.82),
            PhonePlacement(screenPath: raw("reader_light"), finish: .natural, centerX: 0.745, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.82),
            PhonePlacement(screenPath: raw("home_light"),   finish: .natural, centerX: 0.500, centerY: 0.49, heightRatio: 0.85, shadowStrength: 1.10)
        ],
        outputPath: "\(heroDir)/01-hero-trio-light-16x9.png"
    )
}

// Hero 02: 3-iPhone Apple Keynote Lineup (Dark)
if FileManager.default.fileExists(atPath: raw("start_dark")),
   FileManager.default.fileExists(atPath: raw("home_dark")),
   FileManager.default.fileExists(atPath: raw("reader_dark")) {
    renderComposition(
        width: 3840,
        height: 2160,
        backdrop: .obsidianDark,
        phones: [
            PhonePlacement(screenPath: raw("start_dark"),  finish: .black, centerX: 0.255, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.85),
            PhonePlacement(screenPath: raw("reader_dark"), finish: .black, centerX: 0.745, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.85),
            PhonePlacement(screenPath: raw("home_dark"),   finish: .black, centerX: 0.500, centerY: 0.49, heightRatio: 0.85, shadowStrength: 1.15)
        ],
        outputPath: "\(heroDir)/02-hero-trio-dark-16x9.png"
    )
}

// Hero 03: 3-iPhone Daily Muslim Ecosystem (Agenda + Reader + Journal)
if FileManager.default.fileExists(atPath: raw("agenda_light")),
   FileManager.default.fileExists(atPath: raw("reader_light")),
   FileManager.default.fileExists(atPath: raw("journal_light")) {
    renderComposition(
        width: 3840,
        height: 2160,
        backdrop: .warmAlabaster,
        phones: [
            PhonePlacement(screenPath: raw("agenda_light"),  finish: .natural, centerX: 0.255, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.82),
            PhonePlacement(screenPath: raw("journal_light"), finish: .desert,  centerX: 0.745, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.82),
            PhonePlacement(screenPath: raw("reader_light"),  finish: .natural, centerX: 0.500, centerY: 0.49, heightRatio: 0.85, shadowStrength: 1.10)
        ],
        outputPath: "\(heroDir)/03-hero-ecosystem-16x9.png"
    )
}

// Hero 04: Dual Light & Dark Pair (16:9)
if FileManager.default.fileExists(atPath: raw("home_madinah")),
   FileManager.default.fileExists(atPath: raw("home_dark")) {
    renderComposition(
        width: 3840,
        height: 2160,
        backdrop: .galleryWhite,
        phones: [
            PhonePlacement(screenPath: raw("home_madinah"), finish: .natural, centerX: 0.365, centerY: 0.50, heightRatio: 0.83, shadowStrength: 0.98),
            PhonePlacement(screenPath: raw("home_dark"),    finish: .black,   centerX: 0.635, centerY: 0.50, heightRatio: 0.83, shadowStrength: 0.98)
        ],
        outputPath: "\(heroDir)/04-hero-dual-light-dark-16x9.png"
    )
}

// Hero 05: Clean Solo Reader (16:9)
if FileManager.default.fileExists(atPath: raw("reader_light")) {
    renderComposition(
        width: 3840,
        height: 2160,
        backdrop: .softSage,
        phones: [
            PhonePlacement(screenPath: raw("reader_light"), finish: .natural, centerX: 0.500, centerY: 0.50, heightRatio: 0.85, shadowStrength: 1.0)
        ],
        outputPath: "\(heroDir)/05-hero-solo-reader-16x9.png"
    )
}

print("=== Precision Apple Titanium Mockup Export Complete ===")

