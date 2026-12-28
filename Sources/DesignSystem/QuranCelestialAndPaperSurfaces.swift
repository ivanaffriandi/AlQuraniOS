import SwiftUI
import UIKit

// MARK: - 1. Pre-Baked High-Clarity Physical Cotton-Mineral & Basalt Grain Textures (0% Runtime CPU!)

enum QuranPhysicalPaperGrain {
    @inline(__always)
    fileprivate static func hash2D(_ ix: Int, _ iy: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Double(n & 0x7fffffff) / Double(0x7fffffff)
    }

    fileprivate static func periodicNoise(_ x: Double, _ y: Double, period: Int) -> Double {
        let ix = Int(floor(x))
        let iy = Int(floor(y))
        let fx = x - floor(x)
        let fy = y - floor(y)
        let ux = fx * fx * (3.0 - 2.0 * fx)
        let uy = fy * fy * (3.0 - 2.0 * fy)

        func wrap(_ v: Int) -> Int {
            let m = v % period
            return m < 0 ? m + period : m
        }

        let x0 = wrap(ix), x1 = wrap(ix + 1)
        let y0 = wrap(iy), y1 = wrap(iy + 1)
        let a = hash2D(x0, y0)
        let b = hash2D(x1, y0)
        let c = hash2D(x0, y1)
        let d = hash2D(x1, y1)
        return (a * (1 - ux) + b * ux) * (1 - uy) + (c * (1 - ux) + d * ux) * uy
    }

    /// Seamless 192×192 archival cotton-rag & limestone micro-relief tile (Light Mode).
    static let lightMineralTile: CGImage? = makeSeamlessGrainTile(isDark: false)
    /// Seamless 192×192 honed obsidian-basalt mineral micro-relief tile (Dark Mode).
    static let darkBasaltTile: CGImage? = makeSeamlessGrainTile(isDark: true)

    private static func makeSeamlessGrainTile(isDark: Bool) -> CGImage? {
        let dim = 192
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)

        for y in 0..<dim {
            for x in 0..<dim {
                let u = Double(x) / Double(dim)
                let v = Double(y) / Double(dim)

                // Multi-scale cotton fiber weave + natural mineral stone micro-pores
                let coarse = periodicNoise(u * 16.0, v * 16.0, period: 16)
                let medium = periodicNoise(u * 48.0, v * 48.0, period: 48)
                let fineFiberH = periodicNoise(u * 96.0, v * 24.0, period: 96)
                let fineFiberV = periodicNoise(u * 24.0, v * 96.0, period: 96)
                let microSpeck = hash2D(x &+ 17, y &+ 31)

                let relief = (coarse - 0.5) * 0.24
                    + (medium - 0.5) * 0.32
                    + ((fineFiberH + fineFiberV) * 0.5 - 0.5) * 0.28
                    + (microSpeck - 0.5) * 0.36

                let idx = (y * dim + x) * 4
                if isDark {
                    // Subtle luminous mineral glint + deep pore shadow on dark surfaces
                    if relief >= 0 {
                        let a = UInt8(min(44.0, max(0.0, relief * 68.0)))
                        pixels[idx]     = UInt8(min(255, Int(248 * Double(a) / 255.0)))
                        pixels[idx + 1] = UInt8(min(255, Int(250 * Double(a) / 255.0)))
                        pixels[idx + 2] = UInt8(min(255, Int(255 * Double(a) / 255.0)))
                        pixels[idx + 3] = a
                    } else {
                        let a = UInt8(min(54.0, max(0.0, -relief * 82.0)))
                        pixels[idx]     = 0
                        pixels[idx + 1] = 0
                        pixels[idx + 2] = 0
                        pixels[idx + 3] = a
                    }
                } else {
                    // Tactile warm stone-paper pores + fine bright mineral highlights on light surfaces
                    if relief < 0 {
                        let a = UInt8(min(38.0, max(0.0, -relief * 64.0)))
                        pixels[idx]     = UInt8(min(255, Int(44 * Double(a) / 255.0)))
                        pixels[idx + 1] = UInt8(min(255, Int(38 * Double(a) / 255.0)))
                        pixels[idx + 2] = UInt8(min(255, Int(30 * Double(a) / 255.0)))
                        pixels[idx + 3] = a
                    } else {
                        let a = UInt8(min(42.0, max(0.0, relief * 66.0)))
                        pixels[idx]     = a
                        pixels[idx + 1] = a
                        pixels[idx + 2] = a
                        pixels[idx + 3] = a
                    }
                }
            }
        }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: dim,
            height: dim,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: dim * 4,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }
}

/// Reusable Tactile Grain Overlay (`Image(decorative:scale:)` tiled cleanly at Retina density — 0 GPU blur cost!).
struct QuranTactileGrainOverlay: View {
    let isDark: Bool
    var intensity: Double = 1.0

    var body: some View {
        if let cg = isDark ? QuranPhysicalPaperGrain.darkBasaltTile : QuranPhysicalPaperGrain.lightMineralTile {
            Image(decorative: cg, scale: 2.5)
                .resizable(resizingMode: .tile)
                .opacity(intensity)
                .allowsHitTesting(false)
        }
    }
}

// MARK: - 2. Astronomical Pinpoint Twinkling Starfield ("Kelap-Kelip Bintang" — Zero Cartoon Icons!)

