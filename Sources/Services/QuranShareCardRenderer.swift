import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Live Optical Horizon, Editorial Minimal & True Transparent PNG Share Card Studio (Instagram Stories & iMessage Ready!)

enum QuranShareBackdropStyle: String, CaseIterable, Identifiable, Sendable {
    case opticalHorizon
    case editorialMinimal
    case transparentSticker

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .opticalHorizon:
            return L.m(lang, en: "Optical", id: "Optik Hidup", nl: "Optisch", fr: "Optique", de: "Optisch", zh: "光影地平线", ja: "光学背景")
        case .editorialMinimal:
            return L.m(lang, en: "Minimal", id: "Minimalis", nl: "Minimaal", fr: "Minimal", de: "Minimal", zh: "极简纸感", ja: "ミニマル")
        case .transparentSticker:
            return L.m(lang, en: "Transparent", id: "Transparan", nl: "Transparant", fr: "Transparent", de: "Transparent", zh: "透明贴纸", ja: "透過PNG")
        }
    }

    var systemIcon: String {
        switch self {
        case .opticalHorizon: return "sun.horizon.fill"
        case .editorialMinimal: return "rectangle.portrait"
        case .transparentSticker: return "square.on.square.dashed"
        }
    }
}

enum QuranShareFormatAspect: String, CaseIterable, Identifiable, Sendable {
    case story9x16
    case card4x5

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .story9x16:
            return L.m(lang, en: "Stories 9:16", id: "Stories 9:16", nl: "Story 9:16", fr: "Story 9:16", de: "Story 9:16", zh: "快拍 9:16", ja: "ストーリー 9:16")
        case .card4x5:
            return L.m(lang, en: "Card · iMessage", id: "Kartu · iMessage", nl: "Kaart · iMessage", fr: "Carte · iMessage", de: "Karte · iMessage", zh: "卡片 · 信息", ja: "カード · iMessage")
        }
    }
}

enum QuranSharePayload {
    case verse(surah: Surah, ayah: Ayah)
    case note(QuranJournalNote)
}

