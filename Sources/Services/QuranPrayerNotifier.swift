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

    // New Arabic Maqam & Islamic Acoustic Ringtones (.caf)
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
        case .maqamHijazOud, .maqamNahawand, .maqamSabaSuhoor, .andalusQanun, .rawdahNayDaf, .haramainTakbir,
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
            return L.m(lang, en: "Sheikh Ali Ahmad Mulla · Classic Makkah call", id: "Syaikh Ali Ahmad Mulla · Adzan khas Masjidil Haram", nl: "Sjeik Ali Ahmad Mulla · Klassieke Mekka-oproep", fr: "Cheikh Ali Ahmad Mulla · Appel classique de La Mecque", de: "Scheich Ali Ahmad Mulla · Klassischer Mekka-Ruf", zh: "谢赫阿里·穆拉 · 麦加禁寺经典宣礼", ja: "シェイク・アリ・アフマド・ムッラの伝統的アザーン")
        case .adhanMadinahNabawi:
            return L.m(lang, en: "Serene call from Al-Masjid an-Nabawi", id: "Gema adzan syahdu dari Masjid Nabawi", nl: "Rustige oproep uit de Moskee van de Profeet", fr: "Appel serein de la Mosquée du Prophète", de: "Ruhiger Ruf aus der Prophetenmoschee", zh: "先知寺祥和庄严的宣礼声", ja: "預言者のモスクの穏やかなアザーン")
        case .adhanAlAqsaQuds:
            return L.m(lang, en: "Reverent Levantine call from Al-Aqsa", id: "Adzan khidmat khas Baitul Maqdis", nl: "Eerbiedige oproep uit Al-Aqsa", fr: "Appel recueilli d’Al-Aqsa", de: "Würdevoller Ruf aus Al-Aqsa", zh: "圣城阿克萨庄重悠扬的宣礼", ja: "アル＝アクサーの荘厳なアザーン")
        case .adhanMisharyAlAfasy:
            return L.m(lang, en: "Melodious Kuwaiti call in crisp HQ", id: "Suara merdu khas Syaikh Mishary Al-Afasy", nl: "Melodieuze oproep van Mishary Al-Afasy", fr: "Appel mélodieux de Mishary Al-Afasy", de: "Melodischer Ruf von Mishary Al-Afasy", zh: "阿法西清澈动听的科威特风格宣礼", ja: "ミシャーリー・アル＝アファシーの美しいアザーン")
        case .adhanFajrHaramain:
            return L.m(lang, en: "Dawn call featuring As-Salatu Khayrun minan-Nawm", id: "Adzan Subuh Haramain penuh kekhusyukan", nl: "Ochtendoproep uit Haramain", fr: "Appel de l’aube des Deux Sanctuaires", de: "Morgenruf aus den Zwei Heiligen Stätten", zh: "两圣地清晨宣礼，含“礼拜胜于睡眠”", ja: "ハラマインの厳かなファジュル（暁）のアザーン")
        case .adhanEgyptAbdulBasit:
            return L.m(lang, en: "Timeless Egyptian maqam call", id: "Gaya adzan klasik Mesir yang ikonik", nl: "Tijdloze Egyptische maqam-oproep", fr: "Appel classique égyptien en maqam", de: "Zeitloser ägyptischer Maqam-Ruf", zh: "经典的埃及木卡姆宣礼声", ja: "時代を超えたエジプト・マカームのアザーン")
        case .adhanNasserAlQatami:
            return L.m(lang, en: "Deep, heartfelt Riyadh recitation style", id: "Lantunan adzan lembut & menyentuh hati", nl: "Warme, diepe oproep uit Riyad", fr: "Appel profond et sincère de Riyad", de: "Tiefer, herzlicher Ruf aus Riad", zh: "深沉动人的利雅得风格宣礼", ja: "心に響くリヤド風の落ち着いたアザーン")
        case .adhanTurkeyIstanbul:
            return L.m(lang, en: "Traditional Ottoman Saba/Hijaz style", id: "Nuansa klasik Utsmani khas Istanbul", nl: "Traditionele Ottomaanse stijl uit Istanbul", fr: "Style ottoman traditionnel d’Istanbul", de: "Traditioneller osmanischer Stil aus Istanbul", zh: "传统奥斯曼风格的伊斯坦布尔宣礼", ja: "伝統的なオスマン様式のイスタンブール・アザーン")
        case .adhanOmanMuscat:
            return L.m(lang, en: "Calm, gentle Arabian Gulf cadence", id: "Irama tenang & teduh khas Teluk Oman", nl: "Kalm en zacht ritme uit Oman", fr: "Cadence calme et douce d’Oman", de: "Ruhige, sanfte Kadenz aus Oman", zh: "舒缓宁静的阿曼湾风格宣礼", ja: "穏やかで優しいオマーンのアザーン")
        case .adhanIndonesiaNusantara:
            return L.m(lang, en: "Familiar warm Indonesian mosque call", id: "Nuansa adzan akrab masjid Nusantara", nl: "Bekende warme Indonesische oproep", fr: "Appel chaleureux des mosquées d’Indonésie", de: "Vertrauter, warmer Ruf aus Indonesien", zh: "亲切温暖的印尼清真寺宣礼风格", ja: "親しみやすく温かいインドネシアのアザーン")
        case .maqamHijazOud:
            return L.m(lang, en: "Warm plucked Arabian Oud over subtle drone", id: "Petikan hangat Oud Arab khas Maqam Hijaz", nl: "Warme Arabische Oed in Maqam Hijaz", fr: "Oud arabe chaleureux en Maqam Hijaz", de: "Warme arabische Oud in Maqam Hijaz", zh: "希贾兹调式温暖的乌德琴拨弦", ja: "温かなマカーム・ヒジャーズのウード演奏")
        case .maqamNahawand:
            return L.m(lang, en: "Classical Oud & breathy Nay courtyard motif", id: "Perpaduan Oud & Nay bernuansa Damaskus", nl: "Klassieke Oed & Nay-melodie", fr: "Motif Oud & flûte Nay de Damas", de: "Klassisches Oud- & Nay-Motiv", zh: "古典乌德琴与轻柔芦笛交织的庭院旋律", ja: "ウードとナイ笛が織りなす古典的な響き")
        case .maqamSabaSuhoor:
            return L.m(lang, en: "Reflective dawn Nay in Maqam Saba", id: "Alunan lembut Nay Subuh & sahur yang syahdu", nl: "Rustige ochtend-Nay in Maqam Saba", fr: "Flûte Nay méditative de l’aube", de: "Besinnliche Morgen-Nay in Maqam Saba", zh: "萨巴调式深邃舒缓的封斋晨笛", ja: "静謐なマカーム・サバーの暁のナイ笛")
        case .andalusQanun:
            return L.m(lang, en: "Double-course zither cascade in Maqam Kurd", id: "Alunan dawai Qanun klasik ala Andalusia", nl: "Glinsterende Qanoen-citer in Maqam Kurd", fr: "Cascade de cithare Qanûn andalouse", de: "Schimmernde Qanun-Zitherkaskade", zh: "双弦卡农琴如流水般的安达卢西亚琶音", ja: "優雅なアンダルシア風カーヌーンの響き")
        case .rawdahNayDaf:
            return L.m(lang, en: "Gentle reed flute with soft Daf frame pulse", id: "Paduan seruling Nay & tabuhan Daf lembut", nl: "Zachte rietfluit met subtiele Daf", fr: "Flûte Nay douce et pulsation de Daf", de: "Sanfte Rohrflöte mit weichem Daf-Puls", zh: "柔和芦笛搭配轻缓达夫手鼓", ja: "柔らかなナイ笛と控えめなダフの鼓動")
        case .haramainTakbir:
            return L.m(lang, en: "Acoustic chime phrase echoing the Takbir", id: "Nada akustik terinspirasi irama takbir", nl: "Akoestische klank geïnspireerd op Takbir", fr: "Carillon acoustique inspiré du Takbir", de: "Akustischer Klang im Takbir-Rhythmus", zh: "灵感源自大赞辞韵律的原声雅音", ja: "タクビールの韻律を着想とした響音")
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
