import Foundation
import UserNotifications
import AVFoundation
import AudioToolbox

// MARK: - Curated Islamic Sanctuary & Minimalist Acoustic Tones (Zero Harsh Adhan!)

enum PrayerAlertSound: String, CaseIterable, Identifiable, Codable, Sendable {
    // Islamic & Haramain Acoustic Tones
    case madinahSanctuary = "noon_madinah_sanctuary"
    case haramainOud = "noon_haramain_oud"
    case fajrNay = "noon_fajr_nay"
    case hilalQanun = "noon_hilal_qanun"
    case tasbihWood = "noon_tasbih_wood"
    // Serene Minimalist Chimes
    case morningBreeze = "noon_morning_breeze"
    case glassDew = "noon_glass_dew"
    case porcelainBell = "noon_porcelain_bell"
    case atelierChime = "noon_atelier_chime"
    case systemDefault = "system_default"

    var id: String { rawValue }

    var isIslamicInspired: Bool {
        switch self {
        case .madinahSanctuary, .haramainOud, .fajrNay, .hilalQanun, .tasbihWood:
            return true
        default:
            return false
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .madinahSanctuary:
            return L.m(lang, en: "Madinah Sanctuary", id: "Raudhah Madinah", nl: "Madinah Heiligdom", fr: "Sanctuaire de Médine", de: "Madinah-Heiligtum", zh: "麦地那圣寺雅韵", ja: "マディーナの静寂")
        case .haramainOud:
            return L.m(lang, en: "Haramain Oud", id: "Petikan Oud Haramain", nl: "Haramain Oed", fr: "Oud Haramain", de: "Haramain-Oud", zh: "两圣地乌德琴", ja: "ハラマイン・ウード")
        case .fajrNay:
            return L.m(lang, en: "Fajr Nay Flute", id: "Seruling Nay Subuh", nl: "Fajr Nay-fluit", fr: "Flûte Nay de l'Aube", de: "Fajr-Nay-Flöte", zh: "晨礼奈伊笛", ja: "ファジュルのナイ笛")
        case .hilalQanun:
            return L.m(lang, en: "Hilal Qanun", id: "Petikan Qanun Hilal", nl: "Hilal Qanoen", fr: "Qanûn du Croissant", de: "Hilal-Qanun", zh: "新月卡农琴", ja: "ヒラール・カーヌーン")
        case .tasbihWood:
            return L.m(lang, en: "Tasbih Sandalwood", id: "Kayu Tasbih Cendana", nl: "Tasbih Sandelhout", fr: "Tasbih Bois de Santal", de: "Tasbih-Sandelholz", zh: "檀木念珠轻响", ja: "白檀タスビーフ")
        case .morningBreeze:
            return L.m(lang, en: "Morning Dawn", id: "Embun Fajar", nl: "Ochtenddauw", fr: "Brise d'Aurore", de: "Morgendämmerung", zh: "破晓晨风", ja: "夜明けの微風")
        case .glassDew:
            return "Glass Dew"
        case .porcelainBell:
            return "Porcelain Bell"
        case .atelierChime:
            return "Atelier Chime"
        case .systemDefault:
            return L.m(lang, en: "System Default", id: "Bawaan Sistem", nl: "Systeemstandaard", fr: "Son système", de: "Systemstandard", zh: "系统默认", ja: "システム標準")
        }
    }

