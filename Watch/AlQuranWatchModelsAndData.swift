import Foundation
import SwiftUI
import CoreText
import CoreLocation
#if canImport(WatchKit)
import WatchKit
#endif
#if canImport(WatchConnectivity)
import WatchConnectivity
#endif

// MARK: - Shared Language Enum Matching `QuranPrayerTimes.swift`

enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case indonesian = "id"
    case malay = "ms"
    case english = "en"

    var id: String { rawValue }

    static var systemPreferred: AppLanguage {
        guard let first = Locale.preferredLanguages.first?.lowercased() else { return .indonesian }
        if first.hasPrefix("id") || first.hasPrefix("in") { return .indonesian }
        if first.hasPrefix("ms") { return .malay }
        return .english
    }

    static func m(_ l: AppLanguage, en: String, id: String, ms: String? = nil) -> String {
        switch l {
        case .english: return en
        case .indonesian: return id
        case .malay: return ms ?? id
        }
    }
}

// MARK: - Tactile Wrist Haptics

enum WatchHaptics {
    static func click() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.click)
        #endif
    }

    static func success() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.success)
        #endif
    }

    static func milestone() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.notification)
        #endif
    }

    static func qiblaLock() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.directionUp)
        #endif
    }
}

// MARK: - Compact Offline Watch Qur'an Models & POSIX `mmap` Binary Reader (`quran.qpack`)

struct WatchAyah: Identifiable, Hashable, Sendable {
    let number: Int
    let globalNumber: Int
    let arabic: String
    let translationEN: String
    let translationID: String
    let transliteration: String
    let juz: Int
    let page: Int
    let hasSajda: Bool

    var id: Int { number }

    func translation(for lang: AppLanguage) -> String {
        switch lang {
        case .english:
            return translationEN
        case .indonesian, .malay:
            return translationID.isEmpty ? translationEN : translationID
        }
    }
}

struct WatchSurah: Identifiable, Hashable, Sendable {
    let number: Int
    let name: String
    let arabicName: String
    let meaningID: String
    let meaningEN: String
    let revelation: String
    let showHeaderBismillah: Bool
    let hasSajda: Bool
    let startPage: Int
    let startJuz: Int
    let ayahCount: Int
    let ayahs: [WatchAyah]

    var id: Int { number }

    func meaning(for lang: AppLanguage) -> String {
        switch lang {
        case .english: return meaningEN
        case .indonesian, .malay: return meaningID.isEmpty ? meaningEN : meaningID
        }
    }

    func revelationLabel(for lang: AppLanguage) -> String {
        let isMakki = revelation.lowercased().contains("mek") || revelation.lowercased().contains("mak") || revelation.lowercased().contains("mecc")
        if isMakki {
            return AppLanguage.m(lang, en: "Makkiyah", id: "Makkiyah", ms: "Makkiyah")
        }
        return AppLanguage.m(lang, en: "Madaniyah", id: "Madaniyah", ms: "Madaniyah")
    }
}

struct WatchJuzInfo: Identifiable, Hashable, Sendable {
    let juz: Int
    let startSurahNumber: Int
    let startSurahName: String
    let startSurahArabic: String
    let startAyahNumber: Int
    let startPage: Int

    var id: Int { juz }
}

struct WatchReaderTarget: Identifiable, Hashable, Sendable {
    let surahNumber: Int
    let initialAyah: Int

    var id: String { "\(surahNumber):\(initialAyah)" }
}

enum WatchReaderMode: String, CaseIterable, Identifiable {
    case focusAyah
    case surahFlow

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .focusAyah:
            return AppLanguage.m(lang, en: "Verse Card", id: "Per Ayat", ms: "Per Ayat")
        case .surahFlow:
            return AppLanguage.m(lang, en: "Full Flow", id: "Mengalir", ms: "Mengalir")
        }
    }
}

enum WatchBinaryPackLoader {
    private static let headerSize = 32
    private static let surahStride = 56
    private static let ayahStride = 48

    nonisolated static func loadSurahs() -> [WatchSurah]? {
        let candidates: [URL?] = [
            Bundle.main.url(forResource: "quran", withExtension: "qpack"),
            Bundle.main.url(forResource: "quran", withExtension: "qpack", subdirectory: "Data")
        ]
        guard let url = candidates.compactMap({ $0 }).first,
              let mapped = try? Data(contentsOf: url, options: .alwaysMapped) else {
            return nil
        }
        return decode(mapped)
    }

