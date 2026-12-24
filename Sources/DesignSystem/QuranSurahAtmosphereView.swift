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

// MARK: - 114-Surah Chromatic & Theme-Adaptive Harmonics (Every Surah 1..114 Distinct + Light/Dark Theme Harmonized!)

private enum SurahColorHarmonics {
    struct RGBA: Sendable {
        var r: Double
        var g: Double
        var b: Double
        var a: Double

        static func from(_ color: Color, isDark: Bool) -> RGBA {
            let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
            let ui = UIColor(color).resolvedColor(with: traits)
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            if ui.getRed(&r, green: &g, blue: &b, alpha: &a) {
                return RGBA(r: Double(r), g: Double(g), b: Double(b), a: Double(a))
            }
            var w: CGFloat = 0
            if ui.getWhite(&w, alpha: &a) {
                return RGBA(r: Double(w), g: Double(w), b: Double(w), a: Double(a))
            }
            return RGBA(r: 0.5, g: 0.5, b: 0.5, a: 1.0)
        }

        func mixed(with other: RGBA, amount t: Double) -> RGBA {
            let k = min(1.0, max(0.0, t))
            return RGBA(
                r: r * (1.0 - k) + other.r * k,
                g: g * (1.0 - k) + other.g * k,
                b: b * (1.0 - k) + other.b * k,
                a: 1.0
            )
        }

        func shiftedHSB(hueDelta: Double, satScale: Double, brightDelta: Double) -> RGBA {
            let ui = UIColor(red: CGFloat(min(1, max(0, r))), green: CGFloat(min(1, max(0, g))), blue: CGFloat(min(1, max(0, b))), alpha: 1.0)
            var h: CGFloat = 0, s: CGFloat = 0, v: CGFloat = 0, a: CGFloat = 0
            guard ui.getHue(&h, saturation: &s, brightness: &v, alpha: &a) else { return self }
            var nextH = Double(h) + hueDelta
            nextH = nextH - floor(nextH)
            let nextS = min(0.96, max(0.03, Double(s) * satScale))
            let nextV = min(0.99, max(0.04, Double(v) + brightDelta))
            let out = UIColor(hue: CGFloat(nextH), saturation: CGFloat(nextS), brightness: CGFloat(nextV), alpha: 1.0)
            var nr: CGFloat = 0, ng: CGFloat = 0, nb: CGFloat = 0, na: CGFloat = 0
            out.getRed(&nr, green: &ng, blue: &nb, alpha: &na)
            return RGBA(r: Double(nr), g: Double(ng), b: Double(nb), a: 1.0)
        }

        var color: Color {
            Color(red: min(1, max(0, r)), green: min(1, max(0, g)), blue: min(1, max(0, b)))
        }
    }

    static func harmonize(
        base p: SurahHorizonPalette,
        surahNumber: Int,
        isDark: Bool,
        tokens: QuranThemeTokens
    ) -> SurahHorizonPalette {
        let n = Double(max(1, min(114, surahNumber)))
        // Low-discrepancy golden-ratio sequence keeps all 114 Surahs distinct while anchoring deeply to the active theme & Light/Dark mode!
        let phi1 = fmod(n * 0.6180339887, 1.0)
        let phi2 = fmod(n * 0.3819660113 + 0.17, 1.0)
        let phi3 = fmod(n * 0.7548776662 + 0.31, 1.0)

        let hueDelta = (phi1 - 0.5) * 0.14         // Subtle ±50° organic shift so colors stay deeply loyal to the active theme
        let glowHueDelta = (phi2 - 0.5) * 0.11
        let brightDelta = (phi2 - 0.5) * (isDark ? 0.038 : 0.045)

        let canvasRGB = RGBA.from(tokens.canvas, isDark: isDark)
        let surfaceRGB = RGBA.from(tokens.elevatedSurface, isDark: isDark)
        let accentRGB = RGBA.from(tokens.accent, isDark: isDark)
        let goldRGB = RGBA.from(tokens.softGold, isDark: isDark)

        // Detect low-chroma editorial themes (e.g. Ink / Ivory) so saturation automatically calms down to match the theme's character!
        let accentMax = max(accentRGB.r, max(accentRGB.g, accentRGB.b))
        let accentMin = min(accentRGB.r, min(accentRGB.g, accentRGB.b))
        let accentChroma = accentMax - accentMin
        let themeSatFactor = (accentChroma < 0.14) ? 0.42 : (0.82 + min(0.28, accentChroma * 0.45))
        let satScale = (0.88 + phi3 * 0.20) * themeSatFactor

        let zenith = RGBA.from(p.skyZenith, isDark: isDark)
            .shiftedHSB(hueDelta: hueDelta, satScale: satScale, brightDelta: brightDelta)
            .mixed(with: canvasRGB, amount: isDark ? 0.38 : 0.36)
            .mixed(with: accentRGB, amount: isDark ? 0.16 : 0.11)

        let mid = RGBA.from(p.skyMid, isDark: isDark)
            .shiftedHSB(hueDelta: hueDelta * 0.85, satScale: satScale, brightDelta: brightDelta * 0.8)
            .mixed(with: surfaceRGB, amount: isDark ? 0.34 : 0.32)
            .mixed(with: accentRGB, amount: isDark ? 0.14 : 0.10)

        let glow = RGBA.from(p.horizonGlow, isDark: isDark)
            .shiftedHSB(hueDelta: glowHueDelta, satScale: min(1.14, satScale * 1.04), brightDelta: 0)
            .mixed(with: goldRGB, amount: isDark ? 0.28 : 0.24)
            .mixed(with: accentRGB, amount: isDark ? 0.14 : 0.12)

        let far = RGBA.from(p.farRidge, isDark: isDark)
            .shiftedHSB(hueDelta: hueDelta * 0.90, satScale: satScale, brightDelta: brightDelta * 0.6)
            .mixed(with: accentRGB, amount: isDark ? 0.24 : 0.20)
            .mixed(with: surfaceRGB, amount: isDark ? 0.16 : 0.14)

        let near = RGBA.from(p.nearRidge, isDark: isDark)
            .shiftedHSB(hueDelta: hueDelta * 0.85, satScale: satScale, brightDelta: brightDelta * 0.5)
            .mixed(with: accentRGB, amount: isDark ? 0.22 : 0.18)
            .mixed(with: canvasRGB, amount: isDark ? 0.20 : 0.12)

        let water = RGBA.from(p.waterOrMist, isDark: isDark)
            .shiftedHSB(hueDelta: (hueDelta + glowHueDelta) * 0.5, satScale: satScale, brightDelta: brightDelta * 0.5)
            .mixed(with: accentRGB, amount: isDark ? 0.22 : 0.16)
            .mixed(with: surfaceRGB, amount: isDark ? 0.16 : 0.16)

        return SurahHorizonPalette(
            skyZenith: zenith.color,
            skyMid: mid.color,
            horizonGlow: glow.color,
            farRidge: far.color,
            nearRidge: near.color,
            waterOrMist: water.color
        )
    }
}

private struct SurahHorizonSpec: Sendable {
    let biome: SurahHorizonBiome
    let light: SurahHorizonPalette
    let dark: SurahHorizonPalette

    static func resolved(
        for surahNumber: Int,
        isDark: Bool,
        tokens: QuranThemeTokens
    ) -> (spec: SurahHorizonSpec, palette: SurahHorizonPalette, sunU: Double) {
        let clamped = max(1, min(114, surahNumber))
        let baseSpec = spec(for: clamped)
        let rawPalette = isDark ? baseSpec.dark : baseSpec.light
        let harmonized = SurahColorHarmonics.harmonize(
            base: rawPalette,
            surahNumber: clamped,
            isDark: isDark,
            tokens: tokens
        )
        // Spread celestial azimuth across 0.24 ... 0.84 so sun/moon placement varies organically across all 114 Surahs
        let sunU = 0.24 + fmod(Double(clamped) * 0.6180339887 + 0.19, 0.60)
        return (baseSpec, harmonized, sunU)
    }

