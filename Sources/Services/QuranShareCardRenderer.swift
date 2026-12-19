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
                if charCount > 320 { return 18 }
                if charCount > 200 { return 21 }
                if charCount > 110 { return 25 }
                return 31
            } else {
                if charCount > 320 { return 16 }
                if charCount > 200 { return 19 }
                if charCount > 110 { return 23 }
                return 28
            }
        }()
        let transSize: CGFloat = charCount > 240 ? 11.5 : (isStoryFormat ? 13.5 : 12.5)

        ZStack {
            // 1. Atmospheric Background (reuses real Sky backdrops when active!)
            t.canvas

            if let scenic = theme.scenicKind,
               let bgImg = QuranScenicBackdropCache.canvasImage(for: scenic, isDark: isDark) {
                Image(uiImage: bgImg)
                    .resizable()
                    .scaledToFill()
                    .frame(width: cardW, height: cardH)
                    .clipped()

                LinearGradient(
                    colors: QuranScenicBackdropCache.veilColors(for: scenic, isDark: isDark),
                    startPoint: .top,
                    endPoint: .bottom
                )
            } else {
                RadialGradient(
                    colors: [t.ambientGlow.opacity(1.25), t.accent.opacity(isDark ? 0.14 : 0.08), .clear],
                    center: .topLeading,
                    startRadius: 10,
                    endRadius: cardW * 0.95
                )
                RadialGradient(
                    colors: [t.softGold.opacity(isDark ? 0.12 : 0.14), .clear],
                    center: .bottomTrailing,
                    startRadius: 10,
                    endRadius: cardW * 0.78
                )
            }

            // 2. Centered Editorial Glass Card (with IG Story safe top/bottom clearance)
            VStack(spacing: 0) {
                if isStoryFormat {
                    Spacer(minLength: 76)
                }

                VStack(spacing: isStoryFormat ? 20 : 16) {
                    // Surah & Verse Header Pill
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

                    // Subtle geometric divider
                    HStack(spacing: 8) {
                        Rectangle().fill(t.strongHairline).frame(width: 28, height: 0.7)
                        Circle().fill(t.softGold).frame(width: 4, height: 4)
                        Rectangle().fill(t.strongHairline).frame(width: 28, height: 0.7)
                    }

                    // Arabic Verse (guaranteed RTL right-to-left centering)
                    Text(ayah.arabic + "\u{00A0}" + ayah.ornateMarker)
                        .font(fontChoice.swiftUIFont(size: arabSize))
                        .foregroundStyle(t.primaryInk)
                        .multilineTextAlignment(.center)
                        .lineSpacing(fontChoice.lineSpacingAdjustment(for: isStoryFormat ? 12 : 10))
                        .minimumScaleFactor(0.75)
                        .environment(\.layoutDirection, .rightToLeft)
                        .padding(.horizontal, 4)

                    // Translation Quote
                    Text("“\(ayah.translation(for: language))”")
                        .font(.system(size: transSize, weight: .regular))
                        .foregroundStyle(t.primaryInk.opacity(0.78))
                        .multilineTextAlignment(.center)
                        .lineSpacing(4.5)
                        .minimumScaleFactor(0.78)
                        .padding(.horizontal, 6)

                    // Footer metadata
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
                .padding(.vertical, isStoryFormat ? 32 : 26)
                .frame(width: cardW - 44)
                .background {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(t.elevatedSurface.opacity(theme.scenicKind != nil ? (isDark ? 0.78 : 0.84) : 0.96))
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    isDark ? Color.white.opacity(0.28) : Color.white.opacity(0.92),
                                    t.hairline
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1.0
                        )
                )
                .shadow(color: Color.black.opacity(isDark ? 0.34 : 0.08), radius: 22, x: 0, y: 10)

                if isStoryFormat {
                    Spacer(minLength: 42)
                    HStack(spacing: 7) {
                        QuranBrandMarkIcon(size: 14, pageColor: t.accent, starColor: t.softGold)
                        Text("Al-Qur'an")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.primaryInk.opacity(0.76))
                    }
                    .padding(.bottom, 58)
                }
            }
            .padding(.vertical, isStoryFormat ? 0 : 28)
        }
        .frame(width: cardW, height: cardH)
        .clipped()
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

        ZStack {
            t.canvas
            RadialGradient(
                colors: [accent.opacity(isDark ? 0.22 : 0.12), .clear],
                center: .topLeading,
                startRadius: 10,
                endRadius: 280
            )

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 7) {
                    Circle().fill(accent).frame(width: 8, height: 8)
                    Text(note.displayTitle)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                    Spacer()
                    QuranBrandMarkIcon(size: 15, pageColor: t.accent, starColor: t.softGold)
                }

                if !note.body.isEmpty {
                    Text(note.body)
                        .font(.system(size: 13.5))
                        .foregroundStyle(t.primaryInk.opacity(0.88))
                        .lineSpacing(4.5)
                        .fixedSize(horizontal: false, vertical: true)
                }

                ForEach(note.quotedVerses.prefix(2)) { quote in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(quote.arabic)
                            .font(fontChoice.swiftUIFont(size: 20))
                            .foregroundStyle(t.primaryInk)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .environment(\.layoutDirection, .rightToLeft)

                        Text("“\(quote.translation(for: language))”")
                            .font(.system(size: 11.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(3)

                        Text("QS. \(quote.surahName) · \(quote.surahNumber):\(quote.ayahNumber)")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(accent)
                    }
                    .padding(12)
                    .background(accent.opacity(isDark ? 0.14 : 0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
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
        }
        .frame(width: width)
    }
}
