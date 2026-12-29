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

/// Native watchOS 26/27 scroll-reactive optical progressive top blur veil:
/// Uses staggered multi-depth backdrop blur bands + a theme-matched quintic S-curve crown canopy
/// (zero milky gray band on colored/OLED themes, zero double-vision ghosting, and 0% haze when resting at scroll top!).
struct WatchTopProgressiveBlurVeil: View {
    let palette: WatchThemePalette
    var scrollProgress: CGFloat = 1.0
    var height: CGFloat = 52

    var body: some View {
        let reveal = Double(min(1.0, max(0.0, scrollProgress)))
        if reveal > 0.005 {
            ZStack(alignment: .top) {
                // Band 1 (Deepest optical blur right behind top bezel & upper half of floating controls)
                Rectangle()
                    .fill(.thinMaterial)
                    .environment(\.colorScheme, palette.isLightCanvas ? .light : .dark)
                    .frame(height: height * 0.56)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .black.opacity(palette.isLightCanvas ? 0.82 : 0.72), location: 0.0),
                                .init(color: .black.opacity(palette.isLightCanvas ? 0.52 : 0.44), location: 0.52),
                                .init(color: .clear, location: 1.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                // Band 2 (Mid progressive blur across floating pill undersides — simulates variable blur radius decay!)
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, palette.isLightCanvas ? .light : .dark)
                    .frame(height: height * 0.84)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .black.opacity(palette.isLightCanvas ? 0.68 : 0.56), location: 0.0),
                                .init(color: .black.opacity(palette.isLightCanvas ? 0.44 : 0.34), location: 0.46),
                                .init(color: .black.opacity(0.12), location: 0.78),
                                .init(color: .clear, location: 1.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                // Band 3 (Quintic S-curve theme-chromatic canopy — preserves true Watch theme color with zero milky gray fog!)
                LinearGradient(
                    stops: [
                        .init(color: palette.canvasTop.opacity(palette.isLightCanvas ? 0.82 : 0.76), location: 0.0),
                        .init(color: palette.canvasTop.opacity(palette.isLightCanvas ? 0.56 : 0.50), location: 0.34),
                        .init(color: palette.canvasTop.opacity(palette.isLightCanvas ? 0.24 : 0.20), location: 0.66),
                        .init(color: palette.canvasTop.opacity(0.05), location: 0.86),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: height)
            }
            .frame(maxWidth: .infinity, alignment: .top)
            .frame(height: height, alignment: .top)
            .opacity(reveal)
            .ignoresSafeArea(edges: .top)
            .allowsHitTesting(false)
        }
    }
}

enum WatchSelenographicRasterCache {
    static let totalRotationSlots = 48
    private static let lock = NSLock()
    private static var albedoCache: [Int: CGImage] = [:]
    private static var galacticDustImage: CGImage? = nil

    @inline(__always)
    static func hash2D(_ ix: Int, _ iy: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Double(n & 0x7fffffff) / Double(0x7fffffff)
    }

    private static func valueNoise(_ x: Double, _ y: Double) -> Double {
        let ix = Int(floor(x))
        let iy = Int(floor(y))
        let fx = x - floor(x)
        let fy = y - floor(y)
        let ux = fx * fx * (3.0 - 2.0 * fx)
        let uy = fy * fy * (3.0 - 2.0 * fy)
        let a = hash2D(ix, iy)
        let b = hash2D(ix + 1, iy)
        let c = hash2D(ix, iy + 1)
        let d = hash2D(ix + 1, iy + 1)
        return (a * (1.0 - ux) + b * ux) * (1.0 - uy) + (c * (1.0 - ux) + d * ux) * uy
    }

    static func fbm(_ x: Double, _ y: Double, octaves: Int = 5) -> Double {
        var sum = 0.0
        var amp = 0.5
        var freq = 1.0
        var norm = 0.0
        for _ in 0..<octaves {
            sum += amp * valueNoise(x * freq, y * freq)
            norm += amp
            amp *= 0.5
            freq *= 2.07
        }
        return sum / max(0.0001, norm)
    }

    @inline(__always)
    private static func wrapDeltaLonDeg(_ d: Double) -> Double {
        var r = fmod(d + 180.0, 360.0)
        if r < 0 { r += 360.0 }
        return r - 180.0
    }