struct QuranTwinklingStarfieldView: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var perfPolicy = PerformancePolicyManager.shared
    var starCount: Int = 30
    var animated: Bool = true
    var brightnessScale: Double = 1.0

    var body: some View {
        let shouldAnimate = animated && scenePhase == .active && perfPolicy.allowsContinuousAmbientShaders
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !shouldAnimate)) { timeline in
            let t = shouldAnimate ? timeline.date.timeIntervalSinceReferenceDate : 12.4
            Canvas { ctx, size in
                guard size.width > 8, size.height > 8 else { return }
                for i in 0..<starCount {
                    let hx = QuranPhysicalPaperGrain.hash2D(i &* 23 &+ 7, 53)
                    let hy = QuranPhysicalPaperGrain.hash2D(i &* 31 &+ 13, 97)
                    let hMag = QuranPhysicalPaperGrain.hash2D(i &* 41 &+ 19, 131)
                    let hTemp = QuranPhysicalPaperGrain.hash2D(i &* 47 &+ 29, 173)
                    let hFreq = QuranPhysicalPaperGrain.hash2D(i &* 59 &+ 37, 211)

                    let x = hx * Double(size.width)
                    let y = hy * Double(size.height)

                    // Natural atmospheric scintillation: unmistakable pinpoint shimmer across differing stellar frequencies
                    let freq = 0.85 + hFreq * 1.75
                    let phase = Double(i) * 2.39996
                    let wave1 = 0.5 + 0.5 * sin(t * freq + phase)
                    let wave2 = 0.5 + 0.5 * cos(t * (freq * 1.73) - phase * 0.6)
                    let twinkle = 0.08 + 0.92 * pow(wave1 * 0.72 + wave2 * 0.28, 2.25)

                    let baseAlpha = (0.28 + pow(hMag, 1.25) * 0.76) * twinkle * brightnessScale
                    let r = (0.56 + pow(hMag, 1.65) * 1.28) * (0.82 + 0.26 * twinkle)

                    // Authentic Planckian stellar color temperatures (warm Arcturus gold, pure Vega white, cool Rigel blue)
                    let starColor: Color = hTemp < 0.28
                        ? Color(red: 1.00, green: 0.94, blue: 0.82)
                        : (hTemp > 0.70 ? Color(red: 0.82, green: 0.91, blue: 1.00) : .white)

                    // Soft optical Airy-disk glow on brightest magnitude-1 stars during twinkle peak
                    if hMag > 0.74 {
                        let haloR = r * (2.6 + twinkle * 1.8)
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: x - haloR, y: y - haloR, width: haloR * 2, height: haloR * 2)),
                            with: .radialGradient(
                                Gradient(colors: [
                                    starColor.opacity(min(0.55, baseAlpha * 0.42)),
                                    starColor.opacity(min(0.18, baseAlpha * 0.12)),
                                    .clear
                                ]),
                                center: CGPoint(x: x, y: y),
                                startRadius: 0,
                                endRadius: haloR
                            )
                        )

                        // Delicate 4-ray diffraction glint on the top 3 brightest stars when twinkling above 0.78
                        if hMag > 0.88 && twinkle > 0.72 {
                            let rayLen = r * (3.2 + twinkle * 1.6)
                            var glint = Path()
                            glint.move(to: CGPoint(x: x - rayLen, y: y))
                            glint.addLine(to: CGPoint(x: x + rayLen, y: y))
                            glint.move(to: CGPoint(x: x, y: y - rayLen))
                            glint.addLine(to: CGPoint(x: x, y: y + rayLen))
                            ctx.stroke(
                                glint,
                                with: .color(starColor.opacity(min(0.45, (twinkle - 0.65) * 1.1))),
                                style: StrokeStyle(lineWidth: 0.55, lineCap: .round)
                            )
                        }
                    }

                    ctx.fill(
                        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                        with: .color(starColor.opacity(min(1.0, baseAlpha)))
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - 3. Animated Photorealistic PSF Sun & 3D Rotating Selenographic Moon In-App Sky Backdrop

struct QuranInAppCelestialSkyBackdrop: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var perfPolicy = PerformancePolicyManager.shared

    let date: Date
    let snapshot: PrayerSnapshot
    let hijriDay: Int
    let isSquare: Bool

    private var isDaytimeSunVisible: Bool {
        date >= snapshot.sunriseTime && date < snapshot.maghribTime
    }

    private var isTwilightTransition: Bool {
        let preSunrise = date >= snapshot.fajrTime && date < snapshot.sunriseTime
        let postSunset = date >= snapshot.maghribTime && date < snapshot.ishaTime
        return preSunrise || postSunset
    }

    /// 0.0 at Sunrise -> 0.5 at Solar Noon -> 1.0 at Maghrib
    private var daytimeArcProgress: Double {
        let span = max(60.0, snapshot.maghribTime.timeIntervalSince(snapshot.sunriseTime))
        let elapsed = date.timeIntervalSince(snapshot.sunriseTime)
        return min(1.0, max(0.0, elapsed / span))
    }

    /// Optical solar warmth: golden-warm near Sunrise & Asr/Maghrib, pure white-gold near Zenith
    private var solarWarmth: Double {
        let p = daytimeArcProgress
        let horizonProximity = abs(p - 0.5) * 2.0 // 1.0 at horizon, 0.0 at noon
        return min(0.92, max(0.18, 0.18 + pow(horizonProximity, 1.45) * 0.72))
    }

    private var skyGradientColors: [Color] {
        if date >= snapshot.fajrTime && date < snapshot.sunriseTime {
            return [
                Color(red: 0.08, green: 0.13, blue: 0.28),
                Color(red: 0.20, green: 0.25, blue: 0.45),
                Color(red: 0.56, green: 0.39, blue: 0.44)
            ]
        } else if date >= snapshot.sunriseTime && date < snapshot.dhuhrTime.addingTimeInterval(-3600) {
            return [
                Color(red: 0.13, green: 0.40, blue: 0.76),
                Color(red: 0.27, green: 0.57, blue: 0.88),
                Color(red: 0.56, green: 0.76, blue: 0.94)
            ]
        } else if date >= snapshot.dhuhrTime.addingTimeInterval(-3600) && date < snapshot.asrTime {
            return [
                Color(red: 0.09, green: 0.36, blue: 0.74),
                Color(red: 0.21, green: 0.52, blue: 0.86),
                Color(red: 0.46, green: 0.72, blue: 0.94)
            ]
        } else if date >= snapshot.asrTime && date < snapshot.maghribTime.addingTimeInterval(-2100) {
            return [
                Color(red: 0.14, green: 0.34, blue: 0.66),
                Color(red: 0.35, green: 0.53, blue: 0.75),
                Color(red: 0.76, green: 0.63, blue: 0.50)
            ]
        } else if date >= snapshot.maghribTime.addingTimeInterval(-2100) && date < snapshot.ishaTime {
            return [
                Color(red: 0.08, green: 0.12, blue: 0.28),
                Color(red: 0.27, green: 0.23, blue: 0.43),
                Color(red: 0.72, green: 0.41, blue: 0.33)
            ]
        } else {
            return [
                Color(red: 0.032, green: 0.048, blue: 0.112),
                Color(red: 0.058, green: 0.090, blue: 0.186),
                Color(red: 0.092, green: 0.140, blue: 0.258)
            ]
        }
    }

    private var lunarIllumination: Double {
        let clampedDay = max(1, min(30, hijriDay))
        let phaseAngle = (Double(clampedDay) - 0.5) / 29.53 * 2.0 * .pi
        return min(1.0, max(0.14, 0.5 * (1.0 - cos(phaseAngle))))
    }

    private var isWaxingMoon: Bool {
        hijriDay <= 15
    }

    var body: some View {
        let shouldAnimate = scenePhase == .active && perfPolicy.allowsContinuousAmbientShaders

        GeometryReader { geo in
            let w = geo.size.width
            // Dedicated unobstructed upper-right sky pocket (text & buttons never enter this quadrant!)
            let baseOrbX = isSquare ? (w - 38.0) : (w - 58.0)
            let baseOrbY = isSquare ? 40.0 : 48.0

            ZStack {
                LinearGradient(
                    colors: skyGradientColors,
                    startPoint: .top,
                    endPoint: .bottom
                )

                if !isDaytimeSunVisible {
                    QuranTwinklingStarfieldView(
                        starCount: isSquare ? 22 : 34,
                        animated: true,
                        brightnessScale: isTwilightTransition ? 0.58 : 0.96
                    )
                }

                TimelineView(.animation(minimumInterval: isDaytimeSunVisible ? (1.0 / 20.0) : (1.0 / 12.0), paused: !shouldAnimate)) { timeline in
                    let t = shouldAnimate ? timeline.date.timeIntervalSinceReferenceDate : 8.0

                    if isDaytimeSunVisible {
                        // Serene, slow rising & setting solar elevation breathing (26-second calm natural period — never rushed!)
                        let slowCycle = sin(t * (2.0 * .pi / 26.0))
                        let slowAzimuth = cos(t * (2.0 * .pi / 34.0))
                        let arcBiasY = CGFloat(1.0 - sin(daytimeArcProgress * .pi)) * (isSquare ? 5.0 : 7.0)
                        let sunX = baseOrbX + CGFloat(slowAzimuth) * 2.4
                        let sunY = baseOrbY + arcBiasY + CGFloat(slowCycle) * (isSquare ? 3.8 : 4.8)
                        let sunDiameter: CGFloat = isSquare ? 44 : 54

                        ZStack {
                            // Subtle drifting high-altitude sunlit cirrus filaments
                            Canvas { ctx, sz in
                                for idx in 0..<3 {
                                    let fi = Double(idx)
                                    let span = sz.width * CGFloat(0.36 + fi * 0.08)
                                    let drift = CGFloat(fmod(t * (1.8 + fi * 0.55) + fi * 64.0, Double(sz.width + span))) - span * 0.65
                                    let cy = sz.height * CGFloat(0.18 + fi * 0.14)
                                    var wisp = Path()
                                    wisp.move(to: CGPoint(x: drift, y: cy))
                                    wisp.addCurve(
                                        to: CGPoint(x: drift + span, y: cy - 3.0),
                                        control1: CGPoint(x: drift + span * 0.35, y: cy - 6.0),
                                        control2: CGPoint(x: drift + span * 0.68, y: cy + 2.5)
                                    )
                                    ctx.stroke(
                                        wisp,
                                        with: .linearGradient(
                                            Gradient(colors: [.clear, Color.white.opacity(0.16 - fi * 0.035), .clear]),
                                            startPoint: CGPoint(x: drift, y: cy),
                                            endPoint: CGPoint(x: drift + span, y: cy)
                                        ),
                                        style: StrokeStyle(lineWidth: 1.4 - CGFloat(idx) * 0.25, lineCap: .round)
                                    )
                                }
                            }

                            QuranPhotorealisticSunDisc(
                                diameter: sunDiameter,
                                warmth: solarWarmth,
                                breathPhase: t
                            )
                            .position(x: sunX, y: sunY)
                        }
                    } else {
                        // Continuous 360° 3D spherical lunar rotation (full selenographic maria & 3D crater relief!)
                        let stepCount = SurahCelestialRasterCache.rotationStepCount
                        let rotStep = Int(floor(t * 1.35)) % stepCount
                        let floatY = CGFloat(sin(t * (2.0 * .pi / 22.0))) * 1.8
                        let moonDiameter: CGFloat = isSquare ? 50 : 62

                        QuranPhotorealisticMoonDisc(
                            illumination: lunarIllumination,
                            isWaxing: isWaxingMoon,
                            diameter: moonDiameter,
                            rotationStep: rotStep,
                            breathPhase: t
                        )
                        .position(x: baseOrbX, y: baseOrbY + floatY)
                    }
                }

                // Subtle bottom readability vignette so crisp white typography floats cleanly
                LinearGradient(
                    colors: [
                        .clear,
                        Color.black.opacity(isDaytimeSunVisible ? 0.18 : 0.24)
                    ],
                    startPoint: UnitPoint(x: 0.5, y: 0.38),
                    endPoint: .bottom
                )
            }
        }
        .allowsHitTesting(false)
    }
}

