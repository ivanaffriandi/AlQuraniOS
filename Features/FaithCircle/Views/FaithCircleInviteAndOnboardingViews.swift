import SwiftUI
import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins
import AVFoundation
#if canImport(VisionKit)
import VisionKit
#endif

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

// MARK: - 2. Apple Wallet-Style QR Invite Card + ImageRenderer ShareLink Helper

struct FaithCircleWalletInviteCardView: View {
    let circleName: String
    let inviteCode: String
    let memberCount: Int
    let maxMembers: Int
    let tokens: QuranThemeTokens
    let isDark: Bool
    let lang: AppLanguage

    private var deepLinkString: String {
        CircleConfig.joinDeepLinkURL(for: inviteCode).absoluteString
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Pass Header
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(
                        L.m(
                            lang,
                            en: "PRIVATE FAITH CIRCLE",
                            id: "HALAQAH PRIVAT",
                            nl: "PRIVÉ GELOOFSKRING",
                            fr: "CERCLE DE FOI PRIVÉ",
                            de: "PRIVATER GLAUBENSKREIS",
                            zh: "私密信仰圈",
                            ja: "プライベート信仰サークル"
                        )
                    )
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(tokens.accent)

                    Text(circleName)
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .tracking(-0.3)
                        .foregroundStyle(tokens.primaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 10)

                HStack(spacing: 4.5) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text("\(memberCount)/\(maxMembers)")
                        .font(.system(size: 12.5, weight: .bold, design: .rounded).monospacedDigit())
                }
                .foregroundStyle(tokens.accent)
                .padding(.horizontal, 10.5)
                .frame(height: 28)
                .background(tokens.accent.opacity(isDark ? 0.18 : 0.11), in: Capsule(style: .continuous))
            }
            .padding(.horizontal, 22)
            .padding(.top, 22)
            .padding(.bottom, 16)

            // Wallet Ticket Perforation Hairline
            HStack(spacing: 6) {
                ForEach(0..<22, id: \.self) { _ in
                    Capsule()
                        .fill(tokens.hairline)
                        .frame(height: 1)
                }
            }
            .padding(.horizontal, 22)

            // Sharp CoreImage QR Platter + Monospaced Invite Code
            VStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white)
                        .shadow(color: Color.black.opacity(isDark ? 0.26 : 0.06), radius: 12, x: 0, y: 4)

                    if let qrUI = FaithCircleQRGenerator.makeQRImage(for: deepLinkString, dimension: 540) {
                        Image(uiImage: qrUI)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .padding(14)
                    }
                }
                .frame(width: 178, height: 178)

                VStack(spacing: 4) {
                    Text(
                        L.m(
                            lang,
                            en: "INVITE CODE",
                            id: "KODE UNDANGAN",
                            nl: "UITNODIGINGSCODE",
                            fr: "CODE D’INVITATION",
                            de: "EINLADUNGSCODE",
                            zh: "邀请码",
                            ja: "招待コード"
                        )
                    )
                    .font(.system(size: 9.5, weight: .semibold))
                    .tracking(1.2)
                    .foregroundStyle(tokens.secondaryInk)

                    Text("#IMN-\(inviteCode)")
                        .font(.system(size: 20, weight: .bold, design: .monospaced))
                        .tracking(1.6)
                        .foregroundStyle(tokens.primaryInk)
                }

                Text(
                    L.m(
                        lang,
                        en: "Scan QR or copy this message & paste inside Faith Circle",
                        id: "Pindai QR atau salin pesan ini lalu tempel di menu Halaqah",
                        nl: "Scan QR of kopieer en plak deze code in Geloofskring",
                        fr: "Scannez le QR ou copiez-collez ce code dans Cercle de Foi",
                        de: "QR scannen oder Code kopieren und im Glaubenskreis einfügen",
                        zh: "扫描二维码或复制邀请码至信仰圈粘贴加入",
                        ja: "QRをスキャンするか招待コードをコピー＆ペーストして参加"
                    )
                )
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(tokens.secondaryInk)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 20)
        }
        .frame(width: 316)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(tokens.elevatedSurface)
                .overlay(
                    LinearGradient(
                        colors: [
                            tokens.accent.opacity(isDark ? 0.14 : 0.07),
                            Color.clear,
                            tokens.softGold.opacity(isDark ? 0.10 : 0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                )
        }
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(tokens.hairline, lineWidth: 0.9)
        )
    }

    static func whatsAppInviteMessage(circleName: String, code: String, lang: AppLanguage) -> String {
        let link = CircleConfig.joinDeepLinkURL(for: code).absoluteString
        return L.m(
            lang,
            en: "Assalamu'alaikum! Join our private Faith Circle \"\(circleName)\" on Al-Qur'an so we can stay consistent in daily tilawah, prayers & dua together.\n\nCopy this message or tap: \(link)\nInvite Code: #IMN-\(code)",
            id: "Assalamu'alaikum! Yuk gabung ke Halaqah privat \"\(circleName)\" di aplikasi Al-Qur'an untuk saling menjaga tilawah, sholat, dan titip doa tanpa riya'.\n\nSalin pesan ini atau buka: \(link)\nKode Undangan: #IMN-\(code)",
            nl: "Assalamu'alaikum! Doe mee aan onze privékring \"\(circleName)\" in Al-Qur'an.\nLink: \(link)\nCode: #IMN-\(code)",
            fr: "Assalamu'alaikum ! Rejoins notre cercle privé \"\(circleName)\" sur Al-Qur'an.\nLien : \(link)\nCode : #IMN-\(code)",
            de: "Assalamu'alaikum! Tritt unserem privaten Kreis \"\(circleName)\" in Al-Qur'an bei.\nLink: \(link)\nCode: #IMN-\(code)",
            zh: "色兰！诚邀加入我们的 Al-Qur'an 私密共修圈「\(circleName)」。\n直达链接：\(link)\n邀请码：#IMN-\(code)",
            ja: "アッサラーム・アライクム！Al-Qur'an のプライベートサークル「\(circleName)」に参加しませんか。\nリンク: \(link)\n招待コード: #IMN-\(code)"
        )
    }
}

