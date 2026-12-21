import Foundation
import SwiftUI
import UIKit
import ImageIO

// MARK: - App Language (Auto-Detected from Device Locale; Fallback: English)

enum AppLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case english = "en"
    case indonesian = "id"
    case dutch = "nl"
    case french = "fr"
    case german = "de"
    case chinese = "zh"
    case japanese = "ja"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english: return "English"
        case .indonesian: return "Bahasa Indonesia"
        case .dutch: return "Nederlands"
        case .french: return "Français"
        case .german: return "Deutsch"
        case .chinese: return "中文"
        case .japanese: return "日本語"
        }
    }

    var shortLabel: String {
        switch self {
        case .english: return "EN"
        case .indonesian: return "ID"
        case .dutch: return "NL"
        case .french: return "FR"
        case .german: return "DE"
        case .chinese: return "ZH"
        case .japanese: return "JA"
        }
    }

    var localeIdentifier: String {
        switch self {
        case .english: return "en_US"
        case .indonesian: return "id_ID"
        case .dutch: return "nl_NL"
        case .french: return "fr_FR"
        case .german: return "de_DE"
        case .chinese: return "zh_CN"
        case .japanese: return "ja_JP"
        }
    }

    var quranComLanguageCode: String { rawValue }

    var officialEditionName: String {
        switch self {
        case .english: return "Saheeh International"
        case .indonesian: return "Kementerian Agama RI"
        case .dutch: return "Sofian S. Siregar"
        case .french: return "Muhammad Hamidullah"
        case .german: return "Bubenheim & Elyas"
        case .chinese: return "马坚译本 (Ma Jian)"
        case .japanese: return "三田了一訳 (Ryoichi Mita)"
        }
    }

    /// Detects the user's primary iPhone device language; defaults to `.english` whenever the device language is outside the 7 supported languages.
    static var systemPreferred: AppLanguage {
        guard let primary = Locale.preferredLanguages.first?.lowercased(), !primary.isEmpty else {
            return .english
        }
        let prefix = primary
            .split(whereSeparator: { $0 == "-" || $0 == "_" })
            .first
            .map(String.init) ?? primary
        switch prefix {
        case "en": return .english
        case "id", "in": return .indonesian
        case "nl": return .dutch
        case "fr": return .french
        case "de": return .german
        case "zh": return .chinese
        case "ja": return .japanese
        default: return .english
        }
    }
}

// MARK: - Lock-Free Offline Multilingual Qur'an Corpus Lookup (NL · FR · DE · ZH · JA)

enum QuranMultilingualCorpus {
    private static let lock = NSLock()
    private static var ayahsByLanguage: [AppLanguage: [String]] = [:]
    private static var meaningsByLanguage: [AppLanguage: [String]] = [:]
    private static var surahStartGlobalOffset: [Int: Int] = [:]

    static func install(
        ayahs: [AppLanguage: [String]],
        meanings: [AppLanguage: [String]],
        surahOffsets: [Int: Int]
    ) {
        lock.lock()
        ayahsByLanguage = ayahs
        meaningsByLanguage = meanings
        surahStartGlobalOffset = surahOffsets
        lock.unlock()
    }

    static func ayahTranslation(globalNumber: Int, language: AppLanguage) -> String? {
        let idx = globalNumber - 1
        guard idx >= 0 else { return nil }
        lock.lock()
        let arr = ayahsByLanguage[language]
        lock.unlock()
        guard let arr, idx < arr.count else { return nil }
        let val = arr[idx]
        return val.isEmpty ? nil : val
    }

    static func ayahTranslation(surahNumber: Int, ayahNumber: Int, language: AppLanguage) -> String? {
        guard ayahNumber >= 1 else { return nil }
        lock.lock()
        let base = surahStartGlobalOffset[surahNumber]
        let arr = ayahsByLanguage[language]
        lock.unlock()
        guard let base, let arr else { return nil }
        let idx = (base - 1) + (ayahNumber - 1)
        guard idx >= 0 && idx < arr.count else { return nil }
        let val = arr[idx]
        return val.isEmpty ? nil : val
    }

    static func surahMeaning(surahNumber: Int, language: AppLanguage) -> String? {
        let idx = surahNumber - 1
        guard idx >= 0 else { return nil }
        lock.lock()
        let arr = meaningsByLanguage[language]
        lock.unlock()
        guard let arr, idx < arr.count else { return nil }
        let val = arr[idx]
        return val.isEmpty ? nil : val
    }
}

// MARK: - Core Offline Quran JSON Models (v2: Uthmani + EN Sahih + ID Kemenag + Transliteration)

struct QuranDatabase: Codable, Sendable {
    let version: Int
    let surahs: [Surah]
}

struct Surah: Codable, Identifiable, Equatable, Hashable, Sendable {
    let number: Int
    let name: String
    let arabicName: String
    let meaningID: String
    let meaningEN: String
    let revelation: String // "Makkiyah" or "Madaniyah"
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

    func meaning(for language: AppLanguage) -> String {
        switch language {
        case .english:
            return meaningEN.isEmpty ? meaningID : meaningEN
        case .indonesian:
            return meaningID.isEmpty ? meaningEN : meaningID
        case .dutch, .french, .german, .chinese, .japanese:
            return QuranMultilingualCorpus.surahMeaning(surahNumber: number, language: language)
                ?? (meaningEN.isEmpty ? meaningID : meaningEN)
        }
    }

    func displayTitle(for language: AppLanguage, translationOnly: Bool) -> String {
        translationOnly ? meaning(for: language) : name
    }

    func revelationLabel(for language: AppLanguage) -> String {
        switch language {
        case .english: return isMakkiyah ? "Meccan" : "Medinan"
        case .indonesian: return isMakkiyah ? "Makkiyah" : "Madaniyah"
        case .dutch: return isMakkiyah ? "Mekkaans" : "Medinensisch"
        case .french: return isMakkiyah ? "Mecquoise" : "Médinoise"
        case .german: return isMakkiyah ? "Mekkanisch" : "Medinensisch"
        case .chinese: return isMakkiyah ? "麦加启示" : "麦地那启示"
        case .japanese: return isMakkiyah ? "マッカ啓示" : "マディーナ啓示"
        }
    }

    func shortMetaLine(for language: AppLanguage) -> String {
        let verseWord = ayahCount == 1 ? L.verse(language).lowercased() : L.verses(language)
        return "\(meaning(for: language)) · \(ayahCount) \(verseWord) · \(revelationLabel(for: language))"
    }

    enum CodingKeys: String, CodingKey {
        case number = "n"
        case name
        case arabicName = "arab"
        case meaningID = "meaning"
        case meaningEN = "meaningEn"
        case revelation = "rev"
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
    let translationEN: String
    let translationID: String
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

    func translation(for language: AppLanguage) -> String {
        switch language {
        case .english:
            return translationEN.isEmpty ? translationID : translationEN
        case .indonesian:
            return translationID.isEmpty ? translationEN : translationID
        case .dutch, .french, .german, .chinese, .japanese:
            return QuranMultilingualCorpus.ayahTranslation(globalNumber: globalNumber, language: language)
                ?? (translationEN.isEmpty ? translationID : translationEN)
        }
    }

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
        case translationEN = "e"
        case translationID = "t"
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
    let globalNumber: Int
    let arabic: String
    let translationEN: String
    let translationID: String
    let transliteration: String
    let page: Int
    let juz: Int
    let matchLabel: String

    func translation(for language: AppLanguage) -> String {
        switch language {
        case .english: return translationEN
        case .indonesian: return translationID
        case .dutch, .french, .german, .chinese, .japanese:
            return QuranMultilingualCorpus.ayahTranslation(globalNumber: globalNumber, language: language) ?? translationEN
        }
    }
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

// MARK: - Editorial Verse Highlight Colors & Reflection Tags

enum VerseHighlightColor: String, CaseIterable, Identifiable, Codable, Sendable {
    case none
    case sage
    case amber
    case sky
    case rose
    case lavender

    var id: String { rawValue }

    var swatchColor: Color {
        switch self {
        case .none: return Color.clear
        case .sage: return Color(red: 0.34, green: 0.66, blue: 0.48)
        case .amber: return Color(red: 0.87, green: 0.64, blue: 0.24)
        case .sky: return Color(red: 0.35, green: 0.59, blue: 0.84)
        case .rose: return Color(red: 0.82, green: 0.45, blue: 0.56)
        case .lavender: return Color(red: 0.58, green: 0.49, blue: 0.84)
        }
    }

    func washColor(isDark: Bool) -> Color {
        switch self {
        case .none:
            return Color.clear
        case .amber:
            return isDark
                ? Color(red: 0.96, green: 0.70, blue: 0.22).opacity(0.34)
                : Color(red: 0.94, green: 0.68, blue: 0.16).opacity(0.28)
        case .sage:
            return isDark
                ? Color(red: 0.32, green: 0.78, blue: 0.52).opacity(0.33)
                : Color(red: 0.26, green: 0.68, blue: 0.44).opacity(0.25)
        case .sky:
            return isDark
                ? Color(red: 0.34, green: 0.68, blue: 0.98).opacity(0.34)
                : Color(red: 0.26, green: 0.58, blue: 0.90).opacity(0.25)
        case .rose:
            return isDark
                ? Color(red: 0.94, green: 0.46, blue: 0.60).opacity(0.33)
                : Color(red: 0.88, green: 0.38, blue: 0.52).opacity(0.24)
        case .lavender:
            return isDark
                ? Color(red: 0.66, green: 0.54, blue: 0.96).opacity(0.34)
                : Color(red: 0.56, green: 0.44, blue: 0.88).opacity(0.25)
        }
    }

