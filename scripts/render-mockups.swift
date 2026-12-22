#!/usr/bin/env swift
import Foundation
import CoreGraphics
import CoreImage
import AppKit
import ImageIO
import UniformTypeIdentifiers

// MARK: - 100% Mathematical Non-AI Apple Hardware Mockup Renderer (iPhone Pro · iPhone Duo · iPad Pro)

enum DeviceHardware {
    case iphonePro
    case iphoneDuo
    case ipadPro
}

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

struct DevicePlacement {
    let hardware: DeviceHardware
    let screenPath: String
    let finish: TitaniumFinish
    let centerX: CGFloat
    let centerY: CGFloat
    let heightRatio: CGFloat
    let shadowStrength: CGFloat
}

func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat) -> CGColor {
    CGColor(colorSpace: CGColorSpaceCreateDeviceRGB(), components: [r, g, b, a])!
}

func continuousRoundedRectPath(_ rect: CGRect, radius: CGFloat) -> CGPath {
    let r = min(radius, min(rect.width, rect.height) * 0.5)
    let path = CGMutablePath()
    let minX = rect.minX, midX = rect.midX, maxX = rect.maxX
    let minY = rect.minY, maxY = rect.maxY
    let k: CGFloat = 0.4477 * r
    let ext: CGFloat = min(r * 1.24, min(rect.width, rect.height) * 0.48)

    path.move(to: CGPoint(x: midX, y: minY))
    path.addLine(to: CGPoint(x: maxX - ext, y: minY))
    path.addCurve(to: CGPoint(x: maxX, y: minY + ext), control1: CGPoint(x: maxX - k, y: minY), control2: CGPoint(x: maxX, y: minY + k))
    path.addLine(to: CGPoint(x: maxX, y: maxY - ext))
    path.addCurve(to: CGPoint(x: maxX - ext, y: maxY), control1: CGPoint(x: maxX, y: maxY - k), control2: CGPoint(x: maxX - k, y: maxY))
    path.addLine(to: CGPoint(x: minX + ext, y: maxY))
    path.addCurve(to: CGPoint(x: minX, y: maxY - ext), control1: CGPoint(x: minX + k, y: maxY), control2: CGPoint(x: minX, y: maxY - k))
    path.addLine(to: CGPoint(x: minX, y: minY + ext))
    path.addCurve(to: CGPoint(x: minX + ext, y: minY), control1: CGPoint(x: minX, y: minY + k), control2: CGPoint(x: minX + k, y: minY))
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

    let clear = rgba(1, 1, 1, 0)
    if let radial = CGGradient(colorsSpace: cs, colors: [backdrop.radialGlowColor, clear] as CFArray, locations: [0.0, 1.0]) {
        let center = CGPoint(x: width * 0.5, y: height * 0.62)
        ctx.drawRadialGradient(radial, startCenter: center, startRadius: 0, endCenter: center, endRadius: max(width, height) * 0.68, options: [])
    }
}

