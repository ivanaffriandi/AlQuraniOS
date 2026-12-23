import SwiftUI
import UIKit

// MARK: - Per-Area Adaptive Foreground Contrast for Last Read Hero Card

struct SurahHeroZoneContrast: Sendable {
    let eyebrowInk: Color
    let eyebrowShadow: Color
    let topMetaInk: Color
    let topMetaShadow: Color
    let titleInk: Color
    let subtitleInk: Color
    let midLeftShadow: Color
    let arabicCalligraphyInk: Color
    let arabicShadow: Color
    let bottomDetailInk: Color
    let bottomDetailShadow: Color
    let actionIconInk: Color
    let actionLabelInk: Color
    let actionPlatterFill: Color
}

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
        steps: Int = 92,
        uScrollOffset: Double = 0.0,
        waveRippleAmp: CGFloat = 0.0,
        wavePhase: Double = 0.0
    ) -> [CGPoint] {
        let startX: CGFloat = -6
        let endX: CGFloat = w + 6
        let span = endX - startX
        var pts: [CGPoint] = []
        pts.reserveCapacity(steps + 1)
        for i in 0...steps {
            let u = Double(i) / Double(steps)
            let x = startX + span * CGFloat(u)
            let elev = fbmElevation(u: u + uScrollOffset, seed: seed, roughness: roughness, crease: crease)
            let ripple = waveRippleAmp > 0 ? CGFloat(sin(u * .pi * 4.5 - wavePhase)) * (h * waveRippleAmp) : 0
            let y = h * baseYFrac - CGFloat(elev) * (h * amplitudeFrac) + ripple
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

    var body: some View {
        let clampedNum = max(1, min(114, surahNumber))
        let spec = SurahHorizonSpec.spec(for: clampedNum)
        let palette = isDark ? spec.dark : spec.light
        let seed = Double(clampedNum) * 1.6180339887
        let sunU = 0.62 + fmod(seed * 0.073, 0.20)

        ZStack {
            // Calm 15fps Living Parallax Landscape Canvas (Pauses automatically during scrolling, drawers & subpages -> 0% GPU contention!)
            TimelineView(.animation(minimumInterval: 1.0 / 15.0, paused: isPaused)) { timeline in
                let phase = timeline.date.timeIntervalSinceReferenceDate
                let liveSunU = sunU + 0.075 * sin(phase * 0.44 + seed)

                Canvas { ctx, sz in
                    drawHorizonLandscape(
                        spec: spec,
                        palette: palette,
                        surahNumber: clampedNum,
                        ctx: &ctx,
                        size: sz,
                        seed: seed,
                        sunU: liveSunU,
                        phase: phase,
                        isDark: isDark
                    )
                    drawAnimatedAtmosphericMotion(
                        spec: spec,
                        palette: palette,
                        ctx: &ctx,
                        size: sz,
                        seed: seed,
                        sunU: liveSunU,
                        phase: phase,
                        isDark: isDark
                    )
                }
            }

            // Balanced Zone Readability Veil (Keeps Living Landscape Vivid While Grounding Left Typography!)
            LinearGradient(
                stops: [
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.26 : 0.30), location: 0.0),
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.12 : 0.15), location: 0.48),
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.03 : 0.04), location: 1.0)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawAnimatedAtmosphericMotion(
        spec: SurahHorizonSpec,
        palette p: SurahHorizonPalette,
        ctx: inout GraphicsContext,
        size: CGSize,
        seed: Double,
        sunU: Double,
        phase: Double,
        isDark: Bool
    ) {
        let w = size.width
        let h = size.height
        guard w > 16, h > 16 else { return }

        let gx = w * CGFloat(sunU)
        let gy = h * CGFloat(0.42 + 0.024 * cos(phase * 0.42 + seed))

        // A. Swaying Volumetric Crepuscular Dawn / Twilight Sunbeams (Visible & Cinematic!)
        if spec.biome != .nocturneMirrorLake {
            for ray in 0..<3 {
                let rf = Double(ray)
                let angleSway = sin(phase * 0.55 + rf * 1.45 + seed) * 0.11
                let spread = (-0.24 + rf * 0.22 + angleSway) * Double(w)
                let rayAlpha = (isDark ? 0.16 : 0.24) * (0.68 + 0.32 * sin(phase * 0.85 + rf * 2.1))
                var beam = Path()
                beam.move(to: CGPoint(x: gx - w * 0.03, y: gy - h * 0.06))
                beam.addLine(to: CGPoint(x: gx + w * 0.03, y: gy - h * 0.06))
                beam.addLine(to: CGPoint(x: gx + CGFloat(spread) + w * 0.16, y: h + 6))
                beam.addLine(to: CGPoint(x: gx + CGFloat(spread) - w * 0.16, y: h + 6))
                beam.closeSubpath()
                ctx.fill(
                    beam,
                    with: .linearGradient(
                        Gradient(colors: [
                            (isDark ? p.horizonGlow : Color.white).opacity(rayAlpha),
                            p.horizonGlow.opacity(rayAlpha * 0.35),
                            .clear
                        ]),
                        startPoint: CGPoint(x: gx, y: gy - h * 0.06),
                        endPoint: CGPoint(x: gx + CGFloat(spread), y: h)
                    )
                )
            }
        }

        // B. Continuous Gliding Valley & Sky Mist Ribbons
        for idx in 0..<3 {
            let speed = 15.0 + Double(idx) * 6.5
            let cw = w * CGFloat(0.52 + Double(idx % 2) * 0.18)
            let span = Double(w + cw * 1.4)
            let rawX = fmod(phase * speed + seed * 41.0 + Double(idx) * (span / 3.0), span)
            let cx = CGFloat(rawX) - cw * 0.7
            let cy = h * (0.24 + CGFloat(idx) * 0.23 + CGFloat(0.025 * sin(phase * 0.65 + Double(idx))))
            let ch = h * CGFloat(0.18 + Double(idx) * 0.035)
            let mistAlpha = (isDark ? 0.19 : 0.30) * (0.76 + 0.24 * sin(phase * 0.75 + Double(idx) * 1.8))

            ctx.fill(
                Path(ellipseIn: CGRect(x: cx - cw * 0.5, y: cy - ch * 0.5, width: cw, height: ch)),
                with: .radialGradient(
                    Gradient(colors: [
                        (isDark ? p.waterOrMist : Color.white).opacity(mistAlpha),
                        .clear
                    ]),
                    center: CGPoint(x: cx, y: cy),
                    startRadius: 2,
                    endRadius: cw * 0.5
                )
            )
        }

        // C. Biome-Tailored Living Foreground Motion
        switch spec.biome {
        case .tranquilSeaHorizon, .twinSeasConfluence, .emeraldRiverEstuary, .nocturneMirrorLake:
            // Rolling water shimmer glints travelling forward across the waves
            let wy = h * (spec.biome == .emeraldRiverEstuary ? 0.64 : 0.53)
            let wh = max(12, h - wy)
            for i in 0..<10 {
                let fi = Double(i)
                let waveProgress = fmod(fi / 10.0 + phase * 0.12, 1.0)
                let sy = wy + wh * CGFloat(0.06 + waveProgress * waveProgress * 0.88)
                let halfW = w * CGFloat(0.035 + waveProgress * 0.095) * CGFloat(0.72 + 0.28 * sin(phase * 1.8 + fi * 1.9))
                let sway = CGFloat(sin(phase * 1.35 + fi * 2.1)) * w * 0.06
                let pulse = (0.55 + 0.45 * sin(phase * 2.4 + fi * 1.6)) * sin(waveProgress * .pi)
                let glintColor = (spec.biome == .nocturneMirrorLake || isDark) ? p.horizonGlow : Color.white
                ctx.fill(
                    Path(ellipseIn: CGRect(x: gx + sway - halfW, y: sy, width: halfW * 2, height: CGFloat(1.2 + waveProgress * 1.5))),
                    with: .color(glintColor.opacity((isDark ? 0.38 : 0.52) * pulse))
                )
            }
            if spec.biome == .nocturneMirrorLake || isDark {
                QuranHorizonOptics.drawPinpointStars(
                    ctx: &ctx,
                    w: w,
                    h: h,
                    seed: seed + 1.4,
                    color: Color.white,
                    count: 16,
                    maxYFrac: 0.44,
                    baseAlpha: isDark ? 0.86 : 0.46,
                    timePhase: phase * 1.8
                )
            }

        case .silverRainMistValley:
            // Shimmering diagonal silver rain droplets falling through valley mist
            for i in 0..<24 {
                let fi = Double(i)
                let fall = fmod(phase * (0.58 + fmod(fi * 0.09, 0.24)) + fi * 0.17, 1.0)
                let startX = w * CGFloat(fmod(0.05 + fi * 0.6180339 + seed * 0.05, 0.96))
                let rx = startX - CGFloat(fall) * w * 0.10
                let ry = CGFloat(fall) * (h + 22) - 11
                let len: CGFloat = 13.0 + CGFloat(i % 3) * 4.0
                var drop = Path()
                drop.move(to: CGPoint(x: rx, y: ry))
                drop.addLine(to: CGPoint(x: rx - len * 0.24, y: ry + len))
                let fade = sin(fall * .pi)
                ctx.stroke(
                    drop,
                    with: .color((isDark ? p.horizonGlow : Color.white).opacity((isDark ? 0.38 : 0.50) * fade)),
                    style: StrokeStyle(lineWidth: 1.0, lineCap: .round)
                )
            }

        default:
            if isDark || spec.biome == .twilightAlpinePeaks || spec.biome == .fajrGorgeAndLight {
                QuranHorizonOptics.drawPinpointStars(
                    ctx: &ctx,
                    w: w,
                    h: h,
                    seed: seed + 0.9,
                    color: Color.white,
                    count: 15,
                    maxYFrac: 0.42,
                    baseAlpha: isDark ? 0.84 : 0.44,
                    timePhase: phase * 1.7
                )
            }
            // High-contrast floating valley light motes (crisp white core + warm golden aura)
            for i in 0..<10 {
                let fi = Double(i)
                let cycle = fmod(phase * (0.11 + Double(i % 3) * 0.032) + fi * 0.13, 1.0)
                let mx = w * CGFloat(fmod(0.14 + fi * 0.37 + seed * 0.09, 0.82)) + CGFloat(sin(phase * 1.05 + fi * 1.7)) * 13
                let my = h * CGFloat(0.88 - cycle * 0.64)
                let mr = CGFloat(1.3 + Double(i % 3) * 0.55)
                let fade = sin(cycle * .pi)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: mx - mr * 3.0, y: my - mr * 3.0, width: mr * 6.0, height: mr * 6.0)),
                    with: .radialGradient(
                        Gradient(colors: [p.horizonGlow.opacity(fade * (isDark ? 0.52 : 0.58)), .clear]),
                        center: CGPoint(x: mx, y: my),
                        startRadius: 0.1,
                        endRadius: mr * 3.0
                    )
                )
                ctx.fill(
                    Path(ellipseIn: CGRect(x: mx - mr * 0.65, y: my - mr * 0.65, width: mr * 1.3, height: mr * 1.3)),
                    with: .color(Color.white.opacity(fade * (isDark ? 0.72 : 0.82)))
                )
            }
        }
    }

    /// Computes per-area adaptive foreground inks & counter-shadows for every zone inside `lastReadHeroCard`.
    static func adaptiveZoneContrast(
        surahNumber: Int,
        isDark: Bool,
        tokens: QuranThemeTokens
    ) -> SurahHeroZoneContrast {
        let clamped = max(1, min(114, surahNumber))
        let spec = SurahHorizonSpec.spec(for: clamped)
        let p = isDark ? spec.dark : spec.light
        let seed = Double(clamped) * 1.6180339887
        let sunU = 0.62 + fmod(seed * 0.073, 0.20)
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)

        struct RGB {
            var r: Double
            var g: Double
            var b: Double

            static func from(_ color: Color, traits: UITraitCollection) -> RGB {
                let ui = UIColor(color).resolvedColor(with: traits)
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                if ui.getRed(&r, green: &g, blue: &b, alpha: &a) {
                    return RGB(r: Double(r), g: Double(g), b: Double(b))
                }
                var w: CGFloat = 0
                if ui.getWhite(&w, alpha: &a) {
                    return RGB(r: Double(w), g: Double(w), b: Double(w))
                }
                return RGB(r: 0.5, g: 0.5, b: 0.5)
            }

            func paintedWith(_ layer: RGB, alpha: Double) -> RGB {
                let a = min(1.0, max(0.0, alpha))
                return RGB(
                    r: layer.r * a + r * (1.0 - a),
                    g: layer.g * a + g * (1.0 - a),
                    b: layer.b * a + b * (1.0 - a)
                )
            }

            var relativeLuminance: Double {
                func lin(_ c: Double) -> Double {
                    let v = min(1.0, max(0.0, c))
                    return v <= 0.04045 ? (v / 12.92) : pow((v + 0.055) / 1.055, 2.4)
                }
                return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
            }

            func contrastRatio(with other: RGB) -> Double {
                let l1 = relativeLuminance
                let l2 = other.relativeLuminance
                return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05)
            }
        }

        let base = RGB.from(tokens.elevatedSurface, traits: traits)
        let zenith = RGB.from(p.skyZenith, traits: traits)
        let mid = RGB.from(p.skyMid, traits: traits)
        let glow = RGB.from(p.horizonGlow, traits: traits)
        let far = RGB.from(p.farRidge, traits: traits)
        let near = RGB.from(p.nearRidge, traits: traits)
        let water = RGB.from(p.waterOrMist, traits: traits)
        let accentRGB = RGB.from(tokens.accent, traits: traits)

        let isWaterBiome: Bool = {
            switch spec.biome {
            case .tranquilSeaHorizon, .twinSeasConfluence, .emeraldRiverEstuary, .nocturneMirrorLake:
                return true
            default:
                return false
            }
        }()

        // Composite actual rendered RGB in each card zone (bottom-to-top painter's order!)
        let topLeftBG = base
            .paintedWith(zenith, alpha: isDark ? 0.90 : 0.86)
            .paintedWith(base, alpha: isDark ? 0.28 : 0.34)

        let topRightBG = base
            .paintedWith(zenith, alpha: isDark ? 0.88 : 0.84)
            .paintedWith(glow, alpha: sunU > 0.68 ? 0.18 : 0.08)

        let midLeftBG = base
            .paintedWith(mid, alpha: isDark ? 0.82 : 0.78)
            .paintedWith(glow, alpha: isDark ? 0.20 : 0.26)
            .paintedWith(far, alpha: 0.26)
            .paintedWith(base, alpha: isDark ? 0.22 : 0.28)

        let midRightBG = base
            .paintedWith(mid, alpha: isDark ? 0.80 : 0.76)
            .paintedWith(glow, alpha: (isDark ? 0.38 : 0.46) * (sunU > 0.66 ? 1.0 : 0.72))
            .paintedWith(far, alpha: 0.38)

        let bottomLeftBG = base
            .paintedWith(mid, alpha: 0.50)
            .paintedWith(isWaterBiome ? water : far, alpha: 0.44)
            .paintedWith(near, alpha: isWaterBiome ? 0.60 : 0.72)
            .paintedWith(base, alpha: isDark ? 0.18 : 0.22)

        let bottomRightBG = base
            .paintedWith(mid, alpha: 0.50)
            .paintedWith(near, alpha: isWaterBiome ? 0.62 : 0.74)

        let deepDarkInk = Color(red: 0.06, green: 0.08, blue: 0.11)
        let luminousLightInk = Color(red: 0.98, green: 0.97, blue: 0.95)
        let darkRGB = RGB(r: 0.06, g: 0.08, b: 0.11)
        let lightRGB = RGB(r: 0.98, g: 0.97, b: 0.95)

        func resolveZone(bg: RGB, secondaryStrength: Double) -> (primary: Color, secondary: Color, shadow: Color) {
            let cDark = bg.contrastRatio(with: darkRGB)
            let cLight = bg.contrastRatio(with: lightRGB)
            let useLightInk = cLight > (cDark * 1.05)
            let lum = bg.relativeLuminance
            let isMidTone = (lum > 0.14 && lum < 0.62)

            if useLightInk {
                return (
                    primary: luminousLightInk,
                    secondary: luminousLightInk.opacity(secondaryStrength),
                    shadow: Color.black.opacity(isMidTone ? 0.38 : 0.24)
                )
            } else {
                return (
                    primary: deepDarkInk,
                    secondary: deepDarkInk.opacity(secondaryStrength),
                    shadow: Color.white.opacity(isMidTone ? 0.52 : 0.22)
                )
            }
        }

        let zTopLeft = resolveZone(bg: topLeftBG, secondaryStrength: 0.86)
        let zTopRight = resolveZone(bg: topRightBG, secondaryStrength: 0.84)
        let zMidLeft = resolveZone(bg: midLeftBG, secondaryStrength: 0.84)
        let zMidRight = resolveZone(bg: midRightBG, secondaryStrength: 0.90)
        let zBottomLeft = resolveZone(bg: bottomLeftBG, secondaryStrength: 0.88)

        let eyebrowColor: Color = {
            if topLeftBG.contrastRatio(with: accentRGB) >= 4.6 {
                return tokens.accent
            }
            return zTopLeft.primary.opacity(0.92)
        }()

        let bottomRightUsesLightPlatter = (!isDark && bottomRightBG.relativeLuminance < 0.58)
        let actionPlatterFill: Color = isDark
            ? Color.black.opacity(0.28)
            : (bottomRightUsesLightPlatter ? Color.white.opacity(0.76) : Color.white.opacity(0.58))
        let actionIconInk: Color = isDark ? luminousLightInk.opacity(0.95) : deepDarkInk.opacity(0.92)
        let actionLabelInk: Color = {
            if !isDark {
                let platterComp = bottomRightBG.paintedWith(RGB(r: 1, g: 1, b: 1), alpha: bottomRightUsesLightPlatter ? 0.76 : 0.58)
                return platterComp.contrastRatio(with: accentRGB) >= 4.3 ? tokens.accent : deepDarkInk
            } else {
                let platterComp = bottomRightBG.paintedWith(RGB(r: 0, g: 0, b: 0), alpha: 0.28)
                return platterComp.contrastRatio(with: accentRGB) >= 4.3 ? tokens.accent : luminousLightInk
            }
        }()

        return SurahHeroZoneContrast(
            eyebrowInk: eyebrowColor,
            eyebrowShadow: zTopLeft.shadow,
            topMetaInk: zTopRight.secondary,
            topMetaShadow: zTopRight.shadow,
            titleInk: zMidLeft.primary,
            subtitleInk: zMidLeft.secondary,
            midLeftShadow: zMidLeft.shadow,
            arabicCalligraphyInk: zMidRight.primary.opacity(0.94),
            arabicShadow: zMidRight.shadow,
            bottomDetailInk: zBottomLeft.secondary,
            bottomDetailShadow: zBottomLeft.shadow,
            actionIconInk: actionIconInk,
            actionLabelInk: actionLabelInk,
            actionPlatterFill: actionPlatterFill
        )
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
        bloomBoost: Double = 1.0,
        phase: Double = 0.0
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

        // Pure GPU RadialGradient horizon bloom & drifting sky clouds (Zero CoreImage blur buffer allocations!)
        let cx = w * CGFloat(sunU)
        let cy = h * (horizonYFrac - 0.02 + CGFloat(0.02 * cos(phase * 0.42 + seed)))
        let pulse = CGFloat(1.0 + 0.10 * sin(phase * 0.75 + seed))
        let rx = w * 0.44 * pulse
        let ry = h * 0.52 * pulse
        ctx.fill(
            Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    p.horizonGlow.opacity((isDark ? 0.54 : 0.64) * bloomBoost),
                    p.horizonGlow.opacity((isDark ? 0.18 : 0.24) * bloomBoost),
                    .clear
                ]),
                center: CGPoint(x: cx, y: cy),
                startRadius: 2,
                endRadius: max(rx, ry)
            )
        )

        // Soft glowing solar disc rising above the far ridge on daytime/dawn/twilight biomes
        if bloomBoost >= 0.85 {
            let sunR = min(w, h) * 0.075 * pulse
            let sunY = h * (horizonYFrac - 0.11 + CGFloat(0.024 * sin(phase * 0.46 + seed)))
            ctx.fill(
                Path(ellipseIn: CGRect(x: cx - sunR * 2.2, y: sunY - sunR * 2.2, width: sunR * 4.4, height: sunR * 4.4)),
                with: .radialGradient(
                    Gradient(colors: [
                        Color.white.opacity(isDark ? 0.34 : 0.58),
                        p.horizonGlow.opacity(isDark ? 0.28 : 0.38),
                        .clear
                    ]),
                    center: CGPoint(x: cx, y: sunY),
                    startRadius: 0.5,
                    endRadius: sunR * 2.2
                )
            )
        }

        if cloudVeilStrength > 0.01 {
            for idx in 0..<3 {
                let cyStrata = h * (0.14 + CGFloat(idx) * 0.11 + CGFloat(fmod(seed * 0.03 * Double(idx + 1), 0.05)))
                let cw = w * CGFloat(0.46 + Double(idx % 2) * 0.18)
                let span = Double(w + cw)
                let cxStrata = CGFloat(fmod(Double(w) * (0.22 + Double(idx) * 0.31 + seed * 0.05) + phase * (9.0 + Double(idx) * 4.5), span)) - cw * 0.3
                let ch = h * (0.12 + CGFloat(idx == 1 ? 0.04 : 0.0))
                ctx.fill(
                    Path(ellipseIn: CGRect(x: cxStrata - cw * 0.5, y: cyStrata - ch * 0.5, width: cw, height: ch)),
                    with: .radialGradient(
                        Gradient(colors: [
                            (isDark ? p.waterOrMist : Color.white).opacity(cloudVeilStrength * (0.72 - Double(idx) * 0.14)),
                            .clear
                        ]),
                        center: CGPoint(x: cxStrata, y: cyStrata),
                        startRadius: 2,
                        endRadius: cw * 0.5
                    )
                )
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
        mistAlpha: Double = 0.0,
        uScrollOffset: Double = 0.0
    ) {
        let pts = QuranHorizonOptics.sampleRidgePoints(
            w: w,
            h: h,
            baseYFrac: baseYFrac,
            amplitudeFrac: amplitudeFrac,
            seed: seed,
            roughness: roughness,
            crease: crease,
            uScrollOffset: uScrollOffset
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
        reflectMoon: Bool = false,
        phase: Double = 0.0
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

        // Undulating liquid wave swells rolling gently across the water plane
        for waveIdx in 0..<3 {
            let wf = CGFloat(waveIdx)
            let waveY = wy + wh * (0.24 + wf * 0.25)
            let wavePts = QuranHorizonOptics.sampleRidgePoints(
                w: w,
                h: h,
                baseYFrac: waveY / max(1, h),
                amplitudeFrac: 0.006,
                seed: Double(waveIdx) * 2.1,
                roughness: 0.25,
                steps: 44,
                uScrollOffset: phase * (0.04 + Double(waveIdx) * 0.02),
                waveRippleAmp: 0.012,
                wavePhase: phase * (1.8 + Double(waveIdx) * 0.45)
            )
            let wavePoly = QuranHorizonOptics.closedTerrainPolygon(from: wavePts, w: w, h: h)
            ctx.fill(
                wavePoly,
                with: .linearGradient(
                    Gradient(colors: [
                        (isDark ? p.horizonGlow : Color.white).opacity(isDark ? 0.10 : 0.18),
                        .clear
                    ]),
                    startPoint: CGPoint(x: w * 0.5, y: waveY - 4),
                    endPoint: CGPoint(x: w * 0.5, y: min(h, waveY + 26))
                )
            )
        }

        // Crisp diffused horizon line (Pure gradient — zero blur filter!)
        var horizonLine = Path()
        horizonLine.move(to: CGPoint(x: 0, y: wy))
        horizonLine.addLine(to: CGPoint(x: w, y: wy))
        ctx.stroke(horizonLine, with: .color(p.horizonGlow.opacity(isDark ? 0.34 : 0.48)), lineWidth: 1.1)

        // Soft optical reflection column
        let gx = w * CGFloat(sunU)
        var col = Path()
        col.move(to: CGPoint(x: gx - w * 0.07, y: wy))
        col.addLine(to: CGPoint(x: gx + w * 0.07, y: wy))
        col.addLine(to: CGPoint(x: gx + w * 0.18, y: h + 4))
        col.addLine(to: CGPoint(x: gx - w * 0.18, y: h + 4))
        col.closeSubpath()
        ctx.fill(
            col,
            with: .linearGradient(
                Gradient(colors: [
                    p.horizonGlow.opacity(reflectMoon ? 0.24 : 0.34),
                    p.horizonGlow.opacity(0.07),
                    .clear
                ]),
                startPoint: CGPoint(x: gx, y: wy),
                endPoint: CGPoint(x: gx, y: h)
            )
        )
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
        phase: Double,
        isDark: Bool
    ) {
        let w = size.width
        let h = size.height
        guard w > 16, h > 16 else { return }

        let dFar = phase * 0.015
        let dMid = phase * 0.028
        let dNear = phase * 0.044
        let dFore = phase * 0.060

        switch spec.biome {
        case .goldenDawnValleys:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.52, seed: seed, isDark: isDark, cloudVeilStrength: 0.22, bloomBoost: 1.15, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.56, amplitudeFrac: 0.075, seed: seed, roughness: 0.72, crease: 0.18, crestColor: p.farRidge.opacity(0.42), baseColor: p.farRidge.opacity(0.18), rimColor: p.horizonGlow, rimAlpha: 0.38, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.12 : 0.30, uScrollOffset: dFar)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.67, amplitudeFrac: 0.070, seed: seed + 2.3, roughness: 0.68, crease: 0.12, crestColor: p.farRidge.opacity(0.62), baseColor: p.nearRidge.opacity(0.34), rimColor: p.horizonGlow, rimAlpha: 0.32, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.10 : 0.25, uScrollOffset: dMid)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.79, amplitudeFrac: 0.062, seed: seed + 4.7, roughness: 0.62, crease: 0.08, crestColor: p.nearRidge.opacity(0.56), baseColor: p.nearRidge.opacity(0.46), rimColor: p.horizonGlow, rimAlpha: 0.24, sunU: sunU, uScrollOffset: dNear)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.90, amplitudeFrac: 0.045, seed: seed + 6.9, roughness: 0.55, crease: 0.0, crestColor: p.nearRidge.opacity(0.72), baseColor: p.nearRidge.opacity(0.62), rimColor: p.horizonGlow, rimAlpha: 0.16, sunU: sunU, uScrollOffset: dFore)

        case .mistyPastureHighlands:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.50, seed: seed, isDark: isDark, cloudVeilStrength: 0.26, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.55, amplitudeFrac: 0.075, seed: seed, roughness: 0.66, crease: 0.08, crestColor: p.farRidge.opacity(0.38), baseColor: p.farRidge.opacity(0.16), rimColor: p.horizonGlow, rimAlpha: 0.30, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.12 : 0.32, uScrollOffset: dFar)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.68, amplitudeFrac: 0.068, seed: seed + 3.1, roughness: 0.62, crease: 0.06, crestColor: p.farRidge.opacity(0.58), baseColor: p.nearRidge.opacity(0.32), rimColor: p.horizonGlow, rimAlpha: 0.28, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.09 : 0.24, uScrollOffset: dMid)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.84, amplitudeFrac: 0.055, seed: seed + 5.8, roughness: 0.58, crease: 0.0, crestColor: p.nearRidge.opacity(0.64), baseColor: p.nearRidge.opacity(0.52), rimColor: p.horizonGlow, rimAlpha: 0.20, sunU: sunU, uScrollOffset: dNear)

        case .amberTerraceHills:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.50, seed: seed, isDark: isDark, cloudVeilStrength: 0.20, bloomBoost: 1.12, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.54, amplitudeFrac: 0.072, seed: seed, roughness: 0.65, crease: 0.10, crestColor: p.farRidge.opacity(0.40), baseColor: p.farRidge.opacity(0.20), rimColor: p.horizonGlow, rimAlpha: 0.36, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.11 : 0.28, uScrollOffset: dFar)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.67, amplitudeFrac: 0.066, seed: seed + 2.7, roughness: 0.60, crease: 0.06, crestColor: p.farRidge.opacity(0.62), baseColor: p.nearRidge.opacity(0.38), rimColor: p.horizonGlow, rimAlpha: 0.34, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.09 : 0.22, uScrollOffset: dMid)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.83, amplitudeFrac: 0.058, seed: seed + 5.3, roughness: 0.56, crease: 0.0, crestColor: p.nearRidge.opacity(0.68), baseColor: p.nearRidge.opacity(0.56), rimColor: p.horizonGlow, rimAlpha: 0.26, sunU: sunU, uScrollOffset: dNear)

        case .twilightAlpinePeaks:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.48, seed: seed, isDark: isDark, cloudVeilStrength: 0.20, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.54, amplitudeFrac: 0.125, seed: seed, roughness: 0.88, crease: 0.56, crestColor: p.farRidge.opacity(0.46), baseColor: p.farRidge.opacity(0.20), rimColor: p.horizonGlow, rimAlpha: 0.44, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.11 : 0.30, uScrollOffset: dFar)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.65, amplitudeFrac: 0.112, seed: seed + 2.9, roughness: 0.84, crease: 0.48, crestColor: p.farRidge.opacity(0.66), baseColor: p.nearRidge.opacity(0.36), rimColor: p.horizonGlow, rimAlpha: 0.36, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.10 : 0.24, uScrollOffset: dMid)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.78, amplitudeFrac: 0.092, seed: seed + 6.1, roughness: 0.78, crease: 0.38, crestColor: p.nearRidge.opacity(0.64), baseColor: p.nearRidge.opacity(0.52), rimColor: p.horizonGlow, rimAlpha: 0.28, sunU: sunU, uScrollOffset: dNear)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.90, amplitudeFrac: 0.058, seed: seed + 8.5, roughness: 0.70, crease: 0.24, crestColor: p.nearRidge.opacity(0.76), baseColor: p.nearRidge.opacity(0.68), rimColor: p.horizonGlow, rimAlpha: 0.18, sunU: sunU, uScrollOffset: dFore)

        case .sculptedDesertErgs:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.48, seed: seed, isDark: isDark, cloudVeilStrength: 0.12, bloomBoost: 1.12, phase: phase)
            let duneLayers: [(y: CGFloat, amp: CGFloat, sOff: Double, litA: Double, shdA: Double, drift: Double)] = [
                (0.54, 0.088, 0.0, 0.48, 0.30, dFar),
                (0.68, 0.095, 2.4, 0.68, 0.46, dMid),
                (0.84, 0.072, 4.9, 0.80, 0.62, dNear)
            ]
            for (idx, d) in duneLayers.enumerated() {
                let pts = QuranHorizonOptics.sampleRidgePoints(w: w, h: h, baseYFrac: d.y, amplitudeFrac: d.amp, seed: seed + d.sOff, roughness: 0.26, crease: 0.28, steps: 84, uScrollOffset: d.drift)
                let poly = QuranHorizonOptics.closedTerrainPolygon(from: pts, w: w, h: h)
                let topY = pts.map(\.y).min() ?? (h * d.y)
                let litTone = idx == 0 ? p.horizonGlow : p.farRidge
                let shadowTone = p.nearRidge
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
                ctx.stroke(
                    QuranHorizonOptics.smoothOpenContour(from: pts),
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: p.horizonGlow.opacity(0.08), location: 0.0),
                            .init(color: p.horizonGlow.opacity(isDark ? 0.42 : 0.60), location: min(0.95, max(0.25, sunU))),
                            .init(color: p.horizonGlow.opacity(0.18), location: 1.0)
                        ]),
                        startPoint: CGPoint(x: 0, y: topY),
                        endPoint: CGPoint(x: w, y: topY)
                    ),
                    style: StrokeStyle(lineWidth: 0.85, lineCap: .round)
                )
            }

        case .tranquilSeaHorizon:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.54, seed: seed, isDark: isDark, cloudVeilStrength: 0.22, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.52, amplitudeFrac: 0.036, seed: seed, roughness: 0.52, crease: 0.06, crestColor: p.farRidge.opacity(0.34), baseColor: p.farRidge.opacity(0.12), rimColor: p.horizonGlow, rimAlpha: 0.22, sunU: sunU, uScrollOffset: dFar)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.54, p: p, sunU: sunU, isDark: isDark, phase: phase)

        case .twinSeasConfluence:
            let twinSunU = 0.50 + 0.05 * sin(phase * 0.44 + seed)
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: twinSunU, horizonYFrac: 0.52, seed: seed, isDark: isDark, cloudVeilStrength: 0.24, phase: phase)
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
            let seamSway = CGFloat(sin(phase * 0.85)) * w * 0.04
            var seam = Path()
            seam.move(to: CGPoint(x: w * 0.52 + seamSway * 0.4, y: wy))
            seam.addCurve(
                to: CGPoint(x: w * 0.44 - seamSway, y: h + 4),
                control1: CGPoint(x: w * 0.36 + seamSway, y: wy + (h - wy) * 0.35),
                control2: CGPoint(x: w * 0.62 - seamSway, y: wy + (h - wy) * 0.68)
            )
            ctx.stroke(seam, with: .color(Color.white.opacity(isDark ? 0.20 : 0.36)), lineWidth: 12)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.52, p: p, sunU: twinSunU, isDark: isDark, phase: phase)

        case .emeraldRiverEstuary:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.52, seed: seed, isDark: isDark, cloudVeilStrength: 0.20, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.55, amplitudeFrac: 0.068, seed: seed, roughness: 0.66, crease: 0.12, crestColor: p.farRidge.opacity(0.42), baseColor: p.farRidge.opacity(0.18), rimColor: p.horizonGlow, rimAlpha: 0.32, sunU: sunU, mistColor: p.horizonGlow, mistAlpha: isDark ? 0.09 : 0.24, uScrollOffset: dFar)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.64, p: p, sunU: sunU, isDark: isDark, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.90, amplitudeFrac: 0.044, seed: seed + 4.2, roughness: 0.52, crease: 0.0, crestColor: p.nearRidge.opacity(0.68), baseColor: p.nearRidge.opacity(0.60), rimColor: p.horizonGlow, rimAlpha: 0.20, sunU: sunU, uScrollOffset: dNear)

        case .silverRainMistValley:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.54, seed: seed, isDark: isDark, cloudVeilStrength: 0.36, bloomBoost: 0.90, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.58, amplitudeFrac: 0.072, seed: seed, roughness: 0.70, crease: 0.18, crestColor: p.farRidge.opacity(0.42), baseColor: p.farRidge.opacity(0.20), rimColor: p.horizonGlow, rimAlpha: 0.26, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.16 : 0.36, uScrollOffset: dFar)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.73, amplitudeFrac: 0.064, seed: seed + 3.0, roughness: 0.64, crease: 0.12, crestColor: p.farRidge.opacity(0.58), baseColor: p.nearRidge.opacity(0.40), rimColor: p.horizonGlow, rimAlpha: 0.20, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.12 : 0.26, uScrollOffset: dMid)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.87, amplitudeFrac: 0.048, seed: seed + 5.7, roughness: 0.56, crease: 0.0, crestColor: p.nearRidge.opacity(0.68), baseColor: p.nearRidge.opacity(0.58), rimColor: p.horizonGlow, rimAlpha: 0.14, sunU: sunU, uScrollOffset: dNear)

        case .fajrGorgeAndLight:
            let boost = (surahNumber == 24) ? 1.35 : 1.12
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.52, seed: seed, isDark: isDark, cloudVeilStrength: 0.24, bloomBoost: boost, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.56, amplitudeFrac: 0.105, seed: seed, roughness: 0.78, crease: 0.34, crestColor: p.farRidge.opacity(0.42), baseColor: p.farRidge.opacity(0.18), rimColor: p.horizonGlow, rimAlpha: 0.46, sunU: sunU, mistColor: p.horizonGlow, mistAlpha: isDark ? 0.14 : 0.32, uScrollOffset: dFar)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.72, amplitudeFrac: 0.088, seed: seed + 2.8, roughness: 0.72, crease: 0.24, crestColor: p.farRidge.opacity(0.62), baseColor: p.nearRidge.opacity(0.38), rimColor: p.horizonGlow, rimAlpha: 0.38, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.10 : 0.24, uScrollOffset: dMid)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.87, amplitudeFrac: 0.056, seed: seed + 5.6, roughness: 0.62, crease: 0.12, crestColor: p.nearRidge.opacity(0.72), baseColor: p.nearRidge.opacity(0.60), rimColor: p.horizonGlow, rimAlpha: 0.24, sunU: sunU, uScrollOffset: dNear)

        case .nocturneMirrorLake:
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.58, seed: seed, isDark: isDark, cloudVeilStrength: 0.08, bloomBoost: 0.72, phase: phase)
            let moonBob = CGFloat(sin(phase * 0.65 + seed)) * h * 0.018
            let moonCenter = CGPoint(x: w * CGFloat(sunU), y: h * 0.27 + moonBob)
            let moonR = min(w, h) * 0.095
            if surahNumber == 54 {
                let hr = moonR * 3.4 * CGFloat(1.0 + 0.08 * sin(phase * 0.9))
                ctx.fill(
                    Path(ellipseIn: CGRect(x: moonCenter.x - hr, y: moonCenter.y - hr, width: hr * 2, height: hr * 2)),
                    with: .radialGradient(
                        Gradient(colors: [p.horizonGlow.opacity(isDark ? 0.32 : 0.24), .clear]),
                        center: moonCenter,
                        startRadius: moonR * 0.4,
                        endRadius: hr
                    )
                )
                ctx.fill(
                    Path(ellipseIn: CGRect(x: moonCenter.x - moonR, y: moonCenter.y - moonR, width: moonR * 2, height: moonR * 2)),
                    with: .color(isDark ? Color(red: 0.96, green: 0.93, blue: 0.86).opacity(0.88) : p.nearRidge.opacity(0.46))
                )
            } else {
                QuranHorizonOptics.drawAstronomicalHilal(
                    ctx: &ctx,
                    center: moonCenter,
                    radius: moonR,
                    tiltRadians: -0.50,
                    litColor: isDark ? Color(red: 0.96, green: 0.92, blue: 0.82) : p.nearRidge.opacity(0.70),
                    earthshineOpacity: isDark ? 0.05 : 0.03,
                    haloOpacity: isDark ? 0.26 : 0.16
                )
            }
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.58, amplitudeFrac: 0.068, seed: seed, roughness: 0.76, crease: 0.28, crestColor: p.farRidge.opacity(isDark ? 0.72 : 0.46), baseColor: p.nearRidge.opacity(isDark ? 0.82 : 0.34), rimColor: p.horizonGlow, rimAlpha: 0.26, sunU: sunU, uScrollOffset: dFar)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.65, p: p, sunU: sunU, isDark: isDark, reflectMoon: true, phase: phase)
        }
    }
}

