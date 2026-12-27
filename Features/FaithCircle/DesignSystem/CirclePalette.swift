import SwiftUI

// MARK: - Strict Editorial Color-Block Palette (Zero Muddy Drop Shadows, Zero Icy Blue)

enum CirclePalette {
    // Primary Exact Color-Block Hex Tokens
    /// `#FAF7E8` — Warm butter-cream main background & light editorial blocks
    static let creamCanvas = Color(red: 250.0 / 255.0, green: 247.0 / 255.0, blue: 232.0 / 255.0)
    /// `#F3EED9` — Warm sand capsule & inset surface tint on creamCanvas
    static let warmSand    = Color(red: 243.0 / 255.0, green: 238.0 / 255.0, blue: 217.0 / 255.0)
    /// `#E5DEC3` — Crisp warm hairline / dashed border on creamCanvas
    static let sandStroke  = Color(red: 229.0 / 255.0, green: 222.0 / 255.0, blue: 195.0 / 255.0)

    /// `#2E7D6F` — Rich botanical teal for hero member blocks & inner Khatam dome
    static let deepTeal       = Color(red: 46.0 / 255.0, green: 125.0 / 255.0, blue: 111.0 / 255.0)
    /// `#24665A` — Flat tonal botanical shade for organic background petals & track base
    static let deepTealShade  = Color(red: 36.0 / 255.0, green: 102.0 / 255.0, blue: 90.0 / 255.0)
    /// `#38897A` — Flat tonal stripe & secondary pill fill inside deepTeal blocks
    static let deepTealStripe = Color(red: 56.0 / 255.0, green: 137.0 / 255.0, blue: 122.0 / 255.0)
    /// `#489889` — Flat soft mint-teal for inactive pill toggles & dome ticks
    static let deepTealSoft   = Color(red: 72.0 / 255.0, green: 152.0 / 255.0, blue: 137.0 / 255.0)

    /// `#EB6A7A` — Warm playful coral-rose for highlights, Shared Ayah & prayer blocks
    static let coralRose  = Color(red: 235.0 / 255.0, green: 106.0 / 255.0, blue: 122.0 / 255.0)
    /// `#D85767` — Flat tonal darker coral for circular icon badges on coralRose
    static let coralShade = Color(red: 216.0 / 255.0, green: 87.0 / 255.0, blue: 103.0 / 255.0)

    /// `#F2B44B` — Warm golden mustard amber for Khatam outer dome, streaks & split-pills
    static let mustardGold  = Color(red: 242.0 / 255.0, green: 180.0 / 255.0, blue: 75.0 / 255.0)
    /// `#DF9E33` — Flat tonal darker mustard for circular dome medallions & radial ticks
    static let mustardShade = Color(red: 223.0 / 255.0, green: 158.0 / 255.0, blue: 51.0 / 255.0)

    /// `#DCECE5` — Soft pastel mint for vertical stat capsules & crest icon circles
    static let mintSoft  = Color(red: 220.0 / 255.0, green: 236.0 / 255.0, blue: 229.0 / 255.0)
    /// `#FADCE0` — Soft pastel blush for vertical stat capsules & tilted sticker tags
    static let blushSoft = Color(red: 250.0 / 255.0, green: 220.0 / 255.0, blue: 224.0 / 255.0)

    /// `#171717` — High-contrast ink black for oversized numbers, crisp text & primary pills
    static let inkBlack = Color(red: 23.0 / 255.0, green: 23.0 / 255.0, blue: 23.0 / 255.0)
    /// `#5C584E` — Warm editorial charcoal-olive for subtitles on creamCanvas (zero cold gray)
    static let inkMuted = Color(red: 92.0 / 255.0, green: 88.0 / 255.0, blue: 78.0 / 255.0)

    // Nocturnal Botanical Canvas Pairings (Harmonizes status bar & floating tab bar in Dark Mode while keeping all color blocks vibrant)
    /// `#13201D` — Deep flat botanical obsidian-teal outer canvas for Dark Mode
    static let nocturnalCanvas = Color(red: 19.0 / 255.0, green: 32.0 / 255.0, blue: 29.0 / 255.0)
    /// `#1C2E2A` — Flat tonal nocturnal capsule surface for Dark Mode
    static let nocturnalSurface = Color(red: 28.0 / 255.0, green: 46.0 / 255.0, blue: 42.0 / 255.0)
    /// `#2A423C` — Crisp dashed/hairline stroke in Dark Mode
    static let nocturnalStroke = Color(red: 42.0 / 255.0, green: 66.0 / 255.0, blue: 60.0 / 255.0)

    // MARK: - Playful Spring Physics