    func underlineUIColor(isDark: Bool) -> UIColor {
        switch self {
        case .none:
            return .clear
        case .amber:
            return UIColor(red: 0.88, green: 0.60, blue: 0.14, alpha: isDark ? 0.82 : 0.72)
        case .sage:
            return UIColor(red: 0.24, green: 0.66, blue: 0.42, alpha: isDark ? 0.82 : 0.70)
        case .sky:
            return UIColor(red: 0.26, green: 0.58, blue: 0.88, alpha: isDark ? 0.82 : 0.70)
        case .rose:
            return UIColor(red: 0.84, green: 0.38, blue: 0.52, alpha: isDark ? 0.82 : 0.70)
        case .lavender:
            return UIColor(red: 0.56, green: 0.44, blue: 0.86, alpha: isDark ? 0.82 : 0.70)
        }
    }

    /// Full stationery page background color for Journal editor & Journal card previews.
    func journalPageColor(isDark: Bool, fallback: Color) -> Color {
        switch self {
        case .none:
            return fallback
        case .amber:
            return isDark
                ? Color(red: 0.172, green: 0.142, blue: 0.092)
                : Color(red: 0.988, green: 0.958, blue: 0.892)
        case .sage:
            return isDark
                ? Color(red: 0.100, green: 0.156, blue: 0.122)
                : Color(red: 0.924, green: 0.965, blue: 0.932)
        case .sky:
            return isDark
                ? Color(red: 0.095, green: 0.138, blue: 0.186)
                : Color(red: 0.920, green: 0.955, blue: 0.990)
        case .rose:
            return isDark
                ? Color(red: 0.176, green: 0.108, blue: 0.134)
                : Color(red: 0.988, green: 0.934, blue: 0.948)
        case .lavender:
            return isDark
                ? Color(red: 0.136, green: 0.116, blue: 0.188)
                : Color(red: 0.945, green: 0.934, blue: 0.990)
        }
    }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.none, .indonesian): return "Tanpa"
        case (.none, .dutch): return "Geen"
        case (.none, .french): return "Aucun"
        case (.none, .german): return "Keine"
        case (.none, .chinese): return "无"
        case (.none, .japanese): return "なし"
        case (.none, _): return "None"

        case (.sage, .indonesian): return "Hijau"
        case (.sage, .dutch): return "Salie"
        case (.sage, .french): return "Sauge"
        case (.sage, .german): return "Salbei"
        case (.sage, .chinese): return "青绿"
        case (.sage, .japanese): return "セージ"
        case (.sage, _): return "Sage"

        case (.amber, .indonesian): return "Emas"
        case (.amber, .dutch): return "Amber"
        case (.amber, .french): return "Ambre"
        case (.amber, .german): return "Bernstein"
        case (.amber, .chinese): return "琥珀"
        case (.amber, .japanese): return "アンバー"
        case (.amber, _): return "Amber"

        case (.sky, .indonesian): return "Biru"
        case (.sky, .dutch): return "Hemelsblauw"
        case (.sky, .french): return "Azur"
        case (.sky, .german): return "Himmelblau"
        case (.sky, .chinese): return "天蓝"
        case (.sky, .japanese): return "スカイ"
        case (.sky, _): return "Sky"

        case (.rose, .indonesian): return "Mawar"
        case (.rose, .dutch): return "Roos"
        case (.rose, .french): return "Rose"
        case (.rose, .german): return "Rosé"
        case (.rose, .chinese): return "玫瑰"
        case (.rose, .japanese): return "ローズ"
        case (.rose, _): return "Rose"

        case (.lavender, .indonesian): return "Ungu"
        case (.lavender, .dutch): return "Lavendel"
        case (.lavender, .french): return "Lavande"
        case (.lavender, .german): return "Lavendel"
        case (.lavender, .chinese): return "薰衣草"
        case (.lavender, .japanese): return "ラベンダー"
        case (.lavender, _): return "Lavender"
        }
    }
}

enum ReflectionTag: String, CaseIterable, Identifiable, Sendable {
    case gratitude
    case patience
    case prayer
    case guidance
    case mercy
    case family

    var id: String { rawValue }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.gratitude, .indonesian): return "Syukur"
        case (.gratitude, .dutch): return "Dankbaarheid"
        case (.gratitude, .french): return "Gratitude"
        case (.gratitude, .german): return "Dankbarkeit"
        case (.gratitude, .chinese): return "感恩"
        case (.gratitude, .japanese): return "感謝"
        case (.gratitude, _): return "Gratitude"

        case (.patience, .indonesian): return "Sabar"
        case (.patience, .dutch): return "Geduld"
        case (.patience, .french): return "Patience"
        case (.patience, .german): return "Geduld"
        case (.patience, .chinese): return "忍耐"
        case (.patience, .japanese): return "忍耐"
        case (.patience, _): return "Patience"

        case (.prayer, .indonesian): return "Doa"
        case (.prayer, .dutch): return "Gebed"
        case (.prayer, .french): return "Invocation"
        case (.prayer, .german): return "Bittgebet"
        case (.prayer, .chinese): return "祈祷"
        case (.prayer, .japanese): return "祈り"
        case (.prayer, _): return "Prayer"

        case (.guidance, .indonesian): return "Petunjuk"
        case (.guidance, .dutch): return "Leiding"
        case (.guidance, .french): return "Guidée"
        case (.guidance, .german): return "Rechtleitung"
        case (.guidance, .chinese): return "引导"
        case (.guidance, .japanese): return "導き"
        case (.guidance, _): return "Guidance"

        case (.mercy, .indonesian): return "Rahmat"
        case (.mercy, .dutch): return "Genade"
        case (.mercy, .french): return "Miséricorde"
        case (.mercy, .german): return "Barmherzigkeit"
        case (.mercy, .chinese): return "慈悯"
        case (.mercy, .japanese): return "慈悲"
        case (.mercy, _): return "Mercy"

        case (.family, .indonesian): return "Keluarga"
        case (.family, .dutch): return "Familie"
        case (.family, .french): return "Famille"
        case (.family, .german): return "Familie"
        case (.family, .chinese): return "家庭"
        case (.family, .japanese): return "家族"
        case (.family, _): return "Family"
        }
    }
}

struct QuotedVerse: Codable, Identifiable, Equatable, Hashable, Sendable {
    let surahNumber: Int
    let ayahNumber: Int
    let endAyahNumber: Int?
    let surahName: String
    let arabic: String
    let translationEN: String
    let translationID: String
    let page: Int
    let juz: Int

    var resolvedEndAyah: Int {
        max(ayahNumber, endAyahNumber ?? ayahNumber)
    }

    var isRange: Bool {
        resolvedEndAyah > ayahNumber
    }

    var verseCount: Int {
        max(1, resolvedEndAyah - ayahNumber + 1)
    }

    var verseRangeLabel: String {
        isRange ? "\(ayahNumber)–\(resolvedEndAyah)" : "\(ayahNumber)"
    }

    var referenceBadge: String {
        "\(surahNumber):\(verseRangeLabel)"
    }

    var id: String { referenceBadge }

    func translation(for language: AppLanguage) -> String {
        switch language {
        case .english:
            return translationEN.isEmpty ? translationID : translationEN
        case .indonesian:
            return translationID.isEmpty ? translationEN : translationID
        case .dutch, .french, .german, .chinese, .japanese:
            if !isRange {
                if let hit = QuranMultilingualCorpus.ayahTranslation(surahNumber: surahNumber, ayahNumber: ayahNumber, language: language) {
                    return hit
                }
            } else {
                let parts = (ayahNumber...resolvedEndAyah).compactMap { aNum -> String? in
                    guard let txt = QuranMultilingualCorpus.ayahTranslation(surahNumber: surahNumber, ayahNumber: aNum, language: language) else {
                        return nil
                    }
                    return "(\(aNum)) \(txt)"
                }
                if !parts.isEmpty {
                    return parts.joined(separator: " ")
                }
            }
            return translationEN.isEmpty ? translationID : translationEN
        }
    }

    init(surah: Surah, ayah: Ayah) {
        self.surahNumber = surah.number
        self.ayahNumber = ayah.number
        self.endAyahNumber = nil
        self.surahName = surah.name
        self.arabic = ayah.arabic
        self.translationEN = ayah.translationEN
        self.translationID = ayah.translationID
        self.page = ayah.page
        self.juz = ayah.juz
    }

    init(surah: Surah, startAyah: Int, endAyah: Int) {
        let lo = max(1, min(startAyah, endAyah))
        let hi = min(surah.ayahCount, max(startAyah, endAyah))
        let slice = surah.ayahs.filter { $0.number >= lo && $0.number <= hi }
        let first = slice.first ?? surah.ayahs.first

        self.surahNumber = surah.number
        self.ayahNumber = first?.number ?? lo
        self.endAyahNumber = (hi > lo) ? hi : nil
        self.surahName = surah.name
        self.page = first?.page ?? surah.startPage
        self.juz = first?.juz ?? surah.startJuz

        if slice.count <= 1, let single = first {
            self.arabic = single.arabic
            self.translationEN = single.translationEN
            self.translationID = single.translationID
        } else {
            self.arabic = slice.map { a in
                "\(a.arabic) ﴿\(Self.arabicIndic(a.number))﴾"
            }.joined(separator: " ")
            self.translationEN = slice.map { a in
                "(\(a.number)) \(a.translationEN)"
            }.joined(separator: " ")
            self.translationID = slice.map { a in
                "(\(a.number)) \(a.translationID)"
            }.joined(separator: " ")
        }
    }

