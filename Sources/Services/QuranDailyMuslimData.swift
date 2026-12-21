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

struct AdhkarLocalizedText: Sendable {
    let en: String
    let id: String
    let nl: String
    let fr: String
    let de: String
    let zh: String
    let ja: String

    func value(for lang: AppLanguage) -> String {
        L.m(lang, en: en, id: id, nl: nl, fr: fr, de: de, zh: zh, ja: ja)
    }
}

struct AdhkarEntry: Identifiable, Sendable {
    let id: String
    let category: AdhkarCategory
    let titleText: AdhkarLocalizedText
    let arabic: String
    let translationText: AdhkarLocalizedText
    let sourceText: AdhkarLocalizedText
    let targetCount: Int
    /// Optional direct link into bundled Al-Qur'an Mushaf (when this dhikr/du'a is a Qur'an verse!)
    let surahNumber: Int?
    let ayahNumber: Int?

    func title(for lang: AppLanguage) -> String { titleText.value(for: lang) }
    func translation(for lang: AppLanguage) -> String { translationText.value(for: lang) }
    func source(for lang: AppLanguage) -> String { sourceText.value(for: lang) }
}

struct QuranicDuaReference: Identifiable, Sendable {
    let surah: Int
    let ayah: Int
    let labelText: AdhkarLocalizedText

    var id: String { "qdua-\(surah)-\(ayah)" }
    func label(for lang: AppLanguage) -> String { labelText.value(for: lang) }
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
        QuranicDuaReference(surah: 2, ayah: 201, labelText: .init(en: "Goodness in This World & Hereafter", id: "Kebaikan Dunia & Akhirat", nl: "Het goede in deze wereld & het Hiernamaals", fr: "Le bien ici-bas et dans l’au-delà", de: "Das Gute im Diesseits & Jenseits", zh: "今世与后世的美好", ja: "現世と来世の善")),
        QuranicDuaReference(surah: 2, ayah: 250, labelText: .init(en: "Patience & Steadfastness", id: "Kesabaran & Keteguhan", nl: "Geduld & standvastigheid", fr: "Patience & fermeté", de: "Geduld & Standhaftigkeit", zh: "坚忍与稳固", ja: "忍耐と不屈の心")),
        QuranicDuaReference(surah: 2, ayah: 286, labelText: .init(en: "Ease, Forgiveness & Mercy", id: "Kemudahan & Ampunan", nl: "Verlichting, vergeving & genade", fr: "Facilité, pardon & miséricorde", de: "Erleichterung, Vergebung & Barmherzigkeit", zh: "宽免、饶恕与慈悯", ja: "安易・赦し・慈悲")),
        QuranicDuaReference(surah: 3, ayah: 8, labelText: .init(en: "Steadfastness of Heart Upon Guidance", id: "Keteguhan Hati di Atas Hidayah", nl: "Standvastigheid van het hart op leiding", fr: "Fermeté du cœur sur la guidée", de: "Festigkeit des Herzens auf der Rechtleitung", zh: "得正道后心灵坚定", ja: "導きの上での心の堅固さ")),
        QuranicDuaReference(surah: 3, ayah: 147, labelText: .init(en: "Forgiveness & Firmness", id: "Ampunan & Ketetapan Langkah", nl: "Vergeving & vaste schreden", fr: "Pardon & fermeté des pas", de: "Vergebung & fester Stand", zh: "宽恕与坚定步伐", ja: "罪の赦しと確かな歩み")),
        QuranicDuaReference(surah: 7, ayah: 23, labelText: .init(en: "Repentance & Divine Mercy", id: "Taubat & Rahmat Allah", nl: "Berouw & goddelijke genade", fr: "Repentir & miséricorde divine", de: "Reue & göttliche Barmherzigkeit", zh: "悔罪与真主的慈悯", ja: "悔悟とアッラーの慈悲")),
        QuranicDuaReference(surah: 14, ayah: 40, labelText: .init(en: "Establishing Prayer With Offspring", id: "Menjaga Sholat & Keturunan", nl: "Het gebed onderhouden met nakomelingen", fr: "Accomplir la prière avec sa descendance", de: "Das Gebet mit den Nachkommen verrichten", zh: "自身与后裔谨守拜功", ja: "自身と子孫の礼拝の確立")),
        QuranicDuaReference(surah: 14, ayah: 41, labelText: .init(en: "Forgiveness for Parents & Believers", id: "Ampunan untuk Orang Tua", nl: "Vergeving voor ouders & gelovigen", fr: "Pardon pour les parents & croyants", de: "Vergebung für Eltern & Gläubige", zh: "为双亲与众信士祈求饶恕", ja: "両親と信者たちへの赦し")),
        QuranicDuaReference(surah: 17, ayah: 24, labelText: .init(en: "Mercy Upon Both Parents", id: "Kasih Sayang untuk Ibu Bapak", nl: "Genade voor beide ouders", fr: "Miséricorde envers les deux parents", de: "Barmherzigkeit für beide Eltern", zh: "祈求慈悯养育之双亲", ja: "育ててくれた両親への慈悲")),
        QuranicDuaReference(surah: 18, ayah: 10, labelText: .init(en: "Mercy & Right Guidance in Affairs", id: "Rahmat & Kelurusan Urusan", nl: "Genade & rechte leiding", fr: "Miséricorde & droiture", de: "Barmherzigkeit & rechte Führung", zh: "赐予慈悯与诸事端正", ja: "慈悲と物事の正しい導き")),
        QuranicDuaReference(surah: 20, ayah: 25, labelText: .init(en: "Clarity & Ease of Chest (Musa's Du'a)", id: "Kelapangan Hati (Doa Nabi Musa)", nl: "Verruiming van het hart (Du'a van Musa)", fr: "Ouverture de la poitrine (Du'a de Moussa)", de: "Weite der Brust (Du'a von Musa)", zh: "开阔胸怀（穆萨圣人之祈祷）", ja: "胸を広く開く祈り（ムーサーの祈り）")),
        QuranicDuaReference(surah: 20, ayah: 114, labelText: .init(en: "Increase in Beneficial Knowledge", id: "Tambahan Ilmu yang Bermanfaat", nl: "Toename in nuttige kennis", fr: "Accroissement en science utile", de: "Mehrung an nützlichem Wissen", zh: "增长有益的知识", ja: "有益な知識の増進")),
        QuranicDuaReference(surah: 25, ayah: 74, labelText: .init(en: "Coolness of Eyes in Family & Piety", id: "Keluarga Penyejuk Mata", nl: "Verkoeling der ogen in gezin & godsvrucht", fr: "Fraîcheur des yeux dans la famille", de: "Augentrost in Familie & Frömmigkeit", zh: "赐予令人欣慰的眷属与虔诚", ja: "目の涼みとなる家族と敬虔さ")),
        QuranicDuaReference(surah: 59, ayah: 10, labelText: .init(en: "Pure Heart Toward Fellow Believers", id: "Hati yang Bersih dari Dengki", nl: "Een zuiver hart jegens medegelovigen", fr: "Un cœur pur envers les croyants", de: "Ein reines Herz gegenüber Mitgläubigen", zh: "对众信士心怀纯净无怨", ja: "信者たちへの清らかな心"))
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

