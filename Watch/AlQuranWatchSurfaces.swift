import SwiftUI
import CoreGraphics

// MARK: - Pixel-Exact iPhone Verse Medallion, 3D Rotating Selenographic Moon & 16 Watch Themes (Pure White · Pink · Colorful · OLED)

enum WatchArabicNumerals {
    private static let digits: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]

    static func string(_ value: Int) -> String {
        String(max(0, value)).map { ch -> Character in
            guard let ascii = ch.asciiValue, ascii >= 48, ascii <= 57 else { return ch }
            return digits[Int(ascii - 48)]
        }.reduce(into: "") { $0.append($1) }
    }

    /// Deterministic RLO (`\u{202E}...\u{202C}`) + Word Joiner (`\u{2060}`) ornate Mushaf medallion:
    /// Guarantees `\u{FD3F}` on the right and `\u{FD3E}` on the left enclosing LTR Arabic-Indic digits (`١٢`, `٢٥٥`)
    /// 100% identically to iPhone's `UITextView` across watchOS, iOS, and macOS — and never splits mid-medallion across lines!
    static func exactMedallion(_ ayahNumber: Int) -> String {
        let arabicDigits = Array(string(ayahNumber))
        let reversedJoined = arabicDigits.reversed().map(String.init).joined(separator: "\u{2060}")
        return "\u{202E}\u{FD3F}\u{2060}\(reversedJoined)\u{2060}\u{FD3E}\u{202C}\u{200F}"
    }

    static func rtlVerseLine(arabic: String, ayahNumber: Int) -> String {
        "\u{200F}\(arabic)\u{00A0}\(exactMedallion(ayahNumber))"
    }

    @MainActor
    static func attributedVerse(
        arabic: String,
        ayahNumber: Int,
        fontChoice: QuranWatchArabicFont,
        fontSize: CGFloat,
        textColor: Color,
        medallionColor: Color
    ) -> AttributedString {
        var verseRun = AttributedString("\u{200F}\(arabic)\u{00A0}")
        verseRun.font = WatchQuranRepository.arabicFont(choice: fontChoice, size: fontSize)
        verseRun.foregroundColor = textColor

        var markerRun = AttributedString(exactMedallion(ayahNumber))
        markerRun.font = WatchQuranRepository.arabicFont(choice: fontChoice, size: max(14.0, fontSize - 2.0))
        markerRun.foregroundColor = medallionColor
        verseRun.append(markerRun)
        return verseRun
    }

    /// Continuous inline Mushaf passage (`berkelanjutan` matching iPhone Mushaf view):
    /// Joins verses seamlessly in one flowing right-aligned Mushaf paragraph separated by golden ornate verse medallions!
    @MainActor
    static func attributedContinuousPassage(
        ayahs: [WatchAyah],
        fontChoice: QuranWatchArabicFont,
        fontSize: CGFloat,
        textColor: Color,
        medallionColor: Color
    ) -> AttributedString {
        let verseFont = WatchQuranRepository.arabicFont(choice: fontChoice, size: fontSize)
        let medallionFont = WatchQuranRepository.arabicFont(choice: fontChoice, size: max(14.0, fontSize - 2.0))
        var result = AttributedString("\u{200F}")
        result.font = verseFont
        result.foregroundColor = textColor

        for (idx, ayah) in ayahs.enumerated() {
            let prefix = idx == 0 ? "" : " "
            var textRun = AttributedString("\(prefix)\(ayah.arabic)\u{00A0}")
            textRun.font = verseFont
            textRun.foregroundColor = textColor
            result.append(textRun)

            var markerRun = AttributedString(exactMedallion(ayah.number))
            markerRun.font = medallionFont
            markerRun.foregroundColor = medallionColor
            result.append(markerRun)
        }
        return result
    }
}

/// Crisp vector rendering of the official Al-Qur'an Thuluth calligraphy app logo (`ThuluthCalligraphyMark`).
struct WatchAppLogoGlyph: View {
    var size: CGFloat = 17
    var color: Color = .white

    var body: some View {
        Image("ThuluthCalligraphyMark")
            .renderingMode(.template)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .foregroundStyle(color)
            .frame(width: size, height: size)
    }
}

