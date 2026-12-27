import SwiftUI
import WidgetKit
import AppIntents

// MARK: - 1. Faith Circle Widget Timeline Entry & Provider

struct FaithCircleWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: FaithCircleWidgetSnapshot
}

struct FaithCircleTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> FaithCircleWidgetEntry {
        FaithCircleWidgetEntry(date: Date(), snapshot: Self.sampleSnapshot())
    }

    func getSnapshot(in context: Context, completion: @escaping (FaithCircleWidgetEntry) -> Void) {
        let cached = CircleWidgetCache.load()
        let resolved = cached.hasActiveCircle ? cached : Self.sampleSnapshot()
        completion(FaithCircleWidgetEntry(date: Date(), snapshot: resolved))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FaithCircleWidgetEntry>) -> Void) {
        let now = Date()
        let cached = CircleWidgetCache.load()
        let resolved = cached.hasActiveCircle ? cached : Self.sampleSnapshot()
        let entry = FaithCircleWidgetEntry(date: now, snapshot: resolved)
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 20, to: now) ?? now.addingTimeInterval(1200)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    static func sampleSnapshot() -> FaithCircleWidgetSnapshot {
        var s = FaithCircleWidgetSnapshot()
        s.hasActiveCircle = true
        s.circleName = "Halaqah Subuh"
        s.inviteCode = "FAJR06"
        s.maxMembers = CircleConfig.maxCircleMembers
        s.liveReadersCount = 1
        s.awakeFajrCount = 2
        s.khatamTitle = "30-Juz Shared Khatam"
        s.khatamProgress = 0.42
        s.khatamSubtitle = "12/30"
        s.members = [
            FaithCircleWidgetMemberSummary(id: UUID(), firstName: "You", initials: "YO", completionRatio: 0.80, streakDays: 12, isCurrentUser: true, isReadingNow: false),
            FaithCircleWidgetMemberSummary(id: UUID(), firstName: "Aisyah", initials: "AI", completionRatio: 0.92, streakDays: 19, isCurrentUser: false, isReadingNow: true),
            FaithCircleWidgetMemberSummary(id: UUID(), firstName: "Umar", initials: "UM", completionRatio: 0.65, streakDays: 7, isCurrentUser: false, isReadingNow: false),
            FaithCircleWidgetMemberSummary(id: UUID(), firstName: "Zayd", initials: "ZA", completionRatio: 0.50, streakDays: 5, isCurrentUser: false, isReadingNow: false)
        ]
        s.sharedAyah = FaithCircleWidgetAyahSummary(
            surahNumber: 94,
            ayahNumber: 5,
            surahName: "Ash-Sharh",
            arabicSnippet: "فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا",
            translationSnippet: "For indeed, with hardship [will be] ease.",
            senderName: "Aisyah",
            reflectionTagRaw: "hope",
            createdAt: Date()
        )
        s.featuredPrayer = FaithCircleWidgetPrayerSummary(
            id: UUID(),
            userName: "Umar",
            categoryRaw: "parents_family",
            categoryTitle: "Parents & family",
            aamiinCount: 3,
            hasSaidAamiin: false
        )
        return s
    }
}

// MARK: - 2. Serene Adaptive Palette for Faith Circle Home Screen Widget

private struct FaithCircleWidgetPalette {
    let backgroundTop: Color
    let backgroundBottom: Color
    let cardSurface: Color
    let hairline: Color
    let primaryInk: Color
    let secondaryInk: Color
    let accent: Color
    let softGold: Color

