import SwiftUI
import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins
import AVFoundation

// MARK: - 0. Editorial Color-Block Subpage Top Bar (Exact Reference Circular Back Button + Pill Header)

struct FaithCircleEditorialSubpageBar<Trailing: View>: View {
    let title: String
    let isDark: Bool
    let lang: AppLanguage
    let onBack: () -> Void
    @ViewBuilder var trailing: () -> Trailing

    init(
        title: String,
        isDark: Bool,
        lang: AppLanguage,
        onBack: @escaping () -> Void,
        @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }
    ) {
        self.title = title
        self.isDark = isDark
        self.lang = lang
        self.onBack = onBack
        self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: 10) {
            Button {
                QuranHaptics.light()
                onBack()
            } label: {
                ZStack {
                    Circle()
                        .fill(CirclePalette.mintSoft)
                        .frame(width: 42, height: 42)
                    Image(systemName: "arrowtriangle.left.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(CirclePalette.inkBlack)
                }
            }
            .buttonStyle(CircleBouncyButtonStyle())
            .accessibilityLabel(L.m(lang, en: "Back", id: "Kembali", nl: "Terug", fr: "Retour", de: "Zurück", zh: "返回", ja: "戻る"))

            Text(title)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(CirclePalette.inkBlack)
                .padding(.horizontal, 16)
                .frame(height: 42)
                .background(CirclePalette.warmSand, in: Capsule(style: .continuous))

            Spacer(minLength: 8)

            trailing()
        }
        .quranSubpageFloatingHeaderAnchor()
        .quranAdaptiveCanvasColumn()
        .zIndex(20)
    }
}

// MARK: - 1. Native CoreImage Crisp Vector-Sharp QR Code Generator (`inkBlack` on `creamCanvas`)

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
        colorFilter.color0 = CIColor(red: 23.0 / 255.0, green: 23.0 / 255.0, blue: 23.0 / 255.0, alpha: 1.0)
        colorFilter.color1 = CIColor(red: 250.0 / 255.0, green: 247.0 / 255.0, blue: 232.0 / 255.0, alpha: 1.0)

        guard let colored = colorFilter.outputImage,
              let cgImg = ciContext.createCGImage(colored, from: colored.extent) else {
            return nil
        }
        return UIImage(cgImage: cgImg)
    }
}

// MARK: - 2. Editorial Color-Block QR Invite Poster Pass (Zero Shadows, Notched Geometry + Tilted Sticker)

struct FaithCircleWalletInviteCardView: View {
    let circleName: String
    let inviteCode: String
    let memberCount: Int
    let maxMembers: Int
    let lang: AppLanguage
    var copiedBadgeActive: Bool = false
    var onTapCode: (() -> Void)? = nil

