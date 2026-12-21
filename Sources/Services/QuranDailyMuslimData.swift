import Foundation

// MARK: - Authentic Verbatim Muslim Daily Library (Hisnul Muslim + Verbatim Qur'anic Du'as + Ramadan Du'as)

enum AdhkarCategory: String, CaseIterable, Identifiable, Sendable {
    case morning
    case evening
    case afterPrayer
    case quranicDua

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.morning, .indonesian): return "Pagi"
        case (.morning, .dutch): return "Ochtend"
        case (.morning, .french): return "Matin"
        case (.morning, .german): return "Morgen"
        case (.morning, .chinese): return "清晨"
        case (.morning, .japanese): return "朝"
        case (.morning, _): return "Morning"

        case (.evening, .indonesian): return "Petang"
        case (.evening, .dutch): return "Avond"
        case (.evening, .french): return "Soir"
        case (.evening, .german): return "Abend"
        case (.evening, .chinese): return "傍晚"
        case (.evening, .japanese): return "夕方"
        case (.evening, _): return "Evening"

        case (.afterPrayer, .indonesian): return "Ba'da Sholat"
        case (.afterPrayer, .dutch): return "Na het gebed"
        case (.afterPrayer, .french): return "Après la prière"
        case (.afterPrayer, .german): return "Nach dem Gebet"
        case (.afterPrayer, .chinese): return "拜后赞念"
        case (.afterPrayer, .japanese): return "礼拝後"
        case (.afterPrayer, _): return "After Prayer"

        case (.quranicDua, .indonesian): return "Doa Qur'an"
        case (.quranicDua, .dutch): return "Koranische Du'a"
        case (.quranicDua, .french): return "Du'a du Coran"
        case (.quranicDua, .german): return "Qur'an-Du'a"
        case (.quranicDua, .chinese): return "古兰经祈祷"
        case (.quranicDua, .japanese): return "クルアーンの祈り"
        case (.quranicDua, _): return "Qur'an Du'a"
        }
    }

    static func recommendedForCurrentHour(date: Date = Date()) -> AdhkarCategory {
        let hour = Calendar.current.component(.hour, from: date)
        if hour >= 4 && hour < 11 {
            return .morning
        } else if hour >= 15 && hour < 19 {
            return .evening
        } else {
            return .afterPrayer
        }
    }
}

struct AdhkarEntry: Identifiable, Sendable {
    let id: String
    let category: AdhkarCategory
    let titleEN: String
    let titleID: String
    let arabic: String
    let translationEN: String
    let translationID: String
    let sourceEN: String
    let sourceID: String
    let targetCount: Int
    /// Optional direct link into bundled Al-Qur'an Mushaf (when this dhikr/du'a is a Qur'an verse!)
    let surahNumber: Int?
    let ayahNumber: Int?

    func title(for lang: AppLanguage) -> String { lang == .english ? titleEN : titleID }
    func translation(for lang: AppLanguage) -> String { lang == .english ? translationEN : translationID }
    func source(for lang: AppLanguage) -> String { lang == .english ? sourceEN : sourceID }
}

struct QuranicDuaReference: Identifiable, Sendable {
    let surah: Int
    let ayah: Int
    let labelEN: String
    let labelID: String

    var id: String { "qdua-\(surah)-\(ayah)" }
    func label(for lang: AppLanguage) -> String { lang == .english ? labelEN : labelID }
}

enum QuranDailyMuslimLibrary {
    // MARK: - Curated Daily Reflective Verses (Rendered Verbatim from Bundled Rasm Uthmani Repository)

