import SwiftUI
import UIKit
import Combine

// MARK: - Freeform Native Character / Phrase Selection Controller

struct ActiveHighlightDraft: Identifiable, Equatable {
    var id: UUID
    var isExisting: Bool
    var isEditingComposer: Bool = true
    var anchorGlobal: CGPoint = CGPoint(x: 196, y: 340)
    var surahNumber: Int
    var ayahNumber: Int
    var endAyahNumber: Int
    var layer: HighlightTextLayer
    var startUTF16Offset: Int
    var endUTF16Offset: Int
    var selectedText: String
    var color: VerseHighlightColor
    var note: String

    var isRange: Bool { endAyahNumber > ayahNumber }

    var spanLabel: String {
        isRange ? "\(surahNumber):\(ayahNumber)–\(endAyahNumber)" : "\(surahNumber):\(ayahNumber)"
    }

    func toHighlightModel(overrideNote: String? = nil) -> QuranTextHighlight {
        QuranTextHighlight(
            id: id,
            surahNumber: surahNumber,
            ayahNumber: ayahNumber,
            endAyahNumber: endAyahNumber,
            layer: layer,
            startUTF16Offset: startUTF16Offset,
            endUTF16Offset: endUTF16Offset,
            selectedText: selectedText,
            color: color == .none ? .amber : color,
            note: overrideNote ?? note
        )
    }
}

@MainActor
final class ReaderTextSelectionController: ObservableObject {
    @Published var activeDraft: ActiveHighlightDraft? = nil
    @Published var clearToken: Int = 0
    private var pendingTapAnchorGlobal: CGPoint? = nil
    private var lastTajwidSpanGlobalRect: CGRect? = nil

    func recordTapAnchor(_ globalPoint: CGPoint) {
        pendingTapAnchorGlobal = globalPoint
    }

    func recordTajwidSpanRect(_ rect: CGRect?) {
        lastTajwidSpanGlobalRect = rect
    }

    func consumeTajwidSpanRect() -> CGRect? {
        let rect = lastTajwidSpanGlobalRect
        lastTajwidSpanGlobalRect = nil
        return rect
    }

    func enterComposerMode() {
        guard activeDraft != nil else { return }
        activeDraft?.isEditingComposer = true
    }

    func updateFromNativeSelection(
        surah: Int,
        ayah: Int,
        endAyah: Int,
        layer: HighlightTextLayer,
        startOffset: Int,
        endOffset: Int,
        selectedText: String
    ) {
        let trimmed = selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, endOffset > startOffset || endAyah > ayah else { return }

        if var current = activeDraft,
           !current.isExisting,
           current.surahNumber == surah,
           current.layer == layer {
            current.ayahNumber = ayah
            current.endAyahNumber = max(ayah, endAyah)
            current.startUTF16Offset = startOffset
            current.endUTF16Offset = endOffset
            current.selectedText = trimmed
            current.isEditingComposer = true
            activeDraft = current
            return
        }

        QuranHaptics.selection()
        activeDraft = ActiveHighlightDraft(
            id: UUID(),
            isExisting: false,
            isEditingComposer: true,
            anchorGlobal: pendingTapAnchorGlobal ?? CGPoint(x: 196, y: 340),
            surahNumber: surah,
            ayahNumber: ayah,
            endAyahNumber: max(ayah, endAyah),
            layer: layer,
            startUTF16Offset: startOffset,
            endUTF16Offset: endOffset,
            selectedText: trimmed,
            color: .amber,
            note: ""
        )
    }

    func openExistingHighlight(_ highlight: QuranTextHighlight, fallbackPoint: CGPoint? = nil) {
        QuranHaptics.selection()
        let resolvedAnchor = pendingTapAnchorGlobal ?? fallbackPoint ?? CGPoint(x: 196, y: 340)
        pendingTapAnchorGlobal = nil
        activeDraft = ActiveHighlightDraft(
            id: highlight.id,
            isExisting: true,
            isEditingComposer: false,
            anchorGlobal: resolvedAnchor,
            surahNumber: highlight.surahNumber,
            ayahNumber: highlight.ayahNumber,
            endAyahNumber: highlight.endAyahNumber,
            layer: highlight.layer,
            startUTF16Offset: highlight.startUTF16Offset,
            endUTF16Offset: highlight.endUTF16Offset,
            selectedText: highlight.selectedText,
            color: highlight.color == .none ? .amber : highlight.color,
            note: highlight.note
        )
    }

    func clearSelection() {
        clearToken &+= 1
        activeDraft = nil
    }
}

// MARK: - Attributed Passage Segment & Custom Hit-Test Keys

struct ComposedAyahSegment: Equatable {
    let ayahNumber: Int
    let textNSRange: NSRange
    let rawAyahTextUTF16Length: Int
    let markerNSRange: NSRange
}

/// Precomputed per-word UTF-16 spans for the reciting verse so `SelectablePassageTextView` paints
/// word-by-word trail + progressive ink directly in UIKit `draw(_:)` with ZERO `attributedText` relayout!
struct ActiveAudioAyahWordSpans: Equatable {
    let ayahTextNSRange: NSRange
    let wordNSRanges: [NSRange]

    func wordRange(forPosition position: Int?) -> NSRange? {
        guard let position, position >= 1 else { return nil }
        let idx = position - 1
        guard idx < wordNSRanges.count else { return wordNSRanges.last }
        let r = wordNSRanges[idx]
        return r.length > 0 ? r : nil
    }
}

private struct TajwidHitPayload: Equatable {
    let ayahNumber: Int
    let rule: TajwidRule
    let snippet: String
}

private extension NSAttributedString.Key {
    static let quranTajwidEnabled = NSAttributedString.Key("quranTajwidEnabled")
}

struct PassageHifzVeilConfig: Equatable {
    let isEnabled: Bool
    let style: HifzRevealStyle
    let revealedWordsByAyah: [Int: Int]
    let fullyRevealedAyahs: Set<Int>
}

private struct HifzVeiledWordPayload: Equatable {
    let ayahNumber: Int
    let stepOffsetFromFrontier: Int
}

enum QuranHifzWordTokenizer {
    /// True only when a token contains at least one core script letter (excludes standalone Uthmani waqf signs `ج ۖ ۗ ۘ ۙ ۚ ۛ ۜ ۞ ۩` & ornate brackets `﴿١﴾`).
    private static func isSubstantiveLexicalWord(_ token: String) -> Bool {
        for scalar in token.unicodeScalars {
            let v = scalar.value
            // Skip Qur'anic pause/annotation marks (U+06D6...U+06ED) & ornate parentheses (U+FD3E, U+FD3F)
            if (0x06D6...0x06ED).contains(v) || v == 0xFD3E || v == 0xFD3F || v == 0x06DD || v == 0x06DE {
                continue
            }
            if CharacterSet.letters.contains(scalar) {
                return true
            }
        }
        return false
    }

    static func wordUTF16Ranges(in rawText: String) -> [NSRange] {
        let ns = rawText as NSString
        let total = ns.length
        guard total > 0 else { return [] }
        let ws = CharacterSet.whitespacesAndNewlines
        var ranges: [NSRange] = []
        var idx = 0
        while idx < total {
            while idx < total, let scalar = UnicodeScalar(ns.character(at: idx)), ws.contains(scalar) {
                idx += 1
            }
            let start = idx
            while idx < total {
                if let scalar = UnicodeScalar(ns.character(at: idx)), ws.contains(scalar) {
                    break
                }
                idx += 1
            }
            if idx > start {
                let r = NSRange(location: start, length: idx - start)
                let slice = ns.substring(with: r)
                if isSubstantiveLexicalWord(slice) {
                    ranges.append(r)
                }
            }
        }
        return ranges
    }

    static func isWordInitiallyOpen(
        globalAyahNumber: Int,
        wordIndex: Int,
        totalWords: Int,
        style: HifzRevealStyle
    ) -> Bool {
        guard style == .randomCloze, totalWords >= 2 else { return false }
        let anchorOpenIdx = Int(UInt64(max(1, globalAyahNumber) &* 7 &+ 3) % UInt64(totalWords))
        let anchorVeilIdx = (anchorOpenIdx + 1) % totalWords
        if wordIndex == anchorOpenIdx { return true }
        if wordIndex == anchorVeilIdx { return false }
        let mixed = UInt64(bitPattern: Int64(globalAyahNumber &* 1103515245 &+ (wordIndex &+ 1) &* 1234567))
        return (mixed % 100) < 38
    }

    static func veiledRanges(
        globalAyahNumber: Int,
        rawText: String,
        style: HifzRevealStyle,
        revealedSteps: Int
    ) -> (stillVeiled: [NSRange], totalVeiledSlots: Int) {
        let allWords = wordUTF16Ranges(in: rawText)
        guard !allWords.isEmpty else { return ([], 0) }
        var veiledSlots: [NSRange] = []
        veiledSlots.reserveCapacity(allWords.count)
        for (idx, r) in allWords.enumerated() {
            if !isWordInitiallyOpen(
                globalAyahNumber: globalAyahNumber,
                wordIndex: idx,
                totalWords: allWords.count,
                style: style
            ) {
                veiledSlots.append(r)
            }
        }
        let clamped = max(0, min(veiledSlots.count, revealedSteps))
        let remaining = Array(veiledSlots.dropFirst(clamped))
        return (remaining, veiledSlots.count)
    }
}

private extension NSAttributedString.Key {
    static let quranAyahNumber = NSAttributedString.Key("QuranAyahNumber")
    static let quranHighlightID = NSAttributedString.Key("QuranHighlightID")
    static let quranTajwidPayload = NSAttributedString.Key("QuranTajwidPayload")
    static let quranHifzVeilPayload = NSAttributedString.Key("QuranHifzVeilPayload")
}

// MARK: - Deterministic Attributed Passage Builder (RTL Arabic & LTR Translation)

enum QuranAttributedPassageBuilder {
    private struct CachedPassageEntry {
        let attributed: NSAttributedString
        let segments: [ComposedAyahSegment]
        let activeWordRange: NSRange?
        let liveWordSpans: ActiveAudioAyahWordSpans?
    }