    private var deepLinkString: String {
        CircleConfig.joinDeepLinkURL(for: inviteCode).absoluteString
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Botanical DeepTeal Block with Tilted Sticker
            ZStack(alignment: .topLeading) {
                CircleOrganicTealBackdrop()

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        CircleTiltedStickerTag(
                            text: L.m(lang, en: "#CirclePass", id: "#KartuCircle", nl: "#CirclePass", fr: "#CarteCercle", de: "#CirclePass", zh: "#共修邀请卡", ja: "#サークルパス"),
                            fill: CirclePalette.mustardGold,
                            textColor: CirclePalette.inkBlack,
                            angle: -5
                        )

                        Spacer()

                        Text("\(memberCount)/\(maxMembers)")
                            .font(.system(size: 12.5, weight: .heavy, design: .rounded).monospacedDigit())
                            .foregroundStyle(CirclePalette.inkBlack)
                            .padding(.horizontal, 11)
                            .frame(height: 28)
                            .background(CirclePalette.creamCanvas, in: Capsule(style: .continuous))
                    }

                    Text(circleName)
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .tracking(-0.5)
                        .foregroundStyle(CirclePalette.creamCanvas)
                        .lineLimit(1)
                }
                .padding(.horizontal, 22)
                .padding(.top, 22)
                .padding(.bottom, 26)
            }
            .frame(height: 118)

            // Bottom Notched Cream QR Poster Body
            ZStack(alignment: .top) {
                CircleTopNotchedRoundedShape(cornerRadius: 28, notchWidth: 44, notchDepth: 10)
                    .fill(CirclePalette.creamCanvas)

                Capsule(style: .continuous)
                    .fill(CirclePalette.coralRose)
                    .frame(width: 14, height: 4.5)
                    .offset(y: 2)

                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(CirclePalette.warmSand)

                        if let qrUI = FaithCircleQRGenerator.makeQRImage(for: deepLinkString, dimension: 540) {
                            Image(uiImage: qrUI)
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .padding(14)
                        }
                    }
                    .frame(width: 184, height: 184)

                    Button {
                        onTapCode?()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: copiedBadgeActive ? "checkmark" : "number")
                                .font(.system(size: 11.5, weight: .black))
                            Text(
                                copiedBadgeActive
                                    ? L.m(lang, en: "Copied!", id: "Tersalin!", nl: "Gekopieerd!", fr: "Copié !", de: "Kopiert!", zh: "已复制", ja: "コピー済")
                                    : "IMN-\(inviteCode)"
                            )
                            .font(.system(size: 15.5, weight: .heavy, design: copiedBadgeActive ? .rounded : .monospaced))
                            .tracking(copiedBadgeActive ? 0 : 1.0)
                        }
                        .foregroundStyle(copiedBadgeActive ? CirclePalette.inkBlack : CirclePalette.creamCanvas)
                        .padding(.horizontal, 18)
                        .frame(height: 38)
                        .background(
                            copiedBadgeActive ? CirclePalette.mustardGold : CirclePalette.inkBlack,
                            in: Capsule(style: .continuous)
                        )
                    }
                    .buttonStyle(CircleBouncyButtonStyle())
                    .disabled(onTapCode == nil)
                }
                .padding(.top, 22)
                .padding(.bottom, 22)
                .padding(.horizontal, 20)
            }
            .offset(y: -12)
            .padding(.bottom, -12)
        }
        .frame(width: 308)
        .background(CirclePalette.deepTeal)
        .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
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
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    @State private var renderedInviteImage: Image? = nil
    @State private var didCopyCode: Bool = false
    @State private var dragTilt: CGSize = .zero

    private var isDarkResolved: Bool {
        switch appearance {
        case .light: return false
        case .dark: return true
        case .system: return systemScheme == .dark
        }
    }

    var body: some View {
        let lang = store.language
        let room = manager.snapshot.circle
        let code = room?.inviteCode ?? "CIRCLE"
        let name = room?.name ?? "Circle"
        let count = manager.snapshot.members.count
        let maxCap = room?.maxMembers ?? CircleConfig.maxCircleMembers
        let shareMsg = FaithCircleWalletInviteCardView.whatsAppInviteMessage(circleName: name, code: code, lang: lang)
        let isDark = isDarkResolved

        ZStack(alignment: .top) {
            CirclePalette.pageCanvas(isDark: isDark)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    FaithCircleWalletInviteCardView(
                        circleName: name,
                        inviteCode: code,
                        memberCount: count,
                        maxMembers: maxCap,
                        lang: lang,
                        copiedBadgeActive: didCopyCode,
                        onTapCode: {
                            copyInviteMessage(shareMsg)
                        }
                    )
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
                                withAnimation(.interactiveSpring(response: 0.25, dampingFraction: 0.75)) {
                                    dragTilt = CGSize(
                                        width: max(-130, min(130, val.translation.width)),
                                        height: max(-130, min(130, val.translation.height))
                                    )
                                }
                            }
                            .onEnded { _ in
                                QuranHaptics.light()
                                withAnimation(CirclePalette.bouncySpring) {
                                    dragTilt = .zero
                                }
                            }
                    )
                    .padding(.top, 12)

                    VStack(spacing: 10) {
                        if let renderedInviteImage {
                            ShareLink(
                                item: renderedInviteImage,
                                subject: Text(name),
                                message: Text(shareMsg),
                                preview: SharePreview("\(name) · #IMN-\(code)", image: renderedInviteImage)
                            ) {
                                sharePrimaryCapsule(lang: lang)
                            }
                            .buttonStyle(CircleBouncyButtonStyle())
                        } else {
                            ShareLink(item: shareMsg) {
                                sharePrimaryCapsule(lang: lang)
                            }
                            .buttonStyle(CircleBouncyButtonStyle())
                        }

                        Button {
                            copyInviteMessage(shareMsg)
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: didCopyCode ? "checkmark" : "doc.on.doc")
                                    .font(.system(size: 13, weight: .bold))
                                Text(
                                    didCopyCode
                                        ? L.m(lang, en: "Copied #IMN-\(code)", id: "Tersalin #IMN-\(code)", nl: "Gekopieerd", fr: "Copié", de: "Kopiert", zh: "已复制", ja: "コピー済")
                                        : L.m(lang, en: "Copy WhatsApp Message", id: "Salin Pesan WhatsApp", nl: "Kopieer bericht", fr: "Copier le message", de: "Nachricht kopieren", zh: "复制邀请文案", ja: "招待文をコピー")
                                )
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                            }
                            .foregroundStyle(CirclePalette.inkBlack)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(
                                didCopyCode ? CirclePalette.mustardGold : CirclePalette.warmSand,
                                in: Capsule(style: .continuous)
                            )
                        }
                        .buttonStyle(CircleBouncyButtonStyle())
                    }
                    .frame(maxWidth: 308)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 18)
                .padding(.bottom, 48)
                .quranAdaptiveCanvasColumn()
            }
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            FaithCircleEditorialSubpageBar(
                title: L.m(lang, en: "Invite Friends", id: "Undang Sahabat", nl: "Uitnodigen", fr: "Inviter", de: "Einladen", zh: "邀请伙伴", ja: "仲間を招待"),
                isDark: isDark,
                lang: lang,
                onBack: { dismiss() }
            )
        }
        .task(id: code) {
            renderWalletPassImage(name: name, code: code, count: count, maxCap: maxCap, lang: lang)
        }
    }

    private func copyInviteMessage(_ msg: String) {
        UIPasteboard.general.string = msg
        QuranHaptics.success()
        withAnimation(CirclePalette.bouncySpring) {
            didCopyCode = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(CirclePalette.bouncySpring) {
                didCopyCode = false
            }
        }
    }

    private func sharePrimaryCapsule(lang: AppLanguage) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 14, weight: .bold))
            Text(
                L.m(
                    lang,
                    en: "Invite Friends",
                    id: "Bagikan Kartu QR",
                    nl: "Deel uitnodiging",
                    fr: "Partager la carte",
                    de: "Einladung teilen",
                    zh: "分享二维码邀请卡",
                    ja: "QR招待カードを共有"
                )
            )
            .font(.system(size: 15, weight: .heavy, design: .rounded))
        }
        .foregroundStyle(CirclePalette.creamCanvas)
        .frame(maxWidth: .infinity)
        .frame(height: 48)
        .background(CirclePalette.coralRose, in: Capsule(style: .continuous))
    }

    @MainActor
    private func renderWalletPassImage(name: String, code: String, count: Int, maxCap: Int, lang: AppLanguage) {
        let card = FaithCircleWalletInviteCardView(
            circleName: name,
            inviteCode: code,
            memberCount: count,
            maxMembers: maxCap,
            lang: lang
        )
        .padding(18)
        .background(CirclePalette.creamCanvas)

        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        if let uiImg = renderer.uiImage {
            self.renderedInviteImage = Image(uiImage: uiImg)
        }
    }
}

