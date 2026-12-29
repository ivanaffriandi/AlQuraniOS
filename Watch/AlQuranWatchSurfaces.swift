import SwiftUI
import CoreGraphics

// MARK: - Authentic Per-Pixel 3D Normal-Mapped Selenographic Moon & watchOS 26 Liquid Glass Surfaces

enum WatchArabicNumerals {
    private static let digits: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]

    static func string(_ value: Int) -> String {
        String(max(0, value)).map { ch -> Character in
            guard let ascii = ch.asciiValue, ascii >= 48, ascii <= 57 else { return ch }
            return digits[Int(ascii - 48)]
        }.reduce(into: "") { $0.append($1) }
    }

    static func medallion(_ ayahNumber: Int) -> String {
        " ﴿\(string(ayahNumber))﴾"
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

    static func moonImage(illumination rawIllum: Double, isWaxing: Bool) -> CGImage? {
        let clamped = min(1.0, max(0.05, rawIllum))
        let bucket = Int((clamped * 28.0).rounded()) * 2 + (isWaxing ? 1 : 0)

        lock.lock()
        if let existing = cache[bucket] {
            lock.unlock()
            return existing
        }
        lock.unlock()

        let dim = 112
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)
        let r = Double(dim) * 0.5
        let phaseAngle = acos(1.0 - 2.0 * clamped) // 0 = new, pi = full
        let sunX = (isWaxing ? 1.0 : -1.0) * sin(phaseAngle)
        let sunY = -0.14
        let sunZ = -cos(phaseAngle)
        let sunLen = sqrt(sunX * sunX + sunY * sunY + sunZ * sunZ)
        let lx = sunX / sunLen
        let ly = sunY / sunLen
        let lz = sunZ / sunLen

        // Real selenographic Maria basins (normalized sphere projection)
        let mariaCenters: [(x: Double, y: Double, rad: Double, depth: Double)] = [
            (-0.22, -0.18, 0.34, 0.34), // Oceanus Procellarum / Mare Imbrium
            (0.16, -0.06, 0.24, 0.32),  // Mare Serenitatis / Tranquillitatis
            (0.32, 0.04, 0.16, 0.28),   // Mare Crisium
            (-0.14, 0.22, 0.22, 0.25),  // Mare Nubium
            (0.20, 0.20, 0.17, 0.22)    // Mare Fecunditatis
        ]

        for py in 0..<dim {
            let ny = (Double(py) + 0.5 - r) / (r - 1.0)
            for px in 0..<dim {
                let nx = (Double(px) + 0.5 - r) / (r - 1.0)
                let d2 = nx * nx + ny * ny
                guard d2 <= 1.0 else { continue }

                let nz = sqrt(max(0.0, 1.0 - d2))
                let edgeAA = min(1.0, (1.0 - sqrt(d2)) * 26.0)

                // Spherical UV for lunar surface synthesis
                let u = atan2(nx, nz) * 2.2 + 3.4
                let v = asin(max(-1.0, min(1.0, ny))) * 2.2 + 3.4
                let highland = fbm(u * 1.8, v * 1.8)
                let microCrater = fbm(u * 6.4 + 9.1, v * 6.4 + 4.7)

                var mariaMask = 0.0
                for m in mariaCenters {
                    let md2 = (nx - m.x) * (nx - m.x) + (ny - m.y) * (ny - m.y)
                    let falloff = max(0.0, 1.0 - md2 / (m.rad * m.rad))
                    mariaMask += falloff * falloff * m.depth
                }
                mariaMask = min(0.46, mariaMask * (0.72 + 0.52 * highland))

                // Subtle surface normal perturbation for craters & highlands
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

                let baseAlbedo = max(0.30, 0.88 - mariaMask + (highland - 0.5) * 0.18 + (microCrater - 0.5) * 0.11)
                // Subtle Oren-Nayar limb brightness characteristic of lunar regolith + soft earthshine on night side
                let limbLift = 0.86 + 0.18 * (1.0 - nz)
                let litRadiance = baseAlbedo * (0.16 + 0.88 * lambert) * limbLift
                let earthshine = baseAlbedo * 0.115 * (0.65 + 0.35 * nz)
                let lum = earthshine * (1.0 - terminator) + litRadiance * terminator

                let red = min(1.0, lum * (terminator > 0.2 ? 1.015 : 0.84))
                let green = min(1.0, lum * (terminator > 0.2 ? 0.995 : 0.89))
                let blue = min(1.0, lum * (terminator > 0.2 ? 0.945 : 1.02))

                let idx = (py * dim + px) * 4
                let a = edgeAA
                pixels[idx] = UInt8(min(255.0, max(0.0, red * a * 255.0)))
                pixels[idx + 1] = UInt8(min(255.0, max(0.0, green * a * 255.0)))
                pixels[idx + 2] = UInt8(min(255.0, max(0.0, blue * a * 255.0)))
                pixels[idx + 3] = UInt8(min(255.0, max(0.0, a * 255.0)))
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
        cache[bucket] = cgImg
        lock.unlock()
        return cgImg
    }
}

struct WatchSelenographicMoonView: View {
    let hijriDay: Int
    var diameter: CGFloat = 26

    private var illumination: Double {
        let phase = Double(max(1, min(30, hijriDay)) - 1) / 29.53
        return max(0.07, 0.5 * (1.0 - cos(2.0 * .pi * phase)))
    }

    var body: some View {
        let waxing = hijriDay <= 15
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 1.0, green: 0.96, blue: 0.84).opacity(0.24),
                            .clear
                        ],
                        center: .center,
                        startRadius: diameter * 0.2,
                        endRadius: diameter * 0.82
                    )
                )
                .frame(width: diameter * 1.45, height: diameter * 1.45)

            if let cg = WatchSelenographicRasterCache.moonImage(illumination: illumination, isWaxing: waxing) {
                Image(decorative: cg, scale: 2.0)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: diameter, height: diameter)
            } else {
                Circle()
                    .fill(Color(white: 0.85))
                    .frame(width: diameter, height: diameter)
            }
        }
        .frame(width: diameter, height: diameter)
    }
}

