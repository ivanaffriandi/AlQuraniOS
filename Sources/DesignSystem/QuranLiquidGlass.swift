import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass
import CoreImage
import CoreImage.CIFilterBuiltins

// MARK: - Canonical Single-Source App Version & Build Identifier

enum QuranAppVersion {
    static var marketing: String {
        let raw = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "4.9.5" : raw
    }

    static var build: String {
        let raw = (Bundle.main.infoDictionary?["CFBundleVersion"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "54" : raw
    }

    static var prefixed: String {
        "v\(marketing)"
    }

    static var diagnosticsLine: String {
        "App: Al-Qur'an v\(marketing) (Build \(build))"
    }

    static var reportSubjectTag: String {
        "[Al-Qur'an v\(marketing)]"
    }
}

// MARK: - Viscous Liquid Spring Physics ("Liquid Kenyal" Adapted from noonios)

extension Notification.Name {
    static let quranActiveTabReselected = Notification.Name("QuranActiveTabReselected")
}

enum QuranLiquidSpring {
    /// Native iOS 26 / 27 UIKit-calibrated spring curves — fluid physical glide without synthetic wobble.
    static let viscous = Animation.snappy(duration: 0.34, extraBounce: 0.02)
    static let surahPush = Animation.snappy(duration: 0.35, extraBounce: 0.0)
    static let drawerPresent = Animation.spring(response: 0.38, dampingFraction: 0.87, blendDuration: 0.04)
    static let drawerExit = Animation.spring(response: 0.28, dampingFraction: 0.95, blendDuration: 0.02)
    static let sheetMorph = Animation.spring(response: 0.34, dampingFraction: 0.88, blendDuration: 0.04)
    static let jellyPress = Animation.interpolatingSpring(mass: 0.44, stiffness: 380, damping: 18.0)
    static let cardSquish = Animation.interpolatingSpring(mass: 0.50, stiffness: 390, damping: 21.0)
    static let morph = Animation.snappy(duration: 0.27, extraBounce: 0.03)
    /// Calibrated to match iOS 26 / 27 UITabBar's exact minimize/expand spring so floating audio chrome moves in 1:1 lockstep.
    static let chromeSync = Animation.spring(response: 0.32, dampingFraction: 0.86, blendDuration: 0.08)
    static let islandMorph = Animation.spring(duration: 0.34, bounce: 0.05)
    static let startReveal = Animation.spring(duration: 0.62, bounce: 0.0)
    static let dropletPop = Animation.spring(response: 0.32, dampingFraction: 0.72, blendDuration: 0.04)
    static let breathe = Animation.easeInOut(duration: 1.6).repeatForever(autoreverses: true)
}

enum QuranTransition {
    static var glassExpandTop: AnyTransition {
        AnyTransition(.blurReplace).combined(with: .scale(scale: 0.97, anchor: .top))
    }

    static var glassReveal: AnyTransition {
        AnyTransition(.blurReplace).combined(with: .scale(scale: 0.985))
    }

    static var glassFloatTop: AnyTransition {
        AnyTransition.opacity.combined(with: .move(edge: .top))
    }

    static var glassFloatBottom: AnyTransition {
        AnyTransition.opacity.combined(with: .move(edge: .bottom))
    }

    static var microPop: AnyTransition {
        AnyTransition(.blurReplace).combined(with: .scale(scale: 0.80))
    }

    /// Authentic native iOS directional push/slide transition when moving between Surahs.
    static func surahSlide(forwardToNextOnLeft: Bool) -> AnyTransition {
        if forwardToNextOnLeft {
            // Next surah in RTL Mushaf flow enters from leading/left, current exits toward trailing/right
            return .asymmetric(
                insertion: .move(edge: .leading).combined(with: .opacity),
                removal: .move(edge: .trailing).combined(with: .opacity)
            )
        } else {
            return .asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            )
        }
    }
}

struct QuranLiquidButtonStyle: ButtonStyle {
    var scaleIntensity: CGFloat = 1.0

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let delta = min(0.055, 0.040 * scaleIntensity)

        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(pressed ? (1.0 - delta) : 1.0)
            .opacity(pressed ? 0.88 : 1.0)
            .animation(QuranLiquidSpring.jellyPress, value: pressed)
    }
}

struct QuranElasticCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(pressed ? 0.976 : 1.0)
            .opacity(pressed ? 0.92 : 1.0)
            .animation(QuranLiquidSpring.cardSquish, value: pressed)
    }
}

// MARK: - Strict @MainActor Tactile Haptics

@MainActor
enum QuranHaptics {
    private static let lightGen = UIImpactFeedbackGenerator(style: .light)
    private static let softGen = UIImpactFeedbackGenerator(style: .soft)
    private static let mediumGen = UIImpactFeedbackGenerator(style: .medium)
    private static let rigidGen = UIImpactFeedbackGenerator(style: .rigid)
    private static let selectionGen = UISelectionFeedbackGenerator()
    private static let notifGen = UINotificationFeedbackGenerator()

    static func prepareSlider() {
        rigidGen.prepare()
        softGen.prepare()
        mediumGen.prepare()
        selectionGen.prepare()
        notifGen.prepare()
    }

    static func themeSliderDetent() {
        selectionGen.selectionChanged()
        rigidGen.impactOccurred(intensity: 0.78)
        rigidGen.prepare()
    }

    static func slideTrackTick(progress: CGFloat) {
        let clamped = min(1.0, max(0.0, progress))
        if clamped < 0.45 {
            softGen.impactOccurred(intensity: 0.46 + clamped * 0.55)
            softGen.prepare()
        } else {
            rigidGen.impactOccurred(intensity: min(0.92, 0.48 + clamped * 0.48))
            rigidGen.prepare()
        }
    }

    static func slideUnlockSuccess() {
        mediumGen.impactOccurred(intensity: 0.95)
        notifGen.notificationOccurred(.success)
    }

    static func light() {
        lightGen.impactOccurred(intensity: 0.72)
    }

    static func soft() {
        softGen.impactOccurred(intensity: 0.85)
    }

    static func selection() {
        selectionGen.selectionChanged()
    }

    static func success() {
        notifGen.notificationOccurred(.success)
    }

    static func warning() {
        notifGen.notificationOccurred(.warning)
    }
}

// MARK: - Clean Morphing Filter Pill Modifier

struct ActiveGlassPillModifier: ViewModifier {
    @Environment(\.quranTheme) private var theme
    let isActive: Bool
    let id: String
    let namespace: Namespace.ID
    var showInactiveChipFill: Bool = false

    func body(content: Content) -> some View {
        let t = theme.tokens
        content
            .background {
                if isActive {
                    Capsule(style: .continuous)
                        .fill(t.elevatedSurface)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(t.strongHairline, lineWidth: 0.85)
                        )
                        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                        .matchedGeometryEffect(id: id, in: namespace)
                } else if showInactiveChipFill {
                    Capsule(style: .continuous)
                        .fill(t.insetSurface)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(t.hairline, lineWidth: 0.65)
                        )
                } else {
                    Capsule(style: .continuous)
                        .fill(Color.primary.opacity(0.001))
                }
            }
            .contentShape(Capsule(style: .continuous))
    }
}

// MARK: - Serene Atmospheric Canvas

struct QuranLiquidCanvas: View {
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    var ignoresSafeAreaEdges: Bool = true
    var readingFocus: Bool = false

    var body: some View {
        if ignoresSafeAreaEdges {
            canvasBody.ignoresSafeArea()
        } else {
            canvasBody
        }
    }

    private var canvasBody: some View {
        let t = theme.tokens
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark

        return ZStack {
            t.canvas

            // Multi-layered atmospheric sky & paper bloom (120Hz lightweight GPU gradients)
            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height

                ZStack {
                    RadialGradient(
                        colors: [t.ambientGlow.opacity(readingFocus ? 0.48 : 1.0), Color.clear],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: max(w, h) * 0.82
                    )

                    RadialGradient(
                        colors: [t.secondaryGlow.opacity(readingFocus ? 0.35 : 0.95), Color.clear],
                        center: .bottomTrailing,
                        startRadius: 0,
                        endRadius: max(w, h) * 0.78
                    )
                }
            }
            .allowsHitTesting(false)

            // Serene Static GPU-Composited Optical Sky-to-Horizon Washes for ALL 11 Themes (0% CPU/GPU Overhead!)
            if !readingFocus {
                GeometryReader { proxy in
                    let w = proxy.size.width
                    let h = proxy.size.height
                    let skyReach = max(w, h) * 0.68

                    ZStack {
                        switch theme {
                        case .ivory:
                            RadialGradient(
                                colors: [t.ambientGlow.opacity(isDark ? 0.85 : 0.72), Color.clear],
                                center: UnitPoint(x: 0.76, y: 0.08),
                                startRadius: 8, endRadius: skyReach
                            )
                            RadialGradient(
                                colors: [t.softGold.opacity(isDark ? 0.08 : 0.065), Color.clear],
                                center: UnitPoint(x: 0.50, y: 0.94),
                                startRadius: 10, endRadius: skyReach * 0.85
                            )
                        case .madinah:
                            RadialGradient(
                                colors: [t.softGold.opacity(isDark ? 0.14 : 0.13), Color.clear],
                                center: UnitPoint(x: 0.78, y: 0.10),
                                startRadius: 10, endRadius: skyReach
                            )
                            RadialGradient(
                                colors: [t.accent.opacity(isDark ? 0.15 : 0.10), Color.clear],
                                center: UnitPoint(x: 0.24, y: 0.90),
                                startRadius: 10, endRadius: skyReach
                            )
                        case .linen:
                            RadialGradient(
                                colors: [t.accent.opacity(isDark ? 0.14 : 0.09), Color.clear],
                                center: UnitPoint(x: 0.22, y: 0.10),
                                startRadius: 10, endRadius: skyReach
                            )
                            RadialGradient(
                                colors: [t.softGold.opacity(isDark ? 0.11 : 0.085), Color.clear],
                                center: UnitPoint(x: 0.82, y: 0.88),
                                startRadius: 10, endRadius: skyReach * 0.9
                            )
                        case .ink:
                            RadialGradient(
                                colors: [(isDark ? Color.white : Color.black).opacity(isDark ? 0.05 : 0.025), Color.clear],
                                center: UnitPoint(x: 0.50, y: 0.05),
                                startRadius: 10, endRadius: skyReach * 0.85
                            )
                        case .mist:
                            RadialGradient(
                                colors: [t.accent.opacity(isDark ? 0.18 : 0.12), Color.clear],
                                center: UnitPoint(x: 0.50, y: 0.06),
                                startRadius: 12, endRadius: skyReach
                            )
                            RadialGradient(
                                colors: [Color(red: 0.42, green: 0.74, blue: 0.90).opacity(isDark ? 0.14 : 0.10), Color.clear],
                                center: UnitPoint(x: 0.72, y: 0.88),
                                startRadius: 8, endRadius: skyReach * 0.92
                            )
                        case .sage:
                            RadialGradient(
                                colors: [t.accent.opacity(isDark ? 0.18 : 0.12), Color.clear],
                                center: UnitPoint(x: 0.20, y: 0.12),
                                startRadius: 10, endRadius: skyReach
                            )
                            RadialGradient(
                                colors: [t.softGold.opacity(isDark ? 0.10 : 0.09), Color.clear],
                                center: UnitPoint(x: 0.82, y: 0.86),
                                startRadius: 10, endRadius: skyReach * 0.9
                            )
                        case .dusk:
                            RadialGradient(
                                colors: [t.accent.opacity(isDark ? 0.20 : 0.12), Color.clear],
                                center: UnitPoint(x: 0.30, y: 0.08),
                                startRadius: 12, endRadius: skyReach
                            )
                            RadialGradient(
                                colors: [Color(red: 0.92, green: 0.56, blue: 0.48).opacity(isDark ? 0.14 : 0.11), Color.clear],
                                center: UnitPoint(x: 0.76, y: 0.90),
                                startRadius: 10, endRadius: skyReach * 0.92
                            )
                        case .dune:
                            RadialGradient(
                                colors: [t.softGold.opacity(isDark ? 0.20 : 0.16), Color.clear],
                                center: UnitPoint(x: 0.80, y: 0.14),
                                startRadius: 10, endRadius: skyReach
                            )
                            RadialGradient(
                                colors: [t.accent.opacity(isDark ? 0.15 : 0.11), Color.clear],
                                center: UnitPoint(x: 0.22, y: 0.90),
                                startRadius: 10, endRadius: skyReach * 0.92
                            )
                        case .jumuah:
                            RadialGradient(
                                colors: [
                                    t.softGold.opacity(isDark ? 0.20 : 0.16),
                                    t.softGold.opacity(isDark ? 0.06 : 0.05),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.80, y: 0.09),
                                startRadius: 10,
                                endRadius: max(w, h) * 0.62
                            )
                            RadialGradient(
                                colors: [
                                    t.accent.opacity(isDark ? 0.22 : 0.15),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.16, y: 0.20),
                                startRadius: 10,
                                endRadius: skyReach
                            )
                        case .ramadan:
                            RadialGradient(
                                colors: [
                                    Color(red: 0.20, green: 0.38, blue: 0.82).opacity(isDark ? 0.22 : 0.10),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.26, y: 0.07),
                                startRadius: 12,
                                endRadius: max(w, h) * 0.65
                            )
                            RadialGradient(
                                colors: [
                                    t.softGold.opacity(isDark ? 0.22 : 0.18),
                                    t.softGold.opacity(isDark ? 0.06 : 0.04),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.70, y: 0.85),
                                startRadius: 8,
                                endRadius: max(w, h) * 0.64
                            )
                        case .eid:
                            RadialGradient(
                                colors: [
                                    t.softGold.opacity(isDark ? 0.19 : 0.15),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.52, y: 0.10),
                                startRadius: 10,
                                endRadius: max(w, h) * 0.64
                            )
                            RadialGradient(
                                colors: [
                                    t.accent.opacity(isDark ? 0.18 : 0.13),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.80, y: 0.78),
                                startRadius: 10,
                                endRadius: max(w, h) * 0.62
                            )
                        }
                    }
                }
                .allowsHitTesting(false)
            }
        }
    }
}

// MARK: - Editorial Card Surface & Feathered Horizontal Pill Track

private struct QuranEditorialSurfaceModifier: ViewModifier {
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    let cornerRadius: CGFloat
    var expandsHorizontally: Bool = true

