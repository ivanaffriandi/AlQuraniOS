import Foundation

// MARK: - Localized UI Strings (Default: English, Clean Title / Sentence Case)

enum L {
    static func t(_ lang: AppLanguage, _ en: String, _ id: String) -> String {
        lang == .english ? en : id
    }

    // Tabs
    static func tabRead(_ l: AppLanguage) -> String { t(l, "Read", "Baca") }
    static func tabAgenda(_ l: AppLanguage) -> String { t(l, "Agenda", "Agenda") }
    static func tabSearch(_ l: AppLanguage) -> String { t(l, "Search", "Cari") }
    static func tabSaved(_ l: AppLanguage) -> String { t(l, "Journal", "Jurnal") }
    static func tabSettings(_ l: AppLanguage) -> String { t(l, "Settings", "Atur") }

    // Start Page
    static func startBismillahTranslated(_ l: AppLanguage) -> String {
        t(l, "In the name of Allah, the Entirely Merciful, the Especially Merciful.", "Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.")
    }
    static func startSubtitle(_ l: AppLanguage) -> String {
        t(l, "Read. Reflect.", "Baca. Renungi.")
    }
    static func startPreviewVerse(_ l: AppLanguage) -> String {
        t(l, "Guide us to the straight path.", "Tunjukilah kami jalan yang lurus.")
    }
    static func startButton(_ l: AppLanguage) -> String { t(l, "Start Reading", "Mulai Membaca") }
    static func chooseAtmosphere(_ l: AppLanguage) -> String { t(l, "Atmosphere", "Suasana") }

    // Prayer Times
    static func prayerTimesTitle(_ l: AppLanguage) -> String { t(l, "Prayer & Fasting", "Sholat & Puasa") }
    static func nextPrayerLabel(_ l: AppLanguage) -> String { t(l, "Next Prayer", "Sholat Berikutnya") }
    static func prayerLeft(_ l: AppLanguage) -> String { t(l, "left", "lagi") }
    static func prayerZoneAuto(_ l: AppLanguage) -> String { t(l, "Auto · Device Time Zone", "Otomatis · Zona Waktu") }
    static func prayerCityLabel(_ l: AppLanguage) -> String { t(l, "Location", "Lokasi") }
    static func prayerMethodNote(_ l: AppLanguage, _ name: String) -> String {
        t(l, "Calculated offline · \(name)", "Dihitung offline · \(name)")
    }
    static func prayerTodayLabel(_ l: AppLanguage) -> String { t(l, "Today's Schedule", "Jadwal Hari Ini") }
    static func prayerUpNext(_ l: AppLanguage) -> String { t(l, "Up Next", "Berikutnya") }
    static func prayerPassed(_ l: AppLanguage) -> String { t(l, "Passed", "Lewat") }
    static func translationLabel(_ l: AppLanguage) -> String { t(l, "Translation", "Terjemahan") }
    static func mushafTranslationEmpty(_ l: AppLanguage) -> String {
        t(l, "No verses found for this surah.", "Tidak ada ayat untuk surah ini.")
    }

    // Home
    static func startReading(_ l: AppLanguage) -> String { t(l, "Start Reading", "Mulai Membaca") }
    static func lastRead(_ l: AppLanguage) -> String { t(l, "Last Read", "Terakhir Dibaca") }
    static func continueLabel(_ l: AppLanguage) -> String { t(l, "Continue", "Lanjutkan") }
    static func openLabel(_ l: AppLanguage) -> String { t(l, "Open", "Buka") }
    static func today(_ l: AppLanguage) -> String { t(l, "Today", "Hari Ini") }
    static func streak(_ l: AppLanguage) -> String { t(l, "Streak", "Beruntun") }
    static func khatam(_ l: AppLanguage) -> String { t(l, "Khatam", "Khatam") }
    static func bookmarks(_ l: AppLanguage) -> String { t(l, "Saved", "Simpan") }
    static func pagesUnit(_ l: AppLanguage) -> String { t(l, "pg", "hal") }
    static func pagesFull(_ l: AppLanguage) -> String { t(l, "pages", "halaman") }
    static func daysUnit(_ l: AppLanguage) -> String { t(l, "d", "hr") }
    static func verse(_ l: AppLanguage) -> String { t(l, "Verse", "Ayat") }
    static func verses(_ l: AppLanguage) -> String { t(l, "verses", "ayat") }
    static func versesLabel(_ l: AppLanguage) -> String { t(l, "Verses", "Ayat") }
    static func page(_ l: AppLanguage) -> String { t(l, "Page", "Halaman") }
    static func pageShort(_ l: AppLanguage) -> String { t(l, "p.", "hal") }
    static func playRecitation(_ l: AppLanguage) -> String { t(l, "Play Recitation", "Putar Murattal") }