    nonisolated static func decode(_ data: Data) -> [WatchSurah]? {
        guard data.count > headerSize else { return nil }
        return data.withUnsafeBytes { rawBuf -> [WatchSurah]? in
            guard let base = rawBuf.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return nil }
            let totalBytes = rawBuf.count

            guard base[0] == 0x51, base[1] == 0x50, base[2] == 0x4B, base[3] == 0x31 else { return nil }

            @inline(__always)
            func readU16(_ off: Int) -> UInt16 {
                UInt16(base[off]) | (UInt16(base[off + 1]) << 8)
            }

            @inline(__always)
            func readU32(_ off: Int) -> UInt32 {
                UInt32(base[off])
                    | (UInt32(base[off + 1]) << 8)
                    | (UInt32(base[off + 2]) << 16)
                    | (UInt32(base[off + 3]) << 24)
            }

            let version = readU32(4)
            let surahCount = Int(readU32(8))
            let totalAyahCount = Int(readU32(12))
            let surahTableOffset = Int(readU32(16))
            let ayahTableOffset = Int(readU32(20))
            let stringPoolOffset = Int(readU32(24))

            guard version == 1,
                  surahCount == 114,
                  totalAyahCount == 6236,
                  surahTableOffset >= headerSize,
                  ayahTableOffset == surahTableOffset + surahCount * surahStride,
                  stringPoolOffset == ayahTableOffset + totalAyahCount * ayahStride,
                  stringPoolOffset <= totalBytes else {
                return nil
            }

            @inline(__always)
            func readString(relOffset: UInt32, length: UInt32) -> String {
                if length == 0 { return "" }
                let start = stringPoolOffset + Int(relOffset)
                let len = Int(length)
                guard start >= stringPoolOffset, start + len <= totalBytes else { return "" }
                let slice = UnsafeBufferPointer(start: base.advanced(by: start), count: len)
                return String(decoding: slice, as: UTF8.self)
            }

            var surahs: [WatchSurah] = []
            surahs.reserveCapacity(surahCount)

            for sIdx in 0..<surahCount {
                let sb = surahTableOffset + sIdx * surahStride
                let sNumber = Int(readU16(sb))
                let flags = readU16(sb + 2)
                let startPage = Int(readU16(sb + 4))
                let startJuz = Int(readU16(sb + 6))
                let sAyahCount = Int(readU16(sb + 8))
                let firstAyahIndex = Int(readU32(sb + 12))

                guard firstAyahIndex >= 0, firstAyahIndex + sAyahCount <= totalAyahCount else { return nil }

                let name = readString(relOffset: readU32(sb + 16), length: readU32(sb + 20))
                let arabicName = readString(relOffset: readU32(sb + 24), length: readU32(sb + 28))
                let meaningID = readString(relOffset: readU32(sb + 32), length: readU32(sb + 36))
                let meaningEN = readString(relOffset: readU32(sb + 40), length: readU32(sb + 44))
                let revelation = readString(relOffset: readU32(sb + 48), length: readU32(sb + 52))

                var ayahs: [WatchAyah] = []
                ayahs.reserveCapacity(sAyahCount)

                for localIdx in 0..<sAyahCount {
                    let ab = ayahTableOffset + (firstAyahIndex + localIdx) * ayahStride
                    let aNum = Int(readU16(ab))
                    let gNum = Int(readU16(ab + 2))
                    let juz = Int(readU16(ab + 4))
                    let page = Int(readU16(ab + 6))
                    let sajdaType = Int(base[ab + 13])

                    let arabic = readString(relOffset: readU32(ab + 16), length: readU32(ab + 20))
                    let transEN = readString(relOffset: readU32(ab + 24), length: readU32(ab + 28))
                    let transID = readString(relOffset: readU32(ab + 32), length: readU32(ab + 36))
                    let translit = readString(relOffset: readU32(ab + 40), length: readU32(ab + 44))

                    ayahs.append(
                        WatchAyah(
                            number: aNum,
                            globalNumber: gNum,
                            arabic: arabic,
                            translationEN: transEN,
                            translationID: transID,
                            transliteration: translit,
                            juz: juz,
                            page: page,
                            hasSajda: sajdaType > 0
                        )
                    )
                }

                surahs.append(
                    WatchSurah(
                        number: sNumber,
                        name: name,
                        arabicName: arabicName,
                        meaningID: meaningID,
                        meaningEN: meaningEN,
                        revelation: revelation,
                        showHeaderBismillah: (flags & 1) != 0,
                        hasSajda: (flags & 2) != 0,
                        startPage: startPage,
                        startJuz: startJuz,
                        ayahCount: sAyahCount,
                        ayahs: ayahs
                    )
                )
            }
            return surahs
        }
    }
}

// MARK: - Pre-Indexed Offline Watch Qur'an Repository

@MainActor
final class WatchQuranRepository: ObservableObject {
    @Published private(set) var isLoaded: Bool = false
    @Published private(set) var surahs: [WatchSurah] = []
    @Published private(set) var juzList: [WatchJuzInfo] = []

    private var surahsByNumber: [Int: WatchSurah] = [:]

    static let bismillahArabic = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"

    struct SunnahPick: Identifiable {
        let id: String
        let title: String
        let subtitleEN: String
        let subtitleID: String
        let arabicTitle: String
        let surahNumber: Int
        let ayahNumber: Int
    }

