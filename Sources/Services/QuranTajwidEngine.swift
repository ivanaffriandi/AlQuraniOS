import SwiftUI
import Foundation

// MARK: - Complete Offline Uthmani Tajwid Engine (Color-Coded + Tap-to-Explain)

enum TajwidRule: String, CaseIterable, Identifiable, Sendable {
    case ghunnah
    case idghamBighunnah
    case idghamBilaghunnah
    case idghamMimi
    case ikhfaHaqiqi
    case ikhfaSyafawi
    case iqlab
    case qalqalah
    case madThabii
    case madWajib
    case madJaiz
    case madLazim
    case madShilah
    case tafkhim
    case silentLetter

    var id: String { rawValue }

    /// Vivid, jewel-toned Mushaf Tajwid palette calibrated for crystal-clear contrast in both Light & Dark modes.
    func color(isDark: Bool) -> Color {
        switch self {
        case .ghunnah:
            return isDark ? Color(red: 1.00, green: 0.65, blue: 0.18) : Color(red: 0.89, green: 0.40, blue: 0.02)
        case .idghamBighunnah:
            return isDark ? Color(red: 1.00, green: 0.44, blue: 0.76) : Color(red: 0.82, green: 0.09, blue: 0.49)
        case .idghamBilaghunnah:
            return isDark ? Color(red: 0.44, green: 0.86, blue: 0.88) : Color(red: 0.08, green: 0.52, blue: 0.58)
        case .idghamMimi:
            return isDark ? Color(red: 0.99, green: 0.76, blue: 0.24) : Color(red: 0.80, green: 0.49, blue: 0.02)
        case .ikhfaHaqiqi:
            return isDark ? Color(red: 0.25, green: 0.90, blue: 0.53) : Color(red: 0.03, green: 0.59, blue: 0.29)
        case .ikhfaSyafawi:
            return isDark ? Color(red: 0.22, green: 0.86, blue: 0.75) : Color(red: 0.02, green: 0.54, blue: 0.46)
        case .iqlab:
            return isDark ? Color(red: 0.34, green: 0.78, blue: 1.00) : Color(red: 0.02, green: 0.49, blue: 0.86)
        case .qalqalah:
            return isDark ? Color(red: 1.00, green: 0.39, blue: 0.40) : Color(red: 0.85, green: 0.11, blue: 0.15)
        case .madThabii:
            return isDark ? Color(red: 0.99, green: 0.54, blue: 0.65) : Color(red: 0.82, green: 0.22, blue: 0.39)
        case .madWajib:
            return isDark ? Color(red: 0.76, green: 0.52, blue: 1.00) : Color(red: 0.48, green: 0.15, blue: 0.84)
        case .madJaiz:
            return isDark ? Color(red: 0.62, green: 0.58, blue: 1.00) : Color(red: 0.33, green: 0.23, blue: 0.84)
        case .madLazim:
            return isDark ? Color(red: 0.94, green: 0.44, blue: 0.94) : Color(red: 0.67, green: 0.08, blue: 0.64)
        case .madShilah:
            return isDark ? Color(red: 0.98, green: 0.58, blue: 0.42) : Color(red: 0.80, green: 0.31, blue: 0.16)
        case .tafkhim:
            return isDark ? Color(red: 0.46, green: 0.70, blue: 1.00) : Color(red: 0.11, green: 0.35, blue: 0.76)
        case .silentLetter:
            return isDark ? Color.white.opacity(0.36) : Color.black.opacity(0.32)
        }
    }

    var arabicName: String {
        switch self {
        case .ghunnah: return "غُنَّة"
        case .idghamBighunnah: return "إِدْغَام بِغُنَّة"
        case .idghamBilaghunnah: return "إِدْغَام بِلَا غُنَّة"
        case .idghamMimi: return "إِدْغَام مِيمِي"
        case .ikhfaHaqiqi: return "إِخْفَاء حَقِيقِي"
        case .ikhfaSyafawi: return "إِخْفَاء شَفَوِي"
        case .iqlab: return "إِقْلَاب"
        case .qalqalah: return "قَلْقَلَة"
        case .madThabii: return "مَدّ طَبِيعِي"
        case .madWajib: return "مَدّ وَاجِب مُتَّصِل"
        case .madJaiz: return "مَدّ جَائِز مُنْفَصِل"
        case .madLazim: return "مَدّ لَازِم"
        case .madShilah: return "مَدّ صِلَة"
        case .tafkhim: return "تَفْخِيم"
        case .silentLetter: return "حَرْف صَامِت / وَصْل"
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .ghunnah:
            return L.m(lang, en: "Ghunnah", id: "Ghunnah", nl: "Ghunnah", fr: "Ghunnah", de: "Ghunnah", zh: "鼻音（Ghunnah）", ja: "グンナ（鼻音）")
        case .idghamBighunnah:
            return L.m(lang, en: "Idgham with Ghunnah", id: "Idgham Bighunnah", nl: "Idgham met Ghunnah", fr: "Idgham avec Ghunnah", de: "Idgham mit Ghunnah", zh: "带鼻音并读（Idgham Bighunnah）", ja: "イドガーム・ビグンナ")
        case .idghamBilaghunnah:
            return L.m(lang, en: "Idgham without Ghunnah", id: "Idgham Bilaghunnah", nl: "Idgham zonder Ghunnah", fr: "Idgham sans Ghunnah", de: "Idgham ohne Ghunnah", zh: "无鼻音并读（Idgham Bilaghunnah）", ja: "イドガーム・ビラーグンナ")
        case .idghamMimi:
            return L.m(lang, en: "Idgham Mimi", id: "Idgham Mimi", nl: "Idgham Mimi", fr: "Idgham Mimi", de: "Idgham Mimi", zh: "双米姆并读（Idgham Mimi）", ja: "イドガーム・ミーミー")
        case .ikhfaHaqiqi:
            return L.m(lang, en: "Ikhfa Haqiqi", id: "Ikhfa Haqiqi", nl: "Ikhfa Haqiqi", fr: "Ikhfa Haqiqi", de: "Ikhfa Haqiqi", zh: "真隐读（Ikhfa Haqiqi）", ja: "イフファー・ハキーキー")
        case .ikhfaSyafawi:
            return L.m(lang, en: "Ikhfa Shafawi", id: "Ikhfa Syafawi", nl: "Ikhfa Shafawi", fr: "Ikhfa Chafawi", de: "Ikhfa Schafawi", zh: "唇隐读（Ikhfa Shafawi）", ja: "イフファー・シャファウィー")
        case .iqlab:
            return L.m(lang, en: "Iqlab", id: "Iqlab", nl: "Iqlab", fr: "Iqlab", de: "Iqlab", zh: "换读（Iqlab）", ja: "イクラーブ")
        case .qalqalah:
            return L.m(lang, en: "Qalqalah", id: "Qalqalah", nl: "Qalqalah", fr: "Qalqalah", de: "Qalqalah", zh: "动音回弹（Qalqalah）", ja: "カルカラ")
        case .madThabii:
            return L.m(lang, en: "Mad Thabi'i (Natural)", id: "Mad Thabi'i", nl: "Mad Thabi'i (Natuurlijk)", fr: "Mad Thabi'i (Naturel)", de: "Mad Thabi'i (Natürlich)", zh: "自然长音（Mad Thabi'i）", ja: "マッド・タビーイー（自然長音）")
        case .madWajib:
            return L.m(lang, en: "Mad Wajib Muttasil", id: "Mad Wajib Muttashil", nl: "Mad Wajib Muttasil", fr: "Mad Wajib Muttasil", de: "Mad Wadschib Muttasil", zh: "连读必延音（Mad Wajib）", ja: "マッド・ワージブ・ムッタスィル")
        case .madJaiz:
            return L.m(lang, en: "Mad Jaiz Munfasil", id: "Mad Jaiz Munfashil", nl: "Mad Jaiz Munfasil", fr: "Mad Jaiz Munfasil", de: "Mad Dschaiz Munfasil", zh: "分读可延音（Mad Jaiz）", ja: "マッド・ジャーイズ・ムンファスィル")
        case .madLazim:
            return L.m(lang, en: "Mad Lazim", id: "Mad Lazim", nl: "Mad Lazim", fr: "Mad Lazim", de: "Mad Lazim", zh: "定长音（Mad Lazim）", ja: "マッド・ラーズィム")
        case .madShilah:
            return L.m(lang, en: "Mad Silah", id: "Mad Shilah", nl: "Mad Silah", fr: "Mad Silah", de: "Mad Silah", zh: "代词连延音（Mad Silah）", ja: "マッド・スィラ")
        case .tafkhim:
            return L.m(lang, en: "Tafkhim (Heavy)", id: "Tafkhim (Tebal)", nl: "Tafkhim (Volle klank)", fr: "Tafkhim (Emphase)", de: "Tafkhim (Voller Klang)", zh: "粗重音（Tafkhim）", ja: "タフヒーム（重音）")
        case .silentLetter:
            return L.m(lang, en: "Silent / Hamzatul Wasl", id: "Huruf Diam / Wasl", nl: "Stille letter / Wasl", fr: "Lettre muette / Wasl", de: "Stummer Buchstabe / Wasl", zh: "不发音字母 / 连读海姆宰", ja: "無音文字・ハムザトゥル・ワスル")
        }
    }

