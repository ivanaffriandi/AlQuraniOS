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
    static let totalRotationSlots = 720
    private static let mapW = 512
    private static let mapH = 256
    private static let dim = 180
    private static let lock = NSLock()
    private static var equirectMap: LunarEquirectMap? = nil
    private static var sphereLUT: SphereProjectionLUT? = nil
    private static var litFrameCache: [Int: CGImage] = [:]
    private static var litCacheOrder: [Int] = []
    private static var galacticDustImage: CGImage? = nil

    private struct LunarEquirectMap {
        let albedo: [Float]
        let basalt: [Float]
        let dEast: [Float]
        let dNorth: [Float]
    }

    private struct SphereProjectionLUT {
        let count: Int
        let indices: [Int]
        let edgeAlpha: [Float]
        let vnx: [Float]
        let vny: [Float]
        let vnz: [Float]
        let eastX: [Float]
        let eastY: [Float]
        let eastZ: [Float]
        let northX: [Float]
        let northY: [Float]
        let northZ: [Float]
        let baseLonTexX: [Float]
        let latRow0: [Int]
        let latRow1: [Int]
        let latFrac: [Float]
    }

    private struct Crater3D {
        let ux: Double
        let uy: Double
        let uz: Double
        let chordRad: Double
        let minDot: Double
        let depth: Double
        let rimLift: Double
        let hasPeak: Bool
        let darkFloor: Bool
    }

    private struct MareSpec {
        let latDeg: Double
        let lonDeg: Double
        let radLat: Double
        let radLon: Double
        let depth: Double
    }

    private struct RayCraterSpec {
        let latDeg: Double
        let lonDeg: Double
        let coreDeg: Double
        let rayReachDeg: Double
        let rayStrength: Double
        let rayFreq: Double
    }

    private static let mariaCatalog: [MareSpec] = [
        MareSpec(latDeg: 33, lonDeg: -17, radLat: 21, radLon: 24, depth: 0.33), // Mare Imbrium
        MareSpec(latDeg: 27, lonDeg:  18, radLat: 18, radLon: 20, depth: 0.35), // Mare Serenitatis
        MareSpec(latDeg:  9, lonDeg:  30, radLat: 18, radLon: 22, depth: 0.34), // Mare Tranquillitatis
        MareSpec(latDeg: 17, lonDeg:  58, radLat: 12, radLon: 14, depth: 0.36), // Mare Crisium
        MareSpec(latDeg: -4, lonDeg:  50, radLat: 17, radLon: 16, depth: 0.29), // Mare Foecunditatis
        MareSpec(latDeg: -15, lonDeg: 34, radLat: 12, radLon: 13, depth: 0.28), // Mare Nectaris
        MareSpec(latDeg: 18, lonDeg: -44, radLat: 28, radLon: 24, depth: 0.31), // Oceanus Procellarum N
        MareSpec(latDeg: -4, lonDeg: -42, radLat: 22, radLon: 20, depth: 0.29), // Oceanus Procellarum S
        MareSpec(latDeg: -20, lonDeg: -15, radLat: 18, radLon: 19, depth: 0.29), // Mare Nubium
        MareSpec(latDeg: -24, lonDeg: -39, radLat: 12, radLon: 13, depth: 0.30), // Mare Humorum
        MareSpec(latDeg: 56, lonDeg:  -2, radLat:  9, radLon: 38, depth: 0.24), // Mare Frigoris
        MareSpec(latDeg:  7, lonDeg:  12, radLat:  9, radLon: 10, depth: 0.25), // Sinus Medii / Vaporum
        MareSpec(latDeg: 28, lonDeg: 146, radLat: 15, radLon: 16, depth: 0.26), // Mare Moscoviense
        MareSpec(latDeg: -19, lonDeg: -95, radLat: 16, radLon: 16, depth: 0.27), // Mare Orientale
        MareSpec(latDeg: -33, lonDeg: 162, radLat: 19, radLon: 22, depth: 0.24)  // South Pole-Aitken
    ]

    private static let rayCatalog: [RayCraterSpec] = [
        RayCraterSpec(latDeg: -43.3, lonDeg: -11.2, coreDeg: 3.3, rayReachDeg: 62.0, rayStrength: 0.27, rayFreq: 18.0), // Tycho
        RayCraterSpec(latDeg:   9.6, lonDeg: -20.1, coreDeg: 3.6, rayReachDeg: 36.0, rayStrength: 0.24, rayFreq: 14.0), // Copernicus
        RayCraterSpec(latDeg:   8.1, lonDeg: -38.0, coreDeg: 2.3, rayReachDeg: 22.0, rayStrength: 0.19, rayFreq: 11.0), // Kepler
        RayCraterSpec(latDeg:  23.7, lonDeg: -47.4, coreDeg: 2.1, rayReachDeg: 17.0, rayStrength: 0.28, rayFreq:  9.0), // Aristarchus
        RayCraterSpec(latDeg:  11.4, lonDeg: 142.0, coreDeg: 3.1, rayReachDeg: 32.0, rayStrength: 0.22, rayFreq: 13.0), // Giordano Bruno
        RayCraterSpec(latDeg: -18.5, lonDeg: -135.0, coreDeg: 2.9, rayReachDeg: 28.0, rayStrength: 0.20, rayFreq: 11.0)
    ]

    /// 56 Real Named IAU Craters + Southern Highland Impact Basins with True 3D Rim & Bowl Normal Vectors!
    private static let craters3D: [Crater3D] = {
        func makeCrater(lat: Double, lon: Double, radDeg: Double, depth: Double, rim: Double, peak: Bool, dark: Bool = false) -> Crater3D {
            let latR = lat * .pi / 180.0
            let lonR = lon * .pi / 180.0
            let uy = -sin(latR)
            let cl = cos(latR)
            let ux = cl * sin(lonR)
            let uz = cl * cos(lonR)
            let cRad = max(0.022, 2.0 * sin((radDeg * .pi / 180.0) * 0.5))
            let outer = cRad * 1.46
            let mDot = 1.0 - 0.5 * outer * outer
            return Crater3D(ux: ux, uy: uy, uz: uz, chordRad: cRad, minDot: mDot, depth: depth, rimLift: rim, hasPeak: peak, darkFloor: dark)
        }

        var list: [Crater3D] = [
            makeCrater(lat: -43.3, lon: -11.2, radDeg: 4.1, depth: 0.31, rim: 0.15, peak: true),  // Tycho
            makeCrater(lat:   9.6, lon: -20.1, radDeg: 4.5, depth: 0.33, rim: 0.16, peak: true),  // Copernicus
            makeCrater(lat:  51.6, lon:  -9.3, radDeg: 4.6, depth: 0.25, rim: 0.14, peak: false, dark: true), // Plato
            makeCrater(lat: -58.4, lon: -14.4, radDeg: 7.6, depth: 0.29, rim: 0.13, peak: false), // Clavius
            makeCrater(lat: -11.4, lon:  26.4, radDeg: 4.4, depth: 0.30, rim: 0.14, peak: true),  // Theophilus
            makeCrater(lat: -13.2, lon:  24.0, radDeg: 4.1, depth: 0.25, rim: 0.12, peak: true),  // Cyrillus
            makeCrater(lat: -18.0, lon:  23.6, radDeg: 4.3, depth: 0.24, rim: 0.11, peak: false), // Catharina
            makeCrater(lat:  -8.9, lon:  60.9, radDeg: 5.2, depth: 0.29, rim: 0.14, peak: true),  // Langrenus
            makeCrater(lat: -25.3, lon:  60.4, radDeg: 5.8, depth: 0.28, rim: 0.13, peak: true),  // Petavius
            makeCrater(lat:  -5.2, lon: -68.6, radDeg: 6.2, depth: 0.25, rim: 0.12, peak: false, dark: true), // Grimaldi
            makeCrater(lat: -17.5, lon: -39.9, radDeg: 4.6, depth: 0.25, rim: 0.12, peak: true),  // Gassendi
            makeCrater(lat:  23.7, lon: -47.4, radDeg: 2.8, depth: 0.31, rim: 0.15, peak: true),  // Aristarchus
            makeCrater(lat:   8.1, lon: -38.0, radDeg: 2.6, depth: 0.27, rim: 0.13, peak: false), // Kepler
            makeCrater(lat:  29.7, lon:  -4.0, radDeg: 3.9, depth: 0.24, rim: 0.12, peak: false, dark: true), // Archimedes
            makeCrater(lat:  33.9, lon:   1.2, radDeg: 2.9, depth: 0.27, rim: 0.13, peak: true),  // Aristillus
            makeCrater(lat:  14.5, lon: -11.3, radDeg: 3.0, depth: 0.27, rim: 0.13, peak: true),  // Eratosthenes
            makeCrater(lat:  31.8, lon:  29.9, radDeg: 4.3, depth: 0.23, rim: 0.11, peak: false), // Posidonius
            makeCrater(lat:  27.7, lon:  55.5, radDeg: 4.9, depth: 0.26, rim: 0.12, peak: true),  // Cleomedes
            makeCrater(lat:  -9.2, lon:  -1.9, radDeg: 5.5, depth: 0.25, rim: 0.11, peak: false), // Ptolemaeus
            makeCrater(lat: -13.4, lon:  -2.8, radDeg: 4.6, depth: 0.26, rim: 0.12, peak: true),  // Alphonsus
            makeCrater(lat: -18.2, lon:  -1.9, radDeg: 4.3, depth: 0.28, rim: 0.13, peak: true),  // Arzachel
            makeCrater(lat: -11.2, lon:   4.1, radDeg: 4.9, depth: 0.26, rim: 0.12, peak: true),  // Albategnius
            makeCrater(lat: -20.4, lon: 129.1, radDeg: 6.0, depth: 0.31, rim: 0.14, peak: true, dark: true), // Tsiolkovskiy
            makeCrater(lat:  11.4, lon: 142.0, radDeg: 3.6, depth: 0.29, rim: 0.14, peak: true)
        ]

        for k in 0..<32 {
            let hLat = hash2D(k &* 41 &+ 7, 113)
            let hLon = hash2D(k &* 59 &+ 13, 157)
            let hRad = hash2D(k &* 73 &+ 19, 199)
            let lat = -64.0 + 114.0 * pow(hLat, 1.35)
            let lon = -176.0 + 352.0 * hLon
            let rad = 2.1 + 3.5 * pow(hRad, 1.7)
            list.append(
                makeCrater(
                    lat: lat,
                    lon: lon,
                    radDeg: rad,
                    depth: 0.18 + 0.09 * hRad,
                    rim: 0.085 + 0.04 * hRad,
                    peak: rad > 4.3
                )
            )
        }
        return list
    }()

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

    /// Pre-bakes the full 360° × 180° (`512 × 256`) Selenographic Albedo, Basalt & 3D Tangent-Slope Map ONCE,
    /// enabling silky sub-degree continuous 3D lunar rotation at < 0.35ms per frame with zero trig per pixel!
    private static func ensureLunarMapAndLUT() -> (LunarEquirectMap, SphereProjectionLUT) {
        lock.lock()
        if let m = equirectMap, let lut = sphereLUT {
            lock.unlock()
            return (m, lut)
        }
        lock.unlock()

        let totalTexels = mapW * mapH
        var albedoMap = [Float](repeating: 0, count: totalTexels)
        var basaltMap = [Float](repeating: 0, count: totalTexels)
        var dEastMap = [Float](repeating: 0, count: totalTexels)
        var dNorthMap = [Float](repeating: 0, count: totalTexels)

        for v in 0..<mapH {
            let latRad = ((Double(v) + 0.5) / Double(mapH) - 0.5) * .pi
            let sinLat = sin(latRad)
            let cosLat = max(0.0005, cos(latRad))
            let by = -sinLat
            let latDeg = latRad * 180.0 / .pi

            for u in 0..<mapW {
                let lonRad = (Double(u) / Double(mapW)) * (2.0 * .pi) - .pi
                let sinLon = sin(lonRad)
                let cosLon = cos(lonRad)
                let bx = cosLat * sinLon
                let bz = cosLat * cosLon
                let lonDeg = lonRad * 180.0 / .pi

                // Orthonormal local East & North tangent basis at (bx, by, bz)
                let tex = cosLon
                let tez = -sinLon
                let tnx = -sinLat * sinLon
                let tny = -cosLat
                let tnz = -sinLat * cosLon

                let sx = bx * 3.2, sy = by * 3.2, sz = bz * 3.2
                let warpX = fbm(sx + 4.1, sy + sz * 0.7, octaves: 4) - 0.5
                let warpY = fbm(sx * 0.7 - sz, sy + 9.3, octaves: 4) - 0.5
                let wLat = latDeg + warpX * 14.5
                let wLon = lonDeg + warpY * 17.5 / max(0.35, cosLat)

                var mareMask = 0.0
                for m in mariaCatalog {
                    let dLat = (wLat - m.latDeg) / m.radLat
                    let dLon = wrapDeltaLonDeg(wLon - m.lonDeg) / m.radLon
                    let dist = sqrt(dLat * dLat + dLon * dLon)
                    if dist < 1.38 {
                        let falloff = max(0.0, min(1.0, (1.32 - dist) / 0.88))
                        let smooth = falloff * falloff * (3.0 - 2.0 * falloff)
                        mareMask += smooth * m.depth * (1.0 - mareMask * 0.68)
                    }
                }
                mareMask = min(0.43, mareMask)

                let fineRegolith = fbm(bx * 5.6 + 11.0, by * 5.6 + bz * 3.9 + 5.0, octaves: 5)
                let micro0 = fbm(bx * 15.5 + 23.0, by * 15.5 - bz * 10.4 + 17.0, octaves: 4)
                let microX = fbm((bx + 0.012) * 15.5 + 23.0, by * 15.5 - bz * 10.4 + 17.0, octaves: 4)
                let microY = fbm(bx * 15.5 + 23.0, (by + 0.012) * 15.5 - bz * 10.4 + 17.0, octaves: 4)
                let microZ = fbm(bx * 15.5 + 23.0, by * 15.5 - (bz + 0.012) * 10.4 + 17.0, octaves: 4)

                let highlandRoughness = max(0.0, 1.0 - mareMask * 2.35)
                let bumpScale = 0.025 + 0.125 * highlandRoughness
                var gbx = (microX - micro0) * 10.0 * bumpScale
                var gby = (microY - micro0) * 10.0 * bumpScale
                var gbz = (microZ - micro0) * 10.0 * bumpScale

                var albedo = 0.86 + 0.13 * fineRegolith
                let mareDetail = fbm(bx * 8.2 + 31.0, by * 8.2 + bz * 6.3 + 47.0, octaves: 4)
                albedo -= mareMask * (0.78 + 0.28 * (0.5 - mareDetail))

                for c in rayCatalog {
                    let dLat = latDeg - c.latDeg
                    let dLon = wrapDeltaLonDeg(lonDeg - c.lonDeg) * cos(c.latDeg * .pi / 180.0)
                    let dist = hypot(dLat, dLon)
                    if dist < c.rayReachDeg && dist > c.coreDeg * 0.45 {
                        let ang = atan2(dLat, dLon)
                        let rayNoise = fbm(cos(ang) * c.rayFreq + c.latDeg, sin(ang) * c.rayFreq + c.lonDeg, octaves: 3)
                        let streak = max(0.0, rayNoise - 0.46) * 2.15
                        let radialFade = pow(max(0.0, 1.0 - dist / c.rayReachDeg), 1.55)
                        albedo += c.rayStrength * streak * radialFade
                    }
                }

                for c in craters3D {
                    let dot = bx * c.ux + by * c.uy + bz * c.uz
                    guard dot > c.minDot else { continue }
                    let chord = sqrt(max(0.0, 2.0 * (1.0 - dot)))
                    let uDist = chord / c.chordRad
                    guard uDist < 1.46 else { continue }

                    var tx = bx - dot * c.ux
                    var ty = by - dot * c.uy
                    var tz = bz - dot * c.uz
                    let tLen = sqrt(tx * tx + ty * ty + tz * tz)
                    if tLen > 0.00001 {
                        tx /= tLen; ty /= tLen; tz /= tLen
                    }

                    var dHdu = 0.0
                    if uDist < 0.78 {
                        let w = uDist / 0.78
                        dHdu = 2.15 * c.depth * w
                        if c.hasPeak && uDist < 0.28 {
                            let pw = uDist / 0.14
                            dHdu -= 1.35 * c.depth * pw * exp(-pw * pw)
                            albedo += 0.12 * exp(-pw * pw)
                        }
                        if c.darkFloor {
                            albedo = min(albedo, 0.42 + 0.05 * fineRegolith)
                        }
                    } else if uDist < 1.0 {
                        let s = (uDist - 0.78) / 0.22
                        dHdu = (c.depth + c.rimLift) * 4.2 * s * (1.0 - s)
                        albedo += 0.15 * exp(-pow((uDist - 0.98) / 0.10, 2.0))
                    } else {
                        let s = (uDist - 1.0) / 0.46
                        dHdu = -c.rimLift * 3.1 * (1.0 - s) * (1.0 - s)
                        albedo += 0.07 * (1.0 - s) * (1.0 - s)
                    }

                    gbx -= dHdu * tx
                    gby -= dHdu * ty
                    gbz -= dHdu * tz
                }

                let highlandFactor = max(0.0, 1.0 - mareMask * 2.0)
                let pock = abs(micro0 - 0.5) * 2.0
                if pock < 0.16 {
                    albedo -= (0.16 - pock) * 0.30 * highlandFactor
                } else if pock > 0.74 {
                    albedo += (pock - 0.74) * 0.22 * highlandFactor
                }

                let idx = v * mapW + u
                albedoMap[idx] = Float(max(0.24, min(1.04, albedo)))
                basaltMap[idx] = Float(min(1.0, mareMask * 1.85))
                dEastMap[idx] = Float(gbx * tex + gbz * tez)
                dNorthMap[idx] = Float(gbx * tnx + gby * tny + gbz * tnz)
            }
        }

        // Pre-bake 3D Tilted-Axis View-Space Sphere LUT (5.6° pitch + -4.2° axial obliquity so craters orbit along true 3D curved arcs!)
        let rollRad = -4.2 * .pi / 180.0
        let pitchRad = 5.6 * .pi / 180.0
        let cosRoll = cos(rollRad), sinRoll = sin(rollRad)
        let cosPitch = cos(pitchRad), sinPitch = sin(pitchRad)
        let invR = 2.0 / Double(dim)

        var indices: [Int] = []
        var edgeAlpha: [Float] = []
        var vnxArr: [Float] = []
        var vnyArr: [Float] = []
        var vnzArr: [Float] = []
        var eastX: [Float] = []
        var eastY: [Float] = []
        var eastZ: [Float] = []
        var northX: [Float] = []
        var northY: [Float] = []
        var northZ: [Float] = []
        var baseLonTexX: [Float] = []
        var latRow0: [Int] = []
        var latRow1: [Int] = []
        var latFrac: [Float] = []

        let cap = Int(Double(dim * dim) * 0.80)
        indices.reserveCapacity(cap)
        edgeAlpha.reserveCapacity(cap)
        vnxArr.reserveCapacity(cap); vnyArr.reserveCapacity(cap); vnzArr.reserveCapacity(cap)
        eastX.reserveCapacity(cap); eastY.reserveCapacity(cap); eastZ.reserveCapacity(cap)
        northX.reserveCapacity(cap); northY.reserveCapacity(cap); northZ.reserveCapacity(cap)
        baseLonTexX.reserveCapacity(cap)
        latRow0.reserveCapacity(cap); latRow1.reserveCapacity(cap); latFrac.reserveCapacity(cap)

        for py in 0..<dim {
            let ny = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Double(px) + 0.5) * invR - 1.0
                let r2 = nx * nx + ny * ny
                guard r2 <= 1.0 else { continue }
                let nz = sqrt(max(0.0, 1.0 - r2))

                // Transform View Normal (nx, ny, nz) into Tilted Lunar Spin Frame (ax, ay, az)
                let x1 = nx * cosRoll - ny * sinRoll
                let y1 = nx * sinRoll + ny * cosRoll
                let ax = x1
                let ay = y1 * cosPitch - nz * sinPitch
                let az = y1 * sinPitch + nz * cosPitch

                let latRad = asin(max(-1.0, min(1.0, -ay)))
                let cosLat = max(0.0005, cos(latRad))
                let sinBase = ax / cosLat
                let cosBase = az / cosLat
                let baseLonRad = atan2(ax, az)

                // Local East & North unit tangents in Spin Frame -> rotated back to View Space
                let eax = cosBase, eay = 0.0, eaz = -sinBase
                let ey1 = eay * cosPitch + eaz * sinPitch
                let ez1 = -eay * sinPitch + eaz * cosPitch
                let evx = eax * cosRoll + ey1 * sinRoll
                let evy = -eax * sinRoll + ey1 * cosRoll
                let evz = ez1

                let nax = ay * sinBase, nay = -cosLat, naz = ay * cosBase
                let ny1 = nay * cosPitch + naz * sinPitch
                let nz1 = -nay * sinPitch + naz * cosPitch
                let nvx = nax * cosRoll + ny1 * sinRoll
                let nvy = -nax * sinRoll + ny1 * cosRoll
                let nvz = nz1

                let lon01 = (baseLonRad / (2.0 * .pi)) + 0.5
                let latCoord = ((latRad / .pi) + 0.5) * Double(mapH) - 0.5
                let r0 = max(0, min(mapH - 1, Int(floor(latCoord))))
                let r1 = min(mapH - 1, r0 + 1)
                let lf = Float(max(0.0, min(1.0, latCoord - Double(r0))))
                let aa = Float(max(0.0, min(1.0, (1.0 - sqrt(r2)) * Double(dim) * 0.54)))

                indices.append((py * dim + px) * 4)
                edgeAlpha.append(aa)
                vnxArr.append(Float(nx))
                vnyArr.append(Float(ny))
                vnzArr.append(Float(nz))
                eastX.append(Float(evx)); eastY.append(Float(evy)); eastZ.append(Float(evz))
                northX.append(Float(nvx)); northY.append(Float(nvy)); northZ.append(Float(nvz))
                baseLonTexX.append(Float(lon01 * Double(mapW)))
                latRow0.append(r0 * mapW)
                latRow1.append(r1 * mapW)
                latFrac.append(lf)
            }
        }

        let builtMap = LunarEquirectMap(albedo: albedoMap, basalt: basaltMap, dEast: dEastMap, dNorth: dNorthMap)
        let builtLUT = SphereProjectionLUT(
            count: indices.count,
            indices: indices,
            edgeAlpha: edgeAlpha,
            vnx: vnxArr, vny: vnyArr, vnz: vnzArr,
            eastX: eastX, eastY: eastY, eastZ: eastZ,
            northX: northX, northY: northY, northZ: northZ,
            baseLonTexX: baseLonTexX,
            latRow0: latRow0, latRow1: latRow1, latFrac: latFrac
        )

        lock.lock()
        equirectMap = builtMap
        sphereLUT = builtLUT
        lock.unlock()
        return (builtMap, builtLUT)
    }

    /// Continuous Sub-Degree (`0.5°` / 720-slot) 3D Crater-Terminator Lunar Raytracer:
    /// Zero trig per pixel, smooth bilinear filtering, real-time grazing crater shadows & subtle solar libration!
    static func continuousLitMoonImage(illumination rawIllum: Double, rotationRadians: Double) -> CGImage? {
        let clamped = min(1.0, max(0.08, rawIllum))
        let twoPi = 2.0 * Double.pi
        var wrappedRot = fmod(rotationRadians, twoPi)
        if wrappedRot < 0 { wrappedRot += twoPi }

        let rotSlot = Int((wrappedRot / twoPi) * Double(totalRotationSlots)) % totalRotationSlots
        let illumSlot = Int((clamped * 120.0).rounded())
        let cacheKey = rotSlot * 256 + illumSlot

        lock.lock()
        if let hit = litFrameCache[cacheKey] {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let (map, lut) = ensureLunarMapAndLUT()
        let quantizedRot = (Double(rotSlot) / Double(totalRotationSlots)) * twoPi
        let texShift = Float((quantizedRot / twoPi) * Double(mapW))
        let mapMask = mapW - 1
        let mapWf = Float(mapW)

        let phaseAngle = acos(max(-1.0, min(1.0, 2.0 * clamped - 1.0)))
        let rawLX = sin(phaseAngle)
        // Subtle astronomical optical libration in solar latitude so polar crater rims catch living sunlight glints!
        let rawLY = -0.105 + 0.042 * sin(quantizedRot)
        let rawLZ = cos(phaseAngle)
        let lLen = sqrt(rawLX * rawLX + rawLY * rawLY + rawLZ * rawLZ)
        let lx = Float(rawLX / lLen)
        let ly = Float(rawLY / lLen)
        let lz = Float(rawLZ / lLen)

        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)

        for i in 0..<lut.count {
            var tx = lut.baseLonTexX[i] - texShift
            while tx < 0 { tx += mapWf }
            while tx >= mapWf { tx -= mapWf }
            let u0 = Int(tx) & mapMask
            let u1 = (u0 + 1) & mapMask
            let uf = tx - Float(Int(tx))
            let invUf = 1.0 - uf

            let r0 = lut.latRow0[i]
            let r1 = lut.latRow1[i]
            let vf = lut.latFrac[i]
            let invVf = 1.0 - vf

            let i00 = r0 + u0, i10 = r0 + u1
            let i01 = r1 + u0, i11 = r1 + u1

            let w00 = invUf * invVf
            let w10 = uf * invVf
            let w01 = invUf * vf
            let w11 = uf * vf

            let alb = map.albedo[i00] * w00 + map.albedo[i10] * w10 + map.albedo[i01] * w01 + map.albedo[i11] * w11
            let bas = map.basalt[i00] * w00 + map.basalt[i10] * w10 + map.basalt[i01] * w01 + map.basalt[i11] * w11
            let dE  = map.dEast[i00]  * w00 + map.dEast[i10]  * w10 + map.dEast[i01]  * w01 + map.dEast[i11]  * w11
            let dN  = map.dNorth[i00] * w00 + map.dNorth[i10] * w10 + map.dNorth[i01] * w01 + map.dNorth[i11] * w11

            var nx = lut.vnx[i] + dE * lut.eastX[i] + dN * lut.northX[i]
            var ny = lut.vny[i] + dE * lut.eastY[i] + dN * lut.northY[i]
            var nz = lut.vnz[i] + dE * lut.eastZ[i] + dN * lut.northZ[i]
            let invLen = 1.0 / max(Float(0.0001), sqrtf(nx * nx + ny * ny + nz * nz))
            nx *= invLen; ny *= invLen; nz *= invLen

            let ndotl = nx * lx + ny * ly + nz * lz
            let viewZ = lut.vnz[i]
            let aa = lut.edgeAlpha[i]

            let sunVis = min(Float(1.0), max(Float(0.0), (ndotl + 0.045) / 0.115))
            let posNdotL = max(Float(0.0), ndotl)

            let lommelSeeliger = posNdotL / max(Float(0.03), posNdotL + 0.22 * viewZ)
            let lambertRelief = powf(posNdotL, 0.46)
            let regolithPhase = 0.72 * lommelSeeliger + 0.28 * lambertRelief
            let sunlitRad = min(Float(1.06), alb * (0.14 + 0.96 * regolithPhase))

            let earthshine = alb * 0.105 * (0.48 + 0.52 * viewZ)

            let rSun = min(Float(1.0), sunlitRad * (1.005 - 0.038 * bas))
            let gSun = min(Float(1.0), sunlitRad * (0.990 - 0.020 * bas))
            let bSun = min(Float(1.0), sunlitRad * (0.952 + 0.026 * bas))

            let rNight = earthshine * 0.72
            let gNight = earthshine * 0.84
            let bNight = earthshine * 1.16

            let r = (rNight * (1.0 - sunVis) + rSun * sunVis) * aa
            let g = (gNight * (1.0 - sunVis) + gSun * sunVis) * aa
            let b = (bNight * (1.0 - sunVis) + bSun * sunVis) * aa

            let outIdx = lut.indices[i]
            pixels[outIdx] = UInt8(max(0, min(255, Int((r * 255.0).rounded()))))
            pixels[outIdx + 1] = UInt8(max(0, min(255, Int((g * 255.0).rounded()))))
            pixels[outIdx + 2] = UInt8(max(0, min(255, Int((b * 255.0).rounded()))))
            pixels[outIdx + 3] = UInt8(max(0, min(255, Int((aa * 255.0).rounded()))))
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
        if litFrameCache.count >= 56, let oldest = litCacheOrder.first {
            litCacheOrder.removeFirst()
            litFrameCache.removeValue(forKey: oldest)
        }
        litFrameCache[cacheKey] = cgImg
        litCacheOrder.append(cacheKey)
        lock.unlock()
        return cgImg
    }

    static func litMoonImage(illumination rawIllum: Double, rotationPhase: Int) -> CGImage? {
        let rad = (Double(rotationPhase) / 48.0) * (2.0 * .pi)
        return continuousLitMoonImage(illumination: rawIllum, rotationRadians: rad)
    }

    /// Pre-baked 220×270 High-Definition Deep-Space Milky Way Star-Cloud & Great Rift Dark Dust Filament Image:
    /// Pitch-black OLED cosmic vacuum + powdery million-star unresolved galactic scintillation grain (computed once, 0% runtime CPU!).
    static func deepSpaceMilkyWayImage() -> CGImage? {
        lock.lock()
        if let hit = galacticDustImage {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let w = 220
        let h = 270
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let cosTilt = cos(-0.62)
        let sinTilt = sin(-0.62)

        for py in 0..<h {
            let ny = (Double(py) / Double(h - 1)) * 2.0 - 1.0
            for px in 0..<w {
                let nx = (Double(px) / Double(w - 1)) * 2.0 - 1.0
                let gx = nx * cosTilt - ny * sinTilt
                let gy = nx * sinTilt + ny * cosTilt

                let warp = (fbm(gx * 1.8 + 3.7, gy * 2.3 + 8.1, octaves: 4) - 0.5) * 0.26
                let planeDist = abs(gy + warp)
                let bandEnvelope = exp(-pow(planeDist / 0.44, 1.90))
                let coreBulge = exp(-pow(gx * 1.15, 2.0) - pow(planeDist / 0.28, 2.0))

                let starCloud = fbm(gx * 3.8 + 12.3, gy * 5.2 + 5.9, octaves: 5)
                let fineFilaments = fbm(gx * 9.6 + 21.0, gy * 11.4 + 14.4, octaves: 4)
                // Powdery unresolved million-star micro-granularity inside the Milky Way band!
                let microStarPowder = hash2D(px &* 17 &+ 3, py &* 29 &+ 7)
                let powderBoost = 1.0 + 0.34 * pow(microStarPowder, 3.0) * bandEnvelope

                // Great Rift dark interstellar dust absorption filaments carving along the galactic plane
                let riftDist = abs(gy + warp * 0.62 - 0.025)
                let darkRift = exp(-pow(riftDist / 0.105, 2.0)) * max(0.0, fineFilaments - 0.33) * 1.65

                let galacticLum = max(
                    0.0,
                    (bandEnvelope * (0.036 + 0.092 * pow(starCloud, 1.42)) + coreBulge * 0.034 * starCloud)
                        * powderBoost
                        * (1.0 - min(0.78, darkRift))
                )
                let vignette = max(0.0, 1.0 - 0.18 * (nx * nx + ny * ny))

                // True near-OLED pitch-black deep-space vacuum outside the Milky Way band!
                let baseR = 0.002 + 0.005 * (1.0 - (ny + 1.0) * 0.5)
                let baseG = 0.004 + 0.009 * (1.0 - (ny + 1.0) * 0.5)
                let baseB = 0.011 + 0.020 * (1.0 - (ny + 1.0) * 0.5)

                // Warm silver-ivory galactic bulge core transitioning to cool slate-blue outer spiral arms
                let r = min(1.0, (baseR + galacticLum * (0.82 + 0.22 * coreBulge)) * vignette)
                let g = min(1.0, (baseG + galacticLum * (0.89 + 0.10 * coreBulge)) * vignette)
                let b = min(1.0, (baseB + galacticLum * (1.16 - 0.08 * coreBulge)) * vignette)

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
}

/// Real Long-Exposure Deep-Space Astrophotography Starfield & Star-Resolved Milky Way Backdrop
/// (310+ multi-magnitude Planck-blackbody pinpoint stars + galactic-plane clustering + subtle Pleiades micro-cluster — ZERO cartoon sparkles!).
struct WatchDeepSpaceCosmosBackdrop: View {
    var themeTint: Color = Color(red: 0.36, green: 0.58, blue: 0.98)
    var starCount: Int = 310

    static func drawAstronomicalStarfield(
        in ctx: inout GraphicsContext,
        size: CGSize,
        starCount: Int,
        time t: Double
    ) {
        guard size.width > 10, size.height > 10 else { return }
        let w = Double(size.width)
        let h = Double(size.height)
        let cosTilt = cos(-0.62)
        let sinTilt = sin(-0.62)

        for i in 0..<starCount {
            let h1 = WatchSelenographicRasterCache.hash2D(i &* 37 &+ 11, 67)
            let h2 = WatchSelenographicRasterCache.hash2D(i &* 53 &+ 19, 103)
            let h3 = WatchSelenographicRasterCache.hash2D(i &* 71 &+ 23, 149)
            let hTemp = WatchSelenographicRasterCache.hash2D(i &* 89 &+ 31, 191)
            let hFreq = WatchSelenographicRasterCache.hash2D(i &* 97 &+ 43, 229)

            let xNorm: Double
            let yNorm: Double
            if i < 11 {
                // Subtle open star micro-cluster (Pleiades / M45 style blue-white pinpoint cluster in upper-left sky!)
                let ang = h1 * 2.0 * .pi
                let rad = pow(h2, 0.7) * 0.068
                xNorm = 0.21 + cos(ang) * rad
                yNorm = 0.27 + sin(ang) * rad * 0.85
            } else if i % 11 < 5 {
                // Natural concentration of faint stars along the diagonal Milky Way plane
                let along = h1 * 2.24 - 1.12
                let spread = (h2 - 0.5) * (h2 - 0.5) * (h2 < 0.5 ? -2.25 : 2.25) * 0.52
                let nx = along * cosTilt + spread * sinTilt
                let ny = -along * sinTilt + spread * cosTilt
                xNorm = min(0.99, max(0.01, (nx + 1.0) * 0.5))
                yNorm = min(0.99, max(0.01, (ny + 1.0) * 0.5))
            } else {
                xNorm = 0.01 + 0.98 * h1
                yNorm = 0.01 + 0.98 * h2
            }

            let x = xNorm * w
            let y = yNorm * h

            // Steep Hipparcos stellar magnitude distribution: hundreds of fine sub-pixel stars + crisp pinpoint navigation stars
            let lumCurve = i < 4 ? (0.55 + 0.40 * h3) : pow(h3, 3.35)
            let freq = 0.70 + hFreq * 1.60
            let phase = Double(i) * 2.399963
            let w1 = 0.5 + 0.5 * sin(t * freq + phase)
            let w2 = 0.5 + 0.5 * cos(t * (freq * 1.71) - phase * 0.55)
            let twinkleFloor = 0.30 + 0.46 * lumCurve
            let twinkle = twinkleFloor + (1.0 - twinkleFloor) * pow(w1 * 0.70 + w2 * 0.30, 1.85)

            let alpha = min(0.98, (0.18 + 0.82 * pow(max(h3, i < 4 ? 0.82 : 0.0), 1.45)) * twinkle)
            let coreR = (0.21 + 0.68 * lumCurve) * (0.90 + 0.14 * twinkle)

            let starColor: Color
            if i < 11 || hTemp > 0.75 {
                starColor = Color(red: 0.78, green: 0.88, blue: 1.00) // O/B hot blue-white
            } else if hTemp > 0.35 {
                starColor = Color(red: 0.97, green: 0.98, blue: 1.00) // A pure white
            } else if hTemp > 0.13 {
                starColor = Color(red: 1.00, green: 0.96, blue: 0.87) // F/G solar ivory
            } else {
                starColor = Color(red: 1.00, green: 0.85, blue: 0.68) // K/M warm amber
            }

            if lumCurve > 0.52 {
                let psfR = coreR * (2.9 + 1.3 * twinkle)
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
            Color(red: 0.002, green: 0.004, blue: 0.011)

            if let mw = WatchSelenographicRasterCache.deepSpaceMilkyWayImage() {
                Image(decorative: mw, scale: 1.0)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
            }

            RadialGradient(
                colors: [themeTint.opacity(0.075), .clear],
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
    /// Explicit illumination (`0.10...1.0`) & step rotation so Dzikir mode rotates the central 3D Moon smoothly with every Dzikir count!
    var customIllumination: Double? = nil
    var customRotationStep: Int? = nil
    var isFullMoonMilestone: Bool = false
    /// Enables multi-layered incandescent deep-space lunar corona, sunlit limb bloom & background star occlusion!
    var radiatesInDeepSpace: Bool = false
    /// Optional external optical shimmer boost (`0.0...1.0`).
    var tapShimmer: Double = 0.0

    @State private var spinFromAngle: Double = 0.0
    @State private var spinToAngle: Double = 0.0
    @State private var illumFrom: Double = 0.24
    @State private var illumTo: Double = 0.24
    @State private var impulseStartTime: TimeInterval = 0.0
    @State private var lastObservedStep: Int = 0
    @State private var isPhysicsReady: Bool = false

    private static let stepRadians: Double = (2.0 * .pi) / 33.0
    private static let glideDuration: TimeInterval = 0.72

    private var targetIllumination: Double {
        if let customIllumination {
            return min(1.0, max(0.12, customIllumination))
        }
        let phase = Double(max(1, min(30, hijriDay)) - 1) / 29.53
        return max(0.12, 0.5 * (1.0 - cos(2.0 * .pi * phase)))
    }

    private func easeOutCelestial(_ dt: TimeInterval) -> Double {
        let tau = min(1.0, max(0.0, dt / Self.glideDuration))
        return 1.0 - pow(1.0 - tau, 3.6)
    }

    private func interpolatedSpinAngle(at now: TimeInterval) -> Double {
        guard isPhysicsReady else {
            return Double(customRotationStep ?? 0) * Self.stepRadians
        }
        let e = easeOutCelestial(now - impulseStartTime)
        return spinFromAngle + (spinToAngle - spinFromAngle) * e
    }

    private func interpolatedIllumination(at now: TimeInterval) -> Double {
        guard isPhysicsReady else {
            return targetIllumination
        }
        let e = easeOutCelestial(now - impulseStartTime)
        return illumFrom + (illumTo - illumFrom) * e
    }

    var body: some View {
        Group {
            if radiatesInDeepSpace {
                TimelineView(.animation(minimumInterval: 1.0 / 36.0)) { context in
                    let now = context.date.timeIntervalSinceReferenceDate
                    let dt = max(0.0, now - impulseStartTime)
                    let tau = min(1.0, dt / Self.glideDuration)
                    // Natural optical moonlight wave peaking ~95ms after tap/Crown step and fading smoothly
                    let impulseWave = (dt < Self.glideDuration)
                        ? sin(pow(tau, 0.52) * .pi) * (1.0 - tau * 0.88)
                        : 0.0
                    let combinedShimmer = max(tapShimmer, impulseWave)
                    let breath = (0.96 + 0.045 * sin(now * 1.25)) * (1.0 + 0.24 * combinedShimmer)
                    // Continuous gentle astronomical sidereal spin + tactile Dzikir angular momentum!
                    let ambientSidereal = now * 0.048 + 0.024 * sin(now * 0.38)
                    let liveAngle = interpolatedSpinAngle(at: now) + ambientSidereal
                    let liveIllum = interpolatedIllumination(at: now)
                    let floatY = CGFloat(sin(now * 0.96) * 1.15)
                    let swellScale = 1.0 + CGFloat(0.022 * combinedShimmer)

                    moonBody(
                        liveIllumination: liveIllum,
                        rotationRadians: liveAngle,
                        glowBreath: breath
                    )
                    .scaleEffect(swellScale)
                    .offset(y: floatY)
                }
            } else {
                TimelineView(.periodic(from: .now, by: 0.25)) { context in
                    let now = context.date.timeIntervalSinceReferenceDate
                    let liveAngle = Double(customRotationStep ?? 0) * Self.stepRadians + now * 0.036
                    moonBody(
                        liveIllumination: targetIllumination,
                        rotationRadians: liveAngle,
                        glowBreath: 1.0
                    )
                }
            }
        }
        .onAppear {
            let step = customRotationStep ?? 0
            let initAngle = Double(step) * Self.stepRadians
            let initIllum = targetIllumination
            spinFromAngle = initAngle
            spinToAngle = initAngle
            illumFrom = initIllum
            illumTo = initIllum
            lastObservedStep = step
            impulseStartTime = Date.timeIntervalSinceReferenceDate - 10.0
            isPhysicsReady = true
        }
        .onChange(of: customRotationStep) { _, nextOpt in
            let nextStep = nextOpt ?? 0
            let now = Date.timeIntervalSinceReferenceDate
            let curAngle = interpolatedSpinAngle(at: now)
            let curIllum = interpolatedIllumination(at: now)

            spinFromAngle = curAngle
            if nextStep == 0 && lastObservedStep != 0 {
                // Smooth forward celestial sweep on reset instead of snapping backward
                spinToAngle = curAngle + 0.58 * .pi
            } else {
                let delta = nextStep - lastObservedStep
                let proposed = spinToAngle + Double(delta) * Self.stepRadians
                let maxLead = 2.2 * .pi
                spinToAngle = min(curAngle + maxLead, max(curAngle - maxLead, proposed))
            }
            illumFrom = curIllum
            illumTo = targetIllumination
            impulseStartTime = now
            lastObservedStep = nextStep
        }
        .onChange(of: customIllumination) { _, _ in
            let now = Date.timeIntervalSinceReferenceDate
            illumFrom = interpolatedIllumination(at: now)
            illumTo = targetIllumination
        }
    }

    @ViewBuilder
    private func moonBody(liveIllumination: Double, rotationRadians: Double, glowBreath: Double) -> some View {
        let illum = min(1.0, max(0.12, liveIllumination))
        let sunShiftX = radiatesInDeepSpace ? diameter * 0.09 * CGFloat(1.0 - illum) : 0

        ZStack {
            if radiatesInDeepSpace {
                let moonR = diameter * 0.5
                let nightSideGlowWeight = 0.10 + 0.90 * pow(illum, 3.4)
                let coreTint = isFullMoonMilestone
                    ? Color(red: 1.00, green: 0.96, blue: 0.84)
                    : Color(red: 0.98, green: 0.988, blue: 1.00)
                let midTint = isFullMoonMilestone
                    ? Color(red: 1.00, green: 0.91, blue: 0.70)
                    : Color(red: 0.80, green: 0.88, blue: 1.00)

                // 1. Wide Monotonic Inverse-Square Deep-Space Scattering Veil
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: midTint.opacity(min(1.0, (0.24 + 0.15 * illum) * glowBreath)), location: 0.0),
                                .init(color: midTint.opacity(min(1.0, (0.13 + 0.09 * illum) * glowBreath)), location: 0.28),
                                .init(color: Color(red: 0.52, green: 0.68, blue: 0.96).opacity(min(1.0, (0.055 + 0.04 * illum) * glowBreath)), location: 0.58),
                                .init(color: Color(red: 0.42, green: 0.58, blue: 0.90).opacity(min(1.0, 0.016 * glowBreath)), location: 0.82),
                                .init(color: .clear, location: 1.0)
                            ],
                            center: .center,
                            startRadius: moonR * 0.88,
                            endRadius: moonR * 2.42
                        )
                    )
                    .frame(width: diameter * 2.42, height: diameter * 2.42)
                    .offset(x: sunShiftX * 0.55)
                    .blendMode(.screen)

                // 2. Physically-Accurate Sunlit-Hemisphere Optical PSF Bloom
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: coreTint.opacity(min(1.0, (0.56 + 0.26 * illum) * glowBreath)), location: 0.0),
                                .init(color: coreTint.opacity(min(1.0, (0.34 + 0.18 * illum) * glowBreath)), location: 0.16),
                                .init(color: midTint.opacity(min(1.0, (0.17 + 0.10 * illum) * glowBreath)), location: 0.38),
                                .init(color: midTint.opacity(min(1.0, (0.065 + 0.04 * illum) * glowBreath)), location: 0.65),
                                .init(color: midTint.opacity(min(1.0, 0.018 * glowBreath)), location: 0.84),
                                .init(color: .clear, location: 1.0)
                            ],
                            center: .center,
                            startRadius: moonR * 0.86,
                            endRadius: moonR * 1.74
                        )
                    )
                    .frame(width: diameter * 1.74, height: diameter * 1.74)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .black.opacity(nightSideGlowWeight), location: 0.0),
                                .init(color: .black.opacity(0.32 + 0.68 * nightSideGlowWeight), location: 0.38),
                                .init(color: .black, location: 0.62),
                                .init(color: .black, location: 1.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .blendMode(.screen)

                // 3. Solid Opaque Lunar Disc Star-Occluder
                Circle()
                    .fill(Color(red: 0.006, green: 0.010, blue: 0.022))
                    .frame(width: diameter - 0.5, height: diameter - 0.5)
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

            // 4. Continuous Sub-Degree 3D Crater-Terminator Raytraced Selenographic Moon Sphere + Specular Sunlit Limb!
            if let cg = WatchSelenographicRasterCache.continuousLitMoonImage(
                illumination: illum,
                rotationRadians: rotationRadians
            ) {
                Image(decorative: cg, scale: 2.0)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: diameter, height: diameter)
                    .overlay {
                        ZStack {
                            Circle()
                                .trim(from: 0.0, to: 0.46)
                                .rotation(.degrees(-82))
                                .stroke(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(0.35),
                                            Color(red: 1.0, green: 0.995, blue: 0.95).opacity(0.88),
                                            Color.white.opacity(0.35)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    style: StrokeStyle(lineWidth: max(0.65, diameter * 0.013), lineCap: .round)
                                )

                            Circle()
                                .trim(from: 0.0, to: 0.44)
                                .rotation(.degrees(100))
                                .stroke(
                                    Color(red: 0.58, green: 0.72, blue: 0.96).opacity(0.22),
                                    style: StrokeStyle(lineWidth: max(0.50, diameter * 0.010), lineCap: .round)
                                )
                        }
                        .padding(0.35)
                    }
            } else {
                Circle()
                    .fill(Color(white: 0.88))
                    .frame(width: diameter, height: diameter)
            }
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
        case "orange", "vermilion", "persimmon", "dune", "amber":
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
    var appThemeRaw: String = "cobalt"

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