/// Real Optical PSF Solar Photosphere (`SurahCelestialRasterCache.solarPSFImage` + living Mie atmospheric bloom).
struct QuranPhotorealisticSunDisc: View {
    let diameter: CGFloat
    var warmth: Double = 0.35
    var breathPhase: Double = 0.0

    var body: some View {
        let breath = CGFloat(1.0 + 0.032 * sin(breathPhase * 0.72))
        let psfSize = (diameter / 0.42) * breath

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: Color(red: 1.00, green: 0.97, blue: 0.88).opacity(0.56), location: 0.0),
                            .init(color: Color(red: 1.00, green: 0.86, blue: 0.58).opacity(0.24), location: 0.38),
                            .init(color: Color(red: 1.00, green: 0.74, blue: 0.40).opacity(0.07), location: 0.72),
                            .init(color: .clear, location: 1.0)
                        ],
                        center: .center,
                        startRadius: diameter * 0.28,
                        endRadius: diameter * 1.45 * breath
                    )
                )
                .frame(width: diameter * 2.9, height: diameter * 2.9)

            if let cgSun = SurahCelestialRasterCache.solarPSFImage(warmth: warmth) {
                Image(decorative: cgSun, scale: 2.0)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: psfSize, height: psfSize)
            } else {
                Circle()
                    .fill(Color.white)
                    .frame(width: diameter, height: diameter)
            }
        }
    }
}