    static func spec(for surahNumber: Int) -> SurahHorizonSpec {
        let n = max(1, min(114, surahNumber))
        switch n {
        case 1, 3, 36, 48, 62, 73, 94, 98, 110:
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

        case 2, 4, 6, 21, 33, 49, 58, 60, 65, 66, 87:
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

        case 14, 16, 23, 31, 39, 56, 68, 69, 80, 95:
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

        case 7, 15, 38, 40, 41, 50, 52, 57, 59, 61, 70, 78, 84, 90, 99, 105:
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

        case 9, 12, 22, 27, 46, 51, 88, 91, 93, 100, 101, 102, 103, 104, 106, 111:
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

        case 10, 11, 25, 26, 28, 30, 32, 42, 54, 71, 79, 81, 82:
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

        case 5, 19, 34, 37, 47, 75, 76, 107, 108:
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

        case 8, 13, 29, 35, 43, 44, 45, 74, 77:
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
    var isStaticSnapshot: Bool = false
    var showReadabilityVeil: Bool = true

    @ObservedObject private var chrome = QuranChromeOrchestrator.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var isThermalResting: Bool = false
    @State private var restTask: Task<Void, Never>? = nil

    private func wakeAmbientWindow() {
        restTask?.cancel()
        if isThermalResting {
            isThermalResting = false
        }
        restTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 5_500_000_000)
            guard !Task.isCancelled else { return }
            isThermalResting = true
        }
    }

    var body: some View {
        let clampedNum = max(1, min(114, surahNumber))
        let resolved = SurahHorizonSpec.resolved(for: clampedNum, isDark: isDark, tokens: tokens)
        let spec = resolved.spec
        let palette = resolved.palette
        let seed = Double(clampedNum) * 1.6180339887
        let sunU = resolved.sunU
        let effectivePaused = isPaused
            || chrome.activeDrawerCount > 0
            || chrome.isAnyScrollActive
            || scenePhase != .active
            || isThermalResting

        ZStack {
            if isStaticSnapshot {
                // Direct synchronous Canvas pass for 3× ImageRenderer Share Card exports (TimelineView is skipped so snapshots never render blank!)
                Canvas { ctx, sz in
                    let staticPhase: Double = 2.4 + Double(clampedNum) * 0.37
                    let liveSunU = sunU + 0.03 * sin(staticPhase * 0.34 + seed)
                    drawHorizonLandscape(
                        spec: spec,
                        palette: palette,
                        surahNumber: clampedNum,
                        ctx: &ctx,
                        size: sz,
                        seed: seed,
                        sunU: liveSunU,
                        phase: staticPhase,
                        isDark: isDark
                    )
                    drawAnimatedAtmosphericMotion(
                        spec: spec,
                        palette: palette,
                        surahNumber: clampedNum,
                        ctx: &ctx,
                        size: sz,
                        seed: seed,
                        sunU: liveSunU,
                        phase: staticPhase,
                        isDark: isDark
                    )
                }
            } else {
                // Ultra-Light 15fps Living Seascape, Air & Celestial Canvas — Pauses Instantly During Drawers/Scroll & Auto-Rests After 5.5s to 0.0% GPU/CPU!
                TimelineView(.animation(minimumInterval: 1.0 / 15.0, paused: effectivePaused)) { timeline in
                    let phase = timeline.date.timeIntervalSinceReferenceDate
                    let liveSunU = sunU + 0.045 * sin(phase * 0.34 + seed)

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
                            surahNumber: clampedNum,
                            ctx: &ctx,
                            size: sz,
                            seed: seed,
                            sunU: liveSunU,
                            phase: phase,
                            isDark: isDark
                        )
                    }
                }
                .onAppear {
                    if !isPaused { wakeAmbientWindow() }
                }
                .onChange(of: surahNumber) { _, _ in
                    if !isPaused { wakeAmbientWindow() }
                }
                .onChange(of: isDark) { _, _ in
                    if !isPaused { wakeAmbientWindow() }
                }
                .onChange(of: isPaused) { _, nextPaused in
                    if nextPaused {
                        restTask?.cancel()
                    } else {
                        wakeAmbientWindow()
                    }
                }
                .onDisappear {
                    restTask?.cancel()
                    restTask = nil
                }
            }

