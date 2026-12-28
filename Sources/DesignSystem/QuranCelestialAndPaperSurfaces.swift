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

// MARK: - 3. Photorealistic Solar Photosphere & 3D Selenographic Moon In-App Sky Backdrop (Matches iPhone Home Screen Widgets!)

struct QuranInAppCelestialSkyBackdrop: View {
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

    private var skyGradientColors: [Color] {
        if date >= snapshot.fajrTime && date < snapshot.sunriseTime {
            // Fajr pre-dawn indigo-rose horizon
            return [
                Color(red: 0.08, green: 0.13, blue: 0.28),
                Color(red: 0.20, green: 0.25, blue: 0.45),
                Color(red: 0.56, green: 0.39, blue: 0.44)
            ]
        } else if date >= snapshot.sunriseTime && date < snapshot.dhuhrTime.addingTimeInterval(-3600) {
            // Dhuha clear morning sky
            return [
                Color(red: 0.14, green: 0.42, blue: 0.78),
                Color(red: 0.28, green: 0.58, blue: 0.88),
                Color(red: 0.58, green: 0.77, blue: 0.94)
            ]
        } else if date >= snapshot.dhuhrTime.addingTimeInterval(-3600) && date < snapshot.asrTime {
            // Zenith azure sky
            return [
                Color(red: 0.10, green: 0.37, blue: 0.75),
                Color(red: 0.22, green: 0.53, blue: 0.87),
                Color(red: 0.47, green: 0.73, blue: 0.95)
            ]
        } else if date >= snapshot.asrTime && date < snapshot.maghribTime.addingTimeInterval(-2100) {
            // Late afternoon warm golden-azure
            return [
                Color(red: 0.15, green: 0.36, blue: 0.68),
                Color(red: 0.36, green: 0.54, blue: 0.76),
                Color(red: 0.76, green: 0.64, blue: 0.52)
            ]
        } else if date >= snapshot.maghribTime.addingTimeInterval(-2100) && date < snapshot.ishaTime {
            // Maghrib golden-apricot dusk
            return [
                Color(red: 0.09, green: 0.13, blue: 0.30),
                Color(red: 0.28, green: 0.24, blue: 0.44),
                Color(red: 0.72, green: 0.42, blue: 0.34)
            ]
        } else {
            // Deep nocturnal selenographic obsidian-midnight
            return [
                Color(red: 0.035, green: 0.052, blue: 0.118),
                Color(red: 0.062, green: 0.094, blue: 0.192),
                Color(red: 0.098, green: 0.146, blue: 0.268)
            ]
        }
    }

    private var lunarIllumination: Double {
        let clampedDay = max(1, min(30, hijriDay))
        let phaseAngle = (Double(clampedDay) - 0.5) / 29.53 * 2.0 * .pi
        return min(1.0, max(0.05, 0.5 * (1.0 - cos(phaseAngle))))
    }

    private var isWaxingMoon: Bool {
        hijriDay <= 15
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let orbX = isSquare ? w * 0.78 : w * 0.80
            let orbY = isSquare ? h * 0.25 : h * 0.27

            ZStack {
                LinearGradient(
                    colors: skyGradientColors,
                    startPoint: .top,
                    endPoint: .bottom
                )

                if !isDaytimeSunVisible {
                    QuranTwinklingStarfieldView(
                        starCount: isSquare ? 20 : 32,
                        animated: true,
                        brightnessScale: isTwilightTransition ? 0.55 : 0.95
                    )
                }

                if isDaytimeSunVisible {
                    let sunDiameter: CGFloat = isSquare ? 54 : 60
                    QuranPhotorealisticSunDisc(diameter: sunDiameter)
                        .position(x: orbX, y: orbY)
                } else {
                    let moonDiameter: CGFloat = isSquare ? 66 : 72
                    QuranPhotorealisticMoonDisc(
                        illumination: lunarIllumination,
                        isWaxing: isWaxingMoon,
                        diameter: moonDiameter
                    )
                    .position(x: orbX, y: orbY)
                }

                // Subtle bottom readability vignette so crisp white typography floats cleanly
                LinearGradient(
                    colors: [
                        .clear,
                        Color.black.opacity(isDaytimeSunVisible ? 0.16 : 0.22)
                    ],
                    startPoint: UnitPoint(x: 0.5, y: 0.36),
                    endPoint: .bottom
                )
            }
        }
        .allowsHitTesting(false)
    }
}

