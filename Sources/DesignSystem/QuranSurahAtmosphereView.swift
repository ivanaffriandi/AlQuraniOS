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

// MARK: - Pre-Baked Physical Celestial Optics Cache (True 3D Selenographic Moon & Optical PSF Sky Sun — Zero Vector Clip-Art!)

enum SurahCelestialRasterCache {
    private static let lock = NSLock()
    private static var moonCache: [Int: CGImage] = [:]
    private static var rotatingMoonCache: [Int: CGImage] = [:]
    private static var sunCache: [Int: CGImage] = [:]
    static let rotationStepCount: Int = 48

    private static let didRegisterMemoryWarning: Bool = {
        NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: nil
        ) { _ in
            lock.lock()
            rotatingMoonCache.removeAll(keepingCapacity: false)
            lock.unlock()
        }
        return true
    }()

    @inline(__always)
    static func hash2D(_ ix: Int, _ iy: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Double(n & 0x7fffffff) / Double(0x7fffffff)
    }

    @inline(__always)
    private static func hash3D(_ ix: Int, _ iy: Int, _ iz: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263 &+ iz &* 1442695041
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Double(n & 0x7fffffff) / Double(0x7fffffff)
    }

    private static func valueNoise(_ x: Double, _ y: Double) -> Double {
        let ix = Int(floor(x)), iy = Int(floor(y))
        let fx = x - floor(x), fy = y - floor(y)
        let ux = fx * fx * (3.0 - 2.0 * fx)
        let uy = fy * fy * (3.0 - 2.0 * fy)
        let a = hash2D(ix, iy), b = hash2D(ix + 1, iy)
        let c = hash2D(ix, iy + 1), d = hash2D(ix + 1, iy + 1)
        return (a * (1 - ux) + b * ux) * (1 - uy) + (c * (1 - ux) + d * ux) * uy
    }

    private static func fbm(_ x: Double, _ y: Double, octaves: Int = 4) -> Double {
        var sum = 0.0, amp = 0.5, freq = 1.0, norm = 0.0
        for _ in 0..<octaves {
            sum += amp * valueNoise(x * freq, y * freq)
            norm += amp
            amp *= 0.5
            freq *= 2.07
        }
        return sum / max(0.0001, norm)
    }

    private static func cellular3D(_ x: Double, _ y: Double, _ z: Double) -> Double {
        let ix = Int(floor(x)), iy = Int(floor(y)), iz = Int(floor(z))
        var d1 = 9.0
        for dz in -1...1 {
            for dy in -1...1 {
                for dx in -1...1 {
                    let cx = ix + dx, cy = iy + dy, cz = iz + dz
                    let px = Double(cx) + 0.15 + 0.70 * hash3D(cx, cy, cz)
                    let py = Double(cy) + 0.15 + 0.70 * hash3D(cx &+ 71, cy &+ 37, cz &+ 19)
                    let pz = Double(cz) + 0.15 + 0.70 * hash3D(cx &+ 131, cy &+ 97, cz &+ 53)
                    let dist2 = (px - x) * (px - x) + (py - y) * (py - y) + (pz - z) * (pz - z)
                    if dist2 < d1 { d1 = dist2 }
                }
            }
        }
        return sqrt(d1)
    }

    private struct SelenographicMaps {
        let dim: Int
        let albedo: [Float]
        let basalt: [Float]
        let normX: [Float]
        let normY: [Float]
        let normZ: [Float]
    }

    private static let lunarMaps: SelenographicMaps = {
        let dim = 208
        let count = dim * dim
        var albedoMap = [Float](repeating: 0, count: count)
        var basaltMap = [Float](repeating: 0, count: count)
        var heightMap = [Float](repeating: 0, count: count)
        var nxMap = [Float](repeating: 0, count: count)
        var nyMap = [Float](repeating: 0, count: count)
        var nzMap = [Float](repeating: 0, count: count)

        let maria: [(lat: Double, lon: Double, rLat: Double, rLon: Double, depth: Double)] = [
            (33.0, -17.0, 21.0, 24.5, 0.44), // Mare Imbrium
            (27.5,  18.5, 18.0, 20.0, 0.46), // Mare Serenitatis
            ( 8.8,  30.5, 18.5, 22.5, 0.45), // Mare Tranquillitatis
            (17.0,  58.5, 12.5, 14.5, 0.48), // Mare Crisium
            (-4.5,  50.5, 17.0, 16.5, 0.39), // Mare Foecunditatis
            (-15.2, 34.5, 12.0, 13.0, 0.38), // Mare Nectaris
            (18.5, -45.0, 28.5, 24.5, 0.42), // Oceanus Procellarum N
            (-5.0, -42.0, 23.0, 20.5, 0.40), // Oceanus Procellarum S
            (-20.5, -15.5, 18.5, 19.5, 0.39), // Mare Nubium
            (-24.2, -39.0, 12.5, 13.5, 0.43), // Mare Humorum
            (56.5,  -2.0,  9.5, 39.0, 0.32)  // Mare Frigoris
        ]

        let craters: [(lat: Double, lon: Double, rad: Double, depth: Double, rim: Double, rayReach: Double, rayStr: Double)] = [
            (-43.3, -11.2, 3.8, 0.85, 0.24, 62.0, 0.26), // Tycho
            (  9.6, -20.1, 4.3, 0.88, 0.23, 36.0, 0.22), // Copernicus
            (  8.1, -38.0, 2.7, 0.72, 0.21, 22.0, 0.18), // Kepler
            ( 23.7, -47.4, 2.5, 0.76, 0.28, 18.0, 0.26), // Aristarchus
            ( 51.6,  -9.3, 4.2, 0.80, 0.16,  0.0, 0.00), // Plato
            (-58.4, -14.4, 7.2, 0.90, 0.14,  0.0, 0.00), // Clavius
            (-11.4,  26.4, 4.0, 0.82, 0.17,  0.0, 0.00)  // Theophilus
        ]

        let invR = 2.0 / Double(dim)
        for py in 0..<dim {
            let ny = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Double(px) + 0.5) * invR - 1.0
                let r2 = nx * nx + ny * ny
                let i = py * dim + px
                if r2 > 1.02 { continue }
                let nz = sqrt(max(0.0004, 1.0 - min(1.0, r2)))
                let latRad = asin(max(-1.0, min(1.0, -ny)))
                let cosLat = max(0.001, cos(latRad))
                let lonRad = atan2(nx, nz)
                let latDeg = latRad * 180.0 / .pi
                let lonDeg = lonRad * 180.0 / .pi

                let warpX = fbm(nx * 3.4 + 4.1, ny * 3.4 + nz * 2.2, octaves: 3) - 0.5
                let warpY = fbm(nx * 2.4 - nz * 3.2, ny * 3.4 + 9.3, octaves: 3) - 0.5
                let wLat = latDeg + warpX * 14.0
                let wLon = lonDeg + warpY * 17.0 / max(0.35, cosLat)

                let regolith = fbm(lonDeg * 0.14 + 11.0, latDeg * 0.14 + 5.0, octaves: 4)
                let grain = fbm(lonDeg * 0.50 + 23.0, latDeg * 0.50 + 17.0, octaves: 3)
                var albedo = 0.80 + 0.17 * regolith + 0.07 * (grain - 0.5)
                var elev = 0.22 * regolith + 0.10 * grain

                var mareMask = 0.0
                for m in maria {
                    let dist = hypot((wLat - m.lat) / m.rLat, (wLon - m.lon) / m.rLon)
                    if dist < 1.35 {
                        let f = max(0.0, min(1.0, (1.30 - dist) / 0.84))
                        mareMask += f * f * (3.0 - 2.0 * f) * m.depth * (1.0 - mareMask * 0.62)
                    }
                }
                mareMask = min(0.58, mareMask)
                let mareFlow = fbm(lonDeg * 0.24 + 31.0, latDeg * 0.24 + 47.0, octaves: 3)
                albedo -= mareMask * (0.94 + 0.24 * (0.5 - mareFlow))
                elev -= mareMask * 0.42

                let highlandW = max(0.18, 1.0 - mareMask * 1.45)
                let cellA = cellular3D(nx * 8.5 + 1.3, ny * 8.5 - 0.7, nz * 8.5 + 2.1)
                if cellA < 0.34 {
                    let u = cellA / 0.34
                    let rim = exp(-pow((u - 0.92) / 0.13, 2.0)) * 0.19
                    elev += (-(1.0 - u * u) * 0.32 + rim) * highlandW
                    albedo += rim * 0.20 * highlandW
                }
                let cellB = cellular3D(nx * 20.0 - 3.1, ny * 20.0 + 2.4, nz * 20.0 - 1.7)
                if cellB < 0.32 {
                    let u = cellB / 0.32
                    let rim = exp(-pow((u - 0.90) / 0.15, 2.0)) * 0.11
                    elev += (-(1.0 - u * u) * 0.18 + rim) * highlandW
                    albedo += rim * 0.13 * highlandW
                }

                for c in craters {
                    let dLat = latDeg - c.lat
                    let dLon = (lonDeg - c.lon) * cos(c.lat * .pi / 180.0)
                    let dist = hypot(dLat, dLon)
                    if dist < c.rad * 1.35 {
                        let u = dist / c.rad
                        if u < 1.0 { elev -= (1.0 - u * u) * 0.54 * c.depth }
                        let rimRing = exp(-pow((u - 0.96) / 0.14, 2.0))
                        elev += rimRing * 0.30 * c.depth
                        albedo += rimRing * c.rim
                    }
                    if c.rayReach > 0 && dist < c.rayReach && dist > c.rad * 0.55 {
                        let ang = atan2(dLat, dLon)
                        let rayN = fbm(cos(ang) * 15.0 + c.lat, sin(ang) * 15.0 + c.lon, octaves: 3)
                        let streak = max(0.0, rayN - 0.46) * 2.3
                        albedo += c.rayStr * streak * pow(max(0.0, 1.0 - dist / c.rayReach), 1.5)
                    }
                }

                albedoMap[i] = Float(max(0.16, min(1.0, albedo)))
                basaltMap[i] = Float(min(1.0, mareMask * 1.85))
                heightMap[i] = Float(elev)
                nxMap[i] = Float(nx)
                nyMap[i] = Float(ny)
                nzMap[i] = Float(nz)
            }
        }

        var outNX = nxMap, outNY = nyMap, outNZ = nzMap
        let bumpScale: Float = 2.35
        for py in 1..<(dim - 1) {
            for px in 1..<(dim - 1) {
                let i = py * dim + px
                let nz = nzMap[i]
                if nz <= 0.001 { continue }
                let dhdx = (heightMap[i + 1] - heightMap[i - 1]) * 0.5
                let dhdy = (heightMap[i + dim] - heightMap[i - dim]) * 0.5
                let atten = min(1.0, nz * 1.45) * bumpScale
                var pnx = nxMap[i] - dhdx * atten
                var pny = nyMap[i] - dhdy * atten
                var pnz = nz
                let inv = 1.0 / max(0.0001, sqrt(pnx * pnx + pny * pny + pnz * pnz))
                outNX[i] = pnx * inv
                outNY[i] = pny * inv
                outNZ[i] = pnz * inv
            }
        }
        return SelenographicMaps(dim: dim, albedo: albedoMap, basalt: basaltMap, normX: outNX, normY: outNY, normZ: outNZ)
    }()

    static func moonPhaseImage(illumination: Double, isWaxing: Bool) -> CGImage? {
        let f = min(1.0, max(0.06, illumination))
        let q = Int((f * 40.0).rounded())
        let key = q * 10 + (isWaxing ? 1 : 0)
        lock.lock()
        if let hit = moonCache[key] {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let maps = lunarMaps
        let dim = maps.dim
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)

        let cosP = Float(max(-0.92, min(1.0, 2.0 * f - 1.0)))
        let sinP = sqrt(max(0.0, 1.0 - cosP * cosP))
        let lx: Float = (isWaxing ? 1.0 : -1.0) * sinP
        let ly: Float = -0.08 * sinP
        let lz: Float = cosP
        let lInv = 1.0 / max(0.0001, sqrt(lx * lx + ly * ly + lz * lz))
        let sx = lx * lInv, sy = ly * lInv, sz = lz * lInv

        let invR: Float = 2.0 / Float(dim)
        for py in 0..<dim {
            let ny = (Float(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Float(px) + 0.5) * invR - 1.0
                let r2 = nx * nx + ny * ny
                if r2 > 1.0 { continue }
                let i = py * dim + px
                let idx = i * 4
                let r = sqrt(r2)
                let nz = sqrt(max(0.0004, 1.0 - r2))

                let alb = maps.albedo[i]
                let basalt = maps.basalt[i]
                let macroDot = nx * sx + ny * sy + nz * sz
                let microDot = maps.normX[i] * sx + maps.normY[i] * sy + maps.normZ[i] * sz
                let term = max(0.0, min(1.0, (macroDot + 0.055) / 0.125))
                let smoothTerm = term * term * (3.0 - 2.0 * term)
                let mu0 = max(0.0, microDot)
                let lommel = (mu0 / max(0.001, mu0 + 0.46 * maps.normZ[i] + 0.035)) * 1.54
                let relief = max(0.18, min(1.32, 0.78 + (microDot - macroDot) * 2.15))
                let lit = alb * lommel * relief * smoothTerm
                let earthshine = alb * (0.072 + 0.042 * nz) * (1.0 - smoothTerm)

                let cr = min(1.0, max(0.0, Double(lit) * (1.015 - 0.052 * Double(basalt)) + Double(earthshine) * 0.76))
                let cg = min(1.0, max(0.0, Double(lit) * (0.992 - 0.030 * Double(basalt)) + Double(earthshine) * 0.88))
                let cb = min(1.0, max(0.0, Double(lit) * (0.946 + 0.034 * Double(basalt)) + Double(earthshine) * 1.14))

                let edgeAA = max(0.0, min(1.0, (1.0 - Double(r)) * Double(dim) * 0.52))
                let aByte = UInt8(max(0, min(255, Int((edgeAA * 255.0).rounded()))))
                let af = Double(aByte) / 255.0
                pixels[idx + 0] = UInt8((cr * af * 255.0).rounded())
                pixels[idx + 1] = UInt8((cg * af * 255.0).rounded())
                pixels[idx + 2] = UInt8((cb * af * 255.0).rounded())
                pixels[idx + 3] = aByte
            }
        }

        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cgImg = CGImage(
                  width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else { return nil }

        lock.lock()
        if moonCache.count > 20 { moonCache.removeAll() }
        moonCache[key] = cgImg
        lock.unlock()
        return cgImg
    }

    // MARK: - Full-Globe Seamless 360° Equirectangular Selenographic Map for True 3D Spherical Rotation

    private struct EquirectangularLunarGlobe {
        let lonW: Int
        let latH: Int
        let albedo: [Float]
        let basalt: [Float]
        let dHdLon: [Float]
        let dHdLat: [Float]
    }

    private static let fullLunarGlobe: EquirectangularLunarGlobe = {
        let lonW = 288
        let latH = 144
        let total = lonW * latH
        var albedoArr = [Float](repeating: 0, count: total)
        var basaltArr = [Float](repeating: 0, count: total)
        var heightArr = [Float](repeating: 0, count: total)

        // Near-side + Far-side LRO Maria & Basins (latDeg, lonDeg in -180..180, rLat, rLon, depth)
        let globeMaria: [(lat: Double, lon: Double, rLat: Double, rLon: Double, depth: Double)] = [
            ( 33.0,  -17.0, 22.0, 26.0, 0.54), // Mare Imbrium
            ( 27.5,   18.5, 19.0, 21.5, 0.56), // Mare Serenitatis
            (  8.8,   30.5, 19.5, 24.0, 0.55), // Mare Tranquillitatis
            ( 17.0,   58.5, 13.5, 15.5, 0.58), // Mare Crisium
            ( -4.5,   50.5, 18.0, 17.5, 0.48), // Mare Foecunditatis
            (-15.2,   34.5, 13.0, 14.0, 0.47), // Mare Nectaris
            ( 18.5,  -45.0, 29.5, 26.0, 0.52), // Oceanus Procellarum N
            ( -5.0,  -42.0, 24.0, 22.0, 0.50), // Oceanus Procellarum S
            (-20.5,  -15.5, 19.5, 20.5, 0.48), // Mare Nubium
            (-24.2,  -39.0, 13.5, 14.5, 0.52), // Mare Humorum
            ( 56.5,   -2.0, 10.5, 40.0, 0.40), // Mare Frigoris
            (-19.4,  -92.8, 16.5, 18.0, 0.54), // Mare Orientale (West Limb)
            ( 27.3,  147.9, 15.0, 17.0, 0.52), // Mare Moscoviense (Far Side)
            (-20.4,  129.1, 13.0, 15.0, 0.55), // Tsiolkovskiy Dark Mare Floor (Far Side)
            (-53.0, -169.0, 28.0, 38.0, 0.44), // South Pole-Aitken Basin
            ( -8.2,   87.5, 14.0, 15.5, 0.48), // Mare Smythii (East Limb)
            ( 14.6,   99.2, 13.5, 15.0, 0.46)  // Mare Marginis / Humboldtianum
        ]

        let globeCraters: [(lat: Double, lon: Double, rad: Double, depth: Double, rim: Double, rayReach: Double, rayStr: Double)] = [
            (-43.3,  -11.2, 4.4, 0.92, 0.30, 64.0, 0.32), // Tycho
            (  9.6,  -20.1, 4.8, 0.94, 0.28, 38.0, 0.28), // Copernicus
            (  8.1,  -38.0, 3.2, 0.78, 0.26, 24.0, 0.22), // Kepler
            ( 23.7,  -47.4, 3.0, 0.82, 0.34, 22.0, 0.32), // Aristarchus
            ( 51.6,   -9.3, 4.6, 0.86, 0.20,  0.0, 0.00), // Plato
            (-58.4,  -14.4, 7.6, 0.92, 0.18,  0.0, 0.00), // Clavius
            (-11.4,   26.4, 4.5, 0.86, 0.22,  0.0, 0.00), // Theophilus
            ( 35.9,  102.8, 3.8, 0.84, 0.32, 42.0, 0.28), // Giordano Bruno Rays
            (  1.4, -128.7, 8.8, 0.88, 0.24,  0.0, 0.00), // Hertzsprung Basin
            ( -4.5, -157.4, 7.4, 0.86, 0.22,  0.0, 0.00)  // Korolev Basin
        ]

        @inline(__always)
        func wrapLonDiff(_ a: Double, _ b: Double) -> Double {
            var d = a - b
            while d > 180.0 { d -= 360.0 }
            while d < -180.0 { d += 360.0 }
            return d
        }

        for iy in 0..<latH {
            let latRad = ((Double(iy) + 0.5) / Double(latH) - 0.5) * .pi // -pi/2 .. +pi/2 (north up via -ny)
            let latDeg = -latRad * 180.0 / .pi
            let cosLat = max(0.08, cos(latRad))

            for ix in 0..<lonW {
                let lonRad = ((Double(ix) + 0.5) / Double(lonW) * 2.0 - 1.0) * .pi // -pi .. +pi
                let lonDeg = lonRad * 180.0 / .pi

                // Seamless 3D unit-sphere coordinates so -180°/+180° has ZERO seam!
                let sx3 = cos(latRad) * sin(lonRad)
                let sy3 = sin(latRad)
                let sz3 = cos(latRad) * cos(lonRad)

                let warpA = fbm(sx3 * 3.1 + 4.2, sy3 * 3.1 + sz3 * 2.3, octaves: 3) - 0.5
                let warpB = fbm(sz3 * 2.7 - sx3 * 2.4, sy3 * 3.3 + 8.7, octaves: 3) - 0.5
                let wLat = latDeg + warpA * 13.5
                let wLon = lonDeg + (warpB * 16.0) / max(0.35, cosLat)

                let regolith = fbm(sx3 * 4.5 + sz3 * 3.2 + 11.0, sy3 * 4.5 + 5.0, octaves: 4)
                let fine = fbm(sx3 * 12.0 - sz3 * 9.0 + 23.0, sy3 * 12.0 + 17.0, octaves: 3)
                var albedo = 0.84 + 0.16 * regolith + 0.08 * (fine - 0.5)
                var elev = 0.24 * regolith + 0.11 * fine

                var mareMask = 0.0
                for m in globeMaria {
                    let dLat = (wLat - m.lat) / m.rLat
                    let dLon = wrapLonDiff(wLon, m.lon) / m.rLon
                    let dist = hypot(dLat, dLon)
                    if dist < 1.34 {
                        let f = max(0.0, min(1.0, (1.28 - dist) / 0.82))
                        mareMask += f * f * (3.0 - 2.0 * f) * m.depth * (1.0 - mareMask * 0.55)
                    }
                }
                mareMask = min(0.42, mareMask)
                let mareFlow = fbm(sx3 * 7.5 + 31.0, sy3 * 7.5 + sz3 * 6.0 + 47.0, octaves: 3)
                // Natural pearl-ivory selenographic maria contrast (zero harsh black ink blotches!)
                albedo -= mareMask * (0.72 + 0.22 * (0.5 - mareFlow))
                elev -= mareMask * 0.34

                let highlandW = max(0.16, 1.0 - mareMask * 1.40)
                let cellA = cellular3D(sx3 * 8.2 + 1.3, sy3 * 8.2 - 0.7, sz3 * 8.2 + 2.1)
                if cellA < 0.34 {
                    let u = cellA / 0.34
                    let rim = exp(-pow((u - 0.92) / 0.13, 2.0)) * 0.22
                    elev += (-(1.0 - u * u) * 0.34 + rim) * highlandW
                    albedo += rim * 0.23 * highlandW
                }
                let cellB = cellular3D(sx3 * 18.5 - 3.1, sy3 * 18.5 + 2.4, sz3 * 18.5 - 1.7)
                if cellB < 0.32 {
                    let u = cellB / 0.32
                    let rim = exp(-pow((u - 0.90) / 0.15, 2.0)) * 0.13
                    elev += (-(1.0 - u * u) * 0.20 + rim) * highlandW
                    albedo += rim * 0.15 * highlandW
                }

                for c in globeCraters {
                    let dLat = latDeg - c.lat
                    let dLon = wrapLonDiff(lonDeg, c.lon) * cos(c.lat * .pi / 180.0)
                    let dist = hypot(dLat, dLon)
                    if dist < c.rad * 1.38 {
                        let u = dist / c.rad
                        if u < 1.0 { elev -= (1.0 - u * u) * 0.58 * c.depth }
                        let rimRing = exp(-pow((u - 0.96) / 0.14, 2.0))
                        elev += rimRing * 0.34 * c.depth
                        albedo += rimRing * c.rim
                    }
                    if c.rayReach > 0 && dist < c.rayReach && dist > c.rad * 0.55 {
                        let ang = atan2(dLat, dLon)
                        let rayN = fbm(cos(ang) * 14.0 + c.lat, sin(ang) * 14.0 + c.lon, octaves: 3)
                        let streak = max(0.0, rayN - 0.45) * 2.4
                        albedo += c.rayStr * streak * pow(max(0.0, 1.0 - dist / c.rayReach), 1.45)
                    }
                }

                let idx = iy * lonW + ix
                albedoArr[idx] = Float(max(0.32, min(1.0, albedo)))
                basaltArr[idx] = Float(min(1.0, mareMask * 1.85))
                heightArr[idx] = Float(elev)
            }
        }

        var gradLon = [Float](repeating: 0, count: total)
        var gradLat = [Float](repeating: 0, count: total)
        for iy in 0..<latH {
            let yPrev = max(0, iy - 1)
            let yNext = min(latH - 1, iy + 1)
            for ix in 0..<lonW {
                let xPrev = (ix - 1 + lonW) % lonW
                let xNext = (ix + 1) % lonW
                let idx = iy * lonW + ix
                gradLon[idx] = (heightArr[iy * lonW + xNext] - heightArr[iy * lonW + xPrev]) * 0.5
                gradLat[idx] = (heightArr[yNext * lonW + ix] - heightArr[yPrev * lonW + ix]) * 0.5
            }
        }

        return EquirectangularLunarGlobe(
            lonW: lonW,
            latH: latH,
            albedo: albedoArr,
            basalt: basaltArr,
            dHdLon: gradLon,
            dHdLat: gradLat
        )
    }()

    static func rotatingMoonPhaseImage(illumination: Double, isWaxing: Bool, rotationStep: Int) -> CGImage? {
        _ = didRegisterMemoryWarning
        let f = min(1.0, max(0.12, illumination))
        let q = Int((f * 24.0).rounded())
        let step = ((rotationStep % rotationStepCount) + rotationStepCount) % rotationStepCount
        let key = (q * 2 + (isWaxing ? 1 : 0)) * 128 + step

        lock.lock()
        if let hit = rotatingMoonCache[key] {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let globe = fullLunarGlobe
        let dim = 148
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)

        let cosP = Float(max(-0.88, min(1.0, 2.0 * f - 1.0)))
        let sinP = sqrt(max(0.0, 1.0 - cosP * cosP))
        let lx: Float = (isWaxing ? 1.0 : -1.0) * sinP
        let ly: Float = -0.08 * sinP
        let lz: Float = cosP
        let lInv = 1.0 / max(0.0001, sqrt(lx * lx + ly * ly + lz * lz))
        let sx = lx * lInv, sy = ly * lInv, sz = lz * lInv

        let lonShift = (Float(step) / Float(rotationStepCount)) * (2.0 * .pi)
        let bumpGain: Float = 1.55
        let invR: Float = 2.0 / Float(dim)
        let twoPi: Float = 2.0 * .pi

        for py in 0..<dim {
            let ny = (Float(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Float(px) + 0.5) * invR - 1.0
                let r2 = nx * nx + ny * ny
                if r2 > 1.0 { continue }
                let r = sqrt(r2)
                let nz = sqrt(max(0.0005, 1.0 - r2))

                // Map 3D view-sphere point (nx, ny, nz) to rotated selenographic (lon, lat)
                let latRad = asin(max(-1.0, min(1.0, ny)))
                var lonRad = atan2(nx, nz) + lonShift
                if lonRad > .pi { lonRad -= twoPi }
                if lonRad < -.pi { lonRad += twoPi }

                let u = (lonRad / twoPi + 0.5) * Float(globe.lonW) - 0.5
                let v = (latRad / .pi + 0.5) * Float(globe.latH) - 0.5

                let x0 = ((Int(floor(u)) % globe.lonW) + globe.lonW) % globe.lonW
                let x1 = (x0 + 1) % globe.lonW
                let y0 = max(0, min(globe.latH - 1, Int(floor(v))))
                let y1 = min(globe.latH - 1, y0 + 1)
                let tx = u - floor(u)
                let ty = v - floor(v)

                let i00 = y0 * globe.lonW + x0
                let i10 = y0 * globe.lonW + x1
                let i01 = y1 * globe.lonW + x0
                let i11 = y1 * globe.lonW + x1

                let alb = (globe.albedo[i00] * (1 - tx) + globe.albedo[i10] * tx) * (1 - ty)
                        + (globe.albedo[i01] * (1 - tx) + globe.albedo[i11] * tx) * ty
                let basalt = (globe.basalt[i00] * (1 - tx) + globe.basalt[i10] * tx) * (1 - ty)
                           + (globe.basalt[i01] * (1 - tx) + globe.basalt[i11] * tx) * ty
                let dLon = (globe.dHdLon[i00] * (1 - tx) + globe.dHdLon[i10] * tx) * (1 - ty)
                         + (globe.dHdLon[i01] * (1 - tx) + globe.dHdLon[i11] * tx) * ty
                let dLat = (globe.dHdLat[i00] * (1 - tx) + globe.dHdLat[i10] * tx) * (1 - ty)
                         + (globe.dHdLat[i01] * (1 - tx) + globe.dHdLat[i11] * tx) * ty

                // Tangent basis on view sphere for 3D crater relief normal perturbation
                let atten = min(1.0, nz * 1.45) * bumpGain
                var pnx = nx - (dLon * nz) * atten
                var pny = ny - dLat * atten
                var pnz = nz + (dLon * nx) * atten
                let nInv = 1.0 / max(0.0001, sqrt(pnx * pnx + pny * pny + pnz * pnz))
                pnx *= nInv; pny *= nInv; pnz *= nInv

                let macroDot = nx * sx + ny * sy + nz * sz
                let microDot = pnx * sx + pny * sy + pnz * sz
                let term = max(0.0, min(1.0, (macroDot + 0.060) / 0.135))
                let smoothTerm = term * term * (3.0 - 2.0 * term)
                let mu0 = max(0.0, microDot)
                let lommel = (mu0 / max(0.001, mu0 + 0.42 * pnz + 0.030)) * 1.52
                let relief = max(0.46, min(1.24, 0.86 + (microDot - macroDot) * 1.55))
                let lit = alb * lommel * relief * smoothTerm
                // Crisp subtle earthshine so unlit lunar maria texture remains softly discernible in 3D rotation!
                let earthshine = alb * (0.115 + 0.060 * nz) * (1.0 - smoothTerm)

                let cr = min(1.0, max(0.0, Double(lit) * (1.020 - 0.060 * Double(basalt)) + Double(earthshine) * 0.78))
                let cg = min(1.0, max(0.0, Double(lit) * (0.994 - 0.036 * Double(basalt)) + Double(earthshine) * 0.90))
                let cb = min(1.0, max(0.0, Double(lit) * (0.944 + 0.038 * Double(basalt)) + Double(earthshine) * 1.16))

                let edgeAA = max(0.0, min(1.0, (1.0 - Double(r)) * Double(dim) * 0.54))
                let aByte = UInt8(max(0, min(255, Int((edgeAA * 255.0).rounded()))))
                let af = Double(aByte) / 255.0
                let idx = (py * dim + px) * 4
                pixels[idx + 0] = UInt8((cr * af * 255.0).rounded())
                pixels[idx + 1] = UInt8((cg * af * 255.0).rounded())
                pixels[idx + 2] = UInt8((cb * af * 255.0).rounded())
                pixels[idx + 3] = aByte
            }
        }

        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cgImg = CGImage(
                  width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else { return nil }

        lock.lock()
        if rotatingMoonCache.count > 160 {
            rotatingMoonCache.removeAll(keepingCapacity: true)
        }
        rotatingMoonCache[key] = cgImg
        lock.unlock()
        return cgImg
    }

    static func solarPSFImage(warmth: Double) -> CGImage? {
        let w = min(1.0, max(0.0, warmth))
        let key = Int((w * 8.0).rounded())
        lock.lock()
        if let hit = sunCache[key] {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let dim = 208
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)
        let invR = 2.0 / Double(dim)
        let discR = 0.42

        for py in 0..<dim {
            let ny = (Double(py) + 0.5) * invR - 1.0
            for px in 0..<dim {
                let nx = (Double(px) + 0.5) * invR - 1.0
                let r = hypot(nx, ny)
                if r >= 1.0 { continue }
                let idx = (py * dim + px) * 4
                let dither = (hash2D(px &* 7 &+ 13, py &* 11 &+ 29) - 0.5) * 0.010

                var sr = 1.0, sg = 1.0, sb = 1.0, alpha = 0.0
                if r <= discR {
                    let u = r / discR
                    let mu = sqrt(max(0.0, 1.0 - u * u))
                    let core = pow(mu, 0.55)
                    sr = 1.0
                    sg = min(1.0, 0.996 * core + (0.94 - 0.18 * w) * (1.0 - core))
                    sb = min(1.0, 0.985 * pow(mu, 0.82) + (0.78 - 0.38 * w) * (1.0 - pow(mu, 0.82)))
                    alpha = u > 0.91 ? (1.0 - 0.08 * ((u - 0.91) / 0.09)) : 1.0
                } else {
                    let d = (r - discR) / (1.0 - discR)
                    let inner = exp(-d * 5.4) * 0.86
                    let wide = exp(-d * 2.25) * 0.32
                    let fade = pow(max(0.0, 1.0 - d), 1.85)
                    sr = 1.0
                    sg = (0.94 - 0.18 * w) * (1.0 - d * 0.16)
                    sb = max(0.18, (0.76 - 0.36 * w) * (1.0 - d * 0.38))
                    alpha = min(0.94, max(0.0, (inner + wide) * fade + dither * fade))
                }

                let aByte = UInt8(max(0, min(255, Int((alpha * 255.0).rounded()))))
                let af = Double(aByte) / 255.0
                pixels[idx + 0] = UInt8(max(0, min(255, Int((min(1.0, sr + dither) * af * 255.0).rounded()))))
                pixels[idx + 1] = UInt8(max(0, min(255, Int((min(1.0, sg + dither) * af * 255.0).rounded()))))
                pixels[idx + 2] = UInt8(max(0, min(255, Int((min(1.0, sb + dither) * af * 255.0).rounded()))))
                pixels[idx + 3] = aByte
            }
        }

        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cgImg = CGImage(
                  width: dim, height: dim, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: dim * 4,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else { return nil }

        lock.lock()
        sunCache[key] = cgImg
        lock.unlock()
        return cgImg
    }
}

// MARK: - 114 Distinct Qur'anic Celestial & Natural Landscape Blueprints (Zero Twin Cards Across All 114 Surahs!)

private enum SurahCelestialFeature: Sendable {
    case none
    case sun(elevationFrac: CGFloat, azimuthFrac: CGFloat, scale: CGFloat, warmth: Double)
    case moon(illumination: Double, isWaxing: Bool, elevationFrac: CGFloat, azimuthFrac: CGFloat, scale: CGFloat)
    case stars(starCount: Int, hasGuidingStar: Bool, guidingAzimuth: CGFloat, guidingElevation: CGFloat, milkyWayTilt: Double)

    var isNocturnal: Bool {
        switch self {
        case .moon, .stars: return true
        case .none, .sun: return false
        }
    }
}

private enum SurahTerrainArchetype: Sendable {
    case emeraldMistValleys      // Layered misty valleys & warm atmospheric air
    case terracedHighlands       // Rolling agricultural / olive-fig terraces
    case foldedAlpineMassif      // 4-5 receding tectonic mountain ranges
    case sheerCanyonMonoliths    // Dramatic steep escarpments & gorge passes
    case sculptedDesertErgs      // Wind-carved S-curve dunes & desert mesas
    case coastalCapeAndFjord     // Asymmetric coastal headland overlooking calm bay
    case archipelagoMistySea     // Staggered off-shore islands in misted sea
    case openPelagicHorizon      // Pure minimalist open sea horizon
    case stormyOceanSwells       // Deep rolling pelagic wave crests & nimbus sky
    case twinSeasConfluence      // Overhead optical confluence of two distinct seas
    case aerialTurquoiseShoals   // Overhead translucent reef shoals & caustics
    case windingRiverEstuary     // Serpentine reflective river curving between banks
    case troposphereCloudSea     // High-altitude billowing cloud-sea strata
    case silverRainNimbusLake    // Storm-cloud strata & perspective raindrop ripples
}

private enum SurahMacroSlopeProfile: Int, CaseIterable, Sendable {
    case openBalanced = 0
    case rightCommandingMassif = 1
    case leftCoastalEscarpment = 2
    case centralGorgeSaddle = 3
    case twinFlankingHeights = 4
    case staggeredIslands = 5
    case diagonalAscending = 6
    case diagonalDescending = 7
}

private struct SurahHorizonPalette: Sendable {
    let skyZenith: Color
    let skyMid: Color
    let horizonGlow: Color
    let farRidge: Color
    let nearRidge: Color
    let waterOrMist: Color
}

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

        var hsb: (h: Double, s: Double, v: Double) {
            let ui = UIColor(red: CGFloat(min(1, max(0, r))), green: CGFloat(min(1, max(0, g))), blue: CGFloat(min(1, max(0, b))), alpha: 1.0)
            var h: CGFloat = 0, s: CGFloat = 0, v: CGFloat = 0, a: CGFloat = 0
            guard ui.getHue(&h, saturation: &s, brightness: &v, alpha: &a) else {
                return (0, 0, max(r, max(g, b)))
            }
            return (Double(h), Double(s), Double(v))
        }

        func gradedToThemeHue(
            targetHue: Double,
            huePull: Double,
            satScale: Double,
            minSat: Double,
            maxSat: Double,
            brightDelta: Double
        ) -> RGBA {
            let cur = hsb
            if maxSat <= 0.04 {
                let nextS = min(maxSat, cur.s * satScale)
                let nextV = min(0.99, max(0.04, cur.v + brightDelta))
                let out = UIColor(hue: CGFloat(targetHue - floor(targetHue)), saturation: CGFloat(max(0, nextS)), brightness: CGFloat(nextV), alpha: 1.0)
                var nr: CGFloat = 0, ng: CGFloat = 0, nb: CGFloat = 0, na: CGFloat = 0
                out.getRed(&nr, green: &ng, blue: &nb, alpha: &na)
                return RGBA(r: Double(nr), g: Double(ng), b: Double(nb), a: 1.0)
            }
            let wrappedTarget = targetHue - floor(targetHue)
            var delta = wrappedTarget - cur.h
            if delta > 0.5 { delta -= 1.0 }
            if delta < -0.5 { delta += 1.0 }
            var nextH = cur.h + delta * min(1.0, max(0.0, huePull))
            nextH = nextH - floor(nextH)

            let scaledS = cur.s < 0.04 ? (minSat * 0.65) : (cur.s * satScale)
            let nextS = min(maxSat, max(minSat, scaledS))
            let nextV = min(0.99, max(0.04, cur.v + brightDelta))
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
        isNocturnal: Bool,
        isDark: Bool,
        tokens: QuranThemeTokens
    ) -> SurahHorizonPalette {
        let n = Double(max(1, min(114, surahNumber)))
        // Multi-dimensional low-discrepancy R3 plastic-constant sequence gives all 114 Surahs noticeably distinct tonal personality while remaining harmonious with the active theme!
        let phi1 = fmod(n * 0.7548776662, 1.0)
        let phi2 = fmod(n * 0.5698402910 + 0.19, 1.0)
        let phi3 = fmod(n * 0.3247179572 + 0.37, 1.0)

        let surahHueOffset = (phi1 - 0.5) * 0.30   // ±54° natural atmospheric hue dispersion so all 114 Surahs have distinct color identity!
        let glowHueOffset = (phi2 - 0.5) * 0.22
        let brightDelta = (phi3 - 0.5) * (isDark || isNocturnal ? 0.085 : 0.095)

        let canvasRGB = RGBA.from(tokens.canvas, isDark: isDark)
        let surfaceRGB = RGBA.from(tokens.elevatedSurface, isDark: isDark)
        let insetRGB = RGBA.from(tokens.insetSurface, isDark: isDark)
        let accentRGB = RGBA.from(tokens.accent, isDark: isDark)
        let goldRGB = RGBA.from(tokens.softGold, isDark: isDark)

        let accentChroma = max(accentRGB.r, max(accentRGB.g, accentRGB.b)) - min(accentRGB.r, min(accentRGB.g, accentRGB.b))
        let insetChroma = max(insetRGB.r, max(insetRGB.g, insetRGB.b)) - min(insetRGB.r, min(insetRGB.g, insetRGB.b))
        let isMonochromeTheme = accentChroma < 0.08 && insetChroma < 0.08

        let accentHSB = accentRGB.hsb
        let insetHSB = insetRGB.hsb
        let goldHSB = goldRGB.hsb

        var hueGap = abs(insetHSB.h - accentHSB.h)
        if hueGap > 0.5 { hueGap = 1.0 - hueGap }
        let dominantThemeHue: Double = (isDark && insetChroma >= 0.09 && hueGap > 0.18)
            ? insetHSB.h
            : accentHSB.h

        let targetHue = dominantThemeHue + surahHueOffset
        var glowDelta = goldHSB.h - dominantThemeHue
        if glowDelta > 0.5 { glowDelta -= 1.0 }
        if glowDelta < -0.5 { glowDelta += 1.0 }
        let targetGlowHue = dominantThemeHue + glowDelta * 0.58 + glowHueOffset

        let baseSatFactor: Double = isMonochromeTheme
            ? 0.08
            : (0.78 + min(0.26, max(accentChroma, insetChroma) * 0.36))
        let satScale = (0.86 + phi2 * 0.28) * baseSatFactor
        let effectiveDark = isDark || isNocturnal

        let skyMinSat = isMonochromeTheme ? 0.0 : (effectiveDark ? 0.20 : 0.10)
        let skyMaxSat = isMonochromeTheme ? 0.03 : (effectiveDark ? 0.58 : 0.42)
        let ridgeMinSat = isMonochromeTheme ? 0.0 : (effectiveDark ? 0.22 : 0.18)
        let ridgeMaxSat = isMonochromeTheme ? 0.035 : (effectiveDark ? 0.62 : 0.58)
        let glowMinSat = isMonochromeTheme ? 0.02 : (effectiveDark ? 0.20 : 0.18)
        let glowMaxSat = isMonochromeTheme ? 0.12 : (effectiveDark ? 0.60 : 0.54)

        // Preserve each Surah's unique natural biome & time-of-day palette (ocean sapphire, oasis emerald, desert saffron, alpine dusk)
        // at 0.38 optical theme marriage so every Surah looks distinct while never clashing with any of the 15 app themes!
        let huePull = isMonochromeTheme ? 0.94 : 0.38
        let surfaceMix = isNocturnal && !isDark ? 0.04 : (isDark ? 0.16 : 0.14)

        let zenith = RGBA.from(p.skyZenith, isDark: isDark)
            .gradedToThemeHue(targetHue: targetHue, huePull: huePull, satScale: satScale * 0.90, minSat: skyMinSat, maxSat: skyMaxSat, brightDelta: brightDelta)
            .mixed(with: isNocturnal && !isDark ? accentRGB : canvasRGB, amount: isNocturnal && !isDark ? 0.14 : surfaceMix)
            .mixed(with: accentRGB, amount: isMonochromeTheme ? 0.02 : (effectiveDark ? 0.12 : 0.07))

        let mid = RGBA.from(p.skyMid, isDark: isDark)
            .gradedToThemeHue(targetHue: targetHue, huePull: huePull * 0.96, satScale: satScale * 0.88, minSat: skyMinSat, maxSat: skyMaxSat, brightDelta: brightDelta * 0.8)
            .mixed(with: surfaceRGB, amount: surfaceMix * 0.85)
            .mixed(with: accentRGB, amount: isMonochromeTheme ? 0.02 : (effectiveDark ? 0.10 : 0.06))

        let glow = RGBA.from(p.horizonGlow, isDark: isDark)
            .gradedToThemeHue(targetHue: targetGlowHue, huePull: huePull * 0.88, satScale: satScale * 0.94, minSat: glowMinSat, maxSat: glowMaxSat, brightDelta: 0)
            .mixed(with: goldRGB, amount: isMonochromeTheme ? 0.08 : (effectiveDark ? 0.24 : 0.18))

        let far = RGBA.from(p.farRidge, isDark: isDark)
            .gradedToThemeHue(targetHue: targetHue, huePull: huePull, satScale: satScale, minSat: ridgeMinSat, maxSat: ridgeMaxSat, brightDelta: brightDelta * 0.6)
            .mixed(with: accentRGB, amount: isMonochromeTheme ? 0.04 : (effectiveDark ? 0.16 : 0.13))
            .mixed(with: surfaceRGB, amount: surfaceMix * 0.5)

        let near = RGBA.from(p.nearRidge, isDark: isDark)
            .gradedToThemeHue(targetHue: targetHue, huePull: huePull * 1.04, satScale: satScale * 1.05, minSat: ridgeMinSat, maxSat: ridgeMaxSat, brightDelta: brightDelta * 0.5)
            .mixed(with: accentRGB, amount: isMonochromeTheme ? 0.05 : (effectiveDark ? 0.18 : 0.14))
            .mixed(with: isNocturnal && !isDark ? RGBA(r: 0.04, g: 0.06, b: 0.11, a: 1) : canvasRGB, amount: effectiveDark ? 0.20 : 0.08)

        let water = RGBA.from(p.waterOrMist, isDark: isDark)
            .gradedToThemeHue(targetHue: (targetHue + targetGlowHue) * 0.5, huePull: huePull * 0.94, satScale: satScale * 0.92, minSat: skyMinSat, maxSat: ridgeMaxSat * 0.88, brightDelta: brightDelta * 0.5)
            .mixed(with: accentRGB, amount: isMonochromeTheme ? 0.03 : (effectiveDark ? 0.14 : 0.10))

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

private struct SurahSceneBlueprint: Sendable {
    let surahNumber: Int
    let archetype: SurahTerrainArchetype
    let celestial: SurahCelestialFeature
    let slopeProfile: SurahMacroSlopeProfile
    let horizonYFrac: CGFloat
    let ridgeTiers: Int
    let amplitudeScale: CGFloat
    let roughness: Double
    let crease: Double
    let focalU: Double
    let mistDensity: Double
    let cloudDensity: Double
    let light: SurahHorizonPalette
    let dark: SurahHorizonPalette

    var isWaterForeground: Bool {
        switch archetype {
        case .coastalCapeAndFjord, .archipelagoMistySea, .openPelagicHorizon, .stormyOceanSwells, .twinSeasConfluence, .aerialTurquoiseShoals, .windingRiverEstuary, .silverRainNimbusLake:
            return true
        default:
            return false
        }
    }

    static func resolved(
        for surahNumber: Int,
        isDark: Bool,
        tokens: QuranThemeTokens
    ) -> (blueprint: SurahSceneBlueprint, palette: SurahHorizonPalette) {
        let clamped = max(1, min(114, surahNumber))
        let bp = make(for: clamped)
        let rawPalette = isDark ? bp.dark : bp.light
        let harmonized = SurahColorHarmonics.harmonize(
            base: rawPalette,
            surahNumber: clamped,
            isNocturnal: bp.celestial.isNocturnal,
            isDark: isDark,
            tokens: tokens
        )
        return (bp, harmonized)
    }

    /// Deterministically constructs a 1-of-114 unique natural & celestial scene matched to each Surah's Qur'anic imagery.
    static func make(for n: Int) -> SurahSceneBlueprint {
        let fn = Double(n)
        let u1 = fmod(fn * 0.6180339887 + 0.13, 1.0)
        let u2 = fmod(fn * 0.3819660113 + 0.29, 1.0)
        let u3 = fmod(fn * 0.7548776662 + 0.47, 1.0)
        let u4 = fmod(fn * 0.5698402910 + 0.61, 1.0)

        // 1. Thematic Celestial Assignment — Comprehensively Matched to Every Surah Depicting Sun/Dawn, Moon/Night, or Stars/Cosmos!
        let celestial: SurahCelestialFeature = {
            switch n {
            // --- PHOTOREALISTIC OPTICAL SUN & GOLDEN DAWN/ASR SURAHS ---
            case 91: // Ash-Shams ("By the Sun and its brightness")
                return .sun(elevationFrac: 0.24, azimuthFrac: 0.77, scale: 1.16, warmth: 0.34)
            case 93: // Ad-Duha ("By the morning brightness")
                return .sun(elevationFrac: 0.28, azimuthFrac: 0.72, scale: 1.08, warmth: 0.42)
            case 89: // Al-Fajr ("By the dawn")
                return .sun(elevationFrac: 0.50, azimuthFrac: 0.69, scale: 0.96, warmth: 0.80)
            case 113: // Al-Falaq ("Lord of the daybreak")
                return .sun(elevationFrac: 0.53, azimuthFrac: 0.75, scale: 0.94, warmth: 0.84)
            case 103: // Al-'Asr ("By the declining afternoon")
                return .sun(elevationFrac: 0.41, azimuthFrac: 0.28, scale: 1.12, warmth: 0.90)
            case 24: // An-Nur ("Light upon Light")
                return .sun(elevationFrac: 0.22, azimuthFrac: 0.66, scale: 1.14, warmth: 0.24)
            case 18: // Al-Kahf (18:17 Sun inclining past the cave canyon)
                return .sun(elevationFrac: 0.29, azimuthFrac: 0.81, scale: 1.04, warmth: 0.52)
            case 35: // Fatir (35:13 subjects the sun above cloud-sea)
                return .sun(elevationFrac: 0.24, azimuthFrac: 0.73, scale: 1.06, warmth: 0.32)
            case 78: // An-Naba' (78:13 "a burning lamp [sirajan wahhaja]")
                return .sun(elevationFrac: 0.25, azimuthFrac: 0.79, scale: 1.15, warmth: 0.40)
            case 20: // Ta-Ha (Warm Sinai sunrise)
                return .sun(elevationFrac: 0.43, azimuthFrac: 0.71, scale: 1.00, warmth: 0.68)
            case 5:  // Al-Ma'idah (Arafah golden afternoon valley sun)
                return .sun(elevationFrac: 0.35, azimuthFrac: 0.76, scale: 1.10, warmth: 0.82)
            case 1:  // Al-Fatihah (Opening dawn mercy over misty valley)
                return .sun(elevationFrac: 0.38, azimuthFrac: 0.64, scale: 1.02, warmth: 0.62)
            case 14: // Ibrahim (14:33 subjected sun and moon over river estuary)
                return .sun(elevationFrac: 0.32, azimuthFrac: 0.70, scale: 1.02, warmth: 0.56)
            case 16: // An-Nahl (16:12 night, day, sun & honeyed terraced hills)
                return .sun(elevationFrac: 0.30, azimuthFrac: 0.68, scale: 1.04, warmth: 0.48)
            case 22: // Al-Hajj (22:18 sun, moon, mountains & desert pilgrimage horizon)
                return .sun(elevationFrac: 0.34, azimuthFrac: 0.74, scale: 1.06, warmth: 0.72)
            case 25: // Al-Furqan (25:45 sun as guide over shadows & twin seas)
                return .sun(elevationFrac: 0.31, azimuthFrac: 0.67, scale: 1.00, warmth: 0.50)
            case 27: // An-Naml (27:24 Saba' radiant golden desert sun)
                return .sun(elevationFrac: 0.28, azimuthFrac: 0.75, scale: 1.10, warmth: 0.58)
            case 29: // Al-'Ankabut (29:61 subjected sun above high clouds)
                return .sun(elevationFrac: 0.27, azimuthFrac: 0.72, scale: 1.02, warmth: 0.38)
            case 31: // Luqman (31:29 merging night & day over ocean horizon)
                return .sun(elevationFrac: 0.40, azimuthFrac: 0.65, scale: 1.02, warmth: 0.76)
            case 38: // Sad (38:32 golden evening sun descending behind massif)
                return .sun(elevationFrac: 0.44, azimuthFrac: 0.78, scale: 1.08, warmth: 0.88)
            case 39: // Az-Zumar (39:5 wrapping day and night)
                return .sun(elevationFrac: 0.37, azimuthFrac: 0.69, scale: 1.00, warmth: 0.70)
            case 48: // Al-Fath (Tranquil Hudaybiyyah morning sun)
                return .sun(elevationFrac: 0.31, azimuthFrac: 0.66, scale: 1.04, warmth: 0.46)
            case 50: // Qaf (50:39 praise before sunrise & sunset over alpine crags)
                return .sun(elevationFrac: 0.39, azimuthFrac: 0.73, scale: 1.05, warmth: 0.78)
            case 94: // Ash-Sharh (Radiant relief breaking through parting clouds)
                return .sun(elevationFrac: 0.27, azimuthFrac: 0.68, scale: 1.06, warmth: 0.36)
            case 95: // At-Tin (Olive & Sinai highlands warm sun)
                return .sun(elevationFrac: 0.33, azimuthFrac: 0.74, scale: 1.04, warmth: 0.66)
            case 106: // Quraysh (Winter & summer caravan dunes sun)
                return .sun(elevationFrac: 0.35, azimuthFrac: 0.71, scale: 1.05, warmth: 0.74)
            case 110: // An-Nasr (Luminous morning coastal victory horizon)
                return .sun(elevationFrac: 0.30, azimuthFrac: 0.70, scale: 1.04, warmth: 0.44)

            // --- PHOTOREALISTIC 3D ROTATING SELENOGRAPHIC MOON SURAHS ---
            case 54: // Al-Qamar ("The Moon") — Majestic Full Badr Moon over sea!
                return .moon(illumination: 0.99, isWaxing: true, elevationFrac: 0.30, azimuthFrac: 0.77, scale: 1.16)
            case 97: // Al-Qadr ("The Night of Decree") — Serene Laylatul Qadr Moon
                return .moon(illumination: 0.84, isWaxing: true, elevationFrac: 0.26, azimuthFrac: 0.74, scale: 1.10)
            case 92: // Al-Layl ("By the night when it covers")
                return .moon(illumination: 0.28, isWaxing: true, elevationFrac: 0.24, azimuthFrac: 0.72, scale: 1.02)
            case 36: // Ya-Sin (36:39 "And the Moon — We determined for it phases [manazil]")
                return .moon(illumination: 0.52, isWaxing: true, elevationFrac: 0.27, azimuthFrac: 0.76, scale: 1.10)
            case 10: // Yunus (10:5 Moon phases & derived light over night sea)
                return .moon(illumination: 0.74, isWaxing: true, elevationFrac: 0.27, azimuthFrac: 0.73, scale: 1.10)
            case 2:  // Al-Baqarah (2:189 "They ask you about the new moons [al-ahillah]")
                return .moon(illumination: 0.18, isWaxing: true, elevationFrac: 0.25, azimuthFrac: 0.76, scale: 0.98)
            case 67: // Al-Mulk (Dominion of the seven heavens above night clouds)
                return .moon(illumination: 0.68, isWaxing: true, elevationFrac: 0.25, azimuthFrac: 0.78, scale: 1.08)
            case 73: // Al-Muzzammil (Standing in night vigil)
                return .moon(illumination: 0.34, isWaxing: true, elevationFrac: 0.26, azimuthFrac: 0.70, scale: 1.02)
            case 74: // Al-Muddaththir (74:33 "And by the night when it departs")
                return .moon(illumination: 0.22, isWaxing: false, elevationFrac: 0.28, azimuthFrac: 0.31, scale: 0.98)
            case 84: // Al-Inshiqaq (84:18 "And by the Moon when it becomes full [ittasaq]")
                return .moon(illumination: 0.96, isWaxing: true, elevationFrac: 0.37, azimuthFrac: 0.75, scale: 1.14)
            case 41: // Fussilat (41:37 night, day, sun, and moon)
                return .moon(illumination: 0.62, isWaxing: false, elevationFrac: 0.26, azimuthFrac: 0.73, scale: 1.04)
            case 75: // Al-Qiyamah (75:8 Earthshine shadowed crescent)
                return .moon(illumination: 0.16, isWaxing: false, elevationFrac: 0.28, azimuthFrac: 0.75, scale: 1.04)
            case 9:  // At-Tawbah (9:36 twelve lunar months in Allah's decree)
                return .moon(illumination: 0.25, isWaxing: true, elevationFrac: 0.26, azimuthFrac: 0.68, scale: 1.00)
            case 12: // Yusuf (12:4 celestial dream sky over desert dunes)
                return .moon(illumination: 0.44, isWaxing: true, elevationFrac: 0.25, azimuthFrac: 0.72, scale: 1.04)
            case 17: // Al-Isra' (17:1 Night Journey silver gibbous moon over dark swells)
                return .moon(illumination: 0.78, isWaxing: true, elevationFrac: 0.26, azimuthFrac: 0.74, scale: 1.08)
            case 21: // Al-Anbiya' (21:33 night, day, sun & moon swimming in an orbit)
                return .moon(illumination: 0.58, isWaxing: true, elevationFrac: 0.27, azimuthFrac: 0.71, scale: 1.04)
            case 44: // Ad-Dukhan (44:3 blessed night moonlit mist lake)
                return .moon(illumination: 0.80, isWaxing: true, elevationFrac: 0.26, azimuthFrac: 0.75, scale: 1.06)
            case 71: // Nuh (71:16 "And made the moon therein a light [nuran]")
                return .moon(illumination: 0.88, isWaxing: true, elevationFrac: 0.27, azimuthFrac: 0.76, scale: 1.12)

            // --- PHOTOREALISTIC STARFIELD & GALACTIC MILKY WAY NEBULA SURAHS ---
            case 53: // An-Najm ("By the star when it descends")
                return .stars(starCount: 68, hasGuidingStar: true, guidingAzimuth: 0.65, guidingElevation: 0.43, milkyWayTilt: -0.30)
            case 86: // At-Tariq ("The piercing star [An-Najm ath-Thaqib]")
                return .stars(starCount: 62, hasGuidingStar: true, guidingAzimuth: 0.64, guidingElevation: 0.42, milkyWayTilt: 0.28)
            case 85: // Al-Buruj ("By the sky containing great constellations")
                return .stars(starCount: 76, hasGuidingStar: false, guidingAzimuth: 0.63, guidingElevation: 0.43, milkyWayTilt: -0.22)
            case 37: // As-Saffat (37:6 "We adorned the nearest heaven with stars")
                return .stars(starCount: 70, hasGuidingStar: true, guidingAzimuth: 0.63, guidingElevation: 0.43, milkyWayTilt: 0.18)
            case 81: // At-Takwir ("When the stars fall, dispersing")
                return .stars(starCount: 64, hasGuidingStar: false, guidingAzimuth: 0.65, guidingElevation: 0.43, milkyWayTilt: -0.35)
            case 82: // Al-Infitar ("When the sky breaks apart and the stars scatter")
                return .stars(starCount: 64, hasGuidingStar: false, guidingAzimuth: 0.63, guidingElevation: 0.43, milkyWayTilt: 0.32)
            case 56: // Al-Waqi'ah (56:75 "I swear by the setting places of the stars")
                return .stars(starCount: 60, hasGuidingStar: true, guidingAzimuth: 0.62, guidingElevation: 0.44, milkyWayTilt: -0.18)
            case 15: // Al-Hijr (15:16 "We have placed constellations in the sky")
                return .stars(starCount: 68, hasGuidingStar: false, guidingAzimuth: 0.64, guidingElevation: 0.43, milkyWayTilt: 0.24)
            case 6:  // Al-An'am (6:97 "He placed for you the stars to be guided in darknesses of land and sea")
                return .stars(starCount: 64, hasGuidingStar: true, guidingAzimuth: 0.66, guidingElevation: 0.43, milkyWayTilt: -0.26)
            case 70: // Al-Ma'arij ("The Ascending Stairways")
                return .stars(starCount: 66, hasGuidingStar: false, guidingAzimuth: 0.64, guidingElevation: 0.43, milkyWayTilt: -0.40)
            case 77: // Al-Mursalat (77:8 stars over nocturnal rain lake)
                return .stars(starCount: 54, hasGuidingStar: false, guidingAzimuth: 0.63, guidingElevation: 0.43, milkyWayTilt: 0.20)
            case 79: // An-Nazi'at (79:27-29 "He raised its ceiling and darkened its night")
                return .stars(starCount: 66, hasGuidingStar: false, guidingAzimuth: 0.65, guidingElevation: 0.43, milkyWayTilt: -0.28)
            case 68: // Al-Qalam (Contemplative midnight star sky)
                return .stars(starCount: 52, hasGuidingStar: false, guidingAzimuth: 0.63, guidingElevation: 0.43, milkyWayTilt: 0.15)
            case 72: // Al-Jinn (72:8-9 nocturnal heavens & meteor guard)
                return .stars(starCount: 62, hasGuidingStar: false, guidingAzimuth: 0.65, guidingElevation: 0.43, milkyWayTilt: -0.24)
            case 114: // An-Nas (Quiet protective night sanctuary)
                return .stars(starCount: 50, hasGuidingStar: false, guidingAzimuth: 0.64, guidingElevation: 0.43, milkyWayTilt: 0.22)
            case 7:  // Al-A'raf (7:54 night covering day & stars subjected)
                return .stars(starCount: 60, hasGuidingStar: false, guidingAzimuth: 0.64, guidingElevation: 0.43, milkyWayTilt: -0.19)
            case 32: // As-Sajdah (32:16 night vigil prostration over calm archipelago)
                return .stars(starCount: 58, hasGuidingStar: false, guidingAzimuth: 0.63, guidingElevation: 0.43, milkyWayTilt: 0.21)
            case 51: // Adh-Dhariyat (51:17-18 night prayer & pre-dawn stars over dunes)
                return .stars(starCount: 62, hasGuidingStar: true, guidingAzimuth: 0.65, guidingElevation: 0.43, milkyWayTilt: -0.25)
            case 52: // At-Tur (52:49 "and at the retreat of the stars" over Mount Sinai)
                return .stars(starCount: 58, hasGuidingStar: true, guidingAzimuth: 0.62, guidingElevation: 0.43, milkyWayTilt: 0.26)
            case 76: // Al-Insan (76:26 long night starlit reflection)
                return .stars(starCount: 56, hasGuidingStar: false, guidingAzimuth: 0.64, guidingElevation: 0.43, milkyWayTilt: -0.16)
            case 87: // Al-A'la (Serene starlit high cloud-sea)
                return .stars(starCount: 56, hasGuidingStar: false, guidingAzimuth: 0.64, guidingElevation: 0.43, milkyWayTilt: 0.19)
            case 96: // Al-'Alaq (Cave Hira night revelation stars over monoliths)
                return .stars(starCount: 58, hasGuidingStar: true, guidingAzimuth: 0.64, guidingElevation: 0.43, milkyWayTilt: -0.23)

            default:
                return .none
            }
        }()

        // 2. Thematic Terrain & Seascape Archetype (Every Surah carefully matched + zero accidental clones!)
        let archetype: SurahTerrainArchetype = {
            switch n {
            case 55, 25:
                return .twinSeasConfluence           // Ar-Rahman & Al-Furqan (meeting of twin seas / barzakh)
            case 47, 76, 108:
                return .aerialTurquoiseShoals        // Al-Kawthar, Al-Insan, Muhammad
            case 11, 17, 31, 42, 71:
                return .stormyOceanSwells            // Hud, Nuh, Al-Isra', Luqman, Ash-Shura (deep ocean swells & ships)
            case 10, 54, 81, 82:
                return .openPelagicHorizon           // Yunus, Al-Qamar, At-Takwir, Al-Infitar (vast open sea mirror)
            case 6, 26, 28, 30, 113:
                return .coastalCapeAndFjord          // Al-An'am, Ash-Shu'ara', Al-Qasas, Ar-Rum, Al-Falaq
            case 24, 32, 45, 64, 97:
                return .archipelagoMistySea          // An-Nur, As-Sajdah, Al-Jathiyah, At-Taghabun, Al-Qadr
            case 14, 19, 34, 37, 98, 107:
                return .windingRiverEstuary          // Ibrahim, Maryam, Saba', As-Saffat, Al-Bayyinah, Al-Ma'un
            case 8, 13, 44, 74, 77:
                return .silverRainNimbusLake         // Ar-Ra'd, Al-Anfal, Ad-Dukhan, Al-Muddaththir, Al-Mursalat
            case 29, 35, 43, 48, 57, 61, 67, 70, 87, 112:
                return .troposphereCloudSea          // Fatir, Al-Mulk, Al-Ma'arij, Al-A'la, Al-Ikhlas, Al-Fath...
            case 12, 22, 27, 36, 46, 51, 73, 91, 100, 102, 106, 111:
                return .sculptedDesertErgs           // Al-Ahqaf, Ash-Shams, Adh-Dhariyat, Yusuf, Al-Hajj, Al-'Adiyat...
            case 15, 18, 69, 86, 88, 89, 90, 96, 104, 105:
                return .sheerCanyonMonoliths         // Al-Kahf, Al-Hijr, At-Tariq, Al-Ghashiyah, Al-Fajr, Al-Balad, Al-'Alaq, Al-Fil
            case 7, 20, 38, 41, 50, 52, 53, 56, 59, 75, 78, 79, 84, 92, 99, 101:
                return .foldedAlpineMassif           // At-Tur, Al-A'raf, Qaf, An-Najm, An-Naba', Az-Zalzalah, Al-Qari'ah...
            case 2, 3, 4, 16, 23, 60, 65, 66, 80, 83, 85, 93, 95, 103:
                return .terracedHighlands            // An-Nahl, At-Tin, Ad-Duha, Al-'Asr, Al-Buruj, Al-Baqarah, Ali 'Imran...
            default:
                // Distribute all remaining Surahs deterministically across distinct scenic archetypes so ZERO Surahs get dumped into a single duplicate bucket!
                let variedPool: [SurahTerrainArchetype] = [
                    .emeraldMistValleys,
                    .coastalCapeAndFjord,
                    .windingRiverEstuary,
                    .foldedAlpineMassif,
                    .archipelagoMistySea,
                    .troposphereCloudSea,
                    .sheerCanyonMonoliths,
                    .terracedHighlands,
                    .silverRainNimbusLake,
                    .sculptedDesertErgs
                ]
                return variedPool[(n * 7 + Int((u2 * 11.0).rounded())) % variedPool.count]
            }
        }()

        // 3. Per-Surah Distinct Macro-Silhouette Envelope & Camera Framing
        let slopeProfile: SurahMacroSlopeProfile = {
            switch n {
            case 52: return .rightCommandingMassif   // Mount Sinai commanding peak on right
            case 5, 7: return .twinFlankingHeights   // Al-Ma'idah Arafah valley & Al-A'raf twin heights
            case 89, 18, 113: return .centralGorgeSaddle // Canyon gorge framing dawn/cave light
            case 6, 30, 26: return .leftCoastalEscarpment
            case 24, 97, 32: return .staggeredIslands
            default:
                let all = SurahMacroSlopeProfile.allCases
                return all[(n * 5 + Int((u3 * 7.0).rounded())) % all.count]
            }
        }()

        let rawHorizonFrac: CGFloat = (n == 5) ? 0.58 : CGFloat(0.45 + u1 * 0.21) // Unique camera horizon line across 0.45 ... 0.66
        let horizonYFrac: CGFloat = {
            switch celestial {
            case .sun, .moon:
                // Guarantee a generous unobstructed mid-right sky window above the ridge/sea (100% clear of top header metadata & bottom action pills!)
                return max(0.57, min(0.64, rawHorizonFrac))
            default:
                return rawHorizonFrac
            }
        }()
        let ridgeTiers: Int = (n == 5) ? 4 : (2 + (n * 3 + Int((u2 * 5.0).rounded())) % 3) // 2, 3, or 4 distinct depth planes
        let amplitudeScale: CGFloat = (n == 5) ? 1.18 : CGFloat(0.76 + u3 * 0.56)
        let roughness = (n == 5) ? 0.44 : (0.26 + u4 * 0.56)
        let crease: Double = {
            if n == 5 { return 0.22 }
            switch archetype {
            case .sheerCanyonMonoliths: return 0.46 + u2 * 0.22
            case .foldedAlpineMassif:   return 0.30 + u1 * 0.26
            case .sculptedDesertErgs:   return 0.24 + u3 * 0.18
            default:                    return 0.04 + u2 * 0.16
            }
        }()
        let focalU = (n == 5) ? 0.54 : (0.22 + u1 * 0.60)
        let mistDensity = (n == 5) ? 0.34 : (0.14 + u2 * 0.30)
        let cloudDensity = (n == 5) ? 0.28 : (0.10 + u4 * 0.32)

        let palettes = basePalettes(archetype: archetype, celestial: celestial, surahNumber: n)

        return SurahSceneBlueprint(
            surahNumber: n,
            archetype: archetype,
            celestial: celestial,
            slopeProfile: slopeProfile,
            horizonYFrac: horizonYFrac,
            ridgeTiers: ridgeTiers,
            amplitudeScale: amplitudeScale,
            roughness: roughness,
            crease: crease,
            focalU: focalU,
            mistDensity: mistDensity,
            cloudDensity: cloudDensity,
            light: palettes.light,
            dark: palettes.dark
        )
    }

    private static func basePalettes(
        archetype: SurahTerrainArchetype,
        celestial: SurahCelestialFeature,
        surahNumber n: Int
    ) -> (light: SurahHorizonPalette, dark: SurahHorizonPalette) {
        // Nocturnal Moon & Star Surahs preserve a rich twilight-sapphire / deep-cosmos sky in BOTH Light & Dark Mode so real Moon & Stars shine authentically!
        switch celestial {
        case .moon(let illum, _, _, _, _):
            let isWarmHarvest = (n == 84 || n == 75)
            let moonGlowDark = isWarmHarvest
                ? Color(red: 0.86, green: 0.62, blue: 0.44)
                : Color(red: 0.62 + 0.14 * illum, green: 0.72 + 0.12 * illum, blue: 0.88)
            return (
                light: SurahHorizonPalette(
                    skyZenith: isWarmHarvest ? Color(red: 0.15, green: 0.13, blue: 0.26) : Color(red: 0.10, green: 0.16, blue: 0.30),
                    skyMid: isWarmHarvest ? Color(red: 0.26, green: 0.20, blue: 0.34) : Color(red: 0.17, green: 0.25, blue: 0.42),
                    horizonGlow: isWarmHarvest ? Color(red: 0.88, green: 0.64, blue: 0.48) : Color(red: 0.64, green: 0.74, blue: 0.88),
                    farRidge: Color(red: 0.16, green: 0.23, blue: 0.37),
                    nearRidge: Color(red: 0.08, green: 0.13, blue: 0.24),
                    waterOrMist: Color(red: 0.22, green: 0.32, blue: 0.48)
                ),
                dark: SurahHorizonPalette(
                    skyZenith: Color(red: 0.035, green: 0.055, blue: 0.135),
                    skyMid: isWarmHarvest ? Color(red: 0.14, green: 0.11, blue: 0.22) : Color(red: 0.075, green: 0.125, blue: 0.245),
                    horizonGlow: moonGlowDark,
                    farRidge: Color(red: 0.10, green: 0.16, blue: 0.28),
                    nearRidge: Color(red: 0.045, green: 0.08, blue: 0.16),
                    waterOrMist: Color(red: 0.14, green: 0.22, blue: 0.36)
                )
            )

        case .stars:
            let isWesternSetting = (n == 56)
            return (
                light: SurahHorizonPalette(
                    skyZenith: Color(red: 0.08, green: 0.11, blue: 0.24),
                    skyMid: isWesternSetting ? Color(red: 0.19, green: 0.17, blue: 0.34) : Color(red: 0.13, green: 0.19, blue: 0.36),
                    horizonGlow: isWesternSetting ? Color(red: 0.74, green: 0.56, blue: 0.54) : Color(red: 0.48, green: 0.62, blue: 0.84),
                    farRidge: Color(red: 0.13, green: 0.18, blue: 0.32),
                    nearRidge: Color(red: 0.06, green: 0.09, blue: 0.19),
                    waterOrMist: Color(red: 0.18, green: 0.26, blue: 0.44)
                ),
                dark: SurahHorizonPalette(
                    skyZenith: Color(red: 0.024, green: 0.036, blue: 0.098),
                    skyMid: isWesternSetting ? Color(red: 0.10, green: 0.09, blue: 0.20) : Color(red: 0.055, green: 0.088, blue: 0.195),
                    horizonGlow: isWesternSetting ? Color(red: 0.62, green: 0.44, blue: 0.46) : Color(red: 0.42, green: 0.56, blue: 0.78),
                    farRidge: Color(red: 0.08, green: 0.12, blue: 0.23),
                    nearRidge: Color(red: 0.035, green: 0.055, blue: 0.125),
                    waterOrMist: Color(red: 0.11, green: 0.17, blue: 0.30)
                )
            )

        case .sun(_, _, _, let warmth):
            if n == 5 {
                // Al-Ma'idah bespoke Arafah Golden-Hour Valley & Olive-Emerald Highlands
                return (
                    light: SurahHorizonPalette(
                        skyZenith: Color(red: 0.76, green: 0.84, blue: 0.93),
                        skyMid: Color(red: 0.96, green: 0.87, blue: 0.76),
                        horizonGlow: Color(red: 1.00, green: 0.77, blue: 0.44),
                        farRidge: Color(red: 0.40, green: 0.52, blue: 0.49),
                        nearRidge: Color(red: 0.18, green: 0.28, blue: 0.27),
                        waterOrMist: Color(red: 0.98, green: 0.88, blue: 0.68)
                    ),
                    dark: SurahHorizonPalette(
                        skyZenith: Color(red: 0.06, green: 0.10, blue: 0.20),
                        skyMid: Color(red: 0.20, green: 0.17, blue: 0.25),
                        horizonGlow: Color(red: 0.95, green: 0.64, blue: 0.33),
                        farRidge: Color(red: 0.15, green: 0.23, blue: 0.24),
                        nearRidge: Color(red: 0.065, green: 0.115, blue: 0.135),
                        waterOrMist: Color(red: 0.72, green: 0.54, blue: 0.36)
                    )
                )
            }
            if warmth >= 0.75 {
                // Fajr / Falaq / Asr deep golden-rose & amber atmospheric horizon
                return (
                    light: SurahHorizonPalette(
                        skyZenith: Color(red: 0.82, green: 0.85, blue: 0.93),
                        skyMid: Color(red: 0.95, green: 0.87, blue: 0.79),
                        horizonGlow: Color(red: 0.99, green: 0.76, blue: 0.48),
                        farRidge: Color(red: 0.48, green: 0.52, blue: 0.62),
                        nearRidge: Color(red: 0.25, green: 0.30, blue: 0.40),
                        waterOrMist: Color(red: 0.96, green: 0.86, blue: 0.72)
                    ),
                    dark: SurahHorizonPalette(
                        skyZenith: Color(red: 0.08, green: 0.10, blue: 0.19),
                        skyMid: Color(red: 0.20, green: 0.16, blue: 0.24),
                        horizonGlow: Color(red: 0.92, green: 0.60, blue: 0.34),
                        farRidge: Color(red: 0.18, green: 0.20, blue: 0.29),
                        nearRidge: Color(red: 0.09, green: 0.11, blue: 0.18),
                        waterOrMist: Color(red: 0.66, green: 0.50, blue: 0.38)
                    )
                )
            } else {
                // Ash-Shams / Ad-Duha / An-Nur / An-Naba' radiant daylight & champagne gold
                return (
                    light: SurahHorizonPalette(
                        skyZenith: Color(red: 0.84, green: 0.90, blue: 0.95),
                        skyMid: Color(red: 0.96, green: 0.92, blue: 0.80),
                        horizonGlow: Color(red: 1.00, green: 0.86, blue: 0.56),
                        farRidge: Color(red: 0.66, green: 0.60, blue: 0.48),
                        nearRidge: Color(red: 0.42, green: 0.38, blue: 0.29),
                        waterOrMist: Color(red: 0.98, green: 0.93, blue: 0.80)
                    ),
                    dark: SurahHorizonPalette(
                        skyZenith: Color(red: 0.08, green: 0.13, blue: 0.22),
                        skyMid: Color(red: 0.18, green: 0.20, blue: 0.24),
                        horizonGlow: Color(red: 0.94, green: 0.72, blue: 0.38),
                        farRidge: Color(red: 0.26, green: 0.24, blue: 0.20),
                        nearRidge: Color(red: 0.14, green: 0.13, blue: 0.11),
                        waterOrMist: Color(red: 0.72, green: 0.60, blue: 0.42)
                    )
                )
            }

        case .none:
            break
        }

        switch archetype {
        case .twinSeasConfluence:
            return (
                light: .init(skyZenith: Color(red: 0.83, green: 0.92, blue: 0.93), skyMid: Color(red: 0.93, green: 0.91, blue: 0.89), horizonGlow: Color(red: 0.96, green: 0.82, blue: 0.74), farRidge: Color(red: 0.28, green: 0.58, blue: 0.62), nearRidge: Color(red: 0.72, green: 0.46, blue: 0.44), waterOrMist: Color(red: 0.86, green: 0.93, blue: 0.92)),
                dark: .init(skyZenith: Color(red: 0.06, green: 0.14, blue: 0.20), skyMid: Color(red: 0.12, green: 0.22, blue: 0.27), horizonGlow: Color(red: 0.76, green: 0.50, blue: 0.44), farRidge: Color(red: 0.12, green: 0.38, blue: 0.42), nearRidge: Color(red: 0.46, green: 0.26, blue: 0.28), waterOrMist: Color(red: 0.34, green: 0.58, blue: 0.60))
            )
        case .aerialTurquoiseShoals, .windingRiverEstuary:
            return (
                light: .init(skyZenith: Color(red: 0.82, green: 0.92, blue: 0.91), skyMid: Color(red: 0.91, green: 0.95, blue: 0.92), horizonGlow: Color(red: 0.96, green: 0.91, blue: 0.78), farRidge: Color(red: 0.42, green: 0.64, blue: 0.60), nearRidge: Color(red: 0.19, green: 0.43, blue: 0.40), waterOrMist: Color(red: 0.32, green: 0.62, blue: 0.64)),
                dark: .init(skyZenith: Color(red: 0.05, green: 0.13, blue: 0.17), skyMid: Color(red: 0.10, green: 0.21, blue: 0.25), horizonGlow: Color(red: 0.46, green: 0.70, blue: 0.68), farRidge: Color(red: 0.12, green: 0.28, blue: 0.27), nearRidge: Color(red: 0.06, green: 0.18, blue: 0.19), waterOrMist: Color(red: 0.18, green: 0.44, blue: 0.46))
            )
        case .stormyOceanSwells, .openPelagicHorizon, .coastalCapeAndFjord, .archipelagoMistySea:
            return (
                light: .init(skyZenith: Color(red: 0.80, green: 0.88, blue: 0.95), skyMid: Color(red: 0.89, green: 0.93, blue: 0.97), horizonGlow: Color(red: 0.96, green: 0.91, blue: 0.83), farRidge: Color(red: 0.48, green: 0.62, blue: 0.74), nearRidge: Color(red: 0.21, green: 0.38, blue: 0.52), waterOrMist: Color(red: 0.36, green: 0.56, blue: 0.70)),
                dark: .init(skyZenith: Color(red: 0.05, green: 0.10, blue: 0.19), skyMid: Color(red: 0.10, green: 0.18, blue: 0.28), horizonGlow: Color(red: 0.52, green: 0.66, blue: 0.78), farRidge: Color(red: 0.13, green: 0.23, blue: 0.34), nearRidge: Color(red: 0.06, green: 0.15, blue: 0.25), waterOrMist: Color(red: 0.17, green: 0.33, blue: 0.48))
            )
        case .sculptedDesertErgs:
            return (
                light: .init(skyZenith: Color(red: 0.92, green: 0.89, blue: 0.82), skyMid: Color(red: 0.97, green: 0.89, blue: 0.74), horizonGlow: Color(red: 0.98, green: 0.80, blue: 0.52), farRidge: Color(red: 0.78, green: 0.63, blue: 0.45), nearRidge: Color(red: 0.56, green: 0.39, blue: 0.25), waterOrMist: Color(red: 0.98, green: 0.90, blue: 0.74)),
                dark: .init(skyZenith: Color(red: 0.13, green: 0.10, blue: 0.10), skyMid: Color(red: 0.23, green: 0.16, blue: 0.13), horizonGlow: Color(red: 0.84, green: 0.54, blue: 0.26), farRidge: Color(red: 0.38, green: 0.26, blue: 0.17), nearRidge: Color(red: 0.21, green: 0.14, blue: 0.10), waterOrMist: Color(red: 0.68, green: 0.50, blue: 0.32))
            )
        case .foldedAlpineMassif, .sheerCanyonMonoliths:
            return (
                light: .init(skyZenith: Color(red: 0.82, green: 0.87, blue: 0.93), skyMid: Color(red: 0.92, green: 0.89, blue: 0.87), horizonGlow: Color(red: 0.96, green: 0.82, blue: 0.68), farRidge: Color(red: 0.52, green: 0.59, blue: 0.70), nearRidge: Color(red: 0.27, green: 0.34, blue: 0.46), waterOrMist: Color(red: 0.90, green: 0.92, blue: 0.95)),
                dark: .init(skyZenith: Color(red: 0.07, green: 0.10, blue: 0.18), skyMid: Color(red: 0.15, green: 0.18, blue: 0.27), horizonGlow: Color(red: 0.74, green: 0.52, blue: 0.40), farRidge: Color(red: 0.18, green: 0.24, blue: 0.34), nearRidge: Color(red: 0.09, green: 0.13, blue: 0.22), waterOrMist: Color(red: 0.44, green: 0.52, blue: 0.64))
            )
        case .silverRainNimbusLake, .troposphereCloudSea:
            return (
                light: .init(skyZenith: Color(red: 0.81, green: 0.86, blue: 0.91), skyMid: Color(red: 0.89, green: 0.92, blue: 0.95), horizonGlow: Color(red: 0.96, green: 0.95, blue: 0.92), farRidge: Color(red: 0.50, green: 0.60, blue: 0.66), nearRidge: Color(red: 0.28, green: 0.40, blue: 0.46), waterOrMist: Color(red: 0.86, green: 0.91, blue: 0.93)),
                dark: .init(skyZenith: Color(red: 0.07, green: 0.11, blue: 0.17), skyMid: Color(red: 0.13, green: 0.19, blue: 0.26), horizonGlow: Color(red: 0.48, green: 0.60, blue: 0.72), farRidge: Color(red: 0.16, green: 0.24, blue: 0.31), nearRidge: Color(red: 0.09, green: 0.15, blue: 0.21), waterOrMist: Color(red: 0.38, green: 0.48, blue: 0.58))
            )
        case .terracedHighlands:
            return (
                light: .init(skyZenith: Color(red: 0.90, green: 0.91, blue: 0.83), skyMid: Color(red: 0.95, green: 0.90, blue: 0.76), horizonGlow: Color(red: 0.96, green: 0.80, blue: 0.50), farRidge: Color(red: 0.56, green: 0.64, blue: 0.48), nearRidge: Color(red: 0.33, green: 0.44, blue: 0.28), waterOrMist: Color(red: 0.96, green: 0.92, blue: 0.80)),
                dark: .init(skyZenith: Color(red: 0.10, green: 0.13, blue: 0.11), skyMid: Color(red: 0.19, green: 0.20, blue: 0.15), horizonGlow: Color(red: 0.80, green: 0.58, blue: 0.28), farRidge: Color(red: 0.21, green: 0.27, blue: 0.18), nearRidge: Color(red: 0.12, green: 0.17, blue: 0.11), waterOrMist: Color(red: 0.58, green: 0.52, blue: 0.36))
            )
        case .emeraldMistValleys:
            return (
                light: .init(skyZenith: Color(red: 0.85, green: 0.91, blue: 0.89), skyMid: Color(red: 0.93, green: 0.93, blue: 0.85), horizonGlow: Color(red: 0.98, green: 0.87, blue: 0.64), farRidge: Color(red: 0.52, green: 0.67, blue: 0.59), nearRidge: Color(red: 0.27, green: 0.45, blue: 0.37), waterOrMist: Color(red: 0.94, green: 0.95, blue: 0.89)),
                dark: .init(skyZenith: Color(red: 0.07, green: 0.13, blue: 0.16), skyMid: Color(red: 0.13, green: 0.22, blue: 0.23), horizonGlow: Color(red: 0.72, green: 0.60, blue: 0.36), farRidge: Color(red: 0.15, green: 0.27, blue: 0.24), nearRidge: Color(red: 0.08, green: 0.18, blue: 0.15), waterOrMist: Color(red: 0.48, green: 0.58, blue: 0.50))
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
    var allowInSheetPreview: Bool = false

    @ObservedObject private var chrome = QuranChromeOrchestrator.shared
    @ObservedObject private var scrollSignal = QuranScrollActivitySignal.shared
    @ObservedObject private var perfPolicy = PerformancePolicyManager.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let clampedNum = max(1, min(114, surahNumber))
        let resolved = SurahSceneBlueprint.resolved(for: clampedNum, isDark: isDark, tokens: tokens)
        let bp = resolved.blueprint
        let palette = resolved.palette
        let seed = Double(clampedNum) * 1.6180339887 + Double(clampedNum % 7) * 0.37
        let effectivePaused = isPaused
            || (!allowInSheetPreview && chrome.activeDrawerCount > 0)
            || scrollSignal.isScrolling
            || chrome.isAnyScrollActive
            || scenePhase != .active
            || !perfPolicy.allowsContinuousAmbientShaders

        ZStack {
            if isStaticSnapshot {
                Canvas { ctx, sz in
                    let staticPhase: Double = 2.4 + Double(clampedNum) * 0.41
                    drawSurahMasterScene(
                        bp: bp,
                        palette: palette,
                        ctx: &ctx,
                        size: sz,
                        seed: seed,
                        phase: staticPhase,
                        isDark: isDark
                    )
                }
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: effectivePaused)) { timeline in
                    let phase = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, sz in
                        drawSurahMasterScene(
                            bp: bp,
                            palette: palette,
                            ctx: &ctx,
                            size: sz,
                            seed: seed,
                            phase: phase,
                            isDark: isDark
                        )
                    }
                }
            }

            if showReadabilityVeil {
                let veilColor: Color = (bp.celestial.isNocturnal && !isDark)
                    ? Color(red: 0.04, green: 0.06, blue: 0.14)
                    : tokens.elevatedSurface
                LinearGradient(
                    stops: [
                        .init(color: veilColor.opacity(isDark || bp.celestial.isNocturnal ? 0.24 : 0.28), location: 0.0),
                        .init(color: veilColor.opacity(isDark || bp.celestial.isNocturnal ? 0.10 : 0.13), location: 0.46),
                        .init(color: Color.clear, location: 0.88)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - Adaptive Zone Contrast (O(1) Cached & WCAG-Safe Across All 114 Surahs, Nocturnal Moon/Star Cards & All Light/Dark Themes!)

    private static let contrastCacheLock = NSLock()
    private static var contrastCache: [String: SurahHeroZoneContrast] = [:]

    static func adaptiveZoneContrast(
        surahNumber: Int,
        isDark: Bool,
        tokens: QuranThemeTokens
    ) -> SurahHeroZoneContrast {
        let clamped = max(1, min(114, surahNumber))
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 0
        UIColor(tokens.accent).resolvedColor(with: traits).getRed(&ar, green: &ag, blue: &ab, alpha: &aa)
        let cacheKey = "\(clamped)-\(isDark ? 1 : 0)-\(Int((ar * 255).rounded()))-\(Int((ag * 255).rounded()))-\(Int((ab * 255).rounded()))"

        contrastCacheLock.lock()
        if let cached = contrastCache[cacheKey] {
            contrastCacheLock.unlock()
            return cached
        }
        contrastCacheLock.unlock()

        let resolved = SurahSceneBlueprint.resolved(for: clamped, isDark: isDark, tokens: tokens)
        let bp = resolved.blueprint
        let p = resolved.palette
        let effectiveDarkScene = isDark || bp.celestial.isNocturnal

        struct RGB {
            var r: Double, g: Double, b: Double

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

        let base = bp.celestial.isNocturnal && !isDark
            ? RGB(r: 0.05, g: 0.08, b: 0.16)
            : RGB.from(tokens.elevatedSurface, traits: traits)
        let veil = bp.celestial.isNocturnal && !isDark
            ? RGB(r: 0.04, g: 0.06, b: 0.14)
            : base
        let zenith = RGB.from(p.skyZenith, traits: traits)
        let mid = RGB.from(p.skyMid, traits: traits)
        let glow = RGB.from(p.horizonGlow, traits: traits)
        let far = RGB.from(p.farRidge, traits: traits)
        let near = RGB.from(p.nearRidge, traits: traits)
        let water = RGB.from(p.waterOrMist, traits: traits)
        let accentRGB = RGB.from(tokens.accent, traits: traits)

        let topLeftBG = base
            .paintedWith(zenith, alpha: 0.94)
            .paintedWith(veil, alpha: effectiveDarkScene ? 0.24 : 0.28)

        let topRightBG = base
            .paintedWith(zenith, alpha: 0.92)
            .paintedWith(glow, alpha: 0.12)

        let midLeftBG = base
            .paintedWith(mid, alpha: 0.88)
            .paintedWith(glow, alpha: 0.22)
            .paintedWith(far, alpha: 0.26)
            .paintedWith(veil, alpha: effectiveDarkScene ? 0.18 : 0.22)

        let midRightBG = base
            .paintedWith(mid, alpha: 0.86)
            .paintedWith(glow, alpha: 0.34)
            .paintedWith(far, alpha: 0.34)

        let bottomLeftBG = base
            .paintedWith(mid, alpha: 0.50)
            .paintedWith(bp.isWaterForeground ? water : far, alpha: 0.48)
            .paintedWith(near, alpha: bp.isWaterForeground ? 0.62 : 0.76)
            .paintedWith(veil, alpha: 0.18)

        let bottomRightBG = base
            .paintedWith(mid, alpha: 0.50)
            .paintedWith(near, alpha: bp.isWaterForeground ? 0.66 : 0.78)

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
                    shadow: Color.black.opacity(isMidTone ? 0.40 : 0.26)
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
        let zMidRight = resolveZone(bg: midRightBG, secondaryStrength: 0.92)
        let zBottomLeft = resolveZone(bg: bottomLeftBG, secondaryStrength: 0.88)

        let eyebrowColor: Color = {
            if topLeftBG.contrastRatio(with: accentRGB) >= 4.6 {
                return tokens.accent
            }
            return zTopLeft.primary.opacity(0.92)
        }()

        let useDarkActionPlatter = effectiveDarkScene || bottomRightBG.relativeLuminance < 0.24
        let actionPlatterFill: Color = useDarkActionPlatter
            ? Color.black.opacity(0.30)
            : (bottomRightBG.relativeLuminance < 0.58 ? Color.white.opacity(0.76) : Color.white.opacity(0.58))
        let actionIconInk: Color = useDarkActionPlatter ? luminousLightInk.opacity(0.95) : deepDarkInk.opacity(0.92)
        let actionLabelInk: Color = {
            if !useDarkActionPlatter {
                let platterComp = bottomRightBG.paintedWith(RGB(r: 1, g: 1, b: 1), alpha: bottomRightBG.relativeLuminance < 0.58 ? 0.76 : 0.58)
                return platterComp.contrastRatio(with: accentRGB) >= 4.3 ? tokens.accent : deepDarkInk
            } else {
                let platterComp = bottomRightBG.paintedWith(RGB(r: 0, g: 0, b: 0), alpha: 0.30)
                return platterComp.contrastRatio(with: accentRGB) >= 4.3 ? tokens.accent : luminousLightInk
            }
        }()

        let built = SurahHeroZoneContrast(
            eyebrowInk: eyebrowColor,
            eyebrowShadow: zTopLeft.shadow,
            topMetaInk: zTopRight.secondary,
            topMetaShadow: zTopRight.shadow,
            titleInk: zMidLeft.primary,
            subtitleInk: zMidLeft.secondary,
            midLeftShadow: zMidLeft.shadow,
            arabicCalligraphyInk: zMidRight.primary.opacity(0.95),
            arabicShadow: zMidRight.shadow,
            bottomDetailInk: zBottomLeft.secondary,
            bottomDetailShadow: zBottomLeft.shadow,
            actionIconInk: actionIconInk,
            actionLabelInk: actionLabelInk,
            actionPlatterFill: actionPlatterFill
        )
        contrastCacheLock.lock()
        if contrastCache.count > 512 {
            contrastCache.removeAll(keepingCapacity: true)
        }
        contrastCache[cacheKey] = built
        contrastCacheLock.unlock()
        return built
    }

    // MARK: - Master Scene Renderer (114 Unique Photorealistic Compositions)

    private func macroSlopeEnvelope(u: Double, profile: SurahMacroSlopeProfile, focalU: Double) -> Double {
        switch profile {
        case .openBalanced:
            return 1.0
        case .rightCommandingMassif:
            let peak = exp(-pow((u - max(0.68, focalU)) / 0.24, 2.0))
            return 0.42 + 1.18 * peak
        case .leftCoastalEscarpment:
            let cape = max(0.0, 1.0 - pow(u / 0.62, 1.5))
            return 0.18 + 1.32 * cape
        case .centralGorgeSaddle:
            let gorge = 1.0 - 0.78 * exp(-pow((u - focalU) / 0.20, 2.0))
            return 0.45 + 0.95 * gorge
        case .twinFlankingHeights:
            let leftP = exp(-pow((u - 0.16) / 0.22, 2.0))
            let rightP = exp(-pow((u - 0.84) / 0.24, 2.0))
            return 0.35 + 1.15 * max(leftP, rightP)
        case .staggeredIslands:
            let isleA = exp(-pow((u - 0.24) / 0.12, 2.0))
            let isleB = exp(-pow((u - 0.74) / 0.15, 2.0)) * 1.2
            return 0.08 + 1.25 * max(isleA, isleB)
        case .diagonalAscending:
            return 0.36 + 1.05 * pow(u, 1.25)
        case .diagonalDescending:
            return 0.36 + 1.05 * pow(1.0 - u, 1.25)
        }
    }

    private func sampleSculptedRidgePoints(
        w: CGFloat,
        h: CGFloat,
        baseYFrac: CGFloat,
        amplitudeFrac: CGFloat,
        seed: Double,
        roughness: Double,
        crease: Double,
        profile: SurahMacroSlopeProfile,
        focalU: Double,
        steps: Int = 88,
        uScrollOffset: Double = 0.0
    ) -> [CGPoint] {
        let startX: CGFloat = -6
        let endX: CGFloat = w + 6
        let span = endX - startX
        var pts: [CGPoint] = []
        pts.reserveCapacity(steps + 1)
        for i in 0...steps {
            let u = Double(i) / Double(steps)
            let x = startX + span * CGFloat(u)
            let rawElev = (QuranHorizonOptics.fbmElevation(u: u + uScrollOffset, seed: seed, roughness: roughness, crease: crease) + 1.0) * 0.5
            let env = macroSlopeEnvelope(u: u, profile: profile, focalU: focalU)
            let y = h * baseYFrac - CGFloat(rawElev * env) * (h * amplitudeFrac)
            pts.append(CGPoint(x: x, y: y))
        }
        return pts
    }

    private func drawSculptedRidge(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        baseYFrac: CGFloat,
        amplitudeFrac: CGFloat,
        seed: Double,
        roughness: Double,
        crease: Double,
        profile: SurahMacroSlopeProfile,
        focalU: Double,
        crestColor: Color,
        baseColor: Color,
        rimColor: Color,
        rimAlpha: Double,
        lightU: Double,
        mistColor: Color? = nil,
        mistAlpha: Double = 0.0,
        uScrollOffset: Double = 0.0
    ) {
        let pts = sampleSculptedRidgePoints(
            w: w, h: h, baseYFrac: baseYFrac, amplitudeFrac: amplitudeFrac,
            seed: seed, roughness: roughness, crease: crease,
            profile: profile, focalU: focalU, uScrollOffset: uScrollOffset
        )
        let polygon = QuranHorizonOptics.closedTerrainPolygon(from: pts, w: w, h: h)
        let topY = pts.map(\.y).min() ?? (h * baseYFrac)

        // 1. Base Atmospheric Elevation Body Fill
        ctx.fill(
            polygon,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: crestColor, location: 0.0),
                    .init(color: baseColor, location: 1.0)
                ]),
                startPoint: CGPoint(x: w * CGFloat(lightU), y: topY),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // 2. True 3D Chiaroscuro Mountain/Cliff Arête Spines & Sunlit vs Shaded Valley Facets (Rich Painterly Realism — Zero Flat Vector Hills!)
        ctx.drawLayer { facetCtx in
            facetCtx.clip(to: polygon)
            let count = pts.count
            let sunX = w * CGFloat(lightU)
            var lastPeakIdx = -10

            for k in 3..<(count - 3) {
                let pCur = pts[k]
                let isProminentPeak = pCur.y <= pts[k - 1].y
                    && pCur.y <= pts[k + 1].y
                    && pCur.y <= pts[k - 3].y + 1.2
                    && pCur.y <= pts[k + 3].y + 1.2
                guard isProminentPeak, (k - lastPeakIdx) >= 7 else { continue }
                lastPeakIdx = k

                let sunOnRight = sunX >= pCur.x
                let ridgeDrop = max(24, h - pCur.y)
                let spineBend = CGFloat(sin(seed * 2.1 + Double(k) * 0.73)) * w * 0.035
                let midSpinePt = CGPoint(
                    x: pCur.x + (sunOnRight ? -w * 0.022 : w * 0.022) + spineBend * 0.55,
                    y: pCur.y + ridgeDrop * 0.46
                )
                let botSpinePt = CGPoint(
                    x: pCur.x + (sunOnRight ? -w * 0.052 : w * 0.052) + spineBend,
                    y: h + 4
                )

                // Sun-facing illuminated slope facet
                let litSpan = min(count - 1, max(0, sunOnRight ? (k + 8) : (k - 8)))
                var litPoly = Path()
                litPoly.move(to: pCur)
                if sunOnRight {
                    for j in k...litSpan { litPoly.addLine(to: pts[j]) }
                } else {
                    for j in stride(from: k, through: litSpan, by: -1) { litPoly.addLine(to: pts[j]) }
                }
                litPoly.addLine(to: CGPoint(x: pts[litSpan].x + (sunOnRight ? w * 0.03 : -w * 0.03), y: h + 4))
                litPoly.addLine(to: botSpinePt)
                litPoly.addQuadCurve(to: pCur, control: midSpinePt)
                litPoly.closeSubpath()

                facetCtx.fill(
                    litPoly,
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: rimColor.opacity(min(0.62, 0.22 + rimAlpha * 0.68)), location: 0.0),
                            .init(color: crestColor.opacity(0.24), location: 0.52),
                            .init(color: .clear, location: 1.0)
                        ]),
                        startPoint: pCur,
                        endPoint: CGPoint(x: pCur.x, y: min(h, pCur.y + ridgeDrop * 0.85))
                    )
                )

                // Leeward cool shaded valley facet + erosion gully rib
                let shdSpan = min(count - 1, max(0, sunOnRight ? (k - 8) : (k + 8)))
                var shdPoly = Path()
                shdPoly.move(to: pCur)
                shdPoly.addQuadCurve(to: botSpinePt, control: midSpinePt)
                shdPoly.addLine(to: CGPoint(x: pts[shdSpan].x, y: h + 4))
                if sunOnRight {
                    for j in stride(from: shdSpan, through: k, by: 1) { shdPoly.addLine(to: pts[j]) }
                } else {
                    for j in stride(from: shdSpan, through: k, by: -1) { shdPoly.addLine(to: pts[j]) }
                }
                shdPoly.closeSubpath()

                facetCtx.fill(
                    shdPoly,
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: Color.black.opacity(0.22), location: 0.0),
                            .init(color: baseColor.opacity(0.32), location: 0.58),
                            .init(color: .clear, location: 1.0)
                        ]),
                        startPoint: pCur,
                        endPoint: botSpinePt
                    )
                )

                // Crisp sunlit arête spine edge highlight descending from the peak
                var spineStroke = Path()
                spineStroke.move(to: pCur)
                spineStroke.addQuadCurve(to: botSpinePt, control: midSpinePt)
                facetCtx.stroke(
                    spineStroke,
                    with: .linearGradient(
                        Gradient(colors: [
                            rimColor.opacity(min(0.70, rimAlpha * 0.95)),
                            rimColor.opacity(0.0)
                        ]),
                        startPoint: pCur,
                        endPoint: midSpinePt
                    ),
                    style: StrokeStyle(lineWidth: 0.75, lineCap: .round)
                )
            }

            // Sedimentary cliff & terraced highland contour striations for canyon & terraced Surahs
            if crease > 0.16 {
                let strataBands = crease > 0.34 ? 4 : 2
                for sIdx in 0..<strataBands {
                    let depthShift = h * CGFloat(0.032 + Double(sIdx) * 0.038)
                    var strataPath = Path()
                    if let first = pts.first {
                        strataPath.move(to: CGPoint(x: first.x, y: first.y + depthShift))
                        for pPt in pts.dropFirst() {
                            strataPath.addLine(to: CGPoint(x: pPt.x, y: pPt.y + depthShift * 0.86))
                        }
                    }
                    facetCtx.stroke(
                        strataPath,
                        with: .color(rimColor.opacity(0.11 * (1.0 - Double(sIdx) * 0.22))),
                        style: StrokeStyle(lineWidth: 0.65, lineCap: .round)
                    )
                }
            }
        }

        if rimAlpha > 0.01 {
            ctx.stroke(
                QuranHorizonOptics.smoothOpenContour(from: pts),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: rimColor.opacity(rimAlpha * 0.10), location: 0.0),
                        .init(color: rimColor.opacity(rimAlpha * 0.88), location: min(0.95, max(0.05, lightU))),
                        .init(color: rimColor.opacity(rimAlpha * 0.16), location: 1.0)
                    ]),
                    startPoint: CGPoint(x: 0, y: topY),
                    endPoint: CGPoint(x: w, y: topY)
                ),
                style: StrokeStyle(lineWidth: 0.70, lineCap: .round)
            )
        }

        if let mistColor, mistAlpha > 0.01 {
            let mistTop = h * (baseYFrac - 0.03)
            let mistBottom = min(h, mistTop + h * 0.25)
            ctx.fill(
                Path(CGRect(x: 0, y: mistTop, width: w, height: mistBottom - mistTop)),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: mistColor.opacity(mistAlpha), location: 0.48),
                        .init(color: .clear, location: 1.0)
                    ]),
                    startPoint: CGPoint(x: w * 0.5, y: mistTop),
                    endPoint: CGPoint(x: w * 0.5, y: mistBottom)
                )
            )
        }
    }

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
            upperPts.append(CGPoint(x: x, y: center.y - height * (0.34 + 0.18 * waveTop) * env))
            lowerPts.append(CGPoint(x: x, y: center.y + height * (0.24 + 0.10 * waveBot) * env))
        }

        var stratum = QuranHorizonOptics.smoothOpenContour(from: upperPts)
        for pt in lowerPts.reversed() {
            stratum.addLine(to: pt)
        }
        stratum.closeSubpath()

        ctx.fill(
            stratum,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: litColor.opacity(alpha * 0.84), location: 0.0),
                    .init(color: litColor.opacity(alpha * 0.46), location: 0.48),
                    .init(color: shadeColor.opacity(alpha * 0.24), location: 0.84),
                    .init(color: .clear, location: 1.0)
                ]),
                startPoint: CGPoint(x: center.x, y: center.y - height * 0.52),
                endPoint: CGPoint(x: center.x, y: center.y + height * 0.38)
            )
        )
    }

    private func drawHighCirrusFilaments(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        p: SurahHorizonPalette,
        seed: Double,
        phase: Double,
        isEffectiveDark: Bool,
        strength: Double
    ) {
        guard strength > 0.01 else { return }
        let cirrusColor = isEffectiveDark ? p.horizonGlow : Color.white
        for i in 0..<4 {
            let fi = Double(i)
            // C-infinity seamless periodic cloud lifecycle: alpha = sin^2(pi * u) is 0.0 at u=0 and 0.0 at u=1 (ZERO wrap snap!)
            let cyclePeriod = 38.0 + fi * 9.0
            let u = fmod(max(0.0, phase / cyclePeriod + fi * 0.27 + seed * 0.13), 1.0)
            let lifeEnv = sin(u * .pi)
            let seamlessAlpha = lifeEnv * lifeEnv
            guard seamlessAlpha > 0.005 else { continue }

            let startX = w * CGFloat(-0.26 + u * 1.18)
            let startY = h * CGFloat(0.10 + fi * 0.068 + 0.014 * sin(seed + fi))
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
                let strandAlpha = strength * seamlessAlpha * (isEffectiveDark ? 0.22 : 0.36) * (1.0 - Double(strand) * 0.28)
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
                    style: StrokeStyle(lineWidth: 1.35 - sf * 0.30, lineCap: .round)
                )
            }
        }
    }

    /// Draws the authentic Optical PSF Sky Sun (Blinding white-hot photosphere + continuous Mie atmospheric aureole).
    private func drawPhotographicSkySun(
        ctx: inout GraphicsContext,
        center: CGPoint,
        w: CGFloat,
        h: CGFloat,
        horizonY: CGFloat,
        scale: CGFloat,
        warmth: Double,
        p: SurahHorizonPalette,
        isDark: Bool,
        phase: Double
    ) {
        let breath = CGFloat(1.0 + 0.03 * sin(phase * 0.55))
        let discDiameter = min(w, h) * 0.175 * scale * breath
        let psfSize = discDiameter / 0.42
        let outerBloomR = max(w, h) * 0.38 * scale * breath

        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - outerBloomR, y: center.y - outerBloomR * 0.84, width: outerBloomR * 2, height: outerBloomR * 1.68)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: p.horizonGlow.opacity(isDark ? 0.50 : 0.60), location: 0.0),
                    .init(color: p.horizonGlow.opacity(isDark ? 0.20 : 0.26), location: 0.44),
                    .init(color: .clear, location: 1.0)
                ]),
                center: center,
                startRadius: discDiameter * 0.3,
                endRadius: outerBloomR
            )
        )

        let sheenW = w * 0.44
        let sheenH = h * 0.09
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - sheenW, y: horizonY - sheenH * 0.55, width: sheenW * 2, height: sheenH * 1.1)),
            with: .radialGradient(
                Gradient(colors: [
                    (isDark ? p.horizonGlow : Color.white).opacity(isDark ? 0.32 : 0.46),
                    p.horizonGlow.opacity(0.14),
                    .clear
                ]),
                center: CGPoint(x: center.x, y: horizonY),
                startRadius: 2,
                endRadius: sheenW
            )
        )

        if let cgSun = SurahCelestialRasterCache.solarPSFImage(warmth: warmth) {
            let resolved = ctx.resolve(Image(decorative: cgSun, scale: 2.0))
            let rect = CGRect(x: center.x - psfSize * 0.5, y: center.y - psfSize * 0.5, width: psfSize, height: psfSize)
            ctx.draw(resolved, in: rect)
        }
    }

    /// Draws the authentic 3D Lommel-Seeliger Rotating Selenographic Moon (`CGImage` LRO Maria & 3D Terminator Craters).
    private func drawPhotographicSelenographicMoon(
        ctx: inout GraphicsContext,
        center: CGPoint,
        diameter: CGFloat,
        illumination: Double,
        isWaxing: Bool,
        p: SurahHorizonPalette,
        phase: Double
    ) {
        let breath = CGFloat(1.0 + 0.025 * sin(phase * 0.48))
        let haloR = diameter * 1.85 * breath
        // Ensure surface maria & crater rotation is richly visible even on thin crescent Surahs!
        let visibleIllum = max(0.30, illumination)
        let illumBoost = 0.48 + 0.52 * visibleIllum

        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - haloR, y: center.y - haloR, width: haloR * 2, height: haloR * 2)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: Color(red: 1.0, green: 0.98, blue: 0.92).opacity(0.34 * illumBoost), location: 0.0),
                    .init(color: p.horizonGlow.opacity(0.17 * illumBoost), location: 0.36),
                    .init(color: Color(red: 0.72, green: 0.82, blue: 0.98).opacity(0.06 * illumBoost), location: 0.68),
                    .init(color: .clear, location: 1.0)
                ]),
                center: center,
                startRadius: diameter * 0.38,
                endRadius: haloR
            )
        )

        // Calm, continuous 34-second 3D spherical rotation with sub-frame alpha cross-blend (zero stepping!)
        let steps = Double(SurahCelestialRasterCache.rotationStepCount)
        let rawStep = fmod(max(0.0, phase / 34.0), 1.0) * steps
        let step0 = Int(floor(rawStep)) % SurahCelestialRasterCache.rotationStepCount
        let step1 = (step0 + 1) % SurahCelestialRasterCache.rotationStepCount
        let subFrac = rawStep - floor(rawStep)
        let rect = CGRect(x: center.x - diameter * 0.5, y: center.y - diameter * 0.5, width: diameter, height: diameter)

        if let cg0 = SurahCelestialRasterCache.rotatingMoonPhaseImage(
            illumination: visibleIllum,
            isWaxing: isWaxing,
            rotationStep: step0
        ) {
            let resolved0 = ctx.resolve(Image(decorative: cg0, scale: 2.0))
            ctx.draw(resolved0, in: rect)

            if subFrac > 0.02,
               let cg1 = SurahCelestialRasterCache.rotatingMoonPhaseImage(
                   illumination: visibleIllum,
                   isWaxing: isWaxing,
                   rotationStep: step1
               ) {
                var blendCtx = ctx
                blendCtx.opacity = subFrac
                let resolved1 = blendCtx.resolve(Image(decorative: cg1, scale: 2.0))
                blendCtx.draw(resolved1, in: rect)
            }
        }
    }

    /// Draws Astrophotography Deep-Cosmos Starfield, Diagonal Milky Way Galactic Dust Cloud & Optional Optical Airy-Diffraction Guiding Star (*An-Najm* / *At-Tariq*).
    private func drawAstrophotographyCosmos(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        maxYFrac: CGFloat,
        starCount: Int,
        hasGuidingStar: Bool,
        guidingAzimuth: CGFloat,
        guidingElevation: CGFloat,
        milkyWayTilt: Double,
        p: SurahHorizonPalette,
        seed: Double,
        phase: Double
    ) {
        // 1. Per-Pixel Astrophotography Galactic Milky Way Star-Cloud & Dark Dust-Rift Texture (Zero oval blobs!)
        if let mwCG = SurahDetailedNatureRasterCache.milkyWayNebulaImage(tilt: milkyWayTilt, seed: seed) {
            let resolvedMW = ctx.resolve(Image(decorative: mwCG, scale: 2.0))
            ctx.draw(resolvedMW, in: CGRect(x: 0, y: 0, width: w, height: h * min(0.82, maxYFrac + 0.14)))
        }

        // Delicate C-infinity periodic shooting-star filament on nocturnal cosmos Surahs (fades 0 -> peak -> 0 via sin^3, zero loop jump!)
        let meteorCycle = fmod(max(0.0, phase / 15.0 + seed * 0.29), 1.0)
        if meteorCycle < 0.16 {
            let mu = meteorCycle / 0.16
            let mEnv = pow(sin(mu * .pi), 2.4)
            let startMX = w * CGFloat(0.28 + 0.34 * fmod(seed * 0.37, 1.0))
            let startMY = h * 0.09
            let curMX = startMX + w * 0.22 * CGFloat(mu)
            let curMY = startMY + h * 0.17 * CGFloat(mu)
            let tailMX = curMX - w * 0.075 * CGFloat(mEnv)
            let tailMY = curMY - h * 0.058 * CGFloat(mEnv)
            var meteorPath = Path()
            meteorPath.move(to: CGPoint(x: tailMX, y: tailMY))
            meteorPath.addLine(to: CGPoint(x: curMX, y: curMY))
            ctx.stroke(
                meteorPath,
                with: .linearGradient(
                    Gradient(colors: [.clear, Color.white.opacity(0.78 * mEnv)]),
                    startPoint: CGPoint(x: tailMX, y: tailMY),
                    endPoint: CGPoint(x: curMX, y: curMY)
                ),
                style: StrokeStyle(lineWidth: 1.05, lineCap: .round)
            )
        }

        // 2. Magnitude- & Spectral-Graded Pinpoint Astronomical Stars (O/B blue-white, A pure white, K warm champagne)
        let skyLimit = max(0.28, Double(maxYFrac) - 0.03)
        for i in 0..<starCount {
            let fi = Double(i)
            let h1 = SurahCelestialRasterCache.hash2D(i &* 17 &+ Int(seed * 10), 43)
            let h2 = SurahCelestialRasterCache.hash2D(i &* 29 &+ Int(seed * 13), 89)
            let mag = SurahCelestialRasterCache.hash2D(i &* 37 &+ 7, 127)

            let x = w * CGFloat(0.03 + h1 * 0.94)
            let y = h * CGFloat(0.04 + h2 * skyLimit)
            let baseR: CGFloat = mag > 0.88 ? 1.32 : (mag > 0.62 ? 0.92 : 0.56)
            let freq = 1.05 + mag * 1.65
            let waveA = 0.5 + 0.5 * sin(phase * freq + fi * 2.39996 + seed)
            let waveB = 0.5 + 0.5 * cos(phase * (freq * 1.68) - fi * 1.37)
            let scintillation = 0.12 + 0.88 * pow(waveA * 0.72 + waveB * 0.28, 1.95)
            let r = baseR * CGFloat(0.82 + 0.28 * scintillation)
            let alpha = min(1.0, (0.28 + mag * 0.76) * scintillation)

            let starTint: Color = {
                if i % 5 == 0 { return Color(red: 0.82, green: 0.91, blue: 1.0) }
                if i % 7 == 0 { return Color(red: 1.0, green: 0.93, blue: 0.80) }
                return .white
            }()

            if mag > 0.78 {
                let halo = r * CGFloat(3.4 + scintillation * 1.6)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: x - halo, y: y - halo, width: halo * 2, height: halo * 2)),
                    with: .radialGradient(
                        Gradient(colors: [starTint.opacity(alpha * 0.44), .clear]),
                        center: CGPoint(x: x, y: y),
                        startRadius: 0.1,
                        endRadius: halo
                    )
                )
                if mag > 0.88 && scintillation > 0.72 {
                    let glintR = r * CGFloat(3.2 + scintillation * 1.8)
                    var glint = Path()
                    glint.move(to: CGPoint(x: x - glintR, y: y))
                    glint.addLine(to: CGPoint(x: x + glintR, y: y))
                    glint.move(to: CGPoint(x: x, y: y - glintR))
                    glint.addLine(to: CGPoint(x: x, y: y + glintR))
                    ctx.stroke(
                        glint,
                        with: .color(starTint.opacity(min(0.55, (scintillation - 0.65) * 1.25))),
                        style: StrokeStyle(lineWidth: 0.55, lineCap: .round)
                    )
                }
            }
            ctx.fill(
                Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                with: .color(starTint.opacity(alpha))
            )
        }

        // 3. Primary Optical Airy-Diffraction Guiding Star (An-Najm 53 / At-Tariq 86 / As-Saffat 37 / Al-An'am 6 / Al-Waqi'ah 56)
        if hasGuidingStar {
            let gx = w * guidingAzimuth
            let gy = h * guidingElevation + CGFloat(sin(phase * 0.45 + seed)) * 1.2
            let center = CGPoint(x: gx, y: gy)
            let pulse = CGFloat(0.94 + 0.06 * sin(phase * 1.35 + seed))
            let auraR = min(w, h) * 0.19 * pulse

            ctx.fill(
                Path(ellipseIn: CGRect(x: gx - auraR, y: gy - auraR, width: auraR * 2, height: auraR * 2)),
                with: .radialGradient(
                    Gradient(stops: [
                        .init(color: Color.white.opacity(0.68), location: 0.0),
                        .init(color: Color(red: 0.78, green: 0.88, blue: 1.0).opacity(0.28), location: 0.22),
                        .init(color: p.horizonGlow.opacity(0.10), location: 0.54),
                        .init(color: .clear, location: 1.0)
                    ]),
                    center: center,
                    startRadius: 0.4,
                    endRadius: auraR
                )
            )

            // Ultra-fine camera lens diffraction filaments (0.65pt optical fade, never a cartoon polygon!)
            let spikeLen = min(w, h) * 0.135 * pulse
            for axis in [0.0, Double.pi * 0.5] {
                let dx = CGFloat(cos(axis)) * spikeLen
                let dy = CGFloat(sin(axis)) * spikeLen
                var spike = Path()
                spike.move(to: CGPoint(x: gx - dx, y: gy - dy))
                spike.addLine(to: CGPoint(x: gx + dx, y: gy + dy))
                ctx.stroke(
                    spike,
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: Color(red: 0.86, green: 0.93, blue: 1.0).opacity(0.58), location: 0.44),
                            .init(color: Color.white.opacity(0.95), location: 0.50),
                            .init(color: Color(red: 0.86, green: 0.93, blue: 1.0).opacity(0.58), location: 0.56),
                            .init(color: .clear, location: 1.0)
                        ]),
                        startPoint: CGPoint(x: gx - dx, y: gy - dy),
                        endPoint: CGPoint(x: gx + dx, y: gy + dy)
                    ),
                    style: StrokeStyle(lineWidth: 0.75, lineCap: .round)
                )
            }

            ctx.fill(
                Path(ellipseIn: CGRect(x: gx - 2.1, y: gy - 2.1, width: 4.2, height: 4.2)),
                with: .color(.white)
            )
        }
    }

    private func drawCalmWaterPlane(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        horizonYFrac: CGFloat,
        p: SurahHorizonPalette,
        lightU: Double,
        isEffectiveDark: Bool,
        reflectCelestial: Bool,
        swellStrength: CGFloat = 1.0,
        phase: Double
    ) {
        let wy = h * horizonYFrac
        let wh = max(12, h - wy + 2)

        ctx.fill(
            Path(CGRect(x: 0, y: wy, width: w, height: wh)),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: p.horizonGlow.opacity(isEffectiveDark ? 0.34 : 0.46), location: 0.0),
                    .init(color: p.waterOrMist.opacity(isEffectiveDark ? 0.58 : 0.54), location: 0.28),
                    .init(color: p.farRidge.opacity(isEffectiveDark ? 0.66 : 0.56), location: 0.66),
                    .init(color: p.nearRidge.opacity(isEffectiveDark ? 0.84 : 0.68), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: wy),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        let swellCount = swellStrength > 1.3 ? 7 : 5
        for waveIdx in 0..<swellCount {
            let t = Double(waveIdx + 1) / Double(swellCount + 1)
            let persp = CGFloat(pow(t, 1.62))
            let waveY = wy + wh * (0.08 + persp * 0.84)
            let wavePts = QuranHorizonOptics.sampleRidgePoints(
                w: w, h: h,
                baseYFrac: waveY / max(1, h),
                amplitudeFrac: (0.003 + 0.006 * persp) * swellStrength,
                seed: Double(waveIdx) * 2.3 + 0.7,
                roughness: 0.30,
                steps: 52,
                uScrollOffset: phase * (0.024 + Double(waveIdx) * 0.011),
                waveRippleAmp: (0.004 + 0.008 * persp) * swellStrength,
                wavePhase: phase * (1.25 + Double(waveIdx) * 0.32)
            )
            let wavePoly = QuranHorizonOptics.closedTerrainPolygon(from: wavePts, w: w, h: h)
            ctx.fill(
                wavePoly,
                with: .linearGradient(
                    Gradient(colors: [
                        (isEffectiveDark ? p.horizonGlow : Color.white).opacity((isEffectiveDark ? 0.09 : 0.16) * Double(0.6 + persp * 0.5)),
                        p.nearRidge.opacity((isEffectiveDark ? 0.20 : 0.12) * Double(persp)),
                        .clear
                    ]),
                    startPoint: CGPoint(x: w * 0.5, y: waveY - 3),
                    endPoint: CGPoint(x: w * 0.5, y: min(h, waveY + 20 + persp * 16))
                )
            )

            ctx.stroke(
                QuranHorizonOptics.smoothOpenContour(from: wavePts),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: (isEffectiveDark ? p.horizonGlow : Color.white).opacity((isEffectiveDark ? 0.22 : 0.34) * Double(0.5 + persp * 0.5)), location: min(0.95, max(0.05, lightU))),
                        .init(color: .clear, location: 1.0)
                    ]),
                    startPoint: CGPoint(x: 0, y: waveY),
                    endPoint: CGPoint(x: w, y: waveY)
                ),
                style: StrokeStyle(lineWidth: (0.48 + persp * 0.42) * min(1.4, swellStrength), lineCap: .round)
            )
        }

        let gx = w * CGFloat(lightU)
        let subGlowW = w * 0.30
        let subGlowH = wh * 0.85
        ctx.fill(
            Path(ellipseIn: CGRect(x: gx - subGlowW, y: wy - subGlowH * 0.18, width: subGlowW * 2, height: subGlowH * 1.36)),
            with: .radialGradient(
                Gradient(colors: [
                    p.horizonGlow.opacity(reflectCelestial ? 0.32 : 0.22),
                    p.horizonGlow.opacity(0.07),
                    .clear
                ]),
                center: CGPoint(x: gx, y: wy + wh * 0.14),
                startRadius: 2,
                endRadius: max(subGlowW, subGlowH)
            )
        )

        if reflectCelestial {
            let glintColor = isEffectiveDark ? Color(red: 0.98, green: 0.95, blue: 0.88) : Color.white
            for i in 0..<30 {
                let fi = Double(i)
                let rawT = fmod(fi / 30.0 + phase * 0.046, 1.0)
                let persp = pow(rawT, 2.05)
                let y = wy + wh * CGFloat(0.015 + persp * 0.94)
                let spread = w * CGFloat(0.020 + persp * 0.135)
                let lat = CGFloat(sin(phase * 1.32 + fi * 1.93) * 0.58 + cos(phase * 0.84 - fi * 1.17) * 0.42) * spread * 0.65
                let segHalfW = w * CGFloat(0.007 + persp * 0.040) * CGFloat(0.65 + 0.35 * sin(phase * 1.9 + fi * 2.4))
                let segH = CGFloat(0.45 + persp * 1.0)
                let alpha = (isEffectiveDark ? 0.46 : 0.58) * (0.48 + 0.52 * sin(phase * 2.3 + fi * 1.7)) * sin(min(1.0, rawT * 1.15) * .pi * 0.88)
                let rect = CGRect(x: gx + lat - segHalfW, y: y - segH * 0.5, width: segHalfW * 2, height: segH)
                ctx.fill(
                    Path(roundedRect: rect, cornerRadius: segH * 0.5),
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: p.horizonGlow.opacity(alpha * 0.70), location: 0.22),
                            .init(color: glintColor.opacity(alpha), location: 0.50),
                            .init(color: p.horizonGlow.opacity(alpha * 0.70), location: 0.78),
                            .init(color: .clear, location: 1.0)
                        ]),
                        startPoint: CGPoint(x: rect.minX, y: y),
                        endPoint: CGPoint(x: rect.maxX, y: y)
                    )
                )
            }
        }
    }

    private func drawTopDownOceanSurface(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        p: SurahHorizonPalette,
        lightU: Double,
        seed: Double,
        phase: Double,
        isEffectiveDark: Bool,
        isTwinConfluence: Bool
    ) {
        ctx.fill(
            Path(CGRect(x: 0, y: 0, width: w, height: h)),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: p.nearRidge.opacity(isEffectiveDark ? 0.96 : 0.86), location: 0.0),
                    .init(color: p.farRidge.opacity(isEffectiveDark ? 0.92 : 0.82), location: 0.46),
                    .init(color: p.waterOrMist.opacity(isEffectiveDark ? 0.88 : 0.84), location: 0.82),
                    .init(color: p.horizonGlow.opacity(isEffectiveDark ? 0.58 : 0.72), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * CGFloat(0.12 + 0.14 * sin(seed)), y: 0),
                endPoint: CGPoint(x: w * 0.88, y: h)
            )
        )

        if isTwinConfluence {
            ctx.fill(
                Path(CGRect(x: 0, y: 0, width: w, height: h)),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: p.farRidge.opacity(isEffectiveDark ? 0.44 : 0.36), location: 0.0),
                        .init(color: .clear, location: 0.48),
                        .init(color: p.horizonGlow.opacity(isEffectiveDark ? 0.36 : 0.32), location: 1.0)
                    ]),
                    startPoint: CGPoint(x: 0, y: h * 0.22),
                    endPoint: CGPoint(x: w, y: h * 0.80)
                )
            )
        }

        let causticColor = isEffectiveDark ? p.horizonGlow : Color.white
        for cIdx in 0..<6 {
            let fc = Double(cIdx)
            let baseFrac = CGFloat(0.15 + fc * 0.135)
            let pts = QuranHorizonOptics.sampleRidgePoints(
                w: w, h: h, baseYFrac: baseFrac, amplitudeFrac: 0.048,
                seed: seed + fc * 1.83, roughness: 0.36, steps: 54,
                uScrollOffset: phase * (0.016 + fc * 0.004),
                waveRippleAmp: 0.010, wavePhase: phase * 0.92 + fc
            )
            ctx.stroke(
                QuranHorizonOptics.smoothOpenContour(from: pts),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: causticColor.opacity(isEffectiveDark ? 0.13 : 0.22), location: 0.35),
                        .init(color: causticColor.opacity(isEffectiveDark ? 0.22 : 0.34), location: 0.68),
                        .init(color: .clear, location: 1.0)
                    ]),
                    startPoint: CGPoint(x: 0, y: h * baseFrac),
                    endPoint: CGPoint(x: w, y: h * baseFrac)
                ),
                style: StrokeStyle(lineWidth: 1.15, lineCap: .round)
            )
        }

        let swellBands: [CGFloat] = [0.26, 0.48, 0.70, 0.88]
        for (sIdx, yFrac) in swellBands.enumerated() {
            let fs = Double(sIdx)
            let pts = QuranHorizonOptics.sampleRidgePoints(
                w: w, h: h, baseYFrac: yFrac, amplitudeFrac: 0.056,
                seed: seed + 5.1 + fs * 2.7, roughness: 0.32, crease: 0.08, steps: 64,
                uScrollOffset: phase * (0.020 + fs * 0.007),
                waveRippleAmp: 0.009, wavePhase: phase * 1.05 + fs * 1.3
            )
            let poly = QuranHorizonOptics.closedTerrainPolygon(from: pts, w: w, h: h)
            let topY = pts.map(\.y).min() ?? (h * yFrac)
            ctx.fill(
                poly,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: (isEffectiveDark ? p.horizonGlow : Color.white).opacity(isEffectiveDark ? 0.14 : 0.24), location: 0.0),
                        .init(color: p.nearRidge.opacity(isEffectiveDark ? 0.26 : 0.16), location: 0.22),
                        .init(color: .clear, location: 0.65)
                    ]),
                    startPoint: CGPoint(x: w * 0.5, y: topY),
                    endPoint: CGPoint(x: w * 0.5, y: min(h + 20, topY + h * 0.32))
                )
            )
            ctx.stroke(
                QuranHorizonOptics.smoothOpenContour(from: pts),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: Color.white.opacity(0.10), location: 0.0),
                        .init(color: Color.white.opacity(isEffectiveDark ? 0.38 : 0.56), location: min(0.92, max(0.24, lightU))),
                        .init(color: Color.white.opacity(0.14), location: 1.0)
                    ]),
                    startPoint: CGPoint(x: 0, y: topY),
                    endPoint: CGPoint(x: w, y: topY)
                ),
                style: StrokeStyle(lineWidth: sIdx == 2 ? 1.30 : 0.90, lineCap: .round)
            )
        }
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
        lightU: Double,
        isEffectiveDark: Bool
    ) {
        let pts = QuranHorizonOptics.sampleRidgePoints(
            w: w, h: h, baseYFrac: baseYFrac, amplitudeFrac: amplitudeFrac,
            seed: seed, roughness: 0.34, crease: 0.0, steps: 74, uScrollOffset: drift
        )
        let poly = QuranHorizonOptics.closedTerrainPolygon(from: pts, w: w, h: h)
        let topY = pts.map(\.y).min() ?? (h * baseYFrac)

        ctx.fill(
            poly,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: litColor.opacity(isEffectiveDark ? 0.50 : 0.84), location: 0.0),
                    .init(color: bodyColor.opacity(isEffectiveDark ? 0.58 : 0.68), location: 0.38),
                    .init(color: deepBaseColor.opacity(isEffectiveDark ? 0.74 : 0.58), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * CGFloat(lightU), y: topY),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        for idx in 0..<4 {
            let u = fmod(0.12 + Double(idx) * 0.25 + drift * 0.45, 1.16) - 0.08
            let sampleIdx = min(pts.count - 1, max(0, Int(Double(pts.count - 1) * min(1.0, max(0.0, u)))))
            drawMultiCellCloudBank(
                ctx: &ctx,
                center: CGPoint(x: w * CGFloat(u), y: pts[sampleIdx].y + h * 0.02),
                width: w * 0.34,
                height: h * 0.14,
                litColor: litColor,
                shadeColor: bodyColor,
                alpha: isEffectiveDark ? 0.28 : 0.48,
                seed: seed + Double(idx) * 1.9
            )
        }
    }

    private func drawSurahMasterScene(
        bp: SurahSceneBlueprint,
        palette p: SurahHorizonPalette,
        ctx: inout GraphicsContext,
        size: CGSize,
        seed: Double,
        phase: Double,
        isDark: Bool
    ) {
        let w = size.width
        let h = size.height
        guard w > 16, h > 16 else { return }

        let isEffectiveDark = isDark || bp.celestial.isNocturnal

        // C-infinity seamless 52-second closed elliptical celestial orbit:
        // At theta = 0 and theta = 2*pi, position AND velocity match identically (ZERO jump / zero "patah loop" forever!)
        let orbitTheta = (phase / 52.0 + seed * 0.17) * (2.0 * .pi)
        let solarElevationEase = pow(max(0.0, 0.5 - 0.5 * cos(orbitTheta)), 0.82)

        let anchorLightU: Double = {
            switch bp.celestial {
            case .sun(_, let az, _, _):
                let variation = fmod(abs(Double(az) * 3.17), 1.0)
                return 0.615 + variation * 0.045
            case .moon(_, _, _, let az, _):
                let variation = fmod(abs(Double(az) * 2.83), 1.0)
                return 0.615 + variation * 0.045
            case .stars(_, _, let az, _, _):
                let variation = fmod(abs(Double(az) * 2.41), 1.0)
                return 0.610 + variation * 0.055
            case .none:
                return bp.focalU
            }
        }()

        let liveLightU: Double = {
            switch bp.celestial {
            case .sun:
                return anchorLightU + 0.028 * sin(orbitTheta)
            case .moon:
                return anchorLightU + 0.008 * sin(phase * (2.0 * .pi / 44.0) + seed)
            default:
                return anchorLightU
            }
        }()

        // Overhead aerial seascapes (Ar-Rahman Twin-Seas Barzakh & Al-Kawthar Turquoise Shoals): per-pixel micro-textured bathymetry + live C-infinity caustics!
        if bp.archetype == .twinSeasConfluence || bp.archetype == .aerialTurquoiseShoals {
            if let oceanCG = SurahDetailedNatureRasterCache.foregroundNatureImage(
                bp: bp,
                palette: p,
                isDark: isDark,
                anchorLightU: anchorLightU
            ) {
                let resolvedOcean = ctx.resolve(Image(decorative: oceanCG, scale: 2.0))
                ctx.draw(resolvedOcean, in: CGRect(x: 0, y: 0, width: w, height: h))
            }
            // Live C-infinity harmonic water caustic shimmer (pure sin/cos — zero loop break!)
            let glintColor = isEffectiveDark ? p.horizonGlow : Color.white
            for i in 0..<22 {
                let fi = Double(i)
                let baseU = 0.08 + 0.84 * SurahCelestialRasterCache.hash2D(i &* 19 &+ bp.surahNumber, 53)
                let baseV = 0.10 + 0.80 * SurahCelestialRasterCache.hash2D(i &* 31 &+ bp.surahNumber, 97)
                let osc = sin(phase * (0.95 + (fi.truncatingRemainder(dividingBy: 4.0)) * 0.22) + fi * 1.73)
                let pulse = 0.5 + 0.5 * cos(phase * 1.35 + fi * 2.11)
                let gx = w * CGFloat(baseU) + CGFloat(osc) * 7.0
                let gy = h * CGFloat(baseV) + CGFloat(sin(phase * 0.7 + fi)) * 2.5
                let gw = w * CGFloat(0.035 + 0.035 * pulse)
                let gh: CGFloat = 1.15
                let alpha = (isEffectiveDark ? 0.20 : 0.30) * pow(pulse, 1.8)
                let rect = CGRect(x: gx - gw, y: gy - gh * 0.5, width: gw * 2, height: gh)
                ctx.fill(
                    Path(roundedRect: rect, cornerRadius: gh * 0.5),
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: glintColor.opacity(alpha), location: 0.5),
                            .init(color: .clear, location: 1.0)
                        ]),
                        startPoint: CGPoint(x: rect.minX, y: gy),
                        endPoint: CGPoint(x: rect.maxX, y: gy)
                    )
                )
            }
            return
        }

        // 1. Multi-Stop Atmospheric Rayleigh/Mie Sky Canvas
        let horizonY = h * bp.horizonYFrac
        ctx.fill(
            Path(CGRect(x: 0, y: 0, width: w, height: h)),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: p.skyZenith.opacity(isEffectiveDark ? 0.98 : 0.95), location: 0.0),
                    .init(color: p.skyMid.opacity(isEffectiveDark ? 0.94 : 0.90), location: Double(bp.horizonYFrac * 0.72)),
                    .init(color: p.horizonGlow.opacity(isEffectiveDark ? 0.64 : 0.78), location: Double(min(0.96, bp.horizonYFrac + 0.03))),
                    .init(color: p.farRidge.opacity(isEffectiveDark ? 0.66 : 0.54), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: 0),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // Atmospheric horizon Mie scatter glow tracking liveLightU seamlessly
        let scatterRX = w * 0.48
        let scatterRY = h * 0.44
        let scatterCenter = CGPoint(x: w * CGFloat(liveLightU), y: horizonY)
        ctx.fill(
            Path(ellipseIn: CGRect(x: scatterCenter.x - scatterRX, y: scatterCenter.y - scatterRY, width: scatterRX * 2, height: scatterRY * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    p.horizonGlow.opacity(bp.celestial.isNocturnal ? 0.28 : (isDark ? 0.48 : 0.60)),
                    p.horizonGlow.opacity(bp.celestial.isNocturnal ? 0.10 : 0.20),
                    .clear
                ]),
                center: scatterCenter,
                startRadius: 2,
                endRadius: max(scatterRX, scatterRY)
            )
        )

        // 2. Thematic Qur'anic Celestial Stage (100% Unobstructed Sky Corridor + C-infinity Seamless Loops!)
        var hasBrightCelestialReflection = false
        switch bp.celestial {
        case .sun(_, _, let scale, let warmth):
            hasBrightCelestialReflection = true
            let clampedScale = min(1.14, max(0.90, scale))
            let discRadius = min(w, h) * 0.075 * clampedScale
            let belowHorizonY = horizonY + discRadius * 0.68
            let zenithY = max(h * 0.435, min(horizonY - discRadius * 1.22, h * 0.465))
            let liveSunY = belowHorizonY - (belowHorizonY - zenithY) * CGFloat(solarElevationEase)
            let liveWarmth = min(1.0, warmth + (1.0 - solarElevationEase) * 0.50)
            let sunPt = CGPoint(x: w * CGFloat(liveLightU), y: liveSunY)
            drawPhotographicSkySun(
                ctx: &ctx, center: sunPt, w: w, h: h, horizonY: horizonY,
                scale: clampedScale * 0.88, warmth: liveWarmth, p: p, isDark: isDark, phase: phase
            )

        case .moon(let illum, let waxing, let elev, _, let scale):
            hasBrightCelestialReflection = true
            drawAstrophotographyCosmos(
                ctx: &ctx, w: w, h: h, maxYFrac: bp.horizonYFrac,
                starCount: 38, hasGuidingStar: false, guidingAzimuth: CGFloat(liveLightU), guidingElevation: elev,
                milkyWayTilt: -0.20, p: p, seed: seed + 2.3, phase: phase
            )
            let clampedScale = min(1.14, max(0.92, scale))
            let moonDiameter = min(w, h) * 0.235 * clampedScale
            let baseMoonY = max(h * 0.435, min(horizonY - moonDiameter * 0.52, h * 0.465))
            let moonPt = CGPoint(
                x: w * CGFloat(liveLightU),
                y: baseMoonY + CGFloat(sin(phase * (2.0 * .pi / 22.0) + seed)) * 1.4
            )
            drawPhotographicSelenographicMoon(
                ctx: &ctx, center: moonPt, diameter: moonDiameter,
                illumination: illum, isWaxing: waxing, p: p, phase: phase
            )

        case .stars(let count, let guiding, _, _, let tilt):
            hasBrightCelestialReflection = guiding
            drawAstrophotographyCosmos(
                ctx: &ctx, w: w, h: h, maxYFrac: bp.horizonYFrac,
                starCount: count, hasGuidingStar: guiding,
                guidingAzimuth: CGFloat(liveLightU), guidingElevation: 0.43,
                milkyWayTilt: tilt, p: p, seed: seed, phase: phase
            )

        case .none:
            break
        }

        // Seamless sin^2(pi*u)-enveloped high wispy cirrus clouds in the upper sky
        drawHighCirrusFilaments(
            ctx: &ctx, w: w, h: h, p: p, seed: seed, phase: phase,
            isEffectiveDark: isEffectiveDark,
            strength: bp.celestial.isNocturnal ? 0.12 : max(0.20, bp.cloudDensity * 0.94)
        )

        // Breathing Volumetric Crepuscular Tyndall Light Shafts Behind the Ridges
        if !bp.celestial.isNocturnal || bp.surahNumber == 97 || bp.surahNumber == 54 {
            let rayCount = 3 + (bp.surahNumber % 3)
            let rayOriginX = w * CGFloat(liveLightU)
            let rayOriginY = bp.celestial.isNocturnal ? (h * 0.22) : (horizonY - h * 0.12)
            let tiltSign: CGFloat = (bp.surahNumber % 2 == 0) ? -1.0 : 1.0
            for rIdx in 0..<rayCount {
                let fr = CGFloat(rIdx) / CGFloat(max(1, rayCount - 1))
                let topX = rayOriginX + (fr - 0.5) * w * 0.15
                let botCenter = topX + tiltSign * w * (0.13 + fr * 0.11)
                let halfSpread = w * (0.042 + fr * 0.024)
                var rayPoly = Path()
                rayPoly.move(to: CGPoint(x: topX - 5, y: max(-10, rayOriginY - h * 0.22)))
                rayPoly.addLine(to: CGPoint(x: topX + 5, y: max(-10, rayOriginY - h * 0.22)))
                rayPoly.addLine(to: CGPoint(x: botCenter + halfSpread, y: h * 0.90))
                rayPoly.addLine(to: CGPoint(x: botCenter - halfSpread, y: h * 0.90))
                rayPoly.closeSubpath()

                let rayPulse = 0.72 + 0.28 * sin(phase * (2.0 * .pi / 14.0) + Double(rIdx) * 1.55 + seed)
                let baseRayAlpha = (bp.celestial.isNocturnal ? 0.07 : (isDark ? 0.12 : 0.20)) * rayPulse
                ctx.fill(
                    rayPoly,
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: p.horizonGlow.opacity(baseRayAlpha), location: 0.0),
                            .init(color: p.waterOrMist.opacity(baseRayAlpha * 0.52), location: 0.52),
                            .init(color: .clear, location: 1.0)
                        ]),
                        startPoint: CGPoint(x: topX, y: max(0, rayOriginY - h * 0.16)),
                        endPoint: CGPoint(x: botCenter, y: h * 0.88)
                    )
                )
            }
        }

        // 3. Per-Pixel Micro-Textured 3D Normal-Mapped Foreground Nature Raster (Stationary Granite Crags, Sand Ripples, Sandstone Strata, Forest Canopy, Cumulus Billows & Fresnel Mirror Water!)
        if let natureCG = SurahDetailedNatureRasterCache.foregroundNatureImage(
            bp: bp,
            palette: p,
            isDark: isDark,
            anchorLightU: anchorLightU
        ) {
            let resolvedNature = ctx.resolve(Image(decorative: natureCG, scale: 2.0))
            ctx.draw(resolvedNature, in: CGRect(x: 0, y: 0, width: w, height: h))
        }

        // 4. Live C-infinity Periodic Foreground Atmospheric Details (Zero-seam water glints, rain ripples & drifting valley mist!)
        if bp.isWaterForeground {
            let wy = h * (bp.horizonYFrac + 0.015)
            let wh = max(12, h - wy)
            let gx = w * CGFloat(liveLightU)
            let glintColor = isEffectiveDark ? Color(red: 0.99, green: 0.96, blue: 0.89) : Color.white
            let glintCount = hasBrightCelestialReflection ? 26 : 14

            for i in 0..<glintCount {
                let fi = Double(i)
                let persp = pow((fi + 0.5) / Double(glintCount), 1.95)
                let y = wy + wh * CGFloat(0.03 + persp * 0.92)
                let spread = w * CGFloat(0.018 + persp * 0.13)
                let lat = CGFloat(sin(phase * (2.0 * .pi / 9.0) + fi * 1.93) * 0.55 + cos(phase * (2.0 * .pi / 13.0) - fi * 1.17) * 0.45) * spread * 0.65
                let pulse = 0.5 + 0.5 * sin(phase * (2.0 * .pi / 5.5) + fi * 2.17)
                let segHalfW = w * CGFloat(0.008 + persp * 0.036) * CGFloat(0.60 + 0.40 * pulse)
                let segH = CGFloat(0.55 + persp * 0.95)
                let alpha = (hasBrightCelestialReflection ? (isEffectiveDark ? 0.46 : 0.56) : 0.24) * (0.35 + 0.65 * pow(pulse, 1.6)) * (1.0 - persp * 0.32)
                let rect = CGRect(x: gx + lat - segHalfW, y: y - segH * 0.5, width: segHalfW * 2, height: segH)
                ctx.fill(
                    Path(roundedRect: rect, cornerRadius: segH * 0.5),
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: p.horizonGlow.opacity(alpha * 0.68), location: 0.24),
                            .init(color: glintColor.opacity(alpha), location: 0.50),
                            .init(color: p.horizonGlow.opacity(alpha * 0.68), location: 0.76),
                            .init(color: .clear, location: 1.0)
                        ]),
                        startPoint: CGPoint(x: rect.minX, y: y),
                        endPoint: CGPoint(x: rect.maxX, y: y)
                    )
                )
            }

            if bp.archetype == .silverRainNimbusLake {
                for i in 0..<10 {
                    let fi = Double(i)
                    let period = 4.2 + (fi.truncatingRemainder(dividingBy: 3.0)) * 0.9
                    let life = fmod(max(0.0, phase / period + fi * 0.19), 1.0)
                    let env = sin(life * .pi)
                    let fade = env * env * (1.0 - life * 0.35)
                    let depthFrac = CGFloat(fmod(0.16 + fi * 0.6180339 + seed * 0.07, 0.78))
                    let rx = w * CGFloat(fmod(0.10 + fi * 0.381966 + seed * 0.11, 0.82))
                    let ry = wy + wh * depthFrac
                    let radX = w * 0.048 * CGFloat(life) * (0.45 + depthFrac * 0.90)
                    let radY = radX * 0.23
                    ctx.stroke(
                        Path(ellipseIn: CGRect(x: rx - radX, y: ry - radY, width: radX * 2, height: radY * 2)),
                        with: .color((isEffectiveDark ? p.horizonGlow : Color.white).opacity(0.34 * fade)),
                        lineWidth: 0.65
                    )
                }
            }
        }

        // Seamless sin^2(pi*u)-enveloped drifting valley mist veil (fades 0 -> peak -> 0 so loop wrap is 100% invisible!)
        if bp.mistDensity > 0.14 {
            for mIdx in 0..<2 {
                let fm = Double(mIdx)
                let mistU = fmod(max(0.0, phase / (44.0 + fm * 12.0) + fm * 0.48 + seed * 0.11), 1.0)
                let mistEnv = sin(mistU * .pi)
                let mistAlpha = (isEffectiveDark ? 0.12 : 0.22) * (bp.mistDensity / 0.35) * (mistEnv * mistEnv)
                guard mistAlpha > 0.004 else { continue }
                let mx = w * CGFloat(-0.20 + mistU * 1.40)
                let my = h * (bp.horizonYFrac + 0.06 + CGFloat(fm) * 0.12)
                let mw = w * 0.46
                let mh = h * 0.11
                ctx.fill(
                    Path(ellipseIn: CGRect(x: mx - mw, y: my - mh, width: mw * 2, height: mh * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            p.waterOrMist.opacity(mistAlpha),
                            p.horizonGlow.opacity(mistAlpha * 0.35),
                            .clear
                        ]),
                        center: CGPoint(x: mx, y: my),
                        startRadius: 4,
                        endRadius: max(mw, mh)
                    )
                )
            }
        }
    }
}