    static let sunnahPicks: [SunnahPick] = [
        .init(id: "kursi", title: "Ayat al-Kursi", subtitleEN: "Al-Baqarah · 2:255", subtitleID: "Al-Baqarah · 2:255", arabicTitle: "آية الكرسي", surahNumber: 2, ayahNumber: 255),
        .init(id: "kahf", title: "Al-Kahf", subtitleEN: "Friday Sunnah · 18", subtitleID: "Sunnah Jumat · 18", arabicTitle: "الكهف", surahNumber: 18, ayahNumber: 1),
        .init(id: "mulk", title: "Al-Mulk", subtitleEN: "Before Sleep · 67", subtitleID: "Sebelum Tidur · 67", arabicTitle: "الملك", surahNumber: 67, ayahNumber: 1),
        .init(id: "yasin", title: "Ya-Sin", subtitleEN: "Heart of Qur'an · 36", subtitleID: "Jantung Qur'an · 36", arabicTitle: "يس", surahNumber: 36, ayahNumber: 1),
        .init(id: "rahman", title: "Ar-Rahman", subtitleEN: "The Most Merciful · 55", subtitleID: "Yang Maha Pengasih · 55", arabicTitle: "الرحمن", surahNumber: 55, ayahNumber: 1),
        .init(id: "waqiah", title: "Al-Waqi'ah", subtitleEN: "Evening Sustenance · 56", subtitleID: "Surah Keberkahan · 56", arabicTitle: "الواقعة", surahNumber: 56, ayahNumber: 1),
        .init(id: "ikhlas", title: "Al-Ikhlas", subtitleEN: "Sincerity · 112", subtitleID: "Kemurnian Tauhid · 112", arabicTitle: "الإخلاص", surahNumber: 112, ayahNumber: 1),
        .init(id: "falaq", title: "Al-Falaq", subtitleEN: "Daybreak · 113", subtitleID: "Waktu Subuh · 113", arabicTitle: "الفلق", surahNumber: 113, ayahNumber: 1),
        .init(id: "nas", title: "An-Nas", subtitleEN: "Mankind · 114", subtitleID: "Umat Manusia · 114", arabicTitle: "الناس", surahNumber: 114, ayahNumber: 1)
    ]

    init() {
        Self.registerAmiriFont()
    }

    static func registerAmiriFont() {
        let candidates = [
            Bundle.main.url(forResource: "AmiriQuran-Regular", withExtension: "ttf"),
            Bundle.main.url(forResource: "AmiriQuran-Regular", withExtension: "ttf", subdirectory: "Fonts")
        ]
        for case let url? in candidates {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func arabicFont(size: CGFloat) -> Font {
        .custom("AmiriQuran-Regular", size: size)
    }

    func loadIfNeeded() async {
        guard !isLoaded else { return }
        let loaded = await Task.detached(priority: .userInitiated) {
            WatchBinaryPackLoader.loadSurahs() ?? []
        }.value

        var byNum: [Int: WatchSurah] = [:]
        byNum.reserveCapacity(loaded.count)
        var seenJuz = Set<Int>()
        var juzEntries: [WatchJuzInfo] = []

        for s in loaded {
            byNum[s.number] = s
            for a in s.ayahs where !seenJuz.contains(a.juz) {
                seenJuz.insert(a.juz)
                juzEntries.append(
                    WatchJuzInfo(
                        juz: a.juz,
                        startSurahNumber: s.number,
                        startSurahName: s.name,
                        startSurahArabic: s.arabicName,
                        startAyahNumber: a.number,
                        startPage: a.page
                    )
                )
            }
        }
        juzEntries.sort { $0.juz < $1.juz }

        self.surahs = loaded
        self.surahsByNumber = byNum
        self.juzList = juzEntries
        self.isLoaded = true
    }

    func surah(_ number: Int) -> WatchSurah? {
        surahsByNumber[number]
    }

    func ayah(surah number: Int, ayah ayahNumber: Int) -> WatchAyah? {
        guard let s = surahsByNumber[number], ayahNumber >= 1, ayahNumber <= s.ayahs.count else { return nil }
        return s.ayahs[ayahNumber - 1]
    }

    /// Parses direct verse jumps ("18:10", "2 255", "kahf 10", "kursi") for instant wrist opening!
    func parseQuickJump(_ raw: String) -> WatchReaderTarget? {
        let q = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return nil }
        if q.contains("kursi") { return WatchReaderTarget(surahNumber: 2, initialAyah: 255) }

        let separators = CharacterSet(charactersIn: ":. ")
        let tokens = q.components(separatedBy: separators).filter { !$0.isEmpty }
        if tokens.count == 2, let s = Int(tokens[0]), let a = Int(tokens[1]),
           let surahObj = surahsByNumber[s] {
            return WatchReaderTarget(surahNumber: s, initialAyah: max(1, min(surahObj.ayahCount, a)))
        }
        if tokens.count == 1, let s = Int(tokens[0]), surahsByNumber[s] != nil {
            return WatchReaderTarget(surahNumber: s, initialAyah: 1)
        }
        if tokens.count == 2, let a = Int(tokens[1]) {
            let namePart = tokens[0].replacingOccurrences(of: "-", with: "")
            if let match = surahs.first(where: {
                $0.name.lowercased().replacingOccurrences(of: "-", with: "").replacingOccurrences(of: "'", with: "").contains(namePart)
            }) {
                return WatchReaderTarget(surahNumber: match.number, initialAyah: max(1, min(match.ayahCount, a)))
            }
        }
        return nil
    }

    func filterSurahs(_ raw: String) -> [WatchSurah] {
        let q = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return surahs }
        let cleanQ = q.replacingOccurrences(of: "-", with: "").replacingOccurrences(of: "'", with: "")
        return surahs.filter { s in
            let cleanName = s.name.lowercased().replacingOccurrences(of: "-", with: "").replacingOccurrences(of: "'", with: "")
            return "\(s.number)" == q
                || cleanName.contains(cleanQ)
                || s.arabicName.contains(q)
                || s.meaningEN.lowercased().contains(q)
                || s.meaningID.lowercased().contains(q)
        }
    }
}