    // Reader
    static func sajdah(_ l: AppLanguage) -> String { t(l, "Sajdah", "Sajdah") }
    static func sajdahObligatory(_ l: AppLanguage) -> String { t(l, "Obligatory Sajdah", "Sajdah Wajib") }
    static func lastMarker(_ l: AppLanguage) -> String { t(l, "Last Read", "Terakhir") }
    static func modeMushafToast(_ l: AppLanguage) -> String { t(l, "Mushaf Page Mode", "Mode Mushaf Halaman") }
    static func modeVerseToast(_ l: AppLanguage) -> String { t(l, "Verse List Mode", "Mode Per Ayat") }
    static func modeTranslationToast(_ l: AppLanguage) -> String { t(l, "Full Translation Mode", "Mode Full Terjemahan") }
    static func showArabic(_ l: AppLanguage) -> String { t(l, "Arabic Script", "Teks Arab") }
    static func showArabicSub(_ l: AppLanguage) -> String { t(l, "Turn off to read pure translation only", "Matikan untuk baca full terjemahan saja") }
    static func showWordByWord(_ l: AppLanguage) -> String { t(l, "Word-by-Word", "Terjemahan Perkata") }
    static func showWordByWordSub(_ l: AppLanguage) -> String { t(l, "Show meaning underneath each Arabic word", "Tampilkan arti di bawah setiap kata Arab") }

    // Search
    static func searchTitle(_ l: AppLanguage) -> String { t(l, "Search", "Cari") }
    static func smartSearchAndJumpTitle(_ l: AppLanguage) -> String { t(l, "Search & Jump", "Cari & Lompat Ayat") }
    static func searchPlaceholder(_ l: AppLanguage) -> String {
        t(l, "Search, Surah, Juz, or 2:255", "Cari kata, Surah, Juz, atau 2:255")
    }
    static func scopeAll(_ l: AppLanguage) -> String { t(l, "All", "Semua") }
    static func scopeSurah(_ l: AppLanguage) -> String { t(l, "Surah", "Surah") }
    static func scopeVerses(_ l: AppLanguage) -> String { t(l, "Verses", "Ayat") }
    static func recentSearches(_ l: AppLanguage) -> String { t(l, "Recent Searches", "Pencarian Terakhir") }
    static func quickRefTitle(_ l: AppLanguage) -> String { t(l, "Jump by Reference", "Lompat ke Ayat") }
    static func quickRefSub(_ l: AppLanguage) -> String { t(l, "Type 2:255 or 18:10 to open directly", "Ketik 2:255 atau 18:10 untuk langsung buka") }
    static func searchingLabel(_ l: AppLanguage) -> String { t(l, "Searching", "Mencari") }
    static func cancelLabelShort(_ l: AppLanguage) -> String { t(l, "Cancel", "Batal") }
    static func frequentlyRead(_ l: AppLanguage) -> String { t(l, "Frequently Read", "Sering Dibaca") }
    static func searchByTopic(_ l: AppLanguage) -> String { t(l, "Explore Topics", "Cari Berdasarkan Tema") }
    static func topicSuggestions(_ l: AppLanguage) -> [String] {
        l == .english
            ? ["patience", "mercy", "light", "gratitude", "prayer", "forgiveness"]
            : ["sabar", "syukur", "doa", "ampunan", "rezeki", "cahaya"]
    }
    static func matchArabic(_ l: AppLanguage) -> String { t(l, "Arabic", "Arab") }
    static func matchTranslation(_ l: AppLanguage) -> String { t(l, "Translation", "Terjemahan") }
    static func matchTranslit(_ l: AppLanguage) -> String { t(l, "Latin", "Latin") }
    static func matchSurah(_ l: AppLanguage) -> String { t(l, "Surah", "Surah") }
    static func noResults(_ l: AppLanguage, _ q: String) -> String {
        t(l, "No results for “\(q)”", "Tidak ada hasil untuk “\(q)”")
    }
    static func noResultsHint(_ l: AppLanguage) -> String {
        t(l, "Try another keyword, Arabic phrase, or reference like 2:255.", "Coba kata kunci lain, teks Arab, atau format seperti 2:255.")
    }