/// Real 3D Rotating Selenographic LRO Moon Sphere (`SurahCelestialRasterCache.rotatingMoonPhaseImage` + Earthshine!).
struct QuranPhotorealisticMoonDisc: View {
    let illumination: Double
    let isWaxing: Bool
    let diameter: CGFloat
    var rotationStep: Int = 0
    var breathPhase: Double = 0.0

    var body: some View {
        let visibleIllum = max(0.28, min(1.0, illumination))
        let breath = CGFloat(1.0 + 0.024 * sin(breathPhase * 0.55))

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: Color(red: 0.97, green: 0.98, blue: 1.00).opacity(0.28 * (0.45 + 0.55 * visibleIllum)), location: 0.0),
                            .init(color: Color(red: 0.74, green: 0.84, blue: 0.99).opacity(0.10 * (0.45 + 0.55 * visibleIllum)), location: 0.56),
                            .init(color: .clear, location: 1.0)
                        ],
                        center: .center,
                        startRadius: diameter * 0.34,
                        endRadius: diameter * 1.18 * breath
                    )
                )
                .frame(width: diameter * 2.36, height: diameter * 2.36)

            if let cgMoon = SurahCelestialRasterCache.rotatingMoonPhaseImage(
                illumination: visibleIllum,
                isWaxing: isWaxing,
                rotationStep: rotationStep
            ) {
                Image(decorative: cgMoon, scale: 2.0)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: diameter, height: diameter)
            }
        }
    }
}

// MARK: - 4. Clean Minimalist Tactile Fasting Surface (`card waktu puasa` — Crisp Real Grain, Zero AI Slop!)

struct QuranFastingTactileSurface: View {
    let now: Date
    let snapshot: PrayerSnapshot
    let tokens: QuranThemeTokens
    let isDark: Bool
    var cornerRadius: CGFloat = 22

    private var horizonTint: Color {
        if now < snapshot.fajrTime {
            // Calm pre-dawn indigo-slate undertone
            return isDark
                ? Color(red: 0.16, green: 0.24, blue: 0.44)
                : Color(red: 0.22, green: 0.34, blue: 0.58)
        } else if now >= snapshot.asrTime && now < snapshot.maghribTime.addingTimeInterval(1800) {
            // Warm golden-amber Iftar horizon refraction
            return isDark
                ? Color(red: 0.82, green: 0.54, blue: 0.24)
                : Color(red: 0.84, green: 0.52, blue: 0.20)
        } else if now >= snapshot.maghribTime.addingTimeInterval(1800) {
            // Quiet nocturnal silver-blue
            return tokens.accent
        } else {
            // Serene sun-washed mineral warmth
            return tokens.softGold
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        ZStack {
            // Base clean architectural card surface
            tokens.elevatedSurface

            // Subtle natural optical horizon wash (top-trailing sky refraction, zero fake drawings!)
            RadialGradient(
                stops: [
                    .init(color: horizonTint.opacity(isDark ? 0.18 : 0.12), location: 0.0),
                    .init(color: tokens.accent.opacity(isDark ? 0.06 : 0.04), location: 0.52),
                    .init(color: .clear, location: 1.0)
                ],
                center: UnitPoint(x: 0.88, y: 0.12),
                startRadius: 8,
                endRadius: 240
            )

            // Clearly visible, tactile archival cotton-rag & limestone / honed basalt micro-grain!
            QuranTactileGrainOverlay(
                isDark: isDark,
                intensity: isDark ? 0.92 : 0.88
            )
            .blendMode(isDark ? .overlay : .multiply)

            // Whisper-thin top optical specular sheen
            LinearGradient(
                colors: [
                    Color.white.opacity(isDark ? 0.055 : 0.48),
                    .clear
                ],
                startPoint: .top,
                endPoint: UnitPoint(x: 0.5, y: 0.34)
            )
        }
        .clipShape(shape)
        .overlay(
            shape.strokeBorder(
                isDark ? Color.white.opacity(0.11) : Color.black.opacity(0.08),
                lineWidth: 0.75
            )
        )
    }
}

// MARK: - 5. Live Magnetometer In-App Qibla Widget (`Read` Page — Smooth 60/120fps Compass Dial, Isolated Re-renders!)

struct QuranLiveInAppQiblaWidgetView: View {
    let isSquare: Bool
    let tokens: QuranThemeTokens
    let lang: AppLanguage
    let presetID: String
    let timeZone: TimeZone

    @ObservedObject private var qibla = QuranQiblaService.shared
    @ObservedObject private var perfPolicy = PerformancePolicyManager.shared
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var resolvedBearingAndCity: (bearing: Double, cardinal: String, city: String, distanceKm: Int) {
        let baseSnap = QuranPrayerCalculator.snapshot(presetID: presetID, deviceTimeZone: timeZone)
        if let coord = qibla.liveCoordinate {
            let liveBearing = QuranPrayerCalculator.qiblaBearing(latitude: coord.latitude, longitude: coord.longitude)
            let liveDist = QuranPrayerCalculator.distanceToKaabaKm(latitude: coord.latitude, longitude: coord.longitude)
            let city = qibla.detectedCityName ?? baseSnap.preset.cityName
            return (liveBearing, Self.cardinalDirection(for: liveBearing), city, liveDist)
        }
        return (baseSnap.qiblaBearingDegrees, baseSnap.qiblaCardinalLabel, baseSnap.preset.cityName, baseSnap.distanceToMakkahKm)
    }

    private static func cardinalDirection(for deg: Double) -> String {
        let dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let norm = ((deg.truncatingRemainder(dividingBy: 360)) + 360).truncatingRemainder(dividingBy: 360)
        let idx = Int(((norm + 22.5) / 45.0).rounded(.down)) % 8
        return dirs[idx]
    }

