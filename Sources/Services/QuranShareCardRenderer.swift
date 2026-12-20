import SwiftUI
import UIKit

// MARK: - Editorial Verse Card (4:5) & Instagram Story Template (9:16)

@MainActor
enum QuranShareCardRenderer {
    /// Renders a refined 4:5 portrait verse card (`1080×1350` logical 3×).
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

    /// Renders a full-bleed 9:16 Instagram Story template (`1080×1920` logical 3×).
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
            lines.append("\n\(q.arabic)\n“\(q.translation(for: language))”\n— QS. \(q.surahName) · \(q.referenceBadge)")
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
    /// Returns `true` if Instagram opened directly, or `false` if unavailable (caller presents normal Share sheet).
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
        let arabSize: CGFloat = {
            if isStoryFormat {
                if charCount > 400 { return 15.5 }
                if charCount > 260 { return 18.5 }
                if charCount > 150 { return 22 }
                if charCount > 80 { return 27 }
                return 34
            } else {
                if charCount > 320 { return 16 }
                if charCount > 200 { return 19 }
                if charCount > 110 { return 23 }
                return 28
            }
        }()
        let transSize: CGFloat = {
            if isStoryFormat {
                if charCount > 320 { return 11.2 }
                if charCount > 180 { return 12.2 }
                return 13.8
            } else {
                return charCount > 240 ? 11.5 : 12.5
            }
        }()

