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

    func recordTapAnchor(_ globalPoint: CGPoint) {
        pendingTapAnchorGlobal = globalPoint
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

private struct TajwidHitPayload: Equatable {
    let ayahNumber: Int
    let rule: TajwidRule
    let snippet: String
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
                ranges.append(NSRange(location: start, length: idx - start))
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
    }

    private static let cacheLock = NSLock()
    private static var passageCache: [Int: CachedPassageEntry] = [:]

    private static func lookupCache(_ fp: Int) -> CachedPassageEntry? {
        cacheLock.lock()
        defer { cacheLock.unlock() }
        return passageCache[fp]
    }

    private static func storeCache(_ fp: Int, entry: CachedPassageEntry) {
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
                        value: UIColor(red: r, green: g, blue: b, alpha: max(0.24, a * alphaFactor)),
                        range: subRange
                    )
                } else {
                    attr.addAttribute(.foregroundColor, value: uiColor.withAlphaComponent(alphaFactor), range: subRange)
                }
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
        isDark: Bool,
        showTajwid: Bool,
        paragraphStyle: NSParagraphStyle,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?,
        hifzVeil: PassageHifzVeilConfig? = nil
    ) -> (segment: ComposedAyahSegment, activeWordRange: NSRange?) {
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

        // Distinct, easy-to-find progressive word-by-word ink (zero rectangular background blocks!):
        // 1) Surrounding non-active verses in multi-verse passages gently calm so the reciting verse stands out immediately.
        // 2) Already-spoken words (0..<uStart) light up in vivid `audioAccentColor` trail ink.
        // 3) Active + upcoming words (uStart..<rawLen) soften to low-contrast outline so `draw(_:)` sweeps vivid accent ink cleanly across the active word glyphs!
        var activeWordGlobalRange: NSRange? = nil
        if let pos = activeWordPosition,
           let wRange = QuranTajwidEngine.wordCharacterRange(in: rawText, wordPosition: pos) {
            let uStart = charIndexToUTF16Offset(chars, charIndex: wRange.lowerBound)
            let uEnd = charIndexToUTF16Offset(chars, charIndex: wRange.upperBound)
            let len = uEnd - uStart
            if len > 0 && uEnd <= rawLen {
                if uStart > 0 {
                    ayahAttr.addAttribute(
                        .foregroundColor,
                        value: audioAccentColor,
                        range: NSRange(location: 0, length: uStart)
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
            ayahAttr.addAttribute(.foregroundColor, value: audioAccentColor, range: NSRange(location: 0, length: rawLen))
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

        return (segment, activeWordGlobalRange)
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
        isDark: Bool,
        paragraphStyle: NSParagraphStyle,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?,
        wbwWords: [QuranWordItem]?,
        hifzVeil: PassageHifzVeilConfig? = nil
    ) -> (segment: ComposedAyahSegment, activeWordRange: NSRange?) {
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
        if isAudioActive,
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
            let markerStr = "  ﴿\(ayah.number)﴾"
            let mStart = out.length
            let resolvedMarker: UIColor = isAudioActive ? audioAccentColor : (hasOtherActiveAyahInPassage ? markerColor.withAlphaComponent(0.45) : markerColor)
            let markerAttrs: [NSAttributedString.Key: Any] = [
                .font: markerFont,
                .foregroundColor: resolvedMarker,
                .paragraphStyle: paragraphStyle,
                .quranAyahNumber: ayah.number
            ]
            let markerAttr = NSMutableAttributedString(string: markerStr, attributes: markerAttrs)
            out.append(markerAttr)
            markerRange = NSRange(location: mStart, length: markerAttr.length)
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

        return (segment, activeWordGlobalRange)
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
        lineSpacing: CGFloat,
        isDark: Bool,
        showTajwid: Bool,
        bookmarkedAyahNumbers: Set<Int>,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?,
        hifzVeil: PassageHifzVeilConfig? = nil
    ) -> (attributed: NSAttributedString, segments: [ComposedAyahSegment], activeWordRange: NSRange?, fingerprint: Int) {
        var hasher = Hasher()
        hasher.combine("ar")
        hasher.combine(surahNumber)
        hasher.combine(ayahs.count)
        hasher.combine(ayahs.first?.number ?? 0)
        hasher.combine(ayahs.last?.number ?? 0)
        hasher.combine(font.fontName)
        hasher.combine(font.pointSize)
        hasher.combine(lineSpacing)
        hasher.combine(isDark)
        hasher.combine(showTajwid)
        hasher.combine(activeAyahNumber)
        hasher.combine(activeWordPosition)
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
            return (hit.attributed, hit.segments, hit.activeWordRange, fp)
        }

        let pStyle = buildParagraphStyle(isRTL: true, lineSpacing: lineSpacing)
        let out = NSMutableAttributedString()
        var segments: [ComposedAyahSegment] = []
        var activeWordRange: NSRange? = nil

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
            if idx < ayahs.count - 1 {
                out.append(NSAttributedString(string: "  ", attributes: [
                    .font: font,
                    .foregroundColor: baseColor,
                    .paragraphStyle: pStyle
                ]))
            }
        }

        storeCache(fp, entry: CachedPassageEntry(attributed: out, segments: segments, activeWordRange: activeWordRange))
        return (out, segments, activeWordRange, fp)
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
        wbwWordsByAyah: [Int: [QuranWordItem]],
        lineSpacing: CGFloat,
        isDark: Bool,
        bookmarkedAyahNumbers: Set<Int>,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?,
        hifzVeil: PassageHifzVeilConfig? = nil
    ) -> (attributed: NSAttributedString, segments: [ComposedAyahSegment], activeWordRange: NSRange?, fingerprint: Int) {
        var hasher = Hasher()
        hasher.combine("tr")
        hasher.combine(surahNumber)
        hasher.combine(language.rawValue)
        hasher.combine(ayahs.count)
        hasher.combine(ayahs.first?.number ?? 0)
        hasher.combine(ayahs.last?.number ?? 0)
        hasher.combine(fontSize)
        hasher.combine(lineSpacing)
        hasher.combine(includeInlineMarkers)
        hasher.combine(isDark)
        hasher.combine(activeAyahNumber)
        hasher.combine(activeWordPosition)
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
            return (hit.attributed, hit.segments, hit.activeWordRange, fp)
        }

        let pStyle = buildParagraphStyle(isRTL: false, lineSpacing: lineSpacing)
        let font = UIFont.systemFont(ofSize: fontSize, weight: .regular)
        let markerFont = UIFont.monospacedDigitSystemFont(ofSize: max(12.5, fontSize - 3.0), weight: .semibold)
        let out = NSMutableAttributedString()
        var segments: [ComposedAyahSegment] = []
        var activeWordRange: NSRange? = nil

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
            if idx < ayahs.count - 1 {
                out.append(NSAttributedString(string: "   ", attributes: [
                    .font: font,
                    .paragraphStyle: pStyle
                ]))
            }
        }

        storeCache(fp, entry: CachedPassageEntry(attributed: out, segments: segments, activeWordRange: activeWordRange))
        return (out, segments, activeWordRange, fp)
    }
}

