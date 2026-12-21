import SwiftUI

// MARK: - Shared Optical Horizon Math & Astronomical Hilal Helpers (0.0% Continuous CPU)

enum QuranHorizonOptics {
    /// Multi-octave geological fBm elevation using 6 incommensurate harmonics and smooth domain warp.
    static func fbmElevation(u: Double, seed: Double, roughness: Double, crease: Double = 0.0) -> Double {
        let warped = u + 0.07 * sin(u * .pi * 2.0 + seed * 0.73) + 0.03 * cos(u * .pi * 3.17 - seed * 0.41)
        let freqs: [Double] = [1.0, 1.93, 3.71, 7.13, 13.37, 23.89]
        var amp = 1.0
        var sum = 0.0
        var norm = 0.0
        for (idx, f) in freqs.enumerated() {
            let phase = seed * (1.13 + Double(idx) * 0.47) + Double(idx) * 2.17
            let wave = sin(warped * .pi * 2.0 * f + phase)
            let sample: Double
            if crease > 0.0 && idx <= 3 {
                let ridged = 1.0 - abs(wave)
                let sharpened = ridged * ridged
                sample = (1.0 - crease) * wave + crease * (sharpened * 2.0 - 1.0)
            } else {
                sample = wave
            }
            sum += sample * amp
            norm += amp
            amp *= (0.48 * roughness + 0.04)
        }
        return norm > 0 ? (sum / norm) : 0.0
    }

    /// Samples a retina-smooth quadratic-midpoint geological ridge contour spanning `-6 ... w + 6`.
    static func sampleRidgePoints(
        w: CGFloat,
        h: CGFloat,
        baseYFrac: CGFloat,
        amplitudeFrac: CGFloat,
        seed: Double,
        roughness: Double,
        crease: Double = 0.0,
        steps: Int = 104
    ) -> [CGPoint] {
        let startX: CGFloat = -6
        let endX: CGFloat = w + 6
        let span = endX - startX
        var pts: [CGPoint] = []
        pts.reserveCapacity(steps + 1)
        for i in 0...steps {
            let u = Double(i) / Double(steps)
            let x = startX + span * CGFloat(u)
            let elev = fbmElevation(u: u, seed: seed, roughness: roughness, crease: crease)
            let y = h * baseYFrac - CGFloat(elev) * (h * amplitudeFrac)
            pts.append(CGPoint(x: x, y: y))
        }
        return pts
    }

    static func smoothOpenContour(from pts: [CGPoint]) -> Path {
        var path = Path()
        guard let first = pts.first else { return path }
        path.move(to: first)
        if pts.count == 2 {
            path.addLine(to: pts[1])
            return path
        }
        for i in 1..<(pts.count - 1) {
            let mid = CGPoint(
                x: (pts[i].x + pts[i + 1].x) * 0.5,
                y: (pts[i].y + pts[i + 1].y) * 0.5
            )
            path.addQuadCurve(to: mid, control: pts[i])
        }
        if let last = pts.last {
            path.addLine(to: last)
        }
        return path
    }

    static func closedTerrainPolygon(from pts: [CGPoint], w: CGFloat, h: CGFloat) -> Path {
        var path = smoothOpenContour(from: pts)
        path.addLine(to: CGPoint(x: w + 8, y: h + 8))
        path.addLine(to: CGPoint(x: -8, y: h + 8))
        path.closeSubpath()
        return path
    }

    /// Renders an astronomically thin young Hilal crescent with soft earthshine disc & optical sky halo.
    static func drawAstronomicalHilal(
        ctx: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        tiltRadians: CGFloat = -0.52,
        litColor: Color,
        earthshineOpacity: Double = 0.04,
        haloOpacity: Double = 0.24
    ) {
        // 1. Wide optical atmospheric glow
        let haloR = radius * 3.4
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - haloR, y: center.y - haloR, width: haloR * 2, height: haloR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    litColor.opacity(haloOpacity),
                    litColor.opacity(haloOpacity * 0.28),
                    .clear
                ]),
                center: center,
                startRadius: radius * 0.3,
                endRadius: haloR
            )
        )

        // 2. Faint earthshine disc (unlit side gently illuminated by Earth-reflected light)
        let moonRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        ctx.fill(Path(ellipseIn: moonRect), with: .color(litColor.opacity(earthshineOpacity)))

        // 3. Crisp razor-fine crescent via isolated destinationOut cutout (zero arc self-intersection glitches)
        ctx.drawLayer { layer in
            layer.fill(Path(ellipseIn: moonRect), with: .color(litColor))
            let innerR = radius * 0.94
            let offsetDist = radius * 0.25
            let innerCenter = CGPoint(
                x: center.x - cos(tiltRadians) * offsetDist,
                y: center.y - sin(tiltRadians) * offsetDist
            )
            let cutRect = CGRect(
                x: innerCenter.x - innerR,
                y: innerCenter.y - innerR,
                width: innerR * 2,
                height: innerR * 2
            )
            layer.blendMode = .destinationOut
            layer.fill(Path(ellipseIn: cutRect), with: .color(.black))
        }
    }

    /// Pinpoint astronomical starfield (ultra-fine 0.5–1.05pt specks; never cartoonish dots).
    static func drawPinpointStars(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        seed: Double,
        color: Color,
        count: Int = 16,
        maxYFrac: CGFloat = 0.44,
        baseAlpha: Double = 0.65,
        timePhase: Double? = nil
    ) {
        for i in 0..<count {
            let fi = Double(i)
            let ux = fmod(0.07 + fi * 0.6180339887 + seed * 0.041, 0.88)
            let uy = fmod(0.09 + fi * 0.3819660113 + seed * 0.067, Double(maxYFrac - 0.06))
            let x = w * CGFloat(0.05 + ux)
            let y = h * CGFloat(0.05 + uy)
            let isBright = (i % 6 == 0)
            let r: CGFloat = isBright ? 1.02 : (i % 3 == 0 ? 0.72 : 0.52)
            let twinkle: Double = {
                guard let t = timePhase else { return 1.0 }
                return 0.62 + 0.38 * (0.5 + 0.5 * sin(t * 0.85 + fi * 2.13 + seed))
            }()
            let alpha = baseAlpha * (isBright ? 0.92 : (i % 2 == 0 ? 0.55 : 0.34)) * twinkle

            if isBright {
                let hr = r * 3.6
                ctx.fill(
                    Path(ellipseIn: CGRect(x: x - hr, y: y - hr, width: hr * 2, height: hr * 2)),
                    with: .radialGradient(
                        Gradient(colors: [color.opacity(alpha * 0.42), .clear]),
                        center: CGPoint(x: x, y: y),
                        startRadius: 0.2,
                        endRadius: hr
                    )
                )
            }
            ctx.fill(
                Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                with: .color(color.opacity(alpha))
            )
        }
    }
}

