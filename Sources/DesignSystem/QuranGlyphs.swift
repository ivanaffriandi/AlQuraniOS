import SwiftUI
import UIKit

// MARK: - Native SF Symbol Icon System (Cohesive iOS 26 / 27 Optical Weight)

enum QuranGlyph: Hashable, Sendable {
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
    case translateBubble
    case translateBubbleFilled
    case tafsirBook
    case adhkarBeads
    case calendarAgenda
    case plusSign
    case hifzVeil
    case hifzVeilActive
    case readerStudioCluster
    case profileMe
    case microphone
    case homeHouse
    case widgetBento

    var systemName: String {
        switch self {
        case .mushafBook: return "book"
        case .searchLens: return "magnifyingglass"
        case .bookmarkRibbon: return "bookmark"
        case .bookmarkFilled: return "bookmark.fill"
        case .settingsSliders: return "slider.horizontal.3"
        case .closeCross: return "xmark"
        case .chevronRight: return "chevron.right"
        case .chevronLeft: return "chevron.left"
        case .chevronDown: return "chevron.down"
        case .backArrow: return "chevron.backward"
        case .playTriangle: return "play.fill"
        case .pauseBars: return "pause.fill"
        case .skipNext: return "forward.end.fill"
        case .skipPrev: return "backward.end.fill"
        case .repeatLoop: return "repeat"
        case .sleepMoon: return "moon"
        case .typeAa: return "textformat.size"
        case .shareUp: return "square.and.arrow.up"
        case .copyStack: return "doc.on.doc"
        case .checkMark: return "checkmark"
        case .notePen: return "square.and.pencil"
        case .trashBin: return "trash"
        case .compassJump: return "safari"
        case .sparklesStar: return "sparkles"
        case .downloadArrow: return "arrow.down.circle"
        case .pagesMode: return "book.pages"
        case .listMode: return "list.bullet"
        case .globeLang: return "globe"
        case .translateBubble: return "captions.bubble"
        case .translateBubbleFilled: return "captions.bubble.fill"
        case .tafsirBook: return "text.book.closed"
        case .adhkarBeads: return "circle.dotted"
        case .calendarAgenda: return "calendar"
        case .plusSign: return "plus"
        case .hifzVeil: return "rectangle.portrait.on.rectangle.portrait"
        case .hifzVeilActive: return "rectangle.portrait.on.rectangle.portrait.fill"
        case .readerStudioCluster: return "circle.grid.2x2"
        case .profileMe: return "person"
        case .microphone: return "mic"
        case .homeHouse: return "house"
        case .widgetBento: return "rectangle.3.group"
        }
    }

    var defaultWeight: Font.Weight {
        switch self {
        case .closeCross, .checkMark, .backArrow, .chevronRight, .chevronLeft, .chevronDown:
            return .semibold
        case .playTriangle, .pauseBars, .skipNext, .skipPrev, .bookmarkFilled:
            return .regular
        default:
            return .medium
        }
    }
}

struct QuranRoundedIcon: View {
    let glyph: QuranGlyph
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.7
    var weight: Font.Weight? = nil

    var body: some View {
        switch glyph {
        case .pagesMode:
            QuranMushafModeIcon(size: size, strokeWidth: strokeWidth)
        case .listMode:
            QuranVerseListModeIcon(size: size, strokeWidth: strokeWidth)
        case .tafsirBook:
            QuranTafsirModeIcon(size: size, strokeWidth: strokeWidth)
        case .translateBubble, .translateBubbleFilled:
            QuranTranslationModeIcon(size: size, strokeWidth: strokeWidth)
        case .adhkarBeads:
            QuranAdhkarBeadsIcon(size: size, strokeWidth: strokeWidth)
        case .calendarAgenda:
            QuranDynamicCalendarIcon(size: size, strokeWidth: strokeWidth)
        case .typeAa:
            QuranRoundedTypographyIcon(size: size, strokeWidth: strokeWidth)
        case .playTriangle:
            QuranSoftPlayPauseIcon(size: size, isPause: false, strokeWidth: strokeWidth)
        case .pauseBars:
            QuranSoftPlayPauseIcon(size: size, isPause: true, strokeWidth: strokeWidth)
        case .skipNext:
            QuranSoftSkipTrackIcon(size: size, isPrevious: false, strokeWidth: strokeWidth)
        case .skipPrev:
            QuranSoftSkipTrackIcon(size: size, isPrevious: true, strokeWidth: strokeWidth)
        case .hifzVeil:
            QuranHifzVeilIcon(size: size, isActive: false, strokeWidth: strokeWidth)
        case .hifzVeilActive:
            QuranHifzVeilIcon(size: size, isActive: true, strokeWidth: strokeWidth)
        case .readerStudioCluster:
            QuranReaderStudioClusterIcon(size: size, strokeWidth: strokeWidth)
        case .microphone:
            QuranMicrophoneOutlineIcon(size: size, strokeWidth: strokeWidth)
        case .homeHouse:
            QuranHomeHouseOutlineIcon(size: size, strokeWidth: strokeWidth)
        case .widgetBento:
            QuranWidgetBentoOutlineIcon(size: size, strokeWidth: strokeWidth)
        default:
            let resolvedWeight: Font.Weight = {
                if let weight { return weight }
                if strokeWidth >= 2.0 { return .semibold }
                if strokeWidth <= 1.5 { return .regular }
                return glyph.defaultWeight
            }()
            Image(systemName: glyph.systemName)
                .font(.system(size: size, weight: resolvedWeight))
                .symbolRenderingMode(.monochrome)
                .imageScale(.medium)
        }
    }
}

// MARK: - Unified 1.72pt Rounded Monoline Icon Suite (Mushaf · Tafsir · Translation · Adhkar)

struct QuranMushafModeIcon: View {
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.72

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            let subLw = max(1.25 * s, lw * 0.78)

            var outline = Path()
            // Left arched Mushaf page
            outline.move(to: CGPoint(x: 12.0 * s, y: 6.2 * s))
            outline.addQuadCurve(to: CGPoint(x: 3.6 * s, y: 5.2 * s), control: CGPoint(x: 8.0 * s, y: 4.1 * s))
            outline.addLine(to: CGPoint(x: 3.6 * s, y: 17.8 * s))
            outline.addQuadCurve(to: CGPoint(x: 12.0 * s, y: 18.8 * s), control: CGPoint(x: 8.0 * s, y: 16.7 * s))
            // Right arched Mushaf page
            outline.move(to: CGPoint(x: 12.0 * s, y: 6.2 * s))
            outline.addQuadCurve(to: CGPoint(x: 20.4 * s, y: 5.2 * s), control: CGPoint(x: 16.0 * s, y: 4.1 * s))
            outline.addLine(to: CGPoint(x: 20.4 * s, y: 17.8 * s))
            outline.addQuadCurve(to: CGPoint(x: 12.0 * s, y: 18.8 * s), control: CGPoint(x: 16.0 * s, y: 16.7 * s))
            // Spine
            outline.move(to: CGPoint(x: 12.0 * s, y: 6.2 * s))
            outline.addLine(to: CGPoint(x: 12.0 * s, y: 18.8 * s))

            ctx.stroke(outline, with: .foreground, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))

            // Delicate curved Mushaf script lines
            var lines = Path()
            lines.move(to: CGPoint(x: 9.4 * s, y: 9.7 * s))
            lines.addQuadCurve(to: CGPoint(x: 6.1 * s, y: 9.3 * s), control: CGPoint(x: 7.7 * s, y: 9.0 * s))
            lines.move(to: CGPoint(x: 9.4 * s, y: 13.1 * s))
            lines.addQuadCurve(to: CGPoint(x: 6.1 * s, y: 12.7 * s), control: CGPoint(x: 7.7 * s, y: 12.4 * s))
            lines.move(to: CGPoint(x: 14.6 * s, y: 9.7 * s))
            lines.addQuadCurve(to: CGPoint(x: 17.9 * s, y: 9.3 * s), control: CGPoint(x: 16.3 * s, y: 9.0 * s))
            lines.move(to: CGPoint(x: 14.6 * s, y: 13.1 * s))
            lines.addQuadCurve(to: CGPoint(x: 17.9 * s, y: 12.7 * s), control: CGPoint(x: 16.3 * s, y: 12.4 * s))

            ctx.stroke(lines, with: .foreground, style: StrokeStyle(lineWidth: subLw, lineCap: .round))
        }
        .frame(width: size, height: size)
    }
}

struct QuranTafsirModeIcon: View {
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.72

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            let subLw = max(1.30 * s, lw * 0.84)