    static let dailyVerseReferences: [(surah: Int, ayah: Int)] = [
        (2, 152),  // So remember Me; I will remember you
        (2, 186),  // Indeed I am near, I respond to the invocation
        (2, 201),  // Rabbana atina fid-dunya hasanah
        (2, 286),  // Allah does not charge a soul except within its capacity
        (3, 8),    // Our Lord, let not our hearts deviate
        (3, 139),  // Do not weaken and do not grieve
        (3, 159),  // And when you have decided, then rely upon Allah
        (3, 173),  // Sufficient for us is Allah, and He is the best Disposer of affairs
        (6, 54),   // Your Lord has decreed upon Himself mercy
        (9, 51),   // Never will we be struck except by what Allah has decreed for us
        (13, 28),  // Unquestionably, by the remembrance of Allah hearts are assured
        (14, 7),   // If you are grateful, I will surely increase you
        (16, 97),  // Whoever does righteousness... We will give them a good life
        (18, 10),  // Our Lord, grant us from Yourself mercy
        (19, 96),  // Those who believe and do righteous deeds — the Most Merciful will appoint affection
        (20, 25),  // My Lord, expand for me my breast
        (21, 87),  // There is no deity except You; exalted are You
        (24, 35),  // Allah is the Light of the heavens and the earth
        (25, 74),  // Grant us from among our spouses and offspring comfort to our eyes
        (29, 69),  // Those who strive for Us — We will surely guide them
        (33, 41),  // O you who have believed, remember Allah with much remembrance
        (39, 53),  // Despair not of the mercy of Allah
        (40, 60),  // Call upon Me; I will respond to you
        (55, 13),  // So which of the favors of your Lord would you deny?
        (57, 4),   // And He is with you wherever you are
        (65, 3),   // Whoever relies upon Allah — then He is sufficient for him
        (93, 3),   // Your Lord has not taken leave of you
        (93, 5),   // And your Lord is going to give you, and you will be satisfied
        (94, 5),   // For indeed, with hardship will be ease
        (94, 6)    // Indeed, with hardship will be ease
    ]

    static func verseOfTheDay(for date: Date = Date()) -> (surah: Int, ayah: Int) {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        let idx = max(0, (dayOfYear - 1) % dailyVerseReferences.count)
        return dailyVerseReferences[idx]
    }

    // MARK: - 100% Verbatim Qur'anic Du'as (Rabbana & Rabbi — Linked Directly to Bundled Mushaf Verses!)

    static let quranicDuas: [QuranicDuaReference] = [
        QuranicDuaReference(surah: 2, ayah: 201, labelEN: "Goodness in This World & Hereafter", labelID: "Kebaikan Dunia & Akhirat"),
        QuranicDuaReference(surah: 2, ayah: 250, labelEN: "Patience & Steadfastness", labelID: "Kesabaran & Keteguhan"),
        QuranicDuaReference(surah: 2, ayah: 286, labelEN: "Ease, Forgiveness & Mercy", labelID: "Kemudahan & Ampunan"),
        QuranicDuaReference(surah: 3, ayah: 8, labelEN: "Steadfastness of Heart Upon Guidance", labelID: "Keteguhan Hati di Atas Hidayah"),
        QuranicDuaReference(surah: 3, ayah: 147, labelEN: "Forgiveness & Firmness", labelID: "Ampunan & Ketetapan Langkah"),
        QuranicDuaReference(surah: 7, ayah: 23, labelEN: "Repentance & Divine Mercy", labelID: "Taubat & Rahmat Allah"),
        QuranicDuaReference(surah: 14, ayah: 40, labelEN: "Establishing Prayer With Offspring", labelID: "Menjaga Sholat & Keturunan"),
        QuranicDuaReference(surah: 14, ayah: 41, labelEN: "Forgiveness for Parents & Believers", labelID: "Ampunan untuk Orang Tua"),
        QuranicDuaReference(surah: 17, ayah: 24, labelEN: "Mercy Upon Both Parents", labelID: "Kasih Sayang untuk Ibu Bapak"),
        QuranicDuaReference(surah: 18, ayah: 10, labelEN: "Mercy & Right Guidance in Affairs", labelID: "Rahmat & Kelurusan Urusan"),
        QuranicDuaReference(surah: 20, ayah: 25, labelEN: "Clarity & Ease of Chest (Musa's Du'a)", labelID: "Kelapangan Hati (Doa Nabi Musa)"),
        QuranicDuaReference(surah: 20, ayah: 114, labelEN: "Increase in Beneficial Knowledge", labelID: "Tambahan Ilmu yang Bermanfaat"),
        QuranicDuaReference(surah: 25, ayah: 74, labelEN: "Coolness of Eyes in Family & Piety", labelID: "Keluarga Penyejuk Mata"),
        QuranicDuaReference(surah: 59, ayah: 10, labelEN: "Pure Heart Toward Fellow Believers", labelID: "Hati yang Bersih dari Dengki")
    ]

