import SwiftUI
import Foundation

// MARK: - Word-by-Word Qur'anic Translation Engine (EN & ID · Permanent Offline Disk Cache + RTL Flow Layout)

struct QuranWordItem: Codable, Equatable, Identifiable, Sendable {
    let position: Int
    let arabic: String
    let translation: String
    let transliteration: String

    var id: Int { position }
}

private struct QuranComChapterWordsResponse: Decodable {
    struct VerseObj: Decodable {
        let verse_number: Int
        let words: [WordObj]
    }
    struct WordObj: Decodable {
        struct TextBox: Decodable {
            let text: String?
        }
        let position: Int
        let char_type_name: String?
        let text_uthmani: String?
        let text: String?
        let translation: TextBox?
        let transliteration: TextBox?
    }
    let verses: [VerseObj]
    let pagination: PaginationObj?

    struct PaginationObj: Decodable {
        let next_page: Int?
        let total_pages: Int?
    }
}

@MainActor
final class QuranWordByWordService: ObservableObject {
    static let shared = QuranWordByWordService()

    @Published private(set) var loadingChapters: Set<String> = []
    @Published private(set) var revision: Int = 0

    // Key: "en-1" or "id-2" -> [ayahNumber: [QuranWordItem]]
    private var memoryCache: [String: [Int: [QuranWordItem]]] = [:]
    private var fallbackMemoryCache: [String: [Int: [QuranWordItem]]] = [:]
    private var checkedDiskMisses: Set<String> = []

