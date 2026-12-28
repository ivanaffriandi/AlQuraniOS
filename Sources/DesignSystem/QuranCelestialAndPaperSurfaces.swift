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
    @ObservedObject private var scrollSignal = QuranScrollActivitySignal.shared
    var starCount: Int = 30
    var animated: Bool = true
    var isPaused: Bool = false
    var brightnessScale: Double = 1.0

    static func drawStars(
        in ctx: inout GraphicsContext,
        size: CGSize,
        starCount: Int,
        time t: Double,
        brightnessScale: Double
    ) {
        guard size.width > 8, size.height > 8 else { return }
        for i in 0..<starCount {
            let hx = QuranPhysicalPaperGrain.hash2D(i &* 23 &+ 7, 53)
            let hy = QuranPhysicalPaperGrain.hash2D(i &* 31 &+ 13, 97)
            let hMag = QuranPhysicalPaperGrain.hash2D(i &* 41 &+ 19, 131)
            let hTemp = QuranPhysicalPaperGrain.hash2D(i &* 47 &+ 29, 173)
            let hFreq = QuranPhysicalPaperGrain.hash2D(i &* 59 &+ 37, 211)

            let x = hx * Double(size.width)
            let y = hy * Double(size.height)

            let freq = 0.85 + hFreq * 1.75
            let phase = Double(i) * 2.39996
            let wave1 = 0.5 + 0.5 * sin(t * freq + phase)
            let wave2 = 0.5 + 0.5 * cos(t * (freq * 1.73) - phase * 0.6)
            let twinkle = 0.08 + 0.92 * pow(wave1 * 0.72 + wave2 * 0.28, 2.25)

            let baseAlpha = (0.28 + pow(hMag, 1.25) * 0.76) * twinkle * brightnessScale
            let r = (0.56 + pow(hMag, 1.65) * 1.28) * (0.82 + 0.26 * twinkle)

            let starColor: Color = hTemp < 0.28
                ? Color(red: 1.00, green: 0.94, blue: 0.82)
                : (hTemp > 0.70 ? Color(red: 0.82, green: 0.91, blue: 1.00) : .white)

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

    var body: some View {
        let shouldAnimate = animated
            && !isPaused
            && !scrollSignal.isScrolling
            && scenePhase == .active
            && perfPolicy.allowsContinuousAmbientShaders
        TimelineView(.animation(minimumInterval: 1.0 / 15.0, paused: !shouldAnimate)) { timeline in
            let t = shouldAnimate ? timeline.date.timeIntervalSinceReferenceDate : 12.4
            Canvas { ctx, size in
                Self.drawStars(in: &ctx, size: size, starCount: starCount, time: t, brightnessScale: brightnessScale)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - 3. Animated Photorealistic PSF Sun, 3D Rotating Selenographic Moon & Per-Pixel Nature Horizon Backdrop

struct QuranInAppCelestialSkyBackdrop: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var perfPolicy = PerformancePolicyManager.shared
    @ObservedObject private var scrollSignal = QuranScrollActivitySignal.shared
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared

    let date: Date
    let snapshot: PrayerSnapshot
    let hijriDay: Int
    let isSquare: Bool
    var horizonBiome: QuranCelestialHorizonBiome = .alpineRidge
    var forcedNocturnalIllumination: Double? = nil
    var isPaused: Bool = false
    var allowInSheetPreview: Bool = false

    private var isDaytimeSunVisible: Bool {
        guard forcedNocturnalIllumination == nil else { return false }
        return date >= snapshot.sunriseTime && date < snapshot.maghribTime
    }

    private var isTwilightTransition: Bool {
        guard forcedNocturnalIllumination == nil else { return false }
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
        if forcedNocturnalIllumination != nil {
            switch horizonBiome {
            case .desertDunes:
                return [
                    Color(red: 0.026, green: 0.038, blue: 0.098),
                    Color(red: 0.062, green: 0.088, blue: 0.178),
                    Color(red: 0.128, green: 0.142, blue: 0.242)
                ]
            case .mirrorFjordLake:
                return [
                    Color(red: 0.024, green: 0.046, blue: 0.108),
                    Color(red: 0.052, green: 0.106, blue: 0.198),
                    Color(red: 0.088, green: 0.182, blue: 0.284)
                ]
            default:
                return [
                    Color(red: 0.024, green: 0.036, blue: 0.096),
                    Color(red: 0.052, green: 0.082, blue: 0.176),
                    Color(red: 0.086, green: 0.132, blue: 0.248)
                ]
            }
        }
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
        if let forced = forcedNocturnalIllumination {
            return min(1.0, max(0.10, forced))
        }
        let clampedDay = max(1, min(30, hijriDay))
        let phaseAngle = (Double(clampedDay) - 0.5) / 29.53 * 2.0 * .pi
        return min(1.0, max(0.14, 0.5 * (1.0 - cos(phaseAngle))))
    }

    private var isWaxingMoon: Bool {
        forcedNocturnalIllumination != nil ? true : (hijriDay <= 15)
    }

    var body: some View {
        let shouldAnimate = !isPaused
            && !scrollSignal.isScrolling
            && (allowInSheetPreview || chrome.activeDrawerCount == 0)
            && (scenePhase == .active || allowInSheetPreview)
            && perfPolicy.allowsContinuousAmbientShaders
        let showSun = isDaytimeSunVisible
        let starCount = isSquare ? 26 : 38
        let starBright = isTwilightTransition ? 0.58 : 1.02

        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            // Dedicated unobstructed upper-right sky pocket (text & buttons never enter this quadrant!)
            let baseOrbX = isSquare ? (w - 38.0) : (w - 58.0)
            let baseOrbY = isSquare ? 39.0 : 45.0

            ZStack {
                LinearGradient(
                    colors: skyGradientColors,
                    startPoint: .top,
                    endPoint: .bottom
                )

                // Per-pixel Galactic Milky Way dust nebula & dark rifts across nocturnal skies
                if !showSun,
                   let mwCG = QuranPerPixelNatureHorizonAsset.milkyWayImage(
                       tilt: horizonBiome == .desertDunes ? 0.18 : -0.22,
                       seed: horizonBiome == .galacticMassif ? 7.3 : 3.9
                   ) {
                    Image(decorative: mwCG, scale: 2.0)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: w, height: h * 0.76)
                        .position(x: w * 0.5, y: h * 0.36)
                        .opacity(isTwilightTransition ? 0.42 : 0.88)
                        .blendMode(.screen)
                }

                // Single fused 15fps TimelineView driving stars + celestial orb + glints/mist in ONE synchronized pass (zero dual-timer jitter!)
                TimelineView(.animation(minimumInterval: 1.0 / 15.0, paused: !shouldAnimate)) { timeline in
                    let t = shouldAnimate ? timeline.date.timeIntervalSinceReferenceDate : 8.0

                    ZStack {
                        if !showSun {
                            Canvas { ctx, sz in
                                QuranTwinklingStarfieldView.drawStars(
                                    in: &ctx,
                                    size: sz,
                                    starCount: starCount,
                                    time: t,
                                    brightnessScale: starBright
                                )
                            }
                        }

                        if showSun {
                            // Serene, slow C∞ closed elliptical solar motion (48-second calm natural period — zero seam!)
                            let omega = (2.0 * .pi) / 48.0
                            let slowCycle = sin(t * omega)
                            let slowAzimuth = cos(t * omega)
                            let arcBiasY = CGFloat(1.0 - sin(daytimeArcProgress * .pi)) * (isSquare ? 4.5 : 6.5)
                            let sunX = baseOrbX + CGFloat(slowAzimuth) * 3.2
                            let sunY = baseOrbY + arcBiasY + CGFloat(slowCycle) * (isSquare ? 3.6 : 4.6)
                            let sunDiameter: CGFloat = isSquare ? 44 : 54

                            // Subtle C∞ periodic high-altitude sunlit cirrus filaments
                            Canvas { ctx, sz in
                                for idx in 0..<3 {
                                    let fi = Double(idx)
                                    let span = sz.width * CGFloat(0.36 + fi * 0.08)
                                    let u = fmod(t / (26.0 + fi * 7.0) + fi * 0.31, 1.0)
                                    let env = pow(sin(u * .pi), 2.0)
                                    let drift = -span * 0.35 + CGFloat(u) * (sz.width + span * 0.70)
                                    let cy = sz.height * CGFloat(0.16 + fi * 0.12)
                                    var wisp = Path()
                                    wisp.move(to: CGPoint(x: drift, y: cy))
                                    wisp.addCurve(
                                        to: CGPoint(x: drift + span, y: cy - 2.5),
                                        control1: CGPoint(x: drift + span * 0.35, y: cy - 5.5),
                                        control2: CGPoint(x: drift + span * 0.68, y: cy + 2.5)
                                    )
                                    ctx.stroke(
                                        wisp,
                                        with: .linearGradient(
                                            Gradient(colors: [.clear, Color.white.opacity((0.17 - fi * 0.035) * env), .clear]),
                                            startPoint: CGPoint(x: drift, y: cy),
                                            endPoint: CGPoint(x: drift + span, y: cy)
                                        ),
                                        style: StrokeStyle(lineWidth: 1.35 - CGFloat(idx) * 0.22, lineCap: .round)
                                    )
                                }
                            }

                            QuranPhotorealisticSunDisc(
                                diameter: sunDiameter,
                                warmth: solarWarmth,
                                breathPhase: t
                            )
                            .position(x: sunX, y: sunY)
                        } else {
                            // Continuous 360° 3D spherical lunar rotation (full selenographic maria & 3D crater relief!)
                            let stepCount = SurahCelestialRasterCache.rotationStepCount
                            let rotStep = Int(floor(t * 1.45)) % stepCount
                            let floatY = CGFloat(sin(t * (2.0 * .pi / 24.0))) * 1.8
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

                        // Per-Pixel 3D Normal-Mapped Foreground Nature Horizon (Alpine Granite Crags, Wind-Rippled Desert Dunes, or Fresnel Mirror Lake!)
                        if let terrainCG = QuranPerPixelNatureHorizonAsset.horizonImage(
                            biome: horizonBiome,
                            isNight: !showSun,
                            warmth: solarWarmth
                        ) {
                            Image(decorative: terrainCG, scale: 2.0)
                                .resizable()
                                .interpolation(.high)
                                .frame(width: w, height: h)
                                .opacity(horizonBiome == .mirrorFjordLake ? 0.92 : 0.86)
                        }

                        // Living C∞ Shimmering Water Glints (for mirrorFjordLake) or Drifting Valley Mist Ribbon
                        Canvas { ctx, sz in
                            if horizonBiome == .mirrorFjordLake {
                                let waterTop = sz.height * 0.64
                                for i in 0..<11 {
                                    let fi = Double(i)
                                    let u = fmod(t / (7.5 + Double(i % 4) * 1.8) + fi * 0.137, 1.0)
                                    let env = pow(sin(u * .pi), 2.0)
                                    let depthFrac = CGFloat((i % 5)) / 4.0
                                    let gy = waterTop + depthFrac * (sz.height - waterTop - 8.0)
                                    let gx = baseOrbX + CGFloat(sin(fi * 2.1 + t * 0.45)) * (16.0 + depthFrac * 22.0)
                                    let gw: CGFloat = 10.0 + depthFrac * 18.0
                                    let glintRect = CGRect(x: gx - gw * 0.5, y: gy, width: gw, height: 1.3)
                                    ctx.fill(
                                        Path(roundedRect: glintRect, cornerRadius: 0.65),
                                        with: .color(Color.white.opacity((showSun ? 0.34 : 0.24) * env))
                                    )
                                }
                            } else {
                                let u = fmod(t / 30.0, 1.0)
                                let env = pow(sin(u * .pi), 2.0)
                                let span = sz.width * 0.72
                                let mx = -span * 0.3 + CGFloat(u) * (sz.width + span * 0.6)
                                let my = sz.height * 0.72
                                let mistRect = CGRect(x: mx - span * 0.5, y: my - 9, width: span, height: 18)
                                ctx.fill(
                                    Path(ellipseIn: mistRect),
                                    with: .radialGradient(
                                        Gradient(colors: [Color.white.opacity((showSun ? 0.12 : 0.08) * env), .clear]),
                                        center: CGPoint(x: mx, y: my),
                                        startRadius: 2,
                                        endRadius: span * 0.5
                                    )
                                )
                            }
                        }
                    }
                }

                // Subtle bottom readability vignette so crisp white typography floats cleanly above the terrain
                LinearGradient(
                    colors: [
                        .clear,
                        Color.black.opacity(showSun ? 0.22 : 0.28)
                    ],
                    startPoint: UnitPoint(x: 0.5, y: 0.36),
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
    var isPaused: Bool = false

    @ObservedObject private var qibla = QuranQiblaService.shared
    @ObservedObject private var perfPolicy = PerformancePolicyManager.shared
    @ObservedObject private var scrollSignal = QuranScrollActivitySignal.shared
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared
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
        let isSensorActive = !isPaused && scenePhase == .active && chrome.activeDrawerCount == 0
        let shouldAnimate = isSensorActive && !scrollSignal.isScrolling && perfPolicy.allowsContinuousAmbientShaders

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
            if isSensorActive {
                qibla.beginPassiveMagnetometer(qiblaBearing: info.bearing)
            }
        }
        .onDisappear {
            qibla.endPassiveMagnetometer()
        }
        .onChange(of: isSensorActive) { _, active in
            if active {
                qibla.beginPassiveMagnetometer(qiblaBearing: info.bearing)
            } else {
                qibla.endPassiveMagnetometer()
            }
        }
        .onChange(of: presetID) { _, nextPreset in
            let nextSnap = QuranPrayerCalculator.snapshot(presetID: nextPreset, deviceTimeZone: timeZone)
            qibla.updateTargetQibla(nextSnap.qiblaBearingDegrees)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active && !isPaused {
                qibla.updateTargetQibla(info.bearing)
            } else if phase != .active {
                qibla.endPassiveMagnetometer()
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
    @ObservedObject private var scrollSignal = QuranScrollActivitySignal.shared
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared

    let tokens: QuranThemeTokens
    let isDark: Bool
    let isSquare: Bool
    var isPaused: Bool = false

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
        let shouldAnimate = !isPaused
            && !scrollSignal.isScrolling
            && chrome.activeDrawerCount == 0
            && scenePhase == .active
            && perfPolicy.allowsContinuousAmbientShaders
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

// MARK: - 7. Theme-Bespoke Living Atmospheric Horizon & Mirror-Lake Backdrop for Me Tab Mood Summary Card

struct QuranMoodSummaryOpticalBackdrop: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var perfPolicy = PerformancePolicyManager.shared
    @ObservedObject private var scrollSignal = QuranScrollActivitySignal.shared
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared

    var edition: QuranAppTheme = .ivory
    let tokens: QuranThemeTokens
    let isDark: Bool
    let valence: Double?
    var isPaused: Bool = false

    private struct MoodLandscapePalette {
        let skyZenith: Color
        let skyMid: Color
        let horizonGlow: Color
        let farRidge: Color
        let midRidge: Color
        let nearWater: Color
        let mistTint: Color
    }

    private static func mixUIColor(_ base: UIColor, with tint: UIColor, amount: CGFloat) -> UIColor {
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 1
        var tr: CGFloat = 0, tg: CGFloat = 0, tb: CGFloat = 0, ta: CGFloat = 1
        if !base.getRed(&br, green: &bg, blue: &bb, alpha: &ba) {
            var w: CGFloat = 0; base.getWhite(&w, alpha: &ba); br = w; bg = w; bb = w
        }
        if !tint.getRed(&tr, green: &tg, blue: &tb, alpha: &ta) {
            var w: CGFloat = 0; tint.getWhite(&w, alpha: &ta); tr = w; tg = w; tb = w
        }
        let k = min(1.0, max(0.0, amount))
        return UIColor(
            red: br + (tr - br) * k,
            green: bg + (tg - bg) * k,
            blue: bb + (tb - bb) * k,
            alpha: 1.0
        )
    }

    /// Bespoke natural atmospheric color signature tailored to each of the 15 `QuranAppTheme` editions!
    private var themeAtmosphereSignature: (skyTint: UIColor, horizonTint: UIColor, ridgeTint: UIColor, seed: Double) {
        switch (edition, isDark) {
        case (.ivory, false):
            return (UIColor(red: 0.84, green: 0.89, blue: 0.95, alpha: 1), UIColor(red: 0.98, green: 0.88, blue: 0.72, alpha: 1), UIColor(red: 0.56, green: 0.62, blue: 0.70, alpha: 1), 1.1)
        case (.ivory, true):
            return (UIColor(red: 0.11, green: 0.15, blue: 0.24, alpha: 1), UIColor(red: 0.34, green: 0.38, blue: 0.54, alpha: 1), UIColor(red: 0.07, green: 0.10, blue: 0.17, alpha: 1), 1.1)
        case (.madinah, false):
            return (UIColor(red: 0.78, green: 0.91, blue: 0.87, alpha: 1), UIColor(red: 0.95, green: 0.89, blue: 0.72, alpha: 1), UIColor(red: 0.26, green: 0.54, blue: 0.45, alpha: 1), 2.3)
        case (.madinah, true):
            return (UIColor(red: 0.06, green: 0.17, blue: 0.15, alpha: 1), UIColor(red: 0.18, green: 0.46, blue: 0.38, alpha: 1), UIColor(red: 0.04, green: 0.11, blue: 0.10, alpha: 1), 2.3)
        case (.linen, false):
            return (UIColor(red: 0.93, green: 0.86, blue: 0.78, alpha: 1), UIColor(red: 0.98, green: 0.80, blue: 0.62, alpha: 1), UIColor(red: 0.66, green: 0.50, blue: 0.39, alpha: 1), 3.7)
        case (.linen, true):
            return (UIColor(red: 0.18, green: 0.14, blue: 0.12, alpha: 1), UIColor(red: 0.52, green: 0.35, blue: 0.24, alpha: 1), UIColor(red: 0.11, green: 0.08, blue: 0.07, alpha: 1), 3.7)
        case (.ink, false):
            return (UIColor(red: 0.84, green: 0.87, blue: 0.91, alpha: 1), UIColor(red: 0.93, green: 0.94, blue: 0.96, alpha: 1), UIColor(red: 0.45, green: 0.49, blue: 0.56, alpha: 1), 4.9)
        case (.ink, true):
            return (UIColor(red: 0.10, green: 0.12, blue: 0.16, alpha: 1), UIColor(red: 0.26, green: 0.30, blue: 0.38, alpha: 1), UIColor(red: 0.06, green: 0.07, blue: 0.10, alpha: 1), 4.9)
        case (.fuchsia, false):
            return (UIColor(red: 0.98, green: 0.78, blue: 0.91, alpha: 1), UIColor(red: 1.00, green: 0.86, blue: 0.79, alpha: 1), UIColor(red: 0.76, green: 0.30, blue: 0.58, alpha: 1), 6.1)
        case (.fuchsia, true):
            return (UIColor(red: 0.22, green: 0.07, blue: 0.18, alpha: 1), UIColor(red: 0.68, green: 0.18, blue: 0.48, alpha: 1), UIColor(red: 0.12, green: 0.04, blue: 0.10, alpha: 1), 6.1)
        case (.crimson, false):
            return (UIColor(red: 0.98, green: 0.80, blue: 0.84, alpha: 1), UIColor(red: 1.00, green: 0.86, blue: 0.74, alpha: 1), UIColor(red: 0.72, green: 0.28, blue: 0.38, alpha: 1), 7.4)
        case (.crimson, true):
            return (UIColor(red: 0.22, green: 0.07, blue: 0.11, alpha: 1), UIColor(red: 0.62, green: 0.18, blue: 0.28, alpha: 1), UIColor(red: 0.12, green: 0.04, blue: 0.06, alpha: 1), 7.4)
        case (.cobalt, false):
            return (UIColor(red: 0.76, green: 0.86, blue: 0.99, alpha: 1), UIColor(red: 0.92, green: 0.93, blue: 1.00, alpha: 1), UIColor(red: 0.28, green: 0.47, blue: 0.82, alpha: 1), 8.6)
        case (.cobalt, true):
            return (UIColor(red: 0.06, green: 0.13, blue: 0.28, alpha: 1), UIColor(red: 0.18, green: 0.36, blue: 0.74, alpha: 1), UIColor(red: 0.04, green: 0.08, blue: 0.18, alpha: 1), 8.6)
        case (.violet, false):
            return (UIColor(red: 0.86, green: 0.80, blue: 0.99, alpha: 1), UIColor(red: 0.97, green: 0.86, blue: 0.94, alpha: 1), UIColor(red: 0.47, green: 0.35, blue: 0.78, alpha: 1), 9.8)
        case (.violet, true):
            return (UIColor(red: 0.13, green: 0.09, blue: 0.26, alpha: 1), UIColor(red: 0.40, green: 0.24, blue: 0.72, alpha: 1), UIColor(red: 0.08, green: 0.05, blue: 0.16, alpha: 1), 9.8)
        case (.mist, false):
            return (UIColor(red: 0.78, green: 0.90, blue: 0.97, alpha: 1), UIColor(red: 0.93, green: 0.96, blue: 0.99, alpha: 1), UIColor(red: 0.36, green: 0.58, blue: 0.76, alpha: 1), 11.2)
        case (.mist, true):
            return (UIColor(red: 0.07, green: 0.15, blue: 0.23, alpha: 1), UIColor(red: 0.20, green: 0.42, blue: 0.62, alpha: 1), UIColor(red: 0.04, green: 0.09, blue: 0.15, alpha: 1), 11.2)
        case (.sage, false):
            return (UIColor(red: 0.81, green: 0.91, blue: 0.84, alpha: 1), UIColor(red: 0.95, green: 0.94, blue: 0.82, alpha: 1), UIColor(red: 0.37, green: 0.58, blue: 0.45, alpha: 1), 12.5)
        case (.sage, true):
            return (UIColor(red: 0.08, green: 0.16, blue: 0.12, alpha: 1), UIColor(red: 0.22, green: 0.44, blue: 0.32, alpha: 1), UIColor(red: 0.05, green: 0.10, blue: 0.07, alpha: 1), 12.5)
        case (.dusk, false):
            return (UIColor(red: 0.84, green: 0.82, blue: 0.95, alpha: 1), UIColor(red: 0.97, green: 0.85, blue: 0.82, alpha: 1), UIColor(red: 0.46, green: 0.40, blue: 0.68, alpha: 1), 13.9)
        case (.dusk, true):
            return (UIColor(red: 0.12, green: 0.10, blue: 0.22, alpha: 1), UIColor(red: 0.38, green: 0.28, blue: 0.60, alpha: 1), UIColor(red: 0.07, green: 0.06, blue: 0.14, alpha: 1), 13.9)
        case (.dune, false):
            return (UIColor(red: 0.95, green: 0.87, blue: 0.75, alpha: 1), UIColor(red: 1.00, green: 0.84, blue: 0.58, alpha: 1), UIColor(red: 0.72, green: 0.52, blue: 0.32, alpha: 1), 15.1)
        case (.dune, true):
            return (UIColor(red: 0.19, green: 0.13, blue: 0.08, alpha: 1), UIColor(red: 0.58, green: 0.38, blue: 0.18, alpha: 1), UIColor(red: 0.11, green: 0.07, blue: 0.04, alpha: 1), 15.1)
        case (.jumuah, false):
            return (UIColor(red: 0.79, green: 0.92, blue: 0.86, alpha: 1), UIColor(red: 0.96, green: 0.91, blue: 0.74, alpha: 1), UIColor(red: 0.24, green: 0.54, blue: 0.41, alpha: 1), 16.4)
        case (.jumuah, true):
            return (UIColor(red: 0.06, green: 0.16, blue: 0.13, alpha: 1), UIColor(red: 0.18, green: 0.45, blue: 0.34, alpha: 1), UIColor(red: 0.04, green: 0.10, blue: 0.08, alpha: 1), 16.4)
        case (.ramadan, false):
            return (UIColor(red: 0.84, green: 0.86, blue: 0.96, alpha: 1), UIColor(red: 0.98, green: 0.86, blue: 0.64, alpha: 1), UIColor(red: 0.44, green: 0.46, blue: 0.68, alpha: 1), 17.8)
        case (.ramadan, true):
            return (UIColor(red: 0.07, green: 0.10, blue: 0.22, alpha: 1), UIColor(red: 0.48, green: 0.38, blue: 0.22, alpha: 1), UIColor(red: 0.04, green: 0.06, blue: 0.14, alpha: 1), 17.8)
        case (.eid, false):
            return (UIColor(red: 0.96, green: 0.85, blue: 0.87, alpha: 1), UIColor(red: 1.00, green: 0.90, blue: 0.76, alpha: 1), UIColor(red: 0.68, green: 0.42, blue: 0.49, alpha: 1), 19.2)
        case (.eid, true):
            return (UIColor(red: 0.18, green: 0.10, blue: 0.14, alpha: 1), UIColor(red: 0.54, green: 0.30, blue: 0.36, alpha: 1), UIColor(red: 0.10, green: 0.05, blue: 0.08, alpha: 1), 19.2)
        }
    }

    private var resolvedPalette: (palette: MoodLandscapePalette, seed: Double) {
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        let surfaceUI = UIColor(tokens.elevatedSurface).resolvedColor(with: traits)
        let accentUI = UIColor(tokens.accent).resolvedColor(with: traits)
        let sig = themeAtmosphereSignature

        let horizonInflected: UIColor = {
            guard let v = valence, abs(v) >= 0.08 else { return sig.horizonTint }
            let sample = ContinuousMoodSpectrum.sample(valence: v, isDark: isDark)
            let moodUI = UIColor(sample.accent).resolvedColor(with: traits)
            return Self.mixUIColor(sig.horizonTint, with: moodUI, amount: 0.24)
        }()

        let skyTopUI = Self.mixUIColor(surfaceUI, with: sig.skyTint, amount: isDark ? 0.80 : 0.78)
        let skyMidUI = Self.mixUIColor(surfaceUI, with: horizonInflected, amount: isDark ? 0.64 : 0.68)
        let glowUI = Self.mixUIColor(horizonInflected, with: .white, amount: isDark ? 0.18 : 0.24)
        let farUI = Self.mixUIColor(surfaceUI, with: sig.ridgeTint, amount: isDark ? 0.70 : 0.52)
        let midUI = Self.mixUIColor(surfaceUI, with: Self.mixUIColor(sig.ridgeTint, with: accentUI, amount: 0.28), amount: isDark ? 0.84 : 0.64)
        let waterUI = Self.mixUIColor(surfaceUI, with: sig.ridgeTint, amount: isDark ? 0.90 : 0.58)
        let mistUI = isDark
            ? Self.mixUIColor(horizonInflected, with: .white, amount: 0.36)
            : Self.mixUIColor(.white, with: horizonInflected, amount: 0.18)

        return (
            MoodLandscapePalette(
                skyZenith: Color(uiColor: skyTopUI),
                skyMid: Color(uiColor: skyMidUI),
                horizonGlow: Color(uiColor: glowUI),
                farRidge: Color(uiColor: farUI),
                midRidge: Color(uiColor: midUI),
                nearWater: Color(uiColor: waterUI),
                mistTint: Color(uiColor: mistUI)
            ),
            sig.seed
        )
    }

    private static func fbmRidgeHeight(u: Double, seed: Double, tierOffset: Double) -> Double {
        let a = sin(u * 4.1 + seed * 1.13 + tierOffset) * 0.46
        let b = sin(u * 8.7 - seed * 0.79 + tierOffset * 1.7) * 0.25
        let c = cos(u * 15.3 + seed * 1.91 - tierOffset * 0.8) * 0.14
        let d = sin(u * 26.9 + seed * 2.47 + tierOffset * 2.3) * 0.07
        // Natural valley saddle around u = 0.72 so atmospheric horizon light breathes cleanly through the pass
        let valleyBowl = 1.0 - 0.34 * exp(-pow((u - 0.72) / 0.22, 2.0))
        return (0.5 + 0.38 * (a + b + c + d)) * valleyBowl
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        let shouldAnimate = !isPaused
            && !scrollSignal.isScrolling
            && chrome.activeDrawerCount == 0
            && scenePhase == .active
            && perfPolicy.allowsContinuousAmbientShaders
        let resolved = resolvedPalette
        let p = resolved.palette
        let seed = resolved.seed

        ZStack {
            TimelineView(.animation(minimumInterval: 1.0 / 15.0, paused: !shouldAnimate)) { timeline in
                let phase = shouldAnimate ? timeline.date.timeIntervalSinceReferenceDate : 6.0

                Canvas { ctx, sz in
                    let w = sz.width
                    let h = sz.height
                    guard w > 16, h > 16 else { return }
                    let horizonY = h * 0.56

                    // 1. Rich Theme-Harmonized Rayleigh & Horizon Sky (Zero White Paper Washout!)
                    ctx.fill(
                        Path(CGRect(x: 0, y: 0, width: w, height: h)),
                        with: .linearGradient(
                            Gradient(stops: [
                                .init(color: p.skyZenith, location: 0.0),
                                .init(color: p.skyMid, location: 0.42),
                                .init(color: p.horizonGlow.opacity(isDark ? 0.74 : 0.88), location: 0.62),
                                .init(color: p.nearWater, location: 1.0)
                            ]),
                            startPoint: CGPoint(x: w * 0.5, y: 0),
                            endPoint: CGPoint(x: w * 0.5, y: h)
                        )
                    )

                    // 2. Breathing Horizon Light Source & Slanting Crepuscular Morning Sunbeams Across the Upper Card!
                    let breath = 0.5 + 0.5 * sin(phase * 0.48)
                    let lightU = 0.76 + 0.018 * sin(phase * 0.24)
                    let lightCenter = CGPoint(x: w * CGFloat(lightU), y: horizonY - h * 0.14)
                    let bloomRX = w * 0.56
                    let bloomRY = h * 0.54
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: lightCenter.x - bloomRX, y: lightCenter.y - bloomRY, width: bloomRX * 2, height: bloomRY * 2)),
                        with: .radialGradient(
                            Gradient(stops: [
                                .init(color: p.horizonGlow.opacity((isDark ? 0.52 : 0.78) + 0.08 * breath), location: 0.0),
                                .init(color: p.mistTint.opacity(isDark ? 0.20 : 0.36), location: 0.48),
                                .init(color: .clear, location: 1.0)
                            ]),
                            center: lightCenter,
                            startRadius: 3,
                            endRadius: max(bloomRX, bloomRY)
                        )
                    )

                    // Volumetric slanting crepuscular light shafts visible right behind the upper Mood header!
                    for ray in 0..<4 {
                        let fr = Double(ray)
                        let originX = lightCenter.x + w * CGFloat(-0.08 + fr * 0.05)
                        let originY = h * -0.08
                        let spreadLeft = originX - w * CGFloat(0.24 + fr * 0.07)
                        let spreadRight = originX - w * CGFloat(0.11 + fr * 0.05)
                        var beam = Path()
                        beam.move(to: CGPoint(x: originX - 8, y: originY))
                        beam.addLine(to: CGPoint(x: originX + 10, y: originY))
                        beam.addLine(to: CGPoint(x: spreadRight, y: h * 0.78))
                        beam.addLine(to: CGPoint(x: spreadLeft, y: h * 0.78))
                        beam.closeSubpath()
                        let rayShimmer = 0.72 + 0.28 * sin(phase * 0.55 + fr * 1.4)
                        ctx.fill(
                            beam,
                            with: .linearGradient(
                                Gradient(stops: [
                                    .init(color: p.mistTint.opacity((isDark ? 0.13 : 0.28) * rayShimmer), location: 0.0),
                                    .init(color: p.horizonGlow.opacity((isDark ? 0.07 : 0.15) * rayShimmer), location: 0.55),
                                    .init(color: .clear, location: 1.0)
                                ]),
                                startPoint: CGPoint(x: originX, y: 0),
                                endPoint: CGPoint(x: spreadLeft, y: h * 0.78)
                            )
                        )
                    }

                    // 3. Sculpted Sunlit Cumulus & Troposphere Cloud Banks Drifting Across the Upper Sky (y: 0.14h ... 0.38h)
                    for band in 0..<3 {
                        let fb = Double(band)
                        let drift = fmod(phase * (0.011 + fb * 0.004) + fb * 0.34 + seed * 0.07, 1.46) - 0.23
                        let cx = w * CGFloat(drift)
                        let cy = h * CGFloat(0.16 + fb * 0.095)
                        let cw = w * CGFloat(0.28 + fb * 0.05)
                        let ch = h * CGFloat(0.075 + fb * 0.012)
                        for lobe in 0..<4 {
                            let fl = CGFloat(lobe) - 1.5
                            let lx = cx + fl * cw * 0.28
                            let ly = cy + abs(fl) * ch * 0.22
                            let lrX = cw * (0.48 - abs(fl) * 0.08)
                            let lrY = ch * (0.72 - abs(fl) * 0.10)
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: lx - lrX, y: ly - lrY, width: lrX * 2, height: lrY * 2)),
                                with: .linearGradient(
                                    Gradient(stops: [
                                        .init(color: p.mistTint.opacity(isDark ? 0.24 : 0.54), location: 0.0),
                                        .init(color: p.horizonGlow.opacity(isDark ? 0.12 : 0.24), location: 0.58),
                                        .init(color: .clear, location: 1.0)
                                    ]),
                                    startPoint: CGPoint(x: lx, y: ly - lrY),
                                    endPoint: CGPoint(x: lx, y: ly + lrY)
                                )
                            )
                        }
                    }

                    // 4. Three 3D-Shaded Distant Mountain & Valley Ridges (Visible from y = 0.28h downward with sunlit & shaded facets!)
                    let steps = 56
                    let ridgeConfigs: [(base: CGFloat, amp: CGFloat, seedOff: Double, color: Color, alpha: Double)] = [
                        (0.46, 0.15, 0.45, p.farRidge, isDark ? 0.52 : 0.42),
                        (0.57, 0.14, 1.95, p.midRidge, isDark ? 0.72 : 0.56),
                        (0.70, 0.12, 3.65, p.nearWater, isDark ? 0.86 : 0.68)
                    ]

                    for (tIdx, cfg) in ridgeConfigs.enumerated() {
                        var pts: [CGPoint] = []
                        pts.reserveCapacity(steps + 1)
                        var ridge = Path()
                        ridge.move(to: CGPoint(x: 0, y: h))
                        for s in 0...steps {
                            let u = Double(s) / Double(steps)
                            let elev = Self.fbmRidgeHeight(u: u, seed: seed, tierOffset: cfg.seedOff)
                            let py = h * (cfg.base - cfg.amp * CGFloat(elev))
                            let pt = CGPoint(x: w * CGFloat(u), y: py)
                            pts.append(pt)
                            ridge.addLine(to: pt)
                        }
                        ridge.addLine(to: CGPoint(x: w, y: h))
                        ridge.closeSubpath()

                        ctx.fill(
                            ridge,
                            with: .linearGradient(
                                Gradient(colors: [
                                    cfg.color.opacity(cfg.alpha),
                                    p.nearWater.opacity(min(0.95, cfg.alpha + 0.18))
                                ]),
                                startPoint: CGPoint(x: lightCenter.x, y: h * (cfg.base - cfg.amp)),
                                endPoint: CGPoint(x: w * 0.45, y: h)
                            )
                        )

                        // 3D Sunlit Ridge Facets on sunward slopes + golden rim contour!
                        for k in stride(from: 4, to: steps - 4, by: 7) {
                            if pts[k].y <= pts[k - 2].y && pts[k].y <= pts[k + 2].y {
                                let peak = pts[k]
                                let sunIsRight = CGFloat(lightU) * w >= peak.x
                                let flankIdx = sunIsRight ? min(steps, k + 5) : max(0, k - 5)
                                let flank = pts[flankIdx]
                                let spineBaseX = peak.x + (sunIsRight ? -w * 0.045 : w * 0.045)
                                var litFacet = Path()
                                litFacet.move(to: peak)
                                litFacet.addLine(to: flank)
                                litFacet.addLine(to: CGPoint(x: flank.x + (sunIsRight ? w * 0.03 : -w * 0.03), y: min(h, peak.y + h * 0.24)))
                                litFacet.addLine(to: CGPoint(x: spineBaseX, y: min(h, peak.y + h * 0.24)))
                                litFacet.closeSubpath()
                                ctx.fill(
                                    litFacet,
                                    with: .linearGradient(
                                        Gradient(colors: [
                                            p.horizonGlow.opacity(isDark ? 0.22 : 0.34),
                                            .clear
                                        ]),
                                        startPoint: peak,
                                        endPoint: CGPoint(x: peak.x, y: min(h, peak.y + h * 0.22))
                                    )
                                )
                            }
                        }

                        var crestLine = Path()
                        if let first = pts.first {
                            crestLine.move(to: first)
                            for pt in pts.dropFirst() { crestLine.addLine(to: pt) }
                        }
                        ctx.stroke(
                            crestLine,
                            with: .linearGradient(
                                Gradient(stops: [
                                    .init(color: p.mistTint.opacity(0.08), location: 0.0),
                                    .init(color: p.horizonGlow.opacity(isDark ? 0.42 : 0.62), location: min(0.95, max(0.15, lightU))),
                                    .init(color: p.mistTint.opacity(0.14), location: 1.0)
                                ]),
                                startPoint: CGPoint(x: 0, y: h * cfg.base),
                                endPoint: CGPoint(x: w, y: h * cfg.base)
                            ),
                            style: StrokeStyle(lineWidth: 0.80, lineCap: .round)
                        )

                        if tIdx < 2 {
                            let mistY = h * (cfg.base + 0.02)
                            ctx.fill(
                                Path(CGRect(x: 0, y: mistY - h * 0.08, width: w, height: h * 0.16)),
                                with: .linearGradient(
                                    Gradient(colors: [
                                        .clear,
                                        p.mistTint.opacity(isDark ? 0.14 : 0.32),
                                        .clear
                                    ]),
                                    startPoint: CGPoint(x: w * 0.5, y: mistY - h * 0.08),
                                    endPoint: CGPoint(x: w * 0.5, y: mistY + h * 0.08)
                                )
                            )
                        }
                    }

                    // 5. Calm Mirror-Lake Water Shimmer Filaments Across the Foreground Basin
                    let waterTop = h * 0.68
                    for rIdx in 0..<8 {
                        let fr = Double(rIdx) / 7.0
                        let ry = waterTop + (h - waterTop) * CGFloat(0.10 + fr * 0.78)
                        let shimmerPhase = sin(phase * 0.85 + Double(rIdx) * 1.47 + seed)
                        let rx = lightCenter.x + CGFloat(shimmerPhase) * w * 0.05
                        let rw = w * CGFloat(0.15 + (1.0 - fr) * 0.18)
                        let rh: CGFloat = 1.1 + CGFloat(fr) * 0.75
                        let alpha = (isDark ? 0.20 : 0.36) * (1.0 - fr * 0.50) * (0.65 + 0.35 * abs(shimmerPhase))
                        ctx.fill(
                            Path(roundedRect: CGRect(x: rx - rw * 0.5, y: ry, width: rw, height: rh), cornerRadius: rh * 0.5),
                            with: .color(p.mistTint.opacity(alpha))
                        )
                    }
                }
            }

            // Ultra-light optical contrast veil (Zero noisy paper grain texture!)
            LinearGradient(
                stops: [
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.10 : 0.12), location: 0.0),
                    .init(color: Color.clear, location: 0.48),
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.18 : 0.16), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Studio optical top-edge specular sheen
            LinearGradient(
                stops: [
                    .init(color: Color.white.opacity(isDark ? 0.08 : 0.44), location: 0.0),
                    .init(color: Color.white.opacity(0.0), location: 0.32)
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
                        .init(color: isDark ? Color.white.opacity(0.20) : Color.white.opacity(0.88), location: 0.0),
                        .init(color: tokens.hairline.opacity(isDark ? 0.88 : 0.82), location: 0.52),
                        .init(color: tokens.accent.opacity(isDark ? 0.26 : 0.20), location: 1.0)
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