    // Journal, Bookmarks & Highlights
    static func savedTitle(_ l: AppLanguage) -> String { t(l, "Journal", "Jurnal") }
    static func filterJournal(_ l: AppLanguage) -> String { t(l, "Journal", "Jurnal") }
    static func filterAll(_ l: AppLanguage) -> String { t(l, "Highlights", "Sorotan") }
    static func filterHighlights(_ l: AppLanguage) -> String { t(l, "Highlights", "Sorotan") }
    static func filterNotes(_ l: AppLanguage) -> String { t(l, "Verse Notes", "Catatan Ayat") }
    static func filterRecent(_ l: AppLanguage) -> String { t(l, "Recent", "Riwayat") }
    static func newNoteTitle(_ l: AppLanguage) -> String { t(l, "New Entry", "Entri Baru") }
    static func editNoteTitle(_ l: AppLanguage) -> String { t(l, "Edit Entry", "Ubah Entri") }
    static func noteTitlePlaceholder(_ l: AppLanguage) -> String { t(l, "Title", "Judul") }
    static func noteBodyPlaceholder(_ l: AppLanguage) -> String {
        t(l, "Start writing", "Mulai menulis")
    }
    static func searchNotesPlaceholder(_ l: AppLanguage) -> String {
        t(l, "Search journal", "Cari jurnal")
    }
    static func pinnedLabel(_ l: AppLanguage) -> String { t(l, "Pinned", "Disematkan") }
    static func allNotesLabel(_ l: AppLanguage) -> String { t(l, "Timeline", "Linimasa") }
    static func pinLabel(_ l: AppLanguage) -> String { t(l, "Pin", "Sematkan") }
    static func unpinLabel(_ l: AppLanguage) -> String { t(l, "Unpin", "Lepas Semat") }
    static func deleteLabel(_ l: AppLanguage) -> String { t(l, "Delete", "Hapus") }
    static func quoteVerseLabel(_ l: AppLanguage) -> String { t(l, "Quote", "Kutip") }
    static func addPhotoLabel(_ l: AppLanguage) -> String { t(l, "Photo", "Foto") }
    static func formatLabel(_ l: AppLanguage) -> String { t(l, "Format", "Format") }
    static func checklistLabel(_ l: AppLanguage) -> String { t(l, "To-Do", "Daftar") }
    static func addTodoItem(_ l: AppLanguage) -> String { t(l, "Add item", "Tambah baris") }
    static func todoPlaceholder(_ l: AppLanguage) -> String { t(l, "Task", "Tugas") }
    static func photoCaptionPlaceholder(_ l: AppLanguage) -> String { t(l, "Caption", "Keterangan") }
    static func nextSurahLabel(_ l: AppLanguage) -> String { t(l, "Next", "Berikutnya") }
    static func prevSurahLabel(_ l: AppLanguage) -> String { t(l, "Previous", "Sebelumnya") }
    static func quickJumpHint(_ l: AppLanguage) -> String {
        t(l, "Search, Surah, Juz, or 2:255", "Cari kata, Surah, Juz, atau 2:255")
    }
    static func openSurahLabel(_ l: AppLanguage) -> String { t(l, "Open", "Buka") }
    static func bookmarkedSectionLabel(_ l: AppLanguage) -> String { t(l, "Bookmarked", "Ditandai") }
    static func quotedVersesLabel(_ l: AppLanguage) -> String { t(l, "Quoted Verses", "Ayat Dikutip") }
    static func pickVerseTitle(_ l: AppLanguage) -> String { t(l, "Pick a Verse", "Pilih Ayat") }
    static func quoteInNotes(_ l: AppLanguage) -> String { t(l, "Quote in Journal", "Kutip ke Jurnal") }
    static func quoteInNotesSub(_ l: AppLanguage) -> String { t(l, "Start a journal entry with this verse", "Buat entri jurnal dari ayat ini") }
    static func noteSavedAnim(_ l: AppLanguage) -> String { t(l, "Saved", "Tersimpan") }
    static func doneLabel(_ l: AppLanguage) -> String { t(l, "Done", "Selesai") }
    static func emptyJournal(_ l: AppLanguage) -> String { t(l, "No journal entries yet", "Belum ada jurnal") }
    static func emptyJournalHint(_ l: AppLanguage) -> String {
        t(l, "Tap the compose button to begin a reflection or quote any Quran verse.", "Ketuk tombol tulis untuk mulai menulis tadabbur atau mengutip ayat Al-Qur'an.")
    }
    static func shareStoryIG(_ l: AppLanguage) -> String { t(l, "Share to Instagram Story", "Bagikan ke Story IG") }
    static func shareStoryIGSub(_ l: AppLanguage) -> String { t(l, "9:16 story template", "Template vertikal 9:16") }
    static func storyReadyToast(_ l: AppLanguage) -> String {
        t(l, "Story image copied — share sheet ready", "Gambar story siap dibagikan")
    }
    static func secPrayerReminder(_ l: AppLanguage) -> String { t(l, "Prayer Reminders", "Pengingat Sholat") }
    static func prayerAlertToggle(_ l: AppLanguage) -> String { t(l, "Soft Chime Alerts", "Notifikasi Nada Lembut") }
    static func prayerAlertSub(_ l: AppLanguage) -> String {
        t(l, "Gentle notification chime when prayer begins", "Notifikasi lembut saat waktu sholat masuk")
    }
    static func alertToneLabel(_ l: AppLanguage) -> String { t(l, "Notification Tone", "Nada Notifikasi") }
    static func notifDeniedToast(_ l: AppLanguage) -> String {
        t(l, "Enable notifications in iPhone Settings", "Aktifkan izin notifikasi di Pengaturan iPhone")
    }
    static func recentHistory(_ l: AppLanguage) -> String { t(l, "Reading History", "Riwayat Bacaan") }
    static func savedVerses(_ l: AppLanguage) -> String { t(l, "Saved Verses", "Ayat Tersimpan") }
    static func highlightedVerses(_ l: AppLanguage) -> String { t(l, "Highlighted Verses", "Ayat Disorot") }
    static func reflectionNotes(_ l: AppLanguage) -> String { t(l, "Reflection Notes", "Catatan Tadabbur") }
    static func emptyNotes(_ l: AppLanguage) -> String { t(l, "No notes yet", "Belum ada catatan") }
    static func emptyHighlights(_ l: AppLanguage) -> String { t(l, "No highlights yet", "Belum ada sorotan") }
    static func emptyMarks(_ l: AppLanguage) -> String { t(l, "Nothing saved yet", "Belum ada yang disimpan") }
    static func emptyBookmarksHint(_ l: AppLanguage) -> String {
        t(l, "Tap any verse while reading to bookmark, highlight, or write a reflection note.", "Ketuk ayat saat membaca untuk menandai, menyorot, atau menulis catatan.")
    }
    static func highlightLabel(_ l: AppLanguage) -> String { t(l, "Highlight Color", "Warna Sorotan") }
    static func tagsLabel(_ l: AppLanguage) -> String { t(l, "Tags", "Tag") }
    static func notePlaceholder(_ l: AppLanguage) -> String {
        t(l, "Add a note", "Tulis catatan")
    }

