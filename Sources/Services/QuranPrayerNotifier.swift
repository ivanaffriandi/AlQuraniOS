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
                content.title = L.m(
                    language,
                    en: "\(prayerName) · \(timeStr)",
                    id: "Waktu \(prayerName) · \(timeStr)",
                    nl: "\(prayerName) · \(timeStr)",
                    fr: "\(prayerName) · \(timeStr)",
                    de: "\(prayerName) · \(timeStr)",
                    zh: "\(prayerName)时间 · \(timeStr)",
                    ja: "\(prayerName)の時間 · \(timeStr)"
                )
                content.body = L.m(
                    language,
                    en: "It is time for \(prayerName) prayer in \(resolvedPreset.cityName).",
                    id: "Sudah masuk waktu sholat \(prayerName) untuk wilayah \(resolvedPreset.cityName).",
                    nl: "Het is tijd voor het \(prayerName)-gebed in \(resolvedPreset.cityName).",
                    fr: "C’est l’heure de la prière de \(prayerName) à \(resolvedPreset.cityName).",
                    de: "Es ist Zeit für das \(prayerName)-Gebet in \(resolvedPreset.cityName).",
                    zh: "\(resolvedPreset.cityName)已进入\(prayerName)时间。",
                    ja: "\(resolvedPreset.cityName)は\(prayerName)の礼拝時刻です。"
                )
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
                    content.title = L.m(language, en: "Morning Adhkar", id: "Dzikir Pagi", nl: "Ochtend-Adhkar", fr: "Adhkar du matin", de: "Morgen-Adhkar", zh: "清晨赞念", ja: "朝のズィクル")
                    content.body = L.m(
                        language,
                        en: "Begin your morning with remembrance and peace.",
                        id: "Awali pagi hari dengan dzikir dan ketenangan hati.",
                        nl: "Begin je ochtend met gedenken en innerlijke rust.",
                        fr: "Commencez votre matinée par le rappel et la sérénité.",
                        de: "Beginnen Sie den Morgen mit Gedenken und innerer Ruhe.",
                        zh: "以赞念真主与宁静之心开启清晨。",
                        ja: "ズィクルと心の安らぎとともに朝を始めましょう。"
                    )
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
                    content.title = L.m(language, en: "Evening Recitation · Al-Mulk", id: "Tilawah Malam · Al-Mulk", nl: "Avondrecitatie · Al-Mulk", fr: "Récitation du soir · Al-Mulk", de: "Abendrezitation · Al-Mulk", zh: "夜间诵读 · 国权章", ja: "夜の朗誦 · 大権章")
                    content.body = L.m(
                        language,
                        en: "A quiet moment for Qur'an and Surah Al-Mulk before rest.",
                        id: "Luangkan waktu sejenak untuk tilawah dan Surah Al-Mulk sebelum tidur.",
                        nl: "Een rustig moment voor de Koran en Soera Al-Mulk voor het slapengaan.",
                        fr: "Un moment paisible pour le Coran et Sourate Al-Mulk avant le repos.",
                        de: "Ein stiller Moment für den Qur'an und Sure Al-Mulk vor der Nachtruhe.",
                        zh: "睡前静心诵读古兰经与《国权章》。",
                        ja: "就寝前にクルアーンと大権章（アル＝ムルク）を読む静かなひとときを。"
                    )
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
                    content.title = L.m(language, en: "Jumu'ah Eve · Surah Al-Kahf", id: "Malam Jum'at · Surah Al-Kahfi", nl: "Jumu'ah-avond · Soera Al-Kahf", fr: "Veille du vendredi · Sourate Al-Kahf", de: "Jumu'ah-Vorabend · Sure Al-Kahf", zh: "主麻前夜 · 山洞章", ja: "金曜前夜 · 洞窟章")
                    content.body = L.m(
                        language,
                        en: "Send Salawat and begin reading Surah Al-Kahf tonight.",
                        id: "Perbanyak shalawat dan sempatkan membaca Surah Al-Kahfi malam ini.",
                        nl: "Spreek Salawat uit en begin vanavond met het lezen van Soera Al-Kahf.",
                        fr: "Multipliez les prières sur le Prophète et lisez Sourate Al-Kahf ce soir.",
                        de: "Sprechen Sie Salawat und beginnen Sie heute Abend mit Sure Al-Kahf.",
                        zh: "今夜多诵赞圣词，并开始诵读《山洞章》。",
                        ja: "今夜はサラワートを捧げ、洞窟章（アル＝カフフ）を読み始めましょう。"
                    )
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
                    content.title = L.m(language, en: "Jumu'ah Mubarak", id: "Jum'at Berkah", nl: "Jumu'ah Mubarak", fr: "Joumou'a Moubarak", de: "Jumu'ah Mubarak", zh: "主麻吉庆", ja: "ジュムア・ムバーラク")
                    content.body = L.m(
                        language,
                        en: "Illuminate your Friday with Surah Al-Kahf and heartfelt du'a.",
                        id: "Hidupkan hari Jum'at dengan Surah Al-Kahfi, shalawat, dan doa.",
                        nl: "Verlicht je vrijdag met Soera Al-Kahf en oprechte du'a.",
                        fr: "Illuminez votre vendredi avec Sourate Al-Kahf et des invocations sincères.",
                        de: "Erhellen Sie Ihren Freitag mit Sure Al-Kahf und aufrichtigem Du'a.",
                        zh: "以《山洞章》与虔诚祈祷点亮主麻日。",
                        ja: "洞窟章（アル＝カフフ）と心からの祈りで金曜日を照らしましょう。"
                    )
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
                        content.title = L.m(
                            language,
                            en: "2 Days Until Ramadan · Set Fasting Start",
                            id: "H-2 Menuju Ramadhan · Atur Awal Puasa",
                            nl: "Nog 2 dagen tot Ramadan · Stel startdatum in",
                            fr: "Ramadan dans 2 jours · Régler le début du jeûne",
                            de: "Noch 2 Tage bis Ramadan · Fastenbeginn festlegen",
                            zh: "距斋月还有 2 天 · 设置开斋起始日",
                            ja: "ラマダンまであと2日 · 開始日を設定"
                        )
                        content.body = L.m(
                            language,
                            en: "Confirm when your 1st of Ramadan begins (MABIMS, Hisab, Rukyat, or exact date) so Suhoor & Imsak match your fast.",
                            id: "Tentukan kapan puasa 1 Ramadhan kamu dimulai (Sidang Isbat/Kemenag, Hisab, atau pilih tanggal) agar Sahur & Imsak akurat.",
                            nl: "Bevestig wanneer jouw 1 Ramadan begint zodat Suhoor & Imsak precies kloppen.",
                            fr: "Confirmez la date de votre 1er Ramadan afin d’ajuster précisément Souhour et Imsak.",
                            de: "Bestätigen Sie den Beginn Ihres 1. Ramadan, damit Suhoor & Imsak exakt stimmen.",
                            zh: "请确认您的斋月首日（天文历算、新月观测或指定日期），以确保封斋提醒准确无误。",
                            ja: "ラマダン初日の基準日を確認し、スフールとイムサックの時刻を正確に合わせましょう。"
                        )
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
                        content.title = L.m(language, en: "Suhoor Time · Ramadan", id: "Waktu Sahur · Ramadhan", nl: "Suhoor-tijd · Ramadan", fr: "Heure du Souhour · Ramadan", de: "Suhoor-Zeit · Ramadan", zh: "封斋饭时间 · 斋月", ja: "スフールの時間 · ラマダン")
                        content.body = L.m(
                            language,
                            en: "Imsak is at \(timeFmt.string(from: snap.imsakTime)) in \(preset.cityName).",
                            id: "Waktu Imsak pukul \(timeFmt.string(from: snap.imsakTime)) untuk \(preset.cityName).",
                            nl: "Imsak is om \(timeFmt.string(from: snap.imsakTime)) in \(preset.cityName).",
                            fr: "L’Imsak est à \(timeFmt.string(from: snap.imsakTime)) à \(preset.cityName).",
                            de: "Imsak ist um \(timeFmt.string(from: snap.imsakTime)) in \(preset.cityName).",
                            zh: "\(preset.cityName)封斋（Imsak）时间为 \(timeFmt.string(from: snap.imsakTime))。",
                            ja: "\(preset.cityName)のイムサックは \(timeFmt.string(from: snap.imsakTime)) です。"
                        )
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
                    if tmrM == 12 && tmrD == 9 { return L.m(language, en: "'Arafah Sunnah Fast", id: "Puasa Sunnah Arafah", nl: "Sunnah-vasten van 'Arafah", fr: "Jeûne d’Arafat", de: "Sunnah-Fasten am Tag von 'Arafah", zh: "阿拉法特日副功斋", ja: "アラファ日のスンナ断食") }
                    if tmrM == 1 && tmrD == 9 { return L.m(language, en: "Tasu'a Sunnah Fast", id: "Puasa Sunnah Tasu'a", nl: "Tasu'a Sunnah-vasten", fr: "Jeûne de Tasou'a", de: "Tasu'a Sunnah-Fasten", zh: "塔苏阿日副功斋", ja: "タースーアーのスンナ断食") }
                    if tmrM == 1 && tmrD == 10 { return L.m(language, en: "'Ashura Sunnah Fast", id: "Puasa Sunnah 'Asyura", nl: "'Ashura Sunnah-vasten", fr: "Jeûne d’Achoura", de: "'Aschura Sunnah-Fasten", zh: "阿舒拉日副功斋", ja: "アーシューラーのスンナ断食") }
                    if (13...15).contains(tmrD) { return L.m(language, en: "Ayyamul Bidh Fast", id: "Puasa Ayyamul Bidh", nl: "Ayyamul Bidh-vasten", fr: "Jeûne des Jours Blancs", de: "Ayyamul-Bidh-Fasten", zh: "白昼三日斋", ja: "アイヤームル・ビードの断食") }
                    if tmrW == 2 { return L.m(language, en: "Monday Sunnah Fast", id: "Puasa Sunnah Senin", nl: "Maandag Sunnah-vasten", fr: "Jeûne du lundi", de: "Montags-Sunnah-Fasten", zh: "周一圣行斋", ja: "月曜のスンナ断食") }
                    if tmrW == 5 { return L.m(language, en: "Thursday Sunnah Fast", id: "Puasa Sunnah Kamis", nl: "Donderdag Sunnah-vasten", fr: "Jeûne du jeudi", de: "Donnerstags-Sunnah-Fasten", zh: "周四圣行斋", ja: "木曜のスンナ断食") }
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
                    let tmrWord = L.m(language, en: "Tomorrow", id: "Besok", nl: "Morgen", fr: "Demain", de: "Morgen", zh: "明日", ja: "明日")
                    content.title = "\(tmrWord) · \(sunnahLabel)"
                    content.body = L.m(
                        language,
                        en: "Imsak is at \(timeFmt.string(from: tmrSnap.imsakTime)) in \(preset.cityName).",
                        id: "Imsak besok pukul \(timeFmt.string(from: tmrSnap.imsakTime)) untuk \(preset.cityName).",
                        nl: "Imsak is morgen om \(timeFmt.string(from: tmrSnap.imsakTime)) in \(preset.cityName).",
                        fr: "L’Imsak demain est à \(timeFmt.string(from: tmrSnap.imsakTime)) à \(preset.cityName).",
                        de: "Imsak ist morgen um \(timeFmt.string(from: tmrSnap.imsakTime)) in \(preset.cityName).",
                        zh: "明日\(preset.cityName)封斋（Imsak）时间为 \(timeFmt.string(from: tmrSnap.imsakTime))。",
                        ja: "明日の\(preset.cityName)のイムサックは \(timeFmt.string(from: tmrSnap.imsakTime)) です。"
                    )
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