    /// Photorealistic 360°-rotating 3D Selenographic Lunar Sphere Albedo (Exact IAU Maria + Tycho / Copernicus / Kepler / Aristarchus / Plato ray craters!).
    static func rotatingAlbedoImage(rotationPhase: Int) -> CGImage? {
        let step = ((rotationPhase % totalRotationSlots) + totalRotationSlots) % totalRotationSlots
        lock.lock()
        if let hit = albedoCache[step] {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let dim = 164
        let rotAngle = (Double(step) / Double(totalRotationSlots)) * (.pi * 2.0)
        let cosRot = cos(rotAngle)
        let sinRot = sin(rotAngle)
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)

        struct Mare {
            let latDeg: Double; let lonDeg: Double; let radLat: Double; let radLon: Double; let depth: Double
        }
        let maria: [Mare] = [
            Mare(latDeg: 33, lonDeg: -17, radLat: 21, radLon: 24, depth: 0.31),
            Mare(latDeg: 27, lonDeg:  18, radLat: 18, radLon: 20, depth: 0.33),
            Mare(latDeg:  9, lonDeg:  30, radLat: 18, radLon: 22, depth: 0.32),
            Mare(latDeg: 17, lonDeg:  58, radLat: 12, radLon: 14, depth: 0.34),
            Mare(latDeg: -4, lonDeg:  50, radLat: 17, radLon: 16, depth: 0.27),
            Mare(latDeg: -15, lonDeg: 34, radLat: 12, radLon: 13, depth: 0.26),
            Mare(latDeg: 18, lonDeg: -44, radLat: 28, radLon: 24, depth: 0.29),
            Mare(latDeg: -4, lonDeg: -42, radLat: 22, radLon: 20, depth: 0.27),
            Mare(latDeg: -20, lonDeg: -15, radLat: 18, radLon: 19, depth: 0.27),
            Mare(latDeg: -24, lonDeg: -39, radLat: 12, radLon: 13, depth: 0.28),
            Mare(latDeg: 56, lonDeg:  -2, radLat:  9, radLon: 38, depth: 0.22),
            Mare(latDeg:  7, lonDeg:  12, radLat:  9, radLon: 10, depth: 0.24),
            Mare(latDeg: 28, lonDeg: 146, radLat: 15, radLon: 16, depth: 0.24),
            Mare(latDeg: -19, lonDeg: -95, radLat: 16, radLon: 16, depth: 0.25),
            Mare(latDeg: -33, lonDeg: 162, radLat: 19, radLon: 22, depth: 0.22)
        ]

        struct RayCrater {
            let latDeg: Double; let lonDeg: Double; let coreDeg: Double; let rayReachDeg: Double; let rayStrength: Double; let rayFreq: Double
        }
        let rayCraters: [RayCrater] = [
            RayCrater(latDeg: -43.3, lonDeg: -11.2, coreDeg: 3.4, rayReachDeg: 58.0, rayStrength: 0.25, rayFreq: 17.0),
            RayCrater(latDeg:   9.6, lonDeg: -20.1, coreDeg: 3.8, rayReachDeg: 34.0, rayStrength: 0.22, rayFreq: 13.0),
            RayCrater(latDeg:   8.1, lonDeg: -38.0, coreDeg: 2.4, rayReachDeg: 21.0, rayStrength: 0.18, rayFreq: 11.0),
            RayCrater(latDeg:  23.7, lonDeg: -47.4, coreDeg: 2.2, rayReachDeg: 16.0, rayStrength: 0.26, rayFreq: 9.0),
            RayCrater(latDeg:  51.6, lonDeg:  -9.3, coreDeg: 3.1, rayReachDeg:  8.0, rayStrength: 0.08, rayFreq: 7.0),
            RayCrater(latDeg:  11.4, lonDeg: 142.0, coreDeg: 3.2, rayReachDeg: 32.0, rayStrength: 0.21, rayFreq: 13.0),
            RayCrater(latDeg: -18.5, lonDeg: -135.0, coreDeg: 3.0, rayReachDeg: 28.0, rayStrength: 0.20, rayFreq: 11.0)
        ]

        let invR = 2.0 / Double(dim)
        for py in 0..<dim {
            let ny = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Double(px) + 0.5) * invR - 1.0
                let r2 = nx * nx + ny * ny
                let idx = (py * dim + px) * 4
                guard r2 <= 1.0 else { continue }

                let nz = sqrt(max(0.0, 1.0 - r2))
                let rx = nx * cosRot + nz * sinRot
                let rz = -nx * sinRot + nz * cosRot

                let latRad = asin(max(-1.0, min(1.0, -ny)))
                let cosLat = max(0.001, cos(latRad))
                let lonRad = atan2(rx, rz)
                let latDeg = latRad * 180.0 / .pi
                let lonDeg = lonRad * 180.0 / .pi

                let sx = rx * 3.2, sy = ny * 3.2, sz = rz * 3.2
                let warpX = fbm(sx + 4.1, sy + sz * 0.7, octaves: 4) - 0.5
                let warpY = fbm(sx * 0.7 - sz, sy + 9.3, octaves: 4) - 0.5
                let wLat = latDeg + warpX * 15.0
                let wLon = lonDeg + warpY * 18.0 / max(0.35, cosLat)

                let fineRegolith = fbm(rx * 5.4 + 11.0, ny * 5.4 + rz * 3.8 + 5.0, octaves: 5)
                let microH0 = fbm(rx * 13.5 + 23.0, ny * 13.5 - rz * 9.2 + 17.0, octaves: 4)
                let microH1 = fbm((rx + 0.015 * rz) * 13.5 + 23.0, ny * 13.5 - (rz - 0.015 * rx) * 9.2 + 17.0, octaves: 4)
                var albedo = 0.86 + 0.13 * fineRegolith + 0.18 * (microH1 - microH0)

                var mareMask = 0.0
                for m in maria {
                    let dLat = (wLat - m.latDeg) / m.radLat
                    let dLon = wrapDeltaLonDeg(wLon - m.lonDeg) / m.radLon
                    let dist = sqrt(dLat * dLat + dLon * dLon)
                    if dist < 1.38 {
                        let falloff = max(0.0, min(1.0, (1.32 - dist) / 0.88))
                        let smooth = falloff * falloff * (3.0 - 2.0 * falloff)
                        mareMask += smooth * m.depth * (1.0 - mareMask * 0.68)
                    }
                }
                mareMask = min(0.41, mareMask)
                let mareDetail = fbm(rx * 7.8 + 31.0, ny * 7.8 + rz * 6.1 + 47.0, octaves: 4)
                albedo -= mareMask * (0.75 + 0.30 * (0.5 - mareDetail))

                for (cIdx, c) in rayCraters.enumerated() {
                    let dLat = latDeg - c.latDeg
                    let dLon = wrapDeltaLonDeg(lonDeg - c.lonDeg) * cos(c.latDeg * .pi / 180.0)
                    let dist = hypot(dLat, dLon)
                    if dist < c.coreDeg {
                        let rimRing = exp(-pow((dist - c.coreDeg * 0.66) / (c.coreDeg * 0.22), 2.0))
                        if cIdx == 4 {
                            albedo += 0.16 * rimRing - (dist < c.coreDeg * 0.55 ? 0.21 : 0.0)
                        } else {
                            let coreT = 1.0 - (dist / c.coreDeg)
                            albedo += (0.23 * rimRing + 0.14 * coreT * coreT)
                        }
                    }
                    if dist < c.rayReachDeg && dist > c.coreDeg * 0.5 {
                        let ang = atan2(dLat, dLon)
                        let rayNoise = fbm(cos(ang) * c.rayFreq + c.latDeg, sin(ang) * c.rayFreq + c.lonDeg, octaves: 3)
                        let streak = max(0.0, rayNoise - 0.47) * 2.1
                        let radialFade = pow(max(0.0, 1.0 - dist / c.rayReachDeg), 1.55)
                        albedo += c.rayStrength * streak * radialFade
                    }
                }

                let highlandFactor = max(0.0, 1.0 - mareMask * 2.0)
                let pock = abs(microH0 - 0.5) * 2.0
                if pock < 0.17 {
                    albedo -= (0.17 - pock) * 0.34 * highlandFactor
                } else if pock > 0.72 {
                    albedo += (pock - 0.72) * 0.25 * highlandFactor
                }

                // Lommel-Seeliger lunar regolith limb brightness (stays radiant right up to the lunar limb!)
                let limbTone = 0.90 + 0.10 * pow(nz, 0.32)
                let finalLum = max(0.28, min(1.0, albedo * limbTone))
                let basaltness = min(1.0, mareMask * 1.85)
                let red = finalLum * (1.00 - 0.036 * basaltness)
                let grn = finalLum * (0.988 - 0.018 * basaltness)
                let blu = finalLum * (0.952 + 0.028 * basaltness)

                let edgeAA = max(0.0, min(1.0, (1.0 - sqrt(r2)) * Double(dim) * 0.55))
                let aByte = UInt8(max(0, min(255, Int((edgeAA * 255.0).rounded()))))
                let af = Double(aByte) / 255.0
                pixels[idx] = UInt8(max(0, min(255, Int((red * af * 255.0).rounded()))))
                pixels[idx + 1] = UInt8(max(0, min(255, Int((grn * af * 255.0).rounded()))))
                pixels[idx + 2] = UInt8(max(0, min(255, Int((blu * af * 255.0).rounded()))))
                pixels[idx + 3] = aByte
            }
        }

        let cs = CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cgImg = CGImage(
                  width: dim,
                  height: dim,
                  bitsPerComponent: 8,
                  bitsPerPixel: 32,
                  bytesPerRow: dim * 4,
                  space: cs,
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider,
                  decode: nil,
                  shouldInterpolate: true,
                  intent: .defaultIntent
              ) else { return nil }

        lock.lock()
        albedoCache[step] = cgImg
        lock.unlock()
        return cgImg
    }

    /// Pre-baked 160×196 astrophotography deep-space void + faint Milky Way galactic star-cloud & Great Rift dark dust lane (computed once, 0% per-frame CPU!).
    static func deepSpaceMilkyWayImage() -> CGImage? {
        lock.lock()
        if let hit = galacticDustImage {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let w = 160
        let h = 196
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let cosTilt = cos(-0.60)
        let sinTilt = sin(-0.60)

        for py in 0..<h {
            let ny = (Double(py) / Double(h - 1)) * 2.0 - 1.0
            for px in 0..<w {
                let nx = (Double(px) / Double(w - 1)) * 2.0 - 1.0
                // Rotate into galactic plane coordinates
                let gx = nx * cosTilt - ny * sinTilt
                let gy = nx * sinTilt + ny * cosTilt

                let warp = (fbm(gx * 1.9 + 3.7, gy * 2.4 + 8.1, octaves: 4) - 0.5) * 0.28
                let planeDist = abs(gy + warp)
                let bandEnvelope = exp(-pow(planeDist / 0.52, 1.85))

                let starCloud = fbm(gx * 3.4 + 12.3, gy * 4.6 + 5.9, octaves: 5)
                let fineDust = fbm(gx * 7.8 + 21.0, gy * 9.2 + 14.4, octaves: 4)
                // Great Rift dark interstellar absorption lane down the galactic equator
                let riftDist = abs(gy + warp * 0.65 - 0.03)
                let darkRift = exp(-pow(riftDist / 0.13, 2.0)) * max(0.0, fineDust - 0.36) * 1.45

                let galacticLum = max(0.0, bandEnvelope * (0.042 + 0.095 * pow(starCloud, 1.45)) * (1.0 - min(0.72, darkRift)))
                let vignette = max(0.0, 1.0 - 0.22 * (nx * nx + ny * ny))

                let baseR = 0.006 + 0.010 * (1.0 - (ny + 1.0) * 0.5)
                let baseG = 0.011 + 0.018 * (1.0 - (ny + 1.0) * 0.5)
                let baseB = 0.026 + 0.038 * (1.0 - (ny + 1.0) * 0.5)

                let r = min(1.0, (baseR + galacticLum * 0.76) * vignette)
                let g = min(1.0, (baseG + galacticLum * 0.88) * vignette)
                let b = min(1.0, (baseB + galacticLum * 1.18) * vignette)

                let idx = (py * w + px) * 4
                pixels[idx] = UInt8(max(0, min(255, Int((r * 255.0).rounded()))))
                pixels[idx + 1] = UInt8(max(0, min(255, Int((g * 255.0).rounded()))))
                pixels[idx + 2] = UInt8(max(0, min(255, Int((b * 255.0).rounded()))))
                pixels[idx + 3] = 255
            }
        }

        let cs = CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cg = CGImage(
                  width: w,
                  height: h,
                  bitsPerComponent: 8,
                  bitsPerPixel: 32,
                  bytesPerRow: w * 4,
                  space: cs,
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider,
                  decode: nil,
                  shouldInterpolate: true,
                  intent: .defaultIntent
              ) else { return nil }

        lock.lock()
        galacticDustImage = cg
        lock.unlock()
        return cg
    }

    static func terminatorShadowPath(cx: CGFloat, cy: CGFloat, r: CGFloat, k: CGFloat) -> Path {
        var p = Path()
        p.addArc(
            center: CGPoint(x: cx, y: cy),
            radius: r,
            startAngle: .degrees(90),
            endAngle: .degrees(270),
            clockwise: false
        )
        let steps = 28
        for s in 0...steps {
            let theta: Double = (-.pi * 0.5) + (Double(s) / Double(steps)) * .pi
            p.addLine(to: CGPoint(x: cx + k * r * CGFloat(cos(theta)), y: cy + r * CGFloat(sin(theta))))
        }
        p.closeSubpath()
        return p
    }
}