    func body(content: Content) -> some View {
        let t = theme.tokens
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        Group {
            if expandsHorizontally {
                content.frame(maxWidth: .infinity, alignment: .leading)
            } else {
                content
            }
        }
        .background {
            shape.fill(t.elevatedSurface)
        }
        .clipShape(shape)
        .overlay(
            shape.strokeBorder(
                LinearGradient(
                    colors: [
                        isDark ? Color.white.opacity(0.14) : Color.white.opacity(0.75),
                        t.hairline
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 0.75
            )
        )
    }
}

private struct QuranHorizontalFadeSnapshot: Equatable, Sendable {
    var leadingFade: Double = 0
    var trailingFade: Double = 0

    static func quantized(_ value: Double) -> Double {
        let clamped = max(0.0, min(1.0, value))
        return (clamped * 20.0).rounded() / 20.0
    }
}

private struct QuranHorizontalEdgeFadeMask: View {
    let containerWidth: CGFloat
    let featherWidth: CGFloat
    let snapshot: QuranHorizontalFadeSnapshot

    var body: some View {
        let w = max(60.0, containerWidth)
        let f = min(0.24, Double(featherWidth / w))
        let lFade = snapshot.leadingFade
        let rFade = snapshot.trailingFade

        LinearGradient(
            stops: [
                .init(color: .black.opacity(1.0 - lFade), location: 0.0),
                .init(color: .black.opacity(1.0 - lFade * 0.62), location: f * 0.35),
                .init(color: .black, location: f),
                .init(color: .black, location: max(f + 0.01, 1.0 - f)),
                .init(color: .black.opacity(1.0 - rFade * 0.62), location: 1.0 - f * 0.35),
                .init(color: .black.opacity(1.0 - rFade), location: 1.0)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

struct QuranScrollablePillTrack<Content: View>: View {
    var bleedLeading: CGFloat = 0
    var bleedTrailing: CGFloat = 0
    var featherWidth: CGFloat = 26
    @ViewBuilder var content: () -> Content

    @State private var viewportWidth: CGFloat = 320
    @State private var fadeSnapshot = QuranHorizontalFadeSnapshot()

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            content()
                .padding(.leading, 3 + bleedLeading)
                .padding(.trailing, 3 + bleedTrailing)
                .padding(.vertical, 5)
        }
        .scrollClipDisabled(false)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { nextW in
            if abs(nextW - viewportWidth) >= 1 {
                viewportWidth = nextW
            }
        }
        .onScrollGeometryChange(for: QuranHorizontalFadeSnapshot.self) { geo in
            let offsetX = geo.contentOffset.x + geo.contentInsets.leading
            let maxOffset = max(0, geo.contentSize.width - geo.containerSize.width)
            let remaining = maxOffset - offsetX
            let ramp: CGFloat = 22.0
            let lFade = offsetX <= 1.5 ? 0.0 : Double(min(1.0, (offsetX - 1.5) / ramp))
            let rFade = remaining <= 1.5 ? 0.0 : Double(min(1.0, (remaining - 1.5) / ramp))
            return QuranHorizontalFadeSnapshot(
                leadingFade: QuranHorizontalFadeSnapshot.quantized(lFade),
                trailingFade: QuranHorizontalFadeSnapshot.quantized(rFade)
            )
        } action: { _, next in
            if fadeSnapshot != next {
                fadeSnapshot = next
            }
        }
        .mask(
            QuranHorizontalEdgeFadeMask(
                containerWidth: viewportWidth,
                featherWidth: featherWidth,
                snapshot: fadeSnapshot
            )
        )
        .padding(.leading, -bleedLeading)
        .padding(.trailing, -bleedTrailing)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, -3)
    }
}

struct QuranSegmentedPillTrack<Content: View>: View {
    @Environment(\.quranTheme) private var theme
    @ViewBuilder var content: () -> Content

    var body: some View {
        let t = theme.tokens
        HStack(spacing: 4) {
            content()
        }
        .padding(3)
        .frame(maxWidth: .infinity)
        .background(t.insetSurface)
        .compositingGroup()
        .clipShape(Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(t.hairline, lineWidth: 0.65)
        )
    }
}

struct QuranUniformGrid<Item: Identifiable, Cell: View>: View {
    let items: [Item]
    let columns: Int
    var columnSpacing: CGFloat = 10
    var rowSpacing: CGFloat = 10
    @ViewBuilder let cell: (Item) -> Cell

    var body: some View {
        let colCount = max(1, columns)
        let rowCount = items.isEmpty ? 0 : ((items.count + colCount - 1) / colCount)
        VStack(spacing: rowSpacing) {
            ForEach(0..<rowCount, id: \.self) { rowIdx in
                HStack(alignment: .top, spacing: columnSpacing) {
                    ForEach(0..<colCount, id: \.self) { colIdx in
                        let itemIdx = rowIdx * colCount + colIdx
                        if itemIdx < items.count {
                            cell(items[itemIdx])
                                .frame(maxWidth: .infinity, alignment: .topLeading)
                        } else {
                            Color.clear
                                .frame(maxWidth: .infinity, maxHeight: 1)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
        }
    }
}

struct QuranToggleRow: View {
    @Environment(\.quranTheme) private var theme
    let title: String
    let subtitle: String?
    @Binding var isOn: Bool

    @MainActor
    init(title: String, subtitle: String? = nil, isOn: Binding<Bool>) {
        self.title = title
        self.subtitle = subtitle
        self._isOn = isOn
    }

    var body: some View {
        let t = theme.tokens
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(t.accent)
                .padding(.trailing, 4)
                .fixedSize()
        }
    }
}

struct QuranSettingsMenuRow<MenuContent: View>: View {
    @Environment(\.quranTheme) private var theme
    let title: String
    var subtitle: String? = nil
    let valueText: String
    @ViewBuilder var menuContent: () -> MenuContent

    var body: some View {
        let t = theme.tokens
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                QuranHaptics.selection()
                isPickerPresented = true
            } label: {
                HStack(spacing: 5) {
                    Text(valueText)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.accent)
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(t.accent.opacity(0.85))
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(t.insetSurface.opacity(0.85), in: Capsule(style: .continuous))
            }
            .buttonStyle(.plain)
            .fixedSize(horizontal: true, vertical: false)
        }
        .quranDrawer(isPresented: $isPickerPresented) {
            QuranAutosizingSheet(prefersFullWhenRich: false) {
                QuranSheetHeader(
                    title: title,
                    subtitle: subtitle,
                    onClose: { isPickerPresented = false }
                )
            } content: {
                VStack(alignment: .leading, spacing: 6) {
                    menuContent()
                }
                .buttonStyle(QuranDrawerMenuOptionPrimitiveStyle(onPicked: {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                        isPickerPresented = false
                    }
                }))
                .padding(.horizontal, 18)
                .padding(.top, 2)
                .padding(.bottom, 12)
            }
        }
    }

    @State private var isPickerPresented: Bool = false
}

private struct QuranDrawerMenuOptionPrimitiveStyle: PrimitiveButtonStyle {
    let onPicked: () -> Void

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.trigger()
            onPicked()
        } label: {
            configuration.label
        }
        .buttonStyle(QuranDrawerMenuOptionVisualStyle())
    }
}

private struct QuranDrawerMenuOptionVisualStyle: ButtonStyle {
    @Environment(\.quranTheme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        let t = theme.tokens
        configuration.label
            .font(.system(size: 14.5, weight: .medium))
            .foregroundStyle(t.primaryInk)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                configuration.isPressed ? t.accent.opacity(0.14) : t.insetSurface.opacity(0.72),
                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(t.hairline, lineWidth: 0.75)
            )
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
    }
}

// MARK: - Native iOS 26 / 27 Liquid Glass View Extensions

extension View {
    func quranLiquidPress(intensity: CGFloat = 1.0) -> some View {
        buttonStyle(QuranLiquidButtonStyle(scaleIntensity: intensity))
    }

    func quranElasticCardPress() -> some View {
        buttonStyle(QuranElasticCardButtonStyle())
    }

    func quranNumericRoll() -> some View {
        contentTransition(.numericText())
    }

    /// Applies native iOS 26 / 27 `.glassEffect` (set `interactive: true` on `.plain` button labels for genuine elastic lensing!).
    @ViewBuilder
    func quranGlassCapsule(prominentTint: Color? = nil, interactive: Bool = false) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if let prominentTint {
                self.glassEffect(interactive ? .regular.tint(prominentTint).interactive() : .regular.tint(prominentTint), in: .capsule)
            } else {
                self.glassEffect(interactive ? .regular.interactive() : .regular, in: .capsule)
            }
        } else {
            fallbackGlassCapsule(prominentTint: prominentTint)
        }
        #else
        fallbackGlassCapsule(prominentTint: prominentTint)
        #endif
    }

    @ViewBuilder
    func quranGlassCard(cornerRadius: CGFloat = 22) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: shape)
        } else {
            fallbackGlassCard(cornerRadius: cornerRadius)
        }
        #else
        fallbackGlassCard(cornerRadius: cornerRadius)
        #endif
    }

    /// Applies native iOS 26 / 27 circular Liquid Glass (set `interactive: true` on `.plain` button labels for genuine elastic lensing!).
    @ViewBuilder
    func quranGlassOrb(interactive: Bool = false) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(interactive ? .regular.interactive() : .regular, in: .circle)
        } else {
            fallbackGlassOrb()
        }
        #else
        fallbackGlassOrb()
        #endif
    }

    @ViewBuilder
    func quranAdaptiveTabChrome() -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            self
        }
        #else
        self
        #endif
    }

    func quranEditorialSurface(cornerRadius: CGFloat = 20, expandsHorizontally: Bool = true) -> some View {
        modifier(QuranEditorialSurfaceModifier(cornerRadius: cornerRadius, expandsHorizontally: expandsHorizontally))
    }

    @ViewBuilder
    private func fallbackGlassCapsule(prominentTint: Color?) -> some View {
        self
            .background {
                ZStack {
                    Capsule().fill(.ultraThinMaterial)
                    if let prominentTint {
                        Capsule().fill(prominentTint.opacity(0.18))
                    }
                }
            }
            .overlay(
                Capsule()
                    .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.8)
            )
            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
    }

    @ViewBuilder
    private func fallbackGlassCard(cornerRadius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        self
            .background(.ultraThinMaterial, in: shape)
            .overlay(
                shape.strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.8)
            )
            .shadow(color: Color.black.opacity(0.07), radius: 14, x: 0, y: 6)
    }

    @ViewBuilder
    private func fallbackGlassOrb() -> some View {
        self
            .background(.ultraThinMaterial, in: Circle())
            .overlay(
                Circle()
                    .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.8)
            )
            .shadow(color: Color.black.opacity(0.05), radius: 7, x: 0, y: 3)
    }
}

// MARK: - Unified Minimalist Controls

struct QuranHeaderOrb: View {
    @Environment(\.quranTheme) private var theme
    let glyph: QuranGlyph
    var isActive: Bool = false
    var size: CGFloat = 40
    var iconSize: CGFloat = 16
    var accessibilityTitle: String = ""
    let action: () -> Void

    var body: some View {
        let t = theme.tokens
        Button(action: action) {
            QuranRoundedIcon(glyph: glyph, size: iconSize, weight: .medium)
                .foregroundStyle(isActive ? t.accent : t.primaryInk)
                .frame(width: size, height: size)
                .contentShape(Circle())
                .quranGlassOrb(interactive: true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityTitle.isEmpty ? "Action" : accessibilityTitle)
    }
}

struct QuranHeaderGroupButton: View {
    @Environment(\.quranTheme) private var theme
    let glyph: QuranGlyph
    var isActive: Bool = false
    var width: CGFloat = 38
    var iconSize: CGFloat = 15.5
    var accessibilityTitle: String = ""
    let action: () -> Void

    var body: some View {
        let t = theme.tokens
        Button(action: action) {
            QuranRoundedIcon(glyph: glyph, size: iconSize, weight: .medium)
                .foregroundStyle(isActive ? t.accent : t.primaryInk)
                .frame(width: width, height: 40)
                .contentShape(Rectangle())
        }
        .quranLiquidPress(intensity: 1.15)
        .accessibilityLabel(accessibilityTitle.isEmpty ? "Action" : accessibilityTitle)
    }
}

struct QuranHeaderPillGroup<Content: View>: View {
    var height: CGFloat = 40
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(spacing: 0) {
            content()
        }
        .padding(.horizontal, 4)
        .frame(height: height)
        .quranGlassCapsule(interactive: false)
    }
}

// MARK: - Animated Saved Checkmark Pill (Drops In on Note Save!)

struct QuranSavedConfirmationBadge: View {
    @Environment(\.quranTheme) private var theme
    let message: String
    @State private var pulseCheck: Bool = false

    var body: some View {
        let t = theme.tokens
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(t.accent)
                .scaleEffect(pulseCheck ? 1.0 : 0.45)
                .animation(QuranLiquidSpring.dropletPop, value: pulseCheck)

            Text(message)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(t.primaryInk)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .quranGlassCapsule()
        .shadow(color: Color.black.opacity(0.10), radius: 14, x: 0, y: 5)
        .onAppear {
            pulseCheck = true
        }
    }
}

@MainActor
func quranDismissKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

// MARK: - Shared Native iOS 26 / 27 Liquid Glass Slide-to-Continue Control

struct QuranLiquidSlideControl: View {
    let title: String
    var trackTint: Color? = nil
    var labelColor: Color
    var shimmerColor: Color
    var knobFill: Color
    var knobIconColor: Color
    var progressFill: Color
    var maxWidth: CGFloat = 296
    var trackHeight: CGFloat = 56
    let onUnlocked: () -> Void

    private let inset: CGFloat = 4
    private var thumbSize: CGFloat { trackHeight - inset * 2 }

    @State private var dragX: CGFloat = 0
    @State private var isDragging: Bool = false
    @State private var didComplete: Bool = false
    @State private var passedMidpoint: Bool = false
    @State private var lastHapticNotch: Int = 0

    var body: some View {
        GeometryReader { geo in
            let maxTravel = max(1, geo.size.width - thumbSize - inset * 2)
            let clampedX = didComplete ? maxTravel : min(maxTravel, max(0, dragX))
            let progress = min(1.0, max(0.0, clampedX / maxTravel))

            ZStack(alignment: .leading) {
                // 1. Native iOS 26 Interactive Liquid Glass Capsule Track
                Capsule(style: .continuous)
                    .fill(Color.clear)
                    .quranGlassCapsule(prominentTint: trackTint, interactive: true)

                // 2. Viscous Liquid Progress Trail Following Thumb
                if clampedX > 2 {
                    Capsule(style: .continuous)
                        .fill(progressFill)
                        .frame(width: thumbSize + inset * 2 + clampedX, height: trackHeight)
                }

                // 3. Classic Native iOS Shimmer Prompt Label
                TimelineView(.animation(paused: didComplete || isDragging)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let shimmerPos = CGFloat((t * 0.36).truncatingRemainder(dividingBy: 1.7)) - 0.35

                    Text(title)
                        .id(title)
                        .font(.system(size: 14.5, weight: .semibold))
                        .tracking(-0.1)
                        .foregroundStyle(labelColor)
                        .overlay {
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: max(0, min(1, shimmerPos - 0.20))),
                                    .init(color: shimmerColor, location: max(0, min(1, shimmerPos))),
                                    .init(color: .clear, location: max(0, min(1, shimmerPos + 0.20)))
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            .mask {
                                Text(title)
                                    .font(.system(size: 14.5, weight: .semibold))
                                    .tracking(-0.1)
                            }
                        }
                        .padding(.leading, thumbSize * 0.48)
                        .frame(maxWidth: .infinity)
                        .opacity(max(0, 1.0 - progress * 1.75))
                }
                .allowsHitTesting(false)

                // 4. Tactile Liquid Glass / Luminous Circular Knob
                ZStack {
                    Circle()
                        .fill(knobFill)
                        .shadow(color: Color.black.opacity(0.20), radius: 7, x: 0, y: 2)
                        .overlay(
                            Circle()
                                .strokeBorder(Color.white.opacity(0.32), lineWidth: 0.7)
                        )

                    Image(systemName: didComplete ? "checkmark" : "arrow.right")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(knobIconColor)
                        .contentTransition(.symbolEffect(.replace))
                }
                .frame(width: thumbSize, height: thumbSize)
                .scaleEffect(isDragging ? 0.96 : 1.0)
                .animation(QuranLiquidSpring.jellyPress, value: isDragging)
                .contentShape(Circle())
                .offset(x: inset + clampedX)
                .gesture(
                    DragGesture(minimumDistance: 2)
                        .onChanged { value in
                            guard !didComplete else { return }
                            if !isDragging {
                                isDragging = true
                                QuranHaptics.prepareSlider()
                                QuranHaptics.slideTrackTick(progress: 0.16)
                            }
                            let nextX = min(maxTravel, max(0, value.translation.width))
                            dragX = nextX

                            let nextPct = nextX / maxTravel
                            let notch = min(11, max(0, Int((nextPct * 12.0).rounded())))
                            if notch != lastHapticNotch {
                                lastHapticNotch = notch
                                if notch > 0 {
                                    QuranHaptics.slideTrackTick(progress: nextPct)
                                }
                            }

                            if nextPct >= 0.50 && !passedMidpoint {
                                passedMidpoint = true
                            } else if nextPct < 0.45 && passedMidpoint {
                                passedMidpoint = false
                            }

                            if nextPct >= 0.89 {
                                completeSlide(maxTravel: maxTravel)
                            }
                        }
                        .onEnded { value in
                            guard !didComplete else { return }
                            isDragging = false
                            let projected = value.predictedEndTranslation.width
                            let currentPct = dragX / maxTravel
                            if currentPct >= 0.76 || (currentPct >= 0.52 && projected >= maxTravel * 0.92) {
                                completeSlide(maxTravel: maxTravel)
                            } else {
                                passedMidpoint = false
                                lastHapticNotch = 0
                                QuranHaptics.soft()
                                withAnimation(QuranLiquidSpring.islandMorph) {
                                    dragX = 0
                                }
                            }
                        }
                )
            }
        }
        .frame(maxWidth: maxWidth)
        .frame(height: trackHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            completeSlide(maxTravel: maxWidth - thumbSize - inset * 2)
        }
    }

    private func completeSlide(maxTravel: CGFloat) {
        guard !didComplete else { return }
        didComplete = true
        isDragging = false
        QuranHaptics.slideUnlockSuccess()
        withAnimation(.spring(duration: 0.26, bounce: 0.0)) {
            dragX = maxTravel
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            onUnlocked()
        }
    }
}