@MainActor
enum QuranShareCardRenderer {
    static func renderVerseImage(
        surah: Surah,
        ayah: Ayah,
        theme: QuranAppTheme,
        isDark: Bool,
        fontChoice: ArabicFontChoice,
        language: AppLanguage,
        backdrop: QuranShareBackdropStyle = .opticalHorizon,
        aspect: QuranShareFormatAspect = .story9x16
    ) -> UIImage? {
        let card = ShareVerseCardView(
            surah: surah,
            ayah: ayah,
            theme: theme,
            isDark: isDark,
            fontChoice: fontChoice,
            language: language,
            backdrop: backdrop,
            isStoryFormat: aspect == .story9x16,
            isStaticSnapshot: true
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        renderer.isOpaque = (backdrop != .transparentSticker)
        return renderer.uiImage
    }

    /// Backwards-compatible 4:5 portrait verse card (`1080×1350` at 3×).
    static func renderImage(
        surah: Surah,
        ayah: Ayah,
        theme: QuranAppTheme,
        isDark: Bool,
        fontChoice: ArabicFontChoice,
        language: AppLanguage
    ) -> UIImage? {
        renderVerseImage(
            surah: surah,
            ayah: ayah,
            theme: theme,
            isDark: isDark,
            fontChoice: fontChoice,
            language: language,
            backdrop: .editorialMinimal,
            aspect: .card4x5
        )
    }

    /// Backwards-compatible 9:16 Instagram Story verse card (`1080×1920` at 3×).
    static func renderStoryImage(
        surah: Surah,
        ayah: Ayah,
        theme: QuranAppTheme,
        isDark: Bool,
        fontChoice: ArabicFontChoice,
        language: AppLanguage
    ) -> UIImage? {
        renderVerseImage(
            surah: surah,
            ayah: ayah,
            theme: theme,
            isDark: isDark,
            fontChoice: fontChoice,
            language: language,
            backdrop: .opticalHorizon,
            aspect: .story9x16
        )
    }

    /// Renders a shareable Journal Note & Quote card (`1080px` wide at 3×) in Optical, Minimal, or True Transparent PNG mode.
    static func renderNoteImage(
        note: QuranJournalNote,
        theme: QuranAppTheme,
        isDark: Bool,
        fontChoice: ArabicFontChoice,
        language: AppLanguage,
        backdrop: QuranShareBackdropStyle = .opticalHorizon,
        aspect: QuranShareFormatAspect = .card4x5
    ) -> UIImage? {
        let card = ShareNoteCardView(
            note: note,
            theme: theme,
            isDark: isDark,
            fontChoice: fontChoice,
            language: language,
            backdrop: backdrop,
            isStoryFormat: aspect == .story9x16,
            isStaticSnapshot: true
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        renderer.isOpaque = (backdrop != .transparentSticker)
        return renderer.uiImage
    }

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
            language: language,
            backdrop: .opticalHorizon,
            aspect: .card4x5
        ) {
            presentPNGShare(image: img, fileNamePrefix: "AlQuran-Journal")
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

    /// Copies lossless PNG data with full alpha channel directly to `UIPasteboard` (ready to paste as transparent sticker in IG Stories & iMessage!).
    @discardableResult
    static func copyLosslessPNGToPasteboard(image: UIImage) -> Bool {
        guard let pngData = image.pngData() else { return false }
        UIPasteboard.general.setData(pngData, forPasteboardType: UTType.png.identifier)
        return true
    }

    /// Exports via a real `.png` file URL so iMessage, AirDrop, Save Image, & Telegram preserve 100% alpha transparency and crispness.
    static func presentPNGShare(image: UIImage, fileNamePrefix: String = "AlQuran-Card") {
        if let pngData = image.pngData() {
            let tempDir = FileManager.default.temporaryDirectory
            let cleanURL = tempDir.appendingPathComponent("\(fileNamePrefix).png")
            try? FileManager.default.removeItem(at: cleanURL)
            if (try? pngData.write(to: cleanURL, options: .atomic)) != nil {
                presentSystemShare(items: [cleanURL])
                return
            }
        }
        presentSystemShare(items: [image])
    }

    /// Attempts direct launch into Instagram Stories composer (`instagram-stories://share`).
    /// When `asTransparentSticker` is true, sends as a movable transparent overlay sticker on top of the user's live camera/photo!
    @discardableResult
    static func openInstagramStory(image: UIImage, asTransparentSticker: Bool = false) -> Bool {
        guard let pngData = image.pngData(),
              let url = URL(string: "instagram-stories://share?source_application=com.ivanaffriandi.alquran"),
              UIApplication.shared.canOpenURL(url) else {
            return false
        }
        let payload: [String: Any]
        if asTransparentSticker {
            payload = [
                "com.instagram.sharedSticker.stickerImage": pngData,
                "com.instagram.sharedSticker.backgroundTopColor": "#0E1622",
                "com.instagram.sharedSticker.backgroundBottomColor": "#1A2838"
            ]
        } else {
            payload = [
                "com.instagram.sharedSticker.backgroundImage": pngData
            ]
        }
        UIPasteboard.general.setItems([payload], options: [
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

// MARK: - Interactive Share Card Studio UI (Embeddable Inside Drawers + Standalone Sheet)

struct QuranShareCardStudioSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranDismiss) private var dismiss

    let payload: QuranSharePayload

    var body: some View {
        let lang = store.language
        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.shareCard(lang),
                onClose: { dismiss() }
            )
        } content: {
            QuranShareCardStudioView(payload: payload) {
                dismiss()
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 16)
        }
    }
}

struct QuranShareCardStudioView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Namespace private var studioSegmentedNS

    let payload: QuranSharePayload
    var onDone: (() -> Void)? = nil

    @State private var backdrop: QuranShareBackdropStyle = .opticalHorizon
    @State private var aspect: QuranShareFormatAspect = .story9x16
    @State private var cardIsDark: Bool = false
    @State private var didSeedMode: Bool = false

    private var systemIsDark: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let activeTheme = store.effectiveTheme
        let fontChoice = store.arabicFontChoice

        VStack(spacing: 12) {
            // 1. Live Interactive Scaled Card Preview Stage (with Checkerboard Alpha Stage when Transparent!)
            ZStack {
                if backdrop == .transparentSticker {
                    ShareTransparencyCheckerboard(isDark: systemIsDark)
                } else {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(t.insetSurface.opacity(systemIsDark ? 0.65 : 0.72))
                }

                Group {
                    switch payload {
                    case .verse(let surah, let ayah):
                        ShareVerseCardView(
                            surah: surah,
                            ayah: ayah,
                            theme: activeTheme,
                            isDark: cardIsDark,
                            fontChoice: fontChoice,
                            language: lang,
                            backdrop: backdrop,
                            isStoryFormat: aspect == .story9x16,
                            isStaticSnapshot: false
                        )
                    case .note(let note):
                        ShareNoteCardView(
                            note: note,
                            theme: activeTheme,
                            isDark: cardIsDark,
                            fontChoice: fontChoice,
                            language: lang,
                            backdrop: backdrop,
                            isStoryFormat: aspect == .story9x16,
                            isStaticSnapshot: false
                        )
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: backdrop == .transparentSticker ? 0 : 20, style: .continuous))
                .shadow(color: Color.black.opacity(systemIsDark ? 0.34 : 0.12), radius: 16, x: 0, y: 8)
                .scaleEffect(aspect == .story9x16 ? 0.46 : 0.56)
                .frame(
                    width: aspect == .story9x16 ? 176 : 210,
                    height: aspect == .story9x16 ? 302 : 264
                )
            }
            .frame(maxWidth: .infinity)
            .frame(height: aspect == .story9x16 ? 322 : 284)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(t.hairline, lineWidth: 0.8)
            )
            .overlay(alignment: .topTrailing) {
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        cardIsDark.toggle()
                    }
                } label: {
                    Image(systemName: cardIsDark ? "moon.stars.fill" : "sun.max.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 32, height: 32)
                        .background(t.elevatedSurface.opacity(0.92), in: Circle())
                        .overlay(Circle().strokeBorder(t.hairline, lineWidth: 0.75))
                }
                .quranLiquidPress(intensity: 1.15)
                .padding(10)
                .accessibilityLabel(L.m(lang, en: "Toggle Card Light/Dark", id: "Ubah Mode Terang/Gelap Kartu", nl: "Licht/Donker", fr: "Clair/Sombre", de: "Hell/Dunkel", zh: "切换卡片明暗", ja: "明暗切替"))
            }