func drawDevice(
    ctx: CGContext,
    hardware: DeviceHardware,
    screenImage: CGImage,
    finish: TitaniumFinish,
    centerX: CGFloat,
    centerYFromBottom: CGFloat,
    deviceHeight: CGFloat,
    shadowStrength: CGFloat,
    isDarkBackdrop: Bool
) {
    let cs = CGColorSpaceCreateDeviceRGB()
    let screenAspect = CGFloat(screenImage.width) / CGFloat(screenImage.height)

    // Calibrated hardware bezel & corner proportions per Apple device family
    let bezelRatio: CGFloat
    let frameBandFraction: CGFloat
    let cornerRatio: CGFloat
    switch hardware {
    case .iphonePro:
        bezelRatio = 0.0305
        frameBandFraction = 0.34
        cornerRatio = 0.168
    case .iphoneDuo:
        // Unfolded book-style Apple foldable: ultra-slim Titanium rail + tight symmetrical inner OLED border
        bezelRatio = 0.0285
        frameBandFraction = 0.32
        cornerRatio = 0.072
    case .ipadPro:
        // iPad Pro M4/M5: sleek uniform flat-edge aluminum frame + symmetrical black display border
        bezelRatio = 0.0355
        frameBandFraction = 0.22
        cornerRatio = 0.056
    }

    let screenHeight = deviceHeight * (1.0 - bezelRatio * 2.0)
    let screenWidth = screenHeight * screenAspect
    let bezelThickness = deviceHeight * bezelRatio
    let frameBand = bezelThickness * frameBandFraction
    let deviceWidth = screenWidth + bezelThickness * 2.0

    let outerRect = CGRect(
        x: centerX - deviceWidth * 0.5,
        y: centerYFromBottom - deviceHeight * 0.5,
        width: deviceWidth,
        height: deviceHeight
    )
    let blackGlassRect = outerRect.insetBy(dx: frameBand, dy: frameBand)
    let screenRect = outerRect.insetBy(dx: bezelThickness, dy: bezelThickness)

    let outerRadius = deviceWidth * cornerRatio
    let blackGlassRadius = max(8, outerRadius - frameBand * 0.85)
    let screenRadius = max(6, outerRadius - bezelThickness * 0.88)

    let outerPath = continuousRoundedRectPath(outerRect, radius: outerRadius)
    let blackGlassPath = continuousRoundedRectPath(blackGlassRect, radius: blackGlassRadius)
    let screenPath = continuousRoundedRectPath(screenRect, radius: screenRadius)

    // 1. Multi-layer physical studio drop shadows
    let shadowAlphaBase: CGFloat = (isDarkBackdrop ? 0.65 : 0.23) * shadowStrength
    let shadowLayers: [(dy: CGFloat, blur: CGFloat, alpha: CGFloat)] = [
        (-deviceHeight * 0.052, deviceHeight * 0.090, shadowAlphaBase * 0.90),
        (-deviceHeight * 0.020, deviceHeight * 0.034, shadowAlphaBase * 0.65),
        (-deviceHeight * 0.006, deviceHeight * 0.011, shadowAlphaBase * 0.45)
    ]

    for layer in shadowLayers {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: layer.dy), blur: layer.blur, color: rgba(0.03, 0.04, 0.06, layer.alpha))
        ctx.addPath(outerPath)
        ctx.setFillColor(rgba(0.06, 0.06, 0.07, 1.0))
        ctx.fillPath()
        ctx.restoreGState()
    }

    // 2. Physical hardware buttons per device
    let btnW = max(2.5, min(deviceWidth, deviceHeight) * 0.0082)
    let btnR = btnW * 0.45
    var buttons: [CGRect] = []
    switch hardware {
    case .iphonePro:
        buttons = [
            CGRect(x: outerRect.minX - btnW * 0.72, y: outerRect.maxY - deviceHeight * 0.215, width: btnW, height: deviceHeight * 0.036),
            CGRect(x: outerRect.minX - btnW * 0.72, y: outerRect.maxY - deviceHeight * 0.305, width: btnW, height: deviceHeight * 0.068),
            CGRect(x: outerRect.minX - btnW * 0.72, y: outerRect.maxY - deviceHeight * 0.390, width: btnW, height: deviceHeight * 0.068),
            CGRect(x: outerRect.maxX - btnW * 0.28, y: outerRect.maxY - deviceHeight * 0.345, width: btnW, height: deviceHeight * 0.105)
        ]
    case .iphoneDuo:
        // Unfolded Duo: volume + Touch ID power button along the right edge
        buttons = [
            CGRect(x: outerRect.maxX - btnW * 0.28, y: outerRect.maxY - deviceHeight * 0.26, width: btnW, height: deviceHeight * 0.070),
            CGRect(x: outerRect.maxX - btnW * 0.28, y: outerRect.maxY - deviceHeight * 0.35, width: btnW, height: deviceHeight * 0.070),
            CGRect(x: outerRect.maxX - btnW * 0.28, y: outerRect.maxY - deviceHeight * 0.49, width: btnW, height: deviceHeight * 0.088)
        ]
    case .ipadPro:
        // iPad Pro Portrait: top-right power button + upper-right volume rockers
        buttons = [
            CGRect(x: outerRect.maxX - deviceWidth * 0.16, y: outerRect.maxY - btnW * 0.28, width: deviceWidth * 0.072, height: btnW),
            CGRect(x: outerRect.maxX - btnW * 0.28, y: outerRect.maxY - deviceHeight * 0.13, width: btnW, height: deviceHeight * 0.042),
            CGRect(x: outerRect.maxX - btnW * 0.28, y: outerRect.maxY - deviceHeight * 0.185, width: btnW, height: deviceHeight * 0.042)
        ]
    }
    ctx.saveGState()
    ctx.setFillColor(finish.buttonColor)
    for b in buttons {
        ctx.addPath(CGPath(roundedRect: b, cornerWidth: btnR, cornerHeight: btnR, transform: nil))
        ctx.fillPath()
    }
    ctx.restoreGState()

    // 3. Machined Brushed Titanium / Aluminum Outer Chassis Band
    ctx.saveGState()
    ctx.addPath(outerPath)
    ctx.clip()
    if let bandGrad = CGGradient(colorsSpace: cs, colors: finish.outerBandColors as CFArray, locations: [0.0, 0.22, 0.50, 0.78, 1.0]) {
        ctx.drawLinearGradient(
            bandGrad,
            start: CGPoint(x: outerRect.minX, y: outerRect.maxY),
            end: CGPoint(x: outerRect.maxX, y: outerRect.minY),
            options: []
        )
    }

    // Antenna lines & Duo center hinge caps
    ctx.setFillColor(finish.antennaColor)
    let antH = max(2.0, deviceHeight * 0.0026)
    let antYs = [outerRect.maxY - deviceHeight * 0.095, outerRect.minY + deviceHeight * 0.095]
    for ay in antYs {
        ctx.fill(CGRect(x: outerRect.minX, y: ay, width: frameBand * 1.15, height: antH))
        ctx.fill(CGRect(x: outerRect.maxX - frameBand * 1.15, y: ay, width: frameBand * 1.15, height: antH))
    }

    if hardware == .iphoneDuo {
        // Precision center titanium hinge cap along top & bottom rails
        let hingeW = deviceWidth * 0.056
        let hingeTop = CGRect(x: outerRect.midX - hingeW * 0.5, y: outerRect.maxY - frameBand * 1.15, width: hingeW, height: frameBand * 1.15)
        let hingeBot = CGRect(x: outerRect.midX - hingeW * 0.5, y: outerRect.minY, width: hingeW, height: frameBand * 1.15)
        ctx.setFillColor(rgba(0.08, 0.08, 0.10, 0.34))
        ctx.fill(hingeTop)
        ctx.fill(hingeBot)
    }
    ctx.restoreGState()

    // Outer metallic chamfer highlight
    ctx.saveGState()
    ctx.addPath(outerPath)
    ctx.setStrokeColor(finish.edgeSpecular)
    ctx.setLineWidth(max(1.2, min(deviceWidth, deviceHeight) * 0.0020))
    ctx.strokePath()
    ctx.restoreGState()

    // 4. Deep Piano-Black Glass Bezel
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

    // Subtle optical center-fold glass specular sheen for iPhone Duo (unfolded)
    if hardware == .iphoneDuo {
        let creaseW = screenWidth * 0.034
        let creaseRect = CGRect(x: screenRect.midX - creaseW * 0.5, y: screenRect.minY, width: creaseW, height: screenRect.height)
        if let creaseGrad = CGGradient(
            colorsSpace: cs,
            colors: [
                rgba(0, 0, 0, 0.0),
                rgba(0, 0, 0, 0.045),
                rgba(1, 1, 1, 0.055),
                rgba(0, 0, 0, 0.032),
                rgba(0, 0, 0, 0.0)
            ] as CFArray,
            locations: [0.0, 0.34, 0.50, 0.66, 1.0]
        ) {
            ctx.drawLinearGradient(
                creaseGrad,
                start: CGPoint(x: creaseRect.minX, y: creaseRect.midY),
                end: CGPoint(x: creaseRect.maxX, y: creaseRect.midY),
                options: []
            )
        }
    }

    // Hairline OLED inner bezel shadow
    ctx.addPath(screenPath)
    ctx.setStrokeColor(rgba(0.0, 0.0, 0.0, 0.16))
    ctx.setLineWidth(max(1.0, min(deviceWidth, deviceHeight) * 0.0018))
    ctx.strokePath()
    ctx.restoreGState()

    // 6. Front Camera / Dynamic Island Hardware Detail
    switch hardware {
    case .iphonePro:
        let diWidth = screenWidth * 0.295
        let diHeight = screenWidth * 0.086
        let diTopOffset = screenHeight * 0.0132
        let diRect = CGRect(x: screenRect.midX - diWidth * 0.5, y: screenRect.maxY - diTopOffset - diHeight, width: diWidth, height: diHeight)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: diRect, cornerWidth: diHeight * 0.5, cornerHeight: diHeight * 0.5, transform: nil))
        ctx.setFillColor(rgba(0.018, 0.018, 0.022, 1.0))
        ctx.fillPath()

        let lensD = diHeight * 0.52
        let lensCenter = CGPoint(x: diRect.maxX - diHeight * 0.56, y: diRect.midY)
        ctx.setFillColor(rgba(0.07, 0.08, 0.12, 1.0))
        ctx.fillEllipse(in: CGRect(x: lensCenter.x - lensD * 0.5, y: lensCenter.y - lensD * 0.5, width: lensD, height: lensD))

        let lensInnerD = lensD * 0.56
        let lensInner = CGRect(x: lensCenter.x - lensInnerD * 0.5, y: lensCenter.y - lensInnerD * 0.5, width: lensInnerD, height: lensInnerD)
        if let lensGrad = CGGradient(colorsSpace: cs, colors: [rgba(0.18, 0.28, 0.48, 0.85), rgba(0.03, 0.05, 0.10, 0.95)] as CFArray, locations: [0.0, 1.0]) {
            ctx.saveGState()
            ctx.addEllipse(in: lensInner)
            ctx.clip()
            ctx.drawLinearGradient(lensGrad, start: CGPoint(x: lensInner.minX, y: lensInner.maxY), end: CGPoint(x: lensInner.maxX, y: lensInner.minY), options: [])
            ctx.restoreGState()
        }
        ctx.restoreGState()

    case .iphoneDuo:
        // Subtle under-bezel / pinhole camera in upper-right bezel
        let camD = max(6.0, bezelThickness * 0.36)
        let camX = screenRect.minX + screenWidth * 0.74
        let camY = blackGlassRect.maxY - (bezelThickness - frameBand) * 0.5
        ctx.saveGState()
        ctx.setFillColor(rgba(0.08, 0.10, 0.16, 1.0))
        ctx.fillEllipse(in: CGRect(x: camX - camD * 0.5, y: camY - camD * 0.5, width: camD, height: camD))
        ctx.setFillColor(rgba(0.20, 0.34, 0.58, 0.75))
        ctx.fillEllipse(in: CGRect(x: camX - camD * 0.24, y: camY - camD * 0.24, width: camD * 0.48, height: camD * 0.48))
        ctx.restoreGState()

    case .ipadPro:
        // Centered TrueDepth camera lens in the top black bezel
        let camD = max(7.0, (bezelThickness - frameBand) * 0.40)
        let camX = outerRect.midX
        let camY = blackGlassRect.maxY - (bezelThickness - frameBand) * 0.5
        ctx.saveGState()
        ctx.setFillColor(rgba(0.08, 0.10, 0.16, 1.0))
        ctx.fillEllipse(in: CGRect(x: camX - camD * 0.5, y: camY - camD * 0.5, width: camD, height: camD))
        ctx.setFillColor(rgba(0.18, 0.30, 0.52, 0.82))
        ctx.fillEllipse(in: CGRect(x: camX - camD * 0.24, y: camY - camD * 0.24, width: camD * 0.48, height: camD * 0.48))
        ctx.restoreGState()
    }
}