    // MARK: - Authentic Hisnul Muslim Adhkar (Morning, Evening, Post-Prayer)

    static func entries(for category: AdhkarCategory) -> [AdhkarEntry] {
        switch category {
        case .morning: return morningEntries
        case .evening: return eveningEntries
        case .afterPrayer: return afterPrayerEntries
        case .quranicDua: return []
        }
    }

    static let morningEntries: [AdhkarEntry] = [
        AdhkarEntry(
            id: "m-kursi",
            category: .morning,
            titleEN: "Ayat Al-Kursi",
            titleID: "Ayat Kursi",
            arabic: "اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ",
            translationEN: "Allah, there is no deity except Him, the Ever-Living, the Sustainer of all existence. Neither drowsiness overtakes Him nor sleep. To Him belongs whatever is in the heavens and whatever is on the earth. Who is it that can intercede with Him except by His permission? He knows what is before them and what will be after them, and they encompass not a thing of His knowledge except for what He wills. His Kursi extends over the heavens and the earth, and their preservation tires Him not. And He is the Most High, the Most Great.",
            translationID: "Allah, tidak ada Tuhan selain Dia, Yang Mahahidup, Yang terus-menerus mengurus makhluk-Nya, tidak mengantuk dan tidak tidur. Milik-Nya apa yang ada di langit dan apa yang ada di bumi. Tidak ada yang dapat memberi syafaat di sisi-Nya tanpa izin-Nya. Dia mengetahui apa yang di hadapan mereka dan apa yang di belakang mereka, dan mereka tidak mengetahui sesuatu apa pun tentang ilmu-Nya melainkan apa yang Dia kehendaki. Kursi-Nya meliputi langit dan bumi. Dan Dia tidak merasa berat memelihara keduanya, dan Dia Mahatinggi, Mahabesar.",
            sourceEN: "QS. Al-Baqarah 2:255 · Hisnul Muslim no. 75",
            sourceID: "QS. Al-Baqarah 2:255 · Hisnul Muslim no. 75",
            targetCount: 1,
            surahNumber: 2,
            ayahNumber: 255
        ),
        AdhkarEntry(
            id: "m-ashbahna",
            category: .morning,
            titleEN: "Entering the Morning",
            titleID: "Dzikir Memasuki Pagi",
            arabic: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ",
            translationEN: "We have reached the morning and at this very time all sovereignty belongs to Allah, and all praise is for Allah. None has the right to be worshipped except Allah alone, without partner; to Him belongs all sovereignty and praise, and He is over all things omnipotent.",
            translationID: "Kami telah memasuki waktu pagi dan kerajaan hanya milik Allah, segala puji bagi Allah. Tidak ada ilah yang berhak disembah selain Allah semata, tiada sekutu bagi-Nya. Milik-Nya kerajaan dan bagi-Nya pujian, dan Dia Mahakuasa atas segala sesuatu.",
            sourceEN: "Sahih Muslim no. 2723",
            sourceID: "HR. Muslim no. 2723",
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "m-sayyidul",
            category: .morning,
            titleEN: "Sayyidul Istighfar",
            titleID: "Sayyidul Istighfar",
            arabic: "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَىٰ عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ",
            translationEN: "O Allah, You are my Lord, none has the right to be worshipped except You. You created me and I am Your servant, and I abide to Your covenant and promise as best I can. I seek refuge in You from the evil of what I have done. I acknowledge Your favor upon me and I acknowledge my sin, so forgive me, for verily none can forgive sins except You.",
            translationID: "Ya Allah, Engkau adalah Rabbku, tidak ada ilah yang berhak disembah selain Engkau. Engkaulah yang menciptakanku dan aku adalah hamba-Mu. Aku menetapi perjanjian dan janji-Mu sedaya mampuku. Aku berlindung kepada-Mu dari keburukan perbuatanku, aku mengakui nikmat-Mu kepadaku dan aku mengakui dosaku, maka ampunilah aku, karena sesungguhnya tidak ada yang mengampuni dosa selain Engkau.",
            sourceEN: "Sahih Al-Bukhari no. 6306",
            sourceID: "HR. Bukhari no. 6306",
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "m-bismillah-3",
            category: .morning,
            titleEN: "Protection From Harm",
            titleID: "Perlindungan dari Bahaya",
            arabic: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ",
            translationEN: "In the Name of Allah, with Whose Name nothing on earth or in heaven can cause harm, and He is the All-Hearing, the All-Knowing.",
            translationID: "Dengan nama Allah yang bila disebut, segala sesuatu di bumi dan langit tidak akan berbahaya, Dia-lah Yang Maha Mendengar lagi Maha Mengetahui.",
            sourceEN: "Abu Dawud no. 5088 · At-Tirmidhi no. 3388",
            sourceID: "HR. Abu Dawud no. 5088 · Tirmidzi no. 3388",
            targetCount: 3,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "m-ikhlas-3",
            category: .morning,
            titleEN: "Al-Ikhlas, Al-Falaq & An-Nas",
            titleID: "Al-Ikhlas, Al-Falaq & An-Nas",
            arabic: "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ",
            translationEN: "Recite Surah Al-Ikhlas, Surah Al-Falaq, and Surah An-Nas three times each in the morning and evening; they will suffice you in everything.",
            translationID: "Membaca Surah Al-Ikhlas, Al-Falaq, dan An-Nas masing-masing 3 kali di waktu pagi dan petang mencukupimu dari segala sesuatu.",
            sourceEN: "Abu Dawud no. 5082 · At-Tirmidhi no. 3575",
            sourceID: "HR. Abu Dawud no. 5082 · Tirmidzi no. 3575",
            targetCount: 3,
            surahNumber: 112,
            ayahNumber: 1
        ),
        AdhkarEntry(
            id: "m-subhanallah-100",
            category: .morning,
            titleEN: "Subhanallahi wa Bihamdih",
            titleID: "Subhanallahi wa Bihamdih",
            arabic: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
            translationEN: "Glory is to Allah and praise is to Him.",
            translationID: "Mahasuci Allah dan segala puji bagi-Nya.",
            sourceEN: "Sahih Muslim no. 2692",
            sourceID: "HR. Muslim no. 2692",
            targetCount: 100,
            surahNumber: nil,
            ayahNumber: nil
        )
    ]