// MARK: - Per-Pixel Physically Micro-Textured 3D Normal-Mapped Landscape & Galactic Nebula Synthesis Engine

enum QuranCelestialHorizonBiome: String, Sendable {
    case alpineRidge
    case desertDunes
    case galacticMassif
    case mirrorFjordLake
}

enum QuranPerPixelNatureHorizonAsset {
    static func milkyWayImage(tilt: Double = -0.22, seed: Double = 3.7) -> CGImage? {
        SurahDetailedNatureRasterCache.milkyWayNebulaImage(tilt: tilt, seed: seed)
    }

    static func horizonImage(
        biome: QuranCelestialHorizonBiome,
        isNight: Bool,
        warmth: Double,
        tokens: QuranThemeTokens? = nil
    ) -> CGImage? {
        // Canonical Surah blueprints representing each 3D normal-mapped physical biome:
        // - alpineRidge: 88 (Al-Ghashiyah folded alpine granite massif)
        // - desertDunes: 46 (Al-Ahqaf wind-sculpted Barchan sand ergs)
        // - galacticMassif: 53 (An-Najm high-altitude dark-sky observatory ridge)
        // - mirrorFjordLake: 55 / 18 (coastal fjord & Fresnel mirror water plane)
        let canonicalSurah: Int = {
            switch biome {
            case .alpineRidge: return 88
            case .desertDunes: return 46
            case .galacticMassif: return 53
            case .mirrorFjordLake: return 27
            }
        }()
        let baseTokens = tokens ?? QuranAppTheme.ivory.previewTokens(isDark: isNight)
        let bp = SurahSceneBlueprint.make(for: canonicalSurah)

        let palette: SurahHorizonPalette = {
            if isNight {
                switch biome {
                case .desertDunes:
                    return SurahHorizonPalette(
                        skyZenith: Color(red: 0.030, green: 0.044, blue: 0.106),
                        skyMid: Color(red: 0.068, green: 0.096, blue: 0.188),
                        horizonGlow: Color(red: 0.56, green: 0.50, blue: 0.44),
                        farRidge: Color(red: 0.14, green: 0.14, blue: 0.22),
                        nearRidge: Color(red: 0.075, green: 0.078, blue: 0.138),
                        waterOrMist: Color(red: 0.16, green: 0.20, blue: 0.30)
                    )
                case .mirrorFjordLake:
                    return SurahHorizonPalette(
                        skyZenith: Color(red: 0.028, green: 0.052, blue: 0.118),
                        skyMid: Color(red: 0.062, green: 0.118, blue: 0.214),
                        horizonGlow: Color(red: 0.46, green: 0.68, blue: 0.78),
                        farRidge: Color(red: 0.095, green: 0.175, blue: 0.268),
                        nearRidge: Color(red: 0.045, green: 0.098, blue: 0.168),
                        waterOrMist: Color(red: 0.10, green: 0.24, blue: 0.36)
                    )
                default:
                    return SurahHorizonPalette(
                        skyZenith: Color(red: 0.028, green: 0.044, blue: 0.108),
                        skyMid: Color(red: 0.062, green: 0.096, blue: 0.194),
                        horizonGlow: Color(red: 0.52, green: 0.64, blue: 0.84),
                        farRidge: Color(red: 0.10, green: 0.15, blue: 0.27),
                        nearRidge: Color(red: 0.048, green: 0.078, blue: 0.156),
                        waterOrMist: Color(red: 0.14, green: 0.21, blue: 0.35)
                    )
                }
            } else {
                let w = min(1.0, max(0.0, warmth))
                switch biome {
                case .desertDunes:
                    return SurahHorizonPalette(
                        skyZenith: Color(red: 0.14, green: 0.36, blue: 0.68),
                        skyMid: Color(red: 0.38 + 0.24 * w, green: 0.54, blue: 0.72 - 0.18 * w),
                        horizonGlow: Color(red: 0.98, green: 0.78 - 0.12 * w, blue: 0.48 - 0.12 * w),
                        farRidge: Color(red: 0.54, green: 0.42, blue: 0.34),
                        nearRidge: Color(red: 0.34, green: 0.24, blue: 0.18),
                        waterOrMist: Color(red: 0.90, green: 0.76, blue: 0.56)
                    )
                case .mirrorFjordLake:
                    return SurahHorizonPalette(
                        skyZenith: Color(red: 0.10, green: 0.38, blue: 0.70),
                        skyMid: Color(red: 0.24, green: 0.56, blue: 0.80),
                        horizonGlow: Color(red: 0.86 + 0.12 * w, green: 0.88 - 0.10 * w, blue: 0.76 - 0.16 * w),
                        farRidge: Color(red: 0.22, green: 0.42, blue: 0.52),
                        nearRidge: Color(red: 0.11, green: 0.25, blue: 0.34),
                        waterOrMist: Color(red: 0.18, green: 0.46, blue: 0.58)
                    )
                default:
                    let _ = baseTokens
                    return SurahHorizonPalette(
                        skyZenith: Color(red: 0.11, green: 0.36, blue: 0.72),
                        skyMid: Color(red: 0.28 + 0.18 * w, green: 0.54 - 0.06 * w, blue: 0.84 - 0.18 * w),
                        horizonGlow: Color(red: 0.94, green: 0.82 - 0.16 * w, blue: 0.64 - 0.20 * w),
                        farRidge: Color(red: 0.22, green: 0.36, blue: 0.56),
                        nearRidge: Color(red: 0.11, green: 0.20, blue: 0.36),
                        waterOrMist: Color(red: 0.62, green: 0.74, blue: 0.88)
                    )
                }
            }
        }()

        // Modify blueprint archetype cleanly for mirrorFjordLake so it renders both coastal alpine crags + Fresnel mirror water!
        let customBP = SurahSceneBlueprint(
            surahNumber: canonicalSurah + (biome == .mirrorFjordLake ? 200 : 100),
            archetype: {
                switch biome {
                case .alpineRidge, .galacticMassif: return .foldedAlpineMassif
                case .desertDunes: return .sculptedDesertErgs
                case .mirrorFjordLake: return .coastalCapeAndFjord
                }
            }(),
            celestial: isNight
                ? .stars(starCount: 36, hasGuidingStar: false, guidingAzimuth: 0.78, guidingElevation: 0.25, milkyWayTilt: -0.22)
                : .sun(elevationFrac: 0.28, azimuthFrac: 0.78, scale: 1.0, warmth: warmth),
            slopeProfile: biome == .mirrorFjordLake ? .leftCoastalEscarpment : .openBalanced,
            horizonYFrac: biome == .mirrorFjordLake ? 0.58 : 0.60,
            ridgeTiers: 3,
            amplitudeScale: biome == .desertDunes ? 0.86 : 0.82,
            roughness: biome == .desertDunes ? 0.22 : 0.54,
            crease: biome == .desertDunes ? 0.72 : 0.58,
            focalU: 0.26,
            mistDensity: biome == .mirrorFjordLake ? 0.42 : 0.32,
            cloudDensity: 0.18,
            light: bp.light,
            dark: bp.dark
        )

        return SurahDetailedNatureRasterCache.foregroundNatureImage(
            bp: customBP,
            palette: palette,
            isDark: isNight,
            anchorLightU: 0.78
        )
    }
}

