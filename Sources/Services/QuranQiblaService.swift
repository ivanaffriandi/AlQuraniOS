import Foundation
import CoreLocation
import SwiftUI

// MARK: - Live Apple-Compass-Grade Qibla & Automatic GPS Location Service

@MainActor
final class QuranQiblaService: NSObject, ObservableObject {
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
    private var lastRawHeading: Double? = nil
    private var targetQiblaDegrees: Double = 295.0
    private var wasAlignedLastTick: Bool = false
    private var onGPSLocationResolved: ((String) -> Void)? = nil

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.headingFilter = 0.8
        authorizationStatus = manager.authorizationStatus
    }

    func updateTargetQibla(_ bearing: Double) {
        targetQiblaDegrees = bearing
        evaluateAlignment()
    }

    func startCompass(qiblaBearing: Double) {
        targetQiblaDegrees = qiblaBearing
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
        manager.stopUpdatingHeading()
        wasAlignedLastTick = false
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
        guard hasLiveHeading else {
            isAlignedToQibla = false
            return
        }
        let absDiff = abs(angularOffsetToQibla)
        // Hysteresis: snap ON at <= 3.5°, release at > 5.5° so it never chatters on the threshold!
        let nextAligned = wasAlignedLastTick ? (absDiff <= 5.5) : (absDiff <= 3.5)
        if nextAligned != isAlignedToQibla {
            isAlignedToQibla = nextAligned
        }
        if nextAligned && !wasAlignedLastTick {
            QuranHaptics.success()
        }
        wasAlignedLastTick = nextAligned
    }

    private func ingestHeading(_ newHeading: CLHeading) {
        let raw = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        guard raw >= 0 else { return }

        headingAccuracy = newHeading.headingAccuracy
        currentHeadingDegrees = raw
        hasLiveHeading = true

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
                let newBearing = QuranPrayerCalculator.qiblaBearing(latitude: lat, longitude: lon)
                self.targetQiblaDegrees = newBearing
                self.evaluateAlignment()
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
                self.manager.requestLocation()
                if CLLocationManager.headingAvailable() {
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