    private static let kursiTitle = AdhkarLocalizedText(en: "Ayat Al-Kursi", id: "Ayat Kursi", nl: "Ayat Al-Kursi (Het Troonvers)", fr: "Ayat Al-Kursi (Verset du Trône)", de: "Ayat Al-Kursi (Thronvers)", zh: "库尔西经文（宝座经文）", ja: "アーヤトル・クルスィー（玉座の節）")
    private static let kursiTranslation = AdhkarLocalizedText(
        en: "Allah, there is no deity except Him, the Ever-Living, the Sustainer of all existence. Neither drowsiness overtakes Him nor sleep. To Him belongs whatever is in the heavens and whatever is on the earth. Who is it that can intercede with Him except by His permission? He knows what is before them and what will be after them, and they encompass not a thing of His knowledge except for what He wills. His Kursi extends over the heavens and the earth, and their preservation tires Him not. And He is the Most High, the Most Great.",
        id: "Allah, tidak ada Tuhan selain Dia, Yang Mahahidup, Yang terus-menerus mengurus makhluk-Nya, tidak mengantuk dan tidak tidur. Milik-Nya apa yang ada di langit dan apa yang ada di bumi. Tidak ada yang dapat memberi syafaat di sisi-Nya tanpa izin-Nya. Dia mengetahui apa yang di hadapan mereka dan apa yang di belakang mereka, dan mereka tidak mengetahui sesuatu apa pun tentang ilmu-Nya melainkan apa yang Dia kehendaki. Kursi-Nya meliputi langit dan bumi. Dan Dia tidak merasa berat memelihara keduanya, dan Dia Mahatinggi, Mahabesar.",
        nl: "Allah, er is geen god dan Hij, de Levende, de Zelfbestaande. Sluimer noch slaap overmant Hem. Aan Hem behoort wat in de hemelen en wat op de aarde is. Wie is degene die bij Hem kan bemiddelen zonder Zijn toestemming? Hij weet wat vóór hen is en wat achter hen is, en zij omvatten niets van Zijn kennis behalve wat Hij wil. Zijn Zetel strekt zich uit over de hemelen en de aarde en het waken over beide vermoeit Hem niet. En Hij is de Verhevene, de Almachtige.",
        fr: "Allah ! Point de divinité à part Lui, le Vivant, Celui qui subsiste par Lui-même. Ni somnolence ni sommeil ne Le saisissent. À Lui appartient tout ce qui est dans les cieux et sur la terre. Qui peut intercéder auprès de Lui sans Sa permission ? Il connaît leur passé et leur futur. Et, de Sa science, ils n’embrassent que ce qu’Il veut. Son Trône déborde les cieux et la terre, dont la garde ne Lui coûte aucune peine. Et Il est le Très Haut, le Très Grand.",
        de: "Allah – es gibt keinen Gott außer Ihm, dem Lebendigen und Beständigen. Ihn überkommt weder Schlummer noch Schlaf. Ihm gehört alles, was in den Himmeln und was auf der Erde ist. Wer ist es denn, der bei Ihm Fürsprache einlegen könnte außer mit Seiner Erlaubnis? Er weiß, was vor ihnen und was hinter ihnen liegt, sie aber umfassen nichts von Seinem Wissen – außer, was Er will. Sein Thronschemel umfasst die Himmel und die Erde, und ihre Behütung beschwert Ihn nicht. Er ist der Erhabene und Allgewaltige.",
        zh: "真主，除他外绝无应受崇拜的；他是永生不灭的，是维护万物的；瞌睡不能侵犯他，睡眠不能克服他；天地万物都是他的；不经他的许可，谁能在他那里替人说情呢？他知道他们面前的事，和他们身后的事；除他所启示的外，他们绝不能窥测他的玄妙；他的知觉，包罗天地。天地的维持，不能使他疲倦。他确是至尊的，确是至大的。",
        ja: "アッラー、かれの外に神はなく、永遠に生き続け、万有を自存させられる御方。まどろみも眠りもかれを襲うことはない。天にあり地にあるすべてのものは、かれの有である。かれの許しなくして、誰がかれのもとで執り成しできようか。かれの玉座は天と地を覆い、その守護もかれを疲れさせない。かれは至高にして至大であられる。"
    )
    private static let kursiSource = AdhkarLocalizedText(en: "QS. Al-Baqarah 2:255 · Hisnul Muslim no. 75", id: "QS. Al-Baqarah 2:255 · Hisnul Muslim no. 75", nl: "QS. Al-Baqarah 2:255 · Hisnul Muslim nr. 75", fr: "QS. Al-Baqarah 2:255 · Hisnul Muslim n° 75", de: "QS. Al-Baqarah 2:255 · Hisnul Muslim Nr. 75", zh: "黄牛章 2:255 · 穆斯林堡垒 第 75 则", ja: "雌牛章 2:255 · ムスリムの砦 第75番")