/// Bespoke SF-Symbols-grade Subhah / Tasbih prayer-beads garland icon (9 spherical beads + top Imame headpiece & delicate finial tassel — zero moon!).
struct WatchTasbihBeadsGlyph: View {
    var size: CGFloat = 16
    var color: Color = .white

    var body: some View {
        Canvas { ctx, sz in
            let w = sz.width
            let h = sz.height
            let cx = w * 0.5
            let cy = h * 0.56
            let rx = w * 0.34
            let ry = h * 0.33

            // Subtle connecting silk thread loop
            var loop = Path()
            for step in 0...32 {
                let frac = Double(step) / 32.0
                let ang = -Double.pi * 0.5 + frac * 2.0 * Double.pi
                let px = cx + CGFloat(cos(ang)) * rx
                let py = cy + CGFloat(sin(ang)) * ry - (abs(cos(ang)) < 0.35 && sin(ang) < 0 ? h * 0.035 : 0)
                if step == 0 { loop.move(to: CGPoint(x: px, y: py)) }
                else { loop.addLine(to: CGPoint(x: px, y: py)) }
            }
            loop.closeSubpath()
            ctx.stroke(loop, with: .color(color.opacity(0.32)), lineWidth: max(0.75, size * 0.048))

            // 9 evenly-spaced spherical prayer beads around the garland
            let beadCount = 9
            let beadR = max(1.35, size * 0.092)
            for i in 1...beadCount {
                let frac = Double(i) / Double(beadCount + 1)
                let ang = -Double.pi * 0.5 + frac * 2.0 * Double.pi
                let bx = cx + CGFloat(cos(ang)) * rx
                let by = cy + CGFloat(sin(ang)) * ry
                let rect = CGRect(x: bx - beadR, y: by - beadR, width: beadR * 2, height: beadR * 2)
                ctx.fill(Path(ellipseIn: rect), with: .color(color))
            }

            // Top 12-o'clock elongated Imame head-bead + delicate 2-strand tassel finial
            let imameW = max(2.2, size * 0.145)
            let imameH = max(3.6, size * 0.23)
            let imameY = cy - ry - imameH * 0.42
            let imameRect = CGRect(x: cx - imameW * 0.5, y: imameY, width: imameW, height: imameH)
            ctx.fill(Path(roundedRect: imameRect, cornerRadius: imameW * 0.5), with: .color(color))

            var tassel = Path()
            let tasselTop = CGPoint(x: cx, y: imameY)
            tassel.move(to: tasselTop)
            tassel.addLine(to: CGPoint(x: cx - size * 0.10, y: max(0.5, imameY - size * 0.13)))
            tassel.move(to: tasselTop)
            tassel.addLine(to: CGPoint(x: cx + size * 0.10, y: max(0.5, imameY - size * 0.13)))
            ctx.stroke(
                tassel,
                with: .color(color),
                style: StrokeStyle(lineWidth: max(1.0, size * 0.068), lineCap: .round)
            )
        }
        .frame(width: size, height: size)
    }
}

/// Native watchOS 26/27 progressive top feathered blur veil so scrolling Quran verses remain visible edge-to-edge
/// while softly blurring as they pass behind floating Liquid Glass top buttons!
struct WatchTopProgressiveBlurVeil: View {
    let isLightCanvas: Bool
    var height: CGFloat = 46

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, isLightCanvas ? .light : .dark)

            LinearGradient(
                colors: [
                    (isLightCanvas ? Color.white : Color.black).opacity(isLightCanvas ? 0.42 : 0.28),
                    .clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0.0),
                    .init(color: .black.opacity(0.88), location: 0.48),
                    .init(color: .black.opacity(0.32), location: 0.78),
                    .init(color: .clear, location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
    }
}

enum WatchSelenographicRasterCache {
    private static let lock = NSLock()
    private static var cache: [Int: CGImage] = [:]

    private static let totalRotationSlots = 48

    @inline(__always)
    private static func hash3D(_ ix: Int, _ iy: Int, _ iz: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263 &+ iz &* 1442695041
        n = (n ^ (n >> 13)) &* 1274126177
        let u = UInt32(bitPattern: Int32(truncatingIfNeeded: n ^ (n >> 16)))
        return Double(u & 0xFFFF) / 65535.0
    }

