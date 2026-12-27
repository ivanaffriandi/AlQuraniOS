import Foundation

// MARK: - Private Faith Circle Configuration & Zero-Domain URL / Clipboard Parsers

enum CircleConfig {
    /// Paste your Supabase Project URL here (e.g. "https://xyzcompany.supabase.co"), or set `SUPABASE_URL` in Scheme Environment / Info.plist.
    /// When empty, `FaithCircle` automatically activates `MockCircleService` with persistent local storage so the entire feature & widgets work offline immediately!
    static let configuredSupabaseURL: String = "https://yvfqxzkipommcyhncwsg.supabase.co"

    /// Paste your Supabase `anon` / `sb_publishable_` public API key here, or set `SUPABASE_ANON_KEY` in Scheme Environment / Info.plist.
    static let configuredSupabaseAnonKey: String = "sb_publishable_FgX62l2xgSzL6F_C6T2LOQ_kyA1Fxyi"

    static var supabaseURL: String {
        if !configuredSupabaseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return configuredSupabaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let env = ProcessInfo.processInfo.environment["SUPABASE_URL"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !env.isEmpty {
            return env
        }
        if let plist = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
           !plist.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return plist.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ""
    }

    static var supabaseAnonKey: String {
        if !configuredSupabaseAnonKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return configuredSupabaseAnonKey.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let env = ProcessInfo.processInfo.environment["SUPABASE_ANON_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !env.isEmpty {
            return env
        }
        if let plist = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String,
           !plist.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return plist.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ""
    }

    static var isSupabaseConfigured: Bool {
        !supabaseURL.isEmpty && !supabaseAnonKey.isEmpty && URL(string: supabaseURL) != nil
    }

    /// Matches the main app's canonical App Group; `CircleWidgetCache` automatically falls back to Shared Team Keychain & `UserDefaults.standard` on free Apple ID sideloading.
    static let appGroupID: String = "group.com.ivanaffriandi.alquran"

    /// Custom URL Scheme requiring zero web domain (`faithcircle://join?code=XXXXXX`).
    static let urlScheme: String = "faithcircle"

    /// Intimate Halaqah member cap (6 members default; UI & schema gracefully handle up to 7).
    static let maxCircleMembers: Int = 6

    /// Per-member gentle nudge cooldown (30 minutes) so reminders always feel thoughtful and never spammy.
    static let nudgeCooldownSeconds: TimeInterval = 30 * 60

    /// Unambiguous 32-character invite alphabet (omits `0/O` and `1/I` to avoid visual confusion).
    static let inviteAlphabet: [Character] = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")

    static func generateInviteCode() -> String {
        String((0..<6).map { _ in inviteAlphabet.randomElement() ?? "K" })
    }

    static func joinDeepLinkURL(for code: String) -> URL {
        let normalized = normalizeSixCharCode(code) ?? "HALAQA"
        var comps = URLComponents()
        comps.scheme = urlScheme
        comps.host = "join"
        comps.queryItems = [URLQueryItem(name: "code", value: normalized)]
        return comps.url ?? URL(string: "\(urlScheme)://join?code=\(normalized)")!
    }

    static func normalizeSixCharCode(_ raw: String) -> String? {
        let upper = raw.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
        if upper.hasPrefix("IMN") && upper.count == 9 {
            return String(upper.suffix(6))
        }
        guard upper.count == 6 else { return nil }
        return upper
    }

    /// Extracts a 6-character Faith Circle invite code from:
    /// 1. `#IMN-XXXXXX` or `IMN-XXXXXX` hashtags inside a full WhatsApp invite paragraph
    /// 2. `faithcircle://join?code=XXXXXX` deep links (or QR payloads)
    /// 3. Explicit `code: XXXXXX` / `kode: XXXXXX` patterns
    /// 4. Standalone 6-character uppercase/alphanumeric invite code
    static func extractInviteCode(from rawText: String) -> String? {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        if let url = URL(string: text),
           url.scheme?.lowercased() == urlScheme,
           let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let qCode = comps.queryItems?.first(where: { $0.name.lowercased() == "code" })?.value,
           let valid = normalizeSixCharCode(qCode) {
            return valid
        }

        let patterns = [
            #"#?IMN[-\s]?([A-Za-z0-9]{6})\b"#,
            #"faithcircle://join\?code=([A-Za-z0-9]{6})\b"#,
            #"(?:code|kode)\s*[:=]\s*#?([A-Za-z0-9]{6})\b"#
        ]

        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
                let nsRange = NSRange(text.startIndex..<text.endIndex, in: text)
                if let match = regex.firstMatch(in: text, options: [], range: nsRange),
                   match.numberOfRanges >= 2,
                   let range = Range(match.range(at: 1), in: text) {
                    return String(text[range]).uppercased()
                }
            }
        }

        if let direct = normalizeSixCharCode(text) {
            return direct
        }

        // Scan whitespace-separated tokens if the clipboard contains a short sentence with an uppercase/digit code token
        let commonStopWords: Set<String> = [
            "HALAQA", "QURANI", "SHOLAT", "FRIEND", "CIRCLE", "INVITE", "JOINED", "MASJID", "IBADAH"
        ]
        let tokens = text.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { $0.count == 6 }
        if let tokenWithDigit = tokens.first(where: { tok in
            tok.contains(where: \.isNumber) && tok.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) })
        }) {
            return tokenWithDigit.uppercased()
        }
        if tokens.count == 1,
           let single = tokens.first,
           !commonStopWords.contains(single.uppercased()),
           single.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) {
            return single.uppercased()
        }

        return nil
    }
}

// MARK: - Optional Decoupled Push Notification Protocol (Free Apple ID / Sideloading Safe!)

/// Decouples APNs remote push notifications so the app compiles and runs with zero paid Apple Developer entitlements.
protocol FaithCirclePushNotifying: Sendable {
    func registerDeviceIfPermitted() async
    func notifyCircleEvent(circleID: UUID, eventSummary: String) async
}

struct NoOpFaithCirclePushNotifier: FaithCirclePushNotifying {
    func registerDeviceIfPermitted() async {}
    func notifyCircleEvent(circleID: UUID, eventSummary: String) async {}
}