            // 2. Backdrop Style Selector: [ Optik Hidup · Minimalis · Transparan ]
            HStack(spacing: 5) {
                ForEach(QuranShareBackdropStyle.allCases) { item in
                    let active = (backdrop == item)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            backdrop = item
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: item.systemIcon)
                                .font(.system(size: 11, weight: active ? .semibold : .medium))
                            Text(item.title(for: lang))
                                .font(.system(size: 11.8, weight: active ? .semibold : .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                        }
                        .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .background {
                            if active {
                                Capsule(style: .continuous)
                                    .fill(t.elevatedSurface)
                                    .overlay(Capsule(style: .continuous).strokeBorder(t.hairline, lineWidth: 0.75))
                                    .matchedGeometryEffect(id: "shareBackdropActivePill", in: studioSegmentedNS)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(t.insetSurface.opacity(systemIsDark ? 0.78 : 0.68), in: Capsule(style: .continuous))

            // 3. Aspect Format Selector: [ Stories 9:16 · Kartu / iMessage ]
            HStack(spacing: 5) {
                ForEach(QuranShareFormatAspect.allCases) { fmt in
                    let active = (aspect == fmt)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            aspect = fmt
                        }
                    } label: {
                        Text(fmt.title(for: lang))
                            .font(.system(size: 11.8, weight: active ? .semibold : .medium))
                            .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 32)
                            .background {
                                if active {
                                    Capsule(style: .continuous)
                                        .fill(t.elevatedSurface)
                                        .overlay(Capsule(style: .continuous).strokeBorder(t.hairline, lineWidth: 0.75))
                                        .matchedGeometryEffect(id: "shareAspectActivePill", in: studioSegmentedNS)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(t.insetSurface.opacity(systemIsDark ? 0.78 : 0.68), in: Capsule(style: .continuous))

            // 4. Direct Export Actions: [ Salin PNG ] · [ Instagram Stories ] · [ Bagikan / iMessage ]
            HStack(spacing: 8) {
                Button {
                    guard let img = renderCurrentCard(theme: activeTheme, fontChoice: fontChoice, lang: lang) else { return }
                    if QuranShareCardRenderer.copyLosslessPNGToPasteboard(image: img) {
                        QuranHaptics.success()
                        store.showToast(
                            backdrop == .transparentSticker
                                ? L.m(lang, en: "Transparent PNG copied", id: "PNG transparan disalin", nl: "Transparante PNG gekopieerd", fr: "PNG transparent copié", de: "Transparentes PNG kopiert", zh: "已复制透明 PNG", ja: "透過PNGをコピーしました")
                                : L.m(lang, en: "Card copied to clipboard", id: "Kartu PNG disalin", nl: "Kaart gekopieerd", fr: "Carte copiée", de: "Karte kopiert", zh: "卡片已复制", ja: "カードをコピーしました")
                        )
                    }
                } label: {
                    HStack(spacing: 5.5) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 12.5, weight: .semibold))
                        Text(L.m(lang, en: "Copy", id: "Salin", nl: "Kopieer", fr: "Copier", de: "Kopieren", zh: "复制", ja: "コピー"))
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(t.primaryInk)
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(t.elevatedSurface, in: Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(t.hairline, lineWidth: 0.8))
                }
                .quranLiquidPress(intensity: 1.12)

                Button {
                    guard let img = renderCurrentCard(theme: activeTheme, fontChoice: fontChoice, lang: lang) else { return }
                    let asSticker = (backdrop == .transparentSticker)
                    if QuranShareCardRenderer.openInstagramStory(image: img, asTransparentSticker: asSticker) {
                        QuranHaptics.success()
                        onDone?()
                    } else {
                        _ = QuranShareCardRenderer.copyLosslessPNGToPasteboard(image: img)
                        store.showToast(L.storyReadyToast(lang))
                        QuranShareCardRenderer.presentPNGShare(image: img, fileNamePrefix: "AlQuran-Story")
                    }
                } label: {
                    HStack(spacing: 5.5) {
                        Image(systemName: "camera.aperture")
                            .font(.system(size: 13, weight: .semibold))
                        Text("Stories")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(t.primaryInk)
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(t.elevatedSurface, in: Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(t.hairline, lineWidth: 0.8))
                }
                .quranLiquidPress(intensity: 1.12)

                Button {
                    guard let img = renderCurrentCard(theme: activeTheme, fontChoice: fontChoice, lang: lang) else { return }
                    QuranHaptics.selection()
                    QuranShareCardRenderer.presentPNGShare(
                        image: img,
                        fileNamePrefix: backdrop == .transparentSticker ? "AlQuran-Sticker" : "AlQuran-Card"
                    )
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 13, weight: .bold))
                        Text(L.m(lang, en: "Share", id: "Bagikan", nl: "Deel", fr: "Partager", de: "Teilen", zh: "分享", ja: "共有"))
                            .font(.system(size: 13.5, weight: .semibold))
                    }
                    .foregroundStyle(t.primaryButtonLabel)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(t.accent, in: Capsule(style: .continuous))
                }
                .quranLiquidPress(intensity: 1.12)
            }
        }
        .onAppear {
            guard !didSeedMode else { return }
            didSeedMode = true
            cardIsDark = systemIsDark
            if case .note = payload {
                aspect = .card4x5
            }
        }
    }