    func harakat(for lang: AppLanguage) -> String {
        switch self {
        case .ghunnah, .idghamBighunnah, .idghamMimi, .ikhfaHaqiqi, .ikhfaSyafawi, .iqlab, .madThabii, .madShilah:
            return L.m(lang, en: "2 counts", id: "2 harakat", nl: "2 tellen", fr: "2 temps", de: "2 Zählzeiten", zh: "2 拍音长", ja: "2拍")
        case .idghamBilaghunnah:
            return L.m(lang, en: "No nasal", id: "Tanpa dengung", nl: "Zonder neusklank", fr: "Sans nasillement", de: "Ohne Nasalton", zh: "不带鼻音", ja: "鼻音なし")
        case .qalqalah:
            return L.m(lang, en: "Echo bounce", id: "Memantul", nl: "Lichte terugslag", fr: "Rebond sonore", de: "Leichter Nachhall", zh: "轻弹回响", ja: "反響音")
        case .madWajib, .madJaiz:
            return L.m(lang, en: "4–5 counts", id: "4–5 harakat", nl: "4–5 tellen", fr: "4–5 temps", de: "4–5 Zählzeiten", zh: "4–5 拍音长", ja: "4〜5拍")
        case .madLazim:
            return L.m(lang, en: "6 counts", id: "6 harakat", nl: "6 tellen", fr: "6 temps", de: "6 Zählzeiten", zh: "6 拍音长", ja: "6拍")
        case .tafkhim:
            return L.m(lang, en: "Full mouth", id: "Dibaca tebal", nl: "Vol uitgesproken", fr: "Son emphatique", de: "Voll ausgesprochen", zh: "满口浑厚", ja: "太く発音")
        case .silentLetter:
            return L.m(lang, en: "Not pronounced", id: "Tidak dibaca", nl: "Niet uitgesproken", fr: "Non prononcé", de: "Stumm", zh: "连读略去", ja: "発音しない")
        }
    }