struct FaithCircleInviteSheet: View {
    @ObservedObject var manager: FaithCircleManager
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    let lang: AppLanguage
    @State private var renderedInviteImage: Image? = nil
    @State private var renderedUIImage: UIImage? = nil
    @State private var didCopyCode: Bool = false

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let room = manager.snapshot.circle
        let code = room?.inviteCode ?? "HALAQA"
        let name = room?.name ?? "Faith Circle"
        let count = manager.snapshot.members.count
        let maxCap = room?.maxMembers ?? CircleConfig.maxCircleMembers
        let shareMsg = FaithCircleWalletInviteCardView.whatsAppInviteMessage(circleName: name, code: code, lang: lang)

        NavigationStack {
            ZStack {
                QuranLiquidCanvas()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        FaithCircleWalletInviteCardView(
                            circleName: name,
                            inviteCode: code,
                            memberCount: count,
                            maxMembers: maxCap,
                            tokens: t,
                            isDark: isDarkResolved,
                            lang: lang
                        )
                        .shadow(color: Color.black.opacity(isDarkResolved ? 0.34 : 0.08), radius: 18, x: 0, y: 8)
                        .padding(.top, 8)

                        VStack(spacing: 10) {
                            if let renderedInviteImage {
                                ShareLink(
                                    item: renderedInviteImage,
                                    subject: Text(name),
                                    message: Text(shareMsg),
                                    preview: SharePreview("\(name) · #IMN-\(code)", image: renderedInviteImage)
                                ) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "square.and.arrow.up")
                                            .font(.system(size: 14.5, weight: .semibold))
                                        Text(
                                            L.m(
                                                lang,
                                                en: "Invite Friends via WhatsApp / Share",
                                                id: "Undang Sahabat via WhatsApp / Bagikan",
                                                nl: "Nodig vrienden uit",
                                                fr: "Inviter des amis",
                                                de: "Freunde einladen",
                                                zh: "分享邀请卡与口令",
                                                ja: "招待カードとコードを共有"
                                            )
                                        )
                                        .font(.system(size: 14.5, weight: .semibold))
                                    }
                                    .foregroundStyle(t.primaryButtonLabel)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 48)
                                    .background(t.accent, in: Capsule(style: .continuous))
                                }
                                .buttonStyle(.plain)
                            } else {
                                ShareLink(item: shareMsg) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "square.and.arrow.up")
                                            .font(.system(size: 14.5, weight: .semibold))
                                        Text(
                                            L.m(
                                                lang,
                                                en: "Share Invite Message",
                                                id: "Bagikan Pesan Undangan",
                                                nl: "Deel uitnodiging",
                                                fr: "Partager l’invitation",
                                                de: "Einladung teilen",
                                                zh: "分享邀请口令",
                                                ja: "招待メッセージを共有"
                                            )
                                        )
                                        .font(.system(size: 14.5, weight: .semibold))
                                    }
                                    .foregroundStyle(t.primaryButtonLabel)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 48)
                                    .background(t.accent, in: Capsule(style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }

                            Button {
                                UIPasteboard.general.string = shareMsg
                                QuranHaptics.success()
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                                    didCopyCode = true
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                                        didCopyCode = false
                                    }
                                }
                            } label: {
                                HStack(spacing: 7) {
                                    Image(systemName: didCopyCode ? "checkmark.circle.fill" : "doc.on.doc")
                                        .font(.system(size: 13.5, weight: .semibold))
                                    Text(
                                        didCopyCode
                                            ? L.m(lang, en: "Copied #IMN-\(code)", id: "Tersalin #IMN-\(code)", nl: "Gekopieerd", fr: "Copié", de: "Kopiert", zh: "已复制", ja: "コピー完了")
                                            : L.m(lang, en: "Copy WhatsApp Message", id: "Salin Pesan WhatsApp", nl: "Kopieer bericht", fr: "Copier le message", de: "Nachricht kopieren", zh: "复制邀请文案", ja: "招待文をコピー")
                                    )
                                    .font(.system(size: 13.5, weight: .semibold))
                                }
                                .foregroundStyle(t.primaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .quranEditorialSurface(cornerRadius: 22)
                            }
                            .buttonStyle(.plain)
                        }
                        .frame(maxWidth: 316)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle(L.m(lang, en: "Invite Card", id: "Kartu Undangan", nl: "Uitnodiging", fr: "Carte d’invitation", de: "Einladungskarte", zh: "邀请卡", ja: "招待カード"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L.m(lang, en: "Done", id: "Selesai", nl: "Klaar", fr: "Fermer", de: "Fertig", zh: "完成", ja: "完了")) {
                        dismiss()
                    }
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(t.accent)
                }
            }
            .task(id: code) {
                renderWalletPassImage(name: name, code: code, count: count, maxCap: maxCap, tokens: t)
            }
        }
    }

    @MainActor
    private func renderWalletPassImage(name: String, code: String, count: Int, maxCap: Int, tokens t: QuranThemeTokens) {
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
            self.renderedUIImage = uiImg
            self.renderedInviteImage = Image(uiImage: uiImg)
        }
    }
}