// MARK: - Authentic Dhikr Catalog for Digital Crown Tasbih

struct WatchDhikrPhrase: Identifiable, Sendable {
    let index: Int
    let arabic: String
    let latin: String
    let meaningEN: String
    let meaningID: String

    var id: Int { index }

    func meaning(for lang: AppLanguage) -> String {
        AppLanguage.m(lang, en: meaningEN, id: meaningID, ms: meaningID)
    }

    static let catalog: [WatchDhikrPhrase] = [
        .init(index: 0, arabic: "سُبْحَانَ اللَّهِ", latin: "Subhanallah", meaningEN: "Glory be to Allah", meaningID: "Mahasuci Allah"),
        .init(index: 1, arabic: "الْحَمْدُ لِلَّهِ", latin: "Alhamdulillah", meaningEN: "All praise is due to Allah", meaningID: "Segala puji bagi Allah"),
        .init(index: 2, arabic: "اللَّهُ أَكْبَرُ", latin: "Allahu Akbar", meaningEN: "Allah is the Greatest", meaningID: "Allah Mahabesar"),
        .init(index: 3, arabic: "لَا إِلَٰهَ إِلَّا اللَّهُ", latin: "La ilaha illallah", meaningEN: "None worthy of worship but Allah", meaningID: "Tiada Tuhan selain Allah"),
        .init(index: 4, arabic: "أَسْتَغْفِرُ اللَّهَ", latin: "Astaghfirullah", meaningEN: "I seek forgiveness from Allah", meaningID: "Aku memohon ampun kepada Allah"),
        .init(index: 5, arabic: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", latin: "Subhanallahi wa bihamdih", meaningEN: "Glory and praise be to Allah", meaningID: "Mahasuci Allah dan segala puji bagi-Nya"),
        .init(index: 6, arabic: "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ", latin: "La hawla wa la quwwata illa billah", meaningEN: "No power nor strength except by Allah", meaningID: "Tiada daya dan kekuatan kecuali dengan Allah"),
        .init(index: 7, arabic: "اللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ", latin: "Allahumma salli 'ala Muhammad", meaningEN: "O Allah, send blessings upon Muhammad", meaningID: "Ya Allah, limpahkan shalawat kepada Muhammad"),
        .init(index: 8, arabic: "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ", latin: "Hasbunallahu wa ni'mal wakil", meaningEN: "Sufficient for us is Allah", meaningID: "Cukuplah Allah menjadi Penolong kami"),
        .init(index: 9, arabic: "سُبْحَانَ اللَّهِ الْعَظِيمِ", latin: "Subhanallahil 'Azim", meaningEN: "Glory be to Allah, the Supreme", meaningID: "Mahasuci Allah Yang Mahaagung")
    ]
}

// MARK: - Bidirectional Watch Store + WatchConnectivity Sync

private struct WatchOutgoingMutationPayload: Codable, Sendable {
    var updatedAt: TimeInterval
    var lastSurahNumber: Int?
    var lastAyahNumber: Int?
    var lastPage: Int?
    var lastJuz: Int?
    var newlyReadPage: Int?
    var tasbihCount: Int?
    var tasbihCycle: Int?
    var tasbihPhraseIdx: Int?
    var completedPrayersDate: String?
    var completedPrayers: [String]?
    var languageRaw: String?
}

@MainActor
final class WatchQuranStore: NSObject, ObservableObject {
    @Published var language: AppLanguage
    @Published var lastSurahNumber: Int
    @Published var lastAyahNumber: Int
    @Published var lastPage: Int
    @Published var lastJuz: Int
    @Published var streakDays: Int
    @Published var isTodayStreakActive: Bool
    @Published var readPagesTodayCount: Int
    @Published var dailyPageGoal: Int
    @Published var prayerCityPresetID: String
    @Published var hijriMethodRaw: String
    @Published var hijriDayOffset: Int
    @Published var tasbihCount: Int
    @Published var tasbihCycle: Int
    @Published var tasbihPhraseIdx: Int
    @Published var completedPrayersDate: String
    @Published var completedPrayers: Set<String>
    @Published var bookmarkedVerseKeys: [String]
    @Published var arabicFontSize: Double
    @Published var showTranslation: Bool
    @Published var showTransliteration: Bool
    @Published var readerMode: WatchReaderMode
    @Published var activeReaderTarget: WatchReaderTarget? = nil
    @Published private(set) var isPhoneConnected: Bool = false

