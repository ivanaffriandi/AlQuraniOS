import SwiftUI
import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins
import AVFoundation

// MARK: - 0. Shared Floating Native iOS 26 / 27 Liquid Glass Subpage Header

struct FaithCircleSubpageHeader<Trailing: View>: View {
    let title: String
    var showLiveDot: Bool = false
    let tokens: QuranThemeTokens
    let lang: AppLanguage
    let onBack: () -> Void
    @ViewBuilder var trailing: () -> Trailing

    init(
        title: String,
        showLiveDot: Bool = false,
        tokens: QuranThemeTokens,
        lang: AppLanguage,
        onBack: @escaping () -> Void,
        @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }
    ) {
        self.title = title
        self.showLiveDot = showLiveDot
        self.tokens = tokens
        self.lang = lang
        self.onBack = onBack
        self.trailing = trailing
    }

    var body: some View {
        glassContainer {
            HStack(spacing: 8) {
                Button {
                    QuranHaptics.light()
                    onBack()
                } label: {
                    QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                        .foregroundStyle(tokens.primaryInk)
                        .frame(width: 40, height: 40)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L.m(lang, en: "Back", id: "Kembali", nl: "Terug", fr: "Retour", de: "Zurück", zh: "返回", ja: "戻る"))

                HStack(spacing: 7) {
                    if showLiveDot {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 7, height: 7)
                    }
                    Text(title)
                        .font(.system(size: 15.5, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(tokens.primaryInk)
                        .lineLimit(1)
                }
                .padding(.horizontal, 15)
                .frame(height: 40)
                .quranGlassCapsule(interactive: false)

                Spacer(minLength: 8)

                trailing()
            }
        }
        .quranSubpageFloatingHeaderAnchor()
        .quranAdaptiveCanvasColumn()
        .zIndex(20)
    }

    @ViewBuilder
    private func glassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }
}

// MARK: - 1. Native CoreImage Crisp Vector-Sharp QR Code Generator

enum FaithCircleQRGenerator {
    private static let ciContext = CIContext()

    static func makeQRImage(for payload: String, dimension: CGFloat = 540) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(payload.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }

        let scale = max(4.0, floor(dimension / max(1.0, output.extent.width)))
        let transformed = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))

        let colorFilter = CIFilter.falseColor()
        colorFilter.inputImage = transformed
        colorFilter.color0 = CIColor(red: 0.06, green: 0.08, blue: 0.12, alpha: 1.0)
        colorFilter.color1 = CIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)

        guard let colored = colorFilter.outputImage,
              let cgImg = ciContext.createCGImage(colored, from: colored.extent) else {
            return nil
        }
        return UIImage(cgImage: cgImg)
    }
}

// MARK: - 2. Interactive 3D Touch-Parallax Apple Wallet Invite Pass

struct FaithCircleWalletInviteCardView: View {
    let circleName: String
    let inviteCode: String
    let memberCount: Int
    let maxMembers: Int
    let tokens: QuranThemeTokens
    let isDark: Bool
    let lang: AppLanguage
    var copiedBadgeActive: Bool = false
    var onTapCode: (() -> Void)? = nil

    private var deepLinkString: String {
        CircleConfig.joinDeepLinkURL(for: inviteCode).absoluteString
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        L.m(
                            lang,
                            en: "Circle Pass",
                            id: "Kartu Circle",
                            nl: "Circle Pass",
                            fr: "Carte Cercle",
                            de: "Circle-Karte",
                            zh: "共修通行卡",
                            ja: "サークルパス"
                        )
                    )
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(tokens.secondaryInk)

                    Text(circleName)
                        .font(.system(size: 19, weight: .semibold))
                        .tracking(-0.3)
                        .foregroundStyle(tokens.primaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 10)

                Text("\(memberCount)/\(maxMembers)")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(tokens.accent)
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .background(tokens.accent.opacity(isDark ? 0.16 : 0.10), in: Capsule(style: .continuous))
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 16)

            Divider()
                .overlay(tokens.hairline)
                .padding(.horizontal, 20)

            VStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white)

                    if let qrUI = FaithCircleQRGenerator.makeQRImage(for: deepLinkString, dimension: 540) {
                        Image(uiImage: qrUI)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .padding(14)
                    }
                }
                .frame(width: 176, height: 176)

                Button {
                    onTapCode?()
                } label: {
                    HStack(spacing: 6) {
                        if copiedBadgeActive {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(tokens.accent)
                        }
                        Text(
                            copiedBadgeActive
                                ? L.m(lang, en: "Copied", id: "Tersalin", nl: "Gekopieerd", fr: "Copié", de: "Kopiert", zh: "已复制", ja: "コピー済")
                                : "#IMN-\(inviteCode)"
                        )
                        .font(.system(size: 16, weight: .semibold, design: copiedBadgeActive ? .default : .monospaced))
                        .tracking(copiedBadgeActive ? 0 : 1.0)
                        .foregroundStyle(copiedBadgeActive ? tokens.accent : tokens.primaryInk)
                        .contentTransition(.numericText())
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 32)
                    .background(tokens.insetSurface, in: Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(onTapCode == nil)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
        }
        .frame(width: 304)
        .quranEditorialSurface(cornerRadius: 24)
    }

    static func whatsAppInviteMessage(circleName: String, code: String, lang: AppLanguage) -> String {
        let link = CircleConfig.joinDeepLinkURL(for: code).absoluteString
        return L.m(
            lang,
            en: "Assalamu'alaikum, join our private Circle \"\(circleName)\" on Al-Qur'an.\n\nOpen: \(link)\nInvite code: #IMN-\(code)",
            id: "Assalamu'alaikum, yuk gabung ke Circle \"\(circleName)\" di aplikasi Al-Qur'an.\n\nBuka: \(link)\nKode undangan: #IMN-\(code)",
            nl: "Assalamu'alaikum, doe mee met onze Circle \"\(circleName)\" in Al-Qur'an.\n\nLink: \(link)\nCode: #IMN-\(code)",
            fr: "Assalamu'alaikum, rejoins notre Cercle \"\(circleName)\" sur Al-Qur'an.\n\nLien : \(link)\nCode : #IMN-\(code)",
            de: "Assalamu'alaikum, tritt unserem Kreis \"\(circleName)\" in Al-Qur'an bei.\n\nLink: \(link)\nCode: #IMN-\(code)",
            zh: "赛俩目！邀请你加入 Al-Qur'an 共修圈「\(circleName)」。\n\n链接：\(link)\n口令：#IMN-\(code)",
            ja: "アッサラーム・アライクム！Al-Qur'an のサークル「\(circleName)」に参加しませんか。\n\nリンク: \(link)\nコード: #IMN-\(code)"
        )
    }
}

