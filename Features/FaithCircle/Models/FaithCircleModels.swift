import Foundation
import SwiftUI

// MARK: - Curated Safe Presets (Zero Free-Text UGC)

enum FaithCircleReflectionTag: String, CaseIterable, Codable, Identifiable, Sendable {
    case calming = "calming"
    case gratitude = "gratitude"
    case reminder = "reminder"
    case hope = "hope"
    case patience = "patience"

    var id: String { rawValue }

    var systemIcon: String {
        switch self {
        case .calming: return "wind"
        case .gratitude: return "sparkles"
        case .reminder: return "bell.badge"
        case .hope: return "sun.haze"
        case .patience: return "leaf"
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .calming:
            return Self.t(lang, en: "Calming", id: "Menenangkan", nl: "Rustgevend", fr: "Apaisant", de: "Beruhigend", zh: "宁静安心", ja: "心の安らぎ")
        case .gratitude:
            return Self.t(lang, en: "Gratitude", id: "Syukur", nl: "Dankbaarheid", fr: "Gratitude", de: "Dankbarkeit", zh: "感恩", ja: "感謝")
        case .reminder:
            return Self.t(lang, en: "Reminder", id: "Pengingat", nl: "Herinnering", fr: "Rappel", de: "Erinnerung", zh: "自省提醒", ja: "気づき")
        case .hope:
            return Self.t(lang, en: "Hope", id: "Harapan", nl: "Hoop", fr: "Espoir", de: "Hoffnung", zh: "希望", ja: "希望")
        case .patience:
            return Self.t(lang, en: "Patience", id: "Sabar", nl: "Geduld", fr: "Patience", de: "Geduld", zh: "坚忍", ja: "忍耐")
        }
    }

    private static func t(_ lang: AppLanguage, en: String, id: String, nl: String, fr: String, de: String, zh: String, ja: String) -> String {
        switch lang {
        case .english: return en
        case .indonesian: return id
        case .dutch: return nl
        case .french: return fr
        case .german: return de
        case .chinese: return zh
        case .japanese: return ja
        }
    }
}