            if showReadabilityVeil {
                // Balanced Zone Readability Veil (Keeps Living Seascape & Sky Vivid While Grounding Left Typography!)
                LinearGradient(
                    stops: [
                        .init(color: tokens.elevatedSurface.opacity(isDark ? 0.24 : 0.28), location: 0.0),
                        .init(color: tokens.elevatedSurface.opacity(isDark ? 0.11 : 0.14), location: 0.48),
                        .init(color: tokens.elevatedSurface.opacity(isDark ? 0.02 : 0.03), location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Pure optical atmospheric & water micro-dynamics (Zero trapezoid beam triangles, zero floating polka-dot motes, zero straight rain dashes!).
    private func drawAnimatedAtmosphericMotion(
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

        // 1. High-Altitude Wispy Cirrus Air Filaments gliding smoothly across the upper troposphere
        drawHighCirrusFilaments(
            ctx: &ctx,
            w: w,
            h: h,
            p: p,
            seed: seed,
            phase: phase,
            isDark: isDark,
            strength: spec.biome == .nocturneMirrorLake ? 0.14 : 0.28
        )

        // 2. Multi-Cell Feathered Atmospheric Mist & Troposphere Cloud Drift
        let driftBankCount = (spec.biome == .mistyPastureHighlands || spec.biome == .silverRainMistValley) ? 3 : 2
        for idx in 0..<driftBankCount {
            let speed = 7.5 + Double(idx) * 3.8
            let bankW = w * CGFloat(0.46 + Double(idx % 2) * 0.16)
            let span = Double(w + bankW * 1.5)
            let rawX = fmod(phase * speed + seed * 37.0 + Double(idx) * (span / Double(max(1, driftBankCount))), span)
            let cx = CGFloat(rawX) - bankW * 0.75
            let cy = h * (0.21 + CGFloat(idx) * 0.17 + CGFloat(0.015 * sin(phase * 0.48 + Double(idx) * 1.4)))
            let bankH = h * CGFloat(0.14 + Double(idx) * 0.025)
            let alpha = (isDark ? 0.14 : 0.23) * (0.82 + 0.18 * sin(phase * 0.56 + Double(idx) * 1.7))

            drawMultiCellCloudBank(
                ctx: &ctx,
                center: CGPoint(x: cx, y: cy),
                width: bankW,
                height: bankH,
                litColor: isDark ? p.horizonGlow : Color.white,
                shadeColor: isDark ? p.waterOrMist : p.skyMid,
                alpha: alpha,
                seed: seed + Double(idx) * 3.7
            )
        }

        // 3. Natural Biome-Specific Surface Optics (Capillary Sea Shimmer, Raindrop Surface Ripples, or Desert Wind Haze)
        switch spec.biome {
        case .silverRainMistValley:
            // Delicate concentric perspective raindrop ripples expanding & fading naturally on calm slate waters
            let wy = h * 0.58
            let wh = max(14, h - wy)
            for i in 0..<11 {
                let fi = Double(i)
                let life = fmod(phase * (0.28 + fmod(fi * 0.043, 0.12)) + fi * 0.19, 1.0)
                let depthFrac = CGFloat(fmod(0.12 + fi * 0.6180339 + seed * 0.07, 0.84))
                let rx = w * CGFloat(fmod(0.08 + fi * 0.381966 + seed * 0.11, 0.86))
                let ry = wy + wh * depthFrac
                let perspectiveScale = 0.45 + depthFrac * 0.95
                let radX = w * 0.055 * CGFloat(life) * perspectiveScale
                let radY = radX * 0.24
                let fade = (1.0 - life) * sin(min(1.0, life * 2.2) * .pi * 0.5)
                let ringRect = CGRect(x: rx - radX, y: ry - radY, width: radX * 2, height: radY * 2)
                ctx.stroke(
                    Path(ellipseIn: ringRect),
                    with: .color((isDark ? p.horizonGlow : Color.white).opacity((isDark ? 0.26 : 0.38) * fade)),
                    lineWidth: 0.65
                )
            }

        case .sculptedDesertErgs:
            // Fine wind-blown golden sand-mist veil skimming along dune crests (zero floating dots!)
            for idx in 0..<2 {
                let yBase = h * (0.62 + CGFloat(idx) * 0.15)
                let pts = QuranHorizonOptics.sampleRidgePoints(
                    w: w,
                    h: h,
                    baseYFrac: yBase / max(1, h),
                    amplitudeFrac: 0.032,
                    seed: seed + Double(idx) * 4.1,
                    roughness: 0.24,
                    steps: 48,
                    uScrollOffset: phase * (0.045 + Double(idx) * 0.02),
                    waveRippleAmp: 0.008,
                    wavePhase: phase * 1.15
                )
                ctx.stroke(
                    QuranHorizonOptics.smoothOpenContour(from: pts),
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: p.horizonGlow.opacity(isDark ? 0.20 : 0.32), location: min(0.92, max(0.15, sunU))),
                            .init(color: .clear, location: 1.0)
                        ]),
                        startPoint: CGPoint(x: 0, y: yBase),
                        endPoint: CGPoint(x: w, y: yBase)
                    ),
                    style: StrokeStyle(lineWidth: 5.5, lineCap: .round)
                )
            }

        case .mistyPastureHighlands, .twilightAlpinePeaks:
            // High-altitude atmospheric air glow & subtle astronomical stars in upper twilight sky
            if isDark || spec.biome == .twilightAlpinePeaks {
                QuranHorizonOptics.drawPinpointStars(
                    ctx: &ctx,
                    w: w,
                    h: h,
                    seed: seed + 1.1,
                    color: Color.white,
                    count: 22,
                    maxYFrac: 0.40,
                    baseAlpha: isDark ? 0.82 : 0.36,
                    timePhase: phase * 1.4
                )
            }

        default:
            // Living celestial stars on nocturnal, Fajr pre-dawn, or Dark Mode coastal/sea skies
            if isDark || spec.biome == .nocturneMirrorLake || spec.biome == .fajrGorgeAndLight {
                let starCount = (spec.biome == .nocturneMirrorLake) ? 28 : 18
                let starAlpha: Double = (spec.biome == .nocturneMirrorLake)
                    ? (isDark ? 0.90 : 0.44)
                    : (isDark ? 0.72 : 0.26)
                QuranHorizonOptics.drawPinpointStars(
                    ctx: &ctx,
                    w: w,
                    h: h,
                    seed: seed + 1.4,
                    color: Color.white,
                    count: starCount,
                    maxYFrac: 0.45,
                    baseAlpha: starAlpha,
                    timePhase: phase * 1.45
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
        let resolved = SurahHorizonSpec.resolved(for: clamped, isDark: isDark, tokens: tokens)
        let spec = resolved.spec
        let p = resolved.palette
        let sunU = resolved.sunU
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
            case .goldenDawnValleys, .amberTerraceHills, .tranquilSeaHorizon, .twinSeasConfluence, .emeraldRiverEstuary, .silverRainMistValley, .fajrGorgeAndLight, .nocturneMirrorLake:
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

    // MARK: - Photographic Seascape, Stratosphere Air, Solar & Lunar Optical Primitives

    /// Silky continuous atmospheric air-strata ribbon (replaces multi-ellipse vector cloud puffs with real optical mist strata!).
    private func drawMultiCellCloudBank(
        ctx: inout GraphicsContext,
        center: CGPoint,
        width: CGFloat,
        height: CGFloat,
        litColor: Color,
        shadeColor: Color,
        alpha: Double,
        seed: Double
    ) {
        guard alpha > 0.004, width > 12, height > 4 else { return }
        let startX = center.x - width * 0.55
        let endX = center.x + width * 0.55
        let steps = 28
        var upperPts: [CGPoint] = []
        var lowerPts: [CGPoint] = []
        upperPts.reserveCapacity(steps + 1)
        lowerPts.reserveCapacity(steps + 1)

        for i in 0...steps {
            let u = Double(i) / Double(steps)
            let x = startX + (endX - startX) * CGFloat(u)
            let taper = sin(u * .pi)
            let env = CGFloat(taper * taper)
            let waveTop = CGFloat(QuranHorizonOptics.fbmElevation(u: u * 0.85, seed: seed, roughness: 0.30))
            let waveBot = CGFloat(QuranHorizonOptics.fbmElevation(u: u * 0.65 + 0.4, seed: seed + 1.9, roughness: 0.24))
            let yTop = center.y - height * (0.34 + 0.18 * waveTop) * env
            let yBot = center.y + height * (0.24 + 0.10 * waveBot) * env
            upperPts.append(CGPoint(x: x, y: yTop))
            lowerPts.append(CGPoint(x: x, y: yBot))
        }

        var stratum = QuranHorizonOptics.smoothOpenContour(from: upperPts)
        for pt in lowerPts.reversed() {
            stratum.addLine(to: pt)
        }
        stratum.closeSubpath()

        let minY = center.y - height * 0.52
        let maxY = center.y + height * 0.38
        ctx.fill(
            stratum,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: litColor.opacity(alpha * 0.82), location: 0.0),
                    .init(color: litColor.opacity(alpha * 0.46), location: 0.48),
                    .init(color: shadeColor.opacity(alpha * 0.24), location: 0.84),
                    .init(color: .clear, location: 1.0)
                ]),
                startPoint: CGPoint(x: center.x, y: minY),
                endPoint: CGPoint(x: center.x, y: maxY)
            )
        )
    }

