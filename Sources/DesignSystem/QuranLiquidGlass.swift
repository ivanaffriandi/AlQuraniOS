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
        return raw.isEmpty ? "4.9.25" : raw
    }

    static var build: String {
        let raw = (Bundle.main.infoDictionary?["CFBundleVersion"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "74" : raw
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
    static let chromeSync = Animation.spring(response: 0.30, dampingFraction: 0.85, blendDuration: 0.06)
    /// Critically-damped spring matched to iOS 27.2.1 UITabBar's 0.18s–0.24s collapse/expand curve.
    static let tabBarLockstep = Animation.spring(duration: 0.24, bounce: 0.02)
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

// MARK: - Unified Native iOS Inset-Grouped Settings Pickers (Matching Ringtone Drawer)

struct QuranSettingsCategoryChip: Identifiable, Equatable {
    let id: String
    let title: String
}

struct QuranSettingsOptionItem<Value: Equatable & Hashable>: Identifiable {
    let value: Value
    let title: String
    var subtitle: String? = nil
    var categoryID: String? = nil
    var trailingSystemIcon: String? = nil
    var trailingText: String? = nil

    var id: Value { value }
}

struct QuranSettingsOptionSection<Value: Equatable & Hashable>: Identifiable {
    let id: String
    var header: String? = nil
    let items: [QuranSettingsOptionItem<Value>]
}

struct QuranSettingsOptionPickerRow<Value: Equatable & Hashable>: View {
    @Environment(\.quranTheme) private var theme
    let language: AppLanguage
    var icon: String? = nil
    let title: String
    var subtitle: String? = nil
    var sheetTitle: String? = nil
    var helperCaption: String? = nil
    let valueText: String
    @Binding var selection: Value
    var categories: [QuranSettingsCategoryChip] = []
    let sections: [QuranSettingsOptionSection<Value>]
    var onPreview: ((Value) -> Void)? = nil
    var onCancelPreview: ((Value) -> Void)? = nil
    var onCommit: ((Value) -> Void)? = nil

    @State private var isPresented: Bool = false
    @State private var stagedValue: Value? = nil
    @State private var activeCategoryID: String = "all"
    @State private var didCommit: Bool = false

    private var totalItemCount: Int {
        sections.reduce(0) { $0 + $1.items.count }
    }

    private var resolvedStaged: Value {
        stagedValue ?? selection
    }

    private var hasUnsavedSelection: Bool {
        resolvedStaged != selection
    }

    private var visibleSections: [QuranSettingsOptionSection<Value>] {
        guard categories.count > 1, activeCategoryID != "all" else {
            return sections
        }
        return sections.compactMap { section in
            let filtered = section.items.filter { $0.categoryID == activeCategoryID }
            guard !filtered.isEmpty else { return nil }
            return QuranSettingsOptionSection(id: section.id, header: section.header, items: filtered)
        }
    }

    var body: some View {
        let t = theme.tokens
        let useLabel = L.m(language, en: "Use", id: "Pilih", nl: "Kies", fr: "Choisir", de: "Wählen", zh: "使用", ja: "設定")
        let defaultCaption = L.m(
            language,
            en: "Tap an option to select · Tap Use to apply",
            id: "Ketuk pilihan · Ketuk Pilih untuk simpan",
            nl: "Tik op een optie · Tik op Kies om op te slaan",
            fr: "Touchez une option · Touchez Choisir pour appliquer",
            de: "Option antippen · Wählen zum Speichern",
            zh: "轻点选项 · 轻点“使用”确认应用",
            ja: "タップして選択 · 「設定」で保存します"
        )

        Button {
            QuranHaptics.selection()
            stagedValue = selection
            activeCategoryID = "all"
            didCommit = false
            isPresented = true
        } label: {
            HStack(spacing: 11) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .frame(width: 30, height: 30)
                        .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(2)
                    }
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    Text(valueText)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                    QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                        .foregroundStyle(t.secondaryInk.opacity(0.65))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .quranDrawer(isPresented: $isPresented) {
            QuranAutosizingSheet(prefersFullWhenRich: totalItemCount > 5) {
                QuranSheetHeader(
                    title: sheetTitle ?? title,
                    onClose: {
                        if !didCommit {
                            onCancelPreview?(selection)
                        }
                        isPresented = false
                    }
                ) {
                    Button {
                        let committed = resolvedStaged
                        didCommit = true
                        selection = committed
                        onCommit?(committed)
                        QuranHaptics.success()
                        isPresented = false
                    } label: {
                        Text(useLabel)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(hasUnsavedSelection ? t.primaryButtonLabel : t.accent)
                            .padding(.horizontal, 14)
                            .frame(height: 30)
                            .background(
                                hasUnsavedSelection ? t.accent : t.accent.opacity(0.14),
                                in: Capsule(style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            } content: {
                VStack(alignment: .leading, spacing: 14) {
                    Text(helperCaption ?? defaultCaption)
                        .font(.system(size: 12))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.horizontal, 20)

                    if categories.count > 1 {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 7) {
                                categoryPill(
                                    id: "all",
                                    label: L.m(language, en: "All", id: "Semua", nl: "Alles", fr: "Tout", de: "Alle", zh: "全部", ja: "すべて"),
                                    tokens: t
                                )
                                ForEach(categories) { chip in
                                    categoryPill(id: chip.id, label: chip.title, tokens: t)
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(visibleSections) { section in
                            VStack(alignment: .leading, spacing: 7) {
                                if let header = section.header, !header.isEmpty {
                                    Text(header)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(t.secondaryInk)
                                        .padding(.leading, 6)
                                }

                                VStack(spacing: 0) {
                                    ForEach(Array(section.items.enumerated()), id: \.element.id) { idx, item in
                                        optionRow(item: item, tokens: t)
                                        if idx < section.items.count - 1 {
                                            Divider()
                                                .overlay(t.hairline)
                                                .padding(.leading, 44)
                                        }
                                    }
                                }
                                .quranEditorialSurface(cornerRadius: 18)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 18)
                }
                .padding(.top, 2)
                .onAppear {
                    stagedValue = selection
                    didCommit = false
                }
                .onDisappear {
                    if !didCommit {
                        onCancelPreview?(selection)
                    }
                }
            }
        }
    }

    private func categoryPill(id: String, label: String, tokens t: QuranThemeTokens) -> some View {
        let selected = (activeCategoryID == id)
        return Button {
            QuranHaptics.selection()
            withAnimation(QuranLiquidSpring.morph) {
                activeCategoryID = id
            }
        } label: {
            Text(label)
                .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk)
                .padding(.horizontal, 13)
                .frame(height: 32)
                .background(
                    selected ? t.accent : t.insetSurface,
                    in: Capsule(style: .continuous)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(selected ? Color.clear : t.hairline, lineWidth: 0.75)
                )
        }
        .buttonStyle(.plain)
    }

    private func optionRow(item: QuranSettingsOptionItem<Value>, tokens t: QuranThemeTokens) -> some View {
        let isStaged = (resolvedStaged == item.value)
        let isSaved = (selection == item.value)

        return Button {
            QuranHaptics.selection()
            withAnimation(QuranLiquidSpring.morph) {
                stagedValue = item.value
            }
            onPreview?(item.value)
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    if isStaged {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(t.accent)
                            .transition(.scale(scale: 0.7).combined(with: .opacity))
                    } else if isSaved && hasUnsavedSelection {
                        Circle()
                            .fill(t.secondaryInk.opacity(0.4))
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(width: 20, height: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.system(size: 14.5, weight: isStaged ? .semibold : .medium))
                        .foregroundStyle(isStaged ? t.accent : t.primaryInk)
                        .lineLimit(1)
                    if let sub = item.subtitle, !sub.isEmpty {
                        Text(sub)
                            .font(.system(size: 11.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                if let trailingText = item.trailingText, !trailingText.isEmpty {
                    Text(trailingText)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(isStaged ? t.accent : t.secondaryInk)
                        .padding(.horizontal, 9)
                        .frame(height: 26)
                        .background(
                            isStaged ? t.accent.opacity(0.14) : t.insetSurface,
                            in: Capsule(style: .continuous)
                        )
                } else if let trailingIcon = item.trailingSystemIcon, !trailingIcon.isEmpty {
                    Image(systemName: trailingIcon)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(isStaged ? t.accent : t.secondaryInk.opacity(0.6))
                        .frame(width: 30, height: 30)
                        .background(
                            isStaged ? t.accent.opacity(0.14) : t.insetSurface,
                            in: Circle()
                        )
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct QuranSettingsMenuRow<MenuContent: View>: View {
    @Environment(\.quranTheme) private var theme
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    let valueText: String
    @ViewBuilder var menuContent: () -> MenuContent

    var body: some View {
        let t = theme.tokens
        Button {
            QuranHaptics.selection()
            isPickerPresented = true
        } label: {
            HStack(spacing: 11) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .frame(width: 30, height: 30)
                        .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(2)
                    }
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    Text(valueText)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                    QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                        .foregroundStyle(t.secondaryInk.opacity(0.65))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .quranDrawer(isPresented: $isPickerPresented) {
            QuranAutosizingSheet(prefersFullWhenRich: false) {
                QuranSheetHeader(
                    title: title,
                    subtitle: subtitle,
                    onClose: { isPickerPresented = false }
                )
            } content: {
                VStack(alignment: .leading, spacing: 0) {
                    menuContent()
                }
                .buttonStyle(QuranDrawerMenuOptionPrimitiveStyle(onPicked: {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                        isPickerPresented = false
                    }
                }))
                .quranEditorialSurface(cornerRadius: 18)
                .padding(.horizontal, 18)
                .padding(.top, 2)
                .padding(.bottom, 16)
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
            .padding(.vertical, 12.5)
            .background(
                configuration.isPressed ? t.accent.opacity(0.10) : Color.clear
            )
            .contentShape(Rectangle())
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
        .quranGlassCapsule(interactive: true)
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
                    // Genuine Native iOS 26 / 27 Liquid Glass Drawer Surface (Unobstructed Apple Optical Refraction)
                    ZStack {
                        #if compiler(>=6.2)
                        if #available(iOS 26.0, *) {
                            cardShape
                                .fill(t.elevatedSurface.opacity(isDarkPalette ? 0.14 : 0.16))
                        } else {
                            cardShape
                                .fill(t.elevatedSurface.opacity(isDarkPalette ? 0.42 : 0.52))
                        }
                        #else
                        cardShape
                            .fill(t.elevatedSurface.opacity(isDarkPalette ? 0.42 : 0.52))
                        #endif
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
                .overlay {
                    #if compiler(>=6.2)
                    if #available(iOS 26.0, *) {
                        EmptyView()
                    } else {
                        cardShape
                            .strokeBorder(t.strongHairline.opacity(0.85), lineWidth: 0.9)
                    }
                    #else
                    cardShape
                        .strokeBorder(t.strongHairline.opacity(0.85), lineWidth: 0.9)
                    #endif
                }
                .shadow(
                    color: Color.black.opacity(isDarkPalette ? 0.36 : 0.12),
                    radius: 26,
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

private final class DrawerOpenLifetimeToken {
    private var onDeinit: (@MainActor () -> Void)?
    init(onDeinit: @escaping @MainActor () -> Void) {
        self.onDeinit = onDeinit
    }
    func cancel() {
        onDeinit = nil
    }
    deinit {
        if let cb = onDeinit {
            Task { @MainActor in
                cb()
            }
        }
    }
}

@MainActor
private final class QuranDrawerHostingController<Root: View>: UIHostingController<Root>, QuranAnyClosingDrawerController {
    var isClosingDrawer: Bool = false
    fileprivate var openLifetimeToken: DrawerOpenLifetimeToken?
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
        let notifyDrawerClosedOnce: @MainActor () -> Void = { [weak host] in
            guard !didNotifyDrawerClosed else { return }
            didNotifyDrawerClosed = true
            host?.openLifetimeToken?.cancel()
            host?.openLifetimeToken = nil
            QuranChromeOrchestrator.shared.drawerWillClose()
        }
        host.openLifetimeToken = DrawerOpenLifetimeToken {
            notifyDrawerClosedOnce()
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

    func quranStatusBarScrollBlur(extraHeight: CGFloat = 2, syncsRootTabBar: Bool = false) -> some View {
        modifier(QuranStatusBarScrollBlurModifier(extraHeight: extraHeight, syncsRootTabBar: syncsRootTabBar))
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

    /// Deterministic top scroll clearance on pushed subpages with a hidden navigation bar and floating Liquid Glass header.
    @MainActor
    func quranSubpageScrollTopClearance(headerHeight: CGFloat = 40, gap: CGFloat = 16) -> some View {
        self
            .ignoresSafeArea(.container, edges: .top)
            .contentMargins(.top, QuranDeviceMetrics.topSafeInset + 6 + headerHeight + gap, for: .scrollContent)
    }

    /// Anchors a pushed subpage's floating Liquid Glass header deterministically below the hardware status bar safe area.
    @MainActor
    func quranSubpageFloatingHeaderAnchor(horizontalPadding: CGFloat = 18) -> some View {
        self
            .padding(.horizontal, horizontalPadding)
            .padding(.top, QuranDeviceMetrics.topSafeInset + 6)
            .ignoresSafeArea(.container, edges: .top)
    }
}

// MARK: - Authoritative Frame-0 (0.000ms) 120Hz UIKit + 2D Capsule-SDF Zero-Collision Chrome Orchestrator

@MainActor
protocol QuranLiveAudioDockHost: AnyObject {
    func applyLiveChromeFrame(
        rootDockLeadX: CGFloat,
        rootDockTrailX: CGFloat,
        rootDockCenterY: CGFloat,
        rootDockHeight: CGFloat,
        subpageProgress: CGFloat,
        isMinimizedTarget: Bool,
        isNavbarHiddenTarget: Bool
    )
}

@MainActor
final class QuranChromeOrchestrator: ObservableObject {
    static let shared = QuranChromeOrchestrator()

    @Published private(set) var isTabBarHidden: Bool = (UIDevice.current.userInterfaceIdiom == .pad)
    @Published private(set) var isTabBarMinimized: Bool = false
    @Published private(set) var dockHorizontalMinimized: Bool = false
    @Published private(set) var dockVerticalMinimized: Bool = false
    @Published private(set) var matchedTabBarSpring: Animation = QuranLiquidSpring.tabBarLockstep
    @Published private(set) var tabBarMorphProgress: CGFloat = 0.0
    @Published private(set) var windowWidth: CGFloat = 390
    @Published private(set) var windowHeight: CGFloat = 844
    @Published private(set) var dockLeadXInWindow: CGFloat = 20
    @Published private(set) var dockTrailXInWindow: CGFloat = 370
    @Published private(set) var dockCenterYInWindow: CGFloat = 727.5
    @Published private(set) var dockBarHeight: CGFloat = 48
    @Published private(set) var expandedLeadXInWindow: CGFloat = 20
    @Published private(set) var expandedTrailXInWindow: CGFloat = 370
    @Published private(set) var expandedCenterYInWindow: CGFloat = 727.5
    @Published private(set) var expandedBarHeight: CGFloat = 48
    @Published private(set) var minimizedLeadXInWindow: CGFloat = 86
    @Published private(set) var minimizedTrailXInWindow: CGFloat = 363
    @Published private(set) var minimizedCenterYInWindow: CGFloat = 792
    @Published private(set) var minimizedBarHeight: CGFloat = 49
    @Published private(set) var noticeCenterYInWindow: CGFloat = 727.5
    @Published private(set) var expandedClearanceFromBottom: CGFloat = 89
    @Published private(set) var isLiveDisplayLinkActive: Bool = false
    @Published private(set) var isKeyboardVisible: Bool = false
    @Published private(set) var activeDrawerCount: Int = 0

    private weak var tabBarController: UITabBarController?
    private weak var liveDockHost: (any QuranLiveAudioDockHost)?
    private weak var cachedRootScrollView: UIScrollView?
    private weak var cachedSelectedVC: UIViewController?
    private weak var kvoBoundScrollView: UIScrollView?
    private var scrollOffsetObservation: NSKeyValueObservation?
    private var lastScrollViewLookupTime: CFTimeInterval = 0
    private var trackedScrollViewID: ObjectIdentifier?
    private var lastTrackedRelY: CGFloat = 0
    private var downScrollAccum: CGFloat = 0
    private var upScrollAccum: CGFloat = 0
    private var lastUserDragWasUpward: Bool = false
    private var forcedExpandLockUntil: CFTimeInterval = 0
    private var expandRearmTask: Task<Void, Never>?

    private var calibratedExpandedWindowSize: CGSize = .zero
    private var calibratedMinimizedWindowSize: CGSize = .zero
    private var calibratedHasRightSideTabItems: Bool = false
    private var calibratedHasMultiSlotLabels: Bool = false
    private var calibratedHasMultiSlotIcons: Bool = false
    private var displayLink: CADisplayLink?
    private var displayLinkProxy: DisplayLinkTargetProxy?
    private var preCommitObserver: CFRunLoopObserver?
    private var needsPreCommitSample: Bool = false
    private var touchWakeRecognizer: ChromeTouchWakeRecognizer?
    private var cachedExpandedPlatter: CGRect?
    private var cachedMinimizedOrbPlatter: CGRect?
    private var hasSampledGeometryOnce: Bool = false
    private var lastObservedChromeRightX: CGFloat = 0
    private var minObservedChromeRightX: CGFloat = 9999
    private var maxObservedChromeRightX: CGFloat = 0
    private var liveObservedPresProgress: CGFloat? = nil
    private var liveObservedNavbarPresRightX: CGFloat? = nil

    // 120Hz (480Hz Sub-Stepped) Coupled Navbar + 2D Lagrangian Capsule-SDF Audio Dock Physical State
    private var springMorphU: CGFloat = 0.0
    private var springMorphVel: CGFloat = 0.0
    private var activeSpringMass: CGFloat = 1.0
    private var activeSpringStiffness: CGFloat = 340.0
    private var activeSpringDamping: CGFloat = 36.0
    private var simDockLeadX: CGFloat = 20.0
    private var simDockVelLeadX: CGFloat = 0.0
    private var simDockTrailX: CGFloat = 370.0
    private var simDockVelTrailX: CGFloat = 0.0
    private var simDockCenterY: CGFloat = 727.5
    private var simDockVelCenterY: CGFloat = 0.0
    private var simDockHeight: CGFloat = 48.0
    private var isDockSimInitialized: Bool = false
    private var springSubpageS: CGFloat = (UIDevice.current.userInterfaceIdiom == .pad) ? 1.0 : 0.0
    private var springSubpageVel: CGFloat = 0.0
    private var lastDisplayLinkTimestamp: CFTimeInterval = 0

    private var settleDeadline: CFTimeInterval = 0
    private var unchangedTicks: Int = 0
    private var keyboardShowObserver: NSObjectProtocol?
    private var keyboardHideObserver: NSObjectProtocol?
    private var orientationObserver: NSObjectProtocol?
    private var reselectObserver: NSObjectProtocol?

    private final class DisplayLinkTargetProxy {
        var onTick: (() -> Void)?
        @objc func handleTick() {
            onTick?()
        }
    }

    /// Passive zero-interference window touch monitor: wakes 120Hz sampler at t = 0.000ms on finger-down and detects minimized orb taps synchronously.
    private final class ChromeTouchWakeRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {
        var onWake: ((CFTimeInterval) -> Void)?
        var onTouchBeganInWindow: ((CGPoint) -> Void)?
        var onTapMinimizedOrbCandidate: ((CGPoint) -> Void)?
        private var startPointInWin: CGPoint = .zero

        init(
            onWake: @escaping (CFTimeInterval) -> Void,
            onTouchBeganInWindow: ((CGPoint) -> Void)? = nil,
            onTapMinimizedOrbCandidate: ((CGPoint) -> Void)? = nil
        ) {
            self.onWake = onWake
            self.onTouchBeganInWindow = onTouchBeganInWindow
            self.onTapMinimizedOrbCandidate = onTapMinimizedOrbCandidate
            super.init(target: nil, action: nil)
            cancelsTouchesInView = false
            delaysTouchesBegan = false
            delaysTouchesEnded = false
            requiresExclusiveTouchType = false
            delegate = self
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesBegan(touches, with: event)
            if let touch = touches.first, let win = view?.window {
                startPointInWin = touch.location(in: win)
                onTouchBeganInWindow?(startPointInWin)
            }
            onWake?(1.6)
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesMoved(touches, with: event)
            onWake?(1.6)
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesEnded(touches, with: event)
            if let touch = touches.first, let win = view?.window {
                let endPt = touch.location(in: win)
                if hypot(endPt.x - startPointInWin.x, endPt.y - startPointInWin.y) <= 14.0 {
                    onTapMinimizedOrbCandidate?(endPt)
                }
            }
            onWake?(2.2)
            state = .failed
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesCancelled(touches, with: event)
            onWake?(1.4)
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
        let screenBounds = UIScreen.main.bounds
        let winW = max(320, screenBounds.width)
        let winH = max(480, screenBounds.height)
        let rawBottom = QuranDeviceMetrics.rawBottomInset
        let margin = min(24, max(16, round(winW * 0.051)))
        let baseY = winH - (rawBottom > 0 ? (rawBottom + 18.0) : 32.0)
        let defaultExpH: CGFloat = rawBottom > 0 ? 61.0 : 54.0
        let expTopY = baseY - defaultExpH * 0.5
        let expCenterY = expTopY - 10.0 - 24.0
        let minOrbSize: CGFloat = 49.0
        let minOrbLeadX: CGFloat = 27.0
        self.windowWidth = winW
        self.windowHeight = winH
        self.dockLeadXInWindow = margin
        self.dockTrailXInWindow = winW - margin
        self.dockBarHeight = 48.0
        self.dockCenterYInWindow = expCenterY
        self.expandedLeadXInWindow = margin
        self.expandedTrailXInWindow = winW - margin
        self.expandedCenterYInWindow = expCenterY
        self.expandedBarHeight = 48.0
        self.minimizedLeadXInWindow = round(minOrbLeadX + minOrbSize + 10.0)
        self.minimizedTrailXInWindow = round(winW - minOrbLeadX)
        self.minimizedCenterYInWindow = round(baseY)
        self.minimizedBarHeight = minOrbSize
        self.noticeCenterYInWindow = expTopY - 10.0 - 23.0
        self.expandedClearanceFromBottom = round(winH - expTopY + 10.0)
        self.simDockLeadX = margin
        self.simDockTrailX = winW - margin
        self.simDockCenterY = expCenterY
        self.simDockHeight = 48.0
        self.isDockSimInitialized = true

        ensurePreCommitObserverInstalled()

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
                guard let self else { return }
                self.cachedExpandedPlatter = nil
                self.cachedMinimizedOrbPlatter = nil
                self.calibratedExpandedWindowSize = .zero
                self.calibratedMinimizedWindowSize = .zero
                self.calibratedHasRightSideTabItems = false
                self.calibratedHasMultiSlotLabels = false
                self.calibratedHasMultiSlotIcons = false
                self.isDockSimInitialized = false
                self.trackedScrollViewID = nil
                self.downScrollAccum = 0
                self.upScrollAccum = 0
                self.wakeSampler(for: 1.0)
            }
        }

        reselectObserver = NotificationCenter.default.addObserver(
            forName: .quranActiveTabReselected,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.commandNativeTabBarExpand()
                self.wakeSampler(for: 1.1)
                self.schedulePreCommitSample()
            }
        }
    }

    /// Installs a zero-idle-cost CoreFoundation RunLoop `.beforeWaiting` pre-commit hook:
    /// Fires in the EXACT SAME FRAME after `UIScrollView` notifies `UITabBarController` and BEFORE `CA::Transaction::commit()`,
    /// guaranteeing 0.000ms Frame-0 render-server lockstep between native `UITabBar` and `GlobalSmartAudioDockHostController`!
    private func ensurePreCommitObserverInstalled() {
        guard preCommitObserver == nil else { return }
        let activities = CFRunLoopActivity.beforeWaiting.rawValue | CFRunLoopActivity.exit.rawValue
        let obs = CFRunLoopObserverCreateWithHandler(kCFAllocatorDefault, activities, true, 1_999_900) { [weak self] _, _ in
            MainActor.assumeIsolated {
                guard let self, self.needsPreCommitSample else { return }
                self.needsPreCommitSample = false
                self.performPreCommitFrame0Sync()
            }
        }
        if let obs {
            CFRunLoopAddObserver(CFRunLoopGetMain(), obs, .commonModes)
            preCommitObserver = obs
        }
    }

    private func schedulePreCommitSample() {
        ensurePreCommitObserverInstalled()
        needsPreCommitSample = true
    }

    private func performPreCommitFrame0Sync() {
        guard !isTabBarHidden else { return }
        if let tbc = tabBarController,
           let sv = resolvedPrimaryVerticalScrollView(in: tbc, now: CACurrentMediaTime()) {
            bindScrollViewKVOIfNeeded(sv)
            processActiveRootScrollView(sv)
        }
        let changed = sampleTabBarGeometry(force: false)
        if changed {
            pushImmediateFrame0SpringKick()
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

    private func snapDockSimulationToRestingTarget(minimized: Bool) {
        springMorphU = minimized ? 1.0 : 0.0
        springMorphVel = 0
        simDockLeadX = minimized ? minimizedLeadXInWindow : expandedLeadXInWindow
        simDockTrailX = minimized ? minimizedTrailXInWindow : expandedTrailXInWindow
        simDockCenterY = minimized ? minimizedCenterYInWindow : expandedCenterYInWindow
        simDockHeight = minimized ? minimizedBarHeight : expandedBarHeight
        simDockVelLeadX = 0
        simDockVelTrailX = 0
        simDockVelCenterY = 0
        isDockSimInitialized = true
    }

    func attachLiveDockHost(_ host: any QuranLiveAudioDockHost) {
        liveDockHost = host
        let targetS: CGFloat = (isTabBarHidden || UIDevice.current.userInterfaceIdiom == .pad) ? 1.0 : 0.0
        if !isDockSimInitialized {
            snapDockSimulationToRestingTarget(minimized: isTabBarMinimized)
        }
        springSubpageS = targetS
        springSubpageVel = 0
        host.applyLiveChromeFrame(
            rootDockLeadX: simDockLeadX,
            rootDockTrailX: simDockTrailX,
            rootDockCenterY: simDockCenterY,
            rootDockHeight: simDockHeight,
            subpageProgress: springSubpageS,
            isMinimizedTarget: isTabBarMinimized,
            isNavbarHiddenTarget: targetS >= 0.5
        )
    }

    func currentLiveDockFrameMetrics() -> (
        leadX: CGFloat,
        trailX: CGFloat,
        centerY: CGFloat,
        height: CGFloat,
        subpage: CGFloat
    ) {
        if !isDockSimInitialized {
            snapDockSimulationToRestingTarget(minimized: isTabBarMinimized)
        }
        return (simDockLeadX, simDockTrailX, simDockCenterY, simDockHeight, springSubpageS)
    }

    func attachTabBarController(_ tbc: UITabBarController) {
        if tabBarController !== tbc {
            tabBarController = tbc
            cachedRootScrollView = nil
            cachedSelectedVC = nil
        }
        installTouchWakeRecognizerIfNeeded(on: tbc)
        wakeSampler(for: 0.95)
        if let sv = resolvedPrimaryVerticalScrollView(in: tbc, now: CACurrentMediaTime()) {
            bindScrollViewKVOIfNeeded(sv)
        }
        _ = sampleTabBarGeometry(force: true)
    }

    func handleTabSwitched() {
        downScrollAccum = 0
        upScrollAccum = 0
        cachedRootScrollView = nil
        cachedSelectedVC = nil
        wakeSampler(for: 0.95)
        schedulePreCommitSample()
    }

    /// Forces the genuine native iOS 26/27 `UITabBar` and the floating audio dock to expand at the EXACT SAME CPU TICK (`Δt = 0.000ms`),
    /// flushing `tbc.view.layoutIfNeeded()` immediately so we extract UIKit's real expand `CASpringAnimation` in the same CA transaction!
    func commandNativeTabBarExpand() {
        guard UIDevice.current.userInterfaceIdiom != .pad, !isTabBarHidden else { return }
        expandRearmTask?.cancel()
        downScrollAccum = 0
        upScrollAccum = 0
        forcedExpandLockUntil = CACurrentMediaTime() + 0.22

        #if compiler(>=6.2)
        if #available(iOS 26.0, *), let tbc = tabBarController {
            if tbc.tabBarMinimizeBehavior != .never {
                tbc.tabBarMinimizeBehavior = .never
                tbc.viewIfLoaded?.layoutIfNeeded()
            }
            expandRearmTask = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 340_000_000)
                guard !Task.isCancelled, let self, !self.isTabBarMinimized else { return }
                if let sv = self.kvoBoundScrollView, sv.isDragging, self.lastUserDragWasUpward {
                    try? await Task.sleep(nanoseconds: 180_000_000)
                    guard !Task.isCancelled, !self.isTabBarMinimized else { return }
                }
                self.armNativeTabBarScrollMinimizeIfNeeded()
            }
        }
        #endif

        let sampled = sampleTabBarGeometry(force: true)
        if isTabBarMinimized {
            commitMinimizedTargetChange(false, extractedSpring: nil)
        } else if sampled {
            pushImmediateFrame0SpringKick()
        }
        wakeSampler(for: 0.90)
        schedulePreCommitSample()
    }

    private func armNativeTabBarScrollMinimizeIfNeeded() {
        expandRearmTask?.cancel()
        expandRearmTask = nil
        #if compiler(>=6.2)
        if #available(iOS 26.0, *), let tbc = tabBarController {
            if tbc.tabBarMinimizeBehavior != .onScrollDown {
                tbc.tabBarMinimizeBehavior = .onScrollDown
            }
        }
        #endif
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
                    guard let self, !self.isTabBarHidden else { return }
                    self.wakeSampler(for: duration)
                    self.schedulePreCommitSample()
                }
            },
            onTouchBeganInWindow: { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, !self.isTabBarHidden else { return }
                    if !self.isTabBarMinimized && CACurrentMediaTime() >= self.forcedExpandLockUntil {
                        self.armNativeTabBarScrollMinimizeIfNeeded()
                    }
                    if let tbc = self.tabBarController,
                       let sv = self.resolvedPrimaryVerticalScrollView(in: tbc, now: CACurrentMediaTime()) {
                        self.bindScrollViewKVOIfNeeded(sv)
                    }
                }
            },
            onTapMinimizedOrbCandidate: { [weak self] winPt in
                MainActor.assumeIsolated {
                    guard let self,
                          !self.isTabBarHidden,
                          self.isTabBarMinimized,
                          winPt.x >= 10 && winPt.x <= 112,
                          winPt.y >= self.windowHeight - 132 else { return }
                    self.handleMinimizedTabBarTapped()
                }
            }
        )
        hostView.addGestureRecognizer(recognizer)
        touchWakeRecognizer = recognizer
    }

    private static func findPrimaryVerticalScrollView(in root: UIView?) -> UIScrollView? {
        guard let root, root.window != nil else { return nil }
        var activeCandidate: UIScrollView? = nil
        var largestCandidate: UIScrollView? = nil
        var largestArea: CGFloat = 0

        func visit(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            if let sv = view as? UIScrollView,
               sv.bounds.height > 200,
               sv.bounds.width > 180 {
                let totalH = sv.contentSize.height + sv.adjustedContentInset.top + sv.adjustedContentInset.bottom
                let totalW = sv.contentSize.width + sv.adjustedContentInset.left + sv.adjustedContentInset.right
                let isHorizontalOnly = (totalW > sv.bounds.width + 20) && (totalH <= sv.bounds.height + 8)
                if !isHorizontalOnly && (sv.alwaysBounceVertical || totalH > sv.bounds.height + 8) {
                    if sv.isTracking || sv.isDragging || sv.isDecelerating {
                        activeCandidate = sv
                    }
                    let area = sv.bounds.width * sv.bounds.height
                    if area >= largestArea {
                        largestArea = area
                        largestCandidate = sv
                    }
                }
            }
            for sub in view.subviews {
                visit(sub)
            }
        }
        visit(root)
        return activeCandidate ?? largestCandidate
    }

    private func resolvedPrimaryVerticalScrollView(in tbc: UITabBarController, now: CFTimeInterval) -> UIScrollView? {
        let currentVC = tbc.selectedViewController
        if cachedSelectedVC !== currentVC {
            cachedSelectedVC = currentVC
            cachedRootScrollView = nil
        }
        if let cached = cachedRootScrollView,
           cached.window != nil,
           !cached.isHidden,
           cached.bounds.height > 180 {
            return cached
        }
        guard now - lastScrollViewLookupTime >= 0.20 else {
            return cachedRootScrollView
        }
        lastScrollViewLookupTime = now
        let found = Self.findPrimaryVerticalScrollView(in: currentVC?.view)
        cachedRootScrollView = found
        return found
    }

    /// Direct synchronous `UIScrollView.contentOffset` KVO so we run inside the exact UIKit scroll call stack on every pixel!
    private func bindScrollViewKVOIfNeeded(_ sv: UIScrollView) {
        guard kvoBoundScrollView !== sv else { return }
        scrollOffsetObservation?.invalidate()
        kvoBoundScrollView = sv
        scrollOffsetObservation = sv.observe(\.contentOffset, options: [.new]) { [weak self, weak sv] _, _ in
            MainActor.assumeIsolated {
                guard let self, let sv, !self.isTabBarHidden else { return }
                self.wakeSampler(for: 0.80)
                self.processActiveRootScrollView(sv)
                if self.sampleTabBarGeometry(force: false) {
                    self.pushImmediateFrame0SpringKick()
                }
                self.schedulePreCommitSample()
            }
        }
    }

    private func processActiveRootScrollView(_ sv: UIScrollView) {
        guard !isTabBarHidden, UIDevice.current.userInterfaceIdiom != .pad else { return }
        let topY = -sv.adjustedContentInset.top
        let relY = sv.contentOffset.y - topY
        let maxRelY = max(0.0, sv.contentSize.height + sv.adjustedContentInset.top + sv.adjustedContentInset.bottom - sv.bounds.height)
        let svID = ObjectIdentifier(sv)

        if trackedScrollViewID != svID {
            trackedScrollViewID = svID
            lastTrackedRelY = relY
            downScrollAccum = 0
            upScrollAccum = 0
            lastUserDragWasUpward = false
            return
        }

        let dy = relY - lastTrackedRelY
        lastTrackedRelY = relY
        let isUserGesture = sv.isTracking || sv.isDragging
        let panVelY = sv.panGestureRecognizer.velocity(in: sv).y

        if relY <= 10.0 && isTabBarMinimized && (isUserGesture || sv.isDecelerating) {
            commandNativeTabBarExpand()
            return
        }

        guard abs(dy) >= 0.25 else { return }

        if dy > 0 {
            upScrollAccum = 0
            if isUserGesture {
                lastUserDragWasUpward = false
            }
            if relY > 2.0 && relY <= maxRelY + 4.0 {
                if CACurrentMediaTime() >= forcedExpandLockUntil || (isUserGesture && dy >= 1.2) {
                    forcedExpandLockUntil = 0
                    armNativeTabBarScrollMinimizeIfNeeded()
                }
                downScrollAccum += dy
            }
        } else {
            downScrollAccum = 0
            if isUserGesture {
                lastUserDragWasUpward = true
            }
            // Deliberate upward user pan (or upward flick) mid-list -> expand native UITabBar & lift audio dock together at t = 0.000ms!
            // Ignore tiny <22pt finger micro-jitter and bottom rubber-band bounce-back so we never fight downward pans!
            if isUserGesture && relY < maxRelY - 8.0 {
                upScrollAccum += (-dy)
            }
            if isTabBarMinimized
                && isUserGesture
                && relY < maxRelY - 8.0
                && (relY <= 16.0 || upScrollAccum >= 22.0 || (upScrollAccum >= 11.0 && panVelY >= 260.0)) {
                commandNativeTabBarExpand()
            }
        }
    }

    func keepAliveDuringRootScroll() {
        guard !isTabBarHidden else { return }
        wakeSampler(for: 0.80)
        if let tbc = tabBarController,
           let sv = resolvedPrimaryVerticalScrollView(in: tbc, now: CACurrentMediaTime()) {
            bindScrollViewKVOIfNeeded(sv)
            processActiveRootScrollView(sv)
        }
        if sampleTabBarGeometry(force: false) {
            pushImmediateFrame0SpringKick()
        }
        schedulePreCommitSample()
    }

    func notifyScrollOrTabActivity() {
        keepAliveDuringRootScroll()
    }

    func handleMinimizedTabBarTapped() {
        commandNativeTabBarExpand()
    }

    func handleRootSafeAreaOrLayoutChanged() {
        calibratedExpandedWindowSize = .zero
        calibratedMinimizedWindowSize = .zero
        wakeSampler(for: 1.0)
        _ = sampleTabBarGeometry(force: true)
        schedulePreCommitSample()
    }

    func refreshNow() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.wakeSampler(for: 0.85)
            _ = self.sampleTabBarGeometry(force: true)
            self.pushImmediateFrame0SpringKick()
        }
    }

    func setTabBarHidden(_ hidden: Bool, animated: Bool) {
        if isTabBarHidden != hidden {
            if animated {
                var tx = Transaction(animation: QuranLiquidSpring.chromeSync)
                tx.disablesAnimations = false
                withTransaction(tx) {
                    isTabBarHidden = hidden
                }
            } else {
                isTabBarHidden = hidden
                springSubpageS = (hidden || UIDevice.current.userInterfaceIdiom == .pad) ? 1.0 : 0.0
                springSubpageVel = 0
            }
        }
        wakeSampler(for: 0.85)
        pushImmediateFrame0SpringKick()
    }

    func wakeSampler(for duration: CFTimeInterval = 0.85) {
        let now = CACurrentMediaTime()
        settleDeadline = max(settleDeadline, now + duration)
        unchangedTicks = 0
        ensureDisplayLinkCreated()
        ensurePreCommitObserverInstalled()
        if displayLink?.isPaused == true {
            lastDisplayLinkTimestamp = now
            displayLink?.isPaused = false
            isLiveDisplayLinkActive = true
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

    @inline(__always)
    private static func step1DSpringSubstep(
        x: inout CGFloat,
        v: inout CGFloat,
        target: CGFloat,
        mass: CGFloat,
        stiffness: CGFloat,
        damping: CGFloat,
        dt: CGFloat
    ) {
        let accel = (-stiffness * (x - target) - damping * v) / max(0.08, mass)
        v += accel * dt
        x += v * dt
    }

    private func configureActiveSpringParameters(from caSpring: CASpringAnimation?) {
        if let s = caSpring, s.mass > 0.05, s.stiffness > 20, s.damping > 2 {
            activeSpringMass = min(4.0, max(0.15, s.mass))
            activeSpringStiffness = min(1400.0, max(80.0, s.stiffness))
            activeSpringDamping = min(180.0, max(8.0, s.damping))
        } else {
            // Calibrated iOS 26/27 Liquid Glass UITabBar critically-damped collapse/expand physics
            activeSpringMass = 1.0
            activeSpringStiffness = 325.0
            activeSpringDamping = 36.1
        }
    }

    private var isCoupledPhysicsInMotion: Bool {
        let targetU: CGFloat = isTabBarMinimized ? 1.0 : 0.0
        let targetS: CGFloat = (isTabBarHidden || UIDevice.current.userInterfaceIdiom == .pad) ? 1.0 : 0.0
        let finalLead = isTabBarMinimized ? minimizedLeadXInWindow : expandedLeadXInWindow
        let finalTrail = isTabBarMinimized ? minimizedTrailXInWindow : expandedTrailXInWindow
        let finalY = isTabBarMinimized ? minimizedCenterYInWindow : expandedCenterYInWindow
        return abs(springMorphU - targetU) > 0.0004
            || abs(springMorphVel) > 0.003
            || abs(simDockLeadX - finalLead) > 0.08
            || abs(simDockVelLeadX) > 0.35
            || abs(simDockTrailX - finalTrail) > 0.08
            || abs(simDockVelTrailX) > 0.35
            || abs(simDockCenterY - finalY) > 0.08
            || abs(simDockVelCenterY) > 0.35
            || abs(springSubpageS - targetS) > 0.0004
            || abs(springSubpageVel) > 0.003
            || (liveObservedPresProgress != nil)
    }

    /// 480Hz sub-stepped 2D Lagrangian Capsule-SDF Physics Engine:
    /// Couples the Audio Pillbar directly to the live `UITabBar` capsule (`max(simulatedRightX, observedPresentationRightX)`),
    /// enforcing a continuous >= 10.0pt surface-to-surface cushion around the rounded glass end-caps (`0.000pt` overlap guaranteed!).
    private func stepCoupledDockPhysics(dt totalDt: CGFloat) {
        if !isDockSimInitialized {
            snapDockSimulationToRestingTarget(minimized: isTabBarMinimized)
        }

        let targetMinimized = isTabBarMinimized
        let navTargetU: CGFloat = targetMinimized ? 1.0 : 0.0
        let targetS: CGFloat = (isTabBarHidden || UIDevice.current.userInterfaceIdiom == .pad) ? 1.0 : 0.0

        let expLead = expandedLeadXInWindow
        let expTrail = expandedTrailXInWindow
        let expY = expandedCenterYInWindow
        let expH = expandedBarHeight

        let minLead = minimizedLeadXInWindow
        let minTrail = minimizedTrailXInWindow
        let minY = minimizedCenterYInWindow
        let minH = minimizedBarHeight

        let defaultExpNav = CGRect(x: expLead, y: minY - 30.5, width: max(200, expTrail - expLead), height: 61.0)
        let defaultMinNav = CGRect(x: 27.0, y: minY - minH * 0.5, width: max(44.0, minLead - 37.0), height: minH)
        let expNavRect = cachedExpandedPlatter ?? defaultExpRectFallback(defaultExpNav)
        let minNavRect = cachedMinimizedOrbPlatter ?? defaultMinNav

        let minSurfaceGap = max(9.5, (expNavRect.minY - (expY + expH * 0.5)) - 0.5)
        let maxCourtesyLead = min(max(minLead, minTrail - 214.0), minLead + 42.0)

        let subSteps = 4
        let h = totalDt / CGFloat(subSteps)

        for _ in 0..<subSteps {
            Self.step1DSpringSubstep(
                x: &springMorphU,
                v: &springMorphVel,
                target: navTargetU,
                mass: activeSpringMass,
                stiffness: activeSpringStiffness,
                damping: activeSpringDamping,
                dt: h
            )

            // Phase-lock simulated navbar progress directly onto CALayer.presentation() whenever UITabBar is mid-flight!
            if !isTabBarHidden,
               let uPres = liveObservedPresProgress,
               uPres > 0.012 && uPres < 0.988 {
                let consistent = targetMinimized ? (uPres >= springMorphU - 0.12) : (uPres <= springMorphU + 0.12)
                if consistent {
                    let blended = springMorphU * 0.72 + uPres * 0.28
                    springMorphVel = (blended - springMorphU) / max(0.0015, h)
                    springMorphU = blended
                }
            }

            let uN = min(1.0, max(0.0, springMorphU))
            let simNavMinX = expNavRect.minX + (minNavRect.minX - expNavRect.minX) * uN
            let simNavMaxX = expNavRect.maxX + (minNavRect.maxX - expNavRect.maxX) * uN
            let navCenterY = expNavRect.midY + (minNavRect.midY - expNavRect.midY) * uN
            let navHeight = expNavRect.height + (minNavRect.height - expNavRect.height) * uN
            let navRadius = navHeight * 0.5

            // Conservative upper-bound navbar right edge: NEVER underestimates live rendered navbar width in either direction!
            let effectiveNavMaxX: CGFloat = {
                guard !isTabBarHidden, let obsRightX = liveObservedNavbarPresRightX else {
                    return simNavMaxX
                }
                if uN > 0.01 && uN < 0.99 {
                    return max(simNavMaxX, obsRightX)
                }
                return simNavMaxX
            }()
            let navCapRightX = max(simNavMinX + navRadius, effectiveNavMaxX - navRadius)

            let targetTrail = targetMinimized ? minTrail : expTrail
            Self.step1DSpringSubstep(
                x: &simDockTrailX,
                v: &simDockVelTrailX,
                target: targetTrail,
                mass: 1.0,
                stiffness: 360.0,
                damping: 38.0,
                dt: h
            )

            let targetLead: CGFloat
            let targetY: CGFloat
            let kLead: CGFloat
            let cLead: CGFloat
            let kY: CGFloat
            let cY: CGFloat
            let doorwayThresholdX = minLead + 98.0

            if targetMinimized {
                if effectiveNavMaxX > doorwayThresholdX {
                    targetLead = min(maxCourtesyLead, minLead + 28.0)
                    targetY = expY
                    kLead = 500.0; cLead = 44.7
                    kY = 480.0; cY = 43.8
                } else {
                    targetLead = max(minLead, min(maxCourtesyLead, effectiveNavMaxX + minSurfaceGap))
                    targetY = minY
                    kLead = 580.0; cLead = 48.2
                    kY = 580.0; cY = 48.2
                }
            } else {
                targetY = expY
                if simDockCenterY > expY + 16.0 {
                    targetLead = max(minLead, min(maxCourtesyLead, effectiveNavMaxX + minSurfaceGap))
                    kLead = 480.0; cLead = 43.8
                } else {
                    targetLead = expLead
                    kLead = 440.0; cLead = 42.0
                }
                kY = 600.0; cY = 49.0
            }

            Self.step1DSpringSubstep(
                x: &simDockLeadX,
                v: &simDockVelLeadX,
                target: targetLead,
                mass: 1.0,
                stiffness: kLead,
                damping: cLead,
                dt: h
            )
            Self.step1DSpringSubstep(
                x: &simDockCenterY,
                v: &simDockVelCenterY,
                target: targetY,
                mass: 1.0,
                stiffness: kY,
                damping: cY,
                dt: h
            )

            let ySpan = max(1.0, minY - expY)
            let yProg = min(1.0, max(0.0, (simDockCenterY - expY) / ySpan))
            simDockHeight = expH + (minH - expH) * yProg

            // Exact 2D Capsule-to-Capsule SDF Sliding-Contact Shield (guarantees >= minSurfaceGap at all times!):
            if !isTabBarHidden && UIDevice.current.userInterfaceIdiom != .pad {
                let rA = simDockHeight * 0.5
                let reqDist = navRadius + rA + minSurfaceGap
                let dockCapLeftX = simDockLeadX + rA

                if dockCapLeftX <= navCapRightX {
                    let maxAllowedY = navCenterY - reqDist
                    if simDockCenterY > maxAllowedY {
                        simDockCenterY = maxAllowedY
                        if simDockVelCenterY > 0 { simDockVelCenterY = 0 }
                    }
                } else {
                    let dx = dockCapLeftX - navCapRightX
                    let dy = simDockCenterY - navCenterY
                    let dist = hypot(dx, dy)
                    if dist < reqDist && dist > 0.001 {
                        var nx = dx / dist
                        var ny = dy / dist
                        let push = reqDist - dist
                        let proposedLeadX = simDockLeadX + nx * push
                        if proposedLeadX <= maxCourtesyLead {
                            simDockLeadX = proposedLeadX
                            simDockCenterY += ny * push
                        } else {
                            simDockLeadX = maxCourtesyLead
                            let clampedDX = max(0.0, (simDockLeadX + rA) - navCapRightX)
                            let reqDY = sqrt(max(0.0, reqDist * reqDist - clampedDX * clampedDX))
                            simDockCenterY = min(simDockCenterY, navCenterY - reqDY)
                            nx = clampedDX / reqDist
                            ny = -reqDY / reqDist
                        }
                        let vn = simDockVelLeadX * nx + simDockVelCenterY * ny
                        if vn < 0 {
                            simDockVelLeadX -= vn * nx
                            simDockVelCenterY -= vn * ny
                        }
                    }
                }
            }

            Self.step1DSpringSubstep(
                x: &springSubpageS,
                v: &springSubpageVel,
                target: targetS,
                mass: 1.0,
                stiffness: 310.0,
                damping: 35.0,
                dt: h
            )
        }

        // Snap micro-residuals cleanly at rest
        let finalLead = targetMinimized ? minLead : expLead
        let finalTrail = targetMinimized ? minTrail : expTrail
        let finalY = targetMinimized ? minY : expY
        let finalH = targetMinimized ? minH : expH
        if abs(springMorphU - navTargetU) < 0.0004 && abs(springMorphVel) < 0.003 {
            springMorphU = navTargetU
            springMorphVel = 0
        }
        if abs(simDockLeadX - finalLead) < 0.08 && abs(simDockVelLeadX) < 0.35
            && abs(simDockCenterY - finalY) < 0.08 && abs(simDockVelCenterY) < 0.35
            && abs(springMorphU - navTargetU) < 0.002 {
            simDockLeadX = finalLead
            simDockVelLeadX = 0
            simDockTrailX = finalTrail
            simDockVelTrailX = 0
            simDockCenterY = finalY
            simDockVelCenterY = 0
            simDockHeight = finalH
        }
        if abs(springSubpageS - targetS) < 0.0004 && abs(springSubpageVel) < 0.003 {
            springSubpageS = targetS
            springSubpageVel = 0
        }
    }

    @inline(__always)
    private func defaultExpRectFallback(_ r: CGRect) -> CGRect { r }

    private func pushImmediateFrame0SpringKick() {
        let targetS: CGFloat = (isTabBarHidden || UIDevice.current.userInterfaceIdiom == .pad) ? 1.0 : 0.0
        stepCoupledDockPhysics(dt: 1.0 / 120.0)
        lastDisplayLinkTimestamp = CACurrentMediaTime()
        liveDockHost?.applyLiveChromeFrame(
            rootDockLeadX: simDockLeadX,
            rootDockTrailX: simDockTrailX,
            rootDockCenterY: simDockCenterY,
            rootDockHeight: simDockHeight,
            subpageProgress: springSubpageS,
            isMinimizedTarget: isTabBarMinimized,
            isNavbarHiddenTarget: targetS >= 0.5
        )
    }

    private func handleDisplayLinkTick() {
        let now = CACurrentMediaTime()
        let rawDt = lastDisplayLinkTimestamp > 0 ? (now - lastDisplayLinkTimestamp) : (1.0 / 120.0)
        lastDisplayLinkTimestamp = now
        let dt = CGFloat(min(1.0 / 30.0, max(1.0 / 240.0, rawDt)))

        if !isTabBarHidden,
           let tbc = tabBarController,
           let sv = resolvedPrimaryVerticalScrollView(in: tbc, now: now) {
            bindScrollViewKVOIfNeeded(sv)
            processActiveRootScrollView(sv)
            if sv.isTracking || sv.isDragging || sv.isDecelerating {
                settleDeadline = max(settleDeadline, now + 0.55)
                unchangedTicks = 0
            }
        }

        let didChange = sampleTabBarGeometry(force: false)
        let targetS: CGFloat = (isTabBarHidden || UIDevice.current.userInterfaceIdiom == .pad) ? 1.0 : 0.0
        let wasActive = isCoupledPhysicsInMotion

        if wasActive || didChange {
            stepCoupledDockPhysics(dt: dt)
            liveDockHost?.applyLiveChromeFrame(
                rootDockLeadX: simDockLeadX,
                rootDockTrailX: simDockTrailX,
                rootDockCenterY: simDockCenterY,
                rootDockHeight: simDockHeight,
                subpageProgress: springSubpageS,
                isMinimizedTarget: isTabBarMinimized,
                isNavbarHiddenTarget: targetS >= 0.5
            )
        }

        let stillMoving = isCoupledPhysicsInMotion
        if didChange || stillMoving {
            unchangedTicks = 0
        } else {
            unchangedTicks += 1
        }
        if !stillMoving && now >= settleDeadline && unchangedTicks >= 20 {
            displayLink?.isPaused = true
            if isLiveDisplayLinkActive {
                isLiveDisplayLinkActive = false
            }
        }
    }

    private static func makeMatchedSpringAnimation(from caSpring: CASpringAnimation?) -> Animation {
        if let s = caSpring, s.mass > 0, s.stiffness > 0, s.damping > 0 {
            return .interpolatingSpring(
                mass: Double(min(4.0, max(0.1, s.mass))),
                stiffness: Double(min(1200.0, max(40.0, s.stiffness))),
                damping: Double(min(160.0, max(4.0, s.damping))),
                initialVelocity: Double(min(12.0, max(-12.0, s.initialVelocity)))
            )
        }
        return QuranLiquidSpring.tabBarLockstep
    }

    private static func extractSpringAnimation(from anim: CAAnimation?) -> CASpringAnimation? {
        if let s = anim as? CASpringAnimation {
            return s
        }
        if let group = anim as? CAAnimationGroup, let subs = group.animations {
            for sub in subs {
                if let found = extractSpringAnimation(from: sub) {
                    return found
                }
            }
        }
        return nil
    }

    private static func extractGeometrySpring(from layer: CALayer) -> CASpringAnimation? {
        guard let keys = layer.animationKeys(), !keys.isEmpty, layer.speed > 0.01 else {
            return nil
        }
        var fallback: CASpringAnimation? = nil
        for key in keys {
            let lower = key.lowercased()
            let isRelevant = lower.contains("bound") || lower.contains("position")
                || lower.contains("transform") || lower.contains("frame")
                || lower.contains("opacity") || lower.contains("corner")
                || lower.contains("size") || lower.contains("spring")
                || lower.contains("morph") || lower.contains("path")
            if let spring = extractSpringAnimation(from: layer.animation(forKey: key)) {
                if isRelevant { return spring }
                if fallback == nil { fallback = spring }
            }
        }
        return fallback
    }

    private func commitMinimizedTargetChange(_ targetMinimized: Bool, extractedSpring: CASpringAnimation?) {
        configureActiveSpringParameters(from: extractedSpring)
        let matched = Self.makeMatchedSpringAnimation(from: extractedSpring)
        matchedTabBarSpring = matched
        let targetU: CGFloat = targetMinimized ? 1.0 : 0.0
        let nextBarH = targetMinimized ? minimizedBarHeight : expandedBarHeight
        let nextLeadX = targetMinimized ? minimizedLeadXInWindow : expandedLeadXInWindow
        let nextTrailX = targetMinimized ? minimizedTrailXInWindow : expandedTrailXInWindow
        let nextCenterY = targetMinimized ? minimizedCenterYInWindow : expandedCenterYInWindow

        if let s = extractedSpring, abs(s.initialVelocity) > 0.01 {
            let dir: CGFloat = targetMinimized ? 1.0 : -1.0
            springMorphVel = dir * min(8.0, max(0.0, abs(s.initialVelocity) * 0.35))
        }

        var syncTx = Transaction(animation: matched)
        syncTx.disablesAnimations = false
        withTransaction(syncTx) {
            self.isTabBarMinimized = targetMinimized
            self.dockHorizontalMinimized = targetMinimized
            self.dockVerticalMinimized = targetMinimized
            self.tabBarMorphProgress = targetU
            self.dockBarHeight = nextBarH
            self.dockLeadXInWindow = nextLeadX
            self.dockTrailXInWindow = nextTrailX
            self.dockCenterYInWindow = nextCenterY
        }
        pushImmediateFrame0SpringKick()
    }

    @discardableResult
    private func sampleTabBarGeometry(force: Bool = false) -> Bool {
        _ = force
        liveObservedPresProgress = nil
        liveObservedNavbarPresRightX = nil
        guard let tbc = tabBarController else { return false }
        let tabBar = tbc.tabBar
        var controllerHidden = false
        if #available(iOS 18.0, *) {
            controllerHidden = tbc.isTabBarHidden
        }
        guard let win = (tbc.viewIfLoaded?.window ?? tabBar.window),
              let tbcView = tbc.viewIfLoaded else {
            return false
        }

        let hiddenNow: Bool = {
            if controllerHidden { return true }
            if tabBar.isHidden && tbcView.subviews.count <= 1 { return true }
            let barRectInWin = tabBar.convert(tabBar.bounds, to: win)
            if !tabBar.isHidden && tabBar.alpha >= 0.05 {
                return barRectInWin.maxY < win.bounds.height * 0.5
                    || barRectInWin.minY >= win.bounds.height - 6
                    || barRectInWin.maxX <= 6
                    || barRectInWin.minX >= win.bounds.width - 6
            }
            return false
        }()

        if hiddenNow {
            if !isTabBarHidden {
                withAnimation(QuranLiquidSpring.chromeSync) {
                    isTabBarHidden = true
                }
                pushImmediateFrame0SpringKick()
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

        let winW = win.bounds.width
        let winH = win.bounds.height
        let winSize = CGSize(width: round(winW), height: round(winH))
        guard winW > 220, winH > 320 else { return mutated }

        // Build O(1) lookup sets for child VC content roots and their ancestor wrappers (e.g. tbc.view, UITransitionView).
        // Walking tbcView while pruning ONLY contentRootIDs guarantees we inspect 100% of iOS 26/27 floating chrome containers
        // (including full-height 844pt _UITabContainerView, _UIFloatingTabBar, _UISolarium*, CABackdropLayer, and SDF glass layers)!
        let contentRoots: [UIView] = (tbc.viewControllers ?? []).compactMap { $0.isViewLoaded ? $0.view : nil }
        var contentRootIDs = Set<ObjectIdentifier>()
        var contentAncestorIDs = Set<ObjectIdentifier>()
        contentAncestorIDs.insert(ObjectIdentifier(tbcView))
        for cr in contentRoots {
            contentRootIDs.insert(ObjectIdentifier(cr))
            var sup = cr.superview
            while let s = sup {
                contentAncestorIDs.insert(ObjectIdentifier(s))
                if s === tbcView { break }
                sup = s.superview
            }
        }

        func hitsTabBarChrome(winX: CGFloat, winY: CGFloat) -> Bool {
            guard winX >= 2, winX <= winW - 2, winY >= winH - 138, winY <= winH - 4 else {
                return false
            }
            let pt = tbcView.convert(CGPoint(x: winX, y: winY), from: win)
            guard let hit = tbcView.hitTest(pt, with: nil) else { return false }
            let hitID = ObjectIdentifier(hit)
            if hit === tabBar || contentAncestorIDs.contains(hitID) || contentRootIDs.contains(hitID) {
                return false
            }
            // Reject full-width pass-through containers anywhere inside tbcView (tabBar OR _UITabContainerView)!
            if hit.bounds.width >= winW - 10 || hit.bounds.height > 120 {
                return false
            }
            if contentRoots.contains(where: { hit.isDescendant(of: $0) }) { return false }
            return true
        }

        let rawBottom = win.safeAreaInsets.bottom
        let baseY = winH - (rawBottom > 0 ? (rawBottom + 18.0) : 32.0)

        func columnHitsChrome(winX: CGFloat) -> Bool {
            hitsTabBarChrome(winX: winX, winY: baseY)
                || hitsTabBarChrome(winX: winX, winY: baseY - 9.0)
                || hitsTabBarChrome(winX: winX, winY: baseY + 9.0)
        }

        let fullWindowRect = CGRect(x: 0, y: 0, width: winW, height: winH)
        var modelLabelMidXs: [CGFloat] = []
        var presLabelMidXs: [CGFloat] = []
        var modelIconMidXs: [CGFloat] = []
        var presIconMidXs: [CGFloat] = []
        var rightSideModelItemMidXs: [CGFloat] = []
        var rightSidePresItemMaxX: CGFloat = 0
        var detectedMorphDirection: Int = 0 // -1 = expanding, +1 = minimizing
        var bestRunningSpring: CASpringAnimation? = nil
        var activeMorphPlatterPresRightX: CGFloat = 0
        var widestBarModelRightX: CGFloat = 0
        var widestBarPresRightX: CGFloat = 0

        @inline(__always)
        func clipRect(_ rect: CGRect, to clip: CGRect) -> CGRect {
            let hit = rect.intersection(clip)
            return (hit.isNull || hit.isEmpty) ? .zero : hit
        }

        @inline(__always)
        func mapChildRect(frame: CGRect, parentRectInWin: CGRect, parentBounds: CGRect) -> CGRect {
            let sx = parentBounds.width > 0.5 ? (parentRectInWin.width / parentBounds.width) : 1.0
            let sy = parentBounds.height > 0.5 ? (parentRectInWin.height / parentBounds.height) : 1.0
            return CGRect(
                x: parentRectInWin.minX + (frame.minX - parentBounds.minX) * sx,
                y: parentRectInWin.minY + (frame.minY - parentBounds.minY) * sy,
                width: frame.width * sx,
                height: frame.height * sy
            )
        }

        @inline(__always)
        func minScale2D(_ t: CATransform3D) -> CGFloat {
            min(hypot(t.m11, t.m12), hypot(t.m21, t.m22))
        }

        @inline(__always)
        func inBottomBand(_ r: CGRect) -> Bool {
            !r.isEmpty && r.maxY >= winH - 138 && r.minY <= winH - 2
        }

        @inline(__always)
        func isFullWidthContainer(_ r: CGRect) -> Bool {
            r.width >= winW - 10 || (r.minX <= 5 && r.maxX >= winW - 5) || r.height > 96
        }

        @inline(__always)
        func inspectChromeElementGeometry(
            view: UIView?,
            layer: CALayer,
            mClipped: CGRect,
            pClipped: CGRect,
            mAlpha: CGFloat,
            pAlpha: CGFloat,
            spring: CASpringAnimation?
        ) {
            let mInBand = inBottomBand(mClipped) && !isFullWidthContainer(mClipped)
            let pInBand = inBottomBand(pClipped) && !isFullWidthContainer(pClipped)
            guard mInBand || pInBand else { return }

            // A. Track right-side tab items/controls/icons/labels (Tabs 2, 3, 4: minX >= 104pt) purely by geometry!
            if mInBand && mAlpha >= 0.28
                && mClipped.minX >= 104 && mClipped.maxX <= winW - 8
                && mClipped.width >= 6 && mClipped.width <= winW * 0.38
                && mClipped.height >= 5 && mClipped.height <= 68 {
                rightSideModelItemMidXs.append(mClipped.midX)
            }
            if pInBand && pAlpha >= 0.22
                && pClipped.minX >= 104 && pClipped.maxX <= winW - 8
                && pClipped.width >= 6 && pClipped.width <= winW * 0.38
                && pClipped.height >= 5 && pClipped.height <= 68 {
                rightSidePresItemMaxX = max(rightSidePresItemMaxX, pClipped.maxX)
            }

            if let v = view, (v is UILabel || v is UIImageView) { return }
            if layer is CATextLayer { return }

            // B. Track left-anchored floating Liquid Glass bar / orb envelope (minX in 8..48, height in 36..78)
            //    Works for UIVisualEffectView, CABackdropLayer, _UIFloatingTabBar, _UISolarium*, AND zero-cornerRadius SDF glass!
            let maxH = max(mInBand ? mClipped.height : 0, pInBand ? pClipped.height : 0)
            let minX = min(mInBand ? mClipped.minX : winW, pInBand ? pClipped.minX : winW)
            let maxW = max(mInBand ? mClipped.width : 0, pInBand ? pClipped.width : 0)
            guard maxH >= 36 && maxH <= 78,
                  minX >= 8 && minX <= 48,
                  maxW >= 38 && maxW <= winW - 12 else { return }

            // 1. Frame-0 Geometric Shrink Morph (model collapsed to orb while presentation is still wide!)
            if pInBand && mInBand
                && pClipped.maxX >= winW * 0.46
                && mClipped.maxX <= 122
                && pClipped.maxX > mClipped.maxX + 10
                && pAlpha >= 0.14 && mAlpha >= 0.12 {
                detectedMorphDirection = 1
                activeMorphPlatterPresRightX = max(activeMorphPlatterPresRightX, pClipped.maxX)
                if let spring, bestRunningSpring == nil { bestRunningSpring = spring }
            }
            // 2. Frame-0 Geometric Expand Morph (model expanded to full bar while presentation is still narrow!)
            else if mInBand
                && mClipped.maxX >= winW * 0.56
                && mClipped.maxX > pClipped.maxX + 10
                && mAlpha >= 0.14 {
                detectedMorphDirection = -1
                if pInBand && pClipped.maxX >= 44 {
                    activeMorphPlatterPresRightX = max(activeMorphPlatterPresRightX, pClipped.maxX)
                }
                if let spring, bestRunningSpring == nil { bestRunningSpring = spring }
            }
            // 3. Frame-0 Wide Cross-Fade Morph (separate wide expanded bar & narrow minimized orb layers cross-fading)
            else if max(pInBand ? pClipped.maxX : 0, mInBand ? mClipped.maxX : 0) >= winW * 0.58 && abs(pAlpha - mAlpha) > 0.08 {
                if mAlpha < 0.16 && pAlpha > 0.24 && detectedMorphDirection == 0 {
                    detectedMorphDirection = 1
                    if let spring, bestRunningSpring == nil { bestRunningSpring = spring }
                } else if mAlpha > 0.68 && pAlpha < 0.56 && detectedMorphDirection == 0 {
                    detectedMorphDirection = -1
                    if let spring, bestRunningSpring == nil { bestRunningSpring = spring }
                }
            }

            // Exclude single left-tab UIControl (~84pt wide when expanded) from spoofing a 49pt minimized orb
            let isSingleExpandedTabControl = (view is UIControl) && maxW > 68 && maxW < winW * 0.36
            if !isSingleExpandedTabControl {
                if mInBand && mAlpha >= 0.20 && (mClipped.width >= winW * 0.48 || (mClipped.width >= 38 && mClipped.maxX <= 114)) {
                    widestBarModelRightX = max(widestBarModelRightX, mClipped.maxX)
                }
                if pInBand && pAlpha >= 0.18 && (pClipped.width >= winW * 0.48 || (pClipped.width >= 38 && pClipped.maxX <= 114) || abs(mClipped.width - pClipped.width) >= 6) {
                    widestBarPresRightX = max(widestBarPresRightX, pClipped.maxX)
                }
            }
        }

        func inspectLayerTree(
            _ layer: CALayer,
            parentModelRect: CGRect,
            parentModelBounds: CGRect,
            parentModelAlpha: CGFloat,
            parentModelClip: CGRect,
            parentPresRect: CGRect,
            parentPresBounds: CGRect,
            parentPresAlpha: CGFloat,
            parentPresClip: CGRect,
            depth: Int
        ) {
            guard depth <= 6, !layer.isHidden else { return }
            let layerSpring = Self.extractGeometrySpring(from: layer)
            if let layerSpring, bestRunningSpring == nil { bestRunningSpring = layerSpring }

            let pres = layer.presentation()
            let mOp = CGFloat(layer.opacity)
            let pOp = CGFloat(pres?.opacity ?? layer.opacity)
            let effMOp = (layer.speed <= 0.01) ? pOp : mOp
            let mScaleZero = minScale2D(layer.transform) < 0.26
            let pScaleZero = minScale2D(pres?.transform ?? layer.transform) < 0.26
            let cumMAlpha = parentModelAlpha * (mScaleZero ? 0 : effMOp)
            let cumPAlpha = parentPresAlpha * (pScaleZero ? 0 : pOp)
            if cumMAlpha <= 0.04 && cumPAlpha <= 0.04 { return }

            let mRect = mapChildRect(frame: layer.frame, parentRectInWin: parentModelRect, parentBounds: parentModelBounds)
            let pRect = mapChildRect(frame: pres?.frame ?? layer.frame, parentRectInWin: parentPresRect, parentBounds: parentPresBounds)
            let mClipped = clipRect(mRect, to: parentModelClip)
            let pClipped = clipRect(pRect, to: parentPresClip)

            var nextMClip = layer.masksToBounds ? mClipped : parentModelClip
            var nextPClip = layer.masksToBounds ? pClipped : parentPresClip
            if let mask = layer.mask {
                let maskSpring = Self.extractGeometrySpring(from: mask)
                if let maskSpring, bestRunningSpring == nil { bestRunningSpring = maskSpring }
                let mp = mask.presentation()
                let mMaskRect = mapChildRect(frame: mask.frame, parentRectInWin: mRect, parentBounds: layer.bounds)
                let pMaskRect = mapChildRect(frame: mp?.frame ?? mask.frame, parentRectInWin: pRect, parentBounds: pres?.bounds ?? layer.bounds)
                nextMClip = clipRect(nextMClip, to: mMaskRect)
                nextPClip = clipRect(nextPClip, to: pMaskRect)
                inspectChromeElementGeometry(
                    view: nil,
                    layer: mask,
                    mClipped: mMaskRect,
                    pClipped: pMaskRect,
                    mAlpha: cumMAlpha,
                    pAlpha: cumPAlpha,
                    spring: maskSpring ?? layerSpring
                )
            }

            if let textLayer = layer as? CATextLayer, textLayer.string != nil {
                if cumMAlpha >= 0.42 && inBottomBand(mClipped)
                    && mClipped.width >= 5 && mClipped.width <= winW * 0.45
                    && mClipped.height >= 5 && mClipped.height <= 38 {
                    modelLabelMidXs.append(mClipped.midX)
                    if mClipped.minX >= 104 { rightSideModelItemMidXs.append(mClipped.midX) }
                }
                if cumPAlpha >= 0.35 && inBottomBand(pClipped)
                    && pClipped.width >= 5 && pClipped.width <= winW * 0.45
                    && pClipped.height >= 5 && pClipped.height <= 38 {
                    presLabelMidXs.append(pClipped.midX)
                    if pClipped.minX >= 104 { rightSidePresItemMaxX = max(rightSidePresItemMaxX, pClipped.maxX) }
                }
            } else {
                inspectChromeElementGeometry(
                    view: nil,
                    layer: layer,
                    mClipped: mClipped,
                    pClipped: pClipped,
                    mAlpha: cumMAlpha,
                    pAlpha: cumPAlpha,
                    spring: layerSpring
                )
            }

            if depth < 6, let subs = layer.sublayers {
                let pBounds = pres?.bounds ?? layer.bounds
                for sub in subs where !(sub.delegate is UIView) {
                    inspectLayerTree(
                        sub,
                        parentModelRect: mRect,
                        parentModelBounds: layer.bounds,
                        parentModelAlpha: cumMAlpha,
                        parentModelClip: nextMClip,
                        parentPresRect: pRect,
                        parentPresBounds: pBounds,
                        parentPresAlpha: cumPAlpha,
                        parentPresClip: nextPClip,
                        depth: depth + 1
                    )
                }
            }
        }

        func inspectViewTree(
            _ view: UIView,
            parentModelRect: CGRect,
            parentModelBounds: CGRect,
            parentModelAlpha: CGFloat,
            parentModelClip: CGRect,
            parentPresRect: CGRect,
            parentPresBounds: CGRect,
            parentPresAlpha: CGFloat,
            parentPresClip: CGRect,
            depth: Int
        ) {
            guard depth <= 12, !view.isHidden else { return }
            let viewID = ObjectIdentifier(view)
            // Immediately prune the entire app content VC view hierarchy in O(1)!
            if contentRootIDs.contains(viewID) { return }
            let isContentAncestorWrapper = contentAncestorIDs.contains(viewID)

            let layer = view.layer
            let viewSpring = isContentAncestorWrapper ? nil : Self.extractGeometrySpring(from: layer)
            if let viewSpring, bestRunningSpring == nil { bestRunningSpring = viewSpring }

            let pres = layer.presentation()
            let mOp = CGFloat(layer.opacity)
            let pOp = CGFloat(pres?.opacity ?? layer.opacity)
            let effMOp = (layer.speed <= 0.01) ? pOp : mOp
            let mScaleZero = minScale2D(layer.transform) < 0.26
            let pScaleZero = minScale2D(pres?.transform ?? layer.transform) < 0.26
            let cumMAlpha = parentModelAlpha * (mScaleZero ? 0 : effMOp)
            let cumPAlpha = parentPresAlpha * (pScaleZero ? 0 : pOp)
            if cumMAlpha <= 0.04 && cumPAlpha <= 0.04 { return }

            let mBounds = view.bounds
            let pBounds = pres?.bounds ?? mBounds
            let mRect: CGRect
            let pRect: CGRect
            if depth == 0 {
                mRect = parentModelRect
                pRect = parentPresRect
            } else {
                mRect = mapChildRect(frame: view.frame, parentRectInWin: parentModelRect, parentBounds: parentModelBounds)
                pRect = mapChildRect(frame: pres?.frame ?? view.frame, parentRectInWin: parentPresRect, parentBounds: parentPresBounds)
            }
            let mClipped = clipRect(mRect, to: parentModelClip)
            let pClipped = clipRect(pRect, to: parentPresClip)

            let clips = view.clipsToBounds || layer.masksToBounds
            var nextMClip = clips ? mClipped : parentModelClip
            var nextPClip = clips ? pClipped : parentPresClip
            if !isContentAncestorWrapper, let mask = layer.mask {
                let maskSpring = Self.extractGeometrySpring(from: mask)
                if let maskSpring, bestRunningSpring == nil { bestRunningSpring = maskSpring }
                let mp = mask.presentation()
                let mMaskRect = mapChildRect(frame: mask.frame, parentRectInWin: mRect, parentBounds: mBounds)
                let pMaskRect = mapChildRect(frame: mp?.frame ?? mask.frame, parentRectInWin: pRect, parentBounds: pBounds)
                nextMClip = clipRect(nextMClip, to: mMaskRect)
                nextPClip = clipRect(nextPClip, to: pMaskRect)
                inspectChromeElementGeometry(
                    view: nil,
                    layer: mask,
                    mClipped: mMaskRect,
                    pClipped: pMaskRect,
                    mAlpha: cumMAlpha,
                    pAlpha: cumPAlpha,
                    spring: maskSpring ?? viewSpring
                )
            }

            if !isContentAncestorWrapper {
                if let label = view as? UILabel,
                   let txt = label.text,
                   !txt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    if cumMAlpha >= 0.42 && inBottomBand(mClipped)
                        && mClipped.width >= 5 && mClipped.width <= winW * 0.45
                        && mClipped.height >= 5 && mClipped.height <= 38 {
                        modelLabelMidXs.append(mClipped.midX)
                        if mClipped.minX >= 104 { rightSideModelItemMidXs.append(mClipped.midX) }
                    }
                    if cumPAlpha >= 0.35 && inBottomBand(pClipped)
                        && pClipped.width >= 5 && pClipped.width <= winW * 0.45
                        && pClipped.height >= 5 && pClipped.height <= 38 {
                        presLabelMidXs.append(pClipped.midX)
                        if pClipped.minX >= 104 { rightSidePresItemMaxX = max(rightSidePresItemMaxX, pClipped.maxX) }
                    }
                } else if let iv = view as? UIImageView,
                          (iv.image != nil || layer.contents != nil) {
                    if cumMAlpha >= 0.42 && inBottomBand(mClipped)
                        && mClipped.width >= 8 && mClipped.width <= 48
                        && mClipped.height >= 8 && mClipped.height <= 48 {
                        modelIconMidXs.append(mClipped.midX)
                        if mClipped.minX >= 104 { rightSideModelItemMidXs.append(mClipped.midX) }
                    }
                    if cumPAlpha >= 0.35 && inBottomBand(pClipped)
                        && pClipped.width >= 8 && pClipped.width <= 48
                        && pClipped.height >= 8 && pClipped.height <= 48 {
                        presIconMidXs.append(pClipped.midX)
                        if pClipped.minX >= 104 { rightSidePresItemMaxX = max(rightSidePresItemMaxX, pClipped.maxX) }
                    }
                } else {
                    inspectChromeElementGeometry(
                        view: view,
                        layer: layer,
                        mClipped: mClipped,
                        pClipped: pClipped,
                        mAlpha: cumMAlpha,
                        pAlpha: cumPAlpha,
                        spring: viewSpring
                    )
                }

                if let sublayers = layer.sublayers {
                    for sub in sublayers where !(sub.delegate is UIView) {
                        inspectLayerTree(
                            sub,
                            parentModelRect: mRect,
                            parentModelBounds: mBounds,
                            parentModelAlpha: cumMAlpha,
                            parentModelClip: nextMClip,
                            parentPresRect: pRect,
                            parentPresBounds: pBounds,
                            parentPresAlpha: cumPAlpha,
                            parentPresClip: nextPClip,
                            depth: 0
                        )
                    }
                }
            }

            if depth < 12 {
                for sub in view.subviews {
                    inspectViewTree(
                        sub,
                        parentModelRect: mRect,
                        parentModelBounds: mBounds,
                        parentModelAlpha: cumMAlpha,
                        parentModelClip: nextMClip,
                        parentPresRect: pRect,
                        parentPresBounds: pBounds,
                        parentPresAlpha: cumPAlpha,
                        parentPresClip: nextPClip,
                        depth: depth + 1
                    )
                }
            }
        }

        let tbcRectInWin = tbcView.convert(tbcView.bounds, to: win)
        inspectViewTree(
            tbcView,
            parentModelRect: tbcRectInWin,
            parentModelBounds: tbcView.bounds,
            parentModelAlpha: 1.0,
            parentModelClip: fullWindowRect,
            parentPresRect: tbcRectInWin,
            parentPresBounds: tbcView.bounds,
            parentPresAlpha: 1.0,
            parentPresClip: fullWindowRect,
            depth: 0
        )

        func distinctHorizontalSlots(_ xs: [CGFloat]) -> (count: Int, span: CGFloat) {
            guard !xs.isEmpty else { return (0, 0) }
            let sorted = xs.sorted()
            var clusters: [CGFloat] = [sorted[0]]
            for x in sorted.dropFirst() {
                if x - clusters[clusters.count - 1] >= 32.0 {
                    clusters.append(x)
                }
            }
            let span = (clusters.last ?? 0) - (clusters.first ?? 0)
            return (clusters.count, span)
        }

        let minSpan = winW * 0.36
        let modelLabelSlots = distinctHorizontalSlots(modelLabelMidXs)
        let presLabelSlots = distinctHorizontalSlots(presLabelMidXs)
        let modelIconSlots = distinctHorizontalSlots(modelIconMidXs)
        let presIconSlots = distinctHorizontalSlots(presIconMidXs)
        let rightModelSlots = distinctHorizontalSlots(rightSideModelItemMidXs)

        let modelHasMultiLabels = modelLabelSlots.count >= 3 && modelLabelSlots.span >= minSpan
        let presHasMultiLabels = presLabelSlots.count >= 3 && presLabelSlots.span >= minSpan
        let modelHasMultiIcons = modelIconSlots.count >= 3 && modelIconSlots.span >= minSpan
        let presHasMultiIcons = presIconSlots.count >= 3 && presIconSlots.span >= minSpan
        let modelHasRightTabItems = rightModelSlots.count >= 2

        let leftProbeXs: [CGFloat] = [46, 54, 38]
        let leftHitX = leftProbeXs.first(where: { columnHitsChrome(winX: $0) })
        let rightProbeXs: [CGFloat] = [winW * 0.44, winW * 0.62, winW * 0.82]
        let rightHitCount = rightProbeXs.filter { columnHitsChrome(winX: $0) }.count

        if rightHitCount >= 2 && detectedMorphDirection == 0 {
            if modelHasRightTabItems { calibratedHasRightSideTabItems = true }
            if modelHasMultiLabels && presHasMultiLabels { calibratedHasMultiSlotLabels = true }
            if modelHasMultiIcons && presHasMultiIcons { calibratedHasMultiSlotIcons = true }
        }

        let liveHitRightX: CGFloat = {
            guard leftHitX != nil || rightHitCount > 0 else { return 0 }
            var lo: CGFloat = leftHitX ?? 52.0
            var hi: CGFloat = winW - 14.0
            if columnHitsChrome(winX: hi) {
                return hi
            }
            for _ in 0..<5 {
                let mid = (lo + hi) * 0.5
                if columnHitsChrome(winX: mid) {
                    lo = mid
                } else {
                    hi = mid
                }
            }
            return lo
        }()

        let expRefRightX = max(winW - 36.0, (cachedExpandedPlatter?.maxX ?? (winW - 20.0)))
        let minRefRightX = min(104.0, max(70.0, (cachedMinimizedOrbPlatter?.maxX ?? 76.0)))

        let presPlatterRightX = max(
            activeMorphPlatterPresRightX > 0 ? activeMorphPlatterPresRightX : widestBarPresRightX,
            rightSidePresItemMaxX
        )
        if presPlatterRightX >= minRefRightX - 4.0 && presPlatterRightX <= expRefRightX + 8.0 && expRefRightX > minRefRightX + 40.0 {
            liveObservedNavbarPresRightX = presPlatterRightX
            let norm = (presPlatterRightX - minRefRightX) / (expRefRightX - minRefRightX)
            liveObservedPresProgress = 1.0 - min(1.0, max(0.0, norm))
        }

        let effectiveLiveRightX = presPlatterRightX > 40 ? presPlatterRightX : liveHitRightX
        let prevRightX = lastObservedChromeRightX
        if effectiveLiveRightX > 0 {
            lastObservedChromeRightX = effectiveLiveRightX
            minObservedChromeRightX = min(minObservedChromeRightX, effectiveLiveRightX)
            maxObservedChromeRightX = max(maxObservedChromeRightX, effectiveLiveRightX)
        }

        let inForcedExpandGrace = CACurrentMediaTime() < forcedExpandLockUntil

        let targetMinimized: Bool
        if inForcedExpandGrace {
            targetMinimized = false
        } else if detectedMorphDirection == 1 {
            targetMinimized = true
        } else if detectedMorphDirection == -1 {
            targetMinimized = false
        } else if widestBarModelRightX >= 42 && widestBarModelRightX <= 116 && !modelHasRightTabItems {
            targetMinimized = true
        } else if widestBarModelRightX >= winW * 0.62 && (!calibratedHasRightSideTabItems || modelHasRightTabItems) {
            targetMinimized = false
        } else if calibratedHasRightSideTabItems {
            targetMinimized = !modelHasRightTabItems
        } else if calibratedHasMultiSlotLabels {
            if !modelHasMultiLabels || (!isTabBarMinimized && presLabelSlots.count <= 1) {
                targetMinimized = true
            } else if modelHasMultiLabels {
                targetMinimized = false
            } else {
                targetMinimized = isTabBarMinimized
            }
        } else if calibratedHasMultiSlotIcons {
            if !modelHasMultiIcons || (!isTabBarMinimized && presIconSlots.count <= 1) {
                targetMinimized = true
            } else if modelHasMultiIcons {
                targetMinimized = false
            } else {
                targetMinimized = isTabBarMinimized
            }
        } else if !isTabBarMinimized {
            if leftHitX != nil && rightHitCount == 0 {
                targetMinimized = true
            } else if effectiveLiveRightX > 40 && prevRightX > 0 && effectiveLiveRightX <= expRefRightX - 10.0 && effectiveLiveRightX < prevRightX - 2.0 {
                targetMinimized = true
            } else {
                targetMinimized = false
            }
        } else {
            if effectiveLiveRightX >= max(minRefRightX, minObservedChromeRightX) + 10.0 && (prevRightX == 0 || effectiveLiveRightX > prevRightX + 2.0 || rightHitCount >= 2) {
                targetMinimized = false
            } else {
                targetMinimized = true
            }
        }

        if targetMinimized != isTabBarMinimized {
            if targetMinimized {
                minObservedChromeRightX = effectiveLiveRightX > 0 ? effectiveLiveRightX : 9999
            } else {
                maxObservedChromeRightX = effectiveLiveRightX
            }
        }

        // Run 2pt edge calibration AT MOST ONCE per window size
        if !targetMinimized && rightHitCount >= 2 && (cachedExpandedPlatter == nil || calibratedExpandedWindowSize != winSize) {
            var scannedMinX: CGFloat? = nil
            var x: CGFloat = 12
            while x <= 40 {
                if hitsTabBarChrome(winX: x, winY: baseY) { scannedMinX = x; break }
                x += 2
            }
            var scannedMaxX: CGFloat? = nil
            x = winW - 12
            while x >= winW - 40 {
                if hitsTabBarChrome(winX: x, winY: baseY) { scannedMaxX = x; break }
                x -= 2
            }
            let midX = winW * 0.5
            var scannedMinY: CGFloat? = nil
            var y: CGFloat = baseY - 38
            while y <= baseY {
                if hitsTabBarChrome(winX: midX, winY: y) { scannedMinY = y; break }
                y += 2
            }
            var scannedMaxY: CGFloat? = nil
            y = baseY + 38
            while y >= baseY {
                if hitsTabBarChrome(winX: midX, winY: y) { scannedMaxY = y; break }
                y -= 2
            }
            if let lx = scannedMinX, let rx = scannedMaxX, let ty = scannedMinY, let by = scannedMaxY {
                let w = rx - lx
                let h = by - ty
                if w >= winW * 0.65 && h >= 44 && h <= 72 {
                    cachedExpandedPlatter = CGRect(x: lx, y: ty, width: w, height: h)
                    calibratedExpandedWindowSize = winSize
                }
            }
        } else if targetMinimized && rightHitCount == 0 && (cachedMinimizedOrbPlatter == nil || calibratedMinimizedWindowSize != winSize) {
            let seedX = leftHitX ?? 50.0
            var scannedMinX: CGFloat? = nil
            var x: CGFloat = 12
            while x <= seedX {
                if hitsTabBarChrome(winX: x, winY: baseY) { scannedMinX = x; break }
                x += 2
            }
            var scannedMaxX: CGFloat? = nil
            x = 112
            while x >= seedX {
                if hitsTabBarChrome(winX: x, winY: baseY) { scannedMaxX = x; break }
                x -= 2
            }
            if let lx = scannedMinX, let rx = scannedMaxX {
                let midX = (lx + rx) * 0.5
                var scannedMinY: CGFloat? = nil
                var y: CGFloat = baseY - 36
                while y <= baseY {
                    if hitsTabBarChrome(winX: midX, winY: y) { scannedMinY = y; break }
                    y += 2
                }
                var scannedMaxY: CGFloat? = nil
                y = baseY + 36
                while y >= baseY {
                    if hitsTabBarChrome(winX: midX, winY: y) { scannedMaxY = y; break }
                    y -= 2
                }
                if let ty = scannedMinY, let by = scannedMaxY {
                    let w = rx - lx
                    let h = by - ty
                    if lx >= 10 && lx <= 42 && w >= 38 && w <= 86 && h >= 40 && h <= 64 {
                        cachedMinimizedOrbPlatter = CGRect(x: lx, y: ty, width: w, height: h)
                        calibratedMinimizedWindowSize = winSize
                    }
                }
            }
        }

        // Calibrated iOS 27.2.1 pixel-measured defaults (iPhone 13 390×844pt, rawBottom = 34pt)
        let defaultExpRect = CGRect(x: 20.0, y: baseY - 30.5, width: max(200, winW - 40.0), height: 61.0)
        let defaultMinOrbRect = CGRect(x: 27.0, y: baseY - 24.5, width: 49.0, height: 49.0)
        let expRect = cachedExpandedPlatter ?? defaultExpRect
        let minRect = cachedMinimizedOrbPlatter ?? defaultMinOrbRect

        let expBarH: CGFloat = 48.0
        let expLeadX: CGFloat = max(16, min(28, expRect.minX))
        let expTrailX: CGFloat = min(winW - 16, max(winW - 28, expRect.maxX))
        let expCenterY: CGFloat = expRect.minY - 10.0 - expBarH * 0.5

        let minBarH: CGFloat = min(54.0, max(47.0, round(minRect.height)))
        let minLeadX: CGFloat = round(minRect.maxX + 10.0)
        let minTrailX: CGFloat = round(winW - minRect.minX)
        let minCenterY: CGFloat = round(minRect.midY)

        let targetU: CGFloat = targetMinimized ? 1.0 : 0.0
        let nextBarH: CGFloat = targetMinimized ? minBarH : expBarH
        let nextLeadX: CGFloat = targetMinimized ? minLeadX : expLeadX
        let nextTrailX: CGFloat = targetMinimized ? minTrailX : expTrailX
        let nextCenterY: CGFloat = targetMinimized ? minCenterY : expCenterY
        let nextNoticeCenterY: CGFloat = (targetMinimized ? minRect.minY : expRect.minY) - 10.0 - 23.0
        let nextExpandedClearance = min(110.0, max(58.0, round(winH - expRect.minY + 10.0)))

        let minimizedStateChanged = (targetMinimized != isTabBarMinimized)
            || (targetMinimized != dockHorizontalMinimized)
            || (targetMinimized != dockVerticalMinimized)
        let hasMeaningfulDelta = !hasSampledGeometryOnce
            || minimizedStateChanged
            || abs(winW - windowWidth) >= 0.5
            || abs(winH - windowHeight) >= 0.5
            || abs(expLeadX - expandedLeadXInWindow) >= 0.5
            || abs(expTrailX - expandedTrailXInWindow) >= 0.5
            || abs(expCenterY - expandedCenterYInWindow) >= 0.5
            || abs(expBarH - expandedBarHeight) >= 0.5
            || abs(minLeadX - minimizedLeadXInWindow) >= 0.5
            || abs(minTrailX - minimizedTrailXInWindow) >= 0.5
            || abs(minCenterY - minimizedCenterYInWindow) >= 0.5
            || abs(minBarH - minimizedBarHeight) >= 0.5
            || abs(nextLeadX - dockLeadXInWindow) >= 0.5
            || abs(nextTrailX - dockTrailXInWindow) >= 0.5
            || abs(nextCenterY - dockCenterYInWindow) >= 0.5
            || abs(nextBarH - dockBarHeight) >= 0.5

        if hasMeaningfulDelta {
            self.windowWidth = winW
            self.windowHeight = winH
            self.expandedLeadXInWindow = expLeadX
            self.expandedTrailXInWindow = expTrailX
            self.expandedCenterYInWindow = expCenterY
            self.expandedBarHeight = expBarH
            self.minimizedLeadXInWindow = minLeadX
            self.minimizedTrailXInWindow = minTrailX
            self.minimizedCenterYInWindow = minCenterY
            self.minimizedBarHeight = minBarH
            self.noticeCenterYInWindow = nextNoticeCenterY
            self.expandedClearanceFromBottom = nextExpandedClearance

            if !hasSampledGeometryOnce {
                self.hasSampledGeometryOnce = true
                self.dockLeadXInWindow = nextLeadX
                self.dockTrailXInWindow = nextTrailX
                self.dockCenterYInWindow = nextCenterY
                self.dockBarHeight = nextBarH
                self.tabBarMorphProgress = targetU
                self.isTabBarMinimized = targetMinimized
                self.dockHorizontalMinimized = targetMinimized
                self.dockVerticalMinimized = targetMinimized
                self.snapDockSimulationToRestingTarget(minimized: targetMinimized)
                let targetS: CGFloat = (isTabBarHidden || UIDevice.current.userInterfaceIdiom == .pad) ? 1.0 : 0.0
                liveDockHost?.applyLiveChromeFrame(
                    rootDockLeadX: simDockLeadX,
                    rootDockTrailX: simDockTrailX,
                    rootDockCenterY: simDockCenterY,
                    rootDockHeight: simDockHeight,
                    subpageProgress: springSubpageS,
                    isMinimizedTarget: targetMinimized,
                    isNavbarHiddenTarget: targetS >= 0.5
                )
            } else if minimizedStateChanged {
                commitMinimizedTargetChange(targetMinimized, extractedSpring: bestRunningSpring)
            } else {
                self.dockLeadXInWindow = nextLeadX
                self.dockTrailXInWindow = nextTrailX
                self.dockCenterYInWindow = nextCenterY
                self.dockBarHeight = nextBarH
                if !isCoupledPhysicsInMotion {
                    self.snapDockSimulationToRestingTarget(minimized: targetMinimized)
                }
            }
            return true
        }
        return mutated
    }
}

enum QuranTabBarAnimator {
    @MainActor
    fileprivate(set) static var isStoreSubscreenActive: Bool = false

    @MainActor
    static func activeNavigationStackDepth(in tbc: UITabBarController, fallbackVC: UIViewController? = nil) -> Int {
        if let nav = fallbackVC?.navigationController {
            return nav.viewControllers.count
        }
        var maxDepth = 1
        func search(_ vc: UIViewController?) {
            guard let vc else { return }
            if let nav = vc as? UINavigationController {
                maxDepth = max(maxDepth, nav.viewControllers.count)
            }
            for child in vc.children {
                search(child)
            }
        }
        search(tbc.selectedViewController)
        return maxDepth
    }

    @MainActor
    static func syncStoreSubscreenState(_ insideSubscreen: Bool, animated: Bool = true) {
        isStoreSubscreenActive = insideSubscreen
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        for scene in scenes {
            for window in scene.windows where window.isKeyWindow || !window.isHidden {
                if let tbc = findTabBarController(from: window.rootViewController) {
                    if insideSubscreen {
                        applyHidden(true, on: tbc, animated: animated)
                    } else if activeNavigationStackDepth(in: tbc) <= 1 {
                        applyHidden(false, on: tbc, animated: animated)
                    } else {
                        applyHidden(true, on: tbc, animated: false)
                    }
                }
            }
        }
    }

    @MainActor
    static func setHidden(_ hidden: Bool, from vc: UIViewController, animated: Bool) {
        guard let tbc = vc.tabBarController ?? findEnclosingTabBarController(from: vc) else { return }
        if !hidden {
            let depth = activeNavigationStackDepth(in: tbc, fallbackVC: vc)
            guard !isStoreSubscreenActive && depth <= 1 else {
                applyHidden(true, on: tbc, animated: false)
                return
            }
        }
        applyHidden(hidden, on: tbc, animated: animated)
    }

    @MainActor
    static func forceRevealActiveTabBar(animated: Bool = true) {
        guard !isStoreSubscreenActive else { return }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        for scene in scenes {
            for window in scene.windows where window.isKeyWindow || !window.isHidden {
                if let tbc = findTabBarController(from: window.rootViewController) {
                    let depth = activeNavigationStackDepth(in: tbc)
                    if depth <= 1 {
                        applyHidden(false, on: tbc, animated: animated)
                    } else {
                        applyHidden(true, on: tbc, animated: false)
                    }
                }
            }
        }
    }

    @MainActor
    fileprivate static func findEnclosingTabBarController(from vc: UIViewController?) -> UITabBarController? {
        var cursor = vc?.parent
        while let current = cursor {
            if let tbc = current as? UITabBarController {
                return tbc
            }
            cursor = current.parent
        }
        if let win = vc?.viewIfLoaded?.window {
            return findTabBarController(from: win.rootViewController)
        }
        return nil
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

    /// Authoritative public UIKit `hitTest` check matching `QuranChromeOrchestrator`:
    /// Returns `true` when right-side tab slots hit tab bar chrome, `false` when only the left minimized orb hits chrome.
    fileprivate static func isTabBarCurrentlyExpanded(_ tabBar: UITabBar) -> Bool {
        if Thread.isMainThread,
           MainActor.assumeIsolated({ QuranChromeOrchestrator.shared.isTabBarMinimized }) {
            return false
        }
        guard let win = tabBar.window else { return true }
        var responder: UIResponder? = tabBar
        var tbcFound: UITabBarController? = nil
        while let r = responder {
            if let tbc = r as? UITabBarController {
                tbcFound = tbc
                break
            }
            responder = r.next
        }
        guard let tbc = tbcFound, let tbcView = tbc.view else { return true }
        let winW = win.bounds.width
        let winH = win.bounds.height
        guard winW > 220, winH > 320 else { return true }

        let contentRoots: [UIView] = (tbc.viewControllers ?? []).compactMap { $0.isViewLoaded ? $0.view : nil }
        let rawBottom = win.safeAreaInsets.bottom
        let baseY = winH - (rawBottom > 0 ? (rawBottom + 18.0) : 32.0)

        func hitsChrome(_ winX: CGFloat, _ winY: CGFloat) -> Bool {
            let pt = tbcView.convert(CGPoint(x: winX, y: winY), from: win)
            guard let hit = tbcView.hitTest(pt, with: nil), hit !== tbcView, hit !== tabBar else { return false }
            if hit.bounds.width >= winW - 10 || hit.bounds.height > 120 { return false }
            if contentRoots.contains(where: { hit === $0 || hit.isDescendant(of: $0) || $0.isDescendant(of: hit) }) { return false }
            return true
        }

        func colHits(_ winX: CGFloat) -> Bool {
            hitsChrome(winX, baseY) || hitsChrome(winX, baseY - 10.0) || hitsChrome(winX, baseY + 10.0)
        }

        let rightHits = [winW * 0.44, winW * 0.60, winW * 0.76, winW * 0.86].filter { colHits($0) }.count
        if rightHits >= 2 { return true }
        let leftHit = [36, 45, 52, 60, 68].contains { colHits(CGFloat($0)) }
        if leftHit && rightHits == 0 { return false }
        return true
    }

    fileprivate static func recordTouchDown(on tabBar: UITabBar) {
        if Thread.isMainThread,
           MainActor.assumeIsolated({ QuranChromeOrchestrator.shared.isTabBarMinimized }) {
            wasExpandedOnLastTouchDown = false
        } else {
            wasExpandedOnLastTouchDown = isTabBarCurrentlyExpanded(tabBar)
        }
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

    static func notifyExpandedTabReselected(index: Int) {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastBroadcastUptime > 0.18 else { return }
        lastBroadcastUptime = now
        haltDeceleratingVerticalScrollViews()
        NotificationCenter.default.post(
            name: .quranActiveTabReselected,
            object: nil,
            userInfo: ["index": index]
        )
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
        MainActor.assumeIsolated {
            QuranChromeOrchestrator.shared.wakeSampler(for: 0.90)
        }
        if let tbc = tabBarController {
            preTapSelectedIndex = tbc.selectedIndex
            QuranTabReselectBroadcaster.recordTouchDown(on: tbc.tabBar)
            wasExpandedBeforeTap = QuranTabReselectBroadcaster.wasExpandedOnLastTouchDown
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
        MainActor.assumeIsolated {
            QuranChromeOrchestrator.shared.wakeSampler(for: 0.90)
        }
        guard recognizer.state == .ended,
              let tbc = tabBarController else { return }
        let tabBar = tbc.tabBar
        let pt = recognizer.location(in: tabBar)
        guard tabBar.bounds.contains(pt) else { return }

        if !wasExpandedBeforeTap {
            // Tapped the minimized bottom-left [ 📖 ] orb -> force simultaneous expand at t = 0.000s!
            if pt.x <= 116 {
                MainActor.assumeIsolated {
                    QuranChromeOrchestrator.shared.handleMinimizedTabBarTapped()
                }
            }
            return
        }

        let tabCount = max(tbc.viewControllers?.count ?? 0, tabBar.items?.count ?? 0)
        guard tabCount > 1, tabBar.bounds.width > 180 else { return }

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
            guard let tbc = tabBarController ?? QuranTabBarAnimator.findEnclosingTabBarController(from: self) else { return }
            let depth = QuranTabBarAnimator.activeNavigationStackDepth(in: tbc, fallbackVC: self)
            guard depth <= 1 else {
                QuranTabBarAnimator.setHidden(true, from: self, animated: false)
                return
            }
            if let tc = transitionCoordinator, tc.isInteractive {
                // Interactive left-edge swipe-back: keep UITabBar hidden during drag so cancelled swipes never flash over subpages,
                // then smoothly reveal the instant the pop commits!
                tc.animate(alongsideTransition: nil) { [weak self] ctx in
                    guard let self else { return }
                    if ctx.isCancelled {
                        QuranTabBarAnimator.setHidden(true, from: self, animated: false)
                    } else {
                        QuranTabBarAnimator.setHidden(false, from: self, animated: true)
                    }
                }
            } else if !QuranTabBarAnimator.isStoreSubscreenActive {
                QuranTabBarAnimator.setHidden(false, from: self, animated: animated)
            }
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            installTabReselectObserverIfNeeded()
            guard let tbc = tabBarController ?? QuranTabBarAnimator.findEnclosingTabBarController(from: self) else { return }
            let depth = QuranTabBarAnimator.activeNavigationStackDepth(in: tbc, fallbackVC: self)
            if depth <= 1 && !QuranTabBarAnimator.isStoreSubscreenActive {
                QuranTabBarAnimator.setHidden(false, from: self, animated: animated)
            } else {
                QuranTabBarAnimator.setHidden(true, from: self, animated: false)
            }
        }

        override func viewSafeAreaInsetsDidChange() {
            super.viewSafeAreaInsetsDidChange()
            QuranChromeOrchestrator.shared.handleRootSafeAreaOrLayoutChanged()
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
            enforceSubscreenTabBarHidden(animated: false)
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            attachIfNeeded()
            enforceSubscreenTabBarHidden(animated: animated)
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            attachIfNeeded()
            enforceSubscreenTabBarHidden(animated: false)
        }

        private func enforceSubscreenTabBarHidden(animated: Bool) {
            guard let nav = navigationController else { return }
            // Ensure the pushed hosting view controller inside UINavigationController hides the bottom bar
            var cursor: UIViewController? = self
            while let current = cursor, current.parent !== nav {
                cursor = current.parent
            }
            if let directChild = cursor,
               let idx = nav.viewControllers.firstIndex(of: directChild),
               idx >= 1 {
                directChild.hidesBottomBarWhenPushed = true
            }
            if nav.viewControllers.count > 1 {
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
        let wasHidden = isHidden
        if wasHidden {
            isHidden = false
            enforceProgressiveVariableBlur()
        }
        alpha = clamped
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

        if let filter = variableBlurFilter ?? Self.makeVariableBlurFilter(),
           let maskImage = Self.sharedTopDownMaskImage {
            variableBlurFilter = filter
            // Configure CAFilter once and modulate alpha via GPU opacity — avoids tearing down CABackdropLayer on every scroll frame!
            if (backdropLayer.filters?.count != 1) || ((backdropLayer.filters?.first as AnyObject?) !== filter) {
                filter.setValue(Double(maxBlurRadius), forKey: "inputRadius")
                filter.setValue(maskImage, forKey: "inputMaskImage")
                filter.setValue(true, forKey: "inputNormalizeEdges")
                backdropLayer.filters = [filter]
                backdropLayer.mask = nil
                layer.mask = nil
            }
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
    var syncsRootTabBar: Bool = false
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
                guard syncsRootTabBar else { return }
                if phase != .idle {
                    QuranChromeOrchestrator.shared.keepAliveDuringRootScroll()
                } else {
                    QuranChromeOrchestrator.shared.wakeSampler(for: 0.65)
                }
            }
            .onScrollGeometryChange(for: StatusBarScrollMetrics.self) { geo in
                let y = max(0.0, geo.contentOffset.y + geo.contentInsets.top)
                let step: Int = {
                    if y <= 1.5 { return 0 }
                    let normalized = min(1.0, (y - 1.5) / 28.0)
                    return Int((normalized * 16.0).rounded())
                }()
                let range = syncsRootTabBar
                    ? max(0.0, geo.contentSize.height + geo.contentInsets.top + geo.contentInsets.bottom - geo.containerSize.height)
                    : 0.0
                return StatusBarScrollMetrics(
                    blurStep: step,
                    pixelY: syncsRootTabBar ? Int(y.rounded()) : step,
                    scrollableRange: syncsRootTabBar ? Int(range.rounded()) : 0
                )
            } action: { oldMetrics, metrics in
                if syncsRootTabBar {
                    QuranChromeOrchestrator.shared.keepAliveDuringRootScroll()
                }
                if metrics.blurStep != oldMetrics.blurStep {
                    let next = CGFloat(metrics.blurStep) / 16.0
                    if abs(next - scrollBlurProgress) > 0.01 {
                        scrollBlurProgress = next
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