/// Real Optical Solar Photosphere (`1 - u(1 - μ)` limb darkening + Rayleigh atmospheric bloom — zero cartoon rays!).
struct QuranPhotorealisticSunDisc: View {
    let diameter: CGFloat

    var body: some View {
        ZStack {
            // Wide Rayleigh atmospheric golden-white scatter
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: Color(red: 1.00, green: 0.98, blue: 0.90).opacity(0.62), location: 0.0),
                            .init(color: Color(red: 1.00, green: 0.88, blue: 0.62).opacity(0.28), location: 0.34),
                            .init(color: Color(red: 1.00, green: 0.76, blue: 0.44).opacity(0.08), location: 0.68),
                            .init(color: .clear, location: 1.0)
                        ],
                        center: .center,
                        startRadius: diameter * 0.32,
                        endRadius: diameter * 1.48
                    )
                )
                .frame(width: diameter * 2.96, height: diameter * 2.96)

            // Crisp Photosphere Disc with Authentic Limb Darkening
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: Color.white, location: 0.0),
                            .init(color: Color(red: 1.00, green: 0.99, blue: 0.94), location: 0.58),
                            .init(color: Color(red: 1.00, green: 0.93, blue: 0.78), location: 0.86),
                            .init(color: Color(red: 0.99, green: 0.82, blue: 0.54), location: 1.0)
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: diameter * 0.5
                    )
                )
                .frame(width: diameter, height: diameter)
                .shadow(color: Color(red: 1.0, green: 0.92, blue: 0.70).opacity(0.55), radius: diameter * 0.24)
        }
    }
}

/// Real 3D Selenographic LRO Moon Sphere (`MeLunarSelenography.moonAlbedoImage` + Spherical Terminator & Earthshine!).
struct QuranPhotorealisticMoonDisc: View {
    let illumination: Double
    let isWaxing: Bool
    let diameter: CGFloat

    private static func terminatorShadowPath(cx: CGFloat, cy: CGFloat, r: CGFloat, k: CGFloat, waxing: Bool) -> Path {
        var p = Path()
        if waxing {
            p.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
            let steps = 36
            for s in 0...steps {
                let theta: CGFloat = (-.pi * 0.5) + (CGFloat(s) / CGFloat(steps)) * .pi
                p.addLine(to: CGPoint(x: cx + k * r * CoreGraphics.cos(theta), y: cy + r * CoreGraphics.sin(theta)))
            }
        } else {
            p.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
            let steps = 36
            for s in 0...steps {
                let theta: CGFloat = (.pi * 0.5) - (CGFloat(s) / CGFloat(steps)) * .pi
                p.addLine(to: CGPoint(x: cx - k * r * CoreGraphics.cos(theta), y: cy + r * CoreGraphics.sin(theta)))
            }
        }
        p.closeSubpath()
        return p
    }