    static let eveningEntries: [AdhkarEntry] = [
        AdhkarEntry(
            id: "e-amsayna",
            category: .evening,
            titleEN: "Entering the Evening",
            titleID: "Dzikir Memasuki Petang",
            arabic: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ",
            translationEN: "We have reached the evening and at this very time all sovereignty belongs to Allah, and all praise is for Allah. None has the right to be worshipped except Allah alone, without partner; to Him belongs all sovereignty and praise, and He is over all things omnipotent.",
            translationID: "Kami telah memasuki waktu petang dan kerajaan hanya milik Allah, segala puji bagi Allah. Tidak ada ilah yang berhak disembah selain Allah semata, tiada sekutu bagi-Nya. Milik-Nya kerajaan dan bagi-Nya pujian, dan Dia Mahakuasa atas segala sesuatu.",
            sourceEN: "Sahih Muslim no. 2723",
            sourceID: "HR. Muslim no. 2723",
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "e-kursi",
            category: .evening,
            titleEN: "Ayat Al-Kursi",
            titleID: "Ayat Kursi",
            arabic: "اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ",
            translationEN: "Allah, there is no deity except Him, the Ever-Living, the Sustainer of all existence. Neither drowsiness overtakes Him nor sleep. To Him belongs whatever is in the heavens and whatever is on the earth. Who is it that can intercede with Him except by His permission? He knows what is before them and what will be after them, and they encompass not a thing of His knowledge except for what He wills. His Kursi extends over the heavens and the earth, and their preservation tires Him not. And He is the Most High, the Most Great.",
            translationID: "Allah, tidak ada Tuhan selain Dia, Yang Mahahidup, Yang terus-menerus mengurus makhluk-Nya, tidak mengantuk dan tidak tidur. Milik-Nya apa yang ada di langit dan apa yang ada di bumi. Tidak ada yang dapat memberi syafaat di sisi-Nya tanpa izin-Nya. Dia mengetahui apa yang di hadapan mereka dan apa yang di belakang mereka, dan mereka tidak mengetahui sesuatu apa pun tentang ilmu-Nya melainkan apa yang Dia kehendaki. Kursi-Nya meliputi langit dan bumi. Dan Dia tidak merasa berat memelihara keduanya, dan Dia Mahatinggi, Mahabesar.",
            sourceEN: "QS. Al-Baqarah 2:255 · Hisnul Muslim no. 75",
            sourceID: "QS. Al-Baqarah 2:255 · Hisnul Muslim no. 75",
            targetCount: 1,
            surahNumber: 2,
            ayahNumber: 255
        ),
        AdhkarEntry(
            id: "e-sayyidul",
            category: .evening,
            titleEN: "Sayyidul Istighfar",
            titleID: "Sayyidul Istighfar",
            arabic: "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَىٰ عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ",
            translationEN: "O Allah, You are my Lord, none has the right to be worshipped except You. You created me and I am Your servant, and I abide to Your covenant and promise as best I can. I seek refuge in You from the evil of what I have done. I acknowledge Your favor upon me and I acknowledge my sin, so forgive me, for verily none can forgive sins except You.",
            translationID: "Ya Allah, Engkau adalah Rabbku, tidak ada ilah yang berhak disembah selain Engkau. Engkaulah yang menciptakanku dan aku adalah hamba-Mu. Aku menetapi perjanjian dan janji-Mu sedaya mampuku. Aku berlindung kepada-Mu dari keburukan perbuatanku, aku mengakui nikmat-Mu kepadaku dan aku mengakui dosaku, maka ampunilah aku, karena sesungguhnya tidak ada yang mengampuni dosa selain Engkau.",
            sourceEN: "Sahih Al-Bukhari no. 6306",
            sourceID: "HR. Bukhari no. 6306",
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "e-kalimatillah",
            category: .evening,
            titleEN: "Refuge in Allah's Perfect Words",
            titleID: "Berlindung dengan Kalimat Allah",
            arabic: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ",
            translationEN: "I seek refuge in the Perfect Words of Allah from the evil of what He has created.",
            translationID: "Aku berlindung dengan kalimat-kalimat Allah yang sempurna dari kejahatan makhluk yang diciptakan-Nya.",
            sourceEN: "Sahih Muslim no. 2709",
            sourceID: "HR. Muslim no. 2709",
            targetCount: 3,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "e-bismillah-3",
            category: .evening,
            titleEN: "Protection From Harm",
            titleID: "Perlindungan dari Bahaya",
            arabic: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ",
            translationEN: "In the Name of Allah, with Whose Name nothing on earth or in heaven can cause harm, and He is the All-Hearing, the All-Knowing.",
            translationID: "Dengan nama Allah yang bila disebut, segala sesuatu di bumi dan langit tidak akan berbahaya, Dia-lah Yang Maha Mendengar lagi Maha Mengetahui.",
            sourceEN: "Abu Dawud no. 5088 · At-Tirmidhi no. 3388",
            sourceID: "HR. Abu Dawud no. 5088 · Tirmidzi no. 3388",
            targetCount: 3,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "e-ikhlas-3",
            category: .evening,
            titleEN: "Al-Ikhlas, Al-Falaq & An-Nas",
            titleID: "Al-Ikhlas, Al-Falaq & An-Nas",
            arabic: "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ",
            translationEN: "Recite Surah Al-Ikhlas, Surah Al-Falaq, and Surah An-Nas three times each in the evening.",
            translationID: "Membaca Surah Al-Ikhlas, Al-Falaq, dan An-Nas masing-masing 3 kali di waktu petang.",
            sourceEN: "Abu Dawud no. 5082 · At-Tirmidhi no. 3575",
            sourceID: "HR. Abu Dawud no. 5082 · Tirmidzi no. 3575",
            targetCount: 3,
            surahNumber: 112,
            ayahNumber: 1
        )
    ]

