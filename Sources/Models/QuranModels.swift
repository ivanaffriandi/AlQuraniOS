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
    case timestamp(id: UUID, date: Date)
    case voiceNote(id: UUID, fileName: String, durationSeconds: Double, waveformSamples: [Float])

    var id: UUID {
        switch self {
        case .text(let id, _, _): return id
        case .checklist(let id, _): return id
        case .quote(let id, _): return id
        case .photo(let id, _, _): return id
        case .timestamp(let id, _): return id
        case .voiceNote(let id, _, _, _): return id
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

    private static let didRegisterMemoryObserver: Bool = {
        NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: nil
        ) { _ in
            imageCache.removeAllObjects()
            thumbCache.removeAllObjects()
        }
        return true
    }()

    static func loadImage(named fileName: String) -> UIImage? {
        _ = didRegisterMemoryObserver
        let key = fileName as NSString
        if let cached = imageCache.object(forKey: key) { return cached }
        let url = directoryURL.appendingPathComponent(fileName)
        guard let loaded = UIImage(contentsOfFile: url.path) else { return nil }
        imageCache.setObject(loaded, forKey: key)
        return loaded
    }

    /// Ultra-fast ImageIO downsampled thumbnail (avoids decoding 1440px JPEG during Notes list scrolling!).
    static func loadThumbnail(named fileName: String, maxPixelSize: Int = 200) -> UIImage? {
        _ = didRegisterMemoryObserver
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

enum JournalVoiceNoteStorage {
    nonisolated static var directoryURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("JournalVoiceNotes", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    nonisolated static func makeNewFileName() -> String {
        "\(UUID().uuidString).m4a"
    }

    nonisolated static func fileURL(named fileName: String) -> URL {
        directoryURL.appendingPathComponent(fileName)
    }

    nonisolated static func fileURL(for fileName: String) -> URL {
        fileURL(named: fileName)
    }

    nonisolated static func fileExists(named fileName: String) -> Bool {
        FileManager.default.fileExists(atPath: fileURL(named: fileName).path)
    }

    nonisolated static func exists(named fileName: String) -> Bool {
        fileExists(named: fileName)
    }

    nonisolated static func delete(named fileName: String) {
        guard !fileName.isEmpty else { return }
        try? FileManager.default.removeItem(at: fileURL(named: fileName))
    }

    nonisolated static func duplicateFile(named fileName: String) -> String? {
        let src = fileURL(named: fileName)
        guard FileManager.default.fileExists(atPath: src.path) else { return nil }
        let dstName = "\(UUID().uuidString).m4a"
        let dst = fileURL(named: dstName)
        do {
            try FileManager.default.copyItem(at: src, to: dst)
            return dstName
        } catch {
            return nil
        }
    }

    nonisolated static func formattedDuration(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        let mins = total / 60
        let secs = total % 60
        return String(format: "%d:%02d", mins, secs)
    }

    nonisolated static func formatDuration(_ seconds: Double) -> String {
        formattedDuration(seconds)
    }

    nonisolated static func sampledAmplitude(
        _ samples: [Float],
        barIndex: Int,
        barCount: Int,
        minFloor: CGFloat = 0.12
    ) -> CGFloat {
        guard !samples.isEmpty else { return max(minFloor, 0.32) }
        let maxIdx = samples.count - 1
        let denom = max(1, barCount - 1)
        let frac = Double(barIndex) / Double(denom)
        let idx = min(maxIdx, max(0, Int(frac * Double(maxIdx))))
        let raw = CGFloat(samples[idx])
        return min(1.0, max(minFloor, raw))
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

enum JournalPaperAtmosphere: String, CaseIterable, Identifiable, Codable, Sendable {
    case none
    case fajrMist
    case goldenSahara
    case moonlitLake
    case rawdahGarden
    case twinSeas
    case lavenderDusk
    case starlitLayl
    case oliveHighland
    case silverRain
    case andalusDawn
    case warmParchment
    case sakinaBlossom
    case cypressValley

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.none, .indonesian): return "Alami"
        case (.none, .dutch): return "Geen"
        case (.none, .french): return "Aucun"
        case (.none, .german): return "Keine"
        case (.none, .chinese): return "纯净"
        case (.none, .japanese): return "なし"
        case (.none, _): return "Clear"

        case (.fajrMist, .indonesian): return "Kabut Fajar"
        case (.fajrMist, .dutch): return "Fajr-nevel"
        case (.fajrMist, .french): return "Brume d’Aube"
        case (.fajrMist, .german): return "Morgennebel"
        case (.fajrMist, .chinese): return "晨雾曦光"
        case (.fajrMist, .japanese): return "暁の霞"
        case (.fajrMist, _): return "Fajr Mist"

        case (.goldenSahara, .indonesian): return "Senja Sahara"
        case (.goldenSahara, .dutch): return "Gouden Sahara"
        case (.goldenSahara, .french): return "Sahara doré"
        case (.goldenSahara, .german): return "Goldene Sahara"
        case (.goldenSahara, .chinese): return "金沙暮色"
        case (.goldenSahara, .japanese): return "黄金の砂丘"
        case (.goldenSahara, _): return "Golden Dunes"

        case (.moonlitLake, .indonesian): return "Danau Rembulan"
        case (.moonlitLake, .dutch): return "Maanmeer"
        case (.moonlitLake, .french): return "Lac lunaire"
        case (.moonlitLake, .german): return "Mondsee"
        case (.moonlitLake, .chinese): return "月影静湖"
        case (.moonlitLake, .japanese): return "月光の湖"
        case (.moonlitLake, _): return "Moonlit Lake"

        case (.rawdahGarden, .indonesian): return "Taman Raudhah"
        case (.rawdahGarden, .dutch): return "Rawdah-tuin"
        case (.rawdahGarden, .french): return "Jardin Rawdah"
        case (.rawdahGarden, .german): return "Rawdah-Garten"
        case (.rawdahGarden, .chinese): return "圣园青荫"
        case (.rawdahGarden, .japanese): return "ラウダの庭"
        case (.rawdahGarden, _): return "Rawdah"

        case (.twinSeas, .indonesian): return "Ufuk Samudra"
        case (.twinSeas, .dutch): return "Zeehorizon"
        case (.twinSeas, .french): return "Horizon marin"
        case (.twinSeas, .german): return "Meereshorizont"
        case (.twinSeas, .chinese): return "双海天际"
        case (.twinSeas, .japanese): return "二海の地平"
        case (.twinSeas, _): return "Ocean Horizon"

        case (.lavenderDusk, .indonesian): return "Lembayung Senja"
        case (.lavenderDusk, .dutch): return "Lavendelschemer"
        case (.lavenderDusk, .french): return "Crépuscule doux"
        case (.lavenderDusk, .german): return "Lavendeldämmerung"
        case (.lavenderDusk, .chinese): return "薰衣草暮霭"
        case (.lavenderDusk, .japanese): return "薄紫の黄昏"
        case (.lavenderDusk, _): return "Lavender Dusk"

        case (.starlitLayl, .indonesian): return "Malam Berbintang"
        case (.starlitLayl, .dutch): return "Sterrennacht"
        case (.starlitLayl, .french): return "Nuit étoilée"
        case (.starlitLayl, .german): return "Sternennacht"
        case (.starlitLayl, .chinese): return "星河静夜"
        case (.starlitLayl, .japanese): return "星空の夜"
        case (.starlitLayl, _): return "Starlit Night"

        case (.oliveHighland, .indonesian): return "Bukit Zaitun"
        case (.oliveHighland, .dutch): return "Olijfheuvels"
        case (.oliveHighland, .french): return "Collines d’oliviers"
        case (.oliveHighland, .german): return "Olivenhügel"
        case (.oliveHighland, .chinese): return "橄榄山丘"
        case (.oliveHighland, .japanese): return "オリーブの丘"
        case (.oliveHighland, _): return "Olive Hills"

        case (.silverRain, .indonesian): return "Hujan Perak"
        case (.silverRain, .dutch): return "Zilveren regen"
        case (.silverRain, .french): return "Pluie d’argent"
        case (.silverRain, .german): return "Silberregen"
        case (.silverRain, .chinese): return "细雨银岚"
        case (.silverRain, .japanese): return "銀の静雨"
        case (.silverRain, _): return "Silver Rain"

        case (.andalusDawn, .indonesian): return "Pagi Andalusia"
        case (.andalusDawn, .dutch): return "Andalus-ochtend"
        case (.andalusDawn, .french): return "Aube d’Andalousie"
        case (.andalusDawn, .german): return "Andalusien-Morgen"
        case (.andalusDawn, .chinese): return "安达卢斯晨光"
        case (.andalusDawn, .japanese): return "アンダルスの朝"
        case (.andalusDawn, _): return "Andalus Dawn"

        case (.warmParchment, .indonesian): return "Perkamen Hangat"
        case (.warmParchment, .dutch): return "Warm perkament"
        case (.warmParchment, .french): return "Parchemin chaud"
        case (.warmParchment, .german): return "Warmes Pergament"
        case (.warmParchment, .chinese): return "温润古宣纸"
        case (.warmParchment, .japanese): return "温かな羊皮紙"
        case (.warmParchment, _): return "Parchment"

        case (.sakinaBlossom, .indonesian): return "Fajar Sakinah"
        case (.sakinaBlossom, .dutch): return "Sakinah-dageraad"
        case (.sakinaBlossom, .french): return "Aurore Sakina"
        case (.sakinaBlossom, .german): return "Sakina-Morgenrot"
        case (.sakinaBlossom, .chinese): return "宁静朝霞"
        case (.sakinaBlossom, .japanese): return "サキーナの朝焼け"
        case (.sakinaBlossom, _): return "Sakina Dawn"

        case (.cypressValley, .indonesian): return "Lembah Cemara"
        case (.cypressValley, .dutch): return "Cipressendal"
        case (.cypressValley, .french): return "Vallée des cyprès"
        case (.cypressValley, .german): return "Zypressental"
        case (.cypressValley, .chinese): return "柏荫幽谷"
        case (.cypressValley, .japanese): return "糸杉の谷"
        case (.cypressValley, _): return "Cypress Valley"
        }
    }

    /// Clean, pure color/gradient wash for Journal timeline preview cards (zero graphic landscapes or ruled patterns).
    func previewGradientColors(isDark: Bool) -> [Color]? {
        switch self {
        case .none:
            return nil
        case .fajrMist:
            return isDark
                ? [Color(red: 0.11, green: 0.14, blue: 0.22), Color(red: 0.19, green: 0.17, blue: 0.22)]
                : [Color(red: 0.92, green: 0.95, blue: 0.99), Color(red: 0.99, green: 0.93, blue: 0.89)]
        case .goldenSahara:
            return isDark
                ? [Color(red: 0.19, green: 0.14, blue: 0.10), Color(red: 0.25, green: 0.17, blue: 0.11)]
                : [Color(red: 0.99, green: 0.96, blue: 0.89), Color(red: 0.96, green: 0.88, blue: 0.76)]
        case .moonlitLake:
            return isDark
                ? [Color(red: 0.08, green: 0.12, blue: 0.20), Color(red: 0.11, green: 0.17, blue: 0.26)]
                : [Color(red: 0.90, green: 0.94, blue: 0.98), Color(red: 0.84, green: 0.90, blue: 0.96)]
        case .rawdahGarden:
            return isDark
                ? [Color(red: 0.08, green: 0.16, blue: 0.13), Color(red: 0.11, green: 0.20, blue: 0.16)]
                : [Color(red: 0.92, green: 0.97, blue: 0.94), Color(red: 0.85, green: 0.93, blue: 0.88)]
        case .twinSeas:
            return isDark
                ? [Color(red: 0.07, green: 0.15, blue: 0.21), Color(red: 0.10, green: 0.20, blue: 0.27)]
                : [Color(red: 0.89, green: 0.95, blue: 0.98), Color(red: 0.83, green: 0.92, blue: 0.97)]
        case .lavenderDusk:
            return isDark
                ? [Color(red: 0.14, green: 0.11, blue: 0.21), Color(red: 0.21, green: 0.15, blue: 0.24)]
                : [Color(red: 0.94, green: 0.92, blue: 0.98), Color(red: 0.97, green: 0.90, blue: 0.93)]
        case .starlitLayl:
            return isDark
                ? [Color(red: 0.07, green: 0.09, blue: 0.16), Color(red: 0.11, green: 0.14, blue: 0.23)]
                : [Color(red: 0.87, green: 0.90, blue: 0.96), Color(red: 0.91, green: 0.92, blue: 0.97)]
        case .oliveHighland:
            return isDark
                ? [Color(red: 0.12, green: 0.15, blue: 0.11), Color(red: 0.17, green: 0.20, blue: 0.14)]
                : [Color(red: 0.95, green: 0.96, blue: 0.91), Color(red: 0.90, green: 0.92, blue: 0.84)]
        case .silverRain:
            return isDark
                ? [Color(red: 0.11, green: 0.14, blue: 0.18), Color(red: 0.15, green: 0.18, blue: 0.23)]
                : [Color(red: 0.92, green: 0.94, blue: 0.97), Color(red: 0.88, green: 0.91, blue: 0.95)]
        case .andalusDawn:
            return isDark
                ? [Color(red: 0.18, green: 0.12, blue: 0.12), Color(red: 0.24, green: 0.16, blue: 0.14)]
                : [Color(red: 0.99, green: 0.94, blue: 0.91), Color(red: 0.97, green: 0.88, blue: 0.82)]
        case .warmParchment:
            return isDark
                ? [Color(red: 0.16, green: 0.14, blue: 0.11), Color(red: 0.20, green: 0.17, blue: 0.13)]
                : [Color(red: 0.98, green: 0.95, blue: 0.89), Color(red: 0.94, green: 0.89, blue: 0.80)]
        case .sakinaBlossom:
            return isDark
                ? [Color(red: 0.17, green: 0.12, blue: 0.16), Color(red: 0.22, green: 0.15, blue: 0.19)]
                : [Color(red: 0.98, green: 0.93, blue: 0.95), Color(red: 0.97, green: 0.89, blue: 0.90)]
        case .cypressValley:
            return isDark
                ? [Color(red: 0.08, green: 0.13, blue: 0.14), Color(red: 0.12, green: 0.18, blue: 0.18)]
                : [Color(red: 0.90, green: 0.95, blue: 0.94), Color(red: 0.84, green: 0.91, blue: 0.89)]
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
        case .reflective: return "moon.stars"
        case .tired: return "cloud"
        case .heavy: return "cloud.drizzle"
        }
    }

    var tintColor: Color {
        switch self {
        case .peaceful: return Color(red: 0.24, green: 0.58, blue: 0.48)
        case .grateful: return Color(red: 0.82, green: 0.58, blue: 0.30)
        case .hopeful: return Color(red: 0.32, green: 0.56, blue: 0.78)
        case .reflective: return Color(red: 0.46, green: 0.45, blue: 0.74)
        case .tired: return Color(red: 0.48, green: 0.56, blue: 0.65)
        case .heavy: return Color(red: 0.64, green: 0.46, blue: 0.56)
        }
    }

    func resolvedTint(isDark: Bool) -> Color {
        switch self {
        case .peaceful:
            return isDark ? Color(red: 0.44, green: 0.78, blue: 0.64) : Color(red: 0.20, green: 0.54, blue: 0.44)
        case .grateful:
            return isDark ? Color(red: 0.94, green: 0.74, blue: 0.46) : Color(red: 0.76, green: 0.50, blue: 0.22)
        case .hopeful:
            return isDark ? Color(red: 0.58, green: 0.76, blue: 0.94) : Color(red: 0.24, green: 0.50, blue: 0.74)
        case .reflective:
            return isDark ? Color(red: 0.70, green: 0.68, blue: 0.94) : Color(red: 0.40, green: 0.38, blue: 0.68)
        case .tired:
            return isDark ? Color(red: 0.68, green: 0.76, blue: 0.84) : Color(red: 0.42, green: 0.50, blue: 0.60)
        case .heavy:
            return isDark ? Color(red: 0.82, green: 0.66, blue: 0.74) : Color(red: 0.56, green: 0.38, blue: 0.48)
        }
    }

    var defaultValence: Double {
        switch self {
        case .heavy: return -0.88
        case .tired: return -0.46
        case .reflective: return -0.18
        case .peaceful: return 0.34
        case .hopeful: return 0.66
        case .grateful: return 0.92
        }
    }

    static func from(valence: Double) -> DailyJournalMood? {
        guard abs(valence) >= 0.045 else { return nil }
        if valence <= -0.64 { return .heavy }
        if valence <= -0.30 { return .tired }
        if valence < 0.0 { return .reflective }
        if valence < 0.44 { return .peaceful }
        if valence < 0.76 { return .hopeful }
        return .grateful
    }

    /// Empathetic, understated continuous nuance label (never blunt or harsh).
    static func gentleNuanceLabel(for valence: Double, lang: AppLanguage) -> String {
        if abs(valence) < 0.06 {
            switch lang {
            case .indonesian: return "Netral"
            case .dutch: return "Neutraal"
            case .french: return "Neutre"
            case .german: return "Neutral"
            case .chinese: return "平和"
            case .japanese: return "ニュートラル"
            default: return "Neutral"
            }
        } else if valence <= -0.66 {
            switch lang {
            case .indonesian: return "Butuh Jeda"
            case .dutch: return "Rust nodig"
            case .french: return "Besoin de pause"
            case .german: return "Ruhe suchend"
            case .chinese: return "需要静养"
            case .japanese: return "休息が必要"
            default: return "Needs Quiet"
            }
        } else if valence <= -0.30 {
            switch lang {
            case .indonesian: return "Kurang Ringan"
            case .dutch: return "Vermoeid"
            case .french: return "Un peu las"
            case .german: return "Etwas müde"
            case .chinese: return "略感疲惫"
            case .japanese: return "少し疲れ気味"
            default: return "Unwinding"
            }
        } else if valence < 0.0 {
            switch lang {
            case .indonesian: return "Hening"
            case .dutch: return "Stil"
            case .french: return "Pensif"
            case .german: return "Still"
            case .chinese: return "沉思"
            case .japanese: return "静思"
            default: return "Pensive"
            }
        } else if valence < 0.38 {
            switch lang {
            case .indonesian: return "Teduh"
            case .dutch: return "Kalm"
            case .french: return "Paisible"
            case .german: return "Ruhig"
            case .chinese: return "安宁"
            case .japanese: return "穏やか"
            default: return "Calm"
            }
        } else if valence < 0.74 {
            switch lang {
            case .indonesian: return "Lapang"
            case .dutch: return "Hoopvol"
            case .french: return "Serein"
            case .german: return "Zuversichtlich"
            case .chinese: return "舒朗"
            case .japanese: return "晴れやか"
            default: return "Bright"
            }
        } else {
            switch lang {
            case .indonesian: return "Penuh Syukur"
            case .dutch: return "Dankbaar"
            case .french: return "Reconnaissant"
            case .german: return "Dankbar"
            case .chinese: return "心怀感恩"
            case .japanese: return "感謝に満ちた"
            default: return "Grateful"
            }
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
    var atmosphere: JournalPaperAtmosphere
    var quotedVerses: [QuotedVerse]
    var blocks: [JournalContentBlock]
    var checklistTitles: [String: String]
    var isPinned: Bool
    var isLocked: Bool
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?

    init(
        id: UUID = UUID(),
        title: String = "",
        body: String = "",
        tags: [String] = [],
        tint: VerseHighlightColor = .none,
        paperStyle: JournalPaperStyle = .plain,
        atmosphere: JournalPaperAtmosphere = .none,
        quotedVerses: [QuotedVerse] = [],
        blocks: [JournalContentBlock]? = nil,
        checklistTitles: [String: String] = [:],
        isPinned: Bool = false,
        isLocked: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        deletedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.tags = tags
        self.tint = tint
        self.paperStyle = paperStyle
        self.atmosphere = atmosphere
        self.quotedVerses = quotedVerses
        self.blocks = blocks ?? Self.buildInitialBlocks(body: body, quotes: quotedVerses)
        self.checklistTitles = checklistTitles
        self.isPinned = isPinned
        self.isLocked = isLocked
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }

    func remainingTrashDays(from now: Date = Date()) -> Int {
        let elapsed = max(0.0, now.timeIntervalSince(deletedAt ?? now))
        let daysElapsed = Int(floor(elapsed / 86_400.0))
        return max(1, 30 - daysElapsed)
    }

    func checklistTitle(for blockID: UUID) -> String {
        checklistTitles[blockID.uuidString] ?? ""
    }

    mutating func setChecklistTitle(_ raw: String, for blockID: UUID) {
        if raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && raw.isEmpty {
            checklistTitles.removeValue(forKey: blockID.uuidString)
        } else {
            checklistTitles[blockID.uuidString] = raw
        }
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
            case .timestamp, .voiceNote:
                break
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

    var voiceNoteFileNames: [String] {
        blocks.compactMap {
            if case .voiceNote(_, let name, _, _) = $0 { return name }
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
            || checklistTitles.values.contains(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
            || blocks.contains(where: { block in
                switch block {
                case .text(_, let t, _): return !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                case .checklist(_, let items):
                    return items.contains { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                case .quote, .photo, .timestamp, .voiceNote: return true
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
        case id, title, body, tags, tint, paperStyle, atmosphere, quotedVerses, blocks, checklistTitles, isPinned, isLocked, createdAt, updatedAt, deletedAt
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
        self.atmosphere = (try? c.decode(JournalPaperAtmosphere.self, forKey: .atmosphere)) ?? .none
        let decodedQuotes = (try? c.decode([QuotedVerse].self, forKey: .quotedVerses)) ?? []
        self.quotedVerses = decodedQuotes
        if let savedBlocks = try? c.decode([JournalContentBlock].self, forKey: .blocks), !savedBlocks.isEmpty {
            self.blocks = savedBlocks
        } else {
            self.blocks = Self.buildInitialBlocks(body: decodedBody, quotes: decodedQuotes)
        }
        self.checklistTitles = (try? c.decode([String: String].self, forKey: .checklistTitles)) ?? [:]
        self.isPinned = (try? c.decode(Bool.self, forKey: .isPinned)) ?? false
        self.isLocked = (try? c.decode(Bool.self, forKey: .isLocked)) ?? false
        let now = Date()
        self.createdAt = (try? c.decode(Date.self, forKey: .createdAt)) ?? now
        self.updatedAt = (try? c.decode(Date.self, forKey: .updatedAt)) ?? self.createdAt
        self.deletedAt = try? c.decodeIfPresent(Date.self, forKey: .deletedAt)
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
        let matchesActiveLanguage: Bool = {
            switch (self, uiLanguage) {
            case (.translationEN, .english),
                 (.translationID, .indonesian),
                 (.translationNL, .dutch),
                 (.translationFR, .french),
                 (.translationDE, .german),
                 (.translationZH, .chinese),
                 (.translationJA, .japanese):
                return true
            default:
                return false
            }
        }()
        if matchesActiveLanguage {
            return L.translationLabel(uiLanguage)
        }
        switch self {
        case .arabic: return L.matchArabic(uiLanguage)
        case .translationEN: return "EN"
        case .translationID: return "ID"
        case .translationNL: return "NL"
        case .translationFR: return "FR"
        case .translationDE: return "DE"
        case .translationZH: return "中文"
        case .translationJA: return "日本語"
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
    case habitSummary
    case themeAtelier
    case hijriCalendarSettings
    case tajwidGuide

    var id: String {
        switch self {
        case .reader(let r): return "reader-\(r.id)"
        case .surahContext(let c): return "surah-context-\(c.id)"
        case .prayerTimes: return "prayer-times-page"
        case .fastingAndQadha: return "fasting-qadha-page"
        case .adhkarDua: return "adhkar-dua-page"
        case .habitSummary: return "habit-summary-page"
        case .themeAtelier: return "theme-atelier-page"
        case .hijriCalendarSettings: return "hijri-calendar-settings-page"
        case .tajwidGuide: return "tajwid-guide-page"
        }
    }
}

// MARK: - Hifz / Muraja'ah Memorization Mode (Strictly Arabic-Only!)

enum HifzBlurMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case off
    case arabicOnly

    var id: String { rawValue }

    var isActive: Bool { self == .arabicOnly }

    var blursArabic: Bool { self == .arabicOnly }

    var blursTranslation: Bool { false }

    init?(rawValue: String) {
        switch rawValue {
        case "off", "":
            self = .off
        case "arabicOnly", "translationOnly", "both", "on":
            self = .arabicOnly
        default:
            return nil
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = (try? container.decode(String.self)) ?? "off"
        self = HifzBlurMode(rawValue: raw) ?? .off
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(self == .arabicOnly ? "arabicOnly" : "off")
    }

    func title(for language: AppLanguage) -> String {
        switch self {
        case .off:
            return L.m(language, en: "Off", id: "Nonaktif", nl: "Uit", fr: "Désactivé", de: "Aus", zh: "关闭", ja: "オフ")
        case .arabicOnly:
            return L.m(language, en: "On · Arabic", id: "Aktif · Arab", nl: "Aan · Arabisch", fr: "Activé · Arabe", de: "Ein · Arabisch", zh: "开启 · 阿文", ja: "オン · アラビア語")
        }
    }

    func shortBadge(for language: AppLanguage) -> String {
        switch self {
        case .off:
            return L.m(language, en: "Hifz Off", id: "Hifz Mati", nl: "Hifz uit", fr: "Hifz désactivé", de: "Hifz aus", zh: "背诵关闭", ja: "暗記オフ")
        case .arabicOnly:
            return L.m(language, en: "Hifz", id: "Hifz", nl: "Hifz", fr: "Hifz", de: "Hifz", zh: "背诵", ja: "ヒフズ")
        }
    }
}

enum HifzRevealStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case sequential
    case randomCloze

    var id: String { rawValue }

    func shortTitle(for language: AppLanguage) -> String {
        switch self {
        case .sequential:
            return L.m(language, en: "Swipe", id: "Urut", nl: "Volgorde", fr: "Séquentiel", de: "Der Reihe nach", zh: "顺序滑动", ja: "順番")
        case .randomCloze:
            return L.m(language, en: "Random", id: "Acak", nl: "Willekeurig", fr: "Aléatoire", de: "Zufällig", zh: "随机抽背", ja: "ランダム")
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
        switch self {
        case .wordByWord:
            return L.m(language, en: "Per Word", id: "Per Kata", nl: "Per woord", fr: "Mot à mot", de: "Wortweise", zh: "逐词释义", ja: "単語ごと")
        case .arabicAyahLine:
            return L.m(language, en: "Arabic", id: "Arab", nl: "Arabisch", fr: "Arabe", de: "Arabisch", zh: "阿文", ja: "アラビア語")
        case .off:
            return L.m(language, en: "Off", id: "Mati", nl: "Uit", fr: "Désactivé", de: "Aus", zh: "关闭", ja: "オフ")
        }
    }

    func subtitle(for language: AppLanguage) -> String {
        switch self {
        case .wordByWord:
            return L.m(
                language,
                en: "Active Arabic word with its meaning synchronized to recitation",
                id: "Kata Arab beserta arti katanya selaras dengan bacaan",
                nl: "Actief Arabisch woord met betekenis synchroon met recitatie",
                fr: "Mot arabe actif et son sens synchronisés avec la récitation",
                de: "Aktives arabisches Wort samt Bedeutung im Takt der Rezitation",
                zh: "当前诵读阿文词汇及释义同步显示",
                ja: "朗誦中のアラビア語単語と意味を同期表示"
            )
        case .arabicAyahLine:
            return L.m(
                language,
                en: "Smoothly flowing Arabic verse synchronized with recitation",
                id: "Teks ayat Arab berjalan mulus mengikuti tempo bacaan",
                nl: "Vloeiend scrollend Arabisch vers synchroon met de recitatie",
                fr: "Verset arabe défilant de façon fluide au rythme de la récitation",
                de: "Fließend mitlaufender arabischer Vers im Takt der Rezitation",
                zh: "阿拉伯语经文随诵读进度平滑连续滚动",
                ja: "朗誦に合わせて滑らかに流れるアラビア語テキスト"
            )
        case .off:
            return L.m(
                language,
                en: "Show Surah title & reciter info",
                id: "Tampilkan nama Surah & info Qari",
                nl: "Toon Soera-titel & reciteurinformatie",
                fr: "Afficher le titre de la Sourate et le récitateur",
                de: "Surenname & Rezitator anzeigen",
                zh: "显示章节名称与诵经家信息",
                ja: "スーラ名と読誦者情報を表示"
            )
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
            switch language {
            case .indonesian: return .kemenag
            default: return .ibnKathir
            }
        }
        return self
    }

    static var selectableEditions: [TafsirEdition] {
        [.ibnKathir, .jalalayn, .maarif, .kemenag]
    }

    func shortTitle(for language: AppLanguage) -> String {
        switch self {
        case .autoLanguage:
            return L.m(language, en: "Auto (By Language)", id: "Otomatis (Sesuai Bahasa)", nl: "Automatisch (op taal)", fr: "Auto (selon la langue)", de: "Automatisch (nach Sprache)", zh: "自动（按语言）", ja: "自動（言語に合わせる）")
        case .ibnKathir: return "Ibn Kathir"
        case .jalalayn: return "Al-Jalalayn"
        case .maarif: return "Ma'ariful Qur'an"
        case .kemenag: return "Kemenag RI"
        }
    }

    func fullTitle(for language: AppLanguage) -> String {
        switch self {
        case .autoLanguage:
            return L.m(language, en: "Auto · Ibn Kathir / Kemenag", id: "Otomatis · Kemenag RI / Ibn Kathir", nl: "Auto · Ibn Kathir / Kemenag", fr: "Auto · Ibn Kathir / Kemenag", de: "Auto · Ibn Kathir / Kemenag", zh: "自动 · 伊本·凯西尔 / Kemenag", ja: "自動 · イブン・カスィール / Kemenag")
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
        case .amiriQuran: return "Amiri"
        case .scheherazade: return "Scheherazade"
        case .systemNaskh: return "Damascus"
        }
    }

    func subtitle(for language: AppLanguage) -> String {
        switch self {
        case .amiriQuran:
            return L.m(language, en: "Standard Uthmani Mushaf script", id: "Khat Mushaf Utsmani standar", nl: "Standaard Uthmani Mushaf-schrift", fr: "Écriture standard du Mushaf Uthmani", de: "Standard-Uthmani-Mushaf-Schrift", zh: "标准奥斯曼定本阿文字体", ja: "標準的なウスマーン・ムスハフ書体")
        case .scheherazade:
            return L.m(language, en: "Extended Naskh for easier reading", id: "Khat Naskh lebih lebar & jelas", nl: "Ruimer Naskh voor makkelijk lezen", fr: "Naskh espacé pour une lecture nette", de: "Weites Naskh für klares Lesen", zh: "字距更宽的清晰纳斯赫体", ja: "読みやすい広めのナスフ書体")
        case .systemNaskh:
            return L.m(language, en: "Built-in iOS Arabic Naskh font", id: "Font Arab bawaan iOS", nl: "Ingebouwd iOS Arabisch lettertype", fr: "Police arabe intégrée d’iOS", de: "Integrierte arabische iOS-Schrift", zh: "iOS 系统内置阿拉伯语字体", ja: "iOS 標準のアラビア語書体")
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
        switch self {
        case .alafasy:
            return L.m(language, en: "Kuwait · 128 kbps", id: "Kuwait · 128 kbps", nl: "Koeweit · 128 kbps", fr: "Koweït · 128 kbps", de: "Kuwait · 128 kbps", zh: "科威特 · 128 kbps", ja: "クウェート · 128 kbps")
        case .husary:
            return L.m(language, en: "Tartil · 128 kbps", id: "Tartil · 128 kbps", nl: "Tartil · 128 kbps", fr: "Tartil · 128 kbps", de: "Tartil · 128 kbps", zh: "标准慢诵 · 128 kbps", ja: "タルティール · 128 kbps")
        case .minshawy:
            return L.m(language, en: "Murattal · 128 kbps", id: "Murattal · 128 kbps", nl: "Murattal · 128 kbps", fr: "Murattal · 128 kbps", de: "Murattal · 128 kbps", zh: "标准诵读 · 128 kbps", ja: "ムラッタル · 128 kbps")
        case .sudais:
            return L.m(language, en: "Masjid al-Haram · 192 kbps", id: "Masjidil Haram · 192 kbps", nl: "Masjid al-Haram · 192 kbps", fr: "Masjid al-Haram · 192 kbps", de: "Masjid al-Haram · 192 kbps", zh: "麦加禁寺 · 192 kbps", ja: "マスジド・ハラーム · 192 kbps")
        case .abdulBasit:
            return L.m(language, en: "Egypt · 64 kbps", id: "Mesir · 64 kbps", nl: "Egypte · 64 kbps", fr: "Égypte · 64 kbps", de: "Ägypten · 64 kbps", zh: "埃及 · 64 kbps", ja: "エジプト · 64 kbps")
        case .ghamadi:
            return L.m(language, en: "Data saver · 40 kbps", id: "Hemat kuota · 40 kbps", nl: "Zuinig verbruik · 40 kbps", fr: "Flux léger · 40 kbps", de: "Datensparend · 40 kbps", zh: "省流版 · 40 kbps", ja: "軽量版 · 40 kbps")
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
        if rawValue == 0 {
            return L.m(language, en: "Off", id: "Mati", nl: "Uit", fr: "Désactivé", de: "Aus", zh: "关闭", ja: "オフ")
        }
        return L.m(
            language,
            en: "\(rawValue) min",
            id: "\(rawValue) mnt",
            nl: "\(rawValue) min",
            fr: "\(rawValue) min",
            de: "\(rawValue) Min",
            zh: "\(rawValue) 分钟",
            ja: "\(rawValue) 分"
        )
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
        switch self {
        case .kemenagMabims:
            return "Umm al-Qura / MABIMS"
        case .hisabMuhammadiyah:
            return L.m(lang, en: "Global Hisab", id: "Hisab Global", nl: "Globale Hisab", fr: "Hisab global", de: "Globaler Hisab", zh: "天文历算", ja: "天文計算")
        case .rukyatLocal:
            return L.m(lang, en: "Local Hilal", id: "Rukyat Hilal", nl: "Lokale Hilal", fr: "Hilal local", de: "Lokale Hilal", zh: "新月观测", ja: "現地新月")
        }
    }
}

enum HomeSmartWidgetKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case prayerSky
    case dailyVerse
    case adhkar
    case fasting
    case qibla
    case khatam

    var id: String { rawValue }

    var systemIcon: String {
        switch self {
        case .prayerSky: return "sun.max.fill"
        case .dailyVerse: return "quote.opening"
        case .adhkar: return "circle.dotted"
        case .fasting: return "moon.stars"
        case .qibla: return "location.north.line"
        case .khatam: return "chart.pie"
        }
    }

    func title(for lang: AppLanguage, isRamadan: Bool = false) -> String {
        switch (self, lang) {
        case (.prayerSky, .indonesian): return "Waktu Sholat"
        case (.prayerSky, .dutch): return "Gebedstijden"
        case (.prayerSky, .french): return "Heures de prière"
        case (.prayerSky, .german): return "Gebetszeiten"
        case (.prayerSky, .chinese): return "礼拜时间"
        case (.prayerSky, .japanese): return "礼拝時刻"
        case (.prayerSky, _): return "Prayer Times"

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
        []
    }
}

enum AgendaRepeatRule: String, CaseIterable, Identifiable, Codable, Sendable {
    case once
    case daily
    case friday
    case monThu
    case weekdays

    var id: String { rawValue }

    var isRecurring: Bool { self != .once }

    func title(for l: AppLanguage) -> String {
        switch self {
        case .once:
            return L.m(l, en: "Once", id: "Sekali", nl: "Eenmalig", fr: "Une fois", de: "Einmalig", zh: "单次", ja: "1回のみ")
        case .daily:
            return L.m(l, en: "Every Day", id: "Setiap Hari", nl: "Elke dag", fr: "Chaque jour", de: "Täglich", zh: "每天", ja: "毎日")
        case .friday:
            return L.m(l, en: "Every Friday", id: "Setiap Jumat", nl: "Elke vrijdag", fr: "Chaque vendredi", de: "Jeden Freitag", zh: "每周五", ja: "毎週金曜")
        case .monThu:
            return L.m(l, en: "Mon & Thu", id: "Senin & Kamis", nl: "Ma & Do", fr: "Lun & Jeu", de: "Mo & Do", zh: "周一与周四", ja: "月曜・木曜")
        case .weekdays:
            return L.m(l, en: "Weekdays", id: "Senin–Jumat", nl: "Werkdagen", fr: "Lun–Ven", de: "Werktags", zh: "工作日", ja: "平日")
        }
    }

    func shortBadge(for l: AppLanguage) -> String {
        switch self {
        case .once: return ""
        case .daily:
            return L.m(l, en: "Daily", id: "Harian", nl: "Dagelijks", fr: "Quotidien", de: "Täglich", zh: "每日", ja: "毎日")
        case .friday:
            return L.m(l, en: "Fri", id: "Jumat", nl: "Vr", fr: "Ven", de: "Fr", zh: "周五", ja: "金曜")
        case .monThu:
            return L.m(l, en: "Mon·Thu", id: "Sen·Kam", nl: "Ma·Do", fr: "Lun·Jeu", de: "Mo·Do", zh: "一·四", ja: "月·木")
        case .weekdays:
            return L.m(l, en: "Mon–Fri", id: "Sen–Jum", nl: "Ma–Vr", fr: "Lun–Ven", de: "Mo–Fr", zh: "工作日", ja: "平日")
        }
    }

    func matches(date: Date, anchorDate: Date, calendar cal: Calendar = .current) -> Bool {
        let dayStart = cal.startOfDay(for: date)
        let anchorStart = cal.startOfDay(for: anchorDate)
        guard dayStart >= anchorStart else { return false }
        let wd = cal.component(.weekday, from: dayStart) // 1 = Sun, 2 = Mon, ... 6 = Fri, 7 = Sat
        switch self {
        case .once:
            return dayStart == anchorStart
        case .daily:
            return true
        case .friday:
            return wd == 6
        case .monThu:
            return wd == 2 || wd == 5
        case .weekdays:
            return (2...6).contains(wd)
        }
    }
}

enum AgendaLinkedHabit: String, CaseIterable, Identifiable, Codable, Sendable {
    case charity
    case quran
    case fasting
    case adhkar
    case journal

    var id: String { rawValue }

    var systemIcon: String {
        switch self {
        case .charity: return "heart"
        case .quran: return "book"
        case .fasting: return "moon.stars"
        case .adhkar: return "circle.dotted"
        case .journal: return "square.and.pencil"
        }
    }

    func title(for l: AppLanguage) -> String {
        switch self {
        case .charity:
            return L.m(l, en: "Charity", id: "Sedekah", nl: "Sadaqah", fr: "Sadaqa", de: "Sadaqa", zh: "施舍", ja: "喜捨")
        case .quran:
            return L.m(l, en: "Quran Reading", id: "Tilawah Qur'an", nl: "Koran lezen", fr: "Lecture Coran", de: "Qur'an lesen", zh: "诵读古兰", ja: "クルアーン読誦")
        case .fasting:
            return L.m(l, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食")
        case .adhkar:
            return L.m(l, en: "Adhkar & Tasbih", id: "Dzikir & Tasbih", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "赞词", ja: "ズィクル")
        case .journal:
            return L.m(l, en: "Journal", id: "Jurnal", nl: "Dagboek", fr: "Journal", de: "Journal", zh: "札记", ja: "ジャーナル")
        }
    }

    func openActionLabel(for l: AppLanguage) -> String {
        switch self {
        case .charity:
            return L.m(l, en: "Charity", id: "Sedekah", nl: "Sadaqah", fr: "Sadaqa", de: "Sadaqa", zh: "施舍", ja: "喜捨")
        case .quran:
            return L.m(l, en: "Read", id: "Baca", nl: "Lees", fr: "Lire", de: "Lesen", zh: "诵读", ja: "読む")
        case .fasting:
            return L.m(l, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食")
        case .adhkar:
            return L.m(l, en: "Adhkar", id: "Dzikir", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "赞词", ja: "ズィクル")
        case .journal:
            return L.m(l, en: "Write", id: "Tulis", nl: "Schrijf", fr: "Écrire", de: "Notiz", zh: "写札记", ja: "書く")
        }
    }

    static func infer(from rawTitle: String) -> (habit: AgendaLinkedHabit?, repeatRule: AgendaRepeatRule?) {
        let low = rawTitle.lowercased()
        guard low.count >= 3 else { return (nil, nil) }

        var inferredRepeat: AgendaRepeatRule? = nil
        if low.contains("senin") && low.contains("kamis") || low.contains("mon") && low.contains("thu") {
            inferredRepeat = .monThu
        } else if low.contains("jumat") || low.contains("jum'at") || low.contains("jumuah") || low.contains("friday") || low.contains("kahf") {
            inferredRepeat = .friday
        } else if low.contains("rutin") || low.contains("setiap hari") || low.contains("harian") || low.contains("subuh") || low.contains("daily") || low.contains("every day") {
            inferredRepeat = .daily
        }

        if low.contains("sedekah") || low.contains("sadaq") || low.contains("infaq") || low.contains("infak") || low.contains("charity") || low.contains("donasi") || low.contains("zakat") || low.contains("wakaf") {
            return (.charity, inferredRepeat)
        }
        if low.contains("puasa") || low.contains("shaum") || low.contains("fasting") || low.contains("ayyamul") || low.contains("qadha") {
            return (.fasting, inferredRepeat)
        }
        if low.contains("mulk") || low.contains("kahf") || low.contains("yasin") || low.contains("waqi") || low.contains("tilawah") || low.contains("muraja") || low.contains("hafalan") || low.contains("hifz") || low.contains("juz") || low.contains("surah") || low.contains("quran") || low.contains("qur'an") {
            return (.quran, inferredRepeat)
        }
        if low.contains("dzikir") || low.contains("zikir") || low.contains("adhkar") || low.contains("tasbih") || low.contains("istighfar") || low.contains("shalawat") || low.contains("sholawat") || low.contains("matsurat") {
            return (.adhkar, inferredRepeat)
        }
        if low.contains("jurnal") || low.contains("journal") || low.contains("muhasabah") || low.contains("refleksi") {
            return (.journal, inferredRepeat)
        }
        return (nil, inferredRepeat)
    }
}

struct AgendaTaskItem: Codable, Identifiable, Equatable, Sendable {
    var id: UUID
    var title: String
    var notes: String
    var isCompleted: Bool
    var isPriority: Bool
    var scheduledHour: Int?
    var scheduledMinute: Int?
    var reminderEnabled: Bool
    var reminderLeadMinutes: Int
    var repeatRule: AgendaRepeatRule
    var linkedHabit: AgendaLinkedHabit?
    var completedDateKeys: Set<String>
    var skippedDateKeys: Set<String>
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        isCompleted: Bool = false,
        isPriority: Bool = false,
        scheduledHour: Int? = nil,
        scheduledMinute: Int? = nil,
        reminderEnabled: Bool = false,
        reminderLeadMinutes: Int = 0,
        repeatRule: AgendaRepeatRule = .once,
        linkedHabit: AgendaLinkedHabit? = nil,
        completedDateKeys: Set<String> = [],
        skippedDateKeys: Set<String> = [],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.isCompleted = isCompleted
        self.isPriority = isPriority
        self.scheduledHour = scheduledHour
        self.scheduledMinute = scheduledMinute
        self.reminderEnabled = reminderEnabled
        self.reminderLeadMinutes = reminderLeadMinutes
        self.repeatRule = repeatRule
        self.linkedHabit = linkedHabit
        self.completedDateKeys = completedDateKeys
        self.skippedDateKeys = skippedDateKeys
        self.createdAt = createdAt
    }

    var hasScheduledTime: Bool {
        scheduledHour != nil && scheduledMinute != nil
    }

    var formattedTimeBadge: String? {
        guard let h = scheduledHour, let m = scheduledMinute else { return nil }
        return String(format: "%02d:%02d", min(23, max(0, h)), min(59, max(0, m)))
    }

    func isCompleted(on dateKey: String, isAnchorDate: Bool) -> Bool {
        if completedDateKeys.contains(dateKey) { return true }
        if repeatRule == .once && isAnchorDate { return isCompleted }
        return false
    }

    enum CodingKeys: String, CodingKey {
        case id, title, notes, isCompleted, isPriority, scheduledHour, scheduledMinute, reminderEnabled, reminderLeadMinutes, repeatRule, linkedHabit, completedDateKeys, skippedDateKeys, createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        self.title = (try? c.decode(String.self, forKey: .title)) ?? ""
        self.notes = (try? c.decodeIfPresent(String.self, forKey: .notes)) ?? ""
        self.isCompleted = (try? c.decode(Bool.self, forKey: .isCompleted)) ?? false
        let legacyPriority = (try? c.decode(Bool.self, forKey: .isPriority)) ?? false
        self.isPriority = legacyPriority
        self.scheduledHour = try? c.decodeIfPresent(Int.self, forKey: .scheduledHour)
        self.scheduledMinute = try? c.decodeIfPresent(Int.self, forKey: .scheduledMinute)
        self.reminderEnabled = (try? c.decodeIfPresent(Bool.self, forKey: .reminderEnabled)) ?? legacyPriority
        self.reminderLeadMinutes = (try? c.decodeIfPresent(Int.self, forKey: .reminderLeadMinutes)) ?? 0
        self.repeatRule = (try? c.decodeIfPresent(AgendaRepeatRule.self, forKey: .repeatRule)) ?? .once
        self.linkedHabit = try? c.decodeIfPresent(AgendaLinkedHabit.self, forKey: .linkedHabit)
        self.completedDateKeys = (try? c.decodeIfPresent(Set<String>.self, forKey: .completedDateKeys)) ?? []
        self.skippedDateKeys = (try? c.decodeIfPresent(Set<String>.self, forKey: .skippedDateKeys)) ?? []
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
        case .jumuah: return "sun.max"
        case .ramadan, .laylatulQadr, .nuzululQuran: return "moon.stars"
        case .eidAlFitr, .eidAlAdha: return "sparkles"
        case .dayOfArafah: return "sun.horizon"
        case .islamicNewYear, .dayOfAshura: return "moon"
        case .mawlidNabi: return "sun.horizon"
        case .israMiraj: return "moon.stars"
        }
    }

    func menuTitle(for lang: AppLanguage) -> String {
        switch self {
        case .jumuah:
            return L.m(lang, en: "Jumu'ah (Friday)", id: "Hari Jum'at (Sayyidul Ayyam)", nl: "Jumu'ah (Vrijdag)", fr: "Joumou'a (Vendredi)", de: "Jumu'ah (Freitag)", zh: "主麻日（星期五）", ja: "ジュムア（金曜日）")
        case .ramadan:
            return L.m(lang, en: "1st of Ramadan", id: "Awal Ramadhan", nl: "1 Ramadan", fr: "1er Ramadan", de: "1. Ramadan", zh: "斋月首日", ja: "ラマダン初日")
        case .laylatulQadr:
            return L.m(lang, en: "Laylatul Qadr (Odd Nights)", id: "Malam Lailatul Qadr", nl: "Laylatul Qadr (Oneven nachten)", fr: "Laylat al-Qadr (Nuits impaires)", de: "Laylatul Qadr (Ungerade Nächte)", zh: "盖德尔夜（后十夜单数夜）", ja: "ライラトル・カドル（奇数夜）")
        case .nuzululQuran:
            return L.m(lang, en: "Nuzulul Qur'an (17 Ramadan)", id: "Nuzulul Qur'an (17 Ramadhan)", nl: "Nuzulul Qur'an (17 Ramadan)", fr: "Révélation du Coran (17 Ramadan)", de: "Herabsendung des Qur'an (17. Ramadan)", zh: "古兰经降示夜（斋月17日）", ja: "クルアーン啓示記念（ラマダン17日）")
        case .eidAlFitr:
            return L.m(lang, en: "Eid al-Fitr (1 Shawwal)", id: "Idul Fitri (1 Syawal)", nl: "Eid al-Fitr (1 Shawwal)", fr: "Aïd al-Fitr (1 Chawwal)", de: "Eid al-Fitr (1. Schawwal)", zh: "开斋节（闪瓦鲁月1日）", ja: "イード・アル＝フィトル")
        case .dayOfArafah:
            return L.m(lang, en: "Day of 'Arafah (9 Dhu al-Hijjah)", id: "Hari Arafah (9 Dzulhijjah)", nl: "Dag van 'Arafah (9 Dhu al-Hijjah)", fr: "Jour d’Arafat (9 Dhou al-Hijja)", de: "Tag von 'Arafah (9. Dhu l-Hiddscha)", zh: "阿拉法特日（朝觐月9日）", ja: "アラファの日（ズー・アル＝ヒッジャ9日）")
        case .eidAlAdha:
            return L.m(lang, en: "Eid al-Adha (10 Dhu al-Hijjah)", id: "Idul Adha (10 Dzulhijjah)", nl: "Eid al-Adha (10 Dhu al-Hijjah)", fr: "Aïd al-Adha (10 Dhou al-Hijja)", de: "Eid al-Adha (10. Dhu l-Hiddscha)", zh: "古尔邦节（朝觐月10日）", ja: "イード・アル＝アドハー")
        case .islamicNewYear:
            return L.m(lang, en: "Islamic New Year (1 Muharram)", id: "Tahun Baru Hijriah (1 Muharram)", nl: "Islamitisch Nieuwjaar (1 Muharram)", fr: "Nouvel An hégirien (1 Mouharram)", de: "Islamisches Neujahr (1. Muharram)", zh: "伊斯兰历新年（穆哈兰姆月1日）", ja: "ヒジュラ暦新年（ムハッラム1日）")
        case .dayOfAshura:
            return L.m(lang, en: "Day of 'Ashura (10 Muharram)", id: "Hari 'Asyura (10 Muharram)", nl: "Dag van 'Ashura (10 Muharram)", fr: "Jour d’Achoura (10 Mouharram)", de: "Tag von 'Aschura (10. Muharram)", zh: "阿舒拉日（穆哈兰姆月10日）", ja: "アーシューラーの日（ムハッラム10日）")
        case .mawlidNabi:
            return L.m(lang, en: "12 Rabi' al-Awwal", id: "Maulid Nabi (12 Rabiul Awal)", nl: "12 Rabi' al-Awwal", fr: "12 Rabi' al-Awwal", de: "12. Rabi' al-Awwal", zh: "圣纪日（伊历三月十二日）", ja: "ラビー・アル＝アウワル12日")
        case .israMiraj:
            return L.m(lang, en: "Isra' & Mi'raj (27 Rajab)", id: "Isra Mi'raj (27 Rajab)", nl: "Isra' & Mi'raj (27 Rajab)", fr: "Isra' & Mi'raj (27 Rajab)", de: "Isra' & Mi'raj (27. Radschab)", zh: "夜行登霄节（莱哲卜月27日）", ja: "イスラー・ミウラージュ（ラジャブ27日）")
        }
    }

    func headline(for lang: AppLanguage) -> String {
        switch self {
        case .jumuah:
            return L.m(lang, en: "Blessed Jumu'ah · Sayyidul Ayyam", id: "Jum'at Berkah · Sayyidul Ayyam", nl: "Gezegende Jumu'ah", fr: "Joumou'a bénie", de: "Gesegneter Freitag · Jumu'ah", zh: "吉庆主麻日", ja: "祝福された金曜日 · ジュムア")
        case .ramadan:
            return L.m(lang, en: "Ramadan Mubarak", id: "Selamat Memasuki Bulan Ramadhan", nl: "Ramadan Mubarak", fr: "Ramadan Moubarak", de: "Ramadan Mubarak", zh: "斋月吉庆 · Ramadan Mubarak", ja: "ラマダン・ムバーラク")
        case .laylatulQadr:
            return L.m(lang, en: "Seeking the Night of Decree", id: "Menjemput Kemuliaan Lailatul Qadr", nl: "Op zoek naar Laylatul Qadr", fr: "À la recherche de la Nuit du Destin", de: "Die Nacht der Bestimmung suchen", zh: "寻觅尊贵的盖德尔之夜", ja: "みいつ（カドル）の夜を求めて")
        case .nuzululQuran:
            return L.m(lang, en: "Night of the Qur'an's Revelation", id: "Malam Turunnya Al-Qur'an", nl: "Nacht van de openbaring van de Koran", fr: "Nuit de la révélation du Coran", de: "Nacht der Herabsendung des Qur'an", zh: "古兰经降示纪念之夜", ja: "クルアーン啓示の夜")
        case .eidAlFitr:
            return L.m(lang, en: "Taqabbalallahu Minna wa Minkum", id: "Selamat Hari Raya Idul Fitri", nl: "Gezegend Eid al-Fitr", fr: "Aïd al-Fitr Moubarak", de: "Gesegnetes Eid al-Fitr", zh: "开斋节吉庆 · 祈主悦纳善功", ja: "イード・アル＝フィトル・ムバーラク")
        case .dayOfArafah:
            return L.m(lang, en: "The Best Day of Supplication", id: "Hari Arafah · Puncak Doa & Munajat", nl: "De beste dag voor smeekbeden", fr: "Le meilleur jour d’invocation", de: "Der beste Tag des Bittgebets", zh: "阿拉法特日 · 最尊贵的祈祷之日", ja: "アラファの日 · 最良の祈りの日")
        case .eidAlAdha:
            return L.m(lang, en: "Blessed Eid of Devotion & Sacrifice", id: "Selamat Hari Raya Idul Adha", nl: "Gezegend Eid al-Adha", fr: "Aïd al-Adha Moubarak", de: "Gesegnetes Eid al-Adha", zh: "古尔邦节吉庆 · 虔敬与奉献", ja: "イード・アル＝アドハー・ムバーラク")
        case .islamicNewYear:
            return L.m(lang, en: "A New Hijri Year of Reflection", id: "Selamat Tahun Baru Islam", nl: "Een nieuw Hijri-jaar van bezinning", fr: "Une nouvelle année hégirienne de méditation", de: "Ein neues Hijri-Jahr der Besinnung", zh: "新伊历年 · 省思与启程", ja: "新しいヒジュラ暦の始まり")
        case .dayOfAshura:
            return L.m(lang, en: "Day of Gratitude & Sunnah Fasting", id: "Hari 'Asyura · Puasa & Syukur", nl: "Dag van dankbaarheid & Sunnah-vasten", fr: "Jour de gratitude & de jeûne sounnah", de: "Tag der Dankbarkeit & des Sunnah-Fastens", zh: "阿舒拉日 · 感恩与副功斋戒", ja: "アーシューラー · 感謝とスンナ断食の日")
        case .mawlidNabi:
            return L.m(lang, en: "Sending Salawat Upon the Messenger ﷺ", id: "Memperbanyak Shalawat Nabi ﷺ", nl: "Salawat over de Boodschapper ﷺ", fr: "Multiplier les prières sur le Messager ﷺ", de: "Segenswünsche auf den Gesandten ﷺ", zh: "赞颂先知穆罕默德 ﷺ", ja: "預言者ムハンマド ﷺ への祝福の祈り")
        case .israMiraj:
            return L.m(lang, en: "The Night Journey & Gift of Prayer", id: "Isra Mi'raj · Hadiah Sholat Lima Waktu", nl: "De Nachtreis & het geschenk van het gebed", fr: "Le Voyage nocturne & le don de la prière", de: "Die Nachtreise & das Geschenk des Gebets", zh: "夜行登霄与五番拜功之礼", ja: "夜の旅と五回の礼拝の賜物")
        }
    }

    func message(for lang: AppLanguage, hijriDate: String) -> String {
        switch self {
        case .jumuah:
            return L.m(lang, en: "Read Surah Al-Kahf and send Salawat today.", id: "Baca Surah Al-Kahfi dan perbanyak shalawat hari ini.", nl: "Lees Soera Al-Kahf en spreek vandaag Salawat uit.", fr: "Lisez Sourate Al-Kahf et multipliez les prières sur le Prophète.", de: "Lesen Sie Sure Al-Kahf und sprechen Sie heute Salawat.", zh: "今日宜诵读《山洞章》并多诵赞圣词。", ja: "今日は洞窟章（アル＝カフフ）を読み、サラワートを捧げましょう。")
        case .ramadan:
            return L.m(lang, en: "The month in which the Qur'an was revealed as guidance and clarity for mankind.", id: "Bulan diturunkannya Al-Qur'an sebagai petunjuk dan penjelas bagi manusia.", nl: "De maand waarin de Koran werd geopenbaard als leiding en verduidelijking voor de mensheid.", fr: "Le mois au cours duquel le Coran a été révélé comme guidée et clarté pour l’humanité.", de: "Der Monat, in dem der Qur'an als Rechtleitung und Klarheit für die Menschen herabgesandt wurde.", zh: "古兰经在此月降示，作为世人的引导与明证。", ja: "人々への導きと明証としてクルアーンが下された祝福の月。")
        case .laylatulQadr:
            return L.m(lang, en: "An odd night of the last ten. Increase recitation and du'a.", id: "Malam ganjil sepuluh terakhir. Perbanyak tilawah dan doa.", nl: "Een oneven nacht van de laatste tien. Vermeerder recitatie en du'a.", fr: "Une nuit impaire des dix derniers jours. Multipliez récitation et invocations.", de: "Eine ungerade Nacht der letzten zehn Tage. Vermehren Sie Rezitation und Du'a.", zh: "斋月后十夜的单数夜，宜多诵经与祈祷。", ja: "ラマダン最後の10日間の奇数夜です。朗誦と祈りを増やしましょう。")
        case .nuzululQuran:
            return L.m(lang, en: "Commemorating the revelation of the Qur'an.", id: "Memperingati malam diturunkannya Al-Qur'an.", nl: "Ter herdenking van de openbaring van de Koran.", fr: "Commémoration de la révélation du Coran.", de: "Im Gedenken an die Herabsendung des Qur'an.", zh: "纪念尊贵的古兰经降示。", ja: "クルアーン啓示の夜を記念して。")
        case .eidAlFitr:
            return L.m(lang, en: "May Allah accept our fasting and recitation.", id: "Taqabbalallahu minna wa minkum.", nl: "Moge Allah ons vasten en onze recitatie aanvaarden.", fr: "Qu’Allah accepte notre jeûne et nos récitations.", de: "Möge Allah unser Fasten und unsere Rezitation annehmen.", zh: "祈愿真主悦纳我们的斋戒与诵读。", ja: "アッラーが私たちの断食と朗誦を受け入れてくださいますように。")
        case .dayOfArafah:
            return L.m(lang, en: "A blessed day for fasting and sincere supplication.", id: "Hari terbaik untuk berpuasa sunnah dan memanjatkan doa.", nl: "Een gezegende dag voor vasten en oprechte smeekbeden.", fr: "Un jour béni pour le jeûne et les invocations sincères.", de: "Ein gesegneter Tag für Fasten und inniges Bittgebet.", zh: "吉庆之日，宜守副功斋并虔诚祈祷。", ja: "スンナ断食と心からの祈りに最良の祝福された日です。")
        case .eidAlAdha:
            return L.m(lang, en: "A day of gratitude, takbir, and sincere devotion.", id: "Hari syukur, takbir, dan berbagi kebaikan.", nl: "Een dag van dankbaarheid, takbir en oprechte toewijding.", fr: "Un jour de gratitude, de takbir et de dévotion sincère.", de: "Ein Tag der Dankbarkeit, des Takbir und der Hingabe.", zh: "感恩、赞主至大与真诚奉献之日。", ja: "感謝とタクビール、そして献身の日です。")
        case .islamicNewYear:
            return L.m(lang, en: "Begin the new Hijri year with renewed intention.", id: "Awali tahun baru Hijriah dengan niat dan tilawah baru.", nl: "Begin het nieuwe Hijri-jaar met hernieuwde intentie.", fr: "Commencez la nouvelle année hégirienne avec une intention renouvelée.", de: "Beginnen Sie das neue Hijri-Jahr mit erneuerter Absicht.", zh: "以崭新的举意与诵读开启伊历新年。", ja: "新たな意図と朗誦とともにヒジュラ新年を始めましょう。")
        case .dayOfAshura:
            return L.m(lang, en: "A blessed day of gratitude and Sunnah fasting.", id: "Hari penuh syukur yang disunnahkan untuk berpuasa.", nl: "Een gezegende dag van dankbaarheid en Sunnah-vasten.", fr: "Un jour béni de gratitude et de jeûne sounnah.", de: "Ein gesegneter Tag der Dankbarkeit und des Sunnah-Fastens.", zh: "感恩与圣行斋戒的吉庆之日。", ja: "感謝とスンナ断食が推奨される祝福の日です。")
        case .mawlidNabi:
            return L.m(lang, en: "Send abundant Salawat upon the Prophet ﷺ.", id: "Perbanyak shalawat dan teladani akhlak Rasulullah ﷺ.", nl: "Spreek overvloedig Salawat uit over de Profeet ﷺ.", fr: "Multipliez les salutations sur le Prophète ﷺ.", de: "Sprechen Sie reichlich Segenswünsche auf den Propheten ﷺ.", zh: "多多赞颂先知 ﷺ 并效法其美德。", ja: "預言者 ﷺ へ多くのサラワートを捧げましょう。")
        case .israMiraj:
            return L.m(lang, en: "Remembering the gift of the five daily prayers.", id: "Mengenang hadiah sholat lima waktu bagi umat Islam.", nl: "Ter herinnering aan het geschenk van de vijf dagelijkse gebeden.", fr: "En souvenir du don des cinq prières quotidiennes.", de: "In Erinnerung an das Geschenk der fünf täglichen Gebete.", zh: "铭记每日五番拜功的珍贵恩赐。", ja: "一日五回の礼拝という尊い贈り物を思い起こして。")
        }
    }

    func slideTitle(for lang: AppLanguage) -> String {
        switch self {
        case .jumuah:
            return L.m(lang, en: "Slide to Read Al-Kahf", id: "Geser Baca Al-Kahfi", nl: "Schuif voor Al-Kahf", fr: "Glisser pour lire Al-Kahf", de: "Schieben für Al-Kahf", zh: "滑动阅读山洞章", ja: "スライドして洞窟章を読む")
        case .laylatulQadr:
            return L.m(lang, en: "Slide to Read Al-Qadr", id: "Geser Baca Al-Qadr", nl: "Schuif voor Al-Qadr", fr: "Glisser pour lire Al-Qadr", de: "Schieben für Al-Qadr", zh: "滑动阅读高贵章", ja: "スライドしてみいつ章を読む")
        case .nuzululQuran:
            return L.m(lang, en: "Slide to Read Al-Baqarah 185", id: "Geser Baca Al-Baqarah 185", nl: "Schuif voor Al-Baqarah 185", fr: "Glisser pour Al-Baqarah 185", de: "Schieben für Al-Baqarah 185", zh: "滑动阅读黄牛章 185", ja: "スライドして雌牛章185節へ")
        case .eidAlAdha:
            return L.m(lang, en: "Slide to Read Al-Kawthar", id: "Geser Baca Al-Kautsar", nl: "Schuif voor Al-Kawthar", fr: "Glisser pour Al-Kawthar", de: "Schieben für Al-Kawthar", zh: "滑动阅读多福章", ja: "スライドして多福章を読む")
        case .israMiraj:
            return L.m(lang, en: "Slide to Read Al-Isra'", id: "Geser Baca Al-Isra'", nl: "Schuif voor Al-Isra'", fr: "Glisser pour Al-Isra'", de: "Schieben für Al-Isra'", zh: "滑动阅读夜行章", ja: "スライドして夜の旅章を読む")
        case .ramadan:
            return L.m(lang, en: "Slide to Begin Ramadan", id: "Geser Mulai Ramadhan", nl: "Schuif om Ramadan te starten", fr: "Glisser pour commencer", de: "Schieben zum Starten", zh: "滑动开启斋月", ja: "スライドしてラマダンへ")
        case .eidAlFitr:
            return L.m(lang, en: "Slide to Celebrate", id: "Geser Masuk Aplikasi", nl: "Schuif om door te gaan", fr: "Glisser pour continuer", de: "Schieben zum Öffnen", zh: "滑动进入应用", ja: "スライドして開く")
        default:
            return L.m(lang, en: "Slide to Continue", id: "Geser untuk Masuk", nl: "Schuif om door te gaan", fr: "Glisser pour continuer", de: "Schieben zum Fortfahren", zh: "滑动继续", ja: "スライドして続ける")
        }
    }

    func suggestedReadingTitle(for lang: AppLanguage) -> String? {
        switch self {
        case .jumuah:
            return L.m(lang, en: "Open Surah Al-Kahf", id: "Baca Surah Al-Kahfi", nl: "Open Soera Al-Kahf", fr: "Lire Sourate Al-Kahf", de: "Sure Al-Kahf öffnen", zh: "阅读《山洞章》", ja: "洞窟章（アル＝カフフ）を開く")
        case .laylatulQadr:
            return L.m(lang, en: "Open Surah Al-Qadr", id: "Baca Surah Al-Qadr", nl: "Open Soera Al-Qadr", fr: "Lire Sourate Al-Qadr", de: "Sure Al-Qadr öffnen", zh: "阅读《高贵章》", ja: "みいつ章（アル＝カドル）を開く")
        case .nuzululQuran:
            return L.m(lang, en: "Read QS. Al-Baqarah 2:185", id: "Baca QS. Al-Baqarah 2:185", nl: "Lees QS. Al-Baqarah 2:185", fr: "Lire QS. Al-Baqarah 2:185", de: "QS. Al-Baqarah 2:185 lesen", zh: "阅读黄牛章 2:185", ja: "雌牛章 2:185 を読む")
        case .israMiraj:
            return L.m(lang, en: "Open Surah Al-Isra'", id: "Baca Surah Al-Isra'", nl: "Open Soera Al-Isra'", fr: "Lire Sourate Al-Isra'", de: "Sure Al-Isra' öffnen", zh: "阅读《夜行章》", ja: "夜の旅章（アル＝イスラー）を開く")
        case .eidAlAdha:
            return L.m(lang, en: "Open Surah Al-Kawthar", id: "Baca Surah Al-Kautsar", nl: "Open Soera Al-Kawthar", fr: "Lire Sourate Al-Kawthar", de: "Sure Al-Kawthar öffnen", zh: "阅读《多福章》", ja: "多福章（アル＝カウサル）を開く")
        default:
            return nil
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