struct FaithCircleInvitePageView: View {
    @ObservedObject var manager: FaithCircleManager
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    @State private var renderedInviteImage: Image? = nil
    @State private var didCopyCode: Bool = false
    @State private var dragTilt: CGSize = .zero

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let room = manager.snapshot.circle
        let code = room?.inviteCode ?? "CIRCLE"
        let name = room?.name ?? "Circle"
        let count = manager.snapshot.members.count
        let maxCap = room?.maxMembers ?? CircleConfig.maxCircleMembers
        let shareMsg = FaithCircleWalletInviteCardView.whatsAppInviteMessage(circleName: name, code: code, lang: lang)

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    FaithCircleWalletInviteCardView(
                        circleName: name,
                        inviteCode: code,
                        memberCount: count,
                        maxMembers: maxCap,
                        tokens: t,
                        isDark: isDarkResolved,
                        lang: lang,
                        copiedBadgeActive: didCopyCode,
                        onTapCode: {
                            copyInviteMessage(shareMsg)
                        }
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(dragTilt == .zero ? 0.0 : (isDarkResolved ? 0.09 : 0.22)),
                                        .clear
                                    ],
                                    startPoint: UnitPoint(
                                        x: min(1, max(0, 0.5 - dragTilt.width / 180.0)),
                                        y: min(1, max(0, 0.5 - dragTilt.height / 180.0))
                                    ),
                                    endPoint: .bottomTrailing
                                )
                            )
                            .allowsHitTesting(false)
                    }
                    .rotation3DEffect(
                        .degrees(Double(-dragTilt.height / 16.0)),
                        axis: (x: 1, y: 0, z: 0),
                        perspective: 0.55
                    )
                    .rotation3DEffect(
                        .degrees(Double(dragTilt.width / 16.0)),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.55
                    )
                    .gesture(
                        DragGesture(minimumDistance: 4)
                            .onChanged { val in
                                withAnimation(.interactiveSpring(response: 0.22, dampingFraction: 0.78)) {
                                    dragTilt = CGSize(
                                        width: max(-140, min(140, val.translation.width)),
                                        height: max(-140, min(140, val.translation.height))
                                    )
                                }
                            }
                            .onEnded { _ in
                                QuranHaptics.light()
                                withAnimation(.interpolatingSpring(mass: 0.45, stiffness: 260, damping: 16)) {
                                    dragTilt = .zero
                                }
                            }
                    )
                    .padding(.top, 10)

                    VStack(spacing: 10) {
                        if let renderedInviteImage {
                            ShareLink(
                                item: renderedInviteImage,
                                subject: Text(name),
                                message: Text(shareMsg),
                                preview: SharePreview("\(name) · #IMN-\(code)", image: renderedInviteImage)
                            ) {
                                sharePrimaryCapsule(tokens: t, lang: lang)
                            }
                            .buttonStyle(QuranLiquidButtonStyle())
                        } else {
                            ShareLink(item: shareMsg) {
                                sharePrimaryCapsule(tokens: t, lang: lang)
                            }
                            .buttonStyle(QuranLiquidButtonStyle())
                        }

                        Button {
                            copyInviteMessage(shareMsg)
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: didCopyCode ? "checkmark" : "doc.on.doc")
                                    .font(.system(size: 13, weight: .semibold))
                                Text(
                                    didCopyCode
                                        ? L.m(lang, en: "Copied #IMN-\(code)", id: "Tersalin #IMN-\(code)", nl: "Gekopieerd", fr: "Copié", de: "Kopiert", zh: "已复制", ja: "コピー済")
                                        : L.m(lang, en: "Copy Invite Message", id: "Salin Pesan Undangan", nl: "Kopieer bericht", fr: "Copier le message", de: "Nachricht kopieren", zh: "复制邀请文案", ja: "招待文をコピー")
                                )
                                .font(.system(size: 13.5, weight: .medium))
                            }
                            .foregroundStyle(didCopyCode ? t.accent : t.primaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .quranEditorialSurface(cornerRadius: 22)
                        }
                        .buttonStyle(QuranLiquidButtonStyle())
                    }
                    .frame(maxWidth: 304)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 18)
                .quranSmartBottomClearance(hasNavbar: false)
                .quranAdaptiveCanvasColumn()
            }
            .ignoresSafeArea(edges: .bottom)
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            FaithCircleSubpageHeader(
                title: L.m(lang, en: "Invite", id: "Undang", nl: "Uitnodigen", fr: "Inviter", de: "Einladen", zh: "邀请", ja: "招待"),
                tokens: t,
                lang: lang,
                onBack: { dismiss() }
            )
        }
        .ignoresSafeArea(edges: .bottom)
        .task(id: code) {
            renderWalletPassImage(name: name, code: code, count: count, maxCap: maxCap, tokens: t, lang: lang)
        }
    }

    private func copyInviteMessage(_ msg: String) {
        UIPasteboard.general.string = msg
        QuranHaptics.success()
        withAnimation(.interpolatingSpring(mass: 0.45, stiffness: 320, damping: 16)) {
            didCopyCode = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                didCopyCode = false
            }
        }
    }

    private func sharePrimaryCapsule(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 14, weight: .semibold))
            Text(
                L.m(
                    lang,
                    en: "Share Invite",
                    id: "Bagikan Undangan",
                    nl: "Deel uitnodiging",
                    fr: "Partager l’invitation",
                    de: "Einladung teilen",
                    zh: "分享邀请卡",
                    ja: "招待を共有"
                )
            )
            .font(.system(size: 14.5, weight: .semibold))
        }
        .foregroundStyle(t.primaryButtonLabel)
        .frame(maxWidth: .infinity)
        .frame(height: 46)
        .background(t.accent, in: Capsule(style: .continuous))
    }

    @MainActor
    private func renderWalletPassImage(name: String, code: String, count: Int, maxCap: Int, tokens t: QuranThemeTokens, lang: AppLanguage) {
        let card = FaithCircleWalletInviteCardView(
            circleName: name,
            inviteCode: code,
            memberCount: count,
            maxMembers: maxCap,
            tokens: t,
            isDark: isDarkResolved,
            lang: lang
        )
        .padding(16)
        .background(t.canvas)

        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        if let uiImg = renderer.uiImage {
            self.renderedInviteImage = Image(uiImage: uiImg)
        }
    }
}