            let bookRect = CGRect(x: 4.8 * s, y: 3.6 * s, width: 14.4 * s, height: 16.8 * s)
            let cover = Path(roundedRect: bookRect, cornerRadius: 3.0 * s, style: .continuous)
            ctx.stroke(cover, with: .foreground, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))

            var spine = Path()
            spine.move(to: CGPoint(x: 8.4 * s, y: 3.8 * s))
            spine.addLine(to: CGPoint(x: 8.4 * s, y: 20.2 * s))
            ctx.stroke(spine, with: .foreground, style: StrokeStyle(lineWidth: lw * 0.94, lineCap: .round))

            var ribbon = Path()
            ribbon.move(to: CGPoint(x: 14.1 * s, y: 3.8 * s))
            ribbon.addLine(to: CGPoint(x: 14.1 * s, y: 9.2 * s))
            ribbon.addLine(to: CGPoint(x: 15.65 * s, y: 8.0 * s))
            ribbon.addLine(to: CGPoint(x: 17.2 * s, y: 9.2 * s))
            ribbon.addLine(to: CGPoint(x: 17.2 * s, y: 3.8 * s))
            ctx.stroke(ribbon, with: .foreground, style: StrokeStyle(lineWidth: subLw, lineCap: .round, lineJoin: .round))

            var lines = Path()
            lines.move(to: CGPoint(x: 11.2 * s, y: 13.3 * s))
            lines.addLine(to: CGPoint(x: 16.3 * s, y: 13.3 * s))
            lines.move(to: CGPoint(x: 11.2 * s, y: 16.4 * s))
            lines.addLine(to: CGPoint(x: 14.7 * s, y: 16.4 * s))
            ctx.stroke(lines, with: .foreground, style: StrokeStyle(lineWidth: subLw, lineCap: .round))
        }
        .frame(width: size, height: size)
    }
}

struct QuranTranslationModeIcon: View {
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.70

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            let arcLw = max(1.22 * s, lw * 0.78)

            // 1. Clean open rounded Latin 'A' at top-left (generous spacing, zero crowding)
            var latinA = Path()
            latinA.move(to: CGPoint(x: 3.5 * s, y: 13.0 * s))
            latinA.addLine(to: CGPoint(x: 6.6 * s, y: 4.8 * s))
            latinA.addQuadCurve(to: CGPoint(x: 7.4 * s, y: 4.8 * s), control: CGPoint(x: 7.0 * s, y: 4.1 * s))
            latinA.addLine(to: CGPoint(x: 10.5 * s, y: 13.0 * s))
            latinA.move(to: CGPoint(x: 4.8 * s, y: 10.3 * s))
            latinA.addLine(to: CGPoint(x: 9.2 * s, y: 10.3 * s))
            ctx.stroke(latinA, with: .foreground, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))

            // 2. Graceful open calligraphic Arabic 'ع' ('Ayn) at bottom-right
            var ayn = Path()
            ayn.move(to: CGPoint(x: 19.0 * s, y: 11.2 * s))
            ayn.addCurve(
                to: CGPoint(x: 18.2 * s, y: 14.1 * s),
                control1: CGPoint(x: 15.3 * s, y: 10.3 * s),
                control2: CGPoint(x: 14.8 * s, y: 13.8 * s)
            )
            ayn.addCurve(
                to: CGPoint(x: 19.8 * s, y: 19.3 * s),
                control1: CGPoint(x: 13.8 * s, y: 14.8 * s),
                control2: CGPoint(x: 14.0 * s, y: 20.0 * s)
            )
            ctx.stroke(ayn, with: .foreground, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))

            // 3. Minimalist whisper arcs (no cramped multi-wing arrowheads!)
            var arcs = Path()
            arcs.move(to: CGPoint(x: 13.4 * s, y: 5.4 * s))
            arcs.addQuadCurve(to: CGPoint(x: 17.8 * s, y: 8.2 * s), control: CGPoint(x: 16.8 * s, y: 5.4 * s))
            arcs.move(to: CGPoint(x: 10.6 * s, y: 18.6 * s))
            arcs.addQuadCurve(to: CGPoint(x: 6.2 * s, y: 15.8 * s), control: CGPoint(x: 7.2 * s, y: 18.6 * s))
            ctx.stroke(arcs, with: .foreground, style: StrokeStyle(lineWidth: arcLw, lineCap: .round))
        }
        .frame(width: size, height: size)
    }
}

struct QuranAdhkarBeadsIcon: View {
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.70

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            let cx = 12.0 * s
            let cy = 13.5 * s
            let ringR = 6.2 * s
            let beadR = 1.24 * s

            let slots = 10
            for k in 1..<slots {
                let ang = -Double.pi / 2.0 + (2.0 * Double.pi * Double(k) / Double(slots))
                let bx = cx + CGFloat(cos(ang)) * ringR
                let by = cy + CGFloat(sin(ang)) * ringR
                let rect = CGRect(x: bx - beadR, y: by - beadR, width: beadR * 2, height: beadR * 2)
                ctx.fill(Path(ellipseIn: rect), with: .foreground)
            }

            // Top Imame headstone + subtle tassel crown at 12 o'clock
            let imameR = 1.42 * s
            ctx.fill(
                Path(ellipseIn: CGRect(x: cx - imameR, y: 6.8 * s - imameR, width: imameR * 2, height: imameR * 2)),
                with: .foreground
            )

            var tassel = Path()
            tassel.move(to: CGPoint(x: cx, y: 6.8 * s))
            tassel.addLine(to: CGPoint(x: cx, y: 3.9 * s))
            tassel.move(to: CGPoint(x: cx, y: 4.1 * s))
            tassel.addLine(to: CGPoint(x: 10.55 * s, y: 2.85 * s))
            tassel.move(to: CGPoint(x: cx, y: 4.1 * s))
            tassel.addLine(to: CGPoint(x: 13.45 * s, y: 2.85 * s))
            ctx.stroke(tassel, with: .foreground, style: StrokeStyle(lineWidth: lw * 0.90, lineCap: .round, lineJoin: .round))
        }
        .frame(width: size, height: size)
    }
}

struct QuranVerseListModeIcon: View {
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.72

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            var p = Path()
            for row in 0..<3 {
                let y = (6.4 + Double(row) * 5.6) * s
                // Short soft-rounded verse marker pill
                p.move(to: CGPoint(x: 4.2 * s, y: y))
                p.addLine(to: CGPoint(x: 6.5 * s, y: y))
                // Balanced verse body line
                p.move(to: CGPoint(x: 9.8 * s, y: y))
                p.addLine(to: CGPoint(x: (row == 2 ? 16.4 : 19.6) * s, y: y))
            }
            ctx.stroke(p, with: .foreground, style: StrokeStyle(lineWidth: lw, lineCap: .round))
        }
        .frame(width: size, height: size)
    }
}

struct QuranRoundedTypographyIcon: View {
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.72

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s

            // Soft rounded capital 'A'
            var bigA = Path()
            bigA.move(to: CGPoint(x: 3.4 * s, y: 18.2 * s))
            bigA.addLine(to: CGPoint(x: 7.7 * s, y: 6.2 * s))
            bigA.addQuadCurve(to: CGPoint(x: 8.7 * s, y: 6.2 * s), control: CGPoint(x: 8.2 * s, y: 5.2 * s))
            bigA.addLine(to: CGPoint(x: 13.0 * s, y: 18.2 * s))
            bigA.move(to: CGPoint(x: 5.0 * s, y: 14.2 * s))
            bigA.addLine(to: CGPoint(x: 11.4 * s, y: 14.2 * s))
            ctx.stroke(bigA, with: .foreground, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))

            // Soft rounded lowercase 'a'
            let bowlRect = CGRect(x: 14.8 * s, y: 11.4 * s, width: 5.2 * s, height: 6.6 * s)
            ctx.stroke(Path(roundedRect: bowlRect, cornerRadius: 2.6 * s, style: .continuous), with: .foreground, style: StrokeStyle(lineWidth: lw * 0.94, lineCap: .round))
            var stem = Path()
            stem.move(to: CGPoint(x: 20.0 * s, y: 11.2 * s))
            stem.addLine(to: CGPoint(x: 20.0 * s, y: 18.2 * s))
            ctx.stroke(stem, with: .foreground, style: StrokeStyle(lineWidth: lw * 0.94, lineCap: .round))
        }
        .frame(width: size, height: size)
    }
}

struct QuranSoftPlayPauseIcon: View {
    var size: CGFloat = 15
    var isPause: Bool = false
    var strokeWidth: CGFloat = 1.75

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            if isPause {
                var bars = Path()
                bars.move(to: CGPoint(x: 8.5 * s, y: 6.2 * s))
                bars.addLine(to: CGPoint(x: 8.5 * s, y: 17.8 * s))
                bars.move(to: CGPoint(x: 15.5 * s, y: 6.2 * s))
                bars.addLine(to: CGPoint(x: 15.5 * s, y: 17.8 * s))
                ctx.stroke(
                    bars,
                    with: .foreground,
                    style: StrokeStyle(lineWidth: lw * 1.24, lineCap: .round)
                )
            } else {
                // True G1-tangent-continuous soft-rounded monoline play triangle (optically centered, zero corner kinks!)
                let v0 = CGPoint(x: 7.0 * s, y: 5.15 * s)
                let v1 = CGPoint(x: 18.65 * s, y: 12.0 * s)
                let v2 = CGPoint(x: 7.0 * s, y: 18.85 * s)
                let r = 2.55 * s

                func point(from a: CGPoint, toward b: CGPoint, distance d: CGFloat) -> CGPoint {
                    let dx = b.x - a.x
                    let dy = b.y - a.y
                    let len = max(0.0001, hypot(dx, dy))
                    return CGPoint(x: a.x + (dx / len) * d, y: a.y + (dy / len) * d)
                }

                let v0FromV2 = point(from: v0, toward: v2, distance: r)
                let v0ToV1   = point(from: v0, toward: v1, distance: r)
                let v1FromV0 = point(from: v1, toward: v0, distance: r)
                let v1ToV2   = point(from: v1, toward: v2, distance: r)
                let v2FromV1 = point(from: v2, toward: v1, distance: r)
                let v2ToV0   = point(from: v2, toward: v0, distance: r)

                var p = Path()
                p.move(to: v0FromV2)
                p.addQuadCurve(to: v0ToV1, control: v0)
                p.addLine(to: v1FromV0)
                p.addQuadCurve(to: v1ToV2, control: v1)
                p.addLine(to: v2FromV1)
                p.addQuadCurve(to: v2ToV0, control: v2)
                p.closeSubpath()

                ctx.stroke(
                    p,
                    with: .foreground,
                    style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
                )
            }
        }
        .frame(width: size, height: size)
    }
}

