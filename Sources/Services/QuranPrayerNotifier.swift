import Foundation
import UserNotifications
import AVFoundation
import AudioToolbox

// MARK: - Curated Adhan (Muadhdhin), Islamic Maqam & Minimalist Acoustic Tones

enum PrayerAlertSound: String, CaseIterable, Identifiable, Codable, Sendable {
    enum SoundCategory: String, CaseIterable, Identifiable, Sendable {
        case adhan
        case islamicMaqam
        case minimalist

        var id: String { rawValue }

        func title(for lang: AppLanguage) -> String {
            switch self {
            case .adhan:
                return L.m(lang, en: "Adhan Calls (Muadhdhin)", id: "Adzan Pilihan (Muadzin)", nl: "Adhan-oproepen (Muadzin)", fr: "Appels à l’Adhan", de: "Adhan-Rufe (Muezzin)", zh: "宣礼声（阿赞）", ja: "アザーン（礼拝の呼びかけ）")
            case .islamicMaqam:
                return L.m(lang, en: "Islamic & Arabic Maqam", id: "Nada Islami & Maqam Arab", nl: "Islamitisch & Arabisch Maqam", fr: "Maqam arabe & islamique", de: "Islamische & arabische Maqam", zh: "伊斯兰与阿拉伯木卡姆", ja: "イスラム＆アラブ・マカーム")
            case .minimalist:
                return L.m(lang, en: "Minimalist Chimes", id: "Nada Minimalis", nl: "Minimalistische klanken", fr: "Carillons minimalistes", de: "Minimalistische Klänge", zh: "简约轻音", ja: "ミニマルチャイム")
            }
        }
    }

    // Authentic Real-Muadhdhin Adhans (<= 28.4s IMA4 .caf for iOS UNNotificationSound!)
    case adhanMakkahHaram = "adhan_makkah_haram"
    case adhanMadinahNabawi = "adhan_madinah_nabawi"
    case adhanAlAqsaQuds = "adhan_alaqsa_quds"
    case adhanMisharyAlAfasy = "adhan_mishary_alafasy"
    case adhanFajrHaramain = "adhan_fajr_haramain"
    case adhanEgyptAbdulBasit = "adhan_egypt_abdulbasit"
    case adhanNasserAlQatami = "adhan_nasser_alqatami"
    case adhanTurkeyIstanbul = "adhan_turkey_istanbul"
    case adhanOmanMuscat = "adhan_oman_muscat"
    case adhanIndonesiaNusantara = "adhan_indonesia_nusantara"

    // Arabic, Egyptian & Desert Maqam Ringtones (.caf)
    case maqamBayatiCairo = "noon_maqam_bayati_cairo"
    case maqamHijazKar = "noon_maqam_hijaz_kar"
    case maqamRastAzhar = "noon_maqam_rast_azhar"
    case maqamSikahNile = "noon_maqam_sikah_nile"
    case maqamNikrizOasis = "noon_maqam_nikriz_oasis"
    case maqamJiharkahMisr = "noon_maqam_jiharkah_misr"
    case maqamAtharKurd = "noon_maqam_athar_kurd"
    case maqamShaddAraban = "noon_maqam_shadd_araban"
    case maqamHijazOud = "noon_maqam_hijaz"
    case maqamNahawand = "noon_maqam_nahawand"
    case maqamSabaSuhoor = "noon_maqam_saba"
    case andalusQanun = "noon_andalus_qanun"
    case rawdahNayDaf = "noon_rawdah_nay"
    case haramainTakbir = "noon_haramain_takbir"

    // Classic Islamic & Haramain Acoustic Tones (.wav)
    case madinahSanctuary = "noon_madinah_sanctuary"
    case haramainOud = "noon_haramain_oud"
    case fajrNay = "noon_fajr_nay"
    case hilalQanun = "noon_hilal_qanun"
    case tasbihWood = "noon_tasbih_wood"

    // Serene Minimalist Chimes (.wav)
    case morningBreeze = "noon_morning_breeze"
    case glassDew = "noon_glass_dew"
    case porcelainBell = "noon_porcelain_bell"
    case atelierChime = "noon_atelier_chime"
    case systemDefault = "system_default"

    var id: String { rawValue }

    var category: SoundCategory {
        switch self {
        case .adhanMakkahHaram, .adhanMadinahNabawi, .adhanAlAqsaQuds, .adhanMisharyAlAfasy,
             .adhanFajrHaramain, .adhanEgyptAbdulBasit, .adhanNasserAlQatami,
             .adhanTurkeyIstanbul, .adhanOmanMuscat, .adhanIndonesiaNusantara:
            return .adhan
        case .maqamBayatiCairo, .maqamHijazKar, .maqamRastAzhar, .maqamSikahNile,
             .maqamNikrizOasis, .maqamJiharkahMisr, .maqamAtharKurd, .maqamShaddAraban,
             .maqamHijazOud, .maqamNahawand, .maqamSabaSuhoor, .andalusQanun, .rawdahNayDaf, .haramainTakbir,
             .madinahSanctuary, .haramainOud, .fajrNay, .hilalQanun, .tasbihWood:
            return .islamicMaqam
        case .morningBreeze, .glassDew, .porcelainBell, .atelierChime, .systemDefault:
            return .minimalist
        }
    }