// MARK: - 3. Tactile Six-Box Code Input + Minimalist QR Scanner Drawer

struct FaithCircleSixBoxCodeInput: View {
    @Binding var code: String
    let tokens: QuranThemeTokens
    @FocusState private var isFocused: Bool

    var body: some View {
        let chars = Array(code.uppercased().prefix(6))

        ZStack {
            TextField("", text: Binding(
                get: { code },
                set: { raw in
                    let filtered = raw.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
                    let next: String
                    if filtered.hasPrefix("IMN") && filtered.count > 6 {
                        next = String(filtered.dropFirst(3).prefix(6))
                    } else {
                        next = String(filtered.prefix(6))
                    }
                    if next != code {
                        QuranHaptics.selection()
                        withAnimation(.interpolatingSpring(mass: 0.36, stiffness: 380, damping: 16)) {
                            code = next
                        }
                    }
                }
            ))
            .keyboardType(.asciiCapable)
            .textInputAutocapitalization(.characters)
            .autocorrectionDisabled()
            .focused($isFocused)
            .opacity(0.015)
            .frame(height: 48)

            HStack(spacing: 8) {
                ForEach(0..<6, id: \.self) { idx in
                    let charStr = idx < chars.count ? String(chars[idx]) : ""
                    let isCursor = isFocused && (idx == min(5, chars.count))
                    Text(charStr)
                        .font(.system(size: 18, weight: .semibold, design: .monospaced))
                        .foregroundStyle(tokens.primaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(tokens.insetSurface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(
                                    isCursor ? tokens.accent : (!charStr.isEmpty ? tokens.accent.opacity(0.38) : tokens.hairline),
                                    lineWidth: isCursor ? 1.4 : 0.8
                                )
                        )
                        .scaleEffect(!charStr.isEmpty ? 1.0 : 0.96)
                        .animation(.interpolatingSpring(mass: 0.38, stiffness: 360, damping: 16), value: charStr)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                QuranHaptics.light()
                isFocused = true
            }
        }
    }
}

struct FaithCircleQRScannerDrawer: View {
    let lang: AppLanguage
    let tokens: QuranThemeTokens
    let onDetectedCode: (String) -> Void
    @Environment(\.quranDismiss) private var dismiss
    @State private var cameraDenied: Bool = false

    var body: some View {
        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: L.m(lang, en: "Scan QR", id: "Pindai QR", nl: "Scan QR", fr: "Scanner le QR", de: "QR scannen", zh: "扫码加入", ja: "QRスキャン"),
                onClose: { dismiss() }
            ) {
                EmptyView()
            }
        } content: {
            VStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.black)

                    if cameraDenied {
                        VStack(spacing: 8) {
                            Image(systemName: "qrcode.viewfinder")
                                .font(.system(size: 30, weight: .regular))
                                .foregroundStyle(.white.opacity(0.7))
                            Text(
                                L.m(
                                    lang,
                                    en: "Camera unavailable. Paste the invite message instead.",
                                    id: "Kamera tidak tersedia. Tempel pesan undangan sebagai gantinya.",
                                    nl: "Camera niet beschikbaar. Plak het bericht.",
                                    fr: "Caméra indisponible. Collez le message.",
                                    de: "Kamera nicht verfügbar. Nachricht einfügen.",
                                    zh: "相机不可用，请直接粘贴邀请口令。",
                                    ja: "カメラを利用できません。招待文を貼り付けてください。"
                                )
                            )
                            .font(.system(size: 12.5))
                            .foregroundStyle(.white.opacity(0.82))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 22)
                        }
                    } else {
                        FaithCircleAVQRScannerRepresentable(
                            onCodeFound: { raw in
                                if let extracted = CircleConfig.extractInviteCode(from: raw) {
                                    QuranHaptics.success()
                                    onDetectedCode(extracted)
                                    dismiss()
                                }
                            },
                            onUnavailable: {
                                cameraDenied = true
                            }
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.75), lineWidth: 1.5)
                            .frame(width: 170, height: 170)
                    }
                }
                .frame(height: 260)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 12)
        }
    }
}