func renderComposition(
    width: Int,
    height: Int,
    backdrop: StudioBackdrop,
    devices: [DevicePlacement],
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
    ) else { return }

    let w = CGFloat(width)
    let h = CGFloat(height)
    drawBackdrop(ctx: ctx, width: w, height: h, backdrop: backdrop)

    for d in devices {
        guard let img = loadCGImage(at: d.screenPath) else {
            continue
        }
        drawDevice(
            ctx: ctx,
            hardware: d.hardware,
            screenImage: img,
            finish: d.finish,
            centerX: w * d.centerX,
            centerYFromBottom: h * (1.0 - d.centerY),
            deviceHeight: h * d.heightRatio,
            shadowStrength: d.shadowStrength,
            isDarkBackdrop: backdrop.isDark
        )
    }

    guard let outImage = ctx.makeImage() else { return }
    let outURL = URL(fileURLWithPath: outputPath)
    try? FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(dest, outImage, nil)
    if CGImageDestinationFinalize(dest) {
        print("Rendered: \(outputPath) (\(width)x\(height))")
    }
}

// MARK: - Batch Export (iPhone Pro · iPhone Duo · iPad Pro · Apple Ecosystem Trio)

let cwd = FileManager.default.currentDirectoryPath
let rawDir = "\(cwd)/mockups/raw-screens"
let igDir = "\(cwd)/mockups/instagram-4x5"
let heroDir = "\(cwd)/mockups/hero-16x9"
let ipadDir = "\(cwd)/mockups/ipad-pro"
let duoDir = "\(cwd)/mockups/iphone-duo"
let ecoDir = "\(cwd)/mockups/ecosystem"