    // Ayah Drawer Tabs & Tafsir
    static func tabActions(_ l: AppLanguage) -> String { t(l, "Actions", "Aksi") }
    static func openVerse(_ l: AppLanguage) -> String { t(l, "Open Verse", "Buka Ayat") }
    static func tabTafsir(_ l: AppLanguage) -> String { t(l, "Tafsir", "Tafsir") }
    static func tabNote(_ l: AppLanguage) -> String { t(l, "Note", "Catatan") }
    static func tafsirTitle(_ l: AppLanguage) -> String { t(l, "Tafsir", "Tafsir") }
    static func tafsirEditionLabel(_ l: AppLanguage) -> String { t(l, "Commentary", "Sumber Tafsir") }
    static func defaultTafsirLabel(_ l: AppLanguage) -> String { t(l, "Default Tafsir", "Tafsir Utama") }
    static func tafsirLoading(_ l: AppLanguage) -> String { t(l, "Loading tafsir", "Memuat tafsir") }
    static func tafsirOfflineTitle(_ l: AppLanguage) -> String { t(l, "Tafsir not downloaded yet", "Tafsir belum terunduh") }
    static func tafsirOfflineHint(_ l: AppLanguage) -> String {
        t(l, "Connect once to cache this commentary permanently for offline reading.", "Hubungkan internet sekali untuk menyimpan tafsir ini secara offline.")
    }
    static func tafsirRetry(_ l: AppLanguage) -> String { t(l, "Try Again", "Coba Lagi") }
    static func tafsirCopy(_ l: AppLanguage) -> String { t(l, "Copy Tafsir", "Salin Tafsir") }
    static func tafsirCopiedToast(_ l: AppLanguage) -> String { t(l, "Tafsir copied", "Tafsir disalin") }
    static func tafsirQuoteToJournal(_ l: AppLanguage) -> String { t(l, "Journal Reflection", "Catat Tadabbur") }
    static func openFullTafsir(_ l: AppLanguage) -> String { t(l, "Full Reader", "Baca Penuh") }

