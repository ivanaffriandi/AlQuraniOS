import Foundation
import SwiftUI

// MARK: - Classical Asbabun Nuzul & Surah Historical Context Service
// Combines curated classical Asbabun Nuzul narrations (Lubabun Nuqul — Imam As-Suyuthi, Al-Wahidi, Sahihayn & Kemenag RI)
// with permanent offline disk caching of Muqaddimah Tafsir Kemenag RI (ID) & Quran.com Chapter Historical Context (EN).

struct AsbabunNuzulNarration: Identifiable, Equatable, Sendable {
    let id: String
    let verseBadge: String
    let targetAyah: Int?
    let titleEN: String
    let titleID: String
    let narrativeEN: String
    let narrativeID: String
    let sourceEN: String
    let sourceID: String

    func title(for lang: AppLanguage) -> String {
        switch lang {
        case .indonesian: return titleID
        default: return titleEN
        }
    }

    func narrative(for lang: AppLanguage) -> String {
        switch lang {
        case .indonesian: return narrativeID
        default: return narrativeEN
        }
    }

    func source(for lang: AppLanguage) -> String {
        switch lang {
        case .indonesian: return sourceID
        default: return sourceEN
        }
    }
}

struct SurahExtendedContextPayload: Equatable, Sendable {
    let surahNumber: Int
    let language: AppLanguage
    let sourceLabel: String
    let paragraphs: [String]
}

private struct EQuranSurahDetailResponse: Decodable {
    struct Payload: Decodable {
        let deskripsi: String
    }
    let data: Payload
}

private struct QuranComChapterInfoResponse: Decodable {
    struct Payload: Decodable {
        let short_text: String?
        let text: String?
        let source: String?
    }
    let chapter_info: Payload
}

@MainActor
final class QuranSurahInfoService: ObservableObject {
    static let shared = QuranSurahInfoService()

    @Published private(set) var loadingKeys: Set<String> = []
    private var memoryCache: [String: SurahExtendedContextPayload] = [:]

