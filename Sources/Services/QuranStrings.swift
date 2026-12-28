import Foundation

// MARK: - 3-Language Localized UI Strings (Bahasa Indonesia · Bahasa Melayu · English)

enum L {
    private static let malayExactMap: [String: String] = [
        "Beranda": "Utama",
        "Atur": "Tetapan",
        "Pengaturan": "Tetapan",
        "Ubah": "Sunting",
        "Ubah Entri": "Sunting Entri",
        "Geser untuk Mulai": "Leret untuk Mula",
        "Mulai Membaca": "Mula Membaca",
        "Waktu Sholat": "Waktu Solat",
        "Sholat Berikutnya": "Solat Seterusnya",
        "Otomatis · Zona Waktu": "Automatik · Zon Masa",
        "Jadwal Hari Ini": "Jadual Hari Ini",
        "Berikutnya": "Seterusnya",
        "Terakhir Dibaca": "Bacaan Terakhir",
        "Lanjutkan": "Teruskan",
        "Beruntun": "Berturut",
        "Hapus": "Padam",
        "Bagikan": "Kongsi",
        "Pencarian Terakhir": "Carian Terkini",
        "Buka Mood": "Buka Mood",
        "Ringkasan Mood": "Ringkasan Mood",
        "Tambah Widget": "Tambah Widget",
        "Tampilkan Widget Beranda": "Paparkan Widget Utama",
        "Jadwal Puasa": "Jadual Puasa",
        "Puasa Sunnah": "Puasa Sunat"
    ]

    private static let malayTermPairs: [(String, String)] = [
        ("Waktu Sholat", "Waktu Solat"),
        ("waktu sholat", "waktu solat"),
        ("Sholat Sunnah", "Solat Sunat"),
        ("sholat sunnah", "solat sunat"),
        ("Puasa Sunnah", "Puasa Sunat"),
        ("puasa sunnah", "puasa sunat"),
        ("Ba'da Sholat", "Selepas Solat"),
        ("Sholat", "Solat"),
        ("sholat", "solat"),
        ("Shalat", "Solat"),
        ("shalat", "solat"),
        ("Dzuhur", "Zohor"),
        ("dzuhur", "zohor"),
        ("Ashar", "Asar"),
        ("ashar", "asar"),
        ("Isya", "Isyak"),
        ("isya", "isyak"),
        ("Dzikir", "Zikir"),
        ("dzikir", "zikir"),
        ("Shalawat", "Selawat"),
        ("shalawat", "selawat"),
        ("Sholawat", "Selawat"),
        ("sholawat", "selawat"),
        ("Ramadhan", "Ramadan"),
        ("Idul Fitri", "Aidilfitri"),
        ("Idul Adha", "Aidiladha"),
        ("Jum'at", "Jumaat"),
        ("Jumat", "Jumaat"),
        ("Senin", "Isnin"),
        ("Kamis", "Khamis"),
        ("Minggu", "Ahad"),
        ("Dzulqa'dah", "Zulkaedah"),
        ("Dzulhijjah", "Zulhijjah"),
        ("Pengaturan", "Tetapan"),
        ("pengaturan", "tetapan"),
        ("Jadwal", "Jadual"),
        ("jadwal", "jadual"),
        ("Otomatis", "Automatik"),
        ("otomatis", "automatik"),
        ("Pencarian", "Carian"),
        ("pencarian", "carian"),
        ("Tempat Sampah", "Tong Sampah"),
        ("tempat sampah", "tong sampah"),
        ("Dihapus", "Dipadam"),
        ("dihapus", "dipadam"),
        ("Hapus", "Padam"),
        ("hapus", "padam"),
        ("Bagikan", "Kongsi"),
        ("bagikan", "kongsi"),
        ("Geser ", "Leret "),
        ("Mulai ", "Mula "),
        ("Berikutnya", "Seterusnya"),
        ("berikutnya", "seterusnya")
    ]

    static func adaptIndonesianToMalay(_ id: String) -> String {
        if let exact = malayExactMap[id] { return exact }
        var out = id
        for (src, dst) in malayTermPairs where out.contains(src) {
            out = out.replacingOccurrences(of: src, with: dst)
        }
        return out
    }

    static func m(
        _ lang: AppLanguage,
        en: String,
        id: String,
        ms: String? = nil,
        nl: String = "",
        fr: String = "",
        de: String = "",
        zh: String = "",
        ja: String = ""
    ) -> String {
        switch lang {
        case .english: return en
        case .indonesian: return id
        case .malay: return ms ?? adaptIndonesianToMalay(id)
        }
    }

    static func back(_ l: AppLanguage) -> String {
        m(l, en: "Back", id: "Kembali", nl: "Terug", fr: "Retour", de: "Zurück", zh: "返回", ja: "戻る")
    }
    static func continueButton(_ l: AppLanguage) -> String {
        m(l, en: "Continue", id: "Lanjut", nl: "Verder", fr: "Continuer", de: "Weiter", zh: "继续", ja: "続ける")
    }
    static func editLabel(_ l: AppLanguage) -> String {
        m(l, en: "Edit", id: "Ubah", nl: "Bewerk", fr: "Modifier", de: "Bearbeiten", zh: "编辑", ja: "編集")
    }

    // Tabs
    static func tabRead(_ l: AppLanguage) -> String {
        m(l, en: "Home", id: "Beranda", nl: "Home", fr: "Accueil", de: "Start", zh: "首页", ja: "ホーム")
    }
    static func tabAgenda(_ l: AppLanguage) -> String {
        m(l, en: "Today", id: "Hari Ini", nl: "Vandaag", fr: "Aujourd’hui", de: "Heute", zh: "今日", ja: "今日")
    }
    static func tabSearch(_ l: AppLanguage) -> String {
        m(l, en: "Search", id: "Cari", nl: "Zoeken", fr: "Recherche", de: "Suche", zh: "搜索", ja: "検索")
    }
    static func tabSaved(_ l: AppLanguage) -> String {
        m(l, en: "Journal", id: "Jurnal", nl: "Dagboek", fr: "Journal", de: "Journal", zh: "札记", ja: "ジャーナル")
    }
    static func tabMe(_ l: AppLanguage) -> String {
        m(l, en: "Me", id: "Saya", nl: "Ik", fr: "Moi", de: "Ich", zh: "我的", ja: "マイ")
    }
    static func tabSettings(_ l: AppLanguage) -> String {
        m(l, en: "Settings", id: "Atur", nl: "Instellingen", fr: "Réglages", de: "Einstellungen", zh: "设置", ja: "設定")
    }

    // Start Page & Official Verbatim QS. 1:1 Basmalah Translations Across All 7 Languages!
    static func bismillahShortLabel(_ l: AppLanguage) -> String {
        m(
            l,
            en: "Bismillah",
            id: "Bismillah",
            nl: "Bismillah",
            fr: "Bismillah",
            de: "Bismillah",
            zh: "太斯米",
            ja: "ビスミッラー"
        )
    }

    static func startBismillahTranslated(_ l: AppLanguage) -> String {
        switch l {
        case .english:
            // Saheeh International (QS. 1:1)
            return "In the name of Allah, the Entirely Merciful, the Especially Merciful."
        case .indonesian:
            // Kementerian Agama Republik Indonesia (QS. 1:1)
            return "Dengan nama Allah Yang Maha Pengasih, Maha Penyayang."
        case .malay:
            // Tafsir Pimpinan Ar-Rahman — Abdullah Muhammad Basmeih (QS. 1:1)
            return "Dengan nama Allah, Yang Maha Pemurah, lagi Maha Mengasihani."
        }
    }

    static func slideToRead(_ l: AppLanguage) -> String {
        m(l, en: "Slide to Read", id: "Geser untuk Mulai", nl: "Schuif om te lezen", fr: "Glisser pour lire", de: "Zum Lesen streichen", zh: "滑动开始诵读", ja: "スライドして読む")
    }
    static func startSubtitle(_ l: AppLanguage) -> String {
        m(l, en: "Read. Reflect.", id: "Baca. Renungi.", nl: "Lees. Overpeins.", fr: "Lire. Méditer.", de: "Lesen. Nachsinnen.", zh: "诵读 · 沉思", ja: "読み、思索する。")
    }
    static func startPreviewVerse(_ l: AppLanguage) -> String {
        m(l, en: "Guide us to the straight path.", id: "Tunjukilah kami jalan yang lurus.", nl: "Leid ons op het rechte Pad.", fr: "Guide-nous dans le droit chemin.", de: "Leite uns den geraden Weg.", zh: "求你引领我们上正路。", ja: "わたしたちを正しい道に導き給え。")
    }
    static func startButton(_ l: AppLanguage) -> String {
        m(l, en: "Start Reading", id: "Mulai Membaca", nl: "Begin met lezen", fr: "Commencer la lecture", de: "Jetzt lesen", zh: "开始诵读", ja: "読書を始める")
    }
    static func chooseAtmosphere(_ l: AppLanguage) -> String {
        m(l, en: "Atmosphere", id: "Suasana", nl: "Sfeer", fr: "Atmosphère", de: "Atmosphäre", zh: "主题氛围", ja: "テーマ")
    }

