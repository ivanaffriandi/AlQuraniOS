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

enum WatchSelenographicRasterCache {
    private static let lock = NSLock()
    private static var cache: [Int: CGImage] = [:]

    @inline(__always)
    private static func hash2D(_ ix: Int, _ iy: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263
        n = (n ^ (n >> 13)) &* 1274126177
        let u = UInt32(bitPattern: Int32(truncatingIfNeeded: n ^ (n >> 16)))
        return Double(u & 0xFFFF) / 65535.0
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
        return a + (b - a) * ux + (c - a) * uy + (a - b - c + d) * ux * uy
    }

    private static func fbm(_ x: Double, _ y: Double) -> Double {
        var sum = 0.0
        var amp = 0.52
        var freq = 1.0
        for _ in 0..<4 {
            sum += amp * valueNoise(x * freq, y * freq)
            freq *= 2.08
            amp *= 0.48
        }
        return sum
    }

    static func moonImage(illumination rawIllum: Double, isWaxing: Bool, rotationPhase: Int = 0) -> CGImage? {
        let clamped = min(1.0, max(0.08, rawIllum))
        let rotSlot = ((rotationPhase % 16) + 16) % 16
        let bucket = (Int((clamped * 24.0).rounded()) * 2 + (isWaxing ? 1 : 0)) * 16 + rotSlot

        lock.lock()
        if let existing = cache[bucket] {
            lock.unlock()
            return existing
        }
        lock.unlock()

        let dim = 112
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
        let lonShift = (Double(rotSlot) / 16.0) * 0.42

        let mariaCenters: [(x: Double, y: Double, rad: Double, depth: Double)] = [
            (-0.22, -0.18, 0.34, 0.34),
            (0.16, -0.06, 0.24, 0.32),
            (0.32, 0.04, 0.16, 0.28),
            (-0.14, 0.22, 0.22, 0.25),
            (0.20, 0.20, 0.17, 0.22)
        ]

        for py in 0..<dim {
            let ny = (Double(py) + 0.5 - r) / (r - 1.0)
            for px in 0..<dim {
                let nx = (Double(px) + 0.5 - r) / (r - 1.0)
                let d2 = nx * nx + ny * ny
                guard d2 <= 1.0 else { continue }

                let nz = sqrt(max(0.0, 1.0 - d2))
                let edgeAA = min(1.0, (1.0 - sqrt(d2)) * 26.0)

                let u = (atan2(nx, nz) + lonShift) * 2.2 + 3.4
                let v = asin(max(-1.0, min(1.0, ny))) * 2.2 + 3.4
                let highland = fbm(u * 1.8, v * 1.8)
                let microCrater = fbm(u * 6.4 + 9.1, v * 6.4 + 4.7)

                let rotX = nx * cos(lonShift * 0.5) - nz * sin(lonShift * 0.5) * 0.25
                var mariaMask = 0.0
                for m in mariaCenters {
                    let md2 = (rotX - m.x) * (rotX - m.x) + (ny - m.y) * (ny - m.y)
                    let falloff = max(0.0, 1.0 - md2 / (m.rad * m.rad))
                    mariaMask += falloff * falloff * m.depth
                }
                mariaMask = min(0.46, mariaMask * (0.72 + 0.52 * highland))

                let bumpX = (microCrater - 0.5) * 0.16
                let bumpY = (highland - 0.5) * 0.14
                var snx = nx + bumpX
                var sny = ny + bumpY
                var snz = nz
                let sLen = max(0.001, sqrt(snx * snx + sny * sny + snz * snz))
                snx /= sLen; sny /= sLen; snz /= sLen

                let ndotl = snx * lx + sny * ly + snz * lz
                let terminator = min(1.0, max(0.0, (ndotl + 0.06) / 0.17))
                let lambert = pow(max(0.0, ndotl), 0.72)

                let baseAlbedo = max(0.30, 0.89 - mariaMask + (highland - 0.5) * 0.18 + (microCrater - 0.5) * 0.11)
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
        if cache.count > 96 { cache.removeAll(keepingCapacity: true) }
        cache[bucket] = cgImg
        lock.unlock()
        return cgImg
    }
}

struct WatchSelenographicMoonView: View {
    var hijriDay: Int = 14
    var diameter: CGFloat = 24
    var isLightSurface: Bool = false
    /// Optional explicit illumination (`0.08...1.0`) & step rotation so Dzikir mode ties lunar waxing & crater rotation directly to live Dzikir count!
    var customIllumination: Double? = nil
    var customRotationStep: Int? = nil
    var isFullMoonMilestone: Bool = false

    private var illumination: Double {
        if let customIllumination {
            return min(1.0, max(0.08, customIllumination))
        }
        let phase = Double(max(1, min(30, hijriDay)) - 1) / 29.53
        return max(0.10, 0.5 * (1.0 - cos(2.0 * .pi * phase)))
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.6)) { context in
            let ambientSlot = Int(context.date.timeIntervalSinceReferenceDate / 1.6) % 16
            let slot = customRotationStep.map { (($0 % 16) + 16) % 16 } ?? ambientSlot
            let waxing = customIllumination != nil ? true : (hijriDay <= 15)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                isFullMoonMilestone
                                    ? Color(red: 1.0, green: 0.90, blue: 0.58).opacity(isLightSurface ? 0.34 : 0.46)
                                    : (isLightSurface
                                        ? Color.black.opacity(0.09)
                                        : Color(red: 1.0, green: 0.96, blue: 0.85).opacity(0.24)),
                                .clear
                            ],
                            center: .center,
                            startRadius: diameter * 0.22,
                            endRadius: diameter * (isFullMoonMilestone ? 0.95 : 0.78)
                        )
                    )
                    .frame(width: diameter * 1.45, height: diameter * 1.45)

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
                        .shadow(color: Color.black.opacity(isLightSurface ? 0.16 : 0.28), radius: 2.2, x: 0, y: 1)
                } else {
                    Circle()
                        .fill(Color(white: 0.85))
                        .frame(width: diameter, height: diameter)
                }
            }
            .frame(width: diameter, height: diameter)
        }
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
                shape.fill(
                    prominent
                        ? Color.black.opacity(0.065)
                        : Color.black.opacity(0.036)
                )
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