    enum CodingKeys: String, CodingKey {
        case surahNumber, ayahNumber, endAyahNumber, surahName, arabic, translationEN, translationID, page, juz
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.surahNumber = try c.decode(Int.self, forKey: .surahNumber)
        self.ayahNumber = try c.decode(Int.self, forKey: .ayahNumber)
        self.endAyahNumber = try? c.decodeIfPresent(Int.self, forKey: .endAyahNumber)
        self.surahName = try c.decode(String.self, forKey: .surahName)
        self.arabic = try c.decode(String.self, forKey: .arabic)
        self.translationEN = (try? c.decode(String.self, forKey: .translationEN)) ?? ""
        self.translationID = (try? c.decode(String.self, forKey: .translationID)) ?? ""
        self.page = (try? c.decode(Int.self, forKey: .page)) ?? 1
        self.juz = (try? c.decode(Int.self, forKey: .juz)) ?? 1
    }

    private static func arabicIndic(_ number: Int) -> String {
        let digits: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
        return String(number).map { ch -> Character in
            if let v = ch.wholeNumberValue, v >= 0 && v <= 9 { return digits[v] }
            return ch
        }.reduce(into: "") { $0.append($1) }
    }
}

struct JournalTodoItem: Codable, Identifiable, Equatable, Hashable, Sendable {
    let id: UUID
    var text: String
    var isCompleted: Bool

    init(id: UUID = UUID(), text: String = "", isCompleted: Bool = false) {
        self.id = id
        self.text = text
        self.isCompleted = isCompleted
    }
}

enum JournalContentBlock: Codable, Identifiable, Equatable, Sendable {
    case text(id: UUID, plainText: String, rtfBase64: String?)
    case checklist(id: UUID, items: [JournalTodoItem])
    case quote(id: UUID, verse: QuotedVerse)
    case photo(id: UUID, fileName: String, caption: String?)

    var id: UUID {
        switch self {
        case .text(let id, _, _): return id
        case .checklist(let id, _): return id
        case .quote(let id, _): return id
        case .photo(let id, _, _): return id
        }
    }

    var isText: Bool {
        if case .text = self { return true }
        return false
    }

    var plainTextValue: String {
        if case .text(_, let value, _) = self { return value }
        return ""
    }

    var isEmptyText: Bool {
        if case .text(_, let value, _) = self {
            return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return false
    }
}

enum JournalPhotoStorage {
    private static let imageCache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 48
        return c
    }()

    private static let thumbCache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 120
        return c
    }()

    static var directoryURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("JournalPhotos", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func saveJPEG(_ image: UIImage) -> String? {
        let maxSide: CGFloat = 1440
        let size = image.size
        let ratio = min(1.0, maxSide / max(size.width, size.height, 1))
        let target = CGSize(width: size.width * ratio, height: size.height * ratio)
        let scaled = UIGraphicsImageRenderer(size: target).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        guard let data = scaled.jpegData(compressionQuality: 0.78) else { return nil }
        let name = "\(UUID().uuidString).jpg"
        let url = directoryURL.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            imageCache.setObject(scaled, forKey: name as NSString)
            return name
        } catch {
            return nil
        }
    }

    static func loadImage(named fileName: String) -> UIImage? {
        let key = fileName as NSString
        if let cached = imageCache.object(forKey: key) { return cached }
        let url = directoryURL.appendingPathComponent(fileName)
        guard let loaded = UIImage(contentsOfFile: url.path) else { return nil }
        imageCache.setObject(loaded, forKey: key)
        return loaded
    }

    /// Ultra-fast ImageIO downsampled thumbnail (avoids decoding 1440px JPEG during Notes list scrolling!).
    static func loadThumbnail(named fileName: String, maxPixelSize: Int = 200) -> UIImage? {
        let cacheKey = "\(fileName)-\(maxPixelSize)" as NSString
        if let cached = thumbCache.object(forKey: cacheKey) { return cached }
        let url = directoryURL.appendingPathComponent(fileName)
        let srcOpts = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let src = CGImageSourceCreateWithURL(url as CFURL, srcOpts) else {
            return loadImage(named: fileName)
        }
        let thumbOpts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, thumbOpts as CFDictionary) else {
            return loadImage(named: fileName)
        }
        let thumb = UIImage(cgImage: cg)
        thumbCache.setObject(thumb, forKey: cacheKey)
        return thumb
    }

    static func delete(named fileName: String) {
        imageCache.removeObject(forKey: fileName as NSString)
        thumbCache.removeObject(forKey: "\(fileName)-200" as NSString)
        let url = directoryURL.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: url)
    }
}

enum JournalPaperStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case plain
    case lined
    case grid
    case dotted

    var id: String { rawValue }

    var systemIcon: String {
        switch self {
        case .plain: return "doc"
        case .lined: return "line.3.horizontal"
        case .grid: return "squareshape.split.3x3"
        case .dotted: return "circle.grid.3x3"
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.plain, .indonesian): return "Polos"
        case (.plain, .dutch): return "Blanco"
        case (.plain, .french): return "Uni"
        case (.plain, .german): return "Blanko"
        case (.plain, .chinese): return "空白"
        case (.plain, .japanese): return "無地"
        case (.plain, _): return "Plain"

        case (.lined, .indonesian): return "Bergaris"
        case (.lined, .dutch): return "Gelijnd"
        case (.lined, .french): return "Ligné"
        case (.lined, .german): return "Liniert"
        case (.lined, .chinese): return "横线"
        case (.lined, .japanese): return "罫線"
        case (.lined, _): return "Lined"

        case (.grid, .indonesian): return "Kotak Grid"
        case (.grid, .dutch): return "Raster"
        case (.grid, .french): return "Quadrillé"
        case (.grid, .german): return "Kariert"
        case (.grid, .chinese): return "方格"
        case (.grid, .japanese): return "方眼"
        case (.grid, _): return "Grid"

        case (.dotted, .indonesian): return "Titik"
        case (.dotted, .dutch): return "Stippels"
        case (.dotted, .french): return "Pointillé"
        case (.dotted, .german): return "Punktiert"
        case (.dotted, .chinese): return "点阵"
        case (.dotted, .japanese): return "ドット"
        case (.dotted, _): return "Dotted"
        }
    }
}

enum DailyJournalMood: String, CaseIterable, Identifiable, Codable, Sendable {
    case peaceful
    case grateful
    case hopeful
    case reflective
    case tired
    case heavy

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.peaceful, .indonesian): return "Tenang"
        case (.peaceful, .dutch): return "Vredig"
        case (.peaceful, .french): return "Apaisé"
        case (.peaceful, .german): return "Friedlich"
        case (.peaceful, .chinese): return "平静"
        case (.peaceful, .japanese): return "穏やか"
        case (.peaceful, _): return "Peaceful"

        case (.grateful, .indonesian): return "Bersyukur"
        case (.grateful, .dutch): return "Dankbaar"
        case (.grateful, .french): return "Reconnaissant"
        case (.grateful, .german): return "Dankbar"
        case (.grateful, .chinese): return "感恩"
        case (.grateful, .japanese): return "感謝"
        case (.grateful, _): return "Grateful"

        case (.hopeful, .indonesian): return "Penuh Harap"
        case (.hopeful, .dutch): return "Hoopvol"
        case (.hopeful, .french): return "Espoir"
        case (.hopeful, .german): return "Hoffnungsvoll"
        case (.hopeful, .chinese): return "希望"
        case (.hopeful, .japanese): return "希望"
        case (.hopeful, _): return "Hopeful"

        case (.reflective, .indonesian): return "Merenung"
        case (.reflective, .dutch): return "Reflectief"
        case (.reflective, .french): return "Méditatif"
        case (.reflective, .german): return "Nachdenklich"
        case (.reflective, .chinese): return "沉思"
        case (.reflective, .japanese): return "内省"
        case (.reflective, _): return "Reflective"

        case (.tired, .indonesian): return "Lelah"
        case (.tired, .dutch): return "Vermoeid"
        case (.tired, .french): return "Fatigué"
        case (.tired, .german): return "Erschöpft"
        case (.tired, .chinese): return "疲惫"
        case (.tired, .japanese): return "疲れ"
        case (.tired, _): return "Tired"

        case (.heavy, .indonesian): return "Berat"
        case (.heavy, .dutch): return "Zwaar"
        case (.heavy, .french): return "Lourd"
        case (.heavy, .german): return "Schwer"
        case (.heavy, .chinese): return "沉重"
        case (.heavy, .japanese): return "重い"
        case (.heavy, _): return "Heavy"
        }
    }

    var systemIcon: String {
        switch self {
        case .peaceful: return "leaf"
        case .grateful: return "heart"
        case .hopeful: return "sun.horizon"
        case .reflective: return "moon"
        case .tired: return "cloud"
        case .heavy: return "cloud.rain"
        }
    }

    var tintColor: Color {
        switch self {
        case .peaceful: return Color(red: 0.20, green: 0.68, blue: 0.52)
        case .grateful: return Color(red: 0.88, green: 0.62, blue: 0.22)
        case .hopeful: return Color(red: 0.24, green: 0.56, blue: 0.86)
        case .reflective: return Color(red: 0.46, green: 0.46, blue: 0.82)
        case .tired: return Color(red: 0.50, green: 0.57, blue: 0.66)
        case .heavy: return Color(red: 0.76, green: 0.38, blue: 0.52)
        }
    }
}