/// Bespoke G1-tangent-continuous soft-rounded monoline Skip Next / Previous icon matching `QuranSoftPlayPauseIcon`.
struct QuranSoftSkipTrackIcon: View {
    var size: CGFloat = 14
    var isPrevious: Bool = false
    var strokeWidth: CGFloat = 1.75

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s

            func mapX(_ rawX: CGFloat) -> CGFloat {
                isPrevious ? (24.0 * s - rawX) : rawX
            }

            func point(from a: CGPoint, toward b: CGPoint, distance d: CGFloat) -> CGPoint {
                let dx = b.x - a.x
                let dy = b.y - a.y
                let len = max(0.0001, hypot(dx, dy))
                return CGPoint(x: a.x + (dx / len) * d, y: a.y + (dy / len) * d)
            }

            let v0 = CGPoint(x: mapX(5.2 * s), y: 5.75 * s)
            let v1 = CGPoint(x: mapX(14.95 * s), y: 12.0 * s)
            let v2 = CGPoint(x: mapX(5.2 * s), y: 18.25 * s)
            let r = 2.15 * s

            let v0FromV2 = point(from: v0, toward: v2, distance: r)
            let v0ToV1   = point(from: v0, toward: v1, distance: r)
            let v1FromV0 = point(from: v1, toward: v0, distance: r)
            let v1ToV2   = point(from: v1, toward: v2, distance: r)
            let v2FromV1 = point(from: v2, toward: v1, distance: r)
            let v2ToV0   = point(from: v2, toward: v0, distance: r)

            var tri = Path()
            tri.move(to: v0FromV2)
            tri.addQuadCurve(to: v0ToV1, control: v0)
            tri.addLine(to: v1FromV0)
            tri.addQuadCurve(to: v1ToV2, control: v1)
            tri.addLine(to: v2FromV1)
            tri.addQuadCurve(to: v2ToV0, control: v2)
            tri.closeSubpath()

            ctx.stroke(
                tri,
                with: .foreground,
                style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
            )

            var endBar = Path()
            let barX = mapX(18.4 * s)
            endBar.move(to: CGPoint(x: barX, y: 6.45 * s))
            endBar.addLine(to: CGPoint(x: barX, y: 17.55 * s))
            ctx.stroke(
                endBar,
                with: .foreground,
                style: StrokeStyle(lineWidth: lw * 1.06, lineCap: .round)
            )
        }
        .frame(width: size, height: size)
    }
}

/// Minimalist Soft-Rounded Hifz Memorization Icon (Clean single rounded card + cue & veiled line, zero clutter)
struct QuranHifzVeilIcon: View {
    var size: CGFloat = 16
    var isActive: Bool = false
    var strokeWidth: CGFloat = 1.72

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            let rect = CGRect(x: 4.6 * s, y: 4.2 * s, width: 14.8 * s, height: 15.6 * s)
            let card = Path(roundedRect: rect, cornerRadius: 4.2 * s, style: .continuous)
            if isActive {
                var tinted = ctx
                tinted.opacity = 0.14
                tinted.fill(card, with: .foreground)
            }
            ctx.stroke(card, with: .foreground, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))

            var lines = Path()
            lines.move(to: CGPoint(x: 8.2 * s, y: 9.6 * s))
            lines.addLine(to: CGPoint(x: 15.8 * s, y: 9.6 * s))
            lines.move(to: CGPoint(x: 8.2 * s, y: 14.4 * s))
            lines.addLine(to: CGPoint(x: 10.6 * s, y: 14.4 * s))
            lines.move(to: CGPoint(x: 13.4 * s, y: 14.4 * s))
            lines.addLine(to: CGPoint(x: 15.8 * s, y: 14.4 * s))
            ctx.stroke(lines, with: .foreground, style: StrokeStyle(lineWidth: lw * 0.92, lineCap: .round))
        }
        .frame(width: size, height: size)
    }
}

/// Clean 2×2 Four-Circle Square Grid Reader Menu Icon (2 circles on top, 2 circles on bottom, each a crisp individual circle)
struct QuranReaderStudioClusterIcon: View {
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.70

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            let r = 2.68 * s
            let centers: [CGPoint] = [
                CGPoint(x: 7.75 * s, y: 7.75 * s),
                CGPoint(x: 16.25 * s, y: 7.75 * s),
                CGPoint(x: 7.75 * s, y: 16.25 * s),
                CGPoint(x: 16.25 * s, y: 16.25 * s)
            ]
            for c in centers {
                let rect = CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)
                ctx.stroke(
                    Path(ellipseIn: rect),
                    with: .foreground,
                    style: StrokeStyle(lineWidth: lw, lineCap: .round)
                )
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Minimalist Open-Mushaf & Ribbon Brand Mark (Matches v2.1 Black-Canvas AppIcon, Zero Sparkle!)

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
                let sx = cx + side * 2.4 * s
                let topSpine = 24 * s
                let botSpine = 74 * s
                let outerX = sx + side * 41 * s
                let outerTop = 16 * s
                let outerBot = 66 * s
                let r = 6.5 * s

                p.move(to: CGPoint(x: sx, y: botSpine - 3 * s))
                p.addQuadCurve(to: CGPoint(x: sx + side * 4 * s, y: botSpine - 1 * s), control: CGPoint(x: sx, y: botSpine))
                p.addCurve(
                    to: CGPoint(x: outerX - side * r, y: outerBot),
                    control1: CGPoint(x: sx + side * 17 * s, y: botSpine - 5 * s),
                    control2: CGPoint(x: outerX - side * 14 * s, y: outerBot + 1 * s)
                )
                p.addQuadCurve(to: CGPoint(x: outerX, y: outerBot - r), control: CGPoint(x: outerX, y: outerBot))
                p.addLine(to: CGPoint(x: outerX, y: outerTop + r))
                p.addQuadCurve(to: CGPoint(x: outerX - side * r, y: outerTop), control: CGPoint(x: outerX, y: outerTop))
                p.addCurve(
                    to: CGPoint(x: sx + side * 4 * s, y: topSpine - 1 * s),
                    control1: CGPoint(x: outerX - side * 16 * s, y: outerTop),
                    control2: CGPoint(x: sx + side * 16 * s, y: topSpine - 4 * s)
                )
                p.addQuadCurve(to: CGPoint(x: sx, y: topSpine + 2 * s), control: CGPoint(x: sx, y: topSpine))
                p.closeSubpath()
                return p
            }

            ctx.fill(makeWing(-1), with: .color(pageColor))
            ctx.fill(makeWing(1), with: .color(pageColor))

            var ribbon = Path()
            let hw = 2.6 * s
            ribbon.move(to: CGPoint(x: cx - hw, y: 72 * s))
            ribbon.addLine(to: CGPoint(x: cx + hw, y: 72 * s))
            ribbon.addLine(to: CGPoint(x: cx + hw, y: 88 * s))
            ribbon.addLine(to: CGPoint(x: cx, y: 84.5 * s))
            ribbon.addLine(to: CGPoint(x: cx - hw, y: 88 * s))
            ribbon.closeSubpath()
            ctx.fill(ribbon, with: .color(starColor))
        }
        .frame(width: size, height: size)
    }
}

struct QuranHeaderBrandMark: View {
    @Environment(\.quranTheme) private var theme

    var body: some View {
        let t = theme.tokens
        HStack(spacing: 8.5) {
            QuranBrandMarkIcon(size: 23, pageColor: t.accent, starColor: t.softGold)
            Text("Al-Qur'an")
                .font(.system(size: 19, weight: .semibold))
                .tracking(-0.4)
                .foregroundStyle(t.primaryInk)
        }
    }
}

// MARK: - Bespoke Symmetrical Slightly-Rounded Pin & Uniform Rounded Bookmark Icons

struct QuranSymmetricalPinIcon: View {
    var size: CGFloat = 15
    var filled: Bool = true
    var slashed: Bool = false
    var strokeWidth: CGFloat = 1.75

    private var symbolName: String {
        if slashed {
            return filled ? "star.slash.fill" : "star.slash"
        }
        return filled ? "star.fill" : "star"
    }

    var body: some View {
        Image(systemName: symbolName)
            .font(.system(size: size * 0.88, weight: filled ? .semibold : (strokeWidth >= 1.9 ? .semibold : .medium), design: .rounded))
            .frame(width: size, height: size)
    }
}

struct QuranRoundedBookmarkIcon: View {
    var size: CGFloat = 16
    var filled: Bool = false
    var strokeWidth: CGFloat = 1.75

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            let left = 5.6 * s
            let right = 18.4 * s
            let top = 3.6 * s
            let bottom = 20.2 * s
            let r = 3.4 * s