    var body: some View {
        let info = resolvedBearingAndCity
        let dialRotation = qibla.hasLiveHeading ? qibla.continuousDialRotation : 0
        let kaabaNeedleAngle = dialRotation + info.bearing
        let isAligned = qibla.hasLiveHeading && qibla.isAlignedToQibla
        let shouldAnimate = scenePhase == .active && perfPolicy.allowsContinuousAmbientShaders

        Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 0) {
                    // Full-width top header + full city name so long names ("Kuala Lumpur", "Bandar Seri Begawan") NEVER truncate!
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(L.qiblaTitle(lang))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(isAligned ? tokens.accent : tokens.secondaryInk)

                            Spacer(minLength: 4)

                            if qibla.hasLiveHeading {
                                let delta = Int(abs(qibla.angularOffsetToQibla).rounded())
                                Text(
                                    isAligned
                                        ? L.m(lang, en: "Aligned", id: "Tepat", ms: "Tepat")
                                        : "\(delta)°"
                                )
                                .font(.system(size: 10, weight: .semibold).monospacedDigit())
                                .foregroundStyle(isAligned ? tokens.accent : tokens.secondaryInk)
                                .padding(.horizontal, 6)
                                .frame(height: 17)
                                .background(
                                    (isAligned ? tokens.accent.opacity(0.14) : tokens.insetSurface.opacity(0.85)),
                                    in: Capsule()
                                )
                            }
                        }

                        Text(info.city)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(tokens.primaryInk)
                            .lineLimit(2)
                            .minimumScaleFactor(0.78)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 4)