    private let ud = UserDefaults.standard
    private var localReadPagesToday = Set<Int>()

    override init() {
        let snap = QuranWidgetSharedBridge.readSnapshot()
        let savedLang = UserDefaults.standard.string(forKey: "watch.language") ?? snap?.languageRaw ?? ""
        self.language = AppLanguage(rawValue: savedLang) ?? .systemPreferred
        self.lastSurahNumber = max(1, min(114, UserDefaults.standard.object(forKey: "watch.lastSurah") as? Int ?? snap?.lastSurahNumber ?? 18))
        self.lastAyahNumber = max(1, UserDefaults.standard.object(forKey: "watch.lastAyah") as? Int ?? snap?.lastAyahNumber ?? 1)
        self.lastPage = max(1, min(604, UserDefaults.standard.object(forKey: "watch.lastPage") as? Int ?? snap?.lastPage ?? 293))
        self.lastJuz = max(1, min(30, UserDefaults.standard.object(forKey: "watch.lastJuz") as? Int ?? snap?.lastJuz ?? 15))
        self.streakDays = max(0, UserDefaults.standard.object(forKey: "watch.streakDays") as? Int ?? snap?.streakDays ?? 0)
        self.isTodayStreakActive = UserDefaults.standard.object(forKey: "watch.todayActive") as? Bool ?? snap?.isTodayStreakActive ?? false
        self.readPagesTodayCount = max(0, UserDefaults.standard.object(forKey: "watch.pagesToday") as? Int ?? snap?.readPagesTodayCount ?? 0)
        self.dailyPageGoal = max(1, UserDefaults.standard.object(forKey: "watch.dailyGoal") as? Int ?? snap?.dailyPageGoal ?? 4)
        self.prayerCityPresetID = UserDefaults.standard.string(forKey: "watch.cityPreset") ?? snap?.prayerCityPresetID ?? PrayerCityPreset.autoID
        self.hijriMethodRaw = UserDefaults.standard.string(forKey: "watch.hijriMethod") ?? snap?.hijriMethodRaw ?? "ummAlQura"
        self.hijriDayOffset = UserDefaults.standard.object(forKey: "watch.hijriOffset") as? Int ?? snap?.hijriDayOffset ?? 0
        self.tasbihCount = max(0, UserDefaults.standard.object(forKey: "watch.tasbihCount") as? Int ?? snap?.tasbihCount ?? 0)
        let cyc = UserDefaults.standard.object(forKey: "watch.tasbihCycle") as? Int ?? snap?.tasbihCycle ?? 33
        self.tasbihCycle = [33, 99].contains(cyc) ? cyc : 33
        self.tasbihPhraseIdx = max(0, min(9, UserDefaults.standard.object(forKey: "watch.tasbihPhraseIdx") as? Int ?? snap?.tasbihPhraseIdx ?? 0))

        let today = QuranWidgetSharedBridge.todayKey()
        let savedPDate = UserDefaults.standard.string(forKey: "watch.prayersDate") ?? snap?.completedPrayersDate ?? today
        if savedPDate == today {
            let arr = (UserDefaults.standard.stringArray(forKey: "watch.prayers") ?? snap?.completedPrayers) ?? []
            self.completedPrayers = Set(arr)
            self.completedPrayersDate = today
        } else {
            self.completedPrayers = []
            self.completedPrayersDate = today
        }

        self.bookmarkedVerseKeys = UserDefaults.standard.stringArray(forKey: "watch.bookmarks") ?? ["2:255", "18:10", "67:1"]
        let savedFont = UserDefaults.standard.double(forKey: "watch.arabicFontSize")
        self.arabicFontSize = (savedFont >= 18 && savedFont <= 34) ? savedFont : 23.5
        self.showTranslation = UserDefaults.standard.object(forKey: "watch.showTranslation") as? Bool ?? true
        self.showTransliteration = UserDefaults.standard.object(forKey: "watch.showTransliteration") as? Bool ?? false
        let savedMode = UserDefaults.standard.string(forKey: "watch.readerMode") ?? ""
        self.readerMode = WatchReaderMode(rawValue: savedMode) ?? .focusAyah

        super.init()
        activateWatchConnectivity()
    }

