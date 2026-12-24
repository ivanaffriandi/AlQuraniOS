import Foundation
import CoreSpotlight
import UniformTypeIdentifiers
import UIKit

// MARK: - Superpowered iPhone System Spotlight Search Indexer
// Indexes 114 Surahs (with bilingual meanings, colloquial aliases & opening verses), 30 Juz,
// 26 Thematic Topics & Du'as, 12 App Features & Tools, plus all user Bookmarks, Highlights, Journal Notes & Agenda Tasks.
// Always refreshes cleanly in lightweight chunks on launch so Sideloadly reinstalls never leave Spotlight empty.

enum QuranSpotlightRoute: Equatable, Sendable {
    case surah(Int)
    case ayah(surah: Int, ayah: Int)
    case juz(Int)
    case feature(String)
    case searchQuery(String)
    case journalNote(UUID)
}

final class QuranSpotlightService: @unchecked Sendable {
    static let shared = QuranSpotlightService()

    static let openActivityType = "com.ivanaffriandi.alquran.open"

    private let catalogDomain = "com.ivanaffriandi.alquran.catalog"
    private let userContentDomain = "com.ivanaffriandi.alquran.usercontent"
    private var hasIndexedCatalogThisLaunch = false
    private var catalogIndexTask: Task<Void, Never>?
    private var userIndexTask: Task<Void, Never>?
    private var activeUserActivity: NSUserActivity?

    private lazy var cachedSpotlightThumbnailData: Data? = Self.buildSpotlightThumbnailPNG()

    private init() {}