    static let afterPrayerEntries: [AdhkarEntry] = [
        AdhkarEntry(
            id: "p-istighfar",
            category: .afterPrayer,
            titleEN: "Istighfar & Salam",
            titleID: "Istighfar & Salam",
            arabic: "أَسْتَغْفِرُ اللَّهَ (٣×) اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ",
            translationEN: "I seek forgiveness from Allah (3x). O Allah, You are As-Salam (Peace) and from You is all peace; blessed are You, O Possessor of majesty and honor.",
            translationID: "Aku memohon ampun kepada Allah (3x). Ya Allah, Engkaulah As-Salam (keselamatan) dan dari-Mu keselamatan, Mahasuci Engkau wahai Pemilik keagungan dan kemuliaan.",
            sourceEN: "Sahih Muslim no. 591",
            sourceID: "HR. Muslim no. 591",
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "p-subhanallah",
            category: .afterPrayer,
            titleEN: "Tasbih · Subhanallah",
            titleID: "Tasbih · Subhanallah",
            arabic: "سُبْحَانَ اللَّهِ",
            translationEN: "Glory is to Allah.",
            translationID: "Mahasuci Allah.",
            sourceEN: "Sahih Muslim no. 597",
            sourceID: "HR. Muslim no. 597",
            targetCount: 33,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "p-alhamdulillah",
            category: .afterPrayer,
            titleEN: "Tahmid · Alhamdulillah",
            titleID: "Tahmid · Alhamdulillah",
            arabic: "الْحَمْدُ لِلَّهِ",
            translationEN: "All praise belongs to Allah.",
            translationID: "Segala puji bagi Allah.",
            sourceEN: "Sahih Muslim no. 597",
            sourceID: "HR. Muslim no. 597",
            targetCount: 33,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "p-allahuakbar",
            category: .afterPrayer,
            titleEN: "Takbir · Allahu Akbar",
            titleID: "Takbir · Allahu Akbar",
            arabic: "اللَّهُ أَكْبَرُ",
            translationEN: "Allah is the Greatest.",
            translationID: "Allah Mahabesar.",
            sourceEN: "Sahih Muslim no. 597",
            sourceID: "HR. Muslim no. 597",
            targetCount: 33,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "p-tahlil-100",
            category: .afterPrayer,
            titleEN: "Completing the Hundred",
            titleID: "Tahlil Penyempurna ke-100",
            arabic: "لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ",
            translationEN: "None has the right to be worshipped except Allah alone, without partner; to Him belongs all sovereignty and praise, and He is over all things omnipotent.",
            translationID: "Tidak ada ilah yang berhak disembah selain Allah semata, tiada sekutu bagi-Nya. Milik-Nya kerajaan dan bagi-Nya pujian, dan Dia Mahakuasa atas segala sesuatu.",
            sourceEN: "Sahih Muslim no. 597",
            sourceID: "HR. Muslim no. 597",
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        )
    ]