    func explanation(for lang: AppLanguage) -> String {
        switch self {
        case .ghunnah:
            return L.m(
                lang,
                en: "Nun (نّ) or Mim (مّ) with a shaddah. Hold a gentle nasal hum through the nose for 2 counts.",
                id: "Nun (نّ) atau Mim (مّ) bertasydid. Tahan suara dengung dari rongga hidung selama 2 harakat.",
                nl: "Nun (نّ) of Mim (مّ) met een shaddah. Houd gedurende 2 tellen een zachte neusklank aan.",
                fr: "Noun (نّ) ou Mim (مّ) portant une chadda. Maintenez un léger nasillement pendant 2 temps.",
                de: "Nun (نّ) oder Mim (مّ) mit Schadda. Halten Sie einen sanften Nasalton für 2 Zählzeiten.",
                zh: "带叠音符的努恩（نّ）或米姆（مّ），从鼻腔保持柔和鼻音共鸣 2 拍。",
                ja: "シャッダ付きのヌーン（نّ）またはミーム（مّ）。鼻腔で柔らかい鼻音を2拍保ちます。"
            )
        case .idghamBighunnah:
            return L.m(
                lang,
                en: "Nun sukun or tanwin meeting ي ن م و. Merge smoothly into the next letter with a 2-count nasal hum.",
                id: "Nun sukun atau tanwin bertemu ي ن م و. Leburkan bunyi ke huruf berikutnya sambil berdengung 2 harakat.",
                nl: "Nun sukun of tanwin gevolgd door ي ن م و. Laat vloeiend samensmelten met 2 tellen neusklank.",
                fr: "Noun soukoun ou tanwin suivi de ي ن م و. Fusionnez avec la lettre suivante avec un nasillement de 2 temps.",
                de: "Nun Sukun oder Tanwin vor ي ن م و. Sanft mit 2 Zählzeiten Nasalton in den Folge-Buchstaben verschmelzen.",
                zh: "静符努恩或双音符遇到 ي ن م و 时，柔和并入后一字母并保持 2 拍鼻音。",
                ja: "ヌーン・スクーンまたはタンウィーンが ي ن م و に続く際、2拍の鼻音を伴って次の文字へ滑らかに同化させます。"
            )
        case .idghamBilaghunnah:
            return L.m(
                lang,
                en: "Nun sukun or tanwin meeting ل or ر. Merge completely into the next letter with no nasal hum.",
                id: "Nun sukun atau tanwin bertemu ل atau ر. Leburkan penuh ke huruf berikutnya tanpa dengung.",
                nl: "Nun sukun of tanwin gevolgd door ل of ر. Smelt volledig samen met de volgende letter zonder neusklank.",
                fr: "Noun soukoun ou tanwin suivi de ل ou ر. Fusionnez complètement dans la lettre suivante sans nasillement.",
                de: "Nun Sukun oder Tanwin vor ل oder ر. Vollständig ohne Nasalton mit dem nächsten Buchstaben verbinden.",
                zh: "静符努恩或双音符遇到 ل 或 ر 时，完全并入下一字母且不带鼻音。",
                ja: "ヌーン・スクーンまたはタンウィーンが ل または ر に続く際、鼻音を伴わず完全に次の文字へ同化させます。"
            )
        case .idghamMimi:
            return L.m(
                lang,
                en: "Mim sukun meeting another Mim (م). Merge both into one nasalized Mim held for 2 counts.",
                id: "Mim sukun bertemu huruf Mim (م). Leburkan jadi satu bunyi Mim berdengung selama 2 harakat.",
                nl: "Mim sukun gevolgd door een andere Mim (م). Smelt samen tot één genasaleerde Mim van 2 tellen.",
                fr: "Mim soukoun suivi d’un autre Mim (م). Fusionnez les deux en un Mim nasalisé tenu 2 temps.",
                de: "Mim Sukun trifft auf ein weiteres Mim (م). Zu einem nasalierten Mim über 2 Zählzeiten verschmelzen.",
                zh: "静符米姆遇到另一个米姆（م）时，合并为一个带 2 拍鼻音的米姆。",
                ja: "ミーム・スクーンの後にミーム（م）が続く際、2拍の鼻音を伴う一つのミームに同化させます。"
            )
        case .ikhfaHaqiqi:
            return L.m(
                lang,
                en: "Nun sukun or tanwin before the 15 Ikhfa letters (ت ث ج د ذ ز س ش ص ض ط ظ ف ق ك). Softly conceal the N sound with a 2-count nasal.",
                id: "Nun sukun atau tanwin bertemu salah satu dari 15 huruf ikhfa (ت ث ج د ذ ز س ش ص ض ط ظ ف ق ك). Samarkan bunyi nun dengan dengung 2 harakat.",
                nl: "Nun sukun of tanwin vóór een van de 15 Ikhfa-letters. Verberg de N-klank zachtjes met 2 tellen neusklank.",
                fr: "Noun soukoun ou tanwin devant les 15 lettres d’Ikhfa. Voilez légèrement le son N avec 2 temps de nasillement.",
                de: "Nun Sukun oder Tanwin vor den 15 Ikhfa-Buchstaben. Den N-Laut sanft mit 2 Zählzeiten Nasalton verbergen.",
                zh: "静符努恩或双音符位于 15 个隐读字母前时，轻柔隐去 N 音并保持 2 拍鼻音。",
                ja: "ヌーン・スクーンまたはタンウィーンが15のイフファー文字の前に来る際、2拍の鼻音でN音を柔らかく隠して発音します。"
            )
        case .ikhfaSyafawi:
            return L.m(
                lang,
                en: "Mim sukun before Ba (ب). Gently close the lips without pressing tightly and hum for 2 counts.",
                id: "Mim sukun bertemu huruf Ba (ب). Samarkan bunyi mim di bibir dengan dengung lembut 2 harakat.",
                nl: "Mim sukun vóór Ba (ب). Sluit de lippen lichtjes zonder druk en houd 2 tellen neusklank aan.",
                fr: "Mim soukoun devant Ba (ب). Fermez doucement les lèvres sans appuyer avec un nasillement de 2 temps.",
                de: "Mim Sukun vor Ba (ب). Lippen locker schließen und 2 Zählzeiten sanft nasalieren.",
                zh: "静符米姆遇到巴（ب）时，双唇轻合不紧抿，保持柔和鼻音 2 拍。",
                ja: "ミーム・スクーンの後にバー（ب）が続く際、唇を強く閉じずに軽く合わせ2拍鼻音を響かせます。"
            )
        case .iqlab:
            return L.m(
                lang,
                en: "Nun sukun or tanwin before Ba (ب). Convert the N sound into a light M sound with a 2-count nasal.",
                id: "Nun sukun atau tanwin bertemu huruf Ba (ب). Ubah bunyi nun menjadi bunyi mim ringan dengan dengung 2 harakat.",
                nl: "Nun sukun of tanwin vóór Ba (ب). Verander de N-klank in een lichte M-klank met 2 tellen neusklank.",
                fr: "Noun soukoun ou tanwin devant Ba (ب). Transformez le son N en un M léger avec 2 temps de nasillement.",
                de: "Nun Sukun oder Tanwin vor Ba (ب). Den N-Laut in ein sanftes M mit 2 Zählzeiten Nasalton umwandeln.",
                zh: "静符努恩或双音符遇到巴（ب）时，将 N 音转为轻柔的 M 音并保持 2 拍鼻音。",
                ja: "ヌーン・スクーンまたはタンウィーンがバー（ب）の前に来る際、N音を軽いM音に換えて2拍の鼻音を保ちます。"
            )
        case .qalqalah:
            return L.m(
                lang,
                en: "One of the 5 echoing letters (ق ط ب ج د) carrying a sukun. Release with a crisp, light bounce—stronger when stopping.",
                id: "Huruf ق ط ب ج د yang berharakat sukun. Ucapkan dengan pantulan ringan dan jelas (lebih kuat saat waqaf).",
                nl: "Een van de 5 Qalqalah-letters (ق ط ب ج د) met sukun. Laat los met een heldere terugslag, sterker bij een stop.",
                fr: "L’une des 5 lettres de Qalqalah (ق ط ب ج د) portant un soukoun. Prononcez avec un léger rebond net.",
                de: "Einer der 5 Qalqalah-Buchstaben (ق ط ب ج د) mit Sukun. Mit klarem, leichtem Nachhall lösen.",
                zh: "五个动音字母（ق ط ب ج د）带静符时，发音清晰轻弹，停顿时回弹更明显。",
                ja: "5つのカルカラ文字（ق ط ب ج د）がスクーンを持つ際、軽やかで明瞭な反響音を伴って発音します。"
            )
        case .madThabii:
            return L.m(
                lang,
                en: "Natural 2-count elongation on Alif after fatha, Waw after damma, Ya after kasra, or standing dagger Alif (ـٰ).",
                id: "Panjangkan bacaan secara alami 2 harakat pada huruf Alif, Waw, Ya mad, atau harakat tegak (ـٰ).",
                nl: "Natuurlijke verlenging van 2 tellen op Alif, Waw, Ya of staande Alif (ـٰ).",
                fr: "Allongement naturel de 2 temps sur Alif, Waw, Ya ou Alif suscrit (ـٰ).",
                de: "Natürliche Dehnung über 2 Zählzeiten bei Alif, Waw, Ya oder stehendem Alif (ـٰ).",
                zh: "在长音字母（Alif、Waw、Ya）或竖音符（ـٰ）处自然延长 2 拍。",
                ja: "長母音（アリフ・ワーウ・ヤー）または短剣アリフ（ـٰ）を自然に2拍伸ばします。"
            )
        case .madWajib:
            return L.m(
                lang,
                en: "A long vowel (mad) followed by hamzah (ء) within the same word. Elongate firmly for 4–5 counts.",
                id: "Huruf mad bertemu hamzah (ء) dalam satu kata. Panjangkan bacaan wajib 4–5 harakat.",
                nl: "Een lange klinker (mad) gevolgd door hamzah (ء) in hetzelfde woord. Verleng 4–5 tellen.",
                fr: "Une voyelle longue (mad) suivie d’une hamza (ء) dans le même mot. Allongez de 4 à 5 temps.",
                de: "Ein Langvokal (Mad) gefolgt von Hamza (ء) im selben Wort. Verbindlich 4–5 Zählzeiten dehnen.",
                zh: "同一词内长音字母后接海姆宰（ء），须稳定延长 4–5 拍。",
                ja: "同一語内で長母音の後にハムザ（ء）が続く場合、4〜5拍しっかり伸ばします。"
            )
        case .madJaiz:
            return L.m(
                lang,
                en: "A long vowel (mad) at the end of a word followed by hamzah (أ/إ/آ) at the next word. Stretch for 4–5 counts (2 when permissible).",
                id: "Huruf mad di akhir kata bertemu hamzah di awal kata berikutnya. Panjangkan 4–5 harakat (boleh 2 harakat).",
                nl: "Een mad aan het einde van een woord gevolgd door een hamzah in het volgende woord. Verleng 4–5 tellen.",
                fr: "Un mad en fin de mot suivi d’une hamza au début du mot suivant. Allongez de 4 à 5 temps.",
                de: "Ein Mad am Wortende vor Hamza am nächsten Wortanfang. Über 4–5 Zählzeiten dehnen.",
                zh: "词尾长音后接下一词词首海姆宰（أ/إ/آ），延长 4–5 拍（亦可读 2 拍）。",
                ja: "語末の長母音が次の語頭のハムザ（أ/إ/آ）に続く場合、4〜5拍（許容時は2拍）伸ばします。"
            )
        case .madLazim:
            return L.m(
                lang,
                en: "A long vowel (mad) followed by a permanent shaddah or sukun. Always hold smoothly for a full 6 counts.",
                id: "Huruf mad bertemu tasydid atau sukun asli. Panjangkan secara penuh selama 6 harakat.",
                nl: "Een mad gevolgd door een vaste shaddah of sukun. Houd altijd 6 volledige tellen aan.",
                fr: "Un mad suivi d’une chadda ou d’un soukoun permanent. Maintenez toujours 6 temps complets.",
                de: "Ein Mad vor fester Schadda oder Sukun. Stets gleichmäßig über volle 6 Zählzeiten halten.",
                zh: "长音字母后接固定叠音符或原静符，须饱满延长 6 拍。",
                ja: "長母音の後に本来のシャッダまたはスクーンが続く場合、常に6拍しっかり伸ばします。"
            )
        case .madShilah:
            return L.m(
                lang,
                en: "Small waw (ۥ) or small ya (ۦ) after pronoun Ha (ه). Lengthen smoothly for 2 counts when continuing.",
                id: "Waw kecil (ۥ) atau ya kecil (ۦ) setelah ha dhamir (ه). Panjangkan 2 harakat saat dibaca sambung.",
                nl: "Kleine waw (ۥ) of kleine ya (ۦ) na voornaamwoord Ha (ه). Verleng 2 tellen bij doorlezen.",
                fr: "Petit waw (ۥ) ou petit ya (ۦ) après le pronom Ha (ه). Allongez de 2 temps en liaison.",
                de: "Kleines Waw (ۥ) oder Ya (ۦ) nach dem Pronomen Ha (ه). Beim Weiterlesen 2 Zählzeiten dehnen.",
                zh: "代词哈（ه）后的小 Waw（ۥ）或小 Ya（ۦ），连读时平滑延长 2 拍。",
                ja: "代名詞ハー（ه）の後の小さなワーウ（ۥ）やヤー（ۦ）。続けて読む際に2拍伸ばします。"
            )
        case .tafkhim:
            return L.m(
                lang,
                en: "Heavy elevated-tongue pronunciation on the 7 Isti'la letters (خ ص ض غ ط ق ظ) and Lafzul Jalalah (اللّٰه) after fatha or damma.",
                id: "Bunyi tebal memenuhi rongga mulut pada 7 huruf Isti'la (خ ص ض غ ط ق ظ) serta Lafzhul Jalalah (اللّٰه) setelah fathah atau dhammah.",
                nl: "Volle, zware uitspraak op de 7 Isti'la-letters (خ ص ض غ ط ق ظ) en de Naam van Allah na fatha of damma.",
                fr: "Prononciation emphatique sur les 7 lettres d’Isti'la (خ ص ض غ ط ق ظ) et le Nom d’Allah après fatha ou damma.",
                de: "Volle, kräftige Aussprache bei den 7 Isti'la-Buchstaben (خ ص ض غ ط ق ظ) sowie اللّٰه nach Fatha oder Damma.",
                zh: "7 个高舌音字母（خ ص ض غ ط ق ظ）及开口/合口符后的尊名（اللّٰه）读作浑厚重音。",
                ja: "7つのイスティウラー文字（خ ص ض غ ط ق ظ）およびファトハ・ダンマ後のアッラーの御名を重厚に発音します。"
            )
        case .silentLetter:
            return L.m(
                lang,
                en: "Silent letter or connecting hamzatul wasl (marked with a small circle or wasl). Skip when continuing from the previous word.",
                id: "Huruf diam (bertanda bulat kecil) atau hamzah washal. Dilewati saat membaca sambung dari kata sebelumnya.",
                nl: "Stille letter of verbindende hamzatul wasl. Wordt overgeslagen bij doorlezen vanaf het vorige woord.",
                fr: "Lettre muette ou hamzatul wasl de liaison. Non prononcée lors de la liaison avec le mot précédent.",
                de: "Stummer Buchstabe oder verbindendes Hamzatul Wasl. Beim Weiterlesen vom vorherigen Wort überspringen.",
                zh: "带小圆圈的不发音字母或连读海姆宰（ٱ），从前一词连读时略过不读。",
                ja: "無音記号付きの文字またはハムザトゥル・ワスル（ٱ）。前の語から続けて読む際は発音しません。"
            )
        }
    }