    private static let cacheLock = NSLock()
    private static var passageCache: [Int: CachedPassageEntry] = [:]
    private static let didRegisterMemoryWarning: Bool = {
        NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: nil
        ) { _ in
            cacheLock.lock()
            passageCache.removeAll(keepingCapacity: false)
            cacheLock.unlock()
        }
        return true
    }()

    private static func lookupCache(_ fp: Int) -> CachedPassageEntry? {
        _ = didRegisterMemoryWarning
        cacheLock.lock()
        defer { cacheLock.unlock() }
        return passageCache[fp]
    }

    private static func storeCache(_ fp: Int, entry: CachedPassageEntry) {
        _ = didRegisterMemoryWarning
        cacheLock.lock()
        if passageCache.count >= 420 {
            passageCache.removeAll(keepingCapacity: true)
        }
        passageCache[fp] = entry
        cacheLock.unlock()
    }

    static func charIndexToUTF16Offset(_ chars: [Character], charIndex: Int) -> Int {
        let clamped = max(0, min(chars.count, charIndex))
        var offset = 0
        for i in 0..<clamped {
            offset += String(chars[i]).utf16.count
        }
        return offset
    }

    private static func buildParagraphStyle(isRTL: Bool, lineSpacing: CGFloat) -> NSMutableParagraphStyle {
        let p = NSMutableParagraphStyle()
        p.alignment = isRTL ? .right : .left
        p.baseWritingDirection = isRTL ? .rightToLeft : .leftToRight
        p.lineSpacing = lineSpacing
        p.lineBreakMode = .byWordWrapping
        return p
    }

    private static func applyHighlightOverlay(
        to target: NSMutableAttributedString,
        segment: ComposedAyahSegment,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?,
        isDark: Bool
    ) {
        let rawLen = segment.rawAyahTextUTF16Length
        guard rawLen > 0 else { return }

        for h in highlights {
            guard h.ayahNumber <= segment.ayahNumber && segment.ayahNumber <= h.endAyahNumber else { continue }
            let localStart: Int = (h.ayahNumber == segment.ayahNumber) ? max(0, min(rawLen, h.startUTF16Offset)) : 0
            let localEnd: Int = (h.endAyahNumber == segment.ayahNumber) ? max(localStart, min(rawLen, h.endUTF16Offset)) : rawLen
            let len = localEnd - localStart
            guard len > 0 else { continue }
            let globalRange = NSRange(location: segment.textNSRange.location + localStart, length: len)
            guard NSMaxRange(globalRange) <= target.length else { continue }
            let resolvedColor = (h.color == .none ? VerseHighlightColor.amber : h.color)
            target.addAttribute(.backgroundColor, value: UIColor(resolvedColor.washColor(isDark: isDark)), range: globalRange)
            target.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: globalRange)
            target.addAttribute(.underlineColor, value: resolvedColor.underlineUIColor(isDark: isDark), range: globalRange)
            target.addAttribute(.quranHighlightID, value: h.id, range: globalRange)
        }

        if let d = activeDraft,
           d.ayahNumber <= segment.ayahNumber && segment.ayahNumber <= d.endAyahNumber {
            let localStart: Int = (d.ayahNumber == segment.ayahNumber) ? max(0, min(rawLen, d.startUTF16Offset)) : 0
            let localEnd: Int = (d.endAyahNumber == segment.ayahNumber) ? max(localStart, min(rawLen, d.endUTF16Offset)) : rawLen
            let len = localEnd - localStart
            if len > 0 {
                let globalRange = NSRange(location: segment.textNSRange.location + localStart, length: len)
                if NSMaxRange(globalRange) <= target.length {
                    let previewColor = (d.color == .none ? VerseHighlightColor.amber : d.color)
                    target.addAttribute(.backgroundColor, value: UIColor(previewColor.washColor(isDark: isDark)), range: globalRange)
                    target.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: globalRange)
                    target.addAttribute(.underlineColor, value: previewColor.underlineUIColor(isDark: isDark), range: globalRange)
                }
            }
        }
    }

    private static func softenForegroundAlpha(
        in attr: NSMutableAttributedString,
        range: NSRange,
        alphaFactor: CGFloat
    ) {
        guard range.length > 0, NSMaxRange(range) <= attr.length else { return }
        attr.enumerateAttribute(.foregroundColor, in: range, options: []) { val, subRange, _ in
            if let uiColor = val as? UIColor {
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
                if uiColor.getRed(&r, green: &g, blue: &b, alpha: &a) {
                    attr.addAttribute(
                        .foregroundColor,
                        value: UIColor(red: r, green: g, blue: b, alpha: max(0.18, a * alphaFactor)),
                        range: subRange
                    )
                } else {
                    attr.addAttribute(.foregroundColor, value: uiColor.withAlphaComponent(alphaFactor), range: subRange)
                }
            }
        }
    }

    private static func applyRecitationColorPreservingTajwid(
        in attr: NSMutableAttributedString,
        range: NSRange,
        nonTajwidColor: UIColor,
        showTajwid: Bool,
        isDark: Bool
    ) {
        guard range.length > 0, NSMaxRange(range) <= attr.length else { return }
        guard showTajwid else {
            attr.addAttribute(.foregroundColor, value: nonTajwidColor, range: range)
            return
        }
        attr.enumerateAttribute(.quranTajwidPayload, in: range, options: []) { val, subRange, _ in
            if let payload = val as? TajwidHitPayload {
                attr.addAttribute(
                    .foregroundColor,
                    value: UIColor(payload.rule.color(isDark: isDark)).withAlphaComponent(1.0),
                    range: subRange
                )
            } else {
                attr.addAttribute(
                    .foregroundColor,
                    value: nonTajwidColor.withAlphaComponent(1.0),
                    range: subRange
                )
            }
        }
    }

    private static func appendArabicAyah(
        surahNumber: Int,
        ayah: Ayah,
        to out: NSMutableAttributedString,
        font: UIFont,
        markerFont: UIFont,
        baseColor: UIColor,
        markerColor: UIColor,
        audioAccentColor: UIColor,
        isAudioActive: Bool,
        hasOtherActiveAyahInPassage: Bool,
        activeWordPosition: Int?,
        liveWordSyncEnabled: Bool = false,
        isDark: Bool,
        showTajwid: Bool,
        paragraphStyle: NSParagraphStyle,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?,
        hifzVeil: PassageHifzVeilConfig? = nil
    ) -> (segment: ComposedAyahSegment, activeWordRange: NSRange?, liveWordSpans: ActiveAudioAyahWordSpans?) {
        let textStart = out.length
        let rawText = ayah.arabic
        let rawLen = rawText.utf16.count
        let baseAttrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: baseColor,
            .paragraphStyle: paragraphStyle,
            .quranAyahNumber: ayah.number
        ]
        let ayahAttr = NSMutableAttributedString(string: rawText, attributes: baseAttrs)

        let chars = Array(rawText)
        if showTajwid {
            if rawLen > 0 {
                ayahAttr.addAttribute(.quranTajwidEnabled, value: true, range: NSRange(location: 0, length: rawLen))
            }
            let spans = QuranTajwidEngine.analyzeCached(globalNumber: ayah.globalNumber, text: rawText)
            for span in spans {
                let uStart = charIndexToUTF16Offset(chars, charIndex: span.start)
                let uEnd = charIndexToUTF16Offset(chars, charIndex: span.end)
                let len = uEnd - uStart
                guard uStart >= 0, len > 0, uEnd <= rawLen else { continue }
                let nsRange = NSRange(location: uStart, length: len)
                ayahAttr.addAttribute(.foregroundColor, value: UIColor(span.rule.color(isDark: isDark)), range: nsRange)
                ayahAttr.addAttribute(
                    .quranTajwidPayload,
                    value: TajwidHitPayload(ayahNumber: ayah.number, rule: span.rule, snippet: span.snippet),
                    range: nsRange
                )
            }
        }

        // Zero-relayout progressive word-by-word ink:
        // When `liveWordSyncEnabled` is true, precompute all word UTF-16 ranges ONCE for the verse and soften the base outline once;
        // UIKit `SelectablePassageTextView.draw(_:)` then sweeps trail + active word ink at 120Hz with 0 TextKit glyph shaping!
        var activeWordGlobalRange: NSRange? = nil
        var precomputedSpans: ActiveAudioAyahWordSpans? = nil
        if isAudioActive && liveWordSyncEnabled && rawLen > 0 {
            let charWordRanges = QuranTajwidEngine.allWordCharacterRanges(in: rawText)
            if !charWordRanges.isEmpty {
                // Single O(N) prefix-sum table from Character index -> UTF-16 offset
                var prefixUTF16 = [Int](repeating: 0, count: chars.count + 1)
                var running = 0
                for (ci, ch) in chars.enumerated() {
                    prefixUTF16[ci] = running
                    running += String(ch).utf16.count
                }
                prefixUTF16[chars.count] = running

                var wordNS: [NSRange] = []
                wordNS.reserveCapacity(charWordRanges.count)
                for wr in charWordRanges {
                    let lo = max(0, min(chars.count, wr.lowerBound))
                    let hi = max(lo, min(chars.count, wr.upperBound))
                    let uLo = prefixUTF16[lo]
                    let uHi = prefixUTF16[hi]
                    wordNS.append(NSRange(location: textStart + uLo, length: max(0, uHi - uLo)))
                }
                // Readable upcoming words on the active verse (preserving Tajwid hues!) while 100%-opaque vivid recitation ink sweeps over spoken letters
                let fullLocal = NSRange(location: 0, length: rawLen)
                if showTajwid {
                    softenForegroundAlpha(
                        in: ayahAttr,
                        range: fullLocal,
                        alphaFactor: isDark ? 0.30 : 0.26
                    )
                } else {
                    ayahAttr.addAttribute(
                        .foregroundColor,
                        value: baseColor.withAlphaComponent(isDark ? 0.44 : 0.38),
                        range: fullLocal
                    )
                }
                precomputedSpans = ActiveAudioAyahWordSpans(
                    ayahTextNSRange: NSRange(location: textStart, length: rawLen),
                    wordNSRanges: wordNS
                )
            } else {
                applyRecitationColorPreservingTajwid(
                    in: ayahAttr,
                    range: NSRange(location: 0, length: rawLen),
                    nonTajwidColor: showTajwid ? baseColor : audioAccentColor,
                    showTajwid: showTajwid,
                    isDark: isDark
                )
            }
        } else if let pos = activeWordPosition,
                  let wRange = QuranTajwidEngine.wordCharacterRange(in: rawText, wordPosition: pos) {
            let uStart = charIndexToUTF16Offset(chars, charIndex: wRange.lowerBound)
            let uEnd = charIndexToUTF16Offset(chars, charIndex: wRange.upperBound)
            let len = uEnd - uStart
            if len > 0 && uEnd <= rawLen {
                if uStart > 0 {
                    applyRecitationColorPreservingTajwid(
                        in: ayahAttr,
                        range: NSRange(location: 0, length: uStart),
                        nonTajwidColor: showTajwid ? baseColor : audioAccentColor,
                        showTajwid: showTajwid,
                        isDark: isDark
                    )
                }
                softenForegroundAlpha(
                    in: ayahAttr,
                    range: NSRange(location: uStart, length: rawLen - uStart),
                    alphaFactor: isDark ? 0.28 : 0.26
                )
                activeWordGlobalRange = NSRange(location: textStart + uStart, length: len)
            }
        } else if isAudioActive && rawLen > 0 {
            applyRecitationColorPreservingTajwid(
                in: ayahAttr,
                range: NSRange(location: 0, length: rawLen),
                nonTajwidColor: showTajwid ? baseColor : audioAccentColor,
                showTajwid: showTajwid,
                isDark: isDark
            )
        } else if hasOtherActiveAyahInPassage && rawLen > 0 {
            softenForegroundAlpha(
                in: ayahAttr,
                range: NSRange(location: 0, length: rawLen),
                alphaFactor: isDark ? 0.56 : 0.54
            )
        }

        out.append(ayahAttr)

        // Ornate verse-end marker (zero audio block background!)
        let markerStr = "\u{00A0}\(ayah.ornateMarker)"
        let markerStart = out.length
        let resolvedMarkerColor: UIColor = {
            if isAudioActive {
                return audioAccentColor
            } else if hasOtherActiveAyahInPassage {
                return markerColor.withAlphaComponent(0.45)
            }
            return markerColor
        }()
        let markerAttrs: [NSAttributedString.Key: Any] = [
            .font: markerFont,
            .foregroundColor: resolvedMarkerColor,
            .paragraphStyle: paragraphStyle,
            .quranAyahNumber: ayah.number
        ]
        let markerAttr = NSMutableAttributedString(string: markerStr, attributes: markerAttrs)
        out.append(markerAttr)

        let segment = ComposedAyahSegment(
            ayahNumber: ayah.number,
            textNSRange: NSRange(location: textStart, length: rawLen),
            rawAyahTextUTF16Length: rawLen,
            markerNSRange: NSRange(location: markerStart, length: markerAttr.length)
        )

        // Saved & live-draft user highlights ONLY (never audio block highlights!)
        applyHighlightOverlay(to: out, segment: segment, highlights: highlights, activeDraft: activeDraft, isDark: isDark)

        // iMessage-Style Per-Word Invisible Ink Veil (Zero layout jump; open words & verse marker stay crisp!)
        if let hifz = hifzVeil, hifz.isEnabled, !hifz.fullyRevealedAyahs.contains(ayah.number) {
            let steps = hifz.revealedWordsByAyah[ayah.number] ?? 0
            let computed = QuranHifzWordTokenizer.veiledRanges(
                globalAyahNumber: ayah.globalNumber,
                rawText: rawText,
                style: hifz.style,
                revealedSteps: steps
            )
            for (offset, localRange) in computed.stillVeiled.enumerated() {
                let globalRange = NSRange(location: textStart + localRange.location, length: localRange.length)
                if NSMaxRange(globalRange) <= out.length {
                    out.addAttribute(.foregroundColor, value: UIColor.clear, range: globalRange)
                    out.removeAttribute(.backgroundColor, range: globalRange)
                    out.removeAttribute(.underlineStyle, range: globalRange)
                    out.addAttribute(
                        .quranHifzVeilPayload,
                        value: HifzVeiledWordPayload(ayahNumber: ayah.number, stepOffsetFromFrontier: offset),
                        range: globalRange
                    )
                }
            }
        }

        return (segment, activeWordGlobalRange, precomputedSpans)
    }

    private static func appendTranslationAyah(
        surahNumber: Int,
        ayah: Ayah,
        language: AppLanguage,
        includeInlineMarker: Bool,
        to out: NSMutableAttributedString,
        font: UIFont,
        markerFont: UIFont,
        baseColor: UIColor,
        markerColor: UIColor,
        audioAccentColor: UIColor,
        isAudioActive: Bool,
        hasOtherActiveAyahInPassage: Bool,
        activeWordPosition: Int?,
        liveWordSyncEnabled: Bool = false,
        isDark: Bool,
        paragraphStyle: NSParagraphStyle,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?,
        wbwWords: [QuranWordItem]?,
        hifzVeil: PassageHifzVeilConfig? = nil
    ) -> (segment: ComposedAyahSegment, activeWordRange: NSRange?, liveWordSpans: ActiveAudioAyahWordSpans?) {
        let textStart = out.length
        let rawText = ayah.translation(for: language)
        let rawLen = rawText.utf16.count
        let baseAttrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: baseColor,
            .paragraphStyle: paragraphStyle,
            .quranAyahNumber: ayah.number
        ]
        let ayahAttr = NSMutableAttributedString(string: rawText, attributes: baseAttrs)

        var activeWordGlobalRange: NSRange? = nil
        var precomputedSpans: ActiveAudioAyahWordSpans? = nil
        if isAudioActive && liveWordSyncEnabled && rawLen > 0,
           let words = wbwWords,
           !words.isEmpty {
            var wordNS: [NSRange] = []
            wordNS.reserveCapacity(words.count)
            var hasAnyValid = false
            for idx in 1...words.count {
                if let localSpan = QuranWordSyncEngine.translationActiveUTF16Range(
                    fullTranslation: rawText,
                    words: words,
                    activeWordPosition: idx
                ), NSMaxRange(localSpan) <= rawLen, localSpan.length > 0 {
                    wordNS.append(NSRange(location: textStart + localSpan.location, length: localSpan.length))
                    hasAnyValid = true
                } else {
                    wordNS.append(wordNS.last ?? NSRange(location: textStart, length: 0))
                }
            }
            if hasAnyValid {
                ayahAttr.addAttribute(
                    .foregroundColor,
                    value: baseColor.withAlphaComponent(isDark ? 0.48 : 0.42),
                    range: NSRange(location: 0, length: rawLen)
                )
                precomputedSpans = ActiveAudioAyahWordSpans(
                    ayahTextNSRange: NSRange(location: textStart, length: rawLen),
                    wordNSRanges: wordNS
                )
            } else {
                ayahAttr.addAttribute(.foregroundColor, value: audioAccentColor, range: NSRange(location: 0, length: rawLen))
            }
        } else if isAudioActive,
                  let activeWordPosition,
                  let words = wbwWords,
                  !words.isEmpty,
                  let localSpan = QuranWordSyncEngine.translationActiveUTF16Range(
                      fullTranslation: rawText,
                      words: words,
                      activeWordPosition: activeWordPosition
                  ),
                  NSMaxRange(localSpan) <= rawLen {
            let tailStart = localSpan.location
            if tailStart > 0 {
                ayahAttr.addAttribute(
                    .foregroundColor,
                    value: audioAccentColor,
                    range: NSRange(location: 0, length: tailStart)
                )
            }
            softenForegroundAlpha(
                in: ayahAttr,
                range: NSRange(location: tailStart, length: rawLen - tailStart),
                alphaFactor: isDark ? 0.30 : 0.28
            )
            activeWordGlobalRange = NSRange(location: textStart + localSpan.location, length: localSpan.length)
        } else if isAudioActive && rawLen > 0 {
            ayahAttr.addAttribute(.foregroundColor, value: audioAccentColor, range: NSRange(location: 0, length: rawLen))
        } else if hasOtherActiveAyahInPassage && rawLen > 0 {
            softenForegroundAlpha(
                in: ayahAttr,
                range: NSRange(location: 0, length: rawLen),
                alphaFactor: isDark ? 0.56 : 0.54
            )
        }

        out.append(ayahAttr)

        var markerRange = NSRange(location: out.length, length: 0)
        if includeInlineMarker {
            let mStart = out.length
            let leadSpace = NSAttributedString(string: "  ", attributes: [
                .font: font,
                .paragraphStyle: paragraphStyle,
                .quranAyahNumber: ayah.number
            ])
            out.append(leadSpace)

            let badgeAttachment = TranslationVerseBadgeCache.attachment(
                number: ayah.number,
                bodyFont: font,
                tintColor: isAudioActive ? audioAccentColor : markerColor,
                isActive: isAudioActive,
                isDimmed: hasOtherActiveAyahInPassage && !isAudioActive,
                isDark: isDark
            )
            let badgeStr = NSMutableAttributedString(attachment: badgeAttachment)
            badgeStr.addAttributes([
                .font: font,
                .paragraphStyle: paragraphStyle,
                .quranAyahNumber: ayah.number
            ], range: NSRange(location: 0, length: badgeStr.length))
            out.append(badgeStr)

            let trailSpace = NSAttributedString(string: " ", attributes: [
                .font: font,
                .paragraphStyle: paragraphStyle,
                .quranAyahNumber: ayah.number
            ])
            out.append(trailSpace)
            markerRange = NSRange(location: mStart, length: out.length - mStart)
        }

        let segment = ComposedAyahSegment(
            ayahNumber: ayah.number,
            textNSRange: NSRange(location: textStart, length: rawLen),
            rawAyahTextUTF16Length: rawLen,
            markerNSRange: markerRange
        )

        applyHighlightOverlay(to: out, segment: segment, highlights: highlights, activeDraft: activeDraft, isDark: isDark)

        if let hifz = hifzVeil, hifz.isEnabled, !hifz.fullyRevealedAyahs.contains(ayah.number) {
            let steps = hifz.revealedWordsByAyah[ayah.number] ?? 0
            let computed = QuranHifzWordTokenizer.veiledRanges(
                globalAyahNumber: ayah.globalNumber,
                rawText: rawText,
                style: hifz.style,
                revealedSteps: steps
            )
            for (offset, localRange) in computed.stillVeiled.enumerated() {
                let globalRange = NSRange(location: textStart + localRange.location, length: localRange.length)
                if NSMaxRange(globalRange) <= out.length {
                    out.addAttribute(.foregroundColor, value: UIColor.clear, range: globalRange)
                    out.removeAttribute(.backgroundColor, range: globalRange)
                    out.removeAttribute(.underlineStyle, range: globalRange)
                    out.addAttribute(
                        .quranHifzVeilPayload,
                        value: HifzVeiledWordPayload(ayahNumber: ayah.number, stepOffsetFromFrontier: offset),
                        range: globalRange
                    )
                }
            }
        }

        return (segment, activeWordGlobalRange, precomputedSpans)
    }

    static func buildArabicPassage(
        surahNumber: Int,
        ayahs: [Ayah],
        font: UIFont,
        markerFont: UIFont,
        baseColor: UIColor,
        markerColor: UIColor,
        bookmarkColor: UIColor,
        activeAyahNumber: Int?,
        activeWordPosition: Int?,
        liveWordSyncEnabled: Bool = false,
        lineSpacing: CGFloat,
        isDark: Bool,
        showTajwid: Bool,
        bookmarkedAyahNumbers: Set<Int>,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?,
        hifzVeil: PassageHifzVeilConfig? = nil
    ) -> (
        attributed: NSAttributedString,
        segments: [ComposedAyahSegment],
        activeWordRange: NSRange?,
        liveWordSpans: ActiveAudioAyahWordSpans?,
        fingerprint: Int,
        layoutFingerprint: Int
    ) {
        var layoutHasher = Hasher()
        layoutHasher.combine("ar-layout")
        layoutHasher.combine(surahNumber)
        layoutHasher.combine(ayahs.count)
        layoutHasher.combine(ayahs.first?.number ?? 0)
        layoutHasher.combine(ayahs.last?.number ?? 0)
        layoutHasher.combine(font.fontName)
        layoutHasher.combine(font.pointSize)
        layoutHasher.combine(markerFont.fontName)
        layoutHasher.combine(markerFont.pointSize)
        layoutHasher.combine(lineSpacing)
        let layoutFP = layoutHasher.finalize()

        var hasher = Hasher()
        hasher.combine(layoutFP)
        hasher.combine(isDark)
        hasher.combine(showTajwid)
        hasher.combine(activeAyahNumber)
        hasher.combine(liveWordSyncEnabled)
        if !liveWordSyncEnabled {
            hasher.combine(activeWordPosition)
        }
        for bm in bookmarkedAyahNumbers.sorted() { hasher.combine(bm) }
        hasher.combine(baseColor.description)
        for h in highlights {
            hasher.combine(h.id)
            hasher.combine(h.startUTF16Offset)
            hasher.combine(h.endUTF16Offset)
            hasher.combine(h.color.rawValue)
        }
        if let d = activeDraft, d.surahNumber == surahNumber, d.layer == .arabic {
            hasher.combine(d.id)
            hasher.combine(d.ayahNumber)
            hasher.combine(d.endAyahNumber)
            hasher.combine(d.startUTF16Offset)
            hasher.combine(d.endUTF16Offset)
            hasher.combine(d.color.rawValue)
        }
        if let hv = hifzVeil, hv.isEnabled {
            hasher.combine("hifz-on")
            hasher.combine(hv.style.rawValue)
            for a in ayahs {
                hasher.combine(hv.fullyRevealedAyahs.contains(a.number))
                hasher.combine(hv.revealedWordsByAyah[a.number] ?? 0)
            }
        }
        let fp = hasher.finalize()
        if let hit = lookupCache(fp) {
            return (hit.attributed, hit.segments, hit.activeWordRange, hit.liveWordSpans, fp, layoutFP)
        }

        let pStyle = buildParagraphStyle(isRTL: true, lineSpacing: lineSpacing)
        let out = NSMutableAttributedString()
        var segments: [ComposedAyahSegment] = []
        var activeWordRange: NSRange? = nil
        var liveWordSpans: ActiveAudioAyahWordSpans? = nil

        let hasActiveInGroup = (activeAyahNumber != nil && ayahs.contains(where: { $0.number == activeAyahNumber }))
        for (idx, ayah) in ayahs.enumerated() {
            let isAudioActive = (activeAyahNumber == ayah.number)
            let isMarked = bookmarkedAyahNumbers.contains(ayah.number)
            let result = appendArabicAyah(
                surahNumber: surahNumber,
                ayah: ayah,
                to: out,
                font: font,
                markerFont: markerFont,
                baseColor: baseColor,
                markerColor: isMarked ? bookmarkColor : markerColor,
                audioAccentColor: bookmarkColor,
                isAudioActive: isAudioActive,
                hasOtherActiveAyahInPassage: hasActiveInGroup && !isAudioActive && ayahs.count > 1,
                activeWordPosition: isAudioActive ? activeWordPosition : nil,
                liveWordSyncEnabled: isAudioActive && liveWordSyncEnabled,
                isDark: isDark,
                showTajwid: showTajwid,
                paragraphStyle: pStyle,
                highlights: highlights,
                activeDraft: activeDraft,
                hifzVeil: hifzVeil
            )
            segments.append(result.segment)
            if let wr = result.activeWordRange {
                activeWordRange = wr
            }
            if let ls = result.liveWordSpans {
                liveWordSpans = ls
            }
            if idx < ayahs.count - 1 {
                out.append(NSAttributedString(string: "  ", attributes: [
                    .font: font,
                    .foregroundColor: baseColor,
                    .paragraphStyle: pStyle
                ]))
            }
        }

        storeCache(fp, entry: CachedPassageEntry(attributed: out, segments: segments, activeWordRange: activeWordRange, liveWordSpans: liveWordSpans))
        return (out, segments, activeWordRange, liveWordSpans, fp, layoutFP)
    }

    static func buildTranslationPassage(
        surahNumber: Int,
        ayahs: [Ayah],
        language: AppLanguage,
        includeInlineMarkers: Bool,
        fontSize: CGFloat,
        baseColor: UIColor,
        markerColor: UIColor,
        bookmarkColor: UIColor,
        activeAyahNumber: Int?,
        activeWordPosition: Int?,
        liveWordSyncEnabled: Bool = false,
        wbwWordsByAyah: [Int: [QuranWordItem]],
        lineSpacing: CGFloat,
        isDark: Bool,
        bookmarkedAyahNumbers: Set<Int>,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?,
        hifzVeil: PassageHifzVeilConfig? = nil
    ) -> (
        attributed: NSAttributedString,
        segments: [ComposedAyahSegment],
        activeWordRange: NSRange?,
        liveWordSpans: ActiveAudioAyahWordSpans?,
        fingerprint: Int,
        layoutFingerprint: Int
    ) {
        var layoutHasher = Hasher()
        layoutHasher.combine("tr-layout")
        layoutHasher.combine(surahNumber)
        layoutHasher.combine(language.rawValue)
        layoutHasher.combine(ayahs.count)
        layoutHasher.combine(ayahs.first?.number ?? 0)
        layoutHasher.combine(ayahs.last?.number ?? 0)
        layoutHasher.combine(fontSize)
        layoutHasher.combine(lineSpacing)
        layoutHasher.combine(includeInlineMarkers)
        let layoutFP = layoutHasher.finalize()

        var hasher = Hasher()
        hasher.combine(layoutFP)
        hasher.combine(isDark)
        hasher.combine(activeAyahNumber)
        hasher.combine(liveWordSyncEnabled)
        if !liveWordSyncEnabled {
            hasher.combine(activeWordPosition)
        }
        for bm in bookmarkedAyahNumbers.sorted() { hasher.combine(bm) }
        hasher.combine(baseColor.description)
        for h in highlights {
            hasher.combine(h.id)
            hasher.combine(h.startUTF16Offset)
            hasher.combine(h.endUTF16Offset)
            hasher.combine(h.color.rawValue)
        }
        let targetLayer = HighlightTextLayer.translation(for: language)
        if let d = activeDraft, d.surahNumber == surahNumber, d.layer == targetLayer {
            hasher.combine(d.id)
            hasher.combine(d.ayahNumber)
            hasher.combine(d.endAyahNumber)
            hasher.combine(d.startUTF16Offset)
            hasher.combine(d.endUTF16Offset)
            hasher.combine(d.color.rawValue)
        }
        if let hv = hifzVeil, hv.isEnabled {
            hasher.combine("hifz-on")
            hasher.combine(hv.style.rawValue)
            for a in ayahs {
                hasher.combine(hv.fullyRevealedAyahs.contains(a.number))
                hasher.combine(hv.revealedWordsByAyah[a.number] ?? 0)
            }
        }
        let fp = hasher.finalize()
        if let hit = lookupCache(fp) {
            return (hit.attributed, hit.segments, hit.activeWordRange, hit.liveWordSpans, fp, layoutFP)
        }

        let pStyle = buildParagraphStyle(isRTL: false, lineSpacing: lineSpacing)
        let font = UIFont.systemFont(ofSize: fontSize, weight: .regular)
        let markerFont = UIFont.monospacedDigitSystemFont(ofSize: max(12.5, fontSize - 3.0), weight: .semibold)
        let out = NSMutableAttributedString()
        var segments: [ComposedAyahSegment] = []
        var activeWordRange: NSRange? = nil
        var liveWordSpans: ActiveAudioAyahWordSpans? = nil

        let hasActiveInGroup = (activeAyahNumber != nil && ayahs.contains(where: { $0.number == activeAyahNumber }))
        for (idx, ayah) in ayahs.enumerated() {
            let isAudioActive = (activeAyahNumber == ayah.number)
            let isMarked = bookmarkedAyahNumbers.contains(ayah.number)
            let result = appendTranslationAyah(
                surahNumber: surahNumber,
                ayah: ayah,
                language: language,
                includeInlineMarker: includeInlineMarkers,
                to: out,
                font: font,
                markerFont: markerFont,
                baseColor: baseColor,
                markerColor: isMarked ? bookmarkColor : markerColor,
                audioAccentColor: bookmarkColor,
                isAudioActive: isAudioActive,
                hasOtherActiveAyahInPassage: hasActiveInGroup && !isAudioActive && ayahs.count > 1,
                activeWordPosition: isAudioActive ? activeWordPosition : nil,
                liveWordSyncEnabled: isAudioActive && liveWordSyncEnabled,
                isDark: isDark,
                paragraphStyle: pStyle,
                highlights: highlights,
                activeDraft: activeDraft,
                wbwWords: wbwWordsByAyah[ayah.number],
                hifzVeil: hifzVeil
            )
            segments.append(result.segment)
            if let wr = result.activeWordRange {
                activeWordRange = wr
            }
            if let ls = result.liveWordSpans {
                liveWordSpans = ls
            }
            if idx < ayahs.count - 1 {
                out.append(NSAttributedString(string: "  ", attributes: [
                    .font: font,
                    .paragraphStyle: pStyle
                ]))
            }
        }

        storeCache(fp, entry: CachedPassageEntry(attributed: out, segments: segments, activeWordRange: activeWordRange, liveWordSpans: liveWordSpans))
        return (out, segments, activeWordRange, liveWordSpans, fp, layoutFP)
    }
}

