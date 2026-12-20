import SwiftUI
import UIKit

// MARK: - Freeform Native Character / Phrase Selection Controller

struct ActiveHighlightDraft: Identifiable, Equatable {
    var id: UUID
    var isExisting: Bool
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

    func toHighlightModel() -> QuranTextHighlight {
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
            note: note
        )
    }
}

@MainActor
final class ReaderTextSelectionController: ObservableObject {
    @Published var activeDraft: ActiveHighlightDraft? = nil
    @Published var clearToken: Int = 0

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
            activeDraft = current
            return
        }

        QuranHaptics.selection()
        activeDraft = ActiveHighlightDraft(
            id: UUID(),
            isExisting: false,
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

    func openExistingHighlight(_ highlight: QuranTextHighlight) {
        QuranHaptics.selection()
        activeDraft = ActiveHighlightDraft(
            id: highlight.id,
            isExisting: true,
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

private extension NSAttributedString.Key {
    static let quranAyahNumber = NSAttributedString.Key("QuranAyahNumber")
    static let quranHighlightID = NSAttributedString.Key("QuranHighlightID")
    static let quranTajwidPayload = NSAttributedString.Key("QuranTajwidPayload")
}

// MARK: - Deterministic Attributed Passage Builder (RTL Arabic & LTR Translation)

enum QuranAttributedPassageBuilder {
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
            target.addAttribute(.backgroundColor, value: UIColor(h.color.washColor(isDark: isDark)), range: globalRange)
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
        activeAyahBG: UIColor?,
        activeWordBG: UIColor,
        activeWordPosition: Int?,
        isDark: Bool,
        showTajwid: Bool,
        paragraphStyle: NSParagraphStyle,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?
    ) -> ComposedAyahSegment {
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
        if let activeAyahBG {
            ayahAttr.addAttribute(.backgroundColor, value: activeAyahBG, range: NSRange(location: 0, length: rawLen))
        }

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

        out.append(ayahAttr)

        // Ornate verse-end marker
        let markerStr = "\u{00A0}\(ayah.ornateMarker)"
        let markerStart = out.length
        let markerAttrs: [NSAttributedString.Key: Any] = [
            .font: markerFont,
            .foregroundColor: markerColor,
            .paragraphStyle: paragraphStyle,
            .quranAyahNumber: ayah.number
        ]
        let markerAttr = NSMutableAttributedString(string: markerStr, attributes: markerAttrs)
        if let activeAyahBG {
            markerAttr.addAttribute(.backgroundColor, value: activeAyahBG, range: NSRange(location: 0, length: markerAttr.length))
        }
        out.append(markerAttr)

        let segment = ComposedAyahSegment(
            ayahNumber: ayah.number,
            textNSRange: NSRange(location: textStart, length: rawLen),
            rawAyahTextUTF16Length: rawLen,
            markerNSRange: NSRange(location: markerStart, length: markerAttr.length)
        )

        // Saved & live-draft freeform highlights (applied beneath active word sync)
        applyHighlightOverlay(to: out, segment: segment, highlights: highlights, activeDraft: activeDraft, isDark: isDark)

        // Live audio word-sync highlight on top
        if let pos = activeWordPosition,
           let wRange = QuranTajwidEngine.wordCharacterRange(in: rawText, wordPosition: pos) {
            let uStart = charIndexToUTF16Offset(chars, charIndex: wRange.lowerBound)
            let uEnd = charIndexToUTF16Offset(chars, charIndex: wRange.upperBound)
            let len = uEnd - uStart
            if len > 0 && textStart + uEnd <= out.length {
                out.addAttribute(.backgroundColor, value: activeWordBG, range: NSRange(location: textStart + uStart, length: len))
            }
        }

        return segment
    }

    private static func appendTranslationAyah(
        surahNumber: Int,
        ayah: Ayah,
        language: AppLanguage,
        includeInlineMarker: Bool,
        to out: NSMutableAttributedString,
        font: UIFont,
        activeFont: UIFont,
        markerFont: UIFont,
        baseColor: UIColor,
        activeWordColor: UIColor,
        markerColor: UIColor,
        activeAyahBG: UIColor?,
        isAudioActive: Bool,
        activeWordPosition: Int?,
        isDark: Bool,
        isArabicHidden: Bool,
        paragraphStyle: NSParagraphStyle,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?,
        wbwWords: [QuranWordItem]?
    ) -> ComposedAyahSegment {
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
        if let activeAyahBG {
            ayahAttr.addAttribute(.backgroundColor, value: activeAyahBG, range: NSRange(location: 0, length: rawLen))
        }

        // Karaoke word sync coloring on translation (exact match to QuranWordSyncEngine output!)
        if isAudioActive, let activeWordPosition, let words = wbwWords, !words.isEmpty {
            let karaoke = QuranWordSyncEngine.alignedTranslationAttributedString(
                fullTranslation: rawText,
                words: words,
                activeWordPosition: activeWordPosition,
                primaryInk: Color(baseColor),
                secondaryInk: Color(baseColor).opacity(0.68),
                accent: Color(activeWordColor),
                isDark: isDark,
                fontSize: Double(font.pointSize),
                isArabicHidden: isArabicHidden
            )
            var cursor = 0
            for run in karaoke.runs {
                let slice = String(karaoke[run.range].characters)
                let sliceLen = slice.utf16.count
                if sliceLen > 0 && cursor + sliceLen <= rawLen {
                    let nsRange = NSRange(location: cursor, length: sliceLen)
                    if let fg = run.foregroundColor {
                        ayahAttr.addAttribute(.foregroundColor, value: UIColor(fg), range: nsRange)
                    }
                    if let bg = run.backgroundColor {
                        ayahAttr.addAttribute(.backgroundColor, value: UIColor(bg), range: nsRange)
                    }
                    if let rf = run.font, rf == Font.system(size: font.pointSize, weight: .semibold) {
                        ayahAttr.addAttribute(.font, value: activeFont, range: nsRange)
                    }
                }
                cursor += sliceLen
            }
        }

        out.append(ayahAttr)

        var markerRange = NSRange(location: out.length, length: 0)
        if includeInlineMarker {
            let markerStr = "  ﴿\(ayah.number)﴾"
            let mStart = out.length
            let markerAttrs: [NSAttributedString.Key: Any] = [
                .font: markerFont,
                .foregroundColor: markerColor,
                .paragraphStyle: paragraphStyle,
                .quranAyahNumber: ayah.number
            ]
            let markerAttr = NSMutableAttributedString(string: markerStr, attributes: markerAttrs)
            if let activeAyahBG {
                markerAttr.addAttribute(.backgroundColor, value: activeAyahBG, range: NSRange(location: 0, length: markerAttr.length))
            }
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
        return segment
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
        activeAyahBG: UIColor,
        activeWordPosition: Int?,
        activeWordBG: UIColor,
        lineSpacing: CGFloat,
        isDark: Bool,
        showTajwid: Bool,
        bookmarkedAyahNumbers: Set<Int>,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?
    ) -> (attributed: NSAttributedString, segments: [ComposedAyahSegment], fingerprint: Int) {
        let pStyle = buildParagraphStyle(isRTL: true, lineSpacing: lineSpacing)
        let out = NSMutableAttributedString()
        var segments: [ComposedAyahSegment] = []

        for (idx, ayah) in ayahs.enumerated() {
            let isAudioActive = (activeAyahNumber == ayah.number)
            let isMarked = bookmarkedAyahNumbers.contains(ayah.number)
            let seg = appendArabicAyah(
                surahNumber: surahNumber,
                ayah: ayah,
                to: out,
                font: font,
                markerFont: markerFont,
                baseColor: baseColor,
                markerColor: isMarked ? bookmarkColor : markerColor,
                activeAyahBG: isAudioActive ? activeAyahBG : nil,
                activeWordBG: activeWordBG,
                activeWordPosition: isAudioActive ? activeWordPosition : nil,
                isDark: isDark,
                showTajwid: showTajwid,
                paragraphStyle: pStyle,
                highlights: highlights,
                activeDraft: activeDraft
            )
            segments.append(seg)
            if idx < ayahs.count - 1 {
                out.append(NSAttributedString(string: "  ", attributes: [
                    .font: font,
                    .foregroundColor: baseColor,
                    .paragraphStyle: pStyle
                ]))
            }
        }

        var hasher = Hasher()
        hasher.combine("ar")
        hasher.combine(surahNumber)
        hasher.combine(ayahs.first?.number ?? 0)
        hasher.combine(ayahs.last?.number ?? 0)
        hasher.combine(font.fontName)
        hasher.combine(font.pointSize)
        hasher.combine(lineSpacing)
        hasher.combine(isDark)
        hasher.combine(showTajwid)
        hasher.combine(activeAyahNumber)
        hasher.combine(activeWordPosition)
        hasher.combine(bookmarkedAyahNumbers.sorted())
        hasher.combine(baseColor.description)
        for h in highlights {
            hasher.combine(h.id)
            hasher.combine(h.startUTF16Offset)
            hasher.combine(h.endUTF16Offset)
            hasher.combine(h.color.rawValue)
            hasher.combine(h.updatedAt)
        }
        if let d = activeDraft, d.surahNumber == surahNumber, d.layer == .arabic {
            hasher.combine(d.id)
            hasher.combine(d.ayahNumber)
            hasher.combine(d.endAyahNumber)
            hasher.combine(d.startUTF16Offset)
            hasher.combine(d.endUTF16Offset)
            hasher.combine(d.color.rawValue)
        }
        return (out, segments, hasher.finalize())
    }

    static func buildTranslationPassage(
        surahNumber: Int,
        ayahs: [Ayah],
        language: AppLanguage,
        includeInlineMarkers: Bool,
        fontSize: CGFloat,
        baseColor: UIColor,
        activeWordColor: UIColor,
        markerColor: UIColor,
        bookmarkColor: UIColor,
        activeAyahNumber: Int?,
        activeAyahBG: UIColor,
        activeWordPosition: Int?,
        wbwWordsByAyah: [Int: [QuranWordItem]],
        lineSpacing: CGFloat,
        isDark: Bool,
        isArabicHidden: Bool,
        bookmarkedAyahNumbers: Set<Int>,
        highlights: [QuranTextHighlight],
        activeDraft: ActiveHighlightDraft?
    ) -> (attributed: NSAttributedString, segments: [ComposedAyahSegment], fingerprint: Int) {
        let pStyle = buildParagraphStyle(isRTL: false, lineSpacing: lineSpacing)
        let font = UIFont.systemFont(ofSize: fontSize, weight: .regular)
        let activeFont = UIFont.systemFont(ofSize: fontSize, weight: .semibold)
        let markerFont = UIFont.monospacedDigitSystemFont(ofSize: max(12.5, fontSize - 3.0), weight: .semibold)
        let out = NSMutableAttributedString()
        var segments: [ComposedAyahSegment] = []

        for (idx, ayah) in ayahs.enumerated() {
            let isAudioActive = (activeAyahNumber == ayah.number)
            let isMarked = bookmarkedAyahNumbers.contains(ayah.number)
            let seg = appendTranslationAyah(
                surahNumber: surahNumber,
                ayah: ayah,
                language: language,
                includeInlineMarker: includeInlineMarkers,
                to: out,
                font: font,
                activeFont: activeFont,
                markerFont: markerFont,
                baseColor: baseColor,
                activeWordColor: activeWordColor,
                markerColor: isMarked ? bookmarkColor : markerColor,
                activeAyahBG: isAudioActive ? activeAyahBG : nil,
                isAudioActive: isAudioActive,
                activeWordPosition: isAudioActive ? activeWordPosition : nil,
                isDark: isDark,
                isArabicHidden: isArabicHidden,
                paragraphStyle: pStyle,
                highlights: highlights,
                activeDraft: activeDraft,
                wbwWords: wbwWordsByAyah[ayah.number]
            )
            segments.append(seg)
            if idx < ayahs.count - 1 {
                out.append(NSAttributedString(string: "   ", attributes: [
                    .font: font,
                    .paragraphStyle: pStyle
                ]))
            }
        }

        var hasher = Hasher()
        hasher.combine("tr")
        hasher.combine(surahNumber)
        hasher.combine(language.rawValue)
        hasher.combine(ayahs.first?.number ?? 0)
        hasher.combine(ayahs.last?.number ?? 0)
        hasher.combine(fontSize)
        hasher.combine(lineSpacing)
        hasher.combine(includeInlineMarkers)
        hasher.combine(isDark)
        hasher.combine(isArabicHidden)
        hasher.combine(activeAyahNumber)
        hasher.combine(activeWordPosition)
        hasher.combine(bookmarkedAyahNumbers.sorted())
        hasher.combine(baseColor.description)
        for h in highlights {
            hasher.combine(h.id)
            hasher.combine(h.startUTF16Offset)
            hasher.combine(h.endUTF16Offset)
            hasher.combine(h.color.rawValue)
            hasher.combine(h.updatedAt)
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
        return (out, segments, hasher.finalize())
    }
}

// MARK: - TextKit 1 UITextView With Native Selection Handles & Suppressed System Edit Menu

final class SelectablePassageTextView: UITextView {
    private let tk1LayoutManager: NSLayoutManager
    private let tk1TextContainer: NSTextContainer
    private let tk1TextStorage: NSTextStorage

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
}

// MARK: - SwiftUI Bridge (`QuranSelectableTextView`)

struct QuranSelectableTextView: UIViewRepresentable {
    let surahNumber: Int
    let layer: HighlightTextLayer
    let attributedText: NSAttributedString
    let segments: [ComposedAyahSegment]
    let fingerprint: Int
    let selectionTint: Color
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
        context.coordinator.segments = segments
        context.coordinator.lastFingerprint = fingerprint
        context.coordinator.lastClearToken = selectionController.clearToken
        context.coordinator.isUpdatingProgrammatically = true
        tv.attributedText = attributedText
        context.coordinator.isUpdatingProgrammatically = false

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.cancelsTouchesInView = false
        tap.delegate = context.coordinator
        tv.addGestureRecognizer(tap)
        return tv
    }

    func updateUIView(_ uiView: SelectablePassageTextView, context: Context) {
        let coord = context.coordinator
        coord.parent = self
        coord.segments = segments
        uiView.tintColor = UIColor(selectionTint)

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
        }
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

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            true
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

            // 1. Existing saved highlight tapped -> open quick edit pillbar
            if let highlightID = attrs[.quranHighlightID] as? UUID {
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