enum FaithCirclePrayerCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case easeWorkStudy = "ease_work_study"
    case healingHealth = "healing_health"
    case parentsFamily = "parents_family"
    case peaceSteadfastHeart = "peace_steadfast_heart"
    case halalProvision = "halal_provision"
    case forgivenessMercy = "forgiveness_mercy"

    var id: String { rawValue }

    var systemIcon: String {
        switch self {
        case .easeWorkStudy: return "book.pages"
        case .healingHealth: return "heart.text.square"
        case .parentsFamily: return "figure.2.and.child.holdinghands"
        case .peaceSteadfastHeart: return "moon.stars"
        case .halalProvision: return "leaf.arrow.triangle.circlepath"
        case .forgivenessMercy: return "hands.sparkles"
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .easeWorkStudy:
            return Self.t(lang, en: "Ease in work & studies", id: "Kemudahan urusan & studi", nl: "Gemak in werk & studie", fr: "Facilité dans le travail & les études", de: "Leichtigkeit in Arbeit & Studium", zh: "工作与学业顺遂", ja: "仕事と学業の順調")
        case .healingHealth:
            return Self.t(lang, en: "Healing & good health", id: "Kesembuhan & kesehatan", nl: "Genezing & gezondheid", fr: "Guérison & santé", de: "Heilung & Gesundheit", zh: "康复与安康", ja: "癒やしと健康")
        case .parentsFamily:
            return Self.t(lang, en: "Parents & family", id: "Orang tua & keluarga", nl: "Ouders & familie", fr: "Parents & famille", de: "Eltern & Familie", zh: "父母与家人平安", ja: "両親と家族の平安")
        case .peaceSteadfastHeart:
            return Self.t(lang, en: "Peace & steadfastness of heart", id: "Ketenangan & keteguhan hati", nl: "Rust & standvastigheid van hart", fr: "Paix & fermeté du cœur", de: "Herzensruhe & Standhaftigkeit", zh: "内心宁静与坚定", ja: "心の平穏と堅固な信仰")
        case .halalProvision:
            return Self.t(lang, en: "Blessed halal provision", id: "Rezeki halal & berkah", nl: "Gezegend halal onderhoud", fr: "Subsistance halal bénie", de: "Gesegneter Halal-Unterhalt", zh: "清真丰足的给养", ja: "清らかで祝福された糧")
        case .forgivenessMercy:
            return Self.t(lang, en: "Forgiveness & gentle mercy", id: "Ampunan & rahmat Allah", nl: "Vergeving & barmhartigheid", fr: "Pardon & miséricorde", de: "Vergebung & Barmherzigkeit", zh: "宽恕与慈悯", ja: "赦しと慈悲")
        }
    }

    func duaLine(for lang: AppLanguage) -> String {
        switch self {
        case .easeWorkStudy:
            return Self.t(lang, en: "May Allah open every difficult door with clarity and barakah.", id: "Semoga Allah mudahkan setiap urusan dan melimpahkan keberkahan.", nl: "Moge Allah elke moeilijke deur met zegening openen.", fr: "Qu’Allah facilite chaque étape avec clarté et bénédiction.", de: "Möge Allah jede schwierige Tür mit Segen öffnen.", zh: "祈愿真主开启顺遂之门并赐予吉庆。", ja: "アッラーが困難な扉を開き祝福を授けてくださいますように。")
        case .healingHealth:
            return Self.t(lang, en: "Ash-Shafi — grant complete healing that leaves no ailment behind.", id: "Semoga Allah Asy-Syafi mengangkat sakit dan memberi kesembuhan sempurna.", nl: "Moge Allah volledige genezing schenken zonder spoor van ziekte.", fr: "Qu’Allah accorde une guérison complète et durable.", de: "Möge Allah vollständige Heilung ohne verbleibendes Leiden schenken.", zh: "祈愿至愈之主赐予彻底康复与平安。", ja: "アッラーが病を残さぬ完全な癒やしを授けてくださいますように。")
        case .parentsFamily:
            return Self.t(lang, en: "Protect our parents and fill their homes with mercy and sakinah.", id: "Semoga orang tua dan keluarga senantiasa dijaga dalam rahmat dan sakinah.", nl: "Bescherm onze ouders en vul hun huis met barmhartigheid.", fr: "Protège nos parents et emplis leur foyer de sérénité.", de: "Beschütze unsere Eltern und erfülle ihr Haus mit Barmherzigkeit.", zh: "祈愿真主护佑父母家人，赐予慈悯与安宁。", ja: "両親と家族を守り、慈悲と安らぎで満たしてくださいますように。")
        case .peaceSteadfastHeart:
            return Self.t(lang, en: "Ya Muqallibal-qulub, anchor this heart firmly in peace and faith.", id: "Ya Muqallibal Qulub, teguhkan dan tenangkan hati dalam keimanan.", nl: "Veranker dit hart stevig in rust en geloof.", fr: "Affermis ce cœur dans la paix et la foi.", de: "Festige dieses Herz in Frieden und Glauben.", zh: "祈求掌管心灵的主使内心坚定安宁。", ja: "心を司る御方よ、この心を信仰と安らぎにしっかりと留めてください。")
        case .halalProvision:
            return Self.t(lang, en: "Grant sufficient, pure provision from sources unimagined.", id: "Semoga dilimpahkan rezeki halal yang cukup dari arah tak disangka.", nl: "Schenk zuiver onderhoud uit onverwachte bronnen.", fr: "Accorde une subsistance pure et suffisante d’où l’on ne s’y attend pas.", de: "Gewähre reinen, ausreichenden Unterhalt aus unerwarteten Quellen.", zh: "祈愿真主从意想不到之处赐予纯洁充足的给养。", ja: "思いがけないところから清らかで十分な糧を授けてくださいますように。")
        case .forgivenessMercy:
            return Self.t(lang, en: "Envelop us in forgiveness, light, and gentle guidance.", id: "Semoga Allah meliputi dengan ampunan, cahaya, dan hidayah-Nya.", nl: "Omhul ons met vergeving, licht en zachte leiding.", fr: "Enveloppe-nous de pardon, de lumière et de guidée.", de: "Umhülle uns mit Vergebung, Licht und sanfter Rechtleitung.", zh: "祈愿真主以宽恕、光明与正道环绕我们。", ja: "赦しと光、そして優しい導きで包んでくださいますように。")
        }
    }

    private static func t(_ lang: AppLanguage, en: String, id: String, nl: String, fr: String, de: String, zh: String, ja: String) -> String {
        switch lang {
        case .english: return en
        case .indonesian: return id
        case .dutch: return nl
        case .french: return fr
        case .german: return de
        case .chinese: return zh
        case .japanese: return ja
        }
    }
}