    static func resolve(themeRaw: String, isDark: Bool) -> FaithCircleWidgetPalette {
        let accent: Color = {
            switch themeRaw {
            case "madinah", "emerald":
                return isDark ? Color(red: 0.34, green: 0.80, blue: 0.60) : Color(red: 0.11, green: 0.52, blue: 0.37)
            case "dusk":
                return isDark ? Color(red: 0.55, green: 0.68, blue: 0.96) : Color(red: 0.24, green: 0.38, blue: 0.76)
            case "fuchsia":
                return isDark ? Color(red: 0.96, green: 0.36, blue: 0.74) : Color(red: 0.86, green: 0.08, blue: 0.56)
            default:
                return isDark ? Color(red: 0.44, green: 0.74, blue: 0.96) : Color(red: 0.13, green: 0.45, blue: 0.78)
            }
        }()

        if isDark {
            return FaithCircleWidgetPalette(
                backgroundTop: Color(red: 0.08, green: 0.10, blue: 0.14),
                backgroundBottom: Color(red: 0.05, green: 0.06, blue: 0.09),
                cardSurface: Color.white.opacity(0.07),
                hairline: Color.white.opacity(0.11),
                primaryInk: Color.white.opacity(0.95),
                secondaryInk: Color.white.opacity(0.64),
                accent: accent,
                softGold: Color(red: 0.93, green: 0.78, blue: 0.46)
            )
        } else {
            return FaithCircleWidgetPalette(
                backgroundTop: Color(red: 0.98, green: 0.985, blue: 0.995),
                backgroundBottom: Color(red: 0.94, green: 0.955, blue: 0.98),
                cardSurface: Color.black.opacity(0.04),
                hairline: Color.black.opacity(0.08),
                primaryInk: Color(red: 0.09, green: 0.11, blue: 0.15),
                secondaryInk: Color(red: 0.36, green: 0.40, blue: 0.47),
                accent: accent,
                softGold: Color(red: 0.74, green: 0.55, blue: 0.18)
            )
        }
    }
}

// MARK: - 3. FaithCircleWidget View (.systemSmall & .systemMedium)

struct FaithCircleWidgetEntryView: View {
    let entry: FaithCircleWidgetEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var isDarkResolved: Bool {
        switch entry.snapshot.appearanceRaw {
        case "dark": return true
        case "light": return false
        default: return systemScheme == .dark
        }
    }

    private var lang: AppLanguage {
        AppLanguage(rawValue: entry.snapshot.languageRaw) ?? .systemPreferred
    }

    private var isClearHomeScreen: Bool {
        renderingMode != .fullColor
    }