    var currentDhikr: WatchDhikrPhrase {
        WatchDhikrPhrase.catalog[max(0, min(WatchDhikrPhrase.catalog.count - 1, tasbihPhraseIdx))]
    }

    func openLastRead() {
        WatchHaptics.click()
        activeReaderTarget = WatchReaderTarget(surahNumber: lastSurahNumber, initialAyah: lastAyahNumber)
    }

    func openSurah(_ surahNumber: Int, ayah: Int = 1) {
        WatchHaptics.click()
        activeReaderTarget = WatchReaderTarget(surahNumber: surahNumber, initialAyah: max(1, ayah))
    }

    func recordReadingSpot(surah: WatchSurah, ayah: WatchAyah) {
        let isNewPage = !localReadPagesToday.contains(ayah.page)
        if isNewPage {
            localReadPagesToday.insert(ayah.page)
            readPagesTodayCount = max(readPagesTodayCount, localReadPagesToday.count)
        }
        lastSurahNumber = surah.number
        lastAyahNumber = ayah.number
        lastPage = ayah.page
        lastJuz = ayah.juz
        markTodayActiveLocally()
        persistLocalDefaults()

        QuranWidgetSharedBridge.mutateSnapshot { snap in
            snap.lastSurahNumber = surah.number
            snap.lastAyahNumber = ayah.number
            snap.lastPage = ayah.page
            snap.lastJuz = ayah.juz
            snap.lastSurahName = surah.name
            snap.lastSurahArabic = surah.arabicName
        }

        pushMutationToPhone(
            WatchOutgoingMutationPayload(
                updatedAt: Date().timeIntervalSince1970,
                lastSurahNumber: surah.number,
                lastAyahNumber: ayah.number,
                lastPage: ayah.page,
                lastJuz: ayah.juz,
                newlyReadPage: isNewPage ? ayah.page : nil
            )
        )
    }

    func isBookmarked(surah: Int, ayah: Int) -> Bool {
        bookmarkedVerseKeys.contains("\(surah):\(ayah)")
    }

    func toggleBookmark(surah: Int, ayah: Int) {
        let key = "\(surah):\(ayah)"
        if let idx = bookmarkedVerseKeys.firstIndex(of: key) {
            bookmarkedVerseKeys.remove(at: idx)
            WatchHaptics.click()
        } else {
            bookmarkedVerseKeys.insert(key, at: 0)
            WatchHaptics.success()
        }
        ud.set(bookmarkedVerseKeys, forKey: "watch.bookmarks")
    }

    func incrementTasbih() {
        let maxWrap = tasbihCycle * 3
        tasbihCount = (max(0, tasbihCount) + 1) % maxWrap
        let within = tasbihCount % tasbihCycle
        if within == 0 {
            WatchHaptics.milestone()
        } else {
            WatchHaptics.click()
        }
        markTodayActiveLocally()
        persistLocalDefaults()

        pushMutationToPhone(
            WatchOutgoingMutationPayload(
                updatedAt: Date().timeIntervalSince1970,
                tasbihCount: tasbihCount,
                tasbihCycle: tasbihCycle,
                tasbihPhraseIdx: tasbihPhraseIdx
            )
        )
    }

    func resetTasbih() {
        tasbihCount = 0
        WatchHaptics.click()
        persistLocalDefaults()
        pushMutationToPhone(
            WatchOutgoingMutationPayload(
                updatedAt: Date().timeIntervalSince1970,
                tasbihCount: 0,
                tasbihCycle: tasbihCycle,
                tasbihPhraseIdx: tasbihPhraseIdx
            )
        )
    }

    func selectDhikrPhrase(_ idx: Int) {
        tasbihPhraseIdx = max(0, min(WatchDhikrPhrase.catalog.count - 1, idx))
        WatchHaptics.click()
        persistLocalDefaults()
        pushMutationToPhone(
            WatchOutgoingMutationPayload(
                updatedAt: Date().timeIntervalSince1970,
                tasbihCount: tasbihCount,
                tasbihCycle: tasbihCycle,
                tasbihPhraseIdx: tasbihPhraseIdx
            )
        )
    }

    func toggleTasbihCycle() {
        tasbihCycle = (tasbihCycle == 33) ? 99 : 33
        WatchHaptics.click()
        persistLocalDefaults()
    }

    /// Enforces strict prayer-time discipline: cannot log a future prayer before its scheduled adhan time arrives!
    @discardableResult
    func togglePrayer(_ kind: PrayerKind, in snapshot: PrayerSnapshot, now: Date = Date()) -> Bool {
        guard kind.isObligatory else { return false }
        let today = QuranWidgetSharedBridge.todayKey()
        if completedPrayersDate != today {
            completedPrayers.removeAll()
            completedPrayersDate = today
        }
        if completedPrayers.contains(kind.rawValue) {
            completedPrayers.remove(kind.rawValue)
            WatchHaptics.click()
        } else {
            guard let entry = snapshot.todayEntries.first(where: { $0.kind == kind }),
                  now >= entry.time else {
                return false
            }
            completedPrayers.insert(kind.rawValue)
            markTodayActiveLocally()
            WatchHaptics.success()
        }
        persistLocalDefaults()

        pushMutationToPhone(
            WatchOutgoingMutationPayload(
                updatedAt: Date().timeIntervalSince1970,
                completedPrayersDate: today,
                completedPrayers: Array(completedPrayers).sorted()
            )
        )
        return true
    }