enum FaithCircleNudgePreset: String, CaseIterable, Codable, Identifiable, Sendable {
    case haveYouPrayed = "have_you_prayed"
    case readOnePage = "read_one_page"
    case barakallahuFiik = "barakallahu_fiik"
    case stayStrongToday = "stay_strong_today"

    var id: String { rawValue }

    var systemIcon: String {
        switch self {
        case .haveYouPrayed: return "sun.horizon"
        case .readOnePage: return "book"
        case .barakallahuFiik: return "sparkles"
        case .stayStrongToday: return "heart"
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .haveYouPrayed:
            return Self.t(lang, en: "Have you prayed?", id: "Sudah sholat belum?", nl: "Heb je al gebeden?", fr: "As-tu prié ?", de: "Hast du schon gebetet?", zh: "今天礼拜了吗？", ja: "もう礼拝しましたか？")
        case .readOnePage:
            return Self.t(lang, en: "Let's read 1 page today", id: "Yuk ngaji 1 halaman hari ini", nl: "Laten we vandaag 1 pagina lezen", fr: "Lisons 1 page aujourd’hui", de: "Lass uns heute 1 Seite lesen", zh: "今天一起读一页古兰经吧", ja: "今日1ページ一緒に読みましょう")
        case .barakallahuFiik:
            return Self.t(lang, en: "Barakallahu fiik", id: "Barakallahu fiik", nl: "Barakallahu fiik", fr: "Barakallahu fik", de: "Barakallahu fik", zh: "愿真主赐福于你", ja: "バーラカッラーフ・フィーク")
        case .stayStrongToday:
            return Self.t(lang, en: "Stay strong today", id: "Semangat istiqamah hari ini", nl: "Blijf sterk vandaag", fr: "Reste fort aujourd’hui", de: "Bleib heute stark", zh: "今天也要坚定加油", ja: "今日も心強く歩みましょう")
        }
    }

    private static func t(_ lang: AppLanguage, en: String, id: String, nl: String, fr: String, de: String, zh: String, ja: String) -> String {
        switch lang {
        case .english: return en
        case .indonesian: return id
        case .dutch: return nl
        case .french: return fr
        case .german: return de
        case .chinese: return zh
        case .japanese: return ja
        }
    }
}

enum FaithCircleMissionType: String, CaseIterable, Codable, Identifiable, Sendable {
    case khatam30Juz = "khatam_30_juz"
    case weeklyKahf = "weekly_kahf"

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .khatam30Juz:
            return Self.t(lang, en: "30-Juz Shared Khatam", id: "Patungan Khatam 30 Juz", nl: "Gezamenlijke 30-Juz Khatam", fr: "Khatam partagé 30 Juz", de: "Gemeinsamer 30-Juz-Khatam", zh: "30卷共读通读", ja: "30ジュズ共同ハタム")
        case .weeklyKahf:
            return Self.t(lang, en: "Friday Surah Al-Kahf", id: "Misi Jum'at Al-Kahfi", nl: "Vrijdag Soera Al-Kahf", fr: "Sourate Al-Kahf du vendredi", de: "Freitags-Sure Al-Kahf", zh: "主麻日山洞章共读", ja: "金曜日のアル・カフフ章")
        }
    }

    private static func t(_ lang: AppLanguage, en: String, id: String, nl: String, fr: String, de: String, zh: String, ja: String) -> String {
        switch lang {
        case .english: return en
        case .indonesian: return id
        case .dutch: return nl
        case .french: return fr
        case .german: return de
        case .chinese: return zh
        case .japanese: return ja
        }
    }
}

// MARK: - Privacy-First Ring Category Preferences (Local-Only Choice!)