    static func tones(in category: SoundCategory) -> [PrayerAlertSound] {
        allCases.filter { $0.category == category }
    }

    var isAdhan: Bool { category == .adhan }

    var isIslamicInspired: Bool { category != .minimalist }

    var fileExtension: String {
        switch self {
        case .adhanMakkahHaram, .adhanMadinahNabawi, .adhanAlAqsaQuds, .adhanMisharyAlAfasy,
             .adhanFajrHaramain, .adhanEgyptAbdulBasit, .adhanNasserAlQatami,
             .adhanTurkeyIstanbul, .adhanOmanMuscat, .adhanIndonesiaNusantara,
             .maqamBayatiCairo, .maqamHijazKar, .maqamRastAzhar, .maqamSikahNile,
             .maqamNikrizOasis, .maqamJiharkahMisr, .maqamAtharKurd, .maqamShaddAraban,
             .maqamHijazOud, .maqamNahawand, .maqamSabaSuhoor, .andalusQanun, .rawdahNayDaf, .haramainTakbir:
            return "caf"
        default:
            return "wav"
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .adhanMakkahHaram:
            return L.m(lang, en: "Adhan Makkah · Masjidil Haram", id: "Adzan Makkah · Masjidil Haram", nl: "Adhan Mekka · Masjidil Haram", fr: "Adhan La Mecque · Haram", de: "Adhan Mekka · Masjid al-Haram", zh: "麦加禁寺宣礼", ja: "マッカ・マスジド・ハラームのアザーン")
        case .adhanMadinahNabawi:
            return L.m(lang, en: "Adhan Madinah · Masjid Nabawi", id: "Adzan Madinah · Masjid Nabawi", nl: "Adhan Medina · Masjid Nabawi", fr: "Adhan Médine · Mosquée du Prophète", de: "Adhan Medina · Prophetenmoschee", zh: "麦地那先知寺宣礼", ja: "マディーナ・預言者のモスクのアザーン")
        case .adhanAlAqsaQuds:
            return L.m(lang, en: "Adhan Al-Aqsa · Al-Quds", id: "Adzan Al-Aqsa · Al-Quds", nl: "Adhan Al-Aqsa · Jeruzalem", fr: "Adhan Al-Aqsa · Jérusalem", de: "Adhan Al-Aqsa · Jerusalem", zh: "阿克萨清真寺宣礼", ja: "アル＝アクサーのアザーン")
        case .adhanMisharyAlAfasy:
            return L.m(lang, en: "Adhan · Mishary Al-Afasy", id: "Adzan · Mishary Al-Afasy", nl: "Adhan · Mishary Al-Afasy", fr: "Adhan · Mishary Al-Afasy", de: "Adhan · Mishary Al-Afasy", zh: "宣礼 · 米沙里·阿法西", ja: "アザーン · ミシャーリー・アル＝アファシー")
        case .adhanFajrHaramain:
            return L.m(lang, en: "Adhan Fajr · Haramain", id: "Adzan Subuh · Haramain", nl: "Adhan Fajr · Haramain", fr: "Adhan Fajr · Haramain", de: "Adhan Fajr · Haramain", zh: "晨礼宣礼 · 两圣地", ja: "ファジュルのアザーン · ハラマイン")
        case .adhanEgyptAbdulBasit:
            return L.m(lang, en: "Adhan Egypt · Abdul Basit", id: "Adzan Mesir · Abdul Basit", nl: "Adhan Egypte · Abdul Basit", fr: "Adhan Égypte · Abdul Basit", de: "Adhan Ägypten · Abdul Basit", zh: "埃及宣礼 · 阿卜杜勒·巴西特", ja: "エジプト · アブドゥル・バーシトのアザーン")
        case .adhanNasserAlQatami:
            return L.m(lang, en: "Adhan · Nasser Al-Qatami", id: "Adzan · Nasser Al-Qatami", nl: "Adhan · Nasser Al-Qatami", fr: "Adhan · Nasser Al-Qatami", de: "Adhan · Nasser Al-Qatami", zh: "宣礼 · 纳赛尔·卡塔米", ja: "アザーン · ナセル・アル＝カタミ")
        case .adhanTurkeyIstanbul:
            return L.m(lang, en: "Adhan Istanbul · Turkey", id: "Adzan Istanbul · Turki", nl: "Adhan Istanbul · Turkije", fr: "Adhan Istanbul · Turquie", de: "Adhan Istanbul · Türkei", zh: "伊斯坦布尔宣礼 · 土耳其", ja: "イスタンブール · トルコのアザーン")
        case .adhanOmanMuscat:
            return L.m(lang, en: "Adhan Muscat · Oman", id: "Adzan Muscat · Oman", nl: "Adhan Muscat · Oman", fr: "Adhan Mascate · Oman", de: "Adhan Maskat · Oman", zh: "马斯喀特宣礼 · 阿曼", ja: "マスカット · オマーンのアザーン")
        case .adhanIndonesiaNusantara:
            return L.m(lang, en: "Adhan Nusantara · Indonesia", id: "Adzan Nusantara · Indonesia", nl: "Adhan Indonesië", fr: "Adhan Indonésie", de: "Adhan Indonesien", zh: "印尼宣礼 · 努桑塔拉", ja: "インドネシアのアザーン")
        case .maqamBayatiCairo:
            return L.m(lang, en: "Maqam Bayati · Cairo Dawn", id: "Maqam Bayati · Fajar Kairo", nl: "Maqam Bayati · Caïro", fr: "Maqam Bayati · Le Caire", de: "Maqam Bayati · Kairo", zh: "巴亚提调式 · 开罗晨曦", ja: "マカーム・バヤーティー · カイロ")
        case .maqamHijazKar:
            return L.m(lang, en: "Maqam Hijaz Kar · Sahara", id: "Maqam Hijaz Kar · Gurun Sahara", nl: "Maqam Hijaz Kar · Sahara", fr: "Maqam Hijaz Kar · Sahara", de: "Maqam Hijaz Kar · Sahara", zh: "希贾兹卡尔 · 撒哈拉大漠", ja: "ヒジャーズ・カール · サハラ砂漠")
        case .maqamRastAzhar:
            return L.m(lang, en: "Maqam Rast · Al-Azhar", id: "Maqam Rast · Al-Azhar Mesir", nl: "Maqam Rast · Al-Azhar", fr: "Maqam Rast · Al-Azhar", de: "Maqam Rast · Al-Azhar", zh: "拉斯特调式 · 爱资哈尔", ja: "マカーム・ラスト · アズハル")
        case .maqamSikahNile:
            return L.m(lang, en: "Maqam Sikah · Nile Dusk", id: "Maqam Sikah · Senja Sungai Nil", nl: "Maqam Sikah · Nijlschemering", fr: "Maqam Sikah · Crépuscule du Nil", de: "Maqam Sikah · Nil-Abend", zh: "西卡调式 · 尼罗河暮色", ja: "マカーム・スィーカー · ナイルの夕暮れ")
        case .maqamNikrizOasis:
            return L.m(lang, en: "Maqam Nikriz · Desert Oasis", id: "Maqam Nikriz · Oasis Gurun", nl: "Maqam Nikriz · Woestijnoase", fr: "Maqam Nikriz · Oasis du désert", de: "Maqam Nikriz · Wüstenoase", zh: "尼克里兹 · 大漠绿洲", ja: "マカーム・ニクリズ · 砂漠のオアシス")
        case .maqamJiharkahMisr:
            return L.m(lang, en: "Maqam Jiharkah · Old Cairo", id: "Maqam Jiharkah · Mesir Klasik", nl: "Maqam Jiharkah · Oud-Caïro", fr: "Maqam Jiharkah · Vieux Caire", de: "Maqam Jiharkah · Alt-Kairo", zh: "吉哈尔卡 · 古典埃及", ja: "マカーム・ジハールカー · 古都カイロ")
        case .maqamAtharKurd:
            return L.m(lang, en: "Maqam Athar Kurd · Sinai", id: "Maqam Athar Kurd · Gurun Sinai", nl: "Maqam Athar Kurd · Sinaï", fr: "Maqam Athar Kurd · Sinaï", de: "Maqam Athar Kurd · Sinai", zh: "阿萨尔库尔德 · 西奈星空", ja: "アサール・クルド · シナイ砂漠")
        case .maqamShaddAraban:
            return L.m(lang, en: "Maqam Shadd Araban · Caravan", id: "Maqam Shadd Araban · Kafilah", nl: "Maqam Shadd Araban · Karavaan", fr: "Maqam Shadd Araban · Caravane", de: "Maqam Shadd Araban · Karawane", zh: "沙德阿拉班 · 沙漠驼队", ja: "シャッド・アラバーン · キャラバン")
        case .maqamHijazOud:
            return L.m(lang, en: "Maqam Hijaz · Oud", id: "Maqam Hijaz · Petikan Oud", nl: "Maqam Hijaz · Oed", fr: "Maqam Hijaz · Oud", de: "Maqam Hijaz · Oud", zh: "希贾兹调式 · 乌德琴", ja: "マカーム・ヒジャーズ · ウード")
        case .maqamNahawand:
            return L.m(lang, en: "Maqam Nahawand · Damascus", id: "Maqam Nahawand · Damaskus", nl: "Maqam Nahawand · Damascus", fr: "Maqam Nahawand · Damas", de: "Maqam Nahawand · Damaskus", zh: "纳哈万德 · 大马士革庭院", ja: "マカーム・ナハワンド · ダマスカス")
        case .maqamSabaSuhoor:
            return L.m(lang, en: "Maqam Saba · Suhoor", id: "Maqam Saba · Alunan Sahur", nl: "Maqam Saba · Suhoor", fr: "Maqam Saba · Souhour", de: "Maqam Saba · Suhoor", zh: "萨巴调式 · 封斋晨韵", ja: "マカーム・サバー · スフール")
        case .andalusQanun:
            return L.m(lang, en: "Andalusia · Qanun Zither", id: "Andalusia · Petikan Qanun", nl: "Andalusië · Qanoen", fr: "Andalousie · Qanûn", de: "Andalusien · Qanun", zh: "安达卢西亚 · 卡农琴", ja: "アンダルシア · カーヌーン")
        case .rawdahNayDaf:
            return L.m(lang, en: "Rawdah · Nay & Soft Daf", id: "Raudhah · Nay & Daf Lembut", nl: "Rawdah · Nay & Daf", fr: "Rawdah · Nay & Daf", de: "Rawdah · Nay & Daf", zh: "圣园 · 奈伊笛与柔鼓", ja: "ラウダ · ナイ笛と柔らかなダフ")
        case .haramainTakbir:
            return L.m(lang, en: "Haramain Takbir Chime", id: "Alunan Takbir Haramain", nl: "Haramain Takbir-klank", fr: "Mélodie Takbir Haramain", de: "Haramain-Takbir-Klang", zh: "两圣地大赞辞旋律", ja: "ハラマイン・タクビール響音")
        case .madinahSanctuary:
            return L.m(lang, en: "Madinah Chime", id: "Nada Madinah", nl: "Madinah-toon", fr: "Son Médine", de: "Madinah-Ton", zh: "麦地那提示音", ja: "マディーナ音")
        case .haramainOud:
            return L.m(lang, en: "Haramain Oud", id: "Petikan Oud Haramain", nl: "Haramain Oed", fr: "Oud Haramain", de: "Haramain-Oud", zh: "两圣地乌德琴", ja: "ハラマイン・ウード")
        case .fajrNay:
            return L.m(lang, en: "Fajr Nay Flute", id: "Seruling Nay Subuh", nl: "Fajr Nay-fluit", fr: "Flûte Nay de l'Aube", de: "Fajr-Nay-Flöte", zh: "晨礼奈伊笛", ja: "ファジュルのナイ笛")
        case .hilalQanun:
            return L.m(lang, en: "Qanun Note", id: "Petikan Qanun", nl: "Qanoen-toon", fr: "Note Qanûn", de: "Qanun-Ton", zh: "卡农琴音", ja: "カーヌーン音")
        case .tasbihWood:
            return L.m(lang, en: "Wood Tasbih", id: "Ketukan Kayu", nl: "Houten Tasbih", fr: "Tasbih en bois", de: "Holz-Tasbih", zh: "木质念珠音", ja: "木製タスビーフ")
        case .morningBreeze:
            return L.m(lang, en: "Soft Dawn", id: "Nada Pagi", nl: "Ochtendtoon", fr: "Ton du matin", de: "Morgenton", zh: "晨间轻音", ja: "朝のトーン")
        case .glassDew:
            return L.m(lang, en: "Glass Chime", id: "Nada Kaca", nl: "Glasklank", fr: "Son cristallin", de: "Glasklang", zh: "清脆提示音", ja: "ガラスチャイム")
        case .porcelainBell:
            return L.m(lang, en: "Soft Bell", id: "Lonceng Lembut", nl: "Zachte bel", fr: "Clochette douce", de: "Sanfte Glocke", zh: "轻柔铃声", ja: "ソフトベル")
        case .atelierChime:
            return L.m(lang, en: "Warm Chime", id: "Akor Lembut", nl: "Zacht akkoord", fr: "Accord doux", de: "Sanfter Akkord", zh: "柔和和弦", ja: "ソフトチャイム")
        case .systemDefault:
            return L.m(lang, en: "System Default", id: "Bawaan Sistem", nl: "Systeemstandaard", fr: "Son système", de: "Systemstandard", zh: "系统默认", ja: "システム標準")
        }
    }

