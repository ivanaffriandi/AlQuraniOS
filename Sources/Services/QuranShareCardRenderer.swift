import SwiftUI
import UIKit

// MARK: - Minimalist Editorial Verse Share Card Generator (PNG for Stories / WhatsApp / AirDrop)

@MainActor
enum QuranShareCardRenderer {
    static func renderImage(
        surah: Surah,
        ayah: Ayah,
        theme: QuranAppTheme,
        fontChoice: ArabicFontChoice
    ) -> UIImage? {
        let card = ShareVerseCardView(
            surah: surah,
            ayah: ayah,
            theme: theme,
            fontChoice: fontChoice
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
    let fontChoice: ArabicFontChoice

    var body: some View {
        let t = theme.tokens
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
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .strokeBorder(t.accent.opacity(0.8), lineWidth: 1.2)
                        .frame(width: 14, height: 14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(t.softGold.opacity(0.75), lineWidth: 1.0)
                                .rotationEffect(.degrees(45))
                        )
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

                Text("“\(ayah.translation)”")
                    .font(.system(size: 13.5, weight: .regular))
                    .foregroundStyle(t.secondaryInk)
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
                    .padding(.horizontal, 8)

                Rectangle()
                    .fill(t.hairline)
                    .frame(width: 44, height: 1)

                Text("al-qur'an · juz \(ayah.juz) · halaman \(ayah.page)")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk.opacity(0.72))
            }
            .padding(.horizontal, 34)
            .padding(.vertical, 44)
        }
        .frame(width: 390)
    }
}