    // Prayer Times
    static func prayerTimesTitle(_ l: AppLanguage) -> String {
        m(l, en: "Prayer Times", id: "Waktu Sholat", nl: "Gebedstijden", fr: "Heures de prière", de: "Gebetszeiten", zh: "礼拜时间", ja: "礼拝時間")
    }
    static func fastingPageTitle(_ l: AppLanguage) -> String {
        m(l, en: "Fasting", id: "Puasa", nl: "Vasten", fr: "Jeûne", de: "Fasten", zh: "斋戒", ja: "断食")
    }
    static func nextPrayerLabel(_ l: AppLanguage) -> String {
        m(l, en: "Next Prayer", id: "Sholat Berikutnya", nl: "Volgend gebed", fr: "Prochaine prière", de: "Nächstes Gebet", zh: "下一礼拜", ja: "次の礼拝")
    }
    static func prayerLeft(_ l: AppLanguage) -> String {
        m(l, en: "left", id: "lagi", nl: "resterend", fr: "restant", de: "übrig", zh: "剩余", ja: "残り")
    }
    static func prayerZoneAuto(_ l: AppLanguage) -> String {
        m(l, en: "Auto · Device Time Zone", id: "Otomatis · Zona Waktu", nl: "Auto · Tijdzone", fr: "Auto · Fuseau horaire", de: "Auto · Zeitzone", zh: "自动 · 设备时区", ja: "自動 · タイムゾーン")
    }
    static func prayerCityLabel(_ l: AppLanguage) -> String {
        m(l, en: "Location", id: "Lokasi", nl: "Locatie", fr: "Lieu", de: "Standort", zh: "位置", ja: "現在地")
    }
    static func prayerMethodNote(_ l: AppLanguage, _ name: String) -> String {
        m(l, en: "Calculated offline · \(name)", id: "Dihitung offline · \(name)", nl: "Offline berekend · \(name)", fr: "Calcul hors ligne · \(name)", de: "Offline berechnet · \(name)", zh: "离线计算 · \(name)", ja: "オフライン計算 · \(name)")
    }
    static func prayerTodayLabel(_ l: AppLanguage) -> String {
        m(l, en: "Today's Schedule", id: "Jadwal Hari Ini", nl: "Schema van vandaag", fr: "Horaires du jour", de: "Heutiger Zeitplan", zh: "今日时刻", ja: "本日の礼拝時刻")
    }
    static func prayerUpNext(_ l: AppLanguage) -> String {
        m(l, en: "Up Next", id: "Berikutnya", nl: "Volgende", fr: "Suivant", de: "Als Nächstes", zh: "即将到来", ja: "次")
    }
    static func prayerPassed(_ l: AppLanguage) -> String {
        m(l, en: "Passed", id: "Lewat", nl: "Verstreken", fr: "Passé", de: "Vorbei", zh: "已过", ja: "終了")
    }
    static func translationLabel(_ l: AppLanguage) -> String {
        m(l, en: "Translation", id: "Terjemahan", nl: "Vertaling", fr: "Traduction", de: "Übersetzung", zh: "译文", ja: "翻訳")
    }
    static func mushafTranslationEmpty(_ l: AppLanguage) -> String {
        m(l, en: "No verses found for this surah.", id: "Tidak ada ayat untuk surah ini.", nl: "Geen verzen gevonden.", fr: "Aucun verset trouvé.", de: "Keine Verse gefunden.", zh: "未找到经文。", ja: "節が見つかりません。")
    }

    // Home
    static func startReading(_ l: AppLanguage) -> String { startButton(l) }
    static func lastRead(_ l: AppLanguage) -> String {
        m(l, en: "Last Read", id: "Terakhir Dibaca", nl: "Laatst gelezen", fr: "Dernière lecture", de: "Zuletzt gelesen", zh: "上次阅读", ja: "前回の続き")
    }
    static func continueLabel(_ l: AppLanguage) -> String {
        m(l, en: "Continue", id: "Lanjutkan", nl: "Verder", fr: "Continuer", de: "Weiter", zh: "继续", ja: "続ける")
    }
    static func openLabel(_ l: AppLanguage) -> String {
        m(l, en: "Open", id: "Buka", nl: "Open", fr: "Ouvrir", de: "Öffnen", zh: "打开", ja: "開く")
    }
    static func today(_ l: AppLanguage) -> String {
        m(l, en: "Today", id: "Hari Ini", nl: "Vandaag", fr: "Aujourd’hui", de: "Heute", zh: "今天", ja: "今日")
    }
    static func streak(_ l: AppLanguage) -> String {
        m(l, en: "Streak", id: "Beruntun", nl: "Reeks", fr: "Série", de: "Serie", zh: "连续", ja: "連続")
    }
    static func khatam(_ l: AppLanguage) -> String { "Khatam" }
    static func bookmarks(_ l: AppLanguage) -> String {
        m(l, en: "Saved", id: "Simpan", nl: "Opgeslagen", fr: "Enregistré", de: "Gespeichert", zh: "已存", ja: "保存済み")
    }
    static func pagesUnit(_ l: AppLanguage) -> String {
        m(l, en: "pg", id: "hal", nl: "p.", fr: "p.", de: "S.", zh: "页", ja: "頁")
    }
    static func pagesFull(_ l: AppLanguage) -> String {
        m(l, en: "pages", id: "halaman", nl: "pagina’s", fr: "pages", de: "Seiten", zh: "页", ja: "ページ")
    }
    static func daysUnit(_ l: AppLanguage) -> String {
        m(l, en: "d", id: "hr", nl: "d", fr: "j", de: "T", zh: "天", ja: "日")
    }
    static func verse(_ l: AppLanguage) -> String {
        m(l, en: "Verse", id: "Ayat", nl: "Vers", fr: "Verset", de: "Vers", zh: "节", ja: "節")
    }
    static func verses(_ l: AppLanguage) -> String {
        m(l, en: "verses", id: "ayat", nl: "verzen", fr: "versets", de: "Verse", zh: "节", ja: "節")
    }
    static func versesLabel(_ l: AppLanguage) -> String {
        m(l, en: "Verses", id: "Ayat", nl: "Verzen", fr: "Versets", de: "Verse", zh: "经节", ja: "節")
    }
    static func page(_ l: AppLanguage) -> String {
        m(l, en: "Page", id: "Halaman", nl: "Pagina", fr: "Page", de: "Seite", zh: "页", ja: "ページ")
    }
    static func pageShort(_ l: AppLanguage) -> String {
        m(l, en: "p.", id: "hal", nl: "p.", fr: "p.", de: "S.", zh: "页", ja: "P.")
    }
    static func playRecitation(_ l: AppLanguage) -> String {
        m(l, en: "Play Recitation", id: "Putar Murattal", nl: "Recitatie afspelen", fr: "Écouter la récitation", de: "Rezitation abspielen", zh: "播放诵读", ja: "朗誦を再生")
    }
    static func backLabel(_ l: AppLanguage) -> String {
        m(l, en: "Back", id: "Kembali", nl: "Terug", fr: "Retour", de: "Zurück", zh: "返回", ja: "戻る")
    }

    // Reader
    static func sajdah(_ l: AppLanguage) -> String {
        m(l, en: "Sajdah", id: "Sajdah", nl: "Sajdah", fr: "Prosternation", de: "Sadschda", zh: "叩头处", ja: "サジュダ")
    }
    static func sajdahObligatory(_ l: AppLanguage) -> String {
        m(l, en: "Obligatory Sajdah", id: "Sajdah Wajib", nl: "Verplichte Sajdah", fr: "Prosternation obligatoire", de: "Pflicht-Sadschda", zh: "瓦直卜叩头", ja: "義務のサジュダ")
    }
    static func lastMarker(_ l: AppLanguage) -> String { lastRead(l) }
    static func modeMushafToast(_ l: AppLanguage) -> String {
        m(l, en: "Mushaf Page Mode", id: "Mode Mushaf Halaman", nl: "Mushaf-paginaweergave", fr: "Mode page Mushaf", de: "Mushaf-Seitenansicht", zh: "经页模式", ja: "ムスハフ頁モード")
    }
    static func modeVerseToast(_ l: AppLanguage) -> String {
        m(l, en: "Verse List Mode", id: "Mode Per Ayat", nl: "Vers-voor-versweergave", fr: "Mode par verset", de: "Vers-für-Vers-Ansicht", zh: "逐节模式", ja: "節リストモード")
    }
    static func modeTranslationToast(_ l: AppLanguage) -> String {
        m(l, en: "Full Translation Mode", id: "Mode Full Terjemahan", nl: "Volledige vertaling", fr: "Mode traduction seule", de: "Nur Übersetzung", zh: "纯译文模式", ja: "翻訳のみモード")
    }
    static func showArabic(_ l: AppLanguage) -> String {
        m(l, en: "Arabic Script", id: "Teks Arab", nl: "Arabisch schrift", fr: "Texte arabe", de: "Arabische Schrift", zh: "阿拉伯语原文", ja: "アラビア語本文")
    }
    static func showArabicSub(_ l: AppLanguage) -> String {
        m(l, en: "Turn off to read pure translation only", id: "Matikan untuk baca full terjemahan saja", nl: "Schakel uit om alleen de vertaling te lezen", fr: "Désactiver pour lire uniquement la traduction", de: "Ausschalten, um nur die Übersetzung zu lesen", zh: "关闭后仅阅读纯译文", ja: "オフにすると翻訳のみ表示します")
    }
    static func showWordByWord(_ l: AppLanguage) -> String {
        m(l, en: "Word-by-Word", id: "Terjemahan Perkata", nl: "Woord voor woord", fr: "Mot à mot", de: "Wort für Wort", zh: "逐词释义", ja: "単語ごとの意味")
    }
    static func showWordByWordSub(_ l: AppLanguage) -> String {
        m(l, en: "Show meaning underneath each Arabic word", id: "Tampilkan arti di bawah setiap kata Arab", nl: "Toon betekenis onder elk Arabisch woord", fr: "Afficher le sens sous chaque mot arabe", de: "Bedeutung unter jedem arabischen Wort anzeigen", zh: "在每个阿拉伯语单词下显示释义", ja: "各アラビア語単語の下に意味を表示")
    }