                    HStack(alignment: .bottom, spacing: 6) {
                        VStack(alignment: .leading, spacing: 1.5) {
                            Text("\(Int(info.bearing.rounded()))°")
                                .font(.system(size: 21, weight: .bold).monospacedDigit())
                                .tracking(-0.5)
                                .foregroundStyle(tokens.primaryInk)

                            Text(info.cardinal)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(isAligned ? tokens.softGold : tokens.accent)
                        }

                        Spacer(minLength: 4)

                        TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: !shouldAnimate)) { timeline in
                            let t = shouldAnimate ? timeline.date.timeIntervalSinceReferenceDate : 0
                            livePrecisionCompassDial(
                                dialRotation: dialRotation,
                                kaabaAngle: kaabaNeedleAngle,
                                isAligned: isAligned,
                                ambientPhase: t,
                                size: 60
                            )
                        }
                    }
                }
            } else {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(L.qiblaTitle(lang))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(tokens.secondaryInk)

                            if qibla.hasLiveHeading {
                                let delta = Int(abs(qibla.angularOffsetToQibla).rounded())
                                Text(
                                    isAligned
                                        ? L.m(lang, en: "Aligned to Kaaba", id: "Tepat Arah Ka'bah", ms: "Tepat Arah Kaabah")
                                        : L.m(lang, en: "Turn \(delta)°", id: "Putar \(delta)°", ms: "Pusing \(delta)°")
                                )
                                .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(isAligned ? tokens.accent : tokens.secondaryInk)
                                .padding(.horizontal, 7.5)
                                .frame(height: 20)
                                .background(
                                    (isAligned ? tokens.accent.opacity(0.14) : tokens.insetSurface),
                                    in: Capsule()
                                )
                            }
                        }

                        Spacer(minLength: 2)

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(Int(info.bearing.rounded()))°")
                                .font(.system(size: 25, weight: .bold).monospacedDigit())
                                .tracking(-0.6)
                                .foregroundStyle(tokens.primaryInk)

                            Text(info.cardinal)
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(isAligned ? tokens.softGold : tokens.accent)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text(info.city)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(tokens.primaryInk.opacity(0.90))
                                .lineLimit(2)
                                .minimumScaleFactor(0.80)
                                .fixedSize(horizontal: false, vertical: true)

                            Text("\(info.distanceKm.formatted()) km · Makkah")
                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                .foregroundStyle(tokens.secondaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: !shouldAnimate)) { timeline in
                        let t = shouldAnimate ? timeline.date.timeIntervalSinceReferenceDate : 0
                        livePrecisionCompassDial(
                            dialRotation: dialRotation,
                            kaabaAngle: kaabaNeedleAngle,
                            isAligned: isAligned,
                            ambientPhase: t,
                            size: 82
                        )
                    }
                }
            }
        }
        .onAppear {
            qibla.beginPassiveMagnetometer(qiblaBearing: info.bearing)
        }
        .onDisappear {
            qibla.endPassiveMagnetometer()
        }
        .onChange(of: presetID) { _, nextPreset in
            let nextSnap = QuranPrayerCalculator.snapshot(presetID: nextPreset, deviceTimeZone: timeZone)
            qibla.updateTargetQibla(nextSnap.qiblaBearingDegrees)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                qibla.updateTargetQibla(info.bearing)
            }
        }
    }

    private func livePrecisionCompassDial(
        dialRotation: Double,
        kaabaAngle: Double,
        isAligned: Bool,
        ambientPhase: Double,
        size: CGFloat
    ) -> some View {
        let isDark = isDarkResolved
        let activeColor = isAligned ? tokens.softGold : tokens.accent
        let pulse = 0.5 + 0.5 * sin(ambientPhase * 1.65)
        // Gentle micro-idle float when resting flat without live heading updates so the instrument always feels alive
        let subtleMicroDrift = qibla.hasLiveHeading ? 0.0 : sin(ambientPhase * 0.85) * 1.4
        let effectiveDialRot = dialRotation + subtleMicroDrift
        let effectiveKaabaAngle = kaabaAngle + subtleMicroDrift

        return ZStack {
            // Soft ambient alignment / bearing halo around the instrument bezel
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            activeColor.opacity((isAligned ? 0.28 : 0.13) + 0.06 * pulse),
                            .clear
                        ],
                        center: .center,
                        startRadius: size * 0.36,
                        endRadius: size * 0.64
                    )
                )
                .frame(width: size * 1.24, height: size * 1.24)

            // Fixed top 12-o'clock lubber index tick
            Capsule()
                .fill(isAligned ? activeColor : tokens.primaryInk.opacity(0.65))
                .frame(width: 2.2, height: 6.0)
                .offset(y: -(size * 0.5 + 3.8))

            // Recessed optical instrument dial plate with glass rim & subtle inner depth
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            tokens.elevatedSurface.opacity(isDark ? 0.95 : 0.98),
                            tokens.insetSurface.opacity(isDark ? 0.92 : 0.90)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    isAligned ? activeColor.opacity(0.85) : (isDark ? Color.white.opacity(0.22) : Color.white.opacity(0.90)),
                                    isAligned ? activeColor.opacity(0.45) : tokens.strongHairline
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: isAligned ? 1.45 : 0.95
                        )
                )
                .shadow(color: Color.black.opacity(isDark ? 0.32 : 0.07), radius: 5, x: 0, y: 2)

            // Rotating 72-tick precision compass rose (every 5°)
            ZStack {
                Canvas { ctx, sz in
                    let c = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
                    let outerR = min(c.x, c.y) - 3.6
                    let innerRingR = outerR - (size > 68 ? 11.5 : 8.8)

                    ctx.stroke(
                        Path(ellipseIn: CGRect(x: c.x - innerRingR, y: c.y - innerRingR, width: innerRingR * 2, height: innerRingR * 2)),
                        with: .color(tokens.hairline.opacity(0.65)),
                        lineWidth: 0.55
                    )

                    for step in 0..<72 {
                        let deg = Double(step) * 5.0 - 90.0
                        let rad = deg * .pi / 180.0
                        let isCardinal = (step % 18 == 0)
                        let isMajor = (step % 6 == 0)
                        let len: CGFloat = isCardinal ? 6.4 : (isMajor ? 4.4 : 2.3)
                        let p1 = CGPoint(x: c.x + CGFloat(cos(rad)) * (outerR - len), y: c.y + CGFloat(sin(rad)) * (outerR - len))
                        let p2 = CGPoint(x: c.x + CGFloat(cos(rad)) * outerR, y: c.y + CGFloat(sin(rad)) * outerR)
                        var tick = Path()
                        tick.move(to: p1)
                        tick.addLine(to: p2)
                        let col: Color = step == 0
                            ? Color(red: 0.88, green: 0.28, blue: 0.26)
                            : tokens.secondaryInk.opacity(isCardinal ? 0.72 : (isMajor ? 0.42 : 0.20))
                        ctx.stroke(tick, with: .color(col), style: StrokeStyle(lineWidth: isCardinal ? 1.35 : (isMajor ? 0.85 : 0.55), lineCap: .round))
                    }
                }

                Text("N")
                    .font(.system(size: max(7.5, size * 0.115), weight: .bold))
                    .foregroundStyle(Color(red: 0.88, green: 0.28, blue: 0.26))
                    .offset(y: -(size * 0.5 - (size > 68 ? 14.5 : 12.8)))
            }
            .rotationEffect(.degrees(effectiveDialRot))
            .animation(.interpolatingSpring(stiffness: 175, damping: 23), value: dialRotation)

            // Custom Precision Tapered Qibla Needle + Breathing Kaaba Perimeter Beacon (Zero generic clip-art!)
            Canvas { ctx, sz in
                let c = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
                let r = min(c.x, c.y)
                let beaconY = c.y - (r - 3.6)

                // Breathing Kaaba perimeter beacon glow
                let glowR: CGFloat = 5.5 + CGFloat(pulse) * 2.2
                ctx.fill(
                    Path(ellipseIn: CGRect(x: c.x - glowR, y: beaconY - glowR, width: glowR * 2, height: glowR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [activeColor.opacity(0.45), .clear]),
                        center: CGPoint(x: c.x, y: beaconY),
                        startRadius: 0,
                        endRadius: glowR
                    )
                )
                ctx.fill(
                    Path(ellipseIn: CGRect(x: c.x - 2.9, y: beaconY - 2.9, width: 5.8, height: 5.8)),
                    with: .color(activeColor)
                )

                // Forward tapered Qibla pointer blade (2-facet horological watch-hand style)
                let tipY = c.y - r * 0.58
                let halfW = max(2.8, r * 0.105)
                var leftBlade = Path()
                leftBlade.move(to: CGPoint(x: c.x, y: tipY))
                leftBlade.addLine(to: CGPoint(x: c.x - halfW, y: c.y))
                leftBlade.addLine(to: c)
                leftBlade.closeSubpath()

                var rightBlade = Path()
                rightBlade.move(to: CGPoint(x: c.x, y: tipY))
                rightBlade.addLine(to: CGPoint(x: c.x + halfW, y: c.y))
                rightBlade.addLine(to: c)
                rightBlade.closeSubpath()

                ctx.fill(leftBlade, with: .color(activeColor))
                ctx.fill(rightBlade, with: .color(activeColor.opacity(0.76)))

                // Counter-weighted tail blade
                let tailY = c.y + r * 0.34
                let tailHalfW = halfW * 0.68
                var tail = Path()
                tail.move(to: c)
                tail.addLine(to: CGPoint(x: c.x - tailHalfW, y: c.y + 3))
                tail.addLine(to: CGPoint(x: c.x, y: tailY))
                tail.addLine(to: CGPoint(x: c.x + tailHalfW, y: c.y + 3))
                tail.closeSubpath()
                ctx.fill(tail, with: .color(tokens.secondaryInk.opacity(0.32)))
            }
            .rotationEffect(.degrees(effectiveKaabaAngle))
            .animation(.interpolatingSpring(stiffness: 175, damping: 23), value: kaabaAngle)

            // Precision center pivot cap
            Circle()
                .fill(tokens.elevatedSurface)
                .frame(width: 7.0, height: 7.0)
                .overlay(Circle().strokeBorder(activeColor, lineWidth: 1.6))
        }
        .frame(width: size, height: size)
    }
}

// MARK: - 6. Bespoke Optical Qibla Widget Backdrop (Living Azimuth Shimmer + Tactile Mineral Grain)