struct QuranPrimaryPill: View {
    @Environment(\.quranTheme) private var theme
    let title: String
    var glyph: QuranGlyph? = nil
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        let t = theme.tokens
        Button(action: action) {
            HStack(spacing: 6) {
                if let glyph {
                    QuranRoundedIcon(glyph: glyph, size: 12.5, weight: .semibold)
                }
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(t.primaryButtonLabel)
            .padding(.horizontal, 17)
            .frame(height: 40)
            .background(t.primaryButtonFill, in: Capsule(style: .continuous))
            .contentShape(Capsule(style: .continuous))
        }
        .quranLiquidPress(intensity: 0.9)
        .fixedSize(horizontal: true, vertical: false)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.38 : 1.0)
    }
}

struct QuranSecondaryPill: View {
    @Environment(\.quranTheme) private var theme
    let title: String
    var glyph: QuranGlyph? = nil
    var isActive: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        let t = theme.tokens
        Button(action: action) {
            HStack(spacing: 6) {
                if let glyph {
                    QuranRoundedIcon(glyph: glyph, size: 12.5, weight: .medium)
                }
                Text(title)
                    .font(.system(size: 13.5, weight: isActive ? .semibold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isActive ? t.primaryButtonLabel : t.primaryInk)
            .padding(.horizontal, 16)
            .frame(height: 40)
            .background(
                isActive ? t.primaryButtonFill : t.insetSurface,
                in: Capsule(style: .continuous)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(isActive ? Color.clear : t.hairline, lineWidth: 0.8)
            )
            .contentShape(Capsule(style: .continuous))
        }
        .quranLiquidPress(intensity: 0.9)
        .fixedSize(horizontal: true, vertical: false)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.38 : 1.0)
    }
}

struct QuranMicroPill: View {
    @Environment(\.quranTheme) private var theme
    let title: String
    var glyph: QuranGlyph? = nil
    var isProminent: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        let t = theme.tokens
        Button(action: action) {
            HStack(spacing: 5) {
                if let glyph {
                    QuranRoundedIcon(glyph: glyph, size: 11.5, weight: .medium)
                }
                Text(title)
                    .font(.system(size: 12.5, weight: isProminent ? .semibold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isProminent ? t.primaryInk : t.secondaryInk)
            .padding(.horizontal, 13)
            .frame(height: 32)
            .background(
                isProminent ? t.accent.opacity(0.14) : t.insetSurface,
                in: Capsule(style: .continuous)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(isProminent ? t.accent.opacity(0.40) : t.hairline, lineWidth: 0.8)
            )
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .quranLiquidPress(intensity: 0.9)
        .fixedSize(horizontal: true, vertical: false)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.38 : 1.0)
    }
}

// MARK: - Handle-Free Minimalist Sheet Header

struct QuranSheetHeader<Trailing: View>: View {
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDrawerController) private var drawerController
    let title: String
    var subtitle: String? = nil
    let onClose: () -> Void
    @ViewBuilder var trailing: () -> Trailing

    init(
        title: String,
        subtitle: String? = nil,
        onClose: @escaping () -> Void,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.onClose = onClose
        self.trailing = trailing
    }

    var body: some View {
        let t = theme.tokens
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .tracking(-0.25)
                .foregroundStyle(t.primaryInk)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                .background(Color.primary.opacity(0.001))
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 10, coordinateSpace: .global)
                        .onChanged { value in
                            drawerController?.onHeaderDragChanged?(value.translation.height)
                        }
                        .onEnded { value in
                            drawerController?.onHeaderDragEnded?(
                                value.translation.height,
                                value.predictedEndTranslation.height
                            )
                        }
                )

            trailing()
                .fixedSize(horizontal: true, vertical: false)

            Button {
                QuranHaptics.light()
                if let drawerController {
                    drawerController.requestClose()
                } else {
                    onClose()
                }
            } label: {
                QuranRoundedIcon(glyph: .closeCross, size: 11.5, strokeWidth: 1.9)
                    .foregroundStyle(t.primaryInk.opacity(0.76))
                    .frame(width: 30, height: 30)
                    .background(t.subtleFill, in: Circle())
                    .frame(width: 42, height: 42)
                    .contentShape(Rectangle())
            }
            .quranLiquidPress(intensity: 1.08)
            .padding(.trailing, -6)
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }
}

extension QuranSheetHeader where Trailing == EmptyView {
    init(
        title: String,
        subtitle: String? = nil,
        onClose: @escaping () -> Void
    ) {
        self.init(title: title, subtitle: subtitle, onClose: onClose) {
            EmptyView()
        }
    }
}

// MARK: - Single-Layer Symmetrical Floating Concentric Drawer Engine

@MainActor
final class QuranDrawerDismissController: ObservableObject, @unchecked Sendable {
    @Published var isPresentedVisually: Bool = false
    @Published var isClosingVisually: Bool = false
    @Published var activeTheme: QuranAppTheme
    @Published var activeAppearance: AppearanceMode
    var pendingExitVelocity: Double = 0
    var requestClose: () -> Void = {}
    var onHeaderDragChanged: ((CGFloat) -> Void)?
    var onHeaderDragEnded: ((CGFloat, CGFloat) -> Void)?

    init(activeTheme: QuranAppTheme = .ivory, activeAppearance: AppearanceMode = .system) {
        self.activeTheme = activeTheme
        self.activeAppearance = activeAppearance
    }

    func animateIn() {
        guard !isPresentedVisually && !isClosingVisually else { return }
        withAnimation(QuranLiquidSpring.drawerPresent) {
            isPresentedVisually = true
        }
    }

    func animateOut(initialVelocity: Double? = nil) {
        guard isPresentedVisually && !isClosingVisually else { return }
        isClosingVisually = true
        let vel = max(pendingExitVelocity, initialVelocity ?? 0)
        pendingExitVelocity = 0
        let anim: Animation = vel > 0.5
            ? .interpolatingSpring(stiffness: 360, damping: 33, initialVelocity: min(14.0, vel))
            : QuranLiquidSpring.drawerExit
        withAnimation(anim) {
            isPresentedVisually = false
        }
    }
}

private struct QuranDrawerControllerKey: EnvironmentKey {
    static let defaultValue: QuranDrawerDismissController? = nil
}

struct QuranDismissAction: Sendable {
    private let handler: (@MainActor @Sendable () -> Void)?

    init(handler: (@MainActor @Sendable () -> Void)? = nil) {
        self.handler = handler
    }

    @MainActor
    func callAsFunction() {
        handler?()
    }
}

private struct QuranDismissActionKey: EnvironmentKey {
    static let defaultValue: QuranDismissAction = QuranDismissAction()
}

extension EnvironmentValues {
    var quranDrawerController: QuranDrawerDismissController? {
        get { self[QuranDrawerControllerKey.self] }
        set { self[QuranDrawerControllerKey.self] = newValue }
    }

    var quranDismiss: QuranDismissAction {
        get { self[QuranDismissActionKey.self] }
        set { self[QuranDismissActionKey.self] = newValue }
    }
}

struct QuranAutosizingSheet<Header: View, Content: View>: View {
    @Environment(\.quranDrawerController) private var envController
    @StateObject private var standaloneController = QuranDrawerDismissController()

    let prefersFullWhenRich: Bool
    let header: () -> Header
    let content: () -> Content

    @MainActor
    init(
        prefersFullWhenRich: Bool = false,
        @ViewBuilder header: @escaping () -> Header,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.prefersFullWhenRich = prefersFullWhenRich
        self.header = header
        self.content = content
    }

    var body: some View {
        QuranObservedAutosizingSheetBody(
            controller: envController ?? standaloneController,
            isStandalone: envController == nil,
            prefersFullWhenRich: prefersFullWhenRich,
            header: header,
            content: content
        )
    }
}

private struct QuranDrawerScrollSnapshot: Equatable, Sendable {
    var isScrolledFromTop: Bool = false
    var hasMoreBelow: Bool = false
    var pastExpandThreshold: Bool = false
    var pullDownBand: Int = 0
}