// MARK: - 3. Six-Box Invite Code Display + Smart WhatsApp Regex Paste + QR Scanner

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
                    if filtered.hasPrefix("IMN") && filtered.count > 6 {
                        code = String(filtered.dropFirst(3).prefix(6))
                    } else {
                        code = String(filtered.prefix(6))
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
                        .font(.system(size: 20, weight: .bold, design: .monospaced))
                        .foregroundStyle(tokens.primaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(tokens.insetSurface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .strokeBorder(
                                    isCursor ? tokens.accent : (!charStr.isEmpty ? tokens.accent.opacity(0.42) : tokens.hairline),
                                    lineWidth: isCursor ? 1.6 : 0.9
                                )
                        )
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                isFocused = true
            }
        }
    }
}

struct FaithCircleQRScannerSheet: View {
    let lang: AppLanguage
    let tokens: QuranThemeTokens
    let onDetectedCode: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var cameraDenied: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                if cameraDenied {
                    VStack(spacing: 12) {
                        Image(systemName: "qrcode.viewfinder")
                            .font(.system(size: 40, weight: .light))
                            .foregroundStyle(.white.opacity(0.75))
                        Text(
                            L.m(
                                lang,
                                en: "Camera unavailable on this device. You can paste the WhatsApp invite message directly instead.",
                                id: "Kamera tidak tersedia di perangkat ini. Kamu tetap bisa menempel pesan undangan WhatsApp secara langsung.",
                                nl: "Camera niet beschikbaar. Plak het uitnodigingsbericht direct.",
                                fr: "Caméra indisponible. Collez directement le message d’invitation.",
                                de: "Kamera nicht verfügbar. Füge die Einladungsnachricht direkt ein.",
                                zh: "当前设备相机不可用，可直接粘贴邀请文案加入。",
                                ja: "カメラを利用できません。招待メッセージを直接貼り付けてください。"
                            )
                        )
                        .font(.system(size: 13.5))
                        .foregroundStyle(.white.opacity(0.82))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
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
                    .ignoresSafeArea()

                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.75), lineWidth: 2)
                        .frame(width: 220, height: 220)
                }
            }
            .navigationTitle(L.m(lang, en: "Scan Invite QR", id: "Pindai QR Halaqah", nl: "Scan QR", fr: "Scanner le QR", de: "QR scannen", zh: "扫描邀请码", ja: "QRをスキャン"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L.m(lang, en: "Close", id: "Tutup", nl: "Sluit", fr: "Fermer", de: "Schließen", zh: "关闭", ja: "閉じる")) {
                        dismiss()
                    }
                    .foregroundStyle(.white)
                }
            }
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

