import Foundation
import CoreLocation
import WidgetKit
import SwiftUI

// MARK: - Live Apple-Compass-Grade Qibla & Automatic GPS Location Service

@MainActor
final class QuranQiblaService: NSObject, ObservableObject {
    static let shared = QuranQiblaService()

    @Published private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published private(set) var currentHeadingDegrees: Double = 0
    /// Unwrapped cumulative heading so rotating across 359° <-> 1° NEVER spins backward 358°!
    @Published private(set) var continuousDialRotation: Double = 0
    @Published private(set) var hasLiveHeading: Bool = false
    @Published private(set) var headingAccuracy: Double = -1
    @Published private(set) var liveCoordinate: CLLocationCoordinate2D? = nil
    @Published private(set) var detectedCityName: String? = nil
    @Published private(set) var isLocatingGPS: Bool = false
    @Published private(set) var isAlignedToQibla: Bool = false

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var isCompassSessionActive: Bool = false
    private var passiveWidgetSubscribers: Int = 0
    private var lastRawHeading: Double? = nil
    private var targetQiblaDegrees: Double = 295.0
    private var wasAlignedLastTick: Bool = false
    private var onGPSLocationResolved: ((String) -> Void)? = nil

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.headingFilter = 1.2
        authorizationStatus = manager.authorizationStatus
    }

    #if targetEnvironment(simulator)
    func seedSimulatorAcceptedState() {
        authorizationStatus = .authorizedWhenInUse
        liveCoordinate = CLLocationCoordinate2D(latitude: -6.2088, longitude: 106.8456)
        detectedCityName = "Jakarta"
        targetQiblaDegrees = 295.15
        currentHeadingDegrees = 295.15
        continuousDialRotation = -295.15
        headingAccuracy = 4.0
        hasLiveHeading = true
        isAlignedToQibla = true
        isLocatingGPS = false
    }
    #endif

    func updateTargetQibla(_ bearing: Double) {
        targetQiblaDegrees = bearing
        if isCompassSessionActive {
            evaluateAlignment()
        }
    }

    func startCompass(qiblaBearing: Double) {
        isCompassSessionActive = true
        wasAlignedLastTick = false
        targetQiblaDegrees = qiblaBearing
        #if targetEnvironment(simulator)
        if let scene = ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"], !scene.isEmpty {
            seedSimulatorAcceptedState()
            return
        }
        #endif
        authorizationStatus = manager.authorizationStatus
        if authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        }
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    func stopCompass() {
        isCompassSessionActive = false
        wasAlignedLastTick = false
        if passiveWidgetSubscribers <= 0 {
            manager.stopUpdatingHeading()
        }
    }

    /// Lightweight passive magnetometer subscription for the in-app `Read` Qibla widget (0 location prompts, 0 ghost haptics!).
    func beginPassiveMagnetometer(qiblaBearing: Double) {
        passiveWidgetSubscribers += 1
        targetQiblaDegrees = qiblaBearing
        authorizationStatus = manager.authorizationStatus
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            if liveCoordinate == nil {
                manager.requestLocation()
            }
        }
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    func endPassiveMagnetometer() {
        passiveWidgetSubscribers = max(0, passiveWidgetSubscribers - 1)
        if !isCompassSessionActive && passiveWidgetSubscribers == 0 {
            manager.stopUpdatingHeading()
        }
    }

    func requestGPSForPrayerTimes(completion: @escaping (String) -> Void) {
        isLocatingGPS = true
        onGPSLocationResolved = completion
        authorizationStatus = manager.authorizationStatus
        switch authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            isLocatingGPS = false
        }
    }

    /// Signed angular difference (-180° ... +180°) from current heading toward Qibla.
    var angularOffsetToQibla: Double {
        var diff = (targetQiblaDegrees - currentHeadingDegrees).truncatingRemainder(dividingBy: 360.0)
        if diff > 180 { diff -= 360 }
        if diff < -180 { diff += 360 }
        return diff
    }

    private func evaluateAlignment() {
        guard (isCompassSessionActive || passiveWidgetSubscribers > 0), hasLiveHeading else {
            if isAlignedToQibla { isAlignedToQibla = false }
            wasAlignedLastTick = false
            return
        }
        let absDiff = abs(angularOffsetToQibla)
        // Hysteresis: snap ON at <= 3.5°, release at > 5.5° so it never chatters on the threshold!
        let nextAligned = wasAlignedLastTick ? (absDiff <= 5.5) : (absDiff <= 3.5)
        if nextAligned != isAlignedToQibla {
            isAlignedToQibla = nextAligned
        }
        if isCompassSessionActive && nextAligned && !wasAlignedLastTick && UIApplication.shared.applicationState == .active {
            QuranHaptics.success()
        }
        wasAlignedLastTick = nextAligned
    }

    private func ingestHeading(_ newHeading: CLHeading) {
        // Strictly ignore any magnetometer callbacks whenever both Qibla Sheet and Read Widget are inactive (0% idle CPU!)
        guard isCompassSessionActive || passiveWidgetSubscribers > 0 else {
            manager.stopUpdatingHeading()
            return
        }
        let raw = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        guard raw >= 0 else { return }

        if abs(newHeading.headingAccuracy - headingAccuracy) >= 1.0 {
            headingAccuracy = newHeading.headingAccuracy
        }
        currentHeadingDegrees = raw
        if !hasLiveHeading {
            hasLiveHeading = true
        }

        if let prev = lastRawHeading {
            var delta = (raw - prev).truncatingRemainder(dividingBy: 360.0)
            if delta > 180 { delta -= 360 }
            if delta < -180 { delta += 360 }
            continuousDialRotation -= delta
        } else {
            continuousDialRotation = -raw
        }
        lastRawHeading = raw
        evaluateAlignment()
    }

    private func ingestLocations(_ locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        liveCoordinate = loc.coordinate
        let lat = loc.coordinate.latitude
        let lon = loc.coordinate.longitude

        geocoder.cancelGeocode()
        geocoder.reverseGeocodeLocation(loc) { [weak self] placemarks, _ in
            let city = placemarks?.first?.locality
                ?? placemarks?.first?.subAdministrativeArea
                ?? placemarks?.first?.administrativeArea
                ?? "GPS"
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.detectedCityName = city
                self.isLocatingGPS = false
                PrayerCityPreset.saveGPSLocation(latitude: lat, longitude: lon, cityName: city)
                WidgetCenter.shared.reloadAllTimelines()
                let newBearing = QuranPrayerCalculator.qiblaBearing(latitude: lat, longitude: lon)
                self.targetQiblaDegrees = newBearing
                if self.isCompassSessionActive {
                    self.evaluateAlignment()
                }
                if let cb = self.onGPSLocationResolved {
                    self.onGPSLocationResolved = nil
                    cb(city)
                }
            }
        }
    }
}

extension QuranQiblaService: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.authorizationStatus = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                // ONLY request GPS or start Magnetometer if the user actively opened Qibla Compass or tapped GPS!
                if self.isLocatingGPS || self.isCompassSessionActive {
                    self.manager.requestLocation()
                }
                if self.isCompassSessionActive && CLLocationManager.headingAvailable() {
                    self.manager.startUpdatingHeading()
                }
            } else if status == .denied || status == .restricted {
                self.isLocatingGPS = false
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        Task { @MainActor [weak self] in
            self?.ingestHeading(newHeading)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor [weak self] in
            self?.ingestLocations(locations)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            self?.isLocatingGPS = false
        }
    }
}