private struct QuranObservedAutosizingSheetBody<Header: View, Content: View>: View {
    @ObservedObject var controller: QuranDrawerDismissController
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.dismiss) private var fallbackDismiss

    let isStandalone: Bool
    let prefersFullWhenRich: Bool
    let header: () -> Header
    let content: () -> Content

    @State private var headerHeight: CGFloat = 62
    @State private var bodyHeight: CGFloat = 0
    @State private var dragOffset: CGFloat = 0
    @State private var isExpandedToFull: Bool
    @State private var didTriggerOpen: Bool = false
    @State private var frozenCloseHeight: CGFloat? = nil
    @State private var frozenCloseGap: CGFloat? = nil
    @State private var scrollPhase: ScrollPhase = .idle
    @State private var scrollSnapshot = QuranDrawerScrollSnapshot()
    @State private var lastDetentChangeDate: Date = .distantPast

    init(
        controller: QuranDrawerDismissController,
        isStandalone: Bool,
        prefersFullWhenRich: Bool,
        header: @escaping () -> Header,
        content: @escaping () -> Content
    ) {
        self.controller = controller
        self.isStandalone = isStandalone
        self.prefersFullWhenRich = prefersFullWhenRich
        self.header = header
        self.content = content
        self._isExpandedToFull = State(initialValue: prefersFullWhenRich)
    }

    var body: some View {
        let isVisuallyOpen = controller.isPresentedVisually
        let isClosing = controller.isClosingVisually
        let t = theme.tokens
        let isDarkPalette = (appearance.preferredColorScheme ?? systemColorScheme) == .dark
        let screenBounds = QuranDeviceMetrics.screenBounds
        let outerGap = QuranDeviceMetrics.drawerOuterGap
        let cardRadius = QuranDeviceMetrics.drawerCornerRadius
        let topClearance = QuranDeviceMetrics.topSafeInset + 44.0
        let bottomViewportInset: CGFloat = max(18, round(cardRadius * 0.38))
        let cardShape = RoundedRectangle(cornerRadius: cardRadius, style: .continuous)

        GeometryReader { screenGeo in
            let isKeyboardUp = !isClosing && ((screenBounds.height - screenGeo.size.height) > 70)
            let computedBottomGap: CGFloat = isKeyboardUp ? 6.0 : outerGap
            let bottomGap: CGFloat = isClosing ? (frozenCloseGap ?? computedBottomGap) : computedBottomGap
            let rawAvailableW = max(260, screenGeo.size.width - outerGap * 2)
            let cardWidth = QuranDeviceMetrics.isWideCanvas(for: screenGeo.size.width)
                ? min(QuranDeviceMetrics.floatingDrawerMaxWidth, rawAvailableW)
                : rawAvailableW
            let maxCardHeight = max(220, floor(screenGeo.size.height - topClearance - bottomGap))
            let halfDetentHeight = min(maxCardHeight, max(372, floor(screenGeo.size.height * 0.62)))
            let naturalAutoFitCeiling = floor(maxCardHeight * 0.80)

            let fullTargetHeight: CGFloat = {
                if bodyHeight > 1 {
                    return min(maxCardHeight, max(184, ceil(headerHeight + bodyHeight + bottomViewportInset + 2)))
                }
                return prefersFullWhenRich ? maxCardHeight : halfDetentHeight
            }()

            // Auto-fit compact & medium drawers (up to 80% screen height) to their exact content size without clipping!
            let canExpandToFull = (!isKeyboardUp) && (fullTargetHeight > naturalAutoFitCeiling) && (fullTargetHeight > halfDetentHeight + 24)
            let baseCardHeight: CGFloat = {
                if let frozenCloseHeight, isClosing { return frozenCloseHeight }
                if isKeyboardUp { return fullTargetHeight }
                if canExpandToFull && !isExpandedToFull { return halfDetentHeight }
                return fullTargetHeight
            }()

            let dragGeometry: (height: CGFloat, offsetY: CGFloat) = {
                if canExpandToFull && !isExpandedToFull {
                    if dragOffset < 0 {
                        let room = max(0, fullTargetHeight - halfDetentHeight)
                        let grow = min(room, -dragOffset)
                        let extra = max(0, -dragOffset - room)
                        return (halfDetentHeight + grow, -pow(extra, 0.66))
                    }
                    return (halfDetentHeight, dragOffset)
                } else if canExpandToFull && isExpandedToFull {
                    if dragOffset > 0 {
                        let room = max(0, fullTargetHeight - halfDetentHeight)
                        let shrink = min(room, dragOffset)
                        let extra = max(0, dragOffset - room)
                        return (fullTargetHeight - shrink, extra)
                    }
                    return (fullTargetHeight, -pow(abs(dragOffset), 0.66))
                } else {
                    if dragOffset >= 0 { return (baseCardHeight, dragOffset) }
                    return (baseCardHeight, -pow(abs(dragOffset), 0.66))
                }
            }()

            let liveCardHeight = dragGeometry.height
            let liveTranslationY = dragGeometry.offsetY
            let dismissDragProgress = min(1.0, max(0.0, liveTranslationY / max(200, baseCardHeight * 0.70)))
            let baseScrimAlpha = isDarkPalette ? 0.54 : 0.28

            ZStack(alignment: .bottom) {
                Color.black
                    .opacity(isVisuallyOpen ? baseScrimAlpha * (1.0 - dismissDragProgress * 0.85) : 0.0)
                    .animation(
                        isVisuallyOpen ? QuranLiquidSpring.drawerPresent : QuranLiquidSpring.drawerExit,
                        value: isVisuallyOpen
                    )
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                // Dedicated full-screen tap catcher behind the card so tapping anywhere outside ALWAYS closes reliably.
                Button {
                    triggerClose()
                } label: {
                    Color.clear
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .ignoresSafeArea()
                .accessibilityLabel("Dismiss")
                .allowsHitTesting(isVisuallyOpen)

                VStack(spacing: 0) {
                    VStack(spacing: 0) {
                        Capsule(style: .continuous)
                            .fill(dragOffset != 0 ? t.accent.opacity(0.85) : t.strongHairline.opacity(0.78))
                            .frame(width: dragOffset != 0 ? 42 : 36, height: 4.5)
                            .padding(.top, 9)
                            .animation(QuranLiquidSpring.morph, value: dragOffset != 0)

                        header()
                    }
                    .frame(width: cardWidth)
                    .contentShape(Rectangle())
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 5, coordinateSpace: .global)
                            .onChanged { val in
                                controller.onHeaderDragChanged?(val.translation.height)
                            }
                            .onEnded { val in
                                controller.onHeaderDragEnded?(
                                    val.translation.height,
                                    val.predictedEndTranslation.height
                                )
                            }
                    )
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { nextH in
                        if nextH > 0 && abs(nextH - headerHeight) >= 1 {
                            headerHeight = nextH
                        }
                    }

                    Rectangle()
                        .fill(t.hairline)
                        .frame(width: cardWidth, height: 0.65)
                        .opacity(scrollSnapshot.isScrolledFromTop ? 1.0 : 0.0)
                        .animation(.easeInOut(duration: 0.16), value: scrollSnapshot.isScrolledFromTop)

                    ScrollView(showsIndicators: false) {
                        content()
                            .padding(.top, 4)
                            .padding(.bottom, 16)
                            .frame(width: cardWidth, alignment: .leading)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { nextBodyH in
                                guard !controller.isClosingVisually else { return }
                                if nextBodyH > 1 && abs(nextBodyH - bodyHeight) >= 1.5 {
                                    let isFirstMeasure = (bodyHeight == 0)
                                    let skip = (isFirstMeasure || scrollPhase != .idle)
                                    withAnimation(skip ? nil : QuranLiquidSpring.sheetMorph) {
                                        bodyHeight = nextBodyH
                                    }
                                    if isFirstMeasure && !didTriggerOpen {
                                        didTriggerOpen = true
                                        DispatchQueue.main.async {
                                            controller.animateIn()
                                        }
                                    }
                                }
                            }
                    }
                    .scrollClipDisabled(false)
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollDismissesKeyboard(.interactively)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: scrollSnapshot.isScrolledFromTop ? .clear : .black, location: 0.0),
                                .init(color: .black, location: 0.028),
                                .init(color: .black, location: 0.955),
                                .init(color: scrollSnapshot.hasMoreBelow ? .clear : .black, location: 1.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .padding(.bottom, bottomViewportInset)
                    .onScrollPhaseChange { _, newPhase in
                        scrollPhase = newPhase
                    }
                    .onScrollGeometryChange(for: QuranDrawerScrollSnapshot.self) { geo in
                        let offsetY = geo.contentOffset.y + geo.contentInsets.top
                        let maxOffset = max(0, geo.contentSize.height - geo.containerSize.height)
                        let remaining = maxOffset - offsetY
                        let band: Int = offsetY < -76 ? 2 : (offsetY < -64 ? 1 : 0)
                        return QuranDrawerScrollSnapshot(
                            isScrolledFromTop: offsetY > 3,
                            hasMoreBelow: remaining > 5,
                            pastExpandThreshold: offsetY > 10,
                            pullDownBand: band
                        )
                    } action: { _, snap in
                        if scrollSnapshot != snap {
                            scrollSnapshot = snap
                        }
                        let now = Date()
                        guard now.timeIntervalSince(lastDetentChangeDate) > 0.38 else { return }
                        let moving = (scrollPhase == .interacting || scrollPhase == .decelerating || scrollPhase == .tracking)
                        if canExpandToFull && !isExpandedToFull && snap.pastExpandThreshold && moving {
                            lastDetentChangeDate = now
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.drawerPresent) {
                                isExpandedToFull = true
                            }
                        } else if scrollPhase == .interacting {
                            if canExpandToFull && isExpandedToFull && snap.pullDownBand >= 1 {
                                lastDetentChangeDate = now
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.drawerPresent) {
                                    isExpandedToFull = false
                                }
                            } else if !isExpandedToFull && snap.pullDownBand >= 2 {
                                lastDetentChangeDate = now
                                QuranHaptics.light()
                                triggerClose()
                            }
                        }
                    }
                }
                .frame(width: cardWidth, height: liveCardHeight, alignment: .top)
                .animation(QuranLiquidSpring.islandMorph, value: bodyHeight)
                .animation(QuranLiquidSpring.sheetMorph, value: isKeyboardUp)
                .background {
                    // Genuine Translucent iOS 26 / 27 Liquid Glass Drawer Surface (Lets Chromatic Lensing Refract Live Content Behind!)
                    ZStack {
                        cardShape
                            .fill(t.elevatedSurface.opacity(isDarkPalette ? 0.36 : 0.44))
                        LinearGradient(
                            colors: [
                                isDarkPalette ? Color.white.opacity(0.09) : Color.white.opacity(0.36),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .center
                        )
                        // Swallow unhandled taps inside the card so they never leak to the backdrop dismiss button.
                        Color.clear
                            .contentShape(cardShape)
                            .onTapGesture {}
                    }
                    .clipShape(cardShape)
                }
                .clipShape(cardShape)
                .contentShape(cardShape)
                .quranGlassCard(cornerRadius: cardRadius)
                .overlay(
                    cardShape
                        .strokeBorder(
                            LinearGradient(
                                stops: [
                                    .init(color: isDarkPalette ? Color.white.opacity(0.42) : Color.white.opacity(0.96), location: 0.0),
                                    .init(color: isDarkPalette ? Color.white.opacity(0.18) : Color.white.opacity(0.50), location: 0.28),
                                    .init(color: t.strongHairline.opacity(0.85), location: 1.0)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1.0
                        )
                )
                .shadow(
                    color: Color.black.opacity(isDarkPalette ? 0.44 : 0.16),
                    radius: 28,
                    x: 0,
                    y: 12
                )
                .padding(.horizontal, outerGap)
                .padding(.bottom, bottomGap)
                .scaleEffect(
                    isVisuallyOpen ? (1.0 - dismissDragProgress * 0.014) : 0.955,
                    anchor: .bottom
                )
                .offset(y: isVisuallyOpen ? liveTranslationY : (liveCardHeight + bottomGap + 36))
            }
            .frame(width: screenGeo.size.width, height: screenGeo.size.height, alignment: .bottom)
            .onAppear {
                wireHeaderDragCallbacks(
                    canExpandToFull: canExpandToFull,
                    halfHeight: halfDetentHeight,
                    fullHeight: fullTargetHeight,
                    baseHeight: baseCardHeight
                )
            }
            .onChange(of: bodyHeight) { _, _ in
                wireHeaderDragCallbacks(
                    canExpandToFull: canExpandToFull,
                    halfHeight: halfDetentHeight,
                    fullHeight: fullTargetHeight,
                    baseHeight: baseCardHeight
                )
            }
            .onChange(of: isExpandedToFull) { _, _ in
                wireHeaderDragCallbacks(
                    canExpandToFull: canExpandToFull,
                    halfHeight: halfDetentHeight,
                    fullHeight: fullTargetHeight,
                    baseHeight: baseCardHeight
                )
            }
            .onChange(of: prefersFullWhenRich) { _, nextPrefersFull in
                withAnimation(QuranLiquidSpring.sheetMorph) {
                    isExpandedToFull = nextPrefersFull
                }
            }
            .onChange(of: controller.isClosingVisually) { _, closing in
                if closing {
                    frozenCloseHeight = liveCardHeight
                    frozenCloseGap = bottomGap
                }
            }
        }
        .ignoresSafeArea(.container)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.035) {
                if !didTriggerOpen {
                    didTriggerOpen = true
                    controller.animateIn()
                }
            }
        }
    }

    private func wireHeaderDragCallbacks(
        canExpandToFull: Bool,
        halfHeight: CGFloat,
        fullHeight: CGFloat,
        baseHeight: CGFloat
    ) {
        controller.onHeaderDragChanged = { dy in
            dragOffset = dy
        }
        controller.onHeaderDragEnded = { dy, projected in
            let flickVelocity = min(14.0, max(-14.0, (projected - dy) / 240.0))
            let flickSpring = Animation.interpolatingSpring(stiffness: 380, damping: 31, initialVelocity: flickVelocity)
            if canExpandToFull && !isExpandedToFull {
                if dy < -34 || projected < -95 {
                    QuranHaptics.selection()
                    lastDetentChangeDate = Date()
                    withAnimation(flickSpring) {
                        isExpandedToFull = true
                        dragOffset = 0
                    }
                } else if dy > min(96, baseHeight * 0.24) || projected > 220 {
                    QuranHaptics.light()
                    triggerClose(initialVelocity: max(0, flickVelocity))
                } else {
                    withAnimation(flickSpring) { dragOffset = 0 }
                }
            } else if canExpandToFull && isExpandedToFull {
                let collapseSpan = max(80, fullHeight - halfHeight)
                if dy > collapseSpan + 85 || projected > collapseSpan + 240 {
                    QuranHaptics.light()
                    triggerClose(initialVelocity: max(0, flickVelocity))
                } else if dy > 44 || projected > 135 {
                    QuranHaptics.selection()
                    lastDetentChangeDate = Date()
                    withAnimation(flickSpring) {
                        isExpandedToFull = false
                        dragOffset = 0
                    }
                } else {
                    withAnimation(flickSpring) { dragOffset = 0 }
                }
            } else {
                if dy > min(96, baseHeight * 0.25) || projected > 215 {
                    QuranHaptics.light()
                    triggerClose(initialVelocity: max(0, flickVelocity))
                } else {
                    withAnimation(flickSpring) { dragOffset = 0 }
                }
            }
        }
    }

    private func triggerClose(initialVelocity: Double = 0) {
        controller.pendingExitVelocity = initialVelocity
        if !isStandalone {
            controller.requestClose()
        } else {
            controller.animateOut(initialVelocity: initialVelocity)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                fallbackDismiss()
            }
        }
    }
}

// MARK: - Transparent Over-FullScreen UIKit Host

@MainActor
private protocol QuranAnyClosingDrawerController: AnyObject {
    var isClosingDrawer: Bool { get }
    func beginAnimatedClose(completion: (() -> Void)?)
}

@MainActor
private final class QuranDrawerHostingController<Root: View>: UIHostingController<Root>, QuranAnyClosingDrawerController {
    var isClosingDrawer: Bool = false
    private var didResetBinding: Bool = false
    var statusBarStyleOverride: UIStatusBarStyle = .default {
        didSet {
            if oldValue != statusBarStyleOverride {
                setNeedsStatusBarAppearanceUpdate()
            }
        }
    }
    var onBeginCloseAnimation: (() -> Void)?
    var onBindingReset: (() -> Void)?
    private var pendingCloseCompletions: [() -> Void] = []

    override var preferredStatusBarStyle: UIStatusBarStyle {
        statusBarStyleOverride
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isBeingDismissed || presentingViewController == nil {
            fireBindingResetOnce()
        }
    }

    override func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
        if let childDrawer = presentedViewController as? QuranAnyClosingDrawerController {
            childDrawer.beginAnimatedClose(completion: completion)
            return
        }
        if presentedViewController != nil {
            super.dismiss(animated: flag, completion: completion)
            return
        }
        beginAnimatedClose(completion: completion)
    }

    func beginAnimatedClose(completion: (() -> Void)? = nil) {
        if let completion {
            pendingCloseCompletions.append(completion)
        }
        guard !isClosingDrawer else { return }
        isClosingDrawer = true
        view.isUserInteractionEnabled = false
        view.endEditing(true)
        onBeginCloseAnimation?()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.29) { [weak self] in
            self?.finishSuperDismiss()
        }
    }

    private func fireBindingResetOnce() {
        guard !didResetBinding else { return }
        didResetBinding = true
        onBindingReset?()
    }

    private func finishSuperDismiss() {
        let callbacks = pendingCloseCompletions
        pendingCloseCompletions.removeAll()
        if presentingViewController != nil {
            super.dismiss(animated: false) { [weak self] in
                self?.fireBindingResetOnce()
                callbacks.forEach { $0() }
            }
        } else {
            fireBindingResetOnce()
            callbacks.forEach { $0() }
        }
    }
}

private struct QuranHostedDrawerRoot<Content: View>: View {
    @ObservedObject var controller: QuranDrawerDismissController
    let content: Content

    var body: some View {
        let closeAction = QuranDismissAction { [weak controller] in
            controller?.requestClose()
        }
        content
            .environment(\.quranDrawerController, controller)
            .environment(\.quranDismiss, closeAction)
            .quranThemeRoot(controller.activeTheme, appearance: controller.activeAppearance)
    }
}

private struct QuranDrawerItemPresenter<Item: Identifiable, DrawerContent: View>: UIViewControllerRepresentable {
    @Binding var item: Item?
    let theme: QuranAppTheme
    let appearance: AppearanceMode
    let content: (Item) -> DrawerContent

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIViewController(context: Context) -> UIViewController {
        let vc = UIViewController()
        vc.view.backgroundColor = .clear
        vc.view.isUserInteractionEnabled = false
        return vc
    }

    func updateUIViewController(_ anchorVC: UIViewController, context: Context) {
        let coordinator = context.coordinator
        coordinator.latestBindingReset = {
            if self.item != nil { self.item = nil }
        }

        let resolvedStatusBar: UIStatusBarStyle = {
            guard let scheme = appearance.preferredColorScheme else { return .default }
            return scheme == .dark ? .lightContent : .darkContent
        }()
        let targetInterfaceStyle = appearance.uiInterfaceStyle

        if let activeItem = item {
            if let existing = coordinator.presentedHost,
               !existing.isClosingDrawer,
               existing.presentingViewController != nil,
               let ctrl = coordinator.dismissController {
                existing.statusBarStyleOverride = resolvedStatusBar
                if existing.overrideUserInterfaceStyle != targetInterfaceStyle {
                    existing.overrideUserInterfaceStyle = targetInterfaceStyle
                }
                if ctrl.activeTheme != theme {
                    ctrl.activeTheme = theme
                }
                if ctrl.activeAppearance != appearance {
                    ctrl.activeAppearance = appearance
                }
                let nextID = AnyHashable(activeItem.id)
                if coordinator.presentedItemID != nextID {
                    coordinator.presentedItemID = nextID
                    existing.rootView = QuranHostedDrawerRoot(controller: ctrl, content: content(activeItem))
                }
                return
            }

            presentDrawer(
                from: anchorVC,
                activeItem: activeItem,
                statusBar: resolvedStatusBar,
                interfaceStyle: targetInterfaceStyle,
                coordinator: coordinator
            )
        } else if let existing = coordinator.presentedHost, !existing.isClosingDrawer {
            existing.beginAnimatedClose(completion: nil)
        }
    }

    static func dismantleUIViewController(_ uiViewController: UIViewController, coordinator: Coordinator) {
        if let existing = coordinator.presentedHost,
           !existing.isClosingDrawer,
           existing.presentingViewController != nil {
            existing.beginAnimatedClose(completion: nil)
        }
    }

    @MainActor
    private func presentDrawer(
        from anchorVC: UIViewController,
        activeItem: Item,
        statusBar: UIStatusBarStyle,
        interfaceStyle: UIUserInterfaceStyle,
        coordinator: Coordinator
    ) {
        guard !coordinator.isPendingWindowAttach else { return }
        guard anchorVC.view.window != nil else {
            coordinator.isPendingWindowAttach = true
            DispatchQueue.main.async {
                coordinator.isPendingWindowAttach = false
                if let current = self.item {
                    self.presentDrawer(
                        from: anchorVC,
                        activeItem: current,
                        statusBar: statusBar,
                        interfaceStyle: interfaceStyle,
                        coordinator: coordinator
                    )
                }
            }
            return
        }

        var top: UIViewController = anchorVC
        while let next = top.presentedViewController {
            if next.isBeingDismissed {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    if let current = self.item {
                        self.presentDrawer(
                            from: anchorVC,
                            activeItem: current,
                            statusBar: statusBar,
                            interfaceStyle: interfaceStyle,
                            coordinator: coordinator
                        )
                    }
                }
                return
            }
            if let closing = next as? QuranAnyClosingDrawerController, closing.isClosingDrawer {
                closing.beginAnimatedClose {
                    if let current = self.item {
                        self.presentDrawer(
                            from: anchorVC,
                            activeItem: current,
                            statusBar: statusBar,
                            interfaceStyle: interfaceStyle,
                            coordinator: coordinator
                        )
                    }
                }
                return
            }
            top = next
        }

        let ctrl = QuranDrawerDismissController(activeTheme: theme, activeAppearance: appearance)
        let root = QuranHostedDrawerRoot(controller: ctrl, content: content(activeItem))
        let host = QuranDrawerHostingController(rootView: root)
        host.modalPresentationStyle = .overFullScreen
        host.overrideUserInterfaceStyle = interfaceStyle
        host.statusBarStyleOverride = statusBar

        ctrl.requestClose = { [weak host] in host?.beginAnimatedClose(completion: nil) }
        var didNotifyDrawerClosed = false
        let notifyDrawerClosedOnce = {
            guard !didNotifyDrawerClosed else { return }
            didNotifyDrawerClosed = true
            QuranChromeOrchestrator.shared.drawerWillClose()
        }
        host.onBeginCloseAnimation = { [weak ctrl] in
            notifyDrawerClosedOnce()
            ctrl?.animateOut()
        }
        host.onBindingReset = { [weak coordinator] in
            notifyDrawerClosedOnce()
            coordinator?.presentedItemID = nil
            coordinator?.latestBindingReset?()
        }