    // Search
    static func searchTitle(_ l: AppLanguage) -> String { tabSearch(l) }
    static func smartSearchAndJumpTitle(_ l: AppLanguage) -> String {
        m(l, en: "Search", id: "Cari", nl: "Zoek", fr: "Recherche", de: "Suche", zh: "搜索", ja: "検索")
    }
    static func searchPlaceholder(_ l: AppLanguage) -> String {
        m(l, en: "Search verse, Surah, or 2:255", id: "Cari ayat, Surah, atau 2:255", nl: "Zoek vers, soera of 2:255", fr: "Chercher verset, sourate ou 2:255", de: "Vers, Sure oder 2:255 suchen", zh: "搜索经文、章名或 2:255", ja: "節・章名・2:255 を検索")
    }
    static func scopeAll(_ l: AppLanguage) -> String {
        m(l, en: "All", id: "Semua", nl: "Alles", fr: "Tout", de: "Alle", zh: "全部", ja: "すべて")
    }
    static func scopeSurah(_ l: AppLanguage) -> String {
        m(l, en: "Surah", id: "Surah", nl: "Soera", fr: "Sourate", de: "Sure", zh: "章", ja: "章")
    }
    static func scopeVerses(_ l: AppLanguage) -> String { versesLabel(l) }
    static func recentSearches(_ l: AppLanguage) -> String {
        m(l, en: "Recent Searches", id: "Pencarian Terakhir", nl: "Recente zoekopdrachten", fr: "Recherches récentes", de: "Letzte Suchanfragen", zh: "最近搜索", ja: "最近の検索")
    }
    static func quickRefTitle(_ l: AppLanguage) -> String {
        m(l, en: "Jump by Reference", id: "Lompat ke Ayat", nl: "Spring naar vers", fr: "Aller au verset", de: "Zu Vers springen", zh: "按章节跳转", ja: "章・節へ移動")
    }
    static func quickRefSub(_ l: AppLanguage) -> String {
        m(l, en: "Type 2:255 or 18:10 to open directly", id: "Ketik 2:255 atau 18:10 untuk langsung buka", nl: "Typ 2:255 of 18:10 om direct te openen", fr: "Tapez 2:255 ou 18:10 pour ouvrir directement", de: "2:255 oder 18:10 eingeben zum direkten Öffnen", zh: "输入 2:255 或 18:10 直接打开", ja: "2:255 や 18:10 を入力して直接開く")
    }
    static func searchingLabel(_ l: AppLanguage) -> String {
        m(l, en: "Searching", id: "Mencari", nl: "Zoeken", fr: "Recherche", de: "Suche läuft", zh: "搜索中", ja: "検索中")
    }
    static func cancelLabelShort(_ l: AppLanguage) -> String {
        m(l, en: "Cancel", id: "Batal", nl: "Annuleer", fr: "Annuler", de: "Abbrechen", zh: "取消", ja: "キャンセル")
    }
    static func frequentlyRead(_ l: AppLanguage) -> String {
        m(l, en: "Frequently Read", id: "Sering Dibaca", nl: "Vaak gelezen", fr: "Lus fréquemment", de: "Häufig gelesen", zh: "常读章节", ja: "よく読まれる章節")
    }
    static func searchByTopic(_ l: AppLanguage) -> String {
        m(l, en: "Explore Topics", id: "Cari Berdasarkan Tema", nl: "Zoek op thema", fr: "Explorer par thème", de: "Nach Themen suchen", zh: "按主题探索", ja: "テーマで探す")
    }
    static func topicSuggestions(_ l: AppLanguage) -> [String] {
        switch l {
        case .english: return ["patience", "mercy", "light", "gratitude", "prayer", "forgiveness"]
        case .indonesian: return ["sabar", "syukur", "doa", "ampunan", "rezeki", "cahaya"]
        case .malay: return ["sabar", "syukur", "doa", "keampunan", "rezeki", "cahaya"]
        }
    }
    static func matchArabic(_ l: AppLanguage) -> String {
        m(l, en: "Arabic", id: "Arab", nl: "Arabisch", fr: "Arabe", de: "Arabisch", zh: "阿文", ja: "アラビア語")
    }
    static func matchTranslation(_ l: AppLanguage) -> String { translationLabel(l) }
    static func matchTranslit(_ l: AppLanguage) -> String { "Latin" }
    static func matchSurah(_ l: AppLanguage) -> String { scopeSurah(l) }
    static func noResults(_ l: AppLanguage, _ q: String) -> String {
        m(l, en: "No results for “\(q)”", id: "Tidak ada hasil untuk “\(q)”", nl: "Geen resultaten voor “\(q)”", fr: "Aucun résultat pour « \(q) »", de: "Keine Ergebnisse für „\(q)“", zh: "未找到“\(q)”的结果", ja: "「\(q)」の結果はありません")
    }
    static func noResultsHint(_ l: AppLanguage) -> String {
        m(l, en: "Try another keyword, Arabic phrase, or reference like 2:255.", id: "Coba kata kunci lain, teks Arab, atau format seperti 2:255.", nl: "Probeer een ander trefwoord, Arabische tekst of 2:255.", fr: "Essayez un autre mot-clé, de l’arabe ou 2:255.", de: "Versuche ein anderes Stichwort, Arabisch oder 2:255.", zh: "请尝试其他关键词、阿拉伯语或如 2:255 的格式。", ja: "別のキーワード、アラビア語、または 2:255 をお試しください。")
    }

