import SwiftUI

// MARK: - 114-Surah Poetic Atmospheric Nature & Light Silhouette Canvas (Ultra-Lightweight 20fps GPU Ambient Layer)

enum SurahAtmosphericMotif: Sendable {
    case sacredSanctuaryDawn     // Warm golden Haram sanctuary rays & rising light motes
    case celestialNightStars     // Nocturnal twilight sky, constellation stars & delicate crescent halo
    case radiantFajrSunbeam      // Gossamer dawn sunbeams & horizon bloom
    case sereneOceanTides        // Layered calm sea ripples & dua-bahrain pearlescent tide
    case caveMountainLight       // Distant misty mountain ridgelines & shaft of cave light
    case desertDunesWind         // Sweeping golden-sand dune silhouettes & soft desert breeze ribbons
    case lushOasisCanopy         // Olive/palm botanical horizon arcs & soft morning dew bokeh
    case rainCloudsMercy         // Drifting cloud-mist layers & gentle mercy rain shimmer
    case cosmicTwilightHorizon   // Deep twilight horizon arc & breathing celestial halo
    case wovenSanctuaryWaves     // Protective concentric light arcs & silk harmony waves

    static func motif(for surahNumber: Int) -> SurahAtmosphericMotif {
        switch surahNumber {
        // 1. Sacred Sanctuary & Pure Tawhid Light
        case 1, 3, 5, 22, 48, 49, 62, 106, 108, 110, 112:
            return .sacredSanctuaryDawn

        // 2. Celestial Night Sky, Stars, Moon & Laylatul Qadr
        case 17, 53, 54, 67, 73, 74, 85, 86, 92, 97, 113:
            return .celestialNightStars

        // 3. Radiant Light, Sun, Fajr, Dhuha & Inner Relief
        case 14, 24, 31, 35, 37, 41, 89, 91, 93, 94:
            return .radiantFajrSunbeam

        // 4. Serene Ocean Tides, Ark & Springs of Paradise
        case 10, 11, 25, 27, 55, 71, 76, 77, 82, 83:
            return .sereneOceanTides

        // 5. Mountain Ridges, Mount Sinai (Tur) & Cave Light (Al-Kahf / Hira)
        case 7, 15, 18, 19, 20, 34, 50, 52, 78, 88, 96, 105:
            return .caveMountainLight

        // 6. Desert Dunes, Caravans & Sweeping Winds
        case 2, 12, 26, 28, 30, 38, 46, 51, 90, 100, 102, 104, 111:
            return .desertDunesWind

        // 7. Lush Gardens, Olive & Fig, Bees & Living Earth
        case 6, 16, 23, 36, 68, 80, 87, 95:
            return .lushOasisCanopy

        // 8. Rain Clouds of Mercy, Thunder & Revived Earth
        case 8, 13, 43, 44, 45, 47, 56, 57:
            return .rainCloudsMercy

        // 9. Cosmic Twilight, Time ('Asr) & Horizon of the Hereafter
        case 64, 69, 70, 72, 75, 79, 81, 84, 98, 99, 101, 103:
            return .cosmicTwilightHorizon

        // 10. Woven Bonds, Justice, Shelter & Refuge
        default:
            return .wovenSanctuaryWaves
        }
    }