    private static func valueNoise3D(_ x: Double, _ y: Double, _ z: Double) -> Double {
        let ix = Int(floor(x)), iy = Int(floor(y)), iz = Int(floor(z))
        let fx = x - floor(x), fy = y - floor(y), fz = z - floor(z)
        let ux = fx * fx * (3.0 - 2.0 * fx)
        let uy = fy * fy * (3.0 - 2.0 * fy)
        let uz = fz * fz * (3.0 - 2.0 * fz)

        let c000 = hash3D(ix, iy, iz), c100 = hash3D(ix + 1, iy, iz)
        let c010 = hash3D(ix, iy + 1, iz), c110 = hash3D(ix + 1, iy + 1, iz)
        let c001 = hash3D(ix, iy, iz + 1), c101 = hash3D(ix + 1, iy, iz + 1)
        let c011 = hash3D(ix, iy + 1, iz + 1), c111 = hash3D(ix + 1, iy + 1, iz + 1)

        let x00 = c000 + (c100 - c000) * ux
        let x10 = c010 + (c110 - c010) * ux
        let x01 = c001 + (c101 - c001) * ux
        let x11 = c011 + (c111 - c011) * ux
        let y0 = x00 + (x10 - x00) * uy
        let y1 = x01 + (x11 - x01) * uy
        return y0 + (y1 - y0) * uz
    }

    private static func fbm3D(_ x: Double, _ y: Double, _ z: Double) -> Double {
        var sum = 0.0
        var amp = 0.52
        var freq = 1.0
        for _ in 0..<4 {
            sum += amp * valueNoise3D(x * freq, y * freq, z * freq)
            freq *= 2.06
            amp *= 0.48
        }
        return sum
    }

    static func moonImage(illumination rawIllum: Double, isWaxing: Bool, rotationPhase: Int = 0) -> CGImage? {
        let clamped = min(1.0, max(0.08, rawIllum))
        let slots = totalRotationSlots
        let rotSlot = ((rotationPhase % slots) + slots) % slots
        let bucket = (Int((clamped * 24.0).rounded()) * 2 + (isWaxing ? 1 : 0)) * slots + rotSlot

        lock.lock()
        if let existing = cache[bucket] {
            lock.unlock()
            return existing
        }
        lock.unlock()

        let dim = 152
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)
        let r = Double(dim) * 0.5
        let phaseAngle = acos(1.0 - 2.0 * clamped)
        let sunX = (isWaxing ? 1.0 : -1.0) * sin(phaseAngle)
        let sunY = -0.14
        let sunZ = -cos(phaseAngle)
        let sunLen = sqrt(sunX * sunX + sunY * sunY + sunZ * sunZ)
        let lx = sunX / sunLen
        let ly = sunY / sunLen
        let lz = sunZ / sunLen

        // True 360° (2π) spherical Y-axis lunar rotation so every Dzikir count visibly revolves real 3D maria & craters!
        let yaw = (Double(rotSlot) / Double(slots)) * 2.0 * .pi
        let cosYaw = cos(yaw)
        let sinYaw = sin(yaw)

        // Real 3D unit-sphere lunar maria basins (Oceanus Procellarum, Imbrium, Serenitatis, Tranquillitatis, Crisium, Fecunditatis, Humorum, Far-Side Moscoviense)
        let maria3D: [(mx: Double, my: Double, mz: Double, rad: Double, depth: Double)] = [
            (-0.42, -0.26,  0.87, 0.44, 0.35),
            (-0.18, -0.34,  0.92, 0.34, 0.33),
            ( 0.19, -0.22,  0.95, 0.30, 0.32),
            ( 0.34,  0.04,  0.94, 0.31, 0.30),
            ( 0.62, -0.18,  0.76, 0.21, 0.29),
            ( 0.48,  0.22,  0.85, 0.24, 0.25),
            (-0.36,  0.28,  0.89, 0.25, 0.26),
            ( 0.28, -0.30, -0.91, 0.30, 0.24),
            (-0.44,  0.18, -0.88, 0.28, 0.22)
        ]

