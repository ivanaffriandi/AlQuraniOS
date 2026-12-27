import SwiftUI
import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins
import AVFoundation

// MARK: - 0. Shared Floating Native Liquid Glass Subpage Header (Matches SettingsSubpageHostView & PrayerTimesPageView)

struct FaithCircleSubpageHeader<Trailing: View>: View {
    let title: String
    let tokens: QuranThemeTokens
    let lang: AppLanguage
    let onBack: () -> Void
    @ViewBuilder var trailing: () -> Trailing

    init(
        title: String,
        tokens: QuranThemeTokens,
        lang: AppLanguage,
        onBack: @escaping () -> Void,
        @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }
    ) {
        self.title = title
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

                Text(title)
                    .font(.system(size: 15.5, weight: .semibold))
                    .tracking(-0.15)
                    .foregroundStyle(tokens.primaryInk)
                    .lineLimit(1)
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

// MARK: - 2. Minimalist Apple Wallet-Style QR Invite Card + Full Native Invite Page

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
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        L.m(
                            lang,
                            en: "Circle Invite",
                            id: "Undangan Halaqah",
                            nl: "Uitnodiging",
                            fr: "Invitation",
                            de: "Einladung",
                            zh: "共修邀请",
                            ja: "サークル招待"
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

                VStack(spacing: 3) {
                    Text("#IMN-\(inviteCode)")
                        .font(.system(size: 17, weight: .semibold, design: .monospaced))
                        .tracking(1.1)
                        .foregroundStyle(tokens.primaryInk)

                    Text(
                        L.m(
                            lang,
                            en: "Scan QR or paste invite message in Al-Qur'an",
                            id: "Pindai QR atau tempel pesan di aplikasi Al-Qur'an",
                            nl: "Scan QR of plak bericht in Al-Qur'an",
                            fr: "Scannez le QR ou collez le message",
                            de: "QR scannen oder Nachricht einfügen",
                            zh: "在应用内扫码或粘贴口令即可加入",
                            ja: "QRスキャンまたは招待文の貼り付けで参加"
                        )
                    )
                    .font(.system(size: 11.5))
                    .foregroundStyle(tokens.secondaryInk)
                    .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
        }
        .frame(width: 304)
        .quranEditorialSurface(cornerRadius: 22)
    }

    static func whatsAppInviteMessage(circleName: String, code: String, lang: AppLanguage) -> String {
        let link = CircleConfig.joinDeepLinkURL(for: code).absoluteString
        return L.m(
            lang,
            en: "Assalamu'alaikum, join our private circle \"\(circleName)\" on Al-Qur'an.\n\nOpen: \(link)\nInvite code: #IMN-\(code)",
            id: "Assalamu'alaikum, yuk gabung ke halaqah \"\(circleName)\" di aplikasi Al-Qur'an.\n\nBuka: \(link)\nKode undangan: #IMN-\(code)",
            nl: "Assalamu'alaikum, doe mee met onze kring \"\(circleName)\" in Al-Qur'an.\n\nLink: \(link)\nCode: #IMN-\(code)",
            fr: "Assalamu'alaikum, rejoins notre cercle \"\(circleName)\" sur Al-Qur'an.\n\nLien : \(link)\nCode : #IMN-\(code)",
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

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let room = manager.snapshot.circle
        let code = room?.inviteCode ?? "HALAQA"
        let name = room?.name ?? "Circle"
        let count = manager.snapshot.members.count
        let maxCap = room?.maxMembers ?? CircleConfig.maxCircleMembers
        let shareMsg = FaithCircleWalletInviteCardView.whatsAppInviteMessage(circleName: name, code: code, lang: lang)

        ZStack(alignment: .top) {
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
                    .padding(.top, 8)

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
                            .buttonStyle(.plain)
                        } else {
                            ShareLink(item: shareMsg) {
                                sharePrimaryCapsule(tokens: t, lang: lang)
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
                                Image(systemName: didCopyCode ? "checkmark" : "doc.on.doc")
                                    .font(.system(size: 13, weight: .semibold))
                                Text(
                                    didCopyCode
                                        ? L.m(lang, en: "Copied #IMN-\(code)", id: "Tersalin #IMN-\(code)", nl: "Gekopieerd", fr: "Copié", de: "Kopiert", zh: "已复制", ja: "コピー完了")
                                        : L.m(lang, en: "Copy Invite Message", id: "Salin Pesan Undangan", nl: "Kopieer bericht", fr: "Copier le message", de: "Nachricht kopieren", zh: "复制邀请文案", ja: "招待文をコピー")
                                )
                                .font(.system(size: 13.5, weight: .medium))
                            }
                            .foregroundStyle(t.primaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .quranEditorialSurface(cornerRadius: 22)
                        }
                        .buttonStyle(.plain)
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

// MARK: - 3. Six-Box Invite Code Input + Minimalist Native QR Scanner Drawer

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
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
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

// MARK: - 4. Minimalist Solo-Friendly Circle Setup View (Create First + Join + Sample Companions Preview)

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
            L.m(lang, en: "Personal", id: "Pribadi", nl: "Persoonlijk", fr: "Personnel", de: "Persönlich", zh: "个人共修", ja: "パーソナル"),
            L.m(lang, en: "Family", id: "Keluarga", nl: "Familie", fr: "Famille", de: "Familie", zh: "家人", ja: "家族"),
            L.m(lang, en: "Close Friends", id: "Sahabat", nl: "Vrienden", fr: "Proches", de: "Freunde", zh: "挚友", ja: "親友")
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Main Minimalist Setup Card
            VStack(alignment: .leading, spacing: 16) {
                // Native Segmented Control (Matches HabitJourneySummaryPageView)
                HStack(spacing: 4) {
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
                                item == .create
                                    ? L.m(lang, en: "Start Circle", id: "Mulai Halaqah", nl: "Nieuwe kring", fr: "Créer", de: "Erstellen", zh: "创建空间", ja: "新しく始める")
                                    : L.m(lang, en: "Join Code", id: "Gabung Kode", nl: "Deelnemen", fr: "Rejoindre", de: "Beitreten", zh: "输入口令", ja: "コードで参加")
                            )
                            .font(.system(size: 13, weight: selected ? .semibold : .medium))
                            .foregroundStyle(selected ? tokens.primaryInk : tokens.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 34)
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
                } else {
                    joinSection
                }

                if let err = manager.lastErrorMessage {
                    Text(err)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(Color.red.opacity(0.88))
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            // No Friends Yet? Clean 1-Row Sample Companions Mode
            Button {
                QuranHaptics.selection()
                Task {
                    await manager.enterSamplePreviewMode()
                    QuranHaptics.success()
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "person.2")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(tokens.accent)
                        .frame(width: 32, height: 32)
                        .background(tokens.insetSurface, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(
                            L.m(
                                lang,
                                en: "Preview with sample members",
                                id: "Coba dengan contoh sahabat",
                                nl: "Bekijk met voorbeeldleden",
                                fr: "Essayer avec des membres exemples",
                                de: "Mit Beispielmitgliedern testen",
                                zh: "使用示例同伴体验完整功能",
                                ja: "サンプルメンバーで体験する"
                            )
                        )
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(tokens.primaryInk)

                        Text(
                            L.m(
                                lang,
                                en: "Explore rings, shared Juz, nudges & Aamiin solo anytime",
                                id: "Lihat simulasi 4 anggota aktif sebelum mengundang teman",
                                nl: "Verken alle functies direct zonder vrienden",
                                fr: "Découvrez toutes les fonctions sans attendre",
                                de: "Alle Funktionen sofort alleine ausprobieren",
                                zh: "无需等待好友，立即体验共读与长按阿敏",
                                ja: "友人を招待する前に全機能をすぐ試せます"
                            )
                        )
                        .font(.system(size: 11.5))
                        .foregroundStyle(tokens.secondaryInk)
                        .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                        .foregroundStyle(tokens.secondaryInk.opacity(0.65))
                }
                .padding(.horizontal, 15)
                .padding(.vertical, 13)
                .quranEditorialSurface(cornerRadius: 20)
                .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)
        }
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
        .quranDrawer(isPresented: $showQRScanner) {
            FaithCircleQRScannerDrawer(lang: lang, tokens: tokens) { scanned in
                inviteCode = scanned
            }
        }
    }

    private var createSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(
                L.m(
                    lang,
                    en: "Start solo for your own daily ring, Khatam & Home Screen Widget — invite up to \(CircleConfig.maxCircleMembers - 1) friends whenever you're ready.",
                    id: "Bisa dimulai sendiri dulu untuk ring harian, khatam & Widget — undang hingga \(CircleConfig.maxCircleMembers - 1) sahabat kapan saja nanti.",
                    nl: "Begin alleen voor je ring, Khatam & Widget — nodig later tot \(CircleConfig.maxCircleMembers - 1) vrienden uit.",
                    fr: "Commencez seul pour votre anneau, Khatam & Widget — invitez vos proches plus tard.",
                    de: "Starte allein für Ring, Khatam & Widget — lade später bis zu \(CircleConfig.maxCircleMembers - 1) Freunde ein.",
                    zh: "可先一人开启每日进度环、通读计划与小组件，随时再邀请至亲好友加入。",
                    ja: "まずは1人でリングやハタム、ウィジェットを始め、いつでも仲間を招待できます。"
                )
            )
            .font(.system(size: 12.5))
            .foregroundStyle(tokens.secondaryInk)
            .lineSpacing(2)

            // Quick 1-Tap Minimalist Name Chips
            HStack(spacing: 6) {
                ForEach(nameSuggestions, id: \.self) { suggestion in
                    let active = (circleName == suggestion)
                    Button {
                        QuranHaptics.selection()
                        circleName = suggestion
                    } label: {
                        Text(suggestion)
                            .font(.system(size: 12, weight: active ? .semibold : .regular))
                            .foregroundStyle(active ? tokens.accent : tokens.secondaryInk)
                            .padding(.horizontal, 11)
                            .frame(height: 28)
                            .background(
                                active ? tokens.accent.opacity(0.12) : tokens.insetSurface,
                                in: Capsule(style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Text(L.m(lang, en: "Circle", id: "Nama", nl: "Kring", fr: "Cercle", de: "Kreis", zh: "名称", ja: "名前"))
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundStyle(tokens.secondaryInk)
                        .frame(width: 64, alignment: .leading)

                    TextField(
                        L.m(lang, en: "Circle name", id: "Nama halaqah", nl: "Kringnaam", fr: "Nom du cercle", de: "Kreisname", zh: "共修圈名称", ja: "サークル名"),
                        text: $circleName
                    )
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(tokens.primaryInk)
                }
                .padding(.horizontal, 13)
                .frame(height: 44)

                Divider().overlay(tokens.hairline).padding(.leading, 13)

                HStack(spacing: 10) {
                    Text(L.m(lang, en: "You", id: "Kamu", nl: "Jij", fr: "Vous", de: "Du", zh: "称呼", ja: "表示名"))
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundStyle(tokens.secondaryInk)
                        .frame(width: 64, alignment: .leading)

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
                    Text(L.m(lang, en: "Start Circle", id: "Mulai Halaqah", nl: "Start kring", fr: "Créer le cercle", de: "Kreis starten", zh: "开启共修空间", ja: "サークルを始める"))
                        .font(.system(size: 14.5, weight: .semibold))
                }
                .foregroundStyle(tokens.primaryButtonLabel)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    circleName.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
                        ? tokens.accent
                        : tokens.accent.opacity(0.4),
                    in: Capsule(style: .continuous)
                )
            }
            .buttonStyle(.plain)
            .disabled(circleName.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 || manager.isSyncing)
        }
    }

    private var joinSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            FaithCircleSixBoxCodeInput(code: $inviteCode, tokens: tokens)

            HStack(spacing: 8) {
                Button {
                    smartPasteFromClipboard()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "doc.on.clipboard")
                            .font(.system(size: 12, weight: .medium))
                        Text(L.m(lang, en: "Paste Message", id: "Tempel Pesan", nl: "Plak bericht", fr: "Coller", de: "Einfügen", zh: "粘贴口令", ja: "貼り付け"))
                            .font(.system(size: 12.5, weight: .medium))
                    }
                    .foregroundStyle(tokens.primaryInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(tokens.insetSurface, in: Capsule(style: .continuous))
                }
                .buttonStyle(.plain)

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
                .buttonStyle(.plain)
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
                    Text(L.m(lang, en: "Join Circle", id: "Masuk Halaqah", nl: "Neem deel", fr: "Rejoindre", de: "Beitreten", zh: "加入共修圈", ja: "参加する"))
                        .font(.system(size: 14.5, weight: .semibold))
                }
                .foregroundStyle(tokens.primaryButtonLabel)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    inviteCode.count == 6 ? tokens.accent : tokens.accent.opacity(0.4),
                    in: Capsule(style: .continuous)
                )
            }
            .buttonStyle(.plain)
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
            withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                inviteCode = extracted
                pasteFeedback = "#IMN-\(extracted)"
            }
        } else {
            QuranHaptics.light()
            pasteFeedback = L.m(lang, en: "No 6-character code found.", id: "Kode 6 karakter tidak ditemukan.", nl: "Geen code gevonden.", fr: "Aucun code trouvé.", de: "Kein Code gefunden.", zh: "未找到6位口令。", ja: "コードが見つかりません。")
        }
    }
}