    /// Concise 1–2 line reading cue calibrated specifically for the floating Liquid Glass Bubble Droplet.
    func dropletExplanation(for lang: AppLanguage) -> String {
        switch self {
        case .ghunnah:
            return L.m(
                lang,
                en: "Nun or Mim with shaddah — hold a soft nasal hum for 2 counts.",
                id: "Nun atau Mim bertasydid, tahan dengung halus 2 harakat.",
                nl: "Nun of Mim met shaddah — houd 2 tellen zachte neusklank aan.",
                fr: "Noun ou Mim avec chadda — maintenez un doux nasillement 2 temps.",
                de: "Nun oder Mim mit Schadda — 2 Zählzeiten sanft nasal halten.",
                zh: "带叠音的努恩或米姆，保持柔和鼻音 2 拍。",
                ja: "シャッダ付きのヌーン／ミーム。柔らかい鼻音を2拍保ちます。"
            )
        case .idghamBighunnah:
            return L.m(
                lang,
                en: "Merge smoothly into ي ن م و with a 2-count nasal hum.",
                id: "Leburkan bunyi ke huruf ي ن م و sambil berdengung 2 harakat.",
                nl: "Smelt vloeiend samen met ي ن م و met 2 tellen neusklank.",
                fr: "Fusionnez dans ي ن م و avec un nasillement de 2 temps.",
                de: "Sanft mit 2 Zählzeiten Nasalton in ي ن م و verschmelzen.",
                zh: "柔和并入字母 ي ن م و，保持 2 拍鼻音。",
                ja: "2拍の鼻音を伴い ي ن م و へ滑らかに同化させます。"
            )
        case .idghamBilaghunnah:
            return L.m(
                lang,
                en: "Merge completely into ل or ر without any nasal hum.",
                id: "Leburkan penuh ke huruf ل atau ر tanpa suara dengung.",
                nl: "Smelt volledig samen met ل of ر zonder neusklank.",
                fr: "Fusionnez complètement dans ل ou ر sans nasillement.",
                de: "Vollständig ohne Nasalton mit ل oder ر verbinden.",
                zh: "完全并入 ل 或 ر，不带鼻音。",
                ja: "鼻音なしで ل または ر へ完全に同化させます。"
            )
        case .idghamMimi:
            return L.m(
                lang,
                en: "Mim sukun meeting م — merge with a 2-count nasal hum.",
                id: "Mim sukun bertemu م, leburkan jadi satu dengung 2 harakat.",
                nl: "Mim sukun vóór م — smelt samen met 2 tellen neusklank.",
                fr: "Mim soukoun devant م — fusionnez avec nasillement 2 temps.",
                de: "Mim Sukun vor م — mit 2 Zählzeiten Nasalton verschmelzen.",
                zh: "静符米姆遇 م，合并并保持 2 拍鼻音。",
                ja: "ミーム・スクーンが م に続く際、2拍の鼻音で同化させます。"
            )
        case .ikhfaHaqiqi:
            return L.m(
                lang,
                en: "Softly conceal Nun sukun or tanwin with a 2-count nasal.",
                id: "Samarkan bunyi Nun sukun atau tanwin berdengung 2 harakat.",
                nl: "Verberg Nun sukun of tanwin zachtjes met 2 tellen neusklank.",
                fr: "Voilez doucement Noun soukoun ou tanwin sur 2 temps.",
                de: "Nun Sukun oder Tanwin sanft mit 2 Zählzeiten Nasalton verbergen.",
                zh: "轻柔隐读静符努恩或双音符，保持 2 拍鼻音。",
                ja: "ヌーン・スクーン／タンウィーンを2拍の鼻音で柔らかく隠します。"
            )
        case .ikhfaSyafawi:
            return L.m(
                lang,
                en: "Mim sukun before ب — conceal gently at the lips for 2 counts.",
                id: "Mim sukun bertemu ب, samarkan lembut di bibir 2 harakat.",
                nl: "Mim sukun vóór ب — sluit lippen licht met 2 tellen neusklank.",
                fr: "Mim soukoun devant ب — voilez légèrement aux lèvres 2 temps.",
                de: "Mim Sukun vor ب — locker an den Lippen 2 Zählzeiten nasalieren.",
                zh: "静符米姆遇 ب，双唇轻合保持柔和鼻音 2 拍。",
                ja: "ミーム・スクーンが ب の前に来る際、唇を軽く合わせ2拍響かせます。"
            )
        case .iqlab:
            return L.m(
                lang,
                en: "Convert Nun sukun or tanwin before ب into a soft M for 2 counts.",
                id: "Ubah Nun sukun atau tanwin sebelum ب menjadi Mim ringan 2 harakat.",
                nl: "Verander Nun sukun of tanwin vóór ب in een zachte M (2 tellen).",
                fr: "Transformez Noun soukoun ou tanwin devant ب en M doux 2 temps.",
                de: "Nun Sukun oder Tanwin vor ب in ein sanftes M (2 Zählzeiten) wandeln.",
                zh: "静符努恩或双音符遇 ب 转为轻柔 M 音 2 拍。",
                ja: "ب の前のヌーン／タンウィーンを軽いM音に換えて2拍保ちます。"
            )
        case .qalqalah:
            return L.m(
                lang,
                en: "Release sukun on ق ط ب ج د with a crisp, light echo bounce.",
                id: "Pantulkan huruf sukun ق ط ب ج د dengan ringan dan jelas.",
                nl: "Laat sukun op ق ط ب ج د los met een heldere terugslag.",
                fr: "Prononcez ق ط ب ج د soukoun avec un léger rebond net.",
                de: "Sukun auf ق ط ب ج د mit klarem, leichtem Nachhall lösen.",
                zh: "带静符的 ق ط ب ج د 发音清晰轻弹回响。",
                ja: "スクーン付きの ق ط ب ج د を軽やかな反響音で発音します。"
            )
        case .madThabii:
            return L.m(
                lang,
                en: "Lengthen the long vowel naturally for 2 counts.",
                id: "Panjangkan bacaan huruf mad secara alami 2 harakat.",
                nl: "Verleng de lange klinker natuurlijk gedurende 2 tellen.",
                fr: "Allongez naturellement la voyelle longue de 2 temps.",
                de: "Langvokal natürlich über 2 Zählzeiten dehnen.",
                zh: "将长音自然延长 2 拍。",
                ja: "長母音を自然に2拍伸ばします。"
            )
        case .madWajib:
            return L.m(
                lang,
                en: "Mad before hamzah (ء) in the same word — hold 4–5 counts.",
                id: "Mad bertemu hamzah (ء) dalam satu kata, panjangkan 4–5 harakat.",
                nl: "Mad vóór hamzah (ء) in hetzelfde woord — verleng 4–5 tellen.",
                fr: "Mad suivi de hamza (ء) dans le même mot — 4 à 5 temps.",
                de: "Mad vor Hamza (ء) im selben Wort — 4–5 Zählzeiten dehnen.",
                zh: "同词内长音后接海姆宰（ء），延长 4–5 拍。",
                ja: "同一語内でハムザ（ء）が続く長音。4〜5拍伸ばします。"
            )
        case .madJaiz:
            return L.m(
                lang,
                en: "Mad meeting hamzah at the next word — lengthen 4–5 counts.",
                id: "Mad di akhir kata bertemu hamzah berikutnya, panjangkan 4–5 harakat.",
                nl: "Mad gevolgd door hamzah in het volgende woord — 4–5 tellen.",
                fr: "Mad suivi d’une hamza au mot suivant — allongez 4 à 5 temps.",
                de: "Mad am Wortende vor Hamza — über 4–5 Zählzeiten dehnen.",
                zh: "词尾长音接下一词词首海姆宰，延长 4–5 拍。",
                ja: "次の語頭のハムザに続く長音。4〜5拍伸ばします。"
            )
        case .madLazim:
            return L.m(
                lang,
                en: "Mad before shaddah or permanent sukun — hold a full 6 counts.",
                id: "Mad bertemu tasydid atau sukun asli, tahan penuh 6 harakat.",
                nl: "Mad vóór vaste shaddah of sukun — houd volle 6 tellen aan.",
                fr: "Mad devant chadda ou soukoun fixe — maintenez 6 temps.",
                de: "Mad vor fester Schadda oder Sukun — volle 6 Zählzeiten halten.",
                zh: "长音后接叠音或原静符，饱满延长 6 拍。",
                ja: "シャッダまたは本来のスクーンが続く長音。6拍伸ばします。"
            )
        case .madShilah:
            return L.m(
                lang,
                en: "Lengthen pronoun Ha (ـهُۥ / ـهِۦ) for 2 counts when continuing.",
                id: "Panjangkan Ha dhamir (ـهُۥ / ـهِۦ) 2 harakat saat dibaca sambung.",
                nl: "Verleng voornaamwoord Ha (ـهُۥ / ـهِۦ) 2 tellen bij doorlezen.",
                fr: "Allongez le pronom Ha (ـهُۥ / ـهِۦ) de 2 temps en liaison.",
                de: "Pronomen Ha (ـهُۥ / ـهِۦ) beim Weiterlesen 2 Zählzeiten dehnen.",
                zh: "代词哈（ـهُۥ / ـهِۦ）连读时平滑延长 2 拍。",
                ja: "代名詞ハー（ـهُۥ / ـهِۦ）を続けて読む際に2拍伸ばします。"
            )
        case .tafkhim:
            return L.m(
                lang,
                en: "Pronounce with a full, heavy elevated-tongue resonance.",
                id: "Ucapkan dengan suara tebal memenuhi rongga mulut.",
                nl: "Spreek uit met een volle, zware klank.",
                fr: "Prononcez avec une résonance pleine et emphatique.",
                de: "Mit vollem, kräftigem Klang aussprechen.",
                zh: "以满口浑厚的重音读出。",
                ja: "口全体に響く重厚な音で発音します。"
            )
        case .silentLetter:
            return L.m(
                lang,
                en: "Silent letter or connecting wasl — skip when reading through.",
                id: "Huruf diam atau hamzah washal, dilewati saat membaca sambung.",
                nl: "Stille letter of wasl — sla over bij doorlezen.",
                fr: "Lettre muette ou wasl — non prononcée en liaison.",
                de: "Stummer Buchstabe oder Wasl — beim Weiterlesen überspringen.",
                zh: "不发音字母或连读海姆宰，连读时略过。",
                ja: "無音文字またはワスル。続けて読む際は発音しません。"
            )
        }
    }

