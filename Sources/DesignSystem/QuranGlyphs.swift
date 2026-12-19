import SwiftUI
import UIKit

// MARK: - Minimalist Rounded Vector Icon System (1.7pt Optical Stroke)

enum QuranGlyph: Sendable {
    case mushafBook
    case searchLens
    case bookmarkRibbon
    case bookmarkFilled
    case settingsSliders
    case closeCross
    case chevronRight
    case chevronLeft
    case chevronDown
    case backArrow
    case playTriangle
    case pauseBars
    case skipNext
    case skipPrev
    case repeatLoop
    case sleepMoon
    case typeAa
    case shareUp
    case copyStack
    case checkMark
    case notePen
    case trashBin
    case compassJump
    case sparklesStar
    case downloadArrow
    case pagesMode
    case listMode
    case globeLang
}

struct QuranGlyphShape: Shape {
    let glyph: QuranGlyph

    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 24.0
        let ox = rect.midX - 12.0 * s
        let oy = rect.midY - 12.0 * s

        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: ox + x * s, y: oy + y * s)
        }

        func scaledRect(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat) -> CGRect {
            CGRect(x: ox + x * s, y: oy + y * s, width: w * s, height: h * s)
        }

        var path = Path()

        switch glyph {
        case .mushafBook:
            path.move(to: pt(12, 6.2))
            path.addQuadCurve(to: pt(4.4, 5.2), control: pt(8.5, 4.5))
            path.addLine(to: pt(4.4, 17.6))
            path.addQuadCurve(to: pt(12, 18.8), control: pt(8.5, 16.9))
            path.move(to: pt(12, 6.2))
            path.addQuadCurve(to: pt(19.6, 5.2), control: pt(15.5, 4.5))
            path.addLine(to: pt(19.6, 17.6))
            path.addQuadCurve(to: pt(12, 18.8), control: pt(15.5, 16.9))
            path.move(to: pt(12, 6.2))
            path.addLine(to: pt(12, 18.8))

        case .searchLens:
            path.addEllipse(in: scaledRect(x: 4.5, y: 4.5, w: 11.4, h: 11.4))
            path.move(to: pt(14.5, 14.5))
            path.addLine(to: pt(19.6, 19.6))

        case .bookmarkRibbon, .bookmarkFilled:
            path.move(to: pt(6.6, 4.2))
            path.addLine(to: pt(17.4, 4.2))
            path.addQuadCurve(to: pt(18.6, 5.6), control: pt(18.6, 4.2))
            path.addLine(to: pt(18.6, 19.8))
            path.addLine(to: pt(12, 15.2))
            path.addLine(to: pt(5.4, 19.8))
            path.addLine(to: pt(5.4, 5.6))
            path.addQuadCurve(to: pt(6.6, 4.2), control: pt(5.4, 4.2))
            path.closeSubpath()

        case .settingsSliders:
            path.move(to: pt(4.5, 7.2))
            path.addLine(to: pt(19.5, 7.2))
            path.move(to: pt(4.5, 12.0))
            path.addLine(to: pt(19.5, 12.0))
            path.move(to: pt(4.5, 16.8))
            path.addLine(to: pt(19.5, 16.8))
            path.addEllipse(in: scaledRect(x: 7.4, y: 5.5, w: 3.4, h: 3.4))
            path.addEllipse(in: scaledRect(x: 13.4, y: 10.3, w: 3.4, h: 3.4))
            path.addEllipse(in: scaledRect(x: 8.6, y: 15.1, w: 3.4, h: 3.4))

        case .closeCross:
            path.move(to: pt(6.4, 6.4))
            path.addLine(to: pt(17.6, 17.6))
            path.move(to: pt(17.6, 6.4))
            path.addLine(to: pt(6.4, 17.6))

        case .chevronRight:
            path.move(to: pt(9.2, 5.6))
            path.addLine(to: pt(15.6, 12.0))
            path.addLine(to: pt(9.2, 18.4))

        case .chevronLeft:
            path.move(to: pt(14.8, 5.6))
            path.addLine(to: pt(8.4, 12.0))
            path.addLine(to: pt(14.8, 18.4))

        case .chevronDown:
            path.move(to: pt(5.8, 9.2))
            path.addLine(to: pt(12.0, 15.4))
            path.addLine(to: pt(18.2, 9.2))

        case .backArrow:
            path.move(to: pt(14.6, 5.8))
            path.addLine(to: pt(8.2, 12.0))
            path.addLine(to: pt(14.6, 18.2))

        case .playTriangle:
            path.move(to: pt(8.2, 5.8))
            path.addLine(to: pt(18.2, 12.0))
            path.addLine(to: pt(8.2, 18.2))
            path.closeSubpath()

        case .pauseBars:
            path.addRoundedRect(in: scaledRect(x: 7.0, y: 5.8, w: 3.2, h: 12.4), cornerSize: CGSize(width: 1.4 * s, height: 1.4 * s))
            path.addRoundedRect(in: scaledRect(x: 13.8, y: 5.8, w: 3.2, h: 12.4), cornerSize: CGSize(width: 1.4 * s, height: 1.4 * s))

        case .skipNext:
            path.move(to: pt(6.2, 6.4))
            path.addLine(to: pt(14.4, 12.0))
            path.addLine(to: pt(6.2, 17.6))
            path.closeSubpath()
            path.move(to: pt(17.6, 6.6))
            path.addLine(to: pt(17.6, 17.4))

        case .skipPrev:
            path.move(to: pt(17.8, 6.4))
            path.addLine(to: pt(9.6, 12.0))
            path.addLine(to: pt(17.8, 17.6))
            path.closeSubpath()
            path.move(to: pt(6.4, 6.6))
            path.addLine(to: pt(6.4, 17.4))

        case .repeatLoop:
            path.move(to: pt(16.6, 5.2))
            path.addLine(to: pt(19.2, 7.8))
            path.addLine(to: pt(16.6, 10.4))
            path.move(to: pt(5.0, 11.4))
            path.addLine(to: pt(5.0, 9.8))
            path.addQuadCurve(to: pt(7.2, 7.8), control: pt(5.0, 7.8))
            path.addLine(to: pt(19.0, 7.8))
            path.move(to: pt(7.4, 18.8))
            path.addLine(to: pt(4.8, 16.2))
            path.addLine(to: pt(7.4, 13.6))
            path.move(to: pt(19.0, 12.6))
            path.addLine(to: pt(19.0, 14.2))
            path.addQuadCurve(to: pt(16.8, 16.2), control: pt(19.0, 16.2))
            path.addLine(to: pt(5.0, 16.2))

        case .sleepMoon:
            path.move(to: pt(18.6, 14.8))
            path.addCurve(to: pt(9.2, 5.4), control1: pt(13.2, 16.6), control2: pt(7.8, 11.2))
            path.addCurve(to: pt(18.6, 14.8), control1: pt(4.2, 8.2), control2: pt(5.8, 19.6))

        case .typeAa:
            path.move(to: pt(4.0, 17.6))
            path.addLine(to: pt(8.5, 6.2))
            path.addLine(to: pt(13.0, 17.6))
            path.move(to: pt(5.6, 13.8))
            path.addLine(to: pt(11.4, 13.8))
            path.addEllipse(in: scaledRect(x: 14.6, y: 11.0, w: 5.2, h: 6.4))
            path.move(to: pt(19.8, 11.0))
            path.addLine(to: pt(19.8, 17.6))

        case .shareUp:
            path.move(to: pt(12.0, 14.8))
            path.addLine(to: pt(12.0, 4.4))
            path.move(to: pt(8.2, 8.2))
            path.addLine(to: pt(12.0, 4.4))
            path.addLine(to: pt(15.8, 8.2))
            path.move(to: pt(5.2, 12.6))
            path.addLine(to: pt(5.2, 17.6))
            path.addQuadCurve(to: pt(7.6, 19.8), control: pt(5.2, 19.8))
            path.addLine(to: pt(16.4, 19.8))
            path.addQuadCurve(to: pt(18.8, 17.6), control: pt(18.8, 19.8))
            path.addLine(to: pt(18.8, 12.6))

        case .copyStack:
            path.addRoundedRect(in: scaledRect(x: 8.6, y: 8.6, w: 10.6, h: 10.8), cornerSize: CGSize(width: 2.6 * s, height: 2.6 * s))
            path.move(to: pt(15.2, 8.6))
            path.addLine(to: pt(15.2, 6.8))
            path.addQuadCurve(to: pt(13.0, 4.6), control: pt(15.2, 4.6))
            path.addLine(to: pt(6.8, 4.6))
            path.addQuadCurve(to: pt(4.6, 6.8), control: pt(4.6, 4.6))
            path.addLine(to: pt(4.6, 13.0))
            path.addQuadCurve(to: pt(6.8, 15.2), control: pt(4.6, 15.2))
            path.addLine(to: pt(8.6, 15.2))

        case .checkMark:
            path.move(to: pt(5.2, 12.6))
            path.addLine(to: pt(9.8, 17.2))
            path.addLine(to: pt(19.0, 7.2))

        case .notePen:
            path.move(to: pt(5.2, 18.8))
            path.addLine(to: pt(9.0, 18.0))
            path.addLine(to: pt(18.6, 8.4))
            path.addQuadCurve(to: pt(18.6, 5.8), control: pt(19.8, 7.2))
            path.addLine(to: pt(18.2, 5.4))
            path.addQuadCurve(to: pt(15.6, 5.4), control: pt(16.8, 4.2))
            path.addLine(to: pt(6.0, 15.0))
            path.closeSubpath()

        case .trashBin:
            path.move(to: pt(4.6, 7.0))
            path.addLine(to: pt(19.4, 7.0))
            path.move(to: pt(9.2, 7.0))
            path.addLine(to: pt(9.2, 4.8))
            path.addLine(to: pt(14.8, 4.8))
            path.addLine(to: pt(14.8, 7.0))
            path.move(to: pt(6.6, 7.0))
            path.addLine(to: pt(7.6, 18.4))
            path.addQuadCurve(to: pt(9.4, 19.8), control: pt(7.8, 19.8))
            path.addLine(to: pt(14.6, 19.8))
            path.addQuadCurve(to: pt(16.4, 18.4), control: pt(16.2, 19.8))
            path.addLine(to: pt(17.4, 7.0))

        case .compassJump:
            path.addEllipse(in: scaledRect(x: 4.0, y: 4.0, w: 16.0, h: 16.0))
            path.move(to: pt(14.8, 9.2))
            path.addLine(to: pt(13.0, 13.0))
            path.addLine(to: pt(9.2, 14.8))
            path.addLine(to: pt(11.0, 11.0))
            path.closeSubpath()

        case .sparklesStar:
            path.move(to: pt(12, 3.8))
            path.addQuadCurve(to: pt(20.2, 12), control: pt(13.4, 10.6))
            path.addQuadCurve(to: pt(12, 20.2), control: pt(13.4, 13.4))
            path.addQuadCurve(to: pt(3.8, 12), control: pt(10.6, 13.4))
            path.addQuadCurve(to: pt(12, 3.8), control: pt(10.6, 10.6))

        case .downloadArrow:
            path.move(to: pt(12, 4.6))
            path.addLine(to: pt(12, 14.6))
            path.move(to: pt(8.0, 10.8))
            path.addLine(to: pt(12, 14.8))
            path.addLine(to: pt(16.0, 10.8))
            path.move(to: pt(5.4, 18.6))
            path.addLine(to: pt(18.6, 18.6))

        case .pagesMode:
            path.addRoundedRect(in: scaledRect(x: 4.4, y: 4.2, w: 6.4, h: 15.6), cornerSize: CGSize(width: 2.0 * s, height: 2.0 * s))
            path.addRoundedRect(in: scaledRect(x: 13.2, y: 4.2, w: 6.4, h: 15.6), cornerSize: CGSize(width: 2.0 * s, height: 2.0 * s))

        case .listMode:
            path.move(to: pt(5.0, 7.0))
            path.addLine(to: pt(19.0, 7.0))
            path.move(to: pt(5.0, 12.0))
            path.addLine(to: pt(19.0, 12.0))
            path.move(to: pt(5.0, 17.0))
            path.addLine(to: pt(14.5, 17.0))

        case .globeLang:
            path.addEllipse(in: scaledRect(x: 4.0, y: 4.0, w: 16.0, h: 16.0))
            path.addEllipse(in: scaledRect(x: 8.6, y: 4.0, w: 6.8, h: 16.0))
            path.move(to: pt(4.4, 12.0))
            path.addLine(to: pt(19.6, 12.0))
        }

        return path
    }
}