            var p = Path()
            p.move(to: CGPoint(x: left + r, y: top))
            p.addLine(to: CGPoint(x: right - r, y: top))
            p.addQuadCurve(to: CGPoint(x: right, y: top + r), control: CGPoint(x: right, y: top))
            p.addLine(to: CGPoint(x: right, y: bottom - 1.2 * s))
            p.addQuadCurve(to: CGPoint(x: right - 1.5 * s, y: bottom - 0.3 * s), control: CGPoint(x: right, y: bottom + 0.4 * s))
            p.addLine(to: CGPoint(x: 12.8 * s, y: 15.6 * s))
            p.addQuadCurve(to: CGPoint(x: 11.2 * s, y: 15.6 * s), control: CGPoint(x: 12.0 * s, y: 15.0 * s))
            p.addLine(to: CGPoint(x: left + 1.5 * s, y: bottom - 0.3 * s))
            p.addQuadCurve(to: CGPoint(x: left, y: bottom - 1.2 * s), control: CGPoint(x: left, y: bottom + 0.4 * s))
            p.addLine(to: CGPoint(x: left, y: top + r))
            p.addQuadCurve(to: CGPoint(x: left + r, y: top), control: CGPoint(x: left, y: top))
            p.closeSubpath()

            if filled {
                ctx.fill(p, with: .foreground)
            } else {
                ctx.stroke(
                    p,
                    with: .foreground,
                    style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
                )
            }
        }
        .frame(width: size, height: size)
    }
}

struct QuranFeatherQuillIcon: View {
    var size: CGFloat = 17
    var strokeWidth: CGFloat = 1.72

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            let cx = 15.55 * s
            let cy = 8.45 * s
            let r = 5.55 * s
            let k = r * CGFloat(0.5.squareRoot())

            var plume = Path()
            plume.move(to: CGPoint(x: cx + k, y: cy + k))
            let steps = 20
            for i in 1...steps {
                let a = (Double.pi / 4.0) - Double(i) * (Double.pi / Double(steps))
                plume.addLine(to: CGPoint(x: cx + CGFloat(cos(a)) * r, y: cy + CGFloat(sin(a)) * r))
            }
            plume.addLine(to: CGPoint(x: 5.55 * s, y: 10.61 * s))
            plume.addLine(to: CGPoint(x: 5.55 * s, y: 18.45 * s))
            plume.addLine(to: CGPoint(x: 13.39 * s, y: 18.45 * s))
            plume.closeSubpath()

            ctx.stroke(
                plume,
                with: .foreground,
                style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
            )

            var shaft = Path()
            shaft.move(to: CGPoint(x: 15.55 * s, y: 8.45 * s))
            shaft.addLine(to: CGPoint(x: 3.85 * s, y: 20.15 * s))
            ctx.stroke(
                shaft,
                with: .foreground,
                style: StrokeStyle(lineWidth: lw, lineCap: .round)
            )

            var barb = Path()
            barb.move(to: CGPoint(x: 17.49 * s, y: 14.35 * s))
            barb.addLine(to: CGPoint(x: 9.65 * s, y: 14.35 * s))
            ctx.stroke(
                barb,
                with: .foreground,
                style: StrokeStyle(lineWidth: max(1.50 * s, lw * 0.94), lineCap: .round)
            )
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Bespoke Precision Hilal Horizon Icon (Clean Astronomical Crescent Over Horizon, Zero Sparkle!)

struct QuranHilalHorizonIcon: View {
    var size: CGFloat = 17
    var color: Color