    // Journal, Bookmarks & Highlights
    static func savedTitle(_ l: AppLanguage) -> String { tabSaved(l) }
    static func filterJournal(_ l: AppLanguage) -> String { tabSaved(l) }
    static func filterAll(_ l: AppLanguage) -> String {
        m(l, en: "Highlights", id: "Sorotan", nl: "Markeringen", fr: "Surlignages", de: "Markierungen", zh: "高亮", ja: "ハイライト")
    }
    static func filterHighlights(_ l: AppLanguage) -> String { filterAll(l) }
    static func filterNotes(_ l: AppLanguage) -> String {
        m(l, en: "Verse Notes", id: "Catatan Ayat", nl: "Versnotities", fr: "Notes de versets", de: "Versnotizen", zh: "经文笔记", ja: "節ノート")
    }
    static func filterRecent(_ l: AppLanguage) -> String {
        m(l, en: "Recent", id: "Riwayat", nl: "Recent", fr: "Récent", de: "Verlauf", zh: "最近", ja: "履歴")
    }
    static func newNoteTitle(_ l: AppLanguage) -> String {
        m(l, en: "New Entry", id: "Entri Baru", nl: "Nieuwe notitie", fr: "Nouvelle note", de: "Neuer Eintrag", zh: "新建札记", ja: "新規ノート")
    }
    static func editNoteTitle(_ l: AppLanguage) -> String {
        m(l, en: "Edit Entry", id: "Ubah Entri", nl: "Notitie bewerken", fr: "Modifier la note", de: "Eintrag bearbeiten", zh: "编辑札记", ja: "ノートを編集")
    }
    static func noteTitlePlaceholder(_ l: AppLanguage) -> String {
        m(l, en: "Title", id: "Judul", nl: "Titel", fr: "Titre", de: "Titel", zh: "标题", ja: "タイトル")
    }
    static func noteBodyPlaceholder(_ l: AppLanguage) -> String {
        m(l, en: "Start writing", id: "Mulai menulis", nl: "Begin met schrijven", fr: "Commencer à écrire", de: "Schreiben beginnen", zh: "开始记录感悟", ja: "ここに入力")
    }
    static func searchNotesPlaceholder(_ l: AppLanguage) -> String {
        m(l, en: "Search journal", id: "Cari jurnal", nl: "Zoek in dagboek", fr: "Rechercher dans le journal", de: "Journal durchsuchen", zh: "搜索札记", ja: "ジャーナルを検索")
    }
    static func pinnedLabel(_ l: AppLanguage) -> String {
        m(l, en: "Pinned", id: "Disematkan", nl: "Vastgezet", fr: "Épinglé", de: "Angepinnt", zh: "已置顶", ja: "ピン留め")
    }
    static func allNotesLabel(_ l: AppLanguage) -> String {
        m(l, en: "Timeline", id: "Linimasa", nl: "Tijdlijn", fr: "Chronologie", de: "Zeitachse", zh: "时间线", ja: "タイムライン")
    }
    static func pinLabel(_ l: AppLanguage) -> String {
        m(l, en: "Pin", id: "Sematkan", nl: "Vastzetten", fr: "Épingler", de: "Anpinnen", zh: "置顶", ja: "ピン留め")
    }
    static func unpinLabel(_ l: AppLanguage) -> String {
        m(l, en: "Unpin", id: "Lepas Semat", nl: "Losmaken", fr: "Désépingler", de: "Lösen", zh: "取消置顶", ja: "ピン解除")
    }
    static func deleteLabel(_ l: AppLanguage) -> String {
        m(l, en: "Delete", id: "Hapus", nl: "Verwijder", fr: "Supprimer", de: "Löschen", zh: "删除", ja: "削除")
    }
    static func quoteVerseLabel(_ l: AppLanguage) -> String {
        m(l, en: "Quote", id: "Kutip", nl: "Citeer", fr: "Citer", de: "Zitieren", zh: "引用", ja: "引用")
    }
    static func addPhotoLabel(_ l: AppLanguage) -> String {
        m(l, en: "Photo", id: "Foto", nl: "Foto", fr: "Photo", de: "Foto", zh: "照片", ja: "写真")
    }
    static func formatLabel(_ l: AppLanguage) -> String {
        m(l, en: "Format", id: "Format", nl: "Opmaak", fr: "Format", de: "Format", zh: "格式", ja: "書式")
    }
    static func checklistLabel(_ l: AppLanguage) -> String {
        m(l, en: "To-Do", id: "Daftar", nl: "Taken", fr: "Tâches", de: "Liste", zh: "待办", ja: "チェック")
    }
    static func addTodoItem(_ l: AppLanguage) -> String {
        m(l, en: "Add item", id: "Tambah baris", nl: "Item toevoegen", fr: "Ajouter un élément", de: "Eintrag hinzufügen", zh: "添加项目", ja: "項目を追加")
    }
    static func todoPlaceholder(_ l: AppLanguage) -> String {
        m(l, en: "Task", id: "Tugas", nl: "Taak", fr: "Tâche", de: "Aufgabe", zh: "事项", ja: "タスク")
    }
    static func photoCaptionPlaceholder(_ l: AppLanguage) -> String {
        m(l, en: "Caption", id: "Keterangan", nl: "Bijschrift", fr: "Légende", de: "Beschriftung", zh: "说明", ja: "キャプション")
    }
    static func nextSurahLabel(_ l: AppLanguage) -> String {
        m(l, en: "Next", id: "Berikutnya", nl: "Volgende", fr: "Suivante", de: "Nächste", zh: "下一章", ja: "次へ")
    }
    static func prevSurahLabel(_ l: AppLanguage) -> String {
        m(l, en: "Previous", id: "Sebelumnya", nl: "Vorige", fr: "Précédente", de: "Vorherige", zh: "上一章", ja: "前へ")
    }
    static func quickJumpHint(_ l: AppLanguage) -> String {
        m(l, en: "Surah, Juz, or 2:255", id: "Surah, Juz, atau 2:255", nl: "Soera, Juz of 2:255", fr: "Sourate, Juz ou 2:255", de: "Sure, Juz oder 2:255", zh: "章、卷或 2:255", ja: "章・ジュズ・2:255")
    }
    static func openSurahLabel(_ l: AppLanguage) -> String { openLabel(l) }
    static func bookmarkedSectionLabel(_ l: AppLanguage) -> String {
        m(l, en: "Bookmarked", id: "Ditandai", nl: "Bladwijzers", fr: "Signets", de: "Lesezeichen", zh: "书签", ja: "ブックマーク")
    }
    static func quotedVersesLabel(_ l: AppLanguage) -> String {
        m(l, en: "Quoted Verses", id: "Ayat Dikutip", nl: "Geciteerde verzen", fr: "Versets cités", de: "Zitierte Verse", zh: "引用经文", ja: "引用した節")
    }
    static func pickVerseTitle(_ l: AppLanguage) -> String {
        m(l, en: "Pick a Verse", id: "Pilih Ayat", nl: "Kies een vers", fr: "Choisir un verset", de: "Vers auswählen", zh: "选择经文", ja: "節を選択")
    }
    static func quoteInNotes(_ l: AppLanguage) -> String {
        m(l, en: "Quote in Journal", id: "Kutip ke Jurnal", nl: "Citeer in dagboek", fr: "Citer dans le journal", de: "Im Journal zitieren", zh: "引用至札记", ja: "ジャーナルに引用")
    }
    static func quoteInNotesSub(_ l: AppLanguage) -> String {
        m(l, en: "Start a journal entry with this verse", id: "Buat entri jurnal dari ayat ini", nl: "Start een dagboeknotitie met dit vers", fr: "Créer une note avec ce verset", de: "Journaleintrag mit diesem Vers starten", zh: "以此经文创建新札记", ja: "この節を引用してノートを作成")
    }
    static func noteSavedAnim(_ l: AppLanguage) -> String {
        m(l, en: "Saved", id: "Tersimpan", nl: "Opgeslagen", fr: "Enregistré", de: "Gespeichert", zh: "已保存", ja: "保存しました")
    }
    static func doneLabel(_ l: AppLanguage) -> String {
        m(l, en: "Done", id: "Selesai", nl: "Gereed", fr: "Terminé", de: "Fertig", zh: "完成", ja: "完了")
    }
    static func emptyJournal(_ l: AppLanguage) -> String {
        m(l, en: "No journal entries yet", id: "Belum ada jurnal", nl: "Nog geen dagboeknotities", fr: "Aucune note pour l’instant", de: "Noch keine Journaleinträge", zh: "暂无札记", ja: "ノートはまだありません")
    }
    static func emptyJournalHint(_ l: AppLanguage) -> String {
        m(l, en: "Tap the compose button to begin a reflection or quote any Quran verse.", id: "Ketuk tombol tulis untuk mulai menulis tadabbur atau mengutip ayat Al-Qur'an.", nl: "Tik op de schrijfknop om een overpeinzing te starten of een vers te citeren.", fr: "Touchez le bouton d’écriture pour noter une réflexion ou citer un verset.", de: "Tippe auf Schreiben, um eine Reflexion zu beginnen oder einen Vers zu zitieren.", zh: "轻点撰写按钮开始记录感悟或引用古兰经经文。", ja: "作成ボタンをタップして思索を記すか、クルアーンの節を引用できます。")
    }
    static func shareStoryIG(_ l: AppLanguage) -> String {
        m(l, en: "Share to Instagram Story", id: "Bagikan ke Story IG", nl: "Deel naar Instagram Story", fr: "Partager en Story Instagram", de: "In Instagram-Story teilen", zh: "分享到 Instagram 快拍", ja: "Instagramストーリーズで共有")
    }
    static func shareStoryIGSub(_ l: AppLanguage) -> String {
        m(l, en: "9:16 story template", id: "Template vertikal 9:16", nl: "9:16 story-sjabloon", fr: "Modèle vertical 9:16", de: "9:16-Story-Vorlage", zh: "9:16 极简竖版卡片", ja: "9:16 ストーリーズカード")
    }
    static func storyReadyToast(_ l: AppLanguage) -> String {
        m(l, en: "Story image ready", id: "Gambar story siap dibagikan", nl: "Story-afbeelding gereed", fr: "Image Story prête", de: "Story-Bild bereit", zh: "快拍卡片已就绪", ja: "ストーリーズ画像を準備しました")
    }
    static func secPrayerReminder(_ l: AppLanguage) -> String {
        m(l, en: "Prayer Reminders", id: "Pengingat Sholat", nl: "Gebedsherinneringen", fr: "Rappels de prière", de: "Gebetserinnerungen", zh: "礼拜提醒", ja: "礼拝リマインダー")
    }
    static func prayerAlertToggle(_ l: AppLanguage) -> String {
        m(l, en: "Soft Chime Alerts", id: "Notifikasi Nada Lembut", nl: "Zachte meldingsklank", fr: "Alertes carillon doux", de: "Sanfte Gebetsklänge", zh: "轻柔提示音通知", ja: "やさしいチャイム通知")
    }
    static func prayerAlertSub(_ l: AppLanguage) -> String {
        m(l, en: "Gentle notification chime when prayer begins", id: "Notifikasi lembut saat waktu sholat masuk", nl: "Zachte melding wanneer het gebed begint", fr: "Notification douce à l’heure de la prière", de: "Sanfte Mitteilung zu Beginn der Gebetszeit", zh: "礼拜时间到达时发送轻柔通知", ja: "礼拝時刻に穏やかな通知音でお知らせ")
    }
    static func alertToneLabel(_ l: AppLanguage) -> String {
        m(l, en: "Notification Tone", id: "Nada Notifikasi", nl: "Meldingstoon", fr: "Son de notification", de: "Hinweiston", zh: "提示音", ja: "通知音")
    }
    static func notifDeniedToast(_ l: AppLanguage) -> String {
        m(l, en: "Enable notifications in iPhone Settings", id: "Aktifkan izin notifikasi di Pengaturan iPhone", nl: "Schakel meldingen in via Instellingen", fr: "Activez les notifications dans Réglages", de: "Mitteilungen in den iPhone-Einstellungen aktivieren", zh: "请在 iPhone 设置中开启通知权限", ja: "iPhoneの「設定」で通知を許可してください")
    }
    static func recentHistory(_ l: AppLanguage) -> String {
        m(l, en: "Reading History", id: "Riwayat Bacaan", nl: "Leesgeschiedenis", fr: "Historique de lecture", de: "Leseverlauf", zh: "阅读历史", ja: "読書履歴")
    }
    static func savedVerses(_ l: AppLanguage) -> String {
        m(l, en: "Saved Verses", id: "Ayat Tersimpan", nl: "Opgeslagen verzen", fr: "Versets enregistrés", de: "Gespeicherte Verse", zh: "已藏经文", ja: "保存した節")
    }
    static func highlightedVerses(_ l: AppLanguage) -> String {
        m(l, en: "Highlighted Verses", id: "Ayat Disorot", nl: "Gemarkeerde verzen", fr: "Versets surlignés", de: "Markierte Verse", zh: "高亮经文", ja: "ハイライトした節")
    }
    static func reflectionNotes(_ l: AppLanguage) -> String {
        m(l, en: "Reflection Notes", id: "Catatan Tadabbur", nl: "Reflectienotities", fr: "Notes de méditation", de: "Reflexionsnotizen", zh: "感悟笔记", ja: "思索ノート")
    }
    static func emptyNotes(_ l: AppLanguage) -> String {
        m(l, en: "No notes yet", id: "Belum ada catatan", nl: "Nog geen notities", fr: "Aucune note", de: "Noch keine Notizen", zh: "暂无笔记", ja: "ノートはありません")
    }
    static func emptyHighlights(_ l: AppLanguage) -> String {
        m(l, en: "No highlights yet", id: "Belum ada sorotan", nl: "Nog geen markeringen", fr: "Aucun surlignage", de: "Noch keine Markierungen", zh: "暂无高亮", ja: "ハイライトはありません")
    }
    static func emptyMarks(_ l: AppLanguage) -> String {
        m(l, en: "Nothing saved yet", id: "Belum ada yang disimpan", nl: "Nog niets opgeslagen", fr: "Rien d’enregistré", de: "Noch nichts gespeichert", zh: "暂无收藏", ja: "保存項目はありません")
    }
    static func emptyBookmarksHint(_ l: AppLanguage) -> String {
        m(l, en: "Tap any verse while reading to bookmark, highlight, or write a reflection note.", id: "Ketuk ayat saat membaca untuk menandai, menyorot, atau menulis catatan.", nl: "Selecteer tekst of tik op een vers om te markeren of een notitie te schrijven.", fr: "Touchez un verset pendant la lecture pour marquer, surligner ou annoter.", de: "Tippe beim Lesen auf einen Vers, um ihn zu speichern, zu markieren oder zu kommentieren.", zh: "诵读时轻点或选中经文即可添加书签、高亮或笔记。", ja: "読書中に節をタップまたは選択してブックマーク・ハイライト・メモを追加できます。")
    }
    static func highlightLabel(_ l: AppLanguage) -> String {
        m(l, en: "Highlight Color", id: "Warna Sorotan", nl: "Markeerkleur", fr: "Couleur de surlignage", de: "Markierfarbe", zh: "高亮颜色", ja: "ハイライト色")
    }
    static func tagsLabel(_ l: AppLanguage) -> String {
        m(l, en: "Tags", id: "Tag", nl: "Tags", fr: "Étiquettes", de: "Tags", zh: "标签", ja: "タグ")
    }
    static func notePlaceholder(_ l: AppLanguage) -> String {
        m(l, en: "Add a note", id: "Tulis catatan", nl: "Voeg een notitie toe", fr: "Ajouter une note", de: "Notiz hinzufügen", zh: "添加笔记", ja: "メモを追加")
    }