private enum SurahDetailedNatureRasterCache {
    private static let lock = NSLock()
    private static var landscapeCache: [String: CGImage] = [:]
    private static var nebulaCache: [String: CGImage] = [:]

    private struct MicroAtlas {
        let size: Int // 256 (power of 2 for bitmask wrapping!)
        let rockCrag: [Float]
        let sandAndStrata: [Float]
        let foliageAndCumulus: [Float]
        let waterWave: [Float]
    }

    @inline(__always)
    private static func periodicHash(_ x: Int, _ y: Int, _ period: Int, _ salt: Int) -> Float {
        let wx = ((x % period) + period) % period
        let wy = ((y % period) + period) % period
        var n = wx &* 374761393 &+ wy &* 668265263 &+ salt &* 1442695041
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Float(n & 0x7fffffff) / Float(0x7fffffff)
    }

    private static func periodicValueNoise(_ u: Float, _ v: Float, freq: Int, salt: Int) -> Float {
        let x = u * Float(freq)
        let y = v * Float(freq)
        let ix = Int(floor(x))
        let iy = Int(floor(y))
        let fx = x - floor(x)
        let fy = y - floor(y)
        let sx = fx * fx * (3.0 - 2.0 * fx)
        let sy = fy * fy * (3.0 - 2.0 * fy)
        let a = periodicHash(ix, iy, freq, salt)
        let b = periodicHash(ix + 1, iy, freq, salt)
        let c = periodicHash(ix, iy + 1, freq, salt)
        let d = periodicHash(ix + 1, iy + 1, freq, salt)
        return (a * (1 - sx) + b * sx) * (1 - sy) + (c * (1 - sx) + d * sx) * sy
    }