    private func renderCurrentCard(
        theme: QuranAppTheme,
        fontChoice: ArabicFontChoice,
        lang: AppLanguage
    ) -> UIImage? {
        switch payload {
        case .verse(let surah, let ayah):
            return QuranShareCardRenderer.renderVerseImage(
                surah: surah,
                ayah: ayah,
                theme: theme,
                isDark: cardIsDark,
                fontChoice: fontChoice,
                language: lang,
                backdrop: backdrop,
                aspect: aspect
            )
        case .note(let note):
            return QuranShareCardRenderer.renderNoteImage(
                note: note,
                theme: theme,
                isDark: cardIsDark,
                fontChoice: fontChoice,
                language: lang,
                backdrop: backdrop,
                aspect: aspect
            )
        }
    }
}

private struct ShareTransparencyCheckerboard: View {
    let isDark: Bool

    var body: some View {
        let dark = isDark
        Canvas { ctx, size in
            let cell: CGFloat = 14
            let c1 = dark ? Color(white: 0.14) : Color(white: 0.95)
            let c2 = dark ? Color(white: 0.19) : Color(white: 0.89)
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(c1))
            var row = 0
            var y: CGFloat = 0
            while y < size.height {
                var col = 0
                var x: CGFloat = 0
                while x < size.width {
                    if (row + col) % 2 == 1 {
                        ctx.fill(Path(CGRect(x: x, y: y, width: cell, height: cell)), with: .color(c2))
                    }
                    x += cell
                    col += 1
                }
                y += cell
                row += 1
            }
        }
    }
}

