import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass
import CoreImage
import CoreImage.CIFilterBuiltins
import AudioToolbox

// MARK: - Canonical Single-Source App Version & Build Identifier

enum QuranAppVersion {
    static var marketing: String {
        let raw = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "4.9.44" : raw
    }

    static var build: String {
        let raw = (Bundle.main.infoDictionary?["CFBundleVersion"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "93" : raw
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

enum AppMotion {
    /// Interruptible, velocity-preserving iOS 26 / 27 Liquid Glass interactive springs.
    static let glassPress = Animation.spring(duration: 0.26, bounce: 0.16)
    static let glassMorph = Animation.spring(duration: 0.38, bounce: 0.12)
    static let wheelSnap = Animation.spring(duration: 0.34, bounce: 0.08)
    static let microSettle = Animation.spring(duration: 0.22, bounce: 0.04)
}

// MARK: - Thermal-Smart & Power-Aware Compositor Policy (100% Preserves Native Liquid Glass!)

@MainActor
final class PerformancePolicyManager: ObservableObject {
    static let shared = PerformancePolicyManager()

    @Published private(set) var thermalState: ProcessInfo.ThermalState
    @Published private(set) var isLowPowerModeEnabled: Bool

    /// Native Liquid Glass refraction stays 100% active at all times; only non-essential continuous 24fps ambient loops pause under thermal/battery pressure.
    var allowsContinuousAmbientShaders: Bool {
        !isLowPowerModeEnabled && thermalState != .serious && thermalState != .critical
    }

    private init() {
        let info = ProcessInfo.processInfo
        self.thermalState = info.thermalState
        self.isLowPowerModeEnabled = info.isLowPowerModeEnabled

        NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshPolicyState()
            }
        }
        NotificationCenter.default.addObserver(
            forName: Notification.Name.NSProcessInfoPowerStateDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshPolicyState()
            }
        }
    }

    private func refreshPolicyState() {
        let info = ProcessInfo.processInfo
        let nextThermal = info.thermalState
        let nextLowPower = info.isLowPowerModeEnabled
        if thermalState != nextThermal {
            thermalState = nextThermal
        }
        if isLowPowerModeEnabled != nextLowPower {
            isLowPowerModeEnabled = nextLowPower
        }
    }
}

// MARK: - Zero-Allocation Static DateFormatter Cache

@MainActor
enum QuranCachedDateFormatter {
    private static var formatCache: [String: DateFormatter] = [:]
    private static var mediumStyleCache: [String: DateFormatter] = [:]

    static let isoDayParser: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static let isoMonthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM"
        return f
    }()

    static func formatter(format: String, localeID: String) -> DateFormatter {
        let key = "\(localeID)|\(format)"
        if let cached = formatCache[key] {
            return cached
        }
        let f = DateFormatter()
        f.locale = Locale(identifier: localeID)
        f.dateFormat = format
        formatCache[key] = f
        return f
    }

    static func string(from date: Date, format: String, localeID: String) -> String {
        formatter(format: format, localeID: localeID).string(from: date)
    }

    static func mediumDate(from date: Date, localeID: String) -> String {
        if let cached = mediumStyleCache[localeID] {
            return cached.string(from: date)
        }
        let f = DateFormatter()
        f.locale = Locale(identifier: localeID)
        f.dateStyle = .medium
        f.timeStyle = .none
        mediumStyleCache[localeID] = f
        return f.string(from: date)
    }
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
        let delta = min(0.052, 0.038 * scaleIntensity)

        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(pressed ? (1.0 - delta) : 1.0)
            .animation(
                pressed
                    ? .interactiveSpring(response: 0.13, dampingFraction: 0.80)
                    : .spring(duration: 0.21, bounce: 0.14),
                value: pressed
            )
    }
}

struct QuranElasticCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(pressed ? 0.985 : 1.0)
            .animation(
                pressed
                    ? .interactiveSpring(response: 0.13, dampingFraction: 0.82)
                    : .spring(duration: 0.22, bounce: 0.12),
                value: pressed
            )
    }
}

// MARK: - Strict @MainActor Tactile Haptics (Pre-Warmed Taptic Engine for 0ms Button Tap Response)

@MainActor
enum QuranHaptics {
    private static let lightGen = UIImpactFeedbackGenerator(style: .light)
    private static let softGen = UIImpactFeedbackGenerator(style: .soft)
    private static let mediumGen = UIImpactFeedbackGenerator(style: .medium)
    private static let rigidGen = UIImpactFeedbackGenerator(style: .rigid)
    private static let heavyGen = UIImpactFeedbackGenerator(style: .heavy)
    private static let selectionGen = UISelectionFeedbackGenerator()
    private static let notifGen = UINotificationFeedbackGenerator()

    static func prepareSlider() {
        lightGen.prepare()
        rigidGen.prepare()
        softGen.prepare()
        mediumGen.prepare()
        selectionGen.prepare()
        notifGen.prepare()
    }

    static func prewarmAll() {
        guard isForegroundActive else { return }
        lightGen.prepare()
        softGen.prepare()
        mediumGen.prepare()
        rigidGen.prepare()
        selectionGen.prepare()
    }

    private static var lastWheelDetentTimestamp: CFTimeInterval = 0

    static func themeSliderDetent() {
        wheelDetent(velocityFactor: 0.35)
    }

    /// Crisp, physical mechanical Taptic detent felt distinctly on every wheel picker notch (during both finger drag and inertial spin).
    static func wheelDetent(velocityFactor: CGFloat = 0.0) {
        guard isForegroundActive else { return }
        let now = CACurrentMediaTime()
        guard now - lastWheelDetentTimestamp >= 0.014 else { return }
        lastWheelDetentTimestamp = now
        let clampedVel = min(1.0, max(0.0, velocityFactor))
        selectionGen.selectionChanged()
        rigidGen.impactOccurred(intensity: min(0.94, 0.74 + clampedVel * 0.18))
        selectionGen.prepare()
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

    private static var isForegroundActive: Bool {
        UIApplication.shared.applicationState == .active
    }

    static func light() {
        guard isForegroundActive else { return }
        lightGen.impactOccurred(intensity: 0.72)
        lightGen.prepare()
    }

    static func soft() {
        guard isForegroundActive else { return }
        softGen.impactOccurred(intensity: 0.85)
        softGen.prepare()
    }

    static func medium() {
        guard isForegroundActive else { return }
        mediumGen.impactOccurred(intensity: 0.88)
        mediumGen.prepare()
    }

    static func selection() {
        guard isForegroundActive else { return }
        selectionGen.selectionChanged()
        selectionGen.prepare()
    }

    static func success() {
        guard isForegroundActive else { return }
        notifGen.notificationOccurred(.success)
        notifGen.prepare()
    }

    static func warning() {
        guard isForegroundActive else { return }
        notifGen.notificationOccurred(.warning)
        notifGen.prepare()
    }

    static func error() {
        guard isForegroundActive else { return }
        notifGen.notificationOccurred(.error)
        notifGen.prepare()
    }

    /// Physical multi-burst vibration + heavy error haptic shockwave for wrong PIN rejection.
    static func pinRejectionBurst() {
        guard isForegroundActive else { return }
        heavyGen.prepare()
        notifGen.prepare()
        notifGen.notificationOccurred(.error)
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
            heavyGen.impactOccurred(intensity: 1.0)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.19) {
            rigidGen.impactOccurred(intensity: 0.92)
        }
    }