struct QuranInAppQiblaAtmosphericBackdrop: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var perfPolicy = PerformancePolicyManager.shared

    let tokens: QuranThemeTokens
    let isDark: Bool
    let isSquare: Bool

    private static func mix(_ a: Color, _ b: Color, t: CGFloat, isDark: Bool) -> Color {
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        let ua = UIColor(a).resolvedColor(with: traits)
        let ub = UIColor(b).resolvedColor(with: traits)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 1
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 1
        ua.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        ub.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let k = min(1.0, max(0.0, t))
        return Color(
            red: Double(r1 + (r2 - r1) * k),
            green: Double(g1 + (g2 - g1) * k),
            blue: Double(b1 + (b2 - b1) * k)
        )
    }

    var body: some View {
        let shouldAnimate = scenePhase == .active && perfPolicy.allowsContinuousAmbientShaders
        let topLead = Self.mix(tokens.elevatedSurface, tokens.accent, t: isDark ? 0.14 : 0.085, isDark: isDark)
        let midTone = Self.mix(tokens.elevatedSurface, tokens.insetSurface, t: isDark ? 0.34 : 0.26, isDark: isDark)
        let botTrail = Self.mix(tokens.elevatedSurface, tokens.softGold, t: isDark ? 0.16 : 0.11, isDark: isDark)

        ZStack {
            LinearGradient(
                colors: [topLead, midTone, botTrail],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            TimelineView(.animation(minimumInterval: 1.0 / 16.0, paused: !shouldAnimate)) { timeline in
                let phase = shouldAnimate ? timeline.date.timeIntervalSinceReferenceDate : 4.2
                let breath = 0.5 + 0.5 * sin(phase * 0.65)
                let dialAnchorX = isSquare ? 0.74 : 0.80
                let dialAnchorY = isSquare ? 0.70 : 0.52

                ZStack {
                    RadialGradient(
                        stops: [
                            .init(color: tokens.softGold.opacity((isDark ? 0.22 : 0.17) + 0.05 * breath), location: 0.0),
                            .init(color: tokens.accent.opacity(isDark ? 0.12 : 0.08), location: 0.48),
                            .init(color: .clear, location: 1.0)
                        ],
                        center: UnitPoint(x: dialAnchorX, y: dialAnchorY),
                        startRadius: 6,
                        endRadius: isSquare ? 132 : 176
                    )

                    // Subtle horological azimuth rings centered cleanly behind the compass instrument
                    Canvas { ctx, sz in
                        let cx = sz.width * CGFloat(dialAnchorX)
                        let cy = sz.height * CGFloat(dialAnchorY)
                        let baseR = min(sz.width, sz.height)
                        for idx in 0..<3 {
                            let r = baseR * CGFloat(0.36 + Double(idx) * 0.22) + CGFloat(breath) * 1.4
                            let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                            let alpha = (isDark ? 0.13 : 0.11) * (1.0 - Double(idx) * 0.26)
                            ctx.stroke(
                                Path(ellipseIn: rect),
                                with: .color(tokens.accent.opacity(alpha)),
                                style: StrokeStyle(lineWidth: 0.7)
                            )
                        }
                    }
                }
            }

            QuranTactileGrainOverlay(
                isDark: isDark,
                intensity: isDark ? 0.86 : 0.82
            )
            .blendMode(isDark ? .overlay : .multiply)
        }
        .allowsHitTesting(false)
    }
}

// MARK: - 7. Theme-Bespoke Perceptual Silk & Optical Light Backdrop for Me Tab Mood Summary Card