// MARK: - Verse Share Card (Optical Live Surah Horizon · Editorial Minimal · True Alpha Transparent Sticker)

private struct ShareVerseCardView: View {
    let surah: Surah
    let ayah: Ayah
    let theme: QuranAppTheme
    let isDark: Bool
    let fontChoice: ArabicFontChoice
    let language: AppLanguage
    var backdrop: QuranShareBackdropStyle = .opticalHorizon
    let isStoryFormat: Bool
    var isStaticSnapshot: Bool = true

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
                return 32.5
            } else {
                if charCount > 320 { return 15.5 }
                if charCount > 200 { return 18.5 }
                if charCount > 110 { return 22.5 }
                return 27.0
            }
        }()

        let transSize: CGFloat = {
            if isStoryFormat {
                if charCount > 320 { return 11.5 }
                if charCount > 180 { return 12.6 }
                return 13.6
            } else {
                return charCount > 240 ? 11.4 : 12.5
            }
        }()

        ZStack {
            switch backdrop {
            case .opticalHorizon:
                t.canvas
                QuranSurahAtmosphereBackground(
                    surahNumber: surah.number,
                    isDark: isDark,
                    isPaused: isStaticSnapshot,
                    tokens: t,
                    isStaticSnapshot: isStaticSnapshot,
                    showReadabilityVeil: false
                )
            case .editorialMinimal:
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
            case .transparentSticker:
                Color.clear
            }

            if isStoryFormat {
                storyLayout(
                    tokens: t,
                    cardW: cardW,
                    arabSize: arabSize,
                    transSize: transSize,
                    isShortVerse: isShortVerse
                )
            } else {
                portraitLayout(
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

    private func storyLayout(
        tokens t: QuranThemeTokens,
        cardW: CGFloat,
        arabSize: CGFloat,
        transSize: CGFloat,
        isShortVerse: Bool
    ) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 64)

            translucentVerseCard(
                tokens: t,
                width: cardW - 44,
                arabSize: arabSize,
                transSize: transSize,
                isShortVerse: isShortVerse,
                verticalPadding: 27
            )

            Spacer(minLength: 26)

            signatureBadge(tokens: t)
                .padding(.bottom, 56)
        }
    }

    private func portraitLayout(
        tokens t: QuranThemeTokens,
        cardW: CGFloat,
        arabSize: CGFloat,
        transSize: CGFloat,
        isShortVerse: Bool
    ) -> some View {
        VStack(spacing: 14) {
            Spacer(minLength: 16)

            translucentVerseCard(
                tokens: t,
                width: cardW - 42,
                arabSize: arabSize,
                transSize: transSize,
                isShortVerse: isShortVerse,
                verticalPadding: 22
            )

            signatureBadge(tokens: t)

            Spacer(minLength: 16)
        }
    }

    private func signatureBadge(tokens t: QuranThemeTokens) -> some View {
        let needsPill = (backdrop != .editorialMinimal)
        return HStack(spacing: 6.5) {
            Image("ThuluthCalligraphyMark")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(height: 15.5)
                .foregroundStyle(t.primaryInk.opacity(isDark ? 0.86 : 0.80))

            Text("Al-Qur'an")
                .font(.system(size: 11.8, weight: .semibold))
                .tracking(-0.1)
                .foregroundStyle(t.primaryInk.opacity(0.84))
        }
        .padding(.horizontal, needsPill ? 14 : 6)
        .padding(.vertical, needsPill ? 6.5 : 2)
        .background {
            if needsPill {
                Capsule(style: .continuous)
                    .fill(t.elevatedSurface.opacity(backdrop == .transparentSticker ? (isDark ? 0.86 : 0.92) : (isDark ? 0.72 : 0.82)))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(
                                Color.white.opacity(isDark ? 0.24 : 0.86),
                                lineWidth: 0.75
                            )
                    )
            }
        }
    }

    private func translucentVerseCard(
        tokens t: QuranThemeTokens,
        width: CGFloat,
        arabSize: CGFloat,
        transSize: CGFloat,
        isShortVerse: Bool,
        verticalPadding: CGFloat
    ) -> some View {
        let surfaceOpacity: Double = {
            switch backdrop {
            case .opticalHorizon: return isDark ? 0.78 : 0.84
            case .editorialMinimal: return isDark ? 0.86 : 0.93
            case .transparentSticker: return isDark ? 0.84 : 0.90
            }
        }()

        return VStack(alignment: isShortVerse ? .center : .leading, spacing: 19) {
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
                    t.primaryInk.opacity(isDark ? 0.09 : 0.05),
                    in: Capsule(style: .continuous)
                )

                Spacer(minLength: 6)

                Text(surah.arabicName)
                    .font(fontChoice.swiftUIFont(size: 18.5))
                    .foregroundStyle(t.primaryInk.opacity(isDark ? 0.90 : 0.84))
                    .environment(\.layoutDirection, .rightToLeft)
            }

            Text(ayah.arabic + "\u{00A0}" + ayah.ornateMarker)
                .font(fontChoice.swiftUIFont(size: arabSize))
                .foregroundStyle(t.primaryInk)
                .multilineTextAlignment(isShortVerse ? .center : .trailing)
                .lineSpacing(fontChoice.lineSpacingAdjustment(for: 12))
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity, alignment: isShortVerse ? .center : .trailing)
                .environment(\.layoutDirection, .rightToLeft)
                .padding(.top, 2)

            Rectangle()
                .fill(t.hairline.opacity(isDark ? 0.85 : 0.72))
                .frame(height: 0.65)

            Text(ayah.translation(for: language))
                .font(.system(size: transSize, weight: .regular))
                .foregroundStyle(t.primaryInk.opacity(isDark ? 0.88 : 0.82))
                .multilineTextAlignment(isShortVerse ? .center : .leading)
                .lineSpacing(4.6)
                .minimumScaleFactor(0.78)
                .frame(maxWidth: .infinity, alignment: isShortVerse ? .center : .leading)

            HStack(spacing: 6) {
                Text(surah.meaning(for: language))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(t.secondaryInk.opacity(0.82))
                    .lineLimit(1)

                Spacer(minLength: 8)

                Text("Juz \(ayah.juz) · \(L.page(language)) \(ayah.page)")
                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.72))
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, verticalPadding)
        .frame(width: width)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(t.elevatedSurface.opacity(surfaceOpacity))

                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isDark ? 0.12 : 0.58),
                                Color.clear,
                                t.accent.opacity(isDark ? 0.08 : 0.035)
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
                            Color.white.opacity(isDark ? 0.34 : 0.94),
                            t.hairline.opacity(0.55)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.95
                )
        )
        .shadow(
            color: Color.black.opacity(backdrop == .transparentSticker ? 0.18 : (isDark ? 0.36 : 0.09)),
            radius: backdrop == .transparentSticker ? 16 : 24,
            x: 0,
            y: backdrop == .transparentSticker ? 6 : 11
        )
    }
}