    /// Crisp ascending multi-stage confirmation haptic for successful PIN unlock.
    static func pinUnlockCelebration() {
        guard isForegroundActive else { return }
        softGen.impactOccurred(intensity: 0.80)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            notifGen.notificationOccurred(.success)
        }
    }
    /// Crisp, physical subhah bead click felt distinctly in the fingertips on every Tasbih count.
    static func tasbihBeadClick() {
        guard isForegroundActive else { return }
        rigidGen.prepare()
        mediumGen.prepare()
        rigidGen.impactOccurred(intensity: 0.96)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.016) {
            mediumGen.impactOccurred(intensity: 0.80)
        }
    }

    /// Unmistakable multi-pulse tactile & vibration milestone when reaching 33 / 66 / 99 / 100 in Tasbih.
    static func tasbihCycleMilestone(isFullHundred: Bool = false) {
        guard isForegroundActive else { return }
        heavyGen.prepare()
        rigidGen.prepare()
        notifGen.prepare()
        heavyGen.impactOccurred(intensity: 1.0)
        notifGen.notificationOccurred(.success)
        if isFullHundred {
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        } else {
            AudioServicesPlaySystemSound(1520)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.095) {
            rigidGen.impactOccurred(intensity: 1.0)
        }
    }
}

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

            // Single pre-composited Metal texture for all atmospheric & theme sky radial washes (0 per-scroll GPU overdraw!)
            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                let skyReach = max(w, h) * 0.68

                ZStack {
                    t.canvas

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

                    if !readingFocus {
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
                        case .fuchsia:
                            RadialGradient(
                                colors: [Color(red: 0.957, green: 0.000, blue: 0.631).opacity(isDark ? 0.25 : 0.18), Color.clear],
                                center: UnitPoint(x: 0.78, y: 0.08),
                                startRadius: 12, endRadius: skyReach
                            )
                            RadialGradient(
                                colors: [t.softGold.opacity(isDark ? 0.13 : 0.11), Color.clear],
                                center: UnitPoint(x: 0.20, y: 0.90),
                                startRadius: 10, endRadius: skyReach * 0.92
                            )
                        case .crimson:
                            RadialGradient(
                                colors: [Color(red: 0.84, green: 0.05, blue: 0.24).opacity(isDark ? 0.25 : 0.17), Color.clear],
                                center: UnitPoint(x: 0.78, y: 0.08),
                                startRadius: 12, endRadius: skyReach
                            )
                            RadialGradient(
                                colors: [t.softGold.opacity(isDark ? 0.14 : 0.11), Color.clear],
                                center: UnitPoint(x: 0.22, y: 0.90),
                                startRadius: 10, endRadius: skyReach * 0.92
                            )
                        case .cobalt:
                            RadialGradient(
                                colors: [Color(red: 0.08, green: 0.28, blue: 0.95).opacity(isDark ? 0.26 : 0.18), Color.clear],
                                center: UnitPoint(x: 0.76, y: 0.08),
                                startRadius: 12, endRadius: skyReach
                            )
                            RadialGradient(
                                colors: [Color(red: 0.30, green: 0.60, blue: 0.98).opacity(isDark ? 0.16 : 0.12), Color.clear],
                                center: UnitPoint(x: 0.24, y: 0.90),
                                startRadius: 10, endRadius: skyReach * 0.92
                            )
                        case .violet:
                            RadialGradient(
                                colors: [Color(red: 0.46, green: 0.14, blue: 0.94).opacity(isDark ? 0.26 : 0.18), Color.clear],
                                center: UnitPoint(x: 0.30, y: 0.08),
                                startRadius: 12, endRadius: skyReach
                            )
                            RadialGradient(
                                colors: [Color(red: 0.88, green: 0.44, blue: 0.74).opacity(isDark ? 0.16 : 0.12), Color.clear],
                                center: UnitPoint(x: 0.78, y: 0.90),
                                startRadius: 10, endRadius: skyReach * 0.92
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
                                    Color(red: 0.11, green: 0.52, blue: 0.37).opacity(isDark ? 0.28 : 0.16),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.18, y: 0.18),
                                startRadius: 8,
                                endRadius: max(w, h) * 0.74
                            )
                            RadialGradient(
                                colors: [
                                    t.softGold.opacity(isDark ? 0.22 : 0.18),
                                    t.softGold.opacity(isDark ? 0.065 : 0.05),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.52, y: 0.08),
                                startRadius: 8,
                                endRadius: max(w, h) * 0.66
                            )
                            QuranSpecialThemeCornerTazhibOverlay(
                                edition: .jumuah,
                                isDark: isDark,
                                intensity: isDark ? 0.52 : 0.58
                            )
                        case .ramadan:
                            RadialGradient(
                                colors: [
                                    Color(red: 0.16, green: 0.34, blue: 0.78).opacity(isDark ? 0.30 : 0.12),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.50, y: 0.22),
                                startRadius: 10,
                                endRadius: max(w, h) * 0.74
                            )
                            RadialGradient(
                                colors: [
                                    t.softGold.opacity(isDark ? 0.22 : 0.20),
                                    t.softGold.opacity(isDark ? 0.065 : 0.05),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.84, y: 0.12),
                                startRadius: 8,
                                endRadius: max(w, h) * 0.64
                            )
                            QuranSpecialThemeCornerTazhibOverlay(
                                edition: .ramadan,
                                isDark: isDark,
                                intensity: isDark ? 0.54 : 0.60
                            )
                        case .eid:
                            RadialGradient(
                                colors: [
                                    Color(red: 0.68, green: 0.18, blue: 0.34).opacity(isDark ? 0.28 : 0.12),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.24, y: 0.22),
                                startRadius: 10,
                                endRadius: max(w, h) * 0.72
                            )
                            RadialGradient(
                                colors: [
                                    t.softGold.opacity(isDark ? 0.21 : 0.17),
                                    t.softGold.opacity(isDark ? 0.06 : 0.045),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.82, y: 0.10),
                                startRadius: 8,
                                endRadius: max(w, h) * 0.64
                            )
                            QuranSpecialThemeCornerTazhibOverlay(
                                edition: .eid,
                                isDark: isDark,
                                intensity: isDark ? 0.50 : 0.56
                            )
                        }
                    }
                }
                .drawingGroup(opaque: true)
            }
            .allowsHitTesting(false)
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
    var clipsContent: Bool = true

    func body(content: Content) -> some View {
        let t = theme.tokens
        let isDark = (appearance.preferredColorScheme ?? systemScheme) == .dark
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let strokeGrad = LinearGradient(
            colors: [
                isDark ? Color.white.opacity(0.045) : Color.white.opacity(0.75),
                isDark ? Color.clear : t.hairline
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        let base = Group {
            if expandsHorizontally {
                content.frame(maxWidth: .infinity, alignment: .leading)
            } else {
                content
            }
        }

        if clipsContent {
            base
                .background {
                    shape.fill(t.elevatedSurface)
                }
                .clipShape(shape)
                .overlay(
                    shape.strokeBorder(strokeGrad, lineWidth: isDark ? 0.55 : 0.75)
                )
        } else {
            base
                .background(t.elevatedSurface, in: shape)
                .overlay(
                    shape.strokeBorder(strokeGrad, lineWidth: isDark ? 0.55 : 0.75)
                )
        }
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
                    .font(.system(size: 14.5, weight: .medium))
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
            .contentShape(Rectangle())
            .onTapGesture {
                QuranHaptics.selection()
                withAnimation(QuranLiquidSpring.morph) {
                    isOn.toggle()
                }
            }

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(t.accent)
                .padding(.trailing, 2)
                .fixedSize()
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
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
    var requiresExplicitConfirm: Bool = false
    var auditioningValue: Value? = nil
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
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                        .frame(width: 31, height: 31)
                        .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8.5, style: .continuous))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14.5, weight: .medium))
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
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                        .lineLimit(1)
                    QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                        .foregroundStyle(t.secondaryInk.opacity(0.65))
                }
            }
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .quranDrawer(isPresented: $isPresented) {
            QuranAutosizingSheet(prefersFullWhenRich: totalItemCount > 5) {
                if requiresExplicitConfirm {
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
                } else {
                    QuranSheetHeader(
                        title: sheetTitle ?? title,
                        onClose: { isPresented = false }
                    )
                }
            } content: {
                VStack(alignment: .leading, spacing: 14) {
                    if let helperCaption, !helperCaption.isEmpty {
                        Text(helperCaption)
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.horizontal, 20)
                    }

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
                        .scrollClipDisabled()
                    }

                    VStack(alignment: .leading, spacing: 16) {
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
                    if requiresExplicitConfirm && !didCommit {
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
        let isActive = requiresExplicitConfirm ? (resolvedStaged == item.value) : (selection == item.value)
        let isSaved = (selection == item.value)
        let isAuditioning = (auditioningValue == item.value)

        return Button {
            QuranHaptics.selection()
            if requiresExplicitConfirm {
                withAnimation(QuranLiquidSpring.morph) {
                    stagedValue = item.value
                }
                onPreview?(item.value)
            } else {
                didCommit = true
                withAnimation(QuranLiquidSpring.morph) {
                    selection = item.value
                }
                onCommit?(item.value)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    isPresented = false
                }
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    if isActive {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(t.accent)
                            .transition(.scale(scale: 0.7).combined(with: .opacity))
                    } else if requiresExplicitConfirm && isSaved && hasUnsavedSelection {
                        Circle()
                            .fill(t.secondaryInk.opacity(0.4))
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(width: 20, height: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.system(size: 14.5, weight: isActive ? .semibold : .medium))
                        .foregroundStyle(isActive ? t.accent : t.primaryInk)
                        .lineLimit(1)
                    if let sub = item.subtitle, !sub.isEmpty {
                        Text(sub)
                            .font(.system(size: 11.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                if isAuditioning {
                    AnimatedRecitationEqualizer(isPlaying: true, tint: t.accent)
                        .scaleEffect(0.82)
                        .frame(width: 30, height: 30)
                        .background(t.accent.opacity(0.14), in: Circle())
                } else if let trailingText = item.trailingText, !trailingText.isEmpty {
                    Text(trailingText)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(isActive ? t.accent : t.secondaryInk)
                        .padding(.horizontal, 9)
                        .frame(height: 26)
                        .background(
                            isActive ? t.accent.opacity(0.14) : t.insetSurface,
                            in: Capsule(style: .continuous)
                        )
                } else if let trailingIcon = item.trailingSystemIcon, !trailingIcon.isEmpty {
                    Image(systemName: trailingIcon)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(isActive ? t.accent : t.secondaryInk.opacity(0.6))
                        .frame(width: 30, height: 30)
                        .background(
                            isActive ? t.accent.opacity(0.14) : t.insetSurface,
                            in: Circle()
                        )
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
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

    /// Applies native iOS 26 / 27 hardware-refractive Liquid Glass directly inside ANY custom `Shape` (asymmetric liquid droplets, metaball tendrils, morphing capsules).
    @ViewBuilder
    func quranGlassShape<S: Shape>(_ shape: S, interactive: Bool = false) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
        } else {
            self
                .background(.ultraThinMaterial, in: shape)
                .overlay(
                    shape.stroke(Color.primary.opacity(0.12), lineWidth: 0.85)
                )
        }
        #else
        self
            .background(.ultraThinMaterial, in: shape)
            .overlay(
                shape.stroke(Color.primary.opacity(0.12), lineWidth: 0.85)
            )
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

    func quranMinimizedAwareTabTint(expanded: Color, minimized: Color) -> some View {
        modifier(QuranMinimizedAwareTabTintModifier(expandedTint: expanded, minimizedTint: minimized))
    }

    func quranEditorialSurface(
        cornerRadius: CGFloat = 20,
        expandsHorizontally: Bool = true,
        clipsContent: Bool = true
    ) -> some View {
        modifier(
            QuranEditorialSurfaceModifier(
                cornerRadius: cornerRadius,
                expandsHorizontally: expandsHorizontally,
                clipsContent: clipsContent
            )
        )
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
    var morphNamespace: Namespace.ID? = nil
    var trackMorphID: String = "startBottomLiquidTrack"
    var knobMorphID: String = "startBottomLiquidKnob"
    let onUnlocked: () -> Void

    private let inset: CGFloat = 4
    private var thumbSize: CGFloat { trackHeight - inset * 2 }

    @State private var dragX: CGFloat = 0
    @State private var isDragging: Bool = false
    @State private var didComplete: Bool = false
    @State private var passedMidpoint: Bool = false
    @State private var lastHapticNotch: Int = 0
    @State private var velocityJellyStretch: CGFloat = 0
    @State private var edgeRubberStretch: CGFloat = 0
    @State private var completionBounce: CGFloat = 0
    @State private var shimmerOffset: CGFloat = -1.0

    private var kenyalGrabSpring: Animation {
        .interpolatingSpring(mass: 0.34, stiffness: 320, damping: 10.4)
    }

    private var kenyalSnapBackSpring: Animation {
        .interpolatingSpring(mass: 0.42, stiffness: 240, damping: 10.8)
    }

    var body: some View {
        GeometryReader { geo in
            let trackW = max(120, geo.size.width)
            let maxTravel = max(1, trackW - thumbSize - inset * 2)
            let clampedX = didComplete ? maxTravel : min(maxTravel, max(0, dragX))
            let progress = min(1.0, max(0.0, clampedX / maxTravel))

            ZStack(alignment: .leading) {
                // 1. Native iOS 26 Interactive Liquid Glass Capsule Track
                Group {
                    if let ns = morphNamespace {
                        Capsule(style: .continuous)
                            .fill(Color.clear)
                            .quranGlassCapsule(prominentTint: trackTint, interactive: true)
                            .matchedGeometryEffect(id: trackMorphID, in: ns)
                    } else {
                        Capsule(style: .continuous)
                            .fill(Color.clear)
                            .quranGlassCapsule(prominentTint: trackTint, interactive: true)
                    }
                }

                // 2. Seamless Full-Bleed Liquid Glass Luminosity Wash (Zero inner inset mini-capsule!)
                if clampedX > 1 {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    progressFill.opacity(0.35 * Double(progress)),
                                    progressFill.opacity(Double(progress))
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: trackW, height: trackHeight)
                        .allowsHitTesting(false)
                }

                // 3. Zero-CPU CoreAnimation Render-Server Shimmer Prompt Label (0 SwiftUI body ticks/sec!)
                Text(title)
                    .id(title)
                    .font(.system(size: 14.5, weight: .semibold))
                    .tracking(-0.1)
                    .foregroundStyle(labelColor)
                    .overlay {
                        GeometryReader { labelGeo in
                            let w = max(60, labelGeo.size.width)
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: 0.0),
                                    .init(color: shimmerColor, location: 0.50),
                                    .init(color: .clear, location: 1.0)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            .frame(width: w * 0.56)
                            .offset(x: shimmerOffset * w)
                        }
                        .mask {
                            Text(title)
                                .font(.system(size: 14.5, weight: .semibold))
                                .tracking(-0.1)
                        }
                    }
                    .padding(.leading, thumbSize * 0.48)
                    .frame(maxWidth: .infinity)
                    .opacity(max(0, 1.0 - progress * 1.75))
                    .allowsHitTesting(false)

                // 4. 120fps Zero-Latency Direct-Tracking Kenyal Liquid Droplet Knob
                Group {
                    if let ns = morphNamespace {
                        knobCircleBody
                            .matchedGeometryEffect(id: knobMorphID, in: ns)
                    } else {
                        knobCircleBody
                    }
                }
                .frame(width: thumbSize, height: thumbSize)
                .scaleEffect(
                    (isDragging ? (1.06 + velocityJellyStretch * 0.42) : 1.0) + completionBounce * 0.05
                )
                .animation(kenyalGrabSpring, value: isDragging)
                .contentShape(Circle())
                .offset(x: inset + clampedX)
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .local)
                        .onChanged { value in
                            guard !didComplete else { return }
                            if !isDragging {
                                isDragging = true
                                QuranHaptics.prepareSlider()
                                QuranHaptics.slideTrackTick(progress: 0.16)
                            }

                            let rawTranslation = value.translation.width
                            let nextX = min(maxTravel, max(0, rawTranslation))
                            let speed = abs(value.velocity.width)
                            let nextStretch = min(0.17, CGFloat(tanh(Double(speed) / 1400.0)) * 0.17)
                            let nextRubber: CGFloat = {
                                if rawTranslation < 0 {
                                    return -min(9.0, log1p(abs(rawTranslation) * 0.38) * 2.8)
                                } else if rawTranslation > maxTravel * 0.76 {
                                    let over = rawTranslation - maxTravel * 0.76
                                    return min(9.5, log1p(over * 0.35) * 3.0)
                                }
                                return 0
                            }()

                            // Direct 1:1 120Hz finger tracking (zero overlapping spring transactions during drag!)
                            var tx = Transaction()
                            tx.disablesAnimations = true
                            withTransaction(tx) {
                                dragX = nextX
                                velocityJellyStretch = nextStretch
                                edgeRubberStretch = nextRubber
                            }

                            let nextPct = nextX / maxTravel
                            let notch = min(10, max(0, Int((nextPct * 10.0).rounded())))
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

                            if nextPct >= 0.90 {
                                completeSlide(maxTravel: maxTravel)
                            }
                        }
                        .onEnded { value in
                            guard !didComplete else { return }
                            let projected = value.predictedEndTranslation.width
                            let currentPct = dragX / maxTravel
                            if currentPct >= 0.75 || (currentPct >= 0.50 && projected >= maxTravel * 0.90) {
                                completeSlide(maxTravel: maxTravel)
                            } else {
                                passedMidpoint = false
                                lastHapticNotch = 0
                                QuranHaptics.soft()
                                withAnimation(kenyalGrabSpring) {
                                    isDragging = false
                                    velocityJellyStretch = 0
                                }
                                withAnimation(kenyalSnapBackSpring) {
                                    dragX = 0
                                    edgeRubberStretch = 0
                                }
                            }
                        }
                )
            }
            .scaleEffect(
                x: 1.0 + abs(edgeRubberStretch) * 0.0056 + completionBounce * 0.022,
                y: 1.0 - abs(edgeRubberStretch) * 0.0038 - completionBounce * 0.018,
                anchor: edgeRubberStretch >= 0 ? .leading : .trailing
            )
            .offset(x: edgeRubberStretch * 0.52)
        }
        .frame(maxWidth: maxWidth)
        .frame(height: trackHeight)
        .onAppear {
            shimmerOffset = -0.75
            withAnimation(.linear(duration: 2.7).repeatForever(autoreverses: false)) {
                shimmerOffset = 1.35
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            completeSlide(maxTravel: maxWidth - thumbSize - inset * 2)
        }
    }

    private var knobCircleBody: some View {
        ZStack {
            Circle()
                .fill(knobFill)
                .shadow(color: Color.black.opacity(isDragging ? 0.24 : 0.16), radius: isDragging ? 8 : 5, x: 0, y: 2)
                .overlay(
                    Circle()
                        .strokeBorder(Color.white.opacity(0.36), lineWidth: 0.75)
                )

            Image(systemName: didComplete ? "checkmark" : "arrow.right")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(knobIconColor)
                .offset(x: isDragging ? min(2.0, velocityJellyStretch * 10.0) : 0)
                .contentTransition(.symbolEffect(.replace))
        }
    }

    private func completeSlide(maxTravel: CGFloat) {
        guard !didComplete else { return }
        didComplete = true
        QuranHaptics.slideUnlockSuccess()
        withAnimation(kenyalGrabSpring) {
            isDragging = false
            velocityJellyStretch = 0
            completionBounce = 1.0
        }
        withAnimation(.interpolatingSpring(mass: 0.36, stiffness: 310, damping: 11.4)) {
            dragX = maxTravel
            edgeRubberStretch = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
            withAnimation(.interpolatingSpring(mass: 0.38, stiffness: 280, damping: 12.2)) {
                completionBounce = 0
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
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

struct QuranAutosizingSheet<Header: View, Content: View, Backdrop: View>: View {
    @Environment(\.quranDrawerController) private var envController
    @StateObject private var standaloneController = QuranDrawerDismissController()

    let prefersFullWhenRich: Bool
    let header: () -> Header
    let content: () -> Content
    let backdrop: () -> Backdrop

    @MainActor
    init(
        prefersFullWhenRich: Bool = false,
        @ViewBuilder header: @escaping () -> Header,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder backdrop: @escaping () -> Backdrop
    ) {
        self.prefersFullWhenRich = prefersFullWhenRich
        self.header = header
        self.content = content
        self.backdrop = backdrop
    }

    var body: some View {
        QuranObservedAutosizingSheetBody(
            controller: envController ?? standaloneController,
            isStandalone: envController == nil,
            prefersFullWhenRich: prefersFullWhenRich,
            header: header,
            content: content,
            backdrop: backdrop
        )
    }
}

extension QuranAutosizingSheet where Backdrop == EmptyView {
    @MainActor
    init(
        prefersFullWhenRich: Bool = false,
        @ViewBuilder header: @escaping () -> Header,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.prefersFullWhenRich = prefersFullWhenRich
        self.header = header
        self.content = content
        self.backdrop = { EmptyView() }
    }
}

private struct QuranDrawerScrollSnapshot: Equatable, Sendable {
    var isScrolledFromTop: Bool = false
    var hasMoreBelow: Bool = false
    var pastExpandThreshold: Bool = false
    var pullDownOverscroll: CGFloat = 0
}

private struct QuranObservedAutosizingSheetBody<Header: View, Content: View, Backdrop: View>: View {
    @ObservedObject var controller: QuranDrawerDismissController
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.dismiss) private var fallbackDismiss

    let isStandalone: Bool
    let prefersFullWhenRich: Bool
    let header: () -> Header
    let content: () -> Content
    let backdrop: () -> Backdrop

    @State private var headerHeight: CGFloat = 62
    @State private var bodyHeight: CGFloat = 0
    @State private var dragOffset: CGFloat = 0
    @State private var scrollPullOffset: CGFloat = 0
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
        content: @escaping () -> Content,
        backdrop: @escaping () -> Backdrop
    ) {
        self.controller = controller
        self.isStandalone = isStandalone
        self.prefersFullWhenRich = prefersFullWhenRich
        self.header = header
        self.content = content
        self.backdrop = backdrop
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
        let bottomViewportInset: CGFloat = 4.0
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
                    return min(maxCardHeight, max(164, ceil(headerHeight + bodyHeight + bottomViewportInset)))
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

            // Keep `frame(height:)` rock-steady on downward pulls (100% GPU `.offset(y:)` transform = 0 layout thrashing at 120Hz!).
            let combinedDrag = dragOffset + scrollPullOffset
            let dragGeometry: (height: CGFloat, offsetY: CGFloat) = {
                if canExpandToFull && !isExpandedToFull {
                    if combinedDrag < 0 {
                        let room = max(0, fullTargetHeight - halfDetentHeight)
                        let grow = min(room, -combinedDrag)
                        let extra = max(0, -combinedDrag - room)
                        return (halfDetentHeight + grow, -pow(extra, 0.64))
                    }
                    return (halfDetentHeight, combinedDrag)
                } else {
                    if combinedDrag >= 0 { return (baseCardHeight, combinedDrag) }
                    return (baseCardHeight, -pow(abs(combinedDrag), 0.64))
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
                            .padding(.top, 2)
                            .padding(.bottom, 2)
                            .frame(width: cardWidth, alignment: .leading)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { nextBodyH in
                                guard !controller.isClosingVisually else { return }
                                guard bodyHeight == 0 || (abs(scrollPullOffset) < 1 && abs(dragOffset) < 1) else { return }
                                if nextBodyH > 1 && abs(nextBodyH - bodyHeight) >= 1.5 {
                                    let isFirstMeasure = (bodyHeight == 0)
                                    withAnimation(isFirstMeasure ? nil : QuranLiquidSpring.sheetMorph) {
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
                    .allowsHitTesting(!isClosing)
                    .padding(.bottom, bottomViewportInset)
                    .onScrollPhaseChange { oldPhase, newPhase in
                        scrollPhase = newPhase
                        // Smooth release when user lifts finger after pulling ScrollView down at top
                        if (oldPhase == .interacting || oldPhase == .tracking) && newPhase != .interacting && newPhase != .tracking {
                            if scrollPullOffset > 68 {
                                if canExpandToFull && isExpandedToFull && scrollPullOffset < 155 {
                                    QuranHaptics.selection()
                                    lastDetentChangeDate = Date()
                                    withAnimation(QuranLiquidSpring.drawerPresent) {
                                        isExpandedToFull = false
                                        scrollPullOffset = 0
                                    }
                                } else {
                                    QuranHaptics.light()
                                    scrollPullOffset = 0
                                    triggerClose()
                                }
                            } else if scrollPullOffset > 0.5 {
                                withAnimation(.interpolatingSpring(stiffness: 380, damping: 30)) {
                                    scrollPullOffset = 0
                                }
                            }
                        } else if newPhase == .idle && scrollPullOffset > 0.5 {
                            withAnimation(.interpolatingSpring(stiffness: 380, damping: 30)) {
                                scrollPullOffset = 0
                            }
                        }
                    }
                    .onScrollGeometryChange(for: QuranDrawerScrollSnapshot.self) { geo in
                        let offsetY = geo.contentOffset.y + geo.contentInsets.top
                        let maxOffset = max(0, geo.contentSize.height - geo.containerSize.height)
                        let remaining = maxOffset - offsetY
                        let pullOverscroll: CGFloat = offsetY < -1.0 ? round((-offsetY) * 2.0) / 2.0 : 0.0
                        return QuranDrawerScrollSnapshot(
                            isScrolledFromTop: offsetY > 3,
                            hasMoreBelow: remaining > 5,
                            pastExpandThreshold: offsetY > 28,
                            pullDownOverscroll: pullOverscroll
                        )
                    } action: { _, snap in
                        if scrollSnapshot != snap {
                            scrollSnapshot = snap
                        }
                        if scrollPhase == .interacting || scrollPhase == .tracking {
                            if snap.pullDownOverscroll > 0 {
                                scrollPullOffset = snap.pullDownOverscroll * 0.92
                                if scrollPullOffset > 118 && (!canExpandToFull || !isExpandedToFull) {
                                    lastDetentChangeDate = Date()
                                    QuranHaptics.light()
                                    scrollPullOffset = 0
                                    triggerClose()
                                    return
                                }
                            } else if scrollPullOffset != 0 {
                                scrollPullOffset = 0
                            }
                        }
                        let now = Date()
                        guard now.timeIntervalSince(lastDetentChangeDate) > 0.36 else { return }
                        let moving = (scrollPhase == .interacting || scrollPhase == .tracking)
                        if canExpandToFull && !isExpandedToFull && snap.pastExpandThreshold && moving {
                            lastDetentChangeDate = now
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.drawerPresent) {
                                isExpandedToFull = true
                            }
                        }
                    }
                }
                .coordinateSpace(name: "quranDrawerCardSpace")
                .frame(width: cardWidth, height: liveCardHeight, alignment: .top)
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

                        backdrop()
                            .allowsHitTesting(false)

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
                        .shadow(
                            color: Color.black.opacity(isDarkPalette ? 0.32 : 0.10),
                            radius: 16,
                            x: 0,
                            y: 8
                        )
                    #endif
                }
                .padding(.horizontal, outerGap)
                .padding(.bottom, bottomGap)
                .scaleEffect(
                    isVisuallyOpen ? (1.0 - dismissDragProgress * 0.014) : 0.965,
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
            // Fallback ONLY if inner ScrollView content didn't emit a geometry pass within 32ms;
            // prevents mid-flight card height resize hitches so drawer slide-in is 100% pure GPU offset!
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.032) {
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
        if item == nil && coordinator.presentedHost == nil {
            return
        }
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

// MARK: - Lightweight Native Chrome Visibility, Minimized Tint & Keyboard/Drawer State Coordinator (O(1) Zero-Lag!)

@MainActor
final class QuranTabBarMinimizeTintState: ObservableObject {
    static let shared = QuranTabBarMinimizeTintState()
    @Published private(set) var isMinimized: Bool = false

    func setMinimized(_ next: Bool) {
        guard isMinimized != next else { return }
        isMinimized = next
    }
}

private struct QuranMinimizedAwareTabTintModifier: ViewModifier {
    let expandedTint: Color
    let minimizedTint: Color
    @ObservedObject private var tintState = QuranTabBarMinimizeTintState.shared

    func body(content: Content) -> some View {
        content.tint(tintState.isMinimized ? minimizedTint : expandedTint)
    }
}

@MainActor
final class QuranScrollActivitySignal: ObservableObject {
    static let shared = QuranScrollActivitySignal()

    /// Observed strictly by leaf audio animation views (`QuranLiveWordGlossBar` / `AnimatedRecitationEqualizer`) — NEVER by list containers!
    @Published private(set) var isScrolling: Bool = false

    func setScrolling(_ next: Bool) {
        guard isScrolling != next else { return }
        isScrolling = next
    }
}

/// Locks a pushed subpage `UIScrollView` to `contentInsetAdjustmentBehavior = .never` and `delaysContentTouches = false`
/// so UIKit safe-area pulses from `UITabBarController` / `UINavigationController` NEVER add extra `adjustedContentInset`,
/// while leaving SwiftUI `UIHostingScrollView`'s own `contentInset` & `contentOffset` 100% untouched for `LazyVStack` reconciliation!
struct QuranDeterministicScrollInsetLocker: UIViewRepresentable {
    var pinInitialTopOffset: Bool = false

    func makeUIView(context: Context) -> ScrollInsetLockProbeView {
        let view = ScrollInsetLockProbeView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: ScrollInsetLockProbeView, context: Context) {
        uiView.enforceScrollConfigurationIfNeeded()
    }

    final class ScrollInsetLockProbeView: UIView {
        private weak var lockedScrollView: UIScrollView?
        private var insetObservation: NSKeyValueObservation?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            enforceScrollConfigurationIfNeeded()
            DispatchQueue.main.async { [weak self] in
                self?.enforceScrollConfigurationIfNeeded()
            }
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            enforceScrollConfigurationIfNeeded()
        }

        deinit {
            insetObservation?.invalidate()
        }

        func enforceScrollConfigurationIfNeeded() {
            guard window != nil else { return }
            var foundSV: UIScrollView? = nil
            var cursor = superview
            while let current = cursor {
                if let sv = current as? UIScrollView {
                    foundSV = sv
                    break
                }
                cursor = current.superview
            }
            guard let sv = foundSV else { return }
            if sv.contentInsetAdjustmentBehavior != .never {
                sv.contentInsetAdjustmentBehavior = .never
            }
            if sv.automaticallyAdjustsScrollIndicatorInsets {
                sv.automaticallyAdjustsScrollIndicatorInsets = false
            }
            if sv.delaysContentTouches {
                sv.delaysContentTouches = false
            }
            if !sv.canCancelContentTouches {
                sv.canCancelContentTouches = true
            }
            if lockedScrollView !== sv {
                lockedScrollView = sv
                insetObservation?.invalidate()
                insetObservation = sv.observe(\.adjustedContentInset, options: [.new]) { [weak sv] _, _ in
                    MainActor.assumeIsolated {
                        guard let sv else { return }
                        if sv.contentInsetAdjustmentBehavior != .never {
                            sv.contentInsetAdjustmentBehavior = .never
                        }
                    }
                }
            }
        }
    }
}

@MainActor
final class QuranChromeOrchestrator: ObservableObject {
    static let shared = QuranChromeOrchestrator()

    @Published private(set) var isTabBarHidden: Bool = (UIDevice.current.userInterfaceIdiom == .pad)
    @Published private(set) var isTabBarMinimized: Bool = false
    @Published private(set) var isKeyboardVisible: Bool = false
    @Published private(set) var activeDrawerCount: Int = 0
    @Published private(set) var isSubpageDockCompact: Bool = false
    // Non-Published so touching/releasing any ScrollView triggers ZERO global SwiftUI view invalidations!
    private(set) var isAnyScrollActive: Bool = false

    private(set) var isRootScrollActive: Bool = false
    private(set) var isSubpageScrollActive: Bool = false

    var isUserInteractingWithScrollOrDrawer: Bool {
        isAnyScrollActive || activeDrawerCount > 0
    }

    private weak var tabBarController: UITabBarController?
    private var expandedTabTint: UIColor?
    private var minimizedTabTint: UIColor?
    private var hasMountedAccessory: Bool = false
    private var isAccessoryInline: Bool = false
    private var keyboardShowObserver: NSObjectProtocol?
    private var keyboardHideObserver: NSObjectProtocol?

    private init() {
        let nc = NotificationCenter.default
        keyboardShowObserver = nc.addObserver(
            forName: UIResponder.keyboardWillShowNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                if self?.isKeyboardVisible == false {
                    self?.isKeyboardVisible = true
                }
            }
        }
        keyboardHideObserver = nc.addObserver(
            forName: UIResponder.keyboardWillHideNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                if self?.isKeyboardVisible == true {
                    self?.isKeyboardVisible = false
                }
            }
        }
    }

    func attachTabBarController(_ tbc: UITabBarController) {
        if tabBarController !== tbc {
            tabBarController = tbc
            applyEffectiveTabBarTint()
        }
    }

    func updateTabBarTintPalette(expanded: UIColor, minimized: UIColor) {
        expandedTabTint = expanded
        minimizedTabTint = minimized
        applyEffectiveTabBarTint()
    }

    func setAccessoryState(mounted: Bool, inline: Bool) {
        hasMountedAccessory = mounted
        isAccessoryInline = inline
        // Only switch minimized tab bar icon tint to match adjacent button when an inline accessory actually sits beside it.
        // When no accessory sits beside the minimized navbar, keep its normal expanded accent tint unchanged.
        setMinimizedState(mounted && inline)
    }

    func setRootScrollActive(_ active: Bool) {
        guard isRootScrollActive != active else { return }
        isRootScrollActive = active
        let nextAny = (isRootScrollActive || isSubpageScrollActive)
        if isAnyScrollActive != nextAny {
            isAnyScrollActive = nextAny
            QuranScrollActivitySignal.shared.setScrolling(nextAny)
        }
    }

    func setSubpageScrollActive(_ active: Bool) {
        guard isSubpageScrollActive != active else { return }
        isSubpageScrollActive = active
        let nextAny = (isRootScrollActive || isSubpageScrollActive)
        if isAnyScrollActive != nextAny {
            isAnyScrollActive = nextAny
            QuranScrollActivitySignal.shared.setScrolling(nextAny)
        }
    }

    func drawerDidOpen() {
        activeDrawerCount += 1
    }

    func drawerWillClose() {
        activeDrawerCount = max(0, activeDrawerCount - 1)
    }

    func setTabBarHidden(_ hidden: Bool, animated: Bool) {
        let didChange = (isTabBarHidden != hidden)
        if didChange {
            if animated {
                withAnimation(QuranLiquidSpring.chromeSync) {
                    isTabBarHidden = hidden
                }
            } else {
                isTabBarHidden = hidden
            }
        }
        if hidden {
            isRootScrollActive = false
            let nextAny = isSubpageScrollActive
            if isAnyScrollActive != nextAny {
                isAnyScrollActive = nextAny
                QuranScrollActivitySignal.shared.setScrolling(nextAny)
            }
        } else {
            isSubpageScrollActive = false
            let nextAny = isRootScrollActive
            if isAnyScrollActive != nextAny {
                isAnyScrollActive = nextAny
                QuranScrollActivitySignal.shared.setScrolling(nextAny)
            }
            if isSubpageDockCompact {
                isSubpageDockCompact = false
            }
            if didChange {
                applyEffectiveTabBarTint()
            }
        }
    }

    func refreshNow() {
        setMinimizedState(hasMountedAccessory && isAccessoryInline)
    }

    func notifyScrollOrTabActivity() {}

    func wakeSampler(for duration: TimeInterval) {}

    func handleRootSafeAreaOrLayoutChanged() {
        if hasMountedAccessory {
            setMinimizedState(isAccessoryInline)
        }
    }

    func handleTabSwitched() {
        isRootScrollActive = false
        isSubpageScrollActive = false
        if isAnyScrollActive {
            isAnyScrollActive = false
            QuranScrollActivitySignal.shared.setScrolling(false)
        }
        if isSubpageDockCompact {
            isSubpageDockCompact = false
        }
        if !hasMountedAccessory {
            setMinimizedState(false)
        }
    }

    func handleSubpageVerticalScrollBand(oldBand: Int, newBand: Int) {
        let delta = newBand - oldBand
        guard delta != 0 else { return }
        if newBand <= 1 {
            if isSubpageDockCompact {
                withAnimation(QuranLiquidSpring.islandMorph) {
                    isSubpageDockCompact = false
                }
            }
        } else if delta >= 1 && newBand >= 3 && !isSubpageDockCompact {
            withAnimation(QuranLiquidSpring.islandMorph) {
                isSubpageDockCompact = true
            }
        } else if delta <= -2 && isSubpageDockCompact {
            withAnimation(QuranLiquidSpring.islandMorph) {
                isSubpageDockCompact = false
            }
        }
    }

    private func setMinimizedState(_ next: Bool) {
        let changed = (isTabBarMinimized != next)
        if changed {
            isTabBarMinimized = next
        }
        QuranTabBarMinimizeTintState.shared.setMinimized(next)
        if changed {
            applyEffectiveTabBarTint()
        }
    }

    private func applyEffectiveTabBarTint() {
        QuranTabBarMinimizeTintState.shared.setMinimized(isTabBarMinimized)
        guard let targetTint = isTabBarMinimized ? minimizedTabTint : expandedTabTint,
              let tbc = tabBarController else { return }
        tbc.tabBar.tintColor = targetTint
        guard let tbcView = tbc.view else { return }
        let contentRoots: [UIView] = (tbc.viewControllers ?? []).compactMap { $0.isViewLoaded ? $0.view : nil }

        func applyTintRecursively(_ view: UIView, depth: Int) {
            guard depth <= 7 else { return }
            if NSStringFromClass(type(of: view)).contains("Accessory") { return }
            view.tintColor = targetTint
            for child in view.subviews {
                applyTintRecursively(child, depth: depth + 1)
            }
        }

        for sub in tbcView.subviews {
            if contentRoots.contains(where: { sub === $0 || sub.isDescendant(of: $0) || $0.isDescendant(of: sub) }) {
                continue
            }
            applyTintRecursively(sub, depth: 0)
        }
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
                QuranChromeOrchestrator.shared.setTabBarHidden(hidden, animated: false)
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
            var cur: UIView? = hit
            while let v = cur, v !== tbcView {
                if NSStringFromClass(type(of: v)).contains("Accessory") { return false }
                cur = v.superview
            }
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
            // Let iOS 26/27 native UITabBar handle minimized orb tap expand natively without scrolling to top!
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
    @ObservedObject private var homeAudio = QuranHomeAudioState.shared
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared

    let hasNavbar: Bool
    var extra: CGFloat = 0

    private var usesNativePhoneBottomAccessory: Bool {
        #if compiler(>=6.2)
        if #available(iOS 26.1, *), UIDevice.current.userInterfaceIdiom == .phone {
            return true
        }
        return false
        #else
        return false
        #endif
    }

    func body(content: Content) -> some View {
        let effectiveNavbar = hasNavbar && !chrome.isTabBarHidden
        let dockActive = homeAudio.hasActiveTrack && !chrome.isKeyboardVisible && chrome.activeDrawerCount == 0
        let raw = QuranDeviceMetrics.rawBottomInset
        let dockOffset = raw > 0 ? max(21, raw - 12) : 12
        let bottomClearance: CGFloat = {
            if effectiveNavbar {
                if usesNativePhoneBottomAccessory {
                    // Native iOS 26.1+ TabView + tabViewBottomAccessory automatically updates UIScrollView safeAreaInsets.bottom in lockstep!
                    return 16 + extra
                }
                // Fallback (< iOS 26.1): UITabBar insets for tab bar; add clearance only when GlobalSmartAudioDockOverlay floats above it.
                return (dockActive ? 64 : 16) + extra
            }
            if hasNavbar {
                // iPad root tabs (top tab bar, ScrollView already receives `raw` safe-area inset):
                let needed = dockActive ? max(16, (dockOffset + 46 + 14) - raw) : 16
                return needed + extra
            }
            // Pushed subpages (`hasNavbar == false`, ScrollViews use `.ignoresSafeArea(edges: .bottom)`):
            if dockActive {
                return (dockOffset + 46 + 14) + extra
            }
            return max(18, raw > 0 ? raw - 8 : 18) + extra
        }()

        content
            .padding(.bottom, bottomClearance)
            .animation(QuranLiquidSpring.tabBarLockstep, value: bottomClearance)
    }
}

private struct QuranRootScrollMinimizeBinder: UIViewRepresentable {
    var syncsRootTabBar: Bool = true

    func makeUIView(context: Context) -> BinderProbeView {
        let v = BinderProbeView()
        v.syncsRootTabBar = syncsRootTabBar
        v.isUserInteractionEnabled = false
        v.backgroundColor = .clear
        return v
    }

    func updateUIView(_ uiView: BinderProbeView, context: Context) {
        uiView.syncsRootTabBar = syncsRootTabBar
        uiView.rebindActiveScrollViewIfNeeded()
    }

    final class BinderProbeView: UIView {
        var syncsRootTabBar: Bool = true
        private weak var lastBoundScrollView: UIScrollView?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            DispatchQueue.main.async { [weak self] in
                self?.rebindActiveScrollViewIfNeeded()
            }
        }

        func rebindActiveScrollViewIfNeeded() {
            guard window != nil else { return }
            if let bound = lastBoundScrollView, bound.window != nil, bound.isScrollEnabled {
                return
            }
            var responder: UIResponder? = self
            var nearestVC: UIViewController?
            var enclosingNav: UINavigationController?
            var enclosingTBC: UITabBarController?

            while let r = responder {
                if nearestVC == nil, let vc = r as? UIViewController, !(vc is UINavigationController), !(vc is UITabBarController) {
                    nearestVC = vc
                }
                if enclosingNav == nil, let nav = r as? UINavigationController {
                    enclosingNav = nav
                }
                if enclosingTBC == nil, let tbc = r as? UITabBarController {
                    enclosingTBC = tbc
                    break
                }
                responder = r.next
            }

            let targetVC = enclosingNav?.topViewController ?? nearestVC
            guard let hostVC = targetVC, let rootView = hostVC.viewIfLoaded else { return }

            if syncsRootTabBar, let nav = enclosingNav, nav.viewControllers.count > 1 {
                return
            }

            var bestSV: UIScrollView?
            var bestArea: CGFloat = 0

            func scan(_ v: UIView, depth: Int) {
                guard depth <= 9, !v.isHidden, v.alpha > 0.05, v.isUserInteractionEnabled else { return }
                if let sv = v as? UIScrollView,
                   sv.isScrollEnabled,
                   sv.bounds.height > 220,
                   sv.bounds.width > 200 {
                    let area = sv.bounds.width * sv.bounds.height
                    if area >= bestArea {
                        bestArea = area
                        bestSV = sv
                    }
                    return
                }
                for sub in v.subviews {
                    scan(sub, depth: depth + 1)
                }
            }
            scan(rootView, depth: 0)

            if let sv = bestSV {
                // Eliminate UIKit's default 150ms button touch-down delay on BOTH root tabs and pushed subpages (SurahReaderView, Settings, PrayerTimes)!
                if sv.delaysContentTouches {
                    sv.delaysContentTouches = false
                }
                if !sv.canCancelContentTouches {
                    sv.canCancelContentTouches = true
                }
                if syncsRootTabBar {
                    if #available(iOS 15.0, *) {
                        if hostVC.contentScrollView(for: .bottom) !== sv || lastBoundScrollView !== sv {
                            hostVC.setContentScrollView(sv, for: .bottom)
                            lastBoundScrollView = sv
                        }
                    }
                } else {
                    lastBoundScrollView = sv
                }
            }

            if syncsRootTabBar,
               let tbc = enclosingTBC,
               !QuranTabBarAnimator.isStoreSubscreenActive,
               QuranTabBarAnimator.activeNavigationStackDepth(in: tbc, fallbackVC: hostVC) <= 1 {
                if #available(iOS 18.0, *), tbc.isTabBarHidden {
                    tbc.setTabBarHidden(false, animated: true)
                    QuranChromeOrchestrator.shared.setTabBarHidden(false, animated: true)
                }
            }
        }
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
            .background {
                QuranRootScrollMinimizeBinder(syncsRootTabBar: syncsRootTabBar)
                    .frame(width: 0, height: 0)
            }
            .onScrollPhaseChange { _, phase in
                if syncsRootTabBar {
                    QuranChromeOrchestrator.shared.setRootScrollActive(phase != .idle)
                } else {
                    QuranChromeOrchestrator.shared.setSubpageScrollActive(phase != .idle)
                }
            }
            .onScrollGeometryChange(for: StatusBarScrollMetrics.self) { geo in
                let y = max(0.0, geo.contentOffset.y + geo.contentInsets.top)
                let step: Int = {
                    if y <= 1.5 { return 0 }
                    let normalized = min(1.0, (y - 1.5) / 28.0)
                    return Int((normalized * 16.0).rounded())
                }()
                if syncsRootTabBar {
                    return StatusBarScrollMetrics(blurStep: step, pixelY: 0, scrollableRange: 0)
                }
                let range = max(0.0, geo.contentSize.height - geo.containerSize.height)
                let subpageBand = Int((min(y, max(0.0, range)) / 16.0).rounded(.down))
                return StatusBarScrollMetrics(
                    blurStep: step,
                    pixelY: subpageBand,
                    scrollableRange: range > 64 ? 1 : 0
                )
            } action: { oldMetrics, metrics in
                if !syncsRootTabBar && metrics.scrollableRange > 0 && metrics.pixelY != oldMetrics.pixelY {
                    QuranChromeOrchestrator.shared.handleSubpageVerticalScrollBand(
                        oldBand: oldMetrics.pixelY,
                        newBand: metrics.pixelY
                    )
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
                                if leading.systemIcon.hasPrefix("pin") || leading.systemIcon.hasPrefix("star") {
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

            // Row Foreground Content — Native iOS 18 UIKit direction-gated horizontal pan (`UIGestureRecognizerRepresentable`)
            // fails immediately on vertical/diagonal touches so `ScrollView` ALWAYS scrolls at 120Hz when touching any card!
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
        .gesture(
            QuranHorizontalRowSwipePanGesture(
                onBegan: {
                    isHorizontalLock = true
                    touchGuardToken &+= 1
                    suppressContentTouches = true
                    stampSwipeActivity()
                },
                onChanged: { dx in
                    handleHorizontalPanChanged(dx: dx)
                },
                onEnded: { dx, vx in
                    handleHorizontalPanEnded(dx: dx, velocityX: vx)
                }
            )
        )
    }

    private func handleHorizontalPanChanged(dx: CGFloat) {
        stampSwipeActivity()
        if !suppressContentTouches {
            suppressContentTouches = true
        }

        let baseOffset: CGFloat = settledSide == 1 ? revealOffset : (settledSide == -1 ? -revealOffset : 0)
        let proposed = baseOffset + dx

        if proposed > 0 {
            if settledSide == -1 {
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

    private func handleHorizontalPanEnded(dx: CGFloat, velocityX: CGFloat) {
        let priorSettled = settledSide
        isHorizontalLock = nil
        firedFullSwipe = false
        stampSwipeActivity()

        let tokenAtEnd = touchGuardToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
            if touchGuardToken == tokenAtEnd {
                suppressContentTouches = false
            }
        }

        let velUnit = velocityX / 360.0
        let clampedVel = min(10.0, max(-10.0, velUnit))
        let releaseSpring = Animation.interpolatingSpring(stiffness: 380, damping: 32, initialVelocity: clampedVel)

        if priorSettled == -1 && (offsetX > -revealOffset * 0.65 || velUnit > 2.0) {
            closeSwipe(animation: releaseSpring)
            return
        }
        if priorSettled == 1 && (offsetX < revealOffset * 0.65 || velUnit < -2.0) {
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
        } else if (offsetX > revealOffset * 0.38 || (offsetX > 18 && velUnit > 2.2)) && leadingAction != nil {
            withAnimation(releaseSpring) {
                offsetX = revealOffset
                settledSide = 1
            }
        } else if (-offsetX > revealOffset * 0.38 || (-offsetX > 18 && velUnit < -2.2)) && trailingAction != nil {
            withAnimation(releaseSpring) {
                offsetX = -revealOffset
                settledSide = -1
            }
        } else {
            closeSwipe(animation: releaseSpring)
        }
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
            if touchGuardToken == token {
                suppressContentTouches = false
            }
        }
    }
}

// MARK: - Unified Shared-Pass iOS 26 / 27 GlassEffectContainer Wrapper

struct QuranGlassCluster<Content: View>: View {
    var spacing: CGFloat = 10
    @ViewBuilder var content: () -> Content

    var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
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

// MARK: - Native iOS 26 / 27 Horizontal Cylindrical Drum Wheel Picker

struct QuranHorizontalWheelOption<Value: Hashable>: Identifiable, Equatable {
    let value: Value
    let label: String
    var subtitle: String? = nil

    var id: Value { value }
}

/// 120Hz ProMotion inertial drum physics driver for horizontal wheel pickers.
/// Delivers smooth frame-by-frame coasting across intermediate notches (never jumping over numbers)
/// and fires a crisp mechanical Taptic detent as every notch crosses the center lens.
@MainActor
final class QuranWheelInertialDriver: ObservableObject {
    @Published var scrollPos: CGFloat = 0
    @Published var isDragging: Bool = false
    @Published private(set) var isCoasting: Bool = false

    private var dragStartPos: CGFloat = 0
    private var velocitySlots: CGFloat = 0
    private var targetSlot: CGFloat = 0
    private var maxSlotBound: Int = 0
    private var lastNotch: Int = 0
    private var lastTimestamp: CFTimeInterval = 0
    private var displayLink: CADisplayLink?
    private var onNotchChanged: ((Int) -> Void)?

    var isInteracting: Bool {
        isDragging || isCoasting
    }

    deinit {
        displayLink?.invalidate()
    }

    func seedIfNeeded(index: Int) {
        let clamped = max(0, index)
        stopCoasting()
        scrollPos = CGFloat(clamped)
        lastNotch = clamped
    }

    func syncExternalSelection(index: Int, animated: Bool) {
        guard !isInteracting else { return }
        let target = max(0, index)
        guard abs(scrollPos - CGFloat(target)) > 0.01 else { return }
        if animated {
            animateToSlot(target, maxSlot: max(target, maxSlotBound), initialVelocity: 0, emitHaptics: false, onNotch: nil)
        } else {
            scrollPos = CGFloat(target)
            lastNotch = target
        }
    }

    func beginDrag(currentMaxSlot: Int) {
        stopCoasting()
        isDragging = true
        maxSlotBound = max(0, currentMaxSlot)
        dragStartPos = scrollPos
        lastNotch = min(maxSlotBound, max(0, Int(scrollPos.rounded())))
        QuranHaptics.prepareSlider()
    }

    func updateDrag(dx: CGFloat, pointsPerNotch: CGFloat, maxSlot: Int, onNotch: @escaping (Int) -> Void) {
        maxSlotBound = max(0, maxSlot)
        let maxF = CGFloat(maxSlotBound)
        let rawPos = dragStartPos - (dx / max(8, pointsPerNotch))
        let rubberPos: CGFloat
        if rawPos < 0 {
            rubberPos = -pow(-rawPos, 0.65) * 0.30
        } else if rawPos > maxF {
            rubberPos = maxF + pow(rawPos - maxF, 0.65) * 0.30
        } else {
            rubberPos = rawPos
        }
        scrollPos = rubberPos

        let nearest = min(maxSlotBound, max(0, Int(rawPos.rounded())))
        if nearest != lastNotch {
            lastNotch = nearest
            QuranHaptics.wheelDetent(velocityFactor: 0.25)
            onNotch(nearest)
        }
    }

    func endDrag(vx: CGFloat, pointsPerNotch: CGFloat, maxSlot: Int, onNotch: @escaping (Int) -> Void) {
        isDragging = false
        maxSlotBound = max(0, maxSlot)
        let maxF = CGFloat(maxSlotBound)
        let rawSlotVel = -vx / max(8, pointsPerNotch)
        let clampedVel = min(42.0, max(-42.0, rawSlotVel))
        let flingHorizon: CGFloat = maxSlotBound > 60 ? 0.26 : 0.20
        let projected = scrollPos + clampedVel * flingHorizon
        let snappedIdx = min(maxSlotBound, max(0, Int(min(maxF, max(0, projected)).rounded())))
        animateToSlot(snappedIdx, maxSlot: maxSlotBound, initialVelocity: clampedVel * 0.72, emitHaptics: true, onNotch: onNotch)
    }

    func rollToTappedSlot(_ targetIdx: Int, maxSlot: Int, onNotch: @escaping (Int) -> Void) {
        isDragging = false
        let clamped = min(max(0, maxSlot), max(0, targetIdx))
        guard abs(CGFloat(clamped) - scrollPos) > 0.01 else { return }
        animateToSlot(clamped, maxSlot: max(0, maxSlot), initialVelocity: 0, emitHaptics: true, onNotch: onNotch)
    }

    private func animateToSlot(
        _ slot: Int,
        maxSlot: Int,
        initialVelocity: CGFloat,
        emitHaptics: Bool,
        onNotch: ((Int) -> Void)?
    ) {
        stopCoasting()
        maxSlotBound = max(0, maxSlot)
        targetSlot = CGFloat(slot)
        velocitySlots = initialVelocity
        onNotchChanged = emitHaptics ? onNotch : nil

        if abs(scrollPos - targetSlot) < 0.004 && abs(velocitySlots) < 0.05 {
            scrollPos = targetSlot
            if lastNotch != slot {
                lastNotch = slot
                if emitHaptics {
                    QuranHaptics.wheelDetent(velocityFactor: 0.15)
                }
                onNotch?(slot)
            }
            return
        }

        isCoasting = true
        lastTimestamp = CACurrentMediaTime()
        let proxy = DisplayLinkProxy(owner: self)
        let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkProxy.tick(_:)))
        if #available(iOS 15.0, *) {
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
        }
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func stopCoasting() {
        displayLink?.invalidate()
        displayLink = nil
        if isCoasting {
            isCoasting = false
        }
    }

    fileprivate func stepCoasting(timestamp: CFTimeInterval) {
        let rawDt = timestamp - lastTimestamp
        lastTimestamp = timestamp
        let dt = CGFloat(min(1.0 / 30.0, max(1.0 / 240.0, rawDt)))

        // Critically-damped spring (omega = 14.5 -> stiffness = 210.25, damping = 29.0) — silky zero-overshoot glide!
        let displacement = scrollPos - targetSlot
        let stiffness: CGFloat = 210.25
        let damping: CGFloat = 29.0
        let accel = -stiffness * displacement - damping * velocitySlots
        velocitySlots += accel * dt
        scrollPos += velocitySlots * dt

        let currentNotch = min(maxSlotBound, max(0, Int(scrollPos.rounded())))
        if currentNotch != lastNotch {
            lastNotch = currentNotch
            if let cb = onNotchChanged {
                let velNorm = min(1.0, abs(velocitySlots) / 20.0)
                QuranHaptics.wheelDetent(velocityFactor: velNorm)
                cb(currentNotch)
            }
        }

        if abs(scrollPos - targetSlot) < 0.003 && abs(velocitySlots) < 0.04 {
            let finalIdx = min(maxSlotBound, max(0, Int(targetSlot.rounded())))
            scrollPos = targetSlot
            velocitySlots = 0
            if finalIdx != lastNotch {
                lastNotch = finalIdx
                if let cb = onNotchChanged {
                    QuranHaptics.wheelDetent(velocityFactor: 0.1)
                    cb(finalIdx)
                }
            }
            onNotchChanged = nil
            stopCoasting()
        }
    }

    private final class DisplayLinkProxy: NSObject {
        weak var owner: QuranWheelInertialDriver?
        init(owner: QuranWheelInertialDriver) {
            self.owner = owner
        }
        @MainActor @objc func tick(_ link: CADisplayLink) {
            guard let owner else {
                link.invalidate()
                return
            }
            owner.stepCoasting(timestamp: link.timestamp)
        }
    }
}

struct QuranHorizontalWheelPicker<Value: Hashable>: View {
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    enum Density {
        /// Compact numeric notches (e.g. 18pt ... 44pt, 11.0 ... 19.0) — shows 5–7 numbers around the drum.
        case numeric
        /// Short word/mode labels (e.g. List · Mushaf · Translation) — wide center lens, zero overlap.
        case label
        /// Longer font family titles (e.g. KFGQPC Uthmani · Amiri Quran · System).
        case wideLabel
    }

    let options: [QuranHorizontalWheelOption<Value>]
    @Binding var selection: Value
    var density: Density = .label
    var height: CGFloat = 36
    var usesLiquidGlassShell: Bool = false
    var onChanged: ((Value) -> Void)? = nil

    @StateObject private var driver = QuranWheelInertialDriver()
    @State private var didSeedInitial: Bool = false

    private var isDark: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var activeIndex: Int {
        options.firstIndex(where: { $0.value == selection }) ?? 0
    }

    private var slotAngle: CGFloat {
        switch density {
        case .numeric: return 0.37
        case .label: return 0.72
        case .wideLabel: return 0.84
        }
    }

    private var pointsPerNotch: CGFloat {
        switch density {
        case .numeric: return 28
        case .label: return 54
        case .wideLabel: return 68
        }
    }

    private func lensWidth(for totalWidth: CGFloat) -> CGFloat {
        switch density {
        case .numeric:
            return min(58, max(46, totalWidth * 0.22))
        case .label:
            return min(114, max(86, totalWidth * 0.38))
        case .wideLabel:
            return min(154, max(118, totalWidth * 0.48))
        }
    }

    var body: some View {
        let t = theme.tokens
        let scrollPos = driver.scrollPos
        let isDragging = driver.isDragging
        let isActiveSpin = driver.isInteracting

        GeometryReader { geo in
            let wheelW = max(120, geo.size.width)
            let drumRadius = wheelW * 0.47
            let centerLensW = lensWidth(for: wheelW)

            ZStack {
                // Outer Track Shell
                if usesLiquidGlassShell {
                    Capsule(style: .continuous)
                        .fill(Color.clear)
                        .quranGlassCapsule(interactive: true)
                } else {
                    Capsule(style: .continuous)
                        .fill(t.insetSurface)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(t.hairline, lineWidth: 0.75)
                        )
                }

                // Fixed Center iOS Selection Lens Capsule
                Capsule(style: .continuous)
                    .fill(isDark ? Color.white.opacity(0.14) : t.elevatedSurface)
                    .frame(width: centerLensW, height: max(24, height - 6))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(
                                isActiveSpin ? t.accent.opacity(0.48) : t.strongHairline,
                                lineWidth: isActiveSpin ? 1.0 : 0.85
                            )
                    )
                    .shadow(color: Color.black.opacity(isDark ? 0.20 : 0.06), radius: 3, x: 0, y: 1)
                    .scaleEffect(isDragging ? 1.028 : 1.0)
                    .animation(AppMotion.glassPress, value: isDragging)
                    .allowsHitTesting(false)

                // 3D Cylindrical Horizontal Drum Viewport (O(1) Windowed around scrollPos for 120Hz even on 286-ayah Surahs!)
                let centerSlot = Int(scrollPos.rounded())
                let visSpan = (density == .numeric) ? 6 : 4
                let minSlot = max(0, centerSlot - visSpan)
                let maxSlot = min(max(0, options.count - 1), centerSlot + visSpan)
                let maxTickSlot = min(max(0, options.count - 2), centerSlot + visSpan)

                ZStack {
                    // Precision Inter-Notch Dial Tick Marks (kept strictly outside the center selection lens!)
                    if options.count > 1 && minSlot <= maxTickSlot {
                        ForEach(minSlot...maxTickSlot, id: \.self) { tickIdx in
                            let tickTheta = (CGFloat(tickIdx) + 0.5 - scrollPos) * slotAngle
                            let xOff = sin(tickTheta) * drumRadius
                            if abs(tickTheta) < 1.36 && abs(xOff) > (centerLensW * 0.53) {
                                let depth = max(0, cos(tickTheta))
                                Capsule(style: .continuous)
                                    .fill(t.secondaryInk.opacity(Double(pow(depth, 1.5)) * (isDark ? 0.34 : 0.24)))
                                    .frame(width: 1.0, height: 6.0 + 3.5 * depth)
                                    .rotation3DEffect(
                                        .radians(Double(-tickTheta * 0.78)),
                                        axis: (x: 0, y: 1, z: 0),
                                        perspective: 0.34
                                    )
                                    .offset(x: xOff)
                            }
                        }
                    }

                    // Option Labels Projected onto the Horizontal Drum
                    if !options.isEmpty && minSlot <= maxSlot {
                        ForEach(minSlot...maxSlot, id: \.self) { idx in
                            let item = options[idx]
                            let deltaSlots = CGFloat(idx) - scrollPos
                            let theta = deltaSlots * slotAngle
                            if abs(theta) < 1.42 {
                                let depth = max(0, cos(theta))
                                let xOff = sin(theta) * drumRadius
                                let centerProximity = max(0, 1.0 - min(1.0, abs(deltaSlots) * 1.15))
                                let drumScale: CGFloat = 0.74 + 0.26 * depth
                                let drumOpacity = Double(0.22 + 0.78 * pow(depth, 1.35))
                                let isCentered = abs(deltaSlots) < 0.45

                                Text(item.label)
                                    .font(
                                        .system(
                                            size: density == .numeric ? 13.5 : 12.5,
                                            weight: isCentered ? .semibold : .medium,
                                            design: density == .numeric ? .rounded : .default
                                        )
                                        .monospacedDigit()
                                    )
                                    .foregroundStyle(
                                        isCentered
                                            ? (isActiveSpin ? t.accent : t.primaryInk)
                                            : t.secondaryInk.opacity(0.90)
                                    )
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.80)
                                    .frame(width: centerLensW - 12)
                                    .scaleEffect(drumScale + centerProximity * 0.02)
                                    .rotation3DEffect(
                                        .radians(Double(-theta * 0.78)),
                                        axis: (x: 0, y: 1, z: 0),
                                        perspective: 0.34
                                    )
                                    .opacity(drumOpacity)
                                    .offset(x: xOff)
                                    .zIndex(Double(depth * 10.0))
                            }
                        }
                    }
                }
                .frame(width: max(80, wheelW - 10), height: height)
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: .black, location: 0.10),
                            .init(color: .black, location: 0.90),
                            .init(color: .clear, location: 1.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .allowsHitTesting(false)
            }
            .frame(width: wheelW, height: height)
            .contentShape(Capsule(style: .continuous))
            .overlay(
                QuranWheelHorizontalGestureOverlay(
                    onPanBegan: {
                        driver.beginDrag(currentMaxSlot: max(0, options.count - 1))
                    },
                    onPanChanged: { dx in
                        guard !options.isEmpty else { return }
                        driver.updateDrag(
                            dx: dx,
                            pointsPerNotch: pointsPerNotch,
                            maxSlot: max(0, options.count - 1)
                        ) { notchIdx in
                            guard notchIdx >= 0, notchIdx < options.count else { return }
                            let candidate = options[notchIdx].value
                            if candidate != selection {
                                selection = candidate
                                onChanged?(candidate)
                            }
                        }
                    },
                    onPanEnded: { _, vx in
                        guard !options.isEmpty else { return }
                        driver.endDrag(
                            vx: vx,
                            pointsPerNotch: pointsPerNotch,
                            maxSlot: max(0, options.count - 1)
                        ) { notchIdx in
                            guard notchIdx >= 0, notchIdx < options.count else { return }
                            let candidate = options[notchIdx].value
                            if candidate != selection {
                                selection = candidate
                                onChanged?(candidate)
                            }
                        }
                    },
                    onTapAtX: { tapX in
                        guard !options.isEmpty else { return }
                        let tapOffsetFromCenter = tapX - (wheelW * 0.5)
                        if abs(tapOffsetFromCenter) <= (centerLensW * 0.40) {
                            return
                        }
                        let clampedSin = min(0.98, max(-0.98, tapOffsetFromCenter / max(1, drumRadius)))
                        let tappedTheta = asin(clampedSin)
                        let tappedSlot = (driver.scrollPos + tappedTheta / slotAngle).rounded()
                        let targetIdx = min(options.count - 1, max(0, Int(tappedSlot)))
                        driver.rollToTappedSlot(targetIdx, maxSlot: max(0, options.count - 1)) { notchIdx in
                            guard notchIdx >= 0, notchIdx < options.count else { return }
                            let candidate = options[notchIdx].value
                            if candidate != selection {
                                selection = candidate
                                onChanged?(candidate)
                            }
                        }
                    }
                )
            )
        }
        .frame(height: height)
        .onAppear {
            driver.seedIfNeeded(index: activeIndex)
            didSeedInitial = true
        }
        .onChange(of: selection) { _, _ in
            guard didSeedInitial else { return }
            driver.syncExternalSelection(index: activeIndex, animated: true)
        }
        .onChange(of: options) { _, _ in
            guard didSeedInitial else { return }
            driver.syncExternalSelection(index: activeIndex, animated: false)
        }
    }
}

/// Horizontal-only UIKit Pan + Tap recognizer that beats parent ScrollView/drawer pans cleanly so wheels NEVER stall or stutter!
private struct QuranWheelHorizontalGestureOverlay: UIViewRepresentable {
    var onPanBegan: () -> Void
    var onPanChanged: (CGFloat) -> Void
    var onPanEnded: (CGFloat, CGFloat) -> Void
    var onTapAtX: (CGFloat) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isExclusiveTouch = true
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        pan.delaysTouchesBegan = false
        pan.cancelsTouchesInView = true
        pan.delegate = context.coordinator
        view.addGestureRecognizer(pan)

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.require(toFail: pan)
        view.addGestureRecognizer(tap)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.parent = self
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: QuranWheelHorizontalGestureOverlay

        init(parent: QuranWheelHorizontalGestureOverlay) {
            self.parent = parent
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer,
                  let view = pan.view else { return true }
            let vel = pan.velocity(in: view)
            return abs(vel.x) >= abs(vel.y) * 0.50
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            guard gestureRecognizer is UIPanGestureRecognizer else { return false }
            return otherGestureRecognizer is UIPanGestureRecognizer
        }

        @objc func handlePan(_ recognizer: UIPanGestureRecognizer) {
            guard let view = recognizer.view else { return }
            let dx = recognizer.translation(in: view).x
            let vx = recognizer.velocity(in: view).x
            switch recognizer.state {
            case .began:
                parent.onPanBegan()
                parent.onPanChanged(dx)
            case .changed:
                parent.onPanChanged(dx)
            case .ended, .cancelled, .failed:
                parent.onPanEnded(dx, vx)
            default:
                break
            }
        }

        @objc func handleTap(_ recognizer: UITapGestureRecognizer) {
            guard let view = recognizer.view, recognizer.state == .ended else { return }
            parent.onTapAtX(recognizer.location(in: view).x)
        }
    }
}

// MARK: - Native Apple Stocks-Style Single-Row Continuous Horizontal Ticker

struct QuranStocksHorizontalTicker<Item: Identifiable, ItemContent: View>: View {
    @Environment(\.quranTheme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var chrome = QuranChromeOrchestrator.shared
    @ObservedObject private var perfPolicy = PerformancePolicyManager.shared

    let items: [Item]
    var speedPointsPerSecond: Double = 27.0
    var height: CGFloat = 42
    var spacing: CGFloat = 10
    @ViewBuilder let itemContent: (Item) -> ItemContent

    @State private var singleSequenceWidth: CGFloat = 0
    @State private var manualOffset: CGFloat = 0
    @State private var dragStartOffset: CGFloat = 0
    @State private var isUserDragging: Bool = false
    @State private var resumeAtDate: Date = .distantPast
    @State private var phaseAnchorDate: Date = Date()
    @State private var accumulatedAutoAdvance: CGFloat = 0

    var body: some View {
        let t = theme.tokens
        let shouldPauseAuto = items.isEmpty
            || isUserDragging
            || scenePhase != .active
            || chrome.activeDrawerCount > 0
            || !perfPolicy.allowsContinuousAmbientShaders

        GeometryReader { geo in
            let viewportW = max(120, geo.size.width)
            let cycleW = max(1, singleSequenceWidth + spacing)
            let copiesNeeded = singleSequenceWidth > 10
                ? max(2, Int(ceil((viewportW * 2.2) / cycleW)) + 1)
                : 2

            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: shouldPauseAuto)) { timeline in
                let now = timeline.date
                let liveAutoDelta: CGFloat = {
                    guard !shouldPauseAuto, now >= resumeAtDate else { return 0 }
                    let activeSince = max(phaseAnchorDate, resumeAtDate)
                    let elapsed = max(0, now.timeIntervalSince(activeSince))
                    return CGFloat(elapsed * speedPointsPerSecond)
                }()

                let rawTotal = accumulatedAutoAdvance + liveAutoDelta - manualOffset
                let wrappedOffset: CGFloat = {
                    guard singleSequenceWidth > 8 else { return 0 }
                    var m = rawTotal.truncatingRemainder(dividingBy: cycleW)
                    if m < 0 { m += cycleW }
                    return -m
                }()

                HStack(spacing: spacing) {
                    HStack(spacing: spacing) {
                        ForEach(items) { item in
                            itemContent(item)
                        }
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.size.width
                    } action: { measuredW in
                        if measuredW > 10 && abs(measuredW - singleSequenceWidth) > 0.5 {
                            singleSequenceWidth = measuredW
                        }
                    }

                    ForEach(1..<copiesNeeded, id: \.self) { _ in
                        HStack(spacing: spacing) {
                            ForEach(items) { item in
                                itemContent(item)
                            }
                        }
                        .fixedSize(horizontal: true, vertical: false)
                    }
                }
                .offset(x: wrappedOffset)
                .frame(height: height, alignment: .leading)
            }
            .frame(width: viewportW, height: height, alignment: .leading)
            .clipped()
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: .black, location: 0.045),
                        .init(color: .black, location: 0.955),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 10)
                    .onChanged { val in
                        guard abs(val.translation.width) > abs(val.translation.height) else { return }
                        if !isUserDragging {
                            let now = Date()
                            if now >= resumeAtDate {
                                let activeSince = max(phaseAnchorDate, resumeAtDate)
                                accumulatedAutoAdvance += CGFloat(max(0, now.timeIntervalSince(activeSince)) * speedPointsPerSecond)
                            }
                            phaseAnchorDate = now
                            isUserDragging = true
                            dragStartOffset = manualOffset
                        }
                        manualOffset = dragStartOffset + val.translation.width
                    }
                    .onEnded { val in
                        guard isUserDragging else { return }
                        let projected = val.predictedEndTranslation.width - val.translation.width
                        manualOffset = dragStartOffset + val.translation.width + projected * 0.25
                        isUserDragging = false
                        let now = Date()
                        phaseAnchorDate = now
                        resumeAtDate = now.addingTimeInterval(1.6)
                    }
            )
            .onAppear {
                phaseAnchorDate = Date()
            }
        }
        .frame(height: height)
        .background(t.elevatedSurface, in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(t.hairline, lineWidth: 0.75)
        )
    }
}

/// Native iOS 18+ UIKit horizontal-only pan recognizer (`UIGestureRecognizerRepresentable`) that fails immediately
/// on vertical/diagonal drags so parent `UIScrollView` vertical scrolling NEVER stalls when touching any card!
private struct QuranHorizontalRowSwipePanGesture: UIGestureRecognizerRepresentable {
    var onBegan: () -> Void
    var onChanged: (CGFloat) -> Void
    var onEnded: (CGFloat, CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {}

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        guard let view = recognizer.view else { return }
        let dx = recognizer.translation(in: view).x
        let vx = recognizer.velocity(in: view).x
        switch recognizer.state {
        case .began:
            onBegan()
            onChanged(dx)
        case .changed:
            onChanged(dx)
        case .ended, .cancelled, .failed:
            onEnded(dx, vx)
        default:
            break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer,
                  let view = pan.view else { return false }
            let vel = pan.velocity(in: view)
            // Strictly horizontal swipe only! Any vertical or diagonal scroll fails immediately so UIScrollView scrolls at 120Hz.
            return abs(vel.x) > max(24.0, abs(vel.y) * 1.38)
        }
    }
}

// MARK: - Progressive Viscous Liquid-Deformation Scroll Morph Engine (iOS 26 / 27 Native Liquid Glass)

/// Asymmetric C1/C2 cubic-Bezier liquid droplet silhouette that continuously deforms a 22pt rectangular card (`progress == 0`)
/// into an organic flowing liquid meniscus pulled toward `pullDirectionX` (`+1` upper-right orb, `-1` upper-left pillbar),
/// before condensing with `0.0pt` geometric error into a pure Circle or Capsule (`progress == 1`).
struct QuranLiquidFunnelDropShape: Shape {
    var progress: CGFloat
    var pullDirectionX: CGFloat
    var baseCornerRadius: CGFloat
    var velocityImpulse: CGFloat = 0

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(progress, baseCornerRadius) }
        set {
            progress = newValue.first
            baseCornerRadius = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let w = max(8.0, rect.width)
        let h = max(8.0, rect.height)
        let minDim = min(w, h)
        let maxR = minDim * 0.5
        let u = min(1.0, max(0.0, progress))
        // Skewed bell peaking around u ≈ 0.38 so liquid deformation begins immediately on scroll start and settles cleanly at u == 1.0
        let earlySkew = pow(u, 0.76)
        let deform = sin(earlySkew * .pi)
        let dir = min(1.0, max(-1.0, pullDirectionX))
        let baseR = min(maxR, max(6.0, baseCornerRadius))

        // Asymmetric vertex pull: far trailing corner tucks inward first into a liquid belly while leading targetward nose reaches toward the socket!
        let rightPull = max(0.0, dir)
        let leftPull = max(0.0, -dir)

        let tlDX = (rightPull * min(15.0, w * 0.085) - leftPull * min(9.5, w * 0.055)) * deform
        let tlDY = (rightPull * min(7.5, h * 0.075) - leftPull * min(10.5, h * 0.115)) * deform

        let trDX = (rightPull * min(11.5, w * 0.075) - leftPull * min(15.0, w * 0.085)) * deform
        let trDY = (-rightPull * min(11.5, h * 0.125) + leftPull * min(7.5, h * 0.075)) * deform

        let brDX = (-rightPull * min(9.0, w * 0.060) - leftPull * min(24.0, w * 0.145)) * deform
        let brDY = (-rightPull * min(7.0, h * 0.070) - leftPull * min(12.5, h * 0.125)) * deform

        let blDX = (rightPull * min(24.0, w * 0.145) + leftPull * min(9.0, w * 0.060)) * deform
        let blDY = (-rightPull * min(12.5, h * 0.125) - leftPull * min(7.0, h * 0.070)) * deform

        let pTL = CGPoint(x: rect.minX + tlDX, y: rect.minY + tlDY)
        let pTR = CGPoint(x: rect.maxX + trDX, y: rect.minY + trDY)
        let pBR = CGPoint(x: rect.maxX + brDX, y: rect.maxY + brDY)
        let pBL = CGPoint(x: rect.minX + blDX, y: rect.maxY + blDY)

        // Asymmetric corner liquefaction: trailing corners melt wide into a round droplet belly while the leading nose tapers into a drawn meniscus
        let meltedBellyR = min(maxR, baseR + (maxR - baseR) * min(1.0, deform * 1.52))
        let meltedFlankR = min(maxR, baseR + (maxR - baseR) * min(1.0, deform * 1.22))
        let leadingNoseR = min(maxR, max(12.0, baseR * (1.0 - 0.18 * deform) + (maxR - baseR) * pow(u, 1.35)))

        var rTL = dir >= 0 ? meltedFlankR : leadingNoseR
        var rTR = dir >= 0 ? leadingNoseR : meltedFlankR
        var rBR = dir >= 0 ? meltedFlankR : meltedBellyR
        var rBL = dir >= 0 ? meltedBellyR : meltedFlankR

        func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
            max(1.0, hypot(b.x - a.x, b.y - a.y))
        }
        func unit(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
            let d = dist(a, b)
            return CGPoint(x: (b.x - a.x) / d, y: (b.y - a.y) / d)
        }

        let topLen = dist(pTL, pTR)
        let rightLen = dist(pTR, pBR)
        let bottomLen = dist(pBR, pBL)
        let leftLen = dist(pBL, pTL)

        // Proportional radius clamping guarantees zero self-intersection at every aspect ratio from wide card to 36pt orb!
        if rTL + rTR > topLen * 0.96 {
            let s = (topLen * 0.96) / max(0.001, rTL + rTR)
            rTL *= s; rTR *= s
        }
        if rTR + rBR > rightLen * 0.96 {
            let s = (rightLen * 0.96) / max(0.001, rTR + rBR)
            rTR *= s; rBR *= s
        }
        if rBR + rBL > bottomLen * 0.96 {
            let s = (bottomLen * 0.96) / max(0.001, rBR + rBL)
            rBR *= s; rBL *= s
        }
        if rBL + rTL > leftLen * 0.96 {
            let s = (leftLen * 0.96) / max(0.001, rBL + rTL)
            rBL *= s; rTL *= s
        }

        let uTop = unit(pTL, pTR)
        let uRight = unit(pTR, pBR)
        let uBottom = unit(pBR, pBL)
        let uLeft = unit(pBL, pTL)

        let topStart = CGPoint(x: pTL.x + uTop.x * rTL, y: pTL.y + uTop.y * rTL)
        let topEnd = CGPoint(x: pTR.x - uTop.x * rTR, y: pTR.y - uTop.y * rTR)

        let rightStart = CGPoint(x: pTR.x + uRight.x * rTR, y: pTR.y + uRight.y * rTR)
        let rightEnd = CGPoint(x: pBR.x - uRight.x * rBR, y: pBR.y - uRight.y * rBR)

        let bottomStart = CGPoint(x: pBR.x + uBottom.x * rBR, y: pBR.y + uBottom.y * rBR)
        let bottomEnd = CGPoint(x: pBL.x - uBottom.x * rBL, y: pBL.y - uBottom.y * rBL)

        let leftStart = CGPoint(x: pBL.x + uLeft.x * rBL, y: pBL.y + uLeft.y * rBL)
        let leftEnd = CGPoint(x: pTL.x - uLeft.x * rTL, y: pTL.y - uLeft.y * rTL)

        // Subtle fluid surface-tension bowing along the top meniscus (concave waist pull) & bottom belly (plush convex sag)
        let velBoost = 1.0 + min(0.55, abs(velocityImpulse) * 0.45)
        let topWaistDipY = deform * min(5.5, h * 0.065)
        let bottomBellySagY = deform * min(7.0, h * 0.085) * velBoost
        let k: CGFloat = 0.565 // Continuous squircle-grade cubic handle factor

        var path = Path()
        path.move(to: topStart)

        // Top edge (gently drawn meniscus curve)
        path.addCurve(
            to: topEnd,
            control1: CGPoint(
                x: topStart.x + (topEnd.x - topStart.x) * 0.34,
                y: topStart.y + (topEnd.y - topStart.y) * 0.34 + topWaistDipY * 0.55
            ),
            control2: CGPoint(
                x: topStart.x + (topEnd.x - topStart.x) * 0.68,
                y: topStart.y + (topEnd.y - topStart.y) * 0.68 + topWaistDipY * 0.35
            )
        )

        // Top-Right corner
        path.addCurve(
            to: rightStart,
            control1: CGPoint(x: topEnd.x + uTop.x * rTR * k, y: topEnd.y + uTop.y * rTR * k),
            control2: CGPoint(x: rightStart.x - uRight.x * rTR * k, y: rightStart.y - uRight.y * rTR * k)
        )

        // Right edge
        path.addLine(to: rightEnd)

        // Bottom-Right corner
        path.addCurve(
            to: bottomStart,
            control1: CGPoint(x: rightEnd.x + uRight.x * rBR * k, y: rightEnd.y + uRight.y * rBR * k),
            control2: CGPoint(x: bottomStart.x - uBottom.x * rBR * k, y: bottomStart.y - uBottom.y * rBR * k)
        )

        // Bottom edge (plush liquid droplet belly)
        path.addCurve(
            to: bottomEnd,
            control1: CGPoint(
                x: bottomStart.x + (bottomEnd.x - bottomStart.x) * 0.33,
                y: bottomStart.y + (bottomEnd.y - bottomStart.y) * 0.33 + bottomBellySagY
            ),
            control2: CGPoint(
                x: bottomStart.x + (bottomEnd.x - bottomStart.x) * 0.67,
                y: bottomStart.y + (bottomEnd.y - bottomStart.y) * 0.67 + bottomBellySagY
            )
        )

        // Bottom-Left corner
        path.addCurve(
            to: leftStart,
            control1: CGPoint(x: bottomEnd.x + uBottom.x * rBL * k, y: bottomEnd.y + uBottom.y * rBL * k),
            control2: CGPoint(x: leftStart.x - uLeft.x * rBL * k, y: leftStart.y - uLeft.y * rBL * k)
        )

        // Left edge
        path.addLine(to: leftEnd)

        // Top-Left corner
        path.addCurve(
            to: topStart,
            control1: CGPoint(x: leftEnd.x + uLeft.x * rTL * k, y: leftEnd.y + uLeft.y * rTL * k),
            control2: CGPoint(x: topStart.x - uTop.x * rTL * k, y: topStart.y - uTop.y * rTL * k)
        )

        path.closeSubpath()
        return path
    }
}