func raw(_ name: String) -> String { "\(rawDir)/\(name).png" }
func has(_ name: String) -> Bool { FileManager.default.fileExists(atPath: raw(name)) }

// A. iPhone Pro Instagram 4:5 (2160 × 2700)
let soloIGSpecs: [(String, String, TitaniumFinish, StudioBackdrop)] = [
    ("01-start-light-4x5.png",         "start_light",   .natural, .galleryWhite),
    ("02-start-dark-4x5.png",          "start_dark",    .black,   .madinahDark),
    ("03-home-ivory-4x5.png",          "home_light",    .natural, .galleryWhite),
    ("04-home-madinah-4x5.png",        "home_madinah",  .desert,  .softSage),
    ("05-home-dark-4x5.png",           "home_dark",     .black,   .obsidianDark),
    ("06-reader-ar-rahman-4x5.png",    "reader_light",  .natural, .warmAlabaster),
    ("07-reader-al-mulk-dark-4x5.png", "reader_dark",   .black,   .obsidianDark),
    ("08-agenda-prayer-4x5.png",       "agenda_light",  .natural, .galleryWhite),
    ("09-journal-tadabbur-4x5.png",    "journal_light", .desert,  .softSage)
]
for (out, scr, fin, bg) in soloIGSpecs where has(scr) {
    renderComposition(width: 2160, height: 2700, backdrop: bg, devices: [
        DevicePlacement(hardware: .iphonePro, screenPath: raw(scr), finish: fin, centerX: 0.50, centerY: 0.50, heightRatio: 0.84, shadowStrength: 1.0)
    ], outputPath: "\(igDir)/\(out)")
}
if has("home_light") && has("home_dark") {
    renderComposition(width: 2160, height: 2700, backdrop: .galleryWhite, devices: [
        DevicePlacement(hardware: .iphonePro, screenPath: raw("home_dark"),  finish: .black,   centerX: 0.635, centerY: 0.535, heightRatio: 0.72, shadowStrength: 0.85),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("home_light"), finish: .natural, centerX: 0.365, centerY: 0.465, heightRatio: 0.76, shadowStrength: 1.05)
    ], outputPath: "\(igDir)/10-dual-light-dark-4x5.png")
}