    var sampleArabic: String {
        switch self {
        case .ghunnah: return "إِنَّ"
        case .idghamBighunnah: return "مَن يَقُولُ"
        case .idghamBilaghunnah: return "مِن رَّبِّهِمْ"
        case .idghamMimi: return "لَهُم مَّا"
        case .ikhfaHaqiqi: return "مِن قَبْلِ"
        case .ikhfaSyafawi: return "هُم بِمُؤْمِنِينَ"
        case .iqlab: return "مِنۢ بَعْدِ"
        case .qalqalah: return "يَدْعُو"
        case .madThabii: return "ٱلرَّحْمَٰنِ"
        case .madWajib: return "سَوَآءٌ"
        case .madJaiz: return "بِمَآ أُنزِلَ"
        case .madLazim: return "ٱلضَّآلِّينَ"
        case .madShilah: return "بِهِۦ"
        case .tafkhim: return "ٱلصِّرَٰطَ"
        case .silentLetter: return "أُو۟لَٰٓئِكَ"
        }
    }

    /// Reference-only rules shown in the Tajwid Guide sheet (uncolored in Mushaf for clean readability).
    static func izharTitle(for lang: AppLanguage) -> String {
        L.m(
            lang,
            en: "Izhar Halqi & Shafawi",
            id: "Izhar Halqi & Syafawi",
            nl: "Izhar Halqi & Shafawi",
            fr: "Izhar Halqi & Chafawi",
            de: "Izhar Halqi & Schafawi",
            zh: "显读（Izhar Halqi & Shafawi）",
            ja: "イズハール（明瞭発音）"
        )
    }
    static func izharDesc(for lang: AppLanguage) -> String {
        L.m(
            lang,
            en: "Shown in normal ink: Nun sukun / tanwin before ء ه ع ح غ خ, or Mim sukun before any letter except م / ب — read clearly with no nasal hum.",
            id: "Ditampilkan tinta biasa: Nun sukun / tanwin bertemu ء ه ع ح غ خ, atau Mim sukun selain م / ب — dibaca jelas tanpa dengung.",
            nl: "Weergegeven in normale inkt: Nun sukun / tanwin vóór ء ه ع ح غ خ, of Mim sukun behalve vóór م / ب — helder uitspreken zonder neusklank.",
            fr: "Affiché en encre normale : Noun soukoun / tanwin devant ء ه ع ح غ خ, ou Mim soukoun hors م / ب — lire clairement sans nasillement.",
            de: "In normaler Schrift: Nun Sukun / Tanwin vor ء ه ع ح غ خ oder Mim Sukun außer vor م / ب — klar und ohne Nasalton lesen.",
            zh: "以常规墨色显示：静符努恩/双音符遇喉音字母（ء ه ع ح غ خ），或静符米姆遇 م / ب 以外字母——清晰直读，不带鼻音。",
            ja: "通常文字で表示：ヌーン・スクーン／タンウィーンが喉音（ء ه ع ح غ خ）の前、またはミーム・スクーンが م / ب 以外の前に来る場合は鼻音なしで明瞭に読みます。"
        )
    }

    enum RuleGroup: String, CaseIterable, Identifiable, Sendable {
        case all
        case nasalAndMerging
        case elongation
        case articulation

        var id: String { rawValue }

        func title(for lang: AppLanguage) -> String {
            switch self {
            case .all:
                return L.m(lang, en: "All Rules", id: "Semua", nl: "Alle regels", fr: "Toutes", de: "Alle Regeln", zh: "全部规则", ja: "すべて")
            case .nasalAndMerging:
                return L.m(lang, en: "Nun & Mim", id: "Nun & Mim", nl: "Nun & Mim", fr: "Noun & Mim", de: "Nun & Mim", zh: "努恩与米姆", ja: "ヌーン・ミーム")
            case .elongation:
                return L.m(lang, en: "Mad (Length)", id: "Mad (Panjang)", nl: "Mad (Lengte)", fr: "Mad (Durée)", de: "Mad (Dehnung)", zh: "长音（Mad）", ja: "マッド（長音）")
            case .articulation:
                return L.m(lang, en: "Bounce & Heavy", id: "Qalqalah & Tebal", nl: "Qalqalah & Vol", fr: "Rebond & Emphase", de: "Qalqalah & Voll", zh: "回弹与重音", ja: "反響・重音")
            }
        }
    }

    var ruleGroup: RuleGroup {
        switch self {
        case .ghunnah, .idghamBighunnah, .idghamBilaghunnah, .idghamMimi, .ikhfaHaqiqi, .ikhfaSyafawi, .iqlab:
            return .nasalAndMerging
        case .madThabii, .madWajib, .madJaiz, .madLazim, .madShilah:
            return .elongation
        case .qalqalah, .tafkhim, .silentLetter:
            return .articulation
        }
    }

    func practiceKeyLetters(for lang: AppLanguage) -> String {
        let lettersWord = L.m(lang, en: "Letters", id: "Huruf", nl: "Letters", fr: "Lettres", de: "Buchstaben", zh: "字母", ja: "文字")
        let triggerWord = L.m(lang, en: "Trigger", id: "Tanda", nl: "Teken", fr: "Repère", de: "Merkmal", zh: "标志", ja: "目印")
        switch self {
        case .ghunnah:
            return "\(triggerWord): نّ  مّ (Shaddah)"
        case .idghamBighunnah:
            return "\(lettersWord): ي  ن  م  و"
        case .idghamBilaghunnah:
            return "\(lettersWord): ل  ر"
        case .idghamMimi:
            return "\(triggerWord): مْ + م"
        case .ikhfaHaqiqi:
            return "15 \(lettersWord): ت ث ج د ذ ز س ش ص ض ط ظ ف ق ك"
        case .ikhfaSyafawi:
            return "\(triggerWord): مْ + ب"
        case .iqlab:
            return "\(triggerWord): نْ / Tanwin + ب (م)"
        case .qalqalah:
            return "5 \(lettersWord): ق  ط  ب  ج  د (Sukun)"
        case .madThabii:
            return "\(triggerWord): ـَا  ـِي  ـُو  ـٰ"
        case .madWajib:
            return L.m(lang, en: "Mad + ء in one word ( ـٓ )", id: "Mad + ء dalam satu kata ( ـٓ )", nl: "Mad + ء in één woord ( ـٓ )", fr: "Mad + ء dans un mot ( ـٓ )", de: "Mad + ء in einem Wort ( ـٓ )", zh: "同词内 Mad + ء ( ـٓ )", ja: "同一語内の Mad + ء ( ـٓ )")
        case .madJaiz:
            return L.m(lang, en: "Mad + أ / إ across two words", id: "Mad di akhir kata + أ / إ", nl: "Mad + أ / إ over twee woorden", fr: "Mad + أ / إ entre deux mots", de: "Mad + أ / إ über zwei Wörter", zh: "跨词 Mad + أ / إ", ja: "2語にまたがる Mad + أ / إ")
        case .madLazim:
            return L.m(lang, en: "Mad ( ـٓ ) + Shaddah / Sukun", id: "Mad ( ـٓ ) + Tasydid / Sukun asli", nl: "Mad ( ـٓ ) + Shaddah / Sukun", fr: "Mad ( ـٓ ) + Chadda / Soukoun", de: "Mad ( ـٓ ) + Schadda / Sukun", zh: "Mad ( ـٓ ) + 叠音 / 原静符", ja: "Mad ( ـٓ ) + シャッダ / スクーン")
        case .madShilah:
            return "\(triggerWord): ـهُۥ / ـهِۦ"
        case .tafkhim:
            return "7 \(lettersWord): خ ص ض غ ط ق ظ + اللّٰه"
        case .silentLetter:
            return "\(triggerWord): ٱ (Wasl) · ۟"
        }
    }
}

struct TajwidSpan: Sendable, Equatable {
    let start: Int // Scalar/Character offset in original String indices stored as UTF-16 or Character count
    let end: Int
    let rule: TajwidRule
    let snippet: String
}

struct TajwidTapInfo: Identifiable, Equatable, Sendable {
    let id = UUID()
    let rule: TajwidRule
    let snippet: String
    let surahNumber: Int
    let ayahNumber: Int
    let anchorGlobal: CGPoint
    var anchorRectGlobal: CGRect? = nil
}

// MARK: - Accurate Tanzil-Uthmani Tajwid Scanner (UnicodeScalar-Safe!)