// MARK: - 5. Full-Page Native Circle & Privacy Settings (`SettingsSubpage.faithCirclePrivacy`)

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
                    // 1. Display Name Card
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            Text(L.m(lang, en: "Name", id: "Nama", nl: "Naam", fr: "Prénom", de: "Name", zh: "称呼", ja: "表示名"))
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

                    // 2. Privacy-First Ring Categories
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

                    // 3. Admin & Sample Preview Controls
                    VStack(spacing: 0) {
                        if let room, room.isAdmin {
                            Toggle(isOn: Binding(
                                get: { room.isLocked },
                                set: { next in
                                    QuranHaptics.selection()
                                    Task { await manager.toggleCircleLock(next) }
                                }
                            )) {
                                HStack(spacing: 12) {
                                    rowIconBadge(systemName: room.isLocked ? "lock" : "lock.open", tokens: t)
                                    Text(L.m(lang, en: "Lock New Joins", id: "Kunci Anggota Baru", nl: "Vergrendel kring", fr: "Verrouiller", de: "Sperren", zh: "暂停新成员加入", ja: "新規参加をロック"))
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
                                }
                                .padding(.horizontal, 15)
                                .frame(height: 50)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if manager.hasLiveBackendConfigured {
                                rowDivider(tokens: t)
                            }
                        }

                        if manager.hasLiveBackendConfigured {
                            Toggle(isOn: Binding(
                                get: { manager.isSampleModeActive },
                                set: { next in
                                    QuranHaptics.selection()
                                    Task {
                                        if next {
                                            await manager.enterSamplePreviewMode()
                                        } else {
                                            await manager.exitSamplePreviewMode()
                                        }
                                    }
                                }
                            )) {
                                HStack(spacing: 12) {
                                    rowIconBadge(systemName: "person.2", tokens: t)
                                    Text(L.m(lang, en: "Sample Members Preview", id: "Mode Contoh Sahabat", nl: "Voorbeeldmodus", fr: "Mode aperçu", de: "Beispielmodus", zh: "示例同伴预览模式", ja: "サンプルメンバー表示"))
                                        .font(.system(size: 14.5, weight: .medium))
                                        .foregroundStyle(t.primaryInk)
                                }
                            }
                            .tint(t.accent)
                            .padding(.horizontal, 15)
                            .frame(height: 50)
                        }
                    }
                    .quranEditorialSurface(cornerRadius: 20)

                    // 4. Leave Circle
                    if room != nil && !manager.isSampleModeActive {
                        Button(role: .destructive) {
                            QuranHaptics.light()
                            showLeaveConfirmation = true
                        } label: {
                            Text(L.m(lang, en: "Leave Circle", id: "Keluar dari Halaqah", nl: "Verlaat kring", fr: "Quitter le cercle", de: "Kreis verlassen", zh: "退出当前共修圈", ja: "サークルを退出"))
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(Color.red)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .quranEditorialSurface(cornerRadius: 20)
                        }
                        .buttonStyle(.plain)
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
                title: L.m(lang, en: "Circle & Privacy", id: "Halaqah & Privasi", nl: "Kring & Privacy", fr: "Confidentialité", de: "Kreis & Datenschutz", zh: "共修与隐私", ja: "設定とプライバシー"),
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
            L.m(lang, en: "Leave this circle?", id: "Keluar dari halaqah ini?", nl: "Kring verlaten?", fr: "Quitter ce cercle ?", de: "Kreis verlassen?", zh: "确认退出当前共修圈？", ja: "このサークルを退出しますか？"),
            isPresented: $showLeaveConfirmation,
            titleVisibility: .visible
        ) {
            Button(L.m(lang, en: "Leave Circle", id: "Keluar", nl: "Verlaat", fr: "Quitter", de: "Verlassen", zh: "退出", ja: "退出"), role: .destructive) {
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