    /// Precomputed 256x256 tileable 4-channel micro-material relief atlas (computed once in ~1.2ms, zero per-frame CPU!).
    private static let atlas: MicroAtlas = buildAtlas()

    private static func buildAtlas() -> MicroAtlas {
        let sz = 256
        let count = sz * sz
        var rock = [Float](repeating: 0, count: count)
        var sand = [Float](repeating: 0, count: count)
        var foliage = [Float](repeating: 0, count: count)
        var wave = [Float](repeating: 0, count: count)
        let twoPi: Float = 2.0 * Float.pi

        for y in 0..<sz {
            let v = Float(y) / Float(sz)
            for x in 0..<sz {
                let u = Float(x) / Float(sz)
                let idx = y * sz + x

                // 1. 5-Octave Ridged Multifractal Granite & Alpine Crag Micro-Relief
                var rSum: Float = 0
                var rAmp: Float = 0.52
                var rNorm: Float = 0
                var rFreq = 6
                for oct in 0..<5 {
                    let n: Float = periodicValueNoise(u, v, freq: rFreq, salt: 17 + oct * 31) * 2.0 - 1.0
                    let ridge: Float = 1.0 - abs(n)
                    rSum += (ridge * ridge) * rAmp
                    rNorm += rAmp
                    rAmp *= 0.52
                    rFreq *= 2
                }
                rock[idx] = rSum / max(0.001, rNorm)

                // 2. Anisotropic Wind-Rippled Sand & Sedimentary Cliff Strata
                let warpS: Float = periodicValueNoise(u, v, freq: 5, salt: 103) * 0.14
                let rippleArg: Float = (v * 34.0 + u * 6.0 + warpS * 8.0) * twoPi
                let ripple: Float = sin(rippleArg) * 0.5 + 0.5
                let grain: Float = periodicValueNoise(u, v, freq: 48, salt: 139)
                let strata: Float = periodicValueNoise(u * 0.25, v, freq: 24, salt: 181)
                sand[idx] = ripple * 0.42 + strata * 0.36 + grain * 0.22

                // 3. Domain-Warped Botanical Canopy & Volumetric Cumulus Cloud Density
                let wx: Float = periodicValueNoise(u, v, freq: 4, salt: 211) - 0.5
                let wy: Float = periodicValueNoise(u, v, freq: 4, salt: 257) - 0.5
                let wu: Float = u + wx * 0.18
                let wv: Float = v + wy * 0.18
                let c0: Float = periodicValueNoise(wu, wv, freq: 7, salt: 307)
                let c1: Float = periodicValueNoise(wu, wv, freq: 14, salt: 353)
                let c2: Float = periodicValueNoise(wu, wv, freq: 28, salt: 401)
                let c3: Float = periodicValueNoise(wu, wv, freq: 56, salt: 449)
                foliage[idx] = (c0 * 0.42 + c1 * 0.28) + (c2 * 0.18 + c3 * 0.12)

                // 4. Multi-Directional Capillary Water Waves
                let w1: Float = periodicValueNoise(u, v, freq: 10, salt: 503)
                let w2: Float = periodicValueNoise(u + 0.37, v * 1.5, freq: 22, salt: 547)
                let w3: Float = periodicValueNoise(u * 1.3, v + 0.19, freq: 44, salt: 599)
                wave[idx] = w1 * 0.48 + w2 * 0.32 + w3 * 0.20
            }
        }
        return MicroAtlas(size: sz, rockCrag: rock, sandAndStrata: sand, foliageAndCumulus: foliage, waterWave: wave)
    }