// MARK: - Journal Note & Quote Share Card (Optical Horizon · Editorial Minimal · True Alpha Transparent Sticker)

private struct ShareNoteCardView: View {
    let note: QuranJournalNote
    let theme: QuranAppTheme
    let isDark: Bool
    let fontChoice: ArabicFontChoice
    let language: AppLanguage
    var backdrop: QuranShareBackdropStyle = .opticalHorizon
    var isStoryFormat: Bool = false
    var isStaticSnapshot: Bool = true

    var body: some View {
        let t = theme.previewTokens(isDark: isDark)
        let cardW: CGFloat = 360
        let accent = note.tint != .none ? note.tint.swatchColor : t.accent
        let opticalSurahNum = note.quotedVerses.first?.surahNumber ?? 55

        ZStack {
            switch backdrop {
            case .opticalHorizon:
                t.canvas
                if note.atmosphere != .none {
                    JournalPaperAtmosphereView(atmosphere: note.atmosphere, isDark: isDark, intensity: 1.0)
                } else {
                    QuranSurahAtmosphereBackground(
                        surahNumber: opticalSurahNum,
                        isDark: isDark,
                        isPaused: isStaticSnapshot,
                        tokens: t,
                        isStaticSnapshot: isStaticSnapshot,
                        showReadabilityVeil: false
                    )
                }
            case .editorialMinimal:
                t.canvas
                RadialGradient(
                    colors: [accent.opacity(isDark ? 0.20 : 0.10), .clear],
                    center: .topLeading,
                    startRadius: 10,
                    endRadius: 280
                )
            case .transparentSticker:
                Color.clear
            }

            VStack(spacing: 16) {
                if isStoryFormat {
                    Spacer(minLength: 48)
                }

                noteFloatingCard(tokens: t, accent: accent)
                    .padding(.horizontal, 22)

                if isStoryFormat {
                    Spacer(minLength: 48)
                }
            }
            .padding(.vertical, isStoryFormat ? 0 : 22)
        }
        .frame(width: cardW, height: isStoryFormat ? 640 : nil)
        .fixedSize(horizontal: false, vertical: !isStoryFormat)
        .clipped()
    }