    func subtitle(for lang: AppLanguage) -> String {
        switch self {
        case .madinahSanctuary:
            return L.m(lang, en: "Warm Maqam Rast sanctuary harmonic chime", id: "Harmoni teduh bernuansa Maqam Rast masjid", nl: "Warme Maqam Rast-harmonie", fr: "Carillon harmonique Maqam Rast", de: "Warmer Maqam-Rast-Klang", zh: "温暖宁静的圣寺拉斯特调式和弦", ja: "穏やかなマカーム・ラストの響き")
        case .haramainOud:
            return L.m(lang, en: "Acoustic Arabian Oud phrase in Maqam Hijaz", id: "Petikan hangat akustik Oud khas Maqam Hijaz", nl: "Akoestische Arabische Oed in Maqam Hijaz", fr: "Arpège acoustique d'oud en Maqam Hijaz", de: "Akustische Oud in Maqam Hijaz", zh: "传统希贾兹调式原声乌德琴拨弦", ja: "マカーム・ヒジャーズの温かいウード音")
        case .fajrNay:
            return L.m(lang, en: "Peaceful reed-flute breath in Maqam Bayati", id: "Alunan lembut seruling bambu Maqam Bayati", nl: "Rustige rietfluit in Maqam Bayati", fr: "Souffle paisible de flûte Nay", de: "Sanfte Rohrflöte in Maqam Bayati", zh: "柔和悠远的巴亚提调式芦笛", ja: "心安らぐマカーム・バヤーティーの笛")
        case .hilalQanun:
            return L.m(lang, en: "Delicate plucked Qanun zither cascade", id: "Alunan jernih petikan dawai Qanun klasik", nl: "Fijne Qanoen-citerklank", fr: "Cascade cristalline de cithare Qanûn", de: "Zarte Qanun-Zitherkaskade", zh: "清澈典雅的传统卡农琴琶音", ja: "澄み切ったカーヌーンの爪弾き")
        case .tasbihWood:
            return L.m(lang, en: "Organic sandalwood bead touch & soft resonance", id: "Ketukan kayu cendana organik yang menenangkan", nl: "Organische sandelhouten kraalklank", fr: "Perle de bois de santal apaisante", de: "Sanfter Sandelholz-Klang", zh: "温润自然的檀木珠轻叩声", ja: "温もりある白檀ビーズの響き")
        case .morningBreeze:
            return L.m(lang, en: "Airy harmonic dawn shimmer", id: "Kilau nada fajar yang ringan dan sejuk", nl: "Luchtige ochtendglans", fr: "Éclat harmonique de l'aube", de: "Luftiger Morgenklang", zh: "轻盈清透的晨曦泛音", ja: "爽やかな朝靄のハーモニー")
        case .glassDew:
            return L.m(lang, en: "Soft crystalline double droplet", id: "Tetes kaca lembut dua nada", nl: "Zachte kristaldruppel", fr: "Double goutte cristalline", de: "Sanfter Kristalltropfen", zh: "清脆双滴琉璃音", ja: "澄んだガラスの雫音")
        case .porcelainBell:
            return L.m(lang, en: "Delicate high ceramic chime", id: "Lonceng porselen lembut", nl: "Fijne porseleinen bel", fr: "Clochette en porcelaine", de: "Zarte Porzellanglocke", zh: "温润白瓷风铃", ja: "繊細な磁器のベル")
        case .atelierChime:
            return L.m(lang, en: "Warm subtle studio triad", id: "Nada akor hangat menenangkan", nl: "Warme studio-drieklank", fr: "Triade feutrée chaleureuse", de: "Warmer Studio-Dreiklang", zh: "温暖柔和的三和弦", ja: "温かみのある和音チャイム")
        case .systemDefault:
            return L.m(lang, en: "Standard iOS notification tone", id: "Nada notifikasi standar iOS", nl: "Standaard iOS-meldingstoon", fr: "Son standard iOS", de: "Standard-iOS-Ton", zh: "iOS 标准提示音", ja: "iOS標準の通知音")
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

// MARK: - Offline Local Prayer & Companion Notification Scheduler (Separated Tone A for Prayers vs Tone B for Reminders!)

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
        reminderSound: PrayerAlertSound? = nil,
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

        let prayerUNSound = sound.notificationSound
        let companionUNSound = (reminderSound ?? sound).notificationSound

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

        // 1. Obligatory Prayer Alerts (Tone A — 5 days × 5 prayers = max 25 alerts)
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
                content.sound = prayerUNSound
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

        // 2. Daily Morning Adhkar (06:15) & Evening Qur'an / Al-Mulk (20:30) — Tone B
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
                    content.sound = companionUNSound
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
                    content.sound = companionUNSound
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

        // 3. Sunnah Fasting Eve (19:45), Ramadan Suhoor (35m before Imsak) & Jumu'ah Reminders — Tone B
        if includeFastingAndJumuah {
            let startOfToday = gCal.startOfDay(for: now)
            for dayOffset in 0..<7 {
                guard scheduledCount < maxTotalAlerts,
                      let day = gCal.date(byAdding: .day, value: dayOffset, to: startOfToday),
                      let tomorrow = gCal.date(byAdding: .day, value: 1, to: day) else { continue }
                let ymd = gCal.dateComponents([.year, .month, .day], from: day)
                let stamp = "\(ymd.year ?? 0)\(ymd.month ?? 0)\(ymd.day ?? 0)"
                let weekday = gCal.component(.weekday, from: day)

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
                    content.sound = companionUNSound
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
                    content.sound = companionUNSound
                    content.threadIdentifier = "alquran.companion"
                    content.userInfo = ["kind": "kahf"]
                    try? await center.add(
                        UNNotificationRequest(identifier: "\(companionPrefix)kahf.fri.\(stamp)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: false))
                    )
                    scheduledCount += 1
                }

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
                        content.sound = companionUNSound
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
                        content.sound = companionUNSound
                        content.interruptionLevel = .timeSensitive
                        content.threadIdentifier = "alquran.companion"
                        content.userInfo = ["kind": "fasting"]
                        try? await center.add(
                            UNNotificationRequest(identifier: "\(companionPrefix)suhoor.\(stamp)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: false))
                        )
                        scheduledCount += 1
                    }
                }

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
                    content.sound = companionUNSound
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
