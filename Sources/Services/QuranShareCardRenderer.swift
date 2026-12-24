import SwiftUI
import UIKit

// MARK: - Clean Minimalist Liquid Glass Verse Card (4:5) & Instagram Story Template (9:16)

@MainActor
enum QuranShareCardRenderer {
    /// Renders a clean minimalist 4:5 portrait verse card (`1080×1350` at 3×).
    static func renderImage(
        surah: Surah,
        ayah: Ayah,
        theme: QuranAppTheme,
        isDark: Bool,
        fontChoice: ArabicFontChoice,
        language: AppLanguage
    ) -> UIImage? {
        let card = ShareVerseCardView(
            surah: surah,
            ayah: ayah,
            theme: theme,
            isDark: isDark,
            fontChoice: fontChoice,
            language: language,
            isStoryFormat: false
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        return renderer.uiImage
    }

    /// Renders a clean minimalist 9:16 Instagram Story template (`1080×1920` at 3×).
    static func renderStoryImage(
        surah: Surah,
        ayah: Ayah,
        theme: QuranAppTheme,
        isDark: Bool,
        fontChoice: ArabicFontChoice,
        language: AppLanguage
    ) -> UIImage? {
        let card = ShareVerseCardView(
            surah: surah,
            ayah: ayah,
            theme: theme,
            isDark: isDark,
            fontChoice: fontChoice,
            language: language,
            isStoryFormat: true
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        return renderer.uiImage
    }

    /// Renders a shareable Journal Note card with optional quoted verse, and presents the iOS Share sheet (with plain-text fallback).
    static func shareNote(
        note: QuranJournalNote,
        theme: QuranAppTheme,
        isDark: Bool,
        fontChoice: ArabicFontChoice,
        language: AppLanguage
    ) {
        if let img = renderNoteImage(
            note: note,
            theme: theme,
            isDark: isDark,
            fontChoice: fontChoice,
            language: language
        ) {
            presentSystemShare(items: [img])
            return
        }
        var lines: [String] = []
        let title = note.displayTitle
        if !title.isEmpty { lines.append(title) }
        if !note.body.isEmpty { lines.append(note.body) }
        for q in note.quotedVerses {
            lines.append("\n\(q.arabic)\n\(q.translation(for: language))\n— \(q.surahName) · \(q.referenceBadge)")
        }
        let fallback = lines.joined(separator: "\n\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !fallback.isEmpty else { return }
        presentSystemShare(items: [fallback])
    }

    /// Renders a shareable Journal Note card with optional quoted verse.
    static func renderNoteImage(
        note: QuranJournalNote,
        theme: QuranAppTheme,
        isDark: Bool,
        fontChoice: ArabicFontChoice,
        language: AppLanguage
    ) -> UIImage? {
        let card = ShareNoteCardView(
            note: note,
            theme: theme,
            isDark: isDark,
            fontChoice: fontChoice,
            language: language
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        return renderer.uiImage
    }

    /// Attempts direct launch into Instagram Stories composer (`instagram-stories://share`).
    @discardableResult
    static func openInstagramStory(image: UIImage) -> Bool {
        guard let pngData = image.pngData(),
              let url = URL(string: "instagram-stories://share?source_application=com.ivanaffriandi.alquran"),
              UIApplication.shared.canOpenURL(url) else {
            return false
        }
        let items: [[String: Any]] = [
            ["com.instagram.sharedSticker.backgroundImage": pngData]
        ]
        UIPasteboard.general.setItems(items, options: [
            .expirationDate: Date().addingTimeInterval(300)
        ])
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
        return true
    }

    /// Presents the native iOS share sheet cleanly from the topmost visible view controller.
    static func presentSystemShare(items: [Any]) {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
              let root = scene.windows.first(where: \.isKeyWindow)?.rootViewController ?? scene.windows.first?.rootViewController else {
            return
        }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        let avc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let pop = avc.popoverPresentationController {
            pop.sourceView = top.view
            pop.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
        }
        top.present(avc, animated: true)
    }
}

private struct ShareVerseCardView: View {
    let surah: Surah
    let ayah: Ayah
    let theme: QuranAppTheme
    let isDark: Bool
    let fontChoice: ArabicFontChoice
    let language: AppLanguage
    let isStoryFormat: Bool

    var body: some View {
        let t = theme.previewTokens(isDark: isDark)
        let cardW: CGFloat = 360
        let cardH: CGFloat = isStoryFormat ? 640 : 450
        let charCount = ayah.arabic.count
        let isShortVerse = charCount <= 96

        let arabSize: CGFloat = {
            if isStoryFormat {
                if charCount > 400 { return 16 }
                if charCount > 260 { return 19 }
                if charCount > 150 { return 23 }
                if charCount > 80 { return 27.5 }
                return 33
            } else {
                if charCount > 320 { return 15.5 }
                if charCount > 200 { return 18.5 }
                if charCount > 110 { return 22.5 }
                return 27.5
            }
        }()

        let transSize: CGFloat = {
            if isStoryFormat {
                if charCount > 320 { return 11.5 }
                if charCount > 180 { return 12.6 }
                return 13.8
            } else {
                return charCount > 240 ? 11.4 : 12.6
            }
        }()

        ZStack {
            // Soft, pure theme canvas matching the app's native Liquid Glass backdrop
            t.canvas

            RadialGradient(
                colors: [t.accent.opacity(isDark ? 0.18 : 0.10), .clear],
                center: UnitPoint(x: 0.16, y: 0.14),
                startRadius: 8,
                endRadius: cardW * 0.96
            )

            RadialGradient(
                colors: [t.softGold.opacity(isDark ? 0.13 : 0.11), .clear],
                center: UnitPoint(x: 0.86, y: 0.86),
                startRadius: 8,
                endRadius: cardW * 0.88
            )

            if isStoryFormat {
                storyMinimalistLayout(
                    tokens: t,
                    cardW: cardW,
                    arabSize: arabSize,
                    transSize: transSize,
                    isShortVerse: isShortVerse
                )
            } else {
                portraitMinimalistLayout(
                    tokens: t,
                    cardW: cardW,
                    arabSize: arabSize,
                    transSize: transSize,
                    isShortVerse: isShortVerse
                )
            }
        }
        .frame(width: cardW, height: cardH)
        .clipped()
    }

    private func storyMinimalistLayout(
        tokens t: QuranThemeTokens,
        cardW: CGFloat,
        arabSize: CGFloat,
        transSize: CGFloat,
        isShortVerse: Bool
    ) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 68)

            liquidGlassVerseSurface(
                tokens: t,
                width: cardW - 44,
                arabSize: arabSize,
                transSize: transSize,
                isShortVerse: isShortVerse,
                verticalPadding: 28
            )

            Spacer(minLength: 28)

            // Clean Minimalist Thuluth Calligraphy Signature (clears Instagram Story reply field)
            HStack(spacing: 7) {
                Image("ThuluthCalligraphyMark")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 17)
                    .foregroundStyle(t.primaryInk.opacity(isDark ? 0.82 : 0.76))

                Text("Al-Qur'an")
                    .font(.system(size: 12, weight: .medium))
                    .tracking(-0.1)
                    .foregroundStyle(t.secondaryInk.opacity(0.88))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(
                t.elevatedSurface.opacity(isDark ? 0.62 : 0.76),
                in: Capsule(style: .continuous)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isDark ? 0.24 : 0.88),
                                t.hairline.opacity(0.45)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.75
                    )
            )
            .padding(.bottom, 58)
        }
    }

    private func portraitMinimalistLayout(
        tokens t: QuranThemeTokens,
        cardW: CGFloat,
        arabSize: CGFloat,
        transSize: CGFloat,
        isShortVerse: Bool
    ) -> some View {
        VStack(spacing: 14) {
            Spacer(minLength: 16)

            liquidGlassVerseSurface(
                tokens: t,
                width: cardW - 42,
                arabSize: arabSize,
                transSize: transSize,
                isShortVerse: isShortVerse,
                verticalPadding: 23
            )

            HStack(spacing: 6) {
                Image("ThuluthCalligraphyMark")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 15)
                    .foregroundStyle(t.primaryInk.opacity(0.75))

                Text("Al-Qur'an")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk.opacity(0.85))
            }

            Spacer(minLength: 16)
        }
    }

    private func liquidGlassVerseSurface(
        tokens t: QuranThemeTokens,
        width: CGFloat,
        arabSize: CGFloat,
        transSize: CGFloat,
        isShortVerse: Bool,
        verticalPadding: CGFloat
    ) -> some View {
        let glassOpacity: Double = isDark ? 0.84 : 0.92

        return VStack(alignment: isShortVerse ? .center : .leading, spacing: 20) {
            // Top Minimalist Pill Header matching SurahReaderView & Home Hero Card
            HStack(alignment: .center, spacing: 10) {
                HStack(spacing: 6) {
                    Text(surah.name)
                        .font(.system(size: 12.5, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)

                    Text("·")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.55))

                    Text("\(surah.number):\(ayah.number)")
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.accent)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    t.primaryInk.opacity(isDark ? 0.08 : 0.045),
                    in: Capsule(style: .continuous)
                )

                Spacer(minLength: 6)

                Text(surah.arabicName)
                    .font(fontChoice.swiftUIFont(size: 18.5))
                    .foregroundStyle(t.primaryInk.opacity(isDark ? 0.88 : 0.82))
                    .environment(\.layoutDirection, .rightToLeft)
            }

            // Pure Uthmani Arabic Script
            Text(ayah.arabic + "\u{00A0}" + ayah.ornateMarker)
                .font(fontChoice.swiftUIFont(size: arabSize))
                .foregroundStyle(t.primaryInk)
                .multilineTextAlignment(isShortVerse ? .center : .trailing)
                .lineSpacing(fontChoice.lineSpacingAdjustment(for: 12))
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity, alignment: isShortVerse ? .center : .trailing)
                .environment(\.layoutDirection, .rightToLeft)
                .padding(.top, 2)

            // Single Ultra-Clean Hairline
            Rectangle()
                .fill(t.hairline.opacity(isDark ? 0.85 : 0.72))
                .frame(height: 0.65)

            // Clean SF Pro Translation (No serif italics, no quotation marks)
            Text(ayah.translation(for: language))
                .font(.system(size: transSize, weight: .regular))
                .foregroundStyle(t.primaryInk.opacity(isDark ? 0.84 : 0.80))
                .multilineTextAlignment(isShortVerse ? .center : .leading)
                .lineSpacing(4.8)
                .minimumScaleFactor(0.78)
                .frame(maxWidth: .infinity, alignment: isShortVerse ? .center : .leading)

            // Quiet Footer Metadata
            HStack(spacing: 6) {
                Text(surah.meaning(for: language))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(t.secondaryInk.opacity(0.78))
                    .lineLimit(1)

                Spacer(minLength: 8)

                Text("Juz \(ayah.juz) · \(L.page(language)) \(ayah.page)")
                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.68))
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, verticalPadding)
        .frame(width: width)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(t.elevatedSurface.opacity(glassOpacity))

                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isDark ? 0.10 : 0.56),
                                Color.clear,
                                t.accent.opacity(isDark ? 0.06 : 0.03)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(isDark ? 0.30 : 0.94),
                            t.hairline.opacity(0.50)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.9
                )
        )
        .shadow(color: Color.black.opacity(isDark ? 0.34 : 0.07), radius: 26, x: 0, y: 12)
    }
}