    private let storageDirectory: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("SurahInfoLibrary", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    private func cacheKey(surah: Int, language: AppLanguage) -> String {
        "surah-info-\(language.rawValue)-\(surah)"
    }

    func isLoading(surah: Int, language: AppLanguage) -> Bool {
        loadingKeys.contains(cacheKey(surah: surah, language: language))
    }

    func cachedContext(surah: Int, language: AppLanguage) -> SurahExtendedContextPayload? {
        let key = cacheKey(surah: surah, language: language)
        if let mem = memoryCache[key] { return mem }
        let url = storageDirectory.appendingPathComponent("\(key).json")
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(DiskCachedContext.self, from: data),
           !decoded.paragraphs.isEmpty {
            let payload = SurahExtendedContextPayload(
                surahNumber: surah,
                language: language,
                sourceLabel: decoded.sourceLabel,
                paragraphs: decoded.paragraphs
            )
            memoryCache[key] = payload
            return payload
        }
        return nil
    }

    @discardableResult
    func loadExtendedContext(surah: Int, language: AppLanguage) async -> SurahExtendedContextPayload? {
        if let existing = cachedContext(surah: surah, language: language) {
            return existing
        }
        let key = cacheKey(surah: surah, language: language)
        guard !loadingKeys.contains(key) else { return nil }
        loadingKeys.insert(key)
        defer { loadingKeys.remove(key) }

        do {
            let payload: SurahExtendedContextPayload
            switch language {
            case .indonesian:
                payload = try await fetchKemenagIntroduction(surah: surah)
            default:
                payload = try await fetchQuranComChapterInfo(surah: surah, languageCode: language.quranComLanguageCode)
            }
            if !payload.paragraphs.isEmpty {
                memoryCache[key] = payload
                persistToDisk(key: key, payload: payload)
                return payload
            }
        } catch {
            // Silent fallback to built-in offline summary & curated Asbabun Nuzul
        }
        return nil
    }

    private struct DiskCachedContext: Codable {
        let sourceLabel: String
        let paragraphs: [String]
    }

    private func persistToDisk(key: String, payload: SurahExtendedContextPayload) {
        let record = DiskCachedContext(sourceLabel: payload.sourceLabel, paragraphs: payload.paragraphs)
        if let data = try? JSONEncoder().encode(record) {
            try? data.write(to: storageDirectory.appendingPathComponent("\(key).json"), options: .atomic)
        }
    }

    private func fetchKemenagIntroduction(surah: Int) async throws -> SurahExtendedContextPayload {
        guard let url = URL(string: "https://equran.id/api/v2/surat/\(surah)") else {
            throw URLError(.badURL)
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(EQuranSurahDetailResponse.self, from: data)
        let paragraphs = Self.cleanHTMLIntoParagraphs(decoded.data.deskripsi)
        return SurahExtendedContextPayload(
            surahNumber: surah,
            language: .indonesian,
            sourceLabel: "Muqaddimah Surah — Kementerian Agama RI",
            paragraphs: paragraphs
        )
    }

    private func fetchQuranComChapterInfo(surah: Int, languageCode: String = "en") async throws -> SurahExtendedContextPayload {
        guard let url = URL(string: "https://api.quran.com/api/v4/chapters/\(surah)/info?language=\(languageCode)") else {
            throw URLError(.badURL)
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            if languageCode != "en" {
                return try await fetchQuranComChapterInfo(surah: surah, languageCode: "en")
            }
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(QuranComChapterInfoResponse.self, from: data)
        let rawBody = (decoded.chapter_info.text?.isEmpty == false ? decoded.chapter_info.text : decoded.chapter_info.short_text) ?? ""
        let allParagraphs = Self.cleanHTMLIntoParagraphs(rawBody)
        if allParagraphs.isEmpty && languageCode != "en" {
            return try await fetchQuranComChapterInfo(surah: surah, languageCode: "en")
        }
        let conciseParagraphs = Array(allParagraphs.prefix(7))
        let src = decoded.chapter_info.source?.trimmingCharacters(in: .whitespacesAndNewlines)
        let label = (src != nil && !src!.isEmpty) ? "Quran.com Classical Archive · \(src!)" : "Quran.com Classical Chapter Info"
        return SurahExtendedContextPayload(
            surahNumber: surah,
            language: AppLanguage(rawValue: languageCode) ?? .english,
            sourceLabel: label,
            paragraphs: conciseParagraphs
        )
    }

    nonisolated static func cleanHTMLIntoParagraphs(_ raw: String) -> [String] {
        guard !raw.isEmpty else { return [] }
        var working = raw
            .replacingOccurrences(of: "</p>", with: "\n\n", options: .caseInsensitive)
            .replacingOccurrences(of: "</h2>", with: "\n\n", options: .caseInsensitive)
            .replacingOccurrences(of: "</h3>", with: "\n\n", options: .caseInsensitive)
            .replacingOccurrences(of: "</li>", with: "\n", options: .caseInsensitive)
            .replacingOccurrences(of: "<br>", with: "\n", options: .caseInsensitive)
            .replacingOccurrences(of: "<br/>", with: "\n", options: .caseInsensitive)
            .replacingOccurrences(of: "<br />", with: "\n", options: .caseInsensitive)

        // Strip remaining HTML tags cleanly
        working = working.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)

        // Decode common HTML entities
        let entities: [(String, String)] = [
            ("&nbsp;", " "),
            ("&amp;", "&"),
            ("&quot;", "\""),
            ("&#39;", "'"),
            ("&apos;", "'"),
            ("&ldquo;", "“"),
            ("&rdquo;", "”"),
            ("&lsquo;", "‘"),
            ("&rsquo;", "’"),
            ("&ndash;", "–"),
            ("&mdash;", "—"),
            ("&lt;", "<"),
            ("&gt;", ">")
        ]
        for (entity, replacement) in entities {
            working = working.replacingOccurrences(of: entity, with: replacement)
        }

        return working
            .components(separatedBy: "\n")
            .map { $0.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count >= 24 }
    }

    // MARK: - Offline Revelation Period Overview (Guaranteed for All 114 Surahs)

    nonisolated static func offlinePeriodSummary(for surah: Surah, language: AppLanguage) -> String {
        let meaning = surah.meaning(for: language)
        if surah.isMakkiyah {
            return L.m(
                language,
                en: "Surah \(surah.name) (\"\(meaning)\") belongs to the Meccan (Makkiyah) revelation phase before the Hijrah to Madinah, comprising \(surah.ayahCount) verses starting on Mushaf page \(surah.startPage) (Juz \(surah.startJuz)). Meccan Surahs establish pure monotheism (Tawhid), certainty in the Hereafter, moral resilience, and reflection upon creation and prophetic history.",
                id: "Surah \(surah.name) (\"\(meaning)\") termasuk kelompok surah Makkiyah yang diturunkan sebelum Hijrah ke Madinah, terdiri atas \(surah.ayahCount) ayat mulai halaman Mushaf \(surah.startPage) (Juz \(surah.startJuz)). Surah-surah Makkiyah menitikberatkan kemurnian tauhid, keimanan terhadap hari akhir, keteguhan akhlak, serta tadabbur atas penciptaan dan sejarah para nabi.",
                nl: "Soera \(surah.name) (\"\(meaning)\") behoort tot de Mekkaanse (Makkiyah) openbaringsperiode vóór de Hidjra naar Medina en telt \(surah.ayahCount) verzen vanaf Mushaf-pagina \(surah.startPage) (Juz \(surah.startJuz)). Mekkaanse soera’s vestigen het zuivere monotheïsme (Tawhid), het geloof in het Hiernamaals, morele standvastigheid en bezinning op de schepping.",
                fr: "La sourate \(surah.name) (« \(meaning) ») appartient à la période mecquoise (Makkiyah) avant l’Hégire vers Médine et compte \(surah.ayahCount) versets à partir de la page \(surah.startPage) du Mushaf (Juz \(surah.startJuz)). Les sourates mecquoises établissent le monothéisme pur (Tawhid), la foi en l’au-delà et la méditation sur la création.",
                de: "Sure \(surah.name) („\(meaning)“) gehört zur mekkanischen Offenbarungsperiode (Makkiyah) vor der Hidschra nach Medina und umfasst \(surah.ayahCount) Verse ab Mushaf-Seite \(surah.startPage) (Juz \(surah.startJuz)). Mekkanische Suren verankern den reinen Monotheismus (Tauhid), die Gewissheit über das Jenseits und die Betrachtung der Schöpfung.",
                zh: "《\(meaning)》（\(surah.name)）属于迁徙麦地那之前的麦加期（Makkiyah）启示，共 \(surah.ayahCount) 节经文，始于定本第 \(surah.startPage) 页（第 \(surah.startJuz) 卷）。麦加期各章着重确立认主独一（Tawhid）、后世信念、道德坚韧以及对造化与先知历史的沉思。",
                ja: "スーラ・\(surah.name)（「\(meaning)」）はマディーナへのヒジュラ以前に啓示されたマッカ期（マッキーヤ）の章で、ムスハフ \(surah.startPage) ページ（第 \(surah.startJuz) ジュズウ）から始まる全 \(surah.ayahCount) 節から成ります。純粋な唯一神信仰（タウヒード）、来世への確信、創造と預言者たちの歴史への省察を軸としています。"
            )
        } else {
            return L.m(
                language,
                en: "Surah \(surah.name) (\"\(meaning)\") belongs to the Medinan (Madaniyah) revelation phase after the Hijrah to Madinah, comprising \(surah.ayahCount) verses starting on Mushaf page \(surah.startPage) (Juz \(surah.startJuz)). Medinan Surahs guide worship, family and civic justice, social ethics, and the spiritual cohesion of the Muslim community.",
                id: "Surah \(surah.name) (\"\(meaning)\") termasuk kelompok surah Madaniyah yang diturunkan setelah Hijrah ke Madinah, terdiri atas \(surah.ayahCount) ayat mulai halaman Mushaf \(surah.startPage) (Juz \(surah.startJuz)). Surah-surah Madaniyah membimbing tatanan ibadah, hukum keluarga dan kemasyarakatan, adab sosial, serta keutuhan umat.",
                nl: "Soera \(surah.name) (\"\(meaning)\") behoort tot de Medinensische (Madaniyah) openbaringsperiode na de Hidjra naar Medina en telt \(surah.ayahCount) verzen vanaf Mushaf-pagina \(surah.startPage) (Juz \(surah.startJuz)). Medinensische soera’s bieden leiding over aanbidding, familie- en maatschappelijke rechtvaardigheid en sociale ethiek.",
                fr: "La sourate \(surah.name) (« \(meaning) ») appartient à la période médinoise (Madaniyah) après l’Hégire vers Médine et compte \(surah.ayahCount) versets à partir de la page \(surah.startPage) du Mushaf (Juz \(surah.startJuz)). Les sourates médinoises guident le culte, la justice familiale et sociale ainsi que l’éthique communautaire.",
                de: "Sure \(surah.name) („\(meaning)“) gehört zur medinensischen Offenbarungsperiode (Madaniyah) nach der Hidschra nach Medina und umfasst \(surah.ayahCount) Verse ab Mushaf-Seite \(surah.startPage) (Juz \(surah.startJuz)). Medinensische Suren leiten Gottesdienst, Familien- und Sozialgerechtigkeit sowie gesellschaftliche Ethik.",
                zh: "《\(meaning)》（\(surah.name)）属于迁徙麦地那之后的麦地那期（Madaniyah）启示，共 \(surah.ayahCount) 节经文，始于定本第 \(surah.startPage) 页（第 \(surah.startJuz) 卷）。麦地那期各章指导礼拜功修、家庭与社会公义、伦理礼仪以及社群精神凝聚。",
                ja: "スーラ・\(surah.name)（「\(meaning)」）はマディーナへのヒジュラ以降に啓示されたマディーナ期（マダニーヤ）の章で、ムスハフ \(surah.startPage) ページ（第 \(surah.startJuz) ジュズウ）から始まる全 \(surah.ayahCount) 節から成ります。礼拝の実践、家族や社会の公正、倫理と共同体の調和を導いています。"
            )
        }
    }

    // MARK: - Curated Classical Asbabun Nuzul Narrations

    nonisolated static func curatedNarrations(for surahNumber: Int) -> [AsbabunNuzulNarration] {
        switch surahNumber {
        case 1:
            return [
                AsbabunNuzulNarration(
                    id: "1-complete",
                    verseBadge: "QS. 1:1–7",
                    targetAyah: 1,
                    titleEN: "The Opening & Greatest Chapter of the Qur'an",
                    titleID: "Pembuka & Surah paling Agung dalam Al-Qur'an",
                    narrativeEN: "Surah Al-Fatihah was the earliest complete Surah revealed in Makkah as the foundation of daily prayer (Salah). In Sahih Al-Bukhari, the Prophet ﷺ taught Abu Sa'id ibn Al-Mu'alla that Al-Fatihah is the greatest Surah in the Qur'an — 'As-Sab'ul Mathani' (the Seven Oft-Repeated Verses) — recited in every unit of prayer as a direct dialogue between servant and Lord.",
                    narrativeID: "Surah Al-Fatihah merupakan surah lengkap pertama yang diturunkan di Makkah sebagai rukun shalat harian. Dalam Shahih Al-Bukhari, Nabi ﷺ mengajarkan kepada Abu Sa'id bin Al-Mu'alla bahwa Al-Fatihah adalah surah paling agung dalam Al-Qur'an — As-Sab'ul Matsani (tujuh ayat yang diulang-ulang) — yang menjadi dialog langsung antara hamba dengan Rabb-nya di setiap rakaat.",
                    sourceEN: "Sahih Al-Bukhari 4474 · Sahih Muslim 395",
                    sourceID: "HR. Al-Bukhari no. 4474 & Muslim no. 395"
                )
            ]
        case 2:
            return [
                AsbabunNuzulNarration(
                    id: "2-144",
                    verseBadge: "QS. 2:144",
                    targetAyah: 144,
                    titleEN: "Changing of the Qibla toward Masjid al-Haram",
                    titleID: "Pemindahan Arah Kiblat ke Masjidil Haram",
                    narrativeEN: "For sixteen or seventeen months after arriving in Madinah, the Prophet ﷺ and the believers prayed facing Bayt al-Maqdis while he longed in his heart to face the Ka'bah built by Ibrahim (AS), frequently looking up toward the sky in hope of revelation. Allah then sent down QS. 2:144 directing believers toward Masjid al-Haram.",
                    narrativeID: "Selama enam belas atau tujuh belas bulan setelah tiba di Madinah, Nabi ﷺ dan kaum mukminin shalat menghadap Baitul Maqdis, seraya beliau berharap di dalam hati agar kiblat diarahkan ke Ka'bah dan kerap menengadah ke langit menanti wahyu. Allah pun menurunkan QS. Al-Baqarah ayat 144 yang memerintahkan menghadap ke Masjidil Haram.",
                    sourceEN: "Sahih Al-Bukhari 399 · Sahih Muslim 525",
                    sourceID: "HR. Al-Bukhari no. 399 & Muslim no. 525"
                ),
                AsbabunNuzulNarration(
                    id: "2-285",
                    verseBadge: "QS. 2:284–286",
                    targetAyah: 285,
                    titleEN: "Mercy & Relief in the Closing Verses",
                    titleID: "Kemudahan & Rahmat pada Dua Ayat Penutup",
                    narrativeEN: "When QS. 2:284 was revealed stating that Allah accounts for what is concealed within souls, the Companions felt deep awe and knelt before the Prophet ﷺ saying they could bear prayer, fasting, and charity, yet feared inward whispers beyond their control. When they responded 'We hear and we obey,' Allah sent down QS. 2:285–286 affirming: 'Allah does not burden a soul beyond its capacity.'",
                    narrativeID: "Ketika QS. Al-Baqarah ayat 284 turun tentang perhitungan atas isi hati, para sahabat merasa gentar lalu menghadap Nabi ﷺ karena khawatir atas lintasan batin di luar kuasa mereka. Setelah mereka tunduk dengan ucapan 'Kami dengar dan kami taat' (Sami'na wa atha'na), Allah menurunkan ayat 285–286 sebagai keringanan dan rahmat: 'Allah tidak membebani seseorang melainkan sesuai kesanggupannya.'",
                    sourceEN: "Sahih Muslim 125 · Lubabun Nuqul (As-Suyuthi)",
                    sourceID: "HR. Muslim no. 125 · Lubabun Nuqul (Imam As-Suyuthi)"
                )
            ]
        case 3:
            return [
                AsbabunNuzulNarration(
                    id: "3-1",
                    verseBadge: "QS. 3:1–83",
                    targetAyah: 1,
                    titleEN: "Delegation of Najran & Lessons of Uhud",
                    titleID: "Utusan Najran & Hikmah Peristiwa Uhud",
                    narrativeEN: "Classical biographers and Imam As-Suyuthi record that the opening more than eighty verses of Ali 'Imran were revealed when a sixty-member Christian delegation from Najran visited the Prophet ﷺ in Madinah to discuss the nature of Prophet 'Isa (Jesus, AS), while the latter half of the Surah addresses steadfastness and healing following the Battle of Uhud.",
                    narrativeID: "Para ulama sirah dan Imam As-Suyuthi mencatat bahwa lebih dari delapan puluh ayat awal Surah Ali 'Imran turun berkaitan dengan kedatangan utusan Nasrani Najran ke Madinah yang berdialog dengan Nabi ﷺ mengenai hakikat Nabi 'Isa AS, sedangkan paruh kedua surah menguatkan kesabaran dan evaluasi kaum muslimin pasca Perang Uhud.",
                    sourceEN: "Tafsir Ibn Kathir · Lubabun Nuqul (As-Suyuthi)",
                    sourceID: "Tafsir Ibnu Katsir · Lubabun Nuqul (Imam As-Suyuthi)"
                ),
                AsbabunNuzulNarration(
                    id: "3-190",
                    verseBadge: "QS. 3:190–191",
                    targetAyah: 190,
                    titleEN: "Night Contemplation of the Heavens & Earth",
                    titleID: "Tafakkur Malam atas Penciptaan Langit & Bumi",
                    narrativeEN: "Aishah (RA) and Ibn 'Abbas (RA) narrated that when QS. 3:190–191 were revealed in the late night, the Prophet ﷺ stood in prayer weeping deeply until dawn, then said: 'Woe to the one who reads these verses and does not reflect upon them.'",
                    narrativeID: "Diriwayatkan dari 'Aisyah RA dan Ibnu 'Abbas RA bahwa ketika QS. Ali 'Imran ayat 190–191 turun pada malam hari, Nabi ﷺ mendirikan shalat malam sambil menangis khusyuk hingga menjelang Subuh, lalu bersabda tentang pentingnya merenungi ayat-ayat penciptaan langit dan bumi tersebut.",
                    sourceEN: "Sahih Ibn Hibban 620 · Tafsir Ibn Kathir",
                    sourceID: "HR. Ibnu Hibban no. 620 · Tafsir Ibnu Katsir"
                )
            ]
        case 4:
            return [
                AsbabunNuzulNarration(
                    id: "4-11",
                    verseBadge: "QS. 4:1–12",
                    targetAyah: 11,
                    titleEN: "Protection of Orphans & Women's Inheritance Rights",
                    titleID: "Perlindungan Anak Yatim & Hak Waris Perempuan",
                    narrativeEN: "Jabir ibn 'Abdillah (RA) narrated that the widow of Sa'd ibn Ar-Rabi' (martyred at Uhud) came to the Prophet ﷺ with her two daughters after their uncle took the entire estate under pre-Islamic custom. In response, the inheritance verses of An-Nisa' were revealed establishing fixed, protected shares for daughters, wives, and relatives.",
                    narrativeID: "Jabir bin 'Abdillah RA meriwayatkan bahwa istri Sa'd bin Ar-Rabi' (yang gugur syahid di Uhud) datang bersama kedua putrinya kepada Nabi ﷺ setelah harta peninggalan diambil menurut adat jahiliyah. Maka turunlah ayat-ayat waris dalam Surah An-Nisa' yang menetapkan hak bagian pasti bagi anak perempuan, istri, dan ahli waris.",
                    sourceEN: "Sunan Abi Dawud 2891 · Sunan At-Tirmidhi 2092",
                    sourceID: "HR. Abu Dawud no. 2891 & At-Tirmidzi no. 2092"
                )
            ]
        case 5:
            return [
                AsbabunNuzulNarration(
                    id: "5-3",
                    verseBadge: "QS. 5:3",
                    targetAyah: 3,
                    titleEN: "Perfection of the Religion on the Day of 'Arafah",
                    titleID: "Kesempurnaan Agama pada Hari 'Arafah",
                    narrativeEN: "'Umar ibn Al-Khattab (RA) stated: 'We know the exact day and place on which this verse was revealed to the Prophet ﷺ — while he was standing at 'Arafah on a Friday during the Farewell Pilgrimage (Hajjatul Wada'): Today I have perfected your religion for you and completed My favor upon you.'",
                    narrativeID: "'Umar bin Al-Khattab RA berkata: 'Sungguh kami mengetahui hari dan tempat diturunkannya ayat ini kepada Nabi ﷺ, yaitu ketika beliau sedang wukuf di 'Arafah pada hari Jumat saat Haji Wada': Pada hari ini telah Aku sempurnakan agamamu untukmu, dan telah Aku cukupkan nikmat-Ku bagimu.'",
                    sourceEN: "Sahih Al-Bukhari 45 · Sahih Muslim 3017",
                    sourceID: "HR. Al-Bukhari no. 45 & Muslim no. 3017"
                )
            ]
        case 6:
            return [
                AsbabunNuzulNarration(
                    id: "6-1",
                    verseBadge: "QS. 6:1–165",
                    targetAyah: 1,
                    titleEN: "Revealed as One Unified Discourse in Makkah",
                    titleID: "Diturunkan Sekaligus di Makkah",
                    narrativeEN: "Ibn 'Abbas (RA) reported that Surah Al-An'am was revealed in Makkah at night in one unified revelation accompanied by seventy thousand angels glorifying Allah, presenting an eloquent proof of divine oneness against idolatry.",
                    narrativeID: "Ibnu 'Abbas RA meriwayatkan bahwa Surah Al-An'am diturunkan di Makkah pada malam hari secara utuh diiringi para malaikat yang bertasbih, membangun hujjah tauhid yang kokoh di hadapan kemusyrikan.",
                    sourceEN: "Al-Mustadrak Al-Hakim · Tafsir Kemenag RI",
                    sourceID: "Al-Mustadrak Al-Hakim · Tafsir Kemenag RI"
                )
            ]
        case 9:
            return [
                AsbabunNuzulNarration(
                    id: "9-1",
                    verseBadge: "QS. 9:1",
                    targetAyah: 1,
                    titleEN: "Why Surah At-Tawbah Opens Without Basmalah",
                    titleID: "Mengapa Surah At-Taubah Tanpa Basmalah",
                    narrativeEN: "Revealed in 9 AH around the Expedition of Tabuk, At-Tawbah opens with a formal dissolution of treaties violated by polytheist tribes. In Sunan At-Tirmidhi, Ibn 'Abbas (RA) asked 'Uthman ibn 'Affan (RA) why Basmalah was omitted; 'Uthman explained that Basmalah conveys peace and security whereas At-Tawbah opened with a solemn warning, and the Prophet ﷺ left no Basmalah before it.",
                    narrativeID: "Diturunkan pada tahun 9 H sekitar ekspedisi Tabuk, Surah At-Taubah diawali maklumat pemutusan perjanjian terhadap pihak yang melanggar kesepakatan. Dalam riwayat At-Tirmidzi, 'Utsman bin 'Affan RA menjelaskan kepada Ibnu 'Abbas RA bahwa Basmalah mengandung makna keamanan dan kasih sayang, sementara Nabi ﷺ tidak menempatkan Basmalah di awal surah ini.",
                    sourceEN: "Sunan At-Tirmidhi 3086 · Muqaddimah Kemenag RI",
                    sourceID: "HR. At-Tirmidzi no. 3086 · Muqaddimah Kemenag RI"
                )
            ]
        case 12:
            return [
                AsbabunNuzulNarration(
                    id: "12-3",
                    verseBadge: "QS. 12:1–3",
                    targetAyah: 3,
                    titleEN: "The Best of Stories During the Year of Sorrow",
                    titleID: "Sebaik-baik Kisah di Masa Ujian Makkah",
                    narrativeEN: "Sa'd ibn Abi Waqqas (RA) narrated that the Companions asked the Messenger of Allah ﷺ to relate stories to them, whereupon Allah revealed QS. 12:3 ('We relate to you the best of stories'). Revealed during a period of intense hardship and isolation in Makkah, the story of Prophet Yusuf (AS) consoled the Prophet ﷺ that patience through betrayal and trial leads to honor and relief.",
                    narrativeID: "Sa'd bin Abi Waqqas RA meriwayatkan bahwa para sahabat meminta Rasulullah ﷺ mengisahkan suatu kisah bagi mereka, maka Allah menurunkan QS. Yusuf ayat 3 ('Kami menceritakan kepadamu kisah yang paling baik'). Turun di tengah beratnya tekanan di Makkah, kisah Nabi Yusuf AS menghibur hati Nabi ﷺ bahwa kesabaran melewati ujian akan berujung kemuliaan.",
                    sourceEN: "Sahih Ibn Hibban · Lubabun Nuqul (As-Suyuthi)",
                    sourceID: "HR. Ibnu Hibban · Lubabun Nuqul (Imam As-Suyuthi)"
                )
            ]
        case 17:
            return [
                AsbabunNuzulNarration(
                    id: "17-1",
                    verseBadge: "QS. 17:1",
                    targetAyah: 1,
                    titleEN: "The Night Journey (Al-Isra') After the Year of Sorrow",
                    titleID: "Perjalanan Malam Isra' Pasca Tahun Kesedihan",
                    narrativeEN: "Following the passing of Khadijah (RA) and Abu Talib and the painful rejection at Ta'if, Allah honored His Messenger ﷺ with the miraculous Night Journey from Masjid al-Haram to Masjid al-Aqsa and the Ascension (Mi'raj), immortalized in the opening verse of Surah Al-Isra'.",
                    narrativeID: "Setelah wafatnya Khadijah RA dan Abu Thalib serta beratnya dakwah di Tha'if, Allah memuliakan Rasul-Nya ﷺ dengan perjalanan malam (Isra') dari Masjidil Haram ke Masjidil Aqsha dan Mi'raj, yang diabadikan pada ayat pembuka Surah Al-Isra'.",
                    sourceEN: "Sahih Al-Bukhari 3887 · Sahih Muslim 162",
                    sourceID: "HR. Al-Bukhari no. 3887 & Muslim no. 162"
                )
            ]
        case 18:
            return [
                AsbabunNuzulNarration(
                    id: "18-1",
                    verseBadge: "QS. 18:9–26 & 83–98",
                    targetAyah: 9,
                    titleEN: "Three Test Questions Posed to the Prophet ﷺ",
                    titleID: "Tiga Pertanyaan Ujian kepada Nabi ﷺ",
                    narrativeEN: "Ibn 'Abbas (RA) narrated that Quraysh sent An-Nadr ibn Al-Harith and 'Uqbah ibn Abi Mu'ayt to rabbinical scholars in Madinah, who advised them to test the Prophet ﷺ with three questions: the youths who vanished in antiquity (People of the Cave), the great traveler who reached east and west (Dzulqarnain), and the nature of the soul (Ar-Ruh). After fifteen days waiting for revelation without having said 'In sha Allah', Jibril brought Surah Al-Kahf answering the stories in full along with the reminder in QS. 18:23–24 to always say 'In sha Allah'.",
                    narrativeID: "Ibnu 'Abbas RA meriwayatkan bahwa kaum Quraisy mengutus An-Nadhr bin Al-Harits dan 'Uqbah bin Abi Mu'aith bertanya kepada pendeta Yahudi di Madinah, yang menyarankan tiga pertanyaan untuk menguji kenabian beliau ﷺ: kisah para pemuda zaman dahulu (Ashabul Kahfi), pengembara yang mencapai timur dan barat bumi (Dzulqarnain), serta hakikat Ruh. Setelah lima belas hari menanti wahyu karena belum sempat mengucapkan 'Insya Allah', turunlah Surah Al-Kahfi menjawab kisah-kisah tersebut sekaligus tuntunan mengucapkan 'Insya Allah' pada ayat 23–24.",
                    sourceEN: "Sirah Ibn Ishaq · Tafsir At-Tabari & Ibn Kathir",
                    sourceID: "Sirah Ibnu Ishaq · Tafsir Ath-Thabari & Ibnu Katsir"
                )
            ]
        case 19:
            return [
                AsbabunNuzulNarration(
                    id: "19-1",
                    verseBadge: "QS. 19:1–36",
                    targetAyah: 16,
                    titleEN: "Recited Before King An-Najashi in Abyssinia",
                    titleID: "Dibacakan di Hadapan Raja Najasyi di Habasyah",
                    narrativeEN: "Revealed prior to the Muslims' migration to Abyssinia (Habasyah), the opening passage of Surah Maryam was recited by Ja'far ibn Abi Talib (RA) before King Ashamah An-Najashi and his bishops, moving them to tears and securing sanctuary for the early believers.",
                    narrativeID: "Diturunkan menjelang hijrah ke Habasyah, rangkaian awal Surah Maryam dibacakan oleh Ja'far bin Abi Thalib RA di hadapan Raja Najasyi dan para uskupnya hingga membuat mereka meneteskan air mata serta memberikan perlindungan bagi kaum muslimin.",
                    sourceEN: "Musnad Ahmad 1740 · Sirah Nabawiyah",
                    sourceID: "Musnad Ahmad no. 1740 · Sirah Nabawiyah"
                )
            ]
        case 20:
            return [
                AsbabunNuzulNarration(
                    id: "20-2",
                    verseBadge: "QS. 20:1–5",
                    targetAyah: 2,
                    titleEN: "Consoling the Prophet's Night Vigils & 'Umar's Embrace of Islam",
                    titleID: "Penghibur Ibadah Malam Nabi ﷺ & Masuk Islamnya 'Umar",
                    narrativeEN: "When the Prophet ﷺ stood so long in night prayer that his feet swelled and opponents claimed the Qur'an caused him distress, Allah revealed: 'Ta-Ha. We have not sent down to you the Qur'an that you be distressed' (20:1–2). Historically, reading the opening sheet of Surah Ta-Ha in his sister Fatimah bint Al-Khattab's home was also the turning point that softened 'Umar ibn Al-Khattab's heart to embrace Islam.",
                    narrativeID: "Ketika Nabi ﷺ berdiri lama dalam shalat malam hingga kaki beliau bengkak dan kaum musyrikin menuduh Al-Qur'an menyusahkan beliau, Allah menurunkan ayat 1–2: 'Tha-Ha. Kami tidak menurunkan Al-Qur'an ini kepadamu agar engkau menjadi susah.' Lembaran awal Surah Tha-Ha di rumah adiknya, Fathimah binti Al-Khattab, juga menjadi sebab melunaknya hati 'Umar bin Al-Khattab RA hingga memeluk Islam.",
                    sourceEN: "Lubabun Nuqul (As-Suyuthi) · Sunan Ad-Daraqutni",
                    sourceID: "Lubabun Nuqul (Imam As-Suyuthi) · Sunan Ad-Daraqutni"
                )
            ]
        case 24:
            return [
                AsbabunNuzulNarration(
                    id: "24-11",
                    verseBadge: "QS. 24:11–22",
                    targetAyah: 11,
                    titleEN: "Vindication of 'Aishah (RA) in Haditsul Ifk",
                    titleID: "Pembebasan 'Aisyah RA dalam Peristiwa Haditsul Ifk",
                    narrativeEN: "Verses 11–22 of Surah An-Nur were revealed in Madinah to completely exonerate the Mother of the Believers 'Aishah (RA) from the slander (Al-Ifk) spread after the expedition of Banu Al-Mustaliq, while forgiving and elevating companions such as Abu Bakr As-Siddiq (RA) who continued supporting Mistah (24:22).",
                    narrativeID: "Ayat 11–22 Surah An-Nur diturunkan di Madinah untuk membersihkan nama mulia Ummul Mukminin 'Aisyah RA dari berita bohong (Haditsul Ifk) sepulang ekspedisi Bani Musthaliq, sekaligus memuji kelapangan dada Abu Bakar Ash-Shiddiq RA yang tetap menyantuni kerabatnya (ayat 22).",
                    sourceEN: "Sahih Al-Bukhari 4750 · Sahih Muslim 2770",
                    sourceID: "HR. Al-Bukhari no. 4750 & Muslim no. 2770"
                )
            ]
        case 33:
            return [
                AsbabunNuzulNarration(
                    id: "33-9",
                    verseBadge: "QS. 33:9–27 & 35",
                    targetAyah: 9,
                    titleEN: "The Siege of the Trench (Khandaq) & Spiritual Equality",
                    titleID: "Peristiwa Perang Khandaq & Kesetaraan Amal Laki-laki dan Perempuan",
                    narrativeEN: "The opening passage of Al-Ahzab recounts Allah's protection during the Siege of the Confederates (5 AH). Later in the Surah, when Umm Salamah (RA) asked why men were frequently mentioned by title in migration accounts, Allah revealed QS. 33:35 explicitly naming believing men and believing women side by side across ten virtues.",
                    narrativeID: "Bagian awal Surah Al-Ahzab mengabadikan pertolongan Allah saat pengepungan Perang Khandaq (5 H). Adapun ayat 35 turun menjawab pertanyaan Ummu Salamah RA, menegaskan kesetaraan pahala dan kedudukan spiritual laki-laki dan perempuan mukmin dalam sepuluh sifat mulia.",
                    sourceEN: "Sunan At-Tirmidhi 3211 · Sahih Al-Bukhari 4103",
                    sourceID: "HR. At-Tirmidzi no. 3211 & Al-Bukhari no. 4103"
                )
            ]
        case 36:
            return [
                AsbabunNuzulNarration(
                    id: "36-78",
                    verseBadge: "QS. 36:77–83",
                    targetAyah: 78,
                    titleEN: "Resurrection & the Crumbling Bone Question",
                    titleID: "Pertanyaan Tulang Belulang & Kepastian Kebangkitan",
                    narrativeEN: "Imam Al-Hakim and Ibn Kathir record that Al-'As ibn Wa'il (or Ubayy ibn Khalaf) came to the Prophet ﷺ crumbling an old decaying bone in his hand and asking how Allah could ever revive dust. Allah immediately sent down QS. 36:78–83: 'Say: He will give them life Who originated them the first time!'",
                    narrativeID: "Imam Al-Hakim dan Ibnu Katsir meriwayatkan bahwa Al-'Ash bin Wa'il (atau Ubay bin Khalaf) datang meremukkan tulang belulang lapuk di hadapan Nabi ﷺ seraya mempertanyakan kebangkitan manusia. Allah pun menurunkan QS. Ya-Sin ayat 78–83: 'Katakanlah: Yang akan menghidupkannya ialah Tuhan yang menciptakannya pertama kali.'",
                    sourceEN: "Al-Mustadrak Al-Hakim · Lubabun Nuqul (As-Suyuthi)",
                    sourceID: "Al-Mustadrak Al-Hakim · Lubabun Nuqul (Imam As-Suyuthi)"
                )
            ]
        case 39:
            return [
                AsbabunNuzulNarration(
                    id: "39-53",
                    verseBadge: "QS. 39:53",
                    targetAyah: 53,
                    titleEN: "Vastness of Divine Forgiveness",
                    titleID: "Keluasan Ampunan & Rahmat Allah",
                    narrativeEN: "Ibn 'Abbas (RA) narrated in Sahih Al-Bukhari that some people who had committed grave sins in pre-Islamic days feared whether repentance would ever erase their past. Allah then revealed the most hopeful verse of mercy: 'O My servants who have transgressed against themselves, do not despair of the mercy of Allah. Indeed, Allah forgives all sins.'",
                    narrativeID: "Ibnu 'Abbas RA meriwayatkan dalam Shahih Al-Bukhari bahwa sejumlah orang yang pernah terjerumus dalam dosa besar pada masa jahiliyah khawatir taubat mereka tidak diterima. Maka Allah menurunkan ayat penuh harapan: 'Wahai hamba-hamba-Ku yang melampaui batas terhadap diri mereka sendiri, janganlah kamu berputus asa dari rahmat Allah. Sesungguhnya Allah mengampuni dosa-dosa semuanya.'",
                    sourceEN: "Sahih Al-Bukhari 4810 · Sahih Muslim 121",
                    sourceID: "HR. Al-Bukhari no. 4810 & Muslim no. 121"
                )
            ]
        case 49:
            return [
                AsbabunNuzulNarration(
                    id: "49-1",
                    verseBadge: "QS. 49:1–6",
                    targetAyah: 6,
                    titleEN: "Adab with the Prophet ﷺ & Verifying News (Tabayyun)",
                    titleID: "Adab di Hadapan Nabi ﷺ & Prinsip Tabayyun",
                    narrativeEN: "Revealed in 9 AH (the Year of Delegations), the opening verses taught visiting tribal envoys refined etiquette when addressing the Prophet ﷺ, while verse 6 established the timeless Islamic ethic of verifying reports (tabayyun) before acting hastily.",
                    narrativeID: "Diturunkan pada tahun 9 H (Tahun Perutusan), ayat-ayat awal Surah Al-Hujurat mengajarkan adab mulia saat berbicara di hadapan Nabi ﷺ, sementara ayat 6 meletakkan kaidah abadi tabayyun (meneliti kebenaran berita) sebelum mengambil sikap.",
                    sourceEN: "Sahih Al-Bukhari 4845 · Lubabun Nuqul (As-Suyuthi)",
                    sourceID: "HR. Al-Bukhari no. 4845 · Lubabun Nuqul (Imam As-Suyuthi)"
                )
            ]
        case 55:
            return [
                AsbabunNuzulNarration(
                    id: "55-1",
                    verseBadge: "QS. 55:1–78",
                    targetAyah: 1,
                    titleEN: "Who Is Ar-Rahman? & Recitation to Humans and Jinn",
                    titleID: " Mengenal Nama Ar-Rahman & Jawaban Para Jin",
                    narrativeEN: "Early Meccan commentators note that when polytheists asked 'And what is Ar-Rahman?' (cf. QS. 25:60), Surah Ar-Rahman opened by declaring that Ar-Rahman Himself taught the Qur'an and created humanity. Jabir (RA) narrated that when the Prophet ﷺ recited this Surah to the Companions, he told them how attentively the Jinn responded to each refrain of 'Which of the favors of your Lord will you deny?' with praise and gratitude.",
                    narrativeID: "Para mufassir mencatat bahwa ketika kaum musyrikin Makkah bertanya 'Siapakah Ar-Rahman itu?', surah ini dibuka dengan penegasan bahwa Ar-Rahman-lah Yang mengajarkan Al-Qur'an dan menciptakan manusia. Jabir RA juga meriwayatkan bagaimana Nabi ﷺ membacakan surah ini dan mengabarkan ketakjuban serta syukur bangsa jin setiap kali mendengar ayat 'Maka nikmat Tuhanmu yang manakah yang kamu dustakan?'",
                    sourceEN: "Sunan At-Tirmidhi 3291 · Tafsir Al-Qurtubi",
                    sourceID: "HR. At-Tirmidzi no. 3291 · Tafsir Al-Qurthubi"
                )
            ]
        case 56:
            return [
                AsbabunNuzulNarration(
                    id: "56-82",
                    verseBadge: "QS. 56:75–82",
                    targetAyah: 82,
                    titleEN: "Gratitude for Rain & Cosmic Blessings",
                    titleID: "Menisbatkan Hujan & Nikmat Hanya kepada Karunia Allah",
                    narrativeEN: "In Sahih Muslim, Ibn 'Abbas (RA) narrated that rainfall came during the Prophet's lifetime and some people still attributed rain to a rising star (naw') as in pre-Islamic custom, whereupon QS. 56:82 was revealed reminding humanity to meet divine provision with gratitude rather than denial.",
                    narrativeID: "Dalam Shahih Muslim, Ibnu 'Abbas RA meriwayatkan bahwa ketika turun hujan dan sebagian orang masih menisbatkannya pada bintang tertentu menurut kebiasaan jahiliyah, turunlah pengingat pada QS. Al-Waqi'ah ayat 82 agar setiap rezeki disambut dengan syukur kepada Allah.",
                    sourceEN: "Sahih Muslim 73 · Sunan At-Tirmidhi 3295",
                    sourceID: "HR. Muslim no. 73 & At-Tirmidzi no. 3295"
                )
            ]
        case 58:
            return [
                AsbabunNuzulNarration(
                    id: "58-1",
                    verseBadge: "QS. 58:1–4",
                    targetAyah: 1,
                    titleEN: "Allah Heard the Plea of Khawlah bint Tha'labah",
                    titleID: "Allah Mendengar Pengaduan Khaulah binti Tsa'labah",
                    narrativeEN: "'Aishah (RA) said: 'Blessed is He Whose hearing encompasses all things! Khawlah bint Tha'labah came complaining to the Messenger of Allah ﷺ about her husband Aws ibn As-Samit while I was in the corner of the room and could barely hear parts of her whisper — yet Allah revealed from above the seven heavens: Certainly has Allah heard the speech of the woman who pleads with you concerning her husband.'",
                    narrativeID: "'Aisyah RA berkata: 'Mahasuci Allah yang pendengaran-Nya meliputi segala sesuatu! Khaulah binti Tsa'labah datang mengadukan persoalan rumah tangganya dengan bisikan lirih kepada Rasulullah ﷺ hingga aku yang berada di sudut ruangan hampir tak mendengar sebagian ucapannya, namun Allah menurunkan ayat 1–4 dari atas langit: Sungguh, Allah telah mendengar ucapan perempuan yang mengajukan gugatan kepadamu tentang suaminya.'",
                    sourceEN: "Sahih Al-Bukhari (Mu'allaq) · Sunan Ibn Majah 2063",
                    sourceID: "Shahih Al-Bukhari · Sunan Ibnu Majah no. 2063"
                )
            ]
        case 67:
            return [
                AsbabunNuzulNarration(
                    id: "67-1",
                    verseBadge: "QS. 67:1–30",
                    targetAyah: 1,
                    titleEN: "The Protecting Intercessor of Thirty Verses",
                    titleID: "Tiga Puluh Ayat Pemberi Syafaat & Pelindung",
                    narrativeEN: "Revealed in Makkah to awaken awe before the Sovereign of all dominion (Al-Mulk), Abu Hurayrah (RA) narrated from the Prophet ﷺ: 'Indeed there is a Surah in the Qur'an of thirty verses that interceded for a man until he was forgiven — it is Tabarakalladzi biyadihil-mulk.'",
                    narrativeID: "Diturunkan di Makkah untuk menumbuhkan ketundukan kepada Pemilik kerajaan semesta, Abu Hurairah RA meriwayatkan sabda Nabi ﷺ: 'Sesungguhnya ada satu surah dalam Al-Qur'an terdiri dari tiga puluh ayat yang memberi syafaat bagi pembacanya hingga ia diampuni, yaitu Tabarakalladzi biyadihil-mulk.'",
                    sourceEN: "Sunan Abi Dawud 1400 · Sunan At-Tirmidhi 2891",
                    sourceID: "HR. Abu Dawud no. 1400 & At-Tirmidzi no. 2891"
                )
            ]
        case 73:
            return [
                AsbabunNuzulNarration(
                    id: "73-1",
                    verseBadge: "QS. 73:1–4 & 20",
                    targetAyah: 1,
                    titleEN: "Spiritual Preparation Through Night Prayer & Lightening",
                    titleID: "Pembinaan Ruhani Qiyamul Lail & Keringanan di Akhir Surah",
                    narrativeEN: "Early in the Meccan mission while the Prophet ﷺ wrapped himself in his cloak, QS. 73:1–19 called him and the early believers to stand in measured night recitation (tartil) as spiritual strength for the weighty message. A year later, as narrated by 'Aishah (RA) in Sahih Muslim, Allah revealed verse 20 lightening night prayer to a voluntary devotion according to ease.",
                    narrativeID: "Pada awal masa kenabian di Makkah, QS. Al-Muzzammil ayat 1–19 memanggil Nabi ﷺ dan generasi awal mukminin untuk menghidupkan malam dengan bacaan Al-Qur'an yang tartil sebagai bekal memikul amanah risalah. Setahun kemudian, sebagaimana diriwayatkan 'Aisyah RA dalam Shahih Muslim, Allah menurunkan ayat 20 yang meringankan kewajiban tersebut menjadi ibadah sunnah sesuai kemampuan.",
                    sourceEN: "Sahih Muslim 746 · Tafsir Ibn Kathir",
                    sourceID: "HR. Muslim no. 746 · Tafsir Ibnu Katsir"
                )
            ]
        case 74:
            return [
                AsbabunNuzulNarration(
                    id: "74-1",
                    verseBadge: "QS. 74:1–7",
                    targetAyah: 1,
                    titleEN: "Arise and Warn After the Pause of Revelation",
                    titleID: "Seruan Bangkit Berdakwah Pasca Jeda Wahyu",
                    narrativeEN: "Jabir ibn 'Abdillah (RA) narrated from the Prophet ﷺ that after a brief pause in revelation following Hira, he heard a voice from the sky and beheld Angel Jibril seated between heaven and earth. Filled with awe, he returned home asking to be wrapped ('Zammiluni, daththiruni!'), whereupon Allah revealed: 'O you who covers himself, arise and warn!' — inaugurating his public prophetic mission.",
                    narrativeID: "Jabir bin 'Abdillah RA meriwayatkan dari Nabi ﷺ bahwa seusai jeda wahyu pasca Gua Hira, beliau melihat Malaikat Jibril di angkasa lalu pulang dalam keadaan gentar seraya meminta diselimuti. Maka Allah menurunkan QS. Al-Muddatstsir ayat 1–7 ('Wahai orang yang berkemul, bangunlah, lalu berilah peringatan!') yang menandai dimulainya dakwah risalah.",
                    sourceEN: "Sahih Al-Bukhari 4922 · Sahih Muslim 161",
                    sourceID: "HR. Al-Bukhari no. 4922 & Muslim no. 161"
                )
            ]
        case 80:
            return [
                AsbabunNuzulNarration(
                    id: "80-1",
                    verseBadge: "QS. 80:1–10",
                    targetAyah: 1,
                    titleEN: "Honoring the Sincere Seeker 'Abdullah ibn Ummi Maktum",
                    titleID: "Memuliakan Pencari Hidayah 'Abdullah bin Ummi Maktum",
                    narrativeEN: "'Aishah (RA) narrated that while the Prophet ﷺ was earnestly inviting leading chiefs of Quraysh in hope that their conversion would protect the community, the blind companion 'Abdullah ibn Ummi Maktum (RA) arrived asking to be taught what Allah had taught him. QS. 80:1–10 gently redirected attention toward the sincere seeker, after which the Prophet ﷺ always greeted Ibn Ummi Maktum warmly and appointed him governor of Madinah during expeditions.",
                    narrativeID: "'Aisyah RA meriwayatkan bahwa ketika Nabi ﷺ tengah serius berdialog mengajak pemuka Quraisy agar masuk Islam, datanglah sahabat tunanetra 'Abdullah bin Ummi Maktum RA memohon pengajaran agama. Turunlah QS. 'Abasa ayat 1–10 yang mengutamakan pencari kebenaran yang tulus; sejak itu Nabi ﷺ senantiasa menyambut beliau dengan penuh hormat bahkan mempercayainya memimpin Madinah saat beliau bepergian.",
                    sourceEN: "Sunan At-Tirmidhi 3331 · Muwatta' Malik",
                    sourceID: "HR. At-Tirmidzi no. 3331 · Al-Muwaththa' Imam Malik"
                )
            ]
        case 93:
            return [
                AsbabunNuzulNarration(
                    id: "93-1",
                    verseBadge: "QS. 93:1–3",
                    targetAyah: 1,
                    titleEN: "'Your Lord Has Not Forsaken You'",
                    titleID: "'Tuhanmu Tidak Meninggalkanmu dan Tidak Membencimu'",
                    narrativeEN: "Jundub ibn Sufyan Al-Bajali (RA) narrated that the Prophet ﷺ fell unwell and could not stand for two or three nights, and a woman mocked him claiming that his Lord had forsaken him. Allah immediately sent down warm reassurance sworn by the morning brightness: 'Your Lord has not taken leave of you, nor has He detested you.'",
                    narrativeID: "Jundub bin Sufyan Al-Bajali RA meriwayatkan bahwa Nabi ﷺ sempat kurang sehat sehingga tidak bangun dua atau tiga malam, lalu seorang perempuan mengejek bahwa Tuhannya telah meninggalkannya. Allah segera menurunkan penghiburan lembut bersumpah demi cahaya waktu Dhuha: 'Tuhanmu tidak meninggalkan engkau dan tidak pula membencimu.'",
                    sourceEN: "Sahih Al-Bukhari 4950 · Sahih Muslim 1797",
                    sourceID: "HR. Al-Bukhari no. 4950 & Muslim no. 1797"
                )
            ]
        case 94:
            return [
                AsbabunNuzulNarration(
                    id: "94-1",
                    verseBadge: "QS. 94:1–8",
                    targetAyah: 5,
                    titleEN: "Expansion of the Heart & 'With Hardship Comes Ease'",
                    titleID: "Kelapangan Dada & Janji Kemudahan Bersama Kesulitan",
                    narrativeEN: "Revealed close to Surah Ad-Duha amid early Meccan trials, Surah Ash-Sharh reminded the Prophet ﷺ of how Allah expanded his chest with light and alleviated his heavy burden, sealing the reassurance twice: 'For indeed, with hardship comes ease. Indeed, with hardship comes ease.'",
                    narrativeID: "Diturunkan beriringan dengan Surah Ad-Dhuha di tengah beratnya dakwah awal Makkah, Surah Asy-Syarh mengingatkan karunia kelapangan dada bagi Nabi ﷺ sekaligus menegaskan dua kali janji Ilahi: 'Maka sesungguhnya beserta kesulitan ada kemudahan. Sesungguhnya beserta kesulitan itu ada kemudahan.'",
                    sourceEN: "Tafsir At-Tabari · Muqaddimah Kemenag RI",
                    sourceID: "Tafsir Ath-Thabari · Muqaddimah Kemenag RI"
                )
            ]
        case 96:
            return [
                AsbabunNuzulNarration(
                    id: "96-1",
                    verseBadge: "QS. 96:1–5",
                    targetAyah: 1,
                    titleEN: "The First Revelation in the Cave of Hira",
                    titleID: "Wahyu Pertama di Gua Hira",
                    narrativeEN: "'Aishah (RA) recounted in Sahih Al-Bukhari how the Angel Jibril came to the Prophet ﷺ during his quiet contemplation in the Cave of Hira on Jabal an-Nur in Ramadan, embraced him three times commanding 'Iqra'!' (Read!), and delivered the first five verses of the Qur'an — founding revelation upon knowledge, reading, the Pen, and reverence for the Creator.",
                    narrativeID: "'Aisyah RA menuturkan dalam Shahih Al-Bukhari bagaimana Malaikat Jibril mendatangi Nabi ﷺ saat berkhalwat di Gua Hira pada bulan Ramadhan, mendekap beliau tiga kali seraya berseru 'Iqra'!' (Bacalah!), lalu menyampaikan lima ayat pertama Al-Qur'an yang meletakkan ilmu, membaca, dan pena sebagai tonggak peradaban wahyu.",
                    sourceEN: "Sahih Al-Bukhari 3 · Sahih Muslim 160",
                    sourceID: "HR. Al-Bukhari no. 3 & Muslim no. 160"
                )
            ]
        case 97:
            return [
                AsbabunNuzulNarration(
                    id: "97-1",
                    verseBadge: "QS. 97:1–5",
                    targetAyah: 1,
                    titleEN: "A Night Better Than a Thousand Months",
                    titleID: "Malam Kemuliaan Lebih Baik dari Seribu Bulan",
                    narrativeEN: "Imam Malik recorded in Al-Muwatta' that the Messenger of Allah ﷺ saw the shorter lifespans of his Ummah compared to earlier nations and wished his community could attain comparable deeds; Allah gifted them Laylatul Qadr — the Night of Decree in which the Qur'an descended, better than a thousand months of worship.",
                    narrativeID: "Imam Malik meriwayatkan dalam Al-Muwaththa' bahwa ketika Rasulullah ﷺ merenungi usia umat beliau yang lebih singkat dibanding umat-umat terdahulu dan berharap umatnya tetap dapat meraih kemuliaan amal yang tinggi, Allah menganugerahkan Lailatul Qadr — malam turunnya Al-Qur'an yang nilainya lebih baik daripada seribu bulan.",
                    sourceEN: "Muwatta' Imam Malik · Tafsir Ibn Kathir",
                    sourceID: "Al-Muwaththa' Imam Malik · Tafsir Ibnu Katsir"
                )
            ]
        case 108:
            return [
                AsbabunNuzulNarration(
                    id: "108-1",
                    verseBadge: "QS. 108:1–3",
                    targetAyah: 1,
                    titleEN: "Abundance & Eternal Legacy vs. Mockery",
                    titleID: "Karunia Al-Kautsar atas Ejekan Terputusnya Keturunan",
                    narrativeEN: "Anas ibn Malik (RA) narrated in Sahih Muslim that the Prophet ﷺ smiled warmly as Surah Al-Kawthar was revealed promising him abundant good and the River of Al-Kawthar in Paradise. Ibn 'Abbas (RA) noted that verse 3 answered Al-'As ibn Wa'il, who mocked the Prophet ﷺ as 'cut off' (abtar) after the passing of his young son — affirming that it was his detractor who would be forgotten while the Prophet's remembrance endures worldwide.",
                    narrativeID: "Anas bin Malik RA meriwayatkan dalam Shahih Muslim bahwa Nabi ﷺ tersenyum bahagia saat turunnya Surah Al-Kautsar yang menjanjikan kebaikan melimpah dan telaga Al-Kautsar di surga. Ibnu 'Abbas RA menjelaskan bahwa ayat 3 menjawab ejekan Al-'Ash bin Wa'il ketika putra Nabi ﷺ wafat — menegaskan bahwa pembenci beliaulah yang terputus, sedangkan kemuliaan Nabi ﷺ abadi sepanjang zaman.",
                    sourceEN: "Sahih Muslim 400 · Lubabun Nuqul (As-Suyuthi)",
                    sourceID: "HR. Muslim no. 400 · Lubabun Nuqul (Imam As-Suyuthi)"
                )
            ]
        case 109:
            return [
                AsbabunNuzulNarration(
                    id: "109-1",
                    verseBadge: "QS. 109:1–6",
                    targetAyah: 1,
                    titleEN: "Uncompromising Tawhid & Clarity of Worship",
                    titleID: "Ketegasan Tauhid Menolak Kompromi Ibadah",
                    narrativeEN: "Ibn 'Abbas (RA) reported that senior leaders of Quraysh proposed a religious compromise to the Prophet ﷺ: that he worship their idols for a year and they worship Allah for a year. Allah revealed Surah Al-Kafirun drawing a serene, unequivocal boundary of pure monotheism: 'For you is your religion, and for me is my religion.'",
                    narrativeID: "Ibnu 'Abbas RA meriwayatkan bahwa para pemuka Quraisy menawarkan kompromi kepada Nabi ﷺ agar bergantian menyembah berhala mereka selama setahun dan menyembah Allah selama setahun. Allah pun menurunkan Surah Al-Kafirun sebagai garis tegas kemurnian tauhid tanpa paksaan: 'Untukmu agamamu, dan untukku agamaku.'",
                    sourceEN: "Tafsir At-Tabari · Lubabun Nuqul (As-Suyuthi)",
                    sourceID: "Tafsir Ath-Thabari · Lubabun Nuqul (Imam As-Suyuthi)"
                )
            ]
        case 110:
            return [
                AsbabunNuzulNarration(
                    id: "110-1",
                    verseBadge: "QS. 110:1–3",
                    targetAyah: 1,
                    titleEN: "Divine Victory & Sign of the Completion of Mission",
                    titleID: "Kemenangan Fathu Makkah & Isyarat Paripurnanya Tugas Risalah",
                    narrativeEN: "In Sahih Al-Bukhari, Ibn 'Abbas (RA) explained before 'Umar ibn Al-Khattab (RA) and senior veterans of Badr that Surah An-Nasr — commanding praise and istighfar when people enter Allah's religion in multitudes after the Opening of Makkah — was also a gentle sign to the Prophet ﷺ that his earthly mission had reached completion.",
                    narrativeID: "Dalam Shahih Al-Bukhari, Ibnu 'Abbas RA menjelaskan di hadapan 'Umar bin Al-Khattab RA dan para sahabat senior bahwa Surah An-Nashr — yang memerintahkan bertasbih dan beristighfar saat manusia berbondong-bondong memeluk Islam usai Fathu Makkah — sekaligus merupakan isyarat lembut telah sempurnanya tugas kerasulan Nabi ﷺ.",
                    sourceEN: "Sahih Al-Bukhari 4970 · Sahih Muslim 484",
                    sourceID: "HR. Al-Bukhari no. 4970 & Muslim no. 484"
                )
            ]
        case 111:
            return [
                AsbabunNuzulNarration(
                    id: "111-1",
                    verseBadge: "QS. 111:1–5",
                    targetAyah: 1,
                    titleEN: "The Call Upon Mount Safa & Abu Lahab's Rejection",
                    titleID: "Seruan di Bukit Shafa & Penolakan Abu Lahab",
                    narrativeEN: "Ibn 'Abbas (RA) narrated in Sahih Al-Bukhari that when the Prophet ﷺ was commanded to warn his close relatives (QS. 26:214), he ascended Mount Safa and called the clans of Quraysh to faith after they affirmed his lifelong truthfulness. Abu Lahab angrily interrupted saying 'May you perish the rest of the day, is this why you gathered us?' — whereupon Surah Al-Masad was revealed.",
                    narrativeID: "Ibnu 'Abbas RA meriwayatkan dalam Shahih Al-Bukhari bahwa tatkala turun perintah memberi peringatan kepada kerabat dekat, Nabi ﷺ naik ke Bukit Shafa mengumpulkan suku-suku Quraisy yang seluruhnya mengakui kejujuran beliau. Namun Abu Lahab menyela dengan umpatan kasar, sehingga turunlah Surah Al-Masad.",
                    sourceEN: "Sahih Al-Bukhari 4770 · Sahih Muslim 208",
                    sourceID: "HR. Al-Bukhari no. 4770 & Muslim no. 208"
                )
            ]
        case 112:
            return [
                AsbabunNuzulNarration(
                    id: "112-1",
                    verseBadge: "QS. 112:1–4",
                    targetAyah: 1,
                    titleEN: "'Describe the Attributes & Lineage of Your Lord'",
                    titleID: "Jawaban atas Pertanyaan tentang Sifat & Keesaan Allah",
                    narrativeEN: "Ubayy ibn Ka'b (RA) narrated that polytheist questioners said to the Messenger of Allah ﷺ: 'Tell us the lineage and attributes of your Lord.' Allah immediately sent down Surah Al-Ikhlas — four crystal-clear verses equal in theological weight to one-third of the Qur'an: 'Say, He is Allah, One; Allah, the Eternal Refuge. He neither begets nor is born, nor is there to Him any equivalent.'",
                    narrativeID: "Ubay bin Ka'b RA meriwayatkan bahwa sekelompok orang bertanya kepada Rasulullah ﷺ: 'Jelaskanlah kepada kami sifat dan nasab Tuhanmu.' Maka Allah menurunkan Surah Al-Ikhlas — empat ayat murni yang setara sepertiga pokok kandungan Al-Qur'an tentang kemurnian keesaan Allah Yang Mahatunggal dan tempat bergantung segala makhluk.",
                    sourceEN: "Sunan At-Tirmidhi 3364 · Musnad Ahmad 21210",
                    sourceID: "HR. At-Tirmidzi no. 3364 & Musnad Ahmad"
                )
            ]
        case 113, 114:
            return [
                AsbabunNuzulNarration(
                    id: "113-114",
                    verseBadge: surahNumber == 113 ? "QS. 113:1–5" : "QS. 114:1–6",
                    targetAyah: 1,
                    titleEN: "Al-Mu'awwidhatayn — The Twin Surahs of Seeking Refuge",
                    titleID: "Al-Mu'awwidzatain — Dua Surah Pelindung",
                    narrativeEN: "'Uqbah ibn 'Amir (RA) narrated in Sahih Muslim that the Prophet ﷺ told him: 'Have you seen the verses sent down tonight, the like of which has never been seen? Qul a'udhu birabbil-falaq and Qul a'udhu birabbin-nas.' Classical exegetes also link their revelation to divine protection for the Prophet ﷺ against external harm, envy, and inward whispers.",
                    narrativeID: "'Uqbah bin 'Amir RA meriwayatkan dalam Shahih Muslim bahwa Nabi ﷺ bersabda: 'Tidakkah engkau memperhatikan ayat-ayat yang diturunkan malam ini yang belum pernah ada bandingannya? Yaitu Qul a'udzu birabbil-falaq dan Qul a'udzu birabbin-nas.' Para ulama tafsir juga menjelaskan turunnya kedua surah ini sebagai perlindungan sempurna bagi Nabi ﷺ dan umatnya dari kejahatan lahiriah, dengki, maupun bisikan waswas.",
                    sourceEN: "Sahih Muslim 814 · Lubabun Nuqul (As-Suyuthi)",
                    sourceID: "HR. Muslim no. 814 · Lubabun Nuqul (Imam As-Suyuthi)"
                )
            ]
        default:
            return []
        }
    }
}

// MARK: - Dedicated Full-Screen Native iOS 26 / 27 Surah Context & Asbabun Nuzul Page (Zero Drawer!)

struct SurahContextPageView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var infoService = QuranSurahInfoService.shared

    let route: SurahContextRoute

    @State private var extendedContext: SurahExtendedContextPayload? = nil

    @ViewBuilder
    private func headerGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let pureTranslation = route.isTranslationOnly || !store.showArabic
        let surah = repository.surah(route.surahNumber)
        let narrations = (lang == .english || lang == .indonesian)
            ? QuranSurahInfoService.curatedNarrations(for: route.surahNumber)
            : []
        let loading = infoService.isLoading(surah: route.surahNumber, language: lang)

        let pageHeaderTitle: String = {
            if pureTranslation {
                return L.m(lang, en: "Revelation Context", id: "Sebab Turunnya Ayat", nl: "Openbaringscontext", fr: "Contexte de révélation", de: "Offenbarungskontext", zh: "降示背景", ja: "啓示の背景")
            }
            return L.m(lang, en: "Asbabun Nuzul & Context", id: "Asbabun Nuzul & Konteks", nl: "Asbabun Nuzul & Context", fr: "Asbabun Nuzul & Contexte", de: "Asbabun Nuzul & Kontext", zh: "降示背景与概述", ja: "啓示の背景と概説")
        }()

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            if let surah {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        // 1. Surah Identity & Revelation Metadata Card (Translated Primary Title in Translation-Only Mode!)
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .center, spacing: 12) {
                                QuranSurahMedallionBadge(number: surah.number, size: 40, isHighlighted: true)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(pureTranslation ? surah.meaning(for: lang) : surah.name)
                                        .font(.system(size: 18, weight: .bold))
                                        .tracking(-0.25)
                                        .foregroundStyle(t.primaryInk)
                                    Text(pureTranslation ? surah.name : surah.meaning(for: lang))
                                        .font(.system(size: 13))
                                        .foregroundStyle(t.secondaryInk)
                                }

                                Spacer(minLength: 8)

                                if !pureTranslation {
                                    Text("سورة \(surah.arabicName)")
                                        .font(store.arabicFontChoice.swiftUIFont(size: 25))
                                        .foregroundStyle(t.primaryInk)
                                        .environment(\.layoutDirection, .rightToLeft)
                                }
                            }