// MARK: - 11 Calibrated Photographic Horizon Biomes Covering All 114 Surahs
// Zero cartoon trees, zero M-birds, zero pill clouds, zero straight rain dashes.
// Every landscape is painted once on GPU using multi-octave fBm geological contours, blurred atmospheric mist veils,
// volumetric slope shading, and horizon rim-light scatter.

private enum SurahHorizonBiome: Sendable {
    case goldenDawnValleys
    case mistyPastureHighlands
    case amberTerraceHills
    case twilightAlpinePeaks
    case sculptedDesertErgs
    case tranquilSeaHorizon
    case twinSeasConfluence
    case emeraldRiverEstuary
    case silverRainMistValley
    case fajrGorgeAndLight
    case nocturneMirrorLake
}

private struct SurahHorizonPalette: Sendable {
    let skyZenith: Color
    let skyMid: Color
    let horizonGlow: Color
    let farRidge: Color
    let nearRidge: Color
    let waterOrMist: Color
}

private struct SurahHorizonSpec: Sendable {
    let biome: SurahHorizonBiome
    let light: SurahHorizonPalette
    let dark: SurahHorizonPalette

    static func spec(for surahNumber: Int) -> SurahHorizonSpec {
        let n = max(1, min(114, surahNumber))
        switch n {
        case 1, 48, 62, 94, 110:
            // Golden dawn light rising behind serene misty sage valleys
            return .init(
                biome: .goldenDawnValleys,
                light: .init(
                    skyZenith: Color(red: 0.87, green: 0.90, blue: 0.88),
                    skyMid: Color(red: 0.95, green: 0.90, blue: 0.78),
                    horizonGlow: Color(red: 0.98, green: 0.84, blue: 0.56),
                    farRidge: Color(red: 0.56, green: 0.67, blue: 0.60),
                    nearRidge: Color(red: 0.30, green: 0.45, blue: 0.38),
                    waterOrMist: Color(red: 0.96, green: 0.92, blue: 0.82)
                ),
                dark: .init(
                    skyZenith: Color(red: 0.08, green: 0.14, blue: 0.19),
                    skyMid: Color(red: 0.16, green: 0.24, blue: 0.26),
                    horizonGlow: Color(red: 0.80, green: 0.58, blue: 0.30),
                    farRidge: Color(red: 0.16, green: 0.27, blue: 0.25),
                    nearRidge: Color(red: 0.09, green: 0.18, blue: 0.16),
                    waterOrMist: Color(red: 0.58, green: 0.64, blue: 0.54)
                )
            )

        case 2, 4, 6, 33, 49, 58, 60, 65, 66, 87:
            // Layered eucalyptus-emerald morning pastures with atmospheric valley mist
            return .init(
                biome: .mistyPastureHighlands,
                light: .init(
                    skyZenith: Color(red: 0.84, green: 0.91, blue: 0.89),
                    skyMid: Color(red: 0.91, green: 0.94, blue: 0.89),
                    horizonGlow: Color(red: 0.97, green: 0.91, blue: 0.76),
                    farRidge: Color(red: 0.52, green: 0.67, blue: 0.59),
                    nearRidge: Color(red: 0.27, green: 0.46, blue: 0.36),
                    waterOrMist: Color(red: 0.93, green: 0.96, blue: 0.92)
                ),
                dark: .init(
                    skyZenith: Color(red: 0.07, green: 0.14, blue: 0.14),
                    skyMid: Color(red: 0.12, green: 0.22, blue: 0.20),
                    horizonGlow: Color(red: 0.56, green: 0.64, blue: 0.44),
                    farRidge: Color(red: 0.14, green: 0.28, blue: 0.23),
                    nearRidge: Color(red: 0.08, green: 0.19, blue: 0.15),
                    waterOrMist: Color(red: 0.44, green: 0.58, blue: 0.50)
                )
            )

        case 14, 16, 31, 56, 69, 80, 95:
            // Warm golden-hour olive & honey-ochre rolling hills
            return .init(
                biome: .amberTerraceHills,
                light: .init(
                    skyZenith: Color(red: 0.92, green: 0.90, blue: 0.82),
                    skyMid: Color(red: 0.96, green: 0.89, blue: 0.73),
                    horizonGlow: Color(red: 0.95, green: 0.77, blue: 0.46),
                    farRidge: Color(red: 0.58, green: 0.63, blue: 0.48),
                    nearRidge: Color(red: 0.35, green: 0.44, blue: 0.28),
                    waterOrMist: Color(red: 0.97, green: 0.91, blue: 0.78)
                ),
                dark: .init(
                    skyZenith: Color(red: 0.12, green: 0.14, blue: 0.11),
                    skyMid: Color(red: 0.21, green: 0.20, blue: 0.14),
                    horizonGlow: Color(red: 0.82, green: 0.58, blue: 0.26),
                    farRidge: Color(red: 0.22, green: 0.26, blue: 0.17),
                    nearRidge: Color(red: 0.13, green: 0.17, blue: 0.11),
                    waterOrMist: Color(red: 0.62, green: 0.52, blue: 0.34)
                )
            )

        case 7, 15, 38, 50, 52, 57, 59, 61, 78, 90, 99, 105:
            // Four-tier folded geological mountain ridges receding into slate & rose-amber haze
            return .init(
                biome: .twilightAlpinePeaks,
                light: .init(
                    skyZenith: Color(red: 0.82, green: 0.87, blue: 0.93),
                    skyMid: Color(red: 0.92, green: 0.88, blue: 0.86),
                    horizonGlow: Color(red: 0.95, green: 0.80, blue: 0.66),
                    farRidge: Color(red: 0.53, green: 0.60, blue: 0.70),
                    nearRidge: Color(red: 0.28, green: 0.35, blue: 0.46),
                    waterOrMist: Color(red: 0.91, green: 0.92, blue: 0.95)
                ),
                dark: .init(
                    skyZenith: Color(red: 0.08, green: 0.11, blue: 0.19),
                    skyMid: Color(red: 0.16, green: 0.18, blue: 0.27),
                    horizonGlow: Color(red: 0.74, green: 0.50, blue: 0.38),
                    farRidge: Color(red: 0.19, green: 0.24, blue: 0.34),
                    nearRidge: Color(red: 0.10, green: 0.14, blue: 0.22),
                    waterOrMist: Color(red: 0.46, green: 0.52, blue: 0.64)
                )
            )

        case 9, 22, 27, 46, 51, 88, 91, 93, 100, 101, 102, 103, 104, 106, 111:
            // Wind-sculpted Sahara/Arabian erg dunes with warm sunlit windward & cool umber slip-faces
            return .init(
                biome: .sculptedDesertErgs,
                light: .init(
                    skyZenith: Color(red: 0.93, green: 0.89, blue: 0.81),
                    skyMid: Color(red: 0.97, green: 0.88, blue: 0.72),
                    horizonGlow: Color(red: 0.98, green: 0.81, blue: 0.54),
                    farRidge: Color(red: 0.79, green: 0.64, blue: 0.46),
                    nearRidge: Color(red: 0.58, green: 0.41, blue: 0.26),
                    waterOrMist: Color(red: 0.98, green: 0.90, blue: 0.74)
                ),
                dark: .init(
                    skyZenith: Color(red: 0.14, green: 0.10, blue: 0.10),
                    skyMid: Color(red: 0.24, green: 0.16, blue: 0.13),
                    horizonGlow: Color(red: 0.84, green: 0.54, blue: 0.26),
                    farRidge: Color(red: 0.38, green: 0.26, blue: 0.17),
                    nearRidge: Color(red: 0.22, green: 0.14, blue: 0.10),
                    waterOrMist: Color(red: 0.70, green: 0.50, blue: 0.32)
                )
            )

        case 10, 11, 25, 26, 28, 30, 42, 71, 81:
            // Calm Sugimoto open-sea horizon with Fresnel reflections & misty distant headland
            return .init(
                biome: .tranquilSeaHorizon,
                light: .init(
                    skyZenith: Color(red: 0.82, green: 0.89, blue: 0.95),
                    skyMid: Color(red: 0.90, green: 0.93, blue: 0.96),
                    horizonGlow: Color(red: 0.96, green: 0.91, blue: 0.82),
                    farRidge: Color(red: 0.54, green: 0.66, blue: 0.76),
                    nearRidge: Color(red: 0.22, green: 0.40, blue: 0.54),
                    waterOrMist: Color(red: 0.40, green: 0.58, blue: 0.70)
                ),
                dark: .init(
                    skyZenith: Color(red: 0.06, green: 0.11, blue: 0.19),
                    skyMid: Color(red: 0.11, green: 0.19, blue: 0.28),
                    horizonGlow: Color(red: 0.52, green: 0.66, blue: 0.78),
                    farRidge: Color(red: 0.13, green: 0.23, blue: 0.34),
                    nearRidge: Color(red: 0.07, green: 0.16, blue: 0.26),
                    waterOrMist: Color(red: 0.18, green: 0.34, blue: 0.48)
                )
            )

        case 55:
            // Ar-Rahman: Optical confluence of turquoise jade & warm coral-rose twin seas
            return .init(
                biome: .twinSeasConfluence,
                light: .init(
                    skyZenith: Color(red: 0.84, green: 0.92, blue: 0.92),
                    skyMid: Color(red: 0.94, green: 0.91, blue: 0.89),
                    horizonGlow: Color(red: 0.96, green: 0.82, blue: 0.76),
                    farRidge: Color(red: 0.32, green: 0.60, blue: 0.62),
                    nearRidge: Color(red: 0.74, green: 0.46, blue: 0.44),
                    waterOrMist: Color(red: 0.88, green: 0.93, blue: 0.92)
                ),
                dark: .init(
                    skyZenith: Color(red: 0.07, green: 0.14, blue: 0.20),
                    skyMid: Color(red: 0.13, green: 0.22, blue: 0.27),
                    horizonGlow: Color(red: 0.76, green: 0.50, blue: 0.46),
                    farRidge: Color(red: 0.13, green: 0.38, blue: 0.42),
                    nearRidge: Color(red: 0.46, green: 0.26, blue: 0.28),
                    waterOrMist: Color(red: 0.36, green: 0.58, blue: 0.60)
                )
            )

        case 5, 19, 34, 47, 76, 107, 108:
            // Mirror-calm turquoise estuary nestled between misted jade banks
            return .init(
                biome: .emeraldRiverEstuary,
                light: .init(
                    skyZenith: Color(red: 0.82, green: 0.91, blue: 0.90),
                    skyMid: Color(red: 0.92, green: 0.95, blue: 0.91),
                    horizonGlow: Color(red: 0.97, green: 0.90, blue: 0.76),
                    farRidge: Color(red: 0.46, green: 0.64, blue: 0.59),
                    nearRidge: Color(red: 0.20, green: 0.42, blue: 0.38),
                    waterOrMist: Color(red: 0.34, green: 0.60, blue: 0.62)
                ),
                dark: .init(
                    skyZenith: Color(red: 0.06, green: 0.13, blue: 0.17),
                    skyMid: Color(red: 0.10, green: 0.21, blue: 0.24),
                    horizonGlow: Color(red: 0.46, green: 0.68, blue: 0.66),
                    farRidge: Color(red: 0.12, green: 0.27, blue: 0.26),
                    nearRidge: Color(red: 0.07, green: 0.18, blue: 0.18),
                    waterOrMist: Color(red: 0.18, green: 0.42, blue: 0.44)
                )
            )

        case 8, 13, 29, 35, 43, 44, 45, 77:
            // Diffused silver-slate cloud veils above rain-misted teal valleys
            return .init(
                biome: .silverRainMistValley,
                light: .init(
                    skyZenith: Color(red: 0.81, green: 0.85, blue: 0.89),
                    skyMid: Color(red: 0.88, green: 0.90, blue: 0.92),
                    horizonGlow: Color(red: 0.95, green: 0.95, blue: 0.93),
                    farRidge: Color(red: 0.48, green: 0.58, blue: 0.62),
                    nearRidge: Color(red: 0.26, green: 0.38, blue: 0.40),
                    waterOrMist: Color(red: 0.86, green: 0.90, blue: 0.91)
                ),
                dark: .init(
                    skyZenith: Color(red: 0.08, green: 0.12, blue: 0.17),
                    skyMid: Color(red: 0.14, green: 0.19, blue: 0.25),
                    horizonGlow: Color(red: 0.46, green: 0.58, blue: 0.68),
                    farRidge: Color(red: 0.16, green: 0.24, blue: 0.29),
                    nearRidge: Color(red: 0.09, green: 0.16, blue: 0.20),
                    waterOrMist: Color(red: 0.38, green: 0.48, blue: 0.56)
                )
            )

        case 18, 20, 24, 63, 64, 72, 83, 89, 96, 109, 112, 113, 114:
            // Rose-ivory Fajr daybreak diffusing through misty blue-emerald highland gorges
            let isAnNur = (n == 24)
            return .init(
                biome: .fajrGorgeAndLight,
                light: .init(
                    skyZenith: isAnNur ? Color(red: 0.93, green: 0.92, blue: 0.86) : Color(red: 0.86, green: 0.87, blue: 0.92),
                    skyMid: isAnNur ? Color(red: 0.98, green: 0.93, blue: 0.82) : Color(red: 0.95, green: 0.89, blue: 0.85),
                    horizonGlow: isAnNur ? Color(red: 1.00, green: 0.90, blue: 0.64) : Color(red: 0.97, green: 0.82, blue: 0.64),
                    farRidge: Color(red: 0.50, green: 0.60, blue: 0.64),
                    nearRidge: Color(red: 0.26, green: 0.38, blue: 0.42),
                    waterOrMist: isAnNur ? Color(red: 0.99, green: 0.96, blue: 0.88) : Color(red: 0.96, green: 0.92, blue: 0.88)
                ),
                dark: .init(
                    skyZenith: Color(red: 0.09, green: 0.11, blue: 0.20),
                    skyMid: isAnNur ? Color(red: 0.22, green: 0.20, blue: 0.22) : Color(red: 0.18, green: 0.18, blue: 0.26),
                    horizonGlow: isAnNur ? Color(red: 0.96, green: 0.78, blue: 0.44) : Color(red: 0.84, green: 0.60, blue: 0.42),
                    farRidge: Color(red: 0.16, green: 0.23, blue: 0.29),
                    nearRidge: Color(red: 0.09, green: 0.15, blue: 0.19),
                    waterOrMist: Color(red: 0.64, green: 0.56, blue: 0.46)
                )
            )

        default:
            // Nocturnal / cosmic Surahs: deep velvet sky, pinpoint starfield, razor-thin Hilal & mirror lake
            return .init(
                biome: .nocturneMirrorLake,
                light: .init(
                    skyZenith: Color(red: 0.80, green: 0.85, blue: 0.93),
                    skyMid: Color(red: 0.87, green: 0.90, blue: 0.96),
                    horizonGlow: Color(red: 0.95, green: 0.90, blue: 0.80),
                    farRidge: Color(red: 0.47, green: 0.56, blue: 0.70),
                    nearRidge: Color(red: 0.24, green: 0.32, blue: 0.48),
                    waterOrMist: Color(red: 0.34, green: 0.44, blue: 0.60)
                ),
                dark: .init(
                    skyZenith: Color(red: 0.05, green: 0.08, blue: 0.17),
                    skyMid: Color(red: 0.09, green: 0.14, blue: 0.26),
                    horizonGlow: Color(red: 0.58, green: 0.66, blue: 0.80),
                    farRidge: Color(red: 0.12, green: 0.18, blue: 0.30),
                    nearRidge: Color(red: 0.06, green: 0.10, blue: 0.19),
                    waterOrMist: Color(red: 0.15, green: 0.23, blue: 0.38)
                )
            )
        }
    }
}