    var body: some View {
        Canvas { ctx, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let s = min(w, h) / 24.0

            // 1. Clean Horizon Baseline + Subtle Sighting Ticks
            var horizon = Path()
            horizon.move(to: CGPoint(x: 3.0 * s, y: 18.2 * s))
            horizon.addLine(to: CGPoint(x: 21.0 * s, y: 18.2 * s))
            ctx.stroke(
                horizon,
                with: .color(color),
                style: StrokeStyle(lineWidth: 1.75 * s, lineCap: .round)
            )

            var subLine = Path()
            subLine.move(to: CGPoint(x: 6.8 * s, y: 21.0 * s))
            subLine.addLine(to: CGPoint(x: 17.2 * s, y: 21.0 * s))
            ctx.stroke(
                subLine,
                with: .color(color.opacity(0.62)),
                style: StrokeStyle(lineWidth: 1.45 * s, lineCap: .round)
            )

            // 2. Crisp Tilted Hilal Crescent Rising Above Horizon
            let outerCenter = CGPoint(x: 12.0 * s, y: 10.2 * s)
            let outerR = 5.6 * s
            let innerCenter = CGPoint(x: 14.2 * s, y: 8.6 * s)
            let innerR = 4.7 * s

            var crescentLayer = ctx
            crescentLayer.clip(to: Path(CGRect(x: 0, y: 0, width: w, height: 16.8 * s)))
            crescentLayer.drawLayer { layer in
                layer.fill(
                    Path(ellipseIn: CGRect(x: outerCenter.x - outerR, y: outerCenter.y - outerR, width: outerR * 2, height: outerR * 2)),
                    with: .color(color)
                )
                var punch = layer
                punch.blendMode = .destinationOut
                punch.fill(
                    Path(ellipseIn: CGRect(x: innerCenter.x - innerR, y: innerCenter.y - innerR, width: innerR * 2, height: innerR * 2)),
                    with: .color(.black)
                )
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Geometric Rub el Hizb Surah Number Badge

struct QuranRubElHizbBadge: View {
    @Environment(\.quranTheme) private var theme
    let number: Int
    var size: CGFloat = 38
    var highlighted: Bool = false

    var body: some View {
        QuranSurahMedallionBadge(number: number, size: size, isHighlighted: highlighted, isPlaying: false)
    }
}

/// Refined non-boxy circular 8-lobed fine-line Mushaf medallion badge for Surah & Juz numbers.
/// Pre-rasterizes the 6-layer Arabesque bezier ornament into an O(1) `@3x` cached `UIImage` per `(size, theme, isDark, state)`
/// so scrolling 114 Surah cards composites a single GPU textured quad per row instead of 6 CoreGraphics path strokes/fills.
struct QuranSurahMedallionBadge: View {
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    let number: Int
    var size: CGFloat = 38
    var isHighlighted: Bool = false
    var isPlaying: Bool = false

    private struct MedallionGeometry {
        let outerShamsa: Path
        let innerOctagram: Path
        let cartoucheRing: Path
        let finials: Path
    }

    private struct BitmapCacheKey: Hashable {
        let sizeTenths: Int
        let themeRaw: String
        let isDark: Bool
        let stateCode: Int // 0 = idle, 1 = highlighted, 2 = playing
    }

    @MainActor
    private static var geometryCache: [Int: MedallionGeometry] = [:]
    @MainActor
    private static var bitmapCache: [BitmapCacheKey: UIImage] = [:]

    /// Authentic 8-fold Classical Islamic Mushaf `Shamsa` & `Rub el Hizb` (۞) Arabesque medallion geometry (cached O(1) per size).
    @MainActor
    private static func cachedGeometry(side: CGFloat) -> MedallionGeometry {
        let key = Int((side * 10).rounded())
        if let hit = geometryCache[key] {
            return hit
        }

        let cx = side * 0.5
        let cy = side * 0.5

        // 1. Outer 8-cusp Moorish/Ottoman Ogee Shamsa Scalloped Medallion
        let tipR = side * 0.485
        let waistR = side * 0.395
        let lobes = 8
        var shamsa = Path()
        for i in 0..<lobes {
            let a0 = (Double(i) * 2.0 * .pi / Double(lobes)) - (.pi * 0.5)
            let aMid = a0 + (.pi / Double(lobes))
            let a1 = a0 + (2.0 * .pi / Double(lobes))

            let pTip0 = CGPoint(x: cx + CGFloat(cos(a0)) * tipR, y: cy + CGFloat(sin(a0)) * tipR)
            let pWaist = CGPoint(x: cx + CGFloat(cos(aMid)) * waistR, y: cy + CGFloat(sin(aMid)) * waistR)
            let pTip1 = CGPoint(x: cx + CGFloat(cos(a1)) * tipR, y: cy + CGFloat(sin(a1)) * tipR)

            let cOut1 = CGPoint(
                x: cx + CGFloat(cos(a0 + .pi / (Double(lobes) * 2.4))) * (tipR * 0.96),
                y: cy + CGFloat(sin(a0 + .pi / (Double(lobes) * 2.4))) * (tipR * 0.96)
            )
            let cIn1 = CGPoint(
                x: cx + CGFloat(cos(aMid - .pi / (Double(lobes) * 2.8))) * (waistR * 1.03),
                y: cy + CGFloat(sin(aMid - .pi / (Double(lobes) * 2.8))) * (waistR * 1.03)
            )
            let cIn2 = CGPoint(
                x: cx + CGFloat(cos(aMid + .pi / (Double(lobes) * 2.8))) * (waistR * 1.03),
                y: cy + CGFloat(sin(aMid + .pi / (Double(lobes) * 2.8))) * (waistR * 1.03)
            )
            let cOut2 = CGPoint(
                x: cx + CGFloat(cos(a1 - .pi / (Double(lobes) * 2.4))) * (tipR * 0.96),
                y: cy + CGFloat(sin(a1 - .pi / (Double(lobes) * 2.4))) * (tipR * 0.96)
            )

            if i == 0 {
                shamsa.move(to: pTip0)
            }
            shamsa.addCurve(to: pWaist, control1: cOut1, control2: cIn1)
            shamsa.addCurve(to: pTip1, control1: cIn2, control2: cOut2)
        }
        shamsa.closeSubpath()

        // 2. Subtle Interlocking Rub el Hizb (۞) 8-Point Filigree Star Frame
        var octagram = Path()
        let sqR = side * 0.345
        for rot in [0.0, .pi / 4.0] {
            for corner in 0..<4 {
                let ang = rot + Double(corner) * (.pi * 0.5) - (.pi * 0.25)
                let pt = CGPoint(x: cx + CGFloat(cos(ang)) * sqR, y: cy + CGFloat(sin(ang)) * sqR)
                if corner == 0 {
                    octagram.move(to: pt)
                } else {
                    octagram.addLine(to: pt)
                }
            }
            octagram.closeSubpath()
        }

        // 3. Inner Calligraphic Cartouche Circle
        let innerR = side * 0.285
        let cartouche = Path(ellipseIn: CGRect(x: cx - innerR, y: cy - innerR, width: innerR * 2, height: innerR * 2))

        // 4. Four Cardinal Nuqta Jewel Finials (N, E, S, W)
        var finials = Path()
        let dotDist = side * 0.432
        let dotR = max(0.85, side * 0.022)
        for c in 0..<4 {
            let ang = Double(c) * (.pi * 0.5) - (.pi * 0.5)
            let dx = cx + CGFloat(cos(ang)) * dotDist
            let dy = cy + CGFloat(sin(ang)) * dotDist
            finials.addEllipse(in: CGRect(x: dx - dotR, y: dy - dotR, width: dotR * 2, height: dotR * 2))
        }

        let built = MedallionGeometry(
            outerShamsa: shamsa,
            innerOctagram: octagram,
            cartoucheRing: cartouche,
            finials: finials
        )
        geometryCache[key] = built
        return built
    }

    @MainActor
    private static func cachedOrnamentImage(
        side: CGFloat,
        theme: QuranAppTheme,
        isDark: Bool,
        isHighlighted: Bool,
        isPlaying: Bool
    ) -> UIImage {
        let stateCode = isPlaying ? 2 : (isHighlighted ? 1 : 0)
        let key = BitmapCacheKey(
            sizeTenths: Int((side * 10).rounded()),
            themeRaw: theme.rawValue,
            isDark: isDark,
            stateCode: stateCode
        )
        if let hit = bitmapCache[key] {
            return hit
        }

        let t = theme.tokens
        let active = isPlaying || isHighlighted
        let outerTint: UIColor = isPlaying
            ? UIColor(t.accent)
            : (isHighlighted ? UIColor(t.accent.opacity(0.82)) : UIColor(t.softGold.opacity(0.62)))
        let filigreeTint: UIColor = isPlaying
            ? UIColor(t.accent.opacity(0.42))
            : (isHighlighted ? UIColor(t.softGold.opacity(0.50)) : UIColor(t.strongHairline.opacity(0.68)))
        let innerFill: UIColor = isPlaying
            ? UIColor(t.accent.opacity(0.14))
            : (isHighlighted ? UIColor(t.accent.opacity(0.08)) : UIColor(t.insetSurface.opacity(0.46)))
        let cartoucheFill = UIColor(t.elevatedSurface.opacity(active ? 0.90 : 0.82))
        let cartoucheStroke = isPlaying
            ? UIColor(t.accent.opacity(0.55))
            : UIColor(t.softGold.opacity(active ? 0.58 : 0.36))
        let finialsFill = isPlaying ? UIColor(t.accent) : UIColor(t.softGold.opacity(0.75))

        let geo = cachedGeometry(side: side)
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.addPath(geo.outerShamsa.cgPath)
            cg.setFillColor(innerFill.cgColor)
            cg.fillPath()

            cg.addPath(geo.outerShamsa.cgPath)
            cg.setStrokeColor(outerTint.cgColor)
            cg.setLineWidth(active ? 1.05 : 0.82)
            cg.strokePath()

            cg.addPath(geo.innerOctagram.cgPath)
            cg.setStrokeColor(filigreeTint.cgColor)
            cg.setLineWidth(0.55)
            cg.strokePath()

            cg.addPath(geo.cartoucheRing.cgPath)
            cg.setFillColor(cartoucheFill.cgColor)
            cg.fillPath()

            cg.addPath(geo.cartoucheRing.cgPath)
            cg.setStrokeColor(cartoucheStroke.cgColor)
            cg.setLineWidth(0.62)
            cg.strokePath()

            cg.addPath(geo.finials.cgPath)
            cg.setFillColor(finialsFill.cgColor)
            cg.fillPath()
        }

        if bitmapCache.count > 64 {
            bitmapCache.removeAll(keepingCapacity: true)
        }
        bitmapCache[key] = img
        return img
    }

    var body: some View {
        let t = theme.tokens
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let active = isPlaying || isHighlighted
        let ornamentImage = Self.cachedOrnamentImage(
            side: size,
            theme: theme,
            isDark: isDark,
            isHighlighted: isHighlighted,
            isPlaying: isPlaying
        )

        ZStack {
            Image(uiImage: ornamentImage)
                .frame(width: size, height: size)

            Text("\(number)")
                .font(
                    .system(
                        size: number >= 100 ? size * 0.245 : (number >= 10 ? size * 0.275 : size * 0.30),
                        weight: active ? .bold : .semibold,
                        design: .serif
                    )
                    .monospacedDigit()
                )
                .foregroundStyle(active ? t.accent : t.primaryInk.opacity(0.88))
                .minimumScaleFactor(0.72)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Animated Liquid Sound Equalizer Bars (GPU RenderServer-Driven — Keeps Moving Smoothly During Scroll!)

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
                withAnimation(.easeOut(duration: 0.18)) { phase = false }
            }
        }
    }

    private func bar(minH: CGFloat, maxH: CGFloat, delay: Double) -> some View {
        let color = tint ?? theme.tokens.accent
        let minScale = max(0.25, minH / max(1, maxH))
        return Capsule()
            .fill(isPlaying ? color : color.opacity(0.45))
            .frame(width: 2.2, height: maxH)
            .scaleEffect(x: 1.0, y: (isPlaying && phase) ? 1.0 : minScale, anchor: .center)
            .animation(
                isPlaying
                    ? .easeInOut(duration: 0.40).repeatForever(autoreverses: true).delay(delay)
                    : .easeOut(duration: 0.18),
                value: phase
            )
    }

    private func startWave() {
        phase = false
        DispatchQueue.main.async {
            if isPlaying { phase = true }
        }
    }
}

// MARK: - Guaranteed Physically Right-Aligned Arabic Block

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
                    .multilineTextAlignment(.leading) // In RTL layoutDirection, .leading == physical RIGHT edge
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            } else {
                Text(text)
                    .font(font)
                    .foregroundStyle(color)
                    .lineSpacing(lineSpacing)
                    .lineLimit(lineLimit)
                    .multilineTextAlignment(.leading) // In RTL layoutDirection, .leading == physical RIGHT edge
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Interactive Single-Ayah Arabic Block (Color-Coded Tajwid + Tap-to-Explain)

struct QuranInteractiveAyahText: View {
    let surahNumber: Int
    let ayah: Ayah
    let font: Font
    let markerFont: Font
    let baseColor: Color
    let markerColor: Color
    let lineSpacing: CGFloat
    let isDark: Bool
    let showTajwid: Bool
    var activeWordPosition: Int? = nil
    var activeWordHighlight: Color = Color.accentColor.opacity(0.22)
    let onSelectAyah: () -> Void
    let onSelectTajwid: (TajwidRule, String) -> Void

    private var attributedContent: AttributedString {
        let fallbackURL = URL(string: "alquran://ayah/\(surahNumber)/\(ayah.number)")
        var content = QuranTajwidEngine.attributedAyahWithWordSync(
            surahNumber: surahNumber,
            ayah: ayah,
            font: font,
            baseColor: baseColor,
            backgroundColor: nil,
            isDark: isDark,
            showTajwid: showTajwid,
            activeWordPosition: activeWordPosition,
            activeWordHighlight: activeWordHighlight,
            fallbackLink: fallbackURL
        )

        var markerRun = AttributedString("\u{00A0}\(ayah.ornateMarker)")
        markerRun.font = markerFont
        markerRun.foregroundColor = markerColor
        markerRun.underlineStyle = nil
        if let fallbackURL {
            markerRun.link = fallbackURL
        }
        content.append(markerRun)
        return content
    }

    var body: some View {
        Text(attributedContent)
            .lineSpacing(lineSpacing)
            .multilineTextAlignment(.leading) // In RTL layoutDirection, .leading == physical RIGHT edge
            .frame(maxWidth: .infinity, alignment: .leading)
            .tint(baseColor)
            .environment(\.layoutDirection, .rightToLeft)
            .environment(\.openURL, OpenURLAction { url in
                if let info = QuranTajwidEngine.parseTajwidURL(url) {
                    onSelectTajwid(info.rule, info.snippet)
                    return .handled
                }
                if url.scheme == "alquran", url.host == "ayah" {
                    onSelectAyah()
                    return .handled
                }
                return .discarded
            })
    }
}

// MARK: - Continuous Flowing Arabic Verses Block (Tajwid Colors + Live Word Sync + Tappable Inline Markers)

struct QuranContinuousArabicFlow: View {
    let surahNumber: Int
    let ayahs: [Ayah]
    let font: Font
    let markerFont: Font
    let textColor: Color
    let markerColor: Color
    let bookmarkColor: Color
    let activeHighlightColor: Color
    let lineSpacing: CGFloat
    let activeAyahNumber: Int?
    let bookmarkedAyahNumbers: Set<Int>
    var verseHighlightColors: [Int: Color] = [:]
    var isDark: Bool = false
    var showTajwid: Bool = false
    var activeWordPosition: Int? = nil
    var activeWordHighlight: Color = Color.accentColor.opacity(0.26)
    let onSelectAyah: (Ayah) -> Void
    var onSelectTajwid: ((Ayah, TajwidRule, String) -> Void)? = nil

    private var attributedContent: AttributedString {
        var combined = AttributedString()
        for (idx, ayah) in ayahs.enumerated() {
            let isAudioActive = (activeAyahNumber == ayah.number)
            let isBookmarked = bookmarkedAyahNumbers.contains(ayah.number)
            let bgColor: Color? = isAudioActive ? activeHighlightColor : verseHighlightColors[ayah.number]
            let linkURL = URL(string: "alquran://ayah/\(surahNumber)/\(ayah.number)")

            let verseRun = QuranTajwidEngine.attributedAyahWithWordSync(
                surahNumber: surahNumber,
                ayah: ayah,
                font: font,
                baseColor: textColor,
                backgroundColor: bgColor,
                isDark: isDark,
                showTajwid: showTajwid,
                activeWordPosition: isAudioActive ? activeWordPosition : nil,
                activeWordHighlight: activeWordHighlight,
                fallbackLink: linkURL
            )
            combined.append(verseRun)

            var markerRun = AttributedString("\u{00A0}\(ayah.ornateMarker)")
            markerRun.font = markerFont
            markerRun.foregroundColor = isBookmarked ? bookmarkColor : markerColor
            markerRun.underlineStyle = nil
            if let bgColor {
                markerRun.backgroundColor = bgColor
            }
            if let linkURL {
                markerRun.link = linkURL
            }
            combined.append(markerRun)

            if idx < ayahs.count - 1 {
                var spaceRun = AttributedString("  ")
                spaceRun.font = font
                spaceRun.foregroundColor = textColor
                combined.append(spaceRun)
            }
        }
        return combined
    }

    var body: some View {
        Text(attributedContent)
            .lineSpacing(lineSpacing)
            .multilineTextAlignment(.leading) // In RTL layoutDirection, .leading == physical RIGHT edge
            .frame(maxWidth: .infinity, alignment: .leading)
            .tint(textColor)
            .environment(\.layoutDirection, .rightToLeft)
            .environment(\.openURL, OpenURLAction { url in
                if let info = QuranTajwidEngine.parseTajwidURL(url),
                   info.surah == surahNumber,
                   let match = ayahs.first(where: { $0.number == info.ayah }),
                   let onSelectTajwid {
                    onSelectTajwid(match, info.rule, info.snippet)
                    return .handled
                }
                guard url.scheme == "alquran",
                      url.host == "ayah" else {
                    return .systemAction
                }
                let parts = url.pathComponents.filter { $0 != "/" }
                if parts.count == 2,
                   let sNum = Int(parts[0]),
                   sNum == surahNumber,
                   let aNum = Int(parts[1]),
                   let match = ayahs.first(where: { $0.number == aNum }) {
                    onSelectAyah(match)
                    return .handled
                }
                return .discarded
            })
    }
}

// MARK: - Restored Original Custom @3x Rounded Tab Bar Icons

@MainActor
enum QuranRoundedTabIcon {
    private static var cache: [QuranGlyph: UIImage] = [:]
    private static var calendarDayCache: [Int: UIImage] = [:]

    static func currentLocalDayOfMonth(date: Date = Date(), calendar: Calendar = .autoupdatingCurrent) -> Int {
        max(1, min(31, calendar.component(.day, from: date)))
    }

    static func image(for tab: QuranGlyph, dayOfMonth: Int? = nil) -> UIImage {
        let resolvedDay = max(1, min(31, dayOfMonth ?? currentLocalDayOfMonth()))
        if tab == .calendarAgenda {
            if let cachedDay = calendarDayCache[resolvedDay] {
                return cachedDay
            }
        } else if let cached = cache[tab] {
            return cached
        }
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

            case .homeHouse:
                // Harmonious iOS 26/27 Monoline Rounded Home Icon in exact 1.72pt rounded tab family
                // Continuous soft-peaked architectural roof + rounded squircle walls + serene arched doorway
                let outer = UIBezierPath()
                // Start at left eave, rise to softly rounded roof apex, descend to right eave
                outer.move(to: CGPoint(x: 3.35, y: 10.75))
                outer.addLine(to: CGPoint(x: 10.65, y: 4.45))
                outer.addQuadCurve(
                    to: CGPoint(x: 13.35, y: 4.45),
                    controlPoint: CGPoint(x: 12.0, y: 3.30)
                )
                outer.addLine(to: CGPoint(x: 20.65, y: 10.75))
                outer.lineWidth = 1.74
                outer.lineCapStyle = .round
                outer.lineJoinStyle = .round
                outer.stroke()

                // Lower rounded-corner home body tucked cleanly under the eaves with open arched doorway
                let walls = UIBezierPath()
                walls.move(to: CGPoint(x: 5.35, y: 9.65))
                walls.addLine(to: CGPoint(x: 5.35, y: 16.65))
                walls.addQuadCurve(
                    to: CGPoint(x: 8.15, y: 19.45),
                    controlPoint: CGPoint(x: 5.35, y: 19.45)
                )
                // Bottom-left floor to left base of arched doorway
                walls.addLine(to: CGPoint(x: 9.85, y: 19.45))
                walls.addLine(to: CGPoint(x: 9.85, y: 15.35))
                walls.addArc(
                    withCenter: CGPoint(x: 12.0, y: 15.35),
                    radius: 2.15,
                    startAngle: .pi,
                    endAngle: 0,
                    clockwise: true
                )
                walls.addLine(to: CGPoint(x: 14.15, y: 19.45))
                // Right base of doorway to bottom-right rounded wall corner
                walls.addLine(to: CGPoint(x: 15.85, y: 19.45))
                walls.addQuadCurve(
                    to: CGPoint(x: 18.65, y: 16.65),
                    controlPoint: CGPoint(x: 18.65, y: 19.45)
                )
                walls.addLine(to: CGPoint(x: 18.65, y: 9.65))
                walls.lineWidth = 1.72
                walls.lineCapStyle = .round
                walls.lineJoinStyle = .round
                walls.stroke()

            case .calendarAgenda:
                // Ultra-clean minimalist open squircle calendar matching 1.72pt rounded tab family + live local day-of-month centered inside
                let frameRect = UIBezierPath(roundedRect: CGRect(x: 4.3, y: 5.1, width: 15.4, height: 14.8), cornerRadius: 4.2)
                frameRect.lineWidth = 1.72
                frameRect.lineJoinStyle = .round
                frameRect.stroke()

                let ringL = UIBezierPath()
                ringL.move(to: CGPoint(x: 8.6, y: 3.4))
                ringL.addLine(to: CGPoint(x: 8.6, y: 5.5))
                ringL.lineWidth = 1.72
                ringL.lineCapStyle = .round
                ringL.stroke()

                let ringR = UIBezierPath()
                ringR.move(to: CGPoint(x: 15.4, y: 3.4))
                ringR.addLine(to: CGPoint(x: 15.4, y: 5.5))
                ringR.lineWidth = 1.72
                ringR.lineCapStyle = .round
                ringR.stroke()

                let dayString = "\(resolvedDay)" as NSString
                let fontSize: CGFloat = resolvedDay >= 10 ? 8.8 : 9.4
                let baseFont = UIFont.systemFont(ofSize: fontSize, weight: .semibold)
                let roundedFont: UIFont = {
                    if let desc = baseFont.fontDescriptor.withDesign(.rounded) {
                        return UIFont(descriptor: desc, size: fontSize)
                    }
                    return baseFont
                }()
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: roundedFont,
                    .foregroundColor: UIColor.black,
                    .kern: resolvedDay >= 10 ? -0.30 : 0.0
                ]
                let textSize = dayString.size(withAttributes: attrs)
                let drawOrigin = CGPoint(
                    x: 12.0 - textSize.width * 0.5,
                    y: 12.65 - textSize.height * 0.5
                )
                dayString.draw(at: drawOrigin, withAttributes: attrs)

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
                // Precision Feather Quill Pen (pena bulu) matching exact 1.72pt rounded tab family
                let cx: CGFloat = 15.55
                let cy: CGFloat = 8.45
                let r: CGFloat = 5.55
                let k: CGFloat = r * CGFloat(0.5.squareRoot())

                let plume = UIBezierPath()
                plume.move(to: CGPoint(x: cx + k, y: cy + k))
                plume.addArc(
                    withCenter: CGPoint(x: cx, y: cy),
                    radius: r,
                    startAngle: CGFloat.pi / 4.0,
                    endAngle: -3.0 * CGFloat.pi / 4.0,
                    clockwise: false
                )
                plume.addLine(to: CGPoint(x: 5.55, y: 10.61))
                plume.addLine(to: CGPoint(x: 5.55, y: 18.45))
                plume.addLine(to: CGPoint(x: 13.39, y: 18.45))
                plume.close()
                plume.lineWidth = 1.72
                plume.lineCapStyle = .round
                plume.lineJoinStyle = .round
                plume.stroke()

                let shaft = UIBezierPath()
                shaft.move(to: CGPoint(x: 15.55, y: 8.45))
                shaft.addLine(to: CGPoint(x: 3.85, y: 20.15))
                shaft.lineWidth = 1.72
                shaft.lineCapStyle = .round
                shaft.stroke()

                let barb = UIBezierPath()
                barb.move(to: CGPoint(x: 17.49, y: 14.35))
                barb.addLine(to: CGPoint(x: 9.65, y: 14.35))
                barb.lineWidth = 1.62
                barb.lineCapStyle = .round
                barb.stroke()

            case .settingsSliders:
                // Authentic iPhone iOS Settings 8-tooth precision cogwheel in exact 1.70pt rounded line family
                let cx: CGFloat = 12.0
                let cy: CGFloat = 12.0
                let teeth = 8
                let rOuter: CGFloat = 8.15
                let rRoot: CGFloat = 6.30
                let rHub: CGFloat = 2.75
                let step = (2.0 * Double.pi) / Double(teeth)
                let halfTip = step * 0.17
                let halfBase = step * 0.26

                let gear = UIBezierPath()
                for i in 0..<teeth {
                    let centerA = Double(i) * step - Double.pi / 2.0
                    let a0 = centerA - halfBase
                    let a1 = centerA - halfTip
                    let a2 = centerA + halfTip
                    let a3 = centerA + halfBase
                    let nextA0 = (Double(i + 1) * step - Double.pi / 2.0) - halfBase

                    let p0 = CGPoint(x: cx + CGFloat(cos(a0)) * rRoot, y: cy + CGFloat(sin(a0)) * rRoot)
                    let p1 = CGPoint(x: cx + CGFloat(cos(a1)) * rOuter, y: cy + CGFloat(sin(a1)) * rOuter)
                    let p3 = CGPoint(x: cx + CGFloat(cos(a3)) * rRoot, y: cy + CGFloat(sin(a3)) * rRoot)

                    if i == 0 {
                        gear.move(to: p0)
                    } else {
                        gear.addLine(to: p0)
                    }
                    gear.addLine(to: p1)
                    gear.addArc(withCenter: CGPoint(x: cx, y: cy), radius: rOuter, startAngle: CGFloat(a1), endAngle: CGFloat(a2), clockwise: true)
                    gear.addLine(to: p3)
                    gear.addArc(withCenter: CGPoint(x: cx, y: cy), radius: rRoot, startAngle: CGFloat(a3), endAngle: CGFloat(nextA0), clockwise: true)
                }
                gear.close()
                gear.lineWidth = 1.70
                gear.lineCapStyle = .round
                gear.lineJoinStyle = .round
                gear.stroke()

                let hub = UIBezierPath(ovalIn: CGRect(x: cx - rHub, y: cy - rHub, width: rHub * 2, height: rHub * 2))
                hub.lineWidth = 1.70
                hub.stroke()

            case .profileMe:
                // Clean Native iOS Monoline Profile Silhouette in exact 1.72pt rounded tab family
                let head = UIBezierPath(ovalIn: CGRect(x: 8.35, y: 4.15, width: 7.30, height: 7.30))
                head.lineWidth = 1.72
                head.stroke()

                let shoulders = UIBezierPath()
                shoulders.move(to: CGPoint(x: 4.95, y: 19.35))
                shoulders.addCurve(
                    to: CGPoint(x: 19.05, y: 19.35),
                    controlPoint1: CGPoint(x: 5.95, y: 13.65),
                    controlPoint2: CGPoint(x: 18.05, y: 13.65)
                )
                shoulders.lineWidth = 1.74
                shoulders.lineCapStyle = .round
                shoulders.lineJoinStyle = .round
                shoulders.stroke()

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
        let rendered = img.withRenderingMode(.alwaysTemplate)
        if tab == .calendarAgenda {
            calendarDayCache[resolvedDay] = rendered
        } else {
            cache[tab] = rendered
        }
        return rendered
    }
}

/// Crisp 1.72pt Monoline Outline Padlock Icon (Pure Stroke Line Art — Zero Solid Filled Blob!)
struct QuranPadlockOutlineIcon: View {
    var size: CGFloat = 15.5
    var isUnlocked: Bool = false
    var strokeWidth: CGFloat = 1.72