    func shortTitle(for lang: AppLanguage) -> String {
        switch self {
        case .adhanMakkahHaram:
            return L.m(lang, en: "Adhan Makkah", id: "Adzan Makkah", nl: "Adhan Mekka", fr: "Adhan La Mecque", de: "Adhan Mekka", zh: "麦加宣礼", ja: "マッカのアザーン")
        case .adhanMadinahNabawi:
            return L.m(lang, en: "Adhan Madinah", id: "Adzan Madinah", nl: "Adhan Medina", fr: "Adhan Médine", de: "Adhan Medina", zh: "麦地那宣礼", ja: "マディーナ")
        case .adhanAlAqsaQuds:
            return L.m(lang, en: "Adhan Al-Aqsa", id: "Adzan Al-Aqsa", nl: "Adhan Al-Aqsa", fr: "Adhan Al-Aqsa", de: "Adhan Al-Aqsa", zh: "阿克萨宣礼", ja: "アル＝アクサー")
        case .adhanMisharyAlAfasy:
            return L.m(lang, en: "Al-Afasy", id: "Adzan Al-Afasy", nl: "Al-Afasy", fr: "Al-Afasy", de: "Al-Afasy", zh: "阿法西宣礼", ja: "アファシー")
        case .adhanFajrHaramain:
            return L.m(lang, en: "Adhan Fajr", id: "Adzan Subuh", nl: "Adhan Fajr", fr: "Adhan Fajr", de: "Adhan Fajr", zh: "晨礼宣礼", ja: "ファジュル")
        case .adhanEgyptAbdulBasit:
            return L.m(lang, en: "Abdul Basit", id: "Adzan Mesir", nl: "Abdul Basit", fr: "Abdul Basit", de: "Abdul Basit", zh: "埃及宣礼", ja: "エジプト")
        case .adhanNasserAlQatami:
            return L.m(lang, en: "Al-Qatami", id: "Adzan Al-Qatami", nl: "Al-Qatami", fr: "Al-Qatami", de: "Al-Qatami", zh: "卡塔米宣礼", ja: "カタミ")
        case .adhanTurkeyIstanbul:
            return L.m(lang, en: "Istanbul", id: "Adzan Turki", nl: "Istanbul", fr: "Istanbul", de: "Istanbul", zh: "伊斯坦布尔", ja: "イスタンブール")
        case .adhanOmanMuscat:
            return L.m(lang, en: "Muscat", id: "Adzan Oman", nl: "Muscat", fr: "Mascate", de: "Maskat", zh: "阿曼宣礼", ja: "オマーン")
        case .adhanIndonesiaNusantara:
            return L.m(lang, en: "Nusantara", id: "Adzan Nusantara", nl: "Indonesië", fr: "Indonésie", de: "Indonesien", zh: "印尼宣礼", ja: "インドネシア")
        case .maqamBayatiCairo:
            return "Bayati Cairo"
        case .maqamHijazKar:
            return "Hijaz Kar"
        case .maqamRastAzhar:
            return "Rast Azhar"
        case .maqamSikahNile:
            return "Sikah Nile"
        case .maqamNikrizOasis:
            return "Nikriz Oasis"
        case .maqamJiharkahMisr:
            return "Jiharkah Misr"
        case .maqamAtharKurd:
            return "Athar Kurd"
        case .maqamShaddAraban:
            return "Shadd Araban"
        case .maqamHijazOud:
            return "Maqam Hijaz"
        case .maqamNahawand:
            return "Nahawand"
        case .maqamSabaSuhoor:
            return "Maqam Saba"
        case .andalusQanun:
            return "Andalusia"
        case .rawdahNayDaf:
            return "Rawdah Nay"
        case .haramainTakbir:
            return "Takbir Chime"
        default:
            return title(for: lang)
        }
    }