    /// Overhead / Top-Down Aerial Deep Ocean Swells, Translucent Foam Lace & Underwater Sunlight Caustics (`lautan nampak atas`).
    private func drawTopDownOceanSurface(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        p: SurahHorizonPalette,
        sunU: Double,
        seed: Double,
        phase: Double,
        isDark: Bool,
        isTwinConfluence: Bool
    ) {
        // 1. Bathymetric deep ocean -> sunlit turquoise shoal gradient
        ctx.fill(
            Path(CGRect(x: 0, y: 0, width: w, height: h)),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: p.nearRidge.opacity(isDark ? 0.96 : 0.86), location: 0.0),
                    .init(color: p.farRidge.opacity(isDark ? 0.92 : 0.82), location: 0.46),
                    .init(color: p.waterOrMist.opacity(isDark ? 0.88 : 0.84), location: 0.82),
                    .init(color: p.horizonGlow.opacity(isDark ? 0.58 : 0.72), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * 0.14, y: 0),
                endPoint: CGPoint(x: w * 0.88, y: h)
            )
        )

        if isTwinConfluence {
            // Ar-Rahman twin currents viewed from above: cool abyssal jade meeting warm mineral rose-amber current
            ctx.fill(
                Path(CGRect(x: 0, y: 0, width: w, height: h)),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: p.farRidge.opacity(isDark ? 0.42 : 0.34), location: 0.0),
                        .init(color: .clear, location: 0.48),
                        .init(color: p.horizonGlow.opacity(isDark ? 0.34 : 0.30), location: 1.0)
                    ]),
                    startPoint: CGPoint(x: 0, y: h * 0.25),
                    endPoint: CGPoint(x: w, y: h * 0.78)
                )
            )
        }

        // 2. Sunlight refraction bloom penetrating the upper-right water column
        let lightPt = CGPoint(x: w * CGFloat(0.60 + 0.22 * (sunU - 0.24)), y: h * 0.26)
        let bloomR = max(w, h) * 0.58
        ctx.fill(
            Path(ellipseIn: CGRect(x: lightPt.x - bloomR, y: lightPt.y - bloomR, width: bloomR * 2, height: bloomR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    p.horizonGlow.opacity(isDark ? 0.32 : 0.44),
                    p.waterOrMist.opacity(isDark ? 0.14 : 0.20),
                    .clear
                ]),
                center: lightPt,
                startRadius: 4,
                endRadius: bloomR
            )
        )

        // 3. Underwater optical sunlight caustic filaments (delicate organic refracted light ribbons)
        let causticColor = isDark ? p.horizonGlow : Color.white
        for cIdx in 0..<7 {
            let fc = Double(cIdx)
            let baseFrac = CGFloat(0.14 + fc * 0.125)
            let pts = QuranHorizonOptics.sampleRidgePoints(
                w: w,
                h: h,
                baseYFrac: baseFrac,
                amplitudeFrac: 0.045,
                seed: seed + fc * 1.83,
                roughness: 0.36,
                steps: 56,
                uScrollOffset: phase * (0.016 + fc * 0.004),
                waveRippleAmp: 0.010,
                wavePhase: phase * 0.92 + fc
            )
            ctx.stroke(
                QuranHorizonOptics.smoothOpenContour(from: pts),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: causticColor.opacity(isDark ? 0.12 : 0.20), location: 0.35),
                        .init(color: causticColor.opacity(isDark ? 0.20 : 0.32), location: 0.68),
                        .init(color: .clear, location: 1.0)
                    ]),
                    startPoint: CGPoint(x: 0, y: h * baseFrac),
                    endPoint: CGPoint(x: w, y: h * baseFrac)
                ),
                style: StrokeStyle(lineWidth: 1.15, lineCap: .round)
            )
        }

        // 4. Sweeping aerial ocean swell crests with shaded wave troughs & delicate whitewater foam lace
        let swellBands: [CGFloat] = [0.24, 0.44, 0.64, 0.84]
        for (sIdx, yFrac) in swellBands.enumerated() {
            let fs = Double(sIdx)
            let drift = phase * (0.020 + fs * 0.007)
            let pts = QuranHorizonOptics.sampleRidgePoints(
                w: w,
                h: h,
                baseYFrac: yFrac,
                amplitudeFrac: 0.055,
                seed: seed + 5.1 + fs * 2.7,
                roughness: 0.32,
                crease: 0.08,
                steps: 68,
                uScrollOffset: drift,
                waveRippleAmp: 0.009,
                wavePhase: phase * 1.05 + fs * 1.3
            )
            let poly = QuranHorizonOptics.closedTerrainPolygon(from: pts, w: w, h: h)
            let topY = pts.map(\.y).min() ?? (h * yFrac)

            // Shaded forward trough + translucent water body
            ctx.fill(
                poly,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: (isDark ? p.horizonGlow : Color.white).opacity(isDark ? 0.14 : 0.24), location: 0.0),
                        .init(color: p.nearRidge.opacity(isDark ? 0.26 : 0.16), location: 0.22),
                        .init(color: .clear, location: 0.65)
                    ]),
                    startPoint: CGPoint(x: w * 0.5, y: topY),
                    endPoint: CGPoint(x: w * 0.5, y: min(h + 20, topY + h * 0.32))
                )
            )

            // Fine aerial wave-crest foam ribbon
            let contour = QuranHorizonOptics.smoothOpenContour(from: pts)
            ctx.stroke(
                contour,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: Color.white.opacity(isDark ? 0.10 : 0.18), location: 0.0),
                        .init(color: Color.white.opacity(isDark ? 0.36 : 0.54), location: min(0.92, max(0.28, sunU))),
                        .init(color: Color.white.opacity(isDark ? 0.12 : 0.22), location: 1.0)
                    ]),
                    startPoint: CGPoint(x: 0, y: topY),
                    endPoint: CGPoint(x: w, y: topY)
                ),
                style: StrokeStyle(lineWidth: sIdx == 2 ? 1.35 : 0.95, lineCap: .round)
            )
        }
    }

    private func drawHighCirrusFilaments(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        p: SurahHorizonPalette,
        seed: Double,
        phase: Double,
        isDark: Bool,
        strength: Double
    ) {
        guard strength > 0.01 else { return }
        let cirrusColor = isDark ? p.horizonGlow : Color.white
        for i in 0..<4 {
            let fi = Double(i)
            let drift = fmod(phase * (2.6 + fi * 0.9) + seed * 19.0 + fi * Double(w) * 0.31, Double(w * 1.45)) - Double(w * 0.22)
            let startX = CGFloat(drift)
            let startY = h * CGFloat(0.10 + fi * 0.065 + 0.015 * sin(seed + fi))
            let spanW = w * CGFloat(0.32 + (i % 2 == 0 ? 0.14 : 0.08))
            let arch = h * CGFloat(0.022 * sin(fi * 1.9 + seed))

            for strand in 0..<3 {
                let sf = CGFloat(strand)
                var wisPath = Path()
                let y0 = startY + sf * 2.2
                wisPath.move(to: CGPoint(x: startX, y: y0))
                wisPath.addCurve(
                    to: CGPoint(x: startX + spanW, y: y0 - arch * 0.7 + sf * 1.4),
                    control1: CGPoint(x: startX + spanW * 0.34, y: y0 - h * 0.024 - arch),
                    control2: CGPoint(x: startX + spanW * 0.68, y: y0 + h * 0.014)
                )
                let strandAlpha = strength * (isDark ? 0.22 : 0.34) * (1.0 - Double(strand) * 0.28)
                ctx.stroke(
                    wisPath,
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: cirrusColor.opacity(strandAlpha), location: 0.42),
                            .init(color: cirrusColor.opacity(strandAlpha * 0.65), location: 0.72),
                            .init(color: .clear, location: 1.0)
                        ]),
                        startPoint: CGPoint(x: startX, y: y0),
                        endPoint: CGPoint(x: startX + spanW, y: y0)
                    ),
                    style: StrokeStyle(lineWidth: 1.4 - sf * 0.32, lineCap: .round)
                )
            }
        }
    }

    private func drawDetailedSolarDiscAndCorona(
        ctx: inout GraphicsContext,
        center: CGPoint,
        w: CGFloat,
        h: CGFloat,
        horizonY: CGFloat,
        p: SurahHorizonPalette,
        isDark: Bool,
        intensity: Double,
        phase: Double
    ) {
        let breath = CGFloat(1.0 + 0.045 * sin(phase * 0.62))
        let baseR = min(w, h) * 0.068 * breath

        // 1. Wide atmospheric Mie forward-scatter aureole
        let outerR = max(w, h) * 0.36 * breath
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR * 0.82, width: outerR * 2, height: outerR * 1.64)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: p.horizonGlow.opacity((isDark ? 0.44 : 0.56) * intensity), location: 0.0),
                    .init(color: p.horizonGlow.opacity((isDark ? 0.18 : 0.24) * intensity), location: 0.42),
                    .init(color: .clear, location: 1.0)
                ]),
                center: center,
                startRadius: baseR * 0.5,
                endRadius: outerR
            )
        )

        // 2. Anamorphic horizontal horizon inversion sheen (natural atmospheric refraction along the sea/air boundary)
        let sheenW = w * 0.44
        let sheenH = h * 0.095
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - sheenW, y: horizonY - sheenH * 0.55, width: sheenW * 2, height: sheenH * 1.1)),
            with: .radialGradient(
                Gradient(colors: [
                    (isDark ? p.horizonGlow : Color.white).opacity((isDark ? 0.30 : 0.44) * intensity),
                    p.horizonGlow.opacity((isDark ? 0.12 : 0.18) * intensity),
                    .clear
                ]),
                center: CGPoint(x: center.x, y: horizonY),
                startRadius: 2,
                endRadius: sheenW
            )
        )

        // 3. Inner golden chromosphere corona & crisp luminous solar photosphere
        let midR = baseR * 2.5
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - midR, y: center.y - midR, width: midR * 2, height: midR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    Color.white.opacity((isDark ? 0.68 : 0.84) * intensity),
                    p.horizonGlow.opacity((isDark ? 0.36 : 0.48) * intensity),
                    .clear
                ]),
                center: center,
                startRadius: baseR * 0.2,
                endRadius: midR
            )
        )

        let coreR = baseR * 0.76
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    Color.white.opacity((isDark ? 0.86 : 0.96) * intensity),
                    Color(red: 1.0, green: 0.97, blue: 0.88).opacity((isDark ? 0.55 : 0.72) * intensity),
                    .clear
                ]),
                center: center,
                startRadius: 0.2,
                endRadius: coreR
            )
        )
    }

    private func drawDetailedTelescopicMoon(
        ctx: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        isFullDisc: Bool,
        p: SurahHorizonPalette,
        isDark: Bool,
        phase: Double
    ) {
        let litColor = isDark
            ? Color(red: 0.97, green: 0.95, blue: 0.89)
            : p.nearRidge.opacity(0.76)

        // Outer ice-crystal atmospheric lunar halo
        let haloR = radius * 3.8 * CGFloat(1.0 + 0.04 * sin(phase * 0.55))
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - haloR, y: center.y - haloR, width: haloR * 2, height: haloR * 2)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: litColor.opacity(isDark ? 0.28 : 0.18), location: 0.0),
                    .init(color: p.horizonGlow.opacity(isDark ? 0.14 : 0.09), location: 0.38),
                    .init(color: litColor.opacity(isDark ? 0.05 : 0.03), location: 0.68),
                    .init(color: .clear, location: 1.0)
                ]),
                center: center,
                startRadius: radius * 0.45,
                endRadius: haloR
            )
        )

        let moonRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)

        if isFullDisc {
            // Luminous lunar sphere with subtle natural limb darkening & lunar maria tonal basins
            ctx.fill(
                Path(ellipseIn: moonRect),
                with: .radialGradient(
                    Gradient(stops: [
                        .init(color: litColor.opacity(isDark ? 0.95 : 0.64), location: 0.0),
                        .init(color: litColor.opacity(isDark ? 0.88 : 0.54), location: 0.72),
                        .init(color: p.horizonGlow.opacity(isDark ? 0.72 : 0.42), location: 1.0)
                    ]),
                    center: CGPoint(x: center.x - radius * 0.14, y: center.y - radius * 0.14),
                    startRadius: radius * 0.08,
                    endRadius: radius * 1.06
                )
            )

            // Delicate telescopic lunar maria shading clipped inside the moon disc
            let maria: [(dx: CGFloat, dy: CGFloat, rw: CGFloat, rh: CGFloat, a: Double)] = [
                (-0.24, -0.20, 0.42, 0.36, 0.13), // Mare Imbrium
                (0.14, -0.14, 0.30, 0.28, 0.12),  // Mare Serenitatis
                (0.24, 0.08, 0.34, 0.28, 0.14),   // Mare Tranquillitatis
                (-0.32, 0.16, 0.36, 0.40, 0.11),  // Oceanus Procellarum
                (0.04, 0.28, 0.24, 0.20, 0.09)    // Mare Nubium
            ]
            ctx.drawLayer { layer in
                layer.clip(to: Path(ellipseIn: moonRect))
                for m in maria {
                    let mx = center.x + radius * m.dx
                    let my = center.y + radius * m.dy
                    let mw = radius * m.rw * 2
                    let mh = radius * m.rh * 2
                    layer.fill(
                        Path(ellipseIn: CGRect(x: mx - mw * 0.5, y: my - mh * 0.5, width: mw, height: mh)),
                        with: .radialGradient(
                            Gradient(colors: [
                                p.farRidge.opacity(isDark ? m.a * 1.6 : m.a),
                                .clear
                            ]),
                            center: CGPoint(x: mx, y: my),
                            startRadius: 0.2,
                            endRadius: max(mw, mh) * 0.5
                        )
                    )
                }
            }
        } else {
            QuranHorizonOptics.drawAstronomicalHilal(
                ctx: &ctx,
                center: center,
                radius: radius,
                tiltRadians: -0.48,
                litColor: litColor,
                earthshineOpacity: isDark ? 0.065 : 0.035,
                haloOpacity: isDark ? 0.24 : 0.14
            )
        }
    }

    private func drawCelestialMilkyWayBand(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        p: SurahHorizonPalette,
        isDark: Bool
    ) {
        guard isDark else { return }
        for lobe in 0..<5 {
            let t = CGFloat(lobe) / 4.0
            let cx = w * (0.16 + t * 0.68)
            let cy = h * (0.38 - t * 0.26)
            let rw = w * 0.26
            let rh = h * 0.15
            ctx.fill(
                Path(ellipseIn: CGRect(x: cx - rw, y: cy - rh, width: rw * 2, height: rh * 2)),
                with: .radialGradient(
                    Gradient(colors: [
                        p.horizonGlow.opacity(0.085),
                        Color.white.opacity(0.035),
                        .clear
                    ]),
                    center: CGPoint(x: cx, y: cy),
                    startRadius: 2,
                    endRadius: max(rw, rh)
                )
            )
        }
    }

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
        showSolarDisc: Bool = true,
        phase: Double = 0.0
    ) {
        // Multi-stop vertical Rayleigh & Mie atmospheric sky gradient
        ctx.fill(
            Path(CGRect(x: 0, y: 0, width: w, height: h)),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: p.skyZenith.opacity(isDark ? 0.94 : 0.90), location: 0.0),
                    .init(color: p.skyMid.opacity(isDark ? 0.88 : 0.84), location: Double(horizonYFrac * 0.74)),
                    .init(color: p.horizonGlow.opacity(isDark ? 0.58 : 0.66), location: Double(horizonYFrac + 0.03)),
                    .init(color: p.farRidge.opacity(isDark ? 0.50 : 0.42), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: 0),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        let cx = w * CGFloat(sunU)
        let horizonY = h * horizonYFrac

        if showSolarDisc && bloomBoost >= 0.82 {
            let sunY = h * (horizonYFrac - 0.115 + CGFloat(0.016 * sin(phase * 0.38 + seed)))
            drawDetailedSolarDiscAndCorona(
                ctx: &ctx,
                center: CGPoint(x: cx, y: sunY),
                w: w,
                h: h,
                horizonY: horizonY,
                p: p,
                isDark: isDark,
                intensity: min(1.35, bloomBoost),
                phase: phase
            )
        } else {
            let rx = w * 0.42
            let ry = h * 0.46
            ctx.fill(
                Path(ellipseIn: CGRect(x: cx - rx, y: horizonY - ry, width: rx * 2, height: ry * 2)),
                with: .radialGradient(
                    Gradient(colors: [
                        p.horizonGlow.opacity((isDark ? 0.44 : 0.54) * bloomBoost),
                        p.horizonGlow.opacity((isDark ? 0.15 : 0.20) * bloomBoost),
                        .clear
                    ]),
                    center: CGPoint(x: cx, y: horizonY),
                    startRadius: 2,
                    endRadius: max(rx, ry)
                )
            )
        }

        if cloudVeilStrength > 0.01 {
            for idx in 0..<3 {
                let cyStrata = h * (0.16 + CGFloat(idx) * 0.115 + CGFloat(fmod(seed * 0.025 * Double(idx + 1), 0.04)))
                let cw = w * CGFloat(0.42 + Double(idx % 2) * 0.16)
                let span = Double(w + cw * 1.3)
                let cxStrata = CGFloat(fmod(Double(w) * (0.18 + Double(idx) * 0.33 + seed * 0.05) + phase * (5.5 + Double(idx) * 2.8), span)) - cw * 0.4
                let ch = h * (0.12 + CGFloat(idx == 1 ? 0.035 : 0.0))
                drawMultiCellCloudBank(
                    ctx: &ctx,
                    center: CGPoint(x: cxStrata, y: cyStrata),
                    width: cw,
                    height: ch,
                    litColor: isDark ? p.horizonGlow : Color.white,
                    shadeColor: isDark ? p.farRidge : p.skyMid,
                    alpha: cloudVeilStrength * (0.76 - Double(idx) * 0.14),
                    seed: seed + Double(idx) * 2.1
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
        let wh = max(12, h - wy + 2)

        // 1. Fresnel multi-band sea surface gradient (horizon atmospheric scatter -> deep foreground ocean swells)
        ctx.fill(
            Path(CGRect(x: 0, y: wy, width: w, height: wh)),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: p.horizonGlow.opacity(isDark ? 0.36 : 0.46), location: 0.0),
                    .init(color: p.waterOrMist.opacity(isDark ? 0.56 : 0.52), location: 0.28),
                    .init(color: p.farRidge.opacity(isDark ? 0.62 : 0.54), location: 0.64),
                    .init(color: p.nearRidge.opacity(isDark ? 0.78 : 0.64), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: wy),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // 2. Perspective-spaced rolling ocean swell contours & subtle crest highlights
        let swellCount = 5
        for waveIdx in 0..<swellCount {
            let t = Double(waveIdx + 1) / Double(swellCount + 1)
            let persp = CGFloat(pow(t, 1.65))
            let waveY = wy + wh * (0.08 + persp * 0.84)
            let wavePts = QuranHorizonOptics.sampleRidgePoints(
                w: w,
                h: h,
                baseYFrac: waveY / max(1, h),
                amplitudeFrac: 0.003 + 0.005 * persp,
                seed: Double(waveIdx) * 2.3 + 0.7,
                roughness: 0.28,
                steps: 52,
                uScrollOffset: phase * (0.024 + Double(waveIdx) * 0.011),
                waveRippleAmp: 0.004 + 0.008 * persp,
                wavePhase: phase * (1.25 + Double(waveIdx) * 0.32)
            )
            let wavePoly = QuranHorizonOptics.closedTerrainPolygon(from: wavePts, w: w, h: h)
            ctx.fill(
                wavePoly,
                with: .linearGradient(
                    Gradient(colors: [
                        (isDark ? p.horizonGlow : Color.white).opacity((isDark ? 0.07 : 0.13) * Double(0.6 + persp * 0.5)),
                        p.nearRidge.opacity((isDark ? 0.16 : 0.10) * Double(persp)),
                        .clear
                    ]),
                    startPoint: CGPoint(x: w * 0.5, y: waveY - 3),
                    endPoint: CGPoint(x: w * 0.5, y: min(h, waveY + 18 + persp * 16))
                )
            )

            ctx.stroke(
                QuranHorizonOptics.smoothOpenContour(from: wavePts),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: (isDark ? p.horizonGlow : Color.white).opacity((isDark ? 0.18 : 0.28) * Double(0.5 + persp * 0.5)), location: min(0.95, max(0.05, sunU))),
                        .init(color: .clear, location: 1.0)
                    ]),
                    startPoint: CGPoint(x: 0, y: waveY),
                    endPoint: CGPoint(x: w, y: waveY)
                ),
                style: StrokeStyle(lineWidth: 0.45 + persp * 0.35, lineCap: .round)
            )
        }

        // 3. Soft sub-horizon radial glow diffused across the water surface beneath sun/moon
        let gx = w * CGFloat(sunU)
        let subGlowW = w * 0.32
        let subGlowH = wh * 0.85
        ctx.fill(
            Path(ellipseIn: CGRect(x: gx - subGlowW, y: wy - subGlowH * 0.18, width: subGlowW * 2, height: subGlowH * 1.36)),
            with: .radialGradient(
                Gradient(colors: [
                    p.horizonGlow.opacity(reflectMoon ? (isDark ? 0.24 : 0.18) : (isDark ? 0.32 : 0.38)),
                    p.horizonGlow.opacity(0.08),
                    .clear
                ]),
                center: CGPoint(x: gx, y: wy + wh * 0.14),
                startRadius: 2,
                endRadius: max(subGlowW, subGlowH)
            )
        )

        // 4. 36 Perspective-Foreshortened Capillary Sun/Moon Water-Path Shimmer Filaments (Photographic optical glints!)
        let glintBaseColor = (reflectMoon || isDark)
            ? Color(red: 0.98, green: 0.95, blue: 0.88)
            : Color.white
        let filamentCount = 36
        for i in 0..<filamentCount {
            let fi = Double(i)
            let rawT = fmod(fi / Double(filamentCount) + phase * 0.048, 1.0)
            // Perspective foreshortening: tightly packed razor-fine glints near horizon, broader gently swaying wave glints near viewer
            let persp = pow(rawT, 2.08)
            let y = wy + wh * CGFloat(0.015 + persp * 0.94)
            let spreadEnvelope = w * CGFloat(0.022 + persp * 0.145)
            let lateralWave = CGFloat(
                sin(phase * 1.32 + fi * 1.93) * 0.58 +
                cos(phase * 0.84 - fi * 1.17) * 0.42
            ) * spreadEnvelope * 0.68
            let segHalfW = w * CGFloat(0.008 + persp * 0.044) * CGFloat(0.65 + 0.35 * sin(phase * 1.9 + fi * 2.4))
            let segH = CGFloat(0.45 + persp * 1.05)
            let shimmer = (0.48 + 0.52 * sin(phase * 2.35 + fi * 1.71)) * sin(min(1.0, rawT * 1.15) * .pi * 0.88)
            let alpha = (reflectMoon ? (isDark ? 0.44 : 0.34) : (isDark ? 0.48 : 0.64)) * shimmer

            let rect = CGRect(x: gx + lateralWave - segHalfW, y: y - segH * 0.5, width: segHalfW * 2, height: segH)
            ctx.fill(
                Path(roundedRect: rect, cornerRadius: segH * 0.5),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: p.horizonGlow.opacity(alpha * 0.72), location: 0.22),
                        .init(color: glintBaseColor.opacity(alpha), location: 0.50),
                        .init(color: p.horizonGlow.opacity(alpha * 0.72), location: 0.78),
                        .init(color: .clear, location: 1.0)
                    ]),
                    startPoint: CGPoint(x: rect.minX, y: y),
                    endPoint: CGPoint(x: rect.maxX, y: y)
                )
            )
        }

        // 5. Crisp optical sea-sky horizon seam
        var horizonLine = Path()
        horizonLine.move(to: CGPoint(x: 0, y: wy))
        horizonLine.addLine(to: CGPoint(x: w, y: wy))
        ctx.stroke(
            horizonLine,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: p.horizonGlow.opacity(isDark ? 0.16 : 0.24), location: 0.0),
                    .init(color: (isDark ? p.horizonGlow : Color.white).opacity(isDark ? 0.46 : 0.62), location: min(0.95, max(0.05, sunU))),
                    .init(color: p.horizonGlow.opacity(isDark ? 0.18 : 0.26), location: 1.0)
                ]),
                startPoint: CGPoint(x: 0, y: wy),
                endPoint: CGPoint(x: w, y: wy)
            ),
            lineWidth: 0.85
        )
    }

    private func drawAerialCloudSeaLayer(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        baseYFrac: CGFloat,
        amplitudeFrac: CGFloat,
        seed: Double,
        drift: Double,
        litColor: Color,
        bodyColor: Color,
        deepBaseColor: Color,
        sunU: Double,
        isDark: Bool
    ) {
        // Billowing cloud-sea silhouette above the troposphere using soft rounded multi-harmonic swells
        let pts = QuranHorizonOptics.sampleRidgePoints(
            w: w,
            h: h,
            baseYFrac: baseYFrac,
            amplitudeFrac: amplitudeFrac,
            seed: seed,
            roughness: 0.34,
            crease: 0.0,
            steps: 76,
            uScrollOffset: drift
        )
        let poly = QuranHorizonOptics.closedTerrainPolygon(from: pts, w: w, h: h)
        let topY = pts.map(\.y).min() ?? (h * baseYFrac)

        ctx.fill(
            poly,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: litColor.opacity(isDark ? 0.52 : 0.82), location: 0.0),
                    .init(color: bodyColor.opacity(isDark ? 0.58 : 0.68), location: 0.38),
                    .init(color: deepBaseColor.opacity(isDark ? 0.72 : 0.58), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * CGFloat(sunU), y: topY),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // Multi-cell billowing cloud crowns along the upper cloud-deck ridge
        for idx in 0..<5 {
            let u = fmod(0.10 + Double(idx) * 0.21 + drift * 0.45, 1.16) - 0.08
            let sampleIdx = min(pts.count - 1, max(0, Int(Double(pts.count - 1) * min(1.0, max(0.0, u)))))
            let crownPt = pts[sampleIdx]
            drawMultiCellCloudBank(
                ctx: &ctx,
                center: CGPoint(x: w * CGFloat(u), y: crownPt.y + h * 0.02),
                width: w * 0.34,
                height: h * 0.15,
                litColor: litColor,
                shadeColor: bodyColor,
                alpha: isDark ? 0.32 : 0.50,
                seed: seed + Double(idx) * 1.9
            )
        }

        // Sunlit silver-lining scatter along the cloud-sea crest
        ctx.stroke(
            QuranHorizonOptics.smoothOpenContour(from: pts),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: litColor.opacity(0.10), location: 0.0),
                    .init(color: litColor.opacity(isDark ? 0.48 : 0.76), location: min(0.95, max(0.05, sunU))),
                    .init(color: litColor.opacity(0.16), location: 1.0)
                ]),
                startPoint: CGPoint(x: 0, y: topY),
                endPoint: CGPoint(x: w, y: topY)
            ),
            style: StrokeStyle(lineWidth: 0.9, lineCap: .round)
        )
    }

    // MARK: - Biome Orchestrator (Diverse Seascape, Stratosphere Cloud-Sea, Solar, Lunar & Coastal Horizons)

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

        let dFar = phase * 0.011
        let dMid = phase * 0.021
        let dNear = phase * 0.033

        switch spec.biome {
        case .goldenDawnValleys:
            // Golden Sunrise Over Shimmering Dawn Sea & Distant Misty Island Headland (Surah 1 Al-Fatihah, 48, 62, 94, 110)
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.54, seed: seed, isDark: isDark, cloudVeilStrength: 0.28, bloomBoost: 1.22, showSolarDisc: true, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.53, amplitudeFrac: 0.042, seed: seed, roughness: 0.54, crease: 0.08, crestColor: p.farRidge.opacity(0.34), baseColor: p.farRidge.opacity(0.12), rimColor: p.horizonGlow, rimAlpha: 0.36, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.12 : 0.26, uScrollOffset: dFar)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.54, p: p, sunU: sunU, isDark: isDark, phase: phase)

        case .mistyPastureHighlands:
            // High-Altitude Aerial Cloud Sea & Sunlit Troposphere Air (Surah 2 Al-Baqarah, 4, 6, 33, 49, ...)
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.50, seed: seed, isDark: isDark, cloudVeilStrength: 0.34, bloomBoost: 1.08, showSolarDisc: true, phase: phase)
            drawAerialCloudSeaLayer(
                ctx: &ctx, w: w, h: h, baseYFrac: 0.54, amplitudeFrac: 0.046, seed: seed, drift: dFar,
                litColor: isDark ? p.horizonGlow : Color.white,
                bodyColor: p.waterOrMist,
                deepBaseColor: p.farRidge,
                sunU: sunU, isDark: isDark
            )
            drawAerialCloudSeaLayer(
                ctx: &ctx, w: w, h: h, baseYFrac: 0.69, amplitudeFrac: 0.052, seed: seed + 3.1, drift: dMid,
                litColor: isDark ? p.waterOrMist : Color.white,
                bodyColor: p.farRidge,
                deepBaseColor: p.nearRidge,
                sunU: sunU, isDark: isDark
            )
            drawAerialCloudSeaLayer(
                ctx: &ctx, w: w, h: h, baseYFrac: 0.84, amplitudeFrac: 0.044, seed: seed + 5.8, drift: dNear,
                litColor: isDark ? p.farRidge : p.waterOrMist,
                bodyColor: p.nearRidge,
                deepBaseColor: p.nearRidge,
                sunU: sunU, isDark: isDark
            )

        case .amberTerraceHills:
            // Close-Up Telephoto Golden Solar Corona Through Silky Horizon Mist & Calm Bay (`matahari jarak dekat`)
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: max(0.62, sunU), horizonYFrac: 0.56, seed: seed, isDark: isDark, cloudVeilStrength: 0.22, bloomBoost: 1.32, showSolarDisc: false, phase: phase)
            let closeSunCenter = CGPoint(
                x: w * CGFloat(max(0.66, min(0.84, sunU + 0.12))),
                y: h * 0.36 + CGFloat(sin(phase * 0.36 + seed)) * h * 0.010
            )
            let closeSunR = min(w, h) * 0.24
            // Telephoto solar aureole + soft warm photosphere disc veiled by atmospheric mist
            ctx.fill(
                Path(ellipseIn: CGRect(x: closeSunCenter.x - closeSunR * 2.4, y: closeSunCenter.y - closeSunR * 2.4, width: closeSunR * 4.8, height: closeSunR * 4.8)),
                with: .radialGradient(
                    Gradient(stops: [
                        .init(color: p.horizonGlow.opacity(isDark ? 0.46 : 0.58), location: 0.0),
                        .init(color: p.horizonGlow.opacity(isDark ? 0.18 : 0.24), location: 0.45),
                        .init(color: .clear, location: 1.0)
                    ]),
                    center: closeSunCenter,
                    startRadius: closeSunR * 0.35,
                    endRadius: closeSunR * 2.4
                )
            )
            ctx.fill(
                Path(ellipseIn: CGRect(x: closeSunCenter.x - closeSunR, y: closeSunCenter.y - closeSunR, width: closeSunR * 2, height: closeSunR * 2)),
                with: .radialGradient(
                    Gradient(stops: [
                        .init(color: Color.white.opacity(isDark ? 0.80 : 0.92), location: 0.0),
                        .init(color: Color(red: 1.0, green: 0.96, blue: 0.86).opacity(isDark ? 0.68 : 0.82), location: 0.68),
                        .init(color: p.horizonGlow.opacity(isDark ? 0.42 : 0.56), location: 0.94),
                        .init(color: .clear, location: 1.0)
                    ]),
                    center: closeSunCenter,
                    startRadius: closeSunR * 0.08,
                    endRadius: closeSunR
                )
            )
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.55, amplitudeFrac: 0.044, seed: seed, roughness: 0.54, crease: 0.06, crestColor: p.farRidge.opacity(0.40), baseColor: p.farRidge.opacity(0.16), rimColor: p.horizonGlow, rimAlpha: 0.40, sunU: max(0.62, sunU), mistColor: p.waterOrMist, mistAlpha: isDark ? 0.14 : 0.28, uScrollOffset: dFar)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.57, p: p, sunU: max(0.66, min(0.84, sunU + 0.12)), isDark: isDark, phase: phase)

        case .twilightAlpinePeaks:
            // High-Altitude Twilight Air, Slender Crescent Moon & Alpenglow Cloud Sea Above Distant Peaks
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.50, seed: seed, isDark: isDark, cloudVeilStrength: 0.22, bloomBoost: 0.92, showSolarDisc: false, phase: phase)
            let crescentPos = CGPoint(x: w * CGFloat(max(0.24, sunU - 0.16)), y: h * 0.23)
            drawDetailedTelescopicMoon(ctx: &ctx, center: crescentPos, radius: min(w, h) * 0.072, isFullDisc: false, p: p, isDark: isDark, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.53, amplitudeFrac: 0.115, seed: seed, roughness: 0.84, crease: 0.52, crestColor: p.farRidge.opacity(0.48), baseColor: p.farRidge.opacity(0.20), rimColor: p.horizonGlow, rimAlpha: 0.44, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.14 : 0.30, uScrollOffset: dFar)
            drawAerialCloudSeaLayer(
                ctx: &ctx, w: w, h: h, baseYFrac: 0.72, amplitudeFrac: 0.048, seed: seed + 3.4, drift: dMid,
                litColor: isDark ? p.horizonGlow : Color.white,
                bodyColor: p.farRidge,
                deepBaseColor: p.nearRidge,
                sunU: sunU, isDark: isDark
            )
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.89, amplitudeFrac: 0.052, seed: seed + 7.2, roughness: 0.68, crease: 0.24, crestColor: p.nearRidge.opacity(0.72), baseColor: p.nearRidge.opacity(0.64), rimColor: p.horizonGlow, rimAlpha: 0.22, sunU: sunU, uScrollOffset: dNear)

        case .sculptedDesertErgs:
            // Radiant Desert Sun Corona & Wind-Sculpted Singing Erg Curves (Surah 91 Ash-Shams, 93 Ad-Duha, ...)
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.49, seed: seed, isDark: isDark, cloudVeilStrength: 0.16, bloomBoost: 1.24, showSolarDisc: true, phase: phase)
            let duneLayers: [(y: CGFloat, amp: CGFloat, sOff: Double, litA: Double, shdA: Double, drift: Double)] = [
                (0.55, 0.082, 0.0, 0.48, 0.28, dFar),
                (0.69, 0.088, 2.4, 0.68, 0.46, dMid),
                (0.84, 0.068, 4.9, 0.80, 0.62, dNear)
            ]
            for (idx, d) in duneLayers.enumerated() {
                let pts = QuranHorizonOptics.sampleRidgePoints(w: w, h: h, baseYFrac: d.y, amplitudeFrac: d.amp, seed: seed + d.sOff, roughness: 0.24, crease: 0.26, steps: 84, uScrollOffset: d.drift)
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
                            .init(color: p.horizonGlow.opacity(isDark ? 0.44 : 0.64), location: min(0.95, max(0.25, sunU))),
                            .init(color: p.horizonGlow.opacity(0.18), location: 1.0)
                        ]),
                        startPoint: CGPoint(x: 0, y: topY),
                        endPoint: CGPoint(x: w, y: topY)
                    ),
                    style: StrokeStyle(lineWidth: 0.85, lineCap: .round)
                )
            }

        case .tranquilSeaHorizon:
            // Pure Open Pelagic Ocean, High Cirrus Air & Living Solar Horizon
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.54, seed: seed, isDark: isDark, cloudVeilStrength: 0.28, bloomBoost: 1.06, showSolarDisc: true, phase: phase)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.54, p: p, sunU: sunU, isDark: isDark, phase: phase)

        case .twinSeasConfluence:
            // Ar-Rahman (55): Top-Down Aerial Confluence of Twin Ocean Currents & Caustics (`lautan nampak atas`)
            drawTopDownOceanSurface(
                ctx: &ctx,
                w: w,
                h: h,
                p: p,
                sunU: 0.58,
                seed: seed,
                phase: phase,
                isDark: isDark,
                isTwinConfluence: true
            )

        case .emeraldRiverEstuary:
            // Top-Down Aerial Turquoise-Emerald Ocean Swells, Whitewater Lace & Sunlight Caustics (`lautan nampak atas`)
            drawTopDownOceanSurface(
                ctx: &ctx,
                w: w,
                h: h,
                p: p,
                sunU: sunU,
                seed: seed,
                phase: phase,
                isDark: isDark,
                isTwinConfluence: false
            )

        case .silverRainMistValley:
            // Layered Silver Nimbus Cloud Decks & Calm Slate Sea with Gentle Raindrop Surface Ripples
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.56, seed: seed, isDark: isDark, cloudVeilStrength: 0.44, bloomBoost: 0.86, showSolarDisc: false, phase: phase)
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.55, amplitudeFrac: 0.044, seed: seed, roughness: 0.58, crease: 0.10, crestColor: p.farRidge.opacity(0.36), baseColor: p.farRidge.opacity(0.16), rimColor: p.horizonGlow, rimAlpha: 0.22, sunU: sunU, mistColor: p.waterOrMist, mistAlpha: isDark ? 0.16 : 0.34, uScrollOffset: dFar)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.57, p: p, sunU: sunU, isDark: isDark, phase: phase)

        case .fajrGorgeAndLight:
            // Fajr Celestial Daybreak — Morning Star (Venus), First Solar Corona & Calm Dawn Sea (Surah 18, 24 An-Nur, 89 Al-Fajr, 112–114)
            let boost = (surahNumber == 24) ? 1.36 : 1.16
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.54, seed: seed, isDark: isDark, cloudVeilStrength: 0.26, bloomBoost: boost, showSolarDisc: true, phase: phase)
            // Luminous Venus Morning Star suspended high in the serene Fajr sky
            let venusPt = CGPoint(x: w * CGFloat(max(0.22, sunU - 0.18)), y: h * 0.19)
            let venusGlow: CGFloat = 7.5
            ctx.fill(
                Path(ellipseIn: CGRect(x: venusPt.x - venusGlow, y: venusPt.y - venusGlow, width: venusGlow * 2, height: venusGlow * 2)),
                with: .radialGradient(
                    Gradient(colors: [Color.white.opacity(isDark ? 0.52 : 0.42), .clear]),
                    center: venusPt,
                    startRadius: 0.2,
                    endRadius: venusGlow
                )
            )
            ctx.fill(
                Path(ellipseIn: CGRect(x: venusPt.x - 1.25, y: venusPt.y - 1.25, width: 2.5, height: 2.5)),
                with: .color(Color.white.opacity(isDark ? 0.94 : 0.76))
            )
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.53, amplitudeFrac: 0.056, seed: seed, roughness: 0.64, crease: 0.18, crestColor: p.farRidge.opacity(0.38), baseColor: p.farRidge.opacity(0.16), rimColor: p.horizonGlow, rimAlpha: 0.42, sunU: sunU, mistColor: p.horizonGlow, mistAlpha: isDark ? 0.14 : 0.28, uScrollOffset: dFar)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.55, p: p, sunU: sunU, isDark: isDark, phase: phase)

        case .nocturneMirrorLake:
            // Close-Up Telephoto Lunar Sphere / Astronomical Hilal, Celestial Milky Way & Nocturnal Mirror Ocean (`bulan jarak dekat`)
            drawSkyAndAtmosphericScatter(ctx: &ctx, w: w, h: h, p: p, sunU: sunU, horizonYFrac: 0.58, seed: seed, isDark: isDark, cloudVeilStrength: 0.10, bloomBoost: 0.72, showSolarDisc: false, phase: phase)
            drawCelestialMilkyWayBand(ctx: &ctx, w: w, h: h, p: p, isDark: isDark)
            let moonBob = CGFloat(sin(phase * 0.42 + seed)) * h * 0.010
            let isMacroCloseMoon = (surahNumber == 54 || surahNumber == 36 || surahNumber == 67 || surahNumber == 97 || surahNumber % 3 == 0)
            let usesFullLunarDisc = isMacroCloseMoon || (surahNumber % 2 == 0)
            let resolvedMoonX = isMacroCloseMoon ? w * CGFloat(max(0.70, min(0.84, sunU + 0.14))) : w * CGFloat(sunU)
            let moonCenter = CGPoint(x: resolvedMoonX, y: h * (isMacroCloseMoon ? 0.32 : 0.25) + moonBob)
            let moonR = min(w, h) * (isMacroCloseMoon ? 0.25 : 0.115)
            drawDetailedTelescopicMoon(
                ctx: &ctx,
                center: moonCenter,
                radius: moonR,
                isFullDisc: usesFullLunarDisc,
                p: p,
                isDark: isDark,
                phase: phase
            )
            drawVolumetricRidge(ctx: &ctx, w: w, h: h, baseYFrac: 0.57, amplitudeFrac: 0.042, seed: seed, roughness: 0.64, crease: 0.16, crestColor: p.farRidge.opacity(isDark ? 0.62 : 0.40), baseColor: p.nearRidge.opacity(isDark ? 0.70 : 0.30), rimColor: p.horizonGlow, rimAlpha: 0.24, sunU: Double(resolvedMoonX / max(1, w)), uScrollOffset: dFar)
            drawCalmWaterPlane(ctx: &ctx, w: w, h: h, horizonYFrac: 0.59, p: p, sunU: Double(resolvedMoonX / max(1, w)), isDark: isDark, reflectMoon: true, phase: phase)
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