        for py in 0..<dim {
            let ny = (Double(py) + 0.5 - r) / (r - 1.0)
            for px in 0..<dim {
                let nx = (Double(px) + 0.5 - r) / (r - 1.0)
                let d2 = nx * nx + ny * ny
                guard d2 <= 1.0 else { continue }

                let nz = sqrt(max(0.0, 1.0 - d2))
                let edgeAA = min(1.0, (1.0 - sqrt(d2)) * 28.0)

                // Rotate surface normal into selenographic body coordinates (seamless 360° wrap!)
                let bx = nx * cosYaw + nz * sinYaw
                let by = ny
                let bz = -nx * sinYaw + nz * cosYaw

                let highland = fbm3D(bx * 2.5 + 4.1, by * 2.5 + 4.1, bz * 2.5 + 4.1)
                let microCrater = fbm3D(bx * 8.2 + 9.3, by * 8.2 + 5.7, bz * 8.2 + 2.9)

                var mariaMask = 0.0
                for m in maria3D {
                    let dx = bx - m.mx, dy = by - m.my, dz = bz - m.mz
                    let chord2 = dx * dx + dy * dy + dz * dz
                    let falloff = max(0.0, 1.0 - chord2 / (m.rad * m.rad))
                    mariaMask += falloff * falloff * m.depth
                }
                mariaMask = min(0.46, mariaMask * (0.72 + 0.52 * highland))

                let bumpX = (microCrater - 0.5) * 0.17
                let bumpY = (highland - 0.5) * 0.15
                var snx = nx + bumpX
                var sny = ny + bumpY
                var snz = nz
                let sLen = max(0.001, sqrt(snx * snx + sny * sny + snz * snz))
                snx /= sLen; sny /= sLen; snz /= sLen

                let ndotl = snx * lx + sny * ly + snz * lz
                let terminator = min(1.0, max(0.0, (ndotl + 0.06) / 0.17))
                let lambert = pow(max(0.0, ndotl), 0.72)

                let baseAlbedo = max(0.28, 0.90 - mariaMask + (highland - 0.5) * 0.19 + (microCrater - 0.5) * 0.12)
                let limbLift = 0.86 + 0.18 * (1.0 - nz)
                let litRadiance = baseAlbedo * (0.16 + 0.88 * lambert) * limbLift
                let earthshine = baseAlbedo * 0.13 * (0.65 + 0.35 * nz)
                let lum = earthshine * (1.0 - terminator) + litRadiance * terminator

                let red = min(1.0, lum * (terminator > 0.2 ? 1.015 : 0.84))
                let green = min(1.0, lum * (terminator > 0.2 ? 0.995 : 0.89))
                let blue = min(1.0, lum * (terminator > 0.2 ? 0.945 : 1.02))

                let idx = (py * dim + px) * 4
                pixels[idx] = UInt8(min(255.0, max(0.0, red * edgeAA * 255.0)))
                pixels[idx + 1] = UInt8(min(255.0, max(0.0, green * edgeAA * 255.0)))
                pixels[idx + 2] = UInt8(min(255.0, max(0.0, blue * edgeAA * 255.0)))
                pixels[idx + 3] = UInt8(min(255.0, max(0.0, edgeAA * 255.0)))
            }
        }

        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: dim,
            height: dim,
            bitsPerComponent: 8,
            bytesPerRow: dim * 4,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ), let cgImg = ctx.makeImage() else {
            return nil
        }

        lock.lock()
        if cache.count > 128 { cache.removeAll(keepingCapacity: true) }
        cache[bucket] = cgImg
        lock.unlock()
        return cgImg
    }
}

struct WatchSelenographicMoonView: View {
    var hijriDay: Int = 14
    var diameter: CGFloat = 24
    var isLightSurface: Bool = false
    /// Explicit illumination (`0.08...1.0`) & step rotation so Dzikir mode rotates the central 3D Moon directly with every Dzikir count!
    var customIllumination: Double? = nil
    var customRotationStep: Int? = nil
    var isFullMoonMilestone: Bool = false

    private var illumination: Double {
        if let customIllumination {
            return min(1.0, max(0.10, customIllumination))
        }
        let phase = Double(max(1, min(30, hijriDay)) - 1) / 29.53
        return max(0.10, 0.5 * (1.0 - cos(2.0 * .pi * phase)))
    }