    func subtitle(for lang: AppLanguage) -> String {
        switch self {
        case .adhanMakkahHaram:
            return L.m(lang, en: "Ali Ahmad Mulla · Makkah", id: "Syaikh Ali Ahmad Mulla · Makkah", nl: "Ali Ahmad Mulla · Mekka", fr: "Ali Ahmad Mulla · La Mecque", de: "Ali Ahmad Mulla · Mekka", zh: "阿里·穆拉 · 麦加", ja: "アリ・アフマド・ムッラ · マッカ")
        case .adhanMadinahNabawi:
            return L.m(lang, en: "Al-Masjid an-Nabawi", id: "Masjid Nabawi · Madinah", nl: "Moskee van de Profeet", fr: "Mosquée du Prophète", de: "Prophetenmoschee", zh: "先知寺 · 麦地那", ja: "預言者のモスク · マディーナ")
        case .adhanAlAqsaQuds:
            return L.m(lang, en: "Al-Aqsa Mosque · Al-Quds", id: "Masjid Al-Aqsa · Al-Quds", nl: "Al-Aqsamoskee", fr: "Mosquée Al-Aqsa", de: "Al-Aqsa-Moschee", zh: "阿克萨清真寺", ja: "アル＝アクサー・モスク")
        case .adhanMisharyAlAfasy:
            return L.m(lang, en: "Mishary Al-Afasy · Kuwait", id: "Syaikh Mishary Al-Afasy", nl: "Mishary Al-Afasy", fr: "Mishary Al-Afasy", de: "Mishary Al-Afasy", zh: "米沙里·阿法西", ja: "ミシャーリー・アル＝アファシー")
        case .adhanFajrHaramain:
            return L.m(lang, en: "Haramain Fajr call", id: "Adzan Subuh Haramain", nl: "Haramain Fajr-oproep", fr: "Appel du Fajr des Deux Sanctuaires", de: "Haramain-Fadschr-Ruf", zh: "两圣地晨礼宣礼", ja: "ハラマインのファジュル")
        case .adhanEgyptAbdulBasit:
            return L.m(lang, en: "Abdul Basit · Egypt", id: "Abdul Basit · Mesir", nl: "Abdul Basit · Egypte", fr: "Abdul Basit · Égypte", de: "Abdul Basit · Ägypten", zh: "阿卜杜勒·巴西特 · 埃及", ja: "アブドゥル・バーシト · エジプト")
        case .adhanNasserAlQatami:
            return L.m(lang, en: "Nasser Al-Qatami · Riyadh", id: "Nasser Al-Qatami · Riyadh", nl: "Nasser Al-Qatami · Riyad", fr: "Nasser Al-Qatami · Riyad", de: "Nasser Al-Qatami · Riad", zh: "纳赛尔·卡塔米 · 利雅得", ja: "ナセル・アル＝カタミ · リヤド")
        case .adhanTurkeyIstanbul:
            return L.m(lang, en: "Istanbul style · Turkey", id: "Gaya Istanbul · Turki", nl: "Istanbul · Turkije", fr: "Istanbul · Turquie", de: "Istanbul · Türkei", zh: "伊斯坦布尔 · 土耳其", ja: "イスタンブール · トルコ")
        case .adhanOmanMuscat:
            return L.m(lang, en: "Muscat · Oman", id: "Muscat · Oman", nl: "Muscat · Oman", fr: "Mascate · Oman", de: "Maskat · Oman", zh: "马斯喀特 · 阿曼", ja: "マスカット · オマーン")
        case .adhanIndonesiaNusantara:
            return L.m(lang, en: "Indonesian mosque style", id: "Adzan khas masjid Indonesia", nl: "Indonesische moskeestijl", fr: "Style indonésien", de: "Indonesischer Stil", zh: "印度尼西亚清真寺风格", ja: "インドネシアのモスク様式")
        case .maqamBayatiCairo:
            return L.m(lang, en: "Egyptian Nay & Oud · Maqam Bayati", id: "Nay Mesir & Oud · Maqam Bayati", nl: "Egyptische Nay & Oed · Bayati", fr: "Nay égyptien & Oud · Bayati", de: "Ägyptische Nay & Oud · Bayati", zh: "埃及芦笛与乌德琴 · 巴亚提", ja: "エジプトのナイ笛とウード")
        case .maqamHijazKar:
            return L.m(lang, en: "Desert Oud & Qanun · Double Hijaz", id: "Oud Gurun & Qanun · Hijaz Kar", nl: "Woestijn-Oed & Qanoen · Hijaz Kar", fr: "Oud du désert & Qanûn · Hijaz Kar", de: "Wüsten-Oud & Qanun · Hijaz Kar", zh: "大漠乌德琴与卡农琴 · 希贾兹卡尔", ja: "砂漠のウードとカーヌーン")
        case .maqamRastAzhar:
            return L.m(lang, en: "Classical Cairo Oud & Qanun unison", id: " Harmoni Oud & Qanun klasik Al-Azhar", nl: "Klassieke Caïro Oed & Qanoen", fr: "Oud & Qanûn classique d'Al-Azhar", de: "Klassische Al-Azhar Oud & Qanun", zh: "爱资哈尔古典乌德琴与卡农琴齐奏", ja: "アル＝アズハル古典ウード＆カーヌーン")
        case .maqamSikahNile:
            return L.m(lang, en: "Soulful Egyptian reed Nay · Quarter-tone", id: "Alunan seruling Nay tepi Nil", nl: "Egyptische rietfluit Nay", fr: "Flûte Nay égyptienne spirituelle", de: "Ägyptische Nay-Flöte am Nil", zh: "尼罗河畔深情芦笛 · 四分音调式", ja: "ナイル河畔の情緒あふれるナイ笛")
        case .maqamNikrizOasis:
            return L.m(lang, en: "Shimmering Qanun & desert Oud", id: "Petikan Qanun & Oud nuansa oasis", nl: "Qanoen & woestijn-Oed", fr: "Qanûn scintillant & Oud du désert", de: "Qanun & Wüsten-Oud", zh: "晶莹卡农琴与大漠乌德琴", ja: "煌めくカーヌーンと砂漠のウード")
        case .maqamJiharkahMisr:
            return L.m(lang, en: "Egyptian Oud, Nay & soft Daf pulse", id: "Oud Mesir, Nay & ketukan Daf lembut", nl: "Egyptische Oed, Nay & zachte Daf", fr: "Oud égyptien, Nay & Daf doux", de: "Ägyptische Oud, Nay & sanfter Daf", zh: "埃及乌德琴、芦笛与柔和手鼓", ja: "エジプトのウード・ナイ笛と柔らかなダフ")
        case .maqamAtharKurd:
            return L.m(lang, en: "Atmospheric desert Nay & deep Oud", id: "Seruling Nay malam gurun & Oud dalam", nl: "Woestijnnacht Nay & diepe Oed", fr: "Nay nocturne du désert & Oud profond", de: "Wüstennacht-Nay & tiefe Oud", zh: "大漠夜空芦笛与低沉乌德琴", ja: "夜の砂漠に響くナイ笛と深いウード")
        case .maqamShaddAraban:
            return L.m(lang, en: "Arabesque caravan Qanun, Oud & Daf", id: "Irama kafilah Arab dengan Qanun & Oud", nl: "Arabesk karavaan Qanoen & Oed", fr: "Caravane arabesque au Qanûn & Oud", de: "Arabeske Karawane mit Qanun & Oud", zh: "阿拉伯驼队卡农琴与乌德琴韵律", ja: "アラベスク隊商のカーヌーンとウード")
        case .maqamHijazOud:
            return L.m(lang, en: "Oud · Maqam Hijaz", id: "Oud · Maqam Hijaz", nl: "Oed · Maqam Hijaz", fr: "Oud · Maqam Hijaz", de: "Oud · Maqam Hijaz", zh: "乌德琴 · 希贾兹调式", ja: "ウード · マカーム・ヒジャーズ")
        case .maqamNahawand:
            return L.m(lang, en: "Oud & Nay · Maqam Nahawand", id: "Oud & Nay · Maqam Nahawand", nl: "Oed & Nay · Maqam Nahawand", fr: "Oud & Nay · Maqam Nahawand", de: "Oud & Nay · Maqam Nahawand", zh: "乌德琴与芦笛 · 纳哈万德", ja: "ウード＆ナイ笛 · ナハワンド")
        case .maqamSabaSuhoor:
            return L.m(lang, en: "Nay · Maqam Saba", id: "Nay · Maqam Saba", nl: "Nay · Maqam Saba", fr: "Nay · Maqam Saba", de: "Nay · Maqam Saba", zh: "芦笛 · 萨巴调式", ja: "ナイ笛 · マカーム・サバー")
        case .andalusQanun:
            return L.m(lang, en: "Qanun · Maqam Kurd", id: "Qanun · Maqam Kurd", nl: "Qanoen · Maqam Kurd", fr: "Qanûn · Maqam Kurd", de: "Qanun · Maqam Kurd", zh: "卡农琴 · 库尔德调式", ja: "カーヌーン · マカーム・クルド")
        case .rawdahNayDaf:
            return L.m(lang, en: "Nay & soft Daf drum", id: "Seruling Nay & Daf lembut", nl: "Nay & zachte Daf", fr: "Flûte Nay & Daf", de: "Nay & sanfter Daf", zh: "芦笛与轻柔手鼓", ja: "ナイ笛とダフ")
        case .haramainTakbir:
            return L.m(lang, en: "Takbir melody chime", id: "Nada melodi takbir", nl: "Takbir-melodie", fr: "Mélodie Takbir", de: "Takbir-Melodie", zh: "大赞辞旋律", ja: "タクビールの旋律")
        case .madinahSanctuary:
            return L.m(lang, en: "Chime · Maqam Rast", id: "Nada · Maqam Rast", nl: "Klank · Maqam Rast", fr: "Son · Maqam Rast", de: "Klang · Maqam Rast", zh: "提示音 · 拉斯特调式", ja: "チャイム · マカーム・ラスト")
        case .haramainOud:
            return L.m(lang, en: "Acoustic Oud · Maqam Hijaz", id: "Oud akustik · Maqam Hijaz", nl: "Akoestische Oed · Maqam Hijaz", fr: "Oud acoustique · Maqam Hijaz", de: "Akustische Oud · Maqam Hijaz", zh: "原声乌德琴 · 希贾兹", ja: "アコースティック・ウード")
        case .fajrNay:
            return L.m(lang, en: "Nay flute · Maqam Bayati", id: "Seruling Nay · Maqam Bayati", nl: "Nay-fluit · Maqam Bayati", fr: "Flûte Nay · Maqam Bayati", de: "Nay-Flöte · Maqam Bayati", zh: "芦笛 · 巴亚提调式", ja: "ナイ笛 · マカーム・バヤーティー")
        case .hilalQanun:
            return L.m(lang, en: "Plucked Qanun note", id: "Petikan dawai Qanun", nl: "Qanoen-klank", fr: "Corde Qanûn", de: "Qanun-Klang", zh: "卡农琴拨弦音", ja: "カーヌーンの撥弦音")
        case .tasbihWood:
            return L.m(lang, en: "Soft wood bead tap", id: "Ketukan tasbih kayu", nl: "Houten kraalklank", fr: "Perle de bois", de: "Holzperlen-Klang", zh: "木质念珠轻敲声", ja: "木のビーズの打音")
        case .morningBreeze:
            return L.m(lang, en: "Soft two-note chime", id: "Nada dua tingkat lembut", nl: "Zachte tweetonige klank", fr: "Son doux à deux notes", de: "Sanfter Zweiklang", zh: "柔和双音提示", ja: "柔らかな2音チャイム")
        case .glassDew:
            return L.m(lang, en: "Double glass tap", id: "Ketukan kaca lembut", nl: "Dubbele glastoon", fr: "Double note claire", de: "Doppelter Glaston", zh: "清脆双音", ja: "クリアな2音")
        case .porcelainBell:
            return L.m(lang, en: "High single bell", id: "Lonceng tunggal tinggi", nl: "Hoge enkele bel", fr: "Clochette aiguë", de: "Hoher Einzelton", zh: "高音单铃", ja: "高めの単音ベル")
        case .atelierChime:
            return L.m(lang, en: "Warm soft chord", id: "Akor lembut hangat", nl: "Zacht akkoord", fr: "Accord doux", de: "Sanfter Akkord", zh: "柔和三和弦", ja: "柔らかな和音")
        case .systemDefault:
            return L.m(lang, en: "Standard iOS notification tone", id: "Nada notifikasi standar iOS", nl: "Standaard iOS-meldingstoon", fr: "Son standard iOS", de: "Standard-iOS-Ton", zh: "iOS 标准提示音", ja: "iOS標準の通知音")
        }
    }