// MARK: - TextKit 1 UITextView With Native Selection Handles & Suppressed System Edit Menu

final class SelectablePassageTextView: UITextView {
    private let tk1LayoutManager: NSLayoutManager
    private let tk1TextContainer: NSTextContainer
    private let tk1TextStorage: NSTextStorage

    private var progressiveWordCharRange: NSRange? = nil
    private var progressiveWordFill: CGFloat = 0
    private var progressiveFillColor: UIColor = .systemBlue
    private var isPassageRTL: Bool = true
    var hasHifzVeiledWords: Bool = false
    var hifzIsDark: Bool = false
    private weak var observedScrubber: QuranAudioScrubberState?
    private var fillCancellable: AnyCancellable?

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
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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

    @MainActor
    func bindAudioProgressiveFill(
        scrubber: QuranAudioScrubberState?,
        wordRange: NSRange?,
        fillColor: UIColor,
        isRTL: Bool
    ) {
        progressiveFillColor = fillColor
        isPassageRTL = isRTL

        guard let scrubber, let wordRange, wordRange.length > 0 else {
            let hadPrevious = (progressiveWordCharRange != nil)
            fillCancellable?.cancel()
            fillCancellable = nil
            observedScrubber = nil
            progressiveWordCharRange = nil
            progressiveWordFill = 0
            if hadPrevious {
                setNeedsDisplay()
            }
            return
        }

        let rangeChanged = (progressiveWordCharRange != wordRange)
        progressiveWordCharRange = wordRange
        progressiveWordFill = CGFloat(scrubber.activeWordFill)
        if rangeChanged {
            setNeedsDisplay()
        }

        if observedScrubber !== scrubber || fillCancellable == nil {
            observedScrubber = scrubber
            fillCancellable?.cancel()
            fillCancellable = scrubber.$activeWordFill
                .receive(on: RunLoop.main)
                .sink { [weak self] nextFill in
                    self?.applyLiveFill(CGFloat(nextFill))
                }
        }
    }

