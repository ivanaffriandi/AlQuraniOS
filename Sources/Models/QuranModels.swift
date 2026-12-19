import Foundation
import SwiftUI

// MARK: - Core Offline Quran JSON Models

struct QuranDatabase: Codable, Sendable {
    let version: Int
    let surahs: [Surah]
}

struct Surah: Codable, Identifiable, Equatable, Hashable, Sendable {
    let number: Int
    let name: String
    let arabicName: String
    let meaning: String
    let revelation: String
    let descriptionText: String
    let showHeaderBismillah: Bool
    let hasSajda: Bool
    let startPage: Int
    let startJuz: Int
    let ayahCount: Int
    let ayahs: [Ayah]

    var id: Int { number }

    var isMakkiyah: Bool {
        revelation.lowercased().hasPrefix("mak")
    }

    var shortMetaLine: String {
        "\(meaning) · \(ayahCount) ayat · \(revelation)"
    }

    enum CodingKeys: String, CodingKey {
        case number = "n"
        case name
        case arabicName = "arab"
        case meaning
        case revelation = "rev"
        case descriptionText = "desc"
        case showHeaderBismillah = "bismillah"
        case hasSajda = "sajda"
        case startPage
        case startJuz
        case ayahCount = "count"
        case ayahs
    }
}

struct Ayah: Codable, Identifiable, Equatable, Hashable, Sendable {
    let number: Int
    let globalNumber: Int
    let arabic: String
    let translation: String
    let transliteration: String
    let juz: Int
    let page: Int
    let hizbQuarter: Int
    let ruku: Int
    let manzil: Int
    let sajdaType: Int // 0 = none, 1 = recommended, 2 = obligatory

    var id: Int { globalNumber }
    var isSajda: Bool { sajdaType > 0 }
    var isObligatorySajda: Bool { sajdaType == 2 }

    var arabicDigits: String {
        Self.toArabicDigits(number)
    }

    var ornateMarker: String {
        "\u{FD3F}\(arabicDigits)\u{FD3E}"
    }

    static func toArabicDigits(_ value: Int) -> String {
        let map: [Character: Character] = [
            "0": "٠", "1": "١", "2": "٢", "3": "٣", "4": "٤",
            "5": "٥", "6": "٦", "7": "٧", "8": "٨", "9": "٩"
        ]
        return String(String(value).map { map[$0] ?? $0 })
    }

    enum CodingKeys: String, CodingKey {
        case number = "n"
        case globalNumber = "g"
        case arabic = "a"
        case translation = "t"
        case transliteration = "tr"
        case juz = "j"
        case page = "p"
        case hizbQuarter = "h"
        case ruku = "r"
        case manzil = "m"
        case sajdaType = "sj"
    }
}

// MARK: - Navigation & Grouped Structures

struct QuranJuzInfo: Identifiable, Equatable, Sendable {
    let juz: Int
    let startSurahNumber: Int
    let startSurahName: String
    let startSurahArabic: String
    let startAyahNumber: Int
    let startPage: Int
    let previewArabic: String
    let totalAyahs: Int

    var id: Int { juz }
}

struct MushafPageSegment: Identifiable, Equatable, Sendable {
    let id: String
    let surahNumber: Int
    let surahName: String
    let surahArabic: String
    let startsSurah: Bool
    let showBismillah: Bool
    let ayahs: [Ayah]
}

struct MushafPageData: Identifiable, Equatable, Sendable {
    let page: Int
    let juz: Int
    let hizb: Int
    let primarySurahName: String
    let primarySurahArabic: String
    let segments: [MushafPageSegment]

    var id: Int { page }
}

struct QuranSearchHit: Identifiable, Equatable, Sendable {
    let id: String
    let surahNumber: Int
    let surahName: String
    let surahArabic: String
    let ayahNumber: Int
    let arabic: String
    let translation: String
    let transliteration: String
    let page: Int
    let juz: Int
    let matchLabel: String
}

// MARK: - Persisted User State Models

struct QuranReadingPosition: Codable, Identifiable, Equatable, Sendable {
    let surahNumber: Int
    let ayahNumber: Int
    let page: Int
    let juz: Int
    let updatedAt: Date

    var id: String { "\(surahNumber):\(ayahNumber)" }
}

struct QuranBookmark: Codable, Identifiable, Equatable, Sendable {
    let id: String
    let surahNumber: Int
    let ayahNumber: Int
    let createdAt: Date
    var note: String

    init(surahNumber: Int, ayahNumber: Int, note: String = "", createdAt: Date = Date()) {
        self.id = "\(surahNumber):\(ayahNumber)"
        self.surahNumber = surahNumber
        self.ayahNumber = ayahNumber
        self.createdAt = createdAt
        self.note = note
    }
}

struct ReaderRoute: Identifiable, Hashable, Sendable {
    let id: String
    let surahNumber: Int
    let targetAyahNumber: Int?
    let initialPage: Int?
    let preferredMode: ReaderDisplayMode?

    init(
        surahNumber: Int,
        targetAyahNumber: Int? = nil,
        initialPage: Int? = nil,
        preferredMode: ReaderDisplayMode? = nil
    ) {
        self.surahNumber = surahNumber
        self.targetAyahNumber = targetAyahNumber
        self.initialPage = initialPage
        self.preferredMode = preferredMode
        self.id = "\(surahNumber)-\(targetAyahNumber ?? 0)-\(initialPage ?? 0)-\(preferredMode?.rawValue ?? "auto")"
    }
}

struct AyahActionTarget: Identifiable, Equatable, Sendable {
    let surah: Surah
    let ayah: Ayah
    var id: String { "\(surah.number):\(ayah.number)" }
}

// MARK: - Preferences & Enums

