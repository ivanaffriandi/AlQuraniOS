import Foundation
import CoreSpotlight
import UniformTypeIdentifiers

// MARK: - iPhone System Spotlight Search Indexer (114 Surahs, Famous Verses, Bookmarks, Highlights & Journal Notes)

enum QuranSpotlightRoute: Equatable, Sendable {
    case surah(Int)
    case ayah(surah: Int, ayah: Int)
    case journalNote(UUID)
}

final class QuranSpotlightService: @unchecked Sendable {
    static let shared = QuranSpotlightService()

    private let surahDomain = "com.ivanaffriandi.alquran.surah"
    private let userContentDomain = "com.ivanaffriandi.alquran.usercontent"
    private let indexedSurahsVersionKey = "alquran.spotlight.surahsIndexed.v38"
    private var userIndexTask: Task<Void, Never>?

    private init() {}

    /// Indexes all 114 Surahs and landmark verses once per app version in background utility priority.
    func indexCatalogIfNeeded(surahs: [Surah]) {
        guard CSSearchableIndex.isIndexingAvailable(), !surahs.isEmpty else { return }
        guard !UserDefaults.standard.bool(forKey: indexedSurahsVersionKey) else { return }

        let versionKey = indexedSurahsVersionKey
        let domain = surahDomain
        Task.detached(priority: .utility) {
            var items: [CSSearchableItem] = []
            items.reserveCapacity(surahs.count + 8)

            for s in surahs {
                let attr = CSSearchableItemAttributeSet(contentType: .text)
                attr.title = "\(s.number). \(s.name) (\(s.arabicName))"
                attr.contentDescription = "\(s.meaningEN) · \(s.meaningID) · \(s.ayahCount) Ayahs · Juz \(s.startJuz)"
                attr.keywords = [
                    s.name,
                    s.arabicName,
                    s.meaningEN,
                    s.meaningID,
                    "Surah \(s.number)",
                    "QS \(s.number)",
                    "Al-Qur'an",
                    "Quran"
                ]
                let item = CSSearchableItem(
                    uniqueIdentifier: "alquran.surah.\(s.number)",
                    domainIdentifier: domain,
                    attributeSet: attr
                )
                item.expirationDate = .distantFuture
                items.append(item)
            }

            // Landmark Ayahs frequently searched on iPhone Spotlight
            let landmarks: [(id: String, title: String, desc: String, keywords: [String])] = [
                ("alquran.ayah.2.255", "Ayat Kursi · QS. Al-Baqarah 2:255", "Ayatul Kursi — The Verse of the Throne", ["Ayat Kursi", "Ayatul Kursi", "2:255", "Kursi"]),
                ("alquran.ayah.2.285", "Akhir Al-Baqarah · QS. 2:285–286", "Amanar-Rasul — Last Two Verses of Al-Baqarah", ["Amanar Rasul", "2:285", "2:286"]),
                ("alquran.ayah.18.1", "Surah Al-Kahf · Jumu'ah Reading", "QS. Al-Kahf 18:1–10 — Friday Sunnah Recitation", ["Al Kahfi", "Al-Kahf", "Jumat", "Jumuah"]),
                ("alquran.ayah.36.1", "Surah Yasin · QS. 36:1", "Heart of the Qur'an — Yasin", ["Yasin", "Ya-Sin", "Yaseen"]),
                ("alquran.ayah.67.1", "Surah Al-Mulk · Night Protection", "QS. Al-Mulk 67:1 — Before Sleep Recitation", ["Al Mulk", "Tabarak", "Sebelum Tidur"])
            ]
            for lm in landmarks {
                let attr = CSSearchableItemAttributeSet(contentType: .text)
                attr.title = lm.title
                attr.contentDescription = lm.desc
                attr.keywords = lm.keywords
                let item = CSSearchableItem(uniqueIdentifier: lm.id, domainIdentifier: domain, attributeSet: attr)
                item.expirationDate = .distantFuture
                items.append(item)
            }

            do {
                try await CSSearchableIndex.default().indexSearchableItems(items)
                UserDefaults.standard.set(true, forKey: versionKey)
            } catch {}
        }
    }

    /// Re-indexes the user's saved Bookmarks, Highlights, and Journal Notes (debounced off the main thread).
    func scheduleUserContentReindex(
        bookmarks: [QuranBookmark],
        highlights: [QuranTextHighlight],
        notes: [QuranJournalNote],
        surahNamesByNumber: [Int: String]
    ) {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        userIndexTask?.cancel()
        let domain = userContentDomain

        userIndexTask = Task.detached(priority: .utility) {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard !Task.isCancelled else { return }

            var items: [CSSearchableItem] = []

            for bm in bookmarks where bm.isBookmarked {
                let sName = surahNamesByNumber[bm.surahNumber] ?? "Surah \(bm.surahNumber)"
                let attr = CSSearchableItemAttributeSet(contentType: .text)
                attr.title = "Bookmark · \(sName) \(bm.surahNumber):\(bm.ayahNumber)"
                attr.contentDescription = bm.note.isEmpty ? "Saved verse in Al-Qur'an" : bm.note
                attr.keywords = ["Bookmark", "Penanda", sName, "\(bm.surahNumber):\(bm.ayahNumber)"]
                items.append(
                    CSSearchableItem(
                        uniqueIdentifier: "alquran.ayah.\(bm.surahNumber).\(bm.ayahNumber)",
                        domainIdentifier: domain,
                        attributeSet: attr
                    )
                )
            }

            for hl in highlights.prefix(150) {
                let sName = surahNamesByNumber[hl.surahNumber] ?? "Surah \(hl.surahNumber)"
                let attr = CSSearchableItemAttributeSet(contentType: .text)
                attr.title = "\(sName) \(hl.referenceBadge) · Highlight"
                let snippet = hl.note.isEmpty ? hl.selectedText : "\(hl.note) — \(hl.selectedText)"
                attr.contentDescription = String(snippet.prefix(200))
                attr.keywords = ["Highlight", "Sorotan", sName, hl.referenceBadge]
                items.append(
                    CSSearchableItem(
                        uniqueIdentifier: "alquran.highlight.\(hl.id.uuidString).\(hl.surahNumber).\(hl.ayahNumber)",
                        domainIdentifier: domain,
                        attributeSet: attr
                    )
                )
            }

            for note in notes.prefix(200) {
                let attr = CSSearchableItemAttributeSet(contentType: .text)
                let cleanTitle = note.title.trimmingCharacters(in: .whitespacesAndNewlines)
                attr.title = cleanTitle.isEmpty ? "Journal Reflection" : cleanTitle
                let cleanBody = note.body.trimmingCharacters(in: .whitespacesAndNewlines)
                let quoteRefs = note.quotedVerses.map { "\($0.surahName) \($0.surahNumber):\($0.verseRangeLabel)" }.joined(separator: ", ")
                attr.contentDescription = [quoteRefs, String(cleanBody.prefix(180))]
                    .filter { !$0.isEmpty }
                    .joined(separator: " · ")
                attr.keywords = ["Journal", "Jurnal", "Catatan", cleanTitle] + note.tags
                items.append(
                    CSSearchableItem(
                        uniqueIdentifier: "alquran.note.\(note.id.uuidString)",
                        domainIdentifier: domain,
                        attributeSet: attr
                    )
                )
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
        } else if raw.hasPrefix("alquran.ayah.") {
            let parts = raw.replacingOccurrences(of: "alquran.ayah.", with: "").split(separator: ".")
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
        }
        return nil
    }
}