// MARK: - Ornate Arabic-Mushaf Ayah Rosette Medallion Cache (Translation-Only Flow)

private enum TranslationVerseBadgeCache {
    private static let lock = NSLock()
    private static var imageCache: [String: (image: UIImage, bounds: CGRect)] = [:]

    static func attachment(
        number: Int,
        bodyFont: UIFont,
        tintColor: UIColor,
        isActive: Bool,
        isDimmed: Bool,
        isDark: Bool
    ) -> NSTextAttachment {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        tintColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        let colorHash = Int((r * 255).rounded()) << 16 | Int((g * 255).rounded()) << 8 | Int((b * 255).rounded())
        let fontPt = Int((bodyFont.pointSize * 2).rounded())
        let key = "rosette-\(number)-\(fontPt)-\(colorHash)-\(isActive ? 1 : 0)-\(isDimmed ? 1 : 0)-\(isDark ? 1 : 0)"

        lock.lock()
        if let hit = imageCache[key] {
            lock.unlock()
            let att = NSTextAttachment()
            att.image = hit.image
            att.bounds = hit.bounds
            return att
        }
        lock.unlock()

        let labelText = "\(number)"
        let numSize = max(10.0, min(13.0, bodyFont.pointSize * 0.68))
        // Classic serif/calligraphic numeral styling for authentic Mushaf character
        let baseNumFont = UIFont.monospacedDigitSystemFont(ofSize: numSize, weight: .bold)
        let numFont: UIFont = {
            if let serifDesc = baseNumFont.fontDescriptor.withDesign(.serif) {
                return UIFont(descriptor: serifDesc, size: numSize)
            }
            return baseNumFont
        }()

        let textAttrs: [NSAttributedString.Key: Any] = [.font: numFont]
        let textSize = (labelText as NSString).size(withAttributes: textAttrs)

        // Medallion geometry: circular 8-lobed Islamic Mushaf rosette (stretches gracefully into a cartouche for 3-digit numbers like 286)
        let coreDiameter = max(22.0, ceil(numSize + 11.5))
        let extraW = max(0.0, ceil(textSize.width - (coreDiameter - 10.5)))
        let wingSpan: CGFloat = 4.5
        let badgeH = coreDiameter + 2.0
        let badgeW = coreDiameter + extraW + wingSpan * 2.0 + 2.0
        let size = CGSize(width: badgeW, height: badgeH)

        let format = UIGraphicsImageRendererFormat()
        format.scale = 3.0
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: size, format: format).image { rendererCtx in
            let cg = rendererCtx.cgContext
            let alphaScale: CGFloat = isDimmed ? 0.50 : 1.0

            let outerStroke: UIColor
            let innerStroke: UIColor
            let fillTint: UIColor
            let textColor: UIColor

            if isActive {
                fillTint = tintColor.withAlphaComponent(isDark ? 0.90 : 0.88)
                outerStroke = tintColor
                innerStroke = (isDark ? UIColor.black : UIColor.white).withAlphaComponent(0.38)
                textColor = isDark ? UIColor(white: 0.07, alpha: 1.0) : .white
            } else {
                fillTint = tintColor.withAlphaComponent((isDark ? 0.17 : 0.11) * alphaScale)
                outerStroke = tintColor.withAlphaComponent((isDark ? 0.72 : 0.56) * alphaScale)
                innerStroke = tintColor.withAlphaComponent((isDark ? 0.36 : 0.26) * alphaScale)
                textColor = tintColor.withAlphaComponent((isDark ? 0.98 : 0.94) * alphaScale)
            }

            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            let halfExtra = extraW * 0.5
            let outerR = coreDiameter * 0.47
            let innerR = outerR - 2.35

            // Build 8-lobed scalloped Uthmani Mushaf rosette / cartouche path
            let rosettePath = UIBezierPath()
            if halfExtra < 0.5 {
                // Pure circular 8-petal Islamic scalloped rosette (Rub-el-Hizb floral contour)
                let lobes = 8
                let step = (.pi * 2.0) / CGFloat(lobes)
                let valleyR = outerR * 0.885
                let peakR = outerR * 1.035
                for i in 0..<lobes {
                    let a0 = CGFloat(i) * step - (.pi * 0.5)
                    let aMid = a0 + step * 0.5
                    let a1 = a0 + step
                    let p0 = CGPoint(x: center.x + cos(a0) * valleyR, y: center.y + sin(a0) * valleyR)
                    let ctrl = CGPoint(x: center.x + cos(aMid) * (peakR * 1.08), y: center.y + sin(aMid) * (peakR * 1.08))
                    let p1 = CGPoint(x: center.x + cos(a1) * valleyR, y: center.y + sin(a1) * valleyR)
                    if i == 0 {
                        rosettePath.move(to: p0)
                    }
                    rosettePath.addQuadCurve(to: p1, controlPoint: ctrl)
                }
                rosettePath.close()
            } else {
                // Extended Mughal/Mamluk scalloped cartouche for 3-digit verse numbers (100..286)
                let leftC = CGPoint(x: center.x - halfExtra, y: center.y)
                let rightC = CGPoint(x: center.x + halfExtra, y: center.y)
                let r = outerR * 0.94
                rosettePath.move(to: CGPoint(x: leftC.x, y: center.y - r))
                rosettePath.addQuadCurve(
                    to: CGPoint(x: rightC.x, y: center.y - r),
                    controlPoint: CGPoint(x: center.x, y: center.y - r - 1.6)
                )
                rosettePath.addArc(withCenter: rightC, radius: r, startAngle: -.pi * 0.5, endAngle: .pi * 0.5, clockwise: true)
                rosettePath.addQuadCurve(
                    to: CGPoint(x: leftC.x, y: center.y + r),
                    controlPoint: CGPoint(x: center.x, y: center.y + r + 1.6)
                )
                rosettePath.addArc(withCenter: leftC, radius: r, startAngle: .pi * 0.5, endAngle: .pi * 1.5, clockwise: true)
                rosettePath.close()
            }

            fillTint.setFill()
            rosettePath.fill()

            outerStroke.setStroke()
            rosettePath.lineWidth = isActive ? 1.15 : 0.95
            rosettePath.stroke()

            // Concentric fine inner Mushaf filigree ring
            let innerRect = CGRect(
                x: center.x - halfExtra - innerR,
                y: center.y - innerR,
                width: (innerR + halfExtra) * 2.0,
                height: innerR * 2.0
            )
            let innerPath = UIBezierPath(roundedRect: innerRect, cornerRadius: innerR)
            innerStroke.setStroke()
            innerPath.lineWidth = 0.65
            innerPath.stroke()

            // Left & right classical Arabic Mushaf marginalia finials (ornate diamond + pointed tip `﴿ ... ﴾` feel)
            let leftEdgeX = center.x - halfExtra - outerR
            let rightEdgeX = center.x + halfExtra + outerR
            for dir in [-1.0 as CGFloat, 1.0 as CGFloat] {
                let anchorX = dir < 0 ? leftEdgeX : rightEdgeX
                let diamondCx = anchorX + dir * 2.0
                let dPath = UIBezierPath()
                dPath.move(to: CGPoint(x: anchorX + dir * 0.3, y: center.y))
                dPath.addLine(to: CGPoint(x: diamondCx, y: center.y - 1.9))
                dPath.addLine(to: CGPoint(x: anchorX + dir * 4.1, y: center.y))
                dPath.addLine(to: CGPoint(x: diamondCx, y: center.y + 1.9))
                dPath.close()
                outerStroke.setFill()
                dPath.fill()

                // Tiny top & bottom cardinal pearl dots
                let dotR: CGFloat = 0.75
                cg.setFillColor(outerStroke.withAlphaComponent(0.75 * alphaScale).cgColor)
                cg.fillEllipse(in: CGRect(x: center.x - dotR, y: center.y - outerR - 1.15, width: dotR * 2, height: dotR * 2))
                cg.fillEllipse(in: CGRect(x: center.x - dotR, y: center.y + outerR - 0.35, width: dotR * 2, height: dotR * 2))
            }

            let drawAttrs: [NSAttributedString.Key: Any] = [
                .font: numFont,
                .foregroundColor: textColor
            ]
            let drawPt = CGPoint(
                x: (size.width - textSize.width) * 0.5,
                y: (size.height - textSize.height) * 0.5
            )
            (labelText as NSString).draw(at: drawPt, withAttributes: drawAttrs)
        }

