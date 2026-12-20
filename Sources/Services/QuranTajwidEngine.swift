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
    case madWajib
    case madJaiz
    case madLazim
    case madShilah
    case silentLetter

    var id: String { rawValue }

    /// Standard Mushaf Tajwid palette, calibrated for crisp legibility in both Light & Dark modes.
    func color(isDark: Bool) -> Color {
        switch self {
        case .ghunnah:
            return isDark ? Color(red: 0.99, green: 0.68, blue: 0.28) : Color(red: 0.84, green: 0.43, blue: 0.04)
        case .idghamBighunnah:
            return isDark ? Color(red: 0.96, green: 0.48, blue: 0.72) : Color(red: 0.78, green: 0.14, blue: 0.45)
        case .idghamBilaghunnah:
            return isDark ? Color(red: 0.68, green: 0.73, blue: 0.80) : Color(red: 0.42, green: 0.47, blue: 0.54)
        case .idghamMimi:
            return isDark ? Color(red: 0.97, green: 0.74, blue: 0.30) : Color(red: 0.78, green: 0.47, blue: 0.03)
        case .ikhfaHaqiqi:
            return isDark ? Color(red: 0.34, green: 0.84, blue: 0.58) : Color(red: 0.06, green: 0.54, blue: 0.32)
        case .ikhfaSyafawi:
            return isDark ? Color(red: 0.28, green: 0.82, blue: 0.74) : Color(red: 0.04, green: 0.50, blue: 0.46)
        case .iqlab:
            return isDark ? Color(red: 0.44, green: 0.74, blue: 0.99) : Color(red: 0.08, green: 0.42, blue: 0.82)
        case .qalqalah:
            return isDark ? Color(red: 0.99, green: 0.46, blue: 0.44) : Color(red: 0.80, green: 0.16, blue: 0.16)
        case .madWajib:
            return isDark ? Color(red: 0.74, green: 0.58, blue: 0.99) : Color(red: 0.42, green: 0.20, blue: 0.76)
        case .madJaiz:
            return isDark ? Color(red: 0.58, green: 0.66, blue: 0.99) : Color(red: 0.24, green: 0.32, blue: 0.78)
        case .madLazim:
            return isDark ? Color(red: 0.92, green: 0.48, blue: 0.92) : Color(red: 0.58, green: 0.10, blue: 0.58)
        case .madShilah:
            return isDark ? Color(red: 0.78, green: 0.66, blue: 0.96) : Color(red: 0.48, green: 0.30, blue: 0.72)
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
        case .madWajib: return "مَدّ وَاجِب مُتَّصِل"
        case .madJaiz: return "مَدّ جَائِز مُنْفَصِل"
        case .madLazim: return "مَدّ لَازِم"
        case .madShilah: return "مَدّ صِلَة"
        case .silentLetter: return "حَرْف صَامِت / وَصْل"
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.ghunnah, _): return "Ghunnah"
        case (.idghamBighunnah, .english): return "Idgham with Ghunnah"
        case (.idghamBighunnah, .indonesian): return "Idgham Bighunnah"
        case (.idghamBilaghunnah, .english): return "Idgham without Ghunnah"
        case (.idghamBilaghunnah, .indonesian): return "Idgham Bilaghunnah"
        case (.idghamMimi, _): return "Idgham Mimi"
        case (.ikhfaHaqiqi, _): return "Ikhfa Haqiqi"
        case (.ikhfaSyafawi, .english): return "Ikhfa Shafawi"
        case (.ikhfaSyafawi, .indonesian): return "Ikhfa Syafawi"
        case (.iqlab, _): return "Iqlab"
        case (.qalqalah, _): return "Qalqalah"
        case (.madWajib, .english): return "Mad Wajib Muttasil"
        case (.madWajib, .indonesian): return "Mad Wajib Muttashil"
        case (.madJaiz, .english): return "Mad Jaiz Munfasil"
        case (.madJaiz, .indonesian): return "Mad Jaiz Munfashil"
        case (.madLazim, _): return "Mad Lazim"
        case (.madShilah, .english): return "Mad Silah"
        case (.madShilah, .indonesian): return "Mad Shilah"
        case (.silentLetter, .english): return "Silent / Hamzatul Wasl"
        case (.silentLetter, .indonesian): return "Huruf Diam / Wasl"
        }
    }

    func harakat(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.ghunnah, _), (.idghamBighunnah, _), (.idghamMimi, _), (.ikhfaHaqiqi, _), (.ikhfaSyafawi, _), (.iqlab, _):
            return lang == .english ? "2 counts" : "2 harakat"
        case (.idghamBilaghunnah, _):
            return lang == .english ? "No nasal" : "Tanpa dengung"
        case (.qalqalah, _):
            return lang == .english ? "Echo bounce" : "Memantul"
        case (.madWajib, _), (.madJaiz, _):
            return lang == .english ? "4–5 counts" : "4–5 harakat"
        case (.madLazim, _):
            return lang == .english ? "6 counts" : "6 harakat"
        case (.madShilah, _):
            return lang == .english ? "2 counts" : "2 harakat"
        case (.silentLetter, _):
            return lang == .english ? "Not pronounced" : "Tidak dibaca"
        }
    }

    func explanation(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.ghunnah, .english):
            return "Nun (نّ) or Mim (مّ) with a shaddah. Hold a gentle nasal hum through the nose for 2 counts."
        case (.ghunnah, .indonesian):
            return "Nun (نّ) atau Mim (مّ) bertasydid. Tahan suara dengung dari rongga hidung selama 2 harakat."
        case (.idghamBighunnah, .english):
            return "Nun sukun or tanwin meeting ي ن م و. Merge smoothly into the next letter with a 2-count nasal hum."
        case (.idghamBighunnah, .indonesian):
            return "Nun sukun atau tanwin bertemu ي ن م و. Leburkan bunyi ke huruf berikutnya sambil berdengung 2 harakat."
        case (.idghamBilaghunnah, .english):
            return "Nun sukun or tanwin meeting ل or ر. Merge completely into the next letter with no nasal hum."
        case (.idghamBilaghunnah, .indonesian):
            return "Nun sukun atau tanwin bertemu ل atau ر. Leburkan penuh ke huruf berikutnya tanpa dengung."
        case (.idghamMimi, .english):
            return "Mim sukun meeting another Mim (م). Merge both into one nasalized Mim held for 2 counts."
        case (.idghamMimi, .indonesian):
            return "Mim sukun bertemu huruf Mim (م). Leburkan jadi satu bunyi Mim berdengung selama 2 harakat."
        case (.ikhfaHaqiqi, .english):
            return "Nun sukun or tanwin before the 15 Ikhfa letters (ت ث ج د ذ ز س ش ص ض ط ظ ف ق ك). Softly conceal the N sound with a 2-count nasal."
        case (.ikhfaHaqiqi, .indonesian):
            return "Nun sukun atau tanwin bertemu salah satu dari 15 huruf ikhfa (ت ث ج د ذ ز س ش ص ض ط ظ ف ق ك). Samarkan bunyi nun dengan dengung 2 harakat."
        case (.ikhfaSyafawi, .english):
            return "Mim sukun before Ba (ب). Gently close the lips without pressing tightly and hum for 2 counts."
        case (.ikhfaSyafawi, .indonesian):
            return "Mim sukun bertemu huruf Ba (ب). Samarkan bunyi mim di bibir dengan dengung lembut 2 harakat."
        case (.iqlab, .english):
            return "Nun sukun or tanwin before Ba (ب). Convert the N sound into a light M sound with a 2-count nasal."
        case (.iqlab, .indonesian):
            return "Nun sukun atau tanwin bertemu huruf Ba (ب). Ubah bunyi nun menjadi bunyi mim ringan dengan dengung 2 harakat."
        case (.qalqalah, .english):
            return "One of the 5 echoing letters (ق ط ب ج د) carrying a sukun. Release with a crisp, light bounce—stronger when stopping."
        case (.qalqalah, .indonesian):
            return "Huruf ق ط ب ج د yang berharakat sukun. Ucapkan dengan pantulan ringan dan jelas (lebih kuat saat waqaf)."
        case (.madWajib, .english):
            return "A long vowel (mad) followed by hamzah (ء) within the same word. Elongate firmly for 4–5 counts."
        case (.madWajib, .indonesian):
            return "Huruf mad bertemu hamzah (ء) dalam satu kata. Panjangkan bacaan wajib 4–5 harakat."
        case (.madJaiz, .english):
            return "A long vowel (mad) at the end of a word followed by hamzah (أ/إ/آ) at the next word. Stretch for 4–5 counts (2 when permissible)."
        case (.madJaiz, .indonesian):
            return "Huruf mad di akhir kata bertemu hamzah di awal kata berikutnya. Panjangkan 4–5 harakat (boleh 2 harakat)."
        case (.madLazim, .english):
            return "A long vowel (mad) followed by a permanent shaddah or sukun. Always hold smoothly for a full 6 counts."
        case (.madLazim, .indonesian):
            return "Huruf mad bertemu tasydid atau sukun asli. Panjangkan secara penuh selama 6 harakat."
        case (.madShilah, .english):
            return "Small waw (ۥ) or small ya (ۦ) after pronoun Ha (ه). Lengthen smoothly for 2 counts when continuing."
        case (.madShilah, .indonesian):
            return "Waw kecil (ۥ) atau ya kecil (ۦ) setelah ha dhamir (ه). Panjangkan 2 harakat saat dibaca sambung."
        case (.silentLetter, .english):
            return "Silent letter or connecting hamzatul wasl (marked with a small circle or wasl). Skip when continuing from the previous word."
        case (.silentLetter, .indonesian):
            return "Huruf diam (bertanda bulat kecil) atau hamzah washal. Dilewati saat membaca sambung dari kata sebelumnya."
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
        case .madWajib: return "سَوَآءٌ"
        case .madJaiz: return "بِمَآ أُنزِلَ"
        case .madLazim: return "ٱلضَّآلِّينَ"
        case .madShilah: return "بِهِۦ"
        case .silentLetter: return "أُو۟لَٰٓئِكَ"
        }
    }

    /// Reference-only rules shown in the Tajwid Guide sheet (uncolored in Mushaf for clean readability).
    static func izharTitle(for lang: AppLanguage) -> String {
        lang == .english ? "Izhar Halqi & Shafawi" : "Izhar Halqi & Syafawi"
    }
    static func izharDesc(for lang: AppLanguage) -> String {
        lang == .english
            ? "Shown in normal ink: Nun sukun / tanwin before ء ه ع ح غ خ, or Mim sukun before any letter except م / ب — read clearly with no nasal hum."
            : "Ditampilkan tinta biasa: Nun sukun / tanwin bertemu ء ه ع ح غ خ, atau Mim sukun selain م / ب — dibaca jelas tanpa dengung."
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
}