    private func applyLiveFill(_ nextFill: CGFloat) {
        guard window != nil else { return }
        let clamped = min(1.0, max(0.0, nextFill))
        guard abs(clamped - progressiveWordFill) >= 0.028 else { return }
        progressiveWordFill = clamped

        if let charRange = progressiveWordCharRange,
           charRange.length > 0,
           NSMaxRange(charRange) <= tk1TextStorage.length {
            let gRange = tk1LayoutManager.glyphRange(forCharacterRange: charRange, actualCharacterRange: nil)
            let dirty = tk1LayoutManager.boundingRect(forGlyphRange: gRange, in: tk1TextContainer)
                .offsetBy(dx: textContainerInset.left, dy: textContainerInset.top)
                .insetBy(dx: -4, dy: -8)
            if dirty.width > 1 && dirty.height > 1 {
                setNeedsDisplay(dirty)
                return
            }
        }
    }

    override func draw(_ rect: CGRect) {
        super.draw(rect)

        if hasHifzVeiledWords, let ctx = UIGraphicsGetCurrentContext() {
            drawHifzInvisibleInkVeils(in: rect, ctx: ctx)
        }

        guard let charRange = progressiveWordCharRange,
              charRange.length > 0,
              progressiveWordFill > 0.004,
              NSMaxRange(charRange) <= tk1TextStorage.length,
              let ctx = UIGraphicsGetCurrentContext() else { return }

        let glyphRange = tk1LayoutManager.glyphRange(forCharacterRange: charRange, actualCharacterRange: nil)
        guard glyphRange.length > 0 else { return }

        let origin = CGPoint(x: textContainerInset.left, y: textContainerInset.top)
        var lineRects: [CGRect] = []
        tk1LayoutManager.enumerateEnclosingRects(
            forGlyphRange: glyphRange,
            withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0),
            in: tk1TextContainer
        ) { r, _ in
            if r.width > 0.5 && r.height > 0.5 {
                lineRects.append(r.offsetBy(dx: origin.x, dy: origin.y))
            }
        }
        if lineRects.isEmpty {
            let fallback = tk1LayoutManager.boundingRect(forGlyphRange: glyphRange, in: tk1TextContainer)
                .offsetBy(dx: origin.x, dy: origin.y)
            if fallback.width > 0.5 { lineRects = [fallback] }
        }
        guard !lineRects.isEmpty else { return }

        let clampedFill = min(1.0, max(0.0, progressiveWordFill))
        let totalWidth = lineRects.reduce(0) { $0 + $1.width }
        guard totalWidth > 0.5 else { return }

        var remainingFillWidth = totalWidth * clampedFill
        let clipPath = CGMutablePath()
        var unionRect = CGRect.null
        let vPad: CGFloat = isPassageRTL ? 10.0 : 4.0