        coordinator.presentedItemID = AnyHashable(activeItem.id)
        coordinator.dismissController = ctrl
        coordinator.presentedHost = host
        QuranChromeOrchestrator.shared.drawerDidOpen()
        top.present(host, animated: false)
    }

    @MainActor
    final class Coordinator {
        weak var presentedHost: QuranDrawerHostingController<QuranHostedDrawerRoot<DrawerContent>>?
        var dismissController: QuranDrawerDismissController?
        var presentedItemID: AnyHashable?
        var latestBindingReset: (() -> Void)?
        var isPendingWindowAttach: Bool = false
    }
}

private struct QuranBoolDrawerItem: Identifiable {
    let id: String = "presented"
}

private struct QuranItemDrawerModifier<Item: Identifiable, DrawerContent: View>: ViewModifier {
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Binding var item: Item?
    @ViewBuilder let drawerContent: (Item) -> DrawerContent

    func body(content: Content) -> some View {
        content
            .background(
                QuranDrawerItemPresenter(item: $item, theme: theme, appearance: appearance, content: drawerContent)
                    .frame(width: 0, height: 0)
            )
    }
}

extension View {
    func quranDrawer<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        modifier(QuranItemDrawerModifier(item: item, drawerContent: content))
    }

    func quranDrawer<Content: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        let mapped = Binding<QuranBoolDrawerItem?>(
            get: { isPresented.wrappedValue ? QuranBoolDrawerItem() : nil },
            set: { next in
                if next == nil && isPresented.wrappedValue {
                    isPresented.wrappedValue = false
                }
            }
        )
        return modifier(QuranItemDrawerModifier(item: mapped) { _ in content() })
    }

    func quranStatusBarScrollBlur(extraHeight: CGFloat = 2) -> some View {
        modifier(QuranStatusBarScrollBlurModifier(extraHeight: extraHeight))
    }

    /// Dynamically expands bottom scroll clearance whenever the global Smart Liquid Glass Audio Dock or feedback notice is active so no card, button, or control is ever covered.
    func quranSmartBottomClearance(hasNavbar: Bool, extra: CGFloat = 0) -> some View {
        modifier(QuranSmartBottomClearanceModifier(hasNavbar: hasNavbar, extra: extra))
    }

    /// Re-enables native iOS interactive left-edge swipe-to-go-back and smoothly hides the floating Liquid Glass tab bar when pushed.
    func quranEnableNativeSwipeBack() -> some View {
        background(QuranPushedSubscreenCoordinator().frame(width: 0, height: 0))
    }

    /// Smoothly reveals the floating Liquid Glass tab bar with native spring motion when returning to a root tab screen.
    func quranRootTabBarVisibility() -> some View {
        background(QuranRootTabBarVisibilityCoordinator().frame(width: 0, height: 0))
    }

    /// Universal adaptive content column: full-bleed on all iPhones (SE/mini..Pro Max & folded iPhone Duo), centered readable column on iPad & unfolded iPhone Duo!
    func quranAdaptiveCanvasColumn(maxWidth: CGFloat = QuranDeviceMetrics.readableColumnMaxWidth) -> some View {
        self
            .frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }
}

// MARK: - Liquid Tab Bar Show/Hide & Native Interactive Edge-Swipe Back Coordinators

@MainActor
final class QuranChromeOrchestrator: ObservableObject {
    static let shared = QuranChromeOrchestrator()

    @Published private(set) var isTabBarHidden: Bool = (UIDevice.current.userInterfaceIdiom == .pad)
    @Published private(set) var isTabBarMinimized: Bool = false
    @Published private(set) var minimizedLeadingEdgeInset: CGFloat = 20
    @Published private(set) var minimizedLeadingMaxX: CGFloat = 74
    @Published private(set) var minimizedBottomFromScreenEdge: CGFloat = 20
    @Published private(set) var minimizedBarHeight: CGFloat = 49
    @Published private(set) var expandedClearanceFromBottom: CGFloat = 81
    @Published private(set) var isKeyboardVisible: Bool = false
    @Published private(set) var activeDrawerCount: Int = 0

    private weak var tabBarController: UITabBarController?
    private var displayLink: CADisplayLink?
    private var displayLinkProxy: DisplayLinkTargetProxy?
    private var touchWakeRecognizer: ChromeTouchWakeRecognizer?
    private var cachedMinimizedMetrics: (leadInset: CGFloat, maxX: CGFloat, bottom: CGFloat, height: CGFloat)?
    private var scrollDirectionAccum: CGFloat = 0
    private var scrollPredictionLockUntil: CFTimeInterval = 0
    private var rearmScrollDownTask: Task<Void, Never>? = nil
    private var settleDeadline: CFTimeInterval = 0
    private var unchangedTicks: Int = 0
    private var lastSampleTime: CFTimeInterval = 0
    private var lastWakeSignalTime: CFTimeInterval = 0
    private var keyboardShowObserver: NSObjectProtocol?
    private var keyboardHideObserver: NSObjectProtocol?
    private var orientationObserver: NSObjectProtocol?

    private final class DisplayLinkTargetProxy {
        var onTick: (() -> Void)?
        @objc func handleTick() {
            onTick?()
        }
    }

    /// Passive zero-interference window touch monitor that wakes `CADisplayLink` at `t = 0ms` (before the first scroll pixel!), auto-pausing to `0%` CPU after finger-up deceleration.
    private final class ChromeTouchWakeRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {
        var onWake: ((CFTimeInterval) -> Void)?
        var onTouchBegan: (() -> Void)?

        init(onWake: @escaping (CFTimeInterval) -> Void, onTouchBegan: (() -> Void)? = nil) {
            self.onWake = onWake
            self.onTouchBegan = onTouchBegan
            super.init(target: nil, action: nil)
            cancelsTouchesInView = false
            delaysTouchesBegan = false
            delaysTouchesEnded = false
            requiresExclusiveTouchType = false
            delegate = self
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesBegan(touches, with: event)
            onTouchBegan?()
            onWake?(1.8)
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesMoved(touches, with: event)
            onWake?(1.8)
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesEnded(touches, with: event)
            onWake?(2.4)
            state = .failed
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesCancelled(touches, with: event)
            onWake?(1.6)
            state = .failed
        }

        override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool {
            false
        }

        override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool {
            false
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }

    private init() {
        let rawBottom = QuranDeviceMetrics.rawBottomInset
        let navBottom = rawBottom > 0 ? max(16, rawBottom - 14) : 0
        let navHeight: CGFloat = rawBottom > 0 ? 57 : 49
        self.minimizedBottomFromScreenEdge = rawBottom > 0 ? max(16, rawBottom - 14) : 12
        self.expandedClearanceFromBottom = navBottom + navHeight + 8

        keyboardShowObserver = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillShowNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, !self.isKeyboardVisible else { return }
                withAnimation(QuranLiquidSpring.islandMorph) {
                    self.isKeyboardVisible = true
                }
            }
        }