// MARK: - Accurate Tanzil-Uthmani Tajwid Scanner (UnicodeScalar-Safe!)

enum QuranTajwidEngine {
    private static let idghamBighunnahLetters: Set<UnicodeScalar> = ["ي", "ن", "م", "و"]
    private static let idghamBilaghunnahLetters: Set<UnicodeScalar> = ["ل", "ر"]
    private static let qalqalahLetters: Set<UnicodeScalar> = ["ق", "ط", "ب", "ج", "د"]
    private static let ikhfaLetters: Set<UnicodeScalar> = [
        "ت", "ث", "ج", "د", "ذ", "ز", "س", "ش", "ص", "ض", "ط", "ظ", "ف", "ق", "ك"
    ]
    private static let hamzahForms: Set<UnicodeScalar> = ["ء", "أ", "إ", "آ", "ؤ", "ئ"]

    private static let nunScalar: UnicodeScalar = "\u{0646}"
    private static let mimScalar: UnicodeScalar = "\u{0645}"
    private static let baScalar: UnicodeScalar = "\u{0628}"
    private static let lamScalar: UnicodeScalar = "\u{0644}"
    private static let alifScalar: UnicodeScalar = "\u{0627}"
    private static let alifMaqsuraScalar: UnicodeScalar = "\u{0649}"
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
                            continue
                        }
                        if idghamBighunnahLetters.contains(nextBase) && nextTok.precededBySpace {
                            mark(i, .idghamBighunnah, startTok: i, endTok: nextI)
                            if nextTok.hasShaddah {
                                mark(nextI, .idghamBighunnah, startTok: i, endTok: nextI)
                            }
                            continue
                        }
                        if idghamBilaghunnahLetters.contains(nextBase) && nextTok.precededBySpace {
                            mark(i, .idghamBilaghunnah, startTok: i, endTok: nextI)
                            continue
                        }
                        if ikhfaLetters.contains(nextBase) {
                            mark(i, .ikhfaHaqiqi, startTok: i, endTok: nextI)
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
                        continue
                    }
                    if nextTok.base == mimScalar {
                        mark(i, .idghamMimi, startTok: i, endTok: nextI)
                        if nextTok.hasShaddah {
                            mark(nextI, .idghamMimi, startTok: i, endTok: nextI)
                        }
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
}