    private static func buildSpotlightThumbnailPNG() -> Data? {
        let size = CGSize(width: 120, height: 120)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))

            if let mark = UIImage(named: "ThuluthCalligraphyMark")?.withTintColor(
                UIColor(white: 0.07, alpha: 1.0),
                renderingMode: .alwaysOriginal
            ) {
                let targetH: CGFloat = 86
                let aspect = max(0.35, mark.size.width / max(1, mark.size.height))
                let targetW = min(96, targetH * aspect)
                let drawRect = CGRect(
                    x: (size.width - targetW) * 0.5,
                    y: (size.height - targetH) * 0.5,
                    width: targetW,
                    height: targetH
                )
                mark.draw(in: drawRect)
            }
        }
        return image.pngData()
    }

    private func makeAttributeSet(
        title: String,
        description: String,
        keywords: [String],
        alternateNames: [String] = [],
        thumbData: Data?
    ) -> CSSearchableItemAttributeSet {
        let attr = CSSearchableItemAttributeSet(contentType: .item)
        attr.title = title
        attr.displayName = title
        attr.contentDescription = description
        attr.keywords = keywords
        if !alternateNames.isEmpty {
            attr.alternateNames = alternateNames
        }
        attr.thumbnailData = thumbData
        return attr
    }

    /// Donates an active searchable `NSUserActivity` so iOS `corespotlightd` immediately promotes the app in Spotlight & Siri Suggestions.
    @MainActor
    func donateActiveSearchActivity(
        surah: Surah?,
        ayahNumber: Int,
        page: Int,
        language: AppLanguage
    ) {
        let sNum = surah?.number ?? 1
        let sName = surah?.name ?? "Al-Fatihah"
        let sMeaning = surah?.meaning(for: language) ?? L.m(
            language,
            en: "The Opening",
            id: "Pembukaan",
            nl: "De Opening",
            fr: "L’Ouverture",
            de: "Die Eröffnung",
            zh: "开端",
            ja: "開端"
        )
        let title = "\(L.continueButton(language)) \(sName) · \(L.verse(language)) \(ayahNumber)"
        let desc = "\(sName) (\(sMeaning)) · \(sNum):\(ayahNumber) · \(L.page(language)) \(page)"
        let spotID = "alquran.ayah.\(sNum).\(ayahNumber)"

        let activity = NSUserActivity(activityType: Self.openActivityType)
        activity.title = title
        activity.isEligibleForSearch = true
        activity.isEligibleForHandoff = false
        #if !targetEnvironment(macCatalyst)
        activity.isEligibleForPrediction = true
        #endif
        activity.persistentIdentifier = NSUserActivityPersistentIdentifier("alquran.active.reading")
        activity.userInfo = ["spotlightID": spotID]
        let kw: Set<String> = [
            "Al-Qur'an", "Al Quran", "Quran", "Ngaji", "Mushaf",
            sName, sMeaning, "Surah \(sNum)", "\(sNum):\(ayahNumber)",
            "Sholat", "Prayer", "Puasa", "Fasting", "Kiblat", "Qibla", "Dzikir", "Adhkar"
        ]
        activity.keywords = kw

        let attr = makeAttributeSet(
            title: title,
            description: desc,
            keywords: Array(kw),
            alternateNames: [sName, sMeaning, "Al-Qur'an"],
            thumbData: cachedSpotlightThumbnailData
        )
        attr.relatedUniqueIdentifier = spotID
        activity.contentAttributeSet = attr

        self.activeUserActivity = activity
        activity.becomeCurrent()
    }

    /// Upserts all 114 Surahs, 30 Juz, 26 Thematic Topics/Du'as, and 12 App Features in lightweight 60-item batches once per launch session.
    func indexCatalogIfNeeded(surahs: [Surah]) {
        guard CSSearchableIndex.isIndexingAvailable(), !surahs.isEmpty else { return }
        guard !hasIndexedCatalogThisLaunch else { return }
        hasIndexedCatalogThisLaunch = true

        let domain = catalogDomain
        let thumbData = cachedSpotlightThumbnailData

        catalogIndexTask?.cancel()
        catalogIndexTask = Task.detached(priority: .utility) { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 450_000_000)
            guard !Task.isCancelled else { return }

            var items: [CSSearchableItem] = []
            items.reserveCapacity(190)

            // 1. All 114 Surahs with rich Indonesian & English aliases + opening verse snippet
            for s in surahs {
                let plainAlias = s.name
                    .replacingOccurrences(of: "'", with: "")
                    .replacingOccurrences(of: "’", with: "")
                    .replacingOccurrences(of: "-", with: " ")
                let compactAlias = plainAlias.replacingOccurrences(of: " ", with: "")
                let firstVerseSnippet = s.ayahs.first.map { "\($0.translationID) · \($0.translationEN)" } ?? ""

                let title = "\(s.number). \(s.name) (\(s.arabicName))"
                let desc = "\(s.meaningID) · \(s.meaningEN) · \(s.ayahCount) Ayat · Juz \(s.startJuz). \(String(firstVerseSnippet.prefix(140)))"
                let keywords = [
                    s.name,
                    plainAlias,
                    compactAlias,
                    s.arabicName,
                    s.meaningEN,
                    s.meaningID,
                    s.revelation,
                    "Surah \(s.name)",
                    "Surat \(s.name)",
                    "Surah \(plainAlias)",
                    "Surat \(plainAlias)",
                    "Surah \(s.number)",
                    "Surat \(s.number)",
                    "QS \(s.number)",
                    "Juz \(s.startJuz)",
                    "Al-Qur'an",
                    "Al Quran",
                    "Quran",
                    "Ngaji"
                ]
                let attr = self.makeAttributeSet(
                    title: title,
                    description: desc,
                    keywords: keywords,
                    alternateNames: [s.name, plainAlias, s.meaningID, s.meaningEN],
                    thumbData: thumbData
                )
                let item = CSSearchableItem(
                    uniqueIdentifier: "alquran.surah.\(s.number)",
                    domainIdentifier: domain,
                    attributeSet: attr
                )
                item.expirationDate = .distantFuture
                items.append(item)
            }

            // 2. All 30 Juz (Juz 1 .. Juz 30 / Juz Amma / Tabarak)
            for j in 1...30 {
                let startSurah = surahs.first(where: { $0.ayahs.contains(where: { $0.juz == j }) })
                let startAyah = startSurah?.ayahs.first(where: { $0.juz == j })
                let sName = startSurah?.name ?? "Al-Fatihah"
                let aNum = startAyah?.number ?? 1
                let specialAlias: [String] = {
                    if j == 30 { return ["Juz Amma", "Juz 'Amma", "Surah Pendek"] }
                    if j == 29 { return ["Juz Tabarak", "Al Mulk"] }
                    if j == 1 { return ["Alif Lam Mim", "Awal Quran"] }
                    return []
                }()

                let title = j == 30 ? "Juz 30 · Juz 'Amma" : "Juz \(j) · Al-Qur'an"
                let desc = "Mulai dari \(sName) ayat \(aNum) · Halaman \(startAyah?.page ?? 1)"
                let attr = self.makeAttributeSet(
                    title: title,
                    description: desc,
                    keywords: ["Juz \(j)", "Juz ke \(j)", sName, "Baca Juz \(j)", "Al-Qur'an", "Quran"] + specialAlias,
                    alternateNames: ["Juz \(j)"] + specialAlias,
                    thumbData: thumbData
                )
                let item = CSSearchableItem(
                    uniqueIdentifier: "alquran.juz.\(j)",
                    domainIdentifier: domain,
                    attributeSet: attr
                )
                item.expirationDate = .distantFuture
                items.append(item)
            }

            // 3. 26 Bilingual Thematic Topics, Emotions, Du'as & Landmark Verses
            let landmarks: [(id: String, title: String, desc: String, keywords: [String])] = [
                ("alquran.ayah.2.255", "Ayat Kursi · QS. Al-Baqarah 2:255", "Ayatul Kursi — Perlindungan, keagungan Allah & dzikir pagi petang / sebelum tidur", ["Ayat Kursi", "Ayatul Kursi", "2:255", "Kursi", "Perlindungan", "Protection"]),
                ("alquran.ayah.2.285", "Akhir Al-Baqarah · QS. 2:285–286", "Amanar-Rasul — Dua ayat terakhir Surah Al-Baqarah, Allah tidak membebani melebihi kemampuan", ["Amanar Rasul", "2:285", "2:286", "Akhir Baqarah", "Beban", "Sanggup"]),
                ("alquran.ayah.18.1", "Surah Al-Kahf · Bacaan Hari Jum'at", "QS. Al-Kahf 18:1–10 — Sunnah hari Jum'at & cahaya di antara dua Jum'at", ["Al Kahfi", "Kahfi", "Al-Kahf", "The Cave", "Jumat", "Jumuah", "18:1", "18:10"]),
                ("alquran.ayah.36.1", "Surah Ya-Sin · QS. 36:1", "Jantung Al-Qur'an — Surah Yasin lengkap Arab & terjemahan", ["Yasin", "Ya-Sin", "Yaseen", "36:1"]),
                ("alquran.ayah.67.1", "Surah Al-Mulk · Bacaan Sebelum Tidur", "QS. Al-Mulk 67:1 — Tabarakalladzi, penjaga dari siksa kubur", ["Al Mulk", "Mulk", "Tabarak", "Sovereignty", "Sebelum Tidur", "Tidur", "Sleep", "67:1"]),
                ("alquran.ayah.55.1", "Surah Ar-Rahman · Nikmat Tuhanmu", "QS. Ar-Rahman 55:1 — Fabiayyi ala'i Rabbikuma tukadzdziban", ["Ar Rahman", "Ar-Rahman", "The Most Merciful", "Nikmat", "Fabiayyi", "55:1"]),
                ("alquran.ayah.56.1", "Surah Al-Waqi'ah · Keberkahan & Rezeki", "QS. Al-Waqi'ah 56:1 — Hari Kiamat & pengingat kecukupan rezeki", ["Al Waqiah", "Waqiah", "Rezeki", "56:1"]),
                ("alquran.ayah.65.2", "Ayat Seribu Dinar · Jalan Keluar & Rezeki", "QS. At-Talaq 65:2–3 — Barangsiapa bertakwa & bertawakal, Allah cukupkan rezekinya dari arah tak disangka", ["Seribu Dinar", "1000 Dinar", "Rezeki", "Jalan Keluar", "Tawakal", "Sustenance", "65:2", "65:3"]),
                ("alquran.ayah.13.28", "Ketenangan Hati · QS. Ar-Ra'd 13:28", "Ingatlah, hanya dengan mengingat Allah hati menjadi tenteram (obat gelisah & cemas)", ["Tenang", "Tenteram", "Gelisah", "Cemas", "Anxiety", "Peace", "Calm", "Hati", "13:28"]),
                ("alquran.ayah.94.5", "Kemudahan Bersama Kesulitan · QS. Asy-Syarh 94:5–6", "Sesungguhnya bersama kesulitan ada kemudahan — penguat saat sedih, lelah & ujian", ["Kesulitan", "Kemudahan", "Inna Maal Usri Yusra", "Sedih", "Lelah", "Stress", "Hope", "Ease", "94:5"]),
                ("alquran.ayah.2.153", "Sabar & Shalat · QS. Al-Baqarah 2:153", "Mohonlah pertolongan dengan sabar dan shalat; sesungguhnya Allah bersama orang yang sabar", ["Sabar", "Patience", "Ujian", "Cobaan", "2:153"]),
                ("alquran.ayah.2.186", "Allah Maha Dekat & Mengabulkan Doa · QS. 2:186", "Apabila hamba-Ku bertanya tentang Aku, sesungguhnya Aku dekat dan mengabulkan doa", ["Doa", "Dekat", "Kabul", "Dua", "Prayer", "2:186"]),
                ("alquran.ayah.39.53", "Taubat & Ampunan Tanpa Batas · QS. Az-Zumar 39:53", "Janganlah berputus asa dari rahmat Allah; Allah mengampuni seluruh dosa", ["Taubat", "Ampunan", "Dosa", "Putus Asa", "Forgiveness", "Mercy", "Rahmat", "39:53"]),
                ("alquran.ayah.14.7", "Syukur Menambah Nikmat · QS. Ibrahim 14:7", "Jika kamu bersyukur niscaya Aku akan menambah nikmat kepadamu", ["Syukur", "Nikmat", "Gratitude", "Thankful", "14:7"]),
                ("alquran.ayah.2.201", "Doa Sapu Jagat · Kebaikan Dunia & Akhirat", "QS. Al-Baqarah 2:201 — Rabbana atina fid-dunya hasanah wa fil-akhirati hasanah", ["Sapu Jagat", "Rabbana Atina", "Dunia Akhirat", "Doa", "2:201"]),
                ("alquran.ayah.21.87", "Doa Nabi Yunus · Saat Kesempitan", "QS. Al-Anbiya' 21:87 — La ilaha illa Anta subhanaka inni kuntu minazh-zhalimin", ["Doa Yunus", "Nabi Yunus", "Dzunnun", "Kesempitan", "Masalah", "Distress", "21:87"]),
                ("alquran.ayah.20.25", "Doa Nabi Musa · Lapang Dada & Lancar Bicara", "QS. Ta-Ha 20:25–28 — Rabbisyrah li shadri wa yassir li amri", ["Doa Musa", "Rabbisyrahli", "Lapang Dada", "Ujian", "Presentasi", "Confidence", "20:25"]),
                ("alquran.ayah.3.8", "Doa Keteguhan Hati & Istiqamah · QS. 3:8", "Rabbana la tuzigh qulubana ba'da idz hadaitana wahab lana min ladunka rahmah", ["Istiqamah", "Teguh Hati", "Hidayah", "Rabbana La Tuzigh", "3:8"]),
                ("alquran.ayah.17.24", "Doa Untuk Kedua Orang Tua · QS. Al-Isra' 17:24", "Rabbirhamhuma kama rabbayani shaghira — Kasihilah kedua orang tuaku", ["Orang Tua", "Ibu", "Ayah", "Parents", "Birrul Walidain", "17:24"]),
                ("alquran.ayah.25.74", "Doa Pasangan, Jodoh & Keturunan · QS. Al-Furqan 25:74", "Rabbana hablana min azwajina wa dzurriyyatina qurrata a'yun", ["Jodoh", "Keluarga", "Anak", "Pasangan", "Qurrata Ayun", "Marriage", "Family", "25:74"]),
                ("alquran.ayah.20.114", "Doa Memohon Tambahan Ilmu · QS. Ta-Ha 20:114", "Rabbi zidni 'ilma — Ya Tuhanku, tambahkanlah ilmu kepadaku", ["Ilmu", "Belajar", "Sekolah", "Kuliah", "Knowledge", "Study", "Rabbi Zidni Ilma", "20:114"]),
                ("alquran.ayah.24.35", "Ayat Cahaya (Ayat An-Nur) · QS. An-Nur 24:35", "Allahu nurus-samawati wal-ardh — Allah Pemberi cahaya langit dan bumi", ["Cahaya", "Light", "An Nur", "24:35"]),
                ("alquran.ayah.59.22", "Asmaul Husna Akhir Al-Hasyr · QS. 59:22–24", "Huwallahulladzi la ilaha illa Huwa — Kemuliaan nama-nama Allah di penutup Surah Al-Hasyr", ["Al Hasyr", "Asmaul Husna", "Huwallahu", "59:22"]),
                ("alquran.ayah.31.13", "Nasihat Luqman kepada Anaknya · QS. Luqman 31:13–19", "Tauhid, bakti orang tua, mendirikan shalat, sabar & rendah hati", ["Luqman", "Pendidikan Anak", "Adab", "Parenting", "31:13"]),
                ("alquran.ayah.9.129", "Hasbiyallahu La Ilaha Illa Huwa · QS. At-Tawbah 9:129", "Cukuplah Allah bagiku, kepada-Nya aku bertawakal", ["Hasbiyallah", "Tawakal", "Cukup Allah", "9:129"]),
                ("alquran.ayah.112.1", "Al-Ikhlas, Al-Falaq & An-Nas (3 Qul)", "QS. Al-Ikhlas 112:1 — Tauhid murni & dzikir perlindungan pagi petang", ["Al Ikhlas", "3 Qul", "Tiga Qul", "Qul Huwallahu", "Al Falaq", "An Nas", "112:1"])
            ]
            for lm in landmarks {
                let attr = self.makeAttributeSet(
                    title: lm.title,
                    description: lm.desc,
                    keywords: lm.keywords + ["Al-Qur'an", "Al Quran", "Quran"],
                    alternateNames: Array(lm.keywords.prefix(3)),
                    thumbData: thumbData
                )
                let item = CSSearchableItem(uniqueIdentifier: lm.id, domainIdentifier: domain, attributeSet: attr)
                item.expirationDate = .distantFuture
                items.append(item)
            }

            // 4. All 12 In-App Features, Pages & Tools directly reachable from iPhone Spotlight
            let features: [(id: String, title: String, desc: String, keywords: [String])] = [
                ("alquran.feature.lastread", "Lanjut Bacaan Terakhir · Continue Last Read", "Buka langsung ayat & halaman Al-Qur'an terakhir yang kamu baca", ["Terakhir Baca", "Last Read", "Continue", "Lanjut Ngaji", "Mushaf"]),
                ("alquran.feature.prayer", "Jadwal Sholat · Prayer Times", "Waktu Subuh, Terbit, Dzuhur, Ashar, Maghrib, Isya, Tahajjud, Isyraq & Dhuha offline akurat", ["Jadwal Sholat", "Waktu Sholat", "Sholat", "Shalat", "Prayer Times", "Adzan", "Subuh", "Dzuhur", "Ashar", "Maghrib", "Isya", "Dhuha", "Tahajjud"]),
                ("alquran.feature.fasting", "Puasa & Qadha · Fasting Schedule", "Jadwal Imsak & Buka Puasa, Puasa Sunnah Senin-Kamis, Ayyamul Bidh, Ramadhan & Hutang Qadha", ["Puasa", "Fasting", "Qadha", "Hutang Puasa", "Imsak", "Buka Puasa", "Sahur", "Iftar", "Senin Kamis", "Ayyamul Bidh", "Ramadhan"]),
                ("alquran.feature.qibla", "Kompas Arah Kiblat · Qibla Compass", "Penunjuk arah Ka'bah Makkah akurat real-time dengan kompas & jarak kilometer", ["Kiblat", "Arah Kiblat", "Qibla", "Compass", "Kompas", "Kabah", "Makkah"]),
                ("alquran.feature.adhkar", "Dzikir Pagi Petang, Wirid Sholat & Tasbih", "Dzikir pagi & petang, wirid ba'da sholat, doa Al-Qur'an & penghitung Tasbih 33 butir", ["Dzikir", "Adhkar", "Tasbih", "Wirid", "Dzikir Pagi", "Dzikir Petang", "Doa Harian", "Dhikr", "Dua"]),
                ("alquran.feature.hifz", "Mode Hafalan (Hifz & Muraja'ah)", "Uji hafalan Al-Qur'an dengan usap perkata (Swipe to Reveal) & kata acak", ["Hafalan", "Hifz", "Murajaah", "Tahfidz", "Memorize", "Setoran"]),
                ("alquran.feature.khatam", "Target Bacaan & Khatam Planner", "Atur target halaman harian dan pantau progres Khatam 30 Juz Al-Qur'an", ["Khatam", "Target Baca", "Reading Goal", "Streak", "604 Halaman"]),
                ("alquran.feature.tajwid", "Panduan Warna Tajwid · Tajwid Guide", "Penjelasan lengkap hukum bacaan warna Tajwid Rasm Uthmani beserta contoh cara bacanya", ["Tajwid", "Tajweed", "Idgham", "Ikhfa", "Iqlab", "Qalqalah", "Ghunnah", "Mad"]),
                ("alquran.feature.agenda", "Kalender Hijriah & Agenda Ibadah", "Kalender ganda Masehi-Hijriah, pengingat hari besar Islam, puasa sunnah & to-do harian", ["Kalender Hijriah", "Hijri Calendar", "Agenda", "Hari Besar Islam", "Hilal"]),
                ("alquran.feature.journal", "Jurnal Tadabbur & Catatan Ayat", "Tulis refleksi pribadi, kutip ayat Al-Qur'an, checklist, foto & jejak mood harian", ["Jurnal", "Journal", "Tadabbur", "Catatan", "Notes", "Mood", "Refleksi"]),
                ("alquran.feature.highlights", "Sorotan & Ayat Tersimpan · Highlights & Bookmarks", "Daftar seluruh kutipan teks ayat/terjemahan yang disorot beserta warna & bookmark", ["Sorotan", "Highlights", "Bookmark", "Penanda", "Ayat Tersimpan"]),
                ("alquran.feature.search", "Cari Ayat & Lompat Cepat · Smart Search", "Cari kata apapun dalam Bahasa Indonesia, Inggris, Arab, topik, atau format seperti 2:255", ["Cari Ayat", "Search Quran", "Pencarian", "Lompat Ayat", "Quick Jump"])
            ]
            for feat in features {
                let attr = self.makeAttributeSet(
                    title: feat.title,
                    description: feat.desc,
                    keywords: feat.keywords + ["Al-Qur'an", "Al Quran", "Quran"],
                    alternateNames: Array(feat.keywords.prefix(3)),
                    thumbData: thumbData
                )
                let item = CSSearchableItem(uniqueIdentifier: feat.id, domainIdentifier: domain, attributeSet: attr)
                item.expirationDate = .distantFuture
                items.append(item)
            }

            // Index sequentially in gentle 60-item chunks so `corespotlightd` commits reliably on every device
            let index = CSSearchableIndex.default()
            let chunkSize = 60
            var start = 0
            while start < items.count {
                guard !Task.isCancelled else { return }
                let end = min(start + chunkSize, items.count)
                let slice = Array(items[start..<end])
                try? await index.indexSearchableItems(slice)
                start = end
            }
        }
    }

    /// Re-indexes the user's saved Bookmarks, Highlights, Journal Notes, and Agenda Tasks (debounced off the main thread).
    func scheduleUserContentReindex(
        bookmarks: [QuranBookmark],
        highlights: [QuranTextHighlight],
        notes: [QuranJournalNote],
        agendaTasksByDate: [String: [AgendaTaskItem]] = [:],
        surahNamesByNumber: [Int: String]
    ) {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        userIndexTask?.cancel()
        let domain = userContentDomain
        let thumbData = cachedSpotlightThumbnailData
        let rawLang = UserDefaults.standard.string(forKey: "quran.language") ?? "id"
        let lang = AppLanguage(rawValue: rawLang) ?? .indonesian
        let bmLabel = L.bookmarked(lang)
        let bmDesc = L.m(lang, en: "Saved verse in Al-Qur'an", id: "Ayat tersimpan di Al-Qur'an", nl: "Opgeslagen vers in Al-Qur'an", fr: "Verset enregistré dans Al-Qur'an", de: "Gespeicherter Vers im Al-Qur'an", zh: "古兰经已收藏经文", ja: "クルアーンの保存済み聖句")
        let hlLabel = L.filterAll(lang)
        let noteDefaultTitle = L.tabSaved(lang)
        let noteDesc = L.m(lang, en: "Al-Qur'an Journal Note", id: "Catatan Jurnal Al-Qur'an", nl: "Al-Qur'an Dagboeknotitie", fr: "Note de journal Al-Qur'an", de: "Al-Qur'an Journalnotiz", zh: "古兰经札记", ja: "クルアーンのジャーナルノート")
        let agendaLabel = L.tabAgenda(lang)
        let doneLabel = L.m(lang, en: "Completed", id: "Selesai", nl: "Voltooid", fr: "Terminé", de: "Erledigt", zh: "已完成", ja: "完了")
        let surahPrefix = L.scopeSurah(lang)

        userIndexTask = Task.detached(priority: .utility) { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard !Task.isCancelled else { return }

            var items: [CSSearchableItem] = []

            for bm in bookmarks where bm.isBookmarked {
                let sName = surahNamesByNumber[bm.surahNumber] ?? "\(surahPrefix) \(bm.surahNumber)"
                let attr = self.makeAttributeSet(
                    title: "\(bmLabel) · \(sName) \(bm.surahNumber):\(bm.ayahNumber)",
                    description: bm.note.isEmpty ? bmDesc : bm.note,
                    keywords: [bmLabel, "Bookmark", "Penanda", sName, "\(bm.surahNumber):\(bm.ayahNumber)", "Al-Qur'an"] + bm.tags,
                    thumbData: thumbData
                )
                let item = CSSearchableItem(
                    uniqueIdentifier: "alquran.bookmark.\(bm.surahNumber).\(bm.ayahNumber)",
                    domainIdentifier: domain,
                    attributeSet: attr
                )
                item.expirationDate = .distantFuture
                items.append(item)
            }

            for hl in highlights.prefix(200) {
                let sName = surahNamesByNumber[hl.surahNumber] ?? "\(surahPrefix) \(hl.surahNumber)"
                let snippet = hl.note.isEmpty ? hl.selectedText : "\(hl.note) — \(hl.selectedText)"
                let attr = self.makeAttributeSet(
                    title: "\(sName) \(hl.referenceBadge) · \(hlLabel)",
                    description: String(snippet.prefix(220)),
                    keywords: [hlLabel, "Highlight", "Sorotan", sName, hl.referenceBadge, hl.selectedText, "Al-Qur'an"],
                    thumbData: thumbData
                )
                let item = CSSearchableItem(
                    uniqueIdentifier: "alquran.highlight.\(hl.id.uuidString).\(hl.surahNumber).\(hl.ayahNumber)",
                    domainIdentifier: domain,
                    attributeSet: attr
                )
                item.expirationDate = .distantFuture
                items.append(item)
            }

            for note in notes.prefix(250) {
                let cleanTitle = note.title.trimmingCharacters(in: .whitespacesAndNewlines)
                let cleanBody = note.body.trimmingCharacters(in: .whitespacesAndNewlines)
                let quoteRefs = note.quotedVerses.map { "\($0.surahName) \($0.surahNumber):\($0.verseRangeLabel)" }.joined(separator: ", ")
                let desc = [quoteRefs, String(cleanBody.prefix(200))]
                    .filter { !$0.isEmpty }
                    .joined(separator: " · ")
                let attr = self.makeAttributeSet(
                    title: cleanTitle.isEmpty ? noteDefaultTitle : cleanTitle,
                    description: desc.isEmpty ? noteDesc : desc,
                    keywords: [noteDefaultTitle, "Journal", "Jurnal", "Catatan", cleanTitle, "Al-Qur'an"] + note.tags,
                    thumbData: thumbData
                )
                let item = CSSearchableItem(
                    uniqueIdentifier: "alquran.note.\(note.id.uuidString)",
                    domainIdentifier: domain,
                    attributeSet: attr
                )
                item.expirationDate = .distantFuture
                items.append(item)
            }

            var taskCounter = 0
            for (dateKey, taskList) in agendaTasksByDate {
                for task in taskList where !task.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    guard taskCounter < 100 else { break }
                    taskCounter += 1
                    let attr = self.makeAttributeSet(
                        title: "\(agendaLabel) · \(task.title)",
                        description: "\(dateKey) · \(task.isCompleted ? doneLabel : agendaLabel)",
                        keywords: [agendaLabel, "Agenda", "Jadwal", task.title, dateKey, "Al-Qur'an"],
                        thumbData: thumbData
                    )
                    let item = CSSearchableItem(
                        uniqueIdentifier: "alquran.feature.agenda.\(task.id.uuidString)",
                        domainIdentifier: domain,
                        attributeSet: attr
                    )
                    item.expirationDate = .distantFuture
                    items.append(item)
                }
            }

            guard !Task.isCancelled else { return }
            do {
                try await CSSearchableIndex.default().deleteSearchableItems(withDomainIdentifiers: [domain])
                if !items.isEmpty {
                    try await CSSearchableIndex.default().indexSearchableItems(items)
                }
            } catch {}
        }
    }

    static func parseIdentifier(_ raw: String) -> QuranSpotlightRoute? {
        if raw.hasPrefix("alquran.surah.") {
            let numStr = raw.replacingOccurrences(of: "alquran.surah.", with: "")
            if let num = Int(numStr), (1...114).contains(num) {
                return .surah(num)
            }
        } else if raw.hasPrefix("alquran.juz.") {
            let numStr = raw.replacingOccurrences(of: "alquran.juz.", with: "")
            if let num = Int(numStr), (1...30).contains(num) {
                return .juz(num)
            }
        } else if raw.hasPrefix("alquran.ayah.") {
            let parts = raw.replacingOccurrences(of: "alquran.ayah.", with: "").split(separator: ".")
            if parts.count >= 2, let s = Int(parts[0]), let a = Int(parts[1]) {
                return .ayah(surah: s, ayah: a)
            }
        } else if raw.hasPrefix("alquran.bookmark.") {
            let parts = raw.replacingOccurrences(of: "alquran.bookmark.", with: "").split(separator: ".")
            if parts.count >= 2, let s = Int(parts[0]), let a = Int(parts[1]) {
                return .ayah(surah: s, ayah: a)
            }
        } else if raw.hasPrefix("alquran.highlight.") {
            let parts = raw.replacingOccurrences(of: "alquran.highlight.", with: "").split(separator: ".")
            if parts.count >= 3, let s = Int(parts[1]), let a = Int(parts[2]) {
                return .ayah(surah: s, ayah: a)
            }
        } else if raw.hasPrefix("alquran.note.") {
            let uuidStr = raw.replacingOccurrences(of: "alquran.note.", with: "")
            if let uid = UUID(uuidString: uuidStr) {
                return .journalNote(uid)
            }
        } else if raw.hasPrefix("alquran.feature.") {
            let tail = raw.replacingOccurrences(of: "alquran.feature.", with: "")
            let feat = tail.split(separator: ".").first.map(String.init) ?? tail
            return .feature(feat)
        } else if raw.hasPrefix("alquran.search.") {
            let q = raw.replacingOccurrences(of: "alquran.search.", with: "")
            return .searchQuery(q)
        }
        return nil
    }
}