struct QuranSurahAtmosphereBackground: View {
    let surahNumber: Int
    let isDark: Bool
    let isPaused: Bool
    let tokens: QuranThemeTokens

    @State private var breatheGlow: Bool = false

    var body: some View {
        let clampedNum = max(1, min(114, surahNumber))
        let spec = SurahHorizonSpec.spec(for: clampedNum)
        let palette = isDark ? spec.dark : spec.light
        let seed = Double(clampedNum) * 1.6180339887
        let sunU = 0.62 + fmod(seed * 0.073, 0.20)

        ZStack {
            // 1. Static Fine-Art Photographic Horizon Landscape (Rendered Once on GPU — 0.0% Continuous CPU!)
            Canvas { ctx, sz in
                drawHorizonLandscape(
                    spec: spec,
                    palette: palette,
                    surahNumber: clampedNum,
                    ctx: &ctx,
                    size: sz,
                    seed: seed,
                    sunU: sunU,
                    isDark: isDark
                )
            }

            // 2. Whisper-Subtle CoreAnimation Horizon Light Breath (0.0% App CPU)
            GeometryReader { geo in
                let gx = geo.size.width * CGFloat(sunU)
                let gy = geo.size.height * 0.44
                let r = max(geo.size.width * 0.56, geo.size.height * 1.1)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                palette.horizonGlow.opacity(isDark ? 0.14 : 0.18),
                                palette.skyMid.opacity(isDark ? 0.05 : 0.07),
                                .clear
                            ],
                            center: .center,
                            startRadius: 2,
                            endRadius: r * 0.5
                        )
                    )
                    .frame(width: r, height: r)
                    .position(x: gx, y: gy)
                    .scaleEffect(breatheGlow ? 1.07 : 0.96)
                    .opacity(breatheGlow ? 0.92 : 0.58)
            }

            // 3. Delicate Leading-Edge Ink Cradle (Never a Chalky Full-Card Wash!)
            LinearGradient(
                stops: [
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.24 : 0.28), location: 0.0),
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.12 : 0.14), location: 0.44),
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.03 : 0.04), location: 1.0)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !isPaused else { return }
            withAnimation(.easeInOut(duration: 8.0).repeatForever(autoreverses: true)) {
                breatheGlow = true
            }
        }
    }

    // MARK: - Optical Atmospheric & Volumetric Terrain Primitives

    private func drawSkyAndAtmosphericScatter(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        p: SurahHorizonPalette,
        sunU: Double,
        horizonYFrac: CGFloat,
        seed: Double,
        isDark: Bool,
        cloudVeilStrength: Double = 0.0,
        bloomBoost: Double = 1.0
    ) {
        // Multi-stop vertical Rayleigh atmospheric sky gradient
        ctx.fill(
            Path(CGRect(x: 0, y: 0, width: w, height: h)),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: p.skyZenith.opacity(isDark ? 0.92 : 0.88), location: 0.0),
                    .init(color: p.skyMid.opacity(isDark ? 0.86 : 0.82), location: Double(horizonYFrac * 0.78)),
                    .init(color: p.horizonGlow.opacity(isDark ? 0.56 : 0.62), location: Double(horizonYFrac + 0.05)),
                    .init(color: p.farRidge.opacity(isDark ? 0.48 : 0.40), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: 0),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // Optical blurred horizon glow & atmospheric cloud veil strata
        ctx.drawLayer { layer in
            layer.addFilter(.blur(radius: 18))
            let cx = w * CGFloat(sunU)
            let cy = h * (horizonYFrac - 0.02)
            let rx = w * 0.36
            let ry = h * 0.44
            layer.fill(
                Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2)),
                with: .radialGradient(
                    Gradient(colors: [
                        p.horizonGlow.opacity((isDark ? 0.46 : 0.56) * bloomBoost),
                        p.horizonGlow.opacity((isDark ? 0.16 : 0.22) * bloomBoost),
                        .clear
                    ]),
                    center: CGPoint(x: cx, y: cy),
                    startRadius: 2,
                    endRadius: max(rx, ry)
                )
            )

            if cloudVeilStrength > 0.01 {
                for idx in 0..<3 {
                    let cyStrata = h * (0.14 + CGFloat(idx) * 0.11 + CGFloat(fmod(seed * 0.03 * Double(idx + 1), 0.05)))
                    let cw = w * CGFloat(0.42 + Double(idx % 2) * 0.18)
                    let cxStrata = w * CGFloat(fmod(0.22 + Double(idx) * 0.31 + seed * 0.05, 0.78))
                    let ch = h * (0.09 + CGFloat(idx == 1 ? 0.03 : 0.0))
                    layer.fill(
                        Path(ellipseIn: CGRect(x: cxStrata - cw * 0.5, y: cyStrata - ch * 0.5, width: cw, height: ch)),
                        with: .color((isDark ? p.waterOrMist : Color.white).opacity(cloudVeilStrength * (0.55 - Double(idx) * 0.12)))
                    )
                }
            }
        }
    }

    private func drawVolumetricRidge(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        baseYFrac: CGFloat,
        amplitudeFrac: CGFloat,
        seed: Double,
        roughness: Double,
        crease: Double,
        crestColor: Color,
        baseColor: Color,
        rimColor: Color,
        rimAlpha: Double,
        sunU: Double,
        mistColor: Color? = nil,
        mistAlpha: Double = 0.0
    ) {
        let pts = QuranHorizonOptics.sampleRidgePoints(
            w: w,
            h: h,
            baseYFrac: baseYFrac,
            amplitudeFrac: amplitudeFrac,
            seed: seed,
            roughness: roughness,
            crease: crease
        )
        let polygon = QuranHorizonOptics.closedTerrainPolygon(from: pts, w: w, h: h)
        let topY = pts.map(\.y).min() ?? (h * baseYFrac)

        ctx.fill(
            polygon,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: crestColor, location: 0.0),
                    .init(color: baseColor, location: 1.0)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: topY),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // Subtle 0.65pt horizon-lit atmospheric rim edge strongest near sunU
        if rimAlpha > 0.01 {
            let contour = QuranHorizonOptics.smoothOpenContour(from: pts)
            ctx.stroke(
                contour,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: rimColor.opacity(rimAlpha * 0.08), location: 0.0),
                        .init(color: rimColor.opacity(rimAlpha * 0.85), location: min(0.95, max(0.05, sunU))),
                        .init(color: rimColor.opacity(rimAlpha * 0.16), location: 1.0)
                    ]),
                    startPoint: CGPoint(x: 0, y: topY),
                    endPoint: CGPoint(x: w, y: topY)
                ),
                style: StrokeStyle(lineWidth: 0.65, lineCap: .round)
            )
        }

        // Soft valley mist veil laid over the base before the next closer ridge rises
        if let mistColor, mistAlpha > 0.01 {
            let mistTop = h * (baseYFrac - 0.02)
            let mistBottom = min(h, mistTop + h * 0.24)
            ctx.fill(
                Path(CGRect(x: 0, y: mistTop, width: w, height: mistBottom - mistTop)),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: mistColor.opacity(mistAlpha), location: 0.52),
                        .init(color: .clear, location: 1.0)
                    ]),
                    startPoint: CGPoint(x: w * 0.5, y: mistTop),
                    endPoint: CGPoint(x: w * 0.5, y: mistBottom)
                )
            )
        }
    }

    private func drawCalmWaterPlane(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        horizonYFrac: CGFloat,
        p: SurahHorizonPalette,
        sunU: Double,
        isDark: Bool,
        reflectMoon: Bool = false
    ) {
        let wy = h * horizonYFrac
        let wh = h - wy + 2
        ctx.fill(
            Path(CGRect(x: 0, y: wy, width: w, height: wh)),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: p.horizonGlow.opacity(isDark ? 0.34 : 0.42), location: 0.0),
                    .init(color: p.waterOrMist.opacity(isDark ? 0.52 : 0.46), location: 0.36),
                    .init(color: p.nearRidge.opacity(isDark ? 0.72 : 0.58), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: wy),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // Crisp diffused horizon line
        ctx.drawLayer { layer in
            layer.addFilter(.blur(radius: 1.6))
            var horizonLine = Path()
            horizonLine.move(to: CGPoint(x: 0, y: wy))
            horizonLine.addLine(to: CGPoint(x: w, y: wy))
            layer.stroke(horizonLine, with: .color(p.horizonGlow.opacity(isDark ? 0.30 : 0.44)), lineWidth: 1.0)
        }

        // Soft optical reflection column & perspective-tapered micro-shimmer glints
        let gx = w * CGFloat(sunU)
        ctx.drawLayer { layer in
            layer.addFilter(.blur(radius: 8))
            var col = Path()
            col.move(to: CGPoint(x: gx - w * 0.06, y: wy))
            col.addLine(to: CGPoint(x: gx + w * 0.06, y: wy))
            col.addLine(to: CGPoint(x: gx + w * 0.16, y: h + 4))
            col.addLine(to: CGPoint(x: gx - w * 0.16, y: h + 4))
            col.closeSubpath()
            layer.fill(
                col,
                with: .linearGradient(
                    Gradient(colors: [
                        p.horizonGlow.opacity(reflectMoon ? 0.24 : 0.34),
                        p.horizonGlow.opacity(0.06),
                        .clear
                    ]),
                    startPoint: CGPoint(x: gx, y: wy),
                    endPoint: CGPoint(x: gx, y: h)
                )
            )
        }

        let glintCount = 7
        for i in 0..<glintCount {
            let t = Double(i) / Double(glintCount - 1)
            let sy = wy + wh * CGFloat(0.08 + t * t * 0.78)
            let halfW = w * CGFloat(0.025 + t * 0.065) * CGFloat(0.75 + 0.25 * sin(Double(i) * 2.4))
            let alpha = (isDark ? 0.18 : 0.28) * (1.0 - t * 0.55)
            let shift = CGFloat(sin(Double(i) * 1.9)) * halfW * 0.4
            ctx.fill(
                Path(ellipseIn: CGRect(x: gx + shift - halfW, y: sy, width: halfW * 2, height: CGFloat(0.8 + t * 0.9))),
                with: .color(Color.white.opacity(alpha))
            )
        }
    }

    // MARK: - Biome Orchestrator

    private func drawHorizonLandscape(
        spec: SurahHorizonSpec,
        palette p: SurahHorizonPalette,
        surahNumber: Int,
        ctx: inout GraphicsContext,
        size: CGSize,
        seed: Double,
        sunU: Double,
        isDark: Bool
    ) {
        let w = size.width
        let h = size.height
        guard w > 16, h > 16 else { return }

        switch spec.biome {
        case .goldenDawnValleys:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.52, seed: seed, isDark: isDark, cloudVeilStrength: 0.20, bloomBoost: 1.15)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.56, amplitudeFrac: 0.075, seed: seed, roughness: 0.72, crease: 0.18, crestColor: p.farRidge.opacity(0.42), baseColor: p.farRidge.opacity(0.18), rimColor: p.horizonGlow, rimAlpha: 0.36, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.10 : 0.28)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.67, amplitudeFrac: 0.070, seed: seed + 2.3, roughness: 0.68, crease: 0.12, crestColor: p.farRidge.opacity(0.62), baseColor: p.nearRidge.opacity(0.34), rimColor: p.horizonGlow, rimAlpha: 0.30, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.09 : 0.24)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.79, amplitudeFrac: 0.062, seed: seed + 4.7, roughness: 0.62, crease: 0.08, crestColor: p.nearRidge.opacity(0.56), baseColor: p.nearRidge.opacity(0.46), rimColor: p.horizonGlow, rimAlpha: 0.22, sunU: sunU)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.90, amplitudeFrac: 0.045, seed: seed + 6.9, roughness: 0.55, crease: 0.0, crestColor: p.nearRidge.opacity(0.72), baseColor: p.nearRidge.opacity(0.62), rimColor: p.horizonGlow, rimAlpha: 0.14, sunU: sunU)

        case .mistyPastureHighlands:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.50, seed: seed, isDark: isDark, cloudVeilStrength: 0.24)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.55, amplitudeFrac: 0.075, seed: seed, roughness: 0.66, crease: 0.08, crestColor: p.farRidge.opacity(0.38), baseColor: p.farRidge.opacity(0.16), rimColor: p.horizonGlow, rimAlpha: 0.28, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.11 : 0.30)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.68, amplitudeFrac: 0.068, seed: seed + 3.1, roughness: 0.62, crease: 0.06, crestColor: p.farRidge.opacity(0.58), baseColor: p.nearRidge.opacity(0.32), rimColor: p.horizonGlow, rimAlpha: 0.26, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.08 : 0.22)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.84, amplitudeFrac: 0.055, seed: seed + 5.8, roughness: 0.58, crease: 0.0, crestColor: p.nearRidge.opacity(0.64), baseColor: p.nearRidge.opacity(0.52), rimColor: p.horizonGlow, rimAlpha: 0.18, sunU: sunU)

        case .amberTerraceHills:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.50, seed: seed, isDark: isDark, cloudVeilStrength: 0.18, bloomBoost: 1.12)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.54, amplitudeFrac: 0.072, seed: seed, roughness: 0.65, crease: 0.10, crestColor: p.farRidge.opacity(0.40), baseColor: p.farRidge.opacity(0.20), rimColor: p.horizonGlow, rimAlpha: 0.34, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.10 : 0.26)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.67, amplitudeFrac: 0.066, seed: seed + 2.7, roughness: 0.60, crease: 0.06, crestColor: p.farRidge.opacity(0.62), baseColor: p.nearRidge.opacity(0.38), rimColor: p.horizonGlow, rimAlpha: 0.32, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.08 : 0.20)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.83, amplitudeFrac: 0.058, seed: seed + 5.3, roughness: 0.56, crease: 0.0, crestColor: p.nearRidge.opacity(0.68), baseColor: p.nearRidge.opacity(0.56), rimColor: p.horizonGlow, rimAlpha: 0.24, sunU: sunU)

        case .twilightAlpinePeaks:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.48, seed: seed, isDark: isDark, cloudVeilStrength: 0.18)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.54, amplitudeFrac: 0.125, seed: seed, roughness: 0.88, crease: 0.56, crestColor: p.farRidge.opacity(0.46), baseColor: p.farRidge.opacity(0.20), rimColor: p.horizonGlow, rimAlpha: 0.42, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.10 : 0.28)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.65, amplitudeFrac: 0.112, seed: seed + 2.9, roughness: 0.84, crease: 0.48, crestColor: p.farRidge.opacity(0.66), baseColor: p.nearRidge.opacity(0.36), rimColor: p.horizonGlow, rimAlpha: 0.34, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.09 : 0.22)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.78, amplitudeFrac: 0.092, seed: seed + 6.1, roughness: 0.78, crease: 0.38, crestColor: p.nearRidge.opacity(0.64), baseColor: p.nearRidge.opacity(0.52), rimColor: p.horizonGlow, rimAlpha: 0.26, sunU: sunU)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.90, amplitudeFrac: 0.058, seed: seed + 8.5, roughness: 0.70, crease: 0.24, crestColor: p.nearRidge.opacity(0.76), baseColor: p.nearRidge.opacity(0.68), rimColor: p.horizonGlow, rimAlpha: 0.16, sunU: sunU)

        case .sculptedDesertErgs:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.48, seed: seed, isDark: isDark, cloudVeilStrength: 0.10, bloomBoost: 1.10)
            // Three sweeping low-frequency dune crests with sharp windward-sunlit vs cool leeward slip-face contrast
            let duneLayers: [(y: CGFloat, amp: CGFloat, sOff: Double, litA: Double, shdA: Double)] = [
                (0.54, 0.088, 0.0, 0.48, 0.30),
                (0.68, 0.095, 2.4, 0.68, 0.46),
                (0.84, 0.072, 4.9, 0.80, 0.62)
            ]
            for (idx, d) in duneLayers.enumerated() {
                let pts = QuranHorizonOptics.sampleRidgePoints(w: w, h: h, baseYFrac: d.y, amplitudeFrac: d.amp, seed: seed + d.sOff, roughness: 0.26, crease: 0.28, steps: 96)
                let poly = QuranHorizonOptics.closedTerrainPolygon(from: pts, w: w, h: h)
                let topY = pts.map(\.y).min() ?? (h * d.y)
                let litTone = idx == 0 ? p.horizonGlow : p.farRidge
                let shadowTone = p.nearRidge
                // Horizontal asymmetric sunlight-to-shadow slope shading across the dune sweep
                ctx.fill(
                    poly,
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: shadowTone.opacity(d.shdA), location: 0.0),
                            .init(color: shadowTone.opacity(d.shdA * 0.72), location: 0.34),
                            .init(color: litTone.opacity(d.litA), location: min(0.95, max(0.38, sunU))),
                            .init(color: litTone.opacity(d.litA * 0.85), location: 1.0)
                        ]),
                        startPoint: CGPoint(x: 0, y: topY),
                        endPoint: CGPoint(x: w, y: h)
                    )
                )
                // Crisp sunlit crest rim highlight
                ctx.stroke(
                    QuranHorizonOptics.smoothOpenContour(from: pts),
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: p.horizonGlow.opacity(0.08), location: 0.0),
                            .init(color: p.horizonGlow.opacity(isDark ? 0.38 : 0.56), location: min(0.95, max(0.25, sunU))),
                            .init(color: p.horizonGlow.opacity(0.18), location: 1.0)
                        ]),
                        startPoint: CGPoint(x: 0, y: topY),
                        endPoint: CGPoint(x: w, y: topY)
                    ),
                    style: StrokeStyle(lineWidth: 0.8, lineCap: .round)
                )
            }

        case .tranquilSeaHorizon:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.54, seed: seed, isDark: isDark, cloudVeilStrength: 0.20)
            // Soft distant coastal headland fading into haze
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.52, amplitudeFrac: 0.036, seed: seed, roughness: 0.52, crease: 0.06, crestColor: p.farRidge.opacity(0.34), baseColor: p.farRidge.opacity(0.12), rimColor: p.horizonGlow, rimAlpha: 0.20, sunU: sunU)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.54, p: p, sunU: sunU, isDark: isDark)

        case .twinSeasConfluence:
            // Ar-Rahman: Optical blending of turquoise jade sea and warm coral-amber sea beneath a pearl-rose horizon
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: 0.50, horizonYFrac: 0.52, seed: seed, isDark: isDark, cloudVeilStrength: 0.22)
            let wy = h * 0.52
            ctx.fill(
                Path(CGRect(x: 0, y: wy, width: w, height: h - wy + 2)),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: p.farRidge.opacity(isDark ? 0.62 : 0.46), location: 0.0),
                        .init(color: p.waterOrMist.opacity(isDark ? 0.36 : 0.48), location: 0.49),
                        .init(color: p.nearRidge.opacity(isDark ? 0.58 : 0.44), location: 1.0)
                    ]),
                    startPoint: CGPoint(x: 0, y: h * 0.76),
                    endPoint: CGPoint(x: w, y: h * 0.76)
                )
            )
            ctx.drawLayer { layer in
                layer.addFilter(.blur(radius: 14))
                var seam = Path()
                seam.move(to: CGPoint(x: w * 0.52, y: wy))
                seam.addCurve(
                    to: CGPoint(x: w * 0.44, y: h + 4),
                    control1: CGPoint(x: w * 0.36, y: wy + (h - wy) * 0.35),
                    control2: CGPoint(x: w * 0.62, y: wy + (h - wy) * 0.68)
                )
                layer.stroke(seam, with: .color(Color.white.opacity(isDark ? 0.16 : 0.34)), lineWidth: 10)
            }
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.52, p: p, sunU: 0.50, isDark: isDark)

        case .emeraldRiverEstuary:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.52, seed: seed, isDark: isDark, cloudVeilStrength: 0.18)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.55, amplitudeFrac: 0.068, seed: seed, roughness: 0.66, crease: 0.12, crestColor: p.farRidge.opacity(0.42), baseColor: p.farRidge.opacity(0.18), rimColor: p.horizonGlow, rimAlpha: 0.30, sunU: sunU, mistColor: p.horizonGlow, mistAlpha: isDark ? 0.08 : 0.22)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.64, p: p, sunU: sunU, isDark: isDark)
            // Soft foreground estuary bank framing lower corners naturally
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.90, amplitudeFrac: 0.044, seed: seed + 4.2, roughness: 0.52, crease: 0.0, crestColor: p.nearRidge.opacity(0.68), baseColor: p.nearRidge.opacity(0.60), rimColor: p.horizonGlow, rimAlpha: 0.18, sunU: sunU)

        case .silverRainMistValley:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.54, seed: seed, isDark: isDark, cloudVeilStrength: 0.34, bloomBoost: 0.90)
            // Diffused vertical atmospheric rain-veil wash (never sharp diagonal strokes!)
            ctx.drawLayer { layer in
                layer.addFilter(.blur(radius: 10))
                let veil = Path(CGRect(x: w * 0.18, y: h * 0.12, width: w * 0.68, height: h * 0.52))
                layer.fill(
                    veil,
                    with: .linearGradient(
                        Gradient(colors: [.clear, p.waterOrMist.opacity(isDark ? 0.14 : 0.24), .clear]),
                        startPoint: CGPoint(x: w * 0.5, y: h * 0.12),
                        endPoint: CGPoint(x: w * 0.5, y: h * 0.64)
                    )
                )
            }
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.58, amplitudeFrac: 0.072, seed: seed, roughness: 0.70, crease: 0.18, crestColor: p.farRidge.opacity(0.42), baseColor: p.farRidge.opacity(0.20), rimColor: p.horizonGlow, rimAlpha: 0.24, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.14 : 0.34)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.73, amplitudeFrac: 0.064, seed: seed + 3.0, roughness: 0.64, crease: 0.12, crestColor: p.farRidge.opacity(0.58), baseColor: p.nearRidge.opacity(0.40), rimColor: p.horizonGlow, rimAlpha: 0.18, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.10 : 0.24)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.87, amplitudeFrac: 0.048, seed: seed + 5.7, roughness: 0.56, crease: 0.0, crestColor: p.nearRidge.opacity(0.68), baseColor: p.nearRidge.opacity(0.58), rimColor: p.horizonGlow, rimAlpha: 0.12, sunU: sunU)

        case .fajrGorgeAndLight:
            let boost = (surahNumber == 24) ? 1.35 : 1.12
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.52, seed: seed, isDark: isDark, cloudVeilStrength: 0.22, bloomBoost: boost)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.56, amplitudeFrac: 0.105, seed: seed, roughness: 0.78, crease: 0.34, crestColor: p.farRidge.opacity(0.42), baseColor: p.farRidge.opacity(0.18), rimColor: p.horizonGlow, rimAlpha: 0.44, sunU: sunU, mistColor: p.horizonGlow, mistAlpha: isDark ? 0.12 : 0.30)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.72, amplitudeFrac: 0.088, seed: seed + 2.8, roughness: 0.72, crease: 0.24, crestColor: p.farRidge.opacity(0.62), baseColor: p.nearRidge.opacity(0.38), rimColor: p.horizonGlow, rimAlpha: 0.36, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.09 : 0.22)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.87, amplitudeFrac: 0.056, seed: seed + 5.6, roughness: 0.62, crease: 0.12, crestColor: p.nearRidge.opacity(0.72), baseColor: p.nearRidge.opacity(0.60), rimColor: p.horizonGlow, rimAlpha: 0.22, sunU: sunU)

        case .nocturneMirrorLake:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.58, seed: seed, isDark: isDark, cloudVeilStrength: 0.06, bloomBoost: 0.72)
            QuranHorizonOptics.drawPinpointStars(
                ctx: &ctx,
                w: w,
                h: h,
                seed: seed,
                color: isDark ? Color(red: 0.94, green: 0.95, blue: 1.0) : p.nearRidge,
                count: 16,
                maxYFrac: 0.44,
                baseAlpha: isDark ? 0.76 : 0.30
            )
            let moonCenter = CGPoint(x: w * CGFloat(sunU), y: h * 0.27)
            let moonR = min(w, h) * 0.095
            if surahNumber == 54 {
                // Surah Al-Qamar: softly haloed full moon
                let hr = moonR * 3.2
                ctx.fill(
                    Path(ellipseIn: CGRect(x: moonCenter.x - hr, y: moonCenter.y - hr, width: hr * 2, height: hr * 2)),
                    with: .radialGradient(
                        Gradient(colors: [p.horizonGlow.opacity(isDark ? 0.28 : 0.22), .clear]),
                        center: moonCenter,
                        startRadius: moonR * 0.4,
                        endRadius: hr
                    )
                )
                ctx.fill(
                    Path(ellipseIn: CGRect(x: moonCenter.x - moonR, y: moonCenter.y - moonR, width: moonR * 2, height: moonR * 2)),
                    with: .color(isDark ? Color(red: 0.96, green: 0.93, blue: 0.86).opacity(0.86) : p.nearRidge.opacity(0.42))
                )
            } else {
                QuranHorizonOptics.drawAstronomicalHilal(
                    ctx: &ctx,
                    center: moonCenter,
                    radius: moonR,
                    tiltRadians: -0.50,
                    litColor: isDark ? Color(red: 0.96, green: 0.92, blue: 0.82) : p.nearRidge.opacity(0.68),
                    earthshineOpacity: isDark ? 0.05 : 0.03,
                    haloOpacity: isDark ? 0.22 : 0.14
                )
            }
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.58, amplitudeFrac: 0.068, seed: seed, roughness: 0.76, crease: 0.28, crestColor: p.farRidge.opacity(isDark ? 0.72 : 0.46), baseColor: p.nearRidge.opacity(isDark ? 0.82 : 0.34), rimColor: p.horizonGlow, rimAlpha: 0.24, sunU: sunU)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.65, p: p, sunU: sunU, isDark: isDark, reflectMoon: true)
        }
    }
}