private struct FaithCircleAVQRScannerRepresentable: UIViewControllerRepresentable {
    let onCodeFound: (String) -> Void
    let onUnavailable: () -> Void

    func makeUIViewController(context: Context) -> ScannerVC {
        let vc = ScannerVC()
        vc.onCodeFound = onCodeFound
        vc.onUnavailable = onUnavailable
        return vc
    }

    func updateUIViewController(_ uiViewController: ScannerVC, context: Context) {}

    final class ScannerVC: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
        var onCodeFound: ((String) -> Void)?
        var onUnavailable: (() -> Void)?
        private let session = AVCaptureSession()
        private var previewLayer: AVCaptureVideoPreviewLayer?
        private var didEmit = false

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .black
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized:
                configureSession()
            case .notDetermined:
                AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                    DispatchQueue.main.async {
                        if granted { self?.configureSession() } else { self?.onUnavailable?() }
                    }
                }
            default:
                onUnavailable?()
            }
        }

        private func configureSession() {
            guard let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) else {
                onUnavailable?()
                return
            }
            session.addInput(input)
            let output = AVCaptureMetadataOutput()
            guard session.canAddOutput(output) else {
                onUnavailable?()
                return
            }
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: .main)
            if output.availableMetadataObjectTypes.contains(.qr) {
                output.metadataObjectTypes = [.qr]
            }

            let layer = AVCaptureVideoPreviewLayer(session: session)
            layer.videoGravity = .resizeAspectFill
            layer.frame = view.bounds
            view.layer.addSublayer(layer)
            self.previewLayer = layer

            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.session.startRunning()
            }
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            previewLayer?.frame = view.bounds
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            if session.isRunning {
                DispatchQueue.global(qos: .utility).async { [session] in
                    session.stopRunning()
                }
            }
        }

        func metadataOutput(
            _ output: AVCaptureMetadataOutput,
            didOutput metadataObjects: [AVMetadataObject],
            from connection: AVCaptureConnection
        ) {
            guard !didEmit,
                  let obj = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
                  let str = obj.stringValue else { return }
            if CircleConfig.extractInviteCode(from: str) != nil {
                didEmit = true
                onCodeFound?(str)
            }
        }
    }
}

// MARK: - 4. Interactive Orbital Onboarding View (Playful Responsive Orbit Emblem + Clean Setup)

struct FaithCircleOnboardingCardView: View {
    @ObservedObject var manager: FaithCircleManager
    let defaultDisplayName: String
    let tokens: QuranThemeTokens
    let lang: AppLanguage

    private enum Mode: String, CaseIterable, Identifiable {
        case create
        case join
        var id: String { rawValue }
    }

    @Namespace private var modeSegmentNS
    @Namespace private var chipMorphNS
    @State private var mode: Mode = .create
    @State private var displayName: String = ""
    @State private var circleName: String = ""
    @State private var inviteCode: String = ""
    @State private var showQRScanner: Bool = false
    @State private var pasteFeedback: String? = nil
    @State private var emblemAngle: Double = 0
    @State private var emblemPulse: CGFloat = 1.0

    private var nameSuggestions: [String] {
        [
            L.m(lang, en: "Personal", id: "Personal", nl: "Persoonlijk", fr: "Personnel", de: "Persönlich", zh: "个人", ja: "パーソナル"),
            L.m(lang, en: "Family", id: "Family", nl: "Familie", fr: "Famille", de: "Familie", zh: "家人", ja: "家族"),
            L.m(lang, en: "Close Friends", id: "Friends", nl: "Vrienden", fr: "Proches", de: "Freunde", zh: "挚友", ja: "親友")
        ]
    }