// B. iPhone Pro 16:9 4K Heroes (3840 × 2160)
if has("start_light") && has("home_light") && has("reader_light") {
    renderComposition(width: 3840, height: 2160, backdrop: .galleryWhite, devices: [
        DevicePlacement(hardware: .iphonePro, screenPath: raw("start_light"),  finish: .natural, centerX: 0.255, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.82),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("reader_light"), finish: .natural, centerX: 0.745, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.82),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("home_light"),   finish: .natural, centerX: 0.500, centerY: 0.49, heightRatio: 0.85, shadowStrength: 1.10)
    ], outputPath: "\(heroDir)/01-hero-trio-light-16x9.png")
}
if has("start_dark") && has("home_dark") && has("reader_dark") {
    renderComposition(width: 3840, height: 2160, backdrop: .obsidianDark, devices: [
        DevicePlacement(hardware: .iphonePro, screenPath: raw("start_dark"),  finish: .black, centerX: 0.255, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.85),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("reader_dark"), finish: .black, centerX: 0.745, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.85),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("home_dark"),   finish: .black, centerX: 0.500, centerY: 0.49, heightRatio: 0.85, shadowStrength: 1.15)
    ], outputPath: "\(heroDir)/02-hero-trio-dark-16x9.png")
}
if has("agenda_light") && has("reader_light") && has("journal_light") {
    renderComposition(width: 3840, height: 2160, backdrop: .warmAlabaster, devices: [
        DevicePlacement(hardware: .iphonePro, screenPath: raw("agenda_light"),  finish: .natural, centerX: 0.255, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.82),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("journal_light"), finish: .desert,  centerX: 0.745, centerY: 0.52, heightRatio: 0.77, shadowStrength: 0.82),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("reader_light"),  finish: .natural, centerX: 0.500, centerY: 0.49, heightRatio: 0.85, shadowStrength: 1.10)
    ], outputPath: "\(heroDir)/03-hero-ecosystem-16x9.png")
}
if has("home_madinah") && has("home_dark") {
    renderComposition(width: 3840, height: 2160, backdrop: .galleryWhite, devices: [
        DevicePlacement(hardware: .iphonePro, screenPath: raw("home_madinah"), finish: .natural, centerX: 0.365, centerY: 0.50, heightRatio: 0.83, shadowStrength: 0.98),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("home_dark"),    finish: .black,   centerX: 0.635, centerY: 0.50, heightRatio: 0.83, shadowStrength: 0.98)
    ], outputPath: "\(heroDir)/04-hero-dual-light-dark-16x9.png")
}
if has("reader_light") {
    renderComposition(width: 3840, height: 2160, backdrop: .softSage, devices: [
        DevicePlacement(hardware: .iphonePro, screenPath: raw("reader_light"), finish: .natural, centerX: 0.500, centerY: 0.50, heightRatio: 0.85, shadowStrength: 1.0)
    ], outputPath: "\(heroDir)/05-hero-solo-reader-16x9.png")
}