    var body: some View {
        Canvas { ctx, sz in
            let dim = min(sz.width, sz.height)
            let s = dim / 24.0
            let lw = strokeWidth * s

            let bodyRect = CGRect(x: 5.3 * s, y: 10.7 * s, width: 13.4 * s, height: 9.7 * s)
            let bodyPath = Path(roundedRect: bodyRect, cornerRadius: 3.3 * s)
            ctx.stroke(
                bodyPath,
                with: .foreground,
                style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
            )

            var shackle = Path()
            if isUnlocked {
                shackle.move(to: CGPoint(x: 8.35 * s, y: 10.7 * s))
                shackle.addLine(to: CGPoint(x: 8.35 * s, y: 6.75 * s))
                shackle.addArc(
                    center: CGPoint(x: 12.0 * s, y: 6.75 * s),
                    radius: 3.65 * s,
                    startAngle: .degrees(180),
                    endAngle: .degrees(0),
                    clockwise: false
                )
                shackle.addLine(to: CGPoint(x: 15.65 * s, y: 7.85 * s))
            } else {
                shackle.move(to: CGPoint(x: 8.35 * s, y: 10.7 * s))
                shackle.addLine(to: CGPoint(x: 8.35 * s, y: 7.65 * s))
                shackle.addArc(
                    center: CGPoint(x: 12.0 * s, y: 7.65 * s),
                    radius: 3.65 * s,
                    startAngle: .degrees(180),
                    endAngle: .degrees(0),
                    clockwise: false
                )
                shackle.addLine(to: CGPoint(x: 15.65 * s, y: 10.7 * s))
            }
            ctx.stroke(
                shackle,
                with: .foreground,
                style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
            )

            var keyhole = Path()
            keyhole.move(to: CGPoint(x: 12.0 * s, y: 14.3 * s))
            keyhole.addLine(to: CGPoint(x: 12.0 * s, y: 16.8 * s))
            ctx.stroke(
                keyhole,
                with: .foreground,
                style: StrokeStyle(lineWidth: lw * 0.95, lineCap: .round)
            )
        }
        .frame(width: size, height: size)
    }
}

struct QuranDynamicCalendarIcon: View {
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.72
    var dayOfMonth: Int? = nil