        for lr in lineRects {
            guard remainingFillWidth > 0.2 else { break }
            let takeW = min(lr.width, remainingFillWidth)
            let slice: CGRect
            if isPassageRTL {
                slice = CGRect(
                    x: lr.maxX - takeW - 0.5,
                    y: lr.minY - vPad,
                    width: takeW + 1.5,
                    height: lr.height + vPad * 2
                )
            } else {
                slice = CGRect(
                    x: lr.minX - 0.5,
                    y: lr.minY - vPad,
                    width: takeW + 1.5,
                    height: lr.height + vPad * 2
                )
            }
            clipPath.addRect(slice)
            unionRect = unionRect.union(slice)
            remainingFillWidth -= takeW
        }

        guard !unionRect.isNull, unionRect.intersects(rect) else { return }

        ctx.saveGState()
        ctx.addPath(clipPath)
        ctx.clip()
        ctx.beginTransparencyLayer(in: unionRect, auxiliaryInfo: nil)
        tk1LayoutManager.drawGlyphs(forGlyphRange: glyphRange, at: origin)
        ctx.setBlendMode(.sourceIn)
        progressiveFillColor.setFill()
        ctx.fill(unionRect)
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }

    private func drawHifzInvisibleInkVeils(in dirtyRect: CGRect, ctx: CGContext) {
        let totalLen = tk1TextStorage.length
        guard totalLen > 0 else { return }
        let origin = CGPoint(x: textContainerInset.left, y: textContainerInset.top)
        let localRect = dirtyRect.offsetBy(dx: -origin.x, dy: -origin.y).insetBy(dx: -8, dy: -14)
        let visGlyphs = tk1LayoutManager.glyphRange(forBoundingRect: localRect, in: tk1TextContainer)
        guard visGlyphs.length > 0 else { return }
        let visChars = tk1LayoutManager.characterRange(forGlyphRange: visGlyphs, actualCharacterRange: nil)
        let safeRange = NSIntersectionRange(visChars, NSRange(location: 0, length: totalLen))
        guard safeRange.length > 0 else { return }

        let accentColor = progressiveFillColor
        let neutralInk = hifzIsDark ? UIColor(white: 0.88, alpha: 1.0) : UIColor(white: 0.22, alpha: 1.0)

        ctx.saveGState()
        tk1TextStorage.enumerateAttribute(.quranHifzVeilPayload, in: safeRange, options: []) { val, wordRange, _ in
            guard let payload = val as? HifzVeiledWordPayload, wordRange.length > 0 else { return }
            let gRange = tk1LayoutManager.glyphRange(forCharacterRange: wordRange, actualCharacterRange: nil)
            guard gRange.length > 0 else { return }
            let rawBox = tk1LayoutManager.boundingRect(forGlyphRange: gRange, in: tk1TextContainer)
                .offsetBy(dx: origin.x, dy: origin.y)
            guard rawBox.width > 1 && rawBox.height > 1 else { return }

            let pillH: CGFloat = isPassageRTL
                ? min(rawBox.height * 0.56, 26.0)
                : min(rawBox.height * 0.78, 19.5)
            let pillW = max(14.0, rawBox.width + 3.0)
            let pillRect = CGRect(
                x: rawBox.midX - pillW * 0.5,
                y: rawBox.midY - pillH * 0.5 + (isPassageRTL ? 2.0 : 0.5),
                width: pillW,
                height: max(13.0, pillH)
            )
            guard pillRect.intersects(dirtyRect) else { return }

            let isNextWord = (payload.stepOffsetFromFrontier == 0)
            let cr = min(8.0, pillRect.height * 0.42)
            let pillPath = UIBezierPath(roundedRect: pillRect, cornerRadius: cr)

            // 1. Soft translucent Invisible Ink mist base
            let baseFill = isNextWord
                ? accentColor.withAlphaComponent(hifzIsDark ? 0.17 : 0.12)
                : neutralInk.withAlphaComponent(hifzIsDark ? 0.11 : 0.075)
            baseFill.setFill()
            pillPath.fill()

            if isNextWord {
                accentColor.withAlphaComponent(hifzIsDark ? 0.30 : 0.24).setStroke()
                pillPath.lineWidth = 0.8
                pillPath.stroke()
            }

            // 2. Dense deterministic iMessage Invisible Ink micro-speckle particles
            let spacingX: CGFloat = 4.2
            let rows = 3
            let cols = max(3, Int((pillRect.width - 6.0) / spacingX))
            let dotBaseColor = isNextWord ? accentColor : neutralInk
            let innerH = max(4.0, pillRect.height - 6.0)

            for r in 0..<rows {
                let baseY = pillRect.minY + 3.0 + (innerH * CGFloat(r)) / CGFloat(max(1, rows - 1))
                for c in 0..<cols {
                    let seed = UInt64(bitPattern: Int64(wordRange.location &* 73856093 &+ c &* 19349663 &+ r &* 83492791))
                    let jx = (CGFloat(seed % 100) / 100.0 - 0.5) * 2.2
                    let jy = (CGFloat((seed / 100) % 100) / 100.0 - 0.5) * 1.9
                    let px = pillRect.minX + 3.5 + CGFloat(c) * ((pillRect.width - 7.0) / CGFloat(max(1, cols - 1))) + jx
                    let py = baseY + jy
                    guard pillRect.insetBy(dx: 1.5, dy: 1.5).contains(CGPoint(x: px, y: py)) else { continue }
                    let dotAlpha: CGFloat = (isNextWord ? 0.30 : 0.20) + CGFloat((seed / 10000) % 42) / 100.0
                    let dotD: CGFloat = 1.45 + CGFloat((seed / 500) % 8) / 10.0
                    dotBaseColor.withAlphaComponent(dotAlpha).setFill()
                    ctx.fillEllipse(in: CGRect(x: px - dotD * 0.5, y: py - dotD * 0.5, width: dotD, height: dotD))
                }
            }
        }
        ctx.restoreGState()
    }
}