struct FaithCirclePrivacySettings: Codable, Equatable, Sendable {
    var includeObligatoryPrayers: Bool = true
    var includeDailyQuran: Bool = true
    var includeAdhkar: Bool = true
    var includeSunnahFasting: Bool = false
    var shareLiveMushafPresence: Bool = true

    var enabledCategoriesCount: Int {
        var c = 0
        if includeObligatoryPrayers { c += 1 }
        if includeDailyQuran { c += 1 }
        if includeAdhkar { c += 1 }
        if includeSunnahFasting { c += 1 }
        return max(1, c)
    }
}

// MARK: - Core Circle Domain Entities

struct FaithCircleProfile: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var displayName: String
    var avatarHue: Int

    var initials: String {
        let parts = displayName.trimmingCharacters(in: .whitespacesAndNewlines).split(whereSeparator: \.isWhitespace)
        if parts.count >= 2, let f = parts.first?.first, let l = parts.last?.first {
            return "\(f)\(l)".uppercased()
        }
        return String(displayName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2)).uppercased()
    }
}

struct FaithCircleRoom: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var name: String
    var inviteCode: String
    var creatorID: UUID
    var isLocked: Bool
    var maxMembers: Int
    var isAdmin: Bool
    var createdAt: Date
}

struct FaithCircleMemberRing: Codable, Equatable, Identifiable, Sendable {
    var id: UUID // user_id
    var displayName: String
    var role: String // "admin" | "member"
    var avatarHue: Int
    var completionRatio: Double // 0.0 ... 1.0
    var streakDays: Int
    var awakeForFajr: Bool
    var isReadingQuranNow: Bool
    var activeSurahNumber: Int?
    var updatedAt: Date
    var isCurrentUser: Bool

    var firstName: String {
        let clean = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? clean
    }

    var initials: String {
        let parts = displayName.trimmingCharacters(in: .whitespacesAndNewlines).split(whereSeparator: \.isWhitespace)
        if parts.count >= 2, let f = parts.first?.first, let l = parts.last?.first {
            return "\(f)\(l)".uppercased()
        }
        return String(displayName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2)).uppercased()
    }
}

struct FaithCircleKhatamUnit: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var unitNumber: Int // Juz 1..30 or Al-Kahf Section 1..6
    var startPage: Int
    var endPage: Int
    var claimedByID: UUID?
    var claimedByName: String?
    var pagesReadCount: Int
    var isCompleted: Bool

    var totalPages: Int {
        max(1, endPage - startPage + 1)
    }

    var progressFraction: Double {
        if isCompleted { return 1.0 }
        return min(1.0, max(0.0, Double(pagesReadCount) / Double(totalPages)))
    }
}

struct FaithCircleKhatamPlan: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var circleID: UUID
    var missionType: FaithCircleMissionType
    var title: String
    var isActive: Bool
    var startedAt: Date
    var units: [FaithCircleKhatamUnit]

    var totalPages: Int {
        max(1, units.reduce(0) { $0 + $1.totalPages })
    }

    var completedPages: Int {
        units.reduce(0) { $0 + ($1.isCompleted ? $1.totalPages : min($1.totalPages, $1.pagesReadCount)) }
    }

    var overallProgress: Double {
        min(1.0, max(0.0, Double(completedPages) / Double(totalPages)))
    }

    var completedUnitsCount: Int {
        units.filter(\.isCompleted).count
    }
}

/// Network-minimal Shared Ayah (stores ONLY surahNumber + ayahNumber; Arabic & translations render from local QuranRepository!).
struct FaithCircleSharedAyah: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var circleID: UUID
    var senderID: UUID
    var senderName: String
    var surahNumber: Int
    var ayahNumber: Int
    var reflectionTag: FaithCircleReflectionTag?
    var createdAt: Date
}

struct FaithCirclePrayerRequest: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var circleID: UUID
    var userID: UUID
    var userName: String
    var customText: String? = nil
    var category: FaithCirclePrayerCategory
    var aamiinCount: Int
    var hasCurrentUserSaidAamiin: Bool
    var createdAt: Date
    var updatedAt: Date

    func displayBody(for lang: AppLanguage) -> String {
        if let custom = customText?.trimmingCharacters(in: .whitespacesAndNewlines), !custom.isEmpty {
            return custom
        }
        return category.duaLine(for: lang)
    }
}