    @inline(__always)
    private static func sampleChannel(_ arr: [Float], u: Float, v: Float) -> Float {
        let mask = 255
        let fx = u * 256.0
        let fy = v * 256.0
        let x0 = Int(floor(fx)) & mask
        let y0 = Int(floor(fy)) & mask
        let x1 = (x0 + 1) & mask
        let y1 = (y0 + 1) & mask
        let tx = fx - floor(fx)
        let ty = fy - floor(fy)
        let a = arr[y0 * 256 + x0]
        let b = arr[y0 * 256 + x1]
        let c = arr[y1 * 256 + x0]
        let d = arr[y1 * 256 + x1]
        return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty
    }

    private struct RGBF {
        var r: Float
        var g: Float
        var b: Float

        static func from(_ color: Color, isDark: Bool) -> RGBF {
            let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
            let ui = UIColor(color).resolvedColor(with: traits)
            var cr: CGFloat = 0, cg: CGFloat = 0, cb: CGFloat = 0, ca: CGFloat = 1
            if !ui.getRed(&cr, green: &cg, blue: &cb, alpha: &ca) {
                var w: CGFloat = 0
                ui.getWhite(&w, alpha: &ca)
                cr = w; cg = w; cb = w
            }
            return RGBF(r: Float(cr), g: Float(cg), b: Float(cb))
        }