    private func noteFloatingCard(tokens t: QuranThemeTokens, accent: Color) -> some View {
        let surfaceOpacity: Double = {
            switch backdrop {
            case .opticalHorizon: return isDark ? 0.80 : 0.86
            case .editorialMinimal: return isDark ? 0.90 : 0.95
            case .transparentSticker: return isDark ? 0.86 : 0.92
            }
        }()
        let cleanTitle = note.title.trimmingCharacters(in: .whitespacesAndNewlines)

        return VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 8) {
                if !cleanTitle.isEmpty {
                    Text(cleanTitle)
                        .font(.system(size: 16, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(2)
                } else {
                    Text("Al-Qur'an · \(L.savedTitle(language))")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                }
                Spacer()
                Image("ThuluthCalligraphyMark")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 16)
                    .foregroundStyle(t.primaryInk.opacity(0.78))
            }

            ForEach(Array(note.blocks.prefix(isStoryFormat ? 5 : 6))) { block in
                switch block {
                case .text(_, let text, _):
                    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty {
                        Text(trimmed)
                            .font(.system(size: 13.2))
                            .foregroundStyle(t.primaryInk.opacity(0.88))
                            .lineSpacing(4.2)
                            .lineLimit(isStoryFormat ? 8 : 11)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                case .checklist(_, let items):
                    let cleanItems = items.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                    if !cleanItems.isEmpty {
                        VStack(alignment: .leading, spacing: 5) {
                            ForEach(cleanItems.prefix(4)) { item in
                                HStack(spacing: 7) {
                                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 12))
                                        .foregroundStyle(item.isCompleted ? accent : t.secondaryInk)
                                    Text(item.text)
                                        .font(.system(size: 12.5))
                                        .strikethrough(item.isCompleted)
                                        .foregroundStyle(item.isCompleted ? t.secondaryInk : t.primaryInk)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }

                case .quote(_, let quote):
                    VStack(alignment: .leading, spacing: 7) {
                        Text(quote.arabic)
                            .font(fontChoice.swiftUIFont(size: 19.5))
                            .foregroundStyle(t.primaryInk)
                            .multilineTextAlignment(.trailing)
                            .lineLimit(4)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .environment(\.layoutDirection, .rightToLeft)

                        Text(quote.translation(for: language))
                            .font(.system(size: 12))
                            .foregroundStyle(t.primaryInk.opacity(0.82))
                            .lineSpacing(3.2)
                            .lineLimit(4)

                        Text("QS. \(quote.surahName) · \(quote.referenceBadge)")
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(accent)
                    }
                    .padding(12.5)
                    .background(accent.opacity(isDark ? 0.16 : 0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                case .photo(_, let fileName, _):
                    if let img = JournalPhotoStorage.loadImage(named: fileName) {
                        let aspect = min(1.85, max(1.05, img.size.width / max(1.0, img.size.height)))
                        Color.clear
                            .aspectRatio(aspect, contentMode: .fit)
                            .frame(maxWidth: .infinity)
                            .overlay {
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFill()
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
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

                case .voiceNote(_, _, let dur, let samples):
                    HStack(spacing: 8) {
                        Image(systemName: "waveform")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(accent)
                            .frame(width: 24, height: 24)
                            .background(accent.opacity(isDark ? 0.22 : 0.13), in: Circle())

                        let barColor = accent.opacity(0.75)
                        Canvas { ctx, size in
                            let bars = samples.isEmpty ? Array(repeating: Float(0.35), count: 22) : samples
                            let midY = size.height * 0.5
                            let count = 22
                            let barW: CGFloat = 2.2
                            let step = (size.width - CGFloat(count) * barW) / CGFloat(max(1, count - 1))
                            for i in 0..<count {
                                let idx = min(bars.count - 1, Int((Double(i) / Double(count - 1)) * Double(bars.count - 1)))
                                let h = max(3.0, (size.height - 2.0) * CGFloat(min(1.0, max(0.14, bars[idx]))))
                                let rect = CGRect(x: CGFloat(i) * (barW + step), y: midY - h * 0.5, width: barW, height: h)
                                ctx.fill(Path(roundedRect: rect, cornerRadius: 1.1), with: .color(barColor))
                            }
                        }
                        .frame(width: 118, height: 16)

                        Text(JournalVoiceNoteStorage.formatDuration(dur))
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                    .padding(.leading, 6)
                    .padding(.trailing, 11)
                    .frame(height: 32)
                    .background(t.insetSurface.opacity(isDark ? 0.72 : 0.84), in: Capsule())
                }
            }

            Rectangle()
                .fill(t.hairline.opacity(0.75))
                .frame(height: 0.65)

            HStack {
                let cleanTags = note.tags.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
                if !cleanTags.isEmpty {
                    Text(cleanTags.prefix(2).map { "#\($0)" }.joined(separator: "  "))
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(accent)
                } else {
                    Text("Al-Qur'an")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                }
                Spacer()
                Text(note.updatedAt, style: .date)
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.80))
            }
        }
        .padding(22)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(t.elevatedSurface.opacity(surfaceOpacity))

                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isDark ? 0.12 : 0.56),
                                Color.clear,
                                accent.opacity(isDark ? 0.08 : 0.035)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(isDark ? 0.34 : 0.94),
                            t.hairline.opacity(0.55)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.95
                )
        )
        .shadow(
            color: Color.black.opacity(backdrop == .transparentSticker ? 0.18 : (isDark ? 0.34 : 0.08)),
            radius: backdrop == .transparentSticker ? 15 : 22,
            x: 0,
            y: backdrop == .transparentSticker ? 6 : 10
        )
    }
}