// MARK: - True OLED Bezel-Melting Astronomical Sky Horizon Backdrop

struct WatchAtmosphericBackdrop: View {
    let activePrayer: PrayerKind

    private var zenithTint: Color {
        switch activePrayer {
        case .fajr:
            return Color(red: 0.16, green: 0.24, blue: 0.48)
        case .sunrise:
            return Color(red: 0.42, green: 0.26, blue: 0.24)
        case .dhuhr:
            return Color(red: 0.10, green: 0.28, blue: 0.46)
        case .asr:
            return Color(red: 0.18, green: 0.30, blue: 0.42)
        case .maghrib:
            return Color(red: 0.42, green: 0.20, blue: 0.28)
        case .isha:
            return Color(red: 0.08, green: 0.12, blue: 0.26)
        }
    }

    private var horizonAccent: Color {
        switch activePrayer {
        case .fajr, .sunrise:
            return Color(red: 0.88, green: 0.64, blue: 0.34)
        case .dhuhr:
            return Color(red: 0.32, green: 0.68, blue: 0.88)
        case .asr:
            return Color(red: 0.86, green: 0.68, blue: 0.38)
        case .maghrib:
            return Color(red: 0.90, green: 0.48, blue: 0.34)
        case .isha:
            return Color(red: 0.34, green: 0.48, blue: 0.84)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let w = max(120, geo.size.width)
            let h = max(120, geo.size.height)

            ZStack {
                Color.black

                RadialGradient(
                    colors: [
                        zenithTint.opacity(0.68),
                        zenithTint.opacity(0.22),
                        Color.black
                    ],
                    center: UnitPoint(x: 0.50, y: 0.08),
                    startRadius: 4,
                    endRadius: max(w, h) * 0.78
                )

                RadialGradient(
                    colors: [
                        horizonAccent.opacity(0.18),
                        .clear
                    ],
                    center: UnitPoint(x: 0.80, y: 0.18),
                    startRadius: 2,
                    endRadius: w * 0.62
                )
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - watchOS 26 Native Liquid Glass & Translucent Obsidian Primitives

extension View {
    @ViewBuilder
    func watchGlassCard(cornerRadius: CGFloat = 16) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        #if compiler(>=6.2)
        if #available(watchOS 26.0, *) {
            self.glassEffect(.regular, in: shape)
        } else {
            self
                .background(Color.white.opacity(0.085), in: shape)
                .overlay(
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.22), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.75
                    )
                )
        }
        #else
        self
            .background(Color.white.opacity(0.085), in: shape)
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.22), Color.white.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.75
                )
            )
        #endif
    }

    @ViewBuilder
    func watchGlassCapsule(prominentTint: Color? = nil) -> some View {
        #if compiler(>=6.2)
        if #available(watchOS 26.0, *) {
            if let prominentTint {
                self.glassEffect(.regular.tint(prominentTint), in: .capsule)
            } else {
                self.glassEffect(.regular, in: .capsule)
            }
        } else {
            self
                .background(
                    (prominentTint?.opacity(0.24) ?? Color.white.opacity(0.10)),
                    in: Capsule(style: .continuous)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(
                            (prominentTint?.opacity(0.45) ?? Color.white.opacity(0.20)),
                            lineWidth: 0.75
                        )
                )
        }
        #else
        self
            .background(
                (prominentTint?.opacity(0.24) ?? Color.white.opacity(0.10)),
                in: Capsule(style: .continuous)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(
                        (prominentTint?.opacity(0.45) ?? Color.white.opacity(0.20)),
                        lineWidth: 0.75
                    )
            )
        #endif
    }

    @ViewBuilder
    func watchGlassOrb() -> some View {
        #if compiler(>=6.2)
        if #available(watchOS 26.0, *) {
            self.glassEffect(.regular, in: .circle)
        } else {
            self
                .background(Color.white.opacity(0.11), in: Circle())
                .overlay(
                    Circle()
                        .strokeBorder(Color.white.opacity(0.20), lineWidth: 0.75)
                )
        }
        #else
        self
            .background(Color.white.opacity(0.11), in: Circle())
            .overlay(
                Circle()
                    .strokeBorder(Color.white.opacity(0.20), lineWidth: 0.75)
            )
        #endif
    }
}