struct QuranJournalNote: Codable, Identifiable, Equatable, Sendable {
    let id: UUID
    var title: String
    var body: String
    var tags: [String]
    var tint: VerseHighlightColor
    var paperStyle: JournalPaperStyle
    var quotedVerses: [QuotedVerse]
    var blocks: [JournalContentBlock]
    var isPinned: Bool
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String = "",
        body: String = "",
        tags: [String] = [],
        tint: VerseHighlightColor = .none,
        paperStyle: JournalPaperStyle = .plain,
        quotedVerses: [QuotedVerse] = [],
        blocks: [JournalContentBlock]? = nil,
        isPinned: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.tags = tags
        self.tint = tint
        self.paperStyle = paperStyle
        self.quotedVerses = quotedVerses
        self.blocks = blocks ?? Self.buildInitialBlocks(body: body, quotes: quotedVerses)
        self.isPinned = isPinned
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    static func buildInitialBlocks(body: String, quotes: [QuotedVerse]) -> [JournalContentBlock] {
        var result: [JournalContentBlock] = [.text(id: UUID(), plainText: body, rtfBase64: nil)]
        for q in quotes {
            result.append(.quote(id: UUID(), verse: q))
        }
        if !quotes.isEmpty {
            result.append(.text(id: UUID(), plainText: "", rtfBase64: nil))
        }
        return result
    }

    /// Synchronizes legacy summary fields (`body`, `quotedVerses`) from ordered `blocks`.
    mutating func syncDerivedFields() {
        var textParts: [String] = []
        var quotes: [QuotedVerse] = []
        for b in blocks {
            switch b {
            case .text(_, let t, _):
                let trimmed = t.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { textParts.append(trimmed) }
            case .checklist(_, let items):
                for item in items {
                    let clean = item.text.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !clean.isEmpty {
                        textParts.append("\(item.isCompleted ? "✓" : "○") \(clean)")
                    }
                }
            case .quote(_, let v):
                quotes.append(v)
            case .photo(_, _, let caption):
                if let cap = caption?.trimmingCharacters(in: .whitespacesAndNewlines), !cap.isEmpty {
                    textParts.append(cap)
                }
            }
        }
        self.body = textParts.joined(separator: "\n")
        self.quotedVerses = quotes
    }

    var allTodoItems: [JournalTodoItem] {
        blocks.flatMap { block -> [JournalTodoItem] in
            if case .checklist(_, let items) = block {
                return items.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            }
            return []
        }
    }

    var photoFileNames: [String] {
        blocks.compactMap {
            if case .photo(_, let name, _) = $0 { return name }
            return nil
        }
    }

    var hasPhotos: Bool {
        !photoFileNames.isEmpty
    }

    var isMeaningful: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !quotedVerses.isEmpty
            || blocks.contains(where: { block in
                switch block {
                case .text(_, let t, _): return !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                case .checklist(_, let items):
                    return items.contains { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                case .quote, .photo: return true
                }
            })
    }

    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let firstLine = body
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first(where: { !$0.isEmpty })
        if let firstLine, !firstLine.isEmpty { return firstLine }
        if let firstQuote = quotedVerses.first {
            return "\(firstQuote.surahName) · \(firstQuote.referenceBadge)"
        }
        if hasPhotos { return "Photo Note" }
        return "Untitled Note"
    }

    enum CodingKeys: String, CodingKey {
        case id, title, body, tags, tint, paperStyle, quotedVerses, blocks, isPinned, createdAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        self.title = (try? c.decode(String.self, forKey: .title)) ?? ""
        let decodedBody = (try? c.decode(String.self, forKey: .body)) ?? ""
        self.body = decodedBody
        self.tags = (try? c.decode([String].self, forKey: .tags)) ?? []
        self.tint = (try? c.decode(VerseHighlightColor.self, forKey: .tint)) ?? .none
        self.paperStyle = (try? c.decode(JournalPaperStyle.self, forKey: .paperStyle)) ?? .plain
        let decodedQuotes = (try? c.decode([QuotedVerse].self, forKey: .quotedVerses)) ?? []
        self.quotedVerses = decodedQuotes
        if let savedBlocks = try? c.decode([JournalContentBlock].self, forKey: .blocks), !savedBlocks.isEmpty {
            self.blocks = savedBlocks
        } else {
            self.blocks = Self.buildInitialBlocks(body: decodedBody, quotes: decodedQuotes)
        }
        self.isPinned = (try? c.decode(Bool.self, forKey: .isPinned)) ?? false
        let now = Date()
        self.createdAt = (try? c.decode(Date.self, forKey: .createdAt)) ?? now
        self.updatedAt = (try? c.decode(Date.self, forKey: .updatedAt)) ?? self.createdAt
    }
}

struct QuranBookmark: Codable, Identifiable, Equatable, Sendable {
    let id: String
    let surahNumber: Int
    let ayahNumber: Int
    let createdAt: Date
    var updatedAt: Date
    var note: String
    var highlight: VerseHighlightColor
    var tags: [String]
    var isBookmarked: Bool
    var isPinned: Bool

    init(
        surahNumber: Int,
        ayahNumber: Int,
        note: String = "",
        highlight: VerseHighlightColor = .none,
        tags: [String] = [],
        isBookmarked: Bool = true,
        isPinned: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = "\(surahNumber):\(ayahNumber)"
        self.surahNumber = surahNumber
        self.ayahNumber = ayahNumber
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.note = note
        self.highlight = highlight
        self.tags = tags
        self.isBookmarked = isBookmarked
        self.isPinned = isPinned
    }

    var hasNote: Bool {
        !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var hasHighlight: Bool {
        highlight != .none
    }

    var hasAnyContent: Bool {
        isBookmarked || hasNote || hasHighlight
    }

    enum CodingKeys: String, CodingKey {
        case id, surahNumber, ayahNumber, createdAt, updatedAt, note, highlight, tags, isBookmarked, isPinned
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let s = try c.decode(Int.self, forKey: .surahNumber)
        let a = try c.decode(Int.self, forKey: .ayahNumber)
        self.id = (try? c.decode(String.self, forKey: .id)) ?? "\(s):\(a)"
        self.surahNumber = s
        self.ayahNumber = a
        let created = (try? c.decode(Date.self, forKey: .createdAt)) ?? Date()
        self.createdAt = created
        self.updatedAt = (try? c.decode(Date.self, forKey: .updatedAt)) ?? created
        self.note = (try? c.decode(String.self, forKey: .note)) ?? ""
        self.highlight = (try? c.decode(VerseHighlightColor.self, forKey: .highlight)) ?? .none
        self.tags = (try? c.decode([String].self, forKey: .tags)) ?? []
        self.isBookmarked = (try? c.decode(Bool.self, forKey: .isBookmarked)) ?? true
        self.isPinned = (try? c.decode(Bool.self, forKey: .isPinned)) ?? false
    }
}

// MARK: - Freeform Character/Phrase Highlight Model (Arabic or Translation + Note)

enum HighlightTextLayer: String, Codable, Equatable, Hashable, Sendable {
    case arabic
    case translationEN
    case translationID
    case translationNL
    case translationFR
    case translationDE
    case translationZH
    case translationJA

    var isArabic: Bool { self == .arabic }

    static func translation(for language: AppLanguage) -> HighlightTextLayer {
        switch language {
        case .english: return .translationEN
        case .indonesian: return .translationID
        case .dutch: return .translationNL
        case .french: return .translationFR
        case .german: return .translationDE
        case .chinese: return .translationZH
        case .japanese: return .translationJA
        }
    }