        keyboardHideObserver = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillHideNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isKeyboardVisible else { return }
                withAnimation(QuranLiquidSpring.islandMorph) {
                    self.isKeyboardVisible = false
                }
            }
        }

        orientationObserver = NotificationCenter.default.addObserver(
            forName: UIDevice.orientationDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.wakeSampler(for: 0.85)
            }
        }
    }

    func drawerDidOpen() {
        withAnimation(QuranLiquidSpring.islandMorph) {
            activeDrawerCount += 1
        }
    }

    func drawerWillClose() {
        withAnimation(QuranLiquidSpring.islandMorph) {
            activeDrawerCount = max(0, activeDrawerCount - 1)
        }
    }

    func attachTabBarController(_ tbc: UITabBarController) {
        if tabBarController !== tbc {
            tabBarController = tbc
        }
        installTouchWakeRecognizerIfNeeded(on: tbc)
        // Defer geometry sampling to the next MainActor turn so @Published state is never mutated mid-viewWillAppear!
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.wakeSampler(for: 0.85)
            self.sampleTabBarGeometry()
        }
    }

    private func installTouchWakeRecognizerIfNeeded(on tbc: UITabBarController) {
        guard let hostView = tbc.view else { return }
        if let existing = touchWakeRecognizer, existing.view === hostView {
            return
        }
        if let old = touchWakeRecognizer, let oldView = old.view {
            oldView.removeGestureRecognizer(old)
        }
        let recognizer = ChromeTouchWakeRecognizer(
            onWake: { [weak self] duration in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.wakeSampler(for: duration)
                    _ = self.sampleTabBarGeometry()
                }
            },
            onTouchBegan: { [weak self] in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    if !self.isTabBarMinimized {
                        self.armScrollDownMinimizeIfExpanded()
                    }
                }
            }
        )
        hostView.addGestureRecognizer(recognizer)
        touchWakeRecognizer = recognizer
    }

    private func armScrollDownMinimizeIfExpanded() {
        guard !isTabBarMinimized else { return }
        rearmScrollDownTask?.cancel()
        rearmScrollDownTask = nil
        #if compiler(>=6.2)
        if #available(iOS 26.0, *), let tbc = tabBarController {
            if tbc.tabBarMinimizeBehavior != .onScrollDown {
                tbc.tabBarMinimizeBehavior = .onScrollDown
            }
        }
        #endif
    }

    private func commandNativeTabBarExpand() {
        rearmScrollDownTask?.cancel()
        #if compiler(>=6.2)
        if #available(iOS 26.0, *), let tbc = tabBarController {
            if tbc.tabBarMinimizeBehavior != .never {
                tbc.tabBarMinimizeBehavior = .never
            }
            rearmScrollDownTask = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 420_000_000)
                guard !Task.isCancelled, let self, !self.isTabBarMinimized else { return }
                self.armScrollDownMinimizeIfExpanded()
            }
        }
        #endif
    }

    func notifyScrollOrTabActivity() {
        wakeSampler(for: 1.4)
        _ = sampleTabBarGeometry()
    }

    /// Drives `isTabBarMinimized` on **Frame 0 (`0.0ms`)** from the exact same `UIScrollView` offset delta that triggers iOS 26 / 27 `.tabBarMinimizeBehavior(.onScrollDown)`!
    func handleRootVerticalScroll(oldY: CGFloat, newY: CGFloat, scrollableRange: CGFloat) {
        wakeSampler(for: 1.4)
        guard !isTabBarHidden, UIDevice.current.userInterfaceIdiom != .pad else {
            _ = sampleTabBarGeometry()
            return
        }

        let dy = newY - oldY
        if abs(dy) < 0.4 { return }

        // Reset accumulator on scroll direction reversal
        if (dy > 0 && scrollDirectionAccum < 0) || (dy < 0 && scrollDirectionAccum > 0) {
            scrollDirectionAccum = 0
        }
        scrollDirectionAccum += dy

        if dy > 0 && !isTabBarMinimized {
            armScrollDownMinimizeIfExpanded()
        }

        let rawBottom = QuranDeviceMetrics.rawBottomInset
        let fallbackBottom = rawBottom > 0 ? max(16, rawBottom - 14) : 12

        if newY <= 8 {
            // Reached top of scroll view -> force native UITabBar expansion & lift audio dock together
            scrollDirectionAccum = 0
            if isTabBarMinimized {
                commandNativeTabBarExpand()
                scrollPredictionLockUntil = CACurrentMediaTime() + 0.44
                withAnimation(QuranLiquidSpring.chromeSync) {
                    isTabBarMinimized = false
                }
            }
        } else if scrollDirectionAccum >= 5.0 && newY > 14 && scrollableRange > 32 {
            // Downward scroll -> collapse audio dock into compact inline Apple Music trio in exact lockstep with UITabBar!
            scrollDirectionAccum = 0
            if !isTabBarMinimized {
                scrollPredictionLockUntil = CACurrentMediaTime() + 0.44
                let metrics = cachedMinimizedMetrics ?? (leadInset: 20, maxX: 74, bottom: fallbackBottom, height: 49)
                withAnimation(QuranLiquidSpring.chromeSync) {
                    isTabBarMinimized = true
                    minimizedLeadingEdgeInset = metrics.leadInset
                    minimizedLeadingMaxX = metrics.maxX
                    minimizedBottomFromScreenEdge = metrics.bottom
                    minimizedBarHeight = metrics.height
                }
            }
        } else if scrollDirectionAccum <= -16.0 {
            // Deliberate upward scroll -> force native UITabBar expansion & lift audio pillbar above it in unison!
            scrollDirectionAccum = 0
            if isTabBarMinimized {
                commandNativeTabBarExpand()
                scrollPredictionLockUntil = CACurrentMediaTime() + 0.44
                withAnimation(QuranLiquidSpring.chromeSync) {
                    isTabBarMinimized = false
                }
            }
        }

        _ = sampleTabBarGeometry()
    }

    /// Instant Frame-0 lift whenever the user taps the minimized bottom-left `UITabBar` orb directly to expand it!
    func handleMinimizedTabBarTapped() {
        scrollDirectionAccum = 0
        scrollPredictionLockUntil = CACurrentMediaTime() + 0.44
        wakeSampler(for: 1.1)
        commandNativeTabBarExpand()
        if isTabBarMinimized {
            withAnimation(QuranLiquidSpring.chromeSync) {
                isTabBarMinimized = false
            }
        }
    }

    func refreshNow() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.wakeSampler(for: 0.60)
            self.sampleTabBarGeometry()
        }
    }

    func setTabBarHidden(_ hidden: Bool, animated: Bool) {
        if UIDevice.current.userInterfaceIdiom == .pad && !hidden {
            refreshNow()
            return
        }
        if isTabBarHidden != hidden {
            if animated {
                withAnimation(QuranLiquidSpring.chromeSync) {
                    isTabBarHidden = hidden
                }
            } else {
                isTabBarHidden = hidden
            }
        }
        wakeSampler(for: 0.75)
    }

    /// Wakes the passive read-only geometry sampler ONLY during active scroll / tab / orientation transitions, auto-pausing to 0.0% CPU once settled!
    func wakeSampler(for duration: CFTimeInterval = 0.65) {
        let now = CACurrentMediaTime()
        settleDeadline = max(settleDeadline, now + duration)
        unchangedTicks = 0
        ensureDisplayLinkCreated()
        if displayLink?.isPaused == true {
            displayLink?.isPaused = false
        }
    }

    private func ensureDisplayLinkCreated() {
        guard displayLink == nil else { return }
        let proxy = DisplayLinkTargetProxy()
        proxy.onTick = { [weak self] in
            MainActor.assumeIsolated {
                self?.handleDisplayLinkTick()
            }
        }
        let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkTargetProxy.handleTick))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.isPaused = true
        link.add(to: .main, forMode: .common)
        displayLinkProxy = proxy
        displayLink = link
    }

    private func handleDisplayLinkTick() {
        let now = CACurrentMediaTime()
        lastSampleTime = now
        let didChange = sampleTabBarGeometry()
        if didChange {
            unchangedTicks = 0
        } else {
            unchangedTicks += 1
        }
        if now >= settleDeadline && unchangedTicks >= 20 {
            displayLink?.isPaused = true
        }
    }

    /// Frame-0 Minimize/Expand Detector:
    /// - When UIKit launches a running `CAAnimation` (`layer.speed > 0.01`), UIKit immediately commits the final destination to the **model layer** at `t = 0.000s`! Reading the model layer triggers `GlobalSmartAudioDockOverlay` on **Frame 0 (`0ms` lag)** in exact lockstep with `UITabBar`.
    /// - When UIKit scrubs an interactive paused `UIViewPropertyAnimator` (`layer.speed <= 0.01`), tight asymmetric directional hysteresis (`84%` on shrink / `26%` on expand) triggers on the very first perceptible frame (`< 16ms`).
    private func detectLiveTabBarMinimizedState(_ tabBar: UITabBar, currentlyMinimized: Bool) -> Bool {
        let barW = tabBar.bounds.width
        guard barW > 180 else { return currentlyMinimized }

        var modelPlatterWidths: [CGFloat] = []
        var modelTabCentersX: [CGFloat] = []
        var presPlatterWidths: [CGFloat] = []
        var presTabCentersX: [CGFloat] = []
        var presTabAlphas: [CGFloat] = []
        var hasRunningLayerAnim = false
        var hasPausedScrubAnim = false

        func walk(_ view: UIView, depth: Int, modelAlphaIn: CGFloat, presAlphaIn: CGFloat) {
            guard depth <= 5, !view.isHidden else { return }

            if let keys = view.layer.animationKeys(), !keys.isEmpty {
                if view.layer.speed > 0.01 {
                    hasRunningLayerAnim = true
                } else {
                    hasPausedScrubAnim = true
                }
            }

            let mAlpha = modelAlphaIn * view.alpha
            let pres = view.layer.presentation()
            let pLocalAlpha = CGFloat(pres?.opacity ?? Float(view.layer.opacity))
            let pAlpha = presAlphaIn * pLocalAlpha

            if mAlpha <= 0.05 && pAlpha <= 0.05 { return }

            let mRect: CGRect = {
                if let sv = view.superview {
                    return sv.convert(view.frame, to: tabBar)
                }
                return view.convert(view.bounds, to: tabBar)
            }()

            let pRect: CGRect = {
                if let sv = view.superview {
                    let pFrame = pres?.frame ?? view.frame
                    return sv.convert(pFrame, to: tabBar)
                }
                let pBounds = pres?.bounds ?? view.bounds
                return view.convert(pBounds, to: tabBar)
            }()

            // Exclude full-bleed transparent UITabBar container wrappers (width > barW - 10) so only the real floating glass platter is measured!
            if depth >= 1 && depth <= 3 {
                if mAlpha > 0.22 && mRect.height >= 34 && mRect.height <= 74 && mRect.width >= 38 && mRect.width <= barW - 10 {
                    modelPlatterWidths.append(mRect.width)
                }
                if pAlpha > 0.22 && pRect.height >= 34 && pRect.height <= 74 && pRect.width >= 38 && pRect.width <= barW - 10 {
                    presPlatterWidths.append(pRect.width)
                }
            }

            let cls = NSStringFromClass(type(of: view))
            let isTabItem = (view is UIControl || cls.contains("TabBarButton") || cls.contains("TabButton") || cls.contains("TabItem"))
            if isTabItem && mRect.width >= 22 && mRect.width <= barW * 0.45 && mRect.height >= 20 {
                if mAlpha > 0.25 {
                    modelTabCentersX.append(mRect.midX)
                }
                if pAlpha > 0.08 {
                    presTabAlphas.append(pAlpha)
                    if pAlpha > 0.22 {
                        presTabCentersX.append(pRect.midX)
                    }
                }
                return
            }

            for sub in view.subviews {
                walk(sub, depth: depth + 1, modelAlphaIn: mAlpha, presAlphaIn: pAlpha)
            }
        }

        walk(tabBar, depth: 0, modelAlphaIn: 1.0, presAlphaIn: 1.0)

        let modelIsMinimized: Bool = {
            if let widest = modelPlatterWidths.max() {
                if widest < barW * 0.52 { return true }
                if modelTabCentersX.count >= 2,
                   let minX = modelTabCentersX.min(),
                   let maxX = modelTabCentersX.max() {
                    return (maxX - minX) < barW * 0.35
                }
                return modelTabCentersX.count <= 1 && widest < barW * 0.62
            }
            if let minX = modelTabCentersX.min(),
               let maxX = modelTabCentersX.max(),
               modelTabCentersX.count >= 2 {
                return (maxX - minX) < barW * 0.36
            }
            return modelTabCentersX.count <= 1
        }()

        // Case 1: Live running UIKit spring animation or settled state -> Model layer ALREADY holds the exact destination on Frame 0 (0.0ms lag)!
        if hasRunningLayerAnim || !hasPausedScrubAnim {
            return modelIsMinimized
        }

        // Case 2: Interactive paused UIViewPropertyAnimator scrub -> Trigger on the very first perceptible delta in presentation()!
        let widestPres = presPlatterWidths.max()
        let presSpan: CGFloat = {
            guard presTabCentersX.count >= 2,
                  let minX = presTabCentersX.min(),
                  let maxX = presTabCentersX.max() else { return 0 }
            return maxX - minX
        }()

        if !currentlyMinimized {
            // Currently expanded: trigger minimize immediately as soon as platter begins shrinking (< 84% barW) or non-selected tabs start fading (< 0.91)!
            if let w = widestPres, w < barW * 0.84 {
                return true
            }
            let fadingTabCount = presTabAlphas.filter { $0 < 0.91 }.count
            if fadingTabCount >= 1 && (presTabAlphas.count <= 1 || presSpan < barW * 0.64) {
                return true
            }
            if presTabAlphas.filter({ $0 > 0.88 }).count <= 1 {
                return true
            }
            return false
        } else {
            // Currently minimized: trigger expand immediately as soon as platter begins growing (> 26% barW) or secondary tabs begin appearing (> 0.12)!
            if let w = widestPres, w > barW * 0.26 {
                return false
            }
            if presTabAlphas.filter({ $0 > 0.12 }).count >= 2 && presSpan > barW * 0.18 {
                return false
            }
            return true
        }
    }

    @discardableResult
    private func sampleTabBarGeometry() -> Bool {
        guard let tbc = tabBarController else { return false }
        let tabBar = tbc.tabBar
        var controllerHidden = false
        if #available(iOS 18.0, *) {
            controllerHidden = tbc.isTabBarHidden
        }
        let hiddenNow: Bool = {
            if controllerHidden || tabBar.isHidden || tabBar.alpha < 0.05 { return true }
            guard let win = tabBar.window else { return true }
            let barRectInWin = tabBar.convert(tabBar.bounds, to: win)
            return barRectInWin.maxY < win.bounds.height * 0.5
                || barRectInWin.minY >= win.bounds.height - 6
                || barRectInWin.maxX <= 6
                || barRectInWin.minX >= win.bounds.width - 6
        }()

        if hiddenNow {
            if !isTabBarHidden {
                withAnimation(QuranLiquidSpring.chromeSync) {
                    isTabBarHidden = true
                }
                return true
            }
            return false
        }

        var mutated = false
        if isTabBarHidden {
            mutated = true
            withAnimation(QuranLiquidSpring.chromeSync) {
                isTabBarHidden = false
            }
        }

        guard let win = tabBar.window else { return mutated }
        let barW = tabBar.bounds.width
        let winH = win.bounds.height
        guard barW > 180, winH > 220 else { return mutated }

        let now = CACurrentMediaTime()
        let detectedMinimized = detectLiveTabBarMinimizedState(tabBar, currentlyMinimized: isTabBarMinimized)
        // While UIKit's UITabBar morph is mid-flight after a Frame-0 scroll/tap trigger, keep our locked target state so mid-animation wrapper frames never bounce it back!
        let minimized = (now < scrollPredictionLockUntil) ? isTabBarMinimized : detectedMinimized

        var candidatePlatters: [CGRect] = []
        var floatingInsetPlatters: [CGRect] = []
        var tabItemRects: [CGRect] = []
        var leftmostSingleOrbMaxX: CGFloat? = nil
        var hasAnyLayerAnim = false

        func inspect(_ view: UIView, depth: Int) {
            guard depth <= 5, !view.isHidden, view.alpha > 0.14 else { return }
            if let keys = view.layer.animationKeys(), !keys.isEmpty {
                hasAnyLayerAnim = true
            }
            let rectInWin = view.convert(view.bounds, to: win)
            if depth >= 1,
               rectInWin.height >= 36 && rectInWin.height <= 72,
               rectInWin.width >= 36,
               rectInWin.maxY <= winH + 4,
               rectInWin.minY >= winH - 124 {
                candidatePlatters.append(rectInWin)
                if rectInWin.minX >= 8,
                   rectInWin.maxX <= barW - 8,
                   rectInWin.height >= 42 && rectInWin.height <= 65,
                   rectInWin.maxY <= winH + 2,
                   rectInWin.minY >= winH - 110 {
                    floatingInsetPlatters.append(rectInWin)
                }
            }
            let cls = NSStringFromClass(type(of: view))
            let isTabItem = (view is UIControl || cls.contains("TabBarButton") || cls.contains("TabButton") || cls.contains("TabItem"))
            if isTabItem,
               rectInWin.width >= 20 && rectInWin.width <= barW * 0.45,
               rectInWin.height >= 20 && rectInWin.height <= 64,
               rectInWin.minY >= winH - 115,
               rectInWin.maxY <= winH + 2 {
                tabItemRects.append(rectInWin)
                // Strictly match ONLY the first/leftmost collapsed tab slot (never Tab 1 at x ≈ 108..186pt!)
                if rectInWin.minX <= 36 && rectInWin.maxX <= 102 {
                    leftmostSingleOrbMaxX = max(leftmostSingleOrbMaxX ?? 0, rectInWin.maxX)
                }
            }
            for sub in view.subviews {
                inspect(sub, depth: depth + 1)
            }
        }
        inspect(tabBar, depth: 0)

        let rawBottom = QuranDeviceMetrics.rawBottomInset
        let fallbackBottom = rawBottom > 0 ? max(16, rawBottom - 14) : 12

        if minimized {
            let canMeasureSettledOrb = !hasAnyLayerAnim && now >= scrollPredictionLockUntil
            let leftPlatter = canMeasureSettledOrb
                ? candidatePlatters
                    .filter {
                        $0.minX >= 6 && $0.minX <= 38
                        && $0.height >= 40 && $0.height <= 62
                        && $0.width >= 44 && $0.width <= min(86, $0.height * 1.38)
                    }
                    .max(by: { ($0.width * $0.height) < ($1.width * $1.height) })
                : nil

            let nextLeadInset: CGFloat
            let nextMaxX: CGFloat
            let nextBottom: CGFloat
            let nextHeight: CGFloat

            if let platter = leftPlatter {
                nextLeadInset = min(28, max(14, round(platter.minX)))
                nextMaxX = min(88, max(66, round(platter.maxX)))
                nextBottom = min(34, max(12, round(winH - platter.maxY)))
                nextHeight = min(54, max(44, round(platter.height)))
                cachedMinimizedMetrics = (nextLeadInset, nextMaxX, nextBottom, nextHeight)
            } else if let cached = cachedMinimizedMetrics {
                nextLeadInset = cached.leadInset
                nextMaxX = cached.maxX
                nextBottom = cached.bottom
                nextHeight = cached.height
            } else {
                nextLeadInset = 20
                nextMaxX = min(86, max(70, round((leftmostSingleOrbMaxX ?? 66) + 8)))
                nextBottom = fallbackBottom
                nextHeight = 49
            }

            if !isTabBarMinimized {
                mutated = true
                withAnimation(QuranLiquidSpring.chromeSync) {
                    isTabBarMinimized = true
                    minimizedLeadingEdgeInset = nextLeadInset
                    minimizedLeadingMaxX = nextMaxX
                    minimizedBottomFromScreenEdge = nextBottom
                    minimizedBarHeight = nextHeight
                }
            } else if canMeasureSettledOrb && (
                        abs(nextLeadInset - minimizedLeadingEdgeInset) >= 2.0
                        || abs(nextMaxX - minimizedLeadingMaxX) >= 2.0
                        || abs(nextBottom - minimizedBottomFromScreenEdge) >= 2.0
                        || abs(nextHeight - minimizedBarHeight) >= 2.0
                      ) {
                mutated = true
                withAnimation(QuranLiquidSpring.chromeSync) {
                    minimizedLeadingEdgeInset = nextLeadInset
                    minimizedLeadingMaxX = nextMaxX
                    minimizedBottomFromScreenEdge = nextBottom
                    minimizedBarHeight = nextHeight
                }
            }
        } else {
            let tabItemsMinY = tabItemRects.map(\.minY).min()
            let baseWide = floatingInsetPlatters
                .filter { $0.width >= barW * 0.46 && $0.height >= 44 && $0.height <= 64 }
            let tightFloatingPlatter: CGRect? = {
                if let minItemY = tabItemsMinY {
                    return baseWide
                        .filter { $0.minY >= minItemY - 11 && $0.minY <= minItemY + 3 }
                        .min(by: { $0.minY < $1.minY })
                }
                return baseWide.min(by: { $0.minY < $1.minY })
            }()

            let visibleTopY: CGFloat
            if let tight = tightFloatingPlatter {
                visibleTopY = tight.minY
            } else if let minItemY = tabItemsMinY {
                visibleTopY = minItemY - 5
            } else {
                let navBottom = rawBottom > 0 ? max(16, rawBottom - 14) : 0
                let navHeight: CGFloat = rawBottom > 0 ? 57 : 49
                visibleTopY = winH - (navBottom + navHeight)
            }

            let nextClearance = min(102, max(56, round(winH - visibleTopY + 8)))

            if isTabBarMinimized {
                mutated = true
                withAnimation(QuranLiquidSpring.chromeSync) {
                    isTabBarMinimized = false
                    expandedClearanceFromBottom = nextClearance
                }
            } else if abs(nextClearance - expandedClearanceFromBottom) >= 2.0 {
                mutated = true
                withAnimation(QuranLiquidSpring.chromeSync) {
                    expandedClearanceFromBottom = nextClearance
                }
            }
        }
        return mutated
    }
}

enum QuranTabBarAnimator {
    @MainActor
    static func setHidden(_ hidden: Bool, from vc: UIViewController, animated: Bool) {
        guard let tbc = vc.tabBarController else { return }
        applyHidden(hidden, on: tbc, animated: animated)
    }

    @MainActor
    static func forceRevealActiveTabBar(animated: Bool = true) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        for scene in scenes {
            for window in scene.windows where window.isKeyWindow || !window.isHidden {
                if let tbc = findTabBarController(from: window.rootViewController) {
                    applyHidden(false, on: tbc, animated: animated)
                }
            }
        }
    }

    @MainActor
    private static func findTabBarController(from root: UIViewController?) -> UITabBarController? {
        guard let root else { return nil }
        if let tbc = root as? UITabBarController { return tbc }
        for child in root.children {
            if let found = findTabBarController(from: child) {
                return found
            }
        }
        return nil
    }

    @MainActor
    private static func applyHidden(_ hidden: Bool, on tbc: UITabBarController, animated: Bool) {
        if #available(iOS 18.0, *) {
            guard tbc.isTabBarHidden != hidden else {
                QuranChromeOrchestrator.shared.setTabBarHidden(hidden, animated: animated)
                if !hidden { QuranChromeOrchestrator.shared.refreshNow() }
                return
            }
            tbc.setTabBarHidden(hidden, animated: animated)
        } else {
            tbc.tabBar.isHidden = hidden
        }
        QuranChromeOrchestrator.shared.setTabBarHidden(hidden, animated: animated)
        if !hidden {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                QuranChromeOrchestrator.shared.refreshNow()
            }
        }
    }
}

private var quranNavPopProxyAssocKey: UInt8 = 0
private var quranTabReselectProxyAssocKey: UInt8 = 0
private var quranTabBarTapObserverAssocKey: UInt8 = 0

enum QuranTabReselectBroadcaster {
    private static var lastBroadcastUptime: TimeInterval = 0
    fileprivate static var wasExpandedOnLastTouchDown: Bool = true
    fileprivate static var lastTouchDownUptime: TimeInterval = 0

    /// Measures whether `UITabBar` is currently expanded (showing all tabs) vs minimized (single collapsed bottom-left orb on scroll down).
    /// Reads live CoreAnimation `presentation()` opacity & bounds so minimize/expand transitions are detected on Frame 1 (`< 16ms`)!
    fileprivate static func isTabBarCurrentlyExpanded(_ tabBar: UITabBar) -> Bool {
        let barW = tabBar.bounds.width
        guard barW > 180 else { return false }

        var itemCentersX: [CGFloat] = []
        var platterWidths: [CGFloat] = []

        func collectLiveState(in view: UIView, depth: Int, inheritedAlpha: CGFloat) {
            guard depth <= 5, !view.isHidden else { return }
            let pres = view.layer.presentation()
            let localAlpha = CGFloat(pres?.opacity ?? Float(view.layer.opacity))
            let effectiveAlpha = inheritedAlpha * localAlpha
            guard effectiveAlpha > 0.58 else { return }

            let liveBounds = pres?.bounds ?? view.bounds
            let rect: CGRect
            if let superview = view.superview {
                let liveFrame = pres?.frame ?? view.frame
                rect = superview.convert(liveFrame, to: tabBar)
            } else {
                rect = view.convert(liveBounds, to: tabBar)
            }

            if depth >= 1 && depth <= 3 && rect.height >= 28 && rect.height <= 74 && rect.width >= 38 && rect.width <= barW - 10 {
                platterWidths.append(rect.width)
            }

            let cls = NSStringFromClass(type(of: view))
            let isCandidateItem = (view is UIControl || cls.contains("TabBarButton") || cls.contains("TabButton") || cls.contains("TabItem"))
                && rect.width >= 24 && rect.width <= barW * 0.45 && rect.height >= 20
            if isCandidateItem {
                itemCentersX.append(rect.midX)
                return
            }
            for sub in view.subviews {
                collectLiveState(in: sub, depth: depth + 1, inheritedAlpha: effectiveAlpha)
            }
        }
        collectLiveState(in: tabBar, depth: 0, inheritedAlpha: 1.0)

        // If the main floating platter is actively shrinking below 64% of bar width, immediately treat as minimized!
        if let widestPlatter = platterWidths.max(), widestPlatter < barW * 0.62 && widestPlatter >= 36 {
            return false
        }

        if let minX = itemCentersX.min(), let maxX = itemCentersX.max(), itemCentersX.count >= 2 {
            return (maxX - minX) >= barW * 0.42
        }

        if let widest = platterWidths.max() {
            return widest >= barW * 0.56
        }
        return itemCentersX.count >= 2
    }