enum QuranTajwidEngine {
    private static let idghamBighunnahLetters: Set<UnicodeScalar> = ["ي", "ن", "م", "و"]
    private static let idghamBilaghunnahLetters: Set<UnicodeScalar> = ["ل", "ر"]
    private static let qalqalahLetters: Set<UnicodeScalar> = ["ق", "ط", "ب", "ج", "د"]
    private static let ikhfaLetters: Set<UnicodeScalar> = [
        "ت", "ث", "ج", "د", "ذ", "ز", "س", "ش", "ص", "ض", "ط", "ظ", "ف", "ق", "ك"
    ]
    private static let tafkhimLetters: Set<UnicodeScalar> = ["خ", "ص", "ض", "غ", "ط", "ق", "ظ"]
    private static let hamzahForms: Set<UnicodeScalar> = ["ء", "أ", "إ", "آ", "ؤ", "ئ"]

    private static let nunScalar: UnicodeScalar = "\u{0646}"
    private static let mimScalar: UnicodeScalar = "\u{0645}"
    private static let baScalar: UnicodeScalar = "\u{0628}"
    private static let lamScalar: UnicodeScalar = "\u{0644}"
    private static let haScalar: UnicodeScalar = "\u{0647}"
    private static let wawScalar: UnicodeScalar = "\u{0648}"
    private static let yaScalar: UnicodeScalar = "\u{064A}"
    private static let alifScalar: UnicodeScalar = "\u{0627}"
    private static let alifMaqsuraScalar: UnicodeScalar = "\u{0649}"
    private static let daggerAlif: UnicodeScalar = "\u{0670}"
    private static let fathaTanwin: UnicodeScalar = "\u{064B}"
    private static let dammaTanwin: UnicodeScalar = "\u{064C}"
    private static let kasraTanwin: UnicodeScalar = "\u{064D}"
    private static let fatha: UnicodeScalar = "\u{064E}"
    private static let damma: UnicodeScalar = "\u{064F}"
    private static let kasra: UnicodeScalar = "\u{0650}"
    private static let shaddah: UnicodeScalar = "\u{0651}"
    private static let sukun: UnicodeScalar = "\u{0652}"
    private static let maddah: UnicodeScalar = "\u{0653}"
    private static let alifWasla: UnicodeScalar = "\u{0671}"
    private static let sifrMustadir: UnicodeScalar = "\u{06DF}"
    private static let sifrMustatil: UnicodeScalar = "\u{06E0}"
    private static let smallHighMeem: UnicodeScalar = "\u{06E2}"
    private static let smallWaw: UnicodeScalar = "\u{06E5}"
    private static let smallYa: UnicodeScalar = "\u{06E6}"

    private struct Token {
        let base: UnicodeScalar
        let rangeStart: Int // Character index in input String (grapheme-cluster safe)
        let rangeEnd: Int   // Exclusive Character index
        let marks: [UnicodeScalar]
        let precededBySpace: Bool

        var hasSukun: Bool { marks.contains(sukun) }
        var hasShaddah: Bool { marks.contains(shaddah) }
        var hasFatha: Bool { marks.contains(fatha) }
        var hasDamma: Bool { marks.contains(damma) }
        var hasKasra: Bool { marks.contains(kasra) }
        var hasDaggerAlif: Bool { marks.contains(daggerAlif) }
        var hasMaddah: Bool { marks.contains(maddah) }
        var hasTanwin: Bool { marks.contains(fathaTanwin) || marks.contains(dammaTanwin) || marks.contains(kasraTanwin) }
        var hasVowel: Bool {
            marks.contains(fatha) || marks.contains(damma) || marks.contains(kasra) || hasTanwin
        }
        var hasSilentZero: Bool { marks.contains(sifrMustadir) || marks.contains(sifrMustatil) }
        var hasSmallHighMeem: Bool { marks.contains(smallHighMeem) }
        var hasSmallWawOrYa: Bool { marks.contains(smallWaw) || marks.contains(smallYa) }
    }

    private static func isArabicMark(_ sc: UnicodeScalar) -> Bool {
        let v = sc.value
        return (v >= 0x064B && v <= 0x065F)
            || v == 0x0670
            || (v >= 0x06D6 && v <= 0x06DC)
            || (v >= 0x06DF && v <= 0x06E8)
            || (v >= 0x06EA && v <= 0x06ED)
    }

    private static func isWaqfOrOrnament(_ sc: UnicodeScalar) -> Bool {
        let v = sc.value
        return (v >= 0x06D6 && v <= 0x06DE) || v == 0x06E9
    }

    private static func tokenize(_ text: String) -> [Token] {
        let chars = Array(text)
        var tokens: [Token] = []
        tokens.reserveCapacity(chars.count / 2)

        var i = 0
        var sawSpace = false
        while i < chars.count {
            let ch = chars[i]
            if ch.isWhitespace {
                sawSpace = true
                i += 1
                continue
            }
            let scalars = Array(ch.unicodeScalars)
            guard let baseScalar = scalars.first else {
                i += 1
                continue
            }
            if isWaqfOrOrnament(baseScalar) {
                i += 1
                continue
            }
            // Standalone combining mark attached to previous token (e.g. small waw/ya separated by space/cluster).
            if isArabicMark(baseScalar) {
                if !tokens.isEmpty {
                    let prev = tokens.removeLast()
                    tokens.append(
                        Token(
                            base: prev.base,
                            rangeStart: prev.rangeStart,
                            rangeEnd: i + 1,
                            marks: prev.marks + scalars,
                            precededBySpace: prev.precededBySpace
                        )
                    )
                }
                i += 1
                continue
            }

            let marks = Array(scalars.dropFirst()).filter(isArabicMark)
            tokens.append(Token(base: baseScalar, rangeStart: i, rangeEnd: i + 1, marks: marks, precededBySpace: sawSpace))
            sawSpace = false
            i += 1
        }
        return tokens
    }