    static let bouncySpring = Animation.spring(response: 0.40, dampingFraction: 0.72)
    static let snappySpring = Animation.spring(response: 0.32, dampingFraction: 0.76)

    // MARK: - Adaptive Outer Canvas Helpers

    static func pageCanvas(isDark: Bool) -> Color {
        isDark ? nocturnalCanvas : creamCanvas
    }

    static func pagePrimaryInk(isDark: Bool) -> Color {
        isDark ? creamCanvas : inkBlack
    }

    static func pageMutedInk(isDark: Bool) -> Color {
        isDark ? mintSoft.opacity(0.74) : inkMuted
    }

    static func archCapsuleFill(index: Int, isDark: Bool) -> Color {
        if isDark {
            switch index % 3 {
            case 0: return nocturnalSurface
            case 1: return Color(red: 34.0 / 255.0, green: 48.0 / 255.0, blue: 43.0 / 255.0)
            default: return nocturnalCanvas
            }
        } else {
            switch index % 3 {
            case 0: return warmSand
            case 1: return warmSand
            default: return creamCanvas
            }
        }
    }

    static func splitPillBlockColor(index: Int) -> Color {
        switch index % 3 {
        case 0: return coralRose
        case 1: return creamCanvas
        default: return mustardGold
        }
    }

    static func splitPillBadgeColor(index: Int) -> Color {
        switch index % 3 {
        case 0: return coralShade
        case 1: return warmSand
        default: return mustardShade
        }
    }

    static func avatarBlockColor(index: Int) -> Color {
        switch index % 4 {
        case 0: return mustardGold
        case 1: return coralRose
        case 2: return mintSoft
        default: return blushSoft
        }
    }
}

// MARK: - Playful Bouncy Button Style (Zero Shadow, Pure Tactile Squish)

struct CircleBouncyButtonStyle: ButtonStyle {
    var scaleAmount: CGFloat = 0.96

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scaleAmount : 1.0)
            .animation(CirclePalette.bouncySpring, value: configuration.isPressed)
    }
}

// MARK: - 1. Notched Editorial Sheet Shape (Top-Center Concave Dip + Floating Capsule Dot)

struct CircleTopNotchedRoundedShape: Shape {
    var cornerRadius: CGFloat = 34
    var notchWidth: CGFloat = 46
    var notchDepth: CGFloat = 11

    func path(in rect: CGRect) -> Path {
        let r = min(cornerRadius, min(rect.width, rect.height) * 0.45)
        let midX = rect.midX
        let halfNotch = notchWidth * 0.5

        var p = Path()
        p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))

        // Top-left to notch start
        if midX - halfNotch > rect.minX + r + 4 {
            p.addLine(to: CGPoint(x: midX - halfNotch, y: rect.minY))
            p.addCurve(
                to: CGPoint(x: midX, y: rect.minY + notchDepth),
                control1: CGPoint(x: midX - halfNotch * 0.48, y: rect.minY),
                control2: CGPoint(x: midX - halfNotch * 0.36, y: rect.minY + notchDepth)
            )
            p.addCurve(
                to: CGPoint(x: midX + halfNotch, y: rect.minY),
                control1: CGPoint(x: midX + halfNotch * 0.36, y: rect.minY + notchDepth),
                control2: CGPoint(x: midX + halfNotch * 0.48, y: rect.minY)
            )
        }

        // Top-right corner
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addArc(
            center: CGPoint(x: rect.maxX - r, y: rect.minY + r),
            radius: r,
            startAngle: .degrees(-90),
            endAngle: .degrees(0),
            clockwise: false
        )

        // Bottom-right corner
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        p.addArc(
            center: CGPoint(x: rect.maxX - r, y: rect.maxY - r),
            radius: r,
            startAngle: .degrees(0),
            endAngle: .degrees(90),
            clockwise: false
        )

        // Bottom-left corner
        p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        p.addArc(
            center: CGPoint(x: rect.minX + r, y: rect.maxY - r),
            radius: r,
            startAngle: .degrees(90),
            endAngle: .degrees(180),
            clockwise: false
        )

        // Top-left corner
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(
            center: CGPoint(x: rect.minX + r, y: rect.minY + r),
            radius: r,
            startAngle: .degrees(180),
            endAngle: .degrees(270),
            clockwise: false
        )

        p.closeSubpath()
        return p
    }
}

// MARK: - 2. Concentric Dome Shapes for Section 3 (Mustard Outer Arch + Pointed DeepTeal Inner Dome)

struct CircleConvexDomeShape: Shape {
    var archRise: CGFloat = 54

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let startY = rect.minY + archRise
        p.move(to: CGPoint(x: rect.minX, y: startY))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: startY),
            control: CGPoint(x: rect.midX, y: rect.minY - archRise * 0.82)
        )
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