    var body: some View {
        Group {
            if let explicitStep = customRotationStep {
                moonCanvasBody(slot: explicitStep)
            } else {
                TimelineView(.periodic(from: .now, by: 1.4)) { context in
                    let ambientSlot = Int(context.date.timeIntervalSinceReferenceDate / 1.4) % 48
                    moonCanvasBody(slot: ambientSlot)
                }
            }
        }
    }

    @ViewBuilder
    private func moonCanvasBody(slot: Int) -> some View {
        let waxing = customIllumination != nil ? true : (hijriDay <= 15)

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            isFullMoonMilestone
                                ? Color(red: 1.0, green: 0.90, blue: 0.58).opacity(isLightSurface ? 0.36 : 0.48)
                                : (isLightSurface
                                    ? Color.black.opacity(0.08)
                                    : Color(red: 1.0, green: 0.96, blue: 0.85).opacity(0.24)),
                            .clear
                        ],
                        center: .center,
                        startRadius: diameter * 0.24,
                        endRadius: diameter * (isFullMoonMilestone ? 0.92 : 0.76)
                    )
                )
                .frame(width: diameter * 1.42, height: diameter * 1.42)

            if let cg = WatchSelenographicRasterCache.moonImage(
                illumination: illumination,
                isWaxing: waxing,
                rotationPhase: slot
            ) {
                Image(decorative: cg, scale: 2.0)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: diameter, height: diameter)
                    .shadow(color: Color.black.opacity(isLightSurface ? 0.16 : 0.32), radius: diameter > 50 ? 6 : 2.2, x: 0, y: diameter > 50 ? 3 : 1)
            } else {
                Circle()
                    .fill(Color(white: 0.85))
                    .frame(width: diameter, height: diameter)
            }
        }
        .frame(width: diameter, height: diameter)
    }
}

// MARK: - 16 Rich Watch Themes (Pure Crisp White · Soft Pink · Rose Pink · Fuchsia · Jewel Colors · OLED)

struct WatchThemePalette: Equatable {
    let isLightCanvas: Bool
    let canvasTop: Color
    let canvasBottom: Color
    let ambientGlow: Color
    let accent: Color
    let medallionGold: Color
    var customPrimaryInk: Color? = nil

    var primaryInk: Color {
        if let customPrimaryInk { return customPrimaryInk }
        return isLightCanvas
            ? Color(red: 0.08, green: 0.09, blue: 0.12)
            : Color.white
    }

    var secondaryInk: Color {
        primaryInk.opacity(isLightCanvas ? 0.60 : 0.68)
    }

    var tertiaryInk: Color {
        primaryInk.opacity(isLightCanvas ? 0.42 : 0.48)
    }

    var hairline: Color {
        isLightCanvas
            ? Color.black.opacity(0.075)
            : Color.white.opacity(0.13)
    }