    // Ayah Drawer Tabs & Tafsir
    static func tabActions(_ l: AppLanguage) -> String {
        m(l, en: "Actions", id: "Aksi", nl: "Acties", fr: "Actions", de: "Aktionen", zh: "操作", ja: "アクション")
    }
    static func openVerse(_ l: AppLanguage) -> String {
        m(l, en: "Open Verse", id: "Buka Ayat", nl: "Open vers", fr: "Ouvrir le verset", de: "Vers öffnen", zh: "打开经文", ja: "節を開く")
    }
    static func tabTafsir(_ l: AppLanguage) -> String { "Tafsir" }
    static func tabNote(_ l: AppLanguage) -> String {
        m(l, en: "Note", id: "Catatan", nl: "Notitie", fr: "Note", de: "Notiz", zh: "笔记", ja: "メモ")
    }
    static func tafsirTitle(_ l: AppLanguage) -> String { "Tafsir" }
    static func tafsirEditionLabel(_ l: AppLanguage) -> String {
        m(l, en: "Commentary", id: "Sumber Tafsir", nl: "Tafsir-editie", fr: "Commentaire", de: "Tafsir-Quelle", zh: "经注版本", ja: "タフスィール出典")
    }
    static func defaultTafsirLabel(_ l: AppLanguage) -> String {
        m(l, en: "Default Tafsir", id: "Tafsir Utama", nl: "Standaard Tafsir", fr: "Tafsir par défaut", de: "Standard-Tafsir", zh: "默认经注", ja: "標準タフスィール")
    }
    static func tafsirLoading(_ l: AppLanguage) -> String {
        m(l, en: "Loading tafsir", id: "Memuat tafsir", nl: "Tafsir laden", fr: "Chargement du tafsir", de: "Tafsir wird geladen", zh: "正在加载经注", ja: "タフスィールを読み込み中")
    }
    static func tafsirOfflineTitle(_ l: AppLanguage) -> String {
        m(l, en: "Tafsir not downloaded yet", id: "Tafsir belum terunduh", nl: "Tafsir nog niet gedownload", fr: "Tafsir non téléchargé", de: "Tafsir noch nicht geladen", zh: "尚未缓存该经注", ja: "タフスィール未取得")
    }
    static func tafsirOfflineHint(_ l: AppLanguage) -> String {
        m(l, en: "Connect once to cache this commentary permanently for offline reading.", id: "Hubungkan internet sekali untuk menyimpan tafsir ini secara offline.", nl: "Verbind eenmaal met internet om deze tafsir offline op te slaan.", fr: "Connectez-vous une fois pour enregistrer ce commentaire hors ligne.", de: "Einmal verbinden, um diesen Kommentar dauerhaft offline zu speichern.", zh: "联网一次即可永久离线保存该经注。", ja: "一度オンラインで開くとオフライン用に保存されます。")
    }
    static func tafsirRetry(_ l: AppLanguage) -> String {
        m(l, en: "Try Again", id: "Coba Lagi", nl: "Opnieuw", fr: "Réessayer", de: "Erneut versuchen", zh: "重试", ja: "再試行")
    }
    static func tafsirCopy(_ l: AppLanguage) -> String {
        m(l, en: "Copy Tafsir", id: "Salin Tafsir", nl: "Kopieer Tafsir", fr: "Copier le tafsir", de: "Tafsir kopieren", zh: "复制经注", ja: "タフスィールをコピー")
    }
    static func tafsirCopiedToast(_ l: AppLanguage) -> String {
        m(l, en: "Tafsir copied", id: "Tafsir disalin", nl: "Tafsir gekopieerd", fr: "Tafsir copié", de: "Tafsir kopiert", zh: "已复制经注", ja: "コピーしました")
    }
    static func tafsirQuoteToJournal(_ l: AppLanguage) -> String {
        m(l, en: "Journal Reflection", id: "Catat Tadabbur", nl: "In dagboek noteren", fr: "Noter dans le journal", de: "Im Journal festhalten", zh: "记入札记", ja: "ジャーナルに記録")
    }
    static func openFullTafsir(_ l: AppLanguage) -> String {
        m(l, en: "Full Reader", id: "Baca Penuh", nl: "Volledig lezen", fr: "Lecture complète", de: "Vollansicht", zh: "全屏阅读", ja: "全文表示")
    }