    var body: some View {
        VStack(spacing: 18) {
            // Interactive Tactile Orbital Hero Emblem (Responds physically to taps, chips, and code entry!)
            ZStack {
                Circle()
                    .stroke(tokens.hairline, style: StrokeStyle(lineWidth: 1.1, dash: [3, 5]))
                    .frame(width: 112, height: 112)
                    .rotationEffect(.degrees(-emblemAngle * 0.6))

                Circle()
                    .trim(from: 0.08, to: 0.92)
                    .stroke(tokens.accent.opacity(0.45), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
                    .frame(width: 78, height: 78)
                    .rotationEffect(.degrees(emblemAngle))

                Circle()
                    .fill(tokens.accent)
                    .frame(width: 9, height: 9)
                    .offset(x: 39)
                    .rotationEffect(.degrees(emblemAngle - 16))

                Circle()
                    .fill(tokens.elevatedSurface)
                    .frame(width: 44, height: 44)
                    .overlay(
                        Circle()
                            .strokeBorder(tokens.accent, lineWidth: 2.2)
                    )
                    .overlay(
                        Text(String((circleName.isEmpty ? "C" : circleName).prefix(1)).uppercased())
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(tokens.primaryInk)
                            .contentTransition(.numericText())
                    )
            }
            .scaleEffect(emblemPulse)
            .padding(.top, 6)
            .contentShape(Circle())
            .onTapGesture {
                bounceEmblem(spinDelta: 72)
            }

            // Viscous Segmented Switcher
            HStack(spacing: 4) {
                ForEach(Mode.allCases) { item in
                    let selected = (mode == item)
                    Button {
                        QuranHaptics.selection()
                        bounceEmblem(spinDelta: item == .create ? -55 : 55)
                        withAnimation(.interpolatingSpring(mass: 0.44, stiffness: 320, damping: 18)) {
                            mode = item
                            manager.lastErrorMessage = nil
                        }
                    } label: {
                        Text(
                            item == .create
                                ? L.m(lang, en: "New Circle", id: "Buat Circle", nl: "Nieuwe Circle", fr: "Nouveau Cercle", de: "Neuer Kreis", zh: "新建共修", ja: "新規サークル")
                                : L.m(lang, en: "Join Code", id: "Gabung Kode", nl: "Deelnemen", fr: "Rejoindre", de: "Beitreten", zh: "输入口令", ja: "コード参加")
                        )
                        .font(.system(size: 13, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? tokens.primaryInk : tokens.secondaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 35)
                        .background {
                            if selected {
                                Capsule(style: .continuous)
                                    .fill(tokens.elevatedSurface)
                                    .matchedGeometryEffect(id: "faithCircleSetupModePill", in: modeSegmentNS)
                            }
                        }
                        .contentShape(Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3.5)
            .background(tokens.insetSurface, in: Capsule(style: .continuous))

            if mode == .create {
                createSection
                    .transition(AnyTransition(.blurReplace).combined(with: .scale(scale: 0.98)))
            } else {
                joinSection
                    .transition(AnyTransition(.blurReplace).combined(with: .scale(scale: 0.98)))
            }

            if let err = manager.lastErrorMessage {
                Text(err)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(Color.red.opacity(0.88))
                    .multilineTextAlignment(.center)
            }
        }
        .padding(18)
        .quranEditorialSurface(cornerRadius: 24)
        .onAppear {
            if displayName.isEmpty {
                displayName = defaultDisplayName.isEmpty ? manager.snapshot.profile.displayName : defaultDisplayName
            }
            if circleName.isEmpty {
                circleName = nameSuggestions.first ?? "Personal"
            }
            if let pending = manager.pendingJoinInviteCode {
                inviteCode = pending
                mode = .join
            }
        }
        .onChange(of: inviteCode) { _, _ in
            bounceEmblem(spinDelta: 30, subtle: true)
        }
        .quranDrawer(isPresented: $showQRScanner) {
            FaithCircleQRScannerDrawer(lang: lang, tokens: tokens) { scanned in
                inviteCode = scanned
            }
        }
    }

    private func bounceEmblem(spinDelta: Double, subtle: Bool = false) {
        if !subtle { QuranHaptics.light() }
        withAnimation(.interpolatingSpring(mass: 0.36, stiffness: 360, damping: 14)) {
            emblemAngle += spinDelta
            emblemPulse = subtle ? 1.04 : 1.08
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            withAnimation(.interpolatingSpring(mass: 0.42, stiffness: 280, damping: 16)) {
                emblemPulse = 1.0
            }
        }
    }

    private var createSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 6) {
                ForEach(nameSuggestions, id: \.self) { suggestion in
                    let active = (circleName == suggestion)
                    Button {
                        QuranHaptics.selection()
                        bounceEmblem(spinDelta: 42, subtle: true)
                        withAnimation(.interpolatingSpring(mass: 0.42, stiffness: 330, damping: 17)) {
                            circleName = suggestion
                        }
                    } label: {
                        Text(suggestion)
                            .font(.system(size: 12, weight: active ? .semibold : .regular))
                            .foregroundStyle(active ? tokens.accent : tokens.secondaryInk)
                            .padding(.horizontal, 12)
                            .frame(height: 29)
                            .background {
                                if active {
                                    Capsule(style: .continuous)
                                        .fill(tokens.accent.opacity(0.13))
                                        .matchedGeometryEffect(id: "setupNameChipActive", in: chipMorphNS)
                                } else {
                                    Capsule(style: .continuous)
                                        .fill(tokens.insetSurface)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Text("Circle")
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundStyle(tokens.secondaryInk)
                        .frame(width: 62, alignment: .leading)

                    TextField(
                        L.m(lang, en: "Circle name", id: "Nama Circle", nl: "Naam", fr: "Nom du cercle", de: "Kreisname", zh: "名称", ja: "サークル名"),
                        text: $circleName
                    )
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(tokens.primaryInk)
                }
                .padding(.horizontal, 13)
                .frame(height: 44)

                Divider().overlay(tokens.hairline).padding(.leading, 13)

                HStack(spacing: 10) {
                    Text(L.m(lang, en: "You", id: "Kamu", nl: "Jij", fr: "Vous", de: "Du", zh: "称呼", ja: "名前"))
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundStyle(tokens.secondaryInk)
                        .frame(width: 62, alignment: .leading)

                    TextField("Sahabat", text: $displayName)
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(tokens.primaryInk)
                }
                .padding(.horizontal, 13)
                .frame(height: 44)
            }
            .background(tokens.insetSurface.opacity(0.65), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(tokens.hairline, lineWidth: 0.75)
            )

            Button {
                QuranHaptics.selection()
                Task {
                    let ok = await manager.createCircle(
                        name: circleName,
                        displayName: resolvedName
                    )
                    if ok { QuranHaptics.success() }
                }
            } label: {
                HStack(spacing: 8) {
                    if manager.isSyncing {
                        ProgressView().tint(tokens.primaryButtonLabel)
                    }
                    Text(L.m(lang, en: "Create Circle", id: "Buat Circle", nl: "Start Circle", fr: "Créer le Cercle", de: "Kreis starten", zh: "创建共修", ja: "サークルを作成"))
                        .font(.system(size: 14.5, weight: .semibold))
                }
                .foregroundStyle(tokens.primaryButtonLabel)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    circleName.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
                        ? tokens.accent
                        : tokens.accent.opacity(0.4),
                    in: Capsule(style: .continuous)
                )
            }
            .buttonStyle(QuranLiquidButtonStyle())
            .disabled(circleName.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 || manager.isSyncing)
        }
    }

    private var joinSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            FaithCircleSixBoxCodeInput(code: $inviteCode, tokens: tokens)

            HStack(spacing: 8) {
                Button {
                    smartPasteFromClipboard()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "doc.on.clipboard")
                            .font(.system(size: 12, weight: .medium))
                        Text(L.m(lang, en: "Paste", id: "Tempel", nl: "Plak", fr: "Coller", de: "Einfügen", zh: "粘贴", ja: "貼り付け"))
                            .font(.system(size: 12.5, weight: .medium))
                    }
                    .foregroundStyle(tokens.primaryInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(tokens.insetSurface, in: Capsule(style: .continuous))
                }
                .buttonStyle(QuranLiquidButtonStyle())

                Button {
                    QuranHaptics.selection()
                    showQRScanner = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "qrcode.viewfinder")
                            .font(.system(size: 12.5, weight: .medium))
                        Text(L.m(lang, en: "Scan QR", id: "Pindai QR", nl: "Scan QR", fr: "Scanner", de: "QR-Scan", zh: "扫码", ja: "QRスキャン"))
                            .font(.system(size: 12.5, weight: .medium))
                    }
                    .foregroundStyle(tokens.primaryInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(tokens.insetSurface, in: Capsule(style: .continuous))
                }
                .buttonStyle(QuranLiquidButtonStyle())
            }

            if let pasteFeedback {
                Text(pasteFeedback)
                    .font(.system(size: 11.5))
                    .foregroundStyle(tokens.secondaryInk)
            }

            Button {
                QuranHaptics.selection()
                Task {
                    let ok = await manager.joinCircle(
                        code: inviteCode,
                        displayName: resolvedName
                    )
                    if ok { QuranHaptics.success() }
                }
            } label: {
                HStack(spacing: 8) {
                    if manager.isSyncing {
                        ProgressView().tint(tokens.primaryButtonLabel)
                    }
                    Text(L.m(lang, en: "Join Circle", id: "Masuk Circle", nl: "Neem deel", fr: "Rejoindre", de: "Beitreten", zh: "加入共修", ja: "参加する"))
                        .font(.system(size: 14.5, weight: .semibold))
                }
                .foregroundStyle(tokens.primaryButtonLabel)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    inviteCode.count == 6 ? tokens.accent : tokens.accent.opacity(0.4),
                    in: Capsule(style: .continuous)
                )
            }
            .buttonStyle(QuranLiquidButtonStyle())
            .disabled(inviteCode.count < 6 || manager.isSyncing)
        }
    }

    private var resolvedName: String {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Sahabat" : trimmed
    }

    private func smartPasteFromClipboard() {
        guard let raw = UIPasteboard.general.string, !raw.isEmpty else {
            pasteFeedback = L.m(lang, en: "Clipboard is empty.", id: "Papan klip kosong.", nl: "Klembord is leeg.", fr: "Presse-papiers vide.", de: "Zwischenablage leer.", zh: "剪贴板为空。", ja: "クリップボードが空です。")
            return
        }
        if let extracted = CircleConfig.extractInviteCode(from: raw) {
            QuranHaptics.success()
            withAnimation(.interpolatingSpring(mass: 0.4, stiffness: 350, damping: 16)) {
                inviteCode = extracted
                pasteFeedback = "#IMN-\(extracted)"
            }
        } else {
            QuranHaptics.light()
            pasteFeedback = L.m(lang, en: "No 6-character code found.", id: "Kode 6 karakter tidak ditemukan.", nl: "Geen code gevonden.", fr: "Aucun code trouvé.", de: "Kein Code gefunden.", zh: "未找到6位口令。", ja: "コードが見つかりません。")
        }
    }
}