// MARK: - SwiftUI Bridge (`QuranSelectableTextView`)

struct QuranSelectableTextView: UIViewRepresentable {
    let surahNumber: Int
    let layer: HighlightTextLayer
    let attributedText: NSAttributedString
    let segments: [ComposedAyahSegment]
    var activeAudioWordRange: NSRange? = nil
    var audioScrubber: QuranAudioScrubberState? = nil
    let fingerprint: Int
    let selectionTint: Color
    var isDark: Bool = false
    var hifzVeilActive: Bool = false
    var onAdvanceHifzWord: ((Int, Int) -> Void)? = nil
    @ObservedObject var selectionController: ReaderTextSelectionController
    let onTapHighlight: (UUID) -> Void
    let onTapTajwid: ((Int, TajwidRule, String) -> Void)?
    let onTapAyah: (Int) -> Void
    var onTapEmptyCanvas: (() -> Void)? = nil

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
        context.coordinator.lastClearToken = selectionController.clearToken
        context.coordinator.isUpdatingProgrammatically = true
        tv.attributedText = attributedText
        context.coordinator.isUpdatingProgrammatically = false
        tv.bindAudioProgressiveFill(
            scrubber: audioScrubber,
            wordRange: activeAudioWordRange,
            fillColor: UIColor(selectionTint),
            isRTL: layer.isArabic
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

        // Only replace attributedText when visual fingerprint genuinely changed (preserves active drag handles!)
        if coord.lastFingerprint != fingerprint {
            coord.lastFingerprint = fingerprint
            let savedSelection = uiView.selectedRange
            coord.isUpdatingProgrammatically = true
            uiView.attributedText = attributedText
            if savedSelection.length > 0 && NSMaxRange(savedSelection) <= uiView.attributedText.length {
                uiView.selectedRange = savedSelection
            }
            coord.isUpdatingProgrammatically = false
            coord.cachedSizeWidth = -1
            uiView.setNeedsDisplay()
        }

        uiView.bindAudioProgressiveFill(
            scrubber: audioScrubber,
            wordRange: activeAudioWordRange,
            fillColor: UIColor(selectionTint),
            isRTL: layer.isArabic
        )
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: SelectablePassageTextView, context: Context) -> CGSize? {
        let proposedWidth = proposal.width ?? uiView.bounds.width
        guard proposedWidth.isFinite && proposedWidth > 1 else { return nil }
        let roundedW = proposedWidth.rounded(.toNearestOrEven)
        let coord = context.coordinator

        if coord.cachedSizeFingerprint == fingerprint && abs(coord.cachedSizeWidth - roundedW) < 0.5 {
            return CGSize(width: proposedWidth, height: coord.cachedSizeHeight)
        }

        let tc = uiView.textContainer
        tc.size = CGSize(width: proposedWidth, height: .greatestFiniteMagnitude)
        let lm = uiView.layoutManager
        lm.ensureLayout(for: tc)
        let used = lm.usedRect(for: tc)
        let measuredH = max(18, ceil(used.height))

        coord.cachedSizeFingerprint = fingerprint
        coord.cachedSizeWidth = roundedW
        coord.cachedSizeHeight = measuredH
        return CGSize(width: proposedWidth, height: measuredH)
    }