    private let storageDirectory: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("WordByWordLibrary", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    private func chapterKey(surah: Int, language: AppLanguage) -> String {
        "\(language.rawValue)-\(surah)"
    }

    func words(surah: Int, ayah: Ayah, language: AppLanguage) -> [QuranWordItem] {
        let key = chapterKey(surah: surah, language: language)
        if let chapterMap = memoryCache[key],
           let exact = chapterMap[ayah.number],
           !exact.isEmpty {
            return exact
        }
        if memoryCache[key] == nil && !checkedDiskMisses.contains(key) {
            if let diskMap = loadDisk(key: key), !diskMap.isEmpty {
                memoryCache[key] = diskMap
                if let exact = diskMap[ayah.number], !exact.isEmpty {
                    return exact
                }
            } else {
                checkedDiskMisses.insert(key)
            }
        }
        if let cachedFallback = fallbackMemoryCache[key]?[ayah.number], !cachedFallback.isEmpty {
            return cachedFallback
        }
        let builtFallback = Self.offlineFallbackWords(surah: surah, ayah: ayah, language: language)
        fallbackMemoryCache[key, default: [:]][ayah.number] = builtFallback
        return builtFallback
    }

    /// Always returns a clean, concise localized meaning for `item` (using cached WBW gloss when present,
    /// or a proportional phrase slice of the verse translation when offline before chapter cache is downloaded).
    nonisolated static func resolvedWordMeaning(
        item: QuranWordItem,
        wordIndex: Int,
        totalWords: Int,
        ayah: Ayah,
        language: AppLanguage
    ) -> String {
        let direct = item.translation.trimmingCharacters(in: .whitespacesAndNewlines)
        if !direct.isEmpty {
            return direct
        }
        let full = ayah.translation(for: language)
            .replacingOccurrences(of: "[", with: "")
            .replacingOccurrences(of: "]", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !full.isEmpty else { return "" }

        if language == .chinese || language == .japanese {
            let chars = Array(full)
            guard !chars.isEmpty else { return "" }
            let count = max(1, totalWords)
            let start = min(chars.count - 1, Int((Double(wordIndex) / Double(count)) * Double(chars.count)))
            let end = min(chars.count, max(start + 1, Int((Double(wordIndex + 1) / Double(count)) * Double(chars.count))))
            return String(chars[start..<end]).trimmingCharacters(in: .punctuationCharacters)
        }

        let tokens = full
            .components(separatedBy: .whitespacesAndNewlines)
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:!?\"“”()—-")) }
            .filter { !$0.isEmpty }
        guard !tokens.isEmpty else { return "" }
        let count = max(1, totalWords)
        let start = min(tokens.count - 1, Int((Double(wordIndex) / Double(count)) * Double(tokens.count)))
        let rawEnd = Int(ceil((Double(wordIndex + 1) / Double(count)) * Double(tokens.count)))
        let end = min(tokens.count, min(start + 3, max(start + 1, rawEnd)))
        return tokens[start..<end].joined(separator: " ")
    }

    func ensureChapterLoaded(surah: Int, language: AppLanguage) async {
        let key = chapterKey(surah: surah, language: language)
        if let mem = memoryCache[key], !mem.isEmpty { return }
        let diskURL = storageDirectory.appendingPathComponent("wbw-\(key).json")
        if !checkedDiskMisses.contains(key) {
            let disk = await Task.detached(priority: .utility) { () -> [Int: [QuranWordItem]]? in
                guard let data = try? Data(contentsOf: diskURL) else { return nil }
                return try? JSONDecoder().decode([Int: [QuranWordItem]].self, from: data)
            }.value
            if let disk, !disk.isEmpty {
                memoryCache[key] = disk
                revision &+= 1
                return
            }
            checkedDiskMisses.insert(key)
        }
        guard !loadingChapters.contains(key) else { return }
        loadingChapters.insert(key)
        defer { loadingChapters.remove(key) }

        let langParam = language.quranComLanguageCode
        let fetched = await Task.detached(priority: .utility) { () -> [Int: [QuranWordItem]]? in
            // Tier 1: Single-request Cloudflare Edge KV / Cache (`alquran-edge.ivanaffriandi.workers.dev`)
            if let edgeWords = await QuranEdgeClient.shared.fetchChapterWordByWord(languageCode: langParam, surah: surah),
               !edgeWords.isEmpty {
                if let encoded = try? JSONEncoder().encode(edgeWords) {
                    try? encoded.write(to: diskURL, options: .atomic)
                }
                return edgeWords
            }

            // Tier 2 (Auto-Failover CDN #2): Direct Quran.com v4 Chapter Words API
            do {
                var combined: [Int: [QuranWordItem]] = [:]
                var page = 1

                while page <= 3 {
                    guard let url = URL(
                        string: "https://api.quran.com/api/v4/verses/by_chapter/\(surah)?language=\(langParam)&words=true&word_fields=text_uthmani&per_page=300&page=\(page)"
                    ) else { break }

                    let (data, resp) = try await URLSession.shared.data(from: url)
                    guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { break }
                    let decoded = try JSONDecoder().decode(QuranComChapterWordsResponse.self, from: data)

                    for v in decoded.verses {
                        let wordItems: [QuranWordItem] = v.words.compactMap { w in
                            guard w.char_type_name != "end" else { return nil }
                            let arab = (w.text_uthmani ?? w.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !arab.isEmpty else { return nil }
                            let tr = (w.translation?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                            let tl = (w.transliteration?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                            return QuranWordItem(
                                position: w.position,
                                arabic: arab,
                                translation: tr,
                                transliteration: tl
                            )
                        }
                        if !wordItems.isEmpty {
                            combined[v.verse_number] = wordItems
                        }
                    }

                    if let next = decoded.pagination?.next_page, next > page {
                        page = next
                    } else {
                        break
                    }
                }

                guard !combined.isEmpty else { return nil }
                if let encoded = try? JSONEncoder().encode(combined) {
                    try? encoded.write(to: diskURL, options: .atomic)
                }
                return combined
            } catch {
                // Keeps clean offline tokenized words & built-in glossary when offline
                return nil
            }
        }.value

        if let combined = fetched, !combined.isEmpty {
            checkedDiskMisses.remove(key)
            memoryCache[key] = combined
            revision &+= 1
        }
    }

    private func loadDisk(key: String) -> [Int: [QuranWordItem]]? {
        let url = storageDirectory.appendingPathComponent("wbw-\(key).json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode([Int: [QuranWordItem]].self, from: data)
    }

    private func saveDisk(key: String, map: [Int: [QuranWordItem]]) {
        let url = storageDirectory.appendingPathComponent("wbw-\(key).json")
        if let data = try? JSONEncoder().encode(map) {
            try? data.write(to: url, options: .atomic)
        }
    }

    // MARK: - Instant Offline Word Tokenizer & Core Qur'anic Vocabulary Glossary

    private struct WBWGloss7: Sendable {
        let en: String
        let id: String
        let nl: String
        let fr: String
        let de: String
        let zh: String
        let ja: String

        func value(for lang: AppLanguage) -> String {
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

    nonisolated static func offlineFallbackWords(surah: Int, ayah: Ayah, language: AppLanguage) -> [QuranWordItem] {
        let tokens = splitUthmaniWords(ayah.arabic)
        let exactTable = builtInVerseGlosses["\(surah):\(ayah.number)"]
        return tokens.enumerated().map { idx, word in
            let gloss: String = {
                if let exactTable, idx < exactTable.count {
                    return exactTable[idx].value(for: language)
                }
                let norm = QuranTextNormalizer.normalizeArabic(word)
                if let hit = coreGlossary[norm] {
                    return hit.value(for: language)
                }
                return ""
            }()
            return QuranWordItem(position: idx + 1, arabic: word, translation: gloss, transliteration: "")
        }
    }

    nonisolated static func splitUthmaniWords(_ arabic: String) -> [String] {
        let rawParts = arabic
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }

        var merged: [String] = []
        for part in rawParts {
            let isStandaloneMark = part.unicodeScalars.allSatisfy { sc in
                let v = sc.value
                return (v >= 0x06D6 && v <= 0x06ED) || v == 0x06DD
            }
            if isStandaloneMark, !merged.isEmpty {
                merged[merged.count - 1] += " " + part
            } else {
                merged.append(part)
            }
        }
        return merged
    }

    private nonisolated static let builtInVerseGlosses: [String: [WBWGloss7]] = [
        "1:1": [
            .init(en: "In the name", id: "Dengan nama", nl: "In de naam", fr: "Au nom", de: "Im Namen", zh: "奉…之名", ja: "御名において"),
            .init(en: "of Allah", id: "Allah", nl: "van Allah", fr: "d’Allah", de: "Allahs", zh: "真主", ja: "アッラーの"),
            .init(en: "the Entirely Merciful", id: "Maha Pengasih", nl: "de Erbarmer", fr: "le Tout Miséricordieux", de: "des Allerbarmers", zh: "至仁的", ja: "最も慈悲深き"),
            .init(en: "the Especially Merciful", id: "Maha Penyayang", nl: "de Meest Barmhartige", fr: "le Très Miséricordieux", de: "des Barmherzigen", zh: "至慈的", ja: "限りなく慈愛深き")
        ],
        "1:2": [
            .init(en: "All praise", id: "Segala puji", nl: "Alle lof", fr: "Louange", de: "Alles Lob", zh: "一切赞颂", ja: "すべての称賛は"),
            .init(en: "is for Allah", id: "bagi Allah", nl: "behoort aan Allah", fr: "à Allah", de: "gebührt Allah", zh: "全归真主", ja: "アッラーに"),
            .init(en: "Lord", id: "Tuhan", nl: "Heer", fr: "Seigneur", de: "dem Herrn", zh: "养主", ja: "主"),
            .init(en: "of the worlds", id: "semesta alam", nl: "der werelden", fr: "des mondes", de: "der Welten", zh: "众世界", ja: "万有の")
        ],
        "1:3": [
            .init(en: "The Entirely Merciful", id: "Maha Pengasih", nl: "De Erbarmer", fr: "Le Tout Miséricordieux", de: "Dem Allerbarmer", zh: "至仁的主", ja: "最も慈悲深き御方"),
            .init(en: "the Especially Merciful", id: "Maha Penyayang", nl: "de Meest Barmhartige", fr: "le Très Miséricordieux", de: "dem Barmherzigen", zh: "至慈的主", ja: "限りなく慈愛深き御方")
        ],
        "1:4": [
            .init(en: "Sovereign", id: "Pemilik", nl: "Heerser", fr: "Maître", de: "Dem Herrscher", zh: "执掌者", ja: "主宰者"),
            .init(en: "of the Day", id: "Hari", nl: "op de Dag", fr: "du Jour", de: "am Tag", zh: "之日", ja: "日の"),
            .init(en: "of Recompense", id: "Pembalasan", nl: "des Oordeels", fr: "de la Rétribution", de: "des Gerichts", zh: "报应", ja: "報いの")
        ],
        "1:5": [
            .init(en: "You alone", id: "Hanya kepada-Mu", nl: "U alleen", fr: "C’est Toi seul", de: "Dir allein", zh: "唯独你", ja: "あなたのみに"),
            .init(en: "we worship", id: "kami menyembah", nl: "aanbidden wij", fr: "que nous adorons", de: "dienen wir", zh: "我们崇拜", ja: "私たちは仕え"),
            .init(en: "and You alone", id: "dan hanya kepada-Mu", nl: "en U alleen", fr: "et c’est Toi seul", de: "und Dich allein", zh: "并唯独向你", ja: "あなたのみに"),
            .init(en: "we ask for help", id: "kami mohon pertolongan", nl: "smeken wij om hulp", fr: "dont nous implorons secours", de: "bitten wir um Hilfe", zh: "我们求助", ja: "助けを求めます")
        ],
        "1:6": [
            .init(en: "Guide us", id: "Tunjukilah kami", nl: "Leid ons", fr: "Guide-nous", de: "Leite uns", zh: "求你引导我们", ja: "私たちを導き給え"),
            .init(en: "to the path", id: "jalan", nl: "op het pad", fr: "dans le chemin", de: "den Weg", zh: "走上道路", ja: "道へ"),
            .init(en: "the straight", id: "yang lurus", nl: "het rechte", fr: "droit", de: "den geraden", zh: "正道", ja: "まっすぐな")
        ],
        "1:7": [
            .init(en: "The path", id: "Jalan", nl: "Het pad", fr: "Le chemin", de: "Den Weg", zh: "道路", ja: "道"),
            .init(en: "of those", id: "orang-orang yang", nl: "van degenen", fr: "de ceux", de: "derer", zh: "那些人", ja: "人々の"),
            .init(en: "You blessed", id: "Engkau beri nikmat", nl: "die U hebt begunstigd", fr: "que Tu as comblés", de: "denen Du Gnade erwiesen", zh: "你所施恩的", ja: "恩恵を授けた"),
            .init(en: "upon them", id: "atas mereka", nl: "op hen", fr: "de faveurs", de: "auf ihnen", zh: "于他们", ja: "彼らに"),
            .init(en: "not", id: "bukan", nl: "niet", fr: "non pas", de: "nicht", zh: "不是", ja: "ではなく"),
            .init(en: "those who earned wrath", id: "yang dimurkai", nl: "van hen onder toorn", fr: "des encourant colère", de: "derer im Zorn", zh: "受谴怒者", ja: "怒りを受けた者"),
            .init(en: "upon them", id: "atas mereka", nl: "op hen", fr: "sur eux", de: "über ihnen", zh: "于他们", ja: "彼らの"),
            .init(en: "and not", id: "dan bukan", nl: "en niet", fr: "ni", de: "und nicht", zh: "也不是", ja: "また〜でもなく"),
            .init(en: "those astray", id: "yang sesat", nl: "der dwalenden", fr: "des égarés", de: "der Irrenden", zh: "迷误者", ja: "迷える者")
        ],
        "112:1": [
            .init(en: "Say", id: "Katakanlah", nl: "Zeg", fr: "Dis", de: "Sag", zh: "你说", ja: "言え"),
            .init(en: "He", id: "Dia-lah", nl: "Hij", fr: "Il", de: "Er", zh: "他", ja: "かれは"),
            .init(en: "is Allah", id: "Allah", nl: "is Allah", fr: "est Allah", de: "ist Allah", zh: "是真主", ja: "アッラー"),
            .init(en: "One", id: "Yang Maha Esa", nl: "de Ene", fr: "Unique", de: "Einer", zh: "独一的", ja: "唯一なる御方")
        ],
        "112:2": [
            .init(en: "Allah", id: "Allah", nl: "Allah", fr: "Allah", de: "Allah", zh: "真主", ja: "アッラー"),
            .init(en: "the Eternal Refuge", id: "tempat bergantung", nl: "de Eeuwige Toevlucht", fr: "Le Seul imploré", de: "der Überlegene", zh: "万物所仰赖的", ja: "万物に頼られる御方")
        ],
        "112:3": [
            .init(en: "Not", id: "Tidak", nl: "Niet", fr: "Il n’a jamais", de: "Nicht", zh: "他没有", ja: "かれは"),
            .init(en: "He begets", id: "beranak", nl: "heeft Hij verwekt", fr: "engendré", de: "zeugt Er", zh: "生育", ja: "産まず"),
            .init(en: "and not", id: "dan tidak", nl: "en niet", fr: "et n’a pas", de: "und nicht", zh: "也没有", ja: "また"),
            .init(en: "is He born", id: "diperanakkan", nl: "is Hij verwekt", fr: "été engendré", de: "ist Er gezeugt", zh: "被生育", ja: "産まれず")
        ],
        "112:4": [
            .init(en: "And not", id: "Dan tidak", nl: "En niet", fr: "Et nul", de: "Und nicht", zh: "也没有", ja: "そしてない"),
            .init(en: "is", id: "ada", nl: "is er", fr: "n’est", de: "ist", zh: "存在", ja: "である"),
            .init(en: "for Him", id: "bagi-Nya", nl: "aan Hem", fr: "égal à Lui", de: "Ihm", zh: "与他", ja: "かれに"),
            .init(en: "equivalent", id: "setara", nl: "gelijkwaardig", fr: "pareil", de: "ebenbürtig", zh: "匹敌者", ja: "匹敵する"),
            .init(en: "anyone", id: "seorang pun", nl: "ook maar iemand", fr: "quiconque", de: "irgendjemand", zh: "任何一物", ja: "何一つ")
        ],
        "113:1": [
            .init(en: "Say", id: "Katakanlah", nl: "Zeg", fr: "Dis", de: "Sag", zh: "你说", ja: "言え"),
            .init(en: "I seek refuge", id: "aku berlindung", nl: "ik zoek toevlucht", fr: "je cherche protection", de: "ich nehme Zuflucht", zh: "我求庇佑", ja: "私は庇護を求める"),
            .init(en: "in the Lord", id: "kepada Tuhan", nl: "bij de Heer", fr: "auprès du Seigneur", de: "beim Herrn", zh: "于养主", ja: "主のもとに"),
            .init(en: "of daybreak", id: "waktu subuh", nl: "van de dageraad", fr: "de l’aube", de: "des Tagesanbruchs", zh: "曙光的", ja: "黎明の")
        ],
        "114:1": [
            .init(en: "Say", id: "Katakanlah", nl: "Zeg", fr: "Dis", de: "Sag", zh: "你说", ja: "言え"),
            .init(en: "I seek refuge", id: "aku berlindung", nl: "ik zoek toevlucht", fr: "je cherche protection", de: "ich nehme Zuflucht", zh: "我求庇佑", ja: "私は庇護を求める"),
            .init(en: "in the Lord", id: "kepada Tuhan", nl: "bij de Heer", fr: "auprès du Seigneur", de: "beim Herrn", zh: "于养主", ja: "主のもとに"),
            .init(en: "of mankind", id: "manusia", nl: "der mensen", fr: "des hommes", de: "der Menschen", zh: "世人的", ja: "人々の")
        ],
        "114:2": [
            .init(en: "The Sovereign", id: "Raja", nl: "De Koning", fr: "Le Souverain", de: "Dem König", zh: "君王", ja: "王"),
            .init(en: "of mankind", id: "manusia", nl: "der mensen", fr: "des hommes", de: "der Menschen", zh: "世人的", ja: "人々の")
        ],
        "114:3": [
            .init(en: "The God", id: "Sembahan", nl: "De God", fr: "Le Dieu", de: "Dem Gott", zh: "神明", ja: "神"),
            .init(en: "of mankind", id: "manusia", nl: "der mensen", fr: "des hommes", de: "der Menschen", zh: "世人的", ja: "人々の")
        ]
    ]

    private nonisolated static let coreGlossary: [String: WBWGloss7] = [
        "الله": .init(en: "Allah", id: "Allah", nl: "Allah", fr: "Allah", de: "Allah", zh: "真主", ja: "アッラー"),
        "لله": .init(en: "for Allah", id: "bagi Allah", nl: "voor Allah", fr: "à Allah", de: "für Allah", zh: "归于真主", ja: "アッラーに"),
        "بالله": .init(en: "in Allah", id: "kepada Allah", nl: "in Allah", fr: "en Allah", de: "an Allah", zh: "归信真主", ja: "アッラーを"),
        "رب": .init(en: "Lord", id: "Tuhan", nl: "Heer", fr: "Seigneur", de: "Herr", zh: "养主", ja: "主"),
        "ربنا": .init(en: "Our Lord", id: "Ya Tuhan kami", nl: "Onze Heer", fr: "Notre Seigneur", de: "Unser Herr", zh: "我们的主", ja: "私たちの主よ"),
        "ربكم": .init(en: "your Lord", id: "Tuhanmu", nl: "jullie Heer", fr: "votre Seigneur", de: "euer Herr", zh: "你们的主", ja: "あなたがたの主"),
        "ربهم": .init(en: "their Lord", id: "Tuhan mereka", nl: "hun Heer", fr: "leur Seigneur", de: "ihr Herr", zh: "他们的主", ja: "彼らの主"),
        "الرحمن": .init(en: "the Most Merciful", id: "Maha Pengasih", nl: "de Erbarmer", fr: "le Tout Miséricordieux", de: "der Allerbarmer", zh: "至仁的主", ja: "最も慈悲深き御方"),
        "الرحيم": .init(en: "the Especially Merciful", id: "Maha Penyayang", nl: "de Barmhartige", fr: "le Très Miséricordieux", de: "der Barmherzige", zh: "至慈的主", ja: "慈愛あまねき御方"),
        "الحمد": .init(en: "All praise", id: "Segala puji", nl: "Alle lof", fr: "La louange", de: "Alles Lob", zh: "一切赞颂", ja: "すべての称賛"),
        "العالمين": .init(en: "the worlds", id: "semesta alam", nl: "de werelden", fr: "les mondes", de: "die Welten", zh: "众世界", ja: "万有"),
        "قل": .init(en: "Say", id: "Katakanlah", nl: "Zeg", fr: "Dis", de: "Sag", zh: "你说", ja: "言え"),
        "قال": .init(en: "He said", id: "Berkata", nl: "Hij zei", fr: "Il dit", de: "Er sagte", zh: "他说", ja: "彼は言った"),
        "قالوا": .init(en: "They said", id: "Mereka berkata", nl: "Zij zeiden", fr: "Ils dirent", de: "Sie sagten", zh: "他们说", ja: "彼らは言った"),
        "ان": .init(en: "Indeed", id: "Sesungguhnya", nl: "Voorwaar", fr: "Certes", de: "Gewiss", zh: "确实", ja: "まことに"),
        "انما": .init(en: "Only", id: "Sesungguhnya hanyalah", nl: "Slechts", fr: "Seulement", de: "Nur", zh: "只是", ja: "ただ〜のみ"),
        "من": .init(en: "from / who", id: "dari / siapa", nl: "van / wie", fr: "de / qui", de: "von / wer", zh: "从 / 谁", ja: "から / 誰"),
        "في": .init(en: "in", id: "di dalam", nl: "in", fr: "dans", de: "in", zh: "在…之中", ja: "の中に"),
        "على": .init(en: "upon", id: "atas", nl: "op", fr: "sur", de: "auf", zh: "在…之上", ja: "の上に"),
        "الى": .init(en: "to", id: "kepada", nl: "naar", fr: "vers", de: "zu", zh: "向", ja: "へ"),
        "عن": .init(en: "from / about", id: "dari / tentang", nl: "van / over", fr: "de / au sujet", de: "von / über", zh: "关于", ja: "について"),
        "مع": .init(en: "with", id: "bersama", nl: "met", fr: "avec", de: "mit", zh: "同…一起", ja: "と共に"),
        "لا": .init(en: "no / not", id: "tidak", nl: "niet", fr: "non / ne", de: "nicht", zh: "不", ja: "ない"),
        "ما": .init(en: "what / not", id: "apa / tidak", nl: "wat / niet", fr: "ce que", de: "was / nicht", zh: "所…的", ja: "もの"),
        "لم": .init(en: "did not", id: "tidak", nl: "niet", fr: "n’a pas", de: "nicht", zh: "未曾", ja: "しなかった"),
        "لن": .init(en: "never", id: "tidak akan", nl: "nooit", fr: "jamais", de: "niemals", zh: "绝不", ja: "決して〜ない"),
        "الا": .init(en: "except", id: "kecuali", nl: "behalve", fr: "sauf", de: "außer", zh: "唯除", ja: "以外に"),
        "يايها": .init(en: "O you", id: "Wahai", nl: "O jullie", fr: "Ô vous", de: "O ihr", zh: "众人啊", ja: "人々よ"),
        "الذين": .init(en: "those who", id: "orang-orang yang", nl: "degenen die", fr: "ceux qui", de: "diejenigen, die", zh: "那些…的人", ja: "〜する人々"),
        "الذي": .init(en: "the one who", id: "yang", nl: "degene die", fr: "celui qui", de: "derjenige, der", zh: "那位", ja: "〜する御方"),
        "امنوا": .init(en: "believed", id: "beriman", nl: "geloven", fr: "croient", de: "glauben", zh: "信道", ja: "信仰した"),
        "وعملوا": .init(en: "and did", id: "dan beramal", nl: "en verrichten", fr: "et accomplissent", de: "und tun", zh: "并力行", ja: "そして行った"),
        "الصالحات": .init(en: "righteous deeds", id: "kebajikan", nl: "goede daden", fr: "bonnes œuvres", de: "rechtschaffene Werke", zh: "善功", ja: "善行"),
        "الناس": .init(en: "mankind", id: "manusia", nl: "de mensen", fr: "les hommes", de: "die Menschen", zh: "世人", ja: "人々"),
        "الكتاب": .init(en: "the Book", id: "Kitab", nl: "het Boek", fr: "le Livre", de: "das Buch", zh: "经典", ja: "啓典"),
        "القران": .init(en: "the Qur'an", id: "Al-Qur'an", nl: "de Koran", fr: "le Coran", de: "der Qur'an", zh: "古兰经", ja: "クルアーン"),
        "الحق": .init(en: "the Truth", id: "kebenaran", nl: "de Waarheid", fr: "la Vérité", de: "die Wahrheit", zh: "真理", ja: "真理"),
        "النور": .init(en: "the Light", id: "cahaya", nl: "het Licht", fr: "la Lumière", de: "das Licht", zh: "光明", ja: "光"),
        "السماوات": .init(en: "the heavens", id: "langit", nl: "de hemelen", fr: "les cieux", de: "die Himmel", zh: "诸天", ja: "諸天"),
        "السماء": .init(en: "the sky", id: "langit", nl: "de hemel", fr: "le ciel", de: "der Himmel", zh: "天空", ja: "天"),
        "الارض": .init(en: "the earth", id: "bumi", nl: "de aarde", fr: "la terre", de: "die Erde", zh: "大地", ja: "大地"),
        "والارض": .init(en: "and the earth", id: "dan bumi", nl: "en de aarde", fr: "et la terre", de: "und die Erde", zh: "与大地", ja: "そして大地"),
        "يوم": .init(en: "Day", id: "hari", nl: "Dag", fr: "Jour", de: "Tag", zh: "日", ja: "日"),
        "اليوم": .init(en: "the Day", id: "hari", nl: "de Dag", fr: "le Jour", de: "der Tag", zh: "那日", ja: "その日"),
        "الدين": .init(en: "the Religion / Judgment", id: "agama / pembalasan", nl: "de Godsdienst / het Oordeel", fr: "la Religion / le Jugement", de: "die Religion / das Gericht", zh: "宗教 / 报应", ja: "宗教・報い"),
        "الاخر": .init(en: "the Last", id: "akhir", nl: "de Laatste", fr: "le Dernier", de: "der Jüngste", zh: "末后", ja: "最後の"),
        "الجنه": .init(en: "Paradise", id: "surga", nl: "het Paradijs", fr: "le Paradis", de: "das Paradies", zh: "乐园", ja: "楽園"),
        "النار": .init(en: "the Fire", id: "neraka", nl: "het Vuur", fr: "le Feu", de: "das Feuer", zh: "火狱", ja: "業火"),
        "الصلاه": .init(en: "the Prayer", id: "shalat", nl: "het Gebed", fr: "la Prière", de: "das Gebet", zh: "拜功", ja: "礼拝"),
        "الزكاه": .init(en: "Zakah", id: "zakat", nl: "de Zakaat", fr: "la Zakât", de: "die Zakah", zh: "天课", ja: "ザカート"),
        "الصبر": .init(en: "patience", id: "sabar", nl: "geduld", fr: "patience", de: "Geduld", zh: "坚忍", ja: "忍耐"),
        "التقوى": .init(en: "piety", id: "takwa", nl: "godsvrucht", fr: "piété", de: "Gottesfurcht", zh: "敬畏", ja: "敬虔"),
        "عليم": .init(en: "All-Knowing", id: "Maha Mengetahui", nl: "Alwetend", fr: "Omniscient", de: "Allwissend", zh: "全知的", ja: "全知なる"),
        "حكيم": .init(en: "All-Wise", id: "Mahabijaksana", nl: "Alwijs", fr: "Sage", de: "Allweise", zh: "至睿的", ja: "至賢なる"),
        "غفور": .init(en: "All-Forgiving", id: "Maha Pengampun", nl: "Vergevingsgezind", fr: "Pardonneur", de: "Allvergebend", zh: "至赦的", ja: "寛容なる"),
        "رحيم": .init(en: "Merciful", id: "Maha Penyayang", nl: "Barmhartig", fr: "Miséricordieux", de: "Barmherzig", zh: "至慈的", ja: "慈悲深き"),
        "قدير": .init(en: "All-Powerful", id: "Mahakuasa", nl: "Almachtig", fr: "Omnipotent", de: "Allmächtig", zh: "全能的", ja: "全能なる"),
        "سميع": .init(en: "All-Hearing", id: "Maha Mendengar", nl: "Alhorend", fr: "Audient", de: "Allhörend", zh: "全聪的", ja: "全聴なる"),
        "بصير": .init(en: "All-Seeing", id: "Maha Melihat", nl: "Alziend", fr: "Clairvoyant", de: "Allsehend", zh: "全明的", ja: "全視なる"),
        "هو": .init(en: "He", id: "Dia", nl: "Hij", fr: "Il", de: "Er", zh: "他", ja: "かれ"),
        "هم": .init(en: "they", id: "mereka", nl: "zij", fr: "eux", de: "sie", zh: "他们", ja: "彼ら"),
        "انتم": .init(en: "you all", id: "kamu", nl: "jullie", fr: "vous", de: "ihr", zh: "你们", ja: "あなたがた"),
        "نحن": .init(en: "We", id: "Kami", nl: "Wij", fr: "Nous", de: "Wir", zh: "我们", ja: "われら"),
        "هذا": .init(en: "this", id: "ini", nl: "dit", fr: "ceci", de: "dies", zh: "这", ja: "これ"),
        "ذلك": .init(en: "that", id: "itu", nl: "dat", fr: "cela", de: "jenes", zh: "那", ja: "それ"),
        "اوليك": .init(en: "those", id: "mereka itulah", nl: "zij", fr: "ceux-là", de: "jene", zh: "那些人", ja: "それらの人々"),
        "كان": .init(en: "was / is", id: "adalah", nl: "is / was", fr: "est / était", de: "ist / war", zh: "是", ja: "である"),
        "شيء": .init(en: "thing", id: "sesuatu", nl: "iets", fr: "chose", de: "Ding", zh: "事物", ja: "物事"),
        "كل": .init(en: "every / all", id: "setiap", nl: "elk / alle", fr: "tout / chaque", de: "jedes / alle", zh: "一切 / 每个", ja: "すべての")
    ]
}

// MARK: - Right-to-Left Wrapping Word-by-Word Layout & Ayah View

struct QuranRTLFlowLayout: Layout {
    var horizontalSpacing: CGFloat = 8
    var verticalSpacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = max(120, proposal.width ?? 340)
        var currentRowW: CGFloat = 0
        var currentRowH: CGFloat = 0
        var totalH: CGFloat = 0

        for sub in subviews {
            let sz = sub.sizeThatFits(.unspecified)
            let needed = currentRowW == 0 ? sz.width : (currentRowW + horizontalSpacing + sz.width)
            if needed > maxW && currentRowW > 0 {
                totalH += currentRowH + verticalSpacing
                currentRowW = sz.width
                currentRowH = sz.height
            } else {
                currentRowW = needed
                currentRowH = max(currentRowH, sz.height)
            }
        }
        totalH += currentRowH
        return CGSize(width: maxW, height: totalH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var cursorX = bounds.maxX
        var cursorY = bounds.minY
        var rowH: CGFloat = 0

        for sub in subviews {
            let sz = sub.sizeThatFits(.unspecified)
            if (cursorX - sz.width) < bounds.minX && cursorX < bounds.maxX {
                cursorY += rowH + verticalSpacing
                cursorX = bounds.maxX
                rowH = 0
            }
            sub.place(
                at: CGPoint(x: cursorX - sz.width, y: cursorY),
                anchor: .topLeading,
                proposal: ProposedViewSize(sz)
            )
            cursorX -= (sz.width + horizontalSpacing)
            rowH = max(rowH, sz.height)
        }
    }
}

private struct ProgressiveWordMaskOverlay<Content: View>: View {
    @ObservedObject var scrubber: QuranAudioScrubberState
    let wordPosition: Int
    let isRTL: Bool
    @ViewBuilder let filledContent: () -> Content

    var body: some View {
        let fill: CGFloat = (scrubber.activeWordPosition == wordPosition)
            ? CGFloat(min(1.0, max(0.0, scrubber.activeWordFill)))
            : 0

        filledContent()
            .mask(alignment: isRTL ? .trailing : .leading) {
                GeometryReader { geo in
                    Rectangle()
                        .frame(width: max(0, geo.size.width * fill))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: isRTL ? .trailing : .leading)
                }
            }
            .allowsHitTesting(false)
    }
}

struct QuranWordByWordAyahView: View {
    @Environment(\.quranTheme) private var theme
    @ObservedObject private var wbwService = QuranWordByWordService.shared

    let surahNumber: Int
    let ayah: Ayah
    let language: AppLanguage
    let arabicFont: Font
    let isDark: Bool
    let showTajwid: Bool
    let showTransliteration: Bool
    var activeWordPosition: Int? = nil
    var audioScrubber: QuranAudioScrubberState? = nil
    var onTapWord: ((Int) -> Void)? = nil
    let onSelectAyah: () -> Void
    let onSelectTajwid: (TajwidRule, String) -> Void

    var body: some View {
        let t = theme.tokens
        let _ = wbwService.revision
        let wordItems = wbwService.words(surah: surahNumber, ayah: ayah, language: language)
        let isAyahReciting = (activeWordPosition != nil)

        QuranRTLFlowLayout(horizontalSpacing: 7, verticalSpacing: 9) {
            ForEach(wordItems) { item in
                let isCurrentWord = (activeWordPosition == item.position)
                let isSpokenWord: Bool = {
                    guard let pos = activeWordPosition else { return false }
                    return item.position < pos
                }()
                let baseWordAlpha: Double = {
                    guard isAyahReciting else { return 1.0 }
                    return isSpokenWord ? 1.0 : (showTajwid ? 0.26 : 0.20)
                }()
                let vividWordAccent: Color = (theme == .ink) ? t.softGold : t.accent
                let resolvedActiveBaseColor: Color = showTajwid ? t.primaryInk : vividWordAccent
                let coloredWord = QuranTajwidEngine.attributedSingleWord(
                    surahNumber: surahNumber,
                    ayahNumber: ayah.number,
                    wordText: item.arabic,
                    font: arabicFont,
                    baseColor: (isAyahReciting && isSpokenWord) ? resolvedActiveBaseColor : t.primaryInk,
                    isDark: isDark,
                    showTajwid: showTajwid
                )
                let activeSweepWord = QuranTajwidEngine.attributedSingleWord(
                    surahNumber: surahNumber,
                    ayahNumber: ayah.number,
                    wordText: item.arabic,
                    font: arabicFont,
                    baseColor: resolvedActiveBaseColor,
                    isDark: isDark,
                    showTajwid: showTajwid
                )

                VStack(spacing: 3.5) {
                    Text(coloredWord)
                        .opacity(baseWordAlpha)
                        .multilineTextAlignment(.center)
                        .environment(\.layoutDirection, .rightToLeft)
                        .overlay {
                            if isCurrentWord, let scrubber = audioScrubber {
                                ProgressiveWordMaskOverlay(
                                    scrubber: scrubber,
                                    wordPosition: item.position,
                                    isRTL: true
                                ) {
                                    Text(activeSweepWord)
                                        .multilineTextAlignment(.center)
                                        .environment(\.layoutDirection, .rightToLeft)
                                }
                            }
                        }
                        .environment(\.openURL, OpenURLAction { url in
                            if let parsed = QuranTajwidEngine.parseTajwidURL(url) {
                                onSelectTajwid(parsed.rule, parsed.snippet)
                                return .handled
                            }
                            if let onTapWord, activeWordPosition != nil {
                                onTapWord(item.position)
                            }
                            return .handled
                        })

                    if showTransliteration && !item.transliteration.isEmpty {
                        Text(item.transliteration)
                            .font(.system(size: 10.5, weight: .regular))
                            .italic()
                            .foregroundStyle(t.accent.opacity(isAyahReciting ? (isSpokenWord ? 0.90 : 0.38) : 0.88))
                            .lineLimit(1)
                            .overlay {
                                if isCurrentWord, let scrubber = audioScrubber {
                                    ProgressiveWordMaskOverlay(
                                        scrubber: scrubber,
                                        wordPosition: item.position,
                                        isRTL: false
                                    ) {
                                        Text(item.transliteration)
                                            .font(.system(size: 10.5, weight: .regular))
                                            .italic()
                                            .foregroundStyle(t.accent)
                                            .lineLimit(1)
                                    }
                                }
                            }
                    }

                    if !item.translation.isEmpty {
                        Text(item.translation)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(
                                isAyahReciting
                                    ? (isSpokenWord ? t.accent : t.secondaryInk.opacity(0.35))
                                    : t.secondaryInk
                            )
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .overlay {
                                if isCurrentWord, let scrubber = audioScrubber {
                                    ProgressiveWordMaskOverlay(
                                        scrubber: scrubber,
                                        wordPosition: item.position,
                                        isRTL: false
                                    ) {
                                        Text(item.translation)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(t.accent)
                                            .multilineTextAlignment(.center)
                                            .lineLimit(2)
                                    }
                                }
                            }
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .frame(minWidth: 46)
                .background(
                    t.insetSurface.opacity(isDark ? 0.38 : 0.48),
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(
                            isCurrentWord ? t.accent.opacity(isDark ? 0.48 : 0.36) : t.hairline.opacity(0.65),
                            lineWidth: isCurrentWord ? 1.0 : 0.65
                        )
                )
                .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .onTapGesture {
                    if let onTapWord, activeWordPosition != nil {
                        onTapWord(item.position)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