    func badgeTitle(for uiLanguage: AppLanguage) -> String {
        switch self {
        case .arabic: return L.matchArabic(uiLanguage)
        case .translationEN: return uiLanguage == .english ? L.translationLabel(uiLanguage) : "EN"
        case .translationID: return uiLanguage == .indonesian ? L.translationLabel(uiLanguage) : "ID"
        case .translationNL: return uiLanguage == .dutch ? L.translationLabel(uiLanguage) : "NL"
        case .translationFR: return uiLanguage == .french ? L.translationLabel(uiLanguage) : "FR"
        case .translationDE: return uiLanguage == .german ? L.translationLabel(uiLanguage) : "DE"
        case .translationZH: return uiLanguage == .chinese ? L.translationLabel(uiLanguage) : "中文"
        case .translationJA: return uiLanguage == .japanese ? L.translationLabel(uiLanguage) : "日本語"
        }
    }
}

struct QuranTextHighlight: Codable, Identifiable, Equatable, Sendable {
    var id: UUID
    var surahNumber: Int
    var ayahNumber: Int
    var endAyahNumber: Int
    var layer: HighlightTextLayer
    var startUTF16Offset: Int
    var endUTF16Offset: Int
    var selectedText: String
    var color: VerseHighlightColor
    var note: String
    var isPinned: Bool
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        surahNumber: Int,
        ayahNumber: Int,
        endAyahNumber: Int? = nil,
        layer: HighlightTextLayer,
        startUTF16Offset: Int,
        endUTF16Offset: Int,
        selectedText: String,
        color: VerseHighlightColor = .amber,
        note: String = "",
        isPinned: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.surahNumber = surahNumber
        self.ayahNumber = ayahNumber
        self.endAyahNumber = max(ayahNumber, endAyahNumber ?? ayahNumber)
        self.layer = layer
        self.startUTF16Offset = max(0, startUTF16Offset)
        self.endUTF16Offset = max(self.startUTF16Offset, endUTF16Offset)
        self.selectedText = selectedText
        self.color = color
        self.note = note
        self.isPinned = isPinned
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var hasNote: Bool {
        !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var isRange: Bool {
        endAyahNumber > ayahNumber
    }

    var referenceBadge: String {
        isRange ? "\(surahNumber):\(ayahNumber)–\(endAyahNumber)" : "\(surahNumber):\(ayahNumber)"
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

struct InReaderJumpRequest: Equatable, Sendable {
    let id: UUID
    let surahNumber: Int
    let ayahNumber: Int
    let preferredMode: ReaderDisplayMode?

    init(surahNumber: Int, ayahNumber: Int, preferredMode: ReaderDisplayMode? = nil) {
        self.id = UUID()
        self.surahNumber = surahNumber
        self.ayahNumber = ayahNumber
        self.preferredMode = preferredMode
    }
}

enum SmartQuranJumpTarget: Equatable, Sendable {
    case ayah(surah: Surah, ayah: Ayah, endAyah: Int?, label: String?)
    case surah(Surah)
    case juz(QuranJuzInfo)
}

struct SurahContextRoute: Hashable, Identifiable, Sendable {
    let surahNumber: Int
    let isTranslationOnly: Bool
    var id: String { "\(surahNumber)-\(isTranslationOnly ? "tr" : "ar")" }
}

enum HomeRoute: Hashable, Identifiable, Sendable {
    case reader(ReaderRoute)
    case surahContext(SurahContextRoute)
    case prayerTimes
    case fastingAndQadha
    case adhkarDua

    var id: String {
        switch self {
        case .reader(let r): return "reader-\(r.id)"
        case .surahContext(let c): return "surah-context-\(c.id)"
        case .prayerTimes: return "prayer-times-page"
        case .fastingAndQadha: return "fasting-qadha-page"
        case .adhkarDua: return "adhkar-dua-page"
        }
    }
}

// MARK: - Hifz / Muraja'ah Memorization Blur Mode

enum HifzBlurMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case off
    case arabicOnly
    case translationOnly
    case both

    var id: String { rawValue }

    var isActive: Bool { self != .off }

    var blursArabic: Bool {
        self == .arabicOnly || self == .both
    }

    var blursTranslation: Bool {
        self == .translationOnly || self == .both
    }

    func title(for language: AppLanguage) -> String {
        let isEN = (language == .english)
        switch self {
        case .off:
            return isEN ? "Off" : "Nonaktif"
        case .arabicOnly:
            return isEN ? "Blur Arabic" : "Blur Ayat Arab"
        case .translationOnly:
            return isEN ? "Blur Translation" : "Blur Terjemahan"
        case .both:
            return isEN ? "Blur Both" : "Blur Keduanya"
        }
    }

    func shortBadge(for language: AppLanguage) -> String {
        let isEN = (language == .english)
        switch self {
        case .off: return isEN ? "Hifz Off" : "Hifz Mati"
        case .arabicOnly: return isEN ? "Hifz · Arabic" : "Hifz · Arab"
        case .translationOnly: return isEN ? "Hifz · Translation" : "Hifz · Arti"
        case .both: return isEN ? "Hifz · Full" : "Hifz · Penuh"
        }
    }
}

enum HifzRevealStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case sequential
    case randomCloze

    var id: String { rawValue }

    func shortTitle(for language: AppLanguage) -> String {
        let isEN = (language == .english)
        switch self {
        case .sequential: return isEN ? "Swipe" : "Urut"
        case .randomCloze: return isEN ? "Random" : "Acak"
        }
    }
}

// MARK: - Live Audio Text Bar Display Mode (Available Across All Reading Modes!)

enum AudioLyricBarMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case wordByWord
    case arabicAyahLine
    case off

    var id: String { rawValue }

    var nextMode: AudioLyricBarMode {
        switch self {
        case .wordByWord: return .arabicAyahLine
        case .arabicAyahLine: return .off
        case .off: return .wordByWord
        }
    }

    func shortTitle(for language: AppLanguage) -> String {
        let isEN = (language == .english)
        switch self {
        case .wordByWord:
            return isEN ? "Words" : "Perkata"
        case .arabicAyahLine:
            return isEN ? "Verse" : "Sebaris"
        case .off:
            return isEN ? "Off" : "Mati"
        }
    }

    func subtitle(for language: AppLanguage) -> String {
        let isEN = (language == .english)
        switch self {
        case .wordByWord:
            return isEN ? "Progressive Arabic word fill + word meaning" : "Huruf Arab terisi sesuai tempo + arti per kata"
        case .arabicAyahLine:
            return isEN ? "Right-aligned continuous Arabic verse stream" : "Satu baris ayat Arab rata kanan berjalan sesuai bacaan"
        case .off:
            return isEN ? "Hide floating audio text pillbar" : "Sembunyikan pillbar teks audio"
        }
    }
}

struct AyahActionTarget: Identifiable, Equatable, Sendable {
    enum InitialTab: String, Equatable, Sendable {
        case actions
        case tafsir
    }
    let surah: Surah
    let ayah: Ayah
    let initialTab: InitialTab
    var id: String { "\(surah.number):\(ayah.number):\(initialTab.rawValue)" }

    init(surah: Surah, ayah: Ayah, initialTab: InitialTab = .actions) {
        self.surah = surah
        self.ayah = ayah
        self.initialTab = initialTab
    }
}

struct TafsirSheetTarget: Identifiable, Equatable, Sendable {
    let surah: Surah
    let initialAyahNumber: Int
    var id: String { "\(surah.number):\(initialAyahNumber)" }
}

enum TafsirEdition: String, CaseIterable, Identifiable, Codable, Sendable {
    case autoLanguage
    case ibnKathir
    case jalalayn
    case maarif
    case kemenag

    var id: String { rawValue }

    /// Concrete edition resolved for a given app language.
    func resolved(for language: AppLanguage) -> TafsirEdition {
        if self == .autoLanguage {
            return language == .indonesian ? .kemenag : .ibnKathir
        }
        return self
    }

    static var selectableEditions: [TafsirEdition] {
        [.ibnKathir, .jalalayn, .maarif, .kemenag]
    }

    func shortTitle(for language: AppLanguage) -> String {
        switch self {
        case .autoLanguage: return language == .english ? "Auto (By Language)" : "Otomatis (Sesuai Bahasa)"
        case .ibnKathir: return "Ibn Kathir"
        case .jalalayn: return "Al-Jalalayn"
        case .maarif: return "Ma'ariful Qur'an"
        case .kemenag: return "Kemenag RI"
        }
    }

    func fullTitle(for language: AppLanguage) -> String {
        switch self {
        case .autoLanguage:
            return language == .english ? "Auto · Ibn Kathir / Kemenag" : "Otomatis · Kemenag RI / Ibn Kathir"
        case .ibnKathir:
            return "Tafsir Ibn Kathir (EN)"
        case .jalalayn:
            return "Tafsir Al-Jalalayn (EN)"
        case .maarif:
            return "Ma'ariful Qur'an (EN)"
        case .kemenag:
            return "Tafsir Tahlili Kemenag RI (ID)"
        }
    }

    var languageBadge: String {
        self == .kemenag ? "ID" : "EN"
    }
}

// MARK: - Preferences & Enums

enum QuranTab: String, Hashable, Sendable {
    case read
    case search
    case bookmarks
    case settings
}

enum BrowseMode: String, CaseIterable, Identifiable, Sendable {
    case surah
    case juz

    var id: String { rawValue }

    func title(for language: AppLanguage) -> String {
        switch self {
        case .surah: return "Surah"
        case .juz: return "Juz"
        }
    }
}

enum SurahFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case makkiyah
    case madaniyah
    case sajdah

    var id: String { rawValue }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.all, .indonesian): return "Semua"
        case (.all, .dutch): return "Alles"
        case (.all, .french): return "Tout"
        case (.all, .german): return "Alle"
        case (.all, .chinese): return "全部"
        case (.all, .japanese): return "すべて"
        case (.all, _): return "All"

        case (.makkiyah, .indonesian): return "Makkiyah"
        case (.makkiyah, .dutch): return "Mekkaans"
        case (.makkiyah, .french): return "Mecquoise"
        case (.makkiyah, .german): return "Mekkanisch"
        case (.makkiyah, .chinese): return "麦加"
        case (.makkiyah, .japanese): return "マッカ"
        case (.makkiyah, _): return "Meccan"

        case (.madaniyah, .indonesian): return "Madaniyah"
        case (.madaniyah, .dutch): return "Medinensisch"
        case (.madaniyah, .french): return "Médinoise"
        case (.madaniyah, .german): return "Medinensisch"
        case (.madaniyah, .chinese): return "麦地那"
        case (.madaniyah, .japanese): return "マディーナ"
        case (.madaniyah, _): return "Medinan"

        case (.sajdah, .chinese): return "叩头章"
        case (.sajdah, .japanese): return "サジュダ"
        case (.sajdah, _): return "Sajdah"
        }
    }
}

enum ReaderDisplayMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case ayahList
    case mushafPage
    case translationOnly

    var id: String { rawValue }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.ayahList, .indonesian): return "Per Ayat"
        case (.ayahList, .dutch): return "Verzen"
        case (.ayahList, .french): return "Versets"
        case (.ayahList, .german): return "Verse"
        case (.ayahList, .chinese): return "逐节"
        case (.ayahList, .japanese): return "節ごと"
        case (.ayahList, _): return "Verses"

        case (.mushafPage, .chinese): return "经页"
        case (.mushafPage, .japanese): return "ムスハフ"
        case (.mushafPage, _): return "Mushaf"

        case (.translationOnly, .indonesian): return "Terjemahan"
        case (.translationOnly, .dutch): return "Vertaling"
        case (.translationOnly, .french): return "Traduction"
        case (.translationOnly, .german): return "Übersetzung"
        case (.translationOnly, .chinese): return "译文"
        case (.translationOnly, .japanese): return "翻訳"
        case (.translationOnly, _): return "Translation"
        }
    }

    var nextMode: ReaderDisplayMode {
        switch self {
        case .ayahList: return .mushafPage
        case .mushafPage: return .translationOnly
        case .translationOnly: return .ayahList
        }
    }
}