    // Settings
    static func settingsTitle(_ l: AppLanguage) -> String { t(l, "Settings", "Pengaturan") }
    static func secPrayer(_ l: AppLanguage) -> String { t(l, "Prayer Times", "Jadwal Sholat") }
    static func firstNamePlaceholder(_ l: AppLanguage) -> String { t(l, "First name", "Nama depan") }
    static func lastNamePlaceholder(_ l: AppLanguage) -> String { t(l, "Last name", "Nama belakang") }
    static func secAppearance(_ l: AppLanguage) -> String { t(l, "Appearance & Theme", "Tampilan & Tema") }
    static func appearanceModeLabel(_ l: AppLanguage) -> String { t(l, "Mode", "Mode") }
    static func secLanguage(_ l: AppLanguage) -> String { t(l, "Language", "Bahasa") }
    static func languageSubtitle(_ l: AppLanguage) -> String {
        t(l, "Interface and verse translation", "Antarmuka dan terjemahan ayat")
    }
    static func secTypography(_ l: AppLanguage) -> String { t(l, "Typography & Reading", "Tipografi & Bacaan") }
    static func arabicSize(_ l: AppLanguage) -> String { t(l, "Arabic Size", "Ukuran Huruf Arab") }
    static func arabicSpacing(_ l: AppLanguage) -> String { t(l, "Arabic Line Spacing", "Jarak Baris Arab") }
    static func translationSize(_ l: AppLanguage) -> String { t(l, "Translation Size", "Ukuran Terjemahan") }
    static func arabicFont(_ l: AppLanguage) -> String { t(l, "Arabic Typeface", "Huruf Arab") }
    static func readingMode(_ l: AppLanguage) -> String { t(l, "Default View", "Mode Baca Utama") }
    static func showTranslation(_ l: AppLanguage) -> String { t(l, "Show Translation", "Tampilkan Terjemahan") }
    static func showTranslationSub(_ l: AppLanguage) -> String {
        t(l, "Sahih International · Flowing Arabic when off", "Kemenag RI · Ayat menyambung saat dimatikan")
    }
    static func showTranslit(_ l: AppLanguage) -> String { t(l, "Show Transliteration", "Tampilkan Transliterasi") }
    static func showTranslitSub(_ l: AppLanguage) -> String {
        t(l, "Latin reading guide beneath Arabic", "Panduan baca Latin di bawah Arab")
    }
    static func showTajwid(_ l: AppLanguage) -> String { t(l, "Tajwid Colors", "Warna Tajwid") }
    static func showTajwidSub(_ l: AppLanguage) -> String {
        t(l, "Tap colored words for pronunciation guide", "Ketuk huruf berwarna untuk cara bacanya")
    }
    static func tajwidGuideTitle(_ l: AppLanguage) -> String { t(l, "Tajwid Guide", "Panduan Tajwid") }
    static func tajwidGuideSub(_ l: AppLanguage) -> String { t(l, "Color rules & how to read", "Arti warna & cara membaca") }
    static func allRulesLabel(_ l: AppLanguage) -> String { t(l, "All Rules", "Semua Hukum") }
    static func verseActionsLabel(_ l: AppLanguage) -> String { t(l, "Verse", "Ayat") }
    static func clearInkLabel(_ l: AppLanguage) -> String { t(l, "Normal Ink", "Tinta Biasa") }
    static func secAudio(_ l: AppLanguage) -> String { t(l, "Recitation & Audio", "Murattal & Audio") }
    static func defaultReciter(_ l: AppLanguage) -> String { t(l, "Default Reciter", "Qari Utama") }
    static func autoAdvance(_ l: AppLanguage) -> String { t(l, "Auto-Advance Surah", "Lanjut Surah Berikutnya") }
    static func autoAdvanceSub(_ l: AppLanguage) -> String {
        t(l, "Continue smoothly to the next surah", "Otomatis lanjut ke surah berikutnya")
    }
    static func audioCache(_ l: AppLanguage) -> String { t(l, "Audio Cache", "Cache Audio") }
    static func clearLabel(_ l: AppLanguage) -> String { t(l, "Clear", "Bersihkan") }
    static func secGoal(_ l: AppLanguage) -> String { t(l, "Reading Goal", "Target Bacaan") }
    static func dailyGoal(_ l: AppLanguage) -> String { t(l, "Daily Target", "Target Harian") }
    static func pagesPerDay(_ l: AppLanguage, _ n: Int) -> String {
        t(l, "\(n) \(n == 1 ? "page" : "pages") per day", "\(n) halaman per hari")
    }
    static func khatamProgress(_ l: AppLanguage) -> String { t(l, "Khatam Progress", "Progres Khatam") }
    static func resetLabel(_ l: AppLanguage) -> String { t(l, "Reset", "Reset") }
    static func resetConfirmTitle(_ l: AppLanguage) -> String {
        t(l, "Reset all khatam page progress and streak?", "Reset seluruh progres khatam dan beruntun?")
    }
    static func cancelLabel(_ l: AppLanguage) -> String { t(l, "Cancel", "Batal") }
    static func viewWelcome(_ l: AppLanguage) -> String { t(l, "Welcome Screen", "Halaman Awal") }