    private static let sayyidulTitle = AdhkarLocalizedText(en: "Sayyidul Istighfar", id: "Sayyidul Istighfar", nl: "Sayyidul Istighfar (Meestersmeekbede om vergeving)", fr: "Sayyidul Istighfar (Maître imploration du pardon)", de: "Sayyidul Istighfar (Hauptbittgebet um Vergebung)", zh: "求恕主词（Sayyidul Istighfar）", ja: "サイイドゥル・イスティグファール")
    private static let sayyidulTranslation = AdhkarLocalizedText(
        en: "O Allah, You are my Lord, none has the right to be worshipped except You. You created me and I am Your servant, and I abide to Your covenant and promise as best I can. I seek refuge in You from the evil of what I have done. I acknowledge Your favor upon me and I acknowledge my sin, so forgive me, for verily none can forgive sins except You.",
        id: "Ya Allah, Engkau adalah Rabbku, tidak ada ilah yang berhak disembah selain Engkau. Engkaulah yang menciptakanku dan aku adalah hamba-Mu. Aku menetapi perjanjian dan janji-Mu sedaya mampuku. Aku berlindung kepada-Mu dari keburukan perbuatanku, aku mengakui nikmat-Mu kepadaku dan aku mengakui dosaku, maka ampunilah aku, karena sesungguhnya tidak ada yang mengampuni dosa selain Engkau.",
        nl: "O Allah, U bent mijn Heer, niemand heeft het recht aanbeden te worden behalve U. U hebt mij geschapen en ik ben Uw dienaar, en ik houd mij naar mijn beste vermogen aan Uw verbond en belofte. Ik zoek mijn toevlucht bij U tegen het kwaad van wat ik heb verricht. Ik erken Uw gunst aan mij en ik erken mijn zonde; vergeef mij dus, want niemand vergeeft de zonden behalve U.",
        fr: "Ô Allah, Tu es mon Seigneur, nul n’est en droit d’être adoré sinon Toi. Tu m’as créé et je suis Ton serviteur, et je me tiens à Ton pacte et à Ta promesse autant que je le peux. Je cherche refuge auprès de Toi contre le mal que j’ai commis. Je reconnais Ton bienfait envers moi et je reconnais mon péché ; pardonne-moi donc, car nul ne pardonne les péchés sinon Toi.",
        de: "O Allah, Du bist mein Herr, niemand hat das Recht angebetet zu werden außer Dir. Du hast mich erschaffen und ich bin Dein Diener, und ich halte an Deinem Bund und Versprechen fest, so gut ich kann. Ich suche Zuflucht bei Dir vor dem Übel dessen, was ich getan habe. Ich erkenne Deine Gnade an mir an und bekenne meine Sünde; so vergib mir, denn niemand vergibt die Sünden außer Dir.",
        zh: "主啊，你是我的养主，除你外绝无应受崇拜者。你创造了我，我是你的仆人，我尽己所能坚守对你的盟约与许诺。我求你护佑，免遭我所行恶事之害。我承认你赐予我的恩典，也承认我的罪过；求你饶恕我，因为除你之外绝无人能饶恕罪过。",
        ja: "アッラーよ、あなたは私の主であり、あなたの他に崇拝に値するものはいません。あなたは私を創られ、私はあなたの僕です。私は力の限りあなたの契約と約束を守ります。私が行った悪からあなたに庇護を求め、私へのあなたの恩恵と自らの罪を認めます。どうか私をお赦しください。あなた以外に罪を赦せる者はいないのですから。"
    )
    private static let bukhari6306 = AdhkarLocalizedText(en: "Sahih Al-Bukhari no. 6306", id: "HR. Bukhari no. 6306", nl: "Sahih Al-Bukhari nr. 6306", fr: "Sahih Al-Boukhari n° 6306", de: "Sahih Al-Buchari Nr. 6306", zh: "布哈里圣训实录 第 6306 则", ja: "サヒーフ・アル＝ブハーリー 第6306番")