    func palette(isDark: Bool, accent: Color, softGold: Color) -> (primary: Color, secondary: Color) {
        switch self {
        case .sacredSanctuaryDawn:
            return (
                Color(red: 0.88, green: 0.72, blue: 0.38),
                accent
            )
        case .celestialNightStars:
            return (
                isDark ? Color(red: 0.42, green: 0.62, blue: 0.96) : Color(red: 0.24, green: 0.42, blue: 0.78),
                softGold
            )
        case .radiantFajrSunbeam:
            return (
                Color(red: 0.94, green: 0.68, blue: 0.34),
                Color(red: 0.92, green: 0.52, blue: 0.44)
            )
        case .sereneOceanTides:
            return (
                Color(red: 0.22, green: 0.68, blue: 0.66),
                Color(red: 0.34, green: 0.58, blue: 0.82)
            )
        case .caveMountainLight:
            return (
                Color(red: 0.48, green: 0.62, blue: 0.56),
                softGold
            )
        case .desertDunesWind:
            return (
                Color(red: 0.84, green: 0.65, blue: 0.38),
                Color(red: 0.72, green: 0.52, blue: 0.32)
            )
        case .lushOasisCanopy:
            return (
                Color(red: 0.30, green: 0.68, blue: 0.46),
                softGold
            )
        case .rainCloudsMercy:
            return (
                Color(red: 0.42, green: 0.62, blue: 0.78),
                accent
            )
        case .cosmicTwilightHorizon:
            return (
                Color(red: 0.64, green: 0.48, blue: 0.84),
                Color(red: 0.90, green: 0.62, blue: 0.36)
            )
        case .wovenSanctuaryWaves:
            return (
                accent,
                softGold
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
        let motif = SurahAtmosphericMotif.motif(for: clampedNum)
        let colors = motif.palette(isDark: isDark, accent: tokens.accent, softGold: tokens.softGold)
        // Unique deterministic per-Surah phase & geometry variation so all 114 Surahs feel individually alive
        let seed = Double(clampedNum) * 1.371

        TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: isPaused)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate * 0.42 + seed
            Canvas { ctx, sz in
                drawMotif(
                    motif: motif,
                    ctx: &ctx,
                    size: sz,
                    time: t,
                    seed: seed,
                    primary: colors.primary,
                    secondary: colors.secondary,
                    isDark: isDark
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawMotif(
        motif: SurahAtmosphericMotif,
        ctx: inout GraphicsContext,
        size: CGSize,
        time: Double,
        seed: Double,
        primary: Color,
        secondary: Color,
        isDark: Bool
    ) {
        let w = size.width
        let h = size.height
        guard w > 10, h > 10 else { return }

        let baseAlpha: Double = isDark ? 0.16 : 0.115
        let subAlpha: Double = isDark ? 0.11 : 0.08
        let driftX = CGFloat(sin(time * 0.7)) * w * 0.045
        let driftY = CGFloat(cos(time * 0.55)) * h * 0.04

        // Soft ambient corner aura common to every Surah's palette
        let auraCenter = CGPoint(x: w * 0.80 + driftX, y: h * 0.24 + driftY)
        let auraRect = CGRect(x: auraCenter.x - w * 0.55, y: auraCenter.y - w * 0.55, width: w * 1.1, height: w * 1.1)
        ctx.fill(
            Path(ellipseIn: auraRect),
            with: .radialGradient(
                Gradient(colors: [primary.opacity(baseAlpha * 0.95), secondary.opacity(subAlpha * 0.45), .clear]),
                center: auraCenter,
                startRadius: 4,
                endRadius: w * 0.55
            )
        )

        switch motif {
        case .sacredSanctuaryDawn, .radiantFajrSunbeam:
            // Soft diagonal gossamer light rays + warm horizon glow
            let sourceX = motif == .radiantFajrSunbeam ? w * 0.88 : w * 0.72
            let sourceY: CGFloat = -h * 0.18
            for i in 0..<4 {
                let phase = time * 0.65 + Double(i) * 0.95
                let sway = CGFloat(sin(phase)) * w * 0.06
                let spread = w * (0.12 + CGFloat(i) * 0.04)
                let targetX = w * (0.20 + CGFloat(i) * 0.20) + sway
                var ray = Path()
                ray.move(to: CGPoint(x: sourceX, y: sourceY))
                ray.addLine(to: CGPoint(x: targetX - spread * 0.5, y: h * 1.15))
                ray.addLine(to: CGPoint(x: targetX + spread * 0.5, y: h * 1.15))
                ray.closeSubpath()
                let rayAlpha = baseAlpha * (0.42 + 0.22 * sin(phase))
                ctx.fill(
                    ray,
                    with: .linearGradient(
                        Gradient(colors: [primary.opacity(rayAlpha), secondary.opacity(rayAlpha * 0.3), .clear]),
                        startPoint: CGPoint(x: sourceX, y: 0),
                        endPoint: CGPoint(x: targetX, y: h)
                    )
                )
            }

        case .celestialNightStars:
            // Subtle crescent moon halo + slow-breathing constellation stars
            let moonX = w * 0.84 + driftX * 0.4
            let moonY = h * 0.30 + driftY * 0.4
            let r: CGFloat = min(w, h) * 0.15
            var crescent = Path()
            crescent.addArc(center: CGPoint(x: moonX, y: moonY), radius: r, startAngle: .degrees(35), endAngle: .degrees(315), clockwise: false)
            ctx.stroke(crescent, with: .color(secondary.opacity(baseAlpha * 1.05)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))

            for i in 0..<9 {
                let px = w * CGFloat(0.14 + fmod(Double(i) * 0.237 + seed * 0.03, 0.78))
                let py = h * CGFloat(0.16 + fmod(Double(i) * 0.319 + seed * 0.05, 0.68))
                let twinkle = 0.35 + 0.65 * (0.5 + 0.5 * sin(time * 1.35 + Double(i) * 1.7))
                let sr: CGFloat = (i % 3 == 0) ? 1.8 : 1.25
                let starRect = CGRect(x: px - sr, y: py - sr, width: sr * 2, height: sr * 2)
                ctx.fill(Path(ellipseIn: starRect), with: .color(secondary.opacity(baseAlpha * 1.35 * twinkle)))
            }

        case .sereneOceanTides:
            // 3 layered serene ocean wave ribbons
            for layer in 0..<3 {
                let baseH = h * (0.60 + CGFloat(layer) * 0.13)
                let amp = h * (0.055 - CGFloat(layer) * 0.01)
                let speed = time * (0.85 - Double(layer) * 0.16)
                var wave = Path()
                wave.move(to: CGPoint(x: 0, y: h))
                let steps = 20
                for s in 0...steps {
                    let frac = CGFloat(s) / CGFloat(steps)
                    let x = frac * w
                    let y = baseH + sin(frac * .pi * 2.2 + CGFloat(speed) + CGFloat(layer)) * amp
                    wave.addLine(to: CGPoint(x: x, y: y))
                }
                wave.addLine(to: CGPoint(x: w, y: h))
                wave.closeSubpath()
                let col = (layer % 2 == 0) ? primary : secondary
                ctx.fill(wave, with: .color(col.opacity(subAlpha * (0.85 - Double(layer) * 0.18))))
            }

        case .caveMountainLight:
            // Layered mountain ridge silhouette + diagonal shaft of sanctuary cave light
            for ridge in 0..<2 {
                let yBase = h * (0.72 + CGFloat(ridge) * 0.12)
                let peakX = w * (ridge == 0 ? 0.72 : 0.42) + driftX * (ridge == 0 ? 0.35 : -0.25)
                let peakY = h * (ridge == 0 ? 0.36 : 0.48)
                var mtn = Path()
                mtn.move(to: CGPoint(x: -10, y: h + 4))
                mtn.addQuadCurve(to: CGPoint(x: peakX, y: peakY), control: CGPoint(x: peakX * 0.5, y: yBase))
                mtn.addQuadCurve(to: CGPoint(x: w + 10, y: h + 4), control: CGPoint(x: peakX + (w - peakX) * 0.55, y: yBase * 0.95))
                mtn.closeSubpath()
                let col = ridge == 0 ? primary : secondary
                ctx.fill(mtn, with: .color(col.opacity(subAlpha * (ridge == 0 ? 0.78 : 0.58))))
            }

        case .desertDunesWind:
            // Sweeping minimalist desert dune curves + drifting breeze line
            for d in 0..<2 {
                let shift = CGFloat(sin(time * 0.5 + Double(d))) * w * 0.04
                var dune = Path()
                let startY = h * (0.76 + CGFloat(d) * 0.10)
                dune.move(to: CGPoint(x: 0, y: h))
                dune.addLine(to: CGPoint(x: 0, y: startY))
                dune.addCurve(
                    to: CGPoint(x: w, y: startY - h * 0.12),
                    control1: CGPoint(x: w * 0.36 + shift, y: startY - h * 0.24),
                    control2: CGPoint(x: w * 0.68 - shift, y: startY + h * 0.06)
                )
                dune.addLine(to: CGPoint(x: w, y: h))
                dune.closeSubpath()
                ctx.fill(dune, with: .color((d == 0 ? primary : secondary).opacity(subAlpha * 0.76)))
            }

        case .lushOasisCanopy:
            // Soft organic botanical bokeh orbs & gentle horizon leaf arc
            for i in 0..<4 {
                let phase = time * 0.6 + Double(i) * 1.4
                let cx = w * (0.28 + CGFloat(i) * 0.19) + CGFloat(sin(phase)) * 10
                let cy = h * (0.34 + CGFloat(i % 2) * 0.28) + CGFloat(cos(phase * 0.8)) * 7
                let rad = min(w, h) * (0.18 + CGFloat(i % 2) * 0.07)
                let rect = CGRect(x: cx - rad, y: cy - rad, width: rad * 2, height: rad * 2)
                let col = (i % 2 == 0) ? primary : secondary
                ctx.fill(
                    Path(ellipseIn: rect),
                    with: .radialGradient(
                        Gradient(colors: [col.opacity(subAlpha * 0.88), .clear]),
                        center: CGPoint(x: cx, y: cy),
                        startRadius: 2,
                        endRadius: rad
                    )
                )
            }

        case .rainCloudsMercy:
            // Drifting cloud-mist pillows & fine diagonal rain-shimmer lines
            for c in 0..<3 {
                let cx = w * (0.25 + CGFloat(c) * 0.28) + driftX * (c == 1 ? -0.8 : 0.9)
                let cy = h * (0.24 + CGFloat(c % 2) * 0.12)
                let rw = w * 0.34
                let rh = h * 0.22
                ctx.fill(
                    Path(ellipseIn: CGRect(x: cx - rw * 0.5, y: cy - rh * 0.5, width: rw, height: rh)),
                    with: .radialGradient(
                        Gradient(colors: [primary.opacity(subAlpha * 0.85), .clear]),
                        center: CGPoint(x: cx, y: cy),
                        startRadius: 2,
                        endRadius: rw * 0.5
                    )
                )
            }
            for rIdx in 0..<5 {
                let progress = CGFloat(fmod(time * 0.38 + Double(rIdx) * 0.21, 1.0))
                let x = w * (0.22 + CGFloat(rIdx) * 0.15) - progress * 14
                let y = h * 0.15 + progress * h * 0.65
                var drop = Path()
                drop.move(to: CGPoint(x: x, y: y))
                drop.addLine(to: CGPoint(x: x - 4, y: y + 13))
                ctx.stroke(drop, with: .color(secondary.opacity(subAlpha * Double(1.0 - abs(progress - 0.5) * 1.8))), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            }

        case .cosmicTwilightHorizon:
            // Breathing cosmic horizon arc & subtle eclipse ring
            let ringR = min(w, h) * (0.26 + CGFloat(sin(time * 0.7)) * 0.018)
            let ringCenter = CGPoint(x: w * 0.80 + driftX * 0.3, y: h * 0.42 + driftY * 0.3)
            let ringRect = CGRect(x: ringCenter.x - ringR, y: ringCenter.y - ringR, width: ringR * 2, height: ringR * 2)
            ctx.stroke(
                Path(ellipseIn: ringRect),
                with: .color(secondary.opacity(baseAlpha * 0.85)),
                style: StrokeStyle(lineWidth: 1.25)
            )
            var arc = Path()
            arc.move(to: CGPoint(x: 0, y: h * 0.86))
            arc.addQuadCurve(to: CGPoint(x: w, y: h * 0.78), control: CGPoint(x: w * 0.52 + driftX, y: h * 0.56))
            ctx.stroke(arc, with: .color(primary.opacity(baseAlpha * 0.9)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))

        case .wovenSanctuaryWaves:
            // Protective concentric silk waves breathing harmoniously
            for k in 0..<3 {
                var silk = Path()
                let yMid = h * (0.44 + CGFloat(k) * 0.15)
                let phase = CGFloat(time * 0.72 + Double(k) * 0.9)
                silk.move(to: CGPoint(x: -4, y: yMid))
                silk.addCurve(
                    to: CGPoint(x: w + 4, y: yMid - 8),
                    control1: CGPoint(x: w * 0.34, y: yMid - sin(phase) * h * 0.16),
                    control2: CGPoint(x: w * 0.68, y: yMid + cos(phase) * h * 0.16)
                )
                let col = (k % 2 == 0) ? primary : secondary
                ctx.stroke(silk, with: .color(col.opacity(baseAlpha * 0.78)), style: StrokeStyle(lineWidth: 1.35, lineCap: .round))
            }
        }
    }
}