    // Simple About, Sources & Scholarly Disclaimer
    static func secAbout(_ l: AppLanguage) -> String { t(l, "About", "Tentang") }
    static func sourcesDisclaimerRow(_ l: AppLanguage) -> String {
        t(l, "Text Sources", "Sumber Teks")
    }
    static func sourcesDisclaimerValue(_ l: AppLanguage) -> String {
        t(l, "Rasm Uthmani", "Rasm Uthmani")
    }
    static func sourcesDisclaimerSub(_ l: AppLanguage) -> String {
        t(l, "Mushaf, translation & tafsir references", "Rujukan mushaf, terjemahan & tafsir")
    }
    static func tafsirSourceNote(_ l: AppLanguage, _ editionName: String) -> String {
        t(
            l,
            "Source: \(editionName). Consult qualified scholars for fiqh rulings.",
            "Sumber: \(editionName). Rujuk ustadz atau ulama untuk hukum fikih."
        )
    }
    static func tajwidAidNote(_ l: AppLanguage) -> String {
        t(
            l,
            "Visual Rasm Uthmani guide. Practice direct recitation (talaqqi) with a teacher.",
            "Panduan visual Rasm Uthmani. Pelajari bacaan langsung (talaqqi) bersama guru."
        )
    }

    // Muslim Daily, Qibla, Adhkar, Khatam & Ramadan
    static func qiblaTitle(_ l: AppLanguage) -> String { t(l, "Qibla", "Kiblat") }
    static func adhkarTitle(_ l: AppLanguage) -> String { t(l, "Adhkar", "Dzikir") }
    static func tasbihTitle(_ l: AppLanguage) -> String { t(l, "Tasbih", "Tasbih") }
    static func ramadanTitle(_ l: AppLanguage) -> String { t(l, "Ramadan", "Ramadhan") }
    static func dailyVerseTitle(_ l: AppLanguage) -> String { t(l, "Daily Verse", "Ayat Hari Ini") }
    static func beginReadingTitle(_ l: AppLanguage) -> String { t(l, "Begin Reading", "Mulai Membaca") }
    static func recentSpotsLabel(_ l: AppLanguage) -> String { t(l, "Recent Spots", "Posisi Terakhir") }
    static func versionLabel(_ l: AppLanguage) -> String { t(l, "Version", "Versi") }
    static func createdByLabel(_ l: AppLanguage) -> String { t(l, "Created By", "Dibuat Oleh") }
    static let copyrightLine = "© 2026 Ivan Affriandi"
    static let authorName = "Ivan Affriandi"