enum QuranTab: String, Hashable, Sendable {
    case read
    case search
    case bookmarks
    case settings
}

enum BrowseMode: String, CaseIterable, Identifiable, Sendable {
    case surah = "surah"
    case juz = "juz"
    case page = "halaman"

    var id: String { rawValue }
}

enum SurahFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "semua"
    case makkiyah = "makkiyah"
    case madaniyah = "madaniyah"
    case sajdah = "sajdah"

    var id: String { rawValue }
}

enum ReaderDisplayMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case ayahList
    case mushafPage

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ayahList: return "ayat"
        case .mushafPage: return "mushaf"
        }
    }
}

enum ArabicFontChoice: String, CaseIterable, Identifiable, Codable, Sendable {
    case amiriQuran
    case scheherazade
    case systemNaskh

    var id: String { rawValue }

    var title: String {
        switch self {
        case .amiriQuran: return "Amiri Quran"
        case .scheherazade: return "Scheherazade"
        case .systemNaskh: return "Naskh Sistem"
        }
    }

    var subtitle: String {
        switch self {
        case .amiriQuran: return "kaligrafi mushaf uthmani klasik"
        case .scheherazade: return "lembut, bulat, mudah dibaca lama"
        case .systemNaskh: return "font arab bawaan ios"
        }
    }

    func swiftUIFont(size: CGFloat) -> Font {
        switch self {
        case .amiriQuran:
            return .custom("AmiriQuran-Regular", size: size)
        case .scheherazade:
            return .custom("ScheherazadeNew-Regular", size: size)
        case .systemNaskh:
            return .system(size: size, weight: .regular, design: .serif)
        }
    }
}

enum QuranReciter: String, CaseIterable, Identifiable, Codable, Sendable {
    case alafasy
    case husary
    case minshawy
    case sudais
    case abdulBasit
    case ghamadi

    var id: String { rawValue }

    var name: String {
        switch self {
        case .alafasy: return "Mishary Al-Afasy"
        case .husary: return "Mahmud Al-Husari"
        case .minshawy: return "M. Siddiq Al-Minshawi"
        case .sudais: return "Abdurrahman As-Sudais"
        case .abdulBasit: return "Abdul Basit Murattal"
        case .ghamadi: return "Sa'ad Al-Ghamdi"
        }
    }

    var shortName: String {
        switch self {
        case .alafasy: return "Al-Afasy"
        case .husary: return "Al-Husari"
        case .minshawy: return "Al-Minshawi"
        case .sudais: return "As-Sudais"
        case .abdulBasit: return "Abdul Basit"
        case .ghamadi: return "Al-Ghamdi"
        }
    }

    var styleNote: String {
        switch self {
        case .alafasy: return "merdu & populer · 128 kbps"
        case .husary: return "tartil jernih belajar · 128 kbps"
        case .minshawy: return "syahdu & tenang · 128 kbps"
        case .sudais: return "imam masjidil haram · 192 kbps"
        case .abdulBasit: return "klasik berwibawa · 64 kbps"
        case .ghamadi: return "ringan hemat kuota · 40 kbps"
        }
    }

    var folderName: String {
        switch self {
        case .alafasy: return "Alafasy_128kbps"
        case .husary: return "Husary_128kbps"
        case .minshawy: return "Minshawy_Murattal_128kbps"
        case .sudais: return "Abdurrahmaan_As-Sudais_192kbps"
        case .abdulBasit: return "Abdul_Basit_Murattal_64kbps"
        case .ghamadi: return "Ghamadi_40kbps"
        }
    }

    func audioURL(surah: Int, ayah: Int) -> URL? {
        let code = String(format: "%03d%03d", surah, ayah)
        return URL(string: "https://everyayah.com/data/\(folderName)/\(code).mp3")
    }

    func cacheFileName(surah: Int, ayah: Int) -> String {
        String(format: "%03d%03d.mp3", surah, ayah)
    }
}

enum AudioRepeatMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case off
    case ayah
    case surah

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "mati"
        case .ayah: return "ulang ayat"
        case .surah: return "ulang surah"
        }
    }

    var next: AudioRepeatMode {
        switch self {
        case .off: return .ayah
        case .ayah: return .surah
        case .surah: return .off
        }
    }
}

enum SleepTimerOption: Int, CaseIterable, Identifiable, Sendable {
    case off = 0
    case fifteen = 15
    case thirty = 30
    case sixty = 60

    var id: Int { rawValue }

    var title: String {
        rawValue == 0 ? "mati" : "\(rawValue) mnt"
    }
}

// MARK: - Arabic Text Search Normalizer

enum QuranTextNormalizer {
    static func normalizeArabic(_ text: String) -> String {
        var result = ""
        result.reserveCapacity(text.count)
        for scalar in text.unicodeScalars {
            let v = scalar.value
            // Strip harakat, superscript alef, Quranic marks, tatweel, BOM
            if (v >= 0x0610 && v <= 0x061A)
                || (v >= 0x064B && v <= 0x065F)
                || v == 0x0670
                || v == 0x0640
                || (v >= 0x06D6 && v <= 0x06ED)
                || v == 0xFEFF {
                continue
            }
            switch v {
            case 0x0671, 0x0622, 0x0623, 0x0625:
                result.unicodeScalars.append(UnicodeScalar(0x0627)!)
            case 0x0649:
                result.unicodeScalars.append(UnicodeScalar(0x064A)!)
            case 0x0629:
                result.unicodeScalars.append(UnicodeScalar(0x0647)!)
            default:
                result.unicodeScalars.append(scalar)
            }
        }
        return result
    }

    static func normalizeLatin(_ text: String) -> String {
        text
            .lowercased()
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "’", with: "")
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "id_ID"))
    }
}