        // Optical vertical alignment centered precisely on bodyFont's capHeight
        let yOffset = (bodyFont.capHeight - badgeH) * 0.5
        let bounds = CGRect(x: 0, y: yOffset, width: badgeW, height: badgeH)

        lock.lock()
        if imageCache.count > 720 {
            imageCache.removeAll(keepingCapacity: true)
        }
        imageCache[key] = (image, bounds)
        lock.unlock()

        let att = NSTextAttachment()
        att.image = image
        att.bounds = bounds
        return att
    }
}

// MARK: - Dedicated Topmost 100%-Opaque Recitation Ink Overlay (Draws Above _UITextContainerView!)

private final class AudioRecitationInkOverlayView: UIView {
    private let inkStorage = NSTextStorage()
    private let inkLayoutManager = NSLayoutManager()
    private let inkContainer = NSTextContainer(size: .zero)

    private var syncedSourceLength: Int = -1
    private var syncedAyahRange: NSRange = NSRange(location: NSNotFound, length: 0)
    private var syncedFillColor: UIColor = .clear
    private var syncedTextVersion: Int = -1
    private var preservesTajwidColors: Bool = false

    // Cached active-word layout geometry so 60Hz CADisplayLink draws continuously during 120Hz scroll with 0 per-frame TextKit queries!
    private var cachedWordCharRange: NSRange = NSRange(location: NSNotFound, length: 0)
    private var cachedWordGlyphRange: NSRange = NSRange(location: NSNotFound, length: 0)
    private var cachedWordLineRects: [CGRect] = []
    private var cachedWordDirtyRect: CGRect? = nil
    private var cachedTrailEndLocation: Int = -1
    private var cachedTrailGlyphRange: NSRange = NSRange(location: NSNotFound, length: 0)
    private var cachedTrailBounds: CGRect = .null

    private func invalidateCachedWordGeometry() {
        cachedWordCharRange = NSRange(location: NSNotFound, length: 0)
        cachedWordGlyphRange = NSRange(location: NSNotFound, length: 0)
        cachedWordLineRects.removeAll(keepingCapacity: true)
        cachedWordDirtyRect = nil
        cachedTrailEndLocation = -1
        cachedTrailGlyphRange = NSRange(location: NSNotFound, length: 0)
        cachedTrailBounds = .null
    }

    var textContainerInset: UIEdgeInsets = .zero
    var liveWordSpans: ActiveAudioAyahWordSpans? = nil
    var progressiveWordCharRange: NSRange? = nil
    var progressiveWordFill: CGFloat = 0
    var scrubberProgress: CGFloat = 0
    var progressiveFillColor: UIColor = .systemGreen
    var isPassageRTL: Bool = true
    var isDark: Bool = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        isOpaque = false
        contentMode = .redraw

        inkContainer.lineFragmentPadding = 0
        inkContainer.widthTracksTextView = false
        inkContainer.heightTracksTextView = false
        inkLayoutManager.addTextContainer(inkContainer)
        inkStorage.addLayoutManager(inkLayoutManager)
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func syncContainerGeometry(size: CGSize, inset: UIEdgeInsets) {
        let insetChanged = (textContainerInset != inset)
        textContainerInset = inset
        if insetChanged || abs(inkContainer.size.width - size.width) > 0.5 || abs(inkContainer.size.height - size.height) > 0.5 {
            inkContainer.size = size
            invalidateCachedWordGeometry()
            if !isHidden {
                setNeedsDisplay()
            }
        }
    }

    func clearOverlay() {
        guard !isHidden || inkStorage.length > 0 else { return }
        isHidden = true
        liveWordSpans = nil
        progressiveWordCharRange = nil
        progressiveWordFill = 0
        invalidateCachedWordGeometry()
        if inkStorage.length > 0 {
            inkStorage.setAttributedString(NSAttributedString())
        }
        syncedSourceLength = -1
        syncedTextVersion = -1
        syncedAyahRange = NSRange(location: NSNotFound, length: 0)
    }

    func syncActivePassage(
        sourceAttributed: NSAttributedString?,
        textVersion: Int,
        spans: ActiveAudioAyahWordSpans?,
        fillColor: UIColor,
        containerSize: CGSize,
        inset: UIEdgeInsets,
        isRTL: Bool,
        isDark: Bool
    ) {
        self.isPassageRTL = isRTL
        self.isDark = isDark
        self.progressiveFillColor = fillColor
        self.liveWordSpans = spans
        syncContainerGeometry(size: containerSize, inset: inset)

        guard let sourceAttributed,
              sourceAttributed.length > 0,
              let spans,
              spans.ayahTextNSRange.length > 0,
              NSMaxRange(spans.ayahTextNSRange) <= sourceAttributed.length else {
            clearOverlay()
            return
        }

        if isHidden {
            isHidden = false
        }

        let needsStorageRebuild = (syncedTextVersion != textVersion)
            || (syncedSourceLength != sourceAttributed.length)
            || (syncedAyahRange != spans.ayahTextNSRange)
        let colorChanged = !syncedFillColor.isEqual(fillColor)

        let tajwidEnabled = (sourceAttributed.attribute(
            .quranTajwidEnabled,
            at: spans.ayahTextNSRange.location,
            effectiveRange: nil
        ) as? Bool) == true
        self.preservesTajwidColors = tajwidEnabled

        if needsStorageRebuild {
            let copy = NSMutableAttributedString(attributedString: sourceAttributed)
            let full = NSRange(location: 0, length: copy.length)
            // Clear background highlights in overlay so underlying highlights are never double-darkened
            copy.removeAttribute(.backgroundColor, range: full)
            copy.removeAttribute(.underlineStyle, range: full)
            applyOverlayVividRecitationColors(
                in: copy,
                range: spans.ayahTextNSRange,
                fillColor: fillColor,
                tajwidEnabled: tajwidEnabled,
                isDark: isDark
            )
            inkStorage.setAttributedString(copy)
            inkLayoutManager.ensureLayout(for: inkContainer)
            invalidateCachedWordGeometry()
            syncedTextVersion = textVersion
            syncedSourceLength = sourceAttributed.length
            syncedAyahRange = spans.ayahTextNSRange
            syncedFillColor = fillColor
            setNeedsDisplay()
        } else if colorChanged {
            if NSMaxRange(spans.ayahTextNSRange) <= inkStorage.length {
                applyOverlayVividRecitationColors(
                    in: inkStorage,
                    range: spans.ayahTextNSRange,
                    fillColor: fillColor,
                    tajwidEnabled: tajwidEnabled,
                    isDark: isDark
                )
            }
            syncedFillColor = fillColor
            setNeedsDisplay()
        }
    }

    private func applyOverlayVividRecitationColors(
        in storage: NSMutableAttributedString,
        range: NSRange,
        fillColor: UIColor,
        tajwidEnabled: Bool,
        isDark: Bool
    ) {
        guard range.length > 0, NSMaxRange(range) <= storage.length else { return }
        guard tajwidEnabled else {
            storage.addAttribute(.foregroundColor, value: fillColor.withAlphaComponent(1.0), range: range)
            return
        }
        storage.enumerateAttributes(in: range, options: []) { attrs, subRange, _ in
            if let payload = attrs[.quranTajwidPayload] as? TajwidHitPayload {
                storage.addAttribute(
                    .foregroundColor,
                    value: UIColor(payload.rule.color(isDark: isDark)).withAlphaComponent(1.0),
                    range: subRange
                )
            } else if let existing = attrs[.foregroundColor] as? UIColor {
                storage.addAttribute(
                    .foregroundColor,
                    value: existing.withAlphaComponent(1.0),
                    range: subRange
                )
            } else {
                storage.addAttribute(
                    .foregroundColor,
                    value: fillColor.withAlphaComponent(1.0),
                    range: subRange
                )
            }
        }
    }

