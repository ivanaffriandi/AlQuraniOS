import Foundation
import UIKit
import CoreHaptics

// MARK: - Warm Rhythmic Heartbeat Haptics for 0.8s "Hold to say Aamiin" Gesture

@MainActor
final class FaithCircleHeartbeatHaptics {
    static let shared = FaithCircleHeartbeatHaptics()

    private var engine: CHHapticEngine?
    private var player: CHHapticPatternPlayer?
    private let softImpact = UIImpactFeedbackGenerator(style: .soft)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let notification = UINotificationFeedbackGenerator()
    private var fallbackTimerTask: Task<Void, Never>?

    private init() {
        prepareEngineIfSupported()
    }

    private var supportsCoreHaptics: Bool {
        CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }

    private func prepareEngineIfSupported() {
        guard supportsCoreHaptics else { return }
        do {
            let eng = try CHHapticEngine()
            eng.playsHapticsOnly = true
            eng.isAutoShutdownEnabled = true
            eng.resetHandler = { [weak self] in
                try? self?.engine?.start()
            }
            self.engine = eng
        } catch {
            self.engine = nil
        }
    }

    /// Plays a 0.80-second rhythmic "lub-dub ... lub-dub ... warm completion" heartbeat sequence during press-and-hold.
    func startHoldHeartbeat() {
        stopHoldHeartbeat()

        if supportsCoreHaptics, let engine {
            do {
                try engine.start()
                let events: [CHHapticEvent] = [
                    // Beat 1: Gentle "lub-dub"
                    CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.46),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.22)
                        ],
                        relativeTime: 0.03
                    ),
                    CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.62),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.30)
                        ],
                        relativeTime: 0.16
                    ),
                    // Subtle warm continuous swell bridging toward completion
                    CHHapticEvent(
                        eventType: .hapticContinuous,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.28),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.16)
                        ],
                        relativeTime: 0.22,
                        duration: 0.52
                    ),
                    // Beat 2: Deeper resonant "lub-dub" right before 0.8s completion
                    CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.68),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.28)
                        ],
                        relativeTime: 0.44
                    ),
                    CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.86),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.36)
                        ],
                        relativeTime: 0.58
                    )
                ]
                let pattern = try CHHapticPattern(events: events, parameters: [])
                let createdPlayer = try engine.makePlayer(with: pattern)
                self.player = createdPlayer
                try createdPlayer.start(atTime: CHHapticTimeImmediate)
                return
            } catch {
                // Fall through to UIImpactFeedbackGenerator sequence
            }
        }

        // Graceful fallback when CoreHaptics hardware is unavailable
        softImpact.prepare()
        mediumImpact.prepare()
        fallbackTimerTask = Task { @MainActor in
            softImpact.impactOccurred(intensity: 0.55)
            try? await Task.sleep(nanoseconds: 140_000_000)
            guard !Task.isCancelled else { return }
            mediumImpact.impactOccurred(intensity: 0.72)
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard !Task.isCancelled else { return }
            softImpact.impactOccurred(intensity: 0.70)
            try? await Task.sleep(nanoseconds: 140_000_000)
            guard !Task.isCancelled else { return }
            mediumImpact.impactOccurred(intensity: 0.90)
        }
    }

    func stopHoldHeartbeat() {
        fallbackTimerTask?.cancel()
        fallbackTimerTask = nil
        try? player?.stop(atTime: CHHapticTimeImmediate)
        player = nil
    }

    func playAamiinCompletionBloom() {
        stopHoldHeartbeat()
        if supportsCoreHaptics, let engine {
            do {
                try engine.start()
                let events: [CHHapticEvent] = [
                    CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.95),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.42)
                        ],
                        relativeTime: 0.0
                    ),
                    CHHapticEvent(
                        eventType: .hapticContinuous,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.42),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.18)
                        ],
                        relativeTime: 0.04,
                        duration: 0.18
                    )
                ]
                let pattern = try CHHapticPattern(events: events, parameters: [])
                let p = try engine.makePlayer(with: pattern)
                try p.start(atTime: CHHapticTimeImmediate)
                return
            } catch {}
        }
        rigidImpact.impactOccurred(intensity: 0.85)
        notification.notificationOccurred(.success)
    }
}