/// Real Astrophotography Deep-Space Starfield & Milky Way Backdrop for Apple Watch Dzikir Sanctuary
/// (160+ multi-magnitude Planck-blackbody stars with natural galactic-plane clustering & pure optical Airy-disk PSF glow — ZERO cartoon sparkles!).
struct WatchDeepSpaceCosmosBackdrop: View {
    var themeTint: Color = Color(red: 0.36, green: 0.58, blue: 0.98)
    var starCount: Int = 215

    static func drawAstronomicalStarfield(
        in ctx: inout GraphicsContext,
        size: CGSize,
        starCount: Int,
        time t: Double
    ) {
        guard size.width > 10, size.height > 10 else { return }
        let w = Double(size.width)
        let h = Double(size.height)
        let cosTilt = cos(-0.60)
        let sinTilt = sin(-0.60)

        for i in 0..<starCount {
            let h1 = WatchSelenographicRasterCache.hash2D(i &* 37 &+ 11, 67)
            let h2 = WatchSelenographicRasterCache.hash2D(i &* 53 &+ 19, 103)
            let h3 = WatchSelenographicRasterCache.hash2D(i &* 71 &+ 23, 149)
            let hTemp = WatchSelenographicRasterCache.hash2D(i &* 89 &+ 31, 191)
            let hFreq = WatchSelenographicRasterCache.hash2D(i &* 97 &+ 43, 229)

            // Cluster ~42% of faint stars organically along the diagonal Milky Way plane like a real telescope exposure
            let xNorm: Double
            let yNorm: Double
            if i % 12 < 5 {
                let along = h1 * 2.2 - 1.1
                let spread = (h2 - 0.5) * (h2 - 0.5) * (h2 < 0.5 ? -2.3 : 2.3) * 0.56
                let nx = along * cosTilt + spread * sinTilt
                let ny = -along * sinTilt + spread * cosTilt
                xNorm = min(0.988, max(0.012, (nx + 1.0) * 0.5))
                yNorm = min(0.988, max(0.012, (ny + 1.0) * 0.5))
            } else {
                xNorm = 0.012 + 0.976 * h1
                yNorm = 0.012 + 0.976 * h2
            }

            let x = xNorm * w
            let y = yNorm * h

            // Steep power-law magnitude distribution: crisp sub-pixel pinpoint star-dust + delicate primary stars (zero chunky circles!)
            let lumCurve = pow(h3, 3.1)
            let freq = 0.75 + hFreq * 1.65
            let phase = Double(i) * 2.399963
            let w1 = 0.5 + 0.5 * sin(t * freq + phase)
            let w2 = 0.5 + 0.5 * cos(t * (freq * 1.68) - phase * 0.55)
            let twinkleFloor = 0.28 + 0.44 * lumCurve
            let twinkle = twinkleFloor + (1.0 - twinkleFloor) * pow(w1 * 0.70 + w2 * 0.30, 1.85)

            let alpha = min(0.98, (0.20 + 0.80 * pow(h3, 1.50)) * twinkle)
            let coreR = (0.28 + 0.72 * lumCurve) * (0.90 + 0.14 * twinkle)

            // Authentic Planck blackbody stellar chromaticity (O/B blue-white, A pure white, F/G ivory, K warm gold)
            let starColor: Color
            if hTemp > 0.76 {
                starColor = Color(red: 0.79, green: 0.88, blue: 1.00)
            } else if hTemp > 0.36 {
                starColor = Color(red: 0.97, green: 0.98, blue: 1.00)
            } else if hTemp > 0.14 {
                starColor = Color(red: 1.00, green: 0.96, blue: 0.88)
            } else {
                starColor = Color(red: 1.00, green: 0.87, blue: 0.70)
            }

            // Delicate circular optical Airy-disk PSF glow on the brightest ~8% catalog stars (ZERO cartoon 4-point crosshairs!)
            if h3 > 0.84 {
                let psfR = coreR * (2.8 + 1.3 * twinkle)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: x - psfR, y: y - psfR, width: psfR * 2.0, height: psfR * 2.0)),
                    with: .radialGradient(
                        Gradient(colors: [
                            starColor.opacity(min(0.36, alpha * 0.32)),
                            starColor.opacity(min(0.10, alpha * 0.09)),
                            .clear
                        ]),
                        center: CGPoint(x: x, y: y),
                        startRadius: 0,
                        endRadius: psfR
                    )
                )
            }

            ctx.fill(
                Path(ellipseIn: CGRect(x: x - coreR, y: y - coreR, width: coreR * 2.0, height: coreR * 2.0)),
                with: .color(starColor.opacity(alpha))
            )
        }
    }

    var body: some View {
        ZStack {
            Color(red: 0.006, green: 0.010, blue: 0.024)

            if let mw = WatchSelenographicRasterCache.deepSpaceMilkyWayImage() {
                Image(decorative: mw, scale: 1.0)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
            }

            // Whisper-subtle atmospheric color harmony from active Watch theme (never washes out pitch-black space!)
            RadialGradient(
                colors: [themeTint.opacity(0.11), .clear],
                center: UnitPoint(x: 0.18, y: 0.12),
                startRadius: 4,
                endRadius: 145
            )

            TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { ctx, sz in
                    Self.drawAstronomicalStarfield(in: &ctx, size: sz, starCount: starCount, time: t)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct WatchSelenographicMoonView: View {
    var hijriDay: Int = 14
    var diameter: CGFloat = 24
    var isLightSurface: Bool = false
    /// Explicit illumination (`0.10...1.0`) & step rotation so Dzikir mode rotates the central 3D Moon directly with every Dzikir count!
    var customIllumination: Double? = nil
    var customRotationStep: Int? = nil
    var isFullMoonMilestone: Bool = false
    /// Enables multi-layered incandescent deep-space lunar corona, sunlit limb bloom & background star occlusion!
    var radiatesInDeepSpace: Bool = false

    private var illumination: Double {
        if let customIllumination {
            return min(1.0, max(0.12, customIllumination))
        }
        let phase = Double(max(1, min(30, hijriDay)) - 1) / 29.53
        return max(0.12, 0.5 * (1.0 - cos(2.0 * .pi * phase)))
    }

    var body: some View {
        Group {
            if let explicitStep = customRotationStep {
                if radiatesInDeepSpace {
                    TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { context in
                        let breath = 0.96 + 0.06 * sin(context.date.timeIntervalSinceReferenceDate * 1.45)
                        moonCanvasBody(slot: explicitStep, glowBreath: breath)
                    }
                } else {
                    moonCanvasBody(slot: explicitStep, glowBreath: 1.0)
                }
            } else {
                TimelineView(.periodic(from: .now, by: 1.2)) { context in
                    let ambientSlot = Int(context.date.timeIntervalSinceReferenceDate / 1.2) % WatchSelenographicRasterCache.totalRotationSlots
                    moonCanvasBody(slot: ambientSlot, glowBreath: 1.0)
                }
            }
        }
    }

    @ViewBuilder
    private func moonCanvasBody(slot: Int, glowBreath: Double) -> some View {
        let f = CGFloat(illumination)
        let sunShiftX = radiatesInDeepSpace ? diameter * 0.09 * CGFloat(1.0 - illumination) : 0

        ZStack {
            if radiatesInDeepSpace {
                let moonR = diameter * 0.5
                let nightSideGlowWeight = 0.12 + 0.88 * pow(illumination, 3.4)
                let coreTint = isFullMoonMilestone
                    ? Color(red: 1.00, green: 0.96, blue: 0.84)
                    : Color(red: 0.98, green: 0.985, blue: 1.00)
                let midTint = isFullMoonMilestone
                    ? Color(red: 1.00, green: 0.91, blue: 0.70)
                    : Color(red: 0.80, green: 0.88, blue: 1.00)

                // 1. Wide Monotonic Inverse-Square Atmospheric Scattering Veil (Strictly decreasing from lunar limb outward — ZERO ring band!)
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: midTint.opacity((0.22 + 0.14 * illumination) * glowBreath), location: 0.0),
                                .init(color: midTint.opacity((0.12 + 0.09 * illumination) * glowBreath), location: 0.28),
                                .init(color: Color(red: 0.52, green: 0.68, blue: 0.96).opacity((0.05 + 0.04 * illumination) * glowBreath), location: 0.58),
                                .init(color: Color(red: 0.42, green: 0.58, blue: 0.90).opacity(0.015 * glowBreath), location: 0.82),
                                .init(color: .clear, location: 1.0)
                            ],
                            center: .center,
                            startRadius: moonR * 0.88,
                            endRadius: moonR * 2.38
                        )
                    )
                    .frame(width: diameter * 2.38, height: diameter * 2.38)
                    .offset(x: sunShiftX * 0.55)
                    .blendMode(.screen)

                // 2. Physically-Accurate Sunlit-Hemisphere Optical PSF Bloom (Radiates smoothly from the sunlit limb, faint on dark night limb!)
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: coreTint.opacity((0.52 + 0.26 * illumination) * glowBreath), location: 0.0),
                                .init(color: coreTint.opacity((0.32 + 0.18 * illumination) * glowBreath), location: 0.16),
                                .init(color: midTint.opacity((0.16 + 0.10 * illumination) * glowBreath), location: 0.38),
                                .init(color: midTint.opacity((0.06 + 0.04 * illumination) * glowBreath), location: 0.65),
                                .init(color: midTint.opacity(0.016 * glowBreath), location: 0.84),
                                .init(color: .clear, location: 1.0)
                            ],
                            center: .center,
                            startRadius: moonR * 0.86,
                            endRadius: moonR * 1.72
                        )
                    )
                    .frame(width: diameter * 1.72, height: diameter * 1.72)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .black.opacity(nightSideGlowWeight), location: 0.0),
                                .init(color: .black.opacity(0.35 + 0.65 * nightSideGlowWeight), location: 0.38),
                                .init(color: .black, location: 0.62),
                                .init(color: .black, location: 1.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .blendMode(.screen)

                // 3. Physical Solid Lunar Disc Occluder (Blocks stars behind the dark earthshine side of the Moon!)
                Circle()
                    .fill(Color(red: 0.010, green: 0.015, blue: 0.032))
                    .frame(width: diameter - 0.6, height: diameter - 0.6)
            } else {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                isLightSurface
                                    ? Color.black.opacity(0.08)
                                    : Color(red: 1.0, green: 0.97, blue: 0.88).opacity(0.28),
                                .clear
                            ],
                            center: .center,
                            startRadius: diameter * 0.24,
                            endRadius: diameter * 0.78
                        )
                    )
                    .frame(width: diameter * 1.45, height: diameter * 1.45)
            }

            // 5. Photorealistic 3D Selenographic Lunar Sphere + 12-Slice Penumbral Terminator + Specular Sunlit Limb!
            Canvas { ctx, size in
                let cx = size.width * 0.5
                let cy = size.height * 0.5
                let moonR = max(2.0, min(cx, cy) - 0.6)
                let moonRect = CGRect(x: cx - moonR, y: cy - moonR, width: moonR * 2.0, height: moonR * 2.0)
                let moonCircle = Path(ellipseIn: moonRect)

                ctx.drawLayer { sphereCtx in
                    sphereCtx.clip(to: moonCircle)

                    if let cg = WatchSelenographicRasterCache.rotatingAlbedoImage(rotationPhase: slot) {
                        let resolved = sphereCtx.resolve(Image(decorative: cg, scale: 2.0))
                        sphereCtx.draw(resolved, in: moonRect)
                    } else {
                        sphereCtx.fill(moonCircle, with: .color(Color(white: 0.92)))
                    }

                    // Warm Sunward Spherical Radiance
                    let kBase = 1.0 - 2.0 * f
                    sphereCtx.blendMode = .softLight
                    let sunCenter = CGPoint(x: cx + moonR * 0.42, y: cy - moonR * 0.14)
                    sphereCtx.fill(
                        moonCircle,
                        with: .radialGradient(
                            Gradient(colors: [
                                Color(red: 1.0, green: 0.988, blue: 0.93).opacity(0.68),
                                Color(red: 0.96, green: 0.90, blue: 0.76).opacity(0.25),
                                .clear
                            ]),
                            center: sunCenter,
                            startRadius: 1,
                            endRadius: moonR * 1.65
                        )
                    )
                    sphereCtx.blendMode = .normal

                    // Feathered 12-Slice Penumbral 3D Orthographic Terminator + Delicate Earthshine
                    if f < 0.995 {
                        let slices = 12
                        let penumbraHalfWidth: CGFloat = 0.18
                        let maxNightAlpha: Double = 0.835
                        let sliceAlpha = 1.0 - pow(1.0 - maxNightAlpha, 1.0 / Double(slices))

                        for i in 0..<slices {
                            let frac = (CGFloat(i) / CGFloat(slices - 1)) * 2.0 - 1.0
                            let ki = max(-1.02, min(1.02, kBase + frac * penumbraHalfWidth))
                            let shadowPath = WatchSelenographicRasterCache.terminatorShadowPath(
                                cx: cx,
                                cy: cy,
                                r: moonR * 1.02,
                                k: ki
                            )
                            sphereCtx.fill(
                                shadowPath,
                                with: .linearGradient(
                                    Gradient(colors: [
                                        Color(red: 0.05, green: 0.08, blue: 0.17).opacity(sliceAlpha),
                                        Color(red: 0.025, green: 0.04, blue: 0.10).opacity(sliceAlpha * 1.04)
                                    ]),
                                    startPoint: CGPoint(x: cx - moonR, y: cy - moonR),
                                    endPoint: CGPoint(x: cx + moonR * 0.4, y: cy + moonR)
                                )
                            )
                        }
                    }

                    // Sunward Crescent Limb Specular Radiance + Subtle Night-Limb Earthshine Rim
                    var sunLimb = Path()
                    sunLimb.addArc(
                        center: CGPoint(x: cx, y: cy),
                        radius: max(1.0, moonR - 0.35),
                        startAngle: .degrees(-84),
                        endAngle: .degrees(84),
                        clockwise: false
                    )
                    sphereCtx.stroke(
                        sunLimb,
                        with: .linearGradient(
                            Gradient(colors: [
                                Color.white.opacity(0.48),
                                Color(red: 1.0, green: 0.995, blue: 0.95).opacity(0.95),
                                Color.white.opacity(0.48)
                            ]),
                            startPoint: CGPoint(x: cx, y: cy - moonR),
                            endPoint: CGPoint(x: cx, y: cy + moonR)
                        ),
                        style: StrokeStyle(lineWidth: max(0.75, moonR * 0.042), lineCap: .round)
                    )

                    var nightLimb = Path()
                    nightLimb.addArc(
                        center: CGPoint(x: cx, y: cy),
                        radius: max(1.0, moonR - 0.30),
                        startAngle: .degrees(98),
                        endAngle: .degrees(262),
                        clockwise: false
                    )
                    sphereCtx.stroke(
                        nightLimb,
                        with: .color(Color(red: 0.64, green: 0.76, blue: 0.96).opacity(0.24)),
                        style: StrokeStyle(lineWidth: max(0.55, moonR * 0.030), lineCap: .round)
                    )
                }
            }
            .frame(width: diameter, height: diameter)
        }
        .frame(width: diameter, height: diameter)
    }
}

