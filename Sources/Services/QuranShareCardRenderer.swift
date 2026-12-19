import SwiftUI
import UIKit

// MARK: - Minimalist Editorial Verse Share Card Generator

@MainActor
enum QuranShareCardRenderer {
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
            language: language
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        return renderer.uiImage
    }
}

private struct ShareVerseCardView: View {
    let surah: Surah
    let ayah: Ayah
    let theme: QuranAppTheme
    let isDark: Bool
    let fontChoice: ArabicFontChoice
    let language: AppLanguage

    var body: some View {
        let t = theme.previewTokens(isDark: isDark)
        let arabFontSize: CGFloat = ayah.arabic.count > 260 ? 22 : (ayah.arabic.count > 120 ? 26 : 31)

        ZStack {
            t.canvas

            Circle()
                .fill(
                    RadialGradient(
                        colors: [t.ambientGlow.opacity(0.95), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 240
                    )
                )
                .frame(width: 480, height: 480)
                .offset(x: -110, y: -150)

            VStack(spacing: 22) {
                HStack(spacing: 8) {
                    QuranBrandMarkIcon(size: 16, pageColor: t.accent, starColor: t.softGold)
                    Text("QS. \(surah.name) : \(ayah.number)")
                        .font(.system(size: 12.5, weight: .semibold))
                        .tracking(0.3)
                        .foregroundStyle(t.secondaryInk)
                }

                Rectangle()
                    .fill(t.hairline)
                    .frame(width: 44, height: 1)

                Text(ayah.arabic + " " + ayah.ornateMarker)
                    .font(fontChoice.swiftUIFont(size: arabFontSize))
                    .foregroundStyle(t.primaryInk)
                    .multilineTextAlignment(.center)
                    .lineSpacing(14)
                    .environment(\.layoutDirection, .rightToLeft)
                    .padding(.horizontal, 6)

                Text("“\(ayah.translation(for: language))”")
                    .font(.system(size: 13.5, weight: .regular))
                    .foregroundStyle(t.secondaryInk)
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
                    .padding(.horizontal, 8)

                Rectangle()
                    .fill(t.hairline)
                    .frame(width: 44, height: 1)

                Text("Al-Qur'an · Juz \(ayah.juz) · \(L.page(language)) \(ayah.page)")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk.opacity(0.75))
            }
            .padding(.horizontal, 34)
            .padding(.vertical, 44)
        }
        .frame(width: 390)
    }
}