// MARK: - Unified Static-GPU Optical Horizon Preview for All 11 App Themes (Start Page, Theme Atelier & Settings)

struct QuranThemeHorizonPreview: View {
    let edition: QuranAppTheme
    let isDark: Bool
    var compact: Bool = false
    var fullScreenBackdrop: Bool = false

    var body: some View {
        let rt = edition.previewTokens(isDark: isDark)

        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            guard w > 8, h > 8 else { return }

            let skyGradColors: [Color]
            let horizonGlow: Color
            let farColor: Color
            let nearColor: Color
            let mistColor: Color
            let sunU: Double
            let seed: Double
            let roughness: Double
            let crease: Double
            let isPaperSubtle: Bool
            let isSeaHorizon: Bool
            let isDesertDune: Bool
            let showsHilal: Bool
            let showsStars: Bool

            switch edition {
            case .ivory:
                skyGradColors = [rt.canvas, rt.ambientGlow.opacity(isDark ? 0.55 : 0.45), rt.secondaryGlow.opacity(isDark ? 0.35 : 0.30)]
                horizonGlow = isDark ? Color(red: 0.38, green: 0.56, blue: 0.86) : Color(red: 0.90, green: 0.82, blue: 0.66)
                farColor = isDark ? Color(red: 0.24, green: 0.32, blue: 0.46) : Color(red: 0.72, green: 0.75, blue: 0.78)
                nearColor = isDark ? Color(red: 0.14, green: 0.18, blue: 0.28) : Color(red: 0.56, green: 0.60, blue: 0.66)
                mistColor = isDark ? Color(red: 0.52, green: 0.62, blue: 0.78) : Color.white
                sunU = 0.74; seed = 1.1; roughness = 0.48; crease = 0.04
                isPaperSubtle = true; isSeaHorizon = false; isDesertDune = false; showsHilal = false; showsStars = false

            case .linen:
                skyGradColors = [rt.canvas, rt.ambientGlow.opacity(isDark ? 0.58 : 0.48), rt.secondaryGlow.opacity(isDark ? 0.40 : 0.32)]
                horizonGlow = isDark ? Color(red: 0.84, green: 0.52, blue: 0.30) : Color(red: 0.92, green: 0.74, blue: 0.56)
                farColor = isDark ? Color(red: 0.34, green: 0.24, blue: 0.18) : Color(red: 0.76, green: 0.64, blue: 0.54)
                nearColor = isDark ? Color(red: 0.22, green: 0.15, blue: 0.11) : Color(red: 0.60, green: 0.46, blue: 0.36)
                mistColor = isDark ? Color(red: 0.66, green: 0.48, blue: 0.36) : Color(red: 0.98, green: 0.94, blue: 0.88)
                sunU = 0.30; seed = 2.9; roughness = 0.44; crease = 0.05
                isPaperSubtle = true; isSeaHorizon = false; isDesertDune = false; showsHilal = false; showsStars = false

            case .ink:
                skyGradColors = [rt.canvas, isDark ? Color(white: 0.12) : Color(white: 0.93), isDark ? Color(white: 0.08) : Color(white: 0.90)]
                horizonGlow = isDark ? Color(red: 0.78, green: 0.74, blue: 0.66) : Color(red: 0.86, green: 0.84, blue: 0.80)
                farColor = isDark ? Color(white: 0.26) : Color(white: 0.76)
                nearColor = isDark ? Color(white: 0.16) : Color(white: 0.62)
                mistColor = isDark ? Color(white: 0.42) : Color.white
                sunU = 0.66; seed = 4.3; roughness = 0.42; crease = 0.03
                isPaperSubtle = true; isSeaHorizon = false; isDesertDune = false; showsHilal = false; showsStars = false

            case .madinah:
                skyGradColors = isDark
                    ? [Color(red: 0.06, green: 0.11, blue: 0.09), Color(red: 0.10, green: 0.18, blue: 0.14), Color(red: 0.18, green: 0.24, blue: 0.18)]
                    : [Color(red: 0.94, green: 0.91, blue: 0.83), Color(red: 0.96, green: 0.92, blue: 0.81), Color(red: 0.95, green: 0.86, blue: 0.67)]
                horizonGlow = isDark ? Color(red: 0.82, green: 0.64, blue: 0.30) : Color(red: 0.96, green: 0.82, blue: 0.50)
                farColor = isDark ? Color(red: 0.14, green: 0.30, blue: 0.22) : Color(red: 0.48, green: 0.64, blue: 0.54)
                nearColor = isDark ? Color(red: 0.08, green: 0.20, blue: 0.14) : Color(red: 0.24, green: 0.46, blue: 0.36)
                mistColor = isDark ? Color(red: 0.48, green: 0.58, blue: 0.46) : Color(red: 0.98, green: 0.95, blue: 0.86)
                sunU = 0.72; seed = 5.4; roughness = 0.52; crease = 0.08
                isPaperSubtle = false; isSeaHorizon = false; isDesertDune = false; showsHilal = false; showsStars = false

            case .mist:
                skyGradColors = isDark
                    ? [Color(red: 0.05, green: 0.10, blue: 0.18), Color(red: 0.10, green: 0.18, blue: 0.29), Color(red: 0.18, green: 0.30, blue: 0.42)]
                    : [Color(red: 0.83, green: 0.90, blue: 0.97), Color(red: 0.90, green: 0.94, blue: 0.98), Color(red: 0.96, green: 0.93, blue: 0.86)]
                horizonGlow = isDark ? Color(red: 0.50, green: 0.68, blue: 0.88) : Color(red: 0.96, green: 0.94, blue: 0.88)
                farColor = isDark ? Color(red: 0.14, green: 0.25, blue: 0.38) : Color(red: 0.54, green: 0.68, blue: 0.80)
                nearColor = isDark ? Color(red: 0.08, green: 0.18, blue: 0.30) : Color(red: 0.26, green: 0.44, blue: 0.60)
                mistColor = isDark ? Color(red: 0.34, green: 0.50, blue: 0.68) : Color.white
                sunU = 0.64; seed = 6.2; roughness = 0.46; crease = 0.06
                isPaperSubtle = false; isSeaHorizon = true; isDesertDune = false; showsHilal = false; showsStars = false

            case .sage:
                skyGradColors = isDark
                    ? [Color(red: 0.06, green: 0.12, blue: 0.10), Color(red: 0.10, green: 0.20, blue: 0.16), Color(red: 0.16, green: 0.28, blue: 0.22)]
                    : [Color(red: 0.84, green: 0.91, blue: 0.87), Color(red: 0.90, green: 0.95, blue: 0.90), Color(red: 0.95, green: 0.93, blue: 0.84)]
                horizonGlow = isDark ? Color(red: 0.48, green: 0.72, blue: 0.56) : Color(red: 0.95, green: 0.93, blue: 0.78)
                farColor = isDark ? Color(red: 0.15, green: 0.30, blue: 0.23) : Color(red: 0.50, green: 0.66, blue: 0.56)
                nearColor = isDark ? Color(red: 0.08, green: 0.19, blue: 0.14) : Color(red: 0.26, green: 0.45, blue: 0.34)
                mistColor = isDark ? Color(red: 0.44, green: 0.60, blue: 0.50) : Color(red: 0.94, green: 0.97, blue: 0.93)
                sunU = 0.68; seed = 8.1; roughness = 0.60; crease = 0.10
                isPaperSubtle = false; isSeaHorizon = false; isDesertDune = false; showsHilal = false; showsStars = false

            case .dusk:
                skyGradColors = isDark
                    ? [Color(red: 0.08, green: 0.07, blue: 0.16), Color(red: 0.16, green: 0.13, blue: 0.26), Color(red: 0.32, green: 0.22, blue: 0.32)]
                    : [Color(red: 0.86, green: 0.84, blue: 0.95), Color(red: 0.93, green: 0.87, blue: 0.93), Color(red: 0.97, green: 0.84, blue: 0.76)]
                horizonGlow = isDark ? Color(red: 0.78, green: 0.52, blue: 0.48) : Color(red: 0.98, green: 0.78, blue: 0.64)
                farColor = isDark ? Color(red: 0.22, green: 0.18, blue: 0.34) : Color(red: 0.56, green: 0.50, blue: 0.68)
                nearColor = isDark ? Color(red: 0.11, green: 0.09, blue: 0.20) : Color(red: 0.34, green: 0.28, blue: 0.46)
                mistColor = isDark ? Color(red: 0.54, green: 0.42, blue: 0.58) : Color(red: 0.96, green: 0.90, blue: 0.88)
                sunU = 0.70; seed = 10.6; roughness = 0.80; crease = 0.42
                isPaperSubtle = false; isSeaHorizon = false; isDesertDune = false; showsHilal = false; showsStars = isDark

            case .dune:
                skyGradColors = isDark
                    ? [Color(red: 0.12, green: 0.09, blue: 0.09), Color(red: 0.24, green: 0.16, blue: 0.12), Color(red: 0.42, green: 0.26, blue: 0.16)]
                    : [Color(red: 0.93, green: 0.89, blue: 0.80), Color(red: 0.97, green: 0.89, blue: 0.74), Color(red: 0.98, green: 0.81, blue: 0.56)]
                horizonGlow = isDark ? Color(red: 0.88, green: 0.56, blue: 0.28) : Color(red: 0.99, green: 0.80, blue: 0.50)
                farColor = isDark ? Color(red: 0.42, green: 0.28, blue: 0.17) : Color(red: 0.80, green: 0.64, blue: 0.44)
                nearColor = isDark ? Color(red: 0.24, green: 0.15, blue: 0.10) : Color(red: 0.58, green: 0.40, blue: 0.24)
                mistColor = isDark ? Color(red: 0.72, green: 0.50, blue: 0.30) : Color(red: 0.99, green: 0.92, blue: 0.78)
                sunU = 0.76; seed = 12.2; roughness = 0.26; crease = 0.28
                isPaperSubtle = false; isSeaHorizon = false; isDesertDune = true; showsHilal = false; showsStars = false

            case .jumuah:
                skyGradColors = isDark
                    ? [Color(red: 0.05, green: 0.11, blue: 0.10), Color(red: 0.10, green: 0.20, blue: 0.16), Color(red: 0.20, green: 0.28, blue: 0.20)]
                    : [Color(red: 0.88, green: 0.93, blue: 0.89), Color(red: 0.95, green: 0.95, blue: 0.88), Color(red: 0.98, green: 0.89, blue: 0.66)]
                horizonGlow = isDark ? Color(red: 0.88, green: 0.70, blue: 0.34) : Color(red: 0.96, green: 0.84, blue: 0.48)
                farColor = isDark ? Color(red: 0.14, green: 0.32, blue: 0.24) : Color(red: 0.46, green: 0.66, blue: 0.56)
                nearColor = isDark ? Color(red: 0.08, green: 0.20, blue: 0.15) : Color(red: 0.22, green: 0.46, blue: 0.36)
                mistColor = isDark ? Color(red: 0.50, green: 0.64, blue: 0.52) : Color(red: 0.98, green: 0.96, blue: 0.88)
                sunU = 0.74; seed = 15.1; roughness = 0.56; crease = 0.10
                isPaperSubtle = false; isSeaHorizon = false; isDesertDune = false; showsHilal = false; showsStars = false

            case .ramadan:
                skyGradColors = isDark
                    ? [Color(red: 0.04, green: 0.07, blue: 0.16), Color(red: 0.09, green: 0.14, blue: 0.27), Color(red: 0.20, green: 0.20, blue: 0.28)]
                    : [Color(red: 0.94, green: 0.90, blue: 0.82), Color(red: 0.97, green: 0.91, blue: 0.78), Color(red: 0.97, green: 0.84, blue: 0.58)]
                horizonGlow = isDark ? Color(red: 0.90, green: 0.68, blue: 0.32) : Color(red: 0.96, green: 0.80, blue: 0.46)
                farColor = isDark ? Color(red: 0.14, green: 0.20, blue: 0.34) : Color(red: 0.58, green: 0.54, blue: 0.44)
                nearColor = isDark ? Color(red: 0.07, green: 0.11, blue: 0.21) : Color(red: 0.36, green: 0.32, blue: 0.26)
                mistColor = isDark ? Color(red: 0.52, green: 0.54, blue: 0.62) : Color(red: 0.99, green: 0.94, blue: 0.82)
                sunU = 0.76; seed = 17.8; roughness = 0.54; crease = 0.12
                isPaperSubtle = false; isSeaHorizon = false; isDesertDune = false; showsHilal = !compact; showsStars = isDark && !compact

            case .eid:
                skyGradColors = isDark
                    ? [Color(red: 0.05, green: 0.11, blue: 0.12), Color(red: 0.10, green: 0.21, blue: 0.19), Color(red: 0.20, green: 0.28, blue: 0.22)]
                    : [Color(red: 0.94, green: 0.93, blue: 0.88), Color(red: 0.96, green: 0.94, blue: 0.85), Color(red: 0.98, green: 0.88, blue: 0.68)]
                horizonGlow = isDark ? Color(red: 0.92, green: 0.76, blue: 0.42) : Color(red: 0.98, green: 0.86, blue: 0.56)
                farColor = isDark ? Color(red: 0.16, green: 0.32, blue: 0.29) : Color(red: 0.48, green: 0.66, blue: 0.60)
                nearColor = isDark ? Color(red: 0.09, green: 0.20, blue: 0.18) : Color(red: 0.24, green: 0.46, blue: 0.40)
                mistColor = isDark ? Color(red: 0.56, green: 0.66, blue: 0.56) : Color(red: 0.99, green: 0.97, blue: 0.90)
                sunU = 0.64; seed = 20.3; roughness = 0.52; crease = 0.08
                isPaperSubtle = false; isSeaHorizon = false; isDesertDune = false; showsHilal = false; showsStars = false
            }

            let horizonYFrac: CGFloat = fullScreenBackdrop ? 0.85 : (compact ? 0.66 : 0.62)

            // 1. Vertical optical sky gradient
            ctx.fill(
                Path(CGRect(x: 0, y: 0, width: w, height: h)),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: skyGradColors[0], location: 0.0),
                        .init(color: skyGradColors[1], location: Double(horizonYFrac * 0.76)),
                        .init(color: skyGradColors[2], location: 1.0)
                    ]),
                    startPoint: CGPoint(x: w * 0.5, y: 0),
                    endPoint: CGPoint(x: w * 0.5, y: h)
                )
            )

            // 2. Soft horizon light bloom
            let gx = w * CGFloat(sunU)
            let gy = h * horizonYFrac
            let gr = max(w, h) * (fullScreenBackdrop ? 0.62 : 0.78)
            ctx.fill(
                Path(ellipseIn: CGRect(x: gx - gr, y: gy - gr * 0.72, width: gr * 2, height: gr * 1.44)),
                with: .radialGradient(
                    Gradient(colors: [
                        horizonGlow.opacity(isPaperSubtle ? (isDark ? 0.14 : 0.18) : (isDark ? 0.24 : 0.34)),
                        .clear
                    ]),
                    center: CGPoint(x: gx, y: gy),
                    startRadius: 2,
                    endRadius: gr
                )
            )

            if showsStars {
                QuranHorizonOptics.drawPinpointStars(
                    ctx: &ctx,
                    w: w,
                    h: h,
                    seed: seed,
                    color: Color(red: 0.96, green: 0.95, blue: 0.91),
                    count: fullScreenBackdrop ? 14 : 7,
                    maxYFrac: fullScreenBackdrop ? 0.38 : 0.44,
                    baseAlpha: fullScreenBackdrop ? 0.58 : 0.72
                )
            }

            if showsHilal {
                let hilalR: CGFloat = fullScreenBackdrop ? 15 : 6.2
                let hilalPos = fullScreenBackdrop
                    ? CGPoint(x: w * 0.76, y: h * 0.17)
                    : CGPoint(x: w * 0.78, y: h * 0.28)
                QuranHorizonOptics.drawAstronomicalHilal(
                    ctx: &ctx,
                    center: hilalPos,
                    radius: hilalR,
                    tiltRadians: -0.50,
                    litColor: isDark ? Color(red: 0.97, green: 0.93, blue: 0.83) : rt.softGold.opacity(0.90),
                    earthshineOpacity: isDark ? 0.04 : 0.02,
                    haloOpacity: isDark ? 0.22 : 0.14
                )
            }

            if isPaperSubtle {
                let baseY: CGFloat = fullScreenBackdrop ? 0.87 : 0.76
                let pts = QuranHorizonOptics.sampleRidgePoints(w: w, h: h, baseYFrac: baseY, amplitudeFrac: fullScreenBackdrop ? 0.036 : 0.065, seed: seed, roughness: roughness, crease: crease, steps: fullScreenBackdrop ? 96 : 48)
                let poly = QuranHorizonOptics.closedTerrainPolygon(from: pts, w: w, h: h)
                ctx.fill(
                    poly,
                    with: .linearGradient(
                        Gradient(colors: [farColor.opacity(isDark ? 0.16 : 0.10), nearColor.opacity(isDark ? 0.06 : 0.03)]),
                        startPoint: CGPoint(x: w * 0.5, y: h * (baseY - 0.05)),
                        endPoint: CGPoint(x: w * 0.5, y: h)
                    )
                )
                ctx.stroke(
                    QuranHorizonOptics.smoothOpenContour(from: pts),
                    with: .color(horizonGlow.opacity(isDark ? 0.16 : 0.18)),
                    style: StrokeStyle(lineWidth: 0.55, lineCap: .round)
                )
            } else if isSeaHorizon {
                let wy = h * (fullScreenBackdrop ? 0.84 : 0.62)
                let headlandPts = QuranHorizonOptics.sampleRidgePoints(w: w, h: h, baseYFrac: fullScreenBackdrop ? 0.83 : 0.60, amplitudeFrac: fullScreenBackdrop ? 0.022 : 0.045, seed: seed, roughness: 0.48, crease: 0.05, steps: fullScreenBackdrop ? 88 : 44)
                ctx.fill(
                    QuranHorizonOptics.closedTerrainPolygon(from: headlandPts, w: w, h: h),
                    with: .color(farColor.opacity(isDark ? 0.34 : 0.24))
                )
                ctx.fill(
                    Path(CGRect(x: 0, y: wy, width: w, height: h - wy + 2)),
                    with: .linearGradient(
                        Gradient(colors: [horizonGlow.opacity(isDark ? 0.18 : 0.28), nearColor.opacity(isDark ? 0.44 : 0.32)]),
                        startPoint: CGPoint(x: w * 0.5, y: wy),
                        endPoint: CGPoint(x: w * 0.5, y: h)
                    )
                )
                let glintCount = fullScreenBackdrop ? 5 : 3
                for i in 0..<glintCount {
                    let t = Double(i) / Double(max(1, glintCount - 1))
                    let sy = wy + (h - wy) * CGFloat(0.16 + t * 0.66)
                    let hw = w * CGFloat(0.03 + t * 0.06)
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: gx - hw, y: sy, width: hw * 2, height: 1.0)),
                        with: .color(Color.white.opacity((isDark ? 0.16 : 0.30) * (1.0 - t * 0.45)))
                    )
                }
            } else if isDesertDune {
                let d1Y: CGFloat = fullScreenBackdrop ? 0.85 : 0.62
                let d2Y: CGFloat = fullScreenBackdrop ? 0.90 : 0.76
                for (idx, by) in [d1Y, d2Y].enumerated() {
                    let pts = QuranHorizonOptics.sampleRidgePoints(w: w, h: h, baseYFrac: by, amplitudeFrac: fullScreenBackdrop ? 0.042 : 0.095, seed: seed + Double(idx) * 2.5, roughness: 0.26, crease: 0.28, steps: fullScreenBackdrop ? 96 : 48)
                    let poly = QuranHorizonOptics.closedTerrainPolygon(from: pts, w: w, h: h)
                    let alphaScale = fullScreenBackdrop ? 0.32 : 0.70
                    ctx.fill(
                        poly,
                        with: .linearGradient(
                            Gradient(stops: [
                                .init(color: nearColor.opacity(alphaScale * (idx == 0 ? 0.55 : 0.85)), location: 0.0),
                                .init(color: farColor.opacity(alphaScale * (idx == 0 ? 0.70 : 0.90)), location: sunU)
                            ]),
                            startPoint: CGPoint(x: 0, y: h * by),
                            endPoint: CGPoint(x: w, y: h)
                        )
                    )
                    ctx.stroke(
                        QuranHorizonOptics.smoothOpenContour(from: pts),
                        with: .color(horizonGlow.opacity(fullScreenBackdrop ? 0.24 : 0.45)),
                        style: StrokeStyle(lineWidth: 0.65, lineCap: .round)
                    )
                }
            } else {
                let r1Y: CGFloat = fullScreenBackdrop ? 0.84 : 0.60
                let r2Y: CGFloat = fullScreenBackdrop ? 0.89 : 0.75
                let farPts = QuranHorizonOptics.sampleRidgePoints(w: w, h: h, baseYFrac: r1Y, amplitudeFrac: fullScreenBackdrop ? 0.046 : 0.10, seed: seed, roughness: roughness, crease: crease, steps: fullScreenBackdrop ? 96 : 48)
                let nearPts = QuranHorizonOptics.sampleRidgePoints(w: w, h: h, baseYFrac: r2Y, amplitudeFrac: fullScreenBackdrop ? 0.036 : 0.075, seed: seed + 2.8, roughness: max(0.38, roughness - 0.1), crease: max(0.0, crease - 0.1), steps: fullScreenBackdrop ? 96 : 48)
                let alphaMult = fullScreenBackdrop ? 0.36 : 0.72

                ctx.fill(
                    QuranHorizonOptics.closedTerrainPolygon(from: farPts, w: w, h: h),
                    with: .linearGradient(
                        Gradient(colors: [farColor.opacity(alphaMult * 0.72), mistColor.opacity(alphaMult * 0.16)]),
                        startPoint: CGPoint(x: w * 0.5, y: h * (r1Y - 0.06)),
                        endPoint: CGPoint(x: w * 0.5, y: h)
                    )
                )
                ctx.stroke(
                    QuranHorizonOptics.smoothOpenContour(from: farPts),
                    with: .color(horizonGlow.opacity(fullScreenBackdrop ? 0.20 : 0.34)),
                    style: StrokeStyle(lineWidth: 0.6, lineCap: .round)
                )
                ctx.fill(
                    QuranHorizonOptics.closedTerrainPolygon(from: nearPts, w: w, h: h),
                    with: .linearGradient(
                        Gradient(colors: [nearColor.opacity(alphaMult * 0.85), nearColor.opacity(alphaMult * 0.45)]),
                        startPoint: CGPoint(x: w * 0.5, y: h * (r2Y - 0.04)),
                        endPoint: CGPoint(x: w * 0.5, y: h)
                    )
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Handcrafted Optical Journal Paper Atmospheres (0.0% Continuous CPU, Zero AI Clip-Art!)

struct JournalPaperAtmosphereView: View {
    let atmosphere: JournalPaperAtmosphere
    let isDark: Bool
    var intensity: Double = 1.0

    var body: some View {
        if atmosphere == .none {
            Color.clear
                .allowsHitTesting(false)
        } else {
            Canvas(rendersAsynchronously: true) { ctx, size in
                let w = size.width
                let h = size.height
                guard w > 4, h > 4 else { return }
                let rect = CGRect(origin: .zero, size: size)
                let aScale = intensity

                let p = Self.palette(for: atmosphere, isDark: isDark)

                // 1. Soft watercolor sky wash (upper-to-lower seamless optical gradient)
                ctx.fill(
                    Path(rect),
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: p.skyTop.opacity(p.baseOpacity * aScale), location: 0.0),
                            .init(color: p.skyMid.opacity(p.baseOpacity * 0.88 * aScale), location: 0.56),
                            .init(color: p.skyHorizon.opacity(p.horizonOpacity * aScale), location: 1.0)
                        ]),
                        startPoint: CGPoint(x: w * 0.5, y: 0),
                        endPoint: CGPoint(x: w * 0.5, y: h)
                    )
                )

                // 2. Luminous atmospheric sun / dawn glow near horizon or upper corner
                let gx = w * p.glowU
                let gy = h * p.glowV
                let gR = max(w, h) * p.glowRadiusFrac
                ctx.fill(
                    Path(ellipseIn: CGRect(x: gx - gR, y: gy - gR, width: gR * 2, height: gR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            p.glow.opacity((isDark ? 0.24 : 0.34) * aScale),
                            p.glow.opacity((isDark ? 0.08 : 0.12) * aScale),
                            Color.clear
                        ]),
                        center: CGPoint(x: gx, y: gy),
                        startRadius: 2,
                        endRadius: gR
                    )
                )

                // 3. Celestial Hilal & delicate star dust for nocturnal / dawn themes
                if p.hasMoonAndStars {
                    let moonCenter = CGPoint(x: w * (atmosphere == .starlitLayl ? 0.78 : 0.76), y: h * 0.18)
                    let moonR = max(6.5, min(w, h) * 0.048)
                    QuranHorizonOptics.drawAstronomicalHilal(
                        ctx: &ctx,
                        center: moonCenter,
                        radius: moonR,
                        tiltRadians: -0.58,
                        litColor: p.glow.opacity(isDark ? 0.92 : 0.78),
                        earthshineOpacity: isDark ? 0.06 : 0.04,
                        haloOpacity: (isDark ? 0.22 : 0.14) * aScale
                    )
                    let starCount = min(34, max(10, Int((w * h) / 11000)))
                    for i in 0..<starCount {
                        let s1 = abs(sin(Double(i) * 12.9898 + p.seed * 4.13))
                        let s2 = abs(cos(Double(i) * 78.233 + p.seed * 2.71))
                        let sx = w * CGFloat(0.05 + s1 * 0.90)
                        let sy = h * CGFloat(0.04 + s2 * 0.44)
                        let sr = CGFloat(0.55 + (i % 3 == 0 ? 0.45 : 0.0))
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2)),
                            with: .color(p.glow.opacity((isDark ? 0.42 : 0.22) * (0.45 + 0.55 * s1) * aScale))
                        )
                    }
                }

                // 4. Delicate silver rain streaks for Silver Rain stationery
                if atmosphere == .silverRain {
                    let streaks = min(38, max(12, Int(w / 11)))
                    for i in 0..<streaks {
                        let rx = w * CGFloat(abs(sin(Double(i) * 19.37 + 1.4)))
                        let ry = h * CGFloat(abs(cos(Double(i) * 31.11 + 2.1)) * 0.88)
                        let len = max(14, h * 0.085)
                        var line = Path()
                        line.move(to: CGPoint(x: rx, y: ry))
                        line.addLine(to: CGPoint(x: rx - len * 0.16, y: ry + len))
                        ctx.stroke(
                            line,
                            with: .color(p.ridgeNear.opacity((isDark ? 0.16 : 0.14) * aScale)),
                            style: StrokeStyle(lineWidth: 0.65, lineCap: .round)
                        )
                    }
                }

                // 5. Warm subtle antique vellum edge vignette for Warm Parchment
                if atmosphere == .warmParchment {
                    let vigR = max(w, h) * 0.78
                    ctx.fill(
                        Path(rect),
                        with: .radialGradient(
                            Gradient(colors: [
                                Color.clear,
                                p.ridgeNear.opacity((isDark ? 0.20 : 0.16) * aScale)
                            ]),
                            center: CGPoint(x: w * 0.5, y: h * 0.48),
                            startRadius: vigR * 0.32,
                            endRadius: vigR
                        )
                    )
                }

                // 6. Optical sea water plane & glints OR multi-layered geological fBm ridges at lower edge
                if p.isSea {
                    let wy = h * 0.80
                    let headland = QuranHorizonOptics.sampleRidgePoints(
                        w: w, h: h, baseYFrac: 0.79, amplitudeFrac: 0.025,
                        seed: p.seed, roughness: 0.42, crease: 0.04, steps: 64
                    )
                    ctx.fill(
                        QuranHorizonOptics.closedTerrainPolygon(from: headland, w: w, h: h),
                        with: .color(p.ridgeFar.opacity((isDark ? 0.38 : 0.24) * aScale))
                    )
                    ctx.fill(
                        Path(CGRect(x: 0, y: wy, width: w, height: h - wy + 2)),
                        with: .linearGradient(
                            Gradient(colors: [
                                p.glow.opacity((isDark ? 0.16 : 0.22) * aScale),
                                p.ridgeNear.opacity((isDark ? 0.44 : 0.28) * aScale)
                            ]),
                            startPoint: CGPoint(x: w * 0.5, y: wy),
                            endPoint: CGPoint(x: w * 0.5, y: h)
                        )
                    )
                    for i in 0..<5 {
                        let t = Double(i) / 4.0
                        let sy = wy + (h - wy) * CGFloat(0.18 + t * 0.62)
                        let hw = w * CGFloat(0.035 + t * 0.08)
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: gx - hw, y: sy, width: hw * 2, height: 1.0)),
                            with: .color(Color.white.opacity((isDark ? 0.18 : 0.34) * (1.0 - t * 0.4) * aScale))
                        )
                    }
                } else if p.hasRidges {
                    let farPts = QuranHorizonOptics.sampleRidgePoints(
                        w: w, h: h, baseYFrac: 0.83, amplitudeFrac: p.ridgeAmp,
                        seed: p.seed, roughness: p.roughness, crease: p.crease, steps: 72
                    )
                    let nearPts = QuranHorizonOptics.sampleRidgePoints(
                        w: w, h: h, baseYFrac: 0.90, amplitudeFrac: p.ridgeAmp * 0.78,
                        seed: p.seed + 2.7, roughness: max(0.24, p.roughness - 0.12), crease: p.crease, steps: 72
                    )
                    ctx.fill(
                        QuranHorizonOptics.closedTerrainPolygon(from: farPts, w: w, h: h),
                        with: .linearGradient(
                            Gradient(colors: [
                                p.ridgeFar.opacity((isDark ? 0.40 : 0.24) * aScale),
                                p.skyHorizon.opacity((isDark ? 0.12 : 0.08) * aScale)
                            ]),
                            startPoint: CGPoint(x: w * 0.5, y: h * 0.76),
                            endPoint: CGPoint(x: w * 0.5, y: h)
                        )
                    )
                    ctx.stroke(
                        QuranHorizonOptics.smoothOpenContour(from: farPts),
                        with: .color(p.glow.opacity((isDark ? 0.22 : 0.30) * aScale)),
                        style: StrokeStyle(lineWidth: 0.65, lineCap: .round)
                    )
                    ctx.fill(
                        QuranHorizonOptics.closedTerrainPolygon(from: nearPts, w: w, h: h),
                        with: .linearGradient(
                            Gradient(colors: [
                                p.ridgeNear.opacity((isDark ? 0.48 : 0.28) * aScale),
                                p.ridgeNear.opacity((isDark ? 0.30 : 0.16) * aScale)
                            ]),
                            startPoint: CGPoint(x: w * 0.5, y: h * 0.84),
                            endPoint: CGPoint(x: w * 0.5, y: h)
                        )
                    )
                }

                // 7. Gentle central readability veil so body ink always pops crisply!
                ctx.fill(
                    Path(rect),
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: p.veil.opacity((isDark ? 0.16 : 0.18) * aScale), location: 0.0),
                            .init(color: p.veil.opacity((isDark ? 0.22 : 0.24) * aScale), location: 0.45),
                            .init(color: Color.clear, location: 0.88)
                        ]),
                        startPoint: CGPoint(x: w * 0.5, y: 0),
                        endPoint: CGPoint(x: w * 0.5, y: h)
                    )
                )
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private struct AtmospherePalette {
        let skyTop: Color
        let skyMid: Color
        let skyHorizon: Color
        let glow: Color
        let ridgeFar: Color
        let ridgeNear: Color
        let veil: Color
        let glowU: CGFloat
        let glowV: CGFloat
        let glowRadiusFrac: CGFloat
        let seed: Double
        let roughness: Double
        let crease: Double
        let ridgeAmp: CGFloat
        let baseOpacity: Double
        let horizonOpacity: Double
        let hasMoonAndStars: Bool
        let isSea: Bool
        let hasRidges: Bool
    }

    private static func palette(for atm: JournalPaperAtmosphere, isDark: Bool) -> AtmospherePalette {
        let veil: Color = isDark ? Color(red: 0.08, green: 0.09, blue: 0.11) : Color.white
        switch atm {
        case .none:
            return AtmospherePalette(skyTop: .clear, skyMid: .clear, skyHorizon: .clear, glow: .clear, ridgeFar: .clear, ridgeNear: .clear, veil: .clear, glowU: 0.5, glowV: 0.5, glowRadiusFrac: 0.3, seed: 1, roughness: 0.4, crease: 0, ridgeAmp: 0.04, baseOpacity: 0, horizonOpacity: 0, hasMoonAndStars: false, isSea: false, hasRidges: false)
        case .fajrMist:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.09, green: 0.12, blue: 0.19) : Color(red: 0.88, green: 0.92, blue: 0.97),
                skyMid: isDark ? Color(red: 0.13, green: 0.16, blue: 0.24) : Color(red: 0.93, green: 0.92, blue: 0.95),
                skyHorizon: isDark ? Color(red: 0.24, green: 0.22, blue: 0.26) : Color(red: 0.98, green: 0.90, blue: 0.84),
                glow: isDark ? Color(red: 0.94, green: 0.78, blue: 0.64) : Color(red: 0.98, green: 0.76, blue: 0.58),
                ridgeFar: isDark ? Color(red: 0.20, green: 0.24, blue: 0.35) : Color(red: 0.66, green: 0.72, blue: 0.84),
                ridgeNear: isDark ? Color(red: 0.13, green: 0.16, blue: 0.24) : Color(red: 0.50, green: 0.57, blue: 0.70),
                veil: veil, glowU: 0.52, glowV: 0.78, glowRadiusFrac: 0.58, seed: 1.7, roughness: 0.42, crease: 0.05, ridgeAmp: 0.045,
                baseOpacity: 0.86, horizonOpacity: 0.92, hasMoonAndStars: false, isSea: false, hasRidges: true
            )
        case .goldenSahara:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.18, green: 0.13, blue: 0.09) : Color(red: 0.98, green: 0.94, blue: 0.86),
                skyMid: isDark ? Color(red: 0.26, green: 0.18, blue: 0.11) : Color(red: 0.97, green: 0.89, blue: 0.76),
                skyHorizon: isDark ? Color(red: 0.36, green: 0.23, blue: 0.13) : Color(red: 0.94, green: 0.80, blue: 0.62),
                glow: isDark ? Color(red: 0.96, green: 0.74, blue: 0.44) : Color(red: 0.96, green: 0.70, blue: 0.38),
                ridgeFar: isDark ? Color(red: 0.44, green: 0.28, blue: 0.16) : Color(red: 0.82, green: 0.64, blue: 0.42),
                ridgeNear: isDark ? Color(red: 0.28, green: 0.18, blue: 0.10) : Color(red: 0.70, green: 0.50, blue: 0.30),
                veil: veil, glowU: 0.68, glowV: 0.72, glowRadiusFrac: 0.54, seed: 3.1, roughness: 0.26, crease: 0.28, ridgeAmp: 0.05,
                baseOpacity: 0.85, horizonOpacity: 0.95, hasMoonAndStars: false, isSea: false, hasRidges: true
            )
        case .moonlitLake:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.06, green: 0.09, blue: 0.16) : Color(red: 0.84, green: 0.89, blue: 0.95),
                skyMid: isDark ? Color(red: 0.09, green: 0.14, blue: 0.23) : Color(red: 0.86, green: 0.91, blue: 0.96),
                skyHorizon: isDark ? Color(red: 0.14, green: 0.20, blue: 0.30) : Color(red: 0.78, green: 0.86, blue: 0.94),
                glow: isDark ? Color(red: 0.88, green: 0.92, blue: 1.0) : Color(red: 0.98, green: 0.96, blue: 0.88),
                ridgeFar: isDark ? Color(red: 0.18, green: 0.26, blue: 0.38) : Color(red: 0.56, green: 0.68, blue: 0.82),
                ridgeNear: isDark ? Color(red: 0.10, green: 0.17, blue: 0.28) : Color(red: 0.42, green: 0.56, blue: 0.72),
                veil: veil, glowU: 0.76, glowV: 0.24, glowRadiusFrac: 0.50, seed: 4.9, roughness: 0.38, crease: 0.04, ridgeAmp: 0.03,
                baseOpacity: 0.90, horizonOpacity: 0.95, hasMoonAndStars: true, isSea: true, hasRidges: false
            )
        case .rawdahGarden:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.07, green: 0.14, blue: 0.12) : Color(red: 0.90, green: 0.95, blue: 0.92),
                skyMid: isDark ? Color(red: 0.09, green: 0.18, blue: 0.14) : Color(red: 0.86, green: 0.94, blue: 0.88),
                skyHorizon: isDark ? Color(red: 0.14, green: 0.24, blue: 0.18) : Color(red: 0.78, green: 0.89, blue: 0.81),
                glow: isDark ? Color(red: 0.72, green: 0.90, blue: 0.76) : Color(red: 0.92, green: 0.94, blue: 0.78),
                ridgeFar: isDark ? Color(red: 0.18, green: 0.34, blue: 0.26) : Color(red: 0.48, green: 0.68, blue: 0.56),
                ridgeNear: isDark ? Color(red: 0.10, green: 0.22, blue: 0.16) : Color(red: 0.34, green: 0.54, blue: 0.42),
                veil: veil, glowU: 0.32, glowV: 0.22, glowRadiusFrac: 0.56, seed: 6.2, roughness: 0.40, crease: 0.0, ridgeAmp: 0.045,
                baseOpacity: 0.88, horizonOpacity: 0.92, hasMoonAndStars: false, isSea: false, hasRidges: true
            )
        case .twinSeas:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.06, green: 0.13, blue: 0.19) : Color(red: 0.84, green: 0.92, blue: 0.97),
                skyMid: isDark ? Color(red: 0.08, green: 0.18, blue: 0.25) : Color(red: 0.86, green: 0.94, blue: 0.98),
                skyHorizon: isDark ? Color(red: 0.12, green: 0.24, blue: 0.32) : Color(red: 0.76, green: 0.89, blue: 0.96),
                glow: isDark ? Color(red: 0.64, green: 0.88, blue: 0.96) : Color(red: 0.98, green: 0.95, blue: 0.84),
                ridgeFar: isDark ? Color(red: 0.14, green: 0.30, blue: 0.40) : Color(red: 0.42, green: 0.68, blue: 0.82),
                ridgeNear: isDark ? Color(red: 0.08, green: 0.20, blue: 0.30) : Color(red: 0.26, green: 0.54, blue: 0.72),
                veil: veil, glowU: 0.48, glowV: 0.76, glowRadiusFrac: 0.56, seed: 7.4, roughness: 0.34, crease: 0.0, ridgeAmp: 0.025,
                baseOpacity: 0.88, horizonOpacity: 0.94, hasMoonAndStars: false, isSea: true, hasRidges: false
            )
        case .lavenderDusk:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.13, green: 0.10, blue: 0.20) : Color(red: 0.92, green: 0.90, blue: 0.97),
                skyMid: isDark ? Color(red: 0.20, green: 0.15, blue: 0.27) : Color(red: 0.94, green: 0.89, blue: 0.95),
                skyHorizon: isDark ? Color(red: 0.28, green: 0.19, blue: 0.28) : Color(red: 0.96, green: 0.85, blue: 0.88),
                glow: isDark ? Color(red: 0.88, green: 0.74, blue: 0.96) : Color(red: 0.98, green: 0.78, blue: 0.84),
                ridgeFar: isDark ? Color(red: 0.28, green: 0.22, blue: 0.38) : Color(red: 0.66, green: 0.58, blue: 0.76),
                ridgeNear: isDark ? Color(red: 0.18, green: 0.14, blue: 0.26) : Color(red: 0.50, green: 0.42, blue: 0.62),
                veil: veil, glowU: 0.44, glowV: 0.76, glowRadiusFrac: 0.56, seed: 8.8, roughness: 0.44, crease: 0.06, ridgeAmp: 0.044,
                baseOpacity: 0.86, horizonOpacity: 0.94, hasMoonAndStars: false, isSea: false, hasRidges: true
            )
        case .starlitLayl:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.04, green: 0.05, blue: 0.11) : Color(red: 0.79, green: 0.83, blue: 0.92),
                skyMid: isDark ? Color(red: 0.07, green: 0.09, blue: 0.18) : Color(red: 0.84, green: 0.87, blue: 0.94),
                skyHorizon: isDark ? Color(red: 0.11, green: 0.14, blue: 0.25) : Color(red: 0.86, green: 0.87, blue: 0.94),
                glow: isDark ? Color(red: 0.95, green: 0.86, blue: 0.64) : Color(red: 0.98, green: 0.90, blue: 0.68),
                ridgeFar: isDark ? Color(red: 0.15, green: 0.19, blue: 0.32) : Color(red: 0.54, green: 0.60, blue: 0.76),
                ridgeNear: isDark ? Color(red: 0.09, green: 0.11, blue: 0.20) : Color(red: 0.38, green: 0.44, blue: 0.62),
                veil: veil, glowU: 0.78, glowV: 0.18, glowRadiusFrac: 0.48, seed: 10.2, roughness: 0.46, crease: 0.08, ridgeAmp: 0.048,
                baseOpacity: 0.92, horizonOpacity: 0.96, hasMoonAndStars: true, isSea: false, hasRidges: true
            )
        case .oliveHighland:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.11, green: 0.13, blue: 0.09) : Color(red: 0.94, green: 0.95, blue: 0.90),
                skyMid: isDark ? Color(red: 0.15, green: 0.18, blue: 0.12) : Color(red: 0.91, green: 0.93, blue: 0.86),
                skyHorizon: isDark ? Color(red: 0.21, green: 0.24, blue: 0.16) : Color(red: 0.86, green: 0.88, blue: 0.78),
                glow: isDark ? Color(red: 0.88, green: 0.84, blue: 0.62) : Color(red: 0.96, green: 0.92, blue: 0.72),
                ridgeFar: isDark ? Color(red: 0.27, green: 0.32, blue: 0.20) : Color(red: 0.60, green: 0.66, blue: 0.48),
                ridgeNear: isDark ? Color(red: 0.17, green: 0.22, blue: 0.13) : Color(red: 0.44, green: 0.50, blue: 0.34),
                veil: veil, glowU: 0.72, glowV: 0.22, glowRadiusFrac: 0.52, seed: 11.9, roughness: 0.36, crease: 0.02, ridgeAmp: 0.044,
                baseOpacity: 0.86, horizonOpacity: 0.92, hasMoonAndStars: false, isSea: false, hasRidges: true
            )
        case .silverRain:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.10, green: 0.12, blue: 0.15) : Color(red: 0.89, green: 0.91, blue: 0.94),
                skyMid: isDark ? Color(red: 0.13, green: 0.16, blue: 0.20) : Color(red: 0.91, green: 0.93, blue: 0.96),
                skyHorizon: isDark ? Color(red: 0.17, green: 0.21, blue: 0.26) : Color(red: 0.85, green: 0.89, blue: 0.93),
                glow: isDark ? Color(red: 0.80, green: 0.86, blue: 0.94) : Color(red: 0.98, green: 0.99, blue: 1.0),
                ridgeFar: isDark ? Color(red: 0.24, green: 0.29, blue: 0.36) : Color(red: 0.60, green: 0.66, blue: 0.74),
                ridgeNear: isDark ? Color(red: 0.18, green: 0.22, blue: 0.29) : Color(red: 0.46, green: 0.53, blue: 0.62),
                veil: veil, glowU: 0.50, glowV: 0.18, glowRadiusFrac: 0.62, seed: 13.4, roughness: 0.40, crease: 0.0, ridgeAmp: 0.036,
                baseOpacity: 0.88, horizonOpacity: 0.92, hasMoonAndStars: false, isSea: false, hasRidges: true
            )
        case .andalusDawn:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.17, green: 0.11, blue: 0.11) : Color(red: 0.98, green: 0.93, blue: 0.90),
                skyMid: isDark ? Color(red: 0.24, green: 0.15, blue: 0.13) : Color(red: 0.97, green: 0.88, blue: 0.82),
                skyHorizon: isDark ? Color(red: 0.33, green: 0.21, blue: 0.16) : Color(red: 0.95, green: 0.82, blue: 0.72),
                glow: isDark ? Color(red: 0.95, green: 0.72, blue: 0.56) : Color(red: 0.96, green: 0.72, blue: 0.54),
                ridgeFar: isDark ? Color(red: 0.42, green: 0.26, blue: 0.22) : Color(red: 0.78, green: 0.56, blue: 0.46),
                ridgeNear: isDark ? Color(red: 0.26, green: 0.16, blue: 0.14) : Color(red: 0.62, green: 0.42, blue: 0.34),
                veil: veil, glowU: 0.28, glowV: 0.76, glowRadiusFrac: 0.54, seed: 14.8, roughness: 0.38, crease: 0.06, ridgeAmp: 0.044,
                baseOpacity: 0.86, horizonOpacity: 0.94, hasMoonAndStars: false, isSea: false, hasRidges: true
            )
        case .warmParchment:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.15, green: 0.13, blue: 0.10) : Color(red: 0.97, green: 0.94, blue: 0.88),
                skyMid: isDark ? Color(red: 0.18, green: 0.15, blue: 0.11) : Color(red: 0.95, green: 0.91, blue: 0.82),
                skyHorizon: isDark ? Color(red: 0.22, green: 0.18, blue: 0.13) : Color(red: 0.91, green: 0.85, blue: 0.74),
                glow: isDark ? Color(red: 0.90, green: 0.78, blue: 0.56) : Color(red: 1.0, green: 0.96, blue: 0.86),
                ridgeFar: isDark ? Color(red: 0.30, green: 0.24, blue: 0.16) : Color(red: 0.72, green: 0.62, blue: 0.46),
                ridgeNear: isDark ? Color(red: 0.22, green: 0.17, blue: 0.11) : Color(red: 0.60, green: 0.50, blue: 0.36),
                veil: veil, glowU: 0.50, glowV: 0.35, glowRadiusFrac: 0.68, seed: 16.0, roughness: 0.30, crease: 0.0, ridgeAmp: 0.02,
                baseOpacity: 0.90, horizonOpacity: 0.96, hasMoonAndStars: false, isSea: false, hasRidges: false
            )
        case .sakinaBlossom:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.16, green: 0.11, blue: 0.15) : Color(red: 0.97, green: 0.92, blue: 0.94),
                skyMid: isDark ? Color(red: 0.22, green: 0.15, blue: 0.19) : Color(red: 0.98, green: 0.90, blue: 0.91),
                skyHorizon: isDark ? Color(red: 0.28, green: 0.19, blue: 0.22) : Color(red: 0.96, green: 0.84, blue: 0.85),
                glow: isDark ? Color(red: 0.96, green: 0.76, blue: 0.82) : Color(red: 0.98, green: 0.78, blue: 0.82),
                ridgeFar: isDark ? Color(red: 0.34, green: 0.22, blue: 0.28) : Color(red: 0.78, green: 0.60, blue: 0.66),
                ridgeNear: isDark ? Color(red: 0.22, green: 0.14, blue: 0.19) : Color(red: 0.64, green: 0.46, blue: 0.52),
                veil: veil, glowU: 0.62, glowV: 0.74, glowRadiusFrac: 0.56, seed: 17.5, roughness: 0.38, crease: 0.04, ridgeAmp: 0.040,
                baseOpacity: 0.86, horizonOpacity: 0.92, hasMoonAndStars: false, isSea: false, hasRidges: true
            )
        case .cypressValley:
            return AtmospherePalette(
                skyTop: isDark ? Color(red: 0.07, green: 0.11, blue: 0.12) : Color(red: 0.87, green: 0.92, blue: 0.92),
                skyMid: isDark ? Color(red: 0.09, green: 0.15, blue: 0.16) : Color(red: 0.86, green: 0.92, blue: 0.90),
                skyHorizon: isDark ? Color(red: 0.13, green: 0.21, blue: 0.21) : Color(red: 0.80, green: 0.88, blue: 0.85),
                glow: isDark ? Color(red: 0.74, green: 0.90, blue: 0.86) : Color(red: 0.95, green: 0.97, blue: 0.90),
                ridgeFar: isDark ? Color(red: 0.16, green: 0.28, blue: 0.28) : Color(red: 0.44, green: 0.62, blue: 0.60),
                ridgeNear: isDark ? Color(red: 0.09, green: 0.19, blue: 0.19) : Color(red: 0.30, green: 0.48, blue: 0.46),
                veil: veil, glowU: 0.36, glowV: 0.76, glowRadiusFrac: 0.54, seed: 19.2, roughness: 0.52, crease: 0.18, ridgeAmp: 0.056,
                baseOpacity: 0.88, horizonOpacity: 0.94, hasMoonAndStars: false, isSea: false, hasRidges: true
            )
        }
    }
}

struct JournalAtmosphereSwatchThumbnail: View {
    let atmosphere: JournalPaperAtmosphere
    let isDark: Bool
    let baseColor: Color

    var body: some View {
        ZStack {
            baseColor
            if atmosphere != .none {
                JournalPaperAtmosphereView(atmosphere: atmosphere, isDark: isDark, intensity: 1.0)
            }
        }
    }
}