enum ArabicFontChoice: String, CaseIterable, Identifiable, Codable, Sendable {
    case amiriQuran
    case scheherazade
    case systemNaskh

    var id: String { rawValue }

    func title(for language: AppLanguage) -> String {
        switch self {
        case .amiriQuran: return "Amiri Mushaf"
        case .scheherazade: return "Scheherazade Naskh"
        case .systemNaskh: return "Damascus Naskh"
        }
    }

    func subtitle(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.amiriQuran, .indonesian): return "Khat Mushaf Uthmani klasik"
        case (.amiriQuran, _): return "Classical Cairo & Uthmani Mushaf script"
        case (.scheherazade, .indonesian): return "Naskh Uthmani jelas & nyaman untuk baca lama"
        case (.scheherazade, _): return "Clear extended Uthmani Naskh for long reading"
        case (.systemNaskh, .indonesian): return "Khat Naskh Damascus Arab klasik iOS"
        case (.systemNaskh, _): return "Traditional Apple Damascus Arabic Naskh"
        }
    }

    func lineSpacingAdjustment(for baseSpacing: CGFloat) -> CGFloat {
        switch self {
        case .amiriQuran:
            // Amiri Quran already ships generous vertical metrics for diacritics.
            return max(2, (baseSpacing * 0.52).rounded())
        case .scheherazade:
            return max(4, (baseSpacing * 0.72).rounded())
        case .systemNaskh:
            return max(7, (baseSpacing * 0.90).rounded())
        }
    }

    func swiftUIFont(size: CGFloat) -> Font {
        switch self {
        case .amiriQuran:
            return .custom("AmiriQuran-Regular", size: size)
        case .scheherazade:
            return .custom("ScheherazadeNew-Regular", size: size)
        case .systemNaskh:
            return .custom("Damascus", size: size)
        }
    }

    func uiFont(size: CGFloat) -> UIFont {
        switch self {
        case .amiriQuran:
            return UIFont(name: "AmiriQuran-Regular", size: size)
                ?? UIFont.systemFont(ofSize: size, weight: .regular)
        case .scheherazade:
            return UIFont(name: "ScheherazadeNew-Regular", size: size)
                ?? UIFont.systemFont(ofSize: size, weight: .regular)
        case .systemNaskh:
            return UIFont(name: "Damascus", size: size)
                ?? UIFont.systemFont(ofSize: size, weight: .regular)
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
        case .husary: return "Mahmud Al-Husary"
        case .minshawy: return "M. Siddiq Al-Minshawi"
        case .sudais: return "Abdurrahman As-Sudais"
        case .abdulBasit: return "Abdul Basit Murattal"
        case .ghamadi: return "Sa'ad Al-Ghamdi"
        }
    }

    var shortName: String {
        switch self {
        case .alafasy: return "Al-Afasy"
        case .husary: return "Al-Husary"
        case .minshawy: return "Al-Minshawi"
        case .sudais: return "As-Sudais"
        case .abdulBasit: return "Abdul Basit"
        case .ghamadi: return "Al-Ghamdi"
        }
    }

    func styleNote(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.alafasy, .indonesian): return "Merdu & populer · 128 kbps"
        case (.alafasy, _): return "Melodic & warm · 128 kbps"
        case (.husary, .indonesian): return "Tartil jernih · 128 kbps"
        case (.husary, _): return "Clear measured tartil · 128 kbps"
        case (.minshawy, .indonesian): return "Syahdu & tenang · 128 kbps"
        case (.minshawy, _): return "Reflective & serene · 128 kbps"
        case (.sudais, .indonesian): return "Imam Masjidil Haram · 192 kbps"
        case (.sudais, _): return "Imam of Masjid al-Haram · 192 kbps"
        case (.abdulBasit, .indonesian): return "Klasik berwibawa · 64 kbps"
        case (.abdulBasit, _): return "Classic resonance · 64 kbps"
        case (.ghamadi, .indonesian): return "Ringan hemat kuota · 40 kbps"
        case (.ghamadi, _): return "Lightweight stream · 40 kbps"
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

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.off, .indonesian): return "Ulang Mati"
        case (.off, .dutch): return "Herhalen uit"
        case (.off, .french): return "Répétition désactivée"
        case (.off, .german): return "Wiederholung aus"
        case (.off, .chinese): return "关闭循环"
        case (.off, .japanese): return "リピートオフ"
        case (.off, _): return "Repeat Off"

        case (.ayah, .indonesian): return "Ulang Ayat"
        case (.ayah, .dutch): return "Herhaal vers"
        case (.ayah, .french): return "Répéter le verset"
        case (.ayah, .german): return "Vers wiederholen"
        case (.ayah, .chinese): return "单节循环"
        case (.ayah, .japanese): return "1節リピート"
        case (.ayah, _): return "Repeat Verse"

        case (.surah, .indonesian): return "Ulang Surah"
        case (.surah, .dutch): return "Herhaal soera"
        case (.surah, .french): return "Répéter la sourate"
        case (.surah, .german): return "Sure wiederholen"
        case (.surah, .chinese): return "整章循环"
        case (.surah, .japanese): return "章リピート"
        case (.surah, _): return "Repeat Surah"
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

    func title(for language: AppLanguage) -> String {
        if rawValue == 0 { return language == .english ? "Off" : "Mati" }
        return language == .english ? "\(rawValue) min" : "\(rawValue) mnt"
    }
}

// MARK: - Arabic Text Search Normalizer

enum QuranTextNormalizer {
    static func normalizeArabic(_ text: String) -> String {
        var result = ""
        result.reserveCapacity(text.count)
        for scalar in text.unicodeScalars {
            let v = scalar.value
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
            .replacingOccurrences(of: "`", with: "")
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US"))
    }

    /// Compact alphanumeric phonetic slug for fuzzy Surah matching ("Al-Kahfi" -> "kahf", "Ya-Sin" -> "yasin", "At-Taubah" -> "tawbah").
    static func compactSurahSlug(_ text: String, stripArticle: Bool = false) -> String {
        var norm = normalizeLatin(text)
            .replacingOccurrences(of: "kahfi", with: "kahf")
            .replacingOccurrences(of: "yaasiin", with: "yasin")
            .replacingOccurrences(of: "yasiin", with: "yasin")
            .replacingOccurrences(of: "yaasin", with: "yasin")
            .replacingOccurrences(of: "taubah", with: "tawbah")
            .replacingOccurrences(of: "taubat", with: "tawbah")
            .replacingOccurrences(of: "ali imran", with: "alimran")
            .replacingOccurrences(of: "al imran", with: "alimran")
            .replacingOccurrences(of: "waqi ah", with: "waqiah")
        if stripArticle {
            let prefixes = ["ash ", "asy ", "al ", "ar ", "as ", "at ", "an ", "ad ", "az ", "adh "]
            for p in prefixes where norm.hasPrefix(p) {
                norm.removeFirst(p.count)
                break
            }
        }
        let compact = norm.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }
        var s = String(String.UnicodeScalarView(compact))
        if stripArticle && s.count > 4 {
            for p in ["ash", "asy", "al", "ar", "as", "at", "an", "ad", "az"] where s.hasPrefix(p) && s != "alimran" && s != "alaq" && s != "ala" {
                let candidate = String(s.dropFirst(p.count))
                if candidate.count >= 3 {
                    s = candidate
                    break
                }
            }
        }
        return s
    }
}

// MARK: - Hijri / Hilal Sighting Calculation Standard & Home Smart Widget Stack Types

enum HijriCalendarMethod: String, CaseIterable, Identifiable, Codable, Sendable {
    case kemenagMabims
    case hisabMuhammadiyah
    case rukyatLocal

    var id: String { rawValue }

    var calendarIdentifier: Calendar.Identifier {
        switch self {
        case .kemenagMabims: return .islamicUmmAlQura
        case .hisabMuhammadiyah: return .islamicCivil
        case .rukyatLocal: return .islamic
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.kemenagMabims, _): return "Default · Umm al-Qura / MABIMS"
        case (.hisabMuhammadiyah, _): return "Hisab / Global (KHGT)"
        case (.rukyatLocal, .indonesian): return "Pengamatan Hilal Lokal (Rukyat)"
        case (.rukyatLocal, .dutch): return "Lokale maansikkel (Rukyat)"
        case (.rukyatLocal, .french): return "Observation lunaire locale"
        case (.rukyatLocal, .german): return "Lokale Mondsichtung (Rukyat)"
        case (.rukyatLocal, .chinese): return "当地新月观测"
        case (.rukyatLocal, .japanese): return "現地の新月観測"
        case (.rukyatLocal, _): return "Local Hilal Sighting (Rukyat)"
        }
    }

    func shortTitle(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.kemenagMabims, _): return "Umm al-Qura / MABIMS"
        case (.hisabMuhammadiyah, _): return "Global Hisab"
        case (.rukyatLocal, .indonesian): return "Rukyat Hilal"
        case (.rukyatLocal, _): return "Local Hilal"
        }
    }
}