struct CirclePointedInnerDomeShape: Shape {
    var archRise: CGFloat = 58
    var pointerHeight: CGFloat = 9
    var pointerHalfWidth: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let startY = rect.minY + archRise
        let midX = rect.midX
        let apexY = rect.minY + pointerHeight

        p.move(to: CGPoint(x: rect.minX, y: startY))
        // Left shoulder curve up to center pointer base
        p.addQuadCurve(
            to: CGPoint(x: midX - pointerHalfWidth, y: apexY + 1.5),
            control: CGPoint(x: rect.minX + rect.width * 0.23, y: apexY + 3)
        )
        // Cute center upward pointer peak (exact reference detail!)
        p.addLine(to: CGPoint(x: midX, y: rect.minY))
        p.addLine(to: CGPoint(x: midX + pointerHalfWidth, y: apexY + 1.5))
        // Right shoulder curve down to right edge
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: startY),
            control: CGPoint(x: rect.maxX - rect.width * 0.23, y: apexY + 3)
        )
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - 3. Diagonal Striped Teal Track (Exact Split-Pill Track from Right Reference Screen)

struct CircleDiagonalStripeTrack: View {
    var baseColor: Color = CirclePalette.deepTealShade
    var stripeColor: Color = CirclePalette.deepTealStripe
    var stripeWidth: CGFloat = 7
    var spacing: CGFloat = 14

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(baseColor))

            var stripePath = Path()
            let span = size.width + size.height + spacing * 2
            var x: CGFloat = -size.height - spacing
            while x < span {
                stripePath.move(to: CGPoint(x: x, y: size.height))
                stripePath.addLine(to: CGPoint(x: x + stripeWidth, y: size.height))
                stripePath.addLine(to: CGPoint(x: x + size.height + stripeWidth, y: 0))
                stripePath.addLine(to: CGPoint(x: x + size.height, y: 0))
                stripePath.closeSubpath()
                x += spacing
            }
            context.fill(stripePath, with: .color(stripeColor.opacity(0.55)))
        }
    }
}

// MARK: - 4. Flat Tonal Organic Botanical Petals (Clipped Inside `deepTeal` Container)

struct CircleOrganicTealBackdrop: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                CirclePalette.deepTeal

                // Top-right organic botanical leaf silhouette
                Ellipse()
                    .fill(CirclePalette.deepTealShade)
                    .frame(width: w * 0.62, height: h * 0.56)
                    .rotationEffect(.degrees(-28))
                    .offset(x: w * 0.34, y: -h * 0.22)

                // Bottom-left gentle tonal counter-curve
                Circle()
                    .fill(CirclePalette.deepTealShade.opacity(0.72))
                    .frame(width: w * 0.54, height: w * 0.54)
                    .offset(x: -w * 0.32, y: h * 0.34)
            }
        }
    }
}

// MARK: - 5. Decorative Hand-Drawn Corner Vector Curve (For `coralRose` Ayah & Doa Cards)

struct CircleDecorativeCornerLoop: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.56, y: -4))
        p.addCurve(
            to: CGPoint(x: w * 0.80, y: h * 0.54),
            control1: CGPoint(x: w * 0.54, y: h * 0.36),
            control2: CGPoint(x: w * 0.90, y: h * 0.22)
        )
        p.addCurve(
            to: CGPoint(x: w + 6, y: h * 0.28),
            control1: CGPoint(x: w * 0.72, y: h * 0.78),
            control2: CGPoint(x: w * 0.92, y: h * 0.58)
        )
        return p
    }
}

// MARK: - 6. Tilted Playful Sticker Pill Tag (Wiggles on Tap with Bouncy Spring)

struct CircleTiltedStickerTag: View {
    let text: String
    var fill: Color = CirclePalette.blushSoft
    var textColor: Color = CirclePalette.inkBlack
    var angle: Double = -6
    var fontSize: CGFloat = 11.5

    @State private var isWiggling: Bool = false

    var body: some View {
        Text(text)
            .font(.system(size: fontSize, weight: .bold, design: .rounded))
            .foregroundStyle(textColor)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .frame(height: 24)
            .background(fill, in: Capsule(style: .continuous))
            .rotationEffect(.degrees(isWiggling ? -angle * 1.25 : angle))
            .scaleEffect(isWiggling ? 1.08 : 1.0)
            .onTapGesture {
                withAnimation(CirclePalette.bouncySpring) {
                    isWiggling.toggle()
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                    withAnimation(CirclePalette.bouncySpring) {
                        isWiggling = false
                    }
                }
            }
    }
}