struct FaithCircleNudgeEvent: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var circleID: UUID
    var senderID: UUID
    var senderName: String
    var recipientID: UUID
    var preset: FaithCircleNudgePreset
    var createdAt: Date
}

struct FaithCircleLivePresenceMember: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var displayName: String
    var surahNumber: Int?
    var since: Date
}

struct FaithCircleDashboardSnapshot: Codable, Equatable, Sendable {
    var profile: FaithCircleProfile
    var circle: FaithCircleRoom?
    var members: [FaithCircleMemberRing]
    var khatamPlan: FaithCircleKhatamPlan?
    var latestSharedAyah: FaithCircleSharedAyah?
    var recentSharedAyahs: [FaithCircleSharedAyah]
    var prayerRequests: [FaithCirclePrayerRequest]
    var recentNudges: [FaithCircleNudgeEvent]
    var liveReaders: [FaithCircleLivePresenceMember]
    var updatedAt: Date
}

// MARK: - Canonical 604-Page Madinah Mushaf Juz & Surah Al-Kahf Partition Table

enum FaithCircleMushafPartition {
    /// Exact start & end pages for Juz 1...30 in standard 604-page Madinah Mushaf.
    static let juzPageRanges: [(unit: Int, startPage: Int, endPage: Int)] = [
        (1, 1, 21),    (2, 22, 41),   (3, 42, 61),   (4, 62, 81),   (5, 82, 101),
        (6, 102, 121), (7, 122, 141), (8, 142, 161), (9, 162, 181), (10, 182, 201),
        (11, 202, 221),(12, 222, 241),(13, 242, 261),(14, 262, 281),(15, 282, 301),
        (16, 302, 321),(17, 322, 341),(18, 342, 361),(19, 362, 381),(20, 382, 401),
        (21, 402, 421),(22, 422, 441),(23, 442, 461),(24, 462, 481),(25, 482, 501),
        (26, 502, 521),(27, 522, 541),(28, 542, 561),(29, 562, 581),(30, 582, 604)
    ]

    /// Surah Al-Kahf spans Mushaf pages 293...304 (12 pages, partitioned into 6 equal 2-page portions for Friday solidarity).
    static let weeklyKahfRanges: [(unit: Int, startPage: Int, endPage: Int)] = [
        (1, 293, 294),
        (2, 295, 296),
        (3, 297, 298),
        (4, 299, 300),
        (5, 301, 302),
        (6, 303, 304)
    ]

    static func buildDefaultUnits(for type: FaithCircleMissionType, circleID: UUID) -> [FaithCircleKhatamUnit] {
        let table = (type == .khatam30Juz) ? juzPageRanges : weeklyKahfRanges
        return table.map { row in
            FaithCircleKhatamUnit(
                id: UUID(),
                unitNumber: row.unit,
                startPage: row.startPage,
                endPage: row.endPage,
                claimedByID: nil,
                claimedByName: nil,
                pagesReadCount: 0,
                isCompleted: false
            )
        }
    }
}

// MARK: - Domain Errors

enum FaithCircleError: LocalizedError, Sendable {
    case invalidInviteCode
    case circleNotFound
    case circleLocked
    case circleFull(max: Int)
    case adminOnly
    case nudgeOnCooldown(remainingSeconds: Int)
    case networkFailure(String)

    var errorDescription: String? {
        switch self {
        case .invalidInviteCode:
            return "Kode undangan harus terdiri dari 6 karakter huruf atau angka."
        case .circleNotFound:
            return "Halaqah dengan kode tersebut tidak ditemukan."
        case .circleLocked:
            return "Halaqah ini sedang dikunci oleh admin."
        case .circleFull(let max):
            return "Halaqah sudah penuh (maksimal \(max) anggota)."
        case .adminOnly:
            return "Hanya admin halaqah yang dapat mengubah pengaturan ini."
        case .nudgeOnCooldown(let rem):
            let mins = max(1, Int(ceil(Double(rem) / 60.0)))
            return "Tunggu \(mins) menit lagi sebelum mengirim pengingat berikutnya."
        case .networkFailure(let detail):
            return detail
        }
    }
}