    private static let harmTitle = AdhkarLocalizedText(en: "Protection From Harm", id: "Perlindungan dari Bahaya", nl: "Bescherming tegen kwaad", fr: "Protection contre tout mal", de: "Schutz vor Schaden", zh: "免受灾害护佑词", ja: "災厄からの守護")
    private static let harmTranslation = AdhkarLocalizedText(
        en: "In the Name of Allah, with Whose Name nothing on earth or in heaven can cause harm, and He is the All-Hearing, the All-Knowing.",
        id: "Dengan nama Allah yang bila disebut, segala sesuatu di bumi dan langit tidak akan berbahaya, Dia-lah Yang Maha Mendengar lagi Maha Mengetahui.",
        nl: "In de Naam van Allah, met Wiens Naam niets op aarde of in de hemel schade kan berokkenen, en Hij is de Alhorende, de Alwetende.",
        fr: "Au nom d’Allah, tel qu’en compagnie de Son Nom rien sur terre ni au ciel ne peut nuire, et Il est l’Audient, l’Omniscient.",
        de: "Im Namen Allahs, mit Dessen Namen nichts auf der Erde und im Himmel Schaden zufügen kann, und Er ist der Allhörende, der Allwissende.",
        zh: "奉真主之名，凭着他的尊名，天地间万物皆不能为害，他是全聪的、全知的。",
        ja: "アッラーの御名において。その御名と共にあれば、地上のものも天のものも何一つ害を及ぼすことはできない。かれは全聴にして全知であられる。"
    )
    private static let abuDawud5088 = AdhkarLocalizedText(en: "Abu Dawud no. 5088 · At-Tirmidhi no. 3388", id: "HR. Abu Dawud no. 5088 · Tirmidzi no. 3388", nl: "Abu Dawud nr. 5088 · At-Tirmidhi nr. 3388", fr: "Abou Daoud n° 5088 · At-Tirmidhi n° 3388", de: "Abu Dawud Nr. 5088 · At-Tirmidhi Nr. 3388", zh: "艾卜·达吾德 5088 · 提尔密济 3388", ja: "アブー・ダーウード 5088 · ティルミズィー 3388")
    private static let abuDawud5082 = AdhkarLocalizedText(en: "Abu Dawud no. 5082 · At-Tirmidhi no. 3575", id: "HR. Abu Dawud no. 5082 · Tirmidzi no. 3575", nl: "Abu Dawud nr. 5082 · At-Tirmidhi nr. 3575", fr: "Abou Daoud n° 5082 · At-Tirmidhi n° 3575", de: "Abu Dawud Nr. 5082 · At-Tirmidhi Nr. 3575", zh: "艾卜·达吾德 5082 · 提尔密济 3575", ja: "アブー・ダーウード 5082 · ティルミズィー 3575")