/// GPU `CATransform3D` perspective & fluid funnel shear applied to dissolving card interiors so the picture/text
/// visibly bends and pours like liquid toward the destination corner instead of shrinking like a rigid rectangular JPEG.
struct QuranLiquidKeystoneWarpEffect: GeometryEffect {
    var progress: CGFloat
    var pullDirectionX: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let u = min(1.0, max(0.0, progress))
        let bend = sin(min(1.0, u / 0.68) * .pi) * (u < 0.68 ? 1.0 : 0.0)
        guard bend > 0.002 else { return ProjectionTransform(.identity) }

        let cx = size.width * 0.5
        let cy = size.height * 0.5
        let dir = min(1.0, max(-1.0, pullDirectionX))

        var t = CATransform3DIdentity
        t = CATransform3DTranslate(t, cx, cy, 0)
        t.m34 = -1.0 / 480.0
        // Pitch top plane away/upward toward the header funnel while banking slightly into the horizontal pull stream
        let pitchRad = CGFloat(11.5 * .pi / 180.0) * bend
        let yawRad = CGFloat(9.5 * .pi / 180.0) * bend * dir
        t = CATransform3DRotate(t, pitchRad, 1, 0, 0)
        t = CATransform3DRotate(t, yawRad, 0, 1, 0)
        // Subtle diagonal liquid shear toward the pouring meniscus nose
        var shear = CATransform3DIdentity
        shear.m21 = Double(-0.075 * bend * dir)
        shear.m12 = Double(-0.085 * bend * dir)
        t = CATransform3DConcat(shear, t)
        t = CATransform3DTranslate(t, -cx, -cy, 0)
        return ProjectionTransform(t)
    }
}