    final class Coordinator: NSObject, UITextViewDelegate, UIGestureRecognizerDelegate {
        var parent: QuranSelectableTextView
        var segments: [ComposedAyahSegment] = []
        var lastFingerprint: Int = 0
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
                scrubActiveAyahNumber = resolveVeiledAyahNear(point: pt, in: tv)
                scrubLastPoint = pt
                scrubAccumulatedDistance = 0
                scrubDidRevealInitialWord = false

            case .changed:
                if let hoveredAyah = resolveVeiledAyahNear(point: pt, in: tv) {
                    scrubActiveAyahNumber = hoveredAyah
                }
                guard let ayahNum = scrubActiveAyahNumber else { return }
                let dx = abs(pt.x - scrubLastPoint.x)
                let dy = abs(pt.y - scrubLastPoint.y)
                scrubLastPoint = pt
                scrubAccumulatedDistance += dx + dy * 0.25

                if !scrubDidRevealInitialWord && scrubAccumulatedDistance >= 11.0 {
                    scrubDidRevealInitialWord = true
                    scrubAccumulatedDistance = 0
                    QuranHaptics.selection()
                    onAdvance(ayahNum, 1)
                } else if scrubDidRevealInitialWord && scrubAccumulatedDistance >= 25.0 {
                    let steps = max(1, Int(scrubAccumulatedDistance / 25.0))
                    scrubAccumulatedDistance = scrubAccumulatedDistance.truncatingRemainder(dividingBy: 25.0)
                    QuranHaptics.selection()
                    onAdvance(ayahNum, steps)
                }

            default:
                scrubActiveAyahNumber = nil
                scrubAccumulatedDistance = 0
                scrubDidRevealInitialWord = false
            }
        }

        @objc func handleTap(_ gr: UITapGestureRecognizer) {
            guard gr.state == .ended, let tv = gr.view as? SelectablePassageTextView else { return }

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
                if segments.count == 1, let only = segments.first {
                    parent.onTapAyah(only.ayahNumber)
                } else {
                    parent.onTapEmptyCanvas?()
                }
                return
            }

            let charIndex = lm.characterIndexForGlyph(at: glyphIndex)
            guard charIndex >= 0 && charIndex < attrText.length else {
                parent.onTapEmptyCanvas?()
                return
            }

            let attrs = attrText.attributes(at: charIndex, effectiveRange: nil)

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

            // 2. Tajwid rule span tapped -> show contextual Tajwid card
            if let tajwid = attrs[.quranTajwidPayload] as? TajwidHitPayload,
               let onTapTajwid = parent.onTapTajwid {
                onTapTajwid(tajwid.ayahNumber, tajwid.rule, tajwid.snippet)
                return
            }

            // 3. Ayah text or marker tapped -> open compact AyahActionSheet
            if let ayahNum = attrs[.quranAyahNumber] as? Int {
                parent.onTapAyah(ayahNum)
                return
            }

            if segments.count == 1, let only = segments.first {
                parent.onTapAyah(only.ayahNumber)
            } else {
                parent.onTapEmptyCanvas?()
            }
        }
    }
}