// MARK: - Dzikir Water-Wave Ripple Field & Lunar Tidal Orb (Matching iPhone Tasbih Water Waves!)

struct WatchWaterWaveImpulse: Identifiable, Equatable {
    let id = UUID()
    let startTime: TimeInterval
}

struct WatchDzikirWaterRippleField: View {
    let impulses: [WatchWaterWaveImpulse]
    let tint: Color
    let isLightCanvas: Bool

    static let lifetime: Double = 1.75

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 45.0, paused: impulses.isEmpty)) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            let active = impulses

            Canvas { ctx, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.48)
                let startR: CGFloat = min(size.width, size.height) * 0.28
                let maxTravel: CGFloat = max(size.width, size.height) * 0.56

                for imp in active {
                    let age = now - imp.startTime
                    guard age >= 0 && age < Self.lifetime else { continue }
                    let u = age / Self.lifetime
                    let birth = min(1.0, u / 0.14)
                    let birthSmooth = birth * birth * (3.0 - 2.0 * birth)
                    let fade = pow(max(0.0, 1.0 - u), 1.65)
                    let strength = birthSmooth * fade
                    guard strength > 0.004 else { continue }

                    // 1. Primary liquid water swell
                    let r1 = startR + maxTravel * CGFloat(pow(u, 0.72))
                    let hw1 = CGFloat(15.0 + 16.0 * u)
                    drawWaterSwell(ctx: &ctx, center: center, radius: r1, halfWidth: hw1, strength: strength)

                    // 2. Trailing harmonic wake
                    if u > 0.14 {
                        let u2 = (u - 0.14) / 0.86
                        let r2 = startR + maxTravel * 0.70 * CGFloat(pow(u2, 0.76))
                        let hw2 = CGFloat(11.0 + 12.0 * u2)
                        let s2 = birthSmooth * pow(max(0.0, 1.0 - u2), 1.75) * 0.68
                        drawWaterSwell(ctx: &ctx, center: center, radius: r2, halfWidth: hw2, strength: s2)
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func drawWaterSwell(
        ctx: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        halfWidth: CGFloat,
        strength: Double
    ) {
        let innerR = max(2.0, radius - halfWidth)
        let outerR = radius + halfWidth * 1.15
        guard outerR > innerR + 2.0 else { return }
        let rect = CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)
        let troughAlpha = (isLightCanvas ? 0.10 : 0.18) * strength
        let crestAlpha = (isLightCanvas ? 0.24 : 0.30) * strength
        let glintAlpha = (isLightCanvas ? 0.34 : 0.22) * strength

        ctx.fill(
            Path(ellipseIn: rect),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: .clear, location: 0.0),
                    .init(color: Color.black.opacity(troughAlpha), location: 0.26),
                    .init(color: tint.opacity(crestAlpha), location: 0.56),
                    .init(color: Color.white.opacity(glintAlpha), location: 0.64),
                    .init(color: tint.opacity(crestAlpha * 0.45), location: 0.82),
                    .init(color: .clear, location: 1.0)
                ]),
                center: center,
                startRadius: innerR,
                endRadius: outerR
            )
        )
    }
}