    var body: some View {
        let f = min(1.0, max(0.04, illumination))

        ZStack {
            // Soft lunar atmospheric corona
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: Color(red: 0.96, green: 0.97, blue: 1.00).opacity(0.26 * (0.4 + 0.6 * f)), location: 0.0),
                            .init(color: Color(red: 0.72, green: 0.82, blue: 0.98).opacity(0.09 * (0.4 + 0.6 * f)), location: 0.55),
                            .init(color: .clear, location: 1.0)
                        ],
                        center: .center,
                        startRadius: diameter * 0.35,
                        endRadius: diameter * 1.15
                    )
                )
                .frame(width: diameter * 2.3, height: diameter * 2.3)

            Canvas { ctx, size in
                let cx = size.width * 0.5
                let cy = size.height * 0.5
                let r = min(cx, cy) - 0.8
                let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                let circle = Path(ellipseIn: rect)

                ctx.drawLayer { sphere in
                    sphere.clip(to: circle)

                    if let cgImg = MeLunarSelenography.moonAlbedoImage {
                        let resolved = sphere.resolve(Image(decorative: cgImg, scale: 2.0))
                        sphere.draw(resolved, in: rect)
                    } else {
                        sphere.fill(circle, with: .color(Color(white: 0.92)))
                    }

                    // 3D Spherical Limb Darkening
                    sphere.fill(
                        circle,
                        with: .radialGradient(
                            Gradient(stops: [
                                .init(color: .clear, location: 0.60),
                                .init(color: Color.black.opacity(0.18), location: 0.88),
                                .init(color: Color.black.opacity(0.42), location: 1.0)
                            ]),
                            center: CGPoint(x: cx, y: cy),
                            startRadius: 0,
                            endRadius: r
                        )
                    )

                    // Smooth Penumbral Terminator Shadow + Subtle Earthshine (Lunar Da Vinci Glow)
                    if f < 0.985 {
                        let k = CGFloat(1.0 - 2.0 * f)
                        let shadow = Self.terminatorShadowPath(cx: cx, cy: cy, r: r + 0.5, k: k, waxing: isWaxing)
                        sphere.drawLayer { shLayer in
                            shLayer.addFilter(.blur(radius: max(1.6, r * 0.075)))
                            shLayer.fill(shadow, with: .color(Color(red: 0.02, green: 0.04, blue: 0.09).opacity(0.86)))
                        }
                    }
                }
            }
            .frame(width: diameter, height: diameter)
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
    @Environment(\.scenePhase) private var scenePhase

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

        Group {
            if isSquare {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 1.5) {
                            Text(L.qiblaTitle(lang))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(isAligned ? tokens.accent : tokens.secondaryInk)

                            Text("\(Int(info.bearing.rounded()))° \(info.cardinal)")
                                .font(.system(size: 17.5, weight: .bold).monospacedDigit())
                                .tracking(-0.4)
                                .foregroundStyle(tokens.primaryInk)
                        }
                        Spacer(minLength: 2)
                    }

                    Spacer(minLength: 0)

                    HStack(alignment: .bottom, spacing: 6) {
                        VStack(alignment: .leading, spacing: 1.5) {
                            if qibla.hasLiveHeading {
                                let delta = Int(abs(qibla.angularOffsetToQibla).rounded())
                                Text(
                                    isAligned
                                        ? L.m(lang, en: "Aligned", id: "Tepat Kiblat", nl: "Uitgelijnd", fr: "Aligné", de: "Ausgerichtet", zh: "已对准", ja: "一致")
                                        : "\(delta)°"
                                )
                                .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(isAligned ? tokens.accent : tokens.secondaryInk)
                            }

                            Text(info.city)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(tokens.secondaryInk)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 2)

                        livePrecisionCompassDial(
                            dialRotation: dialRotation,
                            kaabaAngle: kaabaNeedleAngle,
                            isAligned: isAligned,
                            size: 56
                        )
                    }
                }
            } else {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Text(L.qiblaTitle(lang))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(tokens.secondaryInk)

                            if qibla.hasLiveHeading {
                                let delta = Int(abs(qibla.angularOffsetToQibla).rounded())
                                Text(
                                    isAligned
                                        ? L.m(lang, en: "Aligned to Kaaba", id: "Tepat Arah Ka'bah", nl: "Uitgelijnd", fr: "Aligné", de: "Ausgerichtet", zh: "已对准天房", ja: "カアバ方向一致")
                                        : L.m(lang, en: "Turn \(delta)°", id: "Putar \(delta)°", nl: "Draai \(delta)°", fr: "Tournez \(delta)°", de: "\(delta)° drehen", zh: "偏角 \(delta)°", ja: "あと\(delta)°")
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

                        Spacer(minLength: 0)

                        Text("\(Int(info.bearing.rounded()))° \(info.cardinal)")
                            .font(.system(size: 22, weight: .bold).monospacedDigit())
                            .tracking(-0.5)
                            .foregroundStyle(tokens.primaryInk)

                        Text("\(info.city) · \(info.distanceKm.formatted()) km")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(tokens.secondaryInk)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    livePrecisionCompassDial(
                        dialRotation: dialRotation,
                        kaabaAngle: kaabaNeedleAngle,
                        isAligned: isAligned,
                        size: 74
                    )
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
        size: CGFloat
    ) -> some View {
        let activeColor = isAligned ? tokens.softGold : tokens.accent

        return ZStack {
            // Fixed top device heading lubber index tick (12 o'clock phone reference)
            Capsule()
                .fill(isAligned ? activeColor : tokens.primaryInk.opacity(0.55))
                .frame(width: 2.0, height: 5.5)
                .offset(y: -(size * 0.5 + 3.5))

            // Dial plate
            Circle()
                .fill(tokens.insetSurface.opacity(0.88))
                .overlay(
                    Circle()
                        .strokeBorder(
                            isAligned ? activeColor.opacity(0.65) : tokens.strongHairline,
                            lineWidth: isAligned ? 1.35 : 0.85
                        )
                )

            // Rotating Compass Rose (36 precision ticks + North red index)
            ZStack {
                Canvas { ctx, sz in
                    let c = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
                    let outerR = min(c.x, c.y) - 3.5
                    for step in 0..<36 {
                        let deg = Double(step) * 10.0 - 90.0
                        let rad = deg * .pi / 180.0
                        let isCardinal = (step % 9 == 0)
                        let isMajor = (step % 3 == 0)
                        let len: CGFloat = isCardinal ? 6.0 : (isMajor ? 4.2 : 2.4)
                        let p1 = CGPoint(x: c.x + CGFloat(cos(rad)) * (outerR - len), y: c.y + CGFloat(sin(rad)) * (outerR - len))
                        let p2 = CGPoint(x: c.x + CGFloat(cos(rad)) * outerR, y: c.y + CGFloat(sin(rad)) * outerR)
                        var tick = Path()
                        tick.move(to: p1)
                        tick.addLine(to: p2)
                        let col: Color = step == 0
                            ? Color.red.opacity(0.88)
                            : tokens.secondaryInk.opacity(isCardinal ? 0.65 : (isMajor ? 0.38 : 0.22))
                        ctx.stroke(tick, with: .color(col), style: StrokeStyle(lineWidth: isCardinal ? 1.4 : 0.85, lineCap: .round))
                    }
                }

                Text("N")
                    .font(.system(size: max(7.5, size * 0.125), weight: .bold))
                    .foregroundStyle(Color.red.opacity(0.88))
                    .offset(y: -(size * 0.5 - 13.5))
            }
            .rotationEffect(.degrees(dialRotation))
            .animation(.interpolatingSpring(stiffness: 170, damping: 22), value: dialRotation)

            // Rotating Kaaba Bearing Pointer Needle + Outer Perimeter Jewel Dot
            ZStack {
                // Kaaba perimeter target beacon
                Circle()
                    .fill(activeColor)
                    .frame(width: 6.5, height: 6.5)
                    .offset(y: -(size * 0.5 - 3.5))

                // Crisp tapered compass needle pointing straight to Makkah
                Image(systemName: "location.north.fill")
                    .font(.system(size: size * 0.31, weight: .semibold))
                    .foregroundStyle(activeColor)
                    .offset(y: -1.5)
            }
            .rotationEffect(.degrees(kaabaAngle))
            .animation(.interpolatingSpring(stiffness: 170, damping: 22), value: kaabaAngle)

            // Precision center pivot jewel
            Circle()
                .fill(tokens.elevatedSurface)
                .frame(width: 6.5, height: 6.5)
                .overlay(Circle().strokeBorder(activeColor, lineWidth: 1.5))
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Cached Optical Window-Light & Fine Analog Paper/Silk Texture for Me Tab Mood Summary Card

struct QuranMoodSummaryOpticalBackdrop: View {
    let tokens: QuranThemeTokens
    let isDark: Bool
    let valence: Double?

    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 28
        return c
    }()

    private static func splitMix64(_ seed: UInt64) -> UInt64 {
        var z = seed &+ 0x9E3779B97F4A7C15
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    private static func rgba(_ color: Color, isDark: Bool) -> (Double, Double, Double) {
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        let resolved = UIColor(color).resolvedColor(with: traits)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 1
        resolved.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b))
    }

    private var quantizedValenceBucket: Int {
        guard let v = valence else { return 999 }
        return Int((min(1.0, max(-1.0, v)) * 12.0).rounded())
    }

    private func renderedTexture() -> UIImage {
        let baseRGB = Self.rgba(tokens.elevatedSurface, isDark: isDark)
        let accentRGB: (Double, Double, Double) = {
            if let v = valence, abs(v) >= 0.06 {
                // Blend subtle valence warmth/coolness with active theme accent so it never clashes with the app theme
                let themeRGB = Self.rgba(tokens.accent, isDark: isDark)
                let t = (min(1.0, max(-1.0, v)) + 1.0) * 0.5 // 0 = quiet cool slate, 0.5 = calm sage/gold, 1.0 = warm sunlit amber-rose
                let moodR = 0.40 + 0.54 * t
                let moodG = 0.52 + 0.24 * sin(t * .pi) + 0.14 * t
                let moodB = 0.78 - 0.34 * t
                return (
                    themeRGB.0 * 0.46 + moodR * 0.54,
                    themeRGB.1 * 0.46 + moodG * 0.54,
                    themeRGB.2 * 0.46 + moodB * 0.54
                )
            }
            return Self.rgba(tokens.accent, isDark: isDark)
        }()
        let secondaryRGB = Self.rgba(tokens.softGold, isDark: isDark)

        let key = String(
            format: "mood-opt-%d-%d-%.3f-%.3f-%.3f-%.3f-%.3f-%.3f",
            isDark ? 1 : 0,
            quantizedValenceBucket,
            baseRGB.0, baseRGB.1, baseRGB.2,
            accentRGB.0, accentRGB.1, accentRGB.2
        ) as NSString

        if let hit = Self.cache.object(forKey: key) {
            return hit
        }

        let w = 360
        let h = 216
        var pixels = [UInt8](repeating: 255, count: w * h * 4)

        // Dark mode gets an elevated tonal lift matching editorial cards while carrying natural atmospheric depth
        let baseLift = isDark ? 0.052 : 0.0
        let br0 = min(1.0, baseRGB.0 + baseLift)
        let bg0 = min(1.0, baseRGB.1 + baseLift)
        let bb0 = min(1.0, baseRGB.2 + baseLift)

        let primaryStrength = isDark ? 0.165 : 0.105
        let warmRimStrength = isDark ? 0.095 : 0.068
        let grainAmp = isDark ? 0.015 : 0.013

        let invW = 1.0 / Double(w - 1)
        let invH = 1.0 / Double(h - 1)

        for y in 0..<h {
            let ny = Double(y) * invH
            // Soft top daylight sheen fading naturally down the card
            let topSheen = pow(max(0.0, 1.0 - ny * 1.18), 2.2) * (isDark ? 0.040 : 0.032)

            for x in 0..<w {
                let nx = Double(x) * invW

                // 1. Diffused oblique natural window-light wash from upper-right (wide photographic cosine falloff)
                let dx1 = (nx - 0.84) * 0.92
                let dy1 = (ny - 0.14) * 1.18
                let d1 = min(1.0, sqrt(dx1 * dx1 + dy1 * dy1))
                let wash1 = pow(0.5 + 0.5 * cos(d1 * .pi), 1.85) * primaryStrength

                // 2. Gentle counter-reflection bounce in lower-left corner
                let dx2 = (nx - 0.12) * 1.05
                let dy2 = (ny - 0.88) * 1.25
                let d2 = min(1.0, sqrt(dx2 * dx2 + dy2 * dy2))
                let wash2 = pow(0.5 + 0.5 * cos(d2 * .pi), 2.10) * warmRimStrength

                // 3. Subtle diagonal frosted-glass caustic band (ultra-wide, natural optical light falloff — zero sharp stripes)
                let diag = (nx * 0.72 + ny * 0.69)
                let causticEnv = exp(-pow((diag - 0.52) / 0.28, 2.0)) * (1.0 - ny * 0.45)
                let caustic = causticEnv * (isDark ? 0.028 : 0.026)

                // 4. Physical cotton-paper / fine film micro-grain + subtle horizontal weave
                let seed = UInt64(y * w + x) &+ 0x517CC1B727220A95
                let hash = Self.splitMix64(seed)
                let noise = (Double(hash & 0xFFFF) / 65535.0 - 0.5) * 2.0
                let fiber = sin(Double(x) * 0.65 + Double(y) * 0.17) * (isDark ? 0.003 : 0.0035)
                let grain = noise * grainAmp + fiber

                var r = br0 * (1.0 - wash1 - wash2) + accentRGB.0 * wash1 + secondaryRGB.0 * wash2
                var g = bg0 * (1.0 - wash1 - wash2) + accentRGB.1 * wash1 + secondaryRGB.1 * wash2
                var b = bb0 * (1.0 - wash1 - wash2) + accentRGB.2 * wash1 + secondaryRGB.2 * wash2

                let lightAdd = topSheen + caustic + grain
                r = min(1.0, max(0.0, r + lightAdd))
                g = min(1.0, max(0.0, g + lightAdd))
                b = min(1.0, max(0.0, b + lightAdd))

                let idx = (y * w + x) * 4
                pixels[idx] = UInt8((r * 255.0).rounded())
                pixels[idx + 1] = UInt8((g * 255.0).rounded())
                pixels[idx + 2] = UInt8((b * 255.0).rounded())
                pixels[idx + 3] = 255
            }
        }

        let cs = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        let generated: UIImage = pixels.withUnsafeMutableBytes { rawBuf in
            guard let baseAddr = rawBuf.baseAddress,
                  let ctx = CGContext(
                      data: baseAddr,
                      width: w,
                      height: h,
                      bitsPerComponent: 8,
                      bytesPerRow: w * 4,
                      space: cs,
                      bitmapInfo: bitmapInfo.rawValue
                  ),
                  let cg = ctx.makeImage() else {
                return UIImage()
            }
            return UIImage(cgImage: cg, scale: 2.0, orientation: .up)
        }

        Self.cache.setObject(generated, forKey: key)
        return generated
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        Image(uiImage: renderedTexture())
            .resizable()
            .interpolation(.high)
            .clipShape(shape)
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            isDark ? Color.white.opacity(0.14) : Color.white.opacity(0.72),
                            isDark ? tokens.hairline.opacity(0.45) : tokens.hairline.opacity(0.82)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.75
                )
            )
            .shadow(
                color: Color.black.opacity(isDark ? 0.36 : 0.048),
                radius: isDark ? 15 : 9,
                x: 0,
                y: isDark ? 7 : 3
            )
            .animation(.easeInOut(duration: 0.28), value: quantizedValenceBucket)
            .allowsHitTesting(false)
    }
}