// MARK: - 3. Tactile Color-Blocked Six-Box Code Input + Minimalist QR Scanner Drawer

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
                        withAnimation(CirclePalette.bouncySpring) {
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
            .frame(height: 50)

            HStack(spacing: 8) {
                ForEach(0..<6, id: \.self) { idx in
                    let charStr = idx < chars.count ? String(chars[idx]) : ""
                    let isCursor = isFocused && (idx == min(5, chars.count))
                    Text(charStr)
                        .font(.system(size: 19, weight: .heavy, design: .monospaced))
                        .foregroundStyle(CirclePalette.inkBlack)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(!charStr.isEmpty ? CirclePalette.mustardGold : CirclePalette.warmSand)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .strokeBorder(
                                    isCursor ? CirclePalette.coralRose : CirclePalette.inkBlack.opacity(0.10),
                                    lineWidth: isCursor ? 2.0 : 1.0
                                )
                        )
                        .scaleEffect(!charStr.isEmpty ? 1.0 : 0.96)
                        .animation(CirclePalette.bouncySpring, value: charStr)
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
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(CirclePalette.inkBlack)

                    if cameraDenied {
                        VStack(spacing: 8) {
                            Image(systemName: "qrcode.viewfinder")
                                .font(.system(size: 32, weight: .bold))
                                .foregroundStyle(CirclePalette.mustardGold)
                            Text(
                                L.m(
                                    lang,
                                    en: "Camera unavailable. Paste the WhatsApp invite message instead.",
                                    id: "Kamera tidak tersedia. Tempel pesan WhatsApp sebagai gantinya.",
                                    nl: "Camera niet beschikbaar. Plak het bericht.",
                                    fr: "Caméra indisponible. Collez le message.",
                                    de: "Kamera nicht verfügbar. Nachricht einfügen.",
                                    zh: "相机不可用，请直接粘贴邀请口令。",
                                    ja: "カメラを利用できません。招待文を貼り付けてください。"
                                )
                            )
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(CirclePalette.creamCanvas)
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
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(CirclePalette.mustardGold, lineWidth: 2.5)
                            .frame(width: 174, height: 174)
                    }
                }
                .frame(height: 264)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 14)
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

// MARK: - 4. Playful Editorial Color-Block Onboarding Card (Left Screen Coral Header + Notched Cream Body!)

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
    @State private var mode: Mode = .create
    @State private var displayName: String = ""
    @State private var circleName: String = ""
    @State private var inviteCode: String = ""
    @State private var showQRScanner: Bool = false
    @State private var pasteFeedback: String? = nil

    private var nameSuggestions: [String] {
        [
            L.m(lang, en: "Subuh Circle", id: "Circle Subuh", nl: "Fajr Circle", fr: "Cercle Fajr", de: "Fajr-Kreis", zh: "晨礼共修", ja: "ファジュル"),
            L.m(lang, en: "Family", id: "Keluarga", nl: "Familie", fr: "Famille", de: "Familie", zh: "家人", ja: "家族"),
            L.m(lang, en: "Close Friends", id: "Sahabat", nl: "Vrienden", fr: "Proches", de: "Freunde", zh: "挚友", ja: "親友")
        ]
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Playful CoralRose Hero Block (Exact Left Reference Screen Header!)
            ZStack(alignment: .topTrailing) {
                CirclePalette.coralRose
                    .overlay(
                        CircleDecorativeCornerLoop()
                            .stroke(
                                CirclePalette.creamCanvas.opacity(0.28),
                                style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
                            )
                    )

                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(
                                L.m(
                                    lang,
                                    en: "Start your Circle",
                                    id: "Mulai Circle Bersama",
                                    nl: "Start jouw Circle",
                                    fr: "Créez votre Cercle",
                                    de: "Starte deinen Kreis",
                                    zh: "开启你的私密共修圈",
                                    ja: "サークルを始めよう"
                                )
                            )
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .tracking(-0.5)
                            .foregroundStyle(CirclePalette.creamCanvas)

                            Text(
                                L.m(
                                    lang,
                                    en: "Shared Khatam, verses, Fajr & heartfelt Aamiin",
                                    id: "Patungan Khatam, ayat pilihan, Subuh & saling Aamiin",
                                    nl: "Samen Khatam, verzen, Fajr & Aamiin",
                                    fr: "Khatam partagé, versets, Fajr & Aamiin",
                                    de: "Gemeinsamer Khatam, Verse, Fajr & Aamiin",
                                    zh: "共读古兰、分享经文、晨礼打卡与阿敏互助",
                                    ja: "共同ハタム・聖句シェア・アーミーンの輪"
                                )
                            )
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(CirclePalette.creamCanvas.opacity(0.92))
                        }

                        Spacer(minLength: 8)

                        // Overlapping Dual-Circle Avatar Cluster
                        HStack(spacing: -10) {
                            ZStack {
                                Circle()
                                    .fill(CirclePalette.blushSoft)
                                    .frame(width: 38, height: 38)
                                Image(systemName: "sparkles")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(CirclePalette.inkBlack)
                            }
                            ZStack {
                                Circle()
                                    .fill(CirclePalette.mustardGold)
                                    .frame(width: 38, height: 38)
                                    .overlay(Circle().strokeBorder(CirclePalette.creamCanvas, lineWidth: 2))
                                Text(String((displayName.isEmpty ? "S" : displayName).prefix(1)).uppercased())
                                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                                    .foregroundStyle(CirclePalette.inkBlack)
                            }
                        }
                    }

                    // Tilted Editorial Sticker Row
                    HStack(spacing: 8) {
                        CircleTiltedStickerTag(
                            text: "#30Juz",
                            fill: CirclePalette.mustardGold,
                            angle: -5
                        )
                        CircleTiltedStickerTag(
                            text: "#Widget",
                            fill: CirclePalette.mintSoft,
                            angle: 4
                        )
                        CircleTiltedStickerTag(
                            text: "#NoRiya",
                            fill: CirclePalette.blushSoft,
                            angle: -3
                        )
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 22)
                .padding(.bottom, 28)
            }

            // Bottom Notched Cream Form Block (Zero Icy Blue, Zero Drop Shadows!)
            ZStack(alignment: .top) {
                CircleTopNotchedRoundedShape(cornerRadius: 34, notchWidth: 48, notchDepth: 11)
                    .fill(CirclePalette.creamCanvas)

                Capsule(style: .continuous)
                    .fill(CirclePalette.creamCanvas)
                    .frame(width: 14, height: 4.5)
                    .offset(y: -4)

                VStack(alignment: .leading, spacing: 16) {
                    // Playful 2-Pill Mode Switcher
                    HStack(spacing: 8) {
                        ForEach(Mode.allCases) { item in
                            let selected = (mode == item)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(CirclePalette.bouncySpring) {
                                    mode = item
                                    manager.lastErrorMessage = nil
                                }
                            } label: {
                                Text(
                                    item == .create
                                        ? L.m(lang, en: "New Circle", id: "Buat Circle", nl: "Nieuwe Circle", fr: "Nouveau Cercle", de: "Neuer Kreis", zh: "新建共修", ja: "新規作成")
                                        : L.m(lang, en: "Join Code", id: "Gabung Kode", nl: "Deelnemen", fr: "Rejoindre", de: "Beitreten", zh: "输入口令", ja: "コード参加")
                                )
                                .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                                .foregroundStyle(selected ? CirclePalette.creamCanvas : CirclePalette.inkBlack)
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .background {
                                    if selected {
                                        Capsule(style: .continuous)
                                            .fill(CirclePalette.inkBlack)
                                            .matchedGeometryEffect(id: "editorialSetupModePill", in: modeSegmentNS)
                                    } else {
                                        Capsule(style: .continuous)
                                            .fill(CirclePalette.warmSand)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if mode == .create {
                        createSection
                    } else {
                        joinSection
                    }

                    if let err = manager.lastErrorMessage {
                        Text(err)
                            .font(.system(size: 12.5, weight: .bold, design: .rounded))
                            .foregroundStyle(CirclePalette.coralShade)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(CirclePalette.blushSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 22)
            }
            .offset(y: -14)
            .padding(.bottom, -14)
        }
        .background(CirclePalette.coralRose)
        .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
        .onAppear {
            if displayName.isEmpty {
                displayName = defaultDisplayName.isEmpty ? manager.snapshot.profile.displayName : defaultDisplayName
            }
            if circleName.isEmpty {
                circleName = nameSuggestions.first ?? "Subuh Circle"
            }
            if let pending = manager.pendingJoinInviteCode {
                inviteCode = pending
                mode = .join
            }
        }
        .quranDrawer(isPresented: $showQRScanner) {
            FaithCircleQRScannerDrawer(lang: lang, tokens: tokens) { scanned in
                inviteCode = scanned
            }
        }
    }

    private var createSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Color-Blocked Suggestion Pills
            HStack(spacing: 8) {
                ForEach(Array(nameSuggestions.enumerated()), id: \.element) { idx, suggestion in
                    let active = (circleName == suggestion)
                    let chipColor: Color = {
                        switch idx % 3 {
                        case 0: return CirclePalette.mintSoft
                        case 1: return CirclePalette.blushSoft
                        default: return CirclePalette.mustardGold
                        }
                    }()
                    Button {
                        QuranHaptics.selection()
                        withAnimation(CirclePalette.bouncySpring) {
                            circleName = suggestion
                        }
                    } label: {
                        Text(suggestion)
                            .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                            .foregroundStyle(CirclePalette.inkBlack)
                            .padding(.horizontal, 13)
                            .frame(height: 32)
                            .background(
                                active ? chipColor : CirclePalette.warmSand,
                                in: Capsule(style: .continuous)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(active ? CirclePalette.inkBlack : Color.clear, lineWidth: 1.4)
                            )
                    }
                    .buttonStyle(CircleBouncyButtonStyle())
                }
            }

            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Text("Circle")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(CirclePalette.inkMuted)
                        .frame(width: 58, alignment: .leading)

                    TextField(
                        L.m(lang, en: "Circle name", id: "Nama Circle", nl: "Naam", fr: "Nom du cercle", de: "Kreisname", zh: "名称", ja: "サークル名"),
                        text: $circleName
                    )
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(CirclePalette.inkBlack)
                }
                .padding(.horizontal, 15)
                .frame(height: 48)
                .background(CirclePalette.warmSand, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                HStack(spacing: 10) {
                    Text(L.m(lang, en: "You", id: "Kamu", nl: "Jij", fr: "Vous", de: "Du", zh: "称呼", ja: "名前"))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(CirclePalette.inkMuted)
                        .frame(width: 58, alignment: .leading)

                    TextField("Sahabat", text: $displayName)
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(CirclePalette.inkBlack)
                }
                .padding(.horizontal, 15)
                .frame(height: 48)
                .background(CirclePalette.warmSand, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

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
                        ProgressView().tint(CirclePalette.creamCanvas)
                    }
                    Text(L.m(lang, en: "Create Circle", id: "Buat Circle Sekarang", nl: "Start Circle", fr: "Créer le Cercle", de: "Kreis starten", zh: "创建共修", ja: "サークルを作成"))
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                }
                .foregroundStyle(CirclePalette.creamCanvas)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(
                    circleName.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
                        ? CirclePalette.deepTeal
                        : CirclePalette.deepTeal.opacity(0.42),
                    in: Capsule(style: .continuous)
                )
            }
            .buttonStyle(CircleBouncyButtonStyle())
            .disabled(circleName.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 || manager.isSyncing)
        }
    }

    private var joinSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Text(L.m(lang, en: "You", id: "Kamu", nl: "Jij", fr: "Vous", de: "Du", zh: "称呼", ja: "名前"))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(CirclePalette.inkMuted)
                    .frame(width: 58, alignment: .leading)

                TextField("Sahabat", text: $displayName)
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(CirclePalette.inkBlack)
            }
            .padding(.horizontal, 15)
            .frame(height: 46)
            .background(CirclePalette.warmSand, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

            FaithCircleSixBoxCodeInput(code: $inviteCode, tokens: tokens)

            HStack(spacing: 10) {
                Button {
                    smartPasteFromClipboard()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.on.clipboard.fill")
                            .font(.system(size: 12.5, weight: .bold))
                        Text(L.m(lang, en: "Smart Paste", id: "Tempel WA", nl: "Plak", fr: "Coller", de: "Einfügen", zh: "粘贴口令", ja: "貼り付け"))
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                    }
                    .foregroundStyle(CirclePalette.inkBlack)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(CirclePalette.mintSoft, in: Capsule(style: .continuous))
                }
                .buttonStyle(CircleBouncyButtonStyle())

                Button {
                    QuranHaptics.selection()
                    showQRScanner = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "qrcode.viewfinder")
                            .font(.system(size: 13, weight: .bold))
                        Text(L.m(lang, en: "Scan QR", id: "Pindai QR", nl: "Scan QR", fr: "Scanner", de: "QR-Scan", zh: "扫码", ja: "QRスキャン"))
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                    }
                    .foregroundStyle(CirclePalette.inkBlack)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(CirclePalette.mustardGold, in: Capsule(style: .continuous))
                }
                .buttonStyle(CircleBouncyButtonStyle())
            }

            if let pasteFeedback {
                Text(pasteFeedback)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(CirclePalette.deepTeal)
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
                        ProgressView().tint(CirclePalette.creamCanvas)
                    }
                    Text(L.m(lang, en: "Join Circle", id: "Masuk Circle", nl: "Neem deel", fr: "Rejoindre", de: "Beitreten", zh: "加入共修", ja: "参加する"))
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                }
                .foregroundStyle(CirclePalette.creamCanvas)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(
                    inviteCode.count == 6 ? CirclePalette.deepTeal : CirclePalette.deepTeal.opacity(0.4),
                    in: Capsule(style: .continuous)
                )
            }
            .buttonStyle(CircleBouncyButtonStyle())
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
            withAnimation(CirclePalette.bouncySpring) {
                inviteCode = extracted
                pasteFeedback = "#IMN-\(extracted)"
            }
        } else {
            QuranHaptics.light()
            pasteFeedback = L.m(lang, en: "No 6-character code found.", id: "Kode 6 karakter tidak ditemukan.", nl: "Geen code gevonden.", fr: "Aucun code trouvé.", de: "Kein Code gefunden.", zh: "未找到6位口令。", ja: "コードが見つかりません。")
        }
    }
}