    var body: some View {
        let p = FaithCircleWidgetPalette.resolve(themeRaw: entry.snapshot.themeRaw, isDark: isDarkResolved)

        Group {
            switch family {
            case .systemSmall:
                smallView(palette: p)
            default:
                mediumView(palette: p)
            }
        }
        .containerBackground(for: .widget) {
            ZStack {
                LinearGradient(
                    colors: [p.backgroundTop, p.backgroundBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [p.accent.opacity(isDarkResolved ? 0.18 : 0.10), .clear],
                    center: .topTrailing,
                    startRadius: 8,
                    endRadius: 150
                )
            }
        }
    }

    // MARK: - .systemSmall: Shared Ayah Snippet OR Paired Accountability Rings + Status

    @ViewBuilder
    private func smallView(palette p: FaithCircleWidgetPalette) -> some View {
        let snap = entry.snapshot
        let deepLink: URL = {
            if let ayah = snap.sharedAyah {
                return URL(string: "\(CircleConfig.urlScheme)://ayah/\(ayah.surahNumber)/\(ayah.ayahNumber)")
                    ?? URL(string: "\(CircleConfig.urlScheme)://open")!
            }
            return URL(string: "\(CircleConfig.urlScheme)://open")!
        }()

        VStack(alignment: .leading, spacing: 8) {
            // Top Circle Header + Mini Paired Rings
            HStack(spacing: 6) {
                if snap.liveReadersCount > 0 {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 6.5, height: 6.5)
                } else {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.accent)
                        .widgetAccentable()
                }

                Text(snap.circleName)
                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                    .foregroundStyle(p.primaryInk)
                    .lineLimit(1)

                Spacer(minLength: 2)

                HStack(spacing: -4) {
                    ForEach(snap.members.prefix(3)) { m in
                        miniRingAvatar(member: m, size: 18, lineWidth: 2.0, palette: p)
                    }
                }
            }

            if let ayah = snap.sharedAyah {
                Spacer(minLength: 0)

                Text(ayah.arabicSnippet)
                    .font(.custom("AmiriQuran-Regular", size: 15.5))
                    .foregroundStyle(p.primaryInk)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text("“\(ayah.translationSnippet)”")
                    .font(.system(size: 11, weight: .regular, design: .serif))
                    .foregroundStyle(p.secondaryInk)
                    .lineLimit(2)

                Spacer(minLength: 0)

                HStack {
                    Text("\(ayah.surahName) \(ayah.surahNumber):\(ayah.ayahNumber)")
                        .font(.system(size: 10, weight: .bold).monospacedDigit())
                        .foregroundStyle(p.accent)
                        .widgetAccentable()
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    Text(ayah.senderName)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(p.secondaryInk)
                        .lineLimit(1)
                }
            } else {
                Spacer(minLength: 2)

                // Paired Accountability Rings View when no Ayah is pinned yet
                HStack(spacing: 10) {
                    ForEach(snap.members.prefix(2)) { m in
                        VStack(spacing: 4) {
                            miniRingAvatar(member: m, size: 42, lineWidth: 4.0, palette: p)
                            Text(m.firstName)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(p.primaryInk)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                Spacer(minLength: 0)

                Text(
                    snap.liveReadersCount > 0
                        ? AppLanguage.m(lang, en: "\(snap.liveReadersCount) reading now", id: "\(snap.liveReadersCount) sedang mengaji", nl: "\(snap.liveReadersCount) leest nu", fr: "\(snap.liveReadersCount) lit maintenant", de: "\(snap.liveReadersCount) liest jetzt", zh: "\(snap.liveReadersCount) 人在读", ja: "\(snap.liveReadersCount)人が読書中")
                        : AppLanguage.m(lang, en: "\(snap.members.count) in circle", id: "\(snap.members.count) sahabat halaqah", nl: "\(snap.members.count) leden", fr: "\(snap.members.count) membres", de: "\(snap.members.count) Mitglieder", zh: "\(snap.members.count) 位圈友", ja: "\(snap.members.count)人のメンバー")
                )
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(p.accent)
                .widgetAccentable()
            }
        }
        .widgetURL(deepLink)
    }

    // MARK: - .systemMedium: Shared Ayah + Up-to-7 Compact Member Rings / Khatam Bar + Interactive Aamiin & Nudge

    @ViewBuilder
    private func mediumView(palette p: FaithCircleWidgetPalette) -> some View {
        let snap = entry.snapshot
        let justNudged = (Date().timeIntervalSince1970 - snap.lastWidgetNudgeFeedbackAt) < 45

        VStack(alignment: .leading, spacing: 8) {
            // Row 1: Circle Name + Live Presence / Khatam Badge + Compact Member Rings (1..7)
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 5) {
                    if snap.liveReadersCount > 0 {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 7, height: 7)
                    } else {
                        Image(systemName: "circle.hexagongrid")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(p.accent)
                            .widgetAccentable()
                    }

                    Text(snap.circleName)
                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                        .foregroundStyle(p.primaryInk)
                        .lineLimit(1)

                    if let khatamSub = snap.khatamSubtitle {
                        Text("· \(Int((snap.khatamProgress * 100).rounded()))% (\(khatamSub))")
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(p.accent)
                            .widgetAccentable()
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                // Gracefully scales 1 to 7 compact rings in one clean single row
                HStack(spacing: snap.members.count > 5 ? 4 : 6) {
                    ForEach(snap.members.prefix(7)) { m in
                        miniRingAvatar(
                            member: m,
                            size: snap.members.count > 5 ? 21 : 23,
                            lineWidth: 2.3,
                            palette: p
                        )
                    }
                }
            }

            // Row 2: Shared Ayah of the Moment (Tappable Deep Link directly to Mushaf Verse)
            if let ayah = snap.sharedAyah {
                let ayahURL = URL(string: "\(CircleConfig.urlScheme)://ayah/\(ayah.surahNumber)/\(ayah.ayahNumber)")
                    ?? URL(string: "\(CircleConfig.urlScheme)://open")!

                Link(destination: ayahURL) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(ayah.surahName) \(ayah.surahNumber):\(ayah.ayahNumber)")
                                .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(p.accent)
                                .widgetAccentable()

                            Text("· \(ayah.senderName)")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(p.secondaryInk)

                            Spacer(minLength: 4)

                            Text(ayah.arabicSnippet)
                                .font(.custom("AmiriQuran-Regular", size: 14))
                                .foregroundStyle(p.primaryInk)
                                .lineLimit(1)
                        }

                        Text("“\(ayah.translationSnippet)”")
                            .font(.system(size: 11.5, weight: .regular, design: .serif))
                            .foregroundStyle(p.primaryInk.opacity(0.88))
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(p.cardSurface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(p.hairline, lineWidth: 0.7)
                            )
                    )
                }
            } else if snap.khatamTitle != nil {
                // Clean Shared Khatam Bar when no Ayah is shared yet
                VStack(alignment: .leading, spacing: 5) {
                    Text(snap.khatamTitle ?? "Shared Khatam")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(p.primaryInk)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(p.cardSurface)
                            Capsule()
                                .fill(p.accent)
                                .frame(width: max(8, geo.size.width * min(1.0, max(0.0, snap.khatamProgress))))
                        }
                    }
                    .frame(height: 6)
                }
                .padding(10)
                .background(p.cardSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            Spacer(minLength: 0)

            // Row 3: Interactive Home Screen AppIntent Buttons (SayAamiinIntent & SendQuickNudgeIntent)
            HStack(spacing: 8) {
                if let prayer = snap.featuredPrayer {
                    Button(intent: SayAamiinIntent()) {
                        HStack(spacing: 5) {
                            Image(systemName: prayer.hasSaidAamiin ? "checkmark.seal.fill" : "hands.sparkles.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(
                                prayer.hasSaidAamiin
                                    ? AppLanguage.m(lang, en: "Aamiin · \(prayer.aamiinCount)", id: "Aamiin · \(prayer.aamiinCount)", nl: "Aamiin · \(prayer.aamiinCount)", fr: "Aamiin · \(prayer.aamiinCount)", de: "Aamiin · \(prayer.aamiinCount)", zh: "已阿敏 · \(prayer.aamiinCount)", ja: "アーミーン · \(prayer.aamiinCount)")
                                    : AppLanguage.m(lang, en: "Aamiin (\(prayer.userName)) · \(prayer.aamiinCount)", id: "Aamiin (\(prayer.userName)) · \(prayer.aamiinCount)", nl: "Aamiin (\(prayer.userName))", fr: "Aamiin (\(prayer.userName))", de: "Aamiin (\(prayer.userName))", zh: "为\(prayer.userName)阿敏", ja: "\(prayer.userName)へアーミーン")
                            )
                            .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                            .lineLimit(1)
                        }
                        .foregroundStyle(prayer.hasSaidAamiin ? p.softGold : (isClearHomeScreen ? p.primaryInk : Color.white))
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity)
                        .frame(height: 27)
                        .background(
                            Capsule(style: .continuous)
                                .fill(prayer.hasSaidAamiin ? p.softGold.opacity(0.18) : p.accent)
                        )
                    }
                    .buttonStyle(.plain)
                }

                Button(intent: SendQuickNudgeIntent()) {
                    HStack(spacing: 4.5) {
                        Image(systemName: justNudged ? "checkmark.circle.fill" : "sparkles")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text(
                            justNudged
                                ? AppLanguage.m(lang, en: "Dua Sent", id: "Terkirim", nl: "Verzonden", fr: "Envoyé", de: "Gesendet", zh: "已送出", ja: "送信済")
                                : AppLanguage.m(lang, en: "Barakallahu fiik", id: "Sapa Sahabat", nl: "Groet kring", fr: "Saluer", de: "Segensgruß", zh: "送出祝福", ja: "祝福を送る")
                        )
                        .font(.system(size: 10.5, weight: .semibold))
                        .lineLimit(1)
                    }
                    .foregroundStyle(justNudged ? p.accent : p.primaryInk)
                    .padding(.horizontal, 10)
                    .frame(height: 27)
                    .background(
                        Capsule(style: .continuous)
                            .fill(p.cardSurface)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(justNudged ? p.accent.opacity(0.45) : p.hairline, lineWidth: 0.8)
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .widgetURL(URL(string: "\(CircleConfig.urlScheme)://open"))
    }

    private func miniRingAvatar(
        member: FaithCircleWidgetMemberSummary,
        size: CGFloat,
        lineWidth: CGFloat,
        palette p: FaithCircleWidgetPalette
    ) -> some View {
        let ratio = min(1.0, max(0.0, member.completionRatio))
        return ZStack {
            Circle()
                .stroke(p.hairline, lineWidth: lineWidth)
                .frame(width: size, height: size)

            Circle()
                .trim(from: 0, to: max(0.06, ratio))
                .stroke(
                    member.isReadingNow ? Color.green : p.accent,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: size, height: size)
                .widgetAccentable()

            Text(String(member.firstName.prefix(1)).uppercased())
                .font(.system(size: max(8, size * 0.40), weight: .bold, design: .rounded))
                .foregroundStyle(p.primaryInk)
        }
    }
}

// MARK: - 4. Widget Configuration

struct FaithCircleWidget: Widget {
    let kind: String = "FaithCircleWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FaithCircleTimelineProvider()) { entry in
            FaithCircleWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Private Faith Circle")
        .description("Shared Ayah of the Moment, daily accountability rings, and one-tap Aamiin with your close circle.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