// MARK: - 5. Clean Circle & Privacy Settings Subpage

struct FaithCirclePrivacyPageView: View {
    @ObservedObject var manager: FaithCircleManager
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var nameDraft: String = ""
    @State private var showLeaveConfirmation: Bool = false

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let room = manager.snapshot.circle

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            Text(L.m(lang, en: "Name", id: "Nama", nl: "Naam", fr: "Prénom", de: "Name", zh: "称呼", ja: "名前"))
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(t.primaryInk)

                            Spacer(minLength: 10)

                            TextField("Sahabat", text: $nameDraft)
                                .font(.system(size: 14.5, weight: .regular))
                                .foregroundStyle(t.secondaryInk)
                                .multilineTextAlignment(.trailing)
                                .submitLabel(.done)
                                .onSubmit { saveDisplayName() }

                            if nameDraft.trimmingCharacters(in: .whitespacesAndNewlines) != manager.snapshot.profile.displayName {
                                Button {
                                    saveDisplayName()
                                    QuranHaptics.success()
                                } label: {
                                    Text(L.m(lang, en: "Save", id: "Simpan", nl: "Opslaan", fr: "OK", de: "Speichern", zh: "保存", ja: "保存"))
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(t.accent)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 15)
                        .frame(height: 48)
                    }
                    .quranEditorialSurface(cornerRadius: 20)

