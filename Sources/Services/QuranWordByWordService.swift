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

    private let storageDirectory: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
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
        if memoryCache[key] == nil, let diskMap = loadDisk(key: key) {
            memoryCache[key] = diskMap
            if let exact = diskMap[ayah.number], !exact.isEmpty {
                return exact
            }
        }
        return Self.offlineFallbackWords(surah: surah, ayah: ayah, language: language)
    }

    func ensureChapterLoaded(surah: Int, language: AppLanguage) async {
        let key = chapterKey(surah: surah, language: language)
        if let mem = memoryCache[key], !mem.isEmpty { return }
        if let disk = loadDisk(key: key), !disk.isEmpty {
            memoryCache[key] = disk
            revision &+= 1
            return
        }
        guard !loadingChapters.contains(key) else { return }
        loadingChapters.insert(key)
        defer { loadingChapters.remove(key) }

        do {
            let langParam = (language == .indonesian) ? "id" : "en"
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

            if !combined.isEmpty {
                memoryCache[key] = combined
                saveDisk(key: key, map: combined)
                revision &+= 1
            }
        } catch {
            // Keeps clean offline tokenized words & built-in glossary when offline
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

    nonisolated static func offlineFallbackWords(surah: Int, ayah: Ayah, language: AppLanguage) -> [QuranWordItem] {
        let tokens = splitUthmaniWords(ayah.arabic)
        let isEN = (language == .english)

        // Built-in exact word-by-word for Surah Al-Fatihah, Al-Ikhlas, Al-Falaq & An-Nas so first open is 100% complete even offline!
        let exactTable = builtInVerseGlosses["\(surah):\(ayah.number)"]
        return tokens.enumerated().map { idx, word in
            let gloss: String = {
                if let exactTable, idx < exactTable.count {
                    return isEN ? exactTable[idx].en : exactTable[idx].id
                }
                let norm = QuranTextNormalizer.normalizeArabic(word)
                if let hit = coreGlossary[norm] {
                    return isEN ? hit.en : hit.id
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

    private nonisolated static let builtInVerseGlosses: [String: [(en: String, id: String)]] = [
        "1:1": [("In the name", "Dengan nama"), ("of Allah", "Allah"), ("the Entirely Merciful", "Maha Pengasih"), ("the Especially Merciful", "Maha Penyayang")],
        "1:2": [("All praise", "Segala puji"), ("is for Allah", "bagi Allah"), ("Lord", "Tuhan"), ("of the worlds", "semesta alam")],
        "1:3": [("The Entirely Merciful", "Maha Pengasih"), ("the Especially Merciful", "Maha Penyayang")],
        "1:4": [("Sovereign", "Pemilik"), ("of the Day", "Hari"), ("of Recompense", "Pembalasan")],
        "1:5": [("You alone", "Hanya kepada-Mu"), ("we worship", "kami menyembah"), ("and You alone", "dan hanya kepada-Mu"), ("we ask for help", "kami mohon pertolongan")],
        "1:6": [("Guide us", "Tunjukilah kami"), ("to the path", "jalan"), ("the straight", "yang lurus")],
        "1:7": [("The path", "Jalan"), ("of those", "orang-orang yang"), ("You blessed", "Engkau beri nikmat"), ("upon them", "atas mereka"), ("not", "bukan"), ("those who earned wrath", "yang dimurkai"), ("upon them", "atas mereka"), ("and not", "dan bukan"), ("those astray", "yang sesat")],
        "112:1": [("Say", "Katakanlah"), ("He", "Dia-lah"), ("is Allah", "Allah"), ("One", "Yang Maha Esa")],
        "112:2": [("Allah", "Allah"), ("the Eternal Refuge", "tempat bergantung")],
        "112:3": [("Not", "Tidak"), ("He begets", "beranak"), ("and not", "dan tidak"), ("is He born", "diperanakkan")],
        "112:4": [("And not", "Dan tidak"), ("is", "ada"), ("for Him", "bagi-Nya"), ("equivalent", "setara"), ("anyone", "seorang pun")],
        "113:1": [("Say", "Katakanlah"), ("I seek refuge", "aku berlindung"), ("in the Lord", "kepada Tuhan"), ("of daybreak", "waktu subuh")],
        "113:2": [("From", "Dari"), ("the evil", "kejahatan"), ("of what", "apa yang"), ("He created", "Dia ciptakan")],
        "113:3": [("And from", "Dan dari"), ("the evil", "kejahatan"), ("of darkness", "malam gelap"), ("when", "apabila"), ("it settles", "telah kelam")],
        "113:4": [("And from", "Dan dari"), ("the evil", "kejahatan"), ("of the blowers", "penyihir yang meniup"), ("in", "pada"), ("the knots", "buhul-buhul")],
        "113:5": [("And from", "Dan dari"), ("the evil", "kejahatan"), ("of an envier", "pendengki"), ("when", "apabila"), ("he envies", "ia dengki")],
        "114:1": [("Say", "Katakanlah"), ("I seek refuge", "aku berlindung"), ("in the Lord", "kepada Tuhan"), ("of mankind", "manusia")],
        "114:2": [("The Sovereign", "Raja"), ("of mankind", "manusia")],
        "114:3": [("The God", "Sembahan"), ("of mankind", "manusia")],
        "114:4": [("From", "Dari"), ("the evil", "kejahatan"), ("of the whisperer", "bisikan setan"), ("who withdraws", "yang bersembunyi")],
        "114:5": [("Who", "Yang"), ("whispers", "membisikkan"), ("into", "ke dalam"), ("the breasts", "dada"), ("of mankind", "manusia")],
        "114:6": [("From among", "Dari golongan"), ("the jinn", "jin"), ("and mankind", "dan manusia")]
    ]

    private nonisolated static let coreGlossary: [String: (en: String, id: String)] = [
        "الله": ("Allah", "Allah"),
        "لله": ("for Allah", "bagi Allah"),
        "بالله": ("in Allah", "kepada Allah"),
        "رب": ("Lord", "Tuhan"),
        "ربنا": ("Our Lord", "Ya Tuhan kami"),
        "ربكم": ("your Lord", "Tuhanmu"),
        "ربهم": ("their Lord", "Tuhan mereka"),
        "الرحمن": ("the Most Merciful", "Maha Pengasih"),
        "الرحيم": ("the Especially Merciful", "Maha Penyayang"),
        "الحمد": ("All praise", "Segala puji"),
        "العالمين": ("the worlds", "semesta alam"),
        "قل": ("Say", "Katakanlah"),
        "قال": ("He said", "Berkata"),
        "قالوا": ("They said", "Mereka berkata"),
        "ان": ("Indeed", "Sesungguhnya"),
        "انما": ("Only", "Sesungguhnya hanyalah"),
        "من": ("from / who", "dari / siapa"),
        "في": ("in", "di dalam"),
        "على": ("upon", "atas"),
        "الى": ("to", "kepada"),
        "عن": ("from / about", "dari / tentang"),
        "مع": ("with", "bersama"),
        "لا": ("no / not", "tidak"),
        "ما": ("what / not", "apa / tidak"),
        "لم": ("did not", "tidak"),
        "لن": ("never", "tidak akan"),
        "الا": ("except", "kecuali"),
        "يايها": ("O you", "Wahai"),
        "الذين": ("those who", "orang-orang yang"),
        "الذي": ("the one who", "yang"),
        "امنوا": ("believed", "beriman"),
        "وعملوا": ("and did", "dan beramal"),
        "الصالحات": ("righteous deeds", "kebajikan"),
        "الناس": ("mankind", "manusia"),
        "الكتاب": ("the Book", "Kitab"),
        "القران": ("the Qur'an", "Al-Qur'an"),
        "الحق": ("the Truth", "kebenaran"),
        "النور": ("the Light", "cahaya"),
        "السماوات": ("the heavens", "langit"),
        "السماء": ("the sky", "langit"),
        "الارض": ("the earth", "bumi"),
        "والارض": ("and the earth", "dan bumi"),
        "يوم": ("Day", "hari"),
        "اليوم": ("the Day", "hari"),
        "الدين": ("the Religion / Judgment", "agama / pembalasan"),
        "الاخر": ("the Last", "akhir"),
        "الجنه": ("Paradise", "surga"),
        "النار": ("the Fire", "neraka"),
        "الصلاه": ("the Prayer", "shalat"),
        "الزكاه": ("Zakah", "zakat"),
        "الصبر": ("patience", "sabar"),
        "التقوى": ("piety", "takwa"),
        "عليم": ("All-Knowing", "Maha Mengetahui"),
        "حكيم": ("All-Wise", "Mahabijaksana"),
        "غفور": ("All-Forgiving", "Maha Pengampun"),
        "رحيم": ("Merciful", "Maha Penyayang"),
        "قدير": ("All-Powerful", "Mahakuasa"),
        "سميع": ("All-Hearing", "Maha Mendengar"),
        "بصير": ("All-Seeing", "Maha Melihat"),
        "هو": ("He", "Dia"),
        "هم": ("they", "mereka"),
        "انتم": ("you all", "kamu"),
        "نحن": ("We", "Kami"),
        "هذا": ("this", "ini"),
        "ذلك": ("that", "itu"),
        "اوليك": ("those", "mereka itulah"),
        "كان": ("was / is", "adalah"),
        "شيء": ("thing", "sesuatu"),
        "كل": ("every / all", "setiap")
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
                    return isSpokenWord ? 1.0 : 0.28
                }()
                let coloredWord = QuranTajwidEngine.attributedSingleWord(
                    surahNumber: surahNumber,
                    ayahNumber: ayah.number,
                    wordText: item.arabic,
                    font: arabicFont,
                    baseColor: (isAyahReciting && isSpokenWord) ? t.accent : t.primaryInk,
                    isDark: isDark,
                    showTajwid: showTajwid && !(isAyahReciting && isSpokenWord)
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
                                    Text(item.arabic)
                                        .font(arabicFont)
                                        .foregroundStyle(t.accent)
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
                            } else {
                                onSelectAyah()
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
                    } else {
                        onSelectAyah()
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