    func adjustArabicFontSize(delta: Double) {
        arabicFontSize = min(32.0, max(19.0, arabicFontSize + delta))
        ud.set(arabicFontSize, forKey: "watch.arabicFontSize")
        WatchHaptics.click()
    }

    func setReaderMode(_ mode: WatchReaderMode) {
        readerMode = mode
        ud.set(mode.rawValue, forKey: "watch.readerMode")
        WatchHaptics.click()
    }

    func setShowTranslation(_ show: Bool) {
        showTranslation = show
        ud.set(show, forKey: "watch.showTranslation")
        WatchHaptics.click()
    }

    func setShowTransliteration(_ show: Bool) {
        showTransliteration = show
        ud.set(show, forKey: "watch.showTransliteration")
        WatchHaptics.click()
    }

    private func markTodayActiveLocally() {
        if !isTodayStreakActive {
            isTodayStreakActive = true
            streakDays = max(1, streakDays + 1)
        }
    }

    private func persistLocalDefaults() {
        ud.set(language.rawValue, forKey: "watch.language")
        ud.set(lastSurahNumber, forKey: "watch.lastSurah")
        ud.set(lastAyahNumber, forKey: "watch.lastAyah")
        ud.set(lastPage, forKey: "watch.lastPage")
        ud.set(lastJuz, forKey: "watch.lastJuz")
        ud.set(streakDays, forKey: "watch.streakDays")
        ud.set(isTodayStreakActive, forKey: "watch.todayActive")
        ud.set(readPagesTodayCount, forKey: "watch.pagesToday")
        ud.set(dailyPageGoal, forKey: "watch.dailyGoal")
        ud.set(prayerCityPresetID, forKey: "watch.cityPreset")
        ud.set(hijriMethodRaw, forKey: "watch.hijriMethod")
        ud.set(hijriDayOffset, forKey: "watch.hijriOffset")
        ud.set(tasbihCount, forKey: "watch.tasbihCount")
        ud.set(tasbihCycle, forKey: "watch.tasbihCycle")
        ud.set(tasbihPhraseIdx, forKey: "watch.tasbihPhraseIdx")
        ud.set(completedPrayersDate, forKey: "watch.prayersDate")
        ud.set(Array(completedPrayers), forKey: "watch.prayers")
    }

    private func applyIncomingSnapshot(_ snap: QuranWidgetSyncSnapshot) {
        if let lang = AppLanguage(rawValue: snap.languageRaw) {
            language = lang
        }
        lastSurahNumber = max(1, min(114, snap.lastSurahNumber))
        lastAyahNumber = max(1, snap.lastAyahNumber)
        lastPage = max(1, min(604, snap.lastPage))
        lastJuz = max(1, min(30, snap.lastJuz))
        streakDays = max(streakDays, snap.streakDays)
        isTodayStreakActive = snap.isTodayStreakActive
        readPagesTodayCount = max(0, snap.readPagesTodayCount)
        dailyPageGoal = max(1, snap.dailyPageGoal)
        prayerCityPresetID = snap.prayerCityPresetID
        hijriMethodRaw = snap.hijriMethodRaw
        hijriDayOffset = snap.hijriDayOffset
        tasbihCount = max(0, snap.tasbihCount)
        if [33, 99].contains(snap.tasbihCycle) {
            tasbihCycle = snap.tasbihCycle
        }
        tasbihPhraseIdx = max(0, min(9, snap.tasbihPhraseIdx))

        let today = QuranWidgetSharedBridge.todayKey()
        if snap.completedPrayersDate == today {
            completedPrayersDate = today
            completedPrayers = Set(snap.completedPrayers)
        }
        if snap.gpsHasFix {
            PrayerCityPreset.saveGPSLocation(
                latitude: snap.gpsLatitude,
                longitude: snap.gpsLongitude,
                cityName: snap.gpsCityName
            )
        }
        QuranWidgetSharedBridge.writeSnapshot(snap)
        persistLocalDefaults()
    }

    private func activateWatchConnectivity() {
        #if canImport(WatchConnectivity)
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
        #endif
    }