struct QuranRoundedIcon: View {
    let glyph: QuranGlyph
    var size: CGFloat = 17
    var strokeWidth: CGFloat = 1.7

    var body: some View {
        Group {
            if glyph == .bookmarkFilled || glyph == .playTriangle || glyph == .pauseBars || glyph == .sparklesStar {
                QuranGlyphShape(glyph: glyph)
                    .fill(style: FillStyle(eoFill: false))
            } else {
                QuranGlyphShape(glyph: glyph)
                    .stroke(style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round, lineJoin: .round))
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Matching Open-Mushaf & Four-Point Star Brand Mark (Matches AppIcon)

struct QuranBrandMarkIcon: View {
    var size: CGFloat = 26
    var pageColor: Color
    var starColor: Color

    var body: some View {
        Canvas { ctx, canvasSize in
            let s = min(canvasSize.width, canvasSize.height) / 100.0
            let cx = canvasSize.width * 0.5

            func makeWing(_ side: CGFloat) -> Path {
                var p = Path()
                let sx = cx + side * 2.2 * s
                let topSpine = 38 * s
                let botSpine = 84 * s
                let outerX = sx + side * 40 * s
                let outerTop = 30 * s
                let outerBot = 76 * s
                let outerTopX = outerX - side * 2.5 * s
                let r = 6.5 * s

                p.move(to: CGPoint(x: sx, y: botSpine - 3 * s))
                p.addQuadCurve(to: CGPoint(x: sx + side * 4 * s, y: botSpine - 1 * s), control: CGPoint(x: sx, y: botSpine))
                p.addCurve(
                    to: CGPoint(x: outerX - side * r, y: outerBot),
                    control1: CGPoint(x: sx + side * 17 * s, y: botSpine - 5 * s),
                    control2: CGPoint(x: outerX - side * 14 * s, y: outerBot + 1 * s)
                )
                p.addQuadCurve(to: CGPoint(x: outerX, y: outerBot - r), control: CGPoint(x: outerX, y: outerBot))
                p.addLine(to: CGPoint(x: outerTopX, y: outerTop + r))
                p.addQuadCurve(to: CGPoint(x: outerTopX - side * (r + 1.2 * s), y: outerTop - 1.5 * s), control: CGPoint(x: outerTopX - side * 0.5 * s, y: outerTop - 1.5 * s))
                p.addCurve(
                    to: CGPoint(x: sx + side * 4 * s, y: topSpine - 1.5 * s),
                    control1: CGPoint(x: outerTopX - side * 16 * s, y: outerTop - 2 * s),
                    control2: CGPoint(x: sx + side * 16 * s, y: topSpine - 5 * s)
                )
                p.addQuadCurve(to: CGPoint(x: sx, y: topSpine + 2 * s), control: CGPoint(x: sx, y: topSpine))
                p.closeSubpath()
                return p
            }

            ctx.fill(makeWing(-1), with: .color(pageColor))
            ctx.fill(makeWing(1), with: .color(pageColor))

            var star = Path()
            let sy = 18 * s
            let r = 8.5 * s
            let k = r * 0.22
            star.move(to: CGPoint(x: cx, y: sy - r))
            star.addQuadCurve(to: CGPoint(x: cx + r, y: sy), control: CGPoint(x: cx + k, y: sy - k))
            star.addQuadCurve(to: CGPoint(x: cx, y: sy + r), control: CGPoint(x: cx + k, y: sy + k))
            star.addQuadCurve(to: CGPoint(x: cx - r, y: sy), control: CGPoint(x: cx - k, y: sy + k))
            star.addQuadCurve(to: CGPoint(x: cx, y: sy - r), control: CGPoint(x: cx - k, y: sy - k))
            star.closeSubpath()
            ctx.fill(star, with: .color(starColor))
        }
        .frame(width: size, height: size)
    }
}

struct QuranHeaderBrandMark: View {
    @Environment(\.quranTheme) private var theme

    var body: some View {
        let t = theme.tokens
        HStack(spacing: 8.5) {
            QuranBrandMarkIcon(size: 24, pageColor: t.accent, starColor: t.softGold)
            Text("Al-Qur'an")
                .font(.system(size: 19, weight: .semibold))
                .tracking(-0.4)
                .foregroundStyle(t.primaryInk)
        }
    }
}

// MARK: - Geometric Rub el Hizb Surah Number Badge

struct QuranRubElHizbBadge: View {
    @Environment(\.quranTheme) private var theme
    let number: Int
    var size: CGFloat = 38
    var highlighted: Bool = false

    var body: some View {
        let t = theme.tokens
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .strokeBorder(highlighted ? t.accent : t.strongHairline, lineWidth: highlighted ? 1.2 : 0.95)
                .frame(width: size * 0.72, height: size * 0.72)

            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .strokeBorder(highlighted ? t.softGold : t.hairline, lineWidth: highlighted ? 1.0 : 0.85)
                .frame(width: size * 0.72, height: size * 0.72)
                .rotationEffect(.degrees(45))

            Text("\(number)")
                .font(.system(size: size * 0.30, weight: .semibold).monospacedDigit())
                .foregroundStyle(highlighted ? t.accent : t.primaryInk)
                .minimumScaleFactor(0.7)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Animated Liquid Sound Equalizer Bars

struct AnimatedRecitationEqualizer: View {
    @Environment(\.quranTheme) private var theme
    let isPlaying: Bool
    var tint: Color? = nil
    @State private var phase: Bool = false

    var body: some View {
        HStack(alignment: .center, spacing: 2.3) {
            bar(minH: 4, maxH: 12, delay: 0.0)
            bar(minH: 5, maxH: 15, delay: 0.12)
            bar(minH: 4, maxH: 10, delay: 0.06)
            bar(minH: 5, maxH: 13, delay: 0.18)
        }
        .frame(width: 16, height: 16)
        .onAppear { if isPlaying { startWave() } }
        .onChange(of: isPlaying) { _, active in
            if active {
                startWave()
            } else {
                withAnimation(.easeOut(duration: 0.2)) { phase = false }
            }
        }
    }

    private func bar(minH: CGFloat, maxH: CGFloat, delay: Double) -> some View {
        let color = tint ?? theme.tokens.accent
        return Capsule()
            .fill(isPlaying ? color : color.opacity(0.45))
            .frame(width: 2.2, height: (isPlaying && phase) ? maxH : minH)
            .animation(
                isPlaying
                    ? .easeInOut(duration: 0.38).repeatForever(autoreverses: true).delay(delay)
                    : .easeOut(duration: 0.2),
                value: phase
            )
    }

    private func startWave() {
        phase = false
        DispatchQueue.main.async { phase = true }
    }
}

// MARK: - Guaranteed Physically Right-Aligned Arabic Block (Fixes SwiftUI RTL .trailing Flip Bug!)

struct QuranArabicText: View {
    let text: String
    let font: Font
    let color: Color
    var lineSpacing: CGFloat = 14
    var lineLimit: Int? = nil
    var textSelectable: Bool = false

    var body: some View {
        Group {
            if textSelectable {
                Text(text)
                    .font(font)
                    .foregroundStyle(color)
                    .lineSpacing(lineSpacing)
                    .lineLimit(lineLimit)
                    .multilineTextAlignment(.leading) // In RTL layoutDirection, .leading == physical RIGHT edge!
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            } else {
                Text(text)
                    .font(font)
                    .foregroundStyle(color)
                    .lineSpacing(lineSpacing)
                    .lineLimit(lineLimit)
                    .multilineTextAlignment(.leading) // In RTL layoutDirection, .leading == physical RIGHT edge!
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Native @3x Custom Rounded Tab Bar Icons

@MainActor
enum QuranRoundedTabIcon {
    static func image(for tab: QuranGlyph) -> UIImage {
        let size = CGSize(width: 24, height: 24)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3.0
        format.opaque = false

        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let img = renderer.image { _ in
            UIColor.black.setStroke()

            switch tab {
            case .mushafBook:
                let p = UIBezierPath()
                p.move(to: CGPoint(x: 12, y: 6.4))
                p.addQuadCurve(to: CGPoint(x: 4.0, y: 5.2), controlPoint: CGPoint(x: 8.2, y: 4.2))
                p.addLine(to: CGPoint(x: 4.0, y: 17.6))
                p.addQuadCurve(to: CGPoint(x: 12, y: 18.8), controlPoint: CGPoint(x: 8.2, y: 16.6))
                p.move(to: CGPoint(x: 12, y: 6.4))
                p.addQuadCurve(to: CGPoint(x: 20.0, y: 5.2), controlPoint: CGPoint(x: 15.8, y: 4.2))
                p.addLine(to: CGPoint(x: 20.0, y: 17.6))
                p.addQuadCurve(to: CGPoint(x: 12, y: 18.8), controlPoint: CGPoint(x: 15.8, y: 16.6))
                p.move(to: CGPoint(x: 12, y: 6.4))
                p.addLine(to: CGPoint(x: 12, y: 18.8))
                p.lineWidth = 1.75
                p.lineCapStyle = .round
                p.lineJoinStyle = .round
                p.stroke()

            case .searchLens:
                let circle = UIBezierPath(ovalIn: CGRect(x: 4.4, y: 4.4, width: 11.4, height: 11.4))
                circle.lineWidth = 1.75
                circle.stroke()
                let handle = UIBezierPath()
                handle.move(to: CGPoint(x: 14.3, y: 14.3))
                handle.addLine(to: CGPoint(x: 19.6, y: 19.6))
                handle.lineWidth = 1.85
                handle.lineCapStyle = .round
                handle.stroke()

            case .bookmarkRibbon:
                let p = UIBezierPath()
                p.move(to: CGPoint(x: 7.0, y: 4.2))
                p.addLine(to: CGPoint(x: 17.0, y: 4.2))
                p.addQuadCurve(to: CGPoint(x: 18.4, y: 5.6), controlPoint: CGPoint(x: 18.4, y: 4.2))
                p.addLine(to: CGPoint(x: 18.4, y: 19.8))
                p.addLine(to: CGPoint(x: 12.0, y: 15.2))
                p.addLine(to: CGPoint(x: 5.6, y: 19.8))
                p.addLine(to: CGPoint(x: 5.6, y: 5.6))
                p.addQuadCurve(to: CGPoint(x: 7.0, y: 4.2), controlPoint: CGPoint(x: 5.6, y: 4.2))
                p.close()
                p.lineWidth = 1.75
                p.lineJoinStyle = .round
                p.stroke()

            default:
                let tl = UIBezierPath(roundedRect: CGRect(x: 4.1, y: 4.1, width: 6.6, height: 6.6), cornerRadius: 2.3)
                tl.lineWidth = 1.75
                tl.stroke()
                let tr = UIBezierPath(ovalIn: CGRect(x: 13.3, y: 4.1, width: 6.6, height: 6.6))
                tr.lineWidth = 1.75
                tr.stroke()
                let bl = UIBezierPath(roundedRect: CGRect(x: 4.1, y: 13.3, width: 6.6, height: 6.6), cornerRadius: 2.3)
                bl.lineWidth = 1.75
                bl.stroke()
                let br = UIBezierPath(roundedRect: CGRect(x: 13.3, y: 13.3, width: 6.6, height: 6.6), cornerRadius: 2.3)
                br.lineWidth = 1.75
                br.stroke()
            }
        }
        return img.withRenderingMode(.alwaysTemplate)
    }
}