    @State private var liveDay: Int = Calendar.autoupdatingCurrent.component(.day, from: Date())

    var body: some View {
        let day = max(1, min(31, dayOfMonth ?? liveDay))

        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            let frameRect = CGRect(x: 4.3 * s, y: 5.1 * s, width: 15.4 * s, height: 14.8 * s)
            ctx.stroke(
                Path(roundedRect: frameRect, cornerRadius: 4.2 * s, style: .continuous),
                with: .foreground,
                style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
            )

            var pins = Path()
            pins.move(to: CGPoint(x: 8.6 * s, y: 3.4 * s))
            pins.addLine(to: CGPoint(x: 8.6 * s, y: 5.5 * s))
            pins.move(to: CGPoint(x: 15.4 * s, y: 3.4 * s))
            pins.addLine(to: CGPoint(x: 15.4 * s, y: 5.5 * s))
            ctx.stroke(pins, with: .foreground, style: StrokeStyle(lineWidth: lw, lineCap: .round))

            let fontPt = (day >= 10 ? 8.8 : 9.4) * s
            let resolvedText = ctx.resolve(
                Text("\(day)")
                    .font(.system(size: fontPt, weight: .semibold, design: .rounded))
                    .kerning(day >= 10 ? -0.30 * s : 0)
            )
            ctx.draw(resolvedText, at: CGPoint(x: 12.0 * s, y: 12.65 * s), anchor: .center)
        }
        .frame(width: size, height: size)
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            liveDay = Calendar.autoupdatingCurrent.component(.day, from: Date())
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            liveDay = Calendar.autoupdatingCurrent.component(.day, from: Date())
        }
    }
}

// MARK: - Organic Habit Summary Rings, Unified Paper+Colour & Compact Pick-a-Verse Icons

/// Minimalist Concentric Habit & Activity Rings Icon (Apple Activity-style rounded progress rings + soft check pulse).
struct QuranHabitOrbitIcon: View {
    var size: CGFloat = 15
    var strokeWidth: CGFloat = 1.8

    @State private var isBreathing: Bool = false