    fileprivate static func recordTouchDown(on tabBar: UITabBar) {
        wasExpandedOnLastTouchDown = isTabBarCurrentlyExpanded(tabBar)
        lastTouchDownUptime = ProcessInfo.processInfo.systemUptime
    }

    private static func haltDeceleratingVerticalScrollViews() {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap(\.windows).filter { !$0.isHidden && $0.alpha > 0.01 }

        func visit(_ view: UIView) {
            if let sv = view as? UIScrollView,
               sv.bounds.height > 180,
               sv.alwaysBounceVertical || sv.contentSize.height > sv.bounds.height,
               sv.isDecelerating {
                sv.setContentOffset(sv.contentOffset, animated: false)
            }
            for sub in view.subviews {
                visit(sub)
            }
        }
        for w in windows {
            visit(w)
        }
    }

    static func notifyReselected(index: Int) {
        let now = ProcessInfo.processInfo.systemUptime
        // If the user tapped a minimized tab bar just to expand it, do NOT scroll to top!
        if now - lastTouchDownUptime < 0.85 && !wasExpandedOnLastTouchDown {
            return
        }
        guard now - lastBroadcastUptime > 0.18 else { return }
        lastBroadcastUptime = now
        haltDeceleratingVerticalScrollViews()
        NotificationCenter.default.post(
            name: .quranActiveTabReselected,
            object: nil,
            userInfo: ["index": index]
        )
    }
}

private final class QuranTabBarReselectDelegateProxy: NSObject, UITabBarControllerDelegate {
    weak var originalDelegate: UITabBarControllerDelegate?

    func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        if tabBarController.selectedViewController === viewController,
           QuranTabReselectBroadcaster.isTabBarCurrentlyExpanded(tabBarController.tabBar),
           let idx = tabBarController.viewControllers?.firstIndex(of: viewController) {
            QuranTabReselectBroadcaster.notifyReselected(index: idx)
        }
        return originalDelegate?.tabBarController?(tabBarController, shouldSelect: viewController) ?? true
    }

    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        originalDelegate?.tabBarController?(tabBarController, didSelect: viewController)
        Task { @MainActor in
            QuranChromeOrchestrator.shared.notifyScrollOrTabActivity()
        }
    }

    override func responds(to aSelector: Selector!) -> Bool {
        if super.responds(to: aSelector) { return true }
        return originalDelegate?.responds(to: aSelector) ?? false
    }

    override func forwardingTarget(for aSelector: Selector!) -> Any? {
        if let orig = originalDelegate, orig.responds(to: aSelector) {
            return orig
        }
        return super.forwardingTarget(for: aSelector)
    }
}

private final class QuranTabBarTapReselectObserver: NSObject, UIGestureRecognizerDelegate {
    weak var tabBarController: UITabBarController?
    private var preTapSelectedIndex: Int = -1
    private var wasExpandedBeforeTap: Bool = false

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        Task { @MainActor in
            QuranChromeOrchestrator.shared.wakeSampler(for: 0.90)
        }
        if let tbc = tabBarController {
            preTapSelectedIndex = tbc.selectedIndex
            QuranTabReselectBroadcaster.recordTouchDown(on: tbc.tabBar)
            wasExpandedBeforeTap = QuranTabReselectBroadcaster.wasExpandedOnLastTouchDown
            if !wasExpandedBeforeTap {
                Task { @MainActor in
                    QuranChromeOrchestrator.shared.handleMinimizedTabBarTapped()
                }
            }
        } else {
            preTapSelectedIndex = -1
            wasExpandedBeforeTap = false
        }
        return true
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }

    @objc func handleTap(_ recognizer: UITapGestureRecognizer) {
        Task { @MainActor in
            QuranChromeOrchestrator.shared.wakeSampler(for: 0.90)
        }
        guard recognizer.state == .ended,
              wasExpandedBeforeTap,
              let tbc = tabBarController else { return }
        let tabBar = tbc.tabBar
        let tabCount = max(tbc.viewControllers?.count ?? 0, tabBar.items?.count ?? 0)
        guard tabCount > 1, tabBar.bounds.width > 180 else { return }

        let pt = recognizer.location(in: tabBar)
        guard tabBar.bounds.contains(pt) else { return }

        let priorIdx = preTapSelectedIndex
        guard priorIdx >= 0 && priorIdx < tabCount else { return }

        let candidateViews = tabBar.subviews
            .filter { !$0.isHidden && $0.alpha > 0.1 && $0.bounds.width > 24 && $0.bounds.width < tabBar.bounds.width * 0.65 }
            .sorted { $0.frame.minX < $1.frame.minX }

        let tappedIndex: Int
        if candidateViews.count == tabCount {
            guard let hitIdx = candidateViews.firstIndex(where: { $0.frame.insetBy(dx: -4, dy: -6).contains(pt) }) else { return }
            tappedIndex = hitIdx
        } else {
            let slotWidth = tabBar.bounds.width / CGFloat(tabCount)
            tappedIndex = min(tabCount - 1, max(0, Int(pt.x / max(1, slotWidth))))
        }

        guard tappedIndex == priorIdx else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { [weak tbc] in
            guard let tbc, tbc.selectedIndex == priorIdx else { return }
            QuranTabReselectBroadcaster.notifyReselected(index: priorIdx)
        }
    }
}

private final class QuranInteractivePopDelegateProxy: NSObject, UIGestureRecognizerDelegate {
    weak var navController: UINavigationController?
    weak var originalDelegate: UIGestureRecognizerDelegate?

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let nav = navController else { return false }
        return nav.viewControllers.count > 1 && nav.transitionCoordinator == nil
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        originalDelegate?.gestureRecognizer?(gestureRecognizer, shouldRecognizeSimultaneouslyWith: otherGestureRecognizer) ?? false
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        if let orig = originalDelegate?.gestureRecognizer?(gestureRecognizer, shouldBeRequiredToFailBy: otherGestureRecognizer) {
            return orig
        }
        return otherGestureRecognizer is UIPanGestureRecognizer
    }
}

private struct QuranRootTabBarVisibilityCoordinator: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> RootTabAnchorController {
        RootTabAnchorController()
    }

    func updateUIViewController(_ uiViewController: RootTabAnchorController, context: Context) {}

    final class RootTabAnchorController: UIViewController {
        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            installTabReselectObserverIfNeeded()
            if let tc = transitionCoordinator, tc.isInteractive {
                tc.notifyWhenInteractionChanges { [weak self] ctx in
                    guard let self, !ctx.isCancelled else { return }
                    QuranTabBarAnimator.setHidden(false, from: self, animated: true)
                }
            } else if (navigationController?.viewControllers.count ?? 1) <= 1 {
                QuranTabBarAnimator.setHidden(false, from: self, animated: animated)
            }
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            installTabReselectObserverIfNeeded()
            if (navigationController?.viewControllers.count ?? 1) <= 1 {
                QuranTabBarAnimator.setHidden(false, from: self, animated: animated)
            }
        }

        private func installTabReselectObserverIfNeeded() {
            guard let tbc = tabBarController else { return }
            QuranChromeOrchestrator.shared.attachTabBarController(tbc)
            if let existing = objc_getAssociatedObject(tbc, &quranTabReselectProxyAssocKey) as? QuranTabBarReselectDelegateProxy {
                if tbc.delegate !== existing {
                    existing.originalDelegate = tbc.delegate
                    tbc.delegate = existing
                }
            } else {
                let proxy = QuranTabBarReselectDelegateProxy()
                if !(tbc.delegate is QuranTabBarReselectDelegateProxy) {
                    proxy.originalDelegate = tbc.delegate
                }
                objc_setAssociatedObject(tbc, &quranTabReselectProxyAssocKey, proxy, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                tbc.delegate = proxy
            }

            if objc_getAssociatedObject(tbc, &quranTabBarTapObserverAssocKey) == nil {
                let tapObserver = QuranTabBarTapReselectObserver()
                tapObserver.tabBarController = tbc
                let recognizer = UITapGestureRecognizer(target: tapObserver, action: #selector(QuranTabBarTapReselectObserver.handleTap(_:)))
                recognizer.cancelsTouchesInView = false
                recognizer.delaysTouchesBegan = false
                recognizer.delaysTouchesEnded = false
                recognizer.delegate = tapObserver
                tbc.tabBar.addGestureRecognizer(recognizer)
                objc_setAssociatedObject(tbc, &quranTabBarTapObserverAssocKey, tapObserver, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            }
        }
    }
}

private struct QuranPushedSubscreenCoordinator: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> AnchorViewController {
        AnchorViewController()
    }

    func updateUIViewController(_ uiViewController: AnchorViewController, context: Context) {
        uiViewController.attachIfNeeded()
    }

    final class AnchorViewController: UIViewController {
        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            attachIfNeeded()
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            attachIfNeeded()
            if (navigationController?.viewControllers.count ?? 0) > 1 {
                QuranTabBarAnimator.setHidden(true, from: self, animated: animated)
            }
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            attachIfNeeded()
            if (navigationController?.viewControllers.count ?? 0) > 1 {
                QuranTabBarAnimator.setHidden(true, from: self, animated: animated)
            }
        }

        func attachIfNeeded() {
            guard let nav = navigationController,
                  let pop = nav.interactivePopGestureRecognizer else { return }
            pop.isEnabled = true

            if let existingProxy = objc_getAssociatedObject(nav, &quranNavPopProxyAssocKey) as? QuranInteractivePopDelegateProxy {
                existingProxy.navController = nav
                if pop.delegate !== existingProxy {
                    existingProxy.originalDelegate = pop.delegate
                    pop.delegate = existingProxy
                }
            } else {
                let proxy = QuranInteractivePopDelegateProxy()
                proxy.navController = nav
                if !(pop.delegate is QuranInteractivePopDelegateProxy) {
                    proxy.originalDelegate = pop.delegate
                }
                objc_setAssociatedObject(nav, &quranNavPopProxyAssocKey, proxy, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                pop.delegate = proxy
            }
        }
    }
}

// MARK: - Progressive Untinted Optical Status Bar Scroll Blur (Strictly Behind Device Status Bar, Gradual & Subtle)

private final class QuranProgressiveStatusBarBlurUIView: UIVisualEffectView {
    private static let maskWidth: Int = 32
    private static let maskHeight: Int = 128

    /// Top-down smooth cubic feather mask (top = y:0 -> alpha 1.0 behind clock/battery; bottom = y:H -> alpha 0.000 with zero hard seam!).
    private static let sharedTopDownMaskImage: CGImage? = {
        let w = maskWidth
        let h = maskHeight
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        // In Quartz CGContext, y = h - 1 is the TOP of the CGImage and y = 0 is the BOTTOM of the CGImage.
        for row in 0..<h {
            // tTop = 0.0 at very top of status bar, 1.0 at bottom edge of status bar
            let tTop = 1.0 - (Double(row) / Double(max(1, h - 1)))
            // Gentle plateau in upper 38% behind Dynamic Island / clock, then long smooth quintic ease-out to 0.0 at bottom!
            let normalized: Double
            if tTop <= 0.34 {
                normalized = 1.0 - (tTop / 0.34) * 0.12
            } else {
                let u = min(1.0, max(0.0, (tTop - 0.34) / 0.66))
                // Smooth quintic decay: 0 derivative at both ends -> zero visible Mach band!
                let inv = 1.0 - u
                normalized = 0.88 * (inv * inv * inv * (u * 1.65 + 1.0) / 1.0).clamped01
            }
            ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: CGFloat(normalized))
            ctx.fill(CGRect(x: 0, y: row, width: w, height: 1))
        }
        return ctx.makeImage()
    }()

    private typealias FilterWithTypeIMP = @convention(c) (AnyClass, Selector, NSString) -> AnyObject?

    private static func makeVariableBlurFilter() -> NSObject? {
        guard let filterClass = NSClassFromString("CAFilter") as? NSObject.Type else { return nil }
        let selector = NSSelectorFromString("filterWithType:")
        guard let method = class_getClassMethod(filterClass, selector) else { return nil }
        let fn = unsafeBitCast(method_getImplementation(method), to: FilterWithTypeIMP.self)
        return fn(filterClass, selector, "variableBlur" as NSString) as? NSObject
    }

    private lazy var variableBlurFilter: NSObject? = Self.makeVariableBlurFilter()
    private var fallbackAnimator: UIViewPropertyAnimator?
    private let fallbackGradientMask = CAGradientLayer()
    /// Subtle optical blur radius (max 4.2pt — gentle, never thick or high-contrast!).
    private let maxBlurRadius: CGFloat = 4.2
    private var currentProgress: CGFloat = 0.0

    init() {
        super.init(effect: UIBlurEffect(style: .regular))
        isUserInteractionEnabled = false
        backgroundColor = .clear
        isOpaque = false
        alpha = 0.0
        isHidden = true

        fallbackGradientMask.colors = [
            UIColor.black.withAlphaComponent(0.95).cgColor,
            UIColor.black.withAlphaComponent(0.68).cgColor,
            UIColor.black.withAlphaComponent(0.26).cgColor,
            UIColor.black.withAlphaComponent(0.05).cgColor,
            UIColor.clear.cgColor
        ]
        fallbackGradientMask.locations = [0.0, 0.36, 0.68, 0.88, 1.0]
        fallbackGradientMask.startPoint = CGPoint(x: 0.5, y: 0.0)
        fallbackGradientMask.endPoint = CGPoint(x: 0.5, y: 1.0)

        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: Self, _) in
            view.enforceProgressiveVariableBlur()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        fallbackAnimator?.stopAnimation(true)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // CRITICAL: UIVisualEffectView resets subview filters during layoutSubviews on iOS 26!
        // Re-applying variableBlur right after super.layoutSubviews() prevents uniform heavy blur & contrast lines!
        enforceProgressiveVariableBlur()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        enforceProgressiveVariableBlur()
    }

    func setScrollProgress(_ rawProgress: CGFloat) {
        let clamped = min(1.0, max(0.0, rawProgress))
        guard abs(clamped - currentProgress) > 0.008 || (clamped == 0 && !isHidden) || (clamped > 0 && isHidden) else {
            return
        }
        currentProgress = clamped
        if clamped <= 0.005 {
            alpha = 0.0
            isHidden = true
            return
        }
        if isHidden {
            isHidden = false
        }
        alpha = clamped
        enforceProgressiveVariableBlur()
    }

    private func hideTintSubviews() {
        for sub in subviews.dropFirst() {
            if sub.alpha != 0 { sub.alpha = 0 }
            if !sub.isHidden { sub.isHidden = true }
        }
    }

    private func enforceProgressiveVariableBlur() {
        hideTintSubviews()
        guard let backdropView = subviews.first else { return }
        let backdropLayer = backdropView.layer
        let effectiveRadius = Double(max(0.15, maxBlurRadius * max(0.25, currentProgress)))

        if let filter = variableBlurFilter ?? Self.makeVariableBlurFilter(),
           let maskImage = Self.sharedTopDownMaskImage {
            variableBlurFilter = filter
            filter.setValue(effectiveRadius, forKey: "inputRadius")
            filter.setValue(maskImage, forKey: "inputMaskImage")
            filter.setValue(true, forKey: "inputNormalizeEdges")
            // Replace ALL default UIBlurEffect filters (strips colorSaturate & colorBrightness tint blocks!)
            backdropLayer.filters = [filter]
            backdropLayer.mask = nil
            layer.mask = nil
            hideTintSubviews()
            return
        }

        // Safe feathered fallback if CAFilter("variableBlur") is ever unavailable
        if fallbackAnimator == nil {
            effect = nil
            let animator = UIViewPropertyAnimator(duration: 1.0, curve: .linear) { [weak self] in
                self?.effect = UIBlurEffect(style: .regular)
            }
            animator.pausesOnCompletion = true
            fallbackAnimator = animator
        }
        fallbackGradientMask.frame = bounds
        layer.mask = fallbackGradientMask
        fallbackAnimator?.fractionComplete = min(0.11, max(0.0, (maxBlurRadius * currentProgress) / 38.0))
        hideTintSubviews()
    }
}