struct QuranMoodSummaryOpticalBackdrop: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var perfPolicy = PerformancePolicyManager.shared

    var edition: QuranAppTheme = .ivory
    let tokens: QuranThemeTokens
    let isDark: Bool
    let valence: Double?

    private static func mixRGB(_ base: UIColor, with tint: UIColor, amount: CGFloat) -> Color {
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 1
        var tr: CGFloat = 0, tg: CGFloat = 0, tb: CGFloat = 0, ta: CGFloat = 1
        if !base.getRed(&br, green: &bg, blue: &bb, alpha: &ba) {
            var w: CGFloat = 0; base.getWhite(&w, alpha: &ba); br = w; bg = w; bb = w
        }
        if !tint.getRed(&tr, green: &tg, blue: &tb, alpha: &ta) {
            var w: CGFloat = 0; tint.getWhite(&w, alpha: &ta); tr = w; tg = w; tb = w
        }
        let k = min(1.0, max(0.0, amount))
        return Color(
            red: Double(br + (tr - br) * k),
            green: Double(bg + (tg - bg) * k),
            blue: Double(bb + (tb - bb) * k)
        )
    }

    /// Bespoke secondary chromatic aura tailored to each of the 15 `QuranAppTheme` editions so the card truly belongs to every theme!
    private var themeSecondaryAura: UIColor {
        switch (edition, isDark) {
        case (.ivory, false):   return UIColor(red: 0.93, green: 0.86, blue: 0.73, alpha: 1)
        case (.ivory, true):    return UIColor(red: 0.30, green: 0.38, blue: 0.54, alpha: 1)
        case (.madinah, false): return UIColor(red: 0.16, green: 0.62, blue: 0.46, alpha: 1)
        case (.madinah, true):  return UIColor(red: 0.16, green: 0.56, blue: 0.42, alpha: 1)
        case (.linen, false):   return UIColor(red: 0.85, green: 0.55, blue: 0.36, alpha: 1)
        case (.linen, true):    return UIColor(red: 0.64, green: 0.38, blue: 0.24, alpha: 1)
        case (.ink, false):     return UIColor(red: 0.42, green: 0.45, blue: 0.52, alpha: 1)
        case (.ink, true):      return UIColor(red: 0.34, green: 0.37, blue: 0.44, alpha: 1)
        case (.fuchsia, false): return UIColor(red: 0.96, green: 0.22, blue: 0.68, alpha: 1)
        case (.fuchsia, true):  return UIColor(red: 0.82, green: 0.14, blue: 0.56, alpha: 1)
        case (.crimson, false): return UIColor(red: 0.90, green: 0.24, blue: 0.38, alpha: 1)
        case (.crimson, true):  return UIColor(red: 0.74, green: 0.14, blue: 0.28, alpha: 1)
        case (.cobalt, false):  return UIColor(red: 0.20, green: 0.46, blue: 0.96, alpha: 1)
        case (.cobalt, true):   return UIColor(red: 0.16, green: 0.38, blue: 0.86, alpha: 1)
        case (.violet, false):  return UIColor(red: 0.54, green: 0.30, blue: 0.94, alpha: 1)
        case (.violet, true):   return UIColor(red: 0.46, green: 0.22, blue: 0.82, alpha: 1)
        case (.mist, false):    return UIColor(red: 0.30, green: 0.62, blue: 0.88, alpha: 1)
        case (.mist, true):     return UIColor(red: 0.22, green: 0.48, blue: 0.74, alpha: 1)
        case (.sage, false):    return UIColor(red: 0.38, green: 0.68, blue: 0.50, alpha: 1)
        case (.sage, true):     return UIColor(red: 0.26, green: 0.54, blue: 0.38, alpha: 1)
        case (.dusk, false):    return UIColor(red: 0.56, green: 0.44, blue: 0.84, alpha: 1)
        case (.dusk, true):     return UIColor(red: 0.44, green: 0.32, blue: 0.72, alpha: 1)
        case (.dune, false):    return UIColor(red: 0.88, green: 0.64, blue: 0.34, alpha: 1)
        case (.dune, true):     return UIColor(red: 0.68, green: 0.44, blue: 0.22, alpha: 1)
        case (.jumuah, false):  return UIColor(red: 0.18, green: 0.62, blue: 0.44, alpha: 1)
        case (.jumuah, true):   return UIColor(red: 0.14, green: 0.50, blue: 0.36, alpha: 1)
        case (.ramadan, false): return UIColor(red: 0.86, green: 0.68, blue: 0.32, alpha: 1)
        case (.ramadan, true):  return UIColor(red: 0.22, green: 0.36, blue: 0.72, alpha: 1)
        case (.eid, false):     return UIColor(red: 0.86, green: 0.46, blue: 0.54, alpha: 1)
        case (.eid, true):      return UIColor(red: 0.64, green: 0.26, blue: 0.38, alpha: 1)
        }
    }

    private var meshNodes: [Color] {
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        let baseUI = UIColor(tokens.elevatedSurface).resolvedColor(with: traits)
        let canvasUI = UIColor(tokens.canvas).resolvedColor(with: traits)
        let accentUI = UIColor(tokens.accent).resolvedColor(with: traits)
        let goldUI = UIColor(tokens.softGold).resolvedColor(with: traits)
        let auraUI = themeSecondaryAura
        let whiteUI = UIColor.white

        // Optional gentle mood-valence inflection (subtle ±22% blend into the trailing glow so theme harmony always leads!)
        let moodInflectedUI: UIColor = {
            guard let v = valence, abs(v) >= 0.08 else { return auraUI }
            let sample = ContinuousMoodSpectrum.sample(valence: v, isDark: isDark)
            let sampleUI = UIColor(sample.accent).resolvedColor(with: traits)
            return UIColor(Self.mixRGB(auraUI, with: sampleUI, amount: 0.26)).resolvedColor(with: traits)
        }()

        if isDark {
            let liftedBase = UIColor(Self.mixRGB(baseUI, with: whiteUI, amount: 0.045)).resolvedColor(with: traits)
            return [
                Self.mixRGB(liftedBase, with: auraUI, amount: 0.16),
                Self.mixRGB(liftedBase, with: accentUI, amount: 0.12),
                Self.mixRGB(liftedBase, with: moodInflectedUI, amount: 0.26),

                Self.mixRGB(liftedBase, with: canvasUI, amount: 0.12),
                Self.mixRGB(liftedBase, with: goldUI, amount: 0.10),
                Self.mixRGB(liftedBase, with: auraUI, amount: 0.20),

                Self.mixRGB(liftedBase, with: goldUI, amount: 0.14),
                Self.mixRGB(liftedBase, with: accentUI, amount: 0.09),
                Self.mixRGB(liftedBase, with: canvasUI, amount: 0.18)
            ]
        } else {
            return [
                Self.mixRGB(baseUI, with: whiteUI, amount: 0.62),
                Self.mixRGB(baseUI, with: auraUI, amount: 0.12),
                Self.mixRGB(baseUI, with: moodInflectedUI, amount: 0.22),

                Self.mixRGB(baseUI, with: canvasUI, amount: 0.24),
                Self.mixRGB(baseUI, with: whiteUI, amount: 0.46),
                Self.mixRGB(baseUI, with: accentUI, amount: 0.14),

                Self.mixRGB(baseUI, with: goldUI, amount: 0.15),
                Self.mixRGB(baseUI, with: auraUI, amount: 0.09),
                Self.mixRGB(baseUI, with: canvasUI, amount: 0.30)
            ]
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        let shouldAnimate = scenePhase == .active && perfPolicy.allowsContinuousAmbientShaders
        let nodes = meshNodes

        ZStack {
            TimelineView(.animation(minimumInterval: 1.0 / 12.0, paused: !shouldAnimate)) { timeline in
                let t = shouldAnimate ? timeline.date.timeIntervalSinceReferenceDate : 3.4
                let cx = Float(0.54 + 0.05 * sin(t * 0.42))
                let cy = Float(0.46 + 0.04 * cos(t * 0.36))

                MeshGradient(
                    width: 3,
                    height: 3,
                    points: [
                        SIMD2<Float>(0.00, 0.00), SIMD2<Float>(0.50, 0.00), SIMD2<Float>(1.00, 0.00),
                        SIMD2<Float>(0.00, 0.50), SIMD2<Float>(cx, cy),     SIMD2<Float>(1.00, 0.48),
                        SIMD2<Float>(0.00, 1.00), SIMD2<Float>(0.52, 1.00), SIMD2<Float>(1.00, 1.00)
                    ],
                    colors: nodes,
                    smoothsColors: true,
                    colorSpace: .perceptual
                )
            }

            // Tactile archival silk / mineral grain so the card feels physical rather than synthetic digital gradient
            QuranTactileGrainOverlay(
                isDark: isDark,
                intensity: isDark ? 0.80 : 0.74
            )
            .blendMode(isDark ? .overlay : .multiply)

            // Studio optical top-edge specular sheen
            LinearGradient(
                stops: [
                    .init(color: Color.white.opacity(isDark ? 0.065 : 0.52), location: 0.0),
                    .init(color: Color.white.opacity(0.0), location: 0.40)
                ],
                startPoint: .topLeading,
                endPoint: .bottom
            )
        }
        .clipShape(shape)
        .overlay(
            shape.strokeBorder(
                LinearGradient(
                    stops: [
                        .init(color: isDark ? Color.white.opacity(0.18) : Color.white.opacity(0.88), location: 0.0),
                        .init(color: tokens.hairline.opacity(isDark ? 0.88 : 0.82), location: 0.52),
                        .init(color: tokens.accent.opacity(isDark ? 0.24 : 0.18), location: 1.0)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.85
            )
        )
        .shadow(
            color: Color.black.opacity(isDark ? 0.30 : 0.055),
            radius: 14,
            x: 0,
            y: 6
        )
        .allowsHitTesting(false)
    }
}