    // Settings
    static func settingsTitle(_ l: AppLanguage) -> String {
        m(l, en: "Settings", id: "Pengaturan", nl: "Instellingen", fr: "Réglages", de: "Einstellungen", zh: "设置", ja: "設定")
    }
    static func secPrayer(_ l: AppLanguage) -> String { prayerTimesTitle(l) }
    static func firstNamePlaceholder(_ l: AppLanguage) -> String {
        m(l, en: "First name", id: "Nama depan", nl: "Voornaam", fr: "Prénom", de: "Vorname", zh: "名字", ja: "名")
    }
    static func lastNamePlaceholder(_ l: AppLanguage) -> String {
        m(l, en: "Last name", id: "Nama belakang", nl: "Achternaam", fr: "Nom", de: "Nachname", zh: "姓氏", ja: "姓")
    }
    static func secAppearance(_ l: AppLanguage) -> String {
        m(l, en: "Appearance & Theme", id: "Tampilan & Tema", nl: "Weergave & thema", fr: "Apparence & thème", de: "Darstellung & Thema", zh: "外观与主题", ja: "外観とテーマ")
    }
    static func appearanceModeLabel(_ l: AppLanguage) -> String {
        m(l, en: "Mode", id: "Mode", nl: "Modus", fr: "Mode", de: "Modus", zh: "模式", ja: "モード")
    }
    static func secLanguage(_ l: AppLanguage) -> String {
        m(l, en: "Language", id: "Bahasa", nl: "Taal", fr: "Langue", de: "Sprache", zh: "语言", ja: "言語")
    }
    static func languageSubtitle(_ l: AppLanguage) -> String {
        m(
            l,
            en: "Interface & \(l.officialEditionName) translation",
            id: "Antarmuka & terjemahan \(l.officialEditionName)",
            nl: "Interface & vertaling (\(l.officialEditionName))",
            fr: "Interface & traduction (\(l.officialEditionName))",
            de: "Oberfläche & Übersetzung (\(l.officialEditionName))",
            zh: "界面与古兰经译本（\(l.officialEditionName)）",
            ja: "表示言語とクルアーン翻訳（\(l.officialEditionName)）"
        )
    }
    static func secTypography(_ l: AppLanguage) -> String {
        m(l, en: "Typography & Reading", id: "Tipografi & Bacaan", nl: "Typografie & lezen", fr: "Typographie & lecture", de: "Typografie & Lesen", zh: "排版与阅读", ja: "文字と読書設定")
    }
    static func arabicSize(_ l: AppLanguage) -> String {
        m(l, en: "Arabic Size", id: "Ukuran Huruf Arab", nl: "Arabische lettergrootte", fr: "Taille de l’arabe", de: "Arabische Schriftgröße", zh: "阿拉伯语字号", ja: "アラビア語サイズ")
    }
    static func arabicSpacing(_ l: AppLanguage) -> String {
        m(l, en: "Arabic Line Spacing", id: "Jarak Baris Arab", nl: "Regelafstand Arabisch", fr: "Interligne arabe", de: "Zeilenabstand Arabisch", zh: "阿拉伯语行距", ja: "アラビア語行間")
    }
    static func translationSize(_ l: AppLanguage) -> String {
        m(l, en: "Translation Size", id: "Ukuran Terjemahan", nl: "Grootte vertaling", fr: "Taille de la traduction", de: "Übersetzungsgröße", zh: "译文字号", ja: "翻訳文字サイズ")
    }
    static func arabicFont(_ l: AppLanguage) -> String {
        m(l, en: "Arabic Typeface", id: "Huruf Arab", nl: "Arabisch lettertype", fr: "Police arabe", de: "Arabische Schriftart", zh: "阿拉伯语字体", ja: "アラビア語書体")
    }
    static func readingMode(_ l: AppLanguage) -> String {
        m(l, en: "Default View", id: "Mode Baca Utama", nl: "Standaardweergave", fr: "Affichage par défaut", de: "Standardansicht", zh: "默认阅读视图", ja: "標準表示モード")
    }
    static func showTranslation(_ l: AppLanguage) -> String {
        m(l, en: "Show Translation", id: "Tampilkan Terjemahan", nl: "Toon vertaling", fr: "Afficher la traduction", de: "Übersetzung anzeigen", zh: "显示译文", ja: "翻訳を表示")
    }
    static func showTranslationSub(_ l: AppLanguage) -> String {
        "\(l.officialEditionName)"
    }
    static func showTranslit(_ l: AppLanguage) -> String {
        m(l, en: "Show Transliteration", id: "Tampilkan Transliterasi", nl: "Toon transliteratie", fr: "Afficher la translittération", de: "Transliteration anzeigen", zh: "显示拉丁注音", ja: "ラテン文字転写を表示")
    }
    static func showTranslitSub(_ l: AppLanguage) -> String {
        m(l, en: "Latin reading guide beneath Arabic", id: "Panduan baca Latin di bawah Arab", nl: "Latijnse leesgids onder het Arabisch", fr: "Guide de lecture phonétique sous l’arabe", de: "Lateinische Lesehilfe unter dem Arabischen", zh: "在阿拉伯文下方显示拉丁读音", ja: "アラビア語の下に読み方を表示")
    }
    static func showTajwid(_ l: AppLanguage) -> String {
        m(l, en: "Tajwid Colors", id: "Warna Tajwid", nl: "Tajwid-kleuren", fr: "Couleurs du Tajwid", de: "Tadschwid-Farben", zh: "泰吉威德色彩", ja: "タジュウィード色分け")
    }
    static func showTajwidSub(_ l: AppLanguage) -> String {
        m(l, en: "Tap colored words for pronunciation guide", id: "Ketuk huruf berwarna untuk cara bacanya", nl: "Tik op gekleurde letters voor uitspraakhulp", fr: "Touchez les lettres colorées pour la règle", de: "Farbige Buchstaben für Aussprachehilfe antippen", zh: "轻点彩色字母查看发音规则", ja: "色付き文字をタップして発音規則を確認")
    }
    static func tajwidGuideTitle(_ l: AppLanguage) -> String {
        m(l, en: "Tajwid Guide", id: "Panduan Tajwid", nl: "Tajwid-gids", fr: "Guide du Tajwid", de: "Tadschwid-Leitfaden", zh: "泰吉威德指南", ja: "タジュウィード案内")
    }
    static func tajwidGuideSub(_ l: AppLanguage) -> String {
        m(l, en: "Color rules & how to read", id: "Arti warna & cara membaca", nl: "Kleurregels & uitspraak", fr: "Règles de couleur & lecture", de: "Farbregeln & Aussprache", zh: "色彩含义与诵读方法", ja: "色の意味と読み方")
    }
    static func allRulesLabel(_ l: AppLanguage) -> String {
        m(l, en: "All Rules", id: "Semua Hukum", nl: "Alle regels", fr: "Toutes les règles", de: "Alle Regeln", zh: "全部规则", ja: "すべての規則")
    }
    static func verseActionsLabel(_ l: AppLanguage) -> String { verse(l) }
    static func clearInkLabel(_ l: AppLanguage) -> String {
        m(l, en: "Normal Ink", id: "Tinta Biasa", nl: "Normale inkt", fr: "Encre normale", de: "Normale Schrift", zh: "常规墨色", ja: "通常文字")
    }
    static func secAudio(_ l: AppLanguage) -> String {
        m(l, en: "Recitation & Audio", id: "Murattal & Audio", nl: "Recitatie & audio", fr: "Récitation & audio", de: "Rezitation & Audio", zh: "诵读与音频", ja: "朗誦・オーディオ")
    }
    static func defaultReciter(_ l: AppLanguage) -> String {
        m(l, en: "Default Reciter", id: "Qari Utama", nl: "Standaard recitant", fr: "Récitateur par défaut", de: "Standard-Rezitator", zh: "默认诵读者", ja: "標準カリ（朗誦者）")
    }
    static func autoAdvance(_ l: AppLanguage) -> String {
        m(l, en: "Auto-Advance Surah", id: "Lanjut Surah Berikutnya", nl: "Automatisch volgende soera", fr: "Sourate suivante auto", de: "Nächste Sure automatisch", zh: "自动联播下一章", ja: "次の章へ自動再生")
    }
    static func autoAdvanceSub(_ l: AppLanguage) -> String {
        m(l, en: "Continue smoothly to the next surah", id: "Otomatis lanjut ke surah berikutnya", nl: "Ga naadloos verder naar de volgende soera", fr: "Continuer automatiquement vers la sourate suivante", de: "Nahtlos mit der nächsten Sure fortfahren", zh: "诵读完毕后平滑进入下一章", ja: "章の終わりで自動的に次の章を再生")
    }
    static func audioCache(_ l: AppLanguage) -> String {
        m(l, en: "Audio Cache", id: "Cache Audio", nl: "Audio-opslag", fr: "Cache audio", de: "Audio-Speicher", zh: "离线音频缓存", ja: "音声キャッシュ")
    }
    static func clearLabel(_ l: AppLanguage) -> String {
        m(l, en: "Clear", id: "Bersihkan", nl: "Wis", fr: "Effacer", de: "Leeren", zh: "清理", ja: "消去")
    }
    static func secGoal(_ l: AppLanguage) -> String {
        m(l, en: "Reading Goal", id: "Target Bacaan", nl: "Leesdoel", fr: "Objectif de lecture", de: "Leseziel", zh: "阅读目标", ja: "読書目標")
    }
    static func dailyGoal(_ l: AppLanguage) -> String {
        m(l, en: "Daily Target", id: "Target Harian", nl: "Dagelijks doel", fr: "Objectif quotidien", de: "Tagesziel", zh: "每日目标", ja: "1日の目標")
    }
    static func pagesPerDay(_ l: AppLanguage, _ n: Int) -> String {
        m(l, en: "\(n) \(n == 1 ? "page" : "pages") per day", id: "\(n) halaman per hari", nl: "\(n) pagina’s per dag", fr: "\(n) pages par jour", de: "\(n) Seiten pro Tag", zh: "每天 \(n) 页", ja: "1日 \(n) ページ")
    }
    static func khatamProgress(_ l: AppLanguage) -> String {
        m(l, en: "Khatam Progress", id: "Progres Khatam", nl: "Khatam-voortgang", fr: "Progression Khatam", de: "Khatam-Fortschritt", zh: "通读进度", ja: "ハタム進捗")
    }
    static func resetLabel(_ l: AppLanguage) -> String {
        m(l, en: "Reset", id: "Reset", nl: "Herstel", fr: "Réinitialiser", de: "Zurücksetzen", zh: "重置", ja: "リセット")
    }
    static func resetConfirmTitle(_ l: AppLanguage) -> String {
        m(l, en: "Reset all khatam page progress and streak?", id: "Reset seluruh progres khatam dan beruntun?", nl: "Alle Khatam-voortgang en reeks wissen?", fr: "Réinitialiser toute la progression Khatam ?", de: "Gesamten Khatam-Fortschritt zurücksetzen?", zh: "确定重置全部通读进度与连续天数？", ja: "ハタム進捗と連続記録をリセットしますか？")
    }
    static func cancelLabel(_ l: AppLanguage) -> String { cancelLabelShort(l) }
    static func viewWelcome(_ l: AppLanguage) -> String {
        m(l, en: "Welcome Screen", id: "Halaman Awal", nl: "Welkomstscherm", fr: "Écran d’accueil", de: "Willkommensbildschirm", zh: "欢迎页", ja: "ウェルカム画面")
    }