                    VStack(alignment: .leading, spacing: 8) {
                        VStack(spacing: 0) {
                            privacyToggleRow(
                                icon: "sun.max",
                                title: L.m(lang, en: "Daily Prayers", id: "Sholat 5 Waktu", nl: "Gebeden", fr: "Prières", de: "Gebete", zh: "每日五番礼拜", ja: "毎日の礼拝"),
                                isOn: $manager.privacySettings.includeObligatoryPrayers,
                                isPresenceRow: false,
                                tokens: t
                            )
                            rowDivider(tokens: t)
                            privacyToggleRow(
                                icon: "book",
                                title: L.m(lang, en: "Daily Reading Goal", id: "Target Tilawah", nl: "Leesdoel", fr: "Objectif lecture", de: "Leseziel", zh: "每日诵读目标", ja: "読書目標"),
                                isOn: $manager.privacySettings.includeDailyQuran,
                                isPresenceRow: false,
                                tokens: t
                            )
                            rowDivider(tokens: t)
                            privacyToggleRow(
                                icon: "sparkles",
                                title: L.m(lang, en: "Adhkar", id: "Dzikir", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "早晚赞念", ja: "ズィクル"),
                                isOn: $manager.privacySettings.includeAdhkar,
                                isPresenceRow: false,
                                tokens: t
                            )
                            rowDivider(tokens: t)
                            privacyToggleRow(
                                icon: "moon",
                                title: L.m(lang, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食"),
                                isOn: $manager.privacySettings.includeSunnahFasting,
                                isPresenceRow: false,
                                tokens: t
                            )
                            rowDivider(tokens: t)
                            privacyToggleRow(
                                icon: "circle.dotted",
                                title: L.m(lang, en: "Reading Now Indicator", id: "Status Sedang Mengaji", nl: "Live leesstatus", fr: "Statut de lecture", de: "Live-Lesestatus", zh: "正在诵读状态", ja: "読書中ステータス"),
                                isOn: $manager.privacySettings.shareLiveMushafPresence,
                                isPresenceRow: true,
                                tokens: t
                            )
                        }
                        .quranEditorialSurface(cornerRadius: 20)

                        Text(
                            L.m(
                                lang,
                                en: "Only a single combined percentage is shared. Individual logs and disabled items remain private on this iPhone.",
                                id: "Hanya persentase gabungan yang dibagikan. Rincian ibadah dan kategori yang dimatikan tetap privat di iPhone ini.",
                                nl: "Alleen een gecombineerd percentage wordt gedeeld.",
                                fr: "Seul un pourcentage global est partagé.",
                                de: "Nur ein kombinierter Prozentsatz wird geteilt.",
                                zh: "仅同步综合完成百分比，具体记录完全保留在本地。",
                                ja: "合計達成率のみが共有され、詳細は端末内に保持されます。"
                            )
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.horizontal, 4)
                    }

                    if let room, room.isAdmin {
                        VStack(spacing: 0) {
                            Toggle(isOn: Binding(
                                get: { room.isLocked },
                                set: { next in
                                    QuranHaptics.selection()
                                    Task { await manager.toggleCircleLock(next) }
                                }
                            )) {
                                HStack(spacing: 12) {
                                    rowIconBadge(systemName: room.isLocked ? "lock" : "lock.open", tokens: t)
                                    Text(L.m(lang, en: "Lock New Joins", id: "Kunci Anggota Baru", nl: "Vergrendel", fr: "Verrouiller", de: "Sperren", zh: "暂停新成员加入", ja: "新規参加をロック"))
                                        .font(.system(size: 14.5, weight: .medium))
                                        .foregroundStyle(t.primaryInk)
                                }
                            }
                            .tint(t.accent)
                            .padding(.horizontal, 15)
                            .frame(height: 50)

                            rowDivider(tokens: t)

                            Button {
                                QuranHaptics.selection()
                                Task {
                                    await manager.regenerateInviteCode()
                                    QuranHaptics.success()
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    rowIconBadge(systemName: "arrow.triangle.2.circlepath", tokens: t)
                                    Text(L.m(lang, en: "New Invite Code", id: "Acak Ulang Kode", nl: "Nieuwe code", fr: "Nouveau code", de: "Neuer Code", zh: "重置邀请码", ja: "コードを再発行"))
                                        .font(.system(size: 14.5, weight: .medium))
                                        .foregroundStyle(t.primaryInk)
                                    Spacer()
                                    Text("#IMN-\(room.inviteCode)")
                                        .font(.system(size: 12.5, weight: .regular, design: .monospaced))
                                        .foregroundStyle(t.secondaryInk)
                                        .contentTransition(.numericText())
                                }
                                .padding(.horizontal, 15)
                                .frame(height: 50)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .quranEditorialSurface(cornerRadius: 20)
                    }

                    if room != nil {
                        Button(role: .destructive) {
                            QuranHaptics.light()
                            showLeaveConfirmation = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .font(.system(size: 13.5, weight: .semibold))
                                Text(L.m(lang, en: "Leave Circle", id: "Keluar dari Circle", nl: "Verlaat Circle", fr: "Quitter le Cercle", de: "Kreis verlassen", zh: "退出共修圈", ja: "サークルを退出"))
                                    .font(.system(size: 14.5, weight: .semibold))
                            }
                            .foregroundStyle(Color.red)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .quranEditorialSurface(cornerRadius: 20)
                        }
                        .buttonStyle(QuranLiquidButtonStyle())
                    }
                }
                .padding(.horizontal, 18)
                .quranSmartBottomClearance(hasNavbar: false)
                .quranAdaptiveCanvasColumn()
            }
            .scrollDismissesKeyboard(.interactively)
            .ignoresSafeArea(edges: .bottom)
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            FaithCircleSubpageHeader(
                title: L.m(lang, en: "Circle & Privacy", id: "Circle & Privasi", nl: "Circle & Privacy", fr: "Confidentialité", de: "Kreis & Datenschutz", zh: "共修与隐私", ja: "設定とプライバシー"),
                tokens: t,
                lang: lang,
                onBack: {
                    saveDisplayName()
                    dismiss()
                }
            )
        }
        .ignoresSafeArea(edges: .bottom)
        .confirmationDialog(
            L.m(lang, en: "Leave this Circle?", id: "Keluar dari Circle ini?", nl: "Circle verlaten?", fr: "Quitter ce Cercle ?", de: "Kreis verlassen?", zh: "确认退出当前共修圈？", ja: "このサークルを退出しますか？"),
            isPresented: $showLeaveConfirmation,
            titleVisibility: .visible
        ) {
            Button(L.m(lang, en: "Leave Circle", id: "Keluar dari Circle", nl: "Verlaat", fr: "Quitter", de: "Verlassen", zh: "退出", ja: "退出"), role: .destructive) {
                Task {
                    await manager.leaveCircle()
                    QuranHaptics.success()
                    dismiss()
                }
            }
            Button(L.m(lang, en: "Cancel", id: "Batal", nl: "Annuleer", fr: "Annuler", de: "Abbrechen", zh: "取消", ja: "キャンセル"), role: .cancel) {}
        }
        .onAppear {
            nameDraft = manager.snapshot.profile.displayName
        }
    }

    private func saveDisplayName() {
        let trimmed = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != manager.snapshot.profile.displayName else { return }
        Task { await manager.updateDisplayName(trimmed) }
    }

    private func rowDivider(tokens t: QuranThemeTokens) -> some View {
        Divider()
            .overlay(t.hairline)
            .padding(.leading, 59)
    }

    private func rowIconBadge(systemName: String, tokens t: QuranThemeTokens) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(t.primaryInk.opacity(0.85))
            .frame(width: 32, height: 32)
            .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(t.hairline, lineWidth: 0.75)
            )
    }

    private func privacyToggleRow(
        icon: String,
        title: String,
        isOn: Binding<Bool>,
        isPresenceRow: Bool,
        tokens t: QuranThemeTokens
    ) -> some View {
        Toggle(isOn: Binding(
            get: { isOn.wrappedValue },
            set: { next in
                if !next && !isPresenceRow && manager.privacySettings.enabledCategoriesCount <= 1 {
                    QuranHaptics.light()
                    return
                }
                QuranHaptics.selection()
                isOn.wrappedValue = next
            }
        )) {
            HStack(spacing: 12) {
                rowIconBadge(systemName: icon, tokens: t)
                Text(title)
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(t.primaryInk)
            }
        }
        .tint(t.accent)
        .padding(.horizontal, 15)
        .frame(height: 50)
    }
}