    private func ensureCachedWordGeometry(for charRange: NSRange) {
        if cachedWordCharRange == charRange && cachedWordGlyphRange.length > 0 {
            return
        }
        cachedWordCharRange = charRange
        cachedWordLineRects.removeAll(keepingCapacity: true)
        cachedWordDirtyRect = nil
        guard charRange.length > 0, NSMaxRange(charRange) <= inkStorage.length else {
            cachedWordGlyphRange = NSRange(location: NSNotFound, length: 0)
            return
        }
        let gRange = inkLayoutManager.glyphRange(forCharacterRange: charRange, actualCharacterRange: nil)
        cachedWordGlyphRange = gRange
        guard gRange.length > 0 else { return }
        let origin = CGPoint(x: textContainerInset.left, y: textContainerInset.top)
        inkLayoutManager.enumerateEnclosingRects(
            forGlyphRange: gRange,
            withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0),
            in: inkContainer
        ) { r, _ in
            if r.width > 0.5 && r.height > 0.5 {
                self.cachedWordLineRects.append(r.offsetBy(dx: origin.x, dy: origin.y))
            }
        }
        let bound = inkLayoutManager.boundingRect(forGlyphRange: gRange, in: inkContainer)
            .offsetBy(dx: origin.x, dy: origin.y)
        if cachedWordLineRects.isEmpty && bound.width > 0.5 {
            cachedWordLineRects = [bound]
        }
        let dirty = bound.insetBy(dx: -8, dy: -12)
        if dirty.width > 1 && dirty.height > 1 {
            cachedWordDirtyRect = dirty
        }
    }

    func dirtyBoundingRect(for charRange: NSRange) -> CGRect? {
        ensureCachedWordGeometry(for: charRange)
        return cachedWordDirtyRect
    }

    override func draw(_ rect: CGRect) {
        guard !isHidden,
              let ctx = UIGraphicsGetCurrentContext(),
              let spans = liveWordSpans else { return }

        let storageLen = inkStorage.length
        guard storageLen > 0, NSMaxRange(spans.ayahTextNSRange) <= storageLen else { return }

        let origin = CGPoint(x: textContainerInset.left, y: textContainerInset.top)

        let resolvedWordRange: NSRange? = {
            if let r = progressiveWordCharRange, r.length > 0, NSMaxRange(r) <= storageLen {
                return r
            }
            if scrubberProgress > 0.93 {
                return NSRange(location: NSMaxRange(spans.ayahTextNSRange), length: 0)
            }
            return spans.wordNSRanges.first(where: { $0.length > 0 && NSMaxRange($0) <= storageLen })
        }()

        let trailEndLocation = resolvedWordRange?.location ?? spans.ayahTextNSRange.location

        // 1. 100%-Opaque Already-Recited Trail Words (`ayahStart ..< activeWord.location`, cached O(1) per word boundary)
        if trailEndLocation > spans.ayahTextNSRange.location {
            if cachedTrailEndLocation != trailEndLocation {
                cachedTrailEndLocation = trailEndLocation
                let trailRange = NSRange(
                    location: spans.ayahTextNSRange.location,
                    length: min(storageLen - spans.ayahTextNSRange.location, trailEndLocation - spans.ayahTextNSRange.location)
                )
                if trailRange.length > 0 && NSMaxRange(trailRange) <= storageLen {
                    let tg = inkLayoutManager.glyphRange(forCharacterRange: trailRange, actualCharacterRange: nil)
                    cachedTrailGlyphRange = tg
                    cachedTrailBounds = tg.length > 0
                        ? inkLayoutManager.boundingRect(forGlyphRange: tg, in: inkContainer)
                            .offsetBy(dx: origin.x, dy: origin.y)
                            .insetBy(dx: -6, dy: -12)
                        : .null
                } else {
                    cachedTrailGlyphRange = NSRange(location: NSNotFound, length: 0)
                    cachedTrailBounds = .null
                }
            }
            if cachedTrailGlyphRange.length > 0 && !cachedTrailBounds.isNull && cachedTrailBounds.intersects(rect) {
                ctx.saveGState()
                inkLayoutManager.drawGlyphs(forGlyphRange: cachedTrailGlyphRange, at: origin)
                ctx.restoreGState()
            }
        }

        // 2. Active Spoken Word 100%-Opaque Letter-by-Letter Sweeping Fill (O(1) cached line rects!)
        guard let charRange = resolvedWordRange,
              charRange.length > 0,
              NSMaxRange(charRange) <= storageLen else { return }

        ensureCachedWordGeometry(for: charRange)
        let glyphRange = cachedWordGlyphRange
        let lineRects = cachedWordLineRects
        guard glyphRange.length > 0, !lineRects.isEmpty else { return }

        // Pure progressive letter-by-letter ink illumination (zero per-word rectangular highlight box!)
        let effectiveFill = (progressiveWordCharRange != nil)
            ? min(1.0, max(0.06, progressiveWordFill))
            : min(1.0, max(0.08, scrubberProgress))
        let totalWidth = lineRects.reduce(0) { $0 + $1.width }
        guard totalWidth > 0.5 else { return }

        var remainingFillWidth = totalWidth * effectiveFill
        let vPad: CGFloat = isPassageRTL ? 12.0 : 5.0

        for lr in lineRects {
            guard remainingFillWidth > 0.2 else { break }
            let takeW = min(lr.width, remainingFillWidth)
            let isPartialSegment = (takeW < lr.width - 0.5)
            let featherW: CGFloat = isPartialSegment ? min(8.0, max(3.0, lr.width * 0.18)) : 0.0
            let fullDrawRect = CGRect(
                x: lr.minX - 2.0,
                y: lr.minY - vPad,
                width: lr.width + 4.0,
                height: lr.height + vPad * 2
            )
            remainingFillWidth -= takeW
            guard fullDrawRect.intersects(rect) else { continue }

            ctx.saveGState()
            if !isPartialSegment {
                ctx.clip(to: fullDrawRect)
                inkLayoutManager.drawGlyphs(forGlyphRange: glyphRange, at: origin)
            } else {
                let clipExtent = min(lr.width + 2.0, takeW + featherW)
                let slice: CGRect = isPassageRTL
                    ? CGRect(x: lr.maxX - clipExtent, y: lr.minY - vPad, width: clipExtent + 2.0, height: lr.height + vPad * 2)
                    : CGRect(x: lr.minX - 2.0, y: lr.minY - vPad, width: clipExtent + 2.0, height: lr.height + vPad * 2)
                ctx.clip(to: slice)
                ctx.beginTransparencyLayer(in: slice, auxiliaryInfo: nil)
                inkLayoutManager.drawGlyphs(forGlyphRange: glyphRange, at: origin)
                ctx.setBlendMode(.destinationIn)
                let solidFrac = max(0.0, min(1.0, (clipExtent - featherW) / max(1.0, clipExtent)))
                let cSpace = CGColorSpaceCreateDeviceRGB()
                let maskColors = [
                    UIColor.black.cgColor,
                    UIColor.black.cgColor,
                    UIColor.black.withAlphaComponent(0.0).cgColor
                ] as CFArray
                let locs: [CGFloat] = [0.0, solidFrac, 1.0]
                if let grad = CGGradient(colorsSpace: cSpace, colors: maskColors, locations: locs) {
                    let startPt = isPassageRTL
                        ? CGPoint(x: lr.maxX, y: lr.midY)
                        : CGPoint(x: lr.minX, y: lr.midY)
                    let endPt = isPassageRTL
                        ? CGPoint(x: lr.maxX - clipExtent, y: lr.midY)
                        : CGPoint(x: lr.minX + clipExtent, y: lr.midY)
                    ctx.drawLinearGradient(grad, start: startPt, end: endPt, options: [.drawsBeforeStartLocation])
                }
                ctx.endTransparencyLayer()
            }
            ctx.restoreGState()
        }
    }
}

// MARK: - TextKit 1 UITextView With Native Selection Handles & Suppressed System Edit Menu

final class SelectablePassageTextView: UITextView {
    private let tk1LayoutManager: NSLayoutManager
    private let tk1TextContainer: NSTextContainer
    private let tk1TextStorage: NSTextStorage
    private let audioInkOverlay = AudioRecitationInkOverlayView(frame: .zero)
    private var attributedTextVersion: Int = 0

    override var attributedText: NSAttributedString! {
        didSet {
            attributedTextVersion &+= 1
        }
    }

    private var liveAudioWordSpans: ActiveAudioAyahWordSpans? = nil
    private var progressiveWordCharRange: NSRange? = nil
    private var progressiveWordFill: CGFloat = 0
    private var progressiveFillColor: UIColor = .systemBlue
    private var isPassageRTL: Bool = true
    var hasHifzVeiledWords: Bool = false {
        didSet {
            if oldValue != hasHifzVeiledWords {
                invalidateCachedVeiledCapsules()
                updateHifzDisplayLinkLifecycle()
                setNeedsDisplay()
            }
        }
    }
    var hifzIsDark: Bool = false
    var activeHifzScrubPoint: CGPoint? = nil

    private struct VeiledCapsuleDrawItem {
        let wordRange: NSRange
        let rect: CGRect
        let isFrontier: Bool
    }

    private struct HifzPopTransition {
        let charRange: NSRange
        let pillRect: CGRect
        let glyphBounds: CGRect
        let startTime: CFTimeInterval
        let duration: CFTimeInterval = 0.34
    }

    private var cachedVeiledCapsules: [VeiledCapsuleDrawItem]? = nil
    private var cachedCapsulesWidth: CGFloat = -1
    private var trackedVeiledCharRanges: [NSRange: CGRect] = [:]
    private var activePopTransitions: [HifzPopTransition] = []
    private var hifzDisplayLink: CADisplayLink? = nil
    private var audioSweepDisplayLink: CADisplayLink? = nil
    private var hifzPhaseTime: CFTimeInterval = CACurrentMediaTime()
    private weak var observedScrubber: QuranAudioScrubberState?
    private var fillCancellable: AnyCancellable?
    private var wordPosCancellable: AnyCancellable?

    init() {
        self.tk1TextStorage = NSTextStorage()
        self.tk1LayoutManager = NSLayoutManager()
        self.tk1TextContainer = NSTextContainer(size: .zero)
        tk1TextContainer.widthTracksTextView = true
        tk1TextContainer.heightTracksTextView = false
        tk1TextContainer.lineFragmentPadding = 0
        tk1LayoutManager.addTextContainer(tk1TextContainer)
        tk1TextStorage.addLayoutManager(tk1LayoutManager)

        super.init(frame: .zero, textContainer: tk1TextContainer)

        isEditable = false
        isSelectable = true
        isScrollEnabled = false
        backgroundColor = .clear
        isOpaque = false
        contentMode = .redraw
        textContainerInset = .zero
        dataDetectorTypes = []
        linkTextAttributes = [:]
        showsVerticalScrollIndicator = false
        showsHorizontalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        addSubview(audioInkOverlay)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        hifzDisplayLink?.invalidate()
        audioSweepDisplayLink?.invalidate()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateHifzDisplayLinkLifecycle()
        updateAudioSweepDisplayLinkLifecycle()
    }

    private func enclosingParentScrollView() -> UIScrollView? {
        var cursor = superview
        while let v = cursor {
            if let sv = v as? UIScrollView {
                return sv
            }
            cursor = v.superview
        }
        return nil
    }

    func lockParentScrollOffsetIfIdle(around action: () -> Void) {
        let parentSV = enclosingParentScrollView()
        let canPreserveOffset: Bool = {
            guard let sv = parentSV, sv.window != nil, sv.contentSize.height > 1 else { return false }
            return !sv.isTracking && !sv.isDragging && !sv.isDecelerating
        }()
        let savedOffset = canPreserveOffset ? parentSV?.contentOffset : nil
        action()
        guard let sv = parentSV, let saved = savedOffset else { return }
        if abs(sv.contentOffset.y - saved.y) > 0.5 || abs(sv.contentOffset.x - saved.x) > 0.5 {
            sv.setContentOffset(saved, animated: false)
        }
    }

    // Prevent UIKit UITextInteraction / first-responder focus from EVER yanking the parent SwiftUI ScrollView!
    override func scrollRangeToVisible(_ range: NSRange) {}

    override func scrollRectToVisible(_ rect: CGRect, animated: Bool) {}

    override func becomeFirstResponder() -> Bool {
        var result = false
        lockParentScrollOffsetIfIdle {
            result = super.becomeFirstResponder()
        }
        return result
    }

    override var selectedTextRange: UITextRange? {
        get { super.selectedTextRange }
        set {
            lockParentScrollOffsetIfIdle {
                super.selectedTextRange = newValue
            }
        }
    }

    private final class HifzDisplayLinkProxy: NSObject {
        weak var target: SelectablePassageTextView?
        init(_ target: SelectablePassageTextView) {
            self.target = target
            super.init()
        }
        @objc func tick(_ link: CADisplayLink) {
            target?.handleHifzDisplayTick(link)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if abs(bounds.width - cachedCapsulesWidth) > 0.5 {
            cachedVeiledCapsules = nil
        }
        if audioInkOverlay.frame != bounds {
            audioInkOverlay.frame = bounds
        }
        if subviews.last !== audioInkOverlay {
            bringSubviewToFront(audioInkOverlay)
        }
        audioInkOverlay.syncContainerGeometry(size: tk1TextContainer.size, inset: textContainerInset)
    }

    func invalidateCachedVeiledCapsules() {
        cachedVeiledCapsules = nil
    }

    private func updateHifzDisplayLinkLifecycle() {
        // ZERO steady-state CADisplayLink! Runs ONLY for 0.28s when a word pops open, then stops to 0.0% CPU!
        let shouldRun = (window != nil) && !activePopTransitions.isEmpty
        if shouldRun {
            if hifzDisplayLink == nil {
                let proxy = HifzDisplayLinkProxy(self)
                let link = CADisplayLink(target: proxy, selector: #selector(HifzDisplayLinkProxy.tick(_:)))
                link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
                link.add(to: .main, forMode: .common)
                hifzDisplayLink = link
            }
        } else {
            hifzDisplayLink?.invalidate()
            hifzDisplayLink = nil
            if !hasHifzVeiledWords && activePopTransitions.isEmpty {
                trackedVeiledCharRanges.removeAll()
                cachedVeiledCapsules = nil
            }
        }
    }

    private func handleHifzDisplayTick(_ link: CADisplayLink) {
        guard window != nil else {
            activePopTransitions.removeAll()
            updateHifzDisplayLinkLifecycle()
            return
        }
        hifzPhaseTime = link.timestamp
        var dirtyUnion = CGRect.null
        for pop in activePopTransitions {
            dirtyUnion = dirtyUnion.union(pop.glyphBounds.union(pop.pillRect).insetBy(dx: -8, dy: -10))
        }
        activePopTransitions.removeAll { (hifzPhaseTime - $0.startTime) >= $0.duration }
        if activePopTransitions.isEmpty {
            updateHifzDisplayLinkLifecycle()
        }
        if !dirtyUnion.isNull {
            setNeedsDisplay(dirtyUnion)
        } else {
            setNeedsDisplay()
        }
    }

    func snapshotTrackedVeiledRanges() -> [NSRange: CGRect] {
        if cachedVeiledCapsules == nil && hasHifzVeiledWords {
            _ = resolveVeiledCapsulesIfNeeded()
        }
        return trackedVeiledCharRanges
    }

    /// Triggers a crisp, snappy, zero-lag Apple-style Spring Pop on newly revealed words!
    func syncHifzTransitionBursts(previousRanges: [NSRange: CGRect]) {
        invalidateCachedVeiledCapsules()
        guard !previousRanges.isEmpty, tk1TextStorage.length > 0 else { return }
        var currentVeiled = Set<NSRange>()
        let full = NSRange(location: 0, length: tk1TextStorage.length)
        tk1TextStorage.enumerateAttribute(.quranHifzVeilPayload, in: full, options: []) { val, r, _ in
            if val is HifzVeiledWordPayload {
                currentVeiled.insert(r)
            }
        }
        let now = CACurrentMediaTime()
        let origin = CGPoint(x: textContainerInset.left, y: textContainerInset.top)
        tk1LayoutManager.ensureLayout(for: tk1TextContainer)
        var spawned = false
        for (oldRange, rect) in previousRanges where !currentVeiled.contains(oldRange) {
            guard rect.width > 3 && rect.height > 3 else { continue }
            let gRange = tk1LayoutManager.glyphRange(forCharacterRange: oldRange, actualCharacterRange: nil)
            let rawGlyphRect: CGRect = gRange.length > 0
                ? tk1LayoutManager.boundingRect(forGlyphRange: gRange, in: tk1TextContainer).offsetBy(dx: origin.x, dy: origin.y)
                : rect
            let safeGlyphBounds = rawGlyphRect.union(rect).insetBy(dx: -2.5, dy: -4.5)
            activePopTransitions.append(
                HifzPopTransition(
                    charRange: oldRange,
                    pillRect: rect,
                    glyphBounds: safeGlyphBounds,
                    startTime: now
                )
            )
            spawned = true
        }
        if spawned {
            if activePopTransitions.count > 16 {
                activePopTransitions.removeFirst(activePopTransitions.count - 16)
            }
            hifzPhaseTime = now
            updateHifzDisplayLinkLifecycle()
            setNeedsDisplay()
        }
    }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        false
    }