    static func resolve(
        style: QuranWatchBackdropStyle,
        appThemeRaw: String
    ) -> WatchThemePalette {
        switch style {
        case .pureWhite:
            return WatchThemePalette(
                isLightCanvas: true,
                canvasTop: Color(red: 1.00, green: 1.00, blue: 1.00),
                canvasBottom: Color(red: 0.955, green: 0.960, blue: 0.972),
                ambientGlow: Color(red: 0.90, green: 0.93, blue: 0.98).opacity(0.55),
                accent: Color(red: 0.14, green: 0.46, blue: 0.39),
                medallionGold: Color(red: 0.66, green: 0.48, blue: 0.14),
                customPrimaryInk: Color(red: 0.07, green: 0.08, blue: 0.11)
            )
        case .softPink:
            return WatchThemePalette(
                isLightCanvas: true,
                canvasTop: Color(red: 1.00, green: 0.945, blue: 0.968),
                canvasBottom: Color(red: 0.985, green: 0.855, blue: 0.908),
                ambientGlow: Color.white.opacity(0.60),
                accent: Color(red: 0.84, green: 0.18, blue: 0.48),
                medallionGold: Color(red: 0.78, green: 0.22, blue: 0.48),
                customPrimaryInk: Color(red: 0.24, green: 0.07, blue: 0.15)
            )
        case .rosePink:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.88, green: 0.22, blue: 0.52),
                canvasBottom: Color(red: 0.48, green: 0.08, blue: 0.27),
                ambientGlow: Color(red: 1.00, green: 0.62, blue: 0.80).opacity(0.36),
                accent: Color(red: 1.00, green: 0.78, blue: 0.88),
                medallionGold: Color(red: 1.00, green: 0.86, blue: 0.64)
            )
        case .berryFuchsia:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.68, green: 0.08, blue: 0.44),
                canvasBottom: Color(red: 0.24, green: 0.03, blue: 0.16),
                ambientGlow: Color(red: 0.98, green: 0.36, blue: 0.72).opacity(0.34),
                accent: Color(red: 1.0, green: 0.66, blue: 0.86),
                medallionGold: Color(red: 0.98, green: 0.82, blue: 0.54)
            )
        case .pureOLED:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.02, green: 0.02, blue: 0.03),
                canvasBottom: Color.black,
                ambientGlow: Color.white.opacity(0.05),
                accent: Color.white,
                medallionGold: Color(red: 0.86, green: 0.69, blue: 0.36)
            )
        case .lunarMidnight:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.09, green: 0.14, blue: 0.27),
                canvasBottom: Color(red: 0.02, green: 0.04, blue: 0.09),
                ambientGlow: Color(red: 0.44, green: 0.64, blue: 0.96).opacity(0.28),
                accent: Color(red: 0.64, green: 0.80, blue: 1.0),
                medallionGold: Color(red: 0.90, green: 0.74, blue: 0.42)
            )
        case .emeraldRawdah:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.08, green: 0.34, blue: 0.25),
                canvasBottom: Color(red: 0.03, green: 0.13, blue: 0.10),
                ambientGlow: Color(red: 0.26, green: 0.78, blue: 0.56).opacity(0.30),
                accent: Color(red: 0.48, green: 0.92, blue: 0.72),
                medallionGold: Color(red: 0.92, green: 0.78, blue: 0.46)
            )
        case .sapphireFajr:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.10, green: 0.26, blue: 0.52),
                canvasBottom: Color(red: 0.03, green: 0.09, blue: 0.22),
                ambientGlow: Color(red: 0.36, green: 0.64, blue: 0.98).opacity(0.32),
                accent: Color(red: 0.58, green: 0.80, blue: 1.0),
                medallionGold: Color(red: 0.92, green: 0.76, blue: 0.44)
            )
        case .tealOcean:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.07, green: 0.35, blue: 0.39),
                canvasBottom: Color(red: 0.02, green: 0.13, blue: 0.16),
                ambientGlow: Color(red: 0.24, green: 0.82, blue: 0.84).opacity(0.28),
                accent: Color(red: 0.48, green: 0.92, blue: 0.92),
                medallionGold: Color(red: 0.92, green: 0.78, blue: 0.48)
            )
        case .cobaltSky:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.16, green: 0.34, blue: 0.68),
                canvasBottom: Color(red: 0.05, green: 0.12, blue: 0.30),
                ambientGlow: Color(red: 0.46, green: 0.70, blue: 1.0).opacity(0.32),
                accent: Color(red: 0.66, green: 0.84, blue: 1.0),
                medallionGold: Color(red: 0.94, green: 0.80, blue: 0.48)
            )
        case .violetLayl:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.27, green: 0.17, blue: 0.49),
                canvasBottom: Color(red: 0.09, green: 0.05, blue: 0.19),
                ambientGlow: Color(red: 0.64, green: 0.48, blue: 0.98).opacity(0.30),
                accent: Color(red: 0.78, green: 0.66, blue: 1.0),
                medallionGold: Color(red: 0.92, green: 0.76, blue: 0.48)
            )
        case .crimsonDawn:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.48, green: 0.14, blue: 0.20),
                canvasBottom: Color(red: 0.17, green: 0.04, blue: 0.07),
                ambientGlow: Color(red: 0.94, green: 0.42, blue: 0.46).opacity(0.28),
                accent: Color(red: 0.98, green: 0.66, blue: 0.68),
                medallionGold: Color(red: 0.96, green: 0.80, blue: 0.50)
            )
        case .amberSahara:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.42, green: 0.27, blue: 0.11),
                canvasBottom: Color(red: 0.15, green: 0.09, blue: 0.03),
                ambientGlow: Color(red: 0.96, green: 0.72, blue: 0.32).opacity(0.28),
                accent: Color(red: 0.98, green: 0.80, blue: 0.46),
                medallionGold: Color(red: 0.98, green: 0.84, blue: 0.52)
            )
        case .oliveSage:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.21, green: 0.32, blue: 0.22),
                canvasBottom: Color(red: 0.07, green: 0.12, blue: 0.08),
                ambientGlow: Color(red: 0.56, green: 0.78, blue: 0.56).opacity(0.26),
                accent: Color(red: 0.72, green: 0.90, blue: 0.70),
                medallionGold: Color(red: 0.90, green: 0.78, blue: 0.46)
            )
        case .matchAppTheme:
            return resolveAppMatchedPalette(appThemeRaw)
        }
    }

    private static func resolveAppMatchedPalette(_ raw: String) -> WatchThemePalette {
        switch raw {
        case "madinah", "jumuah":
            return resolve(style: .emeraldRawdah, appThemeRaw: raw)
        case "sage":
            return resolve(style: .oliveSage, appThemeRaw: raw)
        case "mist":
            return resolve(style: .tealOcean, appThemeRaw: raw)
        case "cobalt", "ramadan":
            return resolve(style: .cobaltSky, appThemeRaw: raw)
        case "violet":
            return resolve(style: .violetLayl, appThemeRaw: raw)
        case "fuchsia":
            return resolve(style: .berryFuchsia, appThemeRaw: raw)
        case "rose", "blossom":
            return resolve(style: .rosePink, appThemeRaw: raw)
        case "dusk":
            return resolve(style: .softPink, appThemeRaw: raw)
        case "crimson", "eid":
            return resolve(style: .crimsonDawn, appThemeRaw: raw)
        case "dune", "amber":
            return resolve(style: .amberSahara, appThemeRaw: raw)
        case "ivory", "linen":
            return resolve(style: .pureWhite, appThemeRaw: raw)
        case "ink":
            return resolve(style: .pureOLED, appThemeRaw: raw)
        default:
            return resolve(style: .sapphireFajr, appThemeRaw: raw)
        }
    }
}

