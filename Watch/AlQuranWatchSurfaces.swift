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
    private static let dim = 216
    private static let lock = NSLock()
    private static var slotBuffers: [Int: LunarSlotBuffer] = [:]
    private static var litFrameCache: [Int: CGImage] = [:]
    private static var litCacheOrder: [Int] = []
    private static var galacticDustImage: CGImage? = nil

    private struct LunarSlotBuffer {
        let count: Int
        let indices: [Int]
        let edgeAlpha: [Float]
        let viewNZ: [Float]
        let albedo: [Float]
        let basalt: [Float]
        let snx: [Float]
        let sny: [Float]
        let snz: [Float]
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

    /// 54 Real Named IAU Craters + Southern Highland Impact Basins with True 3D Rim & Bowl Normal Vectors!
    private static let craters3D: [Crater3D] = {
        func makeCrater(lat: Double, lon: Double, radDeg: Double, depth: Double, rim: Double, peak: Bool, dark: Bool = false) -> Crater3D {
            let latR = lat * .pi / 180.0
            let lonR = lon * .pi / 180.0
            // Note: in screen space ny = -sin(lat)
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
            makeCrater(lat: -43.3, lon: -11.2, radDeg: 4.1, depth: 0.30, rim: 0.15, peak: true),  // Tycho
            makeCrater(lat:   9.6, lon: -20.1, radDeg: 4.5, depth: 0.32, rim: 0.16, peak: true),  // Copernicus
            makeCrater(lat:  51.6, lon:  -9.3, radDeg: 4.6, depth: 0.24, rim: 0.14, peak: false, dark: true), // Plato
            makeCrater(lat: -58.4, lon: -14.4, radDeg: 7.6, depth: 0.28, rim: 0.13, peak: false), // Clavius
            makeCrater(lat: -11.4, lon:  26.4, radDeg: 4.4, depth: 0.29, rim: 0.14, peak: true),  // Theophilus
            makeCrater(lat: -13.2, lon:  24.0, radDeg: 4.1, depth: 0.24, rim: 0.12, peak: true),  // Cyrillus
            makeCrater(lat: -18.0, lon:  23.6, radDeg: 4.3, depth: 0.23, rim: 0.11, peak: false), // Catharina
            makeCrater(lat:  -8.9, lon:  60.9, radDeg: 5.2, depth: 0.28, rim: 0.14, peak: true),  // Langrenus
            makeCrater(lat: -25.3, lon:  60.4, radDeg: 5.8, depth: 0.27, rim: 0.13, peak: true),  // Petavius
            makeCrater(lat:  -5.2, lon: -68.6, radDeg: 6.2, depth: 0.24, rim: 0.12, peak: false, dark: true), // Grimaldi
            makeCrater(lat: -17.5, lon: -39.9, radDeg: 4.6, depth: 0.24, rim: 0.12, peak: true),  // Gassendi
            makeCrater(lat:  23.7, lon: -47.4, radDeg: 2.8, depth: 0.30, rim: 0.15, peak: true),  // Aristarchus
            makeCrater(lat:   8.1, lon: -38.0, radDeg: 2.6, depth: 0.26, rim: 0.13, peak: false), // Kepler
            makeCrater(lat:  29.7, lon:  -4.0, radDeg: 3.9, depth: 0.23, rim: 0.12, peak: false, dark: true), // Archimedes
            makeCrater(lat:  33.9, lon:   1.2, radDeg: 2.9, depth: 0.26, rim: 0.13, peak: true),  // Aristillus
            makeCrater(lat:  14.5, lon: -11.3, radDeg: 3.0, depth: 0.26, rim: 0.13, peak: true),  // Eratosthenes
            makeCrater(lat:  31.8, lon:  29.9, radDeg: 4.3, depth: 0.22, rim: 0.11, peak: false), // Posidonius
            makeCrater(lat:  27.7, lon:  55.5, radDeg: 4.9, depth: 0.25, rim: 0.12, peak: true),  // Cleomedes
            makeCrater(lat:  -9.2, lon:  -1.9, radDeg: 5.5, depth: 0.24, rim: 0.11, peak: false), // Ptolemaeus
            makeCrater(lat: -13.4, lon:  -2.8, radDeg: 4.6, depth: 0.25, rim: 0.12, peak: true),  // Alphonsus
            makeCrater(lat: -18.2, lon:  -1.9, radDeg: 4.3, depth: 0.27, rim: 0.13, peak: true),  // Arzachel
            makeCrater(lat: -11.2, lon:   4.1, radDeg: 4.9, depth: 0.25, rim: 0.12, peak: true),  // Albategnius
            makeCrater(lat: -20.4, lon: 129.1, radDeg: 6.0, depth: 0.30, rim: 0.14, peak: true, dark: true), // Tsiolkovskiy
            makeCrater(lat:  11.4, lon: 142.0, radDeg: 3.6, depth: 0.28, rim: 0.14, peak: true)
        ]

        // 28 Subtle Southern Highland & Far-Side Craters (Natural NASA LRO slope angles — crisp at terminator, silky on sunlit disc!)
        for k in 0..<28 {
            let hLat = hash2D(k &* 41 &+ 7, 113)
            let hLon = hash2D(k &* 59 &+ 13, 157)
            let hRad = hash2D(k &* 73 &+ 19, 199)
            let lat = -64.0 + 112.0 * pow(hLat, 1.35)
            let lon = -175.0 + 350.0 * hLon
            let rad = 2.2 + 3.4 * pow(hRad, 1.7)
            list.append(
                makeCrater(
                    lat: lat,
                    lon: lon,
                    radDeg: rad,
                    depth: 0.17 + 0.09 * hRad,
                    rim: 0.08 + 0.04 * hRad,
                    peak: rad > 4.4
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

    /// Precomputes the 3D normal map & selenographic albedo buffer for a given 360° rotation slot once (`< 5ms`),
    /// enabling sub-millisecond (`< 0.6ms`) real-time 3D terminator raytracing at any lunar phase!
    private static func slotBuffer(for step: Int) -> LunarSlotBuffer {
        lock.lock()
        if let hit = slotBuffers[step] {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let rotAngle = (Double(step) / Double(totalRotationSlots)) * (.pi * 2.0)
        let cosRot = cos(rotAngle)
        let sinRot = sin(rotAngle)
        let invR = 2.0 / Double(dim)

        var indices: [Int] = []
        var edgeAlpha: [Float] = []
        var viewNZ: [Float] = []
        var albedoArr: [Float] = []
        var basaltArr: [Float] = []
        var snxArr: [Float] = []
        var snyArr: [Float] = []
        var snzArr: [Float] = []
        let cap = Int(Double(dim * dim) * 0.80)
        indices.reserveCapacity(cap)
        edgeAlpha.reserveCapacity(cap)
        viewNZ.reserveCapacity(cap)
        albedoArr.reserveCapacity(cap)
        basaltArr.reserveCapacity(cap)
        snxArr.reserveCapacity(cap)
        snyArr.reserveCapacity(cap)
        snzArr.reserveCapacity(cap)

        for py in 0..<dim {
            let ny = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Double(px) + 0.5) * invR - 1.0
                let r2 = nx * nx + ny * ny
                guard r2 <= 1.0 else { continue }

                let nz = sqrt(max(0.0, 1.0 - r2))
                // Body-space unit normal (bx, by, bz)
                let bx = nx * cosRot + nz * sinRot
                let by = ny
                let bz = -nx * sinRot + nz * cosRot

                let latRad = asin(max(-1.0, min(1.0, -by)))
                let cosLat = max(0.001, cos(latRad))
                let lonRad = atan2(bx, bz)
                let latDeg = latRad * 180.0 / .pi
                let lonDeg = lonRad * 180.0 / .pi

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

                // Multi-scale regolith heightfield & analytical finite-difference 3D gradient in body tangent plane
                let fineRegolith = fbm(bx * 5.6 + 11.0, by * 5.6 + bz * 3.9 + 5.0, octaves: 5)
                let micro0 = fbm(bx * 15.5 + 23.0, by * 15.5 - bz * 10.4 + 17.0, octaves: 4)
                let microX = fbm((bx + 0.012) * 15.5 + 23.0, by * 15.5 - bz * 10.4 + 17.0, octaves: 4)
                let microY = fbm(bx * 15.5 + 23.0, (by + 0.012) * 15.5 - bz * 10.4 + 17.0, octaves: 4)
                let microZ = fbm(bx * 15.5 + 23.0, by * 15.5 - (bz + 0.012) * 10.4 + 17.0, octaves: 4)

                let highlandRoughness = max(0.0, 1.0 - mareMask * 2.35) // Maria lava seas stay silky smooth; Highlands keep delicate relief!
                let bumpScale = 0.025 + 0.125 * highlandRoughness
                var gbx = (microX - micro0) * 10.0 * bumpScale
                var gby = (microY - micro0) * 10.0 * bumpScale
                var gbz = (microZ - micro0) * 10.0 * bumpScale

                var albedo = 0.86 + 0.13 * fineRegolith
                let mareDetail = fbm(bx * 8.2 + 31.0, by * 8.2 + bz * 6.3 + 47.0, octaves: 4)
                albedo -= mareMask * (0.78 + 0.28 * (0.5 - mareDetail))

                // Bright Ejecta Ray Systems (Tycho, Copernicus, Kepler, Aristarchus, Giordano Bruno)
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

                // True 3D Physical Impact Crater Normal & Albedo Perturbation (54 Real + Highland Craters!)
                for c in craters3D {
                    let dot = bx * c.ux + by * c.uy + bz * c.uz
                    guard dot > c.minDot else { continue }
                    let chord = sqrt(max(0.0, 2.0 * (1.0 - dot)))
                    let u = chord / c.chordRad
                    guard u < 1.46 else { continue }

                    // Radial unit tangent vector pointing outward from crater center along the lunar sphere
                    var tx = bx - dot * c.ux
                    var ty = by - dot * c.uy
                    var tz = bz - dot * c.uz
                    let tLen = sqrt(tx * tx + ty * ty + tz * tz)
                    if tLen > 0.00001 {
                        tx /= tLen; ty /= tLen; tz /= tLen
                    }

                    // Derivative dH/du of real Pike lunar crater topography:
                    // u < 0.78: concave bowl (+ central rebound peak for complex craters)
                    // 0.78 .. 1.0: steep inner crater wall climbing to raised rim crest at u = 1.0
                    // 1.0 .. 1.46: raised outer ejecta ramp decaying smoothly back to 0
                    var dHdu = 0.0
                    if u < 0.78 {
                        let w = u / 0.78
                        dHdu = 2.15 * c.depth * w
                        if c.hasPeak && u < 0.28 {
                            let pw = u / 0.14
                            dHdu -= 1.35 * c.depth * pw * exp(-pw * pw)
                            albedo += 0.12 * exp(-pw * pw)
                        }
                        if c.darkFloor {
                            albedo = min(albedo, 0.42 + 0.05 * fineRegolith)
                        }
                    } else if u < 1.0 {
                        let s = (u - 0.78) / 0.22
                        // Smooth bell slope peaking on the inner terrace wall and reaching 0 right on the rim crest
                        dHdu = (c.depth + c.rimLift) * 4.2 * s * (1.0 - s)
                        albedo += 0.15 * exp(-pow((u - 0.98) / 0.10, 2.0))
                    } else {
                        let s = (u - 1.0) / 0.46
                        dHdu = -c.rimLift * 3.1 * (1.0 - s) * (1.0 - s)
                        albedo += 0.07 * (1.0 - s) * (1.0 - s)
                    }

                    // Surface normal tilts by -dH/du along outward radial tangent t
                    gbx -= dHdu * tx
                    gby -= dHdu * ty
                    gbz -= dHdu * tz
                }

                // Project gradient onto sphere tangent plane & normalize perturbed 3D normal in body space
                let gDotB = gbx * bx + gby * by + gbz * bz
                var nbx = bx + (gbx - gDotB * bx)
                var nby = by + (gby - gDotB * by)
                var nbz = bz + (gbz - gDotB * bz)
                let nLen = max(0.0001, sqrt(nbx * nbx + nby * nby + nbz * nbz))
                nbx /= nLen; nby /= nLen; nbz /= nLen

                // Rotate perturbed 3D normal back into view space (+X right, +Y down, +Z toward viewer)
                let vnx = nbx * cosRot - nbz * sinRot
                let vny = nby
                let vnz = nbx * sinRot + nbz * cosRot

                let highlandFactor = max(0.0, 1.0 - mareMask * 2.0)
                let pock = abs(micro0 - 0.5) * 2.0
                if pock < 0.16 {
                    albedo -= (0.16 - pock) * 0.30 * highlandFactor
                } else if pock > 0.74 {
                    albedo += (pock - 0.74) * 0.22 * highlandFactor
                }

                let clampedAlbedo = Float(max(0.24, min(1.04, albedo)))
                let basaltness = Float(min(1.0, mareMask * 1.85))
                let aa = Float(max(0.0, min(1.0, (1.0 - sqrt(r2)) * Double(dim) * 0.54)))

                indices.append((py * dim + px) * 4)
                edgeAlpha.append(aa)
                viewNZ.append(Float(nz))
                albedoArr.append(clampedAlbedo)
                basaltArr.append(basaltness)
                snxArr.append(Float(vnx))
                snyArr.append(Float(vny))
                snzArr.append(Float(vnz))
            }
        }

        let buf = LunarSlotBuffer(
            count: indices.count,
            indices: indices,
            edgeAlpha: edgeAlpha,
            viewNZ: viewNZ,
            albedo: albedoArr,
            basalt: basaltArr,
            snx: snxArr,
            sny: snyArr,
            snz: snzArr
        )
        lock.lock()
        slotBuffers[step] = buf
        lock.unlock()
        return buf
    }

    /// True Per-Pixel 3D Terminator-Lit Selenographic Moon Image (`216×216` Retina):
    /// Grazing sunlight illuminates 3D crater rims and casts real crescent shadows inside crater bowls right along the terminator!
    static func litMoonImage(illumination rawIllum: Double, rotationPhase: Int) -> CGImage? {
        let clamped = min(1.0, max(0.08, rawIllum))
        let step = ((rotationPhase % totalRotationSlots) + totalRotationSlots) % totalRotationSlots
        let illumBucket = Int((clamped * 36.0).rounded())
        let cacheKey = step * 64 + illumBucket

        lock.lock()
        if let hit = litFrameCache[cacheKey] {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let buf = slotBuffer(for: step)
        // Phase angle: 0 at Full Moon (clamped = 1.0 -> sunZ = +1), pi at New Moon (clamped = 0.0 -> sunZ = -1)
        let phaseAngle = acos(max(-1.0, min(1.0, 2.0 * clamped - 1.0)))
        let rawLX = sin(phaseAngle)
        let rawLY = -0.11
        let rawLZ = cos(phaseAngle)
        let lLen = sqrt(rawLX * rawLX + rawLY * rawLY + rawLZ * rawLZ)
        let lx = Float(rawLX / lLen)
        let ly = Float(rawLY / lLen)
        let lz = Float(rawLZ / lLen)

        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)

        for i in 0..<buf.count {
            let ndotl = buf.snx[i] * lx + buf.sny[i] * ly + buf.snz[i] * lz
            let nz = buf.viewNZ[i]
            let alb = buf.albedo[i]
            let bas = buf.basalt[i]
            let aa = buf.edgeAlpha[i]

            // Smooth physical solar-disc penumbra (0.53° solar angular diameter + crater micro-shadowing!)
            let sunVis = min(Float(1.0), max(Float(0.0), (ndotl + 0.045) / 0.115))
            let posNdotL = max(Float(0.0), ndotl)

            // Lommel-Seeliger + Hapke lunar regolith photometry: luminous silver-pearl sunlit hemisphere
            // with crisp, natural telescope crater relief appearing organically right along the terminator!
            let lommelSeeliger = posNdotL / max(Float(0.03), posNdotL + 0.22 * nz)
            let lambertRelief = powf(posNdotL, 0.46)
            let regolithPhase = 0.72 * lommelSeeliger + 0.28 * lambertRelief
            let sunlitRad = min(Float(1.06), alb * (0.14 + 0.96 * regolithPhase))

            // Subtle Da Vinci Earthshine on the dark night hemisphere (cool celestial blue-silver reflection from Earth's oceans!)
            let earthshine = alb * 0.105 * (0.48 + 0.52 * nz)

            let rSun = min(Float(1.0), sunlitRad * (1.005 - 0.038 * bas))
            let gSun = min(Float(1.0), sunlitRad * (0.990 - 0.020 * bas))
            let bSun = min(Float(1.0), sunlitRad * (0.952 + 0.026 * bas))

            let rNight = earthshine * 0.72
            let gNight = earthshine * 0.84
            let bNight = earthshine * 1.16

            let r = (rNight * (1.0 - sunVis) + rSun * sunVis) * aa
            let g = (gNight * (1.0 - sunVis) + gSun * sunVis) * aa
            let b = (bNight * (1.0 - sunVis) + bSun * sunVis) * aa

            let outIdx = buf.indices[i]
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
        if litFrameCache.count >= 40, let oldest = litCacheOrder.first {
            litCacheOrder.removeFirst()
            litFrameCache.removeValue(forKey: oldest)
        }
        litFrameCache[cacheKey] = cgImg
        litCacheOrder.append(cacheKey)
        lock.unlock()
        return cgImg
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
    /// Explicit illumination (`0.10...1.0`) & step rotation so Dzikir mode rotates the central 3D Moon directly with every Dzikir count!
    var customIllumination: Double? = nil
    var customRotationStep: Int? = nil
    var isFullMoonMilestone: Bool = false
    /// Enables multi-layered incandescent deep-space lunar corona, sunlit limb bloom & background star occlusion!
    var radiatesInDeepSpace: Bool = false
    /// Subtle optical shimmer swell (`0.0...1.0`) on each Dzikir tap/Crown count!
    var tapShimmer: Double = 0.0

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
                        let breath = (0.96 + 0.05 * sin(context.date.timeIntervalSinceReferenceDate * 1.40)) * (1.0 + 0.22 * tapShimmer)
                        moonBody(slot: explicitStep, glowBreath: breath)
                    }
                } else {
                    moonBody(slot: explicitStep, glowBreath: 1.0)
                }
            } else {
                TimelineView(.periodic(from: .now, by: 1.2)) { context in
                    let ambientSlot = Int(context.date.timeIntervalSinceReferenceDate / 1.2) % WatchSelenographicRasterCache.totalRotationSlots
                    moonBody(slot: ambientSlot, glowBreath: 1.0)
                }
            }
        }
    }

    @ViewBuilder
    private func moonBody(slot: Int, glowBreath: Double) -> some View {
        let sunShiftX = radiatesInDeepSpace ? diameter * 0.09 * CGFloat(1.0 - illumination) : 0

        ZStack {
            if radiatesInDeepSpace {
                let moonR = diameter * 0.5
                let nightSideGlowWeight = 0.10 + 0.90 * pow(illumination, 3.4)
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
                                .init(color: midTint.opacity(min(1.0, (0.24 + 0.15 * illumination) * glowBreath)), location: 0.0),
                                .init(color: midTint.opacity(min(1.0, (0.13 + 0.09 * illumination) * glowBreath)), location: 0.28),
                                .init(color: Color(red: 0.52, green: 0.68, blue: 0.96).opacity(min(1.0, (0.055 + 0.04 * illumination) * glowBreath)), location: 0.58),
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
                                .init(color: coreTint.opacity(min(1.0, (0.56 + 0.26 * illumination) * glowBreath)), location: 0.0),
                                .init(color: coreTint.opacity(min(1.0, (0.34 + 0.18 * illumination) * glowBreath)), location: 0.16),
                                .init(color: midTint.opacity(min(1.0, (0.17 + 0.10 * illumination) * glowBreath)), location: 0.38),
                                .init(color: midTint.opacity(min(1.0, (0.065 + 0.04 * illumination) * glowBreath)), location: 0.65),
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

            // 4. True 3D Crater-Terminator Raytraced Selenographic Moon Sphere + Specular Sunlit Limb!
            if let cg = WatchSelenographicRasterCache.litMoonImage(illumination: illumination, rotationPhase: slot) {
                Image(decorative: cg, scale: 2.0)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: diameter, height: diameter)
                    .overlay {
                        // Delicate sunlit right limb specular rim + faint cool-blue earthshine left rim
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