    override func buildMenu(with builder: any UIMenuBuilder) {
        super.buildMenu(with: builder)
        builder.remove(menu: .standardEdit)
        builder.remove(menu: .lookup)
        builder.remove(menu: .share)
        builder.remove(menu: .replace)
        builder.remove(menu: .learn)
        builder.remove(menu: .textStyle)
    }

    private final class AudioSweepDisplayLinkProxy: NSObject {
        weak var target: SelectablePassageTextView?
        init(_ target: SelectablePassageTextView) {
            self.target = target
            super.init()
        }
        @objc func tick(_ link: CADisplayLink) {
            target?.handleAudioSweepTick()
        }
    }

    private static func vividRecitationFillColor(from color: UIColor, isDark: Bool) -> UIColor {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if color.getHue(&h, saturation: &s, brightness: &b, alpha: &a) {
            if s < 0.14 {
                // Monochrome theme fallback (e.g. Ink): warm luminous gold so letter sweep is unmistakably vivid!
                return isDark
                    ? UIColor(red: 0.95, green: 0.77, blue: 0.36, alpha: 1.0)
                    : UIColor(red: 0.72, green: 0.46, blue: 0.08, alpha: 1.0)
            }
            return UIColor(
                hue: h,
                saturation: min(1.0, max(s * 1.28, s + 0.16)),
                brightness: isDark ? max(0.92, min(1.0, b * 1.15)) : min(0.70, max(0.42, b * 0.90)),
                alpha: 1.0
            )
        }
        return color.withAlphaComponent(1.0)
    }

    private func updateAudioSweepDisplayLinkLifecycle() {
        let isAdvancing = ((observedScrubber?.liveRate ?? 0) > 0.01) || (observedScrubber?.isActivelyAdvancing == true)
        let shouldRun = (window != nil)
            && (observedScrubber != nil)
            && (liveAudioWordSpans != nil || progressiveWordCharRange != nil)
            && isAdvancing
        if shouldRun {
            if audioSweepDisplayLink == nil {
                let proxy = AudioSweepDisplayLinkProxy(self)
                let link = CADisplayLink(target: proxy, selector: #selector(AudioSweepDisplayLinkProxy.tick(_:)))
                // 60Hz sub-word glyph fill is 0.4px/frame across a single Arabic word while cutting CTLine draw cost in half during 120Hz scrolling!
                link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
                link.add(to: .main, forMode: .common)
                audioSweepDisplayLink = link
            }
        } else {
            audioSweepDisplayLink?.invalidate()
            audioSweepDisplayLink = nil
        }
    }

    private func handleAudioSweepTick() {
        guard window != nil,
              let scrubber = observedScrubber else {
            updateAudioSweepDisplayLinkLifecycle()
            return
        }
        if scrubber.liveRate <= 0.01 && !scrubber.isActivelyAdvancing {
            updateAudioSweepDisplayLinkLifecycle()
            return
        }
        if QuranChromeOrchestrator.shared.activeDrawerCount > 0 {
            return
        }
        // Advance word range directly inside RunLoop.Mode.common CADisplayLink so UITrackingRunLoopMode scrolling NEVER pauses word transitions!
        if let spans = liveAudioWordSpans {
            let nextRange = spans.wordRange(forPosition: scrubber.activeWordPosition)
            if nextRange != progressiveWordCharRange {
                applyLiveWordPosition(scrubber.activeWordPosition)
            }
        }
        let nextFill = CGFloat(scrubber.interpolatedActiveWordFill())
        let nextProg = CGFloat(scrubber.progress)
        let prevProg = audioInkOverlay.scrubberProgress
        audioInkOverlay.scrubberProgress = nextProg
        let minStep: CGFloat = QuranChromeOrchestrator.shared.isAnyScrollActive ? 0.015 : 0.006
        if abs(nextFill - progressiveWordFill) >= minStep || (progressiveWordCharRange == nil && abs(nextProg - prevProg) >= minStep) {
            progressiveWordFill = nextFill
            audioInkOverlay.progressiveWordFill = nextFill
            let targetRange = progressiveWordCharRange ?? liveAudioWordSpans?.wordNSRanges.first
            if let targetRange, let dirty = audioInkOverlay.dirtyBoundingRect(for: targetRange) {
                audioInkOverlay.setNeedsDisplay(dirty)
            } else {
                audioInkOverlay.setNeedsDisplay()
            }
        }
    }

    @MainActor
    func bindAudioProgressiveFill(
        scrubber: QuranAudioScrubberState?,
        liveWordSpans: ActiveAudioAyahWordSpans? = nil,
        wordRange: NSRange?,
        fillColor: UIColor,
        isRTL: Bool,
        isDark: Bool = false
    ) {
        let vividColor = Self.vividRecitationFillColor(from: fillColor, isDark: isDark)
        progressiveFillColor = vividColor
        isPassageRTL = isRTL
        self.liveAudioWordSpans = liveWordSpans

        let resolvedWordRange = liveWordSpans?.wordRange(forPosition: scrubber?.activeWordPosition) ?? wordRange

        guard let scrubber, (liveWordSpans != nil || (resolvedWordRange != nil && resolvedWordRange!.length > 0)) else {
            fillCancellable?.cancel()
            fillCancellable = nil
            wordPosCancellable?.cancel()
            wordPosCancellable = nil
            observedScrubber = nil
            self.liveAudioWordSpans = nil
            progressiveWordCharRange = nil
            progressiveWordFill = 0
            audioInkOverlay.clearOverlay()
            updateAudioSweepDisplayLinkLifecycle()
            return
        }

        let syntheticSpans = liveWordSpans ?? resolvedWordRange.map {
            ActiveAudioAyahWordSpans(ayahTextNSRange: $0, wordNSRanges: [$0])
        }
        audioInkOverlay.syncActivePassage(
            sourceAttributed: attributedText,
            textVersion: attributedTextVersion,
            spans: syntheticSpans,
            fillColor: vividColor,
            containerSize: tk1TextContainer.size,
            inset: textContainerInset,
            isRTL: isRTL,
            isDark: isDark
        )
        if subviews.last !== audioInkOverlay {
            bringSubviewToFront(audioInkOverlay)
        }

        let rangeChanged = (progressiveWordCharRange != resolvedWordRange)
        progressiveWordCharRange = resolvedWordRange
        progressiveWordFill = CGFloat(scrubber.interpolatedActiveWordFill())
        audioInkOverlay.progressiveWordCharRange = resolvedWordRange
        audioInkOverlay.progressiveWordFill = progressiveWordFill
        audioInkOverlay.scrubberProgress = CGFloat(scrubber.progress)
        if rangeChanged {
            audioInkOverlay.setNeedsDisplay()
        }
        if observedScrubber !== scrubber || wordPosCancellable == nil {
            observedScrubber = scrubber
            fillCancellable?.cancel()
            fillCancellable = nil
            wordPosCancellable?.cancel()

            // Subscribe directly on @MainActor without `.receive(on: RunLoop.main)` (which freezes in UITrackingRunLoopMode during scroll!)
            wordPosCancellable = scrubber.$activeWordPosition
                .sink { [weak self] nextPos in
                    self?.applyLiveWordPosition(nextPos)
                }
        }
        updateAudioSweepDisplayLinkLifecycle()
    }

    @MainActor
    func tearDownLiveAudioBindings() {
        fillCancellable?.cancel()
        fillCancellable = nil
        wordPosCancellable?.cancel()
        wordPosCancellable = nil
        observedScrubber = nil
        liveAudioWordSpans = nil
        progressiveWordCharRange = nil
        progressiveWordFill = 0
        activePopTransitions.removeAll()
        hifzDisplayLink?.invalidate()
        hifzDisplayLink = nil
        audioSweepDisplayLink?.invalidate()
        audioSweepDisplayLink = nil
        audioInkOverlay.clearOverlay()
    }

    private func applyLiveWordPosition(_ nextPos: Int?) {
        guard window != nil, let spans = liveAudioWordSpans else { return }
        let nextRange = spans.wordRange(forPosition: nextPos)
        guard nextRange != progressiveWordCharRange else { return }
        let oldRect = progressiveWordCharRange.flatMap { audioInkOverlay.dirtyBoundingRect(for: $0) }
        progressiveWordCharRange = nextRange
        progressiveWordFill = CGFloat(observedScrubber?.interpolatedActiveWordFill() ?? 0)
        audioInkOverlay.progressiveWordCharRange = nextRange
        audioInkOverlay.progressiveWordFill = progressiveWordFill
        audioInkOverlay.scrubberProgress = CGFloat(observedScrubber?.progress ?? 0)
        updateAudioSweepDisplayLinkLifecycle()
        let newRect = nextRange.flatMap { audioInkOverlay.dirtyBoundingRect(for: $0) }
        if let oldRect, let newRect {
            audioInkOverlay.setNeedsDisplay(oldRect.union(newRect))
        } else if let r = newRect ?? oldRect {
            audioInkOverlay.setNeedsDisplay(r)
        } else {
            audioInkOverlay.setNeedsDisplay()
        }
    }

    private func applyLiveFill(_ nextFill: CGFloat) {
        guard window != nil else { return }
        updateAudioSweepDisplayLinkLifecycle()
        let clamped = min(1.0, max(0.0, nextFill))
        audioInkOverlay.scrubberProgress = CGFloat(observedScrubber?.progress ?? 0)
        guard abs(clamped - progressiveWordFill) >= 0.012 else { return }
        progressiveWordFill = clamped
        audioInkOverlay.progressiveWordFill = clamped

        let targetRange = progressiveWordCharRange ?? liveAudioWordSpans?.wordNSRanges.first
        if let targetRange,
           let dirty = audioInkOverlay.dirtyBoundingRect(for: targetRange) {
            audioInkOverlay.setNeedsDisplay(dirty)
        } else {
            audioInkOverlay.setNeedsDisplay()
        }
    }

    override func draw(_ rect: CGRect) {
        if activePopTransitions.isEmpty {
            super.draw(rect)
        } else if let ctx = UIGraphicsGetCurrentContext() {
            // Mask out unveiling word glyph bounds cleanly so harakat/maddah never double-draw or get clipped!
            ctx.saveGState()
            let clipPath = UIBezierPath(rect: bounds)
            for pop in activePopTransitions where (hifzPhaseTime - pop.startTime) < pop.duration {
                clipPath.append(UIBezierPath(rect: pop.glyphBounds))
            }
            clipPath.usesEvenOddFillRule = true
            clipPath.addClip()
            super.draw(rect)
            ctx.restoreGState()
        } else {
            super.draw(rect)
        }

        if (hasHifzVeiledWords || !activePopTransitions.isEmpty), let ctx = UIGraphicsGetCurrentContext() {
            drawHifzCleanCapsulesAndPops(in: rect, ctx: ctx)
        }
    }

    private func resolveVeiledCapsulesIfNeeded() -> [VeiledCapsuleDrawItem] {
        if let cached = cachedVeiledCapsules, abs(bounds.width - cachedCapsulesWidth) <= 0.5 {
            return cached
        }
        let totalLen = tk1TextStorage.length
        guard totalLen > 0, hasHifzVeiledWords, bounds.width > 4 else {
            trackedVeiledCharRanges.removeAll()
            cachedVeiledCapsules = []
            cachedCapsulesWidth = bounds.width
            return []
        }

        tk1LayoutManager.ensureLayout(for: tk1TextContainer)
        let origin = CGPoint(x: textContainerInset.left, y: textContainerInset.top)
        let fullRange = NSRange(location: 0, length: totalLen)

        var revealedExclusionRects: [CGRect] = []
        let nsStr = tk1TextStorage.string as NSString
        let wsSet = CharacterSet.whitespacesAndNewlines

        tk1TextStorage.enumerateAttribute(.quranHifzVeilPayload, in: fullRange, options: []) { val, spanRange, _ in
            guard !(val is HifzVeiledWordPayload), spanRange.length > 0 else { return }
            var cursor = spanRange.location
            let end = NSMaxRange(spanRange)
            while cursor < end {
                while cursor < end, let sc = UnicodeScalar(nsStr.character(at: cursor)), wsSet.contains(sc) {
                    cursor += 1
                }
                let wStart = cursor
                while cursor < end {
                    if let sc = UnicodeScalar(nsStr.character(at: cursor)), wsSet.contains(sc) { break }
                    cursor += 1
                }
                if cursor > wStart {
                    let wRange = NSRange(location: wStart, length: cursor - wStart)
                    let gRange = tk1LayoutManager.glyphRange(forCharacterRange: wRange, actualCharacterRange: nil)
                    if gRange.length > 0 {
                        tk1LayoutManager.enumerateEnclosingRects(
                            forGlyphRange: gRange,
                            withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0),
                            in: tk1TextContainer
                        ) { enc, _ in
                            if enc.width > 1 && enc.height > 1 {
                                revealedExclusionRects.append(
                                    enc.offsetBy(dx: origin.x, dy: origin.y).insetBy(dx: -1.4, dy: -2.0)
                                )
                            }
                        }
                    }
                }
            }
        }

        var capsulesByLineY: [Int: [VeiledCapsuleDrawItem]] = [:]
        tk1TextStorage.enumerateAttribute(.quranHifzVeilPayload, in: fullRange, options: []) { val, wordRange, _ in
            guard let payload = val as? HifzVeiledWordPayload, wordRange.length > 0 else { return }
            let gRange = tk1LayoutManager.glyphRange(forCharacterRange: wordRange, actualCharacterRange: nil)
            guard gRange.length > 0 else { return }

            let lineFrag = tk1LayoutManager.lineFragmentUsedRect(forGlyphAt: gRange.location, effectiveRange: nil)
                .offsetBy(dx: origin.x, dy: origin.y)
            let sampleFont = (tk1TextStorage.attribute(.font, at: wordRange.location, effectiveRange: nil) as? UIFont)
                ?? UIFont.systemFont(ofSize: isPassageRTL ? 28 : 15)

            let bandH: CGFloat = isPassageRTL
                ? min(23.5, max(16.0, sampleFont.pointSize * 0.68))
                : min(19.0, max(13.5, sampleFont.pointSize * 1.12))
            let bandMidY = lineFrag.midY + (isPassageRTL ? 1.5 : 0.0)
            let lineKey = Int((bandMidY * 0.5).rounded())

            tk1LayoutManager.enumerateEnclosingRects(
                forGlyphRange: gRange,
                withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0),
                in: tk1TextContainer
            ) { enc, _ in
                guard enc.width > 1.5 && enc.height > 1.5 else { return }
                var r = enc.offsetBy(dx: origin.x, dy: origin.y)
                let insetX = min(2.2, max(1.0, r.width * 0.08))
                r = CGRect(
                    x: r.minX + insetX,
                    y: bandMidY - bandH * 0.5,
                    width: max(8.0, r.width - insetX * 2.0),
                    height: bandH
                )

                for rev in revealedExclusionRects where abs(rev.midY - r.midY) < bandH * 0.85 && r.intersects(rev) {
                    if r.midX < rev.midX {
                        let newMaxX = min(r.maxX, rev.minX - 1.5)
                        r.size.width = max(0, newMaxX - r.minX)
                    } else {
                        let newMinX = max(r.minX, rev.maxX + 1.5)
                        let newW = max(0, r.maxX - newMinX)
                        r.origin.x = newMinX
                        r.size.width = newW
                    }
                }

                guard r.width >= 6.5 else { return }
                capsulesByLineY[lineKey, default: []].append(
                    VeiledCapsuleDrawItem(
                        wordRange: wordRange,
                        rect: r,
                        isFrontier: payload.stepOffsetFromFrontier == 0
                    )
                )
            }
        }