    var soundFilename: String? {
        self == .systemDefault ? nil : "\(rawValue).\(fileExtension)"
    }

    var wavFilename: String? {
        soundFilename
    }

    var notificationSound: UNNotificationSound {
        notificationSound(for: nil)
    }

    func notificationSound(for prayer: PrayerKind?) -> UNNotificationSound {
        // Automatically pair Makkah Adhan with authentic Fajr Adhan at Subuh/Fajr!
        if self == .adhanMakkahHaram && prayer == .fajr {
            return UNNotificationSound(named: UNNotificationSoundName("adhan_fajr_haramain.caf"))
        }
        guard let soundFilename else { return .default }
        return UNNotificationSound(named: UNNotificationSoundName(soundFilename))
    }
}

// MARK: - Offline Local Prayer & Companion Notification Scheduler (Separated Tone A for Prayers vs Tone B for Reminders!)

@MainActor
final class QuranPrayerNotifier: NSObject, ObservableObject, UNUserNotificationCenterDelegate, AVAudioPlayerDelegate {
    static let shared = QuranPrayerNotifier()

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published private(set) var previewingTone: PrayerAlertSound? = nil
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
        #if targetEnvironment(simulator)
        if let scene = ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"], !scene.isEmpty {
            authorizationStatus = .authorized
            return
        }
        #endif
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    func requestPermission() async -> Bool {
        #if targetEnvironment(simulator)
        if let scene = ProcessInfo.processInfo.environment["QURAN_MOCKUP_SCENE"], !scene.isEmpty {
            authorizationStatus = .authorized
            return true
        }
        #endif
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

        let companionUNSound = (reminderSound ?? sound).notificationSound(for: nil)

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
                content.sound = sound.notificationSound(for: entry.kind)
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

    func togglePreview(_ tone: PrayerAlertSound) {
        if previewingTone == tone {
            stopPreview()
        } else {
            previewSound(tone)
        }
    }

    func stopPreview() {
        for cached in playerCache.values where cached.isPlaying {
            cached.stop()
        }
        previewingTone = nil
    }

    func previewSound(_ tone: PrayerAlertSound) {
        if tone == .systemDefault {
            stopPreview()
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
                let ext = tone.fileExtension
                let candidates: [URL?] = [
                    Bundle.main.url(forResource: tone.rawValue, withExtension: ext),
                    Bundle.main.url(forResource: tone.rawValue, withExtension: ext, subdirectory: "Sounds")
                ]
                guard let url = candidates.compactMap({ $0 }).first else {
                    previewingTone = nil
                    AudioServicesPlaySystemSound(1007)
                    return
                }
                let created = try AVAudioPlayer(contentsOf: url)
                created.delegate = self
                created.prepareToPlay()
                playerCache[tone] = created
                player = created
            }
            player.delegate = self
            player.volume = 0.90
            player.currentTime = 0
            player.play()
            previewingTone = tone
        } catch {
            previewingTone = nil
            AudioServicesPlaySystemSound(1007)
        }
    }

    func sendTestNotification(language: AppLanguage, sound: PrayerAlertSound) {
        Task {
            let center = UNUserNotificationCenter.current()
            var settings = await center.notificationSettings()
            if settings.authorizationStatus == .notDetermined {
                _ = await requestPermission()
                settings = await center.notificationSettings()
            }
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
                return
            }
            let content = UNMutableNotificationContent()
            content.title = L.m(
                language,
                en: "Al-Qur'an · Test Notification",
                id: "Al-Qur'an · Uji Notifikasi",
                nl: "Al-Qur'an · Testmelding",
                fr: "Al-Qur'an · Notification de test",
                de: "Al-Qur'an · Testmitteilung",
                zh: "古兰经 · 测试通知",
                ja: "クルアーン · テスト通知"
            )
            content.body = L.m(
                language,
                en: "Tone preview: \(sound.title(for: language))",
                id: "Pratinjau nada: \(sound.title(for: language))",
                nl: "Toonvoorbeeld: \(sound.title(for: language))",
                fr: "Aperçu du son : \(sound.title(for: language))",
                de: "Tonvorschau: \(sound.title(for: language))",
                zh: "提示音预览：\(sound.title(for: language))",
                ja: "通知音プレビュー：\(sound.title(for: language))"
            )
            content.sound = sound.notificationSound(for: nil)
            content.userInfo = ["kind": "prayer"]
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2.0, repeats: false)
            let req = UNNotificationRequest(identifier: "alquran.dev.test.\(UUID().uuidString)", content: content, trigger: trigger)
            try? await center.add(req)
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.previewingTone = nil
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