    var body: some View {
        let canvasSz = size * 1.24

        ZStack {
            // Outer & Middle Rounded Habit Progress Rings sized to match SF Search Lens optics
            Canvas { ctx, sz in
                let c = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
                let lw = strokeWidth * (size / 18.0)
                let outerR = size * 0.49
                let innerR = outerR * 0.57

                // Faint full track halo for outer ring
                let outerRect = CGRect(x: c.x - outerR, y: c.y - outerR, width: outerR * 2, height: outerR * 2)
                ctx.opacity = 0.22
                ctx.stroke(Path(ellipseIn: outerRect), with: .foreground, style: StrokeStyle(lineWidth: lw * 0.88))

                // Faint full track halo for inner ring
                let innerRect = CGRect(x: c.x - innerR, y: c.y - innerR, width: innerR * 2, height: innerR * 2)
                ctx.stroke(Path(ellipseIn: innerRect), with: .foreground, style: StrokeStyle(lineWidth: lw * 0.85))
                ctx.opacity = 1.0

                // Active Outer Habit Ring (Prayer / Tilawah progress arc ~285°)
                var outerArc = Path()
                outerArc.addArc(center: c, radius: outerR, startAngle: .degrees(-90), endAngle: .degrees(196), clockwise: false)
                ctx.stroke(outerArc, with: .foreground, style: StrokeStyle(lineWidth: lw, lineCap: .round))

                // Active Inner Habit Ring (Adhkar / Fasting progress arc ~215°)
                var innerArc = Path()
                innerArc.addArc(center: c, radius: innerR, startAngle: .degrees(-90), endAngle: .degrees(125), clockwise: false)
                ctx.stroke(innerArc, with: .foreground, style: StrokeStyle(lineWidth: lw * 0.94, lineCap: .round))
            }
            .frame(width: canvasSz, height: canvasSz)

            // Center breathing completion dot
            Circle()
                .fill(.foreground)
                .frame(width: size * 0.17, height: size * 0.17)
                .scaleEffect(isBreathing ? 1.15 : 0.88)
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
                isBreathing = true
            }
        }
    }
}

/// Clean minimalist unified Stationery Sheet + Page Colour Swatch icon for Journal editor toolbar.
struct QuranPaperAndColorUnifiedIcon: View {
    var size: CGFloat = 16
    var swatchColor: Color? = nil
    var hasPattern: Bool = false
    var strokeWidth: CGFloat = 1.72

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s

            let pageRect = CGRect(x: 3.6 * s, y: 3.2 * s, width: 13.2 * s, height: 16.4 * s)
            let pagePath = Path(roundedRect: pageRect, cornerRadius: 3.2 * s)
            ctx.stroke(pagePath, with: .foreground, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))

            if hasPattern {
                var rules = Path()
                rules.move(to: CGPoint(x: 6.8 * s, y: 8.2 * s))
                rules.addLine(to: CGPoint(x: 13.6 * s, y: 8.2 * s))
                rules.move(to: CGPoint(x: 6.8 * s, y: 12.0 * s))
                rules.addLine(to: CGPoint(x: 11.4 * s, y: 12.0 * s))
                ctx.stroke(rules, with: .foreground, style: StrokeStyle(lineWidth: lw * 0.85, lineCap: .round))
            }

            // Overlapping circular colour droplet badge at bottom-right
            let badgeC = CGPoint(x: 17.2 * s, y: 16.8 * s)
            let badgeR = 4.1 * s
            let badgeRect = CGRect(x: badgeC.x - badgeR, y: badgeC.y - badgeR, width: badgeR * 2, height: badgeR * 2)
            if let swatchColor {
                ctx.fill(Path(ellipseIn: badgeRect), with: .color(swatchColor))
                ctx.stroke(Path(ellipseIn: badgeRect), with: .foreground, style: StrokeStyle(lineWidth: lw * 0.72))
            } else {
                ctx.fill(Path(ellipseIn: badgeRect), with: .foreground)
            }
        }
        .frame(width: size, height: size)
    }
}

/// Sleek editorial Pick-a-Verse Quote Leaf icon for Journal toolbar.
struct QuranPickVerseCompactIcon: View {
    var size: CGFloat = 15.5
    var strokeWidth: CGFloat = 1.75

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s

            let card = Path(roundedRect: CGRect(x: 3.8 * s, y: 3.6 * s, width: 16.4 * s, height: 16.8 * s), cornerRadius: 4.2 * s)
            ctx.stroke(card, with: .foreground, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))

            // Clean double opening quote curls + verse line
            var q = Path()
            q.move(to: CGPoint(x: 8.6 * s, y: 8.0 * s))
            q.addQuadCurve(to: CGPoint(x: 7.4 * s, y: 11.2 * s), control: CGPoint(x: 7.4 * s, y: 9.2 * s))
            q.move(to: CGPoint(x: 12.0 * s, y: 8.0 * s))
            q.addQuadCurve(to: CGPoint(x: 10.8 * s, y: 11.2 * s), control: CGPoint(x: 10.8 * s, y: 9.2 * s))
            q.move(to: CGPoint(x: 7.6 * s, y: 15.2 * s))
            q.addLine(to: CGPoint(x: 16.4 * s, y: 15.2 * s))
            ctx.stroke(q, with: .foreground, style: StrokeStyle(lineWidth: lw * 0.95, lineCap: .round))
        }
        .frame(width: size, height: size)
    }
}

/// Pure 1.72pt rounded monoline outline microphone glyph (zero solid fill — matches reader & dock icon family).
struct QuranMicrophoneOutlineIcon: View {
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.72

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            let style = StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)

            // 1. Hollow rounded condenser capsule
            let capsuleRect = CGRect(x: 9.1 * s, y: 3.3 * s, width: 5.8 * s, height: 9.8 * s)
            let capsulePath = Path(roundedRect: capsuleRect, cornerRadius: 2.9 * s)
            ctx.stroke(capsulePath, with: .foreground, style: style)

            // 2. Open U-cradle & vertical stand
            var cradle = Path()
            cradle.addArc(
                center: CGPoint(x: 12.0 * s, y: 10.3 * s),
                radius: 5.8 * s,
                startAngle: .degrees(0),
                endAngle: .degrees(180),
                clockwise: false
            )
            cradle.move(to: CGPoint(x: 12.0 * s, y: 16.1 * s))
            cradle.addLine(to: CGPoint(x: 12.0 * s, y: 20.3 * s))
            cradle.move(to: CGPoint(x: 9.1 * s, y: 20.3 * s))
            cradle.addLine(to: CGPoint(x: 14.9 * s, y: 20.3 * s))
            ctx.stroke(cradle, with: .foreground, style: style)
        }
        .frame(width: size, height: size)
    }
}

/// Harmonious 1.72pt rounded monoline Home icon with soft architectural roof peak, squircle walls, and arched doorway.
struct QuranHomeHouseOutlineIcon: View {
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.72

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 24.0
            let lw = strokeWidth * s
            let style = StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)

            var roof = Path()
            roof.move(to: CGPoint(x: 3.35 * s, y: 10.75 * s))
            roof.addLine(to: CGPoint(x: 10.65 * s, y: 4.45 * s))
            roof.addQuadCurve(
                to: CGPoint(x: 13.35 * s, y: 4.45 * s),
                control: CGPoint(x: 12.0 * s, y: 3.30 * s)
            )
            roof.addLine(to: CGPoint(x: 20.65 * s, y: 10.75 * s))
            ctx.stroke(roof, with: .foreground, style: style)

            var walls = Path()
            walls.move(to: CGPoint(x: 5.35 * s, y: 9.65 * s))
            walls.addLine(to: CGPoint(x: 5.35 * s, y: 16.65 * s))
            walls.addQuadCurve(
                to: CGPoint(x: 8.15 * s, y: 19.45 * s),
                control: CGPoint(x: 5.35 * s, y: 19.45 * s)
            )
            walls.addLine(to: CGPoint(x: 9.85 * s, y: 19.45 * s))
            walls.addLine(to: CGPoint(x: 9.85 * s, y: 15.35 * s))
            walls.addArc(
                center: CGPoint(x: 12.0 * s, y: 15.35 * s),
                radius: 2.15 * s,
                startAngle: .degrees(180),
                endAngle: .degrees(0),
                clockwise: false
            )
            walls.addLine(to: CGPoint(x: 14.15 * s, y: 19.45 * s))
            walls.addLine(to: CGPoint(x: 15.85 * s, y: 19.45 * s))
            walls.addQuadCurve(
                to: CGPoint(x: 18.65 * s, y: 16.65 * s),
                control: CGPoint(x: 18.65 * s, y: 19.45 * s)
            )
            walls.addLine(to: CGPoint(x: 18.65 * s, y: 9.65 * s))
            ctx.stroke(walls, with: .foreground, style: style)
        }
        .frame(width: size, height: size)
    }
}

/// Clean rounded monoline iOS Widget Bento icon optically matched 1:1 to SF Symbols `magnifyingglass` & `book` at 14–16pt.
struct QuranWidgetBentoOutlineIcon: View {
    var size: CGFloat = 16
    var strokeWidth: CGFloat = 1.75

    var body: some View {
        let box = size * 1.05
        Canvas { ctx, sz in
            let dim = min(sz.width, sz.height)
            let s = dim / 24.0
            let lw = max(1.36, strokeWidth * 0.87 * (size / 15.0))
            let style = StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)

            let topWide = Path(
                roundedRect: CGRect(x: 1.55 * s, y: 1.75 * s, width: 20.90 * s, height: 8.50 * s),
                cornerRadius: 2.95 * s
            )
            let bottomLeft = Path(
                roundedRect: CGRect(x: 1.55 * s, y: 13.45 * s, width: 8.95 * s, height: 8.80 * s),
                cornerRadius: 2.80 * s
            )
            let bottomRight = Path(
                roundedRect: CGRect(x: 13.50 * s, y: 13.45 * s, width: 8.95 * s, height: 8.80 * s),
                cornerRadius: 2.80 * s
            )

            ctx.stroke(topWide, with: .foreground, style: style)
            ctx.stroke(bottomLeft, with: .foreground, style: style)
            ctx.stroke(bottomRight, with: .foreground, style: style)
        }
        .frame(width: box, height: box)
    }
}