        ZStack {
            // 1. Clean Editorial Minimalist Canvas
            t.canvas

            RadialGradient(
                colors: [t.accent.opacity(isDark ? 0.16 : 0.10), .clear],
                center: .topLeading,
                startRadius: 0,
                endRadius: cardW * 0.95
            )
            RadialGradient(
                colors: [t.softGold.opacity(isDark ? 0.12 : 0.13), .clear],
                center: .bottomTrailing,
                startRadius: 0,
                endRadius: cardW * 0.85
            )

            if isStoryFormat {
                storyEditorialLayout(tokens: t, cardW: cardW, arabSize: arabSize, transSize: transSize)
            } else {
                compactCardLayout(tokens: t, cardW: cardW, arabSize: arabSize, transSize: transSize)
            }
        }
        .frame(width: cardW, height: cardH)
        .clipped()
    }

    private func storyEditorialLayout(
        tokens t: QuranThemeTokens,
        cardW: CGFloat,
        arabSize: CGFloat,
        transSize: CGFloat
    ) -> some View {
        let glassFillOpacity: Double = isDark ? 0.88 : 0.94

        return VStack(spacing: 0) {
            // IG Story safe top header (clears profile handle & progress bars)
            VStack(spacing: 9) {
                HStack(alignment: .center) {
                    Text("AL-QUR'AN")
                        .font(.system(size: 10.5, weight: .semibold))
                        .tracking(2.2)
                        .foregroundStyle(t.primaryInk.opacity(0.80))

                    Spacer()

                    Text("JUZ \(ayah.juz)  ·  \(L.page(language).uppercased()) \(ayah.page)")
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .tracking(1.1)
                        .foregroundStyle(t.primaryInk.opacity(0.68))
                }
                Rectangle()
                    .fill(t.primaryInk.opacity(isDark ? 0.22 : 0.14))
                    .frame(height: 0.75)
            }
            .padding(.horizontal, 28)
            .padding(.top, 64)

            Spacer(minLength: 24)

            // Centerpiece Museum-Editorial Translucent Folio
            VStack(spacing: 18) {
                // Surah Arabic + Ref
                VStack(spacing: 5) {
                    Text("سورة \(surah.arabicName)")
                        .font(fontChoice.swiftUIFont(size: 21))
                        .foregroundStyle(t.accent)
                        .environment(\.layoutDirection, .rightToLeft)

                    Text("QS. \(surah.name.uppercased())  ·  \(surah.number):\(ayah.number)")
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .tracking(1.3)
                        .foregroundStyle(t.secondaryInk)
                }

                ornamentalDivider(tokens: t, width: 42)

                // Arabic Verse Calligraphy (centered RTL)
                Text(ayah.arabic + "\u{00A0}" + ayah.ornateMarker)
                    .font(fontChoice.swiftUIFont(size: arabSize))
                    .foregroundStyle(t.primaryInk)
                    .multilineTextAlignment(.center)
                    .lineSpacing(fontChoice.lineSpacingAdjustment(for: 14))
                    .minimumScaleFactor(0.72)
                    .environment(\.layoutDirection, .rightToLeft)
                    .padding(.horizontal, 4)

                ornamentalDivider(tokens: t, width: 24)

                // Serif Editorial Translation Quote
                Text("“\(ayah.translation(for: language))”")
                    .font(.system(size: transSize, weight: .regular, design: .serif))
                    .foregroundStyle(t.primaryInk.opacity(0.84))
                    .multilineTextAlignment(.center)
                    .lineSpacing(5.2)
                    .minimumScaleFactor(0.76)
                    .padding(.horizontal, 6)

                // Subtle Meaning & Revelation Tag
                Text("\(surah.meaning(for: language))  ·  \(surah.revelationLabel(for: language))")
                    .font(.system(size: 10.5, weight: .medium))
                    .tracking(0.3)
                    .foregroundStyle(t.secondaryInk.opacity(0.85))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 5.5)
                    .background(t.primaryInk.opacity(isDark ? 0.08 : 0.045), in: Capsule())
                    .padding(.top, 2)
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 34)
            .frame(width: cardW - 44)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .fill(t.elevatedSurface.opacity(glassFillOpacity))
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(isDark ? 0.12 : 0.50),
                                    Color.clear,
                                    t.accent.opacity(isDark ? 0.08 : 0.04)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isDark ? 0.34 : 0.94),
                                t.strongHairline.opacity(0.55)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.0
                    )
            )
            .shadow(color: Color.black.opacity(isDark ? 0.36 : 0.10), radius: 28, x: 0, y: 14)

            Spacer(minLength: 24)

            // IG Story safe bottom signature (clears Reply box)
            VStack(spacing: 8) {
                HStack(spacing: 7) {
                    QuranBrandMarkIcon(size: 13, pageColor: t.accent, starColor: t.softGold)
                    Text("Al-Qur'an")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.primaryInk.opacity(0.78))
                    Text("·")
                        .foregroundStyle(t.primaryInk.opacity(0.4))
                    Text(surah.name)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.primaryInk.opacity(0.64))
                }
            }
            .padding(.bottom, 58)
        }
    }

    private func compactCardLayout(
        tokens t: QuranThemeTokens,
        cardW: CGFloat,
        arabSize: CGFloat,
        transSize: CGFloat
    ) -> some View {
        VStack(spacing: 16) {
            HStack(spacing: 7) {
                QuranBrandMarkIcon(size: 14, pageColor: t.accent, starColor: t.softGold)
                Text("QS. \(surah.name) · \(surah.number):\(ayah.number)")
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .tracking(0.2)
                    .foregroundStyle(t.accent)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 6)
            .background(t.accent.opacity(isDark ? 0.18 : 0.10), in: Capsule())

            ornamentalDivider(tokens: t, width: 28)

            Text(ayah.arabic + "\u{00A0}" + ayah.ornateMarker)
                .font(fontChoice.swiftUIFont(size: arabSize))
                .foregroundStyle(t.primaryInk)
                .multilineTextAlignment(.center)
                .lineSpacing(fontChoice.lineSpacingAdjustment(for: 10))
                .minimumScaleFactor(0.75)
                .environment(\.layoutDirection, .rightToLeft)
                .padding(.horizontal, 4)

            Text("“\(ayah.translation(for: language))”")
                .font(.system(size: transSize, weight: .regular, design: .serif))
                .foregroundStyle(t.primaryInk.opacity(0.80))
                .multilineTextAlignment(.center)
                .lineSpacing(4.5)
                .minimumScaleFactor(0.78)
                .padding(.horizontal, 6)

            HStack(spacing: 6) {
                Text(surah.arabicName)
                    .font(fontChoice.swiftUIFont(size: 15))
                    .foregroundStyle(t.accent.opacity(0.9))
                    .environment(\.layoutDirection, .rightToLeft)
                Text("·")
                    .foregroundStyle(t.secondaryInk.opacity(0.5))
                Text("Juz \(ayah.juz) · \(L.page(language)) \(ayah.page)")
                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 26)
        .frame(width: cardW - 44)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(t.elevatedSurface.opacity(0.96))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(t.strongHairline.opacity(0.6), lineWidth: 1.0)
        )
        .shadow(color: Color.black.opacity(isDark ? 0.34 : 0.08), radius: 22, x: 0, y: 10)
        .padding(.vertical, 28)
    }

    private func ornamentalDivider(tokens t: QuranThemeTokens, width: CGFloat) -> some View {
        HStack(spacing: 9) {
            Rectangle().fill(t.softGold.opacity(0.45)).frame(width: width, height: 0.75)
            Rectangle()
                .fill(t.softGold)
                .frame(width: 4.5, height: 4.5)
                .rotationEffect(.degrees(45))
            Rectangle().fill(t.softGold.opacity(0.45)).frame(width: width, height: 0.75)
        }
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
            HStack(spacing: 7) {
                Circle().fill(accent).frame(width: 8, height: 8)
                Text(note.displayTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                Spacer()
                QuranBrandMarkIcon(size: 15, pageColor: t.accent, starColor: t.softGold)
            }

            // Render blocks in exact user-authored order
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
                    VStack(alignment: .leading, spacing: 6) {
                        Text(quote.arabic)
                            .font(fontChoice.swiftUIFont(size: 20))
                            .foregroundStyle(t.primaryInk)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .environment(\.layoutDirection, .rightToLeft)

                        Text("“\(quote.translation(for: language))”")
                            .font(.system(size: 11.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(3)

                        Text("QS. \(quote.surahName) · \(quote.referenceBadge)")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(accent)
                    }
                    .padding(12)
                    .background(accent.opacity(isDark ? 0.14 : 0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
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
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }

            Divider().overlay(t.hairline)

            HStack {
                Text("Al-Qur'an · \(L.savedTitle(language))")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                Spacer()
                Text(note.updatedAt, style: .date)
                    .font(.system(size: 10.5))
                    .foregroundStyle(t.secondaryInk.opacity(0.8))
            }
        }
        .padding(24)
        .background(t.elevatedSurface.opacity(0.95), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(t.hairline, lineWidth: 0.9))
        .padding(22)
        .frame(width: width)
        .fixedSize(horizontal: false, vertical: true)
        .background {
            ZStack {
                t.canvas
                RadialGradient(
                    colors: [accent.opacity(isDark ? 0.22 : 0.12), .clear],
                    center: .topLeading,
                    startRadius: 10,
                    endRadius: 280
                )
            }
        }
    }
}