// MARK: - 5. Editorial Color-Block Circle & Privacy Settings Subpage

struct FaithCirclePrivacyPageView: View {
    @ObservedObject var manager: FaithCircleManager
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    @State private var nameDraft: String = ""
    @State private var showLeaveConfirmation: Bool = false

    private var isDarkResolved: Bool {
        switch appearance {
        case .light: return false
        case .dark: return true
        case .system: return systemScheme == .dark
        }
    }

    var body: some View {
        let lang = store.language
        let room = manager.snapshot.circle
        let isDark = isDarkResolved

        ZStack(alignment: .top) {
            CirclePalette.pageCanvas(isDark: isDark)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    // Display Name Block
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(CirclePalette.mustardGold)
                                .frame(width: 36, height: 36)
                            Image(systemName: "person.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(CirclePalette.inkBlack)
                        }

                        Text(L.m(lang, en: "Display Name", id: "Nama Tampilan", nl: "Naam", fr: "Prénom", de: "Anzeigename", zh: "显示称呼", ja: "表示名"))
                            .font(.system(size: 14.5, weight: .heavy, design: .rounded))
                            .foregroundStyle(CirclePalette.inkBlack)

                        Spacer(minLength: 8)

                        TextField("Sahabat", text: $nameDraft)
                            .font(.system(size: 14.5, weight: .bold, design: .rounded))
                            .foregroundStyle(CirclePalette.deepTeal)
                            .multilineTextAlignment(.trailing)
                            .submitLabel(.done)
                            .onSubmit { saveDisplayName() }

                        if nameDraft.trimmingCharacters(in: .whitespacesAndNewlines) != manager.snapshot.profile.displayName {
                            Button {
                                saveDisplayName()
                                QuranHaptics.success()
                            } label: {
                                Text(L.m(lang, en: "Save", id: "Simpan", nl: "OK", fr: "OK", de: "OK", zh: "保存", ja: "保存"))
                                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                                    .foregroundStyle(CirclePalette.creamCanvas)
                                    .padding(.horizontal, 12)
                                    .frame(height: 28)
                                    .background(CirclePalette.inkBlack, in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                    .background(CirclePalette.creamCanvas, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    // Privacy Habit Toggles Block
                    VStack(alignment: .leading, spacing: 10) {
                        VStack(spacing: 0) {
                            privacyToggleRow(
                                icon: "sun.max.fill",
                                badgeColor: CirclePalette.mintSoft,
                                title: L.m(lang, en: "Daily Prayers", id: "Sholat 5 Waktu", nl: "Gebeden", fr: "Prières", de: "Gebete", zh: "每日五番礼拜", ja: "毎日の礼拝"),
                                isOn: $manager.privacySettings.includeObligatoryPrayers,
                                isPresenceRow: false
                            )
                            rowDivider()
                            privacyToggleRow(
                                icon: "book.fill",
                                badgeColor: CirclePalette.blushSoft,
                                title: L.m(lang, en: "Daily Reading Goal", id: "Target Tilawah", nl: "Leesdoel", fr: "Objectif lecture", de: "Leseziel", zh: "每日诵读目标", ja: "読書目標"),
                                isOn: $manager.privacySettings.includeDailyQuran,
                                isPresenceRow: false
                            )
                            rowDivider()
                            privacyToggleRow(
                                icon: "sparkles",
                                badgeColor: CirclePalette.mustardGold,
                                title: L.m(lang, en: "Adhkar", id: "Dzikir Harian", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "早晚赞念", ja: "ズィクル"),
                                isOn: $manager.privacySettings.includeAdhkar,
                                isPresenceRow: false
                            )
                            rowDivider()
                            privacyToggleRow(
                                icon: "moon.fill",
                                badgeColor: CirclePalette.warmSand,
                                title: L.m(lang, en: "Sunnah Fasting", id: "Puasa Sunnah", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食"),
                                isOn: $manager.privacySettings.includeSunnahFasting,
                                isPresenceRow: false
                            )
                            rowDivider()
                            privacyToggleRow(
                                icon: "dot.radiowaves.left.and.right",
                                badgeColor: CirclePalette.mintSoft,
                                title: L.m(lang, en: "Live Reading Badge", id: "Status Sedang Mengaji", nl: "Live leesstatus", fr: "Statut de lecture", de: "Live-Lesestatus", zh: "正在诵读状态", ja: "読書中ステータス"),
                                isOn: $manager.privacySettings.shareLiveMushafPresence,
                                isPresenceRow: true
                            )
                        }
                        .background(CirclePalette.creamCanvas, in: RoundedRectangle(cornerRadius: 26, style: .continuous))

                        Text(
                            L.m(
                                lang,
                                en: "Only your single combined percentage is shared with Circle friends. Detailed worship logs never leave this iPhone.",
                                id: "Hanya satu angka persentase gabungan yang tampil di Circle. Rincian catatan ibadah tetap tersimpan privat di iPhone ini.",
                                nl: "Alleen een gecombineerd percentage wordt gedeeld.",
                                fr: "Seul un pourcentage global est partagé.",
                                de: "Nur ein kombinierter Prozentsatz wird geteilt.",
                                zh: "仅同步综合完成百分比，具体记录完全保留在本地。",
                                ja: "合計達成率のみが共有され、詳細は端末内に保持されます。"
                            )
                        )
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(CirclePalette.pageMutedInk(isDark: isDark))
                        .padding(.horizontal, 6)
                    }

                    // Admin Lock & Regenerate Code Block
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
                                    ZStack {
                                        Circle()
                                            .fill(CirclePalette.blushSoft)
                                            .frame(width: 34, height: 34)
                                        Image(systemName: room.isLocked ? "lock.fill" : "lock.open.fill")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(CirclePalette.inkBlack)
                                    }
                                    Text(L.m(lang, en: "Lock New Joins", id: "Kunci Anggota Baru", nl: "Vergrendel", fr: "Verrouiller", de: "Sperren", zh: "暂停新成员加入", ja: "新規参加をロック"))
                                        .font(.system(size: 14.5, weight: .heavy, design: .rounded))
                                        .foregroundStyle(CirclePalette.inkBlack)
                                }
                            }
                            .tint(CirclePalette.deepTeal)
                            .padding(.horizontal, 16)
                            .frame(height: 54)

                            rowDivider()

                            Button {
                                QuranHaptics.selection()
                                Task {
                                    await manager.regenerateInviteCode()
                                    QuranHaptics.success()
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(CirclePalette.mustardGold)
                                            .frame(width: 34, height: 34)
                                        Image(systemName: "arrow.triangle.2.circlepath")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(CirclePalette.inkBlack)
                                    }
                                    Text(L.m(lang, en: "Regenerate Code", id: "Acak Ulang Kode", nl: "Nieuwe code", fr: "Nouveau code", de: "Neuer Code", zh: "重置邀请码", ja: "コードを再発行"))
                                        .font(.system(size: 14.5, weight: .heavy, design: .rounded))
                                        .foregroundStyle(CirclePalette.inkBlack)
                                    Spacer()
                                    Text("#IMN-\(room.inviteCode)")
                                        .font(.system(size: 12.5, weight: .heavy, design: .monospaced))
                                        .foregroundStyle(CirclePalette.deepTeal)
                                }
                                .padding(.horizontal, 16)
                                .frame(height: 54)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .background(CirclePalette.creamCanvas, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    }

                    // Leave Circle CTA
                    if room != nil {
                        Button(role: .destructive) {
                            QuranHaptics.light()
                            showLeaveConfirmation = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .font(.system(size: 14, weight: .black))
                                Text(L.m(lang, en: "Leave Circle", id: "Keluar dari Circle", nl: "Verlaat Circle", fr: "Quitter le Cercle", de: "Kreis verlassen", zh: "退出共修圈", ja: "サークルを退出"))
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                            }
                            .foregroundStyle(CirclePalette.creamCanvas)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(CirclePalette.coralRose, in: Capsule(style: .continuous))
                        }
                        .buttonStyle(CircleBouncyButtonStyle())
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 48)
                .quranAdaptiveCanvasColumn()
            }
            .scrollDismissesKeyboard(.interactively)
            .quranSubpageScrollTopClearance()
            .quranStatusBarScrollBlur()

            FaithCircleEditorialSubpageBar(
                title: L.m(lang, en: "Circle & Privacy", id: "Circle & Privasi", nl: "Circle & Privacy", fr: "Confidentialité", de: "Kreis & Datenschutz", zh: "共修与隐私", ja: "設定とプライバシー"),
                isDark: isDark,
                lang: lang,
                onBack: {
                    saveDisplayName()
                    dismiss()
                }
            )
        }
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

    private func rowDivider() -> some View {
        Rectangle()
            .fill(CirclePalette.warmSand)
            .frame(height: 1.5)
            .padding(.leading, 62)
    }

    private func privacyToggleRow(
        icon: String,
        badgeColor: Color,
        title: String,
        isOn: Binding<Bool>,
        isPresenceRow: Bool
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
                ZStack {
                    Circle()
                        .fill(badgeColor)
                        .frame(width: 34, height: 34)
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(CirclePalette.inkBlack)
                }
                Text(title)
                    .font(.system(size: 14.5, weight: .heavy, design: .rounded))
                    .foregroundStyle(CirclePalette.inkBlack)
            }
        }
        .tint(CirclePalette.deepTeal)
        .padding(.horizontal, 16)
        .frame(height: 54)
    }
}