        @inline(__always)
        func mixed(with other: RGBF, t: Float) -> RGBF {
            let k = min(1.0, max(0.0, t))
            return RGBF(r: r + (other.r - r) * k, g: g + (other.g - g) * k, b: b + (other.b - b) * k)
        }

        @inline(__always)
        func scaled(_ s: Float) -> RGBF {
            RGBF(r: r * s, g: g * s, b: b * s)
        }
    }

    static func milkyWayNebulaImage(tilt: Double, seed: Double) -> CGImage? {
        let key = "mw-\(Int((tilt * 20).rounded()))-\(Int((seed * 10).rounded()) % 17)"
        lock.lock()
        if let hit = nebulaCache[key] {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let w = 240
        let h = 104
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let at = atlas
        let tiltF = Float(tilt)
        let seedOff = Float(fmod(seed * 0.13, 1.0))

        for py in 0..<h {
            let v = Float(py) / Float(h)
            let bottomFade = max(0.0, min(1.0, (0.96 - v) / 0.28))
            for px in 0..<w {
                let u = Float(px) / Float(w)
                let bandCenterY = 0.36 + tiltF * (u - 0.5)
                let dist = (v - bandCenterY) / 0.22
                let bandEnv = exp(-dist * dist * 1.45) * bottomFade
                if bandEnv < 0.015 { continue }

                let dustCloud = sampleChannel(at.foliageAndCumulus, u: u * 1.4 + seedOff, v: v * 1.6 - seedOff)
                let darkRift = sampleChannel(at.rockCrag, u: u * 2.1 + seedOff * 1.7, v: v * 2.2)
                let coreGlow = exp(-pow((u - 0.62) / 0.26, 2.0))
                let riftCarve = max(0.18, 1.0 - max(0.0, darkRift - 0.48) * 1.65 * exp(-dist * dist * 4.2))
                let starGrain = (Float(SurahCelestialRasterCache.hash2D(px &* 13 &+ Int(seed * 7), py &* 29 &+ 11)) - 0.5) * 0.16

                let density = min(1.0, max(0.0, bandEnv * (0.42 + 0.78 * dustCloud + starGrain) * riftCarve))
                let alpha = density * 0.34
                if alpha < 0.004 { continue }

                let cr = min(1.0, 0.74 + 0.24 * coreGlow)
                let cg = min(1.0, 0.82 + 0.12 * coreGlow)
                let cb: Float = 1.00

                let aByte = UInt8(max(0, min(255, Int((alpha * 255.0).rounded()))))
                let af = Float(aByte) / 255.0
                let idx = (py * w + px) * 4
                pixels[idx + 0] = UInt8(max(0, min(255, Int((cr * af * 255.0).rounded()))))
                pixels[idx + 1] = UInt8(max(0, min(255, Int((cg * af * 255.0).rounded()))))
                pixels[idx + 2] = UInt8(max(0, min(255, Int((cb * af * 255.0).rounded()))))
                pixels[idx + 3] = aByte
            }
        }

        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cg = CGImage(
                  width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else { return nil }

        lock.lock()
        if nebulaCache.count > 24 { nebulaCache.removeAll(keepingCapacity: true) }
        nebulaCache[key] = cg
        lock.unlock()
        return cg
    }

    private static func envelope(u: Double, profile: SurahMacroSlopeProfile, focalU: Double) -> Double {
        switch profile {
        case .leftCoastalEscarpment:
            return 0.28 + 0.88 * pow(max(0.0, 1.0 - u), 1.35)
        case .rightCommandingMassif:
            return 0.26 + 0.90 * pow(u, 1.38)
        case .twinFlankingHeights:
            let valley = exp(-pow((u - 0.62) / 0.20, 2.0))
            return 0.34 + 0.78 * (1.0 - 0.74 * valley)
        case .centralGorgeSaddle:
            let gorge = exp(-pow((u - 0.63) / 0.16, 2.0))
            return 0.40 + 0.74 * (1.0 - 0.82 * gorge)
        case .diagonalAscending:
            return 0.30 + 0.76 * u
        case .diagonalDescending:
            return 0.30 + 0.76 * (1.0 - u)
        case .staggeredIslands:
            let islA = exp(-pow((u - 0.22) / 0.14, 2.0))
            let islB = exp(-pow((u - 0.82) / 0.12, 2.0)) * 0.78
            return 0.06 + 0.94 * max(islA, islB)
        case .openBalanced:
            let focus = exp(-pow((u - focalU) / 0.28, 2.0))
            let clearSkyCorridor = 1.0 - 0.36 * exp(-pow((u - 0.64) / 0.15, 2.0))
            return (0.36 + 0.66 * focus) * clearSkyCorridor
        }
    }

    /// Synthesizes a 360x156 per-pixel 3D normal-shaded, micro-textured foreground nature `CGImage` (cached per Surah & active theme!).
    static func foregroundNatureImage(
        bp: SurahSceneBlueprint,
        palette p: SurahHorizonPalette,
        isDark: Bool,
        anchorLightU: Double
    ) -> CGImage? {
        let isEffDark = isDark || bp.celestial.isNocturnal
        let farC = RGBF.from(p.farRidge, isDark: isDark)
        let nearC = RGBF.from(p.nearRidge, isDark: isDark)
        let glowC = RGBF.from(p.horizonGlow, isDark: isDark)
        let mistC = RGBF.from(p.waterOrMist, isDark: isDark)
        let skyMidC = RGBF.from(p.skyMid, isDark: isDark)

        let sigKey = String(
            format: "s%d-d%d-r%.2f%.2f%.2f-g%.2f%.2f%.2f",
            bp.surahNumber, isDark ? 1 : 0,
            nearC.r, nearC.g, nearC.b,
            glowC.r, glowC.g, glowC.b
        )
        lock.lock()
        if let hit = landscapeCache[sigKey] {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let w = 360
        let h = 156
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let at = atlas
        let seed = Double(bp.surahNumber) * 1.6180339887 + Double(bp.surahNumber % 7) * 0.37
        let seedU = Float(fmod(seed * 0.17, 1.0))
        let seedV = Float(fmod(seed * 0.29, 1.0))
        let sunX = Float(anchorLightU)

        // Special Overhead Aerial Bathymetry Renderer (Ar-Rahman Twin-Seas Barzakh & Al-Kawthar Turquoise Shoals)
        if bp.archetype == .twinSeasConfluence || bp.archetype == .aerialTurquoiseShoals {
            let isTwin = (bp.archetype == .twinSeasConfluence)
            let turquoiseCurrent = mistC.mixed(with: RGBF(r: isEffDark ? 0.12 : 0.24, g: isEffDark ? 0.48 : 0.72, b: isEffDark ? 0.52 : 0.74), t: 0.45)
            let deepSapphireCurrent = nearC.mixed(with: farC, t: 0.35)
            let sandbarGold = glowC.mixed(with: RGBF(r: 0.98, g: 0.92, b: 0.78), t: isEffDark ? 0.20 : 0.45)

            for py in 0..<h {
                let v = Float(py) / Float(h)
                for px in 0..<w {
                    let u = Float(px) / Float(w)
                    let reef = sampleChannel(at.foliageAndCumulus, u: u * 1.45 + seedU, v: v * 1.25 + seedV)
                    let fineSand = sampleChannel(at.sandAndStrata, u: u * 2.8 + seedV, v: v * 2.4 + seedU)
                    let w0 = sampleChannel(at.waterWave, u: u * 2.6 + seedU, v: v * 3.4)
                    let w1 = sampleChannel(at.waterWave, u: u * 2.6 + seedU + 0.006, v: v * 3.4)
                    let dWave = (w1 - w0) * 14.0

                    var col: RGBF
                    if isTwin {
                        // Organic sinuous Barzakh confluence boundary where two distinct seas meet without transgressing!
                        let barzakhCurve = 0.50 + 0.16 * sin((v * 1.35 + seedU) * .pi * 2.0) + (reef - 0.5) * 0.14
                        let side = max(0.0, min(1.0, (u - barzakhCurve + 0.07) / 0.14))
                        let smoothSide = side * side * (3.0 - 2.0 * side)
                        let foamLine = exp(-pow((u - barzakhCurve) / 0.022, 2.0)) * (0.45 + 0.55 * fineSand)
                        let leftSea = deepSapphireCurrent.mixed(with: farC, t: reef * 0.45)
                        let rightSea = turquoiseCurrent.mixed(with: glowC, t: 0.35 + fineSand * 0.25)
                        col = leftSea.mixed(with: rightSea, t: smoothSide)
                        col = col.mixed(with: RGBF(r: 0.98, g: 0.98, b: 0.99), t: min(0.65, foamLine * (isEffDark ? 0.34 : 0.54)))
                    } else {
                        let shoalDepth = min(1.0, max(0.0, reef * 0.72 + fineSand * 0.28))
                        col = deepSapphireCurrent.mixed(with: turquoiseCurrent, t: shoalDepth)
                        if shoalDepth > 0.58 {
                            col = col.mixed(with: sandbarGold, t: (shoalDepth - 0.58) * 1.15)
                        }
                    }

                    // Capillary wave Fresnel sky sheen
                    let spec = max(0.0, min(1.0, 0.24 + dWave * (u < sunX ? 1.0 : -1.0))) * (1.0 - abs(u - sunX) * 0.75)
                    col = col.mixed(with: glowC.mixed(with: RGBF(r: 1, g: 1, b: 1), t: 0.4), t: max(0.0, spec * (isEffDark ? 0.26 : 0.34)))

                    let idx = (py * w + px) * 4
                    pixels[idx + 0] = UInt8(max(0, min(255, Int((col.r * 255.0).rounded()))))
                    pixels[idx + 1] = UInt8(max(0, min(255, Int((col.g * 255.0).rounded()))))
                    pixels[idx + 2] = UInt8(max(0, min(255, Int((col.b * 255.0).rounded()))))
                    pixels[idx + 3] = 255
                }
            }
        } else {
            // Standard Horizon Landscape / Seascape / Cloud-Sea Per-Pixel 3D Normal-Mapped Synthesis
            let hasWaterPlane: Bool = {
                switch bp.archetype {
                case .openPelagicHorizon, .stormyOceanSwells, .coastalCapeAndFjord, .archipelagoMistySea, .silverRainNimbusLake, .windingRiverEstuary:
                    return true
                default:
                    return false
                }
            }()

            let tierCount: Int = {
                switch bp.archetype {
                case .openPelagicHorizon, .stormyOceanSwells:
                    return 0
                case .coastalCapeAndFjord, .archipelagoMistySea, .silverRainNimbusLake:
                    return 2
                case .windingRiverEstuary:
                    return 3
                case .troposphereCloudSea:
                    return 3
                default:
                    return max(3, min(4, bp.ridgeTiers + 1))
                }
            }()

            let waterLineY = Float(bp.horizonYFrac + (tierCount > 0 && hasWaterPlane ? 0.025 : 0.0)) * Float(h)
            var ridgeY = [[Float]](repeating: [Float](repeating: Float(h + 10), count: w), count: max(1, tierCount))
            var ridgeSlope = [[Float]](repeating: [Float](repeating: 0, count: w), count: max(1, tierCount))

            for t in 0..<tierCount {
                let tf = tierCount > 1 ? Double(t) / Double(tierCount - 1) : 0.0
                let baseFrac: Double = {
                    if bp.archetype == .windingRiverEstuary {
                        return Double(bp.horizonYFrac) + (t == 0 ? 0.01 : (t == 1 ? 0.16 : 0.29))
                    } else if hasWaterPlane {
                        return Double(bp.horizonYFrac) + Double(t) * 0.025
                    } else if bp.archetype == .troposphereCloudSea {
                        return Double(bp.horizonYFrac) + 0.03 + tf * (0.86 - Double(bp.horizonYFrac))
                    } else {
                        return Double(bp.horizonYFrac) + 0.03 + tf * (0.89 - Double(bp.horizonYFrac))
                    }
                }()

                let ampFrac: Double = {
                    switch bp.archetype {
                    case .sheerCanyonMonoliths: return 0.175 * (1.06 - tf * 0.30) * Double(bp.amplitudeScale)
                    case .foldedAlpineMassif:   return 0.150 * (1.06 - tf * 0.28) * Double(bp.amplitudeScale)
                    case .sculptedDesertErgs:   return 0.105 * (0.95 + 0.15 * sin(tf * .pi)) * Double(bp.amplitudeScale)
                    case .troposphereCloudSea:  return 0.072 * (1.0 + tf * 0.25) * Double(bp.amplitudeScale)
                    case .coastalCapeAndFjord, .archipelagoMistySea:
                        return (t == 0 ? 0.125 : 0.095) * Double(bp.amplitudeScale)
                    default:
                        return 0.105 * (1.04 - tf * 0.26) * Double(bp.amplitudeScale)
                    }
                }()

                let prof: SurahMacroSlopeProfile = {
                    if bp.archetype == .windingRiverEstuary {
                        return t == 0 ? .openBalanced : (t == 1 ? .leftCoastalEscarpment : .rightCommandingMassif)
                    } else if bp.archetype == .archipelagoMistySea {
                        return .staggeredIslands
                    } else if bp.archetype == .coastalCapeAndFjord {
                        return (bp.surahNumber + t) % 2 == 0 ? .leftCoastalEscarpment : .rightCommandingMassif
                    } else if t == 0 {
                        return bp.slopeProfile
                    } else if bp.archetype == .sculptedDesertErgs {
                        return t % 2 == 0 ? .diagonalAscending : .diagonalDescending
                    } else {
                        return t == tierCount - 1 && bp.archetype == .sheerCanyonMonoliths ? .twinFlankingHeights : .openBalanced
                    }
                }()

                let tierSeed = seed + Double(t) * 3.41
                for px in 0..<w {
                    let u = Double(px) / Double(w - 1)
                    let fbmH = (QuranHorizonOptics.fbmElevation(
                        u: u,
                        seed: tierSeed,
                        roughness: bp.archetype == .sculptedDesertErgs ? 0.20 : max(0.22, bp.roughness - tf * 0.10),
                        crease: bp.crease
                    ) + 1.0) * 0.5
                    let env = envelope(u: u, profile: prof, focalU: bp.focalU)
                    var pyVal = Float(Double(h) * (baseFrac - fbmH * env * ampFrac))
                    if hasWaterPlane && bp.archetype != .windingRiverEstuary && t > 0 {
                        // Island / cape submerges below waterLine outside coastal headlands
                        if env < 0.25 { pyVal = waterLineY + 6.0 }
                    }
                    if bp.archetype == .windingRiverEstuary && t >= 1 {
                        // Carve open serpentine river channel through the valley center!
                        let riverCenter = (t == 1) ? 0.62 : 0.34
                        let bankMask = max(0.0, min(1.0, (abs(u - riverCenter) - 0.14) / 0.18))
                        if bankMask <= 0.01 {
                            pyVal = Float(h + 12)
                        } else {
                            pyVal = Float(h) - (Float(h) - pyVal) * Float(bankMask)
                        }
                    }
                    ridgeY[t][px] = pyVal
                }
                for px in 0..<w {
                    let xm = max(0, px - 2)
                    let xp = min(w - 1, px + 2)
                    ridgeSlope[t][px] = (ridgeY[t][xp] - ridgeY[t][xm]) * 0.25
                }
            }

            for py in 0..<h {
                let fy = Float(py)
                let v = fy / Float(h)

                for px in 0..<w {
                    let u = Float(px) / Float(w)

                    // Determine frontmost solid terrain tier covering (px, py)
                    var hitTier = -1
                    if tierCount > 0 {
                        for t in stride(from: tierCount - 1, through: 0, by: -1) {
                            if bp.archetype == .windingRiverEstuary && t == 0 && fy >= waterLineY {
                                continue // Water plane sits in front of far horizon ridge 0, behind foreground riverbanks 1 & 2!
                            }
                            if hasWaterPlane && bp.archetype != .windingRiverEstuary && fy >= waterLineY {
                                continue // Foreground water plane sits in front of distant coastal headland / island!
                            }
                            if fy >= ridgeY[t][px] {
                                hitTier = t
                                break
                            }
                        }
                    }

                    if hitTier >= 0 {
                        let rTop = ridgeY[hitTier][px]
                        let distFromCrest = fy - rTop
                        let edgeAA = min(1.0, max(0.0, (distFromCrest + 0.75) / 1.35))
                        let tf = tierCount > 1 ? Float(hitTier) / Float(tierCount - 1) : 1.0
                        let depthScale: Float = 1.15 + tf * 1.85

                        // Sample material micro-relief and micro-slope derivatives from 256x256 precomputed atlas
                        let matU = u * depthScale + seedU + Float(hitTier) * 0.31
                        let matV = (distFromCrest / Float(h)) * (depthScale * 1.35) + seedV
                        let du: Float = 0.005

                        let m0: Float
                        let mX: Float
                        let mY: Float
                        switch bp.archetype {
                        case .sculptedDesertErgs:
                            m0 = sampleChannel(at.sandAndStrata, u: matU, v: matV * 1.4)
                            mX = sampleChannel(at.sandAndStrata, u: matU + du, v: matV * 1.4)
                            mY = sampleChannel(at.sandAndStrata, u: matU, v: matV * 1.4 + du)
                        case .foldedAlpineMassif, .sheerCanyonMonoliths, .coastalCapeAndFjord:
                            m0 = sampleChannel(at.rockCrag, u: matU * 1.25, v: matV * 1.15)
                            mX = sampleChannel(at.rockCrag, u: matU * 1.25 + du, v: matV * 1.15)
                            mY = sampleChannel(at.rockCrag, u: matU * 1.25, v: matV * 1.15 + du)
                        default:
                            m0 = sampleChannel(at.foliageAndCumulus, u: matU * 1.35, v: matV * 1.35)
                            mX = sampleChannel(at.foliageAndCumulus, u: matU * 1.35 + du, v: matV * 1.35)
                            mY = sampleChannel(at.foliageAndCumulus, u: matU * 1.35, v: matV * 1.35 + du)
                        }

                        // Macro 3D mountain spine slope + descending lateral erosion gully + micro bump normal
                        let macroSlope = ridgeSlope[hitTier][px] * 0.38
                        let gullyFreq: Float = bp.archetype == .sculptedDesertErgs ? 6.5 : 11.0
                        let gullyMeander = (m0 - 0.5) * 0.35
                        let gullySlope = cos((u * gullyFreq + gullyMeander + Float(hitTier) * 1.7) * .pi * 2.0) * (0.28 + 0.22 * tf)
                        let microGain: Float = (bp.archetype == .troposphereCloudSea) ? 3.2 : 6.5
                        let dMicroX = (mX - m0) * microGain
                        let dMicroY = (mY - m0) * microGain

                        var nx = -(macroSlope + gullySlope * min(1.0, distFromCrest / 22.0) + dMicroX)
                        var ny: Float = 0.58 - dMicroY * 0.45
                        var nz: Float = 0.82
                        let invN = 1.0 / max(0.001, sqrt(nx * nx + ny * ny + nz * nz))
                        nx *= invN; ny *= invN; nz *= invN

                        // Directional light vector from sunX / moonX
                        let lxRaw = (sunX - u) * 1.65 + (sunX >= 0.5 ? 0.34 : -0.34)
                        let lyRaw: Float = 0.46
                        let lzRaw: Float = 0.58
                        let invL = 1.0 / max(0.001, sqrt(lxRaw * lxRaw + lyRaw * lyRaw + lzRaw * lzRaw))
                        let ndotl = max(0.0, nx * lxRaw * invL + ny * lyRaw * invL + nz * lzRaw * invL)

                        // Biome-authentic material shading
                        let tierBase = farC.mixed(with: nearC, t: 0.25 + tf * 0.75)
                        let shadowTone = tierBase.scaled(isEffDark ? 0.54 : 0.64).mixed(with: skyMidC, t: 0.16)
                        let litTone = tierBase.mixed(with: glowC, t: isEffDark ? (0.42 - tf * 0.12) : (0.52 - tf * 0.14))

                        var shadeFactor = min(1.0, max(0.0, pow(ndotl, bp.archetype == .sculptedDesertErgs ? 0.75 : 1.05)))
                        if bp.archetype == .sculptedDesertErgs {
                            // Crisp Barchan dune slip-face shadow edge!
                            let slip = max(0.0, min(1.0, (ndotl - 0.34) / 0.12))
                            shadeFactor = slip * slip * (3.0 - 2.0 * slip) * (0.82 + 0.18 * m0)
                        }

                        var col = shadowTone.mixed(with: litTone, t: shadeFactor)

                        // Material micro-texture enrichment
                        switch bp.archetype {
                        case .sheerCanyonMonoliths:
                            let strata = sampleChannel(at.sandAndStrata, u: u * 0.8 + seedU, v: v * 3.6 + m0 * 0.08)
                            col = col.mixed(with: glowC, t: max(0.0, strata - 0.52) * 0.45 * (0.4 + 0.6 * shadeFactor))
                        case .foldedAlpineMassif:
                            let rockDetail = (m0 - 0.48) * 0.36
                            col = RGBF(r: min(1, max(0, col.r + rockDetail * 0.22)), g: min(1, max(0, col.g + rockDetail * 0.22)), b: min(1, max(0, col.b + rockDetail * 0.24)))
                            // High alpine limestone / frost crest dusting on sunward upper faces
                            if distFromCrest < 14.0 && m0 > 0.54 && shadeFactor > 0.42 {
                                let frost = (1.0 - distFromCrest / 14.0) * (m0 - 0.54) * 1.6 * shadeFactor
                                col = col.mixed(with: glowC.mixed(with: RGBF(r: 0.98, g: 0.98, b: 1.0), t: 0.55), t: min(0.58, frost))
                            }
                        case .troposphereCloudSea:
                            let billow = min(1.0, max(0.0, m0 * 0.85 + shadeFactor * 0.35))
                            let cloudTop = glowC.mixed(with: RGBF(r: 1, g: 1, b: 1), t: isEffDark ? 0.25 : 0.65)
                            let cloudBelly = farC.mixed(with: skyMidC, t: 0.45)
                            col = cloudBelly.mixed(with: cloudTop, t: billow * (1.0 - min(0.75, distFromCrest / 38.0)))
                        default:
                            // Lush botanical canopy / terraced hillside sun-dappled foliage micro-detail
                            let canopyStipple = (m0 - 0.46) * (0.24 + 0.22 * shadeFactor)
                            col = col.mixed(with: glowC, t: max(0.0, canopyStipple * 0.55))
                            if bp.archetype == .terracedHighlands {
                                let bench = sin((distFromCrest * 0.48 + m0 * 2.2))
                                if bench > 0.72 {
                                    col = col.mixed(with: glowC, t: (bench - 0.72) * 0.32 * shadeFactor)
                                }
                            }
                        }

                        // Grazing golden/lunar rim backscatter along ridge crest
                        if distFromCrest < 3.2 {
                            let rim = (1.0 - distFromCrest / 3.2) * (1.0 - abs(u - sunX) * 0.85)
                            col = col.mixed(with: glowC, t: max(0.0, rim * (isEffDark ? 0.44 : 0.56)))
                        }

                        // Beer-Lambert exponential aerial perspective & low-lying valley basin mist between tiers
                        let aerialHaze = (1.0 - tf) * Float(0.22 + bp.mistDensity * 0.45)
                        var valleyPool: Float = 0.0
                        if hitTier < tierCount - 1 {
                            let nextRidge = ridgeY[hitTier + 1][px]
                            if nextRidge > rTop + 4.0 {
                                let basinDepth = max(0.0, min(1.0, (fy - rTop) / max(8.0, nextRidge - rTop)))
                                valleyPool = pow(basinDepth, 1.5) * Float(bp.mistDensity) * (isEffDark ? 0.42 : 0.62)
                            }
                        }
                        col = col.mixed(with: mistC.mixed(with: glowC, t: 0.28), t: min(0.74, aerialHaze + valleyPool))

                        let finalAlpha: Float = (bp.archetype == .troposphereCloudSea)
                            ? min(1.0, edgeAA * min(1.0, (distFromCrest + 2.5) / 5.5))
                            : edgeAA
                        let aByte = UInt8(max(0, min(255, Int((finalAlpha * 255.0).rounded()))))
                        let af = Float(aByte) / 255.0
                        let idx = (py * w + px) * 4
                        pixels[idx + 0] = UInt8(max(0, min(255, Int((min(1, max(0, col.r)) * af * 255.0).rounded()))))
                        pixels[idx + 1] = UInt8(max(0, min(255, Int((min(1, max(0, col.g)) * af * 255.0).rounded()))))
                        pixels[idx + 2] = UInt8(max(0, min(255, Int((min(1, max(0, col.b)) * af * 255.0).rounded()))))
                        pixels[idx + 3] = aByte

                    } else if hasWaterPlane && fy >= waterLineY - 0.8 {
                        // Per-Pixel Perspective Fresnel Water Surface with Mirrored 3D Mountain Reflections & Capillary Wave Normals!
                        let waterDepth = max(0.0, (fy - waterLineY) / max(1.0, Float(h) - waterLineY))
                        let waterEdgeAA = min(1.0, max(0.0, (fy - waterLineY + 0.8) / 1.4))
                        let perspZ = 1.0 / (0.14 + waterDepth * 1.15)
                        let swellGain: Float = (bp.archetype == .stormyOceanSwells) ? 1.85 : 1.0

                        let wU = (u - 0.5) * perspZ * 0.65 + 0.5 + seedU
                        let wV = perspZ * 0.42 + seedV
                        let wC = sampleChannel(at.waterWave, u: wU, v: wV)
                        let wR = sampleChannel(at.waterWave, u: wU + 0.008, v: wV)
                        let wD = sampleChannel(at.waterWave, u: wU, v: wV + 0.008)
                        let dWx = (wR - wC) * 7.5 * swellGain
                        let dWy = (wD - wC) * 7.5 * swellGain

                        // Upside-down mirror lookup against distant coastal/island ridge 0!
                        let mirrorY = waterLineY - (fy - waterLineY) * 0.82 + dWy * 5.5
                        let mirrorX = min(w - 1, max(0, px + Int((dWx * 9.0).rounded())))
                        let reflectsMountain = (tierCount > 0 && mirrorY >= ridgeY[0][mirrorX] && ridgeY[0][mirrorX] < waterLineY)

                        let skyRefl = glowC.mixed(with: skyMidC, t: min(1.0, waterDepth * 0.85))
                        let mtnRefl = farC.scaled(isEffDark ? 0.58 : 0.72).mixed(with: mistC, t: 0.22)
                        let reflectedCol = reflectsMountain ? mtnRefl.mixed(with: skyRefl, t: 0.28) : skyRefl

                        let deepWater = nearC.mixed(with: mistC, t: (1.0 - waterDepth) * 0.42)
                        // Grazing Schlick Fresnel: high mirror reflection near horizon, deeper water body color in foreground
                        let fresnel = min(0.92, max(0.18, 0.22 + 0.68 * pow(1.0 - waterDepth * 0.72, 2.2) + dWy * 0.14))
                        var col = deepWater.mixed(with: reflectedCol, t: fresnel)

                        // Subsurface sun/moon light column glow in water
                        let sunDistX = abs(u + dWx * 0.04 - sunX)
                        let columnGlow = exp(-pow(sunDistX / (0.10 + waterDepth * 0.16), 2.0)) * (1.0 - waterDepth * 0.35)
                        col = col.mixed(with: glowC, t: columnGlow * (isEffDark ? 0.36 : 0.44))

                        let aByte = UInt8(max(0, min(255, Int((waterEdgeAA * 255.0).rounded()))))
                        let af = Float(aByte) / 255.0
                        let idx = (py * w + px) * 4
                        pixels[idx + 0] = UInt8(max(0, min(255, Int((min(1, max(0, col.r)) * af * 255.0).rounded()))))
                        pixels[idx + 1] = UInt8(max(0, min(255, Int((min(1, max(0, col.g)) * af * 255.0).rounded()))))
                        pixels[idx + 2] = UInt8(max(0, min(255, Int((min(1, max(0, col.b)) * af * 255.0).rounded()))))
                        pixels[idx + 3] = aByte
                    }
                }
            }
        }

        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cg = CGImage(
                  width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else { return nil }

        lock.lock()
        if landscapeCache.count > 24 {
            landscapeCache.removeAll(keepingCapacity: true)
        }
        landscapeCache[sigKey] = cg
        lock.unlock()
        return cg
    }
}

// MARK: - Unified Static-GPU Perceptual Mesh Preview for All 11 App Themes (Theme Atelier & Settings — Zero Procedural Vector Clip-Art!)

struct QuranThemeHorizonPreview: View {
    let edition: QuranAppTheme
    let isDark: Bool
    var compact: Bool = false
    var fullScreenBackdrop: Bool = false

    var body: some View {
        let rt = edition.previewTokens(isDark: isDark)

        let palette: (topL: Color, topR: Color, midL: Color, center: Color, midR: Color, botL: Color, botC: Color, botR: Color) = {
            switch edition {
            case .ivory:
                return isDark
                    ? (Color(red: 0.12, green: 0.15, blue: 0.25), Color(red: 0.22, green: 0.26, blue: 0.40),
                       Color(red: 0.16, green: 0.20, blue: 0.32), Color(red: 0.31, green: 0.30, blue: 0.42), Color(red: 0.26, green: 0.26, blue: 0.36),
                       Color(red: 0.14, green: 0.15, blue: 0.23), Color(red: 0.34, green: 0.29, blue: 0.26), Color(red: 0.16, green: 0.17, blue: 0.24))
                    : (Color(red: 0.97, green: 0.96, blue: 0.93), Color(red: 0.93, green: 0.93, blue: 0.91),
                       Color(red: 0.96, green: 0.94, blue: 0.89), Color(red: 0.99, green: 0.97, blue: 0.92), Color(red: 0.94, green: 0.92, blue: 0.87),
                       Color(red: 0.90, green: 0.87, blue: 0.80), Color(red: 0.93, green: 0.88, blue: 0.79), Color(red: 0.89, green: 0.86, blue: 0.80))
            case .linen:
                return isDark
                    ? (Color(red: 0.18, green: 0.13, blue: 0.12), Color(red: 0.24, green: 0.17, blue: 0.14),
                       Color(red: 0.26, green: 0.18, blue: 0.14), Color(red: 0.40, green: 0.26, blue: 0.19), Color(red: 0.31, green: 0.20, blue: 0.16),
                       Color(red: 0.17, green: 0.12, blue: 0.11), Color(red: 0.36, green: 0.23, blue: 0.16), Color(red: 0.18, green: 0.13, blue: 0.11))
                    : (Color(red: 0.96, green: 0.93, blue: 0.89), Color(red: 0.95, green: 0.90, blue: 0.85),
                       Color(red: 0.94, green: 0.87, blue: 0.80), Color(red: 0.98, green: 0.93, blue: 0.88), Color(red: 0.94, green: 0.88, blue: 0.82),
                       Color(red: 0.88, green: 0.80, blue: 0.72), Color(red: 0.92, green: 0.83, blue: 0.75), Color(red: 0.87, green: 0.79, blue: 0.72))
            case .ink:
                return isDark
                    ? (Color(red: 0.11, green: 0.13, blue: 0.18), Color(red: 0.20, green: 0.23, blue: 0.31),
                       Color(red: 0.15, green: 0.18, blue: 0.25), Color(red: 0.27, green: 0.30, blue: 0.39), Color(red: 0.21, green: 0.24, blue: 0.32),
                       Color(red: 0.11, green: 0.13, blue: 0.18), Color(red: 0.21, green: 0.23, blue: 0.30), Color(red: 0.12, green: 0.14, blue: 0.20))
                    : (Color(white: 0.97), Color(white: 0.94),
                       Color(white: 0.95), Color(white: 0.99), Color(white: 0.92),
                       Color(white: 0.88), Color(white: 0.91), Color(white: 0.87))
            case .madinah:
                return isDark
                    ? (Color(red: 0.09, green: 0.19, blue: 0.15), Color(red: 0.19, green: 0.33, blue: 0.26),
                       Color(red: 0.13, green: 0.26, blue: 0.21), Color(red: 0.24, green: 0.39, blue: 0.29), Color(red: 0.34, green: 0.38, blue: 0.25),
                       Color(red: 0.10, green: 0.19, blue: 0.15), Color(red: 0.36, green: 0.33, blue: 0.20), Color(red: 0.11, green: 0.21, blue: 0.16))
                    : (Color(red: 0.91, green: 0.94, blue: 0.90), Color(red: 0.93, green: 0.93, blue: 0.85),
                       Color(red: 0.86, green: 0.92, blue: 0.86), Color(red: 0.96, green: 0.96, blue: 0.90), Color(red: 0.96, green: 0.90, blue: 0.76),
                       Color(red: 0.77, green: 0.86, blue: 0.79), Color(red: 0.92, green: 0.85, blue: 0.69), Color(red: 0.81, green: 0.86, blue: 0.78))
            case .fuchsia:
                return isDark
                    ? (Color(red: 0.11, green: 0.03, blue: 0.09), Color(red: 0.34, green: 0.06, blue: 0.25),
                       Color(red: 0.22, green: 0.05, blue: 0.17), Color(red: 0.54, green: 0.08, blue: 0.38), Color(red: 0.46, green: 0.13, blue: 0.32),
                       Color(red: 0.10, green: 0.03, blue: 0.08), Color(red: 0.40, green: 0.08, blue: 0.29), Color(red: 0.18, green: 0.04, blue: 0.14))
                    : (Color(red: 0.99, green: 0.91, blue: 0.96), Color(red: 0.98, green: 0.85, blue: 0.92),
                       Color(red: 0.97, green: 0.80, blue: 0.90), Color(red: 1.00, green: 0.94, blue: 0.98), Color(red: 0.97, green: 0.76, blue: 0.86),
                       Color(red: 0.93, green: 0.48, blue: 0.77), Color(red: 0.95, green: 0.62, blue: 0.80), Color(red: 0.91, green: 0.52, blue: 0.76))
            case .crimson:
                return isDark
                    ? (Color(red: 0.12, green: 0.03, blue: 0.06), Color(red: 0.34, green: 0.06, blue: 0.14),
                       Color(red: 0.22, green: 0.05, blue: 0.10), Color(red: 0.52, green: 0.09, blue: 0.20), Color(red: 0.45, green: 0.15, blue: 0.18),
                       Color(red: 0.11, green: 0.03, blue: 0.05), Color(red: 0.40, green: 0.09, blue: 0.16), Color(red: 0.18, green: 0.04, blue: 0.08))
                    : (Color(red: 0.99, green: 0.92, blue: 0.94), Color(red: 0.98, green: 0.87, blue: 0.89),
                       Color(red: 0.97, green: 0.82, blue: 0.86), Color(red: 1.00, green: 0.95, blue: 0.96), Color(red: 0.97, green: 0.79, blue: 0.78),
                       Color(red: 0.89, green: 0.44, blue: 0.55), Color(red: 0.94, green: 0.60, blue: 0.63), Color(red: 0.88, green: 0.48, blue: 0.56))
            case .cobalt:
                return isDark
                    ? (Color(red: 0.03, green: 0.06, blue: 0.18), Color(red: 0.08, green: 0.19, blue: 0.48),
                       Color(red: 0.05, green: 0.13, blue: 0.34), Color(red: 0.12, green: 0.29, blue: 0.68), Color(red: 0.16, green: 0.34, blue: 0.64),
                       Color(red: 0.03, green: 0.06, blue: 0.16), Color(red: 0.10, green: 0.24, blue: 0.56), Color(red: 0.05, green: 0.11, blue: 0.28))
                    : (Color(red: 0.90, green: 0.93, blue: 1.00), Color(red: 0.85, green: 0.90, blue: 0.99),
                       Color(red: 0.81, green: 0.88, blue: 0.99), Color(red: 0.95, green: 0.97, blue: 1.00), Color(red: 0.83, green: 0.89, blue: 0.98),
                       Color(red: 0.46, green: 0.63, blue: 0.96), Color(red: 0.62, green: 0.75, blue: 0.97), Color(red: 0.52, green: 0.67, blue: 0.95))
            case .violet:
                return isDark
                    ? (Color(red: 0.08, green: 0.04, blue: 0.17), Color(red: 0.23, green: 0.09, blue: 0.46),
                       Color(red: 0.15, green: 0.06, blue: 0.32), Color(red: 0.35, green: 0.15, blue: 0.66), Color(red: 0.40, green: 0.18, blue: 0.56),
                       Color(red: 0.07, green: 0.03, blue: 0.15), Color(red: 0.28, green: 0.12, blue: 0.54), Color(red: 0.13, green: 0.06, blue: 0.26))
                    : (Color(red: 0.93, green: 0.91, blue: 1.00), Color(red: 0.91, green: 0.87, blue: 0.99),
                       Color(red: 0.87, green: 0.82, blue: 0.98), Color(red: 0.97, green: 0.95, blue: 1.00), Color(red: 0.92, green: 0.83, blue: 0.96),
                       Color(red: 0.68, green: 0.54, blue: 0.94), Color(red: 0.80, green: 0.67, blue: 0.95), Color(red: 0.71, green: 0.58, blue: 0.93))
            case .mist:
                return isDark
                    ? (Color(red: 0.09, green: 0.17, blue: 0.30), Color(red: 0.19, green: 0.34, blue: 0.52),
                       Color(red: 0.13, green: 0.26, blue: 0.43), Color(red: 0.24, green: 0.44, blue: 0.64), Color(red: 0.30, green: 0.48, blue: 0.66),
                       Color(red: 0.10, green: 0.19, blue: 0.34), Color(red: 0.24, green: 0.39, blue: 0.56), Color(red: 0.12, green: 0.22, blue: 0.37))
                    : (Color(red: 0.83, green: 0.90, blue: 0.97), Color(red: 0.88, green: 0.93, blue: 0.98),
                       Color(red: 0.80, green: 0.88, blue: 0.96), Color(red: 0.95, green: 0.97, blue: 0.99), Color(red: 0.90, green: 0.93, blue: 0.96),
                       Color(red: 0.71, green: 0.82, blue: 0.92), Color(red: 0.89, green: 0.90, blue: 0.88), Color(red: 0.76, green: 0.85, blue: 0.93))
            case .sage:
                return isDark
                    ? (Color(red: 0.10, green: 0.19, blue: 0.16), Color(red: 0.20, green: 0.34, blue: 0.28),
                       Color(red: 0.15, green: 0.27, blue: 0.22), Color(red: 0.26, green: 0.43, blue: 0.34), Color(red: 0.30, green: 0.42, blue: 0.33),
                       Color(red: 0.10, green: 0.19, blue: 0.16), Color(red: 0.24, green: 0.35, blue: 0.28), Color(red: 0.12, green: 0.21, blue: 0.17))
                    : (Color(red: 0.84, green: 0.91, blue: 0.87), Color(red: 0.89, green: 0.93, blue: 0.89),
                       Color(red: 0.81, green: 0.89, blue: 0.84), Color(red: 0.95, green: 0.97, blue: 0.93), Color(red: 0.91, green: 0.93, blue: 0.86),
                       Color(red: 0.72, green: 0.82, blue: 0.76), Color(red: 0.88, green: 0.89, blue: 0.80), Color(red: 0.76, green: 0.84, blue: 0.78))
            case .dusk:
                return isDark
                    ? (Color(red: 0.14, green: 0.12, blue: 0.27), Color(red: 0.27, green: 0.21, blue: 0.45),
                       Color(red: 0.20, green: 0.17, blue: 0.36), Color(red: 0.37, green: 0.27, blue: 0.52), Color(red: 0.46, green: 0.30, blue: 0.45),
                       Color(red: 0.15, green: 0.13, blue: 0.26), Color(red: 0.38, green: 0.26, blue: 0.37), Color(red: 0.17, green: 0.14, blue: 0.28))
                    : (Color(red: 0.86, green: 0.84, blue: 0.95), Color(red: 0.91, green: 0.87, blue: 0.94),
                       Color(red: 0.83, green: 0.81, blue: 0.92), Color(red: 0.95, green: 0.91, blue: 0.96), Color(red: 0.96, green: 0.85, blue: 0.82),
                       Color(red: 0.75, green: 0.73, blue: 0.85), Color(red: 0.93, green: 0.80, blue: 0.75), Color(red: 0.80, green: 0.76, blue: 0.86))
            case .dune:
                return isDark
                    ? (Color(red: 0.18, green: 0.13, blue: 0.13), Color(red: 0.34, green: 0.23, blue: 0.17),
                       Color(red: 0.26, green: 0.18, blue: 0.15), Color(red: 0.46, green: 0.30, blue: 0.19), Color(red: 0.53, green: 0.34, blue: 0.20),
                       Color(red: 0.17, green: 0.12, blue: 0.11), Color(red: 0.40, green: 0.25, blue: 0.16), Color(red: 0.19, green: 0.13, blue: 0.12))
                    : (Color(red: 0.94, green: 0.90, blue: 0.82), Color(red: 0.96, green: 0.89, blue: 0.78),
                       Color(red: 0.92, green: 0.84, blue: 0.72), Color(red: 0.98, green: 0.93, blue: 0.84), Color(red: 0.98, green: 0.83, blue: 0.61),
                       Color(red: 0.83, green: 0.71, blue: 0.56), Color(red: 0.94, green: 0.77, blue: 0.53), Color(red: 0.86, green: 0.74, blue: 0.58))
            case .jumuah:
                return isDark
                    ? (Color(red: 0.020, green: 0.078, blue: 0.059), Color(red: 0.071, green: 0.216, blue: 0.161),
                       Color(red: 0.031, green: 0.118, blue: 0.090), Color(red: 0.075, green: 0.243, blue: 0.180), Color(red: 0.165, green: 0.267, blue: 0.173),
                       Color(red: 0.016, green: 0.067, blue: 0.051), Color(red: 0.047, green: 0.157, blue: 0.118), Color(red: 0.027, green: 0.098, blue: 0.075))
                    : (Color(red: 0.918, green: 0.965, blue: 0.933), Color(red: 0.973, green: 0.953, blue: 0.871),
                       Color(red: 0.902, green: 0.957, blue: 0.922), Color(red: 0.984, green: 0.992, blue: 0.969), Color(red: 0.976, green: 0.925, blue: 0.784),
                       Color(red: 0.847, green: 0.925, blue: 0.878), Color(red: 0.945, green: 0.906, blue: 0.780), Color(red: 0.882, green: 0.925, blue: 0.867))
            case .ramadan:
                return isDark
                    ? (Color(red: 0.020, green: 0.039, blue: 0.114), Color(red: 0.067, green: 0.133, blue: 0.310),
                       Color(red: 0.035, green: 0.075, blue: 0.188), Color(red: 0.086, green: 0.173, blue: 0.380), Color(red: 0.176, green: 0.216, blue: 0.353),
                       Color(red: 0.020, green: 0.039, blue: 0.106), Color(red: 0.047, green: 0.098, blue: 0.235), Color(red: 0.031, green: 0.063, blue: 0.157))
                    : (Color(red: 0.957, green: 0.922, blue: 0.843), Color(red: 0.961, green: 0.906, blue: 0.788),
                       Color(red: 0.969, green: 0.937, blue: 0.867), Color(red: 0.992, green: 0.969, blue: 0.914), Color(red: 0.969, green: 0.886, blue: 0.725),
                       Color(red: 0.929, green: 0.871, blue: 0.757), Color(red: 0.945, green: 0.859, blue: 0.710), Color(red: 0.922, green: 0.851, blue: 0.725))
            case .eid:
                return isDark
                    ? (Color(red: 0.090, green: 0.024, blue: 0.055), Color(red: 0.216, green: 0.063, blue: 0.129),
                       Color(red: 0.137, green: 0.039, blue: 0.082), Color(red: 0.255, green: 0.078, blue: 0.153), Color(red: 0.298, green: 0.122, blue: 0.165),
                       Color(red: 0.082, green: 0.020, blue: 0.051), Color(red: 0.165, green: 0.047, blue: 0.098), Color(red: 0.110, green: 0.031, blue: 0.067))
                    : (Color(red: 0.980, green: 0.941, blue: 0.929), Color(red: 0.984, green: 0.937, blue: 0.898),
                       Color(red: 0.976, green: 0.933, blue: 0.922), Color(red: 0.996, green: 0.980, blue: 0.973), Color(red: 0.976, green: 0.902, blue: 0.847),
                       Color(red: 0.945, green: 0.875, blue: 0.855), Color(red: 0.961, green: 0.882, blue: 0.831), Color(red: 0.937, green: 0.863, blue: 0.839))
            }
        }()

        ZStack {
            MeshGradient(
                width: 3,
                height: 3,
                points: [
                    SIMD2<Float>(0.0, 0.0), SIMD2<Float>(0.52, 0.0), SIMD2<Float>(1.0, 0.0),
                    SIMD2<Float>(0.0, 0.48), SIMD2<Float>(0.58, 0.44), SIMD2<Float>(1.0, 0.50),
                    SIMD2<Float>(0.0, 1.0), SIMD2<Float>(0.54, 1.0), SIMD2<Float>(1.0, 1.0)
                ],
                colors: [
                    palette.topL, rt.canvas, palette.topR,
                    palette.midL, palette.center, palette.midR,
                    palette.botL, palette.botC, palette.botR
                ],
                smoothsColors: true,
                colorSpace: .perceptual
            )

            if edition == .ramadan || edition == .jumuah || edition == .eid {
                QuranSpecialThemeCornerTazhibOverlay(
                    edition: edition,
                    isDark: isDark,
                    intensity: compact ? 0.92 : 0.98,
                    compact: !fullScreenBackdrop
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
