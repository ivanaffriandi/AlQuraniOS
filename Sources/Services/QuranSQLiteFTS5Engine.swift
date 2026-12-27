import Foundation
import SQLite3

// MARK: - Native C-API SQLite3 FTS5 Full-Text Search Engine (`<sqlite3.h>` · BM25 Ranked · Diacritic-Agnostic)
// Persists a memory-mapped SQLite FTS5 inverted index on disk so cold launches skip 24,944 string normalizations
// and full-Qur'an Arabic / Indonesian / English / Latin Transliteration queries execute in < 1 ms.

private let SQLITE_TRANSIENT_DESTRUCTOR = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

struct QuranFTS5Hit: Sendable {
    enum MatchKind: Sendable {
        case arabic
        case translation
        case transliteration
        case surah
    }

    let surahNumber: Int
    let ayahNumber: Int
    let kind: MatchKind
}

final class QuranSQLiteFTS5Engine: @unchecked Sendable {
    static let shared = QuranSQLiteFTS5Engine()

    private let queue = DispatchQueue(label: "com.ivanaffriandi.alquran.sqlite-fts5", qos: .userInitiated)
    private let readyLock = NSLock()
    private var _isReady: Bool = false
    private var db: OpaquePointer? = nil
    private var hasStartedBuild: Bool = false

    private static let schemaVersionTag = "qpack_fts5_v1_6236"

    var isReady: Bool {
        readyLock.lock()
        let val = _isReady
        readyLock.unlock()
        return val
    }

    private func setReady(_ ready: Bool) {
        readyLock.lock()
        _isReady = ready
        readyLock.unlock()
    }

    private init() {}

    deinit {
        if let db {
            sqlite3_close(db)
        }
    }

    private static func indexDatabaseURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        var dir = base.appendingPathComponent("QuranBinaryIndex", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? dir.setResourceValues(values)
        return dir.appendingPathComponent("quran_fts5_v1.sqlite")
    }

    /// Opens the persisted FTS5 index immediately (< 0.3 ms when already built) or builds it once off the main thread.
    func prepareIndexInBackground(surahs: [Surah]) {
        queue.async { [weak self] in
            guard let self, !self.hasStartedBuild else { return }
            self.hasStartedBuild = true
            self.openAndBuildIfNeeded(surahs: surahs)
        }
    }

    private func openAndBuildIfNeeded(surahs: [Surah]) {
        let dbURL = Self.indexDatabaseURL()
        var handle: OpaquePointer? = nil
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_NOMUTEX
        guard sqlite3_open_v2(dbURL.path, &handle, flags, nil) == SQLITE_OK,
              let handle else {
            if let handle { sqlite3_close(handle) }
            return
        }

        self.db = handle
        execSQL(handle, "PRAGMA journal_mode = WAL;")
        execSQL(handle, "PRAGMA synchronous = NORMAL;")
        execSQL(handle, "PRAGMA temp_store = MEMORY;")
        execSQL(handle, "PRAGMA mmap_size = 33554432;")

        execSQL(handle, "CREATE TABLE IF NOT EXISTS meta (key TEXT PRIMARY KEY, val TEXT NOT NULL);")

        if readMetaValue(handle, key: "schema_tag") == Self.schemaVersionTag {
            setReady(true)
            return
        }

        // Rebuild clean FTS5 virtual table inside a single atomic transaction (~35 ms once per install)
        execSQL(handle, "DROP TABLE IF EXISTS ayahs_fts;")
        let createFTS = """
        CREATE VIRTUAL TABLE ayahs_fts USING fts5(
            surah_num UNINDEXED,
            ayah_num UNINDEXED,
            arabic_norm,
            en_norm,
            id_norm,
            translit_norm,
            surah_norm,
            tokenize = 'unicode61 remove_diacritics 2'
        );
        """
        guard execSQL(handle, createFTS) else { return }

        guard execSQL(handle, "BEGIN IMMEDIATE TRANSACTION;") else { return }

        let insertSQL = "INSERT INTO ayahs_fts (surah_num, ayah_num, arabic_norm, en_norm, id_norm, translit_norm, surah_norm) VALUES (?, ?, ?, ?, ?, ?, ?);"
        var stmt: OpaquePointer? = nil
        guard sqlite3_prepare_v2(handle, insertSQL, -1, &stmt, nil) == SQLITE_OK,
              let stmt else {
            execSQL(handle, "ROLLBACK;")
            return
        }

        var insertedCount = 0
        for surah in surahs {
            let normSurah = QuranTextNormalizer.normalizeLatin("\(surah.name) \(surah.meaningEN) \(surah.meaningID)")
            for ayah in surah.ayahs {
                sqlite3_reset(stmt)
                sqlite3_clear_bindings(stmt)

                let normArab = QuranTextNormalizer.normalizeArabic(ayah.arabic)
                let normEN = QuranTextNormalizer.normalizeLatin(ayah.translationEN)
                let normID = QuranTextNormalizer.normalizeLatin(ayah.translationID)
                let normTranslit = QuranTextNormalizer.normalizeLatin(ayah.transliteration)
                let surahCol = (ayah.number == 1) ? normSurah : ""

                sqlite3_bind_int(stmt, 1, Int32(surah.number))
                sqlite3_bind_int(stmt, 2, Int32(ayah.number))
                bindText(stmt, index: 3, value: normArab)
                bindText(stmt, index: 4, value: normEN)
                bindText(stmt, index: 5, value: normID)
                bindText(stmt, index: 6, value: normTranslit)
                bindText(stmt, index: 7, value: surahCol)

                if sqlite3_step(stmt) == SQLITE_DONE {
                    insertedCount += 1
                }
            }
        }
        sqlite3_finalize(stmt)

        guard insertedCount == 6236 else {
            execSQL(handle, "ROLLBACK;")
            return
        }

        var metaStmt: OpaquePointer? = nil
        if sqlite3_prepare_v2(handle, "INSERT OR REPLACE INTO meta (key, val) VALUES ('schema_tag', ?);", -1, &metaStmt, nil) == SQLITE_OK,
           let metaStmt {
            bindText(metaStmt, index: 1, value: Self.schemaVersionTag)
            _ = sqlite3_step(metaStmt)
            sqlite3_finalize(metaStmt)
        }

        _ = execSQL(handle, "INSERT INTO ayahs_fts(ayahs_fts) VALUES('optimize');")
        if execSQL(handle, "COMMIT;") {
            setReady(true)
        } else {
            execSQL(handle, "ROLLBACK;")
        }
    }