    // About, Sources & Scholarly Disclaimer
    static func secAbout(_ l: AppLanguage) -> String {
        m(l, en: "About", id: "Tentang", nl: "Over", fr: "À propos", de: "Über", zh: "关于", ja: "情報")
    }
    static func sourcesDisclaimerRow(_ l: AppLanguage) -> String {
        m(l, en: "Text & Translation Sources", id: "Sumber Teks & Terjemahan", nl: "Tekst- & vertalingsbronnen", fr: "Sources des textes & traductions", de: "Text- & Übersetzungsquellen", zh: "经文与译本来源", ja: "本文・翻訳の出典")
    }
    static func sourcesDisclaimerValue(_ l: AppLanguage) -> String { "Rasm Uthmani" }
    static func sourcesDisclaimerSub(_ l: AppLanguage) -> String {
        m(l, en: "Mushaf, 7 official translations & tafsir references", id: "Rujukan mushaf, 7 terjemahan resmi & tafsir", nl: "Mushaf, 7 officiële vertalingen & tafsir", fr: "Mushaf, 7 traductions officielles & tafsir", de: "Mushaf, 7 offizielle Übersetzungen & Tafsir", zh: "奥斯曼定本、7种权威译本与经注来源", ja: "ウスマーン書体・公認7言語翻訳・タフスィール出典")
    }
    static func tafsirSourceNote(_ l: AppLanguage, _ editionName: String) -> String {
        m(
            l,
            en: "Source: \(editionName). Consult qualified scholars for fiqh rulings.",
            id: "Sumber: \(editionName). Rujuk ustadz atau ulama untuk hukum fikih.",
            nl: "Bron: \(editionName). Raadpleeg bevoegde geleerden voor fiqh-oordelen.",
            fr: "Source : \(editionName). Consultez des savants qualifiés pour le fiqh.",
            de: "Quelle: \(editionName). Für Fiqh-Urteile qualifizierte Gelehrte konsultieren.",
            zh: "来源：\(editionName)。教法判例请咨询专业学者。",
            ja: "出典：\(editionName)。法学上の判断は専門の学者にご相談ください。"
        )
    }
    static func tajwidAidNote(_ l: AppLanguage) -> String {
        m(
            l,
            en: "Visual Rasm Uthmani guide. Practice direct recitation (talaqqi) with a teacher.",
            id: "Panduan visual Rasm Uthmani. Pelajari bacaan langsung (talaqqi) bersama guru.",
            nl: "Visuele Rasm Uthmani-gids. Oefen recitatie (talaqqi) met een docent.",
            fr: "Guide visuel Rasm Uthmani. Pratiquez la récitation (talaqqi) avec un enseignant.",
            de: "Visuelle Rasm-Uthmani-Hilfe. Rezitation (Talaqqi) mit einem Lehrer üben.",
            zh: "奥斯曼字体视觉辅助。建议在老师口传面授（Talaqqi）下练习诵读。",
            ja: "ウスマーン書体の視覚ガイドです。実践的な朗誦（タラッキー）は指導者から学んでください。"
        )
    }

    // Muslim Daily, Qibla, Adhkar, Khatam & Ramadan
    static func qiblaTitle(_ l: AppLanguage) -> String {
        m(l, en: "Qibla", id: "Kiblat", nl: "Qibla", fr: "Qibla", de: "Qibla", zh: "朝向", ja: "キブラ")
    }
    static func adhkarTitle(_ l: AppLanguage) -> String {
        m(l, en: "Adhkar", id: "Dzikir", nl: "Adhkar", fr: "Adhkar", de: "Adhkar", zh: "赞念", ja: "ズィクル")
    }
    static func tasbihTitle(_ l: AppLanguage) -> String {
        m(l, en: "Tasbih", id: "Tasbih", nl: "Tasbih", fr: "Tasbih", de: "Tasbih", zh: "念珠", ja: "タスビーフ")
    }
    static func juzNumber(_ l: AppLanguage, _ n: Int) -> String {
        m(l, en: "Juz \(n)", id: "Juz \(n)", nl: "Juz \(n)", fr: "Juz \(n)", de: "Juz \(n)", zh: "第 \(n) 卷", ja: "ジュズ \(n)")
    }
    static func imsakLabel(_ l: AppLanguage) -> String {
        m(l, en: "Imsak", id: "Imsak", nl: "Imsak", fr: "Imsak", de: "Imsak", zh: "封斋", ja: "イムサック")
    }
    static func maghribLabel(_ l: AppLanguage) -> String {
        m(l, en: "Maghrib", id: "Maghrib", nl: "Maghrib", fr: "Maghrib", de: "Maghrib", zh: "昏礼", ja: "マグリブ")
    }
    static func khatamWord(_ l: AppLanguage) -> String {
        m(l, en: "Khatam", id: "Khatam", nl: "Khatam", fr: "Khatam", de: "Khatam", zh: "通读", ja: "ハタム")
    }
    static func qadhaWord(_ l: AppLanguage) -> String {
        m(l, en: "Qadha", id: "Qadha", nl: "Qadha", fr: "Qadha", de: "Qadha", zh: "补斋", ja: "カダー")
    }
    static func hijriYearFormatted(_ l: AppLanguage, _ year: Int) -> String {
        m(l, en: "\(year) AH", id: "\(year) H", nl: "\(year) H", fr: "\(year) H", de: "\(year) H", zh: "伊历 \(year)", ja: "ヒジュラ暦 \(year)")
    }
    static func ramadanTitle(_ l: AppLanguage) -> String {
        m(l, en: "Ramadan", id: "Ramadhan", nl: "Ramadan", fr: "Ramadan", de: "Ramadan", zh: "斋月", ja: "ラマダン")
    }
    static func dailyVerseTitle(_ l: AppLanguage) -> String {
        m(l, en: "Daily Verse", id: "Ayat Hari Ini", nl: "Vers van de dag", fr: "Verset du jour", de: "Vers des Tages", zh: "每日经文", ja: "今日の聖句")
    }
    static func beginReadingTitle(_ l: AppLanguage) -> String { startButton(l) }
    static func recentSpotsLabel(_ l: AppLanguage) -> String {
        m(l, en: "Recent Spots", id: "Posisi Terakhir", nl: "Recente plekken", fr: "Passages récents", de: "Letzte Stellen", zh: "最近位置", ja: "最近の読書位置")
    }
    static func versionLabel(_ l: AppLanguage) -> String {
        m(l, en: "Version", id: "Versi", nl: "Versie", fr: "Version", de: "Version", zh: "版本", ja: "バージョン")
    }
    static func createdByLabel(_ l: AppLanguage) -> String {
        m(l, en: "By", id: "Oleh", nl: "Door", fr: "Par", de: "Von", zh: "作者", ja: "制作")
    }
    static let copyrightLine = "© 2026 Ivan Affriandi"
    static let authorName = "Ivan Affriandi"