    static let morningEntries: [AdhkarEntry] = [
        AdhkarEntry(
            id: "m-kursi",
            category: .morning,
            titleText: kursiTitle,
            arabic: "اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ",
            translationText: kursiTranslation,
            sourceText: kursiSource,
            targetCount: 1,
            surahNumber: 2,
            ayahNumber: 255
        ),
        AdhkarEntry(
            id: "m-ashbahna",
            category: .morning,
            titleText: .init(en: "Entering the Morning", id: "Dzikir Memasuki Pagi", nl: "Het intreden van de ochtend", fr: "Invocation du matin", de: "Eintritt in den Morgen", zh: "清晨赞词", ja: "朝を迎えるズィクル"),
            arabic: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ",
            translationText: .init(
                en: "We have reached the morning and at this very time all sovereignty belongs to Allah, and all praise is for Allah. None has the right to be worshipped except Allah alone, without partner; to Him belongs all sovereignty and praise, and He is over all things omnipotent.",
                id: "Kami telah memasuki waktu pagi dan kerajaan hanya milik Allah, segala puji bagi Allah. Tidak ada ilah yang berhak disembah selain Allah semata, tiada sekutu bagi-Nya. Milik-Nya kerajaan dan bagi-Nya pujian, dan Dia Mahakuasa atas segala sesuatu.",
                nl: "Wij hebben de ochtend bereikt en op dit moment behoort alle heerschappij aan Allah, en alle lof is voor Allah. Niemand heeft het recht aanbeden te worden behalve Allah alleen, zonder deelgenoot; aan Hem behoort de heerschappij en de lof, en Hij is over alle dingen Almachtig.",
                fr: "Nous voici au matin et la royauté appartient à Allah ; louange à Allah. Nul n’est en droit d’être adoré sinon Allah Seul, sans associé. À Lui la royauté, à Lui la louange et Il est Omnipotent.",
                de: "Wir haben den Morgen erreicht und die gesamte Herrschaft gehört Allah, und alles Lob gebührt Allah. Niemand hat das Recht angebetet zu werden außer Allah allein, ohne Teilhaber; Ihm gehört die Herrschaft und das Lob, und Er ist über alle Dinge mächtig.",
                zh: "我们进入了清晨，一切王权归于真主，一切赞颂归于真主。除独一无偶的真主外绝无应受崇拜者；王权归他，赞颂归他，他对万事是全能的。",
                ja: "私たちは朝を迎え、大権はアッラーに属します。すべての称賛はアッラーにあります。唯一で共同者のないアッラーの他に崇拝に値するものはなく、大権と称賛はかれに属し、かれはすべてに全能であられます。"
            ),
            sourceText: .init(en: "Sahih Muslim no. 2723", id: "HR. Muslim no. 2723", nl: "Sahih Muslim nr. 2723", fr: "Sahih Mouslim n° 2723", de: "Sahih Muslim Nr. 2723", zh: "穆斯林圣训实录 第 2723 则", ja: "サヒーフ・ムスリム 第2723番"),
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "m-sayyidul",
            category: .morning,
            titleText: sayyidulTitle,
            arabic: "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَىٰ عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ",
            translationText: sayyidulTranslation,
            sourceText: bukhari6306,
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "m-bismillah-3",
            category: .morning,
            titleText: harmTitle,
            arabic: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ",
            translationText: harmTranslation,
            sourceText: abuDawud5088,
            targetCount: 3,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "m-ikhlas-3",
            category: .morning,
            titleText: .init(en: "Al-Ikhlas, Al-Falaq & An-Nas", id: "Al-Ikhlas, Al-Falaq & An-Nas", nl: "Al-Ikhlas, Al-Falaq & An-Nas", fr: "Al-Ikhlas, Al-Falaq & An-Nas", de: "Al-Ikhlas, Al-Falaq & An-Nas", zh: "忠诚章、曙光章与世人章", ja: "純正章・黎明章・人々章"),
            arabic: "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ",
            translationText: .init(
                en: "Recite Surah Al-Ikhlas, Surah Al-Falaq, and Surah An-Nas three times each in the morning and evening; they will suffice you in everything.",
                id: "Membaca Surah Al-Ikhlas, Al-Falaq, dan An-Nas masing-masing 3 kali di waktu pagi dan petang mencukupimu dari segala sesuatu.",
                nl: "Reciteer Soera Al-Ikhlas, Al-Falaq en An-Nas elk driemaal in de ochtend en avond; zij zullen je in alles volstaan.",
                fr: "Récitez les sourates Al-Ikhlas, Al-Falaq et An-Nas trois fois chacune matin et soir ; elles vous suffiront contre toute chose.",
                de: "Rezitiere Sure Al-Ikhlas, Al-Falaq und An-Nas je dreimal am Morgen und Abend; sie genügen dir in allem.",
                zh: "早晚各诵读《忠诚章》《曙光章》《世人章》三遍，足以护佑你免遭一切侵害。",
                ja: "朝夕に純正章・黎明章・人々章をそれぞれ3回ずつ誦読すれば、あらゆるものからあなたを守るのに十分です。"
            ),
            sourceText: abuDawud5082,
            targetCount: 3,
            surahNumber: 112,
            ayahNumber: 1
        ),
        AdhkarEntry(
            id: "m-subhanallah-100",
            category: .morning,
            titleText: .init(en: "Subhanallahi wa Bihamdih", id: "Subhanallahi wa Bihamdih", nl: "Subhanallahi wa Bihamdih", fr: "Subhanallahi wa Bihamdih", de: "Subhanallahi wa Bihamdih", zh: "赞主超绝万物并赞颂主", ja: "スブハーナッラーヒ・ワ・ビハムディヒ"),
            arabic: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
            translationText: .init(en: "Glory is to Allah and praise is to Him.", id: "Mahasuci Allah dan segala puji bagi-Nya.", nl: "Glorie zij aan Allah en alle lof behoort Hem toe.", fr: "Gloire et pureté à Allah, et à Lui la louange.", de: "Preis sei Allah und alles Lob gebührt Ihm.", zh: "赞主超绝万物，一切赞颂全归真主。", ja: "アッラーに栄光と称賛あれ。"),
            sourceText: .init(en: "Sahih Muslim no. 2692", id: "HR. Muslim no. 2692", nl: "Sahih Muslim nr. 2692", fr: "Sahih Mouslim n° 2692", de: "Sahih Muslim Nr. 2692", zh: "穆斯林圣训实录 第 2692 则", ja: "サヒーフ・ムスリム 第2692番"),
            targetCount: 100,
            surahNumber: nil,
            ayahNumber: nil
        )
    ]