                            Divider().overlay(t.hairline)

                            HStack(spacing: 8) {
                                metaBadge(
                                    icon: surah.isMakkiyah ? "sun.max" : "building.columns",
                                    text: surah.revelationLabel(for: lang),
                                    accent: true,
                                    tokens: t
                                )
                                metaBadge(
                                    icon: "list.number",
                                    text: "\(surah.ayahCount) \(L.versesLabel(lang))",
                                    accent: false,
                                    tokens: t
                                )
                                metaBadge(
                                    icon: "book.closed",
                                    text: "Juz \(surah.startJuz) · \(L.pageShort(lang)) \(surah.startPage)",
                                    accent: false,
                                    tokens: t
                                )
                            }
                        }
                        .padding(16)
                        .quranEditorialSurface(cornerRadius: 20)

                        // 2. Curated Classical Narrations (Uses Translated Section Title in Translation-Only Mode!)
                        if !narrations.isEmpty {
                            VStack(alignment: .leading, spacing: 11) {
                                Text(
                                    pureTranslation
                                        ? L.m(lang, en: "Context of Revelation", id: "Riwayat Sebab Turunnya Ayat", nl: "Context van openbaring", fr: "Récits de révélation", de: "Anlass der Offenbarung", zh: "降示缘由传述", ja: "啓示の経緯")
                                        : L.m(lang, en: "Classical Asbabun Nuzul", id: "Riwayat Asbabun Nuzul", nl: "Klassieke Asbabun Nuzul", fr: "Asbabun Nuzul classiques", de: "Klassische Asbabun Nuzul", zh: "经典降示背景", ja: "古典アスバーブン・ヌズール")
                                )
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 2)

                                ForEach(narrations) { item in
                                    VStack(alignment: .leading, spacing: 11) {
                                        HStack(spacing: 8) {
                                            Text(item.verseBadge)
                                                .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                                .foregroundStyle(t.accent)
                                                .padding(.horizontal, 10)
                                                .frame(height: 24)
                                                .background(t.accent.opacity(0.13), in: Capsule())

                                            Spacer()

                                            if let ayahNum = item.targetAyah {
                                                Button {
                                                    QuranHaptics.light()
                                                    let p = repository.ayah(surah: surah.number, ayah: ayahNum)?.page
                                                    dismiss()
                                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                                                        store.openSurah(surah.number, ayah: ayahNum, page: p)
                                                    }
                                                } label: {
                                                    HStack(spacing: 4) {
                                                        Text("\(L.verse(lang)) \(ayahNum)")
                                                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                                        Image(systemName: "arrow.up.right")
                                                            .font(.system(size: 9.5, weight: .bold))
                                                    }
                                                    .foregroundStyle(t.primaryInk.opacity(0.85))
                                                    .padding(.horizontal, 10)
                                                    .frame(height: 24)
                                                    .background(t.insetSurface, in: Capsule())
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }

                                        Text(item.title(for: lang))
                                            .font(.system(size: 15.5, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                            .fixedSize(horizontal: false, vertical: true)

                                        Text(item.narrative(for: lang))
                                            .font(.system(size: 14.5, weight: .regular))
                                            .foregroundStyle(t.primaryInk.opacity(0.90))
                                            .lineSpacing(5.2)
                                            .fixedSize(horizontal: false, vertical: true)

                                        HStack(spacing: 6) {
                                            QuranTafsirModeIcon(size: 12, strokeWidth: 1.7)
                                                .foregroundStyle(t.softGold)
                                            Text(item.source(for: lang))
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundStyle(t.secondaryInk)
                                        }
                                        .padding(.top, 2)
                                    }
                                    .padding(16)
                                    .quranEditorialSurface(cornerRadius: 20)
                                }
                            }
                        }

                        // 3. Historical Context & Surah Introduction
                        VStack(alignment: .leading, spacing: 11) {
                            HStack {
                                Text(L.m(lang, en: "Historical Context & Overview", id: "Konteks Turunnya Surah & Ikhtisar", nl: "Historische context & overzicht", fr: "Contexte historique & aperçu", de: "Historischer Kontext & Überblick", zh: "历史背景与章旨概述", ja: "歴史的背景と概要"))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                Spacer()
                                if loading {
                                    ProgressView()
                                        .scaleEffect(0.78)
                                }
                            }
                            .padding(.leading, 2)

                            VStack(alignment: .leading, spacing: 13) {
                                if let ext = extendedContext, !ext.paragraphs.isEmpty {
                                    ForEach(Array(ext.paragraphs.enumerated()), id: \.offset) { _, para in
                                        Text(para)
                                            .font(.system(size: 14.5, weight: .regular))
                                            .foregroundStyle(t.primaryInk.opacity(0.90))
                                            .lineSpacing(5.2)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }

                                    Divider().overlay(t.hairline)

                                    HStack(spacing: 6) {
                                        Image(systemName: "checkmark.seal")
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .foregroundStyle(t.accent)
                                        Text(ext.sourceLabel)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                } else {
                                    Text(QuranSurahInfoService.offlinePeriodSummary(for: surah, language: lang))
                                        .font(.system(size: 14.5, weight: .regular))
                                        .foregroundStyle(t.primaryInk.opacity(0.90))
                                        .lineSpacing(5.2)
                                        .fixedSize(horizontal: false, vertical: true)

                                    if narrations.isEmpty {
                                        Divider().overlay(t.hairline)

                                        Text(
                                            L.m(
                                                lang,
                                                en: "In classical sciences of the Qur'an, scholars such as Imam Al-Wahidi and Imam As-Suyuthi explain that revelation descended in two forms: direct divine guidance on faith, creation, and ethics without a specific incident trigger, and verses revealed in response to an event or question.",
                                                id: "Dalam ilmu-ilmu Al-Qur'an klasik, para ulama seperti Imam Al-Wahidi dan Imam As-Suyuthi menjelaskan bahwa wahyu turun dalam dua bentuk: petunjuk langsung mengenai akidah, kisah umat terdahulu, dan akhlak tanpa didahului peristiwa khusus, serta ayat yang turun menjawab peristiwa atau pertanyaan tertentu.",
                                                nl: "In de klassieke Koranwetenschappen leggen geleerden zoals Imam Al-Wahidi en Imam As-Suyuthi uit dat de openbaring op twee wijzen plaatsvond: directe goddelijke leiding over geloof, schepping en ethiek, en verzen geopenbaard naar aanleiding van een specifieke gebeurtenis of vraag.",
                                                fr: "Dans les sciences classiques du Coran, des savants tels que l’Imam Al-Wahidi et l’Imam As-Souyouti expliquent que la révélation est descendue sous deux formes : une guidée directe sur la foi, la création et l’éthique, et des versets révélés en réponse à un événement ou une question précise.",
                                                de: "In den klassischen Qur'an-Wissenschaften erläutern Gelehrte wie Imam Al-Wahidi und Imam As-Suyuti, dass die Offenbarung auf zwei Weisen herabgesandt wurde: als direkte göttliche Rechtleitung zu Glauben, Schöpfung und Ethik sowie als Verse zu einem konkreten Ereignis oder einer Frage.",
                                                zh: "在经典古兰经学中，瓦希迪与苏尤蒂等学者阐明启示分为两类：一是无需特定事件触发、直接阐明信仰、造化与伦理的神圣指引；二是针对具体事件或提问而降示的经文。",
                                                ja: "古典クルアーン諸学において、イマーム・アル＝ワーヒディーやイマーム・アッ＝スユーティーらの学者は、啓示には信仰・創造・倫理を直接導くものと、特定の出来事や質問に応えて下された節の二つの形態があると説明しています。"
                                            )
                                        )
                                        .font(.system(size: 13.5, weight: .regular))
                                        .foregroundStyle(t.secondaryInk)
                                        .lineSpacing(4.5)
                                        .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                            .padding(16)
                            .quranEditorialSurface(cornerRadius: 20)
                        }

                        // 4. Respectful Scholarly Verification Note
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "info.circle")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.top, 1)

                            Text(
                                L.m(
                                    lang,
                                    en: "Summaries reference classical Asbabun Nuzul collections (Lubabun Nuqul, Sahihayn), Muqaddimah Tafsir Kemenag RI, and Quran.com Chapter Info. For rulings and deeper study, consult qualified teachers and scholars.",
                                    id: "Ringkasan merujuk kitab klasik Asbabun Nuzul (Lubabun Nuqul, Shahihain), Muqaddimah Tafsir Kemenag RI, dan arsip ilmiah Quran.com. Untuk hukum syariat dan pendalaman tafsir, rujuklah guru serta ulama yang berkompeten.",
                                    nl: "Samenvattingen verwijzen naar klassieke Asbabun Nuzul-collecties (Lubabun Nuqul, Sahihayn) en Quran.com Chapter Info. Raadpleeg bevoegde geleerden voor verdere studie en fiqh-oordelen.",
                                    fr: "Ces synthèses s’appuient sur les recueils classiques (Lubabun Nuqul, Sahihayn) et les notices de chapitres Quran.com. Pour les avis juridiques, consultez des savants qualifiés.",
                                    de: "Zusammenfassungen stützen sich auf klassische Werke (Lubabun Nuqul, Sahihayn) und Quran.com-Kapitelinfos. Für Rechtsfragen konsultieren Sie qualifizierte Gelehrte.",
                                    zh: "概述参考《降示缘由精华》（Lubabun Nuqul）、两大圣训实录及 Quran.com 章节资料。涉及教法判例请咨询专业学者。",
                                    ja: "本概要は古典資料（ルバーブン・ヌクール、両サヒーフ）および Quran.com の章解説に基づいています。法学上の判断は専門の学者にご相談ください。"
                                )
                            )
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk.opacity(0.85))
                            .lineSpacing(3.2)
                            .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 4)
                        .padding(.top, 2)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 64)
                    .padding(.bottom, max(68, QuranDeviceMetrics.rawBottomInset + 40))
                    .quranAdaptiveCanvasColumn()
                }
                .ignoresSafeArea(edges: .bottom)
                .quranStatusBarScrollBlur()
            }

            // Floating Native iOS 26 / 27 Liquid Glass Header Bar
            headerGlassContainer {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.light()
                        dismiss()
                    } label: {
                        QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.m(lang, en: "Back", id: "Kembali", nl: "Terug", fr: "Retour", de: "Zurück", zh: "返回", ja: "戻る"))

                    Text(pageHeaderTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)

                    Spacer()
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
        .task(id: "\(route.surahNumber)-\(lang.rawValue)") {
            extendedContext = infoService.cachedContext(surah: route.surahNumber, language: lang)
            if let loaded = await infoService.loadExtendedContext(surah: route.surahNumber, language: lang) {
                extendedContext = loaded
            }
        }
    }

    private func metaBadge(icon: String, text: String, accent: Bool, tokens t: QuranThemeTokens) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10.5, weight: .semibold))
            Text(text)
                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                .lineLimit(1)
        }
        .foregroundStyle(accent ? t.accent : t.secondaryInk)
        .padding(.horizontal, 10)
        .frame(height: 27)
        .background(accent ? t.accent.opacity(0.13) : t.insetSurface, in: Capsule())
    }
}