/// Dual-sine continuous liquid water fill inside the Dzikir counter orb — level rises with Dzikir progress (`0...1`)
/// as the 3D Moon above it waxes from thin crescent (`hilal`) to Full Moon (`purnama`)!
struct WatchLiquidTideOrbFill: View {
    let progress: Double // 0.0 ... 1.0
    let waveEnergy: Double // boosted briefly on each tap
    let waterTint: Color
    let isLightCanvas: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 36.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let clamped = min(1.0, max(0.06, progress))

            Canvas { ctx, size in
                let w = size.width
                let h = size.height
                let baseY = h * (1.0 - CGFloat(clamped) * 0.88 - 0.05)
                let amp1: CGFloat = CGFloat(2.4 + 2.8 * waveEnergy)
                let amp2: CGFloat = CGFloat(1.7 + 2.0 * waveEnergy)

                // Back harmonic water wave
                var backPath = Path()
                backPath.move(to: CGPoint(x: 0, y: h))
                let steps = 28
                for i in 0...steps {
                    let u = CGFloat(i) / CGFloat(steps)
                    let x = u * w
                    let y = baseY
                        + sin(u * .pi * 2.4 - CGFloat(t * 2.1)) * amp2
                        + cos(u * .pi * 4.0 + CGFloat(t * 1.4)) * (amp2 * 0.4)
                    backPath.addLine(to: CGPoint(x: x, y: y))
                }
                backPath.addLine(to: CGPoint(x: w, y: h))
                backPath.closeSubpath()
                ctx.fill(backPath, with: .color(waterTint.opacity(isLightCanvas ? 0.16 : 0.24)))

                // Front translucent water crest + specular rim
                var frontPath = Path()
                var crestLine = Path()
                frontPath.move(to: CGPoint(x: 0, y: h))
                for i in 0...steps {
                    let u = CGFloat(i) / CGFloat(steps)
                    let x = u * w
                    let y = baseY + 1.5
                        + sin(u * .pi * 2.2 + CGFloat(t * 2.8)) * amp1
                        + sin(u * .pi * 4.6 - CGFloat(t * 1.9)) * (amp1 * 0.35)
                    frontPath.addLine(to: CGPoint(x: x, y: y))
                    if i == 0 {
                        crestLine.move(to: CGPoint(x: x, y: y))
                    } else {
                        crestLine.addLine(to: CGPoint(x: x, y: y))
                    }
                }
                frontPath.addLine(to: CGPoint(x: w, y: h))
                frontPath.closeSubpath()

                ctx.fill(
                    frontPath,
                    with: .linearGradient(
                        Gradient(colors: [
                            waterTint.opacity(isLightCanvas ? 0.30 : 0.42),
                            waterTint.opacity(isLightCanvas ? 0.14 : 0.20)
                        ]),
                        startPoint: CGPoint(x: w * 0.5, y: baseY - 4),
                        endPoint: CGPoint(x: w * 0.5, y: h)
                    )
                )
                ctx.stroke(
                    crestLine,
                    with: .color(Color.white.opacity(isLightCanvas ? 0.55 : 0.42)),
                    lineWidth: 1.0
                )
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Zero-Truncation Horizontal Marquee Text & Horizontal Dhikr WheelPicker for Apple Watch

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

/// Sleek horizontal drum wheelpicker on Apple Watch to switch Dhikr phrases by swiping left/right,
/// automatically marquee-scrolling any selected phrase that exceeds the center pill width!
struct WatchHorizontalDhikrWheelPicker: View {
    let phrases: [WatchDhikrPhrase]
    let selectedIndex: Int
    let palette: WatchThemePalette
    let hapticsEnabled: Bool
    let onSelect: (Int) -> Void

    @State private var dragTranslation: CGFloat = 0
    @State private var dragBaseIndex: Int = 0
    @State private var isDragging: Bool = false

    private let pointsPerSlot: CGFloat = 46.0

    var body: some View {
        let count = max(1, phrases.count)
        let clampedSelected = max(0, min(count - 1, selectedIndex))
        let livePos: CGFloat = isDragging
            ? min(CGFloat(count - 1) + 0.35, max(-0.35, CGFloat(dragBaseIndex) - dragTranslation / pointsPerSlot))
            : CGFloat(clampedSelected)

        GeometryReader { geo in
            let w = max(90, geo.size.width)
            let lensW = min(w - 22, max(102, w * 0.72))

            ZStack {
                Capsule(style: .continuous)
                    .fill(palette.isLightCanvas ? Color.black.opacity(0.04) : Color.white.opacity(0.08))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 0.7)
                    )

                // Center selection pill
                Capsule(style: .continuous)
                    .fill(palette.isLightCanvas ? Color.white.opacity(0.92) : Color.white.opacity(0.16))
                    .frame(width: lensW, height: 24)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 0.75)
                    )

                if !isDragging, clampedSelected < phrases.count {
                    // Active settled phrase -> auto-marquee horizontally if too long to fit!
                    ZStack {
                        // Subtle left/right neighbor peek cues
                        if clampedSelected > 0 {
                            HStack {
                                Image(systemName: "chevron.compact.left")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(palette.secondaryInk.opacity(0.55))
                                    .padding(.leading, 5)
                                Spacer()
                            }
                        }
                        if clampedSelected < count - 1 {
                            HStack {
                                Spacer()
                                Image(systemName: "chevron.compact.right")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(palette.secondaryInk.opacity(0.55))
                                    .padding(.trailing, 5)
                            }
                        }

                        WatchOverflowMarqueeText(
                            text: phrases[clampedSelected].latin,
                            font: .system(size: 11, weight: .semibold),
                            color: palette.primaryInk,
                            speed: 20.0,
                            gap: 24.0,
                            height: 22
                        )
                        .frame(width: lensW - 14)
                    }
                } else {
                    // Live horizontal cylindrical wheel drum while swiping!
                    ForEach(phrases) { item in
                        let delta = CGFloat(item.index) - livePos
                        if abs(delta) < 1.8 {
                            let theta = delta * 0.76
                            let depth = max(0, cos(theta))
                            let xOff = sin(theta) * (w * 0.44)
                            Text(item.latin)
                                .font(.system(size: 10.8, weight: abs(delta) < 0.45 ? .semibold : .medium))
                                .foregroundStyle(abs(delta) < 0.45 ? palette.primaryInk : palette.secondaryInk)
                                .lineLimit(1)
                                .frame(width: lensW - 16)
                                .scaleEffect(0.78 + 0.22 * depth)
                                .opacity(Double(0.25 + 0.75 * depth))
                                .offset(x: xOff)
                        }
                    }
                }
            }
            .contentShape(Capsule(style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 5)
                    .onChanged { val in
                        if !isDragging {
                            isDragging = true
                            dragBaseIndex = clampedSelected
                        }
                        dragTranslation = val.translation.width
                        let candidate = max(0, min(count - 1, Int((CGFloat(dragBaseIndex) - dragTranslation / pointsPerSlot).rounded())))
                        if candidate != selectedIndex {
                            onSelect(candidate)
                        }
                    }
                    .onEnded { val in
                        let projected = val.predictedEndTranslation.width
                        let finalIdx = max(0, min(count - 1, Int((CGFloat(dragBaseIndex) - projected / pointsPerSlot).rounded())))
                        withAnimation(.spring(duration: 0.24, bounce: 0.05)) {
                            isDragging = false
                            dragTranslation = 0
                        }
                        if finalIdx != selectedIndex {
                            onSelect(finalIdx)
                        }
                    }
            )
            .simultaneousGesture(
                SpatialTapGesture()
                    .onEnded { tap in
                        let relX = tap.location.x - w * 0.5
                        if relX < -(lensW * 0.36) && clampedSelected > 0 {
                            onSelect(clampedSelected - 1)
                        } else if relX > (lensW * 0.36) && clampedSelected < count - 1 {
                            onSelect(clampedSelected + 1)
                        }
                    }
            )
        }
        .frame(height: 29)
    }
}