private struct ShareNoteCardView: View {
    let note: QuranJournalNote
    let theme: QuranAppTheme
    let isDark: Bool
    let fontChoice: ArabicFontChoice
    let language: AppLanguage

    var body: some View {
        let t = theme.previewTokens(isDark: isDark)
        let width: CGFloat = 360
        let accent = note.tint != .none ? note.tint.swatchColor : t.accent

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text(note.displayTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .tracking(-0.2)
                    .foregroundStyle(t.primaryInk)
                Spacer()
                Image("ThuluthCalligraphyMark")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 16)
                    .foregroundStyle(t.primaryInk.opacity(0.76))
            }

            ForEach(Array(note.blocks.prefix(6))) { block in
                switch block {
                case .text(_, let text, _):
                    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty {
                        Text(trimmed)
                            .font(.system(size: 13.5))
                            .foregroundStyle(t.primaryInk.opacity(0.88))
                            .lineSpacing(4.5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                case .checklist(_, let items):
                    let cleanItems = items.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                    if !cleanItems.isEmpty {
                        VStack(alignment: .leading, spacing: 5) {
                            ForEach(cleanItems.prefix(5)) { item in
                                HStack(spacing: 7) {
                                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 12))
                                        .foregroundStyle(item.isCompleted ? accent : t.secondaryInk)
                                    Text(item.text)
                                        .font(.system(size: 12.5))
                                        .strikethrough(item.isCompleted)
                                        .foregroundStyle(item.isCompleted ? t.secondaryInk : t.primaryInk)
                                }
                            }
                        }
                    }
                case .quote(_, let quote):
                    VStack(alignment: .leading, spacing: 7) {
                        Text(quote.arabic)
                            .font(fontChoice.swiftUIFont(size: 20))
                            .foregroundStyle(t.primaryInk)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .environment(\.layoutDirection, .rightToLeft)

                        Text(quote.translation(for: language))
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(3.4)

                        Text("\(quote.surahName) · \(quote.referenceBadge)")
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(accent)
                    }
                    .padding(13)
                    .background(accent.opacity(isDark ? 0.13 : 0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                case .photo(_, let fileName, _):
                    if let img = JournalPhotoStorage.loadImage(named: fileName) {
                        let aspect = min(1.75, max(0.85, img.size.width / max(1.0, img.size.height)))
                        Color.clear
                            .aspectRatio(aspect, contentMode: .fit)
                            .frame(maxWidth: .infinity)
                            .overlay {
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFill()
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                case .timestamp(_, let stampDate):
                    HStack(spacing: 5) {
                        Image(systemName: "clock")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(accent)
                        Text(stampDate.formatted(date: .omitted, time: .shortened))
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4.5)
                    .background(t.insetSurface.opacity(isDark ? 0.85 : 0.92), in: Capsule())
                    .overlay(Capsule().strokeBorder(t.hairline, lineWidth: 0.7))
                }
            }

            Rectangle()
                .fill(t.hairline.opacity(0.75))
                .frame(height: 0.65)

            HStack {
                Text("Al-Qur'an · \(L.savedTitle(language))")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                Spacer()
                Text(note.updatedAt, style: .date)
                    .font(.system(size: 10.5))
                    .foregroundStyle(t.secondaryInk.opacity(0.78))
            }
        }
        .padding(24)
        .background {
            ZStack {
                t.elevatedSurface.opacity(isDark ? 0.88 : 0.94)
                if note.atmosphere != .none {
                    JournalPaperAtmosphereView(atmosphere: note.atmosphere, isDark: isDark, intensity: 0.92)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(isDark ? 0.28 : 0.92),
                            t.hairline.opacity(0.55)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.9
                )
        )
        .shadow(color: Color.black.opacity(isDark ? 0.30 : 0.06), radius: 22, x: 0, y: 10)
        .padding(22)
        .frame(width: width)
        .fixedSize(horizontal: false, vertical: true)
        .background {
            ZStack {
                t.canvas
                RadialGradient(
                    colors: [accent.opacity(isDark ? 0.20 : 0.10), .clear],
                    center: .topLeading,
                    startRadius: 10,
                    endRadius: 280
                )
            }
        }
    }
}
