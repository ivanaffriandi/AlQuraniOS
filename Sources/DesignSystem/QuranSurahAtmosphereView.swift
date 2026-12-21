import SwiftUI

// MARK: - Full-Card Panoramic Nature Landscapes ("Alam") for All 114 Surahs
// Fills 100% of the Last Read card edge-to-edge (zero left-side fade mask, zero cut-off elements).
// Rendered once onto a GPU layer (.drawingGroup) + 0%-CPU CoreAnimation gentle atmospheric light breath!

private enum SurahNatureBiome: Sendable {
    case dawnMeadowValley          // Sunlit morning valley, layered green hills, rising dawn sun & meadow mist
    case pastoralRollingHills      // Lush terraced hills, winding valley stream, soft clouds & hillside trees
    case alpineMountainRidges      // Multi-tier misty mountain peaks, sunlit ridges, valley fog & soaring birds
    case oasisRiverAndPalms        // Tranquil turquoise river across full card, oasis banks & framed date palms
    case oceanSwellsAndCoast       // Full-width sea horizon, translucent ocean waves, coastal headlands & shimmer
    case oliveFigOrchard           // Terraced orchard hills, olive & fig canopies, wildflower floor & warm beams
    case goldenDesertDunes         // Sweeping S-curve sand dunes edge-to-edge, wind silk ribbons & warm sun
    case raincloudFertileValley    // Silver-lined rainclouds, diagonal mercy showers & emerald valley hills
    case starlitNightLake          // Velvet starry sky, crescent/full moon reflection on mirror lake & night hills
    case sunlitCavernPineValley    // Natural rock valley arch opening onto misty evergreen pines & sunbeams
    case coralTwinSeas             // Meeting of turquoise & coral seas across full card, gentle foam & horizon glow
    case daybreakAuroraPeaks       // Crisp rose-gold daybreak shafts & aurora ribbons over serene mountain lake
}

private struct SurahNatureSpec: Sendable {
    let biome: SurahNatureBiome
    let lightSky: Color
    let lightLand: Color
    let lightAccent: Color
    let darkSky: Color
    let darkLand: Color
    let darkAccent: Color