        var finalCapsules: [VeiledCapsuleDrawItem] = []
        var nextTracked: [NSRange: CGRect] = [:]
        for (_, lineItems) in capsulesByLineY {
            let sorted = lineItems.sorted { $0.rect.minX < $1.rect.minX }
            var adjusted: [VeiledCapsuleDrawItem] = []
            for item in sorted {
                var curRect = item.rect
                if var prev = adjusted.last, prev.rect.maxX + 2.6 > curRect.minX {
                    let mid = (prev.rect.maxX + curRect.minX) * 0.5
                    let prevW = max(6.0, (mid - 1.3) - prev.rect.minX)
                    prev = VeiledCapsuleDrawItem(
                        wordRange: prev.wordRange,
                        rect: CGRect(x: prev.rect.minX, y: prev.rect.minY, width: prevW, height: prev.rect.height),
                        isFrontier: prev.isFrontier
                    )
                    adjusted[adjusted.count - 1] = prev
                    let newMinX = mid + 1.3
                    curRect = CGRect(
                        x: newMinX,
                        y: curRect.minY,
                        width: max(6.0, curRect.maxX - newMinX),
                        height: curRect.height
                    )
                }
                if curRect.width >= 6.0 {
                    let built = VeiledCapsuleDrawItem(wordRange: item.wordRange, rect: curRect, isFrontier: item.isFrontier)
                    adjusted.append(built)
                    nextTracked[item.wordRange] = curRect
                }
            }
            finalCapsules.append(contentsOf: adjusted)
        }

        trackedVeiledCharRanges = nextTracked
        cachedVeiledCapsules = finalCapsules
        cachedCapsulesWidth = bounds.width
        return finalCapsules
    }

    private func drawHifzCleanCapsulesAndPops(in dirtyRect: CGRect, ctx: CGContext) {
        let accentColor = progressiveFillColor
        let neutralInk = hifzIsDark ? UIColor(white: 0.94, alpha: 1.0) : UIColor(white: 0.12, alpha: 1.0)

        // 1. Serene Optical Frosted-Ink Veiled Capsules (0.0% Idle CPU, Zero Cartoon Borders!)
        if hasHifzVeiledWords {
            let capsules = resolveVeiledCapsulesIfNeeded()
            ctx.saveGState()
            for cap in capsules {
                let pillRect = cap.rect
                guard pillRect.intersects(dirtyRect) else { continue }
                let cr = pillRect.height * 0.5
                let pillPath = UIBezierPath(roundedRect: pillRect, cornerRadius: cr)

                if cap.isFrontier {
                    accentColor.withAlphaComponent(hifzIsDark ? 0.16 : 0.11).setFill()
                    pillPath.fill()

                    accentColor.withAlphaComponent(hifzIsDark ? 0.28 : 0.20).setStroke()
                    pillPath.lineWidth = 0.65
                    pillPath.stroke()
                } else {
                    neutralInk.withAlphaComponent(hifzIsDark ? 0.10 : 0.068).setFill()
                    pillPath.fill()

                    neutralInk.withAlphaComponent(hifzIsDark ? 0.13 : 0.085).setStroke()
                    pillPath.lineWidth = 0.5
                    pillPath.stroke()
                }
            }
            ctx.restoreGState()
        }

        // 2. Native Optical Directional Calligraphic Wavefront Unveil (120Hz, Zero Rubbery Scale Bounce!)
        if !activePopTransitions.isEmpty {
            let t = hifzPhaseTime
            let origin = CGPoint(x: textContainerInset.left, y: textContainerInset.top)
            let totalLen = tk1TextStorage.length

            ctx.saveGState()
            for pop in activePopTransitions {
                let elapsed = max(0.0, t - pop.startTime)
                let p = min(1.0, CGFloat(elapsed / pop.duration))
                guard p < 1.0 else { continue }

                let r = pop.pillRect
                let gb = pop.glyphBounds
                guard gb.insetBy(dx: -6, dy: -8).intersects(dirtyRect) else { continue }

                // Quintic optical ease-out curve
                let ease = 1.0 - pow(1.0 - p, 3.1)

                // A) Receding frosted veil parting smoothly in reading direction (RTL for Arabic, LTR for Latin)
                if p < 0.78 {
                    let veilP = min(1.0, p / 0.78)
                    let veilEase = 1.0 - pow(1.0 - veilP, 2.5)
                    let remainingFraction = max(0.0, 1.0 - veilEase)
                    let remW = r.width * remainingFraction
                    if remW >= 3.5 {
                        let remX = isPassageRTL ? r.minX : (r.maxX - remW)
                        let remRect = CGRect(x: remX, y: r.minY, width: remW, height: r.height)
                        let remPath = UIBezierPath(roundedRect: remRect, cornerRadius: min(r.height * 0.5, remW * 0.5))
                        let veilAlpha = (hifzIsDark ? 0.16 : 0.11) * pow(1.0 - veilP, 1.35)
                        accentColor.withAlphaComponent(veilAlpha).setFill()
                        remPath.fill()
                    }
                }

                // B) Smooth directional optical ink materialization + subtle 1.6pt -> 0.0pt calligraphic settle
                if NSMaxRange(pop.charRange) <= totalLen {
                    let gRange = tk1LayoutManager.glyphRange(forCharacterRange: pop.charRange, actualCharacterRange: nil)
                    if gRange.length > 0 {
                        let settleY = (1.0 - ease) * 1.6
                        let spanW = max(1.0, gb.width)
                        // Sweep a soft feathered wavefront across 128% of glyph width so trailing edge reaches 1.0 cleanly
                        let waveTravel = ease * 1.28
                        let coreCoverage = min(1.0, max(0.0, waveTravel - 0.18))
                        let featherEnd = min(1.0, waveTravel)

                        // Draw fully-materialized core region behind the wavefront
                        if coreCoverage > 0.01 {
                            let coreW = spanW * coreCoverage
                            let coreX = isPassageRTL ? (gb.maxX - coreW) : gb.minX
                            ctx.saveGState()
                            ctx.clip(to: CGRect(x: coreX, y: gb.minY, width: coreW, height: gb.height))
                            ctx.setAlpha(min(1.0, 0.30 + ease * 0.70))
                            ctx.translateBy(x: 0, y: settleY)
                            tk1LayoutManager.drawGlyphs(forGlyphRange: gRange, at: origin)
                            ctx.restoreGState()
                        }

                        // Draw soft feathered leading wavefront band
                        if featherEnd > coreCoverage + 0.01 {
                            let bandW = spanW * (featherEnd - coreCoverage)
                            let bandX = isPassageRTL
                                ? (gb.maxX - spanW * featherEnd)
                                : (gb.minX + spanW * coreCoverage)
                            ctx.saveGState()
                            ctx.clip(to: CGRect(x: bandX, y: gb.minY, width: bandW, height: gb.height))
                            ctx.setAlpha(min(1.0, 0.16 + ease * 0.56))
                            ctx.translateBy(x: 0, y: settleY * 1.25)
                            tk1LayoutManager.drawGlyphs(forGlyphRange: gRange, at: origin)
                            ctx.restoreGState()
                        }
                    }
                }
            }
            ctx.restoreGState()
        }
    }
}

// MARK: - Off-Main-Thread Mushaf +/-2 Page Tajwid Prefetcher Actor

actor MushafRenderPrefetcher {
    static let shared = MushafRenderPrefetcher()

    private var activeTask: Task<Void, Never>? = nil
    private var lastPrefetchedSignature: String = ""

    func schedulePrefetch(surahNumber: Int, allAyahs: [Ayah], centerPage: Int, showTajwid: Bool) {
        let sig = "\(surahNumber)|\(centerPage)|\(showTajwid)"
        guard sig != lastPrefetchedSignature else { return }
        lastPrefetchedSignature = sig

        activeTask?.cancel()
        guard showTajwid else { return }

        let minPage = max(1, centerPage - 1)
        let maxPage = min(604, centerPage + 2)
        let windowAyahs = allAyahs.filter { $0.page >= minPage && $0.page <= maxPage }
        guard !windowAyahs.isEmpty else { return }

        activeTask = Task.detached(priority: .utility) {
            for ayah in windowAyahs {
                if Task.isCancelled { return }
                _ = QuranTajwidEngine.analyzeCached(globalNumber: ayah.globalNumber, text: ayah.arabic)
            }
        }
    }
}

// MARK: - SwiftUI Bridge (`QuranSelectableTextView`)

struct QuranSelectableTextView: UIViewRepresentable {
    let surahNumber: Int
    let layer: HighlightTextLayer
    let attributedText: NSAttributedString
    let segments: [ComposedAyahSegment]
    var activeAudioWordRange: NSRange? = nil
    var liveAudioWordSpans: ActiveAudioAyahWordSpans? = nil
    var audioScrubber: QuranAudioScrubberState? = nil
    let fingerprint: Int
    var layoutFingerprint: Int? = nil
    let selectionTint: Color
    var isDark: Bool = false
    var hifzVeilActive: Bool = false
    var onAdvanceHifzWord: ((Int, Int) -> Void)? = nil
    @ObservedObject var selectionController: ReaderTextSelectionController
    let onTapHighlight: (UUID) -> Void
    let onTapTajwid: ((Int, TajwidRule, String) -> Void)?
    let onTapAyah: (Int) -> Void
    var onTapEmptyCanvas: (() -> Void)? = nil

