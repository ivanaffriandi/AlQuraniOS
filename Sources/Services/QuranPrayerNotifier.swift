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
        case (.systemDefault, .indonesian): return "Bawaan Sistem"
        case (.systemDefault, .dutch): return "Systeemstandaard"
        case (.systemDefault, .french): return "Son système"
        case (.systemDefault, .german): return "Systemstandard"
        case (.systemDefault, .chinese): return "系统默认"
        case (.systemDefault, .japanese): return "システム標準"
        case (.systemDefault, _): return "System Default"
        }
    }

    func subtitle(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.glassDew, .indonesian): return "Tetes kaca lembut dua nada"
        case (.glassDew, _): return "Soft crystalline double droplet"
        case (.porcelainBell, .indonesian): return "Lonceng porselen lembut"
        case (.porcelainBell, _): return "Delicate high ceramic chime"
        case (.atelierChime, .indonesian): return "Nada hangat menenangkan"
        case (.atelierChime, _): return "Warm subtle studio triad"
        case (.systemDefault, .indonesian): return "Nada notifikasi standar iOS"
        case (.systemDefault, _): return "Standard iOS notification tone"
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
    var onNotificationRoute: ((String) -> Void)?

    private var playerCache: [PrayerAlertSound: AVAudioPlayer] = [:]
    private let prayerPrefix = "alquran.prayer."
    private let companionPrefix = "alquran.companion."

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
        language: AppLanguage,
        includePrayers: Bool = true,
        includeDailyReadingAndAdhkar: Bool = true,
        includeFastingAndJumuah: Bool = true,
        hijriMethod: HijriCalendarMethod = .kemenagMabims,
        hijriDayOffset: Int = 0
    ) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let oldIDs = pending.map(\.identifier).filter {
            $0.hasPrefix(prayerPrefix) || $0.hasPrefix(companionPrefix)
        }
        if !oldIDs.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: oldIDs)
        }

        guard enabled, (includePrayers || includeDailyReadingAndAdhkar || includeFastingAndJumuah) else { return }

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

        let isEN = (language == .english)
        let now = Date()
        let preset = PrayerCityPreset.resolve(presetID: presetID)
        let tz = preset.resolvedTimeZone
        var gCal = Calendar(identifier: .gregorian)
        gCal.timeZone = tz
        let timeFmt = DateFormatter()
        timeFmt.dateFormat = "HH:mm"
        timeFmt.timeZone = tz

        var hCal = Calendar(identifier: hijriMethod.calendarIdentifier)
        hCal.timeZone = tz

        func hijriCompsNoon(_ date: Date) -> DateComponents {
            let noon = gCal.date(byAdding: .hour, value: 12, to: gCal.startOfDay(for: date)) ?? date
            let rawMonth = hCal.component(.month, from: noon)
            let adjusted = (hijriDayOffset != 0 && (rawMonth == 8 || rawMonth == 9 || rawMonth == 10))
                ? (gCal.date(byAdding: .day, value: hijriDayOffset, to: noon) ?? noon)
                : noon
            return hCal.dateComponents([.year, .month, .day], from: adjusted)
        }

        var scheduledCount = 0
        let maxTotalAlerts = 52

        // 1. Obligatory Prayer Alerts (5 days × 5 prayers = max 25 alerts)
        if includePrayers {
            let upcoming = QuranPrayerCalculator.upcomingPrayers(from: now, days: 5, presetID: presetID)
            for (entry, resolvedPreset) in upcoming.prefix(25) {
                guard scheduledCount < maxTotalAlerts else { break }
                let comps = gCal.dateComponents([.year, .month, .day, .hour, .minute], from: entry.time)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)

                let content = UNMutableNotificationContent()
                let prayerName = entry.kind.title(for: language)
                let timeStr = timeFmt.string(from: entry.time)
                content.title = isEN ? "\(prayerName) · \(timeStr)" : "Waktu \(prayerName) · \(timeStr)"
                content.body = isEN
                    ? "It is time for \(prayerName) prayer in \(resolvedPreset.cityName)."
                    : "Sudah masuk waktu sholat \(prayerName) untuk wilayah \(resolvedPreset.cityName)."
                content.sound = sound.notificationSound
                content.interruptionLevel = .timeSensitive
                content.threadIdentifier = "alquran.prayer"
                content.userInfo = ["kind": "prayer", "prayer": entry.kind.rawValue]

                let stamp = "\(comps.year ?? 0)\(comps.month ?? 0)\(comps.day ?? 0).\(entry.kind.rawValue)"
                try? await center.add(
                    UNNotificationRequest(identifier: "\(prayerPrefix)\(stamp)", content: content, trigger: trigger)
                )
                scheduledCount += 1
            }
        }

        // 2. Daily Morning Adhkar (06:15) & Evening Qur'an / Al-Mulk (20:30) for next 5 days
        if includeDailyReadingAndAdhkar {
            let startOfToday = gCal.startOfDay(for: now)
            for dayOffset in 0..<5 {
                guard let day = gCal.date(byAdding: .day, value: dayOffset, to: startOfToday) else { continue }
                let ymd = gCal.dateComponents([.year, .month, .day], from: day)

                if scheduledCount < maxTotalAlerts,
                   let morningDate = gCal.date(bySettingHour: 6, minute: 15, second: 0, of: day),
                   morningDate > now.addingTimeInterval(60) {
                    let c = gCal.dateComponents([.year, .month, .day, .hour, .minute], from: morningDate)
                    let content = UNMutableNotificationContent()
                    content.title = isEN ? "Morning Adhkar" : "Dzikir Pagi"
                    content.body = isEN
                        ? "Begin your morning with remembrance and peace."
                        : "Awali pagi hari dengan dzikir dan ketenangan hati."
                    content.sound = sound.notificationSound
                    content.threadIdentifier = "alquran.companion"
                    content.userInfo = ["kind": "adhkar"]
                    let id = "\(companionPrefix)adhkar.\(ymd.year ?? 0)\(ymd.month ?? 0)\(ymd.day ?? 0)"
                    try? await center.add(
                        UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: false))
                    )
                    scheduledCount += 1
                }

                if scheduledCount < maxTotalAlerts,
                   let eveningDate = gCal.date(bySettingHour: 20, minute: 30, second: 0, of: day),
                   eveningDate > now.addingTimeInterval(60) {
                    let c = gCal.dateComponents([.year, .month, .day, .hour, .minute], from: eveningDate)
                    let content = UNMutableNotificationContent()
                    content.title = isEN ? "Evening Recitation · Al-Mulk" : "Tilawah Malam · Al-Mulk"
                    content.body = isEN
                        ? "A quiet moment for Qur'an and Surah Al-Mulk before rest."
                        : "Luangkan waktu sejenak untuk tilawah dan Surah Al-Mulk sebelum tidur."
                    content.sound = sound.notificationSound
                    content.threadIdentifier = "alquran.companion"
                    content.userInfo = ["kind": "mulk"]
                    let id = "\(companionPrefix)mulk.\(ymd.year ?? 0)\(ymd.month ?? 0)\(ymd.day ?? 0)"
                    try? await center.add(
                        UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: false))
                    )
                    scheduledCount += 1
                }
            }
        }

        // 3. Sunnah Fasting Eve (19:45), Ramadan Suhoor (35m before Imsak) & Jumu'ah Reminders (7 days)
        if includeFastingAndJumuah {
            let startOfToday = gCal.startOfDay(for: now)
            for dayOffset in 0..<7 {
                guard scheduledCount < maxTotalAlerts,
                      let day = gCal.date(byAdding: .day, value: dayOffset, to: startOfToday),
                      let tomorrow = gCal.date(byAdding: .day, value: 1, to: day) else { continue }
                let ymd = gCal.dateComponents([.year, .month, .day], from: day)
                let stamp = "\(ymd.year ?? 0)\(ymd.month ?? 0)\(ymd.day ?? 0)"
                let weekday = gCal.component(.weekday, from: day) // 5 = Thu, 6 = Fri

                // Jumu'ah Mubarak reminders (Thu 18:45 & Fri 08:15)
                if weekday == 5,
                   let thuEve = gCal.date(bySettingHour: 18, minute: 45, second: 0, of: day),
                   thuEve > now.addingTimeInterval(60),
                   scheduledCount < maxTotalAlerts {
                    let c = gCal.dateComponents([.year, .month, .day, .hour, .minute], from: thuEve)
                    let content = UNMutableNotificationContent()
                    content.title = isEN ? "Jumu'ah Eve · Surah Al-Kahf" : "Malam Jum'at · Surah Al-Kahfi"
                    content.body = isEN
                        ? "Send Salawat and begin reading Surah Al-Kahf tonight."
                        : "Perbanyak shalawat dan sempatkan membaca Surah Al-Kahfi malam ini."
                    content.sound = sound.notificationSound
                    content.threadIdentifier = "alquran.companion"
                    content.userInfo = ["kind": "kahf"]
                    try? await center.add(
                        UNNotificationRequest(identifier: "\(companionPrefix)kahf.thu.\(stamp)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: false))
                    )
                    scheduledCount += 1
                }

                if weekday == 6,
                   let friMorning = gCal.date(bySettingHour: 8, minute: 15, second: 0, of: day),
                   friMorning > now.addingTimeInterval(60),
                   scheduledCount < maxTotalAlerts {
                    let c = gCal.dateComponents([.year, .month, .day, .hour, .minute], from: friMorning)
                    let content = UNMutableNotificationContent()
                    content.title = isEN ? "Jumu'ah Mubarak" : "Jum'at Berkah"
                    content.body = isEN
                        ? "Illuminate your Friday with Surah Al-Kahf and heartfelt du'a."
                        : "Hidupkan hari Jum'at dengan Surah Al-Kahfi, shalawat, dan doa."
                    content.sound = sound.notificationSound
                    content.threadIdentifier = "alquran.companion"
                    content.userInfo = ["kind": "kahf"]
                    try? await center.add(
                        UNNotificationRequest(identifier: "\(companionPrefix)kahf.fri.\(stamp)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: false))
                    )
                    scheduledCount += 1
                }

                // H-2 & H-1 Approaching Ramadan Reminder to Confirm 1st of Ramadan Start Date!
                if let twoDaysAhead = gCal.date(byAdding: .day, value: 2, to: day) {
                    let hTwoAhead = hijriCompsNoon(twoDaysAhead)
                    if hTwoAhead.month == 9 && (hTwoAhead.day ?? 0) == 1,
                       let h2AlertDate = gCal.date(bySettingHour: 19, minute: 15, second: 0, of: day),
                       h2AlertDate > now.addingTimeInterval(60),
                       scheduledCount < maxTotalAlerts {
                        let c = gCal.dateComponents([.year, .month, .day, .hour, .minute], from: h2AlertDate)
                        let content = UNMutableNotificationContent()
                        content.title = isEN
                            ? "2 Days Until Ramadan · Set Fasting Start"
                            : "H-2 Menuju Ramadhan · Atur Awal Puasa"
                        content.body = isEN
                            ? "Confirm when your 1st of Ramadan begins (MABIMS, Hisab, Rukyat, or exact date) so Suhoor & Imsak match your fast."
                            : "Tentukan kapan puasa 1 Ramadhan kamu dimulai (Sidang Isbat/Kemenag, Hisab, atau pilih tanggal) agar Sahur & Imsak akurat."
                        content.sound = sound.notificationSound
                        content.interruptionLevel = .timeSensitive
                        content.threadIdentifier = "alquran.companion"
                        content.userInfo = ["kind": "hilal_ramadan"]
                        try? await center.add(
                            UNNotificationRequest(
                                identifier: "\(companionPrefix)ramadan.h2.\(stamp)",
                                content: content,
                                trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: false)
                            )
                        )
                        scheduledCount += 1
                    }
                }

                // Ramadan Suhoor Alert (35 min before Imsak)
                let todayH = hijriCompsNoon(day)
                if todayH.month == 9, scheduledCount < maxTotalAlerts {
                    let noon = gCal.date(byAdding: .hour, value: 12, to: day) ?? day
                    let snap = QuranPrayerCalculator.snapshot(now: noon, presetID: presetID)
                    let suhoorTime = snap.imsakTime.addingTimeInterval(-35 * 60)
                    if suhoorTime > now.addingTimeInterval(60) {
                        let c = gCal.dateComponents([.year, .month, .day, .hour, .minute], from: suhoorTime)
                        let content = UNMutableNotificationContent()
                        content.title = isEN ? "Suhoor Time · Ramadan" : "Waktu Sahur · Ramadhan"
                        content.body = isEN
                            ? "Imsak is at \(timeFmt.string(from: snap.imsakTime)) in \(preset.cityName)."
                            : "Waktu Imsak pukul \(timeFmt.string(from: snap.imsakTime)) untuk \(preset.cityName)."
                        content.sound = sound.notificationSound
                        content.interruptionLevel = .timeSensitive
                        content.threadIdentifier = "alquran.companion"
                        content.userInfo = ["kind": "fasting"]
                        try? await center.add(
                            UNNotificationRequest(identifier: "\(companionPrefix)suhoor.\(stamp)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: false))
                        )
                        scheduledCount += 1
                    }
                }

                // Sunnah Fasting Eve (19:45) if tomorrow is Mon/Thu/Ayyamul Bidh/Arafah/Tasu'a/Ashura
                let tmrH = hijriCompsNoon(tomorrow)
                let tmrM = tmrH.month ?? 1
                let tmrD = tmrH.day ?? 1
                let tmrW = gCal.component(.weekday, from: tomorrow)
                let isForbidden = (tmrM == 10 && tmrD == 1) || (tmrM == 12 && (10...13).contains(tmrD))
                let sunnahLabel: String? = {
                    guard !isForbidden && tmrM != 9 else { return nil }
                    if tmrM == 12 && tmrD == 9 { return isEN ? "'Arafah Sunnah Fast" : "Puasa Sunnah Arafah" }
                    if tmrM == 1 && tmrD == 9 { return isEN ? "Tasu'a Sunnah Fast" : "Puasa Sunnah Tasu'a" }
                    if tmrM == 1 && tmrD == 10 { return isEN ? "'Ashura Sunnah Fast" : "Puasa Sunnah 'Asyura" }
                    if (13...15).contains(tmrD) { return isEN ? "Ayyamul Bidh Fast" : "Puasa Ayyamul Bidh" }
                    if tmrW == 2 { return isEN ? "Monday Sunnah Fast" : "Puasa Sunnah Senin" }
                    if tmrW == 5 { return isEN ? "Thursday Sunnah Fast" : "Puasa Sunnah Kamis" }
                    return nil
                }()

                if let sunnahLabel,
                   let eveDate = gCal.date(bySettingHour: 19, minute: 45, second: 0, of: day),
                   eveDate > now.addingTimeInterval(60),
                   scheduledCount < maxTotalAlerts {
                    let tmrNoon = gCal.date(byAdding: .hour, value: 12, to: tomorrow) ?? tomorrow
                    let tmrSnap = QuranPrayerCalculator.snapshot(now: tmrNoon, presetID: presetID)
                    let c = gCal.dateComponents([.year, .month, .day, .hour, .minute], from: eveDate)
                    let content = UNMutableNotificationContent()
                    content.title = isEN ? "Tomorrow · \(sunnahLabel)" : "Besok · \(sunnahLabel)"
                    content.body = isEN
                        ? "Imsak is at \(timeFmt.string(from: tmrSnap.imsakTime)) in \(preset.cityName)."
                        : "Imsak besok pukul \(timeFmt.string(from: tmrSnap.imsakTime)) untuk \(preset.cityName)."
                    content.sound = sound.notificationSound
                    content.threadIdentifier = "alquran.companion"
                    content.userInfo = ["kind": "fasting"]
                    try? await center.add(
                        UNNotificationRequest(identifier: "\(companionPrefix)fast.\(stamp)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: false))
                    )
                    scheduledCount += 1
                }
            }
        }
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
        let kind = (response.notification.request.content.userInfo["kind"] as? String) ?? "prayer"
        completionHandler()
        Task { @MainActor in
            self.onNotificationRoute?(kind)
        }
    }
}