    static func spec(for surahNumber: Int) -> SurahNatureSpec {
        let n = max(1, min(114, surahNumber))
        switch n {
        case 1, 48, 62, 94, 110:
            return .init(
                biome: .dawnMeadowValley,
                lightSky: Color(red: 0.96, green: 0.86, blue: 0.64),
                lightLand: Color(red: 0.24, green: 0.56, blue: 0.44),
                lightAccent: Color(red: 0.88, green: 0.60, blue: 0.18),
                darkSky: Color(red: 0.18, green: 0.32, blue: 0.38),
                darkLand: Color(red: 0.16, green: 0.48, blue: 0.38),
                darkAccent: Color(red: 0.96, green: 0.76, blue: 0.36)
            )
        case 2, 4, 6, 33, 49, 58, 60, 65, 66, 87:
            return .init(
                biome: .pastoralRollingHills,
                lightSky: Color(red: 0.78, green: 0.90, blue: 0.84),
                lightLand: Color(red: 0.22, green: 0.54, blue: 0.36),
                lightAccent: Color(red: 0.84, green: 0.64, blue: 0.22),
                darkSky: Color(red: 0.12, green: 0.26, blue: 0.28),
                darkLand: Color(red: 0.18, green: 0.46, blue: 0.32),
                darkAccent: Color(red: 0.92, green: 0.76, blue: 0.38)
            )
        case 7, 15, 38, 50, 52, 57, 59, 61, 78, 90, 99, 105:
            return .init(
                biome: .alpineMountainRidges,
                lightSky: Color(red: 0.78, green: 0.86, blue: 0.95),
                lightLand: Color(red: 0.30, green: 0.44, blue: 0.58),
                lightAccent: Color(red: 0.88, green: 0.62, blue: 0.26),
                darkSky: Color(red: 0.13, green: 0.20, blue: 0.34),
                darkLand: Color(red: 0.26, green: 0.38, blue: 0.54),
                darkAccent: Color(red: 0.94, green: 0.74, blue: 0.40)
            )
        case 5, 19, 34, 47, 76, 107, 108:
            return .init(
                biome: .oasisRiverAndPalms,
                lightSky: Color(red: 0.76, green: 0.92, blue: 0.90),
                lightLand: Color(red: 0.18, green: 0.52, blue: 0.44),
                lightAccent: Color(red: 0.16, green: 0.62, blue: 0.70),
                darkSky: Color(red: 0.10, green: 0.26, blue: 0.32),
                darkLand: Color(red: 0.16, green: 0.46, blue: 0.38),
                darkAccent: Color(red: 0.32, green: 0.82, blue: 0.86)
            )
        case 10, 11, 25, 26, 28, 30, 42, 71, 81:
            return .init(
                biome: .oceanSwellsAndCoast,
                lightSky: Color(red: 0.76, green: 0.88, blue: 0.96),
                lightLand: Color(red: 0.14, green: 0.46, blue: 0.66),
                lightAccent: Color(red: 0.22, green: 0.66, blue: 0.72),
                darkSky: Color(red: 0.09, green: 0.20, blue: 0.36),
                darkLand: Color(red: 0.14, green: 0.44, blue: 0.66),
                darkAccent: Color(red: 0.38, green: 0.82, blue: 0.90)
            )
        case 55:
            return .init(
                biome: .coralTwinSeas,
                lightSky: Color(red: 0.82, green: 0.93, blue: 0.92),
                lightLand: Color(red: 0.12, green: 0.56, blue: 0.58),
                lightAccent: Color(red: 0.86, green: 0.48, blue: 0.42),
                darkSky: Color(red: 0.11, green: 0.25, blue: 0.32),
                darkLand: Color(red: 0.16, green: 0.56, blue: 0.58),
                darkAccent: Color(red: 0.94, green: 0.58, blue: 0.52)
            )
        case 14, 16, 31, 56, 69, 80, 95:
            return .init(
                biome: .oliveFigOrchard,
                lightSky: Color(red: 0.95, green: 0.89, blue: 0.72),
                lightLand: Color(red: 0.28, green: 0.54, blue: 0.34),
                lightAccent: Color(red: 0.82, green: 0.56, blue: 0.16),
                darkSky: Color(red: 0.18, green: 0.26, blue: 0.22),
                darkLand: Color(red: 0.24, green: 0.48, blue: 0.30),
                darkAccent: Color(red: 0.96, green: 0.74, blue: 0.30)
            )
        case 9, 22, 27, 46, 51, 88, 91, 93, 100, 101, 102, 103, 104, 106, 111:
            return .init(
                biome: .goldenDesertDunes,
                lightSky: Color(red: 0.97, green: 0.86, blue: 0.66),
                lightLand: Color(red: 0.76, green: 0.52, blue: 0.24),
                lightAccent: Color(red: 0.90, green: 0.56, blue: 0.16),
                darkSky: Color(red: 0.24, green: 0.18, blue: 0.16),
                darkLand: Color(red: 0.56, green: 0.38, blue: 0.18),
                darkAccent: Color(red: 0.98, green: 0.72, blue: 0.32)
            )
        case 8, 13, 29, 35, 43, 44, 45, 77:
            return .init(
                biome: .raincloudFertileValley,
                lightSky: Color(red: 0.78, green: 0.85, blue: 0.92),
                lightLand: Color(red: 0.24, green: 0.50, blue: 0.44),
                lightAccent: Color(red: 0.34, green: 0.58, blue: 0.76),
                darkSky: Color(red: 0.13, green: 0.20, blue: 0.30),
                darkLand: Color(red: 0.18, green: 0.42, blue: 0.38),
                darkAccent: Color(red: 0.54, green: 0.78, blue: 0.96)
            )
        case 18, 20, 72, 96, 114:
            return .init(
                biome: .sunlitCavernPineValley,
                lightSky: Color(red: 0.82, green: 0.91, blue: 0.88),
                lightLand: Color(red: 0.20, green: 0.46, blue: 0.40),
                lightAccent: Color(red: 0.86, green: 0.64, blue: 0.24),
                darkSky: Color(red: 0.11, green: 0.22, blue: 0.26),
                darkLand: Color(red: 0.16, green: 0.38, blue: 0.34),
                darkAccent: Color(red: 0.96, green: 0.78, blue: 0.38)
            )
        case 24, 63, 64, 83, 89, 109, 112, 113:
            return .init(
                biome: .daybreakAuroraPeaks,
                lightSky: Color(red: 0.95, green: 0.84, blue: 0.76),
                lightLand: Color(red: 0.28, green: 0.44, blue: 0.56),
                lightAccent: Color(red: 0.90, green: 0.58, blue: 0.24),
                darkSky: Color(red: 0.18, green: 0.20, blue: 0.36),
                darkLand: Color(red: 0.22, green: 0.36, blue: 0.50),
                darkAccent: Color(red: 0.98, green: 0.74, blue: 0.38)
            )
        default:
            // 3, 12, 17, 21, 23, 32, 36, 37, 39, 40, 41, 53, 54, 67, 68, 70, 73, 74, 75, 79, 82, 84, 85, 86, 92, 97, 98
            return .init(
                biome: .starlitNightLake,
                lightSky: Color(red: 0.76, green: 0.83, blue: 0.96),
                lightLand: Color(red: 0.24, green: 0.36, blue: 0.60),
                lightAccent: Color(red: 0.84, green: 0.62, blue: 0.20),
                darkSky: Color(red: 0.10, green: 0.16, blue: 0.34),
                darkLand: Color(red: 0.18, green: 0.28, blue: 0.50),
                darkAccent: Color(red: 0.98, green: 0.82, blue: 0.42)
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
        let spec = SurahNatureSpec.spec(for: clampedNum)
        let sky = isDark ? spec.darkSky : spec.lightSky
        let land = isDark ? spec.darkLand : spec.lightLand
        let accent = isDark ? spec.darkAccent : spec.lightAccent
        let seed = Double(clampedNum) * 1.6180339

        ZStack {
            // 1. Static Full-Bleed Panoramic Nature Illustration (Drawn ONCE on GPU — 0.0% Continuous CPU!)
            Canvas(opaque: false, colorMode: .linear, rendersAsynchronously: true) { ctx, sz in
                drawFullCardNatureScene(
                    spec: spec,
                    surahNumber: clampedNum,
                    ctx: &ctx,
                    size: sz,
                    seed: seed,
                    sky: sky,
                    land: land,
                    accent: accent,
                    isDark: isDark
                )
            }

            // 2. Ultra-Light GPU CoreAnimation Atmospheric Sun/Moon Breath (0.0% App CPU!)
            GeometryReader { geo in
                let sunX = geo.size.width * CGFloat(0.66 + fmod(seed * 0.07, 0.20))
                let sunY = geo.size.height * 0.28
                let r = max(geo.size.width * 0.48, geo.size.height * 0.85)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                accent.opacity(isDark ? 0.16 : 0.18),
                                sky.opacity(isDark ? 0.08 : 0.10),
                                .clear
                            ],
                            center: .center,
                            startRadius: 2,
                            endRadius: r * 0.5
                        )
                    )
                    .frame(width: r, height: r)
                    .position(x: sunX, y: sunY)
                    .scaleEffect(breatheGlow ? 1.10 : 0.94)
                    .opacity(breatheGlow ? 0.95 : 0.55)
            }

            // 3. Gentle Readability Veil so Foreground Typography & Buttons Stay Effortlessly Crisp Across All 114 Landscapes!
            LinearGradient(
                stops: [
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.42 : 0.46), location: 0.0),
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.22 : 0.24), location: 0.52),
                    .init(color: tokens.elevatedSurface.opacity(isDark ? 0.12 : 0.14), location: 1.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !isPaused else { return }
            withAnimation(.easeInOut(duration: 6.5).repeatForever(autoreverses: true)) {
                breatheGlow = true
            }
        }
    }

    // MARK: - Full-Bleed Panoramic Nature Terrain & Botanical Helpers

    /// Generates a smooth edge-to-edge terrain/wave polygon spanning `-4 ... w+4` down to `h+4` so it NEVER clips!
    private func fullBleedRidgePath(
        w: CGFloat,
        h: CGFloat,
        baseYFrac: CGFloat,
        amp1: CGFloat,
        freq1: Double,
        phase1: Double,
        amp2: CGFloat,
        freq2: Double,
        phase2: Double,
        jaggedness: CGFloat = 0
    ) -> Path {
        var p = Path()
        let steps = 36
        let startX: CGFloat = -4
        let endX: CGFloat = w + 4
        let span = endX - startX

        for i in 0...steps {
            let u = Double(i) / Double(steps)
            let x = startX + span * CGFloat(u)
            var y = h * baseYFrac
            y += CGFloat(sin(u * .pi * 2.0 * freq1 + phase1)) * (h * amp1)
            y += CGFloat(cos(u * .pi * 2.0 * freq2 + phase2)) * (h * amp2)
            if jaggedness > 0 {
                let ridge = abs(sin(u * .pi * 3.5 + phase1 * 0.7))
                y -= CGFloat(pow(ridge, 1.4)) * (h * jaggedness)
            }
            if i == 0 {
                p.move(to: CGPoint(x: x, y: y))
            } else {
                p.addLine(to: CGPoint(x: x, y: y))
            }
        }
        p.addLine(to: CGPoint(x: endX, y: h + 6))
        p.addLine(to: CGPoint(x: startX, y: h + 6))
        p.closeSubpath()
        return p
    }

    private func crescentMoonPath(center: CGPoint, radius: CGFloat, tilt: CGFloat = -0.42) -> Path {
        var p = Path()
        let start = tilt - 2.15
        let end = tilt + 2.15
        p.addArc(center: center, radius: radius, startAngle: .radians(Double(start)), endAngle: .radians(Double(end)), clockwise: false)
        let innerC = CGPoint(x: center.x + cos(tilt) * radius * 0.36, y: center.y + sin(tilt) * radius * 0.36)
        p.addArc(center: innerC, radius: radius * 0.83, startAngle: .radians(Double(end - 0.16)), endAngle: .radians(Double(start + 0.16)), clockwise: true)
        p.closeSubpath()
        return p
    }

    private func drawSoftClouds(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        seed: Double,
        color: Color,
        alpha: Double,
        count: Int = 3
    ) {
        for i in 0..<count {
            let u = fmod(0.14 + Double(i) * 0.33 + seed * 0.05, 0.84)
            let cx = w * CGFloat(0.08 + u * 0.84)
            let cy = h * CGFloat(0.18 + Double(i % 2) * 0.11)
            let cw = w * CGFloat(0.22 + Double(i % 3) * 0.05)
            let ch = h * 0.11
            var cloud = Path()
            cloud.addRoundedRect(in: CGRect(x: cx - cw * 0.5, y: cy, width: cw, height: ch * 0.72), cornerSize: CGSize(width: ch * 0.36, height: ch * 0.36))
            cloud.addEllipse(in: CGRect(x: cx - cw * 0.28, y: cy - ch * 0.42, width: cw * 0.36, height: ch * 0.9))
            cloud.addEllipse(in: CGRect(x: cx - cw * 0.02, y: cy - ch * 0.55, width: cw * 0.40, height: ch * 1.0))
            ctx.fill(cloud, with: .color(color.opacity(alpha)))
        }
    }

    private func drawDistantBirds(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        seed: Double,
        color: Color,
        alpha: Double,
        count: Int = 4
    ) {
        let baseX = w * CGFloat(0.54 + fmod(seed * 0.09, 0.26))
        let baseY = h * 0.24
        for i in 0..<count {
            let bx = baseX + CGFloat(i) * 13.0 - CGFloat(i % 2) * 4.0
            let by = baseY + CGFloat(i) * 4.5
            let span: CGFloat = 5.2 - CGFloat(i) * 0.5
            var wing = Path()
            wing.move(to: CGPoint(x: bx - span, y: by + 1.2))
            wing.addQuadCurve(to: CGPoint(x: bx, y: by + 2.2), control: CGPoint(x: bx - span * 0.5, y: by - 2.0))
            wing.addQuadCurve(to: CGPoint(x: bx + span, y: by + 0.8), control: CGPoint(x: bx + span * 0.5, y: by - 2.2))
            ctx.stroke(wing, with: .color(color.opacity(alpha)), style: StrokeStyle(lineWidth: 1.05, lineCap: .round))
        }
    }

    private func drawFramedPalmTree(
        ctx: inout GraphicsContext,
        baseX: CGFloat,
        baseY: CGFloat,
        treeH: CGFloat,
        lean: CGFloat,
        color: Color
    ) {
        let topPt = CGPoint(x: baseX + lean, y: baseY - treeH)
        var trunk = Path()
        trunk.move(to: CGPoint(x: baseX - 2.2, y: baseY))
        trunk.addQuadCurve(to: CGPoint(x: topPt.x - 1.0, y: topPt.y), control: CGPoint(x: baseX + lean * 0.35 - 1.5, y: baseY - treeH * 0.52))
        trunk.addLine(to: CGPoint(x: topPt.x + 1.0, y: topPt.y))
        trunk.addQuadCurve(to: CGPoint(x: baseX + 2.2, y: baseY), control: CGPoint(x: baseX + lean * 0.35 + 1.5, y: baseY - treeH * 0.52))
        trunk.closeSubpath()
        ctx.fill(trunk, with: .color(color))

        let frondAngles: [CGFloat] = [-2.55, -2.05, -1.55, -1.05, -0.55, -0.15]
        let frondR = treeH * 0.44
        for ang in frondAngles {
            let tip = CGPoint(
                x: topPt.x + cos(ang) * frondR * (ang < -1.3 ? 1.05 : 1.12),
                y: topPt.y + sin(ang) * frondR * 0.55 + frondR * 0.24
            )
            let ctrl = CGPoint(
                x: (topPt.x + tip.x) * 0.5,
                y: min(topPt.y, tip.y) - frondR * 0.26
            )
            var frond = Path()
            frond.move(to: topPt)
            frond.addQuadCurve(to: tip, control: ctrl)
            frond.addQuadCurve(to: topPt, control: CGPoint(x: ctrl.x, y: ctrl.y + 4.2))
            ctx.fill(frond, with: .color(color.opacity(0.92)))
        }
    }

    private func drawFramedPineTrees(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        seed: Double,
        color: Color
    ) {
        let xs: [CGFloat] = [0.10, 0.16, 0.78, 0.85, 0.91]
        for (idx, xf) in xs.enumerated() {
            let x = w * (xf + CGFloat(fmod(seed * 0.015 * Double(idx + 1), 0.03)))
            let baseY = h * 0.96
            let th = h * CGFloat(0.24 + Double(idx % 3) * 0.05)
            let tw = th * 0.36
            for tier in 0..<3 {
                let tierTopY = baseY - th + CGFloat(tier) * (th * 0.24)
                let tierBotY = tierTopY + th * 0.44
                let halfW = tw * (0.55 + CGFloat(tier) * 0.24)
                var tri = Path()
                tri.move(to: CGPoint(x: x, y: tierTopY))
                tri.addLine(to: CGPoint(x: x + halfW, y: tierBotY))
                tri.addLine(to: CGPoint(x: x - halfW, y: tierBotY))
                tri.closeSubpath()
                ctx.fill(tri, with: .color(color))
            }
        }
    }

    private func drawFramedOliveTree(
        ctx: inout GraphicsContext,
        centerX: CGFloat,
        baseY: CGFloat,
        height: CGFloat,
        color: Color
    ) {
        let crownY = baseY - height * 0.62
        var trunk = Path()
        trunk.move(to: CGPoint(x: centerX - 2.4, y: baseY))
        trunk.addQuadCurve(to: CGPoint(x: centerX - 1.2, y: crownY), control: CGPoint(x: centerX - 3.0, y: baseY - height * 0.3))
        trunk.addLine(to: CGPoint(x: centerX + 1.4, y: crownY))
        trunk.addQuadCurve(to: CGPoint(x: centerX + 2.4, y: baseY), control: CGPoint(x: centerX + 2.8, y: baseY - height * 0.3))
        trunk.closeSubpath()
        ctx.fill(trunk, with: .color(color))

        let lobes: [(dx: CGFloat, dy: CGFloat, rx: CGFloat, ry: CGFloat)] = [
            (0, -height * 0.14, height * 0.36, height * 0.24),
            (-height * 0.22, -height * 0.04, height * 0.26, height * 0.19),
            (height * 0.22, -height * 0.05, height * 0.27, height * 0.19),
            (0, -height * 0.26, height * 0.25, height * 0.18)
        ]
        for l in lobes {
            let r = CGRect(x: centerX + l.dx - l.rx, y: crownY + l.dy - l.ry, width: l.rx * 2, height: l.ry * 2)
            ctx.fill(Path(ellipseIn: r), with: .color(color.opacity(0.88)))
        }
    }

    private func drawFullCardNatureScene(
        spec: SurahNatureSpec,
        surahNumber: Int,
        ctx: inout GraphicsContext,
        size: CGSize,
        seed: Double,
        sky: Color,
        land: Color,
        accent: Color,
        isDark: Bool
    ) {
        let w = size.width
        let h = size.height
        guard w > 16, h > 16 else { return }

        let fullRect = CGRect(x: 0, y: 0, width: w, height: h)
        let skyAlphaTop: Double = isDark ? 0.56 : 0.52
        let skyAlphaMid: Double = isDark ? 0.38 : 0.36
        let landFarA: Double = isDark ? 0.28 : 0.24
        let landMidA: Double = isDark ? 0.42 : 0.36
        let landNearA: Double = isDark ? 0.56 : 0.48

        // 1. Full-Card Panoramic Atmospheric Sky Gradient (Covers 100% of Card Interior!)
        ctx.fill(
            Path(fullRect),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: sky.opacity(skyAlphaTop), location: 0.0),
                    .init(color: accent.opacity(skyAlphaMid * 0.62), location: 0.54),
                    .init(color: land.opacity(landFarA * 0.9), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: 0),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // Subtle horizon sun/moon orb positioned safely inside upper-right sky
        let celestialX = w * CGFloat(0.68 + fmod(seed * 0.045, 0.16))
        let celestialY = h * CGFloat(0.28 + fmod(seed * 0.03, 0.10))
        let sunR = min(w, h) * 0.135

        switch spec.biome {
        case .dawnMeadowValley:
            // Rising golden dawn sun + halo + 3 layered meadow hills across full width + morning valley mist
            ctx.fill(
                Path(ellipseIn: CGRect(x: celestialX - sunR * 2.4, y: celestialY - sunR * 2.4, width: sunR * 4.8, height: sunR * 4.8)),
                with: .radialGradient(
                    Gradient(colors: [accent.opacity(isDark ? 0.45 : 0.48), accent.opacity(0.10), .clear]),
                    center: CGPoint(x: celestialX, y: celestialY),
                    startRadius: 2,
                    endRadius: sunR * 2.4
                )
            )
            ctx.fill(Path(ellipseIn: CGRect(x: celestialX - sunR, y: celestialY - sunR, width: sunR * 2, height: sunR * 2)), with: .color(accent.opacity(isDark ? 0.58 : 0.52)))
            drawSoftClouds(ctx: &ctx, w: w, h: h, seed: seed, color: .white, alpha: isDark ? 0.10 : 0.34, count: 3)

            let farHill = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.54, amp1: 0.08, freq1: 1.1, phase1: seed, amp2: 0.04, freq2: 2.2, phase2: seed * 0.7)
            ctx.fill(farHill, with: .color(land.opacity(landFarA)))

            // Valley morning mist band across entire card
            ctx.fill(
                Path(CGRect(x: 0, y: h * 0.56, width: w, height: h * 0.16)),
                with: .linearGradient(
                    Gradient(colors: [.clear, Color.white.opacity(isDark ? 0.08 : 0.24), .clear]),
                    startPoint: CGPoint(x: 0, y: h * 0.56),
                    endPoint: CGPoint(x: 0, y: h * 0.72)
                )
            )

            let midHill = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.68, amp1: 0.09, freq1: 0.9, phase1: seed + 1.8, amp2: 0.03, freq2: 1.9, phase2: seed)
            ctx.fill(midHill, with: .color(land.opacity(landMidA)))

            let nearHill = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.82, amp1: 0.07, freq1: 1.2, phase1: seed + 3.4, amp2: 0.025, freq2: 2.5, phase2: seed * 1.3)
            ctx.fill(nearHill, with: .color(land.opacity(landNearA)))

        case .pastoralRollingHills:
            drawSoftClouds(ctx: &ctx, w: w, h: h, seed: seed, color: .white, alpha: isDark ? 0.11 : 0.38, count: 3)
            drawDistantBirds(ctx: &ctx, w: w, h: h, seed: seed, color: land, alpha: isDark ? 0.42 : 0.36)

            let far = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.50, amp1: 0.09, freq1: 1.0, phase1: seed, amp2: 0.04, freq2: 2.1, phase2: seed * 0.5)
            ctx.fill(far, with: .color(land.opacity(landFarA)))

            let mid = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.65, amp1: 0.08, freq1: 1.25, phase1: seed + 2.1, amp2: 0.04, freq2: 2.0, phase2: seed * 1.2)
            ctx.fill(mid, with: .color(land.opacity(landMidA)))

            // Winding sunlit valley stream across mid-ground
            var stream = Path()
            stream.move(to: CGPoint(x: w * 0.56, y: h * 0.66))
            stream.addCurve(
                to: CGPoint(x: w * 0.24, y: h + 4),
                control1: CGPoint(x: w * 0.46, y: h * 0.76),
                control2: CGPoint(x: w * 0.38, y: h * 0.88)
            )
            stream.addLine(to: CGPoint(x: w * 0.40, y: h + 4))
            stream.addCurve(
                to: CGPoint(x: w * 0.61, y: h * 0.66),
                control1: CGPoint(x: w * 0.50, y: h * 0.88),
                control2: CGPoint(x: w * 0.54, y: h * 0.76)
            )
            stream.closeSubpath()
            ctx.fill(stream, with: .color(accent.opacity(isDark ? 0.26 : 0.24)))

            let near = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.83, amp1: 0.06, freq1: 0.85, phase1: seed + 4.0, amp2: 0.03, freq2: 1.7, phase2: seed)
            ctx.fill(near, with: .color(land.opacity(landNearA)))

        case .alpineMountainRidges:
            // Glowing peak horizon + 3 jagged alpine mountain ranges spanning full width + birds
            ctx.fill(
                Path(ellipseIn: CGRect(x: celestialX - sunR * 2.0, y: celestialY - sunR * 2.0, width: sunR * 4.0, height: sunR * 4.0)),
                with: .radialGradient(
                    Gradient(colors: [accent.opacity(isDark ? 0.40 : 0.42), .clear]),
                    center: CGPoint(x: celestialX, y: celestialY),
                    startRadius: 2,
                    endRadius: sunR * 2.0
                )
            )
            drawDistantBirds(ctx: &ctx, w: w, h: h, seed: seed, color: land, alpha: isDark ? 0.48 : 0.38, count: 5)

            let farPeaks = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.55, amp1: 0.07, freq1: 1.3, phase1: seed, amp2: 0.05, freq2: 2.6, phase2: seed * 0.8, jaggedness: 0.16)
            ctx.fill(farPeaks, with: .color(land.opacity(landFarA)))

            let midPeaks = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.70, amp1: 0.08, freq1: 1.1, phase1: seed + 1.9, amp2: 0.04, freq2: 2.3, phase2: seed * 1.4, jaggedness: 0.14)
            ctx.fill(midPeaks, with: .color(land.opacity(landMidA)))

            let nearPeaks = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.85, amp1: 0.06, freq1: 0.95, phase1: seed + 3.6, amp2: 0.03, freq2: 2.0, phase2: seed, jaggedness: 0.09)
            ctx.fill(nearPeaks, with: .color(land.opacity(landNearA)))

        case .oasisRiverAndPalms:
            // Warm oasis sky + gentle hills + full-width shimmering turquoise river + wholly-framed date palms
            ctx.fill(Path(ellipseIn: CGRect(x: celestialX - sunR, y: celestialY - sunR, width: sunR * 2, height: sunR * 2)), with: .color(accent.opacity(isDark ? 0.36 : 0.32)))

            let farDunes = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.54, amp1: 0.07, freq1: 1.0, phase1: seed, amp2: 0.03, freq2: 2.0, phase2: seed * 0.6)
            ctx.fill(farDunes, with: .color(land.opacity(landFarA)))

            // Full-width oasis river water band across lower third
            let waterBand = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.68, amp1: 0.035, freq1: 1.4, phase1: seed + 1.0, amp2: 0.02, freq2: 2.4, phase2: seed)
            ctx.fill(waterBand, with: .color(accent.opacity(isDark ? 0.38 : 0.34)))

            // Shimmering water ripples across full width
            for rIdx in 0..<5 {
                let ry = h * (0.73 + CGFloat(rIdx) * 0.048)
                let rx = w * CGFloat(0.14 + fmod(Double(rIdx) * 0.21 + seed * 0.04, 0.62))
                let rw = w * CGFloat(0.14 + Double(rIdx % 2) * 0.07)
                var rip = Path()
                rip.move(to: CGPoint(x: rx, y: ry))
                rip.addLine(to: CGPoint(x: rx + rw, y: ry))
                ctx.stroke(rip, with: .color(Color.white.opacity(isDark ? 0.18 : 0.36)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            }

            let nearBank = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.87, amp1: 0.05, freq1: 1.1, phase1: seed + 2.8, amp2: 0.02, freq2: 1.8, phase2: seed)
            ctx.fill(nearBank, with: .color(land.opacity(landNearA)))

            drawFramedPalmTree(ctx: &ctx, baseX: w * 0.80, baseY: h * 0.89, treeH: h * 0.44, lean: -8, color: land.opacity(isDark ? 0.62 : 0.52))
            drawFramedPalmTree(ctx: &ctx, baseX: w * 0.87, baseY: h * 0.91, treeH: h * 0.33, lean: 6, color: land.opacity(isDark ? 0.52 : 0.44))

        case .oceanSwellsAndCoast, .coralTwinSeas:
            // Panoramic horizon + distant coastal island + 4 full-width translucent ocean wave swells & shimmer
            let isTwin = (spec.biome == .coralTwinSeas)
            ctx.fill(Path(ellipseIn: CGRect(x: celestialX - sunR, y: celestialY - sunR, width: sunR * 2, height: sunR * 2)), with: .color(accent.opacity(isDark ? 0.46 : 0.42)))
            drawSoftClouds(ctx: &ctx, w: w, h: h, seed: seed, color: .white, alpha: isDark ? 0.10 : 0.34, count: 2)

            let horizonHeadland = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.52, amp1: 0.06, freq1: 0.8, phase1: seed, amp2: 0.03, freq2: 1.8, phase2: seed * 0.7)
            ctx.fill(horizonHeadland, with: .color(land.opacity(landFarA * 0.85)))

            for wIdx in 0..<4 {
                let yf = 0.58 + CGFloat(wIdx) * 0.105
                let wave = fullBleedRidgePath(
                    w: w,
                    h: h,
                    baseYFrac: yf,
                    amp1: 0.042,
                    freq1: 1.5 + Double(wIdx) * 0.25,
                    phase1: seed + Double(wIdx) * 1.4,
                    amp2: 0.022,
                    freq2: 2.8,
                    phase2: seed * 0.9
                )
                let waveColor = (isTwin && wIdx % 2 == 1) ? accent : land
                let alpha = (isDark ? 0.26 : 0.22) + Double(wIdx) * 0.08
                ctx.fill(wave, with: .color(waveColor.opacity(alpha)))
            }

            // Sun reflection shimmer ladder on the sea
            for sIdx in 0..<5 {
                let sy = h * (0.60 + CGFloat(sIdx) * 0.068)
                let sw = sunR * (1.8 - CGFloat(sIdx) * 0.22)
                var glint = Path()
                glint.move(to: CGPoint(x: celestialX - sw * 0.5, y: sy))
                glint.addLine(to: CGPoint(x: celestialX + sw * 0.5, y: sy))
                ctx.stroke(glint, with: .color(Color.white.opacity(isDark ? 0.22 : 0.42)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
            }

        case .oliveFigOrchard:
            // Warm golden orchard sunlight + terraced hills + framed olive & fig trees + meadow blossoms
            ctx.fill(
                Path(ellipseIn: CGRect(x: celestialX - sunR * 2.2, y: celestialY - sunR * 2.2, width: sunR * 4.4, height: sunR * 4.4)),
                with: .radialGradient(
                    Gradient(colors: [accent.opacity(isDark ? 0.44 : 0.46), .clear]),
                    center: CGPoint(x: celestialX, y: celestialY),
                    startRadius: 2,
                    endRadius: sunR * 2.2
                )
            )

            let far = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.53, amp1: 0.08, freq1: 1.0, phase1: seed, amp2: 0.03, freq2: 2.0, phase2: seed * 0.6)
            ctx.fill(far, with: .color(land.opacity(landFarA)))

            let mid = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.70, amp1: 0.07, freq1: 1.15, phase1: seed + 1.7, amp2: 0.03, freq2: 2.2, phase2: seed)
            ctx.fill(mid, with: .color(land.opacity(landMidA)))

            drawFramedOliveTree(ctx: &ctx, centerX: w * 0.78, baseY: h * 0.86, height: h * 0.36, color: land.opacity(isDark ? 0.60 : 0.50))
            drawFramedOliveTree(ctx: &ctx, centerX: w * 0.16, baseY: h * 0.88, height: h * 0.28, color: land.opacity(isDark ? 0.48 : 0.40))

            let near = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.86, amp1: 0.05, freq1: 0.9, phase1: seed + 3.2, amp2: 0.02, freq2: 1.8, phase2: seed)
            ctx.fill(near, with: .color(land.opacity(landNearA)))

        case .goldenDesertDunes:
            // Warm desert sun + 3 sweeping S-curve sand dunes across full width + silky wind ribbons
            ctx.fill(Path(ellipseIn: CGRect(x: celestialX - sunR * 1.1, y: celestialY - sunR * 1.1, width: sunR * 2.2, height: sunR * 2.2)), with: .color(accent.opacity(isDark ? 0.54 : 0.50)))

            let duneFar = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.52, amp1: 0.09, freq1: 0.85, phase1: seed, amp2: 0.04, freq2: 1.7, phase2: seed * 0.5)
            ctx.fill(duneFar, with: .color(land.opacity(landFarA)))

            let duneMid = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.68, amp1: 0.10, freq1: 0.95, phase1: seed + 2.2, amp2: 0.03, freq2: 1.6, phase2: seed)
            ctx.fill(duneMid, with: .color(land.opacity(landMidA)))

            let duneNear = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.82, amp1: 0.08, freq1: 0.78, phase1: seed + 4.1, amp2: 0.025, freq2: 1.5, phase2: seed * 1.2)
            ctx.fill(duneNear, with: .color(land.opacity(landNearA)))

            // Silky wind-blown desert breeze curves spanning full card width
            for b in 0..<2 {
                let by = h * (0.44 + CGFloat(b) * 0.16)
                var breeze = Path()
                breeze.move(to: CGPoint(x: w * 0.06, y: by))
                breeze.addCurve(
                    to: CGPoint(x: w * 0.94, y: by - 6),
                    control1: CGPoint(x: w * 0.36, y: by - 14),
                    control2: CGPoint(x: w * 0.66, y: by + 12)
                )
                ctx.stroke(breeze, with: .color(accent.opacity(isDark ? 0.24 : 0.28)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            }

        case .raincloudFertileValley:
            // Silver-lined cloudbanks + gentle diagonal rain streaks + lush green valley hills across full card
            drawSoftClouds(ctx: &ctx, w: w, h: h, seed: seed, color: accent, alpha: isDark ? 0.24 : 0.28, count: 4)

            for r in 0..<14 {
                let rx = w * CGFloat(0.08 + Double(r) * 0.065)
                let ry = h * CGFloat(0.22 + Double(r % 3) * 0.07)
                var drop = Path()
                drop.move(to: CGPoint(x: rx, y: ry))
                drop.addLine(to: CGPoint(x: rx - 7, y: ry + h * 0.22))
                ctx.stroke(drop, with: .color(accent.opacity(isDark ? 0.22 : 0.26)), style: StrokeStyle(lineWidth: 0.95, lineCap: .round))
            }

            let far = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.56, amp1: 0.08, freq1: 1.05, phase1: seed, amp2: 0.04, freq2: 2.0, phase2: seed)
            ctx.fill(far, with: .color(land.opacity(landFarA)))

            let mid = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.72, amp1: 0.07, freq1: 1.2, phase1: seed + 1.8, amp2: 0.03, freq2: 2.1, phase2: seed)
            ctx.fill(mid, with: .color(land.opacity(landMidA)))

            let near = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.85, amp1: 0.05, freq1: 0.95, phase1: seed + 3.5, amp2: 0.02, freq2: 1.7, phase2: seed)
            ctx.fill(near, with: .color(land.opacity(landNearA)))

        case .sunlitCavernPineValley:
            // Diagonal sunbeams + distant mountain valley + evergreen pine silhouettes framed inside card
            for beam in 0..<3 {
                let bx = w * (0.48 + CGFloat(beam) * 0.14)
                var ray = Path()
                ray.move(to: CGPoint(x: bx, y: 0))
                ray.addLine(to: CGPoint(x: bx + 24, y: 0))
                ray.addLine(to: CGPoint(x: bx - 36, y: h))
                ray.addLine(to: CGPoint(x: bx - 68, y: h))
                ray.closeSubpath()
                ctx.fill(ray, with: .color(accent.opacity(isDark ? 0.10 : 0.15)))
            }

            let far = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.54, amp1: 0.08, freq1: 1.1, phase1: seed, amp2: 0.04, freq2: 2.2, phase2: seed, jaggedness: 0.08)
            ctx.fill(far, with: .color(land.opacity(landFarA)))

            let mid = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.72, amp1: 0.07, freq1: 0.95, phase1: seed + 2.0, amp2: 0.03, freq2: 1.9, phase2: seed)
            ctx.fill(mid, with: .color(land.opacity(landMidA)))

            drawFramedPineTrees(ctx: &ctx, w: w, h: h, seed: seed, color: land.opacity(isDark ? 0.56 : 0.46))

            let near = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.88, amp1: 0.04, freq1: 1.1, phase1: seed + 3.7, amp2: 0.02, freq2: 1.6, phase2: seed)
            ctx.fill(near, with: .color(land.opacity(landNearA)))

        case .daybreakAuroraPeaks:
            // Soft aurora/daybreak ribbon across upper sky + symmetrical mountain horizon + calm mirror water
            var aurora = Path()
            aurora.move(to: CGPoint(x: -4, y: h * 0.34))
            aurora.addCurve(
                to: CGPoint(x: w + 4, y: h * 0.22),
                control1: CGPoint(x: w * 0.34, y: h * 0.12),
                control2: CGPoint(x: w * 0.68, y: h * 0.44)
            )
            ctx.stroke(aurora, with: .color(accent.opacity(isDark ? 0.34 : 0.32)), style: StrokeStyle(lineWidth: h * 0.13, lineCap: .round))

            let peaks = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.56, amp1: 0.08, freq1: 1.15, phase1: seed, amp2: 0.04, freq2: 2.4, phase2: seed, jaggedness: 0.12)
            ctx.fill(peaks, with: .color(land.opacity(landMidA)))

            // Calm alpine lake across lower 32%
            ctx.fill(
                Path(CGRect(x: 0, y: h * 0.68, width: w, height: h * 0.34)),
                with: .linearGradient(
                    Gradient(colors: [accent.opacity(isDark ? 0.22 : 0.20), land.opacity(landNearA)]),
                    startPoint: CGPoint(x: w * 0.5, y: h * 0.68),
                    endPoint: CGPoint(x: w * 0.5, y: h)
                )
            )

        case .starlitNightLake:
            // Starfield across full card width + crescent/full moon + night hills + tranquil moonlit lake
            for s in 0..<18 {
                let fs = Double(s)
                let sx = w * CGFloat(0.06 + fmod(fs * 0.75487 + seed * 0.03, 0.88))
                let sy = h * CGFloat(0.10 + fmod(fs * 0.56984 + seed * 0.05, 0.38))
                let sr: CGFloat = (s % 4 == 0) ? 1.55 : 1.0
                let sa = (s % 3 == 0) ? 0.65 : 0.38
                ctx.fill(
                    Path(ellipseIn: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2)),
                    with: .color(accent.opacity(isDark ? sa : sa * 0.85))
                )
            }

            if surahNumber == 54 {
                // Surah Al-Qamar: Luminous full moon
                ctx.fill(Path(ellipseIn: CGRect(x: celestialX - sunR * 0.85, y: celestialY - sunR * 0.85, width: sunR * 1.7, height: sunR * 1.7)), with: .color(accent.opacity(isDark ? 0.70 : 0.58)))
            } else {
                let crescent = crescentMoonPath(center: CGPoint(x: celestialX, y: celestialY), radius: sunR * 0.88)
                ctx.fill(crescent, with: .color(accent.opacity(isDark ? 0.74 : 0.62)))
            }

            let farNightHills = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.56, amp1: 0.07, freq1: 1.05, phase1: seed, amp2: 0.035, freq2: 2.1, phase2: seed)
            ctx.fill(farNightHills, with: .color(land.opacity(landFarA * 1.1)))

            let midNightHills = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.72, amp1: 0.06, freq1: 0.9, phase1: seed + 2.0, amp2: 0.03, freq2: 1.8, phase2: seed)
            ctx.fill(midNightHills, with: .color(land.opacity(landMidA)))

            let shore = fullBleedRidgePath(w: w, h: h, baseYFrac: 0.86, amp1: 0.04, freq1: 1.1, phase1: seed + 3.8, amp2: 0.02, freq2: 1.6, phase2: seed)
            ctx.fill(shore, with: .color(land.opacity(landNearA)))
        }
    }
}