enum HomeSmartWidgetKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case dailyVerse
    case adhkar
    case fasting
    case qibla
    case khatam

    var id: String { rawValue }

    var systemIcon: String {
        switch self {
        case .dailyVerse: return "quote.opening"
        case .adhkar: return "circle.dotted"
        case .fasting: return "moon.stars"
        case .qibla: return "location.north.line"
        case .khatam: return "chart.pie"
        }
    }

    func title(for lang: AppLanguage, isRamadan: Bool = false) -> String {
        switch (self, lang) {
        case (.dailyVerse, .indonesian): return "Ayat Hari Ini"
        case (.dailyVerse, .dutch): return "Vers van de dag"
        case (.dailyVerse, .french): return "Verset du jour"
        case (.dailyVerse, .german): return "Vers des Tages"
        case (.dailyVerse, .chinese): return "每日经文"
        case (.dailyVerse, .japanese): return "今日の聖句"
        case (.dailyVerse, _): return "Daily Verse"

        case (.adhkar, .indonesian): return "Dzikir & Tasbih"
        case (.adhkar, .chinese): return "赞念与念珠"
        case (.adhkar, .japanese): return "ズィクル・タスビーフ"
        case (.adhkar, _): return "Adhkar & Tasbih"

        case (.fasting, .indonesian): return isRamadan ? "Ramadhan" : "Puasa"
        case (.fasting, .dutch): return isRamadan ? "Ramadan" : "Vasten"
        case (.fasting, .french): return isRamadan ? "Ramadan" : "Jeûne"
        case (.fasting, .german): return isRamadan ? "Ramadan" : "Fasten"
        case (.fasting, .chinese): return isRamadan ? "斋月" : "斋戒"
        case (.fasting, .japanese): return isRamadan ? "ラマダン" : "断食"
        case (.fasting, _): return isRamadan ? "Ramadan" : "Fasting"

        case (.qibla, .indonesian): return "Kiblat & Sunnah"
        case (.qibla, .chinese): return "朝向与副功拜"
        case (.qibla, .japanese): return "キブラ・スンナ"
        case (.qibla, _): return "Qibla & Sunnah"

        case (.khatam, .indonesian): return "Progres Khatam"
        case (.khatam, .dutch): return "Khatam-doel"
        case (.khatam, .french): return "Objectif Khatam"
        case (.khatam, .german): return "Khatam-Ziel"
        case (.khatam, .chinese): return "通读进度"
        case (.khatam, .japanese): return "ハタム進捗"
        case (.khatam, _): return "Khatam Pace"
        }
    }
}

enum HomeWidgetSize: String, CaseIterable, Identifiable, Codable, Sendable {
    case small  // Square iOS widget (2 side-by-side in one row)
    case medium // Wide iOS widget (full row width)

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.small, .indonesian): return "Kotak (2 sebaris)"
        case (.small, .dutch): return "Vierkant (2 per rij)"
        case (.small, .french): return "Carré (2 par ligne)"
        case (.small, .german): return "Quadrat (2 pro Reihe)"
        case (.small, .chinese): return "方形（每行两个）"
        case (.small, .japanese): return "正方形（2列）"
        case (.small, _): return "Square (2 per row)"

        case (.medium, .indonesian): return "Lebar (Penuh)"
        case (.medium, .dutch): return "Breed (Volledige rij)"
        case (.medium, .french): return "Large (Pleine largeur)"
        case (.medium, .german): return "Breit (Volle Breite)"
        case (.medium, .chinese): return "宽幅（整行）"
        case (.medium, .japanese): return "ワイド（全幅）"
        case (.medium, _): return "Wide (Full row)"
        }
    }

    func shortTitle(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.small, .indonesian): return "Kotak"
        case (.small, .dutch): return "Vierkant"
        case (.small, .french): return "Carré"
        case (.small, .german): return "Quadrat"
        case (.small, .chinese): return "方形"
        case (.small, .japanese): return "正方形"
        case (.small, _): return "Square"

        case (.medium, .indonesian): return "Lebar"
        case (.medium, .dutch): return "Breed"
        case (.medium, .french): return "Large"
        case (.medium, .german): return "Breit"
        case (.medium, .chinese): return "宽幅"
        case (.medium, .japanese): return "ワイド"
        case (.medium, _): return "Wide"
        }
    }
}

struct HomeWidgetSlot: Codable, Identifiable, Equatable, Sendable {
    var id: UUID
    var size: HomeWidgetSize
    var kind: HomeSmartWidgetKind

    init(
        id: UUID = UUID(),
        size: HomeWidgetSize,
        kind: HomeSmartWidgetKind
    ) {
        self.id = id
        self.size = size
        self.kind = kind
    }

    // Backward-compatible decoder so v2.6.0 stacked slots cleanly migrate to single crisp widgets
    private enum CodingKeys: String, CodingKey {
        case id
        case size
        case kind
        case cards
        case activeIndex
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        self.size = (try? c.decode(HomeWidgetSize.self, forKey: .size)) ?? .small
        if let directKind = try? c.decode(HomeSmartWidgetKind.self, forKey: .kind) {
            self.kind = directKind
        } else if let legacyCards = try? c.decode([HomeSmartWidgetKind].self, forKey: .cards),
                  !legacyCards.isEmpty {
            let idx = (try? c.decode(Int.self, forKey: .activeIndex)) ?? 0
            self.kind = legacyCards[max(0, min(idx, legacyCards.count - 1))]
        } else {
            self.kind = .adhkar
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(size, forKey: .size)
        try c.encode(kind, forKey: .kind)
    }

    static var defaultSlots: [HomeWidgetSlot] {
        [
            HomeWidgetSlot(size: .small, kind: .adhkar),
            HomeWidgetSlot(size: .small, kind: .fasting),
            HomeWidgetSlot(size: .medium, kind: .dailyVerse)
        ]
    }
}

struct AgendaTaskItem: Codable, Identifiable, Equatable, Sendable {
    var id: UUID
    var title: String
    var isCompleted: Bool
    var isPriority: Bool
    var createdAt: Date

    init(id: UUID = UUID(), title: String, isCompleted: Bool = false, isPriority: Bool = false, createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.isPriority = isPriority
        self.createdAt = createdAt
    }

    enum CodingKeys: String, CodingKey {
        case id, title, isCompleted, isPriority, createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        self.title = (try? c.decode(String.self, forKey: .title)) ?? ""
        self.isCompleted = (try? c.decode(Bool.self, forKey: .isCompleted)) ?? false
        self.isPriority = (try? c.decode(Bool.self, forKey: .isPriority)) ?? false
        self.createdAt = (try? c.decode(Date.self, forKey: .createdAt)) ?? Date()
    }
}

struct DailyWorshipEntry: Codable, Equatable, Sendable {
    var completedPrayers: Set<String> = []
    var charityDone: Bool = false
    var readPages: Set<Int> = []
    var lastSurahNumber: Int? = nil
    var lastAyahNumber: Int? = nil

    var obligatoryCompletedCount: Int {
        let fardhu: Set<String> = ["fajr", "dhuhr", "asr", "maghrib", "isha"]
        return completedPrayers.intersection(fardhu).count
    }

    var hasAnyActivity: Bool {
        !completedPrayers.isEmpty || charityDone || !readPages.isEmpty
    }
}

// MARK: - Islamic Major Days & Weekly Friday (Jumu'ah) First-Open Celebration System

enum IslamicSpecialOccasion: String, CaseIterable, Identifiable, Codable, Sendable {
    case jumuah
    case ramadan
    case laylatulQadr
    case nuzululQuran
    case eidAlFitr
    case dayOfArafah
    case eidAlAdha
    case islamicNewYear
    case dayOfAshura
    case mawlidNabi
    case israMiraj

    var id: String { rawValue }

    var recommendedTheme: QuranAppTheme {
        switch self {
        case .jumuah: return .jumuah
        case .ramadan, .laylatulQadr, .nuzululQuran: return .ramadan
        case .eidAlFitr, .eidAlAdha, .dayOfArafah, .islamicNewYear, .dayOfAshura, .mawlidNabi, .israMiraj:
            return .eid
        }
    }

    var showsHilalAdjuster: Bool {
        self == .ramadan
    }

    var showsLanterns: Bool {
        switch self {
        case .ramadan, .laylatulQadr, .nuzululQuran, .eidAlFitr, .eidAlAdha:
            return true
        default:
            return false
        }
    }

    var arabicCalligraphy: String {
        switch self {
        case .jumuah: return "جمعة مباركة"
        case .ramadan: return "رمضان كريم"
        case .laylatulQadr: return "ليلة القدر"
        case .nuzululQuran: return "نزول القرآن"
        case .eidAlFitr: return "عيد الفطر المبارك"
        case .dayOfArafah: return "يوم عرفة"
        case .eidAlAdha: return "عيد الأضحى المبارك"
        case .islamicNewYear: return "عام هجري مبارك"
        case .dayOfAshura: return "يوم عاشوراء"
        case .mawlidNabi: return "المولد النبوي"
        case .israMiraj: return "الإسراء والمعراج"
        }
    }

    var systemIcon: String {
        switch self {
        case .jumuah: return "sun.max.fill"
        case .ramadan, .laylatulQadr, .nuzululQuran: return "moon.stars.fill"
        case .eidAlFitr, .eidAlAdha: return "moon.circle.fill"
        case .dayOfArafah: return "sun.horizon.fill"
        case .islamicNewYear, .dayOfAshura: return "moon.stars"
        case .mawlidNabi: return "heart.circle.fill"
        case .israMiraj: return "star.circle.fill"
        }
    }

