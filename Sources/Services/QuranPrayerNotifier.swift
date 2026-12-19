import Foundation
import UserNotifications
import AVFoundation
import AudioToolbox

// MARK: - Soft Chime Tones (Adapted from noonios — Zero Adhan!)

enum PrayerAlertSound: String, CaseIterable, Identifiable, Codable, Sendable {
    case glassDew = "noon_glass_dew"
    case porcelainBell = "noon_porcelain_bell"
    case atelierChime = "noon_atelier_chime"
    case systemDefault = "system_default"

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.glassDew, _): return "Glass Dew"
        case (.porcelainBell, _): return "Porcelain Bell"
        case (.atelierChime, _): return "Atelier Chime"
        case (.systemDefault, .english): return "System Default"
        case (.systemDefault, .indonesian): return "Bawaan Sistem"
        }
    }

    func subtitle(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.glassDew, .english): return "Soft crystalline double droplet"
        case (.glassDew, .indonesian): return "Tetes kaca lembut dua nada"
        case (.porcelainBell, .english): return "Delicate high ceramic chime"
        case (.porcelainBell, .indonesian): return "Lonceng porselen lembut"
        case (.atelierChime, .english): return "Warm subtle studio triad"
        case (.atelierChime, .indonesian): return "Nada hangat menenangkan"
        case (.systemDefault, .english): return "Standard iOS notification tone"
        case (.systemDefault, .indonesian): return "Nada notifikasi standar iOS"
        }
    }

    var wavFilename: String? {
        self == .systemDefault ? nil : "\(rawValue).wav"
    }

    var notificationSound: UNNotificationSound {
        guard let wavFilename else { return .default }
        return UNNotificationSound(named: UNNotificationSoundName(wavFilename))
    }
}

// MARK: - Offline Local Prayer Notification Scheduler (Next 7 Days, 35 Scheduled Alerts)

@MainActor
final class QuranPrayerNotifier: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = QuranPrayerNotifier()

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    var onNotificationTapped: (() -> Void)?

    private var playerCache: [PrayerAlertSound: AVAudioPlayer] = [:]
    private let identifierPrefix = "alquran.prayer."

    private override init() {
        super.init()
    }

    func configure() {
        UNUserNotificationCenter.current().delegate = self
        Task { await refreshAuthorizationStatus() }
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    func requestPermission() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            return granted
        } catch {
            await refreshAuthorizationStatus()
            return false
        }
    }

    func syncSchedule(
        enabled: Bool,
        presetID: String,
        sound: PrayerAlertSound,
        language: AppLanguage
    ) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let oldIDs = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        if !oldIDs.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: oldIDs)
        }

        guard enabled else { return }

        var settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            let granted = await requestPermission()
            guard granted else { return }
            settings = await center.notificationSettings()
        }
        authorizationStatus = settings.authorizationStatus
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            return
        }

        let upcoming = QuranPrayerCalculator.upcomingPrayers(from: Date(), days: 7, presetID: presetID)
        let f = DateFormatter()
        f.dateFormat = "HH:mm"

        for (entry, preset) in upcoming.prefix(35) {
            let tz = preset.resolvedTimeZone
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = tz
            f.timeZone = tz

            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: entry.time)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)

            let content = UNMutableNotificationContent()
            let prayerName = entry.kind.title(for: language)
            let timeStr = f.string(from: entry.time)
            content.title = language == .english
                ? "\(prayerName) · \(timeStr)"
                : "Waktu \(prayerName) · \(timeStr)"
            content.body = language == .english
                ? "It is time for \(prayerName) prayer in \(preset.cityName)."
                : "Sudah masuk waktu sholat \(prayerName) untuk wilayah \(preset.cityName)."
            content.sound = sound.notificationSound
            content.interruptionLevel = .timeSensitive
            content.threadIdentifier = "alquran.prayer"
            content.userInfo = ["kind": "prayer", "prayer": entry.kind.rawValue]

            let stamp = "\(comps.year ?? 0)\(comps.month ?? 0)\(comps.day ?? 0).\(entry.kind.rawValue)"
            let req = UNNotificationRequest(
                identifier: "\(identifierPrefix)\(stamp)",
                content: content,
                trigger: trigger
            )
            try? await center.add(req)
        }
    }

    func sendTestNotification(sound: PrayerAlertSound, language: AppLanguage, presetID: String) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            let granted = await requestPermission()
            guard granted else { return false }
        } else if settings.authorizationStatus == .denied {
            return false
        }

        let preset = PrayerCityPreset.resolve(presetID: presetID)
        let content = UNMutableNotificationContent()
        content.title = language == .english ? "Prayer Reminder Ready" : "Pengingat Sholat Aktif"
        content.body = language == .english
            ? "Soft \(sound.title(for: language)) chime scheduled for \(preset.cityName)."
            : "Nada lembut \(sound.title(for: language)) aktif untuk wilayah \(preset.cityName)."
        content.sound = sound.notificationSound
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1.5, repeats: false)
        let req = UNNotificationRequest(
            identifier: "\(identifierPrefix)test.\(Int(Date().timeIntervalSince1970))",
            content: content,
            trigger: trigger
        )
        try? await center.add(req)
        return true
    }

    func previewSound(_ tone: PrayerAlertSound) {
        if tone == .systemDefault {
            AudioServicesPlaySystemSound(1007)
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            for cached in playerCache.values where cached.isPlaying {
                cached.stop()
            }

            let player: AVAudioPlayer
            if let existing = playerCache[tone] {
                player = existing
            } else {
                let candidates: [URL?] = [
                    Bundle.main.url(forResource: tone.rawValue, withExtension: "wav"),
                    Bundle.main.url(forResource: tone.rawValue, withExtension: "wav", subdirectory: "Sounds")
                ]
                guard let url = candidates.compactMap({ $0 }).first else {
                    AudioServicesPlaySystemSound(1007)
                    return
                }
                let created = try AVAudioPlayer(contentsOf: url)
                created.prepareToPlay()
                playerCache[tone] = created
                player = created
            }
            player.volume = 0.88
            player.currentTime = 0
            player.play()
        } catch {
            AudioServicesPlaySystemSound(1007)
        }
    }

    // MARK: UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let isPrayer = (response.notification.request.content.userInfo["kind"] as? String) == "prayer"
        completionHandler()
        if isPrayer {
            Task { @MainActor in
                self.onNotificationTapped?()
            }
        }
    }
}