    static let eveningEntries: [AdhkarEntry] = [
        AdhkarEntry(
            id: "e-amsayna",
            category: .evening,
            titleText: .init(en: "Entering the Evening", id: "Dzikir Memasuki Petang", nl: "Het intreden van de avond", fr: "Invocation du soir", de: "Eintritt in den Abend", zh: "傍晚赞词", ja: "夕べを迎えるズィクル"),
            arabic: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ",
            translationText: .init(
                en: "We have reached the evening and at this very time all sovereignty belongs to Allah, and all praise is for Allah. None has the right to be worshipped except Allah alone, without partner; to Him belongs all sovereignty and praise, and He is over all things omnipotent.",
                id: "Kami telah memasuki waktu petang dan kerajaan hanya milik Allah, segala puji bagi Allah. Tidak ada ilah yang berhak disembah selain Allah semata, tiada sekutu bagi-Nya. Milik-Nya kerajaan dan bagi-Nya pujian, dan Dia Mahakuasa atas segala sesuatu.",
                nl: "Wij hebben de avond bereikt en alle heerschappij behoort aan Allah, en alle lof is voor Allah. Niemand heeft het recht aanbeden te worden behalve Allah alleen, zonder deelgenoot; aan Hem behoort de heerschappij en de lof, en Hij is over alle dingen Almachtig.",
                fr: "Nous voici au soir et la royauté appartient à Allah ; louange à Allah. Nul n’est en droit d’être adoré sinon Allah Seul, sans associé. À Lui la royauté, à Lui la louange et Il est Omnipotent.",
                de: "Wir haben den Abend erreicht und die gesamte Herrschaft gehört Allah, und alles Lob gebührt Allah. Niemand hat das Recht angebetet zu werden außer Allah allein, ohne Teilhaber; Ihm gehört die Herrschaft und das Lob, und Er ist über alle Dinge mächtig.",
                zh: "我们进入了傍晚，一切王权归于真主，一切赞颂归于真主。除独一无偶的真主外绝无应受崇拜者；王权归他，赞颂归他，他对万事是全能的。",
                ja: "私たちは夕べを迎え、大権はアッラーに属します。すべての称賛はアッラーにあります。唯一で共同者のないアッラーの他に崇拝に値するものはなく、大権と称賛はかれに属し、かれはすべてに全能であられます。"
            ),
            sourceText: .init(en: "Sahih Muslim no. 2723", id: "HR. Muslim no. 2723", nl: "Sahih Muslim nr. 2723", fr: "Sahih Mouslim n° 2723", de: "Sahih Muslim Nr. 2723", zh: "穆斯林圣训实录 第 2723 则", ja: "サヒーフ・ムスリム 第2723番"),
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "e-kursi",
            category: .evening,
            titleText: kursiTitle,
            arabic: "اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ",
            translationText: kursiTranslation,
            sourceText: kursiSource,
            targetCount: 1,
            surahNumber: 2,
            ayahNumber: 255
        ),
        AdhkarEntry(
            id: "e-sayyidul",
            category: .evening,
            titleText: sayyidulTitle,
            arabic: "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَىٰ عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ",
            translationText: sayyidulTranslation,
            sourceText: bukhari6306,
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "e-kalimatillah",
            category: .evening,
            titleText: .init(en: "Refuge in Allah's Perfect Words", id: "Berlindung dengan Kalimat Allah", nl: "Toevlucht in Allahs volmaakte woorden", fr: "Refuge dans les Paroles parfaites d’Allah", de: "Zuflucht in Allahs vollkommenen Worten", zh: "凭真主完美的言辞求护佑", ja: "アッラーの完全なる御言葉による庇護"),
            arabic: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ",
            translationText: .init(
                en: "I seek refuge in the Perfect Words of Allah from the evil of what He has created.",
                id: "Aku berlindung dengan kalimat-kalimat Allah yang sempurna dari kejahatan makhluk yang diciptakan-Nya.",
                nl: "Ik zoek toevlucht bij de volmaakte woorden van Allah tegen het kwaad van wat Hij heeft geschapen.",
                fr: "Je cherche refuge dans les Paroles parfaites d’Allah contre le mal de ce qu’Il a créé.",
                de: "Ich suche Zuflucht bei den vollkommenen Worten Allahs vor dem Übel dessen, was Er erschaffen hat.",
                zh: "我凭真主完美的言辞求护佑，免遭他所创造物之恶害。",
                ja: "創造されたものの悪から、アッラーの完全なる御言葉によって庇護を求めます。"
            ),
            sourceText: .init(en: "Sahih Muslim no. 2709", id: "HR. Muslim no. 2709", nl: "Sahih Muslim nr. 2709", fr: "Sahih Mouslim n° 2709", de: "Sahih Muslim Nr. 2709", zh: "穆斯林圣训实录 第 2709 则", ja: "サヒーフ・ムスリム 第2709番"),
            targetCount: 3,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "e-bismillah-3",
            category: .evening,
            titleText: harmTitle,
            arabic: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ",
            translationText: harmTranslation,
            sourceText: abuDawud5088,
            targetCount: 3,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "e-ikhlas-3",
            category: .evening,
            titleText: .init(en: "Al-Ikhlas, Al-Falaq & An-Nas", id: "Al-Ikhlas, Al-Falaq & An-Nas", nl: "Al-Ikhlas, Al-Falaq & An-Nas", fr: "Al-Ikhlas, Al-Falaq & An-Nas", de: "Al-Ikhlas, Al-Falaq & An-Nas", zh: "忠诚章、曙光章与世人章", ja: "純正章・黎明章・人々章"),
            arabic: "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ",
            translationText: .init(
                en: "Recite Surah Al-Ikhlas, Surah Al-Falaq, and Surah An-Nas three times each in the evening.",
                id: "Membaca Surah Al-Ikhlas, Al-Falaq, dan An-Nas masing-masing 3 kali di waktu petang.",
                nl: "Reciteer Soera Al-Ikhlas, Al-Falaq en An-Nas elk driemaal in de avond.",
                fr: "Récitez les sourates Al-Ikhlas, Al-Falaq et An-Nas trois fois chacune le soir.",
                de: "Rezitiere Sure Al-Ikhlas, Al-Falaq und An-Nas je dreimal am Abend.",
                zh: "傍晚各诵读《忠诚章》《曙光章》《世人章》三遍。",
                ja: "夕べに純正章・黎明章・人々章をそれぞれ3回ずつ誦読します。"
            ),
            sourceText: abuDawud5082,
            targetCount: 3,
            surahNumber: 112,
            ayahNumber: 1
        )
    ]

    private static let muslim597 = AdhkarLocalizedText(en: "Sahih Muslim no. 597", id: "HR. Muslim no. 597", nl: "Sahih Muslim nr. 597", fr: "Sahih Mouslim n° 597", de: "Sahih Muslim Nr. 597", zh: "穆斯林圣训实录 第 597 则", ja: "サヒーフ・ムスリム 第597番")