    static func analyze(_ text: String) -> [TajwidSpan] {
        let chars = Array(text)
        let tokens = tokenize(text)
        guard !tokens.isEmpty else { return [] }

        var rulePerToken = [TajwidRule?](repeating: nil, count: tokens.count)
        var snippetRangePerToken = [(Int, Int)?](repeating: nil, count: tokens.count)

        func mark(_ idx: Int, _ rule: TajwidRule, startTok: Int? = nil, endTok: Int? = nil) {
            guard idx >= 0 && idx < tokens.count else { return }
            if rulePerToken[idx] != nil { return }
            rulePerToken[idx] = rule
            let s = tokens[startTok ?? idx].rangeStart
            let e = tokens[endTok ?? idx].rangeEnd
            snippetRangePerToken[idx] = (s, e)
        }

        func nextConsonant(after idx: Int) -> Int? {
            var j = idx + 1
            while j < tokens.count {
                let t = tokens[j]
                if t.base == alifWasla {
                    j += 1
                    continue
                }
                if (t.base == alifMaqsuraScalar || t.base == alifScalar)
                    && !t.hasVowel && !t.hasShaddah && !t.hasSukun {
                    j += 1
                    continue
                }
                if t.hasSilentZero {
                    j += 1
                    continue
                }
                return j
            }
            return nil
        }

        for i in 0..<tokens.count {
            let tok = tokens[i]

            // 1. Silent letters (Sifr Mustadir / Mustatil)
            if tok.hasSilentZero {
                mark(i, .silentLetter)
                continue
            }

            // 2. Mad rules driven by explicit Uthmani Maddah (U+0653)
            if tok.hasMaddah {
                let nextIdx = (i + 1 < tokens.count) ? (i + 1) : nil
                if let n = nextIdx {
                    let nt = tokens[n]
                    if nt.hasShaddah || (nt.hasSukun && !nt.precededBySpace) {
                        mark(i, .madLazim, startTok: max(0, i - 1), endTok: n)
                    } else if hamzahForms.contains(nt.base) {
                        let rule: TajwidRule = nt.precededBySpace ? .madJaiz : .madWajib
                        mark(i, rule, startTok: max(0, i - 1), endTok: n)
                    } else if nt.base == alifWasla {
                        mark(i, .madLazim, startTok: max(0, i - 1), endTok: n)
                    } else {
                        mark(i, .madJaiz, startTok: max(0, i - 1), endTok: i)
                    }
                } else {
                    mark(i, .madWajib)
                }
                continue
            }

            // 3. Mad Shilah (small waw U+06E5 / small ya U+06E6)
            if tok.hasSmallWawOrYa && !tok.hasMaddah {
                mark(i, .madShilah, startTok: i, endTok: i)
            }

            // 4. Nun Sukun / Unvowelled Nun & Tanwin Rules
            let isNunUnvowelled = (tok.base == nunScalar && !tok.hasVowel && !tok.hasShaddah)
            let isTanwinCarrier = tok.hasTanwin

            if isNunUnvowelled || isTanwinCarrier {
                if tok.hasSmallHighMeem {
                    let nextI = nextConsonant(after: i)
                    mark(i, .iqlab, startTok: i, endTok: nextI ?? i)
                    if let nextI {
                        mark(nextI, .iqlab, startTok: i, endTok: nextI)
                    }
                    continue
                }

                if let nextI = nextConsonant(after: i) {
                    let nextTok = tokens[nextI]
                    let nextBase = nextTok.base
                    let canAssimilateOrHide = isTanwinCarrier || !tok.hasSukun

                    if canAssimilateOrHide {
                        if nextBase == baScalar {
                            mark(i, .iqlab, startTok: i, endTok: nextI)
                            mark(nextI, .iqlab, startTok: i, endTok: nextI)
                            continue
                        }
                        if idghamBighunnahLetters.contains(nextBase) && nextTok.precededBySpace {
                            mark(i, .idghamBighunnah, startTok: i, endTok: nextI)
                            mark(nextI, .idghamBighunnah, startTok: i, endTok: nextI)
                            continue
                        }
                        if idghamBilaghunnahLetters.contains(nextBase) && nextTok.precededBySpace {
                            mark(i, .idghamBilaghunnah, startTok: i, endTok: nextI)
                            mark(nextI, .idghamBilaghunnah, startTok: i, endTok: nextI)
                            continue
                        }
                        if ikhfaLetters.contains(nextBase) {
                            mark(i, .ikhfaHaqiqi, startTok: i, endTok: nextI)
                            mark(nextI, .ikhfaHaqiqi, startTok: i, endTok: nextI)
                            continue
                        }
                    }
                }
            }

            // 5. Mim Sukun / Unvowelled Mim Rules (Ikhfa Syafawi & Idgham Mimi)
            if tok.base == mimScalar && !tok.hasVowel && !tok.hasShaddah {
                if let nextI = nextConsonant(after: i) {
                    let nextTok = tokens[nextI]
                    if nextTok.base == baScalar {
                        mark(i, .ikhfaSyafawi, startTok: i, endTok: nextI)
                        mark(nextI, .ikhfaSyafawi, startTok: i, endTok: nextI)
                        continue
                    }
                    if nextTok.base == mimScalar {
                        mark(i, .idghamMimi, startTok: i, endTok: nextI)
                        mark(nextI, .idghamMimi, startTok: i, endTok: nextI)
                        continue
                    }
                }
            }

            // 6. Ghunnah (Nun or Mim with Shaddah)
            if (tok.base == nunScalar || tok.base == mimScalar) && tok.hasShaddah {
                mark(i, .ghunnah, startTok: max(0, i - 1), endTok: i)
                continue
            }

            // 7. Qalqalah (ق ط ب ج د with sukun)
            if qalqalahLetters.contains(tok.base) && tok.hasSukun {
                mark(i, .qalqalah, startTok: i, endTok: min(tokens.count - 1, i + 1))
                continue
            }

            // 8. Silent connecting Alif Wasla (mid-verse only so first letter stays crisp)
            if i > 0 && tok.base == alifWasla {
                mark(i, .silentLetter)
                continue
            }

            // 9. Silent Lam in Alif-Lam Syamsiyah (keep the Lafzul Jalalah "ٱللَّهُ" crisp & undimmed)
            if tok.base == lamScalar && !tok.hasVowel && !tok.hasSukun && !tok.hasShaddah,
               i > 0 && tokens[i - 1].base == alifWasla,
               i + 1 < tokens.count && tokens[i + 1].hasShaddah && tokens[i + 1].base != lamScalar {
                mark(i, .silentLetter)
                continue
            }

            // 10. Lafzul Jalalah Tafkhim (اللّٰه preceded by fatha/damma or at start of verse)
            if tok.base == lamScalar && tok.hasShaddah && tok.hasDaggerAlif,
               i + 1 < tokens.count && tokens[i + 1].base == haScalar {
                let prevKasra: Bool = {
                    var p = i - 1
                    while p >= 0 {
                        if tokens[p].base == alifWasla || (tokens[p].base == lamScalar && !tokens[p].hasVowel) {
                            p -= 1
                            continue
                        }
                        return tokens[p].hasKasra
                    }
                    return false
                }()
                if !prevKasra {
                    if i > 0 && tokens[i - 1].base == lamScalar && !tokens[i - 1].precededBySpace {
                        mark(i - 1, .tafkhim, startTok: max(0, i - 1), endTok: i + 1)
                    }
                    mark(i, .tafkhim, startTok: max(0, i - 1), endTok: i + 1)
                    continue
                }
            }

            // 11. Mad Thabi'i (Standing Dagger Alif U+0670 or Natural Alif/Waw/Ya Elongation)
            if tok.hasDaggerAlif && !tok.hasMaddah {
                mark(i, .madThabii, startTok: i, endTok: i)
                continue
            }
            if !tok.precededBySpace && !tok.hasVowel && !tok.hasShaddah && !tok.hasMaddah && !tok.hasSilentZero && i > 0 {
                let prev = tokens[i - 1]
                if ((tok.base == alifScalar || tok.base == alifMaqsuraScalar) && prev.hasFatha)
                    || (tok.base == wawScalar && prev.hasDamma && !tok.hasSukun)
                    || (tok.base == yaScalar && prev.hasKasra && !tok.hasSukun) {
                    let hasFollowingHamzahOrSukun: Bool = {
                        guard i + 1 < tokens.count else { return false }
                        let nt = tokens[i + 1]
                        return hamzahForms.contains(nt.base) || (!nt.precededBySpace && (nt.hasSukun || nt.hasShaddah))
                    }()
                    if !hasFollowingHamzahOrSukun {
                        mark(i, .madThabii, startTok: i - 1, endTok: i)
                        continue
                    }
                }
            }

            // 12. Tafkhim on Isti'la Heavy Consonants (خ ص ض غ ط ق ظ) when vowelled
            if tafkhimLetters.contains(tok.base) && (tok.hasVowel || tok.hasShaddah) {
                mark(i, .tafkhim, startTok: i, endTok: i)
                continue
            }
        }

        // Convert per-token annotations into non-overlapping contiguous TajwidSpans.
        var spans: [TajwidSpan] = []
        var i = 0
        while i < tokens.count {
            guard let rule = rulePerToken[i] else {
                i += 1
                continue
            }
            let startIdx = tokens[i].rangeStart
            var endIdx = tokens[i].rangeEnd
            let snippetBounds = snippetRangePerToken[i] ?? (startIdx, endIdx)

            var j = i + 1
            while j < tokens.count && rulePerToken[j] == rule && !tokens[j].precededBySpace && tokens[j].rangeStart == endIdx {
                endIdx = tokens[j].rangeEnd
                j += 1
            }

            let safeS = max(0, min(chars.count, snippetBounds.0))
            let safeE = max(safeS, min(chars.count, snippetBounds.1))
            let snippet = String(chars[safeS..<safeE]).trimmingCharacters(in: .whitespacesAndNewlines)

            spans.append(TajwidSpan(start: startIdx, end: endIdx, rule: rule, snippet: snippet))
            i = j
        }
        return spans
    }

    static func analyzeCached(globalNumber: Int, text: String) -> [TajwidSpan] {
        spanCacheLock.lock()
        if let cached = spanCache[globalNumber] {
            spanCacheLock.unlock()
            return cached
        }
        spanCacheLock.unlock()

        let parsed = analyze(text)

        spanCacheLock.lock()
        if spanCache.count > 1200 {
            spanCache.removeAll(keepingCapacity: true)
        }
        spanCache[globalNumber] = parsed
        spanCacheLock.unlock()
        return parsed
    }

    private static let spanCacheLock = NSLock()
    private static var spanCache: [Int: [TajwidSpan]] = [:]

    private struct AttributedAyahKey: Hashable {
        let surahNumber: Int
        let globalNumber: Int
        let font: Font
        let baseColor: Color
        let isDark: Bool
        let showTajwid: Bool
        let hasFallbackLink: Bool
    }

    private static let attrCacheLock = NSLock()
    private static var attrCache: [AttributedAyahKey: AttributedString] = [:]

    /// Builds an interactive AttributedString for a single ayah (cached Tajwid & AttributedString for silky 120Hz scrolling!).
    static func attributedAyah(
        surahNumber: Int,
        ayah: Ayah,
        font: Font,
        baseColor: Color,
        backgroundColor: Color? = nil,
        isDark: Bool,
        showTajwid: Bool,
        fallbackLink: URL?
    ) -> AttributedString {
        let cacheKey: AttributedAyahKey? = (backgroundColor == nil)
            ? AttributedAyahKey(
                surahNumber: surahNumber,
                globalNumber: ayah.globalNumber,
                font: font,
                baseColor: baseColor,
                isDark: isDark,
                showTajwid: showTajwid,
                hasFallbackLink: fallbackLink != nil
            )
            : nil

        if let cacheKey {
            attrCacheLock.lock()
            if let hit = attrCache[cacheKey] {
                attrCacheLock.unlock()
                return hit
            }
            attrCacheLock.unlock()
        }

        let built = buildAttributedAyah(
            surahNumber: surahNumber,
            ayah: ayah,
            font: font,
            baseColor: baseColor,
            backgroundColor: backgroundColor,
            isDark: isDark,
            showTajwid: showTajwid,
            fallbackLink: fallbackLink
        )

        if let cacheKey {
            attrCacheLock.lock()
            if attrCache.count > 900 {
                attrCache.removeAll(keepingCapacity: true)
            }
            attrCache[cacheKey] = built
            attrCacheLock.unlock()
        }
        return built
    }