struct WatchAtmosphericBackdrop: View {
    var backdropStyle: QuranWatchBackdropStyle = .matchAppTheme
    var appThemeRaw: String = "ivory"

    var body: some View {
        let p = WatchThemePalette.resolve(style: backdropStyle, appThemeRaw: appThemeRaw)

        GeometryReader { geo in
            let maxSide = max(140, max(geo.size.width, geo.size.height))
            ZStack {
                LinearGradient(
                    colors: [p.canvasTop, p.canvasBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [p.ambientGlow, .clear],
                    center: UnitPoint(x: 0.78, y: 0.10),
                    startRadius: 4,
                    endRadius: maxSide * 0.80
                )
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - watchOS 26 Native Liquid Glass Capsules, Orbs & Cards (Pure White & Rich Color Adaptive!)

extension View {
    @ViewBuilder
    func watchGlassCard(cornerRadius: CGFloat = 15, prominent: Bool = false, isLight: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if isLight {
            watchLightGlassShape(shape, prominent: prominent)
        } else {
            #if compiler(>=6.2)
            if #available(watchOS 26.0, *) {
                self.glassEffect(prominent ? .regular.interactive() : .regular, in: shape)
            } else {
                watchDarkFallbackGlassShape(shape, prominent: prominent)
            }
            #else
            watchDarkFallbackGlassShape(shape, prominent: prominent)
            #endif
        }
    }

    @ViewBuilder
    func watchGlassCapsule(prominent: Bool = false, isLight: Bool = false, interactive: Bool = true) -> some View {
        let shape = Capsule(style: .continuous)
        if isLight {
            watchLightGlassShape(shape, prominent: prominent)
        } else {
            #if compiler(>=6.2)
            if #available(watchOS 26.0, *) {
                if prominent {
                    self.glassEffect(
                        interactive
                            ? .regular.tint(Color.white.opacity(0.22)).interactive()
                            : .regular.tint(Color.white.opacity(0.22)),
                        in: .capsule
                    )
                } else {
                    self.glassEffect(interactive ? .regular.interactive() : .regular, in: .capsule)
                }
            } else {
                watchDarkFallbackGlassShape(shape, prominent: prominent)
            }
            #else
            watchDarkFallbackGlassShape(shape, prominent: prominent)
            #endif
        }
    }

    @ViewBuilder
    func watchGlassOrb(prominent: Bool = false, isLight: Bool = false, interactive: Bool = true) -> some View {
        let shape = Circle()
        if isLight {
            watchLightGlassShape(shape, prominent: prominent)
        } else {
            #if compiler(>=6.2)
            if #available(watchOS 26.0, *) {
                self.glassEffect(interactive ? .regular.interactive() : .regular, in: .circle)
            } else {
                watchDarkFallbackGlassShape(shape, prominent: prominent)
            }
            #else
            watchDarkFallbackGlassShape(shape, prominent: prominent)
            #endif
        }
    }

    @ViewBuilder
    private func watchLightGlassShape<S: InsettableShape>(_ shape: S, prominent: Bool) -> some View {
        self
            .background {
                ZStack {
                    if prominent {
                        shape.fill(.ultraThinMaterial)
                            .environment(\.colorScheme, .light)
                    }
                    shape.fill(
                        prominent
                            ? Color.white.opacity(0.72)
                            : Color.black.opacity(0.036)
                    )
                }
            }
            .overlay(
                shape.strokeBorder(
                    Color.black.opacity(prominent ? 0.11 : 0.065),
                    lineWidth: 0.75
                )
            )
    }

    @ViewBuilder
    private func watchDarkFallbackGlassShape<S: InsettableShape>(_ shape: S, prominent: Bool) -> some View {
        self
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(prominent ? 0.24 : 0.13),
                                Color.white.opacity(prominent ? 0.10 : 0.04)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
            }
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(prominent ? 0.54 : 0.30),
                            Color.white.opacity(prominent ? 0.18 : 0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.85
                )
            )
    }
}