    static let afterPrayerEntries: [AdhkarEntry] = [
        AdhkarEntry(
            id: "p-istighfar",
            category: .afterPrayer,
            titleText: .init(en: "Istighfar & Salam", id: "Istighfar & Salam", nl: "Istighfar & Salam", fr: "Istighfar & Salam", de: "Istighfar & Salam", zh: "求恕与平安赞词", ja: "イスティグファールとサラーム"),
            arabic: "أَسْتَغْفِرُ اللَّهَ (٣×) اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ",
            translationText: .init(
                en: "I seek forgiveness from Allah (3x). O Allah, You are As-Salam (Peace) and from You is all peace; blessed are You, O Possessor of majesty and honor.",
                id: "Aku memohon ampun kepada Allah (3x). Ya Allah, Engkaulah As-Salam (keselamatan) dan dari-Mu keselamatan, Mahasuci Engkau wahai Pemilik keagungan dan kemuliaan.",
                nl: "Ik vraag Allah om vergeving (3x). O Allah, U bent As-Salam (de Vrede) en van U komt alle vrede; gezegend bent U, o Bezitter van majesteit en eer.",
                fr: "Je demande pardon à Allah (3x). Ô Allah, Tu es la Paix et de Toi vient la paix ; béni sois-Tu, ô Détenteur de la majesté et de la générosité.",
                de: "Ich bitte Allah um Vergebung (3x). O Allah, Du bist As-Salam (der Friede) und von Dir kommt der Friede; segensreich bist Du, o Besitzer von Majestät und Ehre.",
                zh: "我向真主求饶（三遍）。主啊，你是至安的主，平安源于你；至哉你的吉庆，威严与尊荣的主啊。",
                ja: "アッラーに赦しを求めます（3回）。アッラーよ、あなたは平安（アッ＝サラーム）であり、平安はあなたから来ます。威厳と栄誉の主よ、あなたに祝福あれ。"
            ),
            sourceText: .init(en: "Sahih Muslim no. 591", id: "HR. Muslim no. 591", nl: "Sahih Muslim nr. 591", fr: "Sahih Mouslim n° 591", de: "Sahih Muslim Nr. 591", zh: "穆斯林圣训实录 第 591 则", ja: "サヒーフ・ムスリム 第591番"),
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "p-subhanallah",
            category: .afterPrayer,
            titleText: .init(en: "Tasbih · Subhanallah", id: "Tasbih · Subhanallah", nl: "Tasbih · Subhanallah", fr: "Tasbih · Subhanallah", de: "Tasbih · Subhanallah", zh: "赞主超绝 · Subhanallah", ja: "タスビーフ · スブハーナッラー"),
            arabic: "سُبْحَانَ اللَّهِ",
            translationText: .init(en: "Glory is to Allah.", id: "Mahasuci Allah.", nl: "Glorie zij aan Allah.", fr: "Gloire et pureté à Allah.", de: "Preis sei Allah.", zh: "赞主超绝万物。", ja: "アッラーに栄光あれ。"),
            sourceText: muslim597,
            targetCount: 33,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "p-alhamdulillah",
            category: .afterPrayer,
            titleText: .init(en: "Tahmid · Alhamdulillah", id: "Tahmid · Alhamdulillah", nl: "Tahmid · Alhamdulillah", fr: "Tahmid · Alhamdulillah", de: "Tahmid · Alhamdulillah", zh: "一切赞颂归主 · Alhamdulillah", ja: "タフミード · アルハムドゥリッラー"),
            arabic: "الْحَمْدُ لِلَّهِ",
            translationText: .init(en: "All praise belongs to Allah.", id: "Segala puji bagi Allah.", nl: "Alle lof behoort aan Allah.", fr: "Toute louange appartient à Allah.", de: "Alles Lob gebührt Allah.", zh: "一切赞颂全归真主。", ja: "すべての称賛はアッラーに属する。"),
            sourceText: muslim597,
            targetCount: 33,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "p-allahuakbar",
            category: .afterPrayer,
            titleText: .init(en: "Takbir · Allahu Akbar", id: "Takbir · Allahu Akbar", nl: "Takbir · Allahu Akbar", fr: "Takbir · Allahu Akbar", de: "Takbir · Allahu Akbar", zh: "真主至大 · Allahu Akbar", ja: "タクビール · アッラーフ・アクバル"),
            arabic: "اللَّهُ أَكْبَرُ",
            translationText: .init(en: "Allah is the Greatest.", id: "Allah Mahabesar.", nl: "Allah is de Grootste.", fr: "Allah est le Plus Grand.", de: "Allah ist der Größte.", zh: "真主至大。", ja: "アッラーは最も偉大なり。"),
            sourceText: muslim597,
            targetCount: 33,
            surahNumber: nil,
            ayahNumber: nil
        ),
        AdhkarEntry(
            id: "p-tahlil-100",
            category: .afterPrayer,
            titleText: .init(en: "Completing the Hundred", id: "Tahlil Penyempurna ke-100", nl: "Voltooiing van de honderd", fr: "Complément de la centaine", de: "Vollendung der Hundert", zh: "圆满百遍认主独一词", ja: "百回を完結するタフリール"),
            arabic: "لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ",
            translationText: .init(
                en: "None has the right to be worshipped except Allah alone, without partner; to Him belongs all sovereignty and praise, and He is over all things omnipotent.",
                id: "Tidak ada ilah yang berhak disembah selain Allah semata, tiada sekutu bagi-Nya. Milik-Nya kerajaan dan bagi-Nya pujian, dan Dia Mahakuasa atas segala sesuatu.",
                nl: "Niemand heeft het recht aanbeden te worden behalve Allah alleen, zonder deelgenoot; aan Hem behoort de heerschappij en de lof, en Hij is over alle dingen Almachtig.",
                fr: "Nul n’est en droit d’être adoré sinon Allah Seul, sans associé. À Lui la royauté, à Lui la louange et Il est Omnipotent.",
                de: "Niemand hat das Recht angebetet zu werden außer Allah allein, ohne Teilhaber; Ihm gehört die Herrschaft und das Lob, und Er ist über alle Dinge mächtig.",
                zh: "除独一无偶的真主外绝无应受崇拜者；王权归他，赞颂归他，他对万事是全能的。",
                ja: "唯一で共同者のないアッラーの他に崇拝に値するものはなく、大権と称賛はかれに属し、かれはすべてに全能であられます。"
            ),
            sourceText: muslim597,
            targetCount: 1,
            surahNumber: nil,
            ayahNumber: nil
        )
    ]