/// Translucent refractive chromatic liquid ribbons that carry the dissolving card's sky/theme pigments as swirling
/// liquid-glass caustics during `0.05 ..< 0.88`, bridging the transition from rich artwork to pure crystal iOS Liquid Glass.
struct QuranLiquidChromaticSwirlView: View {
    let progress: CGFloat
    let pullDirectionX: CGFloat
    let primaryTint: Color
    let secondaryTint: Color
    let highlightTint: Color
    let isDark: Bool

    private static func smooth(_ e0: CGFloat, _ e1: CGFloat, _ x: CGFloat) -> CGFloat {
        let t = min(1.0, max(0.0, (x - e0) / max(0.0001, e1 - e0)))
        return t * t * (3.0 - 2.0 * t)
    }

    var body: some View {
        let p = min(1.0, max(0.0, progress))
        let fadeIn = Self.smooth(0.04, 0.24, p)
        let fadeOut = 1.0 - Self.smooth(0.48, 0.88, p)
        let envelope = Double(fadeIn * fadeOut)

        if envelope > 0.008 {
            GeometryReader { geo in
                let w = max(12.0, geo.size.width)
                let h = max(12.0, geo.size.height)
                let phase = Double(p) * .pi * 2.2
                let dir = Double(pullDirectionX)

                ZStack {
                    // Flowing primary pigment wave drawn toward the pouring corner
                    RadialGradient(
                        colors: [
                            primaryTint.opacity((isDark ? 0.54 : 0.46) * envelope),
                            secondaryTint.opacity((isDark ? 0.30 : 0.24) * envelope),
                            .clear
                        ],
                        center: UnitPoint(
                            x: 0.50 + 0.24 * dir * Double(p) + 0.12 * cos(phase),
                            y: 0.52 - 0.20 * Double(p) + 0.10 * sin(phase)
                        ),
                        startRadius: 2,
                        endRadius: max(w, h) * 0.72
                    )

                    // Counter-rotating golden/accent caustic refraction ribbon
                    RadialGradient(
                        colors: [
                            highlightTint.opacity((isDark ? 0.48 : 0.52) * envelope),
                            Color.white.opacity((isDark ? 0.18 : 0.38) * envelope),
                            .clear
                        ],
                        center: UnitPoint(
                            x: 0.46 + 0.28 * dir * sin(Double(p) * .pi * 0.85),
                            y: 0.38 - 0.16 * Double(p)
                        ),
                        startRadius: 1,
                        endRadius: max(w, h) * 0.54
                    )

                    // Specular liquid meniscus crest highlight sweeping across the deforming droplet
                    LinearGradient(
                        stops: [
                            .init(color: Color.white.opacity((isDark ? 0.30 : 0.68) * envelope), location: 0.0),
                            .init(color: highlightTint.opacity(0.20 * envelope), location: 0.38),
                            .init(color: .clear, location: 0.76)
                        ],
                        startPoint: dir >= 0 ? .topTrailing : .topLeading,
                        endPoint: dir >= 0 ? .bottomLeading : .bottomTrailing
                    )
                }
            }
            .allowsHitTesting(false)
        }
    }
}