    private func pushMutationToPhone(_ payload: WatchOutgoingMutationPayload) {
        #if canImport(WatchConnectivity)
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated,
              let encoded = try? JSONEncoder().encode(payload) else { return }
        let dict: [String: Any] = ["watchMutationJSON": encoded]
        try? session.updateApplicationContext(dict)
        if session.isReachable {
            session.sendMessage(dict, replyHandler: nil, errorHandler: nil)
        }
        #endif
    }
}

#if canImport(WatchConnectivity)
extension WatchQuranStore: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let reachable = session.isReachable
        let ctxData = session.receivedApplicationContext["snapshotJSON"] as? Data
        Task { @MainActor in
            self.isPhoneConnected = (activationState == .activated) && reachable
            if let ctxData, let snap = try? JSONDecoder().decode(QuranWidgetSyncSnapshot.self, from: ctxData) {
                self.applyIncomingSnapshot(snap)
            }
        }
        if activationState == .activated && session.isReachable {
            session.sendMessage(["requestSnapshot": true], replyHandler: { reply in
                if let data = reply["snapshotJSON"] as? Data,
                   let snap = try? JSONDecoder().decode(QuranWidgetSyncSnapshot.self, from: data) {
                    Task { @MainActor in
                        self.applyIncomingSnapshot(snap)
                    }
                }
            }, errorHandler: nil)
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let reachable = session.isReachable
        Task { @MainActor in
            self.isPhoneConnected = reachable
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let data = applicationContext["snapshotJSON"] as? Data,
              let snap = try? JSONDecoder().decode(QuranWidgetSyncSnapshot.self, from: data) else { return }
        Task { @MainActor in
            self.applyIncomingSnapshot(snap)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let data = message["snapshotJSON"] as? Data,
              let snap = try? JSONDecoder().decode(QuranWidgetSyncSnapshot.self, from: data) else { return }
        Task { @MainActor in
            self.applyIncomingSnapshot(snap)
        }
    }
}
#endif

// MARK: - Live Wrist Qibla Heading & GPS Service

@MainActor
final class WatchQiblaHeadingService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var headingDegrees: Double = 0
    @Published private(set) var hasLiveHeading: Bool = false
    @Published private(set) var qiblaBearingDegrees: Double = 295.0
    @Published private(set) var locationLabel: String = "Jakarta"

    private let manager = CLLocationManager()
    private var wasAlignedLocked: Bool = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.headingFilter = 1.5
    }

    func start(presetID: String) {
        let snap = QuranPrayerCalculator.snapshot(now: Date(), presetID: presetID)
        updateCoordinates(
            lat: snap.preset.latitude,
            lon: snap.preset.longitude,
            label: snap.preset.cityName
        )
        let status = manager.authorizationStatus
        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if status == .authorizedWhenInUse || status == .authorizedAlways {
            beginSensors()
        }
    }

    func stop() {
        #if os(watchOS) || os(iOS)
        if CLLocationManager.headingAvailable() {
            manager.stopUpdatingHeading()
        }
        manager.stopUpdatingLocation()
        #endif
    }

    var relativeTurnAngle: Double {
        let diff = (qiblaBearingDegrees - headingDegrees).truncatingRemainder(dividingBy: 360.0)
        if diff > 180 { return diff - 360 }
        if diff < -180 { return diff + 360 }
        return diff
    }

    var isAlignedToKaaba: Bool {
        hasLiveHeading && abs(relativeTurnAngle) <= 5.5
    }

    private func beginSensors() {
        #if os(watchOS) || os(iOS)
        manager.requestLocation()
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
        #endif
    }

    private func updateCoordinates(lat: Double, lon: Double, label: String?) {
        let kaabaLat = 21.422487 * .pi / 180.0
        let kaabaLon = 39.826206 * .pi / 180.0
        let phi1 = lat * .pi / 180.0
        let lam1 = lon * .pi / 180.0
        let dLon = kaabaLon - lam1
        let y = sin(dLon) * cos(kaabaLat)
        let x = cos(phi1) * sin(kaabaLat) - sin(phi1) * cos(kaabaLat) * cos(dLon)
        var deg = atan2(y, x) * 180.0 / .pi
        if deg < 0 { deg += 360.0 }
        qiblaBearingDegrees = deg
        if let label, !label.isEmpty {
            locationLabel = label
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let st = manager.authorizationStatus
        if st == .authorizedWhenInUse || st == .authorizedAlways {
            Task { @MainActor in
                self.beginSensors()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        let lat = loc.coordinate.latitude
        let lon = loc.coordinate.longitude
        Task { @MainActor in
            PrayerCityPreset.saveGPSLocation(latitude: lat, longitude: lon, cityName: nil)
            self.updateCoordinates(lat: lat, lon: lon, label: nil)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}

    #if os(watchOS) || os(iOS)
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let h = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        guard h >= 0 else { return }
        Task { @MainActor in
            self.headingDegrees = h
            self.hasLiveHeading = true
            let alignedNow = self.isAlignedToKaaba
            if alignedNow && !self.wasAlignedLocked {
                WatchHaptics.qiblaLock()
            }
            self.wasAlignedLocked = alignedNow
        }
    }
    #endif
}