    static func dismantleUIView(_ uiView: SelectablePassageTextView, coordinator: Coordinator) {
        uiView.tearDownLiveAudioBindings()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> SelectablePassageTextView {
        let tv = SelectablePassageTextView()
        tv.delegate = context.coordinator
        tv.tintColor = UIColor(selectionTint)
        tv.hifzIsDark = isDark
        tv.hasHifzVeiledWords = hifzVeilActive
        context.coordinator.segments = segments
        context.coordinator.lastFingerprint = fingerprint
        context.coordinator.lastLayoutFingerprint = layoutFingerprint ?? fingerprint
        context.coordinator.lastClearToken = selectionController.clearToken
        context.coordinator.isUpdatingProgrammatically = true
        tv.attributedText = attributedText
        context.coordinator.isUpdatingProgrammatically = false
        tv.bindAudioProgressiveFill(
            scrubber: audioScrubber,
            liveWordSpans: liveAudioWordSpans,
            wordRange: activeAudioWordRange,
            fillColor: UIColor(selectionTint),
            isRTL: layer.isArabic,
            isDark: isDark
        )

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.cancelsTouchesInView = false
        tap.delegate = context.coordinator
        tv.addGestureRecognizer(tap)

        let scrubPan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleHifzScrubPan(_:)))
        scrubPan.maximumNumberOfTouches = 1
        scrubPan.delegate = context.coordinator
        context.coordinator.hifzScrubPan = scrubPan
        tv.addGestureRecognizer(scrubPan)
        return tv
    }

    func updateUIView(_ uiView: SelectablePassageTextView, context: Context) {
        let coord = context.coordinator
        coord.parent = self
        coord.segments = segments
        let effectiveLayoutFP = layoutFingerprint ?? fingerprint
        uiView.tintColor = UIColor(selectionTint)
        uiView.hifzIsDark = isDark
        if uiView.hasHifzVeiledWords != hifzVeilActive {
            uiView.hasHifzVeiledWords = hifzVeilActive
            uiView.setNeedsDisplay()
        }
        uiView.isSelectable = !hifzVeilActive

        // Reset native selection when controller signals clear (save / delete / dismiss)
        if coord.lastClearToken != selectionController.clearToken {
            coord.lastClearToken = selectionController.clearToken
            if uiView.selectedRange.length > 0 {
                coord.isUpdatingProgrammatically = true
                uiView.selectedRange = NSRange(location: 0, length: 0)
                coord.isUpdatingProgrammatically = false
            }
            if uiView.isFirstResponder {
                uiView.resignFirstResponder()
            }
        }

        // Only replace attributedText when visual fingerprint genuinely changed (preserves active drag handles!).
        // Do NOT call `sv.setContentOffset` inside `updateUIView` — `SelectablePassageTextView` has `isScrollEnabled = false`
        // and no-op `scrollRectToVisible`, and mutating parent `contentOffset` during layout corrupts `UIHostingScrollView`!
        let fingerprintChanged = (coord.lastFingerprint != fingerprint)
        if fingerprintChanged {
            coord.lastFingerprint = fingerprint
            let layoutChanged = (coord.lastLayoutFingerprint != effectiveLayoutFP)
            coord.lastLayoutFingerprint = effectiveLayoutFP
            let previousVeiledSnapshot = uiView.snapshotTrackedVeiledRanges()
            let savedSelection = uiView.selectedRange
            UIView.performWithoutAnimation {
                coord.isUpdatingProgrammatically = true
                uiView.attributedText = attributedText
                if savedSelection.length > 0 && NSMaxRange(savedSelection) <= uiView.attributedText.length {
                    uiView.selectedRange = savedSelection
                }
                coord.isUpdatingProgrammatically = false
            }
            if layoutChanged {
                coord.cachedSizeWidth = -1
            }
            uiView.syncHifzTransitionBursts(previousRanges: previousVeiledSnapshot)
            uiView.setNeedsDisplay()
            uiView.bindAudioProgressiveFill(
                scrubber: audioScrubber,
                liveWordSpans: liveAudioWordSpans,
                wordRange: activeAudioWordRange,
                fillColor: UIColor(selectionTint),
                isRTL: layer.isArabic,
                isDark: isDark
            )
        } else {
            uiView.bindAudioProgressiveFill(
                scrubber: audioScrubber,
                liveWordSpans: liveAudioWordSpans,
                wordRange: activeAudioWordRange,
                fillColor: UIColor(selectionTint),
                isRTL: layer.isArabic,
                isDark: isDark
            )
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: SelectablePassageTextView, context: Context) -> CGSize? {
        let fallbackColumnWidth = max(220, min(QuranDeviceMetrics.readerColumnMaxWidth, QuranDeviceMetrics.screenBounds.width) - 40)
        let rawWidth = proposal.width ?? (uiView.bounds.width > 1 ? uiView.bounds.width : fallbackColumnWidth)
        guard rawWidth.isFinite && rawWidth > 1 else { return nil }
        let proposedWidth = rawWidth
        let roundedW = proposedWidth.rounded(.toNearestOrEven)
        let coord = context.coordinator
        let effectiveLayoutFP = layoutFingerprint ?? fingerprint

        if coord.cachedSizeFingerprint == effectiveLayoutFP && abs(coord.cachedSizeWidth - roundedW) < 0.5 {
            return CGSize(width: proposedWidth, height: coord.cachedSizeHeight)
        }

        let tc = uiView.textContainer
        tc.size = CGSize(width: proposedWidth, height: .greatestFiniteMagnitude)
        let lm = uiView.layoutManager
        lm.ensureLayout(for: tc)
        let used = lm.usedRect(for: tc)
        let measuredH = max(18, ceil(used.height))

        coord.cachedSizeFingerprint = effectiveLayoutFP
        coord.cachedSizeWidth = roundedW
        coord.cachedSizeHeight = measuredH
        return CGSize(width: proposedWidth, height: measuredH)
    }

    final class Coordinator: NSObject, UITextViewDelegate, UIGestureRecognizerDelegate {
        var parent: QuranSelectableTextView
        var segments: [ComposedAyahSegment] = []
        var lastFingerprint: Int = 0
        var lastLayoutFingerprint: Int = 0
        var lastClearToken: Int = 0
        var isUpdatingProgrammatically: Bool = false

        var cachedSizeFingerprint: Int = 0
        var cachedSizeWidth: CGFloat = -1
        var cachedSizeHeight: CGFloat = 0

        weak var hifzScrubPan: UIPanGestureRecognizer?
        private var scrubActiveAyahNumber: Int? = nil
        private var scrubLastPoint: CGPoint = .zero
        private var scrubAccumulatedDistance: CGFloat = 0
        private var scrubDidRevealInitialWord: Bool = false

        init(parent: QuranSelectableTextView) {
            self.parent = parent
        }

        func textView(_ textView: UITextView, editMenuForTextIn range: NSRange, suggestedActions: [UIMenuElement]) -> UIMenu? {
            UIMenu(title: "", children: [])
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            guard !isUpdatingProgrammatically else { return }
            let sel = textView.selectedRange
            // CRITICAL: Do NOT wipe activeDraft when sel.length == 0 so tapping the Note TextField keeps the bar & draft alive!
            guard sel.length > 0, !segments.isEmpty else { return }

            let selStart = sel.location
            let selEnd = NSMaxRange(sel)
            let fullNS = textView.attributedText.string as NSString

            // Determine overlapping ayah segments
            let overlapping = segments.filter { seg in
                let segFullStart = seg.textNSRange.location
                let segFullEnd = max(NSMaxRange(seg.textNSRange), NSMaxRange(seg.markerNSRange))
                return selStart < segFullEnd && selEnd > segFullStart
            }
            guard let firstSeg = overlapping.first, let lastSeg = overlapping.last else { return }

            let rawStart = max(0, min(firstSeg.rawAyahTextUTF16Length, selStart - firstSeg.textNSRange.location))
            let rawEnd = max(0, min(lastSeg.rawAyahTextUTF16Length, selEnd - lastSeg.textNSRange.location))

            // Slice clean selected text, avoiding ornate ayah marker when only one ayah is selected
            let extractRange: NSRange
            if firstSeg.ayahNumber == lastSeg.ayahNumber {
                let s = firstSeg.textNSRange.location + rawStart
                let e = firstSeg.textNSRange.location + rawEnd
                if e > s && e <= fullNS.length {
                    extractRange = NSRange(location: s, length: e - s)
                } else {
                    extractRange = NSRange(location: firstSeg.textNSRange.location, length: min(firstSeg.rawAyahTextUTF16Length, fullNS.length - firstSeg.textNSRange.location))
                }
            } else {
                let s = max(0, min(fullNS.length, selStart))
                let e = max(s, min(fullNS.length, selEnd))
                extractRange = NSRange(location: s, length: e - s)
            }

            let extracted = fullNS.substring(with: extractRange)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !extracted.isEmpty else { return }

            let finalStartOffset: Int
            let finalEndOffset: Int
            if firstSeg.ayahNumber == lastSeg.ayahNumber && rawEnd <= rawStart {
                finalStartOffset = 0
                finalEndOffset = firstSeg.rawAyahTextUTF16Length
            } else {
                finalStartOffset = rawStart
                finalEndOffset = rawEnd > 0 ? rawEnd : lastSeg.rawAyahTextUTF16Length
            }

            let surah = parent.surahNumber
            let layer = parent.layer
            let controller = parent.selectionController
            Task { @MainActor in
                controller.updateFromNativeSelection(
                    surah: surah,
                    ayah: firstSeg.ayahNumber,
                    endAyah: lastSeg.ayahNumber,
                    layer: layer,
                    startOffset: finalStartOffset,
                    endOffset: finalEndOffset,
                    selectedText: extracted
                )
            }
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            if gestureRecognizer === hifzScrubPan {
                guard parent.hifzVeilActive,
                      parent.onAdvanceHifzWord != nil,
                      let pan = gestureRecognizer as? UIPanGestureRecognizer,
                      let tv = pan.view as? SelectablePassageTextView else {
                    return false
                }
                let vel = pan.velocity(in: tv)
                // Strictly horizontal rub/swipe -> vertical scroll passes 100% natively to UIScrollView at 120fps!
                guard abs(vel.x) > abs(vel.y) * 1.08 else { return false }
                let pt = pan.location(in: tv)
                return resolveVeiledAyahNear(point: pt, in: tv) != nil
            }
            return true
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            if gestureRecognizer === hifzScrubPan || otherGestureRecognizer === hifzScrubPan {
                return false
            }
            return true
        }

        private func resolveVeiledAyahNear(point rawPt: CGPoint, in tv: SelectablePassageTextView) -> Int? {
            guard let attrText = tv.attributedText, attrText.length > 0 else { return nil }
            var pt = rawPt
            pt.x -= tv.textContainerInset.left
            pt.y -= tv.textContainerInset.top
            let lm = tv.layoutManager
            let tc = tv.textContainer
            let glyphIndex = lm.glyphIndex(for: pt, in: tc)
            let charIndex = lm.characterIndexForGlyph(at: glyphIndex)
            guard charIndex >= 0 && charIndex < attrText.length else { return nil }

            let targetAyah = (attrText.attribute(.quranAyahNumber, at: charIndex, effectiveRange: nil) as? Int)
                ?? segments.first?.ayahNumber
            guard let targetAyah,
                  let seg = segments.first(where: { $0.ayahNumber == targetAyah }) else { return nil }

            var foundVeiled = false
            let checkRange = NSIntersectionRange(seg.textNSRange, NSRange(location: 0, length: attrText.length))
            if checkRange.length > 0 {
                attrText.enumerateAttribute(.quranHifzVeilPayload, in: checkRange, options: []) { val, _, stop in
                    if val is HifzVeiledWordPayload {
                        foundVeiled = true
                        stop.pointee = true
                    }
                }
            }
            return foundVeiled ? targetAyah : nil
        }

        @objc func handleHifzScrubPan(_ pan: UIPanGestureRecognizer) {
            guard let tv = pan.view as? SelectablePassageTextView,
                  let onAdvance = parent.onAdvanceHifzWord else { return }

            let pt = pan.location(in: tv)
            switch pan.state {
            case .began:
                tv.activeHifzScrubPoint = pt
                scrubActiveAyahNumber = resolveVeiledAyahNear(point: pt, in: tv)
                scrubLastPoint = pt
                scrubAccumulatedDistance = 0
                scrubDidRevealInitialWord = false

            case .changed:
                tv.activeHifzScrubPoint = pt
                if let hoveredAyah = resolveVeiledAyahNear(point: pt, in: tv) {
                    scrubActiveAyahNumber = hoveredAyah
                }
                guard let ayahNum = scrubActiveAyahNumber else { return }
                let dx = abs(pt.x - scrubLastPoint.x)
                let dy = abs(pt.y - scrubLastPoint.y)
                scrubLastPoint = pt
                scrubAccumulatedDistance += dx + dy * 0.25

                if !scrubDidRevealInitialWord && scrubAccumulatedDistance >= 10.0 {
                    scrubDidRevealInitialWord = true
                    scrubAccumulatedDistance = 0
                    QuranHaptics.selection()
                    onAdvance(ayahNum, 1)
                } else if scrubDidRevealInitialWord && scrubAccumulatedDistance >= 22.0 {
                    let steps = max(1, Int(scrubAccumulatedDistance / 22.0))
                    scrubAccumulatedDistance = scrubAccumulatedDistance.truncatingRemainder(dividingBy: 22.0)
                    QuranHaptics.selection()
                    onAdvance(ayahNum, steps)
                }

            default:
                tv.activeHifzScrubPoint = nil
                scrubActiveAyahNumber = nil
                scrubAccumulatedDistance = 0
                scrubDidRevealInitialWord = false
            }
        }

        @objc func handleTap(_ gr: UITapGestureRecognizer) {
            guard gr.state == .ended, let tv = gr.view as? SelectablePassageTextView else { return }

            // If user taps anywhere while an active highlight studio is open, check if they tapped a DIFFERENT existing highlight;
            // otherwise clear selection & dismiss the highlight studio cleanly!
            if let openDraft = parent.selectionController.activeDraft {
                if tv.selectedRange.length > 0 {
                    isUpdatingProgrammatically = true
                    tv.selectedRange = NSRange(location: 0, length: 0)
                    isUpdatingProgrammatically = false
                }
                if tv.isFirstResponder {
                    tv.resignFirstResponder()
                }
                if let attrText = tv.attributedText, attrText.length > 0 {
                    var checkPt = gr.location(in: tv)
                    checkPt.x -= tv.textContainerInset.left
                    checkPt.y -= tv.textContainerInset.top
                    let lm = tv.layoutManager
                    let tc = tv.textContainer
                    let gIdx = lm.glyphIndex(for: checkPt, in: tc)
                    let gRect = lm.boundingRect(forGlyphRange: NSRange(location: gIdx, length: 1), in: tc).insetBy(dx: -10, dy: -8)
                    if gRect.contains(checkPt) {
                        let cIdx = lm.characterIndexForGlyph(at: gIdx)
                        if cIdx >= 0 && cIdx < attrText.length,
                           let tappedHID = attrText.attribute(.quranHighlightID, at: cIdx, effectiveRange: nil) as? UUID,
                           tappedHID != openDraft.id {
                            if let win = tv.window {
                                parent.selectionController.recordTapAnchor(tv.convert(checkPt, to: win))
                            }
                            parent.onTapHighlight(tappedHID)
                            return
                        }
                    }
                }
                parent.onTapEmptyCanvas?()
                return
            }

            // If user taps while handles are open, dismiss the native selection cleanly
            if tv.selectedRange.length > 0 {
                isUpdatingProgrammatically = true
                tv.selectedRange = NSRange(location: 0, length: 0)
                isUpdatingProgrammatically = false
                if tv.isFirstResponder { tv.resignFirstResponder() }
                let controller = parent.selectionController
                Task { @MainActor in
                    controller.clearSelection()
                }
                return
            }

            // Never leave an invisible 0-length caret first-responder active on a plain tap (prevents UIKit scroll-to-responder jumps!)
            if tv.isFirstResponder && tv.selectedRange.length == 0 {
                tv.resignFirstResponder()
            }

            guard let attrText = tv.attributedText, attrText.length > 0 else {
                parent.onTapEmptyCanvas?()
                return
            }

            var pt = gr.location(in: tv)
            pt.x -= tv.textContainerInset.left
            pt.y -= tv.textContainerInset.top

            let lm = tv.layoutManager
            let tc = tv.textContainer
            let glyphIndex = lm.glyphIndex(for: pt, in: tc)
            let glyphRect = lm.boundingRect(forGlyphRange: NSRange(location: glyphIndex, length: 1), in: tc)
            let hitExpanded = glyphRect.insetBy(dx: -10, dy: -8)

            guard hitExpanded.contains(pt) else {
                parent.onTapEmptyCanvas?()
                return
            }

            let charIndex = lm.characterIndexForGlyph(at: glyphIndex)
            guard charIndex >= 0 && charIndex < attrText.length else {
                parent.onTapEmptyCanvas?()
                return
            }

            var effectiveAttrRange = NSRange(location: charIndex, length: 1)
            let attrs = attrText.attributes(at: charIndex, effectiveRange: &effectiveAttrRange)

            // 0. If Hifz Invisible Ink veil is active on this ayah, a quick tap reveals the NEXT veiled word sequentially!
            if parent.hifzVeilActive, let onAdvance = parent.onAdvanceHifzWord {
                if let veilPayload = attrs[.quranHifzVeilPayload] as? HifzVeiledWordPayload {
                    QuranHaptics.selection()
                    onAdvance(veilPayload.ayahNumber, 1)
                    return
                }
                if let veiledAyah = resolveVeiledAyahNear(point: gr.location(in: tv), in: tv) {
                    QuranHaptics.selection()
                    onAdvance(veiledAyah, 1)
                    return
                }
            }

            // 1. Existing saved highlight tapped -> open bottom-docked Liquid Glass Comment Card
            if let highlightID = attrs[.quranHighlightID] as? UUID {
                if let win = tv.window {
                    let globalPt = tv.convert(pt, to: win)
                    parent.selectionController.recordTapAnchor(globalPt)
                }
                parent.onTapHighlight(highlightID)
                return
            }

            // 2. Tajwid rule span tapped -> compute exact single-line glyph box & sprout native Liquid Glass Bubble Droplet
            if let tajwid = attrs[.quranTajwidPayload] as? TajwidHitPayload,
               let onTapTajwid = parent.onTapTajwid {
                if let win = tv.window {
                    let spanGlyphs = lm.glyphRange(forCharacterRange: effectiveAttrRange, actualCharacterRange: nil)
                    var lineGlyphRange = NSRange(location: glyphIndex, length: 1)
                    _ = lm.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: &lineGlyphRange)
                    let sameLineSpan = NSIntersectionRange(spanGlyphs, lineGlyphRange)
                    let targetGlyphs = sameLineSpan.length > 0 ? sameLineSpan : NSRange(location: glyphIndex, length: 1)
                    let spanRectInTC = lm.boundingRect(forGlyphRange: targetGlyphs, in: tc)
                    let spanRectInTV = spanRectInTC.offsetBy(
                        dx: tv.textContainerInset.left,
                        dy: tv.textContainerInset.top
                    )
                    let spanGlobalRect = win.convert(spanRectInTV, from: tv)
                    if spanGlobalRect.width > 0.5 && spanGlobalRect.height > 0.5 {
                        parent.selectionController.recordTajwidSpanRect(spanGlobalRect)
                    }
                }
                onTapTajwid(tajwid.ayahNumber, tajwid.rule, tajwid.snippet)
                return
            }

            // 3. Plain verse text tapped -> do NOT pop open AyahActionSheet (only explicit 3-dot button opens it!)
            parent.onTapEmptyCanvas?()
        }
    }
}