// C. iPad Pro Mockups (4:5 Instagram Portrait + 16:9 4K Hero)
let ipadSpecs: [(String, String, TitaniumFinish, StudioBackdrop)] = [
    ("01-ipad-home-light",    "ipad_home_light",    .white,  .galleryWhite),
    ("02-ipad-home-madinah",  "ipad_home_madinah",  .white,  .softSage),
    ("03-ipad-home-dark",     "ipad_home_dark",     .black,  .obsidianDark),
    ("04-ipad-reader-light",  "ipad_reader_light",  .white,  .warmAlabaster),
    ("05-ipad-reader-dark",   "ipad_reader_dark",   .black,  .obsidianDark),
    ("06-ipad-journal-light", "ipad_journal_light", .white,  .softSage)
]
for (prefix, scr, fin, bg) in ipadSpecs where has(scr) {
    renderComposition(width: 2160, height: 2700, backdrop: bg, devices: [
        DevicePlacement(hardware: .ipadPro, screenPath: raw(scr), finish: fin, centerX: 0.50, centerY: 0.50, heightRatio: 0.82, shadowStrength: 1.0)
    ], outputPath: "\(ipadDir)/\(prefix)-4x5.png")

    renderComposition(width: 3840, height: 2160, backdrop: bg, devices: [
        DevicePlacement(hardware: .ipadPro, screenPath: raw(scr), finish: fin, centerX: 0.50, centerY: 0.50, heightRatio: 0.85, shadowStrength: 1.0)
    ], outputPath: "\(ipadDir)/\(prefix)-16x9.png")
}

// D. iPhone Duo (Unfolded Foldable) Mockups (4:5 Instagram Portrait + 16:9 4K Hero)
let duoSpecs: [(String, String, TitaniumFinish, StudioBackdrop)] = [
    ("01-duo-home-light",   "duo_home_light",   .natural, .galleryWhite),
    ("02-duo-home-madinah", "duo_home_madinah", .desert,  .softSage),
    ("03-duo-home-dark",    "duo_home_dark",    .black,   .obsidianDark),
    ("04-duo-reader-light", "duo_reader_light", .natural, .warmAlabaster),
    ("05-duo-reader-dark",  "duo_reader_dark",  .black,   .obsidianDark)
]
for (prefix, scr, fin, bg) in duoSpecs where has(scr) {
    renderComposition(width: 2160, height: 2700, backdrop: bg, devices: [
        DevicePlacement(hardware: .iphoneDuo, screenPath: raw(scr), finish: fin, centerX: 0.50, centerY: 0.50, heightRatio: 0.82, shadowStrength: 1.0)
    ], outputPath: "\(duoDir)/\(prefix)-4x5.png")

    renderComposition(width: 3840, height: 2160, backdrop: bg, devices: [
        DevicePlacement(hardware: .iphoneDuo, screenPath: raw(scr), finish: fin, centerX: 0.50, centerY: 0.50, heightRatio: 0.85, shadowStrength: 1.0)
    ], outputPath: "\(duoDir)/\(prefix)-16x9.png")
}