    private static func buildAttributedAyah(
        surahNumber: Int,
        ayah: Ayah,
        font: Font,
        baseColor: Color,
        backgroundColor: Color? = nil,
        isDark: Bool,
        showTajwid: Bool,
        fallbackLink: URL?
    ) -> AttributedString {
        guard showTajwid else {
            var run = AttributedString(ayah.arabic)
            run.font = font
            run.foregroundColor = baseColor
            run.underlineStyle = nil
            if let backgroundColor { run.backgroundColor = backgroundColor }
            if let fallbackLink { run.link = fallbackLink }
            return run
        }

        let chars = Array(ayah.arabic)
        let spans = analyzeCached(globalNumber: ayah.globalNumber, text: ayah.arabic)
        var result = AttributedString()
        var cursor = 0

        for span in spans {
            if span.start > cursor {
                let plainText = String(chars[cursor..<span.start])
                var plainRun = AttributedString(plainText)
                plainRun.font = font
                plainRun.foregroundColor = baseColor
                plainRun.underlineStyle = nil
                if let backgroundColor { plainRun.backgroundColor = backgroundColor }
                if let fallbackLink { plainRun.link = fallbackLink }
                result.append(plainRun)
            }

            let coloredText = String(chars[span.start..<span.end])
            var ruleRun = AttributedString(coloredText)
            ruleRun.font = font
            ruleRun.foregroundColor = span.rule.color(isDark: isDark)
            ruleRun.underlineStyle = nil
            if let backgroundColor { ruleRun.backgroundColor = backgroundColor }

            let encodedSnippet = span.snippet.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
            if let tajwidURL = URL(string: "alquran://tajwid/\(surahNumber)/\(ayah.number)/\(span.rule.rawValue)/\(encodedSnippet)") {
                ruleRun.link = tajwidURL
            } else if let fallbackLink {
                ruleRun.link = fallbackLink
            }
            result.append(ruleRun)
            cursor = span.end
        }

        if cursor < chars.count {
            let tailText = String(chars[cursor..<chars.count])
            var tailRun = AttributedString(tailText)
            tailRun.font = font
            tailRun.foregroundColor = baseColor
            tailRun.underlineStyle = nil
            if let backgroundColor { tailRun.backgroundColor = backgroundColor }
            if let fallbackLink { tailRun.link = fallbackLink }
            result.append(tailRun)
        }

        return result
    }

    /// Computes exact Character range of the 1-indexed spoken word inside `ayah.arabic` matching `splitUthmaniWords`.
    static func allWordCharacterRanges(in arabic: String) -> [Range<Int>] {
        let chars = Array(arabic)
        var rawRanges: [Range<Int>] = []
        var i = 0
        while i < chars.count {
            while i < chars.count && chars[i].isWhitespace { i += 1 }
            guard i < chars.count else { break }
            let start = i
            while i < chars.count && !chars[i].isWhitespace { i += 1 }
            rawRanges.append(start..<i)
        }
        guard !rawRanges.isEmpty else { return [] }

        // Merge standalone pause/ornamental mark tokens identically to QuranWordByWordService.splitUthmaniWords
        var mergedRanges: [Range<Int>] = []
        mergedRanges.reserveCapacity(rawRanges.count)
        for r in rawRanges {
            let slice = String(chars[r])
            let isStandaloneMark = slice.unicodeScalars.allSatisfy { sc in
                let v = sc.value
                return (v >= 0x06D6 && v <= 0x06ED) || v == 0x06DD
            }
            if isStandaloneMark, let prev = mergedRanges.last {
                mergedRanges[mergedRanges.count - 1] = prev.lowerBound..<r.upperBound
            } else {
                mergedRanges.append(r)
            }
        }
        return mergedRanges
    }

    static func wordCharacterRange(in arabic: String, wordPosition: Int) -> Range<Int>? {
        guard wordPosition >= 1 else { return nil }
        let mergedRanges = allWordCharacterRanges(in: arabic)
        let targetIdx = wordPosition - 1
        guard targetIdx >= 0 && targetIdx < mergedRanges.count else { return nil }
        return mergedRanges[targetIdx]
    }

    /// Builds a Tajwid-colored AttributedString with real-time karaoke illumination on the currently recited Arabic word.
    static func attributedAyahWithWordSync(
        surahNumber: Int,
        ayah: Ayah,
        font: Font,
        baseColor: Color,
        backgroundColor: Color? = nil,
        isDark: Bool,
        showTajwid: Bool,
        activeWordPosition: Int?,
        activeWordHighlight: Color,
        fallbackLink: URL?
    ) -> AttributedString {
        guard let pos = activeWordPosition,
              let wordRange = wordCharacterRange(in: ayah.arabic, wordPosition: pos) else {
            return attributedAyah(
                surahNumber: surahNumber,
                ayah: ayah,
                font: font,
                baseColor: baseColor,
                backgroundColor: backgroundColor,
                isDark: isDark,
                showTajwid: showTajwid,
                fallbackLink: fallbackLink
            )
        }

        let chars = Array(ayah.arabic)
        let spans = showTajwid ? analyzeCached(globalNumber: ayah.globalNumber, text: ayah.arabic) : []
        var result = AttributedString()

        func appendChunk(_ start: Int, _ end: Int, color: Color, link: URL?) {
            guard end > start else { return }
            let overlapStart = max(start, wordRange.lowerBound)
            let overlapEnd = min(end, wordRange.upperBound)

            if overlapEnd <= overlapStart {
                var run = AttributedString(String(chars[start..<end]))
                run.font = font
                run.foregroundColor = color
                run.underlineStyle = nil
                if let backgroundColor { run.backgroundColor = backgroundColor }
                if let link { run.link = link }
                result.append(run)
                return
            }

            if overlapStart > start {
                var pre = AttributedString(String(chars[start..<overlapStart]))
                pre.font = font
                pre.foregroundColor = color
                pre.underlineStyle = nil
                if let backgroundColor { pre.backgroundColor = backgroundColor }
                if let link { pre.link = link }
                result.append(pre)
            }

            var active = AttributedString(String(chars[overlapStart..<overlapEnd]))
            active.font = font
            active.foregroundColor = color
            active.underlineStyle = nil
            active.backgroundColor = activeWordHighlight
            if let link { active.link = link }
            result.append(active)

            if end > overlapEnd {
                var post = AttributedString(String(chars[overlapEnd..<end]))
                post.font = font
                post.foregroundColor = color
                post.underlineStyle = nil
                if let backgroundColor { post.backgroundColor = backgroundColor }
                if let link { post.link = link }
                result.append(post)
            }
        }

        var cursor = 0
        for span in spans {
            if span.start > cursor {
                appendChunk(cursor, span.start, color: baseColor, link: fallbackLink)
            }
            let encodedSnippet = span.snippet.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
            let tajwidURL = URL(string: "alquran://tajwid/\(surahNumber)/\(ayah.number)/\(span.rule.rawValue)/\(encodedSnippet)")
            appendChunk(span.start, span.end, color: span.rule.color(isDark: isDark), link: tajwidURL ?? fallbackLink)
            cursor = span.end
        }
        if cursor < chars.count {
            appendChunk(cursor, chars.count, color: baseColor, link: fallbackLink)
        }
        return result
    }

    static func parseTajwidURL(_ url: URL) -> (surah: Int, ayah: Int, rule: TajwidRule, snippet: String)? {
        guard url.scheme == "alquran", url.host == "tajwid" else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        guard parts.count >= 3,
              let sNum = Int(parts[0]),
              let aNum = Int(parts[1]),
              let rule = TajwidRule(rawValue: parts[2]) else { return nil }
        let snippet = parts.count >= 4 ? (parts[3].removingPercentEncoding ?? parts[3]) : rule.sampleArabic
        return (sNum, aNum, rule, snippet)
    }

    /// Colors an individual Arabic word snippet with interactive Tajwid links for Word-by-Word display.
    static func attributedSingleWord(
        surahNumber: Int,
        ayahNumber: Int,
        wordText: String,
        font: Font,
        baseColor: Color,
        isDark: Bool,
        showTajwid: Bool
    ) -> AttributedString {
        guard showTajwid else {
            var plain = AttributedString(wordText)
            plain.font = font
            plain.foregroundColor = baseColor
            return plain
        }

        let chars = Array(wordText)
        let spans = analyze(wordText)
        guard !spans.isEmpty else {
            var plain = AttributedString(wordText)
            plain.font = font
            plain.foregroundColor = baseColor
            return plain
        }

        var result = AttributedString()
        var cursor = 0
        for span in spans {
            if span.start > cursor {
                var r = AttributedString(String(chars[cursor..<span.start]))
                r.font = font
                r.foregroundColor = baseColor
                result.append(r)
            }
            var cr = AttributedString(String(chars[span.start..<span.end]))
            cr.font = font
            cr.foregroundColor = span.rule.color(isDark: isDark)
            cr.underlineStyle = nil
            let encoded = span.snippet.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
            if let url = URL(string: "alquran://tajwid/\(surahNumber)/\(ayahNumber)/\(span.rule.rawValue)/\(encoded)") {
                cr.link = url
            }
            result.append(cr)
            cursor = span.end
        }
        if cursor < chars.count {
            var tail = AttributedString(String(chars[cursor..<chars.count]))
            tail.font = font
            tail.foregroundColor = baseColor
            result.append(tail)
        }
        return result
    }
}