    // MARK: - Sub-Millisecond BM25 FTS5 Query Execution

    func search(
        trimmedQuery: String,
        isArabicQuery: Bool,
        language: AppLanguage,
        limit: Int,
        restrictSurahNumber: Int? = nil
    ) -> [QuranFTS5Hit]? {
        guard isReady else { return nil }
        // CJK scripts (Chinese/Japanese) rely on QuranMultilingualCorpus without whitespace word boundaries
        if !isArabicQuery && (language == .chinese || language == .japanese) {
            return nil
        }

        let normalized = isArabicQuery
            ? QuranTextNormalizer.normalizeArabic(trimmedQuery)
            : QuranTextNormalizer.normalizeLatin(trimmedQuery)

        let tokens = Self.extractSafeFTSTokens(from: normalized, isArabic: isArabicQuery)
        guard !tokens.isEmpty else { return nil }

        return queue.sync { [weak self] () -> [QuranFTS5Hit]? in
            guard let self, let handle = self.db else { return nil }

            var results: [QuranFTS5Hit] = []
            results.reserveCapacity(min(limit, 40))
            var seenKeys = Set<Int>()

            // Pass 1: Ordered phrase + prefix match (`"tok1 tok2"*` or `"tok1"*`)
            let phraseExpr: String
            if tokens.count == 1 {
                phraseExpr = isArabicQuery
                    ? "arabic_norm : \"\(tokens[0])\"*"
                    : "\"\(tokens[0])\"*"
            } else {
                let joined = tokens.joined(separator: " ")
                phraseExpr = isArabicQuery
                    ? "arabic_norm : \"\(joined)\"*"
                    : "\"\(joined)\"*"
            }

            self.runMatchQuery(
                handle: handle,
                ftsExpression: phraseExpr,
                normalizedQuery: normalized,
                tokens: tokens,
                isArabicQuery: isArabicQuery,
                language: language,
                restrictSurahNumber: restrictSurahNumber,
                limit: limit,
                seenKeys: &seenKeys,
                into: &results
            )

            // Pass 2: Multi-token boolean AND prefix match ranked by BM25 when phrase hits < limit
            if results.count < limit && tokens.count >= 2 {
                let andClauses = tokens.map { tok -> String in
                    isArabicQuery ? "arabic_norm : \"\(tok)\"*" : "\"\(tok)\"*"
                }
                let andExpr = andClauses.joined(separator: " AND ")
                self.runMatchQuery(
                    handle: handle,
                    ftsExpression: andExpr,
                    normalizedQuery: normalized,
                    tokens: tokens,
                    isArabicQuery: isArabicQuery,
                    language: language,
                    restrictSurahNumber: restrictSurahNumber,
                    limit: limit - results.count,
                    seenKeys: &seenKeys,
                    into: &results
                )
            }

            return results
        }
    }