/// Tangent-continuous hyperbolic-waist C1/C2 Metaball Liquid Tendril Shape connecting a flowing liquid droplet's
/// leading region (`source`) to its header socket (`target`) as surface tension pulls the droplet home.
struct QuranMetaballLiquidTendrilShape: Shape {
    var source: CGPoint
    var target: CGPoint
    var sourceRadius: CGFloat
    var targetRadius: CGFloat
    var waistPinch: CGFloat // 0.18 ... 0.68

    func path(in _: CGRect) -> Path {
        let dx = target.x - source.x
        let dy = target.y - source.y
        let dist = hypot(dx, dy)
        guard dist > 3.0 else { return Path() }

        let ux = dx / dist
        let uy = dy / dist
        let nx = -uy
        let ny = ux

        let rS = max(4.0, sourceRadius)
        let rT = max(4.0, targetRadius)
        let waistR = max(2.2, min(rS, rT) * min(0.75, max(0.14, waistPinch)))

        // Anchor slightly inside both bodies so the native Liquid Glass tendril fuses seamlessly with the main droplet
        let pS = CGPoint(x: source.x + ux * (rS * 0.18), y: source.y + uy * (rS * 0.18))
        let pT = CGPoint(x: target.x - ux * (rT * 0.10), y: target.y - uy * (rT * 0.10))
        let mid = CGPoint(x: (pS.x + pT.x) * 0.5, y: (pS.y + pT.y) * 0.5)

        let sL = CGPoint(x: pS.x + nx * rS, y: pS.y + ny * rS)
        let sR = CGPoint(x: pS.x - nx * rS, y: pS.y - ny * rS)
        let tL = CGPoint(x: pT.x + nx * rT, y: pT.y + ny * rT)
        let tR = CGPoint(x: pT.x - nx * rT, y: pT.y - ny * rT)

        let cL = CGPoint(x: mid.x + nx * waistR, y: mid.y + ny * waistR)
        let cR = CGPoint(x: mid.x - nx * waistR, y: mid.y - ny * waistR)

        var path = Path()
        path.move(to: sL)
        // Left concave hyperbolic meniscus wall
        path.addQuadCurve(to: tL, control: cL)
        // Rounded leading socket cap
        path.addArc(
            center: pT,
            radius: rT,
            startAngle: .radians(Double(atan2(ny, nx))),
            endAngle: .radians(Double(atan2(-ny, -nx))),
            clockwise: false
        )
        // Right concave hyperbolic meniscus wall
        path.addQuadCurve(to: sR, control: cR)
        // Rounded source root cap
        path.addArc(
            center: pS,
            radius: rS,
            startAngle: .radians(Double(atan2(-ny, -nx))),
            endAngle: .radians(Double(atan2(ny, nx))),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

/// Renders the live hardware-refractive Liquid Glass metaball stream neck between the deforming droplet and its destination socket.
struct QuranMetaballLiquidBridgeView: View {
    let progress: CGFloat
    let sourceCenter: CGPoint
    let targetCenter: CGPoint
    let sourceSpan: CGSize
    let targetHeight: CGFloat
    let tint: Color
    let isDark: Bool

    private static func smooth(_ e0: CGFloat, _ e1: CGFloat, _ x: CGFloat) -> CGFloat {
        let t = min(1.0, max(0.0, (x - e0) / max(0.0001, e1 - e0)))
        return t * t * (3.0 - 2.0 * t)
    }

    var body: some View {
        let p = min(1.0, max(0.0, progress))
        // Engage as the liquefied droplet approaches within ~136pt of the header socket, pinching cleanly before the 0.996 handoff!
        let gate = Self.smooth(0.20, 0.42, p) * (1.0 - Self.smooth(0.84, 0.95, p))
        let dx = targetCenter.x - sourceCenter.x
        let dy = targetCenter.y - sourceCenter.y
        let rawDist = hypot(dx, dy)

        if gate > 0.01 && rawDist > 7.0 && rawDist < 148.0 {
            let ux = dx / max(1.0, rawDist)
            let uy = dy / max(1.0, rawDist)
            // Anchor tendril at the leading meniscus nose of the droplet
            let noseAnchor = CGPoint(
                x: sourceCenter.x + ux * min(sourceSpan.width * 0.28, 34.0),
                y: sourceCenter.y + uy * min(sourceSpan.height * 0.28, 26.0)
            )
            let bridgeDist = hypot(targetCenter.x - noseAnchor.x, targetCenter.y - noseAnchor.y)
            let proximity = 1.0 - min(1.0, max(0.0, (bridgeDist - 12.0) / 126.0))
            let visAlpha = Double(gate * (0.38 + 0.62 * proximity))

            let srcR = min(targetHeight * 0.46, max(9.0, min(sourceSpan.width, sourceSpan.height) * 0.24))
            let dstR = targetHeight * (0.28 + 0.16 * proximity)
            let pinch = 0.20 + 0.38 * proximity
            let tendril = QuranMetaballLiquidTendrilShape(
                source: noseAnchor,
                target: targetCenter,
                sourceRadius: srcR,
                targetRadius: dstR,
                waistPinch: pinch
            )

            ZStack {
                Color.clear
                    .quranGlassShape(tendril)

                tendril
                    .fill(
                        LinearGradient(
                            colors: [
                                tint.opacity((isDark ? 0.24 : 0.18) * visAlpha),
                                Color.white.opacity((isDark ? 0.12 : 0.34) * visAlpha)
                            ],
                            startPoint: .bottom,
                            endPoint: .top
                        )
                    )

                tendril
                    .stroke(
                        Color.white.opacity((isDark ? 0.34 : 0.72) * visAlpha),
                        lineWidth: 0.85
                    )
            }
            .opacity(visAlpha)
            .allowsHitTesting(false)
        }
    }
}