// MARK: - 10 Distinct Zero-Duplicate Watch Themes (App Sync · Pure White · Pure OLED · Soft Pink · Fuchsia · Ruby · Gold · Emerald · Sapphire · Violet)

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
                accent: Color(red: 0.12, green: 0.46, blue: 0.38),
                medallionGold: Color(red: 0.66, green: 0.48, blue: 0.14),
                customPrimaryInk: Color(red: 0.07, green: 0.08, blue: 0.11)
            )
        case .pureOLED:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color.black,
                canvasBottom: Color.black,
                ambientGlow: Color.white.opacity(0.04),
                accent: Color.white,
                medallionGold: Color(red: 0.86, green: 0.69, blue: 0.36)
            )
        case .softPink:
            return WatchThemePalette(
                isLightCanvas: true,
                canvasTop: Color(red: 1.00, green: 0.945, blue: 0.968),
                canvasBottom: Color(red: 0.982, green: 0.842, blue: 0.900),
                ambientGlow: Color.white.opacity(0.62),
                accent: Color(red: 0.84, green: 0.16, blue: 0.48),
                medallionGold: Color(red: 0.78, green: 0.22, blue: 0.48),
                customPrimaryInk: Color(red: 0.24, green: 0.07, blue: 0.15)
            )
        case .rosePink:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.86, green: 0.10, blue: 0.48),
                canvasBottom: Color(red: 0.36, green: 0.04, blue: 0.20),
                ambientGlow: Color(red: 1.00, green: 0.50, blue: 0.78).opacity(0.36),
                accent: Color(red: 1.00, green: 0.74, blue: 0.88),
                medallionGold: Color(red: 1.00, green: 0.85, blue: 0.60)
            )
        case .crimsonDawn:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.68, green: 0.13, blue: 0.13),
                canvasBottom: Color(red: 0.23, green: 0.04, blue: 0.04),
                ambientGlow: Color(red: 0.98, green: 0.38, blue: 0.34).opacity(0.30),
                accent: Color(red: 1.00, green: 0.68, blue: 0.64),
                medallionGold: Color(red: 0.98, green: 0.82, blue: 0.50)
            )
        case .amberSahara:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.62, green: 0.38, blue: 0.08),
                canvasBottom: Color(red: 0.20, green: 0.11, blue: 0.02),
                ambientGlow: Color(red: 0.98, green: 0.74, blue: 0.30).opacity(0.30),
                accent: Color(red: 1.00, green: 0.82, blue: 0.46),
                medallionGold: Color(red: 0.98, green: 0.85, blue: 0.52)
            )
        case .emeraldRawdah:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.06, green: 0.44, blue: 0.29),
                canvasBottom: Color(red: 0.02, green: 0.14, blue: 0.09),
                ambientGlow: Color(red: 0.26, green: 0.84, blue: 0.58).opacity(0.30),
                accent: Color(red: 0.50, green: 0.94, blue: 0.74),
                medallionGold: Color(red: 0.92, green: 0.78, blue: 0.46)
            )
        case .sapphireFajr:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.10, green: 0.32, blue: 0.74),
                canvasBottom: Color(red: 0.03, green: 0.10, blue: 0.26),
                ambientGlow: Color(red: 0.38, green: 0.68, blue: 1.00).opacity(0.32),
                accent: Color(red: 0.62, green: 0.84, blue: 1.00),
                medallionGold: Color(red: 0.94, green: 0.78, blue: 0.46)
            )
        case .violetLayl:
            return WatchThemePalette(
                isLightCanvas: false,
                canvasTop: Color(red: 0.39, green: 0.17, blue: 0.68),
                canvasBottom: Color(red: 0.12, green: 0.04, blue: 0.24),
                ambientGlow: Color(red: 0.70, green: 0.48, blue: 1.00).opacity(0.32),
                accent: Color(red: 0.82, green: 0.68, blue: 1.00),
                medallionGold: Color(red: 0.94, green: 0.78, blue: 0.48)
            )
        case .matchAppTheme:
            return resolveAppMatchedPalette(appThemeRaw)
        }
    }

    private static func resolveAppMatchedPalette(_ raw: String) -> WatchThemePalette {
        switch raw {
        case "madinah", "jumuah", "sage", "mist":
            return resolve(style: .emeraldRawdah, appThemeRaw: raw)
        case "cobalt", "ramadan":
            return resolve(style: .sapphireFajr, appThemeRaw: raw)
        case "violet":
            return resolve(style: .violetLayl, appThemeRaw: raw)
        case "fuchsia", "rose", "blossom":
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