// MARK: - 4. Frictionless Onboarding (Create / Join Circle) & Deep-Link Join Confirmation Sheet

struct FaithCircleOnboardingCardView: View {
    @ObservedObject var manager: FaithCircleManager
    let defaultDisplayName: String
    let tokens: QuranThemeTokens
    let lang: AppLanguage

    private enum Mode: String, CaseIterable, Identifiable {
        case join
        case create
        var id: String { rawValue }
    }

    @State private var mode: Mode = .join
    @State private var displayName: String = ""
    @State private var circleName: String = ""
    @State private var inviteCode: String = ""
    @State private var showQRScanner: Bool = false
    @State private var pasteFeedback: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Editorial Header
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: "circle.hexagongrid")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(tokens.accent)
                    Text(
                        L.m(
                            lang,
                            en: "Private Faith Circle",
                            id: "Halaqah Privat",
                            nl: "Privé Geloofskring",
                            fr: "Cercle de Foi Privé",
                            de: "Privater Glaubenskreis",
                            zh: "私密共修圈",
                            ja: "プライベート信仰サークル"
                        )
                    )
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundStyle(tokens.primaryInk)
                }

                Text(
                    L.m(
                        lang,
                        en: "An intimate space for up to \(CircleConfig.maxCircleMembers) close friends or family — shared Khatam, gentle reminders, Ayah reflections, and heartfelt Aamiin without chat noise.",
                        id: "Ruang tenang bersama maksimal \(CircleConfig.maxCircleMembers) sahabat atau keluarga — patungan khatam, pengingat lembut, berbagi ayat, dan saling mengaminkan doa tanpa riuh obrolan.",
                        nl: "Een rustige kring voor maximaal \(CircleConfig.maxCircleMembers) naasten — gezamenlijke Khatam, verzen en dua zonder chatruis.",
                        fr: "Un espace intime jusqu’à \(CircleConfig.maxCircleMembers) proches — Khatam partagé, versets et invocations sans bruit.",
                        de: "Ein ruhiger Kreis für bis zu \(CircleConfig.maxCircleMembers) Vertraute — gemeinsamer Khatam, Verse und Dua ohne Chat-Lärm.",
                        zh: "最多 \(CircleConfig.maxCircleMembers) 位至亲好友的静谧共修空间——共读古兰经、分享经文与互道阿敏，无聊天喧嚣。",
                        ja: "最大\(CircleConfig.maxCircleMembers)人の親しい仲間との静かな空間 — 共同ハタム、聖句の共有、心からのアーミーンをチャットなしで。"
                    )
                )
                .font(.system(size: 13))
                .foregroundStyle(tokens.secondaryInk)
                .lineSpacing(2.5)
            }

            // Frictionless Display Name
            VStack(alignment: .leading, spacing: 6) {
                Text(L.m(lang, en: "Your Display Name", id: "Nama Panggilanmu", nl: "Jouw naam", fr: "Votre prénom", de: "Dein Name", zh: "你的称呼", ja: "表示名"))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(tokens.secondaryInk)

                TextField(
                    L.m(lang, en: "e.g. Ahmad", id: "mis. Ahmad", nl: "bijv. Ahmad", fr: "ex. Ahmad", de: "z. B. Ahmad", zh: "例如：Ahmad", ja: "例：Ahmad"),
                    text: $displayName
                )
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(tokens.primaryInk)
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(tokens.insetSurface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(tokens.hairline, lineWidth: 0.8)
                )
            }

            // Join vs Create Switcher
            HStack(spacing: 6) {
                ForEach(Mode.allCases) { item in
                    let selected = (mode == item)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                            mode = item
                            manager.lastErrorMessage = nil
                        }
                    } label: {
                        Text(
                            item == .join
                                ? L.m(lang, en: "Join with Code", id: "Gabung Kode", nl: "Deelnemen", fr: "Rejoindre", de: "Beitreten", zh: "输入口令加入", ja: "コードで参加")
                                : L.m(lang, en: "Create Circle", id: "Buat Halaqah", nl: "Kring maken", fr: "Créer un cercle", de: "Kreis erstellen", zh: "创建共修圈", ja: "サークル作成")
                        )
                        .font(.system(size: 13, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? tokens.primaryButtonLabel : tokens.secondaryInk)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(
                            selected ? tokens.accent : tokens.insetSurface,
                            in: Capsule(style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if mode == .join {
                VStack(alignment: .leading, spacing: 12) {
                    FaithCircleSixBoxCodeInput(code: $inviteCode, tokens: tokens)

                    HStack(spacing: 8) {
                        Button {
                            smartPasteFromClipboard()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "doc.on.clipboard")
                                    .font(.system(size: 12.5, weight: .semibold))
                                Text(
                                    L.m(
                                        lang,
                                        en: "Smart Paste WhatsApp",
                                        id: "Tempel Pesan WhatsApp",
                                        nl: "Slim plakken",
                                        fr: "Coller WhatsApp",
                                        de: "WhatsApp einfügen",
                                        zh: "智能粘贴口令",
                                        ja: "招待文を貼り付け"
                                    )
                                )
                                .font(.system(size: 12.5, weight: .semibold))
                                .lineLimit(1)
                            }
                            .foregroundStyle(tokens.accent)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(tokens.accent.opacity(0.11), in: Capsule(style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            QuranHaptics.selection()
                            showQRScanner = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "qrcode.viewfinder")
                                    .font(.system(size: 13, weight: .semibold))
                                Text(L.m(lang, en: "Scan QR", id: "Pindai QR", nl: "Scan QR", fr: "Scanner QR", de: "QR-Scan", zh: "扫码", ja: "QRスキャン"))
                                    .font(.system(size: 12.5, weight: .semibold))
                            }
                            .foregroundStyle(tokens.primaryInk)
                            .padding(.horizontal, 14)
                            .frame(height: 38)
                            .background(tokens.insetSurface, in: Capsule(style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    if let pasteFeedback {
                        Text(pasteFeedback)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(tokens.accent)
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
                            Text(L.m(lang, en: "Join Faith Circle", id: "Masuk ke Halaqah", nl: "Neem deel", fr: "Rejoindre le cercle", de: "Kreis beitreten", zh: "加入共修圈", ja: "サークルに参加"))
                                .font(.system(size: 14.5, weight: .semibold))
                        }
                        .foregroundStyle(tokens.primaryButtonLabel)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(
                            inviteCode.count == 6 ? tokens.accent : tokens.accent.opacity(0.42),
                            in: Capsule(style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(inviteCode.count < 6 || manager.isSyncing)
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    TextField(
                        L.m(lang, en: "Circle Name (e.g. Fajr Family)", id: "Nama Halaqah (mis. Keluarga Subuh)", nl: "Kringnaam", fr: "Nom du cercle", de: "Kreisname", zh: "共修圈名称（如：晨礼小队）", ja: "サークル名（例：ファジュルの会）"),
                        text: $circleName
                    )
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(tokens.primaryInk)
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(tokens.insetSurface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(tokens.hairline, lineWidth: 0.8)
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
                            Text(L.m(lang, en: "Create Circle & Get Invite QR", id: "Buat Halaqah & Kode QR", nl: "Maak kring aan", fr: "Créer & obtenir le QR", de: "Kreis & QR erstellen", zh: "创建并生成邀请二维码", ja: "サークルを作成してQRを発行"))
                                .font(.system(size: 14.5, weight: .semibold))
                        }
                        .foregroundStyle(tokens.primaryButtonLabel)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(
                            circleName.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
                                ? tokens.accent
                                : tokens.accent.opacity(0.42),
                            in: Capsule(style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(circleName.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 || manager.isSyncing)
                }
            }

            if let err = manager.lastErrorMessage {
                Text(err)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.red.opacity(0.88))
            }

            if !manager.isLiveSupabaseMode {
                Button {
                    QuranHaptics.selection()
                    Task { await manager.restoreDemoCircle() }
                } label: {
                    Text(
                        L.m(
                            lang,
                            en: "Preview Sample Circle (Halaqah Subuh)",
                            id: "Lihat Contoh Halaqah (Halaqah Subuh)",
                            nl: "Bekijk voorbeeldkring",
                            fr: "Aperçu d’un cercle exemple",
                            de: "Beispielkreis ansehen",
                            zh: "预览示例共修圈",
                            ja: "サンプルサークルを見る"
                        )
                    )
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(tokens.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 2)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .quranEditorialSurface(cornerRadius: 22)
        .onAppear {
            if displayName.isEmpty {
                displayName = defaultDisplayName.isEmpty ? manager.snapshot.profile.displayName : defaultDisplayName
            }
            if let pending = manager.pendingJoinInviteCode {
                inviteCode = pending
                mode = .join
            }
        }
        .sheet(isPresented: $showQRScanner) {
            FaithCircleQRScannerSheet(lang: lang, tokens: tokens) { scanned in
                inviteCode = scanned
            }
        }
    }

    private var resolvedName: String {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Sahabat" : trimmed
    }

    private func smartPasteFromClipboard() {
        guard let raw = UIPasteboard.general.string, !raw.isEmpty else {
            pasteFeedback = L.m(lang, en: "Clipboard is empty.", id: "Papan klip masih kosong.", nl: "Klembord is leeg.", fr: "Presse-papiers vide.", de: "Zwischenablage ist leer.", zh: "剪贴板为空。", ja: "クリップボードが空です。")
            return
        }
        if let extracted = CircleConfig.extractInviteCode(from: raw) {
            QuranHaptics.success()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                inviteCode = extracted
                pasteFeedback = L.m(lang, en: "Detected invite code #IMN-\(extracted)", id: "Kode #IMN-\(extracted) otomatis terdeteksi", nl: "Code #IMN-\(extracted) gevonden", fr: "Code #IMN-\(extracted) détecté", de: "Code #IMN-\(extracted) erkannt", zh: "已识别邀请码 #IMN-\(extracted)", ja: "招待コード #IMN-\(extracted) を検出")
            }
        } else {
            QuranHaptics.light()
            pasteFeedback = L.m(lang, en: "No 6-character invite code found in clipboard.", id: "Tidak ditemukan kode 6 karakter di papan klip.", nl: "Geen 6-cijferige code gevonden.", fr: "Aucun code à 6 caractères trouvé.", de: "Kein 6-stelliger Code gefunden.", zh: "未在剪贴板中找到6位邀请码。", ja: "6文字の招待コードが見つかりませんでした。")
        }
    }
}

// MARK: - 5. Privacy Category Toggles & Admin Circle Settings Sheet

struct FaithCircleSettingsSheet: View {
    @ObservedObject var manager: FaithCircleManager
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    let lang: AppLanguage

    @State private var nameDraft: String = ""
    @State private var showLeaveConfirmation: Bool = false

    var body: some View {
        let t = theme.tokens
        let room = manager.snapshot.circle

        NavigationStack {
            ZStack {
                QuranLiquidCanvas()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        // 1. Display Name Section
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L.m(lang, en: "IDENTITY IN CIRCLE", id: "IDENTITAS DI HALAQAH", nl: "NAAM IN KRING", fr: "IDENTITÉ", de: "ANZEIGENAME", zh: "圈内称呼", ja: "サークル内の表示名"))
                                .font(.system(size: 10.5, weight: .semibold))
                                .tracking(0.8)
                                .foregroundStyle(t.secondaryInk)

                            HStack(spacing: 10) {
                                TextField("Sahabat", text: $nameDraft)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(t.primaryInk)
                                    .submitLabel(.done)
                                    .onSubmit { saveDisplayName() }

                                if nameDraft.trimmingCharacters(in: .whitespacesAndNewlines) != manager.snapshot.profile.displayName {
                                    Button {
                                        saveDisplayName()
                                    } label: {
                                        Text(L.m(lang, en: "Save", id: "Simpan", nl: "Opslaan", fr: "Enregistrer", de: "Speichern", zh: "保存", ja: "保存"))
                                            .font(.system(size: 12.5, weight: .semibold))
                                            .foregroundStyle(t.primaryButtonLabel)
                                            .padding(.horizontal, 12)
                                            .frame(height: 28)
                                            .background(t.accent, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 46)
                            .quranEditorialSurface(cornerRadius: 15)
                        }

                        // 2. Privacy-First Ring Contribution Toggles
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L.m(lang, en: "PRIVACY & DAILY RING CATEGORIES", id: "PRIVASI & KATEGORI RING HARIAN", nl: "PRIVACY & RING", fr: "CONFIDENTIALITÉ", de: "DATENSCHUTZ & RING", zh: "隐私与每日进度环构成", ja: "プライバシーと日次リング設定"))
                                .font(.system(size: 10.5, weight: .semibold))
                                .tracking(0.8)
                                .foregroundStyle(t.secondaryInk)

                            VStack(spacing: 0) {
                                privacyToggleRow(
                                    icon: "sun.max",
                                    title: L.m(lang, en: "5 Obligatory Prayers", id: "Sholat 5 Waktu", nl: "5 Verplichte gebeden", fr: "5 Prières obligatoires", de: "5 Pflichtgebete", zh: "每日五番主命拜", ja: "1日5回の義務礼拝"),
                                    isOn: $manager.privacySettings.includeObligatoryPrayers,
                                    tokens: t
                                )
                                Divider().overlay(t.hairline).padding(.leading, 42)
                                privacyToggleRow(
                                    icon: "book",
                                    title: L.m(lang, en: "Daily Qur'an Reading Goal", id: "Target Tilawah Harian", nl: "Dagelijks Korandoel", fr: "Objectif lecture Coran", de: "Tägliches Koranziel", zh: "每日古兰经阅读目标", ja: "毎日のクルアーン目標"),
                                    isOn: $manager.privacySettings.includeDailyQuran,
                                    tokens: t
                                )
                                Divider().overlay(t.hairline).padding(.leading, 42)
                                privacyToggleRow(
                                    icon: "sparkles",
                                    title: L.m(lang, en: "Morning & Evening Adhkar", id: "Dzikir Pagi & Petang", nl: "Ochtend- & avond-adhkar", fr: "Adhkar matin & soir", de: "Morgen- & Abend-Adhkar", zh: "早晚赞念", ja: "朝夕のズィクル"),
                                    isOn: $manager.privacySettings.includeAdhkar,
                                    tokens: t
                                )
                                Divider().overlay(t.hairline).padding(.leading, 42)
                                privacyToggleRow(
                                    icon: "moon.stars",
                                    title: L.m(lang, en: "Sunnah / Ramadan Fasting", id: "Puasa Sunnah / Ramadhan", nl: "Sunnah / Ramadan vasten", fr: "Jeûne Sounnah / Ramadan", de: "Sunnah- / Ramadan-Fasten", zh: "圣行斋 / 斋月斋戒", ja: "スンナ・ラマダン断食"),
                                    isOn: $manager.privacySettings.includeSunnahFasting,
                                    tokens: t
                                )
                                Divider().overlay(t.hairline).padding(.leading, 42)
                                privacyToggleRow(
                                    icon: "dot.radiowaves.left.and.right",
                                    title: L.m(lang, en: "Live Mushaf Reading Presence", id: "Status Sedang Membaca Mushaf", nl: "Live leesstatus", fr: "Présence de lecture en direct", de: "Live-Lesestatus", zh: "实时诵读在线陪伴状态", ja: "読書中のライブプレゼンス"),
                                    isOn: $manager.privacySettings.shareLiveMushafPresence,
                                    tokens: t
                                )
                            }
                            .quranEditorialSurface(cornerRadius: 16)

                            Text(
                                L.m(
                                    lang,
                                    en: "Only an aggregated 0–100% completion ring is shared with your circle. Individual prayer logs and unchecked categories remain 100% private on your iPhone.",
                                    id: "Hanya persentase gabungan 0–100% yang terlihat di halaqah. Rincian ibadah pribadi dan kategori yang dimatikan tetap 100% tersimpan privat di perangkatmu.",
                                    nl: "Alleen een totaalpercentage wordt gedeeld. Details blijven privé op je toestel.",
                                    fr: "Seul un pourcentage global est partagé. Vos détails restent privés sur votre iPhone.",
                                    de: "Nur ein Gesamtprozentsatz wird geteilt. Einzelheiten bleiben lokal auf deinem Gerät.",
                                    zh: "仅同步 0–100% 综合完成度，具体礼拜细节与未勾选项目完全保留在本地设备。",
                                    ja: "0〜100%の総合達成率のみが共有され、個別の記録やオフにした項目は端末内にのみ保持されます。"
                                )
                            )
                            .font(.system(size: 11.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(2)
                        }

                        // 3. Admin Controls (Lock Circle & Regenerate Code)
                        if let room, room.isAdmin {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(L.m(lang, en: "ADMIN CONTROLS", id: "PENGATURAN ADMIN", nl: "BEHEER", fr: "ADMINISTRATION", de: "ADMIN-STEUERUNG", zh: "管理员控制", ja: "管理者設定"))
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .tracking(0.8)
                                    .foregroundStyle(t.secondaryInk)

                                VStack(spacing: 0) {
                                    Toggle(isOn: Binding(
                                        get: { room.isLocked },
                                        set: { next in
                                            QuranHaptics.selection()
                                            Task { await manager.toggleCircleLock(next) }
                                        }
                                    )) {
                                        HStack(spacing: 10) {
                                            Image(systemName: room.isLocked ? "lock.fill" : "lock.open")
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(t.accent)
                                                .frame(width: 24)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(L.m(lang, en: "Lock Circle", id: "Kunci Halaqah", nl: "Vergrendel kring", fr: "Verrouiller le cercle", de: "Kreis sperren", zh: "锁定共修圈", ja: "サークルをロック"))
                                                    .font(.system(size: 14, weight: .medium))
                                                    .foregroundStyle(t.primaryInk)
                                                Text(L.m(lang, en: "Prevent new members from joining via code", id: "Cegah anggota baru masuk lewat kode undangan", nl: "Blokkeer nieuwe leden", fr: "Empêcher de nouvelles adhésions", de: "Neue Beitritte blockieren", zh: "暂停新成员通过邀请码加入", ja: "招待コードでの新規参加を一時停止"))
                                                    .font(.system(size: 11))
                                                    .foregroundStyle(t.secondaryInk)
                                            }
                                        }
                                    }
                                    .tint(t.accent)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 11)

                                    Divider().overlay(t.hairline).padding(.leading, 42)

                                    Button {
                                        QuranHaptics.selection()
                                        Task {
                                            await manager.regenerateInviteCode()
                                            QuranHaptics.success()
                                        }
                                    } label: {
                                        HStack(spacing: 10) {
                                            Image(systemName: "arrow.triangle.2.circlepath")
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(t.accent)
                                                .frame(width: 24)
                                            Text(L.m(lang, en: "Regenerate Invite Code", id: "Acak Ulang Kode Undangan", nl: "Nieuwe code genereren", fr: "Régénérer le code", de: "Einladungscode erneuern", zh: "重新生成邀请码", ja: "招待コードを再発行"))
                                                .font(.system(size: 14, weight: .medium))
                                                .foregroundStyle(t.primaryInk)
                                            Spacer()
                                            Text("#IMN-\(room.inviteCode)")
                                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                                .foregroundStyle(t.secondaryInk)
                                        }
                                        .padding(.horizontal, 14)
                                        .frame(height: 46)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                                .quranEditorialSurface(cornerRadius: 16)
                            }
                        }

                        // 4. Leave Circle
                        if room != nil {
                            Button(role: .destructive) {
                                QuranHaptics.light()
                                showLeaveConfirmation = true
                            } label: {
                                HStack {
                                    Image(systemName: "rectangle.portrait.and.arrow.right")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text(L.m(lang, en: "Leave Faith Circle", id: "Keluar dari Halaqah", nl: "Verlaat kring", fr: "Quitter le cercle", de: "Kreis verlassen", zh: "退出当前共修圈", ja: "サークルを退出"))
                                        .font(.system(size: 14.5, weight: .semibold))
                                }
                                .foregroundStyle(Color.red)
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(Color.red.opacity(0.10), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle(L.m(lang, en: "Circle & Privacy", id: "Halaqah & Privasi", nl: "Kring & Privacy", fr: "Cercle & Confidentialité", de: "Kreis & Datenschutz", zh: "共修圈与隐私", ja: "サークルとプライバシー"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L.m(lang, en: "Done", id: "Selesai", nl: "Klaar", fr: "Fermer", de: "Fertig", zh: "完成", ja: "完了")) {
                        saveDisplayName()
                        dismiss()
                    }
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(t.accent)
                }
            }
            .confirmationDialog(
                L.m(lang, en: "Leave this Faith Circle?", id: "Keluar dari Halaqah ini?", nl: "Kring verlaten?", fr: "Quitter ce cercle ?", de: "Diesen Kreis verlassen?", zh: "确认退出当前共修圈？", ja: "このサークルを退出しますか？"),
                isPresented: $showLeaveConfirmation,
                titleVisibility: .visible
            ) {
                Button(L.m(lang, en: "Leave Circle", id: "Keluar dari Halaqah", nl: "Verlaat", fr: "Quitter", de: "Verlassen", zh: "退出", ja: "退出する"), role: .destructive) {
                    Task {
                        await manager.leaveCircle()
                        dismiss()
                    }
                }
                Button(L.m(lang, en: "Cancel", id: "Batal", nl: "Annuleer", fr: "Annuler", de: "Abbrechen", zh: "取消", ja: "キャンセル"), role: .cancel) {}
            }
            .onAppear {
                nameDraft = manager.snapshot.profile.displayName
            }
        }
    }

    private func saveDisplayName() {
        let trimmed = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != manager.snapshot.profile.displayName else { return }
        Task { await manager.updateDisplayName(trimmed) }
    }

    private func privacyToggleRow(
        icon: String,
        title: String,
        isOn: Binding<Bool>,
        tokens t: QuranThemeTokens
    ) -> some View {
        Toggle(isOn: Binding(
            get: { isOn.wrappedValue },
            set: { next in
                // Keep at least 1 habit category active so the daily ring remains meaningful
                if !next && manager.privacySettings.enabledCategoriesCount <= 1 && title != L.m(lang, en: "Live Mushaf Reading Presence", id: "Status Sedang Membaca Mushaf", nl: "Live leesstatus", fr: "Présence de lecture en direct", de: "Live-Lesestatus", zh: "实时诵读在线陪伴状态", ja: "読書中のライブプレゼンス") {
                    QuranHaptics.light()
                    return
                }
                QuranHaptics.selection()
                isOn.wrappedValue = next
            }
        )) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(t.accent)
                    .frame(width: 24)
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(t.primaryInk)
            }
        }
        .tint(t.accent)
        .padding(.horizontal, 14)
        .frame(height: 46)
    }
}