private extension Double {
    var clamped01: Double { min(1.0, max(0.0, self)) }
}

private struct QuranProgressiveStatusBarBlurRepresentable: UIViewRepresentable {
    let progress: CGFloat

    func makeUIView(context: Context) -> QuranProgressiveStatusBarBlurUIView {
        let view = QuranProgressiveStatusBarBlurUIView()
        view.setScrollProgress(progress)
        return view
    }

    func updateUIView(_ uiView: QuranProgressiveStatusBarBlurUIView, context: Context) {
        uiView.setScrollProgress(progress)
    }
}

private struct StatusBarScrollMetrics: Equatable {
    let blurStep: Int
    let pixelY: Int
    let scrollableRange: Int
}

private struct QuranSmartBottomClearanceModifier: ViewModifier {
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var store: QuranStore
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared

    let hasNavbar: Bool
    var extra: CGFloat = 0

    func body(content: Content) -> some View {
        let effectiveNavbar = hasNavbar && !chrome.isTabBarHidden
        let dockActive = audio.hasActiveTrack || store.savedFeedbackText != nil || store.toastMessage != nil
        let bottomClearance: CGFloat = {
            if effectiveNavbar {
                return (dockActive ? 148 : 96) + extra
            }
            return (dockActive ? max(86, QuranDeviceMetrics.rawBottomInset + 56) : max(46, QuranDeviceMetrics.rawBottomInset + 18)) + extra
        }()

        content
            .padding(.bottom, bottomClearance)
            .animation(QuranLiquidSpring.islandMorph, value: dockActive)
            .animation(QuranLiquidSpring.islandMorph, value: effectiveNavbar)
    }
}

private struct QuranStatusBarScrollBlurModifier: ViewModifier {
    var extraHeight: CGFloat = 2
    @State private var scrollBlurProgress: CGFloat = 0.0

    @ViewBuilder
    private func applyScrollEdgeConfiguration<V: View>(_ view: V) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            view.scrollEdgeEffectHidden(true, for: .top)
        } else {
            view
        }
        #else
        view
        #endif
    }

    func body(content: Content) -> some View {
        let topInset = QuranDeviceMetrics.topSafeInset
        // Strictly behind the iPhone status bar only (never extending over the header pillbars!)
        let clampedExtra = min(4.0, max(0.0, extraHeight))
        let overlayHeight = max(24.0, topInset + clampedExtra)

        applyScrollEdgeConfiguration(content)
            .onScrollPhaseChange { _, phase in
                if phase != .idle {
                    QuranChromeOrchestrator.shared.notifyScrollOrTabActivity()
                } else {
                    QuranChromeOrchestrator.shared.wakeSampler(for: 0.75)
                }
            }
            .onScrollGeometryChange(for: StatusBarScrollMetrics.self) { geo in
                let y = max(0.0, geo.contentOffset.y + geo.contentInsets.top)
                let step: Int = {
                    if y <= 1.5 { return 0 }
                    let normalized = min(1.0, (y - 1.5) / 28.0)
                    return Int((normalized * 20.0).rounded())
                }()
                let range = max(0.0, geo.contentSize.height + geo.contentInsets.top + geo.contentInsets.bottom - geo.containerSize.height)
                return StatusBarScrollMetrics(
                    blurStep: step,
                    pixelY: Int(y.rounded()),
                    scrollableRange: Int(range.rounded())
                )
            } action: { oldMetrics, metrics in
                QuranChromeOrchestrator.shared.handleRootVerticalScroll(
                    oldY: CGFloat(oldMetrics.pixelY),
                    newY: CGFloat(metrics.pixelY),
                    scrollableRange: CGFloat(metrics.scrollableRange)
                )
                if metrics.blurStep != oldMetrics.blurStep {
                    let next = CGFloat(metrics.blurStep) / 20.0
                    if abs(next - scrollBlurProgress) > 0.01 {
                        withAnimation(.easeOut(duration: 0.14)) {
                            scrollBlurProgress = next
                        }
                    }
                }
            }
            .overlay {
                GeometryReader { _ in
                    QuranProgressiveStatusBarBlurRepresentable(progress: scrollBlurProgress)
                        .frame(maxWidth: .infinity)
                        .frame(height: overlayHeight)
                }
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
            }
    }
}

// MARK: - Reusable Native-Physics ScrollView-Safe Swipe Action Row (Left / Right)

struct QuranSwipeActionSpec {
    let title: String
    let systemIcon: String
    let tint: Color
    let action: () -> Void
}

struct QuranSwipeActionRow<Content: View>: View {
    var cornerRadius: CGFloat = 18
    var leadingAction: QuranSwipeActionSpec? = nil
    var trailingAction: QuranSwipeActionSpec? = nil
    var onTap: (() -> Void)? = nil
    @ViewBuilder var content: () -> Content

    @State private var offsetX: CGFloat = 0
    @State private var settledSide: Int = 0 // -1 = trailing open, 0 = closed, +1 = leading open
    @State private var isHorizontalLock: Bool? = nil
    @State private var firedFullSwipe: Bool = false
    @State private var suppressContentTouches: Bool = false
    @State private var touchGuardToken: Int = 0
    @State private var lastSwipeUptime: TimeInterval = 0

    private let buttonWidth: CGFloat = 76
    private let revealOffset: CGFloat = 84
    private let fullSwipeThreshold: CGFloat = 132

    private var isSwipeBusy: Bool {
        settledSide != 0 || suppressContentTouches || isHorizontalLock == true || abs(offsetX) > 1.0
    }

    private func stampSwipeActivity() {
        lastSwipeUptime = ProcessInfo.processInfo.systemUptime
    }

    var body: some View {
        ZStack {
            // Revealed Leading Action (Swipe Right -> Pin / Unpin / Priority — Native iOS Progressive Gap-Clipped Morph!)
            if let leading = leadingAction, offsetX > 1.5 {
                let gapW = max(1, offsetX - 6)
                let progress = min(1.0, max(0.0, (offsetX - 8) / (revealOffset - 8)))
                let isArmed = offsetX >= fullSwipeThreshold

                HStack(spacing: 0) {
                    Button {
                        stampSwipeActivity()
                        QuranHaptics.selection()
                        let fn = leading.action
                        closeSwipe()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                            fn()
                        }
                    } label: {
                        ZStack(alignment: isArmed ? .trailing : .center) {
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .fill(leading.tint)

                            VStack(spacing: 4) {
                                if leading.systemIcon.hasPrefix("pin") {
                                    QuranSymmetricalPinIcon(
                                        size: 16,
                                        filled: true,
                                        slashed: leading.systemIcon.contains("slash")
                                    )
                                } else {
                                    Image(systemName: leading.systemIcon)
                                        .font(.system(size: 15.5, weight: .semibold))
                                }
                                Text(leading.title)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .foregroundStyle(.white)
                            .frame(width: buttonWidth)
                            .padding(.trailing, isArmed ? 10 : 0)
                            .scaleEffect((0.72 + 0.28 * progress) * (isArmed ? 1.10 : 1.0))
                            .opacity(Double(min(1.0, progress * 1.25)))
                            .animation(.spring(response: 0.24, dampingFraction: 0.74), value: isArmed)
                        }
                        .frame(width: gapW)
                        .frame(maxHeight: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 0)
                }
                .padding(.vertical, 1)
                .zIndex(settledSide == 1 ? 2 : 0)
            }

            // Revealed Trailing Action (Swipe Left -> Delete — Native iOS Progressive Gap-Clipped Morph!)
            if let trailing = trailingAction, offsetX < -1.5 {
                let mag = -offsetX
                let gapW = max(1, mag - 6)
                let progress = min(1.0, max(0.0, (mag - 8) / (revealOffset - 8)))
                let isArmed = mag >= fullSwipeThreshold

                HStack(spacing: 0) {
                    Spacer(minLength: 0)

                    Button {
                        stampSwipeActivity()
                        QuranHaptics.light()
                        let fn = trailing.action
                        closeSwipe()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                            fn()
                        }
                    } label: {
                        ZStack(alignment: isArmed ? .leading : .center) {
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .fill(trailing.tint)

                            VStack(spacing: 4) {
                                Image(systemName: trailing.systemIcon)
                                    .font(.system(size: 15.5, weight: .semibold))
                                Text(trailing.title)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .foregroundStyle(.white)
                            .frame(width: buttonWidth)
                            .padding(.leading, isArmed ? 10 : 0)
                            .scaleEffect((0.72 + 0.28 * progress) * (isArmed ? 1.10 : 1.0))
                            .opacity(Double(min(1.0, progress * 1.25)))
                            .animation(.spring(response: 0.24, dampingFraction: 0.74), value: isArmed)
                        }
                        .frame(width: gapW)
                        .frame(maxHeight: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 1)
                .zIndex(settledSide == -1 ? 2 : 0)
            }

            // Row Foreground Content — `.disabled(isSwipeBusy)` cancels any in-flight inner Button press immediately,
            // and when `onTap` is supplied, tap recognition is strictly gated by `settledSide == 0` + 500ms post-swipe mutex!
            swipeForegroundContent
                .overlay {
                    if settledSide != 0 {
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture {
                                closeSwipe()
                            }
                    }
                }
                .offset(x: offsetX)
                .zIndex(1)
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 5, coordinateSpace: .local)
                .onChanged { val in
                    let dx = abs(val.translation.width)
                    let dy = abs(val.translation.height)
                    if dx > 4 {
                        // Any horizontal movement stamps swipe activity immediately so a flick never opens the row!
                        stampSwipeActivity()
                    }
                    if isHorizontalLock == nil {
                        if dx > max(5, dy * 0.95) {
                            isHorizontalLock = true
                            touchGuardToken &+= 1
                            suppressContentTouches = true
                            stampSwipeActivity()
                        } else if dy > max(12, dx * 1.35) {
                            isHorizontalLock = false
                            return
                        } else {
                            return
                        }
                    }
                    guard isHorizontalLock == true else { return }
                    stampSwipeActivity()
                    if !suppressContentTouches {
                        suppressContentTouches = true
                    }

                    let baseOffset: CGFloat = settledSide == 1 ? revealOffset : (settledSide == -1 ? -revealOffset : 0)
                    let proposed = baseOffset + val.translation.width

                    if proposed > 0 {
                        if settledSide == -1 {
                            // Dragging back right to cancel an open Delete button!
                            offsetX = min(0, proposed)
                            return
                        }
                        guard leadingAction != nil else { offsetX = 0; return }
                        if proposed <= revealOffset {
                            offsetX = proposed
                        } else {
                            offsetX = revealOffset + pow(proposed - revealOffset, 0.78)
                        }
                        if offsetX >= fullSwipeThreshold && !firedFullSwipe {
                            firedFullSwipe = true
                            QuranHaptics.selection()
                        } else if offsetX < fullSwipeThreshold - 10 && firedFullSwipe {
                            firedFullSwipe = false
                        }
                    } else {
                        if settledSide == 1 {
                            // Dragging back left to cancel an open Pin button!
                            offsetX = max(0, proposed)
                            return
                        }
                        guard trailingAction != nil else { offsetX = 0; return }
                        let mag = -proposed
                        if mag <= revealOffset {
                            offsetX = proposed
                        } else {
                            offsetX = -(revealOffset + pow(mag - revealOffset, 0.78))
                        }
                        if mag >= fullSwipeThreshold && !firedFullSwipe {
                            firedFullSwipe = true
                            QuranHaptics.light()
                        } else if mag < fullSwipeThreshold - 10 && firedFullSwipe {
                            firedFullSwipe = false
                        }
                    }
                }
                .onEnded { val in
                    let wasHorizontal = (isHorizontalLock == true)
                    let priorSettled = settledSide
                    isHorizontalLock = nil
                    firedFullSwipe = false
                    if abs(val.translation.width) > 5 || abs(val.predictedEndTranslation.width) > 20 || priorSettled != 0 {
                        stampSwipeActivity()
                    }
                    guard wasHorizontal else {
                        if priorSettled != 0 && abs(val.translation.width) < 4 && abs(val.translation.height) < 4 {
                            closeSwipe()
                        }
                        return
                    }

                    stampSwipeActivity()
                    let tokenAtEnd = touchGuardToken
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.50) {
                        if touchGuardToken == tokenAtEnd {
                            suppressContentTouches = false
                        }
                    }

                    let velX = (val.predictedEndTranslation.width - val.translation.width) / 140.0
                    let clampedVel = min(10.0, max(-10.0, velX))
                    let releaseSpring = Animation.interpolatingSpring(stiffness: 380, damping: 32, initialVelocity: clampedVel)

                    // If user was closing an already-open action ("batal hapus" / "batal pin"), settle cleanly back to 0!
                    if priorSettled == -1 && (offsetX > -revealOffset * 0.65 || velX > 2.2) {
                        closeSwipe(animation: releaseSpring)
                        return
                    }
                    if priorSettled == 1 && (offsetX < revealOffset * 0.65 || velX < -2.2) {
                        closeSwipe(animation: releaseSpring)
                        return
                    }

                    if offsetX >= fullSwipeThreshold, let leading = leadingAction {
                        let fn = leading.action
                        closeSwipe(animation: releaseSpring)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            fn()
                        }
                    } else if -offsetX >= fullSwipeThreshold, let trailing = trailingAction {
                        let fn = trailing.action
                        closeSwipe(animation: releaseSpring)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            fn()
                        }
                    } else if (offsetX > revealOffset * 0.38 || (offsetX > 18 && velX > 2.6)) && leadingAction != nil {
                        withAnimation(releaseSpring) {
                            offsetX = revealOffset
                            settledSide = 1
                        }
                    } else if (-offsetX > revealOffset * 0.38 || (-offsetX > 18 && velX < -2.6)) && trailingAction != nil {
                        withAnimation(releaseSpring) {
                            offsetX = -revealOffset
                            settledSide = -1
                        }
                    } else {
                        closeSwipe(animation: releaseSpring)
                    }
                }
        )
    }

    @ViewBuilder
    private var swipeForegroundContent: some View {
        if let onTap {
            content()
                .disabled(isSwipeBusy)
                .allowsHitTesting(!isSwipeBusy)
                .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .onTapGesture {
                    guard settledSide == 0,
                          !suppressContentTouches,
                          isHorizontalLock != true,
                          abs(offsetX) < 1.0,
                          (ProcessInfo.processInfo.systemUptime - lastSwipeUptime) > 0.50 else {
                        if settledSide != 0 {
                            closeSwipe()
                        }
                        return
                    }
                    onTap()
                }
        } else {
            content()
                .disabled(isSwipeBusy)
                .allowsHitTesting(!isSwipeBusy)
        }
    }

    private func closeSwipe(animation: Animation = .interpolatingSpring(stiffness: 380, damping: 33)) {
        stampSwipeActivity()
        touchGuardToken &+= 1
        suppressContentTouches = true
        let token = touchGuardToken
        withAnimation(animation) {
            offsetX = 0
            settledSide = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.50) {
            if touchGuardToken == token {
                suppressContentTouches = false
            }
        }
    }
}