    // MARK: - Authentic Ramadan & Fasting Du'as

    struct RamadanDuaItem: Identifiable, Sendable {
        let id: String
        let titleEN: String
        let titleID: String
        let arabic: String
        let translationEN: String
        let translationID: String
        let sourceEN: String
        let sourceID: String
    }

    static let ramadanDuas: [RamadanDuaItem] = [
        RamadanDuaItem(
            id: "ramadan-iftar",
            titleEN: "Upon Breaking the Fast (Iftar)",
            titleID: "Doa Berbuka Puasa",
            arabic: "ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ",
            translationEN: "The thirst has gone, the veins are moistened, and the reward is confirmed, if Allah wills.",
            translationID: "Telah hilang rasa haus, telah basah urat-urat, dan telah tetap pahala, insya Allah.",
            sourceEN: "Sunan Abi Dawud no. 2357 (Hasan)",
            sourceID: "HR. Abu Dawud no. 2357 (Hasan)"
        ),
        RamadanDuaItem(
            id: "ramadan-qadr",
            titleEN: "Du'a for Laylatul Qadr",
            titleID: "Doa Malam Lailatul Qadar",
            arabic: "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي",
            translationEN: "O Allah, indeed You are Pardoning and love pardon, so pardon me.",
            translationID: "Ya Allah, sesungguhnya Engkau Maha Pemaaf dan menyukai pemaafan, maka maafkanlah aku.",
            sourceEN: "Jami' At-Tirmidhi no. 3513 (Sahih)",
            sourceID: "HR. Tirmidzi no. 3513 (Shahih)"
        )
    ]
}