    // Sheets
    static func sheetThemes(_ l: AppLanguage) -> String { t(l, "Reading Themes", "Tema Bacaan") }
    static func sheetEditions(_ l: AppLanguage, _ count: Int) -> String {
        t(l, "\(count) themes · Light & Dark", "\(count) tema · Terang & Gelap")
    }
    static func secEssential(_ l: AppLanguage) -> String { t(l, "Paper & Ink", "Kertas & Tinta") }
    static func secAtmospheric(_ l: AppLanguage) -> String { t(l, "Serene Tones", "Nuansa Teduh") }
    static func sheetDisplay(_ l: AppLanguage) -> String { t(l, "Display & Type", "Tampilan Bacaan") }
    static func themeRowSub(_ l: AppLanguage, _ count: Int) -> String {
        t(l, "\(count) themes, each with Light & Dark", "\(count) tema dengan mode Terang & Gelap")
    }
    static func sheetJump(_ l: AppLanguage) -> String { t(l, "Quick Jump", "Lompat Cepat") }
    static func openNow(_ l: AppLanguage) -> String { t(l, "Go Now", "Buka Sekarang") }
    static func sheetRecitation(_ l: AppLanguage) -> String { t(l, "Recitation", "Murattal") }
    static func chooseReciter(_ l: AppLanguage) -> String { t(l, "Select Reciter", "Pilih Qari") }
    static func sleepTimer(_ l: AppLanguage) -> String { t(l, "Sleep Timer", "Pengatur Waktu Tidur") }
    static func downloadSurah(_ l: AppLanguage) -> String { t(l, "Download Surah", "Unduh Surah") }
    static func downloadedLabel(_ l: AppLanguage) -> String { t(l, "Downloaded", "Tersimpan") }
    static func playVerse(_ l: AppLanguage) -> String { t(l, "Play Verse", "Putar Ayat") }
    static func bookmarked(_ l: AppLanguage) -> String { t(l, "Saved", "Ditandai") }
    static func bookmark(_ l: AppLanguage) -> String { t(l, "Bookmark", "Tandai") }
    static func markLastRead(_ l: AppLanguage) -> String { t(l, "Set as Last Read", "Simpan Terakhir Dibaca") }
    static func saveNote(_ l: AppLanguage) -> String { t(l, "Save Note", "Simpan Catatan") }
    static func copyBoth(_ l: AppLanguage) -> String { t(l, "Copy Arabic & Translation", "Salin Arab & Terjemahan") }
    static func copyArabic(_ l: AppLanguage) -> String { t(l, "Copy Arabic Only", "Salin Teks Arab Saja") }
    static func shareCard(_ l: AppLanguage) -> String { t(l, "Share Verse Card", "Bagikan Kartu Ayat") }
    static func shareCardSub(_ l: AppLanguage) -> String {
        t(l, "Styled image matching your theme", "Gambar rapi sesuai tema aktif")
    }
    static func copyBothSub(_ l: AppLanguage) -> String { t(l, "Clean formatted text", "Format rapi siap tempel") }
    static func copyArabicSub(_ l: AppLanguage) -> String { t(l, "Uthmani script", "Rasm Uthmani") }

    // Toasts
    static func toastSavedLast(_ l: AppLanguage) -> String { t(l, "Last read updated", "Terakhir dibaca disimpan") }
    static func toastMarked(_ l: AppLanguage) -> String { t(l, "Verse bookmarked", "Ayat ditandai") }
    static func toastUnmarked(_ l: AppLanguage) -> String { t(l, "Bookmark removed", "Penanda dihapus") }
    static func toastHighlighted(_ l: AppLanguage, _ color: VerseHighlightColor) -> String {
        color == .none
            ? t(l, "Highlight removed", "Sorotan dihapus")
            : t(l, "Highlighted in \(color.title(for: l))", "Disorot warna \(color.title(for: l))")
    }
    static func toastNoteSaved(_ l: AppLanguage) -> String { t(l, "Note saved", "Catatan tersimpan") }
    static func toastCopied(_ l: AppLanguage) -> String { t(l, "Verse copied", "Ayat disalin") }
    static func toastArabicCopied(_ l: AppLanguage) -> String { t(l, "Arabic copied", "Teks Arab disalin") }
    static func toastCacheCleared(_ l: AppLanguage) -> String { t(l, "Audio cache cleared", "Cache audio dibersihkan") }
    static func toastProgressReset(_ l: AppLanguage) -> String { t(l, "Progress reset", "Progres direset") }
    static func audioError(_ l: AppLanguage) -> String {
        t(l, "Check your connection to play audio.", "Periksa koneksi internet untuk memutar audio.")
    }
}