    // Sheets
    static func sheetThemes(_ l: AppLanguage) -> String {
        m(l, en: "Reading Themes", id: "Tema Bacaan", nl: "Leesthema’s", fr: "Thèmes de lecture", de: "Lesethemen", zh: "阅读主题", ja: "読書テーマ")
    }
    static func sheetEditions(_ l: AppLanguage, _ count: Int) -> String {
        m(l, en: "\(count) themes · Light & Dark", id: "\(count) tema · Terang & Gelap", nl: "\(count) thema’s · Licht & Donker", fr: "\(count) thèmes · Clair & Sombre", de: "\(count) Themen · Hell & Dunkel", zh: "\(count) 款主题 · 浅色与深色", ja: "\(count) テーマ · ライト＆ダーク")
    }
    static func secEssential(_ l: AppLanguage) -> String {
        m(l, en: "Paper & Ink", id: "Kertas & Tinta", nl: "Papier & inkt", fr: "Papier & encre", de: "Papier & Tinte", zh: "纸张与墨色", ja: "紙とインク")
    }
    static func secAtmospheric(_ l: AppLanguage) -> String {
        m(l, en: "More Colors", id: "Warna Lainnya", nl: "Meer kleuren", fr: "Autres couleurs", de: "Weitere Farben", zh: "更多配色", ja: "その他のテーマ")
    }
    static func sheetDisplay(_ l: AppLanguage) -> String {
        m(l, en: "Display & Font", id: "Tampilan & Font", nl: "Weergave & font", fr: "Affichage & police", de: "Anzeige & Schrift", zh: "显示与字体", ja: "表示とフォント")
    }
    static func themeRowSub(_ l: AppLanguage, _ count: Int) -> String { sheetEditions(l, count) }
    static func sheetJump(_ l: AppLanguage) -> String {
        m(l, en: "Quick Jump", id: "Lompat Cepat", nl: "Snel springen", fr: "Accès rapide", de: "Schnellsprung", zh: "快速跳转", ja: "クイック移動")
    }
    static func openNow(_ l: AppLanguage) -> String {
        m(l, en: "Go Now", id: "Buka Sekarang", nl: "Nu openen", fr: "Aller", de: "Jetzt öffnen", zh: "立即前往", ja: "今すぐ開く")
    }
    static func sheetRecitation(_ l: AppLanguage) -> String {
        m(l, en: "Recitation", id: "Murattal", nl: "Recitatie", fr: "Récitation", de: "Rezitation", zh: "诵读", ja: "朗誦")
    }
    static func chooseReciter(_ l: AppLanguage) -> String {
        m(l, en: "Select Reciter", id: "Pilih Qari", nl: "Kies recitant", fr: "Choisir le récitateur", de: "Rezitator wählen", zh: "选择诵读者", ja: "朗誦者を選択")
    }
    static func sleepTimer(_ l: AppLanguage) -> String {
        m(l, en: "Sleep Timer", id: "Pengatur Waktu Tidur", nl: "Slaaptimer", fr: "Minuterie de veille", de: "Schlummerfunktion", zh: "睡眠定时", ja: "スリープタイマー")
    }
    static func downloadSurah(_ l: AppLanguage) -> String {
        m(l, en: "Download Surah", id: "Unduh Surah", nl: "Download soera", fr: "Télécharger la sourate", de: "Sure herunterladen", zh: "下载本章", ja: "この章を保存")
    }
    static func downloadedLabel(_ l: AppLanguage) -> String {
        m(l, en: "Downloaded", id: "Tersimpan", nl: "Gedownload", fr: "Téléchargé", de: "Gespeichert", zh: "已下载", ja: "保存済み")
    }
    static func playVerse(_ l: AppLanguage) -> String {
        m(l, en: "Play Verse", id: "Putar Ayat", nl: "Speel vers", fr: "Écouter le verset", de: "Vers abspielen", zh: "播放本节", ja: "この節を再生")
    }
    static func bookmarked(_ l: AppLanguage) -> String {
        m(l, en: "Saved", id: "Ditandai", nl: "Opgeslagen", fr: "Enregistré", de: "Gespeichert", zh: "已存书签", ja: "保存済み")
    }
    static func bookmark(_ l: AppLanguage) -> String {
        m(l, en: "Bookmark", id: "Tandai", nl: "Bladwijzer", fr: "Signet", de: "Lesezeichen", zh: "添加书签", ja: "ブックマーク")
    }
    static func markLastRead(_ l: AppLanguage) -> String {
        m(l, en: "Set as Last Read", id: "Simpan Terakhir Dibaca", nl: "Als laatst gelezen", fr: "Marquer dernière lecture", de: "Als zuletzt gelesen", zh: "设为上次阅读", ja: "しおり位置に設定")
    }
    static func saveNote(_ l: AppLanguage) -> String {
        m(l, en: "Save Note", id: "Simpan Catatan", nl: "Notitie opslaan", fr: "Enregistrer la note", de: "Notiz speichern", zh: "保存笔记", ja: "メモを保存")
    }
    static func copyBoth(_ l: AppLanguage) -> String {
        m(l, en: "Copy Arabic & Translation", id: "Salin Arab & Terjemahan", nl: "Kopieer Arabisch & vertaling", fr: "Copier arabe & traduction", de: "Arabisch & Übersetzung kopieren", zh: "复制阿文与译文", ja: "アラビア語と翻訳をコピー")
    }
    static func copyArabic(_ l: AppLanguage) -> String {
        m(l, en: "Copy Arabic Only", id: "Salin Teks Arab Saja", nl: "Alleen Arabisch kopiëren", fr: "Copier l’arabe seul", de: "Nur Arabisch kopieren", zh: "仅复制阿拉伯语", ja: "アラビア語のみコピー")
    }
    static func shareCard(_ l: AppLanguage) -> String {
        m(l, en: "Share Verse Card", id: "Bagikan Kartu Ayat", nl: "Deel verskaart", fr: "Partager la carte du verset", de: "Verskarte teilen", zh: "分享经文卡片", ja: "聖句カードを共有")
    }
    static func shareCardSub(_ l: AppLanguage) -> String {
        m(l, en: "Save or share as image", id: "Simpan atau bagikan gambar", nl: "Opslaan of delen als afbeelding", fr: "Enregistrer ou partager en image", de: "Als Bild speichern oder teilen", zh: "保存或分享图片", ja: "画像として保存・共有")
    }
    static func copyBothSub(_ l: AppLanguage) -> String {
        m(l, en: "Clean formatted text", id: "Format rapi siap tempel", nl: "Netjes opgemaakte tekst", fr: "Texte formaté", de: "Sauber formatierter Text", zh: "排版整洁的纯文本", ja: "整形済みテキスト")
    }
    static func copyArabicSub(_ l: AppLanguage) -> String { "Rasm Uthmani" }

    // Toasts
    static func toastSavedLast(_ l: AppLanguage) -> String {
        m(l, en: "Last read updated", id: "Terakhir dibaca disimpan", nl: "Laatst gelezen bijgewerkt", fr: "Dernière lecture enregistrée", de: "Zuletzt gelesen aktualisiert", zh: "已更新阅读进度", ja: "しおりを更新しました")
    }
    static func toastMarked(_ l: AppLanguage) -> String {
        m(l, en: "Verse bookmarked", id: "Ayat ditandai", nl: "Bladwijzer opgeslagen", fr: "Signet ajouté", de: "Lesezeichen gespeichert", zh: "已添加书签", ja: "ブックマークしました")
    }
    static func toastUnmarked(_ l: AppLanguage) -> String {
        m(l, en: "Bookmark removed", id: "Penanda dihapus", nl: "Bladwijzer verwijderd", fr: "Signet retiré", de: "Lesezeichen entfernt", zh: "已移除书签", ja: "ブックマークを解除しました")
    }
    static func toastHighlighted(_ l: AppLanguage, _ color: VerseHighlightColor) -> String {
        color == .none
            ? m(l, en: "Highlight removed", id: "Sorotan dihapus", nl: "Markering verwijderd", fr: "Surlignage supprimé", de: "Markierung entfernt", zh: "已移除高亮", ja: "ハイライトを削除しました")
            : m(l, en: "Highlighted", id: "Disorot", nl: "Gemarkeerd", fr: "Surligné", de: "Markiert", zh: "已高亮", ja: "ハイライトしました")
    }
    static func toastNoteSaved(_ l: AppLanguage) -> String {
        m(l, en: "Note saved", id: "Catatan tersimpan", nl: "Notitie opgeslagen", fr: "Note enregistrée", de: "Notiz gespeichert", zh: "笔记已保存", ja: "メモを保存しました")
    }
    static func toastCopied(_ l: AppLanguage) -> String {
        m(l, en: "Verse copied", id: "Ayat disalin", nl: "Vers gekopieerd", fr: "Verset copié", de: "Vers kopiert", zh: "已复制经文", ja: "節をコピーしました")
    }
    static func toastArabicCopied(_ l: AppLanguage) -> String {
        m(l, en: "Arabic copied", id: "Teks Arab disalin", nl: "Arabisch gekopieerd", fr: "Texte arabe copié", de: "Arabisch kopiert", zh: "已复制阿文", ja: "アラビア語をコピーしました")
    }
    static func toastCacheCleared(_ l: AppLanguage) -> String {
        m(l, en: "Audio cache cleared", id: "Cache audio dibersihkan", nl: "Audio-opslag gewist", fr: "Cache audio effacé", de: "Audio-Speicher geleert", zh: "已清理音频缓存", ja: "音声キャッシュを消去しました")
    }
    static func toastProgressReset(_ l: AppLanguage) -> String {
        m(l, en: "Progress reset", id: "Progres direset", nl: "Voortgang hersteld", fr: "Progression réinitialisée", de: "Fortschritt zurückgesetzt", zh: "进度已重置", ja: "進捗をリセットしました")
    }
    static func audioError(_ l: AppLanguage) -> String {
        m(l, en: "Check your connection to play audio.", id: "Periksa koneksi internet untuk memutar audio.", nl: "Controleer je internetverbinding om audio af te spelen.", fr: "Vérifiez votre connexion internet pour lire l’audio.", de: "Internetverbindung prüfen, um Audio abzuspielen.", zh: "请检查网络连接以播放音频。", ja: "音声を再生するには通信環境をご確認ください。")
    }
}