// E. Apple Multi-Device Ecosystem Family Showcase (iPad Pro + iPhone Duo + iPhone Pro)
if has("ipad_reader_light") && has("duo_home_madinah") && has("home_light") {
    // 16:9 4K Family Hero (Light)
    renderComposition(width: 3840, height: 2160, backdrop: .galleryWhite, devices: [
        DevicePlacement(hardware: .ipadPro,   screenPath: raw("ipad_reader_light"), finish: .white,   centerX: 0.34, centerY: 0.49, heightRatio: 0.83, shadowStrength: 0.90),
        DevicePlacement(hardware: .iphoneDuo, screenPath: raw("duo_home_madinah"),  finish: .natural, centerX: 0.62, centerY: 0.55, heightRatio: 0.69, shadowStrength: 1.00),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("home_light"),        finish: .natural, centerX: 0.78, centerY: 0.59, heightRatio: 0.59, shadowStrength: 1.12)
    ], outputPath: "\(ecoDir)/01-family-light-16x9.png")

    // 4:5 Instagram Family Portrait (Light)
    renderComposition(width: 2160, height: 2700, backdrop: .galleryWhite, devices: [
        DevicePlacement(hardware: .ipadPro,   screenPath: raw("ipad_reader_light"), finish: .white,   centerX: 0.45, centerY: 0.43, heightRatio: 0.66, shadowStrength: 0.90),
        DevicePlacement(hardware: .iphoneDuo, screenPath: raw("duo_home_madinah"),  finish: .natural, centerX: 0.67, centerY: 0.61, heightRatio: 0.50, shadowStrength: 1.05),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("home_light"),        finish: .natural, centerX: 0.27, centerY: 0.64, heightRatio: 0.46, shadowStrength: 1.12)
    ], outputPath: "\(ecoDir)/02-family-light-4x5.png")
}

if has("ipad_reader_dark") && has("duo_home_dark") && has("home_dark") {
    // 16:9 4K Family Hero (Dark)
    renderComposition(width: 3840, height: 2160, backdrop: .obsidianDark, devices: [
        DevicePlacement(hardware: .ipadPro,   screenPath: raw("ipad_reader_dark"), finish: .black, centerX: 0.34, centerY: 0.49, heightRatio: 0.83, shadowStrength: 0.95),
        DevicePlacement(hardware: .iphoneDuo, screenPath: raw("duo_home_dark"),    finish: .black, centerX: 0.62, centerY: 0.55, heightRatio: 0.69, shadowStrength: 1.05),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("home_dark"),        finish: .black, centerX: 0.78, centerY: 0.59, heightRatio: 0.59, shadowStrength: 1.18)
    ], outputPath: "\(ecoDir)/03-family-dark-16x9.png")

    // 4:5 Instagram Family Portrait (Dark)
    renderComposition(width: 2160, height: 2700, backdrop: .obsidianDark, devices: [
        DevicePlacement(hardware: .ipadPro,   screenPath: raw("ipad_reader_dark"), finish: .black, centerX: 0.45, centerY: 0.43, heightRatio: 0.66, shadowStrength: 0.95),
        DevicePlacement(hardware: .iphoneDuo, screenPath: raw("duo_home_dark"),    finish: .black, centerX: 0.67, centerY: 0.61, heightRatio: 0.50, shadowStrength: 1.08),
        DevicePlacement(hardware: .iphonePro, screenPath: raw("home_dark"),        finish: .black, centerX: 0.27, centerY: 0.64, heightRatio: 0.46, shadowStrength: 1.18)
    ], outputPath: "\(ecoDir)/04-family-dark-4x5.png")
}

print("=== Precision Apple Hardware Mockup Export Complete ===")