    // MARK: - Authentic Ramadan & Fasting Du'as

    struct RamadanDuaItem: Identifiable, Sendable {
        let id: String
        let titleText: AdhkarLocalizedText
        let arabic: String
        let translationText: AdhkarLocalizedText
        let sourceText: AdhkarLocalizedText

        func title(for lang: AppLanguage) -> String { titleText.value(for: lang) }
        func translation(for lang: AppLanguage) -> String { translationText.value(for: lang) }
        func source(for lang: AppLanguage) -> String { sourceText.value(for: lang) }
    }

    static let ramadanDuas: [RamadanDuaItem] = [
        RamadanDuaItem(
            id: "ramadan-iftar",
            titleText: .init(en: "Upon Breaking the Fast (Iftar)", id: "Doa Berbuka Puasa", nl: "Bij het verbreken van het vasten (Iftar)", fr: "À la rupture du jeûne (Iftar)", de: "Beim Fastenbrechen (Iftar)", zh: "开斋祈祷词（Iftar）", ja: "断食明け（イフタール）の祈り"),
            arabic: "ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ",
            translationText: .init(
                en: "The thirst has gone, the veins are moistened, and the reward is confirmed, if Allah wills.",
                id: "Telah hilang rasa haus, telah basah urat-urat, dan telah tetap pahala, insya Allah.",
                nl: "De dorst is verdwenen, de aderen zijn bevochtigd en de beloning is vastgesteld, als Allah het wil.",
                fr: "La soif s’est dissipée, les veines se sont humidifiées et la récompense est confirmée, si Allah le veut.",
                de: "Der Durst ist vergangen, die Adern sind befeuchtet und der Lohn steht fest, so Allah will.",
                zh: "干渴已消，脉络已润，回赐已定——托靠真主。",
                ja: "渇きは去り、血管は潤い、報奨は確定した、イン・シャー・アッラー。"
            ),
            sourceText: .init(en: "Sunan Abi Dawud no. 2357 (Hasan)", id: "HR. Abu Dawud no. 2357 (Hasan)", nl: "Sunan Abi Dawud nr. 2357 (Hasan)", fr: "Sounan Abi Daoud n° 2357 (Hasan)", de: "Sunan Abi Dawud Nr. 2357 (Hasan)", zh: "艾卜·达吾德圣训集 第 2357 则", ja: "スナン・アビー・ダーウード 第2357番")
        ),
        RamadanDuaItem(
            id: "ramadan-qadr",
            titleText: .init(en: "Du'a for Laylatul Qadr", id: "Doa Malam Lailatul Qadar", nl: "Du'a voor Laylatul Qadr", fr: "Invocation de la Nuit du Destin", de: "Bittgebet für Laylatul Qadr", zh: "盖德尔夜祈祷词", ja: "ライラトル・カドルの祈り"),
            arabic: "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي",
            translationText: .init(
                en: "O Allah, indeed You are Pardoning and love pardon, so pardon me.",
                id: "Ya Allah, sesungguhnya Engkau Maha Pemaaf dan menyukai pemaafan, maka maafkanlah aku.",
                nl: "O Allah, voorwaar, U bent Vergevingsgezind en U houdt van vergeving, vergeef mij daarom.",
                fr: "Ô Allah, Tu es certes Pardonneur et Tu aimes le pardon, alors pardonne-moi.",
                de: "O Allah, Du bist wahrlich Allverzeihend und liebst die Verzeihung, so verzeihe mir.",
                zh: "主啊，你确是至宥的主，你喜爱宽宥，求你宽宥我吧。",
                ja: "アッラーよ、まことにあなたは寛容なる御方であり、赦すことを愛されます。どうか私をお赦しください。"
            ),
            sourceText: .init(en: "Jami' At-Tirmidhi no. 3513 (Sahih)", id: "HR. Tirmidzi no. 3513 (Shahih)", nl: "Jami' At-Tirmidhi nr. 3513 (Sahih)", fr: "Jami' At-Tirmidhi n° 3513 (Sahih)", de: "Dschami' At-Tirmidhi Nr. 3513 (Sahih)", zh: "提尔密济圣训集 第 3513 则", ja: "ジャーミウ・アッ＝ティルミズィー 第3513番")
        )
    ]
}