    private func runMatchQuery(
        handle: OpaquePointer,
        ftsExpression: String,
        normalizedQuery: String,
        tokens: [String],
        isArabicQuery: Bool,
        language: AppLanguage,
        restrictSurahNumber: Int?,
        limit: Int,
        seenKeys: inout Set<Int>,
        into results: inout [QuranFTS5Hit]
    ) {
        guard limit > 0 else { return }

        let enWeight = (language == .indonesian) ? "1.6" : "2.4"
        let idWeight = (language == .indonesian) ? "2.4" : "1.6"
        let bm25Weights = "bm25(ayahs_fts, 0.0, 0.0, 2.5, \(enWeight), \(idWeight), 1.5, 1.2)"

        let sql: String
        if restrictSurahNumber != nil {
            sql = """
            SELECT surah_num, ayah_num, en_norm, id_norm, translit_norm, surah_norm
            FROM ayahs_fts
            WHERE ayahs_fts MATCH ?1 AND CAST(surah_num AS INTEGER) = ?2
            ORDER BY \(bm25Weights)
            LIMIT ?3;
            """
        } else {
            sql = """
            SELECT surah_num, ayah_num, en_norm, id_norm, translit_norm, surah_norm
            FROM ayahs_fts
            WHERE ayahs_fts MATCH ?1
            ORDER BY \(bm25Weights)
            LIMIT ?2;
            """
        }

        var stmt: OpaquePointer? = nil
        guard sqlite3_prepare_v2(handle, sql, -1, &stmt, nil) == SQLITE_OK,
              let stmt else {
            return
        }
        defer { sqlite3_finalize(stmt) }

        bindText(stmt, index: 1, value: ftsExpression)
        if let sNum = restrictSurahNumber {
            sqlite3_bind_int(stmt, 2, Int32(sNum))
            sqlite3_bind_int(stmt, 3, Int32(limit * 2))
        } else {
            sqlite3_bind_int(stmt, 2, Int32(limit * 2))
        }

        while sqlite3_step(stmt) == SQLITE_ROW {
            let sNum = Int(sqlite3_column_int(stmt, 0))
            let aNum = Int(sqlite3_column_int(stmt, 1))
            let packedKey = (sNum << 12) | aNum
            guard !seenKeys.contains(packedKey) else { continue }

            let kind: QuranFTS5Hit.MatchKind
            if isArabicQuery {
                kind = .arabic
            } else {
                let enCol = columnString(stmt, 2)
                let idCol = columnString(stmt, 3)
                let trCol = columnString(stmt, 4)
                let srCol = columnString(stmt, 5)

                if enCol.contains(normalizedQuery)
                    || idCol.contains(normalizedQuery)
                    || (tokens.count >= 2 && (tokens.allSatisfy({ enCol.contains($0) }) || tokens.allSatisfy({ idCol.contains($0) })))
                    || (tokens.count == 1 && (enCol.contains(tokens[0]) || idCol.contains(tokens[0]))) {
                    kind = .translation
                } else if trCol.contains(normalizedQuery) || tokens.allSatisfy({ trCol.contains($0) }) {
                    kind = .transliteration
                } else if aNum == 1 && restrictSurahNumber == nil && (!srCol.isEmpty && (srCol.contains(normalizedQuery) || tokens.allSatisfy({ srCol.contains($0) }))) {
                    kind = .surah
                } else {
                    kind = .translation
                }
            }

            seenKeys.insert(packedKey)
            results.append(QuranFTS5Hit(surahNumber: sNum, ayahNumber: aNum, kind: kind))
            if results.count >= limit { break }
        }
    }

    private static func extractSafeFTSTokens(from normalized: String, isArabic: Bool) -> [String] {
        var tokens: [String] = []
        var current = ""
        for scalar in normalized.unicodeScalars {
            let v = scalar.value
            let keep: Bool
            if isArabic {
                keep = (v >= 0x0600 && v <= 0x06FF)
            } else {
                keep = (v >= 0x30 && v <= 0x39) || (v >= 0x61 && v <= 0x7A)
            }
            if keep {
                current.unicodeScalars.append(scalar)
            } else if !current.isEmpty {
                if current.count >= 2 {
                    tokens.append(current)
                }
                current = ""
            }
        }
        if current.count >= 2 {
            tokens.append(current)
        }
        return Array(tokens.prefix(8))
    }

    // MARK: - Low-Level SQLite3 C Helpers

    @discardableResult
    private func execSQL(_ handle: OpaquePointer, _ sql: String) -> Bool {
        sqlite3_exec(handle, sql, nil, nil, nil) == SQLITE_OK
    }

    private func bindText(_ stmt: OpaquePointer, index: Int32, value: String) {
        value.withCString { cStr in
            _ = sqlite3_bind_text(stmt, index, cStr, -1, SQLITE_TRANSIENT_DESTRUCTOR)
        }
    }

    private func columnString(_ stmt: OpaquePointer, _ col: Int32) -> String {
        guard let ptr = sqlite3_column_text(stmt, col) else { return "" }
        return String(cString: ptr)
    }

    private func readMetaValue(_ handle: OpaquePointer, key: String) -> String? {
        var stmt: OpaquePointer? = nil
        guard sqlite3_prepare_v2(handle, "SELECT val FROM meta WHERE key = ?1 LIMIT 1;", -1, &stmt, nil) == SQLITE_OK,
              let stmt else {
            return nil
        }
        defer { sqlite3_finalize(stmt) }
        bindText(stmt, index: 1, value: key)
        guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
        return columnString(stmt, 0)
    }
}