// MARK: - Zero-Truncation Horizontal Marquee Text for Long Dhikr Phrases

/// Centers text calmly when it fits; when longer than the container (`kalimatnya ga muat`),
/// smoothly glides horizontally (`berjalan horizontally`) in a seamless marquee loop — NEVER truncated!
struct WatchOverflowMarqueeText: View {
    let text: String
    let font: Font
    let color: Color
    var isRTL: Bool = false
    var speed: Double = 22.0
    var gap: CGFloat = 28.0
    var height: CGFloat = 22.0

    @State private var textWidth: CGFloat = 0
    @State private var anchorDate: Date = Date()

    var body: some View {
        GeometryReader { geo in
            let containerW = max(40, geo.size.width)
            let overflows = textWidth > (containerW - 4)

            if overflows {
                let cycleW = max(1, textWidth + gap)
                TimelineView(.animation(minimumInterval: 1.0 / 45.0)) { timeline in
                    let elapsed = max(0, timeline.date.timeIntervalSince(anchorDate))
                    let shift = CGFloat(elapsed * speed).truncatingRemainder(dividingBy: cycleW)

                    HStack(spacing: gap) {
                        singleLabel
                        singleLabel
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .offset(x: isRTL ? shift - cycleW : -shift)
                    .frame(width: containerW, height: height, alignment: .leading)
                }
                .clipped()
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: .black, location: 0.07),
                            .init(color: .black, location: 0.93),
                            .init(color: .clear, location: 1.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
            } else {
                singleLabel
                    .frame(width: containerW, height: height, alignment: .center)
            }
        }
        .frame(height: height)
        .background(
            singleLabel
                .fixedSize(horizontal: true, vertical: false)
                .hidden()
                .background(
                    GeometryReader { mGeo in
                        Color.clear
                            .onAppear {
                                textWidth = ceil(mGeo.size.width)
                                anchorDate = Date()
                            }
                            .onChange(of: mGeo.size.width) { _, nextW in
                                textWidth = ceil(nextW)
                                anchorDate = Date()
                            }
                    }
                )
        )
        .onChange(of: text) { _, _ in
            anchorDate = Date()
        }
    }

    private var singleLabel: some View {
        Text(isRTL ? "\u{200F}\(text)" : text)
            .font(font)
            .foregroundStyle(color)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .environment(\.layoutDirection, .leftToRight)
    }
}