    func menuTitle(for lang: AppLanguage) -> String {
        let isEN = (lang == .english)
        switch self {
        case .jumuah: return isEN ? "Jumu'ah (Friday)" : "Hari Jum'at (Sayyidul Ayyam)"
        case .ramadan: return isEN ? "1st of Ramadan" : "Awal Ramadhan"
        case .laylatulQadr: return isEN ? "Laylatul Qadr (Odd Nights)" : "Malam Lailatul Qadr"
        case .nuzululQuran: return isEN ? "Nuzulul Qur'an (17 Ramadan)" : "Nuzulul Qur'an (17 Ramadhan)"
        case .eidAlFitr: return isEN ? "Eid al-Fitr (1 Shawwal)" : "Idul Fitri (1 Syawal)"
        case .dayOfArafah: return isEN ? "Day of 'Arafah (9 Dhu al-Hijjah)" : "Hari Arafah (9 Dzulhijjah)"
        case .eidAlAdha: return isEN ? "Eid al-Adha (10 Dhu al-Hijjah)" : "Idul Adha (10 Dzulhijjah)"
        case .islamicNewYear: return isEN ? "Islamic New Year (1 Muharram)" : "Tahun Baru Hijriah (1 Muharram)"
        case .dayOfAshura: return isEN ? "Day of 'Ashura (10 Muharram)" : "Hari 'Asyura (10 Muharram)"
        case .mawlidNabi: return isEN ? "12 Rabi' al-Awwal" : "Maulid Nabi (12 Rabiul Awal)"
        case .israMiraj: return isEN ? "Isra' & Mi'raj (27 Rajab)" : "Isra Mi'raj (27 Rajab)"
        }
    }

    func headline(for lang: AppLanguage) -> String {
        let isEN = (lang == .english)
        switch self {
        case .jumuah: return isEN ? "Blessed Jumu'ah · Sayyidul Ayyam" : "Jum'at Berkah · Sayyidul Ayyam"
        case .ramadan: return isEN ? "Welcome to the Blessed Month" : "Selamat Menunaikan Ibadah Ramadhan"
        case .laylatulQadr: return isEN ? "Seeking the Night of Decree" : "Menjemput Kemuliaan Lailatul Qadr"
        case .nuzululQuran: return isEN ? "Night of the Qur'an's Revelation" : "Malam Turunnya Al-Qur'an"
        case .eidAlFitr: return isEN ? "Taqabbalallahu Minna wa Minkum" : "Selamat Hari Raya Idul Fitri"
        case .dayOfArafah: return isEN ? "The Best Day of Supplication" : "Hari Arafah · Puncak Doa & Munajat"
        case .eidAlAdha: return isEN ? "Blessed Eid of Devotion & Sacrifice" : "Selamat Hari Raya Idul Adha"
        case .islamicNewYear: return isEN ? "A New Hijri Year of Reflection" : "Selamat Tahun Baru Islam"
        case .dayOfAshura: return isEN ? "Day of Gratitude & Sunnah Fasting" : "Hari 'Asyura · Puasa & Syukur"
        case .mawlidNabi: return isEN ? "Sending Salawat Upon the Messenger ﷺ" : "Memperbanyak Shalawat Nabi ﷺ"
        case .israMiraj: return isEN ? "The Night Journey & Gift of Prayer" : "Isra Mi'raj · Hadiah Sholat Lima Waktu"
        }
    }

    func message(for lang: AppLanguage, hijriDate: String) -> String {
        let isEN = (lang == .english)
        switch self {
        case .jumuah:
            return isEN
                ? "\(hijriDate) · Read Surah Al-Kahf and send Salawat today."
                : "\(hijriDate) · Baca Surah Al-Kahfi dan perbanyak shalawat hari ini."
        case .ramadan:
            return isEN
                ? "\(hijriDate) · Fasting, Imsak, and Iftar schedules are now active."
                : "\(hijriDate) · Jadwal Imsak, buka puasa, dan catatan Ramadhan kini aktif."
        case .laylatulQadr:
            return isEN
                ? "\(hijriDate) · An odd night of the last ten. Increase recitation and du'a."
                : "\(hijriDate) · Malam ganjil sepuluh terakhir. Perbanyak tilawah dan doa."
        case .nuzululQuran:
            return isEN
                ? "\(hijriDate) · Commemorating the revelation of the Qur'an."
                : "\(hijriDate) · Memperingati malam diturunkannya Al-Qur'an."
        case .eidAlFitr:
            return isEN
                ? "\(hijriDate) · May Allah accept our fasting and recitation."
                : "\(hijriDate) · Taqabbalallahu minna wa minkum."
        case .dayOfArafah:
            return isEN
                ? "\(hijriDate) · A blessed day for fasting and sincere supplication."
                : "\(hijriDate) · Hari terbaik untuk berpuasa sunnah dan memanjatkan doa."
        case .eidAlAdha:
            return isEN
                ? "\(hijriDate) · A day of gratitude, takbir, and sincere devotion."
                : "\(hijriDate) · Hari syukur, takbir, dan berbagi kebaikan."
        case .islamicNewYear:
            return isEN
                ? "\(hijriDate) · Begin the new Hijri year with renewed intention."
                : "\(hijriDate) · Awali tahun baru Hijriah dengan niat dan tilawah baru."
        case .dayOfAshura:
            return isEN
                ? "\(hijriDate) · A blessed day of gratitude and Sunnah fasting."
                : "\(hijriDate) · Hari penuh syukur yang disunnahkan untuk berpuasa."
        case .mawlidNabi:
            return isEN
                ? "\(hijriDate) · Send abundant Salawat upon the Prophet ﷺ."
                : "\(hijriDate) · Perbanyak shalawat dan teladani akhlak Rasulullah ﷺ."
        case .israMiraj:
            return isEN
                ? "\(hijriDate) · Remembering the gift of the five daily prayers."
                : "\(hijriDate) · Mengenang hadiah sholat lima waktu bagi umat Islam."
        }
    }

    func slideTitle(for lang: AppLanguage) -> String {
        let isEN = (lang == .english)
        switch self {
        case .jumuah: return isEN ? "Slide to Read Al-Kahf" : "Geser Baca Al-Kahfi"
        case .laylatulQadr: return isEN ? "Slide to Read Al-Qadr" : "Geser Baca Al-Qadr"
        case .nuzululQuran: return isEN ? "Slide to Read Al-Baqarah 185" : "Geser Baca Al-Baqarah 185"
        case .eidAlAdha: return isEN ? "Slide to Read Al-Kawthar" : "Geser Baca Al-Kautsar"
        case .israMiraj: return isEN ? "Slide to Read Al-Isra'" : "Geser Baca Al-Isra'"
        case .ramadan: return isEN ? "Slide to Begin Ramadan" : "Geser Mulai Ramadhan"
        case .eidAlFitr: return isEN ? "Slide to Celebrate" : "Geser Masuk Aplikasi"
        default: return isEN ? "Slide to Continue" : "Geser untuk Masuk"
        }
    }

    var suggestedReading: (surah: Int, ayah: Int, labelEN: String, labelID: String)? {
        switch self {
        case .jumuah:
            return (18, 1, "Open Surah Al-Kahf", "Baca Surah Al-Kahfi")
        case .laylatulQadr:
            return (97, 1, "Open Surah Al-Qadr", "Baca Surah Al-Qadr")
        case .nuzululQuran:
            return (2, 185, "Read QS. Al-Baqarah 2:185", "Baca QS. Al-Baqarah 2:185")
        case .israMiraj:
            return (17, 1, "Open Surah Al-Isra'", "Baca Surah Al-Isra'")
        case .eidAlAdha:
            return (108, 1, "Open Surah Al-Kawthar", "Baca Surah Al-Kautsar")
        default:
            return nil
        }
    }

    var backdropColors: [Color] {
        switch self {
        case .jumuah:
            return [
                Color(red: 0.04, green: 0.11, blue: 0.09),
                Color(red: 0.07, green: 0.18, blue: 0.14),
                Color(red: 0.11, green: 0.16, blue: 0.12)
            ]
        case .ramadan, .laylatulQadr, .nuzululQuran:
            return [
                Color(red: 0.04, green: 0.06, blue: 0.13),
                Color(red: 0.07, green: 0.11, blue: 0.20),
                Color(red: 0.12, green: 0.11, blue: 0.18)
            ]
        case .eidAlFitr, .eidAlAdha, .mawlidNabi:
            return [
                Color(red: 0.06, green: 0.12, blue: 0.10),
                Color(red: 0.11, green: 0.18, blue: 0.15),
                Color(red: 0.16, green: 0.15, blue: 0.11)
            ]
        case .dayOfArafah:
            return [
                Color(red: 0.12, green: 0.09, blue: 0.06),
                Color(red: 0.19, green: 0.14, blue: 0.09),
                Color(red: 0.14, green: 0.11, blue: 0.08)
            ]
        case .islamicNewYear, .dayOfAshura, .israMiraj:
            return [
                Color(red: 0.05, green: 0.08, blue: 0.15),
                Color(red: 0.09, green: 0.13, blue: 0.23),
                Color(red: 0.12, green: 0.12, blue: 0.21)
            ]
        }
    }

    var primaryAccentGold: Color {
        switch self {
        case .jumuah, .eidAlFitr:
            return Color(red: 0.89, green: 0.77, blue: 0.43)
        case .islamicNewYear, .dayOfAshura, .israMiraj:
            return Color(red: 0.78, green: 0.84, blue: 0.98)
        default:
            return Color(red: 0.94, green: 0.79, blue: 0.44)
        }
    }
}
